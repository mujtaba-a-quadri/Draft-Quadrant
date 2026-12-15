extends RefCounted
## Penny and a flyer that is out of her sight (unit._tick_penny_air): she drops
## it for something else in the same tick, or keeps walking at it when the
## enemy's Book of Insults sends her there.


func _land(t, kind: String, team: int, col: float, row: float) -> Node:
	# one body, even of a flock card
	var u: Node = t.arena.spawn_troop(kind, team, t.tile(col, row), true)
	u.position = t.tile(col, row)
	u.deploy_timer = 0.0
	u.dropping = false
	t.arena.roster_ver += 1
	return u


## A flyer out of her sight that stays where it is.
func _far_flyer(t) -> Node:
	var f: Node = _land(t, "honeycreeper", 1, 8, 4)
	f.speed = 0.0
	return f


func test_drops_a_flyer_out_of_sight_mid_cooldown(t) -> void:
	var p: Node = _land(t, "penny", 0, 8, 26)
	var f: Node = _far_flyer(t)
	p.target = f
	p.atk_cd = 1.0
	var from: Vector2 = p.position
	await t.ticks(1)
	t.check("after a tower at once", p.target != null and p.target.is_tower())
	t.check("and walking that same tick", p.position != from)


func test_drops_a_flyer_out_of_sight_ready(t) -> void:
	var p: Node = _land(t, "penny", 0, 8, 26)
	var f: Node = _far_flyer(t)
	p.target = f
	p.atk_cd = 0.0
	await t.ticks(1)
	t.check("not the flyer", p.target != f)


func test_drops_it_for_a_troop_in_sight(t) -> void:
	var p: Node = _land(t, "penny", 0, 8, 26)
	var f: Node = _far_flyer(t)
	var m: Node = _land(t, "militia", 1, 8, 23)
	m.speed = 0.0
	p.target = f
	p.atk_cd = 1.0
	await t.ticks(1)
	t.equal("the militia", p.target, m)


func test_no_swipe_from_afar_on_the_tick_it_swaps(t) -> void:
	var p: Node = _land(t, "penny", 0, 8, 26)
	var f: Node = _land(t, "honeycreeper", 1, 8, 26.3)
	f.speed = 0.0
	f.dmg = 0.0
	# right beside her but already spoken for, so she lets it go
	f.incoming = 999.0
	var m: Node = _land(t, "militia", 1, 8, 22)
	m.speed = 0.0
	p.target = f
	p.atk_cd = 0.0
	await t.ticks(1)
	t.near("the militia 4 tiles off is untouched", float(m.hp), 80.0)
	t.near("and no swipe at the flyer", float(f.hp), 10.0)


func test_book_of_insults_walks_her_at_the_flyer(t) -> void:
	t.arena.relics = [[], ["insults"]]
	var p: Node = _land(t, "penny", 0, 8, 26)
	var f: Node = _far_flyer(t)
	var from: float = t.arena.tiles_between(p.position, f.position)
	await t.seconds(1.0)
	t.equal("she is after it", p.target, f)
	t.check("and gets nearer", t.arena.tiles_between(p.position, f.position) < from - 1.0)


func test_still_leaps_at_a_flyer_in_sight(t) -> void:
	_land(t, "penny", 0, 8, 22)
	var f: Node = _land(t, "honeycreeper", 1, 8, 19)
	f.speed = 0.0
	f.dmg = 0.0
	f.max_hp = 500.0
	f.hp = 500.0
	await t.seconds(1.5)
	t.check("the leap lands", float(f.hp) <= 480.0, "hp %.1f" % float(f.hp))
