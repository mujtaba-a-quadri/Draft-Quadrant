extends Node

## Pre-drawn poses for the units that come in dozens (the skeletons). Drawing a
## unit's vector art costs 150 - 260 us a frame (every circle, oval and outline
## is 7 - 20 us inside Godot), so a crowd of them spent most of the frame there.
## Instead each pose of the walk loop is drawn once, per side colour and facing,
## into a small texture at SUPER x the size, and the unit draws that texture.
##
## A kind's art must loop: KINDS gives the angular speed (rad/s) whose period is
## one full loop of every motion in it, cut into FRAMES poses. Lives as a child
## of the arena (`arena.sprite_cache()`), so it goes when the match does.
## Cosmetic only: nothing here touches combat. No class_name: preloaded by unit.gd.

const KINDS := {"raptorbones": 6.5, "ratbones": 7.0}
const FRAMES := 16
const SUPER := 2.0
## the drawing area around the unit, in multiples of its radius in pixels
const SPAN := 3.0

## key -> [texture, frame drawn on, half size in board pixels]
var entries := {}


static func handles(kind: String) -> bool:
	return KINDS.has(kind)


## The pose for this unit right now, or null while it is still being drawn
## (the caller draws the vector art that frame instead).
func pose(kind: String, px: float, facing: float, clock: float, ink: Color) -> Array:
	var w: float = float(KINDS[kind])
	var loop: float = TAU / w
	var frame := int(floor(fposmod(clock, loop) / loop * float(FRAMES))) % FRAMES
	var f := 1 if facing >= 0.0 else -1
	var key := "%s|%d|%d|%s|%.2f" % [kind, frame, f, ink.to_html(), px]
	var e: Array = entries.get(key, [])
	if e.is_empty():
		e = _make(kind, px, float(f), (float(frame) + 0.5) / float(FRAMES) * loop, ink)
		entries[key] = e
	# a viewport draws on the next frame after it is made: not ready before
	if Engine.get_frames_drawn() <= int(e[1]) + 1:
		return []
	return e


func _make(kind: String, px: float, facing: float, t: float, ink: Color) -> Array:
	var half: float = px * SPAN * 0.5
	var size := int(ceil(half * 2.0 * SUPER))
	var vp := SubViewport.new()
	vp.size = Vector2i(size, size)
	vp.transparent_bg = true
	vp.disable_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	var pen := _Pen.new()
	pen.kind = kind
	pen.px = px
	pen.facing = facing
	pen.t = t
	pen.ink = ink
	pen.position = Vector2(size, size) * 0.5
	pen.scale = Vector2(SUPER, SUPER)
	vp.add_child(pen)
	add_child(vp)
	return [vp.get_texture(), Engine.get_frames_drawn(), half]


class _Pen extends Node2D:
	var kind := ""
	var px := 10.0
	var facing := 1.0
	var t := 0.0
	var ink := Color.BLACK

	func _draw() -> void:
		DDArt.creature(self, kind, px, facing, t, 0.0, false, ink, false)
