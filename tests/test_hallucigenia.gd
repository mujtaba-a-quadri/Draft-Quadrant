extends RefCounted
## Hallucigenia: walks at buildings, tickles them (6 every 0.5 s), and pricks
## back a melee blow for 10 with a 1 s stun. README "Hallucigenia".


func _clear(t) -> void:
	await t.restart()
	t.arena.terrain.setup(t.arena, ["plain", "plain"])
	for tw in t.arena.towers:
		tw.dmg = 0.0


## A landed body of `kind`, standing still and doing no damage of its own.
func _still(t, kind: String, team: int, at: Vector2) -> Node:
	var u: Node = t.arena.spawn_troop(kind, team, at, true)
	u.position = at
	u.deploy_timer = 0.0
	u.dropping = false
	u.speed = 0.0
	u.dmg = 0.0
	t.arena.roster_ver += 1
	return u


func test_it_walks_past_troops_to_a_building(t) -> void:
	await _clear(t)
	var h: Node = t.spawn("hallucigenia", 0, 8, 20)
	_still(t, "brawler", 1, t.tile(8, 18))
	await t.seconds(1.5)
	t.check("its target is a building", h.target != null and (h.target.is_tower() or h.target.is_building()),
		str(h.target.kind if h.target != null and h.target.get("kind") != null else h.target))


func test_a_melee_blow_is_pricked_and_stunned(t) -> void:
	await _clear(t)
	var h: Node = _still(t, "hallucigenia", 0, t.tile(8, 20))
	var b: Node = _still(t, "brawler", 1, t.tile(8, 19))
	var hp0: float = float(b.hp)
	t.arena.deal_damage(h, 14.0, b.position, b)
	t.near("the brawler is pricked for 10", hp0 - float(b.hp), 10.0)
	t.near("and stunned for 1 s", float(b.stunned), 1.0)
	t.near("the blow itself still lands", float(h.max_hp) - float(h.hp), 14.0)


func test_ranged_hits_and_long_reach_are_not_pricked(t) -> void:
	await _clear(t)
	var h: Node = _still(t, "hallucigenia", 0, t.tile(8, 20))
	var elf: Node = _still(t, "elf", 1, t.tile(8, 15))
	var hp0: float = float(elf.hp)
	# an arrow: credited to the elf, landing on the hallucigenia
	t.arena.deal_damage(h, 20.0, h.position, elf)
	t.near("an arrow is not pricked", hp0 - float(elf.hp), 0.0)
	t.near("nor stunned", float(elf.stunned), 0.0)
	# a reach of 2 tiles or more is not melee, even from its own body
	var troll: Node = _still(t, "troll", 1, t.tile(8, 19))
	troll.reach = 2.0
	var th0: float = float(troll.hp)
	t.arena.deal_damage(h, 5.0, troll.position, troll)
	t.near("2 tiles of reach is not melee", th0 - float(troll.hp), 0.0)


func test_it_tickles_a_tower_6_every_half_second(t) -> void:
	await _clear(t)
	var tw: Node = null
	for x in t.arena.towers:
		if int(x.team) == 1 and (tw == null or x.position.y > tw.position.y):
			tw = x
	var h: Node = t.arena.spawn_troop("hallucigenia", 0, tw.position + Vector2(0.0, float(t.arena.TILE) * 2.2), true)
	h.deploy_timer = 0.0
	h.dropping = false
	var waited := 0
	while h.state != h.S.ATTACK and waited < 600:
		await t.ticks(1)
		waited += 1
	t.check("it reaches the tower and stands at it", h.state == h.S.ATTACK)
	await t.seconds(0.6)
	var hp0: float = float(tw.hp)
	await t.seconds(2.0)
	var lost: float = hp0 - float(tw.hp)
	t.near("4 tickles of 6 in 2 s", lost, 24.0, 6.01)
	t.near("each one 6", fmod(lost, 6.0), 0.0)
	t.check("up on its back legs", float(h.stand_pose) > 0.99)
