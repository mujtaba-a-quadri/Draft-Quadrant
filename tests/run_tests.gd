extends Node
## Headless test runner. Finds every `res://tests/test_*.gd`, and for every method
## in it whose name starts with `test_`, builds a fresh arena, runs the method and
## reports it. One line per check, one line per test, a summary, and an exit code
## (0 = all passed, 1 = something failed), so a grader only reads the last line or
## the exit code.
##
##   godot --headless --path . --fixed-fps 60 res://tests/run_tests.tscn
##   godot --headless --path . --fixed-fps 60 res://tests/run_tests.tscn -- --test=relics
##   godot --headless --path . --fixed-fps 60 res://tests/run_tests.tscn -- --test=relics::test_whetstone
##
## `--test=` matches a file name without `test_` / `.gd` (or the whole file name),
## optionally `::method`. A test fails on a failed check, on a script error while
## it runs (caught through a Logger, since GDScript has no exceptions), on running
## no checks at all, or on not finishing within TIMEOUT_S of game time.
##
## Nothing here has a class_name, so a headless run needs no editor rescan.

const HARNESS := preload("res://tests/harness.gd")
const TESTS_DIR := "res://tests/"
const TIMEOUT_S := 120.0


## Catches engine and script errors so a test that crashes half way counts as a
## failure instead of silently stopping. Godot calls it from any thread.
class ErrorCatcher extends Logger:
	var mutex := Mutex.new()
	var errors: Array = []

	func _log_error(function: String, file: String, line: int, code: String, rationale: String,
			_editor_notify: bool, error_type: int, _script_backtraces: Array) -> void:
		if error_type == ERROR_TYPE_WARNING:
			return
		var what := rationale if rationale != "" else code
		mutex.lock()
		errors.append("%s (%s:%d in %s)" % [what, file, line, function])
		mutex.unlock()

	func _log_message(_message: String, _error: bool) -> void:
		pass

	func take() -> Array:
		mutex.lock()
		var out := errors.duplicate()
		errors.clear()
		mutex.unlock()
		return out


var catcher := ErrorCatcher.new()


func _ready() -> void:
	OS.add_logger(catcher)
	# test matches leave no replays behind in user://replays
	DDMatchSim.autosave = false
	_run_all.call_deferred()


func _filter() -> Array:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--test="):
			var parts := String(a.substr(7)).split("::")
			return [parts[0], parts[1] if parts.size() > 1 else ""]
	return ["", ""]


func _test_files(file_filter: String) -> Array:
	var out: Array = []
	for f in ResourceLoader.list_directory(TESTS_DIR):
		var name := String(f)
		if not (name.begins_with("test_") and name.ends_with(".gd")):
			continue
		var short := name.trim_prefix("test_").trim_suffix(".gd")
		if file_filter != "" and file_filter != short and file_filter != name:
			continue
		out.append(name)
	out.sort()
	return out


func _run_all() -> void:
	var filt := _filter()
	var files := _test_files(String(filt[0]))
	var passed := 0
	var failed := 0
	if files.is_empty():
		print("RESULT passed=0 failed=1 (no test files matched)")
		get_tree().quit(1)
		return
	for file in files:
		var script: GDScript = load(TESTS_DIR + file)
		if script == null or not script.can_instantiate():
			print("FAIL %s  (did not compile)" % file)
			failed += 1
			continue
		var methods: Array = []
		for m in script.get_script_method_list():
			var mn := String(m["name"])
			if mn.begins_with("test_") and not methods.has(mn):
				if String(filt[1]) == "" or String(filt[1]) == mn:
					methods.append(mn)
		for mn in methods:
			var ok := await _run_one(script, file.trim_suffix(".gd"), mn)
			if ok:
				passed += 1
			else:
				failed += 1
	print("RESULT passed=%d failed=%d" % [passed, failed])
	get_tree().quit(0 if failed == 0 else 1)


func _run_one(script: GDScript, file: String, method: String) -> bool:
	var label := "%s::%s" % [file, method]
	catcher.take()
	var t = HARNESS.new()
	t.label = label
	add_child(t)
	await t.restart()
	var obj = script.new()
	_invoke(obj, method, t)
	var waited := 0.0
	while not t.done and waited < TIMEOUT_S:
		await get_tree().physics_frame
		waited += 1.0 / float(Engine.physics_ticks_per_second)
	var errs := catcher.take()
	var reasons: Array = []
	if not t.done:
		reasons.append("did not finish within %.0f s" % TIMEOUT_S)
	for e in errs:
		reasons.append("error: " + String(e))
	if t.fails > 0:
		reasons.append("%d check(s) failed" % t.fails)
	if t.checks == 0 and reasons.is_empty():
		reasons.append("ran no checks")
	if reasons.is_empty():
		print("PASS %s" % label)
	else:
		print("FAIL %s  (%s)" % [label, "; ".join(reasons)])
	t.teardown()
	t.queue_free()
	await get_tree().physics_frame
	return reasons.is_empty()


func _invoke(obj, method: String, t) -> void:
	await obj.call(method, t)
	t.done = true
