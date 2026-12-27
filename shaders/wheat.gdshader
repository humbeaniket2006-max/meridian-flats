shader_type spatial;
// stalks around the camera, planted in drill rows; cut ones shrink to stubble
render_mode cull_disabled, skip_vertex_transform, diffuse_lambert_wrap, specular_disabled, shadows_disabled;
#include "noise.gdshaderinc"
#include "crop.gdshaderinc"
uniform sampler2D tex : source_color, filter_linear_mipmap; uniform sampler2D heights : filter_linear, repeat_disable; uniform float R = 20.0; uniform vec3 eye = vec3(0.0); uniform float keep = 1.0;
varying float up; varying float shade; varying float cutv; varying float tone; varying float grow; varying float kind;
void vertex() {
	vec2 o = MODEL_MATRIX[3].xz, c = eye.xz, p = c + mod(o - c, 2.0 * R) - R; float r1 = h1(o), r2 = h1(o + 5.1), id = MODEL_MATRIX[3].y;
	int kd = kind_at(p); kind = float(kd); grow = grow_at(p); float rw = kd == 0 ? ROWS : ROWS * 2.0; p.x = (floor(p.x / rw) + 0.5) * rw + (r1 - 0.5) * 0.07; float d = distance(p, c); vec2 m = texel_at(p).rg; kd = kind_at(p); kind = float(kd); grow = grow_at(p); float ok = in_field(p) * (1.0 - smoothstep(R * 0.86, R, d)) * step(id, keep * (kd == 0 ? 1.0 : (kd == 1 ? 0.52 : 0.50)));
	float h = m.x > 0.55 ? (kd == 0 ? 0.88 + 0.22 * r2 : (kd == 1 ? 2.15 + 0.45 * r2 : 1.50 + 0.40 * r2)) : (m.x > 0.2 ? 0.42 : 0.17 + 0.06 * r2); cutv = m.x > 0.2 ? 0.0 : 1.0; if (m.x > 0.2) h *= smoothstep(0.02, 0.10, grow) * mix(0.10, 1.0, grow); if (ok < 0.5) h = 0.0;
	float a = (r2 - 0.5) * 1.5 + (id > 0.5 ? 1.2 : -0.2), ca = cos(a), sa = sin(a); vec3 v = VERTEX; up = v.y; v.xz = mat2(vec2(ca, sa), vec2(-sa, ca)) * v.xz * (h > 0.0 ? 1.0 : 0.0) * mix(1.0, 0.6, cutv) * (kd == 0 || cutv > 0.5 ? 1.0 : (kd == 1 ? 2.1 : 1.25) * mix(0.35, 1.0, grow)); v.y *= h;
	float g = vn(p * 0.045 - vec2(TIME * 0.62, TIME * 0.35)); float sw = ((g - 0.32) * 0.42 + sin(TIME * 2.9 + p.x * 1.1 + p.y * 0.8 + r1 * 4.0) * 0.045) * up * up * (1.0 - cutv) * (kd == 0 ? 1.0 : 0.7); v.xz += vec2(0.8, 0.45) * sw; v.y -= sw * sw * 0.5; if (m.x > 0.2 && m.x < 0.55) v.xz += vec2(r1 - 0.5, r2 - 0.5) * 1.1 * up;
	float y = textureLod(heights, (p / 2.0 + 256.5) / 513.0, 0.0).r; shade = mix(0.34, 1.0, smoothstep(0.0, 0.8, up)) ; tone = 0.86 + 0.28 * vn(p * 0.06 + 3.0) + (g - 0.5) * 0.22 * up;
	VERTEX = (VIEW_MATRIX * vec4(p.x + v.x, y + v.y - 0.02, p.y + v.z, 1.0)).xyz; NORMAL = normalize((VIEW_MATRIX * vec4(sw * 0.9, 1.0, 0.15, 0.0)).xyz); UV.y = mix(UV.y, 0.80 + UV.y * 0.19, cutv); if (r2 > 0.5) UV.x = 1.0 - UV.x; UV.y = (clamp(UV.y, 0.006, 0.994) + (cutv > 0.5 ? 0.0 : kind)) * 0.25;
}
void fragment() { vec4 a = texture(tex, UV); vec2 s = vec2(textureSize(tex, 0)) * UV; float lod = max(0.0, 0.5 * log2(max(dot(dFdx(s), dFdx(s)), dot(dFdy(s), dFdy(s))))); if (a.a * (1.0 + lod * 0.30) < 0.42) discard; vec3 c = a.rgb * tone * mix(vec3(1.0), vec3(1.05, 0.98, 0.86), cutv); c *= cutv > 0.5 ? vec3(1.0) : (kind < 0.5 ? mix(vec3(0.52, 0.84, 0.36), vec3(1.0), smoothstep(0.5, 0.9, grow)) : mix(vec3(0.95, 1.0, 0.9), vec3(1.04, 0.94, 0.78), smoothstep(0.66, 0.98, grow))); if (kind > 0.5 && kind < 1.5 && cutv < 0.5) { float ry = smoothstep(0.70, 0.98, grow + 0.10 * (tone - 1.0)); c = mix(c, dot(c, vec3(0.30, 0.58, 0.12)) * vec3(1.95, 1.50, 0.88) + vec3(0.02, 0.012, 0.0), ry * 0.92); } /* leaves dry to straw */ ALBEDO = c * mix(shade, 0.9, cutv); BACKLIGHT = c * vec3(0.62, 0.52, 0.26) * shade; ROUGHNESS = 1.0; }
