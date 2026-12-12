shader_type canvas_item;
render_mode unshaded;
// Sabit kâğıt lifi. Taneler kareden kareye titreşmez.
float hash(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * vec3(0.1031,0.1030,0.0973));
	p3 += dot(p3,p3.yxz + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}
void fragment() {
	vec2 p = floor(FRAGCOORD.xy);
	float grit = hash(p) + 0.36*hash(floor(p*vec2(0.22,0.55))) - 0.68;
	float edge = smoothstep(0.28,0.73,length(UV-0.5));
	vec3 shade = mix(vec3(0.19,0.065,0.14),vec3(1.0,0.89,0.67),step(0.0,grit));
	COLOR = vec4(mix(shade,vec3(0.16,0.055,0.12),edge),abs(grit)*0.103+edge*0.16);
}
