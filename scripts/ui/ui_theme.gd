extends RefCounted

# UiTheme: Wspólne style Cassette Futurism / Industrial Hard Sci-Fi dla HUD i paneli.

const BG_DARK: Color = Color(0.08, 0.10, 0.11, 0.95)
const BG_HEADER: Color = Color(0.13, 0.16, 0.17, 1.0)
const BORDER_STEEL: Color = Color(0.32, 0.40, 0.42, 0.95)
const AMBER: Color = Color(0.92, 0.68, 0.16, 1.0)
const CRT_GREEN: Color = Color(0.28, 0.88, 0.45, 1.0)
const ALERT_RED: Color = Color(0.95, 0.28, 0.22, 1.0)
const KM_PER_UNIT: float = 100.0
static var _tex_cache: Dictionary = {}

static func get_tex(path: String) -> Texture2D:
	if _tex_cache.has(path):
		return _tex_cache[path]
	var tex: Texture2D = load(path) if ResourceLoader.exists(path) else null
	_tex_cache[path] = tex
	return tex

static func get_system_icon(idx: int) -> AtlasTexture:
	var atlas := get_tex("res://assets/sprites/ui/icon_systems_atlas.png")
	if not atlas:
		return null
	var at := AtlasTexture.new()
	at.atlas = atlas
	at.region = Rect2(clampi(idx, 0, 7) * 32, 16, 32, 32)
	return at

static func apply_panel_textured(panel: Panel, wide: bool = false) -> void:
	if not panel:
		return
	var tex_path := "res://assets/sprites/panels/panel_bg_430x448.png" if wide else "res://assets/sprites/panels/panel_bg_360x340.png"
	var tex := get_tex(tex_path)
	if not tex:
		apply_panel_style(panel, BORDER_STEEL, BG_DARK)
		return
	var sb := StyleBoxTexture.new()
	sb.texture = tex
	sb.set_content_margin_all(0)
	panel.add_theme_stylebox_override("panel", sb)

static func apply_slider_style(slider: HSlider) -> void:
	if not slider:
		return
	var knob := get_tex("res://assets/sprites/panels/slider_knob.png")
	if knob:
		slider.add_theme_icon_override("grabber", knob)
		slider.add_theme_icon_override("grabber_highlight", knob)
		slider.add_theme_icon_override("grabber_disabled", knob)
	var track := StyleBoxFlat.new()
	track.bg_color = Color(0.05, 0.06, 0.07, 1.0)
	track.border_color = Color(0.28, 0.34, 0.36, 0.9)
	track.set_border_width_all(1)
	track.set_corner_radius_all(2)
	track.content_margin_top = 4
	track.content_margin_bottom = 4
	var grab_area := StyleBoxFlat.new()
	grab_area.bg_color = Color(0.76, 0.56, 0.16, 0.85)
	grab_area.set_corner_radius_all(1)
	slider.add_theme_stylebox_override("slider", track)
	slider.add_theme_stylebox_override("grabber_area", grab_area)
	slider.add_theme_stylebox_override("grabber_area_highlight", grab_area)

static func make_hazard_strip(pos: Vector2, sz: Vector2) -> TextureRect:
	var tr := TextureRect.new()
	tr.position = pos
	tr.size = sz
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tr.texture = get_tex("res://assets/sprites/ui/hazard_stripe_tile.png")
	tr.stretch_mode = TextureRect.STRETCH_TILE
	return tr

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
