class_name NetGhost
extends AgentBase
## Network stand-in for an agent simulated on another machine (a remote
## player or a host-side bot). Interpolates to the last received state,
## plays fire visuals/sounds and mirrors death/respawn. Never simulates
## gameplay: the authoritative side decides everything.

var net_id := 0
var _target_pos := Vector3.ZERO
var _target_yaw := 0.0
var _has_state := false
var _moving := false
var _spawn_done := false


func _ready() -> void:
	super._ready()
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.35
	capsule.height = 1.8
	shape.shape = capsule
	shape.position = Vector3(0, 0.9, 0)
	add_child(shape)
	model = HumanoidModelGlb.new(team_id)
	add_child(model)
	set_physics_process(true)


func apply_state(pos: Vector3, yaw: float, weapon_index: int, moving: bool, carrying: bool) -> void:
	if not _has_state:
		_target_pos = pos
		_target_yaw = yaw
		global_position = pos
		rotation.y = yaw
		_has_state = true
	else:
		_target_pos = pos
		_target_yaw = yaw
	_moving = moving
	if weapon_index != weapon_index_of():
		set_weapon(weapon_index)
	if carrying != self.carrying:
		self.carrying = carrying


func weapon_index_of() -> int:
	return weapon_index


func _physics_process(delta: float) -> void:
	if not _has_state:
		return
	var k := 1.0 - exp(-14.0 * delta)
	global_position = global_position.lerp(_target_pos, k)
	rotation.y = lerp_angle(rotation.y, _target_yaw, k)
	if model != null:
		model.set_locomotion(12.0 if _moving else 0.0)


func play_fire(from: Vector3, to: Vector3) -> void:
	_spawn_tracer(from, to)
	_update_flash(from, (to - from).normalized())
	GameAudio.play_sfx("shot", self)


func play_death() -> void:
	alive = false
	if model != null:
		model.play_death()


func play_revive(pos: Vector3, yaw: float) -> void:
	alive = true
	frozen = false
	_target_pos = pos
	_target_yaw = yaw
	global_position = pos
	rotation.y = yaw
	_has_state = true
	if model != null:
		model.revive()
