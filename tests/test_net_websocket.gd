extends RefCounted
## The lobby server over real WebSockets on this machine (loopback sockets, the
## server and the clients in one process): the same protocol as test_net.gd, now
## through DDWebSocketServer and DDWebSocketTransport.


class Rig extends RefCounted:
	var wss: DDWebSocketServer
	var lobby: DDLobbyServer
	var port := 0
	var clients: Array = []
	var inputs: Array = []     # [client index, seat, tick]
	var errors: Array = []
	var closed: Array = []

	func start() -> bool:
		lobby = DDLobbyServer.new("dev")
		wss = DDWebSocketServer.new(lobby)
		for p in range(38100, 38400):
			if wss.listen(p) == OK:
				port = p
				return true
		return false

	func client(p_name: String) -> DDNet:
		var net := DDNet.new(DDWebSocketTransport.new("ws://127.0.0.1:%d" % port))
		net.player_name = p_name
		var i := clients.size()
		clients.append(net)
		net.input_received.connect(func(seat, tick, _cmd): inputs.append([i, seat, tick]))
		net.error_received.connect(func(code, _t): errors.append([i, code]))
		net.closed.connect(func(reason): closed.append([i, reason]))
		return net

	func poll() -> void:
		wss.poll()
		for c in clients:
			(c as DDNet).poll()

	func stop() -> void:
		wss.stop()


## Poll the rig a frame at a time until `cond` is true (or ~10 s).
func _until(t, rig: Rig, cond: Callable, frames := 600) -> bool:
	for _i in frames:
		rig.poll()
		if cond.call():
			return true
		await t.get_tree().process_frame
	return cond.call()


func test_create_join_start_and_relay_over_real_sockets(t) -> void:
	var rig := Rig.new()
	t.check("a port to listen on", rig.start())
	var a := rig.client("Ann")
	var b := rig.client("Bo")
	a.create_lobby(4)
	var ok := await _until(t, rig, func(): return a.state == DDNet.STATE_LOBBY)
	t.check("the host got a lobby over a socket", ok and a.code.length() == 5, a.state)
	b.join(a.code)
	ok = await _until(t, rig, func(): return b.state == DDNet.STATE_LOBBY and a.seats.size() == 2)
	t.check("the second player joined", ok, "b=%s errors=%s closed=%s" % [b.state, str(rig.errors), str(rig.closed)])
	t.equal("seats", [a.seat, b.seat], [0, 1])
	a.start_match({"deck_seed": 99})
	ok = await _until(t, rig, func(): return a.state == DDNet.STATE_PLAYING and b.state == DDNet.STATE_PLAYING)
	t.check("both are playing", ok)
	t.equal("the config reached the guest", int(b.config["deck_seed"]), 99)
	for tick in 50:
		b.send_input(tick, {"t": "deploy"})
	ok = await _until(t, rig, func(): return rig.inputs.size() >= 50)
	t.check("50 inputs arrived", ok, str(rig.inputs.size()))
	var in_order := true
	for i in rig.inputs.size():
		if int(rig.inputs[i][2]) != i or int(rig.inputs[i][1]) != 1 or int(rig.inputs[i][0]) != 0:
			in_order = false
	t.check("in order, from seat 1, to client 0 only", in_order)
	rig.stop()


func test_a_closed_socket_is_a_drop(t) -> void:
	var rig := Rig.new()
	rig.start()
	var a := rig.client("Ann")
	var b := rig.client("Bo")
	a.create_lobby(4)
	await _until(t, rig, func(): return a.state == DDNet.STATE_LOBBY)
	b.join(a.code)
	await _until(t, rig, func(): return a.seats.size() == 2)
	b.close()
	var ok := await _until(t, rig, func(): return a.seats.size() == 1)
	t.check("the host sees the seat go when the socket closes", ok)
	t.check("the closing client was told", rig.closed.size() >= 1)
	rig.stop()


func test_junk_and_oversize_are_refused(t) -> void:
	var rig := Rig.new()
	rig.start()
	# raw sockets: not JSON five times, then a packet over the limit
	var junk := WebSocketPeer.new()
	junk.connect_to_url("ws://127.0.0.1:%d" % rig.port)
	var big := WebSocketPeer.new()
	big.connect_to_url("ws://127.0.0.1:%d" % rig.port)
	var sent := false
	for _i in 600:
		rig.poll()
		junk.poll()
		big.poll()
		if not sent and junk.get_ready_state() == WebSocketPeer.STATE_OPEN and big.get_ready_state() == WebSocketPeer.STATE_OPEN:
			for _j in 6:
				junk.send_text("this is not json")
			big.send_text("x".repeat(40000))
			sent = true
		if sent and junk.get_ready_state() == WebSocketPeer.STATE_CLOSED and big.get_ready_state() == WebSocketPeer.STATE_CLOSED:
			break
		await t.get_tree().process_frame
	t.check("both connections opened", sent)
	t.equal("five junk messages close the connection", junk.get_ready_state(), WebSocketPeer.STATE_CLOSED)
	t.equal("an oversize packet closes it too", big.get_ready_state(), WebSocketPeer.STATE_CLOSED)
	rig.stop()


func test_a_client_for_nobody_reports_it(t) -> void:
	var rig := Rig.new()
	rig.start()
	var port := rig.port
	rig.stop()
	var net := DDNet.new(DDWebSocketTransport.new("ws://127.0.0.1:%d" % port))
	var reasons: Array = []
	net.closed.connect(func(r): reasons.append(r))
	net.create_lobby(4)
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 16000 and reasons.is_empty():
		net.poll()
		await t.get_tree().process_frame
	t.check("a refused connection ends in closed()", not reasons.is_empty())
	t.equal("and the state says so", net.state, DDNet.STATE_CLOSED)
