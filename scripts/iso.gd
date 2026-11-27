extends RefCounted
class_name Iso
## Izometrická projekce. Herní logika běží na rovné mapě („svět“, pohled shora),
## vykreslování převádí souřadnice na obrazovku v poměru 2:1.

## Svět → obrazovka: osa x jde doprava dolů, osa y doleva dolů.
const MATRIX := Transform2D(Vector2(1, 0.5), Vector2(-1, 0.5), Vector2.ZERO)
## Kolik jednotek z_index připadá na jednu dlaždici hloubky.
const Z_PER_TILE := 4


static func to_screen(world: Vector2) -> Vector2:
	return Vector2(world.x - world.y, (world.x + world.y) * 0.5)


static func to_world(screen: Vector2) -> Vector2:
	return Vector2(screen.x * 0.5 + screen.y, screen.y - screen.x * 0.5)


## Směr na obrazovce (vstup z klávesnice, joysticku) → směr ve světě se stejnou velikostí.
static func screen_dir_to_world(dir: Vector2) -> Vector2:
	if dir == Vector2.ZERO:
		return Vector2.ZERO
	return to_world(dir).normalized() * minf(dir.length(), 1.0)


## Pořadí kreslení podle hloubky (co je blíž ke kameře, kreslí se později).
static func depth(world: Vector2) -> int:
	return floori((world.x + world.y) / Dungeon.TILE * Z_PER_TILE)


## Vzpřímená postava: kapsle s obrysem, nohy v počátku.
static func draw_figure(ci: CanvasItem, w: float, h: float, col: Color) -> void:
	var r := w * 0.5
	var top := Vector2(0, -h + r)
	var bottom := Vector2(0, -r)
	var dark := col.darkened(0.6)
	ci.draw_circle(bottom, r + 1.5, dark)
	ci.draw_circle(top, r + 1.5, dark)
	ci.draw_rect(Rect2(-r - 1.5, top.y, w + 3.0, bottom.y - top.y), dark)
	ci.draw_circle(bottom, r, col)
	ci.draw_circle(top, r, col)
	ci.draw_rect(Rect2(-r, top.y, w, bottom.y - top.y), col)
	# jednoduché stínování: světlejší levá strana
	ci.draw_rect(Rect2(-r * 0.7, top.y, r * 0.5, bottom.y - top.y), col.lightened(0.15))


## Stín na zemi (elipsa).
static func draw_shadow(ci: CanvasItem, radius: float) -> void:
	ci.draw_set_transform_matrix(MATRIX)
	ci.draw_circle(Vector2.ZERO, radius, Color(0, 0, 0, 0.35))
	ci.draw_set_transform_matrix(Transform2D.IDENTITY)
