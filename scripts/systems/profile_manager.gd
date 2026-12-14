extends Node
## Autoload "Profile": local player profile, statistics and achievements.

const SAVE_PATH := "user://profile.json"
const ACHIEVEMENTS_PATH := "res://data/achievements/achievements.json"

signal achievement_unlocked(id: String)

var stats := {
	"matches": 0,
	"wins": 0,
	"losses": 0,
	"draws": 0,
	"total_points": 0,
	"best_match_score": 0,
	"time_played_sec": 0,
	"total_tags": 0,
	"total_captures": 0,
	"total_deliveries": 0,
	"map_stats": {},
	"modes_played": [],
	"maps_played": [],
	"achievements": [],
	"last_result": {},
}

var achievement_defs: Array = []


func _ready() -> void:
	_load_achievement_defs()
	load_profile()


func _load_achievement_defs() -> void:
	achievement_defs = []
	if not FileAccess.file_exists(ACHIEVEMENTS_PATH):
		return
	var file := FileAccess.open(ACHIEVEMENTS_PATH, FileAccess.READ)
	if file == null:
		return
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if parsed is Dictionary and parsed.has("achievements") and parsed["achievements"] is Array:
		achievement_defs = parsed["achievements"]


func load_profile() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if file == null:
		return
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if parsed is Dictionary:
		for key in stats:
			if parsed.has(key):
				stats[key] = parsed[key]
		if not (stats["map_stats"] is Dictionary):
			stats["map_stats"] = {}


func save_profile() -> void:
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file == null:
		push_warning("Profile: cannot write %s" % SAVE_PATH)
		return
	file.store_string(JSON.stringify(stats, "  ", false))


func record_match(result: Dictionary) -> Array:
	## result: {map_id, mode_id, won (-1 draw / 0 lose / 1 win), duration_sec,
	##          personal: {score, tags, captures, deliveries}}
	var personal: Dictionary = result.get("personal", {})
	stats["matches"] = int(stats["matches"]) + 1
	match int(result.get("won", -1)):
		1: stats["wins"] = int(stats["wins"]) + 1
		0: stats["losses"] = int(stats["losses"]) + 1
		-1: stats["draws"] = int(stats["draws"]) + 1
	var score := int(personal.get("score", 0))
	stats["total_points"] = int(stats["total_points"]) + score
	stats["best_match_score"] = maxi(int(stats["best_match_score"]), score)
	stats["time_played_sec"] = int(stats["time_played_sec"]) + int(result.get("duration_sec", 0))
	stats["total_tags"] = int(stats["total_tags"]) + int(personal.get("tags", 0))
	stats["total_captures"] = int(stats["total_captures"]) + int(personal.get("captures", 0))
	stats["total_deliveries"] = int(stats["total_deliveries"]) + int(personal.get("deliveries", 0))

	var map_id := str(result.get("map_id", "unknown"))
	var map_stats: Dictionary = stats["map_stats"]
	if not map_stats.has(map_id):
		map_stats[map_id] = {"matches": 0, "wins": 0}
	var ms: Dictionary = map_stats[map_id]
	ms["matches"] = int(ms["matches"]) + 1
	if int(result.get("won", -1)) == 1:
		ms["wins"] = int(ms["wins"]) + 1
	if not (stats["maps_played"] as Array).has(map_id):
		(stats["maps_played"] as Array).append(map_id)
	var mode_id := str(result.get("mode_id", "unknown"))
	if not (stats["modes_played"] as Array).has(mode_id):
		(stats["modes_played"] as Array).append(mode_id)
	stats["last_result"] = {
		"map_id": map_id, "mode_id": mode_id, "won": int(result.get("won", -1)),
		"score": score, "tags": int(personal.get("tags", 0)),
	}

	var unlocked := _check_achievements(result)
	save_profile()
	return unlocked


func _check_achievements(result: Dictionary) -> Array:
	var unlocked_now: Array = []
	var personal: Dictionary = result.get("personal", {})
	var context := {
		"first_match": true,
		"first_win": int(result.get("won", -1)) == 1,
		"tags_50": int(stats["total_tags"]) >= 50,
		"tags_10_match": int(personal.get("tags", 0)) >= 10,
		"captures_10": int(stats["total_captures"]) >= 10,
		"deliveries_5": int(stats["total_deliveries"]) >= 5,
		"all_maps": (stats["maps_played"] as Array).size() >= MapRegistry.count(),
		"all_modes": (stats["modes_played"] as Array).size() >= 3,
		"veteran_10": int(stats["matches"]) >= 10,
		"score_1000": int(stats["total_points"]) >= 1000,
	}
	for def in achievement_defs:
		var id := str(def.get("id", ""))
		if context.get(id, false) and not (stats["achievements"] as Array).has(id):
			(stats["achievements"] as Array).append(id)
			unlocked_now.append(id)
			achievement_unlocked.emit(id)
	return unlocked_now


func has_achievement(id: String) -> bool:
	return (stats["achievements"] as Array).has(id)


func achievement_by_id(id: String) -> Dictionary:
	for def in achievement_defs:
		if str(def.get("id", "")) == id:
			return def
	return {}


func favorite_map() -> String:
	var best := ""
	var best_matches := -1
	for map_id in stats["map_stats"]:
		var m := int((stats["map_stats"][map_id] as Dictionary).get("matches", 0))
		if m > best_matches:
			best_matches = m
			best = map_id
	return best
