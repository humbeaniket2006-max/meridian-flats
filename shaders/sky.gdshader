shader_type sky;
uniform sampler2D pano : filter_linear, source_color; uniform sampler2D dusk : filter_linear, source_color; uniform float low = 0.0; uniform float gain = 1.0; uniform vec3 tint = vec3(1.0); uniform float stars = 0.0; uniform float spin = 0.0; uniform float grey = 0.0;
void sky() { vec2 uv = vec2(atan(EYEDIR.x, -EYEDIR.z) / TAU, acos(clamp(EYEDIR.y, -1.0, 1.0)) / PI); uv.x = fract(uv.x - spin / TAU); uv.y = min(uv.y / 0.55, 0.995); vec3 e = textureLod(dusk, uv, 0.0).rgb; float el = dot(e, vec3(0.3, 0.55, 0.15)); e = max(mix(vec3(el), e, 1.75), 0.0) * mix(vec3(1.0), vec3(1.30, 0.86, 0.60), smoothstep(0.34, 0.0, EYEDIR.y)) * 1.35; vec3 c = mix(textureLod(pano, uv, 0.0).rgb, e, low); c = mix(c, vec3(dot(c, vec3(0.3, 0.55, 0.15))) * mix(1.0, 0.8, grey), grey) * gain * tint;
	if (stars > 0.01 && !AT_CUBEMAP_PASS && EYEDIR.y > 0.0) { vec3 q = EYEDIR * 160.0, c0 = floor(q), f0 = fract(q) - 0.5; float h = fract(sin(dot(c0, vec3(12.9, 78.2, 37.7))) * 43758.5); c += vec3(0.8, 0.88, 1.0) * step(0.985, h) * smoothstep(0.32, 0.0, length(f0)) * stars * (0.4 + 2.0 * fract(h * 91.0)) * smoothstep(0.0, 0.25, EYEDIR.y); }
	if (LIGHT0_ENABLED && !AT_CUBEMAP_PASS) { float m = dot(EYEDIR, LIGHT0_DIRECTION); c += LIGHT0_COLOR * (smoothstep(0.99985, 0.99995, m) * 30.0 + pow(max(m, 0.0), 900.0) * 0.8 + pow(max(m, 0.0), 60.0) * (0.06 + 0.16 * low) + pow(max(m, 0.0), 9.0) * 0.10 * low); }
	if (EYEDIR.y < 0.0) c = mix(c, vec3(0.30, 0.34, 0.30) * gain * tint, smoothstep(0.002, -0.012, EYEDIR.y)); COLOR = c;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	COLOR = max(1.055 * pow(max(c, vec3(0.0)), vec3(0.4166667)) - 0.055, vec3(0.0)); // the browser renderer expects screen colours from a sky
#endif
}
