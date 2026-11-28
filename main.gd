extends Node2D

const INK := Color("10282b")
const PAPER := Color("eaf3cc")
const LIME := Color("c9ef59")
const ORANGE := Color("ff9850")
var game: Node2D
var art: Node2D
var controls_art: Node2D
var ui: Control
var overlay: Control
var hud: Label
var health: ProgressBar
var pause_button: Button
var chevy_button: Button
var launcher_button: Button
var launcher_workshop: Control
var workshop_pad := -1
var mode := "menu"
var best_wave := 0
var selected_difficulty := 1
var mode_bests := [0, 0, 0, 0]
var lifetime_kills := 0
var credited_kills := 0
var pointer := -1
var stick_origin := Vector2(125, 1150)
var stick_tip := Vector2(125, 1150)
var stick_move := Vector2.ZERO
var mouse_drag := false
var last_state: Dictionary = {}
const Rules = preload("res://gameplay.gd")
const BootArt = preload("res://boot_art.gd")
const TOWN_START := Vector2(360,760)
const TOWN_SHOP := Vector2(186,445)
const TOWN_GATE := Vector2(530,445)
const TOWN_REST := Vector2(360,866)
const TOWN_DEFENSE := Vector2(146,1000)
var defense: Control
const INTERACTION_RADIUS := 115.0
var map_info: Label
var hud_back: Panel
var health_text: Label
var house_health: ProgressBar
var house_health_text: Label
var house_health_low := false
var town_button: Button
var town_target := ""
var pause_return := "playing"
var health_low := false
var last_combat_pos := Vector2(360,640)
const SHOP_SPRUCE := Color("112a2b")
const SHOP_CREAM := Color("f3e9c9")
const SHOP_ORANGE := Color("ff884d")
const SHOP_MINT := Color("8cb6a5")
const SHOP_IDS := ["damage", "rate", "speed"]
const SHOP_NAMES := {"damage": "IMPACT TRAINING", "rate": "QUICK LACES", "speed": "TRACK SOLES"}
const SHOP_EFFECTS := {"damage": "Harder hits", "rate": "Faster throws", "speed": "Faster movement"}
var shop_choices: Dictionary = {}
var shop_wallet: Label
var shop_note: Label
var shop_next: Button
var shop_tier: Button
var shop_shield: Button
var shop_boot_icon: TextureRect

func _ready() -> void:
	game = preload("res://gameplay.gd").new()
	add_child(game)
	art = preload("res://graphics.gd").new()
	art.game = game
	add_child(art)
	controls_art = Node2D.new()
	add_child(controls_art)
	controls_art.draw.connect(_draw_stick)
	var layer := CanvasLayer.new()
	add_child(layer)
	ui = Control.new()
	ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(ui)
	hud_back = Panel.new()
	hud_back.position = Vector2(17,11)
	hud_back.size = Vector2(685,126)
	hud_back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var shade := _box(Color(0.04,0.10,0.11,0.92),12)
	shade.border_color = Color("39534d")
	hud_back.add_theme_stylebox_override("panel",shade)
	ui.add_child(hud_back)
	hud = _label(ui, "", Vector2(30, 20), Vector2(540, 35), 25, PAPER)
	map_info = _label(ui, "", Vector2(30, 57), Vector2(540, 30), 19, SHOP_MINT)
	health = ProgressBar.new()
	health.position = Vector2(30, 100)
	health.size = Vector2(530, 27)
	health.show_percentage = false
	health.add_theme_stylebox_override("background", _box(INK, 7))
	health.add_theme_stylebox_override("fill", _box(LIME, 7))
	health.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(health)
	health_text = _label(ui, "", Vector2(30, 100), Vector2(530, 27), 17, Color.WHITE)
	health_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	health_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	health_text.add_theme_color_override("font_outline_color", Color("10282b"))
	health_text.add_theme_constant_override("outline_size", 5)
	house_health = ProgressBar.new()
	house_health.position = Vector2(302,100)
	house_health.size = Vector2(258,27)
	house_health.show_percentage = false
	house_health.add_theme_stylebox_override("background",_box(INK,7))
	house_health.add_theme_stylebox_override("fill",_box(Color("e0b374"),7))
	house_health.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(house_health)
	house_health_text = _label(ui, "", Vector2(302,100), Vector2(258,27), 17, Color.WHITE)
	house_health_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	house_health_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	house_health_text.add_theme_color_override("font_outline_color",Color("10282b"))
	house_health_text.add_theme_constant_override("outline_size",5)
	town_button = _button(ui, "", Vector2(217, 1148), Vector2(462, 78), _town_interact, SHOP_ORANGE)
	town_button.hide()
	pause_button = _button(ui, "Ⅱ", Vector2(595, 28), Vector2(90, 80), _pause, LIME)
	chevy_button = _button(ui,"CHEVY ULTIMATE",Vector2(423,1188),Vector2(275,73),_activate_chevy,ORANGE)
	chevy_button.add_theme_font_size_override("font_size",23)
	chevy_button.add_theme_stylebox_override("disabled",_box(Color("#523724"),14))
	chevy_button.add_theme_color_override("font_disabled_color",PAPER)
	chevy_button.hide()
	launcher_button = _button(ui,"BUILD BOOT LAUNCHER",Vector2(220,1188),Vector2(188,73),_launcher_action,LIME)
	launcher_button.add_theme_font_size_override("font_size",17)
	launcher_button.hide()
	overlay = Control.new()
	overlay.size = Vector2(720,1280)
	ui.add_child(overlay)
	game.state_changed.connect(_state)
	game.wave_cleared.connect(_wave_finished)
	game.run_ended.connect(_game_over)
	_load_progress()
	_menu()

func _box(color: Color, radius: int = 18) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.corner_radius_top_left = radius
	style.corner_radius_top_right = radius
	style.corner_radius_bottom_left = radius
	style.corner_radius_bottom_right = radius
	style.border_color = Color("385452")
	style.set_border_width_all(2)
	return style

func _label(parent: Node, text: String, pos: Vector2, dimensions: Vector2, font_size: int, color: Color = PAPER) -> Label:
	var label := Label.new()
	label.text = text
	label.position = pos
	label.size = dimensions
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(label)
	return label

func _button(parent: Node, text: String, pos: Vector2, dimensions: Vector2, action: Callable, color: Color = LIME) -> Button:
	var button := Button.new()
	button.text = text
	button.position = pos
	button.size = dimensions
	button.add_theme_font_size_override("font_size", 26)
	button.add_theme_color_override("font_color", INK)
	button.add_theme_color_override("font_hover_color", INK)
	button.add_theme_color_override("font_pressed_color", INK)
	button.add_theme_stylebox_override("normal", _box(color))
	button.add_theme_stylebox_override("hover", _box(color.lightened(0.12)))
	button.add_theme_stylebox_override("pressed", _box(color.darkened(0.15)))
	button.pressed.connect(action)
	parent.add_child(button)
	return button

func _clear_overlay() -> void:
	for child in overlay.get_children():
		overlay.remove_child(child)
		child.queue_free()
	overlay.visible = false
	pointer = -1
	mouse_drag = false
	stick_move = Vector2.ZERO
	game.set_move(Vector2.ZERO)
	controls_art.queue_redraw()

func _card(title: String, subtitle: String) -> void:
	_clear_overlay()
	overlay.visible = true
	var dim := ColorRect.new()
	dim.color = Color(0.025, 0.07, 0.08, 0.9)
	dim.size = Vector2(720,1280)
	overlay.add_child(dim)
	var card := Panel.new()
	card.position = Vector2(38, 225)
	card.size = Vector2(644, 830)
	card.add_theme_stylebox_override("panel", _box(INK, 28))
	overlay.add_child(card)
	_label(overlay, "BOOT MAN  /  SURVIVE THE SHUFFLE", Vector2(67,255), Vector2(590,40), 19, LIME)
	_label(overlay, title, Vector2(65,320), Vector2(590,110), 38 if title.length() > 15 else 50, PAPER)
	var sub := _label(overlay, subtitle, Vector2(67,435), Vector2(580,110), 24)
	sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	pause_button.visible = false

func _menu() -> void:
	if mode != "menu":
		_commit_progress()
	game.pause_run(true)
	mode = "menu"
	_clear_overlay()
	overlay.visible = true
	pause_button.visible = false
	_set_hud_visible(false)
	town_button.hide()
	var cover = preload("res://title_menu.gd").new()
	cover.best = best_wave
	cover.kos = lifetime_kills
	cover.difficulty = selected_difficulty
	cover.difficulty_changed.connect(_select_difficulty)
	cover.start.connect(_start)
	cover.help.connect(_help)
	overlay.add_child(cover)

func _select_difficulty(index: int) -> void:
	selected_difficulty = clampi(index, 0, Rules.DIFFICULTIES.size() - 1)
	_save_progress()

func _help() -> void:
	_card("SOLE SURVIVOR", "Drag in the lower half of the screen to move.\nOn desktop, use WASD or arrow keys.")
	var info := _label(overlay, "1  Boots fire at the nearest zombie automatically.\n\n2  The horde enters from the top. Keep it away from the old farmhouse at the bottom.\n\n3  Town restores your HP, not the farmhouse's. Stock up between waves; shields protect you from hits.", Vector2(67,565), Vector2(580,310), 26)
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_button(overlay, "GOT IT", Vector2(67,915), Vector2(586,85), _menu)

func _set_hud_visible(value: bool) -> void:
	for panel in [hud_back, hud, map_info, health, health_text, house_health, house_health_text]:
		panel.visible = value
	if not value:
		chevy_button.hide()
		launcher_button.hide()

func _start() -> void:
	credited_kills = 0
	last_combat_pos = Rules.HERO_DEFENSE_START
	game.start_run(true, selected_difficulty)
	_enter_town(true)

func _wave_finished() -> void:
	last_combat_pos = game.player_pos
	_commit_progress()
	_enter_town(true)

func _enter_town(from_entry: bool = false) -> void:
	_clear_overlay()
	mode = "town"
	if from_entry:
		game.player_pos = TOWN_START
	_set_hud_visible(true)
	pause_button.visible = true
	_tick_town_target()
	_state(game.get_state())

func _town_interact() -> void:
	if mode != "town":
		return
	_tick_town_target()
	match town_target:
		"shop":
			_shop()
		"gate":
			_depart_town()
		"defense":
			_enter_defense()

func _tick_town_target() -> void:
	town_target = ""
	if mode != "town":
		town_button.hide()
		return
	if game.player_pos.distance_to(TOWN_SHOP) <= INTERACTION_RADIUS:
		town_target = "shop"
		town_button.text = "OPEN BOOT SHOP"
	elif game.player_pos.distance_to(TOWN_GATE) <= INTERACTION_RADIUS:
		town_target = "gate"
		town_button.text = "START WAVE %02d  →" % (int(game.wave) + 1)
	elif game.player_pos.distance_to(TOWN_DEFENSE) <= INTERACTION_RADIUS:
		town_target = "defense"
		town_button.text = "TOWER DEFENSE  →"
	var should_show := town_target != ""
	if town_button.visible != should_show:
		town_button.visible = should_show
		controls_art.queue_redraw()

func _enter_defense() -> void:
	if mode != "town":
		return
	mode = "defense"
	_clear_overlay()
	pause_button.hide()
	town_button.hide()
	_set_hud_visible(false)
	art.hide()
	defense = preload("res://td_screen.gd").new()
	defense.difficulty = game.difficulty
	defense.exit_requested.connect(_return_from_defense)
	ui.add_child(defense)

func _return_from_defense() -> void:
	if not is_instance_valid(defense):
		return
	defense.hide()
	defense.queue_free()
	defense = null
	art.show()
	_enter_town()

func _depart_town() -> void:
	if mode != "town":
		return
	game.player_pos = last_combat_pos
	if not game.choose_upgrade("continue"):
		return
	town_button.hide()
	_clear_overlay()
	mode = "playing"
	pause_button.visible = true
	_state(game.get_state())

func _activate_chevy() -> void:
	if mode == "playing":
		game.activate_chevy()

func _build_survival_launcher() -> void:
	if mode == "playing":
		game.build_launcher()
		_update_launcher_button()

func _launcher_action() -> void:
	if mode != "playing" or game.chevy_seconds > 0.0:
		return
	var pad: int = game.nearby_launcher_pad(true)
	if pad < 0:
		_build_survival_launcher()
		return
	workshop_pad = pad
	mode = "launcher_shop"
	game.pause_run(true)
	_clear_overlay()
	overlay.show()
	pause_button.hide()
	launcher_workshop = preload("res://launcher_workshop.gd").new()
	launcher_workshop.purchase_requested.connect(_purchase_launcher_upgrade)
	launcher_workshop.closed.connect(_close_launcher_workshop)
	overlay.add_child(launcher_workshop)
	_refresh_launcher_workshop()

func _refresh_launcher_workshop() -> void:
	if mode == "launcher_shop" and is_instance_valid(launcher_workshop):
		launcher_workshop.display(workshop_pad,game.launcher_levels[workshop_pad],game.coins)

func _purchase_launcher_upgrade() -> void:
	if mode != "launcher_shop":
		return
	if game.upgrade_launcher(workshop_pad):
		_refresh_launcher_workshop()

func _close_launcher_workshop() -> void:
	if mode != "launcher_shop":
		return
	_clear_overlay()
	workshop_pad = -1
	launcher_workshop = null
	mode = "playing"
	pause_button.show()
	game.pause_run(false)

func _update_launcher_button() -> void:
	var actionable := mode == "playing" and bool(game.running) and not bool(game.paused) and not bool(game.awaiting_upgrade) and float(game.chevy_seconds) <= 0.0
	if not actionable:
		launcher_button.hide()
		return
	var pad: int = game.nearby_launcher_pad(true)
	if pad >= 0:
		launcher_button.show()
		launcher_button.disabled = false
		launcher_button.text = "LAUNCHER LV %d\nUPGRADE" % int(game.launcher_levels[pad])
		return
	launcher_button.visible = game.nearby_launcher_pad() >= 0
	var enough := int(game.coins) >= Rules.LAUNCHER_COST
	launcher_button.disabled = not enough
	launcher_button.text = "BOOT LAUNCHER\nBUILD $%d" % Rules.LAUNCHER_COST if enough else "BOOT LAUNCHER\nNEED $%d MORE" % (Rules.LAUNCHER_COST-int(game.coins))

func _state(data: Dictionary) -> void:
	last_state = data
	_update_launcher_button()
	var chevy_left := float(data.get("chevy_seconds",0.0))
	var chevy_armed := bool(data.get("chevy_ready",false))
	chevy_button.visible = mode == "playing" and bool(data.get("running",false)) and not bool(data.get("paused",false)) and not bool(data.get("awaiting_upgrade",false)) and (chevy_armed or chevy_left > 0)
	chevy_button.disabled = chevy_left > 0
	chevy_button.text = "CHEVY  •  %ds" % ceili(chevy_left) if chevy_left > 0 else "CALL CHEVY  •  10s"
	var town := mode == "town" or mode == "shop" or (mode == "paused" and pause_return == "town")
	art.town = town
	hud.text = "DEPOT TOWN   •   $%d" % data.get("coins",0) if town else "WAVE %02d   •   %d KOs   •   $%d" % [data.get("wave",1),data.get("kills",0),data.get("coins",0)]
	var max_b: int = data.get("shield_max", 0)
	var difficulty_label: String = data.get("difficulty_name", "MEDIUM")
	var place := "SAFE ZONE" if town else "FARMHOUSE DEFENSE"
	map_info.text = "%s  /  %s%s" % [place, difficulty_label, "   ·   SHIELD %d/%d" % [data.get("shield_left",0),max_b] if max_b > 0 else ""]
	health.max_value = data.get("max_hp",100)
	health.value = data.get("hp",100)
	var lower := health.value < 34
	if lower != health_low:
		health_low = lower
		health.add_theme_stylebox_override("fill", _box(Color("ed683f") if lower else LIME, 7))
	var recovering: bool = health.value < health.max_value and health.value > 0.0 and (town or float(data.get("regen_wait", 0.0)) <= 0)
	health_text.text = "%d / %d HP%s" % [floori(health.value), int(health.max_value), "   + RECOVERING" if recovering else ""]

	health.size.x = 530 if town else 260
	health_text.size.x = health.size.x
	house_health.visible = health.visible and not town and mode != "defense"
	house_health_text.visible = house_health.visible
	house_health.max_value = data.get("house_max_hp",210)
	house_health.value = data.get("house_hp",210)
	house_health_text.text = "HOUSE  %d / %d" % [ceili(house_health.value),int(house_health.max_value)]
	var house_low := house_health.value < house_health.max_value * 0.40
	if house_low != house_health_low:
		house_health_low = house_low
		house_health.add_theme_stylebox_override("fill",_box(Color("ed683f") if house_low else Color("e0b374"),7))

func _pause() -> void:
	if mode not in ["playing", "town"]:
		return
	pause_return = mode
	mode = "paused"
	town_button.hide()
	game.pause_run(true)
	_card("TAKE A BREATHER", "Your boots are safe. The zombies can wait.")
	_button(overlay,"BACK TO BOOTING",Vector2(67,650),Vector2(586,95),_resume,ORANGE)
	_button(overlay,"END RUN / MENU",Vector2(67,775),Vector2(586,80),_menu)

func _resume() -> void:
	_clear_overlay()
	mode = pause_return
	pause_button.visible = true
	game.pause_run(false)
	_tick_town_target()

var shop_chevy: Button
var shop_equipped: Label
var shop_card_parts: Dictionary = {}

func _shop() -> void:
	mode = "shop"
	town_button.hide()
	_commit_progress()
	var data: Dictionary = game.get_state()
	_clear_overlay()
	overlay.visible = true
	pause_button.hide()
	var dim := ColorRect.new()
	dim.color = Color("0e191cfa")
	dim.size = Vector2(720, 1280)
	overlay.add_child(dim)
	_shop_icon(preload("res://assets/shop/garage_strip.svg"), Vector2(38, 106), Vector2(644, 168))
	_label(overlay, "DEAD LETTER DEPOT", Vector2(66, 152), Vector2(400, 35), 22, SHOP_MINT)
	_label(overlay, "BOOT SHOP", Vector2(62, 187), Vector2(420, 69), 57, SHOP_CREAM)
	var wallet_plate := Panel.new()
	wallet_plate.position = Vector2(489, 152)
	wallet_plate.size = Vector2(160, 91)
	wallet_plate.add_theme_stylebox_override("panel", _box(Color("111e21"), 11))
	wallet_plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_child(wallet_plate)
	_label(overlay, "CASH", Vector2(506, 160), Vector2(126, 24), 18, SHOP_MINT).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	shop_wallet = _label(overlay, "", Vector2(502, 184), Vector2(134, 48), 39, SHOP_ORANGE)
	shop_wallet.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	shop_equipped = _label(overlay, "", Vector2(56, 286), Vector2(608, 36), 22, SHOP_MINT)
	shop_equipped.clip_text = true
	shop_card_parts.clear()
	shop_chevy = _shop_card("chevy", 336, Color("e89048"), preload("res://assets/td/truck.svg"))
	shop_tier = _shop_card("boot", 456, SHOP_ORANGE, BootArt.ICONS[0])
	shop_boot_icon = shop_card_parts.boot[3]
	shop_shield = _shop_card("shield", 576, SHOP_MINT, preload("res://assets/shields/shield_basic.svg"))
	_label(overlay, "TRAINING  /  PER UPGRADE", Vector2(56, 702), Vector2(608, 31), 21, SHOP_MINT)
	shop_choices.clear()
	for i in range(SHOP_IDS.size()):
		var id: String = SHOP_IDS[i]
		var button := _button(overlay, "", Vector2(42 + 214 * i, 744), Vector2(208, 138), _upgrade.bind(id), SHOP_CREAM)
		button.add_theme_font_size_override("font_size", 21)
		button.clip_text = true
		_shop_button_style(button, Color("31534d"), true)
		shop_choices[id] = button
	shop_note = _label(overlay, "", Vector2(54, 910), Vector2(612, 43), 24, SHOP_MINT)
	shop_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	shop_note.clip_text = true
	shop_next = _button(overlay, "BACK TO TOWN", Vector2(42, 969), Vector2(636, 94), _close_shop, SHOP_CREAM)
	shop_next.add_theme_font_size_override("font_size", 33)
	_shop_button_style(shop_next, SHOP_CREAM)
	_refresh_shop(data)

func _shop_icon(texture: Texture2D, pos: Vector2, dimensions: Vector2) -> TextureRect:
	var icon := TextureRect.new()
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.texture = texture
	icon.position = pos
	icon.size = dimensions
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_child(icon)
	return icon

func _shop_card(id: String, y: float, accent: Color, texture: Texture2D) -> Button:
	var button := _button(overlay, "", Vector2(42, y), Vector2(636, 104), _upgrade.bind(id), accent)
	var surface := Color("493323") if id == "chevy" else Color("263f3c")
	_shop_button_style(button, surface, true, accent)
	var icon := _shop_icon(texture, Vector2(57, y + 13), Vector2(104, 78))
	var title := _label(overlay, "", Vector2(174, y + 14), Vector2(346, 39), 30, SHOP_CREAM)
	title.clip_text = true
	var description := _label(overlay, "", Vector2(174, y + 57), Vector2(482, 34), 23, Color("c6d8c9"))
	description.clip_text = true
	var price_box := Panel.new()
	price_box.position = Vector2(534, y + 15)
	price_box.size = Vector2(126, 37)
	price_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	price_box.add_theme_stylebox_override("panel", _box(Color("142023"), 9))
	overlay.add_child(price_box)
	var price := _label(overlay, "", Vector2(534, y + 16), Vector2(126, 34), 21, accent)
	price.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	shop_card_parts[id] = [title, description, price, icon]
	return button

func _shop_button_style(button: Button, color: Color, dark: bool = false, accent: Color = SHOP_MINT) -> void:
	var states := {"normal": color, "hover": color.lightened(0.14), "pressed": color.darkened(0.18), "disabled": Color("222e31")}
	for key in states:
		var style := _box(states[key], 12)
		style.border_color = accent.darkened(0.1) if key != "disabled" else Color("46554f")
		style.border_width_bottom = 5
		button.add_theme_stylebox_override(key, style)
	if dark:
		for key in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
			button.add_theme_color_override(key, SHOP_CREAM)
	button.add_theme_color_override("font_disabled_color", Color("adbdaf"))

func _shop_item(id: String, title: String, detail: String, action: String, disabled: bool) -> void:
	var parts: Array = shop_card_parts[id]
	parts[0].text = title
	parts[1].text = detail
	parts[2].text = action
	parts[2].modulate = Color("cfdfd1") if disabled else Color.WHITE
	var button: Button = shop_chevy if id == "chevy" else (shop_tier if id == "boot" else shop_shield)
	button.tooltip_text = "%s: %s (%s)" % [title, detail, action]
	button.disabled = disabled

func _refresh_shop(data: Dictionary, purchase: String = "") -> void:
	var wallet: int = data.get("coins", 0)
	var levels: Dictionary = data.get("upgrades", {})
	var prices: Dictionary = data.get("upgrade_cost", {})
	var caps: Dictionary = data.get("upgrade_max", {})
	var tier: int = data.get("boot_tier", 0)
	var next_tier := mini(tier + 1, Rules.TIER_NAMES.size() - 1)
	var boot_cost: int = data.get("next_boot_cost", 0)
	var shield: int = data.get("shield_level", 0)
	var next_shield := mini(shield + 1, Rules.SHIELD_COUNTS.size() - 1)
	var shield_price: int = Rules.SHIELD_COSTS[next_shield]
	var shield_maxed := next_shield == shield
	var chevy_cost: int = data.get("chevy_cost", 22)
	var chevy_ready: bool = data.get("chevy_ready", false)
	var seconds: float = Rules.CHEVY_DURATION
	shop_wallet.text = "$%d" % wallet
	shop_equipped.text = "EQUIPPED: %s  /  %d SHIELD BOOTS" % [Rules.TIER_NAMES[tier], Rules.SHIELD_COUNTS[shield]]
	shop_boot_icon.texture = BootArt.ICONS[next_tier]
	var shields := [preload("res://assets/shields/shield_basic.svg"), preload("res://assets/shields/shield_reinforced.svg"), preload("res://assets/shields/shield_aegis.svg")]
	shop_card_parts.shield[3].texture = shields[clampi(next_shield - 1, 0, shields.size() - 1)]
	_shop_item("chevy", "CHEVY ULTIMATE", "%d sec mowing down zombies · 1 charge" % int(seconds), "READY" if chevy_ready else "BUY $%d" % chevy_cost, chevy_ready or wallet < chevy_cost)
	_shop_item("boot", Rules.TIER_NAMES[next_tier], Rules.TIER_EFFECT[next_tier], "MAX" if boot_cost <= 0 else "BUY $%d" % boot_cost, boot_cost <= 0 or wallet < boot_cost)
	_shop_item("shield", Rules.SHIELD_NAMES[next_shield], "Blocks %d hits · refills each wave" % Rules.SHIELD_COUNTS[next_shield], "MAX" if shield_maxed else "BUY $%d" % shield_price, shield_maxed or wallet < shield_price)
	var training := {"damage": ["IMPACT", "+17 damage"], "rate": ["QUICK LACES", "17% less delay"], "speed": ["TRACK SOLES", "+28 move speed"]}
	for id in SHOP_IDS:
		var button: Button = shop_choices[id]
		var level: int = levels.get(id, 0)
		var price: int = prices.get(id, 8)
		var capped: bool = caps.has(id) and level >= int(caps[id])
		button.text = "%s\n%s\nLV %d  ·  %s" % [training[id][0], training[id][1], level, "MAX" if capped else "BUY $%d" % price]
		button.disabled = capped or wallet < price
	match purchase:
		"chevy": shop_note.text = "Chevy armed. Activate it during survival."
		"boot": shop_note.text = "%s equipped." % Rules.TIER_NAMES[tier]
		"shield": shop_note.text = "%d shield boots equipped." % Rules.SHIELD_COUNTS[shield]
		"": shop_note.text = "Unspent cash carries over."
		_: shop_note.text = "%s upgraded." % SHOP_NAMES[purchase]

func _close_shop() -> void:
	shop_choices.clear()
	shop_card_parts.clear()
	_enter_town()

func _upgrade(id: String) -> void:
	if mode != "shop" or not game.choose_upgrade(id):
		return
	_refresh_shop(game.get_state(), id)

func _game_over() -> void:
	mode = "over"
	_commit_progress()
	var data: Dictionary = game.get_state()
	var destroyed := float(data.get("house_hp",1)) <= 0.0
	var outcome := "The farmhouse was overrun." if destroyed else "Every great boot gets back up."
	_card("FARMHOUSE LOST" if destroyed else "OUT OF SOLE", "You reached wave %d and booted %d zombies.\n%s" % [data.get("wave",1),data.get("kills",0),outcome])
	_label(overlay,"%s BEST  •  WAVE %d" % [Rules.DIFFICULTIES[selected_difficulty], mode_bests[selected_difficulty]],Vector2(67,575),Vector2(585,60),28,LIME)
	_button(overlay,"ONE MORE RUN",Vector2(67,690),Vector2(586,90),_start,ORANGE)
	_button(overlay,"MAIN MENU",Vector2(67,805),Vector2(586,80),_menu)

func _commit_progress() -> void:
	var data: Dictionary = game.get_state()
	var reached := int(data.get("wave",0))
	best_wave = maxi(best_wave, reached)
	var used := clampi(int(data.get("difficulty", 1)), 0, Rules.DIFFICULTIES.size() - 1)
	mode_bests[used] = maxi(int(mode_bests[used]), reached)
	var kills := int(data.get("kills",0))
	lifetime_kills += maxi(0,kills-credited_kills)
	credited_kills = kills
	_save_progress()

func _save_progress() -> void:
	var file := ConfigFile.new()
	file.set_value("progress","best_wave",best_wave)
	file.set_value("progress","lifetime_kills",lifetime_kills)
	file.set_value("progress","difficulty",selected_difficulty)
	file.set_value("progress","mode_bests",mode_bests)
	file.save("user://progress.cfg")

func _load_progress() -> void:
	var file := ConfigFile.new()
	if file.load("user://progress.cfg") == OK:
		best_wave = int(file.get_value("progress","best_wave",0))
		lifetime_kills = int(file.get_value("progress","lifetime_kills",0))
		selected_difficulty = clampi(int(file.get_value("progress","difficulty",1)), 0, Rules.DIFFICULTIES.size() - 1)
		var saved: Variant = file.get_value("progress","mode_bests",[0,best_wave,0,0])
		if saved is Array and saved.size() == Rules.DIFFICULTIES.size():
			mode_bests = saved

func _notification(what: int) -> void:
	if mode == "defense" and is_instance_valid(defense):
		if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
			defense.pause_if_playing()
		elif what == NOTIFICATION_WM_GO_BACK_REQUEST:
			defense.go_back()
		return
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and mode in ["playing","town"] and is_instance_valid(game):
		_pause()
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if mode in ["playing", "town"]:
			_pause()
		elif mode == "paused":
			_resume()
		elif mode == "shop":
			_close_shop()
		elif mode == "launcher_shop":
			_close_launcher_workshop()

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE:
			if mode == "defense" and is_instance_valid(defense): defense.go_back()
			elif mode in ["playing","town"]: _pause()
			elif mode == "paused": _resume()
			elif mode == "shop": _close_shop()
			elif mode == "launcher_shop": _close_launcher_workshop()
		elif event.keycode == KEY_E:
			if mode == "town":
				_town_interact()
			elif mode == "playing":
				_launcher_action()
		elif event.keycode == KEY_C and mode == "playing":
			_activate_chevy()
	if mode not in ["playing","town"]:
		return
	if event is InputEventScreenTouch:
		if event.pressed and pointer == -1 and event.position.y > 650:
			pointer = event.index
			stick_origin = event.position
			stick_tip = stick_origin
		elif not event.pressed and event.index == pointer:
			pointer = -1
			stick_move = Vector2.ZERO
	if event is InputEventScreenDrag and event.index == pointer:
		_set_stick(event.position)
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed and event.position.y > 650:
			mouse_drag = true
			stick_origin = event.position
			stick_tip = stick_origin
		elif not event.pressed:
			mouse_drag = false
			stick_move = Vector2.ZERO
	if event is InputEventMouseMotion and mouse_drag:
		_set_stick(event.position)

func _set_stick(pos: Vector2) -> void:
	var delta := (pos-stick_origin).limit_length(75)
	stick_tip = stick_origin+delta
	stick_move = delta/75.0

func _process(delta: float) -> void:
	if mode == "shop":
		game.recover_in_town(delta)
		var data: Dictionary = game.get_state()
		_state(data)
		return
	if mode not in ["playing","town"]:
		return
	var movement := Vector2(float(Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT))-float(Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT)),float(Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN))-float(Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP)))
	var input_vector := stick_move if pointer != -1 or mouse_drag else movement.normalized()
	game.set_move(input_vector)
	if mode == "town":
		game.player_pos += input_vector * (285.0 + int(game.upgrades.speed) * 14.0) * minf(delta, 0.05)
		game.player_pos = game.player_pos.clamp(Vector2(40,418), Vector2(680,1110))
		game.recover_in_town(delta * (1.6 if game.player_pos.distance_to(TOWN_REST) <= 89.0 else 1.0))
		_tick_town_target()
		_state(game.get_state())
	else:
		_update_launcher_button()
	controls_art.queue_redraw()

func _draw_stick() -> void:
	if mode in ["playing","town"]:
		var origin := stick_origin if pointer != -1 or mouse_drag else Vector2(125,1150)
		var tip := stick_tip if pointer != -1 or mouse_drag else origin
		controls_art.draw_circle(origin,75,Color(0.8,0.94,0.35,0.1))
		controls_art.draw_arc(origin,75,0,TAU,48,Color(0.8,0.94,0.35,0.4),3,true)
		controls_art.draw_circle(tip,28,Color(0.8,0.94,0.35,0.5))
		if not town_button.visible and not launcher_button.visible:
			var help_text := "DRAG TO MOVE · AUTO THROW"
			if mode == "playing" and chevy_button.visible:
				help_text = "DRAG TO STEER" if game.chevy_seconds > 0 else "DRAG TO MOVE"
			if mode == "town":
				help_text = "REST AREA · FASTER HEALING" if game.player_pos.distance_to(TOWN_REST) <= 89.0 else "MOVE TO SHOP OR WAVE GATE"
			var hint_y := 1160.0 if mode == "town" else 1234.0
			controls_art.draw_string(ThemeDB.fallback_font,Vector2(235,hint_y),help_text,HORIZONTAL_ALIGNMENT_LEFT,-1,20,Color("8ba5a1"))
