shader_type spatial;
render_mode unshaded,cull_disabled,depth_draw_never;
void fragment(){
	vec2 p = UV-.5;
	float r=length(p);
	float line=abs(p.y-.36*sin(TIME*3.));
	ALBEDO=vec3(.21,.89,.9);
	ALPHA=(1.-smoothstep(.41,.49,r))*(.07+.65*(1.-smoothstep(.006,.024,line))+.33*(1.-smoothstep(.005,.016,abs(r-.39))));
}
