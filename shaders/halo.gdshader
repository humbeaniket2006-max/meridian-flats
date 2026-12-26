shader_type spatial;
// Soft glow around a bulb. Works on phones that cannot afford bloom.
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, fog_disabled, skip_vertex_transform; uniform vec3 col = vec3(1.0, 0.82, 0.55); instance uniform float power = 0.0;
void vertex() { vec3 c = (MODELVIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz; VERTEX = c + vec3(VERTEX.xy, 0.0) * (power > 0.01 ? 1.0 + 0.012 * length(c) : 0.0) + normalize(-c) * 0.25; NORMAL = vec3(0, 0, 1); }
void fragment() { float r = length(UV - 0.5) * 2.0; ALBEDO = col * power * (pow(max(0.0, 1.0 - r), 3.0) * 0.55 + 0.9 * smoothstep(0.14, 0.0, r)); }
