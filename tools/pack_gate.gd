extends SceneTree
func _initialize():
	var doc=GLTFDocument.new()
	var state=GLTFState.new()
	assert(doc.append_from_file("res://.godot/gate.glb",state)==OK)
	var shell=doc.generate_scene(state)
	var packed=PackedScene.new()
	assert(packed.pack(shell)==OK)
	assert(ResourceSaver.save(packed,"res://assets/environments/cryogenic_vault/extraction_gate.scn",ResourceSaver.FLAG_COMPRESS)==OK)
	print("GATE PASS ",shell.get_child_count())
	shell.free()
	quit()
