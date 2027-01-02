extends RefCounted
## MODO HISTORIA de SNIPBOARD: actos, localizaciones (temas visuales) y
## misiones de sigilo con briefing y cinemática de apertura.

const LOCATIONS := {
	"villa_day": {
		"name": "VILLA CARTÓN", "sub": "JARDINES DEL BARÓN · ATARDECER",
		"sky_far": "b3c08c", "sky_mid": "8fa965",
		"ground": "8fa65c", "hedge": "6c914e", "hedge2": "638748", "bush": "4d7a3f",
		"wall": "f0dcb8", "roof": "b8563a", "trim": "e5cba2",
		"bg": "f6d9ac", "ambient": "fff4e6", "sun": "ffe6c4", "sun_e": 0.52,
		"fog": "f6d9ac", "sky_tint": "ffffff", "moon": false,
	},
	"villa_night": {
		"name": "VILLA CARTÓN · NOCHE", "sub": "OPERACIÓN LUNA DE CARTÓN",
		"sky_far": "2e3a5c", "sky_mid": "3d4d73",
		"ground": "3f4f58", "hedge": "2f4f4a", "hedge2": "284441", "bush": "233c38",
		"wall": "b9a98c", "roof": "5b3a44", "trim": "8a7c68",
		"bg": "232c40", "ambient": "9fb4d8", "sun": "b8c8ee", "sun_e": 0.38,
		"fog": "232c40", "sky_tint": "6f86b8", "moon": true,
	},
	"greenhouse": {
		"name": "INVERNADERO REAL", "sub": "JARDÍN BOTÁNICO · AMANECER",
		"sky_far": "a7c8a0", "sky_mid": "86b38a",
		"ground": "7fa06a", "hedge": "568b54", "hedge2": "4b7a4c", "bush": "3f6b42",
		"wall": "e6efd0", "roof": "5f8f6c", "trim": "cfe0b8",
		"bg": "e3f0cf", "ambient": "f0fbe6", "sun": "f7ffe4", "sun_e": 0.55,
		"fog": "e3f0cf", "sky_tint": "e4ffd9", "moon": false,
	},
	"harbor": {
		"name": "PUERTO DE CARTÓN", "sub": "MUELLE DE LOS CONTENEDORES",
		"sky_far": "8fb6c8", "sky_mid": "6f9bb3",
		"ground": "9aa6a2", "hedge": "5d7f8f", "hedge2": "50707f", "bush": "446370",
		"wall": "d7d3c4", "roof": "3f6f8f", "trim": "b8b4a4",
		"bg": "d6e6ee", "ambient": "eef6ff", "sun": "f2f8ff", "sun_e": 0.50,
		"fog": "d6e6ee", "sky_tint": "d9f0ff", "moon": false,
	},
	"museum": {
		"name": "MUSEO DE CARTÓN", "sub": "GALERÍA DE LOS SECRETOS",
		"sky_far": "c8a98c", "sky_mid": "aa8a70",
		"ground": "9a7a62", "hedge": "7a5240", "hedge2": "6a4638", "bush": "5c3e32",
		"wall": "f4e3c8", "roof": "8f3a34", "trim": "dbc09a",
		"bg": "eed7b8", "ambient": "fff2dd", "sun": "ffe8c8", "sun_e": 0.55,
		"fog": "eed7b8", "sky_tint": "ffe3c2", "moon": false,
	},
	"rooftop": {
		"name": "AZOTEA DEL ARCHIVO", "sub": "TECHOS BAJO LA LLUVIA",
		"sky_far": "4a4f6a", "sky_mid": "5d6382",
		"ground": "555a66", "hedge": "3f4a55", "hedge2": "35404a", "bush": "2e3740",
		"wall": "a7a3a0", "roof": "4a4048", "trim": "8a8480",
		"bg": "363b50", "ambient": "b8c0dc", "sun": "c8d0f0", "sun_e": 0.40,
		"fog": "363b50", "sky_tint": "7a83a8", "moon": true,
	},
}

const CHAPTERS := [
	{"code": "ACTO I", "title": "EL IMPERIO DE CARTÓN", "sub": "El Barón controla el valle desde su villa de cartón. Empieza por la cima."},
	{"code": "ACTO II", "title": "SECRETOS EN EL PUERTO", "sub": "Los experimentos del Doctor y un cargamento que nunca llegó a su destino."},
	{"code": "ACTO III", "title": "EL ARCHIVO", "sub": "Lo que el Museo esconde y el hombre que mueve los hilos."},
]

const MISSIONS := [
	{
		"id": "baron", "chapter": 0, "code": "EXPEDIENTE 01", "title": "EL BARÓN",
		"location": "villa_day",
		"target": "EL BARÓN DE CARTÓN", "target_name": "EL BARÓN", "target_style": "baron",
		"target_kind": "person",
		"objective": "ELIMINA AL BARÓN",
		"escape": "ESCAPA A LA FURGONETA",
		"brief": "El Barón pasea por la terraza y los jardines de su villa. Elimínalo sin que nadie lo note y huye en la furgoneta del callejón.",
		"intel": "Traje granate, sombrero crema y bigote blanco. Se detiene junto a la fuente antes de volver a la terraza.",
		"time": 360.0,
		"start_x": 10.5, "start_z": 19.4, "start_yaw": 18.0,
		"target_route": [Vector2(-13, -13.8), Vector2(13, -13.8), Vector2(9.0, -7.0), Vector2(2.6, -4.8)],
		"extra_guards": [],
	},
	{
		"id": "case", "chapter": 0, "code": "EXPEDIENTE 02", "title": "LA VALIJA",
		"location": "villa_night",
		"target": "VALIJA CONFIDENCIAL", "target_name": "", "target_style": "",
		"target_kind": "object",
		"objective": "DESTRUYE LA VALIJA",
		"escape": "ESCAPA A LA FURGONETA",
		"brief": "De noche, un mensajero dejó una valija con pruebas sobre un pedestal junto a la fuente. Destrúyela de un disparo limpio y desaparece.",
		"intel": "Maletín marrón con refuerzos dorados, vigilado por un guardia que rodea la fuente. Un disparo basta.",
		"time": 360.0,
		"start_x": 10.5, "start_z": 19.4, "start_yaw": -14.0,
		"target_route": [],
		"extra_guards": [[Vector2(3.5, 3.8), Vector2(6.6, 3.8), Vector2(6.6, -1.4), Vector2(3.5, -1.4)]],
	},
	{
		"id": "doctor", "chapter": 1, "code": "EXPEDIENTE 03", "title": "EL DOCTOR",
		"location": "greenhouse",
		"target": "EL DOCTOR DE CARTÓN", "target_name": "EL DOCTOR", "target_style": "doctor",
		"target_kind": "person",
		"objective": "ELIMINA AL DOCTOR",
		"escape": "ESCAPA A LA FURGONETA",
		"brief": "El Doctor examina el jardín este entre el invernadero y la piscina. Acábalo en sigilo y alcanza la furgoneta.",
		"intel": "Bata clara, gafas doradas y barba gris. Ronda en círculo por los parterres del este, lejos de la terraza.",
		"time": 360.0,
		"start_x": 10.5, "start_z": 19.4, "start_yaw": -22.0,
		"target_route": [Vector2(15.4, 1.8), Vector2(17.8, 1.8), Vector2(17.8, 3.4), Vector2(14.6, 3.4), Vector2(14.6, 6.2), Vector2(12.8, 6.2), Vector2(12.8, 1.8)],
		"extra_guards": [[Vector2(12.2, 1.2), Vector2(12.2, 7.0), Vector2(18.4, 7.0), Vector2(18.4, 1.2)]],
	},
	{
		"id": "capitan", "chapter": 1, "code": "EXPEDIENTE 04", "title": "EL CAPITÁN DEL MUELLE",
		"location": "harbor",
		"target": "EL CAPITÁN DE CARTÓN", "target_name": "EL CAPITÁN", "target_style": "captain",
		"target_kind": "person",
		"objective": "ELIMINA AL CAPITÁN",
		"escape": "ESCAPA A LA FURGONETA",
		"brief": "El Capitán supervisa el trasiego de contenedores en el puerto de cartón. Espera en los muelles del este y liquídalo antes de que zarpe.",
		"intel": "Abrigo azul marino, gorra blanca y barba espesa. Patrulla entre los contenedores del muelle este con dos guardias.",
		"time": 420.0,
		"start_x": -5.5, "start_z": 20.0, "start_yaw": -18.0,
		"target_route": [Vector2(16.8, 0.2), Vector2(19.2, 3.2), Vector2(16.4, 6.4), Vector2(12.4, 5.6), Vector2(12.4, 1.0)],
		"extra_guards": [
			[Vector2(14.0, -9.0), Vector2(19.0, -9.0), Vector2(19.0, -3.4), Vector2(14.0, -3.4)],
			[Vector2(9.5, 9.5), Vector2(15.5, 9.5), Vector2(15.5, 12.0), Vector2(9.5, 12.0)],
		],
	},
	{
		"id": "archivo", "chapter": 2, "code": "EXPEDIENTE 05", "title": "EL ARCHIVO",
		"location": "museum",
		"target": "ARCHIVO SECRETO", "target_name": "", "target_style": "",
		"target_kind": "object",
		"objective": "DESTRUYE EL ARCHIVO",
		"escape": "ESCAPA A LA FURGONETA",
		"brief": "El Museo de Cartón exhibe una valija con los nombres de toda la red. Incinérala de un disparo desde las sombras del jardín.",
		"intel": "La valija dorada descansa en el pedestal de la fuente, custodiada por guardias en la galería norte.",
		"time": 400.0,
		"start_x": 12.0, "start_z": 18.0, "start_yaw": 16.0,
		"target_route": [],
		"extra_guards": [
			[Vector2(-10.0, -13.0), Vector2(10.0, -13.0), Vector2(10.0, -9.5), Vector2(-10.0, -9.5)],
			[Vector2(-20.0, -6.0), Vector2(-20.0, 8.0), Vector2(-14.0, 8.0), Vector2(-14.0, -6.0)],
		],
	},
	{
		"id": "director", "chapter": 2, "code": "EXPEDIENTE 06", "title": "EL DIRECTOR",
		"location": "rooftop",
		"target": "EL DIRECTOR DE CARTÓN", "target_name": "EL DIRECTOR", "target_style": "director",
		"target_kind": "person",
		"objective": "ELIMINA AL DIRECTOR",
		"escape": "ESCAPA A LA FURGONETA",
		"brief": "Bajo la lluvia, el Director sale a inspeccionar la azotea del Archivo. Es la última pieza de la red. Un disparo y desaparece.",
		"intel": "Gabardina negra, sombrero de fieltro y paraguas. Ronda la terraza oeste con la guardia de élite.",
		"time": 420.0,
		"start_x": -9.0, "start_z": 19.5, "start_yaw": 8.0,
		"target_route": [Vector2(-16.0, 10.4), Vector2(-8.0, 10.4), Vector2(-8.0, 13.0), Vector2(-16.0, 13.0)],
		"extra_guards": [
			[Vector2(8.5, -6.0), Vector2(15.5, -6.0), Vector2(15.5, 1.0), Vector2(8.5, 1.0)],
			[Vector2(-3.0, 2.0), Vector2(4.0, 2.0), Vector2(4.0, 8.0), Vector2(-3.0, 8.0)],
			[Vector2(14.0, 8.0), Vector2(14.0, 15.0), Vector2(19.0, 15.0), Vector2(19.0, 8.0)],
		],
	},
]

# Cinemáticas de apertura: planos de cámara sobre el diorama + rótulos y diálogo.
const CUTSCENES := {
	0: [
		{"cam_a": Vector3(34, 22, 34), "cam_b": Vector3(24, 15, 26), "look_a": Vector3(0, 3, -12), "look_b": Vector3(0, 2, -8), "dur": 5.0,
			"title": "ACTO I", "sub": "EL IMPERIO DE CARTÓN", "speaker": "", "line": ""},
		{"cam_a": Vector3(-22, 9, 18), "cam_b": Vector3(-6, 4.2, 12), "look_a": Vector3(-6, 2, -12), "look_b": Vector3(0, 1.4, -6), "dur": 5.5,
			"title": "", "sub": "", "speaker": "COMANDANTE", "line": "El Barón de Cartón mueve los hilos del valle entero desde esa villa. Nadie ha entrado y salido con vida."},
		{"cam_a": Vector3(5.2, 1.9, -8.5), "cam_b": Vector3(3.2, 1.8, -9.8), "look_a": Vector3(0, 1.5, -14), "look_b": Vector3(-2.0, 1.4, -13.6), "dur": 4.6,
			"title": "", "sub": "", "speaker": "AGENTE", "line": "Esta noche cambia el juego. Un disparo limpio, sin ruido... y el valle respira."},
	],
	1: [
		{"cam_a": Vector3(26, 16, 24), "cam_b": Vector3(14, 8, 14), "look_a": Vector3(0, 2, -6), "look_b": Vector3(4.9, 1.2, 0.75), "dur": 5.0,
			"title": "ACTO I", "sub": "OPERACIÓN LUNA DE CARTÓN", "speaker": "", "line": ""},
		{"cam_a": Vector3(-8, 3.2, 9), "cam_b": Vector3(1.5, 2.4, 7), "look_a": Vector3(4.9, 1.3, 0.75), "look_b": Vector3(4.9, 1.3, 0.75), "dur": 5.2,
			"title": "", "sub": "", "speaker": "COMANDANTE", "line": "La valija del Barón está sobre el pedestal de la fuente. Contiene nombres, cuentas y pruebas."},
		{"cam_a": Vector3(9.5, 3.0, 11.5), "cam_b": Vector3(7.5, 2.3, 10), "look_a": Vector3(4.9, 1.4, 0.75), "look_b": Vector3(4.9, 1.2, 0.75), "dur": 4.4,
			"title": "", "sub": "", "speaker": "AGENTE", "line": "Un tiro a la cerradura y el imperio se deshace. Pero primero, los guardias deben mirar hacia otro lado."},
	],
	2: [
		{"cam_a": Vector3(-30, 18, 28), "cam_b": Vector3(-18, 11, 20), "look_a": Vector3(10, 2, -4), "look_b": Vector3(15, 1.5, 2), "dur": 5.0,
			"title": "ACTO II", "sub": "SECRETOS EN EL PUERTO", "speaker": "", "line": ""},
		{"cam_a": Vector3(24, 8, 16), "cam_b": Vector3(19, 4, 12), "look_a": Vector3(15, 1.6, 3), "look_b": Vector3(16, 1.5, 4), "dur": 5.2,
			"title": "", "sub": "", "speaker": "COMANDANTE", "line": "El Doctor lleva meses experimentando con cartón vivo en el invernadero real. Su receta está a punto de completarse."},
		{"cam_a": Vector3(11.5, 2.4, 9.5), "cam_b": Vector3(10, 2.0, 8), "look_a": Vector3(16, 1.6, 4), "look_b": Vector3(15.4, 1.6, 3.6), "dur": 4.4,
			"title": "", "sub": "", "speaker": "AGENTE", "line": "Que termine su último experimento. El siguiente será el mío."},
	],
	3: [
		{"cam_a": Vector3(34, 18, 30), "cam_b": Vector3(20, 11, 22), "look_a": Vector3(12, 2, 2), "look_b": Vector3(16, 1.5, 4), "dur": 5.0,
			"title": "ACTO II", "sub": "EL CAPITÁN DEL MUELLE", "speaker": "", "line": ""},
		{"cam_a": Vector3(4, 7, 16), "cam_b": Vector3(10, 4.5, 12), "look_a": Vector3(16, 1.5, 3), "look_b": Vector3(16, 1.5, 3), "dur": 5.2,
			"title": "", "sub": "", "speaker": "COMANDANTE", "line": "El Capitán mueve los cargamentos del Doctor por el puerto. Si zarpa, la pista se enfría para siempre."},
		{"cam_a": Vector3(12.5, 2.6, 9), "cam_b": Vector3(11.2, 2.1, 7.6), "look_a": Vector3(16.8, 1.6, 3.2), "look_b": Vector3(15.8, 1.6, 2.6), "dur": 4.4,
			"title": "", "sub": "", "speaker": "AGENTE", "line": "El muelle está lleno de contenedores... y de sombras donde esperar."},
	],
	4: [
		{"cam_a": Vector3(-30, 18, 28), "cam_b": Vector3(-16, 11, 20), "look_a": Vector3(0, 2, -4), "look_b": Vector3(4.9, 1.3, 0.75), "dur": 5.0,
			"title": "ACTO III", "sub": "EL ARCHIVO", "speaker": "", "line": ""},
		{"cam_a": Vector3(-4, 4.0, 11), "cam_b": Vector3(2, 2.8, 8), "look_a": Vector3(4.9, 1.4, 0.75), "look_b": Vector3(4.9, 1.3, 0.75), "dur": 5.2,
			"title": "", "sub": "", "speaker": "COMANDANTE", "line": "El Museo de Cartón guarda el archivo completo de la red. Ahí están todos los nombres."},
		{"cam_a": Vector3(8.6, 2.6, 10.2), "cam_b": Vector3(7.2, 2.2, 9.4), "look_a": Vector3(4.9, 1.4, 0.75), "look_b": Vector3(4.9, 1.3, 0.75), "dur": 4.4,
			"title": "", "sub": "", "speaker": "AGENTE", "line": "Un archivo menos en el mundo. Y un Director que ya no podrá esconderse."},
	],
	5: [
		{"cam_a": Vector3(32, 20, 32), "cam_b": Vector3(20, 13, 24), "look_a": Vector3(-8, 2, 4), "look_b": Vector3(-12, 1.6, 10), "dur": 5.0,
			"title": "ACTO III", "sub": "EL DIRECTOR", "speaker": "", "line": ""},
		{"cam_a": Vector3(-20, 8, 20), "cam_b": Vector3(-14, 4.6, 17), "look_a": Vector3(-12, 1.6, 11), "look_b": Vector3(-12, 1.5, 12), "dur": 5.2,
			"title": "", "sub": "", "speaker": "COMANDANTE", "line": "El Director sale a la azotea bajo la lluvia. Es el último nombre del archivo. Después de él, silencio."},
		{"cam_a": Vector3(-8.5, 2.3, 15.2), "cam_b": Vector3(-9.6, 2.0, 14), "look_a": Vector3(-12, 1.6, 12), "look_b": Vector3(-13, 1.6, 11), "dur": 4.4,
			"title": "", "sub": "", "speaker": "AGENTE", "line": "La red entera se apoya en un cartón muy fino. Voy a cortarlo."},
	],
}

const RANK_POINTS := {"ASESINO SILENCIOSO": 3, "PROFESIONAL": 2, "BRUTO": 1, "MISIÓN FALLIDA": 0}


static func location_of(mission_idx: int) -> Dictionary:
	var m: Dictionary = MISSIONS[clampi(mission_idx, 0, MISSIONS.size() - 1)]
	return LOCATIONS.get(str(m.location), LOCATIONS["villa_day"])


static func chapter_of(mission_idx: int) -> Dictionary:
	var m: Dictionary = MISSIONS[clampi(mission_idx, 0, MISSIONS.size() - 1)]
	return CHAPTERS[clampi(int(m.chapter), 0, CHAPTERS.size() - 1)]


static func mission_by_id(mid: String) -> int:
	for i in MISSIONS.size():
		if str(MISSIONS[i].id) == mid:
			return i
	return 0


static func missions_in_chapter(ch: int) -> Array:
	var out: Array = []
	for i in MISSIONS.size():
		if int(MISSIONS[i].chapter) == ch:
			out.append(i)
	return out
