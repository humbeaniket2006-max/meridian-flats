shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_schlick_ggx;
// garden plants. Their own plain shader, because the built-in cut-out material came out black at the Low level in the software driver
uniform sampler2D tex : source_color, filter_linear_mipmap;
void fragment() {
	vec4 a = texture(tex, UV); ALPHA = a.a; ALPHA_SCISSOR_THRESHOLD = 0.45; ALBEDO = a.rgb * vec3(0.58, 0.62, 0.52); ROUGHNESS = 0.85; SPECULAR = 0.12; if (!FRONT_FACING) NORMAL = -NORMAL; // undoes the engine's own flip: leaves are lit from above on both sides
}
