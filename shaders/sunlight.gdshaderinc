// Sun that comes through leaves and needles, used by leaf.gdshader (near trees) and pines.gdshader (far ones)
global uniform vec3 sunward; // towards the sun, and as long as the sun is strong: nothing at night
vec3 sun_through(vec3 look, out vec3 open) { // look: from the camera to the tree. Yellow green, strongest when you look towards the sun, warm in the evening
	float lit = length(sunward), into = clamp(dot(normalize(look), sunward / max(lit, 0.001)) * 0.5 + 0.5, 0.0, 1.0); open = vec3(1.15, 1.25, 0.42) * mix(vec3(1.55, 0.92, 0.55), vec3(1.0), smoothstep(0.05, 0.50, sunward.y / max(lit, 0.001))) * step(0.001, lit);
	return open * into * into * into * lit;
}
