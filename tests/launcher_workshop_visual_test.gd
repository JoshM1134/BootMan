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
	game.coins = 100
	game.player_pos = main.TOWN_GATE
	main._town_interact()
	game.player_pos = Rules.LAUNCHER_PADS[0]+Vector2(26,21)
	main._update_launcher_button()
	var action: Vector2 = main.launcher_button.position+main.launcher_button.size*0.5
	click(action)
	assert(game.launcher_levels[0] == 1)
	click(action)
	assert(main.mode == "launcher_shop")
	await snap("upgrade")
	click(Vector2(361,985))
	assert(game.launcher_levels[0] == 2 and game.coins == 64)
	click(Vector2(361,985))
	assert(game.launcher_levels[0] == 3 and game.coins == 26)
	await snap("max-level")
	click(Vector2(360,1080))
	assert(main.mode == "playing" and not game.paused)
	print("PASS: rendered workshop; built, upgraded twice and closed with screen coordinates")
	main.queue_free()
	quit()
