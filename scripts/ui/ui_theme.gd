extends RefCounted

# UiTheme: Wspólne style Cassette Futurism / Industrial Hard Sci-Fi dla HUD i paneli.

const BG_DARK: Color = Color(0.08, 0.10, 0.11, 0.95)
const BG_HEADER: Color = Color(0.13, 0.16, 0.17, 1.0)
const BORDER_STEEL: Color = Color(0.32, 0.40, 0.42, 0.95)
const AMBER: Color = Color(0.92, 0.68, 0.16, 1.0)
const CRT_GREEN: Color = Color(0.28, 0.88, 0.45, 1.0)
const ALERT_RED: Color = Color(0.95, 0.28, 0.22, 1.0)
const KM_PER_UNIT: float = 100.0

static func format_distance(dist_units: float) -> String:
	var d_km: float = dist_units * KM_PER_UNIT
	if d_km >= 1000000.0:
		return "%.2f mln km" % (d_km / 1000000.0)
	elif d_km >= 10000.0:
		return "%.0f tys. km" % (d_km / 1000.0)
	return "%.0f km" % d_km

static func apply_panel_style(panel: Panel, border_col: Color = BORDER_STEEL, bg_col: Color = BG_DARK) -> void:
	if not panel:
		return
	var style := StyleBoxFlat.new()
	style.bg_color = bg_col
	style.border_color = border_col
	style.set_border_width_all(1)
	style.set_corner_radius_all(3)
	panel.add_theme_stylebox_override("panel", style)

static func apply_button_style(btn: Button) -> void:
	if not btn:
		return
	btn.focus_mode = Control.FOCUS_NONE
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(0.14, 0.17, 0.18, 1.0)
	normal.border_color = Color(0.28, 0.35, 0.37, 0.9)
	normal.set_border_width_all(1)
	normal.set_corner_radius_all(2)

	var hover := normal.duplicate()
	hover.bg_color = Color(0.19, 0.24, 0.25, 1.0)
	hover.border_color = AMBER

	var pressed := normal.duplicate()
	pressed.bg_color = Color(0.10, 0.13, 0.14, 1.0)
	pressed.border_color = CRT_GREEN

	var disabled := normal.duplicate()
	disabled.bg_color = Color(0.09, 0.11, 0.12, 0.7)
	disabled.border_color = Color(0.20, 0.24, 0.25, 0.5)

	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", pressed)
	btn.add_theme_stylebox_override("disabled", disabled)
	btn.add_theme_color_override("font_color", Color(0.86, 0.91, 0.92))
	btn.add_theme_color_override("font_hover_color", Color(1.0, 0.88, 0.55))

static func apply_progress_style(bar: ProgressBar, fill_col: Color) -> void:
	if not bar:
		return
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.05, 0.07, 0.08, 1.0)
	bg.border_color = Color(0.24, 0.30, 0.32, 0.9)
	bg.set_border_width_all(1)
	bg.set_corner_radius_all(2)

	var fill := StyleBoxFlat.new()
	fill.bg_color = fill_col
	fill.set_corner_radius_all(1)

	bar.add_theme_stylebox_override("background", bg)
	bar.add_theme_stylebox_override("fill", fill)
