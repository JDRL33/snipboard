shader_type canvas_item;
// Máscara de mira telescópica: oscurece fuera del círculo y añade viñeta interior.

uniform float radius = 0.44;
uniform float aspect = 1.7778;
uniform vec4 tint : source_color = vec4(0.05, 0.032, 0.02, 1.0);

void fragment() {
	vec2 p = (UV - vec2(0.5)) * vec2(aspect, 1.0);
	float d = length(p);
	float mask = smoothstep(radius - 0.003, radius + 0.003, d);
	float inside = 1.0 - mask;
	float vig = smoothstep(radius * 0.6, radius, d) * 0.42 * inside;
	float alpha = clamp(mask * 0.975 + vig + inside * 0.045, 0.0, 1.0);
	COLOR = vec4(tint.rgb, alpha);
}
