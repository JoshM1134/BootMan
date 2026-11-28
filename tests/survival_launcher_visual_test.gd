extends SceneTree
const Rules := preload("res://gameplay.gd")

func _initialize() -> void:
	call_deferred("test")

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

func test() -> void:
	root.size = Vector2i(720,1280)
	var main = load("res://main.tscn").instantiate()
	root.add_child(main)
	main.set_process(false)
	var game = main.game
	game.set_process(false)
	main._start()
	game.coins = 80
	assert(game.choose_upgrade("chevy"))
	game.player_pos = main.TOWN_GATE
	main._town_interact()
	game.player_pos = Rules.LAUNCHER_PADS[1]+Vector2(44,25)
	game.wave_remaining = 0
	for i in range(5):
		game._spawn_zombie()
		game.zombies[-1].pos = Vector2(112+125*i,597+35*(i%3))
	game.fence_health[2] = 0.0
	game.fence_health[0] = 27.0
	main._state(game.get_state())
	main.controls_art.queue_redraw()
	assert(main.launcher_button.visible and main.chevy_button.visible)
	await snap("fence-ready")
	click(main.launcher_button.position+main.launcher_button.size/2.0)
	assert(game.launchers[1] and game.coins == 44 and main.launcher_button.text.contains("UPGRADE"))
	for i in range(5):
		game._process(0.05)
	await snap("fence-built")
	print("PASS: portrait fence, existing and destroyed sections, and actual build button coordinates next to Chevy")
	main.queue_free()
	quit()
