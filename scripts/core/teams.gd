class_name Teams
## Static team data shared by gameplay, bots and UI.

const DATA := [
	{"id": 0, "name": "VIPERS", "color": Color(0.91, 0.58, 0.20)},
	{"id": 1, "name": "SPECTRE", "color": Color(0.30, 0.62, 0.95)},
]

const NEUTRAL := Color(0.6, 0.6, 0.6)


static func name(team_id: int) -> String:
	if team_id >= 0 and team_id < DATA.size():
		return DATA[team_id]["name"]
	return "---"


static func color(team_id: int) -> Color:
	if team_id >= 0 and team_id < DATA.size():
		return DATA[team_id]["color"]
	return NEUTRAL


static func count() -> int:
	return DATA.size()


static func other(team_id: int) -> int:
	return 1 - team_id
