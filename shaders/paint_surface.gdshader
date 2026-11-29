// Elle boyanmış yüzey: fırça darbeleri dünya koordinatında (UV gerekmez), sıcak/soğuk renk
// lekeleri ve fırça izine göre kırılan yumuşak ışık bantları.
shader_type spatial;
render_mode specular_disabled;

uniform vec4 base : source_color = vec4(1.0);
uniform sampler2D brush : filter_linear_mipmap, repeat_enable;
uniform bool object_space = false; // hareket eden nesnelerde fırça izi nesneyle gider
uniform vec3 glow : source_color = vec3(0.0);
uniform float glow_energy = 0.0;
// Apartman cephelerindeki pencere deseni
uniform bool use_map = false;
uniform sampler2D albedo_map : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D emission_map : source_color, filter_linear_mipmap, repeat_enable;
uniform vec3 map_scale = vec3(1.0);
uniform vec3 map_offset = vec3(0.0);
uniform float map_glow = 0.0;

varying vec3 paint_position;
varying vec3 paint_normal;
varying float stroke;

void vertex() {
	if (object_space) {
		paint_position = VERTEX;
		paint_normal = NORMAL;
	} else {
		paint_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
		paint_normal = normalize(MODEL_NORMAL_MATRIX * NORMAL);
	}
}

vec3 triplanar(sampler2D picture, vec3 p, vec3 weight) {
	return texture(picture, p.zy).rgb * weight.x + texture(picture, p.xz).rgb * weight.y
		+ texture(picture, p.xy).rgb * weight.z;
}

void fragment() {
	vec3 weight = pow(abs(paint_normal), vec3(4.0));
	weight /= weight.x + weight.y + weight.z;
	vec3 fine = triplanar(brush, paint_position * 0.36, weight);
	vec3 broad = triplanar(brush, paint_position * 0.1 + vec3(0.37), weight);

	float value = (fine.r - 0.5) * 0.42 + (broad.r - 0.5) * 0.42;
	float warmth = (broad.g - 0.5) * 1.5 + (fine.g - 0.5) * 0.5;
	vec3 color = base.rgb * (1.0 + value * 0.6);
	// Sıcak darbeler şeftaliye, soğuk darbeler leylak-mavisine kayar.
	color = mix(color, color * vec3(1.18, 0.95, 0.86), clamp(warmth, 0.0, 1.0));
	color = mix(color, color * vec3(0.84, 0.94, 1.2), clamp(-warmth, 0.0, 1.0));

	vec3 light_up = vec3(0.0);
	if (use_map) {
		vec3 wobble = vec3(fine.r - 0.5, fine.b - 0.5, fine.g - 0.5) * 0.012; // boyalı kenar
		vec3 p = paint_position * map_scale + map_offset + wobble;
		vec2 side_x = vec2(p.z, -p.y);
		vec2 side_z = vec2(p.x, -p.y);
		float wx = weight.x / max(weight.x + weight.z, 0.001);
		float upright = 1.0 - weight.y;
		vec3 windows = mix(texture(albedo_map, side_z).rgb, texture(albedo_map, side_x).rgb, wx);
		color *= mix(vec3(1.0), windows, upright);
		light_up = mix(texture(emission_map, side_z).rgb, texture(emission_map, side_x).rgb, wx)
			* upright * map_glow;
	}

	ALBEDO = clamp(color, 0.0, 1.0);
	ROUGHNESS = 1.0;
	EMISSION = glow * glow_energy * (1.0 + value) + light_up;
	stroke = (fine.b - 0.5) * 0.6;
}

void light() {
	float facing = dot(NORMAL, LIGHT) + stroke;
	// İki yumuşak boya bandı
	float band = smoothstep(-0.05, 0.2, facing) * 0.55 + smoothstep(0.45, 0.7, facing) * 0.45;
	DIFFUSE_LIGHT += band * ATTENUATION * LIGHT_COLOR / PI;
}
