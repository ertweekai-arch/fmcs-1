extends Control
## MAPS gallery: overview of all three maps with quick launch.

signal close_requested


func _ready() -> void:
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
	box.add_theme_constant_override("separation", 12)
	box.custom_minimum_size = Vector2(940, 0)
	panel.add_child(box)
	box.add_child(UITheme.make_header(L10n.t("maps")))

	for m in MapRegistry.maps():
		var row := PanelContainer.new()
		row.add_theme_stylebox_override("panel", UITheme.panel_style(UITheme.PANEL_LIGHT, Color(1, 1, 1, 0.05), 1, 10, 16))
		box.add_child(row)
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 20)
		row.add_child(h)
		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(info)
		info.add_child(UITheme.make_label(MapRegistry.map_name(m), 26, UITheme.ACCENT))
		var desc := UITheme.make_label(MapRegistry.map_desc(m), 17, UITheme.DIM)
		desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		info.add_child(desc)
		var play := UITheme.make_button(L10n.t("play"), 18)
		play.custom_minimum_size = Vector2(160, 44)
		var id := str(m["id"])
		play.pressed.connect(func():
			Game.start_match(
				str(Game.session["mode_id"]), id,
				int(Game.session["bot_count"]), str(Game.session["difficulty"]),
				int(Game.session["duration_min"]), str(Game.session["team_choice"]), false))
		h.add_child(play)

	box.add_child(UITheme.hsep(8))
	var hint := UITheme.make_label(L10n.t("map_play_hint"), 16, UITheme.DIM)
	box.add_child(hint)
	var back := UITheme.make_button(L10n.t("back"), 20)
	back.pressed.connect(func(): close_requested.emit())
	box.add_child(back)
