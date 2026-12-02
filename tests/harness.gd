extends Node
## What every test method receives as `t`: a fresh arena plus helpers to set it up,
## let the fight run for a while, and check numbers. See tests/README.md.
##
## The arena is a plain match (no run), both bots off, deck dealt from a fixed
## seed, so the same test gives the same result every time. Note the commanders
## are still picked at random by arena._ready(); set `t.arena.ability` if a test
## depends on them.

const ARENA_SCENE := preload("res://scenes/arena.tscn")

var arena: Node = null
var label := ""
var checks := 0
var fails := 0
var done := false


## Rebuild the arena. Options (all optional):
##   relics0 / relics1: Array of relic ids, given before the fight starts (so
##       start-of-fight relics such as whetstone apply)
##   bots: [bool, bool] (default [false, false])
##   seed: deck shuffle seed (default 1)
##   gold: starting gold for both sides (default: the arena's own)
func restart(opts: Dictionary = {}) -> void:
	teardown()
	Run.menu_choice = "match"
	get_tree().paused = false
	var a: Node = ARENA_SCENE.instantiate()
	a.bot_players = (opts.get("bots", [false, false]) as Array).duplicate()
	a.relics = [(opts.get("relics0", []) as Array).duplicate(), (opts.get("relics1", []) as Array).duplicate()]
	add_child(a)
	arena = a
	# _ready() dealt from a random shuffle; deal again from a fixed seed
	arena._build_decks(int(opts.get("seed", 1)))
	if opts.has("gold"):
		arena.gold = [float(opts["gold"]), float(opts["gold"])]
	await get_tree().physics_frame


func teardown() -> void:
	if arena != null and is_instance_valid(arena):
		remove_child(arena)
		arena.free()
	arena = null


# ------------------------------------------------------------------ time

## Let the fight run `n` physics ticks (60 per second under --fixed-fps 60).
func ticks(n: int) -> void:
	for _i in n:
		await get_tree().physics_frame


## Let the fight run `s` seconds of game time.
func seconds(s: float) -> void:
	await ticks(int(round(s * float(Engine.physics_ticks_per_second))))


# ------------------------------------------------------------------ checks

## Record one requirement. Prints PASS/FAIL with the detail on failure.
func check(name: String, ok: bool, detail: String = "") -> bool:
	checks += 1
	if ok:
		print("  ok   %s" % name)
	else:
		fails += 1
		print("  FAIL %s%s" % [name, ("  " + detail) if detail != "" else ""])
	return ok


func equal(name: String, got, want) -> bool:
	return check(name, got == want, "expected %s, got %s" % [str(want), str(got)])


func near(name: String, got: float, want: float, eps: float = 0.001) -> bool:
	return check(name, absf(got - want) <= eps, "expected %s (+/- %s), got %s" % [str(want), str(eps), str(got)])


# ------------------------------------------------------------------ board

## The centre of a tile. Rows run 0 (team 1's back line, top) to 29 (team 0's
## back line, bottom); the river is rows 14-15. Columns 0-17.
func tile(col: float, row: float) -> Vector2:
	return arena.tile_center(col + 0.5, row + 0.5)


## Put a troop down directly (no gold, no hand), as arena.spawn_troop does.
## Returns the unit (the first one, for cards that put down several).
func spawn(kind: String, team: int, col: float, row: float) -> Node:
	var before: int = arena.units.size()
	var u: Node = arena.spawn_troop(kind, team, tile(col, row))
	if u == null and arena.units.size() > before:
		u = arena.units[before]
	return u


## Every live unit of `kind` (any team when team < 0).
func units_of(kind: String, team: int = -1) -> Array:
	var out: Array = []
	for u in arena.units:
		if is_instance_valid(u) and not bool(u.dead) and String(u.kind) == kind and (team < 0 or int(u.team) == team):
			out.append(u)
	return out


## Replace `team`'s hand with these cards (new ids), as if just drawn.
func set_hand(team: int, cards: Array) -> void:
	arena.hands[team] = cards.duplicate()
	arena.hand_ids[team] = []
	arena.charges[team] = {}
	arena._sync_ids(team)


## Play the card in hand slot `index` for `team` at a tile, through the real
## deploy path (gold, relic hooks, upgrades, cycling). Tops gold up first unless
## pay is false.
func play(team: int, index: int, col: float, row: float, top_up: bool = true) -> void:
	if top_up:
		arena.gold[team] = float(arena.gold_max)
	arena.deploy(team, index, tile(col, row))
