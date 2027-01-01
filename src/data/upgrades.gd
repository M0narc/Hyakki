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
	&"ofuda": {name = "Ofuda", path = &"onmyodo", max = 5, amount = 1.0,
			requires = {}, text = "+1 talisman that seeks enemies"},
	&"kitsunebi": {name = "Kitsunebi", path = &"onmyodo", max = 5, amount = 1.0,
			requires = {}, text = "+1 fox fire circling you"},
	&"raijin": {name = "Raijin's Wrath", path = &"onmyodo", max = 5, amount = 1.0,
			requires = {}, text = "+1 lightning bolt from the sky"},
	&"seal": {name = "Onmyōji's Seal", path = &"onmyodo", max = 5, amount = 0.15,
			requires = {}, needs_any = [&"ofuda", &"kitsunebi", &"raijin"],
			text = "+15% damage for all powers"},
	&"yari": {name = "Yari Ashigaru", path = &"army", max = 5, amount = 1.0,
			requires = {}, text = "+1 spearman"},
	&"yumi": {name = "Yumi Archer", path = &"army", max = 5, amount = 1.0,
			requires = {}, text = "+1 archer"},
	&"samurai": {name = "Samurai Retainer", path = &"army", max = 3, amount = 1.0,
			requires = {&"yari": 3}, text = "+1 elite swordsman"},
	&"sashimono": {name = "War Banner", path = &"army", max = 5, amount = 0.15,
			requires = {}, needs_any = [&"yari", &"yumi"],
			text = "+15% health and damage for soldiers"},
}
