class_name Hero
extends RefCounted
## The samurai's starting numbers.

const KATANA_ARC := deg_to_rad(120.0)
const PICKUP_RADIUS := 40.0


## Creates the samurai with no upgrades.
static func make() -> Unit:
	var hero := Unit.new()
	hero.kind = &"hero"
	hero.radius = 6.0
	hero.max_hp = 100.0
	hero.hp = 100.0
	hero.speed = 80.0
	hero.damage = 10.0
	hero.cooldown = 1.0
	hero.reach = 36.0
	return hero
