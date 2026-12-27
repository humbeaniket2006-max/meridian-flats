shader_type spatial;
// Small stones that lie where grass gives way to dirt. They wrap round the camera like the grass does.
render_mode skip_vertex_transform, diffuse_burley, shadows_disabled;
#include "noise.gdshaderinc"
uniform sampler2D heights : filter_linear, repeat_disable; uniform sampler2D mask : filter_linear, repeat_disable; uniform sampler2D tex : source_color, filter_linear_mipmap; uniform float R = 14.0; uniform vec3 eye = vec3(0.0); uniform vec3 push = vec3(0.0); varying vec3 op; varying float tone;
void vertex() { vec2 o = MODEL_MATRIX[3].xz, c = eye.xz, p = c + mod(o - c, 2.0 * R) - R; float r1 = h1(o), r2 = h1(o + 3.7), w = texture(mask, (p + 512.0) / 1024.0).r; float s = smoothstep(0.10, 0.28, w + (r1 - 0.5) * 0.12) * (1.0 - 0.72 * smoothstep(0.45, 0.9, w)) * (1.0 - smoothstep(R * 0.8, R, distance(p, c))) * step(r2, 0.75); s *= 0.012 + 0.045 * r1 * r1 * r1;
	float a = r2 * 40.0, ca = cos(a), sa = sin(a); vec3 v = VERTEX * vec3(1.0, 0.55 + 0.4 * r2, 0.7 + 0.5 * r1); op = VERTEX; v.xz = mat2(vec2(ca, sa), vec2(-sa, ca)) * v.xz; vec3 n = NORMAL; n.xz = mat2(vec2(ca, sa), vec2(-sa, ca)) * n.xz; tone = r1; float y = textureLod(heights, (p / 2.0 + 256.5) / 513.0, 0.0).r + 0.02; VERTEX = (VIEW_MATRIX * vec4(p.x + v.x * s, y + v.y * s, p.y + v.z * s, 1.0)).xyz; NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz); }
void fragment() { ALBEDO = texture(tex, op.xz * 0.4 + tone * 7.0).rgb * mix(vec3(0.75, 0.70, 0.62), vec3(1.25, 1.18, 1.05), fract(tone * 9.0)); ROUGHNESS = 0.9; SPECULAR = 0.3; }
