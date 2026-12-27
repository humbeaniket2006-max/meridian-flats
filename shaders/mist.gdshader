shader_type spatial;
// Phone version of volumetric fog: slow, soft banks of mist lying in low ground, brighter towards the sun.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled, skip_vertex_transform;
#include "noise.gdshaderinc"
uniform vec3 col = vec3(0.8, 0.84, 0.9); uniform vec3 glow = vec3(1.0, 0.8, 0.6); uniform vec3 sun = vec3(0, 1, 0); uniform float amount = 0.0; varying vec3 wp; varying float seed; varying float wood;
void vertex() { vec3 o = MODEL_MATRIX[3].xyz; seed = h1(o.xz); vec3 f = CAMERA_POSITION_WORLD - o; f.y = 0.0; f = normalize(f); vec3 s = vec3(f.z, 0.0, -f.x); wp = o + s * VERTEX.x * length(MODEL_MATRIX[0].xyz) + vec3(0, 1, 0) * VERTEX.y * length(MODEL_MATRIX[1].xyz); wood = smoothstep(236.0, 262.0, o.z); if (amount < 0.01 && wood < 0.5) wp = o; VERTEX = (VIEW_MATRIX * vec4(wp, 1.0)).xyz; }
void fragment() { vec2 u = UV * 2.0 - 1.0; float d = length(VERTEX), n = vn(UV * vec2(5.0, 2.2) + vec2(TIME * 0.05 + seed * 40.0, seed * 9.0)) * 0.65 + vn(UV * vec2(12.0, 5.0) + vec2(TIME * 0.09, seed * 30.0)) * 0.35; float e = smoothstep(1.0, 0.25, abs(u.x)) * smoothstep(1.0, 0.0, u.y * -1.0) * smoothstep(0.0, 0.55, UV.y);
	ALBEDO = mix(col, glow, pow(max(0.0, dot(normalize(wp - CAMERA_POSITION_WORLD), sun)), 4.0) * 0.7); ALPHA = max(amount, wood * 0.08) * e * smoothstep(0.15, 0.85, n) * smoothstep(3.0, 16.0, d) * 0.62; }
