shader_type fog;
// PC only: mist that lies in the creek valley and drifts, thinning with height
#include "noise.gdshaderinc"
uniform float amount = 0.0; uniform float low = 0.0; uniform vec3 col : source_color = vec3(0.92, 0.94, 1.0);
void fog() { vec3 p = WORLD_POSITION; float n = vn(p.xz * 0.035 + vec2(TIME * 0.06, TIME * 0.03) + p.y * 0.05) * 0.6 + vn(p.xz * 0.12 - vec2(TIME * 0.08, 0.0) + p.y * 0.2) * 0.4; DENSITY = amount * smoothstep(0.25, 0.75, n) * exp(-max(p.y + 4.0 - low * 5.0, 0.0) * mix(0.42, 0.16, low)) * smoothstep(0.0, 0.2, UVW.x) * smoothstep(1.0, 0.8, UVW.x); ALBEDO = col; }
