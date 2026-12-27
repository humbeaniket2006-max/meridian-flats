shader_type spatial;
// Sunlight standing in the barn's dusty air. The mesh is the window; the shader stretches it along the sun's direction to the floor.
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled, skip_vertex_transform;
#include "noise.gdshaderinc"
uniform vec3 sun = vec3(0.6, 0.5, 0.6); uniform vec3 col = vec3(1.0, 0.8, 0.55); uniform float amount = 0.0; varying float lit; varying vec3 wp;
void vertex() { vec3 b = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; lit = amount * smoothstep(0.05, 0.45, dot(NORMAL, sun)); float len = min(9.0, (VERTEX.y - 0.05) / max(sun.y, 0.12)); wp = b - sun * len * UV.y * step(0.001, lit); VERTEX = (VIEW_MATRIX * vec4(wp, 1.0)).xyz; }
void fragment() { float e = smoothstep(0.0, 0.22, UV.x) * smoothstep(1.0, 0.78, UV.x), n = vn(wp.xy * 1.7 + vec2(TIME * 0.06, TIME * 0.03) + wp.z) * 0.6 + vn(wp.zy * 4.1 - TIME * 0.05) * 0.4, mote = smoothstep(0.93, 0.99, vn(wp.xy * 26.0 + wp.z * 19.0 + TIME * 0.12)); ALBEDO = col * lit * e * (0.35 + 0.9 * n + mote * 2.2) * (1.0 - 0.55 * UV.y) * smoothstep(0.4, 2.2, length(VERTEX)) * 0.085; }
