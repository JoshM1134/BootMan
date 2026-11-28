extends Control
## Separate side mode. The survival run stays in town while the Chevy is defended.
signal exit_requested

const Rules = preload("res://td_rules.gd")
const YARDS := [preload("res://assets/td/yard.svg"), preload("res://assets/td/yard2.svg")]
const TRUCK := preload("res://assets/td/truck.svg")
const HEADER := preload("res://assets/td/menu.svg")
const TOWERS := [preload("res://assets/td/launcher.svg"), preload("res://assets/td/fire.svg"), preload("res://assets/td/coil.svg")]
const SHOTS := [preload("res://assets/td/boot_fx.svg"), preload("res://assets/td/flame_fx.svg"), preload("res://assets/td/spark_fx.svg")]
const ENEMIES := [preload("res://assets/fallback/walker.png"), preload("res://assets/zombies/runner.svg"), preload("res://assets/zombies/tank.svg")]
const MODES := ["EASY", "MEDIUM", "HARD", "INSANE"]
const MAPS := ["DEPOT JUNKYARD", "BACK FORTY"]
const NAMES := ["BOOT LAUNCHER", "FIRE BARREL", "SPARK COIL"]
const ROLES := ["Single target", "Splash damage", "Slows zombies"]
const COLORS := [Color("#ffd283"),Color("#ffa078"),Color("#a5dcff")]
const INK := Color("#102126")
const PAPER := Color("#fff3d1")
const MINT := Color("#b2d3bc")
const GOLD := Color("#ffc278")
# Keep the simulation's yard coordinates; show them at a 2.5× closer scale.
const BOARD := Rect2(0,146,720,840)
const WORLD := Vector2(960,540)
const RADAR_AT := Vector2(498,14)
const RADAR_SCALE := 0.209
const ZOOM := 1.82
const WALK_SPEED := 245.0
const BUILD_REACH := 46.0
const PLAYER_EDGE := Vector2(18,22)
const NO_GOAL := Vector2(-1000,-1000)
const MAX_DT := 0.05
var difficulty := 1
var yard := 0
var stage := "lobby"
var rules: RefCounted
var selected := -1
var clock := 0.0
var last_hp := 0.0
var hit_flash := 0.0
var lobby: Control
var field: Control
var curtain: Control
var pause_panel: Control
var end_panel: Control
var outcome: Label
var summary: Label
var stats: Label
var yard_name: Label
var status: Label
var selection_note: Label
var hp_bar: ProgressBar
var next_wave: Button
var purchase_buttons: Array[Button] = []
var upgrade_button: Button
var board_input: Control
var board_art: Node2D
var player := Vector2.ZERO
var camera := Vector2.ZERO
var walk_goal := NO_GOAL
var custom_spot := NO_GOAL
var move_dir := Vector2.ZERO
var step_time := 0.0
var press_point := Vector2.ZERO
var drag_dir := Vector2.ZERO
var drag_input := -2
var dragging := false
var feedback := ""
var feedback_time := 0.0

func _ready() -> void:
	size = Vector2(720,1280)
	mouse_filter = Control.MOUSE_FILTER_STOP
	lobby = _group(self)
	field = _group(self)
	curtain = _group(self)
	_setup_lobby()
	_setup_field()
	_setup_curtain()
	_show_lobby()

func _group(parent: Control) -> Control:
	var group := Control.new()
	group.size = Vector2(720,1280)
	group.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(group)
	return group

func _paper(parent: Control, words: String, rect: Rect2, font_size: int, color := PAPER) -> Label:
	var label := Label.new()
	label.position = rect.position
	label.size = rect.size
	label.text = words
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size",font_size)
	label.add_theme_color_override("font_color",color)
	parent.add_child(label)
	return label

func _style(color: Color, border: Color, radius: int = 14) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.border_color = border
	style.set_border_width_all(2)
	style.set_corner_radius_all(radius)
	return style

func _button(parent: Control, words: String, rect: Rect2, action: Callable, accent := false, font_size := 24) -> Button:
	var button := Button.new()
	button.text = words
	button.position = rect.position
	button.size = rect.size
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_size_override("font_size",font_size)
	button.add_theme_stylebox_override("normal", _style(Color("#532f20") if accent else Color("#193238"),GOLD if accent else Color("#53736a")))
	button.add_theme_stylebox_override("hover", _style(Color("#395148"),GOLD))
	button.add_theme_stylebox_override("pressed", _style(Color("#704631"),PAPER))
	button.add_theme_stylebox_override("disabled", _style(Color("#132329"),Color("#354746")))
	button.add_theme_color_override("font_color",PAPER)
	button.add_theme_color_override("font_disabled_color",Color("#b0b6a2"))
	button.pressed.connect(action)
	parent.add_child(button)
	return button

func _picture(parent: Control, asset: Texture2D, rect: Rect2) -> void:
	var picture := TextureRect.new()
	picture.texture = asset
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	picture.position = rect.position
	picture.size = rect.size
	parent.add_child(picture)

func _setup_lobby() -> void:
	_picture(lobby,HEADER,Rect2(38,97,644,180))
	_paper(lobby,"TOWER DEFENSE",Rect2(32,135,656,96),48)
	_paper(lobby,"PROTECT THE SQUARE-BODY CHEVY",Rect2(32,300,656,60),25,GOLD)
	_picture(lobby,TRUCK,Rect2(203,411,314,172))
	_paper(lobby,"Tap a + pad or open ground to build.\nProtect the truck through all %d waves." % Rules.WAVE_COUNT,Rect2(28,586,664,108),25,MINT)
	_paper(lobby,"CHOOSE A YARD   /   %s" % MODES[difficulty],Rect2(32,735,656,50),22,GOLD)
	for index in range(MAPS.size()):
		var center := Vector2(45+index*325,797)
		_picture(lobby,YARDS[index],Rect2(center,Vector2(305,161)))
		var preview := Node2D.new()
		preview.position = center+Vector2(9,0)
		var data := Rules.new()
		data.setup(index,difficulty)
		var route: PackedVector2Array = data.route.duplicate()
		route[0].x = 10
		preview.draw.connect(_draw_preview.bind(preview,route))
		lobby.add_child(preview)
		_button(lobby,MAPS[index],Rect2(45+index*325,967,305,73),_start_yard.bind(index),true,22)
	_button(lobby,"BACK TO TOWN",Rect2(53,1110,614,83),func(): exit_requested.emit())

func _draw_preview(canvas: Node2D, route: PackedVector2Array) -> void:
	var points: PackedVector2Array = route.duplicate()
	for i in range(points.size()):
		points[i] *= 161.0/540.0
	canvas.draw_polyline(points,Color("#2d2524"),10,true)
	canvas.draw_polyline(points,GOLD,6,true)
	canvas.draw_circle(points[-1],5.4,PAPER,true,-1,true)

func _setup_field() -> void:
	_paper(field,"TOWER DEFENSE",Rect2(17,7,303,42),29,GOLD).horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	yard_name = _paper(field,"",Rect2(20,50,520,29),18,MINT)
	yard_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_button(field,"PAUSE",Rect2(564,12,139,65),pause_if_playing,false,20)
	stats = _paper(field,"",Rect2(18,82,684,32),24,PAPER)
	hp_bar = ProgressBar.new()
	hp_bar.position = Vector2(18,119)
	hp_bar.size = Vector2(684,15)
	hp_bar.show_percentage = false
	hp_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hp_bar.add_theme_stylebox_override("background",_style(Color("#412b25"),Color("#906748"),5))
	hp_bar.add_theme_stylebox_override("fill",_style(Color("#72954e"),Color("#d0e58c"),5))
	field.add_child(hp_bar)
	board_input = Control.new()
	board_input.position = BOARD.position
	board_input.size = BOARD.size
	board_input.clip_contents = true
	board_input.mouse_filter = Control.MOUSE_FILTER_STOP
	board_input.gui_input.connect(_board_event)
	field.add_child(board_input)
	board_art = Node2D.new()
	board_art.draw.connect(_draw_board)
	board_input.add_child(board_art)
	selection_note = _paper(field,"",Rect2(8,989,704,45),22,PAPER)
	for i in range(TOWERS.size()):
		var left := 10 + 235 * i
		var tower := _button(field,"%s\n%d scrap" % [NAMES[i],Rules.COSTS[i]],Rect2(left,1037,230,79),_buy.bind(i),false,19)
		purchase_buttons.append(tower)
	upgrade_button = _button(field,"UPGRADE TOWER",Rect2(16,1037,688,79),_upgrade,true,23)
	status = _paper(field,"",Rect2(10,1119,700,40),19,MINT)
	next_wave = _button(field,"SEND WAVE 01",Rect2(16,1163,688,84),_send_wave,true,28)

func _setup_curtain() -> void:
	var dim := ColorRect.new()
	dim.size = size
	dim.color = Color(0.018,0.04,0.05,0.92)
	curtain.add_child(dim)
	pause_panel = _group(curtain)
	end_panel = _group(curtain)
	_picture(pause_panel,TRUCK,Rect2(190,300,340,185))
	_paper(pause_panel,"PIT STOP",Rect2(32,503,656,85),53)
	_paper(pause_panel,"Back to town ends this defense run.",Rect2(36,594,648,70),25,MINT)
	_button(pause_panel,"KEEP DEFENDING",Rect2(54,703,612,86),_resume,true)
	_button(pause_panel,"END RUN / BACK TO TOWN",Rect2(54,820,612,75),func(): exit_requested.emit())
	_picture(end_panel,TRUCK,Rect2(180,274,360,201))
	outcome = _paper(end_panel,"",Rect2(26,500,668,92),46)
	summary = _paper(end_panel,"",Rect2(30,598,660,74),24,MINT)
	_button(end_panel,"RETRY THIS YARD",Rect2(54,716,612,85),func(): _start_yard(yard),true)
	_button(end_panel,"CHOOSE A YARD",Rect2(54,825,612,73),_show_lobby)
	_button(end_panel,"BACK TO TOWN",Rect2(54,927,612,73),func(): exit_requested.emit())

func _show_lobby() -> void:
	stage = "lobby"
	rules = null
	lobby.show()
	field.hide()
	curtain.hide()
	queue_redraw()

func _start_yard(index: int) -> void:
	yard = index
	yard_name.text = MAPS[index]+"   /   "+MODES[difficulty]
	rules = Rules.new()
	rules.setup(yard,difficulty)
	selected = -1
	player = (Vector2(rules.pads[0]) + Vector2(-16,29)).clamp(PLAYER_EDGE,WORLD-PLAYER_EDGE)
	walk_goal = NO_GOAL
	custom_spot = NO_GOAL
	move_dir = Vector2.ZERO
	_reset_drag()
	camera = _camera_for(player)
	feedback = ""
	feedback_time = 0.0
	last_hp = rules.hp
	hit_flash = 0
	stage = "playing"
	lobby.hide()
	curtain.hide()
	field.show()
	_refresh()

func pause_if_playing() -> void:
	if stage != "playing":
		return
	stage = "paused"
	_reset_drag()
	curtain.show()
	pause_panel.show()
	end_panel.hide()

func _resume() -> void:
	stage = "playing"
	curtain.hide()

func go_back() -> void:
	match stage:
		"playing": pause_if_playing()
		"paused": _resume()
		"ended": _show_lobby()
		"lobby": exit_requested.emit()

func _reset_drag() -> void:
	drag_input = -2
	dragging = false
	drag_dir = Vector2.ZERO

func _board_event(event: InputEvent) -> void:
	if stage != "playing":
		return
	var handled := false
	if event is InputEventScreenTouch:
		handled = _pointer_press(event.index,event.position,event.pressed)
	elif event is InputEventScreenDrag and drag_input == event.index:
		_pointer_move(event.position)
		handled = true
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.device != InputEvent.DEVICE_ID_EMULATION:
		handled = _pointer_press(-1,event.position,event.pressed)
	elif event is InputEventMouseMotion and drag_input == -1:
		_pointer_move(event.position)
		handled = true
	if handled:
		board_input.accept_event()

func _pointer_press(id: int, pos: Vector2, down: bool) -> bool:
	if down and drag_input == -2:
		drag_input = id
		press_point = pos
		return true
	if not down and drag_input == id:
		if not dragging and Rect2(Vector2.ZERO,BOARD.size).has_point(pos):
			if Rect2(RADAR_AT,WORLD*RADAR_SCALE).has_point(pos):
				selected = -1
				custom_spot = NO_GOAL
				walk_goal = ((pos-RADAR_AT)/RADAR_SCALE).clamp(PLAYER_EDGE,WORLD-PLAYER_EDGE)
			else:
				_select_pad(camera + pos / ZOOM)
		_reset_drag()
		return true
	return false

func _pointer_move(pos: Vector2) -> void:
	var movement := pos - press_point
	if movement.length_squared() >= 18.0*18.0 or dragging:
		dragging = true
		walk_goal = NO_GOAL
		selected = -1
		custom_spot = NO_GOAL
		drag_dir = (movement / 72.0).limit_length()
		if drag_dir.length_squared() < 0.035:
			drag_dir = Vector2.ZERO

func _select_pad(pos: Vector2) -> void:
	feedback_time = 0.0
	selected = -1
	custom_spot = NO_GOAL
	var radius := 27.0
	for i in range(rules.pads.size()):
		var distance: float = rules.pads[i].distance_to(pos)
		if distance < radius:
			radius = distance
			selected = i
	if selected < 0 and rules.can_place_custom(pos):
		custom_spot = pos
	var spot := _build_spot()
	if spot != NO_GOAL:
		walk_goal = NO_GOAL if _near_pad() else (spot+(player-spot).normalized()*28.0).clamp(PLAYER_EDGE,WORLD-PLAYER_EDGE)
	else:
		walk_goal = pos.clamp(PLAYER_EDGE,WORLD-PLAYER_EDGE)
	_refresh()

func _build_spot() -> Vector2:
	return rules.pads[selected] if selected >= 0 else custom_spot

func _near_pad() -> bool:
	var spot := _build_spot()
	return spot != NO_GOAL and player.distance_squared_to(spot) <= BUILD_REACH*BUILD_REACH

func _camera_for(pos: Vector2) -> Vector2:
	var span := BOARD.size / ZOOM
	return (pos - span*0.5).clamp(Vector2.ZERO,WORLD-span)

func _walk(dt: float) -> void:
	var keys := Vector2(
		float(Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT)) - float(Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT)),
		float(Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN)) - float(Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP))
	)
	var axis := drag_dir if dragging else keys.normalized()
	var from := player
	if axis != Vector2.ZERO:
		walk_goal = NO_GOAL
		selected = -1
		custom_spot = NO_GOAL
		player += axis*WALK_SPEED*dt
	elif walk_goal != NO_GOAL:
		player = player.move_toward(walk_goal,WALK_SPEED*dt)
		if player.is_equal_approx(walk_goal):
			walk_goal = NO_GOAL
	player = player.clamp(PLAYER_EDGE,WORLD-PLAYER_EDGE)
	move_dir = (player-from).normalized()
	if move_dir != Vector2.ZERO:
		step_time += dt
	camera = camera.lerp(_camera_for(player),1.0-exp(-12.0*dt))
	if selected < 0 and custom_spot == NO_GOAL and axis == Vector2.ZERO and walk_goal == NO_GOAL and drag_input == -2:
		var best_distance := BUILD_REACH
		for index in range(rules.pads.size()):
			var distance: float = player.distance_to(rules.pads[index])
			if distance < best_distance:
				selected = index
				best_distance = distance

func _say(words: String) -> void:
	feedback = words
	feedback_time = 2.3

func _buy(index: int) -> void:
	if stage != "playing":
		return
	if not _near_pad():
		_say("Run up to the pad to build there.")
	elif int(rules.scrap) < Rules.COSTS[index]:
		_say("Need %d more scrap." % (Rules.COSTS[index]-int(rules.scrap)))
	else:
		var built := false
		if selected >= 0:
			built = rules.build(selected,index)
		elif custom_spot != NO_GOAL:
			selected = rules.build_custom(custom_spot,index)
			built = selected >= 0
			if built:
				custom_spot = NO_GOAL
		if built:
			_say("%s built. Tap Upgrade to level it up." % NAMES[index].capitalize())
		else:
			_say("Can't build here. Try open ground away from the road.")
	_refresh()

func _upgrade() -> void:
	if stage != "playing":
		return
	if not _near_pad():
		_say("Run up to the tower to upgrade it.")
	else:
		var cost: int = rules.upgrade_cost(selected)
		if cost > int(rules.scrap):
			_say("Need %d more scrap for this upgrade." % (cost-int(rules.scrap)))
		elif cost > 0 and rules.upgrade(selected):
			_say("Upgraded to level %d!" % int(rules.towers[selected].level))
	_refresh()

func _send_wave() -> void:
	if stage == "playing":
		rules.start_wave()
		_refresh()

func _refresh() -> void:
	hp_bar.max_value = rules.max_hp
	hp_bar.value = rules.hp
	stats.text = "CHEVY %d/%d     ·     SCRAP %d     ·     WAVE %02d/%02d" % [ceili(rules.hp),int(rules.max_hp),rules.scrap,rules.wave,Rules.WAVE_COUNT]
	var tower: Dictionary = rules.towers[selected] if selected >= 0 else {}
	var empty := tower.is_empty()
	var near := _near_pad()
	if custom_spot != NO_GOAL:
		selection_note.text = "OPEN GROUND   /   CHOOSE A TOWER" if near else "RUNNING TO BUILD SPOT…"
	elif selected < 0:
		selection_note.text = "Tap to run and build. Drag to steer."
	elif not near:
		selection_note.text = "RUNNING TO PAD %02d…" % (selected+1)
	elif empty:
		selection_note.text = "PAD %02d   /   CHOOSE A TOWER" % (selected+1)
	else:
		selection_note.text = "%s   /   LEVEL %d" % [NAMES[tower.kind],tower.level]
	for index in range(purchase_buttons.size()):
		var button := purchase_buttons[index]
		button.visible = empty
		button.disabled = not near
		button.text = "%s\n%d SCRAP" % [NAMES[index],Rules.COSTS[index]]
		button.modulate = Color.WHITE if int(rules.scrap) >= Rules.COSTS[index] else Color("#c6b8a5")
	upgrade_button.visible = not empty
	if not empty:
		var price: int = rules.upgrade_cost(selected)
		upgrade_button.disabled = not near or price <= 0
		upgrade_button.text = "UPGRADE TO LV %d  ·  %d SCRAP" % [int(tower.level)+1,price] if price > 0 else "MAX LEVEL"
		if near and price > int(rules.scrap):
			upgrade_button.text += "  (NEED %d)" % (price-int(rules.scrap))
	status.text = feedback if feedback_time > 0 else rules.notice
	next_wave.disabled = rules.active or not rules.result.is_empty()
	next_wave.text = "WAVE %02d IN PROGRESS" % rules.wave if rules.active else "SEND WAVE %02d" % mini(rules.wave+1,Rules.WAVE_COUNT)
	board_art.queue_redraw()

func _process(delta: float) -> void:
	if stage != "playing" or rules == null:
		return
	var dt := minf(delta,MAX_DT)
	clock += dt
	feedback_time = maxf(feedback_time-dt,0)
	_walk(dt)
	hit_flash = maxf(hit_flash-dt*2.7,0)
	rules.tick(dt)
	if rules.hp < last_hp:
		hit_flash = 1
	last_hp = rules.hp
	_refresh()
	if not rules.result.is_empty():
		stage = "ended"
		curtain.show()
		pause_panel.hide()
		end_panel.show()
		outcome.text = "CHEVY SAVED!" if rules.result == "won" else "CHEVY WRECKED"
		summary.text = "%s   /   WAVE %d OF %d" % [MAPS[yard],rules.wave,Rules.WAVE_COUNT]

func _scale() -> float:
	return ZOOM

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO,Vector2(720,1280)),INK)
	for y in range(16,1280,38):
		draw_line(Vector2(0,y),Vector2(720,y),Color(0.5,0.78,0.73,0.04),1)
	if stage == "lobby" or rules == null:
		draw_rect(Rect2(38,398,644,301),Color("#1a3537"))
		draw_rect(Rect2(38,398,644,301),Color("#5f7a6a"),false,2)
		return
	draw_line(BOARD.position-Vector2(0,2),BOARD.position+Vector2(720,-2),GOLD,2)
	draw_line(Vector2(0,BOARD.end.y+1),Vector2(720,BOARD.end.y+1),GOLD,2)

func _draw_board() -> void:
	if rules == null:
		return
	var c := board_art
	c.draw_set_transform(-camera*ZOOM,0.0,Vector2.ONE*ZOOM)
	c.draw_texture(YARDS[yard],Vector2.ZERO)
	var route: PackedVector2Array = rules.route.duplicate()
	# The rules start zombies off-screen. Clip the visible first waypoint to the yard edge.
	if route[0].x < 19:
		route[0].x = 19
	c.draw_polyline(route,Color("#382e28"),47,true)
	c.draw_polyline(route,Color("#a38359"),38,true)
	c.draw_polyline(route,Color("#816748"),31,true)
	for i in range(route.size()-1):
		var a := route[i]
		var b := route[i+1]
		var v := (b-a).normalized()
		for d in range(15,int(a.distance_to(b))-7,33):
			var p := a+v*d
			c.draw_line(p-v*5,p+v*5,Color("#d4b77f"),2,true)
	var truck_pos: Vector2 = route[-1] + Vector2(43,0)
	if hit_flash > 0:
		truck_pos.x += sin(clock*97)*hit_flash*3.0
	if rules.hp / rules.max_hp < 0.38:
		for i in range(4):
			var t := fposmod(clock * 1.5 + i*0.24,1)
			c.draw_circle(truck_pos+Vector2(19+sin(i*5+t)*11,-11-t*42),7+t*8,Color(0.21,0.19,0.17,(1.0-t)*0.7),true,-1,true)
	c.draw_texture_rect(TRUCK,Rect2(truck_pos-Vector2(62,34),Vector2(124,69)),false)
	if hit_flash > 0:
		c.draw_arc(truck_pos,51,0,TAU,30,Color(1,0.43,0.28,hit_flash),3,true)
	if selected >= 0 and not rules.towers[selected].is_empty():
		var equipped: Dictionary = rules.towers[selected]
		var radius := float(Rules.RANGES[equipped.kind]) + 11.0*(int(equipped.level)-1)
		var center: Vector2 = rules.pads[selected]
		var bounds := Rect2(4,4,952,532)
		for j in range(64):
			var a := center+Vector2.from_angle(j*TAU/64.0)*radius
			var b := center+Vector2.from_angle((j+1)*TAU/64.0)*radius
			if bounds.has_point(a) and bounds.has_point(b):
				c.draw_line(a,b,Color(1.0,0.88,0.58,0.46),2,true)
	for i in range(rules.pads.size()):
		var pos: Vector2 = rules.pads[i]
		var tower: Dictionary = rules.towers[i]
		c.draw_circle(pos,28,Color("#203336"),true,-1,true)
		c.draw_arc(pos,27,0,TAU,36,GOLD if i == selected else Color("#aac5ac"),3.5 if i == selected else 2.0,true)
		if tower.is_empty():
			c.draw_line(pos-Vector2(9,0),pos+Vector2(9,0),PAPER,3,true)
			c.draw_line(pos-Vector2(0,9),pos+Vector2(0,9),PAPER,3,true)
		else:
			var last_fire := 0.0
			for effect in rules.effects:
				if Vector2(effect.from).distance_squared_to(pos) < 1.0:
					last_fire = maxf(last_fire,float(effect.life))
			var bounce := sin(clock * 19.0+i)*minf(last_fire*13.0,4.0)
			c.draw_texture_rect(TOWERS[tower.kind],Rect2(pos-Vector2(33,35+bounce),Vector2(66,66)),false)
			for pip in range(tower.level):
				c.draw_circle(pos + Vector2(9*pip-4.5*(int(tower.level)-1),25),3.1,GOLD,true,-1,true)
	for e in rules.enemies:
		var pos: Vector2 = e.pos
		if pos.x < 19:
			continue
		var kind: int = e.kind
		var side := float([38.0,42.0,52.0][kind])
		var bob := sin(clock*[10.0,17.0,7.0][kind]+pos.x*0.06)*2.7
		c.draw_rect(Rect2(pos+Vector2(-15,-26),Vector2(30,4)),INK)
		c.draw_rect(Rect2(pos+Vector2(-15,-26),Vector2(30*clampf(e.hp/e.max_hp,0,1),4)),Color("#bddd75"))
		c.draw_texture_rect(ENEMIES[kind],Rect2(pos-Vector2(side*0.5,side*0.5+bob),Vector2(side,side)),false)
	for effect in rules.effects:
		var from: Vector2 = effect.from
		var to: Vector2 = effect.to
		if to.x < 19:
			continue
		var kind: int = effect.kind
		var alpha := clampf(float(effect.life)*6.0,0.0,1.0)
		var tint := Color(COLORS[kind],alpha)
		var pos := from.lerp(to,clampf(1.0-float(effect.life)*3.0,0.0,1.0)) if kind == 0 else to
		var extent := 32.0+(1.0-alpha)*30.0
		if kind == 2:
			var mid := (from+to)*0.5 + (to-from).orthogonal().normalized()*sin(clock*100)*14
			c.draw_polyline(PackedVector2Array([from,mid,to]),tint,3.0,true)
		elif kind == 1:
			c.draw_line(from,to,Color(tint,alpha*0.45),6.0,true)
			c.draw_arc(to,extent*0.58,0,TAU,24,tint,2.0,true)
		c.draw_texture_rect(SHOTS[kind],Rect2(pos-Vector2.ONE*extent*0.5,Vector2.ONE*extent),false,Color(1,1,1,alpha))
	if custom_spot != NO_GOAL:
		c.draw_circle(custom_spot,26,Color(0.19,0.25,0.20,0.63),true,-1,true)
		c.draw_arc(custom_spot,26,0,TAU,36,GOLD,2,true)
		c.draw_line(custom_spot-Vector2(9,0),custom_spot+Vector2(9,0),PAPER,3,true)
		c.draw_line(custom_spot-Vector2(0,9),custom_spot+Vector2(0,9),PAPER,3,true)
	_draw_builder(c)
	c.draw_set_transform(Vector2.ZERO)
	_draw_radar(c)

func _draw_builder(c: Node2D) -> void:
	var p := player
	var bob := sin(step_time*22.0)*4.0 if move_dir != Vector2.ZERO else 0.0
	c.draw_circle(p+Vector2(0,8),19,Color(0,0,0,0.42),true,-1,true)
	c.draw_circle(p,22,Color(0.78,0.94,0.70,0.22),true,-1,true)
	c.draw_arc(p,22,0,TAU,36,Color("#cde89a"),1.6,true)
	c.draw_line(p+Vector2(-7,-1),p+Vector2(-7,13+bob),INK,8,true)
	c.draw_line(p+Vector2(7,-1),p+Vector2(7,13-bob),INK,8,true)
	c.draw_line(p+Vector2(-7,10+bob),p+Vector2(-7,14+bob),Color("#b9773f"),6,true)
	c.draw_line(p+Vector2(7,10-bob),p+Vector2(7,14-bob),Color("#b9773f"),6,true)
	c.draw_circle(p+Vector2(0,-4),15,INK,true,-1,true)
	c.draw_circle(p+Vector2(0,-6),12,Color("#ee884e"),true,-1,true)
	c.draw_line(p+Vector2(0,-15),p+Vector2(0,3),Color("#f9dc9b"),2,true)
	c.draw_circle(p+Vector2(0,-15),8,INK,true,-1,true)
	c.draw_circle(p+Vector2(0,-16),6,Color("#e0b17f"),true,-1,true)
	c.draw_line(p+Vector2(-6,-19),p+Vector2(7,-19),Color("#51777a"),5,true)
	if walk_goal != NO_GOAL:
		c.draw_arc(walk_goal,7.0+sin(clock*8.0),0,TAU,20,GOLD,1.5,true)

func _draw_radar(c: Node2D) -> void:
	var pos := RADAR_AT
	var unit := RADAR_SCALE
	c.draw_rect(Rect2(pos-Vector2(7,7),WORLD*unit+Vector2(14,14)),Color(0.035,0.09,0.10,0.9))
	c.draw_rect(Rect2(pos-Vector2(7,7),WORLD*unit+Vector2(14,14)),Color("#84946d"),false,2)
	var route := PackedVector2Array()
	for point: Vector2 in rules.route:
		route.append(pos+Vector2(maxf(point.x,0),point.y)*unit)
	c.draw_polyline(route,Color("#98754e"),3,true)
	c.draw_circle(route[-1],5,Color("#ff9b57"),true,-1,true)
	for i in range(rules.pads.size()):
		var point: Vector2 = rules.pads[i]
		c.draw_circle(pos+point*unit,2.8,GOLD if not rules.towers[i].is_empty() else MINT,true,-1,true)
	c.draw_rect(Rect2(pos+camera*unit,BOARD.size*(unit/ZOOM)),Color(0.8,0.9,0.7,0.42),false,1)
	c.draw_circle(pos+player*unit,4.5,Color("#e3fa9f"),true,-1,true)
