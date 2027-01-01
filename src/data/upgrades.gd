class_name Upgrades
extends RefCounted
## Everything a level-up can offer. "amount" is the effect of one rank; "name"
## and "text" are shown to the player through tr(). "requires" lists the ranks
## needed first, all of them; "needs_any", upgrades of which one is enough.

const OFFER_SIZE := 3
## Given instead of a choice when there is nothing left to offer.
const CONSOLATION_HEAL := 20.0

const DATA: Dictionary[StringName, Dictionary] = {
	&"edge": {name = "Tamahagane Edge", path = &"bushi", max = 5, amount = 0.2,
			requires = {}, text = "+20% katana damage"},
	&"iai": {name = "Iaijutsu", path = &"bushi", max = 5, amount = 0.1,
			requires = {}, text = "Katana strikes 10% sooner"},
	&"hara": {name = "Hara", path = &"bushi", max = 5, amount = 20.0,
			requires = {}, text = "+20 max health, heals 20"},
	&"step": {name = "Light Step", path = &"bushi", max = 3, amount = 0.08,
			requires = {}, text = "+8% movement speed"},
	&"odachi": {name = "Ōdachi", path = &"bushi", max = 5, amount = 0.12,
			requires = {}, text = "+12% katana reach"},
	&"zanshin": {name = "Zanshin", path = &"bushi", max = 5, amount = 0.1,
			requires = {}, text = "+1 health for every 10 kills"},
	&"ofuda": {name = "Ofuda", path = &"onmyodo", max = 5, amount = 1.0,
			requires = {}, text = "+1 talisman that seeks enemies"},
	&"kitsunebi": {name = "Kitsunebi", path = &"onmyodo", max = 5, amount = 1.0,
			requires = {}, text = "+1 fox fire circling you"},
	&"raijin": {name = "Raijin's Wrath", path = &"onmyodo", max = 5, amount = 1.0,
			requires = {}, text = "+1 lightning bolt from the sky"},
	&"seal": {name = "Onmyōji's Seal", path = &"onmyodo", max = 5, amount = 0.15,
			requires = {}, needs_any = [&"ofuda", &"kitsunebi", &"raijin"],
			text = "+15% damage for all powers"},
	&"kujiin": {name = "Kuji-in", path = &"onmyodo", max = 5, amount = 0.08,
			requires = {}, text = "Powers repeat 8% sooner"},
	&"kekkai": {name = "Kekkai", path = &"onmyodo", max = 5, amount = 3.0,
			requires = {}, text = "A barrier stops one hit. Ranks bring it back sooner"},
	&"yari": {name = "Yari Ashigaru", path = &"army", max = 5, amount = 1.0,
			requires = {}, text = "+1 spearman"},
	&"yumi": {name = "Yumi Archer", path = &"army", max = 5, amount = 1.0,
			requires = {}, text = "+1 archer"},
	&"samurai": {name = "Samurai Retainer", path = &"army", max = 3, amount = 1.0,
			requires = {&"yari": 3}, text = "+1 elite swordsman"},
	&"sashimono": {name = "War Banner", path = &"army", max = 5, amount = 0.15,
			requires = {}, needs_any = [&"yari", &"yumi"],
			text = "+15% health and damage for soldiers"},
	&"taiko": {name = "War Drum", path = &"army", max = 5, amount = 0.1,
			requires = {}, needs_any = [&"yari", &"yumi"],
			text = "Soldiers attack 10% sooner"},
	&"jinkai": {name = "Jinkai", path = &"army", max = 5, amount = 0.8,
			requires = {}, needs_any = [&"yari", &"yumi"],
			text = "The fallen return 0.8 s sooner"},
}


## The upgrades of a single path.
static func of_path(path: StringName) -> Dictionary[StringName, Dictionary]:
	var found: Dictionary[StringName, Dictionary] = {}
	for id in DATA:
		if DATA[id].path == path:
			found[id] = DATA[id]
	return found
