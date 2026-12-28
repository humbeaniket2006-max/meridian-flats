const vec4 FIELD = vec4(-372.0, 40.0, 260.0, 240.0); // x, z, width, depth of the wheat
const float ROWS = 0.36;
uniform sampler2D crop : filter_linear, repeat_disable; // red: standing, green: straw left behind, blue: worked soil (half) or sown (full), alpha: 1 wheat, .66 corn, .33 sunflower
uniform vec4 plots = vec4(1.0); // how far each quarter has grown
vec2 crop_at(vec2 p) { vec2 u = (p - FIELD.xy) / FIELD.zw; if (u.x < 0.0 || u.y < 0.0 || u.x > 1.0 || u.y > 1.0) return vec2(0.0); return textureLod(crop, u, 0.0).rg; }
vec4 cell_at(vec2 p) { vec2 u = (p - FIELD.xy) / FIELD.zw; if (u.x < 0.0 || u.y < 0.0 || u.x > 1.0 || u.y > 1.0) return vec4(0.0); return textureLod(crop, u, 0.0); }
vec4 texel_at(vec2 p) { vec2 u = (p - FIELD.xy) / FIELD.zw; if (u.x < 0.0 || u.y < 0.0 || u.x >= 1.0 || u.y >= 1.0) return vec4(0.0); return texelFetch(crop, ivec2(u * vec2(textureSize(crop, 0))), 0); }
int kind_at(vec2 p) { vec2 u = clamp((p - FIELD.xy) / FIELD.zw, 0.0, 0.999); float a = texelFetch(crop, ivec2(u * vec2(textureSize(crop, 0))), 0).a; return a > 0.83 ? 0 : (a > 0.5 ? 1 : 2); }
float grow_at(vec2 p) { return p.y < 160.0 ? (p.x < -248.0 ? plots.x : plots.y) : (p.x < -248.0 ? plots.z : plots.w); }
float in_field(vec2 p) { vec2 a = min(p - FIELD.xy, FIELD.xy + FIELD.zw - p); return smoothstep(-0.3, 0.4, min(a.x, a.y)); }
