class_name GameModeControlPoint
extends GameModeBase
## CONTROL POINT: teams earn points every second for each zone they own.
## First team to reach the score limit (or the leader at time-up) wins.

const SCORE_LIMIT := 150
const TICK_SEC := 1.0

var _tick_accum := 0.0


func mode_id() -> String:
	return "control_point"


func start() -> void:
	for point in mm.capture_points:
		point.owner_changed.connect(_on_owner_changed)
		point.captured.connect(_on_captured)


func process_tick(delta: float) -> void:
	_tick_accum += delta
	if _tick_accum < TICK_SEC:
		return
	_tick_accum -= TICK_SEC
	for point in mm.capture_points:
		if point.owner_team >= 0:
			mm.add_team_score(point.owner_team, 1)
	if mm.scores[0] >= SCORE_LIMIT or mm.scores[1] >= SCORE_LIMIT:
		var winner := 0 if mm.scores[0] > mm.scores[1] else 1
		mm.end_match(winner, "win_reason_score")


func _on_owner_changed(point: CapturePoint, team: int) -> void:
	mm.event("%s: %s" % [point.label, Teams.name(team)])


func _on_captured(point: CapturePoint, team: int) -> void:
	mm.add_team_score(team, 15)
	for agent in point.agents_inside():
		if agent.team_id == team:
			agent.add_score(20, "capture")
	GameAudio.play_sfx("capture_done")


func objective_for(agent: AgentBase) -> Dictionary:
	var best: CapturePoint = null
	var best_score := -1.0
	for point in mm.capture_points:
		var d := agent.global_position.distance_to(point.global_position)
		var priority := 0.0
		if point.owner_team != agent.team_id:
			priority += 40.0
		if point.contested:
			priority += 20.0
		var score := priority - d * 0.5
		if score > best_score:
			best_score = score
			best = point
	if best == null:
		return {"pos": agent.global_position, "type": "hold"}
	if best.owner_team == agent.team_id and best.progress >= 100.0:
		return {"pos": best.global_position, "type": "hold"}
	return {"pos": best.global_position, "type": "move"}


func task_text() -> String:
	return L10n.t("task_capture")


func top_text() -> String:
	var owned := {0: 0, 1: 0}
	for point in mm.capture_points:
		if point.owner_team >= 0:
			owned[point.owner_team] += 1
	return "%d / %d" % [owned[0], owned[1]]
