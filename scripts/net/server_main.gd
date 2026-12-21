extends SceneTree

## The lobby server as a process:
##   godot --headless --path <server project> --script res://server_main.gd -- --port=8910
## Options: --port=<n> (8910), --bind=<address> (127.0.0.1: Caddy in front; "*" for
## every interface), --build=<id> (only clients of this build are let in; empty
## lets any in), --seed=<n> (lobby codes from a fixed seed, for a test).
## A line of counters goes to the log every minute (journalctl -u draft-lobby).

var wss: DDWebSocketServer
var _last_log := 0.0


func _initialize() -> void:
	var port := 8910
	var bind_address := "127.0.0.1"
	var build := ""
	var seed_value := -1
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--port="):
			port = int(a.substr(7))
		elif a.begins_with("--bind="):
			bind_address = String(a.substr(7))
		elif a.begins_with("--build="):
			build = String(a.substr(8))
		elif a.begins_with("--seed="):
			seed_value = int(a.substr(7))
	var lobby := DDLobbyServer.new(build)
	if seed_value >= 0:
		lobby.rng.seed = seed_value
	wss = DDWebSocketServer.new(lobby)
	var err := wss.listen(port, bind_address)
	if err != OK:
		printerr("LOBBY cannot listen on %s:%d (error %d)" % [bind_address, port, err])
		quit(1)
		return
	# a relay does not need more than a frame in 1/60 s; this stops a busy loop
	Engine.max_fps = 60
	print("LOBBY listening on %s:%d protocol=%d build=%s" % [bind_address, wss.port(), DDLobbyServer.PROTOCOL, build if build != "" else "(any)"])


func _process(delta: float) -> bool:
	wss.poll()
	_last_log += delta
	if _last_log >= 60.0:
		_last_log = 0.0
		print("LOBBY lobbies=%d connections=%d accepted=%d closed=%d messages=%d refused=%d" % [
			wss.lobby.lobby_count(), wss.connection_count(), wss.stats["accepted"], wss.stats["closed"],
			wss.stats["messages"], wss.stats["refused"]])
	return false
