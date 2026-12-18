shader_type spatial;
render_mode blend_mix,cull_back;
uniform bool glass=true;
uniform float fracture=.0;
uniform sampler2D grain:repeat_enable,filter_linear_mipmap;
void fragment(){
	float edge=pow(1.-abs(dot(NORMAL,VIEW)),2.);
	float n=texture(grain,UV*vec2(3.,1.)).r;
	float fluid=texture(grain,UV*vec2(2.,1.)+vec2(.0,TIME*.08)).r;
	float band=smoothstep(.87,.995,cos(UV.x*37.+n*.13));
	float split=abs(UV.y-.44-(UV.x-.45)*.78-.13*n-.011*sin(UV.x*153.));
	float crack=fracture*(1.-smoothstep(.002,.012,split))*step(.23,UV.x)*step(UV.x,.79);
	vec3 culture=mix(vec3(.013,.093,.067),vec3(.37,.61,.13),fluid);
	ROUGHNESS=glass?.12+n*.17:.32;
	METALLIC=glass?.27:.02;
	ALBEDO=glass?vec3(.31,.5,.52):culture;
	EMISSION=glass?vec3(.51,.83,.91)*(edge*.47+band*.28+crack):culture*(.22+fluid*.39);
	ALPHA=glass?clamp(.10+band*.19+edge*.55+crack*.78,.08,.9):.35;
}
