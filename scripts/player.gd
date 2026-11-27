extends CharacterBody2D
class_name Player
## Hráčská postava: pohyb, útok na blízko, úskok, lektvary, zkušenosti.

signal died

const RADIUS := 14.0
const SPEED := 220.0
const DASH_SPEED := 650.0
const DASH_TIME := 0.15
const DASH_COOLDOWN := 0.8
const ATTACK_COOLDOWN := 0.35
const ATTACK_RANGE := 62.0
const ATTACK_ARC := 1.92  # cca 110°
const SWING_TIME := 0.15
const MAX_POTIONS := 5
const CRIT_CHANCE := 0.12

var max_hp := 100
var hp := 100
var damage := 20
var level := 1
var xp := 0
var xp_to_next := 50
var gold := 0
var potions := 2
var dead := false
## Při dotykovém ovládání se míří na nejbližšího nepřítele, jinak ve směru pohybu.
var auto_aim := false

var dash_cooldown_left := 0.0
var _attack_timer := 0.0
var _dash_timer := 0.0
var _dash_dir := Vector2.ZERO
var _swing_time := 0.0
var _swing_angle := 0.0
var _hurt_flash := 0.0
var _invuln := 0.0
var _last_move := Vector2.RIGHT
var visual: IsoVisual


func _ready() -> void:
	add_to_group("player")
	collision_layer = 2
	collision_mask = 1 | 4
	var circle := CircleShape2D.new()
	circle.radius = RADIUS
	var shape := CollisionShape2D.new()
	shape.shape = circle
	add_child(shape)
	visual = IsoVisual.attach(self)
	# Obrys postavy přes zdi, aby byla vidět i za nimi.
	IsoVisual.attach(self, &"draw_xray", 4000, true)


func _physics_process(delta: float) -> void:
	_attack_timer = maxf(_attack_timer - delta, 0.0)
	_dash_timer = maxf(_dash_timer - delta, 0.0)
	dash_cooldown_left = maxf(dash_cooldown_left - delta, 0.0)
	_swing_time = maxf(_swing_time - delta, 0.0)
	_hurt_flash = maxf(_hurt_flash - delta, 0.0)
	_invuln = maxf(_invuln - delta, 0.0)
	if dead:
		return

	# Vstup je ve směru obrazovky, pohyb probíhá ve světě.
	var input := Iso.screen_dir_to_world(Input.get_vector("move_left", "move_right", "move_up", "move_down"))
	if input != Vector2.ZERO:
		_last_move = input.normalized()
	if Input.is_action_just_pressed("dash") and dash_cooldown_left <= 0.0:
		_dash_dir = input if input != Vector2.ZERO else _aim_dir()
		_dash_timer = DASH_TIME
		dash_cooldown_left = DASH_COOLDOWN
		_invuln = maxf(_invuln, DASH_TIME)

	velocity = _dash_dir * DASH_SPEED if _dash_timer > 0.0 else input * SPEED

	if Input.is_action_pressed("attack") and _attack_timer <= 0.0:
		_attack()
	if Input.is_action_just_pressed("potion"):
		use_potion()

	move_and_slide()


func _aim_dir() -> Vector2:
	if auto_aim:
		var best: Node2D = null
		var best_d := 220.0
		for e in get_tree().get_nodes_in_group("enemies"):
			var dist := global_position.distance_to(e.global_position)
			if dist < best_d:
				best_d = dist
				best = e
		return (best.global_position - global_position).normalized() if best else _last_move
	var d := Iso.to_world(get_global_mouse_position()) - global_position
	return d.normalized() if d.length() > 0.01 else Vector2.RIGHT


func _attack() -> void:
	_attack_timer = ATTACK_COOLDOWN
	var dir := _aim_dir()
	_swing_angle = dir.angle()
	_swing_time = SWING_TIME
	for e in get_tree().get_nodes_in_group("enemies"):
		var to: Vector2 = e.global_position - global_position
		if to.length() > ATTACK_RANGE + e.radius:
			continue
		if absf(angle_difference(_swing_angle, to.angle())) > ATTACK_ARC * 0.5 and to.length() > e.radius + RADIUS:
			continue
		var crit := randf() < CRIT_CHANCE
		var dmg := damage + randi_range(-2, 3)
		if crit:
			dmg *= 2
		e.take_damage(dmg, dir, crit)


func take_damage(amount: int) -> void:
	if dead or _invuln > 0.0:
		return
	hp = maxi(hp - amount, 0)
	_hurt_flash = 0.15
	_invuln = 0.35
	_main().spawn_text(global_position, str(amount), Color(1, 0.35, 0.35))
	if hp <= 0:
		dead = true
		velocity = Vector2.ZERO
		died.emit()


func use_potion() -> void:
	if potions <= 0 or hp >= max_hp:
		return
	potions -= 1
	var heal := int(max_hp * 0.4)
	hp = mini(hp + heal, max_hp)
	_main().spawn_text(global_position, "+%d" % heal, Color(0.4, 1, 0.4))


func can_collect(kind: String) -> bool:
	return kind != "potion" or potions < MAX_POTIONS


func collect(kind: String, amount: int) -> void:
	match kind:
		"gold":
			gold += amount
			_main().spawn_text(global_position, "+%d" % amount, Color(1, 0.85, 0.3))
		"potion":
			potions = mini(potions + amount, MAX_POTIONS)


func gain_xp(amount: int) -> void:
	xp += amount
	while xp >= xp_to_next:
		xp -= xp_to_next
		level += 1
		xp_to_next = int(xp_to_next * 1.4) + 10
		max_hp += 15
		hp = max_hp
		damage += 4
		_main().spawn_text(global_position, "Úroveň %d" % level, Color(1, 0.9, 0.4), 64.0)


func _main() -> Node:
	return get_tree().current_scene


const BODY_W := 20.0
const BODY_H := 38.0


func draw_visual(ci: CanvasItem) -> void:
	# ---------- na zemi ----------
	ci.draw_set_transform_matrix(Iso.MATRIX)
	ci.draw_circle(Vector2.ZERO, RADIUS, Color(0, 0, 0, 0.35))
	if _swing_time > 0.0:
		var pts := PackedVector2Array([Vector2.ZERO])
		var steps := 12
		for i in steps + 1:
			var a := _swing_angle - ATTACK_ARC * 0.5 + ATTACK_ARC * i / steps
			pts.append(Vector2.from_angle(a) * ATTACK_RANGE)
		ci.draw_colored_polygon(pts, Color(1, 0.9, 0.6, 0.35 * _swing_time / SWING_TIME))
	ci.draw_set_transform_matrix(Transform2D.IDENTITY)

	# ---------- postava ----------
	var body := Color(0.35, 0.55, 0.9)
	if dead:
		body = Color(0.35, 0.35, 0.38)
		ci.draw_set_transform_matrix(Transform2D(PI / 2, Vector2(0, -6)))
		Iso.draw_figure(ci, BODY_W, BODY_H, body)
		ci.draw_set_transform_matrix(Transform2D.IDENTITY)
		return
	if _hurt_flash > 0.0:
		body = Color(1, 0.4, 0.4)
	elif _dash_timer > 0.0:
		body = body.lightened(0.4)
	var aim := Iso.to_screen(_aim_dir()).normalized()
	var hand := Vector2(aim.x * 8.0, -BODY_H * 0.5)
	var blade_back := aim.y < 0.0  # meč míří od kamery → kreslí se za tělem
	if blade_back:
		_draw_blade(ci, hand, aim)
	Iso.draw_figure(ci, BODY_W, BODY_H, body)
	ci.draw_circle(Vector2(0, -BODY_H + 8), 6.5, Color(0.93, 0.8, 0.68))
	if not blade_back:
		_draw_blade(ci, hand, aim)


func _draw_blade(ci: CanvasItem, hand: Vector2, aim: Vector2) -> void:
	ci.draw_line(hand, hand + aim * 28.0, Color(0.85, 0.87, 0.92), 3.5)
	ci.draw_line(hand - aim.orthogonal() * 5.0, hand + aim.orthogonal() * 5.0, Color(0.55, 0.45, 0.3), 3.0)


func draw_xray(ci: CanvasItem) -> void:
	if dead:
		return
	var c := Color(0.6, 0.8, 1.0, 0.35)
	var r := BODY_W * 0.5
	ci.draw_arc(Vector2(0, -BODY_H + r), r, PI, TAU, 12, c, 2.0)
	ci.draw_arc(Vector2(0, -r), r, 0, PI, 12, c, 2.0)
	ci.draw_line(Vector2(-r, -BODY_H + r), Vector2(-r, -r), c, 2.0)
	ci.draw_line(Vector2(r, -BODY_H + r), Vector2(r, -r), c, 2.0)
