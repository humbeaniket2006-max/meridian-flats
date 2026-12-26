shader_type spatial;
// the crop beyond the stalks: a few stacked sheets with holes, so cut edges still show depth from far away
render_mode cull_disabled, diffuse_lambert_wrap, specular_disabled, shadows_disabled;
#include "noise.gdshaderinc"
#include "crop.gdshaderinc"
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic; uniform float R = 20.0; uniform vec3 eye = vec3(0.0); uniform float grow = 1.0;
varying vec3 wp; varying float lay;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; lay = COLOR.r; float g = vn(wp.xz * 0.045 - vec2(TIME * 0.62, TIME * 0.35)); VERTEX.y -= (1.0 - grow) * 0.86 * lay; VERTEX.y += (g - 0.5) * 0.10 * lay; }
void fragment() { vec2 p = wp.xz; float d = distance(p, eye.xz); if (crop_at(p).x < 0.5 || d < R * (0.72 + 0.16 * h1(floor(p * 9.0)))) discard;
	vec3 a = texture(tex, p * vec2(0.62, 0.50)).rgb; float l = dot(a, vec3(0.33)); if (lay > 0.9 && l < 0.17 && d < 70.0) discard; float row = 0.90 + 0.10 * cos(p.x / ROWS * TAU) * (1.0 - smoothstep(20.0, 60.0, d));
	float g = vn(p * 0.045 - vec2(TIME * 0.62, TIME * 0.35)); float tone = 0.86 + 0.28 * vn(p * 0.06 + 3.0) + (g - 0.5) * 0.24; vec3 avg = vec3(0.52, 0.36, 0.13); a = mix(a * 1.12, avg, smoothstep(30.0, 140.0, d) * 0.75); a *= mix(vec3(0.42, 0.95, 0.35), vec3(1.0), smoothstep(0.5, 0.9, grow)); ALBEDO = a * tone * row * mix(0.42, 1.0, lay); ROUGHNESS = 1.0; BACKLIGHT = a * 0.35 * lay; }
