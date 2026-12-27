shader_type spatial;
// Bulbs: white ones follow the light switch, red ones are tail lights and flare when braking.
instance uniform float on = 0.0; instance uniform float stop = 0.0;
varying vec3 mp;
void vertex() { mp = VERTEX; }
void fragment() { float red = step(COLOR.g * 1.8, COLOR.r); ALBEDO = COLOR.rgb; ROUGHNESS = 0.15; SPECULAR = 0.6; if (red < 0.5) { ALBEDO *= 0.62; METALLIC = 0.75; ROUGHNESS = 0.22; NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(sin(mp.x * 420.0) * 0.28, sin(mp.y * 210.0) * 0.10, 0.0, 0.0)).xyz); } // a fluted glass over a reflector
	 EMISSION = COLOR.rgb * mix(vec3(1.0, 0.92, 0.76) * on * 6.0, vec3(1.6, 0.5, 0.3) * (on * 1.2 + stop * 4.5), red); }
