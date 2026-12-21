extends Control

## The online screen (scenes/lobby.tscn): host a lobby or join one by its code, then
## wait in it with the others until the host starts a run. All the state lives in the
## `Net` autoload; this only shows it and passes clicks on.
##
##   not in a lobby   your name, HOST A LOBBY (2-4 players), a code box and JOIN
##   in a lobby       the code (COPY it, send it), a row per seat (empty seats are
##                    played by bots), READY for guests, START RUN for the host
##
## Everything is built in code from plain Controls on the title screen's graph paper.

const TITLE_SCENE := "res://scenes/title.tscn"
const PAPER := Color(0.965, 0.958, 0.94)
const INK := Color(0.16, 0.13, 0.2)
const ACCENT := Color(0.36, 0.25, 0.65)
const ACCENT_SOFT := Color(0.91, 0.88, 0.99)
const WARN := Color(0.75, 0.2, 0.12)
const GOOD := Color(0.17, 0.6, 0.47)
const CELL := 25.0

var connect_box: VBoxContainer
var lobby_box: VBoxContainer
var name_edit: LineEdit
var code_edit: LineEdit
var seats_option: OptionButton
var code_label: Label
var hint_label: Label
var seat_rows: VBoxContainer
var status_label: Label
var ready_button: Button
var start_button: Button
var copy_button: Button
var host_button: Button
var join_button: Button
var back_button: Button
var leave_button: Button


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var column := VBoxContainer.new()
	column.custom_minimum_size = Vector2(780, 0)
	column.add_theme_constant_override("separation", 18)
	center.add_child(column)

	column.add_child(_label("ONLINE", 64, INK, HORIZONTAL_ALIGNMENT_CENTER))
	column.add_child(_label("Play a run with friends. Empty seats are played by bots.", 22, INK.lerp(PAPER, 0.35), HORIZONTAL_ALIGNMENT_CENTER))

	connect_box = VBoxContainer.new()
	connect_box.add_theme_constant_override("separation", 16)
	column.add_child(connect_box)
	_build_connect_box()

	lobby_box = VBoxContainer.new()
	lobby_box.add_theme_constant_override("separation", 14)
	column.add_child(lobby_box)
	_build_lobby_box()

	status_label = _label("", 22, WARN, HORIZONTAL_ALIGNMENT_CENTER)
	status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(status_label)

	back_button = _button("BACK", _on_back, false)
	back_button.custom_minimum_size = Vector2(180, 54)
	back_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	column.add_child(back_button)

	Net.changed.connect(_refresh)
	_refresh()


# ------------------------------------------------------------------ building

func _build_connect_box() -> void:
	var name_row := HBoxContainer.new()
	name_row.add_theme_constant_override("separation", 12)
	name_row.add_child(_label("Your name", 24, INK, HORIZONTAL_ALIGNMENT_LEFT, 150))
	name_edit = _line_edit(Net.player_name(), "Player", 24)
	name_edit.max_length = DDLobbyServer.MAX_NAME
	name_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_edit.text_submitted.connect(func(_t): Net.set_player_name(name_edit.text))
	name_edit.focus_exited.connect(func(): Net.set_player_name(name_edit.text))
	name_row.add_child(name_edit)
	connect_box.add_child(name_row)

	var host_row := HBoxContainer.new()
	host_row.add_theme_constant_override("separation", 12)
	host_button = _button("HOST A LOBBY", _on_host, true)
	host_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	host_row.add_child(host_button)
	seats_option = OptionButton.new()
	for n in [2, 3, 4]:
		seats_option.add_item("%d players" % n, n)
	seats_option.select(2)
	seats_option.add_theme_font_size_override("font_size", 24)
	seats_option.custom_minimum_size = Vector2(190, 64)
	for sty in ["normal", "pressed", "focus"]:
		seats_option.add_theme_stylebox_override(sty, _box(Color(1, 1, 1), ACCENT, 3))
	seats_option.add_theme_stylebox_override("hover", _box(ACCENT_SOFT, ACCENT, 3))
	for col in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		seats_option.add_theme_color_override(col, ACCENT)
	host_row.add_child(seats_option)
	connect_box.add_child(host_row)

	connect_box.add_child(_label("or join a friend's lobby", 22, INK.lerp(PAPER, 0.35), HORIZONTAL_ALIGNMENT_CENTER))

	var join_row := HBoxContainer.new()
	join_row.add_theme_constant_override("separation", 12)
	code_edit = _line_edit("", "LOBBY CODE", 30)
	code_edit.max_length = 12
	code_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	code_edit.text_submitted.connect(func(_t): _on_join())
	join_row.add_child(code_edit)
	join_button = _button("JOIN", _on_join, true)
	join_button.custom_minimum_size = Vector2(190, 64)
	join_row.add_child(join_button)
	connect_box.add_child(join_row)


func _build_lobby_box() -> void:
	lobby_box.add_child(_label("LOBBY CODE", 22, INK.lerp(PAPER, 0.35), HORIZONTAL_ALIGNMENT_CENTER))
	code_label = _label("-----", 96, ACCENT, HORIZONTAL_ALIGNMENT_CENTER)
	lobby_box.add_child(code_label)
	copy_button = _button("COPY CODE", _on_copy, false)
	copy_button.custom_minimum_size = Vector2(240, 54)
	copy_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	lobby_box.add_child(copy_button)
	hint_label = _label("", 22, INK.lerp(PAPER, 0.35), HORIZONTAL_ALIGNMENT_CENTER)
	lobby_box.add_child(hint_label)
	seat_rows = VBoxContainer.new()
	seat_rows.add_theme_constant_override("separation", 8)
	lobby_box.add_child(seat_rows)
	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 12)
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	ready_button = _button("READY", _on_ready, false)
	ready_button.custom_minimum_size = Vector2(220, 64)
	buttons.add_child(ready_button)
	start_button = _button("START RUN", _on_start, true)
	start_button.custom_minimum_size = Vector2(260, 64)
	buttons.add_child(start_button)
	leave_button = _button("LEAVE", _on_leave, false)
	leave_button.custom_minimum_size = Vector2(180, 64)
	buttons.add_child(leave_button)
	lobby_box.add_child(buttons)


func _label(text: String, font_size: int, color: Color, align := HORIZONTAL_ALIGNMENT_LEFT, min_w := 0) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = align
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	if min_w > 0:
		l.custom_minimum_size = Vector2(min_w, 0)
	return l


func _line_edit(text: String, placeholder: String, font_size: int) -> LineEdit:
	var e := LineEdit.new()
	e.text = text
	e.placeholder_text = placeholder
	e.custom_minimum_size = Vector2(0, 64)
	e.add_theme_font_size_override("font_size", font_size)
	e.add_theme_color_override("font_color", INK)
	e.add_theme_color_override("font_placeholder_color", INK.lerp(PAPER, 0.6))
	e.add_theme_stylebox_override("normal", _box(Color(1, 1, 1), INK, 3))
	e.add_theme_stylebox_override("focus", _box(Color(1, 1, 1), ACCENT, 4))
	return e


func _button(text: String, cb: Callable, primary: bool) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, 64)
	b.add_theme_font_size_override("font_size", 26)
	var fill := ACCENT if primary else Color(1, 1, 1)
	var ink := Color(1, 1, 1) if primary else ACCENT
	b.add_theme_color_override("font_color", ink)
	b.add_theme_color_override("font_hover_color", ink)
	b.add_theme_color_override("font_pressed_color", ink)
	b.add_theme_color_override("font_disabled_color", INK.lerp(PAPER, 0.55))
	b.add_theme_stylebox_override("normal", _box(fill, ACCENT, 3))
	b.add_theme_stylebox_override("hover", _box(fill.lerp(ACCENT_SOFT, 0.0 if primary else 0.8), ACCENT, 3))
	b.add_theme_stylebox_override("pressed", _box(fill.darkened(0.12), ACCENT, 3))
	b.add_theme_stylebox_override("disabled", _box(Color(0.93, 0.93, 0.93), INK.lerp(PAPER, 0.6), 3))
	b.pressed.connect(cb)
	return b


func _box(fill: Color, border: Color, width: int) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = fill
	sb.border_color = border
	sb.set_border_width_all(width)
	sb.set_corner_radius_all(8)
	sb.content_margin_left = 16
	sb.content_margin_right = 16
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	return sb


# ------------------------------------------------------------------ drawing

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), PAPER, true)
	var o := size * 0.5
	var minor := Color(INK.r, INK.g, INK.b, 0.05)
	var major := Color(INK.r, INK.g, INK.b, 0.1)
	var x := fmod(o.x, CELL)
	var i := 0
	while x < size.x:
		draw_line(Vector2(x, 0), Vector2(x, size.y), major if int(round((x - o.x) / CELL)) % 5 == 0 else minor, 1.0)
		x += CELL
	var y := fmod(o.y, CELL)
	while y < size.y:
		draw_line(Vector2(0, y), Vector2(size.x, y), major if int(round((y - o.y) / CELL)) % 5 == 0 else minor, 1.0)
		y += CELL


# ------------------------------------------------------------------ state

func _refresh() -> void:
	var in_lobby: bool = Net.in_lobby()
	connect_box.visible = not in_lobby
	lobby_box.visible = in_lobby
	back_button.visible = not in_lobby
	status_label.text = Net.status
	host_button.disabled = Net.waiting
	join_button.disabled = Net.waiting
	if not in_lobby:
		return
	var c: DDNet = Net.client
	code_label.text = c.code
	var humans := c.seats.size()
	hint_label.text = "Send this code to up to %d friends. Seats nobody takes are bots." % (c.max_seats - 1) if humans < c.max_seats else "The lobby is full."
	for child in seat_rows.get_children():
		seat_rows.remove_child(child)
		child.queue_free()
	for i in c.max_seats:
		seat_rows.add_child(_seat_row(i, c))
	var is_host: bool = c.is_host()
	ready_button.visible = not is_host
	var me_ready := false
	for s in c.seats:
		if int(s["seat"]) == c.seat:
			me_ready = bool(s["ready"])
	ready_button.text = "READY" if not me_ready else "NOT READY"
	start_button.visible = is_host
	start_button.text = "START RUN (%d player%s)" % [humans, "" if humans == 1 else "s"]
	if not is_host:
		hint_label.text = "Waiting for the host to start the run..."


func _seat_row(i: int, c: DDNet) -> Control:
	var info: Dictionary = {}
	for s in c.seats:
		if int(s["seat"]) == i:
			info = s
	var row := PanelContainer.new()
	var human := not info.is_empty()
	row.add_theme_stylebox_override("panel", _box(Color(1, 1, 1) if human else Color(0.95, 0.95, 0.95), ACCENT if human else INK.lerp(PAPER, 0.6), 3))
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 14)
	row.add_child(h)
	h.add_child(_label("%d" % (i + 1), 26, ACCENT if human else INK.lerp(PAPER, 0.6), HORIZONTAL_ALIGNMENT_CENTER, 36))
	var who := String(info["name"]) if human else "Bot"
	if human and i == c.seat:
		who += "  (you)"
	var name_label := _label(who, 28, INK if human else INK.lerp(PAPER, 0.5))
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(name_label)
	if human and i == c.host_seat:
		h.add_child(_label("HOST", 22, ACCENT, HORIZONTAL_ALIGNMENT_RIGHT, 80))
	if human and bool(info["ready"]):
		h.add_child(_label("READY", 22, GOOD, HORIZONTAL_ALIGNMENT_RIGHT, 90))
	if not human:
		h.add_child(_label("fills in", 20, INK.lerp(PAPER, 0.5), HORIZONTAL_ALIGNMENT_RIGHT, 90))
	return row


# ------------------------------------------------------------------ actions

func _on_host() -> void:
	Net.set_player_name(name_edit.text)
	Net.host(seats_option.get_selected_id())


func _on_join() -> void:
	Net.set_player_name(name_edit.text)
	Net.join(code_edit.text)


func _on_copy() -> void:
	if Net.client != null:
		DisplayServer.clipboard_set(Net.client.code)
		copy_button.text = "COPIED"
		get_tree().create_timer(1.5).timeout.connect(func(): if is_instance_valid(copy_button): copy_button.text = "COPY CODE")


func _on_ready() -> void:
	if Net.client == null:
		return
	var me_ready := false
	for s in Net.client.seats:
		if int(s["seat"]) == Net.client.seat:
			me_ready = bool(s["ready"])
	Net.client.set_ready(not me_ready)


func _on_start() -> void:
	Net.start_run()


func _on_leave() -> void:
	Net.leave()
	_refresh()


func _on_back() -> void:
	Net.leave()
	get_tree().change_scene_to_file(TITLE_SCENE)


func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		if Net.in_lobby():
			_on_leave()
		else:
			_on_back()
		get_viewport().set_input_as_handled()
