extends SceneTree
const Rules = preload("res://gameplay.gd")

func _initialize() -> void:
	call_deferred("test")

func test() -> void:
	var main = load("res://main.tscn").instantiate()
	root.add_child(main)
	main.set_process(false)
	main.game.set_process(false)
	main.selected_difficulty = 1
	main.overlay.get_child(0).start.emit()
	assert(main.mode == "town" and main.game.house_hp == 210 and not main.house_health.visible)
	main.game.player_pos = main.TOWN_GATE
	main._tick_town_target()
	main.town_button.pressed.emit()
	assert(main.mode == "playing" and main.house_health.visible)
	assert(main.house_health_text.text == "HOUSE  210 / 210")
	main.game._throw_timer = 100.0
	main.game.wave = 5
	for _i in range(36):
		main.game._spawn_zombie()
	var used_skins := {}
	for z in main.game.zombies:
		assert(z.pos.y < Rules.ARENA.position.y)
		assert(z.pos.x > Rules.ARENA.position.x and z.pos.x < Rules.ARENA.end.x)
		used_skins[z.skin] = true
	for name in ["scarecrow","miner","roadhog","blight"]:
		assert(used_skins.has(name))
	main.game.zombies.resize(1)
	var lead: Dictionary = main.game.zombies[0]
	var initial: Vector2 = lead.pos
	main.game.player_pos = Vector2(105,250)
	main.game._process(0.05)
	assert(lead.pos.y > initial.y)
	var after: Vector2 = lead.pos
	main.game.player_pos = Vector2(630,840)
	main.game._process(0.05)
	assert(lead.pos.y > after.y)
	main.game.player_pos = Vector2(72,552)
	lead.pos = Vector2(float(lead.house_target_x),Rules.HOUSE_APPROACH_Y)
	lead.house_wait = 0.0
	main.game._notify_timer = 0.0
	main.game._process(0.05)
	assert(main.game.house_hp < 210.0 and main.game.hp == 100.0)
	assert(main.house_health.value < 210 and main.house_health_text.text.contains("HOUSE"))
	var battered: float = main.game.house_hp
	main.game.zombies.clear()
	main.game.wave_remaining = 0
	main.game._process(0.02)
	assert(main.mode == "town" and not main.house_health.visible)
	var snapshot: Vector2 = main.game.player_pos
	main.game.player_pos = main.TOWN_DEFENSE
	main._tick_town_target()
	main.town_button.pressed.emit()
	assert(main.mode == "defense")
	main._return_from_defense()
	assert(main.mode == "town" and main.game.house_hp == battered)
	main.game.player_pos = snapshot
	main.game.recover_in_town(30.0)
	assert(main.game.house_hp == battered)
	main.game.player_pos = main.TOWN_GATE
	main._tick_town_target()
	main.town_button.pressed.emit()
	assert(main.mode == "playing" and main.game.house_hp == battered and main.house_health.visible)
	main.game._throw_timer = 100.0
	main.game._spawn_zombie()
	var winner: Dictionary = main.game.zombies[0]
	winner.pos = Vector2(float(winner.house_target_x),Rules.HOUSE_APPROACH_Y)
	winner.house_wait = 0.0
	main.game.house_hp = 1.0
	main.game._process(0.05)
	assert(main.mode == "over" and not main.game.running and main.game.hp > 0.0)
	assert(main.game.house_hp == 0.0)
	var explained := false
	for child in main.overlay.get_children():
		if child is Label and child.text == "FARMHOUSE LOST":
			explained = true
	assert(explained)
	main._start()
	assert(main.game.house_hp == 210.0)
	print("PASS: regular-mode gate, top-only lanes, 4 model skins, assault ignores player location, separate house damage, HUD, town and TD preservation, defeat and fresh run")
	main.queue_free()
	quit()
