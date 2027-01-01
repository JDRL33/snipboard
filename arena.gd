extends Node3D
## Escenario 3D del modo 1 jugador: plaza de carton con puesto de tiro en
## primera persona, coberturas, bots que asoman y disparan, y efectos.
## La camara vive aqui; game.gd controla su orientacion (yaw/pitch) y el FOV.

signal bot_eliminated(points: int, headshot: bool)
signal bot_fired(hit: bool, origin: Vector3)

const ArtScript = preload("res://art.gd")

const CAM_POS := Vector3(0.0, 2.05, 9.0)
const FOV_NORMAL := 52.0
const FOV_SCOPE := 15.0
const BOT_SCALE := 1.12
const BOT_HIDE_Y := -1.85

const ST_OFF := 0
const ST_RISING := 1
const ST_UP := 2
const ST_HIT := 3
const ST_HIDING := 4

const SPOTS := [
	{"pos": Vector3(-8.6, 0.0, -3.6), "cover": 1.02, "kind": "barrels"},
	{"pos": Vector3(-5.6, 0.0, -6.2), "cover": 1.00, "kind": "crate"},
	{"pos": Vector3(-3.0, 0.0, -2.4), "cover": 1.06, "kind": "crate"},
	{"pos": Vector3(0.2, 0.0, -5.6), "cover": 1.00, "kind": "barrels"},
	{"pos": Vector3(2.8, 0.0, -2.6), "cover": 1.06, "kind": "crate"},
	{"pos": Vector3(5.7, 0.0, -6.0), "cover": 1.00, "kind": "crate"},
	{"pos": Vector3(8.7, 0.0, -3.4), "cover": 1.02, "kind": "barrels"},
]

const OLIVE_FAR := Color("b3c08c")
const OLIVE_MID := Color("8fa965")

var art: Node
var cam: Camera3D
var rng := RandomNumberGenerator.new()

# Ajustes de dificultad (game.gd los modifica durante la partida)
var bots_enabled := false
var qa_freeze := false
var max_active := 2
var spawn_delay := 0.95
var up_duration := 3.3
var bot_hit_chance := 0.28
var bot_first_shot := 1.55

var _t := 0.0
var _spawn_cd := 0.7
var _bots: Array = []
var _fx: Array = []
var _clouds: Array = []
var _rotor: Node3D
var _vm: Node3D
var _vm_rest := Vector3.ZERO
var _vm_flash: Node3D
var _vm_flash_t := -1.0
var _recoil := 0.0
var _bunting_nodes: Array = []


func _ready() -> void:
	rng.seed = 20260101
	art = ArtScript.new()
	_build_environment()
	_build_sky()
	_build_backdrop()
	_build_bunting()
	_build_covers()
	_build_props()
	_build_parapet()
	_build_camera()
	_build_viewmodel()
	reset_round()


func _process(delta: float) -> void:
	if qa_freeze:
		# En QA la animacion ambiental sigue, pero los bots quedan congelados
		_update_ambient(delta)
		_update_fx(delta)
		return
	_t += delta
	_update_ambient(delta)
	_update_bots(delta)
	_update_fx(delta)


# ================================================================== API publica
func reset_round() -> void:
	for b in _bots:
		(b.node as Node3D).queue_free()
	_bots.clear()
	for f in _fx:
		(f.node as Node).queue_free()
	_fx.clear()
	_spawn_cd = 0.65
	_t = 0.0
	bots_enabled = true
	qa_freeze = false
	max_active = 2
	spawn_delay = 0.95
	up_duration = 3.3
	bot_hit_chance = 0.28
	bot_first_shot = 1.55
	if cam:
		cam.fov = FOV_NORMAL


func set_zoom(amount: float) -> void:
	if cam:
		cam.fov = lerpf(FOV_NORMAL, FOV_SCOPE, clampf(amount, 0.0, 1.0))


func set_viewmodel_visible(on: bool) -> void:
	if _vm:
		_vm.visible = on


func active_bot() -> Dictionary:
	for b in _bots:
		if int(b.state) == ST_UP:
			return b
	return {}


func active_bot_count() -> int:
	var n := 0
	for b in _bots:
		if int(b.state) == ST_UP or int(b.state) == ST_RISING:
			n += 1
	return n


func player_fire() -> Dictionary:
	# Dispara desde el centro de la vista (rayo de la camara) contra los bots.
	_recoil = 1.0
	if _vm_flash:
		_vm_flash.visible = true
		_vm_flash_t = 0.0
		_vm_flash.rotation.z = rng.randf_range(0.0, TAU)
	var o: Vector3 = cam.global_position
	var d: Vector3 = -cam.global_transform.basis.z
	var best: Dictionary = {}
	var best_along := 100000.0
	for b in _bots:
		var st: int = int(b.state)
		if st != ST_UP and st != ST_RISING:
			continue
		var node: Node3D = b.node
		var s: float = float(b.scale)
		var by: float = node.position.y
		if by < -1.25:
			continue
		var cover: float = float(b.cover)
		var bx: float = node.position.x
		var bz: float = node.position.z
		# Cabeza (solo si asoma por encima de la cobertura)
		var head_y: float = by + 1.67 * s
		if head_y > cover + 0.06:
			var hp := Vector3(bx, head_y, bz)
			var to_h: Vector3 = hp - o
			var along_h: float = to_h.dot(d)
			if along_h > 0.5 and along_h < best_along:
				var perp_h: float = (to_h - d * along_h).length()
				if perp_h <= 0.38 * s:
					best = {"bot": b, "head": true, "pos": hp}
					best_along = along_h
		# Cuerpo visible por encima de la cobertura
		var y0: float = maxf(cover + 0.08, by + 0.35 * s)
		var y1: float = by + 1.40 * s
		if y1 > y0:
			for i in 5:
				var yy: float = lerpf(y0, y1, float(i) / 4.0)
				var p := Vector3(bx, yy, bz)
				var to_p: Vector3 = p - o
				var along: float = to_p.dot(d)
				if along > 0.5 and along < best_along:
					var perp: float = (to_p - d * along).length()
					if perp <= 0.47 * s:
						best = {"bot": b, "head": false, "pos": p}
						best_along = along
	if best.is_empty():
		return {"hit": false, "headshot": false, "points": 0, "pos": Vector3.ZERO}
	var bot: Dictionary = best.bot
	var head: bool = bool(best.head)
	var pts: int = 150 if head else 100
	_kill_bot(bot, head)
	return {"hit": true, "headshot": head, "points": pts, "pos": best.pos}


# ================================================================== QA
func qa_spawn(indices: Array, variant: int = -1) -> void:
	qa_freeze = true
	for idx in indices:
		var b := spawn_bot(int(idx), variant, true)
		if not b.is_empty():
			b.state = ST_UP
			b.timer = 999.0


func qa_set_bot_up(index: int, variant: int = 0) -> Dictionary:
	qa_freeze = true
	var b := spawn_bot(index, variant, true)
	b.state = ST_UP
	b.timer = 999.0
	return b


# ================================================================== Construccion
func _build_environment() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("f6d9ac")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(1.0, 0.96, 0.9)
	env.ambient_light_energy = 0.78
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42.0, -34.0, 0.0)
	sun.light_color = Color(1.0, 0.95, 0.86)
	sun.light_energy = 0.5
	sun.shadow_enabled = false
	add_child(sun)

	# Suelo de carton verde
	art.box(Vector3(76, 0.2, 50), art.board(Color("8fa65c"), {"tex": "board", "uv": 9.0, "outline": 0.0}), Vector3(0, -0.1, -9.0), Vector3.ZERO, self, "Ground")


func _build_sky() -> void:
	var sky: MeshInstance3D = art.quad(Vector2(96, 42), art.textured_unshaded(art.tex("sky")), Vector3(0, 8.0, -26.0), Vector3.ZERO, self, "Sky")
	sky.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Sol por capas
	var sx := 10.5
	var sy := 8.2
	art.cutout(art.circle_points(3.4, Vector2.ZERO, 48), 0.05, Color("fbe0ae"), Vector3(sx, sy, -25.0), Vector3.ZERO, self, 0.0, {"tex": "paper"})
	art.cutout(art.circle_points(2.45, Vector2.ZERO, 44), 0.06, Color("f7bd4f"), Vector3(sx, sy, -24.8), Vector3.ZERO, self, 0.0, {"tex": "paper"})
	art.cutout(art.circle_points(1.8, Vector2.ZERO, 40), 0.06, Color("ffe29a"), Vector3(sx, sy, -24.6), Vector3.ZERO, self, 0.0, {"tex": "paper"})

	var data := [
		[Vector3(-7.5, 10.6, -23.0), 3.6, Color("fff1da"), 0.55, 0.07, 0.0],
		[Vector3(1.2, 13.2, -22.0), 4.2, Color("ffe9cc"), 0.6, 0.055, 1.7],
		[Vector3(-16.5, 8.4, -21.0), 3.2, Color("fff1da"), 0.5, 0.08, 3.1],
		[Vector3(19.5, 9.2, -22.5), 3.8, Color("ffe9cc"), 0.6, 0.06, 4.4],
		[Vector3(6.8, 15.5, -23.5), 2.8, Color("fff1da"), 0.45, 0.09, 5.2],
	]
	for d in data:
		var p: Vector3 = d[0]
		var c: Node3D = art.make_cloud(float(d[1]), d[2] as Color)
		c.position = p
		add_child(c)
		_clouds.append({"node": c, "x": p.x, "y": p.y, "amp": float(d[3]), "speed": float(d[4]), "phase": float(d[5])})


func _ridge_y(z: float, base_y: float, peaks: Array, x: float) -> float:
	var y: float = base_y
	for pk in peaks:
		var d: float = absf(x - float(pk[0])) / float(pk[2])
		if d < 1.0:
			y = maxf(y, base_y + float(pk[1]) * pow(cos(d * PI * 0.5), 0.9))
	return y


func _build_hill(z: float, tint: Color, base_y: float, peaks: Array, width: float, depth: float, edge: float) -> void:
	var half_w: float = width * 0.5
	var samples := 120
	var pts := PackedVector2Array()
	for i in samples + 1:
		var x: float = lerpf(-half_w, half_w, float(i) / float(samples))
		pts.append(Vector2(x, _ridge_y(z, base_y, peaks, x)))
	pts.append(Vector2(half_w, -1.0))
	pts.append(Vector2(-half_w, -1.0))
	art.cutout(pts, depth, tint, Vector3(0, 0, z), Vector3.ZERO, self, edge, {"tex": "board", "uv": 0.85})


func _build_backdrop() -> void:
	# Colinas lejanas
	var far_peaks := [[-24.0, 6.2, 10.0], [-11.0, 4.8, 8.0], [1.0, 3.6, 7.0], [12.5, 5.4, 8.5], [25.0, 6.4, 10.0]]
	_build_hill(-15.0, OLIVE_FAR, 0.6, far_peaks, 90.0, 0.2, 0.07)
	# Colinas medias
	var mid_peaks := [[-20.0, 5.6, 8.5], [-9.0, 4.2, 6.5], [2.5, 3.2, 6.0], [11.5, 4.4, 6.5], [22.0, 5.8, 8.0]]
	_build_hill(-11.0, OLIVE_MID, 0.2, mid_peaks, 70.0, 0.22, 0.075)

	# Pinos detras de las casas
	var pines_back := [
		[-15.5, -10.2, 5.2, Color("6e8a55")], [-13.2, -9.8, 4.4, Color("7d9660")],
		[-9.6, -10.0, 5.0, Color("6e8a55")], [-6.4, -9.9, 4.2, Color("7d9660")],
		[0.4, -10.1, 4.6, Color("6e8a55")], [6.4, -10.0, 4.8, Color("7d9660")],
		[9.6, -9.8, 4.2, Color("6e8a55")], [13.4, -10.1, 5.0, Color("7d9660")],
		[15.8, -9.9, 5.4, Color("6e8a55")],
	]
	for p in pines_back:
		var pine: Node3D = art.make_pine(float(p[2]), p[3] as Color)
		pine.position = Vector3(float(p[0]), 0.0, float(p[1]))
		add_child(pine)

	# Molino de viento detras, a la izquierda
	var wm: Node3D = art.make_windmill(5.6)
	wm.position = Vector3(-12.4, -0.2, -9.9)
	add_child(wm)
	_rotor = wm.get_node("Rotor")

	# Casas de carton del pueblo
	var houses := [
		# x, ancho, alto, pared, tejado, alto_tejado, estilo
		[-12.4, 2.7, 2.7, art.KRAFT_DARK, art.RED, 1.0, 0],
		[-9.6, 2.6, 3.5, art.CREAM, art.TEAL, 1.15, 1],
		[-6.6, 3.0, 2.9, art.KRAFT, art.MUSTARD, 0.95, 2],
		[-3.5, 2.9, 3.8, art.PAPER, art.RED, 1.2, 0],
		[-0.4, 3.0, 2.8, art.KRAFT_LIGHT, art.TEAL, 1.0, 1],
		[2.8, 3.1, 3.3, art.KRAFT, art.RED, 1.05, 2],
		[6.0, 2.7, 2.8, art.CREAM, art.MUSTARD, 1.1, 0],
		[9.0, 3.0, 3.5, art.KRAFT_DARK, art.TEAL, 1.15, 1],
		[12.3, 2.7, 2.6, art.KRAFT, art.RED, 0.95, 2],
	]
	for i in houses.size():
		var h: Array = houses[i]
		_house(float(h[0]), float(h[1]), float(h[2]), h[3] as Color, h[4] as Color, float(h[5]), int(h[6]), i)
	# Torre del reloj en la casa central izquierda
	_clock(-3.5, 5.0, -8.32)

	# Cerca de estacas a los lados
	_picket_fence(-15.0, -10.2, -6.9, 1.15)
	_picket_fence(10.2, 15.0, -6.9, 1.15)

	# Pinos en los laterales, ya dentro de la plaza
	for p in [[-12.2, -4.4, 3.2, "5f7d43"], [-11.2, -1.4, 2.5, "6b8b4b"], [11.6, -4.8, 3.4, "5f7d43"], [12.4, -1.2, 2.4, "6b8b4b"]]:
		var pine: Node3D = art.make_pine(float(p[2]), Color(str(p[3])))
		pine.position = Vector3(float(p[0]), 0.0, float(p[1]))
		add_child(pine)


func _house(x: float, w: float, h: float, wall: Color, roof: Color, roof_h: float, style: int, idx: int) -> void:
	var z := -8.8
	var body: PackedVector2Array = art.rounded_rect_points(x - w * 0.5, 0.0, x + w * 0.5, h, 0.07, 2)
	art.cutout(body, 0.3, wall, Vector3(0, 0, z), Vector3.ZERO, self, 0.065, {"tex": "board", "uv": 0.8})
	# Tejado triangular desalineado a proposito
	var peak_x: float = x + (0.45 if style == 1 else (-0.4 if style == 2 else 0.0))
	var roof_pts := PackedVector2Array([
		Vector2(x - w * 0.5 - 0.28, h - 0.06),
		Vector2(x + w * 0.5 + 0.28, h - 0.06),
		Vector2(peak_x, h + roof_h),
	])
	art.cutout(roof_pts, 0.34, roof, Vector3(0, 0, z + 0.05), Vector3.ZERO, self, 0.07, {"tex": "paper"})
	# Chimenea
	if idx % 3 == 1:
		art.cutout(art.rect_points(x + w * 0.22, h + roof_h * 0.35, x + w * 0.22 + 0.32, h + roof_h * 0.35 + 0.62), 0.28, art.KRAFT_DEEP, Vector3(0, 0, z - 0.05), Vector3.ZERO, self, 0.045)
		art.cutout(art.rect_points(x + w * 0.22 - 0.05, h + roof_h * 0.35 + 0.62, x + w * 0.22 + 0.37, h + roof_h * 0.35 + 0.74), 0.34, art.KRAFT_LIGHT, Vector3(0, 0, z - 0.04), Vector3.ZERO, self, 0.04)
	# Ventanas
	var cols: int = 2 if w >= 2.8 else 1
	var lit: bool = idx % 2 == 0
	for r in 2:
		for c in cols:
			var wy: float = h * (0.44 if r == 0 else 0.70)
			if wy > h - 0.55:
				continue
			var wx: float = x + (float(c) - float(cols - 1) * 0.5) * (w * 0.52)
			if r == 0 and c == 0:
				continue
			_window(wx, wy, z + 0.14, lit)
	# Puerta
	var dx: float = x - w * 0.18
	art.cutout(art.rounded_rect_points(dx - 0.27, 0.0, dx + 0.27, 0.92, 0.12, 3), 0.06, art.KRAFT_DEEP, Vector3(0, 0, z + 0.15), Vector3.ZERO, self, 0.04, {"tex": "paper"})
	art.cutout(art.circle_points(0.045, Vector2(dx + 0.15, 0.48), 10), 0.04, art.MUSTARD, Vector3(0, 0, z + 0.19), Vector3.ZERO, self, 0.018, {"tex": "paper"})
	# Toldo sobre la puerta
	art.cutout(PackedVector2Array([Vector2(dx - 0.42, 1.10), Vector2(dx + 0.42, 1.10), Vector2(dx + 0.34, 0.92), Vector2(dx - 0.34, 0.92)]), 0.05, roof, Vector3(0, 0, z + 0.16), Vector3.ZERO, self, 0.035, {"tex": "paper"})


func _window(wx: float, wy: float, z: float, lit: bool) -> void:
	var ww := 0.46
	var wh := 0.58
	art.cutout(art.rounded_rect_points(wx - ww * 0.5, wy - wh * 0.5, wx + ww * 0.5, wy + wh * 0.5, 0.05, 2), 0.05, art.INK, Vector3(0, 0, z), Vector3.ZERO, self, 0.025)
	var pane: Color = Color("ffd979") if lit else Color("9fc3c0")
	art.cutout(art.rect_points(wx - ww * 0.36, wy - wh * 0.36, wx + ww * 0.36, wy + wh * 0.36), 0.04, pane, Vector3(0, 0, z + 0.035), Vector3.ZERO, self, 0.0, {"tex": "paper"})
	art.cutout(art.rect_points(wx - 0.025, wy - wh * 0.36, wx + 0.025, wy + wh * 0.36), 0.04, art.INK, Vector3(0, 0, z + 0.06), Vector3.ZERO, self, 0.0)
	art.cutout(art.rect_points(wx - ww * 0.36, wy - 0.025, wx + ww * 0.36, wy + 0.025), 0.04, art.INK, Vector3(0, 0, z + 0.065), Vector3.ZERO, self, 0.0)
	# Alfefizar
	art.cutout(art.rect_points(wx - ww * 0.5 - 0.07, wy - wh * 0.5 - 0.09, wx + ww * 0.5 + 0.07, wy - wh * 0.5 - 0.015), 0.07, art.KRAFT_LIGHT, Vector3(0, 0, z + 0.03), Vector3.ZERO, self, 0.025, {"tex": "paper"})


func _clock(x: float, y: float, z: float) -> void:
	art.cutout(art.circle_points(0.62, Vector2(x, y), 30), 0.12, art.INK, Vector3(0, 0, z), Vector3.ZERO, self, 0.04)
	art.cutout(art.circle_points(0.53, Vector2(x, y), 30), 0.06, art.CREAM, Vector3(0, 0, z + 0.06), Vector3.ZERO, self, 0.0, {"tex": "paper"})
	art.cutout(art.rect_points(x - 0.035, y, x + 0.035, y + 0.38), 0.04, art.INK, Vector3(0, 0, z + 0.10), Vector3.ZERO, self, 0.0)
	art.cutout(art.rotated_rect_points(Vector2(x + 0.16, y - 0.03), 0.36, 0.07, -12.0), 0.04, art.INK, Vector3(0, 0, z + 0.115), Vector3.ZERO, self, 0.0)
	art.cutout(art.circle_points(0.075, Vector2(x, y), 12), 0.04, art.RED, Vector3(0, 0, z + 0.14), Vector3.ZERO, self, 0.0, {"tex": "paper"})


func _picket_fence(x0: float, x1: float, z: float, h: float) -> void:
	# Cerca de estacas: un solo recorte con dientes
	var pts := PackedVector2Array()
	pts.append(Vector2(x0, 0.0))
	pts.append(Vector2(x0, h - 0.16))
	var count := 14
	for i in count:
		var a: float = lerpf(x0, x1, float(i) / float(count))
		var b: float = lerpf(x0, x1, float(i + 0.78) / float(count))
		pts.append(Vector2(a, h - 0.16))
		pts.append(Vector2((a + b) * 0.5, h))
		pts.append(Vector2(b, h - 0.16))
	pts.append(Vector2(x1, 0.0))
	art.cutout(pts, 0.16, art.KRAFT_LIGHT, Vector3(0, 0, z), Vector3.ZERO, self, 0.045, {"tex": "board", "uv": 0.7})
	# Largueros
	art.cutout(art.rect_points(x0 - 0.08, 0.34, x1 + 0.08, 0.47), 0.2, art.KRAFT_DARK, Vector3(0, 0, z + 0.03), Vector3.ZERO, self, 0.035)
	art.cutout(art.rect_points(x0 - 0.08, 0.76, x1 + 0.08, 0.88), 0.2, art.KRAFT_DARK, Vector3(0, 0, z + 0.03), Vector3.ZERO, self, 0.035)


func _rope_polygon(pts: Array, half_w: float) -> PackedVector2Array:
	var top: Array = []
	var bot: Array = []
	for i in pts.size():
		var p: Vector2 = pts[i]
		var a: Vector2 = pts[max(i - 1, 0)]
		var b: Vector2 = pts[min(i + 1, pts.size() - 1)]
		var n: Vector2 = (b - a).normalized().orthogonal()
		top.append(p + n * half_w)
		bot.append(p - n * half_w)
	var poly := PackedVector2Array()
	for p in top:
		poly.append(p)
	for i in range(bot.size() - 1, -1, -1):
		poly.append(bot[i])
	return poly


func _bunting_line(x0: float, y0: float, x1: float, y1: float, z: float, sag: float, count: int, seed_i: int) -> void:
	var line_pts: Array = []
	var n := 40
	for i in n + 1:
		var t: float = float(i) / float(n)
		line_pts.append(Vector2(lerpf(x0, x1, t), lerpf(y0, y1, t) - 4.0 * sag * t * (1.0 - t)))
	art.cutout(_rope_polygon(line_pts, 0.04), 0.06, art.KRAFT_DEEP, Vector3(0, 0, z), Vector3.ZERO, self, 0.0, {"tex": "paper"})
	var colors: Array = [art.RED, art.CREAM, art.TEAL, art.MUSTARD]
	var rng_f := RandomNumberGenerator.new()
	rng_f.seed = 100 + seed_i
	for i in count:
		var t: float = (float(i) + 0.5) / float(count)
		var p := Vector2(lerpf(x0, x1, t), lerpf(y0, y1, t) - 4.0 * sag * t * (1.0 - t))
		var col: Color = colors[(i + seed_i) % colors.size()]
		var tri := PackedVector2Array([p + Vector2(-0.22, -0.01), p + Vector2(0.22, -0.01), p + Vector2(0.0, -0.52)])
		var flag: MeshInstance3D = art.cutout(tri, 0.04, col, Vector3(0, 0, z + 0.06), Vector3.ZERO, self, 0.04, {"tex": "paper"})
		_bunting_nodes.append({"node": flag, "phase": rng_f.randf_range(0.0, TAU), "z": z + 0.06})


func _build_bunting() -> void:
	# Postes altos a los lados
	for px in [-10.9, 10.9]:
		art.cutout(art.rounded_rect_points(px - 0.11, 0.0, px + 0.11, 5.4, 0.05, 3), 0.18, art.KRAFT_DARK, Vector3(0, 0, -4.6), Vector3.ZERO, self, 0.05)
		art.cutout(art.circle_points(0.2, Vector2(px, 5.46), 16), 0.2, art.MUSTARD, Vector3(0, 0, -4.6 + 0.02), Vector3.ZERO, self, 0.045, {"tex": "paper"})
	_bunting_line(-10.9, 5.25, 10.9, 5.25, -4.6, 0.75, 17, 0)
	_bunting_line(-10.9, 4.85, -4.6, 5.05, -7.6, 0.45, 7, 1)
	_bunting_line(4.6, 5.05, 10.9, 4.85, -7.6, 0.45, 7, 2)


func _build_covers() -> void:
	for i in SPOTS.size():
		var sp: Dictionary = SPOTS[i]
		var p: Vector3 = sp.pos
		var cover: float = float(sp.cover)
		var cz: float = p.z + 0.95
		var kind: String = str(sp.kind)
		if kind == "crate":
			var label: String = "SNIP" if i == 4 else ("FRÁGIL" if i == 2 else "")
			art.add_crate(self, Vector3(p.x, 0.0, cz), Vector3(2.05, cover, 0.95), art.KRAFT if i % 2 == 0 else art.KRAFT_LIGHT, label, 0.0)
			# Caja pequena decorativa al lado
			art.add_crate(self, Vector3(p.x + (1.32 if i % 2 == 0 else -1.32), 0.0, cz + 0.12), Vector3(0.72, 0.62, 0.62), art.KRAFT_DARK, "", 8.0 if i % 2 == 0 else -7.0)
			art.make_can_decor(self, Vector3(p.x + 0.78, cover + 0.0, cz + 0.05), art.RED)
		else:
			for bx in [-0.52, 0.52]:
				var bx0: float = p.x + bx
				var mat: ShaderMaterial = art.board(art.KRAFT_DARK if bx < 0.0 else art.KRAFT, {"tex": "board", "uv": 1.4})
				art.cyl(0.52, cover, mat, Vector3(bx0, cover * 0.5, cz), Vector3.ZERO, self, "Barrel")
				for hy in [0.24, 0.76]:
					art.cyl(0.535, 0.07, art.board(art.KRAFT_DEEP, {"outline": 0.0, "tex": "paper"}), Vector3(bx0, cover * hy, cz), Vector3.ZERO, self)
				art.cyl(0.38, 0.03, art.board(art.KRAFT_LIGHT, {"outline": 0.0, "tex": "paper"}), Vector3(bx0, cover + 0.015, cz), Vector3.ZERO, self)
			art.make_can_decor(self, Vector3(p.x - 1.08, 0.0, cz + 0.25), art.TEAL)
		# Sombra de contacto
		art.blob_shadow(self, Vector3(p.x, 0.015, cz), 3.0, 1.9, 0.42)


func _build_props() -> void:
	# Algunas cajas y latas sueltas para ambientar
	art.add_crate(self, Vector3(-1.15, 0.0, 0.4), Vector3(0.9, 0.78, 0.8), art.KRAFT_LIGHT, "", 14.0)
	art.add_crate(self, Vector3(0.1, 0.0, 1.7), Vector3(0.7, 0.55, 0.7), art.KRAFT_DARK, "", -10.0)
	art.make_can_decor(self, Vector3(-1.15, 0.78, 0.4), art.MUSTARD)
	art.make_can_decor(self, Vector3(6.9, 0.0, -0.4), art.RED)
	art.make_can_decor(self, Vector3(7.15, 0.0, -0.55), art.TEAL)
	art.make_can_decor(self, Vector3(-7.0, 0.0, -0.8), art.MUSTARD)
	# Cartel de "CAMPO DE TIRO" en el lateral izquierdo
	var sign := Node3D.new()
	sign.position = Vector3(-7.35, 0.0, 2.2)
	add_child(sign)
	art.cutout(art.rect_points(-0.07, 0.0, 0.07, 2.0), 0.12, art.KRAFT_DEEP, Vector3.ZERO, Vector3.ZERO, sign, 0.04)
	art.cutout(art.rounded_rect_points(-1.15, 1.5, 1.15, 2.35, 0.08, 3), 0.12, art.KRAFT_LIGHT, Vector3(0, 0, 0.04), Vector3.ZERO, sign, 0.05, {"tex": "paper"})
	art.stamp(sign, "CAMPO DE TIRO", Vector3(0.0, 1.93, 0.12), 0.2, art.INK)
	# Cactus de carton? Mejor: barriles sueltos al fondo
	for bx in [-6.9, 6.3]:
		art.cyl(0.46, 0.92, art.board(art.KRAFT_DARK, {"tex": "board", "uv": 1.4}), Vector3(bx, 0.46, -7.3), Vector3.ZERO, self)
		art.cyl(0.475, 0.07, art.board(art.KRAFT_DEEP, {"outline": 0.0, "tex": "paper"}), Vector3(bx, 0.7, -7.3), Vector3.ZERO, self)
		art.cyl(0.475, 0.07, art.board(art.KRAFT_DEEP, {"outline": 0.0, "tex": "paper"}), Vector3(bx, 0.24, -7.3), Vector3.ZERO, self)


func _build_parapet() -> void:
	# Pretil bajo del puesto de tiro: queda por debajo del encuadre y solo
	# asoma cuando el jugador inclina la vista hacia abajo.
	var z := 7.95
	var bottom := -0.2
	var panels := [
		[-2.4, -0.72, 1.50, art.KRAFT],
		[-0.86, 0.86, 1.46, art.KRAFT_LIGHT],
		[0.72, 2.4, 1.50, art.KRAFT_DARK],
	]
	for p in panels:
		var c: Color = p[3]
		# Sin contorno ink: a esta distancia su canto superior taparia el pretil
		art.cutout(art.rounded_rect_points(float(p[0]), bottom, float(p[1]), float(p[2]), 0.07, 3), 0.24, c, Vector3(0, 0, z), Vector3.ZERO, self, 0.0, {"tex": "board", "uv": 0.8})
	# Cinta adhesiva en las juntas y un par de marcas
	for tx in [-0.79, 0.79]:
		art.cutout(art.rect_points(tx - 0.17, 1.18, tx + 0.17, 1.42), 0.05, Color("f7e7c4"), Vector3(0, 0, z + 0.13), Vector3.ZERO, self, 0.028, {"tex": "paper", "uv": 1.0})
	art.cutout(art.rounded_rect_points(-2.05, 1.10, -1.55, 1.28, 0.03, 2), 0.05, art.KRAFT_DEEP, Vector3(0, 0, z + 0.13), Vector3.ZERO, self, 0.02)
	art.cutout(rt_claws(-1.98, 1.12, -1.82, 1.26), 0.04, art.INK, Vector3(0, 0, z + 0.155), Vector3.ZERO, self, 0.0)
	art.cutout(rt_claws(-1.78, 1.12, -1.62, 1.26), 0.04, art.INK, Vector3(0, 0, z + 0.155), Vector3.ZERO, self, 0.0)


func rt_claws(x0: float, y0: float, x1: float, y1: float) -> PackedVector2Array:
	# Marca de "dos rayas" inclinadas
	return PackedVector2Array([Vector2(x0, y0), Vector2(x0 + 0.05, y0), Vector2(x1 + 0.05, y1), Vector2(x1, y1)])


func _build_camera() -> void:
	cam = Camera3D.new()
	cam.name = "PlayerCamera"
	cam.position = CAM_POS
	cam.rotation_degrees = Vector3(-4.0, 0.0, 0.0)
	cam.fov = FOV_NORMAL
	cam.near = 0.05
	cam.far = 120.0
	add_child(cam)
	cam.make_current()


func _build_viewmodel() -> void:
	# Rifle de carton en primera persona: reutiliza el rifle del franco (el
	# mismo diseno aprobado), girado para apuntar hacia la izquierda y
	# colocado en la esquina inferior derecha, como un recorte de papel.
	_vm = Node3D.new()
	_vm.name = "ViewModel"
	_vm.position = Vector3(0.50, -0.49, -1.15)
	_vm.rotation_degrees.z = -11.0
	_vm.scale = Vector3.ONE * 0.30
	cam.add_child(_vm)
	_vm_rest = _vm.position
	var sniper: Node3D = art.make_sniper()
	var rifle: Node3D = sniper.get_node("Rifle")
	sniper.remove_child(rifle)
	sniper.free()
	rifle.name = "RifleCutout"
	rifle.position = Vector3.ZERO
	rifle.rotation_degrees = Vector3(0.0, 0.0, 180.0)
	rifle.scale = Vector3.ONE
	_vm.add_child(rifle)
	# Fogonazo en la boca (el canon queda hacia -X tras el giro)
	_vm_flash = Node3D.new()
	_vm_flash.name = "MuzzleFlash"
	_vm_flash.position = Vector3(-1.66, 0.05, 0.10)
	_vm.add_child(_vm_flash)
	art.cutout(art.star_points(0.62, 0.24, 10, 0.0), 0.05, art.MUSTARD, Vector3.ZERO, Vector3.ZERO, _vm_flash, 0.04, {"tex": "paper"})
	art.cutout(art.star_points(0.40, 0.16, 8, 0.35), 0.04, art.CREAM, Vector3(0, 0, 0.05), Vector3.ZERO, _vm_flash, 0.0, {"tex": "paper"})
	art.cutout(art.circle_points(0.12, Vector2.ZERO, 14), 0.04, art.RED, Vector3(0, 0, 0.09), Vector3.ZERO, _vm_flash, 0.0, {"tex": "paper"})
	_vm_flash.visible = false


# ================================================================== Bots
func _free_spot() -> int:
	var taken: Array = []
	for b in _bots:
		if int(b.state) in [ST_RISING, ST_UP, ST_HIT, ST_HIDING]:
			taken.append(int(b.spot))
	var options: Array = []
	for i in SPOTS.size():
		if not taken.has(i):
			options.append(i)
	if options.is_empty():
		return -1
	return int(options[rng.randi_range(0, options.size() - 1)])


func spawn_bot(spot_idx: int = -1, variant: int = -1, instant: bool = false) -> Dictionary:
	if spot_idx < 0:
		spot_idx = _free_spot()
		if spot_idx < 0:
			return {}
	var sp: Dictionary = SPOTS[spot_idx]
	var p: Vector3 = sp.pos
	if variant < 0:
		variant = rng.randi_range(0, 3)
	var node := Node3D.new()
	node.name = "Bot"
	add_child(node)
	# y = BOT_HIDE_Y escondido, 0 asomado del todo
	node.position = Vector3(p.x, BOT_HIDE_Y if not instant else 0.0, p.z)

	var target: Node3D = art.make_target(variant)
	target.name = "Target"
	target.scale = Vector3.ONE * BOT_SCALE
	node.add_child(target)

	# Fogonazo del bot
	var flash := Node3D.new()
	flash.position = Vector3(0.5, 1.2, 0.5)
	flash.visible = false
	node.add_child(flash)
	art.cutout(art.star_points(0.42, 0.16, 10, 0.0), 0.04, art.MUSTARD, Vector3.ZERO, Vector3.ZERO, flash, 0.035, {"tex": "paper"})
	art.cutout(art.star_points(0.27, 0.11, 8, 0.35), 0.04, art.CREAM, Vector3(0, 0, 0.04), Vector3.ZERO, flash, 0.0, {"tex": "paper"})

	# Aviso "!" antes de disparar
	var bang := Label3D.new()
	bang.text = "!"
	bang.font = art.font("display")
	bang.font_size = 96
	bang.pixel_size = 0.0072
	bang.modulate = art.RED
	bang.outline_modulate = Color("fff3dc")
	bang.outline_size = 26
	bang.shaded = false
	bang.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	bang.position = Vector3(0.0, 1.67 * BOT_SCALE + 0.86, 0.1)
	bang.visible = false
	node.add_child(bang)

	var b := {
		"node": node,
		"target": target,
		"flash": flash,
		"bang": bang,
		"spot": spot_idx,
		"cover": float(sp.cover),
		"scale": BOT_SCALE,
		"state": ST_UP if instant else ST_RISING,
		"t": 0.0,
		"timer": 999.0 if instant else 0.0,
		"fire_t": bot_first_shot,
		"flash_t": -1.0,
		"variant": variant,
		"side": 1.0 if rng.randf() > 0.5 else -1.0,
	}
	_bots.append(b)
	return b


func _remove_bot(b: Dictionary) -> void:
	var node: Node3D = b.node
	if is_instance_valid(node):
		node.queue_free()
	_bots.erase(b)


func _update_bots(delta: float) -> void:
	if bots_enabled:
		_spawn_cd -= delta
		if _spawn_cd <= 0.0:
			if active_bot_count() < max_active:
				var b := spawn_bot()
				if not b.is_empty():
					_spawn_cd = spawn_delay * rng.randf_range(0.85, 1.2)
				else:
					_spawn_cd = 0.25
			else:
				_spawn_cd = 0.25

	for i in range(_bots.size() - 1, -1, -1):
		var b: Dictionary = _bots[i]
		var node: Node3D = b.node
		var target: Node3D = b.target
		var st: int = int(b.state)
		if st == ST_RISING:
			b.t = float(b.t) + delta
			var k: float = clampf(float(b.t) / 0.28, 0.0, 1.0)
			var e: float = 1.0 - pow(1.0 - k, 3.0) + 0.10 * sin(k * PI)
			node.position.y = lerpf(BOT_HIDE_Y, 0.0, e)
			if k >= 1.0:
				b.state = ST_UP
				b.timer = up_duration * rng.randf_range(0.9, 1.1)
				b.fire_t = bot_first_shot
				node.position.y = 0.0
		elif st == ST_UP:
			b.timer = float(b.timer) - delta
			b.fire_t = float(b.fire_t) - delta
			var bang: Label3D = b.bang
			if float(b.fire_t) <= 0.42 and float(b.fire_t) > 0.0:
				bang.visible = true
				var bp: float = 1.0 + 0.18 * sin(_t * 26.0)
				bang.scale = Vector3.ONE * bp
			else:
				bang.visible = false
			if float(b.fire_t) <= 0.0:
				b.fire_t = rng.randf_range(1.3, 1.8)
				_bot_fire(b)
			if float(b.timer) <= 0.0:
				bang.visible = false
				b.state = ST_HIDING
				b.t = 0.0
		elif st == ST_HIDING:
			b.t = float(b.t) + delta
			var k2: float = clampf(float(b.t) / 0.24, 0.0, 1.0)
			node.position.y = lerpf(0.0, BOT_HIDE_Y, k2 * k2)
			if k2 >= 1.0:
				_remove_bot(b)
				continue
		elif st == ST_HIT:
			b.t = float(b.t) + delta
			var k3: float = clampf(float(b.t) / 0.5, 0.0, 1.0)
			node.position.y = -1.45 * k3 * k3
			target.rotation_degrees.x = -32.0 * k3
			target.rotation_degrees.z = float(b.side) * 14.0 * k3
			if k3 >= 1.0:
				b.t = 0.0
				b.state = ST_OFF
				b.timer = 0.25
		elif st == ST_OFF:
			b.timer = float(b.timer) - delta
			if float(b.timer) <= 0.0:
				_remove_bot(b)
				continue
		# Fogonazo
		var ft: float = float(b.flash_t)
		if ft >= 0.0:
			ft += delta
			b.flash_t = ft
			var fl: Node3D = b.flash
			fl.visible = ft < 0.11
			fl.scale = Vector3.ONE * (0.7 + 0.9 * clampf(ft / 0.08, 0.0, 1.0))
			fl.rotation.z = ft * 9.0
			if ft >= 0.11:
				b.flash_t = -1.0


func _bot_fire(b: Dictionary) -> void:
	var fl: Node3D = b.flash
	fl.visible = true
	b.flash_t = 0.0
	b.bang.visible = false
	var node: Node3D = b.node
	var origin := Vector3(node.position.x + 0.45, node.position.y + 1.25 * BOT_SCALE, node.position.z)
	var hit: bool = rng.randf() < bot_hit_chance
	emit_signal("bot_fired", hit, origin)


func _kill_bot(b: Dictionary, head: bool) -> void:
	var node: Node3D = b.node
	var target: Node3D = b.target
	b.state = ST_HIT
	b.t = 0.0
	b.bang.visible = false
	b.flash.visible = false
	b.flash_t = -1.0
	var s: float = float(b.scale)
	var base := Vector3(node.position.x, node.position.y + 1.02 * s, node.position.z)
	# Estrella de impacto
	var star_root := Node3D.new()
	star_root.position = base + Vector3(0, 0, 0.55)
	add_child(star_root)
	art.cutout(art.star_points(0.78, 0.44, 12, 0.0), 0.05, art.CREAM, Vector3.ZERO, Vector3.ZERO, star_root, 0.045, {"tex": "paper"})
	art.cutout(art.star_points(0.58, 0.32, 12, 0.26), 0.05, art.MUSTARD, Vector3(0, 0, 0.03), Vector3.ZERO, star_root, 0.03, {"tex": "paper"})
	star_root.scale = Vector3.ONE * 0.45
	star_root.rotation.z = rng.randf_range(-0.3, 0.3)
	_fx.append({"kind": "star", "node": star_root, "t": 0.0, "life": 0.18})
	# Confeti
	var cols: Array = [art.RED, art.MUSTARD, art.TEAL, art.CREAM, art.KRAFT_LIGHT, art.RED, art.TEAL]
	for i in 14:
		var q: MeshInstance3D = art.quad(Vector2(0.17, 0.085), art.flat(cols[i % cols.size()]), Vector3.ZERO, Vector3.ZERO, self, "Confetti")
		q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		q.position = base + Vector3(rng.randf_range(-0.35, 0.35), rng.randf_range(0.0, 0.45), 0.62 + rng.randf_range(0.0, 0.25))
		q.rotation.z = rng.randf_range(0.0, TAU)
		var sc: float = rng.randf_range(0.8, 1.3)
		q.scale = Vector3(sc, sc, sc)
		_fx.append({"kind": "confetti", "node": q, "t": 0.0, "life": rng.randf_range(0.6, 0.95), "vel": Vector2(rng.randf_range(-2.6, 2.6), rng.randf_range(1.4, 4.4)), "spin": rng.randf_range(-11.0, 11.0), "size": sc})
	# Texto flotante
	var txt: String = ("+%d  ¡A LA CABEZA!" % 150) if head else "+100"
	var lbl := Label3D.new()
	lbl.text = txt
	lbl.font = art.font("display")
	lbl.font_size = 96
	lbl.pixel_size = 0.0044 if head else 0.0052
	lbl.modulate = Color("ffd257") if not head else Color("ff8b5e")
	lbl.outline_modulate = art.INK
	lbl.outline_size = 24
	lbl.shaded = false
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	var fp := base + Vector3(0.0, 1.15, 0.7)
	lbl.position = fp
	add_child(lbl)
	_fx.append({"kind": "float", "node": lbl, "t": 0.0, "life": 0.9, "base": fp})
	emit_signal("bot_eliminated", 150 if head else 100, head)


func _update_fx(delta: float) -> void:
	for i in range(_fx.size() - 1, -1, -1):
		var f: Dictionary = _fx[i]
		f.t = float(f.t) + delta
		var u: float = float(f.t) / float(f.life)
		var node: Node3D = f.node
		if u >= 1.0:
			node.queue_free()
			_fx.remove_at(i)
			continue
		var kind: String = str(f.kind)
		if kind == "star":
			var sc: float = 0.45 + 0.85 * clampf(u * 3.2, 0.0, 1.0)
			node.scale = Vector3.ONE * sc
		elif kind == "confetti":
			var vel: Vector2 = f.vel
			vel.y -= 7.4 * delta
			vel.x *= 1.0 - 0.5 * delta
			f.vel = vel
			node.position += Vector3(vel.x, vel.y, 0.0) * delta
			node.rotation.z += float(f.spin) * delta
			var fade: float = clampf((1.0 - u) * float(f.life) / 0.2, 0.0, 1.0)
			node.scale = Vector3.ONE * float(f.size) * fade
		elif kind == "float":
			var base: Vector3 = f.base
			node.position = base + Vector3(0.0, 0.9 * (1.0 - pow(1.0 - u, 2.0)), 0.0)
			var s2: float = 0.55 + 0.6 * clampf(u * 5.0, 0.0, 1.0) + 0.06 * sin(clampf(u * 5.0, 0.0, 1.0) * PI)
			node.scale = Vector3.ONE * s2


# ================================================================== Ambiente
func _update_ambient(delta: float) -> void:
	for c in _clouds:
		var node: Node3D = c.node
		node.position.x = float(c.x) + sin(_t * float(c.speed) + float(c.phase)) * float(c.amp)
		node.position.y = float(c.y) + sin(_t * 0.35 + float(c.phase) * 2.0) * 0.05
	if _rotor:
		_rotor.rotation.z = -_t * 0.5
	for bn in _bunting_nodes:
		var fn: MeshInstance3D = bn.node
		fn.rotation.z = sin(_t * 1.6 + float(bn.phase)) * 0.055
	# Retroceso del arma en primera persona
	if _vm:
		_recoil = maxf(0.0, _recoil - delta * 6.5)
		var k: float = _recoil
		_vm.position = _vm_rest + Vector3(0.045 * k, 0.012 * k, 0.11 * k)
		_vm.rotation_degrees.z = -11.0 + 5.5 * k
		if _vm_flash.visible:
			_vm_flash_t += delta
			_vm_flash.scale = Vector3.ONE * (0.8 + 1.0 * clampf(_vm_flash_t / 0.06, 0.0, 1.0))
			if _vm_flash_t >= 0.06:
				_vm_flash.visible = false
