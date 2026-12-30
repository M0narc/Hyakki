extends SceneTree
## Runs every test_* method in tests/test_*.gd. Use test.cmd, which also
## catches script errors: those stop a method without failing the process.

const TEST_DIR := "res://tests/"

var _total := 0
var _failed := 0


## Runs every test file and exits with 1 if anything failed.
func _initialize() -> void:
	# Scenes only become ready once the tree has started.
	await process_frame
	for file in DirAccess.get_files_at(TEST_DIR):
		if file.begins_with("test_") and file.ends_with(".gd") and file != "test_case.gd":
			_run_file(file)
	print("%d tests, %d failed" % [_total, _failed])
	quit(1 if _failed > 0 or _total == 0 else 0)


## Runs every test in a file.
func _run_file(file: String) -> void:
	var script: GDScript = load(TEST_DIR + file)
	if script == null or not script.can_instantiate():
		_fail(file, "does not compile")
		return
	for method in script.get_script_method_list():
		var method_name: String = method.name
		if method_name.begins_with("test_"):
			_run_test(script, file, method_name)


## Runs one test. A test that checks nothing counts as failed.
func _run_test(script: GDScript, file: String, method_name: String) -> void:
	_total += 1
	var test: TestCase = script.new()
	test.call(method_name)
	if test.checks == 0:
		test.failures.append("made no checks")
	if not test.failures.is_empty():
		_fail("%s %s" % [file, method_name], "; ".join(test.failures))


## Counts and prints a failure.
func _fail(where: String, reason: String) -> void:
	_failed += 1
	print("FAIL %s: %s" % [where, reason])
