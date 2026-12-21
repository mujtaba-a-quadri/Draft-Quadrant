extends SceneTree

## Screenshots of the shared run map in a real window, against the in-process network
## with two fake friends:  godot --path . --script res://tools/shot_map.gd -- <out dir>

var world := DDLoopbackNetwork.new("")
var friends: Array = []
var frame := 0
var out_dir := "."
var net: Node
var run: Node
var scene: Node


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		out_dir = a
	net = get_root().get_node("Net")
	run = get_root().get_node("Run")
	world.server.rng.seed = 4
	net.transport_factory = func(): return world.transport()
	net.scene_changer = func(_p): pass
	net.host(4)


func _process(_delta: float) -> bool:
	frame += 1
	world.pump()
	for f in friends:
		f.poll()
	match frame:
		30:
			for n in ["Mira", "Joss"]:
				var f := world.client(n)
				friends.append(f)
				f.join(net.client.code)
		70:
			net.start_run()
		110:
			run.picking = false
			run.picked_commander = true
			run.blessing = "none"
			scene = load("res://scenes/run_map.tscn").instantiate()
			get_root().add_child(scene)
			# the friends: one on floor 3, one fighting on floor 5
			friends[0].send_party({"pos": [2, 2], "floor": 2, "hp": 210.0, "state": "map"})
			friends[1].send_party({"pos": [4, 4], "floor": 4, "hp": 90.0, "state": "fight"})
		150:
			_shot("map_party.png")
			# this player steps onto a floor-1 monster room: another player is there to fight
			for x in run.next_rooms():
				if run.room_type_at(0, int(x)) == "monster":
					scene._press("room:%d" % int(x))
					break
		190:
			_shot("map_waiting.png")
			return true
	return false


func _shot(file_name: String) -> void:
	get_root().get_viewport().get_texture().get_image().save_png(out_dir.path_join(file_name))
	print("saved ", file_name, " mode=", scene.mode)
