extends RefCounted

## Every relic: what it is called, what it says, and the data its effect reads.
## No class_name (a new one needs an editor rescan before a headless run sees
## it): arena.gd, run_state.gd and the reward screen preload this file.
##
## Effects live where they happen and read these fields:
##   start_puissance / start_armor  arena._apply_relics_start(): +N at the fight's start
##   start_heal                     the commander heals N at the fight's start
##   window {need, secs, gives}     arena: play `need` cards within `secs` s of each
##                                  other -> `gives` ("gold" 1, or "draw" a card); the
##                                  window then empties and starts over
##   idle {secs}                    arena: `secs` s without playing a card -> draw a
##                                  card, and the wait starts over
##   ledger {every}                 arena: every `every`-th whole gold of natural
##                                  income comes as 2
##   lucky {at}                     arena: natural income carrying gold up past `at`
##                                  (from below it) gives 1 more
##   pearl                          arena._tick_pearl(): the Abyssal Pearl's cycle (bar ->
##                                  purse at 0 gold -> bar once spent -> armed again
##                                  when a first gold of your own comes in)
##   hand_bonus                     arena.hand_cap(): the hand holds N more cards
##   king_mult                      tower.gd: the king tower's shots hit this much harder
##   fuel                           run_state.gd / reward_screen.gd: Fuel for the Fire
##   reveal_drafts                  run_state.draft_known(): every Card Reward room on
##                                  the map shows its kind
##   tribe_bonus [{from, to, mult}] arena.tribe_mult() (from unit.take_damage): a unit
##                                  of a `from` tribe hits a unit of a `to` tribe
##                                  `mult` times as hard
##   gamble                         run_state.gamble_reward() / reward_screen.gd: a third
##                                  Spoils of War choice, nothing or both paths
##   charge {every, gives, ...}     arena: fills over `every` s, then waits full until
##                                  used: "haste" (the next troop played: `mult` faster
##                                  for `secs` s, a status), "grenade" (the next troop
##                                  played carries one: at its death every enemy troop
##                                  within `radius` tiles is stunned `stun` s),
##                                  "recycle" (the next card a full hand throws away
##                                  pays 1 gold)
##   altar {reach, heal}            arena.unit_died(): a unit dying within `reach` tiles
##                                  (edge to edge) of one of your towers heals that
##                                  tower `heal` of the unit's max HP
##   insults                        arena.insult_target() (from unit._acquire): the
##                                  enemy's troops go for your costliest unit, unless
##                                  one of your towers is in their reach
## `starter` relics belong to a commander and are never awarded; `placeholder`
## ones do nothing yet.

const RELICS := {
	"whetstone": {
		"name": "Whetstone",
		"text": "Start each fight with 1 Puissance.",
		"start_puissance": 1.0,
	},
	"tortoise_shell": {
		"name": "Tortoise Shell",
		"text": "Start each fight with 1 Armor.",
		"start_armor": 1.0,
	},
	"metronome": {
		"name": "Metronome",
		"text": "Play 3 cards within 9 seconds: gain 1 gold.",
		"window": {"need": 3, "secs": 9.0, "gives": "gold"},
	},
	"sleight": {
		"name": "Sleight of Hand",
		"text": "Play 4 cards within 12 seconds: draw a card.",
		"window": {"need": 4, "secs": 12.0, "gives": "draw"},
	},
	"hourglass": {
		"name": "Hourglass",
		"text": "Go 9 seconds without playing a card: draw a card.",
		"idle": {"secs": 9.0},
	},
	"ledger": {
		"name": "Miser's Ledger",
		"text": "Every 4th gold you earn over time comes as 2.",
		"ledger": {"every": 4},
	},
	"lucky7": {
		"name": "Lucky 7",
		"text": "Whenever your gold climbs from 7 to 8 over time, you get 2 gold instead of 1.",
		"lucky": {"at": 8.0},
	},
	"field_dressing": {
		"name": "Field Dressing",
		"text": "Your commander heals 10 at the start of each fight.",
		"start_heal": 10.0,
	},
	"satchel": {
		"name": "Bottomless Satchel",
		"text": "Your hand holds 1 more card.",
		"hand_bonus": 1,
	},
	"spyglass": {
		"name": "Cartographer's Spyglass",
		"text": "Every Card Reward room on the map shows its kind, however far away.",
		"reveal_drafts": true,
	},
	"food_chain": {
		"name": "Food Chain",
		"text": "Your Human units deal 25% more damage to animals (Beast, Reptile, Bug, Aquatic). Your Undead units deal 25% more damage to Humans.",
		"tribe_bonus": [
			{"from": ["Human"], "to": ["Beast", "Reptile", "Bug", "Aquatic"], "mult": 1.25},
			{"from": ["Undead"], "to": ["Human"], "mult": 1.25},
		],
	},
	"gambler_chip": {
		"name": "Gold Gambler Chip",
		"text": "After a fight, instead of taking one of the two Spoils of War you may gamble: a 50% chance of nothing, a 50% chance of both.",
		"gamble": true,
	},
	"new_shoes": {
		"name": "New Shoes",
		"text": "Charges every 10 seconds. When charged, the next troop you play is Hasted (30% faster) for 4 seconds.",
		"charge": {"every": 10.0, "gives": "haste", "mult": 0.3, "secs": 4.0},
	},
	"altar": {
		"name": "Sacrificial Altar",
		"text": "When any unit dies within 1 tile of one of your towers, that tower restores 10% of the unit's max HP.",
		"altar": {"reach": 1.0, "heal": 0.1},
	},
	"stun_grenade": {
		"name": "Stun Grenade",
		"text": "Charges every 10 seconds. When charged, the next troop you play carries a stun grenade. When it dies, the grenade goes off: every enemy troop within 1.5 tiles is stunned for 3 seconds.",
		"charge": {"every": 10.0, "gives": "grenade", "stun": 3.0, "radius": 1.5},
	},
	"insults": {
		"name": "Book of Insults",
		"text": "Enemy troops always go for your most expensive unit, unless one of your towers is in their reach.",
		"insults": true,
	},
	"recycle_bin": {
		"name": "Recycle Bin",
		"text": "Charges every 6 seconds. When charged, the next card your full hand throws away gives you 1 gold.",
		"charge": {"every": 6.0, "gives": "recycle"},
	},
	# the commanders' own, one each, from the start of a run
	"fuel": {
		"name": "Fuel for the Fire",
		"text": "Skip a card reward and the next one shows 4 cards, but you cannot take just 1: skip again (and the next stays this way), or take 2 and remove a card from your deck.",
		"fuel": true,
		"starter": "flame",
	},
	"warhorn": {
		"name": "Warlord's Horn",
		"text": "Your king tower deals 1.5x damage.",
		"king_mult": 1.5,
		"starter": "shiesty",
	},
	"abyssal_pearl": {
		"name": "Abyssal Pearl",
		"text": "When your gold drops to 0, the pearl comes down as your first gold. Once you spend it, it goes back up and drops again after a first gold of your own has come in and gone.",
		"pearl": true,
		"starter": "tentacle",
	},
	"hive_shard": {
		"name": "Hive Shard",
		"text": "Man-Mantis's relic. (Placeholder: does nothing yet.)",
		"placeholder": true,
		"starter": "drone",
	},
}


static func get_relic(id: String) -> Dictionary:
	return RELICS.get(id, {})


static func relic_name(id: String) -> String:
	return String(get_relic(id).get("name", id))


## The relic a commander starts a run with.
static func starter_for(ability: String) -> String:
	for id in RELICS:
		if String(RELICS[id].get("starter", "")) == ability:
			return String(id)
	return ""


## Every relic a reward can give, in a fixed order (commanders' own excluded).
static func award_pool() -> Array:
	var out: Array = []
	for id in RELICS:
		if not RELICS[id].has("starter"):
			out.append(String(id))
	return out
