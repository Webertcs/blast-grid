shader_type spatial;
uniform sampler2D grain : repeat_enable,filter_linear_mipmap;
uniform sampler2D relief : hint_normal,repeat_enable,filter_linear_mipmap;
varying vec2 deck;
void vertex(){
	deck=(MODEL_MATRIX*vec4(VERTEX,1.)).xz;
}
float stripe(float d,float w){
	return 1.-smoothstep(w,w+0.012,abs(d));
}
void fragment(){
	vec2 cell=floor(deck/1.55+0.5);
	vec2 p=deck-cell*1.55;
	vec2 a=abs(p);
	float id=fract(dot(cell,vec2(.371,.713))+cell.x*cell.y*.147);
	vec2 uv=deck*.31+id;
	vec3 wear=texture(grain,uv).rgb;
	float scuff=texture(grain,deck*vec2(.095,.38)).g;
	float edge=max(a.x,a.y);
	float seam=stripe(edge-.735,.008);
	float bolt=stripe(length(a-.654),.027);
	float track=stripe(abs(deck.x+1.6)-.48,.08);
	float drain=step(.78,id)*step(.46,p.y)*step(p.y,.62)*step(a.x,.52);
	float slat=stripe(fract(p.x*13.)-.5,.31);
	float lane=stripe(abs(deck.y)-4.65,.03)*step(.27,fract(deck.x*.58));
	float paint=max(lane,stripe(abs(deck.y)-.91,.028)*step(-4.7,deck.x)*step(deck.x,7.));
	float corners=stripe(a.x-.55,.018)*step(.42,a.y)*step(a.y,.57);
	paint=max(paint,corners*step(.63,id));
	float marks=paint*smoothstep(.19,.56,wear.r);
	vec3 base=mix(vec3(.075,.093,.104),vec3(.15,.17,.18),id*.63);
	base*=.69+wear.r*.57+scuff*.18-.19*track;
	base=mix(base,vec3(.54,.36,.105),marks);
	base*=1.-.59*seam-.57*bolt;
	base=mix(base,vec3(.014+.067*slat),drain);
	ALBEDO=base;
	METALLIC=.42;
	ROUGHNESS=.66+wear.r*.2;
	NORMAL_MAP=texture(relief,uv).rgb;
	NORMAL_MAP_DEPTH=.38;
}
