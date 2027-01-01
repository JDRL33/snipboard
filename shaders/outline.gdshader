shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled;

uniform float width = 0.02;
uniform vec4 color : source_color = vec4(0.16, 0.09, 0.05, 1.0);

void vertex() {
	VERTEX += NORMAL * width;
}

void fragment() {
	ALBEDO = color.rgb;
}
