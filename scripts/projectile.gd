class_name DDProjectile
extends Node2D

## Projectile lifecycle primitive.
##   mode "bolt"    fire and forget at a point (towers)
##   mode "splash"  same, but detonates a splash radius on arrival (alchemist)
##   mode "return"  flies out, hits once, then comes back to its owner and can be
##                  caught (calls owner.catch_boomerang())
##   pierce         damage every enemy crossed instead of stopping at the target
##
## owner_id is the attacking unit's instance id so the overkill reservation is
## released on impact.

enum Phase { OUT, BACK }

var from := Vector2.ZERO
var to := Vector2.ZERO
var team := 0
var dmg := 0.0
var splash := 0.0
var kind := "tower"
var mode := "bolt"
var pierce := false
var owner_id := 0
var owner_node: Node = null
var area: Node2D = null
var speed_px := 900.0
var clock := 0.0
var done := false
var radius_px := 6.0
var phase := Phase.OUT
var travel := 0.0
var leg := 1.0
var hit: Dictionary = {}
var spin := 0.0
var home_point := Vector2.ZERO
var target_node: Node = null
var burn := 0.0
var burn_ticks := 4
## Seconds of paralysis applied to whatever this hits (Pen's blowgun).
var stun := 0.0
## Poison counters added to whatever this hits (the ballista spider's spit).
var poison := 0.0
## A splash shot may follow a unit: its landing point tracks this node while it
## lives, so the burst arrives where the target is, not where it was.
var seek: Node = null
## Shotgun pellet: the first body it crosses takes it, and then it is spent. No
## pierce, and it does not need a locked target.
var first_hit := false
var knock_tiles := 0.0
## A lobbed shot's peak over its straight line, in tiles (the culverin's
## ball): picture only, the ball lands where it was always going to.
var arc_tiles := 0.0
var tower_mult := 1.0
var spell_blast := false
## The Scuba Spearman's spear: x this on a target in water. A shot with it
## follows the body it was fired at and hits that or nothing.
var wet_mult := 0.0


func setup(a: Node2D, f: Vector2, t: Vector2, tm: int, dm: float, sp: float, k: String,
		owner: int = 0, mode_s: String = "bolt", pierce_s: bool = false, owner_n: Node = null,
		speed_override: float = 0.0, target_n: Node = null, payload: Dictionary = {}) -> void:
	target_node = target_n
	burn = float(payload.get("burn", 0.0))
	burn_ticks = int(payload.get("burn_ticks", 4))
	stun = float(payload.get("stun", 0.0))
	poison = float(payload.get("poison", 0.0))
	seek = payload.get("seek", null)
	first_hit = bool(payload.get("first_hit", false))
	knock_tiles = float(payload.get("knock", 0.0))
	arc_tiles = float(payload.get("arc", 0.0))
	tower_mult = float(payload.get("tower_mult", 1.0))
	spell_blast = bool(payload.get("spell", false))
	wet_mult = float(payload.get("wet_mult", 0.0))
	if wet_mult > 0.0:
		seek = target_n
	area = a
	from = f
	to = t
	team = tm
	dmg = dm
	splash = sp
	kind = k
	owner_id = owner
	owner_node = owner_n
	if mode_s == "bolt" and sp > 0.0:
		mode = "splash"
	else:
		mode = mode_s
	pierce = pierce_s
	leg = maxf(f.distance_to(t), 1.0)
	home_point = f
	if owner_n != null and is_instance_valid(owner_n):
		home_point = owner_n.position
	if speed_override > 0.0:
		speed_px = speed_override
	# payload "flight": seconds in the air whatever the distance (the culverin's
	# ball), so the speed comes from this leg and overrides any shot speed
	var flight := float(payload.get("flight", 0.0))
	if flight > 0.0:
		speed_px = leg / flight
	z_index = 12
	if kind == "alchemist":
		radius_px = 9.0
	elif kind == "tower":
		radius_px = 5.0
	position = from


## Drawn once per displayed frame, not once per physics tick (see unit.gd).
var _redraw_due := false


func _process(_delta: float) -> void:
	if _redraw_due:
		_redraw_due = false
		queue_redraw()


func _physics_process(delta: float) -> void:
	if done:
		return
	clock += delta
	spin += delta * 9.0
	if clock > 5.0:
		queue_free()
		return
	if phase == Phase.OUT:
		_travel_out(delta)
	else:
		_travel_back(delta)
	_redraw_due = true


func _travel_out(delta: float) -> void:
	travel += speed_px * delta
	if seek != null and is_instance_valid(seek) and seek.get("dead") != true:
		to = seek.position
	var f := clampf(travel / leg, 0.0, 1.0)
	position = from.lerp(to, f)
	# a shotgun pellet: whichever body it reaches first eats it, then it is done
	if first_hit:
		for u in area.enemy_units(team):
			if not is_instance_valid(u) or u.dead:
				continue
			var uid: int = u.get_instance_id()
			if hit.has(uid):
				continue
			if area.tiles_between(position, u.position) <= 0.3 + float(u.get_radius_t()):
				hit[uid] = true
				if dmg > 0.0:
					var src: Node = owner_node if is_instance_valid(owner_node) else null
					area.deal_damage(u, dmg, position, src)
				_finish_out()
				return
	# a boomerang only strikes the thing it was aimed at on the way out
	if target_node != null and is_instance_valid(target_node):
		var id: int = target_node.get_instance_id()
		if not hit.has(id):
			var tr := 0.55 + float(target_node.get_radius_t())
			if area.tiles_between(position, target_node.position) <= tr:
				hit[id] = true
				if dmg > 0.0:
					# credit the shooter, not the bolt: a hedgehog's quills need to
					# know who to poke back at
					var src: Node = owner_node if is_instance_valid(owner_node) else null
					var amount := dmg
					if wet_mult > 0.0 and area.in_water(target_node):
						amount *= wet_mult
					area.deal_damage(target_node, amount, position, src)
				if stun > 0.0 and target_node.get("stunned") != null:
					target_node.stunned = maxf(float(target_node.stunned), stun)
				if burn > 0.0 and target_node.has_method("apply_burn"):
					target_node.apply_burn(burn, burn_ticks)
				if poison > 0.0 and target_node.has_method("add_poison"):
					target_node.add_poison(poison)
				_finish_out()
				return
	elif pierce:
		_pierce_hits()
	if f >= 1.0:
		if target_node == null and not pierce and wet_mult <= 0.0:
			_impact()
		_finish_out()


func _finish_out() -> void:
	if mode == "return":
		phase = Phase.BACK
		from = position
		travel = 0.0
	else:
		if kind == "harpoon" and is_instance_valid(owner_node):
			# reeled back in from here (picture only)
			owner_node.spear_landed(position)
		done = true
		queue_free()


func _travel_back(delta: float) -> void:
	# Homing, not a lerp: the owner can be displaced (kicked, etc.) while the
	# boomerang is out, so the return leg has to chase his live position. If he
	# died, home_point keeps the last place he held and it flies back there.
	if owner_node != null and is_instance_valid(owner_node):
		home_point = owner_node.position
	var step := speed_px * delta
	var dir := home_point - position
	if dir.length() <= maxf(step, 4.0):
		position = home_point
		if owner_node != null and is_instance_valid(owner_node) and owner_node.has_method("catch_projectile"):
			owner_node.catch_projectile()
		done = true
		queue_free()
		return
	position += dir.normalized() * step
	# coming home it can still clip anything closer than the target, once each
	if mode == "return" or pierce:
		_pierce_hits()


func _pierce_hits() -> void:
	for u in area.enemy_units(team):
		if not is_instance_valid(u) or u.dead:
			continue
		var key: int = u.get_instance_id()
		if hit.has(key):
			continue
		if area.tiles_between(position, u.position) <= 0.6 + float(u.get_radius_t()):
			hit[key] = true
			area.deal_damage(u, dmg, position, owner_node if is_instance_valid(owner_node) else null)
			if burn > 0.0 and u.has_method("apply_burn"):
				u.apply_burn(burn, burn_ticks)


func _impact() -> void:
	area.release_reservation(owner_id)
	if spell_blast:
		# a homing single-target spell lands on the body it followed
		var only: Node = null
		if splash <= 0.0 and seek != null and is_instance_valid(seek) and seek.get("dead") != true:
			only = seek
		area.spell_blast(to, splash, dmg, team, tower_mult, burn, knock_tiles, kind, burn_ticks, only)
		return
	if splash > 0.0:
		# every splash shows its reach: a light ring in the attacker's colour
		area.spawn_splash_ring(to, splash, team)
		area.damage_at_point(to, splash, dmg, team, tower_mult)
		if burn > 0.0:
			area.apply_burn_at(to, splash, burn, team)
		if stun > 0.0:
			# the shrimp's shockwave: everything in the splash is stunned
			for e in area.enemy_units(team):
				if not is_instance_valid(e) or e.dead or e.get("stunned") == null:
					continue
				if area.tiles_between(to, e.position) <= splash + float(e.get_radius_t()) * 0.5:
					e.stunned = maxf(float(e.stunned), stun)
		if kind == "snap":
			area.spawn_splash_ring(to, splash * 0.5, team)
		if poison > 0.0:
			# same reach rule as the damage: the edge of a body counts
			for e in area.enemy_entities(team):
				if not is_instance_valid(e) or not e.has_method("add_poison"):
					continue
				if area.tiles_between(to, e.position) <= splash + float(e.get_radius_t()) * 0.5:
					e.add_poison(poison)
	else:
		area.damage_at_point(to, 0.0, dmg, team, tower_mult)
		if burn > 0.0:
			area.apply_burn_at(to, 0.0, burn, team)


func _draw() -> void:
	var back := phase == Phase.BACK
	if kind == "firebolt" or kind == "fireball":
		var fl: float = 1.0 + 0.18 * sin(clock * 22.0)
		draw_circle(Vector2.ZERO, 7.0 * fl, Color(1.0, 0.45, 0.12, 0.55))
		draw_circle(Vector2.ZERO, 4.0 * fl, Color(1.0, 0.75, 0.3))
		draw_arc(Vector2.ZERO, 7.0 * fl, 0.0, TAU, 16, Color(1.0, 0.9, 0.55, 0.8), 1.5, true)
		return
	if kind == "drakefire":
		# the Azure Drake's fireball: a blue flame with a white-hot core and a
		# short tail back along its flight
		var df: float = 1.0 + 0.2 * sin(clock * 26.0)
		var back_dir := (from - to).normalized() if from.distance_to(to) > 1.0 else Vector2.LEFT
		for k in 3:
			var p: Vector2 = back_dir * (5.0 + 5.0 * float(k))
			draw_circle(p, (6.0 - 1.6 * float(k)) * df, Color(0.3, 0.55, 1.0, 0.45 - 0.12 * float(k)))
		draw_circle(Vector2.ZERO, 8.0 * df, Color(0.25, 0.5, 1.0, 0.55))
		draw_circle(Vector2.ZERO, 4.6 * df, Color(0.55, 0.8, 1.0))
		draw_circle(Vector2.ZERO, 2.2, Color(0.95, 0.98, 1.0))
		draw_arc(Vector2.ZERO, 8.0 * df, 0.0, TAU, 16, Color(0.75, 0.9, 1.0, 0.8), 1.5, true)
		return
	if kind == "cannonball":
		# up in an arc: a shadow on the line, the ball over it
		var f_arc: float = clampf(travel / leg, 0.0, 1.0)
		var h_arc: float = arc_tiles * float(area.TILE) * 4.0 * f_arc * (1.0 - f_arc)
		draw_circle(Vector2(0.0, 3.0), 5.0 * (1.0 - 0.4 * f_arc * (1.0 - f_arc) * 4.0), Color(0.05, 0.05, 0.08, 0.3))
		draw_circle(Vector2(0.0, -h_arc), 6.0, DDArt.OUTLINE)
		draw_circle(Vector2(0.0, -h_arc), 4.6, Color(0.24, 0.24, 0.28))
		draw_circle(Vector2(-1.6, -h_arc - 1.6), 1.4, Color(0.7, 0.7, 0.75))
		return
	if kind == "snap":
		# a cavitation bubble: a wobbling clear ball with a hot white core
		var wob: float = 1.0 + 0.12 * sin(clock * 30.0)
		draw_circle(Vector2.ZERO, 8.0 * wob, Color(0.75, 0.92, 1.0, 0.28))
		draw_arc(Vector2.ZERO, 8.0 * wob, 0.0, TAU, 18, Color(0.9, 0.98, 1.0, 0.85), 1.6, true)
		draw_circle(Vector2(-2.5, -2.5), 2.0, Color(1, 1, 1, 0.8))
		draw_circle(Vector2.ZERO, 2.6 + 0.8 * sin(clock * 47.0), Color(1.0, 0.97, 0.8, 0.9))
		return
	if kind == "aphid":
		draw_circle(Vector2.ZERO, 3.6, Color(0.96, 0.86, 0.52))
		draw_circle(Vector2.ZERO, 1.9, Color(0.76, 0.46, 0.16))
		return
	if kind == "harpoon":
		# the Scuba Spearman's spear, paying out its line behind it
		if is_instance_valid(owner_node):
			draw_line(owner_node.speargun_muzzle() - position, Vector2.ZERO, DDArt.SPEAR_LINE, 1.2, true)
		DDArt.gun_spear(self, Vector2.ZERO, (to - from).angle())
		return
	if kind == "dart":
		draw_line(Vector2(-7, 0), Vector2(7, 0), Color(0.55, 0.42, 0.2), 2.0, true)
		draw_circle(Vector2(7, 0), 2.2, Color(0.9, 0.85, 0.6))
		draw_line(Vector2(-7, 0), Vector2(-11, 0), Color(0.8, 0.3, 0.35), 2.5, true)
		return
	if kind == "chicken":
		draw_circle(Vector2.ZERO, 5.0, Color(1.0, 0.55, 0.15, 0.85))
		draw_circle(Vector2.ZERO, 2.6, Color(1.0, 0.85, 0.4))
		return
	if kind == "javelin":
		# Enkidu's spear, point first, with a little wobble of the shaft
		var ja := (to - from).angle()
		draw_set_transform(Vector2.ZERO, ja + sin(clock * 30.0) * 0.04, Vector2.ONE)
		DDArt.enkidu_spear(self, Vector2(-26, 0), Vector2(12, 0), 2.6)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		return
	if kind == "spear":
		# the goblin commander's standard, point first, banner streaming behind
		var ang := (to - from).angle()
		draw_set_transform(Vector2.ZERO, ang, Vector2.ONE)
		DDArt.standard(self, Vector2(-34, 0), Vector2(12, 0), DDArt.banner_color(area.team_color(team)), clock, 1.0, 1.0)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		return
	if kind == "feather":
		# a flaming feather, quill first, trailing sparks
		var fa := (to - from).angle()
		draw_set_transform(Vector2.ZERO, fa, Vector2.ONE)
		draw_circle(Vector2(-6, 0), 4.5, Color(1.0, 0.45, 0.1, 0.35))
		draw_colored_polygon(PackedVector2Array([Vector2(6, 0), Vector2(-2, -3.2), Vector2(-9, 0), Vector2(-2, 3.2)]),
			Color(1.0, 0.55, 0.15))
		draw_line(Vector2(-9, 0), Vector2(6, 0), Color(1.0, 0.92, 0.55), 1.2, true)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		return
	if kind == "venom":
		var wob: float = 1.0 + 0.2 * sin(clock * 26.0)
		draw_circle(Vector2.ZERO, 6.5 * wob, Color(0.55, 0.25, 0.75, 0.55))
		draw_circle(Vector2.ZERO, 4.0, Color(0.62, 0.9, 0.3))
		draw_circle(Vector2(-1.5, -1.5), 1.5, Color(0.9, 1.0, 0.7))
		return
	if kind == "rifle":
		draw_line(Vector2(-9, 0), Vector2(3, 0), Color(1.0, 0.86, 0.5, 0.9), 2.0, true)
		draw_circle(Vector2(4, 0), 2.2, Color(1.0, 0.95, 0.7))
		return
	if kind == "ballista":
		# the Ballista's bolt: a long heavy shaft, iron head, wooden flights
		var ba := (to - from).angle()
		draw_set_transform(Vector2.ZERO, ba, Vector2.ONE)
		draw_line(Vector2(-22, 0), Vector2(14, 0), DDArt.OUTLINE, 5.0, true)
		draw_line(Vector2(-22, 0), Vector2(14, 0), Color(0.6, 0.42, 0.22), 3.2, true)
		draw_colored_polygon(PackedVector2Array([Vector2(22, 0), Vector2(12, -5), Vector2(12, 5)]), Color(0.62, 0.64, 0.7))
		draw_colored_polygon(PackedVector2Array([Vector2(-22, 0), Vector2(-28, -6), Vector2(-16, 0), Vector2(-28, 6)]),
			Color(0.78, 0.6, 0.35))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		return
	if kind == "arrow":
		# the Elf Archer's arrow, point first, red fletching behind
		var aa := (to - from).angle()
		draw_set_transform(Vector2.ZERO, aa, Vector2.ONE)
		draw_line(Vector2(-12, 0), Vector2(8, 0), Color(0.62, 0.45, 0.25), 1.8, true)
		draw_colored_polygon(PackedVector2Array([Vector2(12, 0), Vector2(6, -3), Vector2(6, 3)]), Color(0.78, 0.8, 0.86))
		draw_colored_polygon(PackedVector2Array([Vector2(-12, 0), Vector2(-16, -3.5), Vector2(-9, 0), Vector2(-16, 3.5)]),
			Color(0.9, 0.3, 0.25))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		return
	if kind == "scythe":
		# the female mantis's thrown claw: a green crescent blade, spinning hard,
		# with a pale blur ring round it
		draw_arc(Vector2.ZERO, 10.0, 0.0, TAU, 20, Color(0.85, 1.0, 0.7, 0.22), 3.0, true)
		draw_set_transform(Vector2.ZERO, spin * 2.2, Vector2.ONE)
		var blade := PackedVector2Array()
		for i in 9:
			blade.append(Vector2.from_angle(-0.3 + 2.6 * float(i) / 8.0) * 10.0)
		for i in 9:
			var a: float = -0.3 + 2.6 * float(8 - i) / 8.0
			blade.append(Vector2.from_angle(a) * 6.0 + Vector2(1.8, 0.8))
		draw_colored_polygon(blade, Color(0.55, 0.8, 0.32))
		var edge := blade.duplicate()
		edge.append(blade[0])
		draw_polyline(edge, DDArt.OUTLINE, 1.4, true)
		draw_line(Vector2.ZERO, Vector2.from_angle(-0.3) * 10.0, Color(0.95, 1.0, 0.85), 1.2, true)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		return
	if kind == "alchemist":
		draw_circle(Vector2.ZERO, radius_px, Color(0.55, 0.92, 0.5))
		draw_arc(Vector2.ZERO, radius_px, 0.0, TAU, 20, DDArt.OUTLINE, 2.0, true)
		draw_circle(Vector2(-2, -2), radius_px * 0.35, Color(1, 1, 1, 0.8))
	elif kind == "boomerang":
		draw_set_transform(Vector2.ZERO, spin, Vector2.ONE)
		draw_rect(Rect2(-radius_px * 1.6, -radius_px * 0.28, radius_px * 3.2, radius_px * 0.56), Color(0.86, 0.7, 0.32), true)
		draw_rect(Rect2(-radius_px * 1.6, -radius_px * 0.28, radius_px * 3.2, radius_px * 0.56), DDArt.OUTLINE, false, 1.8)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	else:
		var c := Color(1.0, 0.92, 0.6) if not back else Color(0.75, 0.9, 1.0)
		draw_circle(Vector2.ZERO, radius_px, c)
		draw_circle(Vector2.ZERO, radius_px * 0.5, Color(1, 1, 1))
