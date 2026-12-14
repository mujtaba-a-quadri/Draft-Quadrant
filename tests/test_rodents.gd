extends RefCounted
## The Rodent Gang: 1 cost, draws a card, lands a rat in front and two mice
## behind it; a tower arrow kills a mouse in one and the rat in two.


func test_lands_a_rat_and_two_mice_in_a_triangle(t) -> void:
	t.equal("costs 1", DDCard.cost("rodents"), 1)
	t.set_hand(0, ["rodents", "hero", "slate"])
	var hand0: int = (t.arena.hands[0] as Array).size()
	t.play(0, 0, 8, 22, false)
	var rats: Array = t.units_of("rat", 0)
	var mice: Array = t.units_of("mouse", 0)
	t.equal("one rat", rats.size(), 1)
	t.equal("two mice", mice.size(), 2)
	t.equal("nothing lands as 'rodents'", t.units_of("rodents", 0).size(), 0)
	if rats.size() == 1 and mice.size() == 2:
		var rat: Node = rats[0]
		# team 0 pushes toward row 0, whichever way the board is drawn (landscape
		# or portrait): measure along the board's own axes
		var fwd: Vector2 = (DDBoard.tile_center(0.5, 0.5) - DDBoard.tile_center(0.5, 1.5)).normalized()
		var side: Vector2 = (DDBoard.tile_center(1.5, 0.5) - DDBoard.tile_center(0.5, 0.5)).normalized()
		var m0: Vector2 = mice[0].position - rat.position
		var m1: Vector2 = mice[1].position - rat.position
		t.check("the rat is in front of both mice", m0.dot(fwd) < -0.2 * DDBoard.TILE and m1.dot(fwd) < -0.2 * DDBoard.TILE)
		t.check("the mice are either side of the lane behind it", m0.dot(side) * m1.dot(side) < 0.0)
		t.near("rat HP is 1.5x a mouse's", float(rat.max_hp), float(mice[0].max_hp) * 1.5)
		t.near("rat damage is 1.5x a mouse's", float(rat.dmg), float(mice[0].dmg) * 1.5)
	# played one card, drew one: the hand is the same size
	t.equal("draws a card", (t.arena.hands[0] as Array).size(), hand0)


func test_tower_arrows_kill_a_mouse_in_one_and_the_rat_in_two(t) -> void:
	var arrow := 12.0
	for tw in t.arena.towers:
		if is_instance_valid(tw) and not bool(tw.get("crown")):
			arrow = float(tw.dmg)
			break
	var mouse: Node = t.spawn("mouse", 1, 4, 8)
	var rat: Node = t.spawn("rat", 1, 6, 8)
	mouse.take_damage(arrow, mouse.position)
	t.check("one arrow kills a mouse", float(mouse.hp) <= 0.0 or bool(mouse.dead))
	rat.take_damage(arrow, rat.position)
	t.check("the rat lives through one arrow", float(rat.hp) > 0.0)
	rat.take_damage(arrow, rat.position)
	t.check("the second arrow kills the rat", float(rat.hp) <= 0.0 or bool(rat.dead))
