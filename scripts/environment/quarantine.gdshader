shader_type spatial;
render_mode specular_schlick_ggx;
uniform sampler2D base_map:source_color,filter_linear_mipmap,repeat_enable;
uniform sampler2D details:hint_normal,filter_linear_mipmap,repeat_enable;
uniform sampler2D orm:filter_linear_mipmap,repeat_enable;
uniform sampler2D grime:filter_linear_mipmap,repeat_enable;
uniform bool deck=false;
uniform bool trim=true;
uniform float exposure=1.;
varying vec3 world;
varying vec3 slope;
void vertex(){
	world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	slope=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}
void fragment(){
	vec2 uv=world.xz+world.y*vec2(.67,1.23);
	vec3 base=texture(base_map,UV).rgb;
	vec3 packed_tex=texture(orm,UV).rgb;
	vec3 dust=texture(grime,uv*.39).rgb;
	vec3 soil=texture(grime,uv*.092).rgb;
	float corrosion=smoothstep(.64,.86,soil.r*.63+dust.r*.44);
	float streak=smoothstep(.54,.83,texture(grime,vec2(uv.x*1.7,uv.y*.12)).r);
	float runoff=streak*(1.-abs(slope.y))*.42;
	float scratch=smoothstep(.06,.50,dust.g);
	float oil=(1.-smoothstep(.27,.41,soil.r+dust.r*.12));
	float dirt=clamp(corrosion+runoff+.14*oil,0.,.94);
	float ao=trim?packed_tex.r:1.;
	vec3 plating=base*exposure*(.79+dust.b*.36+soil.r*.2);
	vec3 rust=vec3(.172,.064,.025)*(.42+dust.r);
	plating=mix(plating,rust,dirt*.59);
	plating=mix(plating,vec3(.38,.41,.44),scratch*.32);
	if(deck){
		vec2 tile=abs(mod(world.xz+.775,1.55)-.775);
		float edge=smoothstep(.701,.772,max(tile.x,tile.y));
		plating*=mix(vec3(.85,1.,1.1),vec3(.36,.41,.42),edge);
		ao*=1.-edge*.5;
	}
	ALBEDO=plating*(1.-oil*.41);
	METALLIC=clamp(packed_tex.b*.8+scratch*.3-dirt*.53,.03,.86);
	ROUGHNESS=clamp(.19+packed_tex.g*.62+dirt*.23-.26*oil-scratch*.14,.24,.94);
	AO=clamp(ao*(.79+dust.r*.33),.25,1.);
	AO_LIGHT_AFFECT=.62;
	vec3 bump=texture(details,UV).rgb;
	bump.xy+=vec2(dFdx(dust.r),dFdy(dust.r))*.24;
	NORMAL_MAP=bump;
	NORMAL_MAP_DEPTH=.87;
}
