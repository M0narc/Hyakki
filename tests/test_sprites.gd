extends TestCase

const ASSETS := "res://assets"
const MEDIA: Array[String] = ["png", "wav", "ogg", "ttf"]


## Every unit has a picture in every direction and moment.
func test_every_unit_has_a_frame() -> void:
	var kinds: Array[StringName] = []
	kinds.append_array(Characters.DATA.keys())
	kinds.append_array(Enemies.DATA.keys())
	kinds.append_array(Allies.DATA.keys())
	kinds.append_array([&"shuten_charge", &"shuten_attack"])
	for kind in kinds:
		for facing: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
			for time: float in [0.0, 0.4, 100.0]:
				var frame := Sprites.frame(kind, facing, time)
				ok(frame.texture != null, "%s has no texture" % kind)
				var bounds := Rect2(Vector2.ZERO, frame.texture.get_size())
				ok(bounds.encloses(frame.region), "%s frame outside its sheet" % kind)


## Looking left and looking right are different pictures.
func test_facing_changes_the_frame() -> void:
	var left := Sprites.frame(&"kappa", Vector2.LEFT, 0.0)
	var right := Sprites.frame(&"kappa", Vector2.RIGHT, 0.0)
	ok(left.region != right.region)


## The picture changes as a unit walks.
func test_walk_is_animated() -> void:
	var first := Sprites.frame(&"kappa", Vector2.DOWN, 0.0)
	var later := Sprites.frame(&"kappa", Vector2.DOWN, 1.0 / Sprites.FPS)
	ok(first.region != later.region)


## The margin of each sheet matches its image, so nobody floats.
func test_margin_reaches_the_feet() -> void:
	for kind: StringName in Sprites.SHEETS:
		# Its blade sweeps below the feet. It stands like the charge.
		if kind == &"shuten_attack":
			eq(Sprites.SHEETS[kind].margin, Sprites.SHEETS[&"shuten_charge"].margin, "attack margin")
			continue
		var frame := Sprites.frame(kind, Vector2.DOWN, 0.0)
		var image: Image = frame.texture.get_image()
		if image.is_compressed():
			image.decompress()
		var drawn := image.get_region(Rect2i(frame.region)).get_used_rect()
		eq(frame.margin, int(frame.region.size.y) - drawn.end.y, "%s margin" % kind)


## Every image, sound and font is listed in CREDITS.md.
func test_every_asset_is_credited() -> void:
	var credits := FileAccess.get_file_as_string(ASSETS + "/CREDITS.md")
	var files := _media_in(ASSETS)
	ok(not files.is_empty(), "no assets found")
	for file in files:
		var listed := "`%s`" % file.trim_prefix(ASSETS + "/")
		ok(credits.contains(listed), "%s is not in CREDITS.md" % file)


## Every image, sound and font in a folder and the ones inside it.
func _media_in(folder: String) -> Array[String]:
	var found: Array[String] = []
	for file in DirAccess.get_files_at(folder):
		if MEDIA.has(file.get_extension()):
			found.append(folder + "/" + file)
	for child in DirAccess.get_directories_at(folder):
		found.append_array(_media_in(folder + "/" + child))
	return found
