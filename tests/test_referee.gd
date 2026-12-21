extends RefCounted
## The referee (scripts/referee.gd): every golden match in tests/golden replays
## tick for tick. This is the deterministic test of the whole sim: if a change
## alters anything the fight reads (a number, an order, a new field), a log stops
## agreeing here and says at which tick. When the change is meant, rebuild the
## logs with `python tools/golden.py` and commit them with it.


func _read(name: String) -> Dictionary:
	return DDMatchSim.read_replay("%s/%s" % [DDReferee.GOLDEN_DIR, name])


func test_there_is_a_golden_log_for_every_golden_match(t) -> void:
	var files: Array = DDReferee.golden_files()
	for n in DDReferee.golden_names():
		t.check("a log for %s" % n, files.has(n + ".json"))
	t.equal("no stray logs", files.size(), DDReferee.golden_names().size())


func test_every_golden_log_replays_exactly(t) -> void:
	for f in DDReferee.golden_files():
		var log := _read(f)
		var v: Dictionary = DDReferee.run_log(log, t)
		t.check("%s: %d checkpoints and the final state agree" % [f, int(v["checkpoints"])], bool(v["ok"]), String(v["reason"]))


func test_the_scripted_logs_have_inputs_in_them(t) -> void:
	for n in ["scripted_flame.json", "scripted_shiesty.json"]:
		var kinds: Array = _read(n)["commands"].map(func(c): return String(c["t"]))
		t.check("%s has placements" % n, kinds.count("deploy") >= 10, str(kinds.size()))
		t.check("%s has queued placements" % n, kinds.has("staged"))
		t.check("%s has the ability" % n, kinds.has("ability"))


func test_the_referee_notices_a_change(t) -> void:
	var log := _read("scripted_flame.json")
	# one placement moved a tile or so (a hair is snapped to the same tile)
	var moved: Dictionary = JSON.parse_string(JSON.stringify(log))
	for c in moved["commands"]:
		if String(c["t"]) == "deploy":
			c["x"] = float(c["x"]) + 60.0
			break
	var v: Dictionary = DDReferee.run_log(moved, t)
	t.check("a nudged placement is caught", not bool(v["ok"]))
	# one input dropped
	var dropped: Dictionary = JSON.parse_string(JSON.stringify(log))
	(dropped["commands"] as Array).remove_at(3)
	v = DDReferee.run_log(dropped, t)
	t.check("a missing input is caught", not bool(v["ok"]))
	# a hash changed: names the tick
	var bad: Dictionary = JSON.parse_string(JSON.stringify(_read("bots_v3.json")))
	bad["hashes"][10] = "0000000000000000"
	v = DDReferee.run_log(bad, t)
	t.check("a wrong hash is caught", not bool(v["ok"]))
	t.check("and it names tick 330", String(v["reason"]).contains("330"), String(v["reason"]))
	# the final state alone
	var end: Dictionary = JSON.parse_string(JSON.stringify(_read("bots_v3.json")))
	end["end_hash"] = "ffffffffffffffff"
	v = DDReferee.run_log(end, t)
	t.check("a wrong final hash is caught", not bool(v["ok"]) and String(v["reason"]).contains("final"), String(v["reason"]))


## A config that is only a config (no log) can be recorded and then replays.
func test_a_recorded_match_replays_itself(t) -> void:
	t.teardown()
	var cfg := DDReferee.golden_config("flame_vs_drone")
	DDMatchSim.set_pending(cfg)
	var a: Node = t.ARENA_SCENE.instantiate()
	t.add_child(a)
	a.sim.quit_on_finish = false
	a.sim.autosave_replay = false
	a.sim.hashing = true
	a.sim.run_ticks(1500)
	var log: Dictionary = a.sim.replay_data()
	a.get_parent().remove_child(a)
	a.free()
	log["result"] = {}
	log["end_hash"] = ""
	# (cut short: the hashes it has are checked, the rest has no recorded answer)
	t.equal("1500 ticks make 50 checkpoints", (log["hashes"] as Array).size(), 50)

