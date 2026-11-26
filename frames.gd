class_name Frames
## Where each pose is on art/fiverrtopdown.png: a grid of 80 x 74 cells, 10 columns x 8 rows.
## Every pose faces UP the sheet (head at the top), so in game the sprite is turned until "up"
## points at the opponent. ANCHOR is the body centre inside a cell, the point the sprite turns
## around; a few frames are drawn lower in their cell and get their own anchor.

const SHEET := preload("res://art/fiverrtopdown.png")
const W := 80
const H := 74
const ANCHOR := Vector2(40, 43)
## Cells whose body sits lower than usual (the fire breath and tail swipe frames).
const LOWER := {
	Vector2i(2, 8): 5, Vector2i(2, 9): 5, Vector2i(3, 0): 5, Vector2i(3, 1): 5,
	Vector2i(3, 2): 5, Vector2i(3, 3): 5, Vector2i(3, 4): 3, Vector2i(3, 5): 12,
}
## Cells to turn round in game (drawn facing the other way on the sheet). None for now: the
## Exploder's breath in (3, 5) reads right as drawn, puffed-up belly toward the opponent.
const TURNED := []


## Region on the sheet for row r, column c.
static func region(r: int, c: int) -> Rect2:
	return Rect2(c * W, r * H, W, H)


## Body centre inside that region.
static func anchor(r: int, c: int) -> Vector2:
	return ANCHOR + Vector2(0, LOWER.get(Vector2i(r, c), 0))
