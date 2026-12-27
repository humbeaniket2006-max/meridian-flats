shader_type spatial;
// the crop beyond the stalks: a few stacked sheets with holes, so cut edges still show depth from far away
render_mode cull_disabled, diffuse_lambert_wrap, specular_disabled, shadows_disabled;
#include "noise.gdshaderinc"
#include "crop.gdshaderinc"
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic; uniform float R = 20.0; uniform vec3 eye = vec3(0.0);
varying vec3 wp; varying float lay; varying float grow; varying float kd;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; lay = COLOR.r; float g = vn(wp.xz * 0.045 - vec2(TIME * 0.62, TIME * 0.35)); grow = grow_at(wp.xz); kd = float(kind_at(wp.xz)); float tl = kd < 0.5 ? 0.98 : (kd < 1.5 ? 2.25 : 1.60); VERTEX.y += lay * (tl * max(0.02, mix(0.10, 1.0, grow)) - 0.98); VERTEX.y += (g - 0.5) * 0.10 * lay; }
void fragment() { vec2 p = wp.xz; float d = distance(p, eye.xz); if (crop_at(p).x < 0.5 || grow < 0.06 || d < R * (0.72 + 0.16 * h1(floor(p * 9.0)))) discard;
	vec3 a = texture(tex, p * vec2(0.62, 0.50)).rgb; float l = dot(a, vec3(0.33)); if (lay > 0.9 && l < 0.17 && d < 70.0) discard; float row = 0.90 + 0.10 * cos(p.x / ROWS * TAU) * (1.0 - smoothstep(20.0, 60.0, d));
	float g = vn(p * 0.045 - vec2(TIME * 0.62, TIME * 0.35)); float tone = 0.86 + 0.28 * vn(p * 0.06 + 3.0) + (g - 0.5) * 0.24; vec3 avg = vec3(0.52, 0.36, 0.13); a = mix(a * 1.12, avg, smoothstep(30.0, 140.0, d) * 0.75); int kk = kind_at(p); if (kk == 0) a *= mix(vec3(0.50, 0.72, 0.34), vec3(1.0), smoothstep(0.5, 0.9, grow)); else { float lu = dot(a, vec3(0.33)) * 2.6, ry = smoothstep(0.66, 0.98, grow); vec3 gr = mix(vec3(0.085, 0.150, 0.045), vec3(0.30, 0.23, 0.10), ry * (kk == 1 ? 0.9 : 0.35)); a = gr * (0.45 + 0.6 * lu); if (kk == 2) { float hd = smoothstep(0.52, 0.66, vn(p * 4.6) * 0.7 + vn(p * 9.0) * 0.3) * step(0.9, lay) * smoothstep(0.45, 0.62, grow); a = mix(a, vec3(0.78, 0.46, 0.03) * mix(1.0, 0.62, ry), mix(hd, 0.42 * smoothstep(0.45, 0.62, grow), smoothstep(30.0, 110.0, d))); } } ALBEDO = a * tone * row * mix(0.42, 1.0, lay); ROUGHNESS = 1.0; BACKLIGHT = a * 0.35 * lay; }
