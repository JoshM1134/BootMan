extends SceneTree

func _initialize() -> void:
	call_deferred("test")

func snap(label: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	var path := OS.get_environment("BOOTMAN_PREVIEW_DIR").path_join(label+".png")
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
	main.game.set_process(false)
	main._start()
	main.game.coins = 75
	main.game.player_pos = main.TOWN_SHOP
	main._town_interact()
	assert(main.mode == "shop")
	await snap("shop")
	click(main.shop_chevy.position+main.shop_chevy.size*0.5)
	assert(main.game.chevy_ready and main.shop_chevy.disabled and main.game.coins == 53)
	await snap("shop-armed")
	click(main.shop_next.position+main.shop_next.size*0.5)
	assert(main.mode == "town")
	main.game.player_pos = main.TOWN_GATE
	main._town_interact()
	await snap("call-chevy")
	click(main.chevy_button.position+main.chevy_button.size*0.5)
	assert(main.game.chevy_seconds == 10)
	main.game.player_pos = Vector2(255,660)
	main.game._spawn_zombie()
	main.game._spawn_zombie()
	main.game._spawn_zombie()
	main.game.zombies[0].pos = Vector2(398,634)
	main.game.zombies[1].pos = Vector2(550,606)
	main.game.zombies[2].pos = Vector2(336,207)
	main.game.set_move(Vector2(1,-0.18))
	for i in range(5):
		main.game._process(0.05)
	assert(main.game.kills >= 1)
	main.controls_art.queue_redraw()
	await snap("chevy-active")
	print("PASS: rendered Boot Shop and full coordinate clicks to buy, leave, and activate Chevy Ultimate")
	main.queue_free()
	quit()
