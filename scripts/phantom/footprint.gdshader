shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
uniform float reach;
uniform float radius;
uniform vec3 tint : source_color;
uniform int mode;
uniform float progress;
varying vec2 xy;

void vertex() {
	xy = VERTEX.xz;
}
void fragment() {
	vec2 p = xy;
	float edge;
	float flow = 0.;
	if (mode == 0) {
		// Swept contact capsule. Local +Z is the committed heading.
		p.y += reach*.5;
		edge = radius - length(vec2(p.x, p.y-clamp(p.y,0.,reach)));
		float bands = fract((p.y+abs(p.x)*.65-progress*4.)*.82);
		flow = .32*(1.-smoothstep(.045,.14,abs(bands-.5)));
	} else if (mode == 1) {
		edge = min(radius-length(p),p.y-.32*length(p));
	} else {
		edge = radius-max(abs(p.x),abs(p.y));
	}
	if (edge<0.) { discard; }
	float rim = 1.-smoothstep(.025,.085,edge);
	ALBEDO = tint*(1.+rim+progress*.55);
	ALPHA = .14 + rim*.52 + flow + progress*.10;
}
