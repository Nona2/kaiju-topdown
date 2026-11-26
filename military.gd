extends RefCounted
## The military: tanks, SWAT vans (with their soldiers), helicopters, fighter jets and airliners.
## They come in waves (F4 for now) and attack the kaiju with chip damage (bashing, no stun; a
## guard blocks it). The kaiju fight back: punches, swipes, projectiles and the beam damage them,
## soldiers die to any hit (or being stepped on), and tanks and vans can be grabbed like buildings
## (main.gd's building throws: pummel, toss, SPD). Destroyed vehicles leave wrecks.
##
## Everything here moves in the fixed-step update (main.gd calls update() once a game frame), so it
## stays the same on every machine. Drawing is separate (draw_ground / draw_air).

## main.gd: fighters, buildings, ARENA, _burst, _building_at.
var main: Node
## Ground vehicles: {kind "tank"/"van", pos, heading, turret, t, hits (left), parked}.
var ground: Array[Dictionary] = []
## Soldiers out of the vans: {pos, vel, t}.
var soldiers: Array[Dictionary] = []
## Aircraft: {kind "heli"/"jet"/"airliner", pos, heading, t, hits (left)}.
var air: Array[Dictionary] = []
## Their shots in flight: {pos, vel, life, damage, big}.
var shots: Array[Dictionary] = []
var _waves := 0

## Where a wave comes in: ground units at an edge heading in, aircraft from outside the arena.
const GROUND_ENTRY := [[Vector2(48, 166), 0.0], [Vector2(528, 166), PI], [Vector2(330, 36), PI / 2],
	[Vector2(246, 296), -PI / 2]]
const AIR_ENTRY := [[Vector2(-40, 70), 0.15], [Vector2(620, 240), PI + 0.1], [Vector2(200, -40), PI / 2 - 0.3],
	[Vector2(420, 360), -PI / 2 + 0.2]]
## Hits it takes to destroy each kind (any hit counts: a punch, a projectile, a beam tick), and
## size (hit radius).
const HITS := {"tank": 2, "van": 1, "heli": 1, "jet": 1, "airliner": 1}
const RADIUS := {"tank": 7.0, "van": 7.0, "heli": 7.0, "jet": 6.0, "airliner": 9.0, "soldier": 2.5}
const SPEED := {"tank": 0.35, "van": 0.7, "heli": 1.1, "jet": 3.2, "airliner": 1.7}
## Tanks: a shell every TANK_FIRE_EVERY frames (TANK_DAMAGE).
const TANK_FIRE_EVERY := 150
const TANK_DAMAGE := 3.0
## Vans stop once a kaiju is VAN_STOP_RANGE away (or after VAN_DEPLOY_AFTER frames) and let
## VAN_TROOPS soldiers out; they fan out for TROOP_SPREAD frames, then each fires every
## TROOP_FIRE_EVERY frames (staggered).
const VAN_STOP_RANGE := 110.0
const VAN_DEPLOY_AFTER := 360
const VAN_TROOPS := 5
const TROOP_SPREAD := 14
const TROOP_FIRE_EVERY := 40
## Helicopters circle the nearest kaiju HELI_ORBIT out and fire a burst of HELI_BURST shots every
## HELI_FIRE_EVERY frames.
const HELI_ORBIT := 70.0
const HELI_FIRE_EVERY := 90
const HELI_BURST := 3
## Jets make passes over the kaiju, strafing (a shot every JET_FIRE_GAP frames) while one is
## within JET_STRAFE_RANGE ahead.
const JET_STRAFE_RANGE := 130.0
const JET_FIRE_GAP := 5
## Small arms (soldiers, helicopters, jets): damage each, and bullet speed.
const BULLET_DAMAGE := 1.0
const BULLET_SPEED := 7.0


func clear() -> void:
	ground.clear()
	soldiers.clear()
	air.clear()
	shots.clear()
	_waves = 0


## A wave (F4 for now): a tank, a SWAT van, a helicopter and a jet (and an airliner every other
## wave), each from the next entry.
func spawn_wave() -> void:
	var k := _waves
	_waves += 1
	var g1: Array = GROUND_ENTRY[k % GROUND_ENTRY.size()]
	var g2: Array = GROUND_ENTRY[(k + 1) % GROUND_ENTRY.size()]
	var a1: Array = AIR_ENTRY[k % AIR_ENTRY.size()]
	var a2: Array = AIR_ENTRY[(k + 2) % AIR_ENTRY.size()]
	var a3: Array = AIR_ENTRY[(k + 1) % AIR_ENTRY.size()]
	ground.append(_unit("tank", g1[0], g1[1], k * 37))
	ground.append(_unit("van", g2[0], g2[1], 0))
	air.append(_unit("heli", a2[0], a2[1], k * 41))
	air.append(_unit("jet", a1[0], a1[1], 0))
	if k % 2 == 0:
		air.append(_unit("airliner", a3[0], a3[1], 0))


func _unit(kind: String, pos: Vector2, heading: float, t: int) -> Dictionary:
	return {"kind": kind, "pos": pos, "heading": heading, "turret": heading, "t": t,
		"hits": HITS[kind], "parked": false}


func nearest_kaiju(at: Vector2) -> Fighter:
	var f: Array = main.fighters
	return f[0] if at.distance_to(f[0].pos) < at.distance_to(f[1].pos) else f[1]


# --- Each game frame ---

func update() -> void:
	for u in ground.duplicate():
		u["t"] += 1
		if u["kind"] == "van":
			_update_van(u)
			if u["parked"]:
				continue
		# Drive on; at a wall or a building, turn a quarter (alternating ways).
		var next: Vector2 = u["pos"] + Vector2.from_angle(u["heading"]) * SPEED[u["kind"]]
		if not main.ARENA.grow(-10).has_point(next) or main._building_at(next, 9.0) != null:
			u["heading"] += PI / 2 * (1.0 if int(u["t"] / 97) % 2 == 0 else -1.0)
		else:
			u["pos"] = next
		if u["kind"] == "tank":
			# The turret follows the nearest kaiju and fires a shell every so often.
			var near := nearest_kaiju(u["pos"])
			var want: float = (near.pos - u["pos"]).angle()
			u["turret"] = u["turret"] + clampf(angle_difference(u["turret"], want), -0.04, 0.04)
			if u["t"] % TANK_FIRE_EVERY == 0:
				_fire(u["pos"] + Vector2.from_angle(u["turret"]) * 9.0, Vector2.from_angle(u["turret"]) * 4.0,
					TANK_DAMAGE, true, 60)
	for s in soldiers:
		s["t"] += 1
		if s["t"] >= 0 and s["t"] < TROOP_SPREAD:
			var next: Vector2 = s["pos"] + s["vel"]
			if main.ARENA.grow(-4).has_point(next) and main._building_at(next, 2.0) == null:
				s["pos"] = next
		elif s["t"] > TROOP_SPREAD and (s["t"] - TROOP_SPREAD) % TROOP_FIRE_EVERY == 0:
			_fire_at(s["pos"], nearest_kaiju(s["pos"]).pos)
	for a in air:
		a["t"] += 1
		match a["kind"]:
			"heli":
				# Circle the nearest kaiju, facing the way it's going; bursts of fire.
				var near := nearest_kaiju(a["pos"])
				var around: float = a["t"] * 0.012 + float(a["t"] % 2)
				var to: Vector2 = near.pos + Vector2.from_angle(around) * HELI_ORBIT - a["pos"]
				if to.length() > 1.0:
					a["pos"] += to.normalized() * minf(SPEED["heli"], to.length())
					a["heading"] = a["heading"] + clampf(angle_difference(a["heading"], to.angle()), -0.06, 0.06)
				var into: int = a["t"] % HELI_FIRE_EVERY
				if into < HELI_BURST * 5 and into % 5 == 0 and a["pos"].distance_to(near.pos) < HELI_ORBIT * 1.6:
					_fire_at(a["pos"], near.pos)
			"jet":
				a["pos"] += Vector2.from_angle(a["heading"]) * SPEED["jet"]
				# Strafe while a kaiju is in front.
				var near := nearest_kaiju(a["pos"])
				var to: Vector2 = near.pos - a["pos"]
				var ahead: float = to.dot(Vector2.from_angle(a["heading"]))
				if ahead > 0.0 and ahead < JET_STRAFE_RANGE and absf(angle_difference(a["heading"], to.angle())) < 0.35 \
						and a["t"] % JET_FIRE_GAP == 0:
					_fire(a["pos"] + Vector2.from_angle(a["heading"]) * 8.0,
						Vector2.from_angle(a["heading"] + 0.04 * sin(a["t"])) * BULLET_SPEED, BULLET_DAMAGE, false, 40)
				# Off the edge: turn round for another pass at the nearest kaiju.
				if not main.ARENA.grow(70).has_point(a["pos"]):
					a["heading"] = (nearest_kaiju(a["pos"]).pos - a["pos"]).angle() + 0.25 * sin(a["t"] * 0.1)
					a["pos"] += Vector2.from_angle(a["heading"]) * SPEED["jet"] * 2.0
			_:
				# Airliners just fly over, wrapping round.
				a["pos"] += Vector2.from_angle(a["heading"]) * SPEED["airliner"]
				var out: Rect2 = main.ARENA.grow(60)
				if not out.has_point(a["pos"]):
					a["pos"] = Vector2(fposmod(a["pos"].x - out.position.x, out.size.x) + out.position.x,
						fposmod(a["pos"].y - out.position.y + 37.0, out.size.y) + out.position.y)
	_update_shots()
	# Stepped on: soldiers under a kaiju's feet.
	for f in main.fighters:
		if f.state == "held":
			continue
		for s in soldiers.duplicate():
			if s["t"] >= 0 and s["pos"].distance_to(f.pos) < Fighter.PUSH_R * 0.8:
				_kill_soldier(s)


func _update_van(u: Dictionary) -> void:
	if u["parked"]:
		return
	var near := nearest_kaiju(u["pos"])
	if u["pos"].distance_to(near.pos) < VAN_STOP_RANGE or u["t"] >= VAN_DEPLOY_AFTER:
		u["parked"] = true
		for i in VAN_TROOPS:
			# Out the back and sides, fanning out.
			var out := Vector2.from_angle(u["heading"] + PI + (i - (VAN_TROOPS - 1) / 2.0) * 0.7)
			soldiers.append({"pos": u["pos"] + out * 5.0, "vel": out * 1.2, "t": -i * 7})


func _fire_at(from: Vector2, at: Vector2) -> void:
	_fire(from, (at - from).normalized() * BULLET_SPEED, BULLET_DAMAGE, false, 40)


func _fire(from: Vector2, vel: Vector2, damage: float, big: bool, life: int) -> void:
	shots.append({"pos": from, "vel": vel, "life": life, "damage": damage, "big": big})


## Their shots: a kaiju takes the chip damage (unless guarding that way, or being thrown); buildings
## stop them.
func _update_shots() -> void:
	for s in shots.duplicate():
		s["pos"] += s["vel"]
		s["life"] -= 1
		var done: bool = s["life"] <= 0 or not main.ARENA.has_point(s["pos"])
		for f in main.fighters:
			if done or f.state == "held" or s["pos"].distance_to(f.pos) >= Fighter.HURT_R:
				continue
			done = true
			if f.guards_against(s["pos"] - s["vel"] * 3.0):
				main._burst(s["pos"], Color(0.6, 0.9, 1.0), 2)
			else:
				f.hurt(s["damage"], "bashing")
				main._burst(s["pos"], Color(1.0, 0.85, 0.5), 5 if s["big"] else 2)
		if not done and main._building_at(s["pos"], 1.0) != null:
			done = true
			main._burst(s["pos"], Color(0.8, 0.75, 0.6), 2)
		if done:
			shots.erase(s)


# --- The kaiju hitting back ---

## Every unit a circle at `at` (radius r) touches: [unit, list it's in].
func touching(at: Vector2, r: float) -> Array:
	var out := []
	for u in ground:
		if u["pos"].distance_to(at) < r + RADIUS[u["kind"]]:
			out.append([u, ground])
	for a in air:
		if a["pos"].distance_to(at) < r + RADIUS[a["kind"]]:
			out.append([a, air])
	for s in soldiers:
		if s["t"] >= 0 and s["pos"].distance_to(at) < r + RADIUS["soldier"]:
			out.append([s, soldiers])
	return out


## A hit on a unit: one destroys anything but a tank (two). Soldiers die to anything.
func damage(u: Dictionary, list: Array, _amount: float, level := 1) -> void:
	if list == soldiers:
		_kill_soldier(u)
		return
	u["hits"] -= 1
	main._burst(u["pos"], Color(1.0, 0.8, 0.5), 5)
	main._stop_thing(level)
	if u["hits"] <= 0:
		_destroy(u, list)


func _kill_soldier(s: Dictionary) -> void:
	soldiers.erase(s)
	main._burst(s["pos"], Color(0.9, 0.3, 0.3), 3)


## Blown up: a fireball, and a burnt-out wreck left on the ground (aircraft crash where they are).
func _destroy(u: Dictionary, list: Array) -> void:
	list.erase(u)
	main._burst(u["pos"], Color(1.0, 0.6, 0.2), 20)
	main._burst(u["pos"], Color(0.4, 0.38, 0.35), 12)
	if main.ARENA.has_point(u["pos"]):
		main.buildings.append(prop(u, true))


## A vehicle as one of main.gd's buildings (so it can be thrown about like one, or lie as a wreck).
func prop(u: Dictionary, wreck: bool) -> Dictionary:
	return {"pos": u["pos"], "r": RADIUS[u["kind"]], "hp": 1.0, "max_hp": 1.0,
		"rubble": wreck, "held_by": null, "vel": Vector2.ZERO, "flying": -1, "thrower": null, "roots": 0,
		"kind": u["kind"], "heading": u["heading"]}


## Melee: strikes hit units they touch (once a move); grabs pick up any vehicle or aircraft (it
## becomes a prop in main.buildings) straight into the unit throw (aim it, throw it). Called after
## the opponent and buildings had their turn.
func melee() -> void:
	for f in main.fighters:
		var circles: Array = f.hit_circles()
		if circles.is_empty():
			continue
		var h: Dictionary = Fighter.MOVES[f.state]["hit"]
		var reached := []
		for c in circles:
			for hit in touching(c[0], c[1]):
				if not reached.any(func(x): return x[0] == hit[0]):
					reached.append(hit)
		for hit in reached:
			var u: Dictionary = hit[0]
			if f.hit_buildings.has(u):
				continue
			if h.get("grab", false) and hit[1] != soldiers and f.held_building == null:
				hit[1].erase(u)
				var p := prop(u, false)
				main.buildings.append(p)
				f.has_hit = true
				f.set_state("unit_throw")
				f.grab_aim = f.dir  # At the opponent unless the stick says otherwise.
				f.held_building = p
				p["held_by"] = f
				main._burst(u["pos"], Color(1, 0.85, 0.4), 8)
				return
			f.hit_buildings.append(u)
			damage(u, hit[1], float(h.get("damage", 5)), Fighter.level_of(h))
			main.shockwave(u["pos"], [u], int(h.get("breaks", 1)))


## A kaiju projectile: hits the first unit it touches. True if it hit one (the shot is spent).
func hit_by_shot(s: Dictionary) -> bool:
	var hits := touching(s["pos"], s["r"])
	if hits.is_empty():
		return false
	damage(hits[0][0], hits[0][1], float(s["damage"]), int(s["level"]))
	return true


## The beam: how far it reaches before the first unit in its way, and that unit (or null).
func beam_stop(from: Vector2, way: Vector2, length: float, half: float) -> Array:
	var side := Vector2(-way.y, way.x)
	var best = null
	for list in [ground, air]:
		for u in list:
			var along: float = (u["pos"] - from).dot(way)
			if along > 0.0 and along < length and absf((u["pos"] - from).dot(side)) < half + RADIUS[u["kind"]]:
				length = along - RADIUS[u["kind"]]
				best = [u, list]
	for s in soldiers:
		var along: float = (s["pos"] - from).dot(way)
		if s["t"] >= 0 and along > 0.0 and along < length and absf((s["pos"] - from).dot(side)) < half:
			_kill_soldier(s)  # The beam just burns through soldiers.
	return [maxf(length, 0.0), best]


# --- Drawing ---

func draw_ground(on: CanvasItem) -> void:
	for u in ground:
		if u["kind"] == "van":
			draw_van(on, u["pos"], u["heading"], u["t"], false)
		else:
			draw_tank(on, u["pos"], u["heading"], u["turret"], u["t"], false)
	for s in soldiers:
		if s["t"] < 0:
			continue  # Still inside.
		on.draw_circle(s["pos"] + Vector2(0.6, 0.8), 1.0, Color(0, 0, 0, 0.35))
		on.draw_circle(s["pos"], 1.1, Color(0.9, 0.95, 1.0))
	for s in shots:
		var back: Vector2 = -s["vel"].normalized() * (4.0 if s["big"] else 7.0)
		if s["big"]:
			on.draw_circle(s["pos"], 1.6, Color(1.0, 0.9, 0.6))
		on.draw_line(s["pos"], s["pos"] + back, Color(1.0, 0.85, 0.35), 1.5)


## A tank (a prop or a wreck too): tracks, hull, turret and barrel.
func draw_tank(on: CanvasItem, p: Vector2, heading: float, turret: float, t: int, wreck: bool) -> void:
	var dark := 0.35 if wreck else 1.0
	on.draw_set_transform(p, heading)
	on.draw_rect(Rect2(-7, -6, 14, 3), Color(0.15, 0.15, 0.13))
	on.draw_rect(Rect2(-7, 3, 14, 3), Color(0.15, 0.15, 0.13))
	if not wreck:
		for i in 4:
			var x := -6.0 + float((i * 4 + t / 4) % 14)
			on.draw_line(Vector2(x, -6), Vector2(x, -3), Color(0.3, 0.3, 0.26), 1.0)
			on.draw_line(Vector2(x, 3), Vector2(x, 6), Color(0.3, 0.3, 0.26), 1.0)
	on.draw_rect(Rect2(-6, -4, 12, 8), Color(0.38, 0.44, 0.24) * dark)
	on.draw_rect(Rect2(-6, -4, 12, 8), Color(0.18, 0.21, 0.1), false, 1.0)
	on.draw_set_transform(p, turret)
	on.draw_line(Vector2.ZERO, Vector2(9, 0), Color(0.22, 0.26, 0.14) * dark, 2.0)
	on.draw_circle(Vector2.ZERO, 3.2, Color(0.3, 0.36, 0.18) * dark)
	on.draw_set_transform(Vector2.ZERO)


## A SWAT van: dark blue, windscreen, light bar flashing red / blue (dark when wrecked).
func draw_van(on: CanvasItem, p: Vector2, heading: float, t: int, wreck: bool) -> void:
	var dark := 0.35 if wreck else 1.0
	on.draw_set_transform(p, heading)
	on.draw_rect(Rect2(-7, -4, 14, 8), Color(0.12, 0.16, 0.3) * dark)
	on.draw_rect(Rect2(-7, -4, 14, 8), Color(0.05, 0.06, 0.12), false, 1.0)
	on.draw_rect(Rect2(3, -3, 3, 6), Color(0.45, 0.6, 0.75) * dark)
	on.draw_rect(Rect2(-4, -2.5, 6, 5), Color(0.18, 0.22, 0.38) * dark)
	if not wreck:
		var blink: bool = (t / 8) % 2 == 0
		on.draw_rect(Rect2(0, -3, 2, 3), Color(1.0, 0.2, 0.2) if blink else Color(0.35, 0.1, 0.1))
		on.draw_rect(Rect2(0, 0, 2, 3), Color(0.35, 0.35, 0.9) if blink else Color(0.2, 0.4, 1.0))
		on.draw_circle(Vector2(1, -1.5 if blink else 1.5), 3.0, Color(1.0, 0.2, 0.2, 0.25) if blink else Color(0.2, 0.4, 1.0, 0.25))
	on.draw_set_transform(Vector2.ZERO)


## A vehicle lying about as one of main's buildings (held, thrown, or a wreck).
func draw_prop(on: CanvasItem, b: Dictionary) -> void:
	var p: Vector2 = b["pos"]
	if b["kind"] in ["heli", "jet", "airliner"]:
		# A crashed aircraft: a scorch and some twisted metal.
		on.draw_circle(p, 6.0, Color(0.12, 0.11, 0.1))
		on.draw_line(p + Vector2(-5, -2), p + Vector2(4, 3), Color(0.35, 0.35, 0.35), 2.0)
		on.draw_line(p + Vector2(-2, 4), p + Vector2(3, -4), Color(0.3, 0.3, 0.3), 1.5)
		return
	if b["held_by"] != null or b["flying"] >= 0:
		on.draw_rect(Rect2(p - Vector2(7, 5) + Vector2(4, 6), Vector2(14, 10)), Color(0, 0, 0, 0.3))
	var wreck: bool = b["rubble"]
	if b["kind"] == "van":
		draw_van(on, p, b["heading"], 0, wreck)
	else:
		draw_tank(on, p, b["heading"], b["heading"], 0, wreck)
	if wreck:
		on.draw_circle(p + Vector2(2, -2), 2.5, Color(0.2, 0.2, 0.2, 0.6))  # Smoke stain.


## Aircraft, above everything: a shadow on the ground, then the aircraft.
func draw_air(on: CanvasItem) -> void:
	for a in air:
		for pass_ in 2:
			var shadow := pass_ == 0
			on.draw_set_transform(a["pos"] + (Vector2(9, 14) if shadow else Vector2.ZERO), a["heading"])
			match a["kind"]:
				"heli":
					_draw_heli(on, a, shadow)
				"jet":
					_draw_jet(on, shadow)
				_:
					_draw_airliner(on, shadow)
	on.draw_set_transform(Vector2.ZERO)


func _draw_heli(on: CanvasItem, a: Dictionary, shadow: bool) -> void:
	var body := Color(0, 0, 0, 0.25) if shadow else Color(0.3, 0.36, 0.26)
	on.draw_line(Vector2(-3, 0), Vector2(-12, 0), body, 1.5)  # Tail boom.
	on.draw_line(Vector2(-12, -2.5), Vector2(-12, 2.5), body, 1.5)  # Tail rotor.
	on.draw_circle(Vector2.ZERO, 3.8, body)
	if not shadow:
		on.draw_circle(Vector2(2, 0), 1.6, Color(0.4, 0.7, 0.95))  # Canopy.
	var blade := Color(0, 0, 0, 0.15) if shadow else Color(0.85, 0.85, 0.85, 0.55)
	for k in 2:
		var d := Vector2.from_angle(a["t"] * 0.7 + k * PI / 2) * 10.0
		on.draw_line(-d, d, blade, 1.2)


## A fighter jet: a dark, narrow dart with swept wings.
func _draw_jet(on: CanvasItem, shadow: bool) -> void:
	var body := Color(0, 0, 0, 0.25) if shadow else Color(0.42, 0.45, 0.5)
	on.draw_colored_polygon(PackedVector2Array([Vector2(9, 0), Vector2(-2, -2), Vector2(-7, -8), Vector2(-5, -1.5),
		Vector2(-8, -1.5), Vector2(-9, -4), Vector2(-9, 4), Vector2(-8, 1.5), Vector2(-5, 1.5), Vector2(-7, 8),
		Vector2(-2, 2)]), body)
	if not shadow:
		on.draw_circle(Vector2(3, 0), 1.0, Color(0.3, 0.6, 0.9))
		on.draw_circle(Vector2(-9.5, 0), 1.3, Color(1.0, 0.6, 0.2, 0.8))  # Afterburner.


## An airliner: the long fuselage, straight wings and tail (harmless).
func _draw_airliner(on: CanvasItem, shadow: bool) -> void:
	var body := Color(0, 0, 0, 0.25) if shadow else Color(0.75, 0.78, 0.8)
	var trim := Color(0, 0, 0, 0.25) if shadow else Color(0.45, 0.5, 0.55)
	on.draw_rect(Rect2(-8, -1.5, 16, 3), body)
	on.draw_colored_polygon(PackedVector2Array([Vector2(1, -1), Vector2(-3, -10), Vector2(-5, -10), Vector2(-3, -1)]), trim)
	on.draw_colored_polygon(PackedVector2Array([Vector2(1, 1), Vector2(-3, 10), Vector2(-5, 10), Vector2(-3, 1)]), trim)
	on.draw_colored_polygon(PackedVector2Array([Vector2(-6, -1), Vector2(-9, -4), Vector2(-9, 4), Vector2(-6, 1)]), trim)
	if not shadow:
		on.draw_circle(Vector2(6, 0), 1.2, Color(0.4, 0.7, 0.95))
