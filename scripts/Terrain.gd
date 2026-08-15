class_name Terrain

enum Type { TEE, FAIRWAY, GREEN, ROUGH, BUNKER, WOODS, WATER }

static func color(t: int) -> Color:
	match t:
		Type.TEE:
			return Color(0.75, 0.8, 0.85)
		Type.FAIRWAY:
			return Color(0.35, 0.65, 0.3)
		Type.GREEN:
			return Color(0.45, 0.85, 0.4)
		Type.ROUGH:
			return Color(0.25, 0.4, 0.2)
		Type.BUNKER:
			return Color(0.85, 0.75, 0.5)
		Type.WOODS:
			return Color(0.1, 0.25, 0.12)
		Type.WATER:
			return Color(0.2, 0.45, 0.8)
		_:
			return Color.MAGENTA
