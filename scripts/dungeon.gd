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
## Postava, kolem které se zdi před ní zprůhlední.
var focus: Node2D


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
	_build_visuals()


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


# ---------- izometrické vykreslení ----------

const WALL_HEIGHT := 40.0
## Okraj kolem postavy (polovina šířky, přesah nad hlavou), ve kterém zeď zprůhlední.
const SEE_THROUGH_MARGIN := Vector2(16, 6)


func _build_visuals() -> void:
	for c in get_children():
		if c != _body:
			c.queue_free()
	var floor_layer := TileLayer.new()
	floor_layer.dungeon = self
	floor_layer.z_index = -1
	add_child(floor_layer)
	# Zdi po diagonálách (x + y), aby se správně překrývaly s postavami.
	var strips := {}
	for y in height:
		for x in width:
			if _is_edge_wall(x, y):
				if not strips.has(x + y):
					strips[x + y] = []
				strips[x + y].append(Vector2i(x, y))
	for d in strips:
		var strip := TileLayer.new()
		strip.dungeon = self
		strip.walls = strips[d]
		strip.diagonal = d
		strip.z_index = (d + 1) * Iso.Z_PER_TILE
		add_child(strip)


# Podlaha i zdi se skládají do jednoho pole trojúhelníků na vrstvu = jedno volání kreslení.
# Samostatné polygony po dlaždicích (tisíce volání) se ve WebGL sekaly.

func _draw_floor(ci: CanvasItem) -> void:
	var batch := TriBatch.new()
	for y in height:
		for x in width:
			if _is_floor(x, y):
				var c := Color(0.24, 0.205, 0.18) if (x + y) % 2 == 0 else Color(0.215, 0.185, 0.165)
				batch.quad(_diamond(x, y, 0.0), c)
	batch.flush(ci)


func _draw_walls(ci: CanvasItem, tiles: Array) -> void:
	var batch := TriBatch.new()
	var edges := PackedVector2Array()
	var edge_colors := PackedColorArray()
	var up := Vector2(0, -WALL_HEIGHT)
	for t: Vector2i in tiles:
		var a := _wall_alpha(t)
		var e := Iso.to_screen(Vector2(t.x + 1, t.y) * TILE)
		var s := Iso.to_screen(Vector2(t.x + 1, t.y + 1) * TILE)
		var w := Iso.to_screen(Vector2(t.x, t.y + 1) * TILE)
		batch.quad(PackedVector2Array([w, s, s + up, w + up]), Color(0.3, 0.25, 0.22, a))
		batch.quad(PackedVector2Array([s, e, e + up, s + up]), Color(0.22, 0.18, 0.16, a))
		var top := _diamond(t.x, t.y, WALL_HEIGHT)
		batch.quad(top, Color(0.42, 0.36, 0.32, a))
		var edge := Color(0.5, 0.44, 0.39, a)
		for k in 4:
			edges.append(top[k])
			edges.append(top[(k + 1) % 4])
			edge_colors.append(edge)
	batch.flush(ci)
	ci.draw_multiline_colors(edges, edge_colors, 1.0)


## Zeď se kreslí poloprůhledně, jen když je před postavou a na obrazovce ji překrývá.
func _wall_alpha(t: Vector2i) -> float:
	if focus == null:
		return 1.0
	var f := focus.global_position / TILE
	if t.x + t.y + 1 <= f.x + f.y:
		return 1.0
	var c := Iso.to_screen((Vector2(t) + Vector2(0.5, 0.5)) * TILE)
	var block := Rect2(c.x - TILE, c.y - TILE * 0.5 - WALL_HEIGHT, TILE * 2.0, TILE + WALL_HEIGHT)
	var feet := Iso.to_screen(focus.global_position)
	var body := Rect2(feet.x - SEE_THROUGH_MARGIN.x, feet.y - Player.BODY_H - SEE_THROUGH_MARGIN.y,
		SEE_THROUGH_MARGIN.x * 2.0, Player.BODY_H + SEE_THROUGH_MARGIN.y)
	return 0.3 if block.intersects(body) else 1.0


func _diamond(x: int, y: int, h: float) -> PackedVector2Array:
	var up := Vector2(0, -h)
	return PackedVector2Array([
		Iso.to_screen(Vector2(x, y) * TILE) + up,
		Iso.to_screen(Vector2(x + 1, y) * TILE) + up,
		Iso.to_screen(Vector2(x + 1, y + 1) * TILE) + up,
		Iso.to_screen(Vector2(x, y + 1) * TILE) + up,
	])


class TileLayer extends Node2D:
	var dungeon: Dungeon
	var walls: Array = []  # prázdné = podlaha
	var diagonal := 0
	var _near := false

	func _process(_delta: float) -> void:
		if walls.is_empty() or dungeon.focus == null:
			return
		var f := dungeon.focus.global_position / Dungeon.TILE
		var ahead := diagonal + 1 - (f.x + f.y)
		var near := ahead > 0.0 and ahead < 9.0
		if near or _near:
			queue_redraw()
		_near = near

	func _draw() -> void:
		if walls.is_empty():
			dungeon._draw_floor(self)
		else:
			dungeon._draw_walls(self, walls)


## Sada trojúhelníků s barvami vrcholů, odeslaná najednou.
class TriBatch:
	var points := PackedVector2Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()

	func quad(q: PackedVector2Array, c: Color) -> void:
		var base := points.size()
		points.append_array(q)
		for k in 4:
			colors.append(c)
		indices.append_array([base, base + 1, base + 2, base, base + 2, base + 3])

	func flush(ci: CanvasItem) -> void:
		if not indices.is_empty():
			RenderingServer.canvas_item_add_triangle_array(ci.get_canvas_item(), indices, points, colors)
