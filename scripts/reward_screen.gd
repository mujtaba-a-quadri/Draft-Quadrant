extends Control

## "Choose a Card": after a won fight in a run, three full cards (face plus
## description) and a Skip button over the dimmed board. Click a card (or press
## 1-3) to add it to the run's deck, Skip (or S) to take nothing; either way the
## run goes on to its next fight.
##
## After a regular fight (Run.reward_paths()) it opens on a choice of two paths
## first (phase "path"): claim one of the enemy's relics, which is the whole
## reward, or raid their deck (phase "steal": one of their cards goes into
## yours) and then pick from the card reward as above. No class_name: preloaded by arena.gd, which
## puts it on its own CanvasLayer above the board and the hand.

const CARD_W := 300.0
const CARD_H := 460.0
const GAP := 56.0
## the result screen shows on its own for this long before the cards come in
const APPEAR_DELAY := 0.9
const FADE := 0.3
const SKIP_SIZE := Vector2(220.0, 58.0)

var arena: Node = null
var choices: Array = []
var hover := -1
var skip_hover := false
var t := 0.0
var done := false
## where the mouse is, for the icon tooltips
var mouse := Vector2(-1.0, -1.0)
## 0..1 per card and for Skip: how far each has grown toward its hovered size
var lift: Array = []
var skip_lift := 0.0
## how much bigger a hovered card / Skip button gets, and how fast
const CARD_GROW := 0.06
const SKIP_GROW := 0.1
const LIFT_RATE := 12.0
## the icon under the mouse on the last frame drawn (for tests), or {}
var tip_hit: Dictionary = {}
## every icon drawn on the last frame (for tests)
var last_hits: Array = []

## Fuel for the Fire (Run.fueled_now()): four cards, and the only ways out are
## Skip or Take 2, which then asks for a card to remove from the deck.
## phase "pick" (the offered cards) or "remove" (the deck, to drop one); and
## before either, "path" (relic or raid) and "steal" (a card from their deck).
var fueled := false
var picked: Array = []
var phase := "pick"
var take_hover := false
var remove_hover := -1
var back_hover := false
## the relic this win brought (Run.last.relic), shown over the cards, or ""
var relic_id := ""
const RELIC_DB := preload("res://scripts/relic_db.gd")
const DECK_CARD := Vector2(124.0, 168.0)
const DECK_GAP := 12.0

## The two paths (phase "path") and the raid (phase "steal").
var relic_choices: Array = []
var deck_choices: Array = []
var relic_hover := -1
var raid_hover := false
var steal_hover := -1
## the raid card clicked and held (its border stays lit, Back becomes Confirm),
## or -1; clicking it again lets it go
var steal_pick := -1
const PATH_W := 520.0
const PATH_H := 500.0
const PATH_TOP := 210.0
## The Gold Gambler Chip (Run.can_gamble()): a Gamble button under the two
## paths. Clicked, the chip spins (phase "flip", FLIP_TIME s), then either
## both paths ("path" again with `gamble_won`: a relic, which then leads
## straight to the raid) or nothing (phase "bust", Continue ends the reward).
var can_gamble := false
var gamble_hover := false
var gamble_won := false
var flip_t := 0.0
const FLIP_TIME := 1.2


func setup(p_arena: Node, p_choices: Array) -> void:
	arena = p_arena
	choices = p_choices.duplicate()


func _ready() -> void:
	# anchors AND offsets: anchors alone left the control 0 x 0, so the mouse
	# never reached it and only the keys worked
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_NONE
	# the run is only reachable once this is in the tree (setup comes before)
	var run = get_node_or_null("/root/Run")
	if run != null:
		fueled = bool(run.fueled_now())
		relic_id = String(run.last.get("relic", ""))
		if run.reward_paths():
			relic_choices = run.enemy_relic_choices()
			deck_choices = run.enemy_deck_choices()
			phase = "path"
			can_gamble = bool(run.can_gamble())


func _process(delta: float) -> void:
	t += delta
	if phase == "flip":
		flip_t += delta
		if flip_t >= FLIP_TIME:
			phase = "path" if gamble_won else "bust"
	if lift.size() != choices.size():
		lift.resize(choices.size())
		lift.fill(0.0)
	var k := clampf(delta * LIFT_RATE, 0.0, 1.0)
	for i in choices.size():
		var want := 1.0 if (i == hover and not done) else 0.0
		lift[i] = lerpf(float(lift[i]), want, k)
	skip_lift = lerpf(skip_lift, 1.0 if (skip_hover and not done) else 0.0, k)
	var over_any: bool = hover >= 0 or skip_hover or (take_hover and can_take_two()) or remove_hover >= 0 or back_hover \
		or relic_hover >= 0 or (raid_hover and _raid_open()) or steal_hover >= 0 or gamble_hover
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if over_any and ready_for_input() \
		else Control.CURSOR_ARROW
	queue_redraw()


## A card's rect as drawn: grown about its centre while hovered.
func drawn_card_rect(i: int) -> Rect2:
	var r := card_rect(i)
	var g: float = float(lift[i]) if i < lift.size() else 0.0
	return r.grow_individual(r.size.x * CARD_GROW * 0.5 * g, r.size.y * CARD_GROW * 0.5 * g + 12.0 * g,
		r.size.x * CARD_GROW * 0.5 * g, r.size.y * CARD_GROW * 0.5 * g - 12.0 * g)


func drawn_skip_rect() -> Rect2:
	var r := skip_rect()
	return r.grow_individual(r.size.x * SKIP_GROW * 0.5 * skip_lift, r.size.y * SKIP_GROW * 0.5 * skip_lift,
		r.size.x * SKIP_GROW * 0.5 * skip_lift, r.size.y * SKIP_GROW * 0.5 * skip_lift)


func ready_for_input() -> bool:
	return not done and t >= APPEAR_DELAY + FADE * 0.5


func card_rect(i: int) -> Rect2:
	var vs := get_viewport_rect().size
	var total: float = float(choices.size()) * CARD_W + float(choices.size() - 1) * GAP
	var x0: float = (vs.x - total) * 0.5
	return Rect2(x0 + float(i) * (CARD_W + GAP), vs.y * 0.5 - CARD_H * 0.5 - 30.0, CARD_W, CARD_H)


func skip_rect() -> Rect2:
	var vs := get_viewport_rect().size
	# with Take 2 beside it, the pair is centred
	var shift: float = -(SKIP_SIZE.x * 0.5 + 16.0) if fueled else 0.0
	return Rect2(vs.x * 0.5 - SKIP_SIZE.x * 0.5 + shift, card_rect(0).end.y + 44.0, SKIP_SIZE.x, SKIP_SIZE.y)


## Fueled only: the Take 2 button, right of Skip.
func take_rect() -> Rect2:
	var s := skip_rect()
	return Rect2(s.end.x + 32.0, s.position.y, SKIP_SIZE.x, SKIP_SIZE.y)


func can_take_two() -> bool:
	return fueled and picked.size() == 2


## The remove step: the deck as small faces, in rows, centred.
func deck_cols() -> int:
	return 9


func deck_rect(i: int) -> Rect2:
	var vs := get_viewport_rect().size
	var run = get_node_or_null("/root/Run")
	var n: int = run.deck.size() if run != null else 0
	var cols := mini(deck_cols(), maxi(1, n))
	var total: float = float(cols) * DECK_CARD.x + float(cols - 1) * DECK_GAP
	var x0: float = (vs.x - total) * 0.5
	var row: int = int(float(i) / float(cols))
	return Rect2(x0 + float(i % cols) * (DECK_CARD.x + DECK_GAP), 250.0 + float(row) * (DECK_CARD.y + DECK_GAP),
		DECK_CARD.x, DECK_CARD.y)


func back_rect() -> Rect2:
	var vs := get_viewport_rect().size
	return Rect2(vs.x * 0.5 - SKIP_SIZE.x * 0.5, vs.y - 120.0, SKIP_SIZE.x, SKIP_SIZE.y)


## The two path panels: the enemy's relics on the left, the raid on the right.
func relic_panel() -> Rect2:
	var vs := get_viewport_rect().size
	return Rect2(vs.x * 0.5 - PATH_W - 30.0, PATH_TOP, PATH_W, PATH_H)


func raid_panel() -> Rect2:
	var vs := get_viewport_rect().size
	return Rect2(vs.x * 0.5 + 30.0, PATH_TOP, PATH_W, PATH_H)


## The Gamble button, centred under the two paths.
func gamble_rect() -> Rect2:
	var vs := get_viewport_rect().size
	return Rect2(vs.x * 0.5 - 150.0, PATH_TOP + PATH_H + 22.0, 300.0, 58.0)


## Whether clicking the raid panel goes anywhere: their deck has cards, and a
## won gamble's relic has been taken first.
func _raid_open() -> bool:
	if deck_choices.is_empty():
		return false
	if gamble_won:
		var run = get_node_or_null("/root/Run")
		return run != null and String(run.gamble_relic) != ""
	return true


## One relic on offer: a row with its medal and name, in one column while there
## are a few and two once there are more.
func relic_row(i: int) -> Rect2:
	var p := relic_panel()
	var two := relic_choices.size() > 5
	var w: float = (p.size.x - 50.0) * 0.5 if two else p.size.x - 40.0
	var col: int = i % 2 if two else 0
	var row: int = int(i / 2) if two else i
	return Rect2(p.position.x + 20.0 + float(col) * (w + 10.0), p.position.y + 96.0 + float(row) * 66.0, w, 58.0)


## The raid: their deck, each card once, in rows like the remove step.
func steal_rect(i: int) -> Rect2:
	var vs := get_viewport_rect().size
	var n: int = deck_choices.size()
	var cols := mini(deck_cols(), maxi(1, n))
	var total: float = float(cols) * DECK_CARD.x + float(cols - 1) * DECK_GAP
	var x0: float = (vs.x - total) * 0.5
	var row: int = int(float(i) / float(cols))
	return Rect2(x0 + float(i % cols) * (DECK_CARD.x + DECK_GAP), 250.0 + float(row) * (DECK_CARD.y + DECK_GAP),
		DECK_CARD.x, DECK_CARD.y)


func _relic_at(p: Vector2) -> int:
	for i in relic_choices.size():
		if relic_row(i).has_point(p):
			return i
	return -1


func _steal_at(p: Vector2) -> int:
	for i in deck_choices.size():
		if steal_rect(i).has_point(p):
			return i
	return -1


func _deck_at(p: Vector2) -> int:
	var run = get_node_or_null("/root/Run")
	if run == null:
		return -1
	for i in run.deck.size():
		if deck_rect(i).has_point(p):
			return i
	return -1


func _card_at(p: Vector2) -> int:
	for i in choices.size():
		if card_rect(i).has_point(p):
			return i
	return -1


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		mouse = event.position
		relic_hover = -1
		raid_hover = false
		steal_hover = -1
		gamble_hover = false
		if phase == "flip":
			return
		if phase == "bust":
			back_hover = back_rect().has_point(event.position)
			return
		if phase == "path":
			hover = -1
			skip_hover = false
			take_hover = false
			back_hover = false
			relic_hover = _relic_at(event.position)
			raid_hover = raid_panel().has_point(event.position)
			gamble_hover = can_gamble and gamble_rect().has_point(event.position)
			return
		if phase == "steal":
			hover = -1
			skip_hover = false
			take_hover = false
			steal_hover = _steal_at(event.position)
			back_hover = back_rect().has_point(event.position)
			return
		if phase == "remove":
			hover = -1
			skip_hover = false
			take_hover = false
			remove_hover = _deck_at(event.position)
			back_hover = back_rect().has_point(event.position)
			return
		hover = _card_at(event.position)
		skip_hover = skip_rect().has_point(event.position)
		take_hover = fueled and take_rect().has_point(event.position)
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		if not ready_for_input():
			return
		if phase == "flip":
			return
		if phase == "bust":
			if back_rect().has_point(event.position):
				_bust_done()
			return
		if phase == "path":
			var ri := _relic_at(event.position)
			if ri >= 0:
				take_relic(ri)
			elif raid_panel().has_point(event.position) and _raid_open():
				phase = "steal"
				steal_pick = -1
				steal_hover = _steal_at(event.position)
			elif can_gamble and gamble_rect().has_point(event.position):
				gamble()
			return
		if phase == "steal":
			var si := _steal_at(event.position)
			if si >= 0:
				# hold it (or let it go); Confirm takes it
				steal_pick = -1 if si == steal_pick else si
			elif back_rect().has_point(event.position):
				if steal_pick >= 0:
					steal(steal_pick)
				else:
					phase = "path"
			return
		if phase == "remove":
			var d := _deck_at(event.position)
			if d >= 0:
				remove_card(d)
			elif back_rect().has_point(event.position):
				phase = "pick"
			return
		var i := _card_at(event.position)
		if i >= 0:
			if fueled:
				toggle(i)
			else:
				pick(i)
		elif skip_rect().has_point(event.position):
			skip()
		elif fueled and take_rect().has_point(event.position) and can_take_two():
			phase = "remove"


func _input(event: InputEvent) -> void:
	if not (event is InputEventKey) or not event.pressed or event.echo:
		return
	# the screen owns the keyboard while it is up: Enter must not skip by accident
	get_viewport().set_input_as_handled()
	if not ready_for_input():
		return
	if phase == "bust":
		if event.keycode == KEY_ENTER or event.keycode == KEY_KP_ENTER or event.keycode == KEY_SPACE:
			_bust_done()
		return
	if phase == "path" or phase == "flip":
		return
	if phase == "steal":
		if event.keycode == KEY_ESCAPE or event.keycode == KEY_BACKSPACE:
			# let go of the held card first, then back to the two paths
			if steal_pick >= 0:
				steal_pick = -1
			else:
				phase = "path"
		elif (event.keycode == KEY_ENTER or event.keycode == KEY_KP_ENTER) and steal_pick >= 0:
			steal(steal_pick)
		return
	if phase == "remove":
		if event.keycode == KEY_ESCAPE or event.keycode == KEY_BACKSPACE:
			phase = "pick"
		return
	if event.keycode >= KEY_1 and event.keycode < KEY_1 + choices.size():
		if fueled:
			toggle(int(event.keycode - KEY_1))
		else:
			pick(int(event.keycode - KEY_1))
	elif event.keycode == KEY_S:
		skip()
	elif fueled and can_take_two() and (event.keycode == KEY_ENTER or event.keycode == KEY_KP_ENTER or event.keycode == KEY_T):
		phase = "remove"


## Fueled: a card in or out of the two being taken (never more than two).
func toggle(i: int) -> void:
	if done or i < 0 or i >= choices.size():
		return
	if picked.has(i):
		picked.erase(i)
	elif picked.size() < 2:
		picked.append(i)


## Fueled, the last step: deck card `d` goes, the two picked come in.
func remove_card(d: int) -> void:
	if done or not can_take_two():
		return
	var run = get_node_or_null("/root/Run")
	if run == null or d < 0 or d >= run.deck.size():
		return
	if not run.take_two(String(choices[int(picked[0])]), String(choices[int(picked[1])]), String(run.deck[d])):
		return
	done = true
	_finish()


## The relic path: the enemy's relic `i` is yours, and the reward is done
## (after a won gamble, on to the raid).
func take_relic(i: int) -> void:
	if done or i < 0 or i >= relic_choices.size():
		return
	var run = get_node_or_null("/root/Run")
	if run == null or not run.take_enemy_relic(String(relic_choices[i])):
		return
	if gamble_won:
		relic_choices = []
		relic_hover = -1
		phase = "steal"
		steal_pick = -1
		return
	done = true
	_finish()


## The Gold Gambler Chip: flip for nothing or both.
func gamble() -> void:
	var run = get_node_or_null("/root/Run")
	if done or run == null or not run.can_gamble():
		return
	gamble_won = bool(run.gamble_reward())
	can_gamble = false
	gamble_hover = false
	flip_t = 0.0
	phase = "flip"


func _bust_done() -> void:
	if done:
		return
	done = true
	_finish()


## The raid: their card `i` goes into your deck, then the card reward.
func steal(i: int) -> void:
	if done or i < 0 or i >= deck_choices.size():
		return
	var run = get_node_or_null("/root/Run")
	if run == null or not run.steal_card(String(deck_choices[i])):
		return
	phase = "pick"
	hover = _card_at(mouse)


func pick(i: int) -> void:
	if done or i < 0 or i >= choices.size():
		return
	done = true
	var run = get_node_or_null("/root/Run")
	if run != null:
		run.take_reward(String(choices[i]))
	_finish()


func skip() -> void:
	if done:
		return
	done = true
	var run = get_node_or_null("/root/Run")
	if run != null:
		run.skip_reward()
	_finish()


func _finish() -> void:
	if arena != null and is_instance_valid(arena) and arena.has_method("continue_run"):
		arena.continue_run()


func _draw() -> void:
	var a: float = clampf((t - APPEAR_DELAY) / FADE, 0.0, 1.0)
	if a <= 0.0:
		return
	var vs := get_viewport_rect().size
	var font := ThemeDB.fallback_font
	draw_rect(Rect2(Vector2.ZERO, vs), Color(0.04, 0.04, 0.07, 0.78 * a))
	if phase == "remove":
		_draw_remove(font, vs, a)
		return
	if relic_id != "":
		_draw_relic_notice(font, vs, a)
	if phase == "path":
		_draw_paths(font, vs, a)
		return
	if phase == "flip" or phase == "bust":
		_draw_gamble(font, vs, a)
		return
	if phase == "steal":
		_draw_steal(font, vs, a)
		return
	# the banner: a ribbon with its ends folded back
	var bw := 420.0
	var by: float = card_rect(0).position.y - 92.0
	var ribbon := Rect2(vs.x * 0.5 - bw * 0.5, by, bw, 56.0)
	var tail := Color(0.62, 0.52, 0.36, a)
	for s in [-1.0, 1.0]:
		var ex: float = ribbon.position.x if s < 0.0 else ribbon.end.x
		draw_colored_polygon(PackedVector2Array([Vector2(ex, by + 10.0), Vector2(ex + s * 54.0, by + 10.0),
			Vector2(ex + s * 38.0, by + 38.0), Vector2(ex + s * 54.0, by + 66.0), Vector2(ex, by + 66.0)]), tail.darkened(0.25))
	draw_rect(ribbon, Color(0.86, 0.76, 0.56, a), true)
	draw_rect(ribbon, Color(0.32, 0.24, 0.14, a), false, 3.0)
	draw_string(font, ribbon.position + Vector2(0, 39.0), "Fuel for the Fire" if fueled else "Choose a Card",
		HORIZONTAL_ALIGNMENT_CENTER, bw, 30, Color(0.24, 0.16, 0.08, a))
	var run = get_node_or_null("/root/Run")
	if run != null:
		var sub := "one goes into your deck (%d cards)  ·  or skip" % run.deck.size()
		if fueled:
			sub = "take 2 and remove 1 from your deck  ·  or skip (the next one stays like this)"
		elif run.relics.has("fuel"):
			sub += "  (skipping lights Fuel for the Fire)"
		if String(run.stolen) != "":
			sub = "%s is yours  ·  %s" % [DDCard.pretty(String(run.stolen)), sub]
		draw_string(font, Vector2(0, ribbon.end.y + 24.0), sub, HORIZONTAL_ALIGNMENT_CENTER, vs.x, 16,
			Color(0.85, 0.82, 0.74, a))
	# the cards; the hovered one lifts and grows a little. Every icon each one
	# draws is logged so the one under the mouse can explain itself.
	var hits: Array = []
	for i in choices.size():
		var r := drawn_card_rect(i)
		var rise: float = sin(clampf((t - APPEAR_DELAY - 0.08 * float(i)) / 0.35, 0.0, 1.0) * PI * 0.5)
		r.position.y += (1.0 - rise) * 40.0
		var g: float = float(lift[i]) if i < lift.size() else 0.0
		if g > 0.01:
			draw_rect(r.grow(6.0), Color(1.0, 0.9, 0.55, 0.6 * a * g), false, 4.0)
		DDCardFace.hit_log = hits
		DDCardFace.draw_full(self, String(choices[i]), r, a * rise)
		DDCardFace.hit_log = null
		if picked.has(i):
			# one of the two being taken: a green frame and a tick
			draw_rect(r.grow(8.0), Color(0.45, 0.95, 0.55, a), false, 5.0)
			var tc := Vector2(r.end.x - 4.0, r.position.y + 4.0)
			draw_circle(tc, 18.0, Color(0.2, 0.62, 0.3, a))
			draw_arc(tc, 18.0, 0.0, TAU, 24, Color(1, 1, 1, a), 2.0, true)
			draw_polyline(PackedVector2Array([tc + Vector2(-8, 0), tc + Vector2(-2, 7), tc + Vector2(9, -7)]),
				Color(1, 1, 1, a), 3.5, true)
		draw_string(font, Vector2(r.position.x, r.end.y + 26.0), str(i + 1), HORIZONTAL_ALIGNMENT_CENTER,
			r.size.x, 18, Color(0.8, 0.78, 0.7, 0.8 * a))
	# Skip: grows and brightens under the mouse, with a glow round it
	var sr := drawn_skip_rect()
	var sc := Color(0.24, 0.62, 0.66).lerp(Color(0.38, 0.82, 0.86), skip_lift)
	if skip_lift > 0.01:
		draw_rect(sr.grow(5.0), Color(0.6, 1.0, 1.0, 0.5 * a * skip_lift), false, 4.0)
	draw_rect(sr, Color(sc.r, sc.g, sc.b, a), true)
	draw_rect(sr, Color(0.08, 0.2, 0.22, a), false, 3.0)
	var ssz := int(26.0 * (1.0 + SKIP_GROW * skip_lift))
	draw_string(font, Vector2(sr.position.x, sr.get_center().y + float(ssz) * 0.36), "Skip", HORIZONTAL_ALIGNMENT_CENTER,
		sr.size.x, ssz, Color(1, 1, 1, a))
	if fueled:
		# Take 2: lit only once two cards are picked
		var tr := take_rect()
		var ready2 := can_take_two()
		var tcol := Color(0.86, 0.5, 0.18) if ready2 else Color(0.32, 0.3, 0.3)
		if ready2 and take_hover:
			tcol = tcol.lightened(0.15)
			draw_rect(tr.grow(5.0), Color(1.0, 0.8, 0.5, 0.5 * a), false, 4.0)
		draw_rect(tr, Color(tcol.r, tcol.g, tcol.b, a), true)
		draw_rect(tr, Color(0.2, 0.1, 0.05, a), false, 3.0)
		draw_string(font, Vector2(tr.position.x, tr.get_center().y + 9.0), "Take 2 (%d/2)" % picked.size(),
			HORIZONTAL_ALIGNMENT_CENTER, tr.size.x, 26, Color(1, 1, 1, a if ready2 else 0.55 * a))
	# the tooltip for the icon under the mouse
	last_hits = hits
	tip_hit = {}
	if a >= 1.0 and not done:
		for h in hits:
			if mouse.distance_to(h["c"]) <= float(h["r"]) + 2.0:
				tip_hit = h
		if not tip_hit.is_empty():
			_draw_tip(font, DDCardFace.tip_for(tip_hit), tip_hit["c"], float(tip_hit["r"]))


## The ribbon over the path and raid screens.
func _draw_ribbon(font: Font, vs: Vector2, a: float, text: String, y: float) -> void:
	var bw := 420.0
	var ribbon := Rect2(vs.x * 0.5 - bw * 0.5, y, bw, 56.0)
	var tail := Color(0.62, 0.52, 0.36, a)
	for s in [-1.0, 1.0]:
		var ex: float = ribbon.position.x if s < 0.0 else ribbon.end.x
		draw_colored_polygon(PackedVector2Array([Vector2(ex, y + 10.0), Vector2(ex + s * 54.0, y + 10.0),
			Vector2(ex + s * 38.0, y + 38.0), Vector2(ex + s * 54.0, y + 66.0), Vector2(ex, y + 66.0)]), tail.darkened(0.25))
	draw_rect(ribbon, Color(0.86, 0.76, 0.56, a), true)
	draw_rect(ribbon, Color(0.32, 0.24, 0.14, a), false, 3.0)
	draw_string(font, ribbon.position + Vector2(0, 39.0), text, HORIZONTAL_ALIGNMENT_CENTER, bw, 30,
		Color(0.24, 0.16, 0.08, a))


## Phase "path": the enemy's relics on the left (click one to take it), the
## raid on the right (click it to pick a card from their deck).
func _draw_paths(font: Font, vs: Vector2, a: float) -> void:
	_draw_ribbon(font, vs, a, "Jackpot!" if gamble_won else "Spoils of War", PATH_TOP - 100.0)
	var sub := "take one of their relics  ·  or raid their deck and take a card reward"
	if gamble_won:
		sub = "both: claim one of their relics, then raid their deck and take a card reward"
	draw_string(font, Vector2(0, PATH_TOP - 18.0), sub, HORIZONTAL_ALIGNMENT_CENTER, vs.x, 16, Color(0.85, 0.82, 0.74, a))
	if can_gamble:
		var gr := gamble_rect()
		var gc := Color(0.78, 0.58, 0.16)
		if gamble_hover:
			gc = gc.lightened(0.15)
			draw_rect(gr.grow(5.0), Color(1.0, 0.85, 0.4, 0.5 * a), false, 4.0)
		draw_rect(gr, Color(gc.r, gc.g, gc.b, a), true)
		draw_rect(gr, Color(0.25, 0.15, 0.05, a), false, 3.0)
		DDArt.relic_medal(self, "gambler_chip", Vector2(gr.position.x + 32.0, gr.get_center().y), 20.0, 0.0, -1, 0.0, t)
		draw_string(font, Vector2(gr.position.x + 56.0, gr.get_center().y + 3.0), "Gamble", HORIZONTAL_ALIGNMENT_CENTER,
			gr.size.x - 60.0, 24, Color(1, 1, 1, a))
		draw_string(font, Vector2(gr.position.x + 56.0, gr.get_center().y + 21.0), "50%: both  ·  50%: nothing",
			HORIZONTAL_ALIGNMENT_CENTER, gr.size.x - 60.0, 12, Color(1.0, 0.95, 0.8, a))
	# the relics
	var lp := relic_panel()
	var lit: bool = relic_hover >= 0
	draw_rect(lp, Color(0.1, 0.08, 0.05, 0.94 * a), true)
	draw_rect(lp, Color(1.0, 0.82, 0.4, a) if lit else Color(0.6, 0.5, 0.3, a), false, 3.0 if lit else 2.0)
	draw_string(font, lp.position + Vector2(0, 42.0), "Claim a Relic", HORIZONTAL_ALIGNMENT_CENTER, lp.size.x, 28,
		Color(1.0, 0.88, 0.55, a))
	draw_string(font, lp.position + Vector2(0, 70.0), "one of theirs, to keep", HORIZONTAL_ALIGNMENT_CENTER,
		lp.size.x, 14, Color(0.85, 0.82, 0.74, a))
	if relic_choices.is_empty():
		draw_string(font, lp.position + Vector2(0, lp.size.y * 0.5), "none you don't already have",
			HORIZONTAL_ALIGNMENT_CENTER, lp.size.x, 16, Color(0.7, 0.66, 0.6, a))
	for i in relic_choices.size():
		var id := String(relic_choices[i])
		var rr := relic_row(i)
		var on: bool = i == relic_hover
		draw_rect(rr, Color(0.22, 0.17, 0.1, a) if on else Color(0.15, 0.12, 0.08, a), true)
		if on:
			draw_rect(rr, Color(1.0, 0.88, 0.5, a), false, 2.5)
		var c := Vector2(rr.position.x + 32.0, rr.get_center().y)
		DDArt.relic_medal(self, id, c, 23.0, 0.0, -1, 0.0, t)
		draw_string(font, Vector2(c.x + 34.0, c.y + 6.0), RELIC_DB.relic_name(id), HORIZONTAL_ALIGNMENT_LEFT,
			rr.size.x - 72.0, 16, Color(0.95, 0.92, 0.85, a))
	if relic_hover >= 0:
		# what the hovered one does, along the panel's foot
		var body := String(RELIC_DB.get_relic(String(relic_choices[relic_hover])).get("text", ""))
		draw_multiline_string(font, Vector2(lp.position.x + 20.0, lp.end.y - 54.0), body, HORIZONTAL_ALIGNMENT_CENTER,
			lp.size.x - 40.0, 15, -1, Color(0.92, 0.9, 0.85, a))
	# the raid
	var rp := raid_panel()
	var can_raid := _raid_open()
	var rlit: bool = raid_hover and can_raid
	draw_rect(rp, Color(0.05, 0.08, 0.1, 0.94 * a), true)
	draw_rect(rp, Color(0.55, 0.95, 1.0, a) if rlit else Color(0.3, 0.5, 0.55, a), false, 3.0 if rlit else 2.0)
	draw_string(font, rp.position + Vector2(0, 42.0), "Raid their Deck", HORIZONTAL_ALIGNMENT_CENTER, rp.size.x, 28,
		Color(0.7, 0.95, 1.0, a))
	draw_string(font, rp.position + Vector2(0, 70.0), "a card of theirs  +  a card reward", HORIZONTAL_ALIGNMENT_CENTER,
		rp.size.x, 14, Color(0.8, 0.86, 0.88, a))
	# three of their cards in a stepped row in the middle (upright: a card face
	# sets its own draw transform, so it cannot be turned from here)
	var shown: int = mini(3, deck_choices.size())
	var cs := Vector2(150.0, 204.0)
	var mid := Vector2(rp.get_center().x, rp.position.y + 290.0)
	for k in shown:
		var off: float = float(k) - float(shown - 1) * 0.5
		var rise: float = 14.0 if rlit else 0.0
		var cc := mid + Vector2(off * 140.0, absf(off) * 18.0 - rise)
		DDCardFace.draw(self, String(deck_choices[k]), Rect2(cc - cs * 0.5, cs), a)
	var foot := "they had no deck"
	if gamble_won and not can_raid and not deck_choices.is_empty():
		foot = "claim a relic first"
	elif can_raid:
		foot = "%d different cards to choose from" % deck_choices.size()
	draw_string(font, Vector2(rp.position.x, rp.end.y - 30.0), foot, HORIZONTAL_ALIGNMENT_CENTER, rp.size.x, 15,
		Color(0.8, 0.86, 0.88, a))


## The chip in the air (phase "flip": it spins, slowing, and lands) and the
## bust screen (phase "bust": no reward, Continue).
func _draw_gamble(font: Font, vs: Vector2, a: float) -> void:
	var c := Vector2(vs.x * 0.5, vs.y * 0.42)
	var landed: bool = phase == "bust" or flip_t >= FLIP_TIME * 0.8
	var u: float = clampf(flip_t / (FLIP_TIME * 0.8), 0.0, 1.0)
	# spins fast and slows to a stop, rising and falling once
	var turns: float = 5.0 * (1.0 - (1.0 - u) * (1.0 - u))
	var sx: float = absf(cos(turns * PI)) if not landed else 1.0
	var rise: float = sin(u * PI) * 90.0 if not landed else 0.0
	var r := 70.0
	draw_set_transform(c - Vector2(0, rise), 0.0, Vector2(maxf(0.05, sx), 1.0))
	DDArt.relic_medal(self, "gambler_chip", Vector2.ZERO, r, 0.0, -1, 0.0, t)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if not landed:
		_draw_ribbon(font, vs, a, "The chip is in the air...", 110.0)
		return
	if gamble_won:
		_draw_ribbon(font, vs, a, "Jackpot!", 110.0)
		return
	_draw_ribbon(font, vs, a, "Bust", 110.0)
	draw_line(c + Vector2(-r, -r), c + Vector2(r, r), Color(0.9, 0.2, 0.2, a), 8.0, true)
	draw_line(c + Vector2(-r, r), c + Vector2(r, -r), Color(0.9, 0.2, 0.2, a), 8.0, true)
	draw_string(font, Vector2(0, c.y + r + 50.0), "the chip came up empty: no reward this time", HORIZONTAL_ALIGNMENT_CENTER,
		vs.x, 18, Color(0.88, 0.84, 0.76, a))
	var br := back_rect()
	var fill := Color(0.3, 0.32, 0.38)
	if back_hover:
		fill = fill.lightened(0.15)
	draw_rect(br, Color(fill.r, fill.g, fill.b, a), true)
	draw_rect(br, Color(0.1, 0.1, 0.14, a), false, 3.0)
	draw_string(font, Vector2(br.position.x, br.get_center().y + 9.0), "Continue", HORIZONTAL_ALIGNMENT_CENTER,
		br.size.x, 26, Color(1, 1, 1, a))


## A side's colour from the arena (team_colors), lightened a little to read on
## the dark backdrop; a fallback if there is no arena.
func _side_color(team: int) -> Color:
	if arena != null and is_instance_valid(arena) and "team_colors" in arena:
		var cols: Array = arena.team_colors
		if team < cols.size():
			return (cols[team] as Color).lightened(0.15)
	return Color(0.4, 0.6, 1.0) if team == 0 else Color(1.0, 0.4, 0.35)


## Phase "steal": their deck, each card once. Click one to hold it (its border
## stays lit, hovering others no longer moves the highlight, Back becomes
## Confirm); click it again to let go, or another to hold that one instead.
## The full face under the row follows the mouse, else shows the held card.
func _draw_steal(font: Font, vs: Vector2, a: float) -> void:
	_draw_ribbon(font, vs, a, "Raid their Deck", 110.0)
	var held := steal_pick >= 0
	var hint := "click a card to choose it  ·  then choose a card reward"
	if held:
		hint = "%s chosen  ·  Confirm to put it in your deck, or click it again to let go" % DDCard.pretty(
			String(deck_choices[steal_pick]))
	draw_string(font, Vector2(0, 204.0), hint, HORIZONTAL_ALIGNMENT_CENTER, vs.x, 16, Color(0.85, 0.82, 0.74, a))
	# hover in their colour, the held card in yours; both can show at once
	var mine := _side_color(0)
	var theirs := _side_color(1)
	for i in deck_choices.size():
		var r := steal_rect(i)
		var is_held := i == steal_pick
		var is_hover := i == steal_hover
		if is_held or is_hover:
			r = r.grow(6.0)
		DDCardFace.draw(self, String(deck_choices[i]), r, a)
		if is_held:
			draw_rect(r.grow(3.0), Color(mine.r, mine.g, mine.b, a), false, 5.0)
		if is_hover:
			# outside the held border when it is the same card, so both read
			draw_rect(r.grow(9.0 if is_held else 3.0), Color(theirs.r, theirs.g, theirs.b, a), false, 4.0)
	var shown: int = steal_hover if steal_hover >= 0 else steal_pick
	if shown >= 0:
		# the hovered (or held) one in full, under the row
		var big := Vector2(240.0, 368.0)
		var last_r := steal_rect(deck_choices.size() - 1)
		var fr := Rect2(Vector2(vs.x * 0.5 - big.x * 0.5, last_r.end.y + 24.0), big)
		if fr.end.y > back_rect().position.y - 12.0:
			fr.position.y = back_rect().position.y - 12.0 - big.y
		DDCardFace.draw_full(self, String(deck_choices[shown]), fr, a)
	# Back, or Confirm while a card is held
	var br := back_rect()
	var fill := Color(0.3, 0.32, 0.38)
	if held:
		fill = Color(0.86, 0.6, 0.18)
	if back_hover:
		fill = fill.lightened(0.15)
		if held:
			draw_rect(br.grow(5.0), Color(1.0, 0.85, 0.5, 0.5 * a), false, 4.0)
	draw_rect(br, Color(fill.r, fill.g, fill.b, a), true)
	draw_rect(br, Color(0.1, 0.1, 0.14, a), false, 3.0)
	draw_string(font, Vector2(br.position.x, br.get_center().y + 9.0), "Confirm" if held else "Back",
		HORIZONTAL_ALIGNMENT_CENTER, br.size.x, 26, Color(1, 1, 1, a))


## "Relic gained": the medallion, its name and what it does, across the top.
func _draw_relic_notice(font: Font, vs: Vector2, a: float) -> void:
	var box := Rect2(vs.x * 0.5 - 330.0, 18.0, 660.0, 74.0)
	draw_rect(box, Color(0.1, 0.08, 0.05, 0.92 * a), true)
	draw_rect(box, Color(1.0, 0.82, 0.4, a), false, 2.5)
	DDArt.relic_medal(self, relic_id, box.position + Vector2(44.0, 37.0), 27.0, 0.0, -1, 0.0, t)
	draw_string(font, box.position + Vector2(86.0, 28.0), "RELIC GAINED:  %s" % RELIC_DB.relic_name(relic_id),
		HORIZONTAL_ALIGNMENT_LEFT, box.size.x - 100.0, 18, Color(1.0, 0.88, 0.55, a))
	draw_string(font, box.position + Vector2(86.0, 54.0), String(RELIC_DB.get_relic(relic_id).get("text", "")),
		HORIZONTAL_ALIGNMENT_LEFT, box.size.x - 100.0, 14, Color(0.92, 0.9, 0.85, a))


## Fueled, step 2: the whole deck, click the card to remove; Back returns.
func _draw_remove(font: Font, vs: Vector2, a: float) -> void:
	var run = get_node_or_null("/root/Run")
	if run == null:
		return
	draw_string(font, Vector2(0, 150.0), "Remove a card from your deck", HORIZONTAL_ALIGNMENT_CENTER, vs.x, 30,
		Color(1.0, 0.86, 0.55, a))
	var taking := "%s  +  %s" % [DDCard.pretty(String(choices[int(picked[0])])), DDCard.pretty(String(choices[int(picked[1])]))]
	draw_string(font, Vector2(0, 186.0), "taking  %s   ·   click the card to lose" % taking, HORIZONTAL_ALIGNMENT_CENTER,
		vs.x, 16, Color(0.85, 0.82, 0.74, a))
	for i in run.deck.size():
		var r := deck_rect(i)
		if i == remove_hover:
			r = r.grow(5.0)
		DDCardFace.draw(self, String(run.deck[i]), r, a)
		if i == remove_hover:
			draw_rect(r.grow(3.0), Color(1.0, 0.35, 0.3, a), false, 4.0)
			draw_line(r.position + Vector2(14, 14), r.end - Vector2(14, 14), Color(1.0, 0.3, 0.25, 0.85 * a), 5.0, true)
			draw_line(Vector2(r.end.x - 14, r.position.y + 14), Vector2(r.position.x + 14, r.end.y - 14),
				Color(1.0, 0.3, 0.25, 0.85 * a), 5.0, true)
	var br := back_rect()
	draw_rect(br, Color(0.3, 0.32, 0.38, a) if not back_hover else Color(0.4, 0.43, 0.5, a), true)
	draw_rect(br, Color(0.1, 0.1, 0.14, a), false, 3.0)
	draw_string(font, Vector2(br.position.x, br.get_center().y + 9.0), "Back", HORIZONTAL_ALIGNMENT_CENTER, br.size.x, 26,
		Color(1, 1, 1, a))


## A dark box with the icon's name and what it means, above the icon (below it
## if there is no room), kept on screen.
func _draw_tip(font: Font, tip: Array, at: Vector2, r: float) -> void:
	var vs := get_viewport_rect().size
	var title := String(tip[0])
	var body := String(tip[1])
	var w: float = clampf(maxf(font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x,
		font.get_string_size(body, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x) + 20.0, 120.0, 300.0)
	var body_h: float = font.get_multiline_string_size(body, HORIZONTAL_ALIGNMENT_LEFT, w - 20.0, 13).y
	var h: float = 34.0 + body_h
	var box := Rect2(at.x - w * 0.5, at.y - r - 10.0 - h, w, h)
	if box.position.y < 4.0:
		box.position.y = at.y + r + 10.0
	box.position.x = clampf(box.position.x, 4.0, vs.x - w - 4.0)
	draw_rect(box, Color(0.08, 0.07, 0.11, 0.95), true)
	draw_rect(box, Color(1.0, 0.88, 0.5, 0.9), false, 2.0)
	draw_string(font, box.position + Vector2(10.0, 22.0), title, HORIZONTAL_ALIGNMENT_LEFT, w - 20.0, 16,
		Color(1.0, 0.9, 0.6))
	draw_multiline_string(font, box.position + Vector2(10.0, 42.0), body, HORIZONTAL_ALIGNMENT_LEFT, w - 20.0, 13, -1,
		Color(0.9, 0.9, 0.92))
