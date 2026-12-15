extends Node
## Headless ammo/reload check: defs integrity, magazine drain, reload
## transfer, gating while reloading and knife infinity.
## Run: godot --headless --path . res://tests/ammo_check.tscn

var fails := 0


func _ready() -> void:
	_check_defs()
	_check_ammo_flow()
	if fails == 0:
		print("AMMO ALL OK")
		get_tree().quit(0)
	else:
		print("AMMO FAILURES: ", fails)
		get_tree().quit(1)


func _expect(cond: bool, what: String) -> void:
	if not cond:
		fails += 1
		print("AMMO FAIL: ", what)


func _check_defs() -> void:
	for i in WeaponDefs.count():
		var def := WeaponDefs.get_def(i)
		_expect(def.has("mag_size"), "def %s has mag_size" % def.get("id"))
		_expect(def.has("reserve"), "def %s has reserve" % def.get("id"))
		_expect(def.has("reload_time"), "def %s has reload_time" % def.get("id"))
		_expect(def.has("recoil_v") and def.has("recoil_h"), "def %s has recoil params" % def.get("id"))
		if int(def.get("mag_size", 0)) > 0:
			_expect(int(def.get("reserve", 0)) > 0, "def %s has reserve ammo" % def.get("id"))
			_expect(float(def.get("reload_time", 0.0)) > 0.0, "def %s has reload time" % def.get("id"))


func _check_ammo_flow() -> void:
	var agent := AgentBase.new()
	add_child(agent)
	agent.set_weapon(0)
	var def := agent.weapon
	_expect(agent.mag_count() == int(def["mag_size"]), "rifle starts with a full magazine")
	_expect(agent.reserve_count() == int(def["reserve"]), "rifle starts with full reserve")

	agent.start_reload()
	_expect(not agent.is_reloading(), "reload refused on a full magazine")

	agent._ammo_state()["mag"] = 0
	_expect(not agent.can_fire(), "cannot fire with an empty magazine")
	_expect(agent.start_reload(), "reload starts on an empty magazine")
	_expect(agent.is_reloading(), "reload in progress")
	_expect(agent.reload_progress() >= 0.0 and agent.reload_progress() <= 1.0, "reload progress in 0..1")
	agent._update_reload(float(def["reload_time"]) * 10.0)
	_expect(not agent.is_reloading(), "reload finishes")
	_expect(agent.mag_count() == int(def["mag_size"]), "magazine refilled")
	_expect(agent.reserve_count() == int(def["reserve"]) - int(def["mag_size"]), "reserve decreased by mag size")

	agent._ammo_state()["mag"] = 1
	agent._tag_cd = 0.0
	var fired := agent.fire_tag(agent.global_position + Vector3(0, 1, 0), Vector3(0, 0, -1), 0.0)
	_expect(fired == false, "shot into the void hits nothing")
	_expect(agent.mag_count() == 0, "shot consumed one round")

	agent._ammo_state()["reserve"] = 0
	agent._ammo_state()["mag"] = 0
	_expect(not agent.start_reload(), "reload refused with no reserve")

	var knife_idx := -1
	for i in WeaponDefs.count():
		if str(WeaponDefs.get_def(i).get("id")) == "knife":
			knife_idx = i
	agent._ammo_state()["mag"] = 17
	agent._tag_cd = 0.0
	agent.set_weapon(knife_idx)
	_expect(agent.mag_count() < 0, "knife reports no ammo counter")
	_expect(agent.can_fire(), "knife can always fire")
	agent.set_weapon(0)
	_expect(agent.mag_count() == 17, "weapon switch keeps the weapon's own ammo")
	agent.queue_free()

	var fresh := AgentBase.new()
	add_child(fresh)
	fresh.set_weapon(0)
	_expect(fresh.mag_count() == int(WeaponDefs.get_def(0)["mag_size"]), "fresh agent starts with a full magazine")
	fresh.queue_free()
