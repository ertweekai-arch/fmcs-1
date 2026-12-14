extends Control
## STATISTICS window: profile stats and achievements.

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
	box.add_theme_constant_override("separation", 10)
	box.custom_minimum_size = Vector2(860, 0)
	panel.add_child(box)
	box.add_child(UITheme.make_header(L10n.t("statistics")))

	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 30)
	box.add_child(columns)

	var s: Dictionary = Profile.stats
	var left := VBoxContainer.new()
	left.add_theme_constant_override("separation", 4)
	columns.add_child(left)
	var winrate := 0.0
	if int(s["matches"]) > 0:
		winrate = 100.0 * int(s["wins"]) / int(s["matches"])
	var fav := Profile.favorite_map()
	var fav_map := MapRegistry.map_name(MapRegistry.get_map(fav)) if fav != "" else L10n.t("no_data")
	var stats_lines := [
		"%s: %d" % [L10n.t("matches"), int(s["matches"])],
		"%s: %d" % [L10n.t("wins"), int(s["wins"])],
		"%s: %d" % [L10n.t("losses"), int(s["losses"])],
		"Win rate: %.0f%%" % winrate,
		"%s: %d" % [L10n.t("personal_score"), int(s["total_points"])],
		"Best match: %d" % int(s["best_match_score"]),
		"%s: %d" % [L10n.t("tags"), int(s["total_tags"])],
		"%s: %d" % [L10n.t("captures"), int(s["total_captures"])],
		"%s: %d" % [L10n.t("deliveries"), int(s["total_deliveries"])],
		"%s: %s" % [L10n.t("time_played"), L10n.fmt_time(int(s["time_played_sec"]))],
		"%s: %s" % [L10n.t("favorite_map"), fav_map],
	]
	for line in stats_lines:
		left.add_child(UITheme.make_label(line, 18))

	var right := VBoxContainer.new()
	right.add_theme_constant_override("separation", 4)
	columns.add_child(right)
	right.add_child(UITheme.make_label(L10n.t("achievements"), 22, UITheme.ACCENT))
	for def in Profile.achievement_defs:
		var unlocked := Profile.has_achievement(str(def["id"]))
		var title_key := "title_" + L10n.language
		var desc_key := "desc_" + L10n.language
		var color := UITheme.ACCENT if unlocked else UITheme.DIM
		var title_text := ("★ %s" if unlocked else "☆ %s") % str(def.get(title_key, def.get("title_en", "")))
		right.add_child(UITheme.make_label(title_text, 18, color))
		right.add_child(UITheme.make_label("   " + str(def.get(desc_key, def.get("desc_en", ""))), 14, UITheme.DIM))

	box.add_child(UITheme.hsep(8))
	var back := UITheme.make_button(L10n.t("back"), 20)
	back.pressed.connect(func(): close_requested.emit())
	box.add_child(back)
