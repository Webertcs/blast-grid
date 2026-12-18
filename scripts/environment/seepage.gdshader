shader_type spatial;
render_mode blend_mix,depth_draw_never;
uniform sampler2D grain:filter_linear_mipmap,repeat_enable;
uniform float phase=0.;
varying vec2 p;
void vertex(){p=VERTEX.xz/1.31;}
void fragment(){
	float r=length(p);
	float t=TIME*.064;
	float a=texture(grain,p*.49+vec2(.0,t)).r;
	float b=texture(grain,p*.82+vec2(t,a*.18)).r;
	float liquid=smoothstep(.27,.62,a*.57+b*.43);
	float fill=1.-smoothstep(.5,1.,r+.27-.49*a);
	float swirl=sin(a*26.+b*17.+TIME*1.7);
	float foam=smoothstep(.86,.998,swirl);
	float rim=smoothstep(.94,.989,r);
	vec3 c=phase<.5?vec3(.11,.24,.12):(phase<1.5?vec3(.99,.38,.035):vec3(.29,.62,.12));
	float hot=phase<.5?.15:(phase<1.5?.62+.32*sin(TIME*14.):.89);
	ALBEDO=mix(vec3(.015,.032,.021),c*.36,liquid);
	ROUGHNESS=.23+foam*.18;
	METALLIC=.13;
	NORMAL_MAP=vec3(.5+.12*swirl,.5+.18*(b-.5),1.);
	EMISSION=c*hot*(.23+liquid*.42+foam*.32+rim*.69);
	ALPHA=clamp(.09+fill*.76+rim*.87+phase*.13,.0,.96);
}
