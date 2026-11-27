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

	# ---------- výběr postavy ----------
	_check(paused, "hra čeká na výběr postavy")
	m.start_game("warrior")
	_check(not paused, "po výběru hra běží")
	_check(p.cls == "warrior" and p.max_hp == Data.CLASSES.warrior.hp, "postava má statistiky válečníka")

	# ---------- patro ----------
	_check(m.depth == 1, "začíná se na patře 1")
	_check(m.dungeon.rooms.size() >= 5, "dungeon má aspoň 5 místností")
	_check(not m.dungeon.is_wall_at(p.global_position), "postava stojí na podlaze")
	_check(m.enemies_left > 0, "na patře jsou nepřátelé")
	_check(not m.stairs.active, "schodiště je na začátku zavřené")
	var far := 0.0
	for r in m.dungeon.rooms:
		far = maxf(far, m.dungeon.room_center(r).distance_to(p.global_position))
	_check(is_equal_approx(m.stairs.global_position.distance_to(p.global_position), far),
		"schodiště je v místnosti nejdál od startu")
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

	# ---------- útoky postav ----------
	await _test_class(m, p, "warrior", [Vector2(60, 0)], 1)
	await _test_class(m, p, "sorcerer", [Vector2(80, -16), Vector2(95, 24)], 2)
	await _test_class(m, p, "amazon", [Vector2(50, 0), Vector2(100, 0)], 2)
	p.gain_xp(p.xp_to_next)
	_check(p.max_hp == Data.CLASSES.amazon.hp + Data.CLASSES.amazon.hp_per_level, "úroveň přidá zdraví podle postavy")

	# ---------- smrt ----------
	p._invuln = 0.0
	p.take_damage(100000)
	_check(p.dead, "postava může padnout")

	print("OK" if _fails == 0 else "SELHALO: %d" % _fails)
	quit(1 if _fails > 0 else 0)


## Postaví před hráče odolné nepřátele, jednou zaútočí a ověří, kolik jich bylo zasaženo.
func _test_class(m, p: Player, id: String, offsets: Array, expect_hits: int) -> void:
	p.apply_class(id)
	# hráč u západní stěny startovní místnosti, cíle na východ od něj (místnost má ≥ 6 dlaždic)
	var room: Rect2i = m.dungeon.rooms[0]
	p.global_position = Vector2(room.position.x + 1.5, room.position.y + room.size.y * 0.5) * Dungeon.TILE
	p.auto_aim = true
	p._invuln = 10.0
	p._attack_timer = 0.0
	for e in get_nodes_in_group("enemies"):
		e.queue_free()
	await physics_frame
	var targets: Array = []
	for o in offsets:
		m._spawn_enemy("brute", p.global_position + o)
		targets.append(m.entities.get_child(m.entities.get_child_count() - 1))
	p._attack()
	for i in 30:
		await physics_frame
	var hits := 0
	for e in targets:
		if is_instance_valid(e) and e.hp < e.max_hp:
			hits += 1
		if is_instance_valid(e):
			e.queue_free()
	_check(hits >= expect_hits, "%s zasáhne %d z %d (čeká se %d)" % [id, hits, targets.size(), expect_hits])
	m.enemies_left = 99
	p.auto_aim = false


func _check(cond: bool, what: String) -> void:
	if not cond:
		_fails += 1
		printerr("CHYBA: " + what)
	else:
		print("  ok  " + what)
