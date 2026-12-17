extends RefCounted
## Holy-Moly Roly-Poly: a spell that goes where troops go, two rows further
## back; rolls in 3.5 tiles over 2 s (untargetable, splashable, 40 + a 1 s
## stun to everything near it once), uncurls to fight, rolls again once at
## half HP. And the HP bar marks. README "Holy-Moly Roly-Poly".


func _clear(t) -> void:
	await t.restart()
	t.arena.terrain.setup(t.arena, ["plain", "plain"])
	for tw in t.arena.towers:
		tw.dmg = 0.0


func _still(t, kind: String, team: int, col: float, row: float, hp: float = 1000.0) -> Node:
	var u: Node = t.arena.spawn_troop(kind, team, t.tile(col, row), true)
	u.position = t.tile(col, row)
	u.deploy_timer = 0.0
	u.dropping = false
	u.speed = 0.0
	u.dmg = 0.0
	u.max_hp = hp
	u.hp = hp
	t.arena.roster_ver += 1
	return u


## Played from the hand at (8, 24) by team 0: its body.
func _cast(t) -> Node:
	t.set_hand(0, ["rolypoly"])
	t.play(0, 0, 8, 24)
	return t.units_of("rolypoly", 0)[0]


## The row nearest the enemy `kind` may go down on in column `col`.
func _front_row(t, team: int, kind: String, col: int) -> int:
	var rows: Array = range(t.arena.GRID_H) if team == 0 else range(t.arena.GRID_H - 1, -1, -1)
	for row in rows:
		if t.arena.can_deploy(team, kind, t.tile(col, row)):
			return row
	return -1


func test_it_goes_two_rows_behind_a_troops_line(t) -> void:
	await _clear(t)
	for team in 2:
		var troop: int = _front_row(t, team, "militia", 8)
		var roly: int = _front_row(t, team, "rolypoly", 8)
		t.equal("team %d: two rows further back" % team, roly - troop, 2 if team == 0 else -2)
	t.check("not on the enemy's half", not t.arena.can_deploy(0, "rolypoly", t.tile(8, 5)))


func test_it_rolls_in_then_uncurls(t) -> void:
	await _clear(t)
	var r: Node = await _cast(t)
	var p0: Vector2 = r.position
	await t.ticks(1)
	t.check("rolling", bool(r.tumbling))
	t.check("nothing can target it", not t.arena.enemy_entities(1).has(r))
	t.check("but splash reaches it", t.arena.area_victims(1).has(r))
	await t.seconds(2.1)
	t.check("uncurled after 2 s", not bool(r.tumbling))
	t.check("targetable again", t.arena.enemy_entities(1).has(r))
	t.near("3.5 tiles", t.arena.tiles_between(p0, r.position), 3.5, 0.1)
	t.equal("straight towards the enemy: same column", t.arena.tile_of(r.position).x, t.arena.tile_of(p0).x)
	t.check("rows nearer the enemy", t.arena.tile_of(r.position).y < t.arena.tile_of(p0).y)


func test_the_roll_batters_and_stuns_once(t) -> void:
	await _clear(t)
	var m: Node = _still(t, "militia", 1, 8, 22.5)
	var r: Node = await _cast(t)
	var waited := 0
	while float(m.hp) >= 1000.0 and waited < 150:
		await t.ticks(1)
		waited += 1
	t.near("40 from the roll", 1000.0 - float(m.hp), 40.0)
	t.check("stunned about a second", float(m.stunned) > 0.9, "%.2f" % float(m.stunned))
	while bool(r.tumbling):
		await t.ticks(1)
	t.near("once per roll, though it rolled right through", 1000.0 - float(m.hp), 40.0)


func test_splash_finds_it_while_it_rolls(t) -> void:
	await _clear(t)
	var r: Node = await _cast(t)
	await t.ticks(10)
	var hp0: float = float(r.hp)
	t.arena.damage_at_point(r.position, 1.0, 25.0, 1)
	t.near("25 from a blast while rolling", hp0 - float(r.hp), 25.0)


func test_it_rolls_again_once_at_half_hp(t) -> void:
	await _clear(t)
	var r: Node = await _cast(t)
	while bool(r.tumbling):
		await t.ticks(1)
	t.near("the mark at half", float(r.hp_mark()), 0.5)
	t.arena.deal_damage(r, float(r.max_hp) * 0.55, r.position)
	t.check("curled up again under half", bool(r.tumbling) and bool(r.untargetable))
	t.near("its mark is gone", float(r.hp_mark()), -1.0)
	await t.seconds(2.1)
	t.check("uncurled again", not bool(r.tumbling))
	t.arena.deal_damage(r, float(r.max_hp) * 0.1, r.position)
	t.check("and no third roll", not bool(r.tumbling))


func test_hp_bar_marks(t) -> void:
	await _clear(t)
	var d: Node = _still(t, "dragon", 0, 4, 22, 420.0)
	var a: Node = _still(t, "alchemist", 0, 12, 22, 120.0)
	t.near("dragon: the chains burst at half", float(d.hp_mark()), 0.5)
	t.near("alchemist: turns at half", float(a.hp_mark()), 0.5)
	var m: Node = _still(t, "militia", 0, 8, 24)
	t.near("a plain troop has none", float(m.hp_mark()), -1.0)
