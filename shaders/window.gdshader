shader_type spatial;
// Panes with a room behind them: the view ray is followed into a small box (walls, floor, furniture), past curtains, and lamps come on at night. Data per window comes from src/windows.py.
uniform float day = 1.0; uniform float night = 0.0; uniform vec3 frame = vec3(0.60, 0.585, 0.53);
varying vec3 mp; varying vec3 mn; varying vec3 eye;
float hh(float a) { return fract(sin(a * 91.7) * 4375.5); }
void vertex() { mp = VERTEX; mn = NORMAL; eye = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz; }
float bar(float x, float w, float aa) { return 1.0 - smoothstep(w - aa, w + aa, abs(x)); }
void fragment() {
	vec2 sz = COLOR.rg * 4.0, p = UV2 * sz; float id = COLOR.b, coop = step(0.4, COLOR.a), aa = max(fwidth(p.x), fwidth(p.y)) * 0.7 + 0.0005; vec3 n = normalize(mn), r = normalize(cross(vec3(0.0, 1.0, 0.0), n)), v = normalize(mp - eye), d = vec3(dot(v, r), v.y, max(-dot(v, n), 0.03));
	float lamp = night * step(0.42, hh(id)) * (1.0 - coop); vec3 paint = mix(mix(vec3(0.46, 0.40, 0.29), vec3(0.30, 0.37, 0.35), step(0.5, hh(id + 2.0))), vec3(0.20, 0.14, 0.08), coop);
	// the room: 0.9 m of wall below the sill, 0.35 above
	vec3 lo = vec3(-0.9 - hh(id + 1.0), -0.9, 0.0), hi = vec3(sz.x + 0.9 + hh(id + 3.0), sz.y + 0.35, mix(3.4, 1.8, coop)), o = vec3(p, 0.0), t3 = max((lo - o) / (d + vec3(1e-5)), (hi - o) / (d + vec3(1e-5))); float t = min(t3.x, min(t3.y, t3.z)); vec3 q = o + d * t, c; vec3 bulb = vec3(sz.x * 0.5, hi.y - 0.45, 1.7);
	if (t == t3.z) { c = paint; vec2 g = q.xy - vec2(lo.x, lo.y); float w = hi.x - lo.x, x = g.x - w * (0.35 + 0.3 * hh(id + 4.0)); // back wall: a door, a picture, a dresser with a lamp
		c = mix(c, vec3(0.17, 0.095, 0.045), step(abs(x - 0.95), 0.42) * step(g.y, 2.0) * (1.0 - coop)); c = mix(c, vec3(0.11, 0.06, 0.03), step(abs(x + 0.55), 0.55) * step(g.y, 0.95) * (1.0 - coop)); c = mix(c, vec3(0.09, 0.05, 0.03), step(max(abs(x + 0.55) - 0.30, abs(g.y - 1.55) - 0.22), 0.0) * (1.0 - coop)); c = mix(c, vec3(0.34, 0.38, 0.33), step(max(abs(x + 0.55) - 0.26, abs(g.y - 1.55) - 0.18), 0.0) * (1.0 - coop)); }
	else if (t == t3.y) c = d.y < 0.0 ? vec3(0.20, 0.125, 0.070) * (0.8 + 0.2 * step(0.06, fract(q.x * 7.0))) : vec3(0.52, 0.50, 0.45); else c = paint * 0.8;
	float away = length(q - bulb); vec3 sky = vec3(0.34, 0.37, 0.40) * day * 0.55 / (1.0 + 0.55 * q.z * q.z); vec3 warm = vec3(1.0, 0.66, 0.32) * lamp * (0.35 + 2.4 / (1.0 + away * away * 1.3)); vec3 e = c * (sky + warm); { vec3 k = bulb - o; float m = length(k - d * dot(k, d)); e += vec3(1.0, 0.74, 0.42) * lamp * (smoothstep(0.17, 0.12, m) * 2.4 + 0.16 * exp(-m * 3.0)); }
	// curtains hang 8 cm inside, drawn by a different amount in every window
	vec2 k = p + d.xy / d.z * 0.08; float fold = 0.5 + 0.5 * sin(k.x * 52.0 + sin(k.y * 3.0 + id * 40.0) * 0.8), open = sz.x * mix(0.17, 0.30, hh(id + 5.0)) * (1.0 + 0.25 * smoothstep(0.35, 0.0, k.y / sz.y)) + 0.012 * fold, side = min(k.x, sz.x - k.x), cu = (1.0 - smoothstep(open - aa, open + aa, side)) * (1.0 - coop), blind = step(sz.y * (1.0 - 0.34 * step(0.55, hh(id + 6.0))), k.y) * (1.0 - coop);
	vec3 cloth = mix(vec3(0.58, 0.55, 0.47), mix(vec3(0.42, 0.10, 0.07), vec3(0.20, 0.30, 0.34), step(0.5, hh(id + 7.0))), step(0.6, hh(id + 8.0))) * (0.55 + 0.45 * fold); e = mix(e, vec3(0.50, 0.46, 0.36) * (vec3(0.50) * day * 0.55 + vec3(1.0, 0.62, 0.28) * lamp * 0.85), blind); e = mix(e, cloth * (vec3(0.50, 0.52, 0.54) * day * 0.62 + vec3(1.0, 0.62, 0.28) * lamp * 0.80), cu);
	// sash: outer frame, one rail and one upright
	float b = max(max(bar(min(p.x, sz.x - p.x), 0.05, aa), bar(min(p.y, sz.y - p.y), 0.055, aa)), max(bar(p.y - sz.y * 0.5, 0.026, aa), bar(p.x - sz.x * 0.5, 0.014, aa))); if (abs(n.y) > 0.5 || sz.x < 0.15) b = 1.0; float edge = max(max(bar(min(p.x, sz.x - p.x), 0.10, 0.045), bar(sz.y - p.y, 0.13, 0.06)), max(bar(p.y - sz.y * 0.5 + 0.02, 0.05, 0.022), bar(p.x - sz.x * 0.5, 0.03, 0.014))); e *= 1.0 - 0.55 * edge * (1.0 - b);
	float wob = sin(p.x * 5.0 + id * 30.0) * 0.012 + sin(p.y * 7.0 + id * 11.0) * 0.010; ALBEDO = mix(vec3(0.0), mix(frame, vec3(0.24, 0.19, 0.13), coop), b); EMISSION = e * (1.0 - b); ROUGHNESS = mix(0.05, 0.55, b); SPECULAR = mix(0.75, 0.35, b); METALLIC = 0.0; NORMAL = normalize(NORMAL + (VIEW_MATRIX * MODEL_MATRIX * vec4(r * wob + vec3(0.0, wob * 0.7, 0.0), 0.0)).xyz * (1.0 - b));
}
