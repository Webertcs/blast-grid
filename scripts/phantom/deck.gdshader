shader_type spatial;
uniform sampler2D plate : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float upper = 0.;
varying vec3 world;
void vertex(){world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
float height_at(vec2 p){return dot(texture(plate,p).rgb,vec3(.33));}
void fragment(){
	vec2 grid=world.xz/2.4+.5;
	vec2 id=floor(grid);
	float n=fract(sin(dot(id,vec2(17.1,39.8)))*137.7);
	vec2 uv=grid*.5;
	vec3 base=texture(plate,uv).rgb;
	float a=height_at(uv+vec2(.002,0.))-height_at(uv-vec2(.002,0.));
	float b=height_at(uv+vec2(0.,.002))-height_at(uv-vec2(0.,.002));
	vec2 edge=abs(fract(grid)-.5);
	float wear=smoothstep(.47,.5,max(edge.x,edge.y));
	ALBEDO=base*mix(vec3(1.16,1.09,.98),vec3(1.02,1.14,1.21),upper)*(.88+n*.32+upper*.17)+.062*wear;
	METALLIC=.45+.16*upper;
	ROUGHNESS=clamp(.66-n*.16-wear*.2+a-upper*.08,.28,.85);
	NORMAL_MAP=vec3(.5+clamp(vec2(a,b)*2.,vec2(-.26),vec2(.26)),1.);
	AO=1.-.22*wear;
}
