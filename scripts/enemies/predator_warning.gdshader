shader_type spatial;
render_mode unshaded,cull_disabled,depth_draw_never;
uniform bool corridor=false;
uniform vec4 tint:source_color=vec4(1.,.22,.06,1.);
uniform float pulse=.0;
uniform float radius=1.;
uniform int cover_count=0;
uniform vec4 cover[24];
// Slab intersection for the same three parallel sight lines as Hunter.
bool blocked(vec4 rect,vec2 offset,vec2 delta){
	vec2 inv=1./(delta+vec2(.00001));
	vec2 a=(rect.xy-offset)*inv;
	vec2 b=(rect.zw-offset)*inv;
	vec2 lo=min(a,b);
	vec2 hi=max(a,b);
	return max(max(lo.x,lo.y),0.)<min(min(hi.x,hi.y),1.);
}
varying vec2 local;
void vertex(){local=VERTEX.xz/radius;}
void fragment(){
	vec2 p=abs(UV-.5)*2.;
	if(cover_count>0){
		vec2 delta=local*radius;
		vec2 side=vec2(-delta.y,delta.x)*.43/max(length(delta),.0001);
		for(int i=0;i<cover_count;i++){
			if(blocked(cover[i],vec2(0.),delta)||blocked(cover[i],side,delta)||blocked(cover[i],-side,delta)){discard;}
		}
	}
	float d=corridor?max(p.x,p.y):length(local);
	float border=smoothstep(.89,.965,d);
	float wave=smoothstep(.89,.99,fract((corridor?UV.y:d)*3.-TIME*1.6));
	ALBEDO=mix(tint.rgb,vec3(1.,.71,.36),border*.48);
	ALPHA=.086+pulse*.042+border*.48+wave*.12;
}
