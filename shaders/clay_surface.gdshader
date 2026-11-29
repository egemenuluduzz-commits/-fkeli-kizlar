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

// Zemin deseni: 0 yok, 1 parke, 2 seramik karo
uniform int pattern = 0;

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

float chance(vec2 cell) {
	return fract(sin(dot(cell, vec2(12.9898, 78.233))) * 43758.5453);
}

// Derinliğe doğru uzanan, şaşırtmalı dizilmiş parkeler
vec3 planks(vec3 color, vec2 p) {
	float row = floor(p.x / 0.16);
	float along = p.y + chance(vec2(row, 3.0)) * 1.2;
	float piece = floor(along / 1.2);
	float tone = chance(vec2(row, piece));
	color *= 0.82 + tone * 0.34 + sin(p.x * 210.0 + sin(along * 7.0 + tone * 9.0) * 2.0) * 0.035;
	float seam = min(fract(p.x / 0.16) * 0.16, fract(along / 1.2) * 1.2);
	return color * mix(0.62, 1.0, smoothstep(0.004, 0.012, seam));
}

// Bej seramik: 40 cm karolar, açık derz, hafif benekli
vec3 tiles(vec3 color, vec2 p, float speckle) {
	vec2 cell = floor(p / 0.42);
	vec2 inside = fract(p / 0.42) * 0.42;
	color *= 0.9 + chance(cell) * 0.16 + (speckle - 0.5) * 0.3;
	float grout = min(inside.x, inside.y);
	return mix(vec3(0.82, 0.77, 0.7), color, smoothstep(0.008, 0.016, grout));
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
	if (pattern == 1) {
		color = planks(color, clay_position.xz);
	} else if (pattern == 2) {
		color = tiles(color, clay_position.xz, texture(grain, clay_position.xz * 2.3).r);
	}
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

	// Cilalı zeminler daha düz ve parlaktır.
	vec3 dent = (print - 0.5) * (pattern == 0 ? 0.34 : 0.08);
	NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(dent, 0.0)).xyz);
	ALBEDO = color;
	ROUGHNESS = pattern == 0 ? 0.62 : 0.3;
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
