shader_type spatial;
// The mountain ring: colour and bumps are baked by src/range.py. Haze thickens with distance and lies in the valleys.
render_mode cull_disabled, specular_disabled, shadows_disabled;
#include "noise.gdshaderinc"
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable; uniform sampler2D nrm : filter_linear_mipmap_anisotropic, repeat_enable; uniform vec3 haze = vec3(0.6, 0.68, 0.78); uniform float veil = 0.0; varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec4 n = texture(nrm, UV); vec2 q = n.xy * 2.0 - 1.0; vec3 w = vec3(q.x, sqrt(max(0.04, 1.0 - dot(q, q))), q.y); ALBEDO = texture(tex, UV).rgb; NORMAL = normalize((VIEW_MATRIX * vec4(w, 0.0)).xyz); ROUGHNESS = 1.0; AO = n.b; AO_LIGHT_AFFECT = 0.35;
	FOG = vec4(haze, haze_at(wp, veil)); }
