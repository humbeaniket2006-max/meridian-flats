shader_type spatial;
// The creek is a mirror: a second camera below the water draws the far bank. How much you see depends on the angle (Fresnel).
render_mode specular_schlick_ggx;
#include "noise.gdshaderinc"
uniform sampler2D mirror : filter_linear, repeat_disable, hint_default_black; uniform float seen = 0.0; uniform sampler2D heights : filter_linear, repeat_disable; uniform float rain = 0.0;
varying vec3 wp; void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
float wave(vec2 p, float t) { return vn(p * vec2(1.6, 0.8) + vec2(0.0, t * 0.7)) * 0.6 + vn(p * vec2(3.7, 2.1) + vec2(t * 0.3, t * 1.1)) * 0.3 + vn(p * 8.3 - vec2(0.0, t * 1.6)) * (0.12 + rain * 0.5); }
void fragment() {
	float t = TIME, d = length(VERTEX); vec2 p = wp.xz; float w0 = wave(p, t); vec2 g = vec2(wave(p + vec2(0.12, 0.0), t) - w0, wave(p + vec2(0.0, 0.12), t) - w0) * (1.0 - smoothstep(10.0, 90.0, d) * 0.88);
	NORMAL = normalize((VIEW_MATRIX * vec4(-g.x * 0.55, 1.0, -g.y * 0.55, 0.0)).xyz); float deep = wp.y - textureLod(heights, (p / 2.0 + 256.5) / 513.0, 0.0).r, f = 0.03 + 0.97 * pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 5.0);
	vec3 bed = mix(vec3(0.115, 0.090, 0.050), vec3(0.018, 0.034, 0.030), smoothstep(0.0, 1.3, deep)); float foam = smoothstep(0.62, 0.80, vn(p * 2.6 + vec2(0.0, t * 0.8)) * 0.6 + vn(p * 6.0 + vec2(0.0, t)) * 0.4 + 0.30 * (1.0 - smoothstep(0.0, 0.32, deep))) * (1.0 - smoothstep(0.10, 0.45, deep));
	vec3 r = texture(mirror, vec2(SCREEN_UV.x + g.x * 0.20, 1.0 - SCREEN_UV.y + abs(g.y) * 0.26)).rgb; ALBEDO = mix(bed * (1.0 - f * seen), vec3(0.42), foam * 0.5); EMISSION = r * f * seen * (1.0 - foam); ROUGHNESS = mix(0.07, 0.6, foam); SPECULAR = mix(0.5, 0.12, seen);
}
