class_name DDBotSim
extends Node

## Headless A/B harness for bot tuning. Each mode is a match config
## (DDMatchSim.base_config) the arena starts from; this node then watches the
## match and prints one BOTSIM line when it ends.
##
##   godot --headless --path . --fixed-fps 60 -- --botsim=<seed>
##
##   --botsim=<seed>      v2 vs v1, v2 on team seed % 2 (even numbers of seeds
##                        cancel lane bias)
##   --botsim=<100+seed>  control: v1 vs v1 (is it the bot or the side?)
##   --botsim3=<seed>     v3 vs v1, v3 on team seed % 2
##   --botsim3v2=<seed>   v3 vs v2, v3 on team seed % 2
##
## Decks come from the seed and the two abilities are handed out evenly across
## seeds, so neither bot gets the better hero power. v1 keeps the arena's bot
## seed (9001 + 7 x team); v2 and v3 get 4242 + 13 x seed.

const TIME_LIMIT := 170.0   ## safety net; the arena ends a 150 s match itself

var arena = null
var seed_value := 0
var v2_team := 0
var v3_team := -1
var mode := ""  # "", "v3", "v3v2"
var elapsed := 0.0
var started := false


## The config for whichever --botsim flag is on the command line, or {}.
static func config_from_args() -> Dictionary:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--botsim="):
			return config_for("", int(a.substr(9)))
		if a.begins_with("--botsim3="):
			return config_for("v3", int(a.substr(10)))
		if a.begins_with("--botsim3v2="):
			return config_for("v3v2", int(a.substr(12)))
	return {}


## One harness match as a config. mode "" with seed >= 100 is the control.
static func config_for(p_mode: String, s: int) -> Dictionary:
	var base := s - 100 if (p_mode == "" and s >= 100) else s
	var bots := ["v1", "v1"]
	if p_mode == "" and s < 100:
		bots[s % 2] = "v2"
	elif p_mode == "v3":
		bots[s % 2] = "v3"
	elif p_mode == "v3v2":
		bots[s % 2] = "v3"
		bots[1 - s % 2] = "v2"
	var seeds := [0, 0]
	for p in 2:
		seeds[p] = (9001 + p * 7) if bots[p] == "v1" else (4242 + base * 13)
	var cfg := DDMatchSim.base_config()
	cfg["commanders"] = ["tentacle", "shiesty"] if int(float(base) / 2.0) % 2 == 0 else ["shiesty", "tentacle"]
	cfg["deck_seed"] = base * 977 + 31
	cfg["bots"] = bots
	cfg["bot_seeds"] = seeds
	# two bridges, as for runs, unless asked
	cfg["bridges"] = 3 if OS.get_cmdline_user_args().has("--bridges=3") else 2
	cfg["terrain"] = "plain" if OS.get_cmdline_user_args().has("--terrain=plain") else ""
	# the stock colours, so nothing depends on this machine's options
	cfg["stock_colors"] = true
	cfg["botsim"] = {"mode": p_mode, "seed": s}
	return cfg


func setup(a, p_mode: String, s: int) -> void:
	arena = a
	mode = p_mode
	seed_value = s


func _ready() -> void:
	arena.sim.ticked.connect(_on_tick)
	started = true
	if mode == "v3":
		v3_team = seed_value % 2
		print("BOTSIM start seed=%d v3=%d" % [seed_value, v3_team])
	elif mode == "v3v2":
		v3_team = seed_value % 2
		v2_team = 1 - v3_team
		print("BOTSIM start seed=%d v3=%d v2=%d" % [seed_value, v3_team, v2_team])
	elif seed_value >= 100:
		# the control reports its base seed
		seed_value -= 100
		v2_team = -1
		print("BOTSIM start seed=%d v2=-1" % seed_value)
	else:
		v2_team = seed_value % 2
		print("BOTSIM start seed=%d v2=%d" % [seed_value, v2_team])


## Match time, counted in ticks of the match's own clock (any speed).
func _on_tick() -> void:
	if arena == null or not started:
		return
	elapsed += DDMatchSim.TICK
	if arena.match_over or elapsed >= TIME_LIMIT:
		_finish()


func _finish() -> void:
	started = false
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
