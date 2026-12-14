extends MapBuilder
## MAP 02 - INDUSTRIAL: hangars, warehouse, container yard,
## catwalk and a technical corridor.

const HALF := 40.0


func setup_environment() -> void:
	layout["map_title"] = "INDUSTRIAL"
	layout["ambient"] = "ambient_warehouse"
	make_sky(
		Color(0.55, 0.60, 0.66), Color(0.72, 0.74, 0.76), Color(0.35, 0.36, 0.38),
		Color(0.60, 0.62, 0.66), 0.9, Color(0.60, 0.62, 0.65), 0.008)
	make_sun(120.0, 0.75, Color(0.85, 0.88, 0.95))


func build() -> void:
	ground(Vector3(0, -0.5, 0), Vector3(HALF * 2 + 4, 1, HALF * 2 + 4), "asphalt", 14.0, "concrete")
	perimeter(Vector2(HALF * 2, HALF * 2), 5.0, "metal")

	# ---- Hangar (open to the east)
	building(Vector3(-22, 0, 0), 24, 18, 8.0, "metal", {"door": "e", "door_w": 8.0, "door_h": 5.0, "windows": false})
	add_capture_point(Vector3(-24, 0.2, 0), "HANGAR")
	crate(Vector3(-28, 0, 4))
	crate(Vector3(-28, 1.0, 4))
	crate(Vector3(-26.5, 0, 5.5))
	crate(Vector3(-18, 0, -5))
	crate(Vector3(-18, 1.0, -5))
	barrel(Vector3(-16, 0, 6))
	barrel(Vector3(-15, 0, 6.8))

	# ---- Warehouse (door to the west)
	building(Vector3(22, 0, -10), 20, 16, 7.0, "hazard_metal", {"door": "w", "door_w": 3.0, "windows": false})
	add_capture_point(Vector3(24, 0.2, -10))
	crate(Vector3(26, 0, -6))
	crate(Vector3(26, 1.0, -6), 1.2)
	barrel(Vector3(28, 0, -14))
	container(Vector3(18, 0, -14), 0.0, Color(0.7, 0.5, 0.3))

	# ---- Container yard in the center
	container(Vector3(-2, 0, 6), 0.15, Color(0.35, 0.5, 0.55))
	container(Vector3(3, 0, 10), -0.1, Color(0.6, 0.4, 0.25))
	container(Vector3(-2, 2.6, 6), 0.15, Color(0.55, 0.3, 0.2))
	container(Vector3(-6, 0, 14), 0.0, Color(0.4, 0.45, 0.5))
	crate(Vector3(1.5, 0, 3.0))
	crate(Vector3(1.5, 1.0, 3.0))
	crate(Vector3(1.5, 2.0, 3.0))
	add_capture_point(Vector3(0, 0.2, 0), "YARD")

	# ---- Technical corridor (south) with the data core pad
	building(Vector3(0, 0, 28), 16, 10, 4.0, "metal", {"door": "n", "door_w": 2.6, "windows": false})
	layout["data_spawn"] = Vector3(0, 0.2, 28)
	barrel(Vector3(-6, 0, 24))
	crate(Vector3(6, 0, 24))

	# ---- Catwalk (north) with stairs on both ends
	var walk_y := 4.0
	for x in [-10, -2, 6, 14]:
		cylinder(Vector3(x, walk_y * 0.5, -30), 0.18, walk_y, "metal", 1.0)
	box(Vector3(2, walk_y, -30), Vector3(26, 0.25, 2.6), "hazard_metal", 3.0, true, 0.0, 0.0, "metal")
	box(Vector3(2, walk_y + 0.6, -31.4), Vector3(26, 0.9, 0.12), "metal", 1.0)
	box(Vector3(2, walk_y + 0.6, -28.6), Vector3(26, 0.9, 0.12), "metal", 1.0)
	stairs(Vector3(15.2, 0, -28.4), Vector3(0, 0, -1), 15, 1.8, 0.28, 0.34, "metal")
	stairs(Vector3(-11.2, 0, -31.6), Vector3(0, 0, 1), 15, 1.8, 0.28, 0.34, "metal")
	add_capture_point(Vector3(2, 4.5, -30), "CATWALK")

	# ---- Pipes, lamps, details
	for z in [-6, 0, 6]:
		box(Vector3(0, 5.6, z), Vector3(28, 0.35, 0.35), "rust", 1.0, false)
	for pos in [Vector3(-10, 0, -12), Vector3(10, 0, 16), Vector3(-14, 0, 12), Vector3(12, 0, -24)]:
		lamp(pos, Color(1.0, 0.65, 0.3), 2.2, 16.0)
	barrel(Vector3(8, 0, -6))
	crate(Vector3(-8, 0, 18))

	add_patrol(Vector3(0, 0, 0))
	add_patrol(Vector3(-24, 0, 0))
	add_patrol(Vector3(24, 0, -10))
	add_patrol(Vector3(2, 4.5, -30))
	add_patrol(Vector3(0, 0, 28))
	add_patrol(Vector3(-6, 0, 14))
	add_patrol(Vector3(-30, 0, 24))
	add_patrol(Vector3(30, 0, -30))
	add_patrol(Vector3(30, 0, 24))
	add_patrol(Vector3(-30, 0, -24))

	# Team bases and spawns
	layout["bases"] = {0: Vector3(-34, 0, 32), 1: Vector3(34, 0, -32)}
	add_spawn(0, Vector3(-34, 0, 30), deg_to_rad(45))
	add_spawn(0, Vector3(-36, 0, 33), deg_to_rad(45))
	add_spawn(0, Vector3(-31, 0, 34), deg_to_rad(45))
	add_spawn(1, Vector3(34, 0, -30), deg_to_rad(225))
	add_spawn(1, Vector3(36, 0, -33), deg_to_rad(225))
	add_spawn(1, Vector3(31, 0, -34), deg_to_rad(225))
