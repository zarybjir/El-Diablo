extends Control
class_name Hud
## Herní rozhraní: zdraví, zkušenosti, inventář, patro a zprávy.

var main: Node
var player: Player
## Počítadlo snímků (F3, na webu i parametr ?fps v adrese).
var show_fps := false
var _fps_log := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if OS.has_feature("web"):
		show_fps = str(JavaScriptBridge.eval("location.search")).contains("fps")


func _process(delta: float) -> void:
	queue_redraw()
	if show_fps:
		_fps_log += delta
		if _fps_log >= 2.0:
			_fps_log = 0.0
			print("fps %d" % Engine.get_frames_per_second())


func _draw() -> void:
	if player == null or main == null:
		return
	var font := ThemeDB.fallback_font
	var vs := get_viewport_rect().size
	var white := Color(0.92, 0.9, 0.86)

	_bar(Vector2(20, 20), Vector2(260, 22), float(player.hp) / player.max_hp,
		Color(0.75, 0.15, 0.15), "%d / %d" % [player.hp, player.max_hp])
	_bar(Vector2(20, 48), Vector2(260, 10), float(player.xp) / player.xp_to_next,
		Color(0.85, 0.7, 0.2), "")
	draw_string(font, Vector2(20, 82), "%s, úroveň %d    Poškození %d" % [Data.CLASSES[player.cls].name, player.level, player.damage],
		HORIZONTAL_ALIGNMENT_LEFT, -1, 16, white)
	draw_string(font, Vector2(20, 104), "Zlato %d    Lektvary %d/%d [Q]" % [player.gold, player.potions, Player.MAX_POTIONS],
		HORIZONTAL_ALIGNMENT_LEFT, -1, 16, white)

	var dash_ready := 1.0 - player.dash_cooldown_left / Player.DASH_COOLDOWN
	_bar(Vector2(20, 114), Vector2(120, 6), dash_ready, Color(0.4, 0.7, 1.0), "")

	if show_fps:
		draw_string(font, Vector2(vs.x - 260, 82), "%d fps" % Engine.get_frames_per_second(),
			HORIZONTAL_ALIGNMENT_RIGHT, 240, 14, Color(white, 0.7))
	draw_string(font, Vector2(vs.x - 260, 34), "Patro %d" % main.depth,
		HORIZONTAL_ALIGNMENT_RIGHT, 240, 20, white)
	draw_string(font, Vector2(vs.x - 260, 58), "Zbývající nepřátelé: %d" % main.enemies_left,
		HORIZONTAL_ALIGNMENT_RIGHT, 240, 16, white)

	if not main.touch.active:
		draw_string(font, Vector2(0, vs.y - 16),
			"WASD pohyb · levé tlačítko myši útok · mezerník úskok · Q lektvar",
			HORIZONTAL_ALIGNMENT_CENTER, vs.x, 14, Color(white, 0.6))

	if vs.y > vs.x:
		draw_string(font, Vector2(0, vs.y * 0.5), "Hra je určená na šířku – otoč zařízení",
			HORIZONTAL_ALIGNMENT_CENTER, vs.x, 32, Color(1, 0.9, 0.6))

	if main.message_alpha() > 0.0:
		draw_string(font, Vector2(0, vs.y * 0.3), main.message,
			HORIZONTAL_ALIGNMENT_CENTER, vs.x, 28, Color(1, 0.9, 0.6, main.message_alpha()))


func _bar(pos: Vector2, size: Vector2, ratio: float, color: Color, label: String) -> void:
	draw_rect(Rect2(pos, size), Color(0, 0, 0, 0.6))
	draw_rect(Rect2(pos, Vector2(size.x * clampf(ratio, 0.0, 1.0), size.y)), color)
	draw_rect(Rect2(pos, size), Color(1, 1, 1, 0.25), false, 1.0)
	if label != "":
		draw_string(ThemeDB.fallback_font, pos + Vector2(0, size.y - 5), label,
			HORIZONTAL_ALIGNMENT_CENTER, size.x, 14, Color.WHITE)
