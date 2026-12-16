shader_type spatial;
render_mode diffuse_lambert_wrap, specular_disabled;
uniform vec3 asphalt : source_color = vec3(.317, .329, .42);
uniform vec3 yellow : source_color = vec3(1.,.693,.21);
uniform vec3 white : source_color = vec3(.94,.92,.79);

float stripe(float d, float half_width, float aa){
	return 1. - smoothstep(max(0.,half_width-aa),half_width+aa,abs(d));
}
float hash(vec2 p) {
	return fract(52.982 * fract(dot(p, vec2(0.06711056, 0.00583715))));
}

void fragment() {
	vec2 p = (UV - vec2(.5))*532.;
	vec2 block = abs(mod(p + vec2(42.), 84.)-vec2(42.));
	float along = max(block.x, block.y);
	float side = min(block.x, block.y);
	float aa = max(.013, fwidth(side) * .55);
	float aa_a = max(.013,fwidth(along) * .55);
	float fade = 1.0-smoothstep(.15,.55,aa);
	float roadway = step(13.5,along);
	float grain = hash(floor(p*15.3)) * .068 + hash(floor(p*4.5)) * .035;
	vec3 col = asphalt * (.945 + grain);
	float patch = .025*sin(p.x*3.+sin(p.y)*.45)+.012*cos(p.y*.82);
	col += vec3(patch) * .66;
	float tramlines = cos(side * 1.26) * -.032 + .019*sin(side * 4.);
	col *= 1. - (tramlines+smoothstep(8.15,10.6,side)*.24)*roadway;
	float pair = stripe(side-.17,.073,aa);
	col = mix(col, yellow, pair * roadway * fade);
	float gutter = stripe(side-9.83,.083,aa);
	float tabs = stripe(side-9.42,.16,aa) * stripe(mod(along,4.)-2.,1.26,aa_a);
	col = mix(col,yellow,tabs*roadway*fade*.91);
	float dashed = stripe(side-5.06,.092,aa) * stripe(mod(along,7.)-3.5,1.67,aa_a);
	float crosswalk = stripe(along-10.82,1.31,aa_a) * stripe(mod(side+.67,1.34)-.67,.395,aa);
	float stopline = stripe(along-13.35,.17,aa_a);
	float paint = clamp((dashed+gutter)*roadway + (stopline+crosswalk) * step(side,9.45),0.,1.);
	col = mix(col,white,(paint*.94)*fade);
	ALBEDO = col;
	ROUGHNESS = 1.;
}
