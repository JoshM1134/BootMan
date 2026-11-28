extends Control

signal purchase_requested
signal closed

const Rules := preload("res://gameplay.gd")
const GUN := preload("res://assets/td/launcher.svg")
const BACK := Color("#102227")
const GOLD := Color("#ffd080")
const CREAM := Color("#fff2d3")
const MINT := Color("#b8d8c9")
const MUTED := Color("#7da290")
const LEVEL_NAMES := ["FIELD ISSUE","RAPID FEED","DOUBLE PUNCH"]
const ROW_NAMES := ["Damage per boot","Time between shots","Range","Targets per shot"]
var title: Label
var cash: Label
var description: Label
var purchase: Button
var rows: Array[Label] = []
var level := 1

func _ready() -> void:
	size = Vector2(720,1280)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_label("FARMHOUSE DEFENSE   /   WORKSHOP",Rect2(60,265,600,42),21,MINT)
	title = _label("",Rect2(60,315,600,64),42,CREAM)
	cash = _label("",Rect2(59,383,602,46),25,GOLD)
	_label("CURRENT    →    NEXT",Rect2(267,577,395,43),19,MUTED)
	for i in range(ROW_NAMES.size()):
		_label(ROW_NAMES[i],Rect2(76,629+i*61,280,50),23,CREAM).horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		rows.append(_label("",Rect2(361,629+i*61,258,50),26,GOLD))
	description = _label("",Rect2(60,882,600,55),24,MINT)
	purchase = _button("",Rect2(61,945,598,82),func(): purchase_requested.emit(),true)
	_button("BACK TO THE WAVE",Rect2(61,1041,598,74),func(): closed.emit())

func _label(words: String, rect: Rect2, font_size: int, tint: Color) -> Label:
	var label := Label.new()
	label.text = words
	label.position = rect.position
	label.size = rect.size
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_color_override("font_color",tint)
	label.add_theme_font_size_override("font_size",font_size)
	add_child(label)
	return label

func _style(fill: Color, edge: Color, radius: int = 13) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = edge
	style.set_border_width_all(2)
	style.set_corner_radius_all(radius)
	return style

func _button(words: String, rect: Rect2, action: Callable, accent: bool = false) -> Button:
	var b := Button.new()
	b.text = words
	b.position = rect.position
	b.size = rect.size
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size",24)
	b.add_theme_color_override("font_color",CREAM)
	b.add_theme_color_override("font_disabled_color",MINT)
	b.add_theme_stylebox_override("normal",_style(Color("#62412a") if accent else Color("#234443"),GOLD if accent else MUTED))
	b.add_theme_stylebox_override("hover",_style(Color("#795032") if accent else Color("#315451"),GOLD))
	b.add_theme_stylebox_override("pressed",_style(Color("#8d5b31"),CREAM))
	b.add_theme_stylebox_override("disabled",_style(Color("#203538"),Color("#496765")))
	b.pressed.connect(action)
	add_child(b)
	return b

func _values(spec: Dictionary) -> Array[String]:
	return [str(spec.damage),"%.2fs" % float(spec.reload),str(int(spec.range)),str(int(spec.pierce)+1)]

func display(pad: int, current_level: int, coins: int) -> void:
	level = current_level
	title.text = "BOOT LAUNCHER %02d" % (pad+1)
	cash.text = "LV %d  •  %s       CASH $%d" % [level,LEVEL_NAMES[level-1],coins]
	var capped := level >= Rules.LAUNCHER_LEVELS.size()
	var current := _values(Rules.LAUNCHER_LEVELS[level-1])
	var next := _values(Rules.LAUNCHER_LEVELS[level] if not capped else Rules.LAUNCHER_LEVELS[level-1])
	for i in range(rows.size()):
		rows[i].text = current[i] if capped else "%s  →  %s" % [current[i],next[i]]
	var price := 0 if capped else int(Rules.LAUNCHER_LEVELS[level].price)
	if capped:
		description.text = "Fully upgraded. Boots pierce one zombie."
		purchase.text = "MAX LEVEL"
	elif coins < price:
		description.text = "Earn $%d more to upgrade." % (price-coins)
		purchase.text = "UPGRADE TO LV %d   /   $%d" % [level+1,price]
	else:
		description.text = "Harder hits, quicker reload, longer reach." if level == 1 else "Boots can hit a second zombie."
		purchase.text = "UPGRADE TO LV %d   /   $%d" % [level+1,price]
	purchase.disabled = capped or coins < price
	queue_redraw()

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO,size),Color(0.025,0.06,0.07,0.88))
	draw_style_box(_style(BACK,Color("#8d7046"),24),Rect2(38,227,644,913))
	draw_rect(Rect2(63,245,594,6),GOLD)
	for i in range(15):
		var x := 63.0+40*i
		draw_colored_polygon(PackedVector2Array([Vector2(x,245),Vector2(x+12,245),Vector2(x+6,251),Vector2(x-6,251)]),BACK)
	var p := Vector2(360,494)
	draw_circle(p,58,Color("#244446"),true,-1,true)
	draw_arc(p,59,0,TAU,44,GOLD,2.3,true)
	draw_texture_rect(GUN,Rect2(p-Vector2(44,44),Vector2(88,88)),false)
	for i in range(3):
		draw_circle(Vector2(336+i*24,568),5,GOLD if i < level else Color("#526868"),true,-1,true)
	for i in range(4):
		draw_style_box(_style(Color("#1c383b"),Color("#3a5655"),8),Rect2(63,629+i*61,594,50))
