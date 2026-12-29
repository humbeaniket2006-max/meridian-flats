shader_type spatial;
// Made from coat.gdshader: the same, but the inside of a jacket is drawn too. For the ranch hands only. Hair lies along the body in rest pose; light bleeds through thin parts such as ears; a soft rim shows the fuzz.
render_mode cull_disabled, diffuse_lambert_wrap, specular_schlick_ggx;
#include "noise.gdshaderinc"
global uniform float wet;
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic, hint_default_white; uniform sampler2D hair : filter_linear_mipmap_anisotropic; uniform bool mapped = false; uniform vec3 tint = vec3(1.0); uniform float len = 2.6; uniform float deep = 0.0030; uniform float relief = 0.0; uniform float rough = 0.8; uniform float rim = 0.30; uniform float streak = 1.0; uniform float shine = 0.28; uniform float sss = 0.12; uniform vec3 blood = vec3(0.95, 0.30, 0.16);
varying vec3 rp; varying float thin;
void vertex() { rp = mapped ? vec3(UV2, (COLOR.r - 0.5) * 3.0) : vec3(UV, UV2.x); thin = 1.0 - smoothstep(0.012, 0.075, mapped ? COLOR.a : UV2.y); }
void fragment() {
	if (!FRONT_FACING) NORMAL = -NORMAL;
	vec3 a = (mapped ? texture(tex, UV).rgb : COLOR.rgb) * tint; float d = length(VERTEX), near = 1.0 - smoothstep(4.0, 16.0, d), sk = mapped ? smoothstep(0.10, 0.22, a.r - a.b) * smoothstep(0.30, 0.45, a.r) : 0.35;
	if (near > 0.0) {
		vec3 dx = dFdx(rp), dy = dFdy(rp), n = abs(cross(dx, dy)); vec3 a1 = vec3(1, 0, 0), a2 = vec3(0, 0, 1); if (n.x > n.y && n.x > n.z) a1 = vec3(0, 1, 0); else if (n.z > n.y) a2 = vec3(0, 1, 0); // hair runs nose to tail on the sides and back
		vec2 u = vec2(dot(rp, a1), dot(rp, a2)) * len, ux = vec2(dot(dx, a1), dot(dx, a2)) * len, uy = vec2(dot(dy, a1), dot(dy, a2)) * len; float h = textureGrad(hair, u, ux, uy).r; vec2 dh = vec2(textureGrad(hair, u + ux, ux, uy).r, textureGrad(hair, u + uy, ux, uy).r) - h;
		dh *= deep; if (relief > 0.0) { vec3 L = vec3(0.3, 0.55, 0.15); float t0 = dot(a, L); dh += relief * (vec2(dot(texture(tex, UV + dFdx(UV)).rgb, L), dot(texture(tex, UV + dFdy(UV)).rgb, L)) - t0); }
		vec3 px = dFdx(VERTEX), py = dFdy(VERTEX), r1 = cross(py, NORMAL), r2 = cross(NORMAL, px); float det = dot(px, r1); NORMAL = normalize(abs(det) * NORMAL - near * sign(det) * (dh.x * r1 + dh.y * r2));
		a *= mix(1.0, 0.74 + 0.50 * h, near * streak) * (0.92 + 0.16 * vn(rp.zy * 9.0 + rp.x * 5.0)); }
	ALBEDO = a * mix(1.0, 0.7, wet); ROUGHNESS = mix(rough, 0.42, wet); SPECULAR = shine; RIM = rim; RIM_TINT = 0.55; BACKLIGHT = blood * a * thin * (mapped ? 0.45 * sk : 1.1) + a * 0.05; SSS_STRENGTH = sss * (0.4 + sk + thin); AO = 1.0; if (!FRONT_FACING) { ALBEDO *= 0.45; RIM = 0.0; BACKLIGHT = vec3(0.0); }
}
