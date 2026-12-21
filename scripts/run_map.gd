extends Control

## The run between fights (scenes/run_map.tscn): the act's map and every room
## that is not a fight. State lives in the Run autoload (run_state.gd); this
## only shows it and passes clicks on.
##
## * A new run opens on the picks: your commander (each shown with its own
##   relic), then a blessing over the map (two of Run.BLESSINGS, Slay the
##   Spire's Neow; `_draw_blessing`). The blessing sits under floor 1 on the
##   map as floor 0, joined to every first-floor room.
## * The map: floor 1 at the bottom, the boss at the top. The rooms you can step
##   into next pulse; a fight room changes to the arena, which comes back here
##   after the card reward.
## * The rooms that are not fights open a sheet over the map: the campfire (heal
##   or upgrade a card), the merchant (a placeholder: read and move on), the card reward (pick a
##   species, cost or card type from three tall panels, then one of three cards
##   of it, or skip; `_draw_draft`), the treasure (a relic), and the boss's
##   floor (no boss yet: you did it). A card reward room shows its kind on the
##   map only within Run.DRAFT_SIGHT steps; farther ones show a "?".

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
const ROW_GAP := 82.0
## the boss's centre below the sheet's top, and the gap from it down to floor 9
## (the same gap again from floor 1 down to the blessing, floor 0)
const BOSS_TOP := 70.0
const END_GAP := 90.0
const BLESS_R := 28.0
const BLESSING_INFO := {
	"card_reward": ["Card Reward", "Choose 1 of 3 cards to add to your deck."],
	"relic": ["Random Relic", "Gain a random relic."],
	"upgrade2": ["Whetted Steel", "Upgrade 2 random cards in your deck."],
	"upgrade1": ["The Smith", "Upgrade a card of your choice."],
	"cards2": ["Two Recruits", "Add 2 random cards to your deck."],
}
const COL_GAP := 112.0
const ROOM_R := 22.0

const ROOM_NAMES := {"monster": "Monster", "elite": "Elite", "rest": "Campfire", "shop": "Merchant",
	"draft": "Card Reward", "treasure": "Treasure", "boss": "Boss"}
const DRAFT_NAMES := {"species": "Species", "cost": "Cost", "type": "Card Type"}
const TYPE_NAMES := {"troop": "Troop", "building": "Building", "spell": "Spell"}
## the draft room's panels and cards
## One colour per seat, for the other players' tokens and the Players panel.
const SEAT_COLORS := [Color(0.12, 0.47, 0.86), Color(0.82, 0.22, 0.14), Color(0.31, 0.52, 0.15), Color(0.94, 0.47, 0.1),
	Color(0.36, 0.25, 0.65), Color(0.86, 0.22, 0.42), Color(0.17, 0.6, 0.47), Color(0.85, 0.68, 0.12)]

const PANEL := Vector2(280.0, 440.0)
const PANEL_GAP := 50.0
const DRAFT_CARD := Vector2(300.0, 460.0)

## what is open over the map: "commander", "blessing" (the picks), "room" (a room
## that is not a fight), "smith" (the campfire's upgrade, choosing a card), "waiting"
## (at a monster room, waiting for another player's fight), "" (the map)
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
	Net.changed.connect(queue_redraw)
	Net.pvp_ready.connect(_on_pvp_ready)
	_settle_mode()


func _settle_mode() -> void:
	if Run.picking:
		mode = "blessing" if Run.picked_commander else "commander"
	elif Run.waiting:
		mode = "waiting"
	elif not Run.room_done or Run.won_run:
		mode = "room"
	else:
		mode = ""
	queue_redraw()


func _process(delta: float) -> void:
	clock += delta
	# nobody left to be matched with (they finished, were eliminated or left): the
	# fight is against a bot, as in a solo run
	if mode == "waiting" and not Net.can_pair() and Net.pending_pair.is_empty():
		_press("bot_instead")
		return
	queue_redraw()


## Paired, and the other player's loadout is here: their run is this fight's enemy
## (a bot plays their deck until the networked match exists).
func _on_pvp_ready(opponent: Dictionary) -> void:
	Run.start_pvp(opponent)
	get_tree().change_scene_to_file(ARENA_SCENE)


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
		elif mode == "room" and Run.room_type() == "draft" and not Run.room_done:
			# 1-3 picks a panel or a card, S skips
			var opts: Array = Run.draft_options() if Run.draft_pick == "" else Run.draft_cards()
			var i := int(event.keycode - KEY_1)
			if i >= 0 and i < opts.size():
				_press(("dopt:" if Run.draft_pick == "" else "dcard:") + String(opts[i]))
				get_viewport().set_input_as_handled()
			elif event.keycode == KEY_S:
				_press("dskip")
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
		"bless":
			Run.choose_blessing(String(parts[1]))
			_settle_mode()
		"bcard":
			Run.bless_take(String(parts[1]))
			_settle_mode()
		"bup":
			Run.bless_upgrade(int(parts[1]))
			_settle_mode()
		"bskip":
			Run.bless_skip()
			_settle_mode()
		"bdone":
			Run.finish_blessing()
			_settle_mode()
		"room":
			var t := Run.enter(int(parts[1]))
			if t == "monster" and Run.shared and Net.can_pair():
				# another player is in the run: wait for their fight, as long as it takes
				Net.begin_monster_wait(Run.pos.y, Run.pos.x)
				_settle_mode()
				return
			if Run.is_fight(t):
				get_tree().change_scene_to_file(ARENA_SCENE)
				return
			_settle_mode()
		"bot_instead":
			Net.fight_bot_instead()
			get_tree().change_scene_to_file(ARENA_SCENE)
			return
		"go_on":
			Run.finish_room()
			_settle_mode()
		"dopt":
			Run.draft_choose(String(parts[1]))
		"dcard":
			Run.draft_take(String(parts[1]))
			_settle_mode()
		"dskip":
			Run.draft_skip()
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
	_draw_side_panel()
	_draw_map()
	_draw_legend()
	if Run.shared:
		_draw_players()
	_button(Rect2(24, size.y - 58, 150, 36), "Title screen", "title", Color(0.6, 0.62, 0.7))
	if mode == "blessing":
		_draw_blessing()
	elif mode == "waiting":
		_draw_waiting()
	elif mode == "room":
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


# ----------------------------------------------------------------- the map

## The y of floor row `y` (0-based; -1 the blessing, ROWS the boss).
func row_y(y: int) -> float:
	var boss := SHEET.position.y + BOSS_TOP
	if y >= Run.ROWS:
		return boss
	var top := boss + END_GAP
	if y < 0:
		return top + float(Run.ROWS - 1) * ROW_GAP + END_GAP
	return top + float(Run.ROWS - 1 - y) * ROW_GAP


## Where room (y, x) sits on the sheet: the blessing at the bottom, then floor
## 1, each room nudged a little off the grid (the same nudge every time) so the
## map reads hand-drawn.
func room_pos(y: int, x: int) -> Vector2:
	if y >= Run.ROWS or y < 0:
		return Vector2(SHEET.get_center().x, row_y(y))
	var base := Vector2(SHEET.get_center().x + (float(x) - (Run.MAP_W - 1) * 0.5) * COL_GAP, row_y(y))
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
	# the blessing's paths to every first-floor room
	var blc := room_pos(-1, 0)
	for x in Run.map[0]:
		var walked0: bool = not Run.path.is_empty() and Run.path[0] == Vector2i(int(x), 0)
		_path_line(blc, room_pos(0, int(x)), mine.darkened(0.15) if walked0 else INK_SOFT, walked0)
	# the rooms
	for y in Run.ROWS:
		for x in Run.map[y]:
			var c := room_pos(y, int(x))
			var t := String(Run.map[y][x]["type"])
			var here := Run.pos == Vector2i(int(x), y)
			var been := Run.path.has(Vector2i(int(x), y))
			var can := Run.pos.y == y - 1 and next.has(int(x))
			_room(c, t, ROOM_R, here, been, can, "room:%d" % int(x) if can else "", _draft_sub(y, int(x)))
	# the boss
	var bc := room_pos(Run.ROWS, 0)
	var boss_can := next.has(-1)
	_room(bc, "boss", 46.0, Run.won_run, Run.won_run, boss_can, "room:-1" if boss_can else "")
	# the blessing, floor 0
	_room(blc, "blessing", BLESS_R, Run.pos.y < 0, Run.pos.y >= 0, false, "")
	if Run.shared:
		_draw_party_tokens()
	# floor numbers down the sheet's left edge
	for y in range(-1, Run.FLOORS):
		var fy := row_y(y)
		draw_string(font, Vector2(SHEET.position.x + 14, fy + 6), str(y + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 15,
			INK.lerp(PAPER, 0.45))
	# the hovered room's name
	if hover.begins_with("room:"):
		var hx := int(hover.substr(5))
		var hy := Run.pos.y + 1
		var t2 := "boss" if hx < 0 else Run.room_type_at(hy, hx)
		var p := room_pos(hy, hx) + Vector2(0, -(58.0 if hx < 0 else 36.0))
		var label := String(ROOM_NAMES.get(t2, t2))
		var sub := _draft_sub(hy, hx) if hx >= 0 else ""
		if sub != "" and sub != "?":
			label += ": " + String(DRAFT_NAMES.get(sub, sub))
		var tw := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x + 20
		var tr := Rect2(p.x - tw * 0.5, p.y - 22, tw, 26)
		draw_rect(tr, Color(0.12, 0.1, 0.14, 0.92))
		draw_string(font, Vector2(tr.position.x, tr.position.y + 19), label, HORIZONTAL_ALIGNMENT_CENTER, tw, 16, GOLD)


## The other players' tokens on the map (a coloured dot with their initial, beside the
## room they stand in; at the start they sit by the blessing).
func _draw_party_tokens() -> void:
	var seen := {}
	for p in Run.party:
		if int(p["seat"]) == Run.seat:
			continue
		var at: Vector2i = p["pos"]
		var key := "%d:%d" % [at.x, at.y]
		var k := int(seen.get(key, 0))
		seen[key] = k + 1
		var room := room_pos(at.y, at.x) if at.y >= 0 else room_pos(-1, 0)
		var c := room + Vector2(-ROOM_R - 14.0 - float(k) * 26.0, -ROOM_R * 0.4)
		var col: Color = SEAT_COLORS[int(p["seat"]) % SEAT_COLORS.size()]
		draw_circle(c, 13.0, Color(1, 1, 1))
		draw_circle(c, 11.0, col)
		var initial := String(p["name"]).substr(0, 1).to_upper()
		draw_string(font, Vector2(c.x - 13.0, c.y + 5.0), initial, HORIZONTAL_ALIGNMENT_CENTER, 26.0, 14, Color(1, 1, 1))
		if String(p["state"]) == "waiting":
			draw_arc(c, 16.0 + sin(clock * 5.0) * 2.0, 0.0, TAU, 24, col.lightened(0.2), 2.0, true)


func _state_text(p: Dictionary) -> String:
	if Net.client != null:
		for s in Net.client.seats:
			if int(s["seat"]) == int(p["seat"]) and not bool(s["connected"]):
				return "left"
	var at: Vector2i = p["pos"]
	match String(p["state"]):
		"waiting":
			return "waiting for an opponent"
		"fight":
			return "in a fight"
		"won":
			return "finished the act"
		"out":
			return "eliminated"
	return "choosing a start" if at.y < 0 else "floor %d" % (at.y + 1)


## The PLAYERS list, down the right under the legend.
func _draw_players() -> void:
	var x := SHEET.end.x + 40
	var y := 700.0
	draw_string(font, Vector2(x, y), "PLAYERS", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, GOLD)
	y += 14
	for p in Run.party:
		var col: Color = SEAT_COLORS[int(p["seat"]) % SEAT_COLORS.size()]
		var me := int(p["seat"]) == Run.seat
		var row: Dictionary = p
		if me:
			row = Run.public_state()
			row["seat"] = Run.seat
		y += 28
		draw_circle(Vector2(x + 10, y - 6), 9.0, col)
		draw_string(font, Vector2(x + 30, y), String(p["name"]) + ("  (you)" if me else ""), HORIZONTAL_ALIGNMENT_LEFT, 250, 16, TEXT)
		draw_string(font, Vector2(x + 30, y + 15), _state_text(row), HORIZONTAL_ALIGNMENT_LEFT, 260, 13, TEXT.darkened(0.3))
		y += 14


## Over the map while standing at a monster room that waits for another player.
func _draw_waiting() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.04, 0.04, 0.06, 0.62))
	var box := Rect2(size.x * 0.5 - 330, 270, 660, 420)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.14, 0.13, 0.19)
	sb.border_color = GOLD.darkened(0.3)
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(14)
	sb.shadow_color = Color(0, 0, 0, 0.5)
	sb.shadow_size = 14
	draw_style_box(sb, box)
	var mid := box.get_center().x
	draw_circle(Vector2(mid, box.position.y + 70), 34, PAPER)
	_mark(Vector2(mid, box.position.y + 70), "monster", 21.0, INK)
	var dots := ".".repeat(int(clock * 2.0) % 4)
	var found: bool = not Net.pending_pair.is_empty()
	var title := "Opponent found" if found else "Waiting for an opponent"
	draw_string(font, Vector2(box.position.x, box.position.y + 150), title + ("" if found else dots), HORIZONTAL_ALIGNMENT_CENTER,
		box.size.x, 30, GOLD)
	var body := "Getting ready to fight them..." if found else "You will fight another player as soon as one of them picks a monster room too, on any floor. Take as long as you like."
	if Net.status != "":
		body = Net.status + "\n\n" + body
	_para(body, Rect2(box.position.x + 60, box.position.y + 176, box.size.x - 120, 130), 18, TEXT)
	_button(Rect2(mid - 150, box.end.y - 90, 300, 54), "Fight a bot instead", "bot_instead", Color(0.6, 0.75, 0.95), 20)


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
func _room(c: Vector2, t: String, r: float, here: bool, been: bool, can: bool, id: String, sub := "") -> void:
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
	_mark(c, t, r * 0.62, ink, sub)
	if here:
		draw_arc(c, r + 6.0, 0.0, TAU, 40, mine, 4.0, true)


## A draft room's kind as the map shows it: "species" / "cost" / "type" when in
## sight, "?" when not, "" for any other room.
func _draft_sub(y: int, x: int) -> String:
	var k := Run.draft_kind_at(y, x)
	if k == "":
		return ""
	return k if Run.draft_known(y, x) else "?"


## Each room type's mark, drawn in `ink` inside radius r. `sub` is a card
## reward room's kind ("?" while it is too far off to see).
func _mark(c: Vector2, t: String, r: float, ink: Color, sub := "?") -> void:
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
		"draft":
			# a card, standing a little tilted, with the kind's sign on its face
			var tilt := Transform2D(-0.16, c)
			var pts := PackedVector2Array()
			for q in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
				pts.append(tilt * (q * Vector2(r * 0.66, r * 0.92)))
			draw_colored_polygon(pts, Color(0.97, 0.94, 0.86))
			pts.append(pts[0])
			draw_polyline(pts, ink, maxf(1.5, r * 0.12), true)
			_draft_sign(c, sub if sub != "" else "?", r * 0.5, ink)
		"treasure":
			# a chest
			var body := Rect2(c + Vector2(-r * 0.9, -r * 0.1), Vector2(r * 1.8, r * 0.95))
			draw_rect(body, Color(0.55, 0.33, 0.14))
			draw_rect(Rect2(c + Vector2(-r * 0.9, -r * 0.7), Vector2(r * 1.8, r * 0.55)), Color(0.66, 0.42, 0.18))
			draw_rect(Rect2(c + Vector2(-r * 0.9, -r * 0.7), Vector2(r * 1.8, r * 1.55)), ink, false, maxf(1.5, r * 0.1))
			draw_line(c + Vector2(-r * 0.9, -r * 0.12), c + Vector2(r * 0.9, -r * 0.12), ink, maxf(1.5, r * 0.1))
			draw_rect(Rect2(c + Vector2(-r * 0.16, -r * 0.3), Vector2(r * 0.32, r * 0.4)), Color(0.95, 0.78, 0.3))
		"blessing":
			# a rising sun: rays round a gold disc
			var sun := Color(0.95, 0.7, 0.2)
			for k in 12:
				var d := Vector2.from_angle(TAU * float(k) / 12.0 + 0.13)
				draw_line(c + d * r * 0.62, c + d * r * (1.05 if k % 2 == 0 else 0.88), sun.darkened(0.15), maxf(1.5, r * 0.13), true)
			draw_circle(c, r * 0.5, sun)
			draw_arc(c, r * 0.5, 0.0, TAU, 28, ink, maxf(1.2, r * 0.08), true)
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


## The sign on a card reward's mark, inside radius r: a paw for species, a coin
## for cost, a blade / tower / spark trio for card type, "?" when unknown.
func _draft_sign(c: Vector2, sub: String, r: float, ink: Color) -> void:
	match sub:
		"species":
			draw_circle(c + Vector2(0, r * 0.3), r * 0.5, ink)
			for i in 4:
				var a := lerpf(-2.5, -0.64, float(i) / 3.0)
				draw_circle(c + Vector2(cos(a), sin(a)) * r * 0.85 + Vector2(0, r * 0.25), r * 0.22, ink)
		"cost":
			DDArt.coin(self, c, r * 0.95)
		"type":
			draw_line(c + Vector2(-r * 0.95, r * 0.7), c + Vector2(-r * 0.45, -r * 0.8), ink, maxf(1.2, r * 0.2), true)
			draw_rect(Rect2(c + Vector2(-r * 0.22, -r * 0.4), Vector2(r * 0.44, r * 1.1)), ink)
			draw_rect(Rect2(c + Vector2(-r * 0.32, -r * 0.62), Vector2(r * 0.64, r * 0.26)), ink)
			_spark(c + Vector2(r * 0.72, 0), r * 0.42, Color(0.85, 0.45, 0.1))
		_:
			draw_string(font, Vector2(c.x - r * 2.0, c.y + r * 0.72), "?", HORIZONTAL_ALIGNMENT_CENTER, r * 4.0,
				maxi(8, int(r * 2.2)), ink)


## A four-point spark.
func _spark(c: Vector2, r: float, col: Color) -> void:
	draw_colored_polygon(PackedVector2Array([c + Vector2(0, -r), c + Vector2(r * 0.25, -r * 0.25), c + Vector2(r, 0),
		c + Vector2(r * 0.25, r * 0.25), c + Vector2(0, r), c + Vector2(-r * 0.25, r * 0.25), c + Vector2(-r, 0),
		c + Vector2(-r * 0.25, -r * 0.25)]), col)


func _draw_legend() -> void:
	var x := SHEET.end.x + 40
	var y := 120.0
	draw_string(font, Vector2(x, y), "LEGEND", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, GOLD)
	y += 36
	for t in ["monster", "elite", "rest", "shop", "draft", "treasure"]:
		draw_circle(Vector2(x + 20, y), 20, PAPER)
		_mark(Vector2(x + 20, y), t, 12.0, INK)
		draw_string(font, Vector2(x + 52, y + 6), String(ROOM_NAMES[t]), HORIZONTAL_ALIGNMENT_LEFT, -1, 17, TEXT)
		y += 52
		if t == "draft":
			# its three kinds, small, under it
			var sx := x + 52.0
			for k in Run.DRAFT_KINDS:
				draw_circle(Vector2(sx + 11, y - 14), 11, PAPER)
				_draft_sign(Vector2(sx + 11, y - 14), String(k), 6.5, INK)
				var nm := String(DRAFT_NAMES[k]).split(" ")[-1]
				draw_string(font, Vector2(sx + 26, y - 9), nm, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, TEXT.darkened(0.2))
				sx += 36.0 + font.get_string_size(nm, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
			draw_string(font, Vector2(x + 52, y + 10), "shown %d steps ahead" % Run.DRAFT_SIGHT, HORIZONTAL_ALIGNMENT_LEFT,
				-1, 13, TEXT.darkened(0.35))
			y += 30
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
	var t := "boss" if Run.won_run else Run.room_type()
	if t == "draft":
		_draw_draft()
		return
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.04, 0.04, 0.06, 0.62))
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


## The campfire's smith (and the Smith blessing, with its own ids): every card
## in the deck, click one to upgrade it.
func _draw_smith(prefix := "up:", back_id := "smith_back", back_label := "Back") -> void:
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
		var id := prefix + str(i)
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
	_button(Rect2(size.x * 0.5 - 90, size.y - 70, 180, 44), back_label, back_id, Color(0.6, 0.62, 0.7), 18)


# ------------------------------------------------------------ card reward

## The card reward room, two steps over the dimmed map: three tall panels of
## the room's kind (species, cost or card type); the one clicked deals three
## cards of it as full faces. Skip leaves with nothing at either step.
func _draw_draft() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.04, 0.04, 0.06, 0.86))
	var kind := Run.draft_kind()
	var picking := Run.draft_pick == ""
	var items: Array = Run.draft_options() if picking else Run.draft_cards()
	var item := PANEL if picking else DRAFT_CARD
	var gap := PANEL_GAP if picking else 56.0
	var n := items.size()
	var x0 := size.x * 0.5 - (item.x * n + gap * maxf(0.0, n - 1)) * 0.5
	var top := size.y * 0.5 - item.y * 0.5 - 30.0
	var heading := "Choose a Card"
	var sub := "%s  ·  one goes into your deck (%d cards)  ·  or skip" % [_option_name(kind, Run.draft_pick), Run.deck.size()]
	if picking:
		heading = "Card Reward: choose a %s" % String(DRAFT_NAMES.get(kind, kind)).to_lower()
		sub = "three cards of the one you pick come next  ·  or skip"
	_title(heading, top - 62.0, 34)
	draw_string(font, Vector2(0, top - 26.0), sub, HORIZONTAL_ALIGNMENT_CENTER, size.x, 17, TEXT)
	for i in n:
		var r := Rect2(x0 + (item.x + gap) * i, top, item.x, item.y)
		var id := ("dopt:" if picking else "dcard:") + String(items[i])
		var hot := hover == id
		buttons.append({"rect": r, "id": id})
		if hot:
			r = r.grow_individual(item.x * 0.03, item.y * 0.03 + 10.0, item.x * 0.03, item.y * 0.03 - 10.0)
			draw_rect(r.grow(6.0), Color(1.0, 0.9, 0.55, 0.6), false, 4.0)
		if picking:
			_draw_panel(r, kind, String(items[i]), hot)
		else:
			DDCardFace.draw_full(self, String(items[i]), r)
		draw_string(font, Vector2(r.position.x, r.end.y + 26.0), str(i + 1), HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 18,
			Color(0.8, 0.78, 0.7, 0.8))
	_button(Rect2(size.x * 0.5 - 110, top + item.y + 50.0, 220, 54), "Skip", "dskip", Color(0.38, 0.82, 0.86), 24,
		Color(0.12, 0.24, 0.26))


## An option's name as the player reads it.
func _option_name(kind: String, opt: String) -> String:
	match kind:
		"cost":
			return "Cost %s" % opt
		"type":
			return String(TYPE_NAMES.get(opt, opt))
	return opt


## One tall panel: a big sign and the option's name, three of its cards fanned
## below, and how many cards it holds.
func _draw_panel(r: Rect2, kind: String, opt: String, hot: bool) -> void:
	var accent := Color(0.55, 0.85, 0.5)
	if kind == "cost":
		accent = Color(0.98, 0.79, 0.26)
	elif kind == "type":
		accent = {"troop": Color(0.9, 0.5, 0.4), "building": Color(0.6, 0.7, 0.9),
			"spell": Color(0.85, 0.55, 0.95)}.get(opt, accent)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.15, 0.14, 0.2) if not hot else Color(0.2, 0.18, 0.26)
	sb.border_color = accent if hot else accent.darkened(0.35)
	sb.set_border_width_all(4 if hot else 3)
	sb.set_corner_radius_all(14)
	sb.shadow_color = Color(0, 0, 0, 0.5)
	sb.shadow_size = 10
	draw_style_box(sb, r)
	var cards: Array = Run.draft_cards_for(kind, opt)
	# a few of its cards, fanned (a taste of the pool, not the deal)
	var shown := mini(3, cards.size())
	var cs := Vector2(r.size.x * 0.42, r.size.x * 0.42 * 1.36)
	var mid := Vector2(r.get_center().x, r.position.y + r.size.y * 0.62)
	for k in shown:
		var off := float(k) - float(shown - 1) * 0.5
		var cc := mid + Vector2(off * cs.x * 0.62, absf(off) * 14.0 - (8.0 if hot else 0.0))
		DDCardFace.draw(self, String(cards[k]), Rect2(cc - cs * 0.5, cs), 0.85)
	# the sign and the name across the top
	var sc := Vector2(r.get_center().x, r.position.y + 70.0)
	draw_circle(sc, 38.0, PAPER)
	draw_arc(sc, 38.0, 0.0, TAU, 40, accent.darkened(0.2), 3.0, true)
	if kind == "cost":
		DDArt.coin(self, sc, 30.0)
		draw_string(font, Vector2(sc.x - 40.0, sc.y + 13.0), opt, HORIZONTAL_ALIGNMENT_CENTER, 80.0, 36, INK)
	elif kind == "type":
		match opt:
			"troop":
				_mark(sc, "monster", 22.0, INK)
			"building":
				draw_rect(Rect2(sc + Vector2(-12, -10), Vector2(24, 34)), INK)
				for b in 3:
					draw_rect(Rect2(sc + Vector2(-16 + b * 12, -20), Vector2(8, 10)), INK)
			_:
				_spark(sc, 26.0, Color(0.6, 0.3, 0.8))
	else:
		_draft_sign(sc, "species", 22.0, INK)
	draw_string(font, Vector2(r.position.x, r.position.y + 146.0), _option_name(kind, opt), HORIZONTAL_ALIGNMENT_CENTER,
		r.size.x, 28, accent.lightened(0.3))
	draw_string(font, Vector2(r.position.x, r.end.y - 22.0), "%d card%s" % [cards.size(), "" if cards.size() == 1 else "s"],
		HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 16, TEXT.darkened(0.15))


# --------------------------------------------------------------- the blessing

## The run's opening gift over the map: two tall panels (Run.blessing_options);
## then, by the one taken, three cards to pick from, the deck to upgrade one
## of, or what it gave and Continue.
func _draw_blessing() -> void:
	match Run.blessing:
		"upgrade1":
			_draw_smith("bup:", "bskip", "Skip")
			return
		"":
			pass
		_:
			draw_rect(Rect2(Vector2.ZERO, size), Color(0.04, 0.04, 0.06, 0.86))
	if Run.blessing == "":
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.04, 0.04, 0.06, 0.8))
		var opts: Array = Run.blessing_options()
		var top := size.y * 0.5 - PANEL.y * 0.5 - 10.0
		_title("A Blessing", top - 62.0, 36)
		draw_string(font, Vector2(0, top - 24.0), "%s sets out. Take one gift for the road." % Arena.commander_name(Run.ability),
			HORIZONTAL_ALIGNMENT_CENTER, size.x, 17, TEXT)
		var x0 := size.x * 0.5 - (PANEL.x * opts.size() + PANEL_GAP * (opts.size() - 1)) * 0.5
		for i in opts.size():
			var bid := String(opts[i])
			var r := Rect2(x0 + (PANEL.x + PANEL_GAP) * i, top, PANEL.x, PANEL.y)
			var id := "bless:" + bid
			var hot := hover == id
			buttons.append({"rect": r, "id": id})
			if hot:
				r = r.grow_individual(PANEL.x * 0.03, PANEL.y * 0.03 + 10.0, PANEL.x * 0.03, PANEL.y * 0.03 - 10.0)
			var sb := StyleBoxFlat.new()
			sb.bg_color = Color(0.15, 0.14, 0.2) if not hot else Color(0.2, 0.18, 0.26)
			sb.border_color = GOLD if hot else GOLD.darkened(0.45)
			sb.set_border_width_all(4 if hot else 3)
			sb.set_corner_radius_all(14)
			sb.shadow_color = Color(0, 0, 0, 0.5)
			sb.shadow_size = 10
			draw_style_box(sb, r)
			var c := Vector2(r.get_center().x, r.position.y + 130.0)
			draw_circle(c, 64.0, PAPER)
			draw_arc(c, 64.0, 0.0, TAU, 48, GOLD.darkened(0.3), 3.0, true)
			_blessing_icon(c, bid, 40.0)
			var info: Array = BLESSING_INFO.get(bid, [bid, ""])
			draw_string(font, Vector2(r.position.x, r.position.y + 250.0), String(info[0]), HORIZONTAL_ALIGNMENT_CENTER,
				r.size.x, 28, GOLD)
			_para(String(info[1]), Rect2(r.position.x + 26, r.position.y + 270.0, r.size.x - 52, 120), 18, TEXT)
			draw_string(font, Vector2(r.position.x, r.end.y + 26.0), str(i + 1), HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 18,
				Color(0.8, 0.78, 0.7, 0.8))
		return
	if Run.blessing == "card_reward":
		var cards: Array = Run.blessing_cards()
		var top2 := size.y * 0.5 - DRAFT_CARD.y * 0.5 - 30.0
		_title("Choose a Card", top2 - 62.0, 34)
		draw_string(font, Vector2(0, top2 - 26.0), "one goes into your deck (%d cards)  ·  or skip" % Run.deck.size(),
			HORIZONTAL_ALIGNMENT_CENTER, size.x, 17, TEXT)
		var x1 := size.x * 0.5 - (DRAFT_CARD.x * cards.size() + 56.0 * (cards.size() - 1)) * 0.5
		for i in cards.size():
			var r2 := Rect2(x1 + (DRAFT_CARD.x + 56.0) * i, top2, DRAFT_CARD.x, DRAFT_CARD.y)
			var id2 := "bcard:" + String(cards[i])
			buttons.append({"rect": r2, "id": id2})
			if hover == id2:
				r2 = r2.grow_individual(9.0, 24.0, 9.0, 4.0)
				draw_rect(r2.grow(6.0), Color(1.0, 0.9, 0.55, 0.6), false, 4.0)
			DDCardFace.draw_full(self, String(cards[i]), r2)
		_button(Rect2(size.x * 0.5 - 110, top2 + DRAFT_CARD.y + 50.0, 220, 54), "Skip", "bskip", Color(0.38, 0.82, 0.86), 24,
			Color(0.12, 0.24, 0.26))
		return
	# a random gift, already given: show what came
	var info2: Array = BLESSING_INFO.get(Run.blessing, [Run.blessing, ""])
	_title(String(info2[0]), 230, 36)
	var got: Array = Run.blessing_got
	if got.is_empty():
		draw_string(font, Vector2(0, 300), "Nothing left to give.", HORIZONTAL_ALIGNMENT_CENTER, size.x, 18, TEXT)
	elif Run.blessing == "relic":
		var rid := String(got[0])
		DDArt.relic_medal(self, rid, Vector2(size.x * 0.5, 380), 50.0, 0.0, -1, 0.0, clock)
		draw_string(font, Vector2(0, 476), RELIC_DB.relic_name(rid), HORIZONTAL_ALIGNMENT_CENTER, size.x, 26, GOLD)
		_para(String(RELIC_DB.get_relic(rid).get("text", "")), Rect2(size.x * 0.5 - 260, 490, 520, 100), 18, TEXT)
	else:
		draw_string(font, Vector2(0, 272), "upgraded" if Run.blessing == "upgrade2" else "added to your deck",
			HORIZONTAL_ALIGNMENT_CENTER, size.x, 18, TEXT)
		var cw := Vector2(240.0, 368.0)
		var x2 := size.x * 0.5 - (cw.x * got.size() + 40.0 * (got.size() - 1)) * 0.5
		for i in got.size():
			if Run.blessing == "upgrade2":
				DDCardFace.plus = my_color()
			DDCardFace.draw_full(self, String(got[i]), Rect2(x2 + (cw.x + 40.0) * i, 300, cw.x, cw.y))
			DDCardFace.plus = Color(0, 0, 0, 0)
	_button(Rect2(size.x * 0.5 - 110, 720, 220, 54), "Continue", "bdone", GOLD, 24)


## Each blessing's picture on its panel, inside radius r.
func _blessing_icon(c: Vector2, id: String, r: float) -> void:
	match id:
		"card_reward":
			for k in 3:
				var off := float(k - 1)
				var tr := Transform2D(off * 0.28, c + Vector2(off * r * 0.55, absf(off) * r * 0.12))
				var pts := PackedVector2Array()
				for q in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
					pts.append(tr * (q * Vector2(r * 0.42, r * 0.6)))
				draw_colored_polygon(pts, Color(0.97, 0.94, 0.86))
				pts.append(pts[0])
				draw_polyline(pts, INK, 2.0, true)
			_spark(c + Vector2(0, -r * 0.05), r * 0.3, GOLD.darkened(0.2))
		"relic":
			draw_circle(c, r * 0.8, Color(0.98, 0.79, 0.26))
			draw_arc(c, r * 0.8, 0.0, TAU, 32, INK, 2.5, true)
			draw_string(font, Vector2(c.x - r, c.y + r * 0.4), "?", HORIZONTAL_ALIGNMENT_CENTER, r * 2.0, int(r * 1.1), INK)
		"upgrade1", "upgrade2":
			var n := 1 if id == "upgrade1" else 2
			for k in n:
				var ox := (float(k) - float(n - 1) * 0.5) * r * 0.75
				var a := c + Vector2(ox, 0)
				draw_colored_polygon(PackedVector2Array([a + Vector2(0, -r * 0.85), a + Vector2(r * 0.42, -r * 0.2),
					a + Vector2(r * 0.16, -r * 0.2), a + Vector2(r * 0.16, r * 0.75), a + Vector2(-r * 0.16, r * 0.75),
					a + Vector2(-r * 0.16, -r * 0.2), a + Vector2(-r * 0.42, -r * 0.2)]), Color(0.3, 0.7, 0.35))
		"cards2":
			for k in 2:
				var off2 := float(k) - 0.5
				var tr2 := Transform2D(off2 * 0.3, c + Vector2(off2 * r * 0.6, 0))
				var pts2 := PackedVector2Array()
				for q in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
					pts2.append(tr2 * (q * Vector2(r * 0.45, r * 0.65)))
				draw_colored_polygon(pts2, Color(0.97, 0.94, 0.86))
				pts2.append(pts2[0])
				draw_polyline(pts2, INK, 2.0, true)
			draw_string(font, Vector2(c.x - r, c.y + r * 0.3), "+2", HORIZONTAL_ALIGNMENT_CENTER, r * 2.0, int(r * 0.8),
				Color(0.3, 0.6, 0.3))
