shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_schlick_ggx, alpha_to_coverage;
// an edge below 0.41 marks single twigs, whose cut-out must not grow with distance. In the light version plain light only: with BACKLIGHT, diffuse_lambert_wrap or AO_LIGHT_AFFECT whole groups of trees came out black in the software driver used for local pictures
global uniform vec3 sunward; // towards the sun, and as long as the sun is strong: nothing at night
uniform sampler2D tex : source_color, filter_linear_mipmap; uniform sampler2D nrm : filter_linear_mipmap; uniform vec3 tint : source_color = vec3(1.0); uniform float edge = 0.42; uniform float cut = 0.0; uniform float only = 0.0; uniform float sway = 1.0; uniform float back = 0.55;
varying vec3 vc; varying float hue;
void vertex() {
	vc = COLOR.rgb; vec3 o = MODEL_MATRIX[3].xyz; hue = fract(sin(dot(o.xz, vec2(12.9, 78.2))) * 43758.5); float t = TIME; vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float g = sin(t * 0.9 + o.x * 0.05 + o.z * 0.04) * 0.5 + 0.5; vec3 k = vec3(sin(t * 1.3 + o.x) + 1.0, 0.0, cos(t * 1.1 + o.z)) * COLOR.g * 0.16 * (0.4 + g); k += vec3(sin(t * 5.3 + w.x * 1.9 + w.z), sin(t * 4.7 + w.z * 2.1) * 0.6, cos(t * 5.9 + w.x + w.y * 1.7)) * COLOR.b * COLOR.b * 0.045 * (0.5 + g); VERTEX += k * sway; if (cut > 0.0 && distance(o, CAMERA_POSITION_WORLD) < cut || only > 0.0 && distance(o, CAMERA_POSITION_WORLD) > only) VERTEX = vec3(0.0);
}
void fragment() {
	float sh = clamp(vc.r, 0.0, 1.0); // far edges overshoot, which made white dots
	vec4 a = texture(tex, UV); vec2 s = vec2(textureSize(tex, 0)) * UV; float lod = max(0.0, 0.5 * log2(max(dot(dFdx(s), dFdx(s)), dot(dFdy(s), dFdy(s))))); a.a *= 1.0 + lod * (edge < 0.41 ? 0.08 : 0.22); ALPHA = min(a.a, 1.0); ALPHA_SCISSOR_THRESHOLD = edge; ALPHA_ANTIALIASING_EDGE = 0.3; ALPHA_TEXTURE_COORDINATE = s;
	vec3 c = a.rgb * tint * mix(vec3(0.92, 1.0, 0.9), vec3(1.14, 1.0, 0.84), hue); ALBEDO = c * vec3(0.95, 0.90, 0.95) * mix(0.62, 1.12, sh) * (0.74 + 0.47 * back); NORMAL_MAP = texture(nrm, UV).rgb; NORMAL_MAP_DEPTH = 0.7 * step(lod, 3.0); if (!FRONT_FACING) NORMAL = -NORMAL;
	float lit = length(sunward), into = pow(clamp(dot(-VIEW, (VIEW_MATRIX * vec4(sunward / max(lit, 0.001), 0.0)).xyz) * 0.5 + 0.5, 0.0, 1.0), 3.0) * lit; vec3 thru = pow(c, vec3(0.8)) * vec3(1.15, 1.25, 0.42) * mix(vec3(1.55, 0.92, 0.55), vec3(1.0), smoothstep(0.05, 0.50, sunward.y / max(lit, 0.001))); // sun that comes through a leaf: yellow green, strongest when you look towards the sun
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
	BACKLIGHT = thru * (0.4 + 1.6 * into) * back * 2.2 * step(0.001, lit); EMISSION = thru * into * (0.12 + 0.88 * sh) * 0.46 * back;
#else
	EMISSION = thru * into * (0.12 + 0.88 * sh) * 0.46 * back;
#endif
	ROUGHNESS = 0.85; SPECULAR = 0.12 * step(lod, 2.0); AO = mix(0.55, 1.0, sh);
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	ALBEDO *= vec3(0.74, 0.78, 0.86); // near trees came out yellow in the browser
#endif
}
