extends Node2D
class_name Projectile
## Střela nepřítele. Zmizí po zásahu hráče, zdi nebo po uplynutí doby života.

var velocity := Vector2.ZERO
var damage := 7
var life := 3.0
var player: Player
var dungeon: Dungeon


func _ready() -> void:
	IsoVisual.attach(self)


func _physics_process(delta: float) -> void:
	position += velocity * delta
	life -= delta
	if life <= 0.0 or (dungeon and dungeon.is_wall_at(global_position)):
		queue_free()
		return
	if player and not player.dead and global_position.distance_to(player.global_position) < Player.RADIUS + 5.0:
		player.take_damage(damage)
		queue_free()


func draw_visual(ci: CanvasItem) -> void:
	Iso.draw_shadow(ci, 4.0)
	ci.draw_circle(Vector2(0, -18), 5.0, Color(0.85, 0.45, 0.95))
	ci.draw_circle(Vector2(0, -18), 2.5, Color(1, 0.9, 1))
