shader_type spatial;
// A visible shaft of lamp light in the night air: brightest at the bulb and through the middle.
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform vec3 col = vec3(1.0, 0.85, 0.6); uniform float power = 0.25; varying float along;
void vertex() { along = UV.y; }
void fragment() { float e = abs(dot(NORMAL, VIEW)); ALBEDO = col * power * pow(e, 1.8) * pow(clamp(1.0 - along, 0.0, 1.0), 1.6) * smoothstep(0.3, 2.5, length(VERTEX)); }
