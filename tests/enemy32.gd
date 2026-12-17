extends SceneTree

const P = preload("res://scripts/components/game_progress.gd")
var checks = 0
var errors = 0

func _initialize():
	run.call_deferred()

func check(ok,title):
	checks += 1
	if not ok:
		errors += 1
		push_error("FAILED "+title)

func inspect(r,stem,low):
	var v = r.visual_model
	var mesh = v.surface.mesh
	var file = "res://assets/enemies/"+stem
	check(mesh.get_meta("original_sha256")==FileAccess.get_sha256(file+".glb"),"source hash")
	check(mesh.get_surface_count()==1 and mesh.surface_get_array_index_len(0)==30000,"triangles")
	check(v.skeleton.get_bone_count()==(17 if v.dog else 11),"rig")
	check(v.surface.skin.get_bind_count()==v.skeleton.get_bone_count(),"skin")
	var data = mesh.surface_get_arrays(0)
	var weights = data[Mesh.ARRAY_WEIGHTS]
	var ids = data[Mesh.ARRAY_BONES]
	var valid = true
	for i in range(0,weights.size(),4):
		if absf(1.-weights[i]-weights[i+1])>.001 or maxi(ids[i],ids[i+1])>=v.skeleton.get_bone_count():
			valid = false
			break
	check(valid,"valid weights")
	for key in ["normal_map","base_map","orm"]:
		var tex = v.finish.get_shader_parameter(key)
		check(tex!=null and tex.get_width()==(512 if low else 1024) and tex.get_height()==tex.get_width(),key)
	check(v.skeleton.transform.basis.z.normalized().is_equal_approx(Vector3.BACK),"front +Z")
	check(absf((v.skeleton.transform*mesh.get_aabb()).position.y+.55-.012)<.003,"foot alignment")
	check(is_equal_approx(r.find_children("*","CollisionShape3D",true,false)[0].shape.radius,.42 if v.dog else .54),"collision")
	if v.dog:
		v.pose(.016)
		check(v.state=="ALERT","alert before pursuit")
	var started = Time.get_ticks_usec()
	for frame in 1200:
		v.phase = fposmod(frame*.033,1.)
		v.speed = 2.
		v.pose(.016)
	print("METRIC ",stem," low=",low," us per pose ",(Time.get_ticks_usec()-started)/1200.)
	var old = v.skeleton.get_bone_pose(2)
	v.phase = .78
	v.speed = 1.8
	v.pose(.5)
	check(not old.is_equal_approx(v.skeleton.get_bone_pose(2)),"leg swing")
	check(v.state==("WALK" if v.dog else "HEAVY WALK"),"gait")
	v.speed=0
	v.pose(.5)
	check(v.state=="IDLE","idle")

func run():
	if not ProjectSettings.globalize_path("user://").replace("\\","/").begins_with(ProjectSettings.globalize_path("res://.godot/qa/").replace("\\","/")):
		quit(2)
		return
	for low in [false,true]:
		P.save_setting("low_fx",low)
		seed(42)
		change_scene_to_file(P.CARGO)
		await scene_changed
		var g = current_scene.systems
		g.set_physics_process(false)
		g.ash.set_physics_process(false)
		for r in g.sentinels:
			r.set_physics_process(false)
		var k = get_first_node_in_group("stalkers")
		var rig = k.visual_model
		inspect(k,"stalker/stalker",low)
		rig.speed = 3
		rig.pose(.05)
		check(rig.state=="RUN","run")
		k.tactics.path = [Vector3.ZERO]
		rig.pose(.05)
		check(rig.state=="BOMB AVOIDANCE","escape")
		k.tactics.path.clear()
		k.tactics.kicking = MeshInstance3D.new()
		rig.pose(.05)
		check(rig.state=="BOMB KICK","kick preparation")
		k.tactics.kicking.free()
		k.tactics.kicking=null
		rig.pose(.05)
		check(rig.kick>0,"kick release")
		check(not k.receive_blast(101) and rig.hit>0,"stalker hit")
		check(k.receive_blast(102) and rig.dying and rig.get_parent()==g,"stalker destruction")
		for r in g.sentinels:
			r.queue_free()
		g.sentinels.clear()
		g.spawn_boss()
		var boss=g.sentinels[0]
		boss.set_physics_process(false)
		var v=boss.visual_model
		inspect(boss,"juggernaut/juggernaut_armed",low)
		boss.position=Vector3(-3.1,.55,0)
		boss.begin("GROUND SHOCK")
		v.pose(.1)
		check(v.state=="GROUND SHOCK" and boss.warning==boss.WINDUP,"shock warning")
		boss.execute()
		check(v.slam>0 and boss.recovery>0,"slam")
		for i in 6:
			boss.receive_blast(200+i)
		check(boss.stage()==2 and boss.armor==10,"stage two")
		boss.aim=Vector3.RIGHT
		boss.begin("BERSERKER CHARGE")
		v.pose(.5)
		check(v.state=="BERSERKER CHARGE" and v.basis.z.is_equal_approx(Vector3.RIGHT),"aim")
		boss.execute()
		var start=boss.position
		boss.warning=0
		boss._physics_process(.016)
		check(absf(boss.position.distance_to(start)-.128)<.001,"physical charge")
		boss.travel=0
		boss.begin("MAGNETIC PULSE")
		v.pose(.1)
		check(v.state=="MAGNETIC PULSE" and v.finish.get_shader_parameter("power")>2,"rifle energy")
		boss.execute()
		boss.warning=0
		boss.recovery=0
		for i in 6:
			boss.receive_blast(300+i)
		v.pose(.5)
		check(boss.stage()==3 and v.state=="OVERDRIVE" and v.finish.get_shader_parameter("heat")==1.,"overdrive")
		boss.rest()
		v.pose(.1)
		check(v.state=="RECOVERY" and v.finish.get_shader_parameter("heat")==0.,"recovery")
		boss.receive_blast(501)
		check(boss.receive_blast(502) and v.dying,"boss destruction")
		boss.queue_free()
		for frame in 40:
			await process_frame
		check(not is_instance_valid(v) and not is_instance_valid(rig),"cleanup")
	current_scene.queue_free()
	for i in 18:
		OS.delay_msec(10)
		await process_frame
	print("ENEMY32 COMPLETE ",checks," checks ",errors," failures")
	quit(1 if errors else 0)
