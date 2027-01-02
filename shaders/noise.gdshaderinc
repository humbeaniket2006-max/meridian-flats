float h1(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
global uniform sampler2D noise : filter_linear, repeat_enable; // one small random picture; far cheaper on a phone than hashing
float vn(vec2 p) { vec2 i = floor(p), f = fract(p); return textureLod(noise, (i + f * f * (3.0 - 2.0 * f) + 0.5) / 256.0, 0.0).r; }
// hogs, hens and sheep keep the grass in and round their pens short, so small animals can be seen
float bitten(vec2 p) { vec2 a = abs(p - vec2(104.5, 3.0)) - vec2(28.5, 18.5), b = abs(p - vec2(34.0, 6.0)) - vec2(40.0, 34.0); return 1.0 - smoothstep(0.0, 4.0, max(a.x, a.y)) * mix(0.55, 1.0, smoothstep(0.0, 6.0, max(b.x, b.y))); }
// one meadow colour for soil, grass and distance, so nothing pops where the blades end
vec3 meadow(vec2 p) { float a = vn(p * 0.013 + vec2(147.0, 196.0)) * 0.6 + vn(p * 0.05 + 9.0) * 0.4, b = vn(p * 0.21 + 4.0); vec3 c = mix(vec3(0.066, 0.084, 0.034), vec3(0.138, 0.126, 0.070), smoothstep(0.42, 0.86, a)); c = mix(c, vec3(dot(c, vec3(0.33))) * vec3(1.04, 1.03, 0.86), 0.30); return c * (0.82 + 0.36 * b); }
float haze_at(vec3 w, float veil) { float d = length(w.xz), h = clamp(w.y / 420.0, 0.0, 1.0); return clamp(mix(0.0, 0.36, smoothstep(180.0, 3600.0, d)) + 0.24 * (1.0 - h) * smoothstep(350.0, 2000.0, d) + veil * (1.0 - smoothstep(0.0, 0.62, w.y / 420.0)) * smoothstep(300.0, 1500.0, d), 0.0, 1.0); } // one haze for mountains and the forest in front of them
// how a stand of grass looks from further off: the same for the cards and for the ground that takes over from them
vec3 sward(vec3 md) { return vec3(0.097, 0.103, 0.040) * mix(vec3(1.0), md / 0.088, 0.62); }
