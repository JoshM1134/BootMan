extends SceneTree

func _initialize() -> void:
	call_deferred("test")

func test() -> void:
	var main = load("res://main.tscn").instantiate()
	root.add_child(main)
	main.set_process(false)
	main.game.set_process(false)
	main.selected_difficulty = 3
	main._start()
	main.game.coins = 41
	main.game.boot_tier = 2
	main.game.player_pos = main.TOWN_DEFENSE
	main._tick_town_target()
	assert(main.town_button.visible and main.town_target == "defense")
	assert(main.town_button.text.contains("TOWER DEFENSE"))
	main.town_button.pressed.emit()
	var td = main.defense
	assert(main.mode == "defense" and td.stage == "lobby" and not main.art.visible)
	td.set_process(false)
	var first_map: Button
	for child in td.lobby.get_children():
		if child is Button and child.text == "DEPOT JUNKYARD":
			first_map = child
	assert(first_map != null)
	first_map.pressed.emit()
	assert(td.stage == "playing" and td.rules.max_hp == 12)
	assert(td.BOARD.size.y >= 800 and td.ZOOM > 1.5)
	assert(td.purchase_buttons[0].disabled)
	var tap := InputEventScreenTouch.new()
	tap.index = 0
	tap.pressed = true
	tap.position = (Vector2(td.rules.pads[0])-td.camera)*td.ZOOM
	td.board_input.gui_input.emit(tap)
	tap.pressed = false
	td.board_input.gui_input.emit(tap)
	assert(td.selected == 0 and not td.purchase_buttons[0].disabled)
	td.purchase_buttons[0].pressed.emit()
	assert(td.rules.towers[0].kind == 0 and td.upgrade_button.visible)
	var saved: int = td.rules.scrap
	td.rules.scrap = 5
	td._refresh()
	assert(td.upgrade_button.text.contains("NEED 60"))
	td.upgrade_button.pressed.emit()
	assert(td.rules.towers[0].level == 1 and td.status.text.contains("Need 60"))
	td.rules.scrap = saved
	td._refresh()
	td.upgrade_button.pressed.emit()
	assert(td.rules.towers[0].level == 2 and td.rules.scrap == saved-65)
	var player_before: Vector2 = td.player
	td._select_pad(td.rules.pads[-1])
	assert(td.selected == td.rules.pads.size()-1 and not td._near_pad())
	var before_build: int = td.rules.scrap
	td._buy(0)
	assert(td.rules.scrap == before_build and td.status.text.contains("Run up"))
	for i in range(100):
		td._process(0.05)
	assert(td._near_pad() and td.player.distance_to(player_before) > 420 and td.camera.x > 250)
	var custom := Vector2(872,114)
	assert(td.rules.can_place_custom(custom))
	td._select_pad(custom)
	assert(td.custom_spot == custom and not td._near_pad())
	for i in range(80):
		td._process(0.05)
	td.rules.scrap = 170
	td._buy(1)
	assert(td.custom_spot == td.NO_GOAL and td.rules.towers[-1].get("kind",-1) == 1 and td.rules.scrap == 70)
	td.next_wave.pressed.emit()
	assert(td.rules.active and td.next_wave.disabled)
	main._notification(MainLoop.NOTIFICATION_APPLICATION_FOCUS_OUT)
	assert(td.stage == "paused" and td.curtain.visible)
	td._process(0.05)
	assert(td.rules.enemies.is_empty())
	main._notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	assert(td.stage == "playing")
	for i in range(220):
		td._process(0.05)
	assert(td.rules.enemies.size() > 0 or td.rules.hp < 12 or td.rules.scrap > 70)
	if not td.rules.active:
		td.next_wave.pressed.emit()
	td.rules.hp = 0.0
	td._process(0.05)
	assert(td.stage == "ended" and td.outcome.text == "CHEVY WRECKED")
	td.go_back()
	assert(td.stage == "lobby")
	td.go_back()
	assert(main.mode == "town" and main.art.visible and main.town_target == "defense")
	assert(main.game.coins == 41 and main.game.boot_tier == 2 and main.game.wave == 0)
	main.game.player_pos = main.TOWN_GATE
	main._town_interact()
	assert(main.mode == "playing" and main.game.wave == 1)
	print("PASS: touch, camera follow, walking required, tower build and paid upgrades, insufficient scrap feedback, custom spot, pause and intact survival run")
	main.queue_free()
	quit()
