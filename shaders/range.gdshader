shader_type spatial;
render_mode cull_disabled, specular_disabled, shadows_disabled;
#include "noise.gdshaderinc"
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic, repeat_disable; uniform sampler2D nrm : filter_linear_mipmap_anisotropic, repeat_disable; uniform vec3 haze = vec3(0.6, 0.68, 0.78); uniform float veil = 0.0; varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() { // conifers cover the lower slopes, thinning out towards the rock
	vec3 a = texture(tex, UV).rgb * 0.62; a = mix(a, vec3(dot(a, vec3(0.33))), 0.35); float ang = atan(wp.x, wp.z) * 900.0, n = vn(vec2(ang * 0.02, wp.y * 0.012)) * 0.6 + vn(vec2(ang * 0.09, wp.y * 0.04)) * 0.4, top = 90.0 + 330.0 * n; float f = 1.0 - smoothstep(top - 70.0, top, wp.y);
	float tree = vn(vec2(ang * 0.55, wp.y * 0.10)) * 0.55 + vn(vec2(ang * 1.3, wp.y * 0.24)) * 0.45; f *= smoothstep(0.18, 0.40, tree + (1.0 - smoothstep(top - 220.0, top, wp.y)) * 0.35);
	ALBEDO = mix(a, mix(vec3(0.010, 0.021, 0.013), vec3(0.050, 0.072, 0.036), tree), f); NORMAL = normalize((VIEW_MATRIX * vec4(texture(nrm, UV).xyz * 2.0 - 1.0, 0.0)).xyz); ROUGHNESS = 1.0; FOG = vec4(haze, mix(mix(0.12, 0.36, smoothstep(0.0, 420.0, wp.y)) + 0.10 * smoothstep(1500.0, 4200.0, length(wp.xz)), 1.0, veil * smoothstep(420.0, 0.0, wp.y))); }
