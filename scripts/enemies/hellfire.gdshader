shader_type spatial;
render_mode unshaded,cull_disabled,blend_mix,depth_draw_never;
uniform float length_m = 1.;
uniform float mode = 0.;
uniform bool plasma = false;
uniform bool upright = false;
uniform float fade = 1.;
float hash(vec2 p){
	return fract(sin(dot(p,vec2(43.17,18.73)))*18431.47);
}
float noise(vec2 p){
	vec2 f=fract(p);
	vec2 i=floor(p);
	f=f*f*(3.-2.*f);
	return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1)),f.x),f.y);
}
void fragment(){
	float x=UV.y*length_m;
	float a=abs(UV.x*2.-1.);
	float time=TIME;
	if(mode<.5){
		float stripe=step(.68,fract(x*1.13+a*.42-time*1.65));
		float rail=smoothstep(.82,.9,a);
		ALBEDO=plasma?vec3(.31,.73,1.):mix(vec3(1.,.045,.005),vec3(1.,.68,.09),min(1.,rail+.34*stripe));
		ALPHA=.27+.13*sin(time*16.)+.36*stripe+.35*rail;
	}else{
		float n=noise(vec2(x*2.9-time*9.,UV.x*4.+time*2.));
		n+=.42*noise(vec2(x*6.5-time*19.,UV.x*8.-time*3.));
		float d=upright?UV.x:a;
		float f=clamp(1.-d*1.34+n*.74-.21,0.,1.);
		vec3 c=mix(vec3(.82,.028,.001),vec3(1.,.38,.01),smoothstep(.12,.61,f));
		c=mix(c,vec3(1.,.97,.54),smoothstep(.61,.94,f));
		ALBEDO=mode>1.5?vec3(.19,.205,.224)*n:c;
		ALPHA=fade*(mode>1.5?.51*n*(1.-d):smoothstep(.0,.25,f));
	}
}
