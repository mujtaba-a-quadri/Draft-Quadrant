class_name DDBotSim
extends Node

## Headless A/B harness for bot tuning.
##
##   godot --headless --path . --fixed-fps 60 -- --botsim=<seed>
##
## Player 0 and player 1 both run a bot; one of them is DDBot2 and the other the
## baseline DDBot. Which side is decided by seed parity, so running even numbers
## of seeds cancels lane bias. Prints one BOTSIM line and quits.
##
##   --botsim3=<seed>: v3 vs v1
##   --botsim3v2=<seed>: v3 vs v2

const TIME_LIMIT := 170.0   ## safety net; the arena ends a 150 s match itself

var arena = null
var seed_value := 0
var v2_team := 0
var v3_team := -1
var mode := ""  # "", "v3", "v3v2"
var elapsed := 0.0
var started := false


func setup(a, s: int) -> void:
	arena = a
	seed_value = s


func _ready() -> void:
	if mode == "v3":
		_setup_v3(seed_value)
	elif mode == "v3v2":
		_setup_v3v2(seed_value)
	elif seed_value >= 100:
		_control(seed_value - 100)
		return
	else:
		_setup_v2(seed_value)


func _setup_v2(s: int) -> void:
	v2_team = s % 2
	var v1_team := 1 - v2_team
	arena.bot_players = [true, true]
	arena.match_over = false
	arena.winner = -1
	arena._build_decks(s * 977 + 31)
	var ability_first := int(float(s) / 2.0) % 2 == 0
	arena.ability = ["tentacle", "shiesty"] if ability_first else ["shiesty", "tentacle"]
	# the jelly's half is flooded: the board follows the commanders
	arena.apply_terrain()
	# Set up bots manually: v1 (DDBot) and v2 (DDBot2)
	_setup_both_bots_custom(v1_team, "v1", v2_team, "v2", s)
	started = true
	print("BOTSIM start seed=%d v2=%d" % [s, v2_team])


## Set up two custom bots: team_a gets bot_a ("v1"=DDBot, "v2"=DDBot2, "v3"=DDBot3), same for team_b.
func _setup_both_bots_custom(team_a: int, bot_a: String, team_b: int, bot_b: String, seed: int) -> void:
	# Clear any existing bots
	for old in arena.bots:
		if old != null and is_instance_valid(old):
			old.enabled = false
			old.queue_free()
	arena.bots = [null, null]
	
	for p in 2:
		var bot_type := bot_a if p == team_a else bot_b
		var b: Node = null
		match bot_type:
			"v1":
				b = DDBot.new()
			"v2":
				b = DDBot2.new()
			"v3":
				b = DDBot3.new()
		if b != null:
			# seeds as before the v3 change: v1 keeps arena._setup_bots' seed, v2 and v3 share v2's
			b.setup(arena, p, (9001 + p * 7) if bot_type == "v1" else (4242 + seed * 13))
			b.enabled = true
			arena.add_child(b)
			arena.bots[p] = b


func _setup_v3(s: int) -> void:
	# v3 vs v1: v3 takes team s % 2
	v3_team = s % 2
	var v1_team := 1 - v3_team
	arena.bot_players = [true, true]
	arena.match_over = false
	arena.winner = -1
	arena._build_decks(s * 977 + 31)
	var ability_first := int(float(s) / 2.0) % 2 == 0
	arena.ability = ["tentacle", "shiesty"] if ability_first else ["shiesty", "tentacle"]
	# the jelly's half is flooded: the board follows the commanders
	arena.apply_terrain()
	# Set up bots manually: v1 (DDBot) and v3 (DDBot3)
	_setup_both_bots_custom(v1_team, "v1", v3_team, "v3", s)
	started = true
	print("BOTSIM start seed=%d v3=%d" % [s, v3_team])


func _setup_v3v2(s: int) -> void:
	# v3 vs v2: both get same seed, v3 takes team s % 2
	v3_team = s % 2
	v2_team = 1 - v3_team
	arena.bot_players = [true, true]
	arena.match_over = false
	arena.winner = -1
	arena._build_decks(s * 977 + 31)
	var ability_first := int(float(s) / 2.0) % 2 == 0
	arena.ability = ["tentacle", "shiesty"] if ability_first else ["shiesty", "tentacle"]
	# the jelly's half is flooded: the board follows the commanders
	arena.apply_terrain()
	# Set up bots manually: v2 and v3
	_setup_both_bots_custom(v2_team, "v2", v3_team, "v3", s)
	started = true
	print("BOTSIM start seed=%d v3=%d v2=%d" % [s, v3_team, v2_team])


func _control(s: int) -> void:
	seed_value = s
	v2_team = -1
	arena.bot_players = [true, true]
	arena.match_over = false
	arena.winner = -1
	arena._build_decks(s * 977 + 31)
	arena.ability = ["tentacle", "shiesty"] if int(float(s) / 2.0) % 2 == 0 else ["shiesty", "tentacle"]
	# the jelly's half is flooded: the board follows the commanders
	arena.apply_terrain()
	# Control run: v1 vs v1
	_setup_both_bots_custom(0, "v1", 1, "v1", s)
	started = true
	print("BOTSIM start seed=%d v2=-1" % seed_value)


func _process(delta: float) -> void:
	if arena == null or not started:
		return
	elapsed += delta
	if arena.match_over or elapsed >= TIME_LIMIT:
		_finish()


func _finish() -> void:
	started = false
	set_process(false)
	var hp := [0.0, 0.0]
	var towers_left := [0, 0]
	for tw in arena.towers:
		if is_instance_valid(tw) and not tw.dead:
			hp[int(tw.team)] += float(tw.hp)
			towers_left[int(tw.team)] += 1
	var plays := [0, 0]
	var spent := [0.0, 0.0]
	for p in 2:
		if arena.bots[p] != null and is_instance_valid(arena.bots[p]):
			plays[p] = int(arena.bots[p].plays)
			spent[p] = float(arena.bots[p].gold_spent)
	
	if mode == "v3" or mode == "v3v2":
		# v3 result line with push tracking
		var push_val: float = 0.0
		var push_dmg: float = 0.0
		if arena.bots[v3_team] != null and is_instance_valid(arena.bots[v3_team]):
			var stats: Dictionary = arena.bots[v3_team].get_push_stats()
			push_val = stats["push"]
			push_dmg = stats["push_dmg"]
		print("BOTSIM result seed=%d v3=%d winner=%d time=%.1f hp0=%.0f hp1=%.0f tow0=%d tow1=%d plays0=%d plays1=%d gold0=%.0f gold1=%.0f push=%.1f push_dmg=%d" % [
			seed_value, v3_team, int(arena.winner), elapsed, hp[0], hp[1],
			towers_left[0], towers_left[1], plays[0], plays[1], spent[0], spent[1],
			push_val, int(push_dmg)])
	else:
		print("BOTSIM result seed=%d v2=%d winner=%d time=%.1f hp0=%.0f hp1=%.0f tow0=%d tow1=%d plays0=%d plays1=%d gold0=%.0f gold1=%.0f" % [
			seed_value, v2_team, int(arena.winner), elapsed, hp[0], hp[1],
			towers_left[0], towers_left[1], plays[0], plays[1], spent[0], spent[1]])
	get_tree().quit()
