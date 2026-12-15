class_name ViewArms
extends Node3D
## First-person arms driven by the ported two-bone IK rig: the right hand
## wraps the weapon's grip, the left hand the fore-end (a pistol's support
## hand cups the grip, a melee weapon is one-handed). Hand and shoulder
## points follow the per-weapon hold data in WeaponDefs.

const RIGGED_SCALE := 0.82
const GLOVE_COLOR := Color(0.35, 0.38, 0.42)
const SLEEVE_COLOR := Color(0.23, 0.27, 0.31)

var _right: ViewRiggedArm = null
var _left: ViewRiggedArm = null
var _armed := false


func _ready() -> void:
	_right = _build_arm()
	_left = _build_arm()
	_armed = _right != null and _right.is_ready() and _left != null and _left.is_ready()


func _build_arm() -> ViewRiggedArm:
	if not ResourceLoader.exists(WeaponDefs.ARMS_SCENE):
		return null
	var scene: PackedScene = load(WeaponDefs.ARMS_SCENE)
	if scene == null or not scene.can_instantiate():
		return null
	var arm := ViewRiggedArm.new()
	add_child(arm)
	if not arm.setup(scene.instantiate(), GLOVE_COLOR, SLEEVE_COLOR, 1):
		arm.queue_free()
		return null
	return arm


## Poses both arms for `def` whose model sits in `holder` (a child of the
## same space as this node). Called every frame; cheap bone math only.
func pose_for_weapon(holder: Node3D, def: Dictionary) -> void:
	if not _armed or holder == null:
		return
	var pose := str(def.get("pose", "rifle"))
	var scale_f := float(def.get("scale", 1.0))
	var center: Vector3 = holder.get_meta("aabb_center", Vector3.ZERO)
	var grip_local: Vector3 = ((def.get("grip", Vector3.ZERO) as Vector3) - center) * scale_f
	var fore_local: Vector3 = ((def.get("fore", Vector3.ZERO) as Vector3) - center) * scale_f
	var grip: Vector3 = holder.transform * grip_local
	var fore: Vector3 = holder.transform * fore_local
	var axis: Vector3 = holder.basis * (Vector3.UP if pose == "melee" else Vector3.BACK)
	if axis.length() < 0.001:
		axis = Vector3.BACK
	axis = axis.normalized()

	var hands := _hands_for(pose, grip, fore)
	var radius := float(def.get("grip_radius", 0.022))
	var open := 0.15 if pose == "melee" else 0.0
	_pose_arm(_right, hands["right_shoulder"], hands["right"], axis, false, radius, open, 1.0)
	if pose == "melee":
		_left.visible = false
	else:
		_left.visible = true
		var left_axis := axis if pose == "pistol" \
				else holder.basis * (Vector3.UP if pose == "melee" else Vector3.BACK)
		_pose_arm(_left, hands["left_shoulder"], hands["left"], left_axis, true, radius, open, -1.0)


func _pose_arm(arm: ViewRiggedArm, shoulder: Vector3, hand: Vector3, axis: Vector3,
		mirror: bool, radius: float, open: float, outward: float) -> void:
	if arm == null or not arm.is_ready():
		return
	var y := axis.normalized()
	var toward := shoulder - hand
	if toward.length() < 0.001:
		toward = Vector3.BACK
	var z := toward - y * toward.dot(y)
	if z.length() < 0.001:
		z = y.cross(Vector3.RIGHT)
	z = z.normalized()
	var x := y.cross(z)
	if mirror:
		x = -x
	arm.pose_arm(Basis(x, y, z), hand, shoulder, radius, RIGGED_SCALE, open, outward)


## Shoulder points sit below the bottom of the screen and in front of the
## near plane, so the arms enter from the bottom edge like in the source.
func _hands_for(pose: String, grip: Vector3, fore: Vector3) -> Dictionary:
	var right := grip
	var left: Vector3
	match pose:
		"pistol":
			left = grip + Vector3(-0.03, -0.035, -0.01)
		"melee":
			left = Vector3(-0.17, -0.23, -0.36)
		_:
			left = fore
	return {
		"right": right,
		"right_shoulder": Vector3(right.x + 0.08, -0.44, minf(right.z + 0.24, -0.09)),
		"left": left,
		"left_shoulder": Vector3(minf(left.x - 0.05, -0.05), -0.46, minf(left.z + 0.26, -0.09)),
	}
