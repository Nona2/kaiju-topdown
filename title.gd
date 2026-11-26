extends Control
## The title screen: pick how to play, then it's the character select. main.gd moves the cursor
## (choice = index into MODES) and starts the mode; this only draws.

## [name, what it is].
const MODES := [
	["PLAYER VS PLAYER", "Two players, one keyboard or two pads."],
	["PLAYER VS CPU", "P2 is the computer: it closes in and attacks on its own."],
	["DEBUG", "Your kaiju on its own, nothing else moving: for checking moves and animations."],
	["CUTAWAYS", "Watch each throw's close-up on its own, on a loop (pick a head-and-hands thrower)."],
	["TRAINING", "You against a dummy that does nothing: the distance between you shown, break and guard options."],
]

var choice := 0
var font: Font
var bold: Font


func _process(_delta: float) -> void:
	if visible:
		queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.05, 0.05, 0.09))
	# Faint barrier lines, like the arena's.
	for i in 9:
		var y := 40.0 + i * 70.0
		draw_line(Vector2(0, y), Vector2(size.x, y), Color(0.35, 0.85, 1.0, 0.05 + 0.02 * (i % 3)), 2.0)
	_text(Vector2(0, 150), size.x, "KAIJU", bold, 96, Color(1.0, 0.83, 0.3))
	_text(Vector2(0, 196), size.x, "TOP-DOWN", bold, 34, Color(0.55, 0.9, 1.0))
	var w := 420.0
	for i in MODES.size():
		var y := 250.0 + i * 58.0
		var box := Rect2((size.x - w) / 2, y, w, 50)
		var on := i == choice
		draw_rect(box, Color(0.16, 0.16, 0.24) if on else Color(0.1, 0.1, 0.15))
		draw_rect(box, Color(1.0, 0.83, 0.3) if on else Color(0.3, 0.3, 0.4), false, 3.0 if on else 1.0)
		_text(Vector2(box.position.x, y + 34), w, MODES[i][0], bold, 24, Color.WHITE if on else Color(1, 1, 1, 0.6))
	_text(Vector2(0, 250 + MODES.size() * 58 + 16), size.x, MODES[choice][1], font, 17, Color(1, 1, 1, 0.75))
	_text(Vector2(0, size.y - 30), size.x, "P1: W / S (or stick) to choose, J / X to start", font, 16, Color(1, 1, 1, 0.5))


func _text(pos: Vector2, w: float, s: String, f: Font, px: int, col: Color) -> void:
	draw_string_outline(f, pos, s, HORIZONTAL_ALIGNMENT_CENTER, w, px, 4, Color(0, 0, 0, 0.9))
	draw_string(f, pos, s, HORIZONTAL_ALIGNMENT_CENTER, w, px, col)
