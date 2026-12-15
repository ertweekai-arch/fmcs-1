extends Control
## End-of-match screen: result, reason, final score, personal stats,
## rewards and achievements. Buttons: rematch and main menu.

var result: Dictionary = {}


func setup(p_result: Dictionary) -> void:
	result = p_result
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_build()


func _build() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(root)

	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.72)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(center)

	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UITheme.panel_style(UITheme.PANEL, UITheme.ACCENT_DIM, 1, 14, 32))
	center.add_child(panel)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	box.custom_minimum_size = Vector2(560, 0)
	panel.add_child(box)

	var won := int(result.get("won", -1))
	var title_text := L10n.t("draw")
	var title_color := UITheme.DIM
	if won == 1:
		title_text = L10n.t("victory")
		title_color = UITheme.GOOD
	elif won == 0:
		title_text = L10n.t("defeat")
		title_color = UITheme.DANGER
	var title := UITheme.make_label(title_text, 56, title_color)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)

	var subtitle := UITheme.make_label(L10n.t("match_over") + " • " + L10n.t(str(result.get("reason", "win_reason_time"))), 20, UITheme.DIM)
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(subtitle)
	box.add_child(UITheme.hsep(8))

	var scores: Dictionary = result.get("scores", {})
	var score_line := UITheme.make_label(
		"%s %d : %d %s" % [Teams.name(0), int(scores.get("0", 0)), int(scores.get("1", 0)), Teams.name(1)],
		30, UITheme.TEXT)
	score_line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(score_line)

	var personal: Dictionary = result.get("personal", {})
	var stats_text := "%s: %d    %s: %d    %s: %d    %s: %d" % [
		L10n.t("personal_score"), int(personal.get("score", 0)),
		L10n.t("tags"), int(personal.get("tags", 0)),
		L10n.t("captures"), int(personal.get("captures", 0)),
		L10n.t("deliveries"), int(personal.get("deliveries", 0))]
	var stats_label := UITheme.make_label(stats_text, 19, UITheme.TEXT)
	stats_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(stats_label)

	var unlocked: Array = result.get("unlocked", [])
	if not unlocked.is_empty():
		box.add_child(UITheme.hsep(6))
		var rew := UITheme.make_label(L10n.t("rewards"), 22, UITheme.ACCENT)
		rew.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.add_child(rew)
		for id in unlocked:
			var def := Profile.achievement_by_id(str(id))
			var title_key := "title_" + L10n.language
			var line := UITheme.make_label("★ " + str(def.get(title_key, def.get("title_en", id))), 18, UITheme.TEXT)
			line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			box.add_child(line)
		if result.get("practice", false):
			var note := UITheme.make_label(L10n.t("practice_mode"), 16, UITheme.DIM)
			note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			box.add_child(note)

	box.add_child(UITheme.hsep(12))
	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", 18)
	box.add_child(buttons)
	var rematch := UITheme.make_button(L10n.t("rematch"), 22)
	rematch.pressed.connect(_on_rematch)
	buttons.add_child(rematch)
	var menu := UITheme.make_button(L10n.t("main_menu"), 22)
	menu.pressed.connect(_on_menu)
	buttons.add_child(menu)


func _on_rematch() -> void:
	get_tree().paused = false
	Game.start_match(
		str(Game.session["mode_id"]), str(Game.session["map_id"]),
		int(Game.session["bot_count"]), str(Game.session["difficulty"]),
		int(Game.session["duration_min"]), str(Game.session["team_choice"]),
		bool(Game.session["practice"]))


func _on_menu() -> void:
	get_tree().paused = false
	GameAudio.stop_music()
	GameAudio.play_music("music_menu")
	Net.leave()
	Game.change_scene(Game.MAIN_MENU_SCENE)
