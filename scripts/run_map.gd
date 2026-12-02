extends Control

## The run between fights (scenes/run_map.tscn): the act's map and every room
## that is not a fight. State lives in the Run autoload (run_state.gd); this
## only shows it and passes clicks on.
##
## * A new run opens on the picks: your commander (each shown with its own
##   relic), then one more relic from every relic but the commanders' own.
## * The map: floor 1 at the bottom, the boss at the top. The rooms you can step
##   into next pulse; a fight room changes to the arena, which comes back here
##   after the card reward.
## * The rooms that are not fights open a sheet over the map: the campfire (heal
##   or upgrade a card), the merchant and the ? (placeholders: read and move
##   on), the treasure (a relic), and the boss's floor (no boss yet: you did it).

const ARENA_SCENE := "res://scenes/arena.tscn"
const TITLE_SCENE := "res://scenes/title.tscn"
const RELIC_DB := preload("res://scripts/relic_db.gd")
const Settings := preload("res://scripts/settings.gd")

const BG := Color(0.1, 0.1, 0.14)
const PAPER := Color(0.93, 0.88, 0.76)
const PAPER_DARK := Color(0.8, 0.72, 0.56)
const INK := Color(0.22, 0.17, 0.13)
const INK_SOFT := Color(0.22, 0.17, 0.13, 0.35)
const GOLD := Color(1.0, 0.86, 0.55)
const TEXT := Color(0.92, 0.9, 0.84)

## the map sheet, and where its floors and columns sit on it
const SHEET := Rect2(380, 24, 840, 952)
const ROW_GAP := 86.0
const COL_GAP := 112.0
const ROOM_R := 22.0

const ROOM_NAMES := {"monster": "Monster", "elite": "Elite", "rest": "Campfire", "shop": "Merchant",
	"event": "Unknown", "treasure": "Treasure", "boss": "Boss"}

## what is open over the map: "commander", "relic" (the picks), "room" (a room
## that is not a fight), "smith" (the campfire's upgrade, choosing a card), "" (the map)
var mode := ""
var hover := ""
var buttons: Array = []
var clock := 0.0
var font: Font


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	font = ThemeDB.fallback_font
	Settings.ensure()
	if not Run.active:
		Run.start()
	_settle_mode()


func _settle_mode() -> void:
	if Run.picking:
		mode = "relic" if Run.picked_commander else "commander"
	elif not Run.room_done or Run.won_run:
		mode = "room"
	else:
		mode = ""
	queue_redraw()


func _process(delta: float) -> void:
	clock += delta
	queue_redraw()


func my_color() -> Color:
	if bool(Settings.commander[0]):
		return Arena.commander_color(Run.ability)
	return Settings.side_color(0)


# -------------------------------------------------------------------- input

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		hover = _button_at(event.position)
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var id := _button_at(event.position)
		if id != "":
			_press(id)
		accept_event()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if mode == "smith" and (event.keycode == KEY_ESCAPE or event.keycode == KEY_BACKSPACE):
			mode = "room"
			get_viewport().set_input_as_handled()


func _button_at(p: Vector2) -> String:
	# the last drawn is on top
	for i in range(buttons.size() - 1, -1, -1):
		if (buttons[i]["rect"] as Rect2).has_point(p):
			return String(buttons[i]["id"])
	return ""


func _press(id: String) -> void:
	var parts := id.split(":")
	match String(parts[0]):
		"cmd":
			Run.choose_commander(String(parts[1]))
			_settle_mode()
		"relic":
			Run.choose_relic(String(parts[1]))
			_settle_mode()
		"room":
			var t := Run.enter(int(parts[1]))
			if Run.is_fight(t):
				get_tree().change_scene_to_file(ARENA_SCENE)
				return
			_settle_mode()
		"go_on":
			Run.finish_room()
			_settle_mode()
		"rest":
			Run.rest_heal()
			_settle_mode()
		"smith":
			mode = "smith"
		"smith_back":
			mode = "room"
		"up":
			Run.rest_upgrade(int(parts[1]))
			_settle_mode()
		"new_run":
			Run.start()
			_settle_mode()
		"title":
			Run.stop()
			Run.menu_choice = ""
			get_tree().change_scene_to_file(TITLE_SCENE)
	hover = ""


# ------------------------------------------------------------------ drawing

func _draw() -> void:
	buttons = []
	draw_rect(Rect2(Vector2.ZERO, size), BG)
	if mode == "commander":
		_draw_pick_commander()
		return
	if mode == "relic":
		_draw_pick_relic()
		return
	_draw_side_panel()
	_draw_map()
	_draw_legend()
	_button(Rect2(24, size.y - 58, 150, 36), "Title screen", "title", Color(0.6, 0.62, 0.7))
	if mode == "room":
		_draw_room()
	elif mode == "smith":
		_draw_smith()


## A button: its rect is clickable until the next redraw.
func _button(r: Rect2, label: String, id: String, ink: Color, sz: int = 16, fill := Color(0.14, 0.13, 0.18)) -> void:
	var hot := hover == id
	var sb := StyleBoxFlat.new()
	sb.bg_color = fill.lerp(ink, 0.25) if hot else fill
	sb.border_color = ink
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(6)
	draw_style_box(sb, r)
	draw_string(font, Vector2(r.position.x, r.get_center().y + float(sz) * 0.36), label, HORIZONTAL_ALIGNMENT_CENTER,
		r.size.x, sz, ink.lightened(0.25) if hot else ink)
	buttons.append({"rect": r, "id": id})


func _title(text: String, y: float, sz: int = 34, col := GOLD) -> void:
	draw_string(font, Vector2(0, y), text, HORIZONTAL_ALIGNMENT_CENTER, size.x, sz, col)


## Wrapped text in a box, returning the height used.
func _para(text: String, r: Rect2, sz: int, col: Color, align := HORIZONTAL_ALIGNMENT_CENTER) -> float:
	draw_multiline_string(font, Vector2(r.position.x, r.position.y + float(sz)), text, align, r.size.x, sz, -1, col)
	var lines := font.get_multiline_string_size(text, align, r.size.x, sz).y
	return lines


# --------------------------------------------------------------- the picks

func _draw_pick_commander() -> void:
	_title("Choose your commander", 110)
	draw_string(font, Vector2(0, 148), "It leads every fight of the run and brings its own relic.",
		HORIZONTAL_ALIGNMENT_CENTER, size.x, 18, TEXT)
	var n := Arena.ABILITIES.size()
	var w := 330.0
	var gap := 30.0
	var x0 := size.x * 0.5 - (w * n + gap * (n - 1)) * 0.5
	for i in n:
		var kind := String(Arena.ABILITIES[i])
		var r := Rect2(x0 + (w + gap) * i, 200, w, 640)
		var id := "cmd:" + kind
		var hot := hover == id
		var col := Arena.commander_color(kind)
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.15, 0.14, 0.2) if not hot else Color(0.2, 0.18, 0.26)
		sb.border_color = col if hot else col.darkened(0.35)
		sb.set_border_width_all(4 if hot else 3)
		sb.set_corner_radius_all(12)
		draw_style_box(sb, r.grow(6.0 if hot else 0.0))
		buttons.append({"rect": r, "id": id})
		draw_string(font, Vector2(r.position.x, r.position.y + 50), Arena.commander_name(kind), HORIZONTAL_ALIGNMENT_CENTER,
			w, 28, col.lightened(0.35))
		# the commander himself, larger than on his tower
		draw_set_transform(Vector2(r.get_center().x, r.position.y + 210), 0.0, Vector2.ONE)
		DDArt.commander(self, kind, 78.0, clock, hot, col)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		var rid := String(RELIC_DB.starter_for(kind))
		if rid != "":
			var c := Vector2(r.get_center().x, r.position.y + 380)
			DDArt.relic_medal(self, rid, c, 32.0, 0.0, -1, 0.0, clock)
			draw_string(font, Vector2(r.position.x, c.y + 62), RELIC_DB.relic_name(rid), HORIZONTAL_ALIGNMENT_CENTER,
				w, 21, GOLD)
			_para(String(RELIC_DB.get_relic(rid).get("text", "")), Rect2(r.position.x + 22, c.y + 76, w - 44, 200), 16, TEXT)


func _draw_pick_relic() -> void:
	_title("Choose a relic to start with", 110)
	draw_string(font, Vector2(0, 148), "%s brings %s; pick one more." % [Arena.commander_name(Run.ability),
		RELIC_DB.relic_name(String(RELIC_DB.starter_for(Run.ability)))], HORIZONTAL_ALIGNMENT_CENTER, size.x, 18, TEXT)
	var ids: Array = Run.start_relic_choices()
	var cols := 4
	var w := 330.0
	var h := 300.0
	var gap := 30.0
	var x0 := size.x * 0.5 - (w * cols + gap * (cols - 1)) * 0.5
	for i in ids.size():
		var rid := String(ids[i])
		var r := Rect2(x0 + (w + gap) * (i % cols), 200 + (h + gap) * float(i / cols), w, h)
		var id := "relic:" + rid
		var hot := hover == id
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.15, 0.14, 0.2) if not hot else Color(0.2, 0.18, 0.26)
		sb.border_color = GOLD if hot else GOLD.darkened(0.5)
		sb.set_border_width_all(3)
		sb.set_corner_radius_all(12)
		draw_style_box(sb, r.grow(5.0 if hot else 0.0))
		buttons.append({"rect": r, "id": id})
		var c := Vector2(r.get_center().x, r.position.y + 70)
		DDArt.relic_medal(self, rid, c, 38.0, 0.0, -1, 0.0, clock)
		draw_string(font, Vector2(r.position.x, r.position.y + 146), RELIC_DB.relic_name(rid), HORIZONTAL_ALIGNMENT_CENTER,
			w, 22, GOLD)
		_para(String(RELIC_DB.get_relic(rid).get("text", "")), Rect2(r.position.x + 22, r.position.y + 162, w - 44, 120), 16, TEXT)


# ----------------------------------------------------------------- the map

## Where room (y, x) sits on the sheet: floor 1 at the bottom, each nudged a
## little off the grid (the same nudge every time) so the map reads hand-drawn.
func room_pos(y: int, x: int) -> Vector2:
	if y >= Run.ROWS:
		return Vector2(SHEET.get_center().x, SHEET.position.y + 74)
	var base := Vector2(SHEET.get_center().x + (float(x) - (Run.MAP_W - 1) * 0.5) * COL_GAP,
		SHEET.end.y - 58 - float(y) * ROW_GAP)
	var h := absi(hash("%d:%d:%d" % [Run.run_seed, y, x]))
	return base + Vector2(float(h % 29) - 14.0, float((h / 29) % 21) - 10.0)


func _draw_map() -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = PAPER
	sb.border_color = PAPER_DARK
	sb.set_border_width_all(6)
	sb.set_corner_radius_all(10)
	sb.shadow_color = Color(0, 0, 0, 0.45)
	sb.shadow_size = 10
	draw_style_box(sb, SHEET)
	var mine := my_color()
	var next: Array = Run.next_rooms() if mode == "" else []
	# paths first: dotted, the ones you walked solid in your colour
	for y in Run.ROWS:
		for x in Run.map[y]:
			var a := room_pos(y, int(x))
			var tos: Array = Run.map[y][x]["next"] if y < Run.ROWS - 1 else [-1]
			for nx in tos:
				var b := room_pos(y + 1, int(nx))
				var walked := _walked(Vector2i(int(x), y), Vector2i(int(nx), y + 1))
				_path_line(a, b, mine.darkened(0.15) if walked else INK_SOFT, walked)
	# the rooms
	for y in Run.ROWS:
		for x in Run.map[y]:
			var c := room_pos(y, int(x))
			var t := String(Run.map[y][x]["type"])
			var here := Run.pos == Vector2i(int(x), y)
			var been := Run.path.has(Vector2i(int(x), y))
			var can := Run.pos.y == y - 1 and next.has(int(x))
			_room(c, t, ROOM_R, here, been, can, "room:%d" % int(x) if can else "")
	# the boss
	var bc := room_pos(Run.ROWS, 0)
	var boss_can := next.has(-1)
	_room(bc, "boss", 46.0, Run.won_run, Run.won_run, boss_can, "room:-1" if boss_can else "")
	# floor numbers down the sheet's left edge
	for y in Run.FLOORS:
		var fy := room_pos(y, 0).y if y < Run.ROWS else bc.y
		if y < Run.ROWS:
			fy = SHEET.end.y - 58 - float(y) * ROW_GAP
		draw_string(font, Vector2(SHEET.position.x + 14, fy + 6), str(y + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 15,
			INK.lerp(PAPER, 0.45))
	# the hovered room's name
	if hover.begins_with("room:"):
		var hx := int(hover.substr(5))
		var hy := Run.pos.y + 1
		var t2 := "boss" if hx < 0 else Run.room_type_at(hy, hx)
		var p := room_pos(hy, hx) + Vector2(0, -(58.0 if hx < 0 else 36.0))
		var label := String(ROOM_NAMES.get(t2, t2))
		var tw := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x + 20
		var tr := Rect2(p.x - tw * 0.5, p.y - 22, tw, 26)
		draw_rect(tr, Color(0.12, 0.1, 0.14, 0.92))
		draw_string(font, Vector2(tr.position.x, tr.position.y + 19), label, HORIZONTAL_ALIGNMENT_CENTER, tw, 16, GOLD)


func _walked(a: Vector2i, b: Vector2i) -> bool:
	for i in Run.path.size() - 1:
		if Run.path[i] == a and Run.path[i + 1] == b:
			return true
	if b.y >= Run.ROWS and Run.won_run and not Run.path.is_empty():
		return Run.path[-1] == a
	return false


func _path_line(a: Vector2, b: Vector2, col: Color, solid: bool) -> void:
	var from := a.move_toward(b, ROOM_R + 4)
	var to := b.move_toward(a, ROOM_R + 4)
	if solid:
		draw_line(from, to, col, 4.0, true)
		return
	var d := from.distance_to(to)
	var n := int(d / 11.0)
	for i in n:
		var p := from.lerp(to, (float(i) + 0.5) / float(maxi(1, n)))
		draw_circle(p, 2.2, col)


## One room: a disc with the type's mark. `here` is where you stand; `been`, a
## room behind you; `can`, one you may step into (it pulses and is a button).
func _room(c: Vector2, t: String, r: float, here: bool, been: bool, can: bool, id: String) -> void:
	var mine := my_color()
	var pulse := 0.5 + 0.5 * sin(clock * 4.0)
	if can:
		var grow := 1.0 + (0.14 if hover == id else 0.0)
		r *= grow
		draw_arc(c, r + 7.0 + 3.0 * pulse, 0.0, TAU, 40, Color(mine.r, mine.g, mine.b, 0.5 + 0.4 * pulse), 3.0, true)
		buttons.append({"rect": Rect2(c - Vector2(r + 8, r + 8), Vector2(r + 8, r + 8) * 2.0), "id": id})
	var face := PAPER.lightened(0.35) if (can or here) else PAPER.darkened(0.04)
	draw_circle(c, r + 2.0, INK if (can or here or been) else INK_SOFT)
	draw_circle(c, r, face)
	if been:
		draw_circle(c, r, Color(mine.r, mine.g, mine.b, 0.28))
	var ink := INK if (can or here or been or Run.pos.y < 0) else INK.lerp(PAPER, 0.35)
	_mark(c, t, r * 0.62, ink)
	if here:
		draw_arc(c, r + 6.0, 0.0, TAU, 40, mine, 4.0, true)


## Each room type's mark, drawn in `ink` inside radius r.
func _mark(c: Vector2, t: String, r: float, ink: Color) -> void:
	match t:
		"monster":
			# crossed swords
			for s in [-1.0, 1.0]:
				var a := c + Vector2(-r * 0.85 * s, r * 0.85)
				var b := c + Vector2(r * 0.85 * s, -r * 0.85)
				draw_line(a, b, ink, r * 0.2, true)
				var g := a.lerp(b, 0.25)
				var across := (b - a).normalized().orthogonal() * r * 0.35
				draw_line(g - across, g + across, ink, r * 0.18, true)
		"elite":
			# a horned head, in red
			var red := Color(0.72, 0.14, 0.12)
			draw_colored_polygon(PackedVector2Array([c + Vector2(-r * 0.55, -r * 0.2), c + Vector2(-r * 1.0, -r * 1.0),
				c + Vector2(-r * 0.2, -r * 0.5)]), red)
			draw_colored_polygon(PackedVector2Array([c + Vector2(r * 0.55, -r * 0.2), c + Vector2(r * 1.0, -r * 1.0),
				c + Vector2(r * 0.2, -r * 0.5)]), red)
			draw_circle(c + Vector2(0, r * 0.1), r * 0.7, red)
			draw_circle(c + Vector2(-r * 0.28, 0), r * 0.14, PAPER)
			draw_circle(c + Vector2(r * 0.28, 0), r * 0.14, PAPER)
			draw_line(c + Vector2(-r * 0.3, r * 0.42), c + Vector2(r * 0.3, r * 0.42), PAPER, r * 0.1, true)
		"rest":
			# a campfire: two crossed logs and a flame
			draw_line(c + Vector2(-r * 0.9, r * 0.85), c + Vector2(r * 0.9, r * 0.45), ink, r * 0.22, true)
			draw_line(c + Vector2(r * 0.9, r * 0.85), c + Vector2(-r * 0.9, r * 0.45), ink, r * 0.22, true)
			var fl := Color(0.92, 0.45, 0.1)
			draw_colored_polygon(PackedVector2Array([c + Vector2(0, -r * 1.0), c + Vector2(r * 0.5, r * 0.1),
				c + Vector2(r * 0.35, r * 0.5), c + Vector2(-r * 0.35, r * 0.5), c + Vector2(-r * 0.5, r * 0.1)]), fl)
			draw_colored_polygon(PackedVector2Array([c + Vector2(0, -r * 0.35), c + Vector2(r * 0.22, r * 0.25),
				c + Vector2(-r * 0.22, r * 0.25)]), Color(1.0, 0.85, 0.3))
		"shop":
			DDArt.coin(self, c, r * 0.85)
		"event":
			draw_string(font, Vector2(c.x - r, c.y + r * 0.72), "?", HORIZONTAL_ALIGNMENT_CENTER, r * 2.0,
				int(r * 2.1), ink)
		"treasure":
			# a chest
			var body := Rect2(c + Vector2(-r * 0.9, -r * 0.1), Vector2(r * 1.8, r * 0.95))
			draw_rect(body, Color(0.55, 0.33, 0.14))
			draw_rect(Rect2(c + Vector2(-r * 0.9, -r * 0.7), Vector2(r * 1.8, r * 0.55)), Color(0.66, 0.42, 0.18))
			draw_rect(Rect2(c + Vector2(-r * 0.9, -r * 0.7), Vector2(r * 1.8, r * 1.55)), ink, false, maxf(1.5, r * 0.1))
			draw_line(c + Vector2(-r * 0.9, -r * 0.12), c + Vector2(r * 0.9, -r * 0.12), ink, maxf(1.5, r * 0.1))
			draw_rect(Rect2(c + Vector2(-r * 0.16, -r * 0.3), Vector2(r * 0.32, r * 0.4)), Color(0.95, 0.78, 0.3))
		"boss":
			# a crowned skull, and the word under it
			draw_circle(c + Vector2(0, r * 0.05), r * 0.62, ink)
			draw_rect(Rect2(c + Vector2(-r * 0.38, r * 0.45), Vector2(r * 0.76, r * 0.3)), ink)
			draw_circle(c + Vector2(-r * 0.24, 0), r * 0.16, PAPER)
			draw_circle(c + Vector2(r * 0.24, 0), r * 0.16, PAPER)
			var cr := Color(0.86, 0.68, 0.18)
			draw_colored_polygon(PackedVector2Array([c + Vector2(-r * 0.55, -r * 0.5), c + Vector2(-r * 0.55, -r * 0.95),
				c + Vector2(-r * 0.25, -r * 0.7), c + Vector2(0, -r * 1.05), c + Vector2(r * 0.25, -r * 0.7),
				c + Vector2(r * 0.55, -r * 0.95), c + Vector2(r * 0.55, -r * 0.5)]), cr)


func _draw_legend() -> void:
	var x := SHEET.end.x + 40
	var y := 120.0
	draw_string(font, Vector2(x, y), "LEGEND", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, GOLD)
	y += 36
	for t in ["monster", "elite", "rest", "shop", "event", "treasure"]:
		draw_circle(Vector2(x + 20, y), 20, PAPER)
		_mark(Vector2(x + 20, y), t, 12.0, INK)
		draw_string(font, Vector2(x + 52, y + 6), String(ROOM_NAMES[t]), HORIZONTAL_ALIGNMENT_LEFT, -1, 17, TEXT)
		y += 52
	y += 20
	var hint := "Pick a room on floor 1 to begin." if Run.pos.y < 0 else "Pick the next room."
	if Run.pos.y >= Run.ROWS - 1:
		hint = "The boss awaits."
	_para(hint, Rect2(x, y, 300, 80), 16, TEXT.darkened(0.15), HORIZONTAL_ALIGNMENT_LEFT)


## Your commander, your towers' HP, your relics and your deck, down the left.
func _draw_side_panel() -> void:
	var x := 24.0
	var w := SHEET.position.x - 48.0
	var mine := my_color()
	draw_string(font, Vector2(x, 54), "FLOOR %d / %d" % [maxi(0, Run.pos.y + 1), Run.FLOORS], HORIZONTAL_ALIGNMENT_LEFT,
		-1, 22, GOLD)
	draw_string(font, Vector2(x, 92), Arena.commander_name(Run.ability), HORIZONTAL_ALIGNMENT_LEFT, -1, 20, mine.lightened(0.3))
	draw_set_transform(Vector2(x + w * 0.5, 212), 0.0, Vector2.ONE)
	DDArt.commander(self, Run.ability, 52.0, clock, false, mine)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var y := 296.0
	_bar(Rect2(x, y, w, 22), Run.commander_hp / Run.COMMANDER_MAX, "Commander  %d / %d" % [int(ceilf(Run.commander_hp)),
		int(Run.COMMANDER_MAX)], Color(0.82, 0.22, 0.2))
	y += 34
	for i in 2:
		var hp := float(Run.side_hp[i])
		var frac := 1.0 if hp < 0.0 else hp / 250.0
		_bar(Rect2(x, y, w, 16), frac, "%s tower  %d / 250" % ["Left" if i == 0 else "Right", 250 if hp < 0.0 else int(ceilf(hp))],
			Color(0.5, 0.56, 0.68), 13)
		y += 24
	y += 22
	draw_string(font, Vector2(x, y), "RELICS", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, GOLD)
	y += 16
	for i in Run.relics.size():
		var rid := String(Run.relics[i])
		var c := Vector2(x + 18, y + 20 + float(i) * 44)
		DDArt.relic_medal(self, rid, c, 17.0, 0.0, -1, 0.0, clock)
		draw_string(font, Vector2(x + 44, c.y + 6), RELIC_DB.relic_name(rid), HORIZONTAL_ALIGNMENT_LEFT, w - 44, 15, TEXT)
	y += 20 + float(Run.relics.size()) * 44 + 10
	var ups := 0
	for u in Run.deck_up:
		if bool(u):
			ups += 1
	draw_string(font, Vector2(x, y), "DECK  %d cards%s" % [Run.deck.size(), ("  (%d upgraded)" % ups) if ups > 0 else ""],
		HORIZONTAL_ALIGNMENT_LEFT, -1, 16, GOLD)


func _bar(r: Rect2, frac: float, label: String, col: Color, sz: int = 14) -> void:
	draw_rect(r, Color(0.06, 0.06, 0.08))
	draw_rect(Rect2(r.position, Vector2(r.size.x * clampf(frac, 0.0, 1.0), r.size.y)), col)
	draw_rect(r, Color(0, 0, 0), false, 1.5)
	draw_string(font, Vector2(r.position.x + 6, r.position.y + r.size.y * 0.5 + float(sz) * 0.36), label,
		HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 12, sz, Color(1, 1, 1))


# ------------------------------------------------------------------ rooms

## The sheet over the map for a room that is not a fight.
func _draw_room() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.04, 0.04, 0.06, 0.62))
	var t := "boss" if Run.won_run else Run.room_type()
	var box := Rect2(size.x * 0.5 - 330, 230, 660, 480)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.14, 0.13, 0.19)
	sb.border_color = GOLD.darkened(0.3)
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(14)
	sb.shadow_color = Color(0, 0, 0, 0.5)
	sb.shadow_size = 14
	draw_style_box(sb, box)
	var mid := box.get_center().x
	var title := String(ROOM_NAMES.get(t, t))
	var body := ""
	match t:
		"event":
			body = "Something stirs on the path ahead.\n\n(Placeholder: events are not written yet.)"
		"shop":
			body = "A merchant's stall, still being built.\n\n(Placeholder: the shop is not open yet.)"
		"treasure":
			var rid := String(Run.last.get("relic", ""))
			if rid == "":
				body = "The chest is empty: you hold every relic there is."
			else:
				body = "You found a relic."
				DDArt.relic_medal(self, rid, Vector2(mid, box.position.y + 236), 34.0, 0.0, -1, 0.0, clock)
				draw_string(font, Vector2(box.position.x, box.position.y + 302), RELIC_DB.relic_name(rid),
					HORIZONTAL_ALIGNMENT_CENTER, box.size.x, 22, GOLD)
				_para(String(RELIC_DB.get_relic(rid).get("text", "")), Rect2(box.position.x + 60, box.position.y + 312,
					box.size.x - 120, 80), 16, TEXT)
		"rest":
			title = "Campfire"
			body = "Rest here, or work your gear."
		"boss":
			title = ""
	if t == "boss":
		draw_string(font, Vector2(box.position.x, box.position.y + 190), "You did it!!", HORIZONTAL_ALIGNMENT_CENTER,
			box.size.x, 64, GOLD)
		draw_string(font, Vector2(box.position.x, box.position.y + 250), "The act is cleared. (There is no boss yet.)",
			HORIZONTAL_ALIGNMENT_CENTER, box.size.x, 18, TEXT)
		draw_string(font, Vector2(box.position.x, box.position.y + 282), "Commander %d / %d HP  ·  %d cards  ·  %d relics" % [
			int(ceilf(Run.commander_hp)), int(Run.COMMANDER_MAX), Run.deck.size(), Run.relics.size()],
			HORIZONTAL_ALIGNMENT_CENTER, box.size.x, 16, TEXT.darkened(0.2))
		_button(Rect2(mid - 230, box.end.y - 90, 210, 50), "New run", "new_run", GOLD, 20)
		_button(Rect2(mid + 20, box.end.y - 90, 210, 50), "Title screen", "title", Color(0.6, 0.62, 0.7), 20)
		return
	draw_circle(Vector2(mid, box.position.y + 66), 34, PAPER)
	_mark(Vector2(mid, box.position.y + 66), t, 21.0, INK)
	draw_string(font, Vector2(box.position.x, box.position.y + 140), title, HORIZONTAL_ALIGNMENT_CENTER, box.size.x, 30, GOLD)
	if t != "treasure" or String(Run.last.get("relic", "")) == "":
		_para(body, Rect2(box.position.x + 60, box.position.y + 160, box.size.x - 120, 160), 18, TEXT)
	else:
		draw_string(font, Vector2(box.position.x, box.position.y + 172), body, HORIZONTAL_ALIGNMENT_CENTER, box.size.x, 18, TEXT)
	if t == "rest":
		var heal := int(round(minf(Run.COMMANDER_MAX - Run.commander_hp, Run.COMMANDER_MAX * Run.REST_HEAL)))
		_button(Rect2(mid - 280, box.position.y + 240, 260, 110), "", "rest", Color(0.95, 0.55, 0.3), 20)
		draw_string(font, Vector2(mid - 280, box.position.y + 285), "Rest", HORIZONTAL_ALIGNMENT_CENTER, 260, 24,
			Color(1.0, 0.75, 0.5))
		draw_string(font, Vector2(mid - 280, box.position.y + 318), "heal %d%% of max HP (+%d)" % [int(Run.REST_HEAL * 100.0), heal],
			HORIZONTAL_ALIGNMENT_CENTER, 260, 16, TEXT)
		_button(Rect2(mid + 20, box.position.y + 240, 260, 110), "", "smith", Color(0.6, 0.75, 0.95), 20)
		draw_string(font, Vector2(mid + 20, box.position.y + 285), "Smith", HORIZONTAL_ALIGNMENT_CENTER, 260, 24,
			Color(0.75, 0.86, 1.0))
		draw_string(font, Vector2(mid + 20, box.position.y + 318), "upgrade a card", HORIZONTAL_ALIGNMENT_CENTER, 260, 16, TEXT)
		draw_string(font, Vector2(mid + 20, box.position.y + 338), "+%d%% HP and damage" % int(
			(DDCard.UPGRADE_MULT - 1.0) * 100.0 + 0.5), HORIZONTAL_ALIGNMENT_CENTER, 260, 14, TEXT.darkened(0.2))
		return
	_button(Rect2(mid - 110, box.end.y - 80, 220, 50), "Continue", "go_on", GOLD, 20)


## The campfire's smith: every card in the deck, click one to upgrade it.
func _draw_smith() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.04, 0.04, 0.06, 0.9))
	_title("Upgrade a card", 70, 30)
	draw_string(font, Vector2(0, 102), "+%d%% HP and damage; its name turns your colour." % int((DDCard.UPGRADE_MULT - 1.0) * 100.0 + 0.5),
		HORIZONTAL_ALIGNMENT_CENTER, size.x, 17, TEXT)
	var n := Run.deck.size()
	var cols := 8 if n > 14 else 7
	var w := 168.0
	var h := 206.0
	var gap := 16.0
	var x0 := size.x * 0.5 - (w * cols + gap * (cols - 1)) * 0.5
	for i in n:
		var r := Rect2(x0 + (w + gap) * (i % cols), 130 + (h + gap) * float(i / cols), w, h)
		var up := bool(Run.deck_up[i])
		var id := "up:%d" % i
		var hot := hover == id and not up
		if hot:
			r = r.grow(6)
		DDCardFace.plus = my_color() if up else Color(0, 0, 0, 0)
		DDCardFace.draw(self, String(Run.deck[i]), r, 0.7 if up else 1.0)
		DDCardFace.plus = Color(0, 0, 0, 0)
		if hot:
			draw_rect(r.grow(3), GOLD, false, 3.0)
		if not up:
			buttons.append({"rect": r, "id": id})
	_button(Rect2(size.x * 0.5 - 90, size.y - 70, 180, 44), "Back", "smith_back", Color(0.6, 0.62, 0.7), 18)
