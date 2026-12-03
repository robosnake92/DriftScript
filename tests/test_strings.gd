extends TestCase

const MAX_CHARS := 70


func test_framing_lines_and_hints_fit() -> void:
	for n in range(1, 16):
		var key := "%02d" % n
		var frame := Strings.frame(key)
		check(frame != "", "level %s has a framing line" % key)
		check(frame.length() <= MAX_CHARS, "frame %s is %d characters" % [key, frame.length()])
		check(Strings.hint(key).length() <= MAX_CHARS, "hint %s fits" % key)
	for n in [1, 2, 3, 4, 5, 8, 10, 12]:
		check(Strings.hint("%02d" % n) != "", "level %d has a hint" % n)
