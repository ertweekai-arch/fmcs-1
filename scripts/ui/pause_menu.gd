extends CanvasLayer
## Pause menu (ESC). Runs while the tree is paused.

var _panel: Control


func _ready() -> void:
	layer = 15
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(root)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.6)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(center)
	_panel = PanelContainer.new()
	_panel.add_theme_stylebox_override("panel", UITheme.panel_style(UITheme.PANEL, UITheme.ACCENT_DIM, 1, 12, 30))
	center.add_child(_panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	box.custom_minimum_size = Vector2(360, 0)
	_panel.add_child(box)
	var title := UITheme.make_label(L10n.t("paused"), 40, UITheme.ACCENT)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	var resume := UITheme.make_button(L10n.t("resume"), 22)
	resume.pressed.connect(resume_game)
	box.add_child(resume)
	var leave := UITheme.make_button(L10n.t("leave_match"), 22)
	leave.pressed.connect(leave_match)
	box.add_child(leave)


func _process(_delta: float) -> void:
	visible = get_tree().paused


func _unhandled_input(event: InputEvent) -> void:
	if get_tree().paused and event.is_action_pressed("pause"):
		resume_game()
		get_viewport().set_input_as_handled()


func resume_game() -> void:
	GameAudio.play_ui("ui_back")
	get_tree().paused = false
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)


func leave_match() -> void:
	get_tree().paused = false
	GameAudio.stop_ambient()
	GameAudio.play_music("music_menu")
	Net.leave()
	Game.change_scene(Game.MAIN_MENU_SCENE)
