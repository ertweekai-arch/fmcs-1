extends Control
## SETTINGS: video, audio, controls (with key rebinding) and gameplay.
## Every change is applied live and saved to user://settings.cfg.

signal close_requested

var _awaiting_action := ""
var _rebind_buttons := {}


func _ready() -> void:
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.55)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UITheme.panel_style(UITheme.PANEL, UITheme.ACCENT_DIM, 1, 14, 24))
	center.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	box.custom_minimum_size = Vector2(880, 560)
	panel.add_child(box)
	box.add_child(UITheme.make_header(L10n.t("settings")))

	var tabs := TabContainer.new()
	tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(tabs)
	tabs.add_child(_build_video_tab())
	tabs.add_child(_build_audio_tab())
	tabs.add_child(_build_controls_tab())
	tabs.add_child(_build_gameplay_tab())
	_apply_tab_titles(tabs)

	var back := UITheme.make_button(L10n.t("back"), 20)
	back.pressed.connect(func(): close_requested.emit())
	box.add_child(back)


func _apply_tab_titles(tabs: TabContainer) -> void:
	tabs.set_tab_title(0, L10n.t("video"))
	tabs.set_tab_title(1, L10n.t("audio"))
	tabs.set_tab_title(2, L10n.t("controls"))
	tabs.set_tab_title(3, L10n.t("gameplay"))


func _build_video_tab() -> ScrollContainer:
	var scroll := ScrollContainer.new()
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	box.custom_minimum_size = Vector2(820, 0)
	scroll.add_child(box)

	var res_row := _row(box, L10n.t("resolution"))
	var res_option := OptionButton.new()
	for r in Settings.RESOLUTIONS:
		res_option.add_item("%d x %d" % [r.x, r.y])
	var current: Vector2i = Settings.video["resolution"]
	var idx := Settings.RESOLUTIONS.find(current)
	res_option.selected = idx if idx >= 0 else 2
	res_option.custom_minimum_size = Vector2(220, 38)
	res_option.item_selected.connect(func(i: int): Settings.set_value("video", "resolution", Settings.RESOLUTIONS[i]))
	res_row.add_child(res_option)

	_check_row(box, L10n.t("fullscreen"), "video", "fullscreen")
	_check_row(box, L10n.t("vsync"), "video", "vsync")
	_option_row(box, L10n.t("texture_quality"), "video", "texture_quality")
	_option_row(box, L10n.t("shadow_quality"), "video", "shadow_quality")
	_option_row(box, L10n.t("effect_quality"), "video", "effect_quality")
	_slider_row(box, L10n.t("draw_distance"), "video", "draw_distance", 100.0, 500.0, 10.0, "%.0f m")
	_slider_row(box, L10n.t("render_scale"), "video", "render_scale", 50.0, 100.0, 5.0, "%d%%")
	var note := UITheme.make_label("* texture/shadow/effect quality apply to the next match", 14, UITheme.DIM)
	box.add_child(note)
	return scroll


func _build_audio_tab() -> ScrollContainer:
	var scroll := ScrollContainer.new()
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	box.custom_minimum_size = Vector2(820, 0)
	scroll.add_child(box)
	_slider_row(box, L10n.t("master_volume"), "audio", "master", 0.0, 1.0, 0.05, "%d%%")
	_slider_row(box, L10n.t("music_volume"), "audio", "music", 0.0, 1.0, 0.05, "%d%%")
	_slider_row(box, L10n.t("sfx_volume"), "audio", "sfx", 0.0, 1.0, 0.05, "%d%%")
	_slider_row(box, L10n.t("ambient_volume"), "audio", "ambient", 0.0, 1.0, 0.05, "%d%%")
	_slider_row(box, L10n.t("ui_volume"), "audio", "ui", 0.0, 1.0, 0.05, "%d%%")
	return scroll


func _build_controls_tab() -> ScrollContainer:
	var scroll := ScrollContainer.new()
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	box.custom_minimum_size = Vector2(820, 0)
	scroll.add_child(box)
	_slider_row(box, L10n.t("mouse_sensitivity"), "controls", "mouse_sensitivity", 0.2, 5.0, 0.1, "%.1f")
	_check_row(box, L10n.t("mouse_inverted"), "controls", "mouse_inverted")
	box.add_child(UITheme.make_label(L10n.t("rebind_hint"), 15, UITheme.DIM))
	var actions := [
		["move_forward", L10n.t("key_move_forward")], ["move_back", L10n.t("key_move_back")],
		["move_left", L10n.t("key_move_left")], ["move_right", L10n.t("key_move_right")],
		["jump", L10n.t("key_jump")], ["sprint", L10n.t("key_sprint")],
		["crouch", L10n.t("key_crouch")], ["interact", L10n.t("key_interact")],
		["fire", L10n.t("key_fire")], ["reload", L10n.t("key_reload")],
		["scoreboard", L10n.t("key_scoreboard")],
		["pause", L10n.t("key_pause")],
	]
	for pair in actions:
		var action := str(pair[0])
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		box.add_child(row)
		var name_label := UITheme.make_label(str(pair[1]), 18)
		name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(name_label)
		var key_btn := UITheme.make_button(Settings.key_name(Settings.get_action_bind(action)), 16)
		key_btn.custom_minimum_size = Vector2(140, 34)
		key_btn.pressed.connect(func(): _begin_rebind(action, key_btn))
		row.add_child(key_btn)
		_rebind_buttons[action] = key_btn
	return scroll


func _build_gameplay_tab() -> ScrollContainer:
	var scroll := ScrollContainer.new()
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	box.custom_minimum_size = Vector2(820, 0)
	scroll.add_child(box)

	var lang_row := _row(box, L10n.t("language"))
	var lang_option := OptionButton.new()
	lang_option.add_item("English")
	lang_option.add_item("Русский")
	lang_option.selected = 1 if str(Settings.gameplay["language"]) == "ru" else 0
	lang_option.custom_minimum_size = Vector2(220, 38)
	lang_option.item_selected.connect(func(i: int):
		Settings.set_value("gameplay", "language", "ru" if i == 1 else "en"))
	lang_row.add_child(lang_option)

	_check_row(box, L10n.t("show_hud"), "gameplay", "show_hud")
	_option_row(box, L10n.t("bot_difficulty"), "gameplay", "default_bot_difficulty")
	return scroll


# ------------------------------------------------------------------- helpers

func _row(parent: Control, text: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	var label := UITheme.make_label(text, 18)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(label)
	parent.add_child(row)
	return row


func _check_row(parent: Control, text: String, section: String, key: String) -> void:
	var row := _row(parent, text)
	var check := CheckButton.new()
	check.button_pressed = bool(Settings.get(section)[key])
	check.toggled.connect(func(on: bool): Settings.set_value(section, key, on))
	row.add_child(check)


func _option_row(parent: Control, text: String, section: String, key: String) -> void:
	var row := _row(parent, text)
	var option := OptionButton.new()
	var options := [["low", L10n.t("low")], ["medium", L10n.t("medium")], ["high", L10n.t("high")]]
	for i in options.size():
		option.add_item(str(options[i][1]))
	var current := str(Settings.get(section)[key])
	var idx := 1
	for i in options.size():
		if options[i][0] == current:
			idx = i
	option.selected = idx
	option.custom_minimum_size = Vector2(220, 38)
	option.item_selected.connect(func(i: int): Settings.set_value(section, key, options[i][0]))
	row.add_child(option)


func _slider_row(parent: Control, text: String, section: String, key: String, minv: float, maxv: float, step: float, fmt: String) -> void:
	var row := _row(parent, text)
	var value_label := UITheme.make_label(fmt % float(Settings.get(section)[key]), 16, UITheme.ACCENT)
	value_label.custom_minimum_size = Vector2(80, 0)
	var slider := HSlider.new()
	slider.min_value = minv
	slider.max_value = maxv
	slider.step = step
	slider.value = float(Settings.get(section)[key])
	slider.custom_minimum_size = Vector2(260, 26)
	slider.value_changed.connect(func(v: float):
		Settings.set_value(section, key, v)
		value_label.text = fmt % v)
	row.add_child(slider)
	row.add_child(value_label)


# ------------------------------------------------------------------- rebinding

func _begin_rebind(action: String, btn: Button) -> void:
	_awaiting_action = action
	btn.text = "..."


func _input(event: InputEvent) -> void:
	if _awaiting_action == "":
		return
	if event is InputEventKey and event.pressed and not event.echo:
		get_viewport().set_input_as_handled()
		var key_event := event as InputEventKey
		var code := int(key_event.physical_keycode) if key_event.physical_keycode != 0 else int(key_event.keycode)
		if code != 0:
			Settings.set_action_bind(_awaiting_action, code)
		var btn: Button = _rebind_buttons[_awaiting_action]
		btn.text = Settings.key_name(code)
		_awaiting_action = ""
	elif event is InputEventMouseButton and event.pressed:
		_awaiting_action = ""
		for action in _rebind_buttons:
			var b: Button = _rebind_buttons[action]
			b.text = Settings.key_name(Settings.get_action_bind(action))
