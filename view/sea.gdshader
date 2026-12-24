shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;
uniform sampler2D shore : filter_linear, repeat_disable;
uniform float span = 21.0;
uniform vec2 middle;
uniform float reach = 1.0;  // how much bigger than a 13-tile island
uniform vec3 sea : source_color;
uniform vec3 deep : source_color;
uniform vec3 foam : source_color;
uniform vec3 fog_color : source_color;
varying vec2 spot;

void vertex() {
	spot = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	vec2 wobble = vec2(sin(spot.y * 2.1 + TIME * 0.7), cos(spot.x * 1.9 + TIME * 0.6)) * 0.07
		+ vec2(sin(spot.y * 5.3 - TIME), cos(spot.x * 4.7 + TIME * 0.9)) * 0.03;
	float far = texture(shore, (spot + wobble + 4.0) / span).r * 4.0;
	vec3 color = mix(sea * 1.1, deep, smoothstep(0.0, 3.2, far));
	// A solid band at the shore, then rings that drift outward and fade.
	float edge = 1.0 - smoothstep(0.10, 0.14, far + sin(TIME * 0.9) * 0.03);
	float ring = fract(far * 0.9 - TIME * 0.12);
	float lines = smoothstep(0.0, 0.03, ring) * (1.0 - smoothstep(0.05, 0.09, ring)) * (1.0 - smoothstep(0.4, 2.4, far)) * step(0.12, far);
	color = mix(color, foam, max(edge, lines * 0.55));
	// Slow glints farther out.
	float glint = sin(spot.x * 1.3 + sin(spot.y * 0.8 + TIME * 0.25) * 2.0) * sin(spot.y * 3.1 + TIME * 0.4 + sin(spot.x * 0.6) * 2.0);
	color = mix(color, foam, smoothstep(0.93, 0.98, glint) * 0.22);
	// The world ends in fog.
	ALBEDO = mix(color, fog_color, smoothstep(7.5 * reach, 17.0 * reach, distance(spot, middle)));
}
