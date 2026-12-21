class_name DDArenaDraw

## Everything the arena paints: the board and its terrain, the deploy hint, the
## hover inspection, the match HUD and the end-of-match overlay.
##
## Pure drawing — every piece of state is read through the arena handed in, the
## same way art.gd draws units and DDCardFace draws cards. Keeps arena.gd focused
## on the rules rather than on where the river goes.

static func draw_all(ci: CanvasItem, a) -> void:
	ci.draw_set_transform(a.shake_offset, 0.0, Vector2.ONE)
	_board(ci, a)
	_deploy_hint(ci, a)
	_bot_intent(ci, a)
	a._draw_ability_button(0)
	a._draw_ability_aim()
	if a.selection_kind() == "" and a.ability_aim < 0 and not a.match_over:
		_hover(ci, a, a.get_local_mouse_position())
	_hud(ci, a)
	_screen_space(ci, a)
	a._draw_relics()
	a._draw_opponent_corner()
	_board_space(ci, a)
	_result(ci, a)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## The arena node is scaled to size the board (DDBoard.view_transform). HUD that
## belongs to the screen undoes that; _board_space goes back.
static func _screen_space(ci: CanvasItem, a) -> void:
	ci.draw_set_transform_matrix(a.get_transform().affine_inverse() * Transform2D(0.0, a.shake_offset))


static func _board_space(ci: CanvasItem, a) -> void:
	ci.draw_set_transform(a.shake_offset, 0.0, Vector2.ONE)


# ---------------------------------------------------------------------- board

static func _board(ci: CanvasItem, a) -> void:
	# tiles
	for row in a.GRID_H:
		var c0: int = a.col_min(row)
		var c1: int = a.col_max(row)
		for col in range(c0, c1 + 1):
			var rect: Rect2 = a.tile_rect(col, row)
			var base: Color = a.GRASS_A if (row + col) % 2 == 0 else a.GRASS_B
			if a.row_is_band(row):
				base = a.BAND_A if (row + col) % 2 == 0 else a.BAND_B
			ci.draw_rect(rect, base)
	# halves tint (orientation agnostic: one row at a time)
	for row in a.GRID_H:
		var c0: int = a.col_min(row)
		var span: Rect2 = a.row_span(c0, a.col_max(row), row)
		if row < a.BAND_TOP:
			ci.draw_rect(span, Color(0.92, 0.35, 0.35, 0.07))
		elif row > a.BAND_BOTTOM:
			ci.draw_rect(span, Color(0.35, 0.55, 1.0, 0.07))
	# each half's own water (terrain.gd): the jelly's flood, or the channels
	_terrain_water(ci, a)
	_channels(ci, a)
	# river
	var river_span: Rect2 = a.tile_rect(a.col_min(a.RIVER_TOP), a.RIVER_TOP).merge(
		a.tile_rect(a.col_max(a.RIVER_BOTTOM), a.RIVER_BOTTOM))
	# the same pixel caustics as the jelly's still water, a shade darker (deep:
	# no wading in), the net sliding downstream a whole pixel at a time
	var deep: Color = a.WATER.darkened(RIVER_DARKEN)
	ci.draw_rect(river_span, deep)
	var rtex: Texture2D = _caustics(deep)
	var flow: float = floorf(fmod(a.clock * RIVER_FLOW, float(rtex.get_width())))
	var shift := Vector2(0.0, flow) if a.LANDSCAPE else Vector2(flow, 0.0)
	_tile_texture(ci, rtex, river_span, a.board_rect().position + shift)
	# streaks drifting downstream: each slides in from before the river's start
	# and out past its end, clipped to the river, so none hangs over the UI
	var streak := 34.0
	for i in 6:
		var phase: float = a.clock * 0.8 + float(i)
		if a.LANDSCAPE:
			var x: float = river_span.position.x + 10.0 + float(i) * 9.0
			var y: float = river_span.position.y - streak + fmod(phase * 26.0, river_span.size.y + streak)
			var y0: float = maxf(y, river_span.position.y)
			var y1: float = minf(y + streak, river_span.end.y)
			if y1 - y0 > 0.5:
				ci.draw_line(Vector2(x, y0), Vector2(x, y1), a.WATER_HI, 2.0, true)
		else:
			var y2: float = river_span.position.y + 10.0 + float(i) * 9.0
			var x2: float = river_span.position.x - streak + fmod(phase * 26.0, river_span.size.x + streak)
			var x0: float = maxf(x2, river_span.position.x)
			var x1: float = minf(x2 + streak, river_span.end.x)
			if x1 - x0 > 0.5:
				ci.draw_line(Vector2(x0, y2), Vector2(x1, y2), a.WATER_HI, 2.0, true)
	# bridges
	for b in a.bridges:
		# whole tiles you can play on, plus part tiles at the edges you can't
		var br: Rect2 = a.bridge_rect(float(b[0]), float(b[1]))
		ci.draw_rect(br, a.WOOD)
		var planks: int = maxi(2, int(roundf(float(b[1]) * 2.0 * 5.0 / 3.0)))
		for k in planks:
			if a.LANDSCAPE:
				var x3: float = br.position.x + 6.0 + float(k) * 16.0
				ci.draw_line(Vector2(x3, br.position.y + 2.0), Vector2(x3, br.end.y - 2.0), Color(0.45, 0.31, 0.2), 1.5, true)
			else:
				var y3: float = br.position.y + 6.0 + float(k) * 16.0
				ci.draw_line(Vector2(br.position.x + 2.0, y3), Vector2(br.end.x - 2.0, y3), Color(0.45, 0.31, 0.2), 1.5, true)
		ci.draw_rect(br, DDArt.OUTLINE, false, 2.5)
	# the jelly's piers, island to tower, and the bridges laid from a fallen
	# side tower to the commander: outlines first, decks over them, so where
	# pieces join they read as one deck
	var piers: Array = a.terrain.pier_rects()
	for pr in piers:
		ci.draw_rect(pr, DDArt.OUTLINE, false, 5.0)
	for pr in piers:
		ci.draw_rect(pr, a.WOOD)
		var long_x: bool = pr.size.x > pr.size.y
		var n: int = int((pr.size.x if long_x else pr.size.y) / 12.0)
		for k in range(1, n):
			if long_x:
				var px: float = pr.position.x + float(k) * pr.size.x / float(n)
				ci.draw_line(Vector2(px, pr.position.y + 2.0), Vector2(px, pr.end.y - 2.0), Color(0.45, 0.31, 0.2), 1.5, true)
			else:
				var py: float = pr.position.y + float(k) * pr.size.y / float(n)
				ci.draw_line(Vector2(pr.position.x + 2.0, py), Vector2(pr.end.x - 2.0, py), Color(0.45, 0.31, 0.2), 1.5, true)
	# (control tint lives in DDControlLayer so it only repaints on change)
	# one dashed line down the middle of the arena, splitting the two lanes: it
	# runs the whole length of the board, from one commander's end to the other
	var bd: Rect2 = a.board_rect()
	var length: float = bd.size.x if a.LANDSCAPE else bd.size.y
	var start: float = bd.position.x if a.LANDSCAPE else bd.position.y
	var mid: float = bd.get_center().y if a.LANDSCAPE else bd.get_center().x
	var k2 := 0.0
	# three bridges make three lanes: no single middle line to draw
	if a.bridges.size() != 2:
		k2 = length
	while k2 < length:
		var seg_end: float = minf(k2 + 9.0, length)
		if a.LANDSCAPE:
			ci.draw_line(Vector2(start + k2, mid), Vector2(start + seg_end, mid), Color(1.0, 0.9, 0.55, 0.55), 2.0)
		else:
			ci.draw_line(Vector2(mid, start + k2), Vector2(mid, start + seg_end), Color(1.0, 0.9, 0.55, 0.55), 2.0)
		k2 += 18.0
	# board silhouette: three slabs make the plus shape
	ci.draw_rect(a.tile_rect(a.col_min(0), 0).merge(a.tile_rect(a.col_max(a.GRID_H - 1), a.BAND_TOP - 1)), DDArt.OUTLINE, false, 4.0)
	ci.draw_rect(a.tile_rect(a.col_min(a.BAND_TOP), a.BAND_TOP).merge(a.tile_rect(a.col_max(a.BAND_BOTTOM), a.BAND_BOTTOM)), DDArt.OUTLINE, false, 4.0)
	ci.draw_rect(a.tile_rect(a.col_min(a.GRID_H - 1), a.BAND_BOTTOM + 1).merge(a.tile_rect(a.col_max(a.GRID_H - 1), a.GRID_H - 1)), DDArt.OUTLINE, false, 4.0)


## The jelly's flood: still water, after the pixel-art reference. No drift:
## a baked net of lighter caustic cells (_caustics), a pale shallow fringe
## where it meets the island, a few white glints that twinkle in place, and
## the ripples of troops set down in it (arena.ripples).
static func _terrain_water(ci: CanvasItem, a) -> void:
	var rects: Array = a.terrain.water_rects()
	if rects.is_empty():
		return
	var water: Color = a.WATER
	var tex: Texture2D = _caustics(water)
	var bd: Rect2 = a.board_rect()
	for r in rects:
		var rr: Rect2 = r
		ci.draw_rect(rr, water)
		# the patch tiles the board from its corner, so neighbouring rects line up
		_tile_texture(ci, tex, rr, bd.position)
	# the shallows round the island: two pale bands, stepped like pixel art (the
	# river, drawn after, covers the side that faces it)
	for isl in a.terrain.island_rects():
		var ir: Rect2 = isl
		var t: float = a.TILE
		ci.draw_rect(ir.grow(t * 0.12), Color(water.lightened(0.45), 0.7), false, t * 0.24)
		ci.draw_rect(ir.grow(t * 0.33), Color(water.lightened(0.3), 0.45), false, t * 0.18)
	# glints: fixed spots that light up now and then, never move
	for r in rects:
		var rr2: Rect2 = r
		var count: int = int(rr2.size.x * rr2.size.y / (a.TILE * a.TILE * 1.6))
		for k in count:
			var hx: float = _hash01(int(rr2.position.x), int(rr2.position.y), k * 3 + 1)
			var hy: float = _hash01(int(rr2.position.x), int(rr2.position.y), k * 3 + 2)
			var ph: float = _hash01(int(rr2.position.x), int(rr2.position.y), k * 3 + 3)
			var lit: float = sin(a.clock * (0.7 + ph * 0.8) + ph * TAU * 3.0)
			if lit < 0.75:
				continue
			var al: float = (lit - 0.75) / 0.25
			var at := (rr2.position + Vector2(hx * rr2.size.x, hy * rr2.size.y)).floor()
			var g := Color(1, 1, 1, al)
			# a 3 px pixel: a dot, a dash or a little cross
			ci.draw_rect(Rect2(at, Vector2(3, 3)), g)
			if ph > 0.4:
				ci.draw_rect(Rect2(at + Vector2(3, 0), Vector2(3, 3)), g)
			if ph > 0.75:
				ci.draw_rect(Rect2(at + Vector2(0, 3), Vector2(3, 3)), g)
				ci.draw_rect(Rect2(at + Vector2(0, -3), Vector2(3, 3)), g)
	_ripples(ci, a, water)


## Fill `rr` with copies of a texture laid edge to edge from `origin` (each
## copy clipped to the rect), so separate rects tiled from the same origin line
## up, and moving the origin slides the pattern.
static func _tile_texture(ci: CanvasItem, tex: Texture2D, rr: Rect2, origin: Vector2) -> void:
	var pw: float = float(tex.get_width())
	var ph: float = float(tex.get_height())
	var i0 := int(floorf((rr.position.x - origin.x) / pw))
	var i1 := int(floorf((rr.end.x - origin.x - 0.01) / pw))
	var j0 := int(floorf((rr.position.y - origin.y) / ph))
	var j1 := int(floorf((rr.end.y - origin.y - 0.01) / ph))
	for i in range(i0, i1 + 1):
		for j in range(j0, j1 + 1):
			var cell := Rect2(origin + Vector2(float(i) * pw, float(j) * ph), Vector2(pw, ph))
			var part: Rect2 = cell.intersection(rr)
			if part.size.x <= 0.0 or part.size.y <= 0.0:
				continue
			ci.draw_texture_rect_region(tex, part, Rect2(part.position - cell.position, part.size))


## The river: how much darker than WATER (the deep water ground troops cannot
## wade), and how fast its caustics slide downstream, px a second.
const RIVER_DARKEN := 0.25
const RIVER_FLOW := 26.0


## Rings spreading from a troop set down in the still water: RIPPLE_RINGS of
## them, RIPPLE_GAP s apart, each growing to RIPPLE_MAX tiles across over
## RIPPLE_TIME s, fading as it goes, gone when it gets there.
const RIPPLE_MAX := 4.0
const RIPPLE_TIME := 3.2
const RIPPLE_RINGS := 3
const RIPPLE_GAP := 0.45


static func _ripples(ci: CanvasItem, a, water: Color) -> void:
	var ring_col: Color = water.lightened(0.55)
	for rp in a.ripples:
		var age: float = a.clock - float(rp[1])
		for k in RIPPLE_RINGS:
			var f: float = (age - float(k) * RIPPLE_GAP) / RIPPLE_TIME
			if f <= 0.0 or f >= 1.0:
				continue
			var d: float = lerpf(0.3, RIPPLE_MAX, f)
			var rad: float = d * 0.5 * a.TILE
			var al: float = (1.0 - f * f) * (0.9 - 0.2 * float(k))
			ci.draw_arc(rp[0], rad, 0.0, TAU, maxi(16, int(rad * 0.6)), Color(ring_col, al), 2.0, false)


## The caustic net, baked once per water colour (cached by colour): a 96 x 96 Voronoi of jittered
## cells that wraps at its edges (so it tiles), the cell borders lighter, each
## cell a shade off the next, scaled up 3x without smoothing so it reads as
## pixel art. Its own integer hash, not the RNG: nothing in a match changes.
const CAUSTIC_N := 96
const CAUSTIC_CELLS := 11
const CAUSTIC_SCALE := 3
## one baked texture per water colour (the flood's and the river's)
static var _caustic_cache := {}


static func _caustics(water: Color) -> Texture2D:
	if _caustic_cache.has(water):
		return _caustic_cache[water]
	var n := CAUSTIC_N
	var c := CAUSTIC_CELLS
	var cs: float = float(n) / float(c)
	var pts: Array = []
	for cy in c:
		for cx in c:
			pts.append(Vector2(float(cx) + 0.12 + 0.76 * _hash01(cx, cy, 11), float(cy) + 0.12 + 0.76 * _hash01(cx, cy, 12)))
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	var edge_a: Color = water.lightened(0.28)
	var edge_b: Color = water.lightened(0.16)
	for y in n:
		for x in n:
			var px := Vector2((float(x) + 0.5) / cs, (float(y) + 0.5) / cs)
			var gx := int(floorf(px.x))
			var gy := int(floorf(px.y))
			var d1 := INF
			var d2 := INF
			var own := 0
			for oy in range(-1, 2):
				for ox in range(-1, 2):
					var cx2 := gx + ox
					var cy2 := gy + oy
					var wx := posmod(cx2, c)
					var wy := posmod(cy2, c)
					var q: Vector2 = pts[wy * c + wx] + Vector2(float(cx2 - wx), float(cy2 - wy))
					var d: float = px.distance_to(q)
					if d < d1:
						d2 = d1
						d1 = d
						own = wy * c + wx
					elif d < d2:
						d2 = d
			var col: Color = Color(water, 0.0)
			if d2 - d1 < 0.07:
				col = edge_a if _hash01(own, 0, 13) > 0.35 else edge_b
			elif d2 - d1 < 0.13 and _hash01(own, 1, 14) > 0.6:
				col = Color(edge_b, 0.55)
			else:
				# the cell itself: a touch darker or lighter, see-through
				var sh: float = _hash01(own, 2, 15) - 0.5
				col = Color(water.lightened(0.08) if sh > 0.0 else water.darkened(0.08), absf(sh) * 0.5)
			img.set_pixel(x, y, col)
	img.resize(n * CAUSTIC_SCALE, n * CAUSTIC_SCALE, Image.INTERPOLATE_NEAREST)
	var tex := ImageTexture.create_from_image(img)
	_caustic_cache[water] = tex
	return tex


## The caustic net drawn out CHANNEL_STRETCH times vertically, for the water
## in the channels. Baked from the square one, nearest-neighbour so it stays
## pixel art; cached per colour.
const CHANNEL_STRETCH := 2.5
static var _stretched_cache := {}


static func _caustics_stretched(water: Color) -> Texture2D:
	var key := water.to_html()
	if _stretched_cache.has(key):
		return _stretched_cache[key]
	var img: Image = _caustics(water).get_image()
	img.resize(img.get_width(), int(round(float(img.get_height()) * CHANNEL_STRETCH)), Image.INTERPOLATE_NEAREST)
	var tex := ImageTexture.create_from_image(img)
	_stretched_cache[key] = tex
	return tex


static func _hash01(x: int, y: int, k: int) -> float:
	var h: int = (x * 73856093) ^ (y * 19349663) ^ (k * 83492791)
	h = (h ^ (h >> 13)) * 1274126177
	h = h ^ (h >> 16)
	return float(h & 0xFFFF) / 65536.0


const STONE := Color(0.56, 0.55, 0.52)
const STONE_DARK := Color(0.36, 0.35, 0.33)
const STONE_HI := Color(0.72, 0.71, 0.67)
## How fast a channel's water runs, in pixels a second (the river drifts at 26).
const CHANNEL_FLOW := 75.0
## Pixels between a channel's streaks, in each of its two lanes.
const CHANNEL_STREAK_GAP := 120.0


## The channels: a stone-lined race, its blocks laid along both edges, and a
## strip of water down the middle running fast toward the river: the caustic
## net of the other water, stretched vertically, plus streaks.
static func _channels(ci: CanvasItem, a) -> void:
	# in layers, so where channels join (a ruin's right angle) they read as one:
	# the outlines, the stone, the water's lip, the water, the streaks
	var pieces: Array = a.terrain.channel_draw()
	for c in pieces:
		ci.draw_rect(c[0], DDArt.OUTLINE, false, 3.0)
	for c in pieces:
		var r: Rect2 = c[0]
		var flow: Vector2 = c[1]
		var w: Rect2 = c[2]
		var along_x: bool = absf(flow.x) > absf(flow.y)
		ci.draw_rect(r, STONE)
		# the blocks: a joint across each edge strip every ~half tile, the two
		# edges offset by half a block like laid stone
		var length: float = r.size.x if along_x else r.size.y
		var block: float = a.TILE * 0.5
		var n: int = maxi(1, int(roundf(length / block)))
		block = length / float(n)
		for side in 2:
			var strip: Rect2
			if along_x:
				strip = Rect2(r.position.x, r.position.y if side == 0 else w.end.y, r.size.x, (w.position.y - r.position.y) if side == 0 else (r.end.y - w.end.y))
			else:
				strip = Rect2(r.position.x if side == 0 else w.end.x, r.position.y, (w.position.x - r.position.x) if side == 0 else (r.end.x - w.end.x), r.size.y)
			var shift: float = 0.0 if side == 0 else block * 0.5
			for k in range(0, n + 1):
				var at: float = float(k) * block + shift
				if at <= 1.0 or at >= length - 1.0:
					continue
				if along_x:
					ci.draw_line(Vector2(strip.position.x + at, strip.position.y), Vector2(strip.position.x + at, strip.end.y), STONE_DARK, 1.5)
				else:
					ci.draw_line(Vector2(strip.position.x, strip.position.y + at), Vector2(strip.end.x, strip.position.y + at), STONE_DARK, 1.5)
	# the water, with a light lip where it meets the stone
	for c in pieces:
		ci.draw_rect(c[2], STONE_HI, false, 3.0)
	# the same caustic net as the rest of the water, drawn out vertically and
	# racing toward the river (the river drifts at RIVER_FLOW), a whole
	# pixel at a time
	var origin: Vector2 = a.board_rect().position
	for c in pieces:
		var w: Rect2 = c[2]
		var flow: Vector2 = c[1]
		var along_x: bool = absf(flow.x) > absf(flow.y)
		ci.draw_rect(w, a.WATER)
		var tex: Texture2D = _caustics_stretched(a.WATER)
		var period: float = float(tex.get_width() if along_x else tex.get_height())
		var run: float = floorf(fmod(a.clock * CHANNEL_FLOW, period))
		var dirv := Vector2(signf(flow.x), 0.0) if along_x else Vector2(0.0, signf(flow.y))
		_tile_texture(ci, tex, w, origin + dirv * run)
	for c in pieces:
		var flow: Vector2 = c[1]
		var w: Rect2 = c[2]
		var along_x: bool = absf(flow.x) > absf(flow.y)
		# fast streaks running toward the river, in two staggered lanes, half
		# see-through so the caustics under them still read as the same water
		var across: float = w.size.y if along_x else w.size.x
		var span: float = w.size.x if along_x else w.size.y
		var head: float = flow.x if along_x else flow.y
		for lane in 2:
			var off: float = across * (0.3 if lane == 0 else 0.7)
			var gap: float = CHANNEL_STREAK_GAP
			var travel: float = fmod(a.clock * CHANNEL_FLOW + float(lane) * gap * 0.5, gap)
			var k2: float = -gap
			while k2 < span + gap:
				# position along the strip, measured in the flow's direction
				var p0: float = k2 + travel
				var s0: float = clampf(p0, 0.0, span)
				var s1: float = clampf(p0 + 12.0, 0.0, span)
				if s1 - s0 > 2.0:
					if head < 0.0:
						var t0: float = span - s1
						s1 = span - s0
						s0 = t0
					if along_x:
						ci.draw_line(Vector2(w.position.x + s0, w.position.y + off), Vector2(w.position.x + s1, w.position.y + off), Color(a.WATER_HI, 0.45), 1.6, true)
					else:
						ci.draw_line(Vector2(w.position.x + off, w.position.y + s0), Vector2(w.position.x + off, w.position.y + s1), Color(a.WATER_HI, 0.45), 1.6, true)
				k2 += gap


# ---------------------------------------------------------------- deploy hint

static func _deploy_hint(ci: CanvasItem, a) -> void:
	var armed: String = a.selection_kind()
	if armed != "" and not a.match_over:
		var kind: String = armed
		var sel_player: int = a.selection_owner()
		if not DDCard.casts_like_spell(kind):
			for row in a.GRID_H:
				for col in range(a.col_min(row), a.col_max(row) + 1):
					var t := Vector2i(col, row)
					if not a.can_deploy(sel_player, kind, a.tile_center(float(col) + 0.5, float(row) + 0.5)):
						continue
					ci.draw_rect(a.tile_rect(col, row), Color(0.9, 0.95, 0.6, 0.13))
		# just off the left or top edge still aims at the closest tile
		var m: Vector2 = a.board_point(a.get_local_mouse_position())
		var locks_only: bool = bool(DDCard.get_card(kind).get("unit_lock", false))
		if a.board_rect().has_point(m) and locks_only and a.aim_lock(m) == null:
			# a lock-on card with nothing under the cursor has nowhere to go: no preview
			if a.preview != null:
				a.preview.hide_preview()
		elif a.board_rect().has_point(m):
			var lock = a.aim_lock(m)
			# hovering where the card cannot go pins the preview to the closest
			# open tile instead (that is also where a click lands)
			var spot: Vector2 = m
			if lock == null:
				var open: Vector2 = a.deploy_point(sel_player, kind, m)
				if open != Vector2.INF:
					spot = open
			var tt: Vector2i = a.tile_of(spot)
			var at: Vector2 = a.aim_point(m)
			var ok: bool = a.can_deploy(sel_player, kind, spot)
			var col2: Color = Color(0.5, 1.0, 0.6, 0.85) if ok else Color(1.0, 0.35, 0.35, 0.85)
			var pfp: Array = DDCard.get_card(kind).get("footprint", [1, 1])
			if lock != null:
				# locked on a troop: ring the troop itself, no tile outline
				ci.draw_arc(lock.position, float(lock.get_radius_t()) * a.TILE + 6.0, 0.0, TAU, 32, col2, 2.5, true)
			elif int(pfp[0]) > 1 or int(pfp[1]) > 1:
				var lay: Dictionary = a.footprint_layout(tt, pfp)
				at = lay["center"]
				for ot in (lay["tiles"] as Array):
					ci.draw_rect(a.tile_rect((ot as Vector2i).x, (ot as Vector2i).y), col2, false, 2.5)
			else:
				ci.draw_rect(Rect2(at - Vector2(a.TILE, a.TILE) * 0.5, Vector2(a.TILE, a.TILE)), col2, false, 2.5)
			if DDCard.is_spell(kind):
				var rad: float = maxf(float(DDCard.get_card(kind)["splash"]), 0.5) * a.TILE
				ci.draw_circle(at, rad, Color(1.0, 0.6, 0.2, 0.16 if ok else 0.1))
				ci.draw_arc(at, rad, 0.0, TAU, 48, col2, 2.5, true)
			if a.preview != null:
				a.preview.show_for(kind, sel_player, at)
		elif a.preview != null:
			a.preview.hide_preview()
	else:
		if a.preview != null:
			a.preview.hide_preview()


# ----------------------------------------------------------------- bot intent

static func _bot_intent(ci: CanvasItem, a) -> void:
	for p in 2:
		var tp: Vector2 = a.bot_target(p)
		if tp == Vector2.INF:
			continue
		var pulse: float = 0.5 + 0.5 * absf(sin(a.clock * 6.0))
		ci.draw_arc(tp, a.TILE * 1.15, 0.0, TAU, 32, Color(0.55, 0.85, 1.0, 0.5 + 0.4 * pulse), 2.5, true)
		ci.draw_arc(tp, a.TILE * 0.55, 0.0, TAU, 24, Color(1.0, 0.95, 0.75, 0.7), 2.0, true)


# ---------------------------------------------------------- hover inspection

## The unit or tower under the cursor, if any.
static func hovered(a, at: Vector2) -> Node:
	var best: Node = null
	var best_d := INF
	for e in a.units:
		if not is_instance_valid(e) or e.dead:
			continue
		var d: float = a.tiles_between(at, e.position)
		if d <= float(e.get_radius_t()) + 0.35 and d < best_d:
			best = e
			best_d = d
	for t in a.towers:
		if not is_instance_valid(t) or t.dead:
			continue
		var d2: float = a.tiles_between(at, t.position)
		# a boss standing in for the towers is a lot bigger than one
		if d2 <= maxf(1.1, float(t.get_radius_t())) and d2 < best_d:
			best = t
			best_d = d2
	return best


static func _hover(ci: CanvasItem, a, m: Vector2) -> void:
	var e: Node = hovered(a, m)
	if e == null:
		return
	var px: float = float(e.get_radius_t()) * a.TILE
	var reach_var = e.get("reach")
	var reach_v := 0.0
	if reach_var != null:
		reach_v = float(reach_var)
	var aggro_var = e.get("aggro")
	var aggro_v := 0.0
	if aggro_var != null:
		aggro_v = float(aggro_var)
	var label := "TOWER"
	var kind_var = e.get("kind")
	if kind_var != null:
		label = DDCard.pretty(String(kind_var))
	var hp_txt := "%d / %d HP" % [int(ceil(float(e.get("hp")))), int(ceil(float(e.get("max_hp"))))]
	if aggro_v > 0.0:
		ci.draw_circle(e.position, aggro_v * a.TILE, Color(1.0, 0.95, 0.5, 0.05))
		ci.draw_arc(e.position, aggro_v * a.TILE, 0.0, TAU, 56, Color(1.0, 0.95, 0.45, 0.55), 2.0, true)
	if reach_v > 0.0:
		ci.draw_circle(e.position, reach_v * a.TILE, Color(1.0, 0.42, 0.34, 0.06))
		ci.draw_arc(e.position, reach_v * a.TILE, 0.0, TAU, 56, Color(1.0, 0.45, 0.4, 0.65), 2.0, true)
	# summoners (the Lizard Warren) show the radius they empty out on
	var summon_v := 0.0
	var summon_n := 0
	var summon_var = e.get("summon_cfg")
	if summon_var != null and not (summon_var as Dictionary).is_empty():
		summon_v = float((summon_var as Dictionary).get("range", 0.0))
		summon_n = int((summon_var as Dictionary).get("count", 0))
	if summon_v > 0.0:
		ci.draw_circle(e.position, summon_v * a.TILE, Color(0.55, 0.9, 0.5, 0.05))
		ci.draw_arc(e.position, summon_v * a.TILE, 0.0, TAU, 72, Color(0.62, 1.0, 0.55, 0.6), 2.0, true)
	ci.draw_arc(e.position, px + 2.0, 0.0, TAU, 24, Color(1, 1, 1, 0.45), 1.5, true)
	var font := ThemeDB.fallback_font
	var w := 190.0
	var extra := 14.0 if summon_v > 0.0 else 0.0
	var box := Rect2(e.position.x - w * 0.5, e.position.y - px - 48.0 - extra, w, 34.0 + extra)
	ci.draw_rect(box, Color(0.09, 0.08, 0.13, 0.92), true)
	ci.draw_rect(box, DDArt.OUTLINE, false, 1.5)
	ci.draw_string(font, Vector2(box.position.x + 8.0, box.position.y + 15.0), label, HORIZONTAL_ALIGNMENT_LEFT, w - 16.0, 13, Color(1.0, 0.95, 0.8))
	ci.draw_string(font, Vector2(box.position.x + 8.0, box.position.y + 29.0), hp_txt, HORIZONTAL_ALIGNMENT_LEFT, w - 16.0, 11, Color(0.8, 0.85, 0.95))
	if summon_v > 0.0:
		ci.draw_string(font, Vector2(box.position.x + 8.0, box.position.y + 43.0),
			"SUMMON %d · r%.0f" % [summon_n, summon_v], HORIZONTAL_ALIGNMENT_LEFT, w - 16.0, 11,
			Color(0.72, 1.0, 0.68))


# ---------------------------------------------------------------------- HUD

static func _hud(ci: CanvasItem, a) -> void:
	# match clock (the old lane-control counter is gone; control_counts() stays
	# for the deploy rules and the bot)
	var chip_w := 330.0
	# centred over your side towers (between them on a portrait board), else
	# over the board
	var cx: float = a.ORIGIN.x + a.board_rect().size.x * 0.5
	var sx := 0.0
	var sn := 0
	for tw in a.my_side_towers:
		if is_instance_valid(tw):
			sx += float(tw.position.x)
			sn += 1
	if sn > 0:
		cx = sx / float(sn)
	cx = (a.get_transform() * Vector2(cx, 0.0)).x
	_screen_space(ci, a)
	# two lines under where the debug line goes (it is drawn at y 30 in the Tab
	# view; the space stays either way): the phase, and a line below it the time
	var chip := Rect2(cx - chip_w * 0.5, 38.0, chip_w, 44.0)
	ci.draw_rect(chip, Color(0.09, 0.08, 0.13, 0.92), true)
	var left: int = int(ceil(a.match_time_left))
	var mins: int = int(float(left) / 60.0)
	# the phase and the time left in it (arena.Phase: single, double, sudden death)
	var names := ["SINGLE GOLD", "DOUBLE GOLD", "SUDDEN DEATH  ·  x4 GOLD"]
	var inks := [Color(1.0, 0.93, 0.78), Color(1.0, 0.76, 0.42), Color(1.0, 0.45, 0.35)]
	var ph: int = clampi(int(a.phase), 0, 2)
	ci.draw_rect(chip, DDArt.OUTLINE if ph == 0 else Color(inks[ph]), false, 2.0)
	var ink: Color = inks[ph]
	ci.draw_string(ThemeDB.fallback_font, Vector2(chip.position.x + 12.0, chip.position.y + 16.0), String(names[ph]),
		HORIZONTAL_ALIGNMENT_CENTER, chip_w - 24.0, 14, ink)
	ci.draw_string(ThemeDB.fallback_font, Vector2(chip.position.x + 12.0, chip.position.y + 36.0), "%d:%02d" % [mins, left % 60],
		HORIZONTAL_ALIGNMENT_CENTER, chip_w - 24.0, 16, ink)
	var run = a.get_node_or_null("/root/Run")
	if run != null and run.active and not run.encounter().is_empty():
		# the run, stacked in the empty margin left of the board
		var rx: float = 16.0
		var ry: float = 96.0
		var lines: Array = run.status_lines()
		for i in lines.size():
			ci.draw_string(ThemeDB.fallback_font, Vector2(rx, ry + float(i) * 20.0), String(lines[i]),
				HORIZONTAL_ALIGNMENT_LEFT, (a.get_transform() * a.board_rect()).position.x - rx - 8.0, 15 if i == 0 else 13,
				Color(1.0, 0.86, 0.55, 0.95) if i == 0 else Color(0.9, 0.88, 0.82, 0.85))
	if a.view_mode == 1:
		ci.draw_string(ThemeDB.fallback_font, Vector2(a.ORIGIN.x, 30.0),
			"DEBUG  1 / 2 / 3 = +2 gold and a card: P1 / both / P2   B = bot",
			HORIZONTAL_ALIGNMENT_LEFT, 620.0, 13, Color(0.75, 0.8, 0.95, 0.75))
	# opponent label only — their gold is drawn as coins on the board
	var strip: Rect2 = a.OPP_STRIP
	ci.draw_rect(strip, Color(0.1, 0.1, 0.14, 0.96), true)
	ci.draw_rect(strip, DDArt.OUTLINE, false, 2.0)
	var theirs: Color = a.team_color(1)
	ci.draw_rect(Rect2(strip.position, Vector2(strip.size.x, 4.0)), theirs, true)
	ci.draw_string(ThemeDB.fallback_font, Vector2(strip.position.x + 14.0, strip.position.y + 23.0), "OPPONENT",
		HORIZONTAL_ALIGNMENT_LEFT, -1, 14, theirs.lightened(0.3))
	ci.draw_string(ThemeDB.fallback_font, Vector2(strip.position.x + 96.0, strip.position.y + 23.0),
		("TAB to reveal" if a.view_mode == 0 else "TAB to hide") if a.debug_allowed() else "TAB: FPS",
		HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.72, 0.72, 0.82))
	if a.view_mode == 1 or a.show_fps:
		# frames drawn a second, in the free corner under their column
		ci.draw_string(ThemeDB.fallback_font, Vector2(strip.position.x, 790.0),
			"%d FPS" % int(Engine.get_frames_per_second()), HORIZONTAL_ALIGNMENT_RIGHT, strip.size.x - 8.0, 18,
			Color(0.95, 0.95, 0.8))
	_board_space(ci, a)
	a._draw_gold_pieces()
	a._draw_pearl_flights()
	# hero prompt
	for p in 2:
		if a.hero_prompt_active(p):
			var pr: Rect2 = a.hero_prompt_rect(p)
			var pulse: float = 0.55 + 0.45 * absf(sin(a.clock * 3.2))
			ci.draw_rect(pr, Color(0.1, 0.08, 0.12, 0.94), true)
			ci.draw_rect(pr, Color(1.0, 0.82, 0.32, pulse), false, 3.0)
			DDArt.coin(ci, Vector2(pr.position.x + 24.0, pr.position.y + 22.0), 11.0)
			ci.draw_string(ThemeDB.fallback_font, Vector2(pr.position.x + 44.0, pr.position.y + 28.0),
				"LAUNCH HERO · 3", HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color(1.0, 0.93, 0.76))
	# banner
	_screen_space(ci, a)
	if a.banner_timer > 0.0 and a.banner_text != "":
		var w := 620.0
		var box := Rect2(a.ORIGIN.x + a.board_rect().size.x * 0.5 - w * 0.5, a.ORIGIN.y - 34.0, w, 32.0)
		ci.draw_rect(box, Color(0.09, 0.08, 0.13, 0.9), true)
		ci.draw_rect(box, DDArt.OUTLINE, false, 2.0)
		ci.draw_string(ThemeDB.fallback_font, Vector2(box.position.x + 14.0, box.position.y + 22.0), a.banner_text,
			HORIZONTAL_ALIGNMENT_CENTER, w - 28.0, 18, Color(1.0, 0.95, 0.85))
	_board_space(ci, a)


static func _result(ci: CanvasItem, a) -> void:
	if not a.match_over:
		return
	var board: Rect2 = a.board_rect()
	ci.draw_rect(board, Color(0.05, 0.05, 0.08, 0.62), true)
	var verdict := "DRAW" if int(a.winner) < 0 else "PLAYER %d WINS" % (int(a.winner) + 1)
	var hint := "press R to play again"
	var sub := ""
	var run = a.get_node_or_null("/root/Run")
	if run != null and run.active and not (run.last as Dictionary).is_empty():
		var hp_left := int(ceilf(float(run.commander_hp)))
		if run.over:
			verdict = "RUN OVER"
			sub = "fell on floor %d of %d, %s" % [run.floor_index + 1, run.FLOORS, String(run.last.get("name", ""))]
			hint = "press Enter for a new run"
		else:
			verdict = "VICTORY"
			sub = "commander %d / %d HP carries on" % [hp_left, int(run.COMMANDER_MAX)]
			hint = "choose a card to continue" if run.reward_pending() else "press Enter for the map"
	ci.draw_string(ThemeDB.fallback_font, Vector2(board.position.x, board.position.y + 380.0), verdict,
		HORIZONTAL_ALIGNMENT_CENTER, board.size.x, 44, Color(1.0, 0.95, 0.8))
	if sub != "":
		ci.draw_string(ThemeDB.fallback_font, Vector2(board.position.x, board.position.y + 414.0), sub,
			HORIZONTAL_ALIGNMENT_CENTER, board.size.x, 18, Color(0.95, 0.88, 0.7))
	ci.draw_string(ThemeDB.fallback_font, Vector2(board.position.x, board.position.y + 448.0), hint,
		HORIZONTAL_ALIGNMENT_CENTER, board.size.x, 20, Color(0.85, 0.85, 0.9))
