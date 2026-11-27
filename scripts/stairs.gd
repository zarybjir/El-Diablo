extends Node2D
class_name Stairs
## Schodiště na další patro. Otevře se po poražení všech nepřátel.

var active := false:
	set(value):
		active = value
		queue_redraw()

var _t := 0.0


func _process(delta: float) -> void:
	if active:
		_t += delta
		queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(-20, -20, 40, 40), Color(0.3, 0.25, 0.22))
	for i in 4:
		var shade := 0.18 - i * 0.04
		draw_rect(Rect2(-16 + i * 3, -16 + i * 8, 32 - i * 6, 7), Color(shade, shade * 0.85, shade * 0.8))
	if active:
		var pulse := 0.5 + 0.5 * sin(_t * 4.0)
		draw_arc(Vector2.ZERO, 26.0 + pulse * 4.0, 0, TAU, 32, Color(1, 0.8, 0.3, 0.5 + pulse * 0.4), 3.0)
