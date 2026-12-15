extends RefCounted
## The Dolphin (card "dolphin"): a water troop that only goes for buildings and
## towers and charges after 2 s of swimming. And the channel a fallen side
## tower opens to its commander (terrain.add_ruin_channel), which is its road.


func _board(t, a0: String = "shiesty", a1: String = "shiesty") -> void:
	t.arena.ability = [a0, a1]
	t.arena.apply_terrain()
	for tw in t.arena.towers:
		tw.dmg = 0.0


func _land(t, kind: String, team: int, col: float, row: float) -> Node:
	var u: Node = t.spawn(kind, team, col, row)
	u.position = t.tile(col, row)
	u.deploy_timer = 0.0
	u.dropping = false
	t.arena.roster_ver += 1
	return u


func _side(t, team: int, left: bool) -> Node:
	for tw in t.arena.towers:
		if int(tw.team) == team and not bool(tw.crown) and (t.arena.col_f(tw.position) < 9.0) == left:
			return tw
	return null


func _fell(t, team: int, left: bool) -> void:
	var tw: Node = _side(t, team, left)
	tw.take_damage(99999.0, tw.position)


# ---------------------------------------------------------------- the channel

func test_no_channel_while_the_tower_stands(t) -> void:
	_board(t)
	var tr = t.arena.terrain
	for c in [Vector2(6, 6), Vector2(8, 5), Vector2(6, 23), Vector2(9, 25)]:
		t.check("dry at %s" % str(c), not tr.swim_ok(t.tile(c.x, c.y)))


func test_channel_shape_all_four_towers(t) -> void:
	for team in 2:
		for left in [true, false]:
			await t.restart()
			_board(t)
			_fell(t, team, left)
			var want := {}
			var leg_row: int = 6 if team == 1 else 23
			for col in (range(4, 9) if left else range(9, 14)):
				want[Vector2i(col, leg_row)] = true
			for row in ([4, 5] if team == 1 else [24, 25]):
				want[Vector2i(8 if left else 9, row)] = true
			var name := "team %d %s" % [team, "left" if left else "right"]
			var wrong: Array = []
			for row in (range(0, 14) if team == 1 else range(16, 30)):
				for col in range(1, 17):
					var tile := Vector2i(col, row)
					var old: bool = (col == 3 or col == 14) and ((row >= 5 and row < 14) or (row >= 16 and row < 25))
					if bool(t.arena.terrain.swim_tiles.has(tile)) != (old or want.has(tile)):
						wrong.append(tile)
			t.equal("%s: the leg and the turn, nothing else" % name, wrong, [])
			t.check("%s: it is channel" % name, t.arena.terrain.in_channel(t.tile(6 if left else 11, leg_row)))
			t.check("%s: drawn" % name, t.arena.terrain.channel_draw().size() == 6)


func test_both_fallen_make_a_t(t) -> void:
	_board(t)
	_fell(t, 1, true)
	_fell(t, 1, false)
	for col in range(3, 15):
		t.check("the bar, col %d" % col, t.arena.terrain.swim_ok(t.tile(col, 6)))
	for col in [8, 9]:
		t.check("the stem, col %d" % col, t.arena.terrain.swim_ok(t.tile(col, 4)))


func test_only_on_a_channelled_half(t) -> void:
	_board(t, "shiesty", "tentacle")
	_fell(t, 1, true)
	t.check("the jelly gets its bridge", t.arena.terrain.on_pier(t.arena.tile_center(7.0, 6.0)))
	t.equal("and no channel", (t.arena.terrain.ruin_channels[1] as Array).size(), 0)


func test_plain_board_opens_nothing(t) -> void:
	_board(t)
	t.arena.terrain.setup(t.arena, ["plain", "plain"])
	_fell(t, 1, true)
	t.equal("no water", t.arena.terrain.swim_tiles.size(), 0)


func test_restyle_keeps_a_fallen_towers_channel(t) -> void:
	_board(t)
	_fell(t, 0, true)
	t.arena.apply_terrain()
	t.check("still open", t.arena.terrain.swim_ok(t.tile(6, 23)))


func test_water_troops_may_be_played_in_it(t) -> void:
	_board(t)
	t.check("not before", not t.arena.can_deploy(0, "dolphin", t.tile(7, 23)))
	_fell(t, 0, true)
	t.check("after", t.arena.can_deploy(0, "dolphin", t.tile(7, 23)))
	t.check("and ground troops still", t.arena.can_deploy(0, "militia", t.tile(7, 23)))


func test_ground_troops_are_not_slowed_in_it(t) -> void:
	_board(t)
	_fell(t, 0, true)
	var m: Node = _land(t, "militia", 0, 7, 23)
	await t.ticks(3)
	t.equal("dry going", int(m.status), int(DDUnit.Status.NONE))


func test_shoved_out_sideways_on_every_tile(t) -> void:
	for both in [false, true]:
		await t.restart()
		_board(t)
		_fell(t, 1, true)
		if both:
			_fell(t, 1, false)
		var tr = t.arena.terrain
		for tile in tr.swim_tiles.keys():
			if tile.y != 6 and not ((tile.x == 8 or tile.x == 9) and tile.y < 6):
				continue
			var p: Vector2 = t.tile(tile.x, tile.y)
			var out := false
			for i in 40:
				p = t.arena._shove_off_channel(p, 4.0)
				if not tr.in_channel(p):
					out = true
					break
			t.check("off the water from %s%s" % [str(tile), " (both)" if both else ""], out)


# ---------------------------------------------------------------- the Dolphin

func test_is_a_card(t) -> void:
	var d: Dictionary = DDCard.get_card("dolphin")
	t.equal("costs 4", int(d["cost"]), 4)
	t.equal("Aquatic", String(d["tribe"]), "Aquatic")
	t.check("targets buildings", bool(d["buildings_only"]))
	t.equal("the charged blow and the plain one", DDCardFace.attacks_of("dolphin").size(), 2)
	t.equal("double on the card", int(DDCardFace.attacks_of("dolphin")[0][2]), 60)
	var traits: Array = DDCardFace.traits_of("dolphin").map(func(x): return x[0])
	t.check("buildings and charge icons, no pierce", traits.has("flag") and traits.has("charge") and not traits.has("pierce"))


func test_ignores_troops(t) -> void:
	_board(t)
	var d: Node = _land(t, "dolphin", 0, 3, 20)
	var e: Node = _land(t, "shrimp", 1, 3, 18)
	e.speed = 0.0
	e.dmg = 0.0
	await t.seconds(2.0)
	t.check("after a tower", d.target != null and d.target.is_tower())
	t.near("the shrimp untouched", float(e.hp), 120.0)


func test_charges_after_two_seconds(t) -> void:
	_board(t)
	var d: Node = _land(t, "dolphin", 0, 3, 23)
	await t.ticks(116)
	t.check("not before 2 s", not bool(d.charging))
	t.near("normal speed", float(d.speed), 1.1)
	await t.ticks(8)
	t.check("charging after", bool(d.charging))
	t.near("1.5 times as fast", float(d.speed), 1.65)


func test_really_moves_one_and_a_half_times_as_fast(t) -> void:
	_board(t)
	var d: Node = _land(t, "dolphin", 0, 3, 23)
	await t.ticks(10)
	var p0: Vector2 = d.position
	await t.ticks(60)
	var slow: float = t.arena.tiles_between(p0, d.position)
	await t.ticks(70)
	var p1: Vector2 = d.position
	await t.ticks(60)
	t.near("tiles covered in a second", t.arena.tiles_between(p1, d.position) / slow, 1.5, 0.03)


func test_jumps_every_one_and_a_half_seconds(t) -> void:
	_board(t)
	var d: Node = _land(t, "dolphin", 0, 3, 24)
	var jumps: Array = []
	var was := -1.0
	var began := -1
	var top := 0.0
	for i in 420:
		await t.ticks(1)
		if bool(d.charging) and began < 0:
			began = i
		var now: float = float(d.breach_t)
		if now >= 0.0 and (was < 0.0 or now < was):
			jumps.append(i)
		was = now
		top = maxf(top, d.breach_height())
	t.check("at least three jumps", jumps.size() >= 3, str(jumps))
	t.check("the first as the charge starts", jumps[0] - began <= 2)
	for k in range(1, mini(3, jumps.size())):
		t.near("1.5 s apart", float(jumps[k] - jumps[k - 1]), 90.0, 1.0)
	t.check("clear of the water", top > 0.95)


func test_first_hit_is_double_then_normal(t) -> void:
	_board(t)
	var d: Node = _land(t, "dolphin", 0, 3, 13)
	var tw: Node = _side(t, 1, true)
	var hits: Array = []
	var hp: float = tw.hp
	for i in 900:
		await t.ticks(1)
		if float(tw.hp) < hp:
			hits.append(hp - float(tw.hp))
			hp = tw.hp
			if hits.size() >= 3:
				break
	t.equal("60, 30, 30", hits, [60.0, 30.0, 30.0])
	t.check("charge spent", not bool(d.charging))
	t.near("speed back", float(d.speed), 1.1)


func test_no_charge_means_no_double(t) -> void:
	_board(t)
	_land(t, "dolphin", 0, 3, 7)
	var tw: Node = _side(t, 1, true)
	var first := 0.0
	for i in 300:
		await t.ticks(1)
		if float(tw.hp) < 250.0:
			first = 250.0 - float(tw.hp)
			break
	t.near("plain 30 from close up", first, 30.0)


func test_upgraded_charge_scales(t) -> void:
	_board(t)
	var d: Node = _land(t, "dolphin", 0, 3, 13)
	d.apply_upgrade(1.25)
	var tw: Node = _side(t, 1, true)
	var first := 0.0
	for i in 900:
		await t.ticks(1)
		if float(tw.hp) < 250.0:
			first = 250.0 - float(tw.hp)
			break
	t.near("2 x 37.5", first, 75.0)


func test_stun_and_shove_end_the_charge(t) -> void:
	_board(t)
	var d: Node = _land(t, "dolphin", 0, 3, 24)
	await t.seconds(2.3)
	t.check("charging", bool(d.charging))
	d.stunned = 0.2
	await t.ticks(1)
	t.check("a stun ends it", not bool(d.charging))
	await t.seconds(2.5)
	t.check("it builds again", bool(d.charging))
	d.apply_impulse(Vector2(1, 0), 0.5, 0.2)
	t.check("a shove ends it", not bool(d.charging))


func test_no_charge_on_the_spot(t) -> void:
	_board(t)
	# no water on their half: it waits at the river's bank
	t.arena.terrain.setup(t.arena, ["channel", "plain"])
	var d: Node = _land(t, "dolphin", 0, 3, 17)
	await t.seconds(12.0)
	var at: Vector2 = d.position
	var charged := false
	var jumped := false
	for i in 360:
		await t.ticks(1)
		charged = charged or bool(d.charging)
		jumped = jumped or float(d.breach_t) >= 0.0
	t.check("held at the bank", t.arena.tiles_between(at, d.position) < 0.5)
	t.check("not charging in place", not charged)
	t.check("nor jumping in place", not jumped)


func test_keeps_the_charge_round_the_right_angle(t) -> void:
	_board(t)
	_fell(t, 1, true)
	var d: Node = _land(t, "dolphin", 0, 3, 13)
	var crown: Node = t.arena.crown_tower(1)
	var lost := false
	var began := false
	var first := 0.0
	for i in 1200:
		await t.ticks(1)
		if float(crown.hp) < 250.0:
			first = 250.0 - float(crown.hp)
			break
		if bool(d.charging):
			began = true
		elif began:
			lost = true
	t.check("never lost on the turns", began and not lost)
	t.near("the commander takes the double", first, 60.0)


func test_reaches_commander_0_one_side_fallen(t) -> void:
	await _reaches(t, 0, [[true]])


func test_reaches_commander_0_other_side_fallen(t) -> void:
	await _reaches(t, 0, [[false]])


func test_reaches_commander_0_both_sides_fallen(t) -> void:
	await _reaches(t, 0, [[true, false]])


func test_reaches_commander_1_one_side_fallen(t) -> void:
	await _reaches(t, 1, [[true]])


func test_reaches_commander_1_other_side_fallen(t) -> void:
	await _reaches(t, 1, [[false]])


func test_reaches_commander_1_both_sides_fallen(t) -> void:
	await _reaches(t, 1, [[true, false]])


func _reaches(t, team: int, sets: Array) -> void:
	for fallen in sets:
		for col in [3, 14]:
			await t.restart()
			_board(t)
			for left in fallen:
				_fell(t, team, left)
			# the other side tower out of the way of the test
			for tw in t.arena.towers:
				if int(tw.team) == team and not bool(tw.crown) and not bool(tw.dead):
					tw.max_hp = 1.0
					tw.hp = 1.0
			var d: Node = _land(t, "dolphin", 1 - team, col, 18 if team == 1 else 11)
			var crown: Node = t.arena.crown_tower(team)
			var dry := 0
			var hit := false
			for i in 2400:
				await t.ticks(1)
				if not t.arena.terrain.swim_ok(d.position):
					dry += 1
				if float(crown.hp) < 250.0:
					hit = true
					break
			var name := "team %d, fallen %s, from col %d" % [team, str(fallen), col]
			t.check("%s: hits the commander" % name, hit, "at %s" % str(t.arena.tile_of(d.position)))
			t.equal("%s: never ashore" % name, dry, 0)


func test_jelly_commander_by_the_flood(t) -> void:
	_board(t, "shiesty", "tentacle")
	_fell(t, 1, true)
	_land(t, "dolphin", 0, 3, 18)
	var crown: Node = t.arena.crown_tower(1)
	var hit := false
	for i in 2400:
		await t.ticks(1)
		if float(crown.hp) < 250.0:
			hit = true
			break
	t.check("hits the jelly", hit)


func test_not_blocked_by_a_building_played_after_it(t) -> void:
	_board(t)
	var d: Node = _land(t, "dolphin", 0, 3, 23)
	_land(t, "snowman", 0, 3, 19)
	await t.seconds(7.0)
	t.check("past it", t.arena.tile_of(d.position).y < 18, "row %d" % t.arena.tile_of(d.position).y)


func test_not_blocked_by_a_water_troop(t) -> void:
	for kind in ["nessie", "mantisshrimp"]:
		for team in 2:
			await t.restart()
			_board(t)
			var b: Node = _land(t, kind, team, 3, 19)
			b.speed = 0.0
			b.dmg = 0.0
			var d: Node = _land(t, "dolphin", 0, 3, 23)
			await t.seconds(7.0)
			t.check("past a standing %s of team %d" % [kind, team], t.arena.tile_of(d.position).y < 18)
			t.equal("which is not pushed along", t.arena.tile_of(b.position).y, 19)


func test_dolphins_pass_each_other_head_on(t) -> void:
	_board(t)
	var a: Node = _land(t, "dolphin", 0, 3, 23)
	var b: Node = _land(t, "dolphin", 1, 3, 17)
	await t.seconds(7.0)
	t.check("ours up the channel", t.arena.tile_of(a.position).y < 18, "row %d" % t.arena.tile_of(a.position).y)
	t.check("theirs down it", t.arena.tile_of(b.position).y > 20, "row %d" % t.arena.tile_of(b.position).y)


func test_two_dolphins_both_get_hits_in(t) -> void:
	_board(t)
	_fell(t, 1, true)
	var a: Node = _land(t, "dolphin", 0, 3, 11)
	var b: Node = _land(t, "dolphin", 0, 3, 12.2)
	var crown: Node = t.arena.crown_tower(1)
	crown.max_hp = 100000.0
	crown.hp = 100000.0
	await t.seconds(16.0)
	t.check("both in reach at the end of the stem", int(a.state) == int(DDUnit.S.ATTACK) and int(b.state) == int(DDUnit.S.ATTACK))


func test_nothing_puts_it_ashore(t) -> void:
	_board(t)
	var d: Node = _land(t, "dolphin", 0, 3, 20)
	await t.ticks(2)
	for to in [t.tile(6, 20), t.tile(1, 20), t.tile(8, 11)]:
		d.position = to
		t.check("set on land, still in the water", t.arena.terrain.swim_ok(d.position))


func test_cannot_ride_a_nessie(t) -> void:
	_board(t)
	_land(t, "nessie", 0, 3, 20)
	var d: Node = _land(t, "dolphin", 0, 3, 21)
	d.speed = 0.0
	await t.seconds(1.0)
	t.check("stays in the water", not bool(d.riding) and not bool(d.boarding))


## Buildings on the bank: hit if it can get at them, passed by if not, never
## waited under. (The spots a sweep of every bank tile found worth keeping.)
func test_never_stuck_under_a_building_on_the_bank(t) -> void:
	for spot in [["snowman", 2, 10], ["snowman", 5, 9], ["warren", 6, 9], ["warren", 7, 5]]:
		await t.restart()
		_board(t)
		_fell(t, 1, true)
		var tile := Vector2i(int(spot[1]), int(spot[2]))
		var b: Node = _land(t, String(spot[0]), 1, tile.x, tile.y)
		if String(spot[0]) == "warren":
			b.position = DDBoard.footprint_layout(tile, [2, 2])["center"]
			b.summon_cfg = {}
		b.lifetime = 0.0
		b.max_hp = 100000.0
		b.hp = 100000.0
		_land(t, "dolphin", 0, 3, 13)
		var crown: Node = t.arena.crown_tower(1)
		var ok := false
		for i in 1300:
			await t.ticks(1)
			if float(b.hp) < 100000.0 or float(crown.hp) < 250.0 or float(_side(t, 1, false).hp) < 250.0:
				ok = true
				break
		t.check("%s at %s" % [spot[0], str(tile)], ok)
