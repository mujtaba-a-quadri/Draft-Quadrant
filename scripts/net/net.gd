extends Node

## The autoload `Net`: the one network client the game keeps while it moves between
## screens (title, lobby, map, fights). The lobby screen and, later, the map and the
## arena read it and listen to its signals. It owns a DDNet, polls it every frame,
## says in plain words what went wrong, and turns "the host started a run" into the
## shared Run for this player.
##
## Tests and offline play give it a different pipe with `transport_factory` (the
## loopback), and a different `scene_changer` so a test does not swap its own scene.

const MAP_SCENE := "res://scenes/run_map.tscn"
const TITLE_SCENE := "res://scenes/title.tscn"
const Settings := preload("res://scripts/settings.gd")

## Something about the connection or the lobby changed: a screen should redraw.
signal changed
## The host started a run; Run is set up for this seat and the map scene is next.
signal run_started
## Paired with another player and both loadouts are here: the map scene starts the fight.
## `opponent` is a Run.loadout() of the other player.
signal pvp_ready(opponent: Dictionary)

var client: DDNet = null
## One line for the screen: what is happening, or what went wrong.
var status := ""
## Replaceable for tests: () -> DDTransport.
var transport_factory: Callable = Callable()
## Replaceable for tests: (scene_path) -> void.
var scene_changer: Callable = Callable()
## How many seats the lobby this client hosts has (2..8). Seats nobody takes are bots.
var lobby_seats := 4
## A host / join was sent and nothing has come back yet (the buttons wait).
var waiting := false
## The pairing the server made, until the fight starts: {match, opponent, host}, and
## the opponent's loadout once it arrives.
var pending_pair: Dictionary = {}
var their_loadout: Dictionary = {}
var _sent_state := ""
var _sync_clock := 0.0
const SYNC_EVERY := 0.25
const HEARTBEAT := 5.0
var _since_sent := 0.0


func _ready() -> void:
	Settings.ensure()
	set_process(false)


func _process(delta: float) -> void:
	if client == null:
		return
	client.poll()
	if Run.shared and client.state == DDNet.STATE_PLAYING:
		_sync_clock += delta
		_since_sent += delta
		if _sync_clock >= SYNC_EVERY:
			_sync_clock = 0.0
			_send_party(false)


## The name shown to the others (kept in the options file).
func player_name() -> String:
	Settings.ensure()
	return Settings.player_name


func set_player_name(n: String) -> void:
	Settings.player_name = n.strip_edges().substr(0, DDLobbyServer.MAX_NAME)
	Settings.save()


## Open a lobby of `max_players` seats and sit in the first one.
func host(max_players := 4) -> void:
	lobby_seats = max_players
	_connect()
	client.create_lobby(max_players)
	waiting = true
	_say("Connecting...")


func join(code: String) -> void:
	var c := DDLobbyServer.normalize_code(code)
	if c.length() != DDLobbyServer.CODE_LENGTH:
		_say("A lobby code is %d letters and numbers." % DDLobbyServer.CODE_LENGTH)
		return
	_connect()
	client.join(c)
	waiting = true
	_say("Joining %s..." % c)


func leave() -> void:
	pending_pair = {}
	their_loadout = {}
	if client != null:
		client.leave()
		client.close()
		client = null
	set_process(false)
	waiting = false
	_say("")


## Tell the others where this player is and what they are doing (the map's party
## panel). Sent when it changes, and now and then regardless, so a message that
## arrived before the other side was ready is not lost for good.
func _send_party(force: bool) -> void:
	if client == null or client.state != DDNet.STATE_PLAYING:
		return
	var st := Run.public_state()
	var wire := {"pos": [(st["pos"] as Vector2i).x, (st["pos"] as Vector2i).y], "floor": int(st["floor"]),
		"hp": float(st["hp"]), "state": String(st["state"])}
	var text := JSON.stringify(wire)
	if force or text != _sent_state or _since_sent >= HEARTBEAT:
		_sent_state = text
		_since_sent = 0.0
		client.send_party(wire)


func _on_party(from: int, st: Dictionary) -> void:
	if not Run.shared:
		return
	var p: Array = st.get("pos", [-1, -1])
	Run.set_party_state(from, {"pos": Vector2i(int(p[0]), int(p[1])), "floor": int(st.get("floor", 0)),
		"hp": float(st.get("hp", Run.COMMANDER_MAX)), "state": String(st.get("state", "map"))})
	changed.emit()


## True when there is another player this one could be matched with: somebody else
## in the run who is connected and neither out nor finished.
func can_pair() -> bool:
	if client == null or not Run.shared:
		return false
	var live := {}
	for s in client.seats:
		if bool(s["connected"]):
			live[int(s["seat"])] = true
	for p in Run.party:
		if int(p["seat"]) != Run.seat and live.has(int(p["seat"])) and not String(p["state"]) in ["out", "won"]:
			return true
	return false


## This player picked a monster room: wait for another player's fight.
func begin_monster_wait(floor_n: int, x: int) -> void:
	if client == null:
		return
	Run.waiting = true
	client.wait_for_opponent(floor_n, x)
	_send_party(true)
	_say("")


## "Fight a bot instead": stop waiting (and hand back a pairing if there is one).
func fight_bot_instead() -> void:
	Run.waiting = false
	pending_pair = {}
	their_loadout = {}
	if client != null:
		client.cancel_wait()
		client.decline_pairing()
	_send_party(true)
	_say("")


func _on_paired(match_id: int, opponent: int, _i_am_host: bool) -> void:
	pending_pair = {"match": match_id, "opponent": opponent}
	their_loadout = {}
	client.send_loadout(opponent, match_id, Run.loadout(_name_of(client.seat)))
	_say("Opponent found: %s. Getting ready..." % _name_of(opponent))
	_check_pair_ready()


func _on_unpaired(_match_id: int) -> void:
	pending_pair = {}
	their_loadout = {}
	_say("Your opponent left. Waiting for another player...")


func _on_loadout(from: int, match_id: int, loadout: Dictionary) -> void:
	if pending_pair.is_empty() or int(pending_pair["match"]) != match_id or from != int(pending_pair["opponent"]):
		return
	their_loadout = loadout
	_check_pair_ready()


func _check_pair_ready() -> void:
	if pending_pair.is_empty() or their_loadout.is_empty():
		return
	var opp := their_loadout.duplicate(true)
	opp["name"] = String(opp.get("name", _name_of(int(pending_pair["opponent"]))))
	client.pair_done()
	pending_pair = {}
	their_loadout = {}
	Run.waiting = false
	_send_party(true)
	pvp_ready.emit(opp)


func in_lobby() -> bool:
	return client != null and client.state in [DDNet.STATE_LOBBY, DDNet.STATE_PLAYING]


func is_host() -> bool:
	return client != null and client.is_host()


## Host: start a run for everybody in the lobby. The seed is picked here and sent, so
## every player generates the same map (Run.start_shared).
func start_run() -> void:
	if not is_host():
		return
	var run_seed := int(randi() & 0x3fffffff)
	client.start_match({"kind": "run", "seed": run_seed, "seats": client.max_seats})


## The names of the people in the lobby, in seat order.
func seat_names() -> Array:
	var out: Array = []
	if client != null:
		for s in client.seats:
			out.append(String(s["name"]))
	return out


# ------------------------------------------------------------------ plumbing

func _connect() -> void:
	if client != null:
		client.close()
	var tr: DDTransport = transport_factory.call() if transport_factory.is_valid() else DDWebSocketTransport.new(DDNet.server_url())
	client = DDNet.new(tr)
	client.player_name = player_name()
	client.lobby_changed.connect(_on_lobby_changed)
	client.match_started.connect(_on_match_started)
	client.error_received.connect(_on_error)
	client.closed.connect(_on_closed)
	client.party_received.connect(_on_party)
	client.paired.connect(_on_paired)
	client.unpaired.connect(_on_unpaired)
	client.loadout_received.connect(_on_loadout)
	set_process(true)


func _on_lobby_changed() -> void:
	waiting = false
	_say("")


func _on_error(code: String, text: String) -> void:
	waiting = false
	match code:
		"no_lobby":
			_say("There is no lobby with that code.")
		"full":
			_say("That lobby is full.")
		"started":
			_say("That lobby has already started its run.")
		"build", "version":
			_say("Your game and the server are different versions. Update the game and try again.")
		"busy":
			_say("The server is busy. Try again in a moment.")
		_:
			_say(text if text != "" else code)


func _on_closed(reason: String) -> void:
	waiting = false
	if client != null and client.state == DDNet.STATE_CLOSED:
		_say("Can't reach the lobby server. Check your connection. (%s)" % reason)
	else:
		_say("")


func _on_match_started(config: Dictionary, humans: Array) -> void:
	if String(config.get("kind", "")) != "run":
		return
	var names: Array = []
	for h in humans:
		names.append(_name_of(int(h)))
	Run.menu_choice = "run"
	Run.start_shared(int(config["seed"]), client.seat, humans, names)
	pending_pair = {}
	their_loadout = {}
	_sent_state = ""
	_send_party(true)
	run_started.emit()
	if scene_changer.is_valid():
		scene_changer.call(MAP_SCENE)
	else:
		get_tree().change_scene_to_file(MAP_SCENE)


func _name_of(seat: int) -> String:
	for s in client.seats:
		if int(s["seat"]) == seat:
			return String(s["name"])
	return "Player %d" % (seat + 1)


func _say(text: String) -> void:
	status = text
	changed.emit()
