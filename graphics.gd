class_name BootGraphics
extends Node2D
## Original vector artwork. All coordinates use the game's 720 × 1280 design space.
var game: Node
var clock := 0.0
var town := false
const INK := Color('#101f28')
const TEAL := Color('#18363b')
const LIME := Color('#c6e65b')
const ORANGE := Color('#f19a48')
const YARD := preload("res://assets/fallback/loading-yard.svg")
const WALKER := preload("res://assets/fallback/walker.png")
const BRUTE := preload("res://assets/fallback/brute.png")
const NEW_ZOMBIES := {
	"runner": preload("res://assets/zombies/runner.svg"),
	"tank": preload("res://assets/zombies/tank.svg"),
	"spitter": preload("res://assets/zombies/spitter.svg"),
	"scarecrow": preload("res://assets/farm/zombie_scarecrow.svg"),
	"miner": preload("res://assets/farm/zombie_miner.svg"),
	"roadhog": preload("res://assets/farm/zombie_roadhog.svg"),
	"blight": preload("res://assets/farm/zombie_blight.svg"),
}
const SHIELD_BOOTS := [
	preload("res://assets/shields/shield_basic.svg"),
	preload("res://assets/shields/shield_reinforced.svg"),
	preload("res://assets/shields/shield_aegis.svg"),
]
const SHIELD_COLORS := [Color("#c7ec9c"), Color("#8edbff"), Color("#f9d374")]
const BootArt := preload("res://boot_art.gd")
const FIELD_LAUNCHER := preload("res://assets/td/launcher.svg")
const CHEVY := preload("res://assets/td/truck.svg")
const TD_GARAGE := preload("res://assets/td/garage.svg")
const MapArt := preload("res://map_art.gd")
const FarmRules := preload("res://gameplay.gd")
const HOUSE := preload("res://assets/farm/farmhouse.svg")
const HOUSE_DAMAGED := preload("res://assets/farm/farmhouse_damaged.svg")

func _process(delta: float) -> void:
	clock += delta
	queue_redraw()

func _draw() -> void:
	if town:
		MapArt.draw_map(self,4,clock)
		var garage := Vector2(146,1000)
		draw_circle(garage, 69, Color(1.0,0.53,0.24,0.12), true, -1.0, true)
		draw_arc(garage, 68, 0, TAU, 48, Color("#efae64"), 2, true)
		draw_texture_rect(TD_GARAGE, Rect2(garage - Vector2(74,92), Vector2(148,115)),false)
		draw_style_box(_box(INK,7), Rect2(garage + Vector2(-96,36), Vector2(192,29)))
		draw_string(ThemeDB.fallback_font, garage + Vector2(-90,57), "TOWER DEFENSE", HORIZONTAL_ALIGNMENT_CENTER, 180, 17, Color("#ffe2a2"))
		_hero(game.player_pos,game.move_input)
		_shield(game.player_pos)
		return
	var index: int = game.map_index if is_instance_valid(game) else 0
	if index == 0:
		_arena()
	else:
		MapArt.draw_map(self,index,clock)
	_farmhouse()
	if not is_instance_valid(game):
		_hero(Vector2(360, 680), Vector2.ZERO)
		return
	_field_defenses()
	var entities: Array = []
	for z in game.zombies:
		entities.append({"p": z.get("pos", Vector2.ZERO), "z": z})
	entities.append({"p": game.player_pos, "hero": true})
	entities.sort_custom(func(a, b): return a.p.y < b.p.y)
	for e in entities:
		if e.get("hero", false):
			if float(game.chevy_seconds) > 0:
				_draw_chevy(e.p)
			else:
				_hero(e.p,game.move_input)
				_shield(e.p)
		else:
			_zombie(e.p, e.z)
	for shot in game.spit:
		var p: Vector2 = shot.pos
		draw_line(p - Vector2(shot.vel).normalized() * 20.0,p,Color("#abe75c"),5.0,true)
		draw_circle(p,11.0,Color("#9cce4f"),true,-1.0,true)
		draw_circle(p + Vector2(-2,-2),5.0,Color("#f1ffaf"),true,-1.0,true)
	for b in game.boots:
		BootArt.draw_flight(self,b,clock)
	for effect in game.effects:
		if String(effect.kind).begins_with("chevy_"):
			_draw_chevy_fx(effect)
		elif effect.kind == "fence_hit" or effect.kind == "launcher_built":
			_draw_field_fx(effect)
		else:
			BootArt.draw_fx(self,effect,clock)

func _field_defenses() -> void:
	for section in range(3):
		var x := FarmRules.FENCE_X + section*FarmRules.FENCE_SECTION_WIDTH
		var width := FarmRules.FENCE_SECTION_WIDTH-6.0
		var y := FarmRules.FENCE_Y
		var hp_left := clampf(float(game.fence_health[section])/FarmRules.FENCE_HP,0.0,1.0)
		var beam := Color("#b38952") if hp_left > 0.45 else Color("#936441")
		var post_count := 8
		var broken := hp_left <= 0.0
		if not broken:
			draw_line(Vector2(x,y+9), Vector2(x+width,y+9),Color(0,0,0,0.55),14,true)
			draw_line(Vector2(x,y-5), Vector2(x+width,y-5),INK,10,true)
			draw_line(Vector2(x,y-5), Vector2(x+width,y-5),beam,5,true)
		for post in range(post_count+1):
			var px := x+width*post/post_count
			var p := Vector2(px,y)
			if broken and post > 0 and post < post_count:
				if post % 2 == 0:
					draw_line(p+Vector2(-7,-5),p+Vector2(8,5),beam,4,true)
				continue
			draw_line(p-Vector2(0,14),p+Vector2(0,12),INK,9,true)
			draw_line(p-Vector2(0,12),p+Vector2(0,10),beam,5,true)
		var bar := Vector2(x+width*0.5-33,y+24)
		draw_line(bar,bar+Vector2(66,0),INK,7,true)
		if not broken:
			draw_line(bar,bar+Vector2(66*hp_left,0),Color("#d0e28c") if hp_left > 0.45 else Color("#f1a257"),4,true)
	for pad in range(FarmRules.LAUNCHER_PADS.size()):
		var pos: Vector2 = FarmRules.LAUNCHER_PADS[pad]
		var built := bool(game.launchers[pad])
		var near: bool = game.player_pos.distance_squared_to(pos) <= FarmRules.LAUNCHER_REACH*FarmRules.LAUNCHER_REACH
		var accent := Color("#ffcf8a") if near else Color("#9bbf9e")
		draw_circle(pos,31,Color("#152f32"),true,-1,true)
		draw_arc(pos,30,0,TAU,32,accent,3,true)
		if built:
			var turret_offset := sin(clock*15)*3.0 if float(game.launcher_reload[pad]) > FarmRules.LAUNCHER_RELOAD-0.13 else 0.0
			var lvl := int(game.launcher_levels[pad])
			draw_texture_rect(FIELD_LAUNCHER,Rect2(pos+Vector2(-35,-36+turret_offset),Vector2(70,70)),false,Color("#ffe3a2") if lvl >= 3 else Color.WHITE)
			for pip in range(lvl):
				draw_circle(pos+Vector2(11*(pip-(lvl-1)*0.5),39),3.5,Color("#ffe0a1"),true,-1,true)
		else:
			draw_line(pos-Vector2(10,0),pos+Vector2(10,0),accent,4,true)
			draw_line(pos-Vector2(0,10),pos+Vector2(0,10),accent,4,true)
			draw_string(ThemeDB.fallback_font,pos+Vector2(-29,57),"$%d" % FarmRules.LAUNCHER_COST,HORIZONTAL_ALIGNMENT_CENTER,58,17,accent)

func _draw_field_fx(e: Dictionary) -> void:
	var p: Vector2 = e.pos
	var t := clampf(float(e.age)/float(e.life),0.0,1.0)
	var tint := Color(1.0,0.75,0.42,1.0-t)
	if e.kind == "launcher_built":
		draw_arc(p,18+33*t,0,TAU,36,tint,3,true)
	for i in range(5):
		var v := Vector2.from_angle((i*TAU/5.0)-PI/5.0)
		draw_line(p+v*12*t,p+v*(6+22*t),tint,3,true)

func _draw_chevy(pos: Vector2) -> void:
	var heading := float(game.chevy_bearing)
	draw_set_transform(pos,heading-PI)
	draw_style_box(_box(Color(0,0,0,0.45),18), Rect2(-67,-23,132,61))
	draw_colored_polygon(PackedVector2Array([Vector2(-52,-19),Vector2(-105,-31),Vector2(-105,1),Vector2(-52,-6)]),Color(1,0.8,0.3,0.21))
	draw_colored_polygon(PackedVector2Array([Vector2(-52,7),Vector2(-105,1),Vector2(-105,33),Vector2(-52,19)]),Color(1,0.8,0.3,0.21))
	draw_texture_rect(CHEVY,Rect2(-66,-36,132,72),false)
	draw_set_transform(Vector2.ZERO)
	var fraction := clampf(float(game.chevy_seconds)/10.0,0.0,1.0)
	draw_line(pos+Vector2(-32,-63),pos+Vector2(32,-63),INK,8,true)
	draw_line(pos+Vector2(-32,-63),pos+Vector2(-32+64*fraction,-63),Color("#ffbf60"),5,true)

func _draw_chevy_fx(e: Dictionary) -> void:
	var progress := clampf(float(e.age)/float(e.life),0.0,1.0)
	var p: Vector2 = e.pos
	if e.kind == "chevy_dust":
		draw_circle(p+Vector2(0,-progress*10),6+progress*19,Color(0.85,0.67,0.43,(1.0-progress)*0.32),true,-1,true)
		return
	var direction: Vector2 = e.end
	draw_arc(p,12+progress*40,0,TAU,28,Color(1.0,0.77,0.36,1.0-progress),2.8,true)
	for i in range(6):
		var spread := direction.rotated(0.69*i-1.7)
		var ray := p+spread*(progress*52.0+10.0)
		draw_line(ray,ray+spread*11,Color(1.0,0.76,0.41,1.0-progress),3.1,true)

func _poly(points: Array, color: Color) -> void:
	draw_colored_polygon(PackedVector2Array(points), color)

func _arena() -> void:
	draw_texture(YARD, Vector2.ZERO)
	for p in [Vector2(38,183),Vector2(682,183),Vector2(38,1101),Vector2(682,1101)]:
		var strength := 0.18 + 0.08 * sin(clock * 4.1 + p.x)
		draw_circle(p,23,Color(1.0,0.52,0.25,strength*0.35))
		draw_circle(p,12,Color(1.0,0.52,0.25,strength))
		draw_circle(p,4,Color("#ffc577"))

func _farmhouse() -> void:
	var center := FarmRules.HOUSE_CENTER
	var ratio := clampf(float(game.house_hp) / float(game.house_max_hp),0.0,1.0) if is_instance_valid(game) else 1.0
	var flash := float(game.house_hit_flash) if is_instance_valid(game) else 0.0
	# A gravel yard and a wide approach make the objective consistent across districts.
	_poly([Vector2(24,1074),Vector2(180,1024),Vector2(237,993),Vector2(483,993),Vector2(540,1024),Vector2(696,1074),Vector2(696,1164),Vector2(24,1164)],Color("#273b34"))
	_poly([Vector2(184,1069),Vector2(264,998),Vector2(456,998),Vector2(536,1069),Vector2(536,1167),Vector2(184,1167)],Color("#5e5744"))
	draw_line(Vector2(20,1074),Vector2(180,1024),Color("#80735a"),3.0,true)
	draw_line(Vector2(700,1074),Vector2(540,1024),Color("#80735a"),3.0,true)
	for dir in [-1,1]:
		draw_line(Vector2(360+dir*176,1070),Vector2(360+dir*325,1111),Color("#9d865a"),5.0,true)
		for i in range(4):
			var fence := Vector2(360+dir*(177+i*43),1070+i*12)
			draw_line(fence+Vector2(0,-8),fence+Vector2(0,11),Color("#d0ae72"),6.0,true)
	for i in range(3):
		var p := Vector2(196.0+164.0*i,170.0)
		var fade := 0.25 + 0.12 * sin(clock*2.8+i*0.25)
		draw_polyline(PackedVector2Array([p+Vector2(-13,-4),p+Vector2(0,8),p+Vector2(13,-4)]),Color(0.97,0.57,0.28,fade),4.0,true)
	var house := HOUSE_DAMAGED if ratio <= 0.48 else HOUSE
	var shift := sin(clock*77.0) * flash * 9.0
	draw_texture_rect(house,Rect2(center+Vector2(-166+shift,-86),Vector2(332,207.5)),false,
		Color.WHITE.lerp(Color("#ff936e"),flash * 1.85))
	if ratio <= 0.48:
		for i in range(3):
			var f := fposmod(clock*0.72+i*0.333,1.0)
			draw_circle(center+Vector2(69.0+sin(f*TAU)*7.0,-55.0-f*36.0),5.0+f*6.0,Color(0.53,0.47,0.43,(1.0-f)*0.38),true,-1.0,true)
	draw_style_box(_box(INK,7),Rect2(268,1165,184,34))
	draw_string(ThemeDB.fallback_font,Vector2(274,1188),"OLD FARMHOUSE",HORIZONTAL_ALIGNMENT_CENTER,172,17,Color("#f0d6a0"))

func _hero(p: Vector2, _velocity: Vector2) -> void:
	var bob := sin(clock * 12) * 3.2 * minf(_velocity.length(), 1.0)
	draw_set_transform(p)
	_ellipse(Vector2(0,12),Vector2(29,13),Color(0,0,0,0.28))
	# Massive work boots, cuffed denim, padded orange jacket.
	draw_style_box(_box(INK,8),Rect2(-23,1+bob,19,26))
	draw_style_box(_box(INK,8),Rect2(4,1-bob,19,26))
	draw_rect(Rect2(-20,6+bob,13,17),Color('#bc7841'))
	draw_rect(Rect2(7,6-bob,13,17),Color('#bc7841'))
	draw_line(Vector2(-20,24+bob),Vector2(-5,24+bob),Color('#e6b96e'),3)
	draw_line(Vector2(5,24-bob),Vector2(21,24-bob),Color('#e6b96e'),3)
	draw_style_box(_box(INK,13),Rect2(-30,-38+bob,60,52))
	draw_style_box(_box(ORANGE,10),Rect2(-25,-34+bob,50,41))
	draw_rect(Rect2(-7,-30+bob,14,39),Color('#cf6d36'))
	draw_line(Vector2(0,-28+bob),Vector2(0,5+bob),Color('#ffe3a0'),2)
	var left_hand := Vector2(-30,-9+bob)
	var right_hand := Vector2(30,-9+bob)
	if is_instance_valid(game) and not town and float(game.hero_throw_timer) > 0.0:
		var progress := clampf(float(game.hero_throw_timer) / 0.23,0.0,1.0)
		var direction := Vector2.from_angle(float(game.hero_throw_angle))
		var arc := sin(progress * PI) * 26.0
		if direction.x < -0.12:
			left_hand += direction * arc
		else:
			right_hand += direction * arc
		draw_line(Vector2(-20,-17),left_hand,INK,14,true)
		draw_line(Vector2(20,-17),right_hand,INK,14,true)
		draw_line(Vector2(-20,-17),left_hand,ORANGE,9,true)
		draw_line(Vector2(20,-17),right_hand,ORANGE,9,true)
	for hand in [left_hand,right_hand]:
		draw_circle(hand,11,INK)
		draw_circle(hand + Vector2(0,-1),8,Color('#d3a073'))
	draw_circle(Vector2(0,-43+bob),22,INK)
	draw_circle(Vector2(0,-43+bob),18,Color('#e6b488'))
	_poly([Vector2(-16,-41+bob),Vector2(-10,-23+bob),Vector2(10,-23+bob),Vector2(17,-41+bob),Vector2(9,-35+bob),Vector2(-9,-35+bob)],Color('#644634'))
	draw_rect(Rect2(-16,-58+bob,32,10),Color('#344d50'))
	draw_arc(Vector2(0,-51+bob),18,PI,TAU,16,Color('#415d5c'),9)
	draw_line(Vector2(-10,-43+bob),Vector2(-4,-43+bob),INK,3)
	draw_line(Vector2(4,-43+bob),Vector2(10,-43+bob),INK,3)
	draw_set_transform(Vector2.ZERO)

func _shield(center: Vector2) -> void:
	var level := int(game.shield_level)
	if level <= 0:
		return
	var tint: Color = SHIELD_COLORS[level - 1]
	var left := int(game.shield_left)
	var flash := float(game.shield_flash)
	var maximum: int = game.SHIELD_COUNTS[level]
	var radius := 58.0 + float(level) * 3.0
	if left > 0 or flash > 0.0:
		draw_arc(center, radius, 0.0, TAU, 56, Color(tint, 0.19 + flash * 1.6), 2.0 + flash * 7.0, true)
	if flash > 0.0:
		draw_arc(center, radius + (0.28 - flash) * 70.0, 0.0, TAU, 56, Color(tint, flash * 2.5), 3.0, true)
	var tex: Texture2D = SHIELD_BOOTS[level - 1]
	for i in range(left):
		var angle := clock * (1.48 + level * 0.14) + TAU * float(i) / float(maximum)
		draw_set_transform(center + Vector2.from_angle(angle) * radius, angle + PI * 0.5)
		draw_texture_rect(tex,Rect2(-18,-18,36,36),false)
	draw_set_transform(Vector2.ZERO)

func _zombie(p: Vector2, z: Dictionary) -> void:
	var kind := str(z.get("kind", "walker"))
	var heavy := kind == "brute" or kind == "tank"
	var zoom := 1.34 if kind == "tank" else (1.25 if heavy else 1.0)
	var wobble := sin(clock * (15.0 if kind == "runner" else (4.5 if kind == "tank" else 8.5)) + float(z.get("id", 0))) * (0.17 if kind == "runner" else 0.10)
	if bool(z.get("at_house",false)):
		wobble += sin(clock*22.0+float(z.get("id",0))) * 0.14
	draw_set_transform(p,wobble,Vector2.ONE*zoom)
	_ellipse(Vector2(0,15),Vector2(25,11),Color(0.0,0.0,0.0,0.40))
	var skin := str(z.get("skin",kind))
	var tex: Texture2D = NEW_ZOMBIES.get(skin, BRUTE if heavy else WALKER)
	if kind == "spitter" and float(z.get("shot_wait", 1.0)) < 0.32:
		draw_circle(Vector2(1,-27),26.0,Color(0.69,0.93,0.24,0.30))
	var height := 106.0 if NEW_ZOMBIES.has(skin) else 92.0
	var width := tex.get_width() * height / tex.get_height()
	draw_texture_rect(tex,Rect2(-width * 0.5,-76 + absf(wobble) * 22.0,width,height),false,Color("#ffa77f") if float(z.get("hit_flash",0)) > 0 or float(z.get("burn",0.0)) > 0 else Color.WHITE)
	draw_set_transform(Vector2.ZERO)
	var hp := float(z.get("hp",1))
	var max_hp := float(z.get("max_hp",hp))
	if hp < max_hp and max_hp > 0:
		draw_rect(Rect2(p.x-20,p.y-91*zoom,40,6),INK)
		draw_rect(Rect2(p.x-19,p.y-91*zoom+1,38*clampf(hp/max_hp,0.0,1.0),4),ORANGE if heavy else LIME)

func _ellipse(center: Vector2, radius: Vector2, color: Color) -> void:
	var points := PackedVector2Array()
	for i in range(32):
		points.append(center + Vector2(cos(i*TAU/32)*radius.x,sin(i*TAU/32)*radius.y))
	draw_colored_polygon(points,color)

func _box(color: Color, radius: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(radius)
	return style
