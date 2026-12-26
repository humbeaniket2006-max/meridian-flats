const vec4 FIELD = vec4(-372.0, 40.0, 260.0, 240.0); // x, z, width, depth of the wheat
const float ROWS = 0.36;
uniform sampler2D crop : filter_linear, repeat_disable; // red: standing, green: straw left behind
vec2 crop_at(vec2 p) { vec2 u = (p - FIELD.xy) / FIELD.zw; if (u.x < 0.0 || u.y < 0.0 || u.x > 1.0 || u.y > 1.0) return vec2(0.0); return textureLod(crop, u, 0.0).rg; }
float in_field(vec2 p) { vec2 a = min(p - FIELD.xy, FIELD.xy + FIELD.zw - p); return smoothstep(-0.3, 0.4, min(a.x, a.y)); }
