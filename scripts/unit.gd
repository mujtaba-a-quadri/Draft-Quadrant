class_name DDUnit
extends Node2D

## Stable id for fight tie-breaks, handed out at creation (never get_instance_id()).
var sim_uid: int = DDMatchSim.alloc_uid()

## Troop primitive: a small state machine plus the shared combat systems.
##
##   states    IDLE / APPROACH / ATTACK / STUNNED / SLIDING
##   impulse   apply_impulse(dir, tiles, seconds) slides the unit and cancels its swing
##   cooldown  interval + cooldown_per_tile * distance (per card)
##   roll      per-card charge: walk uninterrupted, gain levels, spend on the next hit
##   projectile lifecycle hooks live in DDProjectile; units expose catch_projectile()

enum S { IDLE, APPROACH, ATTACK, STUNNED, SLIDING }

const DEPLOY_DELAY := 0.5
const FALL_TIME := 0.26
const SQUASH_TIME := 0.16
const ATTACK_STRETCH := 0.14

var kind: String = "slate"
var team: int = 0
var arena: Node2D = null

var max_hp := 1.0
var hp := 1.0
var radius_t := 0.5
var speed := 1.0
var reach := 0.35
var interval := 1.0
var dmg := 0.0
var splash := 0.0
var aggro := 5.0
var stationary := false
var lifetime := 0.0
var buildings_only := false
var cooldown_per_tile := 0.0
var hits_air := false
var bird_lead := false

var age := 0.0
var atk_cd := 0.0
var target: Node = null
var facing := 1.0
var flash := 0.0
var clock := 0.0
var dead := false
var phase2 := false
var last_from := Vector2.INF
var last_attacker: Node = null
var incoming := 0.0

var state: int = S.IDLE
var ground_speed := 0.0
var ground_reach := 0.0

var flying := false
var stunned := 0.0

var knock_vel := Vector2.ZERO
var knock_time := 0.0

var curl_cfg: Dictionary = {}
var curled := false
## Obsidian Whelp: curls (shares `curled`) when an enemy unit is near or it is
## hit; guard_calm counts down from the last hit.
var guard_cfg: Dictionary = {}
var guard_calm := 0.0
## Wu Cheng'en: staff out 0..1 (drawn from behind his ear), which hit of the
## poke / sweep combo is next, banked rage hits, and the rage state.
var staff_cfg: Dictionary = {}
var staff_out := 0.0
var staff_combo := 0
var rage_hits := 0
var rage_t := 0.0
var rage_used := false
var rage_regen := 0.0
## picture of the last staff hit: 0 none, 1 poke, 2 sweep
const STAFF_SHOW := 0.24
var staff_anim := 0
var staff_anim_t := 0.0
var staff_dir := Vector2.RIGHT
var staff_from := 0.0
var staff_to := 0.0
## Nekomancer: a beam instead of a bolt, and a ritual clock that opens two
## pentagrams (scripts/pentagram.gd) every `every` seconds. cloak_t is the
## picture of the wind catching her cloak as they open.
const PENTAGRAM := preload("res://scripts/pentagram.gd")
const SOUL_RITE := preload("res://scripts/soul_rite.gd")
const FERRY := preload("res://scripts/ferry.gd")
const BEAM_SHOW := 0.22
const CLOAK_WIND := 1.0
var beam := false
var beam_t := 0.0
var beam_to := Vector2.ZERO
var ritual_cfg: Dictionary = {}
var ritual_cd := 0.0
var cloak_t := 0.0
## raised out of a pentagram: the deploy picture climbs out of the ground
## instead of dropping from the sky
var rises := false
## Gilgamesh: his plain hit is a snake lash; whip_t is its picture.
const WHIP_SHOW := 0.32
var whip := false
var whip_t := 0.0
var whip_to := Vector2.ZERO
## Enkidu: the spear is in hand (spear_away 0) or thrown, and until it comes
## back he fights with the short sword.
var spear_cfg: Dictionary = {}
var spear_away := 0.0
## the Mated Mantises: each holds the other (arena.spawn_troop). The female's
## devour block: when he drops to devour.at_hp she leaps on him (devour_phase
## 1), bites his head off on landing and chews (2), and fights on healed,
## overhealed (hp may pass max_hp) and enraged, with claws as well as the
## scythe. While she is in the air he is `held`: frozen and unkillable. His
## headless body stays on the board for corpse_t seconds, out of the fight.
var mate: Node = null
## False for summoned swarm fodder (the Nekomancer's rats, Meerkats, ants): it
## holds no ground (arena._tick_control skips it). Card key "no_presence".
var gives_presence := true
var devour_cfg: Dictionary = {}
var devoured := false
var devour_phase := 0
var devour_t := 0.0
var devour_from := Vector2.ZERO
var held := false
var corpse_t := 0.0
var headless := false
## the mantis swing (picture only): scythes lifted over the last CLAW_WINDUP of
## the cooldown, chopped down through CLAW_SHOW after the hit
const CLAW_SHOW := 0.34
const CLAW_WINDUP := 0.35
var claw_t := 0.0
var base_dmg := 0.0
## What this copy's upgrade multiplies damage by (1 plain): the card's second
## figures go through it (_as_upgraded).
var upgrade_by := 1.0
var base_interval := 0.0
## Poison dart frog: moves only in hops (frog_hop_t > 0 in the air, then
## frog_rest on the ground) and leaps on whatever comes within range, bursting
## on landing. The leap is committed once it starts.
var frog_cfg: Dictionary = {}
var frog_hop_t := 0.0
var frog_rest := 0.0
var frog_dir := Vector2.ZERO
var frog_leaping := false
var frog_leap_t := 0.0
var frog_from := Vector2.ZERO
var frog_to := Vector2.ZERO
var frog_victim: Node = null
## Hot Chicken: pecks fireballs, then takes to the air and rams.
## the Phalanx's spartans: a shield with its own HP, raised by the Obsidian
## Whelp's rules; once it breaks, a dagger between spear pokes
var shield_cfg: Dictionary = {}
var shield_hp := 0.0
var shield_up := false
var shield_calm := 0.0
var shield_hit_t := 0.0
var dagger_cfg: Dictionary = {}
var dagger_next := false
const POKE_SHOW := 0.22
const STAB_SHOW := 0.16
var poke_t := 0.0
var stab_t := 0.0
var poke_to := Vector2.ZERO

## the Wolf Pack: every wolf shares one `pack` dictionary (made in
## arena.spawn_troop); its first living member runs it each tick
var pack_cfg: Dictionary = {}
var pack: Dictionary = {}
var wolf_lunge := false
var wolf_lunge_t := 0.0

## the Goat Rider: the targets the goat has already rammed (instance id ->
## true), and the picture timers for the ram, the chop and the wool puff
var ram_cfg: Dictionary = {}
var wool_cfg: Dictionary = {}
## Hallucigenia: a melee blow on it is pricked back and the attacker stunned
## (_thorns_hit). stand_pose 0..1 is it rearing up at a building and prick_t
## the spines flaring: both picture only.
var thorns_cfg: Dictionary = {}
## Bugssassin: cloaked (untargetable) until his ambush from behind; then
## `cloak_idle` counts the time since his last strike up to cloak.recloak.
## cloak_fade (how far faded out) and ambush_t are picture only.
var cloak_cfg: Dictionary = {}
var cloaked := false
## Untargetable but still reached by area effects (arena.area_victims): a
## cloaked Bugssassin, a rolling Roly-Poly.
var splashable := false
## Holy-Moly Roly-Poly: rolls in curled up (tumble_s s into the roll, -1 when
## not rolling), then fights; rolls once more at tumble.again_at HP. tumbling
## keeps the crowd off it. tumble_spin and curl_pose are picture only.
var tumble_cfg: Dictionary = {}
var tumbling := false
var tumble_s := -1.0
var tumble_dir := Vector2.RIGHT
var tumble_hit: Dictionary = {}
var tumble_again_used := false
var tumble_spin := 0.0
var curl_pose := 0.0
const CURL_TIME := 0.25
var cloak_idle := 0.0
var cloak_fade := 0.0
var ambush_t := 0.0
const CLOAK_FADE := 0.3
const AMBUSH_SHOW := 0.35
## How see-through a cloaked one is drawn: your own a ghost, the enemy's a shimmer.
const CLOAK_ALPHA_OWN := 0.3
const CLOAK_ALPHA_FOE := 0.1
## Cloaked, he strikes only from more than 110 degrees off the way his target faces.
const BEHIND_DOT := -0.34
var stand_pose := 0.0
var prick_t := 0.0
const STAND_TIME := 0.35
const PRICK_SHOW := 0.25
var rammed: Dictionary = {}
const RAM_SHOW := 0.35
const CHOP_SHOW := 0.3
const PUFF_SHOW := 0.3
var ram_t := 0.0
var chop_t := 0.0
var puff_t := 0.0

var trail_cfg: Dictionary = {}
## which way it last walked
var move_dir := Vector2.ZERO

var chicken_cfg: Dictionary = {}
var chicken_hits := 0
var chicken_target := 0
var airborne := false
## Hot Chicken going up: seconds of the takeoff left (it hangs where it was,
## climbing, before the dive), and the distance to its target when the dive
## began (the picture comes down from its height as that distance closes).
var takeoff_t := 0.0
var dive_dist0 := 0.0
## Flammenmeister's warmth: regen_rate hp a second for regen_t more seconds
## (a new one replaces the old).
var regen_t := 0.0
var regen_rate := 0.0
## Man-Mantis's drone: the team that planted it (-1: none), the damage it has
## done so far, and the clock to its next bite (one DRONE_DPS bite a second).
## When this unit dies, however it dies, a parasite of drone_team's bursts out,
## sized by drone_dealt (arena.parasite_for).
var drone_team := -1
var drone_dealt := 0.0
var drone_timer := 0.0
var drone_biting := false
var burn_per_hit := 0.0
## Second phase of a chicken: fly at the target and burst on contact.
var kamikaze_cfg: Dictionary = {}
## The Azure Drake (card key "drake"): flies; a troop in aggro makes it hover,
## spit one blue fireball and dive; a dive into a ground troop lands it for
## good (_tick_drake). drake_phase is one of the DRAKE_* below.
var drake_cfg: Dictionary = {}
const DRAKE_FLY := 0
const DRAKE_HOVER := 1
const DRAKE_DIVE := 2
const DRAKE_LAND := 3
const DRAKE_GROUND := 4
var drake_phase := DRAKE_FLY
var drake_t := 0.0
var drake_fired := false
## grounded: the instance id of the last target it spat a fireball at
var drake_fired_at := 0
## picture only: wings tucked (0..1), the breath at its mouth (s left)
var drake_tuck := 0.0
var breath_t := 0.0
const BREATH_SHOW := 0.3
## Primal Aphid: a cone of pellets instead of a single shot.
var spread_cfg: Dictionary = {}
var targets_weakest := false
var presence_shift := 0
var summon_cfg: Dictionary = {}
var shoots := ""
var shoot_payload: Dictionary = {}
## Some units only ever pick fights with troops (Penny ignores buildings/towers).
var troops_only := false
## The airborne dragon's fire: a patch under and just ahead of it, 25 damage a
## second, ticked four times a second so it reads as burn.
## What counts as a "melee" air attacker for the hedgehog's reaction: a flyer with
## a short reach, i.e. one that has to come to it.
const MELEE_AIR_REACH := 1.2
const DRAGON_FIRE_DPS := 25.0
const DRAGON_FIRE_RADIUS := 2.0
const DRAGON_FIRE_TICK := 0.25
const DRAGON_FIRE_AHEAD := 0.7
const DRAGON_FIRE_BELOW := 1.1
var fire_tick := 0.0
## Penny: three swipes, then an invincible fading step-back and a quarter circle.
var dodge_cfg: Dictionary = {}
var swipes := 0
var dodging := false
var dodge_t := 0.0
var dodge_sign := 1.0
var dodge_picked := false
var dodge_center := Vector2.ZERO
var dodge_radius := 0.0
var dodge_start_r := 0.0
var dodge_angle0 := 0.0
## the leap that ends the dodge: air first, then whatever is closest
var jumping := false
## this leap is Penny's at a flyer (not the end of her circle): a cooldown follows
var jump_air := false
var jump_t := 0.0
var jump_from := Vector2.ZERO
var jump_to := Vector2.ZERO
var jump_victim: Node = null
var jump_dir := Vector2.RIGHT
## after the landing hit she rides the shove for a moment, so the push reads as
## coming from her jump rather than from the target sliding away on its own
## the grab: while carrying, the victim rides in front of her for the whole leap
var carrying := false
var carry_dir := Vector2.RIGHT
var carry_contact := 0.0
var invincible := false
## Laniakea: one greatsword, two swings. A ground target gets a wide cleave with
## a shove; a flyer in the leap window gets a jump and an overhead slam that
## carries on in a line behind it.
var sword_cfg: Dictionary = {}
var leaping := false
var leap_t := 0.0
var leap_from := Vector2.ZERO
var leap_to := Vector2.ZERO
var leap_dir := Vector2.RIGHT
var leap_victim: Node = null
## cosmetic timers for the two swings (the hits themselves land on one tick)
const SWING_SHOW := 0.22
const SLAM_SHOW := 0.28
var swing_t := 0.0
var swing_from := 0.0
var swing_to := 0.0
var slam_t := 0.0
var slam_len := 0.0
## Femme Fatale: a long needle. A far ground target gets a wind-up and a lunge
## that stops at needle range; up close it is a three hit combo (flick, stab,
## stab that recoils her).
var needle_cfg: Dictionary = {}
## 0 = not dashing, 1 = needle raised (wind-up), 2 = lunging
var dash_phase := 0
var dash_t := 0.0
var dash_dir := Vector2.RIGHT
var dash_victim: Node = null
var dash_left := 0.0
var needle_step := 0
var needle_target_id := 0
## cosmetic: the needle drawn in board space for a moment after each hit
const NEEDLE_SHOW := 0.2
var needle_t := 0.0
var needle_from := 0.0
var needle_to := 0.0
## The Lich: a scythe swept through an arc (card_db "scythe"; the picture
## reuses the cleave's swing_t / swing_from / swing_to), and the souls of every
## unit that dies while he stands ("souls"): soul_hp is the HP that died, and
## soul_wisps the ones still flying in to him (cosmetic: [from, age]).
var scythe_cfg: Dictionary = {}
var souls_cfg: Dictionary = {}
var soul_hp := 0.0
var soul_wisps: Array = []
const WISP_FLY := 0.7
## Untargetable: the arena's enemy queries skip these (Penny mid-dodge).
## the Wìkobòzowin moose: `gravity` (head down, then a pulse that pulls a cone
## of troops in) and `kick` (one hind-leg kick at a melee attacker behind it)
var gravity_cfg: Dictionary = {}
var grav_cd := 0.0
var grav_winding := false
var grav_t := 0.0
var grav_victim: Node = null
var grav_dir := Vector2.RIGHT
const GRAV_PULSE_SHOW := 0.45
var grav_pulse_t := 0.0
var kick_cfg: Dictionary = {}
var kick_cd := 0.0
var kick_foe: Node = null
var kick_dir := Vector2.LEFT
const KICK_SHOW := 0.3
var kick_t := 0.0

## The Shelled Nessie (card_db "ride"): `ferry` is her back (ferry.gd), null
## on everyone else. Her passenger is `boarding` while in the air (held, like
## Ammit's meal), then `riding`: untargetable, pinned to `mount`, fighting on
## from there with its body as wide as her shell (`own_radius` is its own) and
## its picture `seat_lift` pixels up. flip_t is the picture of a flipper slap.
var ferry: FERRY = null
var mount: Node = null
var riding := false
var boarding := false
var board_from := Vector2.ZERO
var board_after := 0.0
var own_radius := 0.0
var seat_lift := 0.0
var beam_color := Color(0, 0, 0, 0)
const FLIP_SHOW := 0.3
const FLIP_WINDUP := 0.35
var flip_t := 0.0

var untargetable := false
var is_b := false
var occupied_tiles: Array = []
var footprint: Array = [1, 1]
var summon_cd := 0.0
enum Status { NONE, SLOW, BURN, HASTE }
var status: int = Status.NONE
var slow_amount := 0.0
var slow_time := 0.0
## Haste (New Shoes): `haste_amount` faster for `haste_time` s. A status like
## the others: it replaces, and is replaced by, a slow or a burn.
var haste_amount := 0.0
var haste_time := 0.0
## Stun Grenade: seconds the blast at its death stuns every enemy troop within
## `grenade_radius` tiles (0: no grenade). Not a status, so it rides along with
## whatever status it has.
var grenade_stun := 0.0
var grenade_radius := 1.5
const BURN_RATE := 0.4
var burn_stack := 0.0
var burn_ticks := 0
var burn_max_ticks := 4
var burn_timer := 0.0
var burn_pulse := 0.0
## Poison is not a status: it is a counter that only ever goes up and never wears
## off. Every POISON_PERIOD seconds it deals POISON_MULT x the counter.
const POISON_PERIOD := 5.0
const POISON_MULT := 2.0
## buildings and towers take half of every poison tick
const POISON_BUILDING := 0.5
var poison := 0.0
var poison_timer := 0.0
## poison this unit's own melee hit adds (the spiderling's bite)
var poison_hit := 0.0
var boom_cfg: Dictionary = {}
var throw_cd := 0.0
var throw_dist := 0.0
var combo_hits := 0

var roll_cfg: Dictionary = {}
## The Valkyrie (card_db "charge"): after `delay` s moving without a break the
## horse charges at speed x speed_mult; charging, each enemy ground troop she
## reaches ahead of her takes `lance` once (lanced: instance id -> true, cleared
## when a charge starts), and her first blow on her target lands for `hit`.
## Stopping, a stun or a shove ends it and the count starts again.
var charge_cfg: Dictionary = {}
## Pistol Shrimp (card_db "recoil"): each snap fires a splash bubble and
## shoves the shrimp straight back from its target (`_snap`, `_recoil_room`).
## snap_t is the picture only: the claw shut and the flash at its tip.
var recoil_cfg: Dictionary = {}
## Ammit (card_db "gulp"): a melee hit on a troop under `below` HP grabs it
## instead (`_gulp`): `_tick_gulp` runs the bite, the fling, her regal sit and
## the swallow on gulp_s (seconds into it, of gulp time); `_gulp_pose` turns
## that into her picture. The victim is held + invincible + untargetable +
## swallowed (out of separation) and drawn turning and shrinking in the air.
## Bombardier Beetle (card_db "spray"): `_tick_spray` runs it. spray_phase 0
## walking (the abdomen swinging back first), 1 aiming, 2 spraying, 3 resting;
## spray_pose 0..1 is how far forward the abdomen is (the picture, and the
## wait before it walks or sprays).
var spray_cfg: Dictionary = {}
var spray_phase := 0
var spray_t := 0.0
var spray_pulse := 0.0
var spray_pose := 0.0
var spray_dir := Vector2.RIGHT
## Mantis Shrimp (card_db "punch"): the first _attack in reach starts the wind
## up (punch_charging, atk_cd = charge), the next lands it. punch_t is the
## picture of the blow.
var punch_cfg: Dictionary = {}
var punch_charging := false
var punch_t := 0.0
const PUNCH_SHOW := 0.3
var gulp_cfg: Dictionary = {}
var gulp_victim: Node = null
var gulp_s := -1.0
var gulp_from := Vector2.ZERO
var gulp_z := 0
## Set on a unit Ammit has in the air: arena.separate_units leaves it alone.
var swallowed := false
var snap_t := 0.0
const SNAP_SHOW := 0.3
var charging := false
var charge_timer := 0.0
var lanced := {}
## cosmetic: how far into the charging pose the picture is (0..1)
var charge_pose := 0.0
var roll_level := 0
var roll_timer := 0.0
var trail_t := 0.0
var moved_this_frame := false
## A water troop (`swims` on its card, on a board with water): it paths through
## the water and never steps onto land (arena.terrain).
var swimmer := false
## A water troop nothing can put ashore (card key "stays_afloat"), the last
## water it was in, and whether other water troops block it ("slips").
var afloat := false
var wet_at := Vector2.INF
## Any water troop: where it last was on the board (_keep_on_board).
var board_at := Vector2.INF
var slips := false
## A melee water troop (Mantis Shrimp, Dolphin, Nessie on her flippers)
## measures the shore exactly (terrain.wet_point), or something standing on the
## bank would hold it for good just out of reach. A ranged one has the range to
## spare and goes by the tile estimate (terrain.swim_gap).
var exact_shore := false
## A charge with a `grace` (the Dolphin) counts only while it gets somewhere:
## charge_mark is where it last had, charge_held how long it has been held up.
const CHARGE_PROGRESS := 0.12
var charge_mark := Vector2.INF
var charge_held := 0.0
## The Dolphin's jumps (charge.breach), picture only: seconds into the one
## under way (-1: none), the wait to the next, the splashes left [where, age].
const SPLASH_SHOW := 0.45
var breach_t := -1.0
var breach_wait := 0.0
var splashes: Array = []
## The Scuba Spearman (card "amphibian"): land and water both. spear_at is
## where his last spear struck and spear_cd the cooldown left then: its picture
## is reeled in from there as that runs out.
var amphibian := false
var spear_at := Vector2.INF
var spear_cd := 0.0
var has_projectile := false
var deploy_timer := 0.0
## The whole of this unit's landing (DEPLOY_DELAY, or the arena's longer
## FORWARD_DEPLOY_DELAY for a play on or past the river): the drop-in picture
## runs on it.
var deploy_total := DEPLOY_DELAY
## Still falling in (the stretched drop, FALL_TIME): left out of the enemy
## lists (arena.enemy_units / enemy_entities), so nothing targets or hits it.
var dropping := false
var hurt_frames := 0
var attack_stretch := 0.0
var attack_dir := Vector2.RIGHT


func setup(k: String, tm: int, ar: Node2D) -> void:
	kind = k
	team = tm
	arena = ar
	var d: Dictionary = DDCard.get_card(k)
	max_hp = float(d["hp"])
	hp = max_hp
	radius_t = float(d["radius"])
	speed = float(d["speed"])
	reach = float(d["reach"])
	interval = float(d["interval"])
	dmg = float(d["dmg"])
	splash = float(d["splash"])
	aggro = float(d["aggro"])
	stationary = bool(d["stationary"])
	lifetime = float(d["lifetime"])
	buildings_only = bool(d.get("buildings_only", false))
	cooldown_per_tile = float(d.get("cooldown_per_tile", 0.0))
	hits_air = bool(d.get("hits_air", false))
	if bool(d.get("flying_unit", false)):
		flying = true
	# a water troop keeps to the water, when this board has any (terrain.gd)
	swimmer = arena.swims(k) and not flying
	if d.has("ride"):
		ferry = FERRY.new()
		ferry.setup(self, d["ride"])
	afloat = swimmer and bool(d.get("stays_afloat", false))
	slips = swimmer and bool(d.get("slips", false))
	exact_shore = swimmer and DDCard.is_melee(k)
	amphibian = bool(d.get("amphibian", false)) and arena.terrain.active and not flying
	if swimmer or amphibian:
		# whatever moves it, _notification keeps it on the board (and in the
		# water, if it stays afloat)
		set_notify_local_transform(true)
	beam_color = d.get("beam_color", beam_color)
	roll_cfg = d.get("roll", {})
	charge_cfg = d.get("charge", {})
	recoil_cfg = d.get("recoil", {})
	gulp_cfg = d.get("gulp", {})
	spray_cfg = d.get("spray", {})
	punch_cfg = d.get("punch", {})
	boom_cfg = d.get("boomerang", {})
	curl_cfg = d.get("curl", {})
	guard_cfg = d.get("guard", {})
	staff_cfg = d.get("staff", {})
	chicken_cfg = d.get("chicken", {})
	kamikaze_cfg = d.get("kamikaze", {})
	drake_cfg = d.get("drake", {})
	spread_cfg = d.get("spread", {})
	burn_per_hit = float(d.get("burn", 0.0))
	targets_weakest = bool(d.get("targets_weakest", false))
	presence_shift = int(d.get("presence_shift", 0))
	summon_cfg = d.get("summon", {})
	if not summon_cfg.is_empty() and summon_cfg.has("spot"):
		# a hatchery is on the clock, not on alert: the first unit comes "first"
		# seconds after it is played (one interval in if not given). The summon
		# clock only starts once the deploy drop is over, so that is taken off.
		summon_cd = float(summon_cfg.get("interval", 12.0))
		if summon_cfg.has("first"):
			summon_cd = maxf(0.0, float(summon_cfg["first"]) - DEPLOY_DELAY)
	whip = bool(d.get("whip", false))
	spear_cfg = d.get("spear", {})
	devour_cfg = d.get("devour", {})
	gives_presence = not bool(d.get("no_presence", false))
	frog_cfg = d.get("frog", {})
	shield_cfg = d.get("shield", {})
	shield_hp = float(shield_cfg.get("hp", 0.0))
	dagger_cfg = d.get("dagger", {})
	pack_cfg = d.get("pack", {})
	trail_cfg = d.get("trail", {})
	ram_cfg = d.get("ram", {})
	wool_cfg = d.get("wool", {})
	thorns_cfg = d.get("thorns", {})
	cloak_cfg = d.get("cloak", {})
	if not cloak_cfg.is_empty():
		# he lands cloaked
		cloaked = true
		untargetable = true
		splashable = true
		cloak_fade = 1.0
	tumble_cfg = d.get("tumble", {})
	base_dmg = dmg
	base_interval = interval
	beam = bool(d.get("beam", false))
	ritual_cfg = d.get("ritual", {})
	if not ritual_cfg.is_empty():
		ritual_cd = float(ritual_cfg["every"])
		if ritual_cfg.has("first"):
			# the first ritual comes `first` s after she is played; the clock only
			# runs once the deploy drop is over, so that is taken off
			ritual_cd = maxf(0.0, float(ritual_cfg["first"]) - DEPLOY_DELAY)
	shoots = String(d.get("shoots", ""))
	shoot_payload = d.get("payload", {})
	troops_only = bool(d.get("troops_only", false))
	dodge_cfg = d.get("dodge", {})
	sword_cfg = d.get("greatsword", {})
	scythe_cfg = d.get("scythe", {})
	souls_cfg = d.get("souls", {})
	needle_cfg = d.get("needle", {})
	gravity_cfg = d.get("gravity", {})
	kick_cfg = d.get("kick", {})
	poison_hit = float(d.get("poison", 0.0))
	footprint = d.get("footprint", [1, 1])
	is_b = String(d.get("type", "troop")) == "building"
	ground_speed = speed
	ground_reach = reach
	deploy_timer = DEPLOY_DELAY
	deploy_total = DEPLOY_DELAY
	dropping = true
	state = S.IDLE if stationary else S.APPROACH
	z_index = 5
	if not tumble_cfg.is_empty():
		# no drop: it comes in rolling, from the tile it was cast on
		deploy_timer = 0.0
		deploy_total = 0.0
		# forward is one row nearer the enemy, in the board's own screen space
		var ahead: Vector2 = arena.tile_center(1.0, 9.0) - arena.tile_center(1.0, 10.0)
		tumble_dir = ahead.normalized() * (1.0 if team == 0 else -1.0)
		curl_pose = 1.0
		_start_tumble()


func is_building() -> bool:
	return is_b or stationary


func is_tower() -> bool:
	return false


func is_airborne() -> bool:
	return flying


func is_alive_unit() -> bool:
	return not dead and hp > 0.0


func get_radius_t() -> float:
	return radius_t


## An upgraded card's body (arena.deploy, after spawning): its card's own
## "upgrade" fields if it has them (DDCard.upgraded), else HP and damage times m.
func apply_upgrade(m: float) -> void:
	var own: Dictionary = DDCard.get_card(kind).get("upgrade", {})
	if not own.is_empty():
		for k in own:
			if k == "hp":
				var frac := hp / maxf(1.0, max_hp)
				max_hp = float(own[k])
				hp = max_hp * frac
			elif get(k) != null:
				set(k, own[k])
		return
	max_hp *= m
	hp *= m
	dmg *= m
	# Enkidu takes this back up when his spear returns
	base_dmg *= m
	burn_per_hit *= m
	upgrade_by *= m
	var better: Dictionary = DDCard.get_card(kind).get("upgraded_payload", {})
	if not better.is_empty():
		# figures the card gives outright (the Magma Whelp's burn)
		shoot_payload = shoot_payload.merged(better, true)


## One of the card's other damage figures (the Valkyrie's charge, the Goat
## Rider's ram, the Snowman's meltdown), as this copy lands it. Not worked out
## from `dmg`: some cards have none, and Enkidu's changes with what he holds.
func _as_upgraded(amount: float) -> float:
	return amount * upgrade_by


# ------------------------------------------------------------------- primitives

func apply_impulse(dir: Vector2, tiles: float, duration: float) -> void:
	# a rider holds its seat (its own recoil included): shoves move the carrier
	if is_b or riding:
		return
	# buildings are planted: shoves do nothing to them
	if dead or duration <= 0.0 or is_b:
		return
	knock_vel = dir.normalized() * (tiles * arena.TILE / duration)
	knock_time = duration
	state = S.SLIDING
	stunned = 0.0
	atk_cd = maxf(atk_cd, duration)
	# a shove breaks the moose's head-down wind-up
	grav_winding = false
	_end_charge()
	if not roll_cfg.is_empty():
		roll_level = 0
		roll_timer = 0.0
		speed = ground_speed


## Only one status can be active; the newest one replaces whatever was there.
func clear_status() -> void:
	status = Status.NONE
	slow_amount = 0.0
	slow_time = 0.0
	haste_amount = 0.0
	haste_time = 0.0
	burn_stack = 0.0
	burn_ticks = 0
	burn_timer = 0.0


func slow(amount: float, seconds: float) -> void:
	if dead or amount <= 0.0:
		return
	if status != Status.SLOW:
		burn_stack = 0.0
		burn_ticks = 0
		burn_timer = 0.0
		haste_amount = 0.0
		haste_time = 0.0
	status = Status.SLOW
	slow_amount = amount
	slow_time = maxf(slow_time, seconds)


## Haste: `amount` faster (0.3 = 30 %) for `seconds`, replacing any slow or burn.
func haste(amount: float, seconds: float) -> void:
	if dead or amount <= 0.0:
		return
	if status != Status.HASTE:
		clear_status()
	status = Status.HASTE
	haste_amount = maxf(haste_amount, amount)
	haste_time = maxf(haste_time, seconds)


## What the status does to walking speed: a slow takes its share off, a haste
## adds its share (1.0 with neither).
func _speed_mult() -> float:
	if status == Status.HASTE:
		return 1.0 + haste_amount
	return 1.0 - (slow_amount if status == Status.SLOW else 0.0)


## Burn: a stack that eats BURN_RATE (40 %) of itself per second. Four seconds without a
## fresh application and the whole thing goes out.
func apply_burn(amount: float, max_ticks: int = 4) -> void:
	if dead or amount <= 0.0:
		return
	if status != Status.BURN:
		slow_amount = 0.0
		slow_time = 0.0
		haste_amount = 0.0
		haste_time = 0.0
		burn_timer = 1.0
	status = Status.BURN
	burn_stack += amount
	burn_ticks = 0
	burn_max_ticks = maxi(max_ticks, 1)


## Poison stacks without limit and is never cleared. The first dose starts the
## five second clock; later doses just raise what the next tick will cost.
func add_poison(amount: float) -> void:
	if dead or amount <= 0.0:
		return
	if poison <= 0.0:
		poison_timer = POISON_PERIOD
	poison += amount


func catch_projectile() -> void:
	has_projectile = false
	atk_cd = 0.0
	if not boom_cfg.is_empty():
		throw_cd = cooldown_per_tile * throw_dist


## Drawn once per displayed frame, not once per physics tick: the tick only
## marks it (_redraw_due) and _process asks for the redraw. When a slow frame
## makes Godot run several ticks to catch up, a crowd is then still drawn once,
## instead of once per tick, which made each frame slower still.
## In a crowd the pose is also redrawn less often: past CROWD_STEP units on
## the board every second frame, past twice that every third, the units taking
## turns by instance id so the work is spread over the frames. Movement stays
## smooth (the position moves without a redraw); only the pose animation steps
## at 30 / 20 fps. A unit is always drawn on its first frame.
const CROWD_STEP := 50
var _redraw_due := false
var _drawn_once := false


func _process(_delta: float) -> void:
	if not _redraw_due:
		return
	if _drawn_once:
		var every: int = clampi(int(ceil(float(arena.units.size()) / float(CROWD_STEP))), 1, 3)
		if every > 1 and (Engine.get_process_frames() + get_instance_id()) % every != 0:
			return
	_drawn_once = true
	_redraw_due = false
	queue_redraw()


func sim_tick(delta: float) -> void:
	if dead:
		if corpse_t > 0.0:
			# the male mantis's body: out of the fight, it lies there and fades
			corpse_t = maxf(0.0, corpse_t - delta)
			modulate.a = clampf(corpse_t / 0.8, 0.0, 1.0)
			if corpse_t <= 0.0:
				queue_free()
		return
	if held:
		if boarding and not _mount_alive():
			# the back it was jumping at left the board without dying
			abort_hop()
		# the male mantis while his mate is in the air: frozen where he stands
		clock += delta
		_redraw_due = true
		return
	if riding:
		_keep_seat()
	if swimmer or amphibian:
		_keep_in_bounds()
	if ferry != null:
		flip_t = maxf(0.0, flip_t - delta)
	moved_this_frame = false
	clock += delta
	age += delta
	if hurt_frames > 0:
		hurt_frames -= 1
	if attack_stretch > 0.0:
		attack_stretch = maxf(0.0, attack_stretch - delta)
	if not thorns_cfg.is_empty():
		# picture only: up on the back legs while it stands at its building
		stand_pose = move_toward(stand_pose, 1.0 if state == S.ATTACK else 0.0, delta / STAND_TIME)
		prick_t = maxf(0.0, prick_t - delta)
	if not cloak_cfg.is_empty():
		_tick_cloak(delta)
	if not tumble_cfg.is_empty():
		# picture only: curled up while it rolls, uncurling after
		curl_pose = move_toward(curl_pose, 1.0 if tumbling else 0.0, delta / CURL_TIME)
	flash = maxf(0.0, flash - delta * 5.0)
	if poison > 0.0:
		poison_timer -= delta
		if poison_timer <= 0.0:
			poison_timer += POISON_PERIOD
			arena.deal_damage(self, poison * POISON_MULT * (POISON_BUILDING if is_building() else 1.0), position, null, true)
			if dead:
				return
	if drone_team >= 0:
		# a bite a second from inside: like poison, it gets past a shield
		drone_timer -= delta
		if drone_timer <= 0.0:
			drone_timer += 1.0
			# take_damage tallies the bite (drone_biting) before any death, so
			# the parasite that bursts out counts the killing bite too
			drone_biting = true
			arena.deal_damage(self, arena.DRONE_DPS, position, null, true)
			drone_biting = false
			if dead:
				return
	if regen_t > 0.0:
		regen_t = maxf(0.0, regen_t - delta)
		hp = minf(max_hp, hp + regen_rate * delta)
	if gulp_s >= 0.0:
		# Ammit with a meal in the air: nothing else (not a stun, not a shove)
		# until it is down
		_tick_gulp(delta)
		_redraw_due = true
		return
	swing_t = maxf(0.0, swing_t - delta)
	slam_t = maxf(0.0, slam_t - delta)
	if not charge_cfg.is_empty():
		charge_pose = move_toward(charge_pose, 1.0 if charging else 0.0, delta * 4.0)
		if charge_cfg.has("breach"):
			_tick_breach(delta)
	if not soul_wisps.is_empty():
		for w in soul_wisps:
			w[1] = float(w[1]) + delta
		soul_wisps = soul_wisps.filter(func(w): return float(w[1]) < WISP_FLY)
	staff_anim_t = maxf(0.0, staff_anim_t - delta)
	beam_t = maxf(0.0, beam_t - delta)
	cloak_t = maxf(0.0, cloak_t - delta)
	whip_t = maxf(0.0, whip_t - delta)
	poke_t = maxf(0.0, poke_t - delta)
	stab_t = maxf(0.0, stab_t - delta)
	ram_t = maxf(0.0, ram_t - delta)
	snap_t = maxf(0.0, snap_t - delta)
	punch_t = maxf(0.0, punch_t - delta)
	chop_t = maxf(0.0, chop_t - delta)
	puff_t = maxf(0.0, puff_t - delta)
	grav_pulse_t = maxf(0.0, grav_pulse_t - delta)
	kick_t = maxf(0.0, kick_t - delta)
	shield_hit_t = maxf(0.0, shield_hit_t - delta)
	if spear_away > 0.0:
		# the spear comes back on the clock, whatever he is doing
		spear_away = maxf(0.0, spear_away - delta)
		if spear_away <= 0.0:
			_spear_back()
	if rage_t > 0.0:
		# the rage runs its clock and heals him through stuns and shoves alike
		rage_t = maxf(0.0, rage_t - delta)
		# (a rage with no regen, the mantis's, must not clamp away her overheal)
		if rage_regen > 0.0:
			hp = minf(max_hp, hp + rage_regen * delta)
		if rage_t <= 0.0:
			speed = ground_speed
	needle_t = maxf(0.0, needle_t - delta)
	claw_t = maxf(0.0, claw_t - delta)
	if devour_phase != 0:
		# committed like a leap: stuns and shoves wait until she has eaten
		_tick_devour(delta)
		_redraw_due = true
		return
	if dash_phase != 0:
		# a stun or a shove knocks her out of it; otherwise the dash runs to its end
		if stunned > 0.0 or knock_time > 0.0 or arena.match_over:
			dash_phase = 0
			dash_victim = null
		else:
			_tick_dash(delta)
			_redraw_due = true
			return
	if leaping:
		# committed: once he is off the ground the slam is coming
		_tick_leap(delta)
		_redraw_due = true
		return
	if frog_leaping:
		# the frog's leap is committed too: stuns and shoves wait for the landing
		_tick_frog_leap(delta)
		_redraw_due = true
		return
	if dodging or jumping:
		if jumping:
			_tick_jump(delta)
		else:
			_tick_dodge(delta)
		_redraw_due = true
		return
	if lifetime > 0.0:
		# Clash-Royale style decay: a building bleeds its whole HP bar away over
		# its lifetime, so it always dies on the timer unless something kills it
		# sooner. The rate is max_hp / lifetime per second.
		if is_building():
			hp = maxf(0.0, hp - max_hp / lifetime * delta)
			if hp <= 0.0:
				_die()
				return
		if age >= lifetime:
			_die()
			return
	if arena.match_over:
		_redraw_due = true
		return
	if dropping and (rises or deploy_timer <= 0.0 or deploy_total - deploy_timer >= FALL_TIME):
		# landed (or never dropped: a summon set down at once, a skeleton rising)
		dropping = false
		arena.roster_ver += 1
		# set down in the jelly's still water: rings spread out (picture only)
		if not flying and arena.terrain.active and arena.terrain.wading(position):
			arena.spawn_ripple(position)
	if deploy_timer > 0.0:
		deploy_timer = maxf(0.0, deploy_timer - delta)
		_redraw_due = true
		return
	if tumbling:
		# the roll owns the tick: no stun, shove or target while it lasts
		_tick_tumble(delta)
		_redraw_due = true
		return

	if ferry != null:
		# before the stun and shove returns: a jump under way always lands
		ferry.tick(delta)

	if not pack.is_empty() and _pack_leader() == self:
		# the pack's shared brain runs once a tick, on whichever wolf leads it,
		# stunned or not
		_tick_pack(delta)

	if stunned > 0.0:
		stunned = maxf(0.0, stunned - delta)
		# a stun breaks the Valkyrie's charge too
		_end_charge()
		# and a beetle's spray, and a mantis shrimp's wind-up
		if spray_phase != 0:
			spray_phase = 0
		punch_charging = false
		# and the moose's head-down wind-up: no pulse
		grav_winding = false
		# a stun breaks Slate's charge: he starts again from a standstill
		if not roll_cfg.is_empty() and (roll_level > 0 or roll_timer > 0.0):
			roll_level = 0
			roll_timer = 0.0
			speed = ground_speed
		# a stunned unit can still be carried by an impulse (boulder knockback)
		if knock_time > 0.0:
			knock_time = maxf(0.0, knock_time - delta)
			position += knock_vel * delta
			if knock_time <= 0.0:
				knock_vel = Vector2.ZERO
		if stunned <= 0.0:
			if kind == "dragon" and hp <= max_hp * 0.5 and hp > 0.0:
				_take_off()
			state = S.IDLE if stationary else S.APPROACH
		_redraw_due = true
		return

	if knock_time > 0.0:
		knock_time = maxf(0.0, knock_time - delta)
		position += knock_vel * delta
		if knock_time <= 0.0:
			knock_vel = Vector2.ZERO
			state = S.IDLE if stationary else S.APPROACH
		_redraw_due = true
		return

	atk_cd = maxf(0.0, atk_cd - delta)
	throw_cd = maxf(0.0, throw_cd - delta)
	grav_cd = maxf(0.0, grav_cd - delta)
	kick_cd = maxf(0.0, kick_cd - delta)

	if burn_pulse > 0.0:
		burn_pulse = maxf(0.0, burn_pulse - delta * 1.7)
	if status == Status.BURN:
		burn_timer -= delta
		if burn_timer <= 0.0:
			burn_timer += 1.0
			var tick_dmg := floorf(burn_stack * BURN_RATE)
			if tick_dmg <= 0.0:
				clear_status()
			else:
				burn_stack = maxf(0.0, burn_stack - tick_dmg)
				burn_ticks += 1
				burn_pulse = 1.0
				arena.deal_damage(self, tick_dmg, position, null, true)
				if dead or burn_ticks >= burn_max_ticks or burn_stack <= 0.0:
					clear_status()
	elif status == Status.SLOW:
		slow_time = maxf(0.0, slow_time - delta)
		if slow_time <= 0.0:
			clear_status()
	elif status == Status.HASTE:
		haste_time = maxf(0.0, haste_time - delta)
		if haste_time <= 0.0:
			clear_status()
	if not flying and not swimmer and not amphibian and not riding and not stationary and arena.terrain.active and arena.terrain.wading(position):
		_wade()

	if not devour_cfg.is_empty() and not devoured and _mate_ready_to_eat():
		_start_devour()
		_redraw_due = true
		return

	if not summon_cfg.is_empty():
		_tick_summon(delta)
	if not ritual_cfg.is_empty():
		_tick_ritual(delta)

	# a spartan's shield: the whelp's curl rules, but he keeps fighting behind it
	if not shield_cfg.is_empty() and shield_hp > 0.0:
		shield_calm = maxf(0.0, shield_calm - delta)
		if _enemy_unit_within(float(shield_cfg["sense"])):
			shield_up = true
		elif shield_up and shield_calm <= 0.0:
			shield_up = false

	# the obsidian whelp: curled while an enemy unit is close or it was hit in the
	# last `calm` seconds; curled, it does nothing but sit there
	if not guard_cfg.is_empty():
		guard_calm = maxf(0.0, guard_calm - delta)
		if _enemy_unit_within(float(guard_cfg["sense"])):
			curled = true
		elif curled and guard_calm <= 0.0:
			curled = false
		if curled:
			state = S.IDLE
			target = null
			_redraw_due = true
			return

	# a balled-up hedgehog holds its ground while anything is inside thorn reach;
	# once nothing is, it uncurls and walks again
	if not curl_cfg.is_empty() and curled:
		if _enemy_within(float(curl_cfg["thorn_range"])) == null:
			curled = false
		else:
			state = S.IDLE
			_redraw_due = true
			return

	if kind == "dragon" and not flying and hp <= max_hp * 0.5 and hp > 0.0:
		_take_off()

	if not drake_cfg.is_empty():
		# the Azure Drake picks its own targets in every phase
		_tick_drake(delta)
		_redraw_due = true
		return

	# a turned alchemist only has eyes for structures; _acquire enforces it, so
	# the nearest tower *or* building is what he charges

	if target == null or not _target_valid(target):
		target = _acquire()
	elif atk_cd <= 0.0 and targets_weakest:
		target = _acquire()

	if kind == "dragon" and flying:
		# airborne it never claws or bites: fire pours straight down while it flies
		# at the tower, then it hovers over it and keeps pouring
		_tick_fire_breath(delta)
		if target != null and is_instance_valid(target) and not target.dead:
			# it flies until its fire is landing on the target, not just until it
			# is close: that is how it burns a tower it is attacking
			var fire_gap: float = arena.tiles_between(dragon_fire_point(), target.position)
			state = S.APPROACH if fire_gap > 1.5 else S.IDLE
			if state == S.APPROACH:
				# fly to the spot where the fire, not the body, lands on the target
				var want: Vector2 = target.position - Vector2(facing * DRAGON_FIRE_AHEAD, DRAGON_FIRE_BELOW) * arena.TILE
				_move(delta, want)
		_redraw_due = true
		return
	elif atk_cd <= 0.0:
		var cand: Node = _acquire()
		if cand != null and cand.get_instance_id() != target.get_instance_id():
			var d_new: float = arena.tiles_between(position, cand.position)
			var d_old: float = arena.tiles_between(position, target.position)
			if d_new < d_old - 0.3 or cand == arena.insult_target(self) \
					or (exact_shore and not _reachable(target) and not _in_reach(target)):
				target = cand

	if target == null and not stationary:
		# nothing worth shooting: advance on the nearest enemy tower rather than
		# standing in the open waiting for someone to walk into range
		target = arena.swim_tower(team, position, radius_t, reach) if swimmer else arena.nearest_enemy_tower(team, position)
	if target == null:
		state = S.IDLE if stationary else S.APPROACH
		_redraw_due = true
		return

	var gap: float = arena.gap_between(position, target.position, radius_t, float(target.get_radius_t()))
	if not kamikaze_cfg.is_empty() and airborne:
		# airborne: first the climb straight up, on the spot; then it dives at
		# whatever it picked and bursts on contact
		if takeoff_t > 0.0:
			takeoff_t = maxf(0.0, takeoff_t - delta)
			state = S.APPROACH
			if takeoff_t <= 0.0:
				dive_dist0 = maxf(1.0, position.distance_to(target.position))
			_redraw_due = true
			return
		if gap <= reach:
			_burst()
			return
		state = S.APPROACH
		speed = ground_speed * float(kamikaze_cfg.get("speed_mult", 1.0))
		_move(delta)
		_redraw_due = true
		return
	if phase2:
		if gap <= 0.35:
			_explode()
			return
		_move(delta)
		_redraw_due = true
		return
	if stationary:
		state = S.IDLE
		_redraw_due = true
		return
	if not dodge_cfg.is_empty() and bool(dodge_cfg.get("air_first", false)):
		if _tick_penny_air(delta):
			_redraw_due = true
			return
		# she may have let a flyer go for another target: measure to that one
		gap = arena.gap_between(position, target.position, radius_t, float(target.get_radius_t()))
	if not kick_cfg.is_empty() and _tick_kick():
		_redraw_due = true
		return
	if not gravity_cfg.is_empty() and _tick_gravity(delta):
		_redraw_due = true
		return
	if not sword_cfg.is_empty():
		# Laniakea picks his own target and his own swing every tick
		_tick_greatsword(delta)
		_redraw_due = true
		return
	if not needle_cfg.is_empty():
		_tick_needle(delta)
		_redraw_due = true
		return
	if not staff_cfg.is_empty():
		_tick_staff(delta, gap)
		_redraw_due = true
		return
	if not cloak_cfg.is_empty():
		_tick_assassin(delta, gap)
		_redraw_due = true
		return
	if not spray_cfg.is_empty():
		_tick_spray(delta, gap)
		_redraw_due = true
		return
	if not frog_cfg.is_empty():
		_tick_frog(delta)
		_redraw_due = true
		return
	if not spear_cfg.is_empty() and _try_throw():
		_redraw_due = true
		return
	if not pack.is_empty() and not riding:
		_tick_wolf(delta)
		_redraw_due = true
		return
	if not trail_cfg.is_empty():
		_tick_ant(delta)
		_redraw_due = true
		return
	if not curl_cfg.is_empty() and not curled and gap <= reach:
		# a hedgehog has no jab: getting into reach is the cue to ball up
		_curl()
		_redraw_due = true
		return
	if gap <= reach:
		state = S.ATTACK
		_attack()
	elif not boom_cfg.is_empty() and has_projectile:
		state = S.IDLE
	else:
		state = S.APPROACH
		# out of reach: a wind-up is lost
		punch_charging = false
		if ferry != null:
			ferry.consider_shore(target)
		_move(delta)
		_tick_roll(delta)
		_tick_charge(delta)
	_redraw_due = true


## The Valkyrie on the move: the count to the charge, then the lance through
## every enemy ground troop she reaches ahead of her. A tick spent not moving
## (blocked, waiting, attacking) ends the charge and restarts the count.
func _tick_charge(delta: float) -> void:
	if charge_cfg.is_empty():
		return
	if not moved_this_frame:
		_end_charge()
		return
	if charge_cfg.has("grace") and not _getting_somewhere(delta):
		return
	if not charging:
		charge_timer += delta
		if charge_timer >= float(charge_cfg["delay"]) - 0.0001:
			charging = true
			lanced.clear()
			speed = ground_speed * float(charge_cfg["speed_mult"])
		return
	if not charge_cfg.has("lance"):
		return
	var ahead := Vector2(facing, 0.0)
	if target != null and is_instance_valid(target):
		var to: Vector2 = target.position - position
		if to.length() > 0.01:
			ahead = to.normalized()
	for e in arena.area_units(team):
		if not is_instance_valid(e) or e.dead or e.get("flying") == true or e.is_building():
			continue
		var id: int = e.get_instance_id()
		if lanced.has(id):
			continue
		if (e.position - position).dot(ahead) <= 0.0:
			continue
		if arena.gap_between(position, e.position, radius_t, float(e.get_radius_t())) > float(charge_cfg["reach"]):
			continue
		lanced[id] = true
		_mark_attack()
		arena.deal_damage(e, _as_upgraded(float(charge_cfg["lance"])), position, self)


## Trying to swim is not swimming: whether it has got CHARGE_PROGRESS tiles on
## in the last `grace` s (the end of the water, a body in the way). If not, the
## charge and the count are lost until it does.
func _getting_somewhere(delta: float) -> bool:
	if charge_mark == Vector2.INF or arena.tiles_between(position, charge_mark) >= CHARGE_PROGRESS:
		charge_mark = position
		charge_held = 0.0
		return true
	charge_held += delta
	if charge_held < float(charge_cfg["grace"]):
		return true
	_end_charge()
	return false


## The Dolphin's jumps: the first as the charge starts, then one every `every`
## s while it lasts. One begun always comes down, with a splash at both ends.
func _tick_breach(delta: float) -> void:
	var br: Dictionary = charge_cfg["breach"]
	if not splashes.is_empty():
		for s in splashes:
			s[1] = float(s[1]) + delta
		splashes = splashes.filter(func(s): return float(s[1]) < SPLASH_SHOW)
	if breach_t >= 0.0:
		breach_t += delta
		if breach_t >= float(br["time"]):
			breach_t = -1.0
			splashes.append([position, 0.0])
	if not charging:
		breach_wait = 0.0
		return
	breach_wait -= delta
	if breach_wait <= 0.0001:
		breach_wait += float(br["every"])
		breach_t = 0.0
		splashes.append([position, 0.0])


## How high a jump has it, 0..1.
func breach_height() -> float:
	if breach_t < 0.0:
		return 0.0
	var k: float = clampf(breach_t / float(charge_cfg["breach"]["time"]), 0.0, 1.0)
	return 4.0 * k * (1.0 - k)


## A troop that stays afloat, moved onto land (a shove, a pull, the crowd):
## it slides along the water's edge instead, the way _gate_step slides a step.
func _keep_afloat() -> void:
	var at := position
	if arena.terrain.swim_ok(at):
		wet_at = at
		return
	if wet_at == Vector2.INF or not arena.terrain.swim_ok(wet_at):
		return
	for p in [Vector2(at.x, wet_at.y), Vector2(wet_at.x, at.y)]:
		if arena.terrain.swim_ok(p):
			wet_at = p
			break
	position = wet_at


func _keep_in_bounds() -> void:
	if afloat:
		_keep_afloat()
	_keep_on_board()


## A water troop moved over the board's edge (a recoil, a shove, the crowd, a
## grab, a pull) slides along it instead: along whichever axis keeps it in the
## water, as _gate_step would, else it stops where it was.
func _keep_on_board() -> void:
	var at := position
	if arena.valid_tile(arena.tile_of(at)):
		board_at = at
		return
	if board_at == Vector2.INF:
		# it has never been on the board: it swims on (terrain.nearest_swim_tile)
		return
	var to := board_at
	# in the water it only slides along water; ashore, along the land as well
	var wet: bool = swimmer and arena.terrain.swim_ok(board_at)
	for p in [Vector2(at.x, board_at.y), Vector2(board_at.x, at.y)]:
		if arena.valid_tile(arena.tile_of(p)) and (not wet or arena.terrain.swim_ok(p)):
			to = p
			break
	board_at = to
	position = to


## Picture only: how far round the Valkyrie's overhead twirl is, in turns, or
## -1 for none. Walking up to the charge she twirls twice over its `delay`;
## at a building, once between blows, starting after the strike has shown.
func _valk_twirl() -> float:
	if charging or charge_pose > 0.05:
		return -1.0
	if state == S.ATTACK and interval > 0.0:
		var since: float = 1.0 - clampf(atk_cd / interval, 0.0, 1.0)
		if since < 0.2:
			return -1.0
		return (since - 0.2) / 0.8
	if state == S.APPROACH and charge_timer > 0.0:
		return clampf(charge_timer / float(charge_cfg["delay"]), 0.0, 1.0) * 2.0
	return -1.0


func _end_charge() -> void:
	if charge_cfg.is_empty() or (not charging and charge_timer <= 0.0):
		return
	charging = false
	charge_timer = 0.0
	speed = ground_speed


## Wading in the jelly's flood: Slow while in it, refreshed every tick. The
## water puts a burn out (one status at a time: the Slow replaces it); a
## stronger slow already on it is kept.
func _wade() -> void:
	if status == Status.SLOW and slow_amount >= arena.WADE_SLOW:
		slow_time = maxf(slow_time, arena.WADE_TIME)
		return
	slow(arena.WADE_SLOW, arena.WADE_TIME)


## The next point on the way to `goal`: over a bridge for a ground troop,
## through the water for a water troop.
func _waypoint(goal: Vector2) -> Vector2:
	if swimmer:
		if exact_shore:
			return arena.terrain.swim_point(position, arena.terrain.wet_point(goal), true)
		return arena.terrain.swim_point(position, goal)
	if amphibian:
		# no bridge needed
		return arena.around_towers(position, goal, radius_t, target)
	return arena.around_towers(position, arena.route_point(position, goal), radius_t, target)


## After a step from `old`: a water troop may not climb out onto land, and (on a
## board with water) a ground troop may not walk into the river. Blocked, it
## slides along whichever axis is still open, or stays. Shoves and leaps are not
## gated; a body put somewhere it should not be walks out freely.
func _gate_step(old: Vector2) -> void:
	if flying or not arena.terrain.active:
		return
	if _can_stand(position) or not _can_stand(old):
		return
	var step := position - old
	for p in [old + Vector2(step.x, 0.0), old + Vector2(0.0, step.y)]:
		if _can_stand(p):
			position = p
			return
	position = old


func _can_stand(at: Vector2) -> bool:
	if swimmer:
		return arena.terrain.swim_ok(at)
	if amphibian:
		return arena.valid_tile(arena.tile_of(at))
	return _ground_ok(at)


func _move(delta: float, at: Vector2 = Vector2.INF) -> void:
	if riding:
		# it goes where it is carried
		if _mount_alive():
			facing = mount.facing
		return
	var goal: Vector2 = target.position if at == Vector2.INF else at
	var wp := goal
	if not flying:
		wp = _waypoint(goal)
	var dir := wp - position
	if dir.length() < 1.0:
		dir = goal - position
	if dir.length() < 0.001:
		return
	dir = dir.normalized()
	if absf(dir.x) > 0.05:
		facing = signf(dir.x)
	var spd := speed * _speed_mult()
	if shield_up:
		spd *= float(shield_cfg["move_mult"])
	var old := position
	position += dir * spd * arena.TILE * delta
	_gate_step(old)
	move_dir = dir
	moved_this_frame = true


func _tick_roll(delta: float) -> void:
	if roll_cfg.is_empty():
		return
	if not moved_this_frame:
		roll_timer = 0.0
		return
	roll_timer += delta
	var max_level := int(roll_cfg["max_level"])
	if roll_level < max_level and roll_timer >= float(roll_cfg["interval"]):
		roll_timer = 0.0
		roll_level += 1
		speed = ground_speed * DDMath.pow(float(roll_cfg["speed_mult"]), float(roll_level))
	if roll_level >= max_level:
		trail_t -= delta
		if trail_t <= 0.0:
			trail_t = 0.11
			arena.spawn_trail(position, facing, team)


func _attack() -> void:
	# a shooter whose shot is all payload (the Magma Whelp's burn) still fires
	if atk_cd > 0.0 or (dmg <= 0.0 and (shoots == "" or shoot_payload.is_empty())):
		return
	if not boom_cfg.is_empty():
		_attack_fu()
		return
	if not scythe_cfg.is_empty():
		_reap()
		return
	if not punch_cfg.is_empty():
		_attack_punch()
		return
	if not chicken_cfg.is_empty():
		_attack_chicken()
		return
	if not spread_cfg.is_empty():
		_attack_spread()
		return
	if not shield_cfg.is_empty():
		_attack_spartan()
		return
	if not devour_cfg.is_empty():
		_attack_mantis()
		return
	if shoots != "":
		_mark_attack()
		atk_cd = interval
		if not recoil_cfg.is_empty():
			_snap()
			return
		if shoots == "harpoon":
			_face(target)
			spear_at = Vector2.INF
		arena.spawn_projectile(position, target.position, team, dmg, 0.0, shoots,
			get_instance_id(), "bolt", false, self, 950.0, target, shoot_payload)
		return
	var dist: float = arena.tiles_between(position, target.position)
	atk_cd = interval + cooldown_per_tile * dist
	if absf(target.position.x - position.x) > 1.0:
		facing = signf(target.position.x - position.x)
	var hit_dmg := dmg
	if not ram_cfg.is_empty():
		# the goat rams each new target once; the tomahawk does the rest
		var tid: int = target.get_instance_id()
		if not rammed.has(tid):
			rammed[tid] = true
			hit_dmg = _as_upgraded(float(ram_cfg["dmg"]))
			ram_t = RAM_SHOW
			arena.shake(2.5)
		else:
			chop_t = CHOP_SHOW
	if not charge_cfg.is_empty():
		# she arrives at a gallop: the first blow is the charge's
		if charging:
			if charge_cfg.has("hit_mult"):
				# of its own damage, so an upgraded copy's charge is raised too
				hit_dmg = dmg * float(charge_cfg["hit_mult"])
				splashes.append([position, 0.0])
			else:
				hit_dmg = _as_upgraded(float(charge_cfg["hit"]))
			arena.shake(2.5)
		_end_charge()
	if not roll_cfg.is_empty() and roll_level > 0:
		hit_dmg = dmg * (1.0 + float(roll_cfg["damage_bonus"]) * float(roll_level))
		roll_level = 0
		roll_timer = 0.0
		speed = ground_speed
	_mark_attack()
	if not gulp_cfg.is_empty():
		var meal: Node = target
		if target is DDUnit and target.ferry != null and target.ferry.carrying():
			# the rider takes it instead: it is the one plucked off her back
			meal = target.ferry.rider
		if _can_gulp(meal):
			_gulp(meal)
			return
	if ferry != null and ferry.flippers:
		flip_t = FLIP_SHOW
	if kind == "mantis":
		claw_t = CLAW_SHOW
	if whip:
		# Gilgamesh's snake: the hit is instant, this is only its picture
		whip_t = WHIP_SHOW
		whip_to = target.position
		if target.get("flying") == true:
			whip_to.y -= 18.0
	if beam:
		# the Nekomancer's beam: the hit is instant, this is only its picture
		beam_t = BEAM_SHOW
		beam_to = target.position
		if target.get("flying") == true:
			beam_to.y -= 18.0
	if splash > 0.0:
		arena.reserve_damage(get_instance_id(), target, hit_dmg)
		arena.spawn_projectile(position, target.position, team, hit_dmg, splash, kind, get_instance_id())
	else:
		if arena.can_damage(target):
			arena.reserve_damage(get_instance_id(), target, hit_dmg)
			arena.deal_damage(target, hit_dmg, position, self)
			arena.release_reservation(get_instance_id())
			if poison_hit > 0.0 and is_instance_valid(target) and target.has_method("add_poison"):
				target.add_poison(poison_hit)
	if not dodge_cfg.is_empty() and not dodging:
		swipes += 1
		if swipes >= int(dodge_cfg["after_hits"]):
			_begin_dodge()


## The Bombardier Beetle, every tick it is not stunned or shoved. Walking, it
## first swings its abdomen back if it is forward. In reach it swings it
## forward (`aim`), then sprays for `time` s: a pulse every `interval` s hits
## and burns everything on the ground in the cone, and the spray pushes it
## back `push` tiles in all. Then `rest` s, and again if anything is still in
## reach; if nothing is, back to walking.
func _tick_spray(delta: float, gap: float) -> void:
	var swing: float = delta / maxf(0.05, float(spray_cfg.get("aim", 0.3)))
	var in_reach: bool = target != null and is_instance_valid(target) and gap <= reach
	if in_reach and absf(target.position.x - position.x) > 1.0 and spray_phase != 2:
		facing = signf(target.position.x - position.x)
	match spray_phase:
		0:
			if in_reach:
				spray_phase = 1
			elif spray_pose > 0.0:
				# the abdomen swings back before it walks
				spray_pose = maxf(0.0, spray_pose - swing)
				state = S.IDLE
				return
			else:
				state = S.APPROACH
				_move(delta)
				return
		3:
			state = S.ATTACK
			spray_t += delta
			if not in_reach:
				spray_phase = 0
				return
			if spray_t < float(spray_cfg.get("rest", 1.0)):
				return
			spray_phase = 1
	if spray_phase == 1:
		state = S.ATTACK
		spray_pose = minf(1.0, spray_pose + swing)
		if spray_pose >= 1.0:
			spray_phase = 2
			spray_t = 0.0
			spray_pulse = 0.0
			spray_dir = (target.position - position).normalized() if in_reach else Vector2(facing, 0.0)
		return
	# spraying: it keeps the cone on its target while it has one in reach
	state = S.ATTACK
	if in_reach and target.position.distance_to(position) > 1.0:
		spray_dir = (target.position - position).normalized()
	spray_t += delta
	spray_pulse -= delta
	if spray_pulse <= 0.0:
		spray_pulse += interval
		_spray_pulse()
	var total: float = maxf(0.1, float(spray_cfg.get("time", 2.0)))
	var step: float = float(spray_cfg.get("push", 0.5)) / total * delta
	if step > 0.0 and _recoil_room(-spray_dir, step) >= step * 0.99:
		position -= spray_dir * step * float(arena.TILE)
	if spray_t >= total:
		spray_phase = 3
		spray_t = 0.0


## One pulse of the spray: dmg and burn to everything on the ground in the cone.
func _spray_pulse() -> void:
	_mark_attack()
	var half: float = deg_to_rad(float(spray_cfg.get("arc_deg", 36.0))) * 0.5
	var length: float = float(spray_cfg.get("length", 2.5))
	for e in arena.area_victims(team):
		if not is_instance_valid(e) or e.dead or e.get("flying") == true:
			continue
		var to: Vector2 = e.position - position
		var d: float = arena.tiles_between(position, e.position)
		# edge to edge, the way reach is measured
		if arena.gap_between(position, e.position, radius_t, float(e.get_radius_t())) > length:
			continue
		if d > 0.3 and absf(DDMath.angle_to(spray_dir, to)) > half + DDMath.atan2(float(e.get_radius_t()), maxf(d, 0.1)):
			continue
		arena.deal_damage(e, dmg, position, self)
		if is_instance_valid(e) and not e.dead and e.has_method("apply_burn"):
			e.apply_burn(_as_upgraded(float(spray_cfg.get("burn", 3.0))))


## The Mantis Shrimp: wind up, then the blow. The punch knocks a troop back,
## stuns it and burns it; a building or tower only takes the hit and the burn.
func _attack_punch() -> void:
	if absf(target.position.x - position.x) > 1.0:
		facing = signf(target.position.x - position.x)
	if not punch_charging:
		punch_charging = true
		atk_cd = float(punch_cfg.get("charge", 1.5))
		return
	punch_charging = false
	atk_cd = interval
	_mark_attack()
	punch_t = PUNCH_SHOW
	var hit_at: Vector2 = target.position
	var dir: Vector2 = target.position - position
	arena.deal_damage(target, dmg, position, self)
	if is_instance_valid(target) and not target.dead:
		if target is DDUnit and not target.is_building():
			target.apply_impulse(dir if dir.length() > 0.5 else Vector2(facing, 0.0),
				float(punch_cfg.get("knock", 2.0)), float(punch_cfg.get("knock_time", 0.3)))
			# after the shove, which clears stuns
			target.stunned = maxf(float(target.stunned), float(punch_cfg.get("stun", 1.0)))
		if target.has_method("apply_burn"):
			target.apply_burn(_as_upgraded(float(punch_cfg.get("burn", 10.0))))
	arena.spawn_splash_ring(hit_at, 0.6, team)
	arena.shake(1.6)


## How far into the wind-up (0..1) the Mantis Shrimp is, or 0.
func punch_wind() -> float:
	if not punch_charging:
		return 0.0
	return clampf(1.0 - atk_cd / maxf(0.1, float(punch_cfg.get("charge", 1.5))), 0.0, 1.0)


## The beetle's spray, picture only: a boiling mist in the cone and droplets
## streaking out of the tip, flickering with the clock.
func _draw_spray(px: float) -> void:
	var tip: Vector2 = DDArt.bombardier_nozzle(px, facing, 1.0)
	var local_dir := Vector2(spray_dir.x, spray_dir.y)
	var half: float = deg_to_rad(float(spray_cfg.get("arc_deg", 36.0))) * 0.5
	var length: float = float(spray_cfg.get("length", 2.5)) * float(arena.TILE)
	var a0: float = local_dir.angle()
	var mist := PackedVector2Array([tip])
	for i in 9:
		var a: float = a0 - half + 2.0 * half * float(i) / 8.0
		mist.append(tip + Vector2.from_angle(a) * length * (0.9 + 0.08 * sin(clock * 23.0 + float(i))))
	draw_colored_polygon(mist, Color(0.82, 0.92, 1.0, 0.22))
	for i in 14:
		var seed_f: float = float(i) * 1.7
		var a: float = a0 + half * sin(seed_f * 3.1 + clock * 9.0)
		var run: float = fmod(clock * 3.2 + seed_f * 0.23, 1.0)
		var p0: Vector2 = tip + Vector2.from_angle(a) * length * run
		var p1: Vector2 = p0 + Vector2.from_angle(a) * px * 0.55
		draw_line(p0, p1, Color(0.95, 0.98, 1.0, 0.75 * (1.0 - run)), maxf(1.0, px * 0.07), true)
	draw_circle(tip, px * 0.18, Color(1.0, 1.0, 1.0, 0.7))


## Can Ammit swallow `u` whole? A troop (not a building or tower) still in
## play with less than `below` HP.
func _can_gulp(u: Node) -> bool:
	if u == null or not is_instance_valid(u) or not (u is DDUnit):
		return false
	if u.dead or u.invincible or u.is_building() or u.get("flying") == true:
		return false
	return float(u.hp) < float(gulp_cfg.get("below", 100.0))


## A longer landing (the arena's forward deploy): the drop-in plays as usual
## and it stands there for the rest of `seconds`.
func set_deploy_time(seconds: float) -> void:
	deploy_timer = seconds
	deploy_total = seconds


## Ammit's grab: the troop is out of the fight from the bite on (held, can't
## be hurt or targeted), and she starts the fling.
func _gulp(u: Node) -> void:
	if u.riding:
		u.dismount()
	if u.ferry != null:
		u.ferry.cancel_hop()
	gulp_victim = u
	gulp_s = 0.0
	gulp_from = u.position
	gulp_z = u.z_index
	u.held = true
	u.invincible = true
	u.untargetable = true
	u.swallowed = true
	u.z_index = 40
	arena.roster_ver += 1
	if absf(u.position.x - position.x) > 1.0:
		facing = signf(u.position.x - position.x)
	arena.shake(1.2)


## The gulp's beats, as fractions of gulp time: the bite, then the fling (the
## victim up and back down into her mouth), and her pose on the way.
const GULP_BITE := 0.13
const GULP_LAND := 0.82


## Smooth 0..1 between fractions a and b.
static func _beat(k: float, a: float, b: float) -> float:
	return smoothstep(a, b, k)


## Her picture through a gulp (k = 0..1): the frills flare on the bite and fold
## once it is up; she sits up as it flies, turns her head to the sky, opens
## wide and snaps shut as it falls in, then settles back down.
func _gulp_pose(k: float) -> Dictionary:
	var gape := 0.0
	if k < GULP_BITE:
		gape = DDMath.sin(k / GULP_BITE * PI)
	elif k < GULP_LAND:
		gape = _beat(k, 0.6, 0.7)
	else:
		gape = 1.0 - _beat(k, GULP_LAND, GULP_LAND + 0.04)
	return {
		"gape": gape,
		"frill": _beat(k, 0.0, 0.03) * (1.0 - _beat(k, 0.3, 0.43)),
		"sit": _beat(k, GULP_BITE, 0.3) * (1.0 - _beat(k, 0.87, 1.0)),
		"tilt": maxf(_gulp_toss(k), _beat(k, 0.43, 0.6) * (1.0 - _beat(k, 0.87, 1.0))),
	}


## The yeet: as she lets go her head whips up (fast, almost to the sky) and
## comes back down more slowly while the meal sails off.
func _gulp_toss(k: float) -> float:
	var up_at := GULP_BITE - 0.03
	var top := GULP_BITE + 0.02
	if k < up_at or k > 0.3:
		return 0.0
	if k < top:
		return 0.85 * DDMath.ease((k - up_at) / (top - up_at), 0.4)
	return 0.85 * (1.0 - _beat(k, top, 0.3))


func _tick_gulp(delta: float) -> void:
	var total: float = maxf(0.3, float(gulp_cfg.get("time", 1.9)))
	var was: float = gulp_s / total
	gulp_s += delta
	var k: float = clampf(gulp_s / total, 0.0, 1.0)
	var u: Node = gulp_victim
	var live: bool = u != null and is_instance_valid(u) and not u.dead
	if live and was < GULP_LAND:
		# up from where it was bitten and down into her open mouth, turning
		# over and shrinking to half on the way
		var fl: float = clampf((k - GULP_BITE) / (GULP_LAND - GULP_BITE), 0.0, 1.0)
		var pz := _gulp_pose(GULP_LAND)
		var mouth: Vector2 = position + DDArt.ammit_mouth(radius_t * arena.TILE, facing,
			float(pz["sit"]), float(pz["tilt"]))
		var h: float = float(gulp_cfg.get("height", 2.2)) * float(arena.TILE) * 4.0 * fl * (1.0 - fl)
		u.position = gulp_from.lerp(mouth, fl) + Vector2(0.0, -h)
		u.rotation = PI * fl * facing
		u.scale = Vector2.ONE * lerpf(1.0, 0.5, fl)
		u.queue_redraw()
		if k >= GULP_LAND:
			_swallow(u)
	if k >= 1.0:
		gulp_s = -1.0
		gulp_victim = null
		target = null
		state = S.APPROACH
		atk_cd = maxf(atk_cd, 0.2)


## The snap: the troop dies outright (its own death runs as usual: souls,
## drones, summons on death, from where she stands) and she heals.
func _swallow(u: Node) -> void:
	var eaten: float = maxf(0.0, float(u.hp))
	u.position = position
	u.visible = false
	u.invincible = false
	u.held = false
	u.last_attacker = self
	u.last_from = position
	u.hp = 0.0
	if arena.show_damage():
		arena.spawn_damage_text(position + Vector2(0.0, -radius_t * arena.TILE - 8.0), eaten, Color(1.0, 0.45, 0.45))
	u._die()
	hp = minf(max_hp, hp + float(gulp_cfg.get("heal", 15.0)))
	arena.shake(2.0)


## Ammit dies (or the gulp is otherwise cut off) with a meal in the air: it
## drops back where it was bitten, whole, and fights on.
func _drop_gulp() -> void:
	var u: Node = gulp_victim
	gulp_victim = null
	gulp_s = -1.0
	if u == null or not is_instance_valid(u) or u.dead:
		return
	u.held = false
	u.invincible = false
	u.untargetable = false
	u.swallowed = false
	u.rotation = 0.0
	u.scale = Vector2.ONE
	u.z_index = gulp_z
	u.position = gulp_from
	arena.roster_ver += 1


## The Pistol Shrimp's snap: a bubble that follows the target and bursts in a
## splash (stunning, via the payload), then the kick shoves the shrimp back
## along the line from its target. The kick stops short of the river, a
## building or the board's edge, so a shrimp with its back to a wall just
## stays put.
func _snap() -> void:
	if absf(target.position.x - position.x) > 1.0:
		facing = signf(target.position.x - position.x)
	var pay: Dictionary = shoot_payload.duplicate()
	if bool(recoil_cfg.get("seek", true)):
		pay["seek"] = target
	arena.reserve_damage(get_instance_id(), target, dmg)
	arena.spawn_projectile(position, target.position, team, dmg, splash, shoots,
		get_instance_id(), "bolt", false, self, float(recoil_cfg.get("shot_speed", 620.0)), null, pay)
	snap_t = SNAP_SHOW
	var away: Vector2 = position - target.position
	if away.length() < 0.5:
		away = Vector2(0.0, 1.0 if team == 0 else -1.0)
	var tiles := _recoil_room(away, float(recoil_cfg.get("tiles", 1.0)))
	if tiles > 0.05:
		var whole := float(recoil_cfg.get("tiles", 1.0))
		apply_impulse(away, tiles, float(recoil_cfg.get("time", 0.2)) * tiles / whole)


## How far (up to `tiles`) the shrimp can be kicked along `dir` before it
## would leave the board, enter the river (leave the water, swimming) or run
## into a building.
func _recoil_room(dir: Vector2, tiles: float) -> float:
	if riding:
		return 0.0
	var step := 0.2
	var n := int(ceilf(tiles / step))
	var ok := 0.0
	var br: Rect2 = arena.board_rect()
	for i in range(1, n + 1):
		var d: float = minf(tiles, float(i) * step)
		var p: Vector2 = position + dir.normalized() * d * float(arena.TILE)
		var t: Vector2i = arena.tile_of(p)
		if not br.has_point(p) or not arena.valid_tile(t) or arena.building_at(t) != null:
			break
		# a water troop is kicked along the water, a land troop along the land
		if (not arena.terrain.swim_ok(p)) if swimmer else arena.is_water(t):
			break
		ok = d
	return ok


## Burn tint walks red → orange → yellow across its ticks; the tick that ends
## the burn flashes white.
static func burn_color(ticks: int, max_ticks: int) -> Color:
	if max_ticks <= 1:
		return Color(1, 1, 1)
	if ticks >= max_ticks - 1:
		return Color(1.0, 1.0, 1.0)
	var f := clampf(float(ticks) / float(max_ticks - 1), 0.0, 1.0)
	var red := Color(0.95, 0.18, 0.12)
	var orange := Color(1.0, 0.55, 0.12)
	var yellow := Color(1.0, 0.92, 0.3)
	return red.lerp(orange, f * 2.0) if f < 0.5 else orange.lerp(yellow, (f - 0.5) * 2.0)


## Penny's fade: she vanishes (invincible + untargetable), backs off half a tile
## and steps a quarter circle around whoever she was hitting. The first strafe
## turns toward the outside of the board; after that she keeps turning the same
## way, so the fight drifts rather than doubling back.
func _begin_dodge() -> void:
	if target == null or not is_instance_valid(target):
		return
	swipes = 0
	dodging = true
	untargetable = true
	arena.roster_ver += 1
	invincible = true
	dodge_t = 0.0
	atk_cd = 0.0
	dodge_center = target.position
	dodge_start_r = position.distance_to(dodge_center)
	dodge_radius = dodge_start_r + float(dodge_cfg["back"]) * arena.TILE
	dodge_angle0 = DDMath.angle_of((position - dodge_center))
	if not dodge_picked:
		dodge_picked = true
		var sweep := deg_to_rad(float(dodge_cfg["sweep_deg"]))
		var outer: Vector2 = arena.board_rect().get_center()
		var plus: Vector2 = dodge_center + Vector2(DDMath.cos(dodge_angle0 + sweep), DDMath.sin(dodge_angle0 + sweep)) * dodge_radius
		var minus: Vector2 = dodge_center + Vector2(DDMath.cos(dodge_angle0 - sweep), DDMath.sin(dodge_angle0 - sweep)) * dodge_radius
		dodge_sign = 1.0 if plus.distance_to(outer) > minus.distance_to(outer) else -1.0


func _tick_dodge(delta: float) -> void:
	var total: float = maxf(0.1, float(dodge_cfg["time"]))
	dodge_t += delta
	if target != null and is_instance_valid(target) and not target.dead:
		dodge_center = target.position
	var back_time: float = total * 0.3
	if dodge_t <= back_time:
		var f: float = dodge_t / back_time
		var r: float = lerpf(dodge_start_r, dodge_radius, DDMath.ease(f, 0.4))
		position = dodge_center + Vector2(DDMath.cos(dodge_angle0), DDMath.sin(dodge_angle0)) * r
	else:
		var f: float = clampf((dodge_t - back_time) / (total - back_time), 0.0, 1.0)
		var ang: float = dodge_angle0 + dodge_sign * deg_to_rad(float(dodge_cfg["sweep_deg"])) * DDMath.ease(f, 0.6)
		position = dodge_center + Vector2(DDMath.cos(ang), DDMath.sin(ang)) * dodge_radius
		var dir := position - dodge_center
		if absf(dir.x) > 1.0:
			facing = signf(dir.x)
	if dodge_t >= total:
		_begin_jump()


## Drawn height of Penny during the dodge (picture only): one big startled hop on
## the back-off; the quarter circle is run on the ground (DDArt.penny pose 2).
func _penny_hop() -> float:
	var total: float = maxf(0.1, float(dodge_cfg["time"]))
	var back_time: float = total * 0.3
	if dodge_t <= back_time:
		return DDMath.sin(dodge_t / back_time * PI) * float(arena.TILE) * 0.5
	return 0.0


## Penny against air: the nearest flyer in sight outranks every ground target.
## She never swipes a flyer: she runs in under it and, once it is within
## jump_reach tiles and her leap is ready, leaps at it (the same grab-and-carry
## leap that ends her circle). Returns true when it ran her tick.
func _tick_penny_air(delta: float) -> bool:
	var flyer: Node = null
	var best := INF
	for e in arena.enemy_units(team):
		if not is_instance_valid(e) or e.dead or e.get("flying") != true:
			continue
		if e.get("untargetable") == true or arena.is_doomed(e):
			continue
		var d: float = arena.tiles_between(position, e.position)
		if d <= aggro and d < best:
			best = d
			flyer = e
	if flyer == null:
		# no flyer in sight: a flying target left over from before is dropped for
		# whatever else there is, in this same tick (the rest of it needs a target).
		# The Book of Insults may hand her the flyer back: she walks at it.
		if target != null and is_instance_valid(target) and target.get("flying") == true:
			target = _acquire()
			if target == null:
				target = arena.nearest_enemy_tower(team, position)
			if target == null:
				state = S.IDLE
				return true
		return false
	target = flyer
	if absf(flyer.position.x - position.x) > 1.0:
		facing = signf(flyer.position.x - position.x)
	if best <= float(dodge_cfg.get("jump_reach", 2.5)) and atk_cd <= 0.0:
		jump_air = true
		_begin_jump()
		return true
	if best > float(dodge_cfg.get("jump_reach", 2.5)) * 0.8:
		state = S.APPROACH
		_move(delta)
	else:
		# close enough: wait under it for the leap to come ready
		state = S.ATTACK
	return true


## End of the leap: back to ordinary swipes. A leap at a flyer leaves her a
## moment (air_leap_cd) before the next one, or she would chain them.
func _end_dash() -> void:
	dodging = false
	jumping = false
	carrying = false
	jump_victim = null
	untargetable = false
	arena.roster_ver += 1
	invincible = false
	atk_cd = float(dodge_cfg.get("air_leap_cd", 0.0)) if jump_air else 0.0
	jump_air = false


## After the spin she grabs whatever she can reach and carries it with her: a full
## 2.5 tile hop for both of them, damage on arrival. A giant or a building cannot
## be carried, so against those she just closes to the hitbox and hits it.
func _begin_jump() -> void:
	var victim: Node = _jump_target()
	if victim == null:
		# nothing left to grab (it died during the strafe): no leap at all
		_end_dash()
		return
	jumping = true
	jump_t = 0.0
	jump_from = position
	jump_victim = victim
	var to: Vector2 = victim.position - position
	var dist: float = to.length()
	var dir: Vector2 = to / dist if dist > 0.01 else Vector2(facing, 0.0)
	jump_dir = dir
	var contact: float = (float(victim.get_radius_t()) + radius_t) * float(arena.TILE)
	var leap: float = float(dodge_cfg.get("jump_reach", 2.5)) * float(arena.TILE)
	var grabbable: bool = not _is_giant(victim) and not victim.is_building()
	if grabbable:
		# the grab: she always covers the full leap and drags the target along,
		# so both of them end up 2.5 tiles from where the jump started
		carrying = true
		carry_dir = dir
		carry_contact = contact
		jump_to = position + dir * leap
	else:
		# a giant or a building will not budge: stop on its hitbox, hit it there
		carrying = false
		jump_to = position + dir * clampf(dist - contact, 0.0, leap)
	target = null
	state = S.IDLE


## Air first, then the nearest ground body. Both inside jump_reach tiles.
func _jump_target() -> Node:
	var reach: float = float(dodge_cfg.get("jump_reach", 2.5))
	var best_air: Node = null
	var best_air_d := INF
	var best_ground: Node = null
	var best_ground_d := INF
	for e in arena.enemy_units(team):
		if not is_instance_valid(e) or e.dead:
			continue
		var d: float = arena.tiles_between(position, e.position)
		if d > reach:
			continue
		if e.get("flying") == true:
			if d < best_air_d:
				best_air_d = d
				best_air = e
		elif d < best_ground_d:
			best_ground_d = d
			best_ground = e
	return best_air if best_air != null else best_ground


## The leap itself: still untargetable. A carried target rides in front of her the
## whole way; the doubled hit lands when she arrives.
func _tick_jump(delta: float) -> void:
	var total: float = maxf(0.1, float(dodge_cfg.get("jump_time", 0.35)))
	jump_t += delta
	var f: float = clampf(jump_t / total, 0.0, 1.0)
	position = jump_from.lerp(jump_to, DDMath.ease(f, 0.35))
	if absf(jump_to.x - jump_from.x) > 1.0:
		facing = signf(jump_to.x - jump_from.x)
	var held: bool = jump_victim != null and is_instance_valid(jump_victim) and not jump_victim.dead
	if carrying and held:
		jump_victim.position = position + carry_dir * carry_contact
	if f >= 1.0:
		if held:
			var power: float = dmg * float(dodge_cfg.get("jump_mult", 2.0))
			arena.deal_damage(jump_victim, power, position, self)
			var burst := DDBurst.new()
			burst.setup(arena, 0.7, arena.team_color(int(team)))
			burst.position = position
			arena.add_child(burst)
			arena.shake(1.6)
		_end_dash()


## Nearest enemy on one layer (ground or air), under the same aggro rules as
## _acquire: towers always count, troops inside aggro, buildings a little further.
func _nearest_on_layer(air: bool) -> Node:
	var best: Node = null
	var best_d := INF
	for e in arena.enemy_entities(team):
		if not is_instance_valid(e) or e.dead:
			continue
		if (e.get("flying") == true) != air:
			continue
		if arena.is_doomed(e):
			continue
		var d: float = arena.tiles_between(position, e.position)
		if not e.is_tower():
			var limit: float = aggro
			if e.is_building():
				limit = maxf(aggro, 7.5)
			if d > limit:
				continue
		if d < best_d - 0.0001:
			best = e
			best_d = d
		elif absf(d - best_d) <= 0.0001 and best != null and arena.sim_uid(e) < arena.sim_uid(best):
			best = e
	return best


## Laniakea's whole decision, once a tick:
##   ground body inside swing range                  -> stand and cleave
##   flyer inside the leap window, nothing on the
##   ground closer than it                           -> stand and leap
##   ground troop inside the leap window, no flyer
##   closer, swing off cooldown                      -> leap
##   otherwise walk: at the flyer if it is the closest thing and still too far to
##   leap at, else at the nearest ground body or tower. A flyer that is already
##   inside the window's near edge cannot be hit at all — that is the card.
func _tick_greatsword(delta: float) -> void:
	var ground: Node = _nearest_on_layer(false)
	var air: Node = _nearest_on_layer(true)
	var gd := INF
	var ad := INF
	if ground != null:
		gd = arena.tiles_between(position, ground.position)
		# a big body (tower, hatchery, dragon) is swung at from its edge
		var swing_at: float = maxf(float(sword_cfg["swing_range"]),
			radius_t + float(ground.get_radius_t()) + 0.2)
		if gd <= swing_at:
			target = ground
			state = S.ATTACK
			if atk_cd <= 0.0:
				_cleave()
			return
		# a ground troop in the leap window with nothing nearer gets the jump too.
		# Only when the swing is ready: otherwise he keeps walking in.
		if atk_cd <= 0.0 and not ground.is_building() and (air == null or gd <= arena.tiles_between(position, air.position)) \
				and gd >= float(sword_cfg["leap_min"]) and gd <= float(sword_cfg["leap_max"]):
			target = ground
			state = S.ATTACK
			_begin_leap()
			return
	if air != null:
		ad = arena.tiles_between(position, air.position)
		if ad < gd and ad >= float(sword_cfg["leap_min"]) and ad <= float(sword_cfg["leap_max"]):
			target = air
			state = S.ATTACK
			if atk_cd <= 0.0:
				_begin_leap()
			return
	if air != null and ad < gd and ad > float(sword_cfg["leap_max"]):
		target = air
	elif ground != null:
		target = ground
	else:
		target = arena.nearest_enemy_tower(team, position)
	if target == null:
		state = S.IDLE
		return
	state = S.APPROACH
	_move(delta)


## The ground swing: a 140 degree arc centred on the target, swept from the side
## nearer the middle of the board to the side nearer its edge. Every ground body
## the blade crosses takes the hit and is shoved straight away from him. Flyers
## are above it.
func _cleave() -> void:
	var to: Vector2 = target.position - position
	var dir: Vector2 = to.normalized() if to.length() > 0.01 else Vector2(facing, 0.0)
	if absf(dir.x) > 0.05:
		facing = signf(dir.x)
	_mark_attack()
	atk_cd = interval
	var half: float = deg_to_rad(float(sword_cfg["arc_deg"])) * 0.5
	var len_t: float = float(sword_cfg["length"])
	var mid: float = DDMath.angle_of(dir)
	var centre: Vector2 = arena.board_rect().get_center()
	var len_px: float = len_t * float(arena.TILE)
	var end_plus: Vector2 = position + DDMath.from_angle(mid + half) * len_px
	var end_minus: Vector2 = position + DDMath.from_angle(mid - half) * len_px
	var turn := 1.0 if end_minus.distance_to(centre) <= end_plus.distance_to(centre) else -1.0
	swing_from = mid - half * turn
	swing_to = mid + half * turn
	swing_t = SWING_SHOW
	var primary: Node = target
	var push: float = float(sword_cfg["push"])
	var push_time: float = float(sword_cfg["push_time"])
	for e in arena.area_victims(team).duplicate():
		if not is_instance_valid(e) or e.dead or e.get("flying") == true:
			continue
		var off: Vector2 = e.position - position
		var d: float = off.length() / float(arena.TILE)
		if e != primary:
			if d > len_t + float(e.get_radius_t()):
				continue
			if d > 0.01 and absf(angle_difference(mid, DDMath.angle_of(off))) > half:
				continue
		arena.deal_damage(e, dmg, position, self)
		if is_instance_valid(e) and not e.dead and e.has_method("apply_impulse"):
			e.apply_impulse(off.normalized() if d > 0.01 else dir, push, push_time)
	arena.shake(1.2)


## The Lich's scythe: a sweep through arc_deg centred on the target, out to
## `length` tiles, turned from the board's middle toward its edge like the
## cleave. Everything it crosses (flyers too, if he hits air) takes the hit,
## but the blade bites with its edge: a body whose near side is within `inner`
## tiles of him takes only inner_mult of it. The target always takes the hit.
func _reap() -> void:
	var to: Vector2 = target.position - position
	var dir: Vector2 = to.normalized() if to.length() > 0.01 else Vector2(facing, 0.0)
	if absf(dir.x) > 0.05:
		facing = signf(dir.x)
	_mark_attack()
	atk_cd = interval
	var half: float = deg_to_rad(float(scythe_cfg["arc_deg"])) * 0.5
	var len_t: float = float(scythe_cfg["length"])
	var mid: float = DDMath.angle_of(dir)
	var centre: Vector2 = arena.board_rect().get_center()
	var len_px: float = len_t * float(arena.TILE)
	var end_plus: Vector2 = position + DDMath.from_angle(mid + half) * len_px
	var end_minus: Vector2 = position + DDMath.from_angle(mid - half) * len_px
	var turn := 1.0 if end_minus.distance_to(centre) <= end_plus.distance_to(centre) else -1.0
	swing_from = mid - half * turn
	swing_to = mid + half * turn
	swing_t = SWING_SHOW
	var primary: Node = target
	for e in arena.area_victims(team).duplicate():
		if not is_instance_valid(e) or e.dead:
			continue
		if e.get("flying") == true and not hits_air:
			continue
		var off: Vector2 = e.position - position
		var d: float = off.length() / float(arena.TILE)
		var er: float = float(e.get_radius_t())
		if e != primary:
			if d > len_t + radius_t + er:
				continue
			if d > 0.01 and absf(angle_difference(mid, DDMath.angle_of(off))) > half:
				continue
		var near_side: float = maxf(0.0, d - er - radius_t)
		var hit: float = dmg * (float(scythe_cfg["inner_mult"]) if near_side < float(scythe_cfg["inner"]) else 1.0)
		arena.deal_damage(e, hit, position, self)
	arena.shake(1.0)


## A unit died while this Lich stands: its HP is banked, and its soul is drawn
## flying in to him.
func take_soul(from_unit: Node) -> void:
	if dead or souls_cfg.is_empty():
		return
	soul_hp += float(from_unit.get("max_hp"))
	soul_wisps.append([from_unit.position, 0.0])


## How many skeletons his souls are worth right now (capped at "most").
func soul_count() -> int:
	if souls_cfg.is_empty():
		return 0
	return mini(int(floor(soul_hp / float(souls_cfg["per_hp"]) + 0.0001)), int(souls_cfg.get("most", 52)))


## The air swing, part one: jump at the flyer. The landing spot is fixed when he
## leaves the ground (edge to edge with where the flyer was), never a live chase.
func _begin_leap() -> void:
	var victim: Node = target
	var to: Vector2 = victim.position - position
	var dist: float = to.length()
	leap_dir = to / dist if dist > 0.01 else Vector2(facing, 0.0)
	if absf(leap_dir.x) > 0.05:
		facing = signf(leap_dir.x)
	var contact: float = (radius_t + float(victim.get_radius_t())) * float(arena.TILE)
	var br: Rect2 = arena.board_rect()
	leaping = true
	leap_t = 0.0
	leap_from = position
	leap_to = (position + leap_dir * maxf(dist - contact, 0.0)).clamp(br.position, br.end)
	leap_victim = victim
	atk_cd = interval
	state = S.ATTACK
	_mark_attack()


func _tick_leap(delta: float) -> void:
	var total: float = maxf(0.1, float(sword_cfg["leap_time"]))
	leap_t += delta
	var f: float = clampf(leap_t / total, 0.0, 1.0)
	position = leap_from.lerp(leap_to, f)
	if f >= 1.0:
		leaping = false
		_slam()


## The air swing, part two: the blade comes down on the flyer and keeps going
## for leap_line tiles behind it. Everything in that strip, ground or air, takes
## the hit; units are stunned as well.
func _slam() -> void:
	var victim: Node = leap_victim
	leap_victim = null
	var held: bool = victim != null and is_instance_valid(victim) and not victim.dead
	var line_t: float = float(sword_cfg["leap_line"])
	if held:
		line_t += maxf(0.0, (victim.position - position).dot(leap_dir) / float(arena.TILE))
	var width: float = float(sword_cfg["leap_width"])
	var power: float = _as_upgraded(float(sword_cfg["leap_dmg"]))
	var stun_s: float = float(sword_cfg["stun"])
	slam_t = SLAM_SHOW
	slam_len = line_t
	for e in arena.area_victims(team).duplicate():
		if not is_instance_valid(e) or e.dead:
			continue
		if not (held and e == victim):
			var off: Vector2 = (e.position - position) / float(arena.TILE)
			var r: float = float(e.get_radius_t())
			var along: float = off.dot(leap_dir)
			if along < -r or along > line_t + r or absf(off.cross(leap_dir)) > width + r:
				continue
		arena.deal_damage(e, power, position, self)
		if is_instance_valid(e) and not e.dead and e.get("stunned") != null:
			e.stunned = maxf(float(e.stunned), stun_s)
	arena.shake(2.4)


## Wu Cheng'en, once a tick. In reach: stand, draw the staff (no swing until it
## is all the way out), then poke and sweep in turn. Out of reach: put it away
## and knuckle-walk on.
func _tick_staff(delta: float, gap: float) -> void:
	var draw_time: float = maxf(0.05, float(staff_cfg["draw_time"]))
	if gap > reach:
		# a step or two to close back in (his own poke pushes the target off)
		# keeps the staff in hand; further than that, it goes back behind his ear
		if gap > reach + float(staff_cfg["keep_out"]):
			staff_out = maxf(0.0, staff_out - delta / draw_time)
		state = S.APPROACH
		_move(delta)
		return
	state = S.ATTACK
	var to: Vector2 = target.position - position
	if absf(to.x) > 1.0:
		facing = signf(to.x)
	if staff_out < 1.0:
		staff_out = minf(1.0, staff_out + delta / draw_time)
		return
	if atk_cd > 0.0:
		return
	var faster: float = float(staff_cfg["rage_attack"]) if rage_t > 0.0 else 1.0
	atk_cd = interval / faster
	_mark_attack()
	staff_dir = to.normalized() if to.length() > 0.01 else Vector2(facing, 0.0)
	if staff_combo == 0:
		_staff_poke()
	else:
		_staff_sweep()
	staff_combo = 1 - staff_combo


## Through the target and `pierce` tiles beyond it: everything on the ground in
## that strip is hit and pushed straight along the staff.
func _staff_poke() -> void:
	var tile: float = float(arena.TILE)
	var length: float = arena.tiles_between(position, target.position) + float(staff_cfg["pierce"])
	var width: float = float(staff_cfg["poke_width"])
	var primary: Node = target
	var struck := 0
	for e in arena.area_victims(team).duplicate():
		if not is_instance_valid(e) or e.dead or e.get("flying") == true:
			continue
		if e != primary:
			var off: Vector2 = (e.position - position) / tile
			var r: float = float(e.get_radius_t())
			var along: float = off.dot(staff_dir)
			if along < 0.0 or along > length + r or absf(off.cross(staff_dir)) > width + r:
				continue
		arena.deal_damage(e, dmg, position, self)
		struck += 1
		if is_instance_valid(e) and not e.dead and e.has_method("apply_impulse"):
			e.apply_impulse(staff_dir, float(staff_cfg["push"]), float(staff_cfg["push_time"]))
	rage_hits += struck
	staff_anim = 1
	staff_anim_t = STAFF_SHOW
	arena.shake(1.0)


## A 120 degree cone centred on the target, swept across from one side.
func _staff_sweep() -> void:
	var tile: float = float(arena.TILE)
	var half: float = deg_to_rad(float(staff_cfg["sweep_deg"])) * 0.5
	var len_t: float = float(staff_cfg["sweep_len"])
	var mid: float = DDMath.angle_of(staff_dir)
	var primary: Node = target
	var struck := 0
	for e in arena.area_victims(team).duplicate():
		if not is_instance_valid(e) or e.dead or e.get("flying") == true:
			continue
		if e != primary:
			var off: Vector2 = e.position - position
			var d: float = off.length() / tile
			if d > len_t + float(e.get_radius_t()):
				continue
			if d > 0.01 and absf(angle_difference(mid, DDMath.angle_of(off))) > half:
				continue
		arena.deal_damage(e, dmg, position, self)
		struck += 1
	rage_hits += struck
	staff_anim = 2
	staff_anim_t = STAFF_SHOW
	staff_from = mid - half * facing
	staff_to = mid + half * facing
	arena.shake(0.8)


## Banked hits -> the regen of the highest rage level reached.
func rage_level() -> int:
	var lv := 0
	var levels: Array = staff_cfg.get("rage_levels", [])
	for i in levels.size():
		if rage_hits >= int(levels[i][0]):
			lv = i
	return lv


func _enter_rage() -> void:
	rage_used = true
	rage_t = float(staff_cfg["rage_time"])
	rage_regen = float(staff_cfg["rage_levels"][rage_level()][1])
	speed = ground_speed * float(staff_cfg["rage_speed"])
	arena.banner_flash("Wu Cheng'en flies into a rage!")


## How close Femme Fatale stands to a body: needle range, or its edge if it is big.
func _needle_stop(body: Node) -> float:
	return maxf(float(needle_cfg["range"]), radius_t + float(body.get_radius_t()) + 0.2)


## Femme Fatale's decision, once a tick. She only ever looks at the ground:
##   nearest ground body inside needle range          -> stand and run the combo
##   nearest ground body 3.5 - 4.5 tiles off, with a
##   straight walk to it (no river in between)        -> raise the needle and dash
##   otherwise                                        -> walk at it
func _tick_needle(delta: float) -> void:
	var near: Node = _nearest_on_layer(false)
	if near == null:
		near = arena.nearest_enemy_tower(team, position)
	if near == null:
		state = S.IDLE
		return
	target = near
	var d: float = arena.tiles_between(position, near.position)
	if d <= _needle_stop(near):
		state = S.ATTACK
		if atk_cd <= 0.0:
			_needle_combo()
		return
	if d >= float(needle_cfg["dash_min"]) and d <= float(needle_cfg["dash_max"]) \
			and arena.route_point(position, near.position).is_equal_approx(near.position):
		dash_phase = 1
		dash_t = float(needle_cfg["windup"])
		dash_victim = near
		dash_dir = (near.position - position).normalized()
		if absf(dash_dir.x) > 0.05:
			facing = signf(dash_dir.x)
		state = S.ATTACK
		return
	state = S.APPROACH
	_move(delta)


## The dash. Wind-up: she stands with the needle straight up and keeps turning to
## face the target. Lunge: a straight line at dash_speed, ended when she is at
## needle range from the target or the distance she set out to cover runs out.
func _tick_dash(delta: float) -> void:
	var held: bool = dash_victim != null and is_instance_valid(dash_victim) and not dash_victim.dead
	if not held:
		dash_phase = 0
		dash_victim = null
		return
	var tile: float = float(arena.TILE)
	var to: Vector2 = dash_victim.position - position
	var stop_px: float = _needle_stop(dash_victim) * tile
	if dash_phase == 1:
		if to.length() > 0.01:
			dash_dir = to.normalized()
		if absf(dash_dir.x) > 0.05:
			facing = signf(dash_dir.x)
		dash_t -= delta
		if dash_t <= 0.0:
			dash_phase = 2
			# half a tile of slack for a target that is walking away
			dash_left = maxf(to.length() - stop_px, 0.0) + 0.5 * tile
		return
	var need: float = to.length() - stop_px
	var step: float = float(needle_cfg["dash_speed"]) * tile * delta
	if need <= step or dash_left <= step:
		position += dash_dir * maxf(minf(need, dash_left), 0.0)
		moved_this_frame = true
		dash_phase = 0
		_dash_hit()
		return
	position += dash_dir * step
	dash_left -= step
	moved_this_frame = true


## End of the lunge: the tip lands if the target is inside tip range of where she
## stopped. Either way the swing is spent and the combo starts from the flick.
func _dash_hit() -> void:
	var victim: Node = dash_victim
	dash_victim = null
	atk_cd = interval
	needle_step = 0
	if victim == null or not is_instance_valid(victim) or victim.dead:
		return
	target = victim
	_mark_attack()
	var ang: float = DDMath.angle_of(dash_dir)
	needle_from = ang
	needle_to = ang
	needle_t = NEEDLE_SHOW
	var d: float = arena.tiles_between(position, victim.position)
	if d <= maxf(float(needle_cfg["tip"]), _needle_stop(victim) + 0.1):
		arena.deal_damage(victim, _as_upgraded(float(needle_cfg["dash_dmg"])), position, self)
		arena.shake(1.4)


## The close combo, one hit per swing: a flick in from the side nearer the middle
## of the board (the arc is only drawn, the hit is single target), a stab, and a
## stab whose recoil carries her half a tile back out.
func _needle_combo() -> void:
	var id: int = target.get_instance_id()
	if id != needle_target_id:
		needle_target_id = id
		needle_step = 0
	var to: Vector2 = target.position - position
	var dir: Vector2 = to.normalized() if to.length() > 0.01 else Vector2(facing, 0.0)
	if absf(dir.x) > 0.05:
		facing = signf(dir.x)
	_mark_attack()
	atk_cd = interval
	var step := needle_step
	needle_step = (needle_step + 1) % 3
	var mid: float = DDMath.angle_of(dir)
	needle_from = mid
	needle_to = mid
	needle_t = NEEDLE_SHOW
	if step == 0:
		var off: float = deg_to_rad(float(needle_cfg["swing_deg"]))
		var centre: Vector2 = arena.board_rect().get_center()
		var plus: Vector2 = position + DDMath.from_angle(mid + off) * 100.0
		var minus: Vector2 = position + DDMath.from_angle(mid - off) * 100.0
		needle_from = mid + off if plus.distance_to(centre) <= minus.distance_to(centre) else mid - off
	if arena.can_damage(target):
		arena.reserve_damage(get_instance_id(), target, dmg)
		arena.deal_damage(target, dmg, position, self)
		arena.release_reservation(get_instance_id())
	if step == 2:
		apply_impulse(-dir, float(needle_cfg["recoil"]), float(needle_cfg["recoil_time"]))


## Giants (the dragon) shrug off the shove: they take the hit and stay planted.
## The moose's gravity, every tick it is free to act. Ready, with an enemy troop
## min - max tiles off (centre to centre), it stops and lowers its antlers at it
## for `windup` s, then pulses (_gravity_pulse). True while it is busy with it.
func _tick_gravity(delta: float) -> bool:
	if grav_winding:
		grav_t += delta
		state = S.IDLE
		if grav_victim != null and is_instance_valid(grav_victim) and not grav_victim.dead:
			var to: Vector2 = grav_victim.position - position
			if to.length() > 1.0:
				grav_dir = to.normalized()
		if absf(grav_dir.x) > 0.05:
			facing = signf(grav_dir.x)
		if grav_t >= float(gravity_cfg["windup"]):
			grav_winding = false
			_gravity_pulse()
		return true
	if grav_cd > 0.0:
		return false
	var prey: Node = _gravity_prey()
	if prey == null:
		return false
	grav_winding = true
	grav_t = 0.0
	grav_victim = prey
	grav_dir = (prey.position - position).normalized()
	if absf(grav_dir.x) > 0.05:
		facing = signf(grav_dir.x)
	state = S.IDLE
	return true


## Something the antlers can drag: an enemy troop (ground or air, never a
## building or a giant) inside the min - max band. The nearest one.
func _gravity_prey() -> Node:
	var best: Node = null
	var best_d := INF
	for e in arena.enemy_units(team):
		if not _pullable(e):
			continue
		var d: float = arena.tiles_between(position, e.position)
		if d < float(gravity_cfg["min"]) or d > float(gravity_cfg["max"]):
			continue
		if d < best_d:
			best_d = d
			best = e
	return best


func _pullable(e: Node) -> bool:
	if e == null or not is_instance_valid(e) or e.dead:
		return false
	if not e.has_method("apply_impulse") or e.is_building() or e.is_tower():
		return false
	return not _is_giant(e)


## The pulse: the troop it lowered its head at, and every other pullable enemy in
## a cone_deg cone centred on it (out to max + 0.5 tiles), is dragged straight
## toward the moose by up to `pull` tiles, never past its own body.
func _gravity_pulse() -> void:
	grav_cd = float(gravity_cfg["cooldown"])
	grav_pulse_t = GRAV_PULSE_SHOW
	var half: float = deg_to_rad(float(gravity_cfg["cone_deg"])) * 0.5
	var limit: float = float(gravity_cfg["max"]) + 0.5
	var pull: float = float(gravity_cfg["pull"])
	var pulled := 0
	for e in arena.area_units(team).duplicate():
		if not _pullable(e):
			continue
		var to: Vector2 = e.position - position
		var d: float = to.length() / float(arena.TILE)
		if d < 0.01 or d > limit:
			continue
		if e != grav_victim and absf(DDMath.angle_to(grav_dir, to)) > half:
			continue
		var room: float = d - radius_t - float(e.get_radius_t()) - 0.1
		var tiles := minf(pull, room)
		if tiles <= 0.05:
			continue
		e.apply_impulse(-to.normalized(), tiles, float(gravity_cfg["pull_time"]))
		pulled += 1
	grav_victim = null
	if pulled > 0:
		arena.shake(1.5)


## The gravity in board space. Wind-up: a faint cone toward the troop, filling as
## the pulse comes due. Pulse: purple arcs across the cone that rush in from the
## far end to the antlers, the way everything in it is being dragged.
func _draw_gravity() -> void:
	var tile := float(arena.TILE)
	var half: float = deg_to_rad(float(gravity_cfg["cone_deg"])) * 0.5
	var far: float = (float(gravity_cfg["max"]) + 0.5) * tile
	var ang: float = grav_dir.angle()
	var purple := Color(0.66, 0.44, 1.0)
	if grav_winding:
		var w: float = clampf(grav_t / maxf(0.05, float(gravity_cfg["windup"])), 0.0, 1.0)
		var cone := PackedVector2Array([Vector2.ZERO])
		for i in 9:
			var a := lerpf(ang - half, ang + half, float(i) / 8.0)
			cone.append(Vector2.from_angle(a) * far)
		draw_colored_polygon(cone, Color(purple.r, purple.g, purple.b, 0.1 + 0.12 * w))
		return
	var k: float = 1.0 - grav_pulse_t / GRAV_PULSE_SHOW
	for j in 3:
		var p: float = clampf(k * 1.4 - float(j) * 0.2, 0.0, 1.0)
		if p <= 0.0 or p >= 1.0:
			continue
		var rad: float = lerpf(far, radius_t * tile, ease(p, 1.6))
		draw_arc(Vector2.ZERO, rad, ang - half, ang + half, 14,
			Color(purple.r, purple.g, purple.b, 0.85 * (1.0 - p)), 3.0, true)


## A melee blow from behind while the moose is busy with something else earns
## the attacker one kick (taken out of turn, _tick_kick).
func _kick_check(from: Vector2, attacker: Node) -> void:
	if kick_cd > 0.0 or kick_foe != null:
		return
	if attacker == null or not is_instance_valid(attacker) or attacker == self or attacker == target:
		return
	if not attacker.has_method("apply_impulse") or attacker.is_tower() or attacker.is_building():
		return
	if attacker.get("flying") == true or int(attacker.team) == team:
		return
	if from.distance_to(attacker.position) > 1.0:
		# a projectile: hit from range
		return
	var r = attacker.get("reach")
	if r == null or float(r) >= float(kick_cfg["melee"]):
		return
	var ahead := Vector2(facing, 0.0)
	if target != null and is_instance_valid(target):
		var tt: Vector2 = target.position - position
		if tt.length() > 1.0:
			ahead = tt.normalized()
	var back: Vector2 = attacker.position - position
	if back.length() < 0.01:
		return
	# behind: more than 110 degrees off where it is looking
	if back.normalized().dot(ahead) > -0.34:
		return
	kick_foe = attacker


## The kick itself, as soon as the moose is free to act: stronger than the stomp,
## a stun and a shove straight back. The kick is its attack; then it goes back to
## its target.
func _tick_kick() -> bool:
	if kick_foe == null:
		return false
	var foe: Node = kick_foe
	kick_foe = null
	if not is_instance_valid(foe) or foe.dead:
		return false
	var gap: float = arena.gap_between(position, foe.position, radius_t, float(foe.get_radius_t()))
	if gap > float(kick_cfg["reach"]):
		return false
	var dir: Vector2 = foe.position - position
	if dir.length() < 0.01:
		dir = Vector2(-facing, 0.0)
	dir = dir.normalized()
	kick_dir = dir
	kick_t = KICK_SHOW
	kick_cd = float(kick_cfg["cooldown"])
	atk_cd = maxf(atk_cd, interval * 0.5)
	state = S.ATTACK
	arena.deal_damage(foe, _as_upgraded(float(kick_cfg["dmg"])), position, self)
	if is_instance_valid(foe) and not foe.dead:
		foe.apply_impulse(dir, float(kick_cfg["push"]), 0.25)
		# the impulse clears stuns, so the stun goes on after it
		if foe.get("stunned") != null:
			foe.stunned = maxf(float(foe.stunned), float(kick_cfg["stun"]))
	arena.shake(1.2)
	return true


func _is_giant(node: Node) -> bool:
	if node == null or not is_instance_valid(node):
		return false
	var k = node.get("kind")
	if k == null:
		return false
	return bool(DDCard.get_card(String(k)).get("giant", false))


## Primal Aphid: a shotgun cone, five pellets spread across cone_deg, each flying
## its own full length whether or not anything is in front of it. The pellets
## carry further than the aphid's own 2 tile stance, so they reach into a lane it
## never has to enter.
func _attack_spread() -> void:
	if target == null:
		return
	_mark_attack()
	atk_cd = interval
	var dir: Vector2 = target.position - position
	if dir.length() < 1.0:
		dir = Vector2(facing, 0.0)
	var base_angle := DDMath.angle_of(dir)
	var n: int = maxi(1, int(spread_cfg["count"]))
	var half := deg_to_rad(float(spread_cfg["cone_deg"])) * 0.5
	var reach_px: float = float(spread_cfg["reach"]) * arena.TILE
	for i in n:
		var f := 0.0
		if n > 1:
			f = (float(i) / float(n - 1)) * 2.0 - 1.0
		var ang: float = base_angle + half * f
		var to: Vector2 = position + Vector2(DDMath.cos(ang), DDMath.sin(ang)) * reach_px
		arena.spawn_projectile(position, to, team, _as_upgraded(float(spread_cfg["dmg"])), 0.0, "aphid",
			get_instance_id(), "bolt", false, self, float(spread_cfg["speed"]), null,
			{"first_hit": true})


## Hot Chicken's ground phase: peck fireballs. Three hits on one target and it
## takes off — the ram below does the rest.
func _attack_chicken() -> void:
	if target == null or atk_cd > 0.0:
		return
	_mark_attack()
	atk_cd = interval
	var id: int = target.get_instance_id()
	if id == chicken_target:
		chicken_hits += 1
	else:
		chicken_target = id
		chicken_hits = 1
	arena.spawn_projectile(position, target.position, team, dmg, 0.0, "chicken",
		get_instance_id(), "bolt", false, self, float(chicken_cfg["fire_speed"]), target,
		{"burn": burn_per_hit})
	if chicken_hits >= int(chicken_cfg["hits_to_fly"]):
		airborne = true
		flying = true
		reach = float(chicken_cfg["burst_reach"])
		atk_cd = 0.0
		takeoff_t = float(chicken_cfg.get("takeoff", 0.0))


## Hot Chicken's air phase: fly into the target and burst, killing itself.
func _burst() -> void:
	if dead:
		return
	# no damage of its own: everything in the splash (towers included) catches fire
	var rad := float(kamikaze_cfg["radius"])
	arena.spawn_splash_burst(position, rad, float(kamikaze_cfg.get("dmg", 0.0)),
		team, Color(1.0, 0.62, 0.25))
	arena.apply_burn_at(position, rad, _as_upgraded(float(kamikaze_cfg.get("burn", 0.0))), team)
	_die()


func _attack_fu() -> void:
	var gap: float = arena.gap_between(position, target.position, radius_t, float(target.get_radius_t()))
	var dist: float = arena.tiles_between(position, target.position)
	if absf(target.position.x - position.x) > 0.6:
		facing = signf(target.position.x - position.x)
	var target_airborne: bool = target.get("flying") == true
	if gap <= float(boom_cfg["melee_range"]) and not target_airborne:
		# melee combo: quick jabs ending in a kick that re-opens throwing range
		_mark_attack()
		atk_cd = float(boom_cfg["melee_interval"])
		if arena.can_damage(target):
			arena.deal_damage(target, _as_upgraded(float(boom_cfg["melee_dmg"])), position)
		combo_hits += 1
		if combo_hits >= int(boom_cfg["combo_hits"]):
			combo_hits = 0
			_kick()
		return
	if has_projectile or throw_cd > 0.0:
		return
	has_projectile = true
	throw_dist = dist
	_mark_attack()
	atk_cd = 999.0
	var speed_px: float = float(boom_cfg["throw_speed_tiles"]) * arena.TILE
	arena.spawn_projectile(position, target.position, team, dmg, 0.0, "boomerang",
		get_instance_id(), "return", false, self, speed_px, target)


## Nearest enemy whose gap to this unit's *edge* is inside range_t. Edge to edge
## on purpose: a ranged attacker the hedgehog has walked up on still counts.
func _enemy_within(range_t: float) -> Node:
	var best: Node = null
	var best_d := INF
	for e in arena.enemy_entities(team):
		if not is_instance_valid(e) or e.dead:
			continue
		var d: float = arena.gap_between(position, e.position, radius_t, float(e.get_radius_t()))
		if d <= range_t and d < best_d:
			best = e
			best_d = d
	return best


## Any enemy unit (ground or air, not towers) within range_t tiles, edge to edge.
func _enemy_unit_within(range_t: float) -> bool:
	for e in arena.enemy_units(team):
		if not is_instance_valid(e) or e.dead:
			continue
		if arena.gap_between(position, e.position, radius_t, float(e.get_radius_t())) <= range_t:
			return true
	return false


## The obsidian whelp being hit: it curls (the hit that wakes it lands in full),
## restarts its calm clock, and a melee blow nudges it straight back. A blow is
## melee when it comes from the attacker's own body, not a projectile.
func _guard_hit(from: Vector2, attacker: Node) -> void:
	curled = true
	guard_calm = float(guard_cfg["calm"])
	if attacker == null or not is_instance_valid(attacker) or not attacker.has_method("get_radius_t"):
		return
	if attacker.is_tower() or from.distance_to(attacker.position) > 1.0:
		return
	var d: Vector2 = position - attacker.position
	if d.length() < 0.01:
		d = Vector2(facing, 0.0)
	apply_impulse(d.normalized(), float(guard_cfg["melee_push"]), float(guard_cfg["push_time"]))


## The goat's wool: a melee blow (struck from the attacker's own body, by
## something whose reach is under wool.melee) puffs it up and shoves the
## attacker `push` tiles straight away from the goat. The blow still lands.
func _wool_hit(from: Vector2, attacker: Node) -> void:
	if attacker == null or not is_instance_valid(attacker) or attacker == self:
		return
	if not attacker.has_method("apply_impulse") or attacker.is_tower() or attacker.is_building():
		return
	if from.distance_to(attacker.position) > 1.0:
		# a projectile or a thrown spear: hit from range
		return
	var r = attacker.get("reach")
	if r == null or float(r) >= float(wool_cfg["melee"]):
		return
	var d: Vector2 = attacker.position - position
	if d.length() < 0.01:
		d = Vector2(facing, 0.0)
	puff_t = PUFF_SHOW
	attacker.apply_impulse(d.normalized(), float(wool_cfg["push"]), float(wool_cfg["push_time"]))


## Bugssassin, every tick: seen, the count to cloaking again; cloaked, he
## stays untargetable (a ride or a release that cleared it is put right).
func _tick_cloak(delta: float) -> void:
	if cloaked:
		if not untargetable and not riding and not held:
			untargetable = true
			arena.roster_ver += 1
	else:
		cloak_idle += delta
		if cloak_idle >= float(cloak_cfg["recloak"]):
			_set_cloak(true)
	# picture only: fading out and back in
	cloak_fade = move_toward(cloak_fade, 1.0 if cloaked else 0.0, delta / CLOAK_FADE)
	ambush_t = maxf(0.0, ambush_t - delta)
	modulate.a = lerpf(1.0, CLOAK_ALPHA_OWN if team == 0 else CLOAK_ALPHA_FOE, cloak_fade)


func _set_cloak(on: bool) -> void:
	cloaked = on
	splashable = on
	cloak_idle = 0.0
	if not riding and not held:
		untargetable = on
	arena.roster_ver += 1


## Holy-Moly Roly-Poly: curl up for a roll. Untargetable, but splash finds it.
func _start_tumble() -> void:
	tumbling = true
	tumble_s = 0.0
	tumble_hit = {}
	untargetable = true
	splashable = true
	stunned = 0.0
	target = null
	state = S.APPROACH
	if arena != null:
		arena.roster_ver += 1


## One tick of the roll: tumble.distance tiles forward over tumble.time s
## (the ground's own rules hold it back), battering and stunning everything
## within tumble.radius, once each; then it uncurls.
func _tick_tumble(delta: float) -> void:
	var spd: float = float(tumble_cfg["distance"]) * float(arena.TILE) / maxf(0.05, float(tumble_cfg["time"]))
	var old := position
	position += tumble_dir * spd * delta
	_gate_step(old)
	moved_this_frame = true
	move_dir = tumble_dir
	# picture only: how far round the ball has turned
	tumble_spin += spd * delta / maxf(1.0, radius_t * float(arena.TILE))
	_tumble_hits()
	tumble_s += delta
	if tumble_s >= float(tumble_cfg["time"]):
		_end_tumble()


func _tumble_hits() -> void:
	var r := float(tumble_cfg["radius"])
	for e in arena.area_victims(team).duplicate():
		if not is_instance_valid(e) or e.dead or e.get("flying") == true:
			continue
		var id: int = e.get_instance_id()
		if tumble_hit.has(id):
			continue
		if arena.tiles_between(position, e.position) > r + float(e.get_radius_t()) * 0.5:
			continue
		tumble_hit[id] = true
		arena.deal_damage(e, _as_upgraded(float(tumble_cfg["dmg"])), position, self)
		if is_instance_valid(e) and not e.dead and not e.is_tower() and e.get("stunned") != null:
			e.stunned = maxf(float(e.stunned), float(tumble_cfg["stun"]))


func _end_tumble() -> void:
	tumbling = false
	tumble_s = -1.0
	untargetable = false
	splashable = false
	atk_cd = 0.0
	arena.roster_ver += 1


## A threshold drawn as a tick on the HP bar (Wu's rage has its own): where
## the dragon's chains burst, the alchemist turns, the Roly-Poly rolls again.
## -1 for none (or once it has happened).
func hp_mark() -> float:
	if kind == "dragon" and not flying:
		return 0.5
	if kind == "alchemist" and not phase2:
		return 0.5
	if not tumble_cfg.is_empty() and not tumble_again_used:
		return float(tumble_cfg["again_at"])
	return -1.0


## The way `t` faces: at its own target, else the way it moves, else its side.
func _facing_of(t: Node) -> Vector2:
	var tt = t.get("target")
	if tt != null and is_instance_valid(tt):
		var d: Vector2 = tt.position - t.position
		if d.length() > 1.0:
			return d.normalized()
	var md = t.get("move_dir")
	if md is Vector2 and (md as Vector2).length() > 0.01:
		return (md as Vector2).normalized()
	var f = t.get("facing")
	return Vector2(float(f) if f != null and absf(float(f)) > 0.01 else 1.0, 0.0)


## Bugssassin with a target. Seen, he fights like anyone. Cloaked, he works
## round behind it (by its side if he is in front) and strikes only from more
## than 110 degrees off the way it faces: the ambush.
func _tick_assassin(delta: float, gap: float) -> void:
	if not cloaked:
		if gap <= reach:
			state = S.ATTACK
			_attack()
		else:
			state = S.APPROACH
			_move(delta)
		return
	var fwd := _facing_of(target)
	var to_me: Vector2 = position - target.position
	var behind: bool = to_me.length() > 0.01 and to_me.normalized().dot(fwd) <= BEHIND_DOT
	if behind and gap <= reach:
		state = S.ATTACK
		if atk_cd <= 0.0:
			_ambush()
		return
	state = S.APPROACH
	var ring: float = (radius_t + float(target.get_radius_t()) + 0.3) * float(arena.TILE)
	var goal: Vector2 = target.position - fwd * ring
	if to_me.dot(fwd) > -ring * 0.5:
		# not round the back yet: past its side first, never through it
		var side := Vector2(-fwd.y, fwd.x)
		if to_me.dot(side) < 0.0:
			side = -side
		goal = target.position + side * ring - fwd * ring * 0.5
	_move(delta, goal)


## Out of the cloak: dmg x first_mult from behind, and now he can be seen.
func _ambush() -> void:
	_face(target)
	_mark_attack()
	atk_cd = interval
	ambush_t = AMBUSH_SHOW
	_set_cloak(false)
	var hit: float = dmg * float(cloak_cfg["first_mult"])
	arena.reserve_damage(get_instance_id(), target, hit)
	arena.deal_damage(target, hit, position, self)
	arena.release_reservation(get_instance_id())


## Hallucigenia's spines: a melee blow on it (the attacker's own body, less
## than thorns.melee reach, as the wool) is pricked back and the attacker
## stunned. Even the blow that kills it is, like the hedgehog's quills. The
## guard stops the prick setting off another thorny thing's reply.
func _thorns_hit(from: Vector2, attacker: Node) -> void:
	if arena.damage_guard != 0:
		return
	if attacker == null or not is_instance_valid(attacker) or attacker == self or not (attacker is DDUnit):
		return
	if attacker.dead or attacker.is_tower() or attacker.is_building():
		return
	if from.distance_to(attacker.position) > 1.0:
		# a projectile or a thrown spear: hit from range
		return
	if float(attacker.reach) >= float(thorns_cfg["melee"]):
		return
	prick_t = PRICK_SHOW
	arena.damage_guard += 1
	arena.deal_damage(attacker, _as_upgraded(float(thorns_cfg["dmg"])), position, self)
	arena.damage_guard = maxi(0, arena.damage_guard - 1)
	if is_instance_valid(attacker) and not attacker.dead:
		attacker.stunned = maxf(float(attacker.stunned), float(thorns_cfg["stun"]))


## The hedgehog's reach attack: ball up, quills out at everything inside thorn
## reach, and a short shove — short enough that nothing leaves the thorns, which
## is where the reflection happens. It never opens up again on its own; that is
## the uncurl above, and it only happens when the thorns can reach nothing.
func _curl() -> void:
	curled = true
	state = S.IDLE
	target = null
	atk_cd = 0.0
	var burst := _as_upgraded(float(curl_cfg["burst_dmg"]))
	var tr := float(curl_cfg["thorn_range"])
	var push := float(curl_cfg["push"])
	for e in arena.area_victims(team).duplicate():
		if not is_instance_valid(e) or e.dead:
			continue
		# the hedgehog never picks a fight in the air: the burst is a ground shove
		if e.get("flying") == true:
			continue
		var gap: float = arena.gap_between(position, e.position, radius_t, float(e.get_radius_t()))
		if gap > tr:
			continue
		if arena.can_damage(e):
			arena.deal_damage(e, burst, position, self)
		if e.has_method("apply_impulse"):
			# never shove a unit out of thorn reach
			var shove: float = minf(push, maxf(tr - gap - 0.1, 0.0))
			if shove > 0.02:
				var d: Vector2 = e.position - position
				if d.length() < 0.01:
					d = Vector2(facing, 1.0)
				e.apply_impulse(d.normalized(), shove, float(curl_cfg["push_time"]))


## Balled up without attacking: a flyer that dives on it cannot be chased, so the
## hedgehog simply closes up and lets the quills answer the next hit.
func _curl_up() -> void:
	curled = true
	state = S.IDLE
	target = null
	atk_cd = 0.0


## The female mantis's hit. Before she has eaten her mate: the thrown scythe
## only. After: claws for anything within melee_reach, the scythe for the rest.
## Both come faster while the rage lasts.
func _attack_mantis() -> void:
	var faster: float = float(devour_cfg["rage_attack"]) if rage_t > 0.0 else 1.0
	if absf(target.position.x - position.x) > 1.0:
		facing = signf(target.position.x - position.x)
	var gap: float = arena.gap_between(position, target.position, radius_t, float(target.get_radius_t()))
	_mark_attack()
	if devoured and gap <= float(devour_cfg["melee_reach"]):
		atk_cd = float(devour_cfg["melee_interval"]) / faster
		claw_t = CLAW_SHOW
		var hit_dmg := _as_upgraded(float(devour_cfg["melee_dmg"]))
		if arena.can_damage(target):
			arena.reserve_damage(get_instance_id(), target, hit_dmg)
			arena.deal_damage(target, hit_dmg, position, self)
			arena.release_reservation(get_instance_id())
		return
	atk_cd = interval / faster
	# the throw is the same chop as the claws: the scythe leaves at the bottom
	claw_t = CLAW_SHOW
	arena.spawn_projectile(position, target.position, team, dmg, 0.0, shoots,
		get_instance_id(), "bolt", false, self, 620.0, target, shoot_payload)


## Her mate is alive, on the board, and down to devour.at_hp of his HP.
func _mate_ready_to_eat() -> bool:
	if mate == null or not is_instance_valid(mate) or mate.dead or mate.hp <= 0.0 or mate.boarding:
		return false
	return mate.hp <= mate.max_hp * float(devour_cfg["at_hp"])


## Off the ground towards him, from wherever she is. He is held (frozen and
## unkillable) until she lands, so the meal always happens.
func _start_devour() -> void:
	devour_phase = 1
	devour_t = 0.0
	devour_from = position
	target = null
	state = S.APPROACH
	if mate.riding:
		mate.dismount()
	mate.held = true
	mate.invincible = true
	if absf(mate.position.x - position.x) > 1.0:
		facing = signf(mate.position.x - position.x)


func _tick_devour(delta: float) -> void:
	devour_t += delta
	if devour_phase == 1:
		var lt: float = maxf(0.05, float(devour_cfg["leap_time"]))
		var goal := devour_from
		if mate != null and is_instance_valid(mate) and not mate.dead:
			# she lands at his shoulder, on the side she came from
			var side: float = -facing
			goal = mate.position + Vector2(side * (radius_t + float(mate.radius_t)) * 0.55 * arena.TILE, 0.0)
		position = devour_from.lerp(goal, clampf(devour_t / lt, 0.0, 1.0))
		if devour_t >= lt:
			_eat_mate()
			devour_phase = 2
			devour_t = 0.0
		return
	# chewing: she stays put for bite_time, then fights on
	if devour_t >= float(devour_cfg["bite_time"]):
		devour_phase = 0
		atk_cd = 0.0
		state = S.APPROACH


## His head comes off: he drops out of the fight as a corpse, and she is healed
## (past her max, up to overheal), enraged and armed with claws.
func _eat_mate() -> void:
	if mate != null and is_instance_valid(mate) and not mate.dead:
		mate.lose_head(float(devour_cfg["corpse_time"]))
	mate = null
	devoured = true
	hp = maxf(hp, minf(hp + max_hp * float(devour_cfg["heal"]), max_hp * float(devour_cfg["overheal"])))
	rage_used = true
	rage_regen = 0.0
	rage_t = float(devour_cfg["rage_time"])
	speed = ground_speed * float(devour_cfg["rage_speed"])
	claw_t = CLAW_SHOW
	arena.shake(2.0)
	arena.banner_flash("She bites his head off!")


## The male mantis's end: out of `units` at once (nothing targets or counts him),
## but his headless body is drawn where he fell for `seconds`, then fades.
func lose_head(seconds: float) -> void:
	if dead:
		return
	dead = true
	arena.roster_ver += 1
	hp = 0.0
	held = false
	invincible = false
	headless = true
	corpse_t = maxf(0.05, seconds)
	z_index = 3
	arena.unregister(self)
	queue_redraw()


func _mark_attack() -> void:
	cloak_idle = 0.0
	if target == null or not is_instance_valid(target):
		return
	attack_dir = (target.position - position)
	if attack_dir.length() > 0.01:
		attack_dir = attack_dir.normalized()
	else:
		attack_dir = Vector2.RIGHT
	attack_stretch = ATTACK_STRETCH


func _kick() -> void:
	if target == null or not is_instance_valid(target):
		return
	var dir: Vector2 = target.position - position
	if dir.length() < 0.01:
		dir = Vector2(facing, 0.0)
	dir = dir.normalized()
	if arena.can_damage(target):
		arena.deal_damage(target, _as_upgraded(float(boom_cfg["kick_dmg"])), position)
	if target.has_method("apply_impulse"):
		target.apply_impulse(dir, float(boom_cfg["kick_push"]), 0.25)
	apply_impulse(-dir, float(boom_cfg["self_push"]), 0.28)


## Where the dragon's fire lands in world space: under it, a little ahead.
func dragon_fire_point() -> Vector2:
	return position + Vector2(facing * DRAGON_FIRE_AHEAD, DRAGON_FIRE_BELOW) * arena.TILE


## Fire rains from the airborne dragon onto the ground below: 25 damage a second
## to whatever is standing in the one tile patch. Flying units are above it.
func _tick_fire_breath(delta: float) -> void:
	fire_tick -= delta
	if fire_tick > 0.0:
		return
	fire_tick = DRAGON_FIRE_TICK
	var at := dragon_fire_point()
	var hit: float = _as_upgraded(DRAGON_FIRE_DPS * DRAGON_FIRE_TICK)
	# the fire does not care whose colours you wear: every ground body under it burns
	for e in arena.units.duplicate():
		if not is_instance_valid(e) or e.dead or e == self or e.get("flying") == true:
			continue
		if e.get("riding") == true:
			# it burns once, through the back it is on
			continue
		if arena.tiles_between(at, e.position) <= DRAGON_FIRE_RADIUS + float(e.get_radius_t()):
			arena.deal_damage(e, hit, at, self)
	for tw in arena.towers:
		if not is_instance_valid(tw) or tw.dead or int(tw.team) == team:
			continue
		if arena.tiles_between(at, tw.position) <= DRAGON_FIRE_RADIUS + 0.7:
			arena.deal_damage(tw, hit, at, self)


## The airborne dragon's fire: a burning patch on the ground with a column of
## green flame pouring into it from the maw.
func _draw_fire_breath(px: float) -> void:
	var f := facing if absf(facing) > 0.01 else 1.0
	var patch: Vector2 = Vector2(f * DRAGON_FIRE_AHEAD, DRAGON_FIRE_BELOW) * arena.TILE
	var rad: float = DRAGON_FIRE_RADIUS * arena.TILE
	var team_col: Color = arena.team_color(int(team))
	var deep: Color = team_col.darkened(0.45)
	var hot: Color = team_col.lerp(Color(1.0, 0.98, 0.95), 0.6)
	var flick := 0.5 + 0.5 * sin(clock * 17.0)
	var flick2 := 0.5 + 0.5 * sin(clock * 23.0 + 1.7)
	draw_set_transform(patch, 0.0, Vector2(1.0, 0.45))
	draw_circle(Vector2.ZERO, rad * (0.98 + 0.03 * flick), Color(deep.r, deep.g, deep.b, 0.62))
	draw_circle(Vector2.ZERO, rad * (0.72 + 0.07 * flick2), Color(team_col.r, team_col.g, team_col.b, 0.62))
	draw_circle(Vector2.ZERO, rad * 0.44, Color(hot.r, hot.g, hot.b, 0.75))
	draw_arc(Vector2.ZERO, rad * (0.98 + 0.03 * flick), 0.0, TAU, 40, Color(hot.r, hot.g, hot.b, 0.55), 3.0, true)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# a few tongues licking up out of the patch
	for i in 4:
		var ang := float(i) * 1.7 + flick * 0.6
		var base_at: Vector2 = patch + Vector2(cos(ang), sin(ang) * 0.42) * rad * 0.62
		var tall: float = rad * (0.28 + 0.18 * (0.5 + 0.5 * sin(clock * 21.0 + float(i) * 2.1)))
		draw_line(base_at, base_at + Vector2(0.0, -tall), Color(team_col.r, team_col.g, team_col.b, 0.5), rad * 0.14, true)
		draw_line(base_at, base_at + Vector2(0.0, -tall * 0.7), Color(hot.r, hot.g, hot.b, 0.5), rad * 0.06, true)
	var maw := Vector2(f * px * 0.5, -px * 0.5)
	for i in 3:
		var q := float(i) - 1.0
		var wob := sin(clock * 13.0 + float(i) * 1.3) * rad * 0.1
		draw_line(maw + Vector2(wob, 0.0), patch + Vector2(q * rad * 0.3, -rad * 0.1),
			Color(team_col.r, team_col.g, team_col.b, 0.28), rad * 0.34, true)
		draw_line(maw + Vector2(wob, 0.0), patch + Vector2(q * rad * 0.3, -rad * 0.1),
			Color(hot.r, hot.g, hot.b, 0.34), rad * 0.14, true)


## The flame leaving the dragon's mouth: short, flickering, aimed straight down.
func _draw_maw_flame(px: float) -> void:
	var f := facing if absf(facing) > 0.01 else 1.0
	var maw := Vector2(f * px * 0.52, -px * 0.5)
	for i in 3:
		var q := float(i) - 1.0
		var len_px: float = px * (0.32 + 0.14 * (0.5 + 0.5 * sin(clock * 19.0 + float(i))))
		var tip := maw + Vector2(q * px * 0.14 + sin(clock * 15.0 + float(i)) * px * 0.06, len_px)
		var team_col: Color = arena.team_color(int(team))
		var hot: Color = team_col.lerp(Color(1.0, 0.98, 0.95), 0.6)
		draw_line(maw, tip, Color(team_col.r, team_col.g, team_col.b, 0.5), px * 0.16, true)
		draw_line(maw, tip, Color(hot.r, hot.g, hot.b, 0.6), px * 0.07, true)


func _take_off() -> void:
	flying = true
	speed = ground_speed * 1.9
	reach = 2.6
	target = null
	atk_cd = 0.6
	arena.banner_flash("The chains break — the dragon takes to the skies!")


## The Azure Drake, every tick it is not stunned or shoved.
##   FLY:    no troop in aggro: fly at the nearest tower / building and spit
##           fireballs at it from fire_range. A troop in aggro: HOVER.
##   HOVER:  `hover` s on the spot; the fireball goes at `fire_at` s.
##   DIVE:   wings tucked, speed x dive_mult, straight at it. Contact with a
##           ground troop: LAND (dmg x land_mult, then grounded for good).
##           Contact with a flyer: one claw, and it stays up (FLY).
##   LAND:   land_time s coming down (picture), committed.
##   GROUND: walks at `walk`, claws; each new target gets one fireball first.
func _tick_drake(delta: float) -> void:
	breath_t = maxf(0.0, breath_t - delta)
	drake_tuck = move_toward(drake_tuck, 1.0 if drake_phase == DRAKE_DIVE else 0.0, delta * 6.0)
	match drake_phase:
		DRAKE_FLY:
			var prey := _drake_prey()
			if prey != null:
				target = prey
				drake_phase = DRAKE_HOVER
				drake_t = 0.0
				drake_fired = false
				state = S.IDLE
				return
			if target == null or not _target_valid(target) or not (target.is_building() or target.is_tower()):
				target = _acquire()
			if target == null:
				target = arena.nearest_enemy_tower(team, position)
			if target == null:
				state = S.APPROACH
				return
			if arena.tiles_between(position, target.position) > float(drake_cfg["fire_range"]):
				state = S.APPROACH
				_move(delta)
				return
			state = S.ATTACK
			_face(target)
			if atk_cd <= 0.0:
				_drake_fire(target)
				atk_cd = float(drake_cfg["fire_every"])
		DRAKE_HOVER:
			if target == null or not _target_valid(target):
				drake_phase = DRAKE_FLY
				return
			state = S.IDLE
			_face(target)
			drake_t += delta
			if not drake_fired and drake_t >= float(drake_cfg["fire_at"]):
				drake_fired = true
				_drake_fire(target)
			if drake_t >= float(drake_cfg["hover"]):
				drake_phase = DRAKE_DIVE
				speed = ground_speed * float(drake_cfg["dive_mult"])
		DRAKE_DIVE:
			if target == null or not _target_valid(target):
				# the prey is gone: back to flying
				drake_phase = DRAKE_FLY
				speed = ground_speed
				return
			var gap: float = arena.gap_between(position, target.position, radius_t, float(target.get_radius_t()))
			if gap > float(drake_cfg["contact"]):
				state = S.APPROACH
				_move(delta)
				return
			speed = ground_speed
			if target.get("flying") == true:
				# a flyer: one claw in passing, and it stays in the air
				arena.reserve_damage(get_instance_id(), target, dmg)
				arena.deal_damage(target, dmg, position, self)
				arena.release_reservation(get_instance_id())
				_mark_attack()
				drake_phase = DRAKE_FLY
				atk_cd = float(drake_cfg["fire_every"])
				return
			_drake_land()
		DRAKE_LAND:
			drake_t += delta
			state = S.IDLE
			if drake_t >= float(drake_cfg["land_time"]):
				drake_phase = DRAKE_GROUND
				state = S.APPROACH
		DRAKE_GROUND:
			if target == null or not _target_valid(target):
				target = _acquire()
			elif atk_cd <= 0.0:
				var cand: Node = _acquire()
				if cand != null and cand != target and arena.tiles_between(position, cand.position) \
						< arena.tiles_between(position, target.position) - 0.3:
					target = cand
			if target == null:
				target = arena.nearest_enemy_tower(team, position)
			if target == null:
				state = S.IDLE
				return
			# a new target gets one fireball, once it is in range
			var tid: int = target.get_instance_id()
			if tid != drake_fired_at and arena.tiles_between(position, target.position) <= float(drake_cfg["fire_range"]):
				drake_fired_at = tid
				_face(target)
				_drake_fire(target)
			var g2: float = arena.gap_between(position, target.position, radius_t, float(target.get_radius_t()))
			if g2 <= reach:
				state = S.ATTACK
				_attack()
			else:
				state = S.APPROACH
				_move(delta)


## The nearest enemy troop (not a building or a tower) inside aggro, ground or air.
func _drake_prey() -> Node:
	var best: Node = null
	var best_d := INF
	for e in arena.enemy_units(team):
		if not is_instance_valid(e) or e.dead or e.is_building() or e.is_tower():
			continue
		if e.get("untargetable") == true or arena.is_doomed(e):
			continue
		if e.get("flying") == true and not hits_air:
			continue
		var d: float = arena.tiles_between(position, e.position)
		if d <= aggro and d < best_d - 0.0001:
			best = e
			best_d = d
	return best


## One blue fireball at `t`, homing (it follows a moving troop). Its damage is
## fire_dmg / the card's dmg of this drake's own (upgraded) dmg.
func _drake_fire(t: Node) -> void:
	var card_dmg := float(DDCard.get_card(kind)["dmg"])
	var fire := dmg * float(drake_cfg["fire_dmg"]) / maxf(1.0, card_dmg)
	breath_t = BREATH_SHOW
	var mouth: Vector2 = position + Vector2(facing * radius_t * 0.9, -radius_t * 0.6) * arena.TILE
	arena.reserve_damage(get_instance_id(), t, fire)
	arena.spawn_projectile(mouth, t.position, team, fire, 0.0, "drakefire", get_instance_id(), "bolt", false, self,
		float(drake_cfg["fire_speed"]), t, {"seek": t})


## Down onto the troop it dived at: double damage, and it never flies again.
func _drake_land() -> void:
	var hit := dmg * float(drake_cfg["land_mult"])
	arena.reserve_damage(get_instance_id(), target, hit)
	arena.deal_damage(target, hit, position, self)
	arena.release_reservation(get_instance_id())
	flying = false
	hits_air = bool(drake_cfg.get("ground_hits_air", false))
	speed = float(drake_cfg["walk"])
	ground_speed = speed
	drake_phase = DRAKE_LAND
	drake_t = 0.0
	drake_fired_at = target.get_instance_id() if is_instance_valid(target) else 0
	atk_cd = float(drake_cfg["land_time"])
	state = S.IDLE
	# flying is part of who can target it: the roster caches must rebuild
	arena.roster_ver += 1
	arena.shake(3.0)
	arena.spawn_splash_ring(position, 0.9, team)


func _face(t: Node) -> void:
	if absf(t.position.x - position.x) > 1.0:
		facing = signf(t.position.x - position.x)


func _target_valid(t: Node) -> bool:
	if t == null or not is_instance_valid(t):
		return false
	if t.get("dead") == true:
		return false
	if int(t.get("team")) == team:
		return false
	if t.get("riding") == true:
		# climbed onto a Nessie: she is what there is to hit
		return false
	if t.get("flying") == true and not hits_air:
		return false
	if _water_between(t) and not t.is_tower() and not _reachable(t, 0.5):
		# (exact, a target at the very edge of reach is kept while it is in it: a
		# wind-up is not thrown away)
		return exact_shore and _in_reach(t)
	return true


func _in_reach(e: Node) -> bool:
	return arena.gap_between(position, e.position, radius_t, float(e.get_radius_t())) <= reach


## How near (edge to edge) it can get to `e` without leaving the water, exactly.
func shore_gap(e: Node) -> float:
	var at: Vector2 = arena.terrain.wet_point(e.position)
	return arena.tiles_between(at, e.position) - float(e.get_radius_t()) - radius_t


## Whether this troop can get within reach of `e` (plus `slack` tiles): a water
## troop only from the water, a ground troop only from the bank when `e` is a
## water troop out in the river. Everything else can always be reached.
func _reachable(e: Node, slack: float = 0.0) -> bool:
	if flying or riding or amphibian:
		return true
	var er: float = float(e.get_radius_t())
	if exact_shore:
		# no slack: what it picks is what it keeps
		return shore_gap(e) <= reach - 0.03
	if swimmer:
		return arena.terrain.swim_gap(e.position, er, radius_t) <= reach + 0.1 + slack
	if e.get("swimmer") == true or e.get("amphibian") == true:
		return arena.terrain.river_gap(e.position) - er - radius_t <= reach + slack
	return true


## Whether water can come between this troop and `e` (then ask _reachable):
## either is a water troop, or `e` can swim out from the bank.
func _water_between(e: Node) -> bool:
	return swimmer or e.get("swimmer") == true or e.get("amphibian") == true


## Where a hatchery's units come out: front and centre of the building.
func _hatch_spot() -> Vector2:
	var fwd := 1.0 if team == 0 else -1.0
	var fp: Array = DDCard.get_card(kind).get("footprint", [1, 1])
	var depth: float = float(fp[1]) * 0.5 + 0.45
	return position + Vector2(fwd * depth * float(arena.TILE), 0.0)


func _tick_summon(delta: float) -> void:
	summon_cd = maxf(0.0, summon_cd - delta)
	if summon_cd > 0.0:
		return
	if summon_cfg.has("spot"):
		# the hatchery: one body out of the front hatch, centred on the building,
		# on a fixed cadence rather than waiting for company
		summon_cd = float(summon_cfg.get("interval", 12.0))
		arena.spawn_troop(String(summon_cfg["unit"]), team, _hatch_spot(), true)
		if not bool(summon_cfg.get("quiet", false)):
			arena.shake(1.2)
		return
	var rng_t := float(summon_cfg["range"])
	var near := false
	for e in arena.enemy_entities(team):
		if not is_instance_valid(e) or e.dead:
			continue
		if arena.tiles_between(position, e.position) <= rng_t:
			near = true
			break
	if not near:
		return
	summon_cd = float(summon_cfg["cooldown"])
	var kind_s := String(summon_cfg["unit"])
	var closest: Node = null
	var best := INF
	for e in arena.enemy_entities(team):
		if not is_instance_valid(e) or e.dead:
			continue
		var d2: float = arena.tiles_between(position, e.position)
		if d2 <= rng_t and d2 < best:
			best = d2
			closest = e
	var dir := Vector2(-1.0 if team == 0 else 1.0, 0.0)
	if closest != null:
		var raw: Vector2 = closest.position - position
		if raw.length() > 0.001:
			dir = DDBoard.snap16(raw)
	var at: Vector2 = position + dir * 1.3 * float(arena.TILE)
	arena.spawn_troop(kind_s, team, at, true)
	arena.shake(2.0)


## Enkidu's throw: spear in hand and off cooldown, nothing already inside
## throw_min (that is hand-to-hand), and a ground troop whose centre is in the
## throw_min .. throw_range band — the nearest such one takes the spear. Flyers,
## buildings and towers are never thrown at. Returns true if he threw.
func _try_throw() -> bool:
	if spear_away > 0.0 or atk_cd > 0.0:
		return false
	var lo: float = float(spear_cfg["throw_min"])
	var hi: float = float(spear_cfg["throw_range"])
	var pick: Node = null
	var best := INF
	for e in arena.enemy_entities(team):
		if not is_instance_valid(e) or e.dead:
			continue
		var d: float = arena.tiles_between(position, e.position)
		if d < lo and _target_valid(e):
			# something is already in close: he fights it with the spear in hand
			return false
		if e.get("flying") == true or e.is_building() or e.is_tower():
			continue
		if d >= lo and d <= hi and d < best and _target_valid(e):
			best = d
			pick = e
	if pick == null:
		return false
	target = pick
	if absf(pick.position.x - position.x) > 1.0:
		facing = signf(pick.position.x - position.x)
	_mark_attack()
	atk_cd = base_interval
	arena.spawn_projectile(position + Vector2(0.0, -radius_t * float(arena.TILE) * 0.6), pick.position, team,
		_as_upgraded(float(spear_cfg["throw_dmg"])), 0.0, "javelin", get_instance_id(), "bolt", false, self,
		float(spear_cfg["throw_speed"]), pick, {"seek": pick})
	# the short sword until the spear is back: shorter, quicker, ground only
	spear_away = float(spear_cfg["away_time"])
	dmg = _as_upgraded(float(spear_cfg["sword_dmg"]))
	reach = float(spear_cfg["sword_reach"])
	interval = float(spear_cfg["sword_interval"])
	hits_air = false
	state = S.ATTACK
	return true


## The frog on the ground: leap if anything is in range, otherwise hop toward
## its target (a hop, once started, finishes; the rest between hops is where it
## can turn).
func _tick_frog(delta: float) -> void:
	if frog_hop_t > 0.0:
		var hop_time: float = float(frog_cfg["hop_time"])
		var step: float = float(frog_cfg["hop"]) / hop_time
		var spd: float = step * _speed_mult()
		position += frog_dir * spd * float(arena.TILE) * minf(delta, frog_hop_t)
		frog_hop_t = maxf(0.0, frog_hop_t - delta)
		moved_this_frame = true
		return
	var prey := _frog_prey()
	if prey == null and riding:
		# no hops on a back; the leap is how it gets off
		state = S.IDLE
		return
	if prey != null:
		frog_leaping = true
		frog_leap_t = 0.0
		frog_from = position
		frog_victim = prey
		frog_to = prey.position
		if absf(prey.position.x - position.x) > 1.0:
			facing = signf(prey.position.x - position.x)
		return
	frog_rest = maxf(0.0, frog_rest - delta)
	if frog_rest > 0.0 or target == null or not is_instance_valid(target):
		state = S.IDLE
		return
	state = S.APPROACH
	var wp: Vector2 = arena.route_point(position, target.position)
	var dir := wp - position
	if dir.length() < 1.0:
		dir = target.position - position
	if dir.length() < 0.001:
		return
	frog_dir = dir.normalized()
	if absf(frog_dir.x) > 0.05:
		facing = signf(frog_dir.x)
	frog_hop_t = float(frog_cfg["hop_time"])
	frog_rest = float(frog_cfg["rest"])


## The nearest ground enemy (troop, building or tower) whose edge is within
## leap_range tiles of the frog's centre. Flyers are out of reach.
func _frog_prey() -> Node:
	var best: Node = null
	var best_d := INF
	var rng: float = float(frog_cfg["leap_range"])
	for e in arena.enemy_entities(team):
		if not is_instance_valid(e) or e.dead:
			continue
		if e.get("flying") == true:
			continue
		var d: float = arena.tiles_between(position, e.position) - float(e.get_radius_t())
		if d <= rng and d < best_d:
			best_d = d
			best = e
	return best


func _tick_frog_leap(delta: float) -> void:
	frog_leap_t += delta
	if frog_victim != null and is_instance_valid(frog_victim) and not frog_victim.dead:
		# it follows its prey through the air: the landing is on it, not where it was
		frog_to = frog_victim.position
	var f: float = clampf(frog_leap_t / float(frog_cfg["leap_time"]), 0.0, 1.0)
	position = frog_from.lerp(frog_to, f)
	if f >= 1.0:
		_frog_burst()


## Landing: 10 poison on every ground enemy the `burst` circle touches (any part
## of its body; bodies cannot overlap, so measured to the centre it would only
## ever reach the one it landed on), and the frog is spent.
func _frog_burst() -> void:
	frog_leaping = false
	# for --scenario=frog: where the last burst went off
	arena.set_meta("frog_burst", position)
	var r: float = float(frog_cfg["burst"])
	for e in arena.area_victims(team):
		if not is_instance_valid(e) or e.dead or e.get("flying") == true:
			continue
		if not e.has_method("add_poison"):
			continue
		if arena.tiles_between(position, e.position) <= r + float(e.get_radius_t()):
			e.add_poison(_as_upgraded(float(frog_cfg["poison"])))
	arena.spawn_splash_ring(position, r, team)
	hp = 0.0
	# it spent itself: nothing killed it, so nothing (a zombie) gets to raise it
	last_attacker = null
	_die()


func _spear_back() -> void:
	dmg = base_dmg
	reach = ground_reach
	interval = base_interval
	hits_air = true


## The Nekomancer's ritual: on its clock the wind catches her cloak and two
## pentagrams open on the forward diagonals, `dist` tiles out. Each one raises
## its unit itself, `delay` seconds later.
func _tick_ritual(delta: float) -> void:
	ritual_cd -= delta
	if ritual_cd > 0.0:
		return
	ritual_cd += float(ritual_cfg["every"])
	cloak_t = CLOAK_WIND
	var fwd := 1.0 if team == 0 else -1.0
	var dist_px: float = float(ritual_cfg["dist"]) * float(arena.TILE)
	for side in [-1.0, 1.0]:
		var spot: Vector2 = position + Vector2(fwd, side).normalized() * dist_px \
			+ Vector2(fwd, 0.0) * float(ritual_cfg.get("ahead", 0.0)) * float(arena.TILE)
		# off the board or under a building: pulled back toward her until it fits
		for i in 6:
			var tl: Vector2i = arena.tile_of(spot)
			if arena.valid_tile(tl) and arena.building_at(tl) == null:
				break
			spot = spot.lerp(position, 0.35)
		var p: Node2D = PENTAGRAM.new()
		p.setup(arena, team, String(ritual_cfg["unit"]), spot, float(ritual_cfg["delay"]))
		arena.add_child(p)


## A spartan's attack: a spear poke out to reach, or, with the shield broken and
## the target within the dagger's reach, a stab between every two pokes (each
## half an interval apart). Behind a raised shield it all comes slower.
func _attack_spartan() -> void:
	var gap: float = arena.gap_between(position, target.position, radius_t, float(target.get_radius_t()))
	if absf(target.position.x - position.x) > 1.0:
		facing = signf(target.position.x - position.x)
	var close: bool = shield_hp <= 0.0 and not dagger_cfg.is_empty() and gap <= float(dagger_cfg["reach"])
	var stab: bool = close and dagger_next
	var hit: float = _as_upgraded(float(dagger_cfg["dmg"])) if stab else dmg
	_mark_attack()
	if stab:
		stab_t = STAB_SHOW
		dagger_next = false
	else:
		poke_t = POKE_SHOW
		poke_to = target.position
		dagger_next = true
	var iv := interval
	if shield_up:
		iv *= float(shield_cfg["attack_mult"])
	if close:
		iv *= 0.5
	atk_cd = iv
	if arena.can_damage(target):
		arena.reserve_damage(get_instance_id(), target, hit)
		arena.deal_damage(target, hit, position, self)
		arena.release_reservation(get_instance_id())


func _pack_leader() -> Node:
	for m in pack["members"]:
		if is_instance_valid(m) and not m.dead and not m.riding and not m.boarding:
			return m
	return null


func _pack_alive() -> Array:
	var out: Array = []
	for m in pack["members"]:
		# one on a Nessie's back has left the ring
		if is_instance_valid(m) and not m.dead and not m.riding and not m.boarding:
			out.append(m)
	return out


## Ground a body can stand on: on the board, and out of the river unless on a
## bridge deck (3 tiles wide, arena.on_bridge_deck).
func _ground_ok(at: Vector2) -> bool:
	var tl: Vector2i = arena.tile_of(at)
	if not arena.valid_tile(tl):
		return false
	if tl.y >= arena.RIVER_TOP and tl.y <= arena.RIVER_BOTTOM:
		return arena.on_bridge_deck(at)
	return true


## The pack's brain, run by its leader once a tick: where the pack is (the
## middle of the living wolves), what it is hunting, whether it has arrived, how
## far the ring has turned, and whose turn it is to go in.
func _tick_pack(delta: float) -> void:
	var alive := _pack_alive()
	if alive.is_empty():
		return
	var c := Vector2.ZERO
	for m in alive:
		c += m.position
	c /= float(alive.size())
	pack["center"] = c
	var tgt = pack.get("target")
	var ok: bool = tgt != null and is_instance_valid(tgt) and not tgt.dead and _target_valid(tgt)
	var on_structure: bool = ok and (tgt.is_building() or tgt.is_tower())
	pack["rethink"] = float(pack.get("rethink", 0.0)) - delta
	# a troop is hunted until it dies; a structure is only what they do while
	# there is no troop in reach, so they keep looking
	if not ok or (on_structure and float(pack["rethink"]) <= 0.0):
		pack["rethink"] = float(pack_cfg["rethink"])
		var pick: Node = _pack_prey(c)
		if pick == null:
			pick = tgt if on_structure else _pack_structure(c)
		if pick != tgt:
			pack["target"] = pick
			pack["engaged"] = false
			pack["turn"] = 0.0
			tgt = pick
		ok = pick != null
	if not ok:
		return
	var tr := float(tgt.get_radius_t())
	var ring := float(pack_cfg["ring"])
	var dist: float = arena.tiles_between(c, tgt.position)
	if bool(pack.get("engaged", false)) and dist > tr + ring + 3.0:
		# it got away from the ring: run it down together again
		pack["engaged"] = false
	if not bool(pack.get("engaged", false)):
		if dist > tr + ring + 1.0:
			return
		pack["engaged"] = true
		pack["turn"] = 0.0
		pack["spin"] = 0.0
		pack["base"] = DDMath.angle_of((c - tgt.position))
	if not (tgt.is_building() or tgt.is_tower()):
		pack["spin"] = float(pack["spin"]) + float(pack_cfg["spin"]) * delta
	pack["turn"] = float(pack["turn"]) - delta
	if float(pack["turn"]) > 0.0:
		return
	# clockwork: the next wolf in the rotation that can go, goes
	var members: Array = pack["members"]
	var n := members.size()
	var start := int(pack.get("next", 0))
	for k in n:
		var idx := (start + k) % n
		var w = members[idx]
		if not is_instance_valid(w) or w.dead or w.wolf_lunge or w.riding or w.boarding:
			continue
		if w.stunned > 0.0 or w.knock_time > 0.0 or w.deploy_timer > 0.0:
			continue
		w.wolf_lunge = true
		w.wolf_lunge_t = 0.0
		pack["next"] = (idx + 1) % n
		# one steady beat, however many are left: interval / the full pack
		pack["turn"] = float(pack["turn"]) + interval / float(n)
		return
	pack["turn"] = 0.0


## The loneliest ground troop within `hunt` tiles of the pack: the one whose
## nearest friend (troop, building or tower) is furthest away.
func _pack_prey(c: Vector2) -> Node:
	var best: Node = null
	var best_iso := -1.0
	var hunt := float(pack_cfg["hunt"])
	for e in arena.enemy_units(team):
		if not is_instance_valid(e) or e.dead or e.is_building() or not _target_valid(e):
			continue
		if arena.tiles_between(c, e.position) > hunt:
			continue
		var iso := 999.0
		for f in arena.units:
			if f == e or not is_instance_valid(f) or f.dead or int(f.team) != int(e.team):
				continue
			iso = minf(iso, arena.tiles_between(e.position, f.position))
		for tw in arena.towers:
			if not is_instance_valid(tw) or tw.dead or int(tw.team) != int(e.team):
				continue
			iso = minf(iso, arena.tiles_between(e.position, tw.position))
		if iso > best_iso + 0.0001 or (absf(iso - best_iso) <= 0.0001 and best != null and arena.sim_uid(e) < arena.sim_uid(best)):
			best_iso = iso
			best = e
	return best


## No troop to hunt: the nearest enemy building close enough to matter, else
## the nearest tower, as any troop would.
func _pack_structure(c: Vector2) -> Node:
	var best: Node = null
	var best_d := INF
	for e in arena.enemy_entities(team):
		if not is_instance_valid(e) or e.dead or not _target_valid(e):
			continue
		if not (e.is_building() or e.is_tower()):
			continue
		var d: float = arena.tiles_between(c, e.position)
		if not e.is_tower() and d > 7.5:
			continue
		if d < best_d:
			best_d = d
			best = e
	return best


## This wolf's place in the travelling diamond, mirrored for its side.
func _wolf_offset() -> Vector2:
	var offs: Array = DDCard.get_card(kind).get("swarm_offsets", [])
	var i: int = (pack["members"] as Array).find(self)
	if i < 0 or i >= offs.size():
		return Vector2.ZERO
	var xdir := 1.0 if team == 0 else -1.0
	var ydir := -1.0 if team == 0 else 1.0
	return Vector2(float(offs[i][0]) * xdir, float(offs[i][1]) * ydir) * float(arena.TILE)


## One wolf: dart in and bite when its turn comes; otherwise hold its place,
## in the diamond on the move or on the ring once the pack has arrived.
func _tick_wolf(delta: float) -> void:
	var tgt = pack.get("target")
	if tgt == null or not is_instance_valid(tgt) or tgt.dead:
		wolf_lunge = false
		state = S.IDLE
		return
	target = tgt
	var tr := float(tgt.get_radius_t())
	if wolf_lunge:
		wolf_lunge_t += delta
		if arena.gap_between(position, tgt.position, radius_t, tr) <= reach:
			_mark_attack()
			if absf(tgt.position.x - position.x) > 1.0:
				facing = signf(tgt.position.x - position.x)
			if arena.can_damage(tgt):
				arena.reserve_damage(get_instance_id(), tgt, dmg)
				arena.deal_damage(tgt, dmg, position, self)
				arena.release_reservation(get_instance_id())
			wolf_lunge = false
			state = S.ATTACK
			return
		if wolf_lunge_t > 1.2:
			# it could not get there: back to the ring, the turn is spent
			wolf_lunge = false
		else:
			state = S.ATTACK
			_step_to(tgt.position, speed * float(pack_cfg["lunge_mult"]), delta)
			return
	var c: Vector2 = pack.get("center", position)
	var engaged := bool(pack.get("engaged", false))
	var spot: Vector2
	if engaged:
		var alive := _pack_alive()
		var n := alive.size()
		var me := alive.find(self)
		var ring_r: float = (tr + float(pack_cfg["ring"])) * float(arena.TILE)
		var ang: float
		if tgt.is_building() or tgt.is_tower():
			# a structure: an arc on the side they came from
			ang = float(pack["base"]) + (float(me) - float(n - 1) * 0.5) * 0.7
		else:
			ang = float(pack["base"]) + float(pack["spin"]) + TAU * float(me) / float(n)
		spot = tgt.position + DDMath.from_angle(ang) * ring_r
		if not _ground_ok(spot):
			# in the river or off the board: the nearest good place round the ring
			for k in range(1, 10):
				var found := false
				for s in [1.0, -1.0]:
					var alt: Vector2 = tgt.position + DDMath.from_angle(ang + s * 0.35 * float(k)) * ring_r
					if _ground_ok(alt):
						spot = alt
						found = true
						break
				if found:
					break
	else:
		# on the move: the pack's middle walks the route, each wolf keeps its place
		var wp: Vector2 = arena.route_point(c, tgt.position)
		var ahead: Vector2 = wp - c
		if ahead.length() > float(arena.TILE):
			ahead = ahead.normalized() * float(arena.TILE)
		spot = c + ahead + _wolf_offset()
		if not _ground_ok(spot):
			# squeezing over a bridge: single file
			spot = c + ahead
	var dist := position.distance_to(spot)
	if engaged and absf(tgt.position.x - position.x) > 1.0:
		facing = signf(tgt.position.x - position.x)
	if dist < 2.0:
		state = S.IDLE
		return
	state = S.APPROACH
	var spd := speed
	if not engaged and dist > float(arena.TILE) * 1.5:
		# fallen behind (shoved, slowed): catch up
		spd *= 1.25
	_step_to(spot, spd, delta, engaged)


## An ant. It walks the shortest way to the tower like anyone. Troops are
## ignored, except one that has killed an ant in the last mark_time s: the
## closest such killer in sight is chased for as long as its mark lasts.
## Otherwise an enemy building in range comes first.
func _tick_ant(delta: float) -> void:
	# a marked ant-killer in sight comes first (the closest, not the latest);
	# then a building in range (the card is buildings_only); otherwise the lane
	var foe: Node = _ant_marked_foe()
	if foe == null:
		foe = _acquire()
		if foe != null and foe.is_tower():
			foe = null
	if foe != null:
		target = foe
	elif target == null or not _target_valid(target) or not target.is_tower():
		target = arena.nearest_enemy_tower(team, position)
	if target == null:
		state = S.IDLE
		return
	var gap: float = arena.gap_between(position, target.position, radius_t, float(target.get_radius_t()))
	if gap <= reach:
		state = S.ATTACK
		_attack()
		return
	state = S.APPROACH
	_move(delta)


## The closest enemy that killed one of this team's ants in the last mark_time s
## and is within this ant's aggro range (edge to edge), or null. The marks are
## pruned here as they expire.
func _ant_marked_foe() -> Node:
	if arena.ant_marks.is_empty():
		return null
	var now: int = int(arena.sim_frame)
	var best: Node = null
	var best_d := INF
	for k in arena.ant_marks.keys():
		var m: Dictionary = arena.ant_marks[k]
		var n = m["node"]
		if now > int(m["until"]) or n == null or not is_instance_valid(n) or bool(n.get("dead")):
			arena.ant_marks.erase(k)
			continue
		if int(m["team"]) != team:
			continue
		if n.get("flying") == true and not hits_air:
			continue
		var d: float = arena.gap_between(position, n.position, radius_t, float(n.get_radius_t()))
		# one it is already after stays its target while the mark lasts, even if
		# it runs out of sight; a new one has to be in sight
		if d > aggro and n != target:
			continue
		if d < best_d - 0.0001 or (absf(d - best_d) <= 0.0001 and best != null and arena.sim_uid(n) < arena.sim_uid(best)):
			best = n
			best_d = d
	return best


## Walk toward `goal` at `spd` tiles a second along the river-aware route,
## without overshooting it.
func _step_to(goal: Vector2, spd: float, delta: float, keep_facing: bool = false) -> void:
	if riding:
		return
	var wp: Vector2 = _waypoint(goal)
	var dir := wp - position
	if dir.length() < 1.0:
		dir = goal - position
	var dl := dir.length()
	if dl < 0.001:
		return
	var s: float = spd * _speed_mult() * float(arena.TILE) * delta
	var old := position
	position += dir / dl * minf(s, dl)
	_gate_step(old)
	if not keep_facing and absf(dir.x) > 0.05 * dl:
		facing = signf(dir.x)
	moved_this_frame = true


## Whether this unit could attack `e` at all (air, buildings only, troops only,
## the water), whatever the distance.
func _can_hit(e: Node) -> bool:
	if e.get("flying") == true and not hits_air:
		return false
	if buildings_only and not e.is_building():
		return false
	if troops_only and (e.is_building() or e.is_tower()):
		return false
	if phase2 and not (e.is_building() or e.is_tower()):
		return false
	if arena.is_doomed(e):
		return false
	if _water_between(e) and not _reachable(e):
		return false
	return true


func _acquire() -> Node:
	# the enemy's Book of Insults: its costliest unit, unless a tower is in reach
	var insulted: Node = arena.insult_target(self)
	if insulted != null:
		return insulted
	if targets_weakest:
		var weakest: Node = null
		var worst_hp := INF
		for e in arena.enemy_entities(team):
			if not is_instance_valid(e) or e.dead:
				continue
			if e.get("flying") == true and not hits_air:
				continue
			if arena.is_doomed(e):
				continue
			if buildings_only and not e.is_building():
				continue
			if troops_only and (e.is_building() or e.is_tower()):
				continue
			if phase2 and not (e.is_building() or e.is_tower()):
				continue
			if _water_between(e) and not _reachable(e):
				continue
			var dw: float = arena.tiles_between(position, e.position)
			if dw > aggro:
				continue
			var ehp := float(e.get("hp"))
			if ehp < worst_hp:
				worst_hp = ehp
				weakest = e
		return weakest
	var best: Node = null
	var best_d := INF
	for e in arena.enemy_entities(team):
		if not is_instance_valid(e) or e.dead:
			continue
		if e.get("flying") == true and not hits_air:
			continue
		if arena.is_doomed(e):
			continue
		if buildings_only and not e.is_building():
			continue
		if troops_only and (e.is_building() or e.is_tower()):
			continue
		if phase2 and not (e.is_building() or e.is_tower()):
			continue
		if _water_between(e) and not _reachable(e):
			continue
		if kind == "dragon" and flying and not e.is_building():
			continue
		var d: float = arena.tiles_between(position, e.position)
		if not e.is_tower():
			var limit: float = aggro
			if e.is_building():
				limit = maxf(aggro, 7.5)
			if d > limit:
				continue
		if d < best_d - 0.0001:
			best = e
			best_d = d
		elif absf(d - best_d) <= 0.0001 and best != null and arena.sim_uid(e) < arena.sim_uid(best):
			best = e
	return best


func take_damage(amount: float, from: Vector2, attacker: Node = null) -> void:
	arena.deal_damage(self, amount, from, attacker)


## Before Puissance and Armor (arena.deal_damage): a ferry that carries hands the
## hit to its rider, and Food Chain applies a relic's tribe bonus for the
## attacker. Returns the amount to scale, or -1 when the hit is done with here.
func pre_damage(amount: float, from: Vector2, attacker: Node, dot: bool) -> float:
	if dead or amount <= 0.0 or invincible:
		return -1.0
	if ferry != null and ferry.carrying():
		# the rider takes it instead, scaled and shielded as the rider's own hit
		ferry.pass_on(amount, from, attacker, dot)
		return -1.0
	# Food Chain: a relic's tribe bonus for the attacker (1.0 almost always)
	var tm: float = arena.tribe_mult(attacker, self)
	if tm != 1.0:
		amount *= tm
	return amount


## The hit after Puissance and Armor (arena.deal_damage; `dot` for burn, poison
## and the drone). Returns the damage dealt.
func apply_damage(taken: float, from: Vector2 = Vector2.ZERO, attacker: Node = null, dot: bool = false, _amount: float = 0.0) -> float:
	if dead or invincible:
		return 0.0
	if curled and not curl_cfg.is_empty():
		taken *= float(curl_cfg["damage_mult"])
	if curled and not guard_cfg.is_empty():
		taken *= float(guard_cfg["damage_mult"])
	# a spartan's shield: burn and poison come from inside (no attacker, from his
	# own spot) and go past it; any other hit either raises it (and lands in full)
	# or, already raised, is taken by the shield first
	if shield_hp > 0.0 and not (attacker == null and from == position):
		shield_calm = float(shield_cfg["calm"])
		if not shield_up:
			shield_up = true
		else:
			var soak := minf(shield_hp, taken)
			shield_hp -= soak
			taken -= soak
			shield_hit_t = 0.2
			if shield_hp <= 0.0:
				shield_hp = 0.0
				shield_up = false
				arena.spawn_splash_ring(position, radius_t * 1.2, team)
			if arena.show_damage() and soak > 0.0:
				arena.spawn_damage_text(position + Vector2(0.0, -radius_t * arena.TILE - 8.0), soak, Color(0.7, 0.75, 0.85))
			if taken <= 0.0:
				if attacker != null:
					last_attacker = attacker
				return 0.0
	last_from = from
	if attacker != null:
		last_attacker = attacker
	if drone_biting:
		drone_dealt += minf(taken, maxf(hp, 0.0))
	hp -= taken
	flash = 0.5
	hurt_frames = 2
	if arena.show_damage():
		var tint := Color(1.0, 0.45, 0.45) if hp <= 0.0 else (Color(1.0, 0.85, 0.5) if taken >= 20.0 else Color(0.95, 0.95, 1.0))
		arena.spawn_damage_text(position + Vector2(0.0, -radius_t * arena.TILE - 8.0), taken, tint)
	# quills: anything that hits the ball from inside thorn reach gets poked, so
	# a ranged attacker that has been closed on is punished exactly like a melee
	# one. The guard stops two hedgehogs poking each other forever.
	if curled and not curl_cfg.is_empty() and arena.damage_guard == 0:
		var src_node: Node = attacker
		var src_pos := from
		if src_node != null and is_instance_valid(src_node):
			src_pos = src_node.position
		var src_r := 0.0
		if src_node != null and src_node.has_method("get_radius_t"):
			src_r = float(src_node.get_radius_t())
		if arena.gap_between(position, src_pos, radius_t, src_r) <= float(curl_cfg["thorn_range"]):
			if arena.can_damage(src_node):
				arena.damage_guard += 1
				arena.deal_damage(src_node, float(curl_cfg["thorn_dmg"]), position, self)
				arena.damage_guard = maxi(0, arena.damage_guard - 1)
	# it will not chase a flyer, but a melee one that dives on it gets the ball: the
	# hit that started it is not repaid, the next one is
	if not curled and not curl_cfg.is_empty() and hp > 0.0:
		if attacker != null and is_instance_valid(attacker) and attacker.get("flying") == true:
			var air_reach = attacker.get("reach")
			if air_reach != null and float(air_reach) <= MELEE_AIR_REACH:
				_curl_up()
	if not guard_cfg.is_empty() and hp > 0.0:
		_guard_hit(from, attacker)
	if not wool_cfg.is_empty() and hp > 0.0:
		_wool_hit(from, attacker)
	if not thorns_cfg.is_empty():
		_thorns_hit(from, attacker)
	if not kick_cfg.is_empty() and hp > 0.0:
		_kick_check(from, attacker)
	if not staff_cfg.is_empty() and not rage_used and hp > 0.0 and hp < max_hp * float(staff_cfg["rage_hp"]):
		_enter_rage()
	if kind == "alchemist" and not phase2 and hp > 0.0 and hp <= max_hp * 0.5:
		_enter_phase2()
	if not tumble_cfg.is_empty() and not tumble_again_used and not tumbling and hp > 0.0 \
			and hp <= max_hp * float(tumble_cfg["again_at"]):
		# at half HP it curls up and rolls on again
		tumble_again_used = true
		_start_tumble()
	if hp <= 0.0:
		_die()
	return taken


# ----------------------------------------------------- on a Nessie's back

## Whether this troop could jump onto a back right now: a ground troop of
## flesh, landed, and not in the middle of something it is committed to.
func can_board() -> bool:
	if dead or riding or boarding or ferry != null or age < board_after:
		return false
	if is_building() or flying or airborne or phase2 or bool(DDCard.get_card(kind).get("swims", false)):
		return false
	# the Bugssassin stalks on foot: on a back he could never get behind anything;
	# the Roly-Poly is a giant ball
	if not cloak_cfg.is_empty() or not tumble_cfg.is_empty():
		return false
	if held or untargetable or dropping or deploy_timer > 0.0 or stunned > 0.0 or knock_time > 0.0:
		return false
	if amphibian and arena.in_water(self):
		# swimming, he is no troop on foot
		return false
	return not _committed() and gulp_s < 0.0


## In a leap, dash or dodge: its body is going somewhere by itself.
func _committed() -> bool:
	return dash_phase != 0 or leaping or jumping or dodging or frog_leaping or devour_phase != 0


func _mount_alive() -> bool:
	return is_instance_valid(mount) and not mount.dead


## Off the ground toward (or off) `carrier`: out of the fight until it lands.
func begin_hop(carrier: Node) -> void:
	mount = carrier
	boarding = true
	held = true
	invincible = true
	untargetable = true
	swallowed = true
	z_index = 40
	target = null
	state = S.IDLE
	wolf_lunge = false
	frog_hop_t = 0.0
	_end_charge()
	if not roll_cfg.is_empty():
		roll_level = 0
		roll_timer = 0.0
		speed = ground_speed
	arena.roster_ver += 1


func end_hop() -> void:
	mount = null
	boarding = false
	held = false
	invincible = false
	untargetable = false
	swallowed = false
	knock_time = 0.0
	knock_vel = Vector2.ZERO
	rotation = 0.0
	z_index = 5
	arena.roster_ver += 1


## The jump cut short: down where it jumped from (or was headed, going ashore).
func abort_hop() -> void:
	end_hop()
	position = board_from


func mount_up(carrier: Node, lift: float) -> void:
	mount = carrier
	riding = true
	untargetable = true
	own_radius = radius_t
	# its reach is measured from the edge of the shell it stands on
	radius_t = maxf(radius_t, float(carrier.radius_t))
	seat_lift = lift
	position = carrier.position
	facing = carrier.facing
	z_index = int(carrier.z_index) + 1
	arena.roster_ver += 1


## Off the back, where the carrier is. `again`: seconds before it may climb
## onto one again (the card's, unless given).
func dismount(again: float = -1.0) -> void:
	if not riding:
		return
	riding = false
	radius_t = own_radius
	seat_lift = 0.0
	# Penny's fade is the one thing that stays untargetable off the back
	untargetable = dodging
	z_index = 5
	var wait := again
	if is_instance_valid(mount):
		mount.ferry.released()
		if wait < 0.0:
			wait = float(mount.ferry.cfg["again"])
	board_after = age + maxf(0.0, wait)
	mount = null
	arena.roster_ver += 1


## The rider's check at the start of each tick: whatever throws its own body
## (a leap, a dash, taking off, turning coat) takes it off the back.
func _keep_seat() -> void:
	if not _mount_alive():
		dismount()
		return
	position = mount.position
	if flying or airborne or phase2 or _committed():
		dismount()


## However it is moved (its own step, a shove, the crowd, Penny's grab, the
## boulder's pull), a water troop stays on the board, one that stays afloat in
## the water, and a carrier takes its rider along.
func _notification(what: int) -> void:
	if what == NOTIFICATION_READY and (swimmer or amphibian):
		# where it was put down, before anything can move it
		_keep_in_bounds()
	if what != NOTIFICATION_LOCAL_TRANSFORM_CHANGED:
		return
	if (swimmer or amphibian) and not swallowed and not dead:
		# (in Ammit's throw it is over the land)
		_keep_in_bounds()
	if ferry != null and ferry.carrying():
		ferry.rider.position = position


# --------------------------------------------------------------- the speargun

## His spear has struck (or missed) at `at`: reeled in from there.
func spear_landed(at: Vector2) -> void:
	if dead:
		return
	spear_at = at
	spear_cd = maxf(atk_cd, 0.05)


## Where his line leaves the gun, on screen (picture only).
func speargun_muzzle() -> Vector2:
	var px: float = (own_radius if riding else radius_t) * float(arena.TILE)
	var swimming: bool = amphibian and arena.in_water(self)
	return position + DDArt.scuba_muzzle(px * 1.15, facing, swimming) + Vector2(0.0, -seat_lift)


## Flammenmeister's warmth on a friendly unit.
func start_regen(rate: float, seconds: float) -> void:
	if dead:
		return
	regen_rate = rate
	regen_t = seconds


## Man-Mantis's drone goes in: first bite a second from now.
func infect_drone(by_team: int) -> void:
	if dead or drone_team >= 0:
		return
	drone_team = by_team
	drone_dealt = 0.0
	drone_timer = 1.0


## The drone's parasite comes out of the body, on the planter's side.
func _burst_parasite() -> void:
	var pk: String = arena.parasite_for(drone_dealt)
	var spot: Vector2 = position
	var born = arena.spawn_troop(pk, drone_team, spot, true)
	if born != null and is_instance_valid(born):
		# on the spot, unless the host died over the river (a flyer)
		if not arena.is_water(arena.tile_of(spot)):
			born.position = spot
		born.deploy_timer = 0.0
	arena.spawn_splash_ring(position, radius_t * 1.4, drone_team)
	arena.banner_flash("A %s bursts out of %s" % [DDCard.pretty(pk), DDCard.pretty(String(kind))])
	arena.ability_payoff(drone_team)


func hit_by_hero(amount: float, stun_seconds: float) -> void:
	if dead:
		return
	if kind == "dragon":
		flying = false
		speed = ground_speed
		reach = ground_reach
		stunned = stun_seconds
		target = null
		state = S.STUNNED
		atk_cd = 1.0
	arena.deal_damage(self, amount, position)
	if not dead:
		flash = 0.8
		hurt_frames = 6


func _enter_phase2() -> void:
	if riding:
		dismount()
	phase2 = true
	team = 1 - team
	arena.roster_ver += 1
	speed *= 2.4
	aggro = 99.0
	atk_cd = 0.0
	target = null
	arena.banner_flash("%s turns on its caster!" % DDCard.pretty("alchemist"))


func _explode() -> void:
	arena.spawn_splash_burst(position, 2.0, 100.0, team, Color(0.55, 0.95, 0.4))
	_die()


## An egg's brood: round(hatch_max * age / lifetime), never fewer than one
## (half its life: 4 of 8; the full life: 8).
func hatch_count() -> int:
	var d: Dictionary = DDCard.get_card(kind)
	var most := int(d.get("hatch_max", 1))
	if most <= 1 or lifetime <= 0.0:
		return 1
	return clampi(roundi(float(most) * clampf(age / lifetime, 0.0, 1.0)), 1, most)


func _die() -> void:
	if dead:
		return
	if riding:
		dismount()
	dead = true
	arena.roster_ver += 1
	if ferry != null:
		ferry.drop_all()
	if gulp_victim != null:
		_drop_gulp()
	if drone_team >= 0:
		_burst_parasite()
	if devour_phase == 1 and mate != null and is_instance_valid(mate):
		# shot down in mid-leap: he is let go and fights on
		mate.held = false
		mate.invincible = false
	if not trail_cfg.is_empty():
		# an ant's death marks whoever killed it, for mark_time s (towers are
		# fought anyway)
		# get() returns null for a property the attacker lacks (a rolling snowball has no
		# "dead"), and bool()/int() of null is a runtime error, so compare instead
		if last_attacker != null and is_instance_valid(last_attacker) \
				and last_attacker.get("dead") != true \
				and last_attacker.has_method("is_tower") and not last_attacker.is_tower() \
				and last_attacker.get("team") != null and int(last_attacker.get("team")) != team:
			var ticks := int(float(trail_cfg.get("mark_time", 10.0)) * float(DDMatchSim.TICKS_PER_SECOND))
			arena.ant_marks["%d:%d" % [team, arena.sim_uid(last_attacker)]] = {
				"node": last_attacker, "team": team, "until": int(arena.sim_frame) + ticks}
	# death blast (snowman): damage + slow around the corpse
	var da: Dictionary = DDCard.get_card(kind).get("death_aoe", {})
	if not da.is_empty():
		arena.death_aoe(position, float(da["radius"]), _as_upgraded(float(da["dmg"])),
			float(da["slow"]), float(da["slow_time"]), team)
	# an egg hatches where it stood, however it went (timer or damage)
	var hatch_kind := String(DDCard.get_card(kind).get("hatch", ""))
	if hatch_kind != "":
		# the longer it stood, the more come out: in a ring if there are several
		var n := hatch_count()
		for i in n:
			var spot := position
			if n > 1:
				spot += DDMath.from_angle(TAU * float(i) / float(n) + 0.4) * 0.7 * float(arena.TILE)
			var born = arena.spawn_troop(hatch_kind, team, spot, true)
			if born != null and is_instance_valid(born):
				born.position = spot
				born.deploy_timer = 0.0
	# a hatchery gives up one last unit as it goes, however it went
	if bool(summon_cfg.get("on_death", false)):
		arena.spawn_troop(String(summon_cfg["unit"]), team, _hatch_spot(), true)
	# zombies raise whatever they kill, on their own side — buildings are not
	# people, they do not get back up
	if kind != "zombie" and not is_building() and last_attacker != null and is_instance_valid(last_attacker):
		var killer_kind = last_attacker.get("kind")
		# attackers that carry no kind at all (a rolling snowball) raise nothing
		if killer_kind != null and String(killer_kind) == "zombie":
			var risen = arena.spawn_troop("zombie", int(last_attacker.team), position, true)
			if risen != null and is_instance_valid(risen):
				risen.deploy_timer = 0.0
			arena.banner_flash("Another one rises...")
	if kind == "idol":
		var src := last_from
		if last_attacker != null and is_instance_valid(last_attacker):
			src = last_attacker.position
		var dir := Vector2(0, -1)
		if src != Vector2.INF:
			dir = src - position
			if dir.length() < 0.01:
				dir = Vector2(0, -1)
			dir = dir.normalized()
		arena.spawn_boulder(position, dir, team, upgrade_by)
	# the Lich lets his souls go: they fly out into a circle (and a pentagram)
	# around where he fell and stand up as skeletons
	if not souls_cfg.is_empty():
		var n := soul_count()
		if n > 0:
			var rite: Node2D = SOUL_RITE.new()
			rite.setup(arena, team, String(souls_cfg["unit"]), position, n, souls_cfg)
			arena.add_child(rite)
			arena.banner_flash("%d souls leave the %s" % [n, DDCard.pretty(String(kind))])
	# every unit that dies gives its soul to any Lich standing, either side
	if not is_building():
		arena.soul_released(self)
	# the Stun Grenade goes off as it falls, however it fell (like the snowman's
	# blast): every enemy troop within grenade_radius tiles is stunned
	if grenade_stun > 0.0:
		arena.grenade_blast(position, grenade_radius, grenade_stun, team)
	# the Sacrificial Altar
	arena.unit_died(self)
	# mini confetti in the card's accent and the owner's colour
	arena.spawn_unit_confetti(position, kind, team, radius_t)
	arena.unregister(self)
	queue_free()


## The body's art, from the pose cache (sprite_cache.gd) or live while the pose
## is not there yet: `args` as the DDArt call takes them after the canvas.
func _art(fn: Callable, args: Array, t_at: int) -> void:
	var px: float = (own_radius if riding else radius_t) * arena.TILE
	if not arena.sprite_cache().draw(self, kind, fn, args, t_at, px, moved_this_frame):
		fn.callv([self] + args)


func _draw() -> void:
	var px: float = (own_radius if riding else radius_t) * arena.TILE
	if headless:
		# the male mantis's body, fallen on its side where he was eaten
		draw_set_transform(Vector2(0.0, px * 0.35), -facing * PI * 0.42, Vector2.ONE)
		DDArt.mantis(self, px, facing, 0.0, {"headless": true}, arena.team_ink(int(team)))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		return
	if kind == "dragon" and flying:
		_draw_fire_breath(px)
	var lift := seat_lift
	if flying:
		lift = 18.0 + sin(clock * 2.2) * 3.0
		draw_set_transform(Vector2(0, px * 0.55), 0.0, Vector2(1.0, 0.42))
		draw_circle(Vector2.ZERO, px * 0.95, Color(0.05, 0.06, 0.1, 0.32))
	elif drake_phase == DRAKE_LAND and not drake_cfg.is_empty():
		# the Azure Drake coming down onto what it dived at: from flying height
		# to the ground, eased, the shadow growing under it
		var lf2: float = clampf(drake_t / maxf(0.05, float(drake_cfg["land_time"])), 0.0, 1.0)
		lift = 18.0 * (1.0 - ease(lf2, 0.6))
		draw_set_transform(Vector2(0, px * 0.55), 0.0, Vector2(1.0, 0.42))
		draw_circle(Vector2.ZERO, px * (0.95 + 0.15 * lf2), Color(0.05, 0.06, 0.1, 0.32))
	elif jumping:
		# the leap that ends Penny's spin: a hop and a drop, shadow left on the ground
		var jf: float = clampf(jump_t / maxf(0.1, float(dodge_cfg.get("jump_time", 0.35))), 0.0, 1.0)
		lift = sin(jf * PI) * float(arena.TILE) * 1.1
		draw_set_transform(Vector2(0, px * 0.6), 0.0, Vector2(1.0, 0.4))
		draw_circle(Vector2.ZERO, px * (0.9 - 0.4 * sin(jf * PI)), Color(0.05, 0.06, 0.1, 0.3))
	elif dodging:
		# Penny's spooked hop back, then the stiff-legged bounces of the crab run
		lift = _penny_hop()
		var hf: float = lift / float(arena.TILE)
		draw_set_transform(Vector2(0, px * 0.6), 0.0, Vector2(1.0, 0.4))
		draw_circle(Vector2.ZERO, px * (0.9 - 0.5 * hf), Color(0.05, 0.06, 0.1, 0.3))
	elif frog_leaping or frog_hop_t > 0.0:
		# the frog's hops are small arcs; the leap a big one
		var ff: float
		var height: float
		if frog_leaping:
			ff = clampf(frog_leap_t / float(frog_cfg["leap_time"]), 0.0, 1.0)
			height = float(arena.TILE) * 0.9
		else:
			ff = 1.0 - frog_hop_t / float(frog_cfg["hop_time"])
			height = float(arena.TILE) * 0.3
		lift = sin(ff * PI) * height
		draw_set_transform(Vector2(0, px * 0.6), 0.0, Vector2(1.0, 0.4))
		draw_circle(Vector2.ZERO, px * (0.9 - 0.3 * sin(ff * PI)), Color(0.05, 0.06, 0.1, 0.3))
	elif devour_phase == 1:
		# the female mantis leaping on her mate: one big arc, shadow on the ground
		var df: float = clampf(devour_t / maxf(0.05, float(devour_cfg["leap_time"])), 0.0, 1.0)
		lift = sin(df * PI) * float(arena.TILE) * 1.4
		draw_set_transform(Vector2(0, px * 0.6), 0.0, Vector2(1.0, 0.4))
		draw_circle(Vector2.ZERO, px * (0.9 - 0.4 * sin(df * PI)), Color(0.05, 0.06, 0.1, 0.3))
	elif breach_t >= 0.0:
		# the Dolphin clear of the water, its shadow left on it
		var up: float = breach_height()
		lift = up * float(charge_cfg["breach"]["height"]) * float(arena.TILE)
		draw_set_transform(Vector2(0, px * 0.6), 0.0, Vector2(1.0, 0.4))
		draw_circle(Vector2.ZERO, px * (0.9 - 0.35 * up), Color(0.05, 0.06, 0.1, 0.3))
	elif leaping:
		# Laniakea going up to meet a flyer: an arc that ends at flying height
		var lf: float = clampf(leap_t / maxf(0.1, float(sword_cfg["leap_time"])), 0.0, 1.0)
		lift = sin(lf * PI) * float(arena.TILE) * 0.9 + lf * 18.0
		draw_set_transform(Vector2(0, px * 0.6), 0.0, Vector2(1.0, 0.4))
		draw_circle(Vector2.ZERO, px * (0.9 - 0.4 * sin(lf * PI)), Color(0.05, 0.06, 0.1, 0.3))
	# squash & stretch: drop-in, landing squash, attack lunge
	var sx := 1.0
	var sy := 1.0
	var drop := 0.0
	if deploy_timer > 0.0 and rises:
		# climbing up out of the pentagram: starts flat and sunk, ends standing
		var rf: float = clampf((deploy_total - deploy_timer) / deploy_total, 0.0, 1.0)
		sy = lerpf(0.15, 1.0, ease(rf, 0.5))
		sx = lerpf(1.3, 1.0, rf)
		drop = px * 0.8 * (1.0 - rf)
	elif deploy_timer > 0.0:
		var e := deploy_total - deploy_timer
		if e < FALL_TIME:
			var ff := e / FALL_TIME
			sy = lerpf(2.6, 1.0, ff)
			sx = lerpf(0.32, 1.0, ff)
			drop = -92.0 * (1.0 - ff * ff)
		else:
			var f2 := clampf((e - FALL_TIME) / SQUASH_TIME, 0.0, 1.0)
			var b := sin(f2 * PI) * 0.32
			sy = 1.0 - b
			sx = 1.0 + b * 0.7
	elif attack_stretch > 0.0:
		var a := attack_stretch / ATTACK_STRETCH
		if absf(attack_dir.x) >= absf(attack_dir.y):
			sx = 1.0 + 0.2 * a
			sy = 1.0 - 0.1 * a
		else:
			sy = 1.0 + 0.2 * a
			sx = 1.0 - 0.1 * a
	draw_set_transform(Vector2(0, -lift + drop), 0.0, Vector2(sx, sy))
	# every unit is outlined in a darker shade of its own team's colour
	var ink: Color = arena.team_ink(int(team))
	if kind == "hedgehog":
		_art(DDArt.hedgehog, [px, facing, clock, curled, ink], 2)
	elif kind == "obsidian":
		_art(DDArt.whelp, [px, facing, clock, curled, false, ink], 2)
	elif kind == "wu":
		if rage_t > 0.0:
			var rp: float = 0.5 + 0.5 * sin(clock * 14.0)
			draw_circle(Vector2.ZERO, px * (1.25 + 0.1 * rp), Color(1.0, 0.15, 0.1, 0.18 + 0.14 * rp))
		_art(DDArt.bonobo, [px, facing, clock, {"staff": staff_out, "walk": state == S.APPROACH,
			"swing": staff_anim_t > 0.0, "rage": rage_t > 0.0}, ink], 2)
	elif kind == "gilgamesh":
		_art(DDArt.gilgamesh, [px, facing, clock, {"lashing": whip_t > 0.0, "walk": state == S.APPROACH}, ink, arena.team_color(int(team))], 2)
	elif kind == "frog":
		var air := 0.0
		if frog_leaping:
			air = 1.0
		elif frog_hop_t > 0.0:
			air = 0.7
		_art(DDArt.dart_frog, [px, facing, clock, air, ink, DDArt.frog_stripe(arena.team_color(int(team)))], 2)
	elif kind == "phalanx":
		var sh := 0
		if shield_hp > 0.0:
			sh = 2 if shield_up else 1
		var smax := float(shield_cfg.get("hp", 1.0))
		_art(DDArt.spartan, [px, facing, clock, {"shield": sh, "dent": 1.0 - shield_hp / maxf(1.0, smax),
			"poke": 1.0 - poke_t / POKE_SHOW, "stab": 1.0 - stab_t / STAB_SHOW if stab_t > 0.0 else 0.0,
			"walk": state == S.APPROACH and moved_this_frame}, ink, arena.team_color(int(team))], 2)
		if shield_hit_t > 0.0 and shield_up:
			draw_arc(Vector2(px * 0.42 * facing, -px * 0.12), px * 0.62, 0.0, TAU, 20, Color(1, 1, 1, shield_hit_t * 3.0), 2.0, true)
	elif kind == "wolves":
		_art(DDArt.wolf, [px, facing, clock, {"run": moved_this_frame,
			"bite": attack_stretch / ATTACK_STRETCH}, ink], 2)
	elif kind == "meerkats":
		_art(DDArt.meerkat, [px, facing, clock, moved_this_frame, ink], 2)
	elif kind == "rat" or kind == "mouse":
		# the Rodent Gang: legs patter only while moving
		_art(DDArt.rodent, [px, facing, clock if moved_this_frame else 0.0, kind == "mouse", ink], 2)
	elif kind == "goatrider":
		_art(DDArt.goat_rider, [px, facing, clock, {"walk": state == S.APPROACH and moved_this_frame,
			"ram": 1.0 - ram_t / RAM_SHOW if ram_t > 0.0 else 0.0,
			"chop": 1.0 - chop_t / CHOP_SHOW if chop_t > 0.0 else 0.0,
			"puff": puff_t / PUFF_SHOW}, ink], 2)
	elif kind == "ballista":
		# wheeled forward with the back lifted while it walks; set down, the
		# winch draws the string back as the next shot comes due
		var wind := 0.0
		if state == S.ATTACK and interval > 0.0:
			wind = clampf(1.0 - atk_cd / interval, 0.0, 1.0)
		_art(DDArt.ballista, [px, facing, clock, {"move": moved_this_frame, "draw": wind}, ink], 2)
	elif kind == "militia":
		_art(DDArt.militia, [px, facing, clock, attack_stretch / ATTACK_STRETCH, ink], 2)
	elif kind == "brawler":
		# picture only: the claw rakes down on the hit and is back up a quarter
		# second later
		var rake := 0.0
		if state == S.ATTACK and interval > 0.0:
			rake = clampf(1.0 - (interval - atk_cd) / 0.25, 0.0, 1.0)
		_art(DDArt.lizard_brawler, [px, facing, clock, rake, ink], 2)
	elif kind == "moose":
		# picture only: head down through the wind-up and the pulse, the front
		# legs rising as the next stomp comes due, the hind legs out on a kick
		var mhead := 0.0
		if grav_winding:
			mhead = clampf(grav_t / 0.2, 0.0, 1.0)
		elif grav_pulse_t > 0.0:
			mhead = grav_pulse_t / GRAV_PULSE_SHOW
		var mrear := 0.0
		if state == S.ATTACK and interval > 0.0 and kick_t <= 0.0 and not grav_winding:
			mrear = clampf((1.0 - atk_cd / interval - 0.4) / 0.6, 0.0, 1.0)
		_art(DDArt.moose, [px, facing, clock, {"walk": moved_this_frame, "head": mhead, "rear": mrear,
			"kick": kick_t / KICK_SHOW, "glow": maxf(mhead, grav_pulse_t / GRAV_PULSE_SHOW)}, ink], 2)
	elif kind == "elf":
		# picture only: the string comes back as the next shot comes due
		var pull := 0.0
		if state == S.ATTACK and interval > 0.0:
			pull = clampf(1.0 - atk_cd / interval, 0.0, 1.0)
		_art(DDArt.elf_archer, [px, facing, clock, pull, ink], 2)
	elif kind == "archibald":
		# picture only: the bowstring comes back as the next shot comes due
		var pull_a := 0.0
		if state == S.ATTACK and interval > 0.0:
			pull_a = clampf(1.0 - atk_cd / interval, 0.0, 1.0)
		_art(DDArt.archibald, [px, facing, clock, pull_a, ink], 2)
	elif kind == "mantis" or kind == "mantisf":
		if rage_t > 0.0:
			var mp: float = 0.5 + 0.5 * sin(clock * 14.0)
			draw_circle(Vector2.ZERO, px * (1.25 + 0.1 * mp), Color(1.0, 0.15, 0.1, 0.18 + 0.14 * mp))
		# scythes up as the next hit comes due, down on the hit (claws or throw)
		var chop := -1.0
		if claw_t > 0.0:
			chop = 1.0 - claw_t / CLAW_SHOW
		var raise := 0.0
		if state == S.ATTACK and target != null and is_instance_valid(target):
			raise = clampf(1.0 - atk_cd / CLAW_WINDUP, 0.0, 1.0)
		_art(DDArt.mantis, [px, facing, clock, {"female": kind == "mantisf",
			"walk": state == S.APPROACH and moved_this_frame, "chop": chop, "raise": raise,
			"leap": devour_phase == 1, "bite": devour_phase == 2}, ink], 2)
	elif kind == "ant":
		_art(DDArt.ant, [px, facing, clock, ink], 2)
	elif kind == "anthill":
		_art(DDArt.anthill, [px, clock, ink], 1)
	elif kind == "spideregg":
		_art(DDArt.creature, [kind, px, facing, clock, 0.0, false, ink], 3)
		# the brood showing through the silk: one dark speck per spiderling it
		# would let out right now
		var brood := hatch_count()
		for i in brood:
			var a: float = TAU * float(i) / 8.0 - PI * 0.5
			draw_circle(Vector2(cos(a) * px * 0.5, sin(a) * px * 0.62), px * 0.11, Color(0.35, 0.2, 0.1, 0.8))
	elif kind == "enkidu":
		_art(DDArt.enkidu, [px, facing, clock, {"spear": spear_away <= 0.0, "walk": state == S.APPROACH,
			"strike": attack_stretch / ATTACK_STRETCH}, ink], 2)
	elif kind == "neko":
		_art(DDArt.nekomancer, [px, facing, clock, {"wind": cloak_t / CLOAK_WIND,
			"cast": beam_t / BEAM_SHOW, "walk": state == S.APPROACH}, ink, arena.team_color(int(team))], 2)
	elif kind == "honeycreeper":
		_art(DDArt.bird, [px, facing, clock, bird_lead, ink], 2)
	elif kind == "drake":
		var land_k := -1.0
		if drake_phase == DRAKE_LAND:
			land_k = clampf(drake_t / maxf(0.05, float(drake_cfg["land_time"])), 0.0, 1.0)
		_art(DDArt.drake, [px, facing, clock, {"fly": flying, "tuck": drake_tuck, "land": land_k,
			"claw": attack_stretch / ATTACK_STRETCH if not flying else 0.0, "breath": breath_t / BREATH_SHOW}, ink], 2)
	elif kind == "dragon":
		_art(DDArt.dragon, [px, facing, clock, flying, 0.0, ink], 2)
		if flying:
			_draw_maw_flame(px)
	elif kind == "valkyrie":
		# a walk until the charge, then the horse stretches out and the lance
		# comes down; a hit drives the lance on
		_art(DDArt.valkyrie, [px, facing, clock, {"run": state == S.APPROACH, "charge": charge_pose,
			"strike": attack_stretch / ATTACK_STRETCH, "twirl": _valk_twirl()}, ink, arena.team_color(int(team))], 2)
	elif kind == "ammit":
		# a prowl while she walks, a rake on each claw hit; through a gulp, the
		# bite, the regal sit and the swallow (_gulp_pose)
		var gp: Dictionary = {}
		if gulp_s >= 0.0:
			gp = _gulp_pose(clampf(gulp_s / maxf(0.3, float(gulp_cfg.get("time", 1.9))), 0.0, 1.0))
		else:
			gp = {"walk": state == S.APPROACH and moved_this_frame, "rake": attack_stretch / ATTACK_STRETCH}
		if gulp_s >= 0.0:
			DDArt.ammit(self, px, facing, clock, gp, ink)
		else:
			_art(DDArt.ammit, [px, facing, clock, gp, ink], 2)
	elif kind == "beetle":
		# the abdomen swung forward under the legs; the spray out of its tip
		_art(DDArt.bombardier, [px, facing, clock, {"walk": state == S.APPROACH and moved_this_frame,
			"aim": spray_pose}, ink], 2)
		if spray_phase == 2:
			_draw_spray(px)
	elif kind == "culverin":
		var fire := -1.0
		if snap_t > 0.0:
			fire = 1.0 - snap_t / SNAP_SHOW
		_art(DDArt.culverin_goblin, [px, facing, clock, {"walk": state == S.APPROACH and moved_this_frame,
			"fire": fire, "reload": clampf(atk_cd / maxf(0.1, interval), 0.0, 1.0) if snap_t <= 0.0 else 0.0,
			"kick": knock_time > 0.0}, ink], 2)
	elif kind == "mantisshrimp":
		_art(DDArt.mantis_shrimp, [px, facing, clock, {"walk": state == S.APPROACH and moved_this_frame,
			"wind": punch_wind(), "punch": punch_t / PUNCH_SHOW}, ink], 2)
	elif kind == "dolphin":
		# picture only: nose up out of the water, over, and in head first
		var air := -1.0
		if breach_t >= 0.0:
			air = clampf(breach_t / float(charge_cfg["breach"]["time"]), 0.0, 1.0)
		_art(DDArt.dolphin, [px * 1.25, facing, clock, {"swim": moved_this_frame, "charge": charge_pose,
			"air": air, "ram": attack_stretch / ATTACK_STRETCH}, ink], 2)
	elif kind == "rolypoly":
		# picture only: a ball spinning along while it rolls, uncurling after;
		# a headbutt on each hit
		_art(DDArt.roly_poly, [px, facing, clock, {"walk": state == S.APPROACH and moved_this_frame and not tumbling,
			"curl": curl_pose, "spin": tumble_spin * (1.0 if team == 0 else -1.0), "trail": -tumble_dir,
			"strike": attack_stretch / ATTACK_STRETCH}, ink], 2)
	elif kind == "bugssassin":
		# picture only: the blades on each strike, a wider sweep out of the cloak;
		# see-through while cloaked comes from modulate (_tick_cloak)
		_art(DDArt.bugssassin, [px, facing, clock, {"walk": state == S.APPROACH and moved_this_frame,
			"strike": attack_stretch / ATTACK_STRETCH, "ambush": ambush_t / AMBUSH_SHOW, "cloak": cloak_fade}, ink], 2)
	elif kind == "hallucigenia":
		# picture only: a few legs a side step at a time; up on the back legs
		# at the building, the chin tentacles tickling on each hit
		_art(DDArt.hallucigenia, [px, facing, clock, {"walk": state == S.APPROACH and moved_this_frame,
			"stand": stand_pose, "tickle": attack_stretch / ATTACK_STRETCH, "prick": prick_t / PRICK_SHOW,
			"seed": get_instance_id()}, ink], 2)
	elif kind == "scuba":
		# picture only: flat out and finning in water, flapping along on land;
		# the gun is empty until the spear is all the way back
		_art(DDArt.scuba, [px * 1.15, facing, clock, {"swim": amphibian and arena.in_water(self),
			"move": moved_this_frame, "empty": atk_cd > 0.0}, ink], 2)
	elif kind == "groupers":
		# picture only: the tail beats as it swims, the mouth opens on a bite
		_art(DDArt.grouper, [px * 1.15, facing, clock + float(get_instance_id() % 7) * 0.4, {"swim": moved_this_frame,
			"bite": attack_stretch / ATTACK_STRETCH}, ink], 2)
	elif kind == "nessie":
		# picture only: the flippers rear as the next slap comes due and come
		# down on it; the mouth opens on the beam
		var rear := 0.0
		if ferry.flippers and state == S.ATTACK:
			rear = clampf(1.0 - atk_cd / FLIP_WINDUP, 0.0, 1.0)
		_art(DDArt.nessie, [px, facing, clock, {"swim": moved_this_frame, "rear": rear,
			"slap": flip_t / FLIP_SHOW, "beam": beam_t / BEAM_SHOW}, ink], 2)
	elif kind == "shrimp":
		# the claw cocked open, slammed shut on a snap (the flash at its tip)
		var snap := -1.0
		if snap_t > 0.0:
			snap = 1.0 - snap_t / SNAP_SHOW
		_art(DDArt.pistol_shrimp, [px, facing, clock, {"snap": snap,
			"walk": state == S.APPROACH and moved_this_frame, "kick": knock_time > 0.0}, ink], 2)
	elif kind == "lich":
		# the scythe in his hands, or out of them while the sweep is drawn below;
		# his banked souls circle him
		_art(DDArt.lich, [px, facing, clock, swing_t > 0.0, ink], 2)
		var orbit := mini(soul_count(), 8)
		for i in orbit:
			var oa: float = clock * 1.6 + TAU * float(i) / float(maxi(1, orbit))
			DDArt.soul_wisp(self, Vector2(cos(oa) * px * 1.25, sin(oa) * px * 0.5 - px * 0.3), px * 0.16, clock + float(i))
	elif kind == "laniakea":
		# sword on his back, overhead in the leap, or out of his hands mid-swing
		# (the swing itself is drawn below, in board space)
		var pose := 0
		if leaping:
			pose = 1
		elif swing_t > 0.0 or slam_t > 0.0:
			pose = 2
		_art(DDArt.laniakea, [px, facing, clock, pose, ink], 2)
	elif kind == "femme":
		# needle at her side, straight up for the wind-up, or out of her hands
		# while the lunge / combo hit is drawn below in board space
		var fpose := 0
		if dash_phase == 1:
			fpose = 1
		elif dash_phase == 2 or needle_t > 0.0:
			fpose = 2
		_art(DDArt.femme, [px, facing, clock, fpose, ink], 2)
	elif kind == "troll":
		# picture only: the tree climbs over his head as the next swing comes due,
		# and is down in front of him the moment it lands
		var club := 0.45
		if state == S.ATTACK and interval > 0.0:
			club = clampf(1.0 - atk_cd / interval, 0.0, 1.0)
		_art(DDArt.troll, [px, facing, clock, club, ink], 2)
	elif kind == "penny":
		var ppose := 0
		var ppf := 0.0
		var look := facing
		if jumping:
			ppose = 3
			ppf = clampf(jump_t / maxf(0.1, float(dodge_cfg.get("jump_time", 0.35))), 0.0, 1.0)
		elif dodging:
			var ptotal: float = maxf(0.1, float(dodge_cfg["time"]))
			var pback: float = ptotal * 0.3
			if dodge_t <= pback:
				ppose = 1
				ppf = dodge_t / pback
			else:
				ppose = 2
				ppf = clampf((dodge_t - pback) / (ptotal - pback), 0.0, 1.0)
			# eyes stay on whoever she just hit, so the circle is run sideways
			# (picture only: the real facing is left alone)
			if absf(dodge_center.x - position.x) > 1.0:
				look = signf(dodge_center.x - position.x)
		_art(DDArt.penny, [px, look, clock, ppose, ppf, ink, arena.team_color(int(team))], 2)
	elif kind == "lizard":
		# the rifle kicks back (with a muzzle flash) for a moment after each shot
		_art(DDArt.lizard_rifle, [px, clock, facing, attack_stretch / ATTACK_STRETCH, ink], 1)
	elif kind == "chicken":
		# on the ground; climbing on the spot; then diving, coming down from the
		# top of the climb as the distance to its target closes
		var climb: float = px * 1.7
		var copts := {"pose": 0}
		if airborne:
			var tk: float = maxf(0.01, float(chicken_cfg.get("takeoff", 0.0)))
			if takeoff_t > 0.0:
				var k: float = 1.0 - takeoff_t / tk
				copts = {"pose": 1, "lift": climb * (1.0 - (1.0 - k) * (1.0 - k))}
			else:
				var left := 1.0
				if dive_dist0 > 0.0 and target != null and is_instance_valid(target):
					left = clampf(position.distance_to(target.position) / dive_dist0, 0.0, 1.0)
				copts = {"pose": 2, "lift": climb * left}
		_art(DDArt.rooster, [px, facing, clock, copts, ink], 2)
	else:
		_art(DDArt.creature, [kind, px, facing, clock, 0.0, phase2, ink, flying], 3)
	if regen_t > 0.0:
		# Flammenmeister's warmth: a soft glow and little flames rising off it
		var gl: float = 0.5 + 0.5 * sin(clock * 6.0)
		draw_circle(Vector2.ZERO, px * 1.2, Color(1.0, 0.6, 0.2, 0.1 + 0.08 * gl))
		for i in 3:
			var p: float = fmod(clock * 0.9 + float(i) / 3.0, 1.0)
			var at := Vector2((float(i) - 1.0) * px * 0.55, px * (0.4 - 1.5 * p))
			DDArt.flame_tongue(self, at, at + Vector2(0.0, -px * 0.45 * (1.0 - p)), px * 0.12, clock, float(i) * 2.0)
	if drone_team >= 0:
		# the drone, riding on its host: a little red goggle-eyed bug, its veins
		# showing through, pulsing with each bite
		var bite: float = clampf(drone_timer, 0.0, 1.0)
		var pulse: float = 1.0 - bite
		var vein := Color(0.6, 0.05, 0.1, 0.35 + 0.35 * pulse * pulse)
		for i in 4:
			var a: float = TAU * float(i) / 4.0 + 0.6
			draw_line(Vector2(px * 0.2, -px * 0.2), Vector2(px * 0.2, -px * 0.2) + Vector2.from_angle(a) * px * 0.7, vein, 1.6, true)
		DDArt.drone_bug(self, Vector2(px * 0.2, -px * 0.2), px * 0.32, clock)
	if status == Status.SLOW:
		draw_circle(Vector2.ZERO, px * 1.15, Color(0.18, 0.32, 0.85, 0.45))
		draw_arc(Vector2.ZERO, px * 1.15, 0.0, TAU, 20, Color(0.35, 0.55, 1.0, 0.6), 2.0, true)
	elif status == Status.HASTE:
		# Haste: green, the way a slow is blue
		draw_circle(Vector2.ZERO, px * 1.15, Color(0.2, 0.78, 0.3, 0.42))
		draw_arc(Vector2.ZERO, px * 1.15, 0.0, TAU, 20, Color(0.45, 1.0, 0.5, 0.65), 2.0, true)
	elif status == Status.BURN:
		var c := burn_color(burn_ticks, burn_max_ticks)
		var pulse := 0.2 + 0.5 * burn_pulse
		draw_circle(Vector2.ZERO, px * (1.08 + 0.18 * burn_pulse), Color(c.r, c.g, c.b, pulse))
		draw_arc(Vector2.ZERO, px * (1.08 + 0.18 * burn_pulse), 0.0, TAU, 20,
			Color(c.r, c.g, c.b, 0.5 + 0.4 * burn_pulse), 2.0, true)
	if hurt_frames > 0:
		draw_circle(Vector2.ZERO, px * 1.0, Color(1.0, 0.55, 0.72, 0.62))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if not gravity_cfg.is_empty() and (grav_winding or grav_pulse_t > 0.0):
		_draw_gravity()
	if poison > 0.0:
		DDArt.poison_badge(self, Vector2(-px - 4.0, -px - 4.0 - lift), poison, poison_timer / POISON_PERIOD)
	if grenade_stun > 0.0:
		# the Stun Grenade it carries, bobbing over its head
		DDArt.stun_grenade(self, Vector2(0.0, -px - 16.0 - lift + sin(clock * 3.0) * 2.0), 7.0)
	for w in soul_wisps:
		# a soul on its way in from where its body fell
		var wf: float = clampf(float(w[1]) / WISP_FLY, 0.0, 1.0)
		var wfrom: Vector2 = (w[0] as Vector2) - position
		var wat: Vector2 = wfrom.lerp(Vector2.ZERO, ease(wf, 0.6)) + Vector2(0.0, -sin(wf * PI) * px * 1.5)
		DDArt.soul_wisp(self, wat, px * 0.2 * (1.0 - wf * 0.4), clock + float(w[1]))
	if swing_t > 0.0 and not scythe_cfg.is_empty():
		# the reaping sweep: the scythe rakes the arc, a pale wake behind the blade
		var rf: float = 1.0 - swing_t / SWING_SHOW
		var rang: float = lerpf(swing_from, swing_to, ease(rf, 0.5))
		var pole_px: float = float(scythe_cfg["length"]) * float(arena.TILE)
		draw_arc(Vector2.ZERO, pole_px * 0.85, swing_from, rang, 28,
			Color(0.75, 1.0, 0.85, 0.3 * (1.0 - rf * 0.6)), pole_px * 0.3, true)
		var ralong := Vector2.from_angle(rang)
		DDArt.reaper_scythe(self, ralong * px * 0.5, ralong * pole_px, signf(swing_to - swing_from), px * 0.9, ink)
	elif swing_t > 0.0:
		# the cleave: the blade sweeps the arc and leaves a fading wake behind it
		var sf: float = 1.0 - swing_t / SWING_SHOW
		var ang: float = lerpf(swing_from, swing_to, ease(sf, 0.5))
		var blade_px: float = float(sword_cfg["length"]) * float(arena.TILE)
		draw_arc(Vector2.ZERO, blade_px * 0.78, swing_from, ang, 24,
			Color(1.0, 1.0, 1.0, 0.34 * (1.0 - sf * 0.6)), blade_px * 0.4, true)
		var along := Vector2.from_angle(ang)
		DDArt.greatsword(self, along * px * 0.7, along * blade_px, px * 0.5, ink)
	elif slam_t > 0.0:
		# the overhead: blade buried along the line, a shock running on behind it
		var kf: float = slam_t / SLAM_SHOW
		var blade_px2: float = float(sword_cfg["length"]) * float(arena.TILE)
		var line_px: float = slam_len * float(arena.TILE)
		var wide: float = float(sword_cfg["leap_width"]) * 2.0 * float(arena.TILE)
		draw_line(Vector2.ZERO, leap_dir * line_px, Color(1.0, 1.0, 1.0, 0.4 * kf), wide * (0.4 + 0.6 * kf), true)
		DDArt.greatsword(self, leap_dir * px * 0.7, leap_dir * blade_px2, px * 0.5, ink)
	if whip_t > 0.0:
		# Gilgamesh's lash: the snake shoots out from his hand to the target in a
		# travelling wave, holds a beat with its jaws on it, and snaps back
		var wp: float = 1.0 - whip_t / WHIP_SHOW
		var ext: float = clampf(wp / 0.35, 0.0, 1.0)
		if wp > 0.7:
			ext = 1.0 - clampf((wp - 0.7) / 0.3, 0.0, 1.0)
		DDArt.snake_lash(self, DDArt.gilgamesh_hand(px, facing) + Vector2(0.0, -seat_lift), whip_to - position, ext,
			clock, px * 0.2, arena.team_color(int(team)), ink)
	if beam_t > 0.0:
		# the Nekomancer's beam, staff tip to target, in her team's colour; the
		# Shelled Nessie's, out of her mouth, in her card's
		var bf: float = beam_t / BEAM_SHOW
		var from: Vector2 = DDArt.nessie_mouth(px, facing) if kind == "nessie" else DDArt.neko_staff_tip(px, facing)
		from.y -= seat_lift
		var to: Vector2 = beam_to - position
		var bc: Color = beam_color if beam_color.a > 0.0 else arena.team_color(int(team))
		draw_line(from, to, Color(bc.r, bc.g, bc.b, 0.35 * bf), px * 0.55 * bf + 2.0, true)
		draw_line(from, to, Color(bc.lightened(0.3).r, bc.lightened(0.3).g, bc.lightened(0.3).b, 0.9 * bf), px * 0.22 * bf + 1.0, true)
		draw_line(from, to, Color(1.0, 1.0, 1.0, 0.85 * bf), 1.2, true)
		draw_circle(to, px * (0.25 + 0.3 * (1.0 - bf)), Color(bc.r, bc.g, bc.b, 0.5 * bf))
		draw_circle(from, px * 0.22 * bf + 1.0, Color(1.0, 1.0, 1.0, 0.8 * bf))
	for s in splashes:
		# where the Dolphin left the water or went back in
		DDArt.water_splash(self, (s[0] as Vector2) - position + Vector2(0.0, px * 0.5), px, float(s[1]) / SPLASH_SHOW)
	if spear_at != Vector2.INF and atk_cd > 0.0:
		# the spear on its way back along its line as the cooldown runs out
		var gun: Vector2 = speargun_muzzle() - position
		var back: Vector2 = gun.lerp(spear_at - position, clampf(atk_cd / spear_cd, 0.0, 1.0))
		draw_line(gun, back, DDArt.SPEAR_LINE, 1.2, true)
		DDArt.gun_spear(self, back, (back - gun).angle())
	if staff_anim_t > 0.0:
		var tile_px: float = float(arena.TILE)
		var sp: float = 1.0 - staff_anim_t / STAFF_SHOW
		var held := Vector2(0.0, -px * 0.35)
		if staff_anim == 1:
			# the poke: the staff shoots out along the line and a streak runs on
			# through the pierce
			var reach_px: float = tile_px * (reach + radius_t) * sin(minf(sp * 1.6, 1.0) * PI * 0.5)
			var tip: Vector2 = held + staff_dir * (px * 0.6 + reach_px)
			var streak: float = tile_px * float(staff_cfg["pierce"]) * sp
			draw_line(tip, tip + staff_dir * streak, Color(1.0, 0.95, 0.75, 0.45 * (1.0 - sp)), px * 0.5, true)
			DDArt.gold_staff(self, tip - staff_dir * px * 2.6, tip, px * 0.13)
		else:
			# the sweep: the staff rakes across the cone, a pale wake behind it
			var sang: float = lerpf(staff_from, staff_to, ease(sp, 0.5))
			var slen: float = float(staff_cfg["sweep_len"]) * tile_px
			draw_arc(held, slen * 0.75, minf(staff_from, sang), maxf(staff_from, sang), 20,
				Color(1.0, 0.95, 0.75, 0.32 * (1.0 - sp * 0.6)), slen * 0.4, true)
			var sd := Vector2.from_angle(sang)
			DDArt.gold_staff(self, held - sd * px * 0.6, held + sd * slen, px * 0.13)
	if not needle_cfg.is_empty():
		var tip_px: float = float(needle_cfg["tip"]) * float(arena.TILE)
		if dash_phase == 1:
			# the glint on the raised tip: a four point star that swells as she is
			# about to go (the tip position matches DDArt.femme pose 1)
			var wf: float = 1.0 - clampf(dash_t / maxf(0.05, float(needle_cfg["windup"])), 0.0, 1.0)
			var at := Vector2(px * 0.42 * facing, -px * 4.2)
			var arm: float = px * (0.25 + 0.75 * sin(wf * PI))
			var spark := Color(1.0, 1.0, 1.0, 0.95)
			draw_line(at - Vector2(arm, 0.0), at + Vector2(arm, 0.0), spark, 2.0, true)
			draw_line(at - Vector2(0.0, arm), at + Vector2(0.0, arm), spark, 2.0, true)
			draw_line(at - Vector2(arm, arm) * 0.45, at + Vector2(arm, arm) * 0.45, spark, 1.4, true)
			draw_line(at - Vector2(arm, -arm) * 0.45, at + Vector2(arm, -arm) * 0.45, spark, 1.4, true)
		elif dash_phase == 2:
			# the lunge: needle levelled, a few streaks trailing behind her
			for i in 3:
				var back: Vector2 = -dash_dir * px * (1.0 + 0.9 * float(i))
				var side: Vector2 = dash_dir.orthogonal() * px * 0.45 * (float(i) - 1.0)
				draw_line(back + side, back + side - dash_dir * px * 1.4, Color(1.0, 1.0, 1.0, 0.4), 2.0, true)
			DDArt.needle(self, dash_dir * px * 0.5, dash_dir * tip_px, px * 0.2, ink)
		elif needle_t > 0.0:
			# a combo hit (or the dash landing): the flick sweeps in, a stab thrusts out
			var nf: float = 1.0 - needle_t / NEEDLE_SHOW
			var nang: float = lerp_angle(needle_from, needle_to, ease(nf, 0.4))
			var out_f: float = 1.0 if needle_from != needle_to else lerpf(0.72, 1.0, ease(nf, 0.3))
			var nd := Vector2.from_angle(nang)
			if needle_from != needle_to:
				draw_arc(Vector2.ZERO, tip_px * 0.85, needle_from, nang, 8, Color(1.0, 1.0, 1.0, 0.35), tip_px * 0.12, true)
			DDArt.needle(self, nd * px * 0.5, nd * tip_px * out_f, px * 0.2, ink)
	if not roll_cfg.is_empty() and roll_level > 0:
		var lines := roll_level + 1
		for i in lines:
			var y := -px * 0.55 + float(i) * px * 0.55
			var length := px * (1.2 + 0.45 * float(i))
			var col := Color(1, 1, 1, 0.45) if roll_level == 1 else Color(1, 0.85, 0.55, 0.6)
			draw_line(Vector2(-facing * px * 0.9, y), Vector2(-facing * (px * 0.9 + length), y), col, 2.0, true)
		if roll_level >= 2:
			draw_arc(Vector2.ZERO, px * 1.25, 0.0, TAU, 24, Color(1.0, 0.8, 0.45, 0.35), 2.0, true)
	if stunned > 0.0 and not swallowed:
		for i in 3:
			var a := clock * 4.0 + float(i) * TAU / 3.0
			draw_circle(Vector2(cos(a), sin(a)) * px * 0.9 + Vector2(0, -px - 16.0 - lift), 3.0, Color(1.0, 0.9, 0.35))
	# in Ammit's grab (swallowed) it is a meal, not a fighter: no bars over it
	if (hp < max_hp or hp > max_hp or not staff_cfg.is_empty() or rage_t > 0.0 or hp_mark() >= 0.0) and not swallowed:
		var w: float = px * 2.2
		# under the feet (a flyer's, up in the air with it)
		var y2: float = px * 1.1 + 2.0 - lift
		draw_rect(Rect2(-w * 0.5, y2, w, 5.0), Color(0.08, 0.07, 0.1, 0.85), true)
		var frac := clampf(hp / max_hp, 0.0, 1.0)
		var col2 := Color(0.45, 0.9, 0.55) if team == 0 else Color(0.95, 0.45, 0.45)
		draw_rect(Rect2(-w * 0.5 + 1.0, y2 + 1.0, (w - 2.0) * frac, 3.0), col2, true)
		if hp > max_hp:
			# overheal (the female mantis after her meal): a brighter run of bar past
			# where the bar normally ends, as long as the extra is
			var over: float = (hp - max_hp) / max_hp * (w - 2.0)
			draw_rect(Rect2(w * 0.5, y2, over + 1.0, 5.0), Color(0.08, 0.07, 0.1, 0.85), true)
			draw_rect(Rect2(w * 0.5 - 1.0, y2 + 1.0, over + 1.0, 3.0), col2.lightened(0.6), true)
		if not staff_cfg.is_empty():
			_draw_rage_bars(w, y2)
		elif hp_mark() >= 0.0:
			# the threshold, as Wu's: a tick in the opponent's colour
			var mark_x: float = -w * 0.5 + 1.0 + (w - 2.0) * hp_mark()
			draw_line(Vector2(mark_x, y2 - 2.0), Vector2(mark_x, y2 + 7.0), arena.team_color(1 - int(team)), 2.0)
		elif rage_t > 0.0 and not devour_cfg.is_empty():
			# her rage: a red line under the bar, draining with the time left
			draw_rect(Rect2(-w * 0.5, y2 + 6.0, w * rage_t / float(devour_cfg["rage_time"]), 1.5),
				Color(1.0, 0.2, 0.15), true)
	if not shield_cfg.is_empty() and shield_hp > 0.0 and shield_hp < float(shield_cfg["hp"]) and not swallowed:
		# a dented shield: its own bar, steel grey, just under where the HP bar sits
		var sw: float = px * 2.2
		var shy: float = px * 1.1 + 8.0 - lift
		draw_rect(Rect2(-sw * 0.5, shy, sw, 4.0), Color(0.08, 0.07, 0.1, 0.85), true)
		draw_rect(Rect2(-sw * 0.5 + 1.0, shy + 1.0, (sw - 2.0) * shield_hp / float(shield_cfg["hp"]), 2.0),
			Color(0.78, 0.8, 0.86), true)


## Wu Cheng'en's bars: the rage threshold as a tick on the HP bar in the
## opponent's colour, and under it the rage bar. It fills once per rage level,
## each pass redder, laid over the colour of the level before it.
const RAGE_COLORS := [Color(1.0, 0.8, 0.55), Color(1.0, 0.52, 0.32), Color(0.95, 0.24, 0.16), Color(0.75, 0.04, 0.06)]
func _draw_rage_bars(w: float, y2: float) -> void:
	if not rage_used:
		var mark_x: float = -w * 0.5 + 1.0 + (w - 2.0) * float(staff_cfg["rage_hp"])
		draw_line(Vector2(mark_x, y2 - 2.0), Vector2(mark_x, y2 + 7.0), arena.team_color(1 - int(team)), 2.0)
	var levels: Array = staff_cfg["rage_levels"]
	var lv := rage_level()
	var y3: float = y2 + 6.0
	var under: Color = Color(0.08, 0.07, 0.1, 0.85) if lv == 0 else Color(RAGE_COLORS[lv - 1])
	draw_rect(Rect2(-w * 0.5, y3, w, 4.0), Color(0.08, 0.07, 0.1, 0.85), true)
	draw_rect(Rect2(-w * 0.5 + 1.0, y3 + 1.0, w - 2.0, 2.0), under, true)
	var fill := 1.0
	if lv < levels.size() - 1:
		var lo: float = float(levels[lv][0])
		var hi: float = float(levels[lv + 1][0])
		fill = clampf((float(rage_hits) - lo) / maxf(1.0, hi - lo), 0.0, 1.0)
	var top: Color = RAGE_COLORS[mini(lv, RAGE_COLORS.size() - 1)]
	draw_rect(Rect2(-w * 0.5 + 1.0, y3 + 1.0, (w - 2.0) * fill, 2.0), top, true)
	if rage_t > 0.0:
		# raging: the bar drains with the time left
		draw_rect(Rect2(-w * 0.5, y3 + 4.0, w * rage_t / float(staff_cfg["rage_time"]), 1.5), Color(1.0, 0.2, 0.15), true)
