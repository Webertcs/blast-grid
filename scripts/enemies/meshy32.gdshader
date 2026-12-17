shader_type spatial;
uniform sampler2D base_map : source_color, filter_linear_mipmap;
uniform sampler2D normal_map : hint_normal, filter_linear_mipmap;
uniform sampler2D orm : filter_linear_mipmap;
uniform vec3 energy : source_color = vec3(1.,.25,.05);
uniform float power = 1.;
uniform float lift = 1.;
uniform float heat = 0.;
uniform float hit = 0.;
void fragment() {
	vec3 paint=texture(base_map,UV).rgb;
	vec3 packed_map=texture(orm,UV).rgb;
	float mask=smoothstep(.08,.37,paint.r-max(paint.g,paint.b)*1.7);
	float hot=heat*heat*(.63+.23*sin(TIME*22.)+.14*sin(TIME*47.));
	float wear=heat*smoothstep(.41,.82,packed_map.g);
	ALBEDO=mix(paint*1.16*lift,energy,mask*.76)*(1.-wear*.39);
	METALLIC=packed_map.b*.78;
	ROUGHNESS=clamp(packed_map.g+.08+wear*.18,.28,.94);
	NORMAL_MAP=texture(normal_map,UV).rgb;
	NORMAL_MAP_DEPTH=.75;
	EMISSION=energy*mask*(power+hot)+vec3(.33,.038,.002)*hot*wear+vec3(hit*.52);
}
