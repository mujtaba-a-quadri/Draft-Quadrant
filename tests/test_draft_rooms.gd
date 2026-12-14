extends RefCounted
## Card reward rooms on the run map ("draft", where the ? rooms were): every one
## has a kind, it shows only within Run.DRAFT_SIGHT steps, its options and cards
## fit that kind, and taking or skipping finishes the room. Uses the Run
## autoload directly and stops the run at the end.


func _run(t) -> Node:
	return t.get_node("/root/Run")


## Every draft room of the current map, as Vector2i(x, y).
func _drafts(run: Node) -> Array:
	var out: Array = []
	for y in run.ROWS:
		for x in run.map[y]:
			if String(run.map[y][x]["type"]) == "draft":
				out.append(Vector2i(int(x), y))
	return out


func test_every_draft_room_has_a_kind_and_no_event_rooms_remain(t) -> void:
	var run := _run(t)
	var rooms := 0
	var kinds := {}
	var events := 0
	for s in 40:
		run.start(1000 + s)
		for p in _drafts(run):
			rooms += 1
			kinds[run.draft_kind_at(p.y, p.x)] = true
		for y in run.ROWS:
			for x in run.map[y]:
				if String(run.map[y][x]["type"]) == "event":
					events += 1
	run.stop()
	t.check("40 maps hold draft rooms", rooms > 40, "%d" % rooms)
	t.equal("no event rooms left", events, 0)
	t.equal("all three kinds appear", kinds.keys().size(), 3)


func test_kind_shows_only_within_sight(t) -> void:
	var run := _run(t)
	var near_hidden := 0
	var far_shown := 0
	var far_total := 0
	for s in 40:
		run.start(2000 + s)
		for p in _drafts(run):
			var steps: int = run.steps_to(p.y, p.x)
			if steps <= run.DRAFT_SIGHT and not run.draft_known(p.y, p.x):
				near_hidden += 1
			if steps > run.DRAFT_SIGHT:
				far_total += 1
				if run.draft_known(p.y, p.x):
					far_shown += 1
	run.stop()
	t.equal("rooms within 3 steps are shown", near_hidden, 0)
	t.check("some rooms are farther than 3 steps", far_total > 0)
	t.equal("rooms farther than 3 steps are hidden at the start", far_shown, 0)


func test_walking_up_reveals_and_keeps_shown(t) -> void:
	var run := _run(t)
	run.start(77)
	run.skip_picks()  # enters floor 1's leftmost room (a fight)
	var start_known := 0
	for p in _drafts(run):
		if run.draft_known(p.y, p.x):
			start_known += 1
	# walk the leftmost path to the top, marking each room done
	var revealed_more := false
	while run.pos.y < run.ROWS - 1:
		run.room_done = true
		var nx: Array = run.next_rooms()
		run.enter(int(nx[0]))
		var k := 0
		for p in _drafts(run):
			if run.draft_known(p.y, p.x):
				k += 1
		if k > start_known:
			revealed_more = true
		t.check("floor %d: a room seen stays seen" % (run.pos.y + 1), k >= start_known)
		start_known = k
	run.stop()
	t.check("climbing reveals more draft rooms", revealed_more)


func test_options_and_cards_fit_the_kind(t) -> void:
	var run := _run(t)
	var bad := 0
	var short := 0
	var checked := 0
	for s in 30:
		run.start(3000 + s)
		run.picking = false
		for p in _drafts(run):
			run.pos = p
			run.floor_index = p.y
			run.room_done = false
			run.draft_pick = ""
			var kind: String = run.draft_kind()
			var opts: Array = run.draft_options()
			if opts.size() != run.DRAFT_OPTIONS:
				short += 1
			for o in opts:
				run.draft_pick = ""
				run.draft_choose(String(o))
				var cards: Array = run.draft_cards()
				checked += 1
				if cards.size() != run.DRAFT_CARDS:
					short += 1
				for k in cards:
					var c := DDCard.get_card(String(k))
					var fits := false
					match kind:
						"species":
							fits = String(c.get("tribe", "")) == String(o)
						"cost":
							fits = DDCard.cost(String(k)) == int(o)
						"type":
							fits = String(c.get("type", "")) == String(o)
					if not fits or not run.draft_pool().has(k):
						bad += 1
	run.stop()
	t.check("options checked", checked > 100, "%d" % checked)
	t.equal("every room offers 3 options and every option deals 3 cards", short, 0)
	t.equal("every dealt card fits the option and is draftable", bad, 0)


func test_take_and_skip_finish_the_room(t) -> void:
	var run := _run(t)
	var s := 0
	while true:
		run.start(4000 + s)
		if not _drafts(run).is_empty():
			break
		s += 1
	run.picking = false
	var p: Vector2i = _drafts(run)[0]
	run.pos = p
	run.room_done = false
	run.draft_pick = ""
	var n0: int = run.deck.size()
	t.check("no card can be taken before an option is picked", not run.draft_take("hero"))
	var opt := String(run.draft_options()[1])
	t.check("an offered option can be picked", run.draft_choose(opt))
	t.check("a second option cannot be picked after", not run.draft_choose(String(run.draft_options()[0])))
	var card := String(run.draft_cards()[2])
	t.check("a dealt card is taken", run.draft_take(card))
	t.equal("deck grew by one", run.deck.size(), n0 + 1)
	t.equal("deck_up kept in step", run.deck_up.size(), run.deck.size())
	t.equal("the card is at the end", String(run.deck[-1]), card)
	t.check("the room is done", run.room_done)
	# skip, before picking an option
	run.room_done = false
	run.draft_pick = ""
	run.draft_skip()
	t.check("skip finishes the room", run.room_done)
	t.equal("skip adds nothing", run.deck.size(), n0 + 1)
	run.stop()
