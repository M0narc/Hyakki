class_name Unit
extends RefCounted
## Anyone who can fight: the hero, a soldier, an enemy or the boss.

var kind: StringName
var position := Vector2.ZERO
var radius := 6.0
var hp := 1.0
var max_hp := 1.0
## In pixels per second.
var speed := 0.0
var damage := 0.0
## Seconds between attacks.
var cooldown := 1.0
## Seconds until the next attack is ready.
var cd_left := 0.0
## Attack distance. Enemies leave it at 0 because they attack by touch.
var reach := 0.0
## Experience left behind on death.
var xp := 0


## Tells whether there is any health left.
func is_alive() -> bool:
	return hp > 0.0


## Returns true only for the blow that kills.
func hurt(amount: float) -> bool:
	if not is_alive():
		return false
	hp -= amount
	return not is_alive()
