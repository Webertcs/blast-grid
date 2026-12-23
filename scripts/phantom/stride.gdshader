shader_type spatial;
uniform sampler2D paint : source_color,filter_linear_mipmap;
uniform sampler2D detail : hint_normal;
uniform float stride;
uniform float charge;
void vertex(){
	float leg=1.-smoothstep(.12,.56,VERTEX.y);
	float crouch=smoothstep(.0,.55,VERTEX.y);
	VERTEX.y-=charge*.17*crouch;
	VERTEX.x+=sign(VERTEX.x)*charge*.09*sin(crouch*3.14159);
	float beat=stride*sign(VERTEX.x*VERTEX.z);
	VERTEX.z+=leg*beat*.15;
	VERTEX.y+=leg*max(beat,0.)*.135;
}
void fragment(){
	ALBEDO=texture(paint,UV).rgb*1.28;
	NORMAL_MAP=texture(detail,UV).rgb;
	ROUGHNESS=.48;
	METALLIC=.52;
	EMISSION=vec3(.85,.17,.01)*charge*pow(1.-abs(dot(NORMAL,VIEW)),2.);
}
