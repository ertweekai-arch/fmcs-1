class_name CapturePoint
extends Node3D
## Capturable zone with progress, ownership, visuals and an area trigger.

signal owner_changed(point: CapturePoint, team: int)
signal captured(point: CapturePoint, team: int)

const RADIUS := 4.0
const RATE := 22.0

var label := ""
var owner_team := -1
var progress := 0.0
var contested := false

var _area: Area3D
var _ring: MeshInstance3D
var _beam: MeshInstance3D
var _ring_mat: StandardMaterial3D
var _beam_mat: StandardMaterial3D


func setup(p_label: String) -> void:
	label = p_label


func _ready() -> void:
	_area = Area3D.new()
	_area.collision_layer = 0
	_area.collision_mask = 2
	var cs := CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = RADIUS
	shape.height = 4.0
	cs.shape = shape
	cs.position = Vector3(0, 2.0, 0)
	_area.add_child(cs)
	add_child(_area)

	_ring_mat = MaterialsLib.get_unshaded(Teams.NEUTRAL, 0.8).duplicate()
	var ring_mesh := TorusMesh.new()
	ring_mesh.inner_radius = RADIUS - 0.35
	ring_mesh.outer_radius = RADIUS
	ring_mesh.rings = 32
	_ring = MeshInstance3D.new()
	_ring.mesh = ring_mesh
	_ring.material_override = _ring_mat
	_ring.position = Vector3(0, 0.15, 0)
	add_child(_ring)

	_beam_mat = MaterialsLib.get_unshaded(Teams.NEUTRAL, 0.4).duplicate()
	_beam_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_beam_mat.albedo_color = Color(Teams.NEUTRAL, 0.16)
	var beam_mesh := CylinderMesh.new()
	beam_mesh.top_radius = RADIUS * 0.92
	beam_mesh.bottom_radius = RADIUS * 0.92
	beam_mesh.height = 7.0
	beam_mesh.radial_segments = 24
	_beam = MeshInstance3D.new()
	_beam.mesh = beam_mesh
	_beam.material_override = _beam_mat
	_beam.position = Vector3(0, 3.5, 0)
	add_child(_beam)


func _physics_process(delta: float) -> void:
	var counts := {0: 0, 1: 0}
	for body in _area.get_overlapping_bodies():
		var agent := body as AgentBase
		if agent != null and agent.alive and not agent.frozen and counts.has(agent.team_id):
			counts[agent.team_id] += 1

	var present := 0
	if counts[0] > 0:
		present += 1
	if counts[1] > 0:
		present += 1
	contested = present > 1

	var was_full := progress >= 100.0
	var changed := false
	if present == 1:
		var team := 0 if counts[0] > 0 else 1
		var mult := minf(1.0 + 0.5 * float(maxi(counts[team] - 1, 0)), 2.5)
		if team == owner_team:
			progress = minf(progress + RATE * mult * delta, 100.0)
		else:
			progress -= RATE * mult * delta
			if progress <= 0.0:
				progress = 0.0
				owner_team = team
				changed = true
				owner_changed.emit(self, team)
	elif present == 0 and owner_team != -1:
		progress = minf(progress + 4.0 * delta, 100.0)

	if changed:
		_refresh_visuals()
	if owner_team != -1 and progress >= 100.0 and not was_full and not contested:
		captured.emit(self, owner_team)


func refresh() -> void:
	_refresh_visuals()


func _refresh_visuals() -> void:
	var c := Teams.color(owner_team)
	_ring_mat.albedo_color = c
	_beam_mat.albedo_color = Color(c, 0.16 if owner_team != -1 else 0.08)
	_ring_mat.emission = c


func agents_inside() -> Array:
	var out: Array = []
	for body in _area.get_overlapping_bodies():
		var agent := body as AgentBase
		if agent != null and agent.alive:
			out.append(agent)
	return out


func status_color() -> Color:
	return Teams.color(owner_team)
