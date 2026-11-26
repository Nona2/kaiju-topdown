class_name Clash
extends RefCounted
## A clash: the rock-paper-scissors both the beam clash and (later) the fight cloud run on.
##
## Each round has a set time to pick (not a reaction or speed test: the clock always runs out,
## and the last pick made before it does is the one that counts; the other side can't see it).
## A pick is a button and a direction:
## - The button decides who wins the round: X beats Y, Y beats B, B beats X (A isn't used).
##   No pick loses to any pick. A win ends the clash.
## - The same button on both sides escalates it: the level goes up (light, medium, heavy,
##   finisher) and they pick again; the winner's hit is as big as the level it ended on.
## - The direction held as the button goes in is the body part a win lands on:
##   up = head, down = legs, left / right = that arm, no direction = body.

## Our button names for the pad's: X = physical, Y = ranged, B = special.
const PAD := {"physical": "X", "ranged": "Y", "special": "B"}
const PICKS := ["physical", "ranged", "special"]
## What each beats (X > Y > B > X).
const BEATS := {"physical": "ranged", "ranged": "special", "special": "physical"}
const LEVELS := ["LIGHT", "MEDIUM", "HEAVY", "FINISHER"]
const PICK_FRAMES := 90  # The set time to pick in, each round (1.5 s).
const SHOW_FRAMES := 55  # Both picks shown, and the round's result, before the next round.
const MAX_ROUNDS := 6  # Nobody has won after this many: a draw.

var kind := "beam"  # "beam" or "cloud".
var phase := "pick"  # "pick", "show", then "done".
var t := 0  # Frames into this phase.
var round_n := 1
var picks := ["", ""]
var parts := ["", ""]
var level := 0  # Index into LEVELS: goes up each time both pick the same button.
var last := -1  # Who won the round just shown: 0, 1, or -1 for a tie.
var escalated := false  # The round just shown was the same button on both sides.
var winner := -1  # Once done: 0, 1, or -1 for a draw.


func _init(k: String) -> void:
	kind = k


## A player's pick, with the direction held as they pressed it. Only while the clock runs; a
## later pick replaces an earlier one.
func pick(p: int, button: String, stick: Vector2) -> void:
	if phase == "pick" and button in PICKS:
		picks[p] = button
		parts[p] = part_of(stick)


## The body part a direction aims at.
static func part_of(stick: Vector2) -> String:
	if stick.length() < 0.4:
		return "body"
	if absf(stick.y) >= absf(stick.x):
		return "head" if stick.y < 0.0 else "legs"
	return "left arm" if stick.x < 0.0 else "right arm"


## Who wins a round: 0 (the first pick), 1 (the second), or -1 (a tie).
static func round_winner(a: String, b: String) -> int:
	if a == b:
		return -1
	if a == "":
		return 1  # No pick loses to any pick.
	if b == "":
		return 0
	if BEATS[a] == b:
		return 0
	if BEATS[b] == a:
		return 1
	return -1


## One frame. Returns true on the frame a round's result comes in (for the hit effects).
func step() -> bool:
	t += 1
	match phase:
		"pick":
			if t >= PICK_FRAMES:
				last = round_winner(picks[0], picks[1])
				escalated = picks[0] == picks[1]
				if escalated:
					level = mini(level + 1, LEVELS.size() - 1)
				phase = "show"
				t = 0
				return true
		"show":
			if t >= SHOW_FRAMES:
				if last != -1:
					winner = last
					phase = "done"
				elif round_n >= MAX_ROUNDS:
					winner = -1
					phase = "done"
				else:
					round_n += 1
					picks = ["", ""]
					parts = ["", ""]
					phase = "pick"
				t = 0
	return false


## The pick a computer player makes: any button, any direction, at some point in the window.
static func cpu_pick() -> Array:
	var dirs := [Vector2.ZERO, Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]
	return [PICKS[randi() % PICKS.size()], dirs[randi() % dirs.size()]]
