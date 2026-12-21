class_name DDLoopbackNetwork
extends RefCounted

## An in-process "internet": one DDLobbyServer and any number of clients, with the
## messages going through a queue (and through JSON, as on a real socket, so a
## message that would not survive the wire fails here too). Used by the tests and
## for offline play. Nothing moves until pump() is called, so a test controls time:
## `latency` is how many pumps a message takes each way.

var server: DDLobbyServer
var latency := 1
var _now := 0
var _next_conn := 1
var _queue: Array = []        # {at, to_server, conn, text}
var _transports := {}         # conn -> DDLoopbackTransport
## Messages seen by the server from each client, for tests that look at the wire.
var log_enabled := false
var wire_log: Array = []


func _init(p_build := "") -> void:
	server = DDLobbyServer.new(p_build)
	server.rng.seed = 7
	server.send = _server_send


## A new pipe into this network (what Net's `transport_factory` hands out).
func transport() -> DDLoopbackTransport:
	var tr := DDLoopbackTransport.new(self, _next_conn)
	_transports[_next_conn] = tr
	_next_conn += 1
	return tr


## A new client (a DDNet on a loopback transport). It is not connected yet.
func client(p_name := "Player") -> DDNet:
	var net := DDNet.new(transport())
	net.player_name = p_name
	return net


## Deliver everything that is due, one step of time.
func pump() -> void:
	_now += 1
	var due: Array = []
	var later: Array = []
	for q in _queue:
		if int(q["at"]) <= _now:
			due.append(q)
		else:
			later.append(q)
	_queue = later
	for q in due:
		var conn: int = int(q["conn"])
		match String(q["kind"]):
			"connect":
				server.on_connect(conn)
				(_transports[conn] as DDLoopbackTransport).opened.emit()
			"to_server":
				var msg: Dictionary = JSON.parse_string(String(q["text"]))
				if log_enabled:
					wire_log.append({"conn": conn, "msg": msg})
				server.on_message(conn, msg)
			"to_client":
				if _transports.has(conn):
					(_transports[conn] as DDLoopbackTransport).message.emit(JSON.parse_string(String(q["text"])))
			"drop":
				server.on_disconnect(conn)
				if _transports.has(conn):
					(_transports[conn] as DDLoopbackTransport).closed.emit(String(q["text"]))


## Pump until nothing is in flight (or `max_steps`). Returns the pumps used.
func settle(max_steps := 10000) -> int:
	var n := 0
	while not _queue.is_empty() and n < max_steps:
		pump()
		n += 1
	return n


func in_flight() -> int:
	return _queue.size()


func _enqueue(kind: String, conn: int, text := "") -> void:
	_queue.append({"at": _now + latency, "kind": kind, "conn": conn, "text": text})


func _server_send(conn: int, msg: Dictionary) -> void:
	_enqueue("to_client", conn, JSON.stringify(msg))


## Cut a client's connection the way a dropped socket would be (the server hears
## about it after `latency`).
func drop(net: DDNet, reason := "dropped") -> void:
	var tr: DDLoopbackTransport = net.transport as DDLoopbackTransport
	tr.connected = false
	_enqueue("drop", tr.conn, reason)


