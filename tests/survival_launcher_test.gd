extends SceneTree
const Rules := preload("res://gameplay.gd")

func _initialize() -> void:
	call_deferred("test")

func test() -> void:
	var previous := [[0.78,0.86,0.68,0.80,1.22],[1.0,1.0,1.0,1.0,1.0],[1.22,1.14,1.23,1.24,0.86],[1.50,1.28,1.55,1.48,0.72]]
	for i in range(4):
		for stat in range(4):
			assert(Rules.DIFFICULTY_STATS[i][stat] > previous[i][stat])
		assert(Rules.DIFFICULTY_STATS[i][4] < previous[i][4])
	var scene = load("res://main.tscn").instantiate()
	root.add_child(scene)
	scene.set_process(false)
	var game = scene.game
	game.set_process(false)
	scene._start()
	scene.game.coins = 100
	assert(not game.build_launcher())
	game.player_pos = scene.TOWN_GATE
	scene._town_interact()
	game.coins = 4
	game.player_pos = Rules.LAUNCHER_PADS[1] + Vector2(0,20)
	scene._update_launcher_button()
	assert(scene.launcher_button.visible and scene.launcher_button.disabled and scene.launcher_button.text.contains("NEED $10"))
	game.coins = 20
	scene._update_launcher_button()
	assert(scene.launcher_button.visible and not scene.launcher_button.disabled)
	scene.launcher_button.pressed.emit()
	assert(game.launchers == [false,true,false] and game.coins == 6 and scene.launcher_button.text.contains("UPGRADE"))
	assert(not game.build_launcher())
	game.player_pos = Vector2(70,480)
	game.coins = 40
	assert(not game.build_launcher())
	game.wave_remaining = 0
	game._throw_timer = 1000
	game._spawn_zombie()
	game.zombies[0].pos = Vector2(360,745)
	game.zombies[0].hp = 31.0
	game.zombies[0].speed = 0.0
	for i in range(8):
		game._process(0.05)
	assert(game.zombies.is_empty() and game.kills == 1 and scene.mode == "town")
	assert(game.launchers[1])
	game.player_pos = scene.TOWN_GATE
	scene._town_interact()
	assert(scene.mode == "playing" and game.launchers[1])
	game.wave_remaining = 0
	game._throw_timer = 1000
	game._spawn_zombie()
	game.zombies[0].pos = Vector2(165,Rules.FENCE_HOLD_Y-1)
	game.zombies[0].house_target_x = 165.0
	game.zombies[0].hp = 9999.0
	game.zombies[0].speed = 100.0
	var house_before: float = game.house_hp
	for i in range(20):
		game._process(0.05)
	assert(game.fence_health[0] < Rules.FENCE_HP and game.fence_health[1] == Rules.FENCE_HP)
	assert(game.zombies[0].pos.y <= Rules.FENCE_HOLD_Y+0.01 and game.house_hp == house_before)
	# A broken section opens its lane; other sections and pads stay put.
	game.fence_health[0] = 0.0
	for i in range(34):
		game._process(0.05)
	assert(game.zombies[0].pos.y > Rules.FENCE_HOLD_Y+60.0)
	game.wave = 3
	game._next_wave()
	assert(game.launchers[1] and game.fence_health[0] == 0.0)
	scene._start()
	assert(game.launchers == [false,false,false] and game.fence_health[0] == Rules.FENCE_HP)
	print("PASS: four harder difficulty profiles, build cost and proximity, automatic launcher KOs, fence hold and breach, persistence and reset")
	scene.queue_free()
	quit()
