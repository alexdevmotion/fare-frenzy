shader_type spatial;
render_mode unshaded, cull_back, blend_mix, depth_draw_always;

// The second cab is reflected across the studio floor. Blend it out towards
// the rim, where the acrylic gives way to an opaque ring of brushed steel.
void fragment() {
	vec2 p = (UV-.5)*26.;
	float r = length(p);
	float halo = exp(-7.*abs(r-2.95));
	float circle = 1.-smoothstep(2.84,2.875,r);
	vec3 ink = vec3(.061,.08,.173);
	vec3 metal = vec3(.236,.317,.493);
	vec3 finish = mix(ink,metal,.78*circle+.08);
	finish += halo*vec3(.006,.345,.41);
	finish += vec3(.11,.18,.24)*(1.-smoothstep(.0,.032,abs(r-3.24)));
	finish += vec3(.045,.037,.089)*smoothstep(1.7,3.1,r);
	ALBEDO = OUTPUT_IS_SRGB ? finish : pow(finish,vec3(2.2));
	ALPHA = 1.-.24*(1.-smoothstep(1.65,2.86,r));
}
