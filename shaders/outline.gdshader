shader_type spatial;
// Thin white line round the thing you can use: the same shape, slightly fatter, drawn inside out.
render_mode unshaded, cull_front, shadows_disabled, fog_disabled;
void vertex() { float d = length((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz); float s = length(MODEL_MATRIX[0].xyz); VERTEX += NORMAL * clamp(d * 0.0028, 0.002, 0.03) / max(s, 0.01); }
void fragment() { ALBEDO = vec3(0.94, 0.96, 0.92); }
