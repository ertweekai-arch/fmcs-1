extends Node
## Autoload "Net": LAN multiplayer over ENet with a host-authoritative relay.
## The host owns the simulation (bots, hits, score, timers) and runs the
## AntiCheat validators on everything clients send. Offline play never
## touches this autoload.

signal peer_registered(peer_id: int, info: Dictionary)
signal peer_gone(peer_id: int)
signal join_failed
signal host_closed
signal players_received(players: Dictionary)
signal match_config_received(config: Dictionary)
signal match_begun
signal state_received(scores: Dictionary, time_left: float, points: Array)
signal event_received(text: String)
signal freeze_received(value: bool)
signal end_received(result: Dictionary)
signal client_transform(peer_id: int, pos: Vector3, yaw: float, weapon_index: int)
signal client_fire(peer_id: int, weapon_index: int, from: Vector3, dir: Vector3)
signal client_reload(peer_id: int)
signal client_switch(peer_id: int, index: int)
signal client_recover(peer_id: int)
signal ghost_state(id: int, pos: Vector3, yaw: float, weapon_index: int, moving: bool, carrying: bool)
signal ghost_fire(id: int, from: Vector3, to: Vector3)
signal ghost_kill(id: int, killer: String, respawn_delay: float)
signal ghost_respawn(id: int, pos: Vector3, yaw: float)
signal ammo_received(mag: int, reserve: int)
signal fire_result_received(hit: bool)
signal respawn_you(pos: Vector3, yaw: float)

const DEFAULT_PORT := 7777
const MAX_CLIENTS := 8
const KICK_REASON_KEYS := {
	"speed": "ac_speed",
	"fire_rate": "ac_fire_rate",
	"ammo": "ac_ammo",
	"spam": "ac_spam",
	"switch": "ac_switch",
}

var players := {}


func _ready() -> void:
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	multiplayer.connected_to_server.connect(_on_connected_to_server)
	multiplayer.connection_failed.connect(_on_connection_failed)
	multiplayer.server_disconnected.connect(_on_server_disconnected)


func active() -> bool:
	return multiplayer.multiplayer_peer != null \
			and multiplayer.multiplayer_peer.get_connection_status() != MultiplayerPeer.CONNECTION_DISCONNECTED


func is_host() -> bool:
	return active() and multiplayer.is_server()


func host_game(port := DEFAULT_PORT) -> bool:
	if active():
		leave()
	var peer := ENetMultiplayerPeer.new()
	if peer.create_server(port, MAX_CLIENTS) != OK:
		return false
	multiplayer.multiplayer_peer = peer
	players.clear()
	players[1] = {"name": _local_name(), "team": 0}
	return true


func join_game(ip: String, port := DEFAULT_PORT) -> bool:
	if active():
		leave()
	var peer := ENetMultiplayerPeer.new()
	if peer.create_client(ip, port) != OK:
		return false
	multiplayer.multiplayer_peer = peer
	return true


func leave() -> void:
	if multiplayer.multiplayer_peer != null:
		multiplayer.multiplayer_peer.close()
	multiplayer.multiplayer_peer = null
	players.clear()


func kick(peer_id: int, reason: String) -> void:
	if not is_host() or peer_id == 1:
		return
	var who := str(players.get(peer_id, {}).get("name", str(peer_id)))
	var key: String = KICK_REASON_KEYS.get(reason, "ac_other")
	var text := "%s — %s" % [who, L10n.t(key)]
	players.erase(peer_id)
	_broadcast_players()
	net_event.rpc(text)
	multiplayer.multiplayer_peer.disconnect_peer(peer_id)


func my_team() -> int:
	var info: Dictionary = players.get(multiplayer.get_unique_id(), {})
	return int(info.get("team", 0))


func my_name() -> String:
	return _local_name()


func _local_name() -> String:
	var os_name := OS.get_name()
	return "%s-PC%d" % [os_name, randi() % 90 + 10]


# ------------------------------------------------------------------ events

func _on_peer_connected(id: int) -> void:
	if is_host():
		_broadcast_players()


func _on_peer_disconnected(id: int) -> void:
	if is_host():
		var who := str(players.get(id, {}).get("name", str(id)))
		players.erase(id)
		_broadcast_players()
		net_event("%s %s" % [who, L10n.t("net_left")])
	peer_gone.emit(id)


func _on_connected_to_server() -> void:
	srv_register.rpc_id(1, my_name())


func _on_connection_failed() -> void:
	leave()
	join_failed.emit()


func _on_server_disconnected() -> void:
	players.clear()
	host_closed.emit()


# ------------------------------------------------------- client -> host RPCs

@rpc("any_peer", "call_remote", "reliable")
func srv_register(player_name: String) -> void:
	if not is_host():
		return
	var id := multiplayer.get_remote_sender_id()
	var team := _pick_team()
	players[id] = {"name": str(player_name).substr(0, 24), "team": team}
	peer_registered.emit(id, players[id])
	_broadcast_players()
	net_event.rpc("%s %s" % [str(player_name).substr(0, 24), L10n.t("net_joined")])


func _pick_team() -> int:
	var count := {0: 0, 1: 0}
	for id in players:
		var t := int(players[id].get("team", 0))
		count[t] = count.get(t, 0) + 1
	return 0 if count[0] <= count[1] else 1


func _broadcast_players() -> void:
	var plain := {}
	for id in players:
		plain[str(id)] = players[id]
	net_players.rpc(plain)


@rpc("any_peer", "call_remote", "unreliable")
func srv_transform(pos: Vector3, yaw: float, weapon_index: int) -> void:
	if is_host():
		client_transform.emit(multiplayer.get_remote_sender_id(), pos, yaw, weapon_index)


@rpc("any_peer", "call_remote", "reliable")
func srv_fire(weapon_index: int, from: Vector3, dir: Vector3) -> void:
	if is_host():
		client_fire.emit(multiplayer.get_remote_sender_id(), weapon_index, from, dir)


@rpc("any_peer", "call_remote", "reliable")
func srv_reload() -> void:
	if is_host():
		client_reload.emit(multiplayer.get_remote_sender_id())


@rpc("any_peer", "call_remote", "reliable")
func srv_set_weapon(index: int) -> void:
	if is_host():
		client_switch.emit(multiplayer.get_remote_sender_id(), index)


## Client reports it fell out of the world; the host validates and teleports
## the agent to a team spawn (teleport-to-own-spawn cannot gain advantage).
@rpc("any_peer", "call_remote", "reliable")
func srv_recover() -> void:
	if is_host():
		client_recover.emit(multiplayer.get_remote_sender_id())


# ------------------------------------------------------- host -> client RPCs

@rpc("authority", "call_remote", "reliable")
func net_players(dict: Dictionary) -> void:
	var converted := {}
	for key in dict:
		converted[int(key)] = dict[key]
	players = converted
	players_received.emit(players)


@rpc("authority", "call_remote", "reliable")
func net_start(config: Dictionary) -> void:
	match_config_received.emit(config)


@rpc("authority", "call_remote", "reliable")
func net_begin() -> void:
	match_begun.emit()


@rpc("authority", "call_remote", "unreliable")
func net_state(scores: Dictionary, time_left: float, points: Array) -> void:
	state_received.emit(scores, time_left, points)


@rpc("authority", "call_remote", "reliable")
func net_event(text: String) -> void:
	event_received.emit(text)


@rpc("authority", "call_remote", "reliable")
func net_freeze(value: bool) -> void:
	freeze_received.emit(value)


@rpc("authority", "call_remote", "reliable")
func net_end(result: Dictionary) -> void:
	end_received.emit(result)


@rpc("authority", "call_remote", "unreliable")
func net_ghost_state(id: int, pos: Vector3, yaw: float, weapon_index: int, moving: bool, carrying: bool) -> void:
	ghost_state.emit(id, pos, yaw, weapon_index, moving, carrying)


@rpc("authority", "call_remote", "unreliable")
func net_ghost_fire(id: int, from: Vector3, to: Vector3) -> void:
	ghost_fire.emit(id, from, to)


@rpc("authority", "call_remote", "reliable")
func net_ghost_kill(id: int, killer: String, respawn_delay: float) -> void:
	ghost_kill.emit(id, killer, respawn_delay)


@rpc("authority", "call_remote", "reliable")
func net_ghost_respawn(id: int, pos: Vector3, yaw: float) -> void:
	ghost_respawn.emit(id, pos, yaw)


@rpc("authority", "call_remote", "reliable")
func net_ammo(mag: int, reserve: int) -> void:
	ammo_received.emit(mag, reserve)


@rpc("authority", "call_remote", "reliable")
func net_fire_result(hit: bool) -> void:
	fire_result_received.emit(hit)


@rpc("authority", "call_remote", "reliable")
func net_respawn_you(pos: Vector3, yaw: float) -> void:
	respawn_you.emit(pos, yaw)
