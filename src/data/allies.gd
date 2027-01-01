class_name Allies
extends RefCounted
## The soldiers that can be recruited and how the army behaves.

const SPEED := 95.0
const RADIUS := 6.0
## Seconds until a fallen soldier comes back.
const RETURN_TIME := 7.0
## Distance to the hero while there is nobody to fight.
const POST_DISTANCE := 28.0
## How far from the hero an enemy can be and still be attacked, by order.
const ESCORT_RANGE := 70.0
const CHARGE_RANGE := 200.0
## Enemies this close to a soldier may leave the hero for them.
const NOTICE_DISTANCE := 40.0

const DATA: Dictionary[StringName, Dictionary] = {
	&"yari": {hp = 60.0, damage = 12.0, cooldown = 0.9, reach = 22.0},
	&"yumi": {hp = 35.0, damage = 11.0, cooldown = 1.4, reach = 110.0},
	&"samurai": {hp = 130.0, damage = 26.0, cooldown = 1.0, reach = 24.0},
}


## Creates a soldier. Each rank of the banner adds to health and damage, and
## each one of the drum shortens the wait between attacks.
static func make(kind: StringName, position: Vector2, banner := 0, drum := 0) -> Unit:
	var data := DATA[kind]
	var bonus: float = 1.0 + Upgrades.DATA[&"sashimono"].amount * banner
	var soldier := Unit.new()
	soldier.kind = kind
	soldier.position = position
	soldier.radius = RADIUS
	soldier.speed = SPEED
	soldier.max_hp = data.hp * bonus
	soldier.hp = soldier.max_hp
	soldier.damage = data.damage * bonus
	soldier.cooldown = data.cooldown * (1.0 - Upgrades.DATA[&"taiko"].amount * drum)
	soldier.reach = data.reach
	return soldier
