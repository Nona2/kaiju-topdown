extends Node2D
## Readability test for top-down kaiju fights: two fighters locked onto each other in a walled
## square, five melee attacks with different shapes, and a fire-breath projectile.
##
## Three buttons, Psychic Force 2012 style: PHYSICAL, RANGED, GUARD (hold).
## PHYSICAL + RANGED pressed together = dash. The direction held picks the physical attack
## (Fighter._resolve) and the dash (Fighter._start_dash).
## P1: WASD move, J physical, K ranged, L guard.
## P2: arrows move, numpad 1 physical, 2 ranged, 3 guard (or , . / on a laptop).
## Every binding is in the Input Map (Project Settings > Input Map), see BUTTONS above _read().
## Test keys: F1 opens the walk speed panel, then 1-6 change them (toward / away / sideways, down / up), F2 infinite gauge,
## 7 hit circles, 8 P2 mode (dummy / walks / attacks / human), 9 relative movement,
## 0 effects on/off (compare), - slow motion, = fireball level. R reset.

## World units; the camera shows it at 2x so the pixel art reads at a good size.
const ARENA := Rect2(32, 20, 512, 292)
const ZOOM := 2.0
const HITSTOP := 5
## Hitstop (the whole game freezes) when something hits a kaiju: damage x the hit's attack level
## (see _stop_kaiju), at most HITSTOP_PER_LEVEL x level. Hitting anything else (a building, a military unit): HITSTOP_THING.
const HITSTOP_THING := 5
## The most hitstop a hit on a kaiju can have: this much per attack level (level 5: 40).
const HITSTOP_PER_LEVEL := 8
const P2_MODES := ["dummy (stands still)", "walks around you", "attacks on its own", "human"]

## Projectile levels, 1 (weakest) to 5 (strongest). What stops each level:
##   melee attacks: the move's "breaks" level in Fighter.MOVES (jab 1, swipe / claw 2, spin 3)
##   guard: destroys up to GUARD_BREAKS, no damage; anything stronger breaks the guard and hits
##   homing dash: blows through up to HOMING_DASH_BREAKS; anything stronger hits it
##   circle dash: everything passes through
const GUARD_BREAKS := 3
const HOMING_DASH_BREAKS := 4
## Size, damage, speed and colour per level. Level 3 and up knock down.
const SHOT_LEVELS := {
	1: {"r": 5.0, "damage": 6, "speed": 5.5, "color": Color(1.0, 0.9, 0.4)},
	2: {"r": 7.0, "damage": 9, "speed": 5.0, "color": Color(1.0, 0.6, 0.2)},
	3: {"r": 9.0, "damage": 12, "speed": 4.5, "color": Color(1.0, 0.35, 0.15)},
	4: {"r": 11.0, "damage": 15, "speed": 4.0, "color": Color(0.9, 0.3, 0.9)},
	5: {"r": 13.0, "damage": 20, "speed": 3.5, "color": Color(0.6, 0.85, 1.0)},
}

var fighters: Array[Fighter] = []
## {pos, vel, owner, life, level, kind ("fire" / "rock" / "meteor" / "debris"), r, damage,
##  knockdown, smash (destroys enemy projectiles up to this level it touches)}
var shots: Array[Dictionary] = []
## Gravity Infinity black holes: {pos, owner, age}
var holes: Array[Dictionary] = []
## Meteor Hammer meteors: {pos, owner, age, done (already hit)}
var slams: Array[Dictionary] = []
const HOLE_FRAMES := 100
const HOLE_PULL_RADIUS := 80.0
const HOLE_PULL := 3.0
## {pos, vel, life, color}
var sparks: Array[Dictionary] = []
## The buildings (see the BUILDINGS section further down).
var buildings: Array[Dictionary] = []
## Shockwaves off melee hits (see the SHOCKWAVES section): {pos, t, skip (what was hit), done}.
var shockwaves: Array[Dictionary] = []
## The military (tanks, SWAT vans and their soldiers, helicopters, jets, airliners): military.gd.
var military = preload("res://military.gd").new()
## Draws the aircraft above the kaiju.
var _sky: Node2D
## For numbers drawn in the arena (building health).
var _bold: Font
var show_circles := true
var relative := false
var slow := false
var p2_mode := 0  # Starts as a dummy that stands still (F2 cycles).
## Level of the fire breath for both players (F6 cycles 1-5) until there are separate moves.
var shot_level := 2
var _hitstop := 0
## Per player: [press, stick] made during hitstop, used once it's over.
var _pending := [[], []]
var _frame := 0
var _prev_keys := {}
var _label: Label
var _speed_panel: Label
## The character select screen (after the title screen, and with F3).
var _select: Control
var selecting := false
## The title screen (first thing up): pick the mode, then it's the character select.
var titling := true
## "pvp" (P2 is a person), "cpu" (P2 attacks on its own) or "debug" (P1 alone: P2 is taken out of
## the game, and nothing else moves).
var mode := "pvp"
var _title: Control
## Debug: the way P1 faces (radians; Q / E turn it 45 degrees). There's no opponent to face.
var debug_face := 0.0
## The cutaway viewer (mode "cutaways"): which throw scene is showing, and frames since it ended
## (it replays after VIEWER_PAUSE).
const VIEWER_SCENES := ["SPD", "POUND", "SQUEEZE", "FACE RUB", "HEAD SLAM", "SLAM", "SUPLEX: BACK",
	"SUPLEX: DOWN", "SUPLEX: SPIN", "POWER SLAM", "PILEDRIVER", "GORILLA PRESS", "TAKEDOWN", "LIFT",
	"TACKLE GRIND", "TOSS PICK-UP", "TOSS"]
const VIEWER_PAUSE := 45
## The keyframed close-up throws (ThrowAnims) land with this (a first guess; not on a button yet).
const KEYFRAMED_HIT := {"damage": 10, "push": 5.0, "type": "lethal", "level": 2}
var _viewer_i := 0
var _viewer_wait := -1
## Training mode: the dummy (P2) breaking chain throws ("off", "all": always guesses the pick, or
## one button: "physical" / "guard" / "special", it always presses that one), and guarding.
const DUMMY_BREAKS := ["off", "all", "physical", "guard", "special"]
## Keith's Frigid Prison blizzards: {pos, owner, age}.
var blizzards: Array = []
## Genshin: Ren-enhu's flames {pos, owner, life, cool}; Gohoukyaku's feet {pos, owner, age};
## Gouraishyu's lightning to come {target, owner, at, shown}.
var flames: Array = []
var feet: Array = []
var strikes: Array = []
var dummy_break := "off"
var dummy_block := false
## Training mode's pause menu: the line picked.
const TRAINING_MENU := ["break", "guard", "reset", "resume"]
var _menu_i := 0
var _pause_shade: ColorRect
var _help: RichTextLabel
## Start (controller) or Esc: pauses the game and shows the controls.
var paused := false
## A clash in progress (the beam clash; the fight cloud later), or null. The game stops round it.
var clash: Clash = null
var _clash_layer: Node2D
var _clash_cpu := [-1, Vector2.ZERO, ""]  # The computer's pick this round: [frame, stick, button].
var _clash_k := 0.5  # Where the beams meet, 0 = at P1's mouth, 1 = at P2's.
var _clash_banner := ["", 0]  # The result, shown a while after the clash ends: [text, frames left].
## The beam clash's finishing hit, by the level it ended on (light, medium, heavy, finisher).
const CLASH_DAMAGE := [10, 15, 20, 30]
var _cloud_tex: Array[Texture2D] = []
var _cloud_at := Vector2.ZERO  # Where the fight cloud is.


func _ready() -> void:
	Engine.physics_ticks_per_second = 60
	var cam := Camera2D.new()
	# Centred: the health bars stand up the sides of the screen.
	cam.position = ARENA.get_center()
	cam.zoom = Vector2(ZOOM, ZOOM)
	add_child(cam)
	for i in 2:
		var f := Fighter.new()
		f.player = i
		add_child(f)
		fighters.append(f)
	fighters[0].opp = fighters[1]
	fighters[1].opp = fighters[0]
	fighters[1].modulate = Color(1.0, 0.82, 0.7)  # Tell them apart.
	_sky = Node2D.new()
	_sky.z_index = 10
	_sky.draw.connect(func(): military.draw_air(_sky))
	for i in range(1, 7):
		_cloud_tex.append(load("res://art/sideview/Fight Cloud/Cloud Fight%d.png" % i))
	_clash_layer = Node2D.new()
	_clash_layer.z_index = 11
	_clash_layer.draw.connect(func(): _draw_clash(_clash_layer))
	add_child(_clash_layer)
	military.main = self
	add_child(_sky)
	var hud := CanvasLayer.new()
	add_child(hud)
	# Pause screen: darkens the game behind the controls list.
	_pause_shade = ColorRect.new()
	_pause_shade.color = Color(0, 0, 0, 0.72)
	_pause_shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pause_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pause_shade.visible = false
	hud.add_child(_pause_shade)
	var font := SystemFont.new()
	font.font_names = PackedStringArray(["Segoe UI", "Arial", "Helvetica", "sans-serif"])
	font.font_weight = 600
	var bold := SystemFont.new()
	bold.font_names = font.font_names
	bold.font_weight = 800
	_bold = bold
	# The SPD side-view cut-in (under the health bars, over everything else).
	var cinematic := preload("res://cinematic.gd").new()
	cinematic.set_anchors_preset(Control.PRESET_FULL_RECT)
	cinematic.fighters = fighters
	cinematic.font = bold
	hud.add_child(cinematic)
	# Health bars and power gauges.
	var bars := preload("res://hud_bars.gd").new()
	bars.set_anchors_preset(Control.PRESET_FULL_RECT)
	bars.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bars.fighters = fighters
	bars.font = font
	hud.add_child(bars)
	# The small hint at the bottom while playing.
	_label = Label.new()
	_label.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_label.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_label.position.y -= 26
	_label.add_theme_font_override("font", font)
	_label.add_theme_font_size_override("font_size", 13)
	_label.add_theme_color_override("font_color", Color(1, 1, 1, 0.55))
	_label.text = "Start / Esc: pause + controls      F1: walk speeds"
	hud.add_child(_label)
	# The walk speed panel (F1): one big line per speed, the keys that change it beside it.
	_speed_panel = Label.new()
	_speed_panel.position = Vector2(400, 48)
	_speed_panel.size = Vector2(352, 0)
	_speed_panel.add_theme_font_override("font", bold)
	_speed_panel.add_theme_font_size_override("font_size", 20)
	_speed_panel.add_theme_constant_override("line_spacing", 6)
	var box := StyleBoxFlat.new()
	box.bg_color = Color(0.05, 0.05, 0.1, 0.85)
	box.border_color = Color(1.0, 0.85, 0.3)
	box.set_border_width_all(2)
	box.set_corner_radius_all(6)
	box.set_content_margin_all(14)
	_speed_panel.add_theme_stylebox_override("normal", box)
	_speed_panel.visible = false
	hud.add_child(_speed_panel)
	# The controls list on the pause screen: colour-coded by what each line is about.
	_help = RichTextLabel.new()
	_help.bbcode_enabled = true
	_help.position = Vector2(56, 60)
	_help.size = Vector2(1040, 560)
	_help.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_help.add_theme_font_override("normal_font", font)
	_help.add_theme_font_override("bold_font", bold)
	_help.add_theme_font_size_override("normal_font_size", 15)
	_help.add_theme_font_size_override("bold_font_size", 15)
	_help.add_theme_constant_override("line_separation", 3)
	_help.add_theme_constant_override("outline_size", 4)
	_help.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	_help.visible = false
	hud.add_child(_help)
	_select = preload("res://select.gd").new()
	_select.set_anchors_preset(Control.PRESET_FULL_RECT)
	_select.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_select.font = font
	_select.bold = bold
	hud.add_child(_select)
	_title = preload("res://title.gd").new()
	_title.set_anchors_preset(Control.PRESET_FULL_RECT)
	_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title.font = font
	_title.bold = bold
	hud.add_child(_title)
	_reset()


## How far in from the corners the fighters start: one floor grid square.
const START_IN := 32.0


func _reset() -> void:
	# Opposite corners, one floor grid square (START_IN) in: P1 top left, P2 bottom right.
	fighters[0].pos = ARENA.position + Vector2(START_IN, START_IN)
	fighters[1].pos = ARENA.end - Vector2(START_IN, START_IN)
	if mode == "debug":
		fighters[0].pos = ARENA.get_center()
	for f in fighters:
		f.hp = 100
		f.knock = Vector2.ZERO
		f.ice_shell = 0
		f.frozen = 0
		f.belt_rocks = 0
		f.belt_time = 0
		f.set_state("idle")
	shots.clear()
	holes.clear()
	slams.clear()
	_make_buildings()
	military.clear()
	shockwaves.clear()
	blizzards.clear()
	flames.clear()
	feet.clear()
	strikes.clear()
	for f in fighters:
		f.held_building = null
	if mode == "debug":
		buildings.clear()  # An empty arena: just him.
		_debug_anchor()
	if mode == "training":
		buildings.clear()
		fighters[0].pos = ARENA.get_center() + Vector2(-60, 0)
		fighters[1].pos = ARENA.get_center() + Vector2(60, 0)


## Debug: P2 is out of the game: not ticked, not drawn, and kept far off past where P1 faces
## (debug_face), so he faces that way and nothing of P2's can touch anything.
func _debug_anchor() -> void:
	if mode != "debug":
		return
	var p2 := fighters[1]
	p2.pos = fighters[0].pos + Vector2.from_angle(debug_face) * 5000.0
	p2.knock = Vector2.ZERO
	if p2.state != "idle":
		p2.set_state("idle")


## The cutaway viewer: left / right picks a throw scene, Physical replays it; each replays on its
## own VIEWER_PAUSE frames after it ends.
func _viewer_step() -> void:
	var step := int(_edge("p1_right", Input.is_action_pressed("p1_right"))) \
		- int(_edge("p1_left", Input.is_action_pressed("p1_left")))
	var replay := _edge("p1_physical", Input.is_action_pressed("p1_physical"))
	if step != 0:
		_viewer_i = posmod(_viewer_i + step, _viewer_scenes().size())
		replay = true
	var p1 := fighters[0]
	var p2 := fighters[1]
	if not replay and _viewer_wait < 0 and p1.state in ["idle", "walk"] and p2.state != "held" and p2.toss_t < 0:
		_viewer_wait = 0
	if _viewer_wait >= 0:
		_viewer_wait += 1
		if _viewer_wait >= VIEWER_PAUSE:
			replay = true
	if replay:
		_viewer_wait = -1
		_viewer_play(_viewer_scenes()[_viewer_i])


## The viewer's scenes: the built ones, then every keyframed close-up throw (ThrowAnims).
func _viewer_scenes() -> Array:
	var out: Array = VIEWER_SCENES.duplicate()
	for k in ThrowAnims.MOVES:
		out.append(ThrowAnims.MOVES[k]["name"])
	return out


## Sets up one throw scene for the cutaway viewer: P1 already in the throw, P2 in his hands.
func _viewer_play(scene: String) -> void:
	var p1 := fighters[0]
	var p2 := fighters[1]
	buildings.clear()
	shots.clear()
	_hitstop = 0
	for f in fighters:
		f.held_building = null
		f.knock = Vector2.ZERO
		f.hp = 100
		f.toss_t = -1
	var c := ARENA.get_center()
	p1.pos = c + Vector2(-60, 0)
	p2.pos = p1.pos + Vector2(22, 0)
	p1.dir = Vector2.RIGHT
	p2.dir = Vector2.LEFT
	p2.set_state("held")
	match scene:
		"SPD":
			p1.set_state("spd_throw")
		"POUND", "SQUEEZE", "FACE RUB", "HEAD SLAM":
			p1.set_state("spd_hold")
			p1.hold_kind = {"FACE RUB": "facerub", "HEAD SLAM": "headslam"}.get(scene, scene.to_lower())
			p1.chain_n = 1
		"SLAM", "TAKEDOWN", "LIFT", "POWER SLAM", "PILEDRIVER", "GORILLA PRESS", "SUPLEX: BACK", "SUPLEX: DOWN", "SUPLEX: SPIN":
			p1.set_state("spd_slam")
			p1.slam_kind = {"POWER SLAM": "powerslam", "GORILLA PRESS": "gorilla", "SUPLEX: BACK": "suplex_back",
				"SUPLEX: DOWN": "suplex_down", "SUPLEX: SPIN": "suplex_spin"}.get(scene, scene.to_lower())
			p1.chain_n = 1
			p1.chain_next = ""
		"TACKLE GRIND":
			p2.pos = Vector2(ARENA.end.x - Fighter.PUSH_R - 1.0, c.y)
			p1.pos = p2.pos + Vector2(-20, 0)
			p1.wall_normal = Vector2.LEFT
			p1.grind_dir = Vector2.DOWN
			p1.set_state("tackle_grind")
		"TOSS PICK-UP":
			p1.set_state("toss_aim")
			p1.grab_aim = Vector2.RIGHT
		"TOSS":
			p1.set_state("idle")
			_start_toss(p1, Vector2.RIGHT)
		_:
			# A keyframed close-up throw.
			for k in ThrowAnims.MOVES:
				if ThrowAnims.MOVES[k]["name"] == scene:
					p1.set_state("spd_slam")
					p1.slam_kind = "m_" + k
					p1.chain_n = 1
					p1.chain_next = ""


## The title screen: P1 picks the mode (up / down, then any attack button), then the character
## select.
func _title_step() -> void:
	var a := "p1_"
	var n: int = _title.MODES.size()
	if _edge(a + "down", Input.is_action_pressed(a + "down")):
		_title.choice = (_title.choice + 1) % n
	if _edge(a + "up", Input.is_action_pressed(a + "up")):
		_title.choice = (_title.choice + n - 1) % n
	var pick := false
	for b in ["physical", "ranged", "special"]:
		if _edge(a + b, Input.is_action_pressed(a + b)):
			pick = true
	if pick:
		_start_mode(["pvp", "cpu", "debug", "cutaways", "training"][_title.choice])


func _start_mode(m: String) -> void:
	mode = m
	p2_mode = {"pvp": 3, "cpu": 2, "debug": 0, "cutaways": 0, "training": 0}[m]
	dummy_break = "off"
	dummy_block = false
	_viewer_i = 0
	_viewer_wait = VIEWER_PAUSE  # (The first scene starts straight away.)
	infinite_energy = m == "debug"  # (F2 still turns it off.)
	debug_face = 0.0
	titling = false
	selecting = true
	_select.picked = [false, false]
	_select.solo = m == "debug"


func _physics_process(_delta: float) -> void:
	_frame += 1
	_function_keys()
	if titling:
		_title_step()
		return
	if selecting:
		_select_step()
		return
	if paused:
		if mode == "training":
			_training_menu_step()
		return
	if mode == "cutaways":
		_viewer_step()
	if slow and _frame % 4 != 0:
		return
	_update_sparks()
	if clash != null:
		_clash_step()
		return
	if _clash_banner[1] > 0:
		_clash_banner[1] -= 1
	if _hitstop > 0:
		_hitstop -= 1
		# Presses made during the freeze still count: remembered (with the stick at the time)
		# and used on the first frame after it.
		for p in (0 if mode == "cutaways" else 2 if p2_mode == 3 else 1):
			var r := _read(p)
			if r[1] != "":
				_pending[p] = [r[1], r[0]]
			fighters[p].record_stick(r[0], relative and (p == 0 or p2_mode == 3))
		return
	var p1 := _read(0)
	if mode == "cutaways":
		p1 = [Vector2.ZERO, "", false, false, false, false]  # (Its buttons drive the viewer instead.)
	var p2 := _read(1) if p2_mode == 3 else _cpu()
	for p in 2:
		var now: Array = p1 if p == 0 else p2
		if not _pending[p].is_empty() and now[1] == "":
			now[1] = _pending[p][0]
			if now[0] == Vector2.ZERO:
				now[0] = _pending[p][1]
		_pending[p] = []
	p1[1] = _bullet_stop(fighters[0], p1[1])
	p2[1] = _bullet_stop(fighters[1], p2[1])
	fighters[0].tick(p1[0], p1[1], p1[2], p1[3], relative, p1[4], p1[5])
	if mode != "debug":
		fighters[1].tick(p2[0], p2[1], p2[2], p2[3], relative and p2_mode == 3, p2[4], p2.size() > 5 and p2[5])
	for f in fighters:
		if f.held_building != null:
			_building_throw(f)
		else:
			_specials(f)
	# Safety net: someone held by a fighter who isn't throwing any more is let go.
	for f in fighters:
		if f.state == "held" and not f.opp.is_throwing() and f.toss_t < 0:
			f.set_state("idle")
	if not _throwing():
		_push_apart()
	_barrier_push()
	for f in fighters:
		f.pos = f.pos.clamp(ARENA.position + Vector2.ONE * Fighter.PUSH_R, ARENA.end - Vector2.ONE * Fighter.PUSH_R)
	_debug_anchor()
	military.update()
	_update_tossed()
	_building_blocks()
	_melee_hits()
	_building_melee()
	military.melee()
	_update_shockwaves()
	_update_blizzards()
	_update_genshin()
	_update_buildings()
	_belt_hits()
	_update_holes()
	_update_slams()
	_update_blades()
	_update_beams()
	_update_shots()


## Hitstop for a hit on a kaiju: damage x attack level (never shortens one already running).
func _stop_kaiju(damage: float, level: int) -> void:
	_hitstop = maxi(_hitstop, mini(int(damage * level), HITSTOP_PER_LEVEL * level))


func _stop_hit(h: Dictionary) -> void:
	_stop_kaiju(float(h.get("damage", 0)), Fighter.level_of(h))


## (Throws have no hitstop: the pummel, the SPD, the toss and the Tackle. A cutaway or the throw's
## own animation takes that time.)
## Hitstop for hitting anything that isn't a kaiju: HITSTOP_THING, or none for a level 0 attack
## (like the shockwave).
func _stop_thing(level := 1) -> void:
	if level <= 0:
		return
	_hitstop = maxi(_hitstop, HITSTOP_THING)


## Gravity Bullet: while one of yours is still flying, pressing Ranged stops it where it is
## (instead of anything else Ranged would do). Returns the press with that Ranged used up.
func _bullet_stop(f: Fighter, pressed: String) -> String:
	# Not while dashing: then Ranged is always the attack out of the dash.
	if pressed != "ranged" or f.is_dashing():
		return pressed
	for b in shots:
		if b["owner"] == f and b["kind"] == "bullet" and not b.get("placed", false):
			b["vel"] = Vector2.ZERO
			b["placed"] = true
			b["level"] = 1
			b["damage"] = Fighter.BULLET_HIT["placed_damage"]
			b["life"] = Fighter.BULLET_PLACED_FRAMES
			_burst(b["pos"], Color(1.0, 0.5, 0.9), 8)
			# Placing it ties him up for a moment, unless he's busy with something else.
			if f.state in ["bullet", "idle", "walk"]:
				f.set_state("bullet_place")
			return ""
	return pressed


## Gravity Bullet steering: the owner's stick, sideways to the bullet's path, bends it that way,
## up to BULLET_STEER_MAX off the line it was fired on.
func _steer_bullet(b: Dictionary) -> void:
	var owner: Fighter = b["owner"]
	var heading: Vector2 = b["vel"].normalized()
	var side: float = owner.last_stick.dot(Vector2(-heading.y, heading.x))
	if absf(side) < 0.3:
		return
	var step := signf(side) * Fighter.BULLET_STEER
	var turn: float = clampf(b["turn"] + step, -Fighter.BULLET_STEER_MAX, Fighter.BULLET_STEER_MAX)
	b["vel"] = b["vel"].rotated(turn - b["turn"])
	b["turn"] = turn


func _throwing() -> bool:
	return fighters.any(func(f): return f.state == "held")


## What moves create, on the frame they create it (sf has just been advanced by tick).
func _specials(f: Fighter) -> void:
	var m: Dictionary = Fighter.MOVES.get(f.state, {})
	var at: int = m.get("spawn_at", m.get("install_at", -1))
	var now := f.sf == at
	match f.state:
		"exploder", "fire_barrage":
			# The barrage: one fireball every EXPLODER_GAP frames, each thrown a little off the
			# line to the opponent so the stream wavers.
			var k: int = f.exploder_t
			if k >= 0 and k % Fighter.EXPLODER_GAP == 0 and k / Fighter.EXPLODER_GAP < f.exploder_shots:
				var n: int = k / Fighter.EXPLODER_GAP
				var last: bool = n == f.exploder_shots - 1 and f.exploder_shots > 1  # (A lone tap: no knockdown.)
				var spread: float = Fighter.EXPLODER_SPREADS[f.exploder_spread]
				var wobble: float = Fighter.EXPLODER_WOBBLE[n % Fighter.EXPLODER_WOBBLE.size()]
				var aim: Vector2 = f.aim_dir.rotated(deg_to_rad(wobble * spread))
				_add_shot(f, f.pos + f.aim_dir * 26, aim * Fighter.EXPLODER_SPEED, 2, "fire", 7.0,
					Fighter.EXPLODER_LAST_DAMAGE if last else Fighter.EXPLODER_DAMAGE, last, 0, 90)
				shots[-1]["push"] = 0.6 if not last else 6.0
		"weak_shot":
			# Pressure Dust: a small, very slow, free shot.
			if now:
				_add_shot(f, f.pos + f.dir * 24, f.dir * 2.2, 1, "dust", 5.0, 10, false, 0, 200)
		"breath":
			if now:
				_spawn_shot(f, shot_level)
		"hammer":
			if now:
				# Two rocks, one either side of the clap point; one shared "hit" so it only lands once.
				var right := Vector2(-f.dir.y, f.dir.x)
				# On the opponent, but never closer than the minimum distance.
				var center := f.opp.pos if f.pos.distance_to(f.opp.pos) >= Fighter.HAMMER_DISTANCE 					else f.pos + f.dir * Fighter.HAMMER_DISTANCE
				var hit := {"done": false}
				for side in [-1.0, 1.0]:
					slams.append({"center": center, "owner": f, "age": 0, "hit": hit,
						"start": center + right * side * Fighter.HAMMER_SPREAD - f.dir * 10.0,
						"ctrl": center + right * side * Fighter.HAMMER_SPREAD * 0.9 + f.dir * 45.0})
		"frigid_lance":
			if now:
				_add_shot(f, f.pos + f.dir * 26, f.dir * 7.0, 2, "icicle", 6.0, 8, false, 0, 100)
		"frigid_spear":
			if now:
				_add_shot(f, f.pos + f.dir * 26, f.dir * 6.0, 3, "ice_spear", 8.0, 8, true, 0, 120)
				shots[-1]["pin"] = true  # Pins them to the wall (flung like a toss), then they bounce back.
		"frigid_spine":
			if now:
				f.belt_wheel = false
				f.belt_rocks = Fighter.BELT_ROCKS
				f.belt_time = Fighter.SPINE_FRAMES
				f.belt_ice = true
				_burst(f.pos, Color(0.7, 0.95, 1.0), 14)
		"frigid_prison":
			if now:
				blizzards.append({"pos": f.opp.pos, "owner": f, "age": 0})
		"frigid_shell":
			if now:
				f.ice_shell = Fighter.SHELL_FRAMES
				_burst(f.pos, Color(0.7, 0.95, 1.0), 18)
		"blizzard_tooth":
			if now:
				_add_shot(f, f.pos + f.dir * 30, f.dir * 3.5, 4, "ice_dragon", 16.0, 20, true, 0, 260)
				shots[-1]["home"] = 0.05  # It hunts them down.
		"kikakon":
			if now:
				_add_shot(f, f.pos + f.dir * 24, f.dir * 4.2, 2, "ghost", 8.0, 8, false, 0, 150)
				shots[-1]["home"] = 0.02  # A ghost: it drifts after them a little.
		"ren_enhu":
			if now:
				for fl in flames.duplicate():
					if fl["owner"] == f:
						flames.erase(fl)
				for i in Fighter.FLAME_COUNT:
					var spot: Vector2 = f.pos + Vector2.from_angle(f.dir.angle() + i * TAU / Fighter.FLAME_COUNT) * Fighter.FLAME_RING
					flames.append({"pos": spot.clamp(ARENA.position + Vector2.ONE * 12, ARENA.end - Vector2.ONE * 12),
						"owner": f, "life": Fighter.FLAME_FRAMES, "cool": 0})
				f.flames_t = Fighter.FLAME_FRAMES
		"gohoukyaku":
			if now:
				feet.append({"pos": f.opp.pos, "owner": f, "age": 0})
		"kingourun":
			if now:
				f.belt_rocks = 4
				f.belt_time = Fighter.KINGOU_FRAMES
				f.belt_ice = false
				f.belt_wheel = true
				_burst(f.pos, Color(1.0, 0.85, 0.3), 14)
		"gouraishyu":
			if now:
				_add_shot(f, f.pos + f.dir * 24, f.dir * 5.0, 2, "bead", 7.0, 4, false, 0, 120)
				shots[-1]["bead"] = true
		"jyuubakusatsu":
			if now:
				_add_shot(f, f.pos + f.dir * 24, f.dir * 6.0, 2, "talisman", 8.0, 6, false, 0, 120)
				shots[-1]["talisman"] = true
		"additional_blow":
			# Four kanji blasts on them (the last knocks them down).
			f.talisman_hit = 0
			var nth := Fighter.BLOW_AT.find(f.sf)
			if nth >= 0 and not f.opp.state in ["down", "held"]:
				if nth == Fighter.BLOW_AT.size() - 1:
					f.opp.take_hit((f.opp.pos - f.pos).normalized(), Fighter.BLOW_LAST, true)
				else:
					_hurt_held(f.opp, Fighter.BLOW_HIT)
					f.opp.stun_frames = maxi(f.opp.stun_frames, 30)
				_burst(f.opp.pos, Color(1.0, 0.4, 0.3), 16)
		"g_cracker":
			if now:
				_add_shot(f, f.pos + f.dir * 26, f.dir * 4.5, 2, "gcracker", 9.0, 8, false, 0, 140)
				shots[-1]["split_at"] = 34  # Splits into sparks partway across.
		"plasma_cannon":
			if now:
				_add_shot(f, f.pos + f.dir * 28, f.dir * 5.0, 3, "plasma", 12.0, 14, true, 0, 140)
		"boost_arm", "double_boost":
			if now:
				var side := Vector2(-f.dir.y, f.dir.x) * (10.0 if f.state == "boost_arm" else -10.0)
				_add_shot(f, f.pos + f.dir * 26 + side, f.dir * 6.5, 2, "fist", 9.0, 10, false, 0, 110)
				shots[-1]["boost"] = true  # Its hit lets the Pile Bunker drag them in.
		"pile_bunker":
			# If the Boost Arm fist hit them just now: dragged in to him and impaled. (Otherwise it's
			# a short stab: the move's own hit.)
			var v := f.opp
			if f.sf == 1 and f.boost_hit > 0 and not v.state in ["down", "held"] and f.pos.distance_to(v.pos) < 320.0:
				f.pile_pull = true
				f.has_hit = true
				v.set_state("held")
				v.knock = Vector2.ZERO
			if f.pile_pull and v.state == "held":
				v.pos = v.pos.lerp(f.pos + f.dir * 26, 0.3)
				if f.sf >= Fighter.PILE_PULL:
					f.pile_pull = false
					v.set_state("idle")
					v.take_hit(f.dir, Fighter.PILE_HIT, true)
					_burst(v.pos, Color(1.0, 0.85, 0.5), 26)
					_stop_hit(Fighter.PILE_HIT)
			elif f.pile_pull:
				f.pile_pull = false
		"all_range":
			if now:
				for i in 8:
					var a := (i - 3.5) * 0.32
					_add_shot(f, f.pos + f.dir * 22, f.dir.rotated(a) * 3.8, Fighter.MISSILE_LEVEL, "missile", 6.0,
						Fighter.MISSILE_DAMAGE, false, 0, 170)
					shots[-1]["home"] = Fighter.MISSILE_HOMING
		"missiles":
			# Gates-style volley: fanned out of his front, each turning toward the opponent.
			if now:
				var side := Vector2(-f.dir.y, f.dir.x)
				for i in Fighter.MISSILES:
					var a := (i - (Fighter.MISSILES - 1) / 2.0) * 0.6
					_add_shot(f, f.pos + f.dir * 24 + side * a * 18.0, f.dir.rotated(a) * Fighter.MISSILE_SPEED,
						Fighter.MISSILE_LEVEL, "missile", 6.0, Fighter.MISSILE_DAMAGE, false, 0, 150)
					shots[-1]["home"] = Fighter.MISSILE_HOMING
		"bullet":
			if now:
				_add_shot(f, f.pos + f.dir * 30, f.dir * 3.0, 3, "bullet", 13.0, Fighter.BULLET_HIT["damage"], true, 0, 160)
				shots[-1]["turn"] = 0.0  # How far it has been steered off its starting line.
		"grab_throw":
			# The grab (Grab): hold them while the thrower aims (fighter.gd sets
			# grab_aim from the stick, 8 ways), then toss them that way: about 100 px, or into a
			# wall if one is that close.
			if f.opp.state == "held":
				if f.sf < Fighter.GRAB_AIM_FRAMES + Fighter.GRAB_HURL_FRAMES:  # Aiming, then the cut-in.
					f.opp.pos = f.pos + f.dir * 14
				else:
					var lo := ARENA.position + Vector2.ONE * Fighter.PUSH_R
					var hi := ARENA.end - Vector2.ONE * Fighter.PUSH_R
					var flying: int = f.sf - Fighter.GRAB_AIM_FRAMES - Fighter.GRAB_HURL_FRAMES
					var speed := Fighter.GRAB_THROW_SPEED - Fighter.GRAB_THROW_FRICTION * flying
					var p := f.opp.pos + f.grab_aim * maxf(speed, 0.0)
					var hit_wall := p.x <= lo.x or p.x >= hi.x or p.y <= lo.y or p.y >= hi.y
					f.opp.pos = p.clamp(lo, hi)
					# A building in the way: like a wall, and the building takes the hit too.
					var bld = _building_at(f.opp.pos, Fighter.PUSH_R)
					if bld != null:
						_damage_building(bld, BUILDING_IMPACT)
						hit_wall = true
					if hit_wall:
						f.opp.take_hit(-f.grab_aim, Fighter.GRAB_SLAM, true)
						_burst(f.opp.pos + f.grab_aim * 10, Color(0.8, 0.9, 1.0), 24)
					elif speed <= 0.0:
						# Out of speed short of a wall: they land, knocked down.
						f.opp.take_hit(f.grab_aim, Fighter.TOSS_LAND, true)
						_burst(f.opp.pos, Color(0.75, 0.7, 0.6), 14)
		"belt":
			if now:
				f.belt_ice = false
				f.belt_wheel = false
				f.belt_rocks = Fighter.BELT_ROCKS
				f.belt_time = Fighter.BELT_FRAMES
				_burst(f.pos, Color(0.75, 0.72, 0.68), 14)
		"toss", "toss_all":
			if now:
				var rocks := f.belt_positions()
				var count := 1 if f.state == "toss" else rocks.size()
				for i in count:
					_add_shot(f, rocks[i], (f.opp.pos - rocks[i]).normalized() * 5.5, 2, "icicle" if f.belt_ice else "rock", 5.0, 5, false, 0)
				f.belt_rocks -= count
		"gravity":
			if now:
				holes.append({"pos": f.opp.pos, "owner": f, "age": 0})
		"tackle_carry":
			# Shove the victim straight on, slowing down, for as long as Dash is held (B can be let
			# go). Reaching a wall grinds them along it. B again slams them (the SPD); Physical, or
			# letting go of Dash, starts the pummel.
			if f.opp.state != "held":
				f.set_state("idle")
				return
			var v := f.opp
			# Special (B) again: straight into the SPD's slam on whoever he's carrying.
			if f.pressed_now == "special":
				f.set_state("spd_throw")
				return
			# Physical: pummel them (like from the Grab's aim).
			if f.pressed_now in ["physical", "grab"]:
				f.set_state("pummel")
				return
			# Let go of Dash: straight into the pummel (the toss and the slam come out of that).
			if not f.dash_down:
				f.set_state("pummel")
				return
			# Hitting them takes the speed out of it: friction slows the shove down.
			var speed := maxf(Fighter.TACKLE_CARRY_MIN, Fighter.TACKLE_CARRY_START - Fighter.TACKLE_CARRY_FRICTION * f.sf)
			v.pos += f.tackle_dir * speed
			var lo := ARENA.position + Vector2.ONE * Fighter.PUSH_R
			var hi := ARENA.end - Vector2.ONE * Fighter.PUSH_R
			var hit_x := v.pos.x <= lo.x or v.pos.x >= hi.x
			var hit_y := v.pos.y <= lo.y or v.pos.y >= hi.y
			v.pos = v.pos.clamp(lo, hi)
			f.pos = v.pos - f.tackle_dir * 20.0
			# Shoved into a building: both take the hit, and the carry ends.
			var bld = _building_at(v.pos, Fighter.PUSH_R)
			if bld != null:
				_damage_building(bld, BUILDING_IMPACT)
				v.take_hit(f.tackle_dir, Fighter.GRAB_SLAM, true)
				_burst(v.pos, Color(0.8, 0.75, 0.65), 18)
				f.set_state("idle")
				return
			if hit_x or hit_y:
				# Grind along the wall, the way the charge was already leaning.
				f.wall_normal = Vector2(-signf(f.tackle_dir.x), 0) if hit_x else Vector2(0, -signf(f.tackle_dir.y))
				var along := Vector2(0, 1) if hit_x else Vector2(1, 0)
				f.grind_dir = along if f.tackle_dir.dot(along) >= 0.0 else -along
				f.set_state("tackle_grind")
				_burst(v.pos, Color(1, 0.8, 0.4), 18)  # (No hitstop: no damage yet.)
		"tackle_grind":
			var v := f.opp
			var lo := ARENA.position + Vector2.ONE * Fighter.PUSH_R
			var hi := ARENA.end - Vector2.ONE * Fighter.PUSH_R
			v.pos = (v.pos + f.grind_dir * Fighter.TACKLE_GRIND_SPEED).clamp(lo, hi)
			f.pos = v.pos + f.wall_normal * 20.0
			# Sparks off the wall, and chip damage.
			_burst(v.pos - f.wall_normal * 10, Color(1, 0.75, 0.3), 3)
			if f.sf % Fighter.TACKLE_GRIND_EVERY == 0:
				v.hurt(1.0, "aggravated")  # Ground against the wall: permanent.
			if f.sf >= Fighter.TACKLE_GRIND_FRAMES:
				v.take_hit(f.wall_normal, Fighter.TACKLE_FLING, true)
				_burst(v.pos, Color(1, 0.85, 0.5), 22)
				f.set_state("idle")
		"pummel":
			# Held in front: PUMMEL_HITS punches on their own. Physical + a direction tosses them
			# that way; Special (B) slams them (the SPD). Neither by PUMMEL_DONE: let go.
			if f.opp.state != "held":
				f.set_state("idle")
				return
			f.opp.pos = f.pos + f.dir * 18
			var k: int = f.sf - Fighter.PUMMEL_FIRST
			if k >= 0 and k % Fighter.PUMMEL_EVERY == 0 and k / Fighter.PUMMEL_EVERY < Fighter.PUMMEL_HITS:
				f.pummel_hits += 1
				f.opp.hurt(Fighter.PUMMEL_HIT["damage"], Fighter.PUMMEL_HIT["type"])
				shockwave(f.opp.pos, [])
				f.opp.hurt_flash = 8
				_burst(f.opp.pos - f.dir * 6, Color(1, 0.9, 0.6), 10)
			# (Not on its first frame: the press that started the pummel doesn't count.)
			var choosing: bool = f.sf > 0
			if choosing and f.pressed_now == "special":
				f.set_state("spd_throw")
			elif choosing and f.pressed_now in ["physical", "grab"] and f.last_stick != Vector2.ZERO:
				_start_toss(f, Fighter.snap8(f.last_stick))
			elif f.sf >= Fighter.PUMMEL_DONE:
				f.set_state("idle")
				f.opp.take_hit(f.dir, Fighter.PUMMEL_RELEASE, false)
		"spd_throw":
			# The victim rides along in the thrower's hands, then gets slammed.
			if f.opp.state == "held":
				f.opp.pos = f.pos + f.dir * 6
				if f.sf == Fighter.SPD_IMPACT:
					_chain_slam(f, Fighter.SPD_HIT)
				elif f.chain_next != "" and f.sf >= Fighter.SPD_IMPACT + Fighter.CHAIN_SETTLE:
					_chain_begin(f)
		"toss_aim":
			# The chain's toss: held overhead while he aims (grab_aim, from the stick), then thrown.
			if f.opp.state == "held":
				f.opp.pos = f.pos + f.dir * 4
				if f.sf >= Fighter.TOSS_PICKUP + Fighter.TOSS_AIM:
					var v := f.opp
					_start_toss(f, f.grab_aim)
					v.toss_overhead = true
			elif f.sf >= Fighter.TOSS_PICKUP + Fighter.TOSS_AIM:
				f.set_state("idle")
		"spd_slam":
			# One of the chain's own slams (SLAM / SUPLEX): they ride along in his hands, then land.
			if f.opp.state == "held":
				f.opp.pos = f.pos + f.dir * 8
				if f.sf == f.slam_land():
					_chain_slam(f, Fighter.SLAM_HITS.get(f.slam_kind, KEYFRAMED_HIT))
				elif f.chain_next != "" and f.sf >= f.slam_land() + Fighter.CHAIN_SETTLE:
					_chain_begin(f)
			if f.state == "spd_slam" and f.sf >= maxi(Fighter.SLAM_FRAMES, f.slam_land() + Fighter.CHAIN_SETTLE):
				f.set_state("idle")
		"spd_hold":
			# A chain hold: they're held in front, hit on HOLD_HIT_AT. The last hit settles what
			# was picked during it (HOLD_CHOICES): the chain goes on into a slam or the toss when
			# the hold ends, or the victim guessed it (BREAK: on their feet), or nothing was picked
			# (or it would knock them out): knocked down, let go.
			if f.opp.state == "held":
				f.opp.pos = f.pos + f.dir * 14
				var h: Dictionary = Fighter.HOLD_HITS[f.hold_kind]
				var v := f.opp
				var nth := Fighter.HOLD_HIT_AT.find(f.sf)
				if nth >= 0:
					_burst(v.pos - f.dir * 4, Color(1, 0.9, 0.6), 12)
					shockwave(v.pos, [])
					if nth < Fighter.HOLD_HIT_AT.size() - 1:
						_hurt_held(v, h)
					else:
						var pick: String = Fighter.HOLD_CHOICES.get(f.spd_choice, "")
						_dummy_guess(f)
						if pick != "" and v.spd_guess == f.spd_choice:
							v.take_hit(f.dir, h, false)
							f.spd_result = "break"
							f.set_state("idle")
						elif pick == "" or (Fighter.CHAIN_KO_STOP and v.hp <= int(h["damage"])):
							v.take_hit(f.dir, h, true)  # (He's still holding: knocked down as he lets go.)
						else:
							_hurt_held(v, h)
				if f.state == "spd_hold" and f.sf >= Fighter.HOLD_FRAMES and v.state == "held":
					var pick: String = Fighter.HOLD_CHOICES.get(f.spd_choice, "")
					if pick == "toss":
						_chain_toss(f)
					else:
						f.set_state("spd_slam")
						f.slam_kind = pick
			if f.state == "spd_hold" and f.sf >= Fighter.HOLD_FRAMES:
				f.set_state("idle")


## A chain throw's slam lands (the SPD's, or a SLAM / SUPLEX): hit h, then what was picked during
## it (SPD_CHOICES: a hold or the toss) straight away; unless the victim guessed it (BREAK: the slam
## still hurts, but they're on their feet), or nothing was picked, or it would knock them out
## (knocked down; he lets go).
func _chain_slam(f: Fighter, h: Dictionary) -> void:
	var v := f.opp
	var pick: String = f.chain_choices().get(f.spd_choice, "")
	if pick == "" and f.state == "spd_slam" and f.slam_kind in ["takedown", "lift"]:
		# The Tackle's two always go on: the takedown into the pound, the lift into the SLAM,
		# unless something else was picked.
		pick = "pound" if f.slam_kind == "takedown" else "slam"
	_burst(v.pos + f.dir * 24, Color(1, 0.85, 0.5), 30)
	_burst(v.pos + f.dir * 24, Color(0.7, 0.65, 0.6), 16)
	_dummy_guess(f)
	if f.spd_choice != "" and v.spd_guess == f.spd_choice:
		v.take_hit(f.dir, h, false)
		v.pos = f.pos + f.dir * 30
		f.spd_result = "break"
		f.set_state("idle")
	elif pick == "" or (Fighter.CHAIN_KO_STOP and v.hp <= int(h["damage"])):
		v.take_hit(f.dir, h, true)
		v.pos = f.pos + f.dir * 30
		f.set_state("idle")  # Free straight after the slam.
	else:
		# They stay in his hands, lying where they hit, while it settles; then the next part.
		_hurt_held(v, h)
		f.chain_next = pick


## The chain's next part, once a slam has settled: the hold or the toss that was picked.
func _chain_begin(f: Fighter) -> void:
	var pick := f.chain_next
	f.chain_next = ""
	if pick == "toss":
		_chain_toss(f)
	elif Fighter.SLAM_LAND.has(pick):  # (One of the chain's slams.)
		f.set_state("spd_slam")
		f.slam_kind = pick
	else:
		f.set_state("spd_hold")
		f.hold_kind = pick


## The chain's toss: he picks them up (toss_aim), aims it top-down, then throws (see "toss_aim").
## It starts pointing the way the stick was when it was picked (or straight ahead).
func _chain_toss(f: Fighter) -> void:
	var way: Vector2 = f.last_stick if f.last_stick != Vector2.ZERO else f.spd_toss_dir
	f.set_state("toss_aim")
	f.grab_aim = Fighter.snap8(way) if way != Vector2.ZERO else Fighter.snap8(f.dir)


## Training mode: a line between the two, the distance (centre to centre, what the game measures)
## over it, coloured by what Ranged gives at that distance:
##   red: under BARRIER_BREAK_RANGE (Barrier Break with toward held, else the Strong attack);
##   orange: under STRONG_RANGE (the Strong attack: the up-close normal);
##   yellow: projectile range;
##   green: HAMMER_DISTANCE or more (the Meteor Hammer can come out too).
func _draw_distance() -> void:
	var a := fighters[0].pos
	var b := fighters[1].pos
	var d := a.distance_to(b)
	var col := Color(0.3, 0.9, 0.4)
	var what := "projectiles, Meteor Hammer"
	if d < Fighter.BARRIER_BREAK_RANGE:
		col = Color(1.0, 0.25, 0.25)
		what = "Strong (toward: Barrier Break)"
	elif d < Fighter.STRONG_RANGE:
		col = Color(1.0, 0.6, 0.15)
		what = "Strong"
	elif d < Fighter.HAMMER_DISTANCE:
		col = Color(1.0, 0.9, 0.2)
		what = "projectiles"
	draw_line(a, b, Color(0, 0, 0, 0.6), 4.0)
	draw_line(a, b, col, 2.0)
	if _bold:
		var mid := (a + b) * 0.5 + Vector2(0, -34)  # (Above their heads.)
		var txt := "%d  %s" % [roundi(d), what]
		draw_string_outline(_bold, mid + Vector2(-80, 0), txt, HORIZONTAL_ALIGNMENT_CENTER, 160, 9, 3, Color(0, 0, 0, 0.9))
		draw_string(_bold, mid + Vector2(-80, 0), txt, HORIZONTAL_ALIGNMENT_CENTER, 160, 9, col)


## Keith's Frigid Prison: a blizzard where they were; still in it PRISON_FREEZE_AT frames later,
## they're frozen solid (a long stun).
func _update_blizzards() -> void:
	for b in blizzards.duplicate():
		b["age"] += 1
		var v: Fighter = b["owner"].opp
		if b["age"] == Fighter.PRISON_FREEZE_AT and v.pos.distance_to(b["pos"]) < Fighter.PRISON_R + Fighter.HURT_R \
				and not v.state in ["down", "held"]:
			v.take_hit(Vector2.ZERO, Fighter.PRISON_HIT, false)
			v.frozen = int(Fighter.PRISON_HIT["stun"])
			_burst(v.pos, Color(0.75, 0.95, 1.0), 24)
		if b["age"] >= Fighter.PRISON_FREEZE_AT + 24:
			blizzards.erase(b)


## Genshin's set pieces: Ren-enhu's flames (burn whoever touches them, now and then), Gohoukyaku's
## foot (stamps down on where they were), Gouraishyu's lightning (strikes them a moment after the
## beads hit).
func _update_genshin() -> void:
	for fl in flames.duplicate():
		fl["life"] -= 1
		fl["cool"] = maxi(fl["cool"] - 1, 0)
		var v: Fighter = fl["owner"].opp
		if fl["cool"] == 0 and v.pos.distance_to(fl["pos"]) < Fighter.FLAME_R + Fighter.HURT_R and not v.state in ["down", "held"]:
			v.take_hit((v.pos - fl["pos"]).normalized(), Fighter.FLAME_HIT, false)
			_burst(fl["pos"], Color(1.0, 0.55, 0.15), 8)
			fl["cool"] = 30
		if fl["life"] <= 0:
			flames.erase(fl)
	for ft in feet.duplicate():
		ft["age"] += 1
		var v: Fighter = ft["owner"].opp
		if ft["age"] == Fighter.FOOT_DELAY:
			_burst(ft["pos"], Color(0.8, 0.7, 0.55), 22)
			if v.pos.distance_to(ft["pos"]) < Fighter.FOOT_R + Fighter.HURT_R and not v.state in ["down", "held"]:
				v.take_hit((v.pos - ft["pos"]).normalized() if v.pos != ft["pos"] else Vector2.DOWN, Fighter.FOOT_HIT, true)
				_stop_hit(Fighter.FOOT_HIT)
		if ft["age"] >= Fighter.FOOT_DELAY + 14:
			feet.erase(ft)
	for st in strikes.duplicate():
		if st["shown"] < 0 and _frame >= st["at"]:
			var v: Fighter = st["target"]
			if not v.state in ["down", "held"]:
				v.take_hit(Vector2.DOWN, Fighter.LIGHTNING_HIT, true)
				_stop_hit(Fighter.LIGHTNING_HIT)
			_burst(v.pos, Color(1.0, 1.0, 0.6), 24)
			st["shown"] = 0
			st["pos"] = v.pos
		elif st["shown"] >= 0:
			st["shown"] += 1
			if st["shown"] > 10:
				strikes.erase(st)


## Training mode: the dummy's guess against P1's chain throw, just before it's checked: always the
## pick ("all"), always one button, or none.
func _dummy_guess(f: Fighter) -> void:
	if mode != "training" or f != fighters[0]:
		return
	match dummy_break:
		"off":
			f.opp.spd_guess = ""
		"all":
			f.opp.spd_guess = f.spd_choice
		_:
			f.opp.spd_guess = dummy_break


## A hit on someone still being held (a throw's middle hits): the damage, the gauge it builds and
## the flash, but they stay held.
func _hurt_held(v: Fighter, h: Dictionary) -> void:
	v.hurt(float(h["damage"]), h.get("type", "bashing"))
	v.energy = minf(v.energy + float(h["damage"]) * Fighter.ENERGY_PER_DAMAGE, v.energy_cap())
	v.hurt_flash = 8


## The toss: he lets go (and is free at once); they fly off on their own the way he aimed,
## slowing, until a wall or a building (GRAB_SLAM, and the building takes the hit) or until they
## run out of speed and land (TOSS_LAND).
func _start_toss(f: Fighter, way: Vector2) -> void:
	f.opp.toss_overhead = false
	f.opp.toss_dir = way
	f.opp.toss_t = 0
	f.opp.toss_preview = _toss_preview(f.opp, way)
	f.set_state("idle")


## Where a toss will end, worked out the same way _update_tossed flies it (for the cutaway):
## [distance flown, "wall" / "building" / "land"].
func _toss_preview(v: Fighter, way: Vector2) -> Array:
	var lo := ARENA.position + Vector2.ONE * Fighter.PUSH_R
	var hi := ARENA.end - Vector2.ONE * Fighter.PUSH_R
	var p := v.pos
	var dist := 0.0
	for t in 200:
		var speed := Fighter.GRAB_THROW_SPEED - Fighter.GRAB_THROW_FRICTION * t
		var q := p + way * maxf(speed, 0.0)
		var wall := q.x <= lo.x or q.x >= hi.x or q.y <= lo.y or q.y >= hi.y
		q = q.clamp(lo, hi)
		dist += p.distance_to(q)
		p = q
		if _building_at(p, Fighter.PUSH_R) != null:
			return [dist, "building"]
		if wall:
			return [dist, "wall"]
		if speed <= 0.0:
			return [dist, "land"]
	return [dist, "land"]


func _update_tossed() -> void:
	for v in fighters:
		if v.toss_t < 0 or v.state != "held":
			continue
		var lo := ARENA.position + Vector2.ONE * Fighter.PUSH_R
		var hi := ARENA.end - Vector2.ONE * Fighter.PUSH_R
		var speed := Fighter.GRAB_THROW_SPEED - Fighter.GRAB_THROW_FRICTION * v.toss_t
		v.toss_t += 1
		var p := v.pos + v.toss_dir * maxf(speed, 0.0)
		var hit_wall := p.x <= lo.x or p.x >= hi.x or p.y <= lo.y or p.y >= hi.y
		v.pos = p.clamp(lo, hi)
		var bld = _building_at(v.pos, Fighter.PUSH_R)
		if bld != null:
			_damage_building(bld, BUILDING_IMPACT)
			hit_wall = true
		if hit_wall:
			v.take_hit(-v.toss_dir, Fighter.GRAB_SLAM, true)
			_burst(v.pos + v.toss_dir * 10, Color(0.8, 0.9, 1.0), 24)
		elif speed <= 0.0:
			v.take_hit(v.toss_dir, Fighter.TOSS_LAND, true)
			_burst(v.pos, Color(0.75, 0.7, 0.6), 14)


## Asteroid Belt rocks hit whoever they touch (each rock once), and are spent doing it.
func _belt_hits() -> void:
	for f in fighters:
		if f.belt_rocks == 0 or f.opp.state in ["down", "held"]:
			continue
		for p in f.belt_positions():
			if p.distance_to(f.opp.pos) < 5.0 + Fighter.HURT_R:
				f.belt_rocks -= 1
				if f.opp.guards_against(p):
					f.opp.block((f.opp.pos - f.pos).normalized())
					_burst(p, Color(0.6, 0.9, 1.0), 8)
				else:
					var rock := {"damage": 4, "push": 3.0, "level": 2}
					f.opp.take_hit((f.opp.pos - f.pos).normalized(), rock, false)
					_burst(p, Color(0.75, 0.72, 0.68), 10)
					_stop_hit(rock)
				break


## Meteor Hammer: where a rock is at its age (on its curved path, speeding up), or null before
## it appears.
func _slam_pos(sl: Dictionary, age: int) -> Variant:
	var t: int = age - Fighter.HAMMER_APPEAR
	if t < 0:
		return null
	var u := minf(1.0, t / float(Fighter.HAMMER_SWING))
	u *= u  # Accelerating into the clap.
	var a: Vector2 = sl["start"]
	var c: Vector2 = sl["ctrl"]
	var b: Vector2 = sl["center"]
	return a * (1 - u) * (1 - u) + c * 2.0 * (1 - u) * u + b * u * u


## Meteor Hammer: the rocks swing in, smashing projectiles and the opponent in their path for the
## second half of the swing and a few frames after they clap together.
## Lightning Sword: the blade is a long line from the body out. While it sweeps, it cuts through
## the opponent's projectiles it crosses and hits the opponent once if it touches them.
func _update_blades() -> void:
	for f in fighters:
		if is_nan(f.lsword_angle()):
			continue
		# Everything swept since last frame: the blade at a few in-between angles.
		var blades: Array = []
		for k in 5:
			var ang := f.lsword_angle_at(f.sf - 1 + k / 4.0)
			if not is_nan(ang):
				blades.append([f.pos, f.pos + Vector2.from_angle(ang) * Fighter.LSWORD_REACH])
		for o in shots.duplicate():
			if o["owner"] != f and blades.any(func(bl): return Geometry2D.get_closest_point_to_segment(o["pos"], bl[0], bl[1]).distance_to(o["pos"]) < o["r"] + 6.0):
				_burst(o["pos"], Color(0.6, 0.95, 1.0), 10)
				shots.erase(o)
		for b in buildings:
			if b["rubble"] or b["held_by"] != null or f.hit_buildings.has(b):
				continue
			if blades.any(func(bl): return Geometry2D.get_closest_point_to_segment(b["pos"], bl[0], bl[1]).distance_to(b["pos"]) < b["r"] + 6.0):
				f.hit_buildings.append(b)
				_damage_building(b, float(Fighter.LSWORD_HIT["damage"]))
		var target := f.opp
		if f.has_hit or target.state in ["down", "held"]:
			continue
		var near := Vector2(INF, INF)
		for bl in blades:
			var q := Geometry2D.get_closest_point_to_segment(target.pos, bl[0], bl[1])
			if q.distance_to(target.pos) < near.distance_to(target.pos):
				near = q
		if near.distance_to(target.pos) < Fighter.HURT_R + 6.0:
			f.has_hit = true
			var away := (target.pos - f.pos).normalized()
			if target.guards_against(f.pos):
				target.block(away)
				_burst(near, Color(0.6, 0.9, 1.0), 12)
				_hitstop = 4
			else:
				target.take_hit(away, Fighter.LSWORD_HIT, true)
				_burst(near, Color(0.75, 0.95, 1.0), 22)
				_stop_hit(Fighter.LSWORD_HIT)


## Kaiju Beam: from the mouth to the arena wall (or BEAM_REACH), stopping at whatever it hits
## first: the opponent (guarding or not), or a projectile too strong to burn through. Burns
## through low-level projectiles, and hits every BEAM_TICK frames.
func _update_beams() -> void:
	if _beams_meet():
		_start_clash("beam")
		return
	for f in fighters:
		if f.state != "beam" or f.phase() != "a":
			f.beam_len = 0.0
			continue
		var from: Vector2 = f.pos + f.beam_dir * 18.0
		var length := minf(Fighter.BEAM_REACH, _to_wall(from, f.beam_dir))
		var side := Vector2(-f.beam_dir.y, f.beam_dir.x)
		var half := Fighter.BEAM_WIDTH * 0.5
		# Projectiles it can't burn through stop it.
		for o in shots:
			if o["owner"] != f and o["level"] > Fighter.BEAM_SMASH:
				var o_along: float = (o["pos"] - from).dot(f.beam_dir)
				if o_along > 0.0 and o_along < length and absf((o["pos"] - from).dot(side)) < half + o["r"]:
					length = maxf(o_along - o["r"], 0.0)
		# So do buildings (the one it hits takes its damage).
		var stopper = null
		for b in buildings:
			if b["rubble"] or b["held_by"] != null:
				continue
			var b_along: float = (b["pos"] - from).dot(f.beam_dir)
			if b_along > 0.0 and b_along < length and absf((b["pos"] - from).dot(side)) < half + b["r"]:
				length = maxf(b_along - b["r"], 0.0)
				stopper = b
		# And the military's units (soldiers it just burns through).
		var ms: Array = military.beam_stop(from, f.beam_dir, length, half)
		var unit_hit = ms[1]
		if unit_hit != null:
			length = ms[0]
			stopper = null
		# So does the opponent: it splashes on them.
		var target := f.opp
		var along: float = (target.pos - from).dot(f.beam_dir)
		var off: float = absf((target.pos - from).dot(side))
		var touching: bool = target.state != "held" and along > 0.0 and along - Fighter.HURT_R < length 			and off < half + Fighter.HURT_R
		if touching:
			length = maxf(along - Fighter.HURT_R, 0.0)
		var blocked: bool = touching and target.guards_against(f.pos) and target.state != "down"
		f.beam_len = length
		var to := from + f.beam_dir * length
		for o in shots.duplicate():
			if o["owner"] != f and o["level"] <= Fighter.BEAM_SMASH 					and Geometry2D.get_closest_point_to_segment(o["pos"], from, to).distance_to(o["pos"]) < o["r"] + Fighter.BEAM_WIDTH * 0.5:
				_burst(o["pos"], Color(1.0, 0.7, 0.4), 10)
				shots.erase(o)
		if _frame % 3 == 0:
			_burst(to, Color(1.0, 0.6, 0.3), 3)
		var t: int = f.sf - Fighter.BEAM_STARTUP + f.beam_extra  # (Frames it has been out.)
		if t % Fighter.BEAM_TICK == 0 and stopper != null and not touching:
			_damage_building(stopper, float(Fighter.BEAM_HIT["damage"]))
		if t % Fighter.BEAM_TICK == 0 and unit_hit != null and not touching:
			military.damage(unit_hit[0], unit_hit[1], float(Fighter.BEAM_HIT["damage"]), 0)
		if t % Fighter.BEAM_TICK != 0 or not touching or target.state in ["down", "held"]:
			continue
		if blocked:
			target.block(f.beam_dir * 0.5)
		else:
			var last: bool = f.sf - Fighter.BEAM_STARTUP + Fighter.BEAM_TICK >= int(Fighter.MOVES["beam"]["frames"][1][2]) 				and not f.ranged_down  # (Kept going while Ranged is held: the knockdown is on the last tick.)
			target.take_hit(f.beam_dir, Fighter.BEAM_HIT, last)
			if not f.beam_landed:
				f.beam_landed = true
				_stop_kaiju(float(Fighter.BEAM_HIT["damage"]), 3)  # First hit only (level 3, then 0).
			_burst(target.pos, Color(1.0, 0.8, 0.5), 6)


## A Kaiju Beam out and reaching a kaiju who has their own beam pointed back at it, charging
## or firing (so the one fired first doesn't just knock the other out of its charge).
func _beams_meet() -> bool:
	for f in fighters:
		var o := f.opp
		if f.state != "beam" or f.phase() != "a" or o.state != "beam" or o.phase() == "r":
			continue
		var from: Vector2 = f.pos + f.beam_dir * 18.0
		var side := Vector2(-f.beam_dir.y, f.beam_dir.x)
		var along: float = (o.pos - from).dot(f.beam_dir)
		if along <= 0.0 or along - Fighter.HURT_R > f.beam_len + 1.0 and f.beam_len > 0.0:
			continue
		if absf((o.pos - from).dot(side)) > Fighter.BEAM_WIDTH * 0.5 + Fighter.HURT_R:
			continue
		# Theirs has to be aimed back roughly at this one (within about 50 degrees).
		if o.beam_dir.dot((f.pos - o.pos).normalized()) > 0.64:
			return true
	return false


func _start_clash(kind: String) -> void:
	clash = Clash.new(kind)
	_clash_k = 0.5
	if kind == "beam":
		# Both beams out (one still charging comes straight out), aimed right at each other.
		for f in fighters:
			f.beam_dir = (f.opp.pos - f.pos).normalized()
			f.dir = f.beam_dir
			if f.sf < Fighter.BEAM_STARTUP:
				f.sf = Fighter.BEAM_STARTUP
	if kind == "cloud":
		# They vanish into a cloud between them.
		_cloud_at = (fighters[0].pos + fighters[1].pos) * 0.5
		for f in fighters:
			f.set_state("idle")
			f.visible = false
	_clash_cpu_round()
	_hitstop = 0


## The computer picks somewhere in the window (P2 when it isn't a human).
func _clash_cpu_round() -> void:
	var p := Clash.cpu_pick()
	_clash_cpu = [randi_range(15, Clash.PICK_FRAMES - 10), p[1], p[0]]


## One frame of a clash: picks in, the clock, the beams pushing, and the finish.
func _clash_step() -> void:
	for p in 2:
		var a := "p%d_" % (p + 1)
		var stick := Input.get_vector(a + "left", a + "right", a + "up", a + "down")
		for b in BUTTONS:
			var went := _edge(a + b, Input.is_action_pressed(a + b))
			if went and (p == 0 or p2_mode == 3):
				clash.pick(p, b, stick)
	if p2_mode != 3 and clash.phase == "pick" and clash.t == _clash_cpu[0]:
		clash.pick(1, _clash_cpu[2], _clash_cpu[1])
	var a_mouth := fighters[0].pos + fighters[0].beam_dir * 18.0
	var b_mouth := fighters[1].pos + fighters[1].beam_dir * 18.0
	var was_round := clash.round_n
	if clash.step():
		_burst(a_mouth.lerp(b_mouth, _clash_k), Color(1.0, 0.9, 0.6), 18 + clash.level * 6)
	if clash.round_n != was_round:
		_clash_cpu_round()
	if clash.kind == "cloud":
		if _frame % 4 == 0:
			_burst(_cloud_at + Vector2(randf_range(-30, 30), randf_range(-24, 24)), Color(0.9, 0.9, 0.85), 2 + clash.level)
		if clash.phase == "done":
			_end_clash()
		return
	# Where they meet: wobbling in the middle (more as it escalates), then shoved onto the loser.
	var want := 0.5 + 0.04 * sin(_frame * 0.21) * (1 + clash.level)
	if clash.phase == "show" and clash.last != -1:
		want = 0.92 if clash.last == 0 else 0.08
	_clash_k = lerpf(_clash_k, want, 0.18)
	var meet := a_mouth.lerp(b_mouth, _clash_k)
	for f in fighters:
		f.beam_tier = clash.level
		f.beam_len = (meet - (f.pos + f.beam_dir * 18.0)).length()
		f.beam_extra += 1  # (Keeps the beam's billowing moving while everything else stands.)
		f.queue_redraw()
	if _frame % 2 == 0:
		_burst(meet, Color(1.0, 0.6 + 0.1 * clash.level, 0.3), 2 + clash.level)
	if clash.phase == "done":
		_end_clash()


func _end_clash() -> void:
	var w := clash.winner
	var cloud := clash.kind == "cloud"
	for f in fighters:
		f.visible = true
	if w == -1:
		# A draw: both beams blow up between them (or both fly out of the cloud); both knocked down.
		for f in fighters:
			f.set_state("idle")
			var away := (f.pos - f.opp.pos).normalized() if cloud else -f.beam_dir
			f.take_hit(-away, {"damage": 5, "push": 5.0, "type": "lethal"}, true)
		_clash_banner = ["DRAW: they fly apart" if cloud else "DRAW: the beams blow up", 120]
	else:
		var won := fighters[w]
		var lost := fighters[1 - w]
		var part: String = clash.parts[w]
		won.set_state("idle")
		lost.set_state("idle")
		var way := (lost.pos - won.pos).normalized() if cloud else won.beam_dir
		if way == Vector2.ZERO:
			way = Vector2.RIGHT if w == 0 else Vector2.LEFT
		lost.take_hit(way, {"damage": CLASH_DAMAGE[clash.level], "push": 6.0, "type": "lethal"}, true)
		lost.last_part_hit = part
		_burst(lost.pos, Color(1.0, 0.8, 0.5), 30)
		_stop_kaiju(float(CLASH_DAMAGE[clash.level]), 3)
		_clash_banner = ["P%d WINS: %s hit to the %s" % [w + 1, Clash.LEVELS[clash.level], part.to_upper()], 120]
	for f in fighters:
		f.beam_len = 0.0
		f.beam_tier = 0
	clash = null


## The clash on screen: the clock, each side's pick (hidden till the clock runs out), the level,
## and the result.
func _draw_clash(c: CanvasItem) -> void:
	if not _bold:
		return
	var top := Vector2(ARENA.get_center().x, ARENA.position.y + 18)
	if clash == null:
		if _clash_banner[1] > 0:
			_clash_text(c, top + Vector2(0, 8), _clash_banner[0], 12, Color(1.0, 0.85, 0.3))
		return
	if clash.kind == "cloud":
		# The cloud (the Cloud Fight art), bigger and tinted as it escalates.
		var tex: Texture2D = _cloud_tex[(_frame / 5) % _cloud_tex.size()]
		var size := tex.get_size() * (2.6 + 0.35 * clash.level)
		var tints := [Color(1, 1, 1), Color(0.75, 0.85, 1.0), Color(0.9, 0.75, 1.0), Color(1.0, 0.7, 0.6)]
		var jig := Vector2(sin(_frame * 0.9), cos(_frame * 1.3)) * (1.5 + clash.level)
		c.draw_texture_rect(tex, Rect2(_cloud_at - size * 0.5 + jig, size), false, tints[clash.level])
	var title := "FIGHT CLOUD" if clash.kind == "cloud" else "BEAM CLASH"
	_clash_text(c, top, "%s  -  %s" % [title, Clash.LEVELS[clash.level]], 13, Color(1.0, 0.75, 0.3))
	_clash_text(c, top + Vector2(0, 13), "X beats Y    Y beats B    B beats X    same = escalate    direction = where it hits", 7, Color(0.9, 0.9, 0.9))
	if clash.phase == "pick":
		# The clock: a bar that runs down at the same speed every round.
		var k := 1.0 - float(clash.t) / Clash.PICK_FRAMES
		var bar := Rect2(top + Vector2(-80, 20), Vector2(160, 5))
		c.draw_rect(bar, Color(0, 0, 0, 0.7))
		c.draw_rect(Rect2(bar.position, Vector2(bar.size.x * k, bar.size.y)), Color(1.0, 0.8, 0.3))
	for p in 2:
		var at := fighters[p].pos + Vector2(0, -34)
		if clash.kind == "cloud":
			var side := signf(fighters[p].pos.x - _cloud_at.x)
			if side == 0.0:
				side = -1.0 if p == 0 else 1.0
			at = _cloud_at + Vector2(side * 70.0, -44)
		var txt := ""
		if clash.phase == "pick":
			txt = "PICKED" if clash.picks[p] != "" else "..."
		elif clash.picks[p] == "":
			txt = "no pick"
		else:
			txt = "%s  %s" % [Clash.PAD[clash.picks[p]], clash.parts[p].to_upper()]
		var col := Color(1, 1, 1)
		if clash.phase == "show":
			col = Color(0.5, 1.0, 0.5) if clash.last == p else (Color(1.0, 0.85, 0.3) if clash.last == -1 else Color(1.0, 0.45, 0.4))
		_clash_text(c, at, txt, 10, col)
	if clash.phase == "show":
		var res := ("ESCALATE!  ->  %s" % Clash.LEVELS[clash.level]) if clash.last == -1 else ("P%d WINS" % (clash.last + 1))
		_clash_text(c, top + Vector2(0, 34), res, 12, Color(1, 1, 1))


func _clash_text(c: CanvasItem, at: Vector2, txt: String, size: int, col: Color) -> void:
	c.draw_string_outline(_bold, at + Vector2(-200, 0), txt, HORIZONTAL_ALIGNMENT_CENTER, 400, size, 3, Color(0, 0, 0, 0.9))
	c.draw_string(_bold, at + Vector2(-200, 0), txt, HORIZONTAL_ALIGNMENT_CENTER, 400, size, col)


## How far from `from` along `way` to the arena wall.
func _to_wall(from: Vector2, way: Vector2) -> float:
	var best := INF
	if way.x > 0.0:
		best = minf(best, (ARENA.end.x - from.x) / way.x)
	elif way.x < 0.0:
		best = minf(best, (ARENA.position.x - from.x) / way.x)
	if way.y > 0.0:
		best = minf(best, (ARENA.end.y - from.y) / way.y)
	elif way.y < 0.0:
		best = minf(best, (ARENA.position.y - from.y) / way.y)
	return maxf(best, 0.0)


func _update_slams() -> void:
	for sl in slams.duplicate():
		sl["age"] += 1
		var p = _slam_pos(sl, sl["age"])
		if p == null:
			continue
		var at: Vector2 = p
		var r := Fighter.HAMMER_RADIUS
		var clap: int = sl["age"] - Fighter.HAMMER_APPEAR - Fighter.HAMMER_SWING
		if clap == 0:
			_burst(at, Color(0.55, 0.85, 1.0), 14)
			_burst(at, Color(0.7, 0.65, 0.6), 10)
		var dangerous: bool = clap >= -Fighter.HAMMER_SWING / 2 and clap < Fighter.HAMMER_ACTIVE
		if dangerous:
			for o in shots.duplicate():
				if o["owner"] != sl["owner"] and o["level"] <= 4 and o["pos"].distance_to(at) < r + o["r"]:
					_burst(o["pos"], _shot_color(o), 10)
					shots.erase(o)
			var target: Fighter = sl["owner"].opp
			var hit: Dictionary = sl["hit"]
			if not hit["done"] and not target.state in ["down", "held"] and target.pos.distance_to(at) < r + Fighter.HURT_R:
				hit["done"] = true
				var away: Vector2 = (target.pos - at).normalized() if target.pos != at else sl["owner"].dir
				# A level-4 psychic move: barriers stop it, the normal guard can't.
				if target.is_barrier():
					target.block(away)
					_burst(target.pos, Color(0.6, 0.9, 1.0), 12)
				else:
					target.take_hit(away, Fighter.HAMMER_HIT, true)
					_burst(target.pos, Color(1, 0.85, 0.5), 20)
					_stop_hit(Fighter.HAMMER_HIT)
		if clap >= Fighter.HAMMER_ACTIVE + 12:
			slams.erase(sl)


## Gravity Infinity: the hole drags the opponent to its centre and sprays debris at it.
func _update_holes() -> void:
	for h in holes.duplicate():
		h["age"] += 1
		var target: Fighter = h["owner"].opp
		var to: Vector2 = h["pos"] - target.pos
		# A barrier guard holds its ground against the pull.
		if to.length() < HOLE_PULL_RADIUS and not target.state in ["down", "held"] and not target.is_barrier():
			target.pos += to.normalized() * minf(to.length(), HOLE_PULL)
		if h["age"] % 9 == 0:
			# From a different angle each time (golden-angle steps, so it covers every side).
			var from: Vector2 = h["pos"] + Vector2.from_angle(h["age"] * 2.4) * 90.0
			_add_shot(h["owner"], from, (h["pos"] - from).normalized() * 4.5, 2, "debris", 4.0, 3, false, 0, 24)
		if h["age"] >= HOLE_FRAMES:
			holes.erase(h)


## Buttons come from the Input Map (Project Settings > Input Map): p1_* / p2_* actions, each
## with its keyboard keys and its own controller (device 0 for P1, device 1 for P2).
## Default controller layout (Xbox names; PlayStation in brackets): left stick or d-pad moves,
## X [Square] physical, Y [Triangle] ranged, A [Cross] or LB [L1] guard, RB [R1] dash
## (a shortcut for physical + ranged together). Start pauses, Back / Select resets.
const BUTTONS := ["physical", "ranged", "guard", "dash", "special"]


## [move vector, pressed ("physical" / "ranged" / "dash" / "special" / ...), guard held, dash held,
## special held]
## The dash counts as held while physical and ranged are both down (or the dash shortcut).
func _read(p: int) -> Array:
	var a := "p%d_" % (p + 1)
	# Analog: the stick gives partial speeds, keys and d-pad give full ones.
	var move := Input.get_vector(a + "left", a + "right", a + "up", a + "down")
	var new := {}  # Buttons that went down this frame.
	var held := {}  # Buttons down now.
	for b in BUTTONS:
		var down := Input.is_action_pressed(a + b)
		if _edge(a + b, down):
			new[b] = true
		if down:
			held[b] = true
	var dash_held: bool = held.has("dash")
	# One action per frame; if two buttons go down together, the first in this list wins.
	var pressed := ""
	for b in ["dash", "physical", "ranged", "special"]:
		if new.has(b):
			pressed = b
			break
	# Guard + Ranged: its own action (fires every Asteroid Belt rock).
	if pressed == "ranged" and held.has("guard"):
		pressed = "ranged_all"
	# Guard + Physical: the grab.
	if pressed == "physical" and held.has("guard"):
		pressed = "grab"
	# (Guard + Dash is just a dash, out of the guard. Seethe starts by itself when idle.)
	return [move, pressed, held.has("guard"), dash_held, held.has("special"), held.has("ranged")]


func _just_pressed(k: int) -> bool:
	return _edge(k, Input.is_physical_key_pressed(k))


## True on the frame `down` turns on for this key / button id.
func _edge(id: Variant, down: bool) -> bool:
	var was: bool = _prev_keys.get(id, false)
	_prev_keys[id] = down
	return down and not was


## P2 when not human: stands, circles you, or picks attacks by distance.
func _cpu() -> Array:
	var me := fighters[1]
	if mode == "training":
		return [Vector2.ZERO, "", dummy_block, false, false]  # The dummy: still, guarding if set to.
	if p2_mode == 0:
		return [Vector2.ZERO, "", false, false, false]
	var to := me.opp.pos - me.pos
	var right := Vector2(-me.dir.y, me.dir.x)
	if p2_mode == 1:
		var want := right * 0.8 + me.dir * (0.6 if to.length() > 110 else -0.4 if to.length() < 80 else 0.0)
		return [want, "", false, false, false]
	# Attacks: close in, then use whatever fits the range, with a pause between.
	var d := to.length()
	var pressed := ""
	if me.state == "idle" or me.state == "walk":
		if _frame % 70 < 6:
			var fits: Array
			if d < 40:
				fits = ["jab", "jab", "spin", "spd", "barrier_break", "grab"]
			elif d < 55:
				fits = ["jab", "swipe", "spin", "tackle"]
			elif d < 70:
				fits = ["claw", "hammer"]
			else:
				fits = ["breath", "gravity", "bullet", "belt" if me.belt_rocks == 0 else "toss_all", "hammer"]
			pressed = fits[(_frame / 70) % fits.size()]
	# Strings: once a weak hit lands, carry on (cycling through the strings it knows).
	if me.has_hit and me.state in ["jab", "bite", "strong_b"]:
		var which := (_frame / 300) % 4
		match me.state:
			"jab":
				pressed = "ranged" if which == 2 or which == 3 else "physical"
			"bite":
				pressed = "physical" if which == 0 else "ranged"
			"strong_b":
				pressed = "ranged" if which == 3 else ""
	var move := Vector2.ZERO
	if d > 60:
		move = me.dir
	elif d < 34:
		move = -me.dir
	# Dashes: homing dash in from far away (held all the way in), and now and then a circle
	# dash at mid range: back for a few frames, then forward + dash.
	if me.state == "idle" or me.state == "walk":
		if d > 130 and _frame % 90 == 0:
			pressed = "dash"
			move = Vector2.ZERO
		elif d > 60 and d < 130 and _frame % 150 >= 68 and _frame % 150 < 75:
			move = -me.dir
		elif d > 60 and d < 130 and _frame % 150 == 75:
			pressed = "dash"
			move = me.dir + (right if (_frame / 150) % 2 == 0 else -right) * 0.5
	# Guards about half the time it sees an attack starting up nearby, or a fireball coming.
	var threat := (me.opp.phase() == "s" and d < 70) or shots.any(func(s): return s["owner"] == me.opp)
	var guard: bool = threat and pressed == "" and (_frame / 120) % 2 == 0
	# Every other time, a barrier guard (the push shield) instead of the normal guard.
	if guard and (_frame / 240) % 2 == 0 and not me.is_guarding():
		pressed = "barrier"
	return [move, pressed, guard, pressed == "dash" or me.state == "dash_homing", false]


## The barrier guard (push shield) shoves anyone near it away: a hard shove the moment it goes
## up, then it keeps them out of BARRIER_PUSH_RADIUS while it's held.
const BARRIER_PUSH_RADIUS := 46.0
const BARRIER_SHOVE := 7.0


func _barrier_push() -> void:
	for f in fighters:
		if not f.is_barrier() or f.opp.state in ["held", "down"]:
			continue
		var d := f.opp.pos - f.pos
		var dist := d.length()
		if dist >= BARRIER_PUSH_RADIUS:
			continue
		var n := d / dist if dist > 0.0 else f.dir
		f.opp.pos += n * (BARRIER_PUSH_RADIUS - dist) * 0.35
		if f.sf <= 1:
			f.opp.knock = n * BARRIER_SHOVE
			_burst(f.pos + n * 24, Color(0.6, 0.95, 1.0), 14)


func _push_apart() -> void:
	var a := fighters[0]
	var b := fighters[1]
	var d := b.pos - a.pos
	var overlap := Fighter.PUSH_R * 2 - d.length()
	if overlap > 0:
		var n := d.normalized() if d != Vector2.ZERO else Vector2.RIGHT
		a.pos -= n * overlap / 2
		b.pos += n * overlap / 2


func _melee_hits() -> void:
	# Two homing dashes running into each other: a fight cloud.
	if fighters[0].state == "dash_homing" and fighters[1].state == "dash_homing" 			and fighters[0].pos.distance_to(fighters[1].pos) < Fighter.HURT_R * 2.0 + 4.0:
		_start_clash("cloud")
		return
	var landed := []
	for f in fighters:
		if f.opp.state in ["down", "held"]:
			continue
		var at = f.hit_reaches(f.opp.pos, Fighter.HURT_R)
		if at != null:
			landed.append([f, at])
	# Two grabs (the Grab, the Tackle, the SPD) landing on each other on the same frame: a fight cloud.
	if landed.size() == 2 and Fighter.MOVES[fighters[0].state]["hit"].get("grab", false) 			and Fighter.MOVES[fighters[1].state]["hit"].get("grab", false):
		_start_clash("cloud")
		return
	for l in landed:  # Both apply on a trade.
		var f: Fighter = l[0]
		f.has_hit = true
		var h: Dictionary = Fighter.MOVES[f.state]["hit"]
		if h.get("grab", false):
			# SPD / Tackle: grab straight through any guard (not mid-dash,
			# and not someone who is mid-grab themselves).
			if f.opp.state.begins_with("dash") or f.opp.state in ["spd_throw", "tackle_carry", "tackle_grind", "grab_throw"]:
				continue
			# Can't grab someone walking away from you: the grab whiffs (and is spent).
			if f.opp.state == "walk" and not f.opp.stick_history.is_empty() and f.opp.stick_history[-1].x < -0.5:
				continue
			if f.state == "grab":
				# Until the stick says otherwise: the far wall above or below (the original rule).
				f.grab_aim = Vector2.DOWN if f.pos.y < ARENA.get_center().y else Vector2.UP
			# A head-and-hands Tackle: the takedown (further out) or the lift (close), straight
			# into the chain.
			if f.state == "tackle" and f.skin.has("parts"):
				var far: bool = f.sf - f._first_active() >= Fighter.TACKLE_TAKEDOWN_FROM
				f.set_state("spd_slam")
				f.slam_kind = "takedown" if far else "lift"
				f.chain_n = 1  # (It starts a chain, like the SPD.)
				f.chain_next = ""
				f.spd_result = ""
				f.opp.set_state("held")
				f.opp.knock = Vector2.ZERO
				_burst(l[1], Color(1, 0.85, 0.4), 12)
				continue
			# (The Grab goes straight into the pummel; the toss and the slam come out of that.)
			f.set_state({"spd": "spd_throw", "tackle": "tackle_carry", "grab": "pummel"}[f.state])
			f.opp.set_state("held")
			f.opp.knock = Vector2.ZERO
			_burst(l[1], Color(1, 0.85, 0.4), 8)
			continue
		if f.opp.state == "hugoshyutsu" and f.opp.sf <= Fighter.COUNTER_WINDOW:
			# Genshin's Hugoshyutsu: the hit is turned back on them.
			f.take_hit((f.pos - f.opp.pos).normalized(), Fighter.COUNTER_HIT, true)
			_burst(l[1], Color(1.0, 0.95, 0.75), 24)
			_stop_hit(Fighter.COUNTER_HIT)
			continue
		if f.opp.ice_shell > 0:
			# Keith's Frigid Shell takes the one hit, and shatters.
			f.opp.ice_shell = 0
			_burst(l[1], Color(0.7, 0.95, 1.0), 22)
			_stop_thing()
			continue
		var breaks_barrier: bool = h.get("barrier_break", false) and f.opp.is_barrier()
		if f.opp.guards_against(f.pos) and not breaks_barrier:
			f.opp.block(f.dir)
			if f.opp.is_barrier():
				f.knock = -f.dir * 6.0  # Push block: the barrier shoves the attacker away.
			_burst(l[1], Color(1.0, 0.9, 0.4) if f.opp.state == "retreat" else Color(0.6, 0.9, 1.0), 8)
			_hitstop = 3
			shockwave(l[1], [], int(h.get("breaks", 1)))
			continue
		# Barrier Break always knocks down; breaking an actual barrier gets a big white flash.
		f.opp.take_hit(f.dir, h, h.get("barrier_break", false) or h.get("knockdown", false))
		_burst(l[1], Color(1, 1, 1) if breaks_barrier else Color(1, 0.95, 0.6), 22 if breaks_barrier else 10)
		_stop_hit(h)
		shockwave(l[1], [], int(h.get("breaks", 1)))


# --- SHOCKWAVES ---
# Every melee hit that lands (on a kaiju, a building or a military unit) leaves a shockwave where
# it landed (like Hulk's Thunderclap: the hit, then a blast off it a moment later). After
# SHOCK_DELAY frames it grows (bigger for higher-level hits) over SHOCK_GROW frames, hitting each building
# (SHOCK_DAMAGE) and military unit (one hit) it reaches, once. It's the lowest level of attack:
# it never hurts a kaiju (attack level 0, so no hitstop either). What the punch itself hit isn't
# hit again by its own shockwave.

const SHOCK_DELAY := 10
const SHOCK_GROW := 8
const SHOCK_DAMAGE := 5.0
## Its radius goes with the level of the hit that made it (the hit's "breaks": 1 jab and pummel
## hits, 2 swipes and the claw, 3 strong hits): SHOCK_BASE + SHOCK_PER_LEVEL a level.
const SHOCK_BASE := 0.0
const SHOCK_PER_LEVEL := 20.0


func shockwave(at: Vector2, skip: Array, level := 1) -> void:
	var r := SHOCK_BASE + SHOCK_PER_LEVEL * maxi(level, 1)
	shockwaves.append({"pos": at, "t": 0, "skip": skip, "done": [], "r": r})


func _update_shockwaves() -> void:
	for w in shockwaves.duplicate():
		w["t"] += 1
		var grow: int = w["t"] - SHOCK_DELAY
		if grow < 0:
			continue
		if grow > SHOCK_GROW + 6:
			shockwaves.erase(w)
			continue
		var r: float = w["r"] * minf(1.0, float(grow + 1) / SHOCK_GROW)
		for b in buildings:
			if b["rubble"] or b["held_by"] != null or w["skip"].has(b) or w["done"].has(b):
				continue
			if b["pos"].distance_to(w["pos"]) < r + b["r"]:
				w["done"].append(b)
				_damage_building(b, SHOCK_DAMAGE)
		for hit in military.touching(w["pos"], r):
			if not w["skip"].has(hit[0]) and not w["done"].has(hit[0]):
				w["done"].append(hit[0])
				military.damage(hit[0], hit[1], 1.0, 0)  # The shockwave is level 0: no hitstop.


func _draw_shockwaves() -> void:
	for w in shockwaves:
		var grow: int = w["t"] - SHOCK_DELAY
		if grow < 0:
			# Gathering: a small flicker where it'll go off.
			draw_circle(w["pos"], 2.0 + w["t"] * 0.2, Color(1.0, 0.85, 0.5, 0.35))
			continue
		var k := minf(1.0, float(grow + 1) / SHOCK_GROW)
		var fade := 1.0 - float(grow) / (SHOCK_GROW + 6)
		draw_circle(w["pos"], w["r"] * k, Color(1.0, 0.8, 0.45, 0.12 * fade))
		draw_arc(w["pos"], w["r"] * k, 0, TAU, 32, Color(1.0, 0.92, 0.7, 0.85 * fade), 2.5 * fade + 0.5)


# --- BUILDINGS ---
# Small (smaller than a kaiju, so they can be picked up), all one size but with different health,
# in a mirrored layout. Each is a circle
# like everything else: {pos, r, hp, max_hp, rubble, held_by (a Fighter or null), vel, thrower}.
# They block kaiju and projectiles; attacks, the beam and things thrown into them damage them;
# at 0 they're rubble (which does nothing yet). They can be grabbed or tackled like an opponent:
# pummelled, tossed (they fly and smash into what they hit) or slammed (the SPD).

## Every building is the same size; some just have more health.
const BUILDING_R := 9.0
## Half the layout: [position, health]. Each is mirrored through the middle of the arena.
const BUILDING_SPOTS := [
	[Vector2(150, 64), 30.0], [Vector2(250, 104), 15.0], [Vector2(360, 58), 50.0], [Vector2(110, 180), 15.0],
	[Vector2(200, 196), 30.0], [Vector2(470, 74), 50.0], [Vector2(290, 292), 15.0],
]
## The most health any building has (the lightest colour).
const BUILDING_MAX_HP := 50.0
## Buildings this weak (or weaker) can be shoved along by the Tackle; tougher ones stop it dead.
const BUILDING_DRAG_MAX := 15.0
## Pummel hits it takes to break a building free of the ground before it can be tossed, by health.
const BUILDING_ROOTS := {15.0: 1, 30.0: 2, 50.0: 3}
## Damage to a building smashed into something (a wall, another building, a kaiju), and to a
## kaiju a thrown building lands on.
const BUILDING_IMPACT := 18.0
## Damage to a thrown building that lands without hitting anything.
const BUILDING_LANDING := 10.0
const THROWN_BUILDING_HIT := {"damage": 10, "push": 6.0, "type": "lethal", "level": 1}


func _make_buildings() -> void:
	buildings.clear()
	var mid := ARENA.get_center()
	for spot in BUILDING_SPOTS:
		for p in [spot[0], mid * 2.0 - spot[0]]:
			var hp: float = spot[1]
			buildings.append({"pos": p, "r": BUILDING_R, "hp": hp, "max_hp": hp,
				"rubble": false, "held_by": null, "vel": Vector2.ZERO, "flying": -1, "thrower": null,
				"roots": BUILDING_ROOTS[hp]})


## A standing building (not rubble, not being held or thrown) that a circle at `at` of radius `r`
## overlaps, or null.
func _building_at(at: Vector2, r: float) -> Variant:
	for b in buildings:
		if not b["rubble"] and b["held_by"] == null and b["flying"] < 0 and at.distance_to(b["pos"]) < r + b["r"]:
			return b
	return null


func _damage_building(b: Dictionary, amount: float) -> void:
	if b["rubble"]:
		return
	b["hp"] -= amount
	_burst(b["pos"], Color(0.75, 0.72, 0.66), 6)
	if b["hp"] <= 0.0:
		b["hp"] = 0.0
		b["rubble"] = true
		if b["held_by"] != null:
			b["held_by"].held_building = null
		b["held_by"] = null
		b["flying"] = -1
		_burst(b["pos"], Color(0.6, 0.58, 0.52), 22)


## Buildings are solid: kaiju walking or dashing into one are pushed back out.
func _building_blocks() -> void:
	for f in fighters:
		if f.state == "held":
			continue  # Whoever is throwing them decides where they go.
		for b in buildings:
			if b["rubble"] or b["held_by"] != null or b["flying"] >= 0:
				continue
			var d: Vector2 = f.pos - b["pos"]
			var room: float = Fighter.PUSH_R + b["r"]
			if d.length() < room:
				if f.homing_moving() and b["max_hp"] <= BUILDING_DRAG_MAX:
					# The homing dash smashes straight through small buildings.
					_damage_building(b, b["hp"])
					_burst(b["pos"], Color(0.8, 0.75, 0.65), 18)
					shockwave(b["pos"], [b], 1)
					continue
				f.pos = b["pos"] + (d.normalized() if d != Vector2.ZERO else Vector2.UP) * room


## Melee on buildings: strikes damage them (once a move); grabs (the Grab, the Tackle, the SPD)
## pick one up when the opponent isn't the one in reach.
func _building_melee() -> void:
	for f in fighters:
		if f.hit_circle().is_empty() or f.held_building != null:
			continue
		var h: Dictionary = Fighter.MOVES[f.state]["hit"]
		for b in buildings:
			if b["rubble"] or b["held_by"] != null or b["flying"] >= 0 or f.hit_buildings.has(b):
				continue
			if f.hit_reaches(b["pos"], b["r"]) == null:
				continue
			if h.get("grab", false):
				f.has_hit = true
				# A Tackle stops dead on a building and pummels it where it stands; only the weakest
				# (BUILDING_DRAG_MAX health or less) get shoved along.
				var carry: bool = b["max_hp"] <= BUILDING_DRAG_MAX
				f.set_state({"spd": "spd_throw", "tackle": "tackle_carry" if carry else "pummel", "grab": "pummel"}[f.state])
				f.held_building = b
				f.hold_dir = (b["pos"] - f.pos).normalized() if b["pos"] != f.pos else f.dir
				b["held_by"] = f
				_burst(b["pos"], Color(1, 0.85, 0.4), 8)
				break
			f.hit_buildings.append(b)
			_damage_building(b, float(h.get("damage", 5)))
			shockwave(b["pos"], [b], int(h.get("breaks", 1)))
			_stop_thing(Fighter.level_of(h))


## Throwing a building: the same moves as on an opponent, with the building in his hands.
func _building_throw(f: Fighter) -> void:
	var b: Dictionary = f.held_building
	# In front of him: the way to the building (he faces it while working on it).
	var front: Vector2 = f.hold_dir if f.hold_dir != Vector2.ZERO else f.dir
	var hold: Vector2 = f.pos + front * (Fighter.PUSH_R + b["r"] + 2.0)
	match f.state:
		"pummel":
			# (The building stays where it stands; he pummels it there.)
			var k: int = f.sf - Fighter.PUMMEL_FIRST
			if k >= 0 and k % Fighter.PUMMEL_EVERY == 0 and k / Fighter.PUMMEL_EVERY < Fighter.PUMMEL_HITS:
				f.pummel_hits += 1
				_damage_building(b, Fighter.PUMMEL_HIT["damage"])
				shockwave(b["pos"], [b])
				b["roots"] = maxi(b["roots"] - 1, 0)  # Each hit loosens it from the ground.
			if b["rubble"]:
				f.set_state("idle")
				return
			var choosing: bool = f.sf > 0
			if choosing and f.pressed_now == "special":
				f.set_state("spd_throw")
			elif choosing and f.pressed_now in ["physical", "grab"] and f.last_stick != Vector2.ZERO 					and b["roots"] == 0:
				# (Only once it's been pummelled free of the ground.)
				_launch_building(f, Fighter.snap8(f.last_stick))
				f.set_state("idle")  # Free straight away.
			elif f.sf >= Fighter.PUMMEL_DONE:
				_drop_building(f)
				f.set_state("idle")
		"unit_throw":
			# A military unit: after UNIT_AIM_FRAMES, thrown the moment a direction is held, that
			# way (any direction); none by UNIT_HOLD_MAX, at the opponent. Free as it leaves his
			# hands.
			b["pos"] = hold
			var way := Vector2.ZERO
			if f.sf >= Fighter.UNIT_AIM_FRAMES and f.last_stick != Vector2.ZERO:
				way = f.last_stick.normalized()
			elif f.sf >= Fighter.UNIT_HOLD_MAX:
				way = f.dir
			if way != Vector2.ZERO:
				_launch_building(f, way)
				f.set_state("idle")
		"spd_throw":
			b["pos"] = f.pos + front * 6.0
			if f.sf == Fighter.SPD_IMPACT:
				b["pos"] = f.pos + front * (Fighter.PUSH_R + b["r"] + 4.0)
				_drop_building(f)
				_damage_building(b, float(Fighter.SPD_HIT["damage"]))
				_burst(b["pos"], Color(1, 0.85, 0.5), 24)
				f.set_state("idle")
		"tackle_carry":
			if f.pressed_now == "special":
				f.set_state("spd_throw")
				return
			if f.pressed_now in ["physical", "grab"] or not f.dash_down:
				f.set_state("pummel")
				return
			# Shoved along (no directional influence for buildings); a wall or another building
			# stops it and both take the hit.
			var speed := maxf(Fighter.TACKLE_CARRY_MIN, Fighter.TACKLE_CARRY_START - Fighter.TACKLE_CARRY_FRICTION * f.sf)
			b["pos"] += f.tackle_dir * speed
			f.pos = b["pos"] - f.tackle_dir * (Fighter.PUSH_R + b["r"] + 2.0)
			var other = _building_at(b["pos"], b["r"])
			var lo: Vector2 = ARENA.position + Vector2.ONE * b["r"]
			var hi: Vector2 = ARENA.end - Vector2.ONE * b["r"]
			if other != null or not Rect2(lo, hi - lo).has_point(b["pos"]):
				b["pos"] = b["pos"].clamp(lo, hi)
				if other != null:
					_damage_building(other, BUILDING_IMPACT)
				_drop_building(f)
				_damage_building(b, BUILDING_IMPACT)
				f.set_state("idle")
		_:
			_drop_building(f)  # Knocked out of it, or the move ended: he lets go.


func _drop_building(f: Fighter) -> void:
	var b = f.held_building
	f.held_building = null
	if b != null:
		b["held_by"] = null


## Tossed: it flies off the toss's way, slowing like a tossed kaiju, and smashes into the first
## thing it reaches.
func _launch_building(f: Fighter, way: Vector2) -> void:
	var b: Dictionary = f.held_building
	_drop_building(f)
	b["vel"] = way
	b["flying"] = 0
	b["thrower"] = f


func _update_buildings() -> void:
	for b in buildings:
		if b["flying"] < 0 or b["rubble"]:
			continue
		var speed: float = Fighter.GRAB_THROW_SPEED - Fighter.GRAB_THROW_FRICTION * b["flying"]
		b["flying"] += 1
		if speed <= 0.0:
			b["flying"] = -1  # Lands where it stopped.
			_burst(b["pos"], Color(0.7, 0.66, 0.6), 8)
			# Landing hurts it: a building takes BUILDING_LANDING; a vehicle or aircraft is wrecked.
			_damage_building(b, 1.0 if b.has("kind") else BUILDING_LANDING)
			continue
		b["pos"] += b["vel"] * speed
		var thrower: Fighter = b["thrower"]
		var victim := thrower.opp
		var stop := false
		if victim.pos.distance_to(b["pos"]) < b["r"] + Fighter.HURT_R and not victim.state in ["down", "held"] \
				and not victim.is_throwing():
			victim.take_hit(b["vel"], THROWN_BUILDING_HIT, true)
			_stop_hit(THROWN_BUILDING_HIT)
			stop = true
		var other = null
		for o in buildings:
			if o != b and not o["rubble"] and o["held_by"] == null and o["pos"].distance_to(b["pos"]) < o["r"] + b["r"]:
				other = o
				break
		if other != null:
			_damage_building(other, BUILDING_IMPACT)
			stop = true
		var lo: Vector2 = ARENA.position + Vector2.ONE * b["r"]
		var hi: Vector2 = ARENA.end - Vector2.ONE * b["r"]
		if not Rect2(lo, hi - lo).has_point(b["pos"]):
			b["pos"] = b["pos"].clamp(lo, hi)
			stop = true
		if stop:
			b["flying"] = -1
			_burst(b["pos"], Color(0.85, 0.8, 0.7), 16)
			_damage_building(b, BUILDING_IMPACT)


## The fire breath: size, damage and speed come from its level.
func _spawn_shot(f: Fighter, level: int) -> void:
	var l: Dictionary = SHOT_LEVELS[level]
	_add_shot(f, f.pos + f.dir * 30, f.dir * float(l["speed"]), level, "fire", l["r"], l["damage"], level >= 3, 0)


## Damage type of each kind of projectile (bashing / lethal / aggravated; see fighter.gd hp).
const SHOT_DAMAGE := {"fire": "lethal", "bullet": "lethal", "dust": "bashing", "rock": "bashing", "debris": "bashing",
	"icicle": "bashing", "ice_spear": "lethal", "ice_dragon": "lethal", "gcracker": "lethal", "spark": "bashing",
	"plasma": "lethal", "fist": "bashing", "ghost": "lethal", "bead": "bashing", "talisman": "lethal"}


func _add_shot(owner: Fighter, at: Vector2, vel: Vector2, level: int, kind: String, r: float,
		damage: int, knockdown: bool, smash: int, life := 120) -> void:
	shots.append({"pos": at, "vel": vel, "owner": owner, "life": life, "age": 0, "level": level, "kind": kind,
		"r": r, "damage": damage, "knockdown": knockdown, "smash": smash})


func _update_shots() -> void:
	for s in shots.duplicate():
		if not shots.has(s):
			continue  # Smashed by another projectile this frame.
		if s["kind"] == "bullet" and not s.get("placed", false):
			_steer_bullet(s)
		if s.has("split_at") and s["age"] == s["split_at"]:
			# G-Cracker: bursts into three sparks fanning out.
			for a in [-0.4, 0.0, 0.4]:
				_add_shot(s["owner"], s["pos"], s["vel"].rotated(a) * 1.2, 2, "spark", 5.0, 4, false, 0, 70)
			_burst(s["pos"], Color(1.0, 0.95, 0.4), 10)
			shots.erase(s)
			continue
		if s.has("home"):
			# Homing: turns toward its owner's opponent, a little each frame.
			var want: float = (s["owner"].opp.pos - s["pos"]).angle()
			var turn := clampf(angle_difference(s["vel"].angle(), want), -s["home"], s["home"])
			s["vel"] = s["vel"].rotated(turn)
		s["pos"] += s["vel"]
		s["life"] -= 1
		s["age"] += 1
		# A placed Gravity Bullet cancels out any opposing projectile that touches it.
		if s.get("placed", false):
			for o in shots.duplicate():
				if o["owner"] != s["owner"] and o["pos"].distance_to(s["pos"]) < o["r"] + s["r"]:
					_burst(o["pos"], _shot_color(o), 10)
					shots.erase(o)
					shots.erase(s)
					_burst(s["pos"], _shot_color(s), 10)
					break
			if not shots.has(s):
				continue
		var level: int = s["level"]
		var r: float = s["r"]
		var col := _shot_color(s)
		# Buildings stop projectiles, and take their damage.
		var wall = _building_at(s["pos"], r)
		if wall != null:
			_damage_building(wall, float(s["damage"]))
			_burst(s["pos"], col, 8)
			_stop_thing(level)
			shots.erase(s)
			continue
		# So do the military's units (it hits the first one it touches).
		if military.hit_by_shot(s):
			_burst(s["pos"], col, 8)
			_stop_thing(level)
			shots.erase(s)
			continue
		var target: Fighter = s["owner"].opp
		# Projectiles pass through someone in the middle of a throw.
		var touching: bool = s["pos"].distance_to(target.pos) < r + Fighter.HURT_R and not target.is_throwing()
		# Meteor Hammer: smashes the opponent's weaker projectiles in its way.
		if s["smash"] > 0:
			for o in shots.duplicate():
				if o["owner"] != s["owner"] and o["level"] <= s["smash"] and o["pos"].distance_to(s["pos"]) < o["r"] + r:
					_burst(o["pos"], _shot_color(o), 10)
					shots.erase(o)
		# The target's active melee hit destroys weak enough projectiles.
		if target.hit_reaches(s["pos"], r) != null \
				and level <= int(Fighter.MOVES[target.state]["hit"]["breaks"]):
			_burst(s["pos"], Color(1, 0.95, 0.7), 10)
			shots.erase(s)
		elif touching and target.ice_shell > 0:
			_burst(s["pos"], Color(0.7, 0.95, 1.0), 12)  # Frigid Shell: cancelled.
			shots.erase(s)
		elif touching and target.homing_moving() and level <= HOMING_DASH_BREAKS:
			_burst(s["pos"], Color(0.6, 0.9, 1.0), 12)  # Blown through.
			shots.erase(s)
		elif touching and target.state == "dash_circle":
			pass  # Side-stepped: it passes through.
		elif touching and target.guards_against(s["pos"] - s["vel"] * 4) and (target.is_barrier() or level <= GUARD_BREAKS):
			# Barriers stop every level; the normal guard up to GUARD_BREAKS.
			target.block(s["vel"].normalized())
			_burst(s["pos"], Color(0.6, 0.9, 1.0), 12)
			shots.erase(s)
		elif touching and not target.state in ["down", "held"]:
			# Too strong for the guard or the homing dash, or nothing in the way: it hits.
			var guard_broken := target.guards_against(s["pos"] - s["vel"] * 4)
			var push_dir: Vector2 = s["vel"].normalized() if s["vel"] != Vector2.ZERO else (target.pos - s["pos"]).normalized()
			if s["kind"] == "bullet":
				push_dir = _bullet_fling(s, target)
			# A shot can set its own push (the Exploder's fireballs barely push, so they all connect).
			var push: float = s.get("push", 2.0 + level + (4.0 if s["kind"] == "bullet" else 0.0))
			target.take_hit(push_dir, {"damage": s["damage"], "push": push, "type": SHOT_DAMAGE.get(s["kind"], "bashing")},
				s["knockdown"] or guard_broken)
			if s.get("boost", false):
				s["owner"].boost_hit = Fighter.BOOST_HIT_FRAMES
			if s.get("bead", false) and target.state == "hit":
				# Gouraishyu: stunned, then the lightning.
				target.stun_frames = Fighter.BEAD_STUN
				strikes.append({"target": target, "owner": s["owner"], "at": _frame + Fighter.LIGHTNING_AFTER, "shown": -1})
			if s.get("talisman", false) and target.state == "hit":
				target.stun_frames = maxi(target.stun_frames, 45)
				s["owner"].talisman_hit = Fighter.TALISMAN_WINDOW
			if s.get("pin", false):
				# Frigid Spear: carried off like a toss, into the wall, and bounced back off it.
				target.set_state("held")
				target.knock = Vector2.ZERO
				target.toss_dir = push_dir
				target.toss_t = 0
				target.toss_overhead = true
			_burst(s["pos"], Color(1, 1, 1) if guard_broken else col, 10 + level * 3)
			_stop_kaiju(float(s["damage"]), level)
			shots.erase(s)
		elif not ARENA.has_point(s["pos"]) or s["life"] <= 0:
			if s["kind"] != "debris":
				_burst(s["pos"].clamp(ARENA.position, ARENA.end), col, 8)
			shots.erase(s)


## Gravity Bullet hits fling the victim toward another of the owner's placed bullets if there is
## one, else in a direction that looks random (but is the same on every machine).
func _bullet_fling(s: Dictionary, target: Fighter) -> Vector2:
	for o in shots:
		if o != s and o["owner"] == s["owner"] and o.get("placed", false):
			return (o["pos"] - target.pos).normalized()
	return Vector2.from_angle(float(s["age"] * 97 + int(target.pos.x) * 13) * 0.37)


func _shot_color(s: Dictionary) -> Color:
	match s["kind"]:
		"bullet":
			return Color(0.6, 0.3, 0.9)
		"dust":
			return Color(0.8, 0.72, 0.6)
		"rock", "debris":
			return Color(0.72, 0.68, 0.62)
		"meteor":
			return Color(1.0, 0.5, 0.15)
		"icicle", "ice_spear", "ice_dragon":
			return Color(0.65, 0.92, 1.0)
		"gcracker":
			return Color(0.55, 0.55, 0.62)
		"spark":
			return Color(1.0, 0.95, 0.4)
		"plasma":
			return Color(0.6, 0.55, 1.0)
		"fist":
			return Color(0.75, 0.6, 0.45)
		"ghost":
			return Color(0.55, 0.85, 1.0)
		"bead":
			return Color(0.45, 0.95, 0.55)
		"talisman":
			return Color(1.0, 0.95, 0.8)
	return SHOT_LEVELS[s["level"]]["color"]


func _burst(at: Vector2, color: Color, count: int) -> void:
	for i in count:
		var ang := TAU * i / count + randf() * 0.4
		sparks.append({"pos": at, "vel": Vector2.from_angle(ang) * randf_range(1.5, 4.0), "life": randi_range(10, 18), "color": color})


func _update_sparks() -> void:
	for s in sparks.duplicate():
		s["pos"] += s["vel"]
		s["vel"] *= 0.88
		s["life"] -= 1
		if s["life"] <= 0:
			sparks.erase(s)


const WALK_STEP := 0.1
## F1 opens the walk speed panel; the 1-6 keys only change speeds while it's open.
var _speed_mode := false
var infinite_energy := false


func _speed(name: String) -> float:
	match name:
		"walk_toward":
			return Fighter.walk_toward
		"walk_away":
			return Fighter.walk_away
	return Fighter.walk_side


func _set_speed(name: String, v: float) -> void:
	match name:
		"walk_toward":
			Fighter.walk_toward = v
		"walk_away":
			Fighter.walk_away = v
		_:
			Fighter.walk_side = v


func _speeds_text() -> String:
	return "WALK SPEED          (F1 closes)\nToward       %.2f      1 -   2 +\nAway           %.2f      3 -   4 +\nSideways    %.2f      5 -   6 +" % [
		Fighter.walk_toward, Fighter.walk_away, Fighter.walk_side]


## Character select: each player moves their cursor (left / right, up / down for the other row) and picks with Physical (or
## Ranged / Special); Guard takes the pick back. Once P1 has picked, P1's controls also move
## and pick for P2, so one person can set up the dummy.
## Right Shift was pressed (Shift's left / right side only shows on the key event itself).
var _p2_to_middle := false


func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_SHIFT 			and event.location == KEY_LOCATION_RIGHT:
		_p2_to_middle = true


func _select_step() -> void:
	var n := Skins.LIST.size()
	for p in 2:
		var a := "p%d_" % (p + 1)
		var step := int(_edge(a + "right", Input.is_action_pressed(a + "right"))) 			- int(_edge(a + "left", Input.is_action_pressed(a + "left")))
		# Up / down: the other row.
		if _edge(a + "down", Input.is_action_pressed(a + "down")) or _edge(a + "up", Input.is_action_pressed(a + "up")):
			step += _select.PER_ROW
		var pick := false
		for b in ["physical", "ranged", "special"]:
			if _edge(a + b, Input.is_action_pressed(a + b)):
				pick = true
		var back := _edge(a + "guard", Input.is_action_pressed(a + "guard"))
		# Whose cursor these controls drive: their own, or P2's once P1 is done.
		var who := p
		if p == 0 and _select.picked[0] and not _select.picked[1]:
			who = 1
		if back and p == 0 and who == 0 and not _select.picked[0]:
			# P1 backing out with nothing picked: back to the title.
			selecting = false
			titling = true
			return
		if back:
			if who == 1 and p == 0 and not _select.picked[1]:
				_select.picked[0] = false  # P1 backing out of choosing for P2.
			else:
				_select.picked[who] = false
		elif not _select.picked[who]:
			_select.cursor[who] = posmod(_select.cursor[who] + step, n)
			if pick:
				_select.picked[who] = true
	if mode == "debug" and _select.picked[0]:
		_select.picked[1] = true  # (Nobody to pick for.)
	if _select.picked[0] and _select.picked[1]:
		selecting = false
		for i in 2:
			fighters[i].skin = Skins.LIST[_select.cursor[i]]
		_reset()


func _function_keys() -> void:
	if _just_pressed(KEY_7):
		show_circles = not show_circles
	if _just_pressed(KEY_8):
		p2_mode = (p2_mode + 1) % P2_MODES.size()
	if _just_pressed(KEY_9):
		relative = not relative
	if _just_pressed(KEY_0):
		for f in fighters:
			f.juice = not f.juice
	if _just_pressed(KEY_MINUS):
		slow = not slow
	if _just_pressed(KEY_EQUAL):
		shot_level = shot_level % 5 + 1
	# Input Map actions: R / Back resets, Esc / Start pauses.
	# Walk speed tuning: F1 opens the panel, then 1 / 2 toward, 3 / 4 away, 5 / 6 sideways (down / up).
	# F4: a wave of military units (a tank, a SWAT van, a helicopter, a plane).
	if _just_pressed(KEY_F4) and not selecting and not titling:
		military.spawn_wave()
	# F3: back to character select.
	# Right Shift: P2 to the middle of the arena (stopped, out of whatever it was doing).
	if _p2_to_middle:
		_p2_to_middle = false
		fighters[1].pos = ARENA.get_center()
		fighters[1].knock = Vector2.ZERO
		if fighters[1].state != "held":
			fighters[1].set_state("idle")
	if _just_pressed(KEY_F3) and not selecting and not titling:
		selecting = true
		_select.picked = [false, false]
	# F5: back to the title screen.
	if _just_pressed(KEY_F5) and not titling:
		titling = true
		selecting = false
		paused = false
	# Debug: Q / E turn him 45 degrees (there's no opponent to face).
	if mode == "debug" and not titling and not selecting:
		if _just_pressed(KEY_Q):
			debug_face -= PI / 4.0
		if _just_pressed(KEY_E):
			debug_face += PI / 4.0
	if _just_pressed(KEY_F1):
		_speed_mode = not _speed_mode
	# F2: infinite gauge for both players (refilled every frame).
	if _just_pressed(KEY_F2):
		infinite_energy = not infinite_energy
	if infinite_energy:
		for f in fighters:
			f.energy = f.energy_cap()
	var tune := [[KEY_1, "walk_toward", -1], [KEY_2, "walk_toward", 1], [KEY_3, "walk_away", -1],
		[KEY_4, "walk_away", 1], [KEY_5, "walk_side", -1], [KEY_6, "walk_side", 1]]
	for t in tune:
		if _just_pressed(t[0]) and _speed_mode:
			var v := _speed(t[1])
			_set_speed(t[1], maxf(0.1, snappedf(v + t[2] * WALK_STEP, 0.05)))
	if _edge("reset", Input.is_action_pressed("reset")) and not titling and not selecting:
		_reset()
	# Select (Back / View / Share / −) on a pad: back to the title screen, from anywhere.
	if _edge("title", Input.is_action_pressed("title")) and not titling:
		titling = true
		selecting = false
		paused = false
	if _edge("pause", Input.is_action_pressed("pause")):
		paused = not paused


func _process(_delta: float) -> void:
	queue_redraw()
	_sky.queue_redraw()
	_clash_layer.queue_redraw()
	_title.visible = titling
	_select.visible = selecting and not titling
	var menu := selecting or titling
	_pause_shade.visible = paused and not menu
	_help.visible = paused and not menu
	_label.visible = not paused and not menu
	fighters[1].visible = mode != "debug"
	_label.text = "Start / Esc: pause + controls      F1: walk speeds      F2: infinite %s %s      F3: character select      F4: military      Select / F5: title" % [
		Fighter.ENERGY_NAME, "ON" if infinite_energy else "off"]
	if mode == "training":
		var brk: String = {"off": "never", "all": "always", "physical": "X only", "guard": "A only", "special": "B only"}[dummy_break]
		_label.text = "TRAINING      Start / Esc: pause (dummy options)      dummy breaks chain throws: %s      dummy guard: %s      R: reset      Select / F5: title" % [
			brk, "ON" if dummy_block else "off"]
	if mode == "cutaways":
		_label.text = "CUTAWAYS:  %s  (%d / %d)      Left / Right: scene      Physical: replay      Select / F5: title      F3: characters" % [
			_viewer_scenes()[_viewer_i], _viewer_i + 1, _viewer_scenes().size()]
		if not fighters[0].skin.has("parts"):
			_label.text += "      (pick a head-and-hands thrower: only they have close-ups)"
	if mode == "debug":
		_label.text = "DEBUG (on his own)      Select / F5: title      Q / E: turn him      F2: infinite %s %s      F3: character select      Esc: controls" % [
			Fighter.ENERGY_NAME, "ON" if infinite_energy else "off"]
	_speed_panel.visible = _speed_mode and not paused and not menu
	if _speed_mode:
		_speed_panel.text = _speeds_text()
	if paused:
		_help.text = _training_menu_text() if mode == "training" else _help_text()


## The pause screen's controls list. Each kind of thing has its own colour:
## buttons white, physical orange, ranged red, guard cyan, dash yellow, specials purple,
## strings green, the gauge violet, test keys grey.
## Training mode's pause menu: up / down picks a line, left / right (or Physical) changes it;
## Physical on Reset puts you both back at the start, on Resume (or Start / Esc) carries on.
func _training_menu_step() -> void:
	var a := "p1_"
	var n := TRAINING_MENU.size()
	if _edge(a + "down", Input.is_action_pressed(a + "down")):
		_menu_i = (_menu_i + 1) % n
	if _edge(a + "up", Input.is_action_pressed(a + "up")):
		_menu_i = (_menu_i + n - 1) % n
	var step := int(_edge(a + "right", Input.is_action_pressed(a + "right"))) 		- int(_edge(a + "left", Input.is_action_pressed(a + "left")))
	var pick := _edge(a + "physical", Input.is_action_pressed(a + "physical"))
	if pick and step == 0:
		step = 1
	if step == 0:
		return
	match TRAINING_MENU[_menu_i]:
		"break":
			var k := DUMMY_BREAKS.size()
			dummy_break = DUMMY_BREAKS[(DUMMY_BREAKS.find(dummy_break) + step + k) % k]
		"guard":
			dummy_block = not dummy_block
		"reset":
			if pick:
				_reset()
				paused = false
		"resume":
			if pick:
				paused = false


func _training_menu_text() -> String:
	var brk: String = {"off": "never", "all": "always (guesses your pick)", "physical": "X only",
		"guard": "A only", "special": "B only"}[dummy_break]
	var lines := [
		"Dummy breaks chain throws:   <  %s  >" % brk,
		"Dummy guard:   <  %s  >" % ("ON" if dummy_block else "off"),
		"Reset positions",
		"Resume",
	]
	var t := "[font_size=28][b][color=#ffd34d]TRAINING[/color][/b][/font_size]

"
	for i in lines.size():
		if i == _menu_i:
			t += "[font_size=22][b][color=#ffffff]>  %s[/color][/b][/font_size]

" % lines[i]
		else:
			t += "[font_size=22][color=#9a9a9a]    %s[/color][/font_size]

" % lines[i]
	t += "[color=#9a9a9a]Up / down: pick      Left / right or Physical: change      Start / Esc: resume[/color]"
	return t


func _help_text() -> String:
	var n := Fighter.ENERGY_NAME
	var t := ""
	t += "[center][font_size=28][b][color=#ffd34d]PAUSED[/color][/b][/font_size]   [color=#aaaaaa](Start / Esc to resume)[/color][/center]\n"
	t += "[b][color=#ffffff]BUTTONS[/color][/b]   P1: WASD move · [color=#ff9a3c]J Physical[/color] · [color=#ff5a5a]K Ranged[/color] · [color=#5ad8ff]L Guard[/color] (hold) · [color=#c78bff]I Special[/color] · [color=#ffe066]Space Dash[/color]"
	t += "      P2: arrows · numpad [color=#ff9a3c]1[/color] [color=#ff5a5a]2[/color] [color=#5ad8ff]3[/color] [color=#c78bff]4[/color] [color=#ffe066]0[/color]\n"
	t += "            Pad: [color=#ff9a3c]X [Square][/color] · [color=#ff5a5a]Y [Triangle][/color] · [color=#5ad8ff]A [Cross] or LB[/color] · [color=#c78bff]B [Circle][/color] · [color=#ffe066]RB dash[/color]   (%d connected)\n" % Input.get_connected_joypads().size()
	t += "[b][color=#ff9a3c]PHYSICAL[/color][/b]   neutral jab · toward claw (Momo / Skull Head: tail swipe in front) · sideways tail swipe (to that side) · away tail swipe behind him\n"
	t += "[b][color=#ff5a5a]RANGED[/color][/b]   far, Momo and Skull Head: [b]fire charge[/b]: tap = 1 fireball · hold = more (drains %s; forward narrow, back wide; can't turn), let go to fire (left / right then turns) · B (Special) while holding = [b]Kaiju Beam[/b]\n" % n
	t += "            far, everyone else: Gravity Bullet (30%% %s; weak shot without it), steer it sideways, Ranged again stops it\n" % n
	t += "            up close: strong attack, 2 hits · toward + Ranged up close: [b]Barrier Break[/b] (50%% %s)\n" % n
	t += "            back, forward + Ranged: [b]Kaiju Beam[/b] (50%% %s), a beam from the mouth, aimed with the stick\n" % n
	t += "[b][color=#9cf26b]STRINGS[/color][/b]   (up close)  Phys, Phys, Phys · Phys, Phys, Ranged · Phys, Ranged · Phys, Ranged, Ranged · the strong attack cancels into any special\n"
	t += "[b][color=#5ad8ff]GUARD[/color][/b]   hold: normal guard (front only) · circle + Guard: barrier (all sides, pushes away, drains %s)\n" % n
	t += "            back, forward + Guard while you're being hit: gold retreat barrier (50%)\n"
	t += "            [color=#5ad8ff]Guard[/color] + [color=#ff9a3c]Physical[/color]: [b]grab[/b] (straight into the [b]pummel[/b], 3 hits; during it [color=#ff9a3c]Physical[/color] + direction = toss, [color=#c78bff]Special[/color] = slam) · [color=#ffe066]Dash[/color] while guarding: dash out of the guard · stand still, nothing pressed: [b][color=#c78bff]seethe[/color][/b] (fills %s)\n" % n
	t += "[b][color=#ffe066]DASH[/color][/b]   (its own button)  no direction = homing (hold) · any direction = straight  (gold circle dash: off while it's reworked)\n"
	t += "[b][color=#c78bff]SPECIALS[/color][/b]   [color=#c78bff]Special[/color] + direction (toward / away = relative to the enemy; they cost %s):\n" % n
	t += "     nothing: Momo / Skull Head = tail spin (not out of a dash) · everyone else = Exploder (breathe in; forward = narrow, back = wide; keep holding Special for more fireballs, burning health once RAGE is gone; release to fire; left / right turns while they come out) · toward: Meteor Hammer · sideways: Gravity Infinity · away: Lightning Sword\n"
	t += "     circle + [color=#c78bff]Special[/color]: Asteroid Belt (then Ranged = 1 rock, Guard + Ranged = all) · [b]command throws:[/b] circle + [color=#ff9a3c]Physical[/color]: SPD · [color=#c78bff]Special[/color] during a straight dash: Tackle (hold [color=#ffe066]Dash[/color] to keep shoving; let go of it, or [color=#ff9a3c]Physical[/color] = pummel; Special again = SPD slam)\n"
	t += "     [color=#9cf26b]Combo:[/color] Phys, Ranged (up close), then circle + Physical (or Special + a direction)\n"
	t += "[b][color=#c78bff]%s[/color][/b]   fills while standing still, faster while seething, and when you get hit · holds 100, up to 200 as your health drops\n" % n
	t += "[b]DAMAGE[/b]   [color=#f2e6b3]bashing[/color] (pale) heals back on its own, fast · [color=#e03030]lethal[/color] (red) heals only while you seethe, after the bashing is gone · [color=#b070d0]aggravated[/color] (dark) is permanent
"
	t += "[color=#9a9a9a]TEST KEYS   F1 walk speed panel (then 1-6) · F2 infinite gauge · F3 character select · F4 military wave · F5 title screen · Q / E turn him (debug) · Right Shift: P2 to the middle · 7 hit circles %s · 8 P2: %s · 9 movement: %s · 0 effects %s · - slow %s · = fireball level %d · R: reset · Select (pad) / F5: title\n" % [
		"on" if show_circles else "off", P2_MODES[p2_mode], "toward/strafe" if relative else "screen",
		"on" if fighters[0].juice else "off", "on" if slow else "off", shot_level]
	t += _speeds_text() + "[/color]"
	return t


func _draw() -> void:
	draw_rect(ARENA.grow(400), Color(0.07, 0.08, 0.11))
	draw_rect(ARENA, Color(0.16, 0.18, 0.22))
	for x in range(int(ARENA.position.x) + 32, int(ARENA.end.x), 32):
		draw_line(Vector2(x, ARENA.position.y), Vector2(x, ARENA.end.y), Color(1, 1, 1, 0.04))
	for y in range(int(ARENA.position.y) + 32, int(ARENA.end.y), 32):
		draw_line(Vector2(ARENA.position.x, y), Vector2(ARENA.end.x, y), Color(1, 1, 1, 0.04))
	draw_rect(ARENA, Color(0.35, 0.85, 1.0, 0.8), false, 2.0)  # The barrier.
	if mode == "training":
		_draw_distance()
	for b in buildings:
		_draw_building(b)
	# Each standing building's health, in red above it.
	for b in buildings:
		if not b["rubble"] and not b.has("kind") and _bold:
			var at: Vector2 = b["pos"] + Vector2(-12, -b["r"] - 2)
			var hp_text := str(ceili(b["hp"]))
			draw_string_outline(_bold, at, hp_text, HORIZONTAL_ALIGNMENT_CENTER, 24, 9, 3, Color(0, 0, 0, 0.9))
			draw_string(_bold, at, hp_text, HORIZONTAL_ALIGNMENT_CENTER, 24, 9, Color(1.0, 0.25, 0.2))
	military.draw_ground(self)
	_draw_shockwaves()
	for h in holes:
		# Black hole: dark core, a swirling purple rim, and the pull range.
		var grow := minf(1.0, h["age"] / 12.0)
		var spin: float = h["age"] * 0.25
		draw_circle(h["pos"], HOLE_PULL_RADIUS * grow, Color(0.35, 0.1, 0.5, 0.12))
		draw_circle(h["pos"], 16 * grow, Color(0.05, 0.0, 0.1, 0.95))
		for i in 3:
			draw_arc(h["pos"], (20 + i * 9) * grow, spin + i * 2.0, spin + i * 2.0 + PI * 1.2, 16, Color(0.75, 0.4, 1.0, 0.6 - i * 0.15), 2.0)
	for sl in slams:
		# Meteor Hammer: a big rock wrapped in blue energy, with a swoosh trail behind it.
		var p = _slam_pos(sl, sl["age"])
		if p == null:
			continue
		var rr := Fighter.HAMMER_RADIUS
		var clap: int = sl["age"] - Fighter.HAMMER_APPEAR - Fighter.HAMMER_SWING
		var fade := 1.0 if clap < 0 else maxf(0.0, 1.0 - clap / float(Fighter.HAMMER_ACTIVE + 12))
		for i in range(6, 0, -1):
			var q = _slam_pos(sl, sl["age"] - i)
			if q != null:
				draw_circle(q, rr * (1.0 - i * 0.1), Color(0.35, 0.65, 1.0, 0.12 * fade * (7 - i) / 6.0))
		draw_circle(p, rr + 6, Color(0.4, 0.75, 1.0, 0.3 * fade))
		if clap < Fighter.HAMMER_ACTIVE:
			_draw_rock(p, rr * 0.85)
			draw_arc(p, rr, sl["age"] * 0.3, sl["age"] * 0.3 + PI * 1.3, 18, Color(0.6, 0.9, 1.0, 0.8), 2.5)
		else:
			draw_arc(p, rr + (clap - Fighter.HAMMER_ACTIVE) * 2.5, 0, TAU, 24, Color(0.75, 0.9, 1.0, 0.7 * fade), 3.0)
	for f in fighters:
		# Asteroid Belt rocks.
		for p in f.belt_positions():
			if f.belt_wheel:
				# Kingourun: golden wheels.
				draw_arc(p, 7.0, 0, TAU, 16, Color(1.0, 0.8, 0.25), 2.0)
				for k in 4:
					var a: float = f.belt_angle * 3.0 + k * PI / 4.0
					draw_line(p - Vector2.from_angle(a) * 7.0, p + Vector2.from_angle(a) * 7.0, Color(1.0, 0.85, 0.35), 1.5)
			elif f.belt_ice:
				var out: Vector2 = (p - f.pos).normalized()
				var side := Vector2(-out.y, out.x)
				draw_colored_polygon(PackedVector2Array([p + out * 7, p + side * 3, p - out * 5, p - side * 3]), Color(0.75, 0.95, 1.0, 0.95))
			else:
				_draw_rock(p, 5.0)
	for fl in flames:
		var flick := 2.0 * sin(fl["life"] * 0.5)
		draw_circle(fl["pos"], Fighter.FLAME_R + 3 + flick, Color(1.0, 0.45, 0.1, 0.35))
		draw_circle(fl["pos"] + Vector2(0, -2), Fighter.FLAME_R * 0.75, Color(1.0, 0.7, 0.2, 0.9))
		draw_circle(fl["pos"] + Vector2(0, -4), Fighter.FLAME_R * 0.4, Color(1.0, 0.95, 0.6))
	for ft in feet:
		# The giant foot: its shadow growing, then the sole stamping down.
		var k: float = clampf(float(ft["age"]) / Fighter.FOOT_DELAY, 0.0, 1.0)
		draw_circle(ft["pos"], Fighter.FOOT_R * k, Color(0, 0, 0, 0.3))
		if ft["age"] >= Fighter.FOOT_DELAY - 6:
			var drop: float = maxf(0.0, Fighter.FOOT_DELAY - ft["age"]) * 10.0
			var at: Vector2 = ft["pos"] + Vector2(0, -drop)
			draw_set_transform(at, 0.0, Vector2(1.0, 1.35))
			draw_circle(Vector2.ZERO, Fighter.FOOT_R * 0.8, Color(0.85, 0.6, 0.45))
			draw_circle(Vector2(0, -Fighter.FOOT_R * 0.55), Fighter.FOOT_R * 0.45, Color(0.85, 0.6, 0.45))
			draw_arc(Vector2.ZERO, Fighter.FOOT_R * 0.8, 0, TAU, 24, Color(0.35, 0.2, 0.15), 2.0)
			draw_set_transform(Vector2.ZERO)
	for st in strikes:
		if st["shown"] >= 0:
			var p: Vector2 = st["pos"]
			var pts := PackedVector2Array([p + Vector2(0, -160)])
			for j in 6:
				pts.append(p + Vector2(((j * 7 + st["shown"] * 3) % 9 - 4) * 4.0, -160 + (j + 1) * 27.0))
			draw_polyline(pts, Color(1.0, 1.0, 0.7, 1.0 - st["shown"] / 11.0), 3.0)
	for f in fighters:
		if f.state == "additional_blow":
			# The kanji of the Additional Blow, one per blast.
			var n := 0
			for at in Fighter.BLOW_AT:
				if f.sf >= at:
					n += 1
			if n > 0 and _bold:
				var glyph: String = ["闘", "在", "皆", "爆"][n - 1]
				var fade := clampf(1.0 - (f.sf - Fighter.BLOW_AT[n - 1]) / 10.0, 0.25, 1.0)
				draw_string_outline(_bold, f.opp.pos + Vector2(-30, -6), glyph, HORIZONTAL_ALIGNMENT_CENTER, 60, 40, 4, Color(0, 0, 0, 0.8 * fade))
				draw_string(_bold, f.opp.pos + Vector2(-30, -6), glyph, HORIZONTAL_ALIGNMENT_CENTER, 60, 40, Color(1.0, 0.3, 0.2, fade))
	for b in blizzards:
		var k: float = clampf(float(b["age"]) / Fighter.PRISON_FREEZE_AT, 0.0, 1.0)
		var fade: float = 1.0 - clampf(float(b["age"] - Fighter.PRISON_FREEZE_AT) / 24.0, 0.0, 1.0)
		draw_circle(b["pos"], Fighter.PRISON_R * k, Color(0.7, 0.9, 1.0, 0.25 * fade))
		for i in 10:
			var ang: float = b["age"] * 0.25 + i * TAU / 10.0
			var rr: float = Fighter.PRISON_R * (0.3 + 0.7 * fposmod(i * 0.37 + b["age"] * 0.03, 1.0))
			draw_circle(b["pos"] + Vector2.from_angle(ang) * rr, 2.0, Color(1, 1, 1, 0.8 * fade))
	for s in shots:
		var r: float = s["r"]
		var col := _shot_color(s)
		var back: Vector2 = s["vel"].normalized()
		match s["kind"]:
			"rock", "debris":
				_draw_rock(s["pos"], r)
			"bullet":
				# Gravity Bullet: a glowing pink orb with lightning crackling over it; placed ones pulse.
				var pulse: float = 1.5 * sin(s["age"] * 0.2) if s.get("placed", false) else 0.0
				draw_circle(s["pos"], r + 5 + pulse, Color(1.0, 0.3, 0.8, 0.18))
				draw_circle(s["pos"], r + pulse, Color(0.85, 0.2, 0.75, 0.75))
				draw_circle(s["pos"] - Vector2(r, r) * 0.25, r * 0.55, Color(1.0, 0.6, 0.95, 0.8))
				draw_circle(s["pos"] - Vector2(r, r) * 0.3, r * 0.2, Color(1, 1, 1, 0.9))
				for k in 3:
					var a0: float = s["age"] * 0.9 + k * 2.1
					var pts := PackedVector2Array()
					for j in 5:
						var ang := a0 + j * 0.35
						var rad: float = r * (0.4 + 0.15 * ((s["age"] + j * 3 + k) % 4))
						pts.append(s["pos"] + Vector2.from_angle(ang) * rad)
					draw_polyline(pts, Color(0.9, 0.85, 1.0, 0.9), 1.5)
			"fist":
				# Gates's Boost Arm: his own fist (the speed-lines one) flying at them.
				var parts: Dictionary = s["owner"].skin.get("parts", {})
				if parts.has("punch"):
					var tex: Texture2D = parts["punch"]
					var hs: float = parts["hand_scale"]
					var ang: float = s["vel"].angle()
					var flip := 1.0 if cos(ang) >= -0.01 else -1.0
					draw_set_transform(s["pos"], ang + PI, Vector2(1.0, flip))
					draw_texture_rect(tex, Rect2(Vector2(-23.0, -tex.get_size().y / 2.0) * hs, tex.get_size() * hs), false)
					draw_set_transform(Vector2.ZERO)
				else:
					draw_circle(s["pos"], r, col)
			"talisman":
				# A paper talisman, spinning.
				var spin: float = s["age"] * 0.3
				draw_set_transform(s["pos"], spin)
				draw_rect(Rect2(-5, -9, 10, 18), Color(1.0, 0.95, 0.8))
				draw_line(Vector2(0, -7), Vector2(0, 7), Color(0.85, 0.1, 0.1), 2.0)
				draw_set_transform(Vector2.ZERO)
			"gcracker":
				# An iron ball crackling with electricity.
				draw_circle(s["pos"], r, Color(0.35, 0.35, 0.4))
				draw_circle(s["pos"] - Vector2(r, r) * 0.3, r * 0.35, Color(0.7, 0.7, 0.75))
				for k in 4:
					var a0: float = s["age"] * 0.8 + k * 1.6
					draw_line(s["pos"] + Vector2.from_angle(a0) * r * 0.6, s["pos"] + Vector2.from_angle(a0 + 0.4) * (r + 5.0),
						Color(1.0, 0.95, 0.4, 0.9), 1.5)
			"meteor":
				for i in 6:
					draw_circle(s["pos"] - back * i * r * 0.5, r * (1.0 - i * 0.14), Color(1.0, 0.35 + i * 0.1, 0.1, 0.8 - i * 0.12))
				_draw_rock(s["pos"], r * 0.8)
			_:
				for i in 5:
					draw_circle(s["pos"] - back * i * r * 0.6, r * (1.0 - i * 0.16), Color(col, 0.9 - i * 0.15))
				draw_circle(s["pos"], r * 0.45, Color(1, 1, 0.9))
				# Higher levels get rings, so the level reads at a glance.
				for i in s["level"] - 1:
					draw_arc(s["pos"], r + 2 + i * 2, 0, TAU, 16, Color(col, 0.5), 1.0)
	for s in sparks:
		draw_rect(Rect2(s["pos"] - Vector2(1.5, 1.5), Vector2(3, 3)), Color(s["color"], s["life"] / 18.0))
	# Debug circles are drawn by a child on top of the fighters (redrawn even when off, so
	# turning them off clears them).
	$Circles.queue_redraw()


## A chunky grey rock with a dark edge and a highlight.
## Placeholder building art: a square block with a roof and windows, lighter the more health it
## has (it darkens with each hit) and cracking as it's damaged; a
## shadow while it's carried or flying; a pile of rubble once destroyed.
func _draw_building(b: Dictionary) -> void:
	if b.has("kind"):
		military.draw_prop(self, b)  # A tank or van being thrown about, or a wreck.
		return
	var p: Vector2 = b["pos"]
	var r: float = b["r"]
	if b["rubble"]:
		for i in 6:
			var off := Vector2.from_angle(i * 1.9 + r) * r * (0.3 + 0.12 * (i % 3))
			draw_circle(p + off, r * (0.35 - 0.03 * (i % 3)), Color(0.42, 0.4, 0.37))
		draw_circle(p, r * 0.3, Color(0.35, 0.33, 0.3))
		return
	var up: bool = b["held_by"] != null or b["flying"] >= 0
	if up:
		draw_rect(Rect2(p - Vector2(r, r) + Vector2(4, 6), Vector2(r, r) * 2.0), Color(0, 0, 0, 0.3))
	# The more health, the lighter: sturdier buildings start lighter, and every hit darkens it.
	var shade: float = lerpf(0.3, 1.0, b["hp"] / BUILDING_MAX_HP)
	draw_rect(Rect2(p - Vector2(r, r), Vector2(r, r) * 2.0), Color(shade * 0.85, shade * 0.82, shade * 0.78))
	draw_rect(Rect2(p - Vector2(r, r) * 0.7, Vector2(r, r) * 1.4), Color(shade * 0.62, shade * 0.58, shade * 0.7))
	for wx in [-0.45, 0.15]:
		for wy in [-0.45, 0.15]:
			draw_rect(Rect2(p + Vector2(wx, wy) * r, Vector2(r, r) * 0.28), Color(0.95, 0.85, 0.45, 0.8))
	draw_rect(Rect2(p - Vector2(r, r), Vector2(r, r) * 2.0), Color(0.1, 0.1, 0.12), false, 1.0)
	var frac: float = b["hp"] / b["max_hp"]
	if frac < 0.67:
		draw_line(p + Vector2(-r, -r * 0.3), p + Vector2(0, r * 0.2), Color(0.1, 0.1, 0.1), 1.0)
	if frac < 0.34:
		draw_line(p + Vector2(r * 0.2, -r), p + Vector2(-r * 0.1, r), Color(0.1, 0.1, 0.1), 1.0)
		draw_line(p + Vector2(r, r * 0.4), p + Vector2(0, 0), Color(0.1, 0.1, 0.1), 1.0)


func _draw_rock(at: Vector2, r: float) -> void:
	draw_circle(at, r + 1, Color(0.2, 0.18, 0.17))
	draw_circle(at, r, Color(0.62, 0.58, 0.53))
	draw_circle(at + Vector2(-r * 0.3, -r * 0.3), r * 0.4, Color(0.8, 0.77, 0.72))


func draw_circles(on: CanvasItem) -> void:
	for f in fighters:
		on.draw_arc(f.pos, Fighter.HURT_R, 0, TAU, 24, Color(0.2, 1, 0.3), 1.0)
		on.draw_arc(f.pos, Fighter.PUSH_R, 0, TAU, 24, Color(0.3, 0.55, 1), 1.0)
		on.draw_line(f.pos, f.pos + f.dir * 20, Color(1, 1, 1, 0.6), 1.0)
		for c in f.hit_circles():
			on.draw_circle(c[0], c[1], Color(1, 0.2, 0.2, 0.3))
			on.draw_arc(c[0], c[1], 0, TAU, 24, Color(1, 0.2, 0.2), 1.0)
	for s in shots:
		on.draw_arc(s["pos"], s["r"], 0, TAU, 16, Color(1, 0.55, 0.1), 1.0)
