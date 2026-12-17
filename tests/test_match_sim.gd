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
	while int(a.sim.frame) < 2400:
		var f: int = int(a.sim.frame)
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
	await _until(t, a, 2400)
	t.equal("the replay is the same fight", _state(a), live)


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
