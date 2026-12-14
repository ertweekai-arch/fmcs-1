class_name MapRegistry
## Static registry of playable maps (data/maps/maps.json).

const MAPS_PATH := "res://data/maps/maps.json"

static var _cache: Array = []


static func maps() -> Array:
	if _cache.is_empty():
		if FileAccess.file_exists(MAPS_PATH):
			var file := FileAccess.open(MAPS_PATH, FileAccess.READ)
			if file != null:
				var parsed: Variant = JSON.parse_string(file.get_as_text())
				if parsed is Dictionary and parsed.has("maps") and parsed["maps"] is Array:
					_cache = parsed["maps"]
		if _cache.is_empty():
			_cache = [{"id": "desert_town", "name_en": "DESERT TOWN", "name_ru": "ПУСТЫННЫЙ ГОРОД",
				"desc_en": "", "desc_ru": "", "scene": "res://scenes/maps/map_desert.tscn"}]
	return _cache


static func count() -> int:
	return maps().size()


static func get_map(id: String) -> Dictionary:
	for m in maps():
		if str(m.get("id", "")) == id:
			return m
	return {}


static func map_name(m: Dictionary) -> String:
	var key := "name_" + L10n.language
	return str(m.get(key, m.get("name_en", "MAP")))


static func map_desc(m: Dictionary) -> String:
	var key := "desc_" + L10n.language
	return str(m.get(key, m.get("desc_en", "")))
