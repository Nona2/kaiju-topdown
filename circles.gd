extends Node2D
## Draws the debug circles (F1) above the fighters.


func _draw() -> void:
	if get_parent().show_circles:
		get_parent().draw_circles(self)
