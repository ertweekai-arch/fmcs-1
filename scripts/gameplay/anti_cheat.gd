class_name AntiCheat
extends RefCounted
## Host-side validator for LAN play. Every client action (movement, fire,
## reload, weapon switch, raw RPC volume) is checked here before the host
## applies it. Violations accumulate with a time decay; too many mean a kick.
## Pure logic: no engine networking, fully unit-testable headless.

signal violation(peer_id: int, kind: String, total: int)
signal kick(peer_id: int, reason: String)

const BASE_SPEED := 7.2
const SPEED_TOLERANCE := 1.9
const SPEED_SLACK := 2.0
const FIRE_RATE_TOLERANCE := 0.85
const MIN_FIRE_INTERVAL := 0.03
const MAX_MESSAGES_PER_SEC := 45
const KICK_VIOLATIONS := 6
const VIOLATION_DECAY_SEC := 30.0
const MAX_DT := 0.5

var records := {}


class Record:
	var pos := Vector3.ZERO
	var has_pos := false
	var last_move_t := -1e9
	var last_fire := -1e9
	var violations := 0
	var last_violation_at := -1e9
	var message_times: Array[float] = []
	var weapon_index := 0
	var reload_left := 0.0
	var ammo := {}


func _init() -> void:
	records = {}


func record(peer_id: int) -> Record:
	if not records.has(peer_id):
		var rec := Record.new()
		rec.weapon_index = 0
		records[peer_id] = rec
	return records[peer_id]


func forget(peer_id: int) -> void:
	records.erase(peer_id)


func _violate(peer_id: int, kind: String, now: float) -> int:
	var rec := record(peer_id)
	if now - rec.last_violation_at > VIOLATION_DECAY_SEC and rec.violations > 0:
		rec.violations = maxi(rec.violations - 1, 0)
	rec.violations += 1
	rec.last_violation_at = now
	violation.emit(peer_id, kind, rec.violations)
	if rec.violations >= KICK_VIOLATIONS:
		kick.emit(peer_id, kind)
	return rec.violations


## Generic message-rate limiter: every RPC from a client passes here first.
func check_rate(peer_id: int, now: float) -> bool:
	var rec := record(peer_id)
	var pruned: Array[float] = []
	for t in rec.message_times:
		if now - t < 1.0:
			pruned.append(t)
	rec.message_times = pruned
	if rec.message_times.size() >= MAX_MESSAGES_PER_SEC:
		_violate(peer_id, "spam", now)
		return false
	rec.message_times.append(now)
	return true


## Movement validation: distance between consecutive client-reported
## positions must fit the weapon's speed budget (teleport / speedhack guard).
func check_movement(peer_id: int, to_pos: Vector3, now: float, weapon_def: Dictionary) -> bool:
	var rec := record(peer_id)
	if not rec.has_pos:
		rec.pos = to_pos
		rec.has_pos = true
		rec.last_move_t = now
		return true
	var dt := clampf(now - rec.last_move_t, 0.001, MAX_DT)
	var speed_mult := float(weapon_def.get("move_mult", 1.0))
	var allowed := BASE_SPEED * speed_mult * SPEED_TOLERANCE * dt + SPEED_SLACK
	var moved := rec.pos.distance_to(to_pos)
	rec.last_move_t = now
	if moved > allowed:
		_violate(peer_id, "speed", now)
		return false
	rec.pos = to_pos
	return true


## Fire validation: enforces the weapon's cooldown (rapid-fire guard) and
## the authoritative magazine. Returns true when the shot may proceed;
## on success the round is consumed from the server-side magazine.
func check_fire(peer_id: int, weapon_def: Dictionary, now: float) -> bool:
	var rec := record(peer_id)
	var wid := str(weapon_def.get("id", "rifle"))
	if not rec.ammo.has(wid):
		rec.ammo[wid] = {"mag": int(weapon_def.get("mag_size", 0)), "reserve": int(weapon_def.get("reserve", 0))}
	var ammo: Dictionary = rec.ammo[wid]
	if int(weapon_def.get("mag_size", 0)) > 0:
		if int(ammo["mag"]) <= 0:
			_violate(peer_id, "ammo", now)
			return false
	var interval := maxf(float(weapon_def.get("cooldown", 0.5)) * FIRE_RATE_TOLERANCE, MIN_FIRE_INTERVAL)
	if now - rec.last_fire < interval:
		_violate(peer_id, "fire_rate", now)
		return false
	rec.last_fire = now
	if int(weapon_def.get("mag_size", 0)) > 0:
		ammo["mag"] = maxi(int(ammo["mag"]) - 1, 0)
	return true


## Reload validation against the server-side ammo pools.
func check_reload(peer_id: int, weapon_def: Dictionary, now: float) -> bool:
	var rec := record(peer_id)
	if rec.reload_left > 0.0:
		return false
	var wid := str(weapon_def.get("id", "rifle"))
	if not rec.ammo.has(wid):
		rec.ammo[wid] = {"mag": int(weapon_def.get("mag_size", 0)), "reserve": int(weapon_def.get("reserve", 0))}
	var ammo: Dictionary = rec.ammo[wid]
	var mag_size := int(weapon_def.get("mag_size", 0))
	if mag_size <= 0 or int(ammo["mag"]) >= mag_size or int(ammo["reserve"]) <= 0:
		return false
	rec.reload_left = maxf(float(weapon_def.get("reload_time", 1.0)), 0.05)
	rec.last_fire = now
	return true


## Weapon switch validation: index must exist; resets the reload timer.
func check_switch(peer_id: int, index: int, now: float) -> bool:
	var rec := record(peer_id)
	if index < 0 or index >= WeaponDefs.count():
		_violate(peer_id, "switch", now)
		return false
	rec.weapon_index = index
	rec.reload_left = 0.0
	return true


## Host-side reload timers for every peer record.
func tick(delta: float, now: float) -> void:
	for peer_id in records:
		var rec: Record = records[peer_id]
		if rec.reload_left <= 0.0:
			continue
		rec.reload_left -= delta
		if rec.reload_left > 0.0:
			continue
		var def := WeaponDefs.get_def(rec.weapon_index)
		var wid := str(def.get("id", "rifle"))
		if not rec.ammo.has(wid):
			continue
		var ammo: Dictionary = rec.ammo[wid]
		var take := mini(int(def.get("mag_size", 0)) - int(ammo["mag"]), int(ammo["reserve"]))
		ammo["mag"] = int(ammo["mag"]) + take
		ammo["reserve"] = int(ammo["reserve"]) - take


func ammo_of(peer_id: int) -> Dictionary:
	var rec := record(peer_id)
	var def := WeaponDefs.get_def(rec.weapon_index)
	var wid := str(def.get("id", "rifle"))
	if not rec.ammo.has(wid):
		rec.ammo[wid] = {"mag": int(def.get("mag_size", 0)), "reserve": int(def.get("reserve", 0))}
	return rec.ammo[wid]


func violations_of(peer_id: int) -> int:
	return record(peer_id).violations
