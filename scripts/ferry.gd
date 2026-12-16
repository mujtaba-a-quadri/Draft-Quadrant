extends RefCounted

## The Shelled Nessie's back (card_db "ride"; no class_name: unit.gd preloads
## it and a carrier keeps one in `unit.ferry`).
##
##   seat    the nearest friendly ground troop within `near` tiles jumps on
##           (Ammit's fling: up in an arc, turning over), one at a time
##   shield  while it rides, every hit on the carrier is the rider's
##           (`pass_on`, from unit.take_damage)
##   mode    a melee rider (DDCard.is_melee) takes her into melee: the flippers
##           in place of the beam, until the seat is empty
##   shore   where she can reach nothing more from the water, the rider hops
##           off onto the bank
##
## A rider's position is exactly the carrier's (unit._notification moves it
## along); only its picture is lifted onto the shell (unit.seat_lift).

var body: DDUnit = null
var cfg: Dictionary = {}

var rider: Node = null
var seated := false
var flippers := false
## what the flippers replaced, put back when the seat empties
var beam_stats: Dictionary = {}
## Her reach changed, so she picks again on her next tick. Never cleared on the
## spot: the seat can empty in the middle of her own step or swing.
var retarget := false

## the jump under way: on (hop_to INF: the seat, wherever it has got to) or
## off onto the bank (hop_to: the spot)
var hop: Node = null
var hop_t := 0.0
var hop_from := Vector2.ZERO
var hop_to := Vector2.INF
var hop_lift := 0.0


func setup(u: DDUnit, ride: Dictionary) -> void:
	body = u
	cfg = ride
	# the rider goes wherever she is moved, whoever moves her
	body.set_notify_local_transform(true)


func carrying() -> bool:
	return seated and is_instance_valid(rider) and not rider.dead


func tick(delta: float) -> void:
	if seated and not carrying():
		# it was taken off the board without dying (an elite clearing the side)
		released()
	if retarget:
		retarget = false
		body.target = null
	if hop_t > 0.0:
		_tick_hop(delta)
		return
	if seated or body.stunned > 0.0 or body.knock_time > 0.0:
		return
	var pick := _nearest_passenger()
	if pick != null:
		_start_hop(pick, pick.position, Vector2.INF)
		pick.board_from = pick.position
		_tick_hop(delta)


func _nearest_passenger() -> Node:
	var best: Node = null
	var best_d := INF
	var near: float = float(cfg["near"])
	for u in body.arena.units:
		if not is_instance_valid(u) or not (u is DDUnit) or u == body or int(u.team) != body.team:
			continue
		var d: float = body.arena.tiles_between(body.position, u.position)
		# a body too wide to get its middle that close (the Dragon) boards on
		# contact: separate_units holds the two 0.85 of their radii apart
		var limit: float = maxf(near, (body.radius_t + float(u.radius_t)) * 0.85 + 0.05)
		if d < best_d and d <= limit + 0.0001 and u.can_board() and not _no_way_on(u):
			best = u
			best_d = d
	return best


## Nowhere to take `u`: she is at the end of the water and, carrying it, could
## hit nothing from there (it would be put straight back on the bank).
func _no_way_on(u: Node) -> bool:
	var goal = body.target
	if not body.swimmer or not is_instance_valid(goal) or not goal.is_tower():
		return false
	var can_hit: bool
	if DDCard.is_melee(String(u.kind)):
		# on her flippers she would measure the shore exactly
		can_hit = body.shore_gap(goal) <= _melee_stop(u) - 0.03
	else:
		can_hit = body.arena.terrain.swim_gap(goal.position, float(goal.get_radius_t()), body.radius_t) <= body.reach + 0.1
	return not can_hit and _at_waters_end(goal)


## As near to `goal` as the water goes: where beam or flippers swim to for it.
func _at_waters_end(goal: Node) -> bool:
	var arena = body.arena
	var here: Vector2i = arena.tile_of(body.position)
	return here == arena.terrain.nearest_swim_tile(goal.position) or here == arena.tile_of(arena.terrain.wet_point(goal.position))


# ------------------------------------------------------------------- the jump

func _start_hop(u: Node, from: Vector2, to: Vector2) -> void:
	hop = u
	hop_from = from
	hop_to = to
	hop_t = 0.0001
	hop_lift = seat_lift_for(u)
	u.begin_hop(body)
	if absf(u.position.x - body.position.x) > 1.0:
		u.facing = signf(body.position.x - u.position.x)


## How far up her picture a rider's middle sits, in pixels.
func seat_lift_for(u: Node) -> float:
	var tile := float(body.arena.TILE)
	return DDArt.nessie_seat(body.radius_t * tile) + float(u.radius_t) * tile * 0.6


func _tick_hop(delta: float) -> void:
	if not is_instance_valid(hop) or hop.dead:
		_hop_over()
		return
	var total: float = maxf(0.1, float(cfg["jump_time"]))
	hop_t += delta
	var k: float = clampf(hop_t / total, 0.0, 1.0)
	var aboard: bool = hop_to == Vector2.INF
	var end: Vector2 = body.position + Vector2(0.0, -hop_lift) if aboard else hop_to
	var up: float = float(cfg["height"]) * float(body.arena.TILE) * 4.0 * k * (1.0 - k)
	hop.position = hop_from.lerp(end, k) + Vector2(0.0, -up)
	# one whole turn, so it comes down feet first
	hop.rotation = TAU * k * hop.facing
	hop.queue_redraw()
	if k < 1.0:
		return
	var u: Node = hop
	_hop_over()
	u.end_hop()
	if aboard:
		_seat(u)
	else:
		u.position = end


func _hop_over() -> void:
	hop = null
	hop_t = 0.0


## The jump cut short (she died, or went into Ammit's mouth).
func cancel_hop() -> void:
	if hop_t <= 0.0:
		return
	if is_instance_valid(hop) and not hop.dead:
		hop.abort_hop()
	_hop_over()


# ------------------------------------------------------------------- the seat

func _seat(u: Node) -> void:
	# read before mount_up widens its body to the shell
	var melee: bool = DDCard.is_melee(String(u.kind))
	var close: float = _melee_stop(u) if melee else 0.0
	rider = u
	seated = true
	u.mount_up(body, hop_lift)
	if melee:
		_use_flippers(close)


## How near (edge to edge) she closes for this rider: flipper reach, less if
## the rider's own is shorter. A rider that measures from the centre, or has no
## reach of its own (the frog), gets her right up against the target.
func _melee_stop(u: Node) -> float:
	var r: float = float(u.reach)
	if not u.sword_cfg.is_empty() or not u.needle_cfg.is_empty():
		r = 0.0
	elif not u.spear_cfg.is_empty():
		r = float(u.spear_cfg["sword_reach"])
	var fl: Dictionary = cfg["flippers"]
	return clampf(r, float(fl["closest"]), float(fl["reach"]))


func _use_flippers(close: float) -> void:
	flippers = true
	beam_stats = {"dmg": body.dmg, "reach": body.reach, "interval": body.interval,
		"beam": body.beam, "hits_air": body.hits_air, "exact_shore": body.exact_shore}
	var fl: Dictionary = cfg["flippers"]
	# an upgraded copy's flippers are raised by as much as its beam
	body.dmg *= float(fl["dmg"]) / float(DDCard.get_card(body.kind)["dmg"])
	body.interval = float(fl["interval"])
	body.reach = close
	body.beam = false
	body.hits_air = false
	body.exact_shore = body.swimmer
	retarget = true


## The seat is empty (the rider died or left it).
func released() -> void:
	seated = false
	rider = null
	if not flippers:
		return
	flippers = false
	for k in beam_stats:
		body.set(k, beam_stats[k])
	retarget = true


## A hit on her while she carries: the rider takes it, whatever it is (a blow,
## a splash, a burn or poison tick, the drone).
func pass_on(amount: float, from: Vector2, attacker: Node, dot: bool = false) -> void:
	var u: Node = rider
	var before: float = maxf(float(u.hp), 0.0)
	body.arena.deal_damage(u, amount, from, attacker, dot)
	if body.drone_biting:
		# the drone is in her, but this is the damage it did
		body.drone_dealt += maxf(0.0, before - maxf(float(u.hp), 0.0))


## She is leaving the board: whoever is on or jumping at her back is let go.
func drop_all() -> void:
	cancel_hop()
	if carrying():
		rider.dismount()


# ---------------------------------------------------------------------- shore

## Out of reach of `goal`: if it is a tower she cannot get at from the water and
## she is as near as the water goes, the rider jumps off onto the bank and
## carries on by land (an elite's dry half; the commander behind channels is
## reached by water, terrain.add_ruin_channel).
func consider_shore(goal: Node) -> void:
	if not body.swimmer or hop_t > 0.0 or not carrying():
		return
	if not goal.is_tower() or body._reachable(goal):
		return
	if not _at_waters_end(goal):
		return
	if int(rider.state) == DDUnit.S.ATTACK:
		return
	var bank := _bank_toward(goal.position)
	if bank == Vector2.INF:
		return
	var u: Node = rider
	var start: Vector2 = body.position + Vector2(0.0, -float(u.seat_lift))
	# once put ashore it walks: never back onto a back
	u.dismount(INF)
	u.board_from = bank
	_start_hop(u, start, bank)


func _bank_toward(goal: Vector2) -> Vector2:
	var arena = body.arena
	var here: Vector2i = arena.tile_of(body.position)
	var most: float = float(cfg["bank"])
	var span := int(ceilf(most))
	var best := Vector2.INF
	var best_d := INF
	for dy in range(-span, span + 1):
		for dx in range(-span, span + 1):
			var t := here + Vector2i(dx, dy)
			if not arena.valid_tile(t) or arena.is_water(t) or arena.terrain.swim_tiles.has(t):
				continue
			if arena.building_at(t) != null:
				continue
			var c: Vector2 = arena.tile_center(float(t.x) + 0.5, float(t.y) + 0.5)
			if arena.tiles_between(body.position, c) > most or _in_tower(c):
				continue
			var d := c.distance_squared_to(goal)
			if d < best_d:
				best = c
				best_d = d
	return best


func _in_tower(at: Vector2) -> bool:
	for tw in body.arena.towers:
		if is_instance_valid(tw) and not tw.dead and body.arena.tiles_between(at, tw.position) < float(tw.get_radius_t()):
			return true
	return false
