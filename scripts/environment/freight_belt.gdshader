shader_type spatial;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
varying vec2 p;
void vertex(){
	p=VERTEX.xz;
}
void fragment(){
	float x=p.x-TIME*1.15;
	float slat=fract(x*5.16129);
	float joint=smoothstep(.0,.1,slat)*(1.-smoothstep(.91,1.,slat));
	float grain_value=texture(grain,vec2(x,p.y)).r;
	float rail=smoothstep(.26,.28,abs(p.y));
	vec3 rubber=vec3(.028,.039,.046)*(.66+grain_value);
	vec3 steel=vec3(.21,.245,.26)*(.6+grain_value*.48);
	vec3 surface=mix(rubber,steel,rail)*(.28+.72*joint);
	float band=abs(fract((x+abs(p.y)*.81)*.64516)-.5);
	float arrow=(1.-smoothstep(.032,.046,band))*(1.-smoothstep(.20,.22,abs(p.y)));
	ALBEDO=mix(surface,vec3(.84,.46,.085),arrow);
	EMISSION=vec3(.25,.12,.012)*arrow;
	ROUGHNESS=.75-rail*.26;
	METALLIC=.24+rail*.45;
}
