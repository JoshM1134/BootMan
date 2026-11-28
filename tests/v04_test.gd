extends SceneTree
const Rules := preload("res://gameplay.gd")

func _initialize() -> void:
	call_deferred("test")

func test() -> void:
	var game := Rules.new()
	root.add_child(game)
	game.set_process(false)
	var last_size := 0
	var last_health := 0.0
	var last_speed := 0.0
	var last_damage := 0.0
	for i in range(Rules.DIFFICULTIES.size()):
		game.start_run(false,i)
		assert(game.difficulty == i and game.get_state().difficulty_name == Rules.DIFFICULTIES[i])
		assert(game.wave_remaining > last_size)
		last_size = game.wave_remaining
		game._spawn_zombie()
		assert(game.zombies[0].hp > last_health and game.zombies[0].speed > last_speed)
		last_health = game.zombies[0].hp
		last_speed = game.zombies[0].speed
		game._take_hit(10.0)
		assert(100.0 - game.hp > last_damage)
		last_damage = 100.0 - game.hp
	game.start_run(true)
	assert(not game.choose_upgrade("shield"))
	game.coins = 114
	for i in range(1,4):
		assert(game.choose_upgrade("shield"))
		assert(game.shield_level == i and game.shield_left == [0,3,4,8][i])
	assert(game.coins == 0 and not game.choose_upgrade("shield"))
	assert(game.choose_upgrade("continue"))
	assert(not game.choose_upgrade("shield"))
	for i in range(8):
		game._take_hit(15.0)
		assert(game.hp == 100.0 and game.shield_left == 7 - i)
	game._take_hit(15.0)
	assert(is_equal_approx(game.hp,100.0-15.0*float(Rules.DIFFICULTY_STATS[1][2])))
	game._next_wave()
	assert(game.shield_left == 8 and game.spit.is_empty())
	game.wave = 1
	assert(game._zombie_kind(1) == "walker")
	game.wave = 5
	assert(game._zombie_kind(1) == "runner")
	assert(game._zombie_kind(3) == "spitter")
	assert(game._zombie_kind(5) == "tank")
	assert(game._zombie_kind(0) == "brute")
	game.difficulty = 3
	game.wave = 1
	assert(game._zombie_kind(1) == "runner")
	game.wave = 5
	game._next_id = 3
	game._spawn_zombie()
	var spitter: Dictionary = game.zombies[0]
	spitter.pos = game.player_pos + Vector2(130,0)
	spitter.shot_wait = 0.0
	game.wave_remaining = 0
	game._throw_timer = 100.0
	game._process(0.02)
	assert(game.spit.size() == 1 and Vector2(game.spit[0].vel).x < 0.0)
	game.spit.clear()
	game._launch_spit(game.player_pos + Vector2(36,0),Vector2.LEFT)
	game.invulnerable = 0.0
	game._tick_spit(0.05)
	assert(game.spit.is_empty() and game.shield_left == 7 and is_equal_approx(game.hp,100.0-15.0*float(Rules.DIFFICULTY_STATS[1][2])))
	game.queue_free()

	var main = load("res://main.tscn").instantiate()
	root.add_child(main)
	main.set_process(false)
	main.game.set_process(false)
	var menu: Control = main.overlay.get_child(0)
	assert(menu.difficulty_buttons.size() == 4)
	menu.difficulty_buttons[3].pressed.emit()
	assert(main.selected_difficulty == 3 and menu.difficulty_buttons[3].button_pressed)
	assert(not menu.difficulty_buttons[1].button_pressed)
	menu.start.emit()
	assert(main.game.difficulty == 3 and main.mode == "town")
	main.game.coins = 114
	main.game.player_pos = main.TOWN_SHOP
	main._town_interact()
	assert(main.mode == "shop" and main.shop_card_parts.shield[1].text.contains("3 hits"))
	main.shop_shield.pressed.emit()
	assert(main.shop_card_parts.shield[1].text.contains("4 hits") and main.game.shield_left == 3)
	main.shop_shield.pressed.emit()
	assert(main.shop_card_parts.shield[1].text.contains("8 hits") and main.game.shield_left == 4)
	main.shop_shield.pressed.emit()
	assert(main.shop_shield.disabled and main.map_info.text.contains("SHIELD 8/8"))
	main.shop_next.pressed.emit()
	main.game.player_pos = main.TOWN_GATE
	main._town_interact()
	assert(main.mode == "playing" and main.game.wave == 1)
	main._commit_progress()
	var file := ConfigFile.new()
	assert(file.load("user://progress.cfg") == OK)
	assert(file.get_value("progress","difficulty") == 3 and file.get_value("progress","mode_bests")[3] == 1)
	main._start()
	assert(main.game.shield_level == 0 and main.game.shield_left == 0 and main.game.difficulty == 3)
	print("PASS: all four difficulty scales, three shield tiers and refills, new zombie spawn rules and dodgeable acid, menu/shop/gate and saved difficulty")
	main.queue_free()
	quit()
