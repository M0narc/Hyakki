extends TestCase


## Only the blow that kills reports a death.
func test_hurt_reports_only_the_killing_blow() -> void:
	var kappa := Enemies.make(&"kappa", Vector2.ZERO)
	eq(kappa.hurt(10.0), false, "wounded")
	near(kappa.hp, 15.0, "hp left")
	eq(kappa.is_alive(), true, "alive after wound")
	eq(kappa.hurt(15.0), true, "killed")
	eq(kappa.is_alive(), false, "alive after death")
	eq(kappa.hurt(5.0), false, "hit again when dead")


## Every enemy has the numbers in the design document.
func test_enemies_match_the_design() -> void:
	var want := {
		&"chochin": [10.0, 35.0, 5.0, 1, 6.0],
		&"kappa": [25.0, 45.0, 8.0, 2, 6.0],
		&"hitodama": [14.0, 65.0, 6.0, 2, 6.0],
		&"oni": [160.0, 30.0, 18.0, 15, 14.0],
		&"shuten": [3000.0, 38.0, 25.0, 0, 20.0],
	}
	eq(Enemies.DATA.keys(), want.keys(), "kinds")
	for kind: StringName in want:
		var enemy := Enemies.make(kind, Vector2(3, 4))
		eq([enemy.max_hp, enemy.speed, enemy.damage, enemy.xp, enemy.radius], want[kind], kind)
		eq(enemy.hp, enemy.max_hp, "%s starts at full health" % kind)
		eq(enemy.kind, kind)
		eq(enemy.position, Vector2(3, 4))
		near(enemy.cooldown, 0.8, "%s cooldown" % kind)


## Hurting one enemy leaves the others alone.
func test_enemies_do_not_share_health() -> void:
	var first := Enemies.make(&"oni", Vector2.ZERO)
	var second := Enemies.make(&"oni", Vector2.ZERO)
	first.hurt(100.0)
	near(second.hp, 160.0)
