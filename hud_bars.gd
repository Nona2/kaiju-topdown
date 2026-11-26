extends Control
## Health bars and power gauges standing up the sides of the screen, like Psychic Force:
## P1 on the left, P2 on the right. They fill from the bottom; the gauge sits on the inner side.
## Above the health: bashing damage (pale), lethal (red), aggravated (dark, hatched).
## The gauge spans 0-200; the bright tick marks 100, and its outline shows how high it can
## currently go (100 + lethal and aggravated damage).

const HP_W := 16.0
const BASHING_COL := Color(0.95, 0.9, 0.7, 0.6)
const LETHAL_COL := Color(0.85, 0.12, 0.12)
const AGGRAVATED_COL := Color(0.18, 0.04, 0.22)
const EN_W := 9.0
const TOP := 64.0
const BOTTOM := 64.0
## Distance from the screen edge to the outside of the health bar.
const EDGE := 14.0

var fighters: Array = []
var font: Font


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	var h := size.y - TOP - BOTTOM
	for i in fighters.size():
		var f: Fighter = fighters[i]
		var left := i == 0
		# Health outside, gauge on the inner side (toward the arena).
		var hp_x := EDGE if left else size.x - EDGE - HP_W
		var en_x := hp_x + HP_W + 5.0 if left else hp_x - 5.0 - EN_W
		# Health: green, going yellow then red as it drops.
		var hp_frac := clampf(1.0 - (f.bashing + f.lethal + f.aggravated) / 100.0, 0.0, 1.0)
		var hp_col := Color(0.95, 0.25, 0.2).lerp(Color(1.0, 0.85, 0.2), clampf(hp_frac * 2.0, 0.0, 1.0)) \
			if hp_frac < 0.5 else Color(1.0, 0.85, 0.2).lerp(Color(0.35, 0.95, 0.4), (hp_frac - 0.5) * 2.0)
		draw_rect(Rect2(hp_x - 2, TOP - 2, HP_W + 4, h + 4), Color(0, 0, 0, 0.7))
		draw_rect(Rect2(hp_x, TOP, HP_W, h), Color(0.25, 0.08, 0.08))
		draw_rect(Rect2(hp_x, TOP + h * (1.0 - hp_frac), HP_W, h * hp_frac), hp_col)
		draw_rect(Rect2(hp_x, TOP + h * (1.0 - hp_frac), HP_W * 0.35, h * hp_frac), Color(1, 1, 1, 0.18))  # Shine.
		# The damage stacked above the health: bashing (heals fast), lethal (heals while
		# seething), aggravated (permanent, at the very top).
		var y := TOP + h * (1.0 - hp_frac)
		for d in [[f.bashing, BASHING_COL], [f.lethal, LETHAL_COL], [f.aggravated, AGGRAVATED_COL]]:
			var dh: float = h * float(d[0]) / 100.0
			if dh <= 0.0:
				continue
			y -= dh
			draw_rect(Rect2(hp_x, y, HP_W, dh), d[1])
			if d[1] == AGGRAVATED_COL:
				# Hatched: it's never coming back.
				var yy := y + dh
				while yy > y:
					draw_line(Vector2(hp_x, yy), Vector2(hp_x + HP_W, maxf(yy - HP_W, y)), Color(0.6, 0.25, 0.7, 0.8), 1.0)
					yy -= 5.0
		# Gauge: 0-200 up the bar; dim fill above the current cap.
		var cap_frac := f.energy_cap() / 200.0
		var en_frac := f.energy / 200.0
		draw_rect(Rect2(en_x - 1, TOP - 1, EN_W + 2, h + 2), Color(0, 0, 0, 0.55))
		draw_rect(Rect2(en_x, TOP + h * (1.0 - cap_frac), EN_W, h * cap_frac), Color(0.55, 0.3, 0.85, 0.25))
		draw_rect(Rect2(en_x, TOP + h * (1.0 - en_frac), EN_W, h * en_frac), Color(0.75, 0.45, 1.0))
		var mid := TOP + h * 0.5
		draw_line(Vector2(en_x - 1, mid), Vector2(en_x + EN_W + 1, mid), Color(1, 1, 1, 0.8), 1.5)
		# Labels: player and health above, gauge below, centred on the two bars.
		var col_x := minf(hp_x, en_x) - 8.0
		var col_w := HP_W + EN_W + 5.0 + 16.0
		_text(col_x, col_w, TOP - 30.0, "P%d" % (i + 1), 15, Color.WHITE)
		_text(col_x, col_w, TOP - 10.0, str(f.hp), 15, Color.WHITE)
		_text(col_x, col_w, TOP + h + 22.0, Fighter.ENERGY_NAME, 12, Color(0.85, 0.65, 1.0))
		_text(col_x, col_w, TOP + h + 40.0, "%d%%" % int(f.energy), 15, Color(0.85, 0.65, 1.0))


func _text(x: float, w: float, y: float, s: String, size_px: int, col: Color) -> void:
	draw_string_outline(font, Vector2(x, y), s, HORIZONTAL_ALIGNMENT_CENTER, w, size_px, 4, Color(0, 0, 0, 0.9))
	draw_string(font, Vector2(x, y), s, HORIZONTAL_ALIGNMENT_CENTER, w, size_px, col)
