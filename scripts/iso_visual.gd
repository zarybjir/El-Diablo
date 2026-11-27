extends Node2D
class_name IsoVisual
## Vizuál herního objektu v izometrii. Je dítětem objektu (zmizí s ním), ale kreslí se
## nezávisle (top_level) na promítnuté pozici a s hloubkou podle polohy ve světě.
## Vlastní kreslení volá metodu `method` na cílovém objektu.

var target: Node2D
var method := &"draw_visual"
var fixed_z := false


static func attach(owner_node: Node2D, draw_method: StringName = &"draw_visual", z := 0, use_fixed_z := false) -> IsoVisual:
	var v := IsoVisual.new()
	v.target = owner_node
	v.method = draw_method
	v.fixed_z = use_fixed_z
	v.z_index = z
	v.top_level = true
	owner_node.add_child(v)
	v.sync()
	return v


## Pozice se počítá ve fyzikálním kroku (60×/s), kreslí se ale při každém snímku displeje
## (často 90–120 Hz). Vizuál proto plynule dopočítává pozici mezi dvěma kroky.
var _prev := Vector2.ZERO
var _curr := Vector2.ZERO


## Okamžitý přesun bez dopočítávání (vytvoření, teleport na nové patro).
func sync() -> void:
	_curr = target.global_position
	_prev = _curr
	_apply(_curr)


func _apply(world: Vector2) -> void:
	position = Iso.to_screen(world)
	if not fixed_z:
		z_index = Iso.depth(world)


func _physics_process(_delta: float) -> void:
	_prev = _curr
	_curr = target.global_position


func _process(_delta: float) -> void:
	_apply(_prev.lerp(_curr, Engine.get_physics_interpolation_fraction()))
	queue_redraw()


func _draw() -> void:
	target.call(method, self)
