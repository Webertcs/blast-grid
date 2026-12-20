shader_type spatial;
uniform sampler2D deck:source_color,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D steel:source_color,repeat_enable,filter_linear_mipmap_anisotropic;
uniform vec2 ice[4];
varying vec3 p;
void vertex(){p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
void fragment(){
 vec2 uv=p.xz/1.55;
 vec2 tile=abs(fract(uv+.5)-.5);
 float edge=smoothstep(.478,.5,max(tile.x,tile.y));
 vec3 grain=texture(steel,uv*.17).rgb;
 vec3 plate=texture(deck,uv*.113+grain.r*.013).rgb;
 float mottling=texture(steel,uv*.37).g+texture(deck,uv*.72).r;
 float frost=0.;
 for(int i=0;i<4;i++){
  vec2 diff=p.xz-ice[i];
  float d=length(diff*vec2(.9,1.08))+.68*mottling+.09*sin(diff.x*9.+diff.y*5.);
  frost=max(frost,1.-smoothstep(1.13,2.04,d));
 }
 vec3 base=(plate*.32+grain*.44+vec3(.035,.041,.044))*vec3(.86,.94,1.);
 ALBEDO=mix(base*(1.-edge*.53),vec3(.12,.28,.35)+plate*.61+grain*.38,frost*.84);
 METALLIC=.37-frost*.31;
 ROUGHNESS=.65-frost*.47;
}
