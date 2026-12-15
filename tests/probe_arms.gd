extends SceneTree

func _initialize() -> void:
	var ps: PackedScene = load("res://assets/models/weapons/cc0/arms-rigged.glb")
	var inst: Node = ps.instantiate()
	root.add_child(inst)
	var skel: Skeleton3D = inst.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	print("BONES ", skel.get_bone_count())
	for i in skel.get_bone_count():
		var name := skel.get_bone_name(i)
		if name.containsn("hand") or name.containsn("arm") or name.containsn("shoulder") or name.containsn("wrist"):
			print("BONE ", i, " ", name, " rest=", skel.get_bone_rest(i).origin.snappedf(0.01))
	inst.queue_free()
	quit()
