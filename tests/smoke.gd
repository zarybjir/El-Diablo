extends SceneTree
## Rychlý test herní smyčky bez okna.
## Spuštění: godot --headless --path . -s res://tests/smoke.gd

var _fails := 0


func _initialize() -> void:
	change_scene_to_file("res://scenes/main.tscn")
	await process_frame
	await process_frame
	var m = current_scene
	var p: Player = m.player

	# ---------- patro ----------
	_check(m.depth == 1, "začíná se na patře 1")
	_check(m.dungeon.rooms.size() >= 5, "dungeon má aspoň 5 místností")
	_check(not m.dungeon.is_wall_at(p.global_position), "postava stojí na podlaze")
	_check(m.enemies_left > 0, "na patře jsou nepřátelé")
	_check(not m.stairs.active, "schodiště je na začátku zavřené")
	var d: Dungeon = m.dungeon
	var r0: Rect2i = d.rooms[0]
	var inside := d.room_center(r0)
	_check(d.has_line_of_sight(inside, inside + Vector2(Dungeon.TILE, 0)), "v místnosti je vidět")
	_check(not d.has_line_of_sight(Vector2(-40, -40), inside), "přes zeď vidět není")

	# ---------- klid na startu ----------
	for i in 180:
		await physics_frame
	_check(p.hp == p.max_hp, "nepřátelé nenapadnou stojící postavu na startu přes zeď")

	# ---------- izometrie ----------
	var w := Vector2(123.0, -45.0)
	_check(Iso.to_world(Iso.to_screen(w)).distance_to(w) < 0.01, "převod svět ↔ obrazovka je vratný")
	_check(Iso.screen_dir_to_world(Vector2.UP).is_equal_approx(Vector2(-1, -1).normalized()),
		"W (nahoru na obrazovce) vede ve světě na severozápad")
	_check(Iso.depth(Vector2(0, 64)) > Iso.depth(Vector2(0, 0)), "bližší objekt se kreslí později")

	# ---------- průhledné zdi ----------
	var saved_pos := p.global_position
	p.global_position = Vector2(10.5, 10.5) * Dungeon.TILE
	_check(d._wall_alpha(Vector2i(11, 11)) < 1.0, "zeď těsně před postavou zprůhlední")
	_check(d._wall_alpha(Vector2i(14, 14)) == 1.0, "vzdálenější zeď před postavou zůstane plná")
	_check(d._wall_alpha(Vector2i(15, 7)) == 1.0, "zeď vedle postavy zůstane plná")
	_check(d._wall_alpha(Vector2i(9, 9)) == 1.0, "zeď za postavou zůstane plná")
	p.global_position = saved_pos

	# ---------- poškození ----------
	var e: Enemy = get_nodes_in_group("enemies")[0]
	var hp0 := e.hp
	e.take_damage(5, Vector2.RIGHT, false)
	_check(e.hp == hp0 - 5, "nepřítel přijímá poškození")

	# ---------- vyčištění patra ----------
	for en in get_nodes_in_group("enemies"):
		en.take_damage(99999, Vector2.RIGHT, false)
	for i in 5:
		await process_frame
	_check(m.enemies_left == 0, "počítadlo nepřátel klesne na 0")
	_check(m.stairs.active, "po vyčištění se otevře schodiště")
	_check(p.level > 1, "za zkušenosti přibude úroveň")
	var pickups: Array = m.entities.get_children().filter(func(c): return c is Pickup)
	_check(pickups.size() > 0, "z nepřátel padá loot")

	# ---------- další patro ----------
	p.global_position = m.stairs.global_position
	for i in 5:
		await process_frame
	_check(m.depth == 2, "schodiště vede na patro 2")
	_check(m.enemies_left > 0, "nové patro má nepřátele")

	# ---------- lektvar ----------
	p._invuln = 0.0
	p.take_damage(30)
	var before := p.hp
	var potions := p.potions
	p.use_potion()
	_check(p.hp > before and p.potions == potions - 1, "lektvar léčí a ubude")

	# ---------- smrt ----------
	p._invuln = 0.0
	p.take_damage(100000)
	_check(p.dead, "postava může padnout")

	print("OK" if _fails == 0 else "SELHALO: %d" % _fails)
	quit(1 if _fails > 0 else 0)


func _check(cond: bool, what: String) -> void:
	if not cond:
		_fails += 1
		printerr("CHYBA: " + what)
	else:
		print("  ok  " + what)
