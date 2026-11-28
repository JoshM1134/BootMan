extends Control

const CREAM := Color("f3e9c9")
const ORANGE := Color("ff884d")
const MINT := Color("8cb6a5")
const DARK := Color("112a2b")
var best := 0
var kos := 0
var difficulty := 1
var difficulty_buttons: Array[Button] = []
var difficulty_line: Label
const Rules = preload("res://gameplay.gd")
const HINTS := ["A smaller, slower horde.", "The original pace. More zombie types.", "Tougher horde. Special zombies arrive earlier.", "Big, fast waves. Hits hurt the most."]
signal difficulty_changed(index: int)
signal start
signal help

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fill(Rect2(0,0,720,1280),DARK)
	_fill(Rect2(0,0,720,12),ORANGE)
	_label("DEAD LETTER DEPOT  /  NIGHT SHIFT",Rect2(30,35,660,38),25,MINT)
	_label("BOOT MAN",Rect2(30,78,665,130),90,CREAM)
	_fill(Rect2(30,219,660,3),MINT)
	var cover := TextureRect.new()
	cover.texture = load("res://assets/title-cover.webp")
	cover.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	cover.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	cover.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(cover)
	cover.position = Vector2(30,248)
	cover.size = Vector2(660,419)
	_fill(Rect2(30,667,660,6),ORANGE)
	_label("THROW BOOTS. CLEAR THE DEAD.",Rect2(30,689,660,40),33,CREAM)
	_label("BEST WAVE   %02d     /     TOTAL KOs   %d" % [best,kos], Rect2(30,741,660,38),23,MINT)
	_label("DIFFICULTY",Rect2(30,793,660,30),21,CREAM)
	for i in range(Rules.DIFFICULTIES.size()):
		var b := _button(Rules.DIFFICULTIES[i], Rect2(30+i*167,833,159,66),DARK,CREAM,_pick_difficulty.bind(i))
		b.add_theme_font_size_override("font_size",23)
		b.add_theme_color_override("font_pressed_color",DARK)
		var selected := StyleBoxFlat.new()
		selected.bg_color = MINT
		selected.set_corner_radius_all(7)
		b.add_theme_stylebox_override("pressed", selected)
		b.toggle_mode = true
		difficulty_buttons.append(b)
	difficulty_line = _label("",Rect2(30,910,660,30),20,MINT)
	_apply_difficulty()
	_button("CLOCK IN   →", Rect2(30,958,660,83),ORANGE,DARK,start.emit)
	_button("HOW TO PLAY", Rect2(30,1055,660,71),DARK,CREAM,help.emit)
	_fill(Rect2(30,1150,660,2),MINT.darkened(.3))
	_label("OFFLINE ARCADE SURVIVAL  /  V0.4",Rect2(30,1170,660,39),21,MINT)

func _pick_difficulty(index: int) -> void:
	difficulty = index
	_apply_difficulty()
	difficulty_changed.emit(index)

func _apply_difficulty() -> void:
	for i in range(difficulty_buttons.size()):
		difficulty_buttons[i].set_pressed_no_signal(i == difficulty)
	difficulty_line.text = HINTS[difficulty]

func _fill(rect: Rect2,color: Color) -> void:
	var bar := ColorRect.new()
	bar.color = color
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bar)
	bar.position = rect.position
	bar.size = rect.size

func _label(content: String,rect: Rect2,sz: int,color: Color) -> Label:
	var label := Label.new()
	label.text = content
	label.add_theme_font_size_override("font_size",sz)
	label.add_theme_color_override("font_color",color)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(label)
	label.position = rect.position
	label.size = rect.size
	return label

func _button(content: String,rect: Rect2,bg: Color,fg: Color,cb: Callable) -> Button:
	var button := Button.new()
	button.text = content
	button.add_theme_font_size_override("font_size",30)
	button.add_theme_color_override("font_color",fg)
	button.add_theme_color_override("font_hover_color",fg)
	button.add_theme_color_override("font_pressed_color",fg)
	for state in ["normal","hover","pressed"]:
		var box := StyleBoxFlat.new()
		box.bg_color = bg.lightened(0.12) if state == "hover" else (bg.darkened(.13) if state == "pressed" else bg)
		box.border_color = MINT
		box.set_border_width_all(2)
		box.set_corner_radius_all(7)
		button.add_theme_stylebox_override(state,box)
	button.pressed.connect(cb)
	add_child(button)
	button.position = rect.position
	button.size = rect.size
	return button
