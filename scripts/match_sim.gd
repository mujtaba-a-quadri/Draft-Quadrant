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

## State hashes: one every HASH_EVERY ticks, in order (hash i is the state after
## tick (i + 1) * HASH_EVERY), as 16 hex digits. Saved with a replay; a replay
## checks each one as it plays and names the first tick that differs.
const HASH_EVERY := 30
var hashes: Array = []
var _replay_hashes: Array = []
var _diverged_at := -1

var speed := 1.0
var render := true

## Save a replay at the end of every match (the test runner turns it off).
static var autosave := true
## A replay for the next arena to start from instead of its own config.
static var _pending: Dictionary = {}
## Ids for fight tie-breaks (units, towers, bosses take one when created). Only
## the order matters, never the value, and creation order of fight nodes is the
## same on every client; instance ids are not (cosmetic nodes count too).
static var _uid_next := 1
static func alloc_uid() -> int:
	_uid_next += 1
	return _uid_next - 1


func _init(p_arena: Node) -> void:
	arena = p_arena
	# a match numbers its bodies from 1, so two runs of one match agree on the
	# ids and the state hash includes them
	_uid_next = 1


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
	hashes = []
	_replay_hashes = []
	_diverged_at = -1
	# the bot sim runs hundreds of matches: no hashing there unless asked
	var args := OS.get_cmdline_user_args()
	hashlog = args.has("--hashlog")
	strict = false
	record_path = ""
	end_hash = ""
	_replay_end_hash = ""
	for a in args:
		if a.begins_with("--referee="):
			strict = true
		elif a.begins_with("--record="):
			record_path = String(a.substr(9))
	dump_at = -1
	for a in args:
		if a.begins_with("--hashdump="):
			dump_at = int(a.substr(11))
	hashing = not config.has("botsim") or hashlog or record_path != "" or strict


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
	if hashing and frame % HASH_EVERY == 0:
		_hash_checkpoint()
	ticked.emit()


## Run `n` ticks now, without waiting for the engine (a test, a quick look ahead).
func run_ticks(n: int) -> void:
	for _i in n:
		step_flushed()


## One tick, then what the engine does after every physics step: free the nodes
## that were queue_free()d. Stepping by hand without this leaves them in the
## tree (a dead unit still named by a bot's threat list), and the fight drifts
## from the engine-driven one. Anything that steps without a frame in between
## (run_ticks, the referee) uses this.
func step_flushed() -> void:
	step()
	_flush_deleted()


func _flush_deleted() -> void:
	var stack: Array = [arena]
	var dead: Array = []
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		for c in n.get_children():
			if c.is_queued_for_deletion():
				dead.append(c)
			else:
				stack.append(c)
	for n in dead:
		if is_instance_valid(n):
			n.free()


## Pre-order, which is the order Godot ran _physics_process in (every node at
## the default priority). A node with the "sim_frozen" meta is skipped
## (dev captures hold a pose that way).
func _collect(n: Node, out: Array) -> void:
	if n.has_method("sim_tick") and not n.is_queued_for_deletion() and not n.has_meta("sim_frozen"):
		out.append(n)
	for c in n.get_children():
		_collect(c, out)


# ------------------------------------------------------------------ state hash

## Hash the fight every HASH_EVERY ticks (the bot sim turns it off unless asked).
var hashing := true
## --hashlog: print every checkpoint (`HASHLOG f=<tick> <hash>`) and the final one,
## so two machines' runs of one match can be compared line by line
## (tools/web_hash_check.py does that for desktop against a web export).
var hashlog := false
## --referee=<log>: play a log back and judge it strictly (the exit code says
## whether every checkpoint agreed). --record=<path>: write this match's log there
## when it ends. See DDReferee.
var strict := false
var record_path := ""
## False when something else owns the process (a test, the referee in-process):
## finishing a replayed match then does not quit the engine.
var quit_on_finish := true
var autosave_replay := true
## The state hash at the moment the match ended (when hashing), recorded in a log
## and checked on playback.
var end_hash := ""
var _replay_end_hash := ""
## --hashdump=<tick>: at that checkpoint print one line per variable
## (`HASHDUMP <key> <hash>`), to find what two machines disagree on.
var dump_at := -1

## Variable names the hash leaves out, on every object. These are things the fight
## never reads: drawing, caches, and tables keyed by instance id (ids differ
## between a drawing client and a headless one). Everything else a sim node
## declares with `var` is hashed without anyone having to list it, so a new
## card's fields are covered the day it is added. If a field is cosmetic and
## differs between machines the trace below names it (`state_dump`); add it here
## with the reason.
const HASH_SKIP := {
	"sim": "the clock itself",
	"clock": "drawing time, advanced per rendered frame",
	"coin_twinkle": "drawing",
	"coins_whole": "drawing",
	"full_twinkle_at": "drawing",
	"selected_player": "input layer: which card is picked. A queued placement waits here until it can be paid; a replay supplies only the tick it fired",
	"selected_index": "input layer, see selected_player",
	"staged": "input layer, see selected_player (the firing is a recorded `staged` input)",
	"starting_replay": "how the match was launched (a log is playing), not fight state",
	"shake_amount": "screen shake",
	"shake_offset": "screen shake",
	"show_fps": "the frame counter is on screen",
	"_drawn_once": "set the first time a body is drawn",
	"_redraw_due": "a drawing flag",
	"ripples": "drawing, stamped with the display clock",
	"banner_text": "on-screen text",
	"banner_timer": "on-screen text",
	"match_config": "the input every machine already agreed on; a replay's copy went through JSON",
}

const _SCRIPT_VARIABLE := 4096  # PROPERTY_USAGE_SCRIPT_VARIABLE

var _ctx: HashingContext = null
var _index := {}
var _names := {}


## The names of a node's script variables that count (cached per script).
func _hashed_names(n: Object) -> Array:
	var sc = n.get_script()
	if _names.has(sc):
		return _names[sc]
	var out: Array = []
	for p in n.get_property_list():
		if (int(p["usage"]) & _SCRIPT_VARIABLE) != 0 and not HASH_SKIP.has(String(p["name"])):
			out.append(String(p["name"]))
	_names[sc] = out
	return out


## One value into the running hash, as the bytes Godot stores it in
## (var_to_bytes): a float is its exact bit pattern, never a rounded print.
## Arrays and dictionaries are walked in order; a body is its place in the tick
## order; a generator is its seed and state.
func _feed(v: Variant, depth := 0) -> void:
	match typeof(v):
		TYPE_OBJECT:
			if v == null or not is_instance_valid(v):
				_ctx.update(var_to_bytes(-1))
			elif v is Node:
				if _index.has(v):
					_ctx.update(var_to_bytes(int(_index[v])))
				else:
					_ctx.update(var_to_bytes(String(v.get_class())))
			elif v is RandomNumberGenerator:
				_ctx.update(var_to_bytes([v.seed, v.state]))
			else:
				_ctx.update(var_to_bytes(String(v.get_class())))
		TYPE_ARRAY:
			var arr: Array = v
			_ctx.update(var_to_bytes(arr.size()))
			if depth < 10:
				for e in arr:
					_feed(e, depth + 1)
		TYPE_DICTIONARY:
			var d: Dictionary = v
			_ctx.update(var_to_bytes(d.size()))
			if depth < 10:
				for k in d:
					_feed_key(k)
					_feed(d[k], depth + 1)
		TYPE_CALLABLE, TYPE_SIGNAL, TYPE_RID:
			_ctx.update(var_to_bytes(0))
		TYPE_INT:
			if int(v) > 0xFFFFFFFF:
				_feed_id(int(v))
			else:
				_ctx.update(var_to_bytes(v))
		_:
			_ctx.update(var_to_bytes(v))


## An instance id (a table key or a stored owner id). A drawing client and a
## headless one number their nodes differently, so such an integer (too big to be
## anything else) is hashed as the body's place in the tick order, or as "a body
## that is gone".
func _feed_id(id: int) -> void:
	var o := instance_from_id(id)
	_ctx.update(var_to_bytes("id"))
	_ctx.update(var_to_bytes(int(_index[o]) if o != null and _index.has(o) else -1))


func _feed_key(k: Variant) -> void:
	_feed(k, 1)


## A value as text, to read next to a dump's hash (exact floats; a node is its
## tick-order index). Capped, since it is only for a human.
func _text(v: Variant, depth := 0) -> String:
	var out := ""
	match typeof(v):
		TYPE_OBJECT:
			if v == null or not is_instance_valid(v):
				out = "null"
			elif v is Node and _index.has(v):
				out = "node#%d" % int(_index[v])
			else:
				out = String(v.get_class())
		TYPE_ARRAY:
			var parts: Array = []
			if depth < 4:
				for e in v:
					parts.append(_text(e, depth + 1))
			out = "[" + ",".join(parts) + "]"
		TYPE_DICTIONARY:
			var parts2: Array = []
			if depth < 4:
				for k in v:
					parts2.append("%s:%s" % [_text(k, depth + 1), _text(v[k], depth + 1)])
			out = "{" + ",".join(parts2) + "}"
		TYPE_CALLABLE, TYPE_SIGNAL, TYPE_RID:
			out = "-"
		TYPE_INT:
			# an instance id: its place in the tick order, as in the hash
			if int(v) > 0xFFFFFFFF:
				var o := instance_from_id(int(v))
				out = "id#%d" % (int(_index[o]) if o != null and _index.has(o) else -1)
			else:
				out = str(v)
		_:
			out = var_to_str(v).replace("\n", " ")
	return out.substr(0, 400)


func _new_ctx() -> void:
	_ctx = HashingContext.new()
	_ctx.start(HashingContext.HASH_SHA256)


func _digest() -> String:
	return _ctx.finish().slice(0, 8).hex_encode()


## Walk every body in the match, in tick order. `trace` null: one hash of it
## all. A dictionary: filled with "<tick-order index> <class> <variable>" ->
## the hash of that one value, to find which variable two machines disagree on.
func _walk(trace) -> String:
	var nodes: Array = []
	_collect(arena, nodes)
	_index.clear()
	for i in nodes.size():
		_index[nodes[i]] = i
	if trace == null:
		_new_ctx()
		_ctx.update(var_to_bytes(frame))
		_ctx.update(var_to_bytes(nodes.size()))
	for i in nodes.size():
		var n: Node = nodes[i]
		var cls := String(n.get_class())
		var sc = n.get_script()
		if sc != null:
			cls = String(sc.resource_path).get_file()
		if trace == null:
			_ctx.update(var_to_bytes(cls))
		var names: Array = _hashed_names(n)
		var fields: Array = ["position"] if n is Node2D else []
		fields.append_array(names)
		for name in fields:
			if trace != null:
				_new_ctx()
			# where the arena node sits is only how the board is drawn
			# (DDBoard.view_transform); bodies' positions are relative to it
			var value: Variant = Vector2.ZERO if n == arena and name == "position" else n.get(name)
			_feed(value)
			if trace != null:
				trace["%d %s %s" % [i, cls, name]] = _digest() + " " + _text(value)
	_index.clear()
	return "" if trace != null else _digest()


## A 64-bit hash (16 hex digits) of the whole fight right now: every sim node's
## variables (units' cooldowns and timers, towers, projectiles, spells, bosses,
## bots and their generators, and the arena's clock, gold, hands, queues, staged
## placement, charges, Puissance / Armor and relic counters). Reads only.
func state_hash() -> String:
	return _walk(null)


## The same walk, one entry per variable, for finding a desync's cause: compare
## two machines' dumps and the keys whose values differ are the culprits.
func state_dump() -> Dictionary:
	var out := {}
	_walk(out)
	return out


## Every HASH_EVERY ticks: record this state's hash; in a replay, compare it with
## the recorded one and report the first tick that differs.
func _hash_checkpoint() -> void:
	var hx := state_hash()
	var i := frame / HASH_EVERY - 1
	hashes.append(hx)
	if hashlog:
		print("HASHLOG f=%d %s" % [frame, hx])
	if dump_at >= 0 and frame == dump_at:
		var d := state_dump()
		for k in d:
			print("HASHDUMP %s %s" % [k, d[k]])
	if replaying and _diverged_at < 0 and i < _replay_hashes.size() and String(_replay_hashes[i]) != hx:
		_diverged_at = frame
		print("REPLAY first divergence at frame %d (expected %s, got %s)" % [frame, String(_replay_hashes[i]), hx])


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
	if hashing:
		end_hash = state_hash()
	if hashlog:
		print("HASHLOG end f=%d %s" % [frame, end_hash])
	if replaying:
		var v := verdict()
		var same := replay_result.is_empty() or same_result(result, replay_result)
		print("REPLAY %s frame=%d winner=%d hp0=%.0f hp1=%.0f" % ["match" if same else "DIVERGED",
			frame, int(result["winner"]), float(result["hp"][0]), float(result["hp"][1])])
		if not same:
			print("REPLAY expected %s" % JSON.stringify(replay_result))
		elif _diverged_at >= 0:
			print("REPLAY the result matched but the state differed from tick %d" % _diverged_at)
		if strict:
			print("REFEREE %s frame=%d checkpoints=%d%s" % ["ok" if v["ok"] else "FAIL", frame,
				int(v["checkpoints"]), "" if v["ok"] else " (" + String(v["reason"]) + ")"])
		if quit_on_finish and (strict or not render or DisplayServer.get_name() == "headless"):
			arena.get_tree().quit(0 if v["ok"] else 1)
		return
	if autosave and autosave_replay and not config.has("botsim"):
		save_replay()
	if record_path != "":
		DirAccess.make_dir_recursive_absolute(record_path.get_base_dir())
		var f := FileAccess.open(record_path, FileAccess.WRITE)
		if f != null:
			f.store_string(JSON.stringify(replay_data(), "	", false, true))
			print("RECORDED %s frame=%d checkpoints=%d" % [record_path, frame, hashes.size()])
		else:
			push_error("record: cannot write %s" % record_path)
		if quit_on_finish:
			arena.get_tree().quit()


## Did a played-back log agree with what was recorded: the result (winner, tick,
## every tower's HP), every checkpoint hash, how many there were, and the hash at
## the end. {ok, reason, frame, checkpoints, result, expected}.
func verdict() -> Dictionary:
	var result := result_now()
	var ok := true
	var reason := ""
	if not replay_result.is_empty() and not same_result(result, replay_result):
		ok = false
		reason = "result differs: got %s, expected %s" % [JSON.stringify(result), JSON.stringify(replay_result)]
	elif _diverged_at >= 0:
		ok = false
		reason = "state differs from tick %d" % _diverged_at
	elif not _replay_hashes.is_empty() and hashes.size() != _replay_hashes.size():
		ok = false
		reason = "%d checkpoints, the log has %d" % [hashes.size(), _replay_hashes.size()]
	elif _replay_end_hash != "" and end_hash != _replay_end_hash:
		ok = false
		reason = "final state differs (%s, expected %s)" % [end_hash, _replay_end_hash]
	elif not hashing:
		reason = "not hashed"
	return {"ok": ok, "reason": reason, "frame": frame, "checkpoints": hashes.size(),
		"result": result, "expected": replay_result}


## A result read back from a log can be a last bit off the one just computed, so
## the two are compared as written out (HP is already rounded to 0.001).
static func same_result(a: Dictionary, b: Dictionary) -> bool:
	return JSON.stringify(a) == JSON.stringify(b)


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
	return {"config": config, "commands": commands, "result": result_now(), "tainted": tainted,
		"hash_every": HASH_EVERY, "hashes": hashes, "end_hash": end_hash}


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
	_replay_hashes = (replay.get("hashes", []) as Array).duplicate() if int(replay.get("hash_every", HASH_EVERY)) == HASH_EVERY else []
	_replay_end_hash = String(replay.get("end_hash", "")) if not _replay_hashes.is_empty() else ""
	# a log with hashes is checked against them, whatever the config says
	if not _replay_hashes.is_empty():
		hashing = true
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
