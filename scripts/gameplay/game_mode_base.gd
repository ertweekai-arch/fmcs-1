class_name GameModeBase
extends Node
## Base contract for game modes. MatchManager drives modes and exposes
## shared services (scores, events, agents, layout, ending).

var mm: Node = null


func setup(match_manager: Node) -> void:
	mm = match_manager


func mode_id() -> String:
	return "base"


func start() -> void:
	pass


func stop() -> void:
	pass


func process_tick(_delta: float) -> void:
	pass


func objective_for(_agent: AgentBase) -> Dictionary:
	return {"pos": Vector3.ZERO, "type": "patrol"}


func on_agent_eliminated(_agent: AgentBase, _attacker: AgentBase) -> void:
	pass


func on_point_captured(_point: CapturePoint, _team: int) -> void:
	pass


func wants_respawn() -> bool:
	return true


func task_text() -> String:
	return ""


func top_text() -> String:
	return ""


## Called when the match timer reaches zero. -2 means "decide by score".
func time_up() -> void:
	var s0: int = mm.scores[0]
	var s1: int = mm.scores[1]
	if s0 == s1:
		mm.end_match(-1, "win_reason_time")
	else:
		mm.end_match(0 if s0 > s1 else 1, "win_reason_time")
