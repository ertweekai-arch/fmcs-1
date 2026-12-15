class_name MapBuilder
extends Node3D
## Base class for all maps. Provides procedural construction helpers:
## textured boxes with colliders, buildings with doors/windows/roofs,
## stairs, ramps, props, lights, environment and a baked NavigationMesh.
## Subclasses override build() and fill `layout`.

var world: Node3D
var nav_region: NavigationRegion3D
var sun: DirectionalLight3D
var _env: Environment

## Static box visuals are batched per (material, uv) into one ArrayMesh to
## cut draw calls: hundreds of MapBuilder boxes collapse into a handful of
## merged meshes. Colliders stay per-box (cheap BoxShape3D).
var _batches := {}

var layout := {
	"team_spawns": {0: [], 1: []},
	"capture_points": [],
	"data_spawn": Vector3.ZERO,
	"bases": {0: Vector3.ZERO, 1: Vector3.ZERO},
	"patrol_points": [],
	"ambient": "ambient_wind",
	"map_title": "MAP",
}


func _ready() -> void:
	world = Node3D.new()
	world.name = "World"
	nav_region = NavigationRegion3D.new()
	nav_region.name = "Navigation"
	nav_region.navigation_mesh = _make_nav_mesh()
	nav_region.add_child(world)
	add_child(nav_region)
	setup_environment()
	build()
	_flush_batches()
	bake_nav_blocking()


func _make_nav_mesh() -> NavigationMesh:
	var nm := NavigationMesh.new()
	nm.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	nm.geometry_source_geometry_mode = NavigationMesh.SOURCE_GEOMETRY_ROOT_NODE_CHILDREN
	nm.agent_radius = 0.45
	nm.agent_height = 1.9
	nm.agent_max_climb = 0.55
	nm.agent_max_slope = 46.0
	nm.cell_size = 0.25
	nm.cell_height = 0.25
	return nm


func bake_nav_blocking() -> void:
	if nav_region == null:
		return
	nav_region.bake_navigation_mesh(false)


func nav_ready() -> bool:
	return nav_region != null and nav_region.navigation_mesh != null \
		and not nav_region.navigation_mesh.get_polygon_count() == 0


# ------------------------------------------------------------- overridables

func build() -> void:
	pass


func setup_environment() -> void:
	pass


# ------------------------------------------------------------ map assembly

func add_spawn(team_id: int, pos: Vector3, yaw := 0.0) -> void:
	var arr: Array = layout["team_spawns"][team_id]
	arr.append({"pos": pos, "yaw": yaw})


func add_capture_point(pos: Vector3, label := "") -> void:
	(layout["capture_points"] as Array).append({"pos": pos, "label": label})


func add_patrol(pos: Vector3) -> void:
	(layout["patrol_points"] as Array).append(pos)


# ------------------------------------------------------------------ geometry

func box(center: Vector3, size: Vector3, mat_name: String, uv := 2.0, collide := true, rot_y := 0.0, rot_x := 0.0, surface := "", batch := true) -> MeshInstance3D:
	var holder := Node3D.new()
	holder.position = center
	holder.rotation = Vector3(rot_x, rot_y, 0)
	world.add_child(holder)
	if collide:
		holder.add_child(_collider_box(size, mat_name if surface == "" else surface))
	if not batch:
		var mi := MeshInstance3D.new()
		var mesh := BoxMesh.new()
		mesh.size = size
		mi.mesh = mesh
		mi.material_override = MaterialsLib.get_mat(mat_name, uv)
		holder.add_child(mi)
		return mi
	var key := "%s|%.3f" % [mat_name, uv]
	if not _batches.has(key):
		_batches[key] = {"mat_name": mat_name, "uv": uv, "items": []}
	(_batches[key]["items"] as Array).append({"center": center, "size": size, "rot": Vector3(rot_x, rot_y, 0)})
	var dummy := MeshInstance3D.new()
	holder.add_child(dummy)
	return dummy


## Merges every batched box into one ArrayMesh per (material, uv) group.
func _flush_batches() -> void:
	for key: String in _batches:
		var b: Dictionary = _batches[key]
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for item: Dictionary in b["items"]:
			_add_box_faces(st, item["center"], item["size"], item["rot"], float(b["uv"]))
		st.generate_tangents()
		var mesh := st.commit()
		if mesh == null:
			continue
		var mi := MeshInstance3D.new()
		mi.name = "Batch_%s" % b["mat_name"]
		mi.mesh = mesh
		mi.material_override = MaterialsLib.get_mat(str(b["mat_name"]), 1.0)
		world.add_child(mi)
	_batches.clear()


## Appends the 6 textured faces of one (possibly rotated) box. UV tiling is
## baked into vertices so the shared material keeps uv1_scale = 1.
func _add_box_faces(st: SurfaceTool, center: Vector3, size: Vector3, rot: Vector3, uv: float) -> void:
	var basis := Basis.from_euler(rot)
	var hx := size.x * 0.5
	var hy := size.y * 0.5
	var hz := size.z * 0.5
	var faces := [
		[Vector3(1, 0, 0), Vector3(hx, -hy, hz), Vector3(0, 0, -2 * hz), Vector3(0, 2 * hy, 0)],
		[Vector3(-1, 0, 0), Vector3(-hx, -hy, -hz), Vector3(0, 0, 2 * hz), Vector3(0, 2 * hy, 0)],
		[Vector3(0, 1, 0), Vector3(-hx, hy, hz), Vector3(2 * hx, 0, 0), Vector3(0, 0, -2 * hz)],
		[Vector3(0, -1, 0), Vector3(-hx, -hy, -hz), Vector3(2 * hx, 0, 0), Vector3(0, 0, 2 * hz)],
		[Vector3(0, 0, 1), Vector3(-hx, -hy, hz), Vector3(2 * hx, 0, 0), Vector3(0, 2 * hy, 0)],
		[Vector3(0, 0, -1), Vector3(hx, -hy, -hz), Vector3(-2 * hx, 0, 0), Vector3(0, 2 * hy, 0)],
	]
	var corner_uvs := [Vector2(0, 0), Vector2(uv, 0), Vector2(uv, uv), Vector2(0, uv)]
	for f: Array in faces:
		var n: Vector3 = basis * (f[0] as Vector3)
		var o: Vector3 = basis * (f[1] as Vector3) + center
		var e1: Vector3 = basis * (f[2] as Vector3)
		var e2: Vector3 = basis * (f[3] as Vector3)
		var corners := [o, o + e1, o + e1 + e2, o + e2]
		for idx: int in [0, 1, 2, 0, 2, 3]:
			st.set_normal(n)
			st.set_uv(corner_uvs[idx])
			st.add_vertex(corners[idx])


func ground(center: Vector3, size: Vector3, mat_name: String, uv := 8.0, surface := "") -> MeshInstance3D:
	return box(center, size, mat_name, uv, true, 0.0, 0.0, surface)


func cylinder(center: Vector3, radius: float, height: float, mat_name: String, uv := 2.0, collide := true, surface := "") -> MeshInstance3D:
	var holder := Node3D.new()
	holder.position = center
	world.add_child(holder)
	var mi := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = 16
	mi.mesh = mesh
	mi.material_override = MaterialsLib.get_mat(mat_name, uv)
	holder.add_child(mi)
	if collide:
		var body := StaticBody3D.new()
		body.collision_layer = 1
		body.set_meta("surface", mat_name if surface == "" else surface)
		holder.add_child(body)
		var cs := CollisionShape3D.new()
		var shape := CylinderShape3D.new()
		shape.radius = radius
		shape.height = height
		cs.shape = shape
		body.add_child(cs)
	return mi


func _collider_box(size: Vector3, surface: String) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	body.set_meta("surface", _surface_of(surface))
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	cs.shape = shape
	body.add_child(cs)
	return body


func _surface_of(mat_name: String) -> String:
	match mat_name:
		"brick", "plaster", "concrete", "tile_floor", "rock":
			return "concrete"
		"sand", "dirt":
			return "sand"
		"metal", "hazard_metal", "rust", "glass":
			return "metal"
		"wood":
			return "wood"
		"asphalt":
			return "concrete"
		_:
			return "concrete"


# --------------------------------------------------------------- buildings

## Rectangular building with an optional doorway on one side, windows,
## flat roof with parapet. center is the footprint center at ground level.
func building(center: Vector3, w: float, d: float, h: float, mat_name: String, opts := {}) -> void:
	var door: String = opts.get("door", "")
	var windows: bool = opts.get("windows", true)
	var roof: bool = opts.get("roof", true)
	var parapet: bool = opts.get("parapet", false)
	var wall_t := 0.4
	var door_w: float = opts.get("door_w", 2.0)
	var door_h: float = opts.get("door_h", 2.6)
	var uv := maxf(h, w) * 0.25

	# North / South walls (along X)
	for side: int in [-1, 1]:
		var z := center.z + float(side) * (d * 0.5)
		var key := "n" if side == -1 else "s"
		_wall_with_door(Vector3(center.x, center.y, z), w, h, wall_t, 0.0,
			door if key == door else "", door_w, door_h, mat_name, uv)
	# East / West walls (along Z)
	for side: int in [-1, 1]:
		var x := center.x + float(side) * (w * 0.5)
		var key := "e" if side == 1 else "w"
		_wall_with_door(Vector3(x, center.y, center.z), d, h, wall_t, 90.0,
			door if key == door else "", door_w, door_h, mat_name, uv)

	if windows:
		var floors := maxi(int(h / 3.2), 1)
		for floor_i: int in floors:
			var wy := center.y + 1.6 + float(floor_i) * 3.2
			if wy + 0.8 > center.y + h - 0.4:
				break
			var wn := maxi(int(w / 3.0), 1)
			for i: int in wn:
				var wx := center.x - w * 0.5 + float(i + 1) * w / float(wn + 1)
				box(Vector3(wx, wy, center.z - d * 0.5 - 0.05), Vector3(1.1, 1.3, 0.1), "glass", 1.0, false)
				box(Vector3(wx, wy, center.z + d * 0.5 + 0.05), Vector3(1.1, 1.3, 0.1), "glass", 1.0, false)
			var en := maxi(int(d / 3.0), 1)
			for i: int in en:
				var wz := center.z - d * 0.5 + float(i + 1) * d / float(en + 1)
				box(Vector3(center.x - w * 0.5 - 0.05, wy, wz), Vector3(0.1, 1.3, 1.1), "glass", 1.0, false)
				box(Vector3(center.x + w * 0.5 + 0.05, wy, wz), Vector3(0.1, 1.3, 1.1), "glass", 1.0, false)

	if roof:
		box(Vector3(center.x, center.y + h + 0.2, center.z), Vector3(w + 0.4, 0.4, d + 0.4), mat_name, uv, true, 0.0, 0.0, "concrete")
	if parapet:
		var ph := 0.8
		box(Vector3(center.x, center.y + h + 0.4 + ph * 0.5, center.z - d * 0.5), Vector3(w + 0.4, ph, 0.3), mat_name, 1.0)
		box(Vector3(center.x, center.y + h + 0.4 + ph * 0.5, center.z + d * 0.5), Vector3(w + 0.4, ph, 0.3), mat_name, 1.0)
		box(Vector3(center.x - w * 0.5, center.y + h + 0.4 + ph * 0.5, center.z), Vector3(0.3, ph, d + 0.4), mat_name, 1.0)
		box(Vector3(center.x + w * 0.5, center.y + h + 0.4 + ph * 0.5, center.z), Vector3(0.3, ph, d + 0.4), mat_name, 1.0)


## Wall along local X with an optional centered doorway; rot_y rotates the run.
func _wall_with_door(center: Vector3, length: float, height: float, thickness: float, rot_y: float, door: String, door_w: float, door_h: float, mat_name: String, uv: float) -> void:
	if door == "":
		box(center, Vector3(length, height, thickness), mat_name, uv)
		return
	var seg := (length - door_w) * 0.5
	var half := length * 0.5
	box(center + Vector3(-half + seg * 0.5, 0, 0), Vector3(seg, height, thickness), mat_name, uv)
	box(center + Vector3(half - seg * 0.5, 0, 0), Vector3(seg, height, thickness), mat_name, uv)
	box(center + Vector3(0, height - (height - door_h) * 0.5, 0), Vector3(door_w, height - door_h, thickness), mat_name, uv)


## Straight stairway rising from origin along dir (unit vector, horizontal).
func stairs(origin: Vector3, dir: Vector3, steps: int, width := 1.8, rise := 0.3, run := 0.34, mat_name := "concrete") -> void:
	for i: int in steps:
		var step_h := rise * float(i + 1)
		var pos := origin + dir * (run * (float(i) + 0.5)) + Vector3(0, step_h * 0.5, 0)
		var size := Vector3(width, step_h, run) if absf(dir.z) > 0.5 else Vector3(run, step_h, width)
		box(pos, size, mat_name, 1.0, true, 0.0, 0.0, "concrete")


## Sloped walkway, rotated around X axis.
func ramp(center: Vector3, size: Vector3, rot_x: float, mat_name := "concrete", surface := "concrete") -> void:
	box(center, size, mat_name, 2.0, true, 0.0, rot_x, surface)


# -------------------------------------------------------------------- props

func crate(center: Vector3, s := 1.0) -> void:
	box(center + Vector3(0, s * 0.5, 0), Vector3(s, s, s), "wood", 1.0)


func barrel(center: Vector3) -> void:
	cylinder(center + Vector3(0, 0.45, 0), 0.32, 0.9, "rust", 1.0)


func container(center: Vector3, rot_y := 0.0, tint := Color.WHITE) -> void:
	var holder := box(center + Vector3(0, 1.3, 0), Vector3(6.0, 2.6, 2.4), "hazard_metal", 2.0, true, rot_y, 0.0, "", false)
	if tint != Color.WHITE:
		(holder.material_override as StandardMaterial3D).albedo_color = tint


func lamp(pos: Vector3, color := Color(1.0, 0.85, 0.6), energy := 2.0, range_ := 14.0) -> void:
	cylinder(pos + Vector3(0, 2.2, 0), 0.08, 4.4, "metal", 1.0)
	var head := box(pos + Vector3(0, 4.5, 0), Vector3(0.5, 0.2, 0.5), "metal", 1.0, false)
	var light := OmniLight3D.new()
	light.position = pos + Vector3(0, 4.3, 0)
	light.light_color = color
	light.light_energy = energy
	light.omni_range = range_
	light.shadow_enabled = false
	world.add_child(light)
	var bulb := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.3, 0.1, 0.3)
	bulb.mesh = bm
	bulb.material_override = MaterialsLib.get_unshaded(color, 2.5)
	head.add_child(bulb)
	bulb.position = Vector3(0, -0.12, 0)


func perimeter(size: Vector2, h: float, mat_name: String) -> void:
	var hx := size.x * 0.5
	var hz := size.y * 0.5
	box(Vector3(0, h * 0.5, -hz), Vector3(size.x + 1.0, h, 0.6), mat_name, 6.0)
	box(Vector3(0, h * 0.5, hz), Vector3(size.x + 1.0, h, 0.6), mat_name, 6.0)
	box(Vector3(-hx, h * 0.5, 0), Vector3(0.6, h, size.y + 1.0), mat_name, 6.0)
	box(Vector3(hx, h * 0.5, 0), Vector3(0.6, h, size.y + 1.0), mat_name, 6.0)


# -------------------------------------------------------------- environment

func make_sun(rotation_deg: float, energy: float, color: Color) -> void:
	sun = DirectionalLight3D.new()
	sun.rotation = Vector3(deg_to_rad(-48.0), deg_to_rad(rotation_deg), 0)
	sun.light_energy = energy
	sun.light_color = color
	add_child(sun)
	apply_quality()


func make_sky(sky_top: Color, sky_horizon: Color, ground_color: Color, ambient: Color, ambient_energy: float, fog_color: Color, fog_density: float) -> void:
	_env = Environment.new()
	var sky := Sky.new()
	var mat := ProceduralSkyMaterial.new()
	mat.sky_top_color = sky_top
	mat.sky_horizon_color = sky_horizon
	mat.ground_bottom_color = ground_color
	mat.ground_horizon_color = sky_horizon
	sky.sky_material = mat
	_env.background_mode = Environment.BG_SKY
	_env.sky = sky
	_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_env.ambient_light_color = ambient
	_env.ambient_light_energy = ambient_energy
	_env.fog_enabled = fog_density > 0.0
	_env.fog_light_color = fog_color
	_env.fog_density = fog_density
	var we := WorldEnvironment.new()
	we.environment = _env
	add_child(we)


func apply_quality() -> void:
	if sun != null:
		match str(Settings.video.get("shadow_quality", "medium")):
			"low":
				sun.shadow_enabled = false
			"medium":
				sun.shadow_enabled = true
				sun.directional_shadow_max_distance = 80.0
			"high":
				sun.shadow_enabled = true
				sun.directional_shadow_max_distance = 160.0
	if _env != null:
		_env.glow_enabled = str(Settings.video.get("effect_quality", "high")) == "high"
		_env.fog_density *= 1.0
