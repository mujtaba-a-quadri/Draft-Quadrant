extends SceneTree

## A screenshot of the title screen in a real window:
##   godot --path . --script res://tools/shot_title.gd -- <out dir>

var frame := 0
var out_dir := "."


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		out_dir = a
	get_root().add_child(load("res://scenes/title.tscn").instantiate())


func _process(_delta: float) -> bool:
	frame += 1
	if frame == 8:
		get_root().get_viewport().get_texture().get_image().save_png(out_dir.path_join("title.png"))
		print("saved title.png")
		return true
	return false
