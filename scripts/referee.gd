class_name DDReferee
extends RefCounted

## The headless runner: a match log in, a verdict out.
##
## A log is what DDMatchSim saves (`replay_data()`): the match's config, the
## player inputs stamped with their ticks, the state hash every HASH_EVERY
## ticks, the final hash and the result. The referee plays one back flat out
## with nothing drawn and says whether every tick agreed, so it is both the
## server's future referee (plan step E) and a deterministic test of the whole
## sim: change anything the fight reads and a golden log stops agreeing.
##
##   godot --headless --path . -- --referee=<log.json>        verdict + exit code
##   godot --headless --path . -- --golden=<name> --record=<log.json>   (re)make one
##   python tools/golden.py                                   remake them all
##   tests/test_referee.gd                                    replays tests/golden/*.json
##
## Golden matches (`golden_names()`) cover the four commanders, both boards, the
## water, the two elites, relics and scaling, upgraded cards, every bot version
## and a scripted human whose inputs go through the recorded `player_*` paths.

const GOLDEN_DIR := "res://tests/golden"


## Play `log` in a fresh arena under `parent` as fast as it will go and compare
## it with what was recorded. Returns {ok, reason, frame, checkpoints, result,
## expected}. Nothing is printed and the engine is not quit.
static func run_log(log: Dictionary, parent: Node) -> Dictionary:
	var scene: PackedScene = load("res://scenes/arena.tscn")
	DDMatchSim.set_pending(log)
	var arena: Node = scene.instantiate()
	parent.add_child(arena)
	var sim: DDMatchSim = arena.sim
	sim.quit_on_finish = false
	sim.autosave_replay = false
	sim.set_render(false)
	var limit: int = int((log.get("result", {}) as Dictionary).get("frame", 0)) + 600
	if limit <= 600:
		limit = 60 * 400
	while not arena.match_over and sim.frame < limit:
		sim.step_flushed()
	var verdict: Dictionary = sim.verdict()
	if not arena.match_over:
		verdict["ok"] = false
		verdict["reason"] = "the match had not ended by tick %d" % limit
	arena.get_parent().remove_child(arena)
	arena.free()
	DDMatchSim.reset_engine()
	return verdict


# ------------------------------------------------------------------ scripted player

## A human for side `side`, played by a fixed script: every 45 ticks it puts the
## first troop it can pay for down at a rotating spot (off the tile centre, so
## float positions are exercised), queues one a little short of gold, and fires
## the commander's ability once after tick 1200. Everything goes through the same
## recorded paths as a click, so the log has inputs in it.
class ScriptedPlayer extends RefCounted:
	var arena: Node
	var side := 0
	var n := 0
	var fired := false

	func _init(p_arena: Node, p_side: int) -> void:
		arena = p_arena
		side = p_side
		arena.sim.ticked.connect(_on_tick)

	func _on_tick() -> void:
		var f: int = arena.sim.frame
		if arena.match_over or arena.sim.replaying or f < 90 or f % 45 != 0:
			return
		if f >= 1200 and not fired and arena.ability_valid(side):
			if arena.ability_aimed(side):
				for u in arena.units:
					if is_instance_valid(u) and int(u.team) != side and arena.ability_can_target(side, u):
						arena.player_use_ability(side)
						fired = arena.player_use_ability_on(side, u)
						break
			else:
				fired = arena.player_use_ability(side)
		var spots := [Vector2(8, 22), Vector2(4, 23), Vector2(11, 21), Vector2(6, 24)]
		var spot: Vector2 = spots[n % spots.size()]
		var at: Vector2 = arena.tile_center(spot.x + 0.5, spot.y + 0.5) + Vector2(0.37, 0.113) * float(1 + n % 3)
		var hand: Array = arena.hands[side]
		var short_i := -1
		for i in hand.size():
			var kind := String(hand[i])
			if DDCard.is_spell(kind) or arena.card_locked(side, i):
				continue
			var gap: float = float(DDCard.cost(kind)) - float(arena.gold[side])
			if gap <= 0.0:
				arena.pick_card(side, i)
				arena.try_deploy_at(at)
				n += 1
				return
			if gap > 0.05 and gap < 0.95 and short_i < 0:
				short_i = i
		if short_i >= 0:
			arena.pick_card(side, short_i)
			arena.try_deploy_at(at)
			n += 1


## Called by the arena when a config asks for a scripted side (`scripted_side`)
## and the match is not a replay.
static func attach_script(arena: Node, side: int) -> void:
	arena.set_meta("scripted_player", ScriptedPlayer.new(arena, side))


# ------------------------------------------------------------------ golden matches

static func golden_names() -> Array:
	return ["bots_v3", "bots_v3v2", "bots_v2", "scripted_flame", "scripted_shiesty", "flame_vs_drone",
		"drone_vs_tentacle", "plain_three_bridges", "spider_elite", "kraken_elite", "relics_and_scaling",
		"upgraded_decks"]


## The config of one golden match (the same on every machine, nothing read from
## the options file: stock colours).
static func golden_config(name: String) -> Dictionary:
	var cfg := DDMatchSim.base_config()
	cfg["stock_colors"] = true
	cfg["bridges"] = 2
	cfg["bots"] = ["v3", "v3"]
	cfg["bot_seeds"] = [4242, 4255]
	cfg["deck_seed"] = 31337
	match name:
		"bots_v3":
			cfg = DDBotSim.config_for("v3", 1)
		"bots_v3v2":
			cfg = DDBotSim.config_for("v3v2", 32)
		"bots_v2":
			cfg = DDBotSim.config_for("", 42)
		"scripted_flame":
			cfg["commanders"] = ["flame", "tentacle"]
			cfg["bots"] = ["", "v3"]
			cfg["deck_seed"] = 4242
			cfg["scripted_side"] = 0
		"scripted_shiesty":
			cfg["commanders"] = ["shiesty", "drone"]
			cfg["bots"] = ["", "v3"]
			cfg["deck_seed"] = 77
			cfg["scripted_side"] = 0
		"flame_vs_drone":
			cfg["commanders"] = ["flame", "drone"]
		"drone_vs_tentacle":
			cfg["commanders"] = ["drone", "tentacle"]
			cfg["deck_seed"] = 2024
		"plain_three_bridges":
			cfg["commanders"] = ["shiesty", "flame"]
			cfg["terrain"] = "plain"
			cfg["bridges"] = 3
		"spider_elite":
			cfg["commanders"] = ["shiesty", "flame"]
			cfg["bots"] = ["v3", ""]
			cfg["elite"] = "spider"
		"kraken_elite":
			cfg["commanders"] = ["flame", "drone"]
			cfg["bots"] = ["v3", ""]
			cfg["elite"] = "kraken"
		"relics_and_scaling":
			cfg["commanders"] = ["tentacle", "flame"]
			cfg["relics"] = [["whetstone", "tortoise_shell", "metronome"], ["whetstone"]]
			cfg["puissance"] = [2.0, 1.0]
			cfg["armor"] = [1.0, 2.0]
		"upgraded_decks":
			cfg["commanders"] = ["drone", "shiesty"]
			var up0: Array = []
			var up1: Array = []
			for i in DDCard.ORDER.size():
				up0.append(i % 2 == 0)
				up1.append(i % 3 == 0)
			cfg["upgrades"] = [up0, up1]
			cfg["decks"] = [DDCard.ORDER.duplicate(), DDCard.ORDER.duplicate()]
	return cfg


## --golden=<name> on the command line (or {}); --golden=list prints the names.
static func golden_from_args() -> Dictionary:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--golden="):
			var name := String(a.substr(9))
			if name in golden_names():
				return golden_config(name)
	return {}


## The golden logs in tests/golden (file names, sorted).
static func golden_files() -> Array:
	var out: Array = []
	var dir := DirAccess.open(GOLDEN_DIR)
	if dir == null:
		return out
	for f in dir.get_files():
		if f.ends_with(".json"):
			out.append(f)
	out.sort()
	return out
