shader_type spatial;
render_mode cull_disabled, skip_vertex_transform, diffuse_lambert_wrap, specular_disabled, shadows_disabled;
#include "noise.gdshaderinc"
#include "crop.gdshaderinc"
uniform sampler2D tex : source_color, filter_linear_mipmap; uniform sampler2D heights : filter_linear, repeat_disable; uniform float R = 24.0; uniform vec3 eye = vec3(0.0);
varying float up;
void vertex() { vec2 o = MODEL_MATRIX[3].xz, c = eye.xz, p = c + mod(o - c, 2.0 * R) - R; float r1 = h1(o), r2 = h1(o + 2.3), g = crop_at(p).y; float h = smoothstep(0.35, 0.8, g) * (1.0 - smoothstep(R * 0.8, R, distance(p, c))) * (0.20 + 0.16 * r2); float a = r1 * 6.283, ca = cos(a), sa = sin(a); vec3 v = VERTEX; up = v.y; v.xz = mat2(vec2(ca, sa), vec2(-sa, ca)) * v.xz * step(0.02, h); v.y *= h;
	float y = textureLod(heights, (p / 2.0 + 256.5) / 513.0, 0.0).r; VERTEX = (VIEW_MATRIX * vec4(p.x + v.x, y + v.y - 0.02, p.y + v.z, 1.0)).xyz; NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz); }
void fragment() { vec4 a = texture(tex, UV); if (a.a < 0.4) discard; ALBEDO = a.rgb * mix(0.55, 1.05, up); ROUGHNESS = 1.0; }
