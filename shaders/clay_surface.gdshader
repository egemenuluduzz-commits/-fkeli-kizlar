// Mat oyun hamuru: hafif renk alacası, parmak izi gibi girinti, yumuşak sarılan ışık ve
// çok az parlaklık. UV gerektirmez.
shader_type spatial;

uniform vec4 base : source_color = vec4(1.0);
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
uniform bool object_space = false; // hareket eden nesnelerde doku nesneyle gider
uniform vec3 glow : source_color = vec3(0.0);
uniform float glow_energy = 0.0;
// Apartman cephelerindeki pencere deseni
uniform bool use_map = false;
uniform sampler2D albedo_map : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D emission_map : source_color, filter_linear_mipmap, repeat_enable;
uniform vec3 map_scale = vec3(1.0);
uniform vec3 map_offset = vec3(0.0);
uniform float map_glow = 0.0;

varying vec3 clay_position;
varying vec3 clay_normal;

void vertex() {
	if (object_space) {
		clay_position = VERTEX;
		clay_normal = NORMAL;
	} else {
		clay_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
		clay_normal = normalize(MODEL_NORMAL_MATRIX * NORMAL);
	}
}

vec3 triplanar(sampler2D picture, vec3 p, vec3 weight) {
	return texture(picture, p.zy).rgb * weight.x + texture(picture, p.xz).rgb * weight.y
		+ texture(picture, p.xy).rgb * weight.z;
}

void fragment() {
	vec3 weight = pow(abs(clay_normal), vec3(4.0));
	weight /= weight.x + weight.y + weight.z;
	vec3 mottle = triplanar(grain, clay_position * 0.22, weight);
	vec3 print = triplanar(grain, clay_position * 1.15 + vec3(0.41), weight);

	// COLOR: zemine yakın köşe gölgesi
	vec3 color = base.rgb * (0.93 + mottle.r * 0.14) * COLOR.rgb;
	vec3 light_up = vec3(0.0);
	if (use_map) {
		vec3 p = clay_position * map_scale + map_offset + (mottle - 0.5) * 0.02;
		vec2 side_x = vec2(p.z, -p.y);
		vec2 side_z = vec2(p.x, -p.y);
		float wx = weight.x / max(weight.x + weight.z, 0.001);
		float upright = smoothstep(0.75, 0.4, weight.y);
		vec3 windows = mix(texture(albedo_map, side_z).rgb, texture(albedo_map, side_x).rgb, wx);
		color *= mix(vec3(1.0), windows, upright);
		light_up = mix(texture(emission_map, side_z).rgb, texture(emission_map, side_x).rgb, wx)
			* upright * map_glow;
	}

	vec3 dent = (print - 0.5) * 0.34;
	NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(dent, 0.0)).xyz);
	ALBEDO = color;
	ROUGHNESS = 0.62;
	SPECULAR = 0.25;
	EMISSION = glow * glow_energy + light_up;
}

void light() {
	// Işık biraz arkaya sarılır, gölge kenarı sıcak kalır: hamur yumuşaklığı.
	float facing = dot(NORMAL, LIGHT);
	float wrapped = clamp((facing + 0.35) / 1.35, 0.0, 1.0);
	float edge = smoothstep(0.0, 0.5, wrapped) * (1.0 - smoothstep(0.5, 1.0, wrapped));
	DIFFUSE_LIGHT += (vec3(wrapped * wrapped * 1.25) + vec3(0.12, 0.02, 0.0) * edge) * ATTENUATION * LIGHT_COLOR / PI;
	vec3 half_way = normalize(VIEW + LIGHT);
	SPECULAR_LIGHT += pow(max(dot(NORMAL, half_way), 0.0), 18.0) * 0.07 * ATTENUATION * LIGHT_COLOR;
}
