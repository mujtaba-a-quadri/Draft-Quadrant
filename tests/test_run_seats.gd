extends RefCounted
## The run layer's seats (step C1): a shared run gives every player the same map
## and encounters from one seed, but each seat its own rolls (offers, relics,
## rewards); and a solo run is exactly what it was before seats existed.


## Everything a run derives from its seed, walked along its first path with every
## fight won, as one text. Seat 0 / solo must keep producing the same text.
func _walk(seed_value: int, seat: int = 0) -> String:
	Run.start(seed_value) if seat == 0 else Run.start_shared(seed_value, seat, [0, 1, 2, 3], ["a", "b", "c", "d"])
	var out: Array = [str(Run.map), str(Run.blessing_options())]
	Run.choose_blessing(String(Run.blessing_options()[0]))
	out.append(str(Run.blessing_got))
	out.append(str(Run.relics))
	Run.picking = false
	for _f in Run.ROWS:
		var nxt: Array = Run.next_rooms()
		if nxt.is_empty() or int(nxt[0]) < 0:
			break
		var t := Run.enter(int(nxt[0]))
		out.append("%s@%s" % [t, str(Run.pos)])
		if t == "draft":
			out.append(str(Run.draft_options()))
			var opts: Array = Run.draft_options()
			if not opts.is_empty():
				Run.draft_choose(String(opts[0]))
				out.append(str(Run.draft_cards()))
			Run.draft_skip()
			Run.finish_room()
		elif Run.is_fight(t):
			out.append(str(Run.encounter()))
			out.append(Run.enemy_ability())
			out.append(str(Run.deck_seed()))
			Run.report(0, 200.0, [])
			out.append(str(Run.last))
			out.append(str(Run.reward_choices()))
			out.append(str(Run.enemy_relics()))
			out.append(str(Run.enemy_relic_choices()))
			Run.skip_reward()
			Run.advance()
		else:
			Run.finish_room()
	var text := "\n".join(out)
	Run.stop()
	return text


func test_a_solo_run_is_unchanged(t) -> void:
	# recorded from the run layer before seats existed
	var expected := {1: 1946474867, 2: 853372077, 3: 3028573613, 7: 2264027056, 12345: 192424031}
	for s in expected:
		var h := _walk(int(s)).hash()
		t.equal("seed %d" % int(s), h, int(expected[s]))


func test_every_seat_gets_the_same_map_and_encounters(t) -> void:
	var maps: Array = []
	var rooms: Array = []
	for seat in 4:
		Run.start(7) if seat == 0 else Run.start_shared(7, seat, [0, 1, 2, 3], ["a", "b", "c", "d"])
		maps.append(str(Run.map))
		# every fight room's encounter and enemy commander (room-seeded, shared)
		var enc: Array = []
		for y in Run.ROWS:
			for x in (Run.map[y] as Dictionary).keys():
				enc.append(str(Run.encounter_at(y, int(x))))
		rooms.append("|".join(enc))
		Run.stop()
	t.equal("seat 1 has seat 0's map", maps[1], maps[0])
	t.equal("seat 2", maps[2], maps[0])
	t.equal("seat 3", maps[3], maps[0])
	t.equal("and the same encounters in the same rooms", [rooms[1], rooms[2], rooms[3]], [rooms[0], rooms[0], rooms[0]])


func test_each_seat_rolls_its_own_offers(t) -> void:
	var seeds: Array = []
	var walks: Array = []
	for seat in 4:
		walks.append(_walk(7, seat))
		Run.start(7) if seat == 0 else Run.start_shared(7, seat, [0, 1, 2, 3], ["a", "b", "c", "d"])
		seeds.append(Run.player_seed())
		Run.stop()
	t.equal("seat 0's seed is the run seed", seeds[0], 7)
	t.check("the others have seeds of their own", seeds[1] != seeds[0] and seeds[2] != seeds[1] and seeds[3] != seeds[2] and seeds[1] != seeds[3], str(seeds))
	var distinct := {}
	for w in walks:
		distinct[(w as String).hash()] = true
	t.equal("four seats, four different runs on one map", distinct.size(), 4)
	# the first line of a walk is the map: the same for all
	var first_lines: Array = walks.map(func(w): return String(w).get_slice("
", 0))
	t.equal("the map line is shared", [first_lines[1], first_lines[2], first_lines[3]], [first_lines[0], first_lines[0], first_lines[0]])


func test_the_party_and_public_state(t) -> void:
	Run.start_shared(99, 2, [0, 2, 3], ["Ann", "Cy", "Di"])
	t.equal("this client's seat", Run.seat, 2)
	t.equal("people", Run.humans, [0, 2, 3])
	t.equal("a party entry each", Run.party.map(func(p): return [p["seat"], p["name"]]), [[0, "Ann"], [2, "Cy"], [3, "Di"]])
	t.check("not solo", not Run.is_solo())
	t.equal("a fresh run's public state", [Run.public_state()["seat"], Run.public_state()["state"], Run.public_state()["pos"]], [2, "map", Vector2i(-1, -1)])
	Run.set_party_state(3, {"pos": Vector2i(4, 2), "floor": 2, "state": "fight", "hp": 111.0})
	var di: Dictionary = Run.party[2]
	t.equal("another seat's state is kept", [di["pos"], di["state"], di["hp"]], [Vector2i(4, 2), "fight", 111.0])
	Run.set_party_state(0, {"seat": 9, "state": "won"})
	t.equal("a seat number is never overwritten", [Run.party[0]["seat"], Run.party[0]["state"]], [0, "won"])
	Run.stop()
	t.check("stop() puts the run back to solo", Run.is_solo() and Run.seat == 0 and Run.party.is_empty())
	Run.start_shared(5, 1, [0, 1], ["a", "b"])
	Run.start(5)
	t.check("a plain start() after a shared one is solo again", Run.is_solo() and Run.seat == 0 and Run.party.is_empty() and Run.player_seed() == 5)
	Run.stop()
