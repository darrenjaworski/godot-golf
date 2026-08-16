enum Type { TEE, FAIRWAY, GREEN, ROUGH, BUNKER, WOODS, WATER }

const INK := Color(0.16, 0.13, 0.1)

# Vintage WPA-style national-park-brochure palette: muted, warm, screen-print
# tones rather than bright modern colors.
static func fill_color(t: int) -> Color:
	match t:
		Type.TEE:
			return Color(0.85, 0.78, 0.6)
		Type.FAIRWAY:
			return Color(0.5, 0.58, 0.36)
		Type.GREEN:
			return Color(0.46, 0.7, 0.42)
		Type.ROUGH:
			return Color(0.34, 0.4, 0.24)
		Type.BUNKER:
			return Color(0.82, 0.62, 0.28)
		Type.WOODS:
			return Color(0.2, 0.28, 0.18)
		Type.WATER:
			return Color(0.36, 0.56, 0.58)
		_:
			return Color.MAGENTA
