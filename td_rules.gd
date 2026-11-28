extends RefCounted
## Deterministic tower-defense simulation. Positions are in 960 × 540 world units.
const COSTS := [65, 100, 85]
const WAVE_COUNT := 10
const MAX_LEVEL := 3
const MAX_CUSTOM_TOWERS := 6
const RANGES := [145.0, 122.0, 154.0]
const RELOADS := [0.67, 1.16, 0.62]
const DAMAGES := [29.0, 29.0, 14.0]
const MODES := [0.84, 1.0, 1.23, 1.48]
const BASE_SPEED := [65.0, 100.0, 44.0]
const BASE_HEALTH := [43.0, 31.0, 118.0]
const REWARDS := [10, 12, 20]
const IMPACT := [1, 1, 3]
const STEP := 0.035

var route: PackedVector2Array
var pads: PackedVector2Array
var towers: Array[Dictionary] = []
var enemies: Array[Dictionary] = []
var effects: Array[Dictionary] = []
var scrap := 0
var hp := 0.0
var max_hp := 0.0
var wave := 0
var active := false
var result := ""
var notice := ""
var _difficulty := 1
var _built_custom := 0
var _queued := 0
var _spawn_index := 0
var _spawn_wait := 0.0
var _segment_ends := PackedFloat32Array()
var _path_length := 0.0

func setup(map_index: int, difficulty: int) -> void:
	_difficulty = clampi(difficulty, 0, MODES.size() - 1)
	_built_custom = 0
	if map_index == 1:
		route = PackedVector2Array([Vector2(-35,376), Vector2(166,376), Vector2(166,204),
			Vector2(351,204), Vector2(351,408), Vector2(556,408), Vector2(556,139),
			Vector2(714,139), Vector2(714,365), Vector2(846,365)])
		pads = PackedVector2Array([Vector2(92,298), Vector2(226,308), Vector2(270,129),
			Vector2(289,351), Vector2(425,343), Vector2(484,258), Vector2(480,472),
			Vector2(630,234), Vector2(654,320), Vector2(779,285)])
	else:
		route = PackedVector2Array([Vector2(-35,135), Vector2(178,135), Vector2(178,322),
			Vector2(410,322), Vector2(410,166), Vector2(605,166), Vector2(605,365), Vector2(846,365)])
		pads = PackedVector2Array([Vector2(98,211), Vector2(241,208), Vector2(270,257),
			Vector2(261,389), Vector2(342,239), Vector2(482,243), Vector2(531,301),
			Vector2(667,228), Vector2(674,300), Vector2(741,430)])
	_segment_ends.clear()
	_path_length = 0.0
	for i in range(1, route.size()):
		_path_length += route[i - 1].distance_to(route[i])
		_segment_ends.append(_path_length)
	towers.clear()
	for _pad in pads:
		towers.append({})
	enemies.clear()
	effects.clear()
	scrap = [255, 225, 200, 185][_difficulty]
	max_hp = float([24, 20, 15, 12][_difficulty])
	hp = max_hp
	wave = 0
	active = false
	result = ""
	notice = "Build defenses, then start Wave 1."
	_queued = 0
	_spawn_index = 0
	_spawn_wait = 0.0

func start_wave() -> bool:
	if route.is_empty() or active or not result.is_empty() or wave >= WAVE_COUNT:
		return false
	wave += 1
	active = true
	_spawn_index = 0
	_queued = 5 + 2 * wave
	_spawn_wait = 0.28
	notice = "Wave %d inbound." % wave
	return true

func build(pad: int, kind: int) -> bool:
	if not result.is_empty() or pad < 0 or pad >= pads.size() or kind < 0 or kind >= COSTS.size():
		return false
	if not towers[pad].is_empty() or scrap < int(COSTS[kind]):
		return false
	scrap -= int(COSTS[kind])
	towers[pad] = {"kind":kind, "level":1, "cooldown":0.0}
	notice = "Defense placed."
	return true

func can_place_custom(pos: Vector2) -> bool:
	if not result.is_empty() or _built_custom >= MAX_CUSTOM_TOWERS or not Rect2(38,54,884,432).has_point(pos):
		return false
	if pos.distance_squared_to(route[-1]+Vector2(43,0)) < 77.0*77.0:
		return false
	for spot in pads:
		if pos.distance_squared_to(spot) < 56.0*56.0:
			return false
	for i in range(1,route.size()):
		var closest := Geometry2D.get_closest_point_to_segment(pos,route[i-1],route[i])
		if pos.distance_squared_to(closest) < 48.0*48.0:
			return false
	return true

func build_custom(pos: Vector2, kind: int) -> int:
	if kind < 0 or kind >= COSTS.size() or scrap < int(COSTS[kind]) or not can_place_custom(pos):
		return -1
	pads.append(pos)
	towers.append({})
	var index := pads.size()-1
	if build(index,kind):
		_built_custom += 1
		return index
	pads.remove_at(index)
	towers.remove_at(index)
	return -1

func upgrade(pad: int) -> bool:
	var cost := upgrade_cost(pad)
	if cost <= 0 or scrap < cost:
		return false
	scrap -= cost
	towers[pad].level += 1
	notice = "Defense upgraded to level %d." % int(towers[pad].level)
	return true

func upgrade_cost(pad: int) -> int:
	if not result.is_empty() or pad < 0 or pad >= towers.size() or towers[pad].is_empty():
		return 0
	var tower := towers[pad]
	if int(tower.level) >= MAX_LEVEL:
		return 0
	return int(COSTS[tower.kind]) + 20 * (int(tower.level) - 1)

func tick(delta: float) -> void:
	if not is_finite(delta) or delta <= 0:
		return
	# Substeps prevent fast enemies skipping engagements over uneven mobile frames.
	var remaining := minf(delta, 0.5)
	while remaining > 0.000001:
		var step := minf(remaining, STEP)
		_tick_step(step)
		remaining -= step

func _tick_step(dt: float) -> void:
	for i in range(effects.size() - 1, -1, -1):
		effects[i].life -= dt
		if effects[i].life <= 0.0:
			effects.remove_at(i)
	if not active:
		return
	_spawn_wait -= dt
	if _queued > 0 and _spawn_wait <= 0.0:
		_spawn_enemy()
		_queued -= 1
		_spawn_wait += maxf(0.43, 1.02 - 0.054 * wave)
	for e in enemies:
		e.slow = maxf(0.0, float(e.slow) - dt)
		e.distance += dt * float(e.speed) * (0.56 if float(e.slow) > 0.0 else 1.0)
		e.pos = _point_at(float(e.distance))
	for i in range(towers.size()):
		var t := towers[i]
		if t.is_empty():
			continue
		t.cooldown = maxf(0.0, float(t.cooldown) - dt)
		if float(t.cooldown) > 0.0:
			continue
		var kind: int = t.kind
		var level: int = t.level
		var target := _pick_target(pads[i], float(RANGES[kind]) + 11.0 * (level - 1), kind)
		if target.is_empty():
			continue
		t.cooldown = float(RELOADS[kind]) * pow(0.87, level - 1)
		_fire(pads[i], target, kind, level)
	for i in range(enemies.size() - 1, -1, -1):
		var e := enemies[i]
		if float(e.hp) <= 0.0:
			scrap += int(REWARDS[e.kind])
			enemies.remove_at(i)
		elif float(e.distance) >= _path_length:
			hp = maxf(0.0, hp - float(IMPACT[e.kind]))
			enemies.remove_at(i)
	if hp <= 0.0:
		result = "lost"
		notice = "The truck was overrun."
		active = false
	elif _queued == 0 and enemies.is_empty():
		active = false
		if wave == WAVE_COUNT:
			result = "won"
			notice = "The truck is safe. All waves cleared!"
		else:
			scrap += 27 + wave * 4
			notice = "Wave %d cleared. Spend scrap or start Wave %d." % [wave,wave+1]

func _spawn_enemy() -> void:
	var kind := 0
	var serial := _spawn_index
	if wave >= 4 and (serial + 2 * wave) % (5 if wave >= 8 else 8) == 0:
		kind = 2
	elif wave >= 2 and (serial + wave) % 3 == 0:
		kind = 1
	var health := float(BASE_HEALTH[kind]) * (1.0 + (wave - 1) * 0.209) * float(MODES[_difficulty])
	var run_speed := float(BASE_SPEED[kind]) * (1.0 + 0.025 * (wave - 1)) * float([0.94, 1.0, 1.08, 1.17][_difficulty])
	enemies.append({"pos":route[0],"kind":kind,"hp":health,"max_hp":health,
		"distance":0.0,"speed":run_speed,"slow":0.0})
	_spawn_index += 1

func _pick_target(origin: Vector2, radius: float, kind: int) -> Dictionary:
	var best: Dictionary = {}
	var best_priority := -INF
	var radius_sq := radius * radius
	for e in enemies:
		if float(e.hp) <= 0.0 or origin.distance_squared_to(e.pos) > radius_sq:
			continue
		var priority: float = float(e.distance)
		if kind == 2 and float(e.slow) <= 0.08:
			priority += 44.0
		if priority > best_priority:
			best = e
			best_priority = priority
	return best

func _fire(origin: Vector2, target: Dictionary, kind: int, level: int) -> void:
	var hit_point: Vector2 = target.pos
	var damage := float(DAMAGES[kind]) * (1.0 + 0.59 * (level - 1))
	effects.append({"from":origin,"to":hit_point,"kind":kind,"life":0.25})
	target.hp -= damage
	match kind:
		1:
			var splash_radius := 61.0 + 7.0 * (level - 1)
			var splash_sq := splash_radius * splash_radius
			for e in enemies:
				var distance_squared: float = hit_point.distance_squared_to(e.pos)
				if not is_same(e, target) and distance_squared <= splash_sq and float(e.hp) > 0.0:
					e.hp -= damage * (0.45 + 0.36 * (1.0 - sqrt(distance_squared) / splash_radius))
		2:
			target.slow = maxf(float(target.slow), 1.28 + 0.37 * (level - 1))

func _point_at(distance: float) -> Vector2:
	var segment := 0
	while segment < _segment_ends.size() - 1 and distance > _segment_ends[segment]:
		segment += 1
	var prev := 0.0 if segment == 0 else float(_segment_ends[segment-1])
	var lerp_weight := clampf((distance - prev) / (float(_segment_ends[segment]) - prev), 0.0, 1.0)
	return route[segment].lerp(route[segment+1], lerp_weight)
