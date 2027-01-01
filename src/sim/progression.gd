class_name Progression
extends RefCounted
## Experience, levels and the upgrades taken so far.

const FIRST_LEVEL_XP := 5
const XP_GROWTH := 8
## Each rank in a path makes the rest of it likelier, up to a limit, so a
## build can specialize without being locked in.
const PATH_WEIGHT := 0.5
const PATH_WEIGHT_RANKS := 3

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


## Combined ranks of every upgrade in a path.
func path_ranks(path: StringName, catalog: Dictionary = Upgrades.DATA) -> int:
	var total := 0
	for id: StringName in ranks:
		if catalog.has(id) and catalog[id].path == path:
			total += ranks[id]
	return total


## Spends the experience for one level. Returns false if there is not enough.
func try_level_up() -> bool:
	var needed := xp_needed(level)
	if xp < needed:
		return false
	xp -= needed
	level += 1
	return true


## Draws distinct upgrades, fewer if the catalog runs out. The very first
## offer brings one of each path, so the player gets to know all of them.
func offer(rng: RandomNumberGenerator, catalog: Dictionary) -> Array[StringName]:
	var pool: Array[StringName] = []
	for id: StringName in catalog:
		if _is_available(id, catalog):
			pool.append(id)
	var drawn: Array[StringName] = []
	while drawn.size() < Upgrades.OFFER_SIZE and not pool.is_empty():
		var candidates := pool
		if ranks.is_empty():
			candidates = _from_new_paths(pool, drawn, catalog)
		var id := _draw(rng, candidates, catalog)
		drawn.append(id)
		pool.erase(id)
	return drawn


## Upgrades of the paths not drawn yet, or all of them if there are none.
func _from_new_paths(pool: Array[StringName], drawn: Array[StringName],
		catalog: Dictionary) -> Array[StringName]:
	var seen := drawn.map(func(id: StringName) -> StringName: return catalog[id].path)
	var new := pool.filter(func(id: StringName) -> bool: return not seen.has(catalog[id].path))
	return pool if new.is_empty() else new


## Picks one upgrade, more often from the paths the player already follows.
func _draw(rng: RandomNumberGenerator, candidates: Array[StringName], catalog: Dictionary) -> StringName:
	var weights := PackedFloat32Array()
	for id in candidates:
		var focus := mini(path_ranks(catalog[id].path, catalog), PATH_WEIGHT_RANKS)
		weights.append(1.0 + PATH_WEIGHT * focus)
	return candidates[rng.rand_weighted(weights)]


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
