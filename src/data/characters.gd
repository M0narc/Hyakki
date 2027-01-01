class_name Characters
extends RefCounted
## The warriors that can face the night. "path" is the only group of upgrades
## they are offered, and "ranks" the ones they already have at the start.
## "name" and "text" are shown to the player through tr().

const KATANA_ARC := deg_to_rad(120.0)
const KATANA_REACH := 36.0
const PICKUP_RADIUS := 40.0

const DATA: Dictionary[StringName, Dictionary] = {
	&"bushi": {name = "Bushi", path = &"bushi", hp = 100.0, speed = 80.0, damage = 10.0,
			ranks = {}, text = "Lives and dies by the sword"},
	&"onmyoji": {name = "Onmyōji", path = &"onmyodo", hp = 70.0, speed = 85.0, damage = 0.0,
			ranks = {&"ofuda": 1}, text = "Commands talismans, fire and thunder"},
	&"taisho": {name = "Taishō", path = &"army", hp = 90.0, speed = 80.0, damage = 8.0,
			ranks = {&"yari": 2}, text = "Wins battles with other people's swords"},
}


## Creates the hero with no upgrades. Without damage there is no katana.
static func make(id: StringName) -> Unit:
	var data := DATA[id]
	var hero := Unit.new()
	hero.kind = id
	hero.radius = 6.0
	hero.max_hp = data.hp
	hero.hp = data.hp
	hero.speed = data.speed
	hero.damage = data.damage
	hero.cooldown = 1.0
	hero.reach = KATANA_REACH
	return hero
