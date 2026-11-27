extends Node2D
class_name Stairs
## Schodiště na další patro. Otevře se po poražení všech nepřátel.

var active := false
var _t := 0.0


func _ready() -> void:
	# Na zemi: kreslí se hned nad podlahou, pod postavami.
	IsoVisual.attach(self, &"draw_visual", -1, true)


func _process(delta: float) -> void:
	if active:
		_t += delta


func draw_visual(ci: CanvasItem) -> void:
	ci.draw_set_transform_matrix(Iso.MATRIX)
	ci.draw_rect(Rect2(-20, -20, 40, 40), Color(0.3, 0.25, 0.22))
	for i in 4:
		var shade := 0.18 - i * 0.04
		ci.draw_rect(Rect2(-16 + i * 3, -16 + i * 8, 32 - i * 6, 7), Color(shade, shade * 0.85, shade * 0.8))
	if active:
		var pulse := 0.5 + 0.5 * sin(_t * 4.0)
		ci.draw_arc(Vector2.ZERO, 26.0 + pulse * 4.0, 0, TAU, 32, Color(1, 0.8, 0.3, 0.5 + pulse * 0.4), 3.0)
	ci.draw_set_transform_matrix(Transform2D.IDENTITY)
