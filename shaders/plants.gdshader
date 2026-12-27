shader_type spatial;
// Flowers, tall grass, weeds and reeds: flat cards with the background cut away, wrapped around the camera like the grass.
render_mode cull_disabled, skip_vertex_transform, diffuse_lambert_wrap, specular_disabled, shadows_disabled, alpha_to_coverage;
#include "noise.gdshaderinc"
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic; uniform sampler2D heights : filter_linear, repeat_disable; uniform sampler2D mask : filter_linear, repeat_disable; uniform sampler2D ruts : filter_linear, repeat_disable; uniform vec4 home; uniform float R = 30.0; uniform vec4 pads[8]; uniform vec3 push = vec3(0.0); uniform vec3 eye = vec3(0.0);
varying float up; varying vec3 md; varying float veg;
void vertex() {
	vec2 o = MODEL_MATRIX[3].xz, c = eye.xz, p = c + mod(o - c, 2.0 * R) - R; float r1 = h1(o), r2 = h1(o + 3.7), r3 = h1(o + 8.3), d = distance(p, c), y = textureLod(heights, (p / 2.0 + 256.5) / 513.0, 0.0).r;
	float w = texture(mask, (p + 512.0) / 1024.0).r, ok = 1.0 - smoothstep(0.12, 0.34, w); vec2 hq = (p - home.xy) / home.z; if (hq.x > 0.0 && hq.x < 1.0 && hq.y > 0.0 && hq.y < 1.0) ok *= 1.0 - smoothstep(0.1, 0.25, textureLod(ruts, hq, 0.0).r); { vec2 fa = abs(p - vec2(-242.0, 160.0)) - vec2(130.6, 120.6); ok *= step(0.0, max(fa.x, fa.y)); } for (int i = 0; i < 8; i++) { vec2 a = abs(p - pads[i].xy) - pads[i].zw; ok *= smoothstep(0.0, 0.3, max(a.x, a.y)); }
	float bed = vn(p * 0.055 + 3.0), kind = vn(p * 0.021 + 17.0), edge = smoothstep(0.02, 0.12, w), k, tall; // a few flowers everywhere, thick in beds; weeds line the tracks
	if (y < -3.55 && y > -4.55) { k = 6.0; tall = 1.7; ok *= step(0.25, r3); } else if (edge > 0.5 && r3 < 0.6) { k = r3 < 0.32 ? 5.0 : 7.0; tall = k < 6.0 ? 0.34 : 0.62; } else if (r3 < 0.26 + 0.50 * smoothstep(0.45, 0.72, bed)) { k = 2.0 + floor(clamp(kind * 3.6 - 0.3 + (r2 - 0.5) * 0.9, 0.0, 2.0)); tall = 0.52 + 0.20 * r1; } else { k = r3 < 0.30 ? 0.0 : (r3 < 0.86 ? 1.0 : 7.0); tall = k == 0.0 ? 0.72 : 0.50; ok *= step(0.38, vn(p * 0.09 + 5.0) + r2 * 0.25); } if (y < -4.55) ok = 0.0;
	float s = ok * (1.0 - smoothstep(R * 0.75, R, d)) * (0.65 + 0.6 * r2); if (s < 0.12) s = 0.0; float a = r1 * 6.283, ca = cos(a), sa = sin(a); vec3 v = VERTEX; up = v.y; v.xz = mat2(vec2(ca, sa), vec2(-sa, ca)) * v.xz * tall * s * (k == 6.0 ? 0.75 : 1.0); v.y *= tall * s * mix(1.0, 0.45, bitten(p)); if (k > 1.5 && k < 4.5) v.y += (k < 3.5 ? 0.24 : 0.12) * s * smoothstep(0.7, 1.0, ok) * (1.0 - bitten(p)); // blooms stand level with the grass tips, which hide their feet
	float g = vn(p * 0.06 - vec2(TIME * 0.55, TIME * 0.32)); v.xz += vec2(0.8, 0.45) * ((g - 0.35) * 0.5 + sin(TIME * 2.2 + p.x * 0.9 + p.y * 1.3 + r2 * 6.0) * 0.06) * up * up * tall * s; vec2 pd = p - push.xz; float pl = length(pd); v.xz += pd / max(pl, 0.05) * (1.0 - smoothstep(0.3, 1.0, pl)) * up * 0.4;
	md = meadow(p); veg = k > 1.5 && k < 4.5 ? 0.35 : (k == 7.0 || k == 0.0 ? 0.5 : 1.0); UV = (UV + vec2(mod(k, 4.0), floor(k / 4.0))) * vec2(0.25, 0.5); VERTEX = (VIEW_MATRIX * vec4(p.x + v.x, y + v.y - 0.03, p.y + v.z, 1.0)).xyz; NORMAL = normalize((VIEW_MATRIX * vec4(v.x * 0.3, 1.0, v.z * 0.3, 0.0)).xyz);
}
void fragment() {
	vec4 a = texture(tex, UV); vec2 s = vec2(textureSize(tex, 0)) * UV; float lod = max(0.0, 0.5 * log2(max(dot(dFdx(s), dFdx(s)), dot(dFdy(s), dFdy(s))))); ALPHA = min(1.0, a.a * (1.0 + lod * 0.28)); ALPHA_SCISSOR_THRESHOLD = 0.42; ALPHA_ANTIALIASING_EDGE = 0.3; ALPHA_TEXTURE_COORDINATE = s;
	vec3 c = a.rgb; float green = smoothstep(0.0, 0.10, c.g - max(c.r, c.b)); c = mix(c, vec3(dot(c, vec3(0.33))), 0.50 * green); c = mix(c, c * (md / 0.075), green * 0.6 * veg); c *= 1.35; ALBEDO = c * mix(0.55, 1.2, up); BACKLIGHT = c * vec3(0.8, 0.9, 0.45); ROUGHNESS = 1.0; AO = mix(0.5, 1.0, up); AO_LIGHT_AFFECT = 0.5;
}
