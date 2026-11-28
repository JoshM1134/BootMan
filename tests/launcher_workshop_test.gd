extends SceneTree
const Rules := preload("res://gameplay.gd")

func _initialize() -> void:
	call_deferred("test")

func test() -> void:
	var main = load("res://main.tscn").instantiate()
	root.add_child(main)
	main.set_process(false)
	var game = main.game
	game.set_process(false)
	main._start()
	game.coins = 36
	game.player_pos = main.TOWN_GATE
	main._town_interact()
	game.player_pos = Rules.LAUNCHER_PADS[1]
	main._update_launcher_button()
	main.launcher_button.pressed.emit()
	assert(game.launcher_levels == [0,1,0] and game.coins == 22)
	assert(not game.upgrade_launcher(1))
	main.launcher_button.pressed.emit()
	var panel = main.launcher_workshop
	assert(main.mode == "launcher_shop" and panel.visible and game.paused and not main.launcher_button.visible)
	assert(panel.purchase.text.contains("$22") and not panel.purchase.disabled)
	assert(panel.rows[0].text.contains("37  →  54"))
	var sim_time: float = game.time
	game._process(0.05)
	assert(game.time == sim_time)
	assert(not game.upgrade_launcher(0))
	panel.purchase.pressed.emit()
	assert(game.launcher_levels == [0,2,0] and game.coins == 0 and panel.purchase.disabled)
	assert(panel.description.text.contains("$38 more"))
	assert(not game.upgrade_launcher(1))
	game.coins = 40
	main._refresh_launcher_workshop()
	panel.purchase.pressed.emit()
	assert(game.launcher_levels == [0,3,0] and game.coins == 2)
	assert(panel.purchase.disabled and panel.purchase.text == "MAX LEVEL" and panel.rows[3].text == "2")
	main._notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	assert(main.mode == "playing" and not game.paused and not main.overlay.visible)
	assert(main.launcher_button.visible and main.launcher_button.text.contains("LV 3"))
	game._spawn_zombie()
	game.zombies.back().pos = Rules.LAUNCHER_PADS[1]+Vector2(0,-400)
	game._fire_launchers(0.05)
	assert(game.boots.size() == 1 and game.boots[0].damage == 73.0 and game.boots[0].pierce == 1)
	assert(is_equal_approx(game.launcher_reload[1],0.86))
	game._next_wave()
	assert(game.launcher_levels == [0,3,0])
	main._start()
	assert(game.launcher_levels == [0,0,0])
	print("PASS: workshop pause, per-tower pricing, damage/rate/range/pierce, max level, Android back, persistence and reset")
	main.queue_free()
	quit()
