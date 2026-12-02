class_name CliArgs extends RefCounted

# Flags after `--` become keys: `--at 10` maps "at" to "10", a bare `--lens` maps "lens" to "true".
static func parse(args: PackedStringArray) -> Dictionary:
	var out := {}
	var i := 0
	while i < args.size():
		var arg := args[i]
		if arg.begins_with("--"):
			var key := arg.substr(2)
			if i + 1 < args.size() and not args[i + 1].begins_with("--"):
				out[key] = args[i + 1]
				i += 1
			else:
				out[key] = "true"
		i += 1
	return out


static func current() -> Dictionary:
	return parse(OS.get_cmdline_user_args())
