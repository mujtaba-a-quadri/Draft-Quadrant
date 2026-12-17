extends RefCounted
## The Shelled Nessie (card "nessie", scripts/ferry.gd): a water troop with a
## beam, whose back takes one friendly ground troop that takes her damage.


## Both halves channels: water in columns 3 and 14, and the river (rows 14-15).
func _board(t) -> void:
	t.arena.ability = ["shiesty", "shiesty"]
	t.arena.apply_terrain()
	# no tower fire in the sums
	for tw in t.arena.towers:
		tw.dmg = 0.0


func _land(t, kind: String, team: int, col: float, row: float) -> Node:
	var u: Node = t.spawn(kind, team, col, row)
	u.position = t.tile(col, row)
	u.deploy_timer = 0.0
	u.dropping = false
	t.arena.roster_ver += 1
	return u


## A Nessie in team 0's left channel with `kind` already on her back.
func _ridden(t, kind: String) -> Array:
	var n: Node = _land(t, "nessie", 0, 3, 20)
	var u: Node = _land(t, kind, 0, 4, 20)
	await t.seconds(0.75)
	t.check("%s is aboard" % kind, bool(u.riding), "state %d" % int(u.state))
	return [n, u]


## An enemy that stands still and does nothing.
func _dummy(t, col: float, row: float) -> Node:
	var e: Node = _land(t, "troll", 1, col, row)
	e.speed = 0.0
	e.dmg = 0.0
	e.max_hp = 100000.0
	e.hp = 100000.0
	return e


func test_is_a_card(t) -> void:
	t.check("dealt", DDCard.ORDER.has("nessie"))
	t.check("swims", bool(DDCard.get_card("nessie")["swims"]))
	t.equal("three attack rows", DDCardFace.attacks_of("nessie").size(), 3)
	var ride: Dictionary = DDCard.get_card("nessie")["ride"]
	var beam: float = float(DDCard.get_card("nessie")["dmg"])
	var fl: Dictionary = ride["flippers"]
	t.check("flippers hit for less", float(fl["dmg"]) < beam)
	t.check("and for less per second", float(fl["dmg"]) / float(fl["interval"]) < beam / float(DDCard.get_card("nessie")["interval"]))


func test_played_on_water_only(t) -> void:
	_board(t)
	t.check("not on land", not t.arena.can_deploy(0, "nessie", t.tile(8, 22)))
	t.check("in a channel", t.arena.can_deploy(0, "nessie", t.tile(3, 22)))
	t.set_hand(0, ["nessie"])
	t.play(0, 0, 3, 22)
	t.equal("the real deploy puts one down", t.units_of("nessie", 0).size(), 1)


func test_flood_is_water_too(t) -> void:
	t.arena.ability = ["tentacle", "shiesty"]
	t.arena.apply_terrain()
	t.check("in the flood", t.arena.can_deploy(0, "nessie", t.tile(8, 22)))


func test_swims_channel_river_channel(t) -> void:
	_board(t)
	var n: Node = _land(t, "nessie", 0, 3, 23)
	var dry := 0
	var rivered := false
	var crossed := false
	for i in 1800:
		await t.ticks(1)
		if not t.arena.terrain.swim_ok(n.position):
			dry += 1
		var row: int = t.arena.tile_of(n.position).y
		rivered = rivered or row == 14 or row == 15
		crossed = crossed or row < 14
	t.equal("never ashore in 30 s", dry, 0)
	t.check("through the river", rivered)
	t.check("up the enemy's channel", crossed)


func test_no_shove_puts_her_ashore(t) -> void:
	_board(t)
	var n: Node = _land(t, "nessie", 0, 3, 20)
	await t.ticks(2)
	var dry := 0
	for dir in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT, Vector2(1, 1), Vector2(-1, -1)]:
		for stun in [0.0, 0.5]:
			n.apply_impulse(dir, 2.0, 0.2)
			n.stunned = stun
			for i in 20:
				await t.ticks(1)
				if not t.arena.terrain.swim_ok(n.position):
					dry += 1
	t.equal("still afloat after twelve shoves", dry, 0)


func test_no_grab_or_pull_drags_her_ashore(t) -> void:
	_board(t)
	var n: Node = _land(t, "nessie", 0, 3, 20)
	await t.ticks(2)
	for to in [t.tile(6, 20), t.tile(1, 20), t.tile(8, 11)]:
		n.position = to
		t.check("set on land, still in the water", t.arena.terrain.swim_ok(n.position))


func test_plain_board_still_works(t) -> void:
	t.arena.terrain.setup(t.arena, ["plain", "plain"])
	var n: Node = _land(t, "nessie", 0, 8, 22)
	var m: Node = _land(t, "militia", 0, 9, 22)
	t.check("walks, like the shrimps", not bool(n.swimmer))
	await t.seconds(0.8)
	t.check("and carries", bool(m.riding))


func test_elite_puts_the_rider_ashore(t) -> void:
	_board(t)
	var pair: Array = await _ridden(t, "militia")
	# (the Matriarch: she sits back on the dry half; the Kraken's arms can be
	# fought from the river)
	t.arena.start_spider_encounter()
	pair[1].max_hp = 100000.0
	pair[1].hp = 100000.0
	var left := false
	for i in 1800:
		await t.ticks(1)
		if not is_instance_valid(pair[1]) or bool(pair[1].dead):
			break
		if not bool(pair[1].riding):
			left = true
			break
	t.check("off at the dry half's bank", left)


func test_no_bounce_at_the_end_of_the_water(t) -> void:
	_board(t)
	t.arena.terrain.setup(t.arena, ["channel", "plain"])
	for tw in t.arena.towers.duplicate():
		if int(tw.team) == 1 and not bool(tw.crown):
			tw.take_damage(99999.0, tw.position)
	var crown: Node = t.arena.crown_tower(1)
	var end: Vector2i = t.arena.terrain.nearest_swim_tile(crown.position)
	var n: Node = _land(t, "nessie", 0, end.x, end.y)
	n.target = crown
	n.speed = 0.0
	var m: Node = _land(t, "militia", 0, end.x, end.y - 1.0)
	m.speed = 0.0
	await t.seconds(0.2)
	t.check("a melee troop is not taken on", not bool(m.boarding) and not bool(m.riding))


func test_not_jammed_by_a_building_played_after_her(t) -> void:
	_board(t)
	var n: Node = _land(t, "nessie", 0, 3, 22)
	_land(t, "snowman", 0, 3, 19)
	await t.seconds(8.0)
	t.check("past her own snowman", t.arena.tile_of(n.position).y < 19, "row %d" % t.arena.tile_of(n.position).y)


func test_beam_hits_at_range_and_air(t) -> void:
	_board(t)
	var n: Node = _land(t, "nessie", 0, 3, 20)
	n.speed = 0.0
	var e: Node = _dummy(t, 7, 20)
	e.flying = true
	await t.ticks(3)
	t.near("one beam", 100000.0 - float(e.hp), 18.0)
	t.check("drawn as a beam", float(n.beam_t) > 0.0)
	t.equal("light blue, not the team's", n.beam_color, Color(0.55, 0.86, 1.0))


func test_boards_inside_the_radius(t) -> void:
	_board(t)
	var n: Node = _land(t, "nessie", 0, 3, 20)
	var m: Node = _land(t, "militia", 0, 4.4, 20)
	m.speed = 0.0
	n.speed = 0.0
	await t.ticks(1)
	t.check("1.4 tiles: jumps", bool(m.boarding))


func test_not_outside_the_radius(t) -> void:
	_board(t)
	var n: Node = _land(t, "nessie", 0, 3, 20)
	var m: Node = _land(t, "militia", 0, 4.7, 20)
	m.speed = 0.0
	n.speed = 0.0
	await t.seconds(1.0)
	t.check("1.7 tiles: stays", not bool(m.boarding) and not bool(m.riding))


func test_the_jump_is_an_arc_with_a_turn(t) -> void:
	_board(t)
	var n: Node = _land(t, "nessie", 0, 3, 20)
	var m: Node = _land(t, "militia", 0, 4, 20)
	n.speed = 0.0
	m.speed = 0.0
	var y0: float = m.position.y
	await t.ticks(18)
	t.check("in the air", bool(m.boarding) and y0 - m.position.y > float(t.arena.TILE), "rose %.1f px" % (y0 - m.position.y))
	t.check("turning over", absf(float(m.rotation)) > 1.0)
	var hp0: float = m.hp
	m.take_damage(20.0, m.position)
	t.near("untouchable up there", float(m.hp), hp0)
	await t.ticks(25)
	t.check("landed on her", bool(m.riding) and not bool(m.held) and not bool(m.invincible))
	t.near("upright", float(m.rotation), 0.0)
	t.equal("exactly where she is", m.position, n.position)
	t.check("drawn up on the shell", float(m.seat_lift) > 0.0)


func test_a_wide_body_boards_on_contact(t) -> void:
	_board(t)
	var n: Node = _land(t, "nessie", 0, 3, 20)
	var d: Node = _land(t, "dragon", 0, 4.4, 20)
	await t.seconds(1.2)
	t.check("the Dragon rides", bool(d.riding))
	t.check("on her", d.position == n.position)


func test_thorns_kill_the_rider_mid_slap(t) -> void:
	_board(t)
	var pair: Array = await _ridden(t, "militia")
	var n: Node = pair[0]
	pair[1].hp = 1.0
	pair[1].dmg = 0.0
	var h: Node = _land(t, "hedgehog", 1, 4, t.arena.tile_of(n.position).y)
	h.position = n.position + Vector2(1.0, 0.0) * float(t.arena.TILE)
	h.curled = true
	h.hp = 500.0
	n.target = h
	n.atk_cd = 0.0
	n._attack()
	t.check("the thorns killed the rider", bool(pair[1].dead))
	await t.ticks(3)
	t.check("beam back, no crash", bool(n.beam))


func test_who_may_not_ride(t) -> void:
	_board(t)
	var n: Node = _land(t, "nessie", 0, 3, 20)
	n.speed = 0.0
	var others: Array = [_land(t, "militia", 1, 4, 20), _land(t, "snowman", 0, 4, 21), _land(t, "honeycreeper", 0, 4, 19),
		_land(t, "shrimp", 0, 3, 19), _land(t, "nessie", 0, 3, 21), _land(t, "ballista", 0, 4, 20)]
	await t.seconds(0.5)
	for u in others:
		if is_instance_valid(u):
			t.check("%s does not board" % String(u.kind), not bool(u.boarding) and not bool(u.riding))


func test_one_at_a_time_and_the_next_follows(t) -> void:
	_board(t)
	var n: Node = _land(t, "nessie", 0, 3, 20)
	var a: Node = _land(t, "militia", 0, 4, 20)
	var b: Node = _land(t, "militia", 0, 4.2, 20.3)
	n.speed = 0.0
	b.speed = 0.0
	await t.seconds(1.0)
	t.check("the nearer rides", bool(a.riding))
	t.check("the other waits", not bool(b.riding) and not bool(b.boarding))
	n.take_damage(500.0, n.position)
	t.check("the rider died", bool(a.dead))
	t.near("nothing carried over", float(n.hp), 220.0)
	await t.seconds(0.8)
	t.check("the next climbs on", bool(b.riding))


func test_rider_takes_every_kind_of_damage(t) -> void:
	_board(t)
	var pair: Array = await _ridden(t, "hero")
	var n: Node = pair[0]
	var h: Node = pair[1]
	var hp0: float = h.hp
	n.take_damage(20.0, n.position + Vector2(40, 0))
	t.near("a hit", float(h.hp), hp0 - 20.0)
	t.arena.damage_at_point(n.position, 2.0, 10.0, 1)
	t.near("a splash lands once", float(h.hp), hp0 - 30.0)
	n.apply_burn(20.0)
	await t.seconds(1.1)
	t.check("a burn tick", float(h.hp) < hp0 - 30.0)
	var hp1: float = h.hp
	n.infect_drone(1)
	await t.seconds(1.1)
	t.check("the drone's bite", float(h.hp) < hp1)
	t.check("which the drone still tallies", float(n.drone_dealt) > 0.0)
	t.near("Nessie is untouched", float(n.hp), 220.0)


func test_armor_applies_once(t) -> void:
	_board(t)
	var pair: Array = await _ridden(t, "hero")
	t.arena.armor = [3.0, 0.0]
	pair[0].take_damage(20.0, pair[0].position + Vector2(40, 0))
	t.near("20 less 3", float(pair[1].hp), 150.0 - 17.0)


func test_enemies_hit_her_not_the_rider(t) -> void:
	_board(t)
	var pair: Array = await _ridden(t, "hero")
	t.check("rider off the enemy's list", not t.arena.enemy_units(1).has(pair[1]))
	t.check("Nessie on it", t.arena.enemy_units(1).has(pair[0]))
	var e: Node = _land(t, "elf", 1, 6, t.arena.tile_of(pair[0].position).y)
	await t.seconds(2.0)
	t.check("the archer aims at her", e.target == pair[0])
	t.check("the hero bleeds", float(pair[1].hp) < 150.0)
	t.near("she does not", float(pair[0].hp), 220.0)


func test_melee_rider_means_flippers(t) -> void:
	_board(t)
	var pair: Array = await _ridden(t, "militia")
	var n: Node = pair[0]
	t.near("flipper damage", float(n.dmg), 9.0)
	t.near("flipper interval", float(n.interval), 1.0)
	t.check("melee reach", float(n.reach) <= 0.6)
	t.check("no beam, no air", not bool(n.beam) and not bool(n.hits_air))
	var e: Node = _dummy(t, 3, 16)
	var closest := INF
	var slapped := false
	for i in 300:
		await t.ticks(1)
		closest = minf(closest, t.arena.gap_between(n.position, e.position, n.radius_t, e.radius_t))
		slapped = slapped or float(n.flip_t) > 0.0
	t.check("she closes in", closest <= 0.6, "gap %.2f" % closest)
	t.check("and slaps", slapped)
	pair[1].hp = 1.0
	n.take_damage(5.0, n.position)
	t.near("rider gone: beam damage again", float(n.dmg), 18.0)
	t.near("beam reach again", float(n.reach), 4.5)
	t.check("beam and air again", bool(n.beam) and bool(n.hits_air))


func test_ranged_rider_keeps_the_beam(t) -> void:
	_board(t)
	var pair: Array = await _ridden(t, "elf")
	t.check("still a beam", bool(pair[0].beam))
	t.near("at range", float(pair[0].reach), 4.5)
	t.near("at full damage", float(pair[0].dmg), 18.0)


func test_upgraded_flippers_scale(t) -> void:
	_board(t)
	var n: Node = _land(t, "nessie", 0, 3, 20)
	n.apply_upgrade(1.25)
	_land(t, "militia", 0, 4, 20)
	await t.seconds(0.75)
	t.near("9 x 1.25", float(n.dmg), 11.25)


func test_melee_or_ranged_from_the_card(t) -> void:
	for k in ["militia", "hero", "troll", "gilgamesh", "lich", "dragon", "phalanx", "frog"]:
		t.check("%s is melee" % k, DDCard.is_melee(k))
	for k in ["elf", "neko", "fu", "beetle", "aphid", "chicken", "alchemist", "pen"]:
		t.check("%s is ranged" % k, not DDCard.is_melee(k))


func test_rider_stays_exactly_on_her(t) -> void:
	_board(t)
	var pair: Array = await _ridden(t, "hero")
	var off := 0
	for i in 600:
		if i == 200:
			pair[0].apply_impulse(Vector2(1, 0), 1.5, 0.3)
		await t.ticks(1)
		if bool(pair[1].riding) and pair[1].position != pair[0].position:
			off += 1
	t.equal("never adrift", off, 0)
	t.equal("no wading slow on the shell", int(pair[1].status), int(DDUnit.Status.NONE))


## Every troop that can ride, put on her back beside something to fight: it
## must either do damage from there or leave by a leap of its own.
func test_every_ground_troop_can_ride_and_fight(t) -> void:
	var tried := 0
	for k in DDCard.CARDS.keys():
		var d: Dictionary = DDCard.get_card(k)
		if String(d.get("type", "")) != "troop" or bool(d.get("flying_unit", false)) or bool(d.get("swims", false)):
			continue
		if bool(d.get("stationary", false)) or k in ["spider", "kraken", "krakenarm", "shiesty", "tentacle", "boulder"]:
			continue
		# he never rides (unit.can_board): cloaked, he only strikes from behind
		if d.has("cloak"):
			continue
		await t.restart()
		_board(t)
		var n: Node = _land(t, "nessie", 0, 3, 20)
		n.speed = 0.0
		var before: int = t.arena.units.size()
		t.arena.spawn_troop(k, 0, t.tile(4, 20), true)
		var u: Node = t.arena.units[before]
		if u.is_building() or bool(u.flying):
			continue
		u.position = t.tile(4, 20)
		u.deploy_timer = 0.0
		u.dropping = false
		await t.seconds(0.75)
		if not t.check("%s boards" % k, bool(u.riding)):
			continue
		tried += 1
		# her own hits out of the way, the target right against the shell
		n.dmg = 0.0
		var e: Node = _dummy(t, 4.2, 20)
		e.stationary = true
		e.is_b = bool(u.buildings_only) or not u.trail_cfg.is_empty()
		e.position = n.position + Vector2(1.2, 0.0) * float(t.arena.TILE)
		var fought := false
		for i in 360:
			await t.ticks(1)
			if float(e.hp) < 100000.0 or float(e.poison) > 0.0 or int(e.status) == int(DDUnit.Status.BURN):
				fought = true
				break
			# (or balls up, as the Obsidian Whelp does beside an enemy)
			if not is_instance_valid(u) or bool(u.dead) or not bool(u.riding) or bool(u.curled):
				fought = true
				break
		t.check("%s fights from the shell" % k, fought)
	t.check("the whole roster", tried >= 30, "tried %d" % tried)


func test_penny_leaps_off_to_dodge(t) -> void:
	_board(t)
	var pair: Array = await _ridden(t, "penny")
	var n: Node = pair[0]
	var p: Node = pair[1]
	n.speed = 0.0
	var e: Node = _dummy(t, 4, 20)
	e.position = n.position + Vector2(1.2, 0.0) * float(t.arena.TILE)
	var left := false
	for i in 240:
		await t.ticks(1)
		if not bool(p.riding):
			left = true
			break
	t.check("off the back", left)
	t.near("her own size again", float(p.radius_t), 0.51)
	await t.seconds(1.5)
	t.check("targetable after the leap", not bool(p.untargetable))


func test_alchemist_turning_gets_off(t) -> void:
	_board(t)
	var pair: Array = await _ridden(t, "alchemist")
	# a hit on her passes to the rider: 60 % of his max HP puts him under half,
	# whatever his HP is tuned to
	var hit: float = float(pair[1].max_hp) * 0.6
	pair[0].take_damage(hit, pair[0].position)
	t.check("off", not bool(pair[1].riding) and not bool(pair[1].untargetable))
	t.equal("and theirs", int(pair[1].team), 1)


func test_ammit_plucks_the_rider(t) -> void:
	_board(t)
	var pair: Array = await _ridden(t, "militia")
	var a: Node = _land(t, "ammit", 1, 4, t.arena.tile_of(pair[0].position).y)
	a.target = pair[0]
	a._attack()
	t.check("she has the militia", a.gulp_victim == pair[1])
	t.check("off the back", not bool(pair[1].riding))
	t.check("Nessie is not eaten", not bool(pair[0].held))
	t.check("and has her beam back", bool(pair[0].beam))


func test_a_wolf_rides_and_the_pack_hunts_on(t) -> void:
	_board(t)
	_land(t, "nessie", 0, 3, 20)
	t.arena.spawn_troop("wolves", 0, t.tile(5, 20))
	await t.seconds(2.0)
	var up := 0
	var leader_ok := true
	for w in t.units_of("wolves", 0):
		if bool(w.riding):
			up += 1
		elif w._pack_leader() != null and bool(w._pack_leader().riding):
			leader_ok = false
	t.equal("one wolf aboard", up, 1)
	t.check("the pack is led from the ground", leader_ok)


func test_death_mid_jump_lets_go(t) -> void:
	_board(t)
	var n: Node = _land(t, "nessie", 0, 3, 20)
	var m: Node = _land(t, "militia", 0, 4, 20)
	var from: Vector2 = m.position
	await t.ticks(1)
	from = m.board_from
	await t.ticks(10)
	n.take_damage(999.0, n.position)
	t.check("free", not bool(m.held) and not bool(m.boarding) and not bool(m.invincible) and not bool(m.untargetable))
	t.equal("back where it jumped", m.position, from)


func test_removed_without_dying_lets_go(t) -> void:
	_board(t)
	var pair: Array = await _ridden(t, "militia")
	# as the spider's trap does it
	pair[0].dead = true
	t.arena.unregister(pair[0])
	pair[0].queue_free()
	await t.ticks(3)
	t.check("the rider is a troop again", not bool(pair[1].riding) and not bool(pair[1].untargetable))


func test_rider_goes_ashore_where_the_water_ends(t) -> void:
	_board(t)
	# their half has no water at all, as an elite's
	t.arena.terrain.setup(t.arena, ["channel", "plain"])
	var n: Node = _land(t, "nessie", 0, 3, 17)
	var m: Node = _land(t, "militia", 0, 4, 17)
	await t.seconds(0.75)
	t.check("aboard", bool(m.riding))
	var ashore := false
	for i in 1500:
		await t.ticks(1)
		if not bool(m.riding) and not bool(m.boarding):
			ashore = true
			break
	t.check("hops off", ashore)
	t.check("onto dry ground", not t.arena.terrain.swim_ok(m.position))
	var hp0 := 0.0
	for tw in t.arena.towers:
		if int(tw.team) == 1:
			hp0 += float(tw.hp)
	await t.seconds(16.0)
	var hp1 := 0.0
	for tw in t.arena.towers:
		if int(tw.team) == 1:
			hp1 += float(tw.hp)
	t.check("their towers get attacked", hp1 < hp0)
	t.check("she stays in the water", t.arena.terrain.swim_ok(n.position))


func test_carries_a_melee_rider_to_the_commander(t) -> void:
	_board(t)
	for tw in t.arena.towers.duplicate():
		if int(tw.team) == 1 and not bool(tw.crown):
			tw.take_damage(99999.0, tw.position)
	var n: Node = _land(t, "nessie", 0, 3, 11)
	var m: Node = _land(t, "militia", 0, 4, 11)
	var crown: Node = t.arena.crown_tower(1)
	var hp0: float = crown.hp
	await t.seconds(20.0)
	t.check("still aboard", bool(m.riding))
	t.check("the commander gets slapped, by water", float(crown.hp) < hp0 and t.arena.terrain.swim_ok(n.position))
