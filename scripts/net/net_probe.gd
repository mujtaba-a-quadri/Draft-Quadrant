extends Node

## --netprobe=<url>: two clients in this one process make a lobby on a real server
## through real WebSockets, start a match, relay inputs / a hash / an event, and
## print `NETPROBE ok ...` or `NETPROBE FAIL <where>`. The desktop build and the web
## export both run it (tools/web_hash_check.py --net), so the browser's WebSocket
## is checked against the real server, not just the desktop's.

const INPUTS := 40
const TIMEOUT_S := 25.0

var url := ""
var a: DDNet
var b: DDNet
var step := 0
var started_ms := 0
var got_inputs := 0
var got_hash := ""
var got_event := ""
var in_order := true
var last_tick := -1


func setup(p_url: String) -> void:
	url = p_url
	a = DDNet.new(DDWebSocketTransport.new(url))
	a.player_name = "probe-a"
	b = DDNet.new(DDWebSocketTransport.new(url))
	b.player_name = "probe-b"
	b.input_received.connect(_on_input)
	b.hash_received.connect(func(_s, _t, h): got_hash = h)
	b.event_received.connect(func(_s, kind, data): got_event = "%s:%s" % [kind, str(data)])


func _ready() -> void:
	started_ms = Time.get_ticks_msec()
	print("NETPROBE start %s" % url)
	a.create_lobby(4)


func _on_input(seat: int, tick: int, _cmd: Dictionary) -> void:
	got_inputs += 1
	if seat != 0 or tick != last_tick + 1:
		in_order = false
	last_tick = tick


func _process(_delta: float) -> void:
	a.poll()
	b.poll()
	if float(Time.get_ticks_msec() - started_ms) / 1000.0 > TIMEOUT_S:
		_end("FAIL timeout at step %d (a=%s b=%s a_err=%s b_err=%s)" % [step, a.state, b.state, a.last_error, b.last_error])
		return
	match step:
		0:
			if a.state == DDNet.STATE_LOBBY:
				step = 1
				b.join(a.code)
		1:
			if b.state == DDNet.STATE_LOBBY and a.seats.size() == 2:
				step = 2
				a.start_match({"probe": true, "n": 7})
		2:
			if a.state == DDNet.STATE_PLAYING and b.state == DDNet.STATE_PLAYING:
				if int(b.config.get("n", 0)) != 7:
					_end("FAIL config did not arrive")
					return
				step = 3
				for tick in INPUTS:
					a.send_input(tick, {"t": "deploy", "x": 1.5})
				a.send_hash(30, "00112233445566ff")
				a.send_event("hello", {"n": 3})
		3:
			if got_inputs >= INPUTS and got_hash != "" and got_event != "":
				if not in_order:
					_end("FAIL inputs out of order or mis-stamped")
				elif got_hash != "00112233445566ff" or not got_event.begins_with("hello:"):
					_end("FAIL hash or event wrong (%s / %s)" % [got_hash, got_event])
				else:
					_end("ok code=%s inputs=%d ms=%d" % [a.code, got_inputs, Time.get_ticks_msec() - started_ms])


func _end(text: String) -> void:
	set_process(false)
	print("NETPROBE " + text)
	a.close()
	b.close()
	get_tree().quit(0 if text.begins_with("ok") else 1)
