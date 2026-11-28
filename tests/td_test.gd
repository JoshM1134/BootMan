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
	assert(td.purchase_buttons[0].disabled)
	var tap := InputEventMouseButton.new()
	tap.button_index = MOUSE_BUTTON_LEFT
	tap.pressed = true
	tap.position = td.rules.pads[0] * td._scale()
	td.board_input.gui_input.emit(tap)
	assert(td.selected == 0 and not td.purchase_buttons[0].disabled)
	td.purchase_buttons[0].pressed.emit()
	assert(td.rules.towers[0].kind == 0)
	td.upgrade_button.pressed.emit()
	assert(td.rules.towers[0].level == 2)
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
	assert(td.rules.enemies.size() > 0 or td.rules.hp < 12 or td.rules.scrap > 55)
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
	print("PASS: town entrance, yard menu, build and upgrade, wave, focus pause, loss, and intact survival run")
	main.queue_free()
	quit()
