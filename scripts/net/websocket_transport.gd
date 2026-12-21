class_name DDWebSocketTransport
extends DDTransport

## The client's end of a real connection: a WebSocket to the lobby server
## (wss:// in production, ws:// for a server on this machine). Works the same on
## desktop and in the web export (Godot's WebSocketPeer wraps the browser's).
## DDNet.poll() must run every frame: that is what drives it.

const CONNECT_TIMEOUT_S := 12.0

var url := ""
var ws := WebSocketPeer.new()
var _was_open := false
var _done := true      ## nothing to poll until open() is called
var _started_ms := 0


func _init(p_url: String) -> void:
	url = p_url
	ws.inbound_buffer_size = 262144
	ws.outbound_buffer_size = 262144


func open() -> void:
	_was_open = false
	_done = false
	_started_ms = Time.get_ticks_msec()
	var err := ws.connect_to_url(url)
	if err != OK:
		_done = true
		closed.emit("cannot connect to %s (error %d)" % [url, err])


func send(msg: Dictionary) -> void:
	if ws.get_ready_state() == WebSocketPeer.STATE_OPEN:
		ws.send_text(JSON.stringify(msg))


func close() -> void:
	ws.close(1000, "bye")


func is_open() -> bool:
	return ws.get_ready_state() == WebSocketPeer.STATE_OPEN


func poll() -> void:
	if _done:
		return
	ws.poll()
	match ws.get_ready_state():
		WebSocketPeer.STATE_CONNECTING:
			if float(Time.get_ticks_msec() - _started_ms) / 1000.0 > CONNECT_TIMEOUT_S:
				ws.close()
				_done = true
				closed.emit("timed out connecting to %s" % url)
		WebSocketPeer.STATE_OPEN:
			if not _was_open:
				_was_open = true
				opened.emit()
			while ws.get_available_packet_count() > 0:
				var json := JSON.new()
				var parsed = json.data if json.parse(ws.get_packet().get_string_from_utf8()) == OK else null
				if parsed is Dictionary:
					message.emit(parsed)
		WebSocketPeer.STATE_CLOSED:
			_done = true
			var why := ws.get_close_reason()
			if why == "":
				why = "connection closed (code %d)" % ws.get_close_code() if _was_open else "could not connect to %s" % url
			closed.emit(why)
