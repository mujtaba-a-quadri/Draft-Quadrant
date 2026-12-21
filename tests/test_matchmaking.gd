extends RefCounted
## Matchmaking (step C3) and the shared map (C2): the server pairs waiting players,
## handles a cancel that crosses a pairing and a partner who drops, and `Net` trades
## loadouts and keeps everyone's public run state in step.


class Rec extends RefCounted:
	var paired: Array = []     # [match, opponent, host?]
	var unpaired: Array = []
	var loadouts: Array = []   # [from, match]
	var parties: Array = []    # [from, state]

	func _init(net: DDNet) -> void:
		net.paired.connect(func(m, o, h): paired.append([m, o, h]))
		net.unpaired.connect(func(m): unpaired.append(m))
		net.loadout_received.connect(func(s, m, _l): loadouts.append([s, m]))
		net.party_received.connect(func(s, st): parties.append([s, st]))


## `n` players in a started run lobby. Returns {net, clients, recs}.
func _started(n: int) -> Dictionary:
	var w := DDLoopbackNetwork.new("")
	w.server.rng.seed = 5
	var clients: Array = []
	var recs: Array = []
	for i in n:
		var c := w.client("P%d" % i)
		clients.append(c)
		recs.append(Rec.new(c))
	clients[0].create_lobby(4)
	w.settle()
	for i in range(1, n):
		clients[i].join(clients[0].code)
		w.settle()
	clients[0].start_match({"kind": "run", "seed": 1})
	w.settle()
	return {"net": w, "clients": clients, "recs": recs}


func test_two_waiting_players_are_paired(t) -> void:
	var s := _started(3)
	var w: DDLoopbackNetwork = s["net"]
	var c: Array = s["clients"]
	var r: Array = s["recs"]
	c[2].wait_for_opponent(4, 1)
	w.settle()
	t.equal("one waiting player is just waiting", [r[0].paired.size(), r[2].paired.size()], [0, 0])
	c[1].wait_for_opponent(6, 3)
	w.settle()
	t.equal("the second waiter completes a pair", [r[1].paired.size(), r[2].paired.size(), r[0].paired.size()], [1, 1, 0])
	t.equal("each is told who the other is", [r[1].paired[0][1], r[2].paired[0][1]], [2, 1])
	t.equal("the lower seat hosts", [r[1].paired[0][2], r[2].paired[0][2]], [true, false])
	t.equal("same match id", r[1].paired[0][0], r[2].paired[0][0])
	t.check("neither is waiting any more", not c[1].waiting and not c[2].waiting)
	c[0].wait_for_opponent(2, 0)
	w.settle()
	t.equal("the odd one out keeps waiting", r[0].paired.size(), 0)


func test_players_on_different_monster_rooms_and_floors_still_fight(t) -> void:
	var s := _started(2)
	var w: DDLoopbackNetwork = s["net"]
	var c: Array = s["clients"]
	c[0].wait_for_opponent(1, 0)
	c[1].wait_for_opponent(8, 5)
	w.settle()
	t.check("paired although the rooms and floors differ", (s["recs"][0] as Rec).paired.size() == 1 and (s["recs"][1] as Rec).paired.size() == 1)


func test_cancelling_leaves_the_queue(t) -> void:
	var s := _started(2)
	var w: DDLoopbackNetwork = s["net"]
	var c: Array = s["clients"]
	c[0].wait_for_opponent(2, 0)
	w.settle()
	c[0].cancel_wait()
	w.settle()
	c[1].wait_for_opponent(2, 1)
	w.settle()
	t.equal("nobody to pair with after a cancel", [(s["recs"][0] as Rec).paired.size(), (s["recs"][1] as Rec).paired.size()], [0, 0])


func test_a_cancel_that_crosses_a_pairing_hands_the_other_player_back(t) -> void:
	var s := _started(3)
	var w: DDLoopbackNetwork = s["net"]
	var c: Array = s["clients"]
	var r: Array = s["recs"]
	c[0].wait_for_opponent(3, 0)
	w.settle()
	c[1].wait_for_opponent(3, 1)
	w.pump()    # the server has paired 0 and 1; its message has not reached 0 yet
	c[0].cancel_wait()
	w.settle()
	t.equal("player 1 was told the pairing fell through", r[1].unpaired.size(), 1)
	t.check("and is waiting again", c[1].waiting)
	t.equal("player 0 (who cancelled) never took the pairing", c[0].pairing.size(), 0)
	c[2].wait_for_opponent(3, 2)
	w.settle()
	t.equal("player 1 is paired with the next waiter", [r[2].paired.size(), r[1].paired.size()], [1, 2])


func test_a_partner_who_drops_before_the_fight(t) -> void:
	var s := _started(3)
	var w: DDLoopbackNetwork = s["net"]
	var c: Array = s["clients"]
	var r: Array = s["recs"]
	c[0].wait_for_opponent(2, 0)
	c[1].wait_for_opponent(2, 1)
	w.settle()
	t.equal("paired", r[0].paired.size(), 1)
	w.drop(c[1])
	w.settle()
	t.equal("the one left is told", r[0].unpaired.size(), 1)
	t.check("and waits again", c[0].waiting)
	c[2].wait_for_opponent(3, 0)
	w.settle()
	t.equal("then gets the next player", r[2].paired.size(), 1)


func test_pair_done_forgets_the_pairing(t) -> void:
	var s := _started(2)
	var w: DDLoopbackNetwork = s["net"]
	var c: Array = s["clients"]
	c[0].wait_for_opponent(1, 0)
	c[1].wait_for_opponent(1, 0)
	w.settle()
	c[0].pair_done()
	w.settle()
	t.equal("the server has no pairing left", (w.server._lobbies.values()[0]["pairs"] as Dictionary).size(), 0)
	w.drop(c[1])
	w.settle()
	t.equal("so a later drop tells nobody", (s["recs"][0] as Rec).unpaired.size(), 0)


func test_waiting_needs_a_running_match(t) -> void:
	var w := DDLoopbackNetwork.new("")
	var a := w.client("A")
	var errors: Array = []
	a.error_received.connect(func(code, _t): errors.append(code))
	a.create_lobby(2)
	w.settle()
	a.wait_for_opponent(1, 0)
	w.settle()
	t.equal("not before the run starts", errors, ["not_in_lobby"])


# ------------------------------------------------------------------ Net and the map

func _net_world(friends: int) -> Dictionary:
	var w := DDLoopbackNetwork.new("")
	w.server.rng.seed = 9
	Net.transport_factory = func(): return w.transport()
	Net.scene_changer = func(path): Net.set_meta("last_scene", path)
	var fr: Array = []
	var recs: Array = []
	Net.host(4)
	w.settle()
	for i in friends:
		var f := w.client("F%d" % i)
		fr.append(f)
		recs.append(Rec.new(f))
		f.join(Net.client.code)
		w.settle()
	Net.start_run()
	w.settle()
	return {"net": w, "friends": fr, "recs": recs}


func _cleanup() -> void:
	Net.leave()
	Net.transport_factory = Callable()
	Net.scene_changer = Callable()
	Run.stop()
	if Net.has_meta("last_scene"):
		Net.remove_meta("last_scene")


func test_the_map_shows_where_everyone_is(t) -> void:
	var s := _net_world(2)
	var w: DDLoopbackNetwork = s["net"]
	var fr: Array = s["friends"]
	var recs: Array = s["recs"]
	t.check("a friend heard where the host starts", (recs[0] as Rec).parties.size() >= 1)
	t.equal("at the start of the run, on the map", [(recs[0] as Rec).parties[0][0], (recs[0] as Rec).parties[0][1]["state"]], [0, "map"])
	# the host walks into floor 1
	Run.picking = false
	var first: Array = Run.next_rooms()
	Run.enter(int(first[0]))
	Net._process(1.0)
	w.settle()
	var last: Array = (recs[1] as Rec).parties.back()
	t.equal("the move was sent", [last[0], int(last[1]["pos"][1]), int(last[1]["floor"])], [0, 0, 0])
	# a friend moves: the host's party panel follows
	fr[0].send_party({"pos": [3, 4], "floor": 4, "hp": 120.0, "state": "fight"})
	w.settle()
	var p: Dictionary = {}
	for e in Run.party:
		if int(e["seat"]) == 1:
			p = e
	t.equal("a friend's state is in Run.party", [p["pos"], p["floor"], p["state"], p["hp"]], [Vector2i(3, 4), 4, "fight", 120.0])
	_cleanup()


func test_net_decides_when_there_is_someone_to_fight(t) -> void:
	var s := _net_world(1)
	var w: DDLoopbackNetwork = s["net"]
	var fr: Array = s["friends"]
	t.check("a friend on the map: pairing is possible", Net.can_pair())
	fr[0].send_party({"pos": [0, 0], "floor": 0, "hp": 250.0, "state": "out"})
	w.settle()
	t.check("a friend who is out does not count", not Net.can_pair())
	fr[0].send_party({"pos": [0, 0], "floor": 0, "hp": 250.0, "state": "map"})
	w.settle()
	t.check("back on the map, they do", Net.can_pair())
	w.drop(fr[0])
	w.settle()
	t.check("a friend who dropped does not", not Net.can_pair())
	_cleanup()


func test_pairing_trades_loadouts_and_hands_over_a_fight(t) -> void:
	var s := _net_world(1)
	var w: DDLoopbackNetwork = s["net"]
	var f: DDNet = s["friends"][0]
	var f_rec: Rec = s["recs"][0]
	var ready: Array = []
	Net.pvp_ready.connect(func(opp): ready.append(opp))
	Run.deck = ["troll", "militia"]
	Run.ability = "flame"
	Net.begin_monster_wait(2, 3)
	t.check("waiting is on show", Run.waiting and Run.public_state()["state"] == "waiting")
	w.settle()
	f.wait_for_opponent(5, 1)
	w.settle()
	t.equal("the friend was paired with the host", [f_rec.paired.size(), f_rec.paired[0][1]], [1, 0])
	t.check("the host sent its loadout over", f_rec.loadouts.size() == 1 and f_rec.loadouts[0][0] == 0)
	t.equal("nothing starts until the friend's loadout is here", ready.size(), 0)
	f.send_loadout(0, int(f_rec.paired[0][0]), {"name": "Fenn", "deck": ["snowman"], "deck_up": [true], "ability": "drone",
		"relics": ["whetstone"], "puissance": 2.0, "armor": 1.0, "seat": 1})
	w.settle()
	t.equal("then the fight is ready", ready.size(), 1)
	t.equal("with their loadout", [ready[0]["name"], ready[0]["ability"], ready[0]["deck"]], ["Fenn", "drone", ["snowman"]])
	t.check("and the host is not waiting any more", not Run.waiting)
	# the run takes the opponent as this fight's enemy
	Run.picking = false
	Run.enter(int(Run.next_rooms()[0]))
	Run.start_pvp(ready[0])
	t.equal("their deck is the enemy's", Run.encounter()["deck"], ["snowman"])
	t.equal("their commander", Run.enemy_ability(), "drone")
	t.equal("their relics", Run.enemy_relics(), ["whetstone"])
	t.equal("their scaling and upgrades", [Run.enemy_puissance(), Run.enemy_armor(), Run.enemy_deck_up()], [2.0, 1.0, [true]])
	t.check("the encounter is named after them", String(Run.encounter()["name"]).contains("Fenn"))
	Run.room_done = true   # (as if the fight had been won)
	Run.enter(int(Run.next_rooms()[0]))
	t.check("the next room forgets them", Run.pvp.is_empty())
	_cleanup()


func test_fighting_a_bot_instead(t) -> void:
	var s := _net_world(1)
	var w: DDLoopbackNetwork = s["net"]
	var f: DDNet = s["friends"][0]
	var f_rec: Rec = s["recs"][0]
	Net.begin_monster_wait(2, 3)
	w.settle()
	Net.fight_bot_instead()
	w.settle()
	t.check("not waiting after choosing the bot", not Run.waiting and not Net.client.waiting)
	f.wait_for_opponent(2, 0)
	w.settle()
	t.equal("so the friend is not paired with them", f_rec.paired.size(), 0)
	# the other way round: paired, then the host chooses the bot
	Net.begin_monster_wait(2, 3)
	w.settle()
	t.equal("a waiting friend is picked up at once", f_rec.paired.size(), 1)
	Net.fight_bot_instead()
	w.settle()
	t.equal("choosing the bot after a pairing hands the friend back", f_rec.unpaired.size(), 1)
	t.check("who waits again", f.waiting)
	_cleanup()


## The arena of a paired fight: the opponent's run is the enemy side.
func test_the_arena_of_a_paired_fight_is_set_up_from_their_run(t) -> void:
	t.teardown()
	Run.start_shared(31, 0, [0, 1], ["Ann", "Fenn"])
	Run.picking = false
	var monster := -1
	for x in Run.next_rooms():
		if Run.room_type_at(0, int(x)) == "monster":
			monster = int(x)
			break
	t.check("floor 1 has a monster room", monster >= 0)
	Run.enter(monster)
	var them := {"name": "Fenn", "seat": 1, "deck": ["snowman", "snowman", "troll", "militia"], "deck_up": [true, false, false, true],
		"ability": "drone", "relics": ["whetstone"], "puissance": 2.0, "armor": 1.0}
	Run.start_pvp(them)
	var a: Node = t.ARENA_SCENE.instantiate()
	t.add_child(a)
	t.arena = a
	t.equal("the enemy deck is theirs", (a.deck_lists[1] as Array).duplicate(), ["snowman", "snowman", "troll", "militia"])
	t.equal("with their upgrades", a.deck_upgrades[1], [true, false, false, true])
	t.equal("their commander", a.ability[1], "drone")
	t.equal("their relics", a.relics[1], ["whetstone"])
	# their run's base (2 and 1), plus their Whetstone's +1 Puissance, as in their own fights
	t.equal("their Puissance and Armor", [a.puissance[1], a.armor[1]], [3.0, 1.0])
	t.equal("and yours is your own run's", (a.deck_lists[0] as Array).size(), Run.deck.size())
	t.check("a bot plays them (until the networked match)", bool(a.bot_players[1]))
	Run.stop()
