extends RefCounted
## A water troop stays on the board whatever moves it, and one that is off it
## anyway swims back.

const KINDS := ["shrimp", "mantisshrimp", "nessie", "dolphin"]


func _board(t, a0: String = "shiesty", a1: String = "shiesty") -> void:
	t.arena.ability = [a0, a1]
	t.arena.apply_terrain()
	for tw in t.arena.towers:
		tw.dmg = 0.0


func _on_board(t, u: Node) -> bool:
	return t.arena.valid_tile(t.arena.tile_of(u.position))


## Spawned exactly at `at` (tile space), not snapped to its tile's middle.
func _land(t, kind: String, at: Vector2, team: int = 0) -> Node:
	var world: Vector2 = t.arena.tile_center(at.x, at.y)
	var u: Node = t.arena.spawn_troop(kind, team, world, true)
	u.position = world
	u.deploy_timer = 0.0
	u.dropping = false
	u.max_hp = 1.0e6
	u.hp = 1.0e6
	t.arena.roster_ver += 1
	return u


## One tile's step in tile space, on screen.
func _dir(t, step: Vector2) -> Vector2:
	return t.arena.tile_center(step.x, step.y) - t.arena.tile_center(0.0, 0.0)


func test_recoil_never_kicks_it_off(t) -> void:
	var left: Array = []
	for end in [[16.5, -1.0], [1.5, 1.0]]:
		for k in 15:
			await t.restart()
			_board(t)
			var x: float = float(end[0]) - float(end[1]) * float(k) * 0.1
			var s: Node = _land(t, "shrimp", Vector2(x, 15.0))
			var e: Node = _land(t, "troll", Vector2(x + 3.0 * float(end[1]), 15.0), 1)
			e.speed = 0.0
			e.dmg = 0.0
			s.target = e
			for i in 30:
				await t.ticks(1)
				if not _on_board(t, s):
					left.append(x)
					break
	t.equal("on the board through every kick", left, [])


func test_a_shove_stops_at_the_edge(t) -> void:
	for kind in KINDS:
		for end in [[17.7, 1.0], [0.3, -1.0]]:
			await t.restart()
			_board(t)
			var s: Node = _land(t, kind, Vector2(float(end[0]), 15.0))
			s.speed = 0.0
			await t.ticks(1)
			s.apply_impulse(_dir(t, Vector2(float(end[1]), 0.0)), 2.0, 0.3)
			var off := 0
			for i in 25:
				await t.ticks(1)
				if not _on_board(t, s):
					off += 1
			t.equal("%s shoved at column %.1f" % [kind, float(end[0])], off, 0)


func test_a_shove_along_the_edge_slides(t) -> void:
	_board(t)
	var s: Node = _land(t, "shrimp", Vector2(17.8, 14.2))
	s.speed = 0.0
	await t.ticks(1)
	var row0: float = t.arena.terrain._xy(s.position).y
	s.apply_impulse(_dir(t, Vector2(1.0, 1.0)), 1.2, 0.2)
	await t.ticks(16)
	t.check("on the board", _on_board(t, s))
	t.check("and along it", t.arena.terrain._xy(s.position).y > row0 + 0.5)


func test_crowd_grab_and_pull_stop_at_the_edge(t) -> void:
	for kind in KINDS:
		await t.restart()
		_board(t)
		var s: Node = _land(t, kind, Vector2(17.7, 15.0))
		await t.ticks(1)
		# all three write the position outright
		s.position += _dir(t, Vector2(0.8, 0.0))
		t.check("%s set over the edge is back at once" % kind, _on_board(t, s))


func test_held_at_the_edge_before_its_first_tick(t) -> void:
	_board(t)
	var s: Node = t.arena.spawn_troop("shrimp", 0, t.tile(17, 15), true)
	s.position += _dir(t, Vector2(0.8, 0.0))
	t.check("a fresh one is held too", _on_board(t, s))


func test_on_land_the_edge_holds_too(t) -> void:
	_board(t)
	var s: Node = _land(t, "shrimp", Vector2(1.3, 22.0))
	await t.ticks(1)
	s.position += _dir(t, Vector2(-0.8, 0.0))
	t.check("ashore at the edge, still on the board", _on_board(t, s))


func test_swims_back_from_off_the_board(t) -> void:
	for kind in KINDS:
		for at in [Vector2(18.5, 15.5), Vector2(-0.5, 14.5), Vector2(17.5, 9.5), Vector2(0.5, 23.5)]:
			await t.restart()
			_board(t)
			var s: Node = _land(t, kind, at)
			# nothing in range: a shooter would first shoot from where it is
			s.reach = 0.2
			t.check("%s starts off at %s" % [kind, str(at)], not _on_board(t, s))
			var back := false
			for i in 360:
				await t.ticks(1)
				if _on_board(t, s):
					back = true
					break
			t.check("%s is back from %s" % [kind, str(at)], back)


## From every tile on and round the board, on every kind of half: it gets to
## water (walked by hand, so the whole sweep fits in one test).
func test_reaches_water_from_every_tile(t) -> void:
	for ab in [["shiesty", "shiesty"], ["tentacle", "tentacle"], ["tentacle", "shiesty"]]:
		await t.restart()
		_board(t, ab[0], ab[1])
		var stuck: Array = []
		for row in range(-1, 31):
			for col in range(-1, 19):
				var tile := Vector2i(col, row)
				if t.arena.terrain.swim_tiles.has(tile):
					continue
				var s: Node = _land(t, "shrimp", Vector2(float(col) + 0.5, float(row) + 0.5))
				var wet := false
				for i in 500:
					s._step_to(t.arena.tile_center(9.0, 15.0), 1.5, 1.0 / 20.0)
					if t.arena.terrain.swim_ok(s.position):
						wet = true
						break
				if not wet:
					stuck.append(tile)
				t.arena.unregister(s)
				s.free()
		t.equal("no tile strands it (%s)" % str(ab), stuck, [])
