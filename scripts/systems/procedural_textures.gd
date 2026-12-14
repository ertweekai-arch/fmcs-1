class_name ProceduralTextures
## Generates original seamless textures (albedo + normal + roughness) at runtime.
## No external files are used: every texture is drawn pixel-by-pixel from
## deterministic value noise, so the game stays fully self-contained.

static var _cache := {}

const SIZE := 256


static func tex(name: String) -> Dictionary:
	if _cache.has(name):
		return _cache[name]
	var result := _generate(name)
	_cache[name] = result
	return result


static func albedo(name: String) -> ImageTexture:
	return tex(name)["albedo"]


static func roughness(name: String) -> float:
	return tex(name)["roughness"]


static func metallic(name: String) -> float:
	return tex(name)["metallic"]


# ---------------------------------------------------------------- generators

static func _generate(name: String) -> Dictionary:
	var albedo_img := Image.create(SIZE, SIZE, false, Image.FORMAT_RGB8)
	var height_img := Image.create(SIZE, SIZE, false, Image.FORMAT_RGB8)
	match name:
		"brick": _brick(albedo_img, height_img)
		"concrete": _concrete(albedo_img, height_img)
		"asphalt": _asphalt(albedo_img, height_img)
		"metal": _metal(albedo_img, height_img, false)
		"hazard_metal": _metal(albedo_img, height_img, true)
		"wood": _wood(albedo_img, height_img)
		"sand": _sand(albedo_img, height_img)
		"plaster": _plaster(albedo_img, height_img)
		"rust": _rust(albedo_img, height_img)
		"tile_floor": _tile(albedo_img, height_img)
		"dirt": _dirt(albedo_img, height_img)
		"rock": _rock(albedo_img, height_img)
		_:
			_concrete(albedo_img, height_img)
	return {
		"albedo": ImageTexture.create_from_image(albedo_img),
		"normal": ImageTexture.create_from_image(_normal_from_height(height_img, 2.0)),
		"roughness": _roughness_for(name),
		"metallic": _metallic_for(name),
	}


static func _roughness_for(name: String) -> float:
	match name:
		"metal", "hazard_metal": return 0.38
		"rust": return 0.72
		"tile_floor": return 0.35
		"wood": return 0.62
		"glass": return 0.08
		_: return 0.92


static func _metallic_for(name: String) -> float:
	match name:
		"metal", "hazard_metal": return 0.75
		"rust": return 0.25
		"tile_floor": return 0.05
		_:
			return 0.0


static func _set_px(img: Image, x: int, y: int, c: Color) -> void:
	img.set_pixel((x + SIZE) % SIZE, (y + SIZE) % SIZE, c)


# ------------------------------------------------------------ material cores

static func _brick(a: Image, h: Image) -> void:
	var rows := 8
	var brick_h := SIZE / rows
	var brick_w := SIZE / 4
	for y in SIZE:
		var row := y / brick_h
		var offset := brick_w / 2 if row % 2 == 1 else 0
		for x in SIZE:
			var bx := (x + offset) % brick_w
			var by := y % brick_h
			var mortar := by < 3 or bx < 3
			var n := _fbm(x, y, 16.0, 11)
			if mortar:
				var g := 0.30 + n * 0.10
				_set_px(a, x, y, Color(g * 1.05, g, g * 0.92))
				_set_px(h, x, y, Color(0.25, 0.25, 0.25))
			else:
				var shade := 0.75 + _hash2(x / brick_w, row, 7) * 0.30
				var base := Color(0.55, 0.27, 0.18) * shade
				base = base.lerp(Color(0.62, 0.34, 0.22), n * 0.5)
				_set_px(a, x, y, base)
				_set_px(h, x, y, Color(0.85 + n * 0.15, 0, 0))


static func _concrete(a: Image, h: Image) -> void:
	for y in SIZE:
		for x in SIZE:
			var n := _fbm(x, y, 8.0, 21)
			var fine := _fbm(x, y, 40.0, 22)
			var g := 0.52 + n * 0.22 + fine * 0.08
			var c := Color(g, g * 1.01, g * 0.98)
			if _fbm(x, y, 3.0, 23) > 0.72:
				c = c.darkened(0.15)
			_set_px(a, x, y, c)
			_set_px(h, x, y, Color(n, n, n))


static func _asphalt(a: Image, h: Image) -> void:
	for y in SIZE:
		for x in SIZE:
			var n := _fbm(x, y, 24.0, 31)
			var g := 0.16 + n * 0.14
			if _hash2(x, y, 32) > 0.985:
				g += 0.25
			_set_px(a, x, y, Color(g, g, g * 1.02))
			_set_px(h, x, y, Color(0.4 + n * 0.3, 0, 0))


static func _metal(a: Image, h: Image, hazard: bool) -> void:
	for y in SIZE:
		for x in SIZE:
			var streak := _fbm(x * 3, y / 4, 32.0, 41)
			var g := 0.46 + streak * 0.16
			var c := Color(g * 0.96, g * 0.99, g * 1.03)
			if hazard:
				var band := ((x + y) / 24) % 2 == 0
				if _fbm(x, y, 6.0, 44) > 0.35:
					c = Color(0.75, 0.62, 0.10) if band else Color(0.16, 0.16, 0.17)
			if x % 64 < 2 or y % 64 < 2:
				c = c.darkened(0.35)
			_set_px(a, x, y, c)
			var hh := 0.5 + streak * 0.2
			if x % 64 < 2 or y % 64 < 2:
				hh = 0.1
			_set_px(h, x, y, Color(hh, 0, 0))


static func _wood(a: Image, h: Image) -> void:
	for y in SIZE:
		for x in SIZE:
			var plank := y / (SIZE / 6)
			var grain := _fbm(x * 4, y / 2, 12.0, 51 + plank)
			var g := 0.42 + grain * 0.24
			var c := Color(g * 1.35, g * 0.95, g * 0.6)
			if y % (SIZE / 6) < 2:
				c = c.darkened(0.5)
			_set_px(a, x, y, c)
			_set_px(h, x, y, Color(0.5 + grain * 0.3, 0, 0))


static func _sand(a: Image, h: Image) -> void:
	for y in SIZE:
		for x in SIZE:
			var n := _fbm(x, y, 10.0, 61)
			var fine := _hash2(x, y, 62)
			var g := 0.68 + n * 0.18 + fine * 0.05
			_set_px(a, x, y, Color(g, g * 0.90, g * 0.68))
			_set_px(h, x, y, Color(0.5 + fine * 0.3, 0, 0))


static func _plaster(a: Image, h: Image) -> void:
	for y in SIZE:
		for x in SIZE:
			var n := _fbm(x, y, 6.0, 71)
			var g := 0.72 + n * 0.14
			var c := Color(g, g * 0.97, g * 0.90)
			if _fbm(x, y, 2.5, 72) > 0.68:
				c = c.lerp(Color(0.45, 0.40, 0.34), 0.5)
			_set_px(a, x, y, c)
			_set_px(h, x, y, Color(n, n, n))


static func _rust(a: Image, h: Image) -> void:
	for y in SIZE:
		for x in SIZE:
			var n := _fbm(x, y, 7.0, 81)
			var c: Color
			if n > 0.62:
				c = Color(0.48 + n * 0.2, 0.22 + n * 0.1, 0.10)
			elif n > 0.5:
				c = Color(0.35, 0.24, 0.16).lerp(Color(0.55, 0.3, 0.14), (n - 0.5) * 10.0)
			else:
				var g := 0.35 + n * 0.2
				c = Color(g, g * 1.02, g * 1.05)
			_set_px(a, x, y, c)
			_set_px(h, x, y, Color(0.4 + n * 0.4, 0, 0))


static func _tile(a: Image, h: Image) -> void:
	var cell := SIZE / 4
	for y in SIZE:
		for x in SIZE:
			var gx := x % cell
			var gy := y % cell
			var grout := gx < 3 or gy < 3
			var n := _fbm(x, y, 20.0, 91)
			if grout:
				var g := 0.28 + n * 0.08
				_set_px(a, x, y, Color(g, g, g))
				_set_px(h, x, y, Color(0.2, 0, 0))
			else:
				var g2 := 0.55 + n * 0.12
				_set_px(a, x, y, Color(g2, g2 * 1.02, g2))
				_set_px(h, x, y, Color(0.9, 0, 0))


static func _dirt(a: Image, h: Image) -> void:
	for y in SIZE:
		for x in SIZE:
			var n := _fbm(x, y, 9.0, 101)
			var g := 0.34 + n * 0.2
			_set_px(a, x, y, Color(g * 1.15, g * 0.95, g * 0.7))
			_set_px(h, x, y, Color(n, n, n))


static func _rock(a: Image, h: Image) -> void:
	for y in SIZE:
		for x in SIZE:
			var n := _fbm(x, y, 5.0, 111)
			var fine := _fbm(x, y, 32.0, 112)
			var g := 0.44 + n * 0.26 + fine * 0.06
			_set_px(a, x, y, Color(g, g * 0.99, g * 0.96))
			_set_px(h, x, y, Color(n, n, n))


# -------------------------------------------------------------------- helpers

static func _hash2(x: int, y: int, seed_v: int) -> float:
	var n := x * 374761393 + y * 668265263 + seed_v * 1274126177
	n = (n ^ (n >> 13)) * 1274126177
	n = n ^ (n >> 16)
	return float(n & 0x7fffffff) / float(0x7fffffff)


static func _value_noise(x: float, y: float, cell: int, seed_v: int) -> float:
	var xf := floori(x / cell)
	var yf := floori(y / cell)
	var tx := (x / cell) - xf
	var ty := (y / cell) - yf
	var txs := tx * tx * (3.0 - 2.0 * tx)
	var tys := ty * ty * (3.0 - 2.0 * ty)
	var v00 := _hash2(xf, yf, seed_v)
	var v10 := _hash2(xf + 1, yf, seed_v)
	var v01 := _hash2(xf, yf + 1, seed_v)
	var v11 := _hash2(xf + 1, yf + 1, seed_v)
	return lerpf(lerpf(v00, v10, txs), lerpf(v01, v11, txs), tys)


static func _fbm(x: int, y: int, cell: int, seed_v: int) -> float:
	var sum := 0.0
	var amp := 0.5
	var c := cell
	for i in 4:
		sum += _value_noise(float(x), float(y), maxi(c, 1), seed_v + i * 101) * amp
		amp *= 0.5
		c = maxi(c / 2, 1)
	return clampf(sum * 1.35, 0.0, 1.0)


static func _normal_from_height(h: Image, strength := 2.0) -> Image:
	var out := Image.create(h.get_width(), h.get_height(), false, Image.FORMAT_RGB8)
	for y in h.get_height():
		for x in h.get_width():
			var hl := h.get_pixel((x - 1 + SIZE) % SIZE, y).r
			var hr := h.get_pixel((x + 1) % SIZE, y).r
			var hu := h.get_pixel(x, (y - 1 + SIZE) % SIZE).r
			var hd := h.get_pixel(x, (y + 1) % SIZE).r
			var dx := (hl - hr) * strength
			var dy := (hu - hd) * strength
			var nx := dx
			var ny := dy
			var nz := 1.0
			var l := sqrt(nx * nx + ny * ny + nz * nz)
			out.set_pixel(x, y, Color((nx / l) * 0.5 + 0.5, (ny / l) * 0.5 + 0.5, (nz / l) * 0.5 + 0.5))
	return out
