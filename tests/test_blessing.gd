extends RefCounted
## The run's opening blessing (two of Run.BLESSINGS) and the Card Reward reveal
## rules: rooms behind you always show, the Cartographer's Spyglass shows all.


func _fresh(t, s: int) -> Node:
	var run: Node = t.get_node("/root/Run")
	run.start(s)
	run.choose_commander("tentacle")
	return run


func test_two_offered_and_every_kind_appears(t) -> void:
	var run: Node = t.get_node("/root/Run")
	var kinds := {}
	var bad := 0
	for s in 60:
		run.start(100 + s)
		var o: Array = run.blessing_options()
		if o.size() != 2 or o[0] == o[1]:
			bad += 1
		for k in o:
			kinds[k] = true
	run.stop()
	t.equal("always two different blessings", bad, 0)
	t.equal("all five turn up", kinds.size(), 5)


func _seed_offering(t, id: String) -> Node:
	for s in 200:
		var run := _fresh(t, 500 + s)
		if run.blessing_options().has(id):
			return run
	return null


func test_each_blessing_does_its_thing(t) -> void:
	var run := _seed_offering(t, "relic")
	var n0: int = run.relics.size()
	t.check("relic: chosen", run.choose_blessing("relic"))
	t.equal("relic: one more relic", run.relics.size(), n0 + 1)
	t.check("relic: still picking until Continue", run.picking)
	run.finish_blessing()
	t.check("relic: on the map after", not run.picking)

	run = _seed_offering(t, "upgrade2")
	run.choose_blessing("upgrade2")
	t.equal("upgrade2: two upgraded", run.deck_up.count(true), 2)

	run = _seed_offering(t, "cards2")
	var d0: int = run.deck.size()
	run.choose_blessing("cards2")
	t.equal("cards2: two added", run.deck.size(), d0 + 2)
	t.equal("cards2: deck_up in step", run.deck_up.size(), run.deck.size())
	t.check("cards2: from the draft pool", run.draft_pool().has(run.deck[-1]) and run.draft_pool().has(run.deck[-2]))

	run = _seed_offering(t, "upgrade1")
	run.choose_blessing("upgrade1")
	t.check("upgrade1: waits for a pick", run.picking)
	t.check("upgrade1: card 3 upgraded", run.bless_upgrade(3) and bool(run.deck_up[3]) and not run.picking)

	run = _seed_offering(t, "card_reward")
	d0 = run.deck.size()
	run.choose_blessing("card_reward")
	t.check("card_reward: a second blessing is refused", not run.choose_blessing(String(run.blessing_options()[0])))
	var c := String(run.blessing_cards()[1])
	t.check("card_reward: taken", run.bless_take(c))
	t.equal("card_reward: deck +1", run.deck.size(), d0 + 1)
	t.check("card_reward: done", not run.picking)
	run.stop()


func test_behind_you_and_spyglass_reveal(t) -> void:
	var run := _fresh(t, 77)
	run.blessing = "relic"
	run.finish_blessing()
	var far := 0
	for y in run.ROWS:
		for x in run.map[y]:
			if run.draft_kind_at(y, int(x)) != "" and not run.draft_known(y, int(x)):
				far += 1
	t.check("some rooms start hidden", far > 0)
	run.relics.append("spyglass")
	var hidden := 0
	for y in run.ROWS:
		for x in run.map[y]:
			if run.draft_kind_at(y, int(x)) != "" and not run.draft_known(y, int(x)):
				hidden += 1
	t.equal("the Spyglass shows every room", hidden, 0)
	run.relics.erase("spyglass")
	# stand on floor 7: every draft room on floors 1-7 shows, reachable or not
	run.pos = Vector2i(int((run.map[6] as Dictionary).keys()[0]), 6)
	var behind_hidden := 0
	for y in 7:
		for x in run.map[y]:
			if run.draft_kind_at(y, int(x)) != "" and not run.draft_known(y, int(x)):
				behind_hidden += 1
	t.equal("rooms behind you show", behind_hidden, 0)
	run.stop()
