extends RefCounted
## Projedeki yazı tipleri (SIL OFL lisanslı, assets/fonts); her cihazda aynı görünür.

const NAMES := preload("res://assets/fonts/GreatVibes-Regular.ttf")
const TEXT := preload("res://assets/fonts/Marcellus-Regular.ttf")


## İsimler: okunaklı olsun diye artık el yazısı değil, konuşmalardaki yazıt harfleri.
## (Great Vibes istenirse NAMES ile yine kullanılabilir.)
static func fancy() -> Font:
	return TEXT


## Konuşma metni için Roma yazıtı havasında yazı.
static func classic() -> Font:
	return TEXT
