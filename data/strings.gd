class_name Strings extends RefCounted

const TITLE := "Drift Script"

const FRAME := {
	"00": "Test sky.",
}


static func frame(level_number: String) -> String:
	return FRAME.get(level_number, "")
