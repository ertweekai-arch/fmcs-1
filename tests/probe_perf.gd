extends Node
## Perf probe: instantiates each map and counts nodes, mesh instances,
## triangles and lights to find the heavy ones. Run:
## godot --headless --path . res://tests/probe_perf.tscn

const MAPS := [
	"res://scripts/maps/map_desert.gd",
	"res://scripts/maps/map_industrial.gd",
	"res://scripts/maps/map_olddistrict.gd",
	"res://scripts/maps/map_street.gd",
]


func _ready() -> void:
	for path: String in MAPS:
		var script: GDScript = load(path)
		var map: Node3D = script.new()
		add_child(map)
		var meshes := 0
		var tris := 0
		var lights := 0
		var colliders := 0
		var stack: Array = [map]
		while not stack.is_empty():
			var n: Node = stack.pop_back()
			if n is MeshInstance3D and (n as MeshInstance3D).mesh != null:
				meshes += 1
				var mesh: Mesh = (n as MeshInstance3D).mesh
				tris += int(mesh.get_faces().size() / 3.0)
			elif n is Light3D:
				lights += 1
			elif n is CollisionShape3D:
				colliders += 1
			for c in n.get_children():
				stack.push_back(c)
		print("%s: meshes=%d tris=%d lights=%d colliders=%d" % [
			path.get_file(), meshes, tris, lights, colliders])
		map.queue_free()
	get_tree().quit(0)
