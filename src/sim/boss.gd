class_name Boss
extends RefCounted
## Shuten-doji, who ends the night. Besides chasing like any other enemy, it
## marks the ground under the hero and strikes there a moment later.

var unit: Unit
## The mark on the ground: {position, left}, with the seconds until the blow.
## Empty while there is none.
var slam: Dictionary = {}

var _wait := Enemies.SLAM_COOLDOWN


## Creates the boss at full health.
func _init(position: Vector2) -> void:
	unit = Enemies.make(&"shuten", position)


## Marks the ground when it is time and strikes when the warning ends.
func tick(battle: Battle, delta: float) -> void:
	if not unit.is_alive():
		slam = {}
		return
	_wait -= delta
	if is_slamming():
		slam.left -= delta
		if slam.left <= Battle.READY:
			_strike(battle)
	elif _wait <= Battle.READY:
		_wait += Enemies.SLAM_COOLDOWN
		slam = {position = battle.hero.position, left = Enemies.SLAM_WARNING}


## Tells whether it is preparing a blow, which it does standing still.
func is_slamming() -> bool:
	return not slam.is_empty()


## Hurts the hero and the soldiers inside the mark, and removes it.
func _strike(battle: Battle) -> void:
	var center: Vector2 = slam.position
	slam = {}
	battle.events.append({type = &"slam", position = center})
	if _reaches(center, battle.hero) and not battle.powers.block_hit(battle):
		battle.hurt_ally(battle.hero, Enemies.SLAM_DAMAGE)
	for soldier in battle.army.units:
		if _reaches(center, soldier) and soldier.is_alive():
			battle.hurt_ally(soldier, Enemies.SLAM_DAMAGE)


## Tells whether someone stands inside the mark.
func _reaches(center: Vector2, who: Unit) -> bool:
	return center.distance_to(who.position) <= Enemies.SLAM_RADIUS
