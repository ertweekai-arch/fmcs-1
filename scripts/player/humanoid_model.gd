class_name HumanoidModel
extends Node3D
## Procedural low-poly humanoid: head, torso, vest, arms and legs.
## Animations (idle, walk, run, crouch, jump, land, death) are driven
## procedurally in _process, so no external animation assets are required.

const HEIGHT := 1.8

var _pelvis: Node3D
var _torso: MeshInstance3D
var _vest: MeshInstance3D
var _head: Node3D
var _arm_l: Node3D
var _arm_r: Node3D
var _leg_l: Node3D
var _leg_r: Node3D

var _phase := 0.0
var _speed := 0.0
var _crouched := false
var _airborne := false
var _land_timer := 0.0
var _dead := false
var _team_id := 0


func _init(team_id := 0) -> void:
	_team_id = team_id
	_build()


func _build() -> void:
	var skin := _mat(Color(0.78, 0.62, 0.5))
	var cloth := _mat(Color(0.24, 0.26, 0.3))
	var team_color := Teams.color(_team_id)
	var team_mat := _mat(team_color)
	var dark := _mat(Color(0.12, 0.13, 0.15))

	_pelvis = Node3D.new()
	_pelvis.position = Vector3(0, 0.95, 0)
	add_child(_pelvis)

	_torso = _box(Vector3(0.4, 0.55, 0.24), cloth)
	_torso.position = Vector3(0, 0.28, 0)
	_pelvis.add_child(_torso)

	_vest = _box(Vector3(0.44, 0.4, 0.3), team_mat)
	_vest.position = Vector3(0, 0.34, 0)
	_pelvis.add_child(_vest)

	_head = Node3D.new()
	_head.position = Vector3(0, 0.62, 0)
	_pelvis.add_child(_head)
	var skull := MeshInstance3D.new()
	var skull_mesh := SphereMesh.new()
	skull_mesh.radius = 0.125
	skull_mesh.height = 0.25
	skull.mesh = skull_mesh
	skull.material_override = skin
	_head.add_child(skull)
	var visor := MeshInstance3D.new()
	var visor_mesh := BoxMesh.new()
	visor_mesh.size = Vector3(0.22, 0.07, 0.06)
	visor.mesh = visor_mesh
	visor.material_override = dark
	visor.position = Vector3(0, 0.02, 0.11)
	_head.add_child(visor)

	_arm_l = _limb(Vector3(-0.29, 0.5, 0), Vector3(0.07, 0.58, 0.07), cloth, Vector3.DOWN, 0.27)
	_arm_r = _limb(Vector3(0.29, 0.5, 0), Vector3(0.07, 0.58, 0.07), cloth, Vector3.DOWN, 0.27)
	_leg_l = _limb(Vector3(-0.11, 0.0, 0), Vector3(0.09, 0.92, 0.09), dark, Vector3.DOWN, 0.46)
	_leg_r = _limb(Vector3(0.11, 0.0, 0), Vector3(0.09, 0.92, 0.09), dark, Vector3.DOWN, 0.46)


func _limb(pivot_pos: Vector3, size: Vector3, mat: Material, dir: Vector3, offset: float) -> Node3D:
	var pivot := Node3D.new()
	pivot.position = pivot_pos
	add_child(pivot)
	var mesh := MeshInstance3D.new()
	var capsule := CapsuleMesh.new()
	capsule.radius = size.x * 0.5
	capsule.height = size.y
	mesh.mesh = capsule
	mesh.material_override = mat
	mesh.position = dir * offset
	pivot.add_child(mesh)
	return pivot


func _box(size: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mi.mesh = box
	mi.material_override = mat
	return mi


func _mat(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.75
	return m


# ------------------------------------------------------------------ animation

func _process(delta: float) -> void:
	if _dead:
		return
	_phase += delta * (2.0 + _speed * 1.6)
	_land_timer = maxf(_land_timer - delta, 0.0)

	if _airborne:
		_pose_air()
	elif _land_timer > 0.0:
		_pose_land()
	elif _crouched:
		_pose_crouch()
	elif _speed > 4.5:
		_pose_run()
	elif _speed > 0.4:
		_pose_walk()
	else:
		_pose_idle()


func _pose_idle() -> void:
	var sway := sin(_phase * 0.6) * 0.03
	_arm_l.rotation.x = sway
	_arm_r.rotation.x = -sway
	_leg_l.rotation.x = 0.0
	_leg_r.rotation.x = 0.0
	_pelvis.position.y = 0.95 + sin(_phase * 0.8) * 0.012
	_pelvis.rotation.z = 0.0


func _pose_walk() -> void:
	var swing := sin(_phase) * 0.55
	_leg_l.rotation.x = swing
	_leg_r.rotation.x = -swing
	_arm_l.rotation.x = -swing * 0.6
	_arm_r.rotation.x = swing * 0.6
	_pelvis.position.y = 0.95 + absf(cos(_phase)) * 0.03
	_pelvis.rotation.z = sin(_phase) * 0.03


func _pose_run() -> void:
	var swing := sin(_phase * 1.35) * 0.85
	_leg_l.rotation.x = swing
	_leg_r.rotation.x = -swing
	_arm_l.rotation.x = -swing * 0.8
	_arm_r.rotation.x = swing * 0.8
	_torso.rotation.x = 0.12
	_pelvis.position.y = 0.95 + absf(cos(_phase * 1.35)) * 0.05


func _pose_crouch() -> void:
	_pelvis.position.y = 0.62
	_leg_l.rotation.x = -1.1
	_leg_r.rotation.x = 0.5
	_arm_l.rotation.x = -0.5
	_arm_r.rotation.x = -0.5
	_torso.rotation.x = 0.2


func _pose_air() -> void:
	_leg_l.rotation.x = -0.5
	_leg_r.rotation.x = 0.25
	_arm_l.rotation.x = -0.9
	_arm_r.rotation.x = -0.9
	_torso.rotation.x = 0.05


func _pose_land() -> void:
	_pelvis.position.y = 0.78
	_leg_l.rotation.x = -0.7
	_leg_r.rotation.x = -0.7
	_arm_l.rotation.x = -0.3
	_arm_r.rotation.x = -0.3


# --------------------------------------------------------------------- inputs

func set_locomotion(speed: float) -> void:
	_speed = maxf(speed, 0.0)


func set_crouched(crouched: bool) -> void:
	_crouched = crouched


func set_airborne(airborne: bool) -> void:
	if airborne and not _airborne:
		_phase = 0.0
	_airborne = airborne


func notify_land() -> void:
	_airborne = false
	_land_timer = 0.28


func play_death() -> void:
	_dead = true
	var tween := create_tween()
	tween.tween_property(self, "rotation:x", -PI * 0.5, 0.4).set_trans(Tween.TRANS_QUAD)
	tween.parallel().tween_property(self, "position:y", 0.12, 0.4)


func revive() -> void:
	_dead = false
	rotation = Vector3.ZERO
	position.y = 0.0
	visible = true


func eye_level() -> float:
	return 0.95 + 0.62 if not _crouched else 0.62 + 0.5
