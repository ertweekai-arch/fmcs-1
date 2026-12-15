class_name WeaponDefs
extends RefCounted
## Weapon catalogue. Models are CC0 GLBs from the MIT-licensed fc-weapons
## pack (textured, forward = -Z, real-world scale) and the rigged first-person
## arms come from the MIT-licensed zee-gs-weapons. Fire behaviour drives the
## elimination ("tag") combat: auto/semi/burst trigger, rate of fire, effective
## range, spread, aim-down-sights zoom, per-weapon recoil, magazine + reserve.
## `grip`/`fore` are model-space hold points for the first-person arms,
## `muzzle` is the model-space barrel tip for flashes and tracers.

const ARMS_SCENE := "res://assets/models/weapons/cc0/arms-rigged.glb"

const WEAPONS: Array[Dictionary] = [
	{
		"id": "rifle", "name": "AR RIFLE",
		"model": "res://assets/models/weapons/cc0/rifle.glb",
		"pose": "rifle", "auto": true, "cooldown": 0.095, "range": 60.0,
		"spread": 0.018, "ads_spread": 0.005, "zoom": 1.35,
		"scale": 1.0, "move_mult": 0.95, "recoil": 1.0,
		"mag_size": 30, "reserve": 120, "reload_time": 2.2,
		"recoil_v": 0.38, "recoil_h": 0.16, "bloom": 0.0035,
		"grip": Vector3(0, -0.115, -0.135), "fore": Vector3(0, 0.003, -0.350),
		"grip_radius": 0.022, "muzzle": Vector3(0, 0.029, -0.573),
		"flip": false, "vm_pos": Vector3(0.24, -0.22, -0.38), "vm_rot": Vector3(0, -6, 0), "vm_zback": 0.35,
		"hold": 0.95, "hold_left": 0.80,
	},
	{
		"id": "carbine", "name": "CARBINE",
		"model": "res://assets/models/weapons/cc0/carbine.glb",
		"pose": "rifle", "auto": false, "burst": 3, "cooldown": 0.075, "range": 55.0,
		"spread": 0.016, "ads_spread": 0.005, "zoom": 1.3,
		"scale": 1.0, "move_mult": 1.0, "recoil": 0.7,
		"mag_size": 24, "reserve": 96, "reload_time": 2.0,
		"recoil_v": 0.28, "recoil_h": 0.12, "bloom": 0.003,
		"grip": Vector3(0, -0.06, -0.07), "fore": Vector3(0, 0.022, -0.280),
		"grip_radius": 0.022, "muzzle": Vector3(-0.001, 0.051, -0.477),
		"flip": false, "vm_pos": Vector3(0.24, -0.22, -0.36), "vm_rot": Vector3(0, -6, 0), "vm_zback": 0.33,
		"hold": 0.95, "hold_left": 0.80,
	},
	{
		"id": "smg", "name": "SMG-9",
		"model": "res://assets/models/weapons/cc0/smg.glb",
		"pose": "rifle", "auto": true, "cooldown": 0.07, "range": 35.0,
		"spread": 0.03, "ads_spread": 0.012, "zoom": 1.2,
		"scale": 1.0, "move_mult": 1.0, "recoil": 0.7,
		"mag_size": 35, "reserve": 140, "reload_time": 1.9,
		"recoil_v": 0.30, "recoil_h": 0.20, "bloom": 0.0028,
		"grip": Vector3(0, -0.08, -0.10), "fore": Vector3(0, -0.119, -0.210),
		"grip_radius": 0.022, "muzzle": Vector3(0, 0.049, -0.387),
		"flip": false, "vm_pos": Vector3(0.23, -0.21, -0.34), "vm_rot": Vector3(0, -6, 0), "vm_zback": 0.30,
		"hold": 0.92, "hold_left": 0.78,
	},
	{
		"id": "shotgun", "name": "PUMP SHOTGUN",
		"model": "res://assets/models/weapons/cc0/pump_shotgun.glb",
		"pose": "rifle", "auto": false, "cooldown": 0.9, "range": 18.0,
		"spread": 0.075, "ads_spread": 0.045, "zoom": 1.1,
		"scale": 1.0, "move_mult": 0.92, "recoil": 2.2,
		"mag_size": 6, "reserve": 24, "reload_time": 3.0,
		"recoil_v": 1.5, "recoil_h": 0.3, "bloom": 0.002,
		"grip": Vector3(0, -0.075, -0.02), "fore": Vector3(0, -0.03, -0.42),
		"grip_radius": 0.026, "muzzle": Vector3(0, 0.040, -0.648),
		"flip": false, "vm_pos": Vector3(0.24, -0.23, -0.38), "vm_rot": Vector3(0, -6, 0), "vm_zback": 0.34,
		"hold": 1.0, "hold_left": 0.85,
	},
	{
		"id": "lmg", "name": "SUPPORT LMG",
		"model": "res://assets/models/weapons/cc0/lmg.glb",
		"pose": "heavy", "auto": true, "cooldown": 0.105, "range": 70.0,
		"spread": 0.04, "ads_spread": 0.018, "zoom": 1.3,
		"scale": 1.0, "move_mult": 0.82, "recoil": 1.5,
		"mag_size": 80, "reserve": 240, "reload_time": 4.6,
		"recoil_v": 0.42, "recoil_h": 0.28, "bloom": 0.0032,
		"grip": Vector3(0, 0.02, -0.15), "fore": Vector3(0, 0.034, -0.482),
		"grip_radius": 0.028, "muzzle": Vector3(0, 0.100, -0.769),
		"flip": false, "vm_pos": Vector3(0.22, -0.24, -0.36), "vm_rot": Vector3(0, -6, 0), "vm_zback": 0.30,
		"hold": 1.0, "hold_left": 0.85,
	},
	{
		"id": "marksman", "name": "MARKSMAN DMR",
		"model": "res://assets/models/weapons/cc0/marksman.glb",
		"pose": "rifle", "auto": false, "cooldown": 0.5, "range": 90.0,
		"spread": 0.01, "ads_spread": 0.002, "zoom": 2.4,
		"scale": 1.0, "move_mult": 0.9, "recoil": 1.8,
		"mag_size": 10, "reserve": 40, "reload_time": 2.6,
		"recoil_v": 1.3, "recoil_h": 0.2, "bloom": 0.006,
		"grip": Vector3(0, -0.04, -0.16), "fore": Vector3(0, 0.0, -0.50),
		"grip_radius": 0.022, "muzzle": Vector3(0, 0.0415, -0.840),
		"flip": false, "vm_pos": Vector3(0.24, -0.22, -0.38), "vm_rot": Vector3(0, -6, 0), "vm_zback": 0.33,
		"hold": 0.98, "hold_left": 0.82,
	},
	{
		"id": "revolver", "name": "REVOLVER",
		"model": "res://assets/models/weapons/cc0/revolver.glb",
		"pose": "pistol", "auto": false, "cooldown": 0.45, "range": 40.0,
		"spread": 0.014, "ads_spread": 0.006, "zoom": 1.25,
		"scale": 1.0, "move_mult": 1.02, "recoil": 1.6,
		"mag_size": 6, "reserve": 24, "reload_time": 3.4,
		"recoil_v": 1.1, "recoil_h": 0.22, "bloom": 0.005,
		"grip": Vector3(0, -0.05, -0.01), "fore": Vector3(0, -0.085, 0.0),
		"grip_radius": 0.024, "muzzle": Vector3(0, 0.045, -0.24),
		"flip": false, "vm_pos": Vector3(0.20, -0.20, -0.30), "vm_rot": Vector3(0, -4, 0), "vm_zback": 0.14,
		"hold": 0.95, "hold_left": 0.4,
	},
	{
		"id": "pistol", "name": "9MM PISTOL",
		"model": "res://assets/models/weapons/cc0/pistol_ph.glb",
		"pose": "pistol", "auto": false, "cooldown": 0.28, "range": 30.0,
		"spread": 0.026, "ads_spread": 0.010, "zoom": 1.15,
		"scale": 1.0, "move_mult": 1.05, "recoil": 0.8,
		"mag_size": 12, "reserve": 48, "reload_time": 1.6,
		"recoil_v": 0.55, "recoil_h": 0.14, "bloom": 0.004,
		"grip": Vector3(0, -0.055, 0.02), "fore": Vector3(0, -0.09, 0.0),
		"grip_radius": 0.024, "muzzle": Vector3(0, 0.05, -0.16),
		"flip": false, "vm_pos": Vector3(0.20, -0.20, -0.30), "vm_rot": Vector3(0, -4, 0), "vm_zback": 0.14,
		"hold": 0.95, "hold_left": 0.35,
	},
	{
		"id": "knife", "name": "COMBAT KNIFE",
		"model": "res://assets/models/weapons/cc0/combat_knife.glb",
		"pose": "melee", "auto": false, "cooldown": 0.55, "range": 2.4,
		"spread": 0.0, "ads_spread": 0.0, "zoom": 1.0,
		"scale": 1.0, "move_mult": 1.1, "recoil": 0.3,
		"mag_size": 0, "reserve": 0, "reload_time": 0.0,
		"recoil_v": 0.15, "recoil_h": 0.05, "bloom": 0.0,
		"grip": Vector3(0, 0.01, 0.0), "fore": Vector3(0, 0.01, 0.0),
		"grip_radius": 0.018, "muzzle": Vector3.ZERO,
		"flip": false, "vm_pos": Vector3(0.26, -0.24, -0.32), "vm_rot": Vector3(-35, -20, 0), "vm_zback": 0.12,
		"hold": 0.9, "hold_left": 0.4,
	},
]

const GRIP_POS := Vector3(0.28, 1.12, -0.32)


static func count() -> int:
	return WEAPONS.size()


static func get_def(index: int) -> Dictionary:
	if WEAPONS.is_empty():
		return {}
	var i := wrapi(index, 0, WEAPONS.size())
	return WEAPONS[i]


static func fire_mode(def: Dictionary) -> String:
	if int(def.get("burst", 0)) > 0:
		return "BURST"
	return "AUTO" if bool(def.get("auto", false)) else "SEMI"


## Loads the weapon GLB and centres it on the receiver so the per-weapon
## grip/fore/muzzle points (model space) stay valid relative to the holder.
static func build_model(def: Dictionary) -> Node3D:
	var holder := Node3D.new()
	var path: String = def.get("model", "")
	if path.is_empty() or not ResourceLoader.exists(path):
		push_warning("WeaponDefs: model missing " + path)
		_build_fallback(holder)
		holder.set_meta("scaled_size", Vector3(0.06, 0.1, 0.55))
		holder.set_meta("aabb_center", Vector3.ZERO)
		return holder
	var scene: PackedScene = load(path)
	if scene != null and scene.can_instantiate():
		var model: Node3D = scene.instantiate()
		var aabb := combined_aabb(model)
		var scale_f := float(def.get("scale", 1.0))
		model.scale = Vector3.ONE * scale_f
		holder.add_child(model)
		if aabb.size.length() > 0.01:
			model.position = -aabb.get_center() * scale_f
		holder.set_meta("scaled_size", aabb.size * scale_f)
		holder.set_meta("aabb_center", aabb.get_center())
		var muzzle: Vector3 = def.get("muzzle", Vector3.ZERO)
		holder.set_meta("muzzle_local", (muzzle - aabb.get_center()) * scale_f)
	else:
		_build_fallback(holder)
		holder.set_meta("scaled_size", Vector3(0.06, 0.1, 0.55))
		holder.set_meta("aabb_center", Vector3.ZERO)
	if bool(def.get("flip", false)):
		holder.rotation.y = PI
	return holder


## Simple procedural gun used only when a weapon model cannot be loaded.
static func _build_fallback(holder: Node3D) -> void:
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color(0.16, 0.17, 0.19)
	dark.roughness = 0.5
	var body := MeshInstance3D.new()
	var body_mesh := BoxMesh.new()
	body_mesh.size = Vector3(0.06, 0.1, 0.55)
	body.mesh = body_mesh
	body.material_override = dark
	holder.add_child(body)
	var barrel := MeshInstance3D.new()
	var barrel_mesh := CylinderMesh.new()
	barrel_mesh.top_radius = 0.016
	barrel_mesh.bottom_radius = 0.016
	barrel_mesh.height = 0.4
	barrel.mesh = barrel_mesh
	barrel.material_override = dark
	barrel.rotation = Vector3(deg_to_rad(90), 0, 0)
	barrel.position = Vector3(0, 0.02, -0.4)
	holder.add_child(barrel)


static func combined_aabb(root: Node3D) -> AABB:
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
