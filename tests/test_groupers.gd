extends RefCounted
## The Groupers (card "groupers"): six small melee water troops.


func _board(t, a0: String = "shiesty", a1: String = "shiesty") -> void:
	t.arena.ability = [a0, a1]
	t.arena.apply_terrain()
	for tw in t.arena.towers:
		tw.dmg = 0.0


func _shoal(t, team: int, col: float, row: float) -> Array:
	var before: int = t.arena.units.size()
	t.arena.spawn_troop("groupers", team, t.tile(col, row))
	var out: Array = []
	for i in range(before, t.arena.units.size()):
		var u: Node = t.arena.units[i]
		u.deploy_timer = 0.0
		u.dropping = false
		out.append(u)
	t.arena.roster_ver += 1
	return out


func _fell(t, team: int, left: bool) -> void:
	for tw in t.arena.towers:
		if int(tw.team) == team and not bool(tw.crown) and (t.arena.col_f(tw.position) < 9.0) == left:
			tw.take_damage(99999.0, tw.position)


func test_is_a_card(t) -> void:
	var d: Dictionary = DDCard.get_card("groupers")
	t.check("dealt", DDCard.ORDER.has("groupers"))
	t.equal("costs 3", int(d["cost"]), 3)
	t.equal("Aquatic", String(d["tribe"]), "Aquatic")
	t.equal("six", (d["swarm_offsets"] as Array).size(), 6)
	t.check("small", float(d["radius"]) <= 0.3)
	t.check("melee", DDCard.is_melee("groupers"))
	t.equal("one melee row", String(DDCardFace.attacks_of("groupers")[0][0]), "melee")


func test_played_on_water_only(t) -> void:
	_board(t)
	t.check("not on land", not t.arena.can_deploy(0, "groupers", t.tile(8, 22)))
	t.set_hand(0, ["groupers"])
	t.play(0, 0, 3, 22)
	t.equal("the real deploy puts six down", t.units_of("groupers", 0).size(), 6)


func test_upgraded_all_six(t) -> void:
	_board(t)
	t.set_hand(0, ["groupers"])
	t.arena.upgraded_ids[0][int(t.arena.hand_ids[0][0])] = true
	t.play(0, 0, 3, 22)
	for g in t.units_of("groupers", 0):
		t.equal("HP", float(g.max_hp), 32.5)
		t.equal("damage", float(g.dmg), 7.5)


## Every tile they can land on, every kind of half, both sides.
func test_all_six_land_in_water_and_apart(t) -> void:
	for setup in [["shiesty", "shiesty", false], ["tentacle", "tentacle", false], ["shiesty", "shiesty", true]]:
		await t.restart()
		_board(t, setup[0], setup[1])
		if setup[2]:
			for team in 2:
				for left in [true, false]:
					_fell(t, team, left)
		var bad: Array = []
		for tile in t.arena.terrain.swim_tiles.keys():
			for team in 2:
				var six: Array = _shoal(t, team, tile.x, tile.y)
				for i in six.size():
					if not t.arena.terrain.swim_ok(six[i].position):
						bad.append("dry from %s" % str(tile))
					for j in range(i + 1, six.size()):
						if six[i].position.distance_to(six[j].position) < 1.0:
							bad.append("stacked from %s" % str(tile))
				for g in six:
					t.arena.unregister(g)
					g.free()
		t.equal("every landing (%s)" % str(setup), bad, [])


func test_six_bite_a_side_tower_from_its_channel(t) -> void:
	for team in 2:
		for col in [3, 14]:
			await t.restart()
			_board(t)
			var six: Array = _shoal(t, team, col, 14 if team == 0 else 15)
			var bit := {}
			for i in 900:
				await t.ticks(1)
				for tw in t.arena.towers:
					tw.hp = tw.max_hp
				for g in six:
					if int(g.state) == int(DDUnit.S.ATTACK):
						bit[g] = true
				if bit.size() == 6:
					break
			t.equal("team %d, column %d: all six" % [team, col], bit.size(), 6)


func test_six_bite_the_commander_from_a_ruins_channel(t) -> void:
	for way in [[1, true], [1, false], [0, true], [0, false]]:
		var team: int = way[0]
		var left: bool = way[1]
		await t.restart()
		_board(t)
		_fell(t, team, left)
		var six: Array = _shoal(t, 1 - team, 3 if left else 14, 8 if team == 1 else 21)
		var crown: Node = t.arena.crown_tower(team)
		var bit := {}
		for i in 1200:
			await t.ticks(1)
			crown.hp = crown.max_hp
			for g in six:
				if int(g.state) == int(DDUnit.S.ATTACK) and g.target == crown:
					bit[g] = true
			if bit.size() == 6:
				break
		t.equal("all six at the commander", bit.size(), 6)


func test_fight_a_troop_on_the_bank(t) -> void:
	_board(t)
	_shoal(t, 0, 3, 20)
	var e: Node = t.spawn("troll", 1, 4, 18)
	e.position = t.tile(4, 18)
	e.deploy_timer = 0.0
	e.dropping = false
	e.speed = 0.0
	e.dmg = 0.0
	t.arena.roster_ver += 1
	await t.seconds(4.0)
	t.check("bitten", float(e.hp) < 330.0)


func test_never_ashore(t) -> void:
	_board(t)
	var six: Array = _shoal(t, 0, 3, 22)
	six.append_array(_shoal(t, 1, 3, 17))
	var dry := 0
	for i in 600:
		await t.ticks(1)
		for g in six:
			if is_instance_valid(g) and not bool(g.dead) and not t.arena.terrain.swim_ok(g.position):
				dry += 1
	t.equal("two shoals fighting in a channel: none ashore", dry, 0)
