class_name GameModeDataRetrieval
extends GameModeBase
## DATA RETRIEVAL: find the data core, carry it to the team base.
## Deliveries give big team points; the carrier is slower and drops the
## core when eliminated.

const DELIVERY_LIMIT := 3
const DELIVER_TEAM_POINTS := 100
const DELIVER_PERSONAL_POINTS := 50
const BASE_RADIUS := 4.0

var core: DataObject = null
var deliveries := {0: 0, 1: 0}


func mode_id() -> String:
	return "data_retrieval"


func start() -> void:
	core = DataObject.new()
	var spawn: Vector3 = mm.map_layout()["data_spawn"]
	mm.map_node.add_child(core)
	core.global_position = spawn
	core.dropped.connect(func(agent: AgentBase): mm.event("%s -> %s" % [agent.display_name(), L10n.t("task_find_core")]))


func stop() -> void:
	if core != null and is_instance_valid(core):
		core.queue_free()


func process_tick(_delta: float) -> void:
	if core == null:
		return
	if core.carrier == null:
		for agent in mm.agents:
			if agent.alive and not agent.frozen \
					and agent.global_position.distance_to(core.global_position) < 1.6:
				core.pick_up(agent)
				break
	if core.carrier == null:
		return
	var agent := core.carrier
	if not agent.alive:
		return
	var base: Vector3 = mm.map_layout()["bases"][agent.team_id]
	if agent.global_position.distance_to(base) <= BASE_RADIUS:
		deliveries[agent.team_id] += 1
		agent.add_score(DELIVER_PERSONAL_POINTS, "delivery")
		mm.add_team_score(agent.team_id, DELIVER_TEAM_POINTS)
		core.deliver()
		mm.event("%s -> %s" % [Teams.name(agent.team_id), L10n.t("deliveries")])
		if deliveries[agent.team_id] >= DELIVERY_LIMIT:
			mm.end_match(agent.team_id, "win_reason_score")


func on_agent_eliminated(agent: AgentBase, attacker: AgentBase) -> void:
	if core != null and core.carrier == agent:
		var who := attacker.display_name() if attacker != null else "---"
		mm.event("%s: %s" % [who, L10n.t("task_find_core")])


func objective_for(agent: AgentBase) -> Dictionary:
	if core == null:
		return {"pos": agent.global_position, "type": "patrol"}
	if agent.carrying:
		var base: Vector3 = mm.map_layout()["bases"][agent.team_id]
		return {"pos": base, "type": "move"}
	if core.carrier != null:
		if core.carrier.team_id == agent.team_id:
			var ally_base: Vector3 = mm.map_layout()["bases"][agent.team_id]
			return {"pos": ally_base, "type": "move"}
		return {"pos": core.carrier.global_position, "type": "move"}
	return {"pos": core.global_position, "type": "move"}


func wants_respawn() -> bool:
	return true


func task_text() -> String:
	var player: AgentBase = mm.player_agent
	if player != null and player.carrying:
		return L10n.t("carry_hint")
	if core != null and core.carrier != null and core.carrier.team_id == (player.team_id if player != null else 0):
		return L10n.t("task_defend_carrier")
	return L10n.t("task_find_core")


func top_text() -> String:
	return "%d / %d" % [deliveries[0], deliveries[1]]
