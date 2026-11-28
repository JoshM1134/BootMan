extends SceneTree

func _initialize() -> void:
	call_deferred("test")

func test() -> void:
	var main = load("res://main.tscn").instantiate()
	root.add_child(main)
	main.set_process(false)
	main.game.set_process(false)
	assert(main.mode == "menu")
	main._help()
	assert(main.overlay.visible)
	main._menu()
	main._start()
	assert(main.mode == "town" and main.art.town and main.game.wave == 0)
	assert(not main.overlay.visible and not main.town_button.visible)
	assert(main.health_text.text == "100 / 100 HP")
	main._town_interact()
	assert(main.mode == "town")
	var touch := InputEventScreenTouch.new()
	touch.position = Vector2(130,900)
	touch.index = 1
	touch.pressed = true
	main._input(touch)
	var drag := InputEventScreenDrag.new()
	drag.position = Vector2(95,834)
	drag.index = 1
	main._input(drag)
	var from: Vector2 = main.game.player_pos
	for i in range(22):
		main._process(0.05)
	assert(main.game.player_pos.distance_to(from) > 240.0)
	touch.pressed = false
	main._input(touch)
	assert(main.town_button.visible and main.town_target == "shop")
	main.town_button.pressed.emit()
	assert(main.mode == "shop")
	assert(main.shop_tier.disabled and main.shop_card_parts.boot[0].text.contains("SPIKED TOE"))
	main.game.coins = 55
	main._refresh_shop(main.game.get_state())
	main.shop_tier.pressed.emit()
	assert(main.mode == "shop" and main.game.boot_tier == 1 and main.game.coins == 31)
	assert(main.shop_tier.disabled and main.shop_card_parts.boot[0].text.contains("FIRE BOOT"))
	var toe: Button = main.shop_choices.damage
	toe.pressed.emit()
	toe.pressed.emit()
	assert(main.game.upgrades.damage == 2 and toe.disabled and main.game.coins == 9)
	main.shop_choices.rate.pressed.emit()
	assert(main.game.upgrades.rate == 1 and main.game.coins == 1)
	main.shop_next.pressed.emit()
	assert(main.mode == "town" and main.town_target == "shop")
	main.game.hp = 60
	main._process(1.0)
	assert(main.game.hp > 60 and main.health_text.text.contains("RECOVER"))
	main._pause()
	assert(main.mode == "paused" and main.art.town)
	main._resume()
	assert(main.mode == "town" and not main.game.paused)
	main.game.player_pos = main.TOWN_GATE
	main._tick_town_target()
	assert(main.town_button.visible and main.town_target == "gate")
	main.town_button.pressed.emit()
	assert(main.mode == "playing" and main.game.wave == 1 and not main.art.town)
	assert(main.game.boot_tier == 1 and main.game.coins == 1)
	main._notification(MainLoop.NOTIFICATION_APPLICATION_FOCUS_OUT)
	assert(main.mode == "paused")
	main._resume()
	main.game.kills = 3
	main.game.wave_remaining = 0
	main.game._process(0.01)
	assert(main.mode == "town" and main.game.awaiting_upgrade)
	var credited = main.lifetime_kills
	main._commit_progress()
	assert(main.lifetime_kills == credited)
	main.game.player_pos = main.TOWN_GATE
	main._town_interact()
	assert(main.game.wave == 2 and main.mode == "playing")
	main.game.run_ended.emit()
	assert(main.mode == "over" and main.best_wave >= 2)
	main._menu()
	assert(main.lifetime_kills == credited)
	main._start()
	assert(main.game.kills == 0 and main.game.boot_tier == 0 and main.credited_kills == 0)
	var stored := ConfigFile.new()
	assert(stored.load("user://progress.cfg") == OK)
	assert(stored.get_value("progress","lifetime_kills") == credited)
	print("PASS: touch walking, town/shop/gate loop, multiple purchases, boot equipment, HP UI, focus pause, and persistence")
	main.queue_free()
	quit()
