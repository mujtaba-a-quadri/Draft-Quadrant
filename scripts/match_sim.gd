class_name DDMatchSim
extends RefCounted

## The match's clock, its config and its replays.
##
## Clock. Every node that plays a part in a fight (the arena, units, towers,
## projectiles, spells, bosses, bots, effects) has a `sim_tick(delta)` instead
## of `_physics_process`, and only this calls them: one fixed tick of TICK
## seconds at a time, in scene-tree order, exactly as Godot's physics pass did.
## `frame` is the tick count (arena.sim_frame mirrors it); gameplay reads that,
## never Engine.get_physics_frames(), so a fight is the same at any speed.
##
## Config. A match is set up from one dictionary (base_config): decks,
## commanders, seeds, bots and the rest. The arena builds it from the launch (the
## run, the flags, random commanders), the bot sim from its seed, a replay from
## its file.
##
## Replay. The config plus the player's inputs, each stamped with the tick it
## came in on. Bots need no recording: they are deterministic from their seeds.
## Saved to user://replays/ when a match ends; `--replay=<file>` plays one back.
##
## Speed and drawing. set_speed(x) runs the fight at x times (0 = as fast as the
## machine can); set_render(false) stops drawing the board. Neither changes what
## happens, only how fast and whether you see it.

const TICKS_PER_SECOND := 60
const TICK := 1.0 / 60.0
const REPLAY_DIR := "user://replays"

## After every tick, once the whole match has moved (the bot sim's clock).
signal ticked

var arena: Node = null
## Ticks run so far.
var frame := 0
## The config the match started from (base_config's fields).
var config: Dictionary = {}

## The player's inputs this match, in order: {"f": tick, "t": type, ...}.
## Between-tick inputs (a placement, an ability) carry the ticks done before
## them; a queued placement ("staged") fires inside a tick and carries that tick.
var commands: Array = []
## Why this match cannot be replayed (a debug key was used), or "".
var tainted := ""
## Playing a replay back: its inputs, the next one due, and the result it had.
var replaying := false
var replay_commands: Array = []
var replay_result: Dictionary = {}
var _next := 0
var _finished := false

var speed := 1.0
var render := true

## Save a replay at the end of every match (the test runner turns it off).
static var autosave := true
## A replay for the next arena to start from instead of its own config.
static var _pending: Dictionary = {}


func _init(p_arena: Node) -> void:
	arena = p_arena


## Everything a match is set up from. A replay is this plus the player's inputs.
##   decks / upgrades   each side's card list (empty = one of each in ORDER) and
##                      which copies are upgraded
##   commanders         each side's hero ability
##   deck_seed          the shuffle (both decks)
##   bots / bot_seeds   "", "v1", "v2" or "v3" per side, and each bot's seed
##   bridges            2 or 3
##   terrain            "" (from the commanders) or "plain" (the old board)
##   relics / puissance / armor   per side, as the fight starts
##   king_hp / side_hp  your commander's and side towers' HP from a run (-1 = full)
##   single             the first phase of the clock, in seconds
##   elite              "", "spider" or "kraken"
##   run_fight          a run's rules for the clock (it has to be won)
static func base_config() -> Dictionary:
	return {
		"version": 1,
		"decks": [[], []], "upgrades": [[], []],
		"commanders": ["tentacle", "shiesty"],
		"deck_seed": 0,
		"bots": ["", "v3"], "bot_seeds": [9001, 9008],
		"bridges": 3, "terrain": "",
		"relics": [[], []], "puissance": [0.0, 0.0], "armor": [0.0, 0.0],
		"king_hp": -1.0, "side_hp": [],
		"single": Arena.SINGLE_TIME,
		"elite": "",
		"run_fight": false,
	}


# ------------------------------------------------------------------ clock

## The match has been set up from `cfg`.
func begin(cfg: Dictionary) -> void:
	config = cfg.duplicate(true)
	frame = 0
	arena.sim_frame = 0
	commands = []
	tainted = ""
	_finished = false


## One tick of the whole match. A replay's between-tick inputs that came in
## after the last tick go in first. Then the bodies are gathered, as Godot's
## physics pass took its list: anything added during the tick waits for the
## next one, and anything already queued for deletion is left out (at one tick
## a frame it was always freed before the next tick came).
func step() -> void:
	if replaying:
		_play_between_ticks()
	frame += 1
	arena.sim_frame = frame
	var nodes: Array = []
	_collect(arena, nodes)
	for n in nodes:
		if is_instance_valid(n) and n.is_inside_tree():
			n.sim_tick(TICK)
	ticked.emit()


## Run `n` ticks now, without waiting for the engine (a test, a quick look ahead).
func run_ticks(n: int) -> void:
	for _i in n:
		step()


## Pre-order, which is the order Godot ran _physics_process in (every node at
## the default priority). A node with the "sim_frozen" meta is skipped
## (dev captures hold a pose that way).
func _collect(n: Node, out: Array) -> void:
	if n.has_method("sim_tick") and not n.is_queued_for_deletion() and not n.has_meta("sim_frozen"):
		out.append(n)
	for c in n.get_children():
		_collect(c, out)


# ------------------------------------------------------------------ speed and drawing

## x times as fast as real time (0.25 .. 64); 0 or less is as fast as the
## machine can. The engine runs more physics ticks a second and each one is
## still exactly TICK long, so the fight is the same; only the wait between
## ticks shrinks.
func set_speed(x: float) -> void:
	speed = x
	var mult: float = 64.0 if x <= 0.0 else clampf(x, 0.25, 64.0)
	Engine.physics_ticks_per_second = int(round(float(TICKS_PER_SECOND) * mult))
	Engine.max_physics_steps_per_frame = maxi(8, int(ceil(mult)) * 2)


## Put the engine back at one tick per 1/60 s (leaving the arena, a new match).
static func reset_engine() -> void:
	Engine.physics_ticks_per_second = TICKS_PER_SECOND
	Engine.max_physics_steps_per_frame = 8


## Draw the board or not. Off, nothing of the match is drawn: the board, the
## bodies on it and the HUD layers are hidden, so no _draw runs at all.
func set_render(on: bool) -> void:
	render = on
	arena.visible = on
	for c in arena.get_children():
		if c is CanvasLayer:
			c.visible = on


# ------------------------------------------------------------------ recording

## A player input, stamped with the tick count (inside a tick for "staged").
func record(cmd: Dictionary) -> void:
	if replaying:
		return
	cmd["f"] = frame
	commands.append(cmd)


## This match can no longer be replayed exactly (debug keys and the like).
func taint(why: String) -> void:
	if tainted == "" and not replaying:
		tainted = why


## Where a body is, so a replay can find the same one: its place in
## arena.units or arena.towers at this tick (both change in a fixed order),
## and its kind to check it by.
func target_of(n: Node) -> Dictionary:
	var i: int = arena.towers.find(n)
	if i >= 0:
		return {"list": "towers", "i": i}
	i = arena.units.find(n)
	if i >= 0:
		return {"list": "units", "i": i, "kind": String(n.get("kind"))}
	return {}


func find_target(spec: Dictionary) -> Node:
	var list: Array = arena.towers if String(spec.get("list", "")) == "towers" else arena.units
	var i := int(spec.get("i", -1))
	if i < 0 or i >= list.size() or not is_instance_valid(list[i]):
		return null
	var n: Node = list[i]
	if spec.has("kind") and String(n.get("kind")) != String(spec["kind"]):
		push_warning("replay: target %s is a %s" % [str(spec), String(n.get("kind"))])
	return n


## The match is over: save the replay, or check one that was played back.
func finish() -> void:
	if _finished:
		return
	_finished = true
	var result := result_now()
	if replaying:
		var same := result == replay_result or replay_result.is_empty()
		print("REPLAY %s frame=%d winner=%d hp0=%.0f hp1=%.0f" % ["match" if same else "DIVERGED",
			frame, int(result["winner"]), float(result["hp"][0]), float(result["hp"][1])])
		if not same:
			print("REPLAY expected %s" % JSON.stringify(replay_result))
		if not render or DisplayServer.get_name() == "headless":
			arena.get_tree().quit()
		return
	if autosave and not config.has("botsim"):
		save_replay()


## What a replay is checked by: who won, when, and every tower's HP.
func result_now() -> Dictionary:
	var hp := [0.0, 0.0]
	var towers: Array = []
	for tw in arena.towers:
		var alive: bool = is_instance_valid(tw) and not bool(tw.dead)
		var h: float = float(tw.hp) if alive else 0.0
		towers.append(snappedf(h, 0.001))
		hp[int(tw.team)] += h
	return {"winner": int(arena.winner), "frame": frame, "hp": [snappedf(hp[0], 0.001), snappedf(hp[1], 0.001)], "towers": towers}


func replay_data() -> Dictionary:
	return {"config": config, "commands": commands, "result": result_now(), "tainted": tainted}


## Write user://replays/last.json and a dated copy. Returns the dated path.
func save_replay() -> String:
	DirAccess.make_dir_recursive_absolute(REPLAY_DIR)
	var text := JSON.stringify(replay_data(), "\t", false, true)
	var stamp := Time.get_datetime_string_from_system().replace(":", "-")
	var path := "%s/replay_%s.json" % [REPLAY_DIR, stamp]
	for p in [path, REPLAY_DIR + "/last.json"]:
		var f := FileAccess.open(p, FileAccess.WRITE)
		if f != null:
			f.store_string(text)
	if tainted != "":
		push_warning("replay saved, but it will not play back exactly: %s" % tainted)
	return path


# ------------------------------------------------------------------ playback

## A replay file's contents ({config, commands, result}), or {} if unreadable.
static func read_replay(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		push_error("replay: no file at %s" % path)
		return {}
	var data = JSON.parse_string(FileAccess.get_file_as_string(path))
	if typeof(data) != TYPE_DICTIONARY or not (data as Dictionary).has("config"):
		push_error("replay: %s is not a replay" % path)
		return {}
	return data


## Start the next arena from this replay (played back) or bare config (a new
## match from it) instead of its own.
static func set_pending(replay_or_config: Dictionary) -> void:
	var r := replay_or_config.duplicate(true)
	_pending = r if r.has("config") else {"config": r}


static func take_pending() -> Dictionary:
	var r := _pending
	_pending = {}
	return r


## Play these inputs back from tick 0 (call after begin).
func play(replay: Dictionary) -> void:
	replaying = true
	replay_commands = (replay.get("commands", []) as Array).duplicate(true)
	replay_result = replay.get("result", {})
	# JSON brings every number back as a float: the result is compared as ints
	if not replay_result.is_empty():
		replay_result["winner"] = int(replay_result["winner"])
		replay_result["frame"] = int(replay_result["frame"])
	_next = 0


func _play_between_ticks() -> void:
	while _next < replay_commands.size():
		var c: Dictionary = replay_commands[_next]
		if int(c["f"]) != frame or String(c["t"]) == "staged":
			return
		_next += 1
		arena.replay_command(c)


## The queued placement that fired in this tick, if the replay has one.
func take_staged() -> Dictionary:
	if _next < replay_commands.size():
		var c: Dictionary = replay_commands[_next]
		if String(c["t"]) == "staged" and int(c["f"]) == frame:
			_next += 1
			return c
	return {}
