shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never;
uniform float power = 1.;

uniform bool core = false;
varying float along;

void vertex(){
	along = VERTEX.y;
	float wobble = sin(along*7.1+TIME*49.)*.08+sin(along*19.-TIME*72.)*.04;
	VERTEX.xz *= (1.+wobble)*sqrt(power);
}

void fragment(){
	float facing = abs(dot(NORMAL,VIEW));
	float ribbon = sin(along*5.-TIME*36.+UV.x*19.)*.5+.5;
	float streak = pow(ribbon,5.);
	vec3 shell = mix(vec3(1.,.028,.005),vec3(1.,.38,.035),facing*facing);
	ALBEDO = core ? vec3(1.8,1.5,1.22) : shell+vec3(.7,.13,.01)*streak;
	ALPHA = power*(core ? 1. : .36+.55*facing+.18*streak);
}
