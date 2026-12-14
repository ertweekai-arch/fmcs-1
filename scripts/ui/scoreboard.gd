extends Control
## TAB scoreboard: teams, agents, tags, objective actions and personal score.

var mm: MatchManager = null
var _table: VBoxContainer
var _rebuild_cd := 0.0


func setup(match_manager: MatchManager) -> void:
	mm = match_manager
	set_anchors_preset(Control.PRESET_FULL_RECT)
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE

	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.55)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)

	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UITheme.panel_style(UITheme.PANEL, UITheme.ACCENT_DIM, 1, 12, 24))
	center.add_child(panel)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	panel.add_child(box)
	box.add_child(UITheme.make_header(L10n.t("score")))
	_table = VBoxContainer.new()
	_table.add_theme_constant_override("separation", 4)
	box.add_child(_table)


func _process(delta: float) -> void:
	if mm == null:
		return
	visible = Input.is_action_pressed("scoreboard") and not mm.match_over
	if visible:
		_rebuild_cd -= delta
		if _rebuild_cd <= 0.0:
			_rebuild_cd = 0.3
			rebuild()


func rebuild() -> void:
	for child in _table.get_children():
		child.queue_free()
	for team in [0, 1]:
		var header := UITheme.make_label(Teams.name(team), 24, Teams.color(team))
		_table.add_child(header)
		var grid := GridContainer.new()
		grid.columns = 4
		grid.add_theme_constant_override("h_separation", 34)
		_table.add_child(grid)
		for col in [L10n.t("you").to_upper(), L10n.t("tags"), L10n.t("captures"), L10n.t("personal_score")]:
			grid.add_child(UITheme.make_label(col, 15, UITheme.DIM))
		var rows := []
		for agent in mm.agents:
			if agent.team_id != team:
				continue
			rows.append(agent)
		rows.sort_custom(func(a, b): return a.stats["score"] > b.stats["score"])
		for agent in rows:
			var name_text: String = agent.display_name()
			if agent is PlayerController:
				name_text = "> " + name_text
			var s: Dictionary = agent.stats
			grid.add_child(UITheme.make_label(name_text, 18))
			grid.add_child(UITheme.make_label(str(s["tags"]), 18))
			var objective := str(int(s["captures"]) + int(s["deliveries"]))
			grid.add_child(UITheme.make_label(objective, 18))
			grid.add_child(UITheme.make_label(str(s["score"]), 18, UITheme.ACCENT))
		_table.add_child(UITheme.hsep(6))
