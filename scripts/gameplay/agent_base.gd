class_name AgentBase
extends CharacterBody3D
## Shared base for the player and bots: team identity, elimination ("tagging"),
## personal stats, footsteps, fire logic with tracers and muzzle flash.

signal died(agent: AgentBase, attacker)

const TAG_RANGE := 45.0
const TAG_COOLDOWN := 0.5
const GROUP_DATA_OBJECT := "data_object"

var team_id := 0
var agent_name := "Agent"
var alive := true
var frozen := false
var carrying := false
var stats := {"tags": 0, "deaths": 0, "captures": 0, "deliveries": 0, "score": 0}
var model: HumanoidModelGlb

var _tag_cd := 0.0
var _foot_accum := 0.0


func _ready() -> void:
	add_to_group("agents")
	collision_layer = 2
	collision_mask = 1 | 2


func setup_agent(p_team: int, p_name: String) -> void:
	team_id = p_team
	agent_name = p_name


func is_alive() -> bool:
	return alive


func get_team_id() -> int:
	return team_id


func display_name() -> String:
	return agent_name


func personal_stats() -> Dictionary:
	return stats.duplicate()


func add_score(points: int, kind := "") -> void:
	stats["score"] += points
	match kind:
		"capture":
			stats["captures"] += 1
		"delivery":
			stats["deliveries"] += 1


func eliminate(attacker) -> void:
	if not alive:
		return
	alive = false
	frozen = true
	stats["deaths"] += 1
	if attacker != null and attacker != self and attacker is AgentBase and (attacker as AgentBase).team_id != team_id:
		(attacker as AgentBase).add_score(15, "")
		(attacker as AgentBase).stats["tags"] += 1
		GameAudio.play_sfx("hit")
	if carrying:
		carrying = false
		get_tree().call_group(GROUP_DATA_OBJECT, "on_carrier_died", self)
	if model != null:
		model.play_death()
	GameAudio.play_sfx("land", self)
	died.emit(self, attacker)


func revive_at(pos: Vector3, yaw: float) -> void:
	global_position = pos + Vector3(0, 0.1, 0)
	rotation.y = yaw
	velocity = Vector3.ZERO
	alive = true
	frozen = false
	_tag_cd = 0.6
	if model != null:
		model.revive()


func can_fire() -> bool:
	return alive and not frozen and _tag_cd <= 0.0


## Raycast "tag" shot. Returns true when an enemy was eliminated.
func fire_tag(from_pos: Vector3, dir: Vector3) -> bool:
	if not can_fire():
		return false
	_tag_cd = TAG_COOLDOWN
	GameAudio.play_sfx("shot", self)
	var space := get_world_3d().direct_space_state
	var query := PhysicsRayQueryParameters3D.create(from_pos, from_pos + dir * TAG_RANGE, 1 | 2, [get_rid()])
	var hit := space.intersect_ray(query)
	var end_pos := from_pos + dir * TAG_RANGE
	if hit:
		end_pos = hit["position"]
	_spawn_tracer(from_pos + dir * 0.6 + Vector3(0, -0.06, 0), end_pos)
	if hit and hit["collider"] is AgentBase:
		var target := hit["collider"] as AgentBase
		if target.team_id != team_id and target.alive:
			target.eliminate(self)
			return true
	return false


func _spawn_tracer(from: Vector3, to: Vector3) -> void:
	var dist := from.distance_to(to)
	if dist < 0.5:
		return
	var mi := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.02
	mesh.bottom_radius = 0.02
	mesh.height = 1.0
	mesh.radial_segments = 6
	mi.mesh = mesh
	mi.material_override = MaterialsLib.get_unshaded(Color(1.0, 0.9, 0.55), 3.0)
	get_tree().current_scene.add_child(mi)
	var mid := (from + to) * 0.5
	var q := Quaternion(Vector3.UP, (to - from).normalized())
	mi.global_transform = Transform3D(Basis(q).scaled(Vector3(1, dist, 1)), mid)
	var tween := mi.create_tween()
	tween.tween_property(mi, "transparency", 1.0, 0.12)
	tween.tween_callback(mi.queue_free)


func _update_flash(from_pos: Vector3, dir: Vector3) -> void:
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.8, 0.4)
	light.light_energy = 2.5
	light.omni_range = 7.0
	light.position = from_pos + dir * 0.5
	get_tree().current_scene.add_child(light)
	var tween := light.create_tween()
	tween.tween_property(light, "light_energy", 0.0, 0.08)
	tween.tween_callback(light.queue_free)


func _update_footsteps(delta: float, horizontal_speed: float) -> void:
	_tag_cd = maxf(_tag_cd - delta, 0.0)
	if not alive or frozen or horizontal_speed < 1.0:
		_foot_accum = 0.0
		return
	_foot_accum += horizontal_speed * delta
	var stride := 2.4 if horizontal_speed > 4.5 else 1.9
	if _foot_accum >= stride:
		_foot_accum = 0.0
		GameAudio.footstep(_ground_surface(), self)


func _ground_surface() -> String:
	var space := get_world_3d().direct_space_state
	var query := PhysicsRayQueryParameters3D.create(
		global_position + Vector3(0, 0.5, 0), global_position + Vector3(0, -1.2, 0), 1)
	var hit := space.intersect_ray(query)
	if hit and hit["collider"] != null and (hit["collider"] as Node).has_meta("surface"):
		return str((hit["collider"] as Node).get_meta("surface"))
	return "concrete"
