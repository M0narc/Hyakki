class_name Sprites
extends RefCounted
## Finds the picture of a unit. Sheets with directions have one column each
## for down, up, left and right, and one row per walking frame. The others
## have a single row and are mirrored to look left.
## "margin" is the empty space under the feet, in pixels.

const FPS := 6.0
const ROOT := "res://assets/ninja_adventure/"

const SHEETS: Dictionary[StringName, Dictionary] = {
	&"bushi": {path = "Actor/Character/SamuraiBlue/SpriteSheet.png",
			size = Vector2i(16, 16), frames = 4, directions = true},
	&"onmyoji": {path = "Actor/Character/SorcererOrange/SpriteSheet.png",
			size = Vector2i(16, 16), frames = 4, directions = true},
	&"taisho": {path = "Actor/Character/KnightGold/SpriteSheet.png",
			size = Vector2i(16, 16), frames = 4, directions = true},
	&"yari": {path = "Actor/Character/SamuraiRed/redsamurai.png",
			size = Vector2i(16, 16), frames = 4, directions = true},
	&"yumi": {path = "Actor/Character/Hunter/SpriteSheet.png",
			size = Vector2i(16, 16), frames = 4, directions = true},
	&"samurai": {path = "Actor/Character/Samurai/SpriteSheet.png",
			size = Vector2i(16, 16), frames = 4, directions = true},
	&"chochin": {path = "Actor/Monster/LanternRed/SpriteSheet.png",
			size = Vector2i(16, 16), frames = 4, directions = true},
	&"kappa": {path = "Actor/Monster/KappaGreen/SpriteSheet.png",
			size = Vector2i(16, 16), frames = 4, directions = true},
	&"hitodama": {path = "Actor/Monster/Spirit/SpriteSheet.png",
			size = Vector2i(16, 16), frames = 4, directions = true},
	&"oni": {path = "Actor/Boss/DemonCyclop/Walk.png",
			size = Vector2i(50, 50), frames = 6, directions = false, margin = 7},
	&"shuten": {path = "Actor/Boss/GiantRedSamurai/Walk.png",
			size = Vector2i(96, 48), frames = 6, directions = false, margin = 5},
	&"shuten_charge": {path = "Actor/Boss/GiantRedSamurai/ChargeRight.png",
			size = Vector2i(96, 96), frames = 3, directions = false, margin = 18},
	&"shuten_attack": {path = "Actor/Boss/GiantRedSamurai/AttackRight.png",
			size = Vector2i(96, 96), frames = 4, directions = false, margin = 18},
}

static var _textures: Dictionary[String, Texture2D] = {}


## Returns {texture, region, flipped, margin}.
static func frame(kind: StringName, facing: Vector2, time: float) -> Dictionary:
	var sheet := SHEETS[kind]
	var size: Vector2i = sheet.size
	var step := int(time * FPS) % int(sheet.frames)
	var cell := Vector2i(step, 0)
	if sheet.directions:
		cell = Vector2i(_column(facing), step)
	return {
		texture = texture(sheet.path),
		region = Rect2(cell * size, size),
		flipped = not sheet.directions and facing.x < 0.0,
		margin = sheet.get("margin", 0),
	}


## The moment to ask [method frame] for, to play a sheet once from 0 to 1.
static func time_at(kind: StringName, progress: float) -> float:
	var frames: int = SHEETS[kind].frames
	return minf(floorf(clampf(progress, 0.0, 1.0) * frames), frames - 1.0) / FPS + 0.5 / FPS


## Loads an image from the pack and keeps it for next time.
static func texture(path: String) -> Texture2D:
	if not _textures.has(path):
		_textures[path] = load(ROOT + path)
	return _textures[path]


## Column of the sheet for a direction.
static func _column(facing: Vector2) -> int:
	if absf(facing.x) > absf(facing.y):
		return 2 if facing.x < 0.0 else 3
	return 1 if facing.y < 0.0 else 0
