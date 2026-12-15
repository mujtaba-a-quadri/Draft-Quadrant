extends RefCounted
## The halves' water (scripts/terrain.gd): the Celestial Jelly's half is flooded
## (an island along the river, a pier to each side tower, in line with the
## bridges; a fallen side tower gets a bridge on to the commander); every other
## commander's half has a channel down each flank. Ground troops wade the flood
## slowed, which puts a burn out; water troops keep to the water.


## Team 0 the goblin (channels), team 1 the jelly (flood).
func _board(t) -> void:
	t.arena.ability = ["shiesty", "tentacle"]
	t.arena.apply_terrain()


func _side_cols(t, team: int) -> Array:
	var out: Array = []
	for tw in t.arena.towers:
		if is_instance_valid(tw) and int(tw.team) == team and not bool(tw.crown):
			out.append(snappedf(float(t.arena.col_f(tw.position)), 0.01))
	out.sort()
	return out


func test_styles_follow_the_commanders(t) -> void:
	_board(t)
	var tr = t.arena.terrain
	t.equal("the goblin's half has channels", String(tr.style[0]), "channel")
	t.equal("the jelly's half is flooded", String(tr.style[1]), "flood")
	t.equal("the goblin's side towers stay at 5 and 13", _side_cols(t, 0), [5.0, 13.0])
	t.equal("the jelly's side towers are in line with them", _side_cols(t, 1), [5.0, 13.0])


func test_flood_island_and_piers(t) -> void:
	_board(t)
	var tr = t.arena.terrain
	t.check("open flood water wades", tr.wading(t.tile(8, 4)))
	t.check("the island does not", not tr.wading(t.tile(8, 12)) and not tr.wading(t.tile(8, 13)))
	t.check("the island's last two tiles at each edge are water", tr.wading(t.tile(1, 12)) and tr.wading(t.tile(0, 13)) and tr.wading(t.tile(16, 12)) and tr.wading(t.tile(17, 13)))
	var pier: Vector2 = t.arena.tile_center(5.0, 9.5)
	t.check("the pier is dry", not tr.wading(pier) and tr.on_pier(pier))
	t.check("a tile beside the pier is water", tr.wading(t.arena.tile_center(6.2, 9.5)))
	t.check("the goblin's half does not wade", not tr.wading(t.tile(8, 22)))
	t.check("the island is not swimmable", not tr.swim_ok(t.tile(8, 12)))
	t.check("the flood and the river are", tr.swim_ok(t.tile(8, 4)) and tr.swim_ok(t.tile(8, 14)))


func test_channels_run_beside_each_side_tower(t) -> void:
	_board(t)
	var tr = t.arena.terrain
	for row in [16, 19, 23, 24]:
		t.check("col 3 row %d is channel" % row, tr.in_channel(t.tile(3, row)))
		t.check("col 14 row %d is channel" % row, tr.in_channel(t.tile(14, row)))
	t.check("the channel stops at the tower's back", not tr.in_channel(t.tile(3, 25)))
	t.check("the tower's own tiles are not channel", not tr.in_channel(t.tile(4, 23)))
	t.check("the middle is dry", not tr.swim_ok(t.tile(8, 20)))


func test_ground_troops_wade_slowly_but_not_in_a_channel(t) -> void:
	_board(t)
	var wader: Node = t.spawn("militia", 0, 8, 8)
	var dry: Node = t.spawn("militia", 1, 3, 20)
	wader.deploy_timer = 0.0
	dry.deploy_timer = 0.0
	await t.ticks(3)
	t.check("a troop in the flood is slowed", int(wader.status) == int(DDUnit.Status.SLOW), "status %d" % int(wader.status))
	t.near("by WADE_SLOW", float(wader.slow_amount), float(t.arena.WADE_SLOW))
	t.check("a troop in a channel is not", int(dry.status) == int(DDUnit.Status.NONE), "status %d" % int(dry.status))


func test_water_troops_go_in_the_water_only(t) -> void:
	_board(t)
	t.check("no shrimp on dry land", not t.arena.can_deploy(0, "shrimp", t.tile(8, 22)))
	t.check("a shrimp in a channel", t.arena.can_deploy(0, "shrimp", t.tile(3, 22)))
	t.check("a militia still goes on land", t.arena.can_deploy(0, "militia", t.tile(8, 22)))
	var s: Node = t.spawn("shrimp", 0, 3, 22)
	s.deploy_timer = 0.0
	t.check("the shrimp is a water troop", bool(s.swimmer))
	var dry_ticks := 0
	var start_row: int = t.arena.tile_of(s.position).y
	for i in 40:
		await t.ticks(15)
		if not is_instance_valid(s) or bool(s.dead):
			break
		if not t.arena.terrain.swim_ok(s.position):
			dry_ticks += 1
	t.equal("it never stood on land in 10 s", dry_ticks, 0)
	if is_instance_valid(s) and not bool(s.dead):
		t.check("and it swam forward", t.arena.tile_of(s.position).y < start_row - 3, "row %d" % t.arena.tile_of(s.position).y)


func test_a_swimmer_shoves_ground_troops_out_of_the_channel(t) -> void:
	_board(t)
	var m: Node = t.spawn("militia", 0, 3, 19)
	m.deploy_timer = 0.0
	# frozen where it stands, so only the shove can move it
	m.held = true
	m.position = t.arena.tile_center(3.5, 19.5)
	var s: Node = t.spawn("shrimp", 0, 3, 22)
	s.deploy_timer = 0.0
	await t.seconds(4.0)
	t.check("the militia is out of the channel", not t.arena.terrain.in_channel(m.position), "col %.2f" % t.arena.col_f(m.position))
	t.check("the shrimp swam past it", t.arena.tile_of(s.position).y < 19, "row %d" % t.arena.tile_of(s.position).y)


func test_ground_troops_stay_out_of_the_river(t) -> void:
	_board(t)
	var m: Node = t.spawn("militia", 0, 8, 16)
	m.deploy_timer = 0.0
	# walk it straight at the river, away from any bridge
	for i in 60:
		m._step_to(t.tile(8, 13), 1.0, 1.0 / 60.0)
	t.check("it stops at the bank", not t.arena.is_water(t.arena.tile_of(m.position)), "row %d" % t.arena.tile_of(m.position).y)


func test_plain_flag_keeps_the_old_board(t) -> void:
	t.arena.terrain.setup(t.arena, ["plain", "plain"])
	t.check("no water anywhere", not t.arena.terrain.active)
	t.check("shrimp walk on land again", t.arena.can_deploy(0, "shrimp", t.tile(8, 22)))


func test_wading_puts_out_a_burn(t) -> void:
	_board(t)
	var m: Node = t.spawn("militia", 0, 8, 22)
	m.deploy_timer = 0.0
	m.apply_burn(40.0)
	t.check("burning on dry land", int(m.status) == int(DDUnit.Status.BURN))
	m.position = t.tile(8, 8)
	await t.ticks(2)
	t.check("the flood puts it out and slows it", int(m.status) == int(DDUnit.Status.SLOW), "status %d" % int(m.status))
	t.near("no burn left", float(m.burn_stack), 0.0)


func test_a_fallen_jelly_tower_gets_a_bridge_to_the_commander(t) -> void:
	_board(t)
	var tr = t.arena.terrain
	var leg: Vector2 = t.arena.tile_center(7.0, 6.0)
	var corner: Vector2 = t.arena.tile_center(9.0, 6.0)
	var run: Vector2 = t.arena.tile_center(9.0, 4.6)
	t.check("no bridge while the tower stands", tr.wading(leg) and tr.wading(run))
	var side: Node = null
	for tw in t.arena.towers:
		if is_instance_valid(tw) and int(tw.team) == 1 and not bool(tw.crown) and t.arena.col_f(tw.position) < 9.0:
			side = tw
	side.take_damage(99999.0, side.position)
	await t.ticks(1)
	t.check("the tower fell", bool(side.dead))
	t.check("decking over the ruin", not tr.wading(t.arena.tile_center(5.6, 6.6)))
	t.check("along the tower's row", not tr.wading(leg) and tr.on_pier(leg))
	t.check("the turn", not tr.wading(corner))
	t.check("and on to the commander", not tr.wading(run))
	t.check("the water beside it is still water", tr.wading(t.arena.tile_center(7.0, 7.2)) and tr.wading(t.arena.tile_center(10.2, 5.0)))
	t.check("the other side's bridge is not there yet", tr.wading(t.arena.tile_center(11.0, 6.0)))
