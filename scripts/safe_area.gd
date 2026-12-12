extends RefCounted
## Telefonda çentik ve ana ekran çizgisi, masaüstünde sabit kenar payı.

const SIMULATED_TOP := 59.0 # iPhone noktası (pt)
const SIMULATED_BOTTOM := 34.0
const PHONE_WIDTH := 393.0


static func touch_controls() -> bool:
	return OS.has_feature("mobile") or DisplayServer.is_touchscreen_available()


static func top(node: Node) -> float:
	return _insets(node).x


static func bottom(node: Node) -> float:
	return _insets(node).y


static func _insets(node: Node) -> Vector2:
	var view := node.get_viewport().get_visible_rect().size
	if not OS.has_feature("mobile"):
		if not touch_controls():
			return Vector2(14, 16)
		return Vector2(SIMULATED_TOP, SIMULATED_BOTTOM) * minf(view.x, view.y) / PHONE_WIDTH
	var safe := DisplayServer.get_display_safe_area()
	var screen := DisplayServer.screen_get_size()
	var unit := view.y / float(screen.y)
	return Vector2(safe.position.y, screen.y - safe.end.y) * unit
