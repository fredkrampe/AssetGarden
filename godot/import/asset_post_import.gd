@tool
extends EditorScenePostImport
## Runs on every imported GLB (set as the default scene import script in project.godot).
##
## Collision needs no code here: the cleanup stage exports a hull named "<id>_col-convcolonly",
## and Godot's importer turns that suffix into a StaticBody3D with a convex shape.
## Not done yet: emissive setup for the magic accents (the cleanup stage bakes no emissive mask).


func _post_import(scene: Node) -> Object:
	var source := get_source_file()
	if scene.find_children("*", "CollisionShape3D", true, false).is_empty():
		push_warning("%s: no collision shape was imported" % source)
	for node in scene.find_children("*", "MeshInstance3D", true, false):
		var mesh_instance := node as MeshInstance3D
		# Static props contribute to and receive global illumination (SDFGI).
		mesh_instance.gi_mode = GeometryInstance3D.GI_MODE_STATIC
	scene.set_meta("assetgarden_source", source)
	return scene
