class_name UiStyle extends RefCounted

const INK := Color("#33404F")
const PAPER := Color("#FBF6EA")
const RULE := Color("#C9D6E3")
const MARKER := Color("#F2A541")
const HIT := Color("#4CA86B")
const GAP := Color("#D9534F")
const STRAY := Color("#F08A6C")
const STAR := Color("#F2C14E")

const DARK_SKY_LUMINANCE := 0.5
const HAND_PATH := "res://assets/fonts/Caveat-Variable.ttf"
const UI_PATH := "res://assets/fonts/Nunito-Variable.ttf"

static var _fonts: Dictionary = {}
static var _theme: Theme


# Ink colour that reads on the named sky: paper on dusk and night, ink otherwise.
static func sky_ink(sky: String) -> Color:
	return PAPER if Skies.colors(sky)[0].get_luminance() < DARK_SKY_LUMINANCE else INK


static func hand(weight: int = 600) -> Font:
	return _font(HAND_PATH, weight)


static func ui(weight: int = 500) -> Font:
	return _font(UI_PATH, weight)


static func theme() -> Theme:
	if _theme != null:
		return _theme
	_theme = Theme.new()
	_theme.default_font = ui()
	_theme.default_font_size = 17
	for state in ["normal", "hover", "pressed", "focus", "disabled"]:
		var box := StyleBoxFlat.new()
		box.bg_color = PAPER
		if state == "hover" or state == "focus":
			box.bg_color = PAPER.lerp(MARKER, 0.25)
		elif state == "pressed":
			box.bg_color = PAPER.lerp(MARKER, 0.5)
		elif state == "disabled":
			box.bg_color = PAPER.lerp(RULE, 0.6)
		box.set_border_width_all(2)
		box.border_color = Color(INK, 0.4) if state == "disabled" else INK
		box.set_corner_radius_all(6)
		box.content_margin_left = 16.0
		box.content_margin_right = 16.0
		box.content_margin_top = 6.0
		box.content_margin_bottom = 6.0
		_theme.set_stylebox(state, "Button", box)
	_theme.set_font("font", "Button", ui(700))
	_theme.set_font_size("font_size", "Button", 17)
	_theme.set_color("font_color", "Button", INK)
	_theme.set_color("font_hover_color", "Button", INK)
	_theme.set_color("font_pressed_color", "Button", INK)
	_theme.set_color("font_focus_color", "Button", INK)
	_theme.set_color("font_disabled_color", "Button", Color(INK, 0.45))
	return _theme


# Full-width centred label whose top edge sits at `top`.
static func caption(text: String, top: float, font: Font, font_size: int) -> Label:
	var label := Label.new()
	label.text = text
	label.position = Vector2(0.0, top)
	label.size = Vector2(1280.0, font_size * 1.4)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_override("font", font)
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", INK)
	return label


# Five-pointed star polygon centred on `centre`.
static func star_polygon(centre: Vector2, outer: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in 10:
		var radius := outer if i % 2 == 0 else outer * 0.45
		var angle := -PI * 0.5 + i * PI / 5.0
		points.append(centre + Vector2.from_angle(angle) * radius)
	return points


# Paper card with notebook rules, used by the briefing card and the result strip.
static func draw_card(canvas: CanvasItem, rect: Rect2, rule_spacing: float = 26.0) -> void:
	canvas.draw_rect(Rect2(rect.position + Vector2(3, 4), rect.size), Color(0, 0, 0, 0.12))
	canvas.draw_rect(rect, PAPER)
	var y := rect.position.y + rule_spacing
	while y < rect.end.y - 6.0:
		canvas.draw_line(Vector2(rect.position.x + 8.0, y), Vector2(rect.end.x - 8.0, y), RULE, 1.0)
		y += rule_spacing
	canvas.draw_rect(rect, INK, false, 2.0)


static func _font(path: String, weight: int) -> Font:
	var key := "%s:%d" % [path, weight]
	if _fonts.has(key):
		return _fonts[key]
	var variation := FontVariation.new()
	variation.base_font = load(path) as FontFile
	variation.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): weight}
	_fonts[key] = variation
	return variation
