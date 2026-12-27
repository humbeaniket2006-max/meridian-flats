shader_type spatial;
// Every hard surface: photo texture, roughness map, and weather painted by noise (rain streaks, splashed mud, sun fade, moss, wood fibre).
render_mode diffuse_burley, specular_schlick_ggx;
#include "noise.gdshaderinc"
global uniform float wet;
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic, hint_default_white; uniform sampler2D nrm : hint_normal, filter_linear_mipmap_anisotropic; uniform sampler2D rgh : filter_linear_mipmap, hint_default_black;
uniform vec3 tint = vec3(1.0); uniform float size = 1.0; uniform float bump = 0.0; uniform float rough = 0.6; uniform float rk = 0.0; uniform float metal = 0.0; uniform float shine = 0.0; uniform float dirt = 0.5; uniform float moss = 0.0; uniform float fibre = 0.0; uniform float rim = 0.12; uniform float cut = 0.0; uniform float only = 0.0; uniform float dust = 0.0; uniform float still = 1.0; uniform float vc = 1.0; uniform float chip = 0.0; uniform float rust = 0.0; instance uniform vec4 coat = vec4(0.0); // coat: new colour over the factory blue, w switches it on
varying vec3 mp; varying vec3 mn; varying float seed;
void vertex() { mp = VERTEX; mn = NORMAL; vec3 o = MODEL_MATRIX[3].xyz; seed = still * h1(floor(o.xz * 4.0)); if (cut > 0.0 && distance(o, CAMERA_POSITION_WORLD) < cut || only > 0.0 && distance(o, CAMERA_POSITION_WORLD) > only) VERTEX = vec3(0.0); }
void fragment() {
	vec2 uv = UV * size; vec3 c = mix(vec3(1.0), COLOR.rgb, vc); if (coat.w > 0.5) c = mix(c, coat.rgb * dot(c, vec3(0.30, 0.55, 0.15)) / 0.0783, smoothstep(1.3, 2.2, c.b / max(c.r, 0.0005)) * smoothstep(0.004, 0.012, c.b)); vec3 a = texture(tex, uv).rgb * c * tint; float ao = mix(1.0, COLOR.a, vc), up = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y, side = 1.0 - abs(up), d = length(VERTEX), near = 1.0 - smoothstep(12.0, 45.0, d), g = 0.0, mid = 0.5;
	if (d < 140.0) {
		vec2 s = (abs(mn.y) > 0.7 ? mp.xz : vec2(mp.x + mp.z, mp.y)) + seed * 37.0; float big = vn(s * 0.7), fine = vn(s * 23.0); mid = vn(s * 3.1);
		float streak = smoothstep(0.5, 0.95, vn(vec2(s.x * 7.0, s.y * 0.4))) * side * (0.35 + 0.65 * big), splash = exp(-max(mp.y, 0.0) * 2.2) * (0.35 + 0.8 * mid) * side;
		g = clamp(dirt * (streak * 0.6 + splash * 0.9 + (1.0 - ao) * 0.35), 0.0, 0.85); a = mix(a, vec3(dot(a, vec3(0.3, 0.55, 0.15))) * 1.12, dirt * 0.26 * big); a = mix(a, vec3(0.20, 0.145, 0.085) * (0.6 + 0.7 * fine), g * 0.62);
		a *= 1.0 - fibre * near * 0.34 * (1.0 - vn(uv * vec2(150.0, 5.0))); if (chip > 0.0) { float red = 1.0 - smoothstep(0.30, 0.46, c.g / max(c.r, 0.001)), pk = smoothstep(0.63, 0.68, vn(s * vec2(6.0, 1.3)) * 0.5 + vn(s * vec2(21.0, 5.0)) * 0.28 + vn(s * 0.55 + 9.0) * 0.30 - 0.02) * chip * red; float gr = 0.5 + 0.7 * vn(s * vec2(60.0, 3.0)); a = mix(a, vec3(0.30, 0.27, 0.235) * gr * mix(0.7, 1.0, ao), pk * 0.92); g = max(g, pk * 0.5); a *= 1.0 - chip * red * 0.20 * smoothstep(0.5, 0.9, vn(s * vec2(3.0, 0.3) + 4.0)); }
		float m = moss * smoothstep(0.50, 0.70, big * 0.5 + mid * 0.3 + fine * 0.2) * smoothstep(0.15, 0.6, up); a = mix(a, vec3(0.075, 0.095, 0.030) * (0.6 + 0.8 * fine), m * 0.75); g = max(g, m); }
	if (rust > 0.0 && d < 90.0) { // sun-chalked paint, chips along the lower edges, and rust that starts there
		vec2 s = abs(mn.y) > 0.7 ? mp.xz : (abs(mn.x) > 0.7 ? mp.zy : mp.xy); s += 5.0; float low = smoothstep(1.0, 0.45, mp.y), n = vn(s * 5.0) * 0.50 + vn(s * 17.0) * 0.32 + vn(s * 61.0) * 0.18, k = smoothstep(0.735, 0.765, n + low * 0.15 + (1.0 - ao) * 0.10 - (1.0 - rust) * 0.12), halo = smoothstep(0.64, 0.755, n + low * 0.15 + (1.0 - ao) * 0.10 - (1.0 - rust) * 0.12);
		a = mix(a, vec3(dot(a, vec3(0.33))) * 1.5 + 0.02, 0.22 * rust * smoothstep(0.2, 0.9, up) * (0.4 + 0.6 * vn(s * 1.3))); a = mix(a, a * vec3(1.05, 0.80, 0.62), halo * 0.55); a = mix(a, mix(vec3(0.085, 0.034, 0.014), vec3(0.24, 0.095, 0.032), vn(s * 43.0)) * (0.7 + 0.5 * vn(s * 120.0)), k); g = max(g, k); }
	if (dust > 0.0) { float lo = smoothstep(1.02, 0.42, mp.y + (mid - 0.5) * 0.42), ds = clamp(dust * (lo * (0.55 + 0.6 * vn(mp.xz * 5.0 + mp.y * 9.0)) + 0.16 * smoothstep(0.5, 1.0, up)), 0.0, 0.92) * (1.0 - wet * 0.6); a = mix(a, vec3(0.255, 0.185, 0.115) * (0.8 + 0.4 * mid), ds); g = max(g, ds); } // road dust thrown up on the lower panels
	float wt = wet * (0.4 + 0.6 * smoothstep(0.0, 0.7, up)); ALBEDO = a * mix(1.0, 0.62, wt * (1.0 - metal)); METALLIC = metal * (1.0 - g); ROUGHNESS = clamp(mix(rough + (texture(rgh, uv).r - 0.5) * rk + (mid - 0.5) * 0.22 + g * 0.35, 0.14, wt * 0.75), 0.05, 1.0); SPECULAR = 0.4;
	CLEARCOAT = shine * (1.0 - g); CLEARCOAT_ROUGHNESS = 0.08; RIM = rim; RIM_TINT = 0.7; AO = ao; AO_LIGHT_AFFECT = 0.4; if (bump > 0.0) { NORMAL_MAP = texture(nrm, uv).rgb; NORMAL_MAP_DEPTH = bump; }
}
