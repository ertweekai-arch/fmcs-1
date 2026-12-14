extends MapBuilder
## MAP 01 - DESERT TOWN: old desert town with narrow streets, brick houses,
## a central plaza, courtyards and accessible rooftops.

const HALF := 38.0


func setup_environment() -> void:
	layout["map_title"] = "DESERT TOWN"
	layout["ambient"] = "ambient_wind"
	make_sky(
		Color(0.45, 0.62, 0.78), Color(0.86, 0.76, 0.60), Color(0.62, 0.52, 0.38),
		Color(0.85, 0.75, 0.62), 0.85, Color(0.80, 0.70, 0.55), 0.006)
	make_sun(38.0, 1.25, Color(1.0, 0.92, 0.78))


func build() -> void:
	# Base terrain and streets
	ground(Vector3(0, -0.5, 0), Vector3(HALF * 2 + 4, 1, HALF * 2 + 4), "sand", 12.0, "sand")
	# Paved plaza in the center
	box(Vector3(0, 0.04, 0), Vector3(18, 0.08, 18), "tile_floor", 5.0, false)
	# Dirt crossroads accents
	box(Vector3(0, 0.02, 0), Vector3(7, 0.04, HALF * 2), "dirt", 6.0, false)
	box(Vector3(0, 0.02, 0), Vector3(HALF * 2, 0.04, 7), "dirt", 6.0, false)
	perimeter(Vector2(HALF * 2, HALF * 2), 6.0, "brick")

	# Central fountain
	cylinder(Vector3(0, 0.55, 0), 2.6, 1.1, "rock", 2.0)
	cylinder(Vector3(0, 1.2, 0), 0.5, 2.0, "rock", 1.0)

	# ---- South-East block: rooftop point, market street
	building(Vector3(16, 0, 26), 14, 14, 6.0, "brick", {"door": "n", "parapet": false, "roof": true})
	stairs(Vector3(7.4, 0, 32.4), Vector3(1, 0, 0), 22, 1.8, 0.3, 0.34, "rock")
	box(Vector3(16.2, 6.3, 32.4), Vector3(1.6, 0.3, 1.8), "rock", 1.0)
	add_capture_point(Vector3(16, 6.9, 26), "ROOFTOP")
	building(Vector3(30, 0, 12), 12, 10, 5.0, "brick", {"door": "w"})
	building(Vector3(30, 0, 28), 10, 10, 7.0, "brick", {"door": "n"})

	# ---- North-East block: courtyard point between buildings
	building(Vector3(14, 0, -12), 12, 10, 5.5, "brick", {"door": "s"})
	building(Vector3(28, 0, -14), 14, 12, 6.0, "brick", {"door": "w"})
	building(Vector3(14, 0, -28), 12, 12, 7.0, "brick", {"door": "e"})
	building(Vector3(30, 0, -28), 10, 10, 5.0, "brick", {"door": "w"})
	add_capture_point(Vector3(23, 0.2, -28), "ALLEY")
	barrel(Vector3(21.5, 0, -25.5))
	crate(Vector3(24.5, 0, -31.0))

	# ---- South-West block: market with awnings
	building(Vector3(-14, 0, 12), 10, 12, 5.0, "plaster", {"door": "e"})
	building(Vector3(-28, 0, 14), 12, 12, 6.5, "brick", {"door": "e"})
	building(Vector3(-14, 0, 28), 12, 10, 5.0, "plaster", {"door": "n"})
	add_capture_point(Vector3(-16, 0.2, 21), "MARKET")
	# Market awnings and goods
	box(Vector3(-9.6, 2.6, 18.0), Vector3(0.2, 0.12, 4.0), "wood", 1.0, false, 0.0, 0.35)
	box(Vector3(-9.6, 2.6, 24.0), Vector3(0.2, 0.12, 4.0), "wood", 1.0, false, 0.0, 0.35)
	crate(Vector3(-11.5, 0, 18.5))
	crate(Vector3(-11.5, 1.0, 18.5), 1.0)
	crate(Vector3(-11.5, 0, 20.2))
	barrel(Vector3(-12.0, 0, 23.5))

	# ---- North-West block: backyard with the data core pad
	building(Vector3(-16, 0, -14), 12, 12, 6.0, "brick", {"door": "s"})
	building(Vector3(-30, 0, -12), 10, 10, 5.0, "plaster", {"door": "e"})
	building(Vector3(-28, 0, -28), 14, 12, 7.0, "brick", {"door": "e"})
	layout["data_spawn"] = Vector3(-16, 0.2, -26)
	crate(Vector3(-13.5, 0, -24.5))
	crate(Vector3(-18.5, 0, -24.5), 1.2)

	# ---- Props, lamps, patrol net
	for pos in [Vector3(6, 0, 6), Vector3(-6, 0, -6), Vector3(6, 0, -6), Vector3(-6, 0, 6)]:
		lamp(pos, Color(1.0, 0.8, 0.55), 1.8, 13.0)
	crate(Vector3(5.5, 0, 12.0))
	crate(Vector3(5.5, 1.0, 12.0))
	barrel(Vector3(-5.5, 0, -12.0))
	crate(Vector3(-5.5, 0, 10.0))

	add_patrol(Vector3(5, 0, 5))
	add_patrol(Vector3(-16, 0, 21))
	add_patrol(Vector3(23, 0, -28))
	add_patrol(Vector3(16, 6.9, 26))
	add_patrol(Vector3(-16, 0, -26))
	add_patrol(Vector3(30, 0, 12))
	add_patrol(Vector3(-28, 0, -12))
	add_patrol(Vector3(0, 0, -20))
	add_patrol(Vector3(0, 0, 20))

	# Team bases and spawns
	layout["bases"] = {0: Vector3(0, 0, 34), 1: Vector3(0, 0, -34)}
	add_spawn(0, Vector3(-2.5, 0, 33), PI)
	add_spawn(0, Vector3(0, 0, 34.5), PI)
	add_spawn(0, Vector3(2.5, 0, 33), PI)
	add_spawn(1, Vector3(-2.5, 0, -33), 0)
	add_spawn(1, Vector3(0, 0, -34.5), 0)
	add_spawn(1, Vector3(2.5, 0, -33), 0)
