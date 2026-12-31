shader_type spatial;
// Distant conifers: photographs of scanned trees that turn to face you. Each one picks its picture from where it stands.
render_mode cull_disabled, skip_vertex_transform, diffuse_lambert_wrap, specular_disabled, alpha_to_coverage;
#include "noise.gdshaderinc"
uniform vec3 haze = vec3(0.6, 0.68, 0.78); uniform float thick = 0.0; varying float air;
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic, repeat_disable; uniform sampler2D nrm : filter_linear_mipmap, repeat_disable; uniform float cut = 0.0; uniform float veil = 0.0; varying vec3 rt; varying vec3 fw; varying float hue; varying float up;
void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz; float s = length(MODEL_MATRIX[1].xyz), h = fract(sin(dot(o.xz, vec2(12.9, 78.2))) * 43758.5); hue = fract(h * 17.3); vec3 f = CAMERA_POSITION_WORLD - o; f.y = 0.0; float d = length(f); f /= max(d, 0.01); vec3 r = vec3(f.z, 0.0, -f.x); up = VERTEX.y / max(UV2.y, 0.01);
	float flip = h > 0.5 ? 1.0 : -1.0; UV.x = (floor(fract(h * 7.1) * UV2.x * 0.999) + (flip > 0.0 ? UV.x : 1.0 - UV.x)) * 0.125 + COLOR.r; vec3 w = o + r * VERTEX.x * s + vec3(0.0, VERTEX.y * s, 0.0); w += vec3(0.8, 0.0, 0.45) * up * up * sin(TIME * 0.8 + o.x * 0.05 + o.z * 0.04) * 0.10;
	if (cut > 0.0 && distance(o, CAMERA_POSITION_WORLD) < cut) w = o; air = 1.0 - (1.0 - haze_at(w, veil)) * (1.0 - thick * smoothstep(0.0, 200.0, distance(o, CAMERA_POSITION_WORLD))); rt = (VIEW_MATRIX * vec4(r * flip, 0.0)).xyz; fw = (VIEW_MATRIX * vec4(f, 0.0)).xyz; VERTEX = (VIEW_MATRIX * vec4(w, 1.0)).xyz; NORMAL = fw; }
void fragment() {
	vec4 a = texture(tex, UV); vec2 s = vec2(textureSize(tex, 0)) * UV; float lod = max(0.0, 0.5 * log2(max(dot(dFdx(s), dFdx(s)), dot(dFdy(s), dFdy(s))))); ALPHA = min(1.0, a.a * (1.0 + lod * 0.34)); ALPHA_SCISSOR_THRESHOLD = 0.40; ALPHA_ANTIALIASING_EDGE = 0.3; ALPHA_TEXTURE_COORDINATE = s;
	vec3 n = texture(nrm, UV).xyz * 2.0 - 1.0, c = a.rgb * mix(vec3(0.62, 0.74, 0.72), vec3(0.90, 0.86, 0.72), hue); vec3 u = (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz; NORMAL = normalize(rt * n.x * 0.9 + u * (n.y * 0.6 + 0.35) + fw * max(0.35, n.z)); ALBEDO = c * mix(0.50, 1.08, smoothstep(0.05, 0.75, up)); ROUGHNESS = 1.0; BACKLIGHT = c * vec3(0.34, 0.38, 0.24) * up; ALBEDO *= mix(0.84, 1.0, smoothstep(0.0, 0.7, up)); AO = mix(0.45, 1.0, smoothstep(0.0, 0.7, up)); FOG = vec4(haze, air); }
