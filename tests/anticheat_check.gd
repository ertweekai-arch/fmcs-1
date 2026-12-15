extends Node
## Headless anti-cheat check: rate limit, movement budget, fire rate,
## authoritative ammo, reload and kick escalation.
## Run: godot --headless --path . res://tests/anticheat_check.tscn

var fails := 0


func _ready() -> void:
	_check_rate()
	_check_movement()
	_check_fire_and_ammo()
	_check_reload()
	_check_kick()
	if fails == 0:
		print("ANTICHEAT ALL OK")
		get_tree().quit(0)
	else:
		print("ANTICHEAT FAILURES: ", fails)
		get_tree().quit(1)


func _expect(cond: bool, what: String) -> void:
	if not cond:
		fails += 1
		print("AC FAIL: ", what)


func _check_rate() -> void:
	var ac := AntiCheat.new()
	var ok := true
	for i in AntiCheat.MAX_MESSAGES_PER_SEC:
		ok = ac.check_rate(10, float(i) * 0.01) and ok
	_expect(ok, "burst under the limit passes")
	_expect(not ac.check_rate(10, 0.5), "burst over the limit is rejected")
	_expect(ac.check_rate(11, 0.5), "another peer is unaffected")
	_expect(ac.violations_of(10) == 1, "spam adds a violation")


func _check_movement() -> void:
	var ac := AntiCheat.new()
	var rifle := WeaponDefs.get_def(0)
	_expect(ac.check_movement(20, Vector3.ZERO, 0.0, rifle), "first position anchors")
	_expect(ac.check_movement(20, Vector3(0.4, 0, 0.4), 0.066, rifle), "normal step passes")
	_expect(not ac.check_movement(20, Vector3(50, 0, 50), 0.13, rifle), "teleport is rejected")
	_expect(not ac.check_movement(20, Vector3(100, 0, 100), 0.2, rifle), "repeated teleport is rejected")
	var shotgun := WeaponDefs.get_def(2)
	_expect(ac.check_movement(21, Vector3.ZERO, 0.0, shotgun), "second peer anchors")


func _check_fire_and_ammo() -> void:
	var ac := AntiCheat.new()
	var rifle := WeaponDefs.get_def(0)
	_expect(ac.check_fire(30, rifle, 1.0), "first shot passes")
	_expect(not ac.check_fire(30, rifle, 1.05), "rapid second shot is rejected")
	_expect(ac.check_fire(30, rifle, 1.2), "shot after cooldown passes")
	_expect(ac.ammo_of(30)["mag"] == 28, "two valid shots consumed")
	var rec := ac.record(30)
	rec.ammo["rifle"]["mag"] = 0
	_expect(not ac.check_fire(30, rifle, 2.0), "shot with an empty magazine is rejected")
	_expect(ac.check_switch(30, 5, 2.5), "knife switch passes")
	_expect(not ac.check_switch(30, 99, 2.6), "invalid weapon index is rejected")


func _check_reload() -> void:
	var ac := AntiCheat.new()
	var rifle := WeaponDefs.get_def(0)
	var rec := ac.record(30)
	rec.ammo["rifle"] = {"mag": 10, "reserve": 90}
	_expect(ac.check_reload(30, rifle, 1.0), "reload starts")
	_expect(not ac.check_reload(30, rifle, 1.5), "second reload while busy is refused")
	ac.tick(rifle.get("reload_time", 2.4) + 0.1, 4.0)
	_expect(int(ac.ammo_of(30)["mag"]) == 30, "reload refills the magazine")
	_expect(int(ac.ammo_of(30)["reserve"]) == 70, "reload consumes the reserve")
	rec.ammo["rifle"] = {"mag": 30, "reserve": 0}
	_expect(not ac.check_reload(30, rifle, 5.0), "reload refused with no reserve")


func _check_kick() -> void:
	var ac := AntiCheat.new()
	var kicked := []
	ac.kick.connect(func(peer_id: int, _reason: String): kicked.append(peer_id))
	var now := 0.0
	for i in AntiCheat.KICK_VIOLATIONS + 2:
		ac.check_movement(40, Vector3(1000.0 + float(i) * 60.0, 0, 1000.0), now, WeaponDefs.get_def(0))
		now += 0.1
	_expect(ac.violations_of(40) >= AntiCheat.KICK_VIOLATIONS, "violations accumulate")
	_expect(kicked.size() >= 1 and kicked[0] == 40, "kick fires at the threshold")
