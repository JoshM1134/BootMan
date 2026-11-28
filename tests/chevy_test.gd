extends SceneTree

func _initialize() -> void:
	call_deferred("test")

func test() -> void:
	var main = load("res://main.tscn").instantiate()
	root.add_child(main)
	main.set_process(false)
	main.game.set_process(false)
	main._start()
	var game = main.game
	assert(game.get_state().chevy_cost == 22 and not main.chevy_button.visible)
	assert(not game.choose_upgrade("chevy"))
	game.coins = 41
	assert(game.choose_upgrade("chevy") and game.chevy_ready and game.coins == 19)
	assert(not game.choose_upgrade("chevy") and not game.activate_chevy())
	main.game.player_pos = main.TOWN_GATE
	main._town_interact()
	assert(main.mode == "playing" and main.chevy_button.visible and not main.chevy_button.disabled)
	assert(not game.choose_upgrade("chevy"))
	main.chevy_button.pressed.emit()
	assert(game.chevy_seconds == 10.0 and not game.chevy_ready and main.chevy_button.disabled)
	assert(not game.activate_chevy())
	game.player_pos = Vector2(260,640)
	game.wave_remaining = 0
	game.shield_left = 3
	game._spawn_zombie()
	game._spawn_zombie()
	game.zombies[0].pos = Vector2(338,640)
	game.zombies[0].kind = "tank"
	game.zombies[0].hp = 900.0
	game.zombies[1].pos = Vector2(440,640)
	game.set_move(Vector2.RIGHT)
	game.spit = [{"pos":Vector2(285,640),"vel":Vector2.ZERO,"life":1.0}] as Array[Dictionary]
	for i in range(6):
		game._process(0.05)
	assert(game.player_pos.x > 410 and game.kills == 2 and game.coins == 28)
	assert(game.hp == 100.0 and game.shield_left == 3 and game.spit.is_empty() and game.boots.is_empty())
	assert(game.zombies.is_empty() and not game.awaiting_upgrade)
	var left: float = game.chevy_seconds
	main._pause()
	game._process(0.05)
	assert(game.chevy_seconds == left and not main.chevy_button.visible)
	main._resume()
	assert(main.chevy_button.visible and main.chevy_button.disabled)
	for i in range(193):
		game._process(0.05)
	assert(game.chevy_seconds > 0.0 and game.chevy_seconds < 0.051)
	game._process(0.05)
	assert(game.chevy_seconds == 0.0 and main.mode == "town" and not main.chevy_button.visible)
	assert(game.choose_upgrade("chevy"))
	main.game.player_pos = main.TOWN_GATE
	main._town_interact()
	game.wave_remaining = 0
	game.player_pos = Vector2(400,610)
	game._spawn_zombie()
	game.zombies[0].pos = Vector2(400,440)
	game.zombies[0].speed = 0.0
	main._activate_chevy()
	assert(game.chevy_seconds == 10.0)
	for i in range(10):
		game._process(0.05)
	assert(game.zombies.is_empty() and game.kills == 3 and game.player_pos.y < 480)
	main._start()
	assert(not game.chevy_ready and game.chevy_seconds == 0 and not main.chevy_button.visible)
	print("PASS: Chevy charge cost, single charge, combat button, ten active seconds, manual steering, autopilot, tank hit, pause and fresh Run")
	main.queue_free()
	quit()
