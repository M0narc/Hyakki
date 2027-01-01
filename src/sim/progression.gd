class_name Progression
extends RefCounted
## Experience, levels and the upgrades taken so far.

const FIRST_LEVEL_XP := 5
const XP_GROWTH := 8

var level := 1
var xp := 0
## Upgrade id to rank. Upgrades never taken are missing.
var ranks: Dictionary[StringName, int] = {}


## Experience to go from [param from_level] to the next one.
static func xp_needed(from_level: int) -> int:
	return FIRST_LEVEL_XP + XP_GROWTH * (from_level - 1)


## Rank of an upgrade, 0 if it was never taken.
func rank(id: StringName) -> int:
	return ranks.get(id, 0)


## Spends the experience for one level. Returns false if there is not enough.
func try_level_up() -> bool:
	var needed := xp_needed(level)
	if xp < needed:
		return false
	xp -= needed
	level += 1
	return true


## Draws distinct upgrades from a catalog, all as likely. Fewer if it runs out.
func offer(rng: RandomNumberGenerator, catalog: Dictionary) -> Array[StringName]:
	var pool: Array[StringName] = []
	for id: StringName in catalog:
		if _is_available(id, catalog):
			pool.append(id)
	var drawn: Array[StringName] = []
	while drawn.size() < Upgrades.OFFER_SIZE and not pool.is_empty():
		drawn.append(pool.pop_at(rng.randi_range(0, pool.size() - 1)))
	return drawn


## Tells whether an upgrade is below its maximum and has its requirements.
func _is_available(id: StringName, catalog: Dictionary) -> bool:
	if rank(id) >= catalog[id].max:
		return false
	var requires: Dictionary = catalog[id].requires
	for other: StringName in requires:
		if rank(other) < requires[other]:
			return false
	var needs_any: Array = catalog[id].get("needs_any", [])
	return needs_any.is_empty() or needs_any.any(func(other: StringName) -> bool: return rank(other) > 0)
