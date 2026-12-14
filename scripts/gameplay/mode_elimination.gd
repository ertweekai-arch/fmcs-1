class_name GameModeElimination
extends GameModeBase
## ELIMINATION TAG: round-based team elimination. Eliminated agents are
## out of the round (safe elimination, no mid-round respawn) and everyone
## revives at round start. First team to win 3 rounds takes the match.

const ROUNDS_TO_WIN := 3
const ROUND_TIME := 120.0
const PRE_TIME := 3.0
const END_TIME := 3.5

var wins := {0: 0, 1: 0}
var round_num := 0
var round_left := 0.0
var phase := "pre"


func mode_id() -> String:
	return "elimination"


func start() -> void:
	_begin_round()


func _begin_round() -> void:
	round_num += 1
	phase = "pre"
	round_left = ROUND_TIME
	mm.revive_all()
	mm.freeze_all(true)
	mm.event("%s %d" % [L10n.t("round"), round_num])
	GameAudio.play_sfx("match_start")
	var timer := mm.get_tree().create_timer(PRE_TIME)
	timer.timeout.connect(_start_fight)


func _start_fight() -> void:
	if not is_instance_valid(mm) or mm.match_over:
		return
	phase = "fight"
	mm.freeze_all(false)
	mm.event(L10n.t("go"))


func process_tick(delta: float) -> void:
	if phase != "fight":
		return
	round_left -= delta
	var alive0 := _alive_count(0)
	var alive1 := _alive_count(1)
	if alive0 == 0 or alive1 == 0:
		if alive0 == 0 and alive1 == 0:
			_end_round(-1)
		else:
			_end_round(0 if alive0 > 0 else 1)
	elif round_left <= 0.0:
		if alive0 == alive1:
			_end_round(-1)
		else:
			_end_round(0 if alive0 > alive1 else 1)


func _alive_count(team: int) -> int:
	var n := 0
	for agent in mm.agents:
		if agent.team_id == team and agent.alive:
			n += 1
	return n


func _end_round(winner: int) -> void:
	if phase == "end":
		return
	phase = "end"
	mm.freeze_all(true)
	if winner >= 0:
		wins[winner] += 1
		mm.event("%s: %s" % [L10n.t("round_won"), Teams.name(winner)])
		GameAudio.play_sfx("victory" if winner == _player_team() else "defeat")
	else:
		mm.event(L10n.t("draw"))
	if winner >= 0 and wins[winner] >= ROUNDS_TO_WIN:
		var timer := mm.get_tree().create_timer(1.5)
		timer.timeout.connect(func(): mm.end_match(winner, "win_reason_rounds"))
		return
	var next := mm.get_tree().create_timer(END_TIME)
	next.timeout.connect(_begin_round)


func _player_team() -> int:
	return mm.player_agent.team_id if mm.player_agent != null else 0


func on_agent_eliminated(agent: AgentBase, attacker: AgentBase) -> void:
	var attacker_name := attacker.display_name() if attacker != null else "---"
	mm.event("%s > %s" % [attacker_name, agent.display_name()])


func wants_respawn() -> bool:
	return false


func objective_for(agent: AgentBase) -> Dictionary:
	var best: AgentBase = null
	var best_d := INF
	for other in mm.agents:
		if other.team_id != agent.team_id and other.alive:
			var d := agent.global_position.distance_to(other.global_position)
			if d < best_d:
				best_d = d
				best = other
	if best != null:
		return {"pos": best.global_position, "type": "move"}
	var bases: Dictionary = mm.map_layout()["bases"]
	return {"pos": bases[agent.team_id], "type": "hold"}


func task_text() -> String:
	return L10n.t("task_eliminate")


func top_text() -> String:
	return "%s %d  •  %d:%d  •  %s" % [
		L10n.t("round"), round_num, wins[0], wins[1], L10n.fmt_time(int(round_left))]
