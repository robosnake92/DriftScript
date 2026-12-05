class_name LevelCard extends Button

signal chosen(id: String)

const WORD_FONT_MAX := 26
const WORD_FONT_MIN := 14

var level_id: String = ""
var _number: int = 0
var _word: String = ""
var _stars: int = 0
var _best: Dictionary = {}
var _unlocked: bool = false


# `best` maps a lettering to its best legibility (0-1); letterings never finished are absent.
func setup(number: int, id: String, unlocked: bool, stars: int, best: Dictionary = {}) -> void:
	level_id = id
	_number = number
	_unlocked = unlocked
	_stars = stars
	_best = best
	disabled = not unlocked
	var loaded := LevelLoader.load_level(id, GameFlow.balance)
	_word = Glyphs.display(loaded.level.word).replace("|", " / ") if loaded.ok() else ""
	pressed.connect(func() -> void: chosen.emit(level_id))
	queue_redraw()


func _draw() -> void:
	var ink := UiStyle.INK if _unlocked else Color(UiStyle.INK, 0.45)
	draw_string(UiStyle.hand(700), Vector2(14.0, 42.0), Strings.LEVEL_NUMBER % _number,
		HORIZONTAL_ALIGNMENT_LEFT, -1.0, 34, ink)
	if _unlocked:
		var row := 0
		for style: Glyphs.Style in [Glyphs.Style.PRINT, Glyphs.Style.CURSIVE]:
			if not _best.has(style):
				continue
			var label: String = Strings.BEST_PRINT if style == Glyphs.Style.PRINT else Strings.BEST_CURSIVE
			var active := style == Glyphs.style
			draw_string(UiStyle.ui(800 if active else 600), Vector2(14.0, 27.0 + row * 19.0),
				label % roundi(float(_best[style]) * 100.0), HORIZONTAL_ALIGNMENT_RIGHT,
				size.x - 28.0, 15, Color(UiStyle.INK, 0.9 if active else 0.5))
			row += 1
	var text := _word if _unlocked else Strings.LOCKED
	var font := UiStyle.ui(700)
	var font_size := WORD_FONT_MAX
	while font_size > WORD_FONT_MIN and font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size).x > size.x - 28.0:
		font_size -= 1
	draw_string(font, Vector2(14.0, 82.0), text, HORIZONTAL_ALIGNMENT_LEFT, size.x - 28.0, font_size, ink)
	for i in 3:
		var centre := Vector2(size.x * 0.5 + (i - 1) * 40.0, size.y - 30.0)
		var color := Color(UiStyle.INK, 0.15)
		if _unlocked and i < _stars:
			color = UiStyle.STAR
		draw_colored_polygon(UiStyle.star_polygon(centre, 14.0), color)
