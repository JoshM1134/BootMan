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
const BURN_DURATION := 1.45
const REGEN_DELAY := 3.6
const REGEN_RATE := 4.5
const TOWN_REGEN_RATE := 14.0
var player_pos := Vector2(360, 640)
var zombies: Array[Dictionary] = []
var boots: Array[Dictionary] = []
var effects: Array[Dictionary] = []
var boot_tier := 0
var map_index := 0
var hero_throw_timer := 0.0
var hero_throw_angle := 0.0
var regen_wait := 0.0
var hp := 100.0
var max_hp := 100.0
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

func start_run(wait_in_town: bool = false) -> void:
	player_pos = Vector2(360, 640)
	zombies.clear()
	boots.clear()
	effects.clear()
	boot_tier = 0
	map_index = 0
	hero_throw_timer = 0.0
	regen_wait = 0.0
	hp = max_hp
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
		"coins": coins, "upgrades": upgrades.duplicate(), "running": running,
		"paused": paused, "awaiting_upgrade": awaiting_upgrade,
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

func _next_wave() -> void:
	wave += 1
	var next_map := floori(float(wave - 1) / MAP_INTERVAL) % MAP_NAMES.size()
	if next_map != map_index or wave == 1:
		player_pos = ARENA.get_center()
	map_index = next_map
	awaiting_upgrade = false
	wave_remaining = 6 + wave * 3
	_spawn_timer = 0.4
	_throw_timer = 0.0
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
	hero_throw_timer = maxf(0.0, hero_throw_timer - dt)
	for i in range(effects.size() - 1, -1, -1):
		effects[i].age += dt
		if float(effects[i].age) >= float(effects[i].life):
			effects.remove_at(i)
	invulnerable = maxf(0, invulnerable - dt)
	player_pos += move_input * (215.0 + int(upgrades.speed) * 28.0) * dt
	player_pos.x = clampf(player_pos.x, ARENA.position.x + 22, ARENA.end.x - 22)
	player_pos.y = clampf(player_pos.y, ARENA.position.y + 22, ARENA.end.y - 22)
	_spawn_timer -= dt
	if wave_remaining > 0 and _spawn_timer <= 0:
		_spawn_zombie()
		wave_remaining -= 1
		_spawn_timer = maxf(0.22, 0.85 - wave * 0.045)
	_throw_timer -= dt
	if _throw_timer <= 0 and not zombies.is_empty():
		_throw_boot()
		_throw_timer = maxf(0.12, 0.62 * pow(0.83, int(upgrades.rate)))
	for zombie in zombies:
		if float(zombie.get("burn", 0.0)) > 0.0:
			var burn_step := minf(dt, float(zombie.burn))
			zombie.burn -= burn_step
			zombie.hp -= float(zombie.get("burn_dps", 0.0)) * burn_step
		if float(zombie.hp) <= 0.0:
			continue
		var direction: Vector2 = player_pos - zombie.pos
		zombie.pos += direction.normalized() * float(zombie.speed) * dt
		zombie.hit_flash = maxf(0, float(zombie.hit_flash) - dt)
		if direction.length() < float(zombie.radius) + 18 and invulnerable <= 0:
			_take_damage(18.0 if zombie.kind == "brute" else 10.0)
			invulnerable = 0.8
			zombie.pos -= direction.normalized() * 36
			if hp <= 0:
				running = false
				state_changed.emit(get_state())
				run_ended.emit()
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
			coins += 4 if zombies[index].kind == "brute" else 2
			kills += 1
			zombies.remove_at(index)
	if wave_remaining == 0 and zombies.is_empty():
		awaiting_upgrade = true
		state_changed.emit(get_state())
		wave_cleared.emit()
		return
	_notify_timer -= dt
	if _notify_timer <= 0:
		_notify_timer = 0.1
		state_changed.emit(get_state())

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
	var side := _rng.randi_range(0, 3)
	var pos := Vector2.ZERO
	match side:
		0: pos = Vector2(ARENA.position.x - 24, _rng.randf_range(180, 1080))
		1: pos = Vector2(ARENA.end.x + 24, _rng.randf_range(180, 1080))
		2: pos = Vector2(_rng.randf_range(60, 660), ARENA.position.y - 24)
		3: pos = Vector2(_rng.randf_range(60, 660), ARENA.end.y + 24)
	var brute := wave >= 3 and _next_id % 5 == 0
	var health := (32.0 + wave * 7) * (2.2 if brute else 1.0)
	zombies.append({"id": _next_id, "pos": pos, "hp": health, "max_hp": health,
		"speed": minf(150, 53 + wave * 5) * (0.65 if brute else 1.0),
		"radius": 29.0 if brute else 20.0, "kind": "brute" if brute else "walker", "hit_flash": 0.0})
	_next_id += 1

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
