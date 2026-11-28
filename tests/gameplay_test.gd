extends SceneTree

func _initialize() -> void:
	var game = load("res://gameplay.gd").new()
	root.add_child(game)
	game.set_process(false)
	game.start_run()
	assert(game.wave == 1)
	assert(game.wave_remaining == 11)
	assert(game.hp == 100)
	game.set_move(Vector2(99, 0))
	assert(game.move_input.length() <= 1.0)
	game.pause_run(true)
	var original = game.player_pos
	game._process(0.05)
	assert(game.player_pos == original)
	game.pause_run(false)
	game.zombies.clear()
	game.wave_remaining = 0
	game._process(0.01)
	assert(game.awaiting_upgrade)
	assert(not game.choose_upgrade("damage"))
	assert(not game.choose_upgrade("garbage"))
	game.coins = 32
	var frozen_hp: float = game.hp
	assert(game.choose_upgrade("damage"))
	assert(game.get_state().upgrade_cost.damage == 14)
	assert(game.choose_upgrade("damage"))
	assert(game.choose_upgrade("speed"))
	assert(game.upgrades.damage == 2 and game.upgrades.speed == 1)
	assert(game.coins == 2)
	assert(not game.choose_upgrade("rate"))
	game._process(0.05)
	assert(game.hp == frozen_hp)
	assert(game.wave == 1 and game.awaiting_upgrade)
	assert(game.choose_upgrade("continue"))
	assert(game.wave == 2 and not game.awaiting_upgrade and game.coins == 2)
	assert(not game.choose_upgrade("continue"))
	assert(not game.choose_upgrade("speed"))
	game.zombies.clear()
	game.wave_remaining = 0
	game._process(0.01)
	assert(game.choose_upgrade("continue"))
	assert(game.wave == 3 and game.coins == 2)
	game.zombies.clear()
	game.wave_remaining = 0
	game._process(0.01)
	game.coins = 100
	game.upgrades.rate = game.MAX_RATE_LEVEL - 1
	assert(game.choose_upgrade("rate"))
	var leftover: int = game.coins
	assert(game.upgrades.rate == game.MAX_RATE_LEVEL)
	assert(not game.choose_upgrade("rate"))
	assert(game.coins == leftover)
	game.start_run()
	assert(game.upgrades.damage == 0)
	assert(game.kills == 0)
	assert(game.coins == 0)
	game.wave_remaining = 0
	game.zombies.append({"id":1,"pos":game.player_pos,"hp":10.0,"max_hp":10.0,"speed":0.0,"radius":20.0,"kind":"walker","hit_flash":0.0})
	# A boot hit awards exactly one kill and coins, then clears the wave.
	game.zombies[0].pos = game.player_pos + Vector2(50, 0)
	game.boots.append({"pos":game.zombies[0].pos,"vel":Vector2.ZERO,"damage":20.0,"radius":13.0,"rotation":0.0,"life":1.0,"pierce":0})
	game._throw_timer = 1
	game._process(0.01)
	assert(game.kills == 1)
	assert(game.coins == 2)
	assert(game.awaiting_upgrade)
	assert(game.zombies.is_empty())
	game.choose_upgrade("continue")
	game.zombies.append({"id":2,"pos":game.player_pos,"hp":10.0,"max_hp":10.0,"speed":0.0,"radius":20.0,"kind":"walker","hit_flash":0.0})
	game.hp = 1
	game.invulnerable = 0
	game._process(0.01)
	assert(not game.running)
	assert(game.hp == 0)
	print("PASS: gameplay start/reset, normalized movement, pause, wave completion, upgrade affordability/purchase, continue, death")
	game.queue_free()
	quit()
