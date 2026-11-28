extends SceneTree
const Rules := preload("res://td_rules.gd")

func _initialize() -> void:
	var rule = Rules.new()
	assert(not rule.start_wave())
	for map_index in range(2):
		rule.setup(map_index,1)
		assert(rule.route.size() > 2 and rule.pads.size() == rule.towers.size())
		assert(rule.route[-1] == Vector2(846,365))
		for p in rule.pads:
			for j in range(1,rule.route.size()):
				assert(p.distance_to(Geometry2D.get_closest_point_to_segment(p,rule.route[j-1],rule.route[j])) >= 58.0)
		var first := 1
		var second := 4
		assert(not rule.build(-1,0) and not rule.build(100,1) and not rule.build(2,-1) and not rule.build(2,100))
		assert(rule.upgrade_cost(first) == 0)
		assert(rule.build(first,0))
		assert(not rule.build(first,0))
		assert(rule.build(second,1))
		assert(rule.start_wave())
		assert(not rule.start_wave())
		var purchased_while_active := false
		for w in range(1,Rules.WAVE_COUNT+1):
			if w > 1:
				assert(rule.start_wave())
			var elapsed := 0.0
			while rule.active and elapsed < 140.0:
				rule.tick(0.06)
				elapsed += 0.06
				if w == 1 and not purchased_while_active and rule.scrap >= Rules.COSTS[2]:
					purchased_while_active = rule.build(2,2)
				if w == 2 and rule.towers[first].level == 1 and rule.scrap >= rule.upgrade_cost(first):
					assert(rule.upgrade(first))
			print("map=%d wave=%d scrap=%d hp=%s %s" % [map_index,w,rule.scrap,rule.hp,rule.result])
			assert(elapsed < 140.0 and rule.result != "lost")
			if not rule.result.is_empty():
				assert(w == Rules.WAVE_COUNT)
				break
			match w:
				1:
					assert(purchased_while_active)
					assert(rule.build(6,0))
				2:
					assert(rule.towers[first].level >= 2 and rule.build(8,0))
				3:
					assert(rule.upgrade(second))
				_:
					for p in range(rule.pads.size()):
						if rule.towers[p].is_empty():
							rule.build(p,0)
						elif rule.upgrade_cost(p) > 0:
							rule.upgrade(p)
		assert(rule.result == "won" and rule.hp > 0 and not rule.start_wave() and not rule.upgrade(first))
		# If no defenses are placed, trucks lose rather than clearing indefinitely.
		rule.setup(map_index,2)
		assert(rule.scrap == 200 and rule.hp == 15.0 and rule.result.is_empty())
		for _w in range(3):
			if rule.result == "lost":
				break
			assert(rule.start_wave())
			for _tick in range(2050):
				if not rule.active:
					break
				rule.tick(0.06)
		assert(rule.result == "lost")
	rule.setup(0,3)
	assert(rule.hp == 12.0 and rule.scrap == 185)
	var p := Vector2(872,114)
	assert(rule.can_place_custom(p))
	assert(not rule.can_place_custom(rule.route[1]))
	assert(not rule.can_place_custom(rule.pads[0]))
	assert(not rule.can_place_custom(Vector2(889,365)))
	var pad_count: int = rule.pads.size()
	assert(rule.build_custom(p,1) == pad_count)
	assert(rule.pads.size() == pad_count+1 and rule.towers[-1].kind == 1 and rule.scrap == 85)
	assert(rule.build_custom(p,0) == -1)
	assert(rule.build_custom(Vector2(856,231),1) == -1 and rule.pads.size() == pad_count+1)
	print("PASS: reset, route clearance, costs, builds/upgrades midwave, two strategically won games, losses, terminal guards")
	quit()
