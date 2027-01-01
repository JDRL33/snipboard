shader_type spatial;
render_mode diffuse_toon, specular_disabled, cull_disabled;

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform vec4 tint : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform float uv_scale = 1.0;

void fragment() {
	vec3 c = texture(albedo_tex, UV * uv_scale).rgb;
	ALBEDO = c * tint.rgb;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}
