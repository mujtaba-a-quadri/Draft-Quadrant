extends RefCounted

## The water on each side of the board, and who may go where (no class_name:
## arena.gd preloads it as TERRAIN and keeps one in `arena.terrain`).
##
## Each half has a style, picked from its commander by `arena.apply_terrain()`:
##   "plain"   no water but the river (elites, and `--terrain=plain`)
##   "channel" one tile of water from each side tower's outer flank down to the
##             river (every commander but the jelly). When one of those side
##             towers falls, a channel opens from it through the ruin to the
##             commander's tower with a right angle turn (add_ruin_channel).
##   "flood"   the Celestial Jelly: the whole half is water except an island two
##             tiles deep along the river (its last two tiles at either edge are
##             water too, joining the flood to the river) and a one tile pier
##             from the island straight into each side tower, in line with the
##             river bridge in front of it. When one of the jelly's side towers
##             falls, a one tile bridge goes from its ruin to the commander's
##             tower with a right angle turn (add_ruin_bridge).
##
## Rules (all in tile space, x = column, y = row):
##   ground troops: anywhere on the board but the river (bridges excepted);
##                  in flood water (not the island, a pier or a channel) they
##                  wade, which slows them (arena.WADE_SLOW) and puts out a burn.
##   water troops (`swims` on the card): only in water, which is the river
##                  (under the bridges too), a channel (a ruin's too), the flood
##                  and under a pier. They path through it on a tile grid (AStarGrid2D).
##   amphibians (`amphibian` on the card, the Scuba Spearman): anywhere on the
##                  board, land or water, straight at their goal, never slowed.
## With both halves plain `active` is false and nothing here changes anything:
## water troops walk on land like everyone else.

const PLAIN := "plain"
const CHANNEL := "channel"
const FLOOD := "flood"
## The pier's half width: one tile wide, on the tower's middle line.
const PIER_HALF := 0.5

var arena = null
var style := [PLAIN, PLAIN]
var active := false
## tiles a water troop may be in: Vector2i -> true
var swim_tiles := {}
## for every board tile, the nearest swim tile (by centre distance) and how far
## that is in tiles
var nearest_swim := {}
var shore_dist := {}
var astar: AStarGrid2D = null
## per tile asked about (wet_point): the few swim tiles that can be nearest to
## a point in it
var _wet_near := {}
## per team: the bridges laid from fallen side towers to the commander, each
## [x0, x1, y0, y1] like the piers
var ruin_bridges := [[], []]
## per team: the channels opened from fallen side towers to the commander, each
## {"leg": along the tower's front row, "stem": the turn up to the commander,
## "left": from the left side tower}, the two rects [x0, x1, y0, y1]
var ruin_channels := [[], []]


func setup(a, styles: Array) -> void:
	arena = a
	style = styles.duplicate()
	active = style[0] != PLAIN or style[1] != PLAIN
	_build()


# ------------------------------------------------------------------ geometry

## Which team's half a row belongs to (-1 for the river rows).
func half_of(row: float) -> int:
	if row < float(arena.RIVER_TOP):
		return 1
	if row >= float(arena.RIVER_BOTTOM) + 1.0:
		return 0
	return -1


## Middle column of each side tower (every style: the jelly's are in line too).
static func side_tower_cols(_s: String = "") -> Array:
	return [5.0, 13.0]


## The commander's middle column and row for a team.
const CROWN_COL := 9.0


func _crown_row(team: int) -> float:
	return 3.0 if team == 1 else 27.0


## The side towers' middle row for a team (their bodies span a tile either way).
func _tower_row(team: int) -> float:
	return 6.0 if team == 1 else 24.0


## The rows of a team's island (two deep, against the river).
func _island_rows(team: int) -> Vector2:
	if team == 1:
		return Vector2(float(arena.RIVER_TOP) - 2.0, float(arena.RIVER_TOP))
	return Vector2(float(arena.RIVER_BOTTOM) + 1.0, float(arena.RIVER_BOTTOM) + 3.0)


## Channel rects for a team, each [x0, x1, y0, y1]: the tile column just outside
## each side tower, from the tower's back edge to the river.
func _channels(team: int) -> Array:
	var out: Array = []
	var row := _tower_row(team)
	for c in side_tower_cols(CHANNEL):
		var cx: float = float(c)
		# outside = toward the nearer board edge: the tile past the tower's body
		var x0: float = cx - 2.0 if cx < 9.0 else cx + 1.0
		if team == 1:
			out.append([x0, x0 + 1.0, row - 1.0, float(arena.RIVER_TOP)])
		else:
			out.append([x0, x0 + 1.0, float(arena.RIVER_BOTTOM) + 1.0, row + 1.0])
	return out


## Pier rects for a flooded team: from the island's back edge to the tower's
## near edge, PIER_HALF either side of the tower's middle line.
func _piers(team: int) -> Array:
	var out: Array = []
	var row := _tower_row(team)
	var isl := _island_rows(team)
	for c in side_tower_cols(FLOOD):
		var cx: float = float(c)
		if team == 1:
			out.append([cx - PIER_HALF, cx + PIER_HALF, row + 1.0, isl.x])
		else:
			out.append([cx - PIER_HALF, cx + PIER_HALF, isl.y, row - 1.0])
	out.append_array(ruin_bridges[team])
	return out


## A side tower at column `col` has fallen: its half's way to the commander
## opens, a bridge over the flood or a channel through dry ground.
func tower_fell(team: int, col: float) -> void:
	match String(style[team]):
		FLOOD:
			add_ruin_bridge(team, col)
		CHANNEL:
			add_ruin_channel(team, col)


## A channelled side's tower at column `col` has fallen: water from its channel
## through the ruin's river-side half and on along that row, then a right angle
## to the commander's tower. Whole tiles, as swimmers path by tile: the turn is
## the commander's column on the ruin's side of the middle line, so both fallen
## make a T with a stem as wide as the commander's tower.
func add_ruin_channel(team: int, col: float) -> void:
	if style[team] != CHANNEL:
		return
	var left: bool = col < CROWN_COL
	for c in ruin_channels[team]:
		if bool(c["left"]) == left:
			return
	var row := _tower_row(team)
	var crow := _crown_row(team)
	var y0: float = row if team == 1 else row - 1.0
	var x0: float = CROWN_COL - 1.0 if left else CROWN_COL
	var leg: Array = [col - 1.0, CROWN_COL, y0, y0 + 1.0] if left else [CROWN_COL, col + 1.0, y0, y0 + 1.0]
	# up to the commander's near edge (its body spans a tile either way)
	var stem: Array = [x0, x0 + 1.0, crow + 1.0, y0] if team == 1 else [x0, x0 + 1.0, y0 + 1.0, crow - 1.0]
	(ruin_channels[team] as Array).append({"leg": leg, "stem": stem, "left": left})
	# new water: the swim grid and the shore distances follow
	_build()


## A flooded side's tower at column `col` has fallen: decking over the ruin
## (its 2 x 2, so the pier runs on), then one tile wide along the tower's row
## to the commander's column, and a right angle turn straight to the
## commander's tower. Both fallen, the two meet in a T in front of it.
func add_ruin_bridge(team: int, col: float) -> void:
	if style[team] != FLOOD:
		return
	var row := _tower_row(team)
	var crow := _crown_row(team)
	var h := PIER_HALF
	var legs: Array = [
		[col - 1.0, col + 1.0, row - 1.0, row + 1.0],
		[minf(col, CROWN_COL) - h, maxf(col, CROWN_COL) + h, row - h, row + h],
	]
	# from the corner to the commander's near edge (its body spans a tile either way)
	if team == 1:
		legs.append([CROWN_COL - h, CROWN_COL + h, crow + 1.0, row + h])
	else:
		legs.append([CROWN_COL - h, CROWN_COL + h, row - h, crow - 1.0])
	(ruin_bridges[team] as Array).append_array(legs)


static func _in(r: Array, x: float, y: float) -> bool:
	return x >= float(r[0]) and x < float(r[1]) and y >= float(r[2]) and y < float(r[3])


func _on_island(team: int, x: float, y: float) -> bool:
	var isl := _island_rows(team)
	return y >= isl.x and y < isl.y and x >= 2.0 and x < float(arena.GRID_W) - 2.0


func _in_channel(team: int, x: float, y: float) -> bool:
	if style[team] != CHANNEL:
		return false
	for r in _channels(team):
		if _in(r, x, y):
			return true
	return _in_ruin_channel(team, x, y)


func _in_ruin_channel(team: int, x: float, y: float) -> bool:
	for c in ruin_channels[team]:
		if _in(c["leg"], x, y) or _in(c["stem"], x, y):
			return true
	return false


func _on_pier(team: int, x: float, y: float) -> bool:
	if style[team] != FLOOD:
		return false
	for r in _piers(team):
		if _in(r, x, y):
			return true
	return false


## Tile-space point of a world position.
func _xy(world: Vector2) -> Vector2:
	# the inverse of tile_center
	if arena.LANDSCAPE:
		return Vector2((world.y - arena.ORIGIN.y) / arena.TILE, float(arena.GRID_H) - (world.x - arena.ORIGIN.x) / arena.TILE)
	return (world - arena.ORIGIN) / arena.TILE


# --------------------------------------------------------------------- queries

## Flood water a ground troop wades in (slowed): the flooded half, less its
## island and piers.
func wading(world: Vector2) -> bool:
	if not active:
		return false
	var p := _xy(world)
	var team := half_of(p.y)
	if team < 0 or style[team] != FLOOD:
		return false
	return not _on_island(team, p.x, p.y) and not _on_pier(team, p.x, p.y)


## On a pier (over the jelly's water): ground troops walk it dry-shod, and water
## troops swimming underneath do not bump them.
func on_pier(world: Vector2) -> bool:
	if not active:
		return false
	var p := _xy(world)
	var team := half_of(p.y)
	return team >= 0 and _on_pier(team, p.x, p.y)


## In a channel (both kinds of troop use it; a water troop moving along it
## shoves ground troops out of its way).
func in_channel(world: Vector2) -> bool:
	if not active:
		return false
	var p := _xy(world)
	var team := half_of(p.y)
	return team >= 0 and _in_channel(team, p.x, p.y)


## The middle column of the channel a point is in (for shoving sideways out of
## it), or -1.
func channel_mid(world: Vector2) -> float:
	var p := _xy(world)
	var team := half_of(p.y)
	if team < 0 or style[team] != CHANNEL:
		return -1.0
	for r in _channels(team):
		if _in(r, p.x, p.y):
			return (float(r[0]) + float(r[1])) * 0.5
	return -1.0


## Which way is "out toward the board edge" from a channel's middle (-1 / +1).
func channel_out(mid: float) -> float:
	return -1.0 if mid < float(arena.GRID_W) * 0.5 else 1.0


## The way off a ruin's channel (or off the junction where it leaves a tower's
## own), which runs either way and turns: toward the nearest dry tile beside
## this one, never the commander's own. Zero wherever the straight rule does
## (arena._shove_off_channel).
func ruin_bank(world: Vector2) -> Vector2:
	var p := _xy(world)
	var team := half_of(p.y)
	if team < 0 or (ruin_channels[team] as Array).is_empty():
		return Vector2.ZERO
	if not _in_ruin_channel(team, p.x, p.y):
		if not _in_ruin_channel(team, p.x - 1.0, p.y) and not _in_ruin_channel(team, p.x + 1.0, p.y):
			return Vector2.ZERO
	var here := Vector2i(int(floorf(p.x)), int(floorf(p.y)))
	var f := p - Vector2(here)
	var ahead := 1 if team == 1 else -1
	var out := 1 if p.x >= CROWN_COL else -1
	var crown := Vector2(CROWN_COL, _crown_row(team))
	var best := Vector2i.ZERO
	var best_d := INF
	# on a tie: toward the river, then outward
	for d in [Vector2i(0, ahead), Vector2i(out, 0), Vector2i(-out, 0), Vector2i(0, -ahead)]:
		var n: Vector2i = here + d
		if swim_tiles.has(n) or not arena.valid_tile(n) or crown.distance_to(Vector2(n) + Vector2(0.5, 0.5)) < 1.0:
			continue
		var edge: float
		if d.x != 0:
			edge = 1.0 - f.x if d.x > 0 else f.x
		else:
			edge = 1.0 - f.y if d.y > 0 else f.y
		if edge < best_d - 0.01:
			best = d
			best_d = edge
	if best == Vector2i.ZERO:
		return Vector2.ZERO
	return (arena.tile_center(float(best.x), float(best.y)) - arena.tile_center(0.0, 0.0)).normalized()


## How far a point out in the river is from the nearer bank, in tiles (0 out of
## the river or on a bridge): the closest a ground troop's middle can come.
func river_gap(world: Vector2) -> float:
	if arena.on_bridge_deck(world):
		return 0.0
	var y: float = _xy(world).y
	var top := float(arena.RIVER_TOP)
	var bottom := float(arena.RIVER_BOTTOM) + 1.0
	if y < top or y >= bottom:
		return 0.0
	return minf(y - top, bottom - y)


## Ground a water troop may be in (tile level: the swim grid).
func swim_ok(world: Vector2) -> bool:
	return swim_tiles.has(arena.tile_of(world))


## Whether a tile is water for a water troop.
func _tile_swims(t: Vector2i) -> bool:
	if not arena.valid_tile(t):
		return false
	var x := float(t.x) + 0.5
	var y := float(t.y) + 0.5
	var team := half_of(y)
	if team < 0:
		# the river, under the bridges too
		return true
	match String(style[team]):
		CHANNEL:
			return _in_channel(team, x, y)
		FLOOD:
			return not _on_island(team, x, y)
	return false


func _build() -> void:
	swim_tiles.clear()
	nearest_swim.clear()
	shore_dist.clear()
	_wet_near.clear()
	astar = AStarGrid2D.new()
	astar.region = Rect2i(0, 0, arena.GRID_W, arena.GRID_H)
	astar.cell_size = Vector2.ONE
	astar.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	astar.update()
	if not active:
		return
	var list: Array = []
	for row in arena.GRID_H:
		for col in arena.GRID_W:
			var t := Vector2i(col, row)
			var ok := _tile_swims(t)
			astar.set_point_solid(t, not ok)
			if ok:
				swim_tiles[t] = true
				list.append(t)
	for row in arena.GRID_H:
		for col in range(arena.col_min(row), arena.col_max(row) + 1):
			var t := Vector2i(col, row)
			var best: Vector2i = t
			var best_d := INF
			for s in list:
				var d := Vector2(s - t).length_squared()
				if d < best_d:
					best_d = d
					best = s
			nearest_swim[t] = best
			shore_dist[t] = sqrt(best_d)


# -------------------------------------------------------------------- swimming

## The nearest swim tile to a world point, on the board or off it
## (`nearest_swim` only has the board's own tiles).
func nearest_swim_tile(world: Vector2) -> Vector2i:
	var t: Vector2i = arena.tile_of(world)
	if swim_tiles.has(t):
		return t
	if nearest_swim.has(t) or swim_tiles.is_empty():
		return nearest_swim.get(t, t)
	return arena.tile_of(wet_point(world))


## How close (edge to edge, in tiles) a water troop of radius `r` can come to a
## body of radius `br` at `world`, staying in the water. Rough: a swimmer's
## middle can come to the edge of its tile.
func swim_gap(world: Vector2, br: float, r: float) -> float:
	var t: Vector2i = arena.tile_of(world)
	if swim_tiles.has(t):
		return 0.0
	var d: float = float(shore_dist.get(t, INF))
	return maxf(0.0, d - 0.5 - br - r)


## The closest a swimmer's middle can come to `world`: that point of water, a
## hair inside its tile's edge. Exact, where swim_gap is by the tile (which is
## half a tile out for a 2 x 2 building, sat on a corner between four).
func wet_point(world: Vector2) -> Vector2:
	if swim_tiles.is_empty() or swim_ok(world):
		return world
	var p := _xy(world)
	var cell := Vector2i(int(floorf(p.x)), int(floorf(p.y)))
	if not _wet_near.has(cell):
		_wet_near[cell] = _could_be_nearest(cell)
	var best := p
	var best_d := INF
	for s in _wet_near[cell]:
		var q := p.clamp(Vector2(s) + Vector2(WET_INSET, WET_INSET), Vector2(s) + Vector2(1.0 - WET_INSET, 1.0 - WET_INSET))
		var d := p.distance_squared_to(q)
		if d < best_d - 0.0001:
			best_d = d
			best = q
	return arena.tile_center(best.x, best.y)


## The swim tiles that can be nearest to some point of tile `cell`: none whose
## nearest is further than another's farthest. A handful, where all the water
## is hundreds (troops ask every tick, from a new spot each time).
func _could_be_nearest(cell: Vector2i) -> Array:
	var lows: Array = []
	var cap := INF
	for s in swim_tiles:
		var lo := Vector2(s - cell) + Vector2(WET_INSET, WET_INSET)
		var hi := Vector2(s - cell) + Vector2(1.0 - WET_INSET, 1.0 - WET_INSET)
		# from the unit square to that tile's: at the least, and at the most
		var near := Vector2(maxf(maxf(lo.x - 1.0, -hi.x), 0.0), maxf(maxf(lo.y - 1.0, -hi.y), 0.0))
		var far := Vector2(maxf(maxf(lo.x, 1.0 - hi.x), 0.0), maxf(maxf(lo.y, 1.0 - hi.y), 0.0))
		cap = minf(cap, far.length_squared())
		lows.append([s, near.length_squared()])
	var out: Array = []
	# in swim_tiles' order, which settles ties
	for l in lows:
		if float(l[1]) <= cap + 0.01:
			out.append(l[0])
	return out


const WET_INSET := 0.02


## Where a water troop at `from` heads next on its way to `goal`: through the
## water, to the swim tile nearest the goal. Stranded on land, it makes for the
## nearest water. `round_corners`: never a last leg across a corner of land (it
## would creep along the bank toward a goal at the water's edge).
func swim_point(from: Vector2, goal: Vector2, round_corners: bool = false) -> Vector2:
	var ft: Vector2i = arena.tile_of(from)
	if not swim_tiles.has(ft):
		var n := nearest_swim_tile(from)
		return arena.tile_center(float(n.x) + 0.5, float(n.y) + 0.5)
	var gt := nearest_swim_tile(goal)
	if gt == ft:
		return goal
	var path: Array[Vector2i] = astar.get_id_path(ft, gt)
	if path.size() < 2:
		return goal
	# cut corners: the farthest of the next few path tiles in a straight, wet line
	var pick: Vector2i = path[1]
	for k in range(2, mini(path.size(), 6)):
		var c: Vector2 = arena.tile_center(float(path[k].x) + 0.5, float(path[k].y) + 0.5)
		if _wet_line(from, c):
			pick = path[k]
		else:
			break
	if pick == gt and swim_tiles.has(arena.tile_of(goal)) and (not round_corners or _wet_line(from, goal)):
		return goal
	return arena.tile_center(float(pick.x) + 0.5, float(pick.y) + 0.5)


func _wet_line(a: Vector2, b: Vector2) -> bool:
	var n := int(ceilf(a.distance_to(b) / (float(arena.TILE) * 0.25)))
	for i in range(1, n + 1):
		if not swim_ok(a.lerp(b, float(i) / float(n))):
			return false
	return true


# ------------------------------------------------------------------- drawing

## World rects (screen space) for the water and the piers, for arena_draw.
func water_rects() -> Array:
	var out: Array = []
	for team in 2:
		match String(style[team]):
			FLOOD:
				# runs of rows with the same shape merged into one rect each
				var isl := _island_rows(team)
				var rows: Vector2 = Vector2(0.0, float(arena.RIVER_TOP)) if team == 1 else Vector2(float(arena.RIVER_BOTTOM) + 1.0, float(arena.GRID_H))
				var runs: Array = []
				for row in range(int(rows.x), int(rows.y)):
					var on_isl: bool = float(row) >= isl.x and float(row) < isl.y
					var key := "%d:%d:%s" % [arena.col_min(row), arena.col_max(row), str(on_isl)]
					if not runs.is_empty() and String(runs[-1][0]) == key:
						runs[-1][2] = row + 1
					else:
						runs.append([key, row, row + 1, on_isl])
				for run in runs:
					var y0 := float(run[1])
					var y1 := float(run[2])
					var c0 := float(arena.col_min(int(run[1])))
					var c1 := float(arena.col_max(int(run[1]))) + 1.0
					if bool(run[3]):
						out.append(_rect([c0, 2.0, y0, y1]))
						out.append(_rect([float(arena.GRID_W) - 2.0, c1, y0, y1]))
					else:
						out.append(_rect([c0, c1, y0, y1]))
	return out


## The channels for drawing: [screen rect, unit vector of the flow (toward
## the river), screen rect of the water down its middle].
func channel_draw() -> Array:
	var out: Array = []
	for team in 2:
		if style[team] != CHANNEL:
			continue
		for r in _channels(team):
			var mid := (float(r[0]) + float(r[1])) * 0.5
			var toward: float = float(arena.RIVER_TOP) if team == 1 else float(arena.RIVER_BOTTOM) + 1.0
			var flow: Vector2 = (arena.tile_center(mid, toward) - arena.tile_center(mid, _tower_row(team))).normalized()
			var inner: Array = [float(r[0]) + CHANNEL_STONE, float(r[1]) - CHANNEL_STONE, float(r[2]), float(r[3])]
			out.append([_rect(r), flow, _rect(inner)])
		out.append_array(_ruin_channel_draw(team))
	return out


## A ruin's channels for channel_draw: the water runs from the commander round
## the turn to the tower's old channel, each piece reaching into the next so
## the joins show no stone (nor the middle of the stem with both fallen).
func _ruin_channel_draw(team: int) -> Array:
	var out: Array = []
	var both: bool = (ruin_channels[team] as Array).size() > 1
	var s := CHANNEL_STONE
	for c in ruin_channels[team]:
		var left: bool = c["left"]
		var l: Array = c["leg"]
		var m: Array = c["stem"]
		var sx0: float = float(m[0]) + (0.0 if both and not left else s)
		var sx1: float = float(m[1]) - (0.0 if both and left else s)
		var ly0: float = float(l[2]) + s
		var ly1: float = float(l[3]) - s
		var leg_in: Array = [float(l[0]) - s, sx1, ly0, ly1] if left else [sx0, float(l[1]) + s, ly0, ly1]
		var stem_in: Array = [sx0, sx1, float(m[2]), ly1] if team == 1 else [sx0, sx1, ly0, float(m[3])]
		var origin: Vector2 = arena.tile_center(0.0, 0.0)
		var along: Vector2 = (arena.tile_center(-1.0 if left else 1.0, 0.0) - origin).normalized()
		var down: Vector2 = (arena.tile_center(0.0, 1.0 if team == 1 else -1.0) - origin).normalized()
		out.append([_rect(l), along, _rect(leg_in)])
		out.append([_rect(m), down, _rect(stem_in)])
	return out


## How much of each side of a channel's tile is stone edging (picture only:
## the whole tile is channel to walk and swim in).
const CHANNEL_STONE := 0.22


## The flooded halves' islands, screen rects (for the shallows drawn round them).
func island_rects() -> Array:
	var out: Array = []
	for team in 2:
		if style[team] == FLOOD:
			var isl := _island_rows(team)
			out.append(_rect([2.0, float(arena.GRID_W) - 2.0, isl.x, isl.y]))
	return out


func pier_rects() -> Array:
	var out: Array = []
	for team in 2:
		if style[team] == FLOOD:
			for r in _piers(team):
				out.append(_rect(r))
	return out


func _rect(r: Array) -> Rect2:
	var p0: Vector2 = arena.tile_center(float(r[0]), float(r[2]))
	var p1: Vector2 = arena.tile_center(float(r[1]), float(r[3]))
	return Rect2(Vector2(minf(p0.x, p1.x), minf(p0.y, p1.y)), (p1 - p0).abs())
