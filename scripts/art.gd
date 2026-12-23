class_name DDArt
extends RefCounted

## Flat, cartoonish, outlined art. Every creature/tower is drawn procedurally so
## the project stays asset-free while keeping a consistent Adventure Time /
## Hollow Knight silhouette language.

const OUTLINE := Color(0.11, 0.09, 0.14)
const OUTLINE_W := 2.4

const INK := Color(0.16, 0.13, 0.2)

## Outline ink is draw state: the creature and tower entry points set it to the
## drawing team's colour for the length of one draw and restore it, so chrome
## (coins, card faces, UI) keeps the neutral outline.
static var ink := OUTLINE
## Draw without outlines: shapes skip their ink edge. Set around a unit drawn
## small inside another card's art (the summon coin, the card badge), where the
## outlines would swamp it. Ink strokes that are the body itself (legs,
## antennae) still draw.
static var bare := false


static func circle(ci: CanvasItem, c: Vector2, r: float, fill: Color, w: float = OUTLINE_W) -> void:
	ci.draw_circle(c, r, fill)
	if w > 0.0 and not bare:
		ci.draw_arc(c, r, 0.0, TAU, 48, ink, w, true)


static func ellipse(ci: CanvasItem, c: Vector2, rx: float, ry: float, fill: Color, w: float = OUTLINE_W) -> void:
	var pts := PackedVector2Array()
	for i in 32:
		var a := TAU * float(i) / 32.0
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	poly(ci, pts, fill, w)


static func poly(ci: CanvasItem, pts: PackedVector2Array, fill: Color, w: float = OUTLINE_W) -> void:
	ci.draw_colored_polygon(pts, fill)
	if w > 0.0 and not bare:
		var loop := pts.duplicate()
		loop.append(pts[0])
		ci.draw_polyline(loop, ink, w, true)


static func rect_outlined(ci: CanvasItem, r: Rect2, fill: Color, w: float = OUTLINE_W) -> void:
	ci.draw_rect(r, fill, true)
	if w > 0.0 and not bare:
		ci.draw_rect(r, ink, false, w)


static func coin(ci: CanvasItem, c: Vector2, r: float) -> void:
	circle(ci, c, r, Color(0.98, 0.79, 0.26))
	ci.draw_arc(c, r * 0.55, 0.0, TAU, 24, Color(0.85, 0.6, 0.15), 1.6, true)


## The lizard rifleman in a team's ink (the board; the card sets `ink` itself).
static func lizard_rifle(ci: CanvasItem, r: float, t: float, facing: float, kick: float, ink_col: Color) -> void:
	ink = ink_col
	_lizard(ci, r, t, facing, kick)
	ink = OUTLINE


## r is the drawing radius in pixels; t is a shared animation clock.
static func creature(ci: CanvasItem, kind: String, r: float, facing: float, t: float, hurt: float = 0.0, phase2: bool = false, ink_col: Color = OUTLINE, fly: bool = false) -> void:
	ink = ink_col
	match kind:
		"snowman":
			_snowman(ci, r, t)
		"ovomachine":
			_ovomachine(ci, r, t)
		"snowball":
			_snowball(ci, r, t)
		"slate":
			_slate(ci, r, t, facing)
		"alchemist":
			_alchemist(ci, r, t, facing, phase2)
		"idol":
			_idol(ci, r, t)
		"hero":
			_hero(ci, r, t, facing)
		"fu":
			_fu(ci, r, t, facing)
		"zombie":
			_zombie(ci, r, t, facing)
		"hedgehog":
			hedgehog(ci, r, facing, t, false, ink_col)
		"obsidian":
			whelp(ci, r, facing, t, false, false, ink_col)
		"wu":
			bonobo(ci, r, facing, t, {"staff": 1.0}, ink_col)
		"magma":
			whelp(ci, r, facing, t, false, true, ink_col)
		"neko":
			nekomancer(ci, r, facing, t, {}, ink_col)
		"ratbones":
			ratbones(ci, r, facing, t, ink_col)
		"raptorbones":
			raptorbones(ci, r, facing, t, ink_col)
		"gilgamesh":
			gilgamesh(ci, r, facing, t, {}, ink_col)
		"enkidu":
			enkidu(ci, r, facing, t, {}, ink_col)
		"mantis":
			mantis(ci, r, facing, t, {}, ink_col)
		"mantisf":
			mantis(ci, r, facing, t, {"female": true}, ink_col)
		"dominion_puissance":
			dominion_banner(ci, r, t, "puissance")
		"dominion_armor":
			dominion_banner(ci, r, t, "armor")
		"parasite1":
			parasite(ci, r, facing, t, 1, ink_col)
		"parasite2":
			parasite(ci, r, facing, t, 2, ink_col)
		"parasite3":
			parasite(ci, r, facing, t, 3, ink_col)
		"parasite4":
			parasite(ci, r, facing, t, 4, ink_col)
		"elf":
			elf_archer(ci, r, facing, t, 0.0, ink_col)
		"archibald":
			archibald(ci, r, facing, t, 0.0, ink_col)
		"lich":
			lich(ci, r, facing, t, false, ink_col)
		"ammit":
			# long and low: a size up so she fills the card's art box
			ammit(ci, r * 1.2, facing, t, {}, ink_col)
		"beetle":
			bombardier(ci, r * 1.15, facing, t, {}, ink_col)
		"culverin":
			culverin_goblin(ci, r * 0.95, facing, t, {}, ink_col)
		"mantisshrimp":
			mantis_shrimp(ci, r * 1.1, facing, t, {}, ink_col)
		"groupers":
			grouper(ci, r, facing, t, {}, ink_col)
		"scuba":
			scuba(ci, r * 0.95, facing, t, {}, ink_col)
		"bugssassin":
			bugssassin(ci, r, facing, t, {}, ink_col)
		"rolypoly":
			roly_poly(ci, r, facing, t, {}, ink_col)
		"hallucigenia":
			# long and low: a size up so it fills the card's art box
			hallucigenia(ci, r * 1.15, facing, t, {}, ink_col)
		"dolphin":
			# mid-jump, as it is known
			dolphin(ci, r * 0.95, facing, t, {"air": 0.28, "charge": 1.0}, ink_col)
		"nessie":
			# humps to snout she is long: a size down to keep her in the art box
			nessie(ci, r * 0.85, facing, t, {}, ink_col)
		"shrimp":
			# long and low: a size up so it fills the card's art box
			pistol_shrimp(ci, r * 1.25, facing, t, {}, ink_col)
		"militia":
			militia(ci, r, facing, t, 0.0, ink_col)
		"brawler":
			lizard_brawler(ci, r, facing, t, 0.0, ink_col)
		"ballista":
			# centred on the whole picture (engine and operator) for the card art
			ballista(ci, r * 0.85, facing, t, {"draw": 1.0, "shift": 0.45}, ink_col)
		"frog":
			dart_frog(ci, r, facing, t, 0.0, ink_col)
		"phalanx":
			spartan(ci, r, facing, t, {"shield": 1}, ink_col)
		"wolves":
			wolf(ci, r, facing, t, {}, ink_col)
		"meerkats":
			meerkat(ci, r, facing, t, false, ink_col)
		"rodents", "rat":
			rodent(ci, r, facing, t, false, ink_col)
		"drake":
			drake(ci, r, facing, t, {"fly": true}, ink_col)
		"mouse":
			rodent(ci, r * 0.8, facing, t, true, ink_col)
		"ant":
			ant(ci, r, facing, t, ink_col)
		"goatrider":
			goat_rider(ci, r, facing, t, {}, ink_col)
		"valkyrie":
			valkyrie(ci, r, facing, t, {"charge": 1.0}, ink_col)
		"anthill":
			anthill(ci, r, t, ink_col)
		"chicken":
			_chicken(ci, r, t, facing, fly)
		"penny":
			_penny(ci, r, t, facing)
		"pen":
			_pen(ci, r, t, facing)
		"troll":
			troll(ci, r, facing, t, 0.45, ink_col)
		"moose":
			moose(ci, r, facing, t, {}, ink_col)
		"laniakea":
			laniakea(ci, r, facing, t, 0, ink_col)
		"femme":
			femme(ci, r, facing, t, 0, ink_col)
		"shiesty":
			shiesty(ci, r, facing, t, ink_col)
		"spiderling":
			_spiderling(ci, r, t, facing)
		"spideregg":
			_spideregg(ci, r, t)
		"spider":
			spider_boss(ci, r, t, {}, ink_col)
		"kraken":
			kraken_head(ci, r * 0.7, t, {"mouth": 0.4}, ink_col)
		"krakenarm":
			kraken_arm(ci, Vector2(-r * 0.3, r * 0.8), Vector2(r * 0.3, r * 0.6), r * 1.1, r * 0.7,
				Vector2(0.8, 0.6), r * 1.5, Color(0.2, 0.36, 0.78), t, 0.0, 1.0, ink_col)
		"aphid":
			_aphid(ci, r, t, facing)
		"lizard":
			_lizard(ci, r, t, facing)
		"warren":
			_warren(ci, r, t)
		"boulder":
			_boulder(ci, r, t)
		"fireball":
			_fireball(ci, r, t)
		"firebolt":
			_firebolt(ci, r, t)
		_:
			circle(ci, Vector2.ZERO, r, Color.MAGENTA)
	if hurt > 0.0:
		ci.draw_circle(Vector2.ZERO, r * 1.15, Color(1, 1, 1, clampf(hurt, 0.0, 0.55)))
	ink = OUTLINE


## In-Ovo Machine: a squat industrial hatchery. Steel body, riveted plates, a
## chimney leaking smoke and an egg glowing in the inspection window.
## Snowball: a packed ball of snow for the card and the deploy ghost.
static func _snowball(ci: CanvasItem, r: float, t: float) -> void:
	var spin := t * 1.6
	ci.draw_circle(Vector2.ZERO, r, Color(0.9, 0.95, 1.0))
	ci.draw_circle(Vector2(-r * 0.26, -r * 0.28), r * 0.5, Color(1.0, 1.0, 1.0, 0.9))
	ci.draw_arc(Vector2.ZERO, r, 0.0, TAU, 32, ink, r * 0.09, true)
	for i in 5:
		var a := spin + float(i) * TAU / 5.0
		ci.draw_circle(Vector2(cos(a), sin(a)) * r * 0.58, r * 0.12, Color(0.66, 0.82, 1.0, 0.9))
	for i in 3:
		var b := -spin + float(i) * 2.1
		ci.draw_line(Vector2(cos(b) * r * 0.72, sin(b) * r * 0.72),
			Vector2(cos(b + 0.5) * r * 0.94, sin(b + 0.5) * r * 0.94), Color(0.55, 0.72, 0.95, 0.6), r * 0.07, true)


static func _ovomachine(ci: CanvasItem, r: float, t: float) -> void:
	var steel := Color(0.53, 0.57, 0.62)
	var steel_dark := Color(0.33, 0.36, 0.42)
	var rust := Color(0.64, 0.44, 0.3)
	var glow := Color(0.99, 0.74, 0.28)
	var pulse := 0.5 + 0.5 * sin(t * 2.4)
	for i in 4:
		var f := fmod(t * 0.32 + float(i) * 0.25, 1.0)
		var sx := -r * 0.6 - f * r * 0.55 + sin(t * 1.7 + float(i) * 1.1) * r * 0.12
		var sy := -r * 1.25 - f * r * 1.15
		ci.draw_circle(Vector2(sx, sy), r * (0.16 + f * 0.36), Color(0.84, 0.86, 0.9, 0.48 * (1.0 - f)))
	ci.draw_rect(Rect2(-r * 1.0, r * 0.62, r * 2.0, r * 0.24), steel_dark)
	ci.draw_rect(Rect2(-r * 1.0, r * 0.62, r * 2.0, r * 0.24), ink, false, 1.8)
	ci.draw_rect(Rect2(-r * 0.94, -r * 0.82, r * 1.88, r * 1.46), steel)
	ci.draw_rect(Rect2(-r * 0.94, -r * 0.82, r * 1.88, r * 1.46), ink, false, 2.4)
	ci.draw_rect(Rect2(-r * 1.04, -r * 1.02, r * 2.08, r * 0.26), steel_dark)
	ci.draw_rect(Rect2(-r * 1.04, -r * 1.02, r * 2.08, r * 0.26), ink, false, 2.0)
	ci.draw_rect(Rect2(-r * 0.82, -r * 1.36, r * 0.36, r * 0.4), rust)
	ci.draw_rect(Rect2(-r * 0.82, -r * 1.36, r * 0.36, r * 0.4), ink, false, 2.0)
	ci.draw_rect(Rect2(-r * 0.88, -r * 1.42, r * 0.48, r * 0.12), steel_dark)
	ci.draw_circle(Vector2(r * 0.16, -r * 0.16), r * 0.44, Color(0.13, 0.14, 0.17))
	ellipse(ci, Vector2(r * 0.16, -r * 0.12), r * 0.21, r * 0.27,
		Color(0.99, 0.87, 0.55).lerp(glow, pulse), 0.0)
	ci.draw_arc(Vector2(r * 0.16, -r * 0.16), r * 0.44, 0.0, TAU, 24, ink, 2.2, true)
	ci.draw_arc(Vector2(r * 0.16, -r * 0.16), r * 0.44, -0.7, 0.9, 12,
		Color(glow.r, glow.g, glow.b, 0.35), 2.0, true)
	ci.draw_rect(Rect2(r * 0.5, r * 0.12, r * 0.42, r * 0.48), Color(0.16, 0.15, 0.19))
	ci.draw_rect(Rect2(-r * 0.92, r * 0.12, r * 0.42, r * 0.48), Color(0.16, 0.15, 0.19))
	for i in 4:
		var y := r * 0.16 + float(i) * r * 0.11
		ci.draw_line(Vector2(-r * 0.9, y), Vector2(-r * 0.52, y), Color(0.4, 0.42, 0.46), 1.4, true)
		ci.draw_line(Vector2(r * 0.52, y), Vector2(r * 0.9, y), Color(0.4, 0.42, 0.46), 1.4, true)
	for i in 6:
		var x := -r * 0.95 + float(i) * r * 0.32
		ci.draw_line(Vector2(x, r * 0.64), Vector2(x + r * 0.15, r * 0.86), Color(0.96, 0.79, 0.26), r * 0.11, true)
	for i in 4:
		var rx := -r * 0.8 + float(i) * r * 0.52
		ci.draw_circle(Vector2(rx, -r * 0.68), r * 0.06, steel_dark)
		ci.draw_circle(Vector2(rx, r * 0.5), r * 0.06, steel_dark)


static func _snowman(ci: CanvasItem, r: float, t: float) -> void:
	var bob := sin(t * 2.0) * r * 0.05
	var body := Color(0.93, 0.97, 1.0)
	var shade := Color(0.72, 0.84, 0.95)
	# arms — unit detail, drawn in the neutral ink so only outlines take the team colour
	ci.draw_line(Vector2(-r * 0.55, -r * 0.1), Vector2(-r * 1.35, -r * 0.65), OUTLINE, 2.0, true)
	ci.draw_line(Vector2(r * 0.55, -r * 0.1), Vector2(r * 1.35, -r * 0.5), OUTLINE, 2.0, true)
	ellipse(ci, Vector2(0, r * 0.45 + bob), r * 0.78, r * 0.72, body)
	circle(ci, Vector2(0, -r * 0.55 + bob), r * 0.52, body)
	# coal buttons
	for i in 3:
		ci.draw_circle(Vector2(0, r * (0.15 + float(i) * 0.28) + bob), r * 0.07, INK)
	# face
	ci.draw_circle(Vector2(-r * 0.18, -r * 0.62 + bob), r * 0.07, INK)
	ci.draw_circle(Vector2(r * 0.18, -r * 0.62 + bob), r * 0.07, INK)
	poly(ci, PackedVector2Array([
		Vector2(0, -r * 0.45 + bob),
		Vector2(r * 0.62, -r * 0.38 + bob),
		Vector2(0, -r * 0.3 + bob)]), Color(0.98, 0.55, 0.18), 1.6)
	ci.draw_circle(Vector2(-r * 0.35, -r * 0.25 + bob), r * 0.16, Color(shade, 0.6))


static func _slate(ci: CanvasItem, r: float, t: float, facing: float) -> void:
	var wob := sin(t * 3.0) * r * 0.03
	var base := Color(0.62, 0.44, 0.86)
	var ring1 := Color(0.85, 0.68, 0.98)
	var ring2 := Color(0.52, 0.3, 0.74)
	ellipse(ci, Vector2(0, wob), r * 0.98, r * 0.9, base)
	ci.draw_arc(Vector2(0, wob), r * 0.74, 0.0, TAU, 40, ring1, r * 0.16, true)
	ci.draw_arc(Vector2(0, wob), r * 0.52, 0.0, TAU, 36, ring2, r * 0.14, true)
	ci.draw_arc(Vector2(0, wob), r * 0.3, 0.0, TAU, 28, ring1, r * 0.1, true)
	# sleepy candy face
	ci.draw_circle(Vector2(-r * 0.26 * facing, -r * 0.12 + wob), r * 0.09, INK)
	ci.draw_circle(Vector2(r * 0.1 * facing, -r * 0.12 + wob), r * 0.09, INK)
	ci.draw_arc(Vector2(r * 0.02 * facing, r * 0.12 + wob), r * 0.18, 0.2, PI - 0.2, 16, INK, 1.8, true)
	ci.draw_circle(Vector2(-r * 0.5, -r * 0.45 + wob), r * 0.14, Color(1, 1, 1, 0.55))


static func _alchemist(ci: CanvasItem, r: float, t: float, facing: float, phase2: bool) -> void:
	var bob := sin(t * 5.0) * r * 0.06
	var skin := Color(0.45, 0.78, 0.36) if not phase2 else Color(0.62, 0.86, 0.34)
	var dark := Color(0.24, 0.52, 0.24) if not phase2 else Color(0.3, 0.62, 0.2)
	# ears
	poly(ci, PackedVector2Array([
		Vector2(-r * 0.8, -r * 0.45 + bob), Vector2(-r * 1.5, -r * 0.85 + bob), Vector2(-r * 0.75, -r * 0.9 + bob)]), skin, 1.8)
	poly(ci, PackedVector2Array([
		Vector2(r * 0.8, -r * 0.5 + bob), Vector2(r * 1.5, -r * 0.95 + bob), Vector2(r * 0.72, -r * 0.95 + bob)]), skin, 1.8)
	# body
	ellipse(ci, Vector2(0, r * 0.3 + bob), r * 0.62, r * 0.72, dark)
	# head
	circle(ci, Vector2(0, -r * 0.35 + bob), r * 0.55, skin)
	# long nose
	poly(ci, PackedVector2Array([
		Vector2(r * 0.1 * facing, -r * 0.4 + bob),
		Vector2(r * 1.05 * facing, -r * 0.22 + bob),
		Vector2(r * 0.12 * facing, -r * 0.12 + bob)]), Color(0.3, 0.62, 0.26), 1.6)
	# eyes
	var eye := Color(0.9, 0.15, 0.15) if phase2 else INK
	ci.draw_circle(Vector2(-r * 0.22, -r * 0.5 + bob), r * 0.1, eye)
	ci.draw_circle(Vector2(r * 0.18, -r * 0.52 + bob), r * 0.1, eye)
	# potion flask in hand
	var fx := r * 0.72 * facing
	circle(ci, Vector2(fx, r * 0.18 + bob), r * 0.22, Color(0.35, 0.85, 0.75), 1.8)
	ci.draw_line(Vector2(fx, -r * 0.02 + bob), Vector2(fx, -r * 0.16 + bob), OUTLINE, 2.0, true)


static func _idol(ci: CanvasItem, r: float, t: float) -> void:
	var glow := 0.55 + sin(t * 3.4) * 0.12
	var gold := Color(0.98, 0.78, 0.3)
	var dark := Color(0.72, 0.52, 0.12)
	ci.draw_circle(Vector2(0, 0), r * 1.45, Color(0.98, 0.85, 0.4, 0.12 * glow))
	poly(ci, PackedVector2Array([
		Vector2(-r * 0.55, r * 0.95), Vector2(r * 0.55, r * 0.95),
		Vector2(r * 0.85, -r * 0.25), Vector2(-r * 0.85, -r * 0.25)]), gold)
	poly(ci, PackedVector2Array([
		Vector2(-r * 0.55, r * 0.95), Vector2(r * 0.55, r * 0.95),
		Vector2(r * 0.42, r * 0.4), Vector2(-r * 0.42, r * 0.4)]), dark, 1.6)
	circle(ci, Vector2(0, -r * 0.65), r * 0.5, gold)
	ci.draw_circle(Vector2(-r * 0.18, -r * 0.7), r * 0.1, Color(0.2, 0.55, 0.9))
	ci.draw_circle(Vector2(r * 0.18, -r * 0.7), r * 0.1, Color(0.2, 0.55, 0.9))
	ci.draw_arc(Vector2(0, -r * 0.62), r * 0.3, PI, TAU, 16, Color(0.14, 0.4, 0.7), 1.8, true)
	# halo crown
	ci.draw_arc(Vector2(0, -r * 1.05), r * 0.45, 0.0, TAU, 24, Color(1, 0.92, 0.55), r * 0.09, true)


static func _boulder(ci: CanvasItem, r: float, t: float) -> void:
	var rock := Color(0.55, 0.55, 0.6)
	circle(ci, Vector2.ZERO, r, rock)
	for i in 4:
		var a := t * 6.0 + float(i) * 1.9
		ci.draw_circle(Vector2(cos(a), sin(a)) * r * 0.45, r * 0.13, Color(0.42, 0.42, 0.48))
	ci.draw_arc(Vector2.ZERO, r * 0.78, -2.2, -0.6, 18, Color(0.72, 0.72, 0.78), r * 0.12, true)


static func _fireball(ci: CanvasItem, r: float, t: float) -> void:
	var pulse := 1.0 + sin(t * 18.0) * 0.08
	ci.draw_circle(Vector2.ZERO, r * 1.5 * pulse, Color(1.0, 0.45, 0.1, 0.22))
	circle(ci, Vector2.ZERO, r * pulse, Color(1.0, 0.55, 0.12))
	ci.draw_circle(Vector2.ZERO, r * 0.6 * pulse, Color(1.0, 0.85, 0.35))
	ci.draw_circle(Vector2(-r * 0.25, -r * 0.25), r * 0.16, Color(1, 1, 0.9))


static func _firebolt(ci: CanvasItem, r: float, t: float) -> void:
	var pulse := 1.0 + sin(t * 26.0) * 0.12
	ci.draw_circle(Vector2.ZERO, r * 1.3 * pulse, Color(1.0, 0.7, 0.2, 0.2))
	var pts := PackedVector2Array([
		Vector2(-r * 0.9, 0), Vector2(0, -r * 0.55), Vector2(r * 0.9, 0), Vector2(0, r * 0.55)])
	poly(ci, pts, Color(1.0, 0.78, 0.28), 1.8)
	ci.draw_circle(Vector2.ZERO, r * 0.28, Color(1, 1, 0.92))


static func _hero(ci: CanvasItem, r: float, t: float, facing: float) -> void:
	var bob := sin(t * 4.0) * r * 0.05
	var steel := Color(0.74, 0.77, 0.86)
	var dark := Color(0.3, 0.32, 0.44)
	var cape := Color(0.85, 0.3, 0.32)
	poly(ci, PackedVector2Array([
		Vector2(-r * 0.45 * facing, -r * 0.35 + bob), Vector2(-r * 1.2 * facing, r * 0.75 + bob),
		Vector2(-r * 0.15 * facing, r * 0.5 + bob)]), cape, 1.8)
	ellipse(ci, Vector2(0, r * 0.2 + bob), r * 0.5, r * 0.6, steel)
	circle(ci, Vector2(-r * 0.62 * facing, r * 0.16 + bob), r * 0.3, Color(0.88, 0.72, 0.34))
	ci.draw_line(Vector2(r * 0.45 * facing, r * 0.5 + bob), Vector2(r * 0.82 * facing, -r * 0.6 + bob), Color(0.93, 0.95, 1.0), 3.0, true)
	circle(ci, Vector2(0, -r * 0.45 + bob), r * 0.42, steel)
	ci.draw_rect(Rect2(-r * 0.28, -r * 0.5 + bob, r * 0.56, r * 0.13), dark, true)
	poly(ci, PackedVector2Array([
		Vector2(0, -r * 0.85 + bob), Vector2(r * 0.28 * facing, -r * 1.2 + bob),
		Vector2(-r * 0.06, -r * 1.02 + bob)]), cape, 1.4)


static func dragon(ci: CanvasItem, r: float, facing: float, t: float, flying: bool, hurt: float = 0.0, ink_col: Color = OUTLINE) -> void:
	ink = ink_col
	var f := facing if absf(facing) > 0.01 else 1.0
	var skin := Color(0.3, 0.66, 0.38)
	var skin_dark := Color(0.16, 0.42, 0.24)
	var belly := Color(0.74, 0.54, 0.4)
	var horn := Color(0.88, 0.8, 0.56)
	var wing := Color(0.64, 0.17, 0.28)
	var wing_dark := Color(0.4, 0.09, 0.18)
	var glow := Color(0.66, 1.0, 0.3)
	var flap := sin(t * 5.0) * 0.18
	# --- wings: strapped down when chained, thrown wide in the air -----------
	if flying:
		for s in [-1.0, 1.0]:
			var root := Vector2(s * r * 0.35, -r * 0.5)
			var tip := Vector2(s * r * (1.8 + 0.25 * flap), -r * (1.15 + flap))
			poly(ci, PackedVector2Array([root, tip, Vector2(s * r * 1.25, -r * 0.1), Vector2(s * r * 0.6, -r * 0.2)]),
				wing, 2.0)
			ci.draw_line(root, tip, wing_dark, 2.5, true)
			ci.draw_line(tip, Vector2(s * r * 1.25, -r * 0.1), wing_dark, 2.0, true)
	else:
		for s in [-1.0, 1.0]:
			# a folded wing standing off the shoulder: tall, narrow, scalloped edge
			poly(ci, PackedVector2Array([
				Vector2(s * r * 0.28, -r * 0.78), Vector2(s * r * 1.05, -r * 0.62),
				Vector2(s * r * 1.32, -r * 0.05), Vector2(s * r * 1.02, r * 0.28),
				Vector2(s * r * 0.62, r * 0.05), Vector2(s * r * 0.42, -r * 0.3)]), wing, 2.0)
			ci.draw_line(Vector2(s * r * 0.28, -r * 0.78), Vector2(s * r * 1.32, -r * 0.05), wing_dark, 2.2)
	# --- tail and legs ------------------------------------------------------
	var tail := PackedVector2Array()
	for i in 6:
		var q := float(i) / 5.0
		tail.append(Vector2(-r * (0.55 + q * 1.35) * f,
			r * (0.55 - 0.28 * sin(q * PI)) + r * 0.12 * sin(t * 3.0 + q * 2.2)))
	ci.draw_polyline(tail, skin_dark, r * 0.42, true)
	ci.draw_circle(tail[tail.size() - 1], r * 0.2, skin_dark)
	ci.draw_line(Vector2(-r * 0.34, r * 0.65), Vector2(-r * 0.46, r * 1.2), skin_dark, r * 0.36, true)
	ci.draw_line(Vector2(r * 0.3, r * 0.65), Vector2(r * 0.42, r * 1.2), skin_dark, r * 0.36, true)
	# --- torso, belly plates, back ridge ------------------------------------
	ellipse(ci, Vector2(0, r * 0.05), r * 1.02, r * 0.86, skin)
	ellipse(ci, Vector2(r * 0.14 * f, r * 0.34), r * 0.6, r * 0.48, belly, 0.0)
	for i in 3:
		ci.draw_line(Vector2(r * (-0.32 + 0.04 * float(i)) * f, r * (0.16 + float(i) * 0.2)),
			Vector2(r * (0.42 - 0.02 * float(i)) * f, r * (0.2 + float(i) * 0.2)),
			Color(0.5, 0.34, 0.24, 0.75), 1.6, true)
	for i in 4:
		var sx := -r * (0.12 + float(i) * 0.22) * f
		var sy := -r * (0.72 - float(i) * 0.13)
		poly(ci, PackedVector2Array([Vector2(sx, sy), Vector2(sx - r * 0.08 * f, sy - r * 0.32),
			Vector2(sx + r * 0.17 * f, sy - r * 0.02)]), horn, 1.3)
	# --- arms: shoulders and fists. never chained ---------------------------
	for s in [1.0, -1.0]:
		var shoulder := Vector2(s * r * 0.74 * f, -r * 0.28)
		ci.draw_line(shoulder, shoulder + Vector2(s * r * 0.26 * f, r * 0.6), skin, r * 0.46, true)
		var fist := shoulder + Vector2(s * r * 0.3 * f, r * 0.74)
		ci.draw_circle(fist, r * 0.36, skin)
		ci.draw_arc(fist, r * 0.36, 0.0, TAU, 18, ink, 2.0, true)
		for k in 3:
			ci.draw_line(fist + Vector2(s * r * 0.12 * f, r * 0.16), fist + Vector2(s * r * (0.26 + 0.09 * float(k)) * f, r * 0.46),
				horn, 2.2, true)
	# --- head: horns, glowing eyes, burning maw -----------------------------
	var head := Vector2(r * 0.34 * f, -r * 0.82)
	ellipse(ci, head, r * 0.62, r * 0.54, skin)
	ci.draw_line(head + Vector2(-r * 0.4 * f, -r * 0.18), head + Vector2(r * 0.44 * f, -r * 0.24), skin_dark, r * 0.15, true)
	ci.draw_circle(head + Vector2(r * 0.02 * f, -r * 0.02), r * 0.11, Color(0.1, 0.26, 0.08))
	ci.draw_circle(head + Vector2(r * 0.02 * f, -r * 0.02), r * 0.075, glow)
	ci.draw_circle(head + Vector2(r * 0.32 * f, -r * 0.02), r * 0.085, glow)
	for s in [-1.0, 1.0]:
		var base_pt := head + Vector2(s * r * 0.32, -r * 0.28)
		var curve := PackedVector2Array()
		for i in 5:
			var q := float(i) / 4.0
			curve.append(base_pt + Vector2(s * r * (0.06 + 0.72 * q * q), -r * (0.5 * q + 0.55 * q * q)))
		ci.draw_polyline(curve, horn, r * 0.24, true)
		ci.draw_polyline(curve, Color(1, 1, 1, 0.3), r * 0.09, true)
	var maw := head + Vector2(r * 0.44 * f, r * 0.28)
	ellipse(ci, maw, r * 0.26, r * 0.16, Color(0.09, 0.2, 0.07), 0.0)
	ci.draw_circle(maw + Vector2(r * 0.05 * f, 0.0), r * 0.11, glow)
	for k in 3:
		ci.draw_line(maw + Vector2(r * (-0.15 + 0.13 * float(k)) * f, -r * 0.1),
			maw + Vector2(r * (-0.15 + 0.13 * float(k)) * f, r * 0.05), Color(0.95, 0.95, 0.85), 1.8, true)
	# --- chains: the wings only --------------------------------------------
	var steel := Color(0.66, 0.68, 0.74)
	var steel_hi := Color(0.86, 0.88, 0.93)
	if flying:
		# broken stubs swinging from each wing joint
		for s in [-1.0, 1.0]:
			var joint := Vector2(s * r * 0.45, -r * 0.5)
			var sway := sin(t * 4.0 + s) * r * 0.08
			ci.draw_line(joint, joint + Vector2(s * r * 0.22 + sway, r * 0.52), steel, 3.0, true)
			for k in 2:
				ci.draw_arc(joint + Vector2(s * r * (0.14 + 0.09 * float(k)) + sway, r * (0.3 + 0.12 * float(k))),
					r * 0.1, 0.0, TAU, 10, steel_hi, 1.8, true)
	else:
		# chains strapped across both folded wings
		for s in [-1.0, 1.0]:
			for k in 2:
				var y := -r * 0.5 + float(k) * r * 0.34
				ci.draw_line(Vector2(s * r * 0.3, y), Vector2(s * r * 1.24, y + r * 0.28), steel, 3.0, true)
				for j in 3:
					var q := float(j) / 2.0
					ci.draw_arc(Vector2(s * r * (0.45 + 0.5 * q), y + r * (0.06 + 0.14 * q)), r * 0.11,
						0.0, TAU, 12, steel_hi, 1.8, true)
	if hurt > 0.0:
		ci.draw_circle(Vector2.ZERO, r * 1.15, Color(1, 1, 1, clampf(hurt, 0.0, 0.5)))
	ink = OUTLINE


static func _fu(ci: CanvasItem, r: float, t: float, facing: float) -> void:
	var bob := sin(t * 5.0) * r * 0.06
	var cloth := Color(0.36, 0.55, 0.86)
	var skin := Color(0.87, 0.72, 0.52)
	var straw := Color(0.93, 0.81, 0.5)
	# legs — unit detail, not an outline
	ci.draw_line(Vector2(-r * 0.28, r * 0.6 + bob), Vector2(-r * 0.42, r * 1.05 + bob), OUTLINE, 3.0, true)
	ci.draw_line(Vector2(r * 0.26, r * 0.6 + bob), Vector2(r * 0.4, r * 1.05 + bob), OUTLINE, 3.0, true)
	# poncho
	poly(ci, PackedVector2Array([
		Vector2(-r * 0.72, r * 0.75 + bob), Vector2(r * 0.72, r * 0.75 + bob),
		Vector2(r * 0.42, -r * 0.25 + bob), Vector2(-r * 0.42, -r * 0.25 + bob)]), cloth)
	# head
	circle(ci, Vector2(0, -r * 0.5 + bob), r * 0.38, skin)
	# eyes
	ci.draw_circle(Vector2(-r * 0.14, -r * 0.55 + bob), r * 0.06, INK)
	ci.draw_circle(Vector2(r * 0.14, -r * 0.55 + bob), r * 0.06, INK)
	# conical hat
	poly(ci, PackedVector2Array([
		Vector2(-r * 0.62, -r * 0.72 + bob), Vector2(r * 0.62, -r * 0.72 + bob),
		Vector2(0, -r * 1.35 + bob)]), straw)
	ci.draw_line(Vector2(-r * 0.62, -r * 0.72 + bob), Vector2(r * 0.62, -r * 0.72 + bob), DDArt.ink, 2.0, true)
	# boomerang in hand
	var bx := r * 0.85 * facing
	ci.draw_line(Vector2(bx, r * 0.15 + bob), Vector2(bx + r * 0.42 * facing, -r * 0.12 + bob), Color(0.75, 0.55, 0.28), 3.5, true)
	ci.draw_line(Vector2(bx + r * 0.42 * facing, -r * 0.12 + bob), Vector2(bx + r * 0.3 * facing, -r * 0.5 + bob), Color(0.75, 0.55, 0.28), 3.5, true)


## Commander towers: the furthest-back tower wears a face of its own.
## Blue side reads as a celestial jelly, red side as a spear goblin. Both light
## up when that player's ability is ready.
## pose is cosmetic state from the tower, goblin only: "face" (+1 / -1, the side
## the enemy is on), "throw" (seconds since his spear left his hand) and "toss"
## (seconds since he scooped Shiesty up).
static func commander(ci: CanvasItem, kind: String, r: float, t: float, ready: bool, team_col: Color, flip: bool = false, pose: Dictionary = {}) -> void:
	if kind == "tentacle":
		_jelly(ci, r, t, ready, team_col, flip, bool(pose.get("asleep", false)))
	elif kind == "flame":
		flammenmeister(ci, r, t, ready, team_col, pose)
	elif kind == "drone":
		man_mantis(ci, r, t, ready, team_col, pose)
	else:
		_goblin_commander(ci, r, t, ready, team_col, pose)


## A shut eye: a lid line curving down at its middle ("‿"), w wide. Every
## commander draws its eyes this way under half HP (pose "asleep").
static func closed_eye(ci: CanvasItem, c: Vector2, w: float, col: Color, thick: float) -> void:
	ci.draw_arc(c + Vector2(0, -w * 0.35), w * 0.5, 0.25, PI - 0.25, 10, col, thick, true)


## How long a commander's pointing arm stays out after an aimed cast.
const CAST_SHOW := 0.5


## Flammenmeister, the flame elemental commander: a body of cooled lava plates
## with fire showing in the cracks, a high collar in the team colour, a head
## that is one tall living flame round a glowing face with narrow eyes and a
## gem on the brow, embers drifting off the top. When the ability is ready the
## flame burns taller and the gem lights up; after a cast (pose.cast seconds
## ago) his front hand is thrust out, burning.
static func flammenmeister(ci: CanvasItem, r: float, t: float, ready: bool, team_col: Color,
		pose: Dictionary = {}) -> void:
	var keep := ink
	ink = OUTLINE
	var f: float = float(pose.get("face", 1.0))
	var cast: float = float(pose.get("cast", 9.0))
	var breath := sin(t * 2.0) * r * 0.03
	var rock := Color(0.3, 0.16, 0.12)
	var rock_hi := Color(0.45, 0.24, 0.16)
	var glow := Color(1.0, 0.62, 0.15)
	var skin := Color(1.0, 0.82, 0.32)
	var collar := banner_color(team_col)
	# the fire's own, slower clock: livelier while the ability is ready
	var ft: float = t * (2.0 / 3.0 if ready else 1.0 / 3.0)
	# the head flame first, so the face and collar sit in front of it
	var head := Vector2(r * 0.06 * f, -r * 0.5 + breath)
	var tall: float = 1.25 if ready else 1.0
	ci.draw_circle(head + Vector2(0, -r * 0.3), r * 0.75 * tall, Color(1.0, 0.5, 0.12, 0.12))
	var tongues := [[-0.32, 0.75], [0.3, 0.8], [-0.16, 1.05], [0.15, 1.1], [0.0, 1.35]]
	for k in tongues.size():
		var dx: float = float(tongues[k][0])
		var up: float = float(tongues[k][1]) * tall
		var root: Vector2 = head + Vector2(dx * r, r * 0.05)
		flame_tongue(ci, root, root + Vector2(dx * r * 0.5 - f * r * 0.12, -up * r), r * (0.42 - 0.04 * float(k)), ft,
			float(k) * 1.3)
	# embers drifting up off the tip
	for i in 3:
		var p: float = fmod(ft * 0.7 + float(i) / 3.0, 1.0)
		ci.draw_circle(head + Vector2(sin(ft * 3.0 + float(i) * 2.0) * r * 0.25, -r * (1.3 + 0.9 * p) * tall),
			r * 0.05 * (1.0 - p), Color(1.0, 0.75, 0.3, 1.0 - p))
	# legs: rock with a glowing seam
	for s in [-1.0, 1.0]:
		var hip := Vector2(s * r * 0.26, r * 0.5)
		var foot := Vector2(s * r * 0.36, r * 0.92)
		ci.draw_line(hip, foot, OUTLINE, r * 0.3 + 2.4, true)
		ci.draw_line(hip, foot, rock, r * 0.3, true)
		ci.draw_line(hip.lerp(foot, 0.45) + Vector2(-r * 0.06, 0), hip.lerp(foot, 0.45) + Vector2(r * 0.06, 0), glow, 2.0, true)
		ellipse(ci, foot + Vector2(f * r * 0.06, r * 0.04), r * 0.2, r * 0.1, rock_hi, 1.6)
	# torso: a plated breastplate, cracks of fire, the gem at the collar
	poly(ci, PackedVector2Array([Vector2(-r * 0.6, -r * 0.1 + breath), Vector2(r * 0.6, -r * 0.1 + breath),
		Vector2(r * 0.42, r * 0.58), Vector2(-r * 0.42, r * 0.58)]), rock, 2.0)
	ci.draw_line(Vector2(0, -r * 0.02 + breath), Vector2(0, r * 0.5), glow, 2.2, true)
	ci.draw_line(Vector2(-r * 0.4, r * 0.3), Vector2(r * 0.4, r * 0.3), glow.darkened(0.2), 2.0, true)
	for s in [-1.0, 1.0]:
		ci.draw_line(Vector2(s * r * 0.18, r * 0.08 + breath), Vector2(s * r * 0.3, r * 0.22), glow, 1.6, true)
	# the high collar, in the team colour
	poly(ci, PackedVector2Array([Vector2(-r * 0.78, -r * 0.24 + breath), Vector2(r * 0.78, -r * 0.24 + breath),
		Vector2(0, r * 0.22 + breath)]), collar, 2.0)
	_gem(ci, Vector2(0, -r * 0.02 + breath), r * 0.1, team_col if ready else Color(0.75, 0.15, 0.15))
	# arms: the back one at his side, the front one thrust out after a cast
	for s in [-1.0, 1.0]:
		var sh := Vector2(s * r * 0.62, -r * 0.12 + breath)
		var hand := Vector2(s * r * 0.82, r * 0.42 + breath)
		if s == f and cast < CAST_SHOW:
			hand = Vector2(f * r * 1.3, -r * 0.35)
		ci.draw_line(sh, hand, OUTLINE, r * 0.24 + 2.4, true)
		ci.draw_line(sh, hand, rock_hi, r * 0.24, true)
		ci.draw_line(sh.lerp(hand, 0.4), sh.lerp(hand, 0.6), glow, 2.0, true)
		circle(ci, hand, r * 0.15, skin, 1.6)
		if s == f and (cast < CAST_SHOW or ready):
			flame_tongue(ci, hand, hand + Vector2(f * r * 0.15, -r * 0.5), r * 0.16, ft, 7.0 + s)
	# the face: a glowing oval under the hair-flame, two narrow eyes, the brow gem
	ellipse(ci, head, r * 0.3, r * 0.34, skin, 1.8)
	for s in [-1.0, 1.0]:
		var e := head + Vector2(s * r * 0.12 + r * 0.03 * f, r * 0.02)
		if bool(pose.get("asleep", false)):
			closed_eye(ci, e, r * 0.15, Color(0.7, 0.25, 0.08), maxf(1.2, r * 0.03))
			continue
		poly(ci, PackedVector2Array([e + Vector2(-r * 0.08, -r * 0.02 * s), e + Vector2(r * 0.08, r * 0.02 * s),
			e + Vector2(0, r * 0.03)]), Color(0.9, 0.3, 0.1), 0.0)
	ci.draw_line(head + Vector2(-r * 0.06, r * 0.2), head + Vector2(r * 0.06, r * 0.2), Color(0.7, 0.3, 0.1), 1.6, true)
	_gem(ci, head + Vector2(0, -r * 0.22), r * 0.08, team_col.lightened(0.2) if ready else Color(0.85, 0.2, 0.2))
	ink = keep


## A cut gem: a diamond with a lighter facet.
static func _gem(ci: CanvasItem, c: Vector2, r: float, col: Color) -> void:
	poly(ci, PackedVector2Array([c + Vector2(0, -r), c + Vector2(r * 0.8, 0), c + Vector2(0, r),
		c + Vector2(-r * 0.8, 0)]), col, 1.2)
	ci.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -r * 0.55), c + Vector2(r * 0.4, 0),
		c + Vector2(0, r * 0.1)]), col.lightened(0.45))


const MANTIS_RED := Color(0.82, 0.22, 0.14)
const MANTIS_RED_DARK := Color(0.55, 0.12, 0.09)
const MANTIS_GOGGLE := Color(1.0, 0.7, 0.32)
const CAPE_BLACK := Color(0.07, 0.06, 0.07)


## A branching feeler from `base` at angle `ang` (radians, screen), `length`
## px: a wavy stalk thinning out, a side branch, and a forked tip.
static func _feeler(ci: CanvasItem, base: Vector2, ang: float, length: float, t: float, seed: float,
		col: Color) -> void:
	var dir := Vector2.from_angle(ang)
	var nrm := dir.orthogonal()
	var pts := PackedVector2Array()
	for i in 7:
		var u := float(i) / 6.0
		pts.append(base + dir * length * u + nrm * sin(u * 2.6 + t * 2.0 + seed) * length * 0.07 * u)
	var w: float = maxf(1.2, length * 0.07)
	for i in pts.size() - 1:
		var ww: float = w * (1.0 - float(i) / 7.0)
		if not bare:
			ci.draw_line(pts[i], pts[i + 1], ink, ww + 2.0, true)
		ci.draw_line(pts[i], pts[i + 1], col, ww, true)
	var side: Vector2 = pts[3]
	var tip: Vector2 = pts[6]
	var bl := Vector2.from_angle(ang - 0.7) * length * 0.3
	if not bare:
		ci.draw_line(side, side + bl, ink, w * 0.55 + 2.0, true)
	ci.draw_line(side, side + bl, col, w * 0.55, true)
	for s in [-1.0, 1.0]:
		var prong := Vector2.from_angle(ang + 0.6 * s) * length * 0.16
		if not bare:
			ci.draw_line(tip, tip + prong, ink, w * 0.45 + 2.0, true)
		ci.draw_line(tip, tip + prong, col, w * 0.45, true)


## Two big round goggle eyes side by side, ringed. `shut`: lids down over them.
static func _goggles(ci: CanvasItem, c: Vector2, r: float, f: float, lit: Color, shut := false) -> void:
	for s in [-1.0, 1.0]:
		var e: Vector2 = c + Vector2(s * r * 1.05 + r * 0.2 * f, 0.0)
		circle(ci, e, r, MANTIS_RED_DARK, 1.4)
		if shut:
			ci.draw_circle(e, r * 0.72, MANTIS_RED)
			closed_eye(ci, e + Vector2(0, r * 0.1), r * 1.1, Color(0.3, 0.06, 0.04), maxf(1.2, r * 0.16))
			continue
		ci.draw_circle(e, r * 0.72, lit)
		ci.draw_circle(e + Vector2(r * 0.15 * f, 0.0), r * 0.3, Color(0.3, 0.06, 0.04))
		ci.draw_circle(e + Vector2(-r * 0.25, -r * 0.3), r * 0.16, Color(1, 1, 1, 0.85))


## Man-Mantis, the insect commander: a lanky red humanoid, hunched, a ragged
## black cape behind him, a segmented mask with two goggle eyes, and branching
## feelers spreading off his head like antlers. Stitch marks down his limbs.
## The goggles burn in the team colour when the ability is ready; after a cast
## his front arm is flung out, sending the drone.
static func man_mantis(ci: CanvasItem, r: float, t: float, ready: bool, team_col: Color,
		pose: Dictionary = {}) -> void:
	var keep := ink
	ink = OUTLINE
	var f: float = float(pose.get("face", 1.0))
	var cast: float = float(pose.get("cast", 9.0))
	var sway := sin(t * 1.6) * r * 0.04
	var head := Vector2(r * 0.22 * f, -r * 0.48 + sway)
	# the cape, behind everything: a tall dark shape, its hem torn
	var cape := PackedVector2Array([Vector2(-r * 0.3, -r * 0.62 + sway), Vector2(r * 0.3, -r * 0.62 + sway)])
	var hem := 9
	for i in hem + 1:
		var u := float(i) / float(hem)
		var x: float = lerpf(r * 0.95, -r * 0.95, u)
		var ripple: float = sin(t * 3.0 + u * 7.0) * r * 0.04
		cape.append(Vector2(x + ripple, r * (0.95 if i % 2 == 0 else 0.72) + ripple))
	poly(ci, cape, CAPE_BLACK, 2.0)
	# the feelers, spreading off the head
	var feelers := [[-2.75, 1.0], [-2.1, 1.25], [-1.05, 1.25], [-0.4, 1.0]]
	for k in feelers.size():
		_feeler(ci, head + Vector2(0, -r * 0.12), float(feelers[k][0]), r * float(feelers[k][1]), t, float(k) * 1.4,
			MANTIS_RED)
	# legs: long and thin, knees bent
	for s in [-1.0, 1.0]:
		var hip := Vector2(s * r * 0.16, r * 0.35)
		var knee := Vector2(s * r * 0.3 + f * r * 0.12, r * 0.62)
		var foot := Vector2(s * r * 0.28, r * 0.95)
		ci.draw_polyline(PackedVector2Array([hip, knee, foot]), OUTLINE, r * 0.16 + 2.4, true)
		ci.draw_polyline(PackedVector2Array([hip, knee, foot]), MANTIS_RED, r * 0.16, true)
		ci.draw_line(foot, foot + Vector2(f * r * 0.2, 0.0), MANTIS_RED_DARK, r * 0.1, true)
		for k in 2:
			var m: Vector2 = knee.lerp(foot, 0.3 + 0.3 * float(k))
			ci.draw_line(m - Vector2(r * 0.06, 0), m + Vector2(r * 0.06, 0), MANTIS_RED_DARK, 1.2, true)
	# torso: hunched forward, a narrow chest
	poly(ci, PackedVector2Array([Vector2(-r * 0.36, -r * 0.2 + sway), Vector2(r * 0.4 + f * r * 0.1, -r * 0.24 + sway),
		Vector2(r * 0.22, r * 0.4), Vector2(-r * 0.24, r * 0.4)]), MANTIS_RED, 2.0)
	ci.draw_line(Vector2(0, -r * 0.1 + sway), Vector2(0, r * 0.32), MANTIS_RED_DARK, 1.6, true)
	# arms: long, thin, three-fingered; the front one flung out after a cast
	for s in [-1.0, 1.0]:
		var sh := Vector2(s * r * 0.36 + f * r * 0.06, -r * 0.16 + sway)
		var elbow := Vector2(s * r * 0.62, r * 0.18)
		var hand := Vector2(s * r * 0.55, r * 0.55)
		if s == f and cast < CAST_SHOW:
			elbow = Vector2(f * r * 0.85, -r * 0.3)
			hand = Vector2(f * r * 1.35, -r * 0.45)
		ci.draw_polyline(PackedVector2Array([sh, elbow, hand]), OUTLINE, r * 0.13 + 2.4, true)
		ci.draw_polyline(PackedVector2Array([sh, elbow, hand]), MANTIS_RED, r * 0.13, true)
		for k in 3:
			var fa: float = (hand - elbow).angle() + (float(k) - 1.0) * 0.45
			ci.draw_line(hand, hand + Vector2.from_angle(fa) * r * 0.18, MANTIS_RED, maxf(1.2, r * 0.05), true)
		var mid: Vector2 = sh.lerp(elbow, 0.5)
		ci.draw_line(mid - Vector2(r * 0.05, r * 0.03), mid + Vector2(r * 0.05, r * 0.03), MANTIS_RED_DARK, 1.2, true)
	if cast < CAST_SHOW:
		# the drone leaving his hand
		var q: float = cast / CAST_SHOW
		drone_bug(ci, Vector2(f * r * (1.35 + 0.8 * q), -r * (0.45 + 0.3 * q)), r * 0.16, t)
	# the head: a segmented mask, the goggles, a small mouth
	poly(ci, PackedVector2Array([head + Vector2(-r * 0.3, -r * 0.18), head + Vector2(r * 0.32, -r * 0.2),
		head + Vector2(r * 0.26 + f * r * 0.06, r * 0.2), head + Vector2(r * 0.04 * f, r * 0.32),
		head + Vector2(-r * 0.24, r * 0.18)]), MANTIS_RED, 2.0)
	ci.draw_line(head + Vector2(-r * 0.26, -r * 0.08), head + Vector2(r * 0.28, -r * 0.1), MANTIS_RED_DARK, 1.4, true)
	var lit: Color = team_col.lightened(0.3) if ready else MANTIS_GOGGLE
	if ready:
		ci.draw_circle(head + Vector2(0, r * 0.04), r * 0.45, Color(team_col.r, team_col.g, team_col.b, 0.2))
	_goggles(ci, head + Vector2(0, r * 0.04), r * 0.13, f, lit, bool(pose.get("asleep", false)))
	ci.draw_line(head + Vector2(-r * 0.05 + r * 0.06 * f, r * 0.24), head + Vector2(r * 0.06 + r * 0.06 * f, r * 0.24),
		MANTIS_RED_DARK, 1.6, true)
	ink = keep


## Man-Mantis's drone: a little red bug, two goggle eyes, buzzing wings.
static func drone_bug(ci: CanvasItem, c: Vector2, r: float, t: float) -> void:
	var buzz: float = sin(t * 40.0) * 0.5 + 0.5
	for s in [-1.0, 1.0]:
		ellipse(ci, c + Vector2(s * r * 0.55, -r * (0.55 + 0.15 * buzz)), r * 0.45, r * 0.25,
			Color(0.95, 0.9, 0.85, 0.55), 0.0)
	ellipse(ci, c, r * 0.75, r * 0.55, MANTIS_RED, 1.2)
	ci.draw_line(c + Vector2(-r * 0.2, -r * 0.35), c + Vector2(-r * 0.5, -r * 0.95), MANTIS_RED_DARK, 1.2, true)
	ci.draw_line(c + Vector2(r * 0.2, -r * 0.35), c + Vector2(r * 0.5, -r * 0.95), MANTIS_RED_DARK, 1.2, true)
	for s in [-1.0, 1.0]:
		ci.draw_circle(c + Vector2(s * r * 0.3, -r * 0.05), r * 0.24, MANTIS_GOGGLE)
		ci.draw_circle(c + Vector2(s * r * 0.3, -r * 0.05), r * 0.1, Color(0.3, 0.06, 0.04))


## Man-Mantis's parasites, side view. stage 1: a red segmented worm; 2: the
## worm has reared up a head with goggle eyes, feelers and two hooked forelegs;
## 3: up on two legs, hunched, scythe-armed, a scrap of cape; 4: a second
## Man-Mantis, tall, caped and crowned with branching feelers.
static func parasite(ci: CanvasItem, r: float, facing: float, t: float, stage: int, ink_col: Color = OUTLINE) -> void:
	var keep := ink
	ink = ink_col
	var f := facing if absf(facing) > 0.01 else 1.0
	var P := func(x: float, y: float) -> Vector2: return Vector2(x * f * r, y * r)
	var red := MANTIS_RED
	var dark := MANTIS_RED_DARK
	if stage <= 1:
		# the worm: segments along a crawling wave, head in front with mandibles
		for i in range(5, -1, -1):
			var x: float = 0.75 - 0.32 * float(i)
			var y: float = 0.3 + sin(t * 8.0 - float(i) * 1.1) * 0.12
			circle(ci, P.call(x, y), r * (0.3 - 0.025 * float(i)), red if i % 2 == 0 else red.darkened(0.12), 1.4)
		var hd: Vector2 = P.call(0.85, 0.22 + sin(t * 8.0) * 0.12)
		ci.draw_line(hd, hd + P.call(0.25, 0.08), dark, maxf(1.2, r * 0.07), true)
		ci.draw_line(hd, hd + P.call(0.25, -0.08), dark, maxf(1.2, r * 0.07), true)
		ci.draw_circle(hd + P.call(0.05, -0.08), r * 0.08, MANTIS_GOGGLE)
		ink = keep
		return
	if stage == 2:
		# the tail still a worm, the front reared up
		for i in range(3, -1, -1):
			var x: float = -0.2 - 0.3 * float(i)
			var y: float = 0.5 + sin(t * 7.0 - float(i) * 1.1) * 0.08
			circle(ci, P.call(x, y), r * (0.3 - 0.03 * float(i)), red if i % 2 == 0 else red.darkened(0.12), 1.4)
		_mantis_seg(ci, P.call(-0.1, 0.45), P.call(0.25, -0.2), r * 0.38, red)
		var hd2: Vector2 = P.call(0.38, -0.45)
		_feeler(ci, hd2, -PI * 0.5 - 0.35 * f, r * 0.7, t, 1.0, red)
		_feeler(ci, hd2, -PI * 0.5 + 0.25 * f, r * 0.6, t, 2.0, red)
		circle(ci, hd2, r * 0.28, red, 1.6)
		_goggles(ci, hd2 + P.call(0.08, 0.02), r * 0.1, f, MANTIS_GOGGLE)
		var hook: float = sin(t * 9.0) * 0.08
		for s in [0.0, 0.12]:
			ci.draw_polyline(PackedVector2Array([P.call(0.25 - s, -0.05), P.call(0.6 - s, 0.05 + hook),
				P.call(0.55 - s, 0.3 + hook)]), dark, maxf(1.5, r * 0.09), true)
		ink = keep
		return
	var tall: float = 1.0 if stage == 3 else 1.3
	var bob: float = sin(t * 7.0) * 0.04
	var Q := func(x: float, y: float) -> Vector2: return Vector2(x * f * r, (y * tall + bob) * r)
	if stage >= 3:
		# the cape: a scrap at stage 3, the full ragged sheet at 4
		var cl: float = 0.45 if stage == 3 else 0.95
		var cape := PackedVector2Array([Q.call(-0.05, -0.6), Q.call(0.1, -0.62)])
		for i in 6:
			var u := float(i) / 5.0
			cape.append(Q.call(-0.15 - cl * 0.9 * u, -0.5 + cl * 1.2 + (0.12 if i % 2 == 0 else -0.05)
				+ sin(t * 3.0 + u * 5.0) * 0.04))
		cape.append(Q.call(-0.35, -0.55))
		poly(ci, cape, CAPE_BLACK, 1.6)
	# legs, walking
	for s in [-1.0, 1.0]:
		var step: float = sin(t * 7.0 + (0.0 if s < 0.0 else PI)) * 0.15
		var hip: Vector2 = Q.call(0.0, 0.15)
		var knee: Vector2 = Q.call(0.15 + step * 0.5, 0.45)
		var foot: Vector2 = Q.call(step, 0.78)
		ci.draw_polyline(PackedVector2Array([hip, knee, foot]), ink, r * 0.12 + 2.2, true)
		ci.draw_polyline(PackedVector2Array([hip, knee, foot]), red if s > 0.0 else dark, r * 0.12, true)
	# torso, hunched forward
	_mantis_seg(ci, Q.call(-0.02, 0.18), Q.call(0.2, -0.45), r * 0.3, red)
	var hd3: Vector2 = Q.call(0.35, -0.68)
	var nf: int = 2 if stage == 3 else 4
	for k in nf:
		var a: float = -PI * 0.5 + (float(k) - float(nf - 1) * 0.5) * 0.45 - 0.2 * f
		_feeler(ci, hd3 + P.call(0.0, -0.1), a, r * (0.65 if stage == 3 else 0.85), t, float(k) * 1.3, red)
	circle(ci, hd3, r * 0.24, red, 1.6)
	_goggles(ci, hd3 + P.call(0.08, 0.02), r * 0.09, f, MANTIS_GOGGLE)
	# arms: scythes at stage 3, long three-fingered arms at 4
	var swing: float = sin(t * 5.0) * 0.1
	var sh3: Vector2 = Q.call(0.15, -0.38)
	if stage == 3:
		var el: Vector2 = Q.call(0.45, -0.2 + swing)
		_mantis_seg(ci, sh3, el, r * 0.1, red)
		_scythe(ci, sh3, el, Q.call(0.5, -0.65 + swing), r * 0.13, red.lightened(0.15))
	else:
		var el4: Vector2 = Q.call(0.45, -0.15 + swing)
		var hand4: Vector2 = Q.call(0.75, 0.05 + swing)
		ci.draw_polyline(PackedVector2Array([sh3, el4, hand4]), ink, r * 0.1 + 2.2, true)
		ci.draw_polyline(PackedVector2Array([sh3, el4, hand4]), red, r * 0.1, true)
		for k in 3:
			var fa: float = (hand4 - el4).angle() + (float(k) - 1.0) * 0.45
			ci.draw_line(hand4, hand4 + Vector2.from_angle(fa) * r * 0.16, red, maxf(1.2, r * 0.05), true)
	ink = keep


static func _jelly(ci: CanvasItem, r: float, t: float, ready: bool, team_col: Color, flip: bool = false,
		asleep := false) -> void:
	var core := Color(0.55, 0.35, 0.95).lerp(team_col, 0.45 if not ready else 0.75)
	var rim := Color(0.8, 0.55, 1.0) if not ready else Color(0.7, 0.9, 1.0)
	for i in 4:
		ci.draw_circle(Vector2(0, -r * 0.5), r * (0.95 - float(i) * 0.16), Color(core.r, core.g, core.b, 0.13 + float(i) * 0.05))
	ci.draw_circle(Vector2(0, -r * 0.5), r * 0.38, Color(1, 1, 1, 0.85))
	if asleep:
		# its one great eye, shut: the white core lidded over, lashes down
		ci.draw_circle(Vector2(0, -r * 0.5), r * 0.38, Color(core.r, core.g, core.b, 0.75))
		closed_eye(ci, Vector2(0, -r * 0.48), r * 0.5, Color(0.25, 0.12, 0.4), maxf(1.5, r * 0.06))
		for k in 3:
			var la := 0.6 + 0.95 * float(k)
			var lp := Vector2(0, -r * 0.565) + Vector2(cos(la), sin(la)) * r * 0.25
			ci.draw_line(lp, lp + Vector2(cos(la), sin(la)) * r * 0.1, Color(0.25, 0.12, 0.4), maxf(1.0, r * 0.03), true)
	ci.draw_arc(Vector2(0, -r * 0.5), r * 0.7, 0.0, TAU, 28, rim, 2.0, true)
	# crown tendrils
	for i in 7:
		var a := -PI * 0.85 + PI * 0.7 * float(i) / 6.0
		var p := Vector2(cos(a), sin(a)) * r * 0.34 + Vector2(0, -r * 0.72)
		ci.draw_line(Vector2(0, -r * 0.5), p, Color(0.85, 0.6, 1.0, 0.9), 2.0, true)
	# chained tail sweeping behind toward the back of the arena
	var speed := 4.2 if ready else 1.6
	var chain := Color(0.85, 0.45, 1.0) if not ready else Color(0.6, 0.85, 1.0)
	var prev := Vector2(0, r * 0.05)
	for k in 9:
		var f := float(k) / 8.0
		var px := r * 2.6 * f * (-1.0 if flip else 1.0)
		var py := r * 0.35 + sin(t * speed - f * 2.2) * r * 0.55 * f
		var p2 := Vector2(px, py)
		ci.draw_line(prev, p2, Color(chain.r, chain.g, chain.b, 0.55), 3.0, true)
		ci.draw_circle(p2, r * (0.20 - 0.1 * f), Color(chain.r, chain.g, chain.b, 0.85))
		ci.draw_arc(p2, r * (0.20 - 0.1 * f), 0.0, TAU, 12, Color(1, 1, 1, 0.35), 1.2, true)
		prev = p2


## How long the goblin commander holds Shiesty before letting go, and how long
## the throwing arm takes to follow through. Shiesty's own draw uses the first.
const TOSS_SCOOP := 0.28
const TOSS_FOLLOW := 0.25
## After a spear leaves his hand: the follow-through, then the wait for the next.
const THROW_FOLLOW := 0.16
const THROW_REARM := 0.42


## Where the goblin commander's free hand is while he scoops Shiesty up, relative
## to the tower centre. p runs 0..1 over TOSS_SCOOP: down to the ground in front
## of him, then up and back over his head. Shiesty rides this point.
static func commander_toss_hand(r: float, face: float, p: float) -> Vector2:
	var rest := Vector2(r * 0.8 * face, r * 0.35)
	var ground := Vector2(r * 1.05 * face, r * 0.8)
	var over := Vector2(-r * 0.1 * face, -r * 1.25)
	if p < 0.4:
		return rest.lerp(ground, p / 0.4)
	var q := clampf((p - 0.4) / 0.6, 0.0, 1.0)
	return ground.lerp(over, q) + Vector2(face * r * 0.5 * sin(q * PI), 0.0)


## The banner's cloth: the team colour pushed to full brightness and kept
## saturated, so it reads as a brighter flag rather than a paler one.
static func banner_color(team_col: Color) -> Color:
	return Color.from_hsv(team_col.h, clampf(team_col.s + 0.15, 0.6, 1.0), 1.0)


## A halberd with a war banner tied under the head: shaft, spear point, axe blade
## and a rippling cloth. side picks which way the cloth hangs off the shaft and
## flutter (0..1+) how hard it is moving. Used in the commander's hand and for
## the spear in flight.
static func standard(ci: CanvasItem, butt: Vector2, tip: Vector2, cloth: Color, t: float, side: float = 1.0, flutter: float = 0.4) -> void:
	var d := tip - butt
	var length := d.length()
	if length < 1.0:
		return
	var n := d / length
	var o := n.orthogonal() * side
	var gold := Color(0.8, 0.68, 0.36)
	var wide := maxf(2.0, length * 0.035)
	# banner first, so the shaft sits on top of its hem
	var top := PackedVector2Array()
	var hem := PackedVector2Array()
	for i in 6:
		var u := 0.44 + 0.3 * float(i) / 5.0
		var on_shaft := butt + d * u
		var ripple := sin(t * 6.0 + u * 22.0) * flutter
		# the far corner is torn short
		var drop := length * (0.3 + 0.05 * ripple) * (0.7 if i == 5 else 1.0)
		top.append(on_shaft)
		hem.append(on_shaft + o * drop + n * length * 0.05 * ripple)
	var flag := top.duplicate()
	for i in range(hem.size() - 1, -1, -1):
		flag.append(hem[i])
	poly(ci, flag, cloth, 1.4)
	ci.draw_polyline(hem, Color(0.96, 0.84, 0.42), maxf(1.4, length * 0.02), true)
	# shaft and butt spike
	ci.draw_line(butt, butt + d * 0.86, gold.darkened(0.25), wide, true)
	ci.draw_line(butt, butt + d * 0.07, Color(0.82, 0.84, 0.88), wide * 0.8, true)
	# axe blade on the cloth side, hook on the other
	var neck := butt + d * 0.8
	poly(ci, PackedVector2Array([neck - n * length * 0.07, neck + o * length * 0.13 - n * length * 0.1,
		neck + o * length * 0.15 + n * length * 0.05, neck + n * length * 0.04]), gold, 1.4)
	poly(ci, PackedVector2Array([neck - n * length * 0.02, neck - o * length * 0.08 + n * length * 0.03,
		neck + n * length * 0.04]), gold, 1.2)
	# spear point
	poly(ci, PackedVector2Array([neck + n * length * 0.02 + o * wide * 1.1, tip, neck + n * length * 0.02 - o * wide * 1.1]),
		Color(0.88, 0.9, 0.94), 1.4)


## The goblin commander: a hunched slab of muscle with tusks and a mohawk, a
## halberd carrying his side's banner in one fist. Eyes light up in the team
## colour and the standard is waved when the ability is ready.
static func _goblin_commander(ci: CanvasItem, r: float, t: float, ready: bool, team_col: Color, pose: Dictionary = {}) -> void:
	var f: float = float(pose.get("face", 1.0))
	var throw_t: float = float(pose.get("throw", 9.0))
	var toss_t: float = float(pose.get("toss", 9.0))
	var skin := Color(0.42, 0.62, 0.24)
	var skin_dark := Color(0.3, 0.46, 0.17)
	var leather := Color(0.42, 0.28, 0.18)
	var cloth := banner_color(team_col)
	var breath := sin(t * 2.2) * r * 0.03
	var keep := ink
	ink = OUTLINE
	# --- the standard: in the back fist, planted, unless it has just been thrown
	var armed: bool = throw_t >= THROW_REARM
	var back_fist := Vector2(-r * 0.78 * f, r * 0.12 + breath)
	if armed:
		var lean := 0.12 + sin(t * 1.3) * 0.03
		var flutter := 0.35
		if ready:
			# waving it: the whole pole swings and the cloth snaps
			lean = sin(t * 4.6) * 0.42
			flutter = 1.0
			back_fist = Vector2(-r * 0.74 * f, -r * 0.1 + breath)
		var up := Vector2(-f * sin(lean), -cos(lean))
		standard(ci, back_fist - up * r * 0.75, back_fist + up * r * 1.75, cloth, t, f, flutter)
	# --- legs and loincloth
	for s in [-1.0, 1.0]:
		ellipse(ci, Vector2(s * r * 0.42, r * 0.72), r * 0.3, r * 0.22, skin_dark, 2.0)
		ellipse(ci, Vector2(s * r * 0.5 + f * r * 0.08, r * 0.88), r * 0.26, r * 0.11, skin, 1.6)
	poly(ci, PackedVector2Array([Vector2(-r * 0.3, r * 0.42), Vector2(r * 0.3, r * 0.42),
		Vector2(r * 0.14, r * 0.92), Vector2(0, r * 0.78), Vector2(-r * 0.16, r * 0.94)]), leather, 1.6)
	# --- torso: wide shoulders, a strap across the chest, a belt
	ellipse(ci, Vector2(0, r * 0.14 + breath), r * 0.8, r * 0.52, skin, 2.2)
	ci.draw_line(Vector2(-r * 0.5 * f, -r * 0.22 + breath), Vector2(r * 0.42 * f, r * 0.5), leather, r * 0.12, true)
	ci.draw_line(Vector2(-r * 0.56, r * 0.46), Vector2(r * 0.56, r * 0.46), leather.darkened(0.2), r * 0.13, true)
	circle(ci, Vector2(0, r * 0.46), r * 0.08, Color(0.8, 0.68, 0.36), 1.2)
	# --- back arm (the spear arm)
	var back_shoulder := Vector2(-r * 0.66 * f, -r * 0.08 + breath)
	if not armed:
		if throw_t < THROW_FOLLOW:
			# just let go: arm flung out toward the enemy
			back_fist = Vector2(r * 0.55 * f, -r * 0.85)
		else:
			# reaching back for the next one
			var q := clampf((throw_t - THROW_FOLLOW) / (THROW_REARM - THROW_FOLLOW), 0.0, 1.0)
			back_fist = Vector2(r * 0.55 * f, -r * 0.85).lerp(Vector2(-r * 1.0 * f, r * 0.3), q)
	circle(ci, back_shoulder, r * 0.3, skin, 2.0)
	ci.draw_line(back_shoulder, back_fist, skin_dark, r * 0.3, true)
	ci.draw_line(back_shoulder.lerp(back_fist, 0.55), back_fist, leather, r * 0.32, true)
	circle(ci, back_fist, r * 0.2, skin, 1.8)
	# --- head: ears, mohawk, heavy brow, tusks
	var head := Vector2(r * 0.14 * f, -r * 0.42 + breath)
	for s in [-1.0, 1.0]:
		poly(ci, PackedVector2Array([head + Vector2(s * r * 0.3, -r * 0.05), head + Vector2(s * r * 0.95, -r * 0.42),
			head + Vector2(s * r * 0.34, r * 0.16)]), skin_dark, 1.8)
	for i in 5:
		var mx := (-0.24 + 0.12 * float(i)) * r
		poly(ci, PackedVector2Array([head + Vector2(mx - r * 0.07, -r * 0.3), head + Vector2(mx - r * 0.06 * f, -r * (0.58 + 0.06 * sin(float(i) * 1.9))),
			head + Vector2(mx + r * 0.07, -r * 0.3)]), Color(0.1, 0.3, 0.32), 1.2)
	ellipse(ci, head, r * 0.42, r * 0.38, skin, 2.2)
	ellipse(ci, head + Vector2(r * 0.04 * f, r * 0.2), r * 0.3, r * 0.17, skin.lightened(0.08), 1.6)
	for s in [-1.0, 1.0]:
		poly(ci, PackedVector2Array([head + Vector2(s * r * 0.2 + r * 0.04 * f, r * 0.22), head + Vector2(s * r * 0.25 + r * 0.04 * f, -r * 0.02),
			head + Vector2(s * r * 0.12 + r * 0.04 * f, r * 0.2)]), Color(0.96, 0.92, 0.78), 1.2)
	ci.draw_line(head + Vector2(-r * 0.12 + r * 0.04 * f, r * 0.2), head + Vector2(r * 0.12 + r * 0.04 * f, r * 0.2), Color(0.15, 0.1, 0.1), 2.0, true)
	# eyes: dark until the ability is up, then lit in the team colour with flames
	var eye := Color(0.1, 0.1, 0.12) if not ready else team_col.lightened(0.15)
	if ready:
		ci.draw_circle(head + Vector2(0, -r * 0.06), r * 0.42, Color(team_col.r, team_col.g, team_col.b, 0.18))
	var shut := bool(pose.get("asleep", false))
	for s in [-1.0, 1.0]:
		var e := head + Vector2(s * r * 0.17 + r * 0.03 * f, -r * 0.08)
		if shut:
			closed_eye(ci, e, r * 0.2, Color(0.1, 0.1, 0.12), maxf(1.4, r * 0.045))
		else:
			ci.draw_circle(e, r * 0.085, eye)
		ci.draw_line(e + Vector2(-s * r * 0.14, -r * 0.05), e + Vector2(s * r * 0.12, -r * 0.16), skin_dark, r * 0.07, true)
		if ready and not shut:
			for k in 3:
				var fl := Vector2(e.x + sin(t * 9.0 + float(k)) * r * 0.05, e.y - r * (0.16 + 0.1 * float(k)))
				ci.draw_circle(fl, r * (0.07 - 0.018 * float(k)), Color(team_col.r, team_col.g, team_col.b, 0.8 - 0.2 * float(k)))
	# --- front arm: at his side, or scooping Shiesty up and hurling him
	var front_shoulder := Vector2(r * 0.66 * f, -r * 0.08 + breath)
	var front_fist := Vector2(r * 0.8 * f, r * 0.35 + breath)
	if toss_t < TOSS_SCOOP:
		front_fist = commander_toss_hand(r, f, toss_t / TOSS_SCOOP)
	elif toss_t < TOSS_SCOOP + TOSS_FOLLOW:
		var q2 := (toss_t - TOSS_SCOOP) / TOSS_FOLLOW
		front_fist = commander_toss_hand(r, f, 1.0).lerp(Vector2(r * 1.2 * f, -r * 0.55), ease(q2, 0.35))
	circle(ci, front_shoulder, r * 0.32, skin, 2.0)
	ci.draw_line(front_shoulder, front_fist, skin, r * 0.3, true)
	ci.draw_line(front_shoulder.lerp(front_fist, 0.55), front_fist, leather, r * 0.32, true)
	circle(ci, front_fist, r * 0.22, skin, 1.8)
	ink = keep


## A stun grenade, radius `r` at `c`: an olive body with ribbed segments, the
## lever and pin on top, a yellow lightning flash on it.
static func stun_grenade(ci: CanvasItem, c: Vector2, r: float) -> void:
	ellipse(ci, c, r * 0.72, r * 0.9, Color(0.38, 0.45, 0.22), 1.4)
	for k in 2:
		var y: float = (float(k) - 0.5) * r * 0.6
		ci.draw_line(c + Vector2(-r * 0.66, y), c + Vector2(r * 0.66, y), Color(0.25, 0.3, 0.14), maxf(1.0, r * 0.1), true)
	rect_outlined(ci, Rect2(c + Vector2(-r * 0.3, -r * 1.22), Vector2(r * 0.6, r * 0.38)), Color(0.6, 0.6, 0.62), 1.2)
	ci.draw_line(c + Vector2(r * 0.25, -r * 1.12), c + Vector2(r * 0.8, -r * 0.3), Color(0.7, 0.7, 0.72), maxf(1.2, r * 0.16), true)
	ci.draw_arc(c + Vector2(-r * 0.45, -r * 1.12), r * 0.24, 0.0, TAU, 12, Color(0.85, 0.8, 0.3), maxf(1.0, r * 0.1), true)
	ci.draw_colored_polygon(PackedVector2Array([c + Vector2(r * 0.12, -r * 0.5), c + Vector2(-r * 0.22, r * 0.08),
		c + Vector2(0.0, r * 0.08), c + Vector2(-r * 0.12, r * 0.55), c + Vector2(r * 0.24, -r * 0.08),
		c + Vector2(0.02, -r * 0.08)]), Color(1.0, 0.9, 0.2))


## A relic as a medallion: a dark disc with a gold rim and the relic's own
## glyph. `frac` 0..1 fills a ring round it clockwise from the top (a timer
## relic's clock); `count` >= 0 is shown in a little badge at its foot (cards
## in the window, gold toward the Ledger's double). `glow` > 0: it just fired.
## `empty`: the relic's token is away from it (the Abyssal Pearl down in the
## purse), so the medal shows the empty setting.
static func relic_medal(ci: CanvasItem, id: String, c: Vector2, r: float, frac: float = 0.0, count: int = -1,
		glow: float = 0.0, t: float = 0.0, empty: bool = false) -> void:
	if glow > 0.0:
		ci.draw_circle(c, r * (1.25 + 0.25 * (1.0 - glow)), Color(1.0, 0.92, 0.55, 0.45 * glow))
	ci.draw_circle(c, r, Color(0.13, 0.11, 0.16))
	ci.draw_arc(c, r, 0.0, TAU, 40, Color(0.78, 0.62, 0.3), 2.5, true)
	if frac > 0.0:
		ci.draw_arc(c, r + 4.0, -PI * 0.5, -PI * 0.5 + TAU * frac, 48, Color(1.0, 0.86, 0.4), 4.0, true)
	_relic_glyph(ci, id, c, r * 0.62, t, empty)
	if count >= 0:
		var b := c + Vector2(r * 0.72, r * 0.72)
		ci.draw_circle(b, r * 0.36, Color(0.95, 0.85, 0.5))
		ci.draw_arc(b, r * 0.36, 0.0, TAU, 20, OUTLINE, 1.5, true)
		ci.draw_string(ThemeDB.fallback_font, b + Vector2(-r * 0.36, r * 0.17), str(count), HORIZONTAL_ALIGNMENT_CENTER,
			r * 0.72, int(maxf(9.0, r * 0.48)), Color(0.15, 0.1, 0.05))


static func _relic_glyph(ci: CanvasItem, id: String, c: Vector2, s: float, t: float, empty: bool = false) -> void:
	var gold := Color(0.98, 0.79, 0.26)
	match id:
		"whetstone":
			# a grey stone with a blade laid across it
			ellipse(ci, c + Vector2(0, s * 0.35), s * 0.85, s * 0.35, Color(0.55, 0.56, 0.6), 1.4)
			ci.draw_line(c + Vector2(-s * 0.7, s * 0.2), c + Vector2(s * 0.75, -s * 0.75), Color(0.85, 0.88, 0.92), s * 0.2, true)
			ci.draw_line(c + Vector2(-s * 0.7, -s * 0.05), c + Vector2(-s * 0.35, s * 0.4), Color(0.7, 0.5, 0.25), s * 0.16, true)
		"tortoise_shell":
			ellipse(ci, c, s * 0.9, s * 0.7, Color(0.45, 0.6, 0.3), 1.4)
			for k in 3:
				ci.draw_circle(c + Vector2((float(k) - 1.0) * s * 0.42, -s * 0.05), s * 0.2, Color(0.62, 0.78, 0.4))
		"metronome":
			poly(ci, PackedVector2Array([c + Vector2(-s * 0.6, s * 0.8), c + Vector2(s * 0.6, s * 0.8),
				c + Vector2(s * 0.18, -s * 0.85), c + Vector2(-s * 0.18, -s * 0.85)]), Color(0.6, 0.38, 0.2), 1.4)
			var sw: float = sin(t * 4.0) * 0.5
			ci.draw_line(c + Vector2(0, s * 0.55), c + Vector2(0, s * 0.55) + Vector2.from_angle(-PI * 0.5 + sw) * s * 1.2,
				Color(0.9, 0.9, 0.9), s * 0.12, true)
			coin(ci, c + Vector2(s * 0.55, s * 0.55), s * 0.32)
		"sleight":
			for k in 3:
				var ang: float = (float(k) - 1.0) * 0.35
				var pts := PackedVector2Array()
				for v in [Vector2(-0.35, -0.6), Vector2(0.35, -0.6), Vector2(0.35, 0.6), Vector2(-0.35, 0.6)]:
					pts.append(c + (v * s).rotated(ang) + Vector2(0, s * 0.1))
				poly(ci, pts, Color(0.95, 0.95, 0.9) if k == 1 else Color(0.3, 0.42, 0.72), 1.2)
		"hourglass":
			poly(ci, PackedVector2Array([c + Vector2(-s * 0.55, -s * 0.85), c + Vector2(s * 0.55, -s * 0.85),
				c + Vector2(s * 0.08, 0), c + Vector2(s * 0.55, s * 0.85), c + Vector2(-s * 0.55, s * 0.85),
				c + Vector2(-s * 0.08, 0)]), Color(0.85, 0.9, 0.95, 0.85), 1.4)
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-s * 0.38, s * 0.8), c + Vector2(s * 0.38, s * 0.8),
				c + Vector2(0, s * 0.3)]), Color(0.92, 0.75, 0.4))
		"ledger":
			rect_outlined(ci, Rect2(c + Vector2(-s * 0.7, -s * 0.75), Vector2(s * 1.1, s * 1.4)), Color(0.45, 0.25, 0.2), 1.4)
			for k in 3:
				ci.draw_line(c + Vector2(-s * 0.5, -s * 0.4 + s * 0.3 * float(k)), c + Vector2(s * 0.2, -s * 0.4 + s * 0.3 * float(k)),
					Color(0.9, 0.85, 0.7), 1.2, true)
			coin(ci, c + Vector2(s * 0.5, s * 0.5), s * 0.34)
		"lucky7":
			# the seven of hearts: a white card, a red 7 in the corner, a heart
			var card := Rect2(c + Vector2(-s * 0.62, -s * 0.85), Vector2(s * 1.24, s * 1.7))
			rect_outlined(ci, card, Color(0.97, 0.96, 0.92), 1.4)
			var red := Color(0.85, 0.12, 0.15)
			ci.draw_string(ThemeDB.fallback_font, card.position + Vector2(s * 0.08, s * 0.5), "7",
				HORIZONTAL_ALIGNMENT_LEFT, -1, int(maxf(8.0, s * 0.62)), red)
			var hc := c + Vector2(s * 0.1, s * 0.2)
			var hr := s * 0.24
			ci.draw_circle(hc + Vector2(-hr * 0.7, -hr * 0.3), hr, red)
			ci.draw_circle(hc + Vector2(hr * 0.7, -hr * 0.3), hr, red)
			ci.draw_colored_polygon(PackedVector2Array([hc + Vector2(-hr * 1.62, -hr * 0.05),
				hc + Vector2(hr * 1.62, -hr * 0.05), hc + Vector2(0, hr * 1.7)]), red)
		"field_dressing":
			ci.draw_circle(c, s * 0.85, Color(0.95, 0.94, 0.9))
			ci.draw_rect(Rect2(c + Vector2(-s * 0.18, -s * 0.6), Vector2(s * 0.36, s * 1.2)), Color(0.85, 0.15, 0.15))
			ci.draw_rect(Rect2(c + Vector2(-s * 0.6, -s * 0.18), Vector2(s * 1.2, s * 0.36)), Color(0.85, 0.15, 0.15))
		"satchel":
			# a leather bag, flap down, with a card sticking out of the top
			var leather := Color(0.55, 0.34, 0.18)
			var cd := PackedVector2Array()
			for v in [Vector2(-0.18, -0.95), Vector2(0.32, -0.85), Vector2(0.22, -0.1), Vector2(-0.28, -0.2)]:
				cd.append(c + v * s)
			poly(ci, cd, Color(0.95, 0.95, 0.9), 1.2)
			ci.draw_line(c + Vector2(-0.08, -0.72) * s, c + Vector2(0.2, -0.66) * s, Color(0.85, 0.15, 0.15), maxf(1.0, s * 0.08), true)
			poly(ci, PackedVector2Array([c + Vector2(-0.8, -0.3) * s, c + Vector2(0.8, -0.3) * s,
				c + Vector2(0.7, 0.85) * s, c + Vector2(-0.7, 0.85) * s]), leather, 1.4)
			poly(ci, PackedVector2Array([c + Vector2(-0.82, -0.32) * s, c + Vector2(0.82, -0.32) * s,
				c + Vector2(0.55, 0.25) * s, c + Vector2(0.0, 0.38) * s, c + Vector2(-0.55, 0.25) * s]),
				leather.darkened(0.25), 1.2)
			ci.draw_circle(c + Vector2(0.0, 0.3) * s, s * 0.11, gold)
		"food_chain":
			# a big fish about to swallow a small one
			var big := c + Vector2(-s * 0.15, s * 0.05)
			poly(ci, PackedVector2Array([big + Vector2(-s * 0.75, 0), big + Vector2(-s * 1.0, -s * 0.38),
				big + Vector2(-s * 1.0, s * 0.38)]), Color(0.35, 0.55, 0.75), 1.2)
			ellipse(ci, big, s * 0.62, s * 0.42, Color(0.45, 0.68, 0.88), 1.3)
			ci.draw_colored_polygon(PackedVector2Array([big + Vector2(s * 0.62, -s * 0.02), big + Vector2(s * 0.2, -s * 0.18),
				big + Vector2(s * 0.2, s * 0.14)]), Color(0.13, 0.11, 0.16))
			ci.draw_circle(big + Vector2(s * 0.18, -s * 0.2), s * 0.07, Color(0.1, 0.08, 0.1))
			var small := c + Vector2(s * 0.72, -s * 0.05)
			ellipse(ci, small, s * 0.24, s * 0.15, Color(0.95, 0.65, 0.3), 1.0)
			poly(ci, PackedVector2Array([small + Vector2(s * 0.2, 0), small + Vector2(s * 0.38, -s * 0.14),
				small + Vector2(s * 0.38, s * 0.14)]), Color(0.9, 0.55, 0.25), 1.0)
		"gambler_chip":
			# a gold poker chip: notched rim, a star in the middle
			ci.draw_circle(c, s * 0.9, Color(0.86, 0.66, 0.18))
			for k in 8:
				var ang: float = TAU * float(k) / 8.0
				ci.draw_line(c + Vector2.from_angle(ang) * s * 0.62, c + Vector2.from_angle(ang) * s * 0.88,
					Color(0.98, 0.93, 0.75), s * 0.2, true)
			ci.draw_arc(c, s * 0.9, 0.0, TAU, 28, OUTLINE, 1.4, true)
			ci.draw_circle(c, s * 0.5, gold)
			var star := PackedVector2Array()
			for k in 10:
				var ang2: float = -PI * 0.5 + TAU * float(k) / 10.0
				star.append(c + Vector2.from_angle(ang2) * s * (0.36 if k % 2 == 0 else 0.15))
			ci.draw_colored_polygon(star, Color(0.6, 0.38, 0.08))
		"new_shoes":
			# a green running shoe, laces and a white sole
			var shoe := PackedVector2Array([c + Vector2(-0.8, 0.45) * s, c + Vector2(-0.7, -0.45) * s,
				c + Vector2(-0.25, -0.5) * s, c + Vector2(0.1, -0.05) * s, c + Vector2(0.75, 0.1) * s,
				c + Vector2(0.88, 0.45) * s])
			poly(ci, shoe, Color(0.3, 0.75, 0.35), 1.3)
			ci.draw_rect(Rect2(c + Vector2(-0.82, 0.38) * s, Vector2(1.72, 0.2) * s), Color(0.96, 0.96, 0.92))
			for k in 3:
				var lx: float = -0.5 + 0.18 * float(k)
				ci.draw_line(c + Vector2(lx, -0.32 + 0.1 * float(k)) * s, c + Vector2(lx + 0.2, -0.2 + 0.1 * float(k)) * s,
					Color(0.96, 0.96, 0.92), maxf(1.0, s * 0.08), true)
			for k in 2:
				ci.draw_line(c + Vector2(-1.0, -0.2 + 0.3 * float(k)) * s, c + Vector2(-0.85, -0.2 + 0.3 * float(k)) * s,
					Color(0.7, 1.0, 0.7, 0.8), maxf(1.0, s * 0.07), true)
		"altar":
			# a stone slab on a plinth, a red drop on top
			rect_outlined(ci, Rect2(c + Vector2(-0.35, -0.05) * s, Vector2(0.7, 0.8) * s), Color(0.5, 0.48, 0.46), 1.2)
			rect_outlined(ci, Rect2(c + Vector2(-0.85, -0.35) * s, Vector2(1.7, 0.35) * s), Color(0.62, 0.6, 0.56), 1.2)
			var drop := c + Vector2(0, -0.62) * s
			ci.draw_circle(drop, s * 0.18, Color(0.82, 0.1, 0.14))
			ci.draw_colored_polygon(PackedVector2Array([drop + Vector2(-s * 0.17, -s * 0.04), drop + Vector2(s * 0.17, -s * 0.04),
				drop + Vector2(0, -s * 0.36)]), Color(0.82, 0.1, 0.14))
		"stun_grenade":
			stun_grenade(ci, c + Vector2(0, s * 0.12), s * 0.72)
		"insults":
			# a closed book, a red scrawl on its cover
			rect_outlined(ci, Rect2(c + Vector2(-0.7, -0.85) * s, Vector2(1.4, 1.7) * s), Color(0.38, 0.18, 0.3), 1.4)
			ci.draw_rect(Rect2(c + Vector2(-0.7, -0.85) * s, Vector2(0.22, 1.7) * s), Color(0.25, 0.1, 0.2))
			var scrawl := PackedVector2Array()
			for k in 7:
				scrawl.append(c + Vector2(-0.3 + 0.13 * float(k), -0.1 + (0.18 if k % 2 == 0 else -0.18)) * s)
			ci.draw_polyline(scrawl, Color(0.95, 0.3, 0.25), maxf(1.2, s * 0.12), true)
			ci.draw_string(ThemeDB.fallback_font, c + Vector2(-0.2, -0.38) * s, "!#@", HORIZONTAL_ALIGNMENT_LEFT, -1,
				int(maxf(7.0, s * 0.4)), Color(0.98, 0.82, 0.4))
		"recycle_bin":
			# a blue bin, three chasing arrows on it
			poly(ci, PackedVector2Array([c + Vector2(-0.65, -0.55) * s, c + Vector2(0.65, -0.55) * s,
				c + Vector2(0.5, 0.85) * s, c + Vector2(-0.5, 0.85) * s]), Color(0.25, 0.5, 0.85), 1.3)
			rect_outlined(ci, Rect2(c + Vector2(-0.78, -0.78) * s, Vector2(1.56, 0.24) * s), Color(0.2, 0.42, 0.75), 1.2)
			for k in 3:
				var ang3: float = -PI * 0.5 + TAU * float(k) / 3.0
				var ac := c + Vector2(0, 0.18) * s
				ci.draw_arc(ac, s * 0.36, ang3 + 0.25, ang3 + 1.75, 8, Color(0.92, 0.97, 1.0), maxf(1.2, s * 0.1), true)
				var tip := ac + Vector2.from_angle(ang3 + 1.75) * s * 0.36
				ci.draw_circle(tip, s * 0.08, Color(0.92, 0.97, 1.0))
		"fuel":
			flame_tongue(ci, c + Vector2(0, s * 0.7), c + Vector2(0, -s * 0.95), s * 0.55, t, 1.0)
		"warhorn":
			var horn := PackedVector2Array()
			for k in 9:
				var u := float(k) / 8.0
				horn.append(c + Vector2(-s * 0.8 + s * 1.5 * u, s * 0.4 - s * 0.6 * u * u - s * 0.12 * (1.0 - u)))
			for k in range(8, -1, -1):
				var u2 := float(k) / 8.0
				horn.append(c + Vector2(-s * 0.8 + s * 1.5 * u2, s * 0.4 - s * 0.6 * u2 * u2 + s * (0.1 + 0.35 * u2)))
			poly(ci, horn, Color(0.9, 0.84, 0.66), 1.4)
			ci.draw_line(c + Vector2(-s * 0.1, -s * 0.2), c + Vector2(-s * 0.1, s * 0.6), gold, s * 0.12, true)
		"abyssal_pearl":
			# an open clam: the upper valve tipped back, the lower one holding the
			# pearl (or, while the pearl is down in the purse, a dark hollow)
			var shell := Color(0.3, 0.52, 0.6)
			var up := PackedVector2Array()
			var low := PackedVector2Array()
			for k in 13:
				var a: float = PI * float(k) / 12.0
				up.append(c + Vector2(-cos(a) * s * 0.78, -s * 0.02 - sin(a) * s * 0.62))
				low.append(c + Vector2(-cos(a) * s * 0.92, s * 0.18 + sin(a) * s * 0.66))
			poly(ci, up, shell.darkened(0.35), 1.2)
			poly(ci, low, shell, 1.2)
			for k in 5:
				var a2: float = PI * (0.2 + 0.15 * float(k))
				ci.draw_line(c + Vector2(0, s * 0.3), c + Vector2(-cos(a2) * s * 0.8, s * 0.18 + sin(a2) * s * 0.58),
					shell.lightened(0.25), maxf(1.0, s * 0.07), true)
			if empty:
				ellipse(ci, c + Vector2(0, s * 0.14), s * 0.32, s * 0.12, Color(0.06, 0.05, 0.1), 1.0)
			else:
				pearl(ci, c + Vector2(0, s * 0.02), s * 0.36)
		"spyglass":
			# a brass telescope, three sections, lens at the wide end
			var brass := Color(0.86, 0.66, 0.26)
			var ax := Vector2(1.0, -0.62).normalized()
			var nrm := ax.orthogonal()
			var base := c - ax * s * 0.85
			for k in 3:
				var a0 := base + ax * s * 0.55 * float(k)
				var a1 := a0 + ax * s * 0.6
				var w := s * (0.2 + 0.09 * float(k))
				poly(ci, PackedVector2Array([a0 + nrm * w, a1 + nrm * w, a1 - nrm * w, a0 - nrm * w]),
					brass.darkened(0.12 * float(2 - k)), 1.2)
			var lens := base + ax * s * 1.7
			ci.draw_circle(lens, s * 0.3, Color(0.55, 0.8, 0.95))
			ci.draw_arc(lens, s * 0.3, 0.0, TAU, 20, OUTLINE, 1.4, true)
			ci.draw_circle(lens + Vector2(-s * 0.08, -s * 0.08), s * 0.08, Color(1, 1, 1, 0.8))
		"hive_shard":
			for k in 3:
				var hc := c + Vector2.from_angle(-PI * 0.5 + TAU * float(k) / 3.0) * s * 0.42
				var hex := PackedVector2Array()
				for j in 6:
					hex.append(hc + Vector2.from_angle(TAU * float(j) / 6.0) * s * 0.4)
				poly(ci, hex, Color(0.85, 0.3, 0.18), 1.2)
		_:
			ci.draw_circle(c, s * 0.5, gold)


## A Dominion card's picture: a banner on a pole, a sword (Puissance) or a
## shield (Armor) on the cloth, a glow behind.
static func dominion_banner(ci: CanvasItem, r: float, t: float, stat: String) -> void:
	var col := Color(0.82, 0.22, 0.2) if stat == "puissance" else Color(0.32, 0.5, 0.85)
	ci.draw_circle(Vector2(0, -r * 0.1), r * 1.05, Color(col.r, col.g, col.b, 0.18))
	ci.draw_line(Vector2(-r * 0.7, r * 1.0), Vector2(-r * 0.7, -r * 1.1), Color(0.5, 0.34, 0.18), r * 0.1, true)
	ci.draw_circle(Vector2(-r * 0.7, -r * 1.12), r * 0.1, Color(0.98, 0.79, 0.26))
	var cloth := PackedVector2Array()
	for i in 7:
		var u := float(i) / 6.0
		cloth.append(Vector2(-r * 0.66 + r * 1.4 * u, -r * 1.0 + sin(t * 3.0 + u * 5.0) * r * 0.05 * u))
	cloth.append(Vector2(r * 0.74, r * 0.45))
	cloth.append(Vector2(r * 0.04, r * 0.15))
	cloth.append(Vector2(-r * 0.66, r * 0.45))
	poly(ci, cloth, col, 1.8)
	var e := Vector2(0.04 * r, -r * 0.35)
	if stat == "puissance":
		ci.draw_line(e + Vector2(-r * 0.32, r * 0.32), e + Vector2(r * 0.34, -r * 0.4), Color(0.92, 0.94, 0.97), r * 0.12, true)
		ci.draw_line(e + Vector2(-r * 0.36, r * 0.12), e + Vector2(-r * 0.14, r * 0.36), Color(0.98, 0.79, 0.26), r * 0.1, true)
	else:
		poly(ci, PackedVector2Array([e + Vector2(-r * 0.3, -r * 0.32), e + Vector2(r * 0.3, -r * 0.32),
			e + Vector2(r * 0.26, r * 0.12), e + Vector2(0, r * 0.38), e + Vector2(-r * 0.26, r * 0.12)]),
			Color(0.86, 0.9, 0.96), 1.6)


## A pearl: lilac in its shadow, near white where the light falls, a sharp
## glint and a faint pink rim.
static func pearl(ci: CanvasItem, c: Vector2, r: float) -> void:
	ci.draw_circle(c, r, Color(0.72, 0.7, 0.88))
	ci.draw_circle(c + Vector2(-r * 0.12, -r * 0.14), r * 0.8, Color(0.88, 0.87, 0.97))
	ci.draw_circle(c + Vector2(-r * 0.22, -r * 0.24), r * 0.5, Color(0.97, 0.96, 1.0))
	ci.draw_arc(c, r * 0.9, PI * 0.1, PI * 0.75, 12, Color(1.0, 0.78, 0.86, 0.6), maxf(1.0, r * 0.12), true)
	ci.draw_circle(c + Vector2(-r * 0.38, -r * 0.4), r * 0.18, Color(1, 1, 1))
	ci.draw_arc(c, r, 0.0, TAU, 24, Color(0.36, 0.33, 0.5), maxf(1.0, r * 0.1), true)


## A warning sign that is also a letter, centred on `c`, `h` tall:
##   ⚠  a filled triangle with a mark down its middle;
##   A  the sides run on past the base, so the base is an A's crossbar and the
##      overrun its feet;
##   i  the mark is dot / bar / dot: read from the top it is an i (the tittle
##      over the stem), read from the bottom a "!" (the stem over its point).
## `rot` turns the whole thing about `c` (-PI/2 points the apex left).
## `spread` is how fast the sides open: half-width per unit of height below the
## apex (0.6 a full sign; about 0.4 sits in a line of text as a letter).
## `stroke` is the rim's width as a fraction of `h`; `mark` scales the dots and
## the stem's width (a narrow glyph needs them bolder to read at all).
## `foot` is where the feet end (0.5 = the bottom of the `h` box; more runs the
## legs on further, as a letter's descender would). `ends` shapes the apex and
## the feet: "round", "flat" (cut level, to sit among a typeface's letters) or
## "sharp" (drawn to points).
## `one_dot` keeps only the base-side dot and runs the stem toward the apex:
## turned apex-down (rot PI) the mark is a plain i.
static func warning_glyph(ci: CanvasItem, c: Vector2, h: float, fill: Color, ink_col: Color,
		rot: float = 0.0, spread: float = 0.6, stroke: float = 0.085, mark: float = 1.0, foot: float = 0.5, ends := "round", one_dot := false) -> void:
	var at := func(x: float, y: float) -> Vector2: return c + Vector2(x, y).rotated(rot) * h
	var t: float = stroke * h
	var apex_y := -0.5
	var base_y := 0.3
	var foot_y := foot
	var bw: float = (base_y - apex_y) * spread
	var fw: float = (foot_y - apex_y) * spread
	var apex: Vector2 = at.call(0.0, apex_y)
	var bl: Vector2 = at.call(-bw, base_y)
	var br: Vector2 = at.call(bw, base_y)
	var fl: Vector2 = at.call(-fw, foot_y)
	var fr: Vector2 = at.call(fw, foot_y)
	ci.draw_colored_polygon(PackedVector2Array([apex, br, bl]), fill)
	if ends == "flat":
		# the legs as one outline, the way a typeface cuts its A: the outer edges
		# meet in a short level cut at the apex, the inner edges in a point under
		# it, and the feet are cut level; the crossbar ends inside the legs
		var hw: float = stroke * 0.5 * sqrt(1.0 + spread * spread)  # half a leg, measured level
		var y0: float = apex_y - stroke * 0.5
		var y1: float = foot_y + stroke * 0.5
		var top: float = hw - spread * stroke * 0.5
		var out1: float = spread * (y1 - apex_y) + hw
		var in1: float = spread * (y1 - apex_y) - hw
		ci.draw_colored_polygon(PackedVector2Array([at.call(-top, y0), at.call(top, y0),
				at.call(out1, y1), at.call(in1, y1), at.call(0.0, apex_y + hw / spread),
				at.call(-in1, y1), at.call(-out1, y1)]), ink_col)
		ci.draw_line(bl, br, ink_col, t, true)
	elif ends == "sharp":
		# the same outline drawn to points: the outer edges meet in a spike at the
		# apex, and each foot is cut square to its leg and drawn out to a point
		var ln: float = sqrt(1.0 + spread * spread)
		var hw: float = stroke * 0.5 * ln
		var dir := Vector2(spread, 1.0) / ln    # down the right leg
		var perp := Vector2(1.0, -spread) / ln  # out of it
		var fc := Vector2(fw, foot_y)            # the right foot's centre
		var outer: Vector2 = fc + perp * stroke * 0.5
		var inner: Vector2 = fc - perp * stroke * 0.5
		var tip: Vector2 = fc + dir * stroke
		ci.draw_colored_polygon(PackedVector2Array([at.call(0.0, apex_y - hw / spread),
				at.call(outer.x, outer.y), at.call(tip.x, tip.y), at.call(inner.x, inner.y),
				at.call(0.0, apex_y + hw / spread),
				at.call(-inner.x, inner.y), at.call(-tip.x, tip.y), at.call(-outer.x, outer.y)]), ink_col)
		ci.draw_line(bl, br, ink_col, t, true)
	else:
		# legs apex -> feet, then the crossbar; round joints and ends
		for seg in [[apex, fl], [apex, fr], [bl, br]]:
			ci.draw_line(seg[0], seg[1], ink_col, t, true)
		for p in [apex, fl, fr, bl, br]:
			ci.draw_circle(p, t * 0.5, ink_col)
	# the mark: dot, stem, dot, with clear air between them so neither end
	# reads as part of the stem
	var d: float = 0.05 * mark
	var sw: float = 0.085 * mark  # stem width
	if not one_dot:
		ci.draw_circle(at.call(0.0, -0.205), d * h, ink_col)
	# with one dot the stem takes the apex dot's place, and the whole i sits a
	# little toward the apex so its dot clears the bar
	var lift: float = -0.035 if one_dot else 0.0
	var s0: Vector2 = at.call(0.0, (-0.17 if one_dot else -0.065) + lift)
	var s1: Vector2 = at.call(0.0, 0.055 + lift)
	ci.draw_line(s0, s1, ink_col, sw * h, true)
	ci.draw_circle(s0, sw * 0.5 * h, ink_col)
	ci.draw_circle(s1, sw * 0.5 * h, ink_col)
	ci.draw_circle(at.call(0.0, 0.19 + lift), d * h, ink_col)


## A side's per-fight scaling, centred on `at`: a red sword with its
## Puissance, a steel shield with its Armor. Either is left out at zero.
static func scaling_badges(ci: CanvasItem, at: Vector2, p: float, a: float) -> void:
	var font := ThemeDB.fallback_font
	var items: Array = []
	if p != 0.0:
		items.append(["p", p])
	if a != 0.0:
		items.append(["a", a])
	if items.is_empty():
		return
	var step := 38.0
	var x0: float = at.x - step * float(items.size() - 1) * 0.5
	for i in items.size():
		var c := Vector2(x0 + step * float(i), at.y)
		var pill := Rect2(c + Vector2(-17.0, -9.0), Vector2(34.0, 18.0))
		ci.draw_rect(pill, Color(0.08, 0.07, 0.1, 0.88), true)
		var ic := c + Vector2(-8.0, 0.0)
		if String(items[i][0]) == "p":
			# sword: blade, crossguard, grip
			ci.draw_line(ic + Vector2(-4.0, 5.0), ic + Vector2(4.0, -5.0), Color(0.95, 0.42, 0.35), 2.2, true)
			ci.draw_line(ic + Vector2(-5.0, 1.0), ic + Vector2(-1.0, 5.0), Color(0.9, 0.75, 0.4), 2.0, true)
			ci.draw_rect(pill, Color(0.95, 0.42, 0.35, 0.9), false, 1.5)
		else:
			# shield
			ci.draw_colored_polygon(PackedVector2Array([ic + Vector2(-5.0, -5.0), ic + Vector2(5.0, -5.0),
				ic + Vector2(4.0, 2.0), ic + Vector2(0.0, 6.0), ic + Vector2(-4.0, 2.0)]), Color(0.62, 0.75, 0.95))
			ci.draw_rect(pill, Color(0.62, 0.75, 0.95, 0.9), false, 1.5)
		var v: float = float(items[i][1])
		ci.draw_string(font, c + Vector2(0.0, 5.0), ("%d" % int(v)) if v == floorf(v) else ("%.1f" % v),
			HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.96, 0.96, 0.92))


## The purple poison marker on a unit or tower: the counter, with a ring that
## empties as the next tick approaches (left is 1 just after a tick, 0 at it).
static func poison_badge(ci: CanvasItem, at: Vector2, amount: float, left: float) -> void:
	var purple := Color(0.62, 0.3, 0.85)
	ci.draw_circle(at, 8.0, Color(0.12, 0.08, 0.16, 0.9))
	ci.draw_arc(at, 8.0, -PI * 0.5, -PI * 0.5 + TAU * clampf(1.0 - left, 0.0, 1.0), 20, purple, 2.2, true)
	# rounded, as the card rounds an upgraded copy's (12.5: 13)
	ci.draw_string(ThemeDB.fallback_font, at + Vector2(-8.0, 4.0), "%d" % roundi(amount),
		HORIZONTAL_ALIGNMENT_CENTER, 16.0, 10, Color(0.86, 0.7, 1.0))


const KRAKEN_PURPLE := Color(0.72, 0.3, 0.95)
const KRAKEN_PINK := Color(1.0, 0.45, 0.85)


## One kraken tentacle, rising out of the ground and arching over to its head.
##   base    where it leaves the ground
##   ground  the point on the ground under its head
##   lift    how high the head is held, arch  how high the middle bows (px)
##   aim     unit vector the horn points along
##   sway    sideways wobble (px), out  0..1 how much of it is above ground
static func kraken_arm(ci: CanvasItem, base: Vector2, ground: Vector2, lift: float, arch: float, aim: Vector2,
		tile: float, col: Color, t: float, sway: float = 0.0, out: float = 1.0, ink_col: Color = OUTLINE) -> void:
	var keep := ink
	ink = ink_col
	# the hole it lives in (drawn as a shape, not through draw_set_transform,
	# which would throw away whatever transform the caller set)
	ellipse(ci, base, tile * 0.5, tile * 0.25, Color(0.05, 0.04, 0.1, 0.55), 0.0)
	if out <= 0.02:
		ink = keep
		return
	var g1 := base.lerp(ground, out)
	var along := g1 - base
	var side := Vector2(-along.y, along.x).normalized() if along.length() > 1.0 else Vector2.RIGHT
	var n := 12
	var pts := PackedVector2Array()
	var widths: Array = []
	for i in n + 1:
		var f := float(i) / float(n)
		var h: float = (sin(PI * pow(f, 0.85)) * arch + f * lift) * out
		var wob: float = sin(t * 2.2 + f * 3.0) * tile * 0.06 * f
		pts.append(base.lerp(g1, f * f * (3.0 - 2.0 * f)) + Vector2(wob, -h) + side * sway * sin(PI * f))
		widths.append(tile * (0.66 - 0.3 * f) * (0.55 + 0.45 * out))
	for i in n:
		ci.draw_line(pts[i], pts[i + 1], ink, float(widths[i]) + 5.0, true)
		ci.draw_circle(pts[i + 1], (float(widths[i + 1]) + 5.0) * 0.5, ink)
	for i in n:
		ci.draw_line(pts[i], pts[i + 1], col, float(widths[i]), true)
		ci.draw_circle(pts[i + 1], float(widths[i + 1]) * 0.5, col)
	# paler underside and a few suckers
	var pale := col.lightened(0.4)
	for i in n:
		var off := Vector2(0.0, float(widths[i]) * 0.2)
		ci.draw_line(pts[i] + off, pts[i + 1] + off, pale, float(widths[i]) * 0.34, true)
	for i in range(2, n - 1, 2):
		ci.draw_circle(pts[i] + Vector2(0.0, -float(widths[i]) * 0.2), tile * 0.045, col.darkened(0.3))
	# head, eye and horn
	var head: Vector2 = pts[n]
	var hr: float = tile * 0.3 * (0.55 + 0.45 * out)
	var hb := head + aim * hr * 0.6
	var tip := head + aim * (hr + tile * 0.8)
	var nrm := Vector2(-aim.y, aim.x) * tile * 0.15
	var mid := hb.lerp(tip, 0.38)
	poly(ci, PackedVector2Array([hb + nrm, tip, hb - nrm]), Color(0.97, 0.96, 0.92), 2.0)
	poly(ci, PackedVector2Array([hb + nrm, mid + nrm * 0.62, mid - nrm * 0.62, hb - nrm]), KRAKEN_PURPLE, 0.0)
	circle(ci, head, hr, col.lightened(0.12), 2.2)
	ci.draw_circle(head + Vector2(0.0, -hr * 0.25), hr * 0.34, Color(0.8, 0.92, 0.35))
	ci.draw_circle(head + Vector2(0.0, -hr * 0.25) + aim * hr * 0.1, hr * 0.16, Color(0.06, 0.05, 0.08))
	ink = keep


## A sunk tentacle: only the horn is left sticking out of its hole.
static func kraken_stub(ci: CanvasItem, base: Vector2, tile: float) -> void:
	ellipse(ci, base, tile * 0.5, tile * 0.25, Color(0.05, 0.04, 0.1, 0.55), 0.0)
	var w: float = tile * 0.15
	var top := base + Vector2(tile * 0.08, -tile * 0.7)
	var a := base + Vector2(-w, 0.0)
	var b := base + Vector2(w, 0.0)
	poly(ci, PackedVector2Array([a, top, b]), Color(0.97, 0.96, 0.92), 2.0)
	poly(ci, PackedVector2Array([a, a.lerp(top, 0.38), b.lerp(top, 0.38), b]), KRAKEN_PURPLE, 0.0)


## The kraken's head, seen from above, drawn facing +x in a whirlpool (the caller
## rotates it to face the player's board). pose: "rise" 0..1 how far it is out
## of the water, "mouth" 0..1 how wide the jaws are.
static func kraken_head(ci: CanvasItem, r: float, t: float, pose: Dictionary = {}, ink_col: Color = OUTLINE,
		col: Color = Color(0.2, 0.36, 0.78)) -> void:
	var keep := ink
	ink = ink_col
	var rise: float = clampf(float(pose.get("rise", 1.0)), 0.0, 1.0)
	var mouth: float = clampf(float(pose.get("mouth", 0.0)), 0.0, 1.0)
	# the whirlpool
	ci.draw_circle(Vector2.ZERO, r * 1.55, Color(0.05, 0.08, 0.2, 0.45))
	for i in 4:
		var rr: float = r * (0.7 + 0.28 * float(i))
		var a0: float = t * (1.6 - 0.25 * float(i)) + float(i) * 1.9
		ci.draw_arc(Vector2.ZERO, rr, a0, a0 + 2.2, 20, Color(0.6, 0.75, 1.0, 0.4), 2.0, true)
		ci.draw_arc(Vector2.ZERO, rr, a0 + PI, a0 + PI + 1.6, 16, Color(0.6, 0.75, 1.0, 0.25), 2.0, true)
	if rise <= 0.02:
		ink = keep
		return
	var R: float = r * rise
	var dark := col.darkened(0.45)
	var magenta := Color(0.86, 0.16, 0.52)
	# the crown of spines, fanned out behind the head
	for i in 7:
		var a: float = deg_to_rad(105.0 + 25.0 * float(i)) + sin(t * 1.3 + float(i)) * 0.04
		var d := Vector2(cos(a), sin(a))
		var n := Vector2(-d.y, d.x) * R * 0.17
		var c := Vector2(-R * 0.1, 0.0)
		poly(ci, PackedVector2Array([c + d * R * 0.5 + n, c + d * R * (1.3 + 0.12 * float(i % 2)), c + d * R * 0.5 - n]), dark, 2.0)
	ellipse(ci, Vector2(-R * 0.15, 0.0), R * 0.82, R * 0.74, magenta, 2.4)
	ellipse(ci, Vector2(-R * 0.3, 0.0), R * 0.55, R * 0.5, col.darkened(0.2), 0.0)
	# the two long horns sweeping forward
	for s in [-1.0, 1.0]:
		poly(ci, PackedVector2Array([Vector2(R * 0.25, s * R * 0.32), Vector2(R * 0.3, s * R * 1.0),
			Vector2(R * 1.2, s * R * 1.15), Vector2(R * 0.55, s * R * 0.7), Vector2(R * 0.5, s * R * 0.3)]), dark, 2.0)
	ellipse(ci, Vector2(R * 0.3, 0.0), R * 0.52, R * 0.44, col, 2.4)
	# the mouth: magenta gums, a dark throat and a ring of fangs
	var mc := Vector2(R * 0.72, 0.0)
	var mx: float = R * (0.2 + 0.1 * mouth)
	var my: float = R * (0.24 + 0.1 * mouth)
	ellipse(ci, mc, mx + R * 0.06, my + R * 0.06, magenta, 2.2)
	ellipse(ci, mc, mx * 0.7, my * 0.7, Color(0.12, 0.03, 0.1), 0.0)
	for i in 8:
		var a: float = TAU * (float(i) + 0.5) / 8.0
		var rim := mc + Vector2(cos(a) * mx, sin(a) * my)
		var tn := Vector2(-sin(a), cos(a)) * R * 0.06
		poly(ci, PackedVector2Array([rim + tn, mc + (rim - mc) * 0.45, rim - tn]), Color(0.98, 0.97, 0.93), 1.0)
	for s in [-1.0, 1.0]:
		ci.draw_circle(Vector2(R * 0.36, s * R * 0.25), R * 0.09, Color(1.0, 0.2, 0.2, 0.35))
		ci.draw_circle(Vector2(R * 0.36, s * R * 0.25), R * 0.05, Color(1.0, 0.25, 0.2))
	ink = keep


## The ballista spider, seen from above and drawn facing +x (the caller rotates
## it to face the player's board). r is the body scale; the legs reach about 2r.
## pose: "move" 0..1 how hard the legs are working, "strike" 0..1 progress of a
## front-leg stab, "side" which front leg (+1 / -1), "reach" how far the stab
## goes (in r), "aim" its angle off straight ahead.
static func spider_boss(ci: CanvasItem, r: float, t: float, pose: Dictionary = {}, ink_col: Color = OUTLINE) -> void:
	var keep := ink
	ink = ink_col
	var move: float = float(pose.get("move", 0.0))
	var strike: float = float(pose.get("strike", 0.0))
	var strike_side: float = float(pose.get("side", 1.0))
	var strike_reach: float = float(pose.get("reach", 2.4))
	var strike_aim: float = float(pose.get("aim", 0.0))
	var leg := Color(0.92, 0.48, 0.16)
	var leg_dark := Color(0.62, 0.26, 0.1)
	var gait: float = 3.0 + 17.0 * move
	var swing: float = 0.05 + 0.2 * move
	# --- eight legs: hip on the thorax, knee out and up, foot far out
	var angles: Array = [32.0, 68.0, 108.0, 144.0]
	for s in [-1.0, 1.0]:
		for i in 4:
			var a: float = deg_to_rad(float(angles[i])) + sin(t * gait + float(i) * 1.7 + (0.0 if s > 0.0 else PI)) * swing
			var hip := Vector2(r * (0.28 - 0.14 * float(i)), s * r * 0.2)
			var out := Vector2(cos(a), s * sin(a))
			var knee := hip + out * r * 0.95
			var foot := hip + out * r * (2.05 - 0.12 * float(i))
			if i == 0 and strike > 0.0 and is_equal_approx(s, strike_side):
				# the stab: knee cocks back, then the foot snaps out along the aim
				var jab: float = sin(clampf(strike, 0.0, 1.0) * PI)
				var aim := Vector2(cos(strike_aim), sin(strike_aim))
				knee = knee.lerp(hip + Vector2(r * 0.5, s * r * 0.75), jab)
				foot = foot.lerp(aim * r * strike_reach, jab)
			ci.draw_line(hip, knee, ink, r * 0.17, true)
			ci.draw_line(hip, knee, leg, r * 0.11, true)
			ci.draw_line(knee, foot, ink, r * 0.12, true)
			ci.draw_line(knee, foot, leg.lightened(0.1), r * 0.07, true)
			ci.draw_circle(knee, r * 0.085, leg_dark)
			ci.draw_circle(foot, r * 0.05, leg_dark)
	# --- abdomen: pale yellow-green with a darker saddle and chevrons
	var belly := Vector2(-r * 0.82, 0)
	ellipse(ci, belly, r * 0.82, r * 0.64, Color(0.8, 0.8, 0.32), 2.6)
	ellipse(ci, belly + Vector2(-r * 0.08, 0), r * 0.5, r * 0.34, Color(0.62, 0.66, 0.22), 0.0)
	for i in 3:
		var cx: float = -r * (0.45 + 0.3 * float(i))
		ci.draw_polyline(PackedVector2Array([Vector2(cx, -r * 0.3), Vector2(cx - r * 0.12, 0), Vector2(cx, r * 0.3)]),
			Color(0.97, 0.96, 0.8), r * 0.05, true)
	circle(ci, Vector2(-r * 1.62, 0), r * 0.1, leg_dark, 1.4)
	# --- thorax and head
	ellipse(ci, Vector2(r * 0.08, 0), r * 0.46, r * 0.38, leg.darkened(0.12), 2.4)
	circle(ci, Vector2(r * 0.52, 0), r * 0.26, leg, 2.2)
	# fangs
	for s in [-1.0, 1.0]:
		poly(ci, PackedVector2Array([Vector2(r * 0.68, s * r * 0.08), Vector2(r * 0.98, s * r * 0.12),
			Vector2(r * 0.72, s * r * 0.2)]), Color(0.22, 0.12, 0.1), 1.2)
	# eyes: two big, two small, each with a glint
	for s in [-1.0, 1.0]:
		ci.draw_circle(Vector2(r * 0.6, s * r * 0.1), r * 0.065, Color(0.06, 0.05, 0.08))
		ci.draw_circle(Vector2(r * 0.62, s * r * 0.085), r * 0.02, Color(1, 1, 1))
		ci.draw_circle(Vector2(r * 0.48, s * r * 0.19), r * 0.04, Color(0.06, 0.05, 0.08))
	ink = keep


## A spiderling: the same animal at pocket size, legs going like mad.
static func _spiderling(ci: CanvasItem, r: float, t: float, facing: float) -> void:
	var f := facing if absf(facing) > 0.01 else 1.0
	var body := Color(0.9, 0.5, 0.18)
	for s in [-1.0, 1.0]:
		for i in 4:
			var a: float = deg_to_rad(35.0 + 36.0 * float(i)) + sin(t * 22.0 + float(i) * 1.6 + (0.0 if s > 0.0 else PI)) * 0.25
			var out := Vector2(cos(a) * f, s * sin(a))
			ci.draw_line(Vector2.ZERO, out * r * 0.9, ink, r * 0.16, true)
			ci.draw_line(out * r * 0.9, out * r * 1.5 + Vector2(0, r * 0.15), ink, r * 0.11, true)
	ellipse(ci, Vector2(-r * 0.45 * f, 0), r * 0.62, r * 0.5, Color(0.8, 0.8, 0.32), 1.8)
	circle(ci, Vector2(r * 0.25 * f, 0), r * 0.38, body, 1.8)
	ci.draw_circle(Vector2(r * 0.42 * f, -r * 0.13), r * 0.09, Color(0.06, 0.05, 0.08))
	ci.draw_circle(Vector2(r * 0.42 * f, r * 0.13), r * 0.09, Color(0.06, 0.05, 0.08))


## A spider egg: a pale silk sac that twitches now and then, anchored by threads.
static func _spideregg(ci: CanvasItem, r: float, t: float) -> void:
	var twitch := sin(t * 3.0) * r * 0.03 + (sin(t * 23.0) * r * 0.03 if fmod(t, 2.4) < 0.3 else 0.0)
	for i in 6:
		var a := TAU * float(i) / 6.0 + 0.3
		ci.draw_line(Vector2(cos(a), sin(a)) * r * 0.7, Vector2(cos(a), sin(a)) * r * 1.5, Color(1, 1, 1, 0.55), 1.4, true)
	ellipse(ci, Vector2(twitch, 0), r * 0.82, r * 1.0, Color(0.95, 0.94, 0.86), 2.2)
	ellipse(ci, Vector2(-r * 0.2 + twitch, -r * 0.3), r * 0.3, r * 0.4, Color(1, 1, 1, 0.7), 0.0)
	for i in 4:
		var p := Vector2(cos(float(i) * 2.3) * r * 0.4 + twitch, sin(float(i) * 1.9 + 0.6) * r * 0.55)
		ci.draw_circle(p, r * 0.09, Color(0.55, 0.42, 0.3, 0.55))


## One tile of webbing: spokes and two rings of silk across the tile's rect.
static func web_tile(ci: CanvasItem, rect: Rect2) -> void:
	var c := rect.get_center()
	var h := rect.size * 0.5
	var silk := Color(1.0, 1.0, 1.0, 0.62)
	ci.draw_rect(rect, Color(1.0, 1.0, 1.0, 0.1), true)
	for i in 8:
		var a := TAU * float(i) / 8.0
		var d := Vector2(cos(a), sin(a))
		var edge: float = minf(h.x / maxf(absf(d.x), 0.001), h.y / maxf(absf(d.y), 0.001))
		ci.draw_line(c, c + d * edge, silk, 1.2, true)
	for ring in [0.42, 0.8]:
		var pts := PackedVector2Array()
		for i in 9:
			var a2 := TAU * float(i) / 8.0
			pts.append(c + Vector2(cos(a2), sin(a2)) * h.x * float(ring))
		ci.draw_polyline(pts, silk, 1.2, true)


## The slingshot trap on a bridge, after the real slingshot spider: a cone of
## silk pulled up off the deck into a point, a single thread from the point
## drawn taut up and away to the anchor, ready to snap. Whatever steps on it
## leaves by air.
## build 0..1: the base threads go down first, then the cone is pulled up out
## of them, then the tension line tightens. Below 1 it is not armed.
static func slingshot_trap(ci: CanvasItem, at: Vector2, tile: float, t: float, build: float = 1.0) -> void:
	var b: float = clampf(build, 0.0, 1.0)
	var silk := Color(1.0, 1.0, 1.0, 0.8)
	var base_f: float = clampf(b / 0.45, 0.0, 1.0)
	var cone_f: float = clampf((b - 0.45) / 0.35, 0.0, 1.0)
	var line_f: float = clampf((b - 0.8) / 0.2, 0.0, 1.0)
	var armed: bool = b >= 1.0
	# armed, the whole thing trembles with the tension in it
	var tremble: Vector2 = Vector2(sin(t * 31.0), cos(t * 27.0)) * tile * 0.02 if armed else Vector2.ZERO
	var rx: float = tile * 0.6
	var ry: float = tile * 0.32
	# the footprint on the deck: a ring of anchor threads, laid one by one
	var n := 11
	var shown := int(ceilf(float(n) * base_f))
	if base_f > 0.05:
		ci.draw_colored_polygon(_ellipse_pts(at, rx * base_f, ry * base_f, 16), Color(1.0, 1.0, 1.0, 0.12 * base_f))
	var apex: Vector2 = at + Vector2(0.0, -tile * 0.95 * cone_f) + tremble
	for i in shown:
		var a: float = TAU * float(i) / float(n)
		var foot: Vector2 = at + Vector2(cos(a) * rx, sin(a) * ry)
		ci.draw_line(foot, apex, Color(1, 1, 1, 0.55), 1.2, true)
		ci.draw_circle(foot, tile * 0.04, silk)
	if cone_f > 0.0:
		# the cone itself: a pale funnel from the front of the ring to the point
		var cone := PackedVector2Array([at + Vector2(-rx * 0.75, ry * 0.3), apex, at + Vector2(rx * 0.75, ry * 0.3),
			at + Vector2(0.0, ry * 0.9)])
		ci.draw_colored_polygon(cone, Color(1.0, 1.0, 1.0, 0.32 * cone_f))
		ci.draw_polyline(PackedVector2Array([cone[0], apex, cone[2]]), silk, 1.6, true)
		ci.draw_line(cone[3], apex, Color(1, 1, 1, 0.6), 1.2, true)
	if line_f > 0.0:
		# the tension line, up and off to where the spider holds it
		var anchor: Vector2 = apex + Vector2(tile * 0.35, -tile * 1.5)
		var mid: Vector2 = apex.lerp(anchor, 0.5) + Vector2(tile * 0.25 * (1.0 - line_f), 0.0)
		ci.draw_polyline(PackedVector2Array([apex, mid, apex.lerp(anchor, line_f)]), silk, 1.4, true)
		if armed:
			ci.draw_circle(anchor, tile * 0.06, Color(0.9, 0.5, 0.18))
			var glow: float = 0.5 + 0.5 * sin(t * 5.0)
			ci.draw_circle(apex, tile * (0.08 + 0.03 * glow), Color(1.0, 1.0, 1.0, 0.6 + 0.3 * glow))


static func _ellipse_pts(c: Vector2, rx: float, ry: float, n: int) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in n:
		var a := TAU * float(i) / float(n)
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	return pts


## Shiesty: a small goblin swallowed by a ragged hood, ears out the sides, eyes
## glinting in the shadow, the loot sack over his shoulder.
static func shiesty(ci: CanvasItem, r: float, facing: float, t: float, ink_col: Color = OUTLINE) -> void:
	var keep := ink
	ink = ink_col
	var f := facing if absf(facing) > 0.01 else 1.0
	var bob := sin(t * 12.0) * r * 0.1
	var skin := Color(0.45, 0.7, 0.32)
	var hood := Color(0.72, 0.58, 0.36)
	var cloak := Color(0.38, 0.28, 0.2)
	# sack, slung behind
	circle(ci, Vector2(-r * 0.85 * f, r * 0.15 + bob), r * 0.42, Color(0.82, 0.7, 0.4), 1.6)
	ci.draw_line(Vector2(-r * 0.6 * f, -r * 0.15 + bob), Vector2(-r * 0.1 * f, -r * 0.2 + bob), cloak.darkened(0.2), r * 0.1, true)
	# feet
	ellipse(ci, Vector2(-r * 0.25 * f, r * 0.95), r * 0.24, r * 0.1, skin.darkened(0.25), 1.2)
	ellipse(ci, Vector2(r * 0.3 * f, r * 0.95), r * 0.24, r * 0.1, skin.darkened(0.25), 1.2)
	# cloak with a ragged hem
	poly(ci, PackedVector2Array([Vector2(-r * 0.4, -r * 0.25 + bob), Vector2(r * 0.4, -r * 0.25 + bob),
		Vector2(r * 0.8, r * 0.7), Vector2(r * 0.5, r * 0.6), Vector2(r * 0.3, r * 0.88), Vector2(r * 0.05, r * 0.66),
		Vector2(-r * 0.2, r * 0.9), Vector2(-r * 0.45, r * 0.62), Vector2(-r * 0.8, r * 0.74)]), cloak, 1.8)
	# a clawed hand creeping out in front
	ci.draw_line(Vector2(r * 0.35 * f, r * 0.1 + bob), Vector2(r * 0.85 * f, r * 0.3 + bob), skin, r * 0.16, true)
	# ears out through the hood
	var head := Vector2(r * 0.1 * f, -r * 0.5 + bob)
	for s in [-1.0, 1.0]:
		poly(ci, PackedVector2Array([head + Vector2(s * r * 0.4, r * 0.05), head + Vector2(s * r * 1.25, -r * 0.5),
			head + Vector2(s * r * 0.45, -r * 0.3)]), skin, 1.6)
		poly(ci, PackedVector2Array([head + Vector2(s * r * 0.52, -r * 0.05), head + Vector2(s * r * 1.0, -r * 0.4),
			head + Vector2(s * r * 0.55, -r * 0.22)]), Color(0.8, 0.45, 0.28), 0.0)
	# hood: a low wide peak pulled down over the face
	poly(ci, PackedVector2Array([head + Vector2(-r * 0.62, r * 0.28), head + Vector2(-r * 0.5, -r * 0.3),
		head + Vector2(r * 0.05 * f, -r * 0.72), head + Vector2(r * 0.5, -r * 0.3), head + Vector2(r * 0.62, r * 0.28),
		head + Vector2(0, r * 0.48)]), hood, 1.8)
	# the face in its shadow: two slit eyes and a smirk
	ellipse(ci, head + Vector2(r * 0.06 * f, r * 0.08), r * 0.36, r * 0.27, Color(0.16, 0.12, 0.1), 0.0)
	for s in [-1.0, 1.0]:
		var e := head + Vector2(s * r * 0.15 + r * 0.06 * f, r * 0.03)
		ci.draw_line(e + Vector2(-r * 0.08, s * r * 0.03 * f), e + Vector2(r * 0.08, -s * r * 0.03 * f), Color(1.0, 0.86, 0.3), r * 0.09, true)
	ci.draw_arc(head + Vector2(r * 0.08 * f, r * 0.12), r * 0.16, 0.25, PI - 0.6, 8, Color(0.85, 0.75, 0.55), 1.2, true)
	ink = keep


## Lizard Soldier: an upright lizardfolk rifleman, side view. Green scaled
## skin with darker scale bumps, a finned crest running back over the skull,
## glowing yellow slit eyes, a long tail; a dark grey sleeveless tunic with
## maroon trim and a maroon sash, grey trousers tied at the shin, clawed feet.
## The rifle is held level at the shoulder; `recoil` 1 -> 0 just after a shot
## kicks it back with a muzzle flash.
static func _lizard(ci: CanvasItem, r: float, t: float, facing: float, recoil: float = 0.0) -> void:
	var f: float = 1.0 if facing >= 0.0 else -1.0
	var bob: float = sin(t * 11.0) * 0.04
	var P := func(x: float, y: float) -> Vector2: return Vector2(x * f * r, (y + bob) * r)
	var D := func(x: float, y: float) -> Vector2: return Vector2(x * f * r, y * r)
	var skin := Color(0.52, 0.78, 0.26)
	var scale_col := skin.darkened(0.25)
	var cloth := Color(0.36, 0.35, 0.34)
	var cloth_dark := Color(0.28, 0.27, 0.27)
	var trim := Color(0.5, 0.16, 0.18)
	var lw: float = maxf(1.0, r * 0.05)
	# tail: thick at the hip, tapering, curling up at the tip
	var tail := [Vector2(-0.22, 0.2), Vector2(-0.5, 0.36), Vector2(-0.78, 0.44), Vector2(-0.98, 0.36), Vector2(-1.08, 0.2)]
	for i in tail.size() - 1:
		var w: float = r * (0.17 - 0.03 * float(i))
		var ta: Vector2 = tail[i]
		var tb: Vector2 = tail[i + 1]
		var a: Vector2 = P.call(ta.x, ta.y + sin(t * 4.0 + float(i)) * 0.03 * float(i))
		var b: Vector2 = P.call(tb.x, tb.y + sin(t * 4.0 + float(i + 1)) * 0.03 * float(i + 1))
		_mantis_seg(ci, a, b, w, skin)
	# legs: grey trousers, a maroon tie at the shin, green clawed feet
	var stride: float = sin(t * 11.0) * 0.12
	for s in [-1.0, 1.0]:
		var hip: Vector2 = P.call(0.0, 0.32)
		var knee: Vector2 = P.call(0.1 + stride * s, 0.6)
		var ankle: Vector2 = P.call(-0.02 + stride * s * 1.4, 0.88)
		var col: Color = cloth_dark if s < 0.0 else cloth
		_mantis_seg(ci, hip, knee, r * 0.22, col)
		_mantis_seg(ci, knee, ankle, r * 0.19, col)
		var tie: Vector2 = knee.lerp(ankle, 0.75)
		ci.draw_line(tie - Vector2(r * 0.1, 0), tie + Vector2(r * 0.1, 0), trim, lw * 1.4, true)
		var toe: Vector2 = ankle + D.call(0.24, 0.06)
		_mantis_seg(ci, ankle, toe, r * 0.11, skin)
		ci.draw_line(toe, toe + D.call(0.07, 0.03), Color(0.92, 0.9, 0.8), lw, true)
	# the rifle sits level at the shoulder, kicked back by the recoil
	var kick: float = -0.14 * recoil
	var gun_y: float = -0.3
	# far arm (behind the body): reaching forward under the handguard
	var far_el: Vector2 = P.call(0.4 + kick * 0.5, -0.05)
	_mantis_seg(ci, P.call(0.08, -0.32), far_el, r * 0.13, skin.darkened(0.15))
	_mantis_seg(ci, far_el, P.call(0.7 + kick, gun_y + 0.05), r * 0.11, skin.darkened(0.15))
	# torso: the tunic, maroon trim down the neckline and round the armhole,
	# the sash at the waist with its loose end
	poly(ci, PackedVector2Array([P.call(-0.3, -0.38), P.call(0.24, -0.4), P.call(0.32, 0.34),
		P.call(-0.32, 0.36)]), cloth, 1.6)
	ci.draw_polyline(PackedVector2Array([P.call(0.02, -0.4), P.call(0.12, -0.18), P.call(0.2, -0.4)]), trim, lw, true)
	ci.draw_polyline(PackedVector2Array([P.call(-0.14, -0.38), P.call(-0.2, -0.12), P.call(-0.24, 0.0)]), trim, lw, true)
	poly(ci, PackedVector2Array([P.call(-0.33, 0.1), P.call(0.33, 0.08), P.call(0.33, 0.2), P.call(-0.33, 0.22)]), trim, 1.2)
	poly(ci, PackedVector2Array([P.call(-0.22, 0.2), P.call(-0.12, 0.2), P.call(-0.16, 0.48), P.call(-0.26, 0.46)]), trim, 1.0)
	# head: a long snout, the finned crest running back over the skull
	poly(ci, PackedVector2Array([P.call(-0.16, -0.66), P.call(-0.12, -1.0), P.call(-0.02, -0.84),
		P.call(0.06, -1.05), P.call(0.14, -0.84), P.call(0.26, -0.94), P.call(0.3, -0.74)]), skin.darkened(0.12), 1.4)
	_mantis_seg(ci, P.call(-0.04, -0.4), P.call(0.04, -0.6), r * 0.24, skin)
	poly(ci, PackedVector2Array([P.call(-0.16, -0.58), P.call(-0.1, -0.8), P.call(0.18, -0.84),
		P.call(0.42, -0.74), P.call(0.6, -0.66), P.call(0.6, -0.58), P.call(0.36, -0.5), P.call(0.06, -0.44)]), skin, 1.6)
	ci.draw_line(P.call(0.32, -0.56), P.call(0.56, -0.6), skin.darkened(0.45), lw, true)
	for b in [Vector2(-0.05, -0.62), Vector2(0.06, -0.7), Vector2(-0.08, -0.5), Vector2(0.1, -0.52)]:
		ci.draw_circle(P.call(b.x, b.y), r * 0.04, scale_col)
	var eye: Vector2 = P.call(0.22, -0.7)
	ci.draw_circle(eye, r * 0.085, Color(1.0, 0.92, 0.25))
	ci.draw_line(eye + Vector2(0, -r * 0.06), eye + Vector2(0, r * 0.06), Color(0.12, 0.1, 0.06), maxf(1.0, r * 0.035), true)
	ci.draw_line(eye + D.call(-0.1, -0.1), eye + D.call(0.1, -0.08), skin.darkened(0.35), lw, true)
	# the rifle: wooden stock and handguard, dark receiver and barrel
	var wood := Color(0.52, 0.33, 0.18)
	var steel := Color(0.22, 0.23, 0.26)
	poly(ci, PackedVector2Array([P.call(-0.08 + kick, gun_y + 0.12), P.call(-0.06 + kick, gun_y - 0.02),
		P.call(0.32 + kick, gun_y - 0.05), P.call(0.32 + kick, gun_y + 0.05), P.call(0.12 + kick, gun_y + 0.06)]), wood, 1.3)
	poly(ci, PackedVector2Array([P.call(0.3 + kick, gun_y - 0.07), P.call(0.58 + kick, gun_y - 0.07),
		P.call(0.58 + kick, gun_y + 0.05), P.call(0.3 + kick, gun_y + 0.05)]), steel, 1.3)
	poly(ci, PackedVector2Array([P.call(0.42 + kick, gun_y + 0.05), P.call(0.48 + kick, gun_y + 0.05),
		P.call(0.46 + kick, gun_y + 0.18), P.call(0.4 + kick, gun_y + 0.17)]), steel, 1.0)
	poly(ci, PackedVector2Array([P.call(0.56 + kick, gun_y - 0.04), P.call(0.92 + kick, gun_y - 0.03),
		P.call(0.92 + kick, gun_y + 0.04), P.call(0.56 + kick, gun_y + 0.05)]), wood, 1.2)
	var muzzle: Vector2 = P.call(1.22 + kick, gun_y - 0.02)
	if not bare:
		ci.draw_line(P.call(0.9 + kick, gun_y - 0.02), muzzle, ink, r * 0.07 + 2.0, true)
	ci.draw_line(P.call(0.9 + kick, gun_y - 0.02), muzzle, steel, r * 0.07, true)
	if recoil > 0.55:
		# the muzzle flash, the instant after the shot
		var fl: float = (recoil - 0.55) / 0.45
		ci.draw_colored_polygon(PackedVector2Array([muzzle, muzzle + D.call(0.22 * fl, -0.1),
			muzzle + D.call(0.4 * fl, 0.0), muzzle + D.call(0.22 * fl, 0.1)]), Color(1.0, 0.85, 0.35, 0.9))
		ci.draw_circle(muzzle + D.call(0.08, 0.0), r * 0.08 * fl, Color(1.0, 0.98, 0.8))
	# near arm: shoulder to the trigger hand, scale bumps down the forearm
	var near_el: Vector2 = P.call(0.02 + kick * 0.5, -0.02)
	var near_hand: Vector2 = P.call(0.38 + kick, gun_y + 0.06)
	_mantis_seg(ci, P.call(-0.06, -0.3), near_el, r * 0.15, skin)
	_mantis_seg(ci, near_el, near_hand, r * 0.13, skin)
	for k in 2:
		ci.draw_circle(near_el.lerp(near_hand, 0.35 + 0.3 * float(k)), r * 0.035, scale_col)
	ci.draw_circle(near_hand, r * 0.08, skin.lightened(0.05))


## Lizard Brawler: an upright frilled lizard in a fighting stance. Tan tank top,
## dark brown trousers, a red belt, a spiky fin frill behind the head, big round
## eyes under an angry brow, a fang, a long tail. Front claw raised by the head
## ("RAHR"); `swipe` 1 → 0 brings it raking down and forward with claw streaks.
static func lizard_brawler(ci: CanvasItem, r: float, facing: float, t: float, swipe: float = 0.0,
		ink_col: Color = OUTLINE) -> void:
	var keep := ink
	ink = ink_col
	var f := facing if absf(facing) > 0.01 else 1.0
	var bob := sin(t * 8.0) * 0.04
	var P := func(x: float, y: float) -> Vector2: return Vector2(x * f * r, (y + bob) * r)
	var skin := Color(0.5, 0.74, 0.26)
	var skin_dark := Color(0.36, 0.56, 0.18)
	var spot := Color(0.7, 0.88, 0.46)
	var shirt := Color(0.66, 0.58, 0.4)
	var pants := Color(0.3, 0.23, 0.15)
	var belt := Color(0.78, 0.16, 0.14)
	var claw := Color(0.97, 0.96, 0.92)
	var s: float = clampf(swipe, 0.0, 1.0)
	# tail, curling up behind
	var tail := PackedVector2Array([P.call(-0.25, 0.35), P.call(-0.75, 0.62), P.call(-1.2, 0.45),
		P.call(-1.4, 0.05), P.call(-1.3, -0.25)])
	for i in tail.size() - 1:
		var w := r * (0.3 - 0.06 * float(i))
		ci.draw_line(tail[i], tail[i + 1], ink, w + OUTLINE_W * 2.0, true)
		ci.draw_circle(tail[i + 1], (w + OUTLINE_W * 2.0) * 0.5, ink)
	for i in tail.size() - 1:
		var w := r * (0.3 - 0.06 * float(i))
		ci.draw_line(tail[i], tail[i + 1], skin, w, true)
		ci.draw_circle(tail[i + 1], w * 0.5, skin)
	# wide stance: trousers to the shin, clawed lizard feet
	for leg in [[-0.2, -0.58, skin_dark], [0.18, 0.52, skin]]:
		var hip: Vector2 = P.call(float(leg[0]), 0.3)
		var knee: Vector2 = P.call(float(leg[1]), 0.72)
		var foot: Vector2 = P.call(float(leg[1]) + 0.02, 1.0)
		ci.draw_line(hip, knee, ink, r * 0.3 + OUTLINE_W * 2.0, true)
		ci.draw_line(hip, knee, pants, r * 0.3, true)
		ci.draw_line(knee, foot, ink, r * 0.15 + OUTLINE_W * 2.0, true)
		ci.draw_line(knee, foot, leg[2], r * 0.15, true)
		ellipse(ci, foot + Vector2(f * r * 0.1, 0.0), r * 0.2, r * 0.08, leg[2], 1.6)
		for k in 3:
			var cx: Vector2 = foot + Vector2(f * r * (0.14 + 0.08 * float(k)), r * 0.02)
			ci.draw_line(cx, cx + Vector2(f * r * 0.08, r * 0.04), claw, 1.4, true)
	# back arm, claws forward at chest height
	var back_hand: Vector2 = P.call(0.5, -0.1)
	ci.draw_line(P.call(-0.1, -0.42), back_hand, ink, r * 0.17 + OUTLINE_W * 2.0, true)
	ci.draw_line(P.call(-0.1, -0.42), back_hand, skin_dark, r * 0.17, true)
	circle(ci, back_hand, r * 0.11, skin_dark, 1.6)
	# torso: tank top, red belt with its ends hanging at the front
	poly(ci, PackedVector2Array([P.call(-0.3, -0.58), P.call(0.28, -0.58), P.call(0.36, 0.32), P.call(-0.36, 0.32)]), shirt)
	ci.draw_line(P.call(-0.1, -0.58), P.call(0.04, -0.2), skin, r * 0.12, true)
	ci.draw_line(P.call(-0.37, 0.26), P.call(0.37, 0.26), ink, r * 0.12 + OUTLINE_W * 2.0, true)
	ci.draw_line(P.call(-0.37, 0.26), P.call(0.37, 0.26), belt, r * 0.12, true)
	for e in [[0.22, 0.6], [0.32, 0.56]]:
		ci.draw_line(P.call(0.26, 0.3), P.call(float(e[0]), float(e[1])), belt, r * 0.08, true)
	# head: fin frill behind, round eye, angry brow, snout with a fang
	var hc: Vector2 = P.call(0.16, -0.95)
	var frill := PackedVector2Array()
	for i in 9:
		var a := lerpf(PI * 0.55, PI * 1.55, float(i) / 8.0)
		var rad := 0.62 if i % 2 == 0 else 0.36
		frill.append(hc + Vector2(cos(a) * f, sin(a)) * r * rad + Vector2(-f * r * 0.12, 0.0))
	frill.append(hc + Vector2(-f * r * 0.05, r * 0.05))
	poly(ci, frill, skin_dark, 1.8)
	for i in range(0, 9, 2):
		var a := lerpf(PI * 0.55, PI * 1.55, float(i) / 8.0)
		var base := hc + Vector2(-f * r * 0.12, 0.0)
		ci.draw_line(base, base + Vector2(cos(a) * f, sin(a)) * r * 0.55, spot.darkened(0.2), 1.4, true)
	ellipse(ci, hc, r * 0.32, r * 0.3, skin)
	var open: float = s
	var snout := PackedVector2Array([hc + Vector2(f * r * 0.12, -r * 0.16), hc + Vector2(f * r * 0.62, -r * 0.04),
		hc + Vector2(f * r * 0.6, r * (0.08 + 0.1 * open)), hc + Vector2(f * r * 0.14, r * (0.2 + 0.06 * open))])
	poly(ci, snout, skin, 1.8)
	if open > 0.15:
		poly(ci, PackedVector2Array([hc + Vector2(f * r * 0.2, r * 0.1), hc + Vector2(f * r * 0.58, r * 0.02),
			hc + Vector2(f * r * 0.56, r * (0.06 + 0.1 * open))]), Color(0.86, 0.36, 0.42), 1.2)
	poly(ci, PackedVector2Array([hc + Vector2(f * r * 0.46, r * 0.06), hc + Vector2(f * r * 0.54, r * 0.06),
		hc + Vector2(f * r * 0.5, r * 0.2)]), claw, 1.0)
	circle(ci, hc + Vector2(f * r * 0.08, -r * 0.1), r * 0.14, Color(1, 1, 1), 1.6)
	ci.draw_circle(hc + Vector2(f * r * 0.12, -r * 0.09), r * 0.06, Color(0.08, 0.07, 0.08))
	ci.draw_line(hc + Vector2(-f * r * 0.06, -r * 0.3), hc + Vector2(f * r * 0.26, -r * 0.2), ink, r * 0.06, true)
	for sp in [[-0.12, 0.08], [0.0, -0.22], [0.3, 0.02]]:
		ci.draw_circle(hc + Vector2(f * r * float(sp[0]), r * float(sp[1])), r * 0.035, spot)
	# front arm: raised claw by the head, raking down and forward on a swipe
	var front_hand: Vector2 = P.call(0.4, -1.42).lerp(P.call(0.95, 0.05), s)
	var elbow: Vector2 = P.call(0.58, -0.78).lerp(P.call(0.6, -0.3), s)
	ci.draw_polyline(PackedVector2Array([P.call(0.18, -0.45), elbow, front_hand]), ink, r * 0.18 + OUTLINE_W * 2.0, true)
	ci.draw_polyline(PackedVector2Array([P.call(0.18, -0.45), elbow, front_hand]), skin, r * 0.18, true)
	circle(ci, front_hand, r * 0.12, skin, 1.6)
	var reach_dir := (front_hand - elbow).normalized()
	for k in 3:
		var cd := reach_dir.rotated((float(k) - 1.0) * 0.45)
		ci.draw_line(front_hand + cd * r * 0.1, front_hand + cd * r * 0.26, claw, 1.6, true)
	if s > 0.0:
		# claw streaks left in the air
		for k in 3:
			var o := Vector2(0.0, r * 0.12 * (float(k) - 1.0))
			var a: Vector2 = P.call(0.55, -0.85) + o
			var b: Vector2 = P.call(1.0, 0.0) + o
			ci.draw_line(a.lerp(b, 1.0 - s), b, Color(1, 1, 1, 0.75 * s), 2.0, true)
	ink = keep


## Lizard warren: a mound with a dark burrow mouth and eyes peeking out.
static func _warren(ci: CanvasItem, r: float, t: float) -> void:
	var dirt := Color(0.55, 0.44, 0.3)
	var dirt_lit := Color(0.66, 0.54, 0.38)
	ci.draw_colored_polygon(PackedVector2Array([
		Vector2(-r * 1.1, r * 0.55),
		Vector2(-r * 0.75, -r * 0.35),
		Vector2(-r * 0.2, -r * 0.75),
		Vector2(r * 0.35, -r * 0.6),
		Vector2(r * 0.9, -r * 0.05),
		Vector2(r * 1.1, r * 0.55),
	]), dirt)
	ci.draw_polyline(PackedVector2Array([
		Vector2(-r * 1.1, r * 0.55),
		Vector2(-r * 0.75, -r * 0.35),
		Vector2(-r * 0.2, -r * 0.75),
		Vector2(r * 0.35, -r * 0.6),
		Vector2(r * 0.9, -r * 0.05),
		Vector2(r * 1.1, r * 0.55),
	]), ink, 2.0, true)
	ci.draw_colored_polygon(PackedVector2Array([
		Vector2(-r * 0.55, r * 0.55),
		Vector2(-r * 0.7, -r * 0.1),
		Vector2(-r * 0.1, -r * 0.5),
		Vector2(r * 0.5, -r * 0.05),
		Vector2(r * 0.55, r * 0.55),
	]), dirt_lit)
	# burrow mouth
	ci.draw_circle(Vector2(0, r * 0.2), r * 0.42, Color(0.14, 0.11, 0.1))
	# eyes in the dark
	var blink := 0.5 + 0.5 * sin(t * 2.2)
	ci.draw_circle(Vector2(-r * 0.16, r * 0.08), r * 0.09, Color(0.99, 0.85, 0.3, blink))
	ci.draw_circle(Vector2(r * 0.16, r * 0.08), r * 0.09, Color(0.99, 0.85, 0.3, blink))
	# rocks
	for p in [Vector2(-r * 0.85, r * 0.42), Vector2(r * 0.8, r * 0.38)]:
		ci.draw_circle(p, r * 0.13, Color(0.5, 0.48, 0.45))
		ci.draw_arc(p, r * 0.13, 0.0, TAU, 12, ink, 1.4, true)


## Hot Chicken: a round orange bird with a flame crest. Airborne it spreads its
## wings and shows its claws.
## Primal Aphid: a hovering masked bug. Pale mask with dark eye slots, banded
## brown body, fluttering wings and the little spit tube it fires its cone from.
static func _aphid(ci: CanvasItem, r: float, t: float, facing: float) -> void:
	var f := facing if absf(facing) > 0.01 else 1.0
	var beat := 0.5 + 0.5 * sin(t * 24.0)
	# wings
	for s in [-1.0, 1.0]:
		var tip := Vector2(-r * (0.35 + 0.45 * beat) * f, -r * (0.85 + 0.35 * beat) * f)
		ci.draw_line(Vector2(-r * 0.15 * f, -r * 0.3), tip, Color(0.85, 0.92, 1.0, 0.45), r * 0.26, true)
		ci.draw_line(Vector2(-r * 0.15 * f, -r * 0.3), tip + Vector2(s * r * 0.25 * f, r * 0.15),
			Color(0.85, 0.92, 1.0, 0.28), r * 0.16, true)
	# body
	ellipse(ci, Vector2(-r * 0.1 * f, r * 0.1), r * 0.82, r * 0.68, Color(0.42, 0.29, 0.19))
	ellipse(ci, Vector2(-r * 0.25 * f, r * 0.25), r * 0.4, r * 0.3, Color(0.66, 0.47, 0.28), 0.0)
	# legs
	for k in 3:
		var y := r * (0.35 + float(k) * 0.22)
		ci.draw_line(Vector2(-r * 0.35 * f, y), Vector2(-r * 0.75 * f, y + r * 0.16), ink, r * 0.09, true)
	# mask
	ellipse(ci, Vector2(r * 0.42 * f, -r * 0.05), r * 0.6, r * 0.58, Color(0.95, 0.93, 0.86))
	# eye slots
	ellipse(ci, Vector2(r * 0.24 * f, -r * 0.16), r * 0.16, r * 0.22, Color(0.15, 0.12, 0.14), 0.0)
	ellipse(ci, Vector2(r * 0.62 * f, -r * 0.12), r * 0.14, r * 0.2, Color(0.15, 0.12, 0.14), 0.0)
	# crest
	poly(ci, PackedVector2Array([Vector2(r * 0.2 * f, -r * 0.55), Vector2(r * 0.45 * f, -r * 1.0),
		Vector2(r * 0.62 * f, -r * 0.5)]), Color(0.72, 0.52, 0.32), r * 0.1)
	# spit tube
	ci.draw_line(Vector2(r * 0.82 * f, r * 0.12), Vector2(r * 1.34 * f, r * 0.18), Color(0.28, 0.2, 0.15), r * 0.18, true)
	ci.draw_circle(Vector2(r * 1.34 * f, r * 0.18), r * 0.1, Color(0.96, 0.86, 0.52))

## Penny for the card and the deploy ghost: the plain trot.
static func _penny(ci: CanvasItem, r: float, t: float, facing: float) -> void:
	penny(ci, r, facing, t, 0, 0.0, ink)


## Penny: a scrappy calico cat on all fours. White fur with orange and charcoal
## patches, gold eyes under a wicked brow, a fanged grin, a ringed ear, a red
## collar and a band on her foreleg in her team's colour (band_col).
## pose: 0 trot, 1 the startled hop back, 2 the arched, stiff-legged sideways run
## (the quarter circle; the tail swaps between a puffed brush held up and a hook
## hanging down), 3 the leap with both forepaws reaching out. pf is the 0..1
## progress through poses 1-3. Everything is laid out facing right, then mirrored
## by facing and tilted about the body centre (_pp).
static func penny(ci: CanvasItem, r: float, facing: float, t: float, pose: int = 0, pf: float = 0.0, ink_col: Color = OUTLINE, band_col: Color = Color(0.8, 0.14, 0.13)) -> void:
	ink = ink_col
	var f := facing if absf(facing) > 0.01 else 1.0
	var white := Color(0.97, 0.94, 0.88)
	var orange := Color(0.93, 0.5, 0.18)
	var coal := Color(0.27, 0.23, 0.28)
	var far_fur := Color(0.78, 0.72, 0.68)
	var red := Color(0.8, 0.14, 0.13)
	var g := t * 9.0
	var arch := 0.0      # how far the spine humps up, in r
	var tilt := 0.0      # nose up (+) / down (-), radians
	var stretch := 1.0   # body length in the leap
	var raise := 0.0     # stiff legs lift the body, in r
	var scare := 0.0     # ears back, fur up, hissing
	var wide := 0.0      # round pupils
	var bob := 0.0
	# foot positions: far hind, far front, near hind, near front
	var feet: Array[Vector2] = []
	match pose:
		1:
			# straight up and back off the ground: legs stiff, spine humping
			arch = 0.2 + 0.2 * pf
			raise = 0.08 + 0.08 * pf
			scare = 0.6 + 0.4 * pf
			wide = 1.0
			tilt = 0.2 * sin(pf * PI)
			feet = [Vector2(-0.62, 1.0), Vector2(0.4, 1.0), Vector2(-0.72, 1.02), Vector2(0.52, 1.02)]
		2:
			# the Halloween crab run: full arch, stiff legs stepping on tiptoe in
			# diagonal pairs, the body rocking a little over each step
			arch = 0.42
			raise = 0.1
			scare = 1.0
			wide = 1.0
			var gs := pf * TAU * 2.5
			tilt = sin(gs) * 0.04
			bob = -absf(sin(gs)) * 0.03
			for leg in 4:
				var sx: float = [-0.68, 0.44, -0.8, 0.6][leg]
				var sp: float = [0.0, PI, PI, 0.0][leg]
				feet.append(Vector2(sx + sin(gs + sp) * 0.16, 1.04 - maxf(0.0, cos(gs + sp)) * 0.12))
		3:
			# the leap: long body, forepaws reaching out together, hind legs trailing
			stretch = 1.18
			tilt = lerpf(0.24, -0.2, pf)
			wide = 1.0
			feet = [Vector2(-1.18, 0.66), Vector2(1.22, 0.46), Vector2(-1.3, 0.54), Vector2(1.38, 0.36)]
		_:
			bob = -absf(sin(g)) * 0.05
			for leg in 4:
				var hx: float = [-0.55, 0.4, -0.55, 0.4][leg]
				# diagonal pairs move together: near front with far hind
				var ph: float = [0.0, PI, PI, 0.0][leg]
				feet.append(Vector2(hx + sin(g + ph) * 0.22, 1.02 - maxf(0.0, cos(g + ph)) * 0.14))
	var bc := Vector2(-0.12, 0.28 - raise + bob) * r
	var brx := 0.8 * stretch * r
	var bry := 0.42 * r
	var piv := bc
	# the spine bends up in the middle; anything sitting on the body bends with it
	var bend := func(p: Vector2) -> Vector2:
		var u := clampf((p.x - bc.x) / brx, -1.0, 1.0)
		return Vector2(p.x, p.y - arch * r * (1.0 - u * u))
	var P := func(p: Vector2) -> Vector2:
		return _pp(p, f, piv, tilt)
	var hind_hip: Vector2 = bend.call(bc + Vector2(-0.5 * stretch * r, 0.16 * r))
	var front_hip: Vector2 = bend.call(bc + Vector2(0.46 * stretch * r, 0.16 * r))
	var leg_w := r * 0.24
	# far legs, behind everything
	_penny_leg(ci, P.call(hind_hip + Vector2(0.06 * r, 0.0)), P.call(feet[0] * r), leg_w, coal.darkened(0.25), coal.darkened(0.25), false)
	_penny_leg(ci, P.call(front_hip + Vector2(-0.06 * r, 0.0)), P.call(feet[1] * r), leg_w, far_fur, far_fur, pose >= 2)
	# tail: confident curl when trotting, a bottle brush when scared, a rudder in the leap
	var tb: Vector2 = bend.call(bc + Vector2(-0.7 * stretch * r, -0.06 * r))
	var sway := sin(t * 3.0) * 0.12
	var tail_raw: Array[Vector2] = []
	# 0 = brush held straight up, 1 = hanging hook; the crab run swaps between them
	var droop := 0.0
	if pose == 2:
		droop = 0.5 - 0.5 * cos(pf * TAU * 1.5)
	if pose == 3:
		tail_raw = [Vector2(0, 0), Vector2(-0.24, -0.02), Vector2(-0.48, -0.06), Vector2(-0.72, -0.1),
			Vector2(-0.96, -0.1), Vector2(-1.2, -0.06)]
	elif scare > 0.0:
		var wob := sin(t * 14.0) * 0.04 * (1.0 - droop)
		var up: Array[Vector2] = [Vector2(0, 0), Vector2(-0.12, -0.22), Vector2(-0.16, -0.46), Vector2(-0.12 + wob, -0.7),
			Vector2(-0.06 + wob, -0.96), Vector2(0.04 + wob * 1.5, -1.2)]
		var down: Array[Vector2] = [Vector2(0, 0), Vector2(-0.2, -0.26), Vector2(-0.42, -0.34), Vector2(-0.58, -0.16),
			Vector2(-0.64, 0.14), Vector2(-0.58, 0.44)]
		for i in up.size():
			tail_raw.append(up[i].lerp(down[i], droop))
	else:
		tail_raw = [Vector2(0, 0), Vector2(-0.28, -0.04), Vector2(-0.48, -0.22), Vector2(-0.56 + sway, -0.48),
			Vector2(-0.48 + sway * 1.3, -0.74), Vector2(-0.3 + sway * 1.6, -0.9)]
	var tail := PackedVector2Array()
	for p in tail_raw:
		tail.append(P.call(tb + p * r))
	# the fur only stands up while the tail does
	var poof := scare * (1.0 - 0.75 * droop)
	var tw := r * (0.24 + 0.16 * poof)
	ci.draw_polyline(tail, ink, tw + OUTLINE_W * 2.0, true)
	for i in tail.size():
		ci.draw_circle(tail[i], (tw + OUTLINE_W * 2.0) * 0.5, ink)
	# orange root, white middle, charcoal tip
	for i in tail.size() - 1:
		var tf := float(i + 1) / float(tail.size() - 1)
		var tc := orange if tf < 0.5 else (white if tf < 0.85 else coal)
		ci.draw_line(tail[i], tail[i + 1], tc, tw, true)
		ci.draw_circle(tail[i + 1], tw * 0.5, tc)
	if poof > 0.3:
		# bristles all down the brush
		for i in range(1, tail.size()):
			var d: Vector2 = (tail[i] - tail[i - 1]).normalized()
			var n := Vector2(-d.y, d.x)
			for s in [-1.0, 1.0]:
				var root: Vector2 = tail[i] - d * tw * 0.4
				ci.draw_line(root + n * s * tw * 0.4, root + n * s * tw * (0.5 + 0.35 * poof) - d * tw * 0.3, ink, 1.4, true)
	# hackles: a ridge of spikes along the arched spine, under the body fill
	if scare > 0.0:
		for i in 7:
			var x := lerpf(-0.62, 0.38, float(i) / 6.0) * brx
			var u := x / brx
			var top: Vector2 = bend.call(bc + Vector2(x, -bry * sqrt(maxf(0.0, 1.0 - u * u))))
			var hgt := r * 0.2 * scare
			poly(ci, PackedVector2Array([P.call(top + Vector2(-0.09 * r, 0.06 * r)),
				P.call(top + Vector2(-0.03 * r, -hgt)), P.call(top + Vector2(0.07 * r, 0.06 * r))]),
				orange if i < 4 else white, 1.6)
	# body with its patches, outlined last so the patches sit inside it
	var body := _penny_blob(bc, brx, bry, bend, P)
	ci.draw_colored_polygon(body, white)
	ci.draw_colored_polygon(_penny_blob(bc + Vector2(-0.3 * brx, -0.1 * r), 0.42 * r * stretch, 0.24 * r, bend, P), orange)
	ci.draw_colored_polygon(_penny_blob(bc + Vector2(0.14 * brx, -0.16 * r), 0.24 * r * stretch, 0.15 * r, bend, P), coal)
	ci.draw_colored_polygon(_penny_blob(bc + Vector2(-0.72 * brx, 0.08 * r), 0.2 * r, 0.2 * r, bend, P), coal)
	var loop := body.duplicate()
	loop.append(body[0])
	ci.draw_polyline(loop, ink, OUTLINE_W, true)
	# near legs
	_penny_leg(ci, P.call(hind_hip), P.call(feet[2] * r), leg_w * 1.08, coal, white, false)
	var nf_hip: Vector2 = P.call(front_hip)
	var nf_paw: Vector2 = P.call(feet[3] * r)
	_penny_leg(ci, nf_hip, nf_paw, leg_w * 1.08, white, white, pose >= 2)
	# team-coloured band above the paw
	ci.draw_line(nf_hip.lerp(nf_paw, 0.6), nf_hip.lerp(nf_paw, 0.8), ink, leg_w * 1.08 + OUTLINE_W * 2.0, true)
	ci.draw_line(nf_hip.lerp(nf_paw, 0.6), nf_hip.lerp(nf_paw, 0.8), band_col, leg_w * 1.08, true)
	# head
	var hc := Vector2((-0.12 + 0.88 * stretch) * r, (-0.25 - raise + 0.12 * scare) * r) + Vector2(0.0, bob * r)
	if pose == 3:
		hc += Vector2(0.06, 0.04) * r
	# collar
	var neck_a: Vector2 = hc + Vector2(-0.3, -0.12) * r
	var neck_b: Vector2 = hc + Vector2(-0.14, 0.4) * r
	ci.draw_line(P.call(neck_a), P.call(neck_b), ink, r * 0.12 + OUTLINE_W * 2.0, true)
	ci.draw_line(P.call(neck_a), P.call(neck_b), red, r * 0.12, true)
	# far ear
	var far_tip: Vector2 = Vector2(0.3, -0.86).lerp(Vector2(-0.3, -0.6), scare)
	poly(ci, PackedVector2Array([P.call(hc + Vector2(0.06, -0.34) * r), P.call(hc + far_tip * r),
		P.call(hc + Vector2(0.34, -0.24) * r)]), coal, 1.8)
	# cheek ruff
	for i in 3:
		var y := (-0.02 + 0.16 * float(i)) * r
		poly(ci, PackedVector2Array([P.call(hc + Vector2(-0.36 * r, y - 0.08 * r)),
			P.call(hc + Vector2(-0.62 * r, y + 0.02 * r + 0.06 * r * scare)), P.call(hc + Vector2(-0.34 * r, y + 0.08 * r))]), white, 1.6)
	# head: white, orange cap, a charcoal patch around the eye
	var no_bend := func(p: Vector2) -> Vector2:
		return p
	var head := _penny_blob(hc, 0.48 * r, 0.42 * r, no_bend, P)
	ci.draw_colored_polygon(head, white)
	ci.draw_colored_polygon(_penny_blob(hc + Vector2(-0.12, -0.16) * r, 0.32 * r, 0.21 * r, no_bend, P), orange)
	ci.draw_colored_polygon(_penny_blob(hc + Vector2(0.14, -0.1) * r, 0.17 * r, 0.15 * r, no_bend, P), coal)
	ci.draw_colored_polygon(_penny_blob(hc + Vector2(0.33, 0.12) * r, 0.17 * r, 0.12 * r, no_bend, P), white)
	var hloop := head.duplicate()
	hloop.append(head[0])
	ci.draw_polyline(hloop, ink, OUTLINE_W, true)
	# near ear: orange with a pink inside and a gold ring through it
	var near_tip: Vector2 = Vector2(-0.2, -0.92).lerp(Vector2(-0.74, -0.42), scare)
	var ea := hc + Vector2(-0.34, -0.2) * r
	var eb := hc + Vector2(0.02, -0.36) * r
	var et := hc + near_tip * r
	poly(ci, PackedVector2Array([P.call(ea), P.call(et), P.call(eb)]), orange, 1.8)
	ci.draw_colored_polygon(PackedVector2Array([P.call(ea.lerp(eb, 0.3).lerp(et, 0.15)),
		P.call(et.lerp(ea.lerp(eb, 0.5), 0.25)), P.call(ea.lerp(eb, 0.75).lerp(et, 0.1))]), Color(0.93, 0.62, 0.62))
	ci.draw_arc(P.call(eb.lerp(et, 0.22)), r * 0.08, 0.0, TAU, 12, Color(0.96, 0.78, 0.28), 1.6, true)
	# eye: gold almond, slit pupil (round and huge when startled or pouncing)
	var eye := hc + Vector2(0.18, -0.1) * r
	ci.draw_colored_polygon(_penny_blob(eye, 0.13 * r, (0.08 + 0.04 * wide) * r, no_bend, P), Color(0.98, 0.84, 0.18))
	var pupil: Vector2 = P.call(eye + Vector2(0.03, 0.0) * r)
	ellipse(ci, pupil, r * lerpf(0.025, 0.07, wide), r * lerpf(0.08, 0.075, wide), Color(0.1, 0.08, 0.1), 0.0)
	ci.draw_circle(pupil + Vector2(-0.03 * f, -0.03) * r, r * 0.025, Color(1, 1, 1))
	# the wicked brow (raised in surprise when scared)
	ci.draw_line(P.call(hc + Vector2(0.02, -0.24 - 0.08 * scare) * r), P.call(hc + Vector2(0.32, -0.16 - 0.1 * scare) * r), ink, r * 0.06, true)
	# nose
	poly(ci, PackedVector2Array([P.call(hc + Vector2(0.42, -0.02) * r), P.call(hc + Vector2(0.52, -0.02) * r),
		P.call(hc + Vector2(0.48, 0.05) * r)]), Color(0.55, 0.25, 0.3), 1.0)
	if scare > 0.3:
		# hissing: mouth open, both fangs out
		var m0: Vector2 = P.call(hc + Vector2(0.46, 0.08) * r)
		var m1: Vector2 = P.call(hc + Vector2(0.16, 0.14) * r)
		var m2: Vector2 = P.call(hc + Vector2(0.36, 0.34) * r)
		poly(ci, PackedVector2Array([m0, m1, m2]), Color(0.5, 0.1, 0.14), 1.6)
		for fx in [0.24, 0.4]:
			poly(ci, PackedVector2Array([P.call(hc + Vector2(fx - 0.03, 0.12) * r), P.call(hc + Vector2(fx + 0.03, 0.1) * r),
				P.call(hc + Vector2(fx, 0.2) * r)]), white, 1.0)
	else:
		# the grin, one fang hanging over the lip
		ci.draw_polyline(PackedVector2Array([P.call(hc + Vector2(0.47, 0.05) * r), P.call(hc + Vector2(0.42, 0.16) * r),
			P.call(hc + Vector2(0.26, 0.2) * r), P.call(hc + Vector2(0.12, 0.12) * r)]), ink, r * 0.05, true)
		poly(ci, PackedVector2Array([P.call(hc + Vector2(0.33, 0.18) * r), P.call(hc + Vector2(0.39, 0.18) * r),
			P.call(hc + Vector2(0.36, 0.29) * r)]), white, 1.0)
	# whiskers, swept back when scared
	for wy in [-0.04, 0.12]:
		ci.draw_line(P.call(hc + Vector2(0.38, 0.06) * r), P.call(hc + Vector2(0.86 - 0.3 * scare, wy - 0.1 * scare) * r), ink, 1.1, true)


## Penny's layout point → screen: mirror by facing, then tilt about the body centre.
static func _pp(p: Vector2, f: float, piv: Vector2, tilt: float) -> Vector2:
	var q := Vector2(p.x * f, p.y)
	var c := Vector2(piv.x * f, piv.y)
	return c + (q - c).rotated(-tilt * f)


## An ellipse in Penny's layout space, bent with her spine and mapped to screen.
static func _penny_blob(c: Vector2, rx: float, ry: float, bend: Callable, to_screen: Callable) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in 28:
		var a := TAU * float(i) / 28.0
		pts.append(to_screen.call(bend.call(c + Vector2(cos(a) * rx, sin(a) * ry))))
	return pts


## One of Penny's legs, hip to paw (screen space). Claws out when she means it.
static func _penny_leg(ci: CanvasItem, hip: Vector2, paw: Vector2, w: float, col: Color, paw_col: Color, claws: bool) -> void:
	ci.draw_line(hip, paw, ink, w + OUTLINE_W * 2.0, true)
	ci.draw_line(hip, paw, col, w, true)
	if claws:
		var d := (paw - hip).normalized()
		for s in [-0.6, 0.0, 0.6]:
			var c := d.rotated(s)
			ci.draw_line(paw + c * w * 0.45, paw + c * w * 0.95, Color(0.12, 0.1, 0.12), 1.4, true)
	circle(ci, paw, w * 0.62, paw_col, 1.6)


## Wìkobòzowin: a huge, gaunt moose under a shaggy dark coat that hangs off it in
## strands, with a shoulder hump, a long drooping muzzle, a bell of hair under the
## throat, and pale palmate antlers that glow purple with its gravity.
## pose keys (all optional): "walk" (legs step), "head" 0..1 (head lowered,
## antlers aimed forward like a charge), "rear" 0..1 (front legs up for the stomp),
## "kick" 0..1 (hind legs lashed out behind), "glow" 0..1 (antler light).
static func moose(ci: CanvasItem, r: float, facing: float, t: float, pose: Dictionary = {},
		ink_col: Color = OUTLINE) -> void:
	var keep := ink
	ink = ink_col
	var f := facing if absf(facing) > 0.01 else 1.0
	var head: float = clampf(float(pose.get("head", 0.0)), 0.0, 1.0)
	var rear: float = clampf(float(pose.get("rear", 0.0)), 0.0, 1.0)
	var kick: float = clampf(float(pose.get("kick", 0.0)), 0.0, 1.0)
	var glow: float = clampf(float(pose.get("glow", head)), 0.0, 1.0)
	var walk := bool(pose.get("walk", false))
	var fur := Color(0.2, 0.19, 0.2)
	var fur_lit := Color(0.3, 0.3, 0.3)
	var strand := Color(0.13, 0.15, 0.16)
	var leg := Color(0.4, 0.37, 0.34)
	var leg_far := Color(0.28, 0.26, 0.25)
	var hoof := Color(0.12, 0.11, 0.12)
	var bone := Color(0.86, 0.87, 0.92)
	var purple := Color(0.66, 0.44, 1.0)
	# the body pivots on the hind hips: nose up to rear, rump up to kick
	var tilt := rear * 0.3 - kick * 0.14
	var piv := Vector2(-0.6, 0.2)
	var Q := func(x: float, y: float) -> Vector2:
		var p := piv + (Vector2(x, y) - piv).rotated(-tilt)
		return Vector2(p.x * f * r, p.y * r)
	var G := func(x: float, y: float) -> Vector2:
		return Vector2(x * f * r, y * r)
	var g := t * 5.0
	var sw := sin(g) * 0.12 if walk else 0.0
	# --- far legs
	var fh_foot: Vector2 = G.call(-0.7 - sw - 0.8 * kick, 1.05 - 0.65 * kick)
	ci.draw_polyline(PackedVector2Array([Q.call(-0.62, 0.15), Q.call(-0.82, 0.58), fh_foot]), ink, r * 0.15 + OUTLINE_W * 2.0, true)
	ci.draw_polyline(PackedVector2Array([Q.call(-0.62, 0.15), Q.call(-0.82, 0.58), fh_foot]), leg_far, r * 0.15, true)
	var ff_foot: Vector2 = Q.call(0.5 + 0.25 * rear, 0.65) if rear > 0.05 else G.call(0.48 + sw, 1.05)
	ci.draw_line(Q.call(0.45, 0.15), ff_foot, ink, r * 0.15 + OUTLINE_W * 2.0, true)
	ci.draw_line(Q.call(0.45, 0.15), ff_foot, leg_far, r * 0.15, true)
	ci.draw_circle(fh_foot, r * 0.08, hoof)
	ci.draw_circle(ff_foot, r * 0.08, hoof)
	# --- antler glow behind everything at the front
	var hc: Vector2 = Q.call(1.08 + 0.12 * head, -0.38 + 0.42 * head)
	if glow > 0.02:
		ci.draw_circle(hc + G.call(-0.1, -0.55 + 0.4 * head), r * (0.7 + 0.25 * glow), Color(purple.r, purple.g, purple.b, 0.22 * glow))
	# --- body: hump at the shoulders, a ragged coat
	var body := PackedVector2Array([Q.call(-1.0, -0.12), Q.call(-0.92, -0.48), Q.call(-0.4, -0.56), Q.call(0.25, -0.82),
		Q.call(0.62, -0.66), Q.call(0.82, -0.12), Q.call(0.72, 0.28), Q.call(0.0, 0.3), Q.call(-0.72, 0.28), Q.call(-1.02, 0.08)])
	poly(ci, body, fur)
	ci.draw_polyline(PackedVector2Array([Q.call(-0.8, -0.4), Q.call(-0.3, -0.48), Q.call(0.22, -0.72), Q.call(0.55, -0.6)]), fur_lit, r * 0.06, true)
	# strands of coat hanging from belly and chest, swaying a little
	for i in 9:
		var x := lerpf(-0.85, 0.75, float(i) / 8.0)
		var drop := 0.22 + 0.16 * absf(sin(float(i) * 1.9))
		var sway := sin(t * 2.0 + float(i)) * 0.04
		ci.draw_line(Q.call(x, 0.22), Q.call(x + sway, 0.28 + drop), strand, r * 0.07, true)
	# --- near legs: the hind one with its backward hock
	var nh_foot: Vector2 = G.call(-0.58 + sw - 0.95 * kick, 1.05 - 0.6 * kick)
	var nh_hock: Vector2 = Q.call(-0.78 - 0.3 * kick, 0.62 - 0.1 * kick)
	ci.draw_polyline(PackedVector2Array([Q.call(-0.55, 0.12), nh_hock, nh_foot]), ink, r * 0.17 + OUTLINE_W * 2.0, true)
	ci.draw_polyline(PackedVector2Array([Q.call(-0.55, 0.12), nh_hock, nh_foot]), leg, r * 0.17, true)
	ci.draw_circle(nh_foot, r * 0.09, hoof)
	var nf_knee: Vector2 = Q.call(0.62 + 0.2 * rear, 0.55 - 0.1 * rear)
	var nf_foot: Vector2 = Q.call(0.62 + 0.42 * rear, 0.62) if rear > 0.05 else G.call(0.6 - sw, 1.05)
	ci.draw_polyline(PackedVector2Array([Q.call(0.55, 0.12), nf_knee, nf_foot]), ink, r * 0.17 + OUTLINE_W * 2.0, true)
	ci.draw_polyline(PackedVector2Array([Q.call(0.55, 0.12), nf_knee, nf_foot]), leg, r * 0.17, true)
	ci.draw_circle(nf_foot, r * 0.09, hoof)
	# --- neck, then the head: long muzzle, a bell of hair under the throat
	ci.draw_line(Q.call(0.58, -0.6), hc + G.call(-0.08, 0.0), fur, r * 0.42, true)
	var muzzle_tip: Vector2 = hc + G.call(0.52, 0.18 + 0.1 * head)
	var head_poly := PackedVector2Array([hc + G.call(-0.24, -0.2), hc + G.call(0.12, -0.24), muzzle_tip + G.call(0.02, -0.1),
		muzzle_tip + G.call(0.06, 0.06), muzzle_tip + G.call(-0.12, 0.14), hc + G.call(-0.06, 0.2), hc + G.call(-0.26, 0.08)])
	poly(ci, head_poly, fur_lit)
	ci.draw_circle(muzzle_tip + G.call(-0.02, -0.02), r * 0.03, hoof)
	var bell_top: Vector2 = hc + G.call(-0.1, 0.16)
	var bell := PackedVector2Array([bell_top + G.call(-0.06, 0.0), bell_top + G.call(0.06, 0.0), bell_top + G.call(0.02, 0.36),
		bell_top + G.call(-0.05, 0.42)])
	poly(ci, bell, strand, 1.4)
	# small ear and a pale eye that burns purple with the gravity
	poly(ci, PackedVector2Array([hc + G.call(-0.2, -0.18), hc + G.call(-0.42, -0.34), hc + G.call(-0.14, -0.08)]), fur, 1.4)
	var eye: Vector2 = hc + G.call(0.05, -0.06)
	ci.draw_circle(eye, r * 0.05, Color(0.9, 0.88, 1.0).lerp(purple, glow))
	# --- antlers: two broad, flat palms, each a short beam out of the skull that
	# widens into a paddle with tines along its top edge. Lowered with the head they
	# swing round to point forward, like a charge.
	var base: Vector2 = hc + G.call(-0.08, -0.2)
	var swing := head * 1.5
	# (u along the beam, v across it, negative v = the tined top edge)
	var bottom := [[0.0, 0.0], [0.3, 0.07], [0.65, 0.12], [0.95, 0.06]]
	var top := [[1.02, -0.16], [0.97, -0.46], [0.83, -0.34], [0.8, -0.7], [0.66, -0.47], [0.6, -0.8],
		[0.48, -0.5], [0.4, -0.72], [0.3, -0.42], [0.19, -0.5], [0.12, -0.2]]
	# far palm first (higher, smaller, in shade), then the near one
	for side in [[-1.95, 0.85, 0.75], [-2.55, 1.0, 1.0]]:
		var a: float = float(side[0]) + swing
		var size: float = float(side[1])
		var shade: float = float(side[2])
		var d := Vector2(cos(a), sin(a))
		var n := Vector2(d.y, -d.x)
		if n.y > 0.0:
			n = -n
		var pts := PackedVector2Array()
		for uv in bottom + top:
			var p: Vector2 = (d * float(uv[0]) - n * float(uv[1])) * r * size
			pts.append(base + Vector2(p.x * f, p.y))
		poly(ci, pts, bone.darkened(1.0 - shade), 1.6)
		if glow > 0.02:
			# veins of light running out to the tines
			for tv in [[0.97, -0.46], [0.8, -0.7], [0.6, -0.8], [0.4, -0.72], [0.19, -0.5]]:
				var q: Vector2 = (d * float(tv[0]) - n * float(tv[1])) * r * size
				var q0: Vector2 = d * r * size * 0.2
				ci.draw_line(base + Vector2(q0.x * f, q0.y), base + Vector2(q.x * f, q.y),
					Color(purple.r, purple.g, purple.b, 0.85 * glow), 1.6, true)
	ink = keep


## Troll: a hunched, pot-bellied swamp troll. Khaki warty skin, moss hanging off
## his head, shoulders and hips, twigs in his hair, huge red-rimmed yellow eyes, a
## long drooping nose, an underbite, and a tufted tail. He holds a whole tree by
## the middle of the trunk, both hands together, roots behind and crown in front.
## club: 0 = just struck (crown down in front), 1 = raised over his head; ~0.45 is
## the walking carry.
static func troll(ci: CanvasItem, r: float, facing: float, t: float, club: float = 0.45, ink_col: Color = OUTLINE) -> void:
	ink = ink_col
	var f := facing if absf(facing) > 0.01 else 1.0
	var skin := Color(0.74, 0.68, 0.47)
	var skin_dark := Color(0.6, 0.54, 0.36)
	var belly := Color(0.82, 0.77, 0.58)
	var moss := Color(0.45, 0.53, 0.2)
	var moss_dark := Color(0.32, 0.4, 0.14)
	var bark := Color(0.42, 0.29, 0.18)
	var bark_dark := Color(0.3, 0.2, 0.12)
	var leaf := Color(0.36, 0.56, 0.22)
	var sway := sin(t * 2.2) * r * 0.03
	var X := func(x: float, y: float) -> Vector2:
		return Vector2(x * f * r, y * r + sway)
	# tail, curling down behind him with a grassy tuft
	var tw := sin(t * 2.6) * 0.08
	var tail := PackedVector2Array([X.call(-0.5, 0.5), X.call(-0.95, 0.85), X.call(-1.3, 0.78 + tw), X.call(-1.45, 0.45 + tw)])
	ci.draw_polyline(tail, ink, r * 0.12 + OUTLINE_W * 2.0, true)
	ci.draw_polyline(tail, skin_dark, r * 0.12, true)
	for k in 4:
		var a := -PI * 0.5 + (float(k) - 1.5) * 0.35
		ci.draw_line(tail[3], tail[3] + Vector2(cos(a) * 0.9 * f, sin(a)) * r * 0.32, moss_dark, r * 0.08, true)
	# back leg and foot
	ci.draw_line(X.call(-0.28, 0.5), X.call(-0.32, 0.98), ink, r * 0.36 + OUTLINE_W * 2.0, true)
	ci.draw_line(X.call(-0.28, 0.5), X.call(-0.32, 0.98), skin_dark, r * 0.36, true)
	ellipse(ci, X.call(-0.2, 1.04), r * 0.32, r * 0.13, skin_dark)
	# the tree: gripped at the middle of the trunk, so as much tree sticks out
	# behind his hands as in front of them; swung from in front up over his head
	var ang := lerpf(0.35, -2.3, clampf(club, 0.0, 1.0))
	var d := Vector2(cos(ang) * f, sin(ang))
	var grip: Vector2 = X.call(0.45, 0.12).lerp(X.call(0.05, -0.75), clampf(club, 0.0, 1.0))
	var root_end := grip - d * r * 1.55
	var top := grip + d * r * 1.65
	var n := Vector2(-d.y, d.x)
	# far arm, behind the body, to the back hand on the trunk
	var back_hand := grip - d * r * 0.2
	ci.draw_line(X.call(-0.32, -0.32), back_hand, ink, r * 0.26 + OUTLINE_W * 2.0, true)
	ci.draw_line(X.call(-0.32, -0.32), back_hand, skin_dark, r * 0.26, true)
	# body: a pear with a pot belly
	ellipse(ci, X.call(0.0, 0.12), r * 0.74, r * 0.72, skin)
	ellipse(ci, X.call(0.2, 0.3), r * 0.46, r * 0.44, belly, 0.0)
	for w in [[0.3, 0.18, 0.05], [0.1, 0.42, 0.04], [-0.35, 0.0, 0.05], [0.42, 0.45, 0.035]]:
		ci.draw_circle(X.call(float(w[0]), float(w[1])), r * float(w[2]), skin_dark)
	# moss skirt
	var skirt := PackedVector2Array()
	for i in 11:
		var x := lerpf(-0.72, 0.68, float(i) / 10.0)
		skirt.append(X.call(x, 0.42 + (0.28 if i % 2 == 0 else 0.16) + 0.05 * sin(float(i) * 1.7)))
	skirt.append(X.call(0.62, 0.36))
	skirt.append(X.call(-0.66, 0.34))
	poly(ci, skirt, moss, 1.8)
	# front leg and the big flat foot
	ci.draw_line(X.call(0.22, 0.55), X.call(0.28, 0.98), ink, r * 0.4 + OUTLINE_W * 2.0, true)
	ci.draw_line(X.call(0.22, 0.55), X.call(0.28, 0.98), skin, r * 0.4, true)
	ellipse(ci, X.call(0.42, 1.05), r * 0.38, r * 0.15, skin)
	for k in 3:
		ci.draw_circle(X.call(0.58 + 0.1 * float(k), 1.02), r * 0.045, Color(0.88, 0.78, 0.66))
	# moss cloak over the shoulders and back, ragged at the hem
	var cloak := PackedVector2Array([X.call(-0.78, -0.3), X.call(-0.5, -0.64), X.call(-0.05, -0.76), X.call(0.34, -0.62)])
	for i in 9:
		var x := lerpf(0.34, -0.8, float(i) / 8.0)
		cloak.append(X.call(x, -0.22 + (0.22 if i % 2 == 0 else 0.06) + 0.14 * absf(x)))
	poly(ci, cloak, moss, 1.8)
	for k in 4:
		var x := -0.6 + 0.22 * float(k)
		ci.draw_line(X.call(x, -0.5), X.call(x - 0.04, -0.12 + 0.1 * absf(x)), moss_dark, 1.6, true)
	# the tree trunk, tapering toward the crown
	var trunk := PackedVector2Array([root_end + n * r * 0.17, top + n * r * 0.1, top - n * r * 0.1, root_end - n * r * 0.17])
	poly(ci, trunk, bark, 2.0)
	ci.draw_line(root_end.lerp(top, 0.15) + n * r * 0.04, root_end.lerp(top, 0.7) + n * r * 0.03, bark_dark, 1.6, true)
	# roots splaying out of the back end
	for s in [-1.0, 0.0, 1.0]:
		var rd: Vector2 = (-d).rotated(float(s) * 0.6)
		ci.draw_line(root_end, root_end + rd * r * 0.32, ink, r * 0.07 + OUTLINE_W * 1.6, true)
		ci.draw_line(root_end, root_end + rd * r * 0.32, bark, r * 0.07, true)
	# crown: snapped branches with clumps of leaves
	for s in [-1.0, 1.0]:
		var bfrom := root_end.lerp(top, 0.82)
		var bto: Vector2 = bfrom + d.rotated(float(s) * 0.7) * r * 0.65
		ci.draw_line(bfrom, bto, ink, r * 0.08 + OUTLINE_W * 1.6, true)
		ci.draw_line(bfrom, bto, bark, r * 0.08, true)
		circle(ci, bto, r * 0.2, leaf, 1.8)
	circle(ci, top + d * r * 0.12, r * 0.28, leaf, 2.0)
	circle(ci, top + d * r * 0.05 + n * r * 0.2, r * 0.17, leaf.lightened(0.12), 1.6)
	# hands: back one first, front one over the trunk
	circle(ci, back_hand, r * 0.17, skin_dark, 1.8)
	var front_hand := grip + d * r * 0.2
	ci.draw_line(X.call(0.3, -0.3), front_hand, ink, r * 0.28 + OUTLINE_W * 2.0, true)
	ci.draw_line(X.call(0.3, -0.3), front_hand, skin, r * 0.28, true)
	circle(ci, front_hand, r * 0.19, skin, 1.8)
	for k in 3:
		var nail := front_hand + n * r * (0.1 * (float(k) - 1.0)) + d * r * 0.16
		ci.draw_circle(nail, r * 0.04, Color(0.9, 0.8, 0.66))
	# head, hunched forward and low
	var hc: Vector2 = X.call(0.42, -0.62)
	# droopy ear at the back of the head
	poly(ci, PackedVector2Array([hc + Vector2(-0.12 * f, -0.12) * r, hc + Vector2(-0.6 * f, -0.3) * r,
		hc + Vector2(-0.18 * f, 0.08) * r]), skin, 1.8)
	ellipse(ci, hc, r * 0.46, r * 0.42, skin)
	# mossy hair with twigs poking out
	var hair := PackedVector2Array([hc + Vector2(-0.44 * f, 0.02) * r])
	for i in 7:
		var a := lerpf(PI, PI * 1.85, float(i) / 6.0)
		var rad := 0.46 if i % 2 == 0 else 0.6
		hair.append(hc + Vector2(cos(a) * 0.45 * f * (1.0 if i % 2 == 0 else 1.15), sin(a) * rad) * r + Vector2(-0.04 * f, -0.06) * r)
	hair.append(hc + Vector2(0.22 * f, -0.26) * r)
	poly(ci, hair, moss, 1.8)
	for tw2 in [[-0.2, -0.5, -0.4, -0.92], [0.05, -0.55, 0.12, -0.98]]:
		var ta: Vector2 = hc + Vector2(float(tw2[0]) * f, float(tw2[1])) * r
		var tb: Vector2 = hc + Vector2(float(tw2[2]) * f, float(tw2[3])) * r
		ci.draw_line(ta, tb, bark, r * 0.05, true)
		ci.draw_line(ta.lerp(tb, 0.55), ta.lerp(tb, 0.55) + Vector2(0.14 * f, -0.08) * r, bark, r * 0.04, true)
	# eyes: huge, yellow, red-rimmed and bloodshot
	for e in [[0.08, -0.08, 0.15], [0.32, -0.1, 0.12]]:
		var ec: Vector2 = hc + Vector2(float(e[0]) * f, float(e[1])) * r
		circle(ci, ec, r * (float(e[2]) + 0.03), Color(0.85, 0.5, 0.45), 1.6)
		ci.draw_circle(ec, r * float(e[2]), Color(0.98, 0.84, 0.3))
		ci.draw_circle(ec + Vector2(0.03 * f, 0.0) * r, r * float(e[2]) * 0.45, Color(0.12, 0.08, 0.06))
		ci.draw_circle(ec + Vector2(-0.02 * f, -0.04) * r, r * 0.03, Color(1, 1, 1))
	# long drooping nose
	var nose_a: Vector2 = hc + Vector2(0.22 * f, -0.02) * r
	var nose_b: Vector2 = hc + Vector2(0.5 * f, 0.24) * r
	ci.draw_line(nose_a, nose_b, ink, r * 0.2 + OUTLINE_W * 2.0, true)
	ci.draw_circle(nose_b, r * 0.15 + OUTLINE_W, ink)
	ci.draw_line(nose_a, nose_b, skin, r * 0.2, true)
	ci.draw_circle(nose_b, r * 0.15, skin)
	ci.draw_circle(nose_b + Vector2(-0.04 * f, 0.03) * r, r * 0.035, skin_dark)
	# lip and underbite teeth
	ellipse(ci, hc + Vector2(0.18 * f, 0.3) * r, r * 0.2, r * 0.07, Color(0.72, 0.45, 0.42), 1.6)
	for tx in [0.08, 0.24]:
		poly(ci, PackedVector2Array([hc + Vector2((float(tx) - 0.04) * f, 0.26) * r, hc + Vector2((float(tx) + 0.04) * f, 0.26) * r,
			hc + Vector2(float(tx) * f, 0.16) * r]), Color(0.96, 0.93, 0.8), 1.2)


## Pen: Penny's other half. Tall, purple-eared, wrapped in a yellow toga, with a
## long blowgun held across him.
static func _pen(ci: CanvasItem, r: float, t: float, facing: float) -> void:
	var f := facing if absf(facing) > 0.01 else 1.0
	var toga := Color(0.93, 0.72, 0.16)
	var toga_dark := Color(0.72, 0.5, 0.11)
	var fur := Color(0.87, 0.79, 0.73)
	var ear := Color(0.74, 0.42, 0.74)
	# legs
	ci.draw_line(Vector2(-r * 0.22 * f, r * 1.05), Vector2(-r * 0.3 * f, r * 0.5), ink, r * 0.24, true)
	ci.draw_line(Vector2(r * 0.26 * f, r * 1.05), Vector2(r * 0.32 * f, r * 0.5), ink, r * 0.24, true)
	# toga
	poly(ci, PackedVector2Array([Vector2(-r * 0.78 * f, r * 0.7), Vector2(r * 0.78 * f, r * 0.7),
		Vector2(r * 0.5 * f, -r * 0.5), Vector2(-r * 0.55 * f, -r * 0.42)]), toga)
	ci.draw_line(Vector2(-r * 0.45 * f, -r * 0.35), Vector2(r * 0.32 * f, r * 0.65), toga_dark, r * 0.13, true)
	# bare shoulder and welcoming hand
	ci.draw_line(Vector2(-r * 0.62 * f, -r * 0.28), Vector2(-r * 1.2 * f, -r * 0.02), fur, r * 0.26, true)
	ci.draw_circle(Vector2(-r * 1.28 * f, -r * 0.02), r * 0.2, fur)
	# head
	ellipse(ci, Vector2(r * 0.12 * f, -r * 0.95), r * 0.52, r * 0.55, fur)
	# tall ears
	poly(ci, PackedVector2Array([Vector2(-r * 0.18 * f, -r * 1.32), Vector2(r * 0.02 * f, -r * 1.92),
		Vector2(r * 0.3 * f, -r * 1.28)]), ear)
	poly(ci, PackedVector2Array([Vector2(r * 0.4 * f, -r * 1.3), Vector2(r * 0.66 * f, -r * 1.86),
		Vector2(r * 0.74 * f, -r * 1.12)]), ear)
	# eyes and muzzle
	ci.draw_circle(Vector2(-r * 0.02 * f, -r * 0.98), r * 0.12, Color(0.97, 0.85, 0.28))
	ci.draw_circle(Vector2(r * 0.42 * f, -r * 0.98), r * 0.12, Color(0.97, 0.85, 0.28))
	ellipse(ci, Vector2(r * 0.18 * f, -r * 0.74), r * 0.2, r * 0.14, Color(0.98, 0.95, 0.92), 0.0)
	# blowgun
	ci.draw_line(Vector2(-r * 1.35 * f, r * 0.22), Vector2(r * 1.0 * f, -r * 0.18), Color(0.52, 0.35, 0.2), r * 0.15, true)
	ci.draw_line(Vector2(-r * 1.35 * f, r * 0.22), Vector2(-r * 1.05 * f, r * 0.13), Color(0.78, 0.62, 0.3), r * 0.18, true)


## Ammit, side view after the Book of the Dead: a crocodile's head, a lion's
## yellow forequarters and a hippo's red-brown hindquarters, crouched low. In
## place of the lion's mane, a frilled lizard's frill: folded along the neck,
## flared into a scalloped fan round the head while "frill" (0..1) is up.
## pose: "walk" (prowl), "rake" 0..1 (a forepaw swipe), "gape" 0..1 (the jaws
## open), "sit" 0..1 (up on her forelegs into the regal pose of the papyrus,
## head level), "tilt" 0..1 (the head turned up to the sky).
static func ammit(ci: CanvasItem, r: float, facing: float, t: float, pose: Dictionary = {},
		ink_col: Color = OUTLINE) -> void:
	var keep := ink
	ink = ink_col
	var f := facing if absf(facing) > 0.01 else 1.0
	var P := func(x: float, y: float) -> Vector2: return Vector2(x * f * r, y * r)
	var croc := Color(0.3, 0.66, 0.36)
	var croc_dark := Color(0.18, 0.44, 0.24)
	var belly := Color(0.96, 0.86, 0.36)
	var lion := Color(0.98, 0.8, 0.32)
	var lion_dark := Color(0.86, 0.64, 0.22)
	var hippo := Color(0.6, 0.24, 0.17)
	var hippo_dark := Color(0.45, 0.17, 0.12)
	var claw := Color(0.97, 0.95, 0.9)
	var walk: bool = bool(pose.get("walk", false))
	var rake: float = clampf(float(pose.get("rake", 0.0)), 0.0, 1.0)
	var gape: float = clampf(float(pose.get("gape", 0.0)), 0.0, 1.0) * 0.65
	var frill: float = clampf(float(pose.get("frill", 0.0)), 0.0, 1.0)
	var sit: float = clampf(float(pose.get("sit", 0.0)), 0.0, 1.0)
	var tilt: float = clampf(float(pose.get("tilt", 0.0)), 0.0, 1.0)
	var step: float = sin(t * 5.0) if walk else 0.0
	var bob: float = absf(step) * r * 0.04
	# local (x forward, y down, in r) to the canvas
	var W := func(v: Vector2) -> Vector2: return Vector2(v.x * f * r, v.y * r + bob)
	var B := func(x: float, y: float) -> Vector2: return W.call(Vector2(x, y))
	# the forequarters lift about the hip as she sits; the head rides on them
	var FB := func(x: float, y: float) -> Vector2: return W.call(_ammit_local(Vector2(x, y), sit, 0.0, false))
	var HD := func(x: float, y: float) -> Vector2: return W.call(_ammit_local(Vector2(x, y), sit, tilt, true))
	# the far legs, a shade darker, out of step with the near ones
	var far_paw := Vector2(lerpf(0.52 - 0.12 * step, _ammit_local(Vector2(0.3, 0.05), sit, 0.0, false).x - 0.05, sit), 0.8)
	ci.draw_line(B.call(-0.55, 0.25), B.call(-0.5 - 0.1 * step + 0.15 * sit, 0.78), hippo_dark, r * 0.3, true)
	ci.draw_line(FB.call(0.3, 0.05), B.call(far_paw.x, far_paw.y), lion_dark, r * 0.16, true)
	# the tail stub and the lion's torso, then the hippo's rump over its back half
	ci.draw_line(B.call(-1.0, -0.05), B.call(-1.22, 0.18), ink, r * 0.16, true)
	poly(ci, PackedVector2Array([FB.call(-0.35, -0.42), FB.call(0.3, -0.38), FB.call(0.5, -0.1),
		FB.call(0.42, 0.28), FB.call(-0.25, 0.36)]), lion)
	ellipse(ci, B.call(-0.55, 0.06 * sit), r * 0.5, r * 0.42, hippo)
	# the seam where lion becomes hippo: the hatched band of the papyrus
	for k in 5:
		var y: float = -0.34 + 0.15 * float(k)
		ci.draw_line(FB.call(-0.12, y), FB.call(-0.04, y + 0.08), lion_dark, maxf(1.0, r * 0.04), true)
	# the near hind leg: a thick hippo haunch folded under, toes forward
	var hfoot: Vector2 = B.call(-0.5 + 0.12 * step + 0.18 * sit, 0.78)
	ci.draw_line(B.call(-0.62, 0.22), hfoot, ink, r * 0.32 + 2.0, true)
	ci.draw_line(B.call(-0.62, 0.22), hfoot, hippo, r * 0.32, true)
	ellipse(ci, hfoot + P.call(0.06, 0.02), r * 0.2, r * 0.09, hippo_dark, 1.4)
	# the near foreleg: long and straight, a lion's paw with white claws; a rake
	# throws it forward; sitting, it stands straight under the shoulder
	var sh_l: Vector2 = _ammit_local(Vector2(0.35, 0.02), sit, 0.0, false)
	var shoulder: Vector2 = W.call(sh_l)
	var paw_l := Vector2(lerpf(0.62 + 0.1 * step, sh_l.x + 0.06, sit), 0.8)
	var paw: Vector2 = W.call(paw_l.lerp(Vector2(1.2, 0.36), sin(rake * PI)))
	ci.draw_line(shoulder, paw, ink, r * 0.22 + 2.0, true)
	ci.draw_line(shoulder, paw, lion, r * 0.22, true)
	ellipse(ci, paw + P.call(0.08, 0.02), r * 0.16, r * 0.1, lion, 1.6)
	for k in 3:
		var cx: float = 0.14 + 0.06 * float(k)
		ci.draw_line(paw + P.call(cx, 0.06), paw + P.call(cx + 0.06, 0.14), claw, maxf(1.0, r * 0.04), true)
	# the neck: from the shoulders (body) up to the back of the head (head)
	poly(ci, PackedVector2Array([FB.call(0.22, -0.38), HD.call(0.72, -0.62), HD.call(0.86, -0.36),
		FB.call(0.48, -0.08)]), croc)
	# the frill: folded flat along the neck, or flared into a fan round the head
	var fcl := Vector2(0.7, -0.48)
	var fc: Vector2 = HD.call(fcl.x, fcl.y)
	var rx: float = lerpf(0.3, 0.62, frill)
	var ry: float = lerpf(0.2, 0.85, frill)
	# angles: 0 is forward (the head), PI/2 down, PI back, 3PI/2 up
	var a0: float = lerpf(0.8, 0.28, frill) * PI
	var a1: float = lerpf(1.2, 1.72, frill) * PI
	var outer := PackedVector2Array([fc])
	var inner := PackedVector2Array([fc])
	var n := 22
	for i in n + 1:
		var a: float = lerpf(a0, a1, float(i) / float(n))
		var scal: float = 1.0 + 0.09 * absf(sin(float(i) * PI * 0.5)) * frill
		var v := Vector2(cos(a) * rx * scal, sin(a) * ry * scal)
		if i == 0 or i == n:
			v *= 0.35
		outer.append(HD.call(fcl.x + v.x, fcl.y + v.y))
		inner.append(HD.call(fcl.x + v.x * 0.55, fcl.y + v.y * 0.55))
	if frill > 0.02:
		poly(ci, outer, Color(0.55, 0.36, 0.22), 1.8)
		ci.draw_colored_polygon(inner, Color(0.95, 0.52, 0.16))
		# the ribs that hold it open, and its speckles
		for i in range(1, n, 3):
			ci.draw_line(fc, outer[i + 1], Color(0.4, 0.24, 0.14, 0.8), maxf(1.0, r * 0.03), true)
		for i in range(2, n, 4):
			ci.draw_circle(fc + (outer[i] - fc) * 0.78, r * 0.035, Color(0.95, 0.88, 0.7, 0.9))
		# the white flash just behind the jaw
		ellipse(ci, HD.call(fcl.x + 0.08 * frill, fcl.y + 0.14 * frill), r * 0.12 * frill + 0.5, r * 0.2 * frill + 0.5,
			Color(0.98, 0.96, 0.9), 0.0)
	else:
		# folded: a ridged collar lying back along the neck
		for k in 3:
			var ox: float = 0.62 - 0.1 * float(k)
			var oy: float = -0.42 + 0.06 * float(k)
			poly(ci, PackedVector2Array([HD.call(ox + 0.12, oy - 0.12), HD.call(ox - 0.32, oy - 0.02),
				HD.call(ox + 0.06, oy + 0.08)]), Color(0.9, 0.5, 0.18) if k % 2 == 0 else Color(0.55, 0.36, 0.22), 1.4)
	# the crocodile head: upper jaw, then the lower jaw hinged under the eye
	var hinge_l := Vector2(0.82, -0.44)
	var lowr := PackedVector2Array()
	for q in [Vector2(0.8, -0.46), Vector2(1.55, -0.5), Vector2(1.5, -0.4), Vector2(0.86, -0.3)]:
		var qq: Vector2 = hinge_l + (q - hinge_l).rotated(gape)
		lowr.append(HD.call(qq.x, qq.y))
	poly(ci, lowr, belly, 1.8)
	if gape > 0.05:
		# the mouth's red inside
		poly(ci, PackedVector2Array([HD.call(hinge_l.x, hinge_l.y), HD.call(1.5, -0.54), lowr[1]]), Color(0.75, 0.2, 0.2), 0.0)
	var up := PackedVector2Array([HD.call(0.72, -0.72), HD.call(0.98, -0.8), HD.call(1.5, -0.66),
		HD.call(1.62, -0.56), HD.call(1.55, -0.48), HD.call(0.84, -0.42)])
	poly(ci, up, croc)
	for k in 6:
		var tx: float = 0.95 + 0.11 * float(k)
		poly(ci, PackedVector2Array([HD.call(tx, -0.49), HD.call(tx + 0.06, -0.49), HD.call(tx + 0.03, -0.42)]), claw, 0.0)
	# scutes down the head and the eye ridge, a red eye, the nostril
	for k in 4:
		ci.draw_circle(HD.call(0.74 + 0.1 * float(k), -0.72 + 0.02 * float(k)), r * 0.035, croc_dark)
	var eye: Vector2 = HD.call(0.92, -0.66)
	ellipse(ci, eye, r * 0.1, r * 0.07, Color(0.92, 0.3, 0.18), 1.4)
	ci.draw_circle(HD.call(0.94, -0.66), r * 0.035, Color(0.08, 0.06, 0.06))
	ci.draw_circle(HD.call(1.54, -0.62), r * 0.04, croc_dark)
	ink = keep


## A point of Ammit's body (local: x forward, y down, in radii) moved into a
## pose: the forequarters lift about the hip by `sit`; with `head`, it is also
## turned about the nape, level while she sits and up to the sky by `tilt`.
static func _ammit_local(p: Vector2, sit: float, tilt: float, head: bool) -> Vector2:
	var hip := Vector2(-0.45, 0.15)
	var lift: float = -0.6 * sit
	var q := p
	if head:
		var nape := Vector2(0.7, -0.5)
		q = nape + (q - nape).rotated(0.6 * sit - 1.35 * tilt)
	return hip + (q - hip).rotated(lift)


## Where Ammit's open mouth is, relative to her, in a pose (for what she eats
## to fall into).
static func ammit_mouth(r: float, facing: float, sit: float, tilt: float) -> Vector2:
	var f := facing if absf(facing) > 0.01 else 1.0
	var v: Vector2 = _ammit_local(Vector2(1.25, -0.5), sit, tilt, true)
	return Vector2(v.x * f * r, v.y * r)


## The abdomen's control point and tip (local, in radii) at `aim` 0..1: at
## rest it lies behind under the wing cases; aimed, it is swung down and
## forward under the legs, the tip pointing ahead.
static func _beetle_tail(aim: float) -> Array:
	var base := Vector2(-0.55, 0.12)
	var ctrl: Vector2 = Vector2(-0.95, 0.12).lerp(Vector2(-1.05, 0.95), aim)
	var tip: Vector2 = Vector2(-1.02, 0.1).lerp(Vector2(0.2, 0.62), aim)
	return [base, ctrl, tip]


## Where the spray comes out, relative to the beetle drawn `r` wide.
static func bombardier_nozzle(r: float, facing: float, aim: float) -> Vector2:
	var f := facing if absf(facing) > 0.01 else 1.0
	var tip: Vector2 = _beetle_tail(aim)[2]
	return Vector2(tip.x * f * r, tip.y * r)


## The Bombardier Beetle, side view after the photo: cream wing cases with
## black bands, an orange head and thorax, long orange legs and feelers.
## pose: "walk"; "aim" 0..1 swings the banded abdomen down and forward under
## its legs to spray ahead (the rear lifts a little as it does).
static func bombardier(ci: CanvasItem, r: float, facing: float, t: float, pose: Dictionary = {},
		ink_col: Color = OUTLINE) -> void:
	var keep := ink
	ink = ink_col
	var f := facing if absf(facing) > 0.01 else 1.0
	var aim: float = clampf(float(pose.get("aim", 0.0)), 0.0, 1.0)
	var walk: bool = bool(pose.get("walk", false))
	var P := func(x: float, y: float) -> Vector2: return Vector2(x * f * r, y * r)
	var orange := Color(0.86, 0.5, 0.2)
	var orange_dark := Color(0.62, 0.32, 0.12)
	var cream := Color(0.96, 0.92, 0.78)
	var black := Color(0.12, 0.1, 0.1)
	var lift: float = -0.18 * aim
	# the legs: three pairs, the far ones darker, stepping in turn
	for i in 3:
		var hx: float = 0.25 - 0.32 * float(i)
		var sw: float = sin(t * 11.0 + float(i) * 2.1) * 0.12 if walk else 0.0
		ci.draw_polyline(PackedVector2Array([P.call(hx, 0.15), P.call(hx - 0.15 + sw, 0.42), P.call(hx - 0.05 + sw * 1.4, 0.82)]),
			orange_dark, maxf(1.2, r * 0.07), true)
	# the abdomen, banded black and cream, from under the wing cases to its tip
	var tl: Array = _beetle_tail(aim)
	var pts := PackedVector2Array()
	for i in 9:
		var s: float = float(i) / 8.0
		var q: Vector2 = (tl[0] as Vector2).lerp(tl[1], s).lerp((tl[1] as Vector2).lerp(tl[2], s), s)
		pts.append(P.call(q.x, q.y))
	for i in 8:
		var w: float = r * lerpf(0.26, 0.11, float(i) / 7.0)
		ci.draw_line(pts[i], pts[i + 1], ink, w + 2.0, true)
	for i in 8:
		var w: float = r * lerpf(0.26, 0.11, float(i) / 7.0)
		ci.draw_line(pts[i], pts[i + 1], black if i % 2 == 0 else cream, w, true)
	# the wing cases, the rear lifting as the abdomen comes round
	var el := PackedVector2Array()
	for i in 24:
		var a: float = PI + PI * float(i) / 23.0
		var y: float = sin(a) * 0.42 + lift * (cos(a) * -0.5 + 0.5)
		el.append(P.call(-0.3 + cos(a) * 0.62, y))
	el.append(P.call(0.32, 0.12))
	el.append(P.call(-0.92, 0.12 + lift))
	poly(ci, el, cream)
	# the black bands across them
	# (each follows the dome: its top edge traced along the case's outline)
	var dome := func(x: float) -> float:
		var u: float = clampf((x + 0.3) / 0.62, -1.0, 1.0)
		return -0.42 * sqrt(1.0 - u * u) + lift * (0.5 - u * 0.5) * 0.5 + 0.03
	for b in [[-0.74, 0.16], [-0.3, 0.18]]:
		var bx: float = float(b[0])
		var band := PackedVector2Array()
		for i in 5:
			var x: float = bx + float(b[1]) * float(i) / 4.0
			band.append(P.call(x, dome.call(x)))
		band.append(P.call(bx + float(b[1]), 0.08))
		band.append(P.call(bx, 0.08 + lift * 0.3))
		ci.draw_colored_polygon(band, black)
	ci.draw_line(P.call(-0.92, -0.05 + lift), P.call(0.3, -0.08), Color(0.8, 0.74, 0.6), maxf(1.0, r * 0.04), true)
	# thorax and head
	ellipse(ci, P.call(0.42, -0.06), r * 0.2, r * 0.22, orange)
	ellipse(ci, P.call(0.66, 0.04), r * 0.17, r * 0.15, orange)
	ci.draw_circle(P.call(0.74, -0.01), r * 0.06, black)
	# the mandibles and the long feelers
	ci.draw_line(P.call(0.8, 0.1), P.call(0.9, 0.16), orange_dark, maxf(1.0, r * 0.06), true)
	var sway: float = sin(t * 3.0) * 0.05
	ci.draw_polyline(PackedVector2Array([P.call(0.76, -0.06), P.call(1.05, 0.1 + sway), P.call(1.25, 0.55 - sway)]),
		orange_dark, maxf(1.0, r * 0.04), true)
	ci.draw_polyline(PackedVector2Array([P.call(0.72, -0.08), P.call(1.0, -0.2 - sway), P.call(1.3, 0.05 + sway)]),
		orange_dark, maxf(1.0, r * 0.04), true)
	ink = keep


## The Culverin Goblin: a small green goblin in a leather jerkin with a bronze
## culverin longer than he is on his shoulder, angled up for the lob.
## pose: "walk"; "fire" -1, or 0..1 through the shot (flash, then smoke);
## "reload" 1..0 (the ramrod working in the muzzle while it runs);
## "kick" (leaning back as he skids).
static func culverin_goblin(ci: CanvasItem, r: float, facing: float, t: float, pose: Dictionary = {},
		ink_col: Color = OUTLINE) -> void:
	var keep := ink
	ink = ink_col
	var f := facing if absf(facing) > 0.01 else 1.0
	var walk: bool = bool(pose.get("walk", false))
	var fire: float = float(pose.get("fire", -1.0))
	var reload: float = clampf(float(pose.get("reload", 0.0)), 0.0, 1.0)
	var lean: float = -0.12 if bool(pose.get("kick", false)) else 0.0
	var P := func(x: float, y: float) -> Vector2: return Vector2((x + lean * (0.6 - y) * 0.5) * f * r, y * r)
	var skin := Color(0.5, 0.74, 0.3)
	var skin_dark := Color(0.34, 0.54, 0.2)
	var leather := Color(0.52, 0.34, 0.2)
	var bronze := Color(0.8, 0.58, 0.24)
	var bronze_dark := Color(0.55, 0.38, 0.14)
	var step: float = sin(t * 9.0) * 0.1 if walk else 0.0
	# legs
	ci.draw_line(P.call(-0.12, 0.4), P.call(-0.18 + step, 0.95), ink, r * 0.17, true)
	ci.draw_line(P.call(0.14, 0.4), P.call(0.2 - step, 0.95), ink, r * 0.17, true)
	# body: the jerkin and a belt
	poly(ci, PackedVector2Array([P.call(-0.34, -0.3), P.call(0.3, -0.3), P.call(0.4, 0.48), P.call(-0.42, 0.48)]), leather)
	ci.draw_line(P.call(-0.4, 0.22), P.call(0.38, 0.22), Color(0.3, 0.2, 0.12), r * 0.1, true)
	# the head: big ears, a long nose, a grin
	var hc: Vector2 = P.call(0.02, -0.66)
	poly(ci, PackedVector2Array([hc + P.call(-0.2, -0.05), hc + P.call(-0.78, -0.3), hc + P.call(-0.22, 0.14)]), skin, 1.6)
	poly(ci, PackedVector2Array([hc + P.call(0.22, -0.08), hc + P.call(0.62, -0.42), hc + P.call(0.26, 0.1)]), skin, 1.6)
	ellipse(ci, hc, r * 0.34, r * 0.32, skin)
	poly(ci, PackedVector2Array([hc + P.call(0.2, -0.02), hc + P.call(0.52, 0.1), hc + P.call(0.22, 0.12)]), skin_dark, 1.4)
	ci.draw_circle(hc + P.call(0.12, -0.1), r * 0.07, Color(0.98, 0.85, 0.2))
	ci.draw_circle(hc + P.call(0.14, -0.1), r * 0.03, Color(0.08, 0.06, 0.05))
	ci.draw_line(hc + P.call(0.0, 0.17), hc + P.call(0.2, 0.16), Color(0.25, 0.1, 0.08), maxf(1.0, r * 0.04), true)
	# the culverin on his shoulder: breech behind, muzzle up and ahead
	var breech: Vector2 = P.call(-0.75, -0.18)
	var muzzle: Vector2 = P.call(1.32, -0.8)
	ci.draw_line(breech, muzzle, ink, r * 0.3 + 2.4, true)
	ci.draw_line(breech, muzzle, bronze, r * 0.3, true)
	ci.draw_line(breech + P.call(0.0, -0.06), muzzle + P.call(0.0, -0.06), Color(0.95, 0.8, 0.45), r * 0.06, true)
	for k in [0.15, 0.55, 0.92]:
		var band: Vector2 = breech.lerp(muzzle, float(k))
		ci.draw_line(band + P.call(-0.04, -0.17), band + P.call(0.04, 0.17), bronze_dark, r * 0.08, true)
	circle(ci, muzzle, r * 0.19, bronze_dark, 1.6)
	ci.draw_circle(muzzle, r * 0.1, Color(0.1, 0.08, 0.08))
	circle(ci, breech, r * 0.16, bronze_dark, 1.6)
	# his arms: one under the barrel, one at the touch hole
	ci.draw_line(P.call(0.2, -0.18), breech.lerp(muzzle, 0.42), skin, r * 0.14, true)
	ci.draw_line(P.call(-0.2, -0.15), breech.lerp(muzzle, 0.08), skin, r * 0.14, true)
	# reloading: the ramrod in and out of the muzzle
	if reload > 0.02 and fire < 0.0:
		var along: Vector2 = (muzzle - breech).normalized()
		var depth: float = absf(sin(reload * PI * 3.0))
		var rod_end: Vector2 = muzzle + along * r * (0.2 + 0.7 * depth)
		ci.draw_line(muzzle - along * r * 0.2, rod_end, Color(0.45, 0.3, 0.16), maxf(1.2, r * 0.07), true)
		ci.draw_circle(rod_end, r * 0.06, Color(0.6, 0.6, 0.62))
	# the shot: a flash at the muzzle, then a rolling cloud of smoke
	if fire >= 0.0:
		var along2: Vector2 = (muzzle - breech).normalized()
		if fire < 0.35:
			var k: float = fire / 0.35
			ci.draw_circle(muzzle + along2 * r * 0.2, r * (0.45 - 0.25 * k), Color(1.0, 0.85, 0.35, 1.0 - k))
			ci.draw_circle(muzzle + along2 * r * 0.2, r * (0.22 - 0.12 * k), Color(1.0, 1.0, 0.85, 1.0 - k))
		for i in 4:
			var o: Vector2 = along2 * r * (0.35 + 0.9 * fire + 0.25 * float(i)) + Vector2(0.0, -r * 0.35 * fire * float(i))
			ci.draw_circle(muzzle + o, r * (0.18 + 0.3 * fire), Color(0.85, 0.85, 0.82, 0.55 * (1.0 - fire)))
	ink = keep


## The Mantis Shrimp, side view: a long banded green body, orange legs, a tail
## fan with eye spots, stalked eyes and the two raptorial clubs folded under
## the head. pose: "walk"; "wind" 0..1 (the clubs cocked back, glowing hotter);
## "punch" 1..0 (the club flung out, the flash and the boiling bubble).
static func mantis_shrimp(ci: CanvasItem, r: float, facing: float, t: float, pose: Dictionary = {},
		ink_col: Color = OUTLINE) -> void:
	var keep := ink
	ink = ink_col
	var f := facing if absf(facing) > 0.01 else 1.0
	var walk: bool = bool(pose.get("walk", false))
	var wind: float = clampf(float(pose.get("wind", 0.0)), 0.0, 1.0)
	var punch: float = clampf(float(pose.get("punch", 0.0)), 0.0, 1.0)
	var P := func(x: float, y: float) -> Vector2: return Vector2(x * f * r, y * r)
	var shell := Color(0.24, 0.66, 0.5)
	var shell_lt := Color(0.5, 0.86, 0.62)
	var leg := Color(0.96, 0.46, 0.2)
	var club := Color(0.95, 0.34, 0.3)
	var blue := Color(0.3, 0.55, 0.92)
	var bob: float = sin(t * 9.0) * r * 0.03 if walk else 0.0
	var B := func(x: float, y: float) -> Vector2: return P.call(x, y) + Vector2(0.0, bob)
	# walking legs
	for i in 4:
		var lx: float = 0.1 - 0.24 * float(i)
		var sw: float = sin(t * 12.0 + float(i) * 1.5) * 0.08 if walk else 0.0
		ci.draw_line(B.call(lx, 0.1), P.call(lx - 0.06 + sw, 0.6), leg, maxf(1.2, r * 0.08), true)
	# the tail fan, blue edged, with its eye spots
	poly(ci, PackedVector2Array([B.call(-0.95, 0.0), B.call(-1.35, -0.18), B.call(-1.4, 0.2), B.call(-1.25, 0.42),
		B.call(-0.9, 0.22)]), shell_lt)
	ci.draw_circle(B.call(-1.2, 0.0), r * 0.06, blue)
	ci.draw_circle(B.call(-1.22, 0.24), r * 0.06, blue)
	# the body, segment by segment, banded
	for i in 6:
		var sx: float = -0.82 + 0.26 * float(i)
		var rr: float = 0.2 + 0.02 * float(i)
		ellipse(ci, B.call(sx, -0.02), r * 0.17, r * rr, shell)
		ci.draw_arc(B.call(sx, -0.02), r * rr * 0.65, PI * 1.2, PI * 1.8, 6, shell_lt, maxf(1.0, r * 0.05), true)
	# head plate and the stalked eyes, striped and turning
	ellipse(ci, B.call(0.62, -0.08), r * 0.24, r * 0.2, shell)
	for e in [[0.72, -0.48, 0.0], [0.6, -0.44, 1.3]]:
		var eye: Vector2 = B.call(float(e[0]), float(e[1]))
		ci.draw_line(B.call(float(e[0]) - 0.04, -0.2), eye, shell, maxf(1.2, r * 0.07), true)
		var wob: float = sin(t * 2.0 + float(e[2])) * 0.04
		ellipse(ci, eye + P.call(wob, 0.0), r * 0.09, r * 0.11, Color(0.86, 0.72, 0.3), 1.2)
		ci.draw_line(eye + P.call(-0.08 + wob, 0.0), eye + P.call(0.08 + wob, 0.0), Color(0.25, 0.15, 0.1), maxf(1.0, r * 0.03), true)
	# antennal scales
	poly(ci, PackedVector2Array([B.call(0.8, -0.18), B.call(1.12, -0.36), B.call(0.86, -0.08)]), Color(0.95, 0.55, 0.45), 1.2)
	# the clubs: folded under the head, cocked back on the wind-up, flung out
	# on the punch
	var shoulder: Vector2 = B.call(0.66, 0.08)
	var rest_fist := Vector2(0.86, 0.3)
	var cocked := Vector2(0.5, 0.38)
	var out := Vector2(1.45, 0.08)
	var fl: Vector2 = rest_fist.lerp(cocked, wind)
	if punch > 0.0:
		fl = out.lerp(rest_fist, 1.0 - punch)
	var elbow := Vector2((0.66 + fl.x) * 0.5 + 0.08, maxf(0.08, fl.y) + 0.08 * (1.0 - punch))
	var fist: Vector2 = P.call(fl.x, fl.y) + Vector2(0.0, bob)
	ci.draw_polyline(PackedVector2Array([shoulder, P.call(elbow.x, elbow.y) + Vector2(0.0, bob), fist]), ink, r * 0.16 + 2.0, true)
	ci.draw_polyline(PackedVector2Array([shoulder, P.call(elbow.x, elbow.y) + Vector2(0.0, bob), fist]), club, r * 0.16, true)
	if wind > 0.0 and punch <= 0.0:
		# the heat building in the club
		ci.draw_circle(fist, r * (0.16 + 0.14 * wind), Color(1.0, 0.75, 0.3, 0.25 + 0.4 * wind))
	circle(ci, fist, r * 0.13, club, 1.6)
	if punch > 0.0:
		# the strike: a white flash and a boiling bubble at the fist
		var k: float = 1.0 - punch
		ci.draw_circle(fist + P.call(0.12, 0.0), r * (0.36 - 0.2 * k), Color(1.0, 0.97, 0.85, punch))
		ci.draw_arc(fist + P.call(0.12, 0.0), r * (0.3 + 0.6 * k), 0.0, TAU, 18, Color(0.85, 0.96, 1.0, punch), maxf(1.2, r * 0.07), true)
	ink = keep


## The Pistol Shrimp, side view: a coral shrimp with a banded tail curling
## behind, stalk eyes, long feelers, a little picking claw and one snapping
## claw nearly as big as its body. pose: "snap" -1 while cocked (the hammer
## finger raised), else 0..1 through a snap (shut, the flash at the tip, then
## cocking again); "walk" steps the legs; "kick" draws the backward rush.
static func pistol_shrimp(ci: CanvasItem, r: float, facing: float, t: float, pose: Dictionary = {},
		ink_col: Color = OUTLINE) -> void:
	var keep := ink
	ink = ink_col
	var f := facing if absf(facing) > 0.01 else 1.0
	var P := func(x: float, y: float) -> Vector2: return Vector2(x * f * r, y * r)
	var shell := Color(0.93, 0.45, 0.38)
	var band := Color(0.99, 0.75, 0.62)
	var claw := Color(0.96, 0.56, 0.26)
	var tipc := Color(0.99, 0.9, 0.74)
	var snap: float = float(pose.get("snap", -1.0))
	var walk: bool = bool(pose.get("walk", false))
	var bob: float = sin(t * 9.0) * r * 0.03 if walk else sin(t * 2.0) * r * 0.02
	var B := func(x: float, y: float) -> Vector2: return P.call(x, y) + Vector2(0.0, bob)
	# walking legs under the body, ticking in turn
	for i in 4:
		var lx: float = 0.15 - 0.22 * float(i)
		var sw: float = sin(t * 12.0 + float(i) * 1.6) * 0.08 if walk else 0.0
		ci.draw_line(B.call(lx, 0.12), P.call(lx - 0.08 + sw, 0.62), ink, maxf(1.2, r * 0.07), true)
	# the tail fan, then the abdomen's segments from the back forward
	poly(ci, PackedVector2Array([B.call(-0.86, 0.12), B.call(-1.22, 0.02), B.call(-1.12, 0.36),
		B.call(-1.2, 0.58), B.call(-0.8, 0.36)]), band)
	var segs := [[-0.8, 0.08, 0.17], [-0.64, -0.04, 0.21], [-0.45, -0.1, 0.25], [-0.24, -0.12, 0.28]]
	for sg in segs:
		ellipse(ci, B.call(float(sg[0]), float(sg[1])), r * float(sg[2]) * 1.05, r * float(sg[2]), shell)
		ci.draw_arc(B.call(float(sg[0]), float(sg[1])), r * float(sg[2]) * 0.62, PI * 1.15, PI * 1.85, 8, band, maxf(1.0, r * 0.06), true)
	# the snapping claw's arm, tucked under the head shield
	ci.draw_line(B.call(0.3, 0.04), B.call(0.68, 0.08), ink, r * 0.2 + 2.0, true)
	ci.draw_line(B.call(0.3, 0.04), B.call(0.68, 0.08), shell, r * 0.2, true)
	# the head shield, with a beak over the eyes
	ellipse(ci, B.call(0.18, -0.06), r * 0.42, r * 0.3, shell)
	poly(ci, PackedVector2Array([B.call(0.42, -0.26), B.call(0.74, -0.2), B.call(0.48, -0.12)]), shell, 1.4)
	# feelers, swaying
	var sway: float = sin(t * 3.0) * 0.08
	ci.draw_polyline(PackedVector2Array([B.call(0.56, -0.2), B.call(0.95, -0.55 + sway), B.call(1.35, -0.7 - sway)]), ink, maxf(1.0, r * 0.04), true)
	ci.draw_polyline(PackedVector2Array([B.call(0.52, -0.22), B.call(0.75, -0.78 - sway), B.call(1.05, -1.05 + sway)]), ink, maxf(1.0, r * 0.04), true)
	# stalk eyes
	ci.draw_line(B.call(0.42, -0.2), B.call(0.5, -0.36), ink, maxf(1.2, r * 0.07), true)
	circle(ci, B.call(0.52, -0.4), r * 0.09, Color(0.1, 0.08, 0.1), 1.2)
	ci.draw_circle(B.call(0.54, -0.43), r * 0.03, Color(1, 1, 1))
	# the little picking claw, low
	ci.draw_line(B.call(0.4, 0.12), P.call(0.72, 0.4), shell, r * 0.1, true)
	ci.draw_line(P.call(0.72, 0.4), P.call(0.86, 0.36), claw, r * 0.08, true)
	ci.draw_line(P.call(0.72, 0.4), P.call(0.86, 0.46), claw, r * 0.07, true)
	# the snapping claw: the swollen palm, then the hammer finger on top
	ellipse(ci, B.call(0.98, 0.08), r * 0.38, r * 0.25, claw)
	poly(ci, PackedVector2Array([B.call(1.24, 0.0), B.call(1.5, 0.08), B.call(1.26, 0.22)]), tipc, 1.6)
	var open := 1.0
	if snap >= 0.0:
		open = 0.0 if snap < 0.6 else (snap - 0.6) / 0.4
	var hinge: Vector2 = B.call(0.78, -0.12)
	var reach: Vector2 = Vector2(0.68 * f, 0.1) * r
	var along: Vector2 = reach.rotated(-1.0 * f * open)
	var side := Vector2(-along.y, along.x).normalized() * r * 0.11 * (-f)
	poly(ci, PackedVector2Array([hinge + side, hinge + along * 0.6 + side * 0.9, hinge + along,
		hinge + along * 0.6 - side * 0.5, hinge - side * 0.6]), claw, 1.6)
	ci.draw_circle(hinge, r * 0.06, ink)
	# the snap: a white-hot flash at the tip and the shock ring leaving it
	if snap >= 0.0 and snap < 0.75:
		var tip: Vector2 = B.call(1.52, 0.08)
		var k: float = snap / 0.75
		ci.draw_circle(tip, r * (0.32 - 0.22 * k), Color(1.0, 0.98, 0.85, 1.0 - k))
		ci.draw_arc(tip, r * (0.25 + 0.9 * k), 0.0, TAU, 20, Color(0.85, 0.96, 1.0, 0.9 * (1.0 - k)), maxf(1.2, r * 0.08), true)
		for i in 6:
			var a: float = TAU * float(i) / 6.0 + 0.3
			ci.draw_line(tip + Vector2(cos(a), sin(a)) * r * 0.12, tip + Vector2(cos(a), sin(a)) * r * (0.3 + 0.3 * (1.0 - k)),
				Color(1.0, 0.95, 0.7, 1.0 - k), maxf(1.0, r * 0.05), true)
	# the kick: rush lines out in front as it skids backwards
	if bool(pose.get("kick", false)):
		for i in 3:
			var y: float = -0.25 + 0.25 * float(i)
			ci.draw_line(P.call(1.7, y), P.call(2.1, y), Color(1, 1, 1, 0.55), maxf(1.0, r * 0.06), true)
	ink = keep


## Where a rider's feet go on the Shelled Nessie: this far above her middle.
static func nessie_seat(r: float) -> float:
	return r * 0.5


## Where the Shelled Nessie's beam leaves her mouth.
static func nessie_mouth(r: float, facing: float) -> Vector2:
	var f := facing if absf(facing) > 0.01 else 1.0
	return Vector2(1.5 * f * r, -0.93 * r)


## The Shelled Nessie, side view at the waterline: the loch's long-necked
## shape, olive with a cream throat and a ragged weed mane, two humps of tail
## breaking the surface behind, a low mossy terrapin shell to sit on, and a sea
## lion's front flippers: long brown leather, wide at the wrist, the digits
## ridged through and the little nails set back from the edge.
## pose: "swim" rows the flippers, "rear" 0..1 lifts them for a slap, "slap"
## 1..0 is what is left of one landing, "beam" 1..0 of a shot.
static func nessie(ci: CanvasItem, r: float, facing: float, t: float, pose: Dictionary = {},
		ink_col: Color = OUTLINE) -> void:
	var keep := ink
	ink = ink_col
	var f := facing if absf(facing) > 0.01 else 1.0
	var P := func(x: float, y: float) -> Vector2: return Vector2(x * f * r, y * r)
	var hide := Color(0.4, 0.53, 0.33)
	var hide_dark := Color(0.28, 0.39, 0.25)
	var throat := Color(0.89, 0.86, 0.64)
	var shell := Color(0.43, 0.31, 0.2)
	var scute := Color(0.58, 0.44, 0.26)
	var moss := Color(0.45, 0.66, 0.24)
	var foam := Color(0.86, 0.96, 1.0, 0.7)
	var swim: bool = bool(pose.get("swim", false))
	var rear: float = clampf(float(pose.get("rear", 0.0)), 0.0, 1.0)
	var slap: float = clampf(float(pose.get("slap", 0.0)), 0.0, 1.0)
	var shot: float = clampf(float(pose.get("beam", 0.0)), 0.0, 1.0)
	var row: float = sin(t * 5.0) if swim else 0.2 * sin(t * 1.6)
	var thin: float = maxf(1.0, r * 0.045)

	# the two humps of her tail, rolling, and the tip
	var roll: float = sin(t * 2.6) * 0.06
	for h in [[-1.55, 0.2, 0.3 - roll], [-1.12, 0.24, 0.42 + roll]]:
		var hump := PackedVector2Array()
		for i in 9:
			var a: float = PI + PI * float(i) / 8.0
			hump.append(P.call(float(h[0]) + cos(a) * float(h[1]), 0.38 + sin(a) * float(h[2])))
		poly(ci, hump, hide_dark, 1.8)
	poly(ci, PackedVector2Array([P.call(-1.74, 0.36), P.call(-2.0, 0.1 + roll), P.call(-1.84, 0.4)]), hide_dark, 1.4)

	# the far flipper, behind everything of her body
	_sea_lion_flipper(ci, Vector2(0.5, 0.16), r * 0.85, f, -row, rear, slap, Color(0.3, 0.21, 0.17))
	# the small hind flipper, trailing
	poly(ci, PackedVector2Array([P.call(-0.55, 0.3), P.call(-1.0, 0.62 + 0.05 * row), P.call(-0.84, 0.7), P.call(-0.36, 0.45)]), hide_dark, 1.6)

	# the belly under the shell's rim
	ellipse(ci, P.call(0.05, 0.2), r * 0.9, r * 0.38, hide, 2.0)

	# the neck: an S up out of the chest, swaying, drawn back as she rears
	var sway: float = sin(t * 1.8) * 0.03 - 0.1 * rear
	var head := Vector2(1.12 + sway, -0.96)
	poly(ci, PackedVector2Array([P.call(0.45, -0.05), P.call(0.72, -0.2), P.call(0.8, -0.42), P.call(0.76 + sway * 0.5, -0.64),
		P.call(head.x - 0.22, head.y - 0.04), P.call(head.x + 0.08, head.y + 0.12), P.call(1.02 + sway * 0.5, -0.6),
		P.call(1.12, -0.34), P.call(1.02, 0.1), P.call(0.72, 0.34)]), hide, 2.0)
	ci.draw_polyline(PackedVector2Array([P.call(head.x + 0.02, head.y + 0.16), P.call(0.96 + sway * 0.5, -0.6),
		P.call(1.04, -0.32), P.call(0.94, 0.06), P.call(0.72, 0.26)]), throat, r * 0.12, true)
	# the weed mane down the back of it
	for i in 4:
		var my: float = -0.9 + 0.19 * float(i)
		var mx: float = [0.92, 0.82, 0.8, 0.78][i] + sway * (1.0 - 0.25 * float(i))
		var hang: float = sin(t * 2.2 + float(i)) * 0.04
		poly(ci, PackedVector2Array([P.call(mx + 0.06, my - 0.04), P.call(mx - 0.22, my + 0.04 + hang), P.call(mx + 0.02, my + 0.1)]), moss, 1.2)

	# the head: long and flat, a small kind eye, the jaw dropping for the beam
	var gape: float = 0.16 * shot
	poly(ci, PackedVector2Array([P.call(head.x - 0.1, head.y + 0.02), P.call(head.x + 0.4, head.y + 0.02 + gape),
		P.call(head.x + 0.34, head.y + 0.11 + gape), P.call(head.x - 0.04, head.y + 0.15)]), throat, 1.5)
	poly(ci, PackedVector2Array([P.call(head.x - 0.26, head.y - 0.04), P.call(head.x - 0.12, head.y - 0.2),
		P.call(head.x + 0.12, head.y - 0.2), P.call(head.x + 0.42, head.y - 0.1), P.call(head.x + 0.46, head.y),
		P.call(head.x + 0.1, head.y + 0.04), P.call(head.x - 0.16, head.y + 0.07)]), hide, 1.8)
	ci.draw_circle(P.call(head.x + 0.02, head.y - 0.09), r * 0.075, Color(0.09, 0.08, 0.08))
	ci.draw_circle(P.call(head.x + 0.04, head.y - 0.12), r * 0.028, Color(1, 1, 1))
	ci.draw_circle(P.call(head.x + 0.37, head.y - 0.07), r * 0.03, hide_dark)
	if shot > 0.0:
		ci.draw_circle(P.call(head.x + 0.4, head.y + 0.03), r * 0.16 * shot, Color(0.55, 0.86, 1.0, 0.85))

	# the shell: low and broad, flat enough on top to stand on
	var dome := PackedVector2Array([P.call(-0.92, 0.16), P.call(-0.86, -0.14), P.call(-0.62, -0.4), P.call(-0.3, -0.53),
		P.call(0.18, -0.54), P.call(0.5, -0.4), P.call(0.72, -0.14), P.call(0.78, 0.14), P.call(0.0, 0.24)])
	poly(ci, dome, shell, 2.2)
	for sc in [[-0.5, -0.17, 0.22], [-0.04, -0.25, 0.26], [0.42, -0.16, 0.2]]:
		var plate := PackedVector2Array()
		for i in 6:
			var a: float = TAU * float(i) / 6.0
			plate.append(P.call(float(sc[0]) + cos(a) * float(sc[2]), float(sc[1]) + sin(a) * float(sc[2]) * 0.85))
		poly(ci, plate, scute, 1.2)
		ci.draw_arc(P.call(float(sc[0]), float(sc[1])), r * float(sc[2]) * 0.45, 0.0, TAU, 10, shell, thin, true)
	# the rim, and moss along the top
	ci.draw_polyline(PackedVector2Array([P.call(-0.9, 0.1), P.call(-0.45, 0.15), P.call(0.1, 0.17), P.call(0.74, 0.08)]), scute, r * 0.09, true)
	for m in [[-0.62, -0.35, 0.09], [-0.3, -0.48, 0.11], [0.2, -0.49, 0.08], [-0.78, -0.1, 0.06]]:
		ci.draw_circle(P.call(float(m[0]), float(m[1])), r * float(m[2]), moss)

	# the water round her
	for i in 3:
		var fx: float = -0.8 + 0.7 * float(i) + sin(t * 2.0 + float(i)) * 0.05
		ci.draw_line(P.call(fx - 0.22, 0.54), P.call(fx + 0.14, 0.56), foam, thin, true)
	if swim:
		ci.draw_polyline(PackedVector2Array([P.call(1.0, 0.5), P.call(1.24, 0.36), P.call(1.36, 0.46)]), foam, thin * 1.5, true)

	# the near flipper last, over the rim
	_sea_lion_flipper(ci, Vector2(0.52, 0.12), r, f, row, rear, slap, Color(0.42, 0.29, 0.22))
	if slap > 0.0:
		# the smack of it on the water
		var hit: Vector2 = P.call(1.35, 0.62)
		for i in 5:
			var a: float = -PI * (0.15 + 0.175 * float(i))
			var d := Vector2(cos(a), sin(a)) * r
			ci.draw_line(hit + d * 0.15, hit + d * (0.25 + 0.4 * (1.0 - slap)), Color(0.86, 0.96, 1.0, slap), thin * 1.5, true)
	ink = keep


## One of the Nessie's front flippers, hung from `shoulder` (in her radii).
## Resting it is propped down and back as a sea lion stands on it; "rear" lifts
## it up and forward, "slap" has it flat out in front where it landed.
static func _sea_lion_flipper(ci: CanvasItem, shoulder: Vector2, r: float, f: float, row: float, rear: float,
		slap: float, col: Color) -> void:
	# angle of the blade: 0 is straight ahead, PI/2 straight down
	var ang: float = lerpf(1.75 + 0.35 * row, -0.75, rear)
	if slap > 0.0:
		ang = lerpf(ang, 0.5, slap)
	var at := Vector2(shoulder.x * f, shoulder.y) * r
	# the blade, root to tip along x, the trailing edge scalloped between digits
	var pts := [Vector2(0.0, -0.13), Vector2(0.3, -0.2), Vector2(0.55, -0.17), Vector2(0.86, -0.04), Vector2(1.0, 0.1),
		Vector2(0.84, 0.12), Vector2(0.78, 0.2), Vector2(0.64, 0.17), Vector2(0.54, 0.25), Vector2(0.4, 0.18),
		Vector2(0.26, 0.2), Vector2(0.0, 0.11)]
	var blade := PackedVector2Array()
	for p in pts:
		var q: Vector2 = (p as Vector2).rotated(ang)
		blade.append(at + Vector2(q.x * f, q.y) * r)
	poly(ci, blade, col, 1.8)
	for k in [4, 6, 8]:
		var wrist: Vector2 = Vector2(0.3, -0.04).rotated(ang)
		var from: Vector2 = at + Vector2(wrist.x * f, wrist.y) * r
		var nail: Vector2 = from.lerp(blade[k], 0.75)
		ci.draw_line(from, nail, col.darkened(0.35), maxf(1.0, r * 0.045), true)
		ci.draw_circle(nail, maxf(0.8, r * 0.035), Color(0.9, 0.84, 0.72))


## The Dolphin, side view: a bottlenose, slate along the back and cream below,
## the short beak with its long mouth line, a swept-back fin, the flukes beating.
## pose: "swim", "charge" 0..1 (stretched out, wake lines behind), "air" 0..1
## through a jump (nose up, over, nose down; -1 in the water), "ram" 1..0 of a
## blow (the head driven on).
static func dolphin(ci: CanvasItem, r: float, facing: float, t: float, pose: Dictionary = {},
		ink_col: Color = OUTLINE) -> void:
	var keep := ink
	ink = ink_col
	var f := facing if absf(facing) > 0.01 else 1.0
	var back := Color(0.36, 0.46, 0.56)
	var back_dark := Color(0.26, 0.34, 0.44)
	var belly := Color(0.93, 0.9, 0.84)
	var foam := Color(0.86, 0.96, 1.0, 0.75)
	var swim: bool = bool(pose.get("swim", false))
	var charge: float = clampf(float(pose.get("charge", 0.0)), 0.0, 1.0)
	var air: float = float(pose.get("air", -1.0))
	var ram: float = clampf(float(pose.get("ram", 0.0)), 0.0, 1.0)
	var beat: float = sin(t * (8.0 + 5.0 * charge)) if swim or air >= 0.0 else 0.3 * sin(t * 2.0)
	# the whole body turns through a jump
	var pitch: float = -0.8 * cos(PI * air) if air >= 0.0 else 0.04 * sin(t * 4.0)
	var long: float = 1.0 + 0.08 * charge
	var B := func(x: float, y: float) -> Vector2:
		var q := Vector2(x * long + 0.15 * ram, y).rotated(pitch)
		return Vector2(q.x * f, q.y) * r
	var thin: float = maxf(1.0, r * 0.045)
	var tail: float = 0.12 * beat
	# the flukes
	poly(ci, PackedVector2Array([B.call(-0.98, tail), B.call(-1.3, tail - 0.28), B.call(-1.2, tail + 0.02),
		B.call(-1.32, tail + 0.24)]), back_dark, 1.6)
	# the fin on the back
	poly(ci, PackedVector2Array([B.call(0.16, -0.3), B.call(-0.04, -0.58), B.call(-0.3, -0.7), B.call(-0.2, -0.46),
		B.call(-0.3, -0.26)]), back_dark, 1.8)
	# the body: beak, melon, the arch of the back, down to the narrow tail stock
	poly(ci, PackedVector2Array([B.call(1.24, 0.06), B.call(0.98, -0.02), B.call(0.88, -0.2), B.call(0.62, -0.31),
		B.call(0.2, -0.36), B.call(-0.3, -0.29), B.call(-0.72, -0.12 + tail * 0.4), B.call(-1.05, tail - 0.04),
		B.call(-1.05, tail + 0.06), B.call(-0.7, 0.12 + tail * 0.4), B.call(-0.2, 0.31), B.call(0.36, 0.34),
		B.call(0.8, 0.26), B.call(1.0, 0.17), B.call(1.22, 0.14)]), back, 2.0)
	poly(ci, PackedVector2Array([B.call(1.18, 0.12), B.call(0.86, 0.1), B.call(0.4, 0.1), B.call(-0.1, 0.12),
		B.call(-0.6, 0.1 + tail * 0.4), B.call(-0.2, 0.27), B.call(0.36, 0.3), B.call(0.8, 0.22)]), belly, 0.0)
	# the mouth line, curling up at the back; the eye
	ci.draw_polyline(PackedVector2Array([B.call(1.22, 0.1), B.call(0.92, 0.1), B.call(0.76, 0.04)]), back_dark, thin, true)
	ci.draw_circle(B.call(0.68, -0.06), r * 0.07, Color(0.08, 0.08, 0.1))
	ci.draw_circle(B.call(0.7, -0.08), r * 0.026, Color(1, 1, 1))
	# the flipper
	poly(ci, PackedVector2Array([B.call(0.42, 0.18), B.call(0.12, 0.54 + 0.06 * beat), B.call(0.04, 0.5 + 0.06 * beat),
		B.call(0.16, 0.2)]), back_dark, 1.5)
	if air < 0.0:
		# half under: the waterline along it, and the wake of a charge
		for i in 3:
			var x: float = -0.7 + 0.65 * float(i) + 0.05 * sin(t * 3.0 + float(i))
			ci.draw_line(Vector2((x - 0.2) * f, 0.34) * r, Vector2((x + 0.14) * f, 0.36) * r, foam, thin * 1.4, true)
		if charge > 0.0:
			for i in 3:
				var y: float = -0.2 + 0.24 * float(i)
				ci.draw_line(Vector2(-1.4 * f, y) * r, Vector2((-1.7 - 0.2 * sin(t * 18.0 + float(i))) * f, y) * r,
					Color(foam, foam.a * charge), thin * 1.4, true)
	else:
		# drops streaming off it
		for i in 4:
			var k: float = fmod(t * 2.4 + float(i) * 0.25, 1.0)
			var from: Vector2 = B.call(-0.8 + 0.4 * float(i), 0.3)
			ci.draw_circle(from + Vector2(-0.2 * f, 0.6) * r * k, r * 0.055 * (1.0 - k), foam)
	ink = keep


## A splash on the water, k 0..1 through it: a ring opening and drops thrown up.
static func water_splash(ci: CanvasItem, at: Vector2, r: float, k: float) -> void:
	var col := Color(0.86, 0.96, 1.0, 0.9 * (1.0 - k))
	var w: float = maxf(1.0, r * 0.1)
	var ring := PackedVector2Array()
	for i in 17:
		var a: float = TAU * float(i) / 16.0
		ring.append(at + Vector2(cos(a), sin(a) * 0.42) * r * (0.4 + 0.9 * k))
	ci.draw_polyline(ring, col, w, true)
	for i in 5:
		var side: float = float(i) - 2.0
		var rise: float = r * (1.4 - 0.2 * absf(side)) * 4.0 * k * (1.0 - k)
		ci.draw_circle(at + Vector2(side * r * (0.2 + 0.3 * k), -rise), w, col)


## A Grouper, side view: a deep, stout fish that is mostly head, sand and brown
## in blotches, the big downturned mouth with its heavy lip and jutting lower
## jaw, a spiny back fin, a round tail.
## pose: "swim" beats the tail, "bite" 1..0 of a bite (the mouth agape).
static func grouper(ci: CanvasItem, r: float, facing: float, t: float, pose: Dictionary = {},
		ink_col: Color = OUTLINE) -> void:
	var keep := ink
	ink = ink_col
	var f := facing if absf(facing) > 0.01 else 1.0
	var P := func(x: float, y: float) -> Vector2: return Vector2(x * f * r, y * r)
	var sand := Color(0.8, 0.68, 0.48)
	var blotch := Color(0.5, 0.37, 0.26)
	var fin := Color(0.6, 0.45, 0.3)
	var lip := Color(0.88, 0.62, 0.5)
	var swim: bool = bool(pose.get("swim", false))
	var gape: float = 0.1 + 0.3 * clampf(float(pose.get("bite", 0.0)), 0.0, 1.0)
	var beat: float = sin(t * 11.0) * 0.16 if swim else sin(t * 2.5) * 0.05
	var w: float = minf(1.8, maxf(1.0, r * 0.16))
	# tail, round
	poly(ci, PackedVector2Array([P.call(-0.72, 0.0), P.call(-1.12, -0.34 + beat), P.call(-1.28, -0.12 + beat),
		P.call(-1.28, 0.14 + beat), P.call(-1.1, 0.36 + beat)]), fin, w)
	# the spiny back fin
	poly(ci, PackedVector2Array([P.call(0.4, -0.42), P.call(0.22, -0.74), P.call(0.12, -0.52), P.call(-0.06, -0.78),
		P.call(-0.18, -0.54), P.call(-0.38, -0.72), P.call(-0.6, -0.26)]), fin, w)
	# the body: the forehead sloping to the mouth, the deep belly
	poly(ci, PackedVector2Array([P.call(1.0, -0.06), P.call(0.72, -0.38), P.call(0.3, -0.54), P.call(-0.2, -0.5),
		P.call(-0.62, -0.28), P.call(-0.82, -0.06), P.call(-0.8, 0.14), P.call(-0.4, 0.38), P.call(0.1, 0.48),
		P.call(0.6, 0.4), P.call(0.82, 0.22)]), sand, w)
	for b in [[-0.45, -0.18, 0.15], [-0.1, -0.3, 0.14], [0.22, -0.28, 0.1], [-0.2, 0.1, 0.13], [-0.56, 0.1, 0.09]]:
		ci.draw_circle(P.call(float(b[0]), float(b[1])), r * float(b[2]), blotch)
	# the mouth: dark inside, the lip over it, the jaw jutting under
	poly(ci, PackedVector2Array([P.call(0.56, 0.12), P.call(1.0, -0.04), P.call(1.06, 0.06 + gape)]), Color(0.3, 0.12, 0.12), 0.0)
	ci.draw_line(P.call(0.56, 0.12), P.call(1.02, -0.06), lip, maxf(1.2, r * 0.13), true)
	ci.draw_line(P.call(0.56, 0.14), P.call(1.12, 0.06 + gape), lip.darkened(0.15), maxf(1.2, r * 0.13), true)
	# the pectoral fin, and the eye high on the head
	poly(ci, PackedVector2Array([P.call(0.24, 0.14), P.call(-0.14, 0.06 - beat * 0.5), P.call(-0.08, 0.3)]), fin, w * 0.7)
	ci.draw_circle(P.call(0.6, -0.22), r * 0.14, Color(0.98, 0.85, 0.4))
	ci.draw_circle(P.call(0.63, -0.22), r * 0.075, Color(0.08, 0.07, 0.07))
	ink = keep


const SPEAR_LINE := Color(0.96, 0.96, 0.86, 0.9)


## The speargun's spear, point at `tip`, flying along `ang`.
static func gun_spear(ci: CanvasItem, tip: Vector2, ang: float) -> void:
	var d := Vector2.from_angle(ang)
	var n := d.orthogonal()
	ci.draw_line(tip - d * 20.0, tip, OUTLINE, 3.6, true)
	ci.draw_line(tip - d * 20.0, tip, Color(0.82, 0.85, 0.9), 1.8, true)
	ci.draw_colored_polygon(PackedVector2Array([tip + d * 4.0, tip - d * 4.0 + n * 3.0, tip - d * 4.0 - n * 3.0]),
		Color(0.92, 0.94, 0.97))


## The Holy-Moly Roly-Poly, side view: a giant pill bug, a dome of seven
## overlapping slate plates with pale rims, a small head with bent antennae,
## two tail prongs, seven pairs of short legs, and a golden halo over it.
## pose: "walk"; "curl" 0..1 (curled into a plated ball past halfway);
## "spin" (radians the ball has turned, rolling); "trail" (screen direction
## behind it, for the streaks); "strike" 1..0 (a headbutt).
static func roly_poly(ci: CanvasItem, r: float, facing: float, t: float, pose: Dictionary = {},
		ink_col: Color = OUTLINE) -> void:
	var keep := ink
	ink = ink_col
	var f := facing if absf(facing) > 0.01 else 1.0
	var walk: bool = bool(pose.get("walk", false))
	var curl: float = clampf(float(pose.get("curl", 0.0)), 0.0, 1.0)
	var spin: float = float(pose.get("spin", 0.0))
	var strike: float = clampf(float(pose.get("strike", 0.0)), 0.0, 1.0)
	var P := func(x: float, y: float) -> Vector2: return Vector2(x * f * r, y * r)
	var plate := Color(0.5, 0.55, 0.63)
	var plate_dark := Color(0.36, 0.4, 0.48)
	var rim := Color(0.74, 0.78, 0.84)
	var leg := Color(0.27, 0.27, 0.32)
	var gold := Color(1.0, 0.84, 0.3)
	var halo_y := -0.95
	if curl >= 0.5:
		# curled: a plated ball, its bands turning as it rolls
		var br: float = r * 0.68
		var c: Vector2 = P.call(0.0, 0.72 - 0.68)
		circle(ci, c, br, plate)
		# the plates as bands straight across the ball, turning with it
		var n := Vector2(cos(spin), sin(spin))
		var along := Vector2(-n.y, n.x)
		for k in 7:
			var d: float = -0.84 + 0.28 * float(k)
			var half: float = sqrt(maxf(0.0, 1.0 - d * d)) * br * 0.97
			var mid: Vector2 = c + n * d * br
			ci.draw_line(mid - along * half, mid + along * half, plate_dark, maxf(1.2, r * 0.05), true)
			ci.draw_line(mid - along * half * 0.8 + n * r * 0.04, mid + along * half * 0.8 + n * r * 0.04, rim, maxf(1.0, r * 0.03), true)
		# rolling: streaks behind it ("trail": the screen direction behind it;
		# the card art, with none, trails off to the left)
		var back: Vector2 = pose.get("trail", Vector2(-f, 0.0))
		var side := Vector2(-back.y, back.x)
		for k in 3:
			var o: Vector2 = c + side * br * (float(k) - 1.0) * 0.5 + back * br * 1.08
			ci.draw_line(o, o + back * r * (0.4 - 0.1 * absf(float(k) - 1.0)), Color(1, 1, 1, 0.45), maxf(1.0, r * 0.04), true)
		halo_y = -0.82
	else:
		var lunge: float = 0.12 * strike
		var bob: float = sin(t * 14.0) * 0.015 if walk else 0.0
		# seven pairs of short legs, pattering
		for i in 7:
			var x: float = -0.62 + 0.2 * float(i) + lunge
			var ph: float = sin(t * 16.0 + float(i) * 1.3) * (0.05 if walk else 0.0)
			ci.draw_line(P.call(x, 0.42), P.call(x + 0.06 + ph, 0.72), leg, maxf(1.2, r * 0.05), true)
		# tail prongs
		ci.draw_line(P.call(-0.78 + lunge, 0.4), P.call(-0.98 + lunge, 0.55), plate_dark, maxf(1.4, r * 0.07), true)
		ci.draw_line(P.call(-0.74 + lunge, 0.42), P.call(-0.9 + lunge, 0.62), plate_dark, maxf(1.4, r * 0.06), true)
		# the dome: a body outline, then the plates over it back to front
		var dome := PackedVector2Array()
		for i in 21:
			var a: float = PI + PI * float(i) / 20.0
			dome.append(P.call(cos(a) * 0.85 + lunge, 0.45 + sin(a) * 0.62 + bob))
		poly(ci, dome, plate)
		for i in 7:
			var x0: float = -0.8 + 0.23 * float(i) + lunge
			var u: float = clampf((x0 - lunge) / 0.85, -1.0, 1.0)
			var top: float = 0.45 - 0.62 * sqrt(1.0 - u * u) + bob
			ci.draw_line(P.call(x0, top + 0.02), P.call(x0 + 0.02, 0.44), plate_dark, maxf(1.2, r * 0.05), true)
			ci.draw_line(P.call(x0 - 0.08, top + 0.05), P.call(x0 + 0.06, top + 0.01), rim, maxf(1.0, r * 0.045), true)
		# the head, tucked under the front plate, and its bent antennae
		var hc: Vector2 = P.call(0.86 + lunge, 0.36 + bob)
		ellipse(ci, hc, r * 0.15, r * 0.12, plate_dark)
		ci.draw_circle(hc + P.call(0.06, -0.03), maxf(1.0, r * 0.03), Color(0.08, 0.08, 0.1))
		for k in 2:
			var s2: float = 0.08 * float(k)
			ci.draw_polyline(PackedVector2Array([hc + P.call(0.08, -0.06), hc + P.call(0.3 - s2, -0.2 - s2),
				hc + P.call(0.42 - s2, 0.02)]), leg, maxf(1.0, r * 0.035), true)
		halo_y = -0.4 + bob
	# the halo: it is holy, and moly
	var hy: float = halo_y + sin(t * 2.0) * 0.03
	var hcx: Vector2 = P.call(0.1, hy)
	var pts := PackedVector2Array()
	for i in 25:
		var a2: float = TAU * float(i) / 24.0
		pts.append(hcx + Vector2(cos(a2) * r * 0.32, sin(a2) * r * 0.09))
	ci.draw_polyline(pts, Color(1.0, 0.95, 0.6, 0.5), maxf(2.0, r * 0.09), true)
	ci.draw_polyline(pts, gold, maxf(1.4, r * 0.05), true)
	ink = keep


## The Bugssassin, side view: a hunched insect in dark chitin on two
## digitigrade legs, a maroon hooded cloak over his back with a ragged hem,
## amber eyes under the hood, swept-back antennae, thin wings out of the
## cloak, and two long pale blades for forearms.
## pose: "walk"; "strike" 1..0 after a hit (the blades come down);
## "ambush" 1..0 (the strike out of the cloak, a wider sweep); "cloak" 0..1
## (a shimmer along his outline; the fading itself is the unit's modulate).
static func bugssassin(ci: CanvasItem, r: float, facing: float, t: float, pose: Dictionary = {},
		ink_col: Color = OUTLINE) -> void:
	var keep := ink
	ink = ink_col
	var f := facing if absf(facing) > 0.01 else 1.0
	var walk: bool = bool(pose.get("walk", false))
	var strike: float = clampf(float(pose.get("strike", 0.0)), 0.0, 1.0)
	var ambush: float = clampf(float(pose.get("ambush", 0.0)), 0.0, 1.0)
	var cloak: float = clampf(float(pose.get("cloak", 0.0)), 0.0, 1.0)
	var P := func(x: float, y: float) -> Vector2: return Vector2(x * f * r, y * r)
	var chitin := Color(0.16, 0.12, 0.2)
	var chitin_hi := Color(0.3, 0.24, 0.36)
	var maroon := Color(0.47, 0.09, 0.14)
	var maroon_dark := Color(0.3, 0.05, 0.09)
	var blade := Color(0.86, 0.82, 0.9)
	var blade_edge := Color(0.62, 0.55, 0.7)
	var eye := Color(1.0, 0.76, 0.22)
	var wing := Color(0.86, 0.92, 0.98, 0.55)
	var step: float = sin(t * 10.0) if walk else 0.0
	var bob: float = absf(step) * -0.03
	# the blades: up and back while he stalks, down on a strike, wider out of the cloak
	var swing: float = maxf(strike, ambush)
	var reach_out: float = 0.15 * ambush
	# the far leg and blade first, darker
	var leg := func(phase: float, col: Color) -> void:
		var hip: Vector2 = P.call(-0.08, 0.28 + bob)
		var knee: Vector2 = P.call(0.16 + phase * 0.1, 0.55)
		var ankle: Vector2 = P.call(-0.06 + phase * 0.12, 0.8)
		var foot: Vector2 = P.call(0.14 + phase * 0.16, 0.95 - maxf(0.0, phase) * 0.06)
		ci.draw_polyline(PackedVector2Array([hip, knee, ankle, foot]), ink, r * 0.13 + 2.4, true)
		ci.draw_polyline(PackedVector2Array([hip, knee, ankle, foot]), col, r * 0.13, true)
		ci.draw_line(foot, foot + P.call(0.1, 0.02), col, maxf(1.0, r * 0.05), true)
	var arm := func(dx: float, col: Color, edge: Color) -> void:
		var shoulder: Vector2 = P.call(0.18 + dx, -0.18 + bob)
		var elbow: Vector2 = P.call(0.36 + dx + reach_out, lerpf(-0.42, 0.02, swing) + bob)
		# the blade: from the elbow, up over the head walking, down and out on a strike
		var tip_up: Vector2 = Vector2(0.92 + dx, -0.72)
		var tip_down: Vector2 = Vector2(1.05 + dx + reach_out * 2.0, 0.45)
		var tip: Vector2 = P.call(lerpf(tip_up.x, tip_down.x, swing), lerpf(tip_up.y, tip_down.y, swing) + bob)
		ci.draw_line(shoulder, elbow, ink, r * 0.11 + 2.4, true)
		ci.draw_line(shoulder, elbow, chitin, r * 0.11, true)
		var along: Vector2 = tip - elbow
		var n: Vector2 = along.orthogonal().normalized() * r * 0.09
		var belly: Vector2 = elbow.lerp(tip, 0.45) + n * 1.6
		poly(ci, PackedVector2Array([elbow + n * 0.6, belly, tip, elbow.lerp(tip, 0.5) - n * 0.2, elbow - n * 0.6]), col, 1.6)
		ci.draw_line(elbow.lerp(tip, 0.15) + n * 0.7, elbow.lerp(tip, 0.85) + n * 0.5, edge, maxf(1.0, r * 0.035), true)
	leg.call(-step, chitin)
	arm.call(-0.12, blade_edge, chitin_hi)
	# wings, thin and pale, out from under the cloak
	for w in [[-0.68, -0.78], [-0.86, -0.5]]:
		var root: Vector2 = P.call(-0.12, -0.25 + bob)
		var wt: Vector2 = P.call(float(w[0]), float(w[1]) + bob + sin(t * 2.0) * 0.02)
		var wn: Vector2 = (wt - root).orthogonal().normalized() * r * 0.1
		ci.draw_colored_polygon(PackedVector2Array([root, root.lerp(wt, 0.5) + wn, wt, root.lerp(wt, 0.5) - wn * 0.4]), wing)
	# the body under the cloak: abdomen behind, thorax hunched forward
	ellipse(ci, P.call(-0.3, 0.12 + bob), r * 0.26, r * 0.2, chitin)
	ellipse(ci, P.call(0.05, -0.08 + bob), r * 0.26, r * 0.3, chitin)
	# the cloak: hood over the head, falling over the back to a ragged hem
	var sway: float = sin(t * 3.0) * 0.04 + (0.06 if walk else 0.0)
	var cl := PackedVector2Array([
		P.call(0.38, -0.5 + bob), P.call(0.22, -0.72 + bob), P.call(-0.02, -0.66 + bob),
		P.call(-0.3, -0.38 + bob), P.call(-0.58 - sway, 0.0), P.call(-0.74 - sway, 0.42),
		P.call(-0.6 - sway, 0.36), P.call(-0.56 - sway, 0.52), P.call(-0.42 - sway * 0.6, 0.42),
		P.call(-0.36, 0.56), P.call(-0.22, 0.4), P.call(-0.08, 0.3 + bob),
		P.call(0.06, 0.04 + bob), P.call(0.2, -0.24 + bob),
	])
	poly(ci, cl, maroon)
	# its folds
	ci.draw_line(P.call(-0.1, -0.5 + bob), P.call(-0.5 - sway, 0.3), maroon_dark, maxf(1.0, r * 0.05), true)
	ci.draw_line(P.call(0.02, -0.4 + bob), P.call(-0.26, 0.36), maroon_dark, maxf(1.0, r * 0.04), true)
	# the face in the hood's shadow: chitin, mandibles, amber eyes
	var hood := PackedVector2Array([P.call(0.36, -0.5 + bob), P.call(0.42, -0.3 + bob), P.call(0.3, -0.16 + bob), P.call(0.16, -0.24 + bob), P.call(0.18, -0.5 + bob)])
	ci.draw_colored_polygon(hood, maroon_dark)
	poly(ci, PackedVector2Array([P.call(0.26, -0.42 + bob), P.call(0.46, -0.3 + bob), P.call(0.4, -0.18 + bob), P.call(0.24, -0.22 + bob)]), chitin, 1.4)
	ci.draw_line(P.call(0.42, -0.22 + bob), P.call(0.5, -0.12 + bob), chitin_hi, maxf(1.0, r * 0.04), true)
	ci.draw_line(P.call(0.36, -0.2 + bob), P.call(0.42, -0.08 + bob), chitin_hi, maxf(1.0, r * 0.04), true)
	ci.draw_circle(P.call(0.35, -0.33 + bob), maxf(1.4, r * 0.05), eye)
	ci.draw_circle(P.call(0.42, -0.31 + bob), maxf(1.0, r * 0.035), eye)
	# antennae out of the hood, swept back
	var aw: float = sin(t * 2.4) * 0.04
	for a in [[-0.15, -1.05], [-0.3, -0.92]]:
		ci.draw_polyline(PackedVector2Array([P.call(0.24, -0.62 + bob), P.call(0.1, -0.92 + bob + aw),
			P.call(float(a[0]), float(a[1]) + bob - aw)]), chitin_hi, maxf(1.0, r * 0.03), true)
	# the near leg and blade over it all
	leg.call(step, chitin_hi)
	arm.call(0.0, blade, blade_edge)
	# cloaked: a shimmer along his outline
	if cloak > 0.01:
		for i in 6:
			var a2: float = t * 2.5 + float(i) * TAU / 6.0
			var c0: Vector2 = P.call(cos(a2) * 0.55 - 0.1, sin(a2) * 0.75 - 0.05)
			ci.draw_line(c0, c0 + P.call(0.08, -0.12), Color(0.9, 0.95, 1.0, 0.6 * cloak), maxf(1.0, r * 0.03), true)
	ink = keep


## Hallucigenia, side view after the reconstructions: a soft pink tube of a
## body on seven pairs of clawed legs, seven pairs of tall spines along its
## back, a small round head with two eyes and a ring mouth, and three pairs of
## slender tentacles hanging under its neck.
## pose: "walk" (each step lifts 1 - 3 legs a side, the same number on both,
## picked afresh from "seed" and the step: picture only, no combat dice);
## "stand" 0..1 (the front rears up on the back five pairs, the front two
## pairs held up off the ground); "tickle" 1..0 after each hit (the tentacles
## reach forward and wiggle at the building); "prick" 1..0 (spines flare).
const HALLU_STEP := 0.26
const HALLU_LEGS := 7

static func hallucigenia(ci: CanvasItem, r: float, facing: float, t: float, pose: Dictionary = {},
		ink_col: Color = OUTLINE) -> void:
	var keep := ink
	ink = ink_col
	var f := facing if absf(facing) > 0.01 else 1.0
	var walk: bool = bool(pose.get("walk", false))
	var stand: float = clampf(float(pose.get("stand", 0.0)), 0.0, 1.0)
	var tickle: float = clampf(float(pose.get("tickle", 0.0)), 0.0, 1.0)
	var prick: float = clampf(float(pose.get("prick", 0.0)), 0.0, 1.0)
	var seed: int = int(pose.get("seed", 0))
	var body := Color(0.86, 0.6, 0.56)
	var body_dark := Color(0.66, 0.42, 0.4)
	var leg_far := Color(0.6, 0.38, 0.36)
	var spine := Color(0.95, 0.9, 0.78)
	var spine_far := Color(0.74, 0.68, 0.58)
	var claw := Color(0.2, 0.14, 0.14)
	var ground := 0.62
	# rearing up: everything ahead of the pivot swings up about it, eased in
	# over a short stretch so the body bends instead of kinking
	var pivot := Vector2(0.12, 0.1)
	var tilt: float = -0.75 * stand
	var L := func(x: float, y: float, ax: float) -> Vector2:
		var k: float = clampf((ax - pivot.x) / 0.24, 0.0, 1.0)
		return (Vector2(x, y) - pivot).rotated(tilt * k) + pivot
	var S := func(v: Vector2) -> Vector2: return Vector2(v.x * f * r, v.y * r)
	var w_leg: float = maxf(1.2, r * 0.048)
	# the gait: which legs swing this step (the same count on each side)
	var step_k: int = int(floor(t / HALLU_STEP))
	var u: float = fposmod(t, HALLU_STEP) / HALLU_STEP
	var stepping := [{}, {}]
	if walk:
		var rng := RandomNumberGenerator.new()
		rng.seed = hash([seed, step_k])
		var n: int = rng.randi_range(1, 3)
		for side in 2:
			var pool: Array = range(HALLU_LEGS)
			for j in n:
				var pick: int = rng.randi_range(j, pool.size() - 1)
				var tmp = pool[j]
				pool[j] = pool[pick]
				pool[pick] = tmp
				stepping[side][pool[j]] = true
	var leg_x := func(i: int) -> float: return 0.45 - 0.2 * float(i)
	var draw_leg := func(i: int, side: int) -> void:
		var x: float = leg_x.call(i)
		var dx: float = 0.05 if side == 0 else 0.0
		var foot_y: float = ground - (0.05 if side == 0 else 0.0)
		var col: Color = leg_far if side == 0 else body_dark
		var hip: Vector2 = L.call(x + dx, 0.17, x)
		var foot: Vector2
		var lifted: bool = i < 2 and stand > 0.05
		if lifted:
			# held up off the ground ahead of the raised body, paddling a little
			var pad: float = sin(t * 9.0 + float(i) * 1.7 + float(side)) * 0.04
			foot = hip + Vector2(0.14 + pad, 0.2).lerp(Vector2(0.06, ground - 0.17), 1.0 - stand)
		else:
			var off := 0.0
			var lift := 0.0
			if stepping[side].has(i):
				off = lerpf(-0.09, 0.09, u)
				lift = sin(u * PI) * 0.15
			foot = Vector2(x + dx + 0.04 + off, foot_y - lift)
		var knee: Vector2 = hip.lerp(foot, 0.5) + Vector2(0.05, -0.03)
		ci.draw_polyline(PackedVector2Array([S.call(hip), S.call(knee), S.call(foot)]), col, w_leg, true)
		# the claws
		ci.draw_line(S.call(foot), S.call(foot + Vector2(0.06, 0.01)), claw, maxf(1.0, r * 0.035), true)
		ci.draw_line(S.call(foot), S.call(foot + Vector2(0.04, -0.035)), claw, maxf(1.0, r * 0.035), true)
	var draw_spine := func(i: int, side: int) -> void:
		var x: float = leg_x.call(i) + (0.07 if side == 0 else 0.0)
		var ln: float = (0.56 - 0.05 * absf(float(i) - 2.5)) * (1.0 + 0.22 * prick)
		var lean: float = 0.42 - 0.12 * prick
		# a slender cone, a touch curved, leaning back off the top of the body:
		# a centreline from base to tip, the width tapering to nothing
		var base: Vector2 = L.call(x, -0.03, x)
		var mid: Vector2 = L.call(x - lean * ln * 0.42, -0.03 - ln * 0.52, x)
		var tip: Vector2 = L.call(x - lean * ln, -0.03 - ln, x)
		var left := PackedVector2Array()
		var right := PackedVector2Array()
		for k in 6:
			var q: float = float(k) / 5.0
			var c: Vector2 = base.lerp(mid, q).lerp(mid.lerp(tip, q), q)
			var dir: Vector2 = (mid - base).lerp(tip - mid, q).normalized()
			var n: Vector2 = dir.orthogonal() * (0.05 if side == 1 else 0.04) * (1.0 - q)
			left.append(S.call(c + n))
			right.append(S.call(c - n))
		right.reverse()
		poly(ci, left + right, spine_far if side == 0 else spine, 1.1 if side == 1 else 0.0)
		if prick > 0.0 and side == 1:
			ci.draw_circle(S.call(tip), r * 0.045 * prick, Color(1, 1, 1, prick))
	var draw_tentacle := func(j: int, side: int) -> void:
		var x: float = 0.52 + 0.08 * float(j) + (0.03 if side == 0 else 0.0)
		var base: Vector2 = L.call(x, 0.13, x)
		var sway: float = sin(t * 3.2 + float(j) * 1.3 + float(side) * 0.7) * 0.03
		var hang: Vector2 = base + Vector2(0.13 + sway, minf(0.2, ground - 0.1 - base.y))
		var wig: float = sin(t * 28.0 + float(j) * 2.0 + float(side) * 1.1) * (0.03 + 0.07 * tickle)
		var reach: Vector2 = base + Vector2(0.32 + 0.05 * float(j) + 0.06 * tickle, 0.1 + 0.05 * float(j) + wig)
		var tip: Vector2 = hang.lerp(reach, stand)
		var mid: Vector2 = base.lerp(tip, 0.5) + Vector2(-0.02, 0.06 + wig * 0.5)
		var col: Color = Color(0.78, 0.5, 0.5) if side == 0 else Color(0.96, 0.72, 0.68)
		ci.draw_polyline(PackedVector2Array([S.call(base), S.call(mid), S.call(tip)]), col, maxf(1.0, r * 0.026), true)
		ci.draw_circle(S.call(tip), maxf(1.2, r * 0.03), col)
	# the far side first, darker, behind the body
	for i in HALLU_LEGS:
		draw_leg.call(i, 0)
	for i in HALLU_LEGS:
		draw_spine.call(i, 0)
	for j in 3:
		draw_tentacle.call(j, 0)
	# the body: a soft tube, thin at the drooping tail and the neck
	var tube := PackedVector2Array()
	var widths: Array = []
	for k in 15:
		var x: float = lerpf(-0.98, 0.72, float(k) / 14.0)
		var y: float = 0.08
		if x < -0.7:
			y += 0.3 * pow((-0.7 - x) / 0.28, 2.0)
		tube.append(S.call(L.call(x, y, x)))
		var m: float = clampf((x + 0.98) / 0.45, 0.0, 1.0) * clampf((0.85 - x) / 0.3, 0.0, 1.0)
		widths.append(r * lerpf(0.06, 0.12, m))
	if not bare:
		for k in 14:
			var wk: float = (float(widths[k]) + float(widths[k + 1])) * 0.5
			ci.draw_line(tube[k], tube[k + 1], ink, wk * 2.0 + 2.4, true)
	for k in 14:
		var wk: float = (float(widths[k]) + float(widths[k + 1])) * 0.5
		ci.draw_line(tube[k], tube[k + 1], body, wk * 2.0, true)
		ci.draw_circle(tube[k + 1], float(widths[k + 1]), body)
	# a faint line of segments along its flank
	for i in HALLU_LEGS:
		var x: float = leg_x.call(i) + 0.08
		ci.draw_line(S.call(L.call(x, 0.0, x)), S.call(L.call(x, 0.16, x)), body_dark, maxf(1.0, r * 0.025), true)
	# the head: small and round, two eyes, a ring mouth at the front
	var hc: Vector2 = L.call(0.82, 0.06, 0.82)
	ellipse(ci, S.call(hc), r * 0.14, r * 0.11, body)
	var fwd: Vector2 = (L.call(1.0, 0.06, 0.82) - hc).normalized()
	ci.draw_circle(S.call(hc + fwd * 0.04 + Vector2(0.0, -0.04)), maxf(1.0, r * 0.03), claw)
	ci.draw_circle(S.call(hc + fwd * -0.01 + Vector2(0.0, -0.05)), maxf(1.0, r * 0.025), claw)
	ci.draw_arc(S.call(hc + fwd * 0.12 + Vector2(0.0, 0.02)), maxf(1.2, r * 0.035), 0.0, TAU, 12, claw, maxf(1.0, r * 0.02), true)
	# the near side over the body
	for i in HALLU_LEGS:
		draw_spine.call(i, 1)
	for j in 3:
		draw_tentacle.call(j, 1)
	for i in HALLU_LEGS:
		draw_leg.call(i, 1)
	ink = keep


## Where the Scuba Spearman's line leaves his gun.
static func scuba_muzzle(r: float, facing: float, swimming: bool) -> Vector2:
	var f := facing if absf(facing) > 0.01 else 1.0
	var v := Vector2(1.22, 0.1) if swimming else Vector2(1.1, -0.08)
	return Vector2(v.x * f, v.y) * r


## The Scuba Spearman: black wetsuit with an orange stripe, a yellow tank on
## his back, hose to the mouthpiece, an orange mask, long cyan fins, and the
## speargun held out in front.
## pose: "swim" (flat out, finning, bubbles; else upright, flapping along),
## "move", "empty" (the spear is out).
static func scuba(ci: CanvasItem, r: float, facing: float, t: float, pose: Dictionary = {},
		ink_col: Color = OUTLINE) -> void:
	var keep := ink
	ink = ink_col
	var f := facing if absf(facing) > 0.01 else 1.0
	var P := func(x: float, y: float) -> Vector2: return Vector2(x * f * r, y * r)
	var suit := Color(0.14, 0.16, 0.2)
	var stripe := Color(0.98, 0.55, 0.16)
	var tank := Color(0.96, 0.8, 0.22)
	var fin := Color(0.2, 0.72, 0.8)
	var skin := Color(0.86, 0.64, 0.48)
	var steel := Color(0.72, 0.76, 0.82)
	var swim: bool = bool(pose.get("swim", false))
	var moving: bool = bool(pose.get("move", false))
	var empty: bool = bool(pose.get("empty", false))
	var kick: float = sin(t * (8.0 if swim else 7.0)) if moving or swim else 0.0
	var w: float = minf(2.0, maxf(1.0, r * 0.11))

	# the body's line: hips -> shoulders; `up` is the side the tank is on
	var hip := Vector2(-0.42, 0.14) if swim else Vector2(-0.08, 0.3)
	var neck := Vector2(0.34, -0.02) if swim else Vector2(0.06, -0.38)
	var up := Vector2(0.0, -1.0) if swim else Vector2(-1.0, 0.0)
	var H := func(v: Vector2) -> Vector2: return P.call(v.x, v.y)

	# legs and fins, far then near
	for s in [-1.0, 1.0]:
		var foot: Vector2
		var tip: Vector2
		if swim:
			foot = Vector2(-0.95, 0.16 + 0.16 * kick * s)
			tip = Vector2(-1.42, 0.18 - 0.1 * kick * s)
		else:
			foot = Vector2(-0.08 + 0.22 * s * (kick if moving else 0.5), 0.88)
			tip = foot + Vector2(0.5, 0.04 - 0.12 * maxf(0.0, kick * s))
		ci.draw_line(H.call(hip), H.call(foot), ink, r * 0.2 + 2.0, true)
		ci.draw_line(H.call(hip), H.call(foot), suit, r * 0.2, true)
		var spread: Vector2 = (tip - foot).orthogonal().normalized() * 0.12
		poly(ci, PackedVector2Array([H.call(foot), H.call(tip + spread), H.call(tip - spread)]),
			fin if s > 0.0 else fin.darkened(0.25), w)

	# the tank
	var back: Vector2 = up * 0.3
	var t0: Vector2 = hip.lerp(neck, 0.15) + back
	var t1: Vector2 = hip.lerp(neck, 0.95) + back
	ci.draw_line(H.call(t0), H.call(t1), ink, r * 0.26 + 2.4, true)
	ci.draw_line(H.call(t0), H.call(t1), tank, r * 0.26, true)
	ci.draw_circle(H.call(t1), r * 0.09, steel)

	# torso and stripe
	ci.draw_line(H.call(hip), H.call(neck), ink, r * 0.44 + 2.4, true)
	ci.draw_line(H.call(hip), H.call(neck), suit, r * 0.44, true)
	circle(ci, H.call(hip), r * 0.2, suit, 0.0)
	ci.draw_line(H.call(hip - up * 0.08), H.call(neck - up * 0.08), stripe, r * 0.1, true)

	# head, hood, mask, hose
	var head: Vector2 = neck + (Vector2(0.26, -0.12) if swim else Vector2(0.08, -0.28))
	circle(ci, H.call(head), r * 0.28, suit, w)
	ci.draw_circle(H.call(head + Vector2(0.1, 0.06)), r * 0.15, skin)
	poly(ci, PackedVector2Array([H.call(head + Vector2(0.0, -0.16)), H.call(head + Vector2(0.3, -0.14)),
		H.call(head + Vector2(0.3, 0.02)), H.call(head + Vector2(0.02, 0.02))]), stripe, w * 0.8)
	ci.draw_line(H.call(head + Vector2(0.08, -0.07)), H.call(head + Vector2(0.25, -0.07)), Color(0.75, 0.95, 1.0), maxf(1.2, r * 0.1), true)
	ci.draw_polyline(PackedVector2Array([H.call(t1), H.call(head + up * 0.3), H.call(head + Vector2(0.0, 0.14)),
		H.call(head + Vector2(0.22, 0.12))]), steel.darkened(0.2), maxf(1.0, r * 0.06), true)

	# the speargun, in both hands
	var muzzle: Vector2 = scuba_muzzle(r, f, swim)
	var grip: Vector2 = muzzle + P.call(-0.85, 0.12)
	ci.draw_line(H.call(neck), grip, ink, r * 0.16 + 2.0, true)
	ci.draw_line(H.call(neck), grip, suit.lightened(0.12), r * 0.16, true)
	ci.draw_line(grip, muzzle, ink, r * 0.12 + 2.0, true)
	ci.draw_line(grip, muzzle, steel, r * 0.12, true)
	ci.draw_line(grip, grip + P.call(0.04, 0.2), suit, r * 0.12, true)
	ci.draw_circle(grip, r * 0.08, skin)
	if not empty:
		# loaded: the point out past the muzzle
		var pt: Vector2 = muzzle + P.call(0.3, -0.04)
		ci.draw_line(muzzle, pt, steel, maxf(1.0, r * 0.06), true)
		poly(ci, PackedVector2Array([pt + P.call(0.12, -0.01), pt + P.call(-0.06, -0.09), pt + P.call(-0.04, 0.1)]), steel.lightened(0.3), w * 0.6)
	if swim:
		for i in 3:
			var k: float = fmod(t * 0.8 + float(i) / 3.0, 1.0)
			ci.draw_arc(H.call(head + Vector2(0.15 - 0.4 * k, -0.2 - 0.7 * k)), r * (0.05 + 0.06 * k), 0.0, TAU, 10,
				Color(0.86, 0.96, 1.0, 1.0 - k), maxf(1.0, r * 0.04), true)
	ink = keep


## The Elf Archer, side view: a slim figure in a green hood and tunic, a long
## pointed ear out of the hood, a quiver on her back and a longbow held out in
## front. draw 0..1 is how far the string is pulled back (an arrow nocked
## from 0.15 on); the unit sets it from the shot clock.
static func elf_archer(ci: CanvasItem, r: float, facing: float, t: float, draw: float = 0.0,
		ink_col: Color = OUTLINE) -> void:
	var keep := ink
	ink = ink_col
	var f := facing if absf(facing) > 0.01 else 1.0
	var P := func(x: float, y: float) -> Vector2: return Vector2(x * f * r, y * r)
	var tunic := Color(0.36, 0.62, 0.32)
	var cloak := Color(0.22, 0.42, 0.24)
	var skin := Color(0.96, 0.84, 0.7)
	var hair := Color(0.96, 0.86, 0.5)
	var wood := Color(0.55, 0.36, 0.18)
	var bob: float = sin(t * 3.0) * r * 0.03
	# the cloak falling behind, then the quiver over it
	poly(ci, PackedVector2Array([P.call(-0.15, -0.75), P.call(-0.75, 0.75), P.call(0.05, 0.75)]), cloak)
	# (its rect's left edge is the back edge facing right, the front edge facing left)
	rect_outlined(ci, Rect2(P.call(-0.62 if f > 0 else -0.38, -0.85), Vector2(r * 0.24, r * 0.8)), wood, 1.6)
	for k in 3:
		var fx: float = -0.56 + 0.07 * float(k)
		ci.draw_line(P.call(fx, -0.85), P.call(fx - 0.05, -1.12), Color(0.92, 0.3, 0.25), r * 0.07, true)
	# legs and boots
	ci.draw_line(P.call(-0.12, 0.45), P.call(-0.2, 1.0), Color(0.36, 0.26, 0.18), r * 0.2, true)
	ci.draw_line(P.call(0.18, 0.45), P.call(0.24, 1.0), Color(0.36, 0.26, 0.18), r * 0.2, true)
	# tunic with a belt
	poly(ci, PackedVector2Array([P.call(-0.38, -0.55), P.call(0.36, -0.55), P.call(0.5, 0.55), P.call(-0.5, 0.55)]), tunic)
	ci.draw_line(P.call(-0.44, 0.12), P.call(0.44, 0.12), Color(0.45, 0.3, 0.16), r * 0.12, true)
	# head: face, hair, the long ear, then the hood over it
	var hc: Vector2 = P.call(0.06, -0.92) + Vector2(0.0, bob)
	poly(ci, PackedVector2Array([hc + P.call(-0.12, -0.08), hc + P.call(-0.62, -0.32), hc + P.call(-0.2, 0.1)]), skin, 1.6)
	ellipse(ci, hc, r * 0.34, r * 0.36, skin)
	ci.draw_line(hc + P.call(-0.3, -0.05), hc + P.call(-0.22, 0.32), hair, r * 0.14, true)
	ci.draw_arc(hc, r * 0.38, PI + 0.15 if f > 0 else -0.15, TAU - 0.5 if f > 0 else -PI + 0.5, 14, cloak, r * 0.18, true)
	ci.draw_circle(hc + P.call(0.16, -0.04), r * 0.06, Color(0.15, 0.3, 0.2))
	# the bow, held out in front; the string pulled back to the hand by `draw`
	var bx: float = 0.72
	var top: Vector2 = P.call(bx - 0.18, -1.15)
	var mid: Vector2 = P.call(bx + 0.1, -0.35)
	var bot: Vector2 = P.call(bx - 0.18, 0.45)
	var bow := PackedVector2Array()
	for i in 13:
		var s: float = float(i) / 12.0
		var a: Vector2 = top.lerp(mid, s)
		var b: Vector2 = mid.lerp(bot, s)
		bow.append(a.lerp(b, s))
	ci.draw_polyline(bow, ink, r * 0.14 + 2.0, true)
	ci.draw_polyline(bow, wood, r * 0.14, true)
	var hand: Vector2 = P.call(lerpf(bx - 0.18, 0.0, clampf(draw, 0.0, 1.0)), -0.35)
	ci.draw_polyline(PackedVector2Array([top, hand, bot]), Color(0.95, 0.93, 0.85), maxf(1.0, r * 0.04), true)
	# the arms: one on the grip, one on the string
	ci.draw_line(P.call(0.12, -0.45), mid + P.call(-0.06, 0.0), skin, r * 0.13, true)
	ci.draw_line(P.call(-0.05, -0.42), hand, skin, r * 0.13, true)
	if draw > 0.15:
		ci.draw_line(hand, mid + P.call(0.25, 0.0), Color(0.82, 0.74, 0.55), maxf(1.0, r * 0.06), true)
		ci.draw_colored_polygon(PackedVector2Array([mid + P.call(0.36, 0.0), mid + P.call(0.24, -0.07),
			mid + P.call(0.24, 0.07)]), Color(0.75, 0.77, 0.82))
	ink = keep


## Archibald, the bard archer, side view: a blond elf in a brown hat with a
## long yellow feather, an olive cape trimmed with white fur, a red-and-green
## plaid kilt and tall brown boots. His bow is a yazh: a peacock-headed wooden
## neck rising from a round drum, strings fanned between them, held out in
## front. draw 0..1 pulls the middle string back to his hand with an arrow on
## it (nocked from 0.15 on); the unit sets it from the shot clock.
static func archibald(ci: CanvasItem, r: float, facing: float, t: float, draw: float = 0.0,
		ink_col: Color = OUTLINE) -> void:
	var keep := ink
	ink = ink_col
	var f := facing if absf(facing) > 0.01 else 1.0
	var P := func(x: float, y: float) -> Vector2: return Vector2(x * f * r, y * r)
	var cape := Color(0.5, 0.48, 0.24)
	var fur := Color(0.95, 0.93, 0.87)
	var shirt := Color(0.86, 0.78, 0.62)
	var plaid := Color(0.62, 0.18, 0.16)
	var skin := Color(0.96, 0.84, 0.72)
	var hair := Color(0.97, 0.88, 0.56)
	var leather := Color(0.52, 0.32, 0.18)
	var wood := Color(0.6, 0.3, 0.14)
	var bob: float = sin(t * 3.0) * r * 0.03
	# the cape hanging behind, fur along its hem
	var hem_l: Vector2 = P.call(-0.7, 0.5)
	var hem_r: Vector2 = P.call(-0.05, 0.5)
	poly(ci, PackedVector2Array([P.call(-0.2, -0.62), hem_l, hem_r]), cape)
	ci.draw_line(hem_l, hem_r, fur, r * 0.1, true)
	# legs in tall boots with turned-down cuffs
	for lx in [-0.14, 0.18]:
		ci.draw_line(P.call(lx, 0.42), P.call(lx * 1.2, 0.98), leather, r * 0.22, true)
		ci.draw_line(P.call(lx - 0.13, 0.64), P.call(lx + 0.13, 0.64), leather.lightened(0.18), r * 0.12, true)
	# shirt, then the plaid kilt over the hips with its checks, then the belt
	poly(ci, PackedVector2Array([P.call(-0.34, -0.56), P.call(0.34, -0.56), P.call(0.4, 0.12), P.call(-0.4, 0.12)]), shirt)
	poly(ci, PackedVector2Array([P.call(-0.44, 0.08), P.call(0.44, 0.08), P.call(0.52, 0.5), P.call(-0.52, 0.5)]), plaid)
	for k in 3:
		var gx: float = -0.3 + 0.3 * float(k)
		ci.draw_line(P.call(gx, 0.1), P.call(gx * 1.15, 0.48), Color(0.2, 0.36, 0.2), maxf(1.0, r * 0.05), true)
	ci.draw_line(P.call(-0.48, 0.3), P.call(0.48, 0.3), Color(0.2, 0.36, 0.2), maxf(1.0, r * 0.05), true)
	ci.draw_line(P.call(-0.44, 0.08), P.call(0.44, 0.08), leather, r * 0.12, true)
	ci.draw_circle(P.call(0.06, 0.08), r * 0.07, Color(0.45, 0.78, 0.72))
	# the cape's shoulder capelet with its fur collar
	poly(ci, PackedVector2Array([P.call(-0.42, -0.6), P.call(0.36, -0.6), P.call(0.3, -0.2), P.call(-0.5, -0.24)]), cape)
	ci.draw_line(P.call(-0.36, -0.62), P.call(0.3, -0.62), fur, r * 0.14, true)
	# head: face, the long ear, blond hair under the hat
	var hc: Vector2 = P.call(0.06, -0.92) + Vector2(0.0, bob)
	poly(ci, PackedVector2Array([hc + P.call(-0.14, -0.06), hc + P.call(-0.58, -0.28), hc + P.call(-0.2, 0.1)]), skin, 1.6)
	ellipse(ci, hc, r * 0.33, r * 0.35, skin)
	ci.draw_line(hc + P.call(-0.28, -0.08), hc + P.call(-0.24, 0.3), hair, r * 0.15, true)
	ci.draw_line(hc + P.call(0.1, -0.24), hc + P.call(0.28, -0.08), hair, r * 0.1, true)
	ci.draw_circle(hc + P.call(0.16, -0.02), r * 0.055, Color(0.2, 0.42, 0.48))
	# the hat: a wide brim, a peaked crown, a band, and the long feather back
	var brim: Vector2 = hc + P.call(0.0, -0.22)
	ci.draw_line(brim + P.call(-0.5, 0.04), brim + P.call(0.52, -0.04), Color(0.5, 0.26, 0.16), r * 0.12, true)
	poly(ci, PackedVector2Array([brim + P.call(-0.3, 0.0), brim + P.call(-0.08, -0.42), brim + P.call(0.34, -0.02)]),
		Color(0.6, 0.32, 0.2), 1.6)
	ci.draw_line(brim + P.call(-0.26, -0.06), brim + P.call(0.3, -0.07), plaid, r * 0.07, true)
	var quill := PackedVector2Array()
	for i in 7:
		var s: float = float(i) / 6.0
		quill.append(brim + P.call(-0.1 - 0.75 * s, -0.12 - 0.3 * s + 0.25 * s * s))
	ci.draw_polyline(quill, Color(0.92, 0.74, 0.25), r * 0.13, true)
	ci.draw_polyline(quill, Color(0.75, 0.55, 0.15), maxf(1.0, r * 0.03), true)
	# the yazh held out in front: a round drum below, a neck curving up behind
	# the strings to a peacock head looking forward
	var drum_c: Vector2 = P.call(0.78, 0.22)
	var drum_r: float = r * 0.3
	var bowl := PackedVector2Array()
	for i in 11:
		var a: float = PI * float(i) / 10.0
		bowl.append(drum_c + Vector2(cos(a) * drum_r, sin(a) * drum_r * 0.9))
	poly(ci, bowl, wood, 1.6)
	ci.draw_line(drum_c - Vector2(drum_r, 0), drum_c + Vector2(drum_r, 0), Color(0.82, 0.72, 0.56), r * 0.08, true)
	ci.draw_line(drum_c + Vector2(-drum_r, r * 0.05), drum_c + Vector2(drum_r, r * 0.05), Color(0.8, 0.66, 0.32),
		maxf(1.0, r * 0.03), true)
	var base: Vector2 = P.call(0.56, 0.18)
	var crook: Vector2 = P.call(0.4, -0.55)
	var top: Vector2 = P.call(0.62, -1.08)
	var neck := PackedVector2Array()
	for i in 13:
		var s: float = float(i) / 12.0
		neck.append(base.lerp(crook, s).lerp(crook.lerp(top, s), s))
	ci.draw_polyline(neck, ink, r * 0.15 + 2.0, true)
	ci.draw_polyline(neck, wood, r * 0.15, true)
	# the peacock: head, beak forward, a three-feather crest
	ci.draw_circle(top, r * 0.1, wood)
	ci.draw_arc(top, r * 0.1, 0.0, TAU, 14, ink, 1.4, true)
	poly(ci, PackedVector2Array([top + P.call(0.07, -0.03), top + P.call(0.24, 0.02), top + P.call(0.07, 0.05)]),
		Color(0.85, 0.66, 0.3), 1.0)
	ci.draw_circle(top + P.call(0.03, -0.02), maxf(1.0, r * 0.025), Color(0.1, 0.08, 0.06))
	for k in 3:
		var cr: Vector2 = top + P.call(-0.04 + 0.05 * float(k), -0.1)
		var tip: Vector2 = cr + P.call(-0.05 + 0.05 * float(k), -0.14)
		ci.draw_line(cr, tip, wood.darkened(0.2), maxf(1.0, r * 0.03), true)
		ci.draw_circle(tip, maxf(1.0, r * 0.035), Color(0.2, 0.55, 0.55))
	# the strings: fanned from the neck to the drum face; the second is the
	# bowstring, pulled back to the hand by `draw`
	var d: float = clampf(draw, 0.0, 1.0)
	var hand: Vector2 = P.call(lerpf(0.62, 0.1, d), -0.3)
	for k in 4:
		var s: float = 0.28 + 0.16 * float(k)
		var from: Vector2 = neck[int(round(s * 12.0))]
		var to: Vector2 = drum_c + Vector2((-0.6 + 0.4 * float(k)) * drum_r * f, 0.0)
		if k == 1:
			ci.draw_polyline(PackedVector2Array([from, hand, to]), Color(0.95, 0.93, 0.85), maxf(1.0, r * 0.035), true)
		else:
			ci.draw_line(from, to, Color(0.95, 0.93, 0.85, 0.85), maxf(1.0, r * 0.025), true)
	# the arms: one round the neck, one on the string
	ci.draw_line(P.call(0.18, -0.45), crook + P.call(0.04, 0.05), shirt.darkened(0.1), r * 0.13, true)
	ci.draw_line(P.call(-0.05, -0.42), hand, shirt.darkened(0.1), r * 0.13, true)
	ci.draw_circle(hand, r * 0.07, skin)
	if d > 0.15:
		ci.draw_line(hand, hand + P.call(0.75, 0.0), Color(0.82, 0.74, 0.55), maxf(1.0, r * 0.06), true)
		ci.draw_colored_polygon(PackedVector2Array([hand + P.call(0.86, 0.0), hand + P.call(0.74, -0.07),
			hand + P.call(0.74, 0.07)]), Color(0.75, 0.77, 0.82))
	ink = keep


## The Militia: a farmhand in a brown tunic and a straw-coloured cap, a spear
## held upright and a pot-lid shield. jab 0..1 thrusts the spear forward.
static func militia(ci: CanvasItem, r: float, facing: float, t: float, jab: float = 0.0,
		ink_col: Color = OUTLINE) -> void:
	var keep := ink
	ink = ink_col
	var f := facing if absf(facing) > 0.01 else 1.0
	var P := func(x: float, y: float) -> Vector2: return Vector2(x * f * r, y * r)
	var tunic := Color(0.62, 0.45, 0.28)
	var skin := Color(0.93, 0.76, 0.6)
	var cap := Color(0.86, 0.76, 0.42)
	var wood := Color(0.55, 0.38, 0.2)
	# legs
	ci.draw_line(P.call(-0.15, 0.45), P.call(-0.2, 1.0), Color(0.35, 0.3, 0.26), r * 0.2, true)
	ci.draw_line(P.call(0.18, 0.45), P.call(0.22, 1.0), Color(0.35, 0.3, 0.26), r * 0.2, true)
	# the spear behind the body, upright, pushed out on a jab
	var j: float = clampf(jab, 0.0, 1.0)
	var butt: Vector2 = P.call(0.45 + 0.5 * j, 0.75 - 0.6 * j)
	var tip: Vector2 = P.call(0.55 + 1.3 * j, -1.6 + 1.1 * j)
	ci.draw_line(butt, tip, wood, r * 0.12, true)
	var dir: Vector2 = (tip - butt).normalized()
	poly(ci, PackedVector2Array([tip + dir * r * 0.32, tip + dir.orthogonal() * r * 0.11,
		tip - dir.orthogonal() * r * 0.11]), Color(0.75, 0.77, 0.82), 1.4)
	# body
	poly(ci, PackedVector2Array([P.call(-0.4, -0.5), P.call(0.38, -0.5), P.call(0.5, 0.55), P.call(-0.5, 0.55)]), tunic)
	ci.draw_line(P.call(-0.46, 0.1), P.call(0.46, 0.1), Color(0.36, 0.25, 0.14), r * 0.1, true)
	# head and cap
	var hc: Vector2 = P.call(0.05, -0.9)
	ellipse(ci, hc, r * 0.33, r * 0.34, skin)
	poly(ci, PackedVector2Array([hc + P.call(-0.38, -0.05), hc + P.call(0.0, -0.48), hc + P.call(0.4, -0.05)]), cap, 1.6)
	ci.draw_circle(hc + P.call(0.16, 0.0), r * 0.05, Color(0.15, 0.12, 0.1))
	# the hand on the spear
	ci.draw_line(P.call(0.2, -0.3), butt.lerp(tip, 0.45), skin, r * 0.13, true)
	# the pot-lid shield on the near arm
	circle(ci, P.call(-0.12, -0.05), r * 0.36, Color(0.6, 0.62, 0.66))
	ci.draw_circle(P.call(-0.12, -0.05), r * 0.09, Color(0.42, 0.44, 0.48))
	ink = keep


## The Ballista and its lizardfolk operator, one unit, side view facing +x
## (front = the bow). o: move (he has lifted the back of the stock and wheels it
## forward like a barrow), draw 0..1 (string wound back along the stock, a bolt
## laid in from 0.2), shift (move the whole picture this many r along +x, so
## the card art centres it; the unit leaves it at 0, centred on the cart).
static func ballista(ci: CanvasItem, r: float, facing: float, t: float, o: Dictionary = {},
		ink_col: Color = OUTLINE) -> void:
	var keep := ink
	ink = ink_col
	var f := facing if absf(facing) > 0.01 else 1.0
	var moving: bool = bool(o.get("move", false))
	var draw: float = clampf(float(o.get("draw", 0.0)), 0.0, 1.0)
	var sx: float = float(o.get("shift", 0.0))
	var wood := Color(0.72, 0.47, 0.25)
	var wood_dk := Color(0.52, 0.32, 0.16)
	var rope := Color(0.95, 0.93, 0.85)
	# the engine pivots on its wheel axle: moving, the back comes up off the ground
	var axle := Vector2(0.28, 0.42)
	var bob: float = sin(t * 9.0) * 0.03 if moving else 0.0
	var lift: float = 0.22 + bob if moving else 0.0
	var Q := func(x: float, y: float) -> Vector2:
		var v: Vector2 = axle + (Vector2(x, y) - axle).rotated(lift)
		return Vector2((v.x + sx) * f * r, v.y * r)
	var P := func(x: float, y: float) -> Vector2: return Vector2((x + sx) * f * r, y * r)
	# offsets from a point already placed by P: no shift, or the part detaches from it
	var D := func(x: float, y: float) -> Vector2: return Vector2(x * f * r, y * r)
	# the far wheel, dimmer, then the frame
	var wheel_c: Vector2 = Q.call(axle.x + 0.08, axle.y)
	ci.draw_circle(wheel_c, r * 0.36, wood_dk.darkened(0.3))
	poly(ci, PackedVector2Array([Q.call(-0.15, 0.05), Q.call(0.62, 0.05), Q.call(0.62, 0.32), Q.call(-0.15, 0.32)]), wood_dk, 1.6)
	# the stock: front tip to the back end; resting, a leg props the back
	var front: Vector2 = Q.call(1.05, -0.18)
	var back: Vector2 = Q.call(-1.05, 0.55)
	if not moving:
		ci.draw_line(Q.call(-0.95, 0.52), P.call(-0.95, 0.85), wood_dk, r * 0.1, true)
	ci.draw_line(front, back, ink, r * 0.2 + 2.4, true)
	ci.draw_line(front, back, wood, r * 0.2, true)
	# the winch at the back, spokes turning while it winds
	var winch: Vector2 = Q.call(-0.72, 0.42)
	circle(ci, winch, r * 0.13, wood_dk, 1.4)
	var spin: float = t * 3.0 if (not moving and draw < 1.0) else 0.0
	for k in 4:
		var a: float = spin + PI * 0.5 * float(k)
		ci.draw_line(winch, winch + Vector2.from_angle(a) * r * 0.24, wood_dk, r * 0.06, true)
	# the bow at the front, its arms swept back, and the string to the slider
	var bow_top: Vector2 = Q.call(0.62, -0.78)
	var bow_mid: Vector2 = Q.call(0.98, -0.2)
	var bow_bot: Vector2 = Q.call(0.62, 0.32)
	var arc := PackedVector2Array()
	for i in 11:
		var s: float = float(i) / 10.0
		arc.append(bow_top.lerp(bow_mid, s).lerp(bow_mid.lerp(bow_bot, s), s))
	ci.draw_polyline(arc, ink, r * 0.13 + 2.0, true)
	ci.draw_polyline(arc, wood, r * 0.13, true)
	var slider: Vector2 = Q.call(lerpf(0.6, -0.2, draw), lerpf(-0.07, 0.2, draw))
	ci.draw_polyline(PackedVector2Array([bow_top, slider, bow_bot]), rope, maxf(1.0, r * 0.04), true)
	if draw > 0.2:
		ci.draw_line(slider, Q.call(1.15, -0.22), Color(0.4, 0.3, 0.2), maxf(1.5, r * 0.06), true)
		ci.draw_colored_polygon(PackedVector2Array([Q.call(1.3, -0.24), Q.call(1.12, -0.31), Q.call(1.14, -0.15)]),
			Color(0.75, 0.77, 0.82))
	# the near wheel
	var hub: Vector2 = Q.call(axle.x, axle.y)
	circle(ci, hub, r * 0.38, wood, 1.8)
	ci.draw_arc(hub, r * 0.28, 0.0, TAU, 20, wood_dk, r * 0.05, true)
	var roll: float = t * 4.0 if moving else 0.0
	for k in 6:
		var a2: float = roll * f + PI / 3.0 * float(k)
		ci.draw_line(hub, hub + Vector2.from_angle(a2) * r * 0.3, wood_dk, r * 0.05, true)
	ci.draw_circle(hub, r * 0.08, wood_dk)
	# the operator: a lizardfolk with a crest, behind the engine. Moving, his
	# hands are on the lifted back end; resting, on the winch.
	var step: float = sin(t * 9.0) * 0.12 if moving else 0.0
	var lx: float = -1.45
	var scale_c := Color(0.42, 0.6, 0.42)
	var belly := Color(0.78, 0.82, 0.6)
	var armour := Color(0.6, 0.62, 0.68)
	ci.draw_polyline(PackedVector2Array([P.call(lx - 0.25, 0.4), P.call(lx - 0.7, 0.6), P.call(lx - 1.0, 0.5)]),
		scale_c.darkened(0.15), r * 0.16, true)
	ci.draw_line(P.call(lx - 0.1, 0.45), P.call(lx - 0.15 - step, 0.85), scale_c.darkened(0.2), r * 0.15, true)
	ci.draw_line(P.call(lx + 0.12, 0.45), P.call(lx + 0.15 + step, 0.85), scale_c.darkened(0.2), r * 0.15, true)
	ellipse(ci, P.call(lx, 0.1), r * 0.3, r * 0.45, scale_c)
	ellipse(ci, P.call(lx + 0.08, 0.15), r * 0.16, r * 0.3, belly, 0.0)
	# a chest plate, centred on his body
	rect_outlined(ci, Rect2(P.call(lx, -0.25) - Vector2(r * 0.28, 0.0), Vector2(r * 0.56, r * 0.28)), armour, 1.4)
	# head: snout forward, crest along the top
	var head: Vector2 = P.call(lx + 0.08, -0.42)
	ellipse(ci, head, r * 0.24, r * 0.2, scale_c)
	poly(ci, PackedVector2Array([head + D.call(0.12, -0.1), head + D.call(0.42, 0.02), head + D.call(0.12, 0.12)]), scale_c, 1.4)
	for k in 4:
		var cx: float = -0.2 + 0.1 * float(k)
		poly(ci, PackedVector2Array([head + D.call(cx - 0.05, -0.12), head + D.call(cx - 0.02, -0.36),
			head + D.call(cx + 0.05, -0.14)]), Color(0.85, 0.45, 0.25), 1.0)
	ci.draw_circle(head + D.call(0.08, -0.04), r * 0.045, Color(0.95, 0.8, 0.2))
	# arms to the work
	var grip: Vector2 = back if moving else winch
	ci.draw_line(P.call(lx + 0.15, -0.05), grip, scale_c, r * 0.12, true)
	ink = keep


## A slab of a sword from hilt to tip, w wide: one straight edge, one slanted
## point, a dark grip behind the guard. Used on Laniakea's back and, by the
## unit itself, for the blade in mid-swing.
## The Lich: a crowned skull in a hood, a rotted robe that trails off into rags
## instead of legs (he hovers), bone hands, green fire in the sockets. With
## `swinging` the scythe is out of his hands (the unit draws the sweep).
static func lich(ci: CanvasItem, r: float, facing: float, t: float, swinging: bool = false,
		ink_col: Color = OUTLINE) -> void:
	var keep := ink
	ink = ink_col
	var f := facing if absf(facing) > 0.01 else 1.0
	var P := func(x: float, y: float) -> Vector2: return Vector2(x * f * r, y * r)
	var robe := Color(0.2, 0.24, 0.26)
	var robe_lit := Color(0.3, 0.36, 0.36)
	var bone := Color(0.92, 0.89, 0.78)
	var glow := Color(0.55, 1.0, 0.65)
	var gold := Color(0.82, 0.66, 0.24)
	var hover: float = sin(t * 2.2) * r * 0.06
	var H := Vector2(0.0, hover)
	# a pale under-glow on the ground where he floats
	ci.draw_circle(P.call(0.0, 1.0), r * 0.5, Color(glow.r, glow.g, glow.b, 0.12))
	# the robe: wide at the hem, torn into points that sway
	var hem := PackedVector2Array([P.call(-0.36, -0.55) + H])
	for i in 7:
		var k: float = float(i) / 6.0
		var x: float = -0.62 + 1.24 * k
		var sway: float = sin(t * 3.0 + k * 5.0) * 0.06
		var y: float = 0.78 + (0.22 if i % 2 == 0 else 0.0)
		hem.append(P.call(x + sway, y) + H)
	hem.append(P.call(0.36, -0.55) + H)
	poly(ci, hem, robe)
	# a lit fold down the front
	poly(ci, PackedVector2Array([P.call(0.02, -0.45) + H, P.call(0.24, -0.4) + H, P.call(0.3, 0.8) + H,
		P.call(0.1, 0.92) + H]), robe_lit, 0.0)
	# ribs showing through a tear in the chest
	for k in 3:
		var ry: float = -0.3 + 0.13 * float(k)
		ci.draw_line(P.call(-0.2, ry) + H, P.call(0.04, ry + 0.03) + H, bone, maxf(1.0, r * 0.06), true)
	# the hood, the skull inside it, and the crown over the hood
	var hc: Vector2 = P.call(0.04, -0.82) + H
	poly(ci, PackedVector2Array([hc + P.call(-0.46, 0.34), hc + P.call(-0.42, -0.2), hc + P.call(-0.06, -0.46),
		hc + P.call(0.34, -0.3), hc + P.call(0.46, 0.34)]), robe)
	ellipse(ci, hc + P.call(0.06, 0.04), r * 0.27, r * 0.3, bone, 1.6)
	# sockets with green fire, the nose, and a row of teeth
	for ex in [-0.04, 0.16]:
		ci.draw_circle(hc + P.call(ex, -0.02), r * 0.085, Color(0.08, 0.06, 0.1))
		var flick: float = 0.75 + 0.25 * sin(t * 9.0 + ex * 20.0)
		ci.draw_circle(hc + P.call(ex, -0.03), r * 0.05 * flick, glow)
	poly(ci, PackedVector2Array([hc + P.call(0.06, 0.06), hc + P.call(0.1, 0.13), hc + P.call(0.02, 0.13)]),
		Color(0.08, 0.06, 0.1), 0.0)
	for k in 4:
		var tx: float = -0.04 + 0.07 * float(k)
		ci.draw_line(hc + P.call(tx, 0.2), hc + P.call(tx, 0.27), Color(0.35, 0.3, 0.26), maxf(1.0, r * 0.025), true)
	var crown := PackedVector2Array([hc + P.call(-0.3, -0.32), hc + P.call(-0.3, -0.52), hc + P.call(-0.18, -0.4),
		hc + P.call(-0.04, -0.62), hc + P.call(0.1, -0.4), hc + P.call(0.24, -0.54), hc + P.call(0.3, -0.3)])
	poly(ci, crown, gold, 1.6)
	ci.draw_circle(hc + P.call(-0.04, -0.4), r * 0.05, glow)
	# sleeves and bone hands. At rest the scythe lies over his near shoulder:
	# the haft from his front hand up past his neck, the head behind his back
	# with the blade hanging down
	var grip_lo: Vector2 = P.call(0.4, 0.05) + H
	var grip_hi: Vector2 = P.call(0.16, -0.38) + H
	ci.draw_line(P.call(-0.2, -0.45) + H, grip_hi, robe, r * 0.2, true)
	ci.draw_line(P.call(0.2, -0.35) + H, grip_lo, robe, r * 0.2, true)
	if not swinging:
		var butt: Vector2 = P.call(0.62, 0.45) + H
		var head: Vector2 = P.call(-0.78, -1.05) + H
		reaper_scythe(ci, butt, head, f, r * 0.9, ink_col)
	for g in [grip_lo, grip_hi]:
		ci.draw_circle(g, r * 0.1, bone)
		ci.draw_arc(g, r * 0.1, 0.0, TAU, 16, ink, 1.4, true)
	ink = keep


## A scythe from the grip end of its pole to its head: a long dark haft and a
## curved blade off the head, curling toward `side` (+1 / -1 across the haft).
## w is the blade's size.
static func reaper_scythe(ci: CanvasItem, grip: Vector2, tip: Vector2, side: float, w: float,
		ink_col: Color = OUTLINE) -> void:
	var keep := ink
	ink = ink_col
	var d := tip - grip
	if d.length() < 0.01:
		ink = keep
		return
	var n := d.normalized()
	var o := n.orthogonal() * (side if absf(side) > 0.01 else 1.0)
	ci.draw_line(grip, tip, ink, w * 0.16 + 2.0, true)
	ci.draw_line(grip, tip, Color(0.34, 0.24, 0.18), w * 0.16, true)
	# the blade: a crescent off the head, sweeping back down the haft
	var L: float = w * 1.5
	var outer := PackedVector2Array()
	var inner := PackedVector2Array()
	for i in 9:
		var k: float = float(i) / 8.0
		var p: Vector2 = tip + o * L * k - n * L * 0.5 * k * k
		outer.append(p + n * w * 0.12 * (1.0 - k))
		inner.append(p - n * w * 0.26 * (1.0 - k) * (1.0 - k * 0.3))
	inner.reverse()
	var blade := outer + inner
	poly(ci, blade, Color(0.74, 0.8, 0.78), 1.6)
	ci.draw_polyline(outer, Color(0.95, 1.0, 0.96, 0.8), maxf(1.0, w * 0.05), true)
	# the collar where the blade meets the haft
	ci.draw_line(tip - n * w * 0.12, tip + n * w * 0.12, Color(0.3, 0.3, 0.36), w * 0.24, true)
	ink = keep


## A soul: a pale green flame with a wisp of a tail and two dark eyes.
static func soul_wisp(ci: CanvasItem, at: Vector2, r: float, t: float) -> void:
	var glow := Color(0.6, 1.0, 0.72)
	ci.draw_circle(at, r * 1.8, Color(glow.r, glow.g, glow.b, 0.18))
	for i in 3:
		var k: float = float(i + 1) / 3.0
		var tail: Vector2 = at + Vector2(sin(t * 5.0 + k * 2.0) * r * 0.4, r * (0.6 + 0.7 * k))
		ci.draw_circle(tail, r * (0.75 - 0.2 * float(i)), Color(glow.r, glow.g, glow.b, 0.6 - 0.15 * float(i)))
	ci.draw_circle(at, r, Color(0.85, 1.0, 0.9, 0.95))
	ci.draw_circle(at + Vector2(-r * 0.32, -r * 0.1), r * 0.16, Color(0.1, 0.25, 0.15, 0.85))
	ci.draw_circle(at + Vector2(r * 0.32, -r * 0.1), r * 0.16, Color(0.1, 0.25, 0.15, 0.85))


static func greatsword(ci: CanvasItem, hilt: Vector2, tip: Vector2, w: float, ink_col: Color = OUTLINE) -> void:
	var keep := ink
	ink = ink_col
	var d := tip - hilt
	if d.length() < 0.01:
		ink = keep
		return
	var n := d.normalized()
	var s := n.orthogonal() * w * 0.5
	ci.draw_line(hilt - n * w * 0.9, hilt, Color(0.2, 0.19, 0.24), w * 0.3, true)
	poly(ci, PackedVector2Array([hilt + s, hilt + d * 0.8 + s, hilt + d - s, hilt - s]),
		Color(0.72, 0.74, 0.79), 1.8)
	ci.draw_line(hilt + d * 0.08, hilt + d * 0.74 + s * 0.15, Color(0.52, 0.54, 0.6), w * 0.16, true)
	ci.draw_line(hilt + s * 1.5, hilt - s * 1.5, Color(0.3, 0.3, 0.37), w * 0.26, true)
	ink = keep


## Laniakea: a small armoured bug under a pale mask with a crown of jagged
## horns, hauling a sword bigger than he is.
## pose 0 = sword slung on his back, 1 = raised overhead (the leap),
## 2 = no sword drawn (the unit paints the swing itself).
static func laniakea(ci: CanvasItem, r: float, facing: float, t: float, pose: int = 0, ink_col: Color = OUTLINE) -> void:
	ink = ink_col
	var f := facing if absf(facing) > 0.01 else 1.0
	var bob := sin(t * 4.0) * r * 0.05
	var mask := Color(0.96, 0.95, 0.9)
	var plate := Color(0.37, 0.38, 0.45)
	var plate_dark := Color(0.22, 0.22, 0.28)
	if pose == 0:
		# slung across the back: grip over the shoulder, blade trailing behind
		greatsword(ci, Vector2(-r * 0.05 * f, -r * 0.5 + bob), Vector2(-r * 1.9 * f, r * 0.95 + bob), r * 0.52, ink_col)
	# legs
	ci.draw_line(Vector2(-r * 0.2 * f, r * 0.5), Vector2(-r * 0.36 * f, r * 1.08), plate_dark, r * 0.15, true)
	ci.draw_line(Vector2(r * 0.2 * f, r * 0.5), Vector2(r * 0.34 * f, r * 1.08), plate_dark, r * 0.15, true)
	# armoured body, banded, with a short skirt of plates
	poly(ci, PackedVector2Array([Vector2(-r * 0.5, r * 0.4 + bob), Vector2(-r * 0.62, r * 0.78 + bob),
		Vector2(0, r * 0.62 + bob), Vector2(r * 0.62, r * 0.78 + bob), Vector2(r * 0.5, r * 0.4 + bob)]), plate_dark, 1.6)
	ellipse(ci, Vector2(0, r * 0.2 + bob), r * 0.46, r * 0.5, plate)
	ci.draw_arc(Vector2(0, r * 0.02 + bob), r * 0.4, 0.5, PI - 0.5, 12, plate_dark, r * 0.08, true)
	ci.draw_arc(Vector2(0, r * 0.22 + bob), r * 0.4, 0.5, PI - 0.5, 12, plate_dark, r * 0.08, true)
	# sword arm
	var hand := Vector2(r * 0.5 * f, r * 0.3 + bob)
	if pose == 0:
		hand = Vector2(-r * 0.12 * f, -r * 0.42 + bob)
	elif pose == 1:
		hand = Vector2(r * 0.1 * f, -r * 1.25 + bob)
	ci.draw_line(Vector2(r * 0.3 * f, -r * 0.05 + bob), hand, plate_dark, r * 0.16, true)
	# the crown: jagged horns swept up and back to one side like windblown
	# hair, the biggest one leaning well past the back of the mask
	var head := Vector2(r * 0.08 * f, -r * 0.62 + bob)
	var tall: Array = [0.85, 1.2, 1.6, 1.4, 1.05, 0.75]
	var lean: Array = [-205.0, -178.0, -150.0, -124.0, -98.0, -66.0]
	for i in 6:
		var a := deg_to_rad(float(lean[i]))
		var out := Vector2(cos(a) * f, sin(a))
		var side := out.orthogonal() * r * 0.16
		poly(ci, PackedVector2Array([head + out * r * 0.3 + side, head + out * r * float(tall[i]),
			head + out * r * 0.3 - side]), mask, 1.6)
	ellipse(ci, head, r * 0.52, r * 0.45, mask)
	# two hollow eyes
	ellipse(ci, head + Vector2(-r * 0.2 + r * 0.06 * f, r * 0.06), r * 0.11, r * 0.16, Color(0.08, 0.07, 0.1), 0.0)
	ellipse(ci, head + Vector2(r * 0.2 + r * 0.06 * f, r * 0.06), r * 0.11, r * 0.16, Color(0.08, 0.07, 0.1), 0.0)
	if pose == 1:
		# both hands up, blade straight overhead and a little behind
		greatsword(ci, Vector2(r * 0.1 * f, -r * 1.3 + bob), Vector2(-r * 0.7 * f, -r * 3.6 + bob), r * 0.52, ink_col)
	ink = OUTLINE


## A needle from hilt to tip: a blade that is all taper, a short dark grip and a
## small guard. w is the width at the hilt.
static func needle(ci: CanvasItem, hilt: Vector2, tip: Vector2, w: float, ink_col: Color = OUTLINE) -> void:
	var keep := ink
	ink = ink_col
	var d := tip - hilt
	if d.length() < 0.01:
		ink = keep
		return
	var n := d.normalized()
	var s := n.orthogonal() * w * 0.5
	ci.draw_line(hilt - n * w * 2.4, hilt, Color(0.2, 0.17, 0.2), w * 0.7, true)
	poly(ci, PackedVector2Array([hilt + s, tip, hilt - s]), Color(0.87, 0.89, 0.94), 1.2)
	ci.draw_line(hilt + s * 2.2, hilt - s * 2.2, Color(0.62, 0.52, 0.3), w * 0.6, true)
	ink = keep


## Femme Fatale: a slight figure lost in a hood and a heavy cloak, carrying a
## needle longer than she is tall.
## pose 0 = needle trailing at her side, 1 = raised straight up (the wind-up),
## 2 = no needle drawn (the unit paints the lunge and the combo itself).
static func femme(ci: CanvasItem, r: float, facing: float, t: float, pose: int = 0, ink_col: Color = OUTLINE) -> void:
	ink = ink_col
	var f := facing if absf(facing) > 0.01 else 1.0
	var bob := sin(t * 3.4) * r * 0.04
	var sway := sin(t * 2.6) * r * 0.06
	var hood := Color(0.29, 0.2, 0.2)
	var cloak := Color(0.43, 0.26, 0.27)
	var robe := Color(0.5, 0.45, 0.33)
	var skin := Color(0.96, 0.86, 0.79)
	var hair := Color(0.46, 0.2, 0.17)
	if pose == 0:
		# trailing behind her, point down
		needle(ci, Vector2(r * 0.5 * f, r * 0.2 + bob), Vector2(-r * 2.7 * f, r * 1.0), r * 0.2, ink_col)
	# legs
	ci.draw_line(Vector2(-r * 0.16 * f, r * 0.6), Vector2(-r * 0.24 * f, r * 1.08), INK, r * 0.13, true)
	ci.draw_line(Vector2(r * 0.16 * f, r * 0.6), Vector2(r * 0.22 * f, r * 1.08), INK, r * 0.13, true)
	# cloak, open down the front over a paler robe
	poly(ci, PackedVector2Array([Vector2(-r * 0.34, -r * 0.4 + bob), Vector2(r * 0.34, -r * 0.4 + bob),
		Vector2(r * 0.74 + sway, r * 0.84), Vector2(-r * 0.74 + sway, r * 0.84)]), cloak)
	poly(ci, PackedVector2Array([Vector2(-r * 0.08 * f, -r * 0.3 + bob), Vector2(r * 0.2 * f, -r * 0.3 + bob),
		Vector2(r * 0.38 * f + sway, r * 0.84), Vector2(-r * 0.12 * f + sway, r * 0.84)]), robe, 0.0)
	# sword arm
	var hand := Vector2(r * 0.5 * f, r * 0.2 + bob)
	if pose == 1:
		hand = Vector2(r * 0.42 * f, -r * 0.9 + bob)
	elif pose == 2:
		hand = Vector2(r * 0.62 * f, -r * 0.05 + bob)
	ci.draw_line(Vector2(r * 0.26 * f, -r * 0.22 + bob), hand, hood, r * 0.17, true)
	# hood: a deep cowl with a soft point at the back, mantle over the shoulders
	poly(ci, PackedVector2Array([Vector2(-r * 0.3 * f, -r * 1.25 + bob), Vector2(-r * 0.86 * f, -r * 0.82 + bob),
		Vector2(-r * 0.3 * f, -r * 0.5 + bob)]), hood, 1.6)
	ellipse(ci, Vector2(r * 0.04 * f, -r * 0.8 + bob), r * 0.56, r * 0.58, hood)
	ellipse(ci, Vector2(0, -r * 0.3 + bob), r * 0.58, r * 0.2, hood)
	# the face in the shadow of it, a fringe of dark red hair
	ellipse(ci, Vector2(r * 0.16 * f, -r * 0.72 + bob), r * 0.33, r * 0.37, skin, 1.2)
	ci.draw_arc(Vector2(r * 0.16 * f, -r * 0.72 + bob), r * 0.3, PI + 0.25, TAU - 0.25, 12, hair, r * 0.13, true)
	ci.draw_circle(Vector2(r * 0.07 * f, -r * 0.7 + bob), r * 0.05, INK)
	ci.draw_circle(Vector2(r * 0.29 * f, -r * 0.7 + bob), r * 0.05, INK)
	# brooch
	ci.draw_circle(Vector2(r * 0.06 * f, -r * 0.28 + bob), r * 0.09, Color(0.9, 0.72, 0.3))
	if pose == 1:
		needle(ci, hand, Vector2(hand.x, -r * 4.2), r * 0.2, ink_col)
	ink = OUTLINE


static func _chicken(ci: CanvasItem, r: float, t: float, facing: float, flying: bool) -> void:
	rooster(ci, r, facing, t, {"pose": 2 if flying else 0}, ink)


## Hot Chicken: a red-gold rooster, side view. Golden-orange hackles and
## saddle, a near-black breast and wings with brown edges, dark sickle tail
## feathers arching up behind, red comb and wattle, yellow beak, slate legs.
## o.pose: 0 on the ground (wings folded, walking bob); 1 taking off (wings
## up and spread, beating hard, legs dangling, head up; k 0..1 through it);
## 2 the dive (nose down, wings swept up and back, legs tucked, a fire trail).
## o.lift: pixels off the ground (a shadow stays below); o.tilt: extra radians,
## nose down positive, for the facing it is drawn with.
static func rooster(ci: CanvasItem, r: float, facing: float, t: float, o: Dictionary = {},
		ink_col: Color = OUTLINE) -> void:
	var keep := ink
	ink = ink_col
	var f := facing if absf(facing) > 0.01 else 1.0
	var pose: int = int(o.get("pose", 0))
	var lift: float = float(o.get("lift", 0.0))
	var s: float = r * 0.82
	var bob: float = sin(t * 9.0) * 0.05 if pose == 0 else 0.0
	var tilt: float = float(o.get("tilt", 0.0))
	if pose == 1:
		tilt += -0.3
	elif pose == 2:
		tilt += 0.7
	var P := func(x: float, y: float) -> Vector2:
		return (Vector2(x * f, y + bob) * s).rotated(tilt * f) + Vector2(0.0, -lift)
	var gold := Color(0.96, 0.58, 0.14)
	var rust := Color(0.84, 0.38, 0.1)
	var black := Color(0.12, 0.1, 0.1)
	var tail_col := Color(0.1, 0.13, 0.12)
	var red := Color(0.9, 0.12, 0.12)
	var leg := Color(0.32, 0.32, 0.36)
	# the shadow on the ground under a bird in the air
	if lift > 1.0:
		var shadow := PackedVector2Array()
		for i in 18:
			var a := TAU * float(i) / 18.0
			shadow.append(Vector2(cos(a) * s * 0.75, s * 0.9 + sin(a) * s * 0.3))
		ci.draw_colored_polygon(shadow, Color(0, 0, 0, 0.22))
	if pose == 2:
		# a fire trail streaming off behind the dive
		for i in 6:
			var p: float = fmod(t * 3.0 + float(i) / 6.0, 1.0)
			var at: Vector2 = P.call(-0.6 - 1.4 * p, -0.1 + 0.25 * sin(float(i) * 2.1 + t * 9.0))
			ci.draw_circle(at, s * (0.32 - 0.24 * p), Color(1.0, 0.5 + 0.35 * p, 0.12, 0.65 * (1.0 - p)))
	var beat: float = sin(t * (26.0 if pose == 1 else 12.0))
	# the spread wings in the air: up and wide on the takeoff (beating hard),
	# swept up and back in the dive. The far one is the same wing a little
	# forward and darker, behind everything.
	var near_sh := Vector2(0.12, -0.25)
	var near_wr := Vector2(-0.2, -0.8 + 0.25 * beat)
	var near_tips := [Vector2(0.15, -1.5 + 0.5 * beat), Vector2(-0.2, -1.6 + 0.5 * beat),
		Vector2(-0.55, -1.5 + 0.45 * beat), Vector2(-0.85, -1.25 + 0.35 * beat),
		Vector2(-1.0, -0.9 + 0.2 * beat), Vector2(-0.95, -0.55 + 0.1 * beat)]
	if pose == 2:
		near_sh = Vector2(0.0, -0.22)
		near_wr = Vector2(-0.4, -0.7 + 0.05 * beat)
		near_tips = [Vector2(-0.6, -1.25 + 0.08 * beat), Vector2(-0.9, -1.2 + 0.08 * beat),
			Vector2(-1.15, -1.0 + 0.06 * beat), Vector2(-1.3, -0.75), Vector2(-1.3, -0.48)]
	if pose != 0:
		var fwd := Vector2(0.18, -0.06)
		var far_tips: Array = []
		for tp in near_tips:
			far_tips.append(tp + fwd)
		_rooster_wing(ci, P, near_sh + fwd, near_wr + fwd, far_tips, t + 0.37, 0.3, rust.darkened(0.35))
	# the sickle tail: dark feathers arching up and back (fanned on takeoff)
	var fan: float = 0.25 if pose == 1 else 0.0
	var tail_tips := [Vector2(-0.95, -1.15 - fan), Vector2(-1.25, -0.9), Vector2(-1.35, -0.55 + fan)]
	if pose == 2:
		tail_tips = [Vector2(-1.3, -0.55), Vector2(-1.4, -0.3), Vector2(-1.35, -0.05)]
	for k in tail_tips.size():
		var tip: Vector2 = tail_tips[k]
		var ctrl := Vector2(-0.6 - 0.1 * float(k), tip.y - 0.25)
		var feather := PackedVector2Array()
		for i in 8:
			var u := float(i) / 7.0
			var base := Vector2(-0.45, -0.15)
			var q: Vector2 = base.lerp(ctrl, u).lerp(ctrl.lerp(tip, u), u)
			feather.append(P.call(q.x, q.y))
		if not bare:
			ci.draw_polyline(feather, ink, s * 0.2 + 2.4, true)
		ci.draw_polyline(feather, tail_col if k != 1 else tail_col.lightened(0.12), s * 0.2, true)
	# legs: walking, dangling, or tucked back
	var lw: float = maxf(1.2, s * 0.1)
	for side in [-1.0, 1.0]:
		var hip: Vector2 = Vector2(0.05 + 0.1 * side, 0.45)
		var foot: Vector2
		if pose == 0:
			var step: float = sin(t * 9.0 + (0.0 if side < 0.0 else PI)) * 0.15
			foot = Vector2(hip.x + step, 1.0)
		elif pose == 1:
			foot = Vector2(hip.x - 0.05, 1.05)
		else:
			foot = Vector2(hip.x - 0.45, 0.6)
		ci.draw_line(P.call(hip.x, hip.y), P.call(foot.x, foot.y), leg, lw, true)
		ci.draw_line(P.call(foot.x, foot.y), P.call(foot.x + 0.22, foot.y + (0.0 if pose != 1 else 0.06)), leg, lw * 0.8, true)
		ci.draw_line(P.call(foot.x, foot.y), P.call(foot.x - 0.12, foot.y + 0.03), leg, lw * 0.8, true)
	# body: the dark breast and belly, the golden saddle over the back
	var bpts := PackedVector2Array()
	for i in 24:
		var a := TAU * float(i) / 24.0
		bpts.append(P.call(cos(a) * 0.72, 0.05 + sin(a) * 0.52))
	poly(ci, bpts, black, OUTLINE_W)
	# the saddle: a rust oval along the back, under the cape
	var sad := PackedVector2Array()
	for i in 20:
		var a := TAU * float(i) / 20.0
		var q := Vector2(-0.3 + cos(a) * 0.36, -0.24 + sin(a) * 0.18).rotated(-0.35)
		sad.append(P.call(q.x, q.y))
	poly(ci, sad, rust, 1.2)
	# the head, and the golden hackle cape flowing from it over the shoulders,
	# its lower edge a fringe of pointed feathers
	var hx: float = 0.62
	var hy: float = -0.82 if pose != 2 else -0.62
	if pose == 2:
		hx = 0.78
	var cape: Array = [Vector2(hx - 0.2, hy - 0.12), Vector2(hx - 0.42, hy + 0.2)]
	var fr0 := Vector2(-0.22, -0.42)
	var fr1 := Vector2(0.4, -0.02)
	for k in 7:
		var u := float(k) / 6.0
		var p: Vector2 = fr0.lerp(fr1, u)
		cape.append(p + (Vector2(-0.06, 0.12) if k % 2 == 1 else Vector2.ZERO))
	cape.append(Vector2(hx + 0.12, hy + 0.2))
	var cpts := PackedVector2Array()
	for c in cape:
		cpts.append(P.call(c.x, c.y))
	poly(ci, cpts, gold, 1.3)
	for k in 3:
		var a0: Vector2 = Vector2(hx - 0.2, hy + 0.15).lerp(Vector2(hx + 0.02, hy + 0.2), float(k) / 2.0)
		var a1: Vector2 = fr0.lerp(fr1, 0.2 + 0.3 * float(k)) + Vector2(0.0, -0.06)
		ci.draw_line(P.call(a0.x, a0.y), P.call(a1.x, a1.y), rust, maxf(1.0, s * 0.045), true)
	circle(ci, P.call(hx, hy), s * 0.27, Color(0.92, 0.42, 0.12))
	# the comb is fire: tongues off the crown, raked back by the speed in the
	# air; wattle under the beak
	var unit_c: float = (P.call(1.0, 0.0) - P.call(0.0, 0.0)).length()
	var rake: float = 0.0 if pose == 0 else 0.25
	var combs := [[-0.16, 0.42], [0.0, 0.62], [0.15, 0.45]]
	for k in combs.size():
		var cx: float = hx + float(combs[k][0])
		var cl: float = float(combs[k][1])
		flame_tongue(ci, P.call(cx, hy - 0.16), P.call(cx - 0.1 - rake - 0.05 * float(k), hy - 0.16 - cl),
			unit_c * 0.13, t, 4.0 + float(k) * 1.9)
	var wat := PackedVector2Array([P.call(hx + 0.12, hy + 0.12), P.call(hx + 0.24, hy + 0.12),
		P.call(hx + 0.22, hy + 0.4), P.call(hx + 0.12, hy + 0.34)])
	poly(ci, wat, red, 1.2)
	# beak (open on takeoff: the crow)
	var gape: float = 0.1 if pose == 1 else 0.0
	poly(ci, PackedVector2Array([P.call(hx + 0.2, hy - 0.08), P.call(hx + 0.48, hy - gape * 0.5),
		P.call(hx + 0.2, hy + 0.04)]), Color(0.98, 0.8, 0.3), 1.2)
	if gape > 0.0:
		poly(ci, PackedVector2Array([P.call(hx + 0.2, hy + 0.06), P.call(hx + 0.42, hy + 0.12),
			P.call(hx + 0.2, hy + 0.12)]), Color(0.98, 0.8, 0.3), 1.2)
	ci.draw_circle(P.call(hx + 0.06, hy - 0.04), s * 0.09, Color(0.98, 0.75, 0.2))
	ci.draw_circle(P.call(hx + 0.07, hy - 0.04), s * 0.05, Color(0.08, 0.07, 0.07))
	# the near wing: folded on the ground, raised and spread taking off, swept
	# up and back in the dive
	if pose == 0:
		# folded: tongues of fire lying back along the side, flickering
		var unit: float = (P.call(1.0, 0.0) - P.call(0.0, 0.0)).length()
		var folded := [[Vector2(0.15, 0.12), Vector2(-0.78, 0.12)], [Vector2(0.2, 0.0), Vector2(-0.82, -0.12)],
			[Vector2(0.22, -0.12), Vector2(-0.7, -0.34)]]
		for k in folded.size():
			var a: Vector2 = folded[k][0]
			var b: Vector2 = folded[k][1]
			flame_tongue(ci, P.call(a.x, a.y), P.call(b.x, b.y), unit * 0.2, t, float(k) * 2.1)
		var shoulder := PackedVector2Array()
		for i in 14:
			var a2 := TAU * float(i) / 14.0
			shoulder.append(P.call(0.14 + cos(a2) * 0.16, -0.03 + sin(a2) * 0.16))
		poly(ci, shoulder, rust, 1.2)
	else:
		_rooster_wing(ci, P, near_sh, near_wr, near_tips, t, 0.0, rust)
	ink = keep


## A spread rooster wing as a fan of separate long feathers. Feather i grows
## from a point on the arm (shoulder `sh` to wrist `wr`, the outermost from the
## wrist) out to tips[i] (leading tip first); the leading feathers are drawn
## last, on top. A rounded patch of coverts in `band` covers the arm. P maps
## rooster units to pixels.
static func _rooster_wing(ci: CanvasItem, P: Callable, sh: Vector2, wr: Vector2, tips: Array,
		t: float, dim: float, band: Color) -> void:
	var n := tips.size()
	var unit: float = (P.call(1.0, 0.0) - P.call(0.0, 0.0)).length()
	for j in n:
		var i := n - 1 - j
		var root: Vector2 = wr.lerp(sh, float(i) / float(maxi(1, n - 1)) * 0.85)
		var tip: Vector2 = tips[i]
		# each feather a tongue of fire, licking out past where the feather ends
		var long_tip: Vector2 = root + (tip - root) * 1.08
		flame_tongue(ci, P.call(root.x, root.y), P.call(long_tip.x, long_tip.y), unit * 0.17, t,
			float(i) * 1.7, dim)
	# coverts over the arm
	var cov := PackedVector2Array()
	var along: Vector2 = wr - sh
	var nrm := Vector2(-along.y, along.x).normalized()
	if nrm.dot(tips[n / 2] - sh) < 0.0:
		nrm = -nrm
	for k in 9:
		var u := float(k) / 8.0
		var c: Vector2 = sh.lerp(wr, u) + nrm * (0.16 * sin(u * PI) + 0.04)
		cov.append(P.call(c.x, c.y))
	for k in 9:
		var u := 1.0 - float(k) / 8.0
		var c2: Vector2 = sh.lerp(wr, u) - nrm * 0.07
		cov.append(P.call(c2.x, c2.y))
	poly(ci, cov, band, 1.2)


const FLAME_OUTER := Color(0.92, 0.2, 0.06)
const FLAME_MID := Color(1.0, 0.52, 0.1)
const FLAME_CORE := Color(1.0, 0.88, 0.35)
const FLAME_EDGE := Color(0.5, 0.07, 0.04)


## One tongue of fire from `root` to `tip` (pixels), `w` wide at its fattest:
## a red outer flame, an orange one inside it and a yellow core, its length
## and sideways lick flickering on the clock (`seed` puts tongues out of step).
## dim 0..1 darkens it (a far wing).
static func flame_tongue(ci: CanvasItem, root: Vector2, tip: Vector2, w: float, t: float,
		seed: float, dim: float = 0.0) -> void:
	var flick: float = 0.88 + 0.14 * sin(t * 17.0 + seed * 2.3)
	var d: Vector2 = (tip - root) * flick
	var length: float = d.length()
	if length < 1.0:
		return
	var n: Vector2 = Vector2(-d.y, d.x) / length
	var layers := [[1.0, FLAME_OUTER], [0.62, FLAME_MID], [0.3, FLAME_CORE]]
	for li in layers.size():
		var scale: float = float(layers[li][0])
		var col: Color = (layers[li][1] as Color).darkened(dim)
		var left := PackedVector2Array()
		var right := PackedVector2Array()
		const N := 9
		for k in N + 1:
			var u := float(k) / float(N)
			# fat low down, drawn to a point; the whole tongue licks sideways more
			# toward its tip
			var half: float = w * scale * sin(PI * minf(1.0, u * 0.75 + 0.25)) * (1.0 - u * 0.55)
			var lick: float = sin(u * 3.2 - t * 13.0 + seed) * length * 0.09 * u
			var c: Vector2 = root + d * (u * (0.55 + 0.45 * scale)) + n * lick
			left.append(c + n * half)
			right.append(c - n * half)
		var pts := left
		for k in range(N, -1, -1):
			pts.append(right[k])
		if li == 0:
			var keep := ink
			ink = FLAME_EDGE.darkened(dim)
			poly(ci, pts, col, 1.1)
			ink = keep
		else:
			ci.draw_colored_polygon(pts, col)


## The two whelps share one body. molten = false: the Obsidian Whelp, near-black
## with rows of bone-coloured scale plates down its back and tail; curled, it
## rolls into a ring biting its own tail, plates out, eye shut. molten = true:
## the Magma Whelp, smooth and glowing with cracks of light, flapping in the air.
static func whelp(ci: CanvasItem, r: float, facing: float, t: float, curled: bool, molten: bool,
		ink_col: Color = OUTLINE) -> void:
	var keep := ink
	ink = ink_col
	var f := facing if absf(facing) > 0.01 else 1.0
	var body := Color(0.16, 0.14, 0.2) if not molten else Color(0.95, 0.32, 0.08)
	var belly := Color(0.3, 0.27, 0.36) if not molten else Color(1.0, 0.72, 0.22)
	var plate := Color(0.78, 0.7, 0.52)
	var plate_dark := Color(0.52, 0.46, 0.34)
	if curled and not molten:
		_whelp_curled(ci, r, f, body, plate, plate_dark)
		ink = keep
		return
	var bob: float = sin(t * (11.0 if molten else 5.0)) * r * (0.12 if molten else 0.04)
	var o := Vector2(0.0, bob)
	if molten:
		# a wake of embers below and behind
		for i in 4:
			var p: float = fmod(t * 1.6 + float(i) * 0.25, 1.0)
			ci.draw_circle(o + Vector2(-f * r * (0.5 + 0.9 * p), r * (0.3 + 0.5 * p)), r * 0.12 * (1.0 - p),
				Color(1.0, 0.6, 0.15, 0.7 * (1.0 - p)))
	# tail: tapering, curling up at the tip
	var tail := PackedVector2Array()
	for i in 7:
		var k: float = float(i) / 6.0
		tail.append(o + Vector2(-f * r * (0.4 + 0.9 * k), r * (0.25 - 0.55 * k * k) + sin(t * 4.0 + k * 3.0) * r * 0.06 * k))
	for i in 6:
		var w: float = r * (0.3 - 0.04 * float(i))
		ci.draw_line(tail[i], tail[i + 1], ink, w + 4.0, true)
	for i in 6:
		var w2: float = r * (0.3 - 0.04 * float(i))
		ci.draw_line(tail[i], tail[i + 1], body, w2, true)
	# wing: a bat wing behind the body, flapping hard when airborne
	var flap: float = sin(t * 14.0) if molten else 0.15
	var root := o + Vector2(-f * r * 0.05, -r * 0.2)
	var tip := root + Vector2(-f * r * 0.55, -r * (0.55 + 0.45 * flap))
	var mid := root + Vector2(-f * r * 0.15, -r * (0.75 + 0.35 * flap))
	var trail := root + Vector2(-f * r * 0.6, -r * 0.05 * flap)
	poly(ci, PackedVector2Array([root, mid, tip, trail]),
		Color(0.28, 0.22, 0.34) if not molten else Color(1.0, 0.55, 0.15), 1.6)
	# body and belly
	ellipse(ci, o + Vector2(0.0, r * 0.1), r * 0.52, r * 0.4, body, 2.2)
	ellipse(ci, o + Vector2(f * r * 0.06, r * 0.24), r * 0.34, r * 0.18, belly, 0.0)
	# legs
	if not molten:
		for lx in [-0.25, 0.22]:
			ci.draw_line(o + Vector2(f * r * lx, r * 0.36), Vector2(f * r * (lx + 0.04), r * 0.62), body.lightened(0.05), r * 0.14, true)
	else:
		for lx in [-0.15, 0.2]:
			ci.draw_line(o + Vector2(f * r * lx, r * 0.4), o + Vector2(f * r * (lx - 0.1), r * 0.58), body, r * 0.1, true)
	# neck and head
	var head_at := o + Vector2(f * r * 0.55, -r * 0.3)
	ci.draw_line(o + Vector2(f * r * 0.25, -r * 0.02), head_at, ink, r * 0.3 + 4.0, true)
	ci.draw_line(o + Vector2(f * r * 0.25, -r * 0.02), head_at, body, r * 0.3, true)
	ellipse(ci, head_at, r * 0.3, r * 0.22, body, 2.0)
	poly(ci, PackedVector2Array([head_at + Vector2(f * r * 0.12, -r * 0.12), head_at + Vector2(f * r * 0.48, -r * 0.02),
		head_at + Vector2(f * r * 0.44, r * 0.08), head_at + Vector2(f * r * 0.1, r * 0.14)]), body, 1.8)
	# two swept-back horns
	for hy in [-0.16, -0.08]:
		var hb := head_at + Vector2(-f * r * 0.05, r * hy)
		poly(ci, PackedVector2Array([hb, hb + Vector2(-f * r * 0.4, -r * 0.18 + r * hy), hb + Vector2(f * r * 0.06, -r * 0.08)]),
			plate if not molten else Color(1.0, 0.85, 0.4), 1.4)
	# the eye, open
	var eye := head_at + Vector2(f * r * 0.12, -r * 0.05)
	ci.draw_circle(eye, r * 0.07, Color(1.0, 0.35, 0.15) if not molten else Color(1.0, 0.95, 0.6))
	ci.draw_circle(eye + Vector2(f * r * 0.015, 0.0), r * 0.03, Color(0.05, 0.04, 0.06))
	if not molten:
		# rows of scale plates down the back and along the tail
		for i in 5:
			var a: float = deg_to_rad(200.0 + 32.0 * float(i))
			var base := o + Vector2(0.0, r * 0.1) + Vector2(cos(a) * f * r * 0.5, sin(a) * r * 0.38)
			var out := (base - o - Vector2(0.0, r * 0.1)).normalized()
			var s := out.orthogonal() * r * 0.13
			poly(ci, PackedVector2Array([base + s, base + out * r * 0.3, base - s]), plate, 1.3)
		for i in range(1, 6):
			var tp: Vector2 = tail[i]
			var up := Vector2(0.0, -1.0)
			var s2 := Vector2(f * r * 0.07, 0.0)
			poly(ci, PackedVector2Array([tp - s2, tp + up * r * (0.22 - 0.03 * float(i)), tp + s2]), plate_dark, 1.1)
	else:
		# cracks of light across the molten hide
		var glow := Color(1.0, 0.92, 0.5)
		ci.draw_polyline(PackedVector2Array([o + Vector2(-f * r * 0.3, -r * 0.05), o + Vector2(-f * r * 0.05, r * 0.08),
			o + Vector2(f * r * 0.1, -r * 0.08), o + Vector2(f * r * 0.3, r * 0.04)]), glow, 1.6, true)
		ci.draw_polyline(PackedVector2Array([o + Vector2(-f * r * 0.2, r * 0.25), o + Vector2(0.0, r * 0.18),
			o + Vector2(f * r * 0.18, r * 0.28)]), glow, 1.3, true)
		ci.draw_circle(o + Vector2(0.0, r * 0.1), r * 0.7, Color(1.0, 0.5, 0.1, 0.12))
	ink = keep


const STAFF_WOOD := Color(0.56, 0.35, 0.17)
const STAFF_GOLD := Color(0.97, 0.78, 0.25)


## A wooden staff with gold caps from a to b; w is its thickness.
static func gold_staff(ci: CanvasItem, a: Vector2, b: Vector2, w: float) -> void:
	var d := b - a
	if d.length() < 0.5:
		return
	var n := d.normalized()
	var cap: float = minf(d.length() * 0.14, w * 2.2)
	ci.draw_line(a, b, ink, w + 3.0, true)
	ci.draw_line(a, b, STAFF_WOOD, w, true)
	ci.draw_line(a + n.orthogonal() * w * 0.2, b + n.orthogonal() * w * 0.2, STAFF_WOOD.lightened(0.25), w * 0.25, true)
	ci.draw_line(a, a + n * cap, STAFF_GOLD, w * 1.25, true)
	ci.draw_line(b, b - n * cap, STAFF_GOLD, w * 1.25, true)


## Wu Cheng'en, a bonobo, side view facing `facing`.
## pose: "staff" 0..1 how far the staff is out (0 = on all fours, knuckle
## walking; while it comes out he rises onto his legs and the staff grows from
## behind his ear into both hands), "walk" true when moving, "swing" true while
## the unit draws a staff hit itself (the staff is left out of his hands),
## "rage" true while raging (hair up, red eyes).
static func bonobo(ci: CanvasItem, r: float, facing: float, t: float, pose: Dictionary = {}, ink_col: Color = OUTLINE) -> void:
	var keep := ink
	ink = ink_col
	var f := facing if absf(facing) > 0.01 else 1.0
	var s: float = clampf(float(pose.get("staff", 0.0)), 0.0, 1.0)
	var walk: bool = bool(pose.get("walk", false))
	var swing: bool = bool(pose.get("swing", false))
	var rage: bool = bool(pose.get("rage", false))
	# rising onto the legs happens over the first half of the draw
	var up: float = clampf(s * 2.0, 0.0, 1.0)
	var fur := Color(0.17, 0.16, 0.19)
	var fur_hi := Color(0.3, 0.29, 0.33)
	var skin := Color(0.24, 0.2, 0.22)
	var gait: float = sin(t * 9.0) if walk and up < 0.5 else 0.0
	var P := func(x: float, y: float) -> Vector2: return Vector2(x * f * r, y * r)
	# torso: long and sloping on all fours, upright-ish once he stands
	var hip: Vector2 = P.call(lerpf(-0.42, -0.12, up), lerpf(0.05, 0.05, up))
	var shoulder: Vector2 = P.call(lerpf(0.32, 0.08, up), lerpf(-0.28, -0.62, up))
	# back leg (far) and front arm (far) first, darker
	var knee_far: Vector2 = hip + P.call(0.22 - 0.1 * gait, 0.35)
	var foot_far: Vector2 = knee_far + P.call(-0.12 - 0.12 * gait, 0.4)
	ci.draw_line(hip, knee_far, fur.darkened(0.25), r * 0.24, true)
	ci.draw_line(knee_far, foot_far, fur.darkened(0.25), r * 0.2, true)
	if up < 0.5:
		var knuck_far: Vector2 = shoulder + P.call(0.12 + 0.12 * gait, 1.08)
		ci.draw_line(shoulder, knuck_far, fur.darkened(0.25), r * 0.2, true)
	# torso
	var mid := hip.lerp(shoulder, 0.5)
	var ang: float = (shoulder - hip).angle()
	# a rotated ellipse built point by point: draw_set_transform here would throw
	# away the caller's transform (card faces, previews, the unit's squash)
	var tp := PackedVector2Array()
	var trx: float = hip.distance_to(shoulder) * 0.72
	for i in 32:
		var a := TAU * float(i) / 32.0
		tp.append(mid + Vector2(cos(a) * trx, sin(a) * r * 0.36).rotated(ang))
	poly(ci, tp, fur, 2.2)
	# near back leg
	var knee: Vector2 = hip + P.call(0.26 + 0.1 * gait, 0.32)
	var foot: Vector2 = knee + P.call(-0.1 + 0.12 * gait, 0.42)
	ci.draw_line(hip, knee, ink, r * 0.3, true)
	ci.draw_line(hip, knee, fur, r * 0.24, true)
	ci.draw_line(knee, foot, ink, r * 0.25, true)
	ci.draw_line(knee, foot, fur, r * 0.19, true)
	ci.draw_line(foot, foot + P.call(0.18, 0.0), skin, r * 0.12, true)
	# head: forward of the shoulders, a dark face with pale lips
	var head: Vector2 = shoulder + P.call(lerpf(0.3, 0.16, up), lerpf(-0.22, -0.3, up))
	var ear: Vector2 = head + P.call(-0.2, -0.04)
	# hair standing up in a rage
	if rage:
		for i in 5:
			var a: float = deg_to_rad(-150.0 + 25.0 * float(i))
			var hd := Vector2(cos(a) * f, sin(a))
			ci.draw_line(head + hd * r * 0.28, head + hd * r * 0.5, fur_hi, 2.0, true)
	circle(ci, head, r * 0.3, fur, 2.0)
	circle(ci, ear, r * 0.09, skin, 1.4)
	# the centre-parted hair of a bonobo
	ci.draw_line(head + P.call(0.0, -0.3), head + P.call(-0.05, -0.12), fur_hi, 1.6, true)
	ellipse(ci, head + P.call(0.12, 0.05), r * 0.19, r * 0.17, skin, 1.6)
	ci.draw_line(head + P.call(0.18, 0.14), head + P.call(0.3, 0.12), Color(0.86, 0.62, 0.62), r * 0.07, true)
	var eye: Vector2 = head + P.call(0.14, -0.04)
	ci.draw_circle(eye, r * 0.055, Color(1.0, 0.25, 0.2) if rage else Color(0.62, 0.45, 0.3))
	ci.draw_circle(eye + P.call(0.012, 0.0), r * 0.025, Color(0.04, 0.03, 0.04))
	ci.draw_line(eye + P.call(-0.07, -0.08), eye + P.call(0.07, -0.07), fur_hi, 1.6, true)
	# near arm and the staff
	if up < 0.5 and s <= 0.0:
		var knuck: Vector2 = shoulder + P.call(0.18 - 0.14 * gait, 1.08)
		ci.draw_line(shoulder, knuck, ink, r * 0.26, true)
		ci.draw_line(shoulder, knuck, fur, r * 0.2, true)
		ci.draw_circle(knuck, r * 0.1, skin)
	else:
		# the staff: a twig behind the ear that grows as it comes out until it
		# lies across both hands at chest height
		var hands: Vector2 = shoulder + P.call(0.28, 0.26)
		var hold := hands
		if not swing:
			var len_px: float = lerpf(r * 0.2, r * 2.4, ease(s, 0.6))
			var c: Vector2 = ear.lerp(hands, ease(s, 0.5))
			var dir_s: Vector2 = Vector2(f * cos(lerpf(-1.4, -0.35, s)), sin(lerpf(-1.4, -0.35, s)))
			gold_staff(ci, c - dir_s * len_px * 0.45, c + dir_s * len_px * 0.55, lerpf(r * 0.06, r * 0.13, s))
			hold = c
		ci.draw_line(shoulder, hold, ink, r * 0.26, true)
		ci.draw_line(shoulder, hold, fur, r * 0.2, true)
		ci.draw_circle(hold, r * 0.1, skin)
	ink = keep


const NEKO_CLOAK := Color(0.6, 0.82, 0.4)
const NEKO_CLOAK_DARK := Color(0.44, 0.64, 0.29)
const NEKO_TUNIC := Color(0.36, 0.43, 0.3)
const NEKO_HAT := Color(0.15, 0.24, 0.15)
const NEKO_FUR := Color(0.13, 0.12, 0.15)


## Where the gem on the Nekomancer's staff sits (her beam starts there).
static func neko_staff_tip(r: float, facing: float) -> Vector2:
	var f := facing if absf(facing) > 0.01 else 1.0
	return Vector2(0.56 * f * r, -1.52 * r)


## The Nekomancer: a black cat in a ragged green hooded cloak and a pointed
## wizard's hat, a crescent-headed staff in her front paw.
## pose: "wind" 1..0 what is left of a gust (the cloak streams back and
## flutters while it lasts), "cast" 1..0 the gem's flash after a beam, "walk".
## gem is the colour of her beam (her team).
static func nekomancer(ci: CanvasItem, r: float, facing: float, t: float, pose: Dictionary = {},
		ink_col: Color = OUTLINE, gem: Color = Color(0.6, 1.0, 0.5)) -> void:
	var keep := ink
	ink = ink_col
	var f := facing if absf(facing) > 0.01 else 1.0
	var wind: float = clampf(float(pose.get("wind", 0.0)), 0.0, 1.0)
	var gust: float = sin((1.0 - wind) * PI) if wind > 0.0 else 0.0
	var cast: float = clampf(float(pose.get("cast", 0.0)), 0.0, 1.0)
	var walk: bool = bool(pose.get("walk", false))
	var step: float = sin(t * 8.0) if walk else 0.0
	var P := func(x: float, y: float) -> Vector2: return Vector2(x * f * r, y * r)
	# tail: curls up behind her
	var sway: float = sin(t * 2.4) * 0.08
	var tail := PackedVector2Array([P.call(-0.3, 0.55), P.call(-0.7, 0.45), P.call(-0.95, 0.1),
		P.call(-0.9 + sway, -0.3), P.call(-0.72 + sway, -0.42)])
	ci.draw_polyline(tail, ink, r * 0.22, true)
	ci.draw_polyline(tail, NEKO_FUR, r * 0.15, true)
	# the cloak behind her: hangs from the shoulders, hem ragged; a gust streams
	# the back of it out and sets the hem flapping
	var back := PackedVector2Array()
	back.append(P.call(0.28, -0.5))
	back.append(P.call(-0.3, -0.52))
	var hem_n := 7
	for i in hem_n + 1:
		var k: float = float(i) / float(hem_n)
		# k 0 = back corner, 1 = front corner
		var x: float = lerpf(-0.6, 0.42, k)
		var y: float = 0.82 + (0.1 if i % 2 == 1 else 0.0)
		var flap: float = sin(t * 14.0 + float(i) * 1.3) * 0.07 * gust + sin(t * 3.0 + float(i)) * 0.02
		x -= gust * (0.55 - 0.45 * k)
		y += flap - gust * (0.3 - 0.25 * k)
		if i == 0:
			# the back edge, out behind her
			back.append(P.call(x - 0.1 * gust, y - 0.5 - 0.2 * gust))
		back.append(P.call(x, y))
	poly(ci, back, NEKO_CLOAK_DARK, 2.0)
	# feet
	ellipse(ci, P.call(-0.14 - 0.08 * step, 0.86), r * 0.15, r * 0.09, NEKO_FUR, 1.6)
	ellipse(ci, P.call(0.2 + 0.08 * step, 0.86), r * 0.15, r * 0.09, NEKO_FUR, 1.6)
	# tunic and belt, between the cloak's edges
	ellipse(ci, P.call(0.04, 0.28), r * 0.33, r * 0.5, NEKO_TUNIC, 2.0)
	ci.draw_line(P.call(-0.27, 0.3), P.call(0.35, 0.22), Color(0.45, 0.28, 0.14), r * 0.12, true)
	ci.draw_rect(Rect2(P.call(0.06, 0.2) - Vector2(r * 0.07, r * 0.06), Vector2(r * 0.14, r * 0.13)), Color(0.95, 0.76, 0.25), true)
	# the near half of the cloak, falling over her back shoulder
	var front := PackedVector2Array([P.call(-0.3, -0.52), P.call(-0.05, -0.48), P.call(-0.12, 0.2),
		P.call(-0.3 - 0.3 * gust, 0.86 - 0.15 * gust), P.call(-0.5 - 0.45 * gust, 0.78 - 0.25 * gust)])
	poly(ci, front, NEKO_CLOAK, 2.0)
	# the paw and sleeve on the staff, then the staff itself
	var tip: Vector2 = neko_staff_tip(r, f)
	var foot_s: Vector2 = P.call(0.6, 0.86)
	var crook: Vector2 = tip + P.call(0.0, 0.2)
	ci.draw_line(foot_s, crook, ink, r * 0.15 + 2.0, true)
	ci.draw_line(foot_s, crook, STAFF_WOOD.darkened(0.15), r * 0.15, true)
	# the crescent cupping the gem
	ci.draw_arc(tip, r * 0.2, PI * 0.15, PI * 0.85, 10, ink, r * 0.12 + 2.0, true)
	ci.draw_arc(tip, r * 0.2, PI * 0.15, PI * 0.85, 10, STAFF_WOOD.darkened(0.15), r * 0.12, true)
	ci.draw_line(tip + Vector2(r * 0.18, -r * 0.02), tip + Vector2(r * 0.24, -r * 0.2), ink, r * 0.08, true)
	ci.draw_line(tip + Vector2(-r * 0.18, -r * 0.02), tip + Vector2(-r * 0.24, -r * 0.2), ink, r * 0.08, true)
	var glow: float = 0.3 + 0.12 * sin(t * 5.0) + 0.5 * cast
	ci.draw_circle(tip, r * (0.22 + 0.2 * cast), Color(gem.r, gem.g, gem.b, glow * 0.5))
	circle(ci, tip, r * 0.11, gem.lightened(0.25 + 0.4 * cast), 1.4)
	var paw: Vector2 = P.call(0.56, -0.08)
	ci.draw_line(P.call(0.2, -0.38), paw, ink, r * 0.24, true)
	ci.draw_line(P.call(0.2, -0.38), paw, NEKO_CLOAK, r * 0.18, true)
	circle(ci, paw, r * 0.11, NEKO_FUR, 1.4)
	# head, collar gem, face
	var head: Vector2 = P.call(0.06, -0.74)
	circle(ci, head, r * 0.36, NEKO_FUR, 2.0)
	circle(ci, P.call(0.06, -0.4), r * 0.085, Color(0.85, 0.15, 0.12), 1.4)
	for side in [-1.0, 1.0]:
		var eye: Vector2 = head + P.call(0.07 + 0.16 * side, 0.03)
		ellipse(ci, eye, r * 0.12, r * 0.1, Color(0.9, 0.97, 0.25), 0.0)
		ci.draw_line(eye + Vector2(0, -r * 0.08), eye + Vector2(0, r * 0.08), Color(0.04, 0.03, 0.04), maxf(1.0, r * 0.05), true)
		# heavy lids slanting in: she is not pleased
		# (the inner corner, toward the nose, droops lowest)
		var y_in: float = -0.01
		var y_out: float = -0.1
		poly(ci, PackedVector2Array([eye + P.call(-0.14, -0.12), eye + P.call(0.14, -0.12),
			eye + P.call(0.14, y_in if side < 0.0 else y_out), eye + P.call(-0.14, y_out if side < 0.0 else y_in)]), NEKO_FUR, 0.0)
	# the hat: wide brim, ears through it, a cone that bends back at the tip
	ellipse(ci, head + P.call(0.0, -0.24), r * 0.6, r * 0.13, NEKO_HAT, 2.0)
	for side in [-1.0, 1.0]:
		var base: Vector2 = head + P.call(0.33 * side, -0.27)
		poly(ci, PackedVector2Array([base + P.call(-0.1, 0.0), base + P.call(0.1, 0.0),
			base + P.call(0.12 * side, -0.24)]), NEKO_FUR, 1.6)
	var droop: float = sin(t * 2.0) * 0.04 - 0.15 * gust
	var cone := PackedVector2Array([head + P.call(-0.26, -0.28), head + P.call(0.24, -0.28),
		head + P.call(0.06, -0.85), head + P.call(-0.3 + droop, -1.12), head + P.call(-0.14, -0.78)])
	poly(ci, cone, NEKO_HAT, 2.0)
	ci.draw_line(head + P.call(-0.24, -0.38), head + P.call(0.21, -0.38), NEKO_CLOAK, r * 0.1, true)
	ci.draw_rect(Rect2(head + P.call(-0.02, -0.38) - Vector2(r * 0.05, r * 0.05), Vector2(r * 0.1, r * 0.1)), Color(0.95, 0.76, 0.25), true)
	ink = keep


const GIL_PLATE := Color(0.16, 0.42, 0.5)
const GIL_PLATE_DARK := Color(0.1, 0.27, 0.34)
const GIL_GOLD := Color(0.95, 0.75, 0.28)
const GIL_SKIN := Color(0.82, 0.6, 0.44)
const GIL_HAIR := Color(0.2, 0.13, 0.1)
const LION := Color(0.9, 0.66, 0.28)
const LION_MANE := Color(0.68, 0.38, 0.14)


## A snake as a tapering body along pts (tail first, head last), in col with a
## pale belly line, head at the end with an eye and a flick of tongue.
static func snake_body(ci: CanvasItem, pts: PackedVector2Array, w: float, col: Color, t: float) -> void:
	var n := pts.size()
	if n < 2:
		return
	for i in n - 1:
		var k: float = float(i) / float(n - 1)
		var ww: float = w * lerpf(0.35, 1.0, k)
		ci.draw_line(pts[i], pts[i + 1], ink, ww + 2.2, true)
	for i in n - 1:
		var k: float = float(i) / float(n - 1)
		var ww: float = w * lerpf(0.35, 1.0, k)
		ci.draw_line(pts[i], pts[i + 1], col, ww, true)
		if i % 2 == 0:
			ci.draw_line(pts[i], pts[i + 1], col.lightened(0.45), ww * 0.3, true)
	var head: Vector2 = pts[n - 1]
	var dir: Vector2 = (pts[n - 1] - pts[n - 2]).normalized()
	var side := dir.orthogonal()
	var tip: Vector2 = head + dir * w * 1.3
	poly(ci, PackedVector2Array([head - dir * w * 0.3 + side * w * 0.75, tip + side * w * 0.3,
		tip - side * w * 0.3, head - dir * w * 0.3 - side * w * 0.75]), col, 1.6)
	ci.draw_circle(head + dir * w * 0.35 + side * w * 0.38, maxf(1.0, w * 0.2), Color(1.0, 0.9, 0.3))
	if sin(t * 9.0) > 0.0:
		ci.draw_line(tip, tip + dir * w * 0.9, Color(0.85, 0.15, 0.2), maxf(1.0, w * 0.15), true)


## Gilgamesh's lash from `from` toward `to` (local), `ext` 0..1 of the way out:
## a wave travels down the body so it whips rather than pokes.
static func snake_lash(ci: CanvasItem, from: Vector2, to: Vector2, ext: float, t: float, w: float,
		col: Color, ink_col: Color = OUTLINE) -> void:
	if ext <= 0.01:
		return
	var keep := ink
	ink = ink_col
	var d: Vector2 = (to - from) * ext
	var side: Vector2 = d.normalized().orthogonal()
	var pts := PackedVector2Array()
	var n := 14
	for i in n + 1:
		var k: float = float(i) / float(n)
		var amp: float = w * 1.8 * sin(k * PI) * (1.2 - ext * 0.5)
		pts.append(from + d * k + side * amp * sin(k * TAU * 1.5 - t * 24.0))
	snake_body(ci, pts, w, col, t)
	ink = keep


## Where Gilgamesh's whip hand is, for the lash.
static func gilgamesh_hand(r: float, facing: float) -> Vector2:
	var f := facing if absf(facing) > 0.01 else 1.0
	return Vector2(0.62 * f * r, -0.05 * r)


## Gilgamesh, from the palace relief: square-cut beard in rows of ringlets,
## curled hair under a gold circlet, in teal plate trimmed in gold with a fur
## collar and a lion's head for the near pauldron. A snake in his team's
## colour is his whip: coiled on his arm at rest, gone from it mid-lash.
## pose: "lashing", "walk".
static func gilgamesh(ci: CanvasItem, r: float, facing: float, t: float, pose: Dictionary = {},
		ink_col: Color = OUTLINE, snake: Color = Color(0.3, 0.6, 0.9)) -> void:
	var keep := ink
	ink = ink_col
	var f := facing if absf(facing) > 0.01 else 1.0
	var walk: bool = bool(pose.get("walk", false))
	var lashing: bool = bool(pose.get("lashing", false))
	var g: float = sin(t * 8.0) if walk else 0.0
	var P := func(x: float, y: float) -> Vector2: return Vector2(x * f * r, y * r)
	# cape
	poly(ci, PackedVector2Array([P.call(0.2, -0.55), P.call(-0.42, -0.55), P.call(-0.72 - 0.05 * g, 0.78),
		P.call(-0.2, 0.86), P.call(0.1, 0.5)]), Color(0.42, 0.12, 0.14), 2.0)
	# legs: plated greaves
	for s in [-1.0, 1.0]:
		var hip: Vector2 = P.call(0.08 * s - 0.02, 0.35)
		var foot: Vector2 = P.call(0.1 * s + 0.12 * g * s, 0.9)
		ci.draw_line(hip, foot, ink, r * 0.26, true)
		ci.draw_line(hip, foot, GIL_PLATE_DARK if s < 0.0 else GIL_PLATE, r * 0.2, true)
		ellipse(ci, foot + P.call(0.06, 0.02), r * 0.15, r * 0.08, Color(0.3, 0.2, 0.14), 1.4)
	# plated skirt with a gold hem
	poly(ci, PackedVector2Array([P.call(-0.36, 0.0), P.call(0.36, 0.0), P.call(0.42, 0.5), P.call(-0.42, 0.5)]),
		GIL_PLATE_DARK, 2.0)
	ci.draw_line(P.call(-0.42, 0.48), P.call(0.42, 0.48), GIL_GOLD, r * 0.07, true)
	ci.draw_line(P.call(0.0, 0.02), P.call(0.0, 0.48), GIL_PLATE, r * 0.05, true)
	# far pauldron
	circle(ci, P.call(-0.36, -0.42), r * 0.2, GIL_PLATE_DARK, 1.8)
	# breastplate: gold trim, red gem, a chain across
	poly(ci, PackedVector2Array([P.call(-0.38, -0.5), P.call(0.38, -0.5), P.call(0.32, 0.04), P.call(-0.32, 0.04)]),
		GIL_PLATE, 2.0)
	ci.draw_line(P.call(-0.3, -0.18), P.call(0.3, -0.18), GIL_GOLD, r * 0.05, true)
	circle(ci, P.call(0.0, -0.28), r * 0.08, Color(0.85, 0.12, 0.12), 1.2)
	ci.draw_line(P.call(-0.3, -0.48), P.call(0.25, -0.05), GIL_GOLD.darkened(0.2), r * 0.04, true)
	# fur collar
	ellipse(ci, P.call(0.0, -0.52), r * 0.36, r * 0.11, Color(0.86, 0.8, 0.68), 1.6)
	# the lion's head pauldron on the near shoulder, looking forward; drawn
	# before the head so the beard falls over its mane
	var lion: Vector2 = P.call(0.44, -0.34)
	for i in 10:
		var a: float = TAU * float(i) / 10.0
		ci.draw_circle(lion + Vector2(cos(a), sin(a)) * r * 0.17, r * 0.09, LION_MANE)
	circle(ci, lion, r * 0.17, LION_MANE, 1.6)
	circle(ci, lion + P.call(0.03, 0.01), r * 0.12, LION, 1.4)
	ci.draw_circle(lion + P.call(0.07, 0.05), r * 0.05, Color(0.98, 0.84, 0.6))
	ci.draw_circle(lion + P.call(0.1, 0.02), maxf(1.0, r * 0.028), Color(0.15, 0.08, 0.05))
	ci.draw_circle(lion + P.call(0.04, -0.04), maxf(1.0, r * 0.026), Color(0.15, 0.08, 0.05))
	ci.draw_line(lion + P.call(0.05, 0.1), lion + P.call(0.12, 0.09), Color(0.5, 0.12, 0.1), maxf(1.0, r * 0.035), true)
	# head: curled hair, then the face, then the square beard in ringlet rows
	var head: Vector2 = P.call(0.02, -0.86)
	circle(ci, head + P.call(-0.06, -0.02), r * 0.3, GIL_HAIR, 1.8)
	ellipse(ci, head + P.call(0.04, 0.0), r * 0.2, r * 0.23, GIL_SKIN, 1.6)
	var beard := PackedVector2Array([head + P.call(-0.14, 0.06), head + P.call(0.22, 0.06),
		head + P.call(0.2, 0.42), head + P.call(-0.12, 0.42)])
	poly(ci, beard, GIL_HAIR, 1.6)
	for row in 4:
		var y: float = 0.13 + 0.08 * float(row)
		ci.draw_line(head + P.call(-0.11, y), head + P.call(0.19, y), GIL_HAIR.lightened(0.25), maxf(1.0, r * 0.03), true)
	for s in [-1.0, 1.0]:
		ci.draw_circle(head + P.call(0.04 + 0.27 * s, 0.1), r * 0.08, GIL_HAIR.lightened(0.12))
	ci.draw_circle(head + P.call(0.1, -0.03), maxf(1.0, r * 0.035), Color(0.08, 0.05, 0.04))
	ci.draw_line(head + P.call(0.03, -0.09), head + P.call(0.16, -0.09), GIL_HAIR, maxf(1.0, r * 0.04), true)
	ci.draw_line(head + P.call(-0.2, -0.17), head + P.call(0.22, -0.17), GIL_GOLD, r * 0.07, true)
	# near arm and whip hand
	var hand: Vector2 = gilgamesh_hand(r, f)
	# the arm comes out from under the lion
	var elbow: Vector2 = lion + P.call(0.04, 0.14)
	ci.draw_line(elbow, hand, ink, r * 0.24, true)
	ci.draw_line(elbow, hand, GIL_PLATE, r * 0.18, true)
	ci.draw_line(hand + P.call(-0.12, -0.1), hand + P.call(-0.03, -0.02), GIL_GOLD, r * 0.18, true)
	circle(ci, hand, r * 0.09, GIL_SKIN, 1.4)
	if not lashing:
		# the snake at rest: hangs from his fist, loops, and lifts its head
		var sw: float = sin(t * 2.5) * 0.06
		var pts := PackedVector2Array([hand + P.call(-0.05, -0.05), hand + P.call(0.05, 0.2),
			hand + P.call(0.2, 0.45), hand + P.call(0.08, 0.68), hand + P.call(0.28, 0.8),
			hand + P.call(0.42 + sw, 0.6), hand + P.call(0.46 + sw, 0.38)])
		snake_body(ci, pts, r * 0.15, snake, t)
	ink = keep


## The card / deploy-preview picture of the pair, centred on c: Gilgamesh on
## the left facing in, Enkidu on the right facing him. Sets the transform itself
## (absolute), so pass the centre in canvas coordinates.
static func gil_pair(ci: CanvasItem, c: Vector2, r: float, t: float = 0.0) -> void:
	ci.draw_set_transform(c + Vector2(-r * 0.6, 0.0), 0.0, Vector2.ONE)
	gilgamesh(ci, r, 1.0, t)
	ci.draw_set_transform(c + Vector2(r * 0.65, r * 0.05), 0.0, Vector2.ONE)
	enkidu(ci, r * 0.95, -1.0, t)
	ci.draw_set_transform(c, 0.0, Vector2.ONE)


const ENK_SKIN := Color(0.76, 0.55, 0.38)
const ENK_FUR := Color(0.45, 0.3, 0.18)
const ENK_HORN := Color(0.93, 0.88, 0.74)
const BRONZE := Color(0.82, 0.55, 0.25)


## Enkidu's spear from a (butt) to b (point).
static func enkidu_spear(ci: CanvasItem, a: Vector2, b: Vector2, w: float) -> void:
	var d := b - a
	if d.length() < 0.5:
		return
	var n := d.normalized()
	var s := n.orthogonal()
	ci.draw_line(a, b - n * w * 2.5, ink, w + 2.2, true)
	ci.draw_line(a, b - n * w * 2.5, STAFF_WOOD, w, true)
	poly(ci, PackedVector2Array([b, b - n * w * 3.2 + s * w * 1.1, b - n * w * 2.4, b - n * w * 3.2 - s * w * 1.1]),
		BRONZE, 1.2)


## Enkidu, from the cylinder seal: a bull-man with a human chest and bearded
## face, curved horns and bull's ears, shaggy bull legs on hooves and a tufted
## tail. pose: "spear" (in hand; otherwise a short bronze sword), "walk",
## "strike" 1..0 the thrust after a hit.
static func enkidu(ci: CanvasItem, r: float, facing: float, t: float, pose: Dictionary = {},
		ink_col: Color = OUTLINE) -> void:
	var keep := ink
	ink = ink_col
	var f := facing if absf(facing) > 0.01 else 1.0
	var walk: bool = bool(pose.get("walk", false))
	var has_spear: bool = bool(pose.get("spear", true))
	var strike: float = clampf(float(pose.get("strike", 0.0)), 0.0, 1.0)
	var g: float = sin(t * 9.0) if walk else 0.0
	var P := func(x: float, y: float) -> Vector2: return Vector2(x * f * r, y * r)
	# tail with a tuft
	var tw: float = sin(t * 3.0) * 0.08
	var tail := PackedVector2Array([P.call(-0.25, 0.25), P.call(-0.6, 0.35), P.call(-0.72 + tw, 0.65)])
	ci.draw_polyline(tail, ink, r * 0.09 + 2.0, true)
	ci.draw_polyline(tail, ENK_FUR, r * 0.09, true)
	circle(ci, P.call(-0.74 + tw, 0.72), r * 0.09, ENK_FUR.darkened(0.3), 1.2)
	# bull legs: thigh back, hock, cannon down to a hoof
	for s in [-1.0, 1.0]:
		var hip: Vector2 = P.call(-0.04 + 0.1 * s, 0.25)
		var hock: Vector2 = P.call(-0.14 + 0.1 * s - 0.1 * g * s, 0.6)
		var hoof: Vector2 = P.call(0.0 + 0.1 * s + 0.12 * g * s, 0.88)
		var c: Color = ENK_FUR.darkened(0.2) if s < 0.0 else ENK_FUR
		ci.draw_line(hip, hock, ink, r * 0.3, true)
		ci.draw_line(hip, hock, c, r * 0.24, true)
		ci.draw_line(hock, hoof, ink, r * 0.18, true)
		ci.draw_line(hock, hoof, c, r * 0.13, true)
		poly(ci, PackedVector2Array([hoof + P.call(-0.08, -0.03), hoof + P.call(0.1, -0.03),
			hoof + P.call(0.12, 0.06), hoof + P.call(-0.08, 0.06)]), Color(0.18, 0.13, 0.1), 1.2)
	# shaggy haunches and a loincloth
	ellipse(ci, P.call(-0.02, 0.22), r * 0.32, r * 0.2, ENK_FUR, 2.0)
	poly(ci, PackedVector2Array([P.call(-0.2, 0.08), P.call(0.24, 0.08), P.call(0.16, 0.38), P.call(-0.1, 0.38)]),
		Color(0.86, 0.8, 0.6), 1.4)
	# far arm
	ci.draw_line(P.call(-0.2, -0.45), P.call(-0.3, -0.05), ink, r * 0.2, true)
	ci.draw_line(P.call(-0.2, -0.45), P.call(-0.3, -0.05), ENK_SKIN.darkened(0.2), r * 0.15, true)
	# bare torso
	ellipse(ci, P.call(0.02, -0.25), r * 0.3, r * 0.34, ENK_SKIN, 2.0)
	ci.draw_line(P.call(0.0, -0.4), P.call(0.04, -0.1), ENK_SKIN.darkened(0.18), maxf(1.0, r * 0.03), true)
	# head: wild hair, horns, bull ears, face, long beard
	var head: Vector2 = P.call(0.08, -0.72)
	circle(ci, head + P.call(-0.05, -0.03), r * 0.25, GIL_HAIR.lightened(0.08), 1.8)
	for s in [-1.0, 1.0]:
		var base: Vector2 = head + P.call(0.02 + 0.17 * s, -0.17)
		var horn := PackedVector2Array([base, base + P.call(0.16 * s, -0.12), base + P.call(0.2 * s, -0.3)])
		ci.draw_polyline(horn, ink, r * 0.11 + 2.0, true)
		ci.draw_polyline(horn, ENK_HORN, r * 0.11, true)
		ellipse(ci, head + P.call(0.04 + 0.25 * s, -0.04), r * 0.1, r * 0.05, ENK_SKIN.darkened(0.1), 1.2)
	ellipse(ci, head + P.call(0.05, 0.0), r * 0.17, r * 0.2, ENK_SKIN, 1.6)
	poly(ci, PackedVector2Array([head + P.call(-0.1, 0.08), head + P.call(0.2, 0.08), head + P.call(0.12, 0.42),
		head + P.call(0.02, 0.46), head + P.call(-0.06, 0.4)]), GIL_HAIR.lightened(0.08), 1.6)
	ci.draw_circle(head + P.call(0.1, -0.03), maxf(1.0, r * 0.035), Color(0.08, 0.05, 0.04))
	ci.draw_line(head + P.call(0.02, -0.1), head + P.call(0.16, -0.08), GIL_HAIR, maxf(1.0, r * 0.04), true)
	# near arm and weapon, thrusting forward on a strike
	var push: float = strike * 0.25
	var shoulder: Vector2 = P.call(0.2, -0.42)
	var hand: Vector2 = P.call(0.5 + push, -0.12)
	ci.draw_line(shoulder, hand, ink, r * 0.22, true)
	ci.draw_line(shoulder, hand, ENK_SKIN, r * 0.17, true)
	if has_spear:
		var along := Vector2(f * 0.94, -0.34).normalized()
		enkidu_spear(ci, hand - along * r * 1.1, hand + along * r * 1.3, maxf(1.6, r * 0.09))
	else:
		# the short sword: a bronze leaf blade, point forward
		var sd := Vector2(f * 0.9, -0.44).normalized()
		ci.draw_line(hand - sd * r * 0.12, hand + sd * r * 0.08, Color(0.3, 0.2, 0.12), r * 0.1, true)
		poly(ci, PackedVector2Array([hand + sd * r * 0.08 + sd.orthogonal() * r * 0.08, hand + sd * r * 0.62,
			hand + sd * r * 0.08 - sd.orthogonal() * r * 0.08]), BRONZE.lightened(0.15), 1.2)
	circle(ci, hand, r * 0.09, ENK_SKIN, 1.3)
	ink = keep


## The dart frog's stripes: the owner's colour pushed brighter and a little
## more saturated, the way the real frog's gold glows against the black.
static func frog_stripe(team_col: Color) -> Color:
	return Color.from_hsv(team_col.h, clampf(team_col.s * 1.15, 0.0, 1.0), clampf(team_col.v * 1.5 + 0.18, 0.0, 1.0))


## A poison dart frog, side view: glossy black body, stripes in `stripe` from
## the snout over the eye and down the flank, blue legs netted with black.
## air 0..1: 0 sitting with the legs folded, 1 fully stretched out mid-leap.
static func dart_frog(ci: CanvasItem, r: float, facing: float, t: float, air: float = 0.0,
		ink_col: Color = OUTLINE, stripe: Color = Color(1.0, 0.75, 0.15)) -> void:
	var keep := ink
	ink = ink_col
	var f := facing if absf(facing) > 0.01 else 1.0
	var a: float = clampf(air, 0.0, 1.0)
	var P := func(x: float, y: float) -> Vector2: return Vector2(x * f * r, y * r)
	var black := Color(0.07, 0.07, 0.09)
	var leg := Color(0.36, 0.66, 0.96)
	var breathe: float = sin(t * 3.0) * 0.02 * (1.0 - a)
	# far legs (darker), then the body, then the near legs over it
	var hip_far: Vector2 = P.call(-0.38, 0.12)
	var foot_far: Vector2 = P.call(lerpf(-0.2, -1.05, a), lerpf(0.45, 0.28, a))
	ci.draw_line(hip_far, foot_far, ink, r * 0.22, true)
	ci.draw_line(hip_far, foot_far, leg.darkened(0.3), r * 0.16, true)
	ci.draw_line(P.call(0.3, 0.2), P.call(lerpf(0.38, 0.55, a), lerpf(0.47, 0.35, a)), leg.darkened(0.3), r * 0.12, true)
	var body := PackedVector2Array()
	var shape := [[0.68, -0.02], [0.58, -0.2], [0.32, -0.36], [-0.05, -0.42 - breathe], [-0.4, -0.32],
		[-0.62, -0.08], [-0.58, 0.18], [-0.25, 0.36], [0.2, 0.36], [0.55, 0.18]]
	for pt in shape:
		body.append(P.call(float(pt[0]), float(pt[1]) + a * 0.04))
	poly(ci, body, black, 2.0)
	# the stripes: one from the snout over the eye along the back, one down the flank
	var top := PackedVector2Array([P.call(0.64, -0.08), P.call(0.42, -0.27), P.call(0.05, -0.34),
		P.call(-0.3, -0.27), P.call(-0.52, -0.1)])
	ci.draw_polyline(top, stripe, r * 0.13, true)
	var flank := PackedVector2Array([P.call(0.5, 0.1), P.call(0.15, 0.06), P.call(-0.2, 0.1), P.call(-0.42, 0.04)])
	ci.draw_polyline(flank, stripe, r * 0.09, true)
	ci.draw_circle(P.call(-0.05, -0.2), r * 0.06, black)
	# gloss along the back
	ci.draw_line(P.call(-0.25, -0.36), P.call(0.1, -0.4), Color(1, 1, 1, 0.45), r * 0.05, true)
	# near hind leg: a folded thigh at rest, kicked straight back in the air
	var hip: Vector2 = P.call(-0.36, 0.18)
	var knee: Vector2 = P.call(lerpf(-0.05, -0.75, a), lerpf(0.3, 0.32, a))
	var foot: Vector2 = P.call(lerpf(-0.42, -1.2, a), lerpf(0.46, 0.4, a))
	for seg in [[hip, knee, 0.26], [knee, foot, 0.18]]:
		ci.draw_line(seg[0], seg[1], ink, r * float(seg[2]) + 2.0, true)
		ci.draw_line(seg[0], seg[1], leg, r * float(seg[2]), true)
		for k in 2:
			ci.draw_circle((seg[0] as Vector2).lerp(seg[1], 0.3 + 0.4 * float(k)), r * 0.05, black)
	for k in 3:
		ci.draw_circle(foot + P.call(0.1 * float(k) - 0.1, 0.03), r * 0.045, leg.lightened(0.3))
	# near front leg and its toe pads
	var sh: Vector2 = P.call(0.35, 0.22)
	var hand: Vector2 = P.call(lerpf(0.45, 0.7, a), lerpf(0.5, 0.36, a))
	ci.draw_line(sh, hand, ink, r * 0.15 + 2.0, true)
	ci.draw_line(sh, hand, leg, r * 0.15, true)
	ci.draw_circle(sh.lerp(hand, 0.5), r * 0.045, black)
	for k in 3:
		ci.draw_circle(hand + P.call(0.08 * float(k) - 0.04, 0.02), r * 0.045, leg.lightened(0.3))
	# the big wet eye
	var eye: Vector2 = P.call(0.4, -0.2)
	circle(ci, eye, r * 0.15, black, 1.4)
	ci.draw_circle(eye + P.call(0.05, -0.05), r * 0.045, Color(1, 1, 1, 0.85))
	ink = keep


const SPARTAN_BODY := Color(0.07, 0.07, 0.08)
const SPARTAN_HELM := Color(0.62, 0.64, 0.68)
const SPARTAN_BRONZE := Color(0.8, 0.56, 0.26)
const SPEAR_WOOD := Color(0.5, 0.34, 0.18)
const SPEAR_TIP := Color(0.8, 0.82, 0.86)


## A Phalanx spartan, side view: a black stick figure in a grey helmet with a
## horsehair crest in `crest` (the team colour), a long spear held level at the
## shoulder, and a round bronze shield rimmed in the crest colour.
## pose: shield 0 broken (dagger drawn) / 1 lowered at his side / 2 raised in
## front; dent 0..1 how battered it is; poke 0..1 the spear thrust; stab 0..1
## the dagger thrust; walk.
static func spartan(ci: CanvasItem, r: float, facing: float, t: float, pose: Dictionary = {},
		ink_col: Color = OUTLINE, crest: Color = Color(0.78, 0.24, 0.2)) -> void:
	var keep := ink
	ink = ink_col
	var f := facing if absf(facing) > 0.01 else 1.0
	var P := func(x: float, y: float) -> Vector2: return Vector2(x * f * r, y * r)
	var shield := int(pose.get("shield", 1))
	var poke: float = float(pose.get("poke", 0.0))
	var stab: float = float(pose.get("stab", 0.0))
	var stride: float = sin(t * 9.0) * 0.22 if bool(pose.get("walk", false)) else 0.0
	var Stick := func(a: Vector2, b: Vector2, w: float) -> void:
		ci.draw_line(a, b, ink, w + 2.0, true)
		ci.draw_line(a, b, SPARTAN_BODY, w, true)
	var hip: Vector2 = P.call(0.0, 0.2)
	# far leg, then the spear (it passes behind the body and the shield)
	Stick.call(hip, P.call(-0.22 + stride, 0.95), r * 0.11)
	var thrust: float = sin(poke * PI) * 0.7
	var butt: Vector2 = P.call(-1.0 + thrust, -0.3)
	var head_at: Vector2 = P.call(1.45 + thrust, -0.36)
	ci.draw_line(butt, head_at, ink, r * 0.1 + 2.0, true)
	ci.draw_line(butt, head_at, SPEAR_WOOD, r * 0.1, true)
	var tip_dir := (head_at - butt).normalized()
	var tip_side := tip_dir.orthogonal() * r * 0.11
	poly(ci, PackedVector2Array([head_at - tip_side, head_at + tip_dir * r * 0.4, head_at + tip_side]), SPEAR_TIP, 1.2)
	# body
	var neck: Vector2 = P.call(0.0, -0.42)
	Stick.call(neck, hip, r * 0.13)
	Stick.call(hip, P.call(0.22 - stride, 0.95), r * 0.11)
	# head under the helmet: a dome with a cheek guard down the face, the eye slot
	var hc: Vector2 = P.call(0.03, -0.72)
	circle(ci, hc, r * 0.27, SPARTAN_BODY, 1.6)
	var helm := PackedVector2Array()
	for i in 9:
		var a: float = lerpf(PI * 1.05, PI * 2.0, float(i) / 8.0)
		helm.append(hc + Vector2(cos(a) * f, sin(a)) * r * 0.31)
	helm.append(hc + P.call(0.31, 0.1))
	helm.append(hc + P.call(0.2, 0.28))
	helm.append(hc + P.call(0.08, 0.06))
	helm.append(hc + P.call(-0.3, 0.06))
	poly(ci, helm, SPARTAN_HELM, 1.6)
	ci.draw_line(hc + P.call(0.08, -0.04), hc + P.call(0.28, -0.04), SPARTAN_BODY, r * 0.06, true)
	# the crest: front to back over the dome
	var plume := PackedVector2Array()
	for i in 9:
		var a: float = lerpf(PI * 1.85, PI * 1.1, float(i) / 8.0)
		plume.append(hc + Vector2(cos(a) * f, sin(a)) * r * 0.42 + P.call(-0.04, -0.04))
	ci.draw_polyline(plume, ink, r * 0.2 + 2.0, true)
	ci.draw_polyline(plume, crest, r * 0.2, true)
	ci.draw_polyline(plume, crest.lightened(0.25), r * 0.06, true)
	# arms to the spear: one forward, one back
	var sh: Vector2 = P.call(0.0, -0.36)
	Stick.call(sh, P.call(0.4 + thrust, -0.3), r * 0.09)
	if shield != 0:
		Stick.call(sh, P.call(-0.3 + thrust, -0.3), r * 0.09)
	# shield / dagger
	var dent: float = clampf(float(pose.get("dent", 0.0)), 0.0, 1.0)
	if shield == 2:
		var sc: Vector2 = P.call(0.42, -0.12)
		circle(ci, sc, r * 0.56, crest, 2.0)
		circle(ci, sc, r * 0.44, SPARTAN_BRONZE, 0.0)
		ci.draw_arc(sc, r * 0.24, 0.0, TAU, 20, SPARTAN_BRONZE.darkened(0.25), r * 0.05, true)
		ci.draw_circle(sc + Vector2(-r * 0.12, -r * 0.14), r * 0.09, Color(1, 1, 1, 0.35))
		_shield_dents(ci, sc, r * 0.44, dent)
	elif shield == 1:
		# at his side, edge on
		var sc2: Vector2 = P.call(0.08, 0.05)
		ellipse(ci, sc2, r * 0.2, r * 0.5, crest, 2.0)
		ellipse(ci, sc2, r * 0.13, r * 0.4, SPARTAN_BRONZE, 0.0)
		_shield_dents(ci, sc2, r * 0.3, dent)
	else:
		# shield gone: a dagger in the other hand, thrust out on the stab
		var grip: Vector2 = P.call(0.32 + 0.5 * sin(stab * PI), 0.0 - 0.1 * sin(stab * PI))
		Stick.call(sh, grip, r * 0.09)
		var blade: Vector2 = grip + P.call(0.38, -0.04)
		ci.draw_line(grip, blade, ink, r * 0.1 + 1.6, true)
		ci.draw_line(grip, blade, SPEAR_TIP, r * 0.1, true)
		ci.draw_line(grip + P.call(0.0, -0.1), grip + P.call(0.0, 0.1), SPARTAN_BRONZE, r * 0.06, true)
	ink = keep


static func _shield_dents(ci: CanvasItem, c: Vector2, r: float, dent: float) -> void:
	# cracks run in from the rim as the shield's own HP goes
	var n := int(ceilf(dent * 4.0))
	for i in n:
		var a: float = 0.9 + float(i) * 1.7
		var o: Vector2 = c + Vector2(cos(a), sin(a)) * r
		var m: Vector2 = c + Vector2(cos(a + 0.3), sin(a + 0.3)) * r * 0.55
		ci.draw_polyline(PackedVector2Array([o, m, m + Vector2(cos(a - 0.6), sin(a - 0.6)) * r * 0.25]),
			Color(0.2, 0.12, 0.06, 0.85), 1.4, true)


## A grey wolf, side view, running low: long body, bushy tail, pointed ears and
## a long muzzle. bite 0..1 opens the jaws; run moves the legs.
static func wolf(ci: CanvasItem, r: float, facing: float, t: float, pose: Dictionary = {},
		ink_col: Color = OUTLINE) -> void:
	var keep := ink
	ink = ink_col
	var f := facing if absf(facing) > 0.01 else 1.0
	var P := func(x: float, y: float) -> Vector2: return Vector2(x * f * r, y * r)
	var fur := Color(0.58, 0.6, 0.65)
	var back := Color(0.38, 0.39, 0.44)
	var belly := Color(0.84, 0.84, 0.86)
	var run: bool = bool(pose.get("run", false))
	var bite: float = clampf(float(pose.get("bite", 0.0)), 0.0, 1.0)
	var g: float = sin(t * (14.0 if run else 3.0)) * (0.28 if run else 0.04)
	var Leg := func(a: Vector2, b: Vector2, col: Color) -> void:
		ci.draw_line(a, b, ink, r * 0.15 + 2.0, true)
		ci.draw_line(a, b, col, r * 0.15, true)
	# far legs
	Leg.call(P.call(-0.5, 0.1), P.call(-0.55 - g, 0.62), back)
	Leg.call(P.call(0.45, 0.1), P.call(0.5 + g, 0.62), back)
	# tail: a bushy plume streaming back
	var lift: float = 0.1 + 0.08 * sin(t * 5.0)
	poly(ci, PackedVector2Array([P.call(-0.62, -0.18), P.call(-1.05, -0.3 - lift), P.call(-1.4, -0.12 - lift),
		P.call(-1.1, 0.02), P.call(-0.65, 0.06)]), fur, 1.8)
	ci.draw_line(P.call(-1.1, -0.2 - lift), P.call(-1.38, -0.12 - lift), belly, r * 0.08, true)
	# body
	var body := PackedVector2Array([P.call(0.62, -0.32), P.call(0.2, -0.38), P.call(-0.3, -0.34), P.call(-0.7, -0.18),
		P.call(-0.72, 0.1), P.call(-0.3, 0.26), P.call(0.25, 0.26), P.call(0.66, 0.08)])
	poly(ci, body, fur, 2.0)
	ci.draw_colored_polygon(PackedVector2Array([P.call(0.5, -0.34), P.call(0.1, -0.38), P.call(-0.45, -0.3),
		P.call(-0.3, -0.18), P.call(0.25, -0.22)]), back)
	ci.draw_colored_polygon(PackedVector2Array([P.call(0.4, 0.14), P.call(-0.2, 0.2), P.call(0.2, 0.24)]), belly)
	# near legs
	Leg.call(P.call(-0.48, 0.12), P.call(-0.5 + g, 0.66), fur)
	Leg.call(P.call(0.42, 0.12), P.call(0.46 - g, 0.66), fur)
	# head: skull, a long muzzle with the jaw dropping on the bite, ears up
	var hc: Vector2 = P.call(0.78, -0.42)
	var jaw := bite * 0.22
	poly(ci, PackedVector2Array([hc + P.call(0.12, 0.02), hc + P.call(0.6, 0.12), hc + P.call(0.6, 0.2 + jaw), hc + P.call(0.12, 0.24 + jaw)]), belly, 1.6)
	poly(ci, PackedVector2Array([hc + P.call(-0.24, -0.16), hc + P.call(0.08, -0.24), hc + P.call(0.62, 0.02),
		hc + P.call(0.62, 0.14), hc + P.call(0.1, 0.18), hc + P.call(-0.24, 0.14)]), fur, 1.8)
	if bite > 0.05:
		ci.draw_line(hc + P.call(0.3, 0.16), hc + P.call(0.56, 0.16 + jaw * 0.5), Color(0.6, 0.12, 0.14), r * 0.06, true)
	ci.draw_circle(hc + P.call(0.62, 0.06), r * 0.06, Color(0.08, 0.08, 0.1))
	for k in [-0.18, 0.0]:
		poly(ci, PackedVector2Array([hc + P.call(k - 0.06, -0.16), hc + P.call(k + 0.02, -0.5), hc + P.call(k + 0.12, -0.16)]), back, 1.4)
	ci.draw_circle(hc + P.call(0.2, -0.06), r * 0.075, Color(0.98, 0.8, 0.25))
	ci.draw_circle(hc + P.call(0.22, -0.06), r * 0.035, Color(0.08, 0.08, 0.1))
	ink = keep


## A meerkat up on its hind legs: tan, tall and thin, dark eye patches, dark
## tail tip. run tips it forward and pumps the legs.
static func meerkat(ci: CanvasItem, r: float, facing: float, t: float, run: bool = false,
		ink_col: Color = OUTLINE) -> void:
	var keep := ink
	ink = ink_col
	var f := facing if absf(facing) > 0.01 else 1.0
	var P := func(x: float, y: float) -> Vector2: return Vector2(x * f * r, y * r)
	var fur := Color(0.86, 0.7, 0.46)
	var pale := Color(0.96, 0.88, 0.7)
	var dark := Color(0.25, 0.18, 0.12)
	var lean: float = 0.35 if run else 0.0
	var g: float = sin(t * 16.0) * 0.2 if run else 0.0
	var Q := func(x: float, y: float) -> Vector2: return P.call(x + lean * (-y) * 0.5, y)
	# tail curling down behind
	var tail := PackedVector2Array([Q.call(-0.25, 0.55), Q.call(-0.55, 0.75), Q.call(-0.85, 0.7), Q.call(-1.0, 0.5)])
	ci.draw_polyline(tail, ink, r * 0.14 + 2.0, true)
	ci.draw_polyline(tail, fur, r * 0.14, true)
	ci.draw_line(tail[2], tail[3], dark, r * 0.14, true)
	# legs
	for s in [-1.0, 1.0]:
		var foot: Vector2 = P.call(0.1 * s + g * s, 1.0)
		ci.draw_line(Q.call(0.05 * s, 0.6), foot, ink, r * 0.14 + 2.0, true)
		ci.draw_line(Q.call(0.05 * s, 0.6), foot, fur.darkened(0.15), r * 0.14, true)
	# body
	var body := PackedVector2Array()
	for i in 16:
		var a := TAU * float(i) / 16.0
		body.append(Q.call(cos(a) * 0.36, 0.15 + sin(a) * 0.62))
	poly(ci, body, fur, 2.0)
	var bel := PackedVector2Array()
	for i in 12:
		var a := TAU * float(i) / 12.0
		bel.append(Q.call(0.12 + cos(a) * 0.17, 0.22 + sin(a) * 0.45))
	ci.draw_colored_polygon(bel, pale)
	# little arms held in front
	ci.draw_line(Q.call(0.18, -0.2), Q.call(0.36, 0.02), ink, r * 0.12 + 2.0, true)
	ci.draw_line(Q.call(0.18, -0.2), Q.call(0.36, 0.02), fur.darkened(0.1), r * 0.12, true)
	# head: round, a pointed snout, the dark eye patch, a small ear
	var hc: Vector2 = Q.call(0.08, -0.62)
	circle(ci, hc, r * 0.3, fur, 1.8)
	poly(ci, PackedVector2Array([hc + P.call(0.18, -0.12), hc + P.call(0.52, 0.06), hc + P.call(0.18, 0.16)]), pale, 1.4)
	ci.draw_circle(hc + P.call(0.5, 0.06), r * 0.06, dark)
	ellipse(ci, hc + P.call(0.12, -0.04), r * 0.1, r * 0.08, dark, 0.0)
	ci.draw_circle(hc + P.call(0.14, -0.05), r * 0.035, Color(1, 1, 1, 0.8))
	ci.draw_circle(hc + P.call(-0.16, -0.18), r * 0.08, dark)
	ink = keep


## The Rodent Gang, side view on all fours: the rat (brown, long bare tail,
## small ears, pointed snout) or, with `mouse`, a smaller grey mouse with big
## round pink ears. The legs patter on the clock t.
static func rodent(ci: CanvasItem, r: float, facing: float, t: float, mouse: bool = false,
		ink_col: Color = OUTLINE) -> void:
	var keep := ink
	ink = ink_col
	var f := facing if absf(facing) > 0.01 else 1.0
	var P := func(x: float, y: float) -> Vector2: return Vector2(x * f * r, y * r)
	var fur := Color(0.66, 0.66, 0.7) if mouse else Color(0.55, 0.4, 0.28)
	var belly := Color(0.86, 0.86, 0.88) if mouse else Color(0.78, 0.66, 0.52)
	var pink := Color(0.95, 0.68, 0.7)
	var dark := Color(0.12, 0.1, 0.1)
	var step := sin(t * 14.0) * 0.12
	# the tail: a long bare curve behind (longer on the rat)
	var tl := 1.35 if not mouse else 1.0
	var tail := PackedVector2Array([P.call(-0.62, 0.2), P.call(-0.62 - 0.35 * tl, 0.32),
		P.call(-0.62 - 0.7 * tl, 0.18 + step * 0.5), P.call(-0.62 - 0.95 * tl, -0.1)])
	ci.draw_polyline(tail, ink, r * 0.09 + 3.0, true)
	ci.draw_polyline(tail, pink.darkened(0.08), r * 0.09, true)
	# legs, two pairs pattering
	for leg in [[-0.38, step], [0.3, -step]]:
		var hip: Vector2 = P.call(float(leg[0]), 0.25)
		var foot: Vector2 = P.call(float(leg[0]) + float(leg[1]), 0.6)
		ci.draw_line(hip, foot, ink, r * 0.12 + 3.0, true)
		ci.draw_line(hip, foot, fur.darkened(0.15), r * 0.12, true)
		ci.draw_line(foot, foot + P.call(0.1, 0.0), pink, maxf(1.0, r * 0.07), true)
	# body: a low teardrop, belly paler
	var body := PackedVector2Array()
	for i in 18:
		var a := TAU * float(i) / 18.0
		body.append(P.call(-0.1 + cos(a) * 0.6, 0.1 + sin(a) * 0.36))
	poly(ci, body, fur)
	var bel := PackedVector2Array()
	for i in 12:
		var a := PI * float(i) / 11.0
		bel.append(P.call(-0.1 + cos(a) * 0.45, 0.2 + sin(a) * 0.22))
	ci.draw_colored_polygon(bel, belly)
	# head: forward and a little up, the snout to a pink nose
	var hc: Vector2 = P.call(0.5, -0.06)
	poly(ci, PackedVector2Array([hc + P.call(-0.2, -0.24), hc + P.call(0.12, -0.2), hc + P.call(0.46, 0.08),
		hc + P.call(0.1, 0.24), hc + P.call(-0.24, 0.18)]), fur)
	ci.draw_circle(hc + P.call(0.46, 0.08), r * 0.07, pink)
	# whiskers
	for wy in [-0.02, 0.1]:
		ci.draw_line(hc + P.call(0.38, 0.08), hc + P.call(0.62, float(wy)), Color(dark.r, dark.g, dark.b, 0.5),
			maxf(1.0, r * 0.03), true)
	# ear: big and round on the mouse, small on the rat
	var er := r * (0.24 if mouse else 0.13)
	var ec: Vector2 = hc + P.call(-0.12, -0.28 - (0.1 if mouse else 0.0))
	circle(ci, ec, er, fur)
	ci.draw_circle(ec, er * 0.6, pink)
	# eye
	ci.draw_circle(hc + P.call(0.12, -0.06), r * 0.06, dark)
	ci.draw_circle(hc + P.call(0.13, -0.08), r * 0.022, Color(1, 1, 1, 0.8))
	ink = keep


## The Azure Drake, side view: a classic western fire-breather, small and blue.
## Bat wings, back spines, swept horns, a spade-tipped tail.
## pose: fly (wings spread and flapping), tuck 0..1 (the dive: wings folded
## back along the body, neck stretched forward), land 0..1 (-1 when not
## landing: the wings flare then fold as it comes down, legs reaching), claw
## 0..1 (a foreleg swipe), breath 0..1 (jaw open, blue glow at the mouth).
static func drake(ci: CanvasItem, r: float, facing: float, t: float, pose: Dictionary = {},
		ink_col: Color = OUTLINE) -> void:
	var keep := ink
	ink = ink_col
	var f := facing if absf(facing) > 0.01 else 1.0
	var P := func(x: float, y: float) -> Vector2: return Vector2(x * f * r, y * r)
	var hide := Color(0.22, 0.46, 0.86)
	var dark := Color(0.12, 0.25, 0.55)
	var belly := Color(0.74, 0.86, 0.97)
	var membrane := Color(0.45, 0.68, 0.96)
	var horn := Color(0.93, 0.89, 0.74)
	var fly := bool(pose.get("fly", false))
	var tuck := clampf(float(pose.get("tuck", 0.0)), 0.0, 1.0)
	var land := float(pose.get("land", -1.0))
	var claw := clampf(float(pose.get("claw", 0.0)), 0.0, 1.0)
	var breath := clampf(float(pose.get("breath", 0.0)), 0.0, 1.0)
	var flap := sin(t * 7.0) * (1.0 - tuck) if fly else 0.0
	# how open the wings are: spread in the air, folded on the ground, and
	# through a landing a flare that folds away
	var open := 1.0 if fly else 0.0
	if land >= 0.0:
		open = 1.0 - ease(land, 2.0)
	# wing points: tip, then three along the trailing edge, from the shoulder
	var spread := [Vector2(-0.55, -1.45 - 0.35 * flap), Vector2(-1.15, -0.95 - 0.15 * flap), Vector2(-0.95, -0.45),
		Vector2(-0.4, -0.22)]
	var folded := [Vector2(-0.3, -1.0), Vector2(-0.78, -0.62), Vector2(-0.6, -0.3), Vector2(-0.15, -0.2)]
	var tucked := [Vector2(-1.15, -0.62), Vector2(-1.25, -0.4), Vector2(-0.85, -0.18), Vector2(-0.3, -0.14)]
	var wing_at := func(i: int) -> Vector2:
		var v: Vector2 = (folded[i] as Vector2).lerp(spread[i], open)
		return v.lerp(tucked[i], tuck)
	var shoulder := Vector2(0.12, -0.28)
	var draw_wing := func(shift: float, fill: Color, bone: Color) -> void:
		var root: Vector2 = P.call(shoulder.x + shift, shoulder.y)
		var pts := PackedVector2Array([root])
		for i in 4:
			var w: Vector2 = wing_at.call(i)
			pts.append(P.call(w.x + shift, w.y))
		poly(ci, pts, fill)
		for i in 3:
			ci.draw_line(root, pts[i + 1], bone, maxf(1.2, r * 0.06), true)
	# the far wing, behind everything, darker
	draw_wing.call(0.12, membrane.darkened(0.3), dark.darkened(0.2))
	# the tail: a thick curve back and down, tapering, a spade at its end
	var tail := PackedVector2Array()
	for i in 7:
		var q := float(i) / 6.0
		var sway := 0.1 * sin(t * 3.0 + q * 2.5)
		tail.append(P.call(-0.5 - q * 1.05 - 0.25 * tuck * q, 0.12 + 0.28 * sin(q * PI * 0.9) * (1.0 - 0.6 * tuck) + sway * q))
	for i in tail.size() - 1:
		var w2: float = r * (0.26 - 0.03 * float(i))
		ci.draw_line(tail[i], tail[i + 1], ink, w2 + 2.4, true)
	for i in tail.size() - 1:
		var w3: float = r * (0.26 - 0.03 * float(i))
		ci.draw_line(tail[i], tail[i + 1], hide.darkened(0.08), w3, true)
	var tip: Vector2 = tail[tail.size() - 1]
	var tdir: Vector2 = (tip - tail[tail.size() - 2]).normalized()
	var tside := tdir.orthogonal()
	poly(ci, PackedVector2Array([tip + tdir * r * 0.28, tip + tside * r * 0.16, tip - tdir * r * 0.06,
		tip - tside * r * 0.16]), dark)
	# legs: tucked up in flight, standing on the ground, reaching while landing
	var reach_down := 0.0 if fly else 1.0
	if land >= 0.0:
		reach_down = 1.0
	for leg in [[-0.3, 0.0], [0.32, claw]]:
		var lx: float = float(leg[0])
		var sw: float = float(leg[1])
		var hip: Vector2 = P.call(lx, 0.22)
		var tucked_foot: Vector2 = P.call(lx - 0.28, 0.42)
		var stand_foot: Vector2 = P.call(lx + 0.05 + 0.35 * sw, 0.72 - 0.4 * sw)
		var foot: Vector2 = tucked_foot.lerp(stand_foot, reach_down)
		ci.draw_line(hip, foot, ink, r * 0.2 + 2.4, true)
		ci.draw_line(hip, foot, hide.darkened(0.15), r * 0.2, true)
		for c in 3:
			ci.draw_line(foot, foot + P.call(0.1 + 0.04 * float(c), 0.02 * float(c) - 0.02), horn,
				maxf(1.0, r * 0.05), true)
	# the body: a deep chest, a paler belly, spines down the back
	var body := PackedVector2Array()
	for i in 20:
		var a := TAU * float(i) / 20.0
		body.append(P.call(-0.05 + cos(a) * 0.62, 0.05 + sin(a) * (0.36 - 0.06 * tuck)))
	poly(ci, body, hide)
	var bel := PackedVector2Array()
	for i in 12:
		var a := PI * float(i) / 11.0
		bel.append(P.call(-0.02 + cos(a) * 0.48, 0.16 + sin(a) * 0.2))
	ci.draw_colored_polygon(bel, belly)
	for s in 4:
		var sx := -0.42 + 0.22 * float(s)
		var top: Vector2 = P.call(sx, -0.28)
		poly(ci, PackedVector2Array([top + P.call(-0.07, 0.04), top + P.call(0.0, -0.16), top + P.call(0.07, 0.04)]), dark, 1.4)
	# the neck: up and forward to the head, stretched level in the dive
	var head: Vector2 = P.call(0.78, -0.72).lerp(P.call(1.02, -0.3), tuck)
	var neck_a: Vector2 = P.call(0.38, -0.12)
	var neck_m: Vector2 = neck_a.lerp(head, 0.5) + P.call(-0.06, -0.06) * (1.0 - tuck)
	for seg in [[neck_a, neck_m], [neck_m, head]]:
		ci.draw_line(seg[0], seg[1], ink, r * 0.3 + 2.4, true)
	for seg in [[neck_a, neck_m], [neck_m, head]]:
		ci.draw_line(seg[0], seg[1], hide, r * 0.3, true)
	ci.draw_line(neck_a.lerp(neck_m, 0.2) + P.call(0.04, 0.08), neck_m.lerp(head, 0.8) + P.call(0.04, 0.08), belly,
		r * 0.1, true)
	# the head: horns swept back, a long snout, the jaw drops for the breath
	for hz in [[-0.1, -0.12, -0.46, -0.36], [-0.02, -0.14, -0.34, -0.44]]:
		var h0: Vector2 = head + P.call(float(hz[0]), float(hz[1]))
		var h1: Vector2 = head + P.call(float(hz[2]), float(hz[3]))
		ci.draw_line(h0, h1, ink, r * 0.1 + 2.0, true)
		ci.draw_line(h0, h1, horn, r * 0.1, true)
	var jaw_drop := 0.16 * breath
	poly(ci, PackedVector2Array([head + P.call(-0.06, 0.06), head + P.call(0.4, 0.06 + jaw_drop),
		head + P.call(0.36, 0.12 + jaw_drop), head + P.call(0.02, 0.18)]), hide.darkened(0.12))
	poly(ci, PackedVector2Array([head + P.call(-0.16, -0.12), head + P.call(0.14, -0.16), head + P.call(0.46, -0.02),
		head + P.call(0.44, 0.06), head + P.call(0.04, 0.1), head + P.call(-0.18, 0.08)]), hide)
	ci.draw_circle(head + P.call(0.4, -0.02), r * 0.03, dark)
	ci.draw_circle(head + P.call(0.08, -0.05), r * 0.075, Color(1.0, 0.86, 0.3))
	ci.draw_line(head + P.call(0.08, -0.1), head + P.call(0.08, 0.0), Color(0.1, 0.08, 0.06), maxf(1.0, r * 0.03), true)
	if breath > 0.0:
		# blue fire at the open mouth
		var m: Vector2 = head + P.call(0.44, 0.06 + jaw_drop * 0.5)
		ci.draw_circle(m + P.call(0.1, 0.0), r * 0.22 * breath, Color(0.3, 0.55, 1.0, 0.45 * breath))
		ci.draw_circle(m + P.call(0.06, 0.0), r * 0.12 * breath, Color(0.75, 0.9, 1.0, 0.9 * breath))
	# the near wing, over the body
	draw_wing.call(0.0, membrane, dark)
	ink = keep


const GOAT_WOOL := Color(0.95, 0.94, 0.89)
const GOAT_SHADE := Color(0.78, 0.77, 0.72)
const RIDER_SKIN := Color(0.86, 0.6, 0.48)
const RIDER_HIDE := Color(0.84, 0.78, 0.62)
const RIDER_LEATHER := Color(0.52, 0.24, 0.16)
const RIDER_GOLD := Color(0.93, 0.7, 0.24)
const RIDER_BRAID := Color(0.62, 0.84, 0.74)
const RIDER_CAP := Color(0.16, 0.2, 0.3)


## The Goat Rider, side view: a huge shaggy white mountain goat with black
## horns, beard and hooves, and on its back a painted warrior with braided hair
## under a dark cap, fringed hide leg wraps, gold arm bands and a tomahawk.
## pose: walk, ram 0..1 (head down and driven in), chop 0..1 (the tomahawk
## comes down), puff 0..1 (the wool swells).
static func goat_rider(ci: CanvasItem, r: float, facing: float, t: float, pose: Dictionary = {},
		ink_col: Color = OUTLINE) -> void:
	var keep := ink
	ink = ink_col
	var f := facing if absf(facing) > 0.01 else 1.0
	var P := func(x: float, y: float) -> Vector2: return Vector2(x * f * r, y * r)
	var walk: bool = bool(pose.get("walk", false))
	var ram: float = sin(clampf(float(pose.get("ram", 0.0)), 0.0, 1.0) * PI)
	var chop: float = clampf(float(pose.get("chop", 0.0)), 0.0, 1.0)
	var puff: float = clampf(float(pose.get("puff", 0.0)), 0.0, 1.0)
	var g: float = sin(t * 9.0) * 0.16 if walk else 0.0
	var bob: float = absf(sin(t * 9.0)) * 0.04 if walk else 0.0
	var black := Color(0.08, 0.08, 0.1)
	var Leg := func(hip: Vector2, foot: Vector2, wool: Color) -> void:
		# shaggy upper leg, a thin dark lower leg and a black hoof
		var knee: Vector2 = hip.lerp(foot, 0.5)
		ci.draw_line(hip, knee, ink, r * 0.3 + 2.0, true)
		ci.draw_line(hip, knee, wool, r * 0.3, true)
		ci.draw_line(knee, foot, ink, r * 0.13 + 2.0, true)
		ci.draw_line(knee, foot, wool.darkened(0.08), r * 0.13, true)
		ci.draw_rect(Rect2(foot - Vector2(r * 0.09, r * 0.02), Vector2(r * 0.18, r * 0.08)), black)
	# far legs
	Leg.call(P.call(-0.55, 0.3), P.call(-0.6 - g, 0.95), GOAT_SHADE)
	Leg.call(P.call(0.5, 0.3), P.call(0.55 + g, 0.95), GOAT_SHADE)
	# the body: a ragged mass of wool, swollen while it puffs
	var sw: float = 1.0 + 0.16 * puff
	var body := PackedVector2Array()
	for i in 28:
		var a := TAU * float(i) / 28.0
		var shag: float = 1.0 + 0.07 * sin(float(i) * 2.7 + t * 0.6) + (0.06 if i % 2 == 0 else 0.0)
		body.append(P.call(cos(a) * 0.9 * sw * shag, 0.12 - bob + sin(a) * 0.5 * sw * shag + (0.12 if sin(a) > 0.0 else 0.0)))
	poly(ci, body, GOAT_WOOL, 2.2)
	for k in 6:
		var at: Vector2 = P.call(-0.6 + 0.24 * float(k), 0.05 + 0.18 * sin(float(k) * 1.9))
		ci.draw_arc(at, r * 0.16, 0.3, PI - 0.3, 6, GOAT_SHADE, 1.4, true)
	if puff > 0.05:
		# loose tufts flying off the swell
		for k in 5:
			var a2: float = -2.6 + 0.5 * float(k)
			var tuft: Vector2 = P.call(cos(a2) * 1.15, 0.1 + sin(a2) * 0.7) * (1.0 + 0.2 * puff)
			ci.draw_circle(tuft, r * 0.07 * puff, GOAT_WOOL)
	# near legs: woolly trousers to the knee
	Leg.call(P.call(-0.5, 0.35), P.call(-0.5 + g, 0.98), GOAT_WOOL)
	Leg.call(P.call(0.55, 0.35), P.call(0.6 - g, 0.98), GOAT_WOOL)
	# the head: long white face, lowered and driven forward on the ram
	var hc: Vector2 = P.call(0.95 + 0.25 * ram, -0.3 - bob + 0.35 * ram)
	var face := PackedVector2Array([hc + P.call(-0.2, -0.18), hc + P.call(0.1, -0.22), hc + P.call(0.42, 0.05 + 0.1 * ram),
		hc + P.call(0.42, 0.18 + 0.1 * ram), hc + P.call(0.2, 0.22), hc + P.call(-0.22, 0.15)])
	# beard under the chin
	poly(ci, PackedVector2Array([hc + P.call(0.05, 0.15), hc + P.call(0.3, 0.18), hc + P.call(0.2, 0.55),
		hc + P.call(0.12, 0.45), hc + P.call(0.05, 0.55)]), GOAT_WOOL, 1.6)
	poly(ci, face, GOAT_WOOL, 2.0)
	ci.draw_circle(hc + P.call(0.4, 0.13 + 0.1 * ram), r * 0.045, black)
	ci.draw_circle(hc + P.call(0.08, -0.05), r * 0.05, black)
	# horns: short, black, curving back over the head
	for k in 2:
		var base_h: Vector2 = hc + P.call(-0.02 + 0.1 * float(k), -0.18)
		var horn := PackedVector2Array([base_h, base_h + P.call(-0.12, -0.2), base_h + P.call(-0.3, -0.3)])
		ci.draw_polyline(horn, ink, r * 0.09 + 1.6, true)
		ci.draw_polyline(horn, black, r * 0.09, true)
	ellipse(ci, hc + P.call(-0.2, -0.12), r * 0.07, r * 0.11, GOAT_SHADE, 1.2)
	# --- the rider, sitting on its back
	var hip: Vector2 = P.call(-0.05, -0.5 - bob)
	var shoulder: Vector2 = P.call(-0.02, -1.12 - bob)
	# a dark ponytail streaming back
	ci.draw_polyline(PackedVector2Array([shoulder + P.call(-0.05, -0.32), shoulder + P.call(-0.4, -0.2),
		shoulder + P.call(-0.65, -0.05 + 0.05 * sin(t * 4.0))]), RIDER_CAP, r * 0.09, true)
	# near leg over the goat's side: thigh, knee, a fringed hide wrap down the shin
	var knee_r: Vector2 = P.call(0.3, -0.28 - bob)
	var foot_r: Vector2 = P.call(0.24, 0.18 - bob)
	ci.draw_line(hip, knee_r, ink, r * 0.2 + 2.0, true)
	ci.draw_line(hip, knee_r, RIDER_SKIN, r * 0.2, true)
	ci.draw_line(knee_r, foot_r, ink, r * 0.2 + 2.0, true)
	ci.draw_line(knee_r, foot_r, RIDER_HIDE, r * 0.2, true)
	for k in 4:
		var fr: Vector2 = knee_r.lerp(foot_r, 0.15 + 0.2 * float(k))
		ci.draw_line(fr, fr + P.call(-0.14, 0.05), RIDER_HIDE.darkened(0.25), 1.2, true)
	# torso: bare, with the leather chest piece and a hide loincloth
	poly(ci, PackedVector2Array([shoulder + P.call(-0.28, -0.02), shoulder + P.call(0.28, -0.02), hip + P.call(0.19, 0.0),
		hip + P.call(-0.19, 0.0)]), RIDER_SKIN, 1.8)
	poly(ci, PackedVector2Array([shoulder.lerp(hip, 0.4) + P.call(-0.2, 0.0), shoulder.lerp(hip, 0.4) + P.call(0.22, 0.0),
		hip + P.call(0.17, -0.08), hip + P.call(-0.17, -0.08)]), RIDER_LEATHER, 1.4)
	poly(ci, PackedVector2Array([hip + P.call(-0.12, -0.06), hip + P.call(0.2, -0.06), hip + P.call(0.24, 0.22),
		hip + P.call(-0.04, 0.2)]), RIDER_HIDE, 1.4)
	# war paint across the chest
	for k in 3:
		var py: float = 0.1 + 0.07 * float(k)
		ci.draw_line(shoulder + P.call(-0.12, py), shoulder + P.call(0.08, py - 0.02), Color(0.66, 0.18, 0.36), r * 0.04, true)
	# the far arm resting on the hip
	ci.draw_line(shoulder + P.call(-0.15, 0.04), hip + P.call(-0.2, -0.1), ink, r * 0.12 + 2.0, true)
	ci.draw_line(shoulder + P.call(-0.15, 0.04), hip + P.call(-0.2, -0.1), RIDER_SKIN.darkened(0.12), r * 0.12, true)
	# head: braids hanging forward under a dark cap
	var head: Vector2 = shoulder + P.call(0.04, -0.3)
	# the far braid, hanging behind the head
	var braid_b := PackedVector2Array([head + P.call(-0.14, -0.02), head + P.call(-0.17, 0.2), head + P.call(-0.14, 0.38)])
	ci.draw_polyline(braid_b, ink, r * 0.09 + 1.4, true)
	ci.draw_polyline(braid_b, RIDER_BRAID.darkened(0.15), r * 0.09, true)
	circle(ci, head, r * 0.21, RIDER_SKIN, 1.6)
	# the dark cap over the crown, a band of it at the brow
	var cap := PackedVector2Array()
	for i in 9:
		var a3: float = lerpf(PI, TAU, float(i) / 8.0)
		cap.append(head + Vector2(cos(a3), sin(a3)) * r * 0.23)
	cap.append(head + P.call(0.2, -0.04))
	cap.append(head + P.call(-0.22, 0.0))
	poly(ci, cap, RIDER_CAP, 1.4)
	# the near braid, framing the face down to the chest
	var braid_f := PackedVector2Array([head + P.call(-0.02, 0.0), head + P.call(-0.06, 0.2), head + P.call(-0.03, 0.42)])
	ci.draw_polyline(braid_f, ink, r * 0.09 + 1.4, true)
	ci.draw_polyline(braid_f, RIDER_BRAID, r * 0.09, true)
	for b in [braid_b, braid_f]:
		ci.draw_circle(b[2], r * 0.04, RIDER_GOLD)
	ci.draw_circle(head + P.call(0.1, 0.0), r * 0.032, black)
	ci.draw_line(head + P.call(0.2, 0.0), head + P.call(0.23, 0.07), ink, 1.2, true)
	ci.draw_line(head + P.call(0.1, 0.12), head + P.call(0.17, 0.12), Color(0.45, 0.55, 0.8), r * 0.04, true)
	# the tomahawk arm: held up, then brought down on the chop
	var ang: float = lerpf(-2.0, 0.5, ease(chop, 0.6)) if chop > 0.0 else -2.0 + 0.05 * sin(t * 2.0)
	var sh: Vector2 = shoulder + P.call(0.1, 0.04)
	var hand: Vector2 = sh + Vector2(cos(ang) * f, sin(ang)) * r * 0.5
	ci.draw_line(sh, hand, ink, r * 0.13 + 2.0, true)
	ci.draw_line(sh, hand, RIDER_SKIN, r * 0.13, true)
	ci.draw_line(sh.lerp(hand, 0.35), sh.lerp(hand, 0.6), RIDER_GOLD, r * 0.14, true)
	var hd := Vector2(cos(ang - 0.4) * f, sin(ang - 0.4))
	var haft_end: Vector2 = hand + hd * r * 0.55
	ci.draw_line(hand - hd * r * 0.1, haft_end, ink, r * 0.07 + 1.6, true)
	ci.draw_line(hand - hd * r * 0.1, haft_end, Color(0.5, 0.33, 0.18), r * 0.07, true)
	var side := Vector2(-hd.y, hd.x) * f
	poly(ci, PackedVector2Array([haft_end - hd * r * 0.14, haft_end + side * r * 0.24 - hd * r * 0.18,
		haft_end + side * r * 0.26 + hd * r * 0.04, haft_end + hd * r * 0.02]), Color(0.75, 0.77, 0.8), 1.4)
	if chop > 0.0 and chop < 0.6:
		ci.draw_arc(sh, r * 0.95, ang - 0.9 * f, ang, 8, Color(1, 1, 1, 0.45 * (1.0 - chop)), r * 0.06, true)
	ink = keep


const HORSE_BLACK := Color(0.14, 0.12, 0.13)
const HORSE_SHADE := Color(0.08, 0.07, 0.08)
const VALK_STEEL := Color(0.8, 0.82, 0.88)
const VALK_STEEL_DARK := Color(0.52, 0.55, 0.62)
const VALK_SKIN := Color(0.96, 0.8, 0.68)
const VALK_HAIR := Color(0.78, 0.2, 0.12)
const VALK_LEATHER := Color(0.42, 0.26, 0.16)


## The Valkyrie, side view: a black warhorse at the gallop, its mane and tail in
## the team colour, and on its back a rider in steel with a winged helm and a
## golden braid, holding a lance. pose: run (the gallop), charge 0..1 (the horse
## stretches out, she leans in and the lance comes down level), strike 0..1 (a
## hit: the lance thrusts on).
static func valkyrie(ci: CanvasItem, r: float, facing: float, t: float, pose: Dictionary = {},
		ink_col: Color = OUTLINE, team_col: Color = Color(0.306, 0.517, 0.151)) -> void:
	var keep := ink
	ink = ink_col
	var f := facing if absf(facing) > 0.01 else 1.0
	# local (x forward, y down) in units of r -> screen
	var P := func(x: float, y: float) -> Vector2: return Vector2(x * f * r, y * r)
	var V := func(v: Vector2) -> Vector2: return Vector2(v.x * f * r, v.y * r)
	var run: bool = bool(pose.get("run", false))
	var charge: float = clampf(float(pose.get("charge", 0.0)), 0.0, 1.0)
	var strike: float = clampf(float(pose.get("strike", 0.0)), 0.0, 1.0)
	var hair_col := banner_color(team_col)
	var ph: float = t * (9.0 + 7.0 * charge) if run else 0.0
	var bob: float = absf(sin(ph)) * (0.05 + 0.03 * charge) if run else 0.0
	var reach_leg: float = 0.5 + 0.3 * charge
	if charge > 0.05:
		# speed lines streaming off behind
		for k in 4:
			var y: float = -0.5 + 0.3 * float(k)
			var x0: float = -1.2 - 0.3 * fmod(t * 3.0 + float(k) * 0.37, 1.0)
			ci.draw_line(P.call(x0, y), P.call(x0 - 0.6, y), Color(1, 1, 1, 0.35 * charge), 2.0, true)
	# a leg: hip -> knee -> hoof; `off` is its place in the gallop, `hind` bends
	# the hock the other way
	var Leg := func(hip: Vector2, off: float, hind: bool, col: Color) -> void:
		var a: float = sin(ph + off) * reach_leg if run else 0.08 * (1.0 if hind else -1.0)
		var fold: float = maxf(0.0, sin(ph + off + 1.4)) * 1.1 if run else 0.0
		var knee: Vector2 = hip + Vector2(sin(a), cos(a)) * 0.4
		var b: float = a + (fold if hind else -fold)
		var hoof: Vector2 = knee + Vector2(sin(b), cos(b)) * 0.42
		var ph_ := PackedVector2Array([P.call(hip.x, hip.y), P.call(knee.x, knee.y), P.call(hoof.x, hoof.y)])
		ci.draw_polyline(ph_, ink, r * 0.15 + 2.0, true)
		ci.draw_polyline(ph_, col, r * 0.15, true)
		ci.draw_circle(P.call(hoof.x, hoof.y), r * 0.07, HORSE_SHADE)
	var body_y: float = 0.05 - bob
	# far legs
	Leg.call(Vector2(0.55, body_y + 0.2), 2.4, false, HORSE_SHADE)
	Leg.call(Vector2(-0.55, body_y + 0.2), 0.9, true, HORSE_SHADE)
	# the tail: a long flowing plume, streaming out flat at the charge
	var tail := PackedVector2Array()
	for k in 7:
		var u := float(k) / 6.0
		tail.append(P.call(-0.82 - u * (0.65 + 0.35 * charge),
			body_y - 0.2 + u * (0.55 - 0.45 * charge) + 0.08 * sin(ph * 0.5 - u * 3.0) * u))
	ci.draw_polyline(tail, ink, r * 0.24 + 2.0, true)
	ci.draw_polyline(tail, hair_col, r * 0.24, true)
	for k in 2:
		var strand := PackedVector2Array()
		for p in tail:
			strand.append(p + Vector2(0.0, r * (0.06 if k == 0 else -0.06)))
		ci.draw_polyline(strand, hair_col.darkened(0.25), r * 0.04, true)
	# the body
	var body := PackedVector2Array()
	for i in 30:
		var a2 := TAU * float(i) / 30.0
		var x: float = cos(a2) * 0.88
		var y2: float = sin(a2) * (0.36 if cos(a2) < 0.3 else 0.4)
		body.append(P.call(x, body_y + y2))
	poly(ci, body, HORSE_BLACK, 2.2)
	ci.draw_arc(P.call(-0.45, body_y - 0.02), r * 0.3, -2.2, -1.0, 8, Color(1, 1, 1, 0.12), r * 0.06, true)
	# the neck and head, reaching on at the charge
	var hb: Vector2 = Vector2(0.98 + 0.22 * charge, -0.72 + 0.28 * charge - bob)
	var neck := PackedVector2Array([P.call(0.3, body_y - 0.32), P.call(hb.x - 0.08, hb.y - 0.04),
		P.call(hb.x + 0.12, hb.y + 0.2), P.call(0.82, body_y + 0.05)])
	poly(ci, neck, HORSE_BLACK, 2.0)
	var head := PackedVector2Array([P.call(hb.x - 0.1, hb.y - 0.06), P.call(hb.x + 0.08, hb.y - 0.1),
		P.call(hb.x + 0.44, hb.y + 0.14), P.call(hb.x + 0.44, hb.y + 0.28), P.call(hb.x + 0.28, hb.y + 0.32),
		P.call(hb.x + 0.0, hb.y + 0.16)])
	poly(ci, head, HORSE_BLACK, 2.0)
	poly(ci, PackedVector2Array([P.call(hb.x - 0.04, hb.y - 0.06), P.call(hb.x + 0.0, hb.y - 0.26),
		P.call(hb.x + 0.09, hb.y - 0.07)]), HORSE_BLACK, 1.6)
	ci.draw_circle(P.call(hb.x + 0.12, hb.y + 0.03), r * 0.04, Color(0.9, 0.85, 0.8))
	ci.draw_circle(P.call(hb.x + 0.38, hb.y + 0.22), r * 0.025, Color(0.35, 0.3, 0.3))
	# bridle and rein
	ci.draw_line(P.call(hb.x + 0.05, hb.y + 0.08), P.call(hb.x + 0.3, hb.y + 0.3), VALK_LEATHER, r * 0.04, true)
	# the mane: locks along the crest, blown back
	for k in 6:
		var u2 := float(k) / 5.0
		var root: Vector2 = Vector2(hb.x - 0.06, hb.y - 0.04).lerp(Vector2(0.3, body_y - 0.34), u2)
		var tip: Vector2 = root + Vector2(-0.22 - 0.12 * charge, -0.02 + 0.1 * (1.0 - charge) + 0.05 * sin(ph * 0.7 + float(k)))
		ci.draw_line(P.call(root.x, root.y), P.call(tip.x, tip.y), ink, r * 0.13 + 2.0, true)
	for k in 6:
		var u3 := float(k) / 5.0
		var root2: Vector2 = Vector2(hb.x - 0.06, hb.y - 0.04).lerp(Vector2(0.3, body_y - 0.34), u3)
		var tip2: Vector2 = root2 + Vector2(-0.22 - 0.12 * charge, -0.02 + 0.1 * (1.0 - charge) + 0.05 * sin(ph * 0.7 + float(k)))
		ci.draw_line(P.call(root2.x, root2.y), P.call(tip2.x, tip2.y), hair_col, r * 0.13, true)
	# forelock
	ci.draw_line(P.call(hb.x + 0.0, hb.y - 0.06), P.call(hb.x + 0.14, hb.y + 0.04), hair_col, r * 0.08, true)
	# near legs
	Leg.call(Vector2(0.6, body_y + 0.22), 0.0, false, HORSE_BLACK)
	Leg.call(Vector2(-0.5, body_y + 0.22), -1.5, true, HORSE_BLACK)
	# saddle
	poly(ci, PackedVector2Array([P.call(-0.32, body_y - 0.36), P.call(0.22, body_y - 0.36), P.call(0.18, body_y - 0.08),
		P.call(-0.28, body_y - 0.08)]), VALK_LEATHER, 1.6)
	# --- the rider, leaning in at the charge
	var lean: float = 0.35 * charge
	var hip := Vector2(-0.05, body_y - 0.42)
	var up := Vector2(sin(lean), -cos(lean))
	var shoulder: Vector2 = hip + up * 0.6
	# her braid, streaming back behind everything of hers
	var hd: Vector2 = shoulder + up * 0.28 + Vector2(0.04, 0.0)
	var braid := PackedVector2Array([P.call(hd.x - 0.12, hd.y + 0.02), P.call(hd.x - 0.35, hd.y + 0.12 - 0.1 * charge),
		P.call(hd.x - 0.6 - 0.15 * charge, hd.y + 0.2 - 0.18 * charge + 0.05 * sin(ph * 0.5))])
	ci.draw_polyline(braid, ink, r * 0.1 + 1.6, true)
	ci.draw_polyline(braid, VALK_HAIR, r * 0.1, true)
	# near leg in a steel greave
	var knee_r := Vector2(0.24, body_y - 0.2)
	var foot_r := Vector2(0.16, body_y + 0.16)
	ci.draw_line(P.call(hip.x, hip.y), P.call(knee_r.x, knee_r.y), ink, r * 0.17 + 2.0, true)
	ci.draw_line(P.call(hip.x, hip.y), P.call(knee_r.x, knee_r.y), VALK_LEATHER.lightened(0.15), r * 0.17, true)
	ci.draw_line(P.call(knee_r.x, knee_r.y), P.call(foot_r.x, foot_r.y), ink, r * 0.16 + 2.0, true)
	ci.draw_line(P.call(knee_r.x, knee_r.y), P.call(foot_r.x, foot_r.y), VALK_STEEL, r * 0.16, true)
	# torso: a steel breastplate over a mail skirt
	var side := Vector2(-up.y, up.x)  # forward, square to her spine
	poly(ci, PackedVector2Array([V.call(hip - side * 0.2 + up * 0.02), V.call(hip + side * 0.2 + up * 0.02),
		V.call(hip + side * 0.24 - up * 0.12), V.call(hip - side * 0.24 - up * 0.12)]), VALK_STEEL_DARK, 1.4)
	poly(ci, PackedVector2Array([V.call(shoulder - side * 0.22), V.call(shoulder + side * 0.24),
		V.call(hip + side * 0.18 + up * 0.05), V.call(hip - side * 0.18 + up * 0.05)]), VALK_STEEL, 1.8)
	ci.draw_line(V.call(shoulder + side * 0.05 - up * 0.05), V.call(hip + side * 0.04 + up * 0.12),
		Color(1, 1, 1, 0.55), r * 0.04, true)
	# head: face, then the helm with its wings
	circle(ci, V.call(hd), r * 0.17, VALK_SKIN, 1.6)
	var helm := PackedVector2Array()
	for i in 9:
		# tilted with her lean, so its ends meet the brow band
		var a3: float = lerpf(PI, TAU, float(i) / 8.0) + lean
		helm.append(V.call(hd + Vector2(cos(a3), sin(a3)) * 0.19))
	# the brow band, a little below the dome's ends
	helm.append(V.call(hd + side * 0.2 - up * 0.04))
	helm.append(V.call(hd - side * 0.2 - up * 0.04))
	poly(ci, helm, VALK_STEEL, 1.4)
	for k in 3:
		# a white wing swept back off the side of the helm
		var w0: Vector2 = hd - side * 0.08 + up * 0.08
		var w1: Vector2 = w0 - side * (0.2 + 0.07 * float(k)) + up * (0.22 - 0.07 * float(k))
		ci.draw_line(V.call(w0), V.call(w1), ink, r * 0.07 + 1.6, true)
		ci.draw_line(V.call(w0), V.call(w1), Color(0.98, 0.98, 1.0), r * 0.07, true)
	ci.draw_circle(V.call(hd + side * 0.09 - up * 0.02), r * 0.028, Color(0.15, 0.2, 0.35))
	# twirling: her hand up over her helm and the lance, held at its middle,
	# spinning round it flat overhead (an ellipse, seen from the side).
	# twirl = how far round, in turns; below 0, no twirl
	var twirl: float = float(pose.get("twirl", -1.0))
	if twirl >= 0.0:
		var ang: float = TAU * twirl
		var tdir := Vector2(cos(ang), sin(ang) * 0.32)
		# the arm goes up in front of her face, elbow out, so the helm shows
		var thand: Vector2 = hd + up * 0.4 + side * 0.3
		var telbow: Vector2 = shoulder + side * 0.36 + up * 0.12
		# the sweep it leaves: a faint ring traced overhead
		var ring := PackedVector2Array()
		for i in 25:
			var a4: float = TAU * float(i) / 24.0
			ring.append(V.call(thand + Vector2(cos(a4), sin(a4) * 0.32) * 0.95))
		ci.draw_polyline(ring, Color(1, 1, 1, 0.22), maxf(1.0, r * 0.05), true)
		var tarm := PackedVector2Array([V.call(shoulder + side * 0.1), V.call(telbow), V.call(thand)])
		ci.draw_polyline(tarm, ink, r * 0.13 + 2.0, true)
		ci.draw_polyline(tarm, VALK_STEEL_DARK, r * 0.13, true)
		var tbutt: Vector2 = thand - tdir * 0.8
		var ttip: Vector2 = thand + tdir * 0.95
		ci.draw_line(V.call(tbutt), V.call(ttip), ink, r * 0.08 + 2.0, true)
		ci.draw_line(V.call(tbutt), V.call(ttip), LANCE_WOOD, r * 0.08, true)
		var tn := Vector2(-tdir.y, tdir.x).normalized()
		var td: Vector2 = tdir.normalized()
		poly(ci, PackedVector2Array([V.call(ttip - td * 0.05 + tn * 0.06), V.call(ttip + tdir * 0.28),
			V.call(ttip - td * 0.05 - tn * 0.06)]), VALK_STEEL, 1.4)
		circle(ci, V.call(thand), r * 0.08, VALK_STEEL_DARK, 1.2)
		ink = keep
		return
	# the lance: upright at rest, couched level for the charge; a strike drives it on
	var rest := Vector2(0.28, -1.0).normalized()
	var level := Vector2(1.0, 0.08).normalized()
	var dir: Vector2 = rest.slerp(level, ease(charge, 0.7))
	var hand: Vector2 = shoulder + side * 0.22 - up * 0.3 + dir * (0.18 * strike)
	ci.draw_line(V.call(shoulder + side * 0.05), V.call(hand), ink, r * 0.13 + 2.0, true)
	ci.draw_line(V.call(shoulder + side * 0.05), V.call(hand), VALK_STEEL_DARK, r * 0.13, true)
	var butt: Vector2 = hand - dir * 0.45
	var tip: Vector2 = hand + dir * 1.45
	ci.draw_line(V.call(butt), V.call(tip), ink, r * 0.08 + 2.0, true)
	ci.draw_line(V.call(butt), V.call(tip), LANCE_WOOD, r * 0.08, true)
	var nrm := Vector2(-dir.y, dir.x)
	# the vamplate guarding her hand, and the steel head
	poly(ci, PackedVector2Array([V.call(hand + dir * 0.06 + nrm * 0.12), V.call(hand + dir * 0.3 + nrm * 0.04),
		V.call(hand + dir * 0.3 - nrm * 0.04), V.call(hand + dir * 0.06 - nrm * 0.12)]), VALK_STEEL, 1.4)
	poly(ci, PackedVector2Array([V.call(tip - dir * 0.05 + nrm * 0.06), V.call(tip + dir * 0.28),
		V.call(tip - dir * 0.05 - nrm * 0.06)]), VALK_STEEL, 1.4)
	circle(ci, V.call(hand), r * 0.08, VALK_STEEL_DARK, 1.2)
	if strike > 0.05:
		ci.draw_arc(V.call(tip + dir * 0.28), r * 0.22 * (1.0 + strike), 0.0, TAU, 14, Color(1, 1, 1, 0.6 * strike), 2.0, true)
	ink = keep


const LANCE_WOOD := Color(0.6, 0.42, 0.24)


## An ant from the Ant Hill, side view: three dark segments, six legs, feelers.
static func ant(ci: CanvasItem, r: float, facing: float, t: float, ink_col: Color = OUTLINE) -> void:
	var keep := ink
	ink = ink_col
	var f := facing if absf(facing) > 0.01 else 1.0
	var P := func(x: float, y: float) -> Vector2: return Vector2(x * f * r, y * r)
	var shell := Color(0.32, 0.15, 0.1)
	var g: float = sin(t * 18.0) * 0.12
	for i in 3:
		var x: float = -0.3 + 0.3 * float(i)
		var s: float = g if i % 2 == 0 else -g
		ci.draw_line(P.call(x, 0.1), P.call(x - 0.15 + s, 0.62), ink, 1.6, true)
	ellipse(ci, P.call(-0.6, 0.0), r * 0.42, r * 0.32, shell, 1.4)
	ellipse(ci, P.call(0.0, 0.0), r * 0.22, r * 0.18, shell, 1.4)
	ellipse(ci, P.call(0.48, -0.1), r * 0.28, r * 0.25, shell, 1.4)
	ci.draw_polyline(PackedVector2Array([P.call(0.6, -0.3), P.call(0.75, -0.7), P.call(1.0, -0.6)]), ink, 1.3, true)
	ci.draw_circle(P.call(0.6, -0.14), r * 0.06, Color(1, 1, 1, 0.5))
	ci.draw_line(P.call(-0.8, -0.18), P.call(-0.5, -0.24), Color(1, 1, 1, 0.3), 1.2, true)
	ink = keep


const MANTIS_MALE := Color(0.58, 0.82, 0.34)
const MANTIS_FEMALE := Color(0.42, 0.7, 0.27)


## A mantis, side view: long abdomen trailing low behind, a thin upright
## thorax, a triangular head with a big eye and two antennae, and the raptorial
## forelegs, scythes, folded in prayer. o: female (bigger, darker, a broad
## abdomen), walk, raise 0..1 (scythes lifted for the next hit), chop 0..1 (the
## swing down on a hit, claws or thrown scythe alike; below 0 for none), leap
## (legs tucked), bite (head down on her mate), headless (his body: no head, a
## dark stump, legs limp).
static func mantis(ci: CanvasItem, r: float, facing: float, t: float, o: Dictionary = {},
		ink_col: Color = OUTLINE) -> void:
	var keep := ink
	ink = ink_col
	var f := facing if absf(facing) > 0.01 else 1.0
	var P := func(x: float, y: float) -> Vector2: return Vector2(x * f * r, y * r)
	var fem: bool = bool(o.get("female", false))
	var dead_body: bool = bool(o.get("headless", false))
	var body: Color = MANTIS_FEMALE if fem else MANTIS_MALE
	if dead_body:
		body = body.darkened(0.2)
	var light := body.lightened(0.35)
	var g: float = sin(t * 12.0) * 0.1 if bool(o.get("walk", false)) else 0.0
	if bool(o.get("leap", false)):
		g = 0.0
	var lw: float = maxf(1.0, r * 0.07)
	# walking legs: two pairs on the far side, then the near ones
	var legs := [[-0.1, -0.35, -0.55], [0.05, 0.25, 0.42], [-0.3, -0.6, -0.85]]
	for i in legs.size():
		var L: Array = legs[i]
		var s: float = g if i % 2 == 0 else -g
		var foot_y: float = 0.45 if bool(o.get("leap", false)) else 0.72
		if dead_body:
			foot_y = 0.35 + 0.1 * float(i)
		ci.draw_polyline(PackedVector2Array([P.call(float(L[0]), 0.02), P.call(float(L[1]) + s, -0.22),
			P.call(float(L[2]) + s * 1.6, foot_y)]), ink, lw, true)
	# the abdomen, long and low behind; hers broader, with the wing case on top
	var ab_len: float = 0.78 if fem else 0.62
	var ab_w: float = 0.3 if fem else 0.21
	_mantis_oval(ci, P.call(-0.58, 0.12), ab_len * r, ab_w * r, f * 0.22, body)
	_mantis_oval(ci, P.call(-0.5, 0.02), ab_len * 0.86 * r, ab_w * 0.55 * r, f * 0.18, light, 1.0)
	# the thorax, up and forward
	var neck: Vector2 = P.call(0.28, -0.72)
	if bool(o.get("bite", false)):
		neck = P.call(0.45, -0.45)
	# the raptorial forelegs, scythes: folded in prayer at rest, lifted high as
	# the next hit comes due (raise 0..1), chopped down and forward on the hit
	# (chop: 0..1 through the swing, below 0 for none), slack on the dead
	var sh: Vector2 = neck.lerp(P.call(-0.08, 0.0), 0.2)
	var rest_e: Vector2 = P.call(0.5, -0.32)
	var rest_c: Vector2 = P.call(0.36, -0.88)
	var up_e: Vector2 = P.call(0.42, -1.02)
	var up_c: Vector2 = P.call(0.12, -1.62)
	var down_e: Vector2 = P.call(0.88, -0.52)
	var down_c: Vector2 = P.call(1.36, 0.1)
	var raise: float = clampf(float(o.get("raise", 0.0)), 0.0, 1.0)
	raise = raise * raise * (3.0 - 2.0 * raise)
	var elbow: Vector2 = rest_e.lerp(up_e, raise)
	var claw: Vector2 = rest_c.lerp(up_c, raise)
	var chop: float = float(o.get("chop", -1.0))
	var smear := PackedVector2Array()
	if chop >= 0.0:
		const DOWN := 0.35
		if chop < DOWN:
			var k: float = 1.0 - pow(1.0 - chop / DOWN, 3.0)
			elbow = up_e.lerp(down_e, k)
			# the point swings round the shoulder, over the front
			var au: float = (up_c - sh).angle()
			var turn: float = wrapf((down_c - sh).angle() - au, -PI, PI)
			var ru: float = (up_c - sh).length()
			var rd: float = (down_c - sh).length()
			claw = sh + Vector2.from_angle(au + turn * k) * lerpf(ru, rd, k)
			# the swoosh behind the blade
			for i in 9:
				var kk: float = k * float(i) / 8.0
				smear.append(sh + Vector2.from_angle(au + turn * kk) * lerpf(ru, rd, kk))
		else:
			var k2: float = (chop - DOWN) / (1.0 - DOWN)
			k2 = k2 * k2 * (3.0 - 2.0 * k2)
			elbow = down_e.lerp(elbow, k2)
			claw = down_c.lerp(claw, k2)
	if bool(o.get("leap", false)):
		elbow = rest_e
		claw = rest_c
	if dead_body:
		elbow = P.call(0.45, -0.25)
		claw = P.call(0.7, -0.05)
	# the far arm first, a shade darker, behind the thorax
	var back: Vector2 = P.call(-0.07, 0.04)
	_mantis_seg(ci, sh + back, elbow + back, r * 0.12, body.darkened(0.22))
	_scythe(ci, sh + back, elbow + back, claw + back, r * 0.2, light.darkened(0.22))
	_mantis_seg(ci, P.call(-0.08, 0.0), neck, r * 0.2, body)
	# head, antennae
	if dead_body:
		ci.draw_circle(neck, r * 0.11, Color(0.32, 0.42, 0.18))
		ci.draw_circle(neck, r * 0.06, Color(0.55, 0.62, 0.3))
	else:
		var head: Vector2 = neck + P.call(0.08, -0.16)
		ci.draw_line(head + P.call(0.04, -0.1), head + P.call(0.45, -0.72), ink, maxf(1.0, lw * 0.6), true)
		ci.draw_line(head + P.call(-0.02, -0.1), head + P.call(0.28, -0.78), ink, maxf(1.0, lw * 0.6), true)
		poly(ci, PackedVector2Array([head + P.call(-0.16, -0.08), head + P.call(0.1, -0.16),
			head + P.call(0.24, 0.02), head + P.call(0.02, 0.14)]), body, 1.4)
		ellipse(ci, head + P.call(0.08, -0.05), r * 0.085, r * 0.075, Color(0.88, 0.92, 0.5), 1.0)
		ci.draw_circle(head + P.call(0.1, -0.05), r * 0.035, Color(0.08, 0.08, 0.06))
	# the near arm, over everything
	if smear.size() > 1:
		ci.draw_polyline(smear, Color(1.0, 1.0, 0.9, 0.45), maxf(1.5, r * 0.1), true)
	_mantis_seg(ci, sh, elbow, r * 0.12, body)
	_scythe(ci, sh, elbow, claw, r * 0.2, light)
	ink = keep


## A mantis foreleg's scythe: a crescent from the elbow `a` to the point `b`,
## its back bowed away from the shoulder `sh` and its cutting edge, spined,
## hooking in toward the body. `w` is the blade's width at the elbow.
static func _scythe(ci: CanvasItem, sh: Vector2, a: Vector2, b: Vector2, w: float, fill: Color) -> void:
	var d: Vector2 = b - a
	var length: float = d.length()
	if length < 0.5:
		return
	var n := Vector2(-d.y, d.x) / length
	if n.dot((a + b) * 0.5 - sh) < 0.0:
		n = -n
	var bow: float = length * 0.3
	var outer := PackedVector2Array()
	var inner := PackedVector2Array()
	const N := 10
	for i in N + 1:
		var s: float = float(i) / float(N)
		var c: Vector2 = a + d * s + n * bow * 4.0 * s * (1.0 - s)
		outer.append(c)
		inner.append(c - n * w * pow(1.0 - s, 0.8))
	# the spines on the cutting edge, raked back toward the elbow
	var lw: float = maxf(1.0, w * 0.32)
	var back: Vector2 = -d / length
	for k in 3:
		var at: Vector2 = inner[3 + k * 2]
		ci.draw_line(at, at - n * w * 0.38 + back * w * 0.22, ink, lw, true)
	var pts := outer.duplicate()
	for i in range(N, -1, -1):
		pts.append(inner[i])
	poly(ci, pts, fill, 1.4)
	# a pale shine along the back of the blade
	var shine := PackedVector2Array()
	for i in range(1, N - 1):
		shine.append(outer[i].lerp(inner[i], 0.3))
	ci.draw_polyline(shine, Color(1.0, 1.0, 0.9, 0.6), maxf(1.0, w * 0.18), true)


## A rotated, outlined oval (the mantis abdomen).
static func _mantis_oval(ci: CanvasItem, c: Vector2, rx: float, ry: float, ang: float, fill: Color,
		w: float = OUTLINE_W) -> void:
	var pts := PackedVector2Array()
	for i in 28:
		var a := TAU * float(i) / 28.0
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry).rotated(ang))
	poly(ci, pts, fill, w)


## A limb segment: a thick stroke in `fill` over a slightly thicker ink one.
static func _mantis_seg(ci: CanvasItem, a: Vector2, b: Vector2, width: float, fill: Color) -> void:
	if not bare:
		ci.draw_line(a, b, ink, width + 2.4, true)
		ci.draw_circle(a, (width + 2.4) * 0.5, ink)
		ci.draw_circle(b, (width + 2.4) * 0.5, ink)
	ci.draw_line(a, b, fill, width, true)
	ci.draw_circle(a, width * 0.5, fill)
	ci.draw_circle(b, width * 0.5, fill)


## The card / deploy-preview picture of the pair, centred on c: the male in
## front on the right, the bigger female behind on the left. Sets the transform
## itself (absolute), like gil_pair.
static func mantis_pair(ci: CanvasItem, c: Vector2, r: float, t: float = 0.0) -> void:
	ci.draw_set_transform(c + Vector2(-r * 0.75, r * 0.05), 0.0, Vector2.ONE)
	mantis(ci, r * 1.05, 1.0, t, {"female": true})
	ci.draw_set_transform(c + Vector2(r * 0.85, r * 0.12), 0.0, Vector2.ONE)
	mantis(ci, r * 0.9, 1.0, t, {})
	ci.draw_set_transform(c, 0.0, Vector2.ONE)




## The Ant Hill: a dome of packed earth with a dark entrance at the front and a
## couple of ants going round it.
static func anthill(ci: CanvasItem, r: float, t: float, ink_col: Color = OUTLINE) -> void:
	var keep := ink
	ink = ink_col
	var dirt := Color(0.62, 0.44, 0.28)
	var dome := PackedVector2Array()
	for i in 17:
		var a: float = PI + PI * float(i) / 16.0
		var bump: float = 1.0 + 0.06 * sin(float(i) * 2.3)
		dome.append(Vector2(cos(a) * r * 1.15, r * 0.55 + sin(a) * r * 1.15 * bump))
	poly(ci, dome, dirt, 2.0)
	# layers and clods
	ci.draw_arc(Vector2(0.0, r * 0.55), r * 0.8, PI * 1.15, PI * 1.85, 12, dirt.darkened(0.2), 1.6, true)
	ci.draw_arc(Vector2(0.0, r * 0.55), r * 0.45, PI * 1.2, PI * 1.8, 10, dirt.darkened(0.2), 1.4, true)
	for k in 6:
		var p := Vector2(cos(float(k) * 2.1) * r * 0.7, r * 0.2 - absf(sin(float(k) * 1.3)) * r * 0.6)
		ci.draw_circle(p, r * 0.06, dirt.lightened(0.18))
	# the entrance near the top
	ellipse(ci, Vector2(0.0, -r * 0.42), r * 0.24, r * 0.13, Color(0.12, 0.07, 0.05), 1.4)
	# two ants going round the mound
	for k in 2:
		var a: float = t * 1.3 + float(k) * PI
		var at := Vector2(cos(a) * r * 0.85, r * 0.2 + sin(a) * r * 0.3)
		ci.draw_circle(at, r * 0.08, Color(0.2, 0.1, 0.07))
		ci.draw_circle(at + Vector2(r * 0.1 * signf(-sin(a)), 0.0), r * 0.06, Color(0.2, 0.1, 0.07))
	ink = keep


## A raised raptor skeleton, side view, the Lich's: a long skull full of teeth
## with a glint in the socket, an S of neck bones, a ribcage under a level
## spine, a stiff tail held straight out behind for balance, little clawed arms,
## and two long legs that run on their toes with the sickle claw held up.
static func raptorbones(ci: CanvasItem, r: float, facing: float, t: float, ink_col: Color = OUTLINE) -> void:
	var keep := ink
	ink = ink_col
	var f := facing if absf(facing) > 0.01 else 1.0
	var bone := Color(0.93, 0.92, 0.82)
	var dark := Color(0.08, 0.06, 0.1)
	var P := func(x: float, y: float) -> Vector2: return Vector2(x * f * r, y * r)
	var g: float = sin(t * 13.0)
	var bob: float = absf(g) * -0.05
	var B := func(a: Vector2, b: Vector2, w: float) -> void:
		ci.draw_line(a, b, ink, w + 2.0, true)
		ci.draw_line(a, b, bone, w, true)
	var hip: Vector2 = P.call(-0.08, -0.05 + bob)
	# a leg: thigh forward, shin back, the long foot bone, toes on the ground and
	# the sickle claw cocked up off the second toe
	var leg := func(swing: float, w: float) -> void:
		var knee: Vector2 = hip + P.call(0.2 + 0.12 * swing, 0.32)
		var ankle: Vector2 = knee + P.call(-0.22 + 0.08 * swing, 0.26)
		var toe: Vector2 = P.call(0.1 + 0.22 * swing, 0.62)
		B.call(hip, knee, w * 1.2)
		B.call(knee, ankle, w)
		B.call(ankle, toe, w * 0.85)
		B.call(toe, toe + P.call(0.12, 0.0), w * 0.6)
		var claw := PackedVector2Array([ankle.lerp(toe, 0.85), toe + P.call(0.02, -0.16), toe + P.call(0.12, -0.12)])
		ci.draw_polyline(claw, ink, w * 0.6 + 2.0, true)
		ci.draw_polyline(claw, bone, w * 0.6, true)
	# far leg first
	leg.call(-g, r * 0.07)
	# the tail: straight back, tapering, a wag at the tip
	var tail := PackedVector2Array()
	for i in 8:
		var k: float = float(i) / 7.0
		tail.append(hip + P.call(-0.15 - 0.85 * k, -0.08 * k + sin(t * 6.5 + k * 3.0) * 0.06 * k * k))
	ci.draw_polyline(tail, ink, r * 0.11 + 2.0, true)
	ci.draw_polyline(tail, bone, r * 0.11, true)
	for i in range(1, 7):
		var tp: Vector2 = tail[i]
		ci.draw_line(tp + P.call(0.0, -0.05), tp + P.call(-0.03, 0.06 - 0.005 * float(i)), bone.darkened(0.2), maxf(1.0, r * 0.035), true)
	# the spine, hip to shoulder, and the ribs hanging under it
	var shoulder: Vector2 = P.call(0.2, -0.22 + bob)
	ci.draw_line(hip, shoulder, ink, r * 0.13 + 2.0, true)
	ci.draw_line(hip, shoulder, bone, r * 0.13, true)
	for i in 4:
		var k: float = float(i) / 3.0
		var top: Vector2 = hip.lerp(shoulder, 0.25 + 0.6 * k)
		var bot: Vector2 = top + P.call(-0.04, 0.2 + 0.08 * sin(k * PI))
		ci.draw_line(top, bot, ink, r * 0.06 + 1.6, true)
		ci.draw_line(top, bot, bone, r * 0.06, true)
	ellipse(ci, hip, r * 0.13, r * 0.09, bone, 1.4)
	# the arms: short, folded, three claws
	var elbow: Vector2 = shoulder + P.call(0.04, 0.2)
	var wrist: Vector2 = elbow + P.call(0.14, -0.02)
	B.call(shoulder + P.call(-0.02, 0.04), elbow, r * 0.05)
	B.call(elbow, wrist, r * 0.045)
	for c in 3:
		ci.draw_line(wrist, wrist + P.call(0.07, 0.03 + 0.04 * float(c)), ink, maxf(1.0, r * 0.03), true)
	# the neck: an S of vertebrae up to the skull
	var neck := PackedVector2Array([shoulder, shoulder + P.call(0.08, -0.16), shoulder + P.call(0.04, -0.32),
		shoulder + P.call(0.14, -0.44)])
	ci.draw_polyline(neck, ink, r * 0.1 + 2.0, true)
	ci.draw_polyline(neck, bone, r * 0.1, true)
	# the skull: long and low, a big socket with the Lich's green glint, a
	# window in front of it, and a jaw that snaps with the stride
	var sk: Vector2 = neck[3]
	var snap: float = maxf(0.0, g) * 0.08
	var jaw := PackedVector2Array([sk + P.call(0.0, 0.06), sk + P.call(0.56, 0.06 + snap), sk + P.call(0.52, 0.14 + snap),
		sk + P.call(0.04, 0.16)])
	poly(ci, jaw, bone, 1.4)
	var head := PackedVector2Array([sk + P.call(-0.1, 0.02), sk + P.call(-0.06, -0.14), sk + P.call(0.16, -0.2),
		sk + P.call(0.62, -0.06), sk + P.call(0.64, 0.04), sk + P.call(0.04, 0.08)])
	poly(ci, head, bone, 1.6)
	for i in 5:
		var tx: Vector2 = sk + P.call(0.16 + 0.1 * float(i), 0.05)
		ci.draw_line(tx, tx + P.call(0.0, 0.06), Color(0.98, 0.97, 0.9), maxf(1.0, r * 0.035), true)
	ci.draw_circle(sk + P.call(0.1, -0.06), r * 0.075, dark)
	ci.draw_circle(sk + P.call(0.11, -0.07), r * 0.032, Color(0.6, 1.0, 0.55))
	ellipse(ci, sk + P.call(0.3, -0.04), r * 0.07, r * 0.04, dark, 0.0)
	# near leg over the body
	leg.call(g, r * 0.08)
	ink = keep


## A raised rat skeleton, side view: skull with long incisors, a hunched spine
## with hanging ribs, thin legs and a long tail of vertebrae.
static func ratbones(ci: CanvasItem, r: float, facing: float, t: float, ink_col: Color = OUTLINE) -> void:
	var keep := ink
	ink = ink_col
	var f := facing if absf(facing) > 0.01 else 1.0
	var bone := Color(0.93, 0.9, 0.8)
	var P := func(x: float, y: float) -> Vector2: return Vector2(x * f * r, y * r)
	var g: float = sin(t * 14.0)
	var B := func(a: Vector2, b: Vector2, w: float) -> void:
		ci.draw_line(a, b, ink, w + 2.0, true)
		ci.draw_line(a, b, bone, w, true)
	# tail
	var tail := PackedVector2Array()
	for i in 7:
		var k: float = float(i) / 6.0
		tail.append(P.call(-0.5 - 0.9 * k, 0.1 + 0.12 * k + sin(t * 7.0 + k * 4.0) * 0.08 * k))
	ci.draw_polyline(tail, ink, r * 0.1 + 2.0, true)
	ci.draw_polyline(tail, bone, r * 0.1, true)
	# far legs
	B.call(P.call(-0.42, 0.02), P.call(-0.36 - 0.12 * g, 0.55), r * 0.08)
	B.call(P.call(0.25, -0.08), P.call(0.32 + 0.12 * g, 0.55), r * 0.08)
	# spine
	var spine := PackedVector2Array([P.call(-0.48, 0.02), P.call(-0.3, -0.25), P.call(0.0, -0.35),
		P.call(0.25, -0.25), P.call(0.42, -0.15)])
	ci.draw_polyline(spine, ink, r * 0.14 + 2.0, true)
	ci.draw_polyline(spine, bone, r * 0.14, true)
	# ribs hanging off it
	for i in 4:
		var k: float = float(i) / 3.0
		var top: Vector2 = P.call(lerpf(-0.22, 0.22, k), lerpf(-0.3, -0.3, k) - 0.04 * sin(k * PI))
		var bot: Vector2 = top + P.call(0.06, 0.32 - 0.06 * absf(k - 0.5))
		ci.draw_line(top, bot, ink, r * 0.07 + 1.6, true)
		ci.draw_line(top, bot, bone, r * 0.07, true)
	# pelvis
	ellipse(ci, P.call(-0.44, 0.0), r * 0.13, r * 0.1, bone, 1.4)
	# near legs
	B.call(P.call(-0.44, 0.04), P.call(-0.3 + 0.12 * g, 0.3), r * 0.09)
	B.call(P.call(-0.3 + 0.12 * g, 0.3), P.call(-0.4 + 0.12 * g, 0.56), r * 0.08)
	B.call(P.call(0.28, -0.1), P.call(0.36 - 0.12 * g, 0.56), r * 0.08)
	# skull: long snout, dark socket with a cold glint, incisors
	var skull := PackedVector2Array([P.call(0.32, -0.38), P.call(0.6, -0.42), P.call(0.95, -0.2),
		P.call(0.9, -0.08), P.call(0.55, -0.02), P.call(0.34, -0.1)])
	poly(ci, skull, bone, 1.6)
	ci.draw_circle(P.call(0.55, -0.24), r * 0.09, Color(0.08, 0.06, 0.1))
	ci.draw_circle(P.call(0.56, -0.25), r * 0.035, Color(0.6, 1.0, 0.55))
	ci.draw_line(P.call(0.88, -0.1), P.call(0.86, 0.04), ink, r * 0.09, true)
	ci.draw_line(P.call(0.32, -0.36), P.call(0.36, -0.52), bone.darkened(0.15), r * 0.1, true)
	ink = keep


## The Obsidian Whelp rolled up like an armadillo lizard, seen from the side:
## the body bends round in a near ring, banded plates along the outside of the
## curve, the head at the front biting the tail tip with its eye shut, the wings
## folded flat along the top of its back and the little legs tucked in the middle.
static func _whelp_curled(ci: CanvasItem, r: float, f: float, body: Color, plate: Color, plate_dark: Color) -> void:
	var c := Vector2(0.0, r * 0.08)
	var ring: float = r * 0.56
	var n := 18
	# the spine: from the neck (upper front) back over the top, down the back,
	# under the belly and up to the tail tip at the mouth
	var pts := PackedVector2Array()
	var dirs: Array = []
	var widths: Array = []
	for i in n + 1:
		var s: float = float(i) / float(n)
		var a: float = deg_to_rad(-35.0 - 305.0 * s)
		var d := Vector2(cos(a) * f, sin(a))
		dirs.append(d)
		pts.append(c + d * ring)
		widths.append(r * (0.44 - 0.3 * s))
	# the hollow of the curl
	ci.draw_circle(c, ring * 0.48, Color(0.06, 0.05, 0.08, 0.9))
	# tucked feet with pale claws, inside the curl
	for k in [-0.35, 0.15]:
		var foot := c + Vector2(f * r * k, r * 0.12)
		ci.draw_circle(foot, r * 0.1, body.lightened(0.08))
		for j in 3:
			ci.draw_line(foot, foot + Vector2(f * r * (0.06 + 0.05 * float(j)), -r * 0.12), plate, 1.4, true)
	# the body itself: outline pass, then fill
	for i in n:
		ci.draw_line(pts[i], pts[i + 1], ink, float(widths[i]) + 4.0, true)
		ci.draw_circle(pts[i + 1], (float(widths[i + 1]) + 4.0) * 0.5, ink)
	for i in n:
		ci.draw_line(pts[i], pts[i + 1], body, float(widths[i]), true)
		ci.draw_circle(pts[i + 1], float(widths[i + 1]) * 0.5, body)
	# a paler belly line on the inside of the curve
	for i in range(1, n):
		var inner: Vector2 = pts[i] - dirs[i] * float(widths[i]) * 0.3
		var inner2: Vector2 = pts[i + 1] - dirs[i + 1] * float(widths[i + 1]) * 0.3
		ci.draw_line(inner, inner2, Color(0.32, 0.29, 0.38), float(widths[i]) * 0.22, true)
	# banded plates: one ring of scale per segment, each a flat shield on the
	# outside of the curve with a short blunt point, not a spike
	for i in range(1, n + 1):
		var d: Vector2 = dirs[i]
		var w: float = float(widths[i])
		var side := d.orthogonal() * w * 0.42
		var base: Vector2 = pts[i] + d * w * 0.18
		poly(ci, PackedVector2Array([base + side, base + d * w * 0.42 + side * 0.7, base + d * w * 0.58,
			base + d * w * 0.42 - side * 0.7, base - side]), plate, 1.3)
		ci.draw_line(base + side * 0.8, base - side * 0.8, plate_dark, 1.4, true)
	# wings folded flat along the top of the back, membrane and a finger bone
	var w0: Vector2 = c + Vector2(cos(deg_to_rad(-60.0)) * f, sin(deg_to_rad(-60.0))) * ring * 1.15
	var w1: Vector2 = c + Vector2(cos(deg_to_rad(-150.0)) * f, sin(deg_to_rad(-150.0))) * ring * 1.25
	var wtip: Vector2 = c + Vector2(cos(deg_to_rad(-170.0)) * f, sin(deg_to_rad(-170.0))) * ring * 1.55
	var wtop: Vector2 = c + Vector2(cos(deg_to_rad(-100.0)) * f, sin(deg_to_rad(-100.0))) * ring * 1.55
	var membrane := Color(0.3, 0.22, 0.38)
	poly(ci, PackedVector2Array([w0, wtop, wtip, w1]), membrane, 1.8)
	ci.draw_line(w0, wtip, membrane.lightened(0.2), 1.6, true)
	ci.draw_line(w0.lerp(wtop, 0.5), w1.lerp(wtip, 0.6), membrane.darkened(0.3), 1.2, true)
	# the head at the front, bowed down over the tail tip, eye shut
	var head := c + Vector2(cos(deg_to_rad(-12.0)) * f, sin(deg_to_rad(-12.0))) * ring * 1.12
	var snout: Vector2 = pts[n] + Vector2(f * r * 0.08, -r * 0.04)
	var face := body.lightened(0.14)
	poly(ci, PackedVector2Array([head + Vector2(-f * r * 0.12, -r * 0.12), head + Vector2(f * r * 0.24, -r * 0.08),
		snout + Vector2(f * r * 0.1, 0.0), snout + Vector2(-f * r * 0.06, -r * 0.02)]), face, 1.8)
	ellipse(ci, head, r * 0.32, r * 0.26, face, 2.0)
	# scale tiles on the crown of the head
	for k in 3:
		ci.draw_arc(head + Vector2(f * r * (0.1 * float(k) - 0.1), -r * 0.04), r * 0.07, PI, TAU, 6, plate_dark, 1.2, true)
	# plated brow and two swept-back horns
	for k in 3:
		var hb := head + Vector2(-f * r * (0.08 * float(k) - 0.06), -r * 0.17)
		poly(ci, PackedVector2Array([hb + Vector2(-f * r * 0.06, 0.0), hb + Vector2(-f * r * 0.16, -r * (0.12 + 0.05 * float(k))),
			hb + Vector2(f * r * 0.05, 0.0)]), plate, 1.2)
	ci.draw_arc(head + Vector2(f * r * 0.04, -r * 0.02), r * 0.08, 0.25, PI - 0.25, 8, Color(0.05, 0.05, 0.07), 2.0, true)


static func hedgehog(ci: CanvasItem, r: float, facing: float, t: float, curled: bool, ink_col: Color = OUTLINE) -> void:
	ink = ink_col
	var body := Color(0.66, 0.52, 0.38)
	var spike := Color(0.32, 0.26, 0.2)
	var belly := Color(0.82, 0.72, 0.58)
	if curled:
		for i in 12:
			var a := TAU * float(i) / 12.0
			var base := Vector2(cos(a), sin(a)) * r * 0.85
			var tip := Vector2(cos(a), sin(a)) * r * 1.55
			var side := Vector2(-sin(a), cos(a)) * r * 0.17
			poly(ci, PackedVector2Array([base + side, tip, base - side]), spike, 1.0)
		circle(ci, Vector2.ZERO, r * 0.85, body)
		ci.draw_circle(Vector2(r * 0.28 * facing, -r * 0.08), r * 0.13, Color(0.12, 0.1, 0.14))
	else:
		ellipse(ci, Vector2(0, 0), r * 1.05, r * 0.75, body)
		ellipse(ci, Vector2(r * 0.2 * facing, r * 0.22), r * 0.7, r * 0.42, belly, 0.0)
		for i in 5:
			var p := Vector2(-r * 0.6 + float(i) * r * 0.3, -r * 0.5)
			poly(ci, PackedVector2Array([
				p + Vector2(-r * 0.13, 0), p + Vector2(0, -r * 0.55), p + Vector2(r * 0.13, 0)]), spike, 1.0)
		poly(ci, PackedVector2Array([
			Vector2(r * 0.85 * facing, -r * 0.18), Vector2(r * 1.5 * facing, 0),
			Vector2(r * 0.85 * facing, r * 0.22)]), body, 1.4)
		ci.draw_circle(Vector2(r * 0.7 * facing, -r * 0.25), r * 0.12, Color(0.12, 0.1, 0.14))
	ink = OUTLINE


static func _zombie(ci: CanvasItem, r: float, t: float, facing: float) -> void:
	var sway := sin(t * 3.0) * r * 0.07
	var skin := Color(0.55, 0.72, 0.42)
	var dark := Color(0.34, 0.48, 0.3)
	var cloth := Color(0.45, 0.36, 0.5)
	ci.draw_line(Vector2(r * 0.15 * facing, -r * 0.05 + sway), Vector2(r * 1.15 * facing, -r * 0.22 + sway), dark, r * 0.26, true)
	ci.draw_line(Vector2(r * 0.15 * facing, r * 0.14 + sway), Vector2(r * 1.05 * facing, r * 0.06 + sway), dark, r * 0.24, true)
	ci.draw_line(Vector2(-r * 0.25, r * 0.75 + sway), Vector2(-r * 0.35, r * 1.15 + sway), dark, r * 0.24, true)
	ci.draw_line(Vector2(r * 0.25, r * 0.75 + sway), Vector2(r * 0.35, r * 1.15 + sway), dark, r * 0.24, true)
	ellipse(ci, Vector2(0, r * 0.3 + sway), r * 0.58, r * 0.62, cloth)
	circle(ci, Vector2(0, -r * 0.55 + sway), r * 0.48, skin)
	ci.draw_circle(Vector2(-r * 0.17, -r * 0.58 + sway), r * 0.12, Color(0.12, 0.1, 0.14))
	ci.draw_circle(Vector2(r * 0.17, -r * 0.58 + sway), r * 0.12, Color(0.12, 0.1, 0.14))
	ci.draw_line(Vector2(-r * 0.16, -r * 0.34 + sway), Vector2(r * 0.16, -r * 0.34 + sway), Color(0.25, 0.2, 0.24), 2.0, true)
	ci.draw_line(Vector2(-r * 0.3, -r * 0.78 + sway), Vector2(r * 0.32, -r * 0.7 + sway), Color(0.26, 0.32, 0.22), 1.6, true)


static func bird(ci: CanvasItem, r: float, facing: float, t: float, lead: bool, ink_col: Color = OUTLINE) -> void:
	ink = ink_col
	# Two real Hawaiian honeycreepers, side view, in flight. The lead is the
	# 'i'iwi: scarlet, black wings and tail with a white edge on the wing, a long
	# salmon sickle bill, orange legs. The rest are a yellow-green honeycreeper:
	# golden head, olive wings and tail, a dark mask at the bill, a long thin
	# black sickle bill.
	var f := facing if absf(facing) > 0.01 else 1.0
	var P := func(x: float, y: float) -> Vector2: return Vector2(x * f * r, y * r)
	var lift: float = sin(t * 16.0)
	var body: Color
	var head: Color
	var belly: Color
	var wing: Color
	var tail: Color
	var bill_col: Color
	var leg_col: Color
	if lead:
		body = Color(0.88, 0.14, 0.1)
		head = Color(0.95, 0.24, 0.12)
		belly = Color(0.94, 0.24, 0.13)
		wing = Color(0.1, 0.09, 0.11)
		tail = Color(0.08, 0.07, 0.09)
		bill_col = Color(0.95, 0.5, 0.38)
		leg_col = Color(0.96, 0.52, 0.24)
	else:
		body = Color(0.72, 0.78, 0.16)
		head = Color(0.92, 0.84, 0.14)
		belly = Color(0.93, 0.9, 0.36)
		wing = Color(0.42, 0.46, 0.17)
		tail = Color(0.3, 0.33, 0.14)
		bill_col = Color(0.12, 0.11, 0.12)
		leg_col = Color(0.18, 0.17, 0.18)
	# the far wing, behind everything
	poly(ci, PackedVector2Array([P.call(0.15, -0.25), P.call(-0.5, -1.02 - 0.45 * lift),
		P.call(-0.68, -0.86 - 0.4 * lift), P.call(-0.35, -0.05)]), wing.darkened(0.25), 1.4)
	# the tail: a long narrow wedge
	poly(ci, PackedVector2Array([P.call(-0.6, -0.18), P.call(-1.62, -0.36), P.call(-1.7, -0.08),
		P.call(-0.6, 0.18)]), tail, 1.5)
	# legs tucked under in flight
	var lw: float = maxf(1.0, r * 0.09)
	ci.draw_line(P.call(0.12, 0.5), P.call(-0.12, 0.74), leg_col, lw, true)
	ci.draw_line(P.call(-0.08, 0.5), P.call(-0.32, 0.72), leg_col, lw, true)
	# body, belly, head
	ellipse(ci, Vector2.ZERO, r * 0.95, r * 0.62, body)
	ellipse(ci, P.call(0.18, 0.2), r * 0.6, r * 0.34, belly, 0.0)
	circle(ci, P.call(0.78, -0.36), r * 0.47, head)
	# the bill: long and thin, sweeping out and down in a sickle (an outer and
	# an inner quadratic curve meeting at the point)
	var bill := PackedVector2Array()
	var base_top := Vector2(1.12, -0.44)
	var base_bot := Vector2(1.14, -0.24)
	var tip := Vector2(2.12, 0.42)
	for i in 9:
		var u := float(i) / 8.0
		bill.append(base_top.lerp(Vector2(1.9, -0.5), u).lerp(Vector2(1.9, -0.5).lerp(tip, u), u))
	for i in 9:
		var u := float(i) / 8.0
		bill.append(tip.lerp(Vector2(1.7, -0.22), u).lerp(Vector2(1.7, -0.22).lerp(base_bot, u), u))
	for i in bill.size():
		bill[i] = P.call(bill[i].x, bill[i].y)
	poly(ci, bill, bill_col, 1.3)
	if not lead:
		# the dark mask from the eye down to the bill
		ci.draw_colored_polygon(PackedVector2Array([P.call(0.8, -0.5), P.call(1.14, -0.46),
			P.call(1.14, -0.22), P.call(0.9, -0.3)]), Color(0.12, 0.12, 0.08))
	ci.draw_circle(P.call(0.88, -0.44), r * 0.14, Color(0.08, 0.07, 0.09))
	ci.draw_circle(P.call(0.92, -0.49), r * 0.05, Color(1, 1, 1))
	# the near wing, over the body
	var wpts := PackedVector2Array([P.call(0.32, -0.22), P.call(-0.6, -0.98 - 0.6 * lift),
		P.call(-0.8, -0.78 - 0.55 * lift), P.call(-0.4, 0.2)])
	poly(ci, wpts, wing, 1.5)
	if lead:
		# the 'i'iwi's white wing edge
		ci.draw_line(P.call(0.22, 0.02), P.call(-0.38, 0.14), Color(0.97, 0.96, 0.93), maxf(1.0, r * 0.1), true)
	else:
		# a couple of darker feather lines across the olive
		for k in 2:
			var a: Vector2 = wpts[0].lerp(wpts[3], 0.35 + 0.3 * float(k))
			var b: Vector2 = wpts[1].lerp(wpts[2], 0.35 + 0.3 * float(k))
			ci.draw_line(a.lerp(b, 0.15), a.lerp(b, 0.8), wing.darkened(0.35), maxf(1.0, r * 0.06), true)
	ink = OUTLINE


static func tower(ci: CanvasItem, w: float, h: float, team_color: Color, hurt: float = 0.0, crown: bool = false, ink_col: Color = OUTLINE) -> void:
	ink = ink_col
	var half := Vector2(w, h) * 0.5
	var body := Rect2(-half, Vector2(w, h))
	rect_outlined(ci, body, team_color)
	# crenellations
	var n := 4
	for i in n:
		var cw := w / float(n) * 0.55
		var x := -half.x + w / float(n) * (float(i) + 0.225)
		rect_outlined(ci, Rect2(x, -half.y - h * 0.16, cw, h * 0.18), team_color.lightened(0.08), 2.0)
	# stone band
	ci.draw_rect(Rect2(-half.x, half.y - h * 0.28, w, h * 0.16), Color(0, 0, 0, 0.18), true)
	# window
	ci.draw_rect(Rect2(-w * 0.12, -h * 0.15, w * 0.24, h * 0.26), Color(0.12, 0.1, 0.16), true)
	if crown:
		poly(ci, PackedVector2Array([
			Vector2(-w * 0.28, -half.y - h * 0.2), Vector2(-w * 0.14, -half.y - h * 0.42),
			Vector2(0, -half.y - h * 0.22), Vector2(w * 0.14, -half.y - h * 0.42),
			Vector2(w * 0.28, -half.y - h * 0.2)]), Color(0.98, 0.82, 0.3), 2.0)
	ci.draw_rect(Rect2(-half.x + 3, -half.y + 4, w * 0.18, h * 0.7), Color(1, 1, 1, 0.16), true)
	if hurt > 0.0:
		ci.draw_rect(body, Color(1, 1, 1, clampf(hurt, 0.0, 0.5)), true)
	ink = OUTLINE


## The outline of an 8/2 eight-pointed star (two squares, one turned 45
## degrees) with tips `tip_r` from the centre and no inner lines: 16 points,
## tips alternating with the notches where the squares' edges cross.
static func star8_points(c: Vector2, tip_r: float) -> PackedVector2Array:
	# a notch lies on a square's edge (tip_r * cos 45 from the centre),
	# 22.5 degrees round from that edge's middle
	var notch_r: float = tip_r * cos(PI * 0.25) / cos(PI * 0.125)
	var pts := PackedVector2Array()
	for k in 16:
		var ang: float = -PI * 0.5 + PI * 0.125 * float(k)
		pts.append(c + Vector2.from_angle(ang) * (tip_r if k % 2 == 0 else notch_r))
	return pts


## A side tower: the 8/2 star, filled in the team colour and outlined, a paler
## star inside it for a raised top, and a dark hatch in the middle. Tips sit
## `tip_r` from the centre.
static func star_tower(ci: CanvasItem, c: Vector2, tip_r: float, team_color: Color, hurt: float = 0.0,
		ink_col: Color = OUTLINE) -> void:
	ink = ink_col
	ci.draw_set_transform(c + Vector2(0, tip_r * 0.12), 0.0, Vector2(1.0, 0.6))
	ci.draw_circle(Vector2.ZERO, tip_r * 0.95, Color(0, 0, 0, 0.18))
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var outer := star8_points(c, tip_r)
	poly(ci, outer, team_color)
	ci.draw_colored_polygon(star8_points(c + Vector2(-tip_r * 0.05, -tip_r * 0.05), tip_r * 0.62),
		team_color.lightened(0.16))
	ci.draw_circle(c, tip_r * 0.2, Color(0.12, 0.1, 0.16))
	ci.draw_arc(c, tip_r * 0.2, 0.0, TAU, 20, ink, 2.0, true)
	if hurt > 0.0:
		ci.draw_colored_polygon(outer, Color(1, 1, 1, clampf(hurt, 0.0, 0.5)))
	ink = OUTLINE


## A side tower as a diamond, seen from above: a square keep turned 45 degrees
## (side `side`, so its tips sit side * 0.707 from the centre), merlons along the
## walls, a turret on each tip, a courtyard and a hatch. Centred on `c`; it sets
## and then clears the canvas transform itself. Trial art (--towers=diamond).
static func diamond_tower(ci: CanvasItem, c: Vector2, side: float, team_color: Color, hurt: float = 0.0,
		ink_col: Color = OUTLINE) -> void:
	ink = ink_col
	var hs := side * 0.5
	# ground shadow, upright
	ci.draw_set_transform(c + Vector2(0, side * 0.1), 0.0, Vector2(1.0, 0.55))
	ci.draw_circle(Vector2.ZERO, side * 0.72, Color(0, 0, 0, 0.18))
	ci.draw_set_transform(c, PI * 0.25, Vector2.ONE)
	# merlons first, so the wall overlaps their inner half
	var m := side * 0.15
	for k in 4:
		var rot := Transform2D(PI * 0.5 * float(k), Vector2.ZERO)
		for f in [-0.27, 0.0, 0.27]:
			var at: Vector2 = rot * Vector2(f * side, -hs)
			rect_outlined(ci, Rect2(at - Vector2(m, m) * 0.5, Vector2(m, m)), team_color.lightened(0.1), 2.0)
	rect_outlined(ci, Rect2(-hs, -hs, side, side), team_color)
	# light falls from the upper left: a pale wall top on two sides
	ci.draw_rect(Rect2(-hs + 3.0, -hs + 3.0, side - 6.0, side * 0.08), Color(1, 1, 1, 0.16), true)
	ci.draw_rect(Rect2(-hs + 3.0, -hs + 3.0, side * 0.08, side - 6.0), Color(1, 1, 1, 0.12), true)
	var yard := side * 0.56
	rect_outlined(ci, Rect2(-yard * 0.5, -yard * 0.5, yard, yard), team_color.darkened(0.28), 2.0)
	ci.draw_circle(Vector2.ZERO, side * 0.11, Color(0.12, 0.1, 0.16))
	ci.draw_arc(Vector2.ZERO, side * 0.11, 0.0, TAU, 16, ink, 2.0, true)
	# a round turret in each corner: the diamond's four tips. Set in so the
	# turret's rim, not its centre, is the tip: nothing pokes past the keep
	for k in 4:
		var tc: Vector2 = Transform2D(PI * 0.5 * float(k), Vector2.ZERO) * Vector2(-hs, -hs) * 0.78
		ci.draw_circle(tc, side * 0.15, team_color.lightened(0.14))
		ci.draw_arc(tc, side * 0.15, 0.0, TAU, 20, ink, 2.5, true)
		ci.draw_circle(tc, side * 0.06, team_color.darkened(0.3))
	if hurt > 0.0:
		ci.draw_rect(Rect2(-hs, -hs, side, side), Color(1, 1, 1, clampf(hurt, 0.0, 0.5)), true)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	ink = OUTLINE


## Small card-sheet icon, drawn inside a rounded card.
static func icon(ci: CanvasItem, kind: String, c: Vector2, r: float, t: float = 0.0, lead: bool = false) -> void:
	ci.draw_set_transform(c, 0.0, Vector2.ONE)
	match kind:
		"snowman":
			creature(ci, "snowman", r, 1.0, t)
		"ovomachine":
			creature(ci, "ovomachine", r, 1.0, t)
		"snowball":
			creature(ci, "snowball", r * 0.92, 1.0, t)
		"slate":
			creature(ci, "slate", r, 1.0, t)
		"alchemist":
			creature(ci, "alchemist", r, 1.0, t)
		"idol":
			creature(ci, "idol", r, 1.0, t)
		"fireball":
			creature(ci, "fireball", r * 0.85, 1.0, t)
		"firebolt":
			creature(ci, "firebolt", r * 0.85, 1.0, t)
		"hero":
			creature(ci, "hero", r, 1.0, t)
		"fu":
			creature(ci, "fu", r, 1.0, t)
		"honeycreeper":
			bird(ci, r, 1.0, t, lead)
		"zombie":
			creature(ci, "zombie", r, 1.0, t)
		"hedgehog":
			creature(ci, "hedgehog", r, 1.0, t)
		"obsidian":
			creature(ci, "obsidian", r, 1.0, t)
		"wu":
			creature(ci, "wu", r, 1.0, t)
		"magma":
			creature(ci, "magma", r, 1.0, t)
		"neko":
			# the hat and staff stand well above her: shrink to keep them on the card
			creature(ci, "neko", r * 0.75, 1.0, t)
		"ratbones":
			creature(ci, "ratbones", r, 1.0, t)
		"raptorbones":
			creature(ci, "raptorbones", r * 0.85, 1.0, t)
		"gilgamesh":
			gil_pair(ci, c, r * 0.8, t)
		"enkidu":
			creature(ci, "enkidu", r, 1.0, t)
		"mantis":
			mantis_pair(ci, c, r * 0.75, t)
		"mantisf":
			creature(ci, "mantisf", r, 1.0, t)
		"parasite1", "parasite2", "parasite3", "parasite4":
			creature(ci, kind, r * 0.9, 1.0, t)
		"dominion_puissance", "dominion_armor":
			creature(ci, kind, r * 0.85, 1.0, t)
		"elf":
			# the hood and bow stand above her: shrink a little to keep them on the card
			creature(ci, "elf", r * 0.85, 1.0, t)
		"archibald":
			# the hat feather and the peacock crest stand tall: shrink to fit
			creature(ci, "archibald", r * 0.8, 1.0, t)
		"lich":
			# the crown and the scythe's head stand tall: shrink to fit
			creature(ci, "lich", r * 0.72, 1.0, t)
		"ammit":
			# the snout and the tail reach well out: shrink to fit
			creature(ci, "ammit", r * 0.46, 1.0, t)
		"beetle":
			creature(ci, "beetle", r * 0.62, 1.0, t)
		"culverin":
			# the barrel reaches well out: shrink to fit
			creature(ci, "culverin", r * 0.62, 1.0, t)
		"mantisshrimp":
			creature(ci, "mantisshrimp", r * 0.55, 1.0, t)
		"groupers":
			creature(ci, "groupers", r * 0.9, 1.0, t)
		"scuba":
			# the gun and the fins reach out: shrink to fit
			creature(ci, "scuba", r * 0.8, 1.0, t)
		"bugssassin":
			# the blades reach out: shrink to fit
			creature(ci, "bugssassin", r * 0.7, 1.0, t)
		"rolypoly":
			creature(ci, "rolypoly", r * 0.8, 1.0, t)
		"hallucigenia":
			# tail to tentacles it is long: shrink to fit
			creature(ci, "hallucigenia", r * 0.66, 1.0, t)
		"dolphin":
			# beak to flukes it is long: shrink to fit
			creature(ci, "dolphin", r * 0.66, 1.0, t)
		"nessie":
			# the neck and the humps reach well out: shrink to fit
			creature(ci, "nessie", r * 0.62, 1.0, t)
		"shrimp":
			# the claw and the tail fan reach well out: shrink to fit
			creature(ci, "shrimp", r * 0.5, 1.0, t)
		"militia":
			creature(ci, "militia", r * 0.85, 1.0, t)
		"brawler":
			# the frill and the raised claw stand tall: shrink to keep them on the card
			creature(ci, "brawler", r * 0.8, 1.0, t)
		"ballista":
			creature(ci, "ballista", r, 1.0, t)
		"frog":
			creature(ci, "frog", r, 1.0, t)
		"phalanx":
			# the spear and crest stick out past the body: shrink to fit
			creature(ci, "phalanx", r * 0.8, 1.0, t)
		"wolves":
			creature(ci, "wolves", r * 0.85, 1.0, t)
		"meerkats":
			creature(ci, "meerkats", r, 1.0, t)
		"rodents", "rat":
			creature(ci, "rat", r * 0.85, 1.0, t)
		"drake":
			# wings spread well past the body: shrink to keep them on the card
			creature(ci, "drake", r * 0.62, 1.0, t)
		"mouse":
			creature(ci, "mouse", r * 0.85, 1.0, t)
		"ant":
			creature(ci, "ant", r, 1.0, t)
		"goatrider":
			# the rider stands well above the goat: shrink to keep him on the card
			creature(ci, "goatrider", r * 0.7, 1.0, t)
		"valkyrie":
			# horse, rider and lance are wide: shrink to fit
			creature(ci, "valkyrie", r * 0.55, 1.0, t)
		"anthill":
			creature(ci, "anthill", r, 1.0, t)
		"chicken":
			creature(ci, "chicken", r, 1.0, t)
		"penny":
			creature(ci, "penny", r, 1.0, t)
		"pen":
			creature(ci, "pen", r, 1.0, t)
		"moose":
			# long legs and a rack of antlers: shrink to keep both on the card
			creature(ci, "moose", r * 0.62, 1.0, t)
		"troll":
			# the tree reaches well past him: shrink so the crown stays on the card
			creature(ci, "troll", r * 0.55, 1.0, t)
		"laniakea":
			creature(ci, "laniakea", r, 1.0, t)
		"femme":
			creature(ci, "femme", r, 1.0, t)
		"shiesty":
			creature(ci, "shiesty", r, 1.0, t)
		"spiderling":
			creature(ci, "spiderling", r, 1.0, t)
		"spideregg":
			creature(ci, "spideregg", r, 1.0, t)
		"spider":
			creature(ci, "spider", r * 0.45, 1.0, t)
		"kraken":
			creature(ci, "kraken", r * 0.8, 1.0, t)
		"krakenarm":
			creature(ci, "krakenarm", r * 0.7, 1.0, t)
		"aphid":
			creature(ci, "aphid", r, 1.0, t)
		"lizard":
			creature(ci, "lizard", r, 1.0, t)
		"warren":
			creature(ci, "warren", r * 1.2, 1.0, t)
		"dragon":
			dragon(ci, r * 0.8, 1.0, t, false)
		_:
			circle(ci, Vector2.ZERO, r, Color.MAGENTA)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
