extends RefCounted
## The Scuba Spearman (card "scuba"): land and water, a speargun reeled in over
## its cooldown, double on targets in water.


# (a plain match has three bridges: the river is open at columns 4 to 6, and
# the decks are at 2.25, 9 and 15.75)
func _board(t, a0: String = "shiesty", a1: String = "shiesty") -> void:
	t.arena.ability = [a0, a1]
	t.arena.apply_terrain()
	for tw in t.arena.towers:
		tw.dmg = 0.0


## Exactly at `at` (tile space).
func _land(t, kind: String, team: int, at: Vector2) -> Node:
	var world: Vector2 = t.arena.tile_center(at.x, at.y)
	var u: Node = t.arena.spawn_troop(kind, team, world, true)
	u.position = world
	u.deploy_timer = 0.0
	u.dropping = false
	t.arena.roster_ver += 1
	return u


func _still(u: Node) -> Node:
	u.speed = 0.0
	u.dmg = 0.0
	u.max_hp = 10000.0
	u.hp = 10000.0
	return u


## One spear from a diver at `from` into `kind` at `at`: the damage done.
func _shot(t, from: Vector2, kind: String, at: Vector2, a1: String = "shiesty", up: bool = false) -> float:
	await t.restart()
	_board(t, "shiesty", a1)
	var s: Node = _land(t, "scuba", 0, from)
	if up:
		s.apply_upgrade(DDCard.UPGRADE_MULT)
	s.speed = 0.0
	var e: Node = _still(_land(t, kind, 1, at))
	e.lifetime = 0.0
	s.target = e
	s.atk_cd = 0.0
	s._attack()
	s.atk_cd = 999.0
	await t.ticks(20)
	return 10000.0 - float(e.hp)


func test_is_a_card(t) -> void:
	var d: Dictionary = DDCard.get_card("scuba")
	t.check("dealt", DDCard.ORDER.has("scuba"))
	t.equal("2.5 tiles", float(d["reach"]), 2.5)
	t.equal("1.5 s", float(d["interval"]), 1.5)
	t.check("ranged", not DDCard.is_melee("scuba"))
	var rows: Array = DDCardFace.attacks_of("scuba")
	t.equal("16 and 32 on the card", [int(rows[0][2]), int(rows[1][2])], [16, 32])


func test_played_on_land_and_water(t) -> void:
	_board(t, "tentacle")
	t.check("the flood", t.arena.can_deploy(0, "scuba", t.tile(8, 22)))
	await t.restart()
	_board(t)
	t.check("land", t.arena.can_deploy(0, "scuba", t.tile(8, 22)))
	t.check("a channel", t.arena.can_deploy(0, "scuba", t.tile(3, 22)))
	t.check("not the river", not t.arena.can_deploy(0, "scuba", t.tile(8, 15)))


func test_fires_every_one_and_a_half_seconds(t) -> void:
	_board(t)
	var s: Node = _land(t, "scuba", 0, Vector2(8, 22))
	s.speed = 0.0
	var e: Node = _still(_land(t, "troll", 1, Vector2(8, 20)))
	var at: Array = []
	var hp: float = e.hp
	for i in 420:
		await t.ticks(1)
		if float(e.hp) < hp:
			at.append(i)
			hp = e.hp
	t.check("several spears", at.size() >= 4, str(at))
	for k in range(1, at.size()):
		t.near("1.5 s apart", float(at[k] - at[k - 1]), 90.0, 1.0)


func test_the_spear_is_reeled_in_over_the_cooldown(t) -> void:
	_board(t)
	var s: Node = _land(t, "scuba", 0, Vector2(8, 22))
	s.speed = 0.0
	var e: Node = _still(_land(t, "troll", 1, Vector2(8, 20)))
	s.target = e
	s.atk_cd = 0.0
	s._attack()
	await t.ticks(15)
	t.check("out where it struck", s.spear_at != Vector2.INF and t.arena.tiles_between(s.spear_at, e.position) < 1.5)
	var left0: float = float(s.atk_cd) / float(s.spear_cd)
	await t.ticks(50)
	var left1: float = float(s.atk_cd) / float(s.spear_cd)
	t.check("coming back", left1 < left0 - 0.4, "%.2f then %.2f" % [left0, left1])
	t.check("no second shot while it does", float(s.atk_cd) > 0.0)


func test_range_is_two_and_a_half(t) -> void:
	for c in [[2.45, true], [2.65, false]]:
		await t.restart()
		_board(t)
		var s: Node = _land(t, "scuba", 0, Vector2(8, 23))
		s.speed = 0.0
		var e: Node = _still(_land(t, "troll", 1, Vector2(8, 23.0 - float(c[0]) - 0.42 - 0.75)))
		await t.seconds(1.0)
		t.equal("from %.2f tiles" % float(c[0]), float(e.hp) < 10000.0, bool(c[1]))


func test_plain_damage_on_land(t) -> void:
	t.equal("land to land", await _shot(t, Vector2(8.5, 22.5), "troll", Vector2(8.5, 20.5)), 16.0)


func test_from_water_at_land_is_plain(t) -> void:
	t.equal("channel to land", await _shot(t, Vector2(3.5, 22.5), "troll", Vector2(5.8, 21.0)), 16.0)


func test_double_on_a_water_troop_from_land(t) -> void:
	t.equal("land to channel", await _shot(t, Vector2(5.4, 20.5), "shrimp", Vector2(3.5, 20.5)), 32.0)


func test_double_on_a_water_troop_from_water(t) -> void:
	t.equal("channel to channel", await _shot(t, Vector2(3.5, 22.5), "mantisshrimp", Vector2(3.5, 20.5)), 32.0)


func test_double_under_a_bridge(t) -> void:
	t.equal("a shrimp under the deck", await _shot(t, Vector2(2.25, 16.8), "shrimp", Vector2(2.25, 15.2)), 32.0)


func test_double_on_a_wader(t) -> void:
	t.equal("in the jelly's flood", await _shot(t, Vector2(8.5, 9.0), "troll", Vector2(8.5, 7.0), "tentacle"), 32.0)


func test_double_in_the_river(t) -> void:
	t.equal("shoved into the river", await _shot(t, Vector2(5.5, 17.0), "troll", Vector2(5.5, 15.2)), 32.0)


func test_double_on_a_building_in_the_flood(t) -> void:
	t.equal("a building standing in it", await _shot(t, Vector2(8.5, 9.0), "snowman", Vector2(8.5, 7.5), "tentacle"), 32.0)


func test_double_on_a_swimming_spearman(t) -> void:
	t.equal("diver against diver", await _shot(t, Vector2(5.4, 20.5), "scuba", Vector2(3.5, 20.5)), 32.0)


func test_plain_on_a_bridge_pier_island_and_channel_walker(t) -> void:
	t.equal("a bridge", await _shot(t, Vector2(9.0, 17.0), "troll", Vector2(9.0, 15.2)), 16.0)
	t.equal("a pier", await _shot(t, Vector2(5.0, 11.4), "troll", Vector2(5.0, 9.5), "tentacle"), 16.0)
	t.equal("the island", await _shot(t, Vector2(8.5, 14.8), "troll", Vector2(8.5, 12.8), "tentacle"), 16.0)
	t.equal("walking in a channel", await _shot(t, Vector2(5.8, 20.5), "troll", Vector2(3.5, 20.5)), 16.0)


func test_never_double_on_towers(t) -> void:
	for a1 in ["shiesty", "tentacle"]:
		await t.restart()
		_board(t, "shiesty", a1)
		var tw: Node = null
		for x in t.arena.towers:
			if int(x.team) == 1 and not bool(x.crown) and t.arena.col_f(x.position) < 9.0:
				tw = x
		var s: Node = _land(t, "scuba", 0, Vector2(5.0, 9.0))
		s.target = tw
		s.atk_cd = 0.0
		s._attack()
		s.atk_cd = 999.0
		await t.ticks(20)
		t.equal("a %s tower" % a1, 250.0 - float(tw.hp), 16.0)


func test_upgraded_20_and_40(t) -> void:
	t.equal("land", await _shot(t, Vector2(8.5, 22.5), "troll", Vector2(8.5, 20.5), "shiesty", true), 20.0)
	t.equal("water", await _shot(t, Vector2(5.4, 20.5), "shrimp", Vector2(3.5, 20.5), "shiesty", true), 40.0)


func test_the_spear_follows_and_misses_the_dead(t) -> void:
	_board(t)
	var s: Node = _land(t, "scuba", 0, Vector2(8, 22))
	s.speed = 0.0
	var e: Node = _still(_land(t, "militia", 1, Vector2(8, 20)))
	var bystander: Node = _still(_land(t, "militia", 1, Vector2(8, 20)))
	s.target = e
	s.atk_cd = 0.0
	s._attack()
	s.atk_cd = 999.0
	e.hp = 1.0
	e.take_damage(5.0, e.position)
	await t.ticks(20)
	t.equal("no hit on whoever stands there", float(bystander.hp), 10000.0)


func test_crosses_the_river_without_a_bridge(t) -> void:
	_board(t)
	var s: Node = _land(t, "scuba", 0, Vector2(5.5, 17.5))
	var waded := false
	var swam := false
	var crossed := false
	for i in 420:
		await t.ticks(1)
		if t.arena.in_water(s):
			swam = true
		waded = waded or int(s.status) == int(DDUnit.Status.SLOW)
		if t.arena.tile_of(s.position).y < 14:
			crossed = true
			break
	t.check("through the water", swam)
	t.check("and out on the far bank", crossed)
	t.check("never slowed", not waded)


func test_as_fast_in_the_flood(t) -> void:
	var gone: Array = []
	for a0 in ["shiesty", "tentacle"]:
		await t.restart()
		_board(t, a0)
		var s: Node = _land(t, "scuba", 0, Vector2(8.5, 24.0))
		await t.ticks(2)
		var p: Vector2 = s.position
		await t.ticks(90)
		gone.append(t.arena.tiles_between(p, s.position))
	t.near("land and flood alike", float(gone[0]), float(gone[1]), 0.02)


## From every tile, on every kind of board: he gets within range of a tower
## (walked by hand, so the sweep fits in one test).
func test_gets_to_a_tower_from_every_tile(t) -> void:
	for ab in [["shiesty", "shiesty"], ["tentacle", "tentacle"]]:
		await t.restart()
		_board(t, ab[0], ab[1])
		var stuck: Array = []
		for row in 30:
			for col in range(t.arena.col_min(row), t.arena.col_max(row) + 1):
				var s: Node = _land(t, "scuba", 0, Vector2(float(col) + 0.5, float(row) + 0.5))
				var goal: Node = t.arena.nearest_enemy_tower(0, s.position)
				var there := false
				for i in 700:
					if t.arena.gap_between(s.position, goal.position, s.radius_t, goal.radius_t) <= float(s.reach):
						there = true
						break
					s._step_to(goal.position, 1.5, 1.0 / 20.0)
				if not there:
					stuck.append(Vector2i(col, row))
				t.arena.unregister(s)
				s.free()
		t.equal("no tile strands him (%s)" % str(ab), stuck, [])


func test_stays_on_the_board(t) -> void:
	_board(t)
	var s: Node = _land(t, "scuba", 0, Vector2(17.7, 15.0))
	await t.ticks(1)
	s.position += (t.arena.tile_center(1.0, 0.0) - t.arena.tile_center(0.0, 0.0)) * 0.8
	t.check("held at the edge", t.arena.valid_tile(t.arena.tile_of(s.position)))


func test_ground_troops_leave_him_out_in_the_river(t) -> void:
	_board(t)
	var a: Node = _land(t, "ant", 1, Vector2(5.5, 13.0))
	var s: Node = _land(t, "scuba", 0, Vector2(5.5, 15.0))
	t.check("out of a short reach", not a._reachable(s))
	s.position = t.arena.tile_center(5.5, 16.5)
	t.check("fair game on the bank", a._reachable(s))


func test_fought_by_ground_troops_on_land(t) -> void:
	_board(t)
	var s: Node = _still(_land(t, "scuba", 0, Vector2(8, 22)))
	var m: Node = _land(t, "militia", 1, Vector2(8, 20.5))
	await t.seconds(3.0)
	t.equal("targeted", m.target, s)
	t.check("and hit", float(s.hp) < 10000.0)


func test_boards_a_nessie_from_land_only(t) -> void:
	for c in [[Vector2(4.5, 20.5), true], [Vector2(3.5, 21.4), false]]:
		await t.restart()
		_board(t)
		var n: Node = _land(t, "nessie", 0, Vector2(3.5, 20.5))
		n.speed = 0.0
		var s: Node = _land(t, "scuba", 0, c[0])
		s.speed = 0.0
		await t.ticks(2)
		t.equal("boarding from %s" % str(c[0]), bool(s.boarding), bool(c[1]))


func test_plain_board_walks_by_the_bridges(t) -> void:
	t.arena.terrain.setup(t.arena, ["plain", "plain"])
	var s: Node = _land(t, "scuba", 0, Vector2(5.5, 17.5))
	t.check("a ground troop there", not bool(s.amphibian))
	var wet := false
	for i in 300:
		await t.ticks(1)
		var tile: Vector2i = t.arena.tile_of(s.position)
		wet = wet or (t.arena.is_water(tile) and not t.arena.on_bridge_deck(s.position))
	t.check("never in the river", not wet)
