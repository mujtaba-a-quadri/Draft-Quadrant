extends SceneTree

## Screenshots of the lobby screen in a real window, against the in-process network
## with two fake friends:  godot --path . --script res://tools/shot_lobby.gd -- <out dir>
## (a window opens for a couple of seconds)

var net: Node
var world := DDLoopbackNetwork.new("")
var friends: Array = []
var frame := 0
var out_dir := "."
var scene: Node


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		out_dir = a
	net = get_root().get_node("Net")
	world.server.rng.seed = 11
	net.transport_factory = func(): return world.transport()
	net.scene_changer = func(_p): pass
	scene = load("res://scenes/lobby.tscn").instantiate()
	get_root().add_child(scene)


func _process(_delta: float) -> bool:
	frame += 1
	world.pump()
	match frame:
		6:
			_shot("lobby_connect.png")
			net.host(4)
		40:
			for n in ["Mira", "Joss"]:
				var f := world.client(n)
				friends.append(f)
				f.join(net.client.code)
		80:
			friends[0].set_ready(true)
		120:
			_shot("lobby_waiting.png")
		121:
			net.client.leave()
			net.leave()
			net.join("zzzzz")
		160:
			_shot("lobby_error.png")
			return true
	for f in friends:
		f.poll()
	return false


func _shot(file_name: String) -> void:
	var img := get_root().get_viewport().get_texture().get_image()
	img.save_png(out_dir.path_join(file_name))
	print("saved ", file_name)
