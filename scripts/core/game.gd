extends Node
## Autoload "Game": session state for the next match and scene switching.

const MAIN_MENU_SCENE := "res://scenes/menus/main_menu.tscn"
const MATCH_SCENE := "res://scenes/gameplay/match.tscn"

const MODES := [
	{"id": "control_point", "key": "mode_control_point", "desc_key": "mode_control_point_desc"},
	{"id": "data_retrieval", "key": "mode_data_retrieval", "desc_key": "mode_data_retrieval_desc"},
	{"id": "elimination", "key": "mode_elimination", "desc_key": "mode_elimination_desc"},
]

const DURATIONS := [5, 10, 15, 20]

var session := {
	"mode_id": "control_point",
	"map_id": "desert_town",
	"bot_count": 6,
	"difficulty": "normal",
	"duration_min": 10,
	"team_choice": "random",
	"practice": false,
}

var last_match_result := {}


func start_match(mode_id: String, map_id: String, bot_count: int, difficulty: String, duration_min: int, team_choice: String, practice := false) -> void:
	session["mode_id"] = mode_id
	session["map_id"] = map_id
	session["bot_count"] = clampi(bot_count, 0, 10)
	session["difficulty"] = difficulty
	session["duration_min"] = clampi(duration_min, 1, 60)
	session["team_choice"] = team_choice
	session["practice"] = practice
	change_scene(MATCH_SCENE)


## Applies a match config received from the LAN host and joins the match.
func start_match_from_net(config: Dictionary) -> void:
	session["mode_id"] = str(config.get("mode_id", "control_point"))
	session["map_id"] = str(config.get("map_id", "desert_town"))
	session["bot_count"] = 0
	session["difficulty"] = str(config.get("difficulty", "normal"))
	session["duration_min"] = clampi(int(config.get("duration_min", 10)), 1, 60)
	session["team_choice"] = "random"
	session["practice"] = false
	change_scene(MATCH_SCENE)


func change_scene(path: String) -> void:
	if not ResourceLoader.exists(path):
		push_error("Game: scene not found: %s" % path)
		return
	get_tree().paused = false
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	get_tree().change_scene_to_file(path)


func mode_title(mode_id: String) -> String:
	for m in MODES:
		if str(m["id"]) == mode_id:
			return L10n.t(str(m["key"]))
	return mode_id.to_upper()


func map_scene_path(map_id: String) -> String:
	var m := MapRegistry.get_map(map_id)
	return str(m.get("scene", ""))
