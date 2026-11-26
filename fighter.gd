class_name Fighter
extends Node2D
## One top-down kaiju, always facing the other one (lock-on).
## main.gd calls tick() 60 times a second and does hits, pushing and walls.
## Every box is a circle: HURT_R around the body, and per move a hit circle placed relative to
## the facing (fwd = toward the opponent, side = to the fighter's right).

const HURT_R := 14.0
const PUSH_R := 12.0
## Walking is deliberately slow; the dashes (6+ px per frame) are the fast way to move.
## Separate speeds walking toward the opponent, away from them and sideways (px per frame).
## Shared by both fighters and tunable while playing (F7-F12, see main.gd).
static var walk_toward := 1.0
static var walk_away := 0.7
static var walk_side := 0.85

## "push" in a hit: how hard the victim is shoved; they slide about 6.7 x push pixels. String hits
## push very little, so the next hit (and a cancel into a grab) still reaches.
## "stun": frames the victim reels for (HIT_FRAMES if missing).
## "breaks" in a hit: projectiles up to this level are destroyed when the hit circle touches them.
## It's also the hit's attack level, unless it has its own "level" (see level_of).
## A move is a list of frames [row, column, duration, phase] (phase "s" startup, "a" active,
## "r" recovery), a hit circle, and how it looks: lunge (px per frame on active frames) and
## trail ("streak", "arc", "crescent").
const MOVES := {
	# --- Gudeath's strings (heavyweight) ---
	# L = Physical (weak), S = Ranged pressed up close (strong, two hits). From the PF2012 wikis:
	#   L, L, L     jab -> bite -> rake
	#   L, L, S     jab -> bite -> strong
	#   L, S        jab -> strong
	#   L, S, S     jab -> strong -> strong finish
	#   S / L, S then a special: the strong attack's second hit can be cancelled into any motion
	#   special (heavyweights can special-cancel their strong attack).
	# "chain": which button continues the string, from "chain_from" (a frame of the move) on.
	# "next": a move that follows on automatically (the strong attack's second hit).
	"jab": {
		"frames": [[1, 4, 6, "s"], [1, 5, 2, "a"], [1, 6, 3, "a"], [1, 7, 12, "r"]],
		"hit": {"fwd": 30.0, "side": 0.0, "r": 11.0, "damage": 6, "breaks": 1, "push": 1.2, "stun": 16},
		"lunge": 3.0, "trail": "streak", "chain_from": 6, "chain": {"physical": "bite", "ranged": "strong"},
	},
	# Magmanamus (skins with "punches"): Physical + a direction is a straight punch that way, the
	# jab's timing: forward, to the side pushed (mirror), or behind him.
	"punch_fwd": {
		"frames": [[1, 4, 6, "s"], [1, 5, 2, "a"], [1, 6, 3, "a"], [1, 7, 12, "r"]],
		"hit": {"fwd": 32.0, "side": 0.0, "r": 12.0, "damage": 6, "breaks": 1, "push": 1.2, "stun": 16},
		"lunge": 2.0, "trail": "", "chain_from": 6, "chain": {"physical": "bite", "ranged": "strong"},
	},
	"punch_side": {
		"frames": [[1, 4, 6, "s"], [1, 5, 2, "a"], [1, 6, 3, "a"], [1, 7, 12, "r"]],
		"hit": {"fwd": 2.0, "side": 30.0, "r": 12.0, "damage": 6, "breaks": 1, "push": 1.2, "stun": 16},
		"lunge": 0.0, "trail": "", "mirror": true,
	},
	"punch_back": {
		"frames": [[1, 4, 6, "s"], [1, 5, 2, "a"], [1, 6, 3, "a"], [1, 7, 12, "r"]],
		"hit": {"fwd": -30.0, "side": 0.0, "r": 12.0, "damage": 6, "breaks": 1, "push": 1.2, "stun": 16},
		"lunge": 0.0, "trail": "",
	},
	# The homing dash slamming into them when it reaches them (not cancelled into an attack first):
	# active at once, and it starts a string like a jab.
	"dash_slam": {
		"frames": [[1, 4, 1, "a"], [1, 5, 3, "a"], [1, 7, 14, "r"]],
		"hit": {"fwd": 16.0, "side": 0.0, "r": 13.0, "damage": 6, "breaks": 1, "push": 1.2, "stun": 18},
		"lunge": 0.0, "trail": "streak", "chain_from": 2, "chain": {"physical": "bite", "ranged": "strong"},
	},
	"rake": {
		"frames": [[5, 0, 5, "s"], [1, 5, 3, "a"], [1, 6, 2, "a"], [0, 0, 16, "r"]],
		"hit": {"fwd": 28.0, "side": 4.0, "r": 12.0, "damage": 6, "breaks": 1, "push": 3.0, "stun": 18},
		"lunge": 2.5, "trail": "streak",
	},
	# The strong attack: two hits. The first...
	"strong": {
		"frames": [[5, 3, 8, "s"], [5, 4, 3, "a"], [5, 4, 3, "r"]],
		"hit": {"fwd": 30.0, "side": -6.0, "r": 13.0, "damage": 7, "breaks": 2, "push": 0.8, "stun": 26},
		"lunge": 2.0, "trail": "crescent", "next": "strong_b",
		# Can already be cancelled into a special from its first hit (Physical, Ranged, SPD is
		# Gudeath's bread and butter).
		"special_cancel": true, "cancel_from": 11,
	},
	# ...and the second, which can be cancelled into a special, or (in L, S, S) a strong finish.
	"strong_b": {
		"frames": [[5, 5, 4, "s"], [5, 5, 4, "a"], [1, 1, 22, "r"]],
		"hit": {"fwd": 32.0, "side": 6.0, "r": 14.0, "damage": 8, "breaks": 2, "push": 2.0, "stun": 26},
		"lunge": 2.5, "trail": "crescent", "chain_from": 6, "chain": {"ranged": "strong_finish"},
		"special_cancel": true,
	},
	# L, S, S: a big tail swing to end it, with a knockdown.
	"strong_finish": {
		"frames": [[0, 6, 8, "s"], [0, 7, 4, "a"], [0, 8, 3, "a"], [1, 0, 22, "r"]],
		"hit": {"fwd": 10.0, "side": 0.0, "r": 30.0, "damage": 12, "breaks": 3, "push": 9.0, "stun": 30, "knockdown": true},
		"lunge": 1.0, "trail": "ring",
	},
	# "mirror": the move swings to the side you pushed (swing_side): its hit circle, trail and
	# sprite flip for the left. "twist": how far the body turns (radians, toward the swing side)
	# during startup, active and recovery; visual only.
	"swipe": {
		"frames": [[1, 8, 8, "s"], [3, 4, 5, "a"], [1, 9, 14, "r"]],
		"hit": {"fwd": 4.0, "side": 24.0, "r": 18.0, "damage": 8, "breaks": 2, "push": 4.0, "stun": 20},
		"lunge": 0.0, "trail": "arc", "mirror": true, "twist": [-0.4, 0.7, 0.25],
	},
	# Away + Physical: the same tail swipe, swung behind him (so he can hit what's behind him).
	# He turns his back into it (twist) for the swing.
	"swipe_back": {
		"frames": [[1, 8, 8, "s"], [3, 4, 5, "a"], [1, 9, 14, "r"]],
		"hit": {"fwd": -26.0, "side": 0.0, "r": 18.0, "damage": 8, "breaks": 2, "push": 4.0, "stun": 20},
		"lunge": 0.0, "trail": "arc_back", "twist": [0.6, 2.4, 0.8],
	},
	# Toward + Physical for Momo and Skull Head: the tail swipe swung round in front of him (he
	# turns right round into it). The colour variants keep the claw.
	"swipe_front": {
		"frames": [[1, 8, 8, "s"], [3, 4, 5, "a"], [1, 9, 14, "r"]],
		"hit": {"fwd": 26.0, "side": 0.0, "r": 18.0, "damage": 8, "breaks": 2, "push": 4.0, "stun": 20},
		"lunge": 0.0, "trail": "arc_front", "twist": [-1.2, -3.0, -1.0],
	},
	# Head-and-hands characters with "swipes8" (Magmanamus): Physical + any of 8 directions is a
	# punch swipe that way (swipe_angle, off his facing). Its hit is a curved band round him
	# ("arc": the band's middle radius, half its width, half the sweep's angle) that grows along
	# the sweep through the active frames (hit_circles): no single circle, and next to each other
	# the 8 overlap, so there are no gaps.
	"arc_swipe": {
		"frames": [[1, 8, 8, "s"], [3, 4, 5, "a"], [1, 9, 14, "r"]],
		"hit": {"fwd": 26.0, "side": 0.0, "r": 14.0, "damage": 8, "breaks": 2, "push": 4.0, "stun": 20,
			"arc": [26.0, 14.0, 0.8]},
		"lunge": 0.0, "trail": "sweep",
	},
	"claw": {
		"frames": [[6, 1, 8, "s"], [6, 2, 6, "s"], [6, 3, 4, "a"], [6, 4, 16, "r"]],
		"hit": {"fwd": 40.0, "side": -4.0, "r": 10.0, "damage": 10, "breaks": 2, "push": 3.0, "stun": 22},
		"lunge": 2.0, "trail": "crescent",
	},
	# Full tail spin: hits all the way round, slow to start and to recover.
	"spin": {
		"frames": [[0, 6, 12, "s"], [0, 7, 4, "a"], [0, 8, 4, "a"], [0, 9, 4, "a"], [1, 0, 6, "r"], [1, 1, 14, "r"]],
		"hit": {"fwd": 0.0, "side": 0.0, "r": 32.0, "damage": 12, "breaks": 3, "push": 5.0, "stun": 24},
		"lunge": 0.0, "trail": "ring",
	},
	# Bite: very short range, quick.
	"bite": {
		"frames": [[5, 1, 4, "s"], [5, 2, 3, "a"], [0, 0, 9, "r"]],
		"hit": {"fwd": 22.0, "side": 0.0, "r": 8.0, "damage": 5, "breaks": 1, "push": 0.8, "stun": 14},
		"lunge": 2.0, "trail": "chomp", "chain_from": 5, "chain": {"physical": "rake", "ranged": "strong"},
	},
	"breath": {
		"frames": [[2, 8, 6, "s"], [2, 9, 6, "s"], [3, 0, 6, "s"], [3, 1, 6, "s"], [3, 2, 6, "s"], [3, 3, 6, "a"], [1, 9, 16, "r"]],
		"spawn_at": 30, "lunge": 0.0, "trail": "",
	},
	# Fire charge (Momo and Skull Head's Ranged at range): holding Ranged breathes in, facing
	# fixed. Released: fire_barrage. Special (B) while charging fires the Kaiju Beam instead.
	"fire_charge": {"frames": [[3, 5, 9999, "s"]], "lunge": 0.0, "trail": ""},
	# The fireballs it lets out: the Exploder's barrage without its breath in.
	"fire_barrage": {
		"frames": [[3, 1, 4, "a"], [3, 2, 4, "a"], [3, 3, 4, "a"], [3, 1, 4, "a"], [3, 2, 4, "a"],
			[3, 3, 4, "a"], [3, 2, 4, "a"], [1, 9, 18, "r"]],
		"lunge": 0.0, "trail": "",
	},
	# Kaiju Beam (back, forward + Ranged; for Momo and Skull Head, Special (B) during the fire charge): breathes in, then a sustained beam from the mouth to the
	# wall that slowly turns to follow the opponent and hits every BEAM_TICK frames (main.gd).
	"beam": {
		"frames": [[3, 5, 28, "s"], [1, 9, 70, "a"], [0, 0, 24, "r"]],
		"lunge": 0.0, "trail": "",
	},
	# Pressure Dust, the weak shot (what Ranged fires at range without the gauge for the fire
	# breath): 12F startup, 38F recovery, very slow.
	# Exploder (Burn's, from the PF2012 move list video): breathes in, puffed up (cell 3, 5),
	# then fires a rapid barrage of EXPLODER_SHOTS fireballs, the flame frames cycling as it goes.
	"exploder": {
		"frames": [[3, 5, 24, "s"], [3, 1, 4, "a"], [3, 2, 4, "a"], [3, 3, 4, "a"],
			[3, 1, 4, "a"], [3, 2, 4, "a"], [3, 3, 4, "a"], [3, 2, 4, "a"], [1, 9, 18, "r"]],
		"lunge": 0.0, "trail": "",
	},
	# Lightning Sword (Might's, from the PF2012 move list video and wiki): 23F startup while the
	# blade forms, 9F sweeping it across the front, 39F recovery. The blade's hits are done in
	# main.gd (it's a long line, not a circle).
	"lsword": {
		"frames": [[6, 1, 12, "s"], [6, 2, 11, "s"], [6, 3, 9, "a"], [6, 4, 39, "r"]],
		"lunge": 0.0, "trail": "",
	},
	"weak_shot": {
		"frames": [[2, 8, 6, "s"], [2, 9, 6, "s"], [3, 3, 4, "a"], [1, 9, 34, "r"]],
		"spawn_at": 12, "lunge": 0.0, "trail": "",
	},
	# Seethe: starts by itself after standing still with nothing pressed for SEETHE_DELAY frames,
	# unless the gauge is full. Fills the gauge (and heals lethal damage); any input, or the gauge
	# filling up, ends it.
	"seethe": {"frames": [[5, 5, 999, "a"]], "lunge": 0.0, "trail": ""},
	# --- Gudeath specials (see the notes above BELT_ROCKS) ---
	# SPD, the grab: arms wide, reach out. On contact the throw (spd_throw) starts.
	"spd": {
		"frames": [[1, 2, 4, "s"], [1, 3, 4, "a"], [1, 1, 20, "r"]],
		"hit": {"fwd": 22.0, "side": 0.0, "r": 12.0, "grab": true, "breaks": 0},
		"lunge": 2.0, "trail": "",
	},
	# The throw itself: the held-overhead piledriver frames; the victim is drawn in them.
	# While this plays the screen shows the side-view cinematic (cinematic.gd, 118 frames,
	# slam on SPD_IMPACT); these top-down frames show only in its last moments.
	"spd_throw": {
		"frames": [[2, 0, 14, "a"], [2, 1, 14, "a"], [2, 2, 14, "a"], [2, 3, 14, "a"], [2, 4, 14, "a"],
			[2, 5, 14, "a"], [2, 6, 14, "a"], [2, 7, 20, "a"], [0, 0, 10, "r"]],
		"lunge": 0.0, "trail": "",
	},
	"belt": {
		"frames": [[5, 3, 10, "s"], [5, 4, 10, "s"], [5, 5, 8, "a"], [0, 0, 8, "r"]],
		"install_at": 21, "lunge": 0.0, "trail": "",
	},
	# Fire one belt rock / all of them.
	"toss": {"frames": [[4, 7, 4, "a"], [0, 0, 8, "r"]], "spawn_at": 2, "lunge": 0.0, "trail": ""},
	"toss_all": {"frames": [[5, 5, 8, "s"], [4, 7, 4, "a"], [0, 0, 14, "r"]], "spawn_at": 9, "lunge": 0.0, "trail": ""},
	"gravity": {
		"frames": [[5, 6, 14, "s"], [5, 7, 14, "s"], [5, 8, 8, "a"], [5, 9, 18, "r"]],
		"spawn_at": 29, "lunge": 0.0, "trail": "",
	},
	# Meteor Hammer: 36F startup (the meteors' shadows appear at spawn_at and land on 36),
	# 40F recovery.
	"hammer": {
		"frames": [[6, 1, 18, "s"], [6, 2, 18, "s"], [6, 3, 8, "a"], [6, 4, 40, "r"]],
		"spawn_at": 12, "lunge": 0.0, "trail": "",
	},
	# Gravity Bullet: 27F startup, 35F recovery (42F from the moment it's placed instead).
	"bullet": {
		"frames": [[5, 6, 14, "s"], [5, 7, 13, "s"], [5, 8, 8, "a"], [5, 9, 27, "r"]],
		"spawn_at": 27, "lunge": 0.0, "trail": "",
	},
	"bullet_place": {"frames": [[5, 9, 42, "r"]], "lunge": 0.0, "trail": ""},
	# Barrier Break: 16F startup, 7F active, 47F recovery, long reach. Breaks barrier guards
	# (hard knockdown); the normal guard blocks it.
	"barrier_break": {
		"frames": [[5, 3, 8, "s"], [5, 4, 8, "s"], [5, 5, 7, "a"], [1, 1, 47, "r"]],
		"hit": {"fwd": 34.0, "side": 0.0, "r": 14.0, "damage": 20, "breaks": 2, "push": 8.0, "stun": 30, "type": "lethal",
			"barrier_break": true},
		"lunge": 1.5, "trail": "crescent",
	},
	# Grab (the grab): 12F startup, 1F active, 15F recovery on a whiff. On a grab
	# the victim is hurled into the top or bottom wall (grab_throw).
	"grab": {
		"frames": [[1, 2, 11, "s"], [1, 3, 1, "a"], [1, 1, 15, "r"]],
		"hit": {"fwd": 20.0, "side": 0.0, "r": 12.0, "grab": true, "breaks": 0},
		"lunge": 0.0, "trail": "",
	},
	# Held for GRAB_AIM_FRAMES while you pick a direction, then GRAB_HURL_FRAMES of side-view
	# cut-in (cinematic.gd), then thrown.
	"grab_throw": {"frames": [[1, 3, 48, "a"], [5, 5, 21, "a"], [0, 0, 45, "r"]], "lunge": 0.0, "trail": ""},
	# Tackle: Special during a straight (directional) dash. It skips the wind up and carries on at
	# the dash's speed (the active part) with a grab in front, the dash's way.
	"tackle": {
		"frames": [[1, 4, 12, "s"], [1, 5, 14, "a"], [1, 7, 20, "r"]],
		"hit": {"fwd": 16.0, "side": 0.0, "r": 13.0, "grab": true, "breaks": 0},
		"lunge": 0.0, "trail": "streak",
	},
	# Pummel (Physical while deciding after the Grab or Tackle): three punches on their own
	# (main.gd lands them); Physical + direction tosses out of it, Special slams out of it.
	# An SPD follow-up hold (main.gd does the hits; HOLD_FRAMES long).
	"spd_hold": {"frames": [[1, 6, 72, "a"]], "lunge": 0.0, "trail": ""},
	# A chain throw's slam (main.gd lands it on SLAM_IMPACT; SLAM_FRAMES long).
	"spd_slam": {"frames": [[1, 6, 110, "a"]], "lunge": 0.0, "trail": ""},
	# Gates's TOW Missile (Flymask): Ranged at range fires MISSILES homing missile(s) (main.gd
	# launches them on its first active frame). His All Range Missile (a barrage) is to come.
	"missiles": {"frames": [[1, 4, 12, "s"], [1, 5, 4, "a"], [1, 7, 16, "r"]], "lunge": 0.0, "trail": "",
		"spawn_at": 12},
	# Keith Evans's ice specials (Warhawg; from PF2012: L = Physical, H = Ranged, back / forward =
	# away from / toward them). main.gd makes each on its spawn_at frame.
	#   Frigid Lance (H at range, 30%): an icicle.
	#   Frigid Spear (back, forward + L, 50%): an ice spear that pins them to the wall, then they
	#     bounce back off it.
	#   Frigid Spine (back, forward + H, 40%): a rotating shield of icicles round him.
	#   Frigid Prison (back, side, forward + L, 45%): a blizzard on them that freezes them.
	#   Frigid Shell (back, forward, forward + L, 60%): an ice barrier that cancels projectiles and
	#     takes one hit.
	#   Blizzard Tooth (back, forward, forward + H, 90%): a large ice dragon that hunts them down.
	"frigid_lance": {"frames": [[1, 4, 12, "s"], [1, 5, 4, "a"], [1, 7, 14, "r"]], "lunge": 0.0, "trail": "", "spawn_at": 12},
	"frigid_spear": {"frames": [[1, 4, 16, "s"], [1, 5, 4, "a"], [1, 7, 20, "r"]], "lunge": 0.0, "trail": "", "spawn_at": 16},
	"frigid_spine": {"frames": [[1, 4, 12, "s"], [1, 5, 4, "a"], [1, 7, 12, "r"]], "lunge": 0.0, "trail": "", "spawn_at": 12},
	"frigid_prison": {"frames": [[1, 4, 18, "s"], [1, 5, 4, "a"], [1, 7, 20, "r"]], "lunge": 0.0, "trail": "", "spawn_at": 18},
	"frigid_shell": {"frames": [[1, 4, 14, "s"], [1, 5, 4, "a"], [1, 7, 10, "r"]], "lunge": 0.0, "trail": "", "spawn_at": 14},
	"blizzard_tooth": {"frames": [[1, 4, 24, "s"], [1, 5, 6, "a"], [1, 7, 24, "r"]], "lunge": 0.0, "trail": "", "spawn_at": 24},
	# Gates Oltsman's specials (Flymask; from PF2012, L = Physical, H = Ranged):
	#   G-Cracker (forward, forward + L, 40%): an electrified iron ball that splits up partway.
	#   Stun Spark (back, forward + L, 40%): electricity round his fist: a short hit that stuns long.
	#   Plasma Cannon (back, side, forward + L, 45%): a plasma blast.
	#   Boost Arm (back, side, forward + H, 30%): his fist fired at them; during it, the same motion
	#     + L is Double Boost (the other fist) and + H is Pile Bunker (dragged in and impaled if the
	#     fist hit, else a short stab).
	#   All Range Missile (back, forward, forward + H, 80%): a barrage of homing missiles.
	"g_cracker": {"frames": [[1, 4, 14, "s"], [1, 5, 4, "a"], [1, 7, 18, "r"]], "lunge": 0.0, "trail": "", "spawn_at": 14},
	"stun_spark": {"frames": [[1, 4, 12, "s"], [1, 5, 22, "a"], [1, 7, 18, "r"]], "lunge": 0.0, "trail": "",
		"hit": {"fwd": 28.0, "side": 0.0, "r": 20.0, "damage": 6, "breaks": 2, "push": 0.5, "stun": 45, "type": "lethal",
			"cone": [140.0, 0.65]}},
	"plasma_cannon": {"frames": [[1, 4, 18, "s"], [1, 5, 6, "a"], [1, 7, 20, "r"]], "lunge": 0.0, "trail": "", "spawn_at": 18},
	"boost_arm": {"frames": [[1, 4, 12, "s"], [1, 5, 6, "a"], [1, 7, 30, "r"]], "lunge": 0.0, "trail": "", "spawn_at": 12,
		"special_cancel": true, "cancel_from": 14},
	"double_boost": {"frames": [[1, 4, 10, "s"], [1, 5, 6, "a"], [1, 7, 22, "r"]], "lunge": 0.0, "trail": "", "spawn_at": 10},
	"pile_bunker": {"frames": [[1, 4, 14, "s"], [1, 5, 6, "a"], [1, 7, 22, "r"]], "lunge": 1.0, "trail": "streak",
		"hit": {"fwd": 30.0, "side": 0.0, "r": 14.0, "damage": 16, "breaks": 3, "push": 7.0, "stun": 30, "knockdown": true, "type": "lethal"}},
	"all_range": {"frames": [[1, 4, 20, "s"], [1, 5, 6, "a"], [1, 7, 24, "r"]], "lunge": 0.0, "trail": "", "spawn_at": 20},
	# Genshin Kenjoh's specials (Beetlehead; from PF2012, L = Physical, H = Ranged):
	#   Kikakon (H at range, 30%): a ghost projectile.
	#   Ren-enhu (back, forward + L, 30%): flames set up around him in the arena.
	#   Gohoukyaku (forward, forward + L, 30%, only while the flames are up): a giant foot stamps on them.
	#   Kingourun (back, forward + H, 40%): a ring barrier of golden wheels round him.
	#   Gouraishyu (back, side, forward + L, 40%): his prayer beads; a hit stuns them, then lightning.
	#   Hugoshyutsu (while guarding: back, side, forward + Guard + L, 70%): a talisman counter.
	#   Jyuubakusatsu (back, forward, forward + H, 60%): a talisman; if it hits, Ranged within
	#     TALISMAN_WINDOW is the Additional Blow (four kanji blasts; PF's long input, simplified).
	"kikakon": {"frames": [[1, 4, 12, "s"], [1, 5, 4, "a"], [1, 7, 14, "r"]], "lunge": 0.0, "trail": "", "spawn_at": 12},
	"ren_enhu": {"frames": [[1, 4, 14, "s"], [1, 5, 4, "a"], [1, 7, 16, "r"]], "lunge": 0.0, "trail": "", "spawn_at": 14},
	"gohoukyaku": {"frames": [[1, 4, 16, "s"], [1, 5, 4, "a"], [1, 7, 18, "r"]], "lunge": 0.0, "trail": "", "spawn_at": 16},
	"kingourun": {"frames": [[1, 4, 12, "s"], [1, 5, 4, "a"], [1, 7, 12, "r"]], "lunge": 0.0, "trail": "", "spawn_at": 12},
	"gouraishyu": {"frames": [[1, 4, 14, "s"], [1, 5, 4, "a"], [1, 7, 18, "r"]], "lunge": 0.0, "trail": "", "spawn_at": 14},
	"hugoshyutsu": {"frames": [[1, 4, 24, "a"], [1, 7, 20, "r"]], "lunge": 0.0, "trail": ""},
	"jyuubakusatsu": {"frames": [[1, 4, 16, "s"], [1, 5, 4, "a"], [1, 7, 36, "r"]], "lunge": 0.0, "trail": "", "spawn_at": 16,
		"special_cancel": true, "cancel_from": 18},
	"additional_blow": {"frames": [[1, 5, 44, "a"], [1, 7, 14, "r"]], "lunge": 0.0, "trail": ""},
	# The chain's toss: picked up, aimed, thrown (main.gd; TOSS_PICKUP + TOSS_AIM long).
	"toss_aim": {"frames": [[1, 6, 60, "a"]], "lunge": 0.0, "trail": ""},
	"pummel": {"frames": [[1, 5, 15, "a"], [1, 6, 6, "a"], [1, 7, 2, "a"], [1, 5, 4, "a"], [1, 6, 6, "a"],
		[1, 7, 2, "a"], [1, 5, 4, "a"], [1, 6, 6, "a"], [1, 7, 9999, "a"]], "lunge": 0.0, "trail": ""},
	# Holding a military unit overhead to throw it (main.gd aims and throws it).
	"unit_throw": {"frames": [[1, 3, 9999, "a"]], "lunge": 0.0, "trail": ""},
	# Carrying the victim to the wall, then grinding along it (main.gd moves them).
	"tackle_carry": {"frames": [[1, 6, 999, "a"]], "lunge": 0.0, "trail": ""},
	"tackle_grind": {"frames": [[1, 6, 999, "a"]], "lunge": 0.0, "trail": ""},
	"tackle_recover": {"frames": [[1, 7, 18, "r"]], "lunge": 0.0, "trail": ""},
}
const WALK := [[0, 1], [0, 2], [0, 3], [0, 4], [0, 5]]
const HIT_FRAMES := 16
const DOWN_FRAMES := 50

## The three Psychic Force 2012 dashes, all on the dash input:
##   nothing held     -> HOMING: first stands still charging up for "startup" frames, then homes
##                       straight at the opponent, any distance, for as long as the dash is held
##                       (at least min_frames once moving), until it bumps into them (the slam).
##                       Once moving it blows through projectiles up to level 4 and smashes through
##                       small buildings (main.gd BUILDING_DRAG_MAX health or less).
##   back, forward (46) then dash -> CIRCLE: the gold dash. Advances toward the opponent along a
##                       half circle, swinging out to one side and landing back on the straight line,
##                       closer. Swings to the side you lean the stick (right if straight forward).
##                       Projectiles pass through.
##   any single direction -> NORMAL: a straight burst that way.
## Attacks can be pressed from cancel_from onwards to come straight out of a dash.
const DASHES := {
	"dash_normal": {"frames": 14, "speed": 6.0, "cancel_from": 9},
	"dash_homing": {"speed": 6.5, "startup": 10, "min_frames": 8, "max_frames": 240, "cancel_from": 16},
	# The half circle's diameter is the distance to the opponent, kept between these.
	"dash_circle": {"frames": 24, "min_diameter": 48.0, "max_diameter": 130.0, "cancel_from": 18},
}
## How many frames of stick history are kept for motion inputs (a 360 needs the most).
const MOTION_WINDOW := 30
## The circle dash's back, forward has to fit in this many frames.
const DASH_MOTION_WINDOW := 18

## Gudeath's specials (Psychic Force 2012), as kaiju moves.
## RANGED at range: GRAVITY BULLET (his strong shot) - a big, slow, crackling orb. Press Ranged
##                   again while it's flying to stop it where it is (until it's stopped or gone,
##                   Ranged always does that). Holding the stick sideways to its path bends it that
##                   way, up to BULLET_STEER_MAX. Stopped, it does half damage, lasts 270F and
##                   anything breaks it. A hit flings the opponent in a random direction, or toward
##                   another of your placed bullets. Without the gauge for it: the weak shot.
## The SPECIAL button (B / Circle) plus a direction, relative to the opponent:
##   Special, nothing held: EXPLODER (Burn's move, for now) - he breathes in, then fires a rapid
##                   barrage of fireballs in a wavering stream at the opponent. Hold forward while he
##                   breathes in for a narrow stream, back for a wide one. Each fireball is a light
##                   hit; the last knocks down.
##   Special + toward: METEOR HAMMER - slow (36F); two huge rocks swing in from either side of a
##                   spot at mid range and smash together there, wiping out projectiles up to level 4
##                   in their path. Nothing up close, so a homing dash on reaction gets inside it.
##   Special + away: LIGHTNING SWORD (Might's move, for now) - a huge electric blade forms (23F),
##                   then sweeps across everything in front (9F): long reach, cuts through
##                   projectiles, knocks down. A normal guard facing it or a barrier blocks it.
##                   39F recovery, so a whiff is easy to punish.
##   Special + sideways: GRAVITY INFINITY - slow; a black hole opens on the opponent, drags them to
##                   its centre and pelts them with debris from all sides (guard blocks the debris).
##   360 + Special:  ASTEROID BELT - install: rocks orbit you for BELT_FRAMES. They hit anyone who
##                   touches them; Ranged fires one at the opponent, Guard + Ranged fires them all.
## The command throws keep stick motions (relative to the opponent, any rotation, like PF2012:
## 360 = a full circle, 46 = back, forward):
##   360 + Physical: SPD - command throw. Short range, ignores guard, huge damage.
##                   Can come straight out of a homing or circle dash.
##   Dash + Special:  TACKLE - out of a dash (Dash still held), charges; if it grabs the
##                   opponent (ignores guard) it carries them into the arena wall and grinds them along it, then flings them off.
## (Free stick motion: 466 + Physical.)
## Universal moves:
##   toward + Ranged up close: BARRIER BREAK - breaks a barrier guard; the normal guard blocks it.
##   Guard + Physical: GRAB - the grab (normal throw); aim it with the stick.
##
## Guards (Psychic Force 2012's three):
##   Guard held:            NORMAL GUARD - blocks from the front only, and gets pushed back.
##   360 + Guard (or spin the stick while guarding): BARRIER GUARD - blocks from every direction and
##                          every projectile level, isn't pushed or pulled, and pushes melee
##                          attackers away (push block). Held like the guard.
##   46 + Guard while reeling from a hit: RETREAT BARRIER - cancels the hit stun straight into a
##                          barrier, flashing gold for RETREAT_FRAMES. Press, don't hold, then hold
##                          to keep the barrier.
## Grabs (SPD, Tackle, the grab) go through every guard, but whiff on someone
## walking away from you (PF2012: you can't grab an opponent moving backwards).
## Damage is Psychic Force's divided by 10 (its Barrier Break is 200, ours 20).
## While in one of these the opponent is "held"; the thrower can't be hit until it's over.
const THROW_STATES := ["spd_throw", "tackle_carry", "tackle_grind", "grab_throw", "pummel", "unit_throw", "spd_hold",
	"spd_slam", "toss_aim", "pile_bunker"]
## Grabbing a military unit: no pummel, straight to the throw. He holds it UNIT_AIM_FRAMES, then
## throws it the moment a direction is held, that way (any direction). No direction by
## UNIT_HOLD_MAX: it goes at the opponent.
const UNIT_AIM_FRAMES := 12
const UNIT_HOLD_MAX := 120
## Pummel: PUMMEL_HITS hits on their own (the first on PUMMEL_FIRST, after a longer wind-up,
## then one every PUMMEL_EVERY frames). Any time during it, Physical + a direction tosses them that way and Special (B)
## slams them (the SPD). Neither by PUMMEL_DONE: he lets go with a shove (PUMMEL_RELEASE).
## (Breaking out of a pummel comes later.)
const PUMMEL_HIT := {"damage": 4, "type": "bashing", "level": 1}
const PUMMEL_HITS := 3
const PUMMEL_FIRST := 15
const PUMMEL_EVERY := 12
const PUMMEL_DONE := 67
const PUMMEL_RELEASE := {"damage": 0, "push": 5.0, "stun": 18}
const RETREAT_FRAMES := 20
## Standing still with nothing pressed this long starts seething.
const SEETHE_DELAY := 30
const TACKLE_SPEED := 6.0
## The grab (Guard + Physical): how long you hold them while aiming the throw, how fast they
## fly, and the slam into the wall.
const GRAB_AIM_FRAMES := 30
## The side-view punch that sends them flying (cinematic.gd's "grab" scene is this long).
const GRAB_HURL_FRAMES := 18  # The swing before letting go (no cut-in for now).
## The toss: they fly off at GRAB_THROW_SPEED, slowing by GRAB_THROW_FRICTION a frame (about
## 100 px in all). A wall before that: GRAB_SLAM. Otherwise they land: TOSS_LAND.
const GRAB_THROW_SPEED := 9.0
const GRAB_THROW_FRICTION := 0.4
const GRAB_SLAM := {"damage": 18, "push": 3.0, "type": "lethal", "level": 1}
const TOSS_LAND := {"damage": 8, "push": 1.0, "type": "lethal", "level": 1}
## The Tackle's wind up (its startup frames), skipped when it comes out of a dash.
const TACKLE_WINDUP := 12
const TACKLE_GRIND_FRAMES := 48  # cinematic.gd's "tackle" scene is this long.
const TACKLE_GRIND_SPEED := 2.0
## The carry after the Tackle connects: starts at TACKLE_CARRY_START px a frame and friction
## takes TACKLE_CARRY_FRICTION off it every frame, down to a heavy shove of TACKLE_CARRY_MIN.
const TACKLE_CARRY_START := 3.0
const TACKLE_CARRY_FRICTION := 0.05
const TACKLE_CARRY_MIN := 1.0
## Tackle: damage while grinding (1 every N frames) and the fling at the end.
const TACKLE_GRIND_EVERY := 3
const TACKLE_FLING := {"damage": 8, "push": 7.0, "type": "lethal", "level": 1}
## Meteor Hammer: where the two meteors land (distance ahead, sideways offset), their size,
## frames from the shadow appearing to impact, frames they stay dangerous, and the hit.
## Lightning Sword: the blade's length (from the body out), how far either side of straight ahead
## the sweep starts and ends, and the hit (PF2012's 300 damage, divided by 10).
const LSWORD_REACH := 150.0
const LSWORD_SWEEP := deg_to_rad(70.0)
const LSWORD_HIT := {"damage": 30, "push": 6.0, "type": "lethal", "level": 3}


## The Lightning Sword's angle right now (it sweeps from the right of straight ahead to the left
## over its active frames), or NAN when the blade isn't out.
func lsword_angle() -> float:
	return lsword_angle_at(float(sf))


## The same at any (fractional) state frame, for checking everything the blade swept through
## between two frames.
func lsword_angle_at(frame: float) -> float:
	if state != "lsword":
		return NAN
	var t := (frame - 23.0) / 9.0
	if t < 0.0 or t > 1.0:
		return NAN
	return dir.angle() + lerpf(LSWORD_SWEEP, -LSWORD_SWEEP, t)


## Exploder: the first fireball's frame, frames between them, how many, their speed, the small
## angle each is thrown off the line (degrees, so the stream wavers), and the hits.
## He breathes in for EXPLODER_FIRST frames first; the stick during that picks the spread
## (forward narrow, back wide, nothing in between) by scaling EXPLODER_WOBBLE.
const EXPLODER_FIRST := 24
const EXPLODER_SPREADS := {"narrow": 0.35, "normal": 0.7, "wide": 1.4}
const EXPLODER_GAP := 4
const EXPLODER_SHOTS := 7
const EXPLODER_SPEED := 6.0
const EXPLODER_WOBBLE := [0.0, 16.0, -14.0, 24.0, -10.0, 12.0, -20.0]
const EXPLODER_DAMAGE := 3
const EXPLODER_LAST_DAMAGE := 6
## Fire charge: let go of Ranged within FIRE_TAP_FRAMES for one fireball straight ahead.
## Holding longer charges like the Exploder's held breath: it drains the gauge (EXPLODER_HOLD_DRAIN
## a frame, then health once the gauge is empty) and adds a fireball every FIRE_PER_SHOT frames,
## up to EXPLODER_MAX_SHOTS. The stick picks the spread (forward narrow, back wide).
const FIRE_TAP_FRAMES := 10
const FIRE_PER_SHOT := 8
## Kaiju Beam: how far it reaches (it also stops at the arena wall), how wide it is, how often
## it hits while it's on, how fast the stick swings it round (radians a frame), and which
## projectiles it burns through (levels up to BEAM_SMASH; higher ones go through it).
const BEAM_STARTUP := 28
const BEAM_REACH := 460.0
const BEAM_WIDTH := 18.0
const BEAM_TICK := 6
const BEAM_TURN := 0.04
## The Kaiju Beam swinging round (radians a frame): faster while Ranged is still held, slower once
## it's let go (the beam still runs its full length either way).
## One speed now, very slow (user 2026-10-24): about 5 degrees over its normal 60 turnable frames.
## BEAM_CAN_TURN false locks it where it starts.
const BEAM_TURN_SLOW := 0.0015
const BEAM_CAN_TURN := true
## While the beam is firing with Ranged held it drains BEAM_SUSTAIN_DRAIN gauge a frame (from its
## first frame out), then (gauge empty) 1 health every BEAM_SUSTAIN_HP_EVERY frames, never below 1;
## held, it keeps going past its normal length. Let go: no more drain, and it ends at its normal
## length (or straight away if it's already past it).
const BEAM_SUSTAIN_DRAIN := 0.5
const BEAM_SUSTAIN_HP_EVERY := 4
## ...and it can't be swung at all for its first BEAM_LOCK frames out (about 15% of its 70).
const BEAM_LOCK := 10
const BEAM_SMASH := 3
const BEAM_HIT := {"damage": 2, "push": 1.6, "stun": 10, "type": "lethal"}
## Keep holding Special at the end of the breath in to keep breathing in: it drains the gauge
## (EXPLODER_HOLD_DRAIN a frame) and adds a fireball every EXPLODER_HOLD_PER_SHOT frames, up to
## EXPLODER_MAX_SHOTS. Once the gauge is empty it burns health instead (1 every
## EXPLODER_HOLD_HP_EVERY frames, never below 1). Letting go (or reaching the maximum, or 1 health
## left) fires them all. The stick still picks the spread while holding.
const EXPLODER_HOLD_DRAIN := 0.5
const EXPLODER_HOLD_HP_EVERY := 4
## The beam out of the fire charge with too little gauge: health burned per point of gauge it was
## short (the fire charge's own rate: 0.5 gauge a frame or 1 health every 4 frames).
const BEAM_HP_PER_GAUGE := 0.5
const EXPLODER_HOLD_PER_SHOT := 16
const EXPLODER_MAX_SHOTS := 16
## The barrage animation: when more shots are left at this frame, it loops back a cycle.
const EXPLODER_LOOP_AT := 48
const EXPLODER_LOOP_BACK := 12
## Meteor Hammer (from the PF2012 move list video): two big rocks appear on either side of the
## spot the opponent is standing on (fixed when the move starts summoning them, so they can still
## move out of it), HAMMER_SPREAD out to each side, and swing in on curved paths to smash together
## there. If the opponent is closer than HAMMER_DISTANCE, the spot is HAMMER_DISTANCE ahead instead,
## so nothing reaches up close.
## They appear HAMMER_APPEAR frames after spawn_at, swing for HAMMER_SWING (impact on the move's
## 36th frame), and stay dangerous for HAMMER_ACTIVE after the clap.
const HAMMER_DISTANCE := 96.0
const HAMMER_SPREAD := 80.0
const HAMMER_RADIUS := 20.0
const HAMMER_APPEAR := 4
const HAMMER_SWING := 20
const HAMMER_ACTIVE := 6
const HAMMER_HIT := {"damage": 24, "push": 7.0, "type": "lethal", "level": 3}
## Gravity Bullet.
## Frames a stopped bullet stays, and the steering: turn per frame and the most it can bend off
## the line it was fired on (31 degrees, the PF2012 wiki's 方向指定 for this move).
const BULLET_PLACED_FRAMES := 270
const BULLET_STEER := 0.018
const BULLET_STEER_MAX := deg_to_rad(31.0)
const BULLET_HIT := {"damage": 18, "placed_damage": 9}
## Up close: toward + Physical is Barrier Break instead of the claw.
const BARRIER_BREAK_RANGE := 50.0
## Up close: Ranged is the strong melee attack instead of a shot.
const STRONG_RANGE := 55.0
## How many frames a button pressed during an attack is remembered for the next part of a
## string or a special cancel.
const INPUT_BUFFER := 12

## The power gauge (Psychic Force's PSY gauge). ENERGY_NAME is what the HUD calls it.
## It holds up to 100, plus 1 for every point of health lost (so up to 200 when nearly dead).
## It refills by itself while standing still (slower while guarding), faster while seething,
## and taking damage adds to it. Specials, Barrier Break, the retreat barrier and the strong
## shot cost it; holding a barrier drains it (but not while it's blocking something).
## Without enough for a move, the move doesn't come out (the strong shot becomes the weak one).
const ENERGY_NAME := "RAGE"
const ENERGY_START := 100.0
## Healing per frame: bashing always; lethal only while seething with no bashing left.
const BASHING_HEAL := 0.2
const LETHAL_HEAL := 0.12
const ENERGY_REGEN_IDLE := 0.15
const ENERGY_REGEN_GUARD := 0.05
const ENERGY_REGEN_WALK := 0.07  # Slower than standing still; none while dashing.
const ENERGY_SEETHE := 0.5
const ENERGY_PER_DAMAGE := 0.8
const ENERGY_BARRIER_DRAIN := 0.3
## Cost per move (percent of 100). From the PF2012 wiki where known (Meteor Hammer and Gravity
## Bullet 30, Barrier Break 50, retreat barrier 50, strong shot 30); the rest are guesses.
const COSTS := {
	"missiles": 30.0, "frigid_lance": 30.0, "frigid_spear": 50.0, "frigid_spine": 40.0, "frigid_prison": 45.0,
	"frigid_shell": 60.0, "blizzard_tooth": 90.0, "g_cracker": 40.0, "stun_spark": 40.0, "plasma_cannon": 45.0,
	"boost_arm": 30.0, "double_boost": 30.0, "pile_bunker": 30.0, "all_range": 80.0, "kikakon": 30.0, "ren_enhu": 30.0,
	"gohoukyaku": 30.0, "kingourun": 40.0, "gouraishyu": 40.0, "hugoshyutsu": 70.0, "jyuubakusatsu": 60.0, "breath": 30.0, "beam": 50.0, "exploder": 40.0, "lsword": 40.0, "hammer": 30.0, "bullet": 30.0, "spd": 40.0,
	"belt": 45.0, "gravity": 50.0, "barrier_break": 50.0, "retreat": 50.0,
}
const BELT_ROCKS := 6
const BELT_FRAMES := 600
const BELT_RADIUS := 28.0
## SPD: frame of the throw the victim is slammed on, and what it does.
const SPD_IMPACT := 88  # The cut-in's slam (its frame 88) at THROW_TIME.
## How many times slower than their art was timed for the throws' side-view cut-ins play.
const THROW_TIME := 1.0
const SPD_HIT := {"damage": 28, "push": 6.0, "type": "aggravated", "level": 4}
## The SPD's follow-ups (head-and-hands characters; a chain throw like King's): the thrower's first
## press from SPD_CHOOSE_FROM until the slam picks what comes straight after it:
##   Physical (X): the POUND hold, three punches to the face;
##   Guard (A): the SQUEEZE hold, a headlock squeezed three times;
##   Special (B): the toss, the way the stick points (8 ways).
## The victim's first press in the same window is their guess: the same button breaks it (they
## still take the slam, but land on their feet). Nothing pressed: he lets go, as before.
const SPD_CHOOSE_FROM := 30
## Whether the victim can guess (and break) the chain throw. Off for now: the victim's presses do
## nothing, so the chain goes on as long as the thrower keeps picking.
const CHAIN_GUESSING := false
## Whether the chain stops by itself when the next hit would knock them out. Off for testing: it
## goes on however low their health gets.
const CHAIN_KO_STOP := false
const SPD_CHOICES := {"physical": "pound", "guard": "squeeze", "special": "toss"}
## The holds: all HOLD_FRAMES long, hitting on HOLD_HIT_AT. During a hold (HOLD_CHOOSE_FROM until
## its last hit) the thrower picks again, the victim guesses again (HOLD_CHOICES):
##   Physical (X): the SLAM, lifted overhead and driven down in front;
##   Guard (A): the SUPLEX, arced back over his head into the ground behind him;
##   Special (B): the toss.
## A slam then takes the SPD's picks again (a hold or the toss), and so on: the chain goes round
## until the victim guesses one (BREAK), he tosses or picks nothing, or it would knock them out.
## Nothing picked in a hold: its last hit knocks them down and he lets go.
const HOLD_FRAMES := 72
const HOLD_HIT_AT := [20, 40, 60]
const HOLD_CHOOSE_FROM := 10
const HOLD_CHOICES := {"physical": "slam", "guard": "suplex_back", "special": "toss"}
## The chain's toss (state toss_aim): he picks them up (TOSS_PICKUP frames, a close-up), then
## holds them overhead back in the top-down view for TOSS_AIM frames while the stick aims it (8
## ways, grab_aim; an arrow shows it), then throws them that way (the throw plays top-down).
const TOSS_PICKUP := 20
const TOSS_AIM := 40
## The chain's own slams (state spd_slam): SLAM_FRAMES long (the same as a hold), landing on
## SLAM_IMPACT; the pick for after it is taken from SLAM_CHOOSE_FROM until then. After any of the
## chain's slams lands (this or the SPD's), CHAIN_SETTLE frames pass, them lying where they hit,
## before the next part starts (so the hit is seen).
## Gates-style missiles: how many, their speed, how hard they turn toward the target (radians a
## frame), damage and level.
## Keith's ice: Frigid Spine's icicles last SPINE_FRAMES; Frigid Prison freezes them if they're
## within PRISON_R of where it was cast PRISON_FREEZE_AT frames later (frozen: PRISON_HIT's stun);
## Frigid Shell lasts SHELL_FRAMES (or one hit).
const SPINE_FRAMES := 180
const PRISON_R := 40.0
const PRISON_FREEZE_AT := 20
const PRISON_HIT := {"damage": 6, "push": 0.0, "type": "bashing", "stun": 70, "level": 2}
const SHELL_FRAMES := 300
## Gates: his Boost Arm fist's hit opens the Pile Bunker's drag for BOOST_HIT_FRAMES; the drag
## takes PILE_PULL frames, then PILE_HIT impales them.
const BOOST_HIT_FRAMES := 60
const PILE_PULL := 12
const PILE_HIT := {"damage": 16, "push": 7.0, "type": "lethal", "level": 3}
## Genshin: Ren-enhu's flames (how many, how far round him, how long, their touch); Gohoukyaku's
## foot (lands FOOT_DELAY frames after, on where they were); Kingourun's wheels' time; Gouraishyu's
## stun, then its lightning LIGHTNING_AFTER frames later; Hugoshyutsu's counter window; the
## talisman's Additional Blow window and its blows (on BLOW_AT; the last knocks down).
const FLAME_COUNT := 6
const FLAME_RING := 110.0
const FLAME_R := 10.0
const FLAME_FRAMES := 360
const FLAME_HIT := {"damage": 3, "push": 2.0, "type": "bashing", "level": 1, "stun": 12}
const FOOT_DELAY := 16
const FOOT_R := 40.0
const FOOT_HIT := {"damage": 14, "push": 6.0, "type": "lethal", "level": 3}
const KINGOU_FRAMES := 180
const BEAD_STUN := 50
const LIGHTNING_AFTER := 20
const LIGHTNING_HIT := {"damage": 10, "push": 4.0, "type": "lethal", "level": 3}
const COUNTER_WINDOW := 24
const COUNTER_HIT := {"damage": 14, "push": 7.0, "type": "lethal", "level": 3}
const TALISMAN_WINDOW := 50
const BLOW_AT := [6, 16, 26, 36]
const BLOW_HIT := {"damage": 5, "type": "lethal"}
const BLOW_LAST := {"damage": 8, "push": 8.0, "type": "lethal", "level": 3}
const MISSILES := 1  # Gates's TOW Missile: one homing missile (H, 30%).
const MISSILE_SPEED := 4.0
const MISSILE_HOMING := 0.05
const MISSILE_DAMAGE := 4
const MISSILE_LEVEL := 2
const SLAM_FRAMES := 72
const SLAM_IMPACT := 48
const CHAIN_SETTLE := 24
## The Tackle for head-and-hands characters (like Marduk's tackle) starts a chain, two ways by how far
## out it connects (neither can be broken):
##   TACKLE_TAKEDOWN_FROM or more of its active frames in (further out): the TAKEDOWN, driven onto
##     their back; picks a hold (X pound / A squeeze) or the toss; nothing picked = the pound.
##   Before that (close): the LIFT, scooped up overhead; picks a slam (X SLAM / A SUPLEX) or the
##     toss; nothing picked = the SLAM.
## Both are chain slams (spd_slam, kind "takedown" / "lift") landing on their own frame (SLAM_LAND).
## After its active frames, the Tackle misses.
const TACKLE_TAKEDOWN_FROM := 5
## Where each of the chain's slams lands (frames into it).
const SLAM_LAND := {"slam": 48, "suplex": 48, "takedown": 44, "lift": 40,
	"powerslam": 50, "piledriver": 52, "gorilla": 92,
	"suplex_back": 84, "suplex_down": 78, "suplex_spin": 88}
const SLAM_CHOOSE_FROM := 6
const SLAM_HITS := {
	"slam": {"damage": 12, "push": 6.0, "type": "lethal", "level": 2},
	"suplex": {"damage": 12, "push": 6.0, "type": "lethal", "level": 2},
	"takedown": {"damage": 8, "push": 5.0, "type": "lethal", "level": 1},
	"lift": {"damage": 4, "push": 4.0, "type": "bashing", "level": 1},
	# Magmanamus's new slams (animations only for now: not on any button yet; see the cutaway
	# viewer). Damage is a first guess.
	"powerslam": {"damage": 14, "push": 5.0, "type": "lethal", "level": 2},
	# The suplex: lifted and held up a long moment (that might be cancelled later), then one of
	# three finishes: falling back with them, straight down in front, or turned round head first.
	"suplex_back": {"damage": 12, "push": 6.0, "type": "lethal", "level": 2},
	"suplex_down": {"damage": 12, "push": 5.0, "type": "lethal", "level": 2},
	"suplex_spin": {"damage": 14, "push": 6.0, "type": "lethal", "level": 2},
	"piledriver": {"damage": 16, "push": 4.0, "type": "aggravated", "level": 3},
	"gorilla": {"damage": 14, "push": 6.0, "type": "lethal", "level": 2},
}
const HOLD_HITS := {
	"pound": {"damage": 6, "push": 4.0, "type": "bashing", "level": 1},
	"squeeze": {"damage": 5, "push": 4.0, "type": "lethal", "level": 1},
	# Animation only for now (the cutaway viewer): face ground into the floor, left and right.
	"facerub": {"damage": 4, "push": 4.0, "type": "bashing", "level": 1},
	# Animation only for now: the head grabbed, lifted and slammed into the floor.
	"headslam": {"damage": 6, "push": 4.0, "type": "lethal", "level": 1},
}

var player := 0
var opp: Fighter
var pos := Vector2.ZERO
## Unit vector toward the opponent.
var dir := Vector2.UP
## Health is 100 minus three kinds of damage (World of Darkness style):
##   bashing    - heals back all the time, fast, even while being hit.
##   lethal     - heals only once all bashing is gone, and only while seething.
##   aggravated - permanent for the match.
## A hit's "type" picks which (bashing if it doesn't say). See BASHING_HEAL / LETHAL_HEAL.
var bashing := 0.0
var lethal := 0.0
var aggravated := 0.0
## Health left (0-100). Setting it clears all damage and leaves 100 - v as aggravated.
var hp: int:
	get:
		return maxi(0, ceili(100.0 - bashing - lethal - aggravated - 0.001))
	set(v):
		bashing = 0.0
		lethal = 0.0
		aggravated = clampf(100.0 - v, 0.0, 100.0)
## "idle", "walk", "hit", "down", or a move name.
var state := "idle"
var sf := 0
var has_hit := false
## Buildings this move has already hit (each once per move; main.gd).
var hit_buildings: Array = []
## The building he's holding (pummel / slam / tackle carry), or null. main.gd moves it.
var held_building = null
## While working on a building he faces it (not the opponent): the way to it when he grabbed it.
var hold_dir := Vector2.ZERO
## Being tossed: frames in the air (-1 = not), and which way. main.gd flies them; the thrower is
## already free.
var toss_t := -1
var toss_dir := Vector2.RIGHT
## Tossed by the chain throw (aimed in the top-down view): the flight stays top-down, no cutaway.
var toss_overhead := false
## Where the toss will end, for the cutaway (visual only): [distance flown, "wall" / "building" /
## "land"]. Set by main.gd's _start_toss.
var toss_preview: Array = []
var knock := Vector2.ZERO
var hurt_flash := 0
## The power gauge (see ENERGY_NAME).
var energy := ENERGY_START
## How long the current "hit" state lasts (the hit's "stun").
var stun_frames := HIT_FRAMES
var block_flash := 0
## Exploder: the spread picked while breathing in ("narrow", "normal", "wide").
var exploder_spread := "normal"
## Exploder: how many fireballs this one fires, frames spent holding the breath, and frames since
## the barrage started (-1 while still breathing in). main.gd fires shot n at exploder_t n * GAP.
var exploder_shots := EXPLODER_SHOTS
## Holding Ranged this frame (the fire charge lets go when it's released).
var ranged_down := false
var exploder_hold := 0
var exploder_t := -1
## Which side the current swing goes to: +1 the fighter's right, -1 its left.
var swing_side := 1.0
## Normal dash direction.
var dash_vec := Vector2.ZERO
## Circle dash: the half circle's centre, radius, the direction from the centre to the start,
## and the side it swings out to.
var circle_center := Vector2.ZERO
var circle_radius := 0.0
var circle_from := Vector2.ZERO
var circle_bulge := Vector2.ZERO
## The last MOTION_WINDOW frames of the stick, relative to the opponent: x = toward (+1) /
## away (-1), y = to your right (+1) / left (-1). For motion inputs.
var stick_history: Array[Vector2] = []
## Asteroid Belt: rocks left, frames left, and the orbit angle.
var belt_rocks := 0
var belt_time := 0
var belt_angle := 0.0
## Tackle: the charge direction, and while grinding the direction along the wall and
## the wall's inward normal.
var tackle_dir := Vector2.RIGHT
## How fast the Tackle is moving (it keeps the dash's speed, easing off).
var tackle_speed := 0.0
## Pummel: hits landed so far.
var pummel_hits := 0
## Kaiju Beam: whether it has hit the opponent yet (only the first hit has hitstop: level 3,
## then 0).
var beam_landed := false
## Kaiju Beam: frames it has been kept going past its normal length (Ranged held).
var beam_extra := 0
## Kaiju Beam: the way it points (starts at the opponent; the stick swings it at BEAM_TURN) and
## how long it is this frame (main.gd sets it: to the wall, or to whatever it hits first).
## Length 0 = not out.
var beam_dir := Vector2.RIGHT
## Exploder and fire barrage: the way the fireballs go. Follows the opponent until they start
## coming out, then left / right on the stick turns it (BEAM_TURN a frame).
var aim_dir := Vector2.RIGHT
var beam_len := 0.0
var grind_dir := Vector2.RIGHT
var wall_normal := Vector2.LEFT
## The grab's throw direction (one of 8, on screen). Set when the grab lands, then the stick
## re-aims it while GRAB_AIM_FRAMES last.
var grab_aim := Vector2.DOWN
## Guard held last frame, to spot the frame it's pressed (for the motion guards).
var guard_was := false
## Special is held this frame (Gravity Bullet places on release).
var special_down := false
## This frame's new press ("" if none), for moves that main.gd changes on a press.
var pressed_now := ""
## Holding Dash this frame (the Tackle keeps shoving while it's held).
var dash_down := false
## This frame's stick (world directions), for the Special button's direction.
var last_stick := Vector2.ZERO
## The current string started with a weak hit (L, S, S needs it).
var string_from_weak := false
## The last button pressed during an attack, and how many frames ago (see INPUT_BUFFER).
var buffered_press := ""
## A press was made during the current move (hitstop included): it comes out when the move ends.
var pressed_in_move := false
var buffer_age := 0
## The stick when the buffered press was made (the Special button's direction).
var buffered_stick := Vector2.ZERO
## Shows lunges, trails and flashes (F4 turns them off to compare).
var juice := true

var _sprite: Sprite2D
## Head-and-hands characters: whether to draw them this frame, and where each hand is (local,
## eased toward where the move wants it).
var _parts_visible := true
var _hand_l := Vector2(4, -14)
## Head-and-hands characters' swipes: how far through the sweep the hand is (0 to 1 over the
## active frames, -1 when not sweeping), its way of travel (+1 / -1), and which hand (0 left, 1
## right). Set by _hand_targets, used to draw it.
var _swing_t := -1.0
## The punch swipe (arc_swipe): its direction off his facing (radians, + = his right; one of 8).
var swipe_angle := 0.0
## Keith: the Frigid Shell's frames left (0 = none); frozen by Frigid Prison (frames left, for the
## ice drawn over them); whether the orbiting belt is Frigid Spine's icicles.
var ice_shell := 0
## Gates: frames since his Boost Arm fist hit (counting down; 0 = no), and whether the Pile Bunker is
## dragging them in.
var boost_hit := 0
var pile_pull := false
## Genshin: Ren-enhu's flames still up (frames left); the talisman's hit (frames left to start the
## Additional Blow); the orbiting belt is Kingourun's wheels.
var flames_t := 0
var beam_tier := 0  # A beam clash's level (0 light .. 3 finisher): the beam's colours.
var last_part_hit := ""  # The body part a clash's winning hit landed on (for part damage, later).
var talisman_hit := 0
var belt_wheel := false
var frozen := 0
var belt_ice := false
## SPD chain throw: the thrower's pick ("physical" / "guard" / "special", "" = none yet), the stick
## when they picked (the toss's way), the victim's guess, how it went ("break" when the victim
## guessed it), and the hold being done ("pound" / "squeeze").
var spd_choice := ""
var spd_toss_dir := Vector2.ZERO
var spd_guess := ""
var spd_result := ""
var hold_kind := ""
## The chain's slam being done ("slam" / "suplex"), and how many parts of the chain so far (the
## SPD is 1).
var slam_kind := ""
## The chain's next part, picked and waiting while the slam settles (CHAIN_SETTLE).
var chain_next := ""
var chain_n := 0
var _swing_way := 1.0
var _swing_hand := 1
## Head-and-hands characters: the way the head looks (the facing, but turned to a side or back
## punch while it's out), eased like the facing.
var _head_angle := 0.0
## Head-and-hands heads: one front-on head turned to the facing (true), or the nearest of the 8
## drawn facings (false).
const ROTATE_HEAD := true
var _hand_r := Vector2(4, 14)
## Which kaiju this is (its sprite sheet and pose map; see skins.gd).
var skin: Dictionary = Skins.LIST[0]:
	set(v):
		skin = v
		if _sprite:
			_sprite.texture = skin["sheet"]
var _vis_angle := 0.0
## Recent [position, angle, pose] while dashing, drawn as afterimages.
var _ghosts: Array = []


func _ready() -> void:
	_sprite = Sprite2D.new()
	_sprite.texture = skin["sheet"]
	_sprite.region_enabled = true
	_sprite.centered = false
	add_child(_sprite)


## Walking: the part of the stick toward / away from the opponent and the part sideways each
## get their own speed.
func _walk_velocity(v: Vector2) -> Vector2:
	var right := Vector2(-dir.y, dir.x)
	var t := v.dot(dir)
	var side := v.dot(right)
	return dir * t * (walk_toward if t > 0.0 else walk_away) + right * side * walk_side


func set_state(s: String) -> void:
	energy = maxf(energy - COSTS.get(s, 0.0), 0.0)
	state = s
	sf = 0
	hit_buildings = []
	pressed_in_move = false
	if s != "held":
		toss_t = -1
	has_hit = false
	if s == "beam":
		beam_landed = false
		beam_extra = 0
		beam_tier = 0
		beam_dir = dir
		beam_len = 0.0
	if s == "tackle":
		tackle_dir = dir  # At the opponent unless a straight dash sets its own way.
		tackle_speed = TACKLE_SPEED
	if s in ["spd_throw", "spd_hold", "spd_slam"]:
		# Each part of the chain: a new pick, and a new guess.
		spd_choice = ""
		spd_toss_dir = Vector2.ZERO
		opp.spd_guess = ""
		chain_n = 1 if s == "spd_throw" else chain_n + 1
	if s == "spd_throw":
		spd_result = ""
		chain_next = ""
	if s == "pummel":
		pummel_hits = 0
	if s == "fire_charge":
		exploder_shots = 1
		exploder_hold = 0
		exploder_spread = "normal"
		stick_history.clear()  # So a circle made before pressing doesn't count as the 360.
	if s == "fire_barrage":
		exploder_t = -1
	if s in ["exploder", "fire_barrage"]:
		aim_dir = dir
	if s == "exploder":
		exploder_shots = EXPLODER_SHOTS
		exploder_hold = 0
		exploder_t = -1
	string_from_weak = false
	buffered_press = ""
	buffer_age = 0


## pressed: "physical", "ranged", "dash" (both together), a move name (the CPU picks moves
## directly), or "". guard: the guard button is held. dash_held: the dash is still held.
func tick(move: Vector2, pressed: String, guard: bool, dash_held: bool, relative: bool, special_held := false,
		ranged_held := false) -> void:
	ranged_down = ranged_held
	pressed_now = pressed
	dash_down = dash_held
	special_down = special_held
	_heal()
	# Facing the opponent, except while charging fire (he can't turn until he lets go).
	if state != "fire_charge":
		dir = (opp.pos - pos).normalized() if opp.pos != pos else dir
	var right := Vector2(-dir.y, dir.x)
	knock *= 0.85
	pos += knock
	var v := dir * -move.y + right * move.x if relative else move
	if v.length() > 1.0:
		v = v.normalized()
	last_stick = v
	_record(v)
	if belt_time > 0:
		belt_time -= 1
		belt_angle = wrapf(belt_angle + 0.09, 0.0, TAU)
		if belt_time == 0:
			belt_rocks = 0
	var guard_pressed := guard and not guard_was
	guard_was = guard
	ice_shell = maxi(ice_shell - 1, 0)
	boost_hit = maxi(boost_hit - 1, 0)
	flames_t = maxi(flames_t - 1, 0)
	talisman_hit = maxi(talisman_hit - 1, 0)
	frozen = maxi(frozen - 1, 0)
	# The SPD chain throw: the first Physical / Guard / Special in the window is the thrower's
	# pick, or the victim's guess.
	var chain := "physical" if pressed in ["physical", "grab"] else "special" if pressed == "special" \
		else "guard" if guard_pressed else ""
	if chain != "":
		if spd_choice == "" and chain_window():
			spd_choice = chain
			spd_toss_dir = v
		elif CHAIN_GUESSING and state == "held" and spd_guess == "" and opp.chain_window():
			spd_guess = chain
	match state:
		"idle":
			energy += ENERGY_REGEN_IDLE
		"walk":
			energy += ENERGY_REGEN_WALK
		"guard":
			energy += ENERGY_REGEN_GUARD
		"seethe":
			energy += ENERGY_SEETHE
		"barrier":
			if block_flash == 0:
				energy -= ENERGY_BARRIER_DRAIN
	energy = clampf(energy, 0.0, energy_cap())
	# Charging (the fire charge, or the Exploder's breath before its first fireball): Guard cancels
	# it straight into a block. Nothing comes out, and what it has drained stays spent.
	if guard and (state == "fire_charge" or (state == "exploder" and exploder_t < 0)):
		set_state("guard")
	match state:
		"held":
			pass  # Being thrown; main.gd moves us and the throw's impact ends it.
		"idle", "walk", "guard", "barrier", "retreat", "seethe":
			if state == "retreat" and sf >= RETREAT_FRAMES:
				state = "barrier"  # The gold flash fades into a plain barrier.
			# Nothing pressed, stick in the middle: standing still long enough starts seething,
			# and anything at all ends it (and still happens this frame).
			var quiet := pressed == "" and v == Vector2.ZERO and not guard and not dash_held and not special_down
			var full := energy >= energy_cap()
			if state == "seethe" and (not quiet or full):
				set_state("idle")  # Any input, or the gauge is full: stop seething.
			if pressed == "dash":
				_start_dash(v)
			elif pressed != "":
				set_state(_resolve(pressed, v))
			elif guard:
				# 360 on the press, or spinning the stick while guarding: barrier guard.
				if state == "barrier" and energy <= 0.0:
					set_state("guard")  # Out of gauge: the barrier drops.
				elif not state in ["barrier", "retreat"] and energy > 0.0 and _full_circle():
					stick_history.clear()
					set_state("barrier")
				elif state in ["idle", "walk"]:
					set_state("guard")
			elif state in ["guard", "barrier", "retreat"]:
				set_state("idle")
			else:
				pos += _walk_velocity(v)
				var walking := v != Vector2.ZERO
				if walking != (state == "walk"):
					set_state("walk" if walking else "idle")
				elif state == "idle" and quiet and not full and sf >= SEETHE_DELAY:
					set_state("seethe")
		"dash_normal", "dash_homing", "dash_circle":
			var d: Dictionary = DASHES[state]
			var done := false
			var slam := false
			match state:
				"dash_normal":
					# Fast at first, easing off towards the end.
					pos += dash_vec * d["speed"] * (1.0 - 0.6 * sf / float(d["frames"]))
					done = sf >= d["frames"]
				"dash_homing":
					# Charging up (standing still) for its startup, then off.
					if sf >= d["startup"]:
						var contact := PUSH_R * 2 + 1.0
						var gap := pos.distance_to(opp.pos) - contact
						pos += dir * clampf(gap, 0.0, d["speed"])
						var released: bool = not dash_held and sf >= d["startup"] + d["min_frames"]
						slam = gap <= 0.0  # Reached them: it slams into them (dash_slam).
						done = slam or released or sf >= d["max_frames"]
				"dash_circle":
					# Along the half circle: angle 0 at the start, PI at the end, eased in and out.
					var t := 0.5 - 0.5 * cos(PI * minf(1.0, (sf + 1) / float(d["frames"])))
					var ang := PI * t
					pos = circle_center + (circle_from * cos(ang) + circle_bulge * sin(ang)) * circle_radius
					done = sf + 1 >= d["frames"]
			if pressed == "special" and state == "dash_normal" and can_afford("tackle"):
				# Tackle: Special during a straight dash. Straight into the charge, the dash's way,
				# at the speed the dash had (no extra push), easing off the way the dash does.
				var speed: float = d["speed"] * (1.0 - 0.6 * sf / float(d["frames"]))
				set_state("tackle")
				tackle_dir = dash_vec
				tackle_speed = speed
				sf = TACKLE_WINDUP - 1  # (+1 at the end of this tick.)
			elif done and slam:
				set_state("dash_slam")
			elif done:
				set_state("idle")
			else:
				# Attacks out of a dash: a press a little before the cancel point is remembered
				# (INPUT_BUFFER frames), and Ranged always gives the up-close normal, never a shot.
				if pressed != "" and pressed != "dash":
					buffered_press = pressed
					buffer_age = 0
				else:
					buffer_age += 1
				if sf >= d["cancel_from"] and buffered_press != "" and buffer_age <= INPUT_BUFFER:
					set_state(_resolve(buffered_press, v, true))
		"hit":
			if guard_pressed and can_afford("retreat") and _back_forward(MOTION_WINDOW):
				# Retreat barrier: out of the hit stun into a gold barrier.
				stick_history.clear()
				knock = Vector2.ZERO
				set_state("retreat")
			elif sf >= stun_frames:
				set_state("idle")
		"down":
			if sf >= DOWN_FRAMES:
				set_state("idle")
		_:
			var m: Dictionary = MOVES[state]
			if state == "fire_charge":
				if dash_held and v != Vector2.ZERO:
					# Holding Dash while charging: the stick turns him (the shot goes where he ends
					# up facing). Dash doesn't dash out of the charge.
					dir = dir.rotated(clampf(angle_difference(dir.angle(), v.angle()), -BEAM_TURN, BEAM_TURN))
				_fire_charge(pressed)
				if state == "beam":
					pressed = ""  # (The B that started the beam is used up: not buffered.)
			if state in ["exploder", "fire_charge"] and phase() == "s" and not (state == "fire_charge" and dash_held):
				# Breathing in: forward tightens the spread, back widens it, letting go keeps it.
				var t := v.dot(dir)
				if t > 0.5:
					exploder_spread = "narrow"
				elif t < -0.5:
					exploder_spread = "wide"
			if state == "grab_throw" and sf < GRAB_AIM_FRAMES and pressed in ["physical", "grab"]:
				set_state("pummel")  # Physical while aiming: pummel them instead of the toss.
				return
			if state == "grab_throw" and sf < GRAB_AIM_FRAMES and v != Vector2.ZERO:
				grab_aim = snap8(v)  # The throw goes the way the stick points (8 ways).
			if state == "toss_aim" and v != Vector2.ZERO:
				grab_aim = snap8(v)
			if state in ["exploder", "fire_barrage"]:
				if exploder_t < 0:
					aim_dir = dir  # Still breathing in: he faces the opponent.
				else:
					# Fireballs coming out: pushing left / right (relative to where he's aiming)
					# turns him that way. Forward and back don't, so holding back for a wide
					# spread doesn't spin him round.
					var side := v.dot(Vector2(-aim_dir.y, aim_dir.x))
					if absf(side) > 0.3:
						aim_dir = aim_dir.rotated(signf(side) * BEAM_TURN)
			if BEAM_CAN_TURN and state == "beam" and phase() == "a" and sf >= BEAM_STARTUP + BEAM_LOCK and v != Vector2.ZERO:
				# Aiming: the beam swings round (very slowly) toward where the stick points.
				var turn := clampf(angle_difference(beam_dir.angle(), v.angle()), -BEAM_TURN_SLOW, BEAM_TURN_SLOW)
				beam_dir = beam_dir.rotated(turn)
			if state == "tackle":
				# Charges straight (tackle_dir, set on starting); it doesn't steer.
				if phase() == "a":
					pos += tackle_dir * tackle_speed
					var ease: float = DASHES["dash_normal"]["speed"] * 0.6 / float(DASHES["dash_normal"]["frames"])
					tackle_speed = maxf(tackle_speed - ease, 0.0)
			elif phase() == "a" and juice:
				pos += dir * float(m["lunge"])
			# Input buffer: a press made a little before the move allows it is remembered for
			# INPUT_BUFFER frames, so strings and cancels don't need frame-perfect timing.
			if pressed != "":
				buffered_press = "ranged" if pressed == "ranged_all" else pressed
				buffered_stick = v
				buffer_age = 0
				pressed_in_move = true
			else:
				buffer_age += 1
			var button := buffered_press if buffer_age <= INPUT_BUFFER else ""
			var cancel := _motion_special(button, buffered_stick) if m.get("special_cancel", false) and sf >= m.get("cancel_from", m.get("chain_from", 0)) else ""
			var follow: String = m.get("chain", {}).get(button, "") if sf >= m.get("chain_from", 999) else ""
			# L, S, S only: the strong finish needs the string to have started with a weak hit.
			if follow == "strong_finish" and not string_from_weak:
				follow = ""
			if cancel != "":
				set_state(cancel)  # Strong attack cancelled into a special.
			elif follow != "":
				var from_weak := state in ["jab", "bite", "rake", "dash_slam"] or string_from_weak
				set_state(follow)
				string_from_weak = from_weak
			elif sf >= total_frames():
				if m.has("next"):
					# Carries on into the next hit, keeping the string and any buffered press.
					var keep := string_from_weak
					var keep_press := buffered_press
					var keep_age := buffer_age
					var keep_in_move := pressed_in_move
					set_state(m["next"])
					string_from_weak = keep
					buffered_press = keep_press
					buffer_age = keep_age
					pressed_in_move = keep_in_move
				else:
					# The move's over. Whatever was pressed during it (hitstop and recovery
					# included) comes out now, with the stick as it is now (or as it was then).
					var queued := buffered_press if pressed_in_move else ""
					var stick := v if v != Vector2.ZERO else buffered_stick
					set_state("idle")
					buffered_press = ""
					if queued == "dash":
						_start_dash(stick)
					elif queued != "":
						set_state(_resolve(queued, stick))
	sf += 1
	# The beam drains while it's firing with Ranged held (from its first frame out): the gauge,
	# then his health. Held past its last active frame, it keeps going (sf held back).
	if state == "beam" and sf > BEAM_STARTUP and ranged_down and (energy > 0.0 or hp > 1):
		if sf == BEAM_STARTUP + int(MOVES["beam"]["frames"][1][2]):
			sf -= 1
			beam_extra += 1
		if energy > 0.0:
			energy = maxf(energy - BEAM_SUSTAIN_DRAIN, 0.0)
		elif (sf + beam_extra) % BEAM_SUSTAIN_HP_EVERY == 0:
			hurt(1.0, "lethal")  # Out of gauge: it burns his own health.
	if state in ["exploder", "fire_barrage"]:
		_exploder_timing()
	hurt_flash = maxi(hurt_flash - 1, 0)
	block_flash = maxi(block_flash - 1, 0)


## Which move a button press starts. Motion specials come first (see the Gudeath notes).
## Physical otherwise depends on the direction held, relative to the opponent:
## nothing -> jab (press again for the bite), toward -> overhead claw (long reach),
## sideways -> tail swipe, away -> tail spin (hits all round).
## Ranged otherwise: fires a belt rock if the Asteroid Belt is up, else the fire breath.
## "ranged_all" (Guard + Ranged): fires every belt rock.
## melee_only: out of a dash, Ranged gives the up-close normals at any distance (strong attack, or
## Barrier Break with toward held when close enough), never a projectile.
func _resolve(pressed: String, v: Vector2, melee_only := false) -> String:
	var special := _motion_special(pressed)
	if special != "":
		return special
	if pressed == "special":
		return "idle"  # Not enough gauge for it.
	var close := melee_only or pos.distance_to(opp.pos) < STRONG_RANGE
	var toward_held := v != Vector2.ZERO and v.dot(dir) > 0.5
	var shot := "bullet" if can_afford("bullet") else "weak_shot"
	match pressed:
		"ranged_all":
			if melee_only:
				return "strong"
			return "toss_all" if belt_rocks > 0 else "strong" if close else shot
		"ranged":
			# Up close Ranged is the strong melee attack (Psychic Force's proximity normals),
			# and toward + Ranged up close is Barrier Break (PF's forward + Strong).
			if close:
				if toward_held and pos.distance_to(opp.pos) < BARRIER_BREAK_RANGE and can_afford("barrier_break"):
					return "barrier_break"
				return "strong"
			if belt_rocks > 0:
				return "toss"
			if skin.get("keith", false):
				return "frigid_lance" if can_afford("frigid_lance") else shot
			if skin.get("genshin", false):
				return "kikakon" if can_afford("kikakon") else shot
			if skin.get("missiles", false):
				return "missiles" if can_afford("missiles") else shot
			return "fire_charge" if skin.get("fire_charge", false) else shot
		"physical":
			if v == Vector2.ZERO:
				return "jab"
			var toward := v.dot(dir)
			var side := v.dot(Vector2(-dir.y, dir.x))
			var punches: bool = skin.get("punches", false)
			if skin.get("swipes8", false):
				# The nearest of 8 ways to the stick, round from where he faces.
				swipe_angle = snappedf(wrapf(v.angle() - dir.angle(), -PI, PI), PI / 4.0)
				return "arc_swipe"
			if absf(side) > absf(toward):
				swing_side = signf(side)  # The side you pushed.
				return "punch_side" if punches else "swipe"
			if punches:
				return "punch_fwd" if toward > 0 else "punch_back"
			# (The tail spin is off Physical for now: it'll move to Special.)
			if toward > 0:
				return "swipe_front" if skin.get("fire_charge", false) else "claw"
			return "swipe_back"
	# The CPU names moves directly; it can't use what it can't afford either.
	if not can_afford(pressed):
		return "idle"
	return pressed


## The motion special a button press makes, or "" (clears the stick history when it fires,
## so the same motion doesn't fire twice).
func _motion_special(pressed: String, stick := Vector2(INF, INF)) -> String:
	if skin.get("keith", false):
		var ice := _keith_special(pressed)
		if ice != "" and can_afford(ice):
			stick_history.clear()
			return ice
	if skin.get("genshin", false):
		var gk := _genshin_special(pressed)
		if gk != "" and can_afford(gk):
			stick_history.clear()
			return gk
	if skin.get("gates", false):
		var g := _gates_special(pressed)
		if g != "" and can_afford(g):
			stick_history.clear()
			return g
	var special := ""
	match pressed:
		"physical":
			if _full_circle():
				special = "spd"
		"ranged", "ranged_all":
			# (Momo and Skull Head get the beam from their fire charge instead.)
			if _back_forward(MOTION_WINDOW) and not skin.get("fire_charge", false):
				special = "beam"
		"special":
			if _full_circle():
				special = "belt"
			else:
				special = _button_special(last_stick if stick.x == INF else stick)
	if special != "" and not can_afford(special):
		special = ""  # Not enough gauge: the plain button press happens instead.
	if special != "":
		stick_history.clear()
	return special


## Genshin's motion specials (a 360 still gives the SPD).
func _genshin_special(pressed: String) -> String:
	if pressed in ["ranged", "ranged_all"] and talisman_hit > 0:
		return "additional_blow"  # The talisman hit: Ranged follows it up.
	if _full_circle():
		return ""
	match pressed:
		"grab":
			# Guard + Physical, from a guard: the counter.
			if _half_circle():
				return "hugoshyutsu"
		"physical":
			if _half_circle():
				return "gouraishyu"
			if flames_t > 0 and _forward_forward():
				return "gohoukyaku"
			if _back_forward(MOTION_WINDOW):
				return "ren_enhu"
		"ranged", "ranged_all":
			if _back_forward_forward():
				return "jyuubakusatsu"
			if _back_forward(MOTION_WINDOW):
				return "kingourun"
	return ""


## Gates's motion specials (a 360 still gives the SPD). During his Boost Arm the half circle gives
## its follow-ups instead.
func _gates_special(pressed: String) -> String:
	if _full_circle():
		return ""
	var after_boost := state == "boost_arm"
	match pressed:
		"physical":
			if _half_circle():
				return "double_boost" if after_boost else "plasma_cannon"
			if _back_forward(MOTION_WINDOW):
				return "stun_spark"
			if _forward_forward():
				return "g_cracker"
		"ranged", "ranged_all":
			# (During the Boost Arm the half circle comes first: its follow-up.)
			if after_boost and _half_circle():
				return "pile_bunker"
			if _back_forward_forward():
				return "all_range"
			if _half_circle():
				return "boost_arm"
	return ""


## Keith's motion specials (a 360 still gives the SPD: checked first, left to the rest).
func _keith_special(pressed: String) -> String:
	if _full_circle():
		return ""
	match pressed:
		"physical":
			if _back_forward_forward():
				return "frigid_shell"
			if _half_circle():
				return "frigid_prison"
			if _back_forward(MOTION_WINDOW):
				return "frigid_spear"
		"ranged", "ranged_all":
			if _back_forward_forward():
				return "blizzard_tooth"
			if _back_forward(MOTION_WINDOW):
				return "frigid_spine"
	return ""


## The special the Special button makes with this direction held (relative to the opponent).
func _button_special(v: Vector2) -> String:
	if v == Vector2.ZERO:
		if skin.get("fire_charge", false):
			# Momo and Skull Head: the tail spin (no Exploder), but not out of a dash.
			return "" if is_dashing() else "spin"
		exploder_spread = "normal"
		return "exploder"
	var toward := v.dot(dir)
	var side := v.dot(Vector2(-dir.y, dir.x))
	if absf(side) > absf(toward):
		return "gravity"
	return "hammer" if toward > 0 else "lsword"


## The nearest of the 8 directions (every 45 degrees) to v. Exact values, so it's the same on
## every machine.
static func snap8(v: Vector2) -> Vector2:
	var octant := int(round(v.angle() / (PI / 4.0))) % 8
	const DIRS := [Vector2(1, 0), Vector2(0.70710678, 0.70710678), Vector2(0, 1), Vector2(-0.70710678, 0.70710678),
		Vector2(-1, 0), Vector2(-0.70710678, -0.70710678), Vector2(0, -1), Vector2(0.70710678, -0.70710678)]
	return DIRS[(octant + 8) % 8]


func can_afford(move: String) -> bool:
	return energy >= COSTS.get(move, 0.0)


## The gauge's ceiling: 100, plus the health lost (up to 200).
## Grows with lasting damage (lethal and aggravated), not bashing, which comes and goes.
func energy_cap() -> float:
	return 100.0 + clampf(lethal + aggravated, 0.0, 100.0)


## Takes damage of one type ("bashing", "lethal" or "aggravated"); health can't go below 0.
func hurt(amount: float, type := "bashing") -> void:
	amount = minf(amount, 100.0 - bashing - lethal - aggravated)
	match type:
		"aggravated":
			aggravated += amount
		"lethal":
			lethal += amount
		_:
			bashing += amount


func _heal() -> void:
	bashing = maxf(bashing - BASHING_HEAL, 0.0)
	if bashing == 0.0 and state == "seethe":
		lethal = maxf(lethal - LETHAL_HEAL, 0.0)


## The homing dash is moving (past its standing startup): what blows through things.
func homing_moving() -> bool:
	return state == "dash_homing" and sf >= int(DASHES["dash_homing"]["startup"])


## Picks the dash: back-forward motion -> circle, nothing held -> homing, else straight.
func _start_dash(v: Vector2) -> void:
	# (The gold circle dash has no input for now: it's being reworked, probably onto Dash plus
	# another button. _start_circle_dash is kept for that.)
	if v == Vector2.ZERO:
		set_state("dash_homing")
	else:
		dash_vec = v.normalized()
		set_state("dash_normal")


## The gold circle dash: a half circle whose diameter runs from here toward the opponent, bulging
## out to the side the stick leans. Not reachable right now (see _start_dash).
func _start_circle_dash(v: Vector2) -> void:
	var right := Vector2(-dir.y, dir.x)
	var d: Dictionary = DASHES["dash_circle"]
	var contact := PUSH_R * 2 + 1.0
	circle_radius = clampf(pos.distance_to(opp.pos) - contact, d["min_diameter"], d["max_diameter"]) / 2.0
	circle_center = pos + dir * circle_radius
	circle_from = -dir
	var side := v.dot(right)
	circle_bulge = right * (-1.0 if side < -0.3 else 1.0)
	stick_history.clear()
	set_state("dash_circle")


## Back then forward (46, relative to the opponent) within the last `window` frames, still
## forward in the last few frames.
func _back_forward(window: int) -> bool:
	var first := maxi(0, stick_history.size() - window)
	var i := _recent_forward()
	if i < 0:
		return false
	while i >= first:
		if stick_history[i].x < -0.5:
			return true
		i -= 1
	return false


## 466: back, forward, let go of forward (or anything not forward), forward again.
func _back_forward_forward() -> bool:
	var i := _recent_forward()
	if i < 0:
		return false
	while i >= 0 and stick_history[i].x > 0.5:  # The second forward.
		i -= 1
	var gap := false
	while i >= 0 and stick_history[i].x <= 0.5:  # The gap between the two.
		gap = true
		i -= 1
	if not gap or i < 0:
		return false
	while i >= 0 and stick_history[i].x > 0.5:  # The first forward.
		i -= 1
	while i >= 0:
		if stick_history[i].x < -0.5:  # Back, before all that.
			return true
		i -= 1
	return false


## Half circle (PF's 426, any way round): back, then a side, then forward.
func _half_circle() -> bool:
	var i := _recent_forward()
	if i < 0:
		return false
	var side := false
	while i >= 0:
		var s := stick_history[i]
		if absf(s.y) > 0.5 and s.x <= 0.5:
			side = true
		elif s.x < -0.5 and side:
			return true
		i -= 1
	return false


## 66: forward, let go of forward, forward again.
func _forward_forward() -> bool:
	var i := _recent_forward()
	if i < 0:
		return false
	while i >= 0 and stick_history[i].x > 0.5:  # The second forward.
		i -= 1
	var gap := false
	while i >= 0 and stick_history[i].x <= 0.5:  # The gap between the two.
		gap = true
		i -= 1
	return gap and i >= 0  # i is now on the first forward.


## A full circle: toward, away, and both sides all touched within the motion window
## (diagonals count for both of their directions, so it's forgiving).
## Adds the stick to the motion history (relative to the opponent).
func _record(v: Vector2) -> void:
	stick_history.append(Vector2(v.dot(dir), v.dot(Vector2(-dir.y, dir.x))))
	if stick_history.size() > MOTION_WINDOW:
		stick_history.pop_front()


## During hitstop (the game frozen, no tick): the stick still goes into the motion history, so a
## 360 or back-forward rolled through the freeze counts (e.g. the strong attack into the SPD).
func record_stick(move: Vector2, relative: bool) -> void:
	var v := dir * -move.y + Vector2(-dir.y, dir.x) * move.x if relative else move
	_record(v.normalized() if v.length() > 1.0 else v)


func _full_circle() -> bool:
	var seen := 0
	for s in stick_history:
		if s.x > 0.5: seen |= 1
		if s.x < -0.5: seen |= 2
		if s.y > 0.5: seen |= 4
		if s.y < -0.5: seen |= 8
	return seen == 15


## Index of a forward entry in the last few frames (the buttons can register a few frames
## after the stick), or -1.
func _recent_forward() -> int:
	var i := stick_history.size() - 1
	while i >= 0 and i >= stick_history.size() - 6:
		if stick_history[i].x > 0.5:
			return i
		i -= 1
	return -1


## World positions of the belt rocks.
func belt_positions() -> Array[Vector2]:
	var out: Array[Vector2] = []
	for i in belt_rocks:
		out.append(pos + Vector2.from_angle(belt_angle + TAU * i / BELT_ROCKS) * BELT_RADIUS)
	return out


func is_dashing() -> bool:
	return DASHES.has(state)


## A move's frames ([row, col, dur, phase] entries): its own timing for this character if the
## skin has one ("frames": {move: [...]}), else MOVES'.
func frames_of(move: String) -> Array:
	var own: Dictionary = skin.get("frames", {})
	return own[move] if own.has(move) else MOVES[move]["frames"]


func total_frames() -> int:
	var t := 0
	for f in frames_of(state):
		t += f[2]
	return t


## The current move's frame entry ([row, col, dur, phase]), or [] outside moves.
func _move_frame() -> Array:
	if not MOVES.has(state):
		return []
	var t := 0
	var frames := frames_of(state)
	for f in frames:
		t += f[2]
		if sf < t:
			return f
	return frames[-1]


## The frame (sf) the current move's first `ph` phase starts on.
func phase_start(ph: String) -> int:
	var t := 0
	for e in frames_of(state):
		if e[3] == ph:
			return t
		t += e[2]
	return t


func phase() -> String:
	var f := _move_frame()
	return f[3] if not f.is_empty() else ""


## World-space hit circle [centre, radius] while active and not yet hit, else [].
func hit_circle() -> Array:
	if phase() != "a" or has_hit or not MOVES[state].has("hit"):
		return []
	var h: Dictionary = MOVES[state]["hit"]
	# Out in front: the way he faces the opponent, or for the Tackle, the way it charges.
	var ahead := tackle_dir if state == "tackle" else dir
	var right := Vector2(-ahead.y, ahead.x)
	var side: float = h["side"] * (swing_side if MOVES[state].get("mirror", false) else 1.0)
	return [pos + ahead * h["fwd"] + right * side, h["r"]]


## What this part of the chain's picks lead to (button -> next part): a hold's and the LIFT's
## lead to slams (HOLD_CHOICES), every other slam's to holds (SPD_CHOICES).
func chain_choices() -> Dictionary:
	if state == "spd_hold" or (state == "spd_slam" and slam_kind == "lift"):
		return HOLD_CHOICES
	return SPD_CHOICES


## The frame the chain slam being done lands on.
func slam_land() -> int:
	if slam_kind.begins_with("m_"):
		return ThrowAnims.length(slam_kind)  # A keyframed close-up throw: lands on its last frame.
	return int(SLAM_LAND.get(slam_kind, SLAM_IMPACT))


## Whether this fighter's chain throw is taking its next pick (and the victim's guess) right now.
func chain_window() -> bool:
	match state:
		"spd_throw":
			return skin.has("parts") and sf >= SPD_CHOOSE_FROM and sf < SPD_IMPACT
		"spd_slam":
			return sf >= SLAM_CHOOSE_FROM and sf < slam_land()
		"spd_hold":
			return sf >= HOLD_CHOOSE_FROM and sf < HOLD_HIT_AT[-1]
	return false


## The punch swipe's sweep: [from, to, way] (angles off his facing; way +1 sweeps toward his
## right... -1 toward his left). Side and diagonal swipes sweep outward from in front of him; the
## front one from his right across to his left; the back one from his right round behind him.
func sweep() -> Array:
	var a := swipe_angle
	var way := -1.0 if absf(a) < 0.1 else 1.0 if absf(a) > PI - 0.1 else signf(a)
	var half: float = MOVES["arc_swipe"]["hit"]["arc"][2]
	return [a - way * half, a + way * half, way]


## How far through its active frames the move is (0 to 1).
func sweep_progress() -> float:
	var active := 0
	for e in frames_of(state):
		if e[3] == "a":
			active += e[2]
	return clampf(float(sf - _first_active() + 1) / maxf(active, 1), 0.0, 1.0)


## Every hit circle of the move right now: one, or for a punch swipe a row of them along the curved
## band it has swept so far (from where it started to where the hand is).
func hit_circles() -> Array:
	var c := hit_circle()
	if c.is_empty():
		return []
	if MOVES[state]["hit"].has("cone"):
		return cone_circles()
	if not MOVES[state]["hit"].has("arc"):
		return [c]
	var arc: Array = MOVES[state]["hit"]["arc"]
	var sw := sweep()
	var now := lerpf(sw[0], sw[1], sweep_progress())
	var steps := maxi(1, int(ceil(absf(now - sw[0]) / 0.3)))
	var out := []
	for i in steps + 1:
		var ang := dir.angle() + lerpf(sw[0], now, float(i) / steps)
		out.append([pos + Vector2.from_angle(ang) * arc[0], arc[1]])
	return out


## A fanning hit (Gates's Stun Spark): a cone out in front, [reach, half angle], filled with
## circles; it spreads out to its full reach over its first 6 active frames.
func cone_circles() -> Array:
	var cone: Array = MOVES[state]["hit"]["cone"]
	var reach: float = cone[0] * clampf(float(sf - phase_start("a") + 1) / 6.0, 0.25, 1.0)
	var half: float = cone[1]
	var out := []
	var d := 24.0
	while d <= reach + 0.1:
		var r := 14.0 + d * 0.12
		var n := maxi(1, int(ceil(2.0 * half * d / (r * 1.4))))
		for i in n + 1:
			var ang := dir.angle() + lerpf(-half, half, float(i) / maxf(1.0, n))
			out.append([pos + Vector2.from_angle(ang) * d, r])
		d += r * 1.2
	return out


## Where the move's hit touches a circle at `at` (radius r): the hit circle's centre, or null.
func hit_reaches(at: Vector2, r: float) -> Variant:
	for c in hit_circles():
		if c[0].distance_to(at) < c[1] + r:
			return c[0]
	return null


## A hit's attack level: its own "level", or else its "breaks" (1 if neither).
static func level_of(h: Dictionary) -> int:
	return int(h.get("level", h.get("breaks", 1)))


## In the middle of throwing someone (they're "held").
func is_throwing() -> bool:
	return state in THROW_STATES


func is_guarding() -> bool:
	return state in ["guard", "barrier", "retreat"]


func is_barrier() -> bool:
	return state in ["barrier", "retreat"]


## Whether a guard stops something coming from `from` (a world position): the normal guard
## only covers the front half, barriers cover everything.
func guards_against(from: Vector2) -> bool:
	if is_barrier():
		return true
	return state == "guard" and (from - pos).dot(dir) > 0.0


## A blocked hit: no damage. The normal guard is pushed back; a barrier holds its ground.
func block(from_dir: Vector2) -> void:
	if not is_barrier():
		knock = from_dir * 4.0
	block_flash = 8


func take_hit(from_dir: Vector2, h: Dictionary, knockdown: bool) -> void:
	if is_throwing():
		return  # Throws can't be interrupted (it would leave the victim stuck).
	hurt(float(h["damage"]), h.get("type", "bashing"))
	energy = minf(energy + float(h["damage"]) * ENERGY_PER_DAMAGE, energy_cap())
	knock = from_dir * float(h["push"])
	hurt_flash = 8
	set_state("down" if knockdown else "hit")
	stun_frames = int(h.get("stun", HIT_FRAMES))


# --- Drawing (visual only; nothing here feeds back into tick) ---

func _process(delta: float) -> void:
	position = pos.round()
	# Turn smoothly toward the opponent; "up" on the sheet is the facing.
	# (While firing the beam he faces down the beam instead.)
	var facing := dir
	if state == "beam" and phase() != "s":
		facing = beam_dir
	elif state in ["exploder", "fire_barrage"]:
		facing = aim_dir
	elif state in ["tackle", "tackle_carry"]:
		facing = tackle_dir
	if held_building != null and hold_dir != Vector2.ZERO and state in ["pummel", "spd_throw"]:
		facing = hold_dir  # Working on a building: facing it, not the opponent.
	var target := facing.angle() + Skins.turn(skin) + (0.0 if skin.has("parts") else _twist())
	_vis_angle = lerp_angle(_vis_angle, target, minf(1.0, delta * 20.0))
	if skin.has("parts"):
		var look := _vis_angle
		if state in ["punch_side", "swipe"] and phase() != "r":
			look += swing_side * PI * 0.5  # The side the hit is on.
		elif state in ["punch_back", "swipe_back"] and phase() != "r":
			look += PI
		elif state == "arc_swipe" and phase() != "r":
			look += swipe_angle
		_head_angle = lerp_angle(_head_angle, look, minf(1.0, delta * 25.0))
	_sprite.rotation = _vis_angle
	# Mirrored moves swinging left show the sheet's pose flipped.
	# (Across the facing: left-right on a sheet facing up, top-bottom on one facing right.)
	var mirrored: bool = MOVES.has(state) and MOVES[state].get("mirror", false) and swing_side < 0
	_sprite.flip_h = mirrored and skin["facing"] == "up"
	_sprite.flip_v = mirrored and skin["facing"] == "right"
	var rc := _pose()
	# The cell on this kaiju's own sheet (its own walk cycle if it has one).
	var c := Skins.cell(skin, rc)
	if state == "walk" and skin.has("walk"):
		var w: Array = skin["walk"]
		c = w[(sf / 6) % w.size()]
	_sprite.texture = skin["sheet"]
	if c in skin.get("turned", []):
		_sprite.rotation += PI  # Drawn facing the other way on the sheet.
	_sprite.region_rect = Skins.region_of(skin, c)
	_sprite.offset = -Skins.anchor_of(skin, c)
	if _sprite.flip_v:
		_sprite.offset.y = Skins.anchor_of(skin, c).y - skin["h"]
	if _sprite.flip_h:
		_sprite.offset.x = Skins.anchor_of(skin, c).x - skin["w"]
	_sprite.modulate = _tint()
	z_index = 0
	# Kaiju with their own throw frames (skins.gd "throw") show those instead.
	var tc := Skins.throw_cell(skin, state, sf)
	if tc >= 0:
		_show_cell(skin["throw"]["sheet"], tc, skin["throw"])
	# Held: the green kaiju's throw frames have the victim drawn in. Other throwers' don't,
	# so the victim is drawn too, where it is in the thrower's frame.
	_sprite.visible = state != "held" or opp.skin.has("throw") or opp.state in ["pummel", "toss_aim", "pile_bunker"] or toss_t >= 0
	if skin.has("parts"):
		_parts_visible = _sprite.visible
		_sprite.visible = false  # Drawn as a head and hands instead (_draw_parts).
	if state == "held" and opp.skin.has("throw"):
		_place_held()
	# Afterimages: remember recent poses while dashing, let them run out after.
	if skin.has("parts"):
		var want := _hand_targets()
		var k := 1.0 if _swing_t >= 0.0 else minf(1.0, delta * 30.0)
		_hand_l = _hand_l.lerp(want[0], k)
		_hand_r = _hand_r.lerp(want[1], k)
	if is_dashing() and juice and not skin.has("parts"):
		_ghosts.append([pos.round(), _vis_angle, rc, state])
		if _ghosts.size() > 6:
			_ghosts.pop_front()
	elif not _ghosts.is_empty():
		_ghosts.pop_front()
	queue_redraw()


## Kaiju Beam: charging at the mouth, then the beam itself (like a shmup's big laser: a white
## core, yellow, orange, a pink fringe, billowing edges, a flare at the mouth and a burst where
## it ends), thinning out at the start of the recovery. Visual only.
const BEAM_TIER_COLOURS := [
	[Color(0.95, 0.25, 0.75, 0.45), Color(1.0, 0.45, 0.2, 0.8), Color(1.0, 0.8, 0.3, 0.95)],
	[Color(0.2, 0.35, 1.0, 0.45), Color(0.25, 0.6, 1.0, 0.8), Color(0.6, 0.9, 1.0, 0.95)],
	[Color(0.5, 0.1, 0.9, 0.5), Color(0.75, 0.3, 1.0, 0.85), Color(0.95, 0.7, 1.0, 0.95)],
	[Color(0.7, 0.0, 0.05, 0.6), Color(1.0, 0.15, 0.1, 0.9), Color(1.0, 0.85, 0.3, 1.0)],
]


func _draw_beam() -> void:
	# Frames since it started, counting the time it was held past its length (sf stops then).
	var bt := sf + beam_extra
	var mouth := beam_dir * 18.0
	var side := Vector2(-beam_dir.y, beam_dir.x)
	if phase() == "s":
		# Charging: light gathers at the mouth, sparks pulled in.
		var k := float(sf) / BEAM_STARTUP
		draw_circle(dir * 18.0, 4.0 + 8.0 * k, Color(1.0, 0.5, 0.9, 0.35 + 0.3 * k))
		draw_circle(dir * 18.0, 2.0 + 5.0 * k, Color(1.0, 0.95, 0.8, 0.8))
		for i in 8:
			var ang := dir.angle() + (i - 3.5) * 0.5
			var dist := 40.0 - float((sf * 3 + i * 9) % 36)
			var from := dir * 18.0 + Vector2.from_angle(ang) * dist
			draw_line(from, from + (dir * 18.0 - from).normalized() * 5.0, Color(1.0, 0.7, 0.9, 0.7), 1.5)
		return
	var fade := 1.0
	if phase() == "r":
		var into := sf - BEAM_STARTUP - int(MOVES["beam"]["frames"][1][2])
		fade = 1.0 - into / 8.0
		if fade <= 0.0:
			return
	var length := beam_len if beam_len > 0.0 else BEAM_REACH
	var w := BEAM_WIDTH * fade * (1.0 + 0.15 * beam_tier)
	# Layers from the outside in, each with billowing edges. Their colours by the beam clash's
	# level: orange (light), blue (medium), purple (heavy), red and gold (finisher).
	var cols: Array = BEAM_TIER_COLOURS[clampi(beam_tier, 0, BEAM_TIER_COLOURS.size() - 1)]
	var layers := [[1.25, cols[0]], [1.0, cols[1]], [0.7, cols[2]], [0.38, Color(1.0, 1.0, 0.92, 1.0)]]
	var n := maxi(1, ceili(length / 10.0))
	for l in layers:
		var lw: float = w * float(l[0])
		# One short piece at a time (a single long outline can fail to fill when it wobbles).
		var prev_l := Vector2.ZERO
		var prev_r := Vector2.ZERO
		for i in n + 1:
			var t := length * i / n
			var wob := 0.18 * sin(bt * 0.9 + i * 1.7) + 0.12 * sin(bt * 1.7 - i * 0.9)
			var half := lw * 0.5 * (1.0 + wob) * minf(1.0, 0.45 + t / 40.0)
			var cl := mouth + beam_dir * t + side * half
			var cr := mouth + beam_dir * t - side * half
			if i > 0:
				draw_colored_polygon(PackedVector2Array([prev_l, cl, cr, prev_r]), l[1])
			prev_l = cl
			prev_r = cr
	# Flare at the mouth, burst at the end.
	var flick := 0.5 + 0.5 * sin(bt * 1.3)
	draw_circle(mouth, w * (0.9 + 0.2 * flick), Color(1.0, 0.6, 0.9, 0.5 * fade))
	draw_circle(mouth, w * 0.55, Color(1.0, 1.0, 0.95, fade))
	var end := mouth + beam_dir * length
	for i in 5:
		var off := Vector2.from_angle(bt * 0.7 + i * TAU / 5.0) * w * 0.6 * flick
		draw_circle(end + off, w * (0.45 + 0.1 * (i % 3)), Color(1.0, 0.55 + 0.08 * i, 0.3, 0.6 * fade))
	draw_circle(end, w * 0.5, Color(1.0, 0.95, 0.85, fade))


## Exploder: holding the breath while Special is held, then counting the barrage and looping its
## animation while shots remain.
func _exploder_timing() -> void:
	# The fire barrage is the same with no breath in first (that was the fire charge).
	var first := EXPLODER_FIRST if state == "exploder" else 0
	if state == "exploder" and sf == EXPLODER_FIRST and exploder_t < 0:
		var can_pay := energy >= EXPLODER_HOLD_DRAIN or hp > 1
		if special_down and exploder_shots < EXPLODER_MAX_SHOTS and can_pay:
			sf -= 1  # Still breathing in.
			exploder_hold += 1
			if energy >= EXPLODER_HOLD_DRAIN:
				energy -= EXPLODER_HOLD_DRAIN
			elif exploder_hold % EXPLODER_HOLD_HP_EVERY == 0:
				hurt(1.0, "lethal")  # Out of gauge: it burns his own health.
			if exploder_hold % EXPLODER_HOLD_PER_SHOT == 0:
				exploder_shots += 1
			return
	if sf >= first:
		exploder_t += 1
		if sf == first + EXPLODER_LOOP_AT - EXPLODER_FIRST and exploder_t < (exploder_shots - 1) * EXPLODER_GAP:
			sf -= EXPLODER_LOOP_BACK


## Fire charge: Special (B) starts the Kaiju Beam (with its full startup, BEAM_STARTUP frames), whatever
## gauge he has: what the gauge can't cover burns his health (BEAM_HP_PER_GAUGE, lethal, never
## below 1). Letting go of Ranged fires the fireballs; holding on charges more of them.
func _fire_charge(pressed: String) -> void:
	if pressed == "special":
		var short := maxf(COSTS["beam"] - energy, 0.0)
		set_state("beam")  # Pointing the way he's been facing; the stick aims it once it's out.
		if short > 0.0:
			hurt(minf(short * BEAM_HP_PER_GAUGE, maxf(hp - 1.0, 0.0)), "lethal")
		return
	if not ranged_down:
		var shots := exploder_shots
		var spread := exploder_spread
		set_state("fire_barrage")
		exploder_shots = shots
		exploder_spread = spread
		return
	if sf < FIRE_TAP_FRAMES or exploder_shots >= EXPLODER_MAX_SHOTS:
		return
	if energy < EXPLODER_HOLD_DRAIN and hp <= 1:
		return  # Nothing left to pay with: he just holds it.
	exploder_hold += 1
	if energy >= EXPLODER_HOLD_DRAIN:
		energy -= EXPLODER_HOLD_DRAIN
	elif exploder_hold % EXPLODER_HOLD_HP_EVERY == 0:
		hurt(1.0, "lethal")  # Out of gauge: it burns his own health.
	if exploder_hold % FIRE_PER_SHOT == 0:
		exploder_shots += 1


## Shows one cell of a throw sheet (thrower or victim layer), unflipped, at the sheet's anchor.
func _show_cell(sheet: Texture2D, cell: int, t: Dictionary) -> void:
	_sprite.texture = sheet
	_sprite.flip_h = false
	_sprite.flip_v = false
	_sprite.region_rect = Rect2(cell % 10 * t["w"], cell / 10 * t["h"], t["w"], t["h"])
	_sprite.offset = -t["anchor"]


## Being thrown by a kaiju with its own throw frames: sit where the victim is in its current
## frame, turned the same way. Visual only; the game still moves pos (main.gd).
func _place_held() -> void:
	var t: Dictionary = opp.skin["throw"]
	var cell := Skins.throw_cell(opp.skin, opp.state, opp.sf)
	if cell < 0 or opp.sf >= t["hold_until"].get(opp.state, 0) or t["victim"][cell] == null:
		return  # Flying or let go: drawn where the game has them.
	var v: Array = t["victim"][cell]
	# The thrower's sheet is turned by its _vis_angle, so the frame's coordinates are too.
	var ang: float = opp._vis_angle - Skins.turn(opp.skin)
	z_index = -1 if cell in t["under"] else 1
	if skin == opp.skin:
		# The same kaiju: the victim layer of the very same frame lines up exactly.
		position = opp.position
		_sprite.rotation = ang + Skins.turn(skin)
		_show_cell(t["victim_sheet"], cell, t)
		return
	position = opp.position + (v[0] as Vector2).rotated(ang)
	# Head the way the victim's head points in the frame.
	_sprite.rotation = ang + float(v[1]) + Skins.turn(skin)
	var rc := Vector2i(3, 6) if cell in t["lying"] else Vector2i(6, 0)
	_sprite.texture = skin["sheet"]
	_sprite.flip_h = false
	_sprite.flip_v = false
	_sprite.region_rect = Skins.region(skin, rc)
	_sprite.offset = -Skins.anchor(skin, rc)


## Head-and-hands characters: where the two hands should be right now (local, [left, right]),
## from the move: at his sides (bobbing as he walks), a fist out to the hit circle while a move's
## hit is coming out, both hands forward for grabs and throws, up together for the guard, trailing
## behind in dashes.
func _hand_targets() -> Array:
	var f := Vector2.from_angle(_vis_angle)
	var r := Vector2(-f.y, f.x)
	var rest_l := f * 4.0 - r * 15.0
	var rest_r := f * 4.0 + r * 15.0
	var t := float(Time.get_ticks_msec()) / 1000.0
	_swing_t = -1.0
	match state:
		"walk":
			var bob := sin(sf * 0.25) * 3.0
			return [rest_l + f * bob, rest_r - f * bob]
		"guard", "barrier", "retreat":
			return [f * 14.0 - r * 7.0, f * 14.0 + r * 7.0]
		"dash_normal", "dash_homing", "dash_circle":
			return [-f * 8.0 - r * 13.0, -f * 8.0 + r * 13.0]
		"hit", "held":
			return [-f * 4.0 - r * 19.0, -f * 4.0 + r * 19.0]
		"down":
			return [-f * 6.0 - r * 18.0, -f * 6.0 + r * 18.0]
		"spin":
			# Spinning round: the hands orbit.
			var a := sf * 0.45
			return [f.rotated(a + PI * 0.5) * 16.0, f.rotated(a - PI * 0.5) * 16.0]
		"swipe", "swipe_back", "swipe_front", "arc_swipe":
			return _swipe_hands(f, rest_l, rest_r)
		"grab", "spd", "tackle", "pummel", "spd_throw", "grab_throw", "tackle_carry", "tackle_grind", "unit_throw", "spd_hold", "spd_slam", "toss_aim":
			var jab := sin(sf * 0.5) * 3.0 if state == "pummel" else 0.0
			return [f * (17.0 + jab) - r * 8.0, f * (17.0 - jab) + r * 8.0]
		"beam", "exploder", "fire_charge", "fire_barrage", "breath", "seethe", "missiles", "frigid_lance", "frigid_spear", "frigid_spine", "frigid_prison", "frigid_shell", "blizzard_tooth", "g_cracker", "plasma_cannon", "boost_arm", "double_boost", "all_range", "kikakon", "ren_enhu", "gohoukyaku", "kingourun", "gouraishyu", "hugoshyutsu", "jyuubakusatsu", "additional_blow":
			return [f * 11.0 - r * 10.0, f * 11.0 + r * 10.0]
		"idle":
			var bob := sin(t * 2.0) * 1.5
			return [rest_l + f * bob, rest_r - f * bob]
	if MOVES.has(state) and MOVES[state].has("hit"):
		# A strike: one fist out to where the hit is (the side the hit is on; the right if it's
		# straight ahead), pulled back in the startup, back to rest in the recovery.
		var h: Dictionary = MOVES[state]["hit"]
		var side: float = h["side"] * (swing_side if MOVES[state].get("mirror", false) else 1.0)
		var ahead := tackle_dir if state == "tackle" else dir
		var out: Vector2 = ahead.rotated(_vis_angle - ahead.angle()) * float(h["fwd"]) + r * side
		var use_left: bool = side < 0.0 or state in ["bite", "strong_b"]
		var rest: Vector2 = rest_l if use_left else rest_r
		var hand: Vector2 = out
		if phase() == "s":
			hand = rest - f * 4.0  # Pulled back, winding up.
		elif phase() == "r":
			hand = rest.lerp(out, 0.35)
		return [hand, rest_r] if use_left else [rest_l, hand]
	return [rest_l, rest_r]


## Head-and-hands swipes: one hand sweeps a wide arc round him (where Momo's tail goes), passing
## through the move's hit circle in the active frames: drawn back past the start in the startup,
## the sweep through the active frames (overshooting the hit), back to rest in the recovery.
##   swipe: from in front round to the side pushed; swipe_back: from his right round behind him;
##   swipe_front: from his left across the front.
func _swipe_hands(f: Vector2, rest_l: Vector2, rest_r: Vector2) -> Array:
	var h: Dictionary = MOVES[state]["hit"]
	var side: float = h["side"] * (swing_side if state == "swipe" else 1.0)
	var at := atan2(side, h["fwd"])  # The hit's angle off his facing (+ = his right).
	var way: float
	var from: float
	var to: float
	var reach: float
	if state == "arc_swipe":
		# Along the hit's own band (sweep), a little past its end.
		var sw := sweep()
		at = swipe_angle
		way = sw[2]
		from = sw[0]
		to = sw[1] + way * 0.25
		reach = h["arc"][0]
		side = 1.0 if swipe_angle > -0.05 or swipe_angle < -PI + 0.1 else -1.0
	else:
		way = {"swipe": signf(side), "swipe_back": 1.0, "swipe_front": -1.0}[state]
		# (A side swipe starts from just in front of him, on its own side: the near hand.)
		from = at - way * (1.35 if state == "swipe" else 1.7)
		to = at + way * 0.7
		reach = Vector2(h["fwd"], side).length()
	var startup := 0
	var active := 0
	for e in frames_of(state):
		if e[3] == "s":
			startup += e[2]
		elif e[3] == "a":
			active += e[2]
	# The hand nearest it: for a side swipe the side it goes to; otherwise the side it starts from.
	var use_right := side > 0.0 if state in ["swipe", "arc_swipe"] else sin(from) >= 0.0
	var rest := rest_r if use_right else rest_l
	var hand: Vector2
	_swing_t = -1.0
	match phase():
		"s":
			# Winding up: out to the start, a little past it.
			var k := clampf(float(sf) / startup, 0.0, 1.0)
			hand = rest.lerp(f.rotated(from - way * 0.25) * reach * 0.85, k)
		"a":
			_swing_t = clampf(float(sf - startup) / maxf(active - 1, 1), 0.0, 1.0)
			if state == "arc_swipe":
				_swing_t = sweep_progress()  # In step with the hit band.
			hand = f.rotated(lerpf(from, to, _swing_t)) * reach
		_:
			var k := clampf(float(sf - startup - active) / 8.0, 0.0, 1.0)
			hand = (f.rotated(to) * reach).lerp(rest, k)
	_swing_way = way
	_swing_hand = 1 if use_right else 0
	return [rest_l, hand] if use_right else [hand, rest_r]


## Head-and-hands characters: the head, then the hands (a fist, or an open hand when grabbing /
## guarding). The head is their one front-on head (the one looking down the screen), turned to
## face where they're looking (upside down when that's up the screen); with ROTATE_HEAD off, the
## nearest of their 8 drawn facings instead.
func _draw_parts() -> void:
	var parts: Dictionary = skin["parts"]
	var tint := _tint()
	var octant := posmod(int(round(_head_angle / (PI / 4.0))), 8)
	var hd: Array = parts["heads"][2] if ROTATE_HEAD else parts["heads"][octant]
	var head: Texture2D = hd[0]
	# Characters with front faces for it: the hurt face when hit, the roar for the big moves
	# (front-on whichever way they face; mirrored when facing left).
	if parts.has("faces"):
		var face := ""
		if state in ["hit", "held", "down"]:
			face = "hit"
		elif state in ["beam", "fire_charge", "fire_barrage", "seethe", "exploder", "breath", "spd_throw", "strong_finish"]:
			face = "roar"
		if face != "":
			head = parts["faces"][face]
			hd = [head, octant in [3, 4, 5] and not ROTATE_HEAD]
	var hs: float = parts["head_scale"]
	var size := head.get_size() * hs
	# (The front-on head looks down the screen, angle PI / 2: turned by the rest.)
	var spin := _head_angle - PI * 0.5 if ROTATE_HEAD else 0.0
	draw_set_transform(Vector2.ZERO, spin, Vector2(-1.0 if hd[1] else 1.0, 1.0))
	draw_texture_rect(head, Rect2(-size / 2.0, size), false, tint)
	draw_set_transform(Vector2.ZERO)
	var open := state in ["grab", "spd", "tackle", "pummel", "spd_throw", "spd_hold", "spd_slam", "toss_aim", "grab_throw", "tackle_carry", "tackle_grind",
		"unit_throw", "guard", "barrier", "retreat", "hit", "down", "held"]
	var hand: Texture2D = parts["open"] if open else parts["fist"]
	var hsz := hand.get_size() * float(parts["hand_scale"])
	# A punch coming out: the hand that's out is the fist with speed lines, pointing where it goes
	# (the art flies left, so it's turned round; its fist is 23 px in from the left end).
	var punching := state.begins_with("punch") and phase() == "a" and parts.has("punch")
	var out_hand := _hand_l if _hand_l.length() > _hand_r.length() else _hand_r
	# A swipe: the sweeping hand flies along its arc (round him, the way it's going).
	var sweeping := (state.begins_with("swipe") or state == "arc_swipe") and phase() == "a" and parts.has("punch")
	if sweeping:
		punching = true
		out_hand = _hand_r if _swing_hand == 1 else _hand_l
	for p in [_hand_l, _hand_r]:
		draw_circle(p + Vector2(1.5, 3.0), hsz.x * 0.32, Color(0, 0, 0, 0.25))
		if punching and p == out_hand:
			var pt: Texture2D = parts["punch_hit"] if has_hit or not hit_buildings.is_empty() else parts["punch"]
			var psz := pt.get_size() * float(parts["hand_scale"])
			var way: float = p.angle() + (_swing_way * PI * 0.5 if sweeping else 0.0)
			var flip := 1.0 if cos(way) >= -0.01 else -1.0
			draw_set_transform(p, way + PI, Vector2(1.0, flip))
			draw_texture_rect(pt, Rect2(Vector2(-23.0, -pt.get_size().y / 2.0) * float(parts["hand_scale"]), psz), false, tint)
			draw_set_transform(Vector2.ZERO)
			continue
		draw_texture_rect(hand, Rect2(p - hsz / 2.0, hsz), false, tint)


## The body's turn for the current move (its "twist", toward the swing side). Visual only.
func _twist() -> float:
	if not juice or not MOVES.has(state) or not MOVES[state].has("twist"):
		return 0.0
	var tw: Array = MOVES[state]["twist"]
	var amount: float = {"s": tw[0], "a": tw[1], "r": tw[2]}.get(phase(), 0.0)
	# The sprite turns clockwise for the fighter's right (its "up" is the facing).
	return amount * (swing_side if MOVES[state].get("mirror", false) else 1.0)


func _pose() -> Vector2i:
	match state:
		"idle":
			return Vector2i(0, 0)
		"walk":
			var w: Array = WALK[(sf / 6) % WALK.size()]
			return Vector2i(w[0], w[1])
		"hit":
			return Vector2i(6, 0)
		"down":
			return Vector2i(3, 6)  # Flat on his back. ((3, 5) is the Exploder's breath in.)
		"guard", "barrier", "retreat":
			return Vector2i(4, 2)  # Hunched, arms up.
		"held":
			return Vector2i(6, 0)
		"dash_homing":
			return Vector2i(1, 4)  # Leaning in.
		"dash_circle":
			return Vector2i(1, 3)  # Arms wide.
		"dash_normal":
			return Vector2i(0, 3)
	var f := _move_frame()
	return Vector2i(f[0], f[1])


func _tint() -> Color:
	if hurt_flash > 0:
		return Color(1.8, 0.6, 0.6) if hurt_flash % 4 < 2 else Color.WHITE
	if not juice:
		return Color.WHITE
	if state == "dash_circle":
		return Color(1.6, 1.35, 0.5)  # The gold dash.
	if state == "retreat":
		return Color(1.5, 1.3, 0.6)
	if is_throwing():
		return Color.WHITE  # A throw is one long "active" move; the glow would just recolour him.
	match phase():
		"s":
			# Startup: pulses brighter, faster near the end, so "it's coming" reads.
			return Color(1.5, 1.5, 1.5) if (sf / 3) % 2 == 0 else Color.WHITE
		"a":
			return Color(1.5, 1.15, 0.8)
	return Color.WHITE


func _draw() -> void:
	for i in _ghosts.size():
		var g: Array = _ghosts[i]
		var tint: Color = {"dash_homing": Color(0.5, 0.85, 1.0), "dash_circle": Color(1.8, 1.5, 0.3)}.get(g[3], Color(1, 1, 1))
		var rc: Vector2i = g[2]
		draw_set_transform(g[0] - position, g[1])
		draw_texture_rect_region(skin["sheet"], Rect2(-Skins.anchor(skin, rc), Vector2(skin["w"], skin["h"])),
			Skins.region(skin, rc), Color(tint, 0.08 + 0.07 * i))
	draw_set_transform(Vector2.ZERO)
	draw_circle(Vector2(2, 4), 13, Color(0, 0, 0, 0.25))  # Shadow.
	# Brighter for a moment after blocking something.
	var strength := 0.35 + 0.08 * block_flash
	var face := dir.angle()
	match state:
		"guard":
			# Normal guard: a shield over the front half only.
			draw_arc(Vector2.ZERO, 21, face - PI / 2, face + PI / 2, 20, Color(0.6, 0.9, 1.0, strength + 0.2), 3.0 + block_flash * 0.3)
			draw_arc(Vector2.ZERO, 17, face - PI / 2.5, face + PI / 2.5, 16, Color(0.6, 0.9, 1.0, strength * 0.5), 2.0)
		"barrier":
			# Barrier guard: a full bubble that pulses.
			var pulse := 0.06 * sin(sf * 0.25)
			draw_circle(Vector2.ZERO, 25, Color(0.4, 0.8, 1.0, strength * 0.35 + pulse))
			draw_arc(Vector2.ZERO, 25, 0, TAU, 32, Color(0.6, 0.95, 1.0, strength + 0.2), 2.0 + block_flash * 0.3)
		"retreat":
			# Retreat barrier: the gold flash, bursting outward.
			var t := minf(1.0, sf / float(RETREAT_FRAMES))
			draw_circle(Vector2.ZERO, 25 + 6 * (1.0 - t), Color(1.0, 0.85, 0.3, 0.45 * (1.0 - t) + 0.12))
			draw_arc(Vector2.ZERO, 25 + 10 * (1.0 - t), 0, TAU, 32, Color(1.0, 0.9, 0.4, 1.0 - 0.5 * t), 3.0)
		"lsword":
			var ang := lsword_angle()
			if phase() == "s":
				# The blade forming: crackling sparks round him, and a growing blade held back.
				var grow := minf(1.0, sf / 23.0)
				for i in 5:
					var a0 := float(sf * 37 + i * 71) * 0.1
					var p0 := Vector2.from_angle(a0) * (18.0 + float((sf + i * 5) % 9))
					draw_line(p0, p0 + Vector2.from_angle(a0 + 1.7) * 7.0, Color(0.6, 0.95, 1.0, 0.85), 1.5)
				var hold := dir.angle() + LSWORD_SWEEP + 0.35
				draw_line(Vector2.ZERO, Vector2.from_angle(hold) * LSWORD_REACH * 0.5 * grow, Color(0.6, 0.95, 1.0, 0.6), 4.0)
			elif not is_nan(ang):
				# The sweep: a fading fan behind the blade, then the blade itself.
				for i in range(5, 0, -1):
					var back := ang + 0.12 * i
					draw_line(Vector2.ZERO, Vector2.from_angle(back) * LSWORD_REACH, Color(0.5, 0.9, 1.0, 0.12 * (6 - i) / 5.0), 10.0)
				var tip := Vector2.from_angle(ang) * LSWORD_REACH
				draw_line(Vector2.ZERO, tip, Color(0.45, 0.85, 1.0, 0.5), 12.0)
				draw_line(Vector2.ZERO, tip, Color(0.95, 1.0, 1.0, 1.0), 4.0)
		"beam":
			_draw_beam()
		"exploder", "fire_charge":
			if phase() == "s":
				# Breathing in: wisps of air drawn into his mouth...
				var mouth := dir * 18
				for i in 6:
					var ang := dir.angle() + PI + (i - 2.5) * 0.45
					var dist := 46.0 - float((sf * 3 + i * 7) % 34)
					var from := mouth + Vector2.from_angle(ang) * dist
					draw_line(from, from + (mouth - from).normalized() * 6.0, Color(1.0, 0.85, 0.6, 0.6), 1.5)
				# ...and two faint lines showing how wide the stream will be.
				# They grow with each extra fireball from holding the breath.
				var half: float = deg_to_rad(24.0) * EXPLODER_SPREADS[exploder_spread]
				var base := EXPLODER_SHOTS if state == "exploder" else 1
				var extra := clampf(float(exploder_shots - base) / (EXPLODER_MAX_SHOTS - base), 0.0, 1.0)
				for sgn in [-1.0, 1.0]:
					var edge := dir.rotated(sgn * half)
					draw_line(mouth, mouth + edge * (70.0 + 60.0 * extra), Color(1.0, 0.6, 0.2, 0.35 + 0.4 * extra), 2.0 + 2.0 * extra)
		"hammer":
			# Summoning the rocks: purple rings spinning round him during the startup.
			if phase() == "s":
				for i in 2:
					var rr := 24.0 + 6.0 * i + 3.0 * sin(sf * 0.4 + i)
					var spin := sf * (0.15 if i == 0 else -0.2)
					draw_arc(Vector2.ZERO, rr, spin, spin + PI * 1.4, 24, Color(0.8, 0.35, 1.0, 0.75), 4.0 - i)
		"grab_throw", "toss_aim":
			# While aiming: an arrow from the victim the way they'll be thrown.
			if (state == "grab_throw" and sf < GRAB_AIM_FRAMES) or (state == "toss_aim" and sf >= TOSS_PICKUP):
				var from := dir * 14 + grab_aim * 16
				var tip := from + grab_aim * (30 + 4 * sin(sf * 0.6))
				var side := Vector2(-grab_aim.y, grab_aim.x)
				var col := Color(1.0, 0.95, 0.5, 0.9)
				draw_line(from, tip, col, 3.0)
				draw_line(tip, tip - grab_aim * 9 + side * 7, col, 3.0)
				draw_line(tip, tip - grab_aim * 9 - side * 7, col, 3.0)
		"seethe":
			# Seething: a purple aura that swells, with rings pulling inward.
			var pulse := 0.5 + 0.5 * sin(sf * 0.3)
			draw_circle(Vector2.ZERO, 24 + 4 * pulse, Color(0.7, 0.35, 1.0, 0.18 + 0.1 * pulse))
			for i in 3:
				var ring := 40.0 - float((sf * 2 + i * 13) % 30)
				draw_arc(Vector2.ZERO, ring, 0, TAU, 24, Color(0.85, 0.6, 1.0, 0.15 + 0.5 * (1.0 - ring / 40.0)), 1.5)
		"dash_homing":
			if not homing_moving():
				# Charging up: rings closing in on him, brightening toward take-off.
				var k := float(sf) / float(DASHES["dash_homing"]["startup"])
				for i in 3:
					var rr := lerpf(40.0, 18.0, fposmod(k + i / 3.0, 1.0))
					draw_arc(Vector2.ZERO, rr, 0, TAU, 28, Color(0.55, 0.9, 1.0, 0.2 + 0.6 * k), 2.0 + 2.0 * k)
				draw_arc(Vector2.ZERO, 22, face - PI * 0.42 * k, face + PI * 0.42 * k, 20, Color(0.9, 1.0, 1.0, k), 3.0)
			else:
				# Energy shell over the front: what blows through projectiles. Flickers, with
				# streaks raking back off it.
				var flick := 0.15 * sin(sf * 1.3)
				var tip := dir * 20
				draw_arc(Vector2.ZERO, 22, face - PI * 0.42, face + PI * 0.42, 20, Color(0.55, 0.9, 1.0, 0.35 + flick), 7.0)
				draw_arc(Vector2.ZERO, 22, face - PI * 0.38, face + PI * 0.38, 20, Color(0.9, 1.0, 1.0, 0.9), 2.0)
				draw_circle(tip, 5, Color(0.8, 0.97, 1.0, 0.5 + flick))
				var side := Vector2(-dir.y, dir.x)
				for i in 3:
					var o := side * (i - 1) * 13.0
					var from := dir * 20 * (0.8 if i != 1 else 1.0) + o
					draw_line(from, from - dir * (10 + (sf * 3 + i * 5) % 9), Color(0.7, 0.95, 1.0, 0.5), 1.5)
	# Gates's Stun Spark: crackling round his fist in the startup, then a big fan of branching
	# lightning out in front (the hit's cone), fading out over the recovery.
	if state == "stun_spark":
		var at := dir * 26.0
		var ph := phase()
		if ph == "s":
			for k in 6:
				var a0 := sf * 1.3 + k * 1.05
				var pts := PackedVector2Array()
				for j in 4:
					pts.append(at + Vector2.from_angle(a0 + j * 0.5) * (6.0 + float((sf + j * 3 + k) % 4) * 4.0))
				draw_polyline(pts, Color(1.0, 0.95, 0.45, 0.9), 2.0)
		else:
			var cone: Array = MOVES["stun_spark"]["hit"]["cone"]
			var into := sf - phase_start("a")
			var grow := clampf(float(into + 1) / 6.0, 0.25, 1.0)
			var fade := 1.0 if ph == "a" else clampf(1.0 - float(sf - phase_start("r")) / 14.0, 0.0, 1.0)
			if fade > 0.0:
				var reach: float = cone[0] * grow
				var half: float = cone[1]
				# A faint glow over the whole fan.
				var fan := PackedVector2Array([at])
				for i in 13:
					fan.append(at + Vector2.from_angle(dir.angle() + lerpf(-half, half, i / 12.0)) * reach)
				draw_colored_polygon(fan, Color(1.0, 0.95, 0.5, 0.16 * fade))
				# The bolts: jagged, each with a branch or two, re-rolled every 2 frames.
				var seed_t := sf / 2
				for k in 11:
					var h0 := hash(Vector3i(seed_t, k, 7))
					var ang := dir.angle() + lerpf(-half, half, k / 10.0) + (float(h0 % 100) / 100.0 - 0.5) * 0.12
					var blen := reach * (0.7 + float((h0 >> 8) % 30) / 100.0)
					var pts := PackedVector2Array([at])
					var steps := 6
					for j in range(1, steps + 1):
						var hj := hash(Vector3i(seed_t, k, j))
						var p := at + Vector2.from_angle(ang) * blen * j / steps
						p += Vector2.from_angle(ang + PI * 0.5) * (float(hj % 100) / 100.0 - 0.5) * 22.0 * float(j) / steps
						pts.append(p)
						# A branch off this joint, now and then.
						if j >= 2 and j < steps and hj % 3 == 0:
							var side_a := ang + (0.5 if (hj >> 4) % 2 == 0 else -0.5)
							var b1 := p + Vector2.from_angle(side_a) * blen * 0.18
							var b2 := b1 + Vector2.from_angle(side_a + 0.3 * (1 if (hj >> 5) % 2 == 0 else -1)) * blen * 0.12
							draw_polyline(PackedVector2Array([p, b1, b2]), Color(1.0, 0.92, 0.4, 0.7 * fade), 1.5)
					draw_polyline(pts, Color(1.0, 0.9, 0.35, 0.55 * fade), 5.0)
					draw_polyline(pts, Color(1.0, 1.0, 0.85, 0.95 * fade), 2.0)
				# The bright core at his fist.
				draw_circle(at, 18.0 + float(sf % 3) * 3.0, Color(1.0, 0.95, 0.5, 0.45 * fade))
				draw_circle(at, 10.0, Color(1.0, 1.0, 0.9, 0.95 * fade))
	# Keith's Frigid Shell: an ice bubble; frozen by Frigid Prison: a block of ice over them.
	if ice_shell > 0:
		var flick := 0.1 * sin(sf * 0.3)
		draw_circle(Vector2.ZERO, 26, Color(0.6, 0.9, 1.0, 0.15 + flick))
		draw_arc(Vector2.ZERO, 26, 0, TAU, 32, Color(0.8, 0.97, 1.0, 0.8), 2.0)
	# Head-and-hands characters (before the trails, which can end this early).
	if skin.has("parts") and _parts_visible:
		_draw_parts()
	if frozen > 0 and state == "hit":
		# Frozen solid (Frigid Prison).
		var a := minf(1.0, frozen / 10.0)
		draw_rect(Rect2(-20, -20, 40, 40), Color(0.7, 0.92, 1.0, 0.45 * a))
		draw_rect(Rect2(-20, -20, 40, 40), Color(0.9, 1.0, 1.0, 0.9 * a), false, 2.0)
		draw_line(Vector2(-14, -12), Vector2(-4, -18), Color(1, 1, 1, 0.8 * a), 2.0)
	if not juice or not MOVES.has(state):
		return
	var trail: String = MOVES[state]["trail"]
	var into := sf - _first_active()
	if into < 0 or into > 8 or trail == "":
		return
	var fade := 1.0 - into / 9.0
	var a := dir.angle()
	match trail:
		"streak":
			for i in 3:
				var off := Vector2(-dir.y, dir.x) * (i - 1) * 5
				draw_line(dir * 12 + off, dir * (38 - absi(i - 1) * 8) + off, Color(1, 1, 1, 0.8 * fade), 2.0)
		"arc":
			# Sweeping round the side it swings to.
			var ss := swing_side if MOVES[state].get("mirror", false) else 1.0
			draw_arc(Vector2.ZERO, 30, a + ss * PI * 0.85, a + ss * PI * 0.05, 16, Color(1, 1, 1, 0.85 * fade), 6.0 * fade + 1.0)
		"arc_front":
			# Sweeping round in front of him.
			draw_arc(Vector2.ZERO, 30, a - PI * 0.45, a + PI * 0.45, 16, Color(1, 1, 1, 0.85 * fade), 6.0 * fade + 1.0)
		"arc_back":
			# Sweeping round behind him.
			draw_arc(Vector2.ZERO, 30, a + PI * 0.55, a + PI * 1.45, 16, Color(1, 1, 1, 0.85 * fade), 6.0 * fade + 1.0)
		"sweep":
			# The punch swipe: the band its hit has swept so far (fading after).
			var sw := sweep()
			var now := lerpf(sw[0], sw[1], sweep_progress())
			var arc: Array = MOVES[state]["hit"]["arc"]
			var lo := a + minf(sw[0], now)
			var hi := a + maxf(sw[0], now)
			draw_arc(Vector2.ZERO, arc[0], lo, hi, 16, Color(1, 1, 1, 0.35 * fade), arc[1] * 1.6)
			draw_arc(Vector2.ZERO, arc[0] + arc[1] * 0.75, lo, hi, 16, Color(1, 1, 1, 0.9 * fade), 3.0 * fade + 1.0)
		"crescent":
			draw_arc(dir * 34, 12, a - PI * 0.6, a + PI * 0.6, 12, Color(1, 1, 1, 0.9 * fade), 3.0)
		"ring":
			draw_arc(Vector2.ZERO, 24 + into * 2, 0, TAU, 32, Color(1, 1, 1, 0.7 * fade), 3.0 * fade + 1.0)
		"chomp":
			var tip := dir * 22
			var side := Vector2(-dir.y, dir.x) * 6
			draw_line(tip - side + dir * 4, tip - side - dir * 2, Color(1, 1, 1, fade), 2.0)
			draw_line(tip + side + dir * 4, tip + side - dir * 2, Color(1, 1, 1, fade), 2.0)


func _first_active() -> int:
	var t := 0
	for f in frames_of(state):
		if f[3] == "a":
			return t
		t += f[2]
	return t
