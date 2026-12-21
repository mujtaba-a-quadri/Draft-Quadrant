extends RefCounted
## The `Net` autoload and the lobby screen, over the in-process network: what the
## screen shows in each state, how errors read, and that starting a lobby's run
## sets up the same shared Run for host and guests.

const LOBBY_SCENE := preload("res://scenes/lobby.tscn")


func _world() -> DDLoopbackNetwork:
	var w := DDLoopbackNetwork.new("")
	w.server.rng.seed = 21
	Net.transport_factory = func(): return w.transport()
	Net.scene_changer = func(path): Net.set_meta("last_scene", path)
	if Net.has_meta("last_scene"):
		Net.remove_meta("last_scene")
	# the tests rename the player; the real options file gets its name back in _cleanup
	if not Net.has_meta("real_name"):
		Net.set_meta("real_name", Net.player_name())
	return w


func _cleanup() -> void:
	Net.leave()
	Net.transport_factory = Callable()
	Net.scene_changer = Callable()
	Run.stop()
	if Net.has_meta("real_name"):
		Net.set_player_name(String(Net.get_meta("real_name")))
		Net.remove_meta("real_name")


## Every Label / Button text under a node, joined, to look for words on screen.
func _texts(n: Node) -> String:
	var out := ""
	if n is Label:
		out += (n as Label).text + "\n"
	elif n is Button:
		out += (n as Button).text + "\n"
	for c in n.get_children():
		if c is CanvasItem and not (c as CanvasItem).visible:
			continue
		out += _texts(c)
	return out


func _friend(w: DDLoopbackNetwork, code: String, p_name: String) -> DDNet:
	var f := w.client(p_name)
	f.join(code)
	w.settle()
	return f


func test_the_screen_goes_from_connect_to_lobby_and_back(t) -> void:
	var w := _world()
	var screen: Control = LOBBY_SCENE.instantiate()
	t.add_child(screen)
	t.check("it opens on the connect view", screen.connect_box.visible and not screen.lobby_box.visible)
	t.check("host and join are available", not screen.host_button.disabled and not screen.join_button.disabled)
	screen.name_edit.text = "Ann"
	screen._on_host()
	t.check("while connecting the buttons wait", screen.host_button.disabled)
	w.settle()
	t.check("then the lobby shows", screen.lobby_box.visible and not screen.connect_box.visible)
	t.equal("with the code to share", screen.code_label.text, Net.client.code)
	t.equal("the host's name came from the box", Net.client.seats[0]["name"], "Ann")
	t.equal("four seat rows for four seats", screen.seat_rows.get_child_count(), 4)
	t.check("the host sees START, not READY", screen.start_button.visible and not screen.ready_button.visible)
	t.check("empty seats say they are bots", _texts(screen.seat_rows).count("Bot") == 3, _texts(screen.seat_rows))
	_friend(w, Net.client.code, "Bo")
	_friend(w, Net.client.code, "Cy")
	t.check("friends appear in their seats", _texts(screen.seat_rows).contains("Bo") and _texts(screen.seat_rows).contains("Cy"))
	t.check("the start button counts the players", screen.start_button.text.contains("3 players"), screen.start_button.text)
	screen._on_leave()
	w.settle()
	t.check("leaving shows the connect view again", screen.connect_box.visible and not Net.in_lobby())
	screen.queue_free()
	_cleanup()


func test_errors_read_in_words_and_the_buttons_come_back(t) -> void:
	var w := _world()
	var screen: Control = LOBBY_SCENE.instantiate()
	t.add_child(screen)
	screen.code_edit.text = "zzzzz"
	screen._on_join()
	w.settle()
	t.equal("no such lobby", screen.status_label.text, "There is no lobby with that code.")
	t.check("and the buttons work again", not screen.host_button.disabled and not screen.join_button.disabled)
	screen.code_edit.text = "ab"
	screen._on_join()
	t.check("a short code is refused before it is sent", screen.status_label.text.contains("5 letters"), screen.status_label.text)
	# a full lobby
	screen._on_host()
	w.settle()
	var code := String(Net.client.code)
	screen._on_leave()
	w.settle()
	t.check("(left again)", not Net.in_lobby())
	_cleanup()
	var host := w.client("H")
	host.create_lobby(2)
	w.settle()
	_friend(w, host.code, "G")
	Net.transport_factory = func(): return w.transport()
	screen.code_edit.text = host.code
	screen._on_join()
	w.settle()
	t.equal("a full lobby", screen.status_label.text, "That lobby is full.")
	screen.queue_free()
	_cleanup()


func test_a_server_that_cannot_be_reached_is_said_plainly(t) -> void:
	var w := _world()
	var screen: Control = LOBBY_SCENE.instantiate()
	t.add_child(screen)
	screen._on_host()
	w.settle()
	t.check("hosting worked first", Net.in_lobby())
	# the connection dies
	w.drop(Net.client)
	w.settle()
	t.check("the screen is not stuck in a lobby that is gone", not Net.in_lobby() or Net.client.state == DDNet.STATE_CLOSED)
	screen.queue_free()
	_cleanup()


func test_the_host_starts_a_run_and_everyone_gets_the_same_map(t) -> void:
	var w := _world()
	var started: Array = []
	Net.run_started.connect(func(): started.append(true))
	Net.host(4)
	w.settle()
	var friend := _friend(w, Net.client.code, "Bo")
	var friend_cfg: Array = []
	friend.match_started.connect(func(cfg, humans): friend_cfg.append([cfg, humans]))
	Net.start_run()
	w.settle()
	t.equal("the host's run started", started.size(), 1)
	t.equal("and the map scene was asked for", String(Net.get_meta("last_scene", "")), Net.MAP_SCENE)
	t.equal("the friend was told the same seed", int(friend_cfg[0][0]["seed"]), Run.run_seed)
	t.equal("the host is seat 0 of two people", [Run.seat, Run.humans, Run.shared], [0, [0, 1], true])
	t.equal("with names", Run.party.map(func(p): return p["name"]), ["Player", "Bo"])
	var host_map := str(Run.map)
	# the guest's side: the same seed, seat 1
	Run.start_shared(int(friend_cfg[0][0]["seed"]), friend.seat, friend_cfg[0][1], ["Player", "Bo"])
	t.equal("a guest generates the host's map", str(Run.map), host_map)
	t.equal("as seat 1", Run.seat, 1)
	_cleanup()


func test_a_guest_started_by_the_host(t) -> void:
	var w := _world()
	var host := w.client("Hosty")
	host.create_lobby(4)
	w.settle()
	Net.join(host.code.to_lower())
	w.settle()
	t.check("joined with a lower-case code", Net.in_lobby() and Net.client.seat == 1)
	t.check("a guest cannot start", not Net.is_host())
	Net.start_run()
	w.settle()
	t.check("(nothing happened: only the host starts)", not Run.shared)
	host.start_match({"kind": "run", "seed": 4242, "seats": 4})
	w.settle()
	t.equal("the guest's Run is shared, seat 1, the host's seed", [Run.shared, Run.seat, Run.run_seed], [true, 1, 4242])
	t.equal("it knows who is playing", Run.party.map(func(p): return p["name"]), ["Hosty", "Player"])
	t.equal("and the guest was sent to the map", String(Net.get_meta("last_scene", "")), Net.MAP_SCENE)
	_cleanup()
