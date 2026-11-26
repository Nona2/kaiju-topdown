extends Control
## Side-view cut-ins for the throws: when one lands, the view cuts to a side-view scene made from
## art/sideview, then back to the top-down game.
##   SPD: the whole piledriver (while the thrower is in spd_throw).
##   The grab: after you've aimed it top-down, he punches them flying (the GRAB_HURL_FRAMES of
##              grab_throw after GRAB_AIM_FRAMES); then it's back to top-down for the wall.
##   Tackle: the grind, pinned against the barrier with sparks (tackle_grind).
##
## Purely visual: each scene is driven by the thrower's state frame, so the game runs exactly as
## without it (and stays rollback-safe). Fighter.gd's timings must match these lengths.

## The cut-ins are off for now (see _active).
const ENABLED := false
## Head-and-hands cutaways (SPD, toss, tackle): frames one stays up after it ends in a hit (the
## game has already moved on underneath; visual only).
const PARTS_LINGER := 24
## The head-and-hands cutaway last seen live ([thrower, scene, frame]), frames since it ended
## (-1 = still live) and how long its ending runs.
var _last: Array = []
var _post := -1
var _post_len := 0
## How big his head and hands are drawn in the cutaways.
const HEAD_SCALE := 3.2
const HAND_SCALE := 2.4
## A head-and-hands victim's head, against the thrower's (smaller, so the two don't merge), and how
## much higher it's held overhead than a sprite victim (it's a head, not a body hanging down).
const VICTIM_HEAD := 0.62
const VICTIM_HEAD_LIFT := 95.0
## The camera's slide (the cutaway's position.x) to put the thrower's head mid-screen, and whether
## it's already on (so it eases instead of jumping).
## Keyframed throws: how much further out sideways the victim is drawn than written.
const KEYFRAME_SPREAD := 1.6
var _cam_target := 0.0
var _cam_on := false
const SCALE := 6.0
const GROUND_Y := 470.0
const ATTACKER_X := 470.0
## Where the barrier wall stands in the Tackle scene (screen x).
const WALL_X := 910.0
const ART := {
	"A": ["res://art/sideview/Attack/Godzilla piledrive attack%d.png", 19],
	"V": ["res://art/sideview/piledriver victim/Godzilla piledrive vitim%d.png", 16],
	"P": ["res://art/sideview/Punch/Godzilla Punch%d.png", 6],
	"W": ["res://art/sideview/Walk & Rotate/Godzilla Walk%d.png", 4],
	"G": ["res://art/sideview/Getting up/Godzilla Vitim Leave Up%d.png", 9],
}

## Each step: [attacker set, frame, victim set ("" = none), frame, frames shown,
##   victim x, y at the start of the step, victim x, y at its end (art pixels from the attacker)].
## "impact": the scene frame of the big hit (flash, shake, dust).
const SCENES := {
	"spd": {
		"title": "SPD", "impact": 88, "wall": false, "dust": true,
		"steps": [
			["A", 1, "V", 1, 6, 30, 0, 30, 0], ["A", 2, "V", 2, 6, 28, 0, 28, 0], ["A", 3, "V", 3, 6, 26, 0, 26, 0],
			["A", 4, "V", 4, 5, 24, 0, 24, 0], ["A", 5, "V", 5, 5, 24, 0, 24, 0], ["A", 6, "V", 6, 5, 24, 0, 24, 0],
			["A", 7, "V", 7, 5, 24, 0, 24, 0], ["A", 8, "V", 8, 5, 24, 0, 24, 0], ["A", 9, "V", 9, 5, 24, 0, 24, 0],
			["A", 10, "V", 10, 5, 24, 0, 24, 0],
			["A", 11, "V", 11, 6, 20, 0, 20, 0], ["A", 12, "V", 12, 6, 16, -2, 16, -2],
			["A", 13, "V", 13, 6, 12, -8, 12, -8], ["A", 14, "V", 14, 6, 10, -12, 10, -12],
			["A", 15, "V", 15, 6, 10, -20, 10, -20], ["A", 16, "V", 15, 5, 10, -16, 10, -16],
			["A", 17, "V", 16, 8, 10, -2, 10, -2], ["A", 18, "V", 16, 10, 10, 0, 10, 0],
			["A", 19, "G", 1, 12, 34, 0, 34, 0],
		],
	},
	# 36 frames (Fighter.GRAB_HURL_FRAMES / THROW_TIME): hold, wind up, punch, they fly off.
	"grab": {
		"title": "GRAB", "impact": 21, "wall": false,
		"steps": [
			["A", 3, "V", 4, 6, 24, 0, 24, 0], ["P", 1, "V", 5, 5, 24, 0, 24, 0],
			["P", 2, "V", 6, 5, 24, 0, 24, 0], ["P", 3, "V", 7, 5, 24, 0, 26, 0],
			["P", 4, "V", 11, 4, 26, 0, 34, -4],
			["P", 5, "V", 12, 6, 34, -4, 110, -22], ["P", 6, "V", 13, 5, 110, -22, 190, -30],
		],
	},
	# 48 frames (Fighter.TACKLE_GRIND_FRAMES): pinned to the barrier and ground along it.
	"tackle": {
		"title": "TACKLE", "impact": 41, "wall": true,
		"steps": [
			["W", 1, "V", 4, 5, 30, 0, 30, 0], ["A", 4, "V", 5, 5, 30, 0, 30, 0], ["W", 2, "V", 6, 5, 30, 0, 30, 0],
			["A", 6, "V", 7, 5, 30, 0, 30, 0], ["W", 3, "V", 8, 5, 30, 0, 30, 0], ["A", 8, "V", 9, 5, 30, 0, 30, 0],
			["W", 4, "V", 10, 5, 30, 0, 30, 0], ["A", 11, "V", 11, 6, 30, 0, 30, 0],
			["P", 4, "V", 12, 7, 30, -2, 34, -10],
		],
	},
}

var fighters: Array = []
var font: Font
var _tex := {}


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	for key in ART:
		var frames: Array[Texture2D] = []
		for i in range(1, int(ART[key][1]) + 1):
			frames.append(load(ART[key][0] % i))
		_tex[key] = frames


static func scene_length(scene: String) -> int:
	var t := 0
	for e in SCENES[scene]["steps"]:
		t += e[4]
	return t


## [thrower, scene name, frame within the scene], or [] when no cut-in is playing.
func _active() -> Array:
	# Head-and-hands characters have their own cutaways (drawn from their head and hand art),
	# running on past the end of the throw for its ending (see _process).
	if not _last.is_empty():
		return [_last[0], _last[1], _last[2], _post]
	# The rest are switched off for now: every throw plays top-down. (They'll come back once
	# pummels and holds are in.)
	if not ENABLED:
		return []
	for f in fighters:
		if f.skin.has("throw"):
			continue  # This kaiju's throws play top-down from its own throw sheet.
		match f.state:
			# The throws play THROW_TIME times slower than these scenes were timed.
			"spd_throw":
				return [f, "spd", int(f.sf / Fighter.THROW_TIME)]
			"grab_throw":
				var t: int = f.sf - Fighter.GRAB_AIM_FRAMES
				if t >= 0 and t < Fighter.GRAB_HURL_FRAMES:
					return [f, "grab", int(t / Fighter.THROW_TIME)]
			"tackle_grind":
				return [f, "tackle", f.sf]
	return []


## A head-and-hands cutaway playing right now: [thrower, scene, frame], or [].
func _parts_live() -> Array:
	for f in fighters:
		if not f.skin.has("parts"):
			continue
		if f.state == "spd_throw" and f.opp.state in ["held", "down"]:
			return [f, "parts_spd", f.sf]
		if f.state == "spd_hold":
			return [f, "parts_hold", f.sf]
		if f.state == "spd_slam":
			return [f, "parts_slam", f.sf]
		if f.state == "toss_aim" and f.sf < Fighter.TOSS_PICKUP:
			return [f, "parts_pickup", f.sf]
		if f.state == "tackle_carry" and f.opp.state == "held":
			return [f, "parts_carry", f.sf]
		if f.state == "tackle_grind":
			return [f, "parts_grind", f.sf]
		if f.opp.state == "held" and f.opp.toss_t >= 0 and not f.opp.toss_overhead:
			return [f, "parts_toss", f.opp.toss_t]
	return []


func _process(_delta: float) -> void:
	var live := _parts_live()
	if not live.is_empty():
		_last = live
		_post = -1
	elif not _last.is_empty():
		if _post < 0:
			# Just ended: an ending for the hit, or straight back to the game (a carry let go
			# into the pummel, an SPD that never reached its slam).
			_post = 0
			var f: Fighter = _last[0]
			match _last[1]:
				"parts_spd":
					_post_len = PARTS_LINGER if _last[2] >= Fighter.SPD_IMPACT - 2 else 0
				"parts_carry":
					_post_len = PARTS_LINGER if f.state == "idle" else 0  # Idle: into a building.
				"parts_pickup":
					_post_len = 0  # Straight back to the top-down view to aim the toss.
				_:
					_post_len = PARTS_LINGER
		else:
			_post += 1
		if _post >= _post_len:
			_last = []
	var act := _active()
	visible = not act.is_empty()
	# The camera: head-and-hands close-ups keep the thrower in the middle of the screen (the whole
	# cutaway slides; the bars and words don't), easing along when he moves.
	if visible and String(act[1]).begins_with("parts_"):
		position.x = lerpf(position.x, _cam_target, 0.3) if _cam_on else _cam_target
		_cam_on = true
	else:
		position.x = 0.0
		_cam_on = false
	queue_redraw()


func _draw() -> void:
	var act := _active()
	if act.is_empty():
		return
	var f: Fighter = act[0]
	if act[1].begins_with("parts_"):
		var post: int = act[3]
		match act[1]:
			"parts_spd":
				_draw_parts_spd(f, act[2] + post + 1 if post >= 0 else act[2])
			"parts_toss":
				_draw_parts_toss(f, act[2], post)
			"parts_carry":
				_draw_parts_carry(f, act[2], post)
			"parts_grind":
				_draw_parts_grind(f, act[2], post)
			"parts_hold":
				_draw_parts_hold(f, act[2], post)
			"parts_slam":
				if f.slam_kind.begins_with("m_"):
					_draw_keyframed(f, act[2], post)
				elif f.slam_kind in ["takedown", "lift"]:
					_draw_parts_takedown(f, act[2], post)
				elif f.slam_kind in ["powerslam", "piledriver", "gorilla"] or f.slam_kind.begins_with("suplex_"):
					_draw_parts_bigslam(f, act[2], post)
				else:
					_draw_parts_slam(f, act[2], post)
			"parts_pickup":
				_draw_parts_pickup(f, act[2])
		return
	var scene: Dictionary = SCENES[act[1]]
	var t: int = act[2]
	# Which step, and how far through it.
	var steps: Array = scene["steps"]
	var step: Array = steps[-1]
	var into := 1.0
	var at := 0
	for e in steps:
		if t < at + e[4]:
			step = e
			into = float(t - at) / e[4]
			break
		at += e[4]
	var since_impact: int = t - scene["impact"]
	var shake := Vector2.ZERO
	if since_impact >= 0 and since_impact < 14:
		var s := (14 - since_impact) * 0.45
		shake = Vector2((since_impact * 7 % 5) - 2, (since_impact * 3 % 5) - 2) * s
	if scene["wall"]:
		shake += Vector2(t % 2 * 2 - 1, (t / 2) % 2 * 2 - 1) * 2.0  # The grind rattles.
	draw_set_transform(shake)
	_draw_backdrop(scene, t)
	# The attacker faces right; the victim is mirrored to face him.
	var origin := Vector2(ATTACKER_X, GROUND_Y - 48 * SCALE)
	var a_tex: Texture2D = _tex[step[0]][step[1] - 1]
	draw_texture_rect(a_tex, Rect2(origin + Vector2(0, 48 * SCALE - a_tex.get_size().y * SCALE), a_tex.get_size() * SCALE), false, f.modulate)
	if step[2] != "":
		var v_tex: Texture2D = _tex[step[2]][step[3] - 1]
		var v_size := v_tex.get_size() * SCALE
		var off := Vector2(step[5], step[6]).lerp(Vector2(step[7], step[8]), into)
		var v_pos := origin + off * SCALE
		if step[2] == "G":
			v_pos.y = GROUND_Y - v_size.y  # Lying on the ground.
		draw_set_transform(shake + v_pos + Vector2(v_size.x, 0), 0.0, Vector2(-1, 1))
		draw_texture_rect(v_tex, Rect2(Vector2.ZERO, v_size), false, f.opp.modulate)
		draw_set_transform(shake)
	if scene["wall"]:
		_draw_wall_sparks(t)
	draw_set_transform(Vector2.ZERO)
	# The big hit: white flash, then dust.
	if since_impact >= 0 and since_impact < 6:
		draw_rect(Rect2(Vector2(-position.x, 0), size), Color(1, 1, 1, 0.75 - since_impact * 0.12))
	if since_impact >= 0 and since_impact < 30 and scene.get("dust", false):
		var spread := since_impact * 9.0
		var fade := 1.0 - since_impact / 30.0
		var hit := Vector2(ATTACKER_X + 30 * SCALE, GROUND_Y)
		for i in 10:
			var ang := PI + PI * (i + 0.5) / 10.0
			draw_circle(hit + Vector2.from_angle(ang) * spread, 14 * fade + 4, Color(0.75, 0.7, 0.62, 0.7 * fade))
	# Letterbox bars and the move's name.
	draw_rect(Rect2(-position.x, 0, size.x, 70), Color.BLACK)
	draw_rect(Rect2(-position.x, size.y - 70, size.x, 70), Color.BLACK)
	if font:
		draw_string(font, Vector2(-position.x, size.y - 22), scene["title"], HORIZONTAL_ALIGNMENT_CENTER, size.x, 34,
			Color(1.0, 0.83, 0.3, clampf(t / 12.0, 0.0, 1.0)))


## The SPD as a cutaway for a head-and-hands character (side view): his hands grip them, lift them
## overhead and turn them upside down, hold, then drive them into the ground on Fighter.SPD_IMPACT
## (flash, shake, dust), and they lie there. Drawn from his head and hand art; the victim is the
## side-view victim art in their colour. Purely visual, driven by the thrower's state frame.
func _draw_parts_spd(f: Fighter, t: int) -> void:
	var parts: Dictionary = f.skin["parts"]
	var impact := Fighter.SPD_IMPACT
	var since := t - impact
	var shake := Vector2.ZERO
	if since >= 0 and since < 14:
		var amount := (14 - since) * 0.5
		shake = Vector2((since * 7 % 5) - 2, (since * 3 % 5) - 2) * amount
	draw_set_transform(shake)
	_draw_backdrop({"wall": false}, t)
	# Where everything is, by phase.
	var head_at := Vector2(400, 300)
	var stand := Vector2(660, GROUND_Y - 120)  # The victim's centre, standing.
	var over := Vector2(430, 255)  # Held overhead.
	if f.opp.skin.has("parts"):
		over.y -= VICTIM_HEAD_LIFT
	var landed := Vector2(600, GROUND_Y - 70)  # Driven into the ground.
	var victim := stand
	var turn := 0.0
	var lying := false
	if t < 18:
		victim = stand
	elif t < 56:
		var k := (t - 18) / 38.0
		var e := k * k * (3.0 - 2.0 * k)
		victim = stand.lerp(over, e) + Vector2(0, -30.0 * sin(PI * e))
		turn = PI * e
	elif t < 80:
		victim = over + Vector2(sin(t * 1.3) * 3.0, 0)
		turn = PI
	elif t < impact:
		var k := (t - 80) / float(impact - 80)
		victim = over.lerp(landed, k * k)
		turn = PI
	else:
		lying = true
	# Broken (they guessed his follow-up): they land on their feet.
	var broke: bool = f.spd_result == "break" and t >= impact
	if broke:
		lying = false
		victim = Vector2(700, GROUND_Y - 120)
		turn = 0.0
	# His head.
	var head: Texture2D = parts["heads"][0][0]
	var hsize := head.get_size() * _head_scale(f)
	_cam_target = size.x * 0.5 - head_at.x
	draw_texture_rect(head, Rect2(head_at - hsize / 2.0 + Vector2(0, sin(t * 0.2) * 3.0), hsize), false, f.modulate)
	# The victim.
	if lying:
		_draw_lying(f, 640, shake)
	else:
		_draw_victim(f, _tex["V"][0], victim, turn, shake)
	# His hands, from the sheet's side-view poses ([texture, where, tilt]): open palms reaching
	# out, cupped round them for the lift, palms up holding them overhead, driving down for the
	# slam, both hands into the ground with sparks on impact, then two fists pumping.
	var cut: Dictionary = parts["cut"]
	var hands: Array
	var wob := sin(t * 0.35) * 0.08
	if broke:
		hands = [[cut["reach"][0], head_at + Vector2(-140, 60), -0.2], [cut["reach"][1], head_at + Vector2(170, 40), 0.3]]
	elif lying and since < 10:
		hands = [[cut["slam_both"], Vector2(620, GROUND_Y - 80), 0.0]]
	elif lying:
		var k := since - 10
		var pump := absf(sin(k * 0.35)) * 40.0
		var pump2 := absf(sin(k * 0.35 + 1.4)) * 40.0
		hands = [[parts["fist"], head_at + Vector2(-170, -30 - pump), -0.3 - pump * 0.004],
			[parts["fist"], head_at + Vector2(170, -30 - pump2), 0.3 + pump2 * 0.004]]
	elif t < 14:
		var k := t / 14.0
		hands = [[cut["reach"][0], (head_at + Vector2(-140, 60)).lerp(victim + Vector2(-100, 0), k), -0.2],
			[cut["reach"][1], (head_at + Vector2(140, 60)).lerp(victim + Vector2(100, 0), k), 0.2]]
	elif t < 40:
		# Cupped round them; the grip turns with them as they go up.
		var side := Vector2(85, 0).rotated(turn * 0.5)
		hands = [[cut["grip"][0], victim - side + Vector2(0, 20), turn * 0.5 + wob],
			[cut["grip"][1], victim + side + Vector2(0, 20), turn * 0.5 - wob]]
	elif t < 80:
		hands = [[cut["hold"][0], victim + Vector2(-60, 75), -0.15 + wob],
			[cut["hold"][1], victim + Vector2(60, 75), 0.15 - wob]]
	else:
		hands = [[cut["slam"][0], victim + Vector2(-60, -70), 0.0],
			[cut["slam"][1], victim + Vector2(60, -70), 0.0]]
	for h in hands:
		var tex: Texture2D = h[0]
		var sz := tex.get_size() * 2.4
		draw_set_transform(shake + h[1], h[2])
		draw_texture_rect(tex, Rect2(-sz / 2.0, sz), false, f.modulate)
	draw_set_transform(shake)
	draw_set_transform(Vector2.ZERO)
	# The hit: a white flash, then dust off the ground.
	if since >= 0 and since < 6:
		draw_rect(Rect2(Vector2(-position.x, 0), size), Color(1, 1, 1, 0.75 - since * 0.12))
	if since >= 0 and since < 30:
		var spread := since * 9.0
		var fade := 1.0 - since / 30.0
		for i in 10:
			var ang := PI + PI * (i + 0.5) / 10.0
			draw_circle(Vector2(620, GROUND_Y) + Vector2.from_angle(ang) * spread, 14 * fade + 4, Color(0.75, 0.7, 0.62, 0.7 * fade))
	# The follow-up choice, while it can be picked (not which one: the victim is guessing it).
	_draw_chain_text(f, t, -1 if t < impact else since, t >= Fighter.SPD_CHOOSE_FROM and t < impact,
		"X  POUND          A  SQUEEZE          B  TOSS", broke and since < 40)
	# Letterbox bars and the move's name.
	draw_rect(Rect2(-position.x, 0, size.x, 70), Color.BLACK)
	draw_rect(Rect2(-position.x, size.y - 70, size.x, 70), Color.BLACK)
	if font:
		draw_string(font, Vector2(-position.x, size.y - 22), "SPD", HORIZONTAL_ALIGNMENT_CENTER, size.x, 34,
			Color(1.0, 0.83, 0.3, clampf(t / 12.0, 0.0, 1.0)))


## The toss as a cutaway (head-and-hands): he punches them flying (the speed-lines fist), they
## sail off spinning, and hit what the toss in the game hits (Fighter.toss_preview): the barrier,
## a building (it cracks), or the ground. Then they lie there while he points at them. t = the
## victim's toss_t; post = frames since they hit (-1 = still flying).
func _draw_parts_toss(f: Fighter, t: int, post: int) -> void:
	var parts: Dictionary = f.skin["parts"]
	var cut: Dictionary = parts["cut"]
	var prev: Array = f.opp.toss_preview
	var total: float = prev[0] if prev.size() == 2 else 100.0
	var kind: String = prev[1] if prev.size() == 2 else "land"
	# Distance flown so far, the same way main.gd flies it.
	var gone := 0.0
	for i in t:
		gone += maxf(Fighter.GRAB_THROW_SPEED - Fighter.GRAB_THROW_FRICTION * i, 0.0)
	gone = total if post >= 0 else minf(gone, total)
	var shake := _shake_after(post)
	draw_set_transform(shake)
	_draw_backdrop({"wall": false}, t + maxi(post, 0))
	var head_at := Vector2(230, 300)
	var start := Vector2(500, GROUND_Y - 130)
	var px_per := 3.6  # Screen pixels per arena pixel flown.
	var end_x := start.x + total * px_per
	# What they're headed for.
	if kind == "wall":
		_draw_barrier(end_x + 75)
	elif kind == "building":
		_draw_tower(end_x + 70, post >= 0)
	_draw_head(f, head_at, 0.0, shake, t)
	# Them: spinning off in an arc (a low one into a wall or building), then lying where they hit.
	var k := gone / maxf(total, 1.0)
	if post >= 0:
		_draw_lying(f, end_x + (20.0 if kind == "land" else -40.0), shake)  # (Dropped off the wall.)
	else:
		var arc := 90.0 if kind == "land" else 35.0
		var at := Vector2(start.x + gone * px_per, start.y - sin(PI * k) * arc + k * k * 40.0)
		_draw_victim(f, _tex["V"][0], at, -gone * 0.07, shake)
	# His hands: the punch out where they were, pulling back once they're away; afterwards, a
	# point at them and a fist.
	if post >= 0:
		_draw_hand(f, cut["point"], head_at + Vector2(190, 20), -0.1, shake)
		_draw_hand(f, parts["fist"], head_at + Vector2(-170, 50), -0.2, shake)
	else:
		var out := start + Vector2(-85, 10)
		var rest := head_at + Vector2(170, 60)
		var back := clampf((t - 8) / 10.0, 0.0, 1.0)
		var punch: Texture2D = parts["punch_hit"] if t < 4 else parts["punch"]
		_draw_hand(f, punch, out.lerp(rest, back), PI, shake, true)
		_draw_hand(f, parts["fist"], head_at + Vector2(-170, 50), -0.2, shake)
	draw_set_transform(Vector2.ZERO)
	_draw_impact(post, Vector2(end_x + (60.0 if kind != "land" else 0.0), GROUND_Y))
	_draw_bars("TOSS", t + maxi(post, 0))


## The Tackle's carry as a cutaway (head-and-hands): he drives them along with both hands, the
## ground and speed lines rushing past as fast as the carry goes (slowing with it). Ends straight
## back in the game when it turns into the pummel or the SPD; into a building, the building cracks
## and they drop.
func _draw_parts_carry(f: Fighter, t: int, post: int) -> void:
	var parts: Dictionary = f.skin["parts"]
	var cut: Dictionary = parts["cut"]
	var speed := maxf(Fighter.TACKLE_CARRY_MIN, Fighter.TACKLE_CARRY_START - Fighter.TACKLE_CARRY_FRICTION * t)
	var shake := _shake_after(post)
	if post < 0:
		shake += Vector2(0, (t / 2) % 2 * 2 - 1) * speed * 0.6  # Thundering along.
	draw_set_transform(shake)
	_draw_backdrop({"wall": false}, t)
	var head_at := Vector2(380, 300)
	var victim := Vector2(660, GROUND_Y - 135)
	if post < 0:
		# Rushing past: speed lines in the air, marks on the ground.
		var run := t * speed * 6.0
		for i in 12:
			var y := 95.0 + i * 31.0
			var x := fposmod(-run * (1.5 + (i % 3) * 0.4) + i * 137.0, size.x + 240.0) - 120.0
			draw_line(Vector2(x, y), Vector2(x + 50.0 + speed * 25.0, y), Color(0.75, 0.9, 1.0, 0.18), 3.0)
		for i in 10:
			var x := fposmod(i * 130.0 - run * 2.0, size.x + 130.0) - 65.0
			draw_rect(Rect2(x, GROUND_Y + 22, 40, 6), Color(0.35, 0.33, 0.42))
	else:
		_draw_tower(780, true)
	_draw_head(f, head_at, 0.12, shake, t)
	if post >= 0:
		_draw_lying(f, 640, shake)
		_draw_hand(f, parts["fist"], head_at + Vector2(-160, -20), -0.3, shake)
		_draw_hand(f, parts["fist"], head_at + Vector2(170, -30), 0.3, shake)
	else:
		_draw_victim(f, _tex["V"][0], victim, 0.35, shake)
		# Dust kicked up behind their feet.
		for i in 5:
			var age := float((t * 3 + i * 9) % 45) / 45.0
			draw_circle(Vector2(victim.x + 40 - age * 260, GROUND_Y - 10 - age * 30), 10 + age * 16,
				Color(0.75, 0.7, 0.62, 0.5 * (1.0 - age)))
		_draw_hand(f, cut["grip"][0], victim + Vector2(-95, 20), 0.2, shake)
		_draw_hand(f, cut["grip"][1], victim + Vector2(75, -40), 0.2, shake)
	draw_set_transform(Vector2.ZERO)
	_draw_impact(post, Vector2(760, GROUND_Y))
	_draw_bars("TACKLE", t + maxi(post, 0))


## The Tackle's grind as a cutaway: pinned against the barrier, both hands shoving them along it
## in a spray of sparks; then he lets fly (Fighter.TACKLE_FLING) and they drop off the wall.
func _draw_parts_grind(f: Fighter, t: int, post: int) -> void:
	var parts: Dictionary = f.skin["parts"]
	var cut: Dictionary = parts["cut"]
	var shake := _shake_after(post)
	if post < 0:
		shake += Vector2(t % 2 * 2 - 1, (t / 2) % 2 * 2 - 1) * 2.0  # The grind rattles.
	draw_set_transform(shake)
	_draw_backdrop({"wall": post < 0}, t + maxi(post, 0))
	var head_at := Vector2(500, 300)
	var victim := Vector2(WALL_X - 95, GROUND_Y - 160)
	_draw_head(f, head_at, 0.15, shake, t)
	if post < 0:
		_draw_victim(f, _tex["V"][0], victim, 0.2, shake)
		_draw_wall_sparks(t)
		draw_set_transform(shake)
		# Both hands driving into them (the slam hands, turned to push right).
		_draw_hand(f, cut["slam"][0], victim + Vector2(-95, -45), -PI * 0.5, shake)
		_draw_hand(f, cut["slam"][1], victim + Vector2(-80, 55), -PI * 0.5, shake)
	else:
		_draw_barrier(WALL_X)
		# Off the wall: they drop, turning, and lie in front of it.
		var k := clampf(post / 10.0, 0.0, 1.0)
		if k < 1.0:
			var at := victim.lerp(Vector2(WALL_X - 190, GROUND_Y - 60), k) + Vector2(0, -sin(PI * k) * 40.0)
			_draw_victim(f, _tex["V"][0], at, 0.2 - k * 1.4, shake)
		else:
			_draw_lying(f, WALL_X - 200, shake)
		var pump := absf(sin(post * 0.35)) * 35.0
		_draw_hand(f, parts["fist"], head_at + Vector2(-170, -30 - pump), -0.3, shake)
		_draw_hand(f, parts["fist"], head_at + Vector2(170, -30 - absf(sin(post * 0.35 + 1.4)) * 35.0), 0.3, shake)
	draw_set_transform(Vector2.ZERO)
	_draw_impact(post, Vector2(WALL_X - 120, GROUND_Y))
	_draw_bars("TACKLE", t + maxi(post, 0))


## An SPD follow-up hold as a cutaway (head-and-hands), t = the hold's frame (Fighter.HOLD_HIT_AT
## for the hits):
##   POUND: they lie where the slam left them; one hand pins them, the other fist rises and drives
##          down into their face, three times.
##   SQUEEZE: hauled up in a headlock, both hands clamped either side of their head, crushing in
##            on each squeeze.
## The last hit knocks them down; then he pumps his fists while they lie there.
func _draw_parts_hold(f: Fighter, t: int, post: int) -> void:
	var parts: Dictionary = f.skin["parts"]
	var cut: Dictionary = parts["cut"]
	var kind: String = f.hold_kind
	var tt := t if post < 0 else Fighter.HOLD_FRAMES + post
	# The nearest hit (frames since it, can be negative before it), for the shake and the flash.
	var since := 99
	for at in Fighter.HOLD_HIT_AT:
		if tt >= at:
			since = tt - at
	var shake := Vector2.ZERO
	if since < 8:
		shake = Vector2((since * 7 % 5) - 2, (since * 3 % 5) - 2) * (8 - since) * 0.7
	draw_set_transform(shake)
	_draw_backdrop({"wall": false}, tt)
	var head_at := Vector2(380, 300)
	_draw_head(f, head_at, 0.1, shake, tt)
	var hits_done := 0
	for at in Fighter.HOLD_HIT_AT:
		if tt >= at:
			hits_done += 1
	var broke: bool = f.spd_result == "break" and post >= 0
	var going_on: bool = Fighter.HOLD_CHOICES.has(f.spd_choice) and not broke
	var done := tt >= Fighter.HOLD_HIT_AT[-1] + 4 and not going_on
	if kind == "headslam":
		# The head grabbed and lifted off the floor, then slammed back down into it: three times.
		var lie_x := 700.0
		var hv := _victim_head_size(f)
		var lift := 0.0
		for at in Fighter.HOLD_HIT_AT:
			if tt < at and tt >= at - 12:
				lift = 75.0 * clampf((tt - (at - 12)) / 9.0, 0.0, 1.0)  # Up... then down on the hit.
		var face := Vector2(lie_x, GROUND_Y - (hv.x * 0.5 if f.opp.skin.has("parts") else 45.0) + 6.0 - lift)
		if f.opp.skin.has("parts"):
			_draw_victim_parts(f, face, 0.0, shake, true, true)
		else:
			_draw_lying(f, lie_x, shake)
		if done:
			var pump := absf(sin(tt * 0.35)) * 35.0
			_draw_hand(f, parts["fist"], head_at + Vector2(-170, -30 - pump), -0.3, shake)
			_draw_hand(f, parts["fist"], head_at + Vector2(170, -30 - absf(sin(tt * 0.35 + 1.4)) * 35.0), 0.3, shake)
		else:
			var grip := face + Vector2(0, -(hv.x * 0.5 if f.opp.skin.has("parts") else 40.0) - 20.0)
			_draw_hand(f, cut["grip"][1], grip, 0.0, shake)
			_draw_hand(f, parts["fist"], head_at + Vector2(170, 40), 0.2, shake)
			if since < 8:
				for i in 6:
					var a := float(since) / 8.0
					draw_circle(Vector2(face.x + (i - 2.5) * 26.0, GROUND_Y - 8 - a * 20.0), 6.0 + a * 8.0,
						Color(0.75, 0.7, 0.62, 0.7 * (1.0 - a)))
	elif kind == "facerub":
		# Pinned face down and ground into the floor, left and right; harder on each hit.
		var lie_x := 700.0
		var rub := sin(tt * 0.45) * (10.0 + (14.0 if since < 10 else 0.0))
		var hv := _victim_head_size(f)
		var face := Vector2(lie_x + rub, GROUND_Y - (hv.x * 0.5 if f.opp.skin.has("parts") else 45.0) + 6.0)
		if f.opp.skin.has("parts"):
			_draw_victim_parts(f, face, 0.0, shake, true, true)
		else:
			_draw_lying(f, lie_x + rub, shake)
		if done:
			var pump := absf(sin(tt * 0.35)) * 35.0
			_draw_hand(f, parts["fist"], head_at + Vector2(-170, -30 - pump), -0.3, shake)
			_draw_hand(f, parts["fist"], head_at + Vector2(170, -30 - absf(sin(tt * 0.35 + 1.4)) * 35.0), 0.3, shake)
		else:
			var top := face + Vector2(0, -(hv.x * 0.5 if f.opp.skin.has("parts") else 40.0) - 25.0)
			_draw_hand(f, cut["hold"][0], top, PI, shake)
			_draw_hand(f, parts["fist"], head_at + Vector2(170, 40), 0.2, shake)
			# Grit off the floor where the face is ground in.
			for i in 4:
				var a := float((tt * 5 + i * 37) % 60) / 60.0
				draw_circle(Vector2(face.x + (i - 1.5) * 30.0 - rub * 0.5, GROUND_Y - 6 - a * 22.0), 5.0 + a * 6.0,
					Color(0.75, 0.7, 0.62, 0.6 * (1.0 - a)))
	elif kind == "pound":
		var lie_x := 700.0
		var face := Vector2(lie_x + 100, GROUND_Y - 45)  # Their head, lying.
		if f.opp.skin.has("parts"):
			face = Vector2(lie_x, GROUND_Y - _victim_head_size(f).y * 0.5)
		_draw_lying(f, lie_x, shake)
		if done:
			var pump := absf(sin(tt * 0.35)) * 35.0
			_draw_hand(f, parts["fist"], head_at + Vector2(-170, -30 - pump), -0.3, shake)
			_draw_hand(f, parts["fist"], head_at + Vector2(170, -30 - absf(sin(tt * 0.35 + 1.4)) * 35.0), 0.3, shake)
		else:
			# Pinning them down.
			_draw_hand(f, cut["hold"][0], Vector2(lie_x - 70, GROUND_Y - 70), PI, shake)
			# The punching fist: up, then down hard onto each hit.
			var next: int = Fighter.HOLD_HIT_AT[mini(hits_done, Fighter.HOLD_HIT_AT.size() - 1)]
			var to_hit: int = next - tt
			if since < 5:
				_draw_hand(f, parts["punch_hit"], face + Vector2(0, -40), -PI * 0.5, shake, true)
			elif to_hit <= 4 and to_hit >= 0:
				var k: float = 1.0 - to_hit / 4.0
				_draw_hand(f, parts["punch"], face + Vector2(0, -230).lerp(Vector2(0, -60), k), -PI * 0.5, shake, true)
			else:
				var up := clampf((since - 5) / 10.0, 0.0, 1.0) if since < 99 else clampf(tt / 12.0, 0.0, 1.0)
				_draw_hand(f, parts["fist"], face + Vector2(-20, -60).lerp(Vector2(-30, -230), up), 0.0, shake)
	else:
		var held := Vector2(660, GROUND_Y - 170)
		if done:
			var k := clampf((tt - Fighter.HOLD_HIT_AT[-1] - 4) / 10.0, 0.0, 1.0)
			if k < 1.0:
				_draw_victim(f, _tex["V"][0], held.lerp(Vector2(740, GROUND_Y - 60), k), k * 1.4, shake)
			else:
				_draw_lying(f, 740, shake)
			var pump := absf(sin(tt * 0.35)) * 35.0
			_draw_hand(f, parts["fist"], head_at + Vector2(-170, -30 - pump), -0.3, shake)
			_draw_hand(f, parts["fist"], head_at + Vector2(170, -30 - absf(sin(tt * 0.35 + 1.4)) * 35.0), 0.3, shake)
		else:
			_draw_victim(f, _tex["V"][0], held + Vector2(sin(tt * 1.7) * 2.0, 0), -0.1, shake)
			# Clamped either side of their head, crushing in on each squeeze.
			var squeeze := 0.0
			if since < 10:
				squeeze = (1.0 - since / 10.0) * 26.0
			var top := held + Vector2(-15, -50)  # Their head.
			var reach := 80.0
			if f.opp.skin.has("parts"):
				top = held
				reach = _victim_head_size(f).x * 0.5 + 30.0
			_draw_hand(f, cut["grip"][0], top + Vector2(-reach + squeeze, 0), 0.15, shake)
			_draw_hand(f, cut["grip"][1], top + Vector2(reach - squeeze, 0), -0.15, shake)
			if since < 6:
				for i in 8:
					var ang := TAU * i / 8.0 + tt
					draw_line(top + Vector2.from_angle(ang) * 40.0, top + Vector2.from_angle(ang) * (70.0 + since * 6),
						Color(1, 0.9, 0.5, 1.0 - since / 6.0), 4.0)
	draw_set_transform(Vector2.ZERO)
	# Each hit: a quick flash; the count.
	if since < 3:
		draw_rect(Rect2(Vector2(-position.x, 0), size), Color(1, 1, 1, 0.35 - since * 0.1))
	if font and hits_done > 0 and not done:
		draw_string(font, Vector2(-position.x, 180), "%d" % hits_done, HORIZONTAL_ALIGNMENT_CENTER, size.x, 72,
			Color(1.0, 0.83, 0.3, 1.0 if since < 10 else 0.6))
	_draw_chain_text(f, tt, post, tt >= Fighter.HOLD_CHOOSE_FROM and tt < Fighter.HOLD_HIT_AT[-1] and post < 0,
		"X  SLAM          A  SUPLEX          B  TOSS", broke)
	_draw_bars({"pound": "POUND", "squeeze": "SQUEEZE", "facerub": "FACE RUB", "headslam": "HEAD SLAM"}.get(kind, kind.to_upper()), tt)


## One of the chain's own slams as a cutaway (head-and-hands), t = its frame (Fighter.SLAM_IMPACT
## for the landing):
##   SLAM: hauled up overhead, upside down, and driven down in front of him;
##   SUPLEX: hauled up and arced back over his head into the ground behind him.
## Then (unless the chain goes on) they lie there, or stand if they broke it.
func _draw_parts_slam(f: Fighter, t: int, post: int) -> void:
	var parts: Dictionary = f.skin["parts"]
	var cut: Dictionary = parts["cut"]
	var suplex: bool = f.slam_kind == "suplex"
	var impact := f.slam_land()
	var tt := t if post < 0 else impact + post
	var since := tt - impact
	var shake := _shake_after(since if since >= 0 else -1)
	draw_set_transform(shake)
	_draw_backdrop({"wall": false}, tt)
	var head_at := Vector2(420, 300)
	var start := Vector2(660, GROUND_Y - 140)
	var over := Vector2(430, 245)
	if f.opp.skin.has("parts"):
		over.y -= VICTIM_HEAD_LIFT
	var land := Vector2(190, GROUND_Y - 70) if suplex else Vector2(650, GROUND_Y - 70)
	var broke: bool = f.spd_result == "break" and since >= 0
	_draw_head(f, head_at, -0.15 if suplex and since < 0 else 0.0, shake, tt)
	var victim := start
	var turn := 0.0
	if since < 0:
		if tt < 28:
			var k := tt / 28.0
			var e := k * k * (3.0 - 2.0 * k)
			victim = start.lerp(over, e) + Vector2(0, -25.0 * sin(PI * e))
			turn = PI * e
		else:
			# Held up there a moment (to 36), then driven down.
			var k := clampf((tt - 36) / float(impact - 36), 0.0, 1.0)
			if suplex:
				# Over his head and down behind him.
				var ang := lerpf(-PI * 0.5, -PI * 1.05, k * k)
				victim = head_at + Vector2(0, -20) + Vector2.from_angle(ang) * lerpf(110.0, 250.0, k)
				victim.y = minf(victim.y, land.y)
				turn = PI + k * PI * 0.6
			else:
				victim = over.lerp(land, k * k)
				turn = PI
		_draw_victim(f, _tex["V"][0], victim, turn, shake)
		var side := Vector2(80, 0).rotated(turn * 0.5)
		if tt < 36 or not suplex:
			var tex: Array = cut["grip"] if tt < 28 else cut["hold"] if tt < 36 else cut["slam"]
			_draw_hand(f, tex[0], victim - side + Vector2(0, 20), turn * 0.5 if tt < 28 else 0.0, shake)
			_draw_hand(f, tex[1], victim + side + Vector2(0, 20), turn * 0.5 if tt < 28 else 0.0, shake)
		else:
			_draw_hand(f, cut["grip"][0], victim + Vector2(50, 40), turn * 0.5, shake)
			_draw_hand(f, cut["grip"][1], victim + Vector2(90, -10), turn * 0.5, shake)
	elif broke:
		_draw_victim(f, _tex["V"][0], land + Vector2(0, -50), 0.0, shake)
		_draw_hand(f, cut["reach"][0], head_at + Vector2(-140, 60), -0.2, shake)
		_draw_hand(f, cut["reach"][1], head_at + Vector2(170, 40), 0.3, shake)
	else:
		_draw_lying(f, land.x, shake)
		if since < 10:
			_draw_hand(f, cut["slam_both"], Vector2(land.x - 20, GROUND_Y - 80), 0.0, shake)
		else:
			var pump := absf(sin(since * 0.35)) * 35.0
			_draw_hand(f, parts["fist"], head_at + Vector2(-170, -30 - pump), -0.3, shake)
			_draw_hand(f, parts["fist"], head_at + Vector2(170, -30 - absf(sin(since * 0.35 + 1.4)) * 35.0), 0.3, shake)
	draw_set_transform(Vector2.ZERO)
	_draw_impact(since if since >= 0 else -1, Vector2(land.x, GROUND_Y))
	_draw_chain_text(f, tt, since if since >= 0 else -1, tt >= Fighter.SLAM_CHOOSE_FROM and since < 0,
		"X  POUND          A  SQUEEZE          B  TOSS", broke and since < 40)
	_draw_bars("SUPLEX" if suplex else "SLAM", tt)


## The Tackle's TAKEDOWN as a cutaway (head-and-hands): he charges in from the left, hits them
## mid-body (frame 14), shoves them back (to 30), then drives them over onto their back, landing on
## top of them (on Fighter.SLAM_LAND["takedown"]); then the hold that was picked (the pound if
## none) or the toss.
func _draw_parts_takedown(f: Fighter, t: int, post: int) -> void:
	var parts: Dictionary = f.skin["parts"]
	var cut: Dictionary = parts["cut"]
	var land := f.slam_land()
	var tt := t if post < 0 else land + post
	var since := tt - land
	var shake := _shake_after(since if since >= 0 else -1)
	if since < 0 and tt >= 10:
		shake += Vector2((tt * 7 % 5) - 2, (tt * 3 % 5) - 2) * 1.5  # The hit.
	draw_set_transform(shake)
	_draw_backdrop({"wall": false}, tt)
	var contact := 14
	var shove := 30  # Shoved back until here, then down.
	var stand := Vector2(700, GROUND_Y - 140)
	var pushed := stand + Vector2(70, 0)
	var lie_x := 760.0
	# Speed lines while he charges in.
	if tt < contact + 4:
		for i in 10:
			var y := 150.0 + i * 30.0
			var x := fposmod(-tt * 40.0 + i * 97.0, 500.0) - 50.0
			draw_line(Vector2(x, y), Vector2(x + 90, y), Color(0.75, 0.9, 1.0, 0.25), 3.0)
	# Him: charging in, then driving down on top of them.
	var head_at: Vector2
	var lean := 0.0
	if tt < contact:
		head_at = Vector2(180, 300).lerp(Vector2(540, 300), tt / float(contact))
		lean = 0.25
	elif tt < shove:
		var k := float(tt - contact) / (shove - contact)
		head_at = Vector2(540, 300).lerp(Vector2(600, 305), k) + Vector2(sin(tt * 1.7) * 3.0, 0)
		lean = 0.3
	elif since < 0:
		var k := float(tt - shove) / (land - shove)
		head_at = Vector2(600, 305).lerp(Vector2(640, 330), k)
		lean = lerpf(0.3, 0.45, k)
	else:
		head_at = Vector2(630, 320) + Vector2(0, sin(since * 0.3) * 2.0)
		lean = 0.35
	var lift: bool = f.slam_kind == "lift"
	if lift:
		_draw_lift(f, tt, since, head_at, lean, contact, shake)
		return
	# Them: braced, then tipped over backwards onto the ground.
	if since < 0 and tt < contact:
		_draw_victim(f, _tex["V"][0], stand + Vector2(sin(tt * 2.0) * 2.0, 0), 0.0, shake)
	elif since < 0 and tt < shove:
		# Shoved back, feet dragging, starting to tip.
		var k := float(tt - contact) / (shove - contact)
		_draw_victim(f, _tex["V"][0], stand.lerp(pushed, k), -0.15 * k, shake)
	elif since < 0:
		var k := float(tt - shove) / (land - shove)
		var e := k * k
		var at := pushed.lerp(Vector2(lie_x, GROUND_Y - 70), e)
		_draw_victim(f, _tex["V"][0], at, -0.15 - e * PI * 0.4, shake)
	else:
		_draw_lying(f, lie_x, shake)
	_draw_head(f, head_at, lean, shake, tt)
	# His hands: out in front as he charges, gripping them as they go down, both into the ground
	# with them on the landing, then pinning them.
	if tt < contact:
		_draw_hand(f, cut["reach"][0], head_at + Vector2(120, 40), 0.3, shake)
		_draw_hand(f, cut["reach"][1], head_at + Vector2(150, -30), 0.3, shake)
	elif since < 0:
		_draw_hand(f, cut["grip"][0], head_at + Vector2(110, 60), 0.4, shake)
		_draw_hand(f, cut["grip"][1], head_at + Vector2(170, -10), 0.4, shake)
	elif since < 10:
		_draw_hand(f, cut["slam_both"], Vector2(lie_x - 10, GROUND_Y - 80), 0.0, shake)
	else:
		_draw_hand(f, cut["hold"][0], Vector2(lie_x - 80, GROUND_Y - 70), PI, shake)
		_draw_hand(f, cut["hold"][1], Vector2(lie_x + 60, GROUND_Y - 70), PI, shake)
	draw_set_transform(Vector2.ZERO)
	if since < 0 and tt >= contact and tt < contact + 3:
		draw_rect(Rect2(Vector2(-position.x, 0), size), Color(1, 1, 1, 0.3))
	_draw_impact(since if since >= 0 else -1, Vector2(lie_x, GROUND_Y))
	_draw_chain_text(f, tt, since if since >= 0 else -1, tt >= Fighter.SLAM_CHOOSE_FROM and since < 0,
		"X  POUND          A  SQUEEZE          B  TOSS", f.spd_result == "break" and since >= 0 and since < 40)
	_draw_bars("TAKEDOWN", tt)


## The rest of the Tackle's LIFT close-up (after the charge, which it shares with the takedown):
## at contact he scoops them up and hoists them overhead, across his shoulders by Fighter.SLAM_LAND
## ["lift"]; held up there while the next pick (a slam) is made. Draws the bars itself.
func _draw_lift(f: Fighter, tt: int, since: int, head_at: Vector2, lean: float, contact: int, shake: Vector2) -> void:
	var parts: Dictionary = f.skin["parts"]
	var cut: Dictionary = parts["cut"]
	var land := f.slam_land()
	var stand := Vector2(700, GROUND_Y - 140)
	var over := Vector2(560, 200)
	if f.opp.skin.has("parts"):
		over.y -= VICTIM_HEAD_LIFT * 0.6
	var victim := stand
	var turn := 0.0
	var me := head_at
	if tt >= contact:
		var k := clampf(float(tt - contact) / (land - contact), 0.0, 1.0)
		var e := k * k * (3.0 - 2.0 * k)
		victim = stand.lerp(over, e) + Vector2(0, -40.0 * sin(PI * e))
		turn = -PI * 0.5 * e  # Laid across his shoulders.
		me = Vector2(540, 300).lerp(Vector2(560, 315), e)
		if since >= 0:
			victim = over + Vector2(sin(since * 0.25) * 4.0, cos(since * 0.3) * 3.0)
			turn = -PI * 0.5
	_draw_victim(f, _tex["V"][0], victim, turn, shake)
	_draw_head(f, me, lean * (0.0 if tt >= contact else 1.0), shake, tt)
	if tt < contact:
		_draw_hand(f, cut["reach"][0], head_at + Vector2(120, 40), 0.3, shake)
		_draw_hand(f, cut["reach"][1], head_at + Vector2(150, -30), 0.3, shake)
	else:
		_draw_hand(f, cut["hold"][0], victim + Vector2(-70, 60), -0.15, shake)
		_draw_hand(f, cut["hold"][1], victim + Vector2(70, 60), 0.15, shake)
	draw_set_transform(Vector2.ZERO)
	if tt >= contact and tt < contact + 3:
		draw_rect(Rect2(Vector2(-position.x, 0), size), Color(1, 1, 1, 0.3))
	_draw_chain_text(f, tt, since if since >= 0 else -1, tt >= Fighter.SLAM_CHOOSE_FROM and since < 0,
		"X  SLAM          A  SUPLEX          B  TOSS", false)
	_draw_bars("LIFT", tt)


## Magmanamus's new slams as cutaways (not on a button yet; the viewer shows them), t = its frame,
## landing on Fighter.SLAM_LAND[kind]:
##   POWER SLAM: scooped up, he spins round with them, hops and lands on top of them.
##   SUPLEX (back / down / spin): lifted and held up there a long moment, then one of three finishes.
##   PILEDRIVER: turned upside down and held, a hop, and down hard onto the top of their head.
##   GORILLA PRESS: hoisted overhead, pressed up twice (slowly), then heaved up and let fall.
func _draw_parts_bigslam(f: Fighter, t: int, post: int) -> void:
	var parts: Dictionary = f.skin["parts"]
	var cut: Dictionary = parts["cut"]
	var kind: String = f.slam_kind
	var land := f.slam_land()
	var tt := t if post < 0 else land + post
	var since := tt - land
	var shake := _shake_after(since if since >= 0 else -1)
	draw_set_transform(shake)
	_draw_backdrop({"wall": false}, tt)
	var head_vic := f.opp.skin.has("parts")
	var me := Vector2(420, 300)  # His head.
	var stand := Vector2(660, GROUND_Y - 140)
	var victim := stand
	var turn := 0.0
	var hands: Array = []  # [texture, where, tilt]
	var land_at := Vector2(650, GROUND_Y - 60)
	var presses := 0
	var e := func(k: float) -> float: return k * k * (3.0 - 2.0 * k)
	var flip := 1.0
	var lean := 0.0  # His head tipped back (the suplex's fall).
	var on_top := false
	var soft := false
	match kind:
		"powerslam":
			# Scooped up across his arms, he spins round with them (they swing round to his other
			# side), hops, and comes down on top of them.
			var cradle_off := Vector2(120, -65)
			land_at = Vector2(me.x - 130, GROUND_Y - 60)
			if tt < 16:
				var k: float = e.call(tt / 16.0)
				victim = stand.lerp(me + cradle_off, k)
				turn = -PI * 0.5 * k
			elif tt < 34:
				var k: float = e.call((tt - 16) / 18.0)
				flip = cos(PI * k)  # Turning round.
				victim = me + cradle_off.rotated(0.0) * Vector2(cos(PI * k), 1.0) + Vector2(0, -25.0 * sin(PI * k))
				turn = -PI * 0.5
			elif tt < 42:
				flip = -1.0
				var hop: float = 55.0 * e.call((tt - 34) / 8.0)
				me.y -= hop
				victim = me + Vector2(-120, -65)
				turn = -PI * 0.5
			elif since < 0:
				flip = -1.0
				var k := (tt - 42) / float(land - 42)
				var top := Vector2(land_at.x + 20, GROUND_Y - 150)
				me = Vector2(me.x, me.y - 55).lerp(top, k * k)
				victim = (me + Vector2(-120, -65)).lerp(land_at, k * k)
				turn = -PI * 0.5
			else:
				flip = -1.0
				on_top = true
				me = Vector2(land_at.x + 20, GROUND_Y - 150)
			hands = [[cut["hold"][0], victim + Vector2(-60, 55), -0.2], [cut["hold"][1], victim + Vector2(60, 55), 0.2]]
		"suplex_back", "suplex_down", "suplex_spin":
			# Lifted up into the suplex and HELD there, upside down over his head (a long pause: a
			# moment that might be cancelled later), then one of three finishes:
			#   back: he falls back with them (the real suplex), them landing behind him;
			#   down: driven straight down in front of him;
			#   spin: turned round in the air and driven head first down to his right.
			var base := me
			var up := base + Vector2(10, -190 if not head_vic else -150)
			match kind:
				"suplex_back":
					land_at = Vector2(base.x - 200, GROUND_Y - 60)
				"suplex_down":
					land_at = Vector2(base.x + 120, GROUND_Y - 60)
				_:
					land_at = Vector2(base.x + 170, GROUND_Y - 60)
			if tt < 24:
				var k: float = e.call(tt / 24.0)
				victim = stand.lerp(up, k) + Vector2(0, -30.0 * sin(PI * k))
				turn = PI * k
			elif tt < 64:
				victim = up + Vector2(sin(tt * 0.25) * 3.0, sin(tt * 0.4) * 2.0)  # The pause.
				turn = PI
			elif since < 0:
				var k := (tt - 64) / float(land - 64)
				match kind:
					"suplex_back":
						# Both go over backwards: he arches back and falls with them.
						var ang := lerpf(-PI * 0.5, -PI * 1.05, k * k)
						victim = base + Vector2(0, -20) + Vector2.from_angle(ang) * lerpf(170.0, 210.0, k)
						victim.y = minf(victim.y, land_at.y)
						turn = PI + k * PI * 0.6
						me = base + Vector2(-50.0 * k, 45.0 * k * k)
						lean = -0.7 * k
					"suplex_down":
						# Straight down in front of him, onto their back.
						victim = up.lerp(land_at, k * k) + Vector2(0, -20.0 * sin(PI * k))
						turn = PI + k * PI * 0.5
						me.y += 12.0 * k
					_:
						# Turned round in the air (he turns with them), then head first to his right.
						var spin_end := 0.6
						if k < spin_end:
							var s: float = e.call(k / spin_end)
							flip = cos(TAU * s)  # He turns right round with them.
							victim = up + Vector2(30.0 * sin(PI * s), -15.0 * sin(PI * s))
							turn = PI + TAU * s
						else:
							# Then he jumps and comes down on top of them as they're driven in head first.
							var d := (k - spin_end) / (1.0 - spin_end)
							flip = 1.0
							victim = up.lerp(land_at + Vector2(0, -40), d * d)
							turn = PI  # Head first.
							var top := Vector2(land_at.x + 20, GROUND_Y - 150)
							me = base.lerp(top, d * d) + Vector2(0, -70.0 * sin(PI * d))
			elif kind == "suplex_spin":
				# Landed on top of them, pinning them (like the power slam).
				on_top = true
				me = Vector2(land_at.x + 20, GROUND_Y - 150)
			elif kind == "suplex_back":
				# Still down from the fall a moment, then back up.
				var r := clampf((since - 10) / 14.0, 0.0, 1.0)
				me = base + Vector2(-50, 45).lerp(Vector2.ZERO, r)
				lean = -0.7 * (1.0 - r)
			hands = [[cut["grip"][0], victim + Vector2(-55, 55), 0.0], [cut["grip"][1], victim + Vector2(55, 55), 0.0]]
		"piledriver":
			var held := Vector2(570, 230 if not head_vic else 190)
			var hop := 0.0
			if tt < 20:
				var k: float = e.call(tt / 20.0)
				victim = stand.lerp(held, k) + Vector2(0, -40.0 * sin(PI * k))
				turn = PI * k  # Turned upside down.
			elif tt < 36:
				victim = held + Vector2(sin(tt * 0.9) * 2.0, 0)
				turn = PI
			elif tt < 44:
				hop = 70.0 * e.call((tt - 36) / 8.0)  # The hop.
				victim = held + Vector2(0, -hop)
				turn = PI
			elif since < 0:
				var k := (tt - 44) / float(land - 44)
				var floor_y := GROUND_Y - (110.0 if not head_vic else _victim_head_size(f).y * 0.5)
				victim = Vector2(held.x, lerpf(held.y - 70.0, floor_y, k * k))
				turn = PI
				hop = lerpf(70.0, -25.0, k * k)
			me.y -= hop
			hands = [[cut["grip"][0], victim + Vector2(-65, -45), PI * 0.5], [cut["grip"][1], victim + Vector2(65, -45), -PI * 0.5]]
			land_at = Vector2(held.x + 40, GROUND_Y - 60)
		"gorilla":
			var over := Vector2(440, 150 if not head_vic else 105)
			if tt < 24:
				var k: float = e.call(tt / 24.0)
				victim = stand.lerp(over, k) + Vector2(0, -20.0 * sin(PI * k))
				turn = -PI * 0.5 * k
			elif since < 0 and tt < 66:
				# Pressed up twice (20 frames each): down to his head and back up.
				var press_t := tt - 26
				var dip := 0.0
				if press_t >= 0 and press_t < 40:
					dip = 45.0 * sin(PI * fposmod(press_t, 20.0) / 20.0)
				presses = 0 if press_t < 10 else 1 if press_t < 30 else 2
				victim = over + Vector2(0, dip)
				turn = -PI * 0.5
				me.y += dip * 0.25
			elif since < 0:
				# Heaved up into the air and let fall: up first, then gravity brings them down
				# (no slam; they just land).
				var k := (tt - 66) / float(land - 66)
				victim = Vector2(lerpf(over.x, land_at.x, k), lerpf(over.y, land_at.y, k * k) - 260.0 * k * (1.0 - k))
				turn = -PI * 0.5 - k * 1.1
				presses = 2
			soft = true
			hands = [[cut["hold"][0], victim + Vector2(-70, 50), -0.15], [cut["hold"][1], victim + Vector2(70, 50), 0.15]]
	if since < 0:
		_draw_head(f, me, lean, shake, tt, flip)
		_draw_victim(f, _tex["V"][0], victim, turn, shake)
		if not (kind == "gorilla" and tt >= 66):  # (Let go of for the toss up.)
			for h in hands:
				_draw_hand(f, h[0], h[1], h[2], shake)
	elif on_top:
		# The power slam and the spinning suplex: landed on top of them, pinning them.
		_draw_lying(f, land_at.x, shake)
		_draw_head(f, me + Vector2(0, sin(since * 0.3) * 2.0), 0.0, shake, tt, flip)
		_draw_hand(f, cut["hold"][0], Vector2(land_at.x - 80, GROUND_Y - 70), PI, shake)
		_draw_hand(f, cut["hold"][1], Vector2(land_at.x + 60, GROUND_Y - 70), PI, shake)
	else:
		_draw_head(f, me, lean, shake, tt, flip)
		# Down: they lie where they landed (the piledriver: head first, then they crumple).
		if kind == "piledriver" and since < 10:
			var floor_y := GROUND_Y - (110.0 if not head_vic else _victim_head_size(f).y * 0.5)
			_draw_victim(f, _tex["V"][0], Vector2(570 + since * 4.0, floor_y), PI + since * 0.12, shake)
		else:
			_draw_lying(f, land_at.x, shake)
		if since < 10 and not soft:
			_draw_hand(f, cut["slam_both"], Vector2(land_at.x - 20, GROUND_Y - 80), 0.0, shake)
		else:
			var pump := absf(sin(since * 0.35)) * 35.0
			_draw_hand(f, parts["fist"], me + Vector2(-170, -30 - pump), -0.3, shake)
			_draw_hand(f, parts["fist"], me + Vector2(170, -30 - absf(sin(since * 0.35 + 1.4)) * 35.0), 0.3, shake)
	draw_set_transform(Vector2.ZERO)
	_draw_impact(since if since >= 0 else -1, Vector2(land_at.x, GROUND_Y), not soft)
	if font and presses > 0 and since < 0:
		draw_string(font, Vector2(-position.x, 180), "%d" % presses, HORIZONTAL_ALIGNMENT_CENTER, size.x, 72, Color(1.0, 0.83, 0.3))
	_draw_chain_text(f, tt, since if since >= 0 else -1, tt >= Fighter.SLAM_CHOOSE_FROM and since < 0,
		"X  POUND          A  SQUEEZE          B  TOSS", false)
	_draw_bars({"powerslam": "POWER SLAM", "piledriver": "PILEDRIVER", "gorilla": "GORILLA PRESS",
		"suplex_back": "SUPLEX", "suplex_down": "SUPLEX: DOWN", "suplex_spin": "SUPLEX: SPIN"}[kind], tt)


## A keyframed close-up throw (ThrowAnims): eased between its poses; its hits flash and shake
## (into the ground: dust too). t = its frame; after it ends it holds the last pose.
func _draw_keyframed(f: Fighter, t: int, post: int) -> void:
	var anim: Dictionary = ThrowAnims.MOVES[f.slam_kind.trim_prefix("m_")]
	var tt := t if post < 0 else int(anim["len"]) + post
	var keys: Array = anim["keys"]
	# The two poses either side of now, and how far between them (eased).
	var a: Array = keys[0]
	var b: Array = keys[0]
	for i in keys.size():
		if keys[i][0] <= tt:
			a = keys[i]
			b = keys[mini(i + 1, keys.size() - 1)]
	var k := 0.0
	if b[0] > a[0]:
		k = clampf(float(tt - a[0]) / float(b[0] - a[0]), 0.0, 1.0)
		k = k * k * (3.0 - 2.0 * k)
	var me := Vector2(lerpf(a[1], b[1], k), lerpf(a[2], b[2], k))
	var tilt := lerpf(a[3], b[3], k)
	var flip := lerpf(float(a[4]), float(b[4]), k)
	var vic := Vector2(lerpf(a[5], b[5], k), lerpf(a[6], b[6], k))
	# Spread them out sideways from where he stands (the poses are written close together; the
	# heads are big): KEYFRAME_SPREAD times as far from x 420.
	vic.x = 420.0 + (vic.x - 420.0) * KEYFRAME_SPREAD
	var turn := lerpf(a[7], b[7], k)
	var mode: String = a[8]
	var hands: String = a[9]
	# The hits: the latest one so far.
	var since := 999
	var ground := false
	for h in anim["hits"]:
		if tt >= h[0] and tt - h[0] < since:
			since = tt - h[0]
			ground = h[1] == "g"
	var shake := _shake_after(since) if ground else (_shake_after(since + 6) if since < 8 else Vector2.ZERO)
	draw_set_transform(shake)
	_draw_backdrop({"wall": false}, tt)
	var parts: Dictionary = f.skin["parts"]
	var cut: Dictionary = parts["cut"]
	var head_vic := f.opp.skin.has("parts")
	# Them.
	match mode:
		"l":
			_draw_lying(f, vic.x, shake)
		"f":
			if head_vic:
				var hv := _victim_head_size(f)
				_draw_victim_parts(f, Vector2(vic.x, GROUND_Y - hv.x * 0.5 + 6.0), 0.0, shake, true, true)
			else:
				_draw_lying(f, vic.x, shake)
		_:
			_draw_victim(f, _tex["V"][0], vic, turn, shake)
	# Him, and his hands.
	_draw_head(f, me, tilt, shake, tt, flip if absf(flip) > 0.08 else (0.08 if flip >= 0.0 else -0.08))
	var neck := vic + (Vector2(0, 0) if head_vic else Vector2(-15, -50)).rotated(turn)
	var down := Vector2(vic.x, GROUND_Y)
	var hv2 := _victim_head_size(f) if head_vic else Vector2(90, 90)
	var side := 1.0 if flip >= 0.0 else -1.0
	match hands:
		"rest":
			_draw_hand(f, parts["fist"], me + Vector2(-150, 60), -0.2, shake)
			_draw_hand(f, parts["fist"], me + Vector2(150, 60), 0.2, shake)
		"grip":
			var sd := Vector2(85, 0).rotated(turn * 0.5)
			_draw_hand(f, cut["grip"][0], vic - sd + Vector2(0, 20), turn * 0.5, shake)
			_draw_hand(f, cut["grip"][1], vic + sd + Vector2(0, 20), turn * 0.5, shake)
		"hold":
			_draw_hand(f, cut["hold"][0], vic + Vector2(-60, 55), -0.15, shake)
			_draw_hand(f, cut["hold"][1], vic + Vector2(60, 55), 0.15, shake)
		"raise":
			_draw_hand(f, parts["fist"], me + Vector2(-60, -160), -0.2, shake)
			_draw_hand(f, parts["fist"], me + Vector2(60, -160), 0.2, shake)
		"club":
			_draw_hand(f, parts["fist"], neck + Vector2(-35, -70), 0.3, shake)
			_draw_hand(f, parts["fist"], neck + Vector2(35, -70), -0.3, shake)
		"upper":
			_draw_hand(f, parts["punch_hit"] if since < 6 else parts["fist"], vic + Vector2(-40, 45), -PI * 0.5, shake, true)
			_draw_hand(f, parts["fist"], me + Vector2(-150, 60), -0.2, shake)
		"lariat":
			_draw_hand(f, parts["punch_hit"] if since < 6 else parts["punch"], neck + Vector2(-40 * side, 0), PI if side > 0 else 0.0, shake, side > 0)
			_draw_hand(f, parts["fist"], me + Vector2(-150 * side, 60), -0.2, shake)
		"elbow":
			_draw_hand(f, parts["punch_hit"] if since < 6 else parts["fist"], neck + Vector2(-50, 0), PI, shake, true)
			_draw_hand(f, parts["fist"], me + Vector2(-150, 60), -0.2, shake)
		"wrap":
			var r := hv2.x * 0.5 + 25.0
			_draw_hand(f, cut["grip"][0], neck + Vector2(-r, 0), 0.15, shake)
			_draw_hand(f, cut["grip"][1], neck + Vector2(r, 0), -0.15, shake)
		"choke":
			_draw_hand(f, cut["grip"][0], neck + Vector2(-hv2.x * 0.35, hv2.y * 0.25), 0.3, shake)
			_draw_hand(f, cut["grip"][1], neck + Vector2(hv2.x * 0.35, hv2.y * 0.25), -0.3, shake)
		"choke1":
			_draw_hand(f, cut["hold"][1], neck + Vector2(0, hv2.y * 0.45), 0.0, shake)
			_draw_hand(f, parts["fist"], me + Vector2(-150, 60), -0.2, shake)
		"pin":
			_draw_hand(f, cut["hold"][0], Vector2(vic.x - 70, GROUND_Y - 70), PI, shake)
			_draw_hand(f, cut["hold"][1], Vector2(vic.x + 60, GROUND_Y - 70), PI, shake)
		"slam":
			_draw_hand(f, cut["slam_both"], down + Vector2(-10, -80), 0.0, shake)
	draw_set_transform(Vector2.ZERO)
	# The hit: into the ground, a flash and dust; a blow, a quick small flash.
	if ground:
		_draw_impact(since if since < 999 else -1, down)
	elif since < 3:
		draw_rect(Rect2(Vector2(-position.x, 0), size), Color(1, 1, 1, 0.3 - since * 0.1))
	_draw_bars(anim["name"], tt)


## The chain's toss, the close-up part: he hauls them up off the ground and holds them up over
## his head, ready to throw; then it's back to the top-down view to aim it (Fighter.TOSS_AIM).
func _draw_parts_pickup(f: Fighter, t: int) -> void:
	var parts: Dictionary = f.skin["parts"]
	var cut: Dictionary = parts["cut"]
	draw_set_transform(Vector2.ZERO)
	_draw_backdrop({"wall": false}, t)
	var head_at := Vector2(420, 300)
	var low := Vector2(660, GROUND_Y - 80)
	var over := Vector2(440, 225)
	if f.opp.skin.has("parts"):
		over.y -= VICTIM_HEAD_LIFT
	var k := clampf(t / float(Fighter.TOSS_PICKUP - 4), 0.0, 1.0)
	var e := k * k * (3.0 - 2.0 * k)
	var victim := low.lerp(over, e) + Vector2(0, -30.0 * sin(PI * e))
	_draw_head(f, head_at, -0.08 * e, Vector2.ZERO, t)
	_draw_victim(f, _tex["V"][0], victim, -0.3 * (1.0 - e), Vector2.ZERO)
	var tex: Array = cut["grip"] if e < 0.6 else cut["hold"]
	_draw_hand(f, tex[0], victim + Vector2(-70, 55), -0.15, Vector2.ZERO)
	_draw_hand(f, tex[1], victim + Vector2(70, 55), 0.15, Vector2.ZERO)
	if font and t >= 10:
		draw_string(font, Vector2(-position.x, size.y - 92), "AIM THE TOSS", HORIZONTAL_ALIGNMENT_CENTER, size.x, 22, Color(1, 1, 1, 0.85))
	_draw_chain_text(f, t, -1, false, "", false)
	_draw_bars("TOSS", t)


## The chain throw's words: the picks while they can be made (not which one: the victim is
## guessing), BREAK! when the victim guessed it, and how far the chain has gone.
func _draw_chain_text(f: Fighter, t: int, _post: int, picking: bool, picks: String, broke: bool) -> void:
	if not font:
		return
	if picking:
		draw_string(font, Vector2(-position.x, size.y - 92), picks, HORIZONTAL_ALIGNMENT_CENTER, size.x, 22, Color(1, 1, 1, 0.85))
	if broke:
		draw_string(font, Vector2(-position.x, 200), "BREAK!", HORIZONTAL_ALIGNMENT_CENTER, size.x, 64, Color(0.55, 0.9, 1.0))
	if f.chain_n > 1:
		draw_string(font, Vector2(30 - position.x, 112), "CHAIN %d" % f.chain_n, HORIZONTAL_ALIGNMENT_LEFT, -1, 28,
			Color(1.0, 0.83, 0.3, clampf(t / 8.0, 0.0, 1.0)))


## Cutaway pieces for the head-and-hands characters.
## How big the head is drawn in a cutaway: HEAD_SCALE for Magmanamus's head art (0.36 in the
## game), the same size on screen for heads drawn bigger on their sheet.
func _head_scale(f: Fighter) -> float:
	return HEAD_SCALE * float(f.skin["parts"]["head_scale"]) / 0.36

## flip: his head's width (1 = facing right, -1 = facing left; in between while he turns round).
func _draw_head(f: Fighter, at: Vector2, turn: float, shake: Vector2, t: int, flip := 1.0) -> void:
	_cam_target = size.x * 0.5 - at.x
	var head: Texture2D = f.skin["parts"]["heads"][0][0]
	var sz := head.get_size() * _head_scale(f)
	draw_set_transform(shake + at + Vector2(0, sin(t * 0.2) * 3.0), turn, Vector2(flip, 1.0))
	draw_texture_rect(head, Rect2(-sz / 2.0, sz), false, f.modulate)
	draw_set_transform(shake)


func _draw_hand(f: Fighter, tex: Texture2D, at: Vector2, turn: float, shake: Vector2, flip := false) -> void:
	var sz := tex.get_size() * HAND_SCALE
	draw_set_transform(shake + at, turn, Vector2(1.0, -1.0 if flip else 1.0))
	draw_texture_rect(tex, Rect2(-sz / 2.0, sz), false, f.modulate)
	draw_set_transform(shake)


## The victim (side-view victim art, mirrored to face him), centred on at. A head-and-hands victim
## is their own head and hands instead (_draw_victim_parts).
func _draw_victim(f: Fighter, tex: Texture2D, at: Vector2, turn: float, shake: Vector2) -> void:
	if f.opp.skin.has("parts"):
		_draw_victim_parts(f, at, turn, shake, false)
		return
	var sz := tex.get_size() * SCALE
	draw_set_transform(shake + at, turn, Vector2(-1, 1))
	draw_texture_rect(tex, Rect2(-sz / 2.0, sz), false, f.opp.modulate)
	draw_set_transform(shake)


## The victim lying on the ground at x.
func _draw_lying(f: Fighter, x: float, shake: Vector2) -> void:
	if f.opp.skin.has("parts"):
		var h := _victim_head_size(f)
		_draw_victim_parts(f, Vector2(x, GROUND_Y - h.x * 0.5 + 6.0), 0.0, shake, true)  # On their back, face up.
		return
	var tex: Texture2D = _tex["G"][0]
	var sz := tex.get_size() * SCALE
	_draw_victim(f, tex, Vector2(x, GROUND_Y - sz.y / 2.0 + 6.0), 0.0, shake)


## A head-and-hands victim's head as drawn in a cutaway (a bit smaller than the thrower's), or
## ZERO for a sprite victim.
func _victim_head_size(f: Fighter) -> Vector2:
	if not f.opp.skin.has("parts"):
		return Vector2.ZERO
	var parts: Dictionary = f.opp.skin["parts"]
	var head: Texture2D = parts["heads"][4][0]
	return head.get_size() * _head_scale(f.opp) * VICTIM_HEAD


## A head-and-hands victim: their head, facing him (their side view, mirrored; their hurt face if
## they have one), and their two hands flailing either side, all turned with them; lying: on its
## side on the ground, hands flat out.
## face_down: lying with their face pressed into the ground (no X's: they're still awake).
func _draw_victim_parts(f: Fighter, at: Vector2, turn: float, shake: Vector2, lying: bool, face_down := false) -> void:
	var v := f.opp
	var parts: Dictionary = v.skin["parts"]
	var faces: Dictionary = parts.get("faces", {})
	var head: Texture2D = faces["hit"] if faces.has("hit") else parts["heads"][4][0]
	var mirror := not faces.has("hit")
	if lying:
		# Flat on their back: their side view turned face-up (and knocked out: X's for eyes).
		head = parts["heads"][0][0]
		mirror = false
		turn = PI * 0.5 if face_down else -PI * 0.5
	var sz := head.get_size() * _head_scale(v) * VICTIM_HEAD
	var tint: Color = v.modulate
	# Hands first (behind the head), then the head.
	var cut: Dictionary = parts["cut"]
	var hand_sz: Vector2 = (cut["reach"][0] as Texture2D).get_size() * HAND_SCALE * 0.8
	var wave := 0.0 if lying else sin(Time.get_ticks_msec() * 0.012) * 0.25
	for side in [-1.0, 1.0]:
		var tex: Texture2D = cut["reach"][0 if side < 0 else 1]
		if lying:
			# Flat out on the ground either side.
			draw_set_transform(shake + at + Vector2(side * (sz.y * 0.62 + 18.0), sz.x * 0.3), side * 1.3, Vector2.ONE)
		else:
			var off := Vector2(side * (sz.x * 0.55 + 20.0), sz.y * 0.15).rotated(turn)
			draw_set_transform(shake + at + off, turn + side * (0.5 + wave), Vector2.ONE)
		draw_texture_rect(tex, Rect2(-hand_sz / 2.0, hand_sz), false, tint)
	draw_set_transform(shake + at, turn, Vector2(-1.0 if mirror else 1.0, 1.0))
	draw_texture_rect(head, Rect2(-sz / 2.0, sz), false, tint)
	if lying and not face_down:
		# Knocked out: X's over the eyes (where the eyes are on a side view facing right, in the
		# head's own turned frame).
		for eye in [Vector2(0.05, 0.11), Vector2(0.27, 0.09)]:
			var c: Vector2 = eye * sz
			var r := sz.x * 0.055
			for dx in [-1.0, 1.0]:
				draw_line(c + Vector2(-r, -r * dx), c + Vector2(r, r * dx), Color(0.05, 0.03, 0.05), r * 0.75)
				draw_line(c + Vector2(-r, -r * dx), c + Vector2(r, r * dx), Color(1.0, 0.95, 0.85), r * 0.4)
	draw_set_transform(shake)


## The glowing arena barrier, standing at x.
func _draw_barrier(x: float) -> void:
	draw_rect(Rect2(x, -40, size.x - x + 80, size.y + 80), Color(0.12, 0.35, 0.5, 0.35))
	draw_line(Vector2(x, -40), Vector2(x, size.y + 40), Color(0.55, 0.95, 1.0, 0.9), 6.0)


## A building, its left wall at x; cracked once something has been smashed into it.
func _draw_tower(x: float, cracked: bool) -> void:
	var top := GROUND_Y - 300.0
	draw_rect(Rect2(x, top, 240, 300), Color(0.32, 0.31, 0.38))
	draw_rect(Rect2(x, top, 240, 300), Color(0.15, 0.14, 0.2), false, 4.0)
	for row in 7:
		for col in 4:
			var lit := (row * 3 + col * 5) % 4 != 0
			draw_rect(Rect2(x + 22 + col * 54, top + 22 + row * 40, 26, 22),
				Color(0.95, 0.85, 0.45, 0.8) if lit else Color(0.18, 0.18, 0.24))
	if cracked:
		var pts := PackedVector2Array([Vector2(x, GROUND_Y - 140), Vector2(x + 40, GROUND_Y - 170),
			Vector2(x + 30, GROUND_Y - 210), Vector2(x + 80, GROUND_Y - 250), Vector2(x + 70, top + 20)])
		draw_polyline(pts, Color(0.08, 0.07, 0.1), 5.0)
		draw_line(Vector2(x + 40, GROUND_Y - 170), Vector2(x + 110, GROUND_Y - 150), Color(0.08, 0.07, 0.1), 4.0)
		draw_line(Vector2(x, GROUND_Y - 90), Vector2(x + 60, GROUND_Y - 70), Color(0.08, 0.07, 0.1), 4.0)


## Shake after a hit, post frames ago (none before it).
func _shake_after(post: int) -> Vector2:
	if post < 0 or post >= 14:
		return Vector2.ZERO
	var amount := (14 - post) * 0.5
	return Vector2((post * 7 % 5) - 2, (post * 3 % 5) - 2) * amount


## A hit, post frames ago: a white flash, then dust off the ground around at.
func _draw_impact(post: int, at: Vector2, flash := true) -> void:
	if post < 0:
		return
	if post < 6 and flash:
		draw_rect(Rect2(Vector2(-position.x, 0), size), Color(1, 1, 1, 0.75 - post * 0.12))
	if post < 30:
		var spread := post * 9.0
		var fade := 1.0 - post / 30.0
		for i in 10:
			var ang := PI + PI * (i + 0.5) / 10.0
			draw_circle(at + Vector2.from_angle(ang) * spread, 14 * fade + 4, Color(0.75, 0.7, 0.62, 0.7 * fade))


## Letterbox bars and the move's name.
func _draw_bars(title: String, t: int) -> void:
	draw_rect(Rect2(-position.x, 0, size.x, 70), Color.BLACK)
	draw_rect(Rect2(-position.x, size.y - 70, size.x, 70), Color.BLACK)
	if font:
		draw_string(font, Vector2(-position.x, size.y - 22), title, HORIZONTAL_ALIGNMENT_CENTER, size.x, 34,
			Color(1.0, 0.83, 0.3, clampf(t / 12.0, 0.0, 1.0)))


func _draw_backdrop(scene: Dictionary, t: int) -> void:
	draw_rect(Rect2(Vector2(-1200, -40), size + Vector2(2400, 80)), Color(0.06, 0.05, 0.12))
	# Faint barrier lines behind; they streak past while grinding along the wall.
	var scroll := float(t * 14 % 55) if scene["wall"] else 0.0
	for i in 8:
		var y := 70.0 + i * 55.0 + scroll
		draw_line(Vector2(-1200, y), Vector2(size.x + 1200, y), Color(0.35, 0.85, 1.0, 0.06 + 0.02 * (i % 4)), 2.0)
	draw_rect(Rect2(-1200, GROUND_Y, size.x + 2400, size.y - GROUND_Y + 40), Color(0.13, 0.12, 0.17))
	draw_line(Vector2(-1200, GROUND_Y), Vector2(size.x + 1200, GROUND_Y), Color(0.35, 0.85, 1.0, 0.6), 3.0)


## Tackle: the glowing barrier, and sparks where the victim is ground against it.
func _draw_wall_sparks(t: int) -> void:
	draw_rect(Rect2(WALL_X, 0, size.x - WALL_X + 40, size.y), Color(0.12, 0.35, 0.5, 0.35))
	draw_line(Vector2(WALL_X, 0), Vector2(WALL_X, size.y), Color(0.55, 0.95, 1.0, 0.9), 6.0)
	for i in 14:
		# A spray of short streaks off the contact patch, changing every frame.
		var n := t * 31 + i * 17
		var y := 200.0 + float(n * 7 % 230)
		var streak := 16.0 + float(n % 23)
		var ang := PI + 0.9 * (float(n % 11) / 10.0 - 0.5) - 0.4
		var from := Vector2(WALL_X - 4, y)
		draw_line(from, from + Vector2.from_angle(ang) * streak, Color(1.0, 0.85 - 0.04 * (i % 5), 0.35, 0.9), 2.5)
