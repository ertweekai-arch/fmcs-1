class_name MaterialsLib
## Cached StandardMaterial3D library built on ProceduralTextures.

static var _cache := {}


static func get_mat(name: String, uv_scale := 1.0, tint := Color.WHITE) -> StandardMaterial3D:
	var key := "%s|%s|%s" % [name, uv_scale, tint.to_html()]
	if _cache.has(key):
		return _cache[key]
	var mat := StandardMaterial3D.new()
	var t: Dictionary = ProceduralTextures.tex(name)
	mat.albedo_texture = t["albedo"]
	mat.normal_enabled = true
	mat.normal_texture = t["normal"]
	mat.normal_scale = 0.9
	mat.roughness = t["roughness"]
	mat.metallic = t["metallic"]
	mat.uv1_scale = Vector3(uv_scale, uv_scale, uv_scale)
	mat.albedo_color = tint
	_cache[key] = mat
	return mat


static func get_glass(uv_scale := 1.0) -> StandardMaterial3D:
	var key := "glass|%s" % uv_scale
	if _cache.has(key):
		return _cache[key]
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.65, 0.78, 0.85, 0.32)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.roughness = 0.08
	mat.metallic = 0.4
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.uv1_scale = Vector3(uv_scale, uv_scale, uv_scale)
	_cache[key] = mat
	return mat


static func get_unshaded(color: Color, emissive := 0.0) -> StandardMaterial3D:
	var key := "unshaded|%s|%s" % [color.to_html(), emissive]
	if _cache.has(key):
		return _cache[key]
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	if emissive > 0.0:
		mat.emission_enabled = true
		mat.emission = color
		mat.emission_energy_multiplier = emissive
	_cache[key] = mat
	return mat
