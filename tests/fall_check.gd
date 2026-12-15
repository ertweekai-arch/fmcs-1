extends Node
## Fall-out check: former map holes must land on solid geometry, and the
## out-of-world recovery must return an agent to safety.
## Run: godot --headless --path . res://tests/fall_check.tscn

const GRAVITY := 14.0


func _ready() -> void:
	await _test_olddistrict_basin()
	await _test_recovery()
	print("FALL ALL OK")
	get_tree().quit(0)


## Drop probes into the OLD DISTRICT underpass side gaps (x = +-4.5 next to
## the ramps) - before the fix they fell out of the world.
func _test_olddistrict_basin() -> void:
	Game.session["map_id"] = "old_district"
	var m: MapBuilder = load("res://scenes/maps/map_olddistrict.tscn").instantiate()
	add_child(m)
	await get_tree().create_timer(0.3).timeout
	var probes := [Vector3(4.5, 1.0, 6.0), Vector3(-4.5, 1.0, 6.0),
			Vector3(4.5, 1.0, 26.0), Vector3(-4.5, 1.0, 26.0)]
	var bodies: Array = []
	for p: Vector3 in probes:
		var body := CharacterBody3D.new()
		var cs := CollisionShape3D.new()
		var cap := CapsuleShape3D.new()
		cap.radius = 0.35
		cap.height = 1.8
		cs.shape = cap
		cs.position = Vector3(0, 0.9, 0)
		body.add_child(cs)
		body.collision_layer = 2
		body.collision_mask = 1
		m.add_child(body)
		body.global_position = p
		bodies.append(body)
	for i: int in 180:
		for body: CharacterBody3D in bodies:
			body.velocity.y -= GRAVITY * (1.0 / 60.0)
			body.move_and_slide()
		await get_tree().physics_frame
	var worst := 999.0
	for i: int in bodies.size():
		var y: float = (bodies[i] as CharacterBody3D).global_position.y
		worst = minf(worst, y)
		print("FALL probe %s -> y=%.2f" % [probes[i], y])
		if y < -9.0:
			print("FALL FAIL: probe fell out of the world at %s" % probes[i])
			get_tree().quit(1)
			return
	print("FALL basin ok (lowest y=%.2f)" % worst)
	m.queue_free()
	await get_tree().process_frame


## Out-of-world guard: an agent below FALL_LIMIT_Y must be recovered by the
## local fallback (no match manager in this test scene).
func _test_recovery() -> void:
	var agent: AgentBase = load("res://scripts/gameplay/agent_base.gd").new()
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.35
	cap.height = 1.8
	cs.shape = cap
	agent.add_child(cs)
	add_child(agent)
	agent.global_position = Vector3(0, -20.0, 0)
	agent.velocity = Vector3(0, -5.0, 0)
	agent.check_fall_recovery()
	if agent.global_position.y < -9.0:
		print("FALL FAIL: recovery did not trigger (y=%.2f)" % agent.global_position.y)
		get_tree().quit(1)
		return
	print("FALL recovery ok (y=%.2f)" % agent.global_position.y)
	agent.queue_free()
