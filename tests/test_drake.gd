extends RefCounted
## The Azure Drake: flies at the towers; a troop in aggro makes it hover 1 s and
## spit one blue fireball, then dive; landing on a ground troop deals 2x and
## grounds it for good; grounded, a new target gets one fireball, no dash.


func _fireballs(t) -> int:
	return t.arena.get_children().filter(func(c): return c is DDProjectile and String(c.kind) == "drakefire" \
		and not c.done).size()


func test_flies_at_the_towers_with_nothing_near(t) -> void:
	var d: Node = t.spawn("drake", 0, 8, 20)
	t.check("deployed flying", bool(d.flying))
	var p0: Vector2 = d.position
	await t.seconds(2.0)
	t.check("it has moved off", d.position.distance_to(p0) > 2.0 * DDBoard.TILE)
	t.equal("still flying (nothing to dive at)", bool(d.flying), true)
	t.check("headed at a tower", d.target != null and d.target.is_tower())


func test_hover_fireball_dive_land_then_claws(t) -> void:
	var d: Node = t.spawn("drake", 0, 8, 17)
	var prey: Node = t.spawn("militia", 1, 8, 13)
	# a sturdy, still target so every phase can be seen
	prey.speed = 0.0
	prey.max_hp = 600.0
	prey.hp = 600.0
	var cfg: Dictionary = DDCard.get_card("drake")["drake"]
	var hover_at := Vector2.INF
	var hover_end := Vector2.INF
	var fired_in_hover := 0
	var dive_speed := 0.0
	var hp_before_land := -1.0
	var hp_after_land := -1.0
	var seen_ground := false
	var clock := 0.0
	var last_phase: int = d.drake_phase
	while clock < 8.0 and not seen_ground:
		var hp_now := float(prey.hp)
		await t.ticks(1)
		clock += 1.0 / 60.0
		var ph: int = d.drake_phase
		if ph == d.DRAKE_HOVER:
			if hover_at == Vector2.INF:
				hover_at = d.position
			hover_end = d.position
			fired_in_hover = maxi(fired_in_hover, _fireballs(t))
		if ph == d.DRAKE_DIVE:
			dive_speed = float(d.speed)
		if ph == d.DRAKE_LAND and last_phase == d.DRAKE_DIVE:
			hp_before_land = hp_now
			hp_after_land = float(prey.hp)
		if ph == d.DRAKE_GROUND:
			seen_ground = true
		last_phase = ph
	t.check("it hovered", hover_at != Vector2.INF)
	t.check("it held still while hovering", hover_at.distance_to(hover_end) < 0.5)
	t.equal("one fireball in the hover", fired_in_hover, 1)
	t.near("the dive is faster than its flight", dive_speed, 2.0 * float(cfg["dive_mult"]))
	t.near("the landing hits for 2x its claws", hp_before_land - hp_after_land, 48.0)
	t.check("grounded after the landing", seen_ground and not bool(d.flying))
	t.near("grounded it walks at its walking speed", float(d.speed), float(cfg["walk"]))
	# the claws now: the target keeps losing HP while the drake stays down
	var hp0 := float(prey.hp)
	await t.seconds(3.0)
	t.check("claws hurt it", float(prey.hp) < hp0 - 40.0)
	t.check("never takes off again", not bool(d.flying) and d.drake_phase == d.DRAKE_GROUND)


func test_grounded_new_target_gets_one_fireball_and_no_dash(t) -> void:
	var d: Node = t.spawn("drake", 0, 8, 17)
	var prey: Node = t.spawn("militia", 1, 8, 13)
	prey.speed = 0.0
	var clock := 0.0
	while clock < 8.0 and d.drake_phase != d.DRAKE_GROUND:
		await t.ticks(1)
		clock += 1.0 / 60.0
	t.equal("grounded", d.drake_phase, d.DRAKE_GROUND)
	# the first target dies; a second one stands 3 tiles off
	prey.take_damage(9999.0, prey.position)
	var next: Node = t.spawn("militia", 1, 5, 12)
	next.speed = 0.0
	next.max_hp = 600.0
	next.hp = 600.0
	var fired := 0
	var top_speed := 0.0
	var ever_flew := false
	clock = 0.0
	var before := 0
	while clock < 3.0:
		before = _fireballs(t)
		await t.ticks(1)
		clock += 1.0 / 60.0
		if _fireballs(t) > before:
			fired += 1
		top_speed = maxf(top_speed, float(d.speed))
		ever_flew = ever_flew or bool(d.flying)
	t.equal("one fireball at the new target", fired, 1)
	t.check("no dash: never faster than walking", top_speed <= float(DDCard.get_card("drake")["drake"]["walk"]) + 0.001)
	t.check("stays on the ground", not ever_flew)


## The prey killed by someone else (and freed) while the drake hovers or dives
## at it: no error, and it goes back to flying.
func test_prey_gone_mid_hover_or_dive_goes_back_to_flying(t) -> void:
	for kill_in in [1, 2]:
		await t.restart()
		var d: Node = t.spawn("drake", 0, 8, 17)
		var prey: Node = t.spawn("militia", 1, 8, 13)
		prey.speed = 0.0
		prey.max_hp = 600.0
		prey.hp = 600.0
		var clock := 0.0
		while clock < 6.0 and d.drake_phase != kill_in:
			await t.ticks(1)
			clock += 1.0 / 60.0
		t.equal("reached phase %d" % kill_in, d.drake_phase, kill_in)
		prey.take_damage(99999.0, prey.position)
		await t.seconds(1.0)
		t.equal("back to flying after phase %d" % kill_in, d.drake_phase, d.DRAKE_FLY)
		t.check("still in the air", bool(d.flying))
