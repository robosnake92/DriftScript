class_name LevelSelect extends Control

const COLUMNS := 5
const CARD_SIZE := Vector2(216.0, 140.0)
const CARD_GAP := Vector2(20.0, 20.0)
const GRID_TOP := 150.0
const SKY := "sky_noon"

var _args := CliArgs.current()


func _ready() -> void:
	theme = UiStyle.theme()
	size = Vector2(1280.0, 720.0)
	var sky := SkyView.new()
	add_child(sky)
	sky.setup(SKY)
	add_child(UiStyle.caption(Strings.LEVEL_SELECT_TITLE, 52.0, UiStyle.hand(700), 64))
	var progress := GameFlow.progress
	var grid_width := COLUMNS * CARD_SIZE.x + (COLUMNS - 1) * CARD_GAP.x
	var left := (1280.0 - grid_width) * 0.5
	var focus_id := progress.continue_level()
	var focus_card: LevelCard = null
	for i in progress.order.size():
		var id := progress.order[i]
		var card := LevelCard.new()
		card.position = Vector2(left + (i % COLUMNS) * (CARD_SIZE.x + CARD_GAP.x),
			GRID_TOP + (i / COLUMNS) * (CARD_SIZE.y + CARD_GAP.y))
		card.size = CARD_SIZE
		add_child(card)
		var best := {}
		for style: Glyphs.Style in Progress.SCORE_SECTIONS:
			if progress.has_score(id, style):
				best[style] = progress.score(id, style)
		card.setup(i + 1, id, progress.is_unlocked(id), progress.stars(id), best)
		card.chosen.connect(GameFlow.start_level)
		if id == focus_id or (focus_card == null and focus_id == ""):
			focus_card = card
	var back := Button.new()
	back.text = Strings.BACK
	back.size = Vector2(150.0, 46.0)
	back.position = Vector2(left, 60.0)
	back.pressed.connect(GameFlow.go_title)
	add_child(back)
	if focus_card != null:
		focus_card.grab_focus.call_deferred()

