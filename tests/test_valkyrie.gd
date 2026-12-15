extends RefCounted
## The Valkyrie's charge: the blow (64), the lance through troops (35) and the
## plain hit (32), each 25 % more on an upgraded copy, as her card shows.


func _land(t, kind: String, team: int, col: float, row: float) -> Node:
	var u: Node = t.spawn(kind, team, col, row)
	u.position = t.tile(col, row)
	u.deploy_timer = 0.0
	u.dropping = false
	t.arena.roster_ver += 1
	return u


func _dummy(t) -> Node:
	var e: Node = _land(t, "troll", 1, 8, 21)
	e.max_hp = 999.0
	e.hp = 999.0
	return e


func _blow(t, v: Node, charged: bool) -> float:
	var e: Node = _dummy(t)
	v.target = e
	v.charging = charged
	v.atk_cd = 0.0
	v._attack()
	return 999.0 - float(e.hp)


func _lance(t, v: Node) -> float:
	var e: Node = _dummy(t)
	e.position = v.position + Vector2(30.0, 0.0)
	v.target = null
	v.facing = 1.0
	v.charging = true
	v.lanced.clear()
	v.moved_this_frame = true
	v._tick_charge(1.0 / 60.0)
	return 999.0 - float(e.hp)


func test_plain_card_is_unchanged(t) -> void:
	var v: Node = _land(t, "valkyrie", 0, 8, 22)
	t.equal("charge", _blow(t, v, true), 64.0)
	t.equal("lance", _lance(t, v), 35.0)
	t.equal("hit", _blow(t, v, false), 32.0)


func test_upgraded_charge_hits_for_80(t) -> void:
	var v: Node = _land(t, "valkyrie", 0, 8, 22)
	v.apply_upgrade(DDCard.UPGRADE_MULT)
	t.near("charge", _blow(t, v, true), 80.0)


func test_upgraded_lance_scales(t) -> void:
	var v: Node = _land(t, "valkyrie", 0, 8, 22)
	v.apply_upgrade(DDCard.UPGRADE_MULT)
	t.near("lance", _lance(t, v), 43.75)


func test_upgraded_matches_every_row_of_her_card(t) -> void:
	var v: Node = _land(t, "valkyrie", 0, 8, 22)
	v.apply_upgrade(DDCard.UPGRADE_MULT)
	var rows: Array = DDCardFace._scaled_attacks(DDCardFace.attacks_of("valkyrie"), DDCard.UPGRADE_MULT)
	t.equal("Charge", roundi(_blow(t, v, true)), int(rows[0][2]))
	t.equal("Lance in her path", roundi(_lance(t, v)), int(rows[1][2]))
	t.equal("Lance at the building", roundi(_blow(t, v, false)), int(rows[2][2]))


func test_played_upgraded_from_the_hand(t) -> void:
	t.set_hand(0, ["valkyrie"])
	var id: int = int(t.arena.hand_ids[0][0])
	t.arena.upgraded_ids[0][id] = true
	t.play(0, 0, 8, 22)
	var v: Node = t.units_of("valkyrie", 0)[0]
	t.near("charge through the real deploy", _blow(t, v, true), 80.0)
