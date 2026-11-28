extends SceneTree

func _initialize() -> void:
	call_deferred("verify")

func enemy(id: int, x: float, y: float) -> Dictionary:
	return {"id":id,"pos":Vector2(x,y),"hp":100.0,"max_hp":100.0,"speed":0.0,"radius":12.0,"kind":"walker","hit_flash":0.0}

func verify() -> void:
	var game = load("res://gameplay.gd").new()
	root.add_child(game)
	game.set_process(false)
	game.start_run(true)
	assert(game.wave == 0 and game.awaiting_upgrade and game.boot_tier == 0)
	assert(not game.choose_upgrade("boot"))
	game.coins = 164
	for tier in range(1,4):
		assert(game.choose_upgrade("boot"))
		assert(game.boot_tier == tier and game.wave == 0 and game.awaiting_upgrade)
	assert(game.coins == 0 and not game.choose_upgrade("boot"))
	assert(game.choose_upgrade("continue"))
	assert(not game.choose_upgrade("boot"))
	game._take_damage(30.0)
	game._regenerate(3.0)
	assert(game.hp == 70.0)
	game._regenerate(1.6)
	assert(is_equal_approx(game.hp,74.5))
	game._take_damage(4.5)
	assert(game.regen_wait > 3.5 and game.hp == 70.0)
	game.wave_remaining = 0
	game._process(0.01)
	assert(game.awaiting_upgrade)
	game.recover_in_town(1.0)
	assert(game.hp == 84.0)
	game.recover_in_town(9.0)
	assert(game.hp == 100.0)
	assert(game.choose_upgrade("continue"))
	game._next_wave()
	assert(game.map_index == 0 and game.wave == 3)
	game._next_wave()
	assert(game.map_index == 1 and game.wave == 4)
	for expected in [2,3,0]:
		for i in range(3):
			game._next_wave()
		assert(game.map_index == expected)
	game.start_run()
	assert(game.boot_tier == 0 and game.map_index == 0)
	game._spawn_timer = 99.0
	game._throw_timer = 99.0
	game.zombies = [enemy(1,125,250), enemy(2,176,250), enemy(3,213,250)] as Array[Dictionary]
	game.boots.append({"pos":Vector2(100,250),"vel":Vector2(2000,0),"rotation":0.0,"damage":32.0,"radius":10.0,"life":2.0,"pierce":1,"tier":1,"hit_ids":[]})
	game._process(0.05)
	assert(game.zombies[0].hp == 68.0 and game.zombies[1].hp == 68.0 and game.zombies[2].hp == 100.0)
	assert(game.boots.is_empty() and game.effects.size() == 2)
	game.effects.clear()
	game.zombies = [enemy(1,125,250), enemy(2,185,250), enemy(3,300,250)] as Array[Dictionary]
	game._hit_boot({"tier":2,"damage":40.0,"vel":Vector2.RIGHT},game.zombies[0])
	assert(game.zombies[0].hp == 60.0 and game.zombies[1].hp < 100.0 and game.zombies[2].hp == 100.0)
	assert(game.zombies[0].burn > 0.0 and game.zombies[1].burn > 0.0)
	var before: float = game.zombies[1].hp
	game._process(0.05)
	assert(game.zombies[1].hp < before)
	game.effects.clear()
	game.zombies = [enemy(1,125,250), enemy(2,210,250), enemy(3,330,250), enemy(4,415,250)] as Array[Dictionary]
	game._hit_boot({"tier":3,"damage":50.0,"vel":Vector2.RIGHT},game.zombies[0])
	assert(game.zombies[0].hp == 50.0 and game.zombies[1].hp < 70.0 and game.zombies[2].hp < 80.0 and game.zombies[3].hp == 100.0)
	assert(game.effects[1].kind == "link" and game.effects[2].kind == "link")
	game._throw_boot()
	assert(game.hero_throw_timer > 0.0 and game.effects.back().kind == "throw")
	game.queue_free()
	print("PASS: all 4 boot tiers, sequential purchases, swept spike pierce, fire splash/burn, lightning links, health delay/rates, 4 arena rotation")
	quit()
