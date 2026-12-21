class_name DDShiesty
extends Node2D

## Stable id for fight tie-breaks, handed out at creation (never get_instance_id()).
var sim_uid: int = DDMatchSim.alloc_uid()

## Hero ability "Shiesty": leaps from your king tower onto the enemy tower with
## the most HP (leftmost on ties), hits it once and steals 1 gold. Then it runs
## home — reaching your tower keeps the gold, dying hands it back.
##
## Shiesty is a thief, not a soldier: it gives its owner no map presence and
## towers ignore it entirely. Only troops can stop it.

enum P { LAND, RETURN }

var kind := "shiesty"
var arena: Node2D = null
var team := 0
var hp := 40.0
var max_hp := 40.0
var dmg := 30.0
var interval := 1.0
var flying := false
var gives_presence := false
var tower_ignore := true
## Airborne on the way out: nothing can see or hurt him until he lands.
var untargetable := true
var dead := false
var incoming := 0.0
var phase: int = P.LAND
var clock := 0.0
var land_time := 0.7
var from := Vector2.ZERO
var target_tower: Node = null
var home_tower: Node = null
var stolen := 0.0
var speed_px := 25.0
var radius_t := 0.4
## Pen's darts work on him too: a stunned Shiesty stands still.
var stunned := 0.0
var run_clock := 0.0
## cosmetic: which way he is drawn facing
var facing := 1.0
## the bridge column he runs home over, fixed when he lands
var bridge_col := 5.0
## enemy troops able to hit him on each half when he chose [bridge A, bridge B]
var lane_threat := [0, 0]
## On the ground he takes everything a troop takes — burn, slow, poison, shoves,
## stuns — with a troop's rules (DDUnit's numbers). Only towers ignore him.
var status: int = DDUnit.Status.NONE
var slow_amount := 0.0
var slow_time := 0.0
var burn_stack := 0.0
var burn_ticks := 0
var burn_max_ticks := 4
var burn_timer := 0.0
var burn_pulse := 0.0
var poison := 0.0
var poison_timer := 0.0
var knock_vel := Vector2.ZERO
var knock_time := 0.0


func setup(a: Node2D, tm: int, tower: Node, home: Node) -> void:
	arena = a
	team = tm
	target_tower = tower
	home_tower = home
	from = home.position if home != null else Vector2.ZERO
	position = from
	# his numbers are the "shiesty" card's (card_db.gd is the balance surface; the
	# values above are only fallbacks)
	var d: Dictionary = DDCard.get_card("shiesty")
	max_hp = float(d.get("hp", max_hp))
	hp = max_hp
	dmg = float(d.get("dmg", dmg))
	interval = float(d.get("interval", interval))
	radius_t = float(d.get("radius", radius_t))
	speed_px = float(d.get("speed", 1.8)) * float(a.TILE)
	z_index = 9


func is_building() -> bool:
	return false


func is_tower() -> bool:
	return false


func get_radius_t() -> float:
	return radius_t


func sim_tick(delta: float) -> void:
	if dead:
		return
	clock += delta
	# poison ticks through stuns, as on a troop
	if poison > 0.0:
		poison_timer -= delta
		if poison_timer <= 0.0:
			poison_timer += DDUnit.POISON_PERIOD
			arena.deal_damage(self, poison * DDUnit.POISON_MULT, position, null, true)
			if dead:
				return
	if knock_time > 0.0:
		# a shove carries him, stunned or not
		knock_time = maxf(0.0, knock_time - delta)
		position += knock_vel * delta
		if knock_time <= 0.0:
			knock_vel = Vector2.ZERO
		queue_redraw()
		return
	if stunned > 0.0:
		stunned = maxf(0.0, stunned - delta)
		queue_redraw()
		return
	_tick_status(delta)
	if dead:
		return
	if phase == P.LAND:
		var to: Vector2 = from
		if is_instance_valid(target_tower):
			to = target_tower.position
		var f := clampf(clock / land_time, 0.0, 1.0)
		position = from.lerp(to, f) - Vector2(0, DDMath.sin(f * PI) * 80.0)
		queue_redraw()
		if f >= 1.0:
			_land()
		return
	run_clock += delta
	var home: Vector2 = from
	if is_instance_valid(home_tower):
		home = home_tower.position
	var wp: Vector2 = _route_home(position, home)
	var dir: Vector2 = wp - position
	if dir.length() < 2.0:
		dir = home - position
	if position.distance_to(home) < float(arena.TILE) * 1.2:
		_escape()
		return
	if dir.length() > 0.001:
		# wading through the jelly's flood slows him like any ground troop
		# (DDUnit._wade: the water puts a burn out, a stronger slow is kept)
		if arena.terrain.active and arena.terrain.wading(position):
			if status == DDUnit.Status.SLOW and slow_amount >= arena.WADE_SLOW:
				slow_time = maxf(slow_time, arena.WADE_TIME)
			else:
				slow(arena.WADE_SLOW, arena.WADE_TIME)
		var slowed: float = 1.0 - (slow_amount if status == DDUnit.Status.SLOW else 0.0)
		position += dir.normalized() * speed_px * slowed * delta
		if absf(dir.x) > 0.5:
			facing = signf(dir.x)
	queue_redraw()


func _land() -> void:
	if is_instance_valid(target_tower) and not target_tower.dead:
		arena.deal_damage(target_tower, dmg, position)
	var enemy_team := 1 - team
	var steal: float = minf(1.0, float(arena.gold[enemy_team]))
	if steal > 0.0:
		arena.gold[enemy_team] = float(arena.gold[enemy_team]) - steal
	stolen = steal
	arena.banner_flash("Shiesty picks a pocket! %d gold taken" % int(steal))
	# back on the ground: the run home is the dangerous part
	untargetable = false
	arena.roster_ver += 1
	phase = P.RETURN
	clock = 0.0
	bridge_col = _pick_bridge()
	queue_redraw()


## Chosen once, as he lands: the bridge whose half of the board holds fewer
## enemy troops that could attack him. Ties go to the nearer bridge. He never
## changes his mind on the way.
func _pick_bridge() -> float:
	var cols: Array = []
	for br in arena.bridges:
		cols.append(float(br[0]))
	var threat: Array = []
	threat.resize(cols.size())
	threat.fill(0)
	for u in arena.units:
		# checked before the call: a freed entry cannot even be passed as a Node
		if not is_instance_valid(u) or not _can_hit_me(u):
			continue
		# each troop counts against the bridge its lane crosses by
		threat[cols.find(arena.nearest_bridge_col(arena.tile_of(u.position).x))] += 1
	lane_threat = threat
	var least: int = threat.min()
	var mine: float = arena.nearest_bridge_col(arena.tile_of(position).x)
	if int(threat[cols.find(mine)]) == least:
		return mine
	# the quietest bridge; among equals, the one nearest him
	var best := -1
	var here: float = float(arena.tile_of(position).x) + 0.5
	for i in cols.size():
		if int(threat[i]) == least and (best < 0 or absf(float(cols[i]) - here) < absf(float(cols[best]) - here)):
			best = i
	return float(cols[best])


## An enemy troop or building that would pick him as a target.
func _can_hit_me(u: Node) -> bool:
	if not (u is DDUnit) or not is_instance_valid(u) or u.dead or int(u.team) == team:
		return false
	if (float(u.dmg) <= 0.0 and u.shoot_payload.is_empty()) or u.buildings_only or u.phase2:
		return false
	if String(u.kind) == "dragon" and u.flying:
		return false
	return true


## arena.route_point, but always through the bridge he picked.
func _route_home(from_p: Vector2, goal: Vector2) -> Vector2:
	var f: Vector2i = arena.tile_of(from_p)
	var g: Vector2i = arena.tile_of(goal)
	var toward_enemy: bool = g.y < arena.RIVER_TOP and f.y >= arena.RIVER_TOP
	var toward_home: bool = g.y > arena.RIVER_BOTTOM and f.y <= arena.RIVER_BOTTOM
	if not toward_enemy and not toward_home:
		return goal
	var bc: float = bridge_col
	var top: float = float(arena.RIVER_TOP)
	var bottom: float = float(arena.RIVER_BOTTOM)
	# the same crossing as arena.route_point: down the deck's middle line
	var lane: Vector2 = arena.tile_center(bc, top + 0.5).lerp(arena.tile_center(bc, bottom + 0.5), 0.5)
	var far_bank: Vector2 = arena.tile_center(bc, top - 1.2) if toward_enemy else arena.tile_center(bc, bottom + 1.2)
	var off: float = absf(from_p.y - lane.y) if arena.LANDSCAPE else absf(from_p.x - lane.x)
	if off > float(arena.TILE) * (float(arena.bridge_half(bc)) - 0.3):
		return arena.tile_center(bc, bottom + 1.0) if toward_enemy else arena.tile_center(bc, top - 1.0)
	return far_bank


func _escape() -> void:
	arena.stat_shiesty_escaped += 1
	arena.gold[team] = minf(float(arena.gold_max), float(arena.gold[team]) + stolen)
	arena.banner_flash("Shiesty gets away with %d gold" % int(stolen))
	# the card (with the relic: arena.ability_draws) is for the trip itself; the coin is the bonus
	arena.ability_payoff(team)
	_finish()


## Burn and slow, ticked exactly as on a troop (DDUnit.sim_tick).
func _tick_status(delta: float) -> void:
	if burn_pulse > 0.0:
		burn_pulse = maxf(0.0, burn_pulse - delta * 1.7)
	if status == DDUnit.Status.BURN:
		burn_timer -= delta
		if burn_timer <= 0.0:
			burn_timer += 1.0
			var tick_dmg := floorf(burn_stack * DDUnit.BURN_RATE)
			if tick_dmg <= 0.0:
				clear_status()
			else:
				burn_stack = maxf(0.0, burn_stack - tick_dmg)
				burn_ticks += 1
				burn_pulse = 1.0
				arena.deal_damage(self, tick_dmg, position, null, true)
				if dead or burn_ticks >= burn_max_ticks or burn_stack <= 0.0:
					clear_status()
	elif status == DDUnit.Status.SLOW:
		slow_time = maxf(0.0, slow_time - delta)
		if slow_time <= 0.0:
			clear_status()


func clear_status() -> void:
	status = DDUnit.Status.NONE
	slow_amount = 0.0
	slow_time = 0.0
	burn_stack = 0.0
	burn_ticks = 0
	burn_timer = 0.0


## The same rules as DDUnit.slow / apply_burn / add_poison / apply_impulse. In
## the air (untargetable) nothing reaches him.
func slow(amount: float, seconds: float) -> void:
	if dead or untargetable or amount <= 0.0:
		return
	if status != DDUnit.Status.SLOW:
		burn_stack = 0.0
		burn_ticks = 0
		burn_timer = 0.0
	status = DDUnit.Status.SLOW
	slow_amount = amount
	slow_time = maxf(slow_time, seconds)


func apply_burn(amount: float, max_ticks: int = 4) -> void:
	if dead or untargetable or amount <= 0.0:
		return
	if status != DDUnit.Status.BURN:
		slow_amount = 0.0
		slow_time = 0.0
		burn_timer = 1.0
	status = DDUnit.Status.BURN
	burn_stack += amount
	burn_ticks = 0
	burn_max_ticks = maxi(max_ticks, 1)


func add_poison(amount: float) -> void:
	if dead or untargetable or amount <= 0.0:
		return
	if poison <= 0.0:
		poison_timer = DDUnit.POISON_PERIOD
	poison += amount


func apply_impulse(dir: Vector2, tiles: float, duration: float) -> void:
	if dead or untargetable or duration <= 0.0:
		return
	knock_vel = dir.normalized() * (tiles * float(arena.TILE) / duration)
	knock_time = duration
	stunned = 0.0


func take_damage(amount: float, from: Vector2, attacker: Node = null) -> void:
	arena.deal_damage(self, amount, from, attacker)


func apply_damage(taken: float, _from: Vector2 = Vector2.ZERO, _attacker: Node = null, _dot: bool = false, _amount: float = 0.0) -> float:
	if dead or taken <= 0.0 or untargetable:
		return 0.0
	hp -= taken
	if hp <= 0.0:
		var enemy_team := 1 - team
		arena.stat_shiesty_caught += 1
		if stolen > 0.0:
			arena.gold[enemy_team] = minf(float(arena.gold_max), float(arena.gold[enemy_team]) + stolen)
			arena.banner_flash("Shiesty is caught — %d gold recovered" % int(stolen))
		# caught or not, the trip pays a card (with the relic); only the coin has to get home
		arena.ability_payoff(team)
		_finish()
	queue_redraw()
	return taken


func _finish() -> void:
	if dead:
		return
	dead = true
	arena.roster_ver += 1
	arena.unregister(self)
	queue_free()


## Where he is *drawn* on the way out, as an offset from his real position. The
## simulation keeps the plain tower-to-tower arc (nothing can touch him in the
## air, so only the picture changes): for the first TOSS_SCOOP seconds he sits in
## the goblin commander's hand as it scoops him off the ground and swings him
## overhead, and the rest of the flight starts from that hand.
func _launch_offset() -> Vector2:
	if phase != P.LAND or not is_instance_valid(home_tower) or not home_tower.has_method("face_dir"):
		return Vector2.ZERO
	var to: Vector2 = from
	if is_instance_valid(target_tower):
		to = target_tower.position
	var r_c: float = float(home_tower.w) * 0.62
	var face: float = home_tower.face_dir()
	var at: Vector2
	if clock < DDArt.TOSS_SCOOP:
		# in the fist; before the grab he is crouched where the hand comes down
		var p: float = maxf(clock / DDArt.TOSS_SCOOP, 0.4)
		at = home_tower.position + DDArt.commander_toss_hand(r_c, face, p)
	else:
		var start: Vector2 = home_tower.position + DDArt.commander_toss_hand(r_c, face, 1.0)
		var g: float = clampf((clock - DDArt.TOSS_SCOOP) / maxf(0.05, land_time - DDArt.TOSS_SCOOP), 0.0, 1.0)
		at = start.lerp(to, g) - Vector2(0, DDMath.sin(g * PI) * 80.0)
	return at - position


func _draw() -> void:
	var r: float = radius_t * float(arena.TILE)
	var spin := 0.0
	if phase == P.LAND:
		if is_instance_valid(target_tower) and absf(target_tower.position.x - from.x) > 1.0:
			facing = signf(target_tower.position.x - from.x)
		if clock >= DDArt.TOSS_SCOOP:
			# thrown, not jumping: he tumbles once on the way over
			spin = facing * TAU * clampf((clock - DDArt.TOSS_SCOOP) / maxf(0.05, land_time - DDArt.TOSS_SCOOP), 0.0, 1.0)
		draw_set_transform(_launch_offset(), spin, Vector2.ONE)
		draw_arc(Vector2.ZERO, r * 1.2, 0.0, TAU, 20, Color(1.0, 0.9, 0.4, 0.35), 2.0, true)
	DDArt.shiesty(self, r, facing, run_clock, arena.team_ink(int(team)))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# status overlays, drawn as on a troop
	if status == DDUnit.Status.SLOW:
		draw_circle(Vector2.ZERO, r * 1.15, Color(0.18, 0.32, 0.85, 0.45))
		draw_arc(Vector2.ZERO, r * 1.15, 0.0, TAU, 20, Color(0.35, 0.55, 1.0, 0.6), 2.0, true)
	elif status == DDUnit.Status.BURN:
		var c := DDUnit.burn_color(burn_ticks, burn_max_ticks)
		var pulse := 0.2 + 0.5 * burn_pulse
		draw_circle(Vector2.ZERO, r * (1.08 + 0.18 * burn_pulse), Color(c.r, c.g, c.b, pulse))
		draw_arc(Vector2.ZERO, r * (1.08 + 0.18 * burn_pulse), 0.0, TAU, 20,
			Color(c.r, c.g, c.b, 0.5 + 0.4 * burn_pulse), 2.0, true)
	if poison > 0.0:
		DDArt.poison_badge(self, Vector2(-r - 4.0, -r - 4.0), poison, poison_timer / DDUnit.POISON_PERIOD)
	if stunned > 0.0:
		for i in 3:
			var a := clock * 4.0 + float(i) * TAU / 3.0
			draw_circle(Vector2(cos(a), sin(a)) * r * 0.9 + Vector2(0, -r - 16.0), 3.0, Color(1.0, 0.9, 0.35))
	if hp < max_hp:
		var w := r * 2.0
		draw_rect(Rect2(-w * 0.5, -r * 1.6, w, 3.0), Color(0.1, 0.08, 0.12, 0.8), true)
		draw_rect(Rect2(-w * 0.5, -r * 1.6, w * clampf(hp / max_hp, 0.0, 1.0), 3.0), Color(0.5, 0.9, 0.5), true)
