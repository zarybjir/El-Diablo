extends Node2D
class_name FloatingText
## Krátce zobrazený text (poškození, léčení, zisk zlata), který stoupá a mizí.

const LIFE := 0.8

var text := ""
var color := Color.WHITE
var _t := 0.0


func _process(delta: float) -> void:
	_t += delta
	if _t >= LIFE:
		queue_free()
		return
	position.y -= 40.0 * delta
	modulate.a = 1.0 - _t / LIFE
	queue_redraw()


func _draw() -> void:
	draw_string(ThemeDB.fallback_font, Vector2(-50, 0), text, HORIZONTAL_ALIGNMENT_CENTER, 100, 16, color)
