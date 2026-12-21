class_name DDWebSocketServer
extends RefCounted

## DDLobbyServer behind real WebSockets: this only moves bytes. Accepts TCP
## connections (in production from Caddy on this machine, which holds the TLS
## certificate and the public port), upgrades them to WebSocket, and feeds each
## text message to the lobby as JSON. Call poll() every frame.
##
## Guards: a handshake must finish in HANDSHAKE_TIMEOUT_S, a packet over
## MAX_PACKET bytes closes the connection, so does more than MAX_MSGS_PER_S
## messages in one second, or five messages that are not JSON objects.

const HANDSHAKE_TIMEOUT_S := 10.0
const MAX_PACKET := 32768
const MAX_MSGS_PER_S := 300
const MAX_CONNS := 2000
const MAX_BAD := 5

var lobby: DDLobbyServer
var tcp := TCPServer.new()
var _conns := {}   # id -> {ws, born_ms, opened, sec, count, bad}
var _next_id := 1
## Counters for the log line.
var stats := {"accepted": 0, "closed": 0, "messages": 0, "refused": 0}


func _init(p_lobby: DDLobbyServer) -> void:
	lobby = p_lobby
	lobby.send = _send


## Listen on `bind_address:port` (127.0.0.1 behind Caddy; "*" for every interface).
func listen(port: int, bind_address := "127.0.0.1") -> Error:
	return tcp.listen(port, bind_address)


func port() -> int:
	return tcp.get_local_port()


func stop() -> void:
	for id in _conns.keys():
		(_conns[id]["ws"] as WebSocketPeer).close(1001, "server stopping")
	tcp.stop()


func connection_count() -> int:
	return _conns.size()


func poll() -> void:
	while tcp.is_connection_available():
		var stream := tcp.take_connection()
		if _conns.size() >= MAX_CONNS:
			stream.disconnect_from_host()
			stats["refused"] += 1
			continue
		var ws := WebSocketPeer.new()
		ws.inbound_buffer_size = MAX_PACKET * 2
		ws.outbound_buffer_size = 262144
		ws.max_queued_packets = 256
		if ws.accept_stream(stream) != OK:
			stats["refused"] += 1
			continue
		_conns[_next_id] = {"ws": ws, "born_ms": Time.get_ticks_msec(), "opened": false, "sec": 0, "count": 0, "bad": 0}
		_next_id += 1
		stats["accepted"] += 1
	for id in _conns.keys():
		_poll_conn(id)


func _poll_conn(id: int) -> void:
	var c: Dictionary = _conns[id]
	var ws: WebSocketPeer = c["ws"]
	ws.poll()
	match ws.get_ready_state():
		WebSocketPeer.STATE_CONNECTING:
			if float(Time.get_ticks_msec() - int(c["born_ms"])) / 1000.0 > HANDSHAKE_TIMEOUT_S:
				ws.close()
				_drop(id)
		WebSocketPeer.STATE_OPEN:
			if not bool(c["opened"]):
				c["opened"] = true
				lobby.on_connect(id)
			while ws.get_available_packet_count() > 0:
				var pkt := ws.get_packet()
				if pkt.size() > MAX_PACKET:
					ws.close(1009, "message too big")
					break
				var now_s := int(Time.get_ticks_msec() / 1000)
				if now_s != int(c["sec"]):
					c["sec"] = now_s
					c["count"] = 0
				c["count"] = int(c["count"]) + 1
				if int(c["count"]) > MAX_MSGS_PER_S:
					ws.close(1008, "too many messages")
					break
				var json := JSON.new()
				var parsed = json.data if json.parse(pkt.get_string_from_utf8()) == OK else null
				if parsed is Dictionary:
					stats["messages"] += 1
					lobby.on_message(id, parsed)
				else:
					c["bad"] = int(c["bad"]) + 1
					if int(c["bad"]) >= MAX_BAD:
						ws.close(1003, "not JSON")
						break
		WebSocketPeer.STATE_CLOSED:
			_drop(id)


func _drop(id: int) -> void:
	if not _conns.has(id):
		return
	if bool(_conns[id]["opened"]):
		lobby.on_disconnect(id)
	_conns.erase(id)
	stats["closed"] += 1


func _send(conn: int, msg: Dictionary) -> void:
	if not _conns.has(conn):
		return
	var ws: WebSocketPeer = _conns[conn]["ws"]
	if ws.get_ready_state() == WebSocketPeer.STATE_OPEN:
		ws.send_text(JSON.stringify(msg))
