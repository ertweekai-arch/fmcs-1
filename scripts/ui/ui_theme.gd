class_name UITheme
## Shared dark industrial UI style helpers.

const BG := Color(0.045, 0.06, 0.08)
const PANEL := Color(0.09, 0.11, 0.145, 0.86)
const PANEL_LIGHT := Color(0.13, 0.16, 0.2, 0.92)
const ACCENT := Color(0.91, 0.64, 0.24)
const ACCENT_DIM := Color(0.91, 0.64, 0.24, 0.35)
const TEXT := Color(0.90, 0.89, 0.86)
const DIM := Color(0.60, 0.63, 0.68)
const DANGER := Color(0.85, 0.3, 0.25)
const GOOD := Color(0.4, 0.78, 0.4)


static func panel_style(bg := PANEL, border_color := Color(1, 1, 1, 0.07), border_w := 1, radius := 10, margin := 14) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border_color
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = margin
	sb.content_margin_right = margin
	sb.content_margin_top = margin * 0.7
	sb.content_margin_bottom = margin * 0.7
	return sb


static func make_button(text: String, font_size := 24) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", font_size)
	b.add_theme_color_override("font_color", TEXT)
	b.add_theme_color_override("font_hover_color", ACCENT)
	b.add_theme_color_override("font_pressed_color", ACCENT)
	b.add_theme_color_override("font_disabled_color", DIM)
	var normal := panel_style(PANEL, Color(1, 1, 1, 0.06), 1, 8, 18)
	var hover := panel_style(PANEL_LIGHT, ACCENT_DIM, 1, 8, 18)
	var pressed := panel_style(Color(0.16, 0.13, 0.08, 0.95), ACCENT, 1, 8, 18)
	b.add_theme_stylebox_override("normal", normal)
	b.add_theme_stylebox_override("hover", hover)
	b.add_theme_stylebox_override("pressed", pressed)
	b.add_theme_stylebox_override("disabled", panel_style(Color(0.08, 0.09, 0.1, 0.6)))
	wire_sounds(b)
	return b


static func wire_sounds(b: Button) -> void:
	b.mouse_entered.connect(func(): GameAudio.play_ui("ui_hover"))
	b.pressed.connect(func(): GameAudio.play_ui("ui_click"))


static func make_label(text: String, size: int, color := TEXT) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l


static func make_header(text: String) -> Label:
	var l := make_label(text, 34, ACCENT)
	return l


static func hsep(height := 10) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(0, height)
	return c


static func make_progress(fg := ACCENT, bg := Color(0.12, 0.13, 0.15, 0.9)) -> ProgressBar:
	var pb := ProgressBar.new()
	pb.show_percentage = false
	pb.custom_minimum_size = Vector2(220, 14)
	var fg_style := StyleBoxFlat.new()
	fg_style.bg_color = fg
	fg_style.set_corner_radius_all(4)
	var bg_style := StyleBoxFlat.new()
	bg_style.bg_color = bg
	bg_style.set_corner_radius_all(4)
	pb.add_theme_stylebox_override("fill", fg_style)
	pb.add_theme_stylebox_override("background", bg_style)
	return pb
