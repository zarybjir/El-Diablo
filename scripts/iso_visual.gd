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


func sync() -> void:
	position = Iso.to_screen(target.global_position)
	if not fixed_z:
		z_index = Iso.depth(target.global_position)


func _process(_delta: float) -> void:
	sync()
	queue_redraw()


func _draw() -> void:
	target.call(method, self)
