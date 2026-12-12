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

// Zemin deseni: 0 yok, 1 parke, 2 seramik karo, 3 işlemeli yorgan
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
	return mix(vec3(0.54, 0.43, 0.36), color, smoothstep(0.008, 0.016, grout));
}

vec3 triplanar(sampler2D picture, vec3 p, vec3 weight) {
	return texture(picture, p.zy).rgb * weight.x + texture(picture, p.xz).rgb * weight.y
		+ texture(picture, p.xy).rgb * weight.z;
}

// Elle basılmış duvar kâğıdı. Küçük kaymalar ve seyrek, çift renk baskı.
vec3 wallpaper(vec3 p, vec3 n, vec3 grain_sample) {
	vec2 room = p.xz + normalize(n.xz + vec2(0.00001)) * 0.16;
	float x = room.x;
	float z = room.y;
	vec3 paper = vec3(0.86,0.67,0.44);
	vec3 ink = vec3(0.52,0.22,0.12);
	if (z < 4.2) {
		if (x < 3.6) { paper = vec3(0.92,0.53,0.44); ink = vec3(0.57,0.12,0.16); }
		else if (x < 5.2) { paper = vec3(0.43,0.72,0.72); }
		else if (x < 8.2) { paper = vec3(0.69,0.48,0.77); ink = vec3(0.32,0.12,0.43); }
		else if (x < 10.8) { paper = vec3(0.53,0.74,0.46); ink = vec3(0.16,0.39,0.22); }
		else { paper = vec3(0.4,0.59,0.79); ink = vec3(0.13,0.22,0.54); }
	} else if (z > 5.6 && z < 11.0) {
		if (x < 6.0) { paper = vec3(0.35,0.65,0.55); ink = vec3(0.07,0.30,0.30); }
		else if (x > 11.0) { paper = vec3(0.94,0.64,0.27); }
		else if (x > 8.4) { paper = vec3(0.44,0.70,0.81); }
	} else if (z > 14.2) {
		paper = x < 8.4 ? vec3(0.75,0.49,0.52) : vec3(0.65,0.71,0.49);
	}
	vec2 uv = vec2(abs(n.x)>abs(n.z)? p.z:p.x,p.y) + (grain_sample.xy-0.5)*0.035;
	float band = smoothstep(0.48,0.50,uv.y);
	vec3 result = mix(paper*0.57,paper,band);
	float stripe = abs(fract(uv.x * 4.4)-0.5);
	result *= 1.0-0.22*(1.0-band)*smoothstep(0.41,0.49,stripe);
	vec2 q = uv * vec2(3.1,2.8);
	q.x += mod(floor(q.y),2.0)*0.5;
	q = abs(fract(q)-0.5);
	float petal = length(vec2(max(q.x,q.y)-0.128,min(q.x,q.y)*1.4));
	float stamp = 1.0-smoothstep(0.055,0.1,petal);
	result = mix(result,ink,stamp*0.55*band);
	result = mix(result,vec3(1.0,0.84,0.57),1.0-smoothstep(0.018,0.036,abs(uv.y-0.48)));
	return mix(result,vec3(0.96,0.78,0.60),smoothstep(0.4,0.95,abs(n.y)));
}

void fragment() {
	vec3 weight = pow(abs(clay_normal), vec3(4.0));
	weight /= weight.x + weight.y + weight.z;
	vec3 mottle = triplanar(grain, clay_position * 0.22, weight);
	vec3 print = triplanar(grain, clay_position * 1.15 + vec3(0.41), weight);

	// COLOR: zemine yakın köşe gölgesi
	vec3 color = base.rgb * (0.82 + mottle.r * 0.27) * COLOR.rgb;
	if (pattern == 4) {
		color = wallpaper(clay_position, clay_normal, print) * COLOR.rgb * (0.85 + 0.25*mottle.g);
	} else if (pattern == 1) {
		color = planks(color, clay_position.xz);
	} else if (pattern == 2) {
		color = tiles(color, clay_position.xz, texture(grain, clay_position.xz * 2.3).r);
	} else if (pattern == 3) {
		// Dikiş aralarındaki dört yapraklı çiçekler.
		vec2 stitch = clay_position.xz * 2.6;
		vec2 cell = abs(fract(stitch) - 0.5);
		float seam = smoothstep(0.45, 0.49, max(cell.x, cell.y));
		float petals = length(vec2(max(cell.x, cell.y) - 0.14, min(cell.x, cell.y) * 1.45));
		float flower = 1.0 - smoothstep(0.065, 0.105, petals);
		float center = 1.0 - smoothstep(0.04, 0.07, length(cell));
		vec3 thread = mix(vec3(1.0, 0.78, 0.56), vec3(1.0, 0.48, 0.12), center);
		color = mix(color, thread, weight.y * (0.18 * seam + 0.7 * max(flower, center)));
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
	vec3 dent = (print - 0.5) * ((pattern == 0 || pattern == 3) ? 0.34 : 0.08);
	NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(dent, 0.0)).xyz);
	ALBEDO = color;
	ROUGHNESS = (pattern == 0 || pattern == 3) ? 0.62 : 0.3;
	SPECULAR = 0.25;
	EMISSION = glow * glow_energy + light_up;
}

void light() {
	// Işık biraz arkaya sarılır, gölge kenarı sıcak kalır: hamur yumuşaklığı.
	float facing = dot(NORMAL, LIGHT);
	float wrapped = clamp((facing + 0.35) / 1.35, 0.0, 1.0);
	float edge = smoothstep(0.0, 0.5, wrapped) * (1.0 - smoothstep(0.5, 1.0, wrapped));
	DIFFUSE_LIGHT += (vec3(wrapped * wrapped * 1.08) + vec3(0.12, 0.02, 0.0) * edge) * ATTENUATION * LIGHT_COLOR / PI;
	vec3 half_way = normalize(VIEW + LIGHT);
	SPECULAR_LIGHT += pow(max(dot(NORMAL, half_way), 0.0), 18.0) * 0.07 * ATTENUATION * LIGHT_COLOR;
}
