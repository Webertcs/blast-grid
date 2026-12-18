shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
uniform sampler2D scene : hint_screen_texture, repeat_disable, filter_linear;
uniform float power = 1.;
void fragment(){
	float x=UV.x*2.-1.;
	float ripple=sin(UV.y*127.+TIME*41.+x*6.);
	vec2 shift=vec2(ripple,cos(UV.y*73.-TIME*28.))*.0018*power;
	ALBEDO=textureLod(scene,SCREEN_UV+shift,0.).rgb;
	ALPHA=.52*power*(1.-smoothstep(.42,1.,abs(x)));
}
