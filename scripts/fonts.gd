extends RefCounted
## Projedeki yazı tipleri (SIL OFL lisanslı, assets/fonts); her cihazda aynı görünür.

const NAMES := preload("res://assets/fonts/GreatVibes-Regular.ttf")
const TEXT := preload("res://assets/fonts/Marcellus-Regular.ttf")


## İsimler için süslü el yazısı.
static func fancy() -> Font:
	return NAMES


## Konuşma metni için Roma yazıtı havasında yazı.
static func classic() -> Font:
	return TEXT
