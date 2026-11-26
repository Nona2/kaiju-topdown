extends Control
## The character select screen: one card per kaiju, a cursor per player. main.gd moves the
## cursors (cursor[p] = index into Skins.LIST) and marks picks; this only draws.

const CARD := Vector2(132, 182)
const GAP := 8.0
## Cards per row (two rows of 8: each base kaiju, its colour variants and the head-and-hands
## characters).
const PER_ROW := 8
const P_COLORS := [Color(0.35, 0.7, 1.0), Color(1.0, 0.4, 0.35)]

var cursor := [0, PER_ROW]
var picked := [false, false]
## Debug mode: only P1 picks (no P2 cursor).
var solo := false
var font: Font
var bold: Font


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR  # The portraits are bigger than they're drawn.


func _process(_delta: float) -> void:
	if visible:
		queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.07, 0.07, 0.11))
	_text(Vector2(0, 80), size.x, "CHOOSE YOUR KAIJU", bold, 40, Color(1.0, 0.85, 0.3))
	var n := Skins.LIST.size()
	var total := PER_ROW * CARD.x + (PER_ROW - 1) * GAP
	for i in n:
		var x := (size.x - total) / 2 + (i % PER_ROW) * (CARD.x + GAP)
		var y := 112.0 + (i / PER_ROW) * (CARD.y + 34.0)
		var card := Rect2(x, y, CARD.x, CARD.y)
		draw_rect(card, Color(0.14, 0.14, 0.2))
		# Portrait (each kaiju's, facing up), scaled to fit the top of the card.
		var tex: Texture2D = Skins.LIST[i]["portrait"]
		var src := Rect2(Vector2.ZERO, tex.get_size())
		var k := minf(110.0 / src.size.x, 104.0 / src.size.y)
		var dst := Rect2(x + (CARD.x - src.size.x * k) / 2, y + 10 + (110 - src.size.y * k) / 2, src.size.x * k, src.size.y * k)
		draw_texture_rect_region(tex, dst, src)
		_text(Vector2(x, y + 146), CARD.x, Skins.LIST[i]["name"], bold, 14, Color.WHITE)
		# A second name under it: the Psychic Force 2012 character it stands in for.
		var pf: String = Skins.LIST[i].get("pf", "")
		if pf != "":
			_text(Vector2(x, y + 167), CARD.x, pf, font, 11, Color(1.0, 0.8, 0.35))
		# Cursors: P1 blue, P2 red (a bit further out); solid once picked.
		for p in (1 if solo else 2):
			if cursor[p] != i:
				continue
			var col: Color = P_COLORS[p]
			var grow := 4.0 + 6.0 * p
			draw_rect(card.grow(grow), col, false, 4.0 if picked[p] else 2.0)
			var tag := "P%d%s" % [p + 1, "  READY" if picked[p] else ""]
			var tag_x := x - grow if p == 0 else x + CARD.x + grow - 110
			draw_rect(Rect2(tag_x, y - grow - 22, 110, 20), col if picked[p] else Color(col, 0.35))
			_text(Vector2(tag_x, y - grow - 6), 110, tag, bold, 15, Color.WHITE)
	var hint_y := 112.0 + 2 * (CARD.y + 34.0)
	var hint := "P1: WASD (or stick) to move, J / X to pick, L / A to go back      P2: arrows, numpad 1, numpad 3"
	_text(Vector2(0, hint_y + 4), size.x, hint, font, 16, Color(1, 1, 1, 0.7))
	_text(Vector2(0, hint_y + 28), size.x,
		"Once P1 has picked, P1 can choose for P2 too (for playing the dummy).      F3 in a match: back here",
		font, 16, Color(1, 1, 1, 0.5))


func _text(pos: Vector2, w: float, s: String, f: Font, px: int, col: Color) -> void:
	draw_string_outline(f, pos, s, HORIZONTAL_ALIGNMENT_CENTER, w, px, 4, Color(0, 0, 0, 0.9))
	draw_string(f, pos, s, HORIZONTAL_ALIGNMENT_CENTER, w, px, col)
