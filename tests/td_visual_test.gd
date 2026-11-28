extends SceneTree

func _initialize() -> void:
	call_deferred("run")

func snap(name: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	var path := OS.get_environment("BOOTMAN_PREVIEW_DIR").path_join(name+".png")
	assert(root.get_texture().get_image().save_png(path) == OK)

func click(pos: Vector2) -> void:
	for down in [true,false]:
		var event := InputEventMouseButton.new()
		event.position = pos
		event.global_position = pos
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		root.push_input(event,true)

func run() -> void:
	root.size = Vector2i(720,1280)
	var main = load("res://main.tscn").instantiate()
	root.add_child(main)
	main.set_process(false)
	main.game.set_process(false)
	main._start()
	main.game.player_pos = main.TOWN_DEFENSE + Vector2(52,61)
	main._tick_town_target()
	await snap("town")
	click(Vector2(437,1180))
	assert(main.mode == "defense")
	var td = main.defense
	td.set_process(false)
	await snap("lobby")
	click(Vector2(198,1002))
	assert(td.stage == "playing")
	td.rules.scrap = 300
	for i in range(3):
		var pad: Vector2 = td.rules.pads[2+i]
		click(td.BOARD.position+pad*td._scale())
		assert(td.selected == 2+i)
		click(Vector2(130+i*229,924))
		assert(td.rules.towers[2+i].get("kind",-1) == i)
	click(Vector2(355,1141))
	assert(td.rules.active)
	for i in range(185):
		td._process(0.05)
	await snap("depot")
	td._start_yard(1)
	await snap("farm")
	td.pause_if_playing()
	await snap("pause")
	print("PASS: rendered lobby, two yards, pause and real coordinate input for tower placement")
	quit()
