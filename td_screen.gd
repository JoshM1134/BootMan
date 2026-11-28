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
const BOARD := Rect2(20,322,680,382.5)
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
	_paper(lobby,"Build on marked pads. Earn scrap for kills.\nKeep the truck alive through all %d waves." % Rules.WAVE_COUNT,Rect2(28,586,664,108),25,MINT)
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
	_picture(field,HEADER,Rect2(46,7,377,106))
	_paper(field,"TOWER DEFENSE",Rect2(46,24,377,72),28)
	_button(field,"PAUSE",Rect2(535,30,150,60),pause_if_playing,false,20)
	yard_name = _paper(field,"",Rect2(28,113,664,53),29,GOLD)
	stats = _paper(field,"",Rect2(22,171,676,48),25,GOLD)
	hp_bar = ProgressBar.new()
	hp_bar.position = Vector2(31,225)
	hp_bar.size = Vector2(658,35)
	hp_bar.show_percentage = false
	hp_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hp_bar.add_theme_stylebox_override("background",_style(Color("#412b25"),Color("#906748"),8))
	hp_bar.add_theme_stylebox_override("fill",_style(Color("#72954e"),Color("#d0e58c"),8))
	field.add_child(hp_bar)
	status = _paper(field,"",Rect2(26,262,668,46),21,MINT)
	board_input = Control.new()
	board_input.position = BOARD.position
	board_input.size = BOARD.size
	board_input.mouse_filter = Control.MOUSE_FILTER_STOP
	board_input.gui_input.connect(_board_event)
	field.add_child(board_input)
	selection_note = _paper(field,"",Rect2(22,725,676,59),23)
	for i in range(TOWERS.size()):
		var left := 22 + 229 * i
		_picture(field,TOWERS[i],Rect2(left+64,787,86,86))
		var button := _button(field,"%s\n%s · %d scrap" % [NAMES[i],ROLES[i],Rules.COSTS[i]],Rect2(left,880,218,93),_buy.bind(i),false,17)
		purchase_buttons.append(button)
	upgrade_button = _button(field,"UPGRADE TOWER",Rect2(32,991,656,68),_upgrade,false,23)
	next_wave = _button(field,"SEND WAVE 01",Rect2(32,1091,656,86),_send_wave,true,30)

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

func _board_event(event: InputEvent) -> void:
	if stage != "playing":
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		_select_pad(event.position / _scale())
		board_input.accept_event()
	elif event is InputEventScreenTouch and event.pressed:
		_select_pad(event.position / _scale())
		board_input.accept_event()

func _select_pad(pos: Vector2) -> void:
	selected = -1
	var radius := 36.0
	for i in range(rules.pads.size()):
		var distance: float = rules.pads[i].distance_to(pos)
		if distance < radius:
			radius = distance
			selected = i
	_refresh()

func _buy(index: int) -> void:
	if stage == "playing" and selected >= 0:
		rules.build(selected,index)
		_refresh()

func _upgrade() -> void:
	if stage == "playing" and selected >= 0:
		rules.upgrade(selected)
		_refresh()

func _send_wave() -> void:
	if stage == "playing":
		rules.start_wave()
		_refresh()

func _refresh() -> void:
	hp_bar.max_value = rules.max_hp
	hp_bar.value = rules.hp
	stats.text = "CHEVY %d/%d     •     SCRAP %d     •     WAVE %02d/%02d" % [ceili(rules.hp),int(rules.max_hp),rules.scrap,rules.wave,Rules.WAVE_COUNT]
	status.text = rules.notice
	var tower: Dictionary = rules.towers[selected] if selected >= 0 else {}
	var empty := tower.is_empty()
	if selected < 0:
		selection_note.text = "Tap a + pad to build a tower."
	elif empty:
		selection_note.text = "PAD %d  /  Tap a tower below to build." % (selected+1)
	else:
		selection_note.text = "%s   /   LEVEL %d" % [NAMES[tower.kind],tower.level]
	for index in range(purchase_buttons.size()):
		purchase_buttons[index].disabled = selected < 0 or not empty or int(rules.scrap) < Rules.COSTS[index]
	upgrade_button.disabled = true
	upgrade_button.text = "TAP A BUILT TOWER TO UPGRADE"
	if not empty:
		var price: int = rules.upgrade_cost(selected)
		upgrade_button.disabled = price <= 0 or int(rules.scrap) < price
		upgrade_button.text = "UPGRADE  ·  %d SCRAP" % price if price > 0 else "MAX LEVEL"
	next_wave.disabled = rules.active or not rules.result.is_empty()
	next_wave.text = "WAVE %02d IN PROGRESS" % rules.wave if rules.active else "SEND WAVE %02d" % mini(rules.wave+1,Rules.WAVE_COUNT)
	queue_redraw()

func _process(delta: float) -> void:
	if stage != "playing" or rules == null:
		return
	var dt := minf(delta,MAX_DT)
	clock += dt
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
	return BOARD.size.x / 960.0

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO,Vector2(720,1280)),INK)
	for y in range(16,1280,38):
		draw_line(Vector2(0,y),Vector2(720,y),Color(0.5,0.78,0.73,0.04),1)
	if stage == "lobby" or rules == null:
		draw_rect(Rect2(38,398,644,301),Color("#1a3537"))
		draw_rect(Rect2(38,398,644,301),Color("#5f7a6a"),false,2)
		return
	draw_rect(BOARD.grow(3),GOLD,false,3)
	draw_set_transform(BOARD.position,0.0,Vector2.ONE*_scale())
	draw_texture(YARDS[yard],Vector2.ZERO)
	var route: PackedVector2Array = rules.route.duplicate()
	# The rules start zombies off-screen. Clip the visible first waypoint to the yard edge.
	if route[0].x < 19:
		route[0].x = 19
	draw_polyline(route,Color("#382e28"),47,true)
	draw_polyline(route,Color("#a38359"),38,true)
	draw_polyline(route,Color("#816748"),31,true)
	for i in range(route.size()-1):
		var a := route[i]
		var b := route[i+1]
		var v := (b-a).normalized()
		for d in range(15,int(a.distance_to(b))-7,33):
			var p := a+v*d
			draw_line(p-v*5,p+v*5,Color("#d4b77f"),2,true)
	var truck_pos: Vector2 = route[-1] + Vector2(43,0)
	if hit_flash > 0:
		truck_pos.x += sin(clock*97)*hit_flash*3.0
	if rules.hp / rules.max_hp < 0.38:
		for i in range(4):
			var t := fposmod(clock * 1.5 + i*0.24,1)
			draw_circle(truck_pos+Vector2(19+sin(i*5+t)*11,-11-t*42),7+t*8,Color(0.21,0.19,0.17,(1.0-t)*0.7),true,-1,true)
	draw_texture_rect(TRUCK,Rect2(truck_pos-Vector2(62,34),Vector2(124,69)),false)
	if hit_flash > 0:
		draw_arc(truck_pos,51,0,TAU,30,Color(1,0.43,0.28,hit_flash),3,true)
	if selected >= 0 and not rules.towers[selected].is_empty():
		var equipped: Dictionary = rules.towers[selected]
		var radius := float(Rules.RANGES[equipped.kind]) + 11.0*(int(equipped.level)-1)
		var center: Vector2 = rules.pads[selected]
		var bounds := Rect2(4,4,952,532)
		for j in range(64):
			var a := center+Vector2.from_angle(j*TAU/64.0)*radius
			var b := center+Vector2.from_angle((j+1)*TAU/64.0)*radius
			if bounds.has_point(a) and bounds.has_point(b):
				draw_line(a,b,Color(1.0,0.88,0.58,0.46),2,true)
	for i in range(rules.pads.size()):
		var pos: Vector2 = rules.pads[i]
		var tower: Dictionary = rules.towers[i]
		draw_circle(pos,28,Color("#203336"),true,-1,true)
		draw_arc(pos,27,0,TAU,36,GOLD if i == selected else Color("#aac5ac"),3.5 if i == selected else 2.0,true)
		if tower.is_empty():
			draw_line(pos-Vector2(9,0),pos+Vector2(9,0),PAPER,3,true)
			draw_line(pos-Vector2(0,9),pos+Vector2(0,9),PAPER,3,true)
		else:
			var last_fire := 0.0
			for effect in rules.effects:
				if Vector2(effect.from).distance_squared_to(pos) < 1.0:
					last_fire = maxf(last_fire,float(effect.life))
			var bounce := sin(clock * 19.0+i)*minf(last_fire*13.0,4.0)
			draw_texture_rect(TOWERS[tower.kind],Rect2(pos-Vector2(33,35+bounce),Vector2(66,66)),false)
			for pip in range(tower.level):
				draw_circle(pos + Vector2(9*pip-4.5*(int(tower.level)-1),25),3.1,GOLD,true,-1,true)
	for e in rules.enemies:
		var pos: Vector2 = e.pos
		if pos.x < 19:
			continue
		var kind: int = e.kind
		var side := float([38.0,42.0,52.0][kind])
		var bob := sin(clock*[10.0,17.0,7.0][kind]+pos.x*0.06)*2.7
		draw_rect(Rect2(pos+Vector2(-15,-26),Vector2(30,4)),INK)
		draw_rect(Rect2(pos+Vector2(-15,-26),Vector2(30*clampf(e.hp/e.max_hp,0,1),4)),Color("#bddd75"))
		draw_texture_rect(ENEMIES[kind],Rect2(pos-Vector2(side*0.5,side*0.5+bob),Vector2(side,side)),false)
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
			draw_polyline(PackedVector2Array([from,mid,to]),tint,3.0,true)
		elif kind == 1:
			draw_line(from,to,Color(tint,alpha*0.45),6.0,true)
			draw_arc(to,extent*0.58,0,TAU,24,tint,2.0,true)
		draw_texture_rect(SHOTS[kind],Rect2(pos-Vector2.ONE*extent*0.5,Vector2.ONE*extent),false,Color(1,1,1,alpha))
	draw_set_transform(Vector2.ZERO)
