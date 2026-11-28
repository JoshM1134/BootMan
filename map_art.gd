extends RefCounted
## Static artwork is one cached texture per arena; moving accents stay at the perimeter.
const COLD := preload("res://assets/maps/cold-storage.png")
const ROOF := preload("res://assets/maps/rooftop-relay.png")
const TOWN := preload("res://assets/maps/depot-town.png")
const POWER := preload("res://assets/maps/power-substation.png")

static func draw_map(canvas: Node2D, index: int, clock: float) -> void:
	match index:
		1:
			canvas.draw_texture(COLD, Vector2.ZERO)
			for i in range(16):
				var side_x := 19.0 if i % 2 == 0 else 659.0
				var drift := Vector2(side_x + fmod(i * 7.0 + sin(clock * 0.9 + i) * 5.0 + 8.0, 36.0), 155.0 + fmod(clock * (11.0 + i % 5) + 73.0 * i, 955.0))
				canvas.draw_circle(drift, 1.2 + float(i % 2), Color(0.73,0.89,0.9,0.54), true)
		2:
			canvas.draw_texture(ROOF, Vector2.ZERO)
			for p in [Vector2(83,1109),Vector2(630,1109)]:
				var glow := 0.35 + 0.48 * (0.5 + 0.5 * sin(clock * 2.8 + p.x))
				canvas.draw_circle(p, 9, Color(1.0,0.32,0.25,glow*0.16))
				canvas.draw_circle(p, 3, Color(1.0,0.45,0.33,glow))
			for i in range(3):
				var phase := fmod(clock * 0.42 + i / 3.0, 1.0)
				canvas.draw_arc(Vector2(630,1109), 6.0+phase*20.0, -2.4,-0.77, 10, Color(0.9,0.65,0.54,(1.0-phase)*0.48), 1.7, true)
		3:
			canvas.draw_texture(POWER, Vector2.ZERO)
			for i in range(4):
				var x := 10.0 if i % 2 == 0 else 708.0
				var y := 245.0 + floorf(i / 2.0) * 508.0
				var pulse := 0.5 + 0.5 * sin(clock*2.8+i*1.7)
				canvas.draw_circle(Vector2(x,y), 7.0, Color(0.9,0.9,0.4,0.10+pulse*0.12))
				canvas.draw_circle(Vector2(x,y), 2.5, Color(0.9,0.98,0.59,0.4+pulse*0.5))

		4:
			canvas.draw_texture(TOWN, Vector2.ZERO)
			for p in [Vector2(55,577),Vector2(667,577),Vector2(55,1047),Vector2(667,1047)]:
				var strength := 0.25 + 0.035 * sin(clock * 2.2 + p.y)
				canvas.draw_circle(p, 16, Color(1.0,0.77,0.43,strength*0.25))
				canvas.draw_circle(p, 8, Color(1.0,0.82,0.52,strength*0.46))
			for p in [Vector2(186,445),Vector2(530,445)]:
				var pulse := 0.5 + 0.5 * sin(clock * 2.0)
				canvas.draw_arc(p, 19.0+pulse*3.0, 0.0, TAU, 20, Color(0.91,0.91,0.67,0.18+0.13*pulse), 1.7, true)
