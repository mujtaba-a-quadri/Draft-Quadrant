extends Node

## The run layer's state, as an autoload ("Run" in project.godot) so it outlives
## the scene changes between the map and the fights. No class_name on purpose (a
## new class_name needs an editor rescan before a headless run can see it).
##
## A run is one act: a map of ROWS floors of rooms plus the boss above them,
## generated from the run seed the way Slay the Spire builds its maps
## (`_gen_map`). You start by picking your commander and one relic
## (`picking`), then climb one room per floor (`enter`). Fights carry your deck,
## your **commander's HP**, and your **side towers' HP**: between fights a side
## tower still standing gets back SIDE_REGEN of what it is missing, and one that
## fell is rebuilt at SIDE_REBUILT of its max (`report`). Lose a fight and the
## run is over; reach the boss (there is none yet) and it is won.
##
## The map scene (`run_map.gd`) shows the map and every room that is not a
## fight (campfire, shop, card reward, treasure, the end); a fight room changes to the
## arena, which reads it in `arena._apply_run()`, reports once when the match
## ends (`report()`), shows the card reward after a win, and goes back to the
## map. `--run=<seed>` straight into the arena (the dev scenarios) skips the
## picks and plays the first floor's fight.

const COMMANDER_MAX := 250.0

## What you start with: ten cards, repeats allowed. Deliberately plain basics
## (Militia, Archibald the bard archer, Honeycreepers, a Firebolt, the Alchemist), two that
## draw a card (Hot Chicken, Snowman) and one blunt win condition, Humbaba: weak
## enough that every card you draft is a visible step up, but always with a way
## to take a tower. Every card not in it can be drafted (draft_pool).
const STARTER_DECK := ["troll", "alchemist", "chicken", "snowman", "militia", "militia", "militia",
	"archibald", "honeycreeper", "firebolt"]

## The elite pool: which boss an "elite" room can be, and its name. One is
## picked per room from the run seed (encounter).
const ELITES := {"spider": "Ballista Matriarch", "kraken": "South Sea Kraken"}

## The monster rooms' bots, by how far up the map the room is: TIERS[i] covers
## floors up to and including TIER_TOP[i]. Each room draws one of its tier's
## decks from the run seed.
const TIER_TOP := [3, 6, 9]
const TIERS := [
	[
		# the first fights are on basics too, with the same blunt win condition, so
		# the starter can win them
		{"name": "Border Skirmish", "deck": ["militia", "militia", "militia", "archibald", "snowman", "firebolt", "hero", "troll"]},
		{"name": "Goblin Scouts", "deck": ["militia", "militia", "archibald", "archibald", "honeycreeper", "snowman", "firebolt", "chicken"]},
	],
	[
		{"name": "Swamp Patrol", "deck": ["troll", "frog", "frog", "fu", "penny", "aphid", "snowball", "idol"]},
		{"name": "Hill Raiders", "deck": ["goatrider", "wolves", "meerkats", "brawler", "elf", "firebolt", "hedgehog", "lizard"]},
	],
	[
		{"name": "The Chained Keep", "deck": ["dragon", "alchemist", "warren", "ovomachine", "laniakea", "femme", "gilgamesh", "wu", "neko"]},
		{"name": "Iron Phalanx", "deck": ["phalanx", "ballista", "valkyrie", "obsidian", "fireball", "mantis", "zombie", "slate", "wu"]},
	],
]

# ---------------------------------------------------------------------- the map

## Floors of rooms (1..ROWS); the boss is floor ROWS + 1.
const ROWS := 9
const FLOORS := ROWS + 1
## Columns, and how many paths are walked up the grid to make the map.
const MAP_W := 7
const PATHS := 6
## Fixed floors (0-based rows): all fights on the first, all treasure halfway,
## all campfires right before the boss.
const TREASURE_ROW := 4
const REST_ROW := ROWS - 1
## Elites and campfires never come this early (rows below it), Slay the Spire's
## "not before floor 6 of 15" shrunk to this map.
const EARLY_ROWS := 3
## How often each room type is rolled where the floor is not fixed (Slay the
## Spire's own odds).
const ROOM_WEIGHTS := {"monster": 53, "draft": 22, "rest": 12, "elite": 8, "shop": 5}
## Card reward rooms ("draft", where Slay the Spire has its ? rooms). Each is
## one kind, picked per room from the run seed: "species" (a tribe), "cost" or
## "type" (troop / building / spell). The room offers DRAFT_OPTIONS of that kind
## as tall panels; the one picked deals DRAFT_CARDS different cards of it from
## the draft pool: take one or skip. A room's kind shows on the map only once it
## is DRAFT_SIGHT steps or fewer ahead of you (and stays shown after).
const DRAFT_KINDS := ["species", "cost", "type"]
const DRAFT_TYPES := ["troop", "building", "spell"]
const DRAFT_OPTIONS := 3
const DRAFT_CARDS := 3
const DRAFT_SIGHT := 3
## an option is only offered with at least this many cards behind it (relaxed
## to 1 when too few options qualify)
const DRAFT_MIN := 3
## Room types that never follow themselves along a path.
const NO_REPEAT := ["elite", "rest", "shop"]

## Side towers between fights: a standing one gets back this share of what it
## is missing; a fallen one comes back at this share of its max.
const SIDE_REGEN := 0.7
const SIDE_REBUILT := 0.45
## A campfire's rest: this share of the commander's max HP.
const REST_HEAL := 0.6

var active := false
var run_seed := 0
## Seats (step C1). One run can be shared by up to 8 people: they all get the same
## map and the same room encounters (both come from `run_seed`), and each has its
## own picks, deck, relics, HP and offers (rolled from `player_seed()`). A solo run
## is seat 0 of one, and `player_seed()` is then `run_seed`, so it is what it always was.
var seat := 0
## The seats that are people (the rest of the lobby's seats are bots), in seat order.
var humans: Array = [0]
## Every seat's public face, for the map: [{seat, name, pos: Vector2i, floor, hp, state}].
## `state` is "map", "fight", "waiting", "won", or "out". Yours is kept in step by
## `public_state()`; the others arrive over the network (C2).
var party: Array = []
var shared := false
## Standing at a monster room, waiting for another player's fight (C3). Shown to the
## others as the state "waiting".
var waiting := false
## When this fight is another player's run (the pairing in C3): their loadout, which
## stands in for the room's encounter, commander, relics and scaling until the fight
## is over. {name, seat, deck, deck_up, ability, relics, puissance, armor}. The fight
## is played by a bot with their deck until the networked match (step D) replaces it.
var pvp: Dictionary = {}
var deck: Array = []
## parallel to `deck`: true for an upgraded copy ("<name>+")
var deck_up: Array = []
var commander_hp := COMMANDER_MAX
## your two side towers' HP going into the next fight (-1: full)
var side_hp := [-1.0, -1.0]
## map[row] is a Dictionary column -> {"type": String, "next": [columns in row+1]}
var map: Array = []
## where you stand: row -1 before the first floor
var pos := Vector2i(-1, -1)
## the rooms you have stood in, in order
var path: Array = []
## the room you are in is done (its fight won, its campfire used, ...)
var room_done := true
## the 0-based floor you stand on (kept for the arena: seeds and banners)
var floor_index := 0
## your commander for the whole run
var ability := "tentacle"
## the run's start is two picks: your commander, then a blessing (two offered
## out of BLESSINGS, Slay the Spire's Neow); `picking` stays true until the
## blessing is settled (finish_blessing)
var picking := false
var picked_commander := false
## The blessings a run can open with: a card reward (1 of 3, or skip), a random
## relic, 2 random cards upgraded, 1 card of your choice upgraded, or 2 random
## cards from the draft pool added. Two are offered, seeded by the run.
const BLESSINGS := ["card_reward", "relic", "upgrade2", "upgrade1", "cards2"]
const BLESSING_OFFER := 2
## the one chosen ("" until then), and what it gave (relic ids or card kinds)
var blessing := ""
var blessing_got: Array = []
## Puissance and Armor every fight of the run starts with (relics will raise
## these); the arena copies them in and builds on them for that fight only.
var puissance := 0.0
var armor := 0.0
## Relics held (ids in scripts/relic_db.gd): your commander's own and the one you
## picked, then one after every elite won, every treasure, and every 2nd
## regular fight won.
const RELIC_DB := preload("res://scripts/relic_db.gd")
var relics: Array = []
var normal_wins := 0
## Fuel for the Fire: a reward was skipped, so the next one is the 4-card kind
## (take 2 and remove 1, or skip again).
var fueled := false
## the match just played: {"won", "winner", "commander_hp", "name"}; empty while playing
var last: Dictionary = {}
## one entry per finished fight
var history: Array = []
var over := false
var won_run := false
## After a won fight, a card reward: pick 1 of REWARD_CHOICES different cards,
## or skip. `rewarded` is set once it has been taken or skipped.
const REWARD_CHOICES := 3
var rewarded := false
## The card taken from the beaten enemy's deck on the "raid" path (see
## reward_paths), before the card reward; "" until one is.
var stolen := ""
## The Gold Gambler Chip on this reward: 0 not gambled, 1 lost (no reward), 2
## won (both paths: a relic of theirs, then the raid and the card reward).
var gambled := 0
## the relic a won gamble took ("" until then)
var gamble_relic := ""
## What the title screen asked for: "match" (a plain match with the whole
## collection), "run" (a fresh run), or "" (launched straight into the arena:
## the old default, a run unless --match / a dev flag says otherwise).
var menu_choice := ""
## The draft room's option you picked ("" until you do): a tribe, a cost as a
## string, or a card type.
var draft_pick := ""
## Draft rooms whose kind you have seen (Vector2i(x, y) -> true): they stay shown.
var seen: Dictionary = {}


func start(p_seed: int = -1) -> void:
	var rng := RandomNumberGenerator.new()
	if p_seed >= 0:
		rng.seed = p_seed
	else:
		rng.randomize()
	run_seed = rng.randi() if p_seed < 0 else p_seed
	active = true
	# a plain start is a solo run; start_shared() sets the seats after this
	seat = 0
	shared = false
	humans = [0]
	party = []
	waiting = false
	pvp = {}
	deck = STARTER_DECK.duplicate()
	deck_up = []
	deck_up.resize(deck.size())
	deck_up.fill(false)
	commander_hp = COMMANDER_MAX
	side_hp = [-1.0, -1.0]
	puissance = 0.0
	armor = 0.0
	normal_wins = 0
	fueled = false
	# a commander until you pick one (the rng draw is made either way, so seeds
	# stay put); --ability= fixes it and skips that pick
	ability = String(Arena.ABILITIES[rng.randi() % Arena.ABILITIES.size()])
	picked_commander = false
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--ability="):
			var want := String(a.substr(10))
			want = {"goblin": "shiesty", "flammenmeister": "flame", "manmantis": "drone", "mantis": "drone"}.get(want, want)
			if Arena.ABILITIES.has(want):
				ability = want
				picked_commander = true
	relics = []
	_give_starter()
	picking = true
	blessing = ""
	blessing_got = []
	_gen_map()
	pos = Vector2i(-1, -1)
	path = []
	draft_pick = ""
	seen = {}
	_reveal()
	room_done = true
	floor_index = 0
	last = {}
	history = []
	over = false
	won_run = false
	rewarded = true
	print("[run] started: seed %d, %d card deck, ability %s" % [run_seed, deck.size(), ability])


func stop() -> void:
	active = false
	waiting = false
	pvp = {}
	shared = false
	seat = 0
	humans = [0]
	party = []


## Start the run everyone in a lobby plays: the same `p_seed` for all, this
## client's seat `p_seat`, the people at `p_humans` (seat numbers, with `p_names`
## alongside). Single-player never calls this.
func start_shared(p_seed: int, p_seat: int, p_humans: Array, p_names: Array) -> void:
	start(p_seed)
	shared = true
	seat = p_seat
	humans = p_humans.duplicate()
	party = []
	for i in humans.size():
		party.append({"seat": int(humans[i]), "name": String(p_names[i]) if i < p_names.size() else "Player %d" % (i + 1),
			"pos": Vector2i(-1, -1), "floor": 0, "hp": COMMANDER_MAX, "state": "map"})
	# a seat's default commander is its own roll (the picks screen lets them change it)
	if seat > 0 and not picked_commander:
		var rng := RandomNumberGenerator.new()
		rng.seed = hash("ability:%d" % player_seed())
		var old := String(RELIC_DB.starter_for(ability))
		relics.erase(old)
		ability = String(Arena.ABILITIES[rng.randi() % Arena.ABILITIES.size()])
		_give_starter()


## What this player's offers, relic awards and rewards are rolled from. Seat 0 (and a
## solo run) uses the run seed itself; the other seats get seeds of their own, so two
## players in the same room are not offered the same things.
func player_seed() -> int:
	if seat == 0:
		return run_seed
	return absi(hash("seat:%d:%d" % [run_seed, seat])) % 2000000000


## This player's public face, as the others see it on the map.
func public_state(p_state := "") -> Dictionary:
	var st := p_state
	if st == "":
		st = "out" if over and not won_run else ("won" if won_run else ("waiting" if waiting else ("map" if room_done else "fight")))
	return {"seat": seat, "pos": pos, "floor": floor_index, "hp": commander_hp, "state": st}


## Another seat's public state arrived (or yours changed): keep the party current.
func set_party_state(p_seat: int, state: Dictionary) -> void:
	for p in party:
		if int(p["seat"]) == p_seat:
			for k in state:
				if k != "seat":
					p[k] = state[k]
			return


func is_solo() -> bool:
	return not shared or humans.size() <= 1


## What another player fights you with: this run's deck, commander, relics and scaling.
func loadout(p_name: String) -> Dictionary:
	return {"name": p_name, "seat": seat, "deck": deck.duplicate(), "deck_up": deck_up.duplicate(), "ability": ability,
		"relics": relics.duplicate(), "puissance": puissance, "armor": armor}


## The room's fight is against another player's run: this fight's enemy is `opponent`
## (a loadout from `loadout()`), whatever the room would have drawn.
func start_pvp(opponent: Dictionary) -> void:
	pvp = opponent.duplicate(true)
	pvp["name"] = String(pvp.get("name", "Player"))
	waiting = false


## Enemy scaling and upgrades for the arena: a player opponent brings their own.
func enemy_puissance() -> float:
	return float(pvp["puissance"]) if not pvp.is_empty() else elite_scaling()


func enemy_armor() -> float:
	return float(pvp["armor"]) if not pvp.is_empty() else elite_scaling()


func enemy_deck_up() -> Array:
	return (pvp["deck_up"] as Array).duplicate() if not pvp.is_empty() else []


# ----------------------------------------------------------------- the picks

## Your commander for the run, and with it its own relic.
func choose_commander(kind: String) -> void:
	if not Arena.ABILITIES.has(kind):
		return
	var old := String(RELIC_DB.starter_for(ability))
	relics.erase(old)
	ability = kind
	picked_commander = true
	_give_starter()


func _give_starter() -> void:
	var own := String(RELIC_DB.starter_for(ability))
	if own != "" and not relics.has(own):
		relics.insert(0, own)


## The two blessings on offer, the same pair every time for this run.
func blessing_options() -> Array:
	var all: Array = BLESSINGS.duplicate()
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("bless:%d" % player_seed())
	_shuffle(all, rng)
	return all.slice(0, BLESSING_OFFER)


## Take a blessing. The random ones apply at once (see blessing_got); the card
## reward and the single upgrade wait for bless_take / bless_upgrade / bless_skip.
func choose_blessing(id: String) -> bool:
	if not picking or not picked_commander or blessing != "" or not blessing_options().has(id):
		return false
	blessing = id
	blessing_got = []
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("blessgot:%d:%s" % [player_seed(), id])
	match id:
		"relic":
			_award_relic("blessing")
			if last.has("relic"):
				blessing_got = [String(last["relic"])]
			last = {}
		"upgrade2":
			var idx: Array = []
			for i in deck.size():
				if can_upgrade(i):
					idx.append(i)
			_shuffle(idx, rng)
			for i in idx.slice(0, 2):
				deck_up[int(i)] = true
				blessing_got.append(String(deck[int(i)]))
		"cards2":
			var pool: Array = draft_pool()
			_shuffle(pool, rng)
			for k in pool.slice(0, 2):
				deck.append(k)
				deck_up.append(false)
				blessing_got.append(String(k))
	print("[run] blessing %s: %s" % [id, str(blessing_got)])
	return true


## The "card reward" blessing's three cards.
func blessing_cards() -> Array:
	var pool: Array = draft_pool()
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("blesscards:%d" % player_seed())
	_shuffle(pool, rng)
	return pool.slice(0, mini(REWARD_CHOICES, pool.size()))


func bless_take(kind: String) -> bool:
	if blessing != "card_reward" or not picking or not blessing_cards().has(kind):
		return false
	deck.append(kind)
	deck_up.append(false)
	blessing_got = [kind]
	finish_blessing()
	return true


func bless_upgrade(i: int) -> bool:
	if blessing != "upgrade1" or not picking or not can_upgrade(i):
		return false
	deck_up[i] = true
	blessing_got = [String(deck[i])]
	finish_blessing()
	return true


## Leave the card reward or the single upgrade with nothing.
func bless_skip() -> void:
	if blessing == "card_reward" or blessing == "upgrade1":
		finish_blessing()


## The blessing is settled: the run is on the map.
func finish_blessing() -> void:
	if blessing == "":
		return
	picking = false
	print("[run] commander %s, relics %s, deck %d" % [ability, str(relics), deck.size()])


## Straight into the arena with --run (the dev scenarios): no picks, and the
## first floor's leftmost room entered.
func skip_picks() -> void:
	picking = false
	if pos.y < 0:
		var xs: Array = (map[0] as Dictionary).keys()
		xs.sort()
		enter(int(xs[0]))


# ---------------------------------------------------------------- generation

## Slay the Spire's map, on a MAP_W x ROWS grid: PATHS walks from the bottom row
## to the top, each starting in a random column (the first two in different
## ones) and stepping to the same column or a neighbour, never across an edge
## already there. Every room on a walk exists; the rest of the grid stays empty.
## Then the rooms are typed floor by floor (`_type_rooms`).
func _gen_map() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("map:%d" % run_seed)
	map = []
	for y in ROWS:
		map.append({})
	var first := -1
	for p in PATHS:
		var x := rng.randi_range(0, MAP_W - 1)
		if p == 0:
			first = x
		elif p == 1:
			while x == first:
				x = rng.randi_range(0, MAP_W - 1)
		for y in ROWS:
			if not (map[y] as Dictionary).has(x):
				map[y][x] = {"type": "", "next": []}
			if y == ROWS - 1:
				break
			var opts: Array = []
			for nx in [x - 1, x, x + 1]:
				if nx < 0 or nx >= MAP_W:
					continue
				# stepping left from x crosses an edge (x-1 -> x); right, (x+1 -> x)
				if nx != x and _has_edge(y, nx, x):
					continue
				opts.append(nx)
			var nx2: int = int(opts[rng.randi_range(0, opts.size() - 1)])
			var nxt: Array = map[y][x]["next"]
			if not nxt.has(nx2):
				nxt.append(nx2)
				nxt.sort()
			x = nx2
	_type_rooms(rng)
	_assign_drafts()


func _has_edge(y: int, from_x: int, to_x: int) -> bool:
	var row: Dictionary = map[y]
	return row.has(from_x) and (row[from_x]["next"] as Array).has(to_x)


## The rooms that lead into (y, x).
func parents_of(y: int, x: int) -> Array:
	var out: Array = []
	if y <= 0:
		return out
	for px in map[y - 1]:
		if (map[y - 1][px]["next"] as Array).has(x):
			out.append(int(px))
	return out


## Every room gets a type: the fixed floors first (fights, treasure, campfires),
## the rest rolled from ROOM_WEIGHTS and re-rolled until the rules hold — no
## elite or campfire in the first EARLY_ROWS floors, no campfire on the floor
## before the campfires, no elite / campfire / shop straight after the same, and
## two rooms with the same parent of different types where it can be helped.
func _type_rooms(rng: RandomNumberGenerator) -> void:
	for y in ROWS:
		var xs: Array = (map[y] as Dictionary).keys()
		xs.sort()
		for x in xs:
			var room: Dictionary = map[y][x]
			if y == 0:
				room["type"] = "monster"
			elif y == TREASURE_ROW:
				room["type"] = "treasure"
			elif y == REST_ROW:
				room["type"] = "rest"
			else:
				room["type"] = _roll_room(rng, y, int(x))


func _roll_room(rng: RandomNumberGenerator, y: int, x: int) -> String:
	var parents := parents_of(y, x)
	for strict in [true, false]:
		for _try in 30:
			var t := _weighted(rng)
			if y < EARLY_ROWS and (t == "elite" or t == "rest"):
				continue
			if y == REST_ROW - 1 and t == "rest":
				continue
			var bad := false
			for px in parents:
				var pt := String(map[y - 1][px]["type"])
				if NO_REPEAT.has(t) and pt == t:
					bad = true
				if strict:
					# a sibling already typed (another child of the same parent)
					for sx in map[y - 1][px]["next"]:
						if int(sx) < x and String(map[y][sx]["type"]) == t:
							bad = true
			if not bad:
				return t
	return "monster"


func _weighted(rng: RandomNumberGenerator) -> String:
	var total := 0
	for k in ROOM_WEIGHTS:
		total += int(ROOM_WEIGHTS[k])
	var roll := rng.randi_range(1, total)
	for k in ROOM_WEIGHTS:
		roll -= int(ROOM_WEIGHTS[k])
		if roll <= 0:
			return String(k)
	return "monster"


# ------------------------------------------------------------------ the climb

## The columns you can step to next: any first-floor room to begin, then the
## rooms your room leads to; from the top floor, the boss (column -1).
func next_rooms() -> Array:
	if not room_done or over or picking:
		return []
	if pos.y < 0:
		var xs: Array = (map[0] as Dictionary).keys()
		xs.sort()
		return xs
	if pos.y >= ROWS - 1:
		return [-1]
	return (map[pos.y][pos.x]["next"] as Array).duplicate()


func room_type_at(y: int, x: int) -> String:
	if y >= ROWS:
		return "boss"
	if y < 0 or not (map[y] as Dictionary).has(x):
		return ""
	return String(map[y][x]["type"])


func room_type() -> String:
	return room_type_at(pos.y, pos.x)


func is_fight(t: String) -> bool:
	return t == "monster" or t == "elite"


## Step into a room on the next floor. Returns its type. A fight waits for the
## arena; the boss ends the run (there is no boss yet: you did it).
func enter(x: int) -> String:
	if not next_rooms().has(x):
		return ""
	pos = Vector2i(x, pos.y + 1)
	pvp = {}
	waiting = false
	floor_index = pos.y
	path.append(pos)
	room_done = false
	last = {}
	rewarded = true
	var t := room_type()
	if t == "boss":
		won_run = true
		over = true
		room_done = true
	elif t == "treasure":
		_award_relic("treasure")
	draft_pick = ""
	_reveal()
	print("[run] floor %d: %s" % [pos.y + 1, t])
	return t


## A room that is not a fight is finished (its text read, its campfire used).
func finish_room() -> void:
	if not is_fight(room_type()):
		room_done = true


## The campfire's two choices.
func rest_heal() -> void:
	if room_type() != "rest" or room_done:
		return
	commander_hp = minf(COMMANDER_MAX, commander_hp + COMMANDER_MAX * REST_HEAL)
	room_done = true


func can_upgrade(i: int) -> bool:
	return i >= 0 and i < deck.size() and not bool(deck_up[i])


func rest_upgrade(i: int) -> void:
	if room_type() != "rest" or room_done or not can_upgrade(i):
		return
	deck_up[i] = true
	room_done = true
	print("[run] upgraded %s+" % String(deck[i]))


# ------------------------------------------------------------ card rewards

## Every draft room gets its kind from its own hashed seed, so the map's
## layout and room types (the map rng) are the same as before draft rooms.
func _assign_drafts() -> void:
	for y in ROWS:
		for x in map[y]:
			var room: Dictionary = map[y][x]
			if String(room["type"]) != "draft":
				continue
			var rng := RandomNumberGenerator.new()
			rng.seed = hash("draft:%d:%d:%d" % [run_seed, y, int(x)])
			room["draft"] = String(DRAFT_KINDS[rng.randi_range(0, DRAFT_KINDS.size() - 1)])


## The kind of the draft room at (y, x), or "" if it is not one.
func draft_kind_at(y: int, x: int) -> String:
	if y < 0 or y >= ROWS or not (map[y] as Dictionary).has(x):
		return ""
	return String(map[y][x].get("draft", ""))


func draft_kind() -> String:
	return draft_kind_at(pos.y, pos.x)


## Is the kind of the draft room at (y, x) shown on the map? Within
## DRAFT_SIGHT steps, once seen, on your floor or behind you, or anywhere with
## a `reveal_drafts` relic (the Cartographer's Spyglass).
func draft_known(y: int, x: int) -> bool:
	if y <= pos.y or seen.has(Vector2i(x, y)) or steps_to(y, x) <= DRAFT_SIGHT:
		return true
	for id in relics:
		if RELIC_DB.get_relic(String(id)).get("reveal_drafts", false):
			return true
	return false


## How many rooms you would walk to reach (y, x) from where you stand (1 for a
## room you can step into next), or 999 if no path leads there.
func steps_to(y: int, x: int) -> int:
	if y <= pos.y:
		return 0 if Vector2i(x, y) == pos else 999
	var front: Array = []
	if pos.y < 0:
		front = (map[0] as Dictionary).keys()
	else:
		front = (map[pos.y][pos.x]["next"] as Array).duplicate()
	var row := pos.y + 1
	while row < y:
		var nxt: Array = []
		for fx in front:
			for nx in map[row][fx]["next"]:
				if not nxt.has(nx):
					nxt.append(nx)
		front = nxt
		row += 1
	return y - pos.y if front.has(x) else 999


## Note every draft room now in sight, so it stays shown once you walk past.
func _reveal() -> void:
	for y in range(maxi(0, pos.y), mini(ROWS, pos.y + 1 + DRAFT_SIGHT)):
		for x in map[y]:
			if String(map[y][x]["type"]) == "draft" and steps_to(y, int(x)) <= DRAFT_SIGHT:
				seen[Vector2i(int(x), y)] = true


## The cards of the draft pool that fit option `opt` of draft kind `kind`.
func draft_cards_for(kind: String, opt: String) -> Array:
	var out: Array = []
	for k in draft_pool():
		var c := DDCard.get_card(String(k))
		match kind:
			"species":
				if String(c.get("tribe", "")) == opt:
					out.append(k)
			"cost":
				if str(DDCard.cost(String(k))) == opt:
					out.append(k)
			"type":
				if String(c.get("type", "")) == opt:
					out.append(k)
	return out


## The options of the draft room you are in: DRAFT_OPTIONS tribes, costs (as
## strings, low to high) or the card types, the same ones every time asked.
func draft_options() -> Array:
	var kind := draft_kind()
	if kind == "" or room_done:
		return []
	var all: Array = []
	match kind:
		"species":
			all = DDCard.TRIBES.duplicate()
		"cost":
			for k in draft_pool():
				var cs := str(DDCard.cost(String(k)))
				if not all.has(cs):
					all.append(cs)
		"type":
			all = DRAFT_TYPES.duplicate()
	var good: Array = all.filter(func(o): return draft_cards_for(kind, String(o)).size() >= DRAFT_MIN)
	if good.size() < DRAFT_OPTIONS:
		good = all.filter(func(o): return not draft_cards_for(kind, String(o)).is_empty())
	if kind == "type":
		return good
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("draftopt:%d:%d:%d" % [player_seed(), pos.y, pos.x])
	_shuffle(good, rng)
	var out := good.slice(0, mini(DRAFT_OPTIONS, good.size()))
	if kind == "cost":
		out.sort_custom(func(a, b): return int(a) < int(b))
	return out


## Pick one of the draft room's options; its cards come next.
func draft_choose(opt: String) -> bool:
	if draft_pick != "" or not draft_options().has(opt):
		return false
	draft_pick = opt
	return true


## The cards offered for the option picked: DRAFT_CARDS different ones.
func draft_cards() -> Array:
	if draft_pick == "":
		return []
	var pool := draft_cards_for(draft_kind(), draft_pick)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("draftcards:%d:%d:%d:%s" % [player_seed(), pos.y, pos.x, draft_pick])
	_shuffle(pool, rng)
	return pool.slice(0, mini(DRAFT_CARDS, pool.size()))


func draft_take(kind: String) -> bool:
	if room_type() != "draft" or room_done or not draft_cards().has(kind):
		return false
	deck.append(kind)
	deck_up.append(false)
	room_done = true
	print("[run] drafted %s (%s %s)" % [kind, draft_kind(), draft_pick])
	return true


## Skip the draft room, before or after picking an option.
func draft_skip() -> void:
	if room_type() != "draft" or room_done:
		return
	room_done = true


func _shuffle(a: Array, rng: RandomNumberGenerator) -> void:
	for i in range(a.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp = a[i]
		a[i] = a[j]
		a[j] = tmp


# ---------------------------------------------------------------- encounters

func encounter() -> Dictionary:
	return encounter_at(pos.y, pos.x)


## How many regular (non-elite) fights came before the current one: each adds
## arena.SINGLE_STEP seconds to the next regular fight's single-gold period.
func battles_before(_i: int = 0) -> int:
	var n := 0
	for h in history:
		if String((h as Dictionary).get("type", "monster")) == "monster":
			n += 1
	return n


## The fight in room (y, x), or {} for a room that is not one. A monster room
## draws a deck from its floor's tier, an elite one its boss; both seeded by the
## run and the room, so they are the same every time they are asked for.
func encounter_at(y: int, x: int) -> Dictionary:
	var t := room_type_at(y, x)
	if not is_fight(t):
		return {}
	if not pvp.is_empty() and y == pos.y and x == pos.x:
		return {"type": "battle", "name": "%s's run" % String(pvp["name"]), "deck": (pvp["deck"] as Array).duplicate(), "pvp": true}
	var rng := RandomNumberGenerator.new()
	# hashed, so neighbouring run seeds do not draw in lockstep
	rng.seed = hash("room:%d:%d:%d" % [run_seed, y, x])
	if t == "elite":
		var pool: Array = ELITES.keys()
		var pick := String(pool[rng.randi_range(0, pool.size() - 1)])
		return {"type": "elite", "elite": pick, "name": String(ELITES[pick]), "deck": []}
	var tier := 0
	while tier < TIER_TOP.size() - 1 and y + 1 > int(TIER_TOP[tier]):
		tier += 1
	var options: Array = TIERS[tier]
	var e: Dictionary = (options[rng.randi_range(0, options.size() - 1)] as Dictionary).duplicate()
	e["type"] = "battle"
	return e


## The enemy's commander for this fight: one of the others in the pool, seeded
## by the run and the room (the same one every time it is asked for).
func enemy_ability() -> String:
	if not pvp.is_empty():
		return String(pvp["ability"])
	var rest: Array = Arena.ABILITIES.duplicate()
	rest.erase(ability)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("enemy:%d:%d:%d" % [run_seed, pos.y, pos.x])
	return String(rest[rng.randi_range(0, rest.size() - 1)])


## The seed this fight's decks are shuffled from (same run seed, same room,
## same opening hands).
func deck_seed() -> int:
	return int(run_seed % 1000000) * 16 + floor_index + seat * 7919


## Called by the arena exactly once, when the match ends. `sides` is your two
## side towers as [hp, max_hp, fell] each; they heal here for the next fight.
func report(winner: int, commander_left: float, sides: Array = []) -> void:
	if not active or not last.is_empty():
		return
	commander_hp = clampf(commander_left, 0.0, COMMANDER_MAX)
	for i in mini(2, sides.size()):
		var s: Array = sides[i]
		var mx := float(s[1])
		if bool(s[2]):
			side_hp[i] = mx * SIDE_REBUILT
		else:
			var hp := float(s[0])
			side_hp[i] = minf(mx, hp + (mx - hp) * SIDE_REGEN)
	var won := winner == 0 and commander_hp > 0.0
	var e := encounter()
	last = {"won": won, "winner": winner, "commander_hp": commander_hp, "name": String(e.get("name", ""))}
	history.append({"floor": floor_index, "name": last["name"], "won": won, "commander_hp": commander_hp,
		"type": "elite" if String(e.get("type", "")) == "elite" else "monster"})
	if not won:
		over = true
		return
	room_done = true
	rewarded = false
	stolen = ""
	gambled = 0
	gamble_relic = ""
	# a relic after every elite, and after every 2nd regular fight won
	var due := false
	if String(e.get("type", "battle")) == "elite":
		due = true
	else:
		normal_wins += 1
		due = normal_wins % 2 == 0
	if due:
		_award_relic("fight")


## One relic you do not have yet, out of the award pool, the same one every
## time for this run and room. Noted in `last` for the reward screen.
func _award_relic(why: String) -> void:
	var pool: Array = RELIC_DB.award_pool()
	for id in relics:
		pool.erase(id)
	if pool.is_empty():
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("relic:%d:%d:%d:%s" % [player_seed(), pos.y, pos.x, why])
	var id := String(pool[rng.randi_range(0, pool.size() - 1)])
	relics.append(id)
	last["relic"] = id
	if why == "fight" and not history.is_empty():
		history[-1]["relic"] = id


## A won fight is behind us and the run goes on.
func can_continue() -> bool:
	return active and not over and bool(last.get("won", false))


## Back to the map after a won fight (the reward taken or skipped).
func advance() -> void:
	if not can_continue():
		return
	last = {}
	rewarded = true


## A won fight with the run still going, and the card not yet taken or skipped.
func reward_pending() -> bool:
	return can_continue() and not rewarded


## Every card a reward can offer: the whole deck order less the starter deck.
func draft_pool() -> Array:
	return DDCard.draft_pool(STARTER_DECK)


## The cards offered for the fight just won: REWARD_CHOICES different cards from
## the draft pool (draft_pool(): every card not in the starter deck), the same
## ones every time for this run and room. A card already in the deck can be
## offered again (duplicates are allowed).
func reward_choices() -> Array:
	var n := REWARD_CHOICES + (1 if fueled_now() else 0)
	var pool: Array = draft_pool()
	var rng := RandomNumberGenerator.new()
	rng.seed = int(player_seed() % 1000000) * 31 + floor_index * 7 + 3 + pos.x * 1009
	for i in range(pool.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp = pool[i]
		pool[i] = pool[j]
		pool[j] = tmp
	return pool.slice(0, mini(n, pool.size()))


## Fuel for the Fire is lit: this reward is the 4-card kind.
func fueled_now() -> bool:
	return fueled and relics.has("fuel")


func take_reward(kind: String) -> void:
	# a fueled reward cannot be taken one card at a time (take_two)
	if not reward_pending() or fueled_now() or not reward_choices().has(kind):
		return
	deck.append(kind)
	deck_up.append(false)
	rewarded = true
	if not history.is_empty():
		history[-1]["reward"] = kind


## The fueled reward: two different cards offered go in, `removed` (a card in
## the deck as it was) comes out, and the next reward is a normal one again.
func take_two(a: String, b: String, removed: String) -> bool:
	var offered := reward_choices()
	if not reward_pending() or not fueled_now() or a == b or not offered.has(a) or not offered.has(b):
		return false
	var at := deck.find(removed)
	if at < 0:
		return false
	deck.remove_at(at)
	deck_up.remove_at(at)
	deck.append(a)
	deck_up.append(false)
	deck.append(b)
	deck_up.append(false)
	rewarded = true
	fueled = false
	if not history.is_empty():
		history[-1]["reward"] = "%s+%s -%s" % [a, b, removed]
	return true


func skip_reward() -> void:
	if not reward_pending():
		return
	rewarded = true
	# with Fuel for the Fire, skipping lights it: the next reward is the 4-card
	# kind (and skipping that keeps it lit)
	if relics.has("fuel"):
		fueled = true
	if not history.is_empty():
		history[-1]["reward"] = ""


# ------------------------------------------------- the enemy, and its spoils

## The floor you are on, counting from 1.
func floor_number() -> int:
	return floor_index + 1


## The enemy's relics this fight: its commander's own, then one more per floor
## from the award pool (seeded by the run and the room, so the same every time
## it is asked). Elites bring none: they scale instead (elite_scaling).
func enemy_relics() -> Array:
	if not pvp.is_empty():
		return (pvp["relics"] as Array).duplicate()
	var e := encounter()
	if e.is_empty() or String(e.get("type", "")) == "elite":
		return []
	var out: Array = []
	var own := String(RELIC_DB.starter_for(enemy_ability()))
	if own != "":
		out.append(own)
	var pool: Array = RELIC_DB.award_pool()
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("erelic:%d:%d:%d" % [player_seed(), pos.y, pos.x])
	for i in range(pool.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp = pool[i]
		pool[i] = pool[j]
		pool[j] = tmp
	out.append_array(pool.slice(0, mini(floor_number(), pool.size())))
	return out


## An elite's Puissance and Armor: +1 each per floor.
func elite_scaling() -> float:
	if String(encounter().get("type", "")) != "elite":
		return 0.0
	return float(floor_number())


## After a regular fight, the reward is one of two paths: take one of the
## enemy's relics (enemy_relic_choices), or take a card from their deck
## (enemy_deck_choices) and then the card reward as usual. Elites keep the
## plain card reward (they have no deck and no relics; they pay a relic anyway).
func reward_paths() -> bool:
	return reward_pending() and String(encounter().get("type", "")) == "battle" 		and (not enemy_relic_choices().is_empty() or not enemy_deck_choices().is_empty())


## The enemy's relics you could take: not a commander's own, not one you hold.
func enemy_relic_choices() -> Array:
	var out: Array = []
	for id in enemy_relics():
		if RELIC_DB.get_relic(String(id)).has("starter") or relics.has(id):
			continue
		out.append(String(id))
	return out


## The cards in the enemy's deck, each kind once, in deck order.
func enemy_deck_choices() -> Array:
	var out: Array = []
	for k in (encounter().get("deck", []) as Array):
		if not out.has(String(k)):
			out.append(String(k))
	return out


## The relic path: one of the enemy's relics is yours, and that is the reward
## (a won gamble goes on to the raid instead).
func take_enemy_relic(id: String) -> bool:
	if not reward_paths() or stolen != "" or not enemy_relic_choices().has(id):
		return false
	if gambled == 2 and gamble_relic != "":
		# a won gamble gives one relic, not every one of theirs
		return false
	relics.append(id)
	if gambled == 2:
		gamble_relic = id
		if not history.is_empty():
			history[-1]["gamble_relic"] = id
		return true
	rewarded = true
	if not history.is_empty():
		history[-1]["reward"] = "relic:%s" % id
	return true


## The Gold Gambler Chip may be flipped: held, a Spoils of War choice with both
## paths open, nothing taken yet.
func can_gamble() -> bool:
	return reward_paths() and relics.has("gambler_chip") and gambled == 0 and stolen == "" 		and not enemy_relic_choices().is_empty() and not enemy_deck_choices().is_empty()


## Flip it: the same result every time for this run and room (no rerolls). Won
## (true): both paths, a relic first. Lost: no reward at all.
func gamble_reward() -> bool:
	if not can_gamble():
		return false
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("gamble:%d:%d:%d" % [player_seed(), pos.y, pos.x])
	var won := rng.randf() < 0.5
	gambled = 2 if won else 1
	if not won:
		rewarded = true
	if not history.is_empty():
		history[-1]["reward"] = "gamble:%s" % ("won" if won else "lost")
	return won


## The raid path, first half: a card from the enemy's deck goes into yours. The
## card reward (take, take two, or skip) still follows.
func steal_card(kind: String) -> bool:
	if not reward_paths() or stolen != "" or not enemy_deck_choices().has(kind):
		return false
	stolen = kind
	deck.append(kind)
	deck_up.append(false)
	if not history.is_empty():
		history[-1]["stolen"] = kind
	return true


## A few short lines for the HUD: where you are and what your commander has left.
func status_lines() -> Array:
	return [
		"RUN  floor %d / %d" % [floor_index + 1, FLOORS],
		String(encounter().get("name", "")),
		"commander %d / %d" % [int(ceilf(commander_hp)), int(COMMANDER_MAX)],
		"deck %d cards" % deck.size(),
	]
