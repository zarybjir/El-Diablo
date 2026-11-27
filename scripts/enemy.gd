extends CharacterBody2D
class_name Enemy
## Nepřítel. Druhy: "ghoul" (na blízko), "spitter" (na dálku), "brute" (silný a pomalý).

signal died(enemy: Enemy)

var kind := "ghoul"
var radius := 13.0
var max_hp := 40
var hp := 40
var speed := 125.0
var damage := 9
var xp_value := 14
var attack_cooldown := 0.9
var color := Color(0.5, 0.75, 0.4)
var aggro_range := 330.0

var player: Player
var projectiles_parent: Node
var dungeon: Dungeon

var _cd := 0.0
var _flash := 0.0
var _knock := Vector2.ZERO
var _aggro := false
var _strafe := 1.0


func setup(p_kind: String, depth: int) -> void:
	kind = p_kind
	match kind:
		"ghoul":
			radius = 13.0; max_hp = 40; speed = 125.0; damage = 9
			xp_value = 14; attack_cooldown = 0.9; color = Color(0.5, 0.75, 0.4)
		"spitter":
			radius = 12.0; max_hp = 28; speed = 105.0; damage = 7
			xp_value = 18; attack_cooldown = 1.6; color = Color(0.65, 0.4, 0.8)
		"brute":
			radius = 22.0; max_hp = 160; speed = 80.0; damage = 20
			xp_value = 60; attack_cooldown = 1.4; color = Color(0.7, 0.3, 0.22)
			aggro_range = 260.0
	var hp_scale := 1.0 + (depth - 1) * 0.18
	max_hp = int(max_hp * hp_scale)
	hp = max_hp
	damage = int(damage * (1.0 + (depth - 1) * 0.12))
	xp_value = int(xp_value * (1.0 + (depth - 1) * 0.1))


func _ready() -> void:
	add_to_group("enemies")
	collision_layer = 4
	collision_mask = 1 | 2 | 4
	var circle := CircleShape2D.new()
	circle.radius = radius
	var shape := CollisionShape2D.new()
	shape.shape = circle
	add_child(shape)
	IsoVisual.attach(self)
	_strafe = 1.0 if randf() < 0.5 else -1.0


func _physics_process(delta: float) -> void:
	_cd = maxf(_cd - delta, 0.0)
	_flash = maxf(_flash - delta, 0.0)
	var desired := Vector2.ZERO

	if player and not player.dead:
		var to := player.global_position - global_position
		var dist := to.length()
		if not _aggro and dist < aggro_range \
				and (dungeon == null or dungeon.has_line_of_sight(global_position, player.global_position)):
			_aggro = true
		if _aggro:
			var dir := to / maxf(dist, 0.001)
			if kind == "spitter":
				if dist > 260.0:
					desired = dir * speed
				elif dist < 170.0:
					desired = -dir * speed
				else:
					desired = dir.orthogonal() * _strafe * speed * 0.6
				if _cd <= 0.0 and dist < 420.0:
					_shoot(dir)
			else:
				var reach := radius + Player.RADIUS
				if dist > reach + 2.0:
					desired = dir * speed
				if dist <= reach + 8.0 and _cd <= 0.0:
					player.take_damage(damage)
					_cd = attack_cooldown

	velocity = desired + _knock
	_knock = _knock.move_toward(Vector2.ZERO, 1400.0 * delta)
	move_and_slide()


func _shoot(dir: Vector2) -> void:
	_cd = attack_cooldown
	var p := Projectile.new()
	p.position = global_position + dir * (radius + 4.0)
	p.velocity = dir * 300.0
	p.damage = damage
	p.player = player
	p.dungeon = dungeon
	projectiles_parent.add_child(p)


func take_damage(amount: int, dir: Vector2, crit: bool) -> void:
	if hp <= 0:
		return
	hp -= amount
	_flash = 0.1
	_aggro = true
	_knock = dir * (120.0 if kind == "brute" else 320.0)
	var text := str(amount) + ("!" if crit else "")
	var col := Color(1, 0.85, 0.2) if crit else Color(1, 1, 1)
	get_tree().current_scene.spawn_text(global_position, text, col, _height() + 12.0)
	if hp <= 0:
		died.emit(self)
		queue_free()


func _height() -> float:
	match kind:
		"brute":
			return 58.0
		"spitter":
			return 40.0
	return 30.0


func draw_visual(ci: CanvasItem) -> void:
	Iso.draw_shadow(ci, radius)
	var body := Color(1, 1, 1) if _flash > 0.0 else color
	var h := _height()
	var w := radius * 1.6
	if kind == "brute":
		# rohy
		for sx in [-1.0, 1.0]:
			var base := Vector2(sx * w * 0.3, -h + 6)
			ci.draw_colored_polygon(PackedVector2Array([base, base + Vector2(sx * 8, -4),
				base + Vector2(sx * 12, -16)]), Color(0.9, 0.85, 0.7))
	Iso.draw_figure(ci, w, h, body)
	if kind == "spitter":
		ci.draw_circle(Vector2(0, -h * 0.55), w * 0.32, Color(0.95, 0.55, 0.95))
	if kind == "ghoul":
		ci.draw_line(Vector2(-w * 0.5, -h * 0.5), Vector2(-w * 0.5 - 6, -h * 0.2), color.darkened(0.3), 3.0)
		ci.draw_line(Vector2(w * 0.5, -h * 0.5), Vector2(w * 0.5 + 6, -h * 0.2), color.darkened(0.3), 3.0)
	if player:
		var look := Iso.to_screen(player.global_position - global_position).normalized()
		var eye := Vector2(look.x * w * 0.2, -h + w * 0.5)
		ci.draw_circle(eye + Vector2(-w * 0.18, 0), 2.5, Color(1, 0.9, 0.3))
		ci.draw_circle(eye + Vector2(w * 0.18, 0), 2.5, Color(1, 0.9, 0.3))
	if hp < max_hp:
		var bw := maxf(w * 1.4, 26.0)
		var top := Vector2(-bw * 0.5, -h - 12)
		ci.draw_rect(Rect2(top, Vector2(bw, 4)), Color(0, 0, 0, 0.6))
		ci.draw_rect(Rect2(top, Vector2(bw * float(hp) / max_hp, 4)), Color(0.85, 0.2, 0.2))
