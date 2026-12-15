class_name PlayerController
extends AgentBase
## First-person player: WASD movement, sprint, crouch, jump, smooth mouse look,
## view-model with bob and recoil, "tag" fire, interactions on E.

signal health_changed(health: int)
signal hitmarker
signal interact_hint_changed(text: String)

const WALK_SPEED := 4.3
const RUN_SPEED := 7.2
const CROUCH_SPEED := 2.2
const ACCEL := 12.0
const AIR_ACCEL := 3.0
const JUMP_VELOCITY := 5.2
const STAND_HEIGHT := 1.8
const CROUCH_HEIGHT := 1.15

var camera: Camera3D
var camera_pivot: Node3D
var viewmodel: Node3D

var health := 100
var _pitch := 0.0
var _crouching := false
var _bob_time := 0.0
var _recoil := 0.0
var _shape: CollisionShape3D
var was_on_floor_last := true


func _ready() -> void:
	super._ready()
	add_to_group("players")
	agent_name = L10n.t("you")
	_build_body()
	_build_camera()
	_build_viewmodel()
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)


func _build_body() -> void:
	_shape = CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.35
	capsule.height = STAND_HEIGHT
	_shape.shape = capsule
	_shape.position = Vector3(0, STAND_HEIGHT * 0.5, 0)
	add_child(_shape)
	model = HumanoidModelGlb.new(team_id)
	model.visible = false
	add_child(model)


func _build_camera() -> void:
	camera_pivot = Node3D.new()
	camera_pivot.position = Vector3(0, 1.62, 0)
	add_child(camera_pivot)
	camera = Camera3D.new()
	camera.fov = 78.0
	camera.near = 0.08
	camera.far = float(Settings.video.get("draw_distance", 250.0))
	camera_pivot.add_child(camera)
	camera.current = true


func _build_viewmodel() -> void:
	viewmodel = Node3D.new()
	viewmodel.position = Vector3(0.26, -0.24, -0.42)
	camera.add_child(viewmodel)
	if not _build_rifle_viewmodel():
		_build_fallback_gun()

## Real rifle model from the Polygonal Modern Weapons pack, scaled and
## centered for a first-person view. Returns false when unavailable.
func _build_rifle_viewmodel() -> bool:
	var rifle_path := "res://assets/models/weapons/rifle_1.fbx"
	if not ResourceLoader.exists(rifle_path):
		return false
	var scene: PackedScene = load(rifle_path)
	if scene == null:
		return false
	var holder := Node3D.new()
	holder.position = Vector3(-0.04, -0.02, -0.45)
	holder.rotation.y = PI
	viewmodel.add_child(holder)
	var gun: Node3D = scene.instantiate()
	gun.scale = Vector3.ONE * 0.19
	holder.add_child(gun)
	var aabb := _gun_aabb(gun)
	if aabb.size.length() > 0.01:
		gun.position = -aabb.get_center()
	return true


func _gun_aabb(root: Node3D) -> AABB:
	var result := AABB()
	var first := true
	var stack: Array = [root]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is MeshInstance3D:
			var mi := n as MeshInstance3D
			var ab: AABB = mi.transform * mi.get_aabb()
			if first:
				result = ab
				first = false
			else:
				result = result.merge(ab)
		for c in n.get_children():
			stack.push_back(c)
	return result


## Simple procedural gun used only if the rifle model cannot be loaded.
func _build_fallback_gun() -> void:
	var dark := MaterialsLib.get_mat("metal", 1.0, Color(0.16, 0.17, 0.19))
	var accent := MaterialsLib.get_unshaded(Teams.color(team_id), 0.6)

	var body := MeshInstance3D.new()
	var body_mesh := BoxMesh.new()
	body_mesh.size = Vector3(0.07, 0.11, 0.62)
	body.mesh = body_mesh
	body.material_override = dark
	viewmodel.add_child(body)

	var barrel := MeshInstance3D.new()
	var barrel_mesh := CylinderMesh.new()
	barrel_mesh.top_radius = 0.018
	barrel_mesh.bottom_radius = 0.018
	barrel_mesh.height = 0.5
	barrel.mesh = barrel_mesh
	barrel.material_override = dark
	barrel.rotation = Vector3(deg_to_rad(90), 0, 0)
	barrel.position = Vector3(0, 0.02, -0.5)
	viewmodel.add_child(barrel)

	var mag := MeshInstance3D.new()
	var mag_mesh := BoxMesh.new()
	mag_mesh.size = Vector3(0.06, 0.16, 0.09)
	mag.mesh = mag_mesh
	mag.material_override = dark
	mag.position = Vector3(0, -0.12, -0.06)
	mag.rotation = Vector3(0.25, 0, 0)
	viewmodel.add_child(mag)

	var sight := MeshInstance3D.new()
	var sight_mesh := BoxMesh.new()
	sight_mesh.size = Vector3(0.025, 0.05, 0.12)
	sight.mesh = sight_mesh
	sight.material_override = accent
	sight.position = Vector3(0, 0.085, -0.1)
	viewmodel.add_child(sight)

	for arm_x in [-0.06, 0.09]:
		var arm := MeshInstance3D.new()
		var arm_mesh := CapsuleMesh.new()
		arm_mesh.radius = 0.045
		arm_mesh.height = 0.4
		arm.mesh = arm_mesh
		arm.material_override = MaterialsLib.get_mat("plaster", 1.0, Color(0.75, 0.6, 0.48))
		arm.position = Vector3(arm_x * 0.6 - 0.01, -0.08, 0.14)
		arm.rotation = Vector3(deg_to_rad(70), 0, 0)
		viewmodel.add_child(arm)


# ------------------------------------------------------------------ process

func _physics_process(delta: float) -> void:
	_tag_cd = maxf(_tag_cd - delta, 0.0)
	if not alive or frozen:
		velocity.x = move_toward(velocity.x, 0, ACCEL * delta)
		velocity.z = move_toward(velocity.z, 0, ACCEL * delta)
		if not is_on_floor():
			velocity.y -= _gravity() * delta
		move_and_slide()
		return

	_update_crouch(delta)
	_update_move(delta)
	_update_interact(delta)
	_update_viewmodel(delta)
	var hspeed := Vector2(velocity.x, velocity.z).length()
	_update_footsteps(delta, hspeed)


func _update_move(delta: float) -> void:
	var on_floor := is_on_floor()
	if on_floor:
		if Input.is_action_just_pressed("jump") and not _crouching:
			velocity.y = JUMP_VELOCITY
			GameAudio.play_sfx("jump")
	else:
		velocity.y -= _gravity() * delta

	var input_vec := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var forward := -transform.basis.z
	var right := transform.basis.x
	var wish := (right * input_vec.x + forward * (-input_vec.y))
	wish.y = 0.0
	wish = wish.normalized() if wish.length() > 0.01 else Vector3.ZERO

	var sprinting := Input.is_action_pressed("sprint") and input_vec.y < -0.1 and not _crouching
	var target_speed := RUN_SPEED if sprinting else (CROUCH_SPEED if _crouching else WALK_SPEED)
	if carrying:
		target_speed *= 0.78
	var accel := ACCEL if on_floor else AIR_ACCEL
	var target_vel := wish * target_speed
	velocity.x = move_toward(velocity.x, target_vel.x, accel * target_speed * delta * 0.6)
	velocity.z = move_toward(velocity.z, target_vel.z, accel * target_speed * delta * 0.6)

	move_and_slide()
	if is_on_floor() and not was_on_floor_last:
		GameAudio.play_sfx("land")
		if model:
			model.notify_land()
	was_on_floor_last = on_floor
	if model:
		model.set_locomotion(Vector2(velocity.x, velocity.z).length())
		model.set_crouched(_crouching)
		model.set_airborne(not is_on_floor())


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and alive and not frozen:
		var motion := event as InputEventMouseMotion
		var sens := 0.0022 * float(Settings.controls.get("mouse_sensitivity", 1.6))
		rotate_y(-motion.relative.x * sens)
		var pitch_dir := 1.0 if bool(Settings.controls.get("mouse_inverted", false)) else -1.0
		_pitch = clampf(_pitch + motion.relative.y * sens * pitch_dir, deg_to_rad(-89), deg_to_rad(89))
		camera_pivot.rotation.x = _pitch
	elif event.is_action_pressed("fire") and alive and not frozen:
		_try_fire()


func _gravity() -> float:
	return float(ProjectSettings.get_setting("physics/3d/default_gravity", 14.0))


func _update_crouch(delta: float) -> void:
	var want := Input.is_action_pressed("crouch") and is_on_floor()
	if want == _crouching:
		return
	_crouching = want
	var target_h := CROUCH_HEIGHT if _crouching else STAND_HEIGHT
	var capsule := _shape.shape as CapsuleShape3D
	capsule.height = target_h
	_shape.position = Vector3(0, target_h * 0.5, 0)
	var target_cam := 1.05 if _crouching else 1.62
	var tween := create_tween()
	tween.tween_property(camera_pivot, "position:y", target_cam, 0.12)


func _try_fire() -> void:
	if not can_fire():
		return
	var from := camera.global_position
	var dir := -camera.global_transform.basis.z
	_update_flash(from + dir * 0.6, dir)
	var hit_enemy := fire_tag(from, dir)
	if hit_enemy:
		hitmarker.emit()
	_recoil = 1.0
	var tween := create_tween()
	tween.tween_property(camera_pivot, "rotation:x", _pitch + 0.012, 0.04)
	tween.tween_property(camera_pivot, "rotation:x", _pitch, 0.12)


func _update_viewmodel(delta: float) -> void:
	var hspeed := Vector2(velocity.x, velocity.z).length()
	_bob_time += delta * (1.0 + hspeed * 1.4)
	var bob := Vector3(
		sin(_bob_time * 1.7) * 0.006 * minf(hspeed, 7.0),
		absf(cos(_bob_time * 1.7)) * 0.008 * minf(hspeed, 7.0) - 0.004,
		0.0)
	_recoil = maxf(_recoil - delta * 6.0, 0.0)
	viewmodel.position = Vector3(0.26, -0.24, -0.42) + bob + Vector3(0, 0, _recoil * 0.07)
	viewmodel.rotation.x = _recoil * 0.12


func _update_interact(_delta: float) -> void:
	var best: Node = null
	var best_dist := 2.6
	for node in get_tree().get_nodes_in_group("interactable"):
		if node is Node3D:
			var d := global_position.distance_to((node as Node3D).global_position)
			if d < best_dist and node.has_method("can_interact") and node.call("can_interact", self):
				best_dist = d
				best = node
	if best != null:
		interact_hint_changed.emit(str(best.call("interact_hint")))
		if Input.is_action_just_pressed("interact"):
			best.call("interact", self)
	else:
		interact_hint_changed.emit("")


func take_damage(amount: int) -> void:
	health = maxi(health - amount, 0)
	health_changed.emit(health)
