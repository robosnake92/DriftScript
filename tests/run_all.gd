extends SceneTree

const TEST_DIR := "res://tests/"

var _collector := ErrorCollector.new()


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await process_frame
	OS.add_logger(_collector)
	var args := CliArgs.parse(OS.get_cmdline_user_args())
	var only := str(args.get("only", ""))
	var slow := args.has("slow")
	var files := _discover(slow, only)
	var failed := 0
	var total_checks := 0
	for path in files:
		var script := load(path) as GDScript
		if script == null or not script.can_instantiate():
			print("FAIL %s: script did not load" % path)
			failed += 1
			continue
		var started := Time.get_ticks_msec()
		var case_failures := PackedStringArray()
		var instance: Object = script.new()
		for method in script.get_script_method_list():
			var name: String = method["name"]
			if not name.begins_with("test_"):
				continue
			_collector.clear()
			var case := instance as TestCase
			var before := case.failures.size()
			instance.call(name)
			for i in range(before, case.failures.size()):
				case.failures[i] = "%s: %s" % [name, case.failures[i]]
			for msg in _collector.messages:
				case.failures.append("%s: engine error: %s" % [name, msg])
		var tc := instance as TestCase
		total_checks += tc.checks
		case_failures = tc.failures
		var elapsed := (Time.get_ticks_msec() - started) / 1000.0
		if case_failures.is_empty():
			print("PASS %s (%d checks, %.1fs)" % [path.get_file(), tc.checks, elapsed])
		else:
			failed += 1
			print("FAIL %s" % path.get_file())
			for f in case_failures:
				print("  - %s" % f)
	print("%d files, %d checks, %d failed" % [files.size(), total_checks, failed])
	OS.remove_logger(_collector)
	quit(1 if failed > 0 else 0)


func _discover(slow: bool, only: String) -> PackedStringArray:
	var out := PackedStringArray()
	for file in DirAccess.get_files_at(TEST_DIR):
		if not file.begins_with("test_") or not file.ends_with(".gd") or file == "test_case.gd":
			continue
		if file.begins_with("test_slow_") and not slow:
			continue
		if not only.is_empty() and not file.contains(only):
			continue
		out.append(TEST_DIR + file)
	out.sort()
	return out
