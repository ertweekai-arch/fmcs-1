class_name MatchManager
extends Node3D
## Orchestrates a match: map loading, team/agent spawning, timer, scoring,
## mode driving, respawn queue, pause and the end-of-match flow.

signal score_changed(scores: Dictionary)
signal timer_updated(seconds_left: int)
signal event_posted(text: String)
signal match_ended(result: Dictionary)
signal countdown_text(text: String)

const RESPAWN_DELAY := 5.0
const COUNTDOWN := 2.5
const PLAYER_SCENE := "res://scenes/player/player.tscn"
const BOT_SCENE := "res://scenes/bots/bot.tscn"


func _spawn_agent(scene_path: String, class_hint: String) -> AgentBase:
	if ResourceLoader.exists(scene_path):
		var packed: PackedScene = load(scene_path)
		if packed != null:
			var node := packed.instantiate()
			if node is AgentBase:
				return node
	return ClassDB.instantiate(class_hint) as AgentBase

var mode_id := "control_point"
var map_id := "desert_town"
var difficulty := "normal"
var practice := false
var match_duration := 600.0
var time_left := 600.0
var match_over := false
var started := false
var elapsed := 0.0

var map_node: MapBuilder = null
var mode: GameModeBase = null
var agents: Array = []
var capture_points: Array = []
var player_agent: PlayerController = null
var scores := {0: 0, 1: 0}
var player_team := 0
var hud: CanvasLayer = null

var _respawn_queue := []
var _bot_index := 0
var _spawn_cursor := {0: 0, 1: 0}

var _net_host := false
var _net_client := false
var _ac: AntiCheat = null
var _last_recover := {}
var _ghosts := {}
var _client_respawn_left := 0.0
var _transform_accum := 0.0
var _state_accum := 0.0
var _prev_reload_left := {}
var _now := 0.0


func _ready() -> void:
	add_to_group("match_manager")
	var session: Dictionary = Game.session
	mode_id = str(session.get("mode_id", "control_point"))
	map_id = str(session.get("map_id", "desert_town"))
	difficulty = str(session.get("difficulty", "normal"))
	practice = bool(session.get("practice", false))
	match_duration = float(session.get("duration_min", 10)) * 60.0
	time_left = match_duration

	_net_host = Net.is_host()
	_net_client = Net.active() and not _net_host

	GameAudio.stop_music()
	_load_map()
	_create_capture_points()
	_pick_player_team()
	_spawn_agents()
	_create_mode()
	_create_hud()
	_start_countdown()
	_setup_net()


# ---------------------------------------------------------------- network

func _setup_net() -> void:
	if not Net.active():
		return
	Net.event_received.connect(func(text: String): event_posted.emit(text))
	if _net_host:
		_ac = AntiCheat.new()
		Net.net_start.rpc({
			"mode_id": mode_id,
			"map_id": map_id,
			"difficulty": difficulty,
			"duration_min": int(match_duration / 60.0),
			"bot_count": int(Game.session.get("bot_count", 6)),
		})
		_ac.violation.connect(_on_ac_violation)
		_ac.kick.connect(func(peer_id: int, reason: String): Net.kick(peer_id, reason))
		Net.client_transform.connect(_on_client_transform)
		Net.client_fire.connect(_on_client_fire)
		Net.client_reload.connect(_on_client_reload)
		Net.client_switch.connect(_on_client_switch)
		Net.client_recover.connect(_on_client_recover)
	else:
		Net.state_received.connect(_on_net_state)
		Net.match_begun.connect(func():
			freeze_all(false)
			started = true
			countdown_text.emit(L10n.t("go")))
		Net.freeze_received.connect(func(value: bool):
			for agent in agents:
				if agent != player_agent:
					agent.frozen = value
			if player_agent != null:
				player_agent.frozen = value)
		Net.end_received.connect(_on_net_end)
		Net.ghost_state.connect(_on_ghost_state)
		Net.ghost_fire.connect(_on_ghost_fire)
		Net.ghost_kill.connect(_on_ghost_kill)
		Net.ghost_respawn.connect(_on_ghost_respawn)
		Net.host_closed.connect(func():
			event_posted.emit(L10n.t("net_host_closed"))
			match_over = true)


func _on_ac_violation(peer_id: int, kind: String, total: int) -> void:
	if total <= 2:
		return
	var who := str(Net.players.get(peer_id, {}).get("name", str(peer_id)))
	event_posted.emit("%s: %s (%d)" % [who, L10n.t("ac_warning"), total])


func _id_of(agent: AgentBase) -> int:
	if agent == player_agent:
		return 1
	if agent.has_meta("net_id"):
		return int(agent.get_meta("net_id"))
	if agent is NetGhost:
		return (agent as NetGhost).net_id
	return 0


func _broadcast_transforms() -> void:
	for agent in agents:
		var id := _id_of(agent)
		if id == 0:
			continue
		var hspeed := Vector2(agent.velocity.x, agent.velocity.z).length()
		Net.net_ghost_state.rpc(id, agent.global_position, agent.rotation.y,
				agent.weapon_index, hspeed > 0.6, agent.carrying)


func _broadcast_points_state() -> void:
	var points := []
	for point in capture_points:
		points.append({
			"progress": point.progress,
			"owner": point.owner_team,
			"contested": point.contested,
		})
	Net.net_state.rpc(scores.duplicate(), time_left, points)


func _on_net_state(net_scores: Dictionary, time_left_net: float, points: Array) -> void:
	for key in net_scores:
		scores[int(key)] = int(net_scores[key])
	time_left = time_left_net
	score_changed.emit(scores.duplicate())
	timer_updated.emit(int(ceil(time_left)))
	for i in mini(points.size(), capture_points.size()):
		var point: CapturePoint = capture_points[i]
		var state: Dictionary = points[i]
		point.progress = float(state.get("progress", 0.0))
		point.owner_team = int(state.get("owner", -1))
		point.contested = bool(state.get("contested", false))
		point.refresh()


func _on_ghost_state(id: int, pos: Vector3, yaw: float, weapon_index: int, moving: bool, carrying: bool) -> void:
	var ghost: NetGhost = _ghosts.get(id)
	if ghost == null or id == multiplayer.get_unique_id():
		return
	ghost.apply_state(pos, yaw, weapon_index, moving, carrying)


func _on_ghost_fire(id: int, from: Vector3, to: Vector3) -> void:
	if id == multiplayer.get_unique_id():
		return
	var ghost: NetGhost = _ghosts.get(id)
	if ghost != null:
		ghost.play_fire(from, to)


func _on_ghost_kill(id: int, killer: String, respawn_delay: float) -> void:
	if id == multiplayer.get_unique_id():
		if player_agent != null and player_agent.alive:
			player_agent.eliminate(null)
		_client_respawn_left = respawn_delay
		return
	var ghost: NetGhost = _ghosts.get(id)
	if ghost != null:
		ghost.play_death()


func _on_ghost_respawn(id: int, pos: Vector3, yaw: float) -> void:
	if id == multiplayer.get_unique_id():
		return
	var ghost: NetGhost = _ghosts.get(id)
	if ghost != null:
		ghost.play_revive(pos, yaw)


func _on_net_end(result: Dictionary) -> void:
	if match_over:
		return
	match_over = true
	started = false
	var merged := result.duplicate()
	if player_agent != null:
		merged["personal"] = player_agent.personal_stats()
	Game.last_match_result = merged
	GameAudio.play_music("victory" if int(result.get("won", -1)) == 1 else "defeat")
	match_ended.emit(merged)


# ------------------------------------------------- host: client validators

## Out-of-world recovery: returns an agent (offline/host side) to a team
## spawn without counting a death.
func recover_agent(agent: AgentBase) -> void:
	var sp := _take_spawn(agent.get_team_id())
	agent.global_position = (sp["pos"] as Vector3) + Vector3(0, 0.2, 0)
	agent.rotation.y = float(sp["yaw"])
	agent.velocity = Vector3.ZERO


## Client fell out of the world: teleport its agent to a team spawn and
## re-baseline the anti-cheat movement tracker so the jump is not a violation.
## Rate-limited: teleport-to-own-spawn is useless as an escape, but keep it
## from being spammed.
func _on_client_recover(peer_id: int) -> void:
	var ghost: NetGhost = _ghosts.get(peer_id)
	if ghost == null or not ghost.alive:
		return
	if _now - float(_last_recover.get(peer_id, -100.0)) < 5.0:
		return
	_last_recover[peer_id] = _now
	var sp := _take_spawn(ghost.get_team_id())
	var rec: AntiCheat.Record = _ac.record(peer_id)
	rec.has_pos = false
	ghost.play_revive(sp["pos"], float(sp["yaw"]))
	Net.net_respawn_you.rpc_id(peer_id, sp["pos"], float(sp["yaw"]))
	Net.net_ghost_respawn.rpc(peer_id, sp["pos"], float(sp["yaw"]))


func _on_client_transform(peer_id: int, pos: Vector3, yaw: float, weapon_index: int) -> void:
	var ghost: NetGhost = _ghosts.get(peer_id)
	if ghost == null or not _ac.check_rate(peer_id, _now):
		return
	var index := clampi(weapon_index, 0, WeaponDefs.count() - 1)
	var def := WeaponDefs.get_def(index)
	if not _ac.check_movement(peer_id, pos, _now, def):
		Net.net_ghost_state.rpc_id(peer_id, peer_id,
				ghost.global_position, ghost.rotation.y, ghost.weapon_index, false, ghost.carrying)
		return
	ghost.apply_state(pos, yaw, index, true, ghost.carrying)
	Net.net_ghost_state.rpc(peer_id, pos, yaw, index, true, ghost.carrying)


func _on_client_fire(peer_id: int, weapon_index: int, from: Vector3, dir: Vector3) -> void:
	var ghost: NetGhost = _ghosts.get(peer_id)
	if ghost == null or not _ac.check_rate(peer_id, _now):
		return
	var index := clampi(weapon_index, 0, WeaponDefs.count() - 1)
	var def := WeaponDefs.get_def(index)
	if index != _ac.record(peer_id).weapon_index and not _ac.check_switch(peer_id, index, _now):
		return
	var eye := ghost.global_position + Vector3(0, 1.55, 0)
	var origin := from if from.distance_to(eye) < 3.0 else eye
	if not _ac.check_fire(peer_id, def, _now):
		return
	_sync_ghost_ammo(peer_id, ghost)
	ghost._tag_cd = 0.0
	var hit := ghost.fire_tag(origin, dir.normalized(), float(def.get("spread", 0.02)) * 0.7)
	Net.net_fire_result.rpc_id(peer_id, hit)
	Net.net_ghost_fire.rpc(peer_id, origin, origin + dir.normalized() * float(def.get("range", 30.0)))
	Net.net_ammo.rpc_id(peer_id, _ac.ammo_of(peer_id)["mag"], _ac.ammo_of(peer_id)["reserve"])


func _sync_ghost_ammo(peer_id: int, ghost: NetGhost) -> void:
	var ammo: Dictionary = _ac.ammo_of(peer_id)
	var def := ghost.weapon
	var wid := str(def.get("id", "rifle"))
	ghost._ammo[wid] = {"mag": int(ammo["mag"]), "reserve": int(ammo["reserve"])}


func _on_client_reload(peer_id: int) -> void:
	var ghost: NetGhost = _ghosts.get(peer_id)
	if ghost == null or not _ac.check_rate(peer_id, _now):
		return
	if not _ac.check_reload(peer_id, ghost.weapon, _now):
		Net.net_ammo.rpc_id(peer_id, _ac.ammo_of(peer_id)["mag"], _ac.ammo_of(peer_id)["reserve"])


func _on_client_switch(peer_id: int, index: int) -> void:
	var ghost: NetGhost = _ghosts.get(peer_id)
	if ghost == null or not _ac.check_rate(peer_id, _now):
		return
	if not _ac.check_switch(peer_id, index, _now):
		return
	ghost.set_weapon(clampi(index, 0, WeaponDefs.count() - 1))
	Net.net_ammo.rpc_id(peer_id, _ac.ammo_of(peer_id)["mag"], _ac.ammo_of(peer_id)["reserve"])


# ------------------------------------------------------------------- setup

func _load_map() -> void:
	var path := Game.map_scene_path(map_id)
	if path == "" or not ResourceLoader.exists(path):
		push_error("MatchManager: map scene missing for %s" % map_id)
		path = MapRegistry.maps()[0]["scene"]
	var packed: PackedScene = load(path)
	if packed == null:
		push_error("MatchManager: cannot load %s" % path)
		return
	map_node = packed.instantiate() as MapBuilder
	if map_node == null:
		push_error("MatchManager: map root is not a MapBuilder: %s" % path)
		return
	add_child(map_node)
	GameAudio.play_ambient(str(map_node.layout.get("ambient", "ambient_wind")))


func map_layout() -> Dictionary:
	return map_node.layout if map_node != null else {}


func _create_capture_points() -> void:
	var points: Array = map_layout().get("capture_points", [])
	for i in points.size():
		var entry: Dictionary = points[i]
		var point := CapturePoint.new()
		var label := str(entry.get("label", "CP-%d" % (i + 1)))
		point.setup(label)
		add_child(point)
		point.global_position = entry["pos"]
		if _net_client:
			point.set_physics_process(false)
		capture_points.append(point)


func _pick_player_team() -> void:
	if _net_client:
		player_team = Net.my_team()
		return
	var choice := str(Game.session.get("team_choice", "random"))
	match choice:
		"0": player_team = 0
		"1": player_team = 1
		_: player_team = randi() % 2


func _take_spawn(team: int) -> Dictionary:
	## Cycles through the team spawn list so agents never overlap on spawn
	## (overlapping capsules makes the physics solver eject them violently).
	var spawns: Array = map_layout().get("team_spawns", {}).get(team, [])
	if spawns.is_empty():
		return {"pos": Vector3(0, 1, 0), "yaw": 0.0}
	var idx: int = _spawn_cursor.get(team, 0)
	_spawn_cursor[team] = (idx + 1) % spawns.size()
	var sp: Dictionary = spawns[idx]
	var offset := Vector3(randf_range(-0.9, 0.9), 0, randf_range(-0.9, 0.9))
	return {"pos": (sp["pos"] as Vector3) + offset, "yaw": float(sp["yaw"])}


func _spawn_agents() -> void:
	var my_id := multiplayer.get_unique_id() if Net.active() else 1
	var my_info: Dictionary = Net.players.get(my_id, {}) if Net.active() else {}
	var display_name := str(my_info.get("name", L10n.t("you"))) if Net.active() else L10n.t("you")

	var bot_total := 0 if _net_client else int(Game.session.get("bot_count", 6))
	var enemy_team := Teams.other(player_team)
	var player_bots := bot_total / 2 if bot_total >= 2 else 0
	var enemy_bots := bot_total - player_bots

	var player := _spawn_agent(PLAYER_SCENE, "PlayerController") as PlayerController
	if player == null:
		push_error("MatchManager: player scene failed")
		return
	player.setup_agent(player_team, display_name)
	var sp := _take_spawn(player_team)
	add_child(player)
	player.global_position = sp["pos"]
	player.rotation.y = float(sp["yaw"])
	player.died.connect(_on_agent_died)
	agents.append(player)
	player_agent = player

	for i in player_bots:
		_spawn_bot(player_team, i)
	for i in enemy_bots:
		_spawn_bot(enemy_team, i)

	if _net_host:
		for peer_id in Net.players:
			if int(peer_id) == 1:
				continue
			_spawn_ghost(int(peer_id))


func _spawn_ghost(peer_id: int) -> void:
	var info: Dictionary = Net.players.get(peer_id, {})
	var ghost := NetGhost.new()
	ghost.net_id = peer_id
	ghost.setup_agent(int(info.get("team", 1)), str(info.get("name", str(peer_id))))
	var sp := _take_spawn(ghost.team_id)
	add_child(ghost)
	ghost.global_position = sp["pos"]
	ghost.rotation.y = float(sp["yaw"])
	ghost.frozen = true
	ghost.died.connect(_on_agent_died)
	ghost.shot_fired.connect(func(from: Vector3, to: Vector3):
		Net.net_ghost_fire.rpc(peer_id, from, to))
	agents.append(ghost)
	_ghosts[peer_id] = ghost


func _spawn_bot(team: int, idx: int) -> void:
	_bot_index += 1
	var bot := _spawn_agent(BOT_SCENE, "BotController") as BotController
	bot.setup_agent(team, "%s %d" % [L10n.t("bot"), _bot_index])
	bot.difficulty = difficulty
	bot.set_meta("net_id", -_bot_index)
	var sp := _take_spawn(team)
	add_child(bot)
	bot.global_position = sp["pos"]
	bot.rotation.y = float(sp["yaw"])
	bot.mm = self
	bot.died.connect(_on_agent_died)
	bot.shot_fired.connect(_on_agent_shot.bind(bot))
	agents.append(bot)


func _on_agent_shot(from: Vector3, to: Vector3, agent: AgentBase) -> void:
	if not _net_host:
		return
	var id := _id_of(agent)
	if id != 0:
		Net.net_ghost_fire.rpc(id, from, to)


func _create_mode() -> void:
	match mode_id:
		"control_point":
			mode = GameModeControlPoint.new()
		"data_retrieval":
			mode = GameModeDataRetrieval.new()
		"elimination":
			mode = GameModeElimination.new()
		_:
			mode = GameModeControlPoint.new()
	mode.name = "GameMode"
	add_child(mode)
	mode.setup(self)


func _create_hud() -> void:
	var hud_scene: PackedScene = load("res://scenes/ui/hud.tscn")
	if hud_scene != null:
		hud = hud_scene.instantiate()
	else:
		hud = CanvasLayer.new()
	add_child(hud)
	if hud.has_method("setup"):
		hud.call("setup", self)
	var pause_menu: CanvasLayer = preload("res://scripts/ui/pause_menu.gd").new()
	add_child(pause_menu)


func _start_countdown() -> void:
	freeze_all(true)
	countdown_text.emit("%s" % L10n.t("match_start"))
	GameAudio.play_sfx("match_start")
	var timer := get_tree().create_timer(COUNTDOWN, false)
	timer.timeout.connect(_begin_match)


func _begin_match() -> void:
	if match_over:
		return
	freeze_all(false)
	started = true
	countdown_text.emit(L10n.t("go"))
	mode.start()
	if _net_host:
		Net.net_begin.rpc()


# ------------------------------------------------------------------- loop

func _process(delta: float) -> void:
	if match_over or not started:
		return
	_now += delta
	if _net_client:
		_client_respawn_left = maxf(_client_respawn_left - delta, 0.0)
		return
	elapsed += delta
	time_left = maxf(time_left - delta, 0.0)
	timer_updated.emit(int(ceil(time_left)))
	mode.process_tick(delta)
	_process_respawns(delta)
	if _net_host:
		_ac.tick(delta, _now)
		_process_reload_completions()
		_transform_accum += delta
		if _transform_accum >= 0.07:
			_transform_accum = 0.0
			_broadcast_transforms()
		_state_accum += delta
		if _state_accum >= 0.5:
			_state_accum = 0.0
			_broadcast_points_state()
	if time_left <= 0.0:
		mode.time_up()


func _process_reload_completions() -> void:
	for peer_id in _ghosts:
		var rec: AntiCheat.Record = _ac.record(int(peer_id))
		var prev := int(_prev_reload_left.get(peer_id, 0))
		var now_left := int(ceili(rec.reload_left * 100.0))
		_prev_reload_left[peer_id] = now_left
		if prev > 0 and now_left == 0:
			var ammo: Dictionary = _ac.ammo_of(int(peer_id))
			Net.net_ammo.rpc_id(int(peer_id), int(ammo["mag"]), int(ammo["reserve"]))


func _process_respawns(delta: float) -> void:
	if not mode.wants_respawn():
		return
	var still_waiting := []
	for entry in _respawn_queue:
		var agent: AgentBase = entry["agent"]
		entry["t"] -= delta
		if entry["t"] <= 0.0:
			_respawn(agent)
		else:
			still_waiting.append(entry)
	_respawn_queue = still_waiting


func _respawn(agent: AgentBase) -> void:
	if match_over:
		return
	var sp := _take_spawn(agent.team_id)
	agent.revive_at(sp["pos"], float(sp["yaw"]))
	if _net_host:
		var id := _id_of(agent)
		Net.net_ghost_respawn.rpc(id, sp["pos"], float(sp["yaw"]))
		if id > 1:
			Net.net_respawn_you.rpc_id(id, sp["pos"], float(sp["yaw"]))


func _on_agent_died(agent: AgentBase, attacker: AgentBase) -> void:
	var killer := attacker.display_name() if attacker != null else "---"
	if _net_client:
		return
	event_posted.emit("%s > %s" % [killer, agent.display_name()])
	mode.on_agent_eliminated(agent, attacker)
	if _net_host:
		var delay := RESPAWN_DELAY if mode.wants_respawn() else 0.0
		Net.net_ghost_kill.rpc(_id_of(agent), killer, delay)
	if mode.wants_respawn() and not match_over:
		_respawn_queue.append({"agent": agent, "t": RESPAWN_DELAY})


# ------------------------------------------------------------------- API

func add_team_score(team: int, points: int) -> void:
	if team < 0:
		return
	scores[team] += points
	score_changed.emit(scores.duplicate())


func event(text: String) -> void:
	event_posted.emit(text)


func revive_all() -> void:
	for agent in agents:
		var sp := _take_spawn(agent.team_id)
		agent.revive_at(sp["pos"], float(sp["yaw"]))
		if _net_host:
			var id := _id_of(agent)
			Net.net_ghost_respawn.rpc(id, sp["pos"], float(sp["yaw"]))
			if id > 1:
				Net.net_respawn_you.rpc_id(id, sp["pos"], float(sp["yaw"]))


func freeze_all(value: bool) -> void:
	for agent in agents:
		agent.frozen = value
	if _net_host:
		Net.net_freeze.rpc(value)


func end_match(winner: int, reason_key: String) -> void:
	if match_over:
		return
	match_over = true
	started = false
	mode.stop()
	freeze_all(true)

	var won := -1
	if winner == player_team:
		won = 1
	elif winner >= 0:
		won = 0
	var result := {
		"map_id": map_id,
		"mode_id": mode_id,
		"won": won,
		"winner": winner,
		"reason": reason_key,
		"scores": {"0": scores[0], "1": scores[1]},
		"duration_sec": int(elapsed),
		"personal": player_agent.personal_stats() if player_agent != null else {},
		"practice": practice,
		"unlocked": [],
	}
	if not practice:
		result["unlocked"] = Profile.record_match(result)
	Game.last_match_result = result
	event_posted.emit("")
	GameAudio.play_music("victory" if won == 1 else "defeat")
	if _net_host:
		Net.net_end.rpc(result)
	match_ended.emit(result)


func toggle_pause() -> void:
	var tree := get_tree()
	tree.paused = not tree.paused
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE if tree.paused else Input.MOUSE_MODE_CAPTURED)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause") and not match_over and not get_tree().paused:
		toggle_pause()


func respawn_left(agent: AgentBase) -> float:
	if _net_client:
		return _client_respawn_left
	for entry in _respawn_queue:
		if entry["agent"] == agent:
			return entry["t"]
	return 0.0
