shader_type spatial;
// Little people, rats and sheep. One draw call per kind and color; limbs swing here, not in script.
// UV2.x is the part: 0 body, 1 and 2 legs, 3 weapon arm, 4 off arm or tail, 5 and 6 wings, 7 a catapult's arm, 8 a ram's log. UV2.y is the pivot height.
// INSTANCE_CUSTOM: x walk phase, y walk amount, z action (0 to 1), w hurt flash.
render_mode specular_disabled;
uniform vec3 tint : source_color = vec3(1.0);
uniform bool aims = false;
uniform float solo_act = 0.0;  // for a single figure on a building
varying float flash;

vec2 swing(vec2 p, float pivot, float angle) {
	p.y -= pivot;
	return vec2(p.x * cos(angle) - p.y * sin(angle), p.x * sin(angle) + p.y * cos(angle) + pivot * 1.0);
}

void vertex() {
	float phase = INSTANCE_CUSTOM.x;
	float walk = INSTANCE_CUSTOM.y;
	float act = max(INSTANCE_CUSTOM.z, solo_act);
	flash = INSTANCE_CUSTOM.w;
	int part = int(UV2.x + 0.5);
	float angle = 0.0;
	if (part == 1) angle = sin(phase) * 0.75 * walk;
	if (part == 2) angle = -sin(phase) * 0.75 * walk;
	if (part == 3) {
		if (aims) {
			angle = act * 1.5;
		} else {
			float chop = act < 0.35 ? mix(0.0, 2.5, act / 0.35) : (act < 0.55 ? mix(2.5, 0.5, (act - 0.35) / 0.2) : mix(0.5, 0.0, (act - 0.55) / 0.45));
			angle = chop - sin(phase) * 0.35 * walk;
		}
	}
	if (part == 4) angle = sin(phase * 0.5) * 0.3 * walk;
	if (part == 7) angle = -(act < 0.18 ? mix(0.0, 1.9, act / 0.18) : mix(1.9, 0.0, (act - 0.18) / 0.82));  // a catapult lets fly, then is wound back
	if (part == 8) VERTEX.x += max(0.0, sin(TIME * 3.1)) * 0.2 * (1.0 - walk) - 0.06;  // a ram thumps
	if (part == 5 || part == 6) {  // wings beat about the shoulder
		float side = part == 5 ? 1.0 : -1.0;
		float beat = sin(TIME * 6.0) * 0.55 + 0.18;
		vec2 w = vec2(VERTEX.z, VERTEX.y - UV2.y);
		VERTEX.z = w.x * cos(beat) - w.y * sin(beat) * side;
		VERTEX.y = w.x * sin(beat) * side + w.y * cos(beat) + UV2.y;
	}
	VERTEX.xy = swing(VERTEX.xy, UV2.y, angle);
	NORMAL.xy = swing(NORMAL.xy, 0.0, angle);
	if (part != 1 && part != 2 && part < 5) VERTEX.y += abs(cos(phase)) * 0.02 * walk;
}

void fragment() {
	vec3 baked = pow(COLOR.rgb, vec3(2.2));
	ALBEDO = mix(mix(tint, baked, COLOR.a), vec3(1.0, 0.92, 0.8), flash);
	ROUGHNESS = 1.0;
}
