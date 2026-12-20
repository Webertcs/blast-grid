extends "res://tools/bake_enemy32.gd"

const ART = "res://assets/environments/reactor_core/"
const PARTS = ["reactor_core","industrial_turbine","industrial_generator","industrial_transformer","energy_crate"]

func _initialize():
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(ART+"optimized"))
	if not bake("juggernaut/juggernaut_hexapod",false):
		quit(1)
		return
	for part in PARTS:
		var src = ART+part+".glb"
		var doc = GLTFDocument.new()
		var state = GLTFState.new()
		if doc.append_from_file(src,state)!=OK:
			quit(1)
			return
		var scene = doc.generate_scene(state)
		var model = scene.find_children("*","MeshInstance3D",true,false)[0]
		var mesh = ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,model.mesh.surface_get_arrays(0))
		for size in [1024,512]:
			if not save_mesh(mesh,model.mesh.surface_get_material(0),part,src,size):
				quit(1)
				return
		print("BAKED ",part," ",mesh.get_aabb())
		scene.free()
	quit()

func save_mesh(mesh,original,stem,src,size):
	var output = "hexapod" if stem.begins_with("juggernaut/") else stem
	return super.save_mesh(mesh,original,"../environments/reactor_core/optimized/"+output,src,size)

# Each side fans into rear diagonal, lateral and front legs.
func weights(p:Vector3,_hound:bool) -> Array:
	var x = absf(p.x)
	var row = 0 if p.z<-.28*x else (2 if p.z>maxf(.33,.68*x) else 1)
	var leg = 1+row*2+int(p.x>0.)
	var radius = Vector2(x,p.z).length()
	var root = .34 if row==0 else .41
	if radius<.64:
		return [0,leg,smoothstep(root,.62,radius)]
	return [leg,leg+6,smoothstep(.64,.88,radius)]
