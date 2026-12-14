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


func _ready() -> void:
	var session: Dictionary = Game.session
	mode_id = str(session.get("mode_id", "control_point"))
	map_id = str(session.get("map_id", "desert_town"))
	difficulty = str(session.get("difficulty", "normal"))
	practice = bool(session.get("practice", false))
	match_duration = float(session.get("duration_min", 10)) * 60.0
	time_left = match_duration

	GameAudio.stop_music()
	_load_map()
	_create_capture_points()
	_pick_player_team()
	_spawn_agents()
	_create_mode()
	_create_hud()
	_start_countdown()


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
		capture_points.append(point)


func _pick_player_team() -> void:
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
	var bot_total := int(Game.session.get("bot_count", 6))
	var enemy_team := Teams.other(player_team)
	var player_bots := bot_total / 2 if bot_total >= 2 else 0
	var enemy_bots := bot_total - player_bots

	var player := _spawn_agent(PLAYER_SCENE, "PlayerController") as PlayerController
	if player == null:
		push_error("MatchManager: player scene failed")
		return
	player.setup_agent(player_team, L10n.t("you"))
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


func _spawn_bot(team: int, idx: int) -> void:
	_bot_index += 1
	var bot := _spawn_agent(BOT_SCENE, "BotController") as BotController
	bot.setup_agent(team, "%s %d" % [L10n.t("bot"), _bot_index])
	bot.difficulty = difficulty
	var sp := _take_spawn(team)
	add_child(bot)
	bot.global_position = sp["pos"]
	bot.rotation.y = float(sp["yaw"])
	bot.mm = self
	bot.died.connect(_on_agent_died)
	agents.append(bot)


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


# ------------------------------------------------------------------- loop

func _process(delta: float) -> void:
	if match_over or not started:
		return
	elapsed += delta
	time_left = maxf(time_left - delta, 0.0)
	timer_updated.emit(int(ceil(time_left)))
	mode.process_tick(delta)
	_process_respawns(delta)
	if time_left <= 0.0:
		mode.time_up()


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


func _on_agent_died(agent: AgentBase, attacker: AgentBase) -> void:
	var killer := attacker.display_name() if attacker != null else "---"
	event_posted.emit("%s > %s" % [killer, agent.display_name()])
	mode.on_agent_eliminated(agent, attacker)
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


func freeze_all(value: bool) -> void:
	for agent in agents:
		agent.frozen = value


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
	match_ended.emit(result)


func toggle_pause() -> void:
	var tree := get_tree()
	tree.paused = not tree.paused
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE if tree.paused else Input.MOUSE_MODE_CAPTURED)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause") and not match_over and not get_tree().paused:
		toggle_pause()


func respawn_left(agent: AgentBase) -> float:
	for entry in _respawn_queue:
		if entry["agent"] == agent:
			return entry["t"]
	return 0.0
