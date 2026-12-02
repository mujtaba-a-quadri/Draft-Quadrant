extends Node2D

## The Lich's last act (card_db "souls", NOTES §2): where he fell, the souls he
## banked fly out of his body to their places and stand up as skeletons.
## Up to `ring` (12) souls sit evenly on a circle `radius` tiles out. Past that
## the rest draw a pentagram inside it: first its five points, then down its
## lines from the points inward, until the last ones close the star at the
## middle of each line ("most", 52, is the full figure). The drawn lines only
## reach as far as souls have filled them. Belongs to the arena, like the
## Nekomancer's pentagram, so it plays out after his body is gone.
## No class_name: preloaded by unit.gd.

const FLY := 0.9          ## souls leaving his body, all on their way within this
const STAGGER := 0.35     ## the last soul leaves this long after the first
const HOLD := 0.35        ## the full figure glows this long before they rise
const FADE := 0.6
const STAR_IN := 0.8      ## the star's points sit at this fraction of the circle
const STEPS := 4          ## slots from a point to the middle of a line, middle included

var arena: Node
var team := 0
var unit_kind := ""
var slots: Array = []      ## board offsets from the centre, in the order they fill
var line_ends: Array = []  ## per line end (tip, other tip): how many steps are filled
var n_ring := 0
var radius_px := 0.0
var t := 0.0
var raised := false
var color := Color(0.6, 1.0, 0.7)


func setup(p_arena: Node, p_team: int, kind: String, at: Vector2, n: int, cfg: Dictionary) -> void:
	arena = p_arena
	team = p_team
	unit_kind = kind
	position = at
	color = arena.team_color(team)
	radius_px = float(cfg.get("radius", 2.4)) * float(arena.TILE)
	var ring := int(cfg.get("ring", 12))
	n = mini(n, int(cfg.get("most", ring + 40)))
	_lay_out(n, ring)
	# under the units (z 5), over the board
	z_index = 2


## The slots for n souls: the circle, then the pentagram.
func _lay_out(n: int, ring: int) -> void:
	slots.clear()
	if n <= ring:
		n_ring = n
		for i in n:
			slots.append(Vector2.from_angle(-PI * 0.5 + TAU * float(i) / float(n)) * radius_px)
		return
	n_ring = ring
	for i in ring:
		slots.append(Vector2.from_angle(-PI * 0.5 + TAU * float(i) / float(ring)) * radius_px)
	var left := n - ring
	var tips := _tips()
	# the five points
	for k in 5:
		if left <= 0:
			break
		slots.append(tips[k])
		left -= 1
	# each point has two lines out of it: step down both, a step at a time
	line_ends.clear()
	for k in 5:
		line_ends.append([k, (k + 2) % 5, 0])
		line_ends.append([k, (k + 3) % 5, 0])
	if left <= 0:
		return
	for j in range(1, STEPS):
		for e in line_ends:
			if left <= 0:
				return
			var a: Vector2 = tips[int(e[0])]
			var b: Vector2 = tips[int(e[1])]
			slots.append(a.lerp(b, 0.5 * float(j) / float(STEPS)))
			e[2] = j
			left -= 1
	# the middle of each line closes it
	for k in 5:
		if left <= 0:
			return
		var a2: Vector2 = tips[k]
		var b2: Vector2 = tips[(k + 2) % 5]
		slots.append(a2.lerp(b2, 0.5))
		for e in line_ends:
			if (int(e[0]) == k and int(e[1]) == (k + 2) % 5) or (int(e[0]) == (k + 2) % 5 and int(e[1]) == k):
				e[2] = STEPS
		left -= 1


func _tips() -> Array:
	var out: Array = []
	for k in 5:
		out.append(Vector2.from_angle(-PI * 0.5 + TAU * float(k) / 5.0) * radius_px * STAR_IN)
	return out


func _leave_at(i: int) -> float:
	if slots.size() <= 1:
		return 0.0
	return STAGGER * float(i) / float(slots.size() - 1)


func _physics_process(delta: float) -> void:
	t += delta
	var rise_at := FLY + HOLD
	if not raised and t >= rise_at - 0.0001:
		raised = true
		if not arena.match_over:
			for off in slots:
				var spot: Vector2 = position + (off as Vector2)
				# off the board or under a building: pulled back toward the middle
				for i in 6:
					var tl: Vector2i = arena.tile_of(spot)
					if arena.valid_tile(tl) and arena.building_at(tl) == null:
						break
					spot = spot.lerp(position, 0.35)
				var u: Node = arena.spawn_troop(unit_kind, team, spot, true)
				if u != null and is_instance_valid(u):
					u.position = spot
					u.rises = true
	if t >= rise_at + FADE:
		queue_free()
	queue_redraw()


func _draw() -> void:
	var rise_at := FLY + HOLD
	var a := 1.0
	if t > rise_at:
		a = 1.0 - clampf((t - rise_at) / FADE, 0.0, 1.0)
	var grow: float = clampf(t / FLY, 0.0, 1.0)
	var lc: Color = color.lightened(0.6)
	var line := Color(lc.r, lc.g, lc.b, 0.9 * a)
	var soft := Color(lc.r, lc.g, lc.b, 0.5 * a)
	# a dark ground-glow so the figure reads on any tile, then the circle,
	# drawn round as the souls go out
	draw_circle(Vector2.ZERO, radius_px * 1.08, Color(0.04, 0.03, 0.07, 0.3 * a * grow))
	draw_circle(Vector2.ZERO, radius_px * 1.08, Color(color.r, color.g, color.b, 0.12 * a * grow))
	draw_arc(Vector2.ZERO, radius_px, -PI * 0.5, -PI * 0.5 + TAU * ease(grow, 0.6), 64, line, 3.0, true)
	if slots.size() > n_ring:
		draw_arc(Vector2.ZERO, radius_px * STAR_IN, -PI * 0.5, -PI * 0.5 - TAU * ease(grow, 0.6), 56, soft, 1.6, true)
		# each line of the star as far down as its souls have filled it
		var tips := _tips()
		var step := 0.5 / float(STEPS)
		for e in line_ends:
			var a0: Vector2 = tips[int(e[0])]
			var b0: Vector2 = tips[int(e[1])]
			var filled := int(e[2])
			var reach_f: float = 0.5 if filled >= STEPS else (float(filled) + 0.45) * step
			draw_line(a0, a0.lerp(b0, reach_f * ease(grow, 0.6)), line, 3.2, true)
	# the souls: on their way out until they land, then hanging over their spot
	for i in slots.size():
		var leave := _leave_at(i)
		var f: float = clampf((t - leave) / maxf(0.05, FLY - STAGGER), 0.0, 1.0)
		if t < leave:
			continue
		var to: Vector2 = slots[i]
		var at: Vector2 = Vector2.ZERO.lerp(to, ease(f, 0.5)) + Vector2(0.0, -sin(f * PI) * radius_px * 0.35)
		var r: float = float(arena.TILE) * (0.16 if f < 1.0 else 0.2)
		if t > rise_at:
			# going into the body that stands up under it
			r *= a
		if r > 0.5:
			DDArt.soul_wisp(self, at, r, t * 3.0 + float(i))
	# the flash as they rise
	if t > rise_at - 0.1 and t < rise_at + FADE:
		var ff: float = clampf((t - rise_at + 0.1) / (FADE + 0.1), 0.0, 1.0)
		draw_circle(Vector2.ZERO, radius_px * (0.5 + 0.7 * ff), Color(1.0, 1.0, 1.0, 0.25 * (1.0 - ff)))
