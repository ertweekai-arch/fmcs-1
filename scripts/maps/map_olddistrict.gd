extends MapBuilder
## MAP 03 - OLD DISTRICT: multi-storey houses, courtyards, shops,
## crossroads plaza and a pedestrian underpass below the main street.

const HALF := 38.0


func setup_environment() -> void:
	layout["map_title"] = "OLD DISTRICT"
	layout["ambient"] = "ambient_city"
	make_sky(
		Color(0.50, 0.55, 0.62), Color(0.70, 0.72, 0.75), Color(0.30, 0.31, 0.33),
		Color(0.55, 0.58, 0.64), 0.8, Color(0.55, 0.58, 0.62), 0.010)
	make_sun(200.0, 0.7, Color(0.82, 0.85, 0.92))


func build() -> void:
	# Ground with a cut for the underpass (z in [4, 28] along the main street)
	ground(Vector3(0, -0.5, -16.5), Vector3(HALF * 2 + 4, 1, 43), "asphalt", 14.0, "concrete")
	ground(Vector3(0, -0.5, 33), Vector3(HALF * 2 + 4, 1, 10), "asphalt", 14.0, "concrete")
	ground(Vector3(-21.5, -0.5, 16), Vector3(33, 1, 24), "asphalt", 10.0, "concrete")
	ground(Vector3(21.5, -0.5, 16), Vector3(33, 1, 24), "asphalt", 10.0, "concrete")
	perimeter(Vector2(HALF * 2, HALF * 2), 8.0, "brick")

	# ---- Underpass: ramps, tunnel, road slab above
	# The ground cut spans x in [-5, 5], z in [4, 28]; a solid basin floor
	# covers the whole cut so no side gap drops agents out of the world.
	var tunnel_floor := -2.6
	ground(Vector3(0, tunnel_floor - 0.5, 16), Vector3(11, 1, 24), "concrete", 6.0, "concrete")
	var ang := atan(2.6 / 5.0)
	ramp(Vector3(0, -1.3, 6.5), Vector3(10.4, 0.5, 5.7), ang, "concrete")
	ramp(Vector3(0, -1.3, 25.5), Vector3(10.4, 0.5, 5.7), -ang, "concrete")
	box(Vector3(-4.6, (tunnel_floor + 2.0) * 0.5, 16), Vector3(0.6, 2.0 - tunnel_floor, 14), "brick", 3.0)
	box(Vector3(4.6, (tunnel_floor + 2.0) * 0.5, 16), Vector3(0.6, 2.0 - tunnel_floor, 14), "brick", 3.0)
	box(Vector3(0, 2.2, 16), Vector3(11, 0.5, 14), "asphalt", 8.0, true, 0.0, 0.0, "concrete")
	cylinder(Vector3(0, -0.3, 16), 0.4, 4.4, "concrete", 1.0)
	add_capture_point(Vector3(0, tunnel_floor + 0.3, 16), "UNDERPASS")

	# ---- Plaza at the crossroads
	box(Vector3(0, 0.04, 0), Vector3(14, 0.08, 14), "tile_floor", 4.0, false)
	cylinder(Vector3(-4, 0.55, -4), 1.8, 1.1, "rock", 2.0)

	# ---- North-west block
	building(Vector3(-14, 0, -14), 14, 14, 9.0, "brick", {"door": "s"})
	building(Vector3(-30, 0, -12), 12, 14, 9.0, "plaster", {"door": "e"})
	# ---- North-east block
	building(Vector3(14, 0, -14), 14, 14, 9.0, "plaster", {"door": "s"})
	building(Vector3(30, 0, -12), 10, 12, 8.0, "brick", {"door": "w"})
	# ---- South-west block
	building(Vector3(-14, 0, 14), 12, 12, 8.0, "brick", {"door": "n"})
	building(Vector3(-30, 0, 16), 12, 14, 9.0, "brick", {"door": "e"})
	# ---- South-east block: shop with accessible mezzanine
	building(Vector3(14, 0, 14), 14, 12, 9.0, "brick", {"door": "w", "parapet": false})
	box(Vector3(17.2, 3.1, 14), Vector3(7.0, 0.4, 11.0), "wood", 4.0, true, 0.0, 0.0, "wood")
	stairs(Vector3(19.4, 0, 18.2), Vector3(0, 0, -1), 11, 1.8, 0.3, 0.34, "wood")
	add_capture_point(Vector3(17, 3.6, 12), "MEZZANINE")
	building(Vector3(30, 0, 16), 12, 12, 8.0, "plaster", {"door": "w"})

	# ---- Courtyard in the south-west corner
	box(Vector3(-28, 1.2, 30), Vector3(14, 2.4, 0.4), "brick", 3.0)
	box(Vector3(-28, 1.2, 34.6), Vector3(14, 2.4, 0.4), "brick", 3.0)
	box(Vector3(-34.6, 1.2, 32.3), Vector3(0.4, 2.4, 5), "brick", 3.0)
	add_capture_point(Vector3(-28, 0.2, 32.3), "COURTYARD")
	layout["data_spawn"] = Vector3(-28, 0.2, 32.3)
	crate(Vector3(-31, 0, 30.5))
	crate(Vector3(-31, 1.0, 30.5))
	barrel(Vector3(-25, 0, 33.5))

	# ---- Shop awnings and street props
	box(Vector3(-14, 3.0, 7.6), Vector3(6.0, 0.12, 1.6), "wood", 1.0, false, 0.0, 0.3)
	box(Vector3(14, 3.0, 7.6), Vector3(6.0, 0.12, 1.6), "wood", 1.0, false, 0.0, 0.3)
	crate(Vector3(-8, 0, 8.5))
	crate(Vector3(-8, 1.0, 8.5))
	crate(Vector3(8, 0, -8.5))
	barrel(Vector3(8, 0, 12))
	barrel(Vector3(-8, 0, -12))

	for pos in [Vector3(-6, 0, -6), Vector3(6, 0, 6), Vector3(-6, 0, 20), Vector3(6, 0, -20), Vector3(0, tunnel_floor + 3.6, 16)]:
		lamp(pos, Color(0.95, 0.9, 0.8), 1.6, 12.0)

	add_patrol(Vector3(0, 0.2, 0))
	add_patrol(Vector3(0, tunnel_floor + 0.3, 16))
	add_patrol(Vector3(17, 3.6, 12))
	add_patrol(Vector3(-28, 0.2, 32.3))
	add_patrol(Vector3(-14, 0, -14))
	add_patrol(Vector3(14, 0, -14))
	add_patrol(Vector3(-30, 0, 16))
	add_patrol(Vector3(30, 0, 16))
	add_patrol(Vector3(0, 0, -26))
	add_patrol(Vector3(0, 0, 34))

	# Team bases and spawns
	layout["bases"] = {0: Vector3(0, 0, 34), 1: Vector3(0, 0, -34)}
	add_spawn(0, Vector3(-2.5, 0, 33), PI)
	add_spawn(0, Vector3(0, 0, 34.5), PI)
	add_spawn(0, Vector3(2.5, 0, 33), PI)
	add_spawn(1, Vector3(-2.5, 0, -33), 0)
	add_spawn(1, Vector3(0, 0, -34.5), 0)
	add_spawn(1, Vector3(2.5, 0, -33), 0)
