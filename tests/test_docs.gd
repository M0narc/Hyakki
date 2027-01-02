extends TestCase
## Keeps the code explained.

const FOLDERS: Array[String] = ["res://src/data", "res://src/sim", "res://src/save", "res://src/view",
		"res://src/sandbox", "res://tests"]


## Every function, tests included, has a "##" description right above it.
func test_every_function_is_described() -> void:
	for folder in FOLDERS:
		for file in DirAccess.get_files_at(folder):
			if file.get_extension() == "gd":
				_check_file(folder + "/" + file)


## Fails once for each function in the file that has no description.
func _check_file(path: String) -> void:
	var lines := FileAccess.get_file_as_string(path).split("\n")
	for i in lines.size():
		if lines[i].begins_with("func ") or lines[i].begins_with("static func "):
			ok(i > 0 and lines[i - 1].begins_with("##"), "%s:%d has no description" % [path, i + 1])
