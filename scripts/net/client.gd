class_name DDNet
extends RefCounted

## The game's one view of the network: lobbies and seats, and the three kinds of
## message a lockstep match sends (inputs, state hashes, events). It talks to a
## DDTransport and to nothing else, so the same code runs against the in-process
## loopback (tests, offline) and the WebSocket server.
##
##   var net := DDNet.new(transport)
##   net.create_lobby(4)            # or net.join("K7QPD")
##   net.lobby_changed.connect(...)  # seats, who is host, who is ready
##   net.start_match(config)         # host; everyone gets match_started
##   net.send_input(tick, cmd)       # a match's player input, stamped with its tick
##   net.input_received.connect(func(seat, tick, cmd): ...)
##
## Call poll() every frame (it only polls the transport). JSON turns every number
## into a float: this class converts the fields it owns (seats, ticks) back to
## int; the contents of `cmd` / `data` / `config` come back as JSON gives them, and
## the receiving game code uses int() where it needs one, as replays do.

const STATE_OFFLINE := "offline"
const STATE_CONNECTING := "connecting"
const STATE_READY := "ready"        ## connected and greeted, not in a lobby
const STATE_LOBBY := "lobby"
const STATE_PLAYING := "playing"
const STATE_CLOSED := "closed"

signal connected
signal lobby_changed
signal match_started(config: Dictionary, humans: Array)
signal input_received(seat: int, tick: int, cmd: Dictionary)
signal hash_received(seat: int, tick: int, hash: String)
signal event_received(seat: int, kind: String, data: Variant)
signal error_received(code: String, text: String)
## Another seat's public run state arrived (position, floor, HP, what they are doing).
signal party_received(seat: int, state: Dictionary)
## A seat sent its fight loadout for the pairing `match_id`.
signal loadout_received(seat: int, match_id: int, loadout: Dictionary)
## The server matched this client with a waiting player.
signal paired(match_id: int, opponent: int, i_am_host: bool)
## That pairing fell through; this client is waiting again.
signal unpaired(match_id: int)
signal closed(reason: String)

var transport: DDTransport
var player_name := "Player"
var state := STATE_OFFLINE
var code := ""
var seat := -1
var host_seat := -1
var max_seats := 0
## [{seat, name, ready, connected}] in seat order, as the server last said.
var seats: Array = []
## Seats that are people (the rest of `max_seats` are bots), once the match starts.
var humans: Array = []
var config: Dictionary = {}
var last_error := ""
## Waiting at a monster room for an opponent (see wait_for_opponent).
var waiting := false
## The pairing in force: {match, opponent, host} or {}.
var pairing: Dictionary = {}
var _wait_floor := 0
var _wait_x := 0

var _pending: Dictionary = {}   # the first thing to ask for once greeted

## Where the real server lives (Caddy on play.quadri.games, see server/README.md).
const DEFAULT_SERVER_URL := "wss://play.quadri.games/lobby"


## The lobby server's address: `--server=<url>` on the command line (a server on
## this machine: --server=ws://127.0.0.1:8910), else the default.
static func server_url() -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--server="):
			return String(a.substr(9))
	return DEFAULT_SERVER_URL


func _init(p_transport: DDTransport) -> void:
	transport = p_transport
	transport.opened.connect(_on_opened)
	transport.message.connect(_on_message)
	transport.closed.connect(_on_closed)


## This build's id: the server refuses a client whose build differs. Set
## `application/config/version` in project.godot to ship; "dev" otherwise.
static func build_id() -> String:
	var v := String(ProjectSettings.get_setting("application/config/version", ""))
	return v if v != "" else "dev"


func poll() -> void:
	transport.poll()


# ------------------------------------------------------------------ lobby

func create_lobby(max_players := 4) -> void:
	_ask({"t": "create", "max": max_players})


func join(lobby_code: String) -> void:
	_ask({"t": "join", "code": DDLobbyServer.normalize_code(lobby_code)})


func leave() -> void:
	if state == STATE_LOBBY or state == STATE_PLAYING:
		_send({"t": "leave"})


func set_ready(is_ready := true) -> void:
	_send({"t": "ready", "ready": is_ready})


## Host only.
func start_match(match_config: Dictionary) -> void:
	_send({"t": "start", "config": match_config})


func is_host() -> bool:
	return state in [STATE_LOBBY, STATE_PLAYING] and seat == host_seat


## Matchmaking (step C3): this player stands at a monster room on `floor_n`, column
## `x`, and wants another player's fight. The server answers `paired` when one is
## waiting too (nearest floor first); until then nothing happens, for as long as it takes.
func wait_for_opponent(floor_n: int, x: int) -> void:
	waiting = true
	_wait_floor = floor_n
	_wait_x = x
	_send({"t": "wait", "floor": floor_n, "x": x})


## Stop waiting (the player picked "fight a bot instead").
func cancel_wait() -> void:
	if waiting:
		waiting = false
		_send({"t": "unwait"})


## Say what you are doing on the run map, for the others' party panel.
func send_party(state: Dictionary) -> void:
	send_event("party", state)


## Your fight loadout, for the opponent of pairing `match_id`.
func send_loadout(to_seat: int, match_id: int, loadout: Dictionary) -> void:
	send_event("loadout", {"match": match_id, "loadout": loadout}, to_seat)


## Give a pairing back (this player will not take that fight): the other player is
## told and goes back to waiting.
func decline_pairing() -> void:
	if not pairing.is_empty():
		_send({"t": "decline", "match": int(pairing["match"])})
		pairing = {}


## The pairing is used up (the fight started): the server forgets it.
func pair_done() -> void:
	if not pairing.is_empty():
		_send({"t": "pair_done", "match": int(pairing["match"])})
		pairing = {}


## The seats that are people and have not dropped.
func connected_humans() -> Array:
	var out: Array = []
	for s in seats:
		if bool(s["connected"]):
			out.append(int(s["seat"]))
	return out


func close() -> void:
	transport.close()


# ------------------------------------------------------------------ match traffic

## A player input for `tick` (the tick it takes effect on), to everyone else.
func send_input(tick: int, cmd: Dictionary) -> void:
	_send({"t": "relay", "kind": "input", "to": -1, "data": {"tick": tick, "cmd": cmd}})


## This client's state hash after `tick`, to everyone else (and a referee).
func send_hash(tick: int, hash: String) -> void:
	_send({"t": "relay", "kind": "hash", "to": -1, "data": {"tick": tick, "hash": hash}})


## Anything else (a room pick on the map, "I am waiting", a chat line). `to` is a
## seat, or -1 for everyone else.
func send_event(kind: String, data: Variant = null, to := -1) -> void:
	_send({"t": "relay", "kind": "event", "to": to, "data": {"kind": kind, "data": data}})


# ------------------------------------------------------------------ plumbing

func _ask(msg: Dictionary) -> void:
	match state:
		STATE_OFFLINE:
			_pending = msg
			state = STATE_CONNECTING
			transport.open()
		STATE_CONNECTING:
			_pending = msg
		STATE_READY:
			_send(msg)
		_:
			error_received.emit("already", "already in a lobby")


func _send(msg: Dictionary) -> void:
	transport.send(msg)


func _on_opened() -> void:
	transport.send({"t": "hello", "v": DDLobbyServer.PROTOCOL, "build": build_id(), "name": player_name})


func _on_message(msg: Dictionary) -> void:
	match String(msg.get("t", "")):
		"welcome":
			state = STATE_READY
			connected.emit()
			if not _pending.is_empty():
				var p := _pending
				_pending = {}
				_send(p)
		"lobby":
			code = String(msg["code"])
			seat = int(msg["you"])
			host_seat = int(msg["host"])
			max_seats = int(msg["max"])
			seats = []
			for s in msg["seats"]:
				seats.append({"seat": int(s["seat"]), "name": String(s["name"]), "ready": bool(s["ready"]), "connected": bool(s["connected"])})
			state = STATE_PLAYING if String(msg["state"]) == "playing" else STATE_LOBBY
			lobby_changed.emit()
		"start":
			config = msg["config"]
			humans = []
			for h in msg["humans"]:
				humans.append(int(h))
			seat = int(msg["you"])
			max_seats = int(msg["max"])
			state = STATE_PLAYING
			match_started.emit(config, humans)
		"paired":
			var me_seat := seat
			var other := int(msg["b"]) if int(msg["a"]) == me_seat else int(msg["a"])
			if not waiting:
				# cancelled while the server was pairing us: hand the other player back
				_send({"t": "decline", "match": int(msg["match"])})
			else:
				waiting = false
				pairing = {"match": int(msg["match"]), "opponent": other, "host": int(msg["host"])}
				paired.emit(int(msg["match"]), other, int(msg["host"]) == me_seat)
		"unpaired":
			if not pairing.is_empty() and int(pairing["match"]) == int(msg["match"]):
				pairing = {}
				waiting = true
				unpaired.emit(int(msg["match"]))
		"relay":
			_on_relay(msg)
		"error":
			last_error = String(msg["code"])
			error_received.emit(String(msg["code"]), String(msg.get("text", "")))
		"closed":
			code = ""
			seat = -1
			seats = []
			state = STATE_READY
			closed.emit(String(msg.get("reason", "")))


func _on_relay(msg: Dictionary) -> void:
	var from := int(msg["from"])
	var data = msg["data"]
	match String(msg["kind"]):
		"input":
			input_received.emit(from, int(data["tick"]), data["cmd"])
		"hash":
			hash_received.emit(from, int(data["tick"]), String(data["hash"]))
		"event":
			var kind := String(data["kind"])
			if kind == "party" and data["data"] is Dictionary:
				party_received.emit(from, data["data"])
			elif kind == "loadout" and data["data"] is Dictionary:
				loadout_received.emit(from, int(data["data"]["match"]), data["data"]["loadout"])
			else:
				event_received.emit(from, kind, data["data"])


func _on_closed(reason: String) -> void:
	state = STATE_CLOSED
	closed.emit(reason)
