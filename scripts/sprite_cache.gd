extends Node

## Pre-drawn poses for unit and tower art. Vector art costs 150 - 260 us of
## script a unit a frame and one draw call a shape, so a crowd spent most of the
## frame there. Instead each pose is drawn once into a cell of one shared atlas,
## at the screen's own resolution, and the unit draws that piece of the atlas
## (which also lets units batch together).
##
## A pose is an art call with its arguments rounded off: the clock to one of
## FRAMES steps of a loop, every other number to STEP. A loop is one walk cycle
## while moving (MOVE_W, rad/s) and one slow sway otherwise (IDLE_W); a motion
## that does not fit the loop jumps a little when it comes round. Lives as a
## child of the arena (`arena.sprite_cache()`), so it goes when the match does.
## Cosmetic only: nothing here touches combat. No class_name: preload it.

const FRAMES := 16
const STEP := 0.125
const IDLE_W := 3.0
const MOVE_W := {"wu": 9.0, "frog": 3.0, "phalanx": 9.0, "wolves": 14.0, "meerkats": 16.0,
	"rat": 14.0, "mouse": 14.0, "goatrider": 9.0, "ballista": 9.0, "militia": 8.0, "brawler": 8.0,
	"moose": 5.0, "elf": 3.0, "archibald": 3.0, "mantis": 12.0, "mantisf": 12.0, "ant": 18.0,
	"enkidu": 9.0, "neko": 8.0, "drake": 7.0, "dragon": 5.0, "valkyrie": 9.0, "ammit": 5.0,
	"beetle": 11.0, "culverin": 9.0, "mantisshrimp": 9.0, "dolphin": 8.0, "bugssassin": 10.0,
	"scuba": 7.0, "groupers": 11.0, "nessie": 5.0, "shrimp": 9.0, "gilgamesh": 8.0,
	"raptorbones": 6.5, "ratbones": 7.0, "zombie": 3.0, "lizard": 11.0, "troll": 2.2,
	"femme": 3.4, "laniakea": 4.0, "lich": 3.0, "penny": 9.0, "honeycreeper": 16.0}
## art with more poses than it is worth keeping: always drawn live
const LIVE_KINDS := ["hallucigenia", "rolypoly", "chicken"]
## the drawing area around the unit, in multiples of its radius in pixels
const SPAN := 5.0
## cell pixels per screen pixel
const SUPER := 1.0
const ATLAS := 2048
const MAX_CELL := 384
## new poses drawn in one frame at most; the rest are drawn live until later
const PER_FRAME := 6
## a live picture (a commander) is redrawn every this many frames
const LIVE_EVERY := 4

## key -> [cell in the atlas, frame it was drawn on (-1: not yet), half size]
var entries := {}
var _atlas: SubViewport = null
var _queued: Array = []
var _drawn: Array = []
var _cursor := Vector2i.ZERO
var _shelf := 0
## instance id -> {"vp", "pen", "frame", "ready"}
var _live := {}


func _init() -> void:
	# the board still draws while the match is paused
	process_mode = Node.PROCESS_MODE_ALWAYS


## Draws `fn(ci, args...)` from the atlas. False while that pose is not there
## yet (or cannot be): the caller draws it live. `t_at` is the clock's place in
## `args`, -1 for art that has none.
func draw(ci: CanvasItem, kind: String, fn: Callable, args: Array, t_at: int, px: float, moving: bool) -> bool:
	if DisplayServer.get_name() == "headless" or LIVE_KINDS.has(kind):
		return false
	var posed: Array = []
	for a in args:
		posed.append(_round_off(a))
	if t_at >= 0:
		var w: float = float(MOVE_W.get(kind, IDLE_W)) if moving else IDLE_W
		var loop: float = TAU / w
		var frame := int(floor(fposmod(float(args[t_at]), loop) / loop * float(FRAMES))) % FRAMES
		posed[t_at] = (float(frame) + 0.5) / float(FRAMES) * loop
	var k := _screen_scale(ci) * SUPER
	var key := "%s|%s|%.3f|%.1f|%s" % [kind, fn.get_method(), k, px, str(posed)]
	var e: Array = entries.get(key, [])
	if e.is_empty():
		if _queued.size() >= PER_FRAME:
			return false
		var half: float = px * SPAN * 0.5
		var cell := int(ceil(half * 2.0 * k))
		if cell > MAX_CELL or cell < 4:
			return false
		var at := _room(cell)
		e = [Rect2(at.x, at.y, cell, cell), -1, half]
		entries[key] = e
		_queued.append([e, fn, posed])
		return false
	if int(e[1]) < 0 or Engine.get_frames_drawn() <= int(e[1]) + 1:
		return false
	var hs: float = float(e[2])
	ci.draw_texture_rect_region(_atlas.get_texture(), Rect2(-hs, -hs, hs * 2.0, hs * 2.0), e[0])
	return true


## The same for art that never repeats (a commander): its own picture, redrawn
## every LIVE_EVERY frames. `half` is how far the art reaches from its middle.
func draw_live(ci: CanvasItem, half: float, fn: Callable, args: Array) -> bool:
	if DisplayServer.get_name() == "headless":
		return false
	var k := _screen_scale(ci)
	var size := int(ceil(half * 2.0 * k))
	if size < 4 or size > 1024:
		return false
	var id := ci.get_instance_id()
	var now := Engine.get_frames_drawn()
	var s: Dictionary = _live.get(id, {})
	if s.is_empty():
		var vp := _viewport(size)
		var pen := _Pen.new()
		vp.add_child(pen)
		add_child(vp)
		s = {"vp": vp, "pen": pen, "frame": -1000, "first": now}
		_live[id] = s
	var view: SubViewport = s["vp"]
	if now - int(s["frame"]) >= LIVE_EVERY:
		var p: _Pen = s["pen"]
		if view.size.x != size:
			view.size = Vector2i(size, size)
			s["first"] = now
		p.fn = fn
		p.args = args.duplicate(true)
		p.position = Vector2(size, size) * 0.5
		p.scale = Vector2.ONE * (float(size) / (half * 2.0))
		p.queue_redraw()
		view.render_target_update_mode = SubViewport.UPDATE_ONCE
		s["frame"] = now
	# nothing in it until the frame after the first drawing
	if now <= int(s["first"]) + 1:
		return false
	ci.draw_texture_rect(view.get_texture(), Rect2(-half, -half, half * 2.0, half * 2.0), false)
	return true


func _process(_delta: float) -> void:
	var now := Engine.get_frames_drawn()
	# last batch has been rendered: take its pens out, or the next rendering
	# would lay them over themselves
	if not _drawn.is_empty() and now > int(_drawn[0][1]):
		for d in _drawn:
			d[0].queue_free()
		_drawn.clear()
	if _queued.is_empty() or not _drawn.is_empty():
		return
	for q in _queued:
		var e: Array = q[0]
		var cell: Rect2 = e[0]
		# clipped to the cell, so long art cannot spill into its neighbours
		var box := Control.new()
		box.clip_contents = true
		box.position = cell.position
		box.size = cell.size
		var pen := _Pen.new()
		pen.fn = q[1]
		pen.args = q[2]
		pen.position = cell.size * 0.5
		pen.scale = Vector2.ONE * (cell.size.x / (float(e[2]) * 2.0))
		box.add_child(pen)
		_atlas.add_child(box)
		e[1] = now
		_drawn.append([box, now])
	_queued.clear()
	_atlas.render_target_update_mode = SubViewport.UPDATE_ONCE


## A free cell of the atlas, filled in rows; when it is full, everything goes
## and the poses still in use are drawn again.
func _room(cell: int) -> Vector2i:
	if _atlas == null:
		_atlas = _viewport(ATLAS)
		_atlas.render_target_clear_mode = SubViewport.CLEAR_MODE_ONCE
		add_child(_atlas)
	if _cursor.x + cell > ATLAS:
		_cursor = Vector2i(0, _cursor.y + _shelf)
		_shelf = 0
	if _cursor.y + cell > ATLAS:
		entries.clear()
		_queued.clear()
		_cursor = Vector2i.ZERO
		_shelf = 0
		_atlas.render_target_clear_mode = SubViewport.CLEAR_MODE_ONCE
	var at := _cursor
	_cursor.x += cell + 1
	_shelf = maxi(_shelf, cell + 1)
	return at


static func _viewport(size: int) -> SubViewport:
	var vp := SubViewport.new()
	vp.size = Vector2i(size, size)
	vp.transparent_bg = true
	vp.disable_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	return vp


## Screen pixels per unit of the item's own drawing.
static func _screen_scale(ci: CanvasItem) -> float:
	return ci.get_viewport().get_screen_transform().get_scale().x * ci.get_global_transform().get_scale().x


static func _round_off(a: Variant) -> Variant:
	match typeof(a):
		TYPE_FLOAT:
			return snappedf(a, STEP)
		TYPE_VECTOR2:
			return (a as Vector2).snapped(Vector2(STEP, STEP))
		TYPE_DICTIONARY:
			var out := {}
			for key in a:
				out[key] = _round_off(a[key])
			return out
	return a


class _Pen extends Node2D:
	var fn: Callable
	var args: Array = []

	func _draw() -> void:
		fn.callv([self] + args)
