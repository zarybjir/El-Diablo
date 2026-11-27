extends Node2D
class_name Burst
## Krátký efekt výbuchu na zemi (ohnivá koule).

const LIFE := 0.3

var radius := 60.0
var _t := 0.0


func _ready() -> void:
	IsoVisual.attach(self)


func _process(delta: float) -> void:
	_t += delta
	if _t >= LIFE:
		queue_free()


func draw_visual(ci: CanvasItem) -> void:
	var k := _t / LIFE
	ci.draw_set_transform_matrix(Iso.MATRIX)
	ci.draw_circle(Vector2.ZERO, radius * (0.4 + 0.6 * k), Color(1, 0.5, 0.1, 0.45 * (1.0 - k)))
	ci.draw_arc(Vector2.ZERO, radius * (0.5 + 0.5 * k), 0, TAU, 32, Color(1, 0.85, 0.4, 1.0 - k), 3.0)
	ci.draw_set_transform_matrix(Transform2D.IDENTITY)
