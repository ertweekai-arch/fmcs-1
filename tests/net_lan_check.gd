extends Node
## Two-process LAN check. Launch the scene twice:
##   godot --headless --path . res://tests/net_lan_check.tscn -- --host
##   godot --headless --path . res://tests/net_lan_check.tscn -- --join
## The host opens an ENet server, the client joins, registers and receives
## the player registry; both processes quit 0 on success.

const PORT := 7811
const TIMEOUT := 12.0

var _done := false


func _ready() -> void:
	var role := "host"
	for arg in OS.get_cmdline_user_args():
		if arg == "--join":
			role = "join"
	if role == "host":
		_run_host()
	else:
		_run_join()
	get_tree().create_timer(TIMEOUT).timeout.connect(_timeout)


func _finish(ok: bool, what: String) -> void:
	if _done:
		return
	_done = true
	print("NETLAN ", "OK: " if ok else "FAIL: ", what)
	get_tree().quit(0 if ok else 1)


func _timeout() -> void:
	_finish(false, "timed out")


func _run_host() -> void:
	if not Net.host_game(PORT):
		_finish(false, "host_game failed")
		return
	Net.peer_registered.connect(func(peer_id: int, info: Dictionary):
		if int(info.get("team", -1)) in [0, 1]:
			_finish(true, "client %d registered as %s" % [peer_id, str(info.get("name"))]))
	Net.peer_gone.connect(func(_id: int): pass)


func _run_join() -> void:
	Net.players_received.connect(func(players: Dictionary):
		if players.size() >= 2:
			_finish(true, "registry received: %d players" % players.size()))
	await get_tree().create_timer(0.5).timeout
	if not Net.join_game("127.0.0.1", PORT):
		_finish(false, "join_game failed")
