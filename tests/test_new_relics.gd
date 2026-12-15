extends RefCounted
## The seven relics of 2026-12-14: Food Chain, Gold Gambler Chip, New Shoes,
## Sacrificial Altar, Stun Grenade, Book of Insults, Recycle Bin.


## No jelly on either side, so no flood slows or puts anything out mid-test.
func _dry(t) -> void:
	t.arena.ability = ["shiesty", "flame"]
	t.arena.apply_terrain()


func _ready_unit(u: Node) -> Node:
	u.deploy_timer = 0.0
	u.dropping = false
	return u


func test_food_chain_humans_bite_animals_and_undead_bite_humans(t) -> void:
	await t.restart({"relics0": ["food_chain"]})
	_dry(t)
	var human: Node = _ready_unit(t.spawn("militia", 0, 8, 20))
	var undead: Node = _ready_unit(t.spawn("zombie", 0, 10, 20))
	var beast: Node = _ready_unit(t.spawn("hedgehog", 1, 8, 8))
	var elf: Node = _ready_unit(t.spawn("elf", 1, 6, 8))
	var their_human: Node = _ready_unit(t.spawn("hero", 1, 12, 8))
	t.near("Human on Beast: x1.25", t.arena.tribe_mult(human, beast), 1.25)
	t.near("Human on Elf: no bonus", t.arena.tribe_mult(human, elf), 1.0)
	t.near("Undead on Human: x1.25", t.arena.tribe_mult(undead, their_human), 1.25)
	t.near("Undead on Beast: no bonus", t.arena.tribe_mult(undead, beast), 1.0)
	t.near("their Human on my Undead: not their relic", t.arena.tribe_mult(their_human, undead), 1.0)
	var hp0: float = float(elf.hp)
	var hp1: float = float(their_human.hp)
	elf.take_damage(10.0, elf.position, human)
	their_human.take_damage(10.0, their_human.position, undead)
	t.near("an Elf takes the plain 10", hp0 - float(elf.hp), 10.0)
	t.near("a Human takes 12.5 from an Undead", hp1 - float(their_human.hp), 12.5)


func test_new_shoes_charge_and_haste_the_next_troop(t) -> void:
	await t.restart({"relics0": ["new_shoes"]})
	_dry(t)
	await t.seconds(3.0)
	t.near("charging: about 3 s in", t.arena.relic_charge_frac(0, "new_shoes"), 0.3, 0.02)
	t.arena.relic_charge[0]["new_shoes"] = 10.0
	t.set_hand(0, ["militia", "hero", "slate"])
	t.play(0, 0, 8, 22)
	var ms: Array = t.units_of("militia", 0)
	t.check("militia down", not ms.is_empty())
	var all_hasted := true
	for m in ms:
		all_hasted = all_hasted and int(m.status) == int(DDUnit.Status.HASTE)
	t.check("every body of the card is Hasted", all_hasted)
	if not ms.is_empty():
		t.near("30% faster", ms[0]._speed_mult(), 1.3)
	t.near("the shoes are spent", t.arena.relic_charge_frac(0, "new_shoes"), 0.0, 0.01)
	await t.seconds(4.6)
	var left := 0
	for m in t.units_of("militia", 0):
		if int(m.status) == int(DDUnit.Status.HASTE):
			left += 1
	t.equal("gone after 4 s", left, 0)
	# not charged: the next troop gets nothing
	t.set_hand(0, ["hero", "slate", "militia"])
	t.play(0, 0, 8, 24)
	var heroes: Array = t.units_of("hero", 0)
	t.check("an uncharged play is not Hasted", not heroes.is_empty() and int(heroes[0].status) != int(DDUnit.Status.HASTE))


func test_a_slow_replaces_haste(t) -> void:
	_dry(t)
	var m: Node = _ready_unit(t.spawn("militia", 0, 8, 22))
	m.haste(0.3, 4.0)
	m.slow(0.5, 2.0)
	t.check("one status: now slowed", int(m.status) == int(DDUnit.Status.SLOW))
	t.near("and no haste left", float(m.haste_amount), 0.0)


func test_sacrificial_altar_heals_the_tower_beside_a_death(t) -> void:
	await t.restart({"relics0": ["altar"]})
	_dry(t)
	var tw: Node = null
	for x in t.arena.towers:
		if is_instance_valid(x) and int(x.team) == 0 and not bool(x.crown):
			tw = x
			break
	tw.hp = 100.0
	# an enemy troop right against the tower, and one far from any tower
	var near: Node = _ready_unit(t.spawn("hedgehog", 1, 0, 0))
	near.position = tw.position + Vector2(float(tw.get_radius_t() + near.get_radius_t() + 0.5) * t.arena.TILE, 0.0)
	var far: Node = _ready_unit(t.spawn("hedgehog", 1, 8, 20))
	far.take_damage(9999.0, far.position)
	t.near("a death far away heals nothing", float(tw.hp), 100.0)
	var mx: float = float(near.max_hp)
	near.take_damage(9999.0, near.position)
	t.near("a death within a tile heals 10% of its max HP", float(tw.hp), 100.0 + mx * 0.1)


func test_stun_grenade_blasts_a_3_tile_circle(t) -> void:
	await t.restart({"relics0": ["stun_grenade"]})
	_dry(t)
	t.arena.relic_charge[0]["stun_grenade"] = 10.0
	t.set_hand(0, ["militia", "hero", "slate"])
	t.play(0, 0, 8, 22)
	var ms: Array = t.units_of("militia", 0)
	var carrier: Node = null
	var carriers := 0
	for m in ms:
		if float(m.grenade_stun) > 0.0:
			carriers += 1
			carrier = m
	t.equal("one body carries the grenade", carriers, 1)
	t.check("not a status", int(carrier.status) == int(DDUnit.Status.NONE))
	t.near("1.5 tiles out (3 across)", float(carrier.grenade_radius), 1.5)
	carrier.held = true
	_ready_unit(carrier)
	var at: Vector2 = carrier.position
	var tile: float = float(t.arena.TILE)
	var close: Node = _ready_unit(t.spawn("hero", 1, 0, 0))
	close.position = at + Vector2(1.2 * tile, 0.0)
	var edge: Node = _ready_unit(t.spawn("hero", 1, 0, 0))
	edge.position = at + Vector2(0.0, -1.5 * tile)
	var far: Node = _ready_unit(t.spawn("hero", 1, 0, 0))
	far.position = at + Vector2(-3.0 * tile, 0.0)
	var friend: Node = _ready_unit(t.spawn("militia", 0, 0, 0))
	friend.position = at + Vector2(0.0, 1.0 * tile)
	for u in [close, edge, far, friend]:
		u.held = true
	# killed by a spell-like hit, no attacker: it goes off anyway, like the snowman
	carrier.take_damage(9999.0, carrier.position)
	t.check("the carrier died", bool(carrier.dead))
	t.near("an enemy 1.2 tiles off is stunned 3 s", float(close.stunned), 3.0)
	t.near("one at 1.5 tiles too", float(edge.stunned), 3.0)
	t.near("one 3 tiles off is not", float(far.stunned), 0.0)
	t.near("a friend is not", float(friend.stunned), 0.0)
	# a plain militia's death sets nothing off
	var other: Node = _ready_unit(t.spawn("hero", 1, 10, 18))
	var plain: Node = _ready_unit(t.spawn("militia", 0, 10, 18))
	plain.take_damage(9999.0, other.position, other)
	t.near("no grenade, no stun", float(other.stunned), 0.0)


func test_book_of_insults_pulls_enemies_to_the_costliest_unit(t) -> void:
	await t.restart({"relics0": ["insults"]})
	_dry(t)
	var foe: Node = _ready_unit(t.spawn("hero", 1, 8, 12))
	var cheap: Node = _ready_unit(t.spawn("militia", 0, 8, 13))
	var dear: Node = _ready_unit(t.spawn("phalanx", 0, 2, 22))
	t.check("the book makes it go for the costliest", foe._acquire() == dear)
	# the side without the book plays normally
	var mine: Node = _ready_unit(t.spawn("hero", 0, 9, 13))
	t.check("my troops are not insulted", t.arena.insult_target(mine) == null)
	# one of the holder's towers in reach: the tower comes first
	var tw: Node = null
	for x in t.arena.towers:
		if is_instance_valid(x) and int(x.team) == 0 and not bool(x.crown):
			tw = x
			break
	foe.position = tw.position + Vector2(float(tw.get_radius_t() + foe.get_radius_t() + 0.1) * t.arena.TILE, 0.0)
	t.check("a tower in reach: no insult", t.arena.insult_target(foe) == null)
	t.check("cheap one is still about", is_instance_valid(cheap))


func test_recycle_bin_pays_for_a_thrown_away_card(t) -> void:
	await t.restart({"relics0": ["recycle_bin"]})
	_dry(t)
	var cap: int = t.arena.hand_cap(0)
	var hand: Array = []
	for i in cap:
		hand.append("militia")
	t.set_hand(0, hand)
	t.arena.gold[0] = 0.0
	t.arena.relic_charge[0]["recycle_bin"] = 6.0
	t.arena.draw_card(0)
	t.near("charged: a discard pays 1 gold", float(t.arena.gold[0]), 1.0, 0.05)
	t.near("and empties it", t.arena.relic_charge_frac(0, "recycle_bin"), 0.0, 0.01)
	t.arena.gold[0] = 0.0
	t.arena.draw_card(0)
	t.near("uncharged: nothing", float(t.arena.gold[0]), 0.0, 0.05)


func test_gambler_chip_is_both_or_nothing(t) -> void:
	var run: Node = t.get_node("/root/Run")
	var seen := {}
	for sd in 60:
		run.start(5000 + sd)
		run.skip_picks()
		if String(run.encounter().get("type", "")) != "battle":
			continue
		run.relics.append("gambler_chip")
		run.report(0, 300.0, [])
		if not run.can_gamble():
			continue
		var relics_before: int = run.relics.size()
		var deck_before: int = run.deck.size()
		var won: bool = run.gamble_reward()
		t.check("no second flip", not run.can_gamble())
		if won:
			var rid := String(run.enemy_relic_choices()[0])
			t.check("won: a relic of theirs", run.take_enemy_relic(rid))
			t.check("won: and still a reward to come", run.reward_pending())
			var more: Array = run.enemy_relic_choices()
			t.check("won: only one relic", more.is_empty() or not run.take_enemy_relic(String(more[0])))
			t.check("won: then the raid", run.steal_card(String(run.enemy_deck_choices()[0])))
			var choice := String(run.reward_choices()[0])
			run.take_reward(choice)
			t.equal("won: relic + stolen card + card reward", [run.relics.size() - relics_before, run.deck.size() - deck_before], [1, 2])
		else:
			t.check("lost: the reward is over", not run.reward_pending())
			t.equal("lost: nothing gained", [run.relics.size() - relics_before, run.deck.size() - deck_before], [0, 0])
		seen[won] = true
		if seen.size() == 2:
			break
	run.stop()
	t.equal("both outcomes came up", seen.size(), 2)


func test_debug_relic_shelf_takes_and_gives_back(t) -> void:
	t.arena.set_view_mode(1)
	t.arena.toggle_relic_shelf()
	t.check("R's shelf is up", t.arena.relic_shelf.visible)
	t.equal("it lists every relic", t.arena.relic_shelf.relics.size(), t.arena.RELIC_DB.RELICS.size())
	var p0: float = float(t.arena.puissance[0])
	t.arena.debug_toggle_relic("whetstone")
	t.check("taken", (t.arena.relics[0] as Array).has("whetstone"))
	t.near("its start bonus lands at once", float(t.arena.puissance[0]), p0 + 1.0)
	t.check("drawn as held", t.arena.relic_shelf.held_relics.has("whetstone"))
	t.arena.debug_toggle_relic("whetstone")
	t.check("given back", not (t.arena.relics[0] as Array).has("whetstone"))
	t.arena.toggle_debug_shelf()
	t.check("the card shelf replaces it", not t.arena.relic_shelf.visible)


func test_debug_relic_shelf_keeps_it_for_the_run(t) -> void:
	var run: Node = t.get_node("/root/Run")
	run.start(4242)
	run.relics.erase("satchel")
	t.arena.debug_toggle_relic("satchel")
	t.check("in the run's relics", (run.relics as Array).has("satchel"))
	t.check("and this fight's", (t.arena.relics[0] as Array).has("satchel"))
	t.arena.debug_toggle_relic("satchel")
	t.check("given back from the run too", not (run.relics as Array).has("satchel"))
	run.stop()
