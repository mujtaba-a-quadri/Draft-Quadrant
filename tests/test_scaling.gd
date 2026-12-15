extends RefCounted
## Sample tests for the harness: Puissance / Armor, Dominion cards and a
## start-of-fight relic, all existing behaviour (README "Per-fight scaling",
## NOTES.md §13-14). Each `test_*` method gets a fresh arena in `t`.


func test_scale_hit_adds_puissance_and_subtracts_armor(t) -> void:
	t.arena.puissance = [2.0, 0.0]
	t.arena.armor = [0.0, 1.0]
	t.near("10 dmg on team 1 with attacker P2 vs A1", t.arena.scale_hit(10.0, 1), 11.0)
	t.near("same hit on team 0 is untouched (team 1 has no Puissance)", t.arena.scale_hit(10.0, 0), 10.0)
	t.arena.armor = [0.0, 50.0]
	t.near("a scaled hit never drops below 1", t.arena.scale_hit(10.0, 1), 1.0)


func test_burn_ticks_ignore_puissance(t) -> void:
	# no jelly on either side: its flood would put the burn out (terrain.gd)
	t.arena.ability = ["shiesty", "flame"]
	t.arena.apply_terrain()
	var u: Node = t.spawn("slate", 1, 4, 8)
	await t.seconds(1.0)  # past the deploy drop
	t.arena.puissance = [5.0, 0.0]
	var hp0: float = float(u.hp)
	u.apply_burn(10.0)
	await t.seconds(1.05)
	# first tick: floor(10 * BURN_RATE 0.4) = 4, through arena.tick_damage
	t.near("first burn tick deals 4, not 4 + 5", hp0 - float(u.hp), 4.0)
	var hp1: float = float(u.hp)
	u.take_damage(4.0, u.position)
	t.near("a direct 4 dmg hit does get +5", hp1 - float(u.hp), 9.0)


func test_dominion_card_raises_puissance_and_is_spent(t) -> void:
	t.set_hand(0, ["dominion_puissance", "hero", "slate"])
	var id: int = int(t.arena.hand_ids[0][0])
	t.play(0, 0, 8, 22)
	t.near("Puissance after one Dominion of Puissance", float(t.arena.puissance[0]), 1.0)
	# by id, not by name: the dealt deck holds its own copy in the queue
	t.check("spent: the played copy is not in the hand", not (t.arena.hand_ids[0] as Array).has(id))
	t.check("spent: the played copy is not cycled into the queue", not (t.arena.queue_ids[0] as Array).has(id))


func test_whetstone_gives_one_puissance_at_start(t) -> void:
	await t.restart({"relics0": ["whetstone"]})
	t.near("team 0 starts with 1 Puissance", float(t.arena.puissance[0]), 1.0)
	t.near("team 1 is unaffected", float(t.arena.puissance[1]), 0.0)
