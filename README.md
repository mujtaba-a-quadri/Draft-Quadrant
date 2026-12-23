# Draft Quadrint — arena slice

(Formerly Deep Draft; the folder and the code prefixes keep the old name.)

**0.4.2** · Godot 4.7.2

Clash-Royale-shaped arena, RTS troop play, two local hands driven by one mouse.
This slice is the **arena foundation** for the roguelike layer (deck building,
relics, heroes and match types come later).

> Working notes — where each system lives, how to add a card, how to measure the
> bot, and the traps that cost time — are in [`NOTES.md`](NOTES.md). Read that
> first if you are picking this up cold.

## Run

```
godot --path . --editor        # open in the editor
godot --path .                 # play: the title screen
godot --path . -- --run=<seed> # a run with a fixed seed
godot --path . -- --match      # one plain match, skipping the title
```

### Title screen

The game opens on a **coordinate plane drawn on graph paper** (`scenes/title.tscn`,
`title_screen.gd`): two axes running off every edge of the screen with a tick across them every square (a
longer one every five), and quadrants big enough that their outer edges run off screen too, so the
plane trails off in every direction (`MARGIN` / `ARROWS` in `title_screen.gd` bring back the bounded version), and the name, **Draft Quadrint**, in a circle on the origin. Each quadrant, in its colour from a
maths-textbook plane, is an option; hovering one (or picking it with the arrow keys) **lifts it away from
the axes and grows it**, and a click or Enter takes it:

| Quadrant | Option |
| --- | --- |
| 2nd, top left (peach) | **Play a match**: one plain match, both decks the whole collection |
| 1st, top right (lavender) | **Start a run** |
| 3rd, bottom left (mint) | **Collection**: every card's full face with its description, as many to a row as fit at full size (5 at 1600 px), straight on the graph paper; the wheel scrolls smoothly (click one to see it larger; Esc or Back returns) |
| 4th, bottom right (blue) | **Exit** to the desktop |

The pause menu (Esc) has a **Title screen** button, which abandons the match or run. Launching with
`--match`, `--run`, `--botsim=`, `--scenario=`, `--shots=` or `--demo` skips the title.

### A run (first slice)

A run is one act with **one deck**. It starts with two picks: your **commander**
(each brings its own relic) and **one more relic** from every relic but the
commanders' own. Then comes the **map**: Slay the Spire's generation on a 7-wide
grid, **10 floors**, floor 1 at the bottom and the boss on floor 10. Pick a room
on floor 1, then one room per floor along the paths.

| Room | What it does |
| --- | --- |
| Monster | a fight against a bot; the decks get harder every three floors |
| Elite | the **Ballista Matriarch** or the **South Sea Kraken**; a relic when won |
| Campfire | **Rest** (heal your commander 60 % of its max HP) or **Smith** (upgrade a card) |
| Merchant | placeholder: a text box, then on to the next floor |
| ? | placeholder: a text box, then on to the next floor |
| Treasure | a relic (all of floor 5) |
| Boss | none yet: **You did it!!** |

Floor 1 is all fights, floor 5 all treasure and floor 9 all campfires. No elites
or campfires before floor 4, no campfire on floor 8, and no elite, campfire or
shop straight after the same.

You start with a deliberately plain **10 card deck**: three Militia, **Archibald** (a weaker archer), a Honeycreeper Flock, a
Firebolt, the Alchemist, two cards that draw (Hot Chicken, Snowman) and **Humbaba** as the one win
condition, so every card you draft is a visible step up. The first floors' bots play the same kind of
basics.

* **Your commander tower's HP carries over** from fight to fight, and only a
  campfire heals it.
* **Your side towers carry over too**: after each fight one still standing gets
  back 70 % of the HP it is missing, and one that fell is rebuilt at 45 % of its
  max. The enemy side is fresh every fight.
* **The enemy brings relics: its commander's own, plus one per floor** (floor 1:
  one more, floor 5: five more), drawn from the award pool by the run seed.
  **Elites bring none**, but start with **+1 Puissance and +1 Armor per floor**.
* **Spoils of War.** After a regular fight you pick one of two paths: **claim one
  of the enemy's relics** (any you do not hold, not a commander's own), which is
  the whole reward; or **raid their deck**: take one of their cards, then choose
  a card reward as usual (take, take two with Fuel for the Fire, or skip). Elites
  keep the plain card reward (they have no deck and already pay a relic).
* **Upgraded cards** (`<name>+`, the name in your colour) land with +25 % HP and
  damage (every damage figure in the attack rows of the card, second attacks
  like a ram, a kick or a dagger included, and the burns, Fu's kick, Enkidu's
  short sword, the Golden Idol's boulder and the Dragon's fire; not the
  Hedgehog's thorns, the Alchemist's last blast or the Fireball's burning
  ground), unless the card has its own upgrade: **Elf Archer+** keeps her stats
  and gets **6.5 tiles of reach** (sight 7.5), enough to shoot a side tower from
  outside its 7. A stand-in until every card has its own upgrade.
* **Rounding**: damage and HP keep their decimals (an upgraded 10 is 12.5, and
  12.5 comes off). Only the numbers shown are rounded: cards, damage numbers
  and the poison badge to the nearest (halves up), HP up (0.2 HP left shows 1).
  The exception is **burn, which rounds each tick down**: 40 % of the stack a
  second on troops (20 % on towers), and the fire is out when that comes to
  less than 1. So 25 % more burn is not always 25 % more damage.
* **A commander under half HP shuts its eyes and stops shooting** (three z's
  drift off it). Its ability still works. A run's commander can start a fight
  that way, since its HP carries over.
* **Win** and, after a moment, **Choose a Card** comes up: three different full
  cards (face and description) and **Skip**. Hovering a card grows it a little;
  hovering an icon on it shows what the icon means; hovering Skip grows and lights
  it. Click a card or press **1 – 3** to add it to your deck, or Skip (**S**);
  then Enter goes back to the map. Enter does not skip the reward. The three
  offered are fixed for that run and room, and can be cards you already have.
  A relic comes with every elite won and every second regular fight won.
* **Lose** (your commander falls, or the clock runs out without you having taken more towers than
  you lost: in a run, level towers is a loss and tower HP never decides it) and
  the run is over; **Enter** (or R) starts a new one.
* Your commander is fixed for the whole run; the enemy gets one of the others.
* **A blessing** opens every run, after you pick your commander: two of five gifts
  (a card reward, a random relic, 2 random cards upgraded, 1 card of your choice
  upgraded, 2 random cards added). It sits on the map as floor 0, under floor 1.
* **Card Reward** rooms (a card on the map) offer three tall panels of one kind:
  three species, three costs, or troop / building / spell. Pick one and three
  cards of it are dealt: take one or skip (skipping works on the panels too).
  A room's kind shows on the map only when it is 3 steps or fewer ahead of
  you, or once it is on your floor or behind you; farther ones show a "?". The
  Cartographer's Spyglass relic shows them all.
* The map shows your commander, its HP, your side towers' HP, your relics and
  your deck; a fight shows the floor and your relics left of the board.

One act for now; the boss and the shop are placeholders.

## Controls

| Input | Action |
| --- | --- |
| Left click a card in either side panel | Select that card for that player |
| **1 – 8** (solo view only) | Pull that card out of your hand — press it again to put it back |
| **9** (solo view only) | Fire your hero ability |
| Left click the board | Deploy it (troops: your half only, spells: anywhere) |
| Right click (anywhere) or Esc | Clear the armed card |
| Esc (nothing armed) | Pause: the match stops under a Resume / volume screen; Esc again resumes |
| Hover a troop or tower (no card armed) | Name + HP, **pale yellow aggro ring**, **pale red attack-range ring**, and for a summoner (Lizard Warren) a **pale green summoning radius** |
| B | Toggle the bot for player 2 |
| 1 / 2 / 3 (**Tab / debug view only**) | Debug gold: +1 to player 1 / both players / player 2 |
| Tab (dual view) | Shows floating **damage numbers** on troops: white under 20, amber 20+, red on a killing hit |
| A (**Tab / debug view only**) | Toggle the **all-cards overlay**: a scrolling grid of every card, 8 per row, with **BUILDINGS / TROOPS / SPELLS** filter buttons above it (click to filter, click again to clear, several at once allowed — the header says what is showing). Click a card to arm and place it for free. Placing on the **top half** deploys it for the opponent; on **purple (both-controlled)** tiles the side is random |
| R (**Tab / debug view only**, not after the match ends) | Toggle the **all-relics overlay** in the same spot (it closes the card one and the other way round): every relic, 8 per row, hover one for what it does. **Click a relic to take it**: it works in this fight at once (a start-of-fight bonus like the Whetstone's lands immediately) and, in a run, stays yours for the rest of the run. Relics you hold are outlined in gold; **click one again to give it back** (a start bonus it already gave stays for this fight) |
| S (**Tab / debug view only**) | Start the **elite encounter**: the opponent and all three of their towers are replaced by the **Ballista Matriarch** (see below). In a run, the elite fight draws her or the Kraken |
| R | Restart after a match ends |

Both hands are live at once: the left panel is Player 1 (blue, bottom half),
the right panel is Player 2 (red, top half). Only one card can be armed at a
time so a single mouse is never ambiguous — and the bot playing its own card
never disarms yours.

The opponent's hand runs down the right edge as **one column of up to four
cards**. The fifth makes that column shrink to half width and starts a second
column beside it, so a full hand reads as four plus one. Everything in a column
is the same size, shrunk so the whole column fits the panel.

## Board

* **30 rows tall.** Rows 1-10 (top) and 19-28 (bottom) are 16 tiles wide; the
  middle band of 8 rows (11-18) bulges out to 18 tiles, so the board reads as a
  plus. River at rows 14-15, bridges at columns 4-5 and 12-13, each deck **3 tiles wide**: those two columns plus half a tile of the water on either side. The half tiles can be walked on but **nothing can be played there**, and a troop shoved sideways on the bridge stays on it and keeps crossing instead of turning back to its bank.
  A **plain match** (Play a match, `--match`) has **three bridges** instead: a **4-tile** one in the middle (columns 7-10) and a **2.5-tile** one a tile in from each edge (columns 1-3 and 14-16; the part tiles at their inner edges can be walked on but not played on). Every troop crosses by the bridge nearest its lane, and there is no single midline. Runs, elites, the bot sim and the dev scenarios keep the two bridges; `--bridges=2|3` forces either.
* **Hover preview** — armed cards preview on the grid: tile outline plus a tinted ghost (or the
  whole swarm formation) and, for spells, the splash radius.
* **No-man's land** — the middle band of 8 rows. Each player may **always** deploy
  on the 2 band rows nearest their own half (rows 17-18 for the bottom player,
  11-12 for the top), so the free zone always reaches one row from the river.
  Anything deeper needs **presence**: a ground troop projects a **cone** that opens
  back toward its own half — 3 tiles wide on its own row, 5 one row back, 7, then 9 —
  but **never the tile the unit is standing on** (so its own row gives only the two beside it).
  Presence **never reaches the river water**; the bridge decks can be held.
  **Summoned fodder gives no presence**: the Nekomancer's Rat Skeletons, Meerkats and ants hold no ground (card key `no_presence`).
  Lizard Soldiers project the same cone **one row further forward**. Control is not exclusive — both
  players can hold and deploy on the same tile. Flying units project no control,
  and Shiesty projects none either. The grid is cached and only recomputed when
  a unit changes tile (drawn by `control_layer.gd`, which repaints on that change
  instead of every frame).
  No deployment within 3.5 tiles of an enemy tower, and **never on river water**
  (a building may not hang over it either).
* **Lane pocket** — take an enemy side tower and that lane opens to you, with or
  without presence. It covers the 6 columns from that edge to the bridge on both
  sides of the river: your near-river band row, and the 3 band rows past the river.
  It also reaches 3 rows further past the ruin along the edge (columns 1-2). The
  river water itself stays closed. It is drawn in your colour like held ground
  (`arena.POCKET`, mirrored for the other lane and the other player).
* **View modes** — solo layout (cards on the left third, arena on the right,
  opponent info strip) and dual hotseat (both hands). Tab toggles; the panel
  button does the same. In solo view the opponent's hand is a row of small card
  backs along the top above their half, with **cards / hand size** at its right
  end, and the column on the right holds **their relics**, laid out like yours
  but mirrored (hover one for what it does). Tab swaps the two: their hand face
  up in the column, their relics small along the top (ring and count still
  showing, the name and text only on hover).
* Three towers per side: two princess towers and one **commander (king) tower**, **250 HP each**. Princess towers shoot **7 tiles**, the commander tower **8**.
  The princess towers stand in line with the bridges (centred on columns 5 and 13,
  rows 6 and 24); the commanders sit at rows 3 and 27. Their hitbox is a circle of
  0.9 tiles. A princess tower is drawn as an **8/2 eight-pointed star** (two squares, one turned
  45°, outline only) with its tips 1.0 tile out (`DDTower.STAR_TIP_T`), so the hitbox comes close
  to the tips without reaching them (`--scenario=towerstar` draws the hitbox rings). `--towers=diamond` draws the princess towers as diamond keeps (looks
  only; `res://scenes/tower_mock.tscn` compares the shapes against the hitbox).
  **Taking the commander tower wins the match outright** — princess towers alone never end it.
  A standing tower is **solid to anything on the ground**: troops walk round it, and no ground
  troop or building can be placed on it (flyers can). Its ruin is open ground.
* **Water.** Each half's ground follows its commander (`scripts/terrain.gd`):
  * **Celestial Jelly**: the whole half is **flooded** (still water: a pixel-art
    net of light caustics and twinkling glints; a troop set down in it sends
    out rings that slowly grow to 4 tiles across and vanish), except an **island two
    tiles deep** along the river (its last **two tiles at either edge** are water,
    joining the flood to the river) and a **one-tile pier** from the island
    straight into each princess tower, in line with the river bridge in front
    of it. When one of the jelly's princess towers **falls**, a one-tile bridge
    is laid from its ruin along its row to the commander's column, then turns
    a right angle straight into the commander's tower (both fallen: a T).
  * **When a princess tower on such a half falls**, a channel **opens from its
    flank channel through the ruin's river-side half**, along that row to the
    commander's column, then **turns a right angle up to the commander's tower**:
    the water troops' road to the commander (both fallen: a T). Ground troops
    walk it dry like any channel, and water troops can be played in it.
  * **Every other commander**: a **one-tile channel** from each princess tower's
    outer flank (the tile column between the tower and the board's edge,
    columns 3 and 14, alongside the tower) down to the river: a stone-lined
    race with water running fast down its middle.
  * **Ground troops** go anywhere but the river (bridges excepted). In the
    jelly's flood they **wade: Slow 40 %** while in it, and **the water puts out
    a burn**. The island, the piers, the ruin bridges and the channels are dry going.
  * **Water troops** (`swims`: Pistol Shrimp, Mantis Shrimp, Shelled Nessie, Dolphin, Groupers) **never leave the
    water**: the river (under the bridges too), the channels and the flood. They
    are played only on water tiles and path through it; a target they cannot get
    within reach of from the water is ignored (melee ones measure that exactly,
    so nothing on the bank holds one just out of reach). One swimming along a channel
    **shoves ground troops sideways out of it**. Under a bridge or a pier they
    pass beneath troops crossing above.
  * **The Scuba Spearman is land and water both** (`amphibian`): he is played
    on land or water (not the river), goes straight across the river without a
    bridge and nothing wades him down. Swimming, he is out of reach like a
    water troop, and a Nessie picks him up only off dry land.
  * **A water troop never leaves the board**: a recoil, shove or grab at the
    edge slides it along the edge instead.
  * **A building standing in the water doesn't block a water troop**: it swims
    past (a channel is one tile wide, so there is no going round).
  * Ground troops ignore a water troop out in the river unless it is within
    their reach of the bank.
  * Elites have no water on their half. `--terrain=plain` gives the old board
    (no water but the river; water troops walk on land), for A/B runs.
* **The clock runs in three phases**, each announced in big letters across the middle of the board
  (over the troops, under buildings and towers) and named in the clock chip at the top:
  1. **Single gold**: 1:30 in a plain match and the run's first fight, **+15 s for every regular fight
     after that** (1:45, then 2:00), and 2:00 in an elite fight.
  2. **Double gold**, half as long (0:45 after 1:30). When it ends, **a tower lead wins**.
  3. Level on towers (and always in an elite fight): **sudden death**, half as long again but **at
     least 0:30**, with **quadruple gold**. **The next tower to fall loses** the match for its owner. In an
     elite fight your side towers do not count: only your commander or the boss ends it.
  From double gold on, ability cooldowns are halved and card draws come **two seconds faster**.
  If sudden death runs out: in a **run** that is a loss (an elite has to be killed); in a plain match
  it goes to **more tower HP left** (all standing towers summed), and level on that is a draw.
* **59 cards in the game, 57 in each deck** — Pen and the Magma Whelp are not dealt out; they only
  arrive when Penny / the Obsidian Whelp is played. (The Nekomancer's Rat Skeletons, the Lich's Raptor Skeletons and the Ant Hill's ants are summons, not cards; so are the Rodent Gang's rat and mice.) **3 cards dealt** at the start (`OPENING_HAND`), **at most 6 in hand** (`HAND_MAX`; the Bottomless Satchel makes it 7), 1 "next", cycling exactly like
  Clash Royale: play a card and it goes to the back of the queue. Both decks are
  **shuffled fresh every match**, independently of each other. **A deck may hold several copies
  of a card**; each copy is its own card (its own slot, its own Firebolt charges).
* **Card draws: one every 12 s, and every gold you spend brings the next draw 1 s closer** (play a
  5-cost card and it arrives 5 s sooner). A big spend can roll past a draw; the extra time carries
  into the next one. Cards, each Firebolt cast, the hero ability and the hero launch all count.
* Gold: starts at 5, caps at 10, regenerates 1 per 2.4 s — **double rate in double gold, quadruple in sudden death**.

## Cards (base numbers, all tunable in `scripts/card_db.gd`)

The card face is trading-card style (`scripts/card_face.gd`):

* **Top**: the cost coin, the name, and the HP at the right (`70 ×6` for a
  formation, `200+180` for a pair, nothing for a spell).
* **Art window**: a card that summons (Nekomancer, Ant Hill, Lizard Warren, Ovo
  Javer Machine) shows what it makes in a coin at the art's top right. A card that brings
  another card into the hand (Penny's Pen, each whelp's twin) shows it in the same spot as a
  little upright card instead of a coin.
* **Middle line** under the art: the type, then speed and sight for a troop,
  footprint and lifetime for a building, or where a spell is cast from.
* **Attacks**: one row each, with a crossed-swords badge for melee, a bow for
  ranged, a star for something that is not a hit, and a burst for a spell.
* **Attributes**: icons along the bottom (targets buildings, flies, spawner,
  burn, and so on). The hand names them in a list when they fit.
* **Description**: shown on the reward screen only.

The detail steps down with the card's width, and in the hand the face never
shows the description. The trim (border, frames) and the middle line are
colours: set `card_trim` / `card_line` on the arena in the inspector, or pass
`--trim=#hex` / `--line=#hex`. `res://scenes/tcg_mock.tscn` renders the face at
every size into `mockups/tcg/`, with an icon legend.

| Card | Cost | HP | Damage | Notes |
| --- | --- | --- | --- | --- |
| Hero | 3 | 150 | 25 / 1.0 s | Very high HP for the cost. Also rides down an airborne dragon. **Playing him draws one card** at once, and that is all: his gold does not pull the next draw closer, and the draw clock is left where it was |
| Snowman | 2 | 90 | – | Stationary decoy, **60 s lifetime**, draws attention (7.5 tile lure). **On death: 3-tile blast for 30 damage and a 3 s / 30 % slow** (troops only, dark blue tint). **Playing it draws one card** at once, and that is all: its gold does not pull the next draw closer, and the draw clock is left where it was |
| Slate | 3 | **200** | 12 / 1.6 s | Slow tank that ignores every moving troop — only structures and towers |
| Wìkobòzowin (moose) | 7 | **460** | **34** stomp / 1.6 s; **55** hind kick | A huge moose whose antlers bend gravity (the name is the contemporary Algonquian word for gravity). **Giant.** When an enemy troop is **3 – 4.5 tiles** away (centre to centre) it stops and lowers its head as if to charge for **0.5 s**, then a purple pulse drags that troop, and every other enemy troop in a **40° cone** around it, **2 tiles** closer (never past its body; giants and buildings are not pulled; **5 s** cooldown; a stun or shove during the wind-up cancels it). Up close it rears and **stomps**. A **melee** enemy hitting it **from behind** while it is busy with something else gets one **hind-leg kick** out of turn: **55**, a **1 s stun** and a **1 tile** shove (2.5 s cooldown), then it goes back to its target |
| Humbaba (troll) | 5 | **330** | 40 / 1.8 s, **1.2 tile tree club** | The tank: a mossy swamp troll who walks slowly at **buildings and towers only** and ignores troops. He swings a whole tree, held **by the middle of the trunk** (as much tree behind his hands as in front), so its reach is **1.2 tiles**. **Giant**: Penny cannot carry him off in her leap |
| The Chained Dragon | 9 | **420** | claw 45 / 1.4 s → **25 fire per second** | A green brute with his **wings** chained (the hands are free — it can still claw). At half HP the chains burst, he takes the sky and **breathes straight down** in **your team's colour**: a **2 tile burning patch** under and just ahead of him doing **25 damage a second**. It **burns friend and foe alike** — anything on the ground under him, your own troops included — but flyers are above it. He flies until the fire is landing on his target, so **the tower he is attacking burns too**, and he hovers there pouring it on |
| Azure Drake | 5 | **260** | fireball **20**, dive landing **48**, claws **24** / 1.1 s | A small blue fire-breather, **deployed flying** and fast (2.0). With no troop in its aggro (5.5) it flies at the nearest tower or building and spits blue fireballs at it from 4.5 tiles. When a troop comes into aggro it **hovers for 1 s**, spits **one homing blue fireball**, then **tucks its wings and dives** at it (1.8x speed). Diving into a **ground troop** it **lands on it for 2x its claw damage** and is **grounded for good**: it walks (1.0), claws, and spits **one fireball at each new target**, with no more dives. Diving into a **flyer** it claws it once and stays in the air. Flying, only anti-air can hit it; grounded, anything can |
| Alchemist | 4 | 55 | 45 splash (1.4 tiles) / 2.0 s | At ≤50% HP it flips team, charges the nearest **tower or building** at high speed and detonates for 100. After turning it ignores troops entirely |
| Fireball | 5 | – | 40 splash + **70 burn**, shoves loose units 1.2 tiles out, then **10 burn a second** from the ground | Fired from your **king tower**; `tower_mult` cuts tower damage. The blast leaves the ground **burning for 4.2 s** across its whole 2.2 tile radius: every second (4 doses) it adds **10 burn** to each enemy troop, building or tower standing in it |
| Dominion of Puissance | 2 | – | **+1 Puissance** for the rest of the fight | A **Dominion** (power) card: cast anywhere, it raises your side's Puissance by 1 until the fight ends, and is **used up** until the next fight. The bot casts one as soon as it has 3 gold to spare |
| Dominion of Armor | 2 | – | **+1 Armor** for the rest of the fight | The Dominion card for Armor: same rules |
| Firebolt | 2 | – | **No damage — 60 burn**, one target | An arrow of fire from your **nearest tower**. The only card that **locks on**: while you hold it, hovering any enemy body — **troop, building, tower or boss** — rings it and pins the cast to it. **It can only be played locked on**: over bare ground there is no preview and a click does nothing (no gold spent). It has **no radius**: the arrow **follows its target all the way in and always lands on it**, burning that one body and nothing beside it (if the target dies first, it lands where it was)  **Two casts**: after the first throw the card stays in your hand and stays armed, so clicking again throws again — right click (or picking another card) puts it back with one charge left, shaded over the spent half (the triangle below the bottom-left → top-right diagonal). Only the **second** cast consumes it |
| Snowball | 4 | – | **10 × height** while rolling, **30** on the burst | You pick a tile; it is **thrown in an arc** from your **nearest tower** onto it, lands as **one tile of snow**, then rolls forward in a straight line along that row, growing **smoothly, a tile of height for every two tiles it covers** (its size and the lane it flattens grow continuously; damage and shove count whole tiles of height). That means it can be cast **on their side** — it simply starts rolling where it lands. Rolling strikes deal **10 per tile of current height** and shove things back that many tiles, **once per enemy** (the roll never hits the same thing twice). It rolls **8 tiles** from where it lands, **straight over the river**, then bursts (sooner at the back of the board) for **30** and a **3.5 s slow** on everything in its lane from its own size behind to **1.5 tiles past its front**, so the burst catches what the roll shoved ahead of it. Troops only |
| Golden Idol | 4 | 35 | – | Stationary, taunts, **10 s lifetime**. On death it **drags enemies within 3 tiles inward at 1 tile/s** for a 1 s rumble, then breaks loose as a boulder **2.5 tiles behind the idol** and rolls through the spot at its killer, locked to **16 compass directions**: 80 damage, **2 tile knockback and a 2 s stun** to everything it passes |
| Hedgehog | 3 | 60 each | 12 curl / 8 thorns | Two burrowers with **no jab at all**. They walk to their melee reach and **ball up**: 12 damage plus a shove of about half a tile, always short enough that nothing leaves quill reach. Balled up they take **45 % damage**, and anything striking the ball from within **1.5 tiles gets 8 back — melee or ranged**, since projectiles are credited to their shooter. They hold while the quills can reach something and **walk again once nothing is in reach**  **Air is invisible to them**: they never pick a flying target and their burst skips flyers. But a **melee flyer that dives on one** makes it ball up on the spot — the dive itself is not repaid, and **every hit after it takes 8 thorns**. They stay rolled up until nothing is in quill reach, then walk again |
| Zombie Horde | 6 | 111 each | 15 / 1.0 s each | Six melee bruisers in a 2x3 block. **Anything a zombie kills rises as a full-HP zombie on the killer's side — troops only, buildings stay dead** |
| Honeycreeper Flock | 4 | 10 each (lead 20) | 6 / 1.0 s each | Flying swarm of 5 in a diamond, lead i'iwi in front. Ground troops can't touch them; they can hit the flying dragon. Alchemist and Boomerang-Fu can hit air too |
| Lizard Soldiers | 3 | 55 ×3 | 10 every 1.0 s **rifle at 3.5 tiles** | Wedge of three. **Always retargets the weakest thing in range — troops, buildings and towers alike** — not the nearest, and its presence cone sits **one row further forward**. With nothing in range it **advances on the nearest enemy tower** instead of standing still |
| Lizard Warren | 4 | 130 | – | Stationary burrow with a **60 s lifetime**. When an enemy comes within **6 tiles** it empties out **3 Lizard Soldiers**, then waits 6 s |
| In-Ovo Machine | 6 | 240 | – | A **2 × 2** industrial hatchery with a **60 s lifetime** that pushes a **Hot Chicken** out of its front hatch **1 second after it is deployed and every 12 seconds after that** (five on the clock), plus **one more when it dies** — whether the timer takes it or it is destroyed early — front and centre, facing whichever way your push is going. It runs on its own clock: unlike the Warren it does not need company |
| Hot Chicken | 2 | 45 | 5 fireball (3.5 tiles) + 5 burn; **then 30 burn splash** on contact | Two phases. It **pecks fireballs from range**, and after **three hits on one target** it takes to the air: a red-gold rooster whose wings and comb are tongues of fire, that **climbs straight up on the spot for 0.6 s** (`chicken.takeoff`; already a flyer, so anti-air can catch it there), then **dives nose-down, trailing fire, **twice as fast** at that target and rams it, setting everything in a 1.4 tile radius alight with **30 burn** (no direct damage), dying in its own blast**. It becomes a flyer for the ram, so ground troops without anti-air cannot stop it — but it is **killable in flight** by anything that hits air, and shooting it down means no burst at all. **Playing it draws one card** at once, and that is all: its gold does not pull the next draw closer, and the draw clock is left where it was |
| Penny | 3 | 90 | 10 / 0.7 s, melee; **20 leap** | Calico blur. She fights **anything, buildings and towers included**, but **a flyer in sight always comes first**, ahead of any nearer ground target. She **never swipes a flyer**: she runs in under it and, within **2.5 tiles**, **leaps at it**, grabbing it and carrying it the full 2.5 tiles for a **double hit** (20) while untargetable, then waits **1.4 s** before her next leap. On the ground, after **2 swipes** she goes **invincible and untargetable**: she steps **half a tile back** and **strafes a quarter circle** around her target (first strafe turns toward the outside of the board, later ones keep turning the same way), then leaps at the nearest air unit within 2.5 tiles, otherwise the closest body, the same grab. **Giants and buildings cannot be carried** (she stops on their hitbox instead), and with nothing to grab she simply does not jump. **Playing Penny gives you Pen on the spot**: his card flies from where she landed into the hand slot she left, and Penny goes to the back of the deck like any card |
| Pen | 2 | 100 | 10 / 1.8 s, **5 tile blowgun** | Penny's other half: slow, calm, wrapped in a yellow toga. Every **dart paralyses** whatever it hits for **0.5 s** (units only — towers have nothing to paralyse). **Used up when played**: Pen never goes into the deck, so each Penny play gives exactly one Pen  **Hits air** — a dart to a honeycreeper paralyses it mid-dive |
| Primal Aphid | 3 | 110 | **5 × 8** in a 45° cone, every 2 s | A flyer that **hovers in to 2 tiles and stops** — it never closes. From there it spits a **five pellet shotgun** across a 45° cone aimed at its target. Each pellet flies **3.5 tiles**, so it reaches a full tile and a half past the aphid's own stance, and it can hit **ground or air**. Pellets **do not pierce**: the first body a pellet crosses eats it and the pellet is spent |
| Boomerang-Fu | 4 | 90 | 30 boomerang / 18 jab + 26 kick (never on air — he throws at flyers even point blank) | Throws a 2 tiles/s boomerang that hurts everything it crosses and turns around at the target; stands still until it is caught. Melee combo (2 jabs) ends in a kick that shoves the enemy 3 tiles and Fu 2.2 tiles back |
| Laniakea | 4 | 100 | **25 cleave** / **50 leaping slam**, one swing every 2.0 s | A slow bug with a sword bigger than he is, and the only **melee unit that hits air**. He goes for whatever is closest, and the swing depends on what that is (all distances centre to centre). **Ground, within 1.5 tiles: the cleave** — a **140° arc** centred on the target, swept from the inside of the arena to the outside with a **2.2 tile** blade; every ground body in it takes 25 and is **shoved 0.5 tiles** away from him. **Air, 2.5 – 3.5 tiles away with nothing on the ground closer: the leap** — he jumps to the flyer and brings the sword down for **50** on it and on everything, ground or air, in a strip **2.5 tiles behind it**, **stunning units for 0.5 s**. **He leaps at ground bodies too**: a ground troop, building or tower in the same 2.5 – 3.5 window (for a big body, counted from its edge as if it were his size) with no flyer closer gets the jump, as long as his swing is off cooldown — otherwise he keeps walking in to cleave. A ground body closer than the flyer keeps him from leaping at the flyer, and a flyer that gets **inside 2.5 tiles is out of his reach entirely** |
| Femme Fatale | 2 | 60 | **12** per combo hit / 1.2 s, **25 dash** | Hooded, with a needle longer than she is. Ground only, and she always goes for the nearest ground body (all distances centre to centre). **Dash:** when that body is **3.5 – 4.5 tiles** away with a straight walk to it (never across the river), she raises the needle, the tip glints for **0.45 s**, and she lunges until she is **1.5 tiles** away, landing **25** with the tip (1.6 reach). A stun or a shove during the wind-up or the lunge cancels it. **Combo, within 1.5 tiles:** a 15° flick in from the inside of the arena (drawn only — single target), a stab, then a stab whose recoil **carries her 0.5 tiles back**; then it repeats. A new target restarts the combo |
| Obsidian Whelp | 1 | 60 | 8 / 1.2 s nip, melee | A baby black dragon armoured in bone-coloured scales. **It curls up** — head tucked, eye shut — whenever an **enemy unit is within 3 tiles** (edge to edge, ground or air) **or it is hit**. Curled it does nothing at all, takes **80 % less damage** (no thorns), and **any melee blow pushes it 0.25 tiles**. The hit that wakes it lands in full. It opens again once **no enemy unit is within 3 tiles and it has gone 2 s without being hit** — so under tower fire it stays shut. **Playing it puts a Magma Whelp in its hand slot**, and playing that puts the Obsidian Whelp back: the twins swap every play and **never go back into the deck**. A whelp that swaps in **cannot be played for 3 s** (the card shows a draining clock and the seconds left) |
| Wu Cheng'en | 4 | 140 | **16** per staff hit / 1.4 s, melee (1 tile) | A bonobo who **knuckle-walks on all fours**. In reach he stands and **pulls a tiny staff from behind his ear that grows to full size in both hands** (0.4 s, no swing until it is out; it stays out while he closes a step or two, and goes back once the fight is more than 1.5 tiles past his reach). Then he alternates: a **poke** that goes through the target and **2 tiles on**, hitting and **pushing 0.5 tiles** everything on the ground in that line, and a **sweep** across a **120° cone** (1.8 tiles) centred on the target. Ground only. **Every enemy struck banks one rage.** Under **25 % HP** (a tick in the opponent's colour on his HP bar) he **rages once for 5 s**: **+25 % move and attack speed** and regen by banked rage: **5 HP/s**, **15** from 4 hits, **25** from 8, **40** from 12. A second bar under his HP fills once per rage level, each pass redder |
| Nekomancer | 5 | 100 | **14 beam** / 1.2 s, **4 tiles** | A black cat in a ragged green cloak and a pointed wizard's hat, with a crescent-headed staff. The staff fires an **instant single-target beam** in **your team's colour** at **ground or air**. **1.5 s after she is played, then every 4 s**, the wind catches her cloak and **two pentagrams** open on the ground **on her forward diagonals, a tile further ahead** (1.85 tiles in front, 0.85 to each side), so the rats climb out in front of her; **1 s later a Rat Skeleton climbs out of each**. The pentagrams belong to the board, so **a ritual already glowing still finishes if she dies** |
| Gilgamesh & Enkidu | 6 | **320 + 280** | lash **22** / 1.3 s (**2.5 tiles**); spear **24** / 1.2 s, **45 thrown** | One card, **two bodies** landing a tile apart, both tanky and quick (1.3 and 1.45). **Gilgamesh**, in teal plate with a lion's head on his shoulder, lashes with **a snake in your colour**: an instant hit out to **2.5 tiles**, ground only. **Enkidu**, the horned bull-man, **throws his spear** (45) at the nearest **ground troop** whose centre is **3 – 4.5 tiles** away — never a flyer, building or tower, and not at all if anything is already **inside 3 tiles**, which he fights with the spear in hand instead (24, **reaches air**). After a throw he fights with a **short sword** (16 / 0.9 s, 0.5 reach, ground only) for **3.5 s**, then the spear is back and can be thrown again |
| Lizard Brawlers | 4 | 95 ×2 | **14** / 1.0 s each, melee claws | Two frilled lizards in belted gis, landing side by side. Plain melee: no weapon, no trick, they go for the nearest thing and claw it. Each keeps its own HP |
| Militia | 2 | 80 | **9** / 1.0 s, 0.6 tile spear | A farmhand with a spear and a pot-lid shield: the plain melee basic of the starter deck. Never offered as a card reward (every card not in the starter deck can be) |
| Ballista | 5 | 220 | **34** siege bolt / 3.0 s, **7.5 tiles**, buildings and towers only | **The first moving building.** A lizardfolk engineer lifts the back of the stock and **wheels it forward** (0.45 tiles/s); once something is in reach he sets it down and winds the string back for each shot. It is a building by every rule (building-hunters go for it, shoves do nothing, it holds no tile) but it walks, and it has **no lifetime**. Up a lane it **sets down on the middle of the bridge, 9 tiles from the enemy side tower's centre: out of that tower's 7-tile reach**, so only troops can stop it. Uncontested it takes about 22 s to bring a side tower down |
| Elf Archer | 4 | 110 | **20** / 1.3 s, **5.5 tiles**, hits air | A hooded elf with a longbow: a plain ranged troop with the longest reach of any troop, shooting **ground or air**. The string comes back as the next shot comes due. **Upgraded:** reach 6.5 (outranges a side tower), nothing else |
| Archibald | 3 | 80 | **13** / 1.5 s, **5 tiles**, hits air | A bard in a feathered hat and a fur-trimmed cape who shoots arrows off his **yazh**, a peacock-headed harp. A weaker, cheaper archer for **ground or air**. In the run's starter deck, never offered as a card reward |
| Mated Mantises | 5 | **150 + 120** | claws **14** / 1.0 s (0.8 tiles); scythe **12** / 1.6 s (**4 tiles**, hits air) | One card, **two bodies**: the male lands on the tile, the **female 3.5 tiles behind him** (towards your side, pulled forward off water). He claws; she throws a **spinning scythe**. When he drops to **25 %** she **leaps on him from wherever she is** (0.55 s; he is frozen and unkillable while she is in the air) and **bites his head off**: he is out of the fight at once and his headless body lies there for 3 s. She heals **+50 % of her max HP, up to 125 %** (the extra shows as a brighter run of bar past its end), gets **Wu's rage without the regen** (5 s of 1.25x speed and attack speed, a red line under her bar) and from then on **claws (18 / 1.0 s, 0.8 tiles) as well as throwing**. Shot down in mid-leap, she lets him go and he fights on. Numbers: `devour` in `card_db.gd` |
| Poison Dart Frog | 1 | 25 | **10 poison**, once | A glossy black frog striped in a brighter version of **your colour**, on blue spotted legs. It never walks: it **hops 0.7 tiles** at a time (0.22 s in the air, 0.45 s sitting, about a tile a second). It has **no attack**. The moment any ground enemy — troop, building or tower — has its edge within **2 tiles**, it **leaps** on the nearest one (following it through the air), lands, and **bursts**: **10 poison** on every ground enemy the **0.5 tile** circle touches, and the frog is gone. Flyers are out of its reach. Poison never wears off (see the spider) |
| Phalanx | 8 | 70 ×6, **shield 60** each | spear **14** / 1.3 s, **1.7 tiles**; dagger **8** | Six spartans, **three across and two deep**, so the back rank pokes over the front. Each **raises its shield by the Obsidian Whelp's rules**: an enemy unit within **3 tiles** (edge to edge) or a hit; lowered once nothing is in 3 tiles and **2 s** have passed unhit. The hit that raises it lands on the spartan; while raised, **every hit lands on the shield's own 60 HP** (burn and poison go past it), and he **keeps walking and poking, slower** (60 % move, 1.3× the poke interval). A **broken shield** means a **dagger**: with the target within **1 tile** he stabs between pokes (poke, stab, poke… each 0.65 s apart). Ground only |
| Wolf Pack | 4 | 55 ×4 | **10** a bite | Four wolves in a diamond that **move as one** (each keeps its place around the pack's middle; single file over a bridge). Within **6 tiles** of the pack they hunt the **loneliest ground troop** — the one whose nearest friend (troop, building or tower) is furthest — and with none, the nearest building or tower. Arrived, they **ring it 2 tiles out from its edge** (turning slowly round a troop, an arc on the near side of a structure) and **take turns darting in to bite** like clockwork: the pack bites **every 0.4 s, however many wolves are left** (a lone wolf goes again as soon as it is back) |
| Goat Rider | 5 | 260 | **60 ram**, then **18** tomahawk / 1.1 s, melee | A painted warrior on a huge woolly mountain goat that walks at **buildings and towers only**. The **first hit on each new target is the goat's ram** (60); after that he chops at it with his tomahawk (18). **The wool:** a melee blow on the goat (struck up close by anything with less than 2 tiles of reach) puffs it up and **shoves the attacker 1 tile away**; the blow still lands. Projectiles and long reaches do not set it off |
| Valkyrie | 5 | 280 | **64 charge**, then **32** lance / 1.5 s, melee; **35** lance through troops while charging | A rider on a black warhorse (mane and tail in your colour) that walks at **buildings and towers only**. After **1.5 s on the move** without a break the horse **charges at double speed** and she levels her lance: every enemy **ground troop** in her path takes **35** once (enough for any swarm body: ants, Rat Skeletons, Meerkats, Lizard Riflemen, Shiesty), and she rides on. The first blow on the building lands for **64**; then 32 every 1.5 s (upgraded: 80, 44 through troops, 40). Stopping, a stun or a shove ends the charge, and the 1.5 s start again |
| Meerkats | 2 | 22 ×4 | 5 / 0.6 s, melee | Four fast (1.9), fragile biters in a square |
| Rodent Gang | 1 | 18+12 ×2 | rat **6**, mice **4** / 0.8 s, melee bite | A rat in front and two mice behind it in a triangle (speed 1.5). A tower arrow (12) kills a mouse outright and the rat in two: the rat has 1.5x a mouse's HP and damage. **Playing it draws one card** |
| Ant Hill | 4 | 140 | – | A 1 × 1 mound with a **60 s lifetime**. An **ant** crawls out of the front **1 s after it lands and every 1.2 s after** (about fifty in all) |
| Ant | – | 8 | 2 / 1.0 s, melee | From the Ant Hill, never dealt. Slow (0.55), tiny, ground only. Ants walk the shortest way to a tower. **Ants ignore troops and go for buildings** (a building within reach of their sight is bitten first), **until a troop kills an ant**: that troop is **marked for 10 s**, and every ant that sees it within 4 tiles swarms it for as long as the mark lasts. With several killers marked, each ant takes the **closest**, not the latest |
| Lich | 7 | 360 | **40** scythe / 2.0 s, **3 tiles**, hits air; **20** within 2 tiles | A crowned skeleton in a rotted robe, the scythe over his shoulder until he swings it. The scythe sweeps a **140° arc** centred on the target (turned from the middle of the board toward its edge, like Laniakea's cleave), out to **3 tiles**, and hits everything in it, ground and air. The blade's edge bites hardest: a body whose near side is **within 2 tiles** of him takes **half**. **Every unit that dies while he stands, either side, gives him its soul** (its full HP is banked; buildings are not units). When he falls the souls fly out of him and stand up as **Raptor Skeletons, one per 10 HP banked**: up to **12** on a circle 2.4 tiles out, then the rest draw a **pentagram** inside it, its five points first and then down its lines, until **52** close the whole figure (the most he can let out). Several Liches each take every soul |
| Rat Skeleton | – | 20 | 6 / 0.8 s, melee | The Nekomancer's summon, never dealt. Quick (1.4), brittle, ground only |
| Raptor Skeleton | – | 20 | 7 / 0.9 s, melee | The Lich's summon, never dealt. A raptor's bones, sickle claw up. Quick (1.5), brittle, ground only, holds no ground |
| Pistol Shrimp | 3 | 120 | **22** splash (radius 1.0) / 2.2 s, **5 tiles**, ground only; **0.4 s stun** | The first **Aquatic** card. A coral shrimp with one snapping claw nearly as big as itself. Each snap fires a **cavitation bubble** that follows its target and bursts in a splash, **stunning** everything it catches. **Every snap kicks the shrimp 1.4 tiles straight back** from its target, so it has to walk back into range before the next one; the kick stops short of the river, a building or the board's edge. Real pistol shrimp stun prey this way, and the bursting bubble flashes with light |
| Ammit | 8 | 520 | **35** claws / 1.5 s, melee, ground only; **Devour** | The Devourer of the Dead (**Divine**): a crocodile's head, a lion's forequarters, a hippo's hindquarters, creeping forward low to the ground (speed 0.45). **A troop under 100 HP is grabbed** instead of clawed: she bites it (her folded neck frills flare), **flings it 2.2 tiles into the air** (it turns over and shrinks as it flies), sits up into the regal pose of the papyrus, folds her frills, turns her head to the sky and snaps it down as it falls: **1.9 s** in all, during which she does nothing else and the victim can't be hurt or targeted. It then dies outright (shields, curls and guards don't help, but its own death still runs: souls, drones, summons) and she **heals 15**. If she dies mid-fling it drops back, alive. Giant |
| Bombardier Beetle | 3 | 150 | **5** per pulse every 0.25 s for 2 s, **+3 burn** each; 36° cone, 2.5 tiles; ground only | A cream-and-black beetle (**Bug**). In reach it swings its banded abdomen down and forward under its legs (0.3 s) and **sprays for 2 s**: a pulse every 0.25 s hits and burns **everything on the ground in a narrow cone** in front of it, while the spray **slowly shoves it 0.5 tiles back**. Then a **1 s** pause and again while anything is in reach; if nothing is, the abdomen swings back and it walks on. Real bombardier beetles mix two chemicals that boil on contact and fire them in pulses |
| Culverin Goblin | 4 | 160 | **70** splash (radius 1.2) / **5 s**, **7 tiles**, ground only | A small goblin (**Goblin**) with a bronze culverin longer than he is. The ball flies in a **high arc** and lands **where the target stood when he fired** (it doesn't follow). **Every shot kicks him 1 tile back** (stopped short by the river, a building or the edge), and the **5 s reload** is shown by his ramrod |
| Mantis Shrimp | 4 | 260 | **50** / punch, melee; **1.5 s wind-up**, **2 tiles knockback**, **1 s stun**, **+10 burn** | A green banded shrimp (**Aquatic**) with two raptorial clubs. Once a target is in reach it **winds up for 1.5 s** (the clubs cock back and glow), then punches: **50 damage, knocked 2 tiles back, stunned 1 s and burned**. The wind-up is lost if the target leaves reach, and a stun breaks it. Buildings and towers take the damage and burn but don't move. 0.6 s recovery, then the next wind-up |
| Shelled Nessie | 4 | 220 | **18** beam / 1.4 s, **4.5 tiles**, hits air; **9** flippers / 1.0 s with a melee rider | A loch monster (**Aquatic**): long neck, humps, a mossy shell, a sea lion's front flippers. A **water troop**, and no shove puts her ashore. The nearest **friendly ground troop within 1.5 tiles** (centre to centre, or touching her if it is too wide for that; not buildings, flyers or water troops) **leaps onto her shell** in a tumbling 0.6 s arc, untouchable in the air. **One rider at a time**: it goes where she goes, keeps attacking from the shell, can't be targeted and **takes all her damage** (burn and poison ticks too). Stuns, slows and shoves still land on her. A killing hit doesn't carry over to her, and the next troop near her can climb on. **Under a melee rider** she closes to melee and slaps with her **flippers** (ground only, less damage) until the seat is empty; under a ranged rider she keeps the beam. A rider whose own move throws its body (Penny's dodge, a dash or leap, taking off, the Alchemist turning) **leaves the back** and may climb on again after 3 s. Where the **water ends short of every tower** she could attack, the rider **hops onto the bank** and walks on. Ammit plucks off a rider under 100 HP |
| Dolphin | 4 | 240 | **60** charged first hit, then **30** / 1.4 s, melee, buildings only | A bottlenose (**Aquatic**) and a **win condition**: a water troop that swims at **towers and buildings only** (those it can get at from the water; the commander through a ruin's channel or the jelly's flood). After **2 s of swimming** without a break it **charges**: **1.5x speed**, **leaping out of the water every 1.5 s** (the jump is only the picture: it can still be hit), and the **first hit lands for double**. Being held up, a stun or a shove ends the charge and the 2 s start again. It **slips past other water troops, its own side's troops and buildings standing in the water** (enemy ground troops can body-block it), and nothing puts it ashore |
| Groupers | 3 | 26 ×6 | **6** / 1.0 s, melee, ground and water only | Six small, big-mouthed groupers (**Aquatic**). A **water troop**, and nothing puts one ashore: they land as a shoal **two abreast along the water** and bite whatever they can get at from it. Fast (1.4), and a tower needs three shots for each |
| Holy-Moly Roly-Poly | 4 | 380 | **40** + 1 s stun per roll (each body once); then **28** / 1.4 s, melee, no air | A **spell** that lands a giant pill bug (**Bug**) with a halo. It goes where a troop may, but **two rows further back** than a troop's line. It **rolls in** curled up, **3.5 tiles toward the enemy in 2 s**, battering everything within a tile of it for 40 and **stunning it for 1 s**, then uncurls and fights in melee. **At half HP** (marked on its HP bar) it curls up and **rolls on once more**. Rolling, **nothing can target it**, but spells and splash still hit it. It never rides a Nessie |
| Bugssassin | 4 | 150 | **72** ambush out of the cloak, then **36** / 1.1 s, melee; troops only, no air | An insect assassin (**Bug**) in a maroon hooded cloak, with blades for forearms. He **lands cloaked**: nothing picks him as a target (troops, towers, abilities and bots all pass him by), but he is **not out of reach**: spell blasts, troops' splash and every other area hit (sweeps, cones, bursts, burning ground) still catch him, burn and poison still tick, and a **Firebolt can be aimed at him**. Cloaked, he **works round behind a troop** and strikes only from more than 110 degrees off the way it faces: **double damage**, and the strike **uncloaks** him. Seen, he fights like anyone, wherever he stands. **2 s without a strike and he cloaks again.** He never rides a Nessie |
| Hallucigenia | 3 | 160 | **6** tickle / 0.5 s, melee; **10** spines | A spiny Cambrian worm (**Aquatic**) on seven pairs of clawed legs that goes for **buildings and towers only**, a few legs a side stepping at a time. A **water troop**: it walks the river, the channels and the flood and nowhere else, so it comes at a side tower up its channel (or across the jelly's flood). At its building it **rears up on its back legs** and tickles it with the tentacles under its chin: **6 every 0.5 s**. **The spines:** a melee blow on it (struck up close by anything with less than 2 tiles of reach, the same rule as the Goat Rider's wool) is **pricked back for 10** and the attacker **stunned for 1 s**; the blow still lands, and even the one that kills it is pricked. Projectiles and long reaches do not set it off |
| Scuba Spearman | 3 | 130 | **16** speargun / 1.5 s, **2.5 tiles**; **32** on a target in water; no air | A diver (**Human**) with a tank, fins and a speargun. He **swims the river, channels and flood or walks on land**, straight at his target. The spear trails its line and is **reeled back in over the 1.5 s** before he can fire again (he can walk meanwhile). **Double damage to targets in water**, wherever he stands himself: water troops, swimming Spearmen, anything wading the jelly's flood or shoved into the river. **Not** flyers, towers, or troops on a bridge, pier or channel (channels are dry going) |
| Magma Whelp | 1 | 30 | **6 burn** per feather (upgraded **8**) / 1.4 s, **2 tiles** | The Obsidian Whelp's molten twin, never dealt. **Flies**, and flicks flaming feathers at **ground and air** within 2 tiles: no impact damage, just 6 burn each (8 upgraded: set outright by the card's `upgraded_payload`). Playing it brings the **Obsidian Whelp back into the hand slot**; neither twin ever returns to the deck |

Tower fire: 12 damage / 1.0 s, 6 tile range. Towers shoot the nearest enemy unit
in range, but a **curled** unit (an Obsidian Whelp or a balled-up hedgehog) is
only shot when there is nothing else in range; a tower on a curled target
switches as soon as something else walks in.

## Elite encounter: the Ballista Matriarch

Press **S in the debug view** (Tab). The opponent's towers, troops, hand and bot
are removed and one giant spider, drawn from above, sits where their commander
was. She counts as a tower: troops walk at her and hit her like one, and
**killing her wins the match**. On the clock it is her HP against the sum of
your towers. All numbers are in the `spider`, `spideregg` and `spiderling` cards.

| What | Numbers | How it works |
| --- | --- | --- |
| Body | **900 HP** | Always faces your board; never turns around |
| Skitter | waits **3 – 7 s** at the back (random), **2 – 5 tiles** forward, stays **10 s minus that wait** | Runs toward you and stays. The longer she sat at the back, the shorter she stays forward. Then she lays an egg, builds a trap, takes her parting shot and **walks** home (3 tiles/s). She keeps stabbing and webbing the whole time |
| Poison pool | seeps at **2.5 tiles/s**; **5 poison every 0.5 s** to your ground troops in it (pool and stream alike) | The moment she is forward, poison in the green of her abdomen seeps from her mouth: a wide **pool** in front of her face (about **3.6 tiles across** and 1.8 deep), then a **braided stream** running down to the river. Where it flows in, the **river turns poison downstream**, to the bottom of the board (the bridges stay clear). When she leaves it **dries from her mouth down**, then the river **clears from the top down**. The river itself does nothing to troops (they cross on the bridges) |
| Egg | **60 HP** building, **30 s** lifetime | Laid centred on a **2 × 2 patch of web**. When it dies — timer or damage — **Spiderlings** climb out: **one per eighth of its life it lasted** (rounded, at least 1): 4 at 15 s, **8** if it runs out. Dark specks inside the egg show how many are in there now |
| Spiderling | 40 HP, **6 + 5 poison** per bite / 0.8 s, fast | An ordinary enemy troop: walks at your troops and towers |
| Venom spit | **6 + 10 poison**, **0.5 tile splash**, any distance | **Not until the pool has formed.** Then one every **2 s** at your closest unit while she is forward. **Parting shot:** after the trap, her **eye glints for 0.6 s** and she spits at your nearest tower or building, then walks home. The glob follows its target and bursts on arrival, hitting everything of yours in the splash |
| Front legs | **35** / 1.6 s, **4 tiles** | A stab at the nearest of your units in reach |
| Webbing | a **2 × 2 patch** every **5 s** | Laid 2.5 tiles ahead of your nearest ground troop, along the way it is walking, **never on water** (the bridge decks' outer half tiles included). Stepping on a web tile **slows 50 % for 2 s** and **destroys that one tile** |
| Slingshot trap | one per cycle, on a bridge that has none | After the egg she walks to a bridge with no trap (the nearer; alternating when level) and **builds it with her front legs over 3 s**, modelled on the real slingshot spider's: anchor threads on the deck, a silk cone pulled up into a point, a taut thread from the point. Until it is finished it does nothing. Then the first of your ground troops to step on it is **launched out of the arena**: removed, not killed, so nothing that happens on death fires. Flyers pass over it. Both bridges armed: no trap that cycle |

She is drawn stretched **1.5 × both ways** (along the lane and across it); her
hitbox is unchanged.

**Splash attacks show their reach**: every splash that lands from a projectile
(the venom, the Alchemist's potion) flashes a **light circle in the attacker's
colour for 12 frames** at the size of the splash. Spells keep their own blast.

**Poison** is new and is not a status like burn or slow: it is a counter that
**only goes up and never wears off**. Every **5 s** it deals **2 × the counter**
(**half that to buildings and towers**).
A purple badge on the unit (or tower) shows the counter and a ring that fills
toward the next tick.

## Elite encounter: the South Sea Kraken

Press **K in the debug view** (Tab). The same swap as the spider, but what takes
the opponent's place is **five tentacles**. Each is rooted in one tile; its body
and head (the part your troops hit) lean slowly toward your nearest unit, never
more than a tile from the root either way. They count as towers. The Kraken
itself is under water and cannot be hit until all five are down. All numbers are
in the `kraken` and `krakenarm` cards.

| What | Numbers | How it works |
| --- | --- | --- |
| Tentacle | **150 HP** each | Killed, it pulls back into the ground and only the horn shows |
| Slam | **30**, enemy within **3.5 tiles**, every 2.5 s | Sways for 0.65 s, smashes down up to 2.5 tiles out, and purple waves run **1.5 tiles ahead and to both sides** of the impact. Hits ground and air. **Behind the tentacle is safe** |
| Spin | **25**, **2 tile** radius | Only at **30 % HP or less** with an enemy inside 2 tiles: coils back for 0.5 s, then one full turn with a pink trail |
| Purple arrow | **40**, every **10 s** | Only when **every one of your units is 6+ tiles from that tentacle**. Flattens and points for 0.6 s, then shoots a slow (5 tiles/s) straight arrow at your nearest unit, building or tower. It never turns, and **the first of your bodies in its path takes it**. Timers start 2 s apart, the furthest tentacle first |
| Phase 2 | body **500 HP** | When all five are down the Kraken surfaces in the middle of its side. **Killing it wins.** Every tentacle comes back with **half HP**, attacking **50 % faster** (slams and arrows) |
| Red orbs | 3 big orbs every **25 s**: **30** in 1.2 tiles | Slow, with a limited turn rate, chasing your nearest body. On touch or after 6 s each bursts and **splits into 3 – 5 small orbs** (12 in 0.7 tiles) that chase for 4.5 s and burst too |
| Burrow | every **8 s**, one revived tentacle | It sinks through its root, a **red circle marks the spot** where one of your ground troops is standing, and 0.5 s later it bursts out there: whoever is still within 0.8 tiles takes **20** and is **held for 4 s by a 20 HP tentacle** (the hero ability) unless it is cut down. The tentacle is untargetable while away |

## The Chained Dragon vs the Hero

* **Grounded phase** — 400 HP, slow, melee claws only. Chains are drawn across its body.
* **At half HP** — the chains break. It takes off (1.9x speed), ignores bridges and
  river, and only targets buildings and towers. Its breath is an AoE at the target
  that burns *every ground unit, friendly or enemy*, plus enemy towers in the radius.
  While airborne, ground troops cannot target it — towers still can.
* **The answer** — while an enemy dragon is airborne, the defending player gets a
  pulsing **LAUNCH HERO · 3** button beside their king tower. Three gold buys a hero
  leap off the tower: 25 % of the dragon's max HP, grounds it, stuns it for 3 s. The
  hero then dismounts as a normal 150 HP troop of the defending side.
* When the stun expires the dragon takes off again, so the hero walks past it.

## Feel / juice (generic, no per-unit animation)

Every unit shares one squash-and-stretch layer in `unit.gd` so card art can churn
without redoing animation:

* **Deploy** — 0.5 s delay after hitting the board. The unit drops in stretched to
  almost a line (y 2.6x / x 0.32x, lifted 92 px) and squashes on landing
  (y 0.68x / x 1.22x). It cannot move or attack until the timer ends. **Played on or
  past the river** (a bridge deck, or the enemy's half) the delay is **1.5 s**
  (`arena.FORWARD_DEPLOY_DELAY`): the same drop, then it stands there longer. **While it
  is still falling in** (the stretched first 0.26 s) it is out of the enemy lists: nothing
  targets it, nothing hits it, and no ability can be aimed at it.
* **Attack** — a 0.14 s lunge: +20 % scale along the axis of the target direction,
  −10 % across it.
* **Hurt** — a light pink flash for exactly 2 physics frames.
* **Slowed** — a dark blue tint + ring for as long as the slow lasts.

## Combat primitives (shared by every card)

| Primitive | Where | What it does |
| --- | --- | --- |
| **Unit states** | `unit.gd` `enum S { IDLE, APPROACH, ATTACK, STUNNED, SLIDING }` | one switch drives movement, swings, stuns and knockback; no more ad-hoc flags |
| **Impulse** | `apply_impulse(dir, tiles, seconds)` | slides a unit a fixed distance, cancels its swing and its roll |
| **Projectile lifecycle** | `projectile.gd` | `mode`: bolt / splash / **return**; `pierce`; owner id (releases the overkill reservation); a return leg that flies to the owner's *current* position and calls `catch_projectile()` |
| **Distance-scaled cooldown** | `card_db.gd` `cooldown_per_tile` | `attack interval = interval + cooldown_per_tile × distance` |
| **Roll / charge** | `card_db.gd` `roll` + `unit.gd` | walk uninterrupted to gain levels, spend them on the next hit |

## Slate's rolling charge

```
"roll": {"interval": 3.0, "speed_mult": 2.0, "max_level": 2, "damage_bonus": 0.5}
```

* Every **3 s of uninterrupted walking** gains one level, max **2**.
* Speed **doubles per level** (0.62 → 1.24 → 2.48 tiles/s).
* Level 1 draws **speed lines**; level 2 also lays a **broken-ground trail** (`trail.gd`).
* The next attack deals **+50 % per level** (1.5× at level 1, 2× at level 2), then the roll is
  spent and he is back to a standstill. Stopping (attacking, being stunned, being knocked)
  resets the timer, so the charge has to be built on the move.
- A **stun wipes the charge**: levels, timer and speed all go back to the start.

## Troop AI (deterministic)

1. **Targeting** — nearest enemy entity. Towers are always eligible; troops and
   buildings must be within the aggro radius (5-5.5 tiles, buildings get a
   7.5 tile lure). Targets already doomed by an in-flight attack are skipped.
2. **Retarget** when the target dies or becomes invalid, and also mid-walk: if a
   *strictly closer* target appears (0.3 tile margin) while the unit is not
   mid-attack, it switches. Once its attack is winding down it finishes it.
3. **Movement** — straight line at its own tile speed; if the river is in the
   way it first walks to the nearest bridge lane before crossing. It cannot
   step into the river. A water troop swims a grid path through the water instead.
4. **Attack** — once the edge-to-edge gap is inside its reach, it stops and
   attacks on a fixed cadence until the target dies or it retargets.

Everything runs in `_physics_process` with fixed ticks, no randomness in combat.
Only the cosmetics roll dice: a dying unit **pops into mini confetti** — its card accent and its
owner's team colour, each with a lighter and a darker variation — thrown further, faster and in
greater number the bigger the body was (the randomiser lives in `confetti.gd`).

## Project layout

```
scenes/arena.tscn      root Node2D + arena.gd
scripts/arena.gd       towers, gold, hands, deploy rules, drawing (the scene)
scripts/board.gd       DDBoard — grid constants, tile <-> screen maths, footprints
scripts/arena_draw.gd  DDArenaDraw — board, deploy hint, hover box, HUD, result overlay
scripts/card_db.gd     card data (the single balance surface)
scripts/unit.gd        troop AI + phase 2 behaviour
scripts/tower.gd       tower AI, HP, rubble
scripts/art.gd         all procedural outlined art (Adventure Time-ish flat)
scripts/hand_panel.gd  per-player hand (slot layout, NEXT, input routing, fly-in)
scripts/hand_card.gd   DDHandCard — one hand card node (rect, hover/drag/fly-back, tween)
scripts/card_grid.gd   DDCardGrid — filtered, scrolling card grid (debug overlay today)
scripts/card_face.gd   DDCardFace — the printed face of a card
scripts/bot.gd         DDBot  — v1 flat utility scorer (A/B baseline)
scripts/bot2.gd        DDBot2 — perception, states, role-matrix scoring
scripts/bot_matrix.gd  card roles derived from data + the answers table
scripts/bot_sim.gd     headless A/B harness (--botsim=<seed>)
scripts/projectile.gd  potion / tower shot
scripts/spell.gd       fireball / firebolt cast + impact
scripts/boulder.gd     golden idol revenge boulder
scripts/burst.gd       splash impact ring
scripts/confetti.gd    DDConfetti — the mini confetti a dying unit leaves behind
scripts/dev_capture.gd verification helper (see below)
```

### Debug cheats

Only while **both hands are visible** (Tab). They are ignored in solo view so you
cannot cheat the normal layout by accident:

```
1  -> +2 gold and a card to player 1 (bottom)
2  -> +2 gold and a card to both players
3  -> +2 gold and a card to player 2 (top / the bot)
B  -> toggle the bot
```

The keys are listed on a hint line under the match clock in dual view.

## Relics

A run gives you relics (`scripts/relic_db.gd`): your commander's own at the start, then one more after **every 2nd
regular fight won** and **every elite won** (drawn from the ones you lack, fixed by the run seed; shown on the reward
screen). They sit in a column left of the board, a second column once you hold more than six; hover one for what it does.

| Relic | Effect |
| --- | --- |
| **Whetstone** | Start each fight with 1 Puissance |
| **Tortoise Shell** | Start each fight with 1 Armor |
| **Metronome** | Play 3 cards within 9 s: gain 1 gold |
| **Sleight of Hand** | Play 4 cards within 12 s: draw a card |
| **Hourglass** | Go 9 s without playing a card: draw a card (and again every 9 s) |
| **Miser's Ledger** | Every 4th gold you earn over time comes as 2 |
| **Lucky 7** | Whenever your gold climbs from 7 to 8 over time, you get 2 gold instead of 1 (gifts like the Metronome's do not count). Its ring fills with your gold on the way to 8 |
| **Field Dressing** | Your commander heals 10 at the start of each fight |
| **Bottomless Satchel** | Your hand holds 1 more card (7) |
| **Food Chain** | Your **Human** units deal **25 % more** to animals (**Beast, Reptile, Bug, Aquatic**); your **Undead** units deal 25 % more to **Humans**. Direct hits only (not burn, poison or spells) |
| **Gold Gambler Chip** | On the Spoils of War screen, a third choice: **Gamble**. 50 %: **nothing** at all (no relic, no raid, no card reward). 50 %: **both**, one of their relics, then the raid and the card reward. The flip is fixed by the run seed and room |
| **New Shoes** | Charges over **10 s**. Charged, the **next troop** you play is **Hasted** for **4 s**: 30 % faster, drawn **green** (a status like Slow and Burn: it replaces them and they replace it). Every body of that card gets it |
| **Sacrificial Altar** | When **any unit** (either side's) dies within **1 tile** (edge to edge) of one of your towers, the nearest such tower heals **10 % of that unit's max HP** |
| **Stun Grenade** | Charges over **10 s**. Charged, the **next troop** you play carries a stun grenade (one body of the card; drawn over its head; not a status). When it **dies**, however it dies, the grenade goes off like the Snowman's blast: **every enemy troop within 1.5 tiles (3 across)** is **stunned 3 s**, a yellow burst. Towers are not stunned |
| **Book of Insults** | Enemy troops **always go for your most expensive unit** (by card cost, nearest on a tie, however far away), unless one of your towers is in their reach. Troops that pick their own targets (the Wolf Pack, the dart frog, Laniakea, Femme Fatale, the Azure Drake) ignore it; ants, which only hit buildings, go for your costliest building |
| **Recycle Bin** | Charges over **6 s**. Charged, the next card your **full hand throws away** on a draw gives you **1 gold** |
| **Fuel for the Fire** (Flammenmeister's own) | Skip a card reward and the next one shows **4 cards**, but you cannot take just 1: **skip** (and the next stays this way) or **take 2 and remove a card** from your deck (then the next is normal) |
| **Warlord's Horn** (the Goblin Warlord's own) | Your king tower deals 1.5x damage |
| **Abyssal Pearl** (the Jelly's own) | When you drop to 0 gold, the pearl floats down from the relic column and becomes your **first gold**; the gold that was filling carries on as the second. Spend the pearl (back to no whole gold) and it floats back up; once a first gold of your own has come in, the next drop to 0 brings it down again. While it rests, its ring fills with that first gold |
| **Hive Shard** (Man-Mantis's own) | Placeholder: no effect yet |

**The timer relics show their clock.** A windowed relic (Metronome, Sleight of Hand) has a ring that fills with the age of
the **oldest card still counting**, and a badge with **how many cards count**; when the ring fills, that card drops out, the
count goes down by one and the ring jumps back to the next oldest. When the count reaches its target the relic fires
(it glows) and empties. The Hourglass's ring is the wait since your last card; the Ledger's is the way to the next doubled
gold, with the count of gold toward it. Test them in a plain match with `--relics=metronome,hourglass,...`; the dev
scenario `--scenario=relics --log` checks them all, and the run's awards and Fuel for the Fire.

## Puissance and Armor

Per-fight scaling, after Slay the Spire's Strength and Dexterity. Each side has two counters that start every fight
at the run's base (0 for now; relics will raise it) and build up during the fight:

* **Puissance** adds that much to **every direct hit** the side lands: troops, towers and spells alike. It is flat,
  so it favours fast and many-bodied attackers (Militia, Lizards, swarms) the way Strength favours multi-hit cards.
* **Armor** takes that much off **every direct hit** the side takes, never below 1. Flat again, so it blunts swarms
  and chip damage far more than one big hit.
* **Damage over time is untouched**: burn, poison and the drone tick at full value either way.

A side's non-zero values show as a sword and a shield badge over its commander. The **Dominion** cards and the Whetstone / Tortoise Shell relics grant them, and an elite starts with its floor's worth of each; in the Tab view **P** adds 1 Puissance and **O** 1 Armor to
player 1, with **Shift** for player 2. Check: `--scenario=scaling --log`.

## Hero abilities

Each player gets **one commander** at random per match, out of four: the Celestial Jelly (**Tentacle**),
the Goblin Warlord (**Shiesty**), **Flammenmeister** (**Kindle**) and **Man-Mantis** (**Drone**); the two sides never get the same one.
Kindle costs **1 gold**, the rest **2 gold**, and all share a **15 s cooldown** (**7.5 s from double gold on**). The button sits in the
top-right of your panel and shows the cooldown, or the reason it cannot fire (`2g`, `no target`,
`no tower`). Neither draws a card on its own. A relic (not in yet) will add **one card draw** when the payload lands —
the tentacle's when it dies, Shiesty's **either way**, caught or home (`arena.ability_draws`).

| Ability | Effect |
| --- | --- |
| **Tentacle** | **Aimed**: the button arms it, then click an **enemy troop** (not a building or tower; flyers are fair game). It bursts from the ground under it, **coils round it** (more turns for a bigger body, drawn in the caster's team colour) and holds it for **4 s**, **squeezing for 7 on the grab and every 1.6 s after** (21 over a full hold; the coil visibly tightens on each squeeze). The kraken elite's burrowing arms use the same tentacle. The tentacle has **20 HP**; the ensnared side's own units or towers can kill it to free their troop early. (With the draw relic, its card comes when it dies) |
| **Kindle** (Flammenmeister, a flame elemental) | **Aimed**: the button arms it, then click a unit or a **tower**. On a **friendly** troop, building or tower (your commander's too: click him while it is armed): **6 HP a second for 4 s** (24 in all). On an **enemy** one: a **weaker Firebolt** from his own tower, homing on it, **30 burn** (the card's is 60). Right-click or Esc puts it away unspent |
| **Drone** (Man-Mantis, a humanoid mantis) | **Aimed**: click an enemy troop (not a building or tower, and not one already carrying a drone). The drone eats **5 HP a second** out of it **until it dies**, whatever kills it; then a **parasite bursts out on your side**, sized by the damage the drone did: **up to 20 — Drone Larva** (a worm, 30 HP, 5 dmg), **up to 60 — Drone Nymph** (reared up, head, feelers, hooks; 80 HP, 10), **up to 150 — Drone Stalker** (on two legs, scythe arms; 170 HP, 22), **over 150 — Drone Monstrosity** (a second Man-Mantis, caped; 380 HP, 40). Big hosts make big parasites, but take longer to die |
| **Shiesty** | Launches **Shiesty** from your king tower at the enemy tower with the most HP (leftmost on a tie). The flight out is **invincible and untargetable** — nothing can see or touch him until he lands. He hits once for 30 and **steals 1 gold**, then runs home: reaching your tower keeps the loot, being killed on the way hands it back. He is a thief, not a soldier — **towers ignore him entirely** and he **gives you no map presence**; only troops can stop him, and only on the way home. **He picks his way home as he lands**: the bridge whose half of the board holds fewer enemy troops that could attack him (the nearer bridge on a tie), and he **never turns back** once he has chosen, whatever gets played after. With the draw relic, **either outcome pays one card** — getting home or being cut down; only the **coin** has to reach your tower |

The bot holds the ability until it will pay off (it still needs gold ≥ 5 first):

* **Tentacle** — fires if its squeezes alone (21 over the hold) kill the target, or if its own units and nearby
  towers can finish the held troop inside the 4 s hold, or if its hand is down to 3 cards (then the
  draw is the point). It **will not** fire into a target that a crowd of enemy units and towers are
  standing over — that tentacle dies on reveal for nothing.
* **Shiesty** — never fires while enemy units and towers near the target will meet him, and never
  fires when the enemy has no gold to steal (nothing to deliver means no card either).
* **Kindle** (gold ≥ 3) — burns an enemy its 30 burn would kill; else warms a friend that is fighting, or one of
  its towers, that has lost at least 24 HP; else, with 8 gold or more, burns the enemy deepest into its half.
* **Drone** — plants it in the enemy with the most HP, if that is over 40.

Force your commander for testing: `--ability=tentacle`, `shiesty`, `flame` (or `flammenmeister`) or
`drone` (or `manmantis`); player 2 gets a random other one. The bot sim still plays Tentacle against Shiesty.
The dev scenario `--scenario=commanders --log` checks the warmth, the bolt and all four parasite sizes.

### Buildings

The Snowman and Golden Idol are **1x1 buildings**; the Lizard Warren is a **2x2 building**. Buildings are
stationary and **immune to knockback and shoves**, and every one of them but the Ballista has a **lifetime**: it bleeds
its whole HP bar away at `max_hp / lifetime` per second, so it dies on the timer unless something
kills it sooner. The Snowman and the Warren last **60 s**, the Golden Idol **10 s**.

* You cannot deploy onto a **1x1** building tile at all (a swarm's outer bodies can still spill onto it).
* The **2x2** Warren sits **centred on the corner between four tiles** (its preview outlines all four),
  and it shoves any body that lands on it off to the nearest free tile, diagonals included.
* **Gold is drawn on the board**: one coin per tile, ten in a row along the bottom edge starting one
  tile in from the bottom-left corner for blue, and the mirrored top edge for red. Full coins are
  solid, spent ones grey, and the one filling is drawn larger with a near-white timer arc that only
  turns solid gold when it completes. There are no numeric gold totals anywhere.
* Troops no longer share a tile: overlapping bodies separate every physics tick, heavier bodies giving
  less ground, and flying never collides with ground.

### Statuses

Only **one** status can be on a unit; the newest application replaces whatever was there.

* **Burn** — pulses on every tick and its colour walks **red → orange → yellow** across the burn,
  flashing **white** on the tick that ends it. Each second it deals `floor(rate × stack)` and removes
  that much from the stack: **40 % for troops, 20 % for towers**. Ticks without a fresh application
  and the whole thing goes out — the duration is per card (`burn_ticks`, default 4). Towers can burn.
  A 40 burn on a troop ticks 16 / 9 / 6 / 3 (34); on a tower 8 / 6 / 5 / 4 (23). A fresh application
  adds to what is left and restarts the count, so burn spread over several hits deals a little more
  than the same amount at once (20 + 20 two seconds apart: 35 on a troop).
* **Slow** — dark blue tint; movement only, for a fixed duration.

### Orientation

The board is drawn **landscape**: your half on the LEFT, the enemy on the RIGHT, hand along the
bottom. Flip `LANDSCAPE` in `arena.gd` to get the original portrait board back — every drawing
primitive goes through `tile_rect()` / `tile_center()` / `tile_of()`, so nothing else has to change
(only the HUD layout would need to follow).

### Team colours

Both sides are **data, not literals**. `arena.team_colors = [colour, colour]` recolours everything a
side owns — towers, the panel accent, the control tint, the deploy ghost and the NEXT trace — and
every unit's outline is a darker shade of its own colour instead of black. Nothing else hard-codes
blue or red. To see it without a menu:

```
godot --path . -- --colors=#ff8800,#22ccaa
```

### The hand

Cards are **compact TCG faces** — cost medallion, name, HP (`60 ×3` for swarms), tall art, stat
strip and the attack line with its timing. No flavour text. A **swarm card's art shows the whole
formation**, not one body, oriented exactly like the deploy preview — and that art is **blanked out
while you drag the card over the arena**, so the placement preview is the only copy on screen.

* **Unplayable** — a card you cannot pay for is washed dark grey and see-through, with a light grey
  fill climbing it for every part of its cost you already hold and its cost written in **red**. It
  only shows its true colours once it is affordable, but it can still be picked up and carried onto
  the board and its ghost keeps the grey, the fill and the red cost.
* **Clicking to place something you cannot pay for** spends nothing: two or more gold short and the
  cost **flashes**; **less than one coin short** and the placement is **queued** and plays itself the
  moment the gold arrives. Picking any other card first cancels the queue — and the gold is only ever
  spent when the troop actually lands.
* **Hover** grows a card 1.25× and lifts it half out of the strip. It stays solid until a troop
  stands anywhere behind it, then drops to 40 %; a troop behind the art window also blanks the
  art, so the board stays readable (`HandPanel.HOVER_ALPHA` / `HOVER_OCCLUDED_ALPHA`,
  `DDCardFace.art_rect()`).
* **Picking a card up** — press-and-drag and click-then-move are the same gesture: the card leaves
  the strip and follows the cursor whether or not the button is held. Clicking the same card again
  puts it back.
* Over the board it becomes a **20 % ghost of itself with no art, snapped to the grid** (the tile centre,
  or a 2x2 building's whole footprint) on top of the **board preview**: tile outline, tinted swarm
  ghost, spell radius.
* **Release or click on the board** deploys it; anywhere else leaves it armed.
* **It always flies back into its slot** (0.34 s, eased) instead of snapping — after a deploy, on right click, on
  Esc, or when it is carried back off the board after being on it.
* **Drawing while you hold a card keeps holding it**: when a full hand throws its leftmost card away
  every slot shifts, and the selection follows the card (that exact copy) rather than the slot.
* **NEXT** — the next card stands at the right end of the hand, **full height and tinted grey** (it is not yours yet). Its edge is traced by a progress line that starts and ends at its top-left
  corner and fills with the draw timer. It is your team colour, and your opponent's while the hand
  is full (the next draw throws the leftmost card away).
* **A discarded card is kicked away**: it flies up off the left end of the hand, over the DISCARD arrow, spinning, then falls off the bottom of the screen as it fades.
* **Small faces name their attacks**: icon, name and damage, one attack per row while the rows fit. When they do not, a second column starts just right of the card's middle (the second attack beside the first).

### Hover previews

While a card is armed, the tile under the cursor is outlined on the grid and a ghost of the
placement is drawn on the **tile centre**: swarms show the whole formation, the ghost is
half-transparent and tinted the placing team's colour, and spells draw their damage radius.
Legal tiles highlight green, illegal red.

The **Firebolt** is the exception: it locks onto an enemy **troop** under the cursor, rings it instead
of outlining a tile, and both its preview and its cast follow the troop's live position — so it keeps
tracking a moving target and lands on it, not on the ground under it.

### Towers

Towers fire an **aimed single-target bolt** — no splash, so a stacked pair only loses one body per shot.

### Boomerang rules

* Outbound it strikes **only the unit (or tower) it was aimed at** — one hit per throw, even against a
  fast target, and towers are fair game.
* On the way home it can still clip **anything closer than that target**, once each.
* It travels at 2 tiles/s, so a long throw is a slow, readable commitment.

## The bots

Player 2 is bot-controlled by default; **B** toggles it, and a bot's "thinking" (the card it is
about to play, plus a target ring) is only drawn while **both hands are visible** (Tab).

* `scripts/bot.gd` — **v1**, the flat utility scorer. The baseline the harness measures against.
* `scripts/bot2.gd` — **v2**, perception → state → scored play, all card knowledge in roles.
* `scripts/bot_matrix.gd` — card roles + the answers table.
* `scripts/bot_sim.gd` — the headless A/B harness.

### v1 (baseline)

~2 Hz decision tick plus a 0.55 s telegraph. Candidates are every affordable card × a jittered set
of anchor tiles (near enemies, near enemy towers, our lane openings, our towers, the band). One flat
score: gold pressure + enemy threat within 4 tiles + progress toward the nearest enemy tower + spell
damage fraction + a band bonus − a cost penalty. Top 3 go through a seeded softmax.

### v2

It reads the board first, then picks a state:

| state | when | what it does |
| --- | --- | --- |
| **DEFEND** | enemy units threatening one of my towers past a pressure threshold | plays the best *answer* to that cluster, lands it beside the cluster, no softmax — a tower is at stake |
| **COUNTER** | my troops are alive on their half | supports the survivors from behind |
| **ATTACK** | board is quiet and gold ≥ 6 | pushes the weakest non-crown tower: tank first, ranged/splash once something is walking |
| **HOLD** | none of the above | spends nothing rather than feeding |

"How good is this card here" comes from the **role matrix**, never from card names — decks shuffle, so
the bot reasons about the hand it actually holds. Roles are derived from card data: `stationary` →
building, `swarm_offsets` ≥ 3 → swarm, `flying_unit` → air, `reach` ≥ 1.8 → ranged, `hp` ≥ 150 →
tank, `type` = spell → spell. A new card needs tags, not a new row:

| answer ↓ / threat → | swarm | tank | ranged | melee | building | air |
| --- | --- | --- | --- | --- | --- | --- |
| air | | | | 2.0 | 2.5 | |
| melee | | 1.6 | 2.0 | | 1.0 | |
| swarm | | 2.0 | 1.2 | | 0.8 | |
| splash | 2.6 | | 1.0 | | 2.0 | |
| ranged | | | | | 0.6 | 1.5 |
| spell | 2.2 | | 1.0 | | 1.2 | |
| tank | 0.8 | | 1.2 | | | |

A card that cannot hit air scores nothing against a flyer (except spells), and a defensive play that
lands more than ~3.4 tiles from the danger is refused outright.

### Measuring it: the A/B harness

```
godot --headless --path . --fixed-fps 60 -- --botsim=<seed>      # v2 vs v1 (side flips with seed parity)
godot --headless --path . --fixed-fps 60 -- --botsim=<100+seed>  # control: v1 vs v1
```

One line per match, ~20 s of wall time for 150 s of game:

```
BOTSIM result seed=0 v2=0 winner=-1 time=150.0 hp0=331 hp1=363 tow0=3 tow1=2 plays0=18 plays1=16 gold0=51 gold1=47
```

Decks are shuffled from the seed, the two hero abilities are handed out evenly across seeds, the v2
side flips with parity so lane bias cancels, and a match ends exactly like a real one: a commander
tower falls, or the 150 s clock runs out and the tower HP is summed. Same seed = same match, byte for
byte.

**Last measured at 0.3.9** — the card set, abilities and match rules have all changed since, so
re-run the baseline before trusting these numbers. 8 seeds, 4 per side: v2 went **5 wins, 3 losses** and
averaged **+129 tower HP**. A v1-vs-v1 control over 6 seeds shows the weaker side of the board is
worth ±138 HP on its own, so the side-corrected gain is ≈ +130 HP — smaller than the **+363 HP / 3-0**
it scored before the clock rules landed, because overtime's double gold makes the last minute a
scramble where card-count and tempo matter less.

An "always spend on a quiet board" tempo bonus was also tried: it made v2 push into nothing and fall
to 2W-2L / **−26 HP** average, so it was reverted. The remaining known gaps are the same as v1's,
in priority order: the hero ability still fires whenever gold ≥ 5 instead of when it will connect,
no tracking of the opponent's gold, spells valued only for damage, no retreating, and lane control
is still a flat bonus rather than a plan.

## Sound

`scripts/sfx.gd` (`DDSfx`) owns the card audio. The files live in `SFX/` and are
Pixabay recordings, credited in their own filenames.

* **Dealing the opening hand** — `freesound_community opening hand.mp3` is one take
  containing **eight** card draws. The three card deal plays a **random window of three
  draws** out of those eight (`slice = length / 8`, start picked per deal), so the
  opening never sounds the same twice.
* **Placing a card** — `oxidvideos-place cardmp3.mp3`, fired from `deploy()` for
  every successful placement (troops, buildings and spells alike).

Both run through six pooled `AudioStreamPlayer` voices at −6 dB, so quick plays
overlap instead of cutting each other off.

* **Match music**: once the three-card deal has played, one song from
  `musictoreplace/` (picked at random each fight) loops at −12 dB for the rest of
  the match (every audio file in `DDSfx.MUSIC_DIR`, read when the song is picked, so adding or removing a file
  needs no code change; `music_files()`, `start_music()`). These are placeholders, and
  there is no music when running headless.
* **Volume**: a slider in the top-left corner of the match sets the Master bus
  (music and sounds together, squared so mid-slider sounds like half). It is saved
  to `user://settings.cfg` and carries over between fights and plays
  (`DDSfx.get_volume()` / `set_volume()`).

## Verification hooks

`dev_capture.gd` is only attached when a matching user argument is passed, so it
never ships in normal play:

```
godot --path . -- --demo --shots=<abs dir>          # bot plays both hands, dumps frames
godot --headless --path . -- --scenario=checks --log  # idol boulder + phase 2 numbers
godot --path . -- --scenario=click --log              # simulated mouse: card -> board -> spell
godot --path . -- --scenario=kit --shots=<abs dir>    # scripted visual kit
godot --path . -- --scenario=win --shots=<abs dir>    # match-over screen
```

Bot A/B harness — one headless match per run, deterministic for a seed:

```
godot --headless --path . --fixed-fps 60 -- --botsim=<seed>      # v2 vs v1, sides alternate
godot --headless --path . --fixed-fps 60 -- --botsim=<100+seed>  # control: v1 vs v1
```

Animation captures: `--scenario=pennygif` renders Penny and a passive knight into a
transparent SubViewport and dumps 72 raw RGBA frames; `node docs/make_gif.mjs
<frames> docs/penny.gif` turns them into the transparent GIF in `docs/` (hand-rolled
encoder — this machine has no ffmpeg, ImageMagick or Pillow).

**What counts as verification here**, cheapest first: an eval assertion for
behaviour (rects, ranges, cooldowns, states); the seeded sim line for a refactor
(run before and after and compare bytes); a *single full-resolution* screenshot for
rendering-only questions. Art and game feel cannot be verified from inside the
engine — those go to the human.

> Adding a card: [`NOTES.md` §2](NOTES.md) has the checklist (data, art in two
> dispatch tables, attack name, optional behaviour hook, README row).
