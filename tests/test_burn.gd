extends RefCounted
## Burns and rounding: what an upgrade puts on, and the damage that comes of it
## (each tick rounded down; everything else keeps its decimals).


func _clear(t) -> void:
	await t.restart()
	t.arena.terrain.setup(t.arena, ["plain", "plain"])
	for tw in t.arena.towers:
		tw.dmg = 0.0


func _dummy(t, at: Vector2) -> Node:
	var e: Node = t.arena.spawn_troop("troll", 1, at, true)
	e.position = at
	e.deploy_timer = 0.0
	e.dropping = false
	e.speed = 0.0
	e.dmg = 0.0
	e.max_hp = 10000.0
	e.hp = 10000.0
	t.arena.roster_ver += 1
	return e


## `card` played from the hand, upgraded or not: its body, and a dummy `gap` tiles up.
func _duel(t, card: String, up: bool, gap: float = 1.2) -> Array:
	await _clear(t)
	t.set_hand(0, [card])
	if up:
		t.arena.upgraded_ids[0][int(t.arena.hand_ids[0][0])] = true
	t.play(0, 0, 8, 22)
	var u: Node = t.units_of(card, 0)[0]
	u.position = t.tile(8, 22)
	u.deploy_timer = 0.0
	u.dropping = false
	var e: Node = _dummy(t, u.position + (t.tile(8, 21) - t.tile(8, 22)) * gap)
	u.target = e
	u.atk_cd = 0.0
	return [u, e]


func _name(what: String, up: bool) -> String:
	return "%s, %s" % [what, "upgraded" if up else "plain"]


func test_magma_whelp_6_and_8(t) -> void:
	for up in [false, true]:
		var d: Array = await _duel(t, "magma", up, 1.0)
		d[0]._attack()
		d[0].atk_cd = 999.0
		await t.ticks(14)
		t.equal(_name("a feather's burn", up), float(d[1].burn_stack), 8.0 if up else 6.0)


func test_magma_whelp_upgrade_comes_through_the_swap(t) -> void:
	await _clear(t)
	t.set_hand(0, ["obsidian"])
	t.arena.upgraded_ids[0][int(t.arena.hand_ids[0][0])] = true
	t.play(0, 0, 8, 22)
	t.equal("the Magma Whelp is in the hand", String(t.arena.hands[0][0]), "magma")
	t.arena.card_lock.clear()
	t.play(0, 0, 8, 22)
	var m: Node = t.units_of("magma", 0)[0]
	t.equal("with 8 burn", float(m.shoot_payload["burn"]), 8.0)
	t.equal("the card's own data is untouched", float(DDCard.get_card("magma")["payload"]["burn"]), 6.0)


func test_magma_whelp_card(t) -> void:
	t.equal("6 on the card", int(DDCardFace.attacks_of("magma")[0][2]), 6)
	t.equal("8 upgraded", int(DDCardFace.upgraded_attacks("magma")[0][2]), 8)


func test_mantis_shrimp_burn(t) -> void:
	for up in [false, true]:
		var d: Array = await _duel(t, "mantisshrimp", up)
		d[0].punch_charging = true
		d[0]._attack_punch()
		t.equal(_name("burn", up), float(d[1].burn_stack), 12.5 if up else 10.0)


func test_beetle_burn(t) -> void:
	for up in [false, true]:
		var d: Array = await _duel(t, "beetle", up)
		d[0].spray_dir = (d[1].position - d[0].position).normalized()
		d[0]._spray_pulse()
		t.equal(_name("burn a pulse", up), float(d[1].burn_stack), 3.75 if up else 3.0)


func test_hot_chicken_ram_burn(t) -> void:
	for up in [false, true]:
		var d: Array = await _duel(t, "chicken", up, 0.5)
		d[0]._burst()
		t.equal(_name("burn", up), float(d[1].burn_stack), 37.5 if up else 30.0)


func test_dragon_fire(t) -> void:
	for up in [false, true]:
		var d: Array = await _duel(t, "dragon", up, 4.0)
		d[1].position = d[0].dragon_fire_point()
		d[0].fire_tick = 0.0
		d[0]._tick_fire_breath(0.01)
		t.equal(_name("a quarter second of fire", up), 10000.0 - float(d[1].hp), 7.8125 if up else 6.25)


func test_idol_boulder(t) -> void:
	for up in [false, true]:
		var d: Array = await _duel(t, "idol", up)
		d[0].take_damage(999.0, d[1].position, d[1])
		await t.seconds(2.5)
		t.equal(_name("boulder", up), 10000.0 - float(d[1].hp), 100.0 if up else 80.0)


func test_fu_kick(t) -> void:
	for up in [false, true]:
		var d: Array = await _duel(t, "fu", up)
		d[0]._kick()
		t.equal(_name("kick", up), 10000.0 - float(d[1].hp), 32.5 if up else 26.0)


func test_enkidu_short_sword(t) -> void:
	for up in [false, true]:
		var d: Array = await _duel(t, "enkidu", up, 3.5)
		t.check("he throws", d[0]._try_throw())
		t.equal(_name("sword", up), float(d[0].dmg), 20.0 if up else 16.0)
		var e: Node = _dummy(t, d[0].position + (t.tile(8, 21) - t.tile(8, 22)) * 1.0)
		d[0].target = e
		d[0].atk_cd = 0.0
		d[0]._attack()
		t.equal(_name("and it lands that", up), 10000.0 - float(e.hp), 20.0 if up else 16.0)


func test_upgraded_small_print(t) -> void:
	for c in [["fu", 1, "kick 33"], ["chicken", 0, "+6 burn"], ["chicken", 1, "38 burn splash"], ["beetle", 0, "+4 burn"],
			["mantisshrimp", 0, "+13 burn"], ["firebolt", 0, "+75 burn"], ["fireball", 0, "+88 burn"], ["hedgehog", 0, "8 thorns"],
			["fu", 1, "shoves 1.5"], ["beetle", 0, "2.5 tiles"]]:
		var note: String = DDCardFace.upgraded_attacks(String(c[0]))[int(c[1])][3]
		t.check("%s+ says %s" % [c[0], c[2]], note.contains(String(c[2])), note)
	t.check("a plain Fu still says kick 26", String(DDCardFace.attacks_of("fu")[1][3]).contains("kick 26"))


## Total damage of one dose of burn, left to run out: [burn, on a troop, on a tower].
const DOSES := [[3.0, 1, 0], [3.75, 2, 0], [5.0, 3, 1], [6.0, 4, 2], [8.0, 6, 4], [10.0, 8, 5], [12.5, 10, 6],
	[30.0, 25, 17], [37.5, 32, 21]]


func test_burn_rounds_each_tick_down(t) -> void:
	await _clear(t)
	var on: Array = []
	for i in DOSES.size():
		var e: Node = _dummy(t, t.tile(1 + i * 2 % 16, 19 + i / 8))
		e.aggro = 0.0
		e.apply_burn(float(DOSES[i][0]))
		on.append(e)
	await t.seconds(5.2)
	for i in DOSES.size():
		t.equal("%s burn on a troop" % str(DOSES[i][0]), 10000.0 - float(on[i].hp), float(DOSES[i][1]))


func test_burn_on_a_tower(t) -> void:
	for dose in DOSES:
		await _clear(t)
		var tw: Node = t.arena.towers[1]
		tw.apply_burn(float(dose[0]))
		await t.seconds(5.2)
		t.equal("%s burn on a tower" % str(dose[0]), 250.0 - float(tw.hp), float(dose[2]))


func test_damage_keeps_its_decimals(t) -> void:
	await _clear(t)
	var e: Node = _dummy(t, t.tile(8, 22))
	e.take_damage(12.3125, e.position)
	t.equal("12.3125 comes off", 10000.0 - float(e.hp), 12.3125)
	var tw: Node = t.arena.towers[1]
	tw.take_damage(22.5, tw.position)
	t.equal("off a tower too", float(tw.hp), 227.5)
