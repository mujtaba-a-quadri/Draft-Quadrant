extends RefCounted
## Tests for the unified arena.deal_damage chokepoint, pure scale_hit, and
## DoT-as-data (replacing the old arena.dot_hit global flag).


func test_no_global_dot_hit_flag(t) -> void:
	t.equal("arena no longer carries a global dot_hit flag", t.arena.get("dot_hit"), null)


func test_scale_hit_is_reusable_and_respects_dot_flag(t) -> void:
	t.arena.puissance = [4.0, 2.0]
	t.arena.armor = [1.0, 3.0]
	t.near("direct hit on team 1 gets +P0 -A1", t.arena.scale_hit(10.0, 1, false), 11.0)
	t.near("DoT hit on team 1 bypasses Puissance and Armor", t.arena.scale_hit(10.0, 1, true), 10.0)
	t.near("subsequent direct hit is unaffected by prior DoT call", t.arena.scale_hit(10.0, 1, false), 11.0)
	t.near("direct hit on team 0 gets +P1 -A0", t.arena.scale_hit(10.0, 0, false), 11.0)
	t.near("DoT hit on team 0 bypasses Puissance and Armor", t.arena.scale_hit(10.0, 0, true), 10.0)


func test_deal_damage_scales_direct_and_skips_dot_on_unit_and_tower(t) -> void:
	var u: Node = t.spawn("slate", 1, 4, 8)
	await t.seconds(1.0)
	t.arena.puissance = [3.0, 0.0]
	t.arena.armor = [0.0, 1.0]

	var hp0: float = float(u.hp)
	var dealt_direct: float = t.arena.deal_damage(u, 10.0, u.position + Vector2(20.0, 0.0))
	t.near("direct deal_damage returns scaled damage", dealt_direct, 12.0)
	t.near("direct deal_damage lowers unit HP by scaled amount", hp0 - float(u.hp), 12.0)

	var hp1: float = float(u.hp)
	var dealt_dot: float = t.arena.deal_damage(u, 10.0, u.position, null, true)
	t.near("DoT deal_damage returns unscaled damage", dealt_dot, 10.0)
	t.near("DoT deal_damage lowers unit HP by unscaled amount", hp1 - float(u.hp), 10.0)

	var tw: Node = t.arena.crown_tower(1)
	var thp0: float = float(tw.hp)
	t.arena.deal_damage(tw, 10.0, tw.position + Vector2(20.0, 0.0))
	t.near("direct deal_damage scales on towers", thp0 - float(tw.hp), 12.0)

	var thp1: float = float(tw.hp)
	t.arena.deal_damage(tw, 10.0, tw.position, null, true)
	t.near("DoT deal_damage skips scaling on towers", thp1 - float(tw.hp), 10.0)


func test_dot_kill_death_aoe_still_scales(t) -> void:
	# Snowman (team 0) dies to a DoT hit; its death_aoe hits an adjacent enemy (team 1)
	# and MUST still scale with team 0's Puissance.
	var snow: Node = t.spawn("snowman", 0, 8, 18)
	var foe: Node = t.spawn("slate", 1, 8, 17)
	await t.seconds(1.0)
	snow.position = t.tile(8, 18)
	foe.position = t.tile(8, 17)
	t.arena.puissance = [5.0, 0.0]
	var foe_hp0: float = float(foe.hp)
	var blast_base: float = float(DDCard.get_card("snowman")["death_aoe"]["dmg"])

	t.arena.deal_damage(snow, float(snow.hp) + 10.0, snow.position, null, true)
	t.check("snowman died from DoT hit", bool(snow.dead))
	t.near("snowman death AoE scales with Puissance despite DoT kill", foe_hp0 - float(foe.hp), blast_base + 5.0)


func test_dot_bypasses_spartan_shield(t) -> void:
	var s: Node = t.spawn("phalanx", 0, 4, 20)
	await t.seconds(1.0)
	var side: Vector2 = s.position + Vector2(60.0, 0.0)
	# First direct hit raises the shield and lands on HP
	t.arena.deal_damage(s, 10.0, side)
	t.check("shield raised after direct hit", bool(s.shield_up))
	var hp_after_raise: float = float(s.hp)
	var sh_after_raise: float = float(s.shield_hp)

	# a DoT tick (tick_damage: no attacker, from his own spot) bypasses the
	# raised shield, as burn and poison always have
	t.arena.tick_damage(s, 6.0)
	t.near("DoT bypasses raised shield and hurts HP", hp_after_raise - float(s.hp), 6.0)
	t.near("raised shield HP untouched by DoT", float(s.shield_hp), sh_after_raise)

	# Direct hit is soaked by raised shield
	t.arena.deal_damage(s, 15.0, side)
	t.near("direct hit soaked by raised shield", sh_after_raise - float(s.shield_hp), 15.0)


func test_deal_damage_edge_cases(t) -> void:
	var u: Node = t.spawn("slate", 1, 4, 8)
	await t.seconds(1.0)
	var hp0: float = float(u.hp)

	t.near("null target returns 0", t.arena.deal_damage(null, 10.0, Vector2.ZERO), 0.0)
	t.near("zero amount returns 0", t.arena.deal_damage(u, 0.0, u.position), 0.0)
	t.near("negative amount returns 0", t.arena.deal_damage(u, -5.0, u.position), 0.0)

	u.invincible = true
	t.near("invincible target takes 0", t.arena.deal_damage(u, 20.0, u.position), 0.0)
	t.near("invincible target HP unchanged", float(u.hp), hp0)
	u.invincible = false

	t.arena.deal_damage(u, float(u.hp) + 100.0, u.position)
	t.check("target dies on lethal hit", bool(u.dead))
	t.near("dead target takes 0 on follow-up hit", t.arena.deal_damage(u, 10.0, u.position), 0.0)
