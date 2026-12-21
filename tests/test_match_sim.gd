extends RefCounted
## DDMatchSim: a match is its config plus the player's inputs. The same config
## plays the same fight tick by tick, all at once or at 4x; a recorded match
## played back from its replay ends up exactly where it was.

const TICKS := 1200


## A fresh arena started from `replay_or_config` (no harness re-deal).
func _start(t, replay_or_config: Dictionary) -> Node:
	t.teardown()
	get_tree_of(t).paused = false
	DDMatchSim.set_pending(replay_or_config)
	var a: Node = t.ARENA_SCENE.instantiate()
	t.add_child(a)
	t.arena = a
	return a


func get_tree_of(t) -> SceneTree:
	return t.get_tree()


## Everything that matters about the fight right now, as text.
func _state(a: Node) -> String:
	var out: Array = ["f%d g%.4f/%.4f" % [int(a.sim.frame), float(a.gold[0]), float(a.gold[1])]]
	for tw in a.towers:
		out.append("T%d:%.4f" % [int(tw.team), float(tw.hp) if not bool(tw.dead) else -1.0])
	for u in a.units:
		if is_instance_valid(u):
			out.append("%s%d@%.3f,%.3f:%.4f" % [String(u.get("kind")), int(u.team), u.position.x, u.position.y, float(u.hp)])
	out.append(str(a.hands[0]) + str(a.hands[1]))
	return " ".join(out)


## Let the engine run `a` until its clock reaches `frame`.
func _until(t, a: Node, frame: int) -> void:
	while int(a.sim.frame) < frame:
		await t.get_tree().physics_frame


func _bots_config() -> Dictionary:
	return DDBotSim.config_for("v3v2", 3)


func test_tick_by_tick_all_at_once_and_fast_are_the_same_fight(t) -> void:
	var a: Node = _start(t, _bots_config())
	await _until(t, a, TICKS)
	var slow := _state(a)
	a = _start(t, _bots_config())
	a.sim.run_ticks(TICKS)
	t.equal("all at once, in one frame", _state(a), slow)
	a = _start(t, _bots_config())
	a.sim.set_speed(4.0)
	await _until(t, a, TICKS)
	DDMatchSim.reset_engine()
	t.equal("at 4x (four ticks a frame)", _state(a), slow)


## Side 0 is the player: placements from the board (one queued a fraction of a
## coin short), the ability armed and fired at a troop. The replay of that
## match has to land on the same fight.
func test_a_replay_plays_the_match_back_exactly(t) -> void:
	var cfg := DDMatchSim.base_config()
	cfg["deck_seed"] = 4242
	cfg["commanders"] = ["tentacle", "flame"]
	cfg["bots"] = ["", "v3"]
	var a: Node = _start(t, cfg)
	var staged_done := false
	var placed := 0
	var fired := false
	var off := Vector2(0.37, 0.113)
	var dump120 := {}
	while int(a.sim.frame) < 2400:
		var f: int = int(a.sim.frame)
		if f == 1290 and dump120.is_empty():
			dump120 = a.sim.state_dump()
		# a troop it can pay for, once after 90 ticks and once after 700
		if (placed == 0 and f >= 90) or (placed == 1 and f >= 700):
			for i in (a.hands[0] as Array).size():
				var k := String(a.hands[0][i])
				if not DDCard.is_spell(k) and float(DDCard.cost(k)) <= float(a.gold[0]):
					a.pick_card(0, i)
					a.try_deploy_at(t.tile(8 + placed * 2, 22) + off)
					placed += 1
					break
		if placed == 2 and not staged_done:
			# queue one up while it is less than a coin short: it fires in a tick
			for i in (a.hands[0] as Array).size():
				var kind := String(a.hands[0][i])
				var short: float = float(DDCard.cost(kind)) - float(a.gold[0])
				if short > 0.05 and short < 0.95 and not DDCard.is_spell(kind) and not a.card_locked(0, i):
					a.pick_card(0, i)
					a.try_deploy_at(t.tile(4, 23) + off)
					staged_done = true
					break
		if f >= 1500 and not fired and a.ability_valid(0):
			for u in a.units:
				if is_instance_valid(u) and int(u.team) == 1 and a.ability_can_target(0, u):
					a.player_use_ability(0)
					fired = a.player_use_ability_on(0, u)
					break
		await t.get_tree().physics_frame
	var live := _state(a)
	var rep: Dictionary = a.sim.replay_data()
	var kinds: Array = rep["commands"].map(func(c): return String(c["t"]))
	t.check("placements were recorded", kinds.count("deploy") >= 2, str(kinds))
	t.check("the ability was recorded", kinds.has("ability_on"), str(kinds))
	t.check("the queued one fired inside a tick", kinds.has("staged"), str(kinds))
	t.check("nothing tainted it", String(rep["tainted"]) == "")
	# through JSON, as a saved replay goes
	var back: Dictionary = JSON.parse_string(JSON.stringify(rep, "", false, true))
	a = _start(t, back)
	t.check("it is replaying", bool(a.sim.replaying))
	await _until(t, a, 1290)
	t.equal("a replay's state at tick 1290", _diff(dump120, a.sim.state_dump()), [])
	await _until(t, a, 2400)
	t.equal("the replay is the same fight", _state(a), live)
	t.check("it recorded state hashes", (rep["hashes"] as Array).size() >= 2400 / DDMatchSim.HASH_EVERY - 1)
	t.equal("every state hash agrees tick for tick", a.sim.hashes.slice(0, rep["hashes"].size()), rep["hashes"])


func test_a_saved_replay_reads_back(t) -> void:
	var a: Node = _start(t, _bots_config())
	a.sim.run_ticks(60)
	a.sim.record({"t": "deploy", "p": 0, "i": 2, "x": 123.456789012345, "y": 0.1})
	var path: String = a.sim.save_replay()
	var back: Dictionary = DDMatchSim.read_replay(path)
	t.check("it reads back", not back.is_empty())
	t.equal("the deck seed", int(back["config"]["deck_seed"]), int(a.sim.config["deck_seed"]))
	t.equal("the bots", back["config"]["bots"], a.sim.config["bots"])
	t.equal("the commanders", back["config"]["commanders"], a.sim.config["commanders"])
	t.near("a position keeps every digit", float(back["commands"][0]["x"]), 123.456789012345, 0.0)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


## The state hash is the same for the same fight, and a replay names the first
## checkpoint that differs.
func test_state_hashes_repeat_and_a_replay_names_the_first_difference(t) -> void:
	var a: Node = _start(t, _bots_config())
	a.sim.hashing = true
	a.sim.run_ticks(300)
	var rep: Dictionary = a.sim.replay_data()
	var hashes: Array = rep["hashes"]
	t.equal("one hash every HASH_EVERY ticks", hashes.size(), 300 / DDMatchSim.HASH_EVERY)
	t.check("they are 16 hex digits", String(hashes[0]).length() == 16)
	t.check("they differ from one checkpoint to the next", hashes[0] != hashes[1])
	a = _start(t, _bots_config())
	a.sim.hashing = true
	a.sim.run_ticks(300)
	t.equal("a second run of the same config", a.sim.hashes, hashes)
	var bad: Dictionary = JSON.parse_string(JSON.stringify(rep, "", false, true))
	bad["hashes"][4] = "0000000000000000"
	a = _start(t, bad)
	a.sim.hashing = true
	a.sim.run_ticks(300)
	t.equal("the first checkpoint that differs", int(a.sim._diverged_at), 5 * DDMatchSim.HASH_EVERY)


## Keys whose value differs between two dumps (or is missing from one).
func _diff(x: Dictionary, y: Dictionary) -> Array:
	var out: Array = []
	for k in x:
		if not y.has(k) or x[k] != y[k]:
			out.append(k)
	for k in y:
		if not x.has(k):
			out.append(k)
	return out


## The hash must not depend on anything a machine does differently: drawing or
## not, how many ticks it runs at once. A name in the diff is either a real
## desync or a drawing-only variable that belongs in DDMatchSim.HASH_SKIP.
func test_state_hash_ignores_drawing_and_speed(t) -> void:
	# the bots start playing about tick 1000, so run well past it
	var a: Node = _start(t, _bots_config())
	a.sim.run_ticks(2400)
	var plain: Dictionary = a.sim.state_dump()
	var plain_hash: String = a.sim.state_hash()
	t.check("the dump has real content", plain.size() > 200, str(plain.size()))
	a = _start(t, _bots_config())
	a.sim.set_render(false)
	a.sim.run_ticks(2400)
	t.equal("drawing off: no variable differs", _diff(plain, a.sim.state_dump()).slice(0, 12), [])
	t.equal("drawing off: same hash", a.sim.state_hash(), plain_hash)
	a = _start(t, _bots_config())
	await _until(t, a, 2400)
	t.equal("a frame between every tick: no variable differs", _diff(plain, a.sim.state_dump()).slice(0, 12), [])


## Nothing the fight reads should be missing from the hash: these are the
## variables that were asked for by name, and they are there because the walk
## takes every `var` of every sim node (a new card's fields included).
func test_state_hash_covers_the_fight_state(t) -> void:
	var a: Node = _start(t, _bots_config())
	a.sim.run_ticks(2400)
	var names := {}
	for k in a.sim.state_dump():
		names[String(k).get_slice(" ", 2)] = true
	for n in ["atk_cd", "summon_cd", "fire_tick", "dodge_t", "jump_t", "knock_vel", "knock_time",
			"charges", "queues", "queue_ids", "hands", "fight_t", "match_time_left", "overtime",
			"puissance", "armor", "relic_plays", "relic_idle", "relic_income", "relic_charge", "relic_fires",
			"rng", "hp", "position", "sim_uid"]:
		t.check("the hash covers %s" % n, names.has(n))
	t.check("a float is hashed by its bits: a nudge of one ulp shows",
			_nudged_hash_differs(a))


func _nudged_hash_differs(a: Node) -> bool:
	var before: String = a.sim.state_hash()
	var g: float = float(a.gold[0])
	var b := PackedByteArray()
	b.resize(8)
	b.encode_double(0, g)
	b.encode_s64(0, b.decode_s64(0) + 1)
	a.gold[0] = b.decode_double(0)
	var after: String = a.sim.state_hash()
	a.gold[0] = g
	return before != after
