extends RefCounted
## 2D Boot Man: original vector footwear cast and light-weight per-tier FX.
const ICONS := [preload("res://assets/boots/steel.svg"),preload("res://assets/boots/spiked.svg"),preload("res://assets/boots/fire.svg"),preload("res://assets/boots/lightning.svg")]
const EDGE := [Color("#adc5ce"),Color("#caabb6"),Color("#ff8b32"),Color("#6bddff")]
const LIGHT := [Color("#eefcfa"),Color("#ffd2ae"),Color("#ffed84"),Color("#d8ffff")]
const INK := Color("#14282c")

static func _fade(color: Color, alpha: float) -> Color:
	return Color(color,clampf(alpha,0.0,1.0))

static func _bolt(c: Node2D, start: Vector2, finish: Vector2, seed_value: float, alpha: float, extent := 1.0) -> void:
	var difference := finish-start
	if difference.length_squared() < 0.01:
		return
	var side := difference.normalized().orthogonal()
	var amp := clampf(difference.length()*0.12,2.0,16.0) * extent
	var p := PackedVector2Array()
	for i in range(7):
		var t := float(i)/6.0
		var jolt := (0.42 + absf(sin(seed_value+float(i)*5.15))*0.58) * (-1.0 if i%2 else 1.0)
		p.append(start + difference*t + side*(amp*jolt if i>0 and i<6 else 0.0))
	c.draw_polyline(p,_fade(EDGE[3],0.42*alpha),6,true)
	c.draw_polyline(p,_fade(LIGHT[3],alpha),2.1,true)

static func _spark(c:Node2D,pos:Vector2,extent:float,color:Color) -> void:
	c.draw_colored_polygon(PackedVector2Array([pos+Vector2(-extent,0),pos+Vector2(0,-extent*0.28),pos+Vector2(extent,0),pos+Vector2(0,extent*0.28)]),color)
	c.draw_line(pos-Vector2(0,extent*0.8),pos+Vector2(0,extent*0.8),color,1.25,true)

static func draw_icon(c:Node2D, tier:int, center:Vector2, size:float, clock:float = 0.0) -> void:
	var i := clampi(tier,0,3)
	var dimensions := Vector2(size,size*160.0/192.0)
	c.draw_texture_rect(ICONS[i],Rect2(center-dimensions/2.0,dimensions),false)
	if i==0 and fmod(clock,2.1)<0.27:
		_spark(c,center+Vector2(size*0.225,size*0.127),size*0.068,LIGHT[0])
	elif i==3 and sin(clock*6.0)>0.75:
		_spark(c,center+Vector2(size*0.246,size*0.145),size*0.052,LIGHT[3])

static func draw_flight(c:Node2D, b:Dictionary, clock:float) -> void:
	var tier := clampi(int(b.get("tier",0)),0,3)
	var pos:Vector2 = b.get("pos",Vector2.ZERO)
	var v:Vector2 = b.get("vel",Vector2.RIGHT)
	var dir := v.normalized()
	if dir.is_zero_approx(): dir=Vector2.RIGHT
	var side := dir.orthogonal()
	var phase := clock*16.0+float(b.get("id",0))
	match tier:
		0: # air shear and glint
			for i in range(3):
				var track := pos+side*(i-1)*4.5
				c.draw_line(track-dir*(27+i*4),track-dir*(10+i*2),_fade(EDGE[0],0.48-i*0.1),2.0,true)
		1: # razor streaks off the teeth
			for i in range(3):
				var track := pos+side*(i-1)*7.0
				var tail := track-dir*(28+float(i)*7)
				c.draw_colored_polygon(PackedVector2Array([track-dir*8,tail,tail+side*2.2]),_fade(EDGE[1],0.80-float(i)*0.11))
		2: # animated, tapered furnace plume in travel space, not spin space
			var tail := pos-dir*(43+sin(phase)*6)
			c.draw_colored_polygon(PackedVector2Array([pos+side*11,pos-dir*15+side*8,tail+side*6,pos-dir*29,tail-dir*13,pos-dir*21-side*8,pos-side*12]),_fade(Color("#eb4a26"),0.91))
			c.draw_colored_polygon(PackedVector2Array([pos+side*7,pos-dir*14+side*5,tail+dir*4,pos-dir*23-side*2,pos-side*7]),_fade(LIGHT[2],0.95))
			for i in range(3):
				var t := fposmod(clock*2.25+float(i)/3.0,1.0)
				c.draw_circle(pos-dir*(26+t*37)+side*sin(phase*0.38+i*5.0)*(4+t*6),3.2-t*2.2,_fade(EDGE[2],1.0-t))
		3: # separate arcs flicker in quantized branches behind the boot
			var beat := floorf(clock*14.0)
			_bolt(c,pos-dir*48+side*sin(beat)*5,pos-dir*8,beat,0.93)
			_bolt(c,pos-dir*37-side*10,pos-dir*20,beat+4.1,0.55)
	var rot := float(b.get("rotation",0))
	var width := [52.0,59.0,57.0,57.0][tier] as float
	c.draw_set_transform(pos,rot)
	draw_icon(c,tier,Vector2.ZERO,width,clock)
	c.draw_set_transform(Vector2.ZERO)

static func draw_fx(c:Node2D,e:Dictionary,clock:float) -> void:
	var tier := clampi(int(e.get("tier",0)),0,3)
	var pos:Vector2 = e.get("pos",Vector2.ZERO)
	var age := float(e.get("age",0.0))
	var t := clampf(age/maxf(0.01,float(e.get("life",0.3))),0,1)
	var alpha := 1.0-t
	if alpha <= 0.001: return
	var kind := str(e.get("kind","hit"))
	var seed_value := pos.x*0.041+pos.y*0.137
	if kind=="link":
		var target:Vector2 = e.get("end",pos)
		_bolt(c,pos,target,seed_value+floorf(clock*19),alpha)
		_spark(c,target,8.0*alpha,LIGHT[3])
		return
	if kind=="throw":
		match tier:
			0: c.draw_arc(pos,7.0+t*20.0,-1.35+t,0.78+t,10,_fade(LIGHT[0],alpha*0.8),2.5,true)
			1:
				for i in range(2):
					c.draw_arc(pos,7.0+t*(18+i*10),-2.6+t+i,0.1+t+i,10,_fade(EDGE[1],alpha),2,true)
			2:
				c.draw_circle(pos,4.0+alpha*9.0,_fade(EDGE[2],alpha*0.45))
				for i in range(4):
					var pt := pos+Vector2.from_angle(i*TAU/4.0+seed_value)*(5+t*20)+Vector2.UP*t*9
					c.draw_circle(pt,2.0+alpha*2.5,_fade(LIGHT[2],alpha))
			3:
				for i in range(3):
					var angle := seed_value+i*TAU/3.0
					_bolt(c,pos+Vector2.from_angle(angle+0.6)*5,pos+Vector2.from_angle(angle)*(9+t*17),seed_value+i,alpha,0.65)
		return
	match tier:
		0:
			c.draw_arc(pos,6.0+t*26,-2.8,2.7,20,_fade(EDGE[0],alpha*0.7),1.8,true)
			for i in range(6):
				var radial := Vector2.from_angle(seed_value+i*TAU/6)
				var tip := pos+radial*(6+t*(29+i%2*8))
				c.draw_line(tip-radial*(6+alpha*3),tip,_fade(LIGHT[0],alpha),2,true)
			_spark(c,pos,11*alpha,LIGHT[0])
		1:
			for i in range(7):
				var radial := Vector2.from_angle(seed_value+i*TAU/7.0)
				var tip := pos+radial*(8+t*(35+i%3*4))
				var normal := radial.orthogonal()*2.5*alpha
				c.draw_colored_polygon(PackedVector2Array([tip+radial*5,tip-radial*6+normal,tip-radial*4-normal]),_fade(LIGHT[1],alpha))
		2:
			var radius := 10.0+t*45
			c.draw_circle(pos,radius,_fade(Color("#e85323"),0.24*alpha))
			c.draw_arc(pos,radius,0,TAU,34,_fade(EDGE[2],alpha*0.95),1.0+3.0*alpha,true)
			for i in range(8):
				var radial := Vector2.from_angle(seed_value+i*TAU/8)
				var pt := pos+radial*(radius*0.82)+Vector2.UP*t*5
				c.draw_circle(pt,1.0+alpha*5,_fade(EDGE[2],alpha))
				c.draw_circle(pt+Vector2.UP*2.0,1.0+alpha*2.5,_fade(LIGHT[2],alpha))
		3:
			for i in range(5):
				var radial := Vector2.from_angle(seed_value+i*TAU/5)
				_bolt(c,pos+radial*3.0,pos+radial*(12+t*(28+i%2*8)),seed_value+floorf(clock*20)+i,alpha,0.8)
			_spark(c,pos,10.0*alpha,LIGHT[3])
