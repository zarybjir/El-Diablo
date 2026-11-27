extends Node2D
class_name Projectile
## Střela. Nepřátelská ("spit") zasahuje hráče, hráčova ("fireball", "arrow") nepřátele.
## Ohnivá koule při zásahu nebo nárazu do zdi vybuchne (`splash`), šíp prostřelí `pierce` nepřátel.

var kind := "spit"
var friendly := false
var velocity := Vector2.ZERO
var damage := 7
var crit := false
var life := 3.0
var splash := 0.0
var pierce := 0
var player: Player
var dungeon: Dungeon
var _hit: Array = []


func _ready() -> void:
	IsoVisual.attach(self)


func _physics_process(delta: float) -> void:
	position += velocity * delta
	life -= delta
	if dungeon and dungeon.is_wall_at(global_position):
		_explode()
		queue_free()
		return
	if life <= 0.0:
		queue_free()
		return
	if friendly:
		_hit_enemies()
	elif player and not player.dead and global_position.distance_to(player.global_position) < Player.RADIUS + 5.0:
		player.take_damage(damage)
		queue_free()


func _hit_enemies() -> void:
	for e in get_tree().get_nodes_in_group("enemies"):
		if e in _hit or e.hp <= 0:
			continue
		if global_position.distance_to(e.global_position) > e.radius + 5.0:
			continue
		if splash > 0.0:
			_explode()
			queue_free()
			return
		_hit.append(e)
		e.take_damage(damage, velocity.normalized(), crit)
		if _hit.size() > pierce:
			queue_free()
			return


func _explode() -> void:
	if splash <= 0.0:
		return
	for e in get_tree().get_nodes_in_group("enemies"):
		if e.hp > 0 and global_position.distance_to(e.global_position) <= splash + e.radius:
			e.take_damage(damage, (e.global_position - global_position).normalized(), crit)
	var b := Burst.new()
	b.position = global_position
	b.radius = splash
	get_parent().add_child.call_deferred(b)


func draw_visual(ci: CanvasItem) -> void:
	Iso.draw_shadow(ci, 4.0)
	var h := Vector2(0, -18)
	match kind:
		"fireball":
			var dir := Iso.to_screen(velocity).normalized()
			ci.draw_circle(h - dir * 8.0, 4.0, Color(1, 0.4, 0.1, 0.5))
			ci.draw_circle(h, 7.0, Color(1, 0.45, 0.1))
			ci.draw_circle(h, 4.0, Color(1, 0.85, 0.4))
		"arrow":
			var dir := Iso.to_screen(velocity).normalized()
			ci.draw_line(h - dir * 10.0, h + dir * 8.0, Color(0.6, 0.45, 0.28), 2.0)
			ci.draw_colored_polygon(PackedVector2Array([h + dir * 12.0, h + dir * 6.0 + dir.orthogonal() * 3.0,
				h + dir * 6.0 - dir.orthogonal() * 3.0]), Color(0.85, 0.85, 0.9))
		_:
			ci.draw_circle(h, 5.0, Color(0.85, 0.45, 0.95))
			ci.draw_circle(h, 2.5, Color(1, 0.9, 1))
