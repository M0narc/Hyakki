class_name Enemies
extends RefCounted
## Every enemy in the game. "from" is the second of the night when it starts
## to appear; "weight" is how often, compared to the others. The boss has no
## weight because it never comes with the waves.

const TOUCH_COOLDOWN := 0.8

## The blow of the boss: seconds from one mark to the next, seconds of
## warning, and the size and damage of the circle.
const SLAM_COOLDOWN := 5.0
const SLAM_WARNING := 1.0
const SLAM_RADIUS := 56.0
const SLAM_DAMAGE := 30.0

const DATA: Dictionary[StringName, Dictionary] = {
	&"chochin": {hp = 10.0, speed = 35.0, damage = 5.0, xp = 1, radius = 6.0, from = 0.0, weight = 10.0},
	&"kappa": {hp = 25.0, speed = 45.0, damage = 8.0, xp = 2, radius = 6.0, from = 120.0, weight = 6.0},
	&"hitodama": {hp = 14.0, speed = 65.0, damage = 6.0, xp = 2, radius = 6.0, from = 240.0, weight = 5.0},
	&"oni": {hp = 160.0, speed = 30.0, damage = 18.0, xp = 15, radius = 14.0, from = 300.0, weight = 0.4},
	&"shuten": {hp = 3000.0, speed = 38.0, damage = 25.0, xp = 0, radius = 20.0, from = 600.0, weight = 0.0},
}


## Creates an enemy of that kind at full health.
static func make(kind: StringName, position: Vector2) -> Unit:
	var data := DATA[kind]
	var enemy := Unit.new()
	enemy.kind = kind
	enemy.position = position
	enemy.radius = data.radius
	enemy.max_hp = data.hp
	enemy.hp = data.hp
	enemy.speed = data.speed
	enemy.damage = data.damage
	enemy.cooldown = TOUCH_COOLDOWN
	enemy.xp = data.xp
	return enemy
