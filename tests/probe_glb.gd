extends Node

func _ready() -> void:
	for name in ["rifle", "carbine", "smg", "pump_shotgun", "lmg", "marksman", "revolver", "pistol_ph", "combat_knife", "arms-rigged"]:
		var path := "res://assets/models/weapons/cc0/%s.glb" % name
		var ps: PackedScene = load(path)
		if ps == null:
			print("GLB ", name, " LOAD FAIL"); continue
		var inst: Node3D = ps.instantiate()
		add_child(inst)
		var textured := 0
		var stack: Array = [inst]
		while not stack.is_empty():
			var n: Node = stack.pop_back()
			if n is MeshInstance3D:
				var mi := n as MeshInstance3D
				var mat := mi.get_active_material(0)
				if mat is StandardMaterial3D and (mat as StandardMaterial3D).albedo_texture != null:
					textured += 1
			for c in n.get_children(): stack.push_back(c)
		print("GLB ", name, " aabb=", _aabb(inst).position.snappedf(0.01), "/", _aabb(inst).size.snappedf(0.01), " textured=", textured)
		inst.queue_free()
	get_tree().quit()

func _aabb(root: Node3D) -> AABB:
	var res := AABB(); var first := true
	var stack: Array = [root]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is MeshInstance3D:
			var mi := n as MeshInstance3D
			var ab: AABB = mi.transform * mi.get_aabb()
			if first: res = ab; first = false
			else: res = res.merge(ab)
		for c in n.get_children(): stack.push_back(c)
	return res
