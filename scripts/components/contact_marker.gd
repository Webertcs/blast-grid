extends Node3D

var rim: MeshInstance3D
var ink: StandardMaterial3D
var pulse: Tween
var normal: Color

func attach(body: CharacterBody3D, height: float, radius: float, color: Color) -> void:
	body.add_child(self)
	position.y = 0.078 - height
	normal = Color(color, 0.0)
	var shadow := CylinderMesh.new()
	shadow.top_radius = radius
	shadow.bottom_radius = radius
	shadow.radial_segments = 20
	shadow.height = 0.004
	part(shadow, Color(0.01,0.015,0.025,0.35))
	var ring := TorusMesh.new()
	ring.outer_radius = radius
	ring.inner_radius = radius - 0.035
	ring.rings = 24
	ring.ring_segments = 5
	rim = part(ring, normal)
	rim.hide()
	rim.position.y = 0.01
	ink = ring.material

func part(mesh: PrimitiveMesh, color: Color) -> MeshInstance3D:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = color
	mesh.material = mat
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(instance)
	return instance

func highlight(color: Color, duration: float, cycles := 1) -> void:
	if pulse:
		pulse.kill()
	rim.show()
	ink.albedo_color = normal
	rim.scale = Vector3.ONE
	pulse = create_tween().set_loops(cycles)
	pulse.finished.connect(rim.hide)
	pulse.tween_property(ink, "albedo_color", color, 0.06)
	pulse.parallel().tween_property(rim, "scale", Vector3.ONE * 1.25, 0.06)
	pulse.tween_property(ink, "albedo_color", normal, duration / cycles - 0.06)
	pulse.parallel().tween_property(rim, "scale", Vector3.ONE, duration / cycles - 0.06)
