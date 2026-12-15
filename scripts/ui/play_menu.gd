extends Control
## PLAY menu: mode, map, bots, difficulty, duration, team and launch.

signal close_requested

var mode_id := "control_point"
var map_id := "desert_town"
var difficulty := "normal"
var team_choice := "random"

var _mode_buttons := {}
var _map_buttons := {}
var _diff_buttons := {}
var _team_buttons := {}
var _bots_value: Label
var _bots_slider: HSlider
var _duration_option: OptionButton


func _ready() -> void:
	var s: Dictionary = Game.session
	mode_id = str(s["mode_id"])
	map_id = str(s["map_id"])
	difficulty = str(s["difficulty"])
	team_choice = str(s["team_choice"])

	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.55)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UITheme.panel_style(UITheme.PANEL, UITheme.ACCENT_DIM, 1, 14, 30))
	center.add_child(panel)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	box.custom_minimum_size = Vector2(900, 0)
	panel.add_child(box)

	box.add_child(UITheme.make_header(L10n.t("play")))

	# Modes
	box.add_child(_section_label(L10n.t("select_mode")))
	var modes_row := HBoxContainer.new()
	modes_row.add_theme_constant_override("separation", 10)
	box.add_child(modes_row)
	_mode_desc = UITheme.make_label("", 16, UITheme.DIM)
	for m in Game.MODES:
		var b := UITheme.make_button(L10n.t(str(m["key"])), 19)
		b.toggle_mode = true
		b.custom_minimum_size = Vector2(280, 44)
		var id := str(m["id"])
		b.pressed.connect(func():
			mode_id = id
			_refresh_toggles(_mode_buttons, id)
			_mode_desc.text = L10n.t(str(m["desc_key"])))
		modes_row.add_child(b)
		_mode_buttons[id] = b
	box.add_child(_mode_desc)

	# Maps
	box.add_child(_section_label(L10n.t("select_map")))
	var maps_row := HBoxContainer.new()
	maps_row.add_theme_constant_override("separation", 10)
	box.add_child(maps_row)
	_map_desc = UITheme.make_label("", 16, UITheme.DIM)
	for m in MapRegistry.maps():
		var b := UITheme.make_button(MapRegistry.map_name(m), 19)
		b.toggle_mode = true
		b.custom_minimum_size = Vector2(280, 44)
		var id := str(m["id"])
		b.pressed.connect(func():
			map_id = id
			_refresh_toggles(_map_buttons, id)
			_map_desc.text = MapRegistry.map_desc(m))
		maps_row.add_child(b)
		_map_buttons[id] = b
	box.add_child(_map_desc)

	# Bots + duration
	var opts := HBoxContainer.new()
	opts.add_theme_constant_override("separation", 30)
	box.add_child(opts)
	var bots_box := VBoxContainer.new()
	opts.add_child(bots_box)
	bots_box.add_child(_section_label(L10n.t("bots_count")))
	_bots_slider = HSlider.new()
	_bots_slider.min_value = 0
	_bots_slider.max_value = 10
	_bots_slider.step = 1
	_bots_slider.custom_minimum_size = Vector2(300, 24)
	_bots_slider.value = int(s["bot_count"])
	_bots_slider.value_changed.connect(func(v: float): _bots_value.text = str(int(v)))
	bots_box.add_child(_bots_slider)
	_bots_value = UITheme.make_label(str(int(s["bot_count"])), 22, UITheme.ACCENT)
	bots_box.add_child(_bots_value)
	var dur_box := VBoxContainer.new()
	opts.add_child(dur_box)
	dur_box.add_child(_section_label(L10n.t("match_duration")))
	_duration_option = OptionButton.new()
	for minutes in Game.DURATIONS:
		_duration_option.add_item("%d %s" % [minutes, L10n.t("minutes")])
	_duration_option.selected = Game.DURATIONS.find(int(s["duration_min"]))
	if _duration_option.selected < 0:
		_duration_option.selected = 1
	_duration_option.custom_minimum_size = Vector2(220, 40)
	dur_box.add_child(_duration_option)

	# Difficulty
	box.add_child(_section_label(L10n.t("difficulty")))
	var diff_row := HBoxContainer.new()
	diff_row.add_theme_constant_override("separation", 10)
	box.add_child(diff_row)
	for pair in [["easy", L10n.t("easy")], ["normal", L10n.t("normal")], ["hard", L10n.t("hard")]]:
		var key := str(pair[0])
		var b := UITheme.make_button(str(pair[1]), 18)
		b.toggle_mode = true
		b.custom_minimum_size = Vector2(150, 40)
		b.pressed.connect(func():
			difficulty = key
			_refresh_toggles(_diff_buttons, key))
		diff_row.add_child(b)
		_diff_buttons[key] = b

	# Team
	box.add_child(_section_label(L10n.t("select_team")))
	var team_row := HBoxContainer.new()
	team_row.add_theme_constant_override("separation", 10)
	box.add_child(team_row)
	for pair in [["0", Teams.name(0)], ["1", Teams.name(1)], ["random", L10n.t("team_random")]]:
		var key := str(pair[0])
		var b := UITheme.make_button(str(pair[1]), 18)
		b.toggle_mode = true
		b.custom_minimum_size = Vector2(180, 40)
		b.pressed.connect(func():
			team_choice = key
			_refresh_toggles(_team_buttons, key))
		team_row.add_child(b)
		_team_buttons[key] = b

	box.add_child(UITheme.hsep(10))
	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 14)
	box.add_child(buttons)
	var start := UITheme.make_button(L10n.t("start_match"), 24)
	start.custom_minimum_size = Vector2(280, 52)
	start.pressed.connect(_on_start)
	buttons.add_child(start)
	var back := UITheme.make_button(L10n.t("back"), 22)
	back.pressed.connect(func(): close_requested.emit())
	buttons.add_child(back)

	_build_lan_row(box)

	_refresh_toggles(_mode_buttons, mode_id)
	_refresh_toggles(_map_buttons, map_id)
	_refresh_toggles(_diff_buttons, difficulty)
	_refresh_toggles(_team_buttons, team_choice)
	_mode_desc.text = L10n.t(_desc_key_for_mode(mode_id))
	_map_desc.text = MapRegistry.map_desc(MapRegistry.get_map(map_id))

	var overlay := self
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)


var _mode_desc: Label
var _map_desc: Label
var _lan_ip: LineEdit
var _lan_status: Label


func _desc_key_for_mode(id: String) -> String:
	for m in Game.MODES:
		if str(m["id"]) == id:
			return str(m["desc_key"])
	return "mode_control_point_desc"


func _section_label(text: String) -> Label:
	return UITheme.make_label(text, 20, UITheme.ACCENT)


func _refresh_toggles(dict: Dictionary, active: String) -> void:
	for key in dict:
		var b: Button = dict[key]
		b.set_pressed_no_signal(key == active)
		var sb := UITheme.panel_style(
			UITheme.PANEL_LIGHT if key == active else UITheme.PANEL,
			UITheme.ACCENT_DIM if key == active else Color(1, 1, 1, 0.06), 1, 8, 18)
		b.add_theme_stylebox_override("pressed", sb)
		b.add_theme_stylebox_override("hover", sb)
		b.add_theme_stylebox_override("normal", sb)


func _on_start() -> void:
	Game.start_match(
		mode_id, map_id, int(_bots_slider.value), difficulty,
		int(Game.DURATIONS[_duration_option.selected]), team_choice, false)


# --------------------------------------------------------------------- LAN

func _build_lan_row(box: VBoxContainer) -> void:
	box.add_child(_section_label(L10n.t("lan")))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	box.add_child(row)

	var host_btn := UITheme.make_button(L10n.t("lan_host"), 19)
	host_btn.custom_minimum_size = Vector2(240, 44)
	host_btn.pressed.connect(_on_lan_host)
	row.add_child(host_btn)

	_lan_ip = LineEdit.new()
	_lan_ip.text = "127.0.0.1"
	_lan_ip.placeholder_text = "192.168.1.10"
	_lan_ip.custom_minimum_size = Vector2(220, 44)
	row.add_child(_lan_ip)

	var join_btn := UITheme.make_button(L10n.t("lan_join"), 19)
	join_btn.custom_minimum_size = Vector2(240, 44)
	join_btn.pressed.connect(_on_lan_join)
	row.add_child(join_btn)

	_lan_status = UITheme.make_label("", 16, UITheme.DIM)
	box.add_child(_lan_status)
	Net.match_config_received.connect(_on_net_config)
	Net.join_failed.connect(func(): _lan_status.text = L10n.t("lan_failed"))


func _on_lan_host() -> void:
	if not Net.host_game():
		_lan_status.text = L10n.t("lan_failed")
		return
	_lan_status.text = "%s :%d" % [L10n.t("lan_hosting"), Net.DEFAULT_PORT]
	Game.start_match(
		mode_id, map_id, int(_bots_slider.value), difficulty,
		int(Game.DURATIONS[_duration_option.selected]), team_choice, false)


func _on_lan_join() -> void:
	var ip := _lan_ip.text.strip_edges()
	if ip.is_empty():
		ip = "127.0.0.1"
	if not Net.join_game(ip, Net.DEFAULT_PORT):
		_lan_status.text = L10n.t("lan_failed")
		return
	_lan_status.text = L10n.t("lan_waiting")


func _on_net_config(config: Dictionary) -> void:
	Game.start_match_from_net(config)
