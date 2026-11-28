extends SceneTree

var output_dir := ""

func _initialize() -> void:
	call_deferred("run")

func snap(label: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	assert(root.get_texture().get_image().save_png(output_dir.path_join(label + ".png")) == OK)

func run() -> void:
	output_dir = OS.get_environment("BOOTMAN_PREVIEW_DIR")
	if output_dir.is_empty():
		push_error("Set BOOTMAN_PREVIEW_DIR to an output folder before running this test.")
		quit(1)
		return
	assert(DirAccess.make_dir_recursive_absolute(output_dir) == OK)
	var main = load("res://main.tscn").instantiate()
	root.add_child(main)
	main.set_process(false)
	main.game.set_process(false)
	await snap("title")
	main._start()
	main.game.hp = 72.5
	main._process(0.05)
	await snap("town")
	main.game.player_pos = main.TOWN_SHOP
	main._tick_town_target()
	await snap("town-shop-approach")
	main._town_interact()
	main.game.coins = 173
	main._refresh_shop(main.game.get_state())
	await snap("shop")
	main.shop_tier.pressed.emit()
	main.shop_tier.pressed.emit()
	main.shop_tier.pressed.emit()
	assert(main.game.boot_tier == 3)
	await snap("shop-lightning")
	main._close_shop()
	main.game.player_pos = main.TOWN_GATE
	main._town_interact()
	main.game.player_pos = Vector2(350,620)
	main.game.zombies = [
		{"id": 1, "pos": Vector2(245,526), "kind":"walker","hit_flash":0.0, "hp":38.0,"max_hp":38.0,"speed":60.0,"radius":20.0},
		{"id": 2, "pos": Vector2(458,503), "kind":"brute","hit_flash":0.0, "hp":66.0,"max_hp":88.0,"speed":55.0,"radius":29.0},
		{"id": 3, "pos": Vector2(407,721), "kind":"walker","hit_flash":0.0, "hp":20.0,"max_hp":38.0,"speed":60.0,"radius":20.0}
	] as Array[Dictionary]
	for index in range(4):
		main.game.boots.clear()
		main.game.effects.clear()
		main.game.map_index = index
		main.game.boot_tier = index
		main.game._throw_boot()
		main.game.boots[0].pos = Vector2(365,552)
		main.game._add_effect("hit", Vector2(458,506), index, 0.5)
		main.game.effects.back().age = 0.10
		if index == 3:
			main.game._add_effect("link", Vector2(458,506), index, 0.3, Vector2(350,442))
		main._state(main.game.get_state())
		await snap("arena-%d" % index)
	print("PASS: rendered town, interaction prompt, shop, four playable maps and tier effects")
	quit()
