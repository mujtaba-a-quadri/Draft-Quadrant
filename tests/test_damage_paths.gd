extends RefCounted
## Damage paths the bot sim never exercises: it runs with Puissance and Armor at
## 0 (so scale_hit changes nothing) and never starts an elite. These pin down
## which hits are scaled (direct) and which are not (damage over time), on a
## poisoned troop and on a kraken tentacle (a duck-typed "tower" with its own
## take_damage). README "Per-fight scaling", NOTES.md §10 and §13.


func test_poison_tick_ignores_puissance(t) -> void:
	var u: Node = t.spawn("slate", 1, 4, 8)
	await t.seconds(1.0)  # past the deploy drop
	u.speed = 0.0  # stay out of every tower's reach while the poison runs
	t.arena.puissance = [5.0, 0.0]
	var hp0: float = float(u.hp)
	u.add_poison(5.0)
	# one tick after POISON_PERIOD (5 s): 5 poison * POISON_MULT 2 = 10
	await t.seconds(5.2)
	t.near("one poison tick deals 10, not 10 + 5", hp0 - float(u.hp), 10.0)


func test_kraken_arm_scales_direct_hits_but_not_burn(t) -> void:
	t.arena.start_kraken_encounter()
	await t.ticks(2)
	var arms: Array = t.arena.kraken.arms
	t.check("the kraken put its tentacles down", arms.size() > 0)
	if arms.is_empty():
		return
	var arm: Node = arms[0]
	t.arena.puissance = [3.0, 0.0]
	var hp0: float = float(arm.hp)
	arm.take_damage(10.0, arm.position)
	t.near("a direct 10 dmg hit on a tentacle gets +3", hp0 - float(arm.hp), 13.0)
	var hp1: float = float(arm.hp)
	arm.apply_burn(50.0)
	# first tick after 1 s: floor(50 * kraken_arm BURN_RATE 0.2) = 10
	await t.seconds(1.05)
	t.near("a tentacle's burn tick deals 10, not 10 + 3", hp1 - float(arm.hp), 10.0)
