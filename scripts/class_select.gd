extends Control
class_name ClassSelect
## Výběr postavy na začátku hry. Hra je mezitím pozastavená.
## Ovládání: myš, dotyk, klávesy 1–3 nebo šipky + Enter / mezerník.

signal chosen(id: String)

## Naposledy zvolená postava – po smrti zůstane předvybraná.
static var last_choice := "warrior"

var _selected := 0
var _t := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_selected = maxi(Data.CLASS_ORDER.find(last_choice), 0)


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _cards() -> Array[Rect2]:
	var vs := get_viewport_rect().size
	var w := minf(300.0, (vs.x - 80.0) / 3.0)
	var h := minf(380.0, vs.y - 170.0)
	var gap := 20.0
	var x0 := (vs.x - (w * 3.0 + gap * 2.0)) * 0.5
	var y0 := maxf(100.0, (vs.y - h) * 0.5 + 20.0)
	var out: Array[Rect2] = []
	for i in 3:
		out.append(Rect2(x0 + i * (w + gap), y0, w, h))
	return out


func _card_at(pos: Vector2) -> int:
	var cards := _cards()
	for i in cards.size():
		if cards[i].has_point(pos):
			return i
	return -1


func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var i := _card_at(event.position)
		if i >= 0:
			_selected = i
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var i := _card_at(event.position)
		if i >= 0:
			_choose(i)
	elif event is InputEventScreenTouch and event.pressed:
		var i := _card_at(event.position)
		if i >= 0:
			_choose(i)
	elif event is InputEventKey and event.pressed and not event.echo:
		match event.physical_keycode:
			KEY_1, KEY_2, KEY_3:
				_choose(event.physical_keycode - KEY_1)
			KEY_LEFT, KEY_A:
				_selected = (_selected + 2) % 3
			KEY_RIGHT, KEY_D:
				_selected = (_selected + 1) % 3
			KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
				_choose(_selected)


func _choose(i: int) -> void:
	var id: String = Data.CLASS_ORDER[i]
	last_choice = id
	get_viewport().set_input_as_handled()
	chosen.emit(id)
	queue_free()


func _draw() -> void:
	var font := ThemeDB.fallback_font
	var vs := get_viewport_rect().size
	var white := Color(0.92, 0.9, 0.86)
	draw_rect(Rect2(Vector2.ZERO, vs), Color(0.04, 0.03, 0.05, 0.92))
	draw_string(font, Vector2(0, 64), "Výběr postavy", HORIZONTAL_ALIGNMENT_CENTER, vs.x, 32, white)

	var cards := _cards()
	for i in cards.size():
		var r := cards[i]
		var id: String = Data.CLASS_ORDER[i]
		var c: Dictionary = Data.CLASSES[id]
		var sel := i == _selected
		draw_rect(r, Color(0.16, 0.13, 0.12) if sel else Color(0.1, 0.085, 0.08))
		draw_rect(r, Color(1, 0.85, 0.45, 0.9) if sel else Color(1, 1, 1, 0.15), false, 2.0)

		# náhled postavy
		var feet := r.position + Vector2(r.size.x * 0.5, 120)
		draw_set_transform(feet, 0.0, Vector2(1.6, 1.6))
		var aim := Vector2.from_angle(-0.4 + sin(_t * 1.5) * 0.3)
		Player.draw_hero(self, id, aim, Color.WHITE, 0.5 + 0.5 * sin(_t * 3.0) if sel else 0.0)
		draw_set_transform(Vector2.ZERO)

		var x := r.position.x + 16.0
		var w := r.size.x - 32.0
		var y := r.position.y + 156.0
		draw_string(font, Vector2(x, y), "%d  %s" % [i + 1, c.name], HORIZONTAL_ALIGNMENT_LEFT, w, 22, white)
		draw_string(font, Vector2(x, y + 24), c.weapon, HORIZONTAL_ALIGNMENT_LEFT, w, 15, Color(1, 0.85, 0.45))
		var stats := "Zdraví %d   Poškození %d\nÚtoků za sekundu %.1f" % [c.hp, c.damage, 1.0 / c.cooldown]
		draw_multiline_string(font, Vector2(x, y + 50), stats, HORIZONTAL_ALIGNMENT_LEFT, w, 14, -1,
			Color(white, 0.8))
		draw_multiline_string(font, Vector2(x, y + 100), c.desc, HORIZONTAL_ALIGNMENT_LEFT, w, 14, -1,
			Color(white, 0.65))

	draw_string(font, Vector2(0, vs.y - 24), "Klávesy 1–3, šipky a Enter, nebo klepnutí na postavu",
		HORIZONTAL_ALIGNMENT_CENTER, vs.x, 14, Color(white, 0.5))
