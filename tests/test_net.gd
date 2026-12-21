extends RefCounted
## DDNet and the lobby server, over the in-process loopback network (no sockets):
## the protocol, seats, host, ready/start, relay order and latency, errors, drops.


class Listener extends RefCounted:
	var inputs: Array = []
	var hashes: Array = []
	var events: Array = []
	var errors: Array = []
	var started: Array = []
	var lobbies := 0

	func _init(net: DDNet) -> void:
		net.input_received.connect(func(seat, tick, cmd): inputs.append([seat, tick, cmd]))
		net.hash_received.connect(func(seat, tick, h): hashes.append([seat, tick, h]))
		net.event_received.connect(func(seat, kind, data): events.append([seat, kind, data]))
		net.error_received.connect(func(code, _text): errors.append(code))
		net.match_started.connect(func(cfg, humans): started.append([cfg, humans]))
		net.lobby_changed.connect(func(): lobbies += 1)


## A network with `n` clients, the first one already hosting a lobby of `max_players`.
func _lobby(n: int, max_players := 4) -> Dictionary:
	var net := DDLoopbackNetwork.new("dev")
	var clients: Array = []
	var listeners: Array = []
	for i in n:
		var c := net.client("P%d" % i)
		clients.append(c)
		listeners.append(Listener.new(c))
	clients[0].create_lobby(max_players)
	net.settle()
	for i in range(1, n):
		clients[i].join(clients[0].code)
		net.settle()
	return {"net": net, "clients": clients, "ls": listeners}


func test_create_and_join_a_lobby(t) -> void:
	var l := _lobby(3)
	var a: DDNet = l["clients"][0]
	var b: DDNet = l["clients"][1]
	var c: DDNet = l["clients"][2]
	t.equal("the code is 5 characters", a.code.length(), 5)
	t.check("from the unambiguous alphabet", a.code.count("0") + a.code.count("O") + a.code.count("1") + a.code.count("I") == 0, a.code)
	t.equal("all three see the same code", [b.code, c.code], [a.code, a.code])
	t.equal("seats in join order", [a.seat, b.seat, c.seat], [0, 1, 2])
	t.equal("the creator is the host", [a.host_seat, a.is_host(), b.is_host()], [0, true, false])
	t.equal("everyone sees three seats", [a.seats.size(), b.seats.size(), c.seats.size()], [3, 3, 3])
	t.equal("names come through", a.seats.map(func(s): return s["name"]), ["P0", "P1", "P2"])
	t.equal("state", [a.state, b.state], [DDNet.STATE_LOBBY, DDNet.STATE_LOBBY])
	t.equal("max seats", c.max_seats, 4)


func test_a_code_is_forgiving_about_how_it_is_typed(t) -> void:
	var l := _lobby(1)
	var net: DDLoopbackNetwork = l["net"]
	var a: DDNet = l["clients"][0]
	var b := net.client("B")
	b.join("  %s-" % a.code.to_lower().insert(2, " "))
	net.settle()
	t.equal("joined with a lower-case, spaced code", b.code, a.code)


func test_errors(t) -> void:
	var l := _lobby(2, 2)
	var net: DDLoopbackNetwork = l["net"]
	var a: DDNet = l["clients"][0]
	var ls: Array = l["ls"]
	var c := net.client("C")
	var lc := Listener.new(c)
	c.join(a.code)
	net.settle()
	t.equal("a full lobby", lc.errors, ["full"])
	var d := net.client("D")
	var ld := Listener.new(d)
	d.join("ZZZZZ")
	net.settle()
	t.equal("no such lobby", ld.errors, ["no_lobby"])
	var b: DDNet = l["clients"][1]
	b.start_match({"x": 1})
	net.settle()
	t.equal("only the host starts", (ls[1] as Listener).errors, ["not_host"])
	var e := net.client("E")
	var le := Listener.new(e)
	e.create_lobby(2)
	net.settle()
	e.create_lobby(2)
	net.settle()
	t.equal("a second lobby while in one", le.errors, ["already"])


func test_build_and_version_must_match(t) -> void:
	var net := DDLoopbackNetwork.new("release-7")
	var a := net.client("A")
	var la := Listener.new(a)
	a.create_lobby(4)
	net.settle()
	t.equal("a different build is refused", la.errors, ["build"])
	t.equal("and gets no lobby", a.code, "")


func test_ready_start_and_the_start_message(t) -> void:
	var l := _lobby(3)
	var net: DDLoopbackNetwork = l["net"]
	var a: DDNet = l["clients"][0]
	var b: DDNet = l["clients"][1]
	b.set_ready(true)
	net.settle()
	t.equal("ready shows for everyone", a.seats.map(func(s): return s["ready"]), [false, true, false])
	var cfg := {"deck_seed": 31337, "bots": ["", "v3"], "elite": ""}
	a.start_match(cfg)
	net.settle()
	for i in 3:
		var ls: Listener = l["ls"][i]
		t.equal("seat %d got one start" % i, ls.started.size(), 1)
		t.equal("with the config", int((ls.started[0][0] as Dictionary)["deck_seed"]), 31337)
		t.equal("and who is human", ls.started[0][1], [0, 1, 2])
		t.equal("seat %d is playing" % i, (l["clients"][i] as DDNet).state, DDNet.STATE_PLAYING)
	var late := net.client("Late")
	var ll := Listener.new(late)
	late.join(a.code)
	net.settle()
	t.equal("nobody joins a match that has started", ll.errors, ["started"])


func test_relay_stamps_the_sender_and_keeps_order(t) -> void:
	var l := _lobby(3)
	var net: DDLoopbackNetwork = l["net"]
	var a: DDNet = l["clients"][0]
	var b: DDNet = l["clients"][1]
	for tick in 100:
		b.send_input(tick, {"t": "deploy", "i": tick % 4, "x": 12.5 + tick, "y": 7.25})
	b.send_hash(90, "0123456789abcdef")
	b.send_event("pick_room", {"floor": 3, "x": 2})
	net.settle()
	var la: Listener = l["ls"][0]
	var lc: Listener = l["ls"][2]
	var lb: Listener = l["ls"][1]
	t.equal("100 inputs reach seat 0", la.inputs.size(), 100)
	t.equal("and seat 2", lc.inputs.size(), 100)
	t.equal("none come back to the sender", lb.inputs.size(), 0)
	var ordered := true
	for i in 100:
		if int(la.inputs[i][1]) != i or int(la.inputs[i][0]) != 1:
			ordered = false
	t.check("in order, stamped with seat 1", ordered)
	t.equal("an input keeps its fields", [la.inputs[7][2]["t"], int(la.inputs[7][2]["i"]), float(la.inputs[7][2]["x"])], ["deploy", 3, 19.5])
	t.equal("a hash", la.hashes, [[1, 90, "0123456789abcdef"]])
	t.equal("an event", [la.events[0][0], la.events[0][1], int(la.events[0][2]["floor"])], [1, "pick_room", 3])
	a.send_event("only_for_two", 1, 2)
	net.settle()
	t.equal("a message to one seat reaches only that seat", [lc.events.size(), (l["ls"][1] as Listener).events.size()], [2, 0])


func test_relay_refuses_what_it_does_not_know(t) -> void:
	var l := _lobby(2)
	var net: DDLoopbackNetwork = l["net"]
	var a: DDNet = l["clients"][0]
	a.transport.send({"t": "relay", "kind": "exec", "data": {}, "to": -1})
	a.transport.send({"t": "relay", "kind": "event", "data": {"kind": "x", "data": "y".repeat(20000)}, "to": -1})
	a.transport.send({"t": "nonsense"})
	net.settle()
	t.equal("three errors", (l["ls"][0] as Listener).errors, ["bad_message", "too_big", "bad_message"])
	t.equal("nothing was relayed", (l["ls"][1] as Listener).events.size(), 0)


func test_latency_delays_but_never_reorders(t) -> void:
	var l := _lobby(2)
	var net: DDLoopbackNetwork = l["net"]
	net.latency = 5
	var b: DDNet = l["clients"][1]
	var la: Listener = l["ls"][0]
	for tick in 20:
		b.send_input(tick, {})
		net.pump()
	t.check("after a few pumps, not everything has arrived", la.inputs.size() < 20)
	net.settle()
	t.equal("then all of it has", la.inputs.size(), 20)
	var ticks: Array = la.inputs.map(func(i): return i[1])
	var sorted := ticks.duplicate()
	sorted.sort()
	t.equal("in order", ticks, sorted)


func test_leaving_and_dropping(t) -> void:
	var l := _lobby(3)
	var net: DDLoopbackNetwork = l["net"]
	var a: DDNet = l["clients"][0]
	var b: DDNet = l["clients"][1]
	var c: DDNet = l["clients"][2]
	a.leave()
	net.settle()
	t.equal("the host left: the next seat hosts", [b.host_seat, c.host_seat], [1, 1])
	t.equal("two seats remain", b.seats.size(), 2)
	t.equal("the leaver is back to ready", [a.state, a.code], [DDNet.STATE_READY, ""])
	net.drop(c)
	net.settle()
	t.equal("a dropped player's seat is freed in a lobby", b.seats.size(), 1)
	net.drop(b)
	net.settle()
	t.equal("an empty lobby is removed", net.server.lobby_count(), 0)


func test_a_dropped_player_keeps_the_seat_once_the_match_started(t) -> void:
	var l := _lobby(2)
	var net: DDLoopbackNetwork = l["net"]
	var a: DDNet = l["clients"][0]
	var b: DDNet = l["clients"][1]
	a.start_match({})
	net.settle()
	net.drop(b)
	net.settle()
	t.equal("the seat is still there", a.seats.size(), 2)
	t.equal("marked as gone", a.seats.map(func(s): return s["connected"]), [true, false])
	t.equal("so the match can bot-fill it", a.connected_humans(), [0])
	a.send_input(5, {})
	net.settle()
	t.equal("the survivor can still send without anyone to hear it", (l["ls"][1] as Listener).inputs.size(), 0)


func test_up_to_eight_seats_and_no_more(t) -> void:
	var l := _lobby(8, 8)
	t.equal("eight seats", (l["clients"][0] as DDNet).seats.size(), 8)
	var net: DDLoopbackNetwork = l["net"]
	var extra := net.client("Nine")
	var le := Listener.new(extra)
	extra.join((l["clients"][0] as DDNet).code)
	net.settle()
	t.equal("a ninth is turned away", le.errors, ["full"])
	var big := net.client("Big")
	big.create_lobby(50)
	net.settle()
	t.equal("a lobby asked for 50 seats gets the maximum", big.max_seats, 8)
