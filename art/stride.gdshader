shader_type spatial;
render_mode diffuse_lambert, specular_disabled;

// The UVs encode one rigid limb and its side. A single instanced surface
// carries the whole figure, including the gait phase and speed of this walker.
void vertex() {
	float swing = INSTANCE_CUSTOM.r * 2.0 - 1.0;
	float step_phase = INSTANCE_CUSTOM.g * 2.0 - 1.0;
	float pace = INSTANCE_CUSTOM.b;
	float side = UV.x;
	float arm = step(1.5, UV.y);
	if (UV.y > .5) {
		float angle = side * swing * mix(.432, -.37, arm);
		float pivot = mix(.818, 1.24, arm);
		mat2 hinge = mat2(vec2(cos(angle),sin(angle)),vec2(-sin(angle), cos(angle)));
		VERTEX.yz = hinge * (VERTEX.yz - vec2(pivot,0.)) + vec2(pivot,0.);
		NORMAL.yz = hinge * NORMAL.yz;
		float lift = smoothstep(.15,.83,side * step_phase);
		VERTEX.y += lift * .097 * pace * (1.-arm) * (1.-smoothstep(.06,.68,VERTEX.y));
	}
	VERTEX.y -= .065*swing*swing;
	VERTEX.x += .032*step_phase*smoothstep(.15,1.18,VERTEX.y);
}

void fragment() {
	vec3 c = COLOR.rgb;
	if (!OUTPUT_IS_SRGB) {
		c = mix(c / 12.92, pow((c + .055) / 1.055, vec3(2.4)), step(vec3(.04045), c));
	}
	ALBEDO = c;
	ROUGHNESS = .92;
}
