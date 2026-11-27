extends Control
class_name TouchControls
## Dotykové ovládání: joystick v levé polovině obrazovky, tlačítka útoku, úskoku a lektvaru vpravo.
## Zobrazí se po prvním dotyku a převádí dotyky na stejné akce jako klávesnice.

const STICK_RADIUS := 80.0

var main: Node
var player: Player
var active := false

var _stick_id := -1
var _stick_origin := Vector2.ZERO
var _stick_pos := Vector2.ZERO
var _buttons := {}  # akce -> id prstu, který ji drží


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _layout() -> Dictionary:
	var vs := get_viewport_rect().size
	return {
		"attack": [Vector2(vs.x - 140, vs.y - 140), 72.0, "Útok"],
		"dash": [Vector2(vs.x - 290, vs.y - 90), 48.0, "Úskok"],
		"potion": [Vector2(vs.x - 120, vs.y - 300), 44.0, "Lektvar"],
	}


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		active = true
		player.auto_aim = true
		if event.pressed:
			_on_press(event.index, event.position)
		else:
			_on_release(event.index)
	elif event is InputEventScreenDrag and event.index == _stick_id:
		_stick_pos = event.position
		_apply_stick()


func _on_press(id: int, pos: Vector2) -> void:
	if player.dead:
		get_tree().reload_current_scene()
		return
	var layout := _layout()
	for action in layout:
		var b: Array = layout[action]
		if pos.distance_to(b[0]) <= b[1] * 1.25:
			_buttons[action] = id
			Input.action_press(action)
			return
	if pos.x < get_viewport_rect().size.x * 0.5 and _stick_id == -1:
		_stick_id = id
		_stick_origin = pos
		_stick_pos = pos
		_apply_stick()


func _on_release(id: int) -> void:
	if id == _stick_id:
		_stick_id = -1
		_stick_pos = _stick_origin
		_apply_stick()
	for action in _buttons.keys():
		if _buttons[action] == id:
			_buttons.erase(action)
			Input.action_release(action)


func _apply_stick() -> void:
	var v := (_stick_pos - _stick_origin) / STICK_RADIUS
	if v.length() > 1.0:
		v = v.normalized()
	for pair in [["move_left", -v.x], ["move_right", v.x], ["move_up", -v.y], ["move_down", v.y]]:
		if pair[1] > 0.05:
			Input.action_press(pair[0], pair[1])
		else:
			Input.action_release(pair[0])


func _process(_delta: float) -> void:
	if active:
		queue_redraw()


func _draw() -> void:
	if not active:
		return
	var font := ThemeDB.fallback_font
	if _stick_id != -1:
		draw_circle(_stick_origin, STICK_RADIUS, Color(1, 1, 1, 0.08))
		draw_arc(_stick_origin, STICK_RADIUS, 0, TAU, 40, Color(1, 1, 1, 0.3), 2.0)
		var knob := _stick_origin + (_stick_pos - _stick_origin).limit_length(STICK_RADIUS)
		draw_circle(knob, 32.0, Color(1, 1, 1, 0.3))
	var layout := _layout()
	for action in layout:
		var b: Array = layout[action]
		var held := _buttons.has(action)
		draw_circle(b[0], b[1], Color(1, 1, 1, 0.25 if held else 0.1))
		draw_arc(b[0], b[1], 0, TAU, 40, Color(1, 1, 1, 0.4), 2.0)
		var label: String = b[2]
		if action == "potion":
			label = "%s %d" % [label, player.potions]
		draw_string(font, b[0] + Vector2(-b[1], 6), label, HORIZONTAL_ALIGNMENT_CENTER, b[1] * 2.0, 16,
			Color(1, 1, 1, 0.75))
