// Ekran filtresi: kenarları fırça darbesiyle kırar ve tuval dokusu ekler.
// Karakterlerin bulunduğu dikdörtgenler atlanır, piksel resimleri net kalır.
shader_type canvas_item;

uniform sampler2D screen : hint_screen_texture, filter_linear;
uniform sampler2D brush : filter_linear, repeat_enable;
uniform vec4 keep[6]; // karakter alanları (UV): x0, y0, x1, y1
uniform float smear = 5.0; // kayma: ekran yüksekliğinin smear/1600 oranı

void fragment() {
	vec2 uv = SCREEN_UV;
	float aspect = SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x;
	vec2 canvas = vec2(uv.x * aspect, uv.y);

	float inside = 0.0;
	for (int i = 0; i < 6; i++) {
		vec2 low = smoothstep(keep[i].xy - 0.008, keep[i].xy, uv);
		vec2 high = 1.0 - smoothstep(keep[i].zw, keep[i].zw + 0.008, uv);
		inside = max(inside, low.x * low.y * high.x * high.y);
	}

	vec3 dab = texture(brush, canvas * 2.4).rgb - 0.5;
	vec2 offset = dab.gb * smear / 1600.0 * (1.0 - inside);
	offset.x /= aspect;
	vec3 color = texture(screen, uv + offset).rgb;
	// Komşu darbeyle hafif karışım: boya yumuşaklığı
	vec3 other = texture(screen, uv - offset * 0.6).rgb;
	color = mix(color, other, 0.35 * (1.0 - inside));

	// Kenarlara erik moru, kesik kesik boya çizgisi: şekiller okunaklı kalır.
	// Çizgi kalınlığı ekran yoğunluğuyla büyür (iPhone'da yaklaşık 3 piksel).
	float thickness = max(1.2, 1.0 / SCREEN_PIXEL_SIZE.x / 400.0);
	vec2 step_x = vec2(SCREEN_PIXEL_SIZE.x * thickness, 0.0);
	vec2 step_y = vec2(0.0, SCREEN_PIXEL_SIZE.y * thickness);
	vec3 luma = vec3(0.3, 0.6, 0.1);
	vec2 slope = vec2(
		dot(texture(screen, uv + offset + step_x).rgb - texture(screen, uv + offset - step_x).rgb, luma),
		dot(texture(screen, uv + offset + step_y).rgb - texture(screen, uv + offset - step_y).rgb, luma));
	float edge = smoothstep(0.05, 0.22, length(slope)) * (1.0 - inside);
	color = mix(color, color * vec3(0.7, 0.56, 0.76), edge * (0.65 + dab.r * 0.5));

	float grain = texture(brush, canvas * 9.0).r - 0.5;
	color *= 1.0 + grain * 0.05 * (1.0 - inside);
	COLOR = vec4(color, 1.0);
}
