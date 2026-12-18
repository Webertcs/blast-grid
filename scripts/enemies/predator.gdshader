shader_type spatial;
uniform sampler2D base_map : source_color, filter_linear_mipmap;
uniform sampler2D normal_map : hint_normal, filter_linear_mipmap;
uniform sampler2D orm : filter_linear_mipmap;
uniform float veil = 0.;
uniform float rage = 0.;
uniform float flash = 0.;
uniform float echo = 0.;
uniform float rush=0.;
varying vec3 pos;
void vertex(){
	pos=VERTEX;
	VERTEX.z-=rush*.16*(1.+sin(VERTEX.y*23.+TIME*41.));
	VERTEX.x+=echo*.016*sin(VERTEX.y*32.+TIME*17.);
}
void fragment(){
	float noise=fract(sin(dot(floor(pos*51.),vec3(17.13,47.4,63.1)))*4368.5);
	float fade=veil*(.57+.25*sin(pos.y*6.+TIME*3.));
	if(noise<fade*.78+echo*.42)discard;
	vec3 c=texture(base_map,UV).rgb;
	vec3 m=texture(orm,UV).rgb;
	float edge=pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),2.);
	float scan=smoothstep(.62,.91,sin(FRAGCOORD.y*.73+TIME*9.));
	vec3 signal_color=mix(vec3(1.,.026,.012),vec3(1.,.008,.014),rage);
	float hot=smoothstep(.018,.20,c.r-max(c.g,c.b));
	vec3 armor=pow(c,vec3(.83))*1.32+vec3(.035,.033,.032)*m.r;
	ALBEDO=mix(armor*(1.-hot*.75),vec3(.09,.32,.37),echo*.76);
	ROUGHNESS=clamp(m.g,.34,.81);
	METALLIC=m.b*.56;
	NORMAL_MAP=texture(normal_map,UV).rgb;
	EMISSION=signal_color*(hot*(1.48+rage*.42)+rage*(.07+.045*sin(11.*TIME+pos.y*6.)))
		+edge*mix(vec3(.42,.24,.19),vec3(.62,.18,.12),rage)
		+vec3(.05,.78,.86)*(echo+veil)*(edge+scan*.37)+vec3(flash*.36);
}
