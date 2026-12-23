extends Node3D

signal opened
enum Phase { LOCKED, UNLOCKING, OPEN, CROSSING }
var phase := Phase.LOCKED
var model = preload("res://assets/environments/cryogenic_vault/extraction_gate.scn").instantiate()
var indicator := StandardMaterial3D.new()
var lamp := OmniLight3D.new()
var sign_panel := Label3D.new()
var game

func setup(session, threshold):
	game = session
	position = threshold+Vector3(-.83,0,-.08)
	model.scale.x = .78
	add_child(model)
	indicator.emission_enabled = true
	indicator.emission_energy_multiplier = 3.
	for mesh in model.find_children("*","MeshInstance3D",true,false):
		for i in mesh.mesh.get_surface_count():
			var source = mesh.get_active_material(i)
			var mat = source.duplicate()
			match source.resource_name:
				"Void":
					# The recess stays dark even under the steam burst lights.
					var recess = ShaderMaterial.new()
					recess.shader = Shader.new()
					recess.shader.code = """
shader_type spatial;
render_mode unshaded;
varying vec3 local;
void vertex(){local=VERTEX;}
void fragment(){
 vec2 q=abs(vec2(local.x,local.y-1.28));
 float edge=max(q.x,q.y);
 float stripe=1.0-smoothstep(.018,.05,abs(edge-.93));
 ALBEDO=vec3(.003,.013,.024)+vec3(.01,.14,.18)*stripe;
}"""
					mesh.set_surface_override_material(i,recess)
					continue
				"Signal":
					mat = indicator
				"Armor","Chrome","Carbon":
					mat.metallic = .44
					mat.roughness = .32
					mat.uv1_triplanar = true
					mat.uv1_scale = Vector3.ONE*.63
					mat.albedo_texture = preload("res://assets/environments/reactor_core/reactor_floor.png")
					mat.roughness_texture = preload("res://assets/environments/cryogenic_vault/cryo_floor.jpeg")
					mat.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GRAYSCALE
					if source.resource_name=="Armor":
						mat.albedo_color = Color("#a2bfd0")
						mat.detail_enabled = true
						mat.detail_albedo = mat.roughness_texture
						mat.detail_blend_mode = BaseMaterial3D.BLEND_MODE_MIX
						mat.detail_mask = mat.roughness_texture
			mesh.set_surface_override_material(i,mat)
	add_child(lamp)
	lamp.position = Vector3(0,2.1,1.05)
	lamp.omni_range = 4.
	lamp.light_energy = 2.5
	var fill = OmniLight3D.new()
	add_child(fill)
	fill.position = Vector3(-.5,2.,1.85)
	fill.light_color = Color("#bcdcef")
	fill.light_energy = 4.5
	fill.omni_range = 4.
	add_child(sign_panel)
	sign_panel.position = Vector3(0,3.49,.35)
	sign_panel.font_size = 46
	sign_panel.pixel_size = .009
	sign_panel.no_depth_test = false
	set_state(Phase.LOCKED,"#ff3232","06  /  LOCKED")

func set_state(value, tint, caption):
	phase = value
	indicator.emission = Color(tint)
	indicator.albedo_color = Color(tint)
	lamp.light_color = Color(tint)
	sign_panel.modulate = Color(tint)
	sign_panel.text = caption.replace("06  /","07  /") if game.mission_key()=="phantom" else caption

func unlock():
	if phase!=Phase.LOCKED:
		return
	set_state(Phase.UNLOCKING,"#ffc329","06  /  CYCLING")
	game.audio.sound("servo",global_position,"boss_charge")
	var tween = create_tween()
	tween.tween_interval(.3)
	tween.tween_property(model.get_node("Left"),"position:x",-1.22,.85).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	tween.parallel().tween_property(model.get_node("Right"),"position:x",1.22,.85).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	await tween.finished
	set_state(Phase.OPEN,"#41ff99","06  /  EXTRACT")
	game.audio.sound("hiss",global_position,"vent")
	for side in [-1,1]:
		preload("res://scripts/environment/vault_fx.gd").burst(game,global_position+Vector3(side,.1,.55),true)
	game.presentation.cue("pickup")
	game.tactical_hud.notice("EXTRACTION OPEN   /   NORTH L2" if game.mission_key()=="phantom" else "WARDEN DOWN   /   EXTRACTION OPEN   NE",3.)
	opened.emit()

func cross_gate(actor, camera):
	if phase!=Phase.OPEN:
		return
	phase = Phase.CROSSING
	var target = global_position+Vector3.FORWARD*.70
	actor.animation.play("walking_2_inplace",.1)
	var move = create_tween().set_parallel()
	move.tween_property(actor.model,"rotation:y",atan2(actor.global_position.x-target.x,actor.global_position.z-target.z)+PI,.14).from(wrapf(actor.model.rotation.y,0.,TAU))
	move.tween_property(actor,"global_position",target,.91)
	move.tween_property(camera,"size",7.5,.74).set_trans(Tween.TRANS_SINE)
	move.tween_property(camera,"position",global_position+Vector3.UP+camera.basis.z*30.,.74).set_trans(Tween.TRANS_SINE)
	var fade = CanvasLayer.new()
	fade.layer = 27
	add_child(fade)
	var black = ColorRect.new()
	fade.add_child(black)
	black.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	black.color = Color(0,0,0,0)
	move.tween_property(black,"color:a",1.,.41).set_delay(.58)
	await move.finished
	actor.hide()
	var reveal = create_tween()
	reveal.tween_property(black,"color:a",0.,.55)
	reveal.tween_callback(fade.queue_free)
