extends RefCounted
## Karakter kartonu. Ekranda hep dik görünür (kenarlarda yatmaz), ama derinliği ayağının
## bastığı yerde duran dik bir levhanınki gibidir: arkasındaki duvarın içine girmez,
## önündeki duvarın da arkasında kalır.

const SHADER := "shader_type spatial;
render_mode unshaded, cull_disabled, skip_vertex_transform%s;
uniform sampler2D picture : source_color, filter_nearest, repeat_disable;
uniform vec4 tint : source_color;

void vertex() {
	vec3 feet = (MODELVIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	// Ekrana paralel köşe noktası
	vec3 corner = feet + vec3(VERTEX.x, VERTEX.y, 0.0);
	// Aynı bakış ışını üzerinde, ayaktan geçen dik düzleme taşı (ekrandaki yeri değişmez).
	vec3 up = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	vec3 normal = normalize(vec3(0.0, 0.0, 1.0) - up * up.z);
	VERTEX = corner * (dot(feet, normal) / dot(corner, normal));
}

void fragment() {
	vec4 color = texture(picture, UV);
	if (color.a < 0.5) {
		// Kartonun kesilmiş, hafif yamuk kâğıt payı.
		vec2 rim = vec2(0.43,0.43) / vec2(textureSize(picture,0));
		rim *= 1.0 + 0.10*sin(UV.y*61.0+UV.x*29.0);
		float a = max(texture(picture,UV+rim).a,texture(picture,UV-rim).a);
		a = max(a,max(texture(picture,UV+vec2(-rim.x,rim.y)).a,texture(picture,UV+vec2(rim.x,-rim.y)).a));
		if (a < 0.5) { discard; }
		color = vec4(1.0,0.89,0.69,1.0);
	}
	ALBEDO = color.rgb * tint.rgb;%s
}"

static var _solid: Shader
static var _ghost: Shader


## size: metre; feet: resmin ortasının ayak tabanından yüksekliği (metre).
## ghost: duvar arkasında da görünen soluk kopya.
static func create(size: Vector2, feet: float, tint: Color, ghost := false) -> MeshInstance3D:
	if _solid == null:
		_solid = Shader.new()
		_solid.code = SHADER % ["", ""]
		_ghost = Shader.new()
		_ghost.code = SHADER % [", depth_test_disabled", "\n\tALPHA = 0.35;"]
	var material := ShaderMaterial.new()
	material.shader = _ghost if ghost else _solid
	material.set_shader_parameter("tint", tint)
	var mesh := QuadMesh.new()
	mesh.size = size
	mesh.center_offset = Vector3(0, feet, 0)
	mesh.material = material
	# Köşeler shader'da taşındığı için görünürlük kutusu geniş tutulur.
	mesh.custom_aabb = AABB(Vector3(-2, -1, -2), Vector3(4, 5, 4))
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return instance


static func show_picture(instance: MeshInstance3D, picture: Texture2D) -> void:
	instance.mesh.surface_get_material(0).set_shader_parameter("picture", picture)
