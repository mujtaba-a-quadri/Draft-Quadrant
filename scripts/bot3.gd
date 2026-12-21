class_name DDBot3
extends DDBot2

## Bot v3 — builds on v2, adapts to gold standing, and casts spells smarter.
##
## Gold standing: own gold value minus opponent's, where a side's gold value includes
## held gold plus the field value of its troops and buildings (cost × hp_ratio).
##
## Modes based on standing:
##   DEFEND   (≤ −1.0): play on own half only, rows 19–29 (team 0) or 0–10 (team 1)
##   ATTACK   (≥ +1.0): troops go to bridge/enemy half when no enemy on own half
##   HOLD     otherwise: play as v2 would
##
## Spells:
##   Fireball/Snowball: predict positions 0.75s + travel time ahead
##   Gold rule: only cast if gold value killed > spell cost
##   Snowball: need 2 troops in roll, 1 in burst
##   Firebolt: prefer units with 1 burn tick left

const DEFEND_STANDING := -1.0
const ATTACK_STANDING := 1.0
const DEFEND_ROWS_LOW := 19  # team 0 rows
const DEFEND_ROWS_HIGH := 29
const ATTACK_ROWS_LOW := 0   # team 1 rows
const ATTACK_ROWS_HIGH := 10

# Token/summon kinds that don't count for gold value
const TOKEN_KINDS := [
	"parasite1", "parasite2", "parasite3", "parasite4",
	"ratbones", "raptorbones", "spiderling", "ant",
	"shiesty", "tentacle", "enkidu", "mantisf",
]

# Push tracking
var push_start_frame := -1
var push_peak_value := 0.0
var push_tower_hp_start := 0.0
var max_push_value := 0.0
var max_push_dmg := 0.0

# Position/velocity tracking for prediction
var _last_positions: Dictionary = {}  # instance_id -> position
var _velocities: Dictionary = {}  # instance_id -> Vector2


## With a full purse (DDBot2._force_spend): ahead or even, attack as v2 does;
## behind, put a building or a ranged troop down at home instead.
const HOME_ROW := 20.5   ## player 0's; mirrored for player 1
const HOLDS_HOME := 100.0


func _holds_home(kind: String) -> bool:
	var roles: Array = DDBotMatrix.roles_of(kind)
	return _get_mode(gold_standing()) == "defend" and (roles.has("building") or roles.has("ranged"))


func _force_row(kind: String) -> float:
	if _holds_home(kind):
		return HOME_ROW if player == 0 else float(DDBoard.GRID_H) - HOME_ROW
	return super._force_row(kind)


func _force_bonus(kind: String) -> float:
	return HOLDS_HOME if _holds_home(kind) else 0.0


func _perceive() -> void:
	super._perceive()
	_tick_push()
	_tick_positions()


func _tick_positions() -> void:
	# Track positions and calculate velocities of all enemy units
	var current: Dictionary = {}
	for e in arena.enemy_units(player):
		if not is_instance_valid(e) or e.dead:
			continue
		current[e.get_instance_id()] = e.position
	
	# Update velocities based on position changes
	for id in current:
		var prev: Vector2 = _last_positions.get(id, Vector2.ZERO)
		if _last_positions.has(id):
			_velocities[id] = Vector2(current[id]) - prev
		_last_positions[id] = Vector2(current[id])
	
	# Clean up dead units from tracking
	var to_remove: Array = []
	for id in _last_positions:
		if not current.has(id):
			to_remove.append(id)
	for id in to_remove:
		_last_positions.erase(id)
		_velocities.erase(id)


func _tick_push() -> void:
	var enemy_on_half: bool = false
	var current_push_value: float = 0.0
	for e in arena.enemy_units(player):
		if not is_instance_valid(e) or e.dead:
			continue
		if _on_my_half(e.position):
			enemy_on_half = true
			current_push_value += _unit_gold_value(e)
	
	if enemy_on_half:
		if push_start_frame < 0:
			push_start_frame = int(arena.sim_frame)
			push_tower_hp_start = _my_towers_total_hp()
		push_peak_value = maxf(push_peak_value, current_push_value)
	else:
		if push_start_frame >= 0:
			# Push ended
			var hp_lost: float = push_tower_hp_start - _my_towers_total_hp()
			if push_peak_value > max_push_value:
				max_push_value = push_peak_value
				max_push_dmg = maxf(0.0, hp_lost)
			push_start_frame = -1
			push_peak_value = 0.0
			push_tower_hp_start = 0.0


func _my_towers_total_hp() -> float:
	var total: float = 0.0
	for tw in arena.towers:
		if is_instance_valid(tw) and not tw.dead and int(tw.team) == player:
			total += float(tw.hp)
	return total


## Gold standing: my gold value minus opponent's.
## A unit's value: cost × (hp / max_hp), including overheal.
## Only units directly deployed from cards count (not summons/tokens).
func gold_standing() -> float:
	var my_value: float = float(arena.gold[player])
	var opp_value: float = float(arena.gold[1 - player])
	
	for u in arena.units:
		if not is_instance_valid(u) or u.dead:
			continue
		if int(u.team) == player:
			my_value += _unit_gold_value(u)
		else:
			opp_value += _unit_gold_value(u)
	
	return my_value - opp_value


func _unit_gold_value(u: Node) -> float:
	# Towers don't count
	if u.is_tower():
		return 0.0
	
	var kind_v: Variant = u.get("kind")
	if kind_v == null or String(kind_v) == "":
		return 0.0
	var kind: String = String(kind_v)
	
	# Token/summon kinds don't count
	for tk in TOKEN_KINDS:
		if kind == tk:
			return 0.0
	
	# Cards with cost 0 don't count (except special cases)
	var card_data: Dictionary = DDCard.get_card(kind)
	if card_data.is_empty():
		return 0.0
	
	var cost: float = float(card_data.get("cost", 0))
	if cost <= 0.0:
		return 0.0
	
	var hp: float = float(u.get("hp")) if u.get("hp") != null else 0.0
	var max_hp: float = float(u.get("max_hp")) if u.get("max_hp") != null else 1.0
	if max_hp <= 0.0:
		max_hp = 1.0
	
	return cost * (hp / max_hp)


func _decide_scored() -> void:
	var hand: Array = arena.hands[player]
	if hand.is_empty():
		return
	
	_perceive()
	_choose_state()
	
	var standing: float = gold_standing()
	var mode: String = _get_mode(standing)
	
	var scored: Array = []
	for i in hand.size():
		var kind: String = String(hand[i])
		if float(arena.gold[player]) < float(DDCard.cost(kind)):
			continue
		if arena.card_locked(player, i):
			continue
		if DDCard.get_card(kind).has("dominion"):
			continue
		
		var anchors: Array = _anchors_v3(kind, mode, standing)
		for pos in anchors:
			if not arena.can_deploy(player, kind, pos):
				continue
			var s: float = _score_v3(kind, pos, mode, standing)
			if s <= 0.0:
				continue
			scored.append({"score": s, "kind": kind, "pos": pos, "index": i})
	
	last_scores = scored
	if scored.is_empty():
		return
	
	scored.sort_custom(func(a, b): return float(a["score"]) > float(b["score"]))
	if float(scored[0]["score"]) < MIN_SCORE:
		return
	
	var k: int = 1 if state == St.DEFEND else mini(3, scored.size())
	var chosen: Dictionary = scored[0]
	if k > 1:
		var weights: Array = []
		var total: float = 0.0
		for j in k:
			var w: float = DDMath.exp(float(scored[j]["score"]) / 1.6)
			weights.append(w)
			total += w
		var roll: float = rng.randf() * total
		for j in k:
			roll -= float(weights[j])
			if roll <= 0.0:
				chosen = scored[j]
				break
	
	pending_kind = String(chosen["kind"])
	pending_pos = chosen["pos"]
	hover_index = int(chosen["index"])
	armed = true
	arm_t = TELEGRAPH_TIME + rng.randf() * 0.2


func _get_mode(standing: float) -> String:
	if standing <= DEFEND_STANDING:
		return "defend"
	elif standing >= ATTACK_STANDING:
		return "attack"
	return "normal"


func _anchors_v3(kind: String, mode: String, standing: float) -> Array:
	var spell: bool = DDCard.casts_like_spell(kind)
	var out: Array = []
	
	if mode == "defend":
		# Defend: only own half, restricted rows
		var intent: Array = []
		if danger_at != Vector2.INF:
			intent.append(danger_at)
			if not spell:
				intent.append(_toward_home(danger_at, 2.0))
		for p in intent:
			var constrained: Vector2 = _constrain_to_defend_rows(p)
			if spell:
				out.append(_jitter(constrained, 1.0))
			else:
				var legal: Vector2 = _legal_near(kind, constrained)
				if legal != Vector2.INF:
					out.append(legal)
		return out
	
	elif mode == "attack":
		# Attack: if no enemy on own half, send troops to bridge/enemy half
		var enemy_on_half: bool = _has_enemy_on_my_half()
		if not enemy_on_half and not spell:
			# Target enemy half / bridges
			var tw: Node = target_tower if target_tower != null else _weakest_enemy_tower()
			if tw != null:
				var lane: float = float(arena.tile_of(tw.position).x)
				var forward_row: float = 12.5 if player == 0 else 17.5
				out.append(arena.tile_center(lane, forward_row))
				out.append(arena.tile_center(lane + 1.5, forward_row + (1.2 if player == 0 else -1.2)))
				return out
	
	# Fall back to v2 anchors
	return _anchors(kind)


func _constrain_to_defend_rows(pos: Vector2) -> Vector2:
	var t: Vector2i = arena.tile_of(pos)
	var row: int = t.y
	
	if player == 0:
		# Team 0: rows 19-29
		if row < DEFEND_ROWS_LOW:
			row = DEFEND_ROWS_LOW
		elif row > DEFEND_ROWS_HIGH:
			row = DEFEND_ROWS_HIGH
	else:
		# Team 1: rows 0-10
		if row > ATTACK_ROWS_HIGH:
			row = ATTACK_ROWS_HIGH
		elif row < ATTACK_ROWS_LOW:
			row = ATTACK_ROWS_LOW
	
	return arena.tile_center(float(t.x), float(row))


func _has_enemy_on_my_half() -> bool:
	for e in arena.enemy_units(player):
		if not is_instance_valid(e) or e.dead:
			continue
		if _on_my_half(e.position):
			return true
	return false


func _score_v3(kind: String, pos: Vector2, mode: String, standing: float) -> float:
	var spell: bool = DDCard.casts_like_spell(kind)
	
	# Spell-specific scoring for v3
	if spell:
		if kind == "fireball":
			return _score_fireball_v3(pos)
		elif kind == "snowball":
			return _score_snowball_v3(pos)
		elif kind == "firebolt":
			return _score_firebolt_v3(pos)
		return _score_spell(kind, pos, DDCard.get_card(kind))
	
	# Troop/building scoring
	var s: float = super._score(kind, pos)
	
	if mode == "defend":
		# Heavily penalize plays not near threats
		var near_threat: bool = false
		for t in threats:
			if arena.tiles_between(pos, t["pos"]) < DEFEND_RADIUS:
				near_threat = true
				break
		if not near_threat:
			s *= 0.3
	
	return s


func _score_fireball_v3(pos: Vector2) -> float:
	# Predict positions 0.75s + travel time ahead
	var travel_time: float = 0.5  # Fireball flight time
	var predict_time: float = 0.75 + travel_time
	const FIREBALL_RADIUS: float = 2.2
	
	var total_gold_value: float = 0.0
	
	for e in arena.enemy_entities(player):
		if not is_instance_valid(e) or e.dead:
			continue
		var pred_pos: Vector2 = _predict_position(e, predict_time)
		var dist: float = arena.tiles_between(pos, pred_pos)
		var e_radius: float = float(e.get_radius_t())
		
		if dist <= FIREBALL_RADIUS + e_radius * 0.5:
			# Will hit this target
			var will_die: bool = _fireball_will_kill(e)
			if will_die:
				var gv: float = _unit_gold_value_full_hp(e)
				total_gold_value += gv
	
	# Add tower value
	for tw in arena.towers:
		if not is_instance_valid(tw) or tw.dead or int(tw.team) == player:
			continue
		var dist2: float = arena.tiles_between(pos, tw.position)
		if dist2 <= FIREBALL_RADIUS + 1.0:
			total_gold_value += 1.5  # Tower gold value
	
	# Gold rule: only cast if gold killed > cost (5)
	var cost: float = 5.0
	if total_gold_value <= cost:
		return 0.0
	
	# Score based on excess gold value
	return (total_gold_value - cost) * 2.0


func _score_snowball_v3(pos: Vector2) -> float:
	# Snowball rolls from pos in the direction it was cast
	# Predict positions and check roll + burst hits
	var predict_time: float = 0.75 + 0.5  # flight + some roll time
	
	var roll_hits: Array = []
	var burst_hits: Array = []
	var total_gold_value: float = 0.0
	
	# Get cast direction from bot's perspective
	var direction: float = 1.0 if player == 0 else -1.0
	
	for e in arena.enemy_entities(player):
		if not is_instance_valid(e) or e.dead:
			continue
		var pred_pos: Vector2 = _predict_position(e, predict_time)
		
		# Check if in roll path (lane)
		var row_y: float = pos.y
		var e_row: float = pred_pos.y
		var lane_half: float = 1.0 * 0.5 * float(arena.TILE)  # Initial height
		var in_lane: bool = absf(e_row - row_y) <= lane_half + float(arena.TILE) * 0.5
		
		if in_lane:
			# Check roll hit
			var dx: float = (pred_pos.x - pos.x) * direction
			if dx >= 0.0 and dx <= 8.0 * float(arena.TILE):  # 8 tiles roll
				roll_hits.append(e)
			
			# Check burst hit (at end of roll)
			var burst_x: float = pos.x + direction * 8.0 * float(arena.TILE)
			var to_burst: float = (pred_pos.x - burst_x) * direction
			if absf(to_burst) <= 2.0 * float(arena.TILE):
				burst_hits.append(e)
	
	# Snowball needs: 2 troops in roll, 1 in burst
	var troop_roll: int = 0
	var troop_burst: int = 0
	for e in roll_hits:
		if not e.is_tower():
			troop_roll += 1
	for e in burst_hits:
		if not e.is_tower():
			troop_burst += 1
	
	if troop_roll < 2 or troop_burst < 1:
		return 0.0
	
	# Calculate gold value
	for e in roll_hits:
		if _snowball_will_kill(e, true):  # roll hit
			total_gold_value += _unit_gold_value_full_hp(e)
	for e in burst_hits:
		if _snowball_will_kill(e, false):  # burst hit
			total_gold_value += _unit_gold_value_full_hp(e)
	
	# Tower value: 1.5 per enemy tower in the roll path or the burst (counted
	# once). enemy_entities() already holds the enemy towers, so they are in
	# roll_hits / burst_hits whenever the snowball would reach them.
	var towers_hit: Array = []
	for e in roll_hits + burst_hits:
		if e.is_tower() and not towers_hit.has(e):
			towers_hit.append(e)
	total_gold_value += 1.5 * float(towers_hit.size())
	
	# Gold rule: cost is 3
	var cost: float = 3.0
	if total_gold_value <= cost:
		return 0.0
	
	return (total_gold_value - cost) * 2.0


func _score_firebolt_v3(pos: Vector2) -> float:
	# Firebolt doesn't use gold rule, but prefers units with 1 tick left
	var best_target: Node = null
	var best_priority: int = -1
	
	for e in arena.enemy_entities(player):
		if not is_instance_valid(e) or e.dead:
			continue
		
		# Skip if burning but no tick yet
		var status: Variant = e.get("status")
		var burn_ticks: Variant = e.get("burn_ticks")
		
		if status == DDUnit.Status.BURN and burn_ticks != null and int(burn_ticks) == 0:
			continue
		
		var priority: int = 0
		# Highest priority: 1 tick left
		if status == DDUnit.Status.BURN and burn_ticks != null:
			var burn_max: Variant = e.get("burn_max_ticks")
			if burn_max != null and int(burn_ticks) == int(burn_max) - 1:
				priority = 2
				# Prefer later timer (more time before tick)
				var timer: float = float(e.get("burn_timer")) if e.get("burn_timer") != null else 0.0
				priority += int(timer * 10.0)
		
		if priority > 0 and priority > best_priority:
			best_priority = priority
			best_target = e
	
	# If no burning target, target any valid enemy
	if best_target == null:
		for e in arena.enemy_entities(player):
			if not is_instance_valid(e) or e.dead:
				continue
			best_target = e
			break
	
	if best_target == null:
		return 0.0
	
	# Base score for valid target
	return 2.5 + float(best_priority) * 0.5


func _predict_position(e: Node, time: float) -> Vector2:
	if not is_instance_valid(e) or e.dead:
		return e.position if is_instance_valid(e) else Vector2.ZERO
	
	# Stationary units/buildings stay put
	if e.is_tower() or e.get("stationary") == true:
		return e.position
	
	# Moving units: predict based on tracked velocity
	var id: int = e.get_instance_id()
	var velocity: Vector2 = _velocities.get(id, Vector2.ZERO)
	if velocity == Vector2.ZERO:
		return e.position
	
	return e.position + velocity * time


func _fireball_will_kill(e: Node) -> bool:
	if not is_instance_valid(e) or e.dead:
		return false
	
	var hp: float = float(e.get("hp"))
	if hp <= 0:
		return false
	
	# Fireball: 40 direct hit + 70 burn = 110 total (70 burn ticks: 28+16+10+6=60)
	var direct_dmg: float = 40.0
	var burn_dmg: float = 60.0  # Total burn damage
	
	var victim_team: int = int(e.get("team"))
	if victim_team >= 0 and victim_team <= 1:
		direct_dmg = arena.scale_hit(direct_dmg, victim_team)
		burn_dmg = arena.scale_hit(burn_dmg, victim_team)
	
	var total_dmg: float = direct_dmg + burn_dmg
	return hp <= total_dmg


func _snowball_will_kill(e: Node, roll: bool) -> bool:
	if not is_instance_valid(e) or e.dead:
		return false
	
	var hp: float = float(e.get("hp"))
	if hp <= 0:
		return false
	
	# Roll damage: ~40 (4 tiles avg height × 10)
	# Burst: 30
	var dmg: float = 40.0 if roll else 30.0
	
	var victim_team: int = int(e.get("team"))
	if victim_team >= 0 and victim_team <= 1:
		dmg = arena.scale_hit(dmg, victim_team)
	
	return hp <= dmg


func _unit_gold_value_full_hp(u: Node) -> float:
	var kind_v: Variant = u.get("kind")
	if kind_v == null or String(kind_v) == "":
		return 0.0
	var kind: String = String(kind_v)
	var card_data: Dictionary = DDCard.get_card(kind)
	if card_data.is_empty():
		return 0.0
	var cost: float = float(card_data.get("cost", 0))
	if cost <= 0.0:
		return 0.0
	return cost  # Full HP value = cost


func get_push_stats() -> Dictionary:
	return {"push": max_push_value, "push_dmg": max_push_dmg}
