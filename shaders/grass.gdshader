shader_type spatial;
// one field of tufts that wraps around the camera; heights come from a texture, so there is nothing to stream
render_mode cull_disabled, skip_vertex_transform, diffuse_lambert_wrap, specular_disabled, shadows_disabled, alpha_to_coverage;
#include "noise.gdshaderinc"
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable; uniform sampler2D heights : filter_linear, repeat_disable; uniform sampler2D mask : filter_linear, repeat_disable; uniform sampler2D ruts : filter_linear, repeat_disable; uniform vec4 home;
uniform float R = 30.0; uniform float inner = 0.0; uniform float tall = 0.34; uniform vec4 pads[8]; uniform vec3 push = vec3(0.0); uniform vec3 eye = vec3(0.0); uniform vec3 hole = vec3(0.0); uniform float real = 0.0; // real: scanned blades instead of cards
varying float up; varying vec3 col;
void vertex() {
	vec2 o = MODEL_MATRIX[3].xz, c = eye.xz, p = c + mod(o - c, 2.0 * R) - R; float id = MODEL_MATRIX[3].y, r1 = h1(o), r2 = h1(o + 3.7);
	float d = distance(p, c), fade = 1.0 - smoothstep(R * 0.66, R, d * (1.0 + 0.34 * (R > 40.0 ? vn(p * 0.045 + 21.0) : 0.0))); fade *= smoothstep(inner * 0.70, inner + 0.01, distance(p, hole.xz) + 0.01);
	float w = texture(mask, (p + 512.0) / 1024.0).r, n = vn(p * 0.09), ok = 1.0 - smoothstep(0.18, 0.42, w + (r1 - 0.5) * 0.3); vec2 hq = (p - home.xy) / home.z; if (hq.x > 0.0 && hq.x < 1.0 && hq.y > 0.0 && hq.y < 1.0) ok *= 1.0 - smoothstep(0.12, 0.3, textureLod(ruts, hq, 0.0).r);
	{ vec2 fa = abs(p - vec2(-242.0, 160.0)) - vec2(130.2, 120.2); ok *= step(0.0, max(fa.x, fa.y)); } // no grass in the wheat
	for (int i = 0; i < 8; i++) { vec2 a = abs(p - pads[i].xy) - pads[i].zw; ok *= smoothstep(-0.05, 0.25, max(a.x, a.y)); }
	{ float w2 = 0.25 * (texture(mask, (p + vec2(2.6, 0.0) + 512.0) / 1024.0).r + texture(mask, (p - vec2(2.6, 0.0) + 512.0) / 1024.0).r + texture(mask, (p + vec2(0.0, 2.6) + 512.0) / 1024.0).r + texture(mask, (p - vec2(0.0, 2.6) + 512.0) / 1024.0).r); ok *= 1.0 - 0.72 * smoothstep(0.02, 0.36, w2 + (r2 - 0.5) * 0.10); } // trodden shorter beside tracks
	float s = fade * ok * (0.62 + 0.5 * r2) * mix(0.7, 1.45, n * n * 1.3); if (s < 0.14) s = 0.0;
	float a = r1 * 6.283, ca = cos(a), sa = sin(a); vec3 v = VERTEX; if (real > 0.0) v.y /= real; up = clamp(v.y, 0.0, 1.0); v.xz = mat2(vec2(ca, sa), vec2(-sa, ca)) * v.xz * clamp(s * 1.5, 0.0, 1.0); v.y *= tall * s * 1.22 * mix(1.0, 0.34, bitten(p)); if (real == 0.0) UV.x = UV.x + r2 * 7.0;
	float t = TIME, g = vn(p * 0.06 - vec2(t * 0.55, t * 0.32)), sw = (g * 0.95 - 0.25 + sin(t * 2.6 + p.x * 0.9 + p.y * 1.3 + r2 * 5.0) * 0.10) * up * up; v.xz += vec2(0.8, 0.45) * sw * tall * s * 0.95;
	vec2 pd = p - push.xz; float pl = length(pd); v.xz += pd / max(pl, 0.05) * (1.0 - smoothstep(0.25, 0.95, pl)) * up * tall * 0.8; v.y *= 1.0 - 0.6 * (1.0 - smoothstep(0.2, 0.8, pl));
	float y = textureLod(heights, (p / 2.0 + 256.5) / 513.0, 0.0).r; vec3 wp = vec3(p.x + v.x, y + v.y - 0.02, p.y + v.z);
	vec3 md = meadow(p); float dry = smoothstep(0.55, 0.95, r2 * 0.5 + n * 0.55); col = mix(md, vec3(0.150, 0.132, 0.080), dry * 0.45) / 0.088;
	VERTEX = (VIEW_MATRIX * vec4(wp, 1.0)).xyz; NORMAL = normalize((VIEW_MATRIX * vec4(normalize(vec3(v.x * 0.6, 1.0, v.z * 0.6) + (real > 0.0 ? NORMAL * vec3(0.8, 0.3, 0.8) : vec3(0.0))), 0.0)).xyz);
}
void fragment() {
	vec4 a = texture(tex, UV); if (real > 0.0) a = vec4(0.104, 0.120, 0.046, 1.0); vec2 s = vec2(textureSize(tex, 0)) * UV; float lod = max(0.0, 0.5 * log2(max(dot(dFdx(s), dFdx(s)), dot(dFdy(s), dFdy(s))))); ALPHA = min(1.0, a.a * (1.0 + lod * 0.42)) * (real > 0.0 ? 1.0 : smoothstep(0.0, 0.10, up - 0.16 * vn(vec2(UV.x * 90.0, 3.0)))); ALPHA_SCISSOR_THRESHOLD = 0.38; ALPHA_ANTIALIASING_EDGE = 0.3; ALPHA_TEXTURE_COORDINATE = s;
	float ds = length(VERTEX), fr = smoothstep(6.0, 34.0, ds); a.rgb = mix(vec3(0.112, 0.116, 0.047), a.rgb, mix(0.62, 0.30, fr)); float l = dot(a.rgb, vec3(0.3, 0.6, 0.1)); /* calmer than the photograph, more so further out */ vec3 c = mix(a.rgb, l * vec3(1.02, 1.12, 0.52), 0.62) * mix(vec3(1.0), col, 0.62) * 1.58; c = mix(c, c * vec3(1.24, 1.12, 0.74), smoothstep(0.45, 1.0, up) * 0.55 * (1.0 - fr)); // tips catch the sun and dry a little
	ALBEDO = c * mix(mix(0.50, 1.36, up), 0.90, fr); ROUGHNESS = 1.0; BACKLIGHT = c * vec3(1.25, 1.2, 0.55) * mix(0.35, 1.15, up) * (1.0 - 0.6 * fr); ALBEDO *= mix(0.74, 1.0, up);
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	BACKLIGHT *= 0.45; ALBEDO *= vec3(0.86, 0.80, 0.90); // calmer in the browser, where light adds up more strongly
#endif
	 AO = mix(0.42, 1.0, up); }
