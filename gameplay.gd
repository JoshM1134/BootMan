class_name BootGameplay
extends Node2D

signal state_changed(data: Dictionary)
signal wave_cleared
signal run_ended

const ARENA := Rect2(32, 150, 656, 970)
const MAX_RATE_LEVEL := 9
const TIER_NAMES := ["STEEL TOE", "SPIKED TOE", "FIRE BOOT", "LIGHTNING BOOT"]
const TIER_COST := [0, 24, 52, 88]
const TIER_EFFECT := ["Heavy steel impact", "Pierces 2 zombies", "Splash damage + burn", "Chains to 2 more zombies"]
const MAP_NAMES := ["LOADING YARD", "COLD STORAGE", "ROOFTOP RELAY", "POWER SUBSTATION"]
const MAP_INTERVAL := 3
const HOUSE_CENTER := Vector2(360, 1074)
const HOUSE_APPROACH_Y := 986.0
const HERO_DEFENSE_START := Vector2(360, 774)
const HOUSE_MAX_BY_MODE := [240.0, 210.0, 185.0, 160.0]
const FENCE_Y := 849.0
const FENCE_HOLD_Y := 822.0
const FENCE_X := 58.0
const FENCE_SECTION_WIDTH := 201.0
const FENCE_HP := 70.0
const LAUNCHER_PADS := [Vector2(151,921),Vector2(360,916),Vector2(569,921)]
const LAUNCHER_REACH := 59.0
const LAUNCHER_COST := 14
const LAUNCHER_RANGE := 340.0
const LAUNCHER_RELOAD := 1.45
const LAUNCHER_LEVELS := [
	{"damage":37,"reload":LAUNCHER_RELOAD,"range":LAUNCHER_RANGE,"pierce":0,"price":LAUNCHER_COST},
	{"damage":54,"reload":1.10,"range":390.0,"pierce":0,"price":22},
	{"damage":73,"reload":0.86,"range":430.0,"pierce":1,"price":38},
]
const CHEVY_COST := 22
const CHEVY_DURATION := 10.0
const CHEVY_SPEED := 535.0
const CHEVY_HIT_RADIUS := 43.0
const BURN_DURATION := 1.45
const REGEN_DELAY := 3.6
const REGEN_RATE := 4.5
const TOWN_REGEN_RATE := 14.0
const DIFFICULTIES := ["EASY", "MEDIUM", "HARD", "INSANE"]
# Columns: enemy health, speed, damage, wave size, spawn interval.
const DIFFICULTY_STATS := [
	[0.92, 0.96, 0.78, 1.00, 1.08],
	[1.15, 1.09, 1.14, 1.24, 0.91],
	[1.42, 1.23, 1.39, 1.50, 0.77],
	[1.76, 1.40, 1.78, 1.82, 0.64],
]
const SHIELD_NAMES := ["NO SHIELD", "BOOT GUARD", "IRON RING", "SOLE AEGIS"]
const SHIELD_COUNTS := [0, 3, 4, 8]
const SHIELD_COSTS := [0, 12, 32, 70]
const ZOMBIE_KINDS := {
	"walker": [1.0, 1.0, 20.0, 10.0, 2],
	"brute": [2.2, 0.65, 29.0, 18.0, 4],
	"runner": [0.64, 1.74, 16.0, 9.0, 3],
	"tank": [3.5, 0.54, 34.0, 26.0, 7],
	"spitter": [0.97, 0.83, 21.0, 12.0, 5],
}
var difficulty := 1
var shield_level := 0
var shield_left := 0
var spit: Array[Dictionary] = []
var shield_flash := 0.0
var player_pos := Vector2(360, 640)
var zombies: Array[Dictionary] = []
var boots: Array[Dictionary] = []
var effects: Array[Dictionary] = []
var fence_health: Array[float] = [FENCE_HP,FENCE_HP,FENCE_HP]
var launchers: Array[bool] = [false,false,false]
var launcher_levels: Array[int] = [0,0,0]
var launcher_reload: Array[float] = [0.0,0.0,0.0]
var chevy_ready := false
var chevy_seconds := 0.0
var chevy_steering := Vector2.UP
var chevy_bearing := -PI/2.0
var _chevy_trail_timer := 0.0
var boot_tier := 0
var map_index := 0
var hero_throw_timer := 0.0
var hero_throw_angle := 0.0
var regen_wait := 0.0
var hp := 100.0
var max_hp := 100.0
var house_hp := 210.0
var house_max_hp := 210.0
var house_hit_flash := 0.0
var wave := 0
var kills := 0
var coins := 0
var upgrades := {"damage": 0, "rate": 0, "speed": 0}
var running := false
var awaiting_upgrade := false
var paused := false
var wave_remaining := 0
var move_input := Vector2.ZERO
var time := 0.0
var invulnerable := 0.0
var _spawn_timer := 0.0
var _throw_timer := 0.0
var _notify_timer := 0.0
var _next_id := 0
var _rng := RandomNumberGenerator.new()

func _ready() -> void:
	_rng.randomize()

func start_run(wait_in_town: bool = false, setting: int = 1) -> void:
	difficulty = clampi(setting, 0, DIFFICULTIES.size() - 1)
	shield_level = 0
	shield_left = 0
	shield_flash = 0.0
	spit.clear()
	_next_id = 0
	_notify_timer = 0.0
	player_pos = HERO_DEFENSE_START
	zombies.clear()
	boots.clear()
	effects.clear()
	fence_health = [FENCE_HP,FENCE_HP,FENCE_HP]
	launchers = [false,false,false]
	launcher_levels = [0,0,0]
	launcher_reload = [0.0,0.0,0.0]
	chevy_ready = false
	chevy_seconds = 0.0
	_chevy_trail_timer = 0.0
	boot_tier = 0
	map_index = 0
	hero_throw_timer = 0.0
	regen_wait = 0.0
	hp = max_hp
	house_max_hp = HOUSE_MAX_BY_MODE[difficulty]
	house_hp = house_max_hp
	house_hit_flash = 0.0
	wave = 0
	kills = 0
	coins = 0
	upgrades = {"damage": 0, "rate": 0, "speed": 0}
	move_input = Vector2.ZERO
	invulnerable = 1.0
	time = 0.0
	paused = false
	running = true
	if wait_in_town:
		awaiting_upgrade = true
		wave_remaining = 0
		state_changed.emit(get_state())
	else:
		_next_wave()

func set_move(direction: Vector2) -> void:
	move_input = direction.limit_length(1.0)

func pause_run(value: bool) -> void:
	paused = value
	if value:
		move_input = Vector2.ZERO
	state_changed.emit(get_state())

func get_upgrade_cost(id: String) -> int:
	return 8 + int(upgrades.get(id, 0)) * 6

func get_state() -> Dictionary:
	return {"hp": hp, "max_hp": max_hp, "wave": wave, "kills": kills,
		"house_hp": house_hp, "house_max_hp": house_max_hp,
		"coins": coins, "upgrades": upgrades.duplicate(), "running": running,
		"chevy_ready": chevy_ready, "chevy_cost": CHEVY_COST, "chevy_seconds": chevy_seconds,
		"fence_health": fence_health.duplicate(), "launchers": launchers.duplicate(), "launcher_levels": launcher_levels.duplicate(),
		"paused": paused, "awaiting_upgrade": awaiting_upgrade,
		"difficulty": difficulty, "difficulty_name": DIFFICULTIES[difficulty],
		"shield_level": shield_level, "shield_left": shield_left, "shield_max": SHIELD_COUNTS[shield_level],
		"boot_tier": boot_tier, "map_index": map_index, "map_name": MAP_NAMES[map_index],
		"regen_wait": regen_wait, "boot_name": TIER_NAMES[boot_tier], "next_boot_cost": TIER_COST[boot_tier + 1] if boot_tier < TIER_NAMES.size() - 1 else 0,
		"wave_remaining": wave_remaining + zombies.size(),
		"upgrade_cost": {"damage": get_upgrade_cost("damage"), "rate": get_upgrade_cost("rate"), "speed": get_upgrade_cost("speed")},
		"upgrade_max": {"rate": MAX_RATE_LEVEL}}

func choose_upgrade(id: String) -> bool:
	if not running or not awaiting_upgrade:
		return false
	if id == "continue":
		_next_wave()
		return true
	if id == "chevy":
		if chevy_ready or coins < CHEVY_COST:
			return false
		coins -= CHEVY_COST
		chevy_ready = true
		state_changed.emit(get_state())
		return true
	if id == "shield":
		if shield_level >= SHIELD_COUNTS.size() - 1 or coins < SHIELD_COSTS[shield_level + 1]:
			return false
		coins -= SHIELD_COSTS[shield_level + 1]
		shield_level += 1
		shield_left = SHIELD_COUNTS[shield_level]
		state_changed.emit(get_state())
		return true
	if id == "boot":
		if boot_tier >= TIER_NAMES.size() - 1:
			return false
		var price: int = TIER_COST[boot_tier + 1]
		if coins < price:
			return false
		coins -= price
		boot_tier += 1
		state_changed.emit(get_state())
		return true
	if not upgrades.has(id) or (id == "rate" and upgrades.rate >= MAX_RATE_LEVEL):
		return false
	var cost := get_upgrade_cost(id)
	if coins < cost:
		return false
	coins -= cost
	upgrades[id] += 1
	state_changed.emit(get_state())
	return true

func nearby_launcher_pad(built: bool = false) -> int:
	var closest := LAUNCHER_REACH*LAUNCHER_REACH
	var best := -1
	for index in range(LAUNCHER_PADS.size()):
		var distance := player_pos.distance_squared_to(LAUNCHER_PADS[index])
		if launchers[index] == built and distance <= closest:
			best = index
			closest = distance
	return best

func build_launcher() -> bool:
	if not running or paused or awaiting_upgrade or chevy_seconds > 0 or coins < LAUNCHER_COST:
		return false
	var pad := nearby_launcher_pad()
	if pad < 0:
		return false
	coins -= LAUNCHER_COST
	launchers[pad] = true
	launcher_levels[pad] = 1
	launcher_reload[pad] = 0.0
	_add_effect("launcher_built",LAUNCHER_PADS[pad],0,0.48)
	state_changed.emit(get_state())
	return true

func upgrade_launcher(pad: int) -> bool:
	# Our workshop pauses combat while the player configures the equipped launcher.
	if not running or not paused or awaiting_upgrade or chevy_seconds > 0.0 or pad < 0 or pad >= launcher_levels.size():
		return false
	if nearby_launcher_pad(true) != pad:
		return false
	var level := launcher_levels[pad]
	if level < 1 or level >= LAUNCHER_LEVELS.size():
		return false
	var cost := int(LAUNCHER_LEVELS[level].price)
	if coins < cost:
		return false
	coins -= cost
	launcher_levels[pad] += 1
	launcher_reload[pad] = 0.0
	_add_effect("launcher_built",LAUNCHER_PADS[pad],0,0.48)
	state_changed.emit(get_state())
	return true

func _fire_launchers(dt: float) -> void:
	for pad in range(launchers.size()):
		if not launchers[pad]:
			continue
		launcher_reload[pad] = maxf(0.0,launcher_reload[pad]-dt)
		if launcher_reload[pad] > 0.0:
			continue
		var pos: Vector2 = LAUNCHER_PADS[pad]
		var spec: Dictionary = LAUNCHER_LEVELS[clampi(launcher_levels[pad]-1,0,LAUNCHER_LEVELS.size()-1)]
		var target := {}
		var distance_limit := float(spec.range)
		var best := distance_limit*distance_limit
		for zombie in zombies:
			var distance := pos.distance_squared_to(zombie.pos)
			if float(zombie.hp) > 0.0 and distance < best:
				target = zombie
				best = distance
		if target.is_empty():
			continue
		var heading: Vector2 = (Vector2(target.pos)-pos).normalized()
		if heading == Vector2.ZERO:
			heading = Vector2.UP
		boots.append({"pos":pos+heading*23,"vel":heading*660.0,"damage":float(spec.damage),"tier":0,"radius":14.0,"rotation":heading.angle(),"life":1.05,"pierce":int(spec.pierce),"hit_ids":[]})
		_add_effect("throw",pos,0,0.25,pos+heading*23)
		launcher_reload[pad] = float(spec.reload)

func _held_by_fence(zombie: Dictionary, current: Vector2, upcoming: Vector2, dt: float) -> bool:
	if current.y > FENCE_HOLD_Y+0.5 or upcoming.y < FENCE_HOLD_Y:
		return false
	var sec := clampi(floori((upcoming.x-FENCE_X)/FENCE_SECTION_WIDTH),0,fence_health.size()-1)
	if fence_health[sec] <= 0.0:
		return false
	zombie.pos = Vector2(upcoming.x,FENCE_HOLD_Y)
	zombie.fence_wait = float(zombie.get("fence_wait",0.38))-dt
	if float(zombie.fence_wait) <= 0.0:
		var damage := float(ZOMBIE_KINDS.get(zombie.kind,ZOMBIE_KINDS.walker)[3])*float(DIFFICULTY_STATS[difficulty][2])*0.72
		fence_health[sec] = maxf(0.0,fence_health[sec]-damage)
		zombie.fence_wait = 0.95
		_add_effect("fence_hit",Vector2(upcoming.x,FENCE_Y),0,0.25)
	return true

func activate_chevy() -> bool:
	if not running or paused or awaiting_upgrade or not chevy_ready or chevy_seconds > 0:
		return false
	chevy_ready = false
	chevy_seconds = CHEVY_DURATION
	chevy_steering = move_input.normalized() if move_input.length_squared() > 0.04 else Vector2.UP
	chevy_bearing = chevy_steering.angle()
	_chevy_trail_timer = 0.0
	hero_throw_timer = 0.0
	_add_effect("chevy_dust", player_pos, 0, 0.45)
	state_changed.emit(get_state())
	return true

func _chevy_direction() -> Vector2:
	if move_input.length_squared() > 0.035:
		return move_input.normalized()
	# Automatic driving rounds up stragglers. Normal movement overrides it.
	var closest := INF
	var target := Vector2(360+sin(time*1.5)*235,ARENA.position.y+90)
	for zombie in zombies:
		var distance := player_pos.distance_squared_to(zombie.pos)
		if float(zombie.hp) > 0.0 and distance < closest:
			target = zombie.pos
			closest = distance
	var heading := target - player_pos
	return heading.normalized() if heading.length_squared() > 15.0*15.0 else chevy_steering

func _drive_chevy(dt: float) -> void:
	var before := player_pos
	chevy_steering = _chevy_direction()
	chevy_bearing = lerp_angle(chevy_bearing,chevy_steering.angle(),minf(1.0,dt*13.0))
	player_pos += chevy_steering * CHEVY_SPEED * dt
	_clamp_hero()
	invulnerable = maxf(invulnerable,0.10)
	var nose := chevy_steering*20.0
	for zombie in zombies:
		if float(zombie.hp) <= 0:
			continue
		var p: Vector2 = zombie.pos
		var near := Geometry2D.get_closest_point_to_segment(p,before-nose*0.7,player_pos+nose)
		var radius := CHEVY_HIT_RADIUS + float(zombie.radius)*0.7
		if p.distance_squared_to(near) <= radius*radius:
			zombie.hp = 0.0
			_add_effect("chevy_impact", p, 0, 0.38, chevy_steering)
	_chevy_trail_timer -= dt
	if _chevy_trail_timer <= 0.0 and player_pos.distance_squared_to(before) > 2.0:
		var side := chevy_steering.orthogonal()*17.0
		_add_effect("chevy_dust", before-nose+side, 0, 0.45)
		_add_effect("chevy_dust", before-nose-side, 0, 0.40)
		_chevy_trail_timer = 0.07

func _clamp_hero() -> void:
	player_pos.x = clampf(player_pos.x, ARENA.position.x + 22, ARENA.end.x - 22)
	player_pos.y = clampf(player_pos.y, ARENA.position.y + 22, ARENA.end.y - 22)
	# Central farmhouse footprint stays closed to both the hero and horde.
	if absf(player_pos.x-HOUSE_CENTER.x) < 145.0 and player_pos.y > HOUSE_APPROACH_Y+1.0:
		player_pos.y = HOUSE_APPROACH_Y+1.0

func _next_wave() -> void:
	wave += 1
	var next_map := floori(float(wave - 1) / MAP_INTERVAL) % MAP_NAMES.size()
	if next_map != map_index or wave == 1:
		player_pos = HERO_DEFENSE_START
	map_index = next_map
	awaiting_upgrade = false
	wave_remaining = maxi(1, roundi((6 + wave * 3) * float(DIFFICULTY_STATS[difficulty][3])))
	shield_left = SHIELD_COUNTS[shield_level]
	shield_flash = 0.0
	house_hit_flash = 0.0
	spit.clear()
	_spawn_timer = 0.4
	_throw_timer = 0.0
	launcher_reload = [0.0,0.0,0.0]
	boots.clear()
	effects.clear()
	hero_throw_timer = 0.0
	state_changed.emit(get_state())

func _process(delta: float) -> void:
	if not running or paused or awaiting_upgrade:
		return
	# Bound long resumed frames instead of teleporting entities.
	var dt := minf(delta, 0.05)
	time += dt
	_regenerate(dt)
	shield_flash = maxf(0.0, shield_flash - dt)
	house_hit_flash = maxf(0.0, house_hit_flash - dt)
	hero_throw_timer = maxf(0.0, hero_throw_timer - dt)
	for i in range(effects.size() - 1, -1, -1):
		effects[i].age += dt
		if float(effects[i].age) >= float(effects[i].life):
			effects.remove_at(i)
	invulnerable = maxf(0, invulnerable - dt)
	var driving := chevy_seconds > 0.0
	if driving:
		_drive_chevy(dt)
	else:
		player_pos += move_input * (215.0 + int(upgrades.speed) * 28.0) * dt
		_clamp_hero()
	_spawn_timer -= dt
	if wave_remaining > 0 and _spawn_timer <= 0:
		_spawn_zombie()
		wave_remaining -= 1
		_spawn_timer = maxf(0.22, 0.85 - wave * 0.045) * float(DIFFICULTY_STATS[difficulty][4])
	_throw_timer -= dt
	if not driving and _throw_timer <= 0 and not zombies.is_empty():
		_throw_boot()
		_throw_timer = maxf(0.12, 0.62 * pow(0.83, int(upgrades.rate)))
	_fire_launchers(dt)
	for zombie in zombies:
		if float(zombie.get("burn", 0.0)) > 0.0:
			var burn_step := minf(dt, float(zombie.burn))
			zombie.burn -= burn_step
			zombie.hp -= float(zombie.get("burn_dps", 0.0)) * burn_step
		if float(zombie.hp) <= 0.0:
			continue
		var to_player: Vector2 = player_pos - zombie.pos
		var player_dist := to_player.length()
		if zombie.kind == "spitter" and player_dist < 345.0 and player_dist > 1.0:
			zombie.shot_wait = maxf(0.0, float(zombie.get("shot_wait", 0.85)) - dt)
			if float(zombie.shot_wait) <= 0.0:
				_launch_spit(zombie.pos, to_player.normalized())
				zombie.shot_wait = 2.35 * float(DIFFICULTY_STATS[difficulty][4])
		var destination := Vector2(float(zombie.get("house_target_x", HOUSE_CENTER.x)), HOUSE_APPROACH_Y)
		var here: Vector2 = zombie.pos
		var at_house := here.distance_squared_to(destination) <= 7.0 * 7.0
		if at_house:
			zombie.house_wait = float(zombie.get("house_wait", 0.42)) - dt
			if float(zombie.house_wait) <= 0.0:
				_damage_house(float(ZOMBIE_KINDS.get(zombie.kind, ZOMBIE_KINDS.walker)[3]) * 0.70)
				zombie.house_wait = 1.12 if zombie.kind == "runner" else 1.46
				if _end_if_dead():
					return
		else:
			var upcoming := here.move_toward(destination,float(zombie.speed)*dt)
			if not _held_by_fence(zombie,here,upcoming,dt):
				zombie.pos = upcoming
			zombie.house_wait = maxf(float(zombie.get("house_wait", 0.42)), 0.23)
		zombie.at_house = at_house
		zombie.hit_flash = maxf(0.0, float(zombie.hit_flash) - dt)
		if player_dist < float(zombie.radius) + 18 and invulnerable <= 0.0:
			_take_hit(float(ZOMBIE_KINDS.get(zombie.kind, ZOMBIE_KINDS.walker)[3]))
			zombie.pos -= to_player.normalized() * 36.0
			if _end_if_dead():
				return
	_tick_spit(dt)
	if _end_if_dead():
		return
	for index in range(boots.size() - 1, -1, -1):
		var boot: Dictionary = boots[index]
		var previous: Vector2 = boot.pos
		boot.pos += boot.vel * dt
		boot.rotation += dt * [10.0, 14.0, 13.0, 17.0][int(boot.get("tier", 0))]
		boot.life -= dt
		var hits: Array = boot.get("hit_ids", [])
		var impacted := false
		var candidates: Array[Dictionary] = []
		for zombie in zombies:
			if float(zombie.hp) <= 0 or hits.has(zombie.id):
				continue
			var nearest := Geometry2D.get_closest_point_to_segment(zombie.pos, previous, boot.pos)
			if nearest.distance_to(zombie.pos) < float(zombie.radius) + float(boot.radius):
				candidates.append(zombie)
		candidates.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
			return previous.distance_squared_to(a.pos) < previous.distance_squared_to(b.pos))
		for zombie in candidates:
			hits.append(zombie.id)
			_hit_boot(boot, zombie)
			if int(boot.get("pierce", 0)) <= 0:
				impacted = true
				break
			boot.pierce -= 1
		boot.hit_ids = hits
		if impacted or float(boot.life) <= 0:
			boots.remove_at(index)
	for index in range(zombies.size() - 1, -1, -1):
		if float(zombies[index].hp) <= 0:
			coins += int(ZOMBIE_KINDS.get(zombies[index].kind, ZOMBIE_KINDS.walker)[4])
			kills += 1
			zombies.remove_at(index)
	if driving:
		chevy_seconds = maxf(0.0,chevy_seconds-dt)
		if chevy_seconds < 0.00001:
			chevy_seconds = 0.0
			_add_effect("chevy_dust", player_pos, 0, 0.46)
			_notify_timer = 0.0
	if wave_remaining == 0 and zombies.is_empty() and chevy_seconds <= 0.0:
		awaiting_upgrade = true
		spit.clear()
		state_changed.emit(get_state())
		wave_cleared.emit()
		return
	_notify_timer -= dt
	if _notify_timer <= 0:
		_notify_timer = 0.1
		state_changed.emit(get_state())

func _launch_spit(pos: Vector2, direction: Vector2) -> void:
	if spit.size() < 48:
		spit.append({"pos": pos + direction * 20.0, "vel": direction * 272.0, "life": 1.65})

func _tick_spit(dt: float) -> void:
	for i in range(spit.size() - 1, -1, -1):
		var shot: Dictionary = spit[i]
		var prev: Vector2 = shot.pos
		shot.pos += shot.vel * dt
		shot.life -= dt
		if Geometry2D.get_closest_point_to_segment(player_pos, prev, shot.pos).distance_squared_to(player_pos) <= 23.0 * 23.0:
			if invulnerable <= 0.0:
				_take_hit(15.0)
			spit.remove_at(i)
		elif float(shot.life) <= 0.0 or not ARENA.grow(80.0).has_point(shot.pos):
			spit.remove_at(i)

func _take_hit(amount: float) -> void:
	if shield_left > 0:
		shield_left -= 1
		shield_flash = 0.28
		invulnerable = 0.46
	else:
		_take_damage(amount * float(DIFFICULTY_STATS[difficulty][2]))
		invulnerable = 0.8

func _end_if_dead() -> bool:
	if hp > 0.0 and house_hp > 0.0:
		return false
	running = false
	chevy_seconds = 0.0
	state_changed.emit(get_state())
	run_ended.emit()
	return true

func _damage_house(amount: float) -> void:
	house_hp = maxf(0.0, house_hp - amount * float(DIFFICULTY_STATS[difficulty][2]))
	house_hit_flash = 0.30

func _take_damage(amount: float) -> void:
	hp = maxf(0.0, hp - amount)
	regen_wait = REGEN_DELAY

func _regenerate(delta: float) -> void:
	var eligible := maxf(0.0, delta - regen_wait)
	regen_wait = maxf(0.0, regen_wait - delta)
	if hp > 0.0 and hp < max_hp:
		hp = minf(max_hp, hp + REGEN_RATE * eligible)

func recover_in_town(delta: float) -> void:
	if not running or not awaiting_upgrade or hp <= 0.0:
		return
	regen_wait = 0.0
	hp = minf(max_hp, hp + TOWN_REGEN_RATE * delta)

func _spawn_zombie() -> void:
	# Spread the whole horde across the north edge; no lateral or rear spawns.
	var lane := posmod(_next_id * 3 + wave, 7)
	var pos := Vector2(69.0 + 97.0 * lane + _rng.randf_range(-17.0, 17.0), ARENA.position.y - 24.0)
	var destination_x := HOUSE_CENTER.x + float((lane % 5) - 2) * 45.0
	var kind := _zombie_kind(_next_id)
	var spec: Array = ZOMBIE_KINDS[kind]
	var health := (32.0 + wave * 7) * float(spec[0]) * float(DIFFICULTY_STATS[difficulty][0])
	zombies.append({"id": _next_id, "pos": pos, "hp": health, "max_hp": health,
		"speed": minf(150, 53 + wave * 5) * float(spec[1]) * float(DIFFICULTY_STATS[difficulty][1]),
		"radius": float(spec[2]), "kind": kind, "skin": _zombie_skin(kind, _next_id),
		"hit_flash": 0.0, "shot_wait": _rng.randf_range(0.7, 1.35),
		"house_target_x": destination_x, "house_wait": 0.42 + float(lane % 3) * 0.06, "at_house": false})
	_next_id += 1

func _zombie_skin(kind: String, id: int) -> String:
	match kind:
		"walker":
			return "scarecrow" if id % 2 == 0 else "walker"
		"brute":
			return "miner" if id % 2 == 0 else "brute"
		"runner":
			return "roadhog" if id % 3 != 0 else "runner"
		"spitter":
			return "blight" if id % 3 != 0 else "spitter"
	return kind

func _zombie_kind(id: int) -> String:
	var early := maxi(0, difficulty - 1)
	if wave >= 5 - early and id % 9 == 5:
		return "tank"
	if wave >= 4 - early and id % 7 == 3:
		return "spitter"
	if wave >= maxi(1, 2 - early) and id % 4 == 1:
		return "runner"
	if wave >= 3 and id % 5 == 0:
		return "brute"
	return "walker"

func _throw_boot() -> void:
	if zombies.is_empty():
		return
	var nearest: Dictionary = {}
	for zombie in zombies:
		if float(zombie.hp) > 0 and (nearest.is_empty() or player_pos.distance_squared_to(zombie.pos) < player_pos.distance_squared_to(nearest.pos)):
			nearest = zombie
	if nearest.is_empty():
		return
	var direction: Vector2 = (Vector2(nearest.pos) - player_pos).normalized()
	if direction.length_squared() < 0.001:
		direction = Vector2.UP
	var launch := player_pos + direction * 21.0
	hero_throw_angle = direction.angle()
	hero_throw_timer = 0.23
	_add_effect("throw", launch, boot_tier, 0.26, launch + direction * 25.0)
	boots.append({"pos": launch, "vel": direction * (680.0 if boot_tier == 3 else 620.0),
		"damage": 27.0 + int(upgrades.damage) * 17.0 + [0.0, 8.0, 12.0, 18.0][boot_tier],
		"radius": 15.0 if boot_tier > 0 else 14.0, "tier": boot_tier,
		"rotation": direction.angle(), "life": 1.7, "pierce": 1 if boot_tier == 1 else 0, "hit_ids": []})

func _add_effect(kind: String, pos: Vector2, tier: int, life: float, end: Vector2 = Vector2.ZERO) -> void:
	if effects.size() >= 100:
		effects.pop_front()
	effects.append({"kind": kind, "pos": pos, "tier": tier, "age": 0.0, "life": life, "end": end})

func _damage_zombie(zombie: Dictionary, amount: float) -> void:
	zombie.hp -= amount
	zombie.hit_flash = 0.13

func _hit_boot(boot: Dictionary, victim: Dictionary) -> void:
	var tier: int = boot.get("tier", 0)
	var damage: float = boot.damage
	var impact: Vector2 = victim.pos
	_damage_zombie(victim, damage)
	victim.pos += Vector2(boot.vel).normalized() * (17.0 if tier == 0 else 11.0)
	_add_effect("hit", impact, tier, [0.30, 0.34, 0.52, 0.36][tier])
	if tier == 2:
		for other in zombies:
			if other.id == victim.id or Vector2(other.pos).distance_squared_to(impact) < 96.0 * 96.0:
				if other.id != victim.id and float(other.hp) > 0:
					_damage_zombie(other, damage * 0.44)
				other.burn = maxf(float(other.get("burn", 0.0)), BURN_DURATION)
				other.burn_dps = maxf(float(other.get("burn_dps", 0.0)), damage * 0.23)
	elif tier == 3:
		var chained: Array = [victim.id]
		var from := impact
		for hop in range(2):
			var next: Dictionary = {}
			var best := 150.0 * 150.0
			for other in zombies:
				var dist := from.distance_squared_to(other.pos)
				if not chained.has(other.id) and float(other.hp) > 0 and dist < best:
					best = dist
					next = other
			if next.is_empty():
				break
			_damage_zombie(next, damage * (0.62 if hop == 0 else 0.43))
			_add_effect("link", from, tier, 0.31, next.pos)
			from = next.pos
			chained.append(next.id)
