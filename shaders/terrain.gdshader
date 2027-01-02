shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
#include "noise.gdshaderinc"
#include "crop.gdshaderinc"
// ground pictures. In the browser they are layers of two pictures, because Apple's browser graphics allow only 16 pictures per surface; see src/layers.py
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
uniform sampler2DArray all_a : source_color, filter_linear_mipmap_anisotropic; uniform sampler2DArray all_n : filter_linear_mipmap_anisotropic;
#define grass_pic(uv) texture(all_a, vec3(uv, 0.0))
#define grass_nrm(uv) texture(all_n, vec3(uv, 0.0))
#define moss_pic(uv) texture(all_a, vec3(uv, 1.0))
#define moss_nrm(uv) texture(all_n, vec3(uv, 1.0))
#define dirt_pic(uv) texture(all_a, vec3(uv, 2.0))
#define dirt_nrm(uv) texture(all_n, vec3(uv, 2.0))
#define mud_pic(uv) texture(all_a, vec3(uv, 3.0))
#define mud_nrm(uv) texture(all_n, vec3(uv, 3.0))
#define straw_pic(uv) texture(all_a, vec3(uv, 4.0))
#define straw_nrm(uv) texture(all_n, vec3(uv, 4.0))
#else
uniform sampler2D grass_a : source_color, filter_linear_mipmap_anisotropic; uniform sampler2D grass_n : filter_linear_mipmap_anisotropic;
uniform sampler2D moss_a : source_color, filter_linear_mipmap_anisotropic; uniform sampler2D moss_n : filter_linear_mipmap_anisotropic;
uniform sampler2D dirt_a : source_color, filter_linear_mipmap_anisotropic; uniform sampler2D dirt_n : filter_linear_mipmap_anisotropic;
uniform sampler2D mud_a : source_color, filter_linear_mipmap_anisotropic; uniform sampler2D mud_n : filter_linear_mipmap_anisotropic;
uniform sampler2D straw_a : source_color, filter_linear_mipmap_anisotropic; uniform sampler2D straw_n : filter_linear_mipmap_anisotropic;
#define grass_pic(uv) texture(grass_a, uv)
#define grass_nrm(uv) texture(grass_n, uv)
#define moss_pic(uv) texture(moss_a, uv)
#define moss_nrm(uv) texture(moss_n, uv)
#define dirt_pic(uv) texture(dirt_a, uv)
#define dirt_nrm(uv) texture(dirt_n, uv)
#define mud_pic(uv) texture(mud_a, uv)
#define mud_nrm(uv) texture(mud_n, uv)
#define straw_pic(uv) texture(straw_a, uv)
#define straw_nrm(uv) texture(straw_n, uv)
#endif
uniform float lift = 0.0; uniform sampler2D tracks : filter_linear, repeat_disable;



uniform sampler2D mask : filter_linear, repeat_disable; uniform sampler2D ruts : filter_linear_mipmap, repeat_disable;
uniform vec4 home; uniform float grow = 0.0; global uniform float wet; global uniform vec3 sunward; // patch: a fine sheet of ground around the camera with real bumps; sink: the coarse land drops out of its way
uniform sampler2D relief : filter_linear_mipmap, repeat_enable; uniform sampler2D heights : filter_linear, repeat_disable; uniform vec3 eye = vec3(0.0); uniform float patch = 0.0; uniform float cell = 0.1; uniform float sink = 0.0; uniform float amp = 1.0; uniform float fade = 1.0; varying float bumpy;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
const vec3 SUNNY = vec3(1.46, 1.33, 1.25); const float UNLIT = 0.0, LOW = 0.3; // the browser's renderer shows less of the low sun on grass, and needs the lift from ranch.gd
#else
const vec3 SUNNY = vec3(1.0); const float UNLIT = 1.0, LOW = 1.0;
#endif
varying vec3 wp; varying vec3 wn; varying float low_sun;
float land(vec2 p) { return textureLod(heights, (p / 2.0 + 256.5) / 513.0, 0.0).r; }
float bump(vec2 p) { // stones and clods on dirt, humps under grass, furrows in the field; wheel ruts stay low
	{ vec2 a = abs(p - vec2(170.0, -118.6)) - vec2(8.3, 7.7); if (max(a.x, a.y) < 0.0) return -0.20; } // stay under the store floor
	float w = textureLod(mask, (p + 512.0) / 1024.0, 0.0).r, e = smoothstep(0.30, 0.62, w + (vn(p * 0.35) - 0.5) * 0.35); vec2 hq = (p - home.xy) / home.z; float rt = hq.x > 0.0 && hq.x < 1.0 && hq.y > 0.0 && hq.y < 1.0 ? textureLod(ruts, hq, 0.0).r : 0.0;
	float dh = (textureLod(relief, p * 0.33, max(0.0, log2(cell * 169.0) - 0.6)).r - 0.5) * 0.075 * amp + 0.022 + vn(p * 2.1) * 0.022, gh = (textureLod(relief, p * 0.42, max(0.0, log2(cell * 215.0) - 0.4)).g - 0.5) * 0.030 * amp + 0.010 + vn(p * 0.8) * 0.050, f = in_field(p), h = mix(gh, dh, max(e, smoothstep(0.2, 0.5, rt))) * (1.0 - 0.85 * smoothstep(0.15, 0.7, rt)); float tl = f > 0.0 ? cell_at(p).b : 0.0, fr = smoothstep(0.2, 0.45, tl) * (1.0 - 0.75 * smoothstep(0.7, 0.95, tl)); return mix(h, dh * (0.8 + 1.5 * fr) + mix(0.028 * (0.5 + 0.5 * cos(p.x / ROWS * TAU)), 0.075 * (0.5 + 0.5 * cos(p.x / 0.60 * TAU)), fr), f) - 0.012; }
void vertex() {
	bumpy = 0.0;
	if (patch > 0.0) { vec2 p = VERTEX.xz + floor(eye.xz / cell) * cell; float d = distance(p, eye.xz), k = fade > 0.0 ? 1.0 - smoothstep(patch * 0.62, patch * 0.93, d) : 1.0, h = bump(p) * k; bumpy = k; VERTEX = vec3(p.x, land(p) + 0.012 + h, p.y); NORMAL = normalize(vec3(land(p - vec2(2, 0)) - land(p + vec2(2, 0)), 4.0, land(p - vec2(0, 2)) - land(p + vec2(0, 2)))); if (k > 0.0) NORMAL = normalize(NORMAL - vec3(bump(p + vec2(cell, 0)) * k - h, 0.0, bump(p + vec2(0, cell)) * k - h) / cell); if (d > patch * 0.985 && fade > 0.0) VERTEX.y -= 0.05; }
	if (sink > 0.0) VERTEX.y -= 0.45 * (1.0 - (patch > 0.0 ? smoothstep(sink * 0.92, sink * 0.985, distance(VERTEX.xz, eye.xz)) : smoothstep(sink * 0.55, sink * 0.80 - 1.2, distance(VERTEX.xz, eye.xz))));
	{ float lit = length(sunward), y = sunward.y / max(lit, 0.001); low_sun = mix(1.0, clamp(((y + 1.0) * 0.25 + 0.14) / max(y, 0.10), 0.5, 1.75), 0.75 * lit); } // blades catch low sun, flat ground does not
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = NORMAL; TANGENT = vec3(1, 0, 0); BINORMAL = vec3(0, 0, 1); }
void fragment() {
	if ((CAMERA_VISIBLE_LAYERS & 262144u) != 0u && wp.y < -4.2) discard; // the mirror camera sits under the creek and must not see its bed
	vec2 p = wp.xz; float d = length(wp - CAMERA_POSITION_WORLD), n = vn(p * 0.35), far = smoothstep(18.0, 90.0, d);
	vec2 q = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * p; // second scale, turned, hides the repeat
	vec3 ga = grass_pic(p * 0.42).rgb * 1.5, gb = grass_pic(q * 0.087).rgb * 1.5; vec4 m = moss_pic(q * 0.31);
	float tuft = vn(p * 1.7), wood = 1.0 - 0.38 * smoothstep(252.0, 275.0, p.y) * smoothstep(-75.0, -55.0, p.x) * smoothstep(305.0, 285.0, p.x); vec3 md = meadow(p), g = mix(ga, gb, 0.45); float gl = dot(g, vec3(0.33)); g = md * (0.35 + gl * 7.5); float k = smoothstep(0.45, 0.8, n * 0.6 + m.a * 0.5); g = mix(g, m.rgb * 0.62 * mix(vec3(1.0), md * 5.0, 0.5), k * 0.55 * (1.0 - far * 0.7)); g = mix(g, md * (0.9 + 0.3 * tuft), far * 0.6);
	{ vec3 th = straw_pic(q * 0.62).rgb; float tl = dot(th, vec3(0.33)), tm = smoothstep(0.40, 0.72, vn(p * 1.1 + 7.0) * 0.6 + vn(p * 0.23) * 0.5) * (1.0 - far * 0.5); g = mix(g, mix(th, vec3(tl), 0.45) * vec3(0.60, 0.58, 0.50) * (0.5 + tl * 1.1), tm * smoothstep(0.16, 0.42, tl) * 0.72); } // dead stems matted into the turf
	g *= mix(vec3(0.80, 0.86, 0.68), vec3(0.52, 0.64, 0.40), far) * wood; // as dark as the grass that would stand on it, darker under the timber
	float see = max(smoothstep(15.0, 60.0, d), smoothstep(4.0, 11.0, CAMERA_POSITION_WORLD.y - wp.y)); if (see > 0.0) g = mix(g, sward(md) * SUNNY * (0.84 + 0.32 * tuft) * mix(1.0, low_sun, LOW) * wood, see * 0.92); // from above and from 15 m on the ground wears the colour of the grass
	float w = texture(mask, (p + 512.0) / 1024.0).r; vec4 rt = texture(ruts, (p - home.xy) / home.z); vec2 hq = (p - home.xy) / home.z; rt *= step(0.0, hq.x) * step(hq.x, 1.0) * step(0.0, hq.y) * step(hq.y, 1.0);
	vec3 da = dirt_pic(p * 0.33).rgb, db = dirt_pic(q * 0.11).rgb, dc = mix(da, db, 0.4); float dh = dot(da, vec3(0.5)); float mw = clamp(smoothstep(0.35, 0.62, vn(p * 0.11 + 3.0) * 0.55 + vn(p * 0.5) * 0.25 + rt.r * 0.45) * 0.45 + wet * 0.9, 0.0, 1.0); { vec3 mu = mud_pic(p * 0.29).rgb; dc = mix(dc, mix(mu, mud_pic(q * 0.10).rgb, 0.35), mw); } // churned mud: patches when dry, everywhere after rain
	float e = smoothstep(0.32, 0.62, w + (dh - 0.32) * 0.55 + (n - 0.5) * 0.35 + (vn(p * 2.3) - 0.5) * 0.22);
	dc *= vec3(1.02, 0.97, 0.88) * (0.80 + 0.32 * vn(p * 0.12)); dc = mix(dc, dc * vec3(0.66, 0.60, 0.55), clamp(rt.r * 1.3, 0.0, 1.0)); dc = mix(dc, vec3(dot(dc, vec3(0.36))) * vec3(1.25, 1.2, 1.1), rt.b * 0.8); e = max(e, smoothstep(0.25, 0.6, rt.r) * 0.75);
	float f = in_field(p), rough = 0.0; vec3 sn = vec3(0.5, 0.5, 1.0);
	if (f > 0.0) { // worked soil, stubble in rows, straw where the harvester dropped it
		vec2 c = crop_at(p); vec3 st = straw_pic(p * 0.55).rgb; float row = smoothstep(0.35, 0.95, cos(p.x / ROWS * TAU) * 0.5 + 0.5) * (0.6 + 0.4 * vn(p * vec2(3.0, 9.0))); row = mix(row, 0.42, smoothstep(14.0, 50.0, d)); vec3 so = mix(da, db, 0.5) * vec3(0.50, 0.46, 0.42) * (0.8 + 0.35 * n);
		so = mix(so, st * vec3(1.02, 0.96, 0.84), clamp(row * 0.72 + smoothstep(0.35, 0.8, st.r) * 0.35, 0.0, 1.0)); so = mix(so, mix(st * 1.18, vec3(0.62, 0.46, 0.20), smoothstep(25.0, 90.0, d) * 0.7), smoothstep(0.3, 0.75, c.y)); { float tl = cell_at(p).b, wk = smoothstep(0.2, 0.45, tl), sd = smoothstep(0.7, 0.95, tl), sh = smoothstep(7.0, 32.0, d); vec3 fresh = mix(da, db, 0.5) * vec3(0.40, 0.33, 0.28) * (0.75 + 0.5 * vn(p * 1.3)) * mix(mix(0.62, 1.25, 0.5 + 0.5 * cos(p.x / 0.60 * TAU)), 0.92, sh); vec3 drilled = mix(da, db, 0.5) * vec3(0.60, 0.51, 0.43) * mix(mix(0.72, 1.12, 0.5 + 0.5 * cos(p.x / ROWS * TAU)), 0.92, sh); fresh *= 1.0 - 0.52 * smoothstep(0.53, 0.58, tl) * (1.0 - smoothstep(0.62, 0.70, tl)) * (0.55 + 0.9 * vn(p * 6.0)); so = mix(so, mix(fresh, drilled, sd), wk); } so *= mix(1.0, 0.34, smoothstep(0.4, 0.7, c.x) * smoothstep(0.1, 0.6, grow_at(p))); g = mix(g, so, f); e *= 1.0 - f; rough = f; sn = straw_nrm(p * 0.55).rgb; }
	ALBEDO = mix(g, dc, e) * (1.0 - rt.g * 0.45);
	float tk = texture(tracks, (p + 512.0) / 1024.0).r * step(d, 160.0); ALBEDO *= 1.0 - tk * 0.42 * max(e, 0.55);
	{ float cs = vn(p * 0.0075 + vec2(TIME * 0.012, TIME * 0.007)) * 0.65 + vn(p * 0.019 + vec2(TIME * 0.02, 0.0)) * 0.35; ALBEDO *= mix(0.80, 1.08, smoothstep(0.36, 0.56, cs)); } // cloud shadows drift across the land
	NORMAL_MAP = mix(mix(grass_nrm(p * 0.42).rgb, moss_nrm(q * 0.31).rgb, k), mix(dirt_nrm(p * 0.33).rgb, mud_nrm(p * 0.29).rgb, mw), e); NORMAL_MAP = mix(NORMAL_MAP, sn, rough); NORMAL_MAP_DEPTH = mix(1.1, 0.0, smoothstep(30.0, 120.0, d));
	float rl = mix(texture(relief, p * 0.42).g, texture(relief, p * 0.33).r, e), pud = wet * smoothstep(0.42, 0.20, rl + (n - 0.5) * 0.6) * max(e, 0.35); // roughness map: packed ground and stones are smoother, and rain fills the low spots
	ALBEDO *= mix(1.0, 0.55, wet * mix(0.6, 1.0, e)); ROUGHNESS = mix(mix(0.98 - rl * 0.10, 1.0 - rl * 0.34, e), 0.06, pud); ROUGHNESS = mix(ROUGHNESS, ROUGHNESS * 0.7, wet); NORMAL_MAP = mix(NORMAL_MAP, vec3(0.5, 0.5, 1.0), pud); SPECULAR = mix(mix(0.0, 0.16, e) * (1.0 - far), 0.5, pud); EMISSION = ALBEDO * lift * (1.0 - see * UNLIT);
}
