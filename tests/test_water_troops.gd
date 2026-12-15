extends RefCounted
## Water troops in one-tile water: a building standing in a channel does not
## jam one, and a melee one (Mantis Shrimp, Nessie on her flippers) never waits
## at the bank under something it cannot reach.


func _board(t) -> void:
	t.arena.ability = ["shiesty", "shiesty"]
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


## `kind` is played, then a building of its own side in its channel.
func _passes(t, kind: String) -> void:
	for b in ["snowman", "warren", "anthill"]:
		await t.restart()
		_board(t)
		var u: Node = _land(t, kind, 0, 3, 22)
		var built: Node = t.spawn(b, 0, 3, 19)
		built.deploy_timer = 0.0
		var past := false
		for i in 720:
			await t.ticks(1)
			if t.arena.tile_of(u.position).y < 18:
				past = true
				break
		t.check("%s gets past a %s" % [kind, b], past, "row %d" % t.arena.tile_of(u.position).y)


func test_mantis_shrimp_passes_buildings(t) -> void:
	await _passes(t, "mantisshrimp")


func test_pistol_shrimp_passes_buildings(t) -> void:
	await _passes(t, "shrimp")


## A swimmer comes up team 0's channel past something harmless on the bank: it
## gets a blow in on it or gets on to a tower.
func _not_trapped(t, who: String, target: String, col: float, row: float) -> void:
	_board(t)
	var b: Node = _land(t, target, 0, col, row)
	if target == "warren":
		b.position = DDBoard.footprint_layout(Vector2i(int(col), int(row)), [2, 2])["center"]
		b.summon_cfg = {}
	var stood: Vector2 = b.position
	b.lifetime = 0.0
	b.speed = 0.0
	b.dmg = 0.0
	b.max_hp = 1.0e6
	b.hp = 1.0e6
	var d: Node = _land(t, "nessie" if who == "flippers" else who, 1, 3 if col < 9 else 14, 16)
	if who == "flippers":
		d.ferry._use_flippers(0.2)
	d.max_hp = 1.0e6
	d.hp = 1.0e6
	var ok := false
	for i in 1200:
		await t.ticks(1)
		b.position = stood
		if float(b.hp) < 1.0e6 - 0.5:
			ok = true
		for tw in t.arena.towers:
			if int(tw.team) == 0 and float(tw.hp) < 250.0:
				ok = true
		if ok:
			break
	t.check("%s is not held by a %s at %.1f, %.1f" % [who, target, col, row], ok,
		"stands at %s" % str(t.arena.tile_of(d.position)))


func test_mantis_shrimp_not_trapped_by_a_troop(t) -> void:
	await _not_trapped(t, "mantisshrimp", "militia", 5.4, 17.6)


func test_mantis_shrimp_not_trapped_by_a_troop_right_lane(t) -> void:
	await _not_trapped(t, "mantisshrimp", "militia", 16.4, 18.6)


func test_mantis_shrimp_not_trapped_by_a_warren(t) -> void:
	await _not_trapped(t, "mantisshrimp", "warren", 12, 21)


func test_flippers_not_trapped_by_a_building(t) -> void:
	await _not_trapped(t, "flippers", "snowman", 12, 18)


func test_flippers_not_trapped_left_lane(t) -> void:
	await _not_trapped(t, "flippers", "snowman", 1, 20)


func test_mantis_shrimp_still_hits_what_it_can_reach(t) -> void:
	_board(t)
	var m: Node = _land(t, "mantisshrimp", 1, 3, 17)
	var e: Node = _land(t, "militia", 0, 4, 19)
	e.speed = 0.0
	e.dmg = 0.0
	e.max_hp = 500.0
	e.hp = 500.0
	await t.seconds(5.0)
	t.check("the punch lands from the channel", float(e.hp) < 500.0, "state %d" % int(m.state))


func test_wind_up_not_lost_at_the_very_edge_of_reach(t) -> void:
	_board(t)
	var m: Node = _land(t, "mantisshrimp", 1, 3, 19)
	m.speed = 0.0
	# at the left edge of the channel, the target a hair inside its reach
	m.position = t.arena.tile_center(3.01, 19.5)
	var e: Node = _land(t, "militia", 0, 1, 19)
	e.speed = 0.0
	e.dmg = 0.0
	e.max_hp = 500.0
	e.hp = 500.0
	var off: float = float(m.radius_t) + float(e.radius_t) + float(m.reach) - 0.005
	e.position = t.arena.tile_center(3.01 - off, 19.5)
	m.target = e
	await t.seconds(2.0)
	t.check("punched", float(e.hp) < 500.0)


func test_ranged_swimmers_keep_the_tile_estimate(t) -> void:
	_board(t)
	t.check("Mantis Shrimp exact", bool(_land(t, "mantisshrimp", 0, 3, 22).exact_shore))
	t.check("Pistol Shrimp not", not bool(_land(t, "shrimp", 0, 14, 22).exact_shore))
	var n: Node = _land(t, "nessie", 0, 3, 18)
	t.check("Nessie's beam not", not bool(n.exact_shore))
	n.ferry._use_flippers(0.6)
	t.check("her flippers exact", bool(n.exact_shore))
	n.ferry.released()
	t.check("and back with the beam", not bool(n.exact_shore))


## wet_point only looks at the few tiles that can be nearest from a point's
## tile; it must still give the nearest of all of them.
func test_wet_point_is_the_true_nearest(t) -> void:
	for ab in [["shiesty", "shiesty"], ["tentacle", "shiesty"]]:
		await t.restart()
		t.arena.ability = ab
		t.arena.apply_terrain()
		for round_i in 2:
			if round_i == 1:
				for tw in t.arena.towers:
					if not bool(tw.crown) and t.arena.col_f(tw.position) < 9.0:
						tw.take_damage(99999.0, tw.position)
			var tr = t.arena.terrain
			var worst := 0.0
			for ix in 80:
				for iy in 110:
					var p := Vector2(0.03 + float(ix) * 0.223, 0.05 + float(iy) * 0.271)
					var world: Vector2 = t.arena.tile_center(p.x, p.y)
					if not t.arena.valid_tile(t.arena.tile_of(world)) or tr.swim_ok(world):
						continue
					var best := INF
					for s in tr.swim_tiles:
						var lo := Vector2(s) + Vector2(0.02, 0.02)
						best = minf(best, p.distance_to(p.clamp(lo, lo + Vector2(0.96, 0.96))))
					worst = maxf(worst, absf(t.arena.tiles_between(world, tr.wet_point(world)) - best))
			t.check("nearest everywhere (%s, fallen %d)" % [str(ab), round_i], worst < 0.002, "off by %f" % worst)
