extends Node2D
## Hlavní smyčka hry: generování pater, spawn nepřátel, loot a přechod na další patro.

const START_SAFE_RADIUS := 360.0

var rng := RandomNumberGenerator.new()
var depth := 1
var enemies_left := 0
var kills := 0
var message := ""

var dungeon: Dungeon
var stairs: Stairs
var entities: Node2D
var player: Player
var camera: Camera2D
var hud: Hud
var touch: TouchControls

var _message_time := 0.0
var _message_duration := 1.0


func _ready() -> void:
	_setup_input()
	rng.randomize()

	dungeon = Dungeon.new()
	add_child(dungeon)
	stairs = Stairs.new()
	add_child(stairs)
	entities = Node2D.new()
	add_child(entities)

	player = Player.new()
	player.died.connect(_on_player_died)
	add_child(player)
	camera = Camera2D.new()
	camera.zoom = Vector2(1.15, 1.15)
	camera.position_smoothing_enabled = true
	camera.position_smoothing_speed = 8.0
	player.visual.add_child(camera)

	var layer := CanvasLayer.new()
	add_child(layer)
	hud = Hud.new()
	hud.main = self
	hud.player = player
	layer.add_child(hud)
	touch = TouchControls.new()
	touch.main = self
	touch.player = player
	layer.add_child(touch)

	dungeon.focus = player
	_new_floor()

	# Hra čeká na výběr postavy.
	get_tree().paused = true
	var select := ClassSelect.new()
	select.chosen.connect(start_game)
	layer.add_child(select)


func start_game(class_id: String) -> void:
	player.apply_class(class_id)
	get_tree().paused = false
	show_message("Patro %d" % depth, 2.0)


func _process(delta: float) -> void:
	_message_time = maxf(_message_time - delta, 0.0)
	if Input.is_action_just_pressed("toggle_fps"):
		hud.show_fps = not hud.show_fps
	if player.dead:
		if Input.is_action_just_pressed("restart"):
			get_tree().reload_current_scene()
		return
	if stairs.active and player.global_position.distance_to(stairs.global_position) < 26.0:
		depth += 1
		_new_floor()


func _new_floor() -> void:
	for c in entities.get_children():
		c.queue_free()
	enemies_left = 0
	dungeon.generate(rng, depth)

	player.global_position = dungeon.room_center(dungeon.rooms[0])
	player.visual.sync()
	camera.reset_smoothing()

	# Schodiště (a jeho strážce) v místnosti nejdál od startu.
	var last: Rect2i = dungeon.rooms[1]
	for r in dungeon.rooms:
		if dungeon.room_center(r).distance_to(player.global_position) \
				> dungeon.room_center(last).distance_to(player.global_position):
			last = r
	stairs.position = dungeon.room_center(last)
	stairs.active = false

	for i in range(1, dungeon.rooms.size()):
		var room: Rect2i = dungeon.rooms[i]
		var count := rng.randi_range(2, 3 + int(depth / 2.0))
		for j in count:
			var kind := "spitter" if rng.randf() < 0.2 + depth * 0.03 else "ghoul"
			var pos := _safe_spawn_point(room)
			if pos != Vector2.INF:
				_spawn_enemy(kind, pos)
	_spawn_enemy("brute", dungeon.room_center(last) + Vector2(0, -48))
	if depth % 3 == 0:
		_spawn_enemy("brute", dungeon.room_center(last) + Vector2(0, 48))

	show_message("Patro %d" % depth, 2.0)


## Bod v místnosti, odkud nepřítel nevidí na start (hráč má na začátku chvíli klid).
func _safe_spawn_point(room: Rect2i) -> Vector2:
	var start := player.global_position
	for attempt in 8:
		var pos := dungeon.random_point_in_room(room, rng)
		var too_close := pos.distance_to(start) < START_SAFE_RADIUS
		if not too_close and not (pos.distance_to(start) < 520.0 and dungeon.has_line_of_sight(pos, start)):
			return pos
	return Vector2.INF


func _spawn_enemy(kind: String, pos: Vector2) -> void:
	var e := Enemy.new()
	e.setup(kind, depth)
	e.player = player
	e.dungeon = dungeon
	e.projectiles_parent = entities
	e.position = pos
	e.died.connect(_on_enemy_died)
	entities.add_child(e)
	enemies_left += 1


func _spawn_pickup(kind: String, amount: int, pos: Vector2) -> void:
	var p := Pickup.new()
	p.kind = kind
	p.amount = amount
	p.player = player
	p.position = pos + Vector2(rng.randf_range(-10, 10), rng.randf_range(-10, 10))
	entities.add_child.call_deferred(p)


func _on_enemy_died(e: Enemy) -> void:
	enemies_left -= 1
	kills += 1
	player.gain_xp(e.xp_value)
	var is_brute := e.kind == "brute"
	var gold := rng.randi_range(1, 4) * depth + (15 if is_brute else 0)
	_spawn_pickup("gold", gold, e.global_position)
	if rng.randf() < (0.5 if is_brute else 0.12):
		_spawn_pickup("potion", 1, e.global_position)
	if enemies_left <= 0:
		stairs.active = true
		show_message("Schodiště na další patro je otevřené", 2.5)


func _on_player_died() -> void:
	show_message("Postava padla na patře %d (poraženo nepřátel: %d). Nová hra: R nebo klepnutí" % [depth, kills], 1e9)


## Text nad místem ve světě; `lift` = výška nad zemí v pixelech obrazovky.
func spawn_text(pos: Vector2, text: String, color: Color, lift := 48.0) -> void:
	var t := FloatingText.new()
	t.text = text
	t.color = color
	t.z_index = 4000
	t.position = Iso.to_screen(pos) + Vector2(0, -lift)
	entities.add_child.call_deferred(t)


func show_message(text: String, duration: float) -> void:
	message = text
	_message_time = duration
	_message_duration = duration


func message_alpha() -> float:
	if _message_time <= 0.0:
		return 0.0
	return clampf(_message_time / minf(_message_duration, 0.6), 0.0, 1.0)


func _setup_input() -> void:
	var keys := {
		"move_up": [KEY_W, KEY_UP],
		"move_down": [KEY_S, KEY_DOWN],
		"move_left": [KEY_A, KEY_LEFT],
		"move_right": [KEY_D, KEY_RIGHT],
		"dash": [KEY_SPACE],
		"potion": [KEY_Q],
		"restart": [KEY_R],
		"toggle_fps": [KEY_F3],
	}
	for action in keys:
		if InputMap.has_action(action):
			continue
		InputMap.add_action(action)
		for k in keys[action]:
			var ev := InputEventKey.new()
			ev.physical_keycode = k
			InputMap.action_add_event(action, ev)
	if not InputMap.has_action("attack"):
		InputMap.add_action("attack")
		var mb := InputEventMouseButton.new()
		mb.button_index = MOUSE_BUTTON_LEFT
		InputMap.action_add_event("attack", mb)
