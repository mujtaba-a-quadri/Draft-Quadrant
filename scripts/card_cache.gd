extends Node

## One card face kept as an image. A face is hundreds of shapes (DDCardFace), too
## much to send to the GPU every frame for a card that does not change, so it is
## drawn once into a small texture, at the screen's own resolution, and that is
## drawn instead. A child of whatever shows the card. Cosmetic only. No
## class_name: preload it.

var _vp: SubViewport = null
var _pen: _Pen = null
var _key := ""
var _made := 0
var _waiting := false


## The image of this face, or null while there is none yet: draw the face itself
## that frame. `owner_item` is redrawn when the image is ready.
func texture(owner_item: CanvasItem, kind: String, size: Vector2, cost_col: Color, hide_art: bool) -> Texture2D:
	if DisplayServer.get_name() == "headless" or size.x < 26.0:
		return null
	# screen pixels per canvas unit (the window stretches the canvas)
	var k: float = owner_item.get_viewport().get_screen_transform().get_scale().x
	var plus: Color = DDCardFace.plus
	var key := "%s|%.1f|%.1f|%.3f|%s|%s|%s" % [kind, size.x, size.y, k, cost_col.to_html(), hide_art, plus.to_html()]
	if key != _key:
		_key = key
		_render(kind, size, k, cost_col, hide_art, plus)
		_waiting = true
		_watch(owner_item)
	# a viewport draws on the frame after it is asked to
	return null if _waiting else _vp.get_texture()


func _render(kind: String, size: Vector2, k: float, cost_col: Color, hide_art: bool, plus: Color) -> void:
	if _vp == null:
		_vp = SubViewport.new()
		_vp.transparent_bg = true
		_vp.disable_3d = true
		_pen = _Pen.new()
		_vp.add_child(_pen)
		add_child(_vp)
	_vp.size = Vector2i((size * k).ceil())
	_vp.size_2d_override = Vector2i(size.ceil())
	_vp.size_2d_override_stretch = true
	# text is rasterised for the screen's pixels, not the canvas's units
	_vp.oversampling_override = k
	_pen.kind = kind
	_pen.size = size
	_pen.cost_col = cost_col
	_pen.hide_art = hide_art
	_pen.plus = plus
	_pen.queue_redraw()
	_vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	_made = Engine.get_frames_drawn()


func _watch(owner_item: CanvasItem) -> void:
	while is_inside_tree() and Engine.get_frames_drawn() <= _made + 1:
		await get_tree().process_frame
	_waiting = false
	if is_instance_valid(owner_item):
		owner_item.queue_redraw()


class _Pen extends Node2D:
	var kind := ""
	var size := Vector2.ZERO
	var cost_col := Color(0, 0, 0, 0)
	var hide_art := false
	var plus := Color(0, 0, 0, 0)

	func _draw() -> void:
		var was: Color = DDCardFace.plus
		DDCardFace.plus = plus
		DDCardFace.draw(self, kind, Rect2(Vector2.ZERO, size), 1.0, cost_col, hide_art)
		DDCardFace.plus = was
