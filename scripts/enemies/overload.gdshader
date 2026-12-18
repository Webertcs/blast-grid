shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never;
uniform float power = 1.;
uniform float extent = 1.;
uniform bool reduced = false;
uniform bool charging = false;
uniform bool impact = false;

// Piecewise noise maintains continuous filaments along the discharge.
float hash(float k) {return fract(sin(k*35.717)*1745.71);}
float arc(float u) {
	float i=floor(u);
	return mix(hash(i),hash(i+1.),fract(u))-.5;
}
void fragment(){
	vec2 p=UV*2.-1.;
	float t=TIME;
	vec3 light=vec3(0.);
	if (charging || impact) {
		float r=length(p);
		float pulse=.92+.08*sin(t*39.);
		float a=atan(p.y,p.x);
		float energy=power*pulse;
		float hot=1.-smoothstep(.02,.055+.095*energy,r);
		light=vec3(1.,.12,.018)*exp(-6.*r)*3.+vec3(1.,.86,.56)*hot*2.;
		if(charging && !reduced) {
			float lane=floor(a*5.);
			float seed=hash(lane);
			float inward=fract(t*(1.3+seed)+seed);
			float angle=fract(a*5.)-.5;
			float dust=1.-smoothstep(0.,1.,length(vec2(angle*10.,(r-1.+inward)*16.)));
			float spark=abs(angle-.55*arc(r*18.+floor(t*24.)+lane*7.));
			light+=vec3(1.,.54,.19)*(dust*1.8+(1.-smoothstep(.01,.055,spark))*step(.74,seed)*step(r,.55*power));
		}
		light*=energy*(1.-smoothstep(.75,1.,r));
	} else {
		float x=abs(p.x);
		float u=UV.y*extent;
		float wave=sin(u*13.+t*52.);
		float width=.087+wave*.012;
		float hot=1.-smoothstep(width*.44,width,x);
		light=vec3(1.,.026,.006)*exp(-4.9*x)*2.4;
		light+=vec3(1.,.32,.035)*exp(-12.*x)*2.6+vec3(1.,.96,.85)*hot*2.;
		if(!reduced) {
			float path=.42*arc(u*2.+floor(t*28.))+.15*arc(u*11.-t*17.);
			float filament=abs(x-.32-path-.07*wave);
			light+=vec3(1.,.45,.16)*(1.-smoothstep(.006,.033,filament))*(.62+.38*sin(u*4.+t*36.));
			light+=vec3(.6,.12,.015)*exp(-24.*abs(x-.21-.08*wave));
		}
		light*=power*(1.-smoothstep(.72,1.,x));
	}
	ALBEDO=light;
	ALPHA=1.;
}
