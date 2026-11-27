extends Node2D
class_name Dungeon
## Procedurálně generovaný dungeon: místnosti propojené chodbami.

const TILE := 32
const WALL := 0
const FLOOR := 1

var width := 56
var height := 42
var grid := PackedByteArray()
var rooms: Array[Rect2i] = []
var _body: StaticBody2D


func generate(rng: RandomNumberGenerator, depth: int) -> void:
	width = 56 + mini(depth, 8) * 2
	height = 42 + mini(depth, 8)
	grid.resize(width * height)
	grid.fill(WALL)
	rooms.clear()

	var target_rooms := 7 + mini(depth, 6)
	var attempts := 0
	while rooms.size() < target_rooms and attempts < 400:
		attempts += 1
		var rw := rng.randi_range(6, 12)
		var rh := rng.randi_range(5, 9)
		var room := Rect2i(
			rng.randi_range(1, width - rw - 2),
			rng.randi_range(1, height - rh - 2),
			rw, rh)
		var free := true
		for other in rooms:
			if room.grow(2).intersects(other):
				free = false
				break
		if not free:
			continue
		_carve_rect(room)
		if not rooms.is_empty():
			_carve_corridor(_center_tile(rooms[rooms.size() - 1]), _center_tile(room), rng)
		rooms.append(room)

	_build_collision()
	queue_redraw()


func room_center(room: Rect2i) -> Vector2:
	var c := _center_tile(room)
	return Vector2(c.x * TILE + TILE * 0.5, c.y * TILE + TILE * 0.5)


func random_point_in_room(room: Rect2i, rng: RandomNumberGenerator) -> Vector2:
	var x := rng.randi_range(room.position.x + 1, room.end.x - 2)
	var y := rng.randi_range(room.position.y + 1, room.end.y - 2)
	return Vector2(x * TILE + TILE * 0.5, y * TILE + TILE * 0.5)


func is_wall_at(world_pos: Vector2) -> bool:
	var x := floori(world_pos.x / TILE)
	var y := floori(world_pos.y / TILE)
	return not _is_floor(x, y)


func has_line_of_sight(a: Vector2, b: Vector2) -> bool:
	var steps := ceili(a.distance_to(b) / (TILE * 0.5))
	for i in range(1, steps):
		if is_wall_at(a.lerp(b, float(i) / steps)):
			return false
	return true


func _center_tile(room: Rect2i) -> Vector2i:
	return room.position + room.size / 2


func _is_floor(x: int, y: int) -> bool:
	if x < 0 or y < 0 or x >= width or y >= height:
		return false
	return grid[y * width + x] == FLOOR


func _carve_rect(r: Rect2i) -> void:
	for y in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			if x > 0 and y > 0 and x < width - 1 and y < height - 1:
				grid[y * width + x] = FLOOR


func _carve_corridor(a: Vector2i, b: Vector2i, rng: RandomNumberGenerator) -> void:
	var horizontal_first := rng.randf() < 0.5
	var corner := Vector2i(b.x, a.y) if horizontal_first else Vector2i(a.x, b.y)
	_carve_line(a, corner)
	_carve_line(corner, b)


func _carve_line(a: Vector2i, b: Vector2i) -> void:
	var r := Rect2i(mini(a.x, b.x), mini(a.y, b.y), absi(a.x - b.x) + 2, absi(a.y - b.y) + 2)
	_carve_rect(r)


func _is_edge_wall(x: int, y: int) -> bool:
	if _is_floor(x, y):
		return false
	for dy in range(-1, 2):
		for dx in range(-1, 2):
			if _is_floor(x + dx, y + dy):
				return true
	return false


func _build_collision() -> void:
	if _body:
		_body.queue_free()
	_body = StaticBody2D.new()
	_body.collision_layer = 1
	_body.collision_mask = 0
	add_child(_body)
	# Sousední zdi v řádku se slučují do jednoho obdélníku.
	for y in height:
		var x := 0
		while x < width:
			if not _is_edge_wall(x, y):
				x += 1
				continue
			var start := x
			while x < width and _is_edge_wall(x, y):
				x += 1
			var rect := RectangleShape2D.new()
			rect.size = Vector2((x - start) * TILE, TILE)
			var cs := CollisionShape2D.new()
			cs.shape = rect
			cs.position = Vector2(start * TILE + rect.size.x * 0.5, y * TILE + TILE * 0.5)
			_body.add_child(cs)


func _draw() -> void:
	for y in height:
		for x in width:
			var r := Rect2(x * TILE, y * TILE, TILE, TILE)
			if _is_floor(x, y):
				var c := Color(0.22, 0.19, 0.17) if (x + y) % 2 == 0 else Color(0.2, 0.17, 0.155)
				draw_rect(r, c)
			elif _is_edge_wall(x, y):
				draw_rect(r, Color(0.36, 0.3, 0.27))
				draw_rect(Rect2(r.position + Vector2(0, TILE - 6), Vector2(TILE, 6)), Color(0.25, 0.2, 0.18))
