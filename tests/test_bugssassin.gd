extends RefCounted
## Bugssassin: lands cloaked (untargetable), works round behind a troop and
## strikes out of the cloak for double from behind; seen, plain hits; cloaks
## again 2 s after his last strike. README "Bugssassin".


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


## A militia (team 1) at row 22 looking down the board at a dummy of ours at
## row 26, and the Bugssassin dropped in front of it at row 24.
func _scene(t) -> Array:
	await _clear(t)
	var m: Node = _still(t, "militia", 1, 8, 22)
	var dummy: Node = _still(t, "troll", 0, 8, 26)
	m.target = dummy
	var b: Node = t.arena.spawn_troop("bugssassin", 0, t.tile(8, 24), true)
	b.position = t.tile(8, 24)
	b.deploy_timer = 0.0
	b.dropping = false
	return [b, m, dummy]


func test_he_lands_cloaked_and_cannot_be_targeted(t) -> void:
	var s: Array = await _scene(t)
	var b: Node = s[0]
	await t.ticks(2)
	t.check("cloaked", bool(b.cloaked))
	t.check("untargetable", bool(b.untargetable))
	t.check("not in the enemy's list", not t.arena.enemy_entities(1).has(b))
	t.check("not in the enemy's troop list", not t.arena.enemy_units(1).has(b))


func test_the_ambush_comes_from_behind_for_double(t) -> void:
	var s: Array = await _scene(t)
	var b: Node = s[0]
	var m: Node = s[1]
	var hp0: float = float(m.hp)
	var waited := 0
	while float(m.hp) >= hp0 and waited < 600:
		m.target = s[2]
		await t.ticks(1)
		waited += 1
	t.check("he struck within 10 s", float(m.hp) < hp0)
	var fwd: Vector2 = (s[2].position - m.position).normalized()
	var off: Vector2 = (b.position - m.position).normalized()
	t.check("from behind (over 110 degrees off its facing)", off.dot(fwd) <= -0.34, "dot %.2f" % off.dot(fwd))
	t.near("for double: 72", hp0 - float(m.hp), 72.0)
	t.check("and now he is seen", not bool(b.cloaked) and not bool(b.untargetable))
	t.check("in the enemy's list again", t.arena.enemy_entities(1).has(b))


func test_seen_he_hits_plainly_and_cloaks_again_after_2s(t) -> void:
	var s: Array = await _scene(t)
	var b: Node = s[0]
	var m: Node = s[1]
	var hp0: float = float(m.hp)
	var waited := 0
	while float(m.hp) >= hp0 and waited < 600:
		m.target = s[2]
		await t.ticks(1)
		waited += 1
	var after_ambush: float = float(m.hp)
	# 2.5 s of fighting: two more strikes, and he stays seen throughout
	var seen_all_along := true
	for _i in 150:
		m.target = s[2]
		await t.ticks(1)
		seen_all_along = seen_all_along and not bool(b.cloaked)
	var lost: float = after_ambush - float(m.hp)
	t.check("plain hits of 36 after it", lost >= 36.0 and is_equal_approx(fmod(lost, 36.0), 0.0), "lost %.1f" % lost)
	t.check("fighting, he stays seen", seen_all_along)
	# the militia goes: nothing to strike
	m.dead = true
	t.arena.unregister(m)
	m.queue_free()
	# timed from his last strike, which was cloak_idle s ago
	var since: float = float(b.cloak_idle)
	await t.seconds(1.9 - since)
	t.check("still seen 1.9 s after his last strike", not bool(b.cloaked))
	await t.seconds(0.2)
	t.check("cloaked again by 2.1 s", bool(b.cloaked) and bool(b.untargetable))


## A cloaked Bugssassin of ours, held still at (8, 24), and his HP.
func _cloaked(t) -> Node:
	var s: Array = await _scene(t)
	var b: Node = s[0]
	b.speed = 0.0
	b.max_hp = 1000.0
	b.hp = 1000.0
	# the militia out of the way: nothing for him to ambush
	s[1].dead = true
	t.arena.unregister(s[1])
	s[1].queue_free()
	await t.ticks(2)
	return b


func test_a_blast_still_reaches_him_cloaked(t) -> void:
	var b: Node = await _cloaked(t)
	t.arena.damage_at_point(b.position, 1.0, 30.0, 1)
	t.near("30 from a blast centred on him", 1000.0 - float(b.hp), 30.0)
	t.check("still cloaked", bool(b.cloaked) and bool(b.untargetable))


func test_an_enemy_fireball_hits_him_cloaked(t) -> void:
	var b: Node = await _cloaked(t)
	t.set_hand(1, ["fireball"])
	t.play(1, 0, 8, 24)
	await t.seconds(2.5)
	t.check("the fireball hurt him", float(b.hp) < 1000.0, "hp %.1f" % float(b.hp))


func test_a_troops_splash_hits_him_cloaked(t) -> void:
	var b: Node = await _cloaked(t)
	# an alchemist throws its splash potion at the dummy right beside him
	var dummy: Node = _still(t, "troll", 0, 8.6, 24)
	var al: Node = _still(t, "alchemist", 1, 8.6, 21.5)
	al.dmg = 45.0
	al.target = dummy
	var waited := 0
	while float(b.hp) >= 1000.0 and waited < 360:
		al.target = dummy
		await t.ticks(1)
		waited += 1
	t.check("the potion's splash hurt him", float(b.hp) < 1000.0, "hp %.1f" % float(b.hp))


func test_an_enemy_firebolt_can_target_him_cloaked(t) -> void:
	var b: Node = await _cloaked(t)
	t.arena.set_view_mode(1)
	t.set_hand(1, ["firebolt"])
	t.arena.pick_card(1, 0)
	t.check("the firebolt locks on to him", t.arena.aim_lock(b.position) == b)
	t.arena.clear_selection()
	t.play(1, 0, 8, 24)
	await t.seconds(2.0)
	t.check("and it lands on him", float(b.hp) < 1000.0 or int(b.status) == int(DDUnit.Status.BURN), "hp %.1f" % float(b.hp))
