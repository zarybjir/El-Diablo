extends Node2D
class_name Pickup
## Předmět na zemi (zlato nebo lektvar). V blízkosti hráče se k němu přitahuje.

var kind := "gold"
var amount := 1
var player: Player
var _t := 0.0


func _ready() -> void:
	IsoVisual.attach(self)


func _process(delta: float) -> void:
	_t += delta
	if player == null or player.dead or not player.can_collect(kind):
		return
	var d := global_position.distance_to(player.global_position)
	if d < 90.0:
		global_position = global_position.move_toward(player.global_position, 280.0 * delta)
	if d < 18.0:
		player.collect(kind, amount)
		queue_free()


func draw_visual(ci: CanvasItem) -> void:
	Iso.draw_shadow(ci, 5.0)
	var bob := Vector2(0, -10 + sin(_t * 4.0) * 3.0)
	if kind == "gold":
		ci.draw_circle(bob, 5.0, Color(1, 0.82, 0.2))
		ci.draw_circle(bob + Vector2(-1.5, -1.5), 1.8, Color(1, 0.95, 0.6))
	else:
		ci.draw_rect(Rect2(bob + Vector2(-2, -10), Vector2(4, 5)), Color(0.8, 0.75, 0.7))
		ci.draw_circle(bob, 6.0, Color(0.85, 0.15, 0.2))
		ci.draw_circle(bob + Vector2(-2, -2), 1.8, Color(1, 0.6, 0.6))
