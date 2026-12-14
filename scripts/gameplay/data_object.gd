class_name DataObject
extends Node3D
## The data core for DATA RETRIEVAL: neutral pick-up, carry, drop on death,
## delivery is validated by the game mode.

signal picked_up(agent: AgentBase)
signal dropped(agent: AgentBase)

var carrier: AgentBase = null
var home_pos := Vector3.ZERO

var _mesh: MeshInstance3D
var _light: OmniLight3D


func _ready() -> void:
	add_to_group("interactable")
	add_to_group(AgentBase.GROUP_DATA_OBJECT)
	home_pos = global_position
	_mesh = MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = 0.32
	mesh.height = 0.64
	mesh.radial_segments = 24
	mesh.rings = 12
	_mesh.mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.4, 0.9, 1.0)
	mat.emission_enabled = true
	mat.emission = Color(0.3, 0.8, 1.0)
	mat.emission_energy_multiplier = 2.2
	mat.metallic = 0.6
	mat.roughness = 0.2
	_mesh.material_override = mat
	_mesh.position = Vector3(0, 1.1, 0)
	add_child(_mesh)
	_light = OmniLight3D.new()
	_light.light_color = Color(0.4, 0.8, 1.0)
	_light.light_energy = 1.6
	_light.omni_range = 7.0
	_light.position = Vector3(0, 1.2, 0)
	add_child(_light)


func _process(delta: float) -> void:
	if carrier != null and carrier.alive:
		global_position = carrier.global_position + Vector3(0, 1.9, 0)
		_mesh.rotation.y += delta * 2.0
		_mesh.position = Vector3.ZERO
	else:
		_mesh.position = Vector3(0, 1.1 + sin(Time.get_ticks_msec() / 1000.0 * 2.0) * 0.08, 0)
		_mesh.rotation.y += delta * 0.8


func can_interact(agent: AgentBase) -> bool:
	return carrier == null and agent.alive


func interact_hint() -> String:
	return L10n.t("pick_core")


func interact(agent: AgentBase) -> void:
	pick_up(agent)


func pick_up(agent: AgentBase) -> void:
	if carrier != null or not agent.alive:
		return
	carrier = agent
	agent.carrying = true
	GameAudio.play_sfx("pickup")
	picked_up.emit(agent)


func drop() -> void:
	if carrier == null:
		return
	var agent := carrier
	carrier = null
	agent.carrying = false
	global_position = agent.global_position + Vector3(0, 0.6, 0)
	GameAudio.play_sfx("ui_back")
	dropped.emit(agent)


func on_carrier_died(agent: AgentBase) -> void:
	if carrier == agent:
		drop()


func deliver() -> void:
	if carrier != null:
		carrier.carrying = false
	carrier = null
	global_position = home_pos
	GameAudio.play_sfx("deliver")
