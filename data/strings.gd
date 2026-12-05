class_name Strings extends RefCounted

const TITLE := "Drift Script"

const START := "Start"
const CONTINUE := "Continue"
const QUIT := "Quit"
const TAKE_OFF := "Take off"
const NEXT := "Next"
const RETRY := "Retry"
const LEVEL_SELECT := "Level select"
const REVEAL_IN := "reveal in"
const REVEAL_AT := "Reveal at %d s"
const WINDOW := "then a %d s window"
const LENS := "Forecast lens: %s s"
const LENS_FULL := "Forecast marker: always on"
const LENS_NONE := "Forecast: none"
const COVERED := "covered %d%%"
const ON_LETTER := "on-letter %d%%"
const LEGIBILITY := "Legibility %d%%"
const LEVEL_NUMBER := "Level %d"
const WIND_SUMMARY := "Wind: %s"
const WIND_NONE := "calm"
const PAUSED := "Paused"
const RESUME := "Resume"
const RESTART := "Restart"
const SETTINGS := "Settings"
const QUIT_TO_TITLE := "Quit to title"
const BACK := "Back"
const VOLUME := "Master volume"
const FULLSCREEN := "Fullscreen"
const CURSIVE := "Cursive lettering"
const LENS_BAR := "lens"
const BEST := "Best"
const LOCKED := "Locked"
const BEST_PRINT := "Print %d%%"
const BEST_CURSIVE := "Cursive %d%%"
const LEVEL_SELECT_TITLE := "Choose a show"
const END_TITLE := "Season's end"
const END_STARS := "%d / 45 stars"
const END_THANKS := "THANK YOU|FOR FLYING"
const END_BACK := "Back to title"
const WIND_SPEED := "%d kn"

const RESULT := [
	"The crowd squints.",
	"Polite applause.",
	"The crowd cheers.",
	"Perfect lettering!",
]

const FRAME := {
	"00": "Test sky.",
	"01": "First show of the season. A steady breeze off the hills.",
	"02": "The mayor wants a proper greeting.",
	"03": "Sinking air over the lake this morning.",
	"04": "The fair's opening. Two layers of wind today.",
	"05": "Kite-flying contest below. The wind turns with height.",
	"06": "Long word, long lunch on the lawn.",
	"07": "The band strikes up. The air is settling.",
	"08": "A warm field makes the air rise.",
	"09": "Two thermals and a lazy breeze.",
	"10": "Gusts on the gust strip, right on schedule.",
	"11": "High summer. Everything at once.",
	"12": "The crowd wants more. They'll look up whenever they like.",
	"13": "Fireworks later; letters first.",
	"14": "Say it to the volunteers.",
	"15": "Last show of the season. Make it count.",
}

const HINT := {
	"01": "Smoke drifts until the reveal. Start your first letter upwind.",
	"02": "The orange ring shows where smoke laid now will be at the reveal.",
	"03": "The wind can push down too. Write a little high.",
	"04": "Bands drift at different speeds. Hold right mouse to peek ahead.",
	"05": "The lens runs out. Save it for where you're least sure.",
	"08": "Thermals lift smoke. Write low inside them.",
	"10": "Gusts are on the strip at the top. Plan for their timing.",
	"12": "The word must read for the whole window, not one moment.",
}


static func frame(level_number: String) -> String:
	return FRAME.get(level_number, "")


static func hint(level_number: String) -> String:
	return HINT.get(level_number, "")


static func result_line(stars: int) -> String:
	return RESULT[clampi(stars, 0, RESULT.size() - 1)]
