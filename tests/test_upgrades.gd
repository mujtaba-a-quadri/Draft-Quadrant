extends RefCounted
## An upgraded card's second attacks: each lands for the figure its card shows
## (DDCard.UPGRADE_MULT over the plain one), played from the hand as a run
## plays it. Plain copies are as they were.

## [card, attack row on its face, plain figure]
const FIGURES := [
	["enkidu", "Spear Throw", 45.0], ["enkidu", "Spear", 24.0], ["goatrider", "Ram", 60.0],
	["laniakea", "Leap Slam", 50.0], ["moose", "Hind Kick", 55.0], ["aphid", "Spit Spread", 40.0],
	["snowman", "Meltdown", 30.0], ["femme", "Needle Dash", 25.0], ["fu", "Jab, Jab, Kick", 18.0],
	["mantis", "Devour", 18.0], ["hedgehog", "Quills", 12.0], ["frog", "Poison Leap", 10.0],
	["phalanx", "Dagger", 8.0], ["hallucigenia", "Spines", 10.0], ["bugssassin", "Ambush", 72.0], ["rolypoly", "Roll", 40.0],
]
## Second figures that were already right, with tests of their own.
const ELSEWHERE := ["valkyrie", "nessie", "dolphin", "drake", "gilgamesh", "magma", "scuba"]


## Play `card` from the hand and return its body of kind `body`, alone with a
## target that takes anything and does nothing, `gap` tiles up the board.
func _duel(t, card: String, body: String, up: bool, gap: float = 1.2) -> Array:
	await t.restart()
	t.arena.terrain.setup(t.arena, ["plain", "plain"])
	for tw in t.arena.towers:
		tw.dmg = 0.0
	t.set_hand(0, [card])
	if up:
		t.arena.upgraded_ids[0][int(t.arena.hand_ids[0][0])] = true
	t.play(0, 0, 8, 22)
	var u: Node = null
	for x in t.arena.units.duplicate():
		if u == null and String(x.kind) == body:
			u = x
		else:
			# out of the way: the rest of the swarm, the partner
			x.dead = true
			t.arena.unregister(x)
			x.queue_free()
	u.position = t.tile(8, 22)
	u.deploy_timer = 0.0
	u.dropping = false
	var e: Node = t.arena.spawn_troop("troll", 1, t.tile(8, 21), true)
	e.position = u.position + (t.tile(8, 21) - t.tile(8, 22)) * gap
	e.deploy_timer = 0.0
	e.dropping = false
	e.speed = 0.0
	e.dmg = 0.0
	e.max_hp = 10000.0
	e.hp = 10000.0
	t.arena.roster_ver += 1
	u.target = e
	u.atk_cd = 0.0
	return [u, e]


func _lost(e: Node) -> float:
	return 10000.0 - float(e.hp)


func _want(plain: float, up: bool) -> float:
	return plain * (DDCard.UPGRADE_MULT if up else 1.0)


func _name(what: String, up: bool) -> String:
	return "%s, %s" % [what, "upgraded" if up else "plain"]


func test_enkidu_throw_and_the_spear_back(t) -> void:
	for card in ["enkidu", "gilgamesh"]:
		for up in [false, true]:
			var d: Array = await _duel(t, card, "enkidu", up, 3.5)
			t.check("he throws", d[0]._try_throw())
			d[0].speed = 0.0
			await t.ticks(40)
			t.near(_name("%s: throw" % card, up), _lost(d[1]), _want(45.0, up))
			d[0]._spear_back()
			d[1].hp = 10000.0
			d[0].target = d[1]
			d[0].atk_cd = 0.0
			d[0]._attack()
			t.near(_name("%s: the spear once it is back" % card, up), _lost(d[1]), _want(24.0, up))


func test_goat_rider_ram(t) -> void:
	for up in [false, true]:
		var d: Array = await _duel(t, "goatrider", "goatrider", up)
		d[0]._attack()
		t.near(_name("ram", up), _lost(d[1]), _want(60.0, up))
		d[1].hp = 10000.0
		d[0].atk_cd = 0.0
		d[0]._attack()
		t.near(_name("tomahawk after it", up), _lost(d[1]), _want(18.0, up))


func test_laniakea_leap_slam(t) -> void:
	for up in [false, true]:
		var d: Array = await _duel(t, "laniakea", "laniakea", up)
		d[0].leap_victim = d[1]
		d[0].leap_dir = (d[1].position - d[0].position).normalized()
		d[0]._slam()
		t.near(_name("slam", up), _lost(d[1]), _want(50.0, up))


func test_moose_hind_kick(t) -> void:
	for up in [false, true]:
		var d: Array = await _duel(t, "moose", "moose", up)
		d[0].kick_foe = d[1]
		d[0]._tick_kick()
		t.near(_name("kick", up), _lost(d[1]), _want(55.0, up))


func test_aphid_volley(t) -> void:
	for up in [false, true]:
		var d: Array = await _duel(t, "aphid", "aphid", up)
		# one pellet alone: five plain ones and four upgraded ones both come to 40
		var one: Dictionary = d[0].spread_cfg.duplicate()
		one["count"] = 1
		d[0].spread_cfg = one
		d[0]._attack()
		d[0].atk_cd = 999.0
		await t.ticks(40)
		t.near(_name("a pellet, a fifth of the volley", up), _lost(d[1]), _want(8.0, up))


func test_snowman_meltdown(t) -> void:
	for up in [false, true]:
		var d: Array = await _duel(t, "snowman", "snowman", up)
		d[0]._die()
		t.near(_name("meltdown", up), _lost(d[1]), _want(30.0, up))


func test_femme_fatale_dash(t) -> void:
	for up in [false, true]:
		var d: Array = await _duel(t, "femme", "femme", up)
		d[0].dash_victim = d[1]
		d[0].dash_dir = (d[1].position - d[0].position).normalized()
		d[0]._dash_hit()
		t.near(_name("dash", up), _lost(d[1]), _want(25.0, up))


func test_fu_jab(t) -> void:
	for up in [false, true]:
		var d: Array = await _duel(t, "fu", "fu", up)
		d[0]._attack()
		t.near(_name("jab", up), _lost(d[1]), _want(18.0, up))


func test_female_mantis_claws(t) -> void:
	for up in [false, true]:
		var d: Array = await _duel(t, "mantis", "mantisf", up)
		d[0].devoured = true
		d[0]._attack()
		t.near(_name("claws", up), _lost(d[1]), _want(18.0, up))


func test_hedgehog_quill_burst(t) -> void:
	for up in [false, true]:
		var d: Array = await _duel(t, "hedgehog", "hedgehog", up)
		d[0]._curl()
		t.near(_name("burst", up), _lost(d[1]), _want(12.0, up))


func test_dart_frog_poison(t) -> void:
	for up in [false, true]:
		var d: Array = await _duel(t, "frog", "frog", up, 0.8)
		d[0]._frog_burst()
		t.near(_name("poison", up), float(d[1].poison), _want(10.0, up))


func test_rolypoly_roll(t) -> void:
	for up in [false, true]:
		var d: Array = await _duel(t, "rolypoly", "rolypoly", up)
		d[0].tumble_hit = {}
		d[0]._tumble_hits()
		t.near(_name("roll", up), _lost(d[1]), _want(40.0, up))


func test_bugssassin_ambush(t) -> void:
	for up in [false, true]:
		var d: Array = await _duel(t, "bugssassin", "bugssassin", up)
		d[0]._ambush()
		t.near(_name("ambush", up), _lost(d[1]), _want(72.0, up))


func test_hallucigenia_spines(t) -> void:
	for up in [false, true]:
		var d: Array = await _duel(t, "hallucigenia", "hallucigenia", up)
		# the dummy's club on it: a melee blow, pricked back
		t.arena.deal_damage(d[0], 1.0, d[1].position, d[1])
		t.near(_name("spines", up), _lost(d[1]), _want(10.0, up))


func test_phalanx_dagger(t) -> void:
	for up in [false, true]:
		var d: Array = await _duel(t, "phalanx", "phalanx", up)
		d[0].shield_hp = 0.0
		d[0].dagger_next = true
		d[0]._attack()
		t.near(_name("dagger", up), _lost(d[1]), _want(8.0, up))


func test_the_figures_are_the_cards_own(t) -> void:
	for f in FIGURES:
		var found := false
		for row in DDCardFace.attacks_of(String(f[0])):
			if String(row[1]) == String(f[1]):
				found = is_equal_approx(float(row[2]), float(f[2]))
		t.check("%s: %s is %d on the card" % [f[0], f[1], int(f[2])], found)


## A new card with a second damage figure has to be raised (unit._as_upgraded)
## and tested: this fails until it is listed above.
func test_no_second_figure_goes_untested(t) -> void:
	var missing: Array = []
	for kind in DDCard.all_kinds():
		if kind in ELSEWHERE or DDCard.is_spell(kind):
			continue
		var dmg: float = float(DDCard.get_card(kind)["dmg"])
		for row in DDCardFace.attacks_of(kind):
			if float(row[2]) <= 0.0 or is_equal_approx(float(row[2]), dmg):
				continue
			var tested := false
			for f in FIGURES:
				tested = tested or (f[0] == kind and f[1] == row[1])
			# the Mated Mantises' scythe is the partner's own dmg
			if kind == "mantis" and is_equal_approx(float(row[2]), float(DDCard.get_card("mantisf")["dmg"])):
				tested = true
			if not tested:
				missing.append("%s: %s" % [kind, row[1]])
	t.equal("every second figure has a test", missing, [])
