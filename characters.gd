extends RefCounted
## Seleccion de personajes: aspecto en primera persona (mangas/bufanda/gorro
## del rifle) y ficha de agente para retratos y cinemáticas.

const LIST := [
	{
		"id": "kraft", "name": "KRAFT", "title": "EL CLÁSICO",
		"desc": "Francotirador de toda la vida. MANGA VERDE, gorro teal y bufanda roja.",
		"accent": "c0562f", "badge": "K",
		"palette": {"jacket": "6f8f4c", "jacket_dark": "506b38", "pants": "7d5a38", "boot": "3c2718", "hat": "2f7d78", "hat_dark": "235f5b", "scarf": "cf4a36", "scarf_dark": "a83a2d", "pack": "9d7a4c", "roll": "2f7d78"},
		"person": {"suit": "6f8f4c", "suit_dark": "506b38", "pants": "7d5a38", "accent": "cf4a36", "hat": "cap", "hat_col": "2f7d78", "shirt": "f4e8ce", "mustache": true},
	},
	{
		"id": "polar", "name": "POLAR", "title": "LA SOMBRA DEL NORTE",
		"desc": "Paciencia de hielo. Chaqueta azul, bufanda mostaza y pulso firme.",
		"accent": "3f6d8f", "badge": "P",
		"palette": {"jacket": "3f6d8f", "jacket_dark": "2d546f", "pants": "3f3c52", "boot": "2b2a30", "hat": "e8dcc0", "hat_dark": "c9b78e", "scarf": "e0a83a", "scarf_dark": "b57a18", "pack": "7d6a52", "roll": "e0a83a"},
		"person": {"suit": "3f6d8f", "suit_dark": "2d546f", "pants": "3f3c52", "accent": "e0a83a", "hat": "cap", "hat_col": "e8dcc0", "shirt": "f4e8ce", "mustache": true},
	},
	{
		"id": "rubi", "name": "RUBÍ", "title": "LA CARMESÍ",
		"desc": "Atrevida y precisa. Cazadora granate, gorro crema y mirada de halcón.",
		"accent": "a83a2d", "badge": "R",
		"palette": {"jacket": "9c3a2e", "jacket_dark": "743025", "pants": "4b3d38", "boot": "2f2119", "hat": "f1e2bf", "hat_dark": "d4bf93", "scarf": "f1e2bf", "scarf_dark": "d0bc93", "pack": "7a5a3a", "roll": "f1e2bf"},
		"person": {"suit": "9c3a2e", "suit_dark": "743025", "pants": "4b3d38", "accent": "f1e2bf", "hat": "sunhat", "hat_col": "f1e2bf", "shirt": "f4e8ce", "mustache": false, "skirt": true},
	},
	{
		"id": "mostaza", "name": "MOSTAZA", "title": "EL VETERANO",
		"desc": "Treinta campañas de cartón. Abrigo mostaza y bufanda verde agua.",
		"accent": "b57a18", "badge": "M",
		"palette": {"jacket": "c08a2e", "jacket_dark": "8f6520", "pants": "5b4a3a", "boot": "3a2a1c", "hat": "4a3a26", "hat_dark": "32271a", "scarf": "2f7d78", "scarf_dark": "235f5b", "pack": "8a6a44", "roll": "2f7d78"},
		"person": {"suit": "c08a2e", "suit_dark": "8f6520", "pants": "5b4a3a", "accent": "2f7d78", "hat": "fedora", "hat_col": "4a3a26", "shirt": "f4e8ce", "mustache": true},
	},
	{
		"id": "noche", "name": "NOCHE", "title": "LA SOMBRA",
		"desc": "Nadie lo ve llegar. Traje carbón, gorro negro y bufanda dorada.",
		"accent": "2d3142", "badge": "N",
		"palette": {"jacket": "3a3f52", "jacket_dark": "272b3a", "pants": "2d2b32", "boot": "1c1a20", "hat": "1f2330", "hat_dark": "12151f", "scarf": "e0a83a", "scarf_dark": "b57a18", "pack": "3d3d46", "roll": "e0a83a"},
		"person": {"suit": "3a3f52", "suit_dark": "272b3a", "pants": "2d2b32", "accent": "e0a83a", "hat": "cap", "hat_col": "1f2330", "shirt": "f4e8ce", "mustache": true},
	},
	{
		"id": "hueso", "name": "HUESO", "title": "EL FANTASMA",
		"desc": "Camuflaje de cartón crudo para emboscadas de invierno. Bufanda granate.",
		"accent": "8a7a5c", "badge": "H",
		"palette": {"jacket": "e2d6ba", "jacket_dark": "bfb08e", "pants": "5b4a3a", "boot": "3a2a1c", "hat": "5c5142", "hat_dark": "40382d", "scarf": "9c3a2e", "scarf_dark": "743025", "pack": "9d7a4c", "roll": "5c5142"},
		"person": {"suit": "e2d6ba", "suit_dark": "bfb08e", "pants": "5b4a3a", "accent": "9c3a2e", "hat": "cap", "hat_col": "5c5142", "shirt": "fffaf0", "mustache": true},
	},
]


static func get_char(id: String) -> Dictionary:
	for c in LIST:
		if str(c.id) == id:
			return c
	return LIST[0]


static func sniper_palette(id: String) -> Dictionary:
	var src: Dictionary = get_char(id).palette
	var out: Dictionary = {}
	for k in src:
		out[k] = Color(str(src[k]))
	return out


static func person_style(id: String) -> Dictionary:
	var src: Dictionary = get_char(id).person
	var out: Dictionary = {}
	for k in src:
		if src[k] is String:
			out[k] = Color(str(src[k]))
		else:
			out[k] = src[k]
	return out


static func accent(id: String) -> Color:
	return Color(str(get_char(id).accent))
