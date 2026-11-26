class_name Skins
## The playable kaiju. Each one is a sprite sheet plus a pose map; the moves and frame data are
## the same for everyone (Gudeath's, in fighter.gd).
##
## Moves name their poses by cell on the green kaiju's sheet (art/fiverrtopdown.png, see
## frames.gd). Another sheet lists, in "map", which of its own cells stands in for each of those.
## "facing" is where the head points on the sheet: "up" or "right".

## The two base kaiju; LIST adds their colour variants (see _with_variants).
const BASE := [
	{
		"name": "MOMO",
		# Ranged at range is the fire charge (tap / hold / 360 for the beam), not the Gravity
		# Bullet. The colour variants keep the old Ranged.
		"fire_charge": true,
		"sheet": preload("res://art/fiverrtopdown.png"),
		"portrait": preload("res://art/green_portrait.png"),  # Facing up, for the select screen.
		"w": 80, "h": 74,
		"anchor": Vector2(40, 43),
		"lower": Frames.LOWER,
		"turned": Frames.TURNED,
		"facing": "up",
		"map": {},
	},
	{
		"name": "SKULL HEAD",
		"fire_charge": true,
		"portrait": preload("res://art/skullhead_portrait.png"),
		# art/skullheadoverhead.png at a quarter size (the full one is 23 MB, too big for the web).
		"sheet": preload("res://art/skullhead_td.png"),
		"w": 96, "h": 54,
		"anchor": Vector2(50, 27),
		"lower": {},
		"facing": "right",
		# Walk cycle, straight from this sheet (the green kaiju's walk shares a cell with its dash).
		"walk": [Vector2i(0, 1), Vector2i(0, 2), Vector2i(0, 3), Vector2i(0, 4)],
		# Green kaiju cell -> Skull Head cell, [row, column] both.
		"map": {
			# Standing, walking, dashes.
			Vector2i(0, 0): Vector2i(0, 0),  # Idle.
			Vector2i(0, 3): Vector2i(1, 4),  # Straight dash: leaning in.
			Vector2i(1, 4): Vector2i(1, 4),  # Homing dash: leaning in.
			Vector2i(1, 3): Vector2i(2, 9),  # Gold circle dash: arms spread wide.
			# Getting hit, knocked down, guarding.
			Vector2i(6, 0): Vector2i(4, 5),  # Hit.
			Vector2i(3, 6): Vector2i(2, 3),  # Down.
			Vector2i(3, 5): Vector2i(2, 6),  # Exploder breath in: skull face showing.
			Vector2i(4, 2): Vector2i(3, 1),  # Guard: hunched.
			# Jab string and the grab wind-ups.
			Vector2i(1, 1): Vector2i(0, 7), Vector2i(1, 2): Vector2i(0, 8),
			# The jab's punch: the big arm thrown out in front (his punch in the old game).
			Vector2i(1, 5): Vector2i(1, 6), Vector2i(1, 6): Vector2i(1, 6), Vector2i(1, 7): Vector2i(0, 6),
			Vector2i(5, 0): Vector2i(4, 1),  # Rake.
			Vector2i(5, 1): Vector2i(4, 3), Vector2i(5, 2): Vector2i(4, 4),  # Bite.
			Vector2i(5, 3): Vector2i(3, 6), Vector2i(5, 4): Vector2i(5, 9),  # Strong attack.
			Vector2i(5, 5): Vector2i(3, 8),  # Recovery / seethe.
			# Tail spin and swipe.
			Vector2i(0, 6): Vector2i(3, 0), Vector2i(0, 7): Vector2i(2, 0), Vector2i(0, 8): Vector2i(2, 1),
			Vector2i(0, 9): Vector2i(1, 9), Vector2i(1, 0): Vector2i(1, 5),
			Vector2i(1, 8): Vector2i(4, 0), Vector2i(3, 4): Vector2i(5, 4),
			# Overhead claw, Meteor Hammer, Lightning Sword: arm up, then the big swing.
			Vector2i(6, 1): Vector2i(2, 4), Vector2i(6, 2): Vector2i(2, 2),
			Vector2i(6, 3): Vector2i(5, 6), Vector2i(6, 4): Vector2i(5, 9),
			# Breath, Exploder: the frames where the skull face turns to show.
			Vector2i(1, 9): Vector2i(2, 6), Vector2i(2, 8): Vector2i(2, 6), Vector2i(2, 9): Vector2i(2, 7),
			Vector2i(3, 0): Vector2i(2, 7), Vector2i(3, 1): Vector2i(2, 6), Vector2i(3, 2): Vector2i(2, 7),
			Vector2i(3, 3): Vector2i(2, 6),
			# Gravity Bullet / Gravity Infinity: casting.
			Vector2i(5, 6): Vector2i(5, 7), Vector2i(5, 7): Vector2i(5, 3),
			Vector2i(5, 8): Vector2i(5, 3), Vector2i(5, 9): Vector2i(5, 7),
			Vector2i(4, 7): Vector2i(5, 9),  # Belt toss.
			# SPD's throw: lift, turn over, drive down.
			Vector2i(2, 0): Vector2i(3, 2), Vector2i(2, 1): Vector2i(3, 3), Vector2i(2, 2): Vector2i(3, 4),
			Vector2i(2, 3): Vector2i(2, 4), Vector2i(2, 4): Vector2i(2, 2), Vector2i(2, 5): Vector2i(5, 2),
			Vector2i(2, 6): Vector2i(5, 2), Vector2i(2, 7): Vector2i(5, 2),
		},
		# Throws drawn top-down from art/skullheadthrowmaster.png, split into the thrower and the
		# victim (tools/split_throw.py). No side-view cut-ins for this kaiju. The opponent is
		# drawn in their own hit / knocked-down pose where the victim is in each frame.
		"throw": {
			"sheet": preload("res://art/skullhead_throw_thrower_td.png"),
			"victim_sheet": preload("res://art/skullhead_throw_victim_td.png"),
			"w": 96, "h": 54,
			"anchor": Vector2(50, 27),
			# Per cell (row-major, 10 per row): the victim's centre from the anchor and the way
			# its head points (radians, on the sheet). From tools/measure_throw_victim.py.
			"victim": [[Vector2(12.4, -2.4), 0.96], [Vector2(10.3, 0.7), 0.96], [Vector2(9.8, -1.5), 0.96], [Vector2(6.7, 3.9), -2.59], [Vector2(-2.1, -2.9), -1.48], [Vector2(0.3, 1.4), -1.27], [Vector2(2.5, 1.3), -1.19], [Vector2(11.2, 1.6), -1.58], [Vector2(12.2, 0.3), -1.58], [Vector2(8.8, 5.7), 2.50], [Vector2(11.7, 5.6), 2.28], [Vector2(12.7, 5.0), 2.28], [Vector2(14.2, -5.2), 1.71], [Vector2(11.2, -7.4), 2.42], [Vector2(-11.5, -17.8), 2.72], [Vector2(-12.6, -14.9), 2.68], [Vector2(9.6, -1.5), 2.68], [Vector2(9.1, -0.8), 2.68], [Vector2(17.5, -0.1), 3.02], [Vector2(14.8, -2.6), -2.80], [Vector2(10.3, -2.2), -2.53], [Vector2(18.9, -1.2), -2.94], [Vector2(10.3, -2.2), -2.53], [Vector2(16.5, -5.2), 3.11], [Vector2(16.2, -4.5), 3.04], [Vector2(-42.4, 23.1), 3.04], null, [Vector2(10.1, -0.6), -2.82], [Vector2(4.8, -0.5), -2.97], [Vector2(5.7, 0.0), -2.97], [Vector2(11.5, -1.3), -2.97], [Vector2(9.7, 5.3), -2.97], [Vector2(8.4, 5.2), 1.04], [Vector2(10.5, 6.4), 1.04], [Vector2(9.0, 7.3), 0.53], [Vector2(5.9, -6.2), 0.53], [Vector2(2.9, -5.8), 0.53], [Vector2(6.0, -5.6), 1.83], [Vector2(10.0, -7.0), 1.83], [Vector2(2.8, -2.8), 2.24], [Vector2(1.1, -2.1), 2.24], [Vector2(14.0, 1.8), -2.82]],
			# Cells where the victim lies on its back, and where the thrower is on top of it.
			"lying": [7, 8, 30, 31, 32, 33, 34],
			"under": [7, 8],
			# Each throw: [cell, frames] in order. Past the end, the normal poses take over.
			"anims": {
				# SPD: clinch, lift overhead, slam on SPD_IMPACT (88), stand over.
				"spd_throw": [[0, 8], [1, 8], [2, 8], [3, 8], [4, 16], [5, 14], [6, 14], [7, 12],
					[8, 14], [32, 10], [33, 8], [34, 8]],
				# The grab: grab an arm while aiming, giant swing, let go (GRAB_AIM_FRAMES +
				# GRAB_HURL_FRAMES = 48), then the release pose while they fly.
				"grab_throw": [[16, 15], [17, 15], [18, 3], [19, 3], [20, 2], [21, 3], [22, 2], [23, 3],
					[24, 2], [25, 21]],
			},
			# The victim is placed by the frames until this state frame (then the game moves it).
			"hold_until": {"spd_throw": 88, "grab_throw": 48},
		},
	},
]


## Magmanamus (the rock monster): placeholder art made of a floating head and two floating hands (Rayman
## style), drawn by fighter.gd's _draw_parts instead of a sprite sheet. The base move list.
## The head picks the nearest of 8 facings (the left ones are the right ones mirrored); the hands
## are moved by code to match each move (fists to the hit circle, both hands for grabs, etc.).
const MAGMANAMUS := {
	"name": "MAGMANAMUS",
	# Momo's move list (fire charge, the beam from it, the tail spin on Special, the swipes: his
	# hand sweeps where Momo's tail does, with the same hits). ("punches": true would give him
	# the straight punches for Physical + a direction instead; kept for later.)
	"fire_charge": true,
	# His own timing (Fighter.frames_of): the swipes start up in 15 frames (Momo's: 8), same
	# active and recovery.
	# Physical + any of 8 directions: the punch swipe that way (arc_swipe), its hit a curved band.
	"swipes8": true,
	"frames": {
		"arc_swipe": [[1, 8, 15, "s"], [3, 4, 5, "a"], [1, 9, 14, "r"]],
		"swipe": [[1, 8, 15, "s"], [3, 4, 5, "a"], [1, 9, 14, "r"]],
		"swipe_back": [[1, 8, 15, "s"], [3, 4, 5, "a"], [1, 9, 14, "r"]],
		"swipe_front": [[1, 8, 15, "s"], [3, 4, 5, "a"], [1, 9, 14, "r"]],
	},
	"portrait": preload("res://art/magmanamus/head_s.png"),
	"parts": {
		# Facing (0 = right, going clockwise in 45 degree steps) -> [head, mirrored].
		"heads": [
			[preload("res://art/magmanamus/head_e.png"), false],
			[preload("res://art/magmanamus/head_se.png"), false],
			[preload("res://art/magmanamus/head_s.png"), false],
			[preload("res://art/magmanamus/head_se.png"), true],
			[preload("res://art/magmanamus/head_e.png"), true],
			[preload("res://art/magmanamus/head_ne.png"), true],
			[preload("res://art/magmanamus/head_n.png"), false],
			[preload("res://art/magmanamus/head_ne.png"), false],
		],
		"fist": preload("res://art/magmanamus/hand_fist.png"),
		"open": preload("res://art/magmanamus/hand_open.png"),
		# A fist with speed lines (flying left in the art), and the same on impact.
		"punch": preload("res://art/magmanamus/hand_punch.png"),
		"punch_hit": preload("res://art/magmanamus/hand_punch_hit.png"),
		# Side-view hands for the cutaways ([left, right]).
		"cut": {
			"reach": [preload("res://art/magmanamus/hand_reach_l.png"), preload("res://art/magmanamus/hand_reach_r.png")],
			"grip": [preload("res://art/magmanamus/hand_grip_l.png"), preload("res://art/magmanamus/hand_grip_r.png")],
			"hold": [preload("res://art/magmanamus/hand_hold_l.png"), preload("res://art/magmanamus/hand_hold_r.png")],
			"slam": [preload("res://art/magmanamus/hand_slam_l.png"), preload("res://art/magmanamus/hand_slam_r.png")],
			"slam_both": preload("res://art/magmanamus/hand_slam_both.png"),
			"point": preload("res://art/magmanamus/hand_point.png"),
		},
		"head_scale": 0.36,
		"hand_scale": 0.3,
	},
	# (Unused by the parts drawing, but other code reads these.)
	"sheet": preload("res://art/magmanamus/head_s.png"),
	"w": 82, "h": 80, "anchor": Vector2(41, 40), "lower": {}, "facing": "right", "map": {},
}


## A head-and-hands character made from a head sheet cut by tools/cut_heads.py (art/<folder>/:
## head_s/_n/_ne/_se/_e, and the front faces face_hit and face_roar), with Magmanamus's hands
## (no hand art of their own yet). Momo's move list.
## side_from_up_right: their sheet's side view is tinted by its green effect, so the up right view
## stands in for it.
static func _head_kaiju(title: String, folder: String, pf := "", side_from_up_right := false) -> Dictionary:
	var k: Dictionary = MAGMANAMUS.duplicate(true)
	k["pf"] = pf
	k.erase("frames")  # (His own timings and 8-way swipes are his: they have Momo's.)
	k.erase("swipes8")
	var at := "res://art/%s/" % folder
	var e: Texture2D = load(at + ("head_ne.png" if side_from_up_right else "head_e.png"))
	var se: Texture2D = load(at + "head_se.png")
	var ne: Texture2D = load(at + "head_ne.png")
	var front: Texture2D = load(at + "head_s.png")
	k["name"] = title
	k["portrait"] = front
	if pf == "GENSHIN KENJOH":
		k["genshin"] = true  # Genshin Kenjoh's specials (Fighter._genshin_special).
	if pf == "KEITH EVANS":
		k["keith"] = true  # Keith Evans's ice specials (Fighter: the frigid_ moves, Blizzard Tooth).
	if pf == "GATES OLTSMAN":
		k["missiles"] = true  # Gates's TOW Missile on Ranged at range.
		k["gates"] = true  # ...and the rest of his specials (Fighter._gates_special).
	k["sheet"] = front
	var parts: Dictionary = k["parts"]
	parts["heads"] = [[e, false], [se, false], [front, false], [se, true], [e, true], [ne, true],
		[load(at + "head_n.png"), false], [ne, false]]
	parts["faces"] = {"hit": load(at + "face_hit.png"), "roar": load(at + "face_roar.png")}
	# Their heads are drawn bigger on the sheet than his: the same size on screen.
	parts["head_scale"] = 0.28
	return k


## Everyone on the select screen, in order: the base kaiju, then their recoloured copies (same
## moves and poses, different sheets; made by tools/recolor.py), and the head-and-hands
## characters.
static var LIST: Array = _with_variants()


## Top row of the select screen: the green kaiju's family, Magmanamus and two of the
## head-and-hands characters; bottom row: Skull Head's, and the other four. The second name ("pf")
## on a card: a Psychic Force 2012 character it stands in for (Momo, Skull Head and Magmanamus
## have none).
static func _with_variants() -> Array:
	return [
		BASE[0],
		_variant(BASE[0], "RED KAIJU", "red_kaiju", "BURN GRIFFITHS"),
		_variant(BASE[0], "PURPLE KAIJU", "purple_kaiju", "RICHARD WONG"),
		_variant(BASE[0], "GOLD KAIJU", "gold_kaiju", "EMILIO MICHAELOV"),
		_variant(BASE[0], "PINK KAIJU", "pink_kaiju", "PATTY MYERS"),
		MAGMANAMUS,
		_head_kaiju("WARHAWG", "warhawg", "KEITH EVANS", true),
		_head_kaiju("BEETLEHEAD", "beetlehead", "GENSHIN KENJOH", true),
		BASE[1],
		_variant(BASE[1], "MARSHIP", "marship", "GUDEATH"),
		_variant(BASE[1], "CRIMSON SKULL", "crimson_skull", "REGINA BELFROND"),
		_variant(BASE[1], "JADE SKULL", "jade_skull", "WENDY RYAN"),
		_head_kaiju("BOARMONKEY", "boarmonkey", "CARLO BELFROND"),
		_head_kaiju("DEVILSAUR", "devilsaur", "MIGHT"),
		_head_kaiju("FLYMASK", "flymask", "GATES OLTSMAN"),
		_head_kaiju("GEON3", "geon3", "SETSUNA"),
	]


## A recoloured copy: art/variant_<file>.png (the green kaiju's family) or
## art/variant_<file>_td.png plus its throw sheet (Skull Head's), and its portrait.
static func _variant(base: Dictionary, title: String, file: String, pf := "") -> Dictionary:
	var v := base.duplicate()
	v["pf"] = pf
	v.erase("fire_charge")  # Variants keep the original move list.
	v["name"] = title
	v["portrait"] = load("res://art/variant_%s_portrait.png" % file)
	if base.has("throw"):
		v["sheet"] = load("res://art/variant_%s_td.png" % file)
		var throw: Dictionary = base["throw"].duplicate()
		throw["sheet"] = load("res://art/variant_%s_throw_thrower_td.png" % file)
		v["throw"] = throw
	else:
		v["sheet"] = load("res://art/variant_%s.png" % file)
	return v


## The throw sheet cell for this state and state frame, or -1 when it has no throw frames.
static func throw_cell(skin: Dictionary, state: String, sf: int) -> int:
	if not skin.has("throw") or not skin["throw"]["anims"].has(state):
		return -1
	var t := 0
	for e in skin["throw"]["anims"][state]:
		t += e[1]
		if sf < t:
			return e[0]
	return -1


## The cell on this skin's sheet for a pose named by its green kaiju cell.
static func cell(skin: Dictionary, rc: Vector2i) -> Vector2i:
	return skin["map"].get(rc, Vector2i(0, 0)) if not skin["map"].is_empty() else rc


static func region(skin: Dictionary, rc: Vector2i) -> Rect2:
	return region_of(skin, cell(skin, rc))


static func anchor(skin: Dictionary, rc: Vector2i) -> Vector2:
	return anchor_of(skin, cell(skin, rc))


## The same, for a cell on this skin's own sheet.
static func region_of(skin: Dictionary, c: Vector2i) -> Rect2:
	return Rect2(c.y * skin["w"], c.x * skin["h"], skin["w"], skin["h"])


static func anchor_of(skin: Dictionary, c: Vector2i) -> Vector2:
	return skin["anchor"] + Vector2(0, skin["lower"].get(c, 0))


## Added to the sprite's rotation so the sheet's facing points at the opponent.
static func turn(skin: Dictionary) -> float:
	return PI / 2 if skin["facing"] == "up" else 0.0
