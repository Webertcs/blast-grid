shader_type spatial;
render_mode unshaded, depth_draw_never;
uniform sampler2D screen : hint_screen_texture, filter_linear;
void fragment(){
	float rim = pow(1.-abs(dot(NORMAL,VIEW)),2.);
	vec2 offset = NORMAL.xy*.009*sin(TIME*8.+VERTEX.y*12.);
	ALBEDO = texture(screen,SCREEN_UV+offset).rgb + vec3(.57,.31,.09)*rim*.62;
	ALPHA = .83;
}
