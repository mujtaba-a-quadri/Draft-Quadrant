class_name DDLobbyServer
extends RefCounted

## The lobby and relay: everything the server does, with no sockets in it.
##
## It owns lobbies (a short code, up to `max` seats, a host), tells every member
## the lobby's state when it changes, starts a match for them all, and then just
## forwards their messages ("relay") with the sender's seat stamped on. It runs no
## game logic: the clients simulate (lockstep), and later a referee joins as one
## more member. The same class runs in-process for tests and offline play
## (DDLoopbackNetwork) and behind WebSockets in the real server (B2), so the
## protocol cannot drift between them.
##
## Wire protocol (v1), every message a Dictionary with "t":
##   client -> server
##     hello   {v, build, name}            first message; version and build must match
##     create  {max}                       new lobby (2..MAX_SEATS seats), you are host
##     join    {code}
##     leave   {}
##     ready   {ready: bool}
##     start   {config: Dictionary}        host only; everyone gets it
##     relay   {kind, data, to}            to = -1 everyone else, or a seat; kind is
##                                         "input", "hash", "event" (any other is refused)
##     wait    {floor, x}                  I am at a monster room and want an opponent (C3)
##     unwait  {}                          never mind
##     decline {match}                     a pairing I was handed is no longer wanted
##     pair_done {match}                   the pairing was used: forget it
##   server -> client
##     welcome {id}
##     lobby   {code, you, host, max, state, seats: [{seat, name, ready, connected}]}
##     start   {config, humans: [seat...], max}
##     relay   {from, kind, data}          `from` is the sender's seat, set here
##     error   {code, text}
##     paired  {match, a, b, host}         you were matched with another waiting player
##                                         (nearest floor first, then who waited longest)
##     unpaired {match}                    that pairing fell through (they declined or left):
##                                         you are waiting again
##     closed  {reason}                    the lobby is gone / you were removed
## Error codes: version, build, no_hello, bad_message, no_lobby, full, already,
## not_in_lobby, not_host, started, too_big, busy.

const PROTOCOL := 2
const MAX_SEATS := 8
const MAX_LOBBIES := 500
const MAX_NAME := 24
const MAX_RELAY_BYTES := 16384
const RELAY_KINDS := ["input", "hash", "event"]
## No 0/O or 1/I/L: a code read out over voice chat or typed from a screenshot.
const CODE_ALPHABET := "ABCDEFGHJKMNPQRSTUVWXYZ23456789"
const CODE_LENGTH := 5

## How the server sends: (conn: int, msg: Dictionary). Set by whoever owns the sockets.
var send: Callable = Callable()
## This server's build; a client with another one is refused (lockstep needs the
## same code on every machine). "" accepts any.
var build := ""
var rng := RandomNumberGenerator.new()

var _conns := {}    # conn -> {name, hello, code, seat}
var _lobbies := {}  # code -> {code, host, max, state, seats: Array (a Dictionary or null per seat)}


func _init(p_build := "") -> void:
	build = p_build
	rng.randomize()


## A client connected.
func on_connect(conn: int) -> void:
	_conns[conn] = {"name": "", "hello": false, "code": "", "seat": -1}


## A client's connection dropped (or it left the process).
func on_disconnect(conn: int) -> void:
	if not _conns.has(conn):
		return
	_leave(conn, false)
	_conns.erase(conn)


func on_message(conn: int, msg: Dictionary) -> void:
	if not _conns.has(conn):
		return
	var t := String(msg.get("t", ""))
	var c: Dictionary = _conns[conn]
	if t == "hello":
		_hello(conn, msg)
		return
	if not bool(c["hello"]):
		_error(conn, "no_hello", "say hello first")
		return
	match t:
		"create":
			_create(conn, msg)
		"join":
			_join(conn, msg)
		"leave":
			_leave(conn, true)
		"ready":
			_set_ready(conn, msg)
		"start":
			_start(conn, msg)
		"relay":
			_relay(conn, msg)
		"wait":
			_wait(conn, msg)
		"unwait":
			_unwait(conn)
		"decline":
			_decline(conn, msg)
		"pair_done":
			_pair_done(conn, msg)
		_:
			_error(conn, "bad_message", "unknown message %s" % t)


# ------------------------------------------------------------------ handlers

func _hello(conn: int, msg: Dictionary) -> void:
	var c: Dictionary = _conns[conn]
	if int(msg.get("v", 0)) != PROTOCOL:
		_error(conn, "version", "protocol %d, this server speaks %d" % [int(msg.get("v", 0)), PROTOCOL])
		return
	if build != "" and String(msg.get("build", "")) != build:
		_error(conn, "build", "this server runs build %s, you have %s" % [build, String(msg.get("build", ""))])
		return
	c["hello"] = true
	c["name"] = String(msg.get("name", "Player")).strip_edges().substr(0, MAX_NAME)
	if c["name"] == "":
		c["name"] = "Player"
	_send(conn, {"t": "welcome", "id": conn})


func _create(conn: int, msg: Dictionary) -> void:
	var c: Dictionary = _conns[conn]
	if String(c["code"]) != "":
		_error(conn, "already", "already in a lobby")
		return
	if _lobbies.size() >= MAX_LOBBIES:
		_error(conn, "busy", "the server is full, try again later")
		return
	var code := _new_code()
	var max_seats := clampi(int(msg.get("max", 4)), 2, MAX_SEATS)
	var seats: Array = []
	seats.resize(max_seats)
	_lobbies[code] = {"code": code, "host": 0, "max": max_seats, "state": "lobby", "seats": seats,
		"waiting": [], "pairs": {}, "next_match": 1}
	_seat_in(conn, _lobbies[code])


func _join(conn: int, msg: Dictionary) -> void:
	var c: Dictionary = _conns[conn]
	if String(c["code"]) != "":
		_error(conn, "already", "already in a lobby")
		return
	var code := normalize_code(String(msg.get("code", "")))
	if not _lobbies.has(code):
		_error(conn, "no_lobby", "no lobby %s" % code)
		return
	var lobby: Dictionary = _lobbies[code]
	if String(lobby["state"]) != "lobby":
		_error(conn, "started", "that match has already started")
		return
	if _free_seat(lobby) < 0:
		_error(conn, "full", "that lobby is full")
		return
	_seat_in(conn, lobby)


func _set_ready(conn: int, msg: Dictionary) -> void:
	var lobby := _lobby_of(conn)
	if lobby.is_empty():
		_error(conn, "not_in_lobby", "not in a lobby")
		return
	if String(lobby["state"]) != "lobby":
		return
	var seat: int = int(_conns[conn]["seat"])
	lobby["seats"][seat]["ready"] = bool(msg.get("ready", true))
	_broadcast_lobby(lobby)


func _start(conn: int, msg: Dictionary) -> void:
	var lobby := _lobby_of(conn)
	if lobby.is_empty():
		_error(conn, "not_in_lobby", "not in a lobby")
		return
	if int(_conns[conn]["seat"]) != int(lobby["host"]):
		_error(conn, "not_host", "only the host starts the match")
		return
	if String(lobby["state"]) != "lobby":
		_error(conn, "started", "already started")
		return
	if not (msg.get("config") is Dictionary):
		_error(conn, "bad_message", "start needs a config")
		return
	lobby["state"] = "playing"
	var humans: Array = []
	for s in lobby["seats"]:
		if s != null:
			humans.append(int(s["seat"]))
	for s in lobby["seats"]:
		if s != null and int(s["conn"]) >= 0:
			_send(int(s["conn"]), {"t": "start", "config": msg["config"], "humans": humans, "max": int(lobby["max"]), "you": int(s["seat"])})
	_broadcast_lobby(lobby)


func _relay(conn: int, msg: Dictionary) -> void:
	var lobby := _lobby_of(conn)
	if lobby.is_empty():
		_error(conn, "not_in_lobby", "not in a lobby")
		return
	var kind := String(msg.get("kind", ""))
	if not kind in RELAY_KINDS:
		_error(conn, "bad_message", "cannot relay %s" % kind)
		return
	if JSON.stringify(msg.get("data")).length() > MAX_RELAY_BYTES:
		_error(conn, "too_big", "message too big")
		return
	var from: int = int(_conns[conn]["seat"])
	var to := int(msg.get("to", -1))
	var out := {"t": "relay", "from": from, "kind": kind, "data": msg.get("data")}
	for s in lobby["seats"]:
		if s == null or int(s["seat"]) == from or int(s["conn"]) < 0:
			continue
		if to < 0 or to == int(s["seat"]):
			_send(int(s["conn"]), out)


## Matchmaking. A waiting player is {seat, floor, x}; the list is in arrival order.
func _wait(conn: int, msg: Dictionary) -> void:
	var lobby := _lobby_of(conn)
	if lobby.is_empty() or String(lobby["state"]) != "playing":
		_error(conn, "not_in_lobby", "no match is running")
		return
	var seat: int = int(_conns[conn]["seat"])
	if _waiting_index(lobby, seat) >= 0 or _pair_of(lobby, seat) >= 0:
		return
	_enqueue(lobby, {"seat": seat, "floor": int(msg.get("floor", 0)), "x": int(msg.get("x", 0))})


## Pair `me` with the waiting player on the nearest floor (the longest waiter on a tie),
## or put them in the queue.
func _enqueue(lobby: Dictionary, me: Dictionary) -> void:
	var best := -1
	for i in (lobby["waiting"] as Array).size():
		var w: Dictionary = lobby["waiting"][i]
		if best < 0 or absi(int(w["floor"]) - int(me["floor"])) < absi(int(lobby["waiting"][best]["floor"]) - int(me["floor"])):
			best = i
	if best < 0:
		(lobby["waiting"] as Array).append(me)
		return
	var other: Dictionary = lobby["waiting"][best]
	(lobby["waiting"] as Array).remove_at(best)
	var match_id: int = int(lobby["next_match"])
	lobby["next_match"] = match_id + 1
	var a := mini(int(me["seat"]), int(other["seat"]))
	var b := maxi(int(me["seat"]), int(other["seat"]))
	lobby["pairs"][match_id] = {"seats": [a, b], "entries": {int(me["seat"]): me, int(other["seat"]): other}}
	for s in [a, b]:
		var seat_info = lobby["seats"][s]
		if seat_info != null and int(seat_info["conn"]) >= 0:
			_send(int(seat_info["conn"]), {"t": "paired", "match": match_id, "a": a, "b": b, "host": a})


func _unwait(conn: int) -> void:
	var lobby := _lobby_of(conn)
	if lobby.is_empty():
		return
	var i := _waiting_index(lobby, int(_conns[conn]["seat"]))
	if i >= 0:
		(lobby["waiting"] as Array).remove_at(i)


func _decline(conn: int, msg: Dictionary) -> void:
	var lobby := _lobby_of(conn)
	if lobby.is_empty():
		return
	_break_pair(lobby, int(msg.get("match", -1)), int(_conns[conn]["seat"]))


func _pair_done(conn: int, msg: Dictionary) -> void:
	var lobby := _lobby_of(conn)
	if not lobby.is_empty():
		(lobby["pairs"] as Dictionary).erase(int(msg.get("match", -1)))


func _waiting_index(lobby: Dictionary, seat: int) -> int:
	for i in (lobby["waiting"] as Array).size():
		if int(lobby["waiting"][i]["seat"]) == seat:
			return i
	return -1


## The match `seat` is paired in, or -1.
func _pair_of(lobby: Dictionary, seat: int) -> int:
	for m in lobby["pairs"]:
		if seat in (lobby["pairs"][m]["seats"] as Array):
			return int(m)
	return -1


## A pairing ends without a fight: `quitter` declined or left. The other player is
## told and goes back to waiting (to be paired again at once if someone else is).
func _break_pair(lobby: Dictionary, match_id: int, quitter: int) -> void:
	if not (lobby["pairs"] as Dictionary).has(match_id):
		return
	var pair: Dictionary = lobby["pairs"][match_id]
	(lobby["pairs"] as Dictionary).erase(match_id)
	for s in pair["seats"]:
		if int(s) == quitter:
			continue
		var info = lobby["seats"][int(s)]
		if info != null and int(info["conn"]) >= 0:
			_send(int(info["conn"]), {"t": "unpaired", "match": match_id})
			# they are still looking for an opponent: back in the queue, on their floor
			_enqueue(lobby, (pair["entries"] as Dictionary)[int(s)])


## `explicit`: the client asked to leave; otherwise its connection dropped.
func _leave(conn: int, explicit: bool) -> void:
	var c: Dictionary = _conns[conn]
	var code := String(c["code"])
	if code == "" or not _lobbies.has(code):
		if explicit:
			_error(conn, "not_in_lobby", "not in a lobby")
		return
	var lobby: Dictionary = _lobbies[code]
	var seat: int = int(c["seat"])
	c["code"] = ""
	c["seat"] = -1
	var wi := _waiting_index(lobby, seat)
	if wi >= 0:
		(lobby["waiting"] as Array).remove_at(wi)
	var pm := _pair_of(lobby, seat)
	if pm >= 0:
		_break_pair(lobby, pm, seat)
	if String(lobby["state"]) == "lobby" or explicit:
		lobby["seats"][seat] = null
	else:
		# a match is running: keep the seat (a referee or a reconnect, step E4, can use it)
		lobby["seats"][seat]["conn"] = -1
		lobby["seats"][seat]["connected"] = false
	if explicit:
		_send(conn, {"t": "closed", "reason": "left"})
	var anyone := false
	for s in lobby["seats"]:
		if s != null and int(s["conn"]) >= 0:
			anyone = true
	if not anyone:
		_lobbies.erase(code)
		return
	if lobby["seats"][int(lobby["host"])] == null or int(lobby["seats"][int(lobby["host"])]["conn"]) < 0:
		for s in lobby["seats"]:
			if s != null and int(s["conn"]) >= 0:
				lobby["host"] = int(s["seat"])
				break
	_broadcast_lobby(lobby)


# ------------------------------------------------------------------ helpers

func _seat_in(conn: int, lobby: Dictionary) -> void:
	var seat := _free_seat(lobby)
	var c: Dictionary = _conns[conn]
	lobby["seats"][seat] = {"seat": seat, "conn": conn, "name": String(c["name"]), "ready": false, "connected": true}
	c["code"] = String(lobby["code"])
	c["seat"] = seat
	_broadcast_lobby(lobby)


func _free_seat(lobby: Dictionary) -> int:
	for i in (lobby["seats"] as Array).size():
		if lobby["seats"][i] == null:
			return i
	return -1


func _lobby_of(conn: int) -> Dictionary:
	var code := String(_conns[conn]["code"])
	return _lobbies.get(code, {})


func _broadcast_lobby(lobby: Dictionary) -> void:
	var seats: Array = []
	for s in lobby["seats"]:
		if s != null:
			seats.append({"seat": int(s["seat"]), "name": String(s["name"]), "ready": bool(s["ready"]), "connected": bool(s["connected"])})
	for s in lobby["seats"]:
		if s != null and int(s["conn"]) >= 0:
			_send(int(s["conn"]), {"t": "lobby", "code": String(lobby["code"]), "you": int(s["seat"]), "host": int(lobby["host"]),
				"max": int(lobby["max"]), "state": String(lobby["state"]), "seats": seats})


func _new_code() -> String:
	while true:
		var code := ""
		for _i in CODE_LENGTH:
			code += CODE_ALPHABET[rng.randi() % CODE_ALPHABET.length()]
		if not _lobbies.has(code):
			return code
	return ""


## What a player typed, as a code: upper case, no spaces or dashes.
static func normalize_code(raw: String) -> String:
	return raw.strip_edges().to_upper().replace(" ", "").replace("-", "")


func lobby_count() -> int:
	return _lobbies.size()


func _error(conn: int, code: String, text: String) -> void:
	_send(conn, {"t": "error", "code": code, "text": text})


func _send(conn: int, msg: Dictionary) -> void:
	if send.is_valid():
		send.call(conn, msg)
