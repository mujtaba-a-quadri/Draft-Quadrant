# Deep Draft — working notes (handoff at **0.4.2**)

Godot **4.7.2**, project `C:\Users\Arthur\Documents\Cooler\my games\Deep Draft`.
Read this plus `README.md` before touching anything. The README is the *product*
reference (rules, cards, numbers); this file is the *working* reference (where code
lives, how to verify, what is half-done and why).

State at handoff: 38 cards (36 dealt), a three-phase clock (single, double,
sudden death),
commander-tower wins, threat-driven bot with a measurement harness, arena split
into rules / geometry / painting. Everything below was verified; nothing is
half-finished in the tree.

---

## 1. Where code lives

| file | lines | owns |
| --- | --- | --- |
| `arena.gd` | 1652 | the scene: board state, towers, gold, hands/queues/charges, deploy + staging rules, match clock + win conditions, hero abilities, effects spawners, input |
| `arena_draw.gd` | 282 | **all** arena painting (`DDArenaDraw`): board, deploy hint, hover box, HUD, result overlay |
| `board.gd` | 98 | `DDBoard`: grid constants, tile ⇄ screen maths, footprints. Pure statics |
| `unit.gd` | 1009 | troop AI + every per-card behaviour (see §5) |
| `card_db.gd` | 365 | the single balance surface: all card data + `ORDER` (deck) |
| `projectile.gd` | 246 | bolts/darts/pellets, payloads: `burn`, `stun`, `knock`, `first_hit` |
| `art.gd` | 738 | procedural outlined art; `creature()` for units, `icon()` for previews/cards |
| `card_face.gd` | 660 | `DDCardFace` — the trading-card face (hand, next slot, deck grid, reward screen), its attribute icons, `ATTACK_NAMES`, multi-hit `ATTACKS` |
| `hand_panel.gd` / `hand_card.gd` | 509 / 351 | per-player hand; `DDHandCard` owns a card's rect, hover, drag, fly-back tween |
| `card_grid.gd` | 300 | `DDCardGrid` — reusable filtered, smooth-scrolling card grid (debug overlay; the title screen's collection with `full` faces and no `backing`). Cards draw on a clipped `List` child so they slide under the filter bar |
| `bot.gd` / `bot2.gd` | 295 / 304 | v1 flat utility scorer (baseline) / v2 perception+states |
| `bot_matrix.gd` | 61 | card roles (from card data) + the answers table |
| `bot_sim.gd` | 93 | headless A/B harness |
| `ferry.gd` | 291 | the Shelled Nessie's back (no class_name, `unit.ferry`): boarding, the jump, the flipper swap, damage hand-over, the hop ashore |
| `tentacle.gd` / `shiesty.gd` | 104 / 155 | the two hero abilities |
| `control_layer.gd` / `deploy_preview.gd` | 36 / 40 | cached lane-control tint, deploy ghost |
| `dev_capture.gd` | 1152 | dev-only scenarios (**never loaded unless a flag is passed**) |

`*_mock.gd` files are art/layout preview scenes, not game code.

`arena.gd` already delegates: geometry → `board.gd`, painting → `arena_draw.gd`.
Its remaining blocks are: teams/colours (~210-520), clock (~527), control (~734),
targeting API (~862), spawns (~1054), hero abilities (~1190), card play / deploy
(~1390), input, and thin render delegates. **`unit.gd` (1009) is the next
extraction candidate.**

---

## 2. Adding a card — the checklist

1. **`card_db.gd`**: entry in `CARDS` + push the kind onto `ORDER` (the deck) if it
   should be dealt. `all_kinds()` = `ORDER + ["pen"]` feeds the debug overlay.
2. **`art.gd`**: a pen in a new `_thing(ci, r, t, facing)` **and both dispatch tables** —
   `creature()` (board + card art) and `icon()` (deploy preview). Missing `icon` draws a
   magenta circle.
3. **`card_face.gd`**: add the attack name to `ATTACK_NAMES`.
4. **Behaviour** (only if it is not a plain melee/ranged unit): a data block in
   `card_db.gd` read in `unit.setup()` and a branch in `_attack()` or
   `_physics_process()`. Existing hooks:
   `boomerang` (Fu), `roll` (Slate), `curl` (hedgehog), `guard` (Obsidian Whelp: shares `curled`, opens on
   `guard_calm`), `becomes` (the card that takes this one's hand slot when played,
   the played one leaving the deck: Obsidian ↔ Magma, both ways), `gives` (the
   same, but the played card still cycles to the deck: Penny → Pen), `spent`
   (played once, never cycles back: Pen), `draws` (that many `draw_card()` calls
   right after the play, leaving `draw_timer` alone: Hero, Hot Chicken, Snowman;
   the card face hangs a "+N" card-back under the cost, `DDCardFace._draw_badge`,
   tooltip id "draw"; the drawn card goes through `note_arrival(..., face_down)`
   and `DDHandCard.fly_in_from` flies it in face down, `land_flash` on landing;
   `--scenario=drawfx`),
   all handled in `arena.deploy()`; `ritual.first` (the Nekomancer's first ritual,
   seconds after the play) and `ritual.ahead` (tiles both pentagrams are pushed
   forward; `--scenario=tweaks` checks it, the draws and the Wolf
   Pack's steady bite); `staff` (Wu Cheng'en: `_tick_staff`, staff
   draw-out, poke / sweep combo, rage on `take_damage`), `beam` (Nekomancer: the
   plain hit, drawn as a beam), `ritual` (Nekomancer: `_tick_ritual` spawns
   `pentagram.gd` nodes that raise the unit themselves), `partner` (a pair card:
   `arena.spawn_troop` lands the partner `partner_gap` tiles across the lane;
   card face shows both HPs, `DDArt.gil_pair` draws both; with `partner_behind`
   the partner lands that many tiles behind instead, and the two get `mate`
   references: the Mated Mantises), `devour` (the female mantis: `_mate_ready_to_eat`
   / `_start_devour` / `_tick_devour` / `_eat_mate`; he is `held` + `invincible`
   while she is in the air, `lose_head()` unregisters him and keeps him drawn as
   a corpse for `corpse_time`; her `hp` may exceed `max_hp` (overheal, drawn past
   the bar's end), her rage reuses Wu's `rage_t` with `rage_regen` 0 (the rage
   tick only clamps to max_hp when it regens), `_attack_mantis` picks claws or
   scythe; `--scenario=mantis`), `whip` (Gilgamesh: the
   plain hit, drawn as a snake lash), `spear` (Enkidu: `_try_throw` / `_spear_back`
   swap dmg, reach, interval and `hits_air` while the spear is away), `frog` (Poison
   Dart Frog: `_tick_frog` hops instead of `_move`, `_frog_prey` / `_tick_frog_leap` /
   `_frog_burst`; no `_attack` at all), `shield` + `dagger` (Phalanx: the shield's
   own HP and raise/lower in `_physics_process` and `take_damage`, slower `_move`,
   `_attack_spartan` for poke / stab), `pack` (Wolf Pack: `arena.spawn_troop` gives
   every wolf one shared dictionary; the first living wolf runs `_tick_pack` —
   prey, arrival, ring spin, turn clock — and each runs `_tick_wolf`; no
   `_attack`), `summon.quiet` (no screen shake per spawn: the Ant Hill),
   `ram` + `wool` (Goat Rider: `_attack` swaps in the ram's damage on the first
   hit per target, `rammed` keyed by instance id; `take_damage` calls
   `_wool_hit`, which shoves a melee attacker whose blow came from its own body;
   `--scenario=goat`, `--scenario=goatart`),
   `charge` (Valkyrie: `_tick_charge` after `_move` counts unbroken movement,
   then doubles `speed` and lances each enemy ground troop ahead once per
   charge (`lanced`); `_attack` lands `charge.hit` while `charging`;
   `_end_charge` on stopping, stun or shove; `charge_anim` is the picture only;
   `--scenario=valkyrie`, `--scenario=valkart`),
   `recoil` (Pistol Shrimp: a `shoots` card whose `_attack` goes to `_snap`, which
   fires a splash projectile that seeks the target (payload `seek`, no
   `target_node`, so it bursts in `_impact`; a splash with `stun` stuns the whole
   splash), then `apply_impulse` shoves the shrimp back along target → shrimp,
   cut short by `_recoil_room` at water, buildings and the board's edge;
   `snap_t` is the picture only),
   `gulp` (Ammit: in `_attack`'s melee path, `_can_gulp` (a non-building,
   non-flying, non-invincible `DDUnit` under `below` HP) sends the hit to
   `_gulp`, which makes the victim `held` + `invincible` + `untargetable` +
   `swallowed` (left out of `arena.separate_units`) and starts `gulp_s`.
   `_tick_gulp` runs before stuns and shoves (she is busy for `time` s), flies
   the victim from where it was bitten to `DDArt.ammit_mouth` in the landing
   pose, `height` tiles up, setting its node `rotation` / `scale`; at
   `GULP_LAND` `_swallow` zeroes its HP and calls its `_die()` at her spot, so
   shields, curls, guards and Armor do nothing. `_gulp_pose` maps the
   fraction to her picture (gape, frill, sit, tilt, with `_gulp_toss` the head
   whip as she lets go; `DDArt._ammit_local` is
   the one pose transform for both drawing and the mouth). Her `_die` calls
   `_drop_gulp`, which puts the victim back where it was bitten, unhurt),
   `spray` (Bombardier Beetle: `_tick_spray` owns its tick after targeting,
   phases walk / aim / spray / rest on `spray_phase`, `spray_pose` the
   abdomen; `_spray_pulse` hits the cone every `interval` s, the cone's
   length measured edge to edge like reach; the push back goes through
   `_recoil_room`; a stun drops it to phase 0; `_draw_spray` from
   `DDArt.bombardier_nozzle`),
   `recoil.seek` false + payload `arc` (Culverin Goblin: the shrimp's
   `_snap` path without the seek, so the ball lands where it was aimed;
   `projectile.arc_tiles` lifts the drawn ball over a shadow, picture only),
   `tumble` + `deploy_back` (Holy-Moly Roly-Poly: a `spell` card that lands a
   troop; `DDCard.lands_troop` / `casts_like_spell` (bots, roles, the deploy
   hint and `arena.can_deploy` treat it as the troop; `can_deploy` checks
   `_troop_ground` on the tile `deploy_back` rows nearer the enemy);
   `spawn_troop` gives it a DDUnit with no drop. `_start_tumble` /
   `_tick_tumble` / `_tumble_hits` / `_end_tumble`: `tumbling` owns the tick
   (no stun, shove or target), forward is one row nearer the enemy in the
   board's own screen space (the board is landscape), untargetable +
   `splashable`, out of `separate_units`; again once at `again_at` HP from
   `apply_damage`. `curl_pose` / `tumble_spin` are picture only;
   `tests/test_rolypoly.gd`. `unit.hp_mark()` puts a tick on the HP bar as
   Wu's rage mark: dragon, alchemist, Roly-Poly),
   `cloak` (Bugssassin: lands `cloaked`, which is `untargetable` (out of the
   enemy lists, so nothing picks him), but area effects read
   `arena.area_victims` / `area_units` (the enemy lists plus cloaked foes), so
   spells, splash, sweeps, cones and bursts still hit him, and `aim_lock` /
   the spell's `_locked_target` let a Firebolt lock on; `_tick_cloak` (always-run timers) keeps it set and counts
   `cloak_idle` since the last strike (`_mark_attack` zeroes it) to
   `recloak`; `_tick_assassin` in the card chain walks him round to
   `_facing_of(target)`'s back (by the side when in front) and `_ambush`
   strikes from past 110 degrees for dmg x `first_mult`, then uncloaks; seen,
   the plain `_attack`. `can_board` refuses him. `cloak_fade` / `ambush_t` and
   `modulate.a` (ghost for your side, shimmer for the enemy's) are picture
   only; `tests/test_bugssassin.gd`),
   `thorns` (Hallucigenia: `_thorns_hit` from `apply_damage`, the wool's melee
   rule (the attacker's own body, reach under `melee`), pricks back `dmg` through
   `_as_upgraded` under `arena.damage_guard` and then stuns `stun` s; its tickle
   is the plain melee hit. `stand_pose` (rearing at the building) and `prick_t`
   are picture only; `DDArt.hallucigenia` picks the stepping legs from a
   `RandomNumberGenerator` seeded by the unit and the step, never combat dice;
   `tests/test_hallucigenia.gd`),
   `punch` (Mantis Shrimp: `_attack_punch`, the first call in reach sets
   `punch_charging` and `atk_cd = charge`, the next lands; leaving reach
   clears the charge (the APPROACH branch), so does a stun; the stun is set
   after `apply_impulse`, which clears stuns),
   a flat damage figure in a card block is not raised by an upgrade by itself
   (`apply_upgrade` only raises hp, dmg and burn): pass it through
   `unit._as_upgraded` as the Valkyrie's `hit` and `lance` and every other
   second attack in a card's rows are, and list it in `tests/test_upgrades.gd`
   (which fails on a row it does not know),
   `charge` without a `lance` + `hit_mult` / `grace` / `breach`, `stays_afloat`,
   `slips` (Dolphin, see §17; Nessie stays afloat too),
   `ride` (Shelled Nessie: `scripts/ferry.gd`, see §16; `beam_color` is a
   `beam` card's own colour in place of the team's),
   `trail` (ants: the old grave / lane-reversal rule is gone. Ants are
   `buildings_only`; `_die` marks the killer (`last_attacker`, never a
   tower) in `arena.ant_marks` until frame + `mark_time` s, and
   `_ant_marked_foe()` picks the closest marked killer within `aggro`, keeping
   one it already chases even out of sight until the mark ends;
   `--scenario=antaggro`),
   `chicken` + `kamikaze` (Hot Chicken,
   two phases), `spread` (Primal Aphid), `dodge` (Penny), `summon` (warren),
   `death_aoe` (snowman), `drake` (Azure Drake: `unit._tick_drake` owns its
   targeting in every phase, `drake_phase` FLY / HOVER / DIVE / LAND / GROUND;
   `_drake_prey` (nearest enemy troop in aggro, air too), `_drake_fire` (a homing
   "drakefire" projectile, damage scaled with an upgraded dmg), `_drake_land`
   (2x hit, `flying` false, `roster_ver += 1`, `hits_air` from
   `ground_hits_air`); `drake_tuck` / `breath_t` and the LAND lift are picture
   only, `DDArt.drake`; `tests/test_drake.gd`), `swarm_kinds` (a mixed formation: one card kind per
   `swarm_offsets` slot, read by `arena.spawn_troop`, the card art and the deploy
   preview; the card face shows each kind's HP, "18+12 ×2". The Rodent Gang:
   tokens `rat` / `mouse`, not in `ORDER`; `tests/test_rodents.gd`), `arrive_lock` (seconds a card swapped into the hand by
   `becomes` / `gives` cannot be played: both whelps, 3 s; `arena.card_lock` by
   id in physics frames, enforced in `deploy()` and `try_deploy_at()`, skipped
   by both bots, drawn by `DDHandCard._draw_lock`; `--scenario=lockbridge`), a **moving building** (the Ballista: `type` "building"
   with `stationary` false, so `is_building()` is true but it walks the
   generic path; `building_at()` only counts stationary units, so it blocks no
   tile; `card_face._info_text` reads its speed; `DDArt.ballista` lifts the back
   while `moved_this_frame`; `--scenario=ballista`), `no_presence` (sets `DDUnit.gives_presence` false, which
   `arena._tick_control` / `_rebuild_control` already skip: Rat Skeletons,
   Meerkats, ants; `--scenario=nopres`), `targets_weakest`, `troops_only`, `flying_unit`, `hits_air`,
   `stationary`, `lifetime`, `shoots` + `payload`, `greatsword` (Laniakea: owns its
   own targeting in `_tick_greatsword`, cleave + leap/slam), `needle` (Femme Fatale:
   `_tick_needle`, wind-up dash + three hit combo), `gravity` + `kick` (Wìkobòzowin:
   `_tick_gravity` winds up for `windup` s at the nearest enemy troop min - max
   tiles off, then `_gravity_pulse` drags it and everything `_pullable` in the
   cone toward the moose with `apply_impulse`, never past its body, never a giant
   or building; a stun or shove in the wind-up cancels it. `_kick_check` (from
   `take_damage`) marks a melee attacker more than 110° behind the moose's own
   target, and `_tick_kick` kicks it out of turn: damage, shove, then stun, in
   that order because `apply_impulse` clears stuns. Picture: `DDArt.moose`
   poses, `_draw_gravity` in board space).
5. **Projectile** visuals live in `projectile._draw()` keyed by `kind`; effects that
   hit on impact read the payload dictionary.
6. **Bot roles are automatic** — `DDBotMatrix.roles_of()` derives them from card data.
   Only touch `bot_matrix.ANSWER` if the new card genuinely counters a role.
7. **`README.md`**: a row in the card table, and bump the deck-count line.

**Decks may contain duplicates.** Every copy has an id: `arena.hand_ids` /
`queue_ids` run parallel to `hands` / `queues` (which stay lists of kinds, so
bots and "what card is this" code are untouched). Hand nodes bind by id, the
held card is `arena.selection_id()`, Firebolt charges are keyed by id, a played
card cycles back as the same id, and a `becomes` / `gives` card (Pen, either
whelp) is a new id. `--scenario=cardcycle` checks the Penny / Pen / whelp hand
and deck, the draft pool and Esc pause. Anything that rewrites a hand or deck wholesale gets fresh ids from
`_sync_ids()`; code that moves single cards must move the id with the kind.
`arena.deck_lists[p]` sets a deck (empty = one of each in `ORDER`, currently 57).
Opening hand `OPENING_HAND` 3, `HAND_MAX` 6 (per team `arena.hand_cap(team)`:
plus every relic's `hand_bonus`, the Bottomless Satchel's 1; the hand panel pools
`HAND_MAX + 6` card nodes). Draws every `DRAW_INTERVAL` 12 s, and every gold spent
takes `DRAW_PER_GOLD` 1 s off the wait (`spend_gold_draw()`; overflow carries) —
except a `draws` card, whose gold pulls nothing: its one drawn card is all it gives.
Debug keys 1-3 (Tab view) give 2 gold and a card. Scenario:
`--scenario=dupes --bots=off`.

---

## 3. Making the bot better

**What exists.** `bot2.gd` reads the board (per-unit threat weight, per-tower
pressure, my own push value, weakest non-crown tower) → picks a state
(DEFEND / COUNTER / ATTACK / HOLD) → scores (card × anchor) with the role matrix →
one softmax pick (no dice when defending) → 0.55 s telegraph → deploy.
`bot.gd` (v1) is kept deliberately as the baseline for A/B runs.

**Measure before changing anything.** The harness is the whole point:

```
godot --headless --path . --fixed-fps 60 -- --botsim=<seed>      # v2 vs v1 (side flips by parity)
godot --headless --path . --fixed-fps 60 -- --botsim=<100+seed>  # control: v1 vs v1
godot --headless --path . --fixed-fps 60 -- --botsim3=<seed>     # v3 vs v1
godot --headless --path . --fixed-fps 60 -- --botsim3v2=<seed>   # v3 vs v2
```

One line per match, ~3-4 s wall for 150 s of game (the sim runs flat out and
draws nothing; `--render` to watch it, ~20-30 s), **byte-identical for a given
seed** (verified 3×, and across the MatchSim refactor on 80 lines). Decks are seeded, abilities handed out evenly, sides alternate.
Score by remaining tower HP + who won, not by vibes. Last full measurement was
8 seeds at **5W-3L, +129 HP**; the card set and rules have changed since, so
**re-run the baseline before trusting that number.**

**Levers, in the order I would pull them:**

1. **The hero ability trigger is still dumb** — `DDBot._physics_process` fires it at
   gold ≥ 5 whenever valid. It should fire when the *payload pays*: tentacle when the
   burst finishes the target or the side can kill inside the hold (the logic exists in
   `_wants_tentacle`/`_wants_shiesty` — verify it is actually gating in a live run).
2. **The bot never closes matches** — most seeds hit the timer. It lacks a
   "kill the commander tower" plan and does not convert an HP lead into pressure.
3. **Matrix weights are hand-set**, never tuned. 15 numbers; a small coordinate
   descent over `ANSWER` using the harness is cheap and safe.
4. **No opponent-gold tracking, no card-count reading** — it cannot know when the
   enemy is over-committed.
5. **Side asymmetry — partly explained (2026-11-16).** Until then every `--botsim`
   run had an **extra, uncounted v1 bot on team 1**: the arena's own `_ready`
   builds the default bot (`bot_players` starts `[false, true]`), and the
   harness's second `_setup_bots()` dropped it from `bots` without freeing it.
   So v2-on-team-1 seeds were really v2 + v1, and team 1's `plays` showed only
   one of its two bots (v2 often read 0). `_setup_bots` now frees what it
   replaces, and play counts come out even (~21–27 a side). **Every BOTSIM number
   recorded before this fix — including the 5W-3L above — is contaminated; re-run
   baselines.** First controls after the fix (v1 vs v1, seeds 101–102) both went
   to team 0, so check with more seeds whether a real side bias remains.

**Tuning discipline.** Change one thing, run the same seeds, compare the result
lines. The one time this was skipped the bot got *worse* (a tempo bonus: 2W-2L,
−26 HP) and the revert was only possible because the numbers existed.

---

## 4. Verification protocol

1. **Behaviour → eval assertion.** Numbers, states, timings. Never a screenshot to
   confirm something a number can prove.
2. **Refactor / parity → seeded sim line**, before and after, compared byte for byte.
3. **Rendering only → one picture at full resolution.** Read the viewport, save the
   PNG, crop at coordinates computed from the constants. The 640×400 preview is too
   small to judge anything and cropping it by eye has already cost a whole debugging
   detour.
4. **Art and feel → the user.** Say so instead of faking confidence.

Useful flags: `--bots=both|off`, `--ability=tentacle|shiesty`, `--colors=#hex,#hex`,
`--botsim=<seed>`, `--scenario=checks|click|kit|win|...` (see `dev_capture.gd`),
`--demo --shots=<dir>`.

---

## 5. Gotchas that cost real time

* **`game_eval` bodies must be one line** with `;` separators. Multi-line fails to
  compile. Inline `for` loops silently execute **one** iteration — use `.map()`,
  `.filter()`, `.count()` or separate statements instead.
* Evals that `await` longer than **8 s** abort (**EVAL_HUNG**), and a failed eval can
  park the game in a debugger "break": call `project_manage(op="stop")` and relaunch.
* A **new `class_name` file needs an editor filesystem scan** before a headless run
  can resolve it (`filesystem_manage(op="scan")`), or the run dies with
  "Identifier not declared".
* The editor's **Errors buffer is a ring, not a per-run log** — old entries look
  current. A live run that boots clean is the proof.
* **The user edits files live.** "file changed since it was read" means re-read, not
  corruption. Never rewrite a whole file from memory.
* The **game window can be resized** (1600×1000 ↔ 2112×1320). All screen maths in
  code is in the 1600×1000 canvas; screenshots are the window size.
* **Never `queue_redraw()` from `_physics_process` on anything numerous.** A
  redraw queued in a physics tick runs that tick, so when a slow frame makes Godot
  run several ticks to catch up, every unit drew several times in one frame and
  the next frame was slower still: about 60 units fell to 7.5 fps. Units and
  projectiles now set `_redraw_due` in the tick and redraw once in `_process`;
  past 50 units on the board each unit redraws its pose every second frame,
  past 100 every third (`unit.CROWD_STEP`, staggered by instance id).
* **Vector art is the expensive part of a crowd.** Inside Godot a circle costs
  ~8 us, an oval or outlined polygon 10 - 20 us, a 48 segment antialiased arc
  20 us, a plain line 0.4 us, so a unit's art is 150 - 260 us a frame, and one
  draw call a shape. So unit bodies go through `unit._art()`, which draws a pose
  from the shared atlas in `sprite_cache.gd` (the art itself is drawn live until
  the pose is ready). A pose is the art call with the clock rounded to 16 steps
  of a loop (`MOVE_W` per kind while walking, a slow sway otherwise) and every
  other number to 0.125; a motion that does not fit the loop jumps slightly.
  `LIVE_KINDS` (and Ammit mid-gulp) are never cached; a kind whose art takes an
  unbounded value belongs there. Side towers are cached the same way; each
  commander is its own picture redrawn every 4th frame. Auras, bars, statuses
  and weapon effects are still drawn live. A crowd of 40 different units,
  2026-12-21: 3000 draw calls and 18 ms a frame live, about 800 - 1000 and
  3.7 ms cached.
* **Gameplay ticks in `sim_tick(delta)`, never `_physics_process`** (§19). A
  new node with a `_physics_process` that changes the fight runs outside the
  match clock: it misses speed-up, falls out of order and breaks replays. Count
  ticks with `arena.sim_frame` and convert seconds with
  `DDMatchSim.TICKS_PER_SECOND`, never `Engine.get_physics_frames()` or
  `Engine.physics_ticks_per_second` (that one changes with the speed). Anything
  random in combat comes from a seeded `RandomNumberGenerator` in the config.
  A player action that changes the fight goes through a recorded `player_*`
  wrapper in `arena.gd`, or the replay will not have it.
* **Picking a target vs hitting an area.** `enemy_entities` / `enemy_units`
  leave out untargetable bodies (`area_victims` / `area_units` add back the
  `splashable` ones: a cloaked Bugssassin, a rolling Roly-Poly); anything that hits everything in an area
  (a new spell, splash, sweep, cone, burst) must loop `area_victims` /
  `area_units` instead, or a cloaked Bugssassin walks through it.
* **`arena.enemy_entities()` / `enemy_units()` hand out a cached array.** Every
  unit asks every tick, so the list is built once per tick and rebuilt early
  when `arena.roster_ver` goes up. Anything that adds or removes a unit or
  tower, kills one, flips its `team` or its `untargetable` must do
  `roster_ver += 1`, and a caller must never change the returned array in place.
  `separate_units` and the control rebuild read their per-unit data once per
  tick too; both give the same bits as before (bot-sim lines unchanged).

---

## 6. Design intent — do not "fix" these

* **A commander under half HP sleeps** (`DDTower.asleep()`, `SLEEP_AT` 0.5): no
  shots, eyes shut (`DDArt.closed_eye`, pose "asleep" in every commander), z's
  over it. Its ability still works. Only real `DDTower` crowns: the spider and
  the kraken are not commanders.
* **Upgrades:** a card's `"upgrade"` block in `card_db.gd` replaces those fields
  instead of the +25 % (`DDCard.upgraded`, `unit.apply_upgrade`; the card face
  shows `DDCard.upgraded`). Elf Archer+ is reach 6.5 / aggro 7.5 only, on
  purpose. Spells only know the multiplier.

* **Hedgehog has no jab.** Walking to melee reach *is* the cue to ball up; the curl
  burst + shove is its only attack besides thorns. The shove is deliberately clamped
  so nothing leaves quill reach.
* **Firebolt keeps its second charge after a right-click**, and only the second cast
  consumes the card.
* **Penny reaches flyers only by leaping** (`dodge.air_first`, `_tick_penny_air`):
  the nearest flyer in sight outranks any ground target, she never swipes one,
  and leaps from within `jump_reach` 2.5 tiles with `air_leap_cd` 1.4 s between
  leaps. She attacks buildings and towers too (her old `troops_only` is gone).
  `--scenario=pennyair`. A flyer that leaves her sight is swapped for
  `_acquire()`'s pick inside `_tick_penny_air`, never just cleared: the tick
  goes on to `_move` / `_attack`, which need a target (`tests/test_penny.gd`).
* **Pen is used up when played** — Penny stays in the deck and gives a fresh Pen
  each play; Pen itself never enters the deck. The whelps swap in the hand
  forever and never return to the deck either.
* **Hot Chicken pecks first**: three fireballs on one target, *then* the kamikaze ram.
* **The ability card draw is a relic's, and payload-gated**: off by default
  (`arena.ability_draws[team]`, through `arena.ability_payoff()`); when on, tentacle on death, and Shiesty on
  *either* outcome — he pays a card when he gets home **and** when he is caught. Only
  the coin depends on delivery (death hands it back to the enemy).
* **The Obsidian Whelp curls under tower fire.** Any hit (towers included) keeps
  it shut for `calm` s; the hit that curls it lands in full. Towers then
  deprioritise it (`DDTower._acquire` takes any uncurled unit first and re-picks
  every tick while its target is curled; balled-up hedgehogs too), so alone in
  tower range it sits there soaking shots at 20 % and never bites, and with
  company the tower turns on the company. Scenario: `--scenario=towerpick`.
  The melee push is decided by where the hit came from: `from` equal to the
  attacker's own position (a body blow), never a projectile or a tower.
  The Magma Whelp has `dmg` 0: `_attack` lets a shooter with a payload fire anyway.
  Scenario: `--scenario=whelp --log --bots=off`.
* **Wu Cheng'en's rage is once per life** (`rage_used`), triggers from any
  damage that takes him under `rage_hp`, and its regen is fixed at the level his
  banked hits had reached at that moment (`rage_level()`); hits during the rage
  still bank but change nothing. Rage hits count every enemy struck, so a poke
  through three bodies banks three. Regen and the rage clock tick before the
  stun / shove early-outs, so they run through both. The staff stays out within
  `keep_out` tiles past reach because his own poke pushes the target away.
  Scenarios: `--scenario=wu --log --bots=off`, close-up `--scenario=wuart`.
* **The Lich's souls are every unit's, either side.** `unit._die` calls
  `arena.soul_released` for any non-building, and every standing Lich banks its
  full `max_hp` (not the damage that killed it), his own skeletons included.
  On his death `scripts/soul_rite.gd` (no class_name, preloaded by `unit.gd`)
  lays them out: `souls.ring` on the circle, then the pentagram's points and
  lines, capped at `souls.most` (52, the full figure). Souls past the cap are
  lost. The scythe's half damage is measured from his edge to the victim's
  edge, so a big body (a tower) standing in his 3 tile reach usually takes the
  full hit. His skeletons are `raptorbones` (Raptor Skeleton, 20 HP); the
  Nekomancer keeps `ratbones`.
* **Card types (`tribe`) are only words on the label so far.** Human, Elf,
  Reptile (birds too), Divine, Ember (a body of fire or lava; none yet),
  Goblin, Bug, Beast, Dragon, Undead, Aquatic (Pistol and Mantis Shrimp): `DDCard.TRIBES`. Nothing reads them in
  combat or the bot. `type` stays troop / building / spell. Water troops are
  not "Aquatic" by tribe but by the `swims` card flag (§15).
* **A unit falling in is out of the fight.** `unit.dropping` (true from
  `setup()` until `FALL_TIME` into its landing, or at once for a summon set
  down with `deploy_timer = 0` or a skeleton that `rises`) keeps it out of
  `arena.enemy_units` / `enemy_entities` like `untargetable`, so splash misses
  it too; clearing it bumps `roster_ver`. A play on or past the river
  (`arena._forward_play`) gets `unit.set_deploy_time(FORWARD_DEPLOY_DELAY)`
  in `deploy()`; the drop picture runs on `deploy_total`.
* **The Nekomancer's ritual outlives her.** Each pentagram is its own node on
  the arena (`scripts/pentagram.gd`, no class_name, preloaded by `unit.gd`), so
  killing her while it glows does not cancel the rats. The diagonals are the
  team's forward direction, not her facing. A spot off the board or under a
  building is pulled back toward her. Rats raised this way climb out of the
  ground (`rises`) instead of the usual drop. The ritual clock stops while
  she is stunned or shoved. Scenarios: `--scenario=neko --log --bots=off`,
  close-up `--scenario=nekoart`.
* **Enkidu's throw is a scan, not his target.** Any ground troop with its
  centre 3 – 4.5 tiles away takes the spear, whoever he is walking at; flyers,
  buildings and towers never do. Anything already inside 3 tiles (that he can
  hit) means no throw: he fights it hand to hand. The spear returns on a 3.5 s
  clock, not by fetching it, and is thrown again at once if a troop is still in
  the band. Gilgamesh's lash is ground only. The pair are two independent units
  after landing. Scenarios: `--scenario=gil --log --bots=off`, close-up
  `--scenario=gilart`.
* **The dart frog's burst reaches any body the 0.5 tile circle touches**, not
  centres within 0.5: bodies never overlap, so a centre rule would only ever
  poison the one it landed on. It leaps at the nearest ground enemy of any kind
  (troop, building or tower) whose edge is within 2 tiles, follows it in the air,
  and the leap is committed (stuns and shoves wait for the landing). A hop, once
  started, finishes; slow shortens hops. The bot reads it as a 0-damage card.
  Scenarios: `--scenario=frog --bots=off`, close-up `--scenario=frogart`.
* **Shiesty commits to one bridge.** `DDShiesty._pick_bridge()` runs once, on
  landing: it counts enemy `DDUnit`s that could target him (dmg > 0, not
  `buildings_only`, not a kamikaze Alchemist, not an airborne dragon) on each
  half of the board, split between the bridges, and takes the bridge with fewer
  (nearer on a tie). `_route_home` is `arena.route_point` pinned to that
  `bridge_col`. Troops played afterwards do not change it.
  Scenario: `--scenario=shiestylane --log --bots=off`.
* **Shiesty is immune to nothing but tower fire.** He is not a `DDUnit`, so he
  carries his own copies of the troop hooks (`apply_burn`, `slow`, `add_poison`,
  `apply_impulse`, `stunned`) with DDUnit's numbers and tick order: poison and
  shoves run through stuns, burn and slow pause during them. In the air
  (`untargetable`) nothing lands on him. The kraken's burrow grab accepts
  `DDShiesty` as well as `DDUnit`. Anything new that touches troops through a
  `has_method` check reaches him for free; anything that filters on `is DDUnit`
  has to name him too. Scenario: `--scenario=shiestyfx --bots=off`.
* **Towers are only decorative HP sinks** — the commander tower is the only win
  condition besides the clock.
* **The hedgehog never targets air** (`hits_air` stays off) and its curl burst skips
  flyers; it only balls up when a *melee* flyer hits it, and that first hit is not
  reflected. Air is answered with thorns, not with chasing.
* **The dragon is chained by the wings only** and, airborne, does not attack at all:
  it pours a **2 tile, team-coloured** patch of 25-damage-per-second fire on the
  ground beneath it (`_tick_fire_breath` + `_draw_fire_breath` in `unit.gd`). It
  **burns friendly troops too** — that is deliberate — and it flies until the fire
  lands on its target so the tower it is attacking burns. Do not give it back a
  breath burst.
* **Sound**: `SFX/` holds the Pixabay card sounds (credit in the filename). `DDSfx`
  (`scripts/sfx.gd`) is a child of the arena created in `_build_sfx()`; the opening
  deal slices the eight draws in `opening hand` down to a random four, placement
  plays `oxidvideos-place cardmp3.mp3` from `deploy()`. Every later draw, either
  player's (the timer, ability payoffs with the relic), goes through `arena.draw_card()`, which
  calls `DDSfx.take_card()`: one of the three `taking-playing-card` takes at
  random, and draws within 3 physics frames of each other play once. The opening
  hand is sliced straight from the deck in `_build_decks`, never through
  `draw_card()`, so it keeps its own deal sound. Audio is silent under
  `--headless` but the nodes still exist, so bot sims are unaffected. Match music
  (`DDSfx.start_music`, songs in `musictoreplace/`) starts 4 deal slices + 0.3 s
  after `_build_sfx()`; it is skipped entirely when headless, so its random song
  pick never touches a bot sim's global RNG. The volume slider (`arena._build_volume`)
  has `FOCUS_NONE` so it never eats arrow keys or hotkeys; it drives the Master
  bus through `DDSfx.set_volume`, which also writes `user://settings.cfg`.
  Esc pause: `arena.set_paused()` pauses the whole tree and adds
  `pause_menu.gd` (no `class_name`, `PROCESS_MODE_ALWAYS`, its own Esc / Resume /
  volume) on CanvasLayer 60. `arena._ready` always unpauses, because
  `paused` survives `reload_current_scene()`. A scenario that has to act while
  paused sets its own `process_mode` to ALWAYS (`cardcycle` does).
  Hand cards poll the viewport mouse, so a scenario hovers them with
  `viewport.warp_mouse`, not pushed motion events (`--scenario=hovervol`).
* **Burning ground** (`scripts/ground_fire.gd`, no `class_name`, preloaded by
  `arena.gd`): a spell with a `ground_fire` block in `card_db.gd` (the Fireball)
  leaves a patch the size of its splash that adds `burn` to every enemy inside it
  each `every` seconds for `time` seconds. The impact's own burn is not repeated
  at t = 0, so the Fireball's 4.2 s patch gives four extra doses of 10.
* **Penny's leap is a grab, not a shove.** She always travels the full
  `jump_reach` (2.5 tiles) and carries the target in front of her the whole way
  (`carrying` / `carry_dir` / `carry_contact` in `_tick_jump`), landing the doubled
  hit when she arrives. The victim is moved to `position + carry_dir * contact`
  each frame, so the pair move as one — do not put the leap back on a live chase of
  the victim's position, which is what once walked a dragon off the board.
* **Two cases get no grab**: a `giant` card (the dragon) or a building — she cannot
  carry those, so she stops on their hitbox and hits there (`_is_giant()`). With no
  target left after the strafe she does not jump at all.
* **Card face** (`DDCardFace.card()`, trading-card style): everything on it is
  read from card data. Attributes come from `traits_of()`; the attack rows come
  from `attacks_of()`, which derives one row from `dmg` / `reach` / `interval`, a
  summon row from `summon`, and Ram + Tomahawk from `ram`. A card with more than
  one hit needs a hand-written entry in `ATTACKS`, and those numbers do not follow
  balance changes. Units drawn inside another card's art (the coin, the badge) go through
  `DDArt.bare`, which drops shape outlines. The summon coin comes from `summon.unit` / `ritual.unit` / `souls.unit`; the
  card-shaped badge in the same spot from `gives` / `becomes` (the coin wins if a
  card ever has both). The
  trim and the middle line are the static vars `trim` / `line`, set from the
  arena's `card_trim` / `card_line` exports (or `--trim=` / `--line=`). Opacity
  goes through `_c()`; any new colour in the face must go through it too, or it
  will not fade with the card.
* **Animation stills/GIFs**: `--scenario=pennygif` (dev_capture) renders a pair into a
  transparent SubViewport at 20 fps and dumps raw RGBA frames to
  `.godot/penny_frames`; `node docs/make_gif.mjs <frames> docs/penny.gif` encodes them.
  The scenario is `--scenario=pairgif --gif-a=<kind> --gif-b=<kind>` — the frame
  dump and the encoder are generic, only the staging code is specific.
  The encoder is hand-written because there is no ffmpeg/ImageMagick/Pillow on this
  machine — do not assume those exist.
* **Laniakea cannot hit a flyer inside 2.5 tiles.** His leap window is 2.5 – 3.5
  tiles (centre to centre) and only opens when no ground body is closer than the
  flyer; a melee flyer that has already reached him is safe from him. The cleave
  never touches air and the slam's strip hits ground and air alike. All his ranges
  live in the `greatsword` block and are centre distances, not the edge-to-edge
  `reach` the other units use (`reach` 1.5 is only there for the card face and
  the bot's melee role). He also leaps at a ground *troop* (never a building or
  tower) in the same window when no flyer is closer and `atk_cd` is 0; with the
  swing on cooldown he walks in instead of standing and waiting.
  Scenario: `--scenario=laniakea --log`.
* **The snowball's size is continuous, its damage is not.** `height_t` grows
  smoothly (drawn size and lane width); roll damage and shove use
  `whole_height()`, so the numbers on the card are still whole tiles.
* **The goblin commander's animations are picture only.** His tower shot is the
  same aimed bolt as every tower's, drawn as his standard (projectile kind
  `spear`); `throw_t` / `toss_t` on `DDTower` are cosmetic clocks. When Shiesty is
  sent, the commander scoops and throws him, but Shiesty's real position stays on
  the old tower-to-tower arc and only his *drawn* position rides the hand
  (`DDShiesty._launch_offset`), so timings and bot sims are unchanged. Eyes stay
  dark until the ability is ready, then light in the team colour, and the
  standard is waved. Scenario: `--scenario=toss --log --shots=<abs dir>`.
* **The opening deal is picture only.** Both hands are dealt instantly; each
  `HandPanel` just holds its cards back (`deal_hidden`) and releases one per beat,
  where a beat is one draw in the deal sound (`DDSfx.slice_seconds`, 0.576 s).
  Own hand right to left out of the NEXT box, opponent top to bottom from above
  the column, both on the same clock. The match clock, gold and bots do not wait
  for it. Scenario: `--scenario=deal --log --shots=<abs dir>`.
* **Femme Fatale never dashes across the river.** The dash only starts when
  `route_point` says the walk to the target is a straight line, so she cannot
  stop in the water. The dash ignores her attack cooldown (the wind-up is the
  cost), a stun or shove cancels it, and her third combo hit pushes *her* back,
  not the target. Ranges are centre distances in the `needle` block, like
  Laniakea's. Scenario: `--scenario=femme --log`.
* **Penny's dash ends in a leap**: after the spin she jumps at the nearest *air*
  unit within 2.5 tiles (else the closest body), lands 2× damage and stays
  untargetable through the whole thing. Both the swipes and the leaping blow do not
  touch buildings.
* **Penny's dodge animation is picture only.** `DDArt.penny(pose, pf)`: 0 trot,
  1 the startled hop back, 2 the arched, stiff-legged sideways run through the
  quarter circle (walked on the ground, tail swapping between a puffed brush held
  up and a hook hanging down), 3 the leap with both forepaws out. Her foreleg band
  is the team colour. The hop height comes from `unit._penny_hop()`, and during the dodge she is *drawn* facing the target
  (so the circle is run sideways) while the real `facing` is untouched. Stills:
  `docs/penny.gif` via `--scenario=pennygif`.

---

## 7. Next steps, in order

1. Add cards (fast now — §2). `ORDER` stays one of each; duplicates go in `deck_lists`.
2. Bot: ability trigger → closing plan → matrix tuning → opponent-gold reading.
3. Extract `unit.gd` (`unit_art`? `abilities`?) the way `board.gd`/`arena_draw.gd` were done.
4. Consider a pixel-probe scenario (`--scenario=pixels`) so rendering checks become
   booleans instead of images in the conversation.
5. Run layer: §8 is the design. Nothing of it is built except the sample map
   printer.

6. Elite encounters: §9 and §10 are built and startable from the debug view.

---

## 9. Elite encounter: the Ballista Matriarch (built)

(Called "spider" in code: `spider.gd`, card key `spider`. In a run the elite
fight draws her or the Kraken from `Run.ELITES` via `Run.encounter_at()`,
seeded by run seed and fight. Her pool and stream give `pool_poison` 5 every
`pool_every` 0.5 s.)

Start it with **Tab, then S** (`arena.start_spider_encounter()`), or
`--scenario=spider --log --bots=off --shots=<abs dir>` for the scripted check.
Both elites restart the three-phase clock with `ELITE_SINGLE` (120 s single,
60 double, 30 sudden death) and set `elite_fight` (`_start_elite_clock()`): a
side-tower lead never ends an elite fight, sudden death is only ended by the
commander or the boss, and sudden death running out is the boss's win.
`--scenario=elitetime` checks it and the tower reach (side 7, crown 8).

* **`scripts/spider.gd` is a tower by duck typing, not a `DDUnit`.** It sits in
  `arena.towers` with `crown = true`, so every existing rule applies unchanged:
  troops target and hit it as a tower, spells use `tower_mult`, killing it ends
  the match, and the clock compares its HP with the player's tower HP. It has
  **no `class_name`** and is loaded with `preload()` in `arena.gd`, so a headless
  run never depends on the editor rescanning global classes (§5).
* **The swap** removes the enemy's towers and troops, empties their hand and
  queue, disables their bot and parks their ability cooldown. Nothing puts them
  back; restart the match to leave the encounter.
* **Numbers live in `card_db.gd`** (`spider` with its `boss` block, `spideregg`,
  `spiderling`), none of them in `ORDER`.
* **Her dice are a seeded `RandomNumberGenerator`** (skitter distance only), so
  the encounter is reproducible like the rest of combat.
* **Eggs and spiderlings are ordinary `DDUnit`s.** The egg is a 2×2 building
  with a card key `hatch`; `DDUnit._die` spawns the hatchlings on any death.
  The spiderling's card key `poison` adds counters on each melee hit.
* **Poison is a counter, not a status** (`DDUnit.poison`, `DDTower.poison`):
  never cleared, never replaced by burn or slow, ticks 2× the counter every 5 s.
  Projectiles carry it as payload key `poison`.
* **Webs and traps are state on the spider** (`webs`, `traps`), drawn by two
  child canvas items (`floor_layer` under the board's units, `sky_layer` above).
  A web tile slows through the normal `slow()`, so it replaces a burn like any
  slow does. A trap **removes** a `DDUnit` without calling `_die`, on purpose.
* **Her cycle** is the state machine in `_tick_skitter`: HOME (a random 3 – 7 s,
  `back_min` / `back_max`, seeded RNG) → ADVANCE (`skitter_time`, 2 – 5 tiles:
  one shorter than it was, so the wide pool, `pool_wide` 1.8 a side and
  `pool_len` 1.8, fits before the river) → FORWARD
  (`cycle` minus that wait; `back_wait` / `stay_time` hold the current values)
  → egg → TO_BRIDGE → BUILD (`build_time`) → GLINT (`glint_time`) → RETREAT,
  walking at `walk_speed`.
* **The poison** (`_start_ooze` / `_tick_ooze` / `in_ooze`): a straight path from
  her mouth (`ooze_from`) to the river's near bank on her lane (`ooze_len`
  tiles); `ooze_dry .. ooze_wet` is the wet stretch, each end moving at
  `seep_speed`. The first `pool_len` tiles are the pool (`_pool_half`), the rest
  two branches (`_branch_off`). Once the wet end reaches the bank the river fills
  from `river_in` (her lane's column) downstream to `_river_end()` at
  `river_speed`; once the path is dry it clears from the top. Only the path
  poisons (`pool_poison` every `pool_every` s); the river tint is a picture.
  Her lane meets the river at the board's middle, so it is the lower half that
  turns.
* **The venom waits for the pool**: while FORWARD, one glob every
  `forward_spit_every` (2 s) at the closest enemy unit once `ooze_wet >=
  pool_len`; the parting glob at the nearest tower or building after GLINT. No
  spit on setting off any more.
* **Traps are built, not timed**: `_head_for_bridge` picks a bridge with no trap
  (none free: straight to GLINT), adds the trap with `build` 0 and walks to a
  spot `build_back` (2.4) + 1 tiles short of the bridge's middle. Traps with
  `build` < 1 never spring. `lay_trap()` (armed at once) is kept for
  `--scenario=spider` only. `DDArt.slingshot_trap` draws all build stages.
* **Eggs hatch by age**: `DDUnit.hatch_count()` = round(`hatch_max` × age /
  lifetime), at least 1. `--scenario=eggs` checks 1 / 4 / 8,
  `--scenario=spidercycle` (add `--shots=` for pictures) logs one full cycle.
* **Poison ticks are halved on buildings and towers** (`DDUnit.POISON_BUILDING`). The projectile carries payload key `seek`
  (its landing point follows that node) and bursts through the normal splash
  path, which now also applies `poison` in the splash.
* **Splash rings** (`arena.spawn_splash_ring`): any projectile splash flashes a
  light circle in the attacker's colour for 12 physics frames. Picture only.
* **She is stretched 1.5× both ways** (`WIDE`, `TALL` in `spider.gd`); the hitbox
  (`radius` on the card) did not change.
* **Design choices that were mine, not specified:** all the numbers; eggs
  hatching on the timer as well as on damage; traps taking giants too (a dragon
  on foot is launched).

---

## 10. Elite encounter: the South Sea Kraken (built)

Start it with **Tab, then K** (`arena.start_kraken_encounter()`), or
`--scenario=kraken --log --bots=off --shots=<abs dir>` for the scripted check.

* **Two scripts, neither with a `class_name`.** `scripts/kraken.gd` (body, phase
  change, every projectile of the fight) preloads `scripts/kraken_arm.gd` (one
  tentacle). Both duck-type towers like the spider (§9).
* **Phase 1 has no crown tower on the enemy side.** The five arms are in
  `arena.towers` (`crown = false`); the body is not, so nothing can target it.
  `crown_tower(1)` / `_king_of(1)` return null until phase 2; every caller
  already handles that. On the clock only the arms' HP counts in phase 1.
* **Phase 2** starts inside the killing blow on the last arm
  (`kraken.on_arm_down` → `_surface`): the body appends itself to `towers` as
  the crown, and each arm is `revive()`d (half `max_hp`, `slow` = 2 on the slam
  interval and the arrow timer). Arms killed again in phase 2 stay down; the
  win is the body.
* **`dead` vs `down` on an arm.** `dead` only means "not targetable now" (sunk,
  or away burrowing); `down` means killed. The phase check reads `down`.
* **An arm's `position` is its body, not its root.** `base` is the fixed tile;
  `offset` leans toward the nearest enemy unit, clamped to `lean` tiles per axis
  (so the body stays in the 3×3 around the root). Ranges are measured from the
  body.
* **Attack priority when idle and off cooldown**: spin (own HP ≤ `spin_hp`, enemy
  inside `spin_radius`) → slam (enemy within `reach`) → arrow (own timer, and
  every enemy *unit* at least `arrow_min` away). The slam hits a rectangle
  around the impact in the aim's frame: `wave_len` ahead and to each side,
  `wave_back` behind.
* **Arrows and orbs are plain dictionaries on the kraken**, not `DDProjectile`s,
  because both need to strike towers as well as units on contact. Arrows never
  turn; the first enemy body within 0.3 tiles of its edge takes it.
* **Burrow reuses `DDTentacle`** (the hero ability) on team 1 with the arena's
  `TENTACLE_*` constants. Its `ability_payoff(1)` draws nothing (no relic, and an empty queue anyway). The
  mark is fixed where the troop stood when the arm went under.
* **Seeded RNG** only for the orb split count and the split's starting angle.
* **Design choices that were mine, not specified:** all the numbers and the
  five root tiles; "low health" for the spin is the tentacle's own HP; the slam
  hits air; revived tentacles need not be killed again; the burrow's mark stays
  on the ground instead of following the troop; the art.

---

## 11. Run layer: the first slice (built)

**The map (2026-11-24) replaced the fixed four-fight `ACT`.** What changed, on
top of the notes below (where they mention fights in order, `ACT`,
`reload_current_scene` between fights, or side towers coming back full, this
paragraph wins):

* `Run.start()` makes the map from the run seed (`_gen_map`): PATHS 6 walks up a
  MAP_W 7 x ROWS 9 grid (no crossing edges), then `_type_rooms` with Slay the
  Spire's weights (`ROOM_WEIGHTS`) and rules (row 0 fights, `TREASURE_ROW` 4,
  `REST_ROW` 8, no elite/rest below `EARLY_ROWS`, no rest on row 7, `NO_REPEAT`
  along a path, siblings differ where possible). Floor 10 is the boss: entering
  it sets `won_run` ("You did it!!").
* Monster rooms draw from `TIERS` by floor (`TIER_TOP` 3 / 6 / 9), elites from
  `ELITES`, both hashed on run seed + room. History entries carry `type`, which
  `battles_before()` counts for the match clock.
* `picking` / `picked_commander`: the map scene asks for the commander
  (`choose_commander`, which swaps the starter relic) and a relic from
  `RELIC_DB.award_pool()` (`choose_relic`). `--ability=` pre-picks the commander.
* Between fights: `report(winner, commander, sides)` heals the side towers
  (`SIDE_REGEN` 0.7 of missing, `SIDE_REBUILT` 0.45 of max if fallen) into
  `side_hp`; the arena applies them after `_build_board_state` (`my_side_towers`).
* Campfire: `rest_heal()` (`REST_HEAL` 0.6 of max) or `rest_upgrade(i)`.
  Upgrades: `Run.deck_up` parallel to `deck` (keep both in step: `take_reward`,
  `take_two`); `arena.deck_upgrades` → `upgraded_ids` (shuffled with the same
  swaps, so the deal is unchanged); `deploy` sets `upgrade_mult` while casting
  (spell.gd, snowball.gd read it) and calls `unit.apply_upgrade` on every body it
  added. `DDCardFace.plus` (set around a draw) adds the "+", the side colour and
  the scaled HP / damage figures.
* The enemy's relics are `Run.enemy_relics()`: `RELIC_DB.starter_for(its
  ability)`, then `floor_number()` relics from the award pool shuffled on
  "erelic:seed:y:x". An elite gets none; `Run.elite_scaling()` (its floor
  number) goes into `arena.puissance[1]` / `armor[1]` instead.
* **Spoils of War** (`Run.reward_paths()`: a won regular fight with a relic or a
  card to offer): the reward screen opens on phase "path". Left, the enemy's
  relics less starters and ones you hold (`enemy_relic_choices`), a click is
  `take_enemy_relic` and the whole reward. Right, the raid: phase "steal" shows
  `enemy_deck_choices()` (each kind once); a click holds a card (`steal_pick`: border
  stays lit, hover no longer moves it, Back becomes Confirm; click it again to let
  go, Esc lets go first), Confirm / Enter is `steal_card` (into `deck`,
  noted in `Run.stolen` and history "stolen"), then phase "pick", the card
  reward as before. `stolen` is reset in `report()`. The periodic relic award
  (every elite, every 2nd regular win) is unchanged and still shows on top.
* Opponent HUD (`arena._draw_opponent_corner`, after `_draw_relics`): view 0
  hides HandPanel 1 and draws their card backs in `OPP_TOP` (minus cards still
  in its `deal_hidden`) with "n / hand_cap" and their relics in `OPP_COLUMN`,
  mirrored; view 1 shows HandPanel 1 there and the relics small in `OPP_TOP`.
  Hover hits are `enemy_relic_hits`; `_draw_relic_tip` takes a `max_x` so the
  top-strip tip stays out from under the column.
* **Card Reward rooms** (2026-12-12) replaced the ? rooms: room type `draft` takes
  `event`'s slot in `ROOM_WEIGHTS` (same key order, so every map is laid out and
  typed exactly as before). `_assign_drafts` gives each one a kind from
  `DRAFT_KINDS` (species / cost / type) on its own hash "draft:seed:y:x", not the
  map rng. The map shows the kind only within `DRAFT_SIGHT` 3 steps
  (`steps_to`, `draft_known`); `seen` keeps it shown once revealed (`_reveal`
  from `start` and `enter`), farther rooms draw a card with "?". In the room
  (`run_map._draw_draft`): `draft_options()` gives 3 tribes / costs / types with
  at least `DRAFT_MIN` 3 cards in `draft_pool()` behind each (relaxed to 1 if
  too few), `draft_choose` sets `draft_pick`, `draft_cards()` deals 3 of it,
  `draft_take` / `draft_skip` finish the room. Keys 1-3 and S. Skipping here
  does not light Fuel for the Fire. Tests: `tests/test_draft_rooms.gd`.
* **Blessing** (2026-12-12) replaced the start relic pick: after the commander,
  `Run.blessing_options()` offers 2 of `BLESSINGS` (hash "bless:seed").
  `choose_blessing` applies relic / upgrade2 / cards2 at once (`blessing_got`,
  shown with Continue -> `finish_blessing`); card_reward and upgrade1 wait for
  `bless_take` / `bless_upgrade` / `bless_skip`. `picking` stays true until
  settled. Map layout: `run_map.row_y` (boss `BOSS_TOP`, `END_GAP` to floor 9
  and from floor 1 down to the blessing node, `ROW_GAP` 82). `draft_known` is
  also true for rows <= `pos.y` and with a `reveal_drafts` relic (the
  Spyglass, `spyglass`, in the award pool). Tests: `tests/test_blessing.gd`.
* `--scenario=run` now ends at the map after fight 1; the map is checked with a
  throwaway `-s` script (300 seeds: zero rule breaks).


`scripts/run_state.gd` is the autoload **`Run`** (project.godot), no
class_name. It holds `deck`, `commander_hp`, `floor_index` into `ACT`, the run's
`ability`, `history`, and `last` (the fight just played). Being an autoload it
survives `reload_current_scene()`, which is how a run moves between fights.

* **Start:** pressing play starts a run (`arena._apply_run()` calls
  `Run.start()` if none is active). `--match` plays one plain match instead; the
  bot sim and dev scenarios (`--botsim=`, `--scenario=`, `--shots=`, `--demo`)
  never start one unless `--run` / `--run=<seed>` is also passed, so they are
  untouched (`--botsim=3` is byte-identical before and after).
* **Card reward** (`scripts/reward_screen.gd`, no class_name, preloaded): after a
  won fight that is not the last, `_match_ended()` puts it on its own CanvasLayer
  (50) and hides the hand panels. Three different cards from `Run.draft_pool()`
  (`DDCard.draft_pool(STARTER_DECK)`: every card in `ORDER` that is not in the
  starter deck, so changing the starter deck changes the pool with it),
  seeded by run seed and fight (`Run.reward_choices()`), drawn with
  `DDCardFace.draw_full` (the trading-card face with the description, text size
  stepping down to fit). Click / 1-3 picks (`Run.take_reward`), Skip / S skips; both then call
  `arena.continue_run()`. It eats the keyboard while up, and `continue_run()`
  refuses while `Run.reward_pending()`, so Enter cannot skip by accident.
  Input waits for the 0.9 s appear delay. The control must be sized with
  `set_anchors_and_offsets_preset`: with anchors alone it was 0 x 0 and got no
  mouse input at all (only the keys worked). Hover grows a card by 6 % and the
  Skip button by 10 %, eased by `lift` / `skip_lift`. Icon tooltips:
  `DDCardFace.hit_log` collects every badge drawn that frame (`TIPS` holds the
  player-facing text, `tip_for()` reads it). `--scenario=rewardui --run=7` drives
  the mouse through hover, tooltip, Skip and a click (`push_input`).
* **Snowball** (`snowball.gd`): bursts after `roll.distance` 8 tiles from its
  landing (it no longer stops at the river) or at the board's back edge. The
  roll's `hit` dictionary keeps it to one strike per enemy; the burst reaches
  from its own size behind to `roll.burst_ahead` 1.5 tiles past its front and
  hits roll victims too. `--scenario=snowroll`.
* **Title screen** (`scenes/title.tscn`, `title_screen.gd`, the main scene):
  graph paper anchored on the screen centre (minor line every `CELL` 25 px, major
  every 5), axes with a tick across them per cell, the quadrant colours of a
  textbook plane. A hovered quadrant (mouse or arrow keys) lerps `lift` 0..1:
  pushed `LIFT_PX` away from the origin, grown `GROW`, shadowed, drawn over the
  axes. Match / Run set `Run.menu_choice` and change scene; Collection opens a
  `DDCardGrid` (now with `cols` / `aspect` vars: 6 columns, 1.4 tall) plus a
  large `draw_full` preview on click; above the cards a RELICS section
  (`DDCardGrid.set_relics`: every relic in `relic_db` order, `RELIC_COLS` 8 to a
  row, medal + name straight on the paper (no tile; the hovered one is outlined),
  "<commander>'s own" under a starter, the text in a box on hover; it scrolls with the cards and the type filters leave it alone; the
  debug shelf passes no relics and has no section); Exit quits. CLI flags in `SKIP_FLAGS` jump
  straight to the arena. Preview: `res://scenes/title_mock.tscn` writes
  `mockups/title/*.png`. Renaming the project (`config/name`) moves `user://`,
  so the saved volume starts fresh once.
* **Shiesty** (`shiesty.gd`, not a DDUnit) takes hp, dmg, interval, radius and
  speed from the "shiesty" card in `setup()`; the values at the top of the file
  are only fallbacks. (It used to hard-code 40 HP and 1.8 tiles/s, so the card
  showed 32 / 2.2 while the game ran 40 / 1.8.) The spider's webs skip water
  (`is_water`), which keeps them off the bridges' outer half tiles;
  `--scenario=shiestyweb`.
* **Bridges** are `BRIDGE_HALF` 1.5 tiles either side of `BRIDGE_COL` (3 wide).
  Tiles stay whole for placing and presence (`is_water` still marks cols bx-2
  and bx+1), but walking and drawing use the true deck: `on_bridge_deck()`,
  `bridge_rect()`, `unit._ground_ok`, the spider's poisoned river. Crossings
  (`route_point`, Shiesty's `_route_home`) run down the deck's middle line
  x = bx (it used to be bx + 0.5) and count anything within `BRIDGE_HALF - 0.3`
  as lined up, so a sideways shove on the deck no longer sends a troop back to
  its bank. This moved every crossing path: bot-sim lines differ from before.
* **Three bridges** (plain matches only): `arena.bridges` is a list of [middle x, half width]; `TWO_BRIDGES` is the old pair, `THREE_BRIDGES` = [2.25, 1.25], [9, 2], [15.75, 1.25]. `_pick_bridges()` picks it after `_apply_run()`: three unless in a run, the bot sim, a scenario/shots/demo; `--bridges=2|3` overrides. Everything reads the list: `is_water` (a tile is dry only when it lies wholly on a deck), `on_bridge_deck`, `bridge_half(bx)` (route tolerance), `nearest_bridge_col` (with three, distance to the deck's edge, so the wide middle one takes cols 5-12), the drawing, Shiesty's `_pick_bridge` (threat counted per bridge), the spider's river gaps and her traps (outer two bridges). `BRIDGE_COL_A/B` and `BRIDGE_HALF` remain for the two-bridge layout. The bots know nothing of lanes beyond `route_point`; they have not been tuned for three. `--scenario=bridges3 --bridges=3`.
* **Lane pocket** (`arena.POCKET`, `pocket_tiles`, `in_pocket()`): rebuilt by
  `_tick_pockets()` only when the set of fallen DDTower side towers changes; the
  taker can deploy there regardless of presence (still subject to the 3.5-tile
  live-tower buffer). `is_water()` (river rows minus bridge decks) is excluded from
  presence, the pocket and all troop/building deploys. `--scenario=pocket` checks
  both lanes, both teams and the river.
* **Setup** (`_apply_run`, in `arena._ready`): `deck_lists = [Run.deck,
  encounter deck]`, a bot on side 1 only, abilities from the run, decks shuffled
  from `Run.deck_seed()` (run seed × fight). After the board is built your
  commander's `hp` is set to `Run.commander_hp`; side towers and the enemy are
  fresh. An `elite` encounter calls `start_spider_encounter` /
  `start_kraken_encounter` deferred.
* **End:** both ways a match ends (`on_tower_destroyed` for a commander,
  `_finish_on_towers` for the clock) call `_match_ended()` once, which reports
  `winner` and your commander's HP (0 if it fell) to `Run.report()`.
* **Result screen** (`arena_draw._result`): VICTORY / RUN OVER / RUN COMPLETE.
  Enter (or Space) calls `arena.continue_run()`: next fight after a win, a new
  run once over. R does nothing mid-run (no replaying a fight) and starts a new
  run once it is over.
* **The match clock** (`arena.Phase`, `_tick_clock`, `setup_clock`,
  `phase_lengths()`): SINGLE `single_len` s (`SINGLE_TIME` 90, +`SINGLE_STEP` 15
  per regular fight before this one in the run, `Run.battles_before()`), DOUBLE
  half that, SUDDEN half again (`SUDDEN_MIN` 30 at least); gold x`PHASE_GOLD`
  1/2/4; `overtime` is true from DOUBLE on (draw cut, half ability cooldowns).
  End of DOUBLE with `towers_lost()` uneven -> `_finish_on_towers()`; level ->
  SUDDEN, where `on_tower_destroyed` ends the match on the next tower. SUDDEN
  running out -> `_finish_on_towers()`: elite = boss wins; run = the player wins
  only with more towers taken; plain = tower HP, then a draw. Each phase is
  announced by `phase_call.gd` (z 6 over troops; it lifts buildings and real
  `DDTower`s to z 7 while it shows, then puts them back). `--scenario=phases`,
  `phaselead`, `phaseelite`. Changing the match length moves every bot-sim line.
* **Placeholder rules, mine:** any lost fight (including a time loss or a draw)
  ends the run. That is not §8's design, where losing activates a relic and you
  are out only when all of them are; when relics exist, `Run.report()` is where a
  loss becomes "lose a relic" instead of "run over". The four `ACT` fights and the
  `STARTER_DECK` (10 plain cards: 3 Militia, Elf Archer, Honeycreepers, Firebolt, Alchemist,
  Hot Chicken, Snowman, and Humbaba as the one win condition; Border Skirmish's bot
  plays basics too) are placeholders for steps 3 and 4.
* The opening deal's sound stopper is a child `Timer` of `DDSfx`, not a
  SceneTree timer: the latter outlived the scene on a quick reload and fired into
  freed nodes.
* **Time-up rule** (`_finish_on_towers`, all matches, not only runs): more
  towers destroyed loses; level, more standing tower HP wins; level, draw. A
  kraken tentacle counts once `down`. Scenario: `--scenario=timeout --bots=off`.
* Scenario: `--scenario=run --run=7 --bots=off` plays a run by script: win with
  the commander cut to 180, the reward screen is up and Enter does not skip it,
  pick a card (deck 10 -> 11); fight 2 opens with the commander still at 180 and
  the side towers full, win, skip the reward; the spider fight starts as the
  elite and is lost, and Enter starts a fresh run.

---

## 8. Run layer design (agreed on paper, not built)

Discussed 2026-11-16. This is design, not code: only `scripts/map_sample.gd`
exists. Numbers are starting points.

### The constraint that shapes it

The game is real time, so decisions outside a match must stay short. A full
Slay the Spire act (7 × 15, every node typed and visible) invites minutes of
route planning at the start; that is the thing to avoid, without falling back to
"only the next few tiles are visible".

### Lobby

* A run is a **lobby**, not floor-by-floor matchmaking. A lobby needs enough
  humans once and bots fill the rest; floor matchmaking needs another human on
  your floor every time you queue, which a small playerbase cannot supply.
* **8 players** (bot fill), so there are seven possible opponents rather than
  three.
* The lobby runs on a **shared clock**: fight, then a 20 – 30 s map phase.
  Players may **plot a route** ahead of time (queue, result screen); when the
  map timer runs out the plotted node is taken.
* **Pairing by map choice**: players who pick the same kind of node fight each
  other, so pathing decides who you meet. Bot fights and fights against a saved
  deck piloted by the bot are mixed in between live ones.
* Fight formats: 1v1, 2v2, fights with a modifier (double gold, extra card
  draw). **Bosses are 1v4 or 1v8** against other players, bot-filled. A player
  joins the many-side through a map tile; the idea is a live tile with a
  countdown that appears when someone is approaching their boss.

### Relics are lives

* Everyone starts with **3 relics**: one unique to their hero, one for passive
  card draw, one for passive gold.
* **Lose a fight** and the winner picks one of your relics. They get a copy
  (if they already hold it, theirs gets stronger). You keep yours and it becomes
  **activated**: stronger, and it can no longer be taken.
* **All of your relics activated = you are out.** So losing makes you stronger,
  three times, and then it kills you.
* Relic state only goes one way: dormant → activated. Nothing ever makes a
  relic weaker.
* **Relics picked up during the run are extra lives**, since each new dormant
  relic is one more that can be taken.
* **The winner chooses one**: steal a relic, or take a **ward**. A ward is a
  token, not tied to a relic, at most one held. When a warded player loses, the
  ward breaks, no relic activates and nothing is stolen. It is the only "heal",
  and it has to be won.
* Card rewards: the winner picks 1 of 3, the loser 1 of 2 (rather than none, so
  the loser's deck still grows).
* **Bonuses add, they do not multiply.** The first sketch was ×1.5 on activation
  and ×1.2 per stolen copy; gold rate is the strongest stat in the arena, so
  stacked multipliers on the gold relic would decide matches before cards do.
  Keep the base draw/gold bonuses small and step them additively.

### Open questions

* **Last one standing, or reach the boss?** PvP is zero-sum: every match
  produces one loss, so an 8-player lobby with 3 lives each loses 4 lives a
  round. If the goal is to reach the boss, lives must come in faster (relic
  pickups, bot-fight nodes) than that drains; if elimination is the point, 3 is
  fine. Not decided.
* How the boss's many-side is rewarded, and what the boss player gets.
* Whether bot-piloted saved decks are good enough to stand in for live
  opponents (the bot's weak spots are in §3).

### The map

* **5 lanes × 9 columns, left to right like the arena, boss after the last
  column.** Small enough to read in seconds: a handful of routes, not dozens.
* Generation is Slay the Spire's, shrunk: **4 path passes**; each pass starts in
  a random lane of column 1 (the first two in different lanes) and steps to the
  same lane or a neighbour in the next column; paths merge but **never cross**;
  unused slots are empty.
* Tile types are rolled from weights and re-rolled until the rules hold:
  column 1 is all 1v1; the last column is all shops; no elite before column 4;
  no elite or shop straight after an elite or shop; no shop in the column before
  the last; **two exits from one node lead to different types**.
* Reveal: the whole shape plus the landmarks (boss, elites, shops) from the
  start; an ordinary fight's format and modifier only one column ahead.
* Sample printer (dev-only, deterministic per seed, tile types shown as die
  faces):

  ```
  godot --headless --path . -s res://scripts/map_sample.gd -- --seeds=1,2,3 --out=<abs file>
  ```

  It writes a file because the console mangles the die glyphs. Types and
  weights (`WEIGHTS` in the script) are placeholders: ⚀ 1v1 35, ⚁ 2v2 20,
  ⚂ modifier fight 15, ⚃ elite 10, ⚄ shop 8, ⚅ event 12. Seed 4:

  ```
          ⚅───⚀───⚂       ⚀───⚃───⚄ ┤
        ╱           ╲   ╱   ╱   ╲   │
      ⚁       ⚄       ⚃───⚁       ⚄ ┤
    ╱       ╱   ╲   ╱           ╱   │─ BOSS
  ⚀       ⚀───⚁───⚁───⚄───⚅───⚁     │
        ╱   ╱   ╲       ╱   ╲       │
  ⚀───⚂───⚂       ⚂───⚁       ⚀───⚄ ┤
    ╱
  ⚀
  ```

## 12. Commanders: Flammenmeister and Man-Mantis (built)

* **Four commanders** in `arena.ABILITIES`; a plain match deals each side a different random one
  (`--ability=` fixes yours); a run picks yours from the pool at start and the enemy's per fight
  (`Run.enemy_ability`, seeded by run and fight). The bot sim still forces Tentacle vs Shiesty, so the
  A/B harness is unchanged. `tower.is_goblin()` is now `== "shiesty"` (it was `!= "tentacle"`).
* **Aimed abilities** (`AIMED_ABILITIES`: `tentacle`, `flame`, `drone`): `use_ability` only arms
  `arena.ability_aim`; the next board click on a valid unit (`ability_target_at`) calls
  `use_ability_on`, which pays and starts the cooldown. Gold and cooldown are not spent on arming.
  Right-click, Esc, picking a card or clicking the button again disarms. The bot skips arming and calls
  `use_ability_on` with `bot._aimed_pick()`. Targets (`ability_can_target`): tentacle and drone take an
  enemy troop only (no building); Flammenmeister any troop, building or `DDTower` (towers get
  `tower.start_regen`). Never Shiesty, tentacles or a boss. Clicking your own commander while
  Flammenmeister is armed warms him instead of disarming.
* **Flammenmeister** (`FLAME_*`): cost 1; friend → `unit.start_regen` (6/s for 4 s, replaces any
  running one); foe → a `firebolt` projectile from his crown tower with 30 burn and `seek`.
* **Man-Mantis** (`DRONE_DPS`, `PARASITE_TIERS`): `unit.infect_drone`; one bite a second from inside
  (attacker null, from its own spot, so it passes a spartan shield like poison). `take_damage` tallies
  bites into `drone_dealt` *before* `hp` drops, so the killing bite counts. Any death through
  `_die` bursts the parasite (`_burst_parasite`); the male mantis's `lose_head` does not go through
  `_die` and so frees no parasite. The parasite tokens `parasite1-4` are not in `ORDER`.
* **Art**: `DDArt.flammenmeister`, `man_mantis` (commander towers, `pose.cast` from
  `tower.play_cast`), `parasite(stage)` worm → Man-Mantis, `drone_bug`, and `flame_tongue`.
* **Check**: `--scenario=commanders --log` (warmth +24, bolt burns, hosts of 15/45/120/200 HP give
  larva/nymph/stalker/monstrosity).

## 13. Per-fight scaling: Puissance and Armor (built, no sources yet)

* `arena.puissance[team]` / `arena.armor[team]`; `add_puissance` / `add_armor`. Reset with the arena
  every fight; `_apply_run` seeds side 0 from `Run.puissance` / `Run.armor` (the relic hook, 0 today).
* **One chokepoint**: every hit goes through `arena.deal_damage(target, amount, from, attacker, dot)`.
  It calls the target's `pre_damage` if it has one (a unit: the ferry hand-off and Food Chain), then
  `arena.scale_hit(amount, own team, dot)`: `amount + puissance[other side] - armor[own side]`, floor 1,
  then the target's `apply_damage(taken, from, attacker, dot, amount)` (unit, tower, Shiesty, tentacle,
  spider, kraken, kraken arm), which keeps its own guards and reactions. `take_damage` on each is a thin
  wrapper onto `deal_damage`. A direct hit always comes from the other side, so no attacker or team needs
  plumbing through projectiles, splashes or spells. In a unit the scaling applies before curl and shield.
* **Damage over time** is a hit with `dot = true`, which `scale_hit` passes untouched; burn, poison and
  drone ticks use `arena.tick_damage(body, amount)`, which sets it. It is data on that one hit, so a death
  blast set off by a tick (snowman) is a new hit and still scales. A new DoT must use `tick_damage` (or
  pass `dot = true`), or it will be scaled.
* **At zero it is a no-op bit for bit** (`scale_hit` returns the amount untouched): botsim seed 3 was
  byte-identical with `scale_hit` bypassed. `bot._dps_of` adds its side's Puissance per hit.
* Debug: Tab view, P / O (+Shift for player 2). Badge: `DDArt.scaling_badges` over the commander.
* Debug relics: Tab view, R (`arena.toggle_relic_shelf`): `relic_shelf`, a second `DDCardGrid` with no
  kinds and every relic (`relics_only()`: no filter buttons, no CARDS heading, `relic_pressed` signal,
  `held_relics` outlined in gold), where the card shelf goes; opening either closes the other. A click is
  `debug_toggle_relic(id)`: taken into `relics[0]` (and `Run.relics` in a run) with `_apply_relic_start`
  run for it, or given back from both (start bonuses already given stay). `--scenario=relicshelf`.
* Not done: sources (power cards, relics, elite ramps), bosses' own badges, damage-number tint.

## 14. Relics and Dominion cards (built)

* `relic_db.gd` (no class_name; preloaded by arena, Run, the reward screen) holds every relic and the
  data its effect reads (see its header). `Run.relics` (starter from `starter_for(ability)` at `Run.start`;
  `--ability=` now fixes a run's commander too) is copied to `arena.relics[0]` in `_apply_run`.
* **Awards**: `Run.report` on a won, non-final fight: an elite always, a regular one on every 2nd regular
  win (`normal_wins`). `_award_relic` picks from `award_pool()` less owned, seeded by run and fight, and
  notes it in `last.relic` for the reward screen.
* **In the fight** (`arena.gd`, relics section): `_apply_relics_start` (Puissance, Armor, commander heal),
  `_relics_card_played` (called from `deploy`, so every cast including each Firebolt charge counts),
  `_tick_relics` (windows pruned every tick, the Hourglass, the Ledger on gross natural income),
  `king_mult` (read by `tower.gd` for the crown's shots). All on `fight_t`, the fight's physics clock.
  `relic_fires` counts firings for tests. Side 1 has no relics yet; the code is per team.
* **Fuel for the Fire**: `Run.fueled` set by `skip_reward` when the relic is held; `reward_choices` then
  offers 4; `take_reward` refuses; `take_two(a, b, removed)` removes from the deck as it was, adds both,
  clears it. Reward screen: `fueled` / `picked` / `phase` (`pick` / `remove`), read in `_ready`:
  `setup` runs before the screen is in the tree, where `/root/Run` cannot be reached.
* **Dominion cards** (`dominion` flag, type spell, `spent`): `spawn_troop` raises the stat and returns null.
  In `ORDER`, so plain-match and bot-sim decks hold them; both bots skip them in `_decide` and cast them via
  `DDBot._play_dominion` (gold >= cost + 3, on their own king). Bot sim after: seed 3 `winner=1 time=135.0
  hp0=318 hp1=578`, seed 4 `winner=0 time=135.0 hp0=537 hp1=500` (seed 3 before: `winner=1 time=83.4`).
* Check: `--scenario=relics --log` (add `--shots=<dir>` for the column at 2 columns).
* **The 2026-12-14 seven** (`relic_db.gd` header lists the fields; tests in `tests/test_new_relics.gd`,
  picture `--scenario=newrelics --shots=<dir>`):
  * **Charging relics** (`charge {every, gives}`): `arena.relic_charge[team][id]` fills in `_tick_relics`
    and holds full; `_charged(team, gives)` / `_spend_charge` use it; the ring is `relic_charge_frac`.
    New Shoes and the Stun Grenade fire in `_relics_troop_played` (end of `deploy`, troop cards only,
    the bodies that card put down); the Recycle Bin in `_relics_discarded` (from `draw_card` when a full
    hand drops its leftmost card, the only discard there is).
  * **Haste** is a third status (`DDUnit.Status.HASTE`, `haste()`, `haste_amount` / `haste_time`): it
    clears and is cleared by slow and burn like they clear each other, so wading in the jelly's flood
    ends it too. Every walking speed goes through `unit._speed_mult()` (the old slow expression, bit for
    bit when there is no haste). Drawn green where slow is blue.
  * **Stun Grenade** is `unit.grenade_stun` (seconds) + `grenade_radius` (1.5, the relic's `radius`), not
    a status. `_die` calls `arena.grenade_blast` on any death (no killer needed, like the snowman's
    `death_aoe`, with the same reach rule: centre within radius + half the victim's radius): every enemy
    in `enemy_units` with a `stunned` field (Shiesty too) is stunned, no damage, a yellow `DDBurst`.
    One body of the card gets it.
  * **Food Chain**: `arena.tribe_mult(attacker, victim)` in `unit.pre_damage`, before `scale_hit`. Only
    a `DDUnit` attacker on a `DDUnit` victim; burn, poison and the drone come with no attacker and are
    not raised. "Animal" is Beast, Reptile, Bug, Aquatic (not Dragon or Divine): my call.
  * **Sacrificial Altar**: `arena.unit_died(u)` from `unit._die`, any unit either side; a trap's removal
    or the male mantis's `lose_head` skip `_die` and so heal nothing.
  * **Book of Insults**: `arena.insult_target(u)` first thing in `unit._acquire`, and the mid-walk
    retarget switches to it whatever the distance. Only the generic targeting: units that pick their
    own (`_tick_pack` / `_pack_prey`, `_frog_prey`, greatsword, needle, `_drake_prey`) are not
    insulted; ants call `_acquire`, and `_can_hit` (the filter) keeps them to buildings.
  * **Gold Gambler Chip**: `Run.can_gamble()` / `gamble_reward()` (seeded "gamble:seed:y:x", so no
    reroll), `gambled` 0 / 1 lost / 2 won, `gamble_relic` (a won gamble gets one relic, then
    `take_enemy_relic` leaves the reward open for `steal_card` and the card reward). Reward screen: a
    Gamble button under the two paths, phase "flip" (the chip spins `FLIP_TIME`), then "path" with
    `gamble_won` (relic first; the raid stays shut until it is taken) or "bust" (Continue).
  * Adding seven relics to `award_pool()` changes which relics a given run seed awards and which the
    enemy brings (both shuffle that pool).

## 15. Water: the jelly's flood and the channels (built 2026-12-14)

* **`scripts/terrain.gd`** (no class_name, preloaded by `arena.gd` as `TERRAIN`;
  one instance in `arena.terrain`). Each half has a style: `flood` for the
  tentacle commander (the Celestial Jelly), `channel` for every other one,
  `plain` for an elite's half and everywhere under `--terrain=plain`.
  `arena._terrain_styles()` decides, `_build_board_state` builds it before the
  towers (the jelly's side towers at `side_tower_cols("flood")` = 6 / 12), and
  `arena.apply_terrain()` restyles when the commanders change after the board
  was built (the bot sim, `_start_elite_clock`, tests, `--scenario=terrain`).
  The jelly's side towers stand where everyone's do (5 / 13), so each pier runs
  in line with its river bridge.
* **Geometry, tile space** (x column, y row; continuous for ground, whole tiles
  for swimmers): channel = the column outside each side tower (3 and 14), from
  the tower's back edge to the river; flood = the half less the island (two
  rows against the river, columns 2-15) and the piers (`PIER_HALF` 0.5 either
  side of the tower's middle line, island to tower). The river (under the
  bridges too) is always water for swimmers.
* **Ruin bridges**: `arena.on_tower_destroyed` calls
  `terrain.add_ruin_bridge(team, col)` for a `DDTower` on a flooded half. It adds
  three rects to `ruin_bridges[team]`, which `_piers()` returns with the piers (so
  wading, `on_pier`, collisions and drawing all pick them up): a 2 x 2 deck
  over the ruin, a one tile leg along the tower's row to `CROWN_COL` 9, and a
  leg from there to the commander's near edge. Both fallen make a T. Swimmers
  pass under (the swim grid does not change).
* **Ruin channels** (2026-12-15): the channel halves' answer to the ruin
  bridges. `arena.on_tower_destroyed` calls `terrain.tower_fell`, which on a
  channel half adds a leg and a stem (`ruin_channels[team]`, whole tiles: the
  leg is the tower's river-side row, 6 / 23; the stem column 8 from a left
  tower, 9 from a right one, up to the commander's near edge) and rebuilds the
  swim grid, `shore_dist` with it. `_in_channel` reads them, so collisions and
  deploys follow. They turn, so the sideways shove asks `ruin_bank` first.
  `channel_draw` returns them too and `_channels` paints in layers so the joins
  are open water; `tower._draw` keeps the rubble on the ruin's back half.
  `apply_terrain` reopens those of towers already down.
* **The board's edge** (`tests/test_board_edge.gd`): `unit._keep_on_board`
  runs on every write to a water troop's position, like `_keep_afloat`
  (`apply_impulse` and the crowd know no edge). `nearest_swim` and `shore_dist`
  only hold the board's tiles, so ask `nearest_swim_tile(world)`, which also
  answers off the board: `swim_point` once got a stray's own tile back and held
  it there for good. Ground troops are not held: they walk back by themselves.
* **Buildings in the water**: `separate_units` never collides a water troop
  (flag 16) with a stationary body. It used to, but only when the swimmer was
  the older of the two, and then a building jammed the channel for good.
* **Ground troops**: `unit._gate_step` after every `_move` / `_step_to` keeps
  them out of river water (only on a board with water: the plain board must stay
  byte-identical, and on it troops chasing a flyer over the river still step in).
  Shoves, leaps and hops are not gated; a body put in the river walks out freely.
  `_wade()` (from the status tick) and the copy in `shiesty.gd` apply Slow
  `arena.WADE_SLOW` 0.4 for `WADE_TIME` 0.25 s each tick in flood water. The
  water puts a burn out (the Slow replaces it, as any slow does; so a burn
  never lasts on a wading troop); a stronger slow is kept.
* **Water troops**: `swims` on the card (every Aquatic card: both shrimps,
  Groupers, Dolphin, Nessie, Hallucigenia; a buildings-only swimmer reaches a
  side tower up its channel or across the flood), read as
  `unit.swimmer` = `arena.swims(kind)` in `setup()` (false on a plain board).
  `_waypoint` sends them along `terrain.swim_point` (AStarGrid2D over the swim
  tiles, corners cut by a wet line test; stranded on land, straight to the
  nearest water) and `_gate_step` keeps them in it. `can_deploy` needs a swim
  tile. `_acquire` / `_target_valid` skip what they cannot reach from the water
  (`terrain.swim_gap`, from a per-tile `shore_dist` table) and the lane
  fallback is `arena.swim_tower` (nearest reachable enemy tower, else the
  nearest). Ground troops skip a water troop out in the river beyond reach of
  the bank (`terrain.river_gap`). The Pistol Shrimp's recoil stops at land, not
  at the river (`_recoil_room`).
* **Collisions** (`arena.separate_units`, flag bits 16 / 32 / 64, only set on a
  board with water): a swimmer and a ground troop on a bridge deck or a pier
  never touch; a swimmer that moved last tick in a channel shoves a ground troop
  in that channel sideways (`_shove_off_channel`, toward the nearer bank,
  outward on a tie) and does not give ground itself.
* **Drawing**: `arena_draw._terrain_water` (the flood, still water after
  `musictoreplace/PixelArtWater-1425556536.gif`: a 96 x 96 wrapping Voronoi
  "caustic" net baked once per `WATER` colour by `_caustics` into a static
  texture (own integer hash `_hash01`, no RNG), scaled 3x nearest and tiled
  from the board's corner; a two-band pale fringe round `terrain.island_rects()`;
  white glints at fixed spots that twinkle on `clock`. **Ripples**: a troop that
  lands (`dropping` -> false in `unit.gd`) in flood water calls
  `arena.spawn_ripple`; `arena.ripples` holds [pos, clock], pruned in
  `_process`, drawn by `_ripples`: `RIPPLE_RINGS` 3 rings `RIPPLE_GAP` 0.45 s
  apart, each growing to `RIPPLE_MAX` 4 tiles across over `RIPPLE_TIME` 3.2 s,
  fading out as it gets there. Picture only: bot-sim lines unchanged) and `_channels`
  (the river in `_board` uses the same net, baked for `WATER.darkened(RIVER_DARKEN)`
  0.25, the deep water no ground troop wades, tiled by `_tile_texture` from an
  origin that slides `RIVER_FLOW` 26 px/s downstream in whole pixels; the
  texture cache is keyed by colour, one per water) (`terrain.channel_draw()`: stone edges
  `CHANNEL_STONE` 0.22 of the tile each side, blocks offset half a block, the
  water strip the same caustic net as the flood but drawn out `CHANNEL_STRETCH`
  2.5x vertically (`_caustics_stretched`, baked nearest-neighbour from the
  square one, cached per colour), sliding toward the river at
  `CHANNEL_FLOW` 75 px/s (the river drifts at 26), with half see-through streaks) before
  the river; the piers and ruin bridges after the bridges, outlines drawn under
  all the decks so joins show no seam. The stone is picture only: the whole
  tile is channel.
* **Checks**: `tests/test_terrain.gd` (10 tests);
  `--scenario=terrain --shots=<abs dir>` (goblin vs jelly, one jelly side tower
  knocked down, a shrimp in each channel, one picture). Bot sim with `--terrain=plain` is byte-identical to
  before the change (seeds 3, 4, 103).
* **Not done / mine, not specified**: the numbers (40 % slow); elites dry; the
  bots know nothing of water beyond `can_deploy` refusing land for swimmers (no
  shrimp placement logic); spells and buildings ignore terrain (a building can
  stand in a channel); the spider's webs still only skip river water.

## 16. The Shelled Nessie: riding (built 2026-12-15)

* **`scripts/ferry.gd`** (no class_name, preloaded by `unit.gd`) is one
  carrier's back, `unit.ferry` (null on every other unit). The passenger's side
  is in `unit.gd` under "on a Nessie's back".
* **Two states on the passenger.** `boarding` (in the air: `held` + `invincible`
  + `untargetable` + `swallowed`, moved and turned by the ferry, like Ammit's
  meal) then `riding` (`untargetable`, out of separation, ticking normally).
* **A rider's `position` is exactly the carrier's**, set from the carrier's
  `_notification` whenever she moves. Keep it exact: `tick_damage` hits from the
  body's own position and the shield tells a tick from a hit by that. The
  height on the shell is `seat_lift`, picture only.
* **A rider's `radius_t` is the shell's while it rides** (if larger), so every
  range it measures starts at the shell's edge. `own_radius` is what it is
  drawn with and gets back.
* **Damage has one door**: her `pre_damage` (from `arena.deal_damage`) calls `ferry.pass_on`,
  before Food Chain, Puissance / Armor and shields, which are then the rider's.
  Anything looping over `arena.units` (not the enemy lists) to deal damage or
  move bodies must skip `riding`, or the rider gets it twice (dragon fire and
  the boulder's pull do).
* **A new movement ability** needs a thought for riders: `_move`, `_step_to`,
  `apply_impulse` and `_recoil_room` do nothing while riding; a committed leap
  belongs in `_committed()`, which takes the rider off.
* **The boarding radius is centre to centre, or contact** for a body too wide
  to get that close (separation keeps the Dragon 1.57 away).
* **Never clear her target from the ferry**, set `retarget`: the seat can
  empty in the middle of her own `_attack` (thorns) or step.
* **Melee or ranged** is `DDCard.is_melee(kind)`, from card data.
* **Afloat** (card key `stays_afloat`, the Dolphin too): `unit._keep_afloat`
  runs on every write to her position (the same `_notification`), so whatever
  moves her (Penny's grab and the boulder's pull come after her own tick)
  cannot put her ashore. The shrimps can still be shoved ashore.
* **Mine, not specified**: all the numbers; riders fighting on; leaving on
  their own leaps; the hop ashore (where a half has no water to the towers,
  an elite's; behind channels a ruin's channel reaches the commander); overkill
  not carrying over; statuses staying on her.
* **Not done**: the bots don't plan around riding; they read her as ranged +
  tank and do not see a rider as a threat (it is untargetable).
* Tests: `tests/test_nessie.gd`.

## 17. The Dolphin (built 2026-12-15)

* **It is the Valkyrie's `charge`** without a `lance`: `delay`, `speed_mult`,
  and `hit_mult` (of its own `dmg`, so upgrades scale it) where she has `hit`.
* **`grace`: swimming means getting somewhere.** `moved_this_frame` is true for
  a swimmer pushing at a bank, so `_getting_somewhere` wants CHARGE_PROGRESS
  tiles every `grace` s, or the charge and its count are lost.
* **`breach` is picture only** (`breach_t`, `splashes`, the lift in `_draw`):
  in the air it is hit, targeted and collides as ever.
* **`slips`**: no collision with other water troops (flag 128): a one tile
  channel has no way round a standing Nessie. Dolphins collide only with their
  own side's going the same way (head-on they pushed at each other for good).
  Its own side's ground troops don't block it either (after the channel shove);
  the enemy's do: body-blocking it is a fair answer.
* **`exact_shore`** (every melee swimmer, `DDCard.is_melee`; Nessie while on
  her flippers, set by the ferry): what it can reach
  and where it swims to come from `terrain.wet_point`, not the tile estimate
  `swim_gap`, which is half a tile out for a 2 x 2 on the bank and held it there
  for good (248 of 2496 legal building spots in a sweep; 0 now). It also asks
  `swim_point` to `round_corners`. The Mantis Shrimp and the flippers had the
  same trap, under troops as well as buildings. Ranged swimmers still use the
  estimate. `wet_point` runs for every candidate every tick, so it only looks
  at `_could_be_nearest(tile)`, worked out once per tile until the water changes.
* **Not done**: elites (no water on their half: it can fight the Kraken's arms
  from the river and cannot reach the Matriarch); bot placement knows nothing
  of the water.
* Tests: `tests/test_dolphin.gd`.

## 18. Groupers and the Scuba Spearman (built 2026-12-15)

* **A swarm of swimmers** lands wet: `spawn_troop` draws each offset in toward
  the middle until it is in the water. Keep the offsets off each other's line
  from the middle, or two bodies land on one point and separation (which skips
  a distance of 0) never parts them.
* **`amphibian` is not `swims`.** `swimmer` means "only in water" everywhere;
  an amphibian (only true on a board with water, like `swimmer`) routes
  straight (`_waypoint`), stands on any board tile (`_can_stand`), reaches
  everything, is never waded, is kept on the board, and counts as a water
  troop in `separate_units` only while `arena.in_water` says he swims. Others
  ask `_water_between` before `_reachable`, so ground troops leave him be out
  in the river as they do a shrimp.
* **`arena.in_water(body)`** is the one definition of "in water" for damage.
  Towers never are (the jelly's would be, for good, and only the jelly's); a
  ground troop in a channel is not, matching the wading rule.
* **`wet_mult`** on a payload makes a shot follow its body and hit that or
  nothing; the doubling is decided where it lands, before Puissance / Armor.
  The reel is picture only (`spear_at`): the cooldown is `interval`.
* **Upgrades and burn**: `upgraded_payload` sets a payload figure outright.
  Burn ticks are floored, so check a burn change in damage dealt, not stack:
  `tests/test_burn.gd` has the totals.
* Tests: `tests/test_groupers.gd`, `tests/test_scuba.gd`, `tests/test_burn.gd`.

---

## 19. The match clock, configs and replays: `DDMatchSim` (built 2026-12-16)

`scripts/match_sim.gd`, one per arena (`arena.sim`). It owns three things.

* **The clock.** Every node that plays a part in a fight (arena, units,
  towers, projectiles, spells, bosses, bots, effects: 20 scripts) has
  `sim_tick(delta)` instead of `_physics_process`, and only `sim.step()` calls
  them: `arena._physics_process` steps once per engine physics tick. `step()`
  gathers the arena's subtree in pre-order (Godot's physics order, every node
  at the default priority) at the start of the tick, leaves out nodes already
  queued for deletion (at one tick a frame they were always freed before the
  next tick) and nodes with the `sim_frozen` meta (dev captures), and passes a
  fixed `TICK` (1/60). `frame` / `arena.sim_frame` is the tick count; the
  enemy-list cache, card locks, ant marks and bot 3's push clock read it.
  `ticked` fires after each tick (the bot sim's clock). Verified: the 80 bot-sim
  lines byte-identical before and after, and a fight the same tick by tick,
  all at once (`run_ticks`) and at 4x (`tests/test_match_sim.gd`).
* **The config.** A match is one dictionary (`DDMatchSim.base_config()`:
  decks, upgrades, commanders, deck seed, bots and their seeds, bridges,
  terrain, relics, Puissance / Armor, a run's tower HP, the clock, the elite,
  run rules). `arena._ready` takes a pending replay (`DDMatchSim.set_pending`),
  else `--replay=<file>`, else the bot sim's (`DDBotSim.config_for`), else
  builds one from the launch (`_launch_config`: the run, the flags, random
  commanders, a random deck seed picked there so it can be replayed), and
  `_start_match(cfg)` sets everything up from it. A run fight's time-out rule
  reads `run_fight`, not `Run.active`, so its replay plays by run rules.
* **Replays.** The config plus the player's inputs, each stamped with the
  tick. Placements and the ability / hero buttons go through
  `sim.record` (`try_deploy_at`, `player_use_ability`, `player_use_ability_on`,
  `player_launch_hero`); those come in between ticks and play back before the
  next one. A queued placement ("staged") fires inside the arena's tick and
  plays back there (`_tick_staged`). An ability's target is its index in
  `arena.units` / `arena.towers` at that tick (plus its kind to check). Bots
  are not recorded: they are deterministic from their seeds. Debug keys,
  spawns, relic and scaling cheats and toggling a bot `taint` the match (it
  still saves, with a warning). Saved at the end of every match to
  `user://replays/last.json` and a dated copy (not for the bot sim or tests);
  `--replay=<file>` plays one back with your input blocked, and at the end
  prints `REPLAY match` or `REPLAY DIVERGED` (and quits when headless or
  `--norender`).
* **Speed and drawing.** `set_speed(x)` raises the engine's physics ticks per
  second to 60x (0 = 64x, as fast as it goes) while every tick stays exactly
  1/60 s; `[` / `]` halve / double it in a match, `\` resets, `--speed=<x|max>`
  from the command line. `set_render(false)` / `--norender` hides the arena and
  its layers, so no `_draw` runs: headless that alone is about 6x (the art
  code ran even with no screen). The bot sim does both unless `--render`.
  Leaving the arena puts the engine back at 60 ticks a second.
* Not separated: the rules still live on the nodes (`unit.gd`, `arena.gd`).
  The sim drives them; it does not replace them.


## 20. Network determinism audit (A0, 2026-12-18)

First step of the multiplayer plan (lockstep clients plus a headless referee):
every client, and the referee, must run the fight tick for tick the same.

**Clean (checked by grep, nothing to change)**
* No wall clock in the fight. `Time` is used only to name replay files;
  `Engine.get_physics_frames()` only in `sfx.gd` (cosmetic);
  `Engine.get_process_frames()` only for unit redraw staggering.
* Combat randomness is all seeded `RandomNumberGenerator` (PCG, same on every
  platform): the decks, bots 1-3, the kraken (`rng.seed = 20261117`).
  Unseeded `randf` / `randi` sit in cosmetics (confetti, damage text, screen
  shake, sfx pick) and in `deploy_debug` (a debug key, taints the replay).
  `randomize()` is in `_launch_config` (picks the seeds that then go in the
  config) and the run layer (`Run`, outside the fight).
* Dictionaries iterate in insertion order in Godot 4, so loops over them
  agree. `sort_custom` is not stable, but all fight sorts break ties
  explicitly (kraken arrows by arm index; bot scores come out of the seeded
  roll) and every client runs the same engine build.

**Fixed**
* Four target picks broke distance ties with `get_instance_id()` (nearest
  target, nearest-to-tower, aggro, isolated pick in `unit.gd`). Instance ids
  count every node allocated, cosmetic ones included, so a drawing client and
  a headless or `--norender` one disagree. Now `arena.sim_uid(node)`: an id
  handed out at creation by `DDMatchSim.alloc_uid()` to `DDUnit`, `DDTower`,
  `DDShiesty`, `DDTentacle`, the spider, the kraken and its arms. A new class
  that goes into `arena.units` / `arena.towers` needs the same `var sim_uid`
  line (`arena.sim_uid` calls `.get("sim_uid")` and would return 0 / fail).
  Verified: `--botsim3=1..8` byte-identical to before. (A first try that
  numbered nodes lazily on first query changed seeds 3-6: tie order is
  creation order, keep it that way.)
* `get_instance_id()` is still used as a dictionary key (damage reservations,
  ant marks, `unit_tiles`) and in `!=` checks. That is safe as long as nobody
  sorts or iterates by the id value.

**Open: libm calls in the fight (A2 decides)**
`sin`, `cos`, `atan2`, `pow` (and `ease`, which uses `pow`), `exp` and
`angle()` / `from_angle()` / `angle_to()` / `angle_difference()` / `rotated()`
come from the platform's math library; desktop (MSVC) and web (emscripten)
may differ in the last bit. `sqrt` and `+ - * /` are exact, so those are
fine. Fight-side uses found (drawing-only uses left out):
* `unit.gd`: roll speed `pow` (~1516); spray cone `angle_to` / `atan2`
  (~1706); dodge arc `cos` / `sin` / `ease` (~1996-2033); jump `ease`
  (~2159); cone and sweep attacks `angle`, `from_angle`, `angle_difference`
  (~2271-2335, ~2484-2495, ~2610-2644, ~2729); spread shots (~2853-2862);
  snapped step direction (~3693); pack and ring positions (~3970, ~4096-4102,
  ~4672).
* `arena.gd` ~3051 (snapped direction); `kraken.gd` orbs (~229-270);
  `kraken_arm.gd` ~308; `soul_rite.gd` slots (~52-97); `spider.gd` pool shape
  (~432-440); `bot.gd` ~346 and `exp` in bots 1-3 (the bot pick: a one-bit
  difference there can flip a roll).
Plan: do not touch them yet. A1 adds a state hash, A2 compares desktop and web
hash streams over 20+ seeded matches. If they differ, replace the offenders
with a deterministic helper (polynomial / table `sin`, `cos`, `atan2`, `exp`,
`pow`) and re-baseline the `BOTSIM` lines once, on purpose.

### A1: the state hash (2026-12-18)

`DDMatchSim.state_hash()` is 16 hex digits of a SHA-256 over **every `var` of
every sim node**, walked generically: the tick-order list of nodes with
`sim_tick` (arena, towers, units, projectiles, spells, bosses, bots), each one's
script variables from `get_property_list()` (inherited ones included) plus
`position`. So a new card's fields, a unit's `atk_cd` / `summon_cd` /
`fire_tick` / `dodge_t` / `jump_t` / `knock_vel` / `knock_time`, the arena's
`staged`, `charges`, `queues` / `queue_ids`, `fight_t`, `match_time_left`,
`overtime`, `puissance` / `armor`, the `relic_*` counters, and every bot's and
boss's `RandomNumberGenerator` (seed + state) are in without a list to keep.
Values go in as `var_to_bytes(v)`: a float is its exact bit pattern. Arrays and
dictionaries are walked in order; a node reference is that node's index in the
tick order; an integer over 2^32 is taken to be an instance id and hashed the
same way (tables keyed by id, `owner_id`); an id of a body that is gone is -1.
It only reads.
* Every `HASH_EVERY` (30) ticks `step()` appends one to `sim.hashes` (hash `i`
  is the state after tick `(i + 1) * 30`); a saved replay carries `hashes` /
  `hash_every`. A replay checks each as it plays and prints `REPLAY first
  divergence at frame N (expected ..., got ...)`; if the result still matches it
  adds `REPLAY the result matched but the state differed from frame N`. Replays
  without hashes play as before.
* The bot sim does not hash (it runs hundreds of matches) unless `--hashlog` is
  on the command line (A2 uses it). Tests that start a bot config set
  `sim.hashing = true` themselves.
* **Cosmetic variables are the only thing to maintain**: `DDMatchSim.HASH_SKIP`
  lists names the hash leaves out, each with its reason (`clock`, shake,
  `ripples`, `banner_*`, `_drawn_once`, `match_config`...). A variable that is
  drawing-only and differs between machines shows up in
  `test_state_hash_ignores_drawing_and_speed` (same match with drawing off, and
  with a frame between every tick): the failing key is `<tick-order index>
  <script> <variable>`. `sim.state_dump()` gives that map for any two states,
  e.g. a desktop and a web run, to name the variable that differs. Do not
  skip a variable the fight reads; fix the cause instead.
* A table keyed by `get_instance_id()` is fine to hash; a **string** that has an
  id inside is not (`ant_marks` used one: it now uses `arena.sim_uid`).
* `sim_uid` restarts at 1 for each match (`DDMatchSim._init`). Fights unchanged:
  `--botsim3=1..6` byte-identical, `tests/` 234 / 234.
* Cost: about 1.4 ms plus 0.3 ms per body, every 30 ticks (about 10 ms with 25
  bodies, about 30 ms with 100). If that shows as a hitch, raise `HASH_EVERY`
  or hash only on the referee.
* Notes from writing it: the bots do not play until about tick 1000, so a
  hash test that stops at 900 ticks has no units in it.

### A2: desktop and web agree (2026-12-18)

`python tools/web_hash_check.py <seeds>` exports the Web preset (`export_presets.cfg`,
single-threaded, `build/web`, gitignored), runs each bot-sim match on desktop
(headless Godot) and in the web export (headless Chrome, console read from
stderr) with `--hashlog`, and compares the `HASHLOG f=<tick> <hash>` streams.
`--dump` re-runs a mismatch with `--hashdump=<tick>` and names the variables that
differ with both values; `--mode botsim3v2|botsim`; `--math` runs `--mathprobe`
(below); `--no-export` reuses `build/web`. Needs the 4.7.2 web export template
(`%APPDATA%\Godot\export_templates.7.2.stable`).

**Result: 34 matches (`--botsim3` seeds 1-24, `--botsim3v2` 31-36, `--botsim`
41-44), every checkpoint hash identical, the final one too.** It took three
fixes to get there; each is a thing to remember:
* **The engine's math differs.** `sin`, `cos`, `atan2` (and so `angle()`,
  `from_angle()`, `rotated()`, `angle_to()`) differ in the last bit between the
  desktop and the web build: 70 of 400 grid points in `--mathprobe`. `pow`, `exp`,
  `log` and `ease` agreed on that grid but are not guaranteed to. Everything in
  the fight now uses `DDMath` (`scripts/dmath.gd`: `sin cos from_angle angle_of
  angle_to rotated atan2 exp log pow ease`), built from `+ - * / sqrt round`,
  bit-identical on both (0 of 881 probe lines differ, 4000 float32 angle inputs
  included), within 1e-13 of the engine's (`tests/test_dmath.gd`). 53 call sites
  in unit, bots, bosses, soul rite, shiesty, hero leap, snowball and spider were
  switched; drawing keeps the engine's. `DDBoard.snap16` (exact constants and
  a dot-product pick) replaced the two "snap to 16 directions" spots.
  **Rule: no `sin / cos / atan2 / pow / exp / log / ease / .angle() /
  .from_angle / .rotated / .angle_to` in anything that changes the fight.**
* **Inside `dmath.gd`, a call must be written `DDMath.atan2(...)`.** A bare
  `atan2(...)` there is the engine's built-in (a built-in beats a static method of
  the same name), which is how the first version was wrong by an ulp on a fifth of
  its inputs. `Vector2` holds float32, so a kernel that returns one loses digits:
  `_cos_sin` returns doubles.
* **State that depends on drawing.** `card_lock` was pruned by a getter the hand
  panels call every frame (now read-only, pruned in `arena.sim_tick`); `_redraw_due`
  is drawing-only (in `HASH_SKIP`).
* Re-baseline of the bot sim, once, on purpose: `--botsim3=5` is now
  `time=127.2 plays0=28 plays1=19 gold0=65 gold1=51` (was `133.4 / 30 / 20 / 68 /
  52`); seeds 1-4 and 6 unchanged. Everything before and after is the same
  fight on every machine.
* `printf("%.0f")` of an exact `.5` rounds differently on the two platforms (a
  tower at 66.5 HP printed 67 on desktop, 66 on web). Display only, not state.
* `--mathprobe` (arena `_ready`) prints `DDMath` (`DM`) and the engine's (`EN`) results
  as bit patterns; `DM` lines must match across platforms, `EN` lines are expected
  not to. Run `tools/web_hash_check.py --math` after touching `dmath.gd`.

### E1: the headless referee and the golden matches (2026-12-18)

`scripts/referee.gd` (`DDReferee`). A **log** is what `sim.replay_data()` holds:
the config, the player inputs with their ticks, a state hash every 30 ticks, the
hash at the end (`end_hash`) and the result. The referee plays one back flat out
with nothing drawn and judges it (`sim.verdict()`): same result (winner, tick,
every tower's HP), every checkpoint hash, the same number of them, the same final
hash. It is the server's referee (plan step E) and a deterministic test of the
whole sim.
* `godot --headless --path . -- --referee=<log.json>` prints `REFEREE ok|FAIL
  frame=.. checkpoints=.. (reason)` and exits 0 / 1. `--record=<path>` writes a
  log when any match ends (hashing forced on), `--golden=<name>` starts a golden
  match, `--golden=list` names them.
* `DDReferee.run_log(log, parent)` does it in-process (the tests, later the
  server). It steps with `sim.step_flushed()`: **a loop that steps without a frame
  in between must free `queue_free`d nodes after every tick, as the engine does**,
  or a dead unit stays in a bot's threat list and the fight drifts. `run_ticks()`
  does this now.
* **Golden matches** (`golden_names()`, logs in `tests/golden/*.json`): three bot
  versions, all four commanders (the jelly's flood included), plain board with
  three bridges, both elite bosses, relics with Puissance / Armor, a deck of
  upgraded cards, and two matches with a **scripted human** (`ScriptedPlayer`:
  placements, queued placements, the commander's ability, all through the
  recorded `player_*` paths). `tests/test_referee.gd` replays every one in-process
  and checks that a nudged input, a dropped input, a wrong checkpoint or a wrong
  final hash is caught (and names the tick). Re-recording is byte-identical
  (checked for three of them in separate processes).
* **A failing golden test means the fight changed.** If it was meant to, run
  `python tools/golden.py` and commit the new logs with the change. Adding any
  `var` to a sim node (a new card field, an arena counter) changes every hash, so
  it needs the same rebuild; add the var to `HASH_SKIP` only if the fight never
  reads it (input layer, drawing, how the match was launched).
* `python tools/web_hash_check.py --golden` verifies the same logs in the web
  export (the preset ships `tests/golden/*.json`; take that line out of the
  preset's `include_filter` for a release build). **Result: 12 of 12 logs
  recorded on desktop verify in the browser.**
* What it turned up, now fixed: (1) a queued placement leaves `selected_player`,
  `selected_index` and `staged` set until it can be paid, a replay only supplies
  the tick it fired: input-layer state, skipped in the hash; (2) the elite boss was
  started with `call_deferred`, which runs when a frame ends: now
  `arena.elite_pending`, started on the first tick; (3) replaying a log whose config
  came from the bot sim started the bot sim's watcher, which printed a result and
  quit the process: `arena.starting_replay`.

## 21. Networking (B1 built 2026-12-18)

`scripts/net/`. The game talks to **`DDNet`** (`client.gd`), which talks to a
**`DDTransport`** (`transport.gd`: open / send / close / poll, signals `opened`,
`message`, `closed`) and nothing else. Messages are Dictionaries that survive JSON
(numbers come back as floats: `DDNet` converts seats and ticks; `cmd` / `data` /
`config` contents are the game's to `int()`).
* **`DDLobbyServer`** (`lobby_server.gd`) is the whole server, with no sockets in
  it: lobbies with a 5-character code (no 0/O/1/I/L), 2-8 seats, a host (the next
  seat takes over when the host leaves), ready flags, `start` with the host's
  config (everyone gets it, plus which seats are people), and `relay` of
  `input` / `hash` / `event` messages with the sender's seat stamped on (a client
  cannot claim another seat). It refuses a protocol or build that differs (lockstep
  needs the same code on every machine), unknown relay kinds, and messages over
  16 KB. During a running match a dropped player keeps the seat
  (`connected: false`, for a bot takeover or a reconnect: steps D3 / E4); in the
  lobby the seat is freed. The protocol is written at the top of the file.
* **`DDLoopbackNetwork`** (`loopback.gd`) is an in-process internet: a server, any
  number of clients, messages through a queue and through JSON, `latency` pumps each
  way, `pump()` / `settle()`, `drop(client)`. `DDLoopbackTransport` is a client's end.
  Tests and offline play use it; **B2's WebSocket server wraps the same
  `DDLobbyServer`** and adds a `DDWebSocketTransport` for the client.
* `DDNet`: `create_lobby(max)`, `join(code)`, `leave()`, `set_ready()`,
  `start_match(config)`, `send_input(tick, cmd)`, `send_hash(tick, hash)`,
  `send_event(kind, data, to)`; signals `lobby_changed`, `match_started`,
  `input_received`, `hash_received`, `event_received`, `error_received`, `closed`;
  state `offline / connecting / ready / lobby / playing / closed`. `build_id()` is
  `application/config/version` (set it in project.godot to ship) or `"dev"`.
  `poll()` every frame once a real transport is behind it.
* Not here yet (later steps): the WebSocket transport and server process (B2), a
  global `Net` autoload and the lobby screens (B3), lockstep (D), a referee seat (E).
* Tests: `tests/test_net.gd` (11): codes, seats, host migration, errors, build
  mismatch, ready / start, relay order and stamping over 100 messages, latency
  without reordering, drops in the lobby and in a match, the 8-seat cap.

### B2: the WebSocket server (built 2026-12-18)

* `DDWebSocketServer` (`websocket_server.gd`) puts `DDLobbyServer` behind
  `TCPServer` + `WebSocketPeer.accept_stream`; it only moves bytes. Guards: handshake
  within 10 s, packets over 32 KB, over 300 messages a second, five non-JSON
  messages, 2000 connections. `DDWebSocketTransport` is the client end (desktop and
  the web export; `DDNet.poll()` drives it; nothing is polled until `open()`).
  Parse with `JSON.new().parse()`, not `JSON.parse_string()` (which logs an engine
  error on junk, and tests count engine errors as failures).
* The server is a process: `server_main.gd` (`--port`, `--bind`, `--build`, `--seed`)
  run as `godot --headless --path <bundle> --script res://server_main.gd`. The
  bundle (`python tools/build_server.py` -> `build/draft-server.tar.gz`) is a tiny
  project with only `scripts/net`, so it loads none of the game. Capped at 60 fps so
  it idles cheaply.
* Deploy: `server/` (`install.sh`, `draft-lobby.service`, `Caddyfile`, `README.md`):
  systemd runs the Godot process on `127.0.0.1:8910`, Caddy terminates TLS for
  `play.quadri.games` and proxies `/lobby`. The client's default is
  `wss://play.quadri.games/lobby` (`DDNet.DEFAULT_SERVER_URL`, `--server=<url>`
  overrides, e.g. `ws://127.0.0.1:8910`).
* Checked: `tests/test_net_websocket.gd` (4, real sockets in one process) and
  `python tools/web_hash_check.py --net`, which starts the real server bundle as a
  process and runs `--netprobe=<url>` (two clients: lobby, start, 40 inputs, a hash,
  an event) once from desktop Godot and once from the web export in headless
  Chrome: **both ok** (140 ms and 236 ms), also with a `/lobby` path.
* Not covered: Caddy, DNS and the certificate (checked only on the real machine:
  `curl -i https://play.quadri.games/`), and any proxy limits on a long-idle
  WebSocket (the lobby sends nothing while idle; add a client ping if a proxy drops
  quiet connections).

### B3: `Net`, the ONLINE button and the lobby screen (2026-12-18)

* **`Net`** (autoload, `scripts/net/net.gd`) keeps one `DDNet` across screens, polls it,
  turns server errors into plain sentences (`status`), keeps `waiting` for the buttons,
  and on a `start` message of kind `"run"` calls `Run.start_shared(seed, seat, humans,
  names)` and changes to the map scene. `transport_factory` / `scene_changer` are
  replaceable so tests use the loopback and do not swap their own scene. Player name:
  `Settings.player_name` (`[net] name` in the options file).
* **Title screen:** an ONLINE chip bottom left (mirroring EXIT) opens `scenes/lobby.tscn`
  (`scripts/lobby_screen.gd`, plain Controls on the title's graph paper). Not in a lobby:
  name, HOST A LOBBY (2-4 players), a code box and JOIN. In a lobby: the code in big
  letters with COPY CODE, one row per seat (empty seats read "Bot / fills in"), READY for
  guests, START RUN (N players) for the host, LEAVE. Esc goes back.
  `tools/shot_lobby.gd` and `tools/shot_title.gd` take screenshots of them in a window.
* The lobby **starts a run**: the host picks the seed, everyone gets it. Until C2 / C3
  each player then plays the map on their own (fights are against bots as before).
* `tools/live_check.py [--ip <addr>]` talks to the live server with a bare WebSocket
  client (hello, create, join, relay) and checks its certificate; `--ip` is for when
  your own DNS has not caught up (an ISP resolver can cache "no such domain" for a
  while after a record is added).
* Tests: `tests/test_net_ui.gd` (5): the screen's states, errors in words and the buttons
  coming back, host and guest both starting the same shared run.

### C1: seats in the run layer (2026-12-18)

`Run` gets `seat`, `humans`, `party`, `shared`, `start_shared(seed, seat, humans, names)`,
`player_seed()`, `public_state()`, `set_party_state()`, `is_solo()`.
* **Shared** (from `run_seed`): the map, the draft rooms' kinds, each room's encounter and
  the enemy's commander. **Per seat** (from `player_seed()`): blessing offers, draft
  options and cards, relic awards, rewards, enemy relic choices, the gamble, the default
  commander, the fight's deck seed (`+ seat * 7919`). Seat 0 and a solo run have
  `player_seed() == run_seed` and the old formulas, so **a solo run is byte-identical**:
  `tests/test_run_seats.gd` walks five seeds (every offer, encounter, relic and reward on
  a won path) and checks a fingerprint recorded before the change. A new roll that is
  about the player (not the room) must use `player_seed()`.
* `party` is every seat's public face for the map (name, position, floor, HP, state:
  map / fight / waiting / won / out); yours comes from `public_state()`, the others will
  arrive over the network in C2.

### C2 and C3: the shared map and monster-room matchmaking (2026-12-19)

**Protocol 2** (`DDLobbyServer.PROTOCOL`; a server and a game on different protocols refuse each
other with a clear message, so **the server must be redeployed with this version**: rebuild
the bundle, scp, `install.sh`). New messages: client `wait {floor, x}`, `unwait`,
`decline {match}`, `pair_done {match}`; server `paired {match, a, b, host}`,
`unpaired {match}`. The server is the matchmaker (one authority, so two clients cannot race
to different pairings): the first waiter queues, the next waiter is paired with the waiting
player on the nearest floor (the longest waiter on a tie), the lower seat is the host. A
`decline` or a drop hands the other player back to the queue (on their floor, paired again at
once if someone is waiting). `pair_done` forgets the pairing.

* **C2, the shared map.** `Net` sends this player's public state (`Run.public_state()`:
  position, floor, HP, `map / fight / waiting / won / out`) when it changes, at most every 0.25 s
  and at least every 5 s (so a message that reached a client before it was ready is not lost for
  good), as an `event` of kind `party`; arrivals go to `Run.set_party_state()`. The run map
  (`run_map.gd`) draws each other player as a coloured token with their initial beside the room
  they stand in (a pulsing ring while they wait), and a PLAYERS list under the legend: "floor 4",
  "in a fight", "waiting for an opponent", "finished the act", "eliminated", "left".
* **C3, monster rooms.** Entering a **monster** room (not an elite) in a shared run while another
  player is still in it (`Net.can_pair()`: connected, not out, not finished) puts you in the
  waiting sheet: "Waiting for an opponent", no timer, one button, **Fight a bot instead**. You are
  paired with whoever is waiting at *any* monster room, on *any* floor, not just your tile. Elites,
  and a monster room with nobody else left in the run, are a bot fight at once (and a waiting
  player whose last possible opponent finishes or leaves is sent to a bot automatically).
* On `paired`, `Net` sends your **loadout** (`Run.loadout()`: deck, upgrades, commander, relics,
  Puissance, Armor) to the opponent as a `loadout` event and, when theirs arrives, emits
  `pvp_ready(opponent)`; the map scene calls `Run.start_pvp(opponent)` and goes to the arena.
  `Run.pvp` makes **their run the enemy**: `encounter()`, `enemy_ability()`, `enemy_relics()`,
  `enemy_puissance()` / `enemy_armor()` / `enemy_deck_up()` all come from it, so the arena and the
  reward screens (take one of their relics, or a card from their deck) work unchanged. It is
  cleared when you enter the next room.
* **Until step D, the opponent's side is played by a bot** (a ghost of their deck and commander):
  both players get a real fight against the other's build, but not against each other live. Step D
  (lockstep) replaces the bot with the human using the same pairing (`host` = the lower seat) and
  loadouts. Nothing else in C3 changes then.
* Tests: `tests/test_matchmaking.gd` (12): pairing, different rooms and floors, cancel, a cancel
  crossing a pairing, a partner dropping, `pair_done`, waiting before a run exists, the party
  state on the wire, `can_pair`, loadouts and the hand-over, "bot instead" before and after a
  pairing, and the arena built from their run. `tools/shot_map.gd` screenshots the shared map and
  the waiting sheet. `tools/live_check.py` now also checks that the live server pairs two waiters.

**The board is drawn scaled.** The arena node carries `DDBoard.view_transform()`;
the fight still works in `TILE` / `ORIGIN` units (some speeds are in those pixels),
so never resize the board by changing `TILE`. On the board use
`get_local_mouse_position()` / `to_local()`; HUD children of the arena set
`top_level`, and HUD drawn by the arena goes between `_screen_space` and
`_board_space` (`arena_draw.gd`). `state_hash` ignores the arena's own position.

**No full purse.** A bot should not sit on 10 gold for over a second.
`bot2.gd` `_force_spend` plays the best legal troop (or a spell on the weaker
tower) when nothing scores; `bot3.gd` inherits it and, when behind on gold
standing, puts a building or ranged troop down at home instead. v1 never needed it.

**Card faces are cached.** `card_cache.gd` draws a hand or NEXT card into a
texture at screen resolution and redraws it only when its kind, size, cost ink,
art or upgrade changes (a card in flight is drawn as shapes). Anything new that
changes a face has to be part of the cache key.

**Tab in shared runs** gives the frame counter only (`arena.debug_allowed`),
and B is off: debug tools are for your own matches.
