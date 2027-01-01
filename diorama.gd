extends Node3D
## Diorama de carton de Snipboard: teatro de recortables en capas, galeria de
## tiro, franco de carton y efectos del disparo. Todo procedural.

signal target_hit(points: int)

const ArtScript = preload("res://art.gd")

const CAM_Y := 0.35
const CAM_Z := 10.6
const FOV := 38.0
const GY := -1.47                          # linea de suelo de la galeria
const TARGET_POS := Vector3(1.95, 0.22, -1.80)
const SHOT_DELAY := 0.065                  # vuelo del proyectil hasta la diana
const TRACER_Z := 2.75                     # plano donde se dibuja la trazadora

const JACKET := Color("6f8f4c")
const JACKET_DARK := Color("506b38")
const OLIVE_FAR := Color("b3c08c")
const OLIVE_MID := Color("8fa965")
const OLIVE_STAGE := Color("7e9b55")
const OLIVE_FG := Color("6d8a4a")

var art: Node
var cam: Camera3D
var manual_step := false

var _t := 0.0
var _rng := RandomNumberGenerator.new()
var _clouds: Array = []
var _rotor: Node3D
var _hanging: Array = []
var _sniper: Node3D
var _sniper_rest := Vector3.ZERO
var _rifle: Node3D
var _rifle_rest := Vector3.ZERO
var _muzzle: Node3D
var _flash: Node3D
var _flash_scale_t := 0.0
var _tracer: MeshInstance3D
var _target: Node3D
var _target_hit := -1.0
var _cans: Array = []
var _burst: Node3D
var _burst_t := -1.0
var _confetti: Array = []
var _ring: MeshInstance3D
var _ring_mat: StandardMaterial3D
var _ring_t := -1.0
var _popup: Label3D
var _popup_rest := Vector3.ZERO
var _popup_t := -1.0
var _fire_t := -1.0
var _hit_pending := false
var _kicked := 0.0


func _ready() -> void:
	_rng.seed = 20260101
	art = ArtScript.new()
	_build_environment()
	_build_sky()
	_build_far()
	_build_mid()
	_build_stage()
	_build_gallery()
	_build_foreground()
	_build_sniper()
	_build_fx()


func _process(delta: float) -> void:
	if manual_step:
		return
	step(delta)


# ------------------------------------------------------------------ API publica
func fire() -> void:
	if _fire_t >= 0.0:
		return
	_fire_t = 0.0
	_hit_pending = true
	_flash.visible = true
	_flash_scale_t = _rng.randf_range(0.0, TAU)
	_flash.rotation.z = _flash_scale_t
	_flash.scale = Vector3.ONE * 0.78
	_tracer.visible = true


# ------------------------------------------------------------------ Utilidades de capas
func _half_h(z: float) -> float:
	return (CAM_Z - z) * tan(deg_to_rad(FOV * 0.5))


func _layer_y(z: float, f: float) -> float:
	# f = fraccion de media altura por debajo del centro de pantalla
	return CAM_Y - _half_h(z) * f


func _ridge_y(z: float, base_f: float, peaks: Array, x: float) -> float:
	var base_y: float = _layer_y(z, base_f)
	var y: float = base_y
	for pk in peaks:
		var d: float = absf(x - float(pk[0])) / float(pk[2])
		if d < 1.0:
			y = maxf(y, base_y + float(pk[1]) * pow(cos(d * PI * 0.5), 0.9))
	return y


func _build_hill(z: float, tint: Color, base_f: float, peaks: Array, width: float, x0: float, depth: float, edge: float) -> MeshInstance3D:
	var half_w: float = width * 0.5
	var samples := 120
	var pts := PackedVector2Array()
	for i in samples + 1:
		var x: float = x0 + lerpf(-half_w, half_w, float(i) / float(samples))
		pts.append(Vector2(x, _ridge_y(z, base_f, peaks, x)))
	var bottom: float = CAM_Y - _half_h(z) * 1.45
	pts.append(Vector2(x0 + half_w, bottom))
	pts.append(Vector2(x0 - half_w, bottom))
	return art.cutout(pts, depth, tint, Vector3(0, 0, z), Vector3.ZERO, self, edge, {"tex": "board", "uv": 0.85})


func _project_to_z(world: Vector3, z: float) -> Vector2:
	# XY en el plano z que proyecta en el mismo punto de pantalla que world.
	var d0: float = CAM_Z - world.z
	var d1: float = CAM_Z - z
	return Vector2(world.x * d1 / d0, CAM_Y + (world.y - CAM_Y) * d1 / d0)


func _contact_shadow(pos: Vector2, rx: float, ry: float, alpha: float, z: float) -> MeshInstance3D:
	var mi: MeshInstance3D = art.quad(Vector2(rx * 2.0, ry * 2.0), art.shadow_mat(alpha), Vector3(pos.x, pos.y, z), Vector3.ZERO, self, "Shadow")
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


func _grass(x: float, y: float, z: float, s: float, tint: Color) -> void:
	var pts := PackedVector2Array([
		Vector2(-0.17 * s, 0.0), Vector2(-0.12 * s, 0.20 * s), Vector2(-0.05 * s, 0.03 * s),
		Vector2(-0.01 * s, 0.36 * s), Vector2(0.04 * s, 0.05 * s), Vector2(0.09 * s, 0.26 * s),
		Vector2(0.18 * s, 0.0),
	])
	art.cutout(pts, 0.05, tint, Vector3(x, y, z), Vector3.ZERO, self, 0.0)


# ------------------------------------------------------------------ Construccion
func _build_environment() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("f6d9ac")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(1.0, 0.96, 0.9)
	env.ambient_light_energy = 0.8
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40.0, -30.0, 0.0)
	sun.light_color = Color(1.0, 0.95, 0.86)
	sun.light_energy = 0.45
	sun.shadow_enabled = false
	add_child(sun)

	cam = Camera3D.new()
	cam.position = Vector3(0.0, CAM_Y, CAM_Z)
	cam.fov = FOV
	cam.near = 0.5
	cam.far = 90.0
	add_child(cam)
	cam.make_current()


func _build_sky() -> void:
	var sky: MeshInstance3D = art.quad(Vector2(54, 27), art.textured_unshaded(art.tex("sky")), Vector3(0, 2.2, -20.0), Vector3.ZERO, self, "Sky")
	sky.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Sol de recortes en capas
	var sx := 5.35
	var sy := 3.30
	art.cutout(art.circle_points(2.30, Vector2.ZERO, 48), 0.05, Color("fbe0ae"), Vector3(sx, sy, -19.0), Vector3.ZERO, self, 0.0, {"tex": "paper"})
	art.cutout(art.circle_points(1.62, Vector2.ZERO, 44), 0.06, Color("f7bd4f"), Vector3(sx, sy, -18.8), Vector3.ZERO, self, 0.0, {"tex": "paper"})
	art.cutout(art.circle_points(1.18, Vector2.ZERO, 40), 0.06, Color("ffe29a"), Vector3(sx, sy, -18.6), Vector3.ZERO, self, 0.0, {"tex": "paper"})

	var data := [
		[Vector3(1.55, 4.55, -14.5), 2.6, Color("fff1da"), 0.42, 0.07, 0.0],
		[Vector3(6.9, 4.25, -13.2), 3.0, Color("ffe9cc"), 0.5, 0.055, 1.7],
		[Vector3(13.2, 2.55, -11.5), 2.2, Color("fff1da"), 0.4, 0.07, 3.1],
		[Vector3(-3.2, 4.9, -15.5), 3.2, Color("ffe9cc"), 0.5, 0.05, 4.4],
		[Vector3(12.5, 3.0, -12.0), 2.4, Color("fff1da"), 0.45, 0.065, 5.2],
		[Vector3(-9.5, 2.6, -12.5), 2.2, Color("fff1da"), 0.4, 0.06, 2.4],
	]
	for d in data:
		var p: Vector3 = d[0]
		var c: Node3D = art.make_cloud(float(d[1]), d[2] as Color)
		c.position = p
		add_child(c)
		_clouds.append({"node": c, "x": p.x, "y": p.y, "amp": float(d[3]), "speed": float(d[4]), "phase": float(d[5])})


func _build_far() -> void:
	var peaks := [[-22.0, 2.3, 8.0], [-12.0, 1.5, 6.0], [-4.0, 2.5, 7.2], [3.2, 1.45, 5.2], [9.0, 2.5, 7.0], [16.5, 1.8, 6.5], [24.0, 2.6, 8.0]]
	_build_hill(-9.0, OLIVE_FAR, 0.21, peaks, 68.0, 0.0, 0.14, 0.06)
	for px in [-6.2, -1.6, 0.5, 11.4, 13.2, 19.0]:
		var gy: float = _ridge_y(-9.0, 0.21, peaks, float(px))
		var h: float = 1.15 + 0.35 * absf(sin(float(px) * 1.7 + 0.4))
		var p: Node3D = art.make_pine(h, Color("7d9660"))
		p.position = Vector3(float(px), gy - 0.05, -8.75)
		add_child(p)


func _build_mid() -> void:
	var peaks := [[-16.0, 2.0, 7.5], [-8.0, 1.5, 5.5], [-1.4, 1.25, 5.0], [2.9, 1.0, 5.4], [8.9, 1.6, 5.5], [15.0, 2.0, 6.5]]
	_build_hill(-5.6, OLIVE_MID, 0.34, peaks, 46.0, 0.0, 0.18, 0.065)
	# Molino de viento de carton
	var wm: Node3D = art.make_windmill(2.0)
	wm.position = Vector3(0.42, _ridge_y(-5.6, 0.34, peaks, 0.42) - 0.08, -5.3)
	add_child(wm)
	_rotor = wm.get_node("Rotor")
	# Pinos
	for px in [-2.4, 4.6, 6.0, 7.3, 11.6, 13.0]:
		var gy: float = _ridge_y(-5.6, 0.34, peaks, float(px)) - 0.06
		var h: float = 1.45 + 0.45 * absf(sin(float(px) * 2.3 + 0.7))
		var p: Node3D = art.make_pine(h, Color("5f7d43"))
		p.position = Vector3(float(px), gy, -5.28)
		add_child(p)


func _build_stage() -> void:
	var peaks := [[-10.0, 0.55, 5.0], [-3.2, 0.36, 3.4], [1.9, 0.10, 4.0], [5.4, 0.11, 3.6], [11.5, 0.6, 5.5]]
	_build_hill(-2.3, OLIVE_STAGE, 0.43, peaks, 34.0, 0.0, 0.22, 0.075)
	# Pinos entre la galeria y el borde del panel
	for item in [[-0.95, 1.85, "5d7d43"], [-0.25, 1.35, "6b8b4b"], [0.20, 0.95, "5d7d43"]]:
		var px: float = float(item[0])
		var gy: float = _ridge_y(-2.3, 0.43, peaks, px) - 0.08
		var p: Node3D = art.make_pine(float(item[1]), Color(str(item[2])))
		p.position = Vector3(px, gy, -2.62)
		add_child(p)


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


func _build_gallery() -> void:
	var z_line := -2.55
	var ax := 0.42
	var ay := 0.86
	var bx := 5.78
	var by := 0.78
	var sag := 0.34

	# Postes de la cuerda
	for post in [[ax, ay], [bx, by]]:
		var px: float = float(post[0])
		var top: float = float(post[1])
		art.cutout(art.rounded_rect_points(px - 0.065, GY, px + 0.065, top, 0.05, 3), 0.14, art.KRAFT_DARK, Vector3(0, 0, z_line), Vector3.ZERO, self, 0.04)
		art.cutout(art.circle_points(0.115, Vector2(px, top + 0.02), 16), 0.16, art.KRAFT_LIGHT, Vector3(0, 0, z_line + 0.03), Vector3.ZERO, self, 0.04, {"tex": "paper"})
		art.cutout(art.rounded_rect_points(px - 0.22, GY - 0.05, px + 0.22, GY + 0.10, 0.04, 3), 0.16, art.KRAFT_DEEP, Vector3(0, 0, z_line + 0.02), Vector3.ZERO, self, 0.035)

	# Cuerda con comba
	var line_pts: Array = []
	var n := 40
	for i in n + 1:
		var t: float = float(i) / float(n)
		line_pts.append(Vector2(lerpf(ax, bx, t), lerpf(ay, by, t) - 4.0 * sag * t * (1.0 - t) + 0.02))
	art.cutout(_rope_polygon(line_pts, 0.024), 0.05, art.KRAFT_DEEP, Vector3(0, 0, z_line), Vector3.ZERO, self, 0.0, {"tex": "paper"})

	# Banderines
	var flag_colors: Array = [art.RED, art.CREAM, art.TEAL, art.MUSTARD]
	for i in 15:
		var t: float = 0.045 + 0.065 * float(i)
		if t > 0.965:
			break
		var p := Vector2(lerpf(ax, bx, t), lerpf(ay, by, t) - 4.0 * sag * t * (1.0 - t))
		var col: Color = flag_colors[i % flag_colors.size()]
		var tri := PackedVector2Array([p + Vector2(-0.135, -0.01), p + Vector2(0.135, -0.01), p + Vector2(0.0, -0.33)])
		art.cutout(tri, 0.04, col, Vector3(0, 0, z_line + 0.035), Vector3.ZERO, self, 0.03, {"tex": "paper"})

	# Latas colgantes que se balancean
	var hangs := [[0.50, art.RED, 0.0], [0.635, art.TEAL, 1.9]]
	for item in hangs:
		var t: float = float(item[0])
		var px: float = lerpf(ax, bx, t)
		var py: float = lerpf(ay, by, t) - 4.0 * sag * t * (1.0 - t)
		var pivot := Node3D.new()
		pivot.position = Vector3(px, py, z_line + 0.06)
		add_child(pivot)
		art.cutout(art.rect_points(-0.014, -0.14, 0.014, 0.03), 0.04, art.KRAFT_DEEP, Vector3(0, 0, 0), Vector3.ZERO, pivot, 0.0, {"tex": "paper"})
		var can: Node3D = art.make_tin_can(item[1] as Color, 0.34, 0.15)
		can.position = Vector3(0.0, -0.31, 0.01)
		can.rotation_degrees.z = 90.0
		pivot.add_child(can)
		_hanging.append({"node": pivot, "phase": float(item[2]), "amp": 0.075, "speed": 1.15 + 0.2 * float(item[2] > 0.0)})

	# Pie de la diana (poste y A-frame)
	var tx: float = TARGET_POS.x
	art.cutout(art.rotated_rect_points(Vector2(tx - 0.44, GY + 0.64), 0.15, 1.76, -33.0), 0.14, art.KRAFT_DARK, Vector3(0, 0, -2.04), Vector3.ZERO, self, 0.04)
	art.cutout(art.rotated_rect_points(Vector2(tx + 0.44, GY + 0.64), 0.15, 1.76, 33.0), 0.14, art.KRAFT_DARK, Vector3(0, 0, -2.04), Vector3.ZERO, self, 0.04)
	art.cutout(art.rounded_rect_points(tx - 0.075, GY, tx + 0.075, TARGET_POS.y - 0.2, 0.04, 3), 0.16, art.KRAFT_DEEP, Vector3(0, 0, -2.06), Vector3.ZERO, self, 0.04)
	art.cutout(art.rounded_rect_points(tx - 0.53, GY + 0.42, tx + 0.53, GY + 0.59, 0.045, 3), 0.14, art.KRAFT_LIGHT, Vector3(0, 0, -1.98), Vector3.ZERO, self, 0.04, {"tex": "paper"})
	art.stamp(self, "100", Vector3(tx, GY + 0.508, -1.885), 0.20, art.INK)
	_contact_shadow(Vector2(tx, GY + 0.02), 1.0, 0.11, 0.5, -1.96)
	# Pivote de la diana
	_target = Node3D.new()
	_target.name = "Target"
	_target.position = TARGET_POS
	add_child(_target)
	var R := 0.98
	# "Mala impresion" intencionada: copia roja ligeramente desplazada
	art.cutout(art.circle_points(R + 0.02, Vector2.ZERO, 48), 0.04, art.RED, Vector3(0.05, -0.04, -0.04), Vector3.ZERO, _target, 0.055, {"tex": "paper"})
	var rings := [[R, art.INK], [R - 0.05, art.RED], [R - 0.27, art.CREAM], [R - 0.48, art.RED], [R - 0.68, art.CREAM], [R - 0.84, art.RED]]
	var z := 0.0
	for ring in rings:
		art.cutout(art.circle_points(float(ring[0]), Vector2.ZERO, 48), 0.035, ring[1] as Color, Vector3(0, 0, z), Vector3.ZERO, _target, 0.03 if z == 0.0 else 0.0, {"tex": "paper"})
		z += 0.012
	# Chapas en las diagonales
	for ang in [45.0, 135.0, 225.0, 315.0]:
		var c := Vector2(cos(deg_to_rad(ang)), sin(deg_to_rad(ang))) * (R - 0.15)
		art.cutout(art.circle_points(0.055, c, 14), 0.03, art.INK, Vector3(0, 0, z + 0.01), Vector3.ZERO, _target, 0.0)
		art.cutout(art.circle_points(0.028, c, 12), 0.02, art.KRAFT_LIGHT, Vector3(0, 0, z + 0.04), Vector3.ZERO, _target, 0.0, {"tex": "paper"})

	# Caja con latas
	var crate_x := 4.45
	art.add_crate(self, Vector3(crate_x, GY, -1.95), Vector3(1.55, 0.82, 0.86), art.KRAFT, "SNIP", 0.0)
	_contact_shadow(Vector2(crate_x, GY + 0.02), 0.98, 0.12, 0.45, -1.46)
	var top_y := GY + 0.82
	var rows := [[-0.37, 0], [0.0, 0], [0.37, 0], [-0.185, 1], [0.185, 1], [0.0, 2]]
	var accents: Array = [art.RED, art.MUSTARD, art.TEAL, art.TEAL, art.RED, art.MUSTARD]
	for i in rows.size():
		var cx: float = crate_x + float(rows[i][0])
		var row: int = int(rows[i][1])
		var cy: float = top_y + 0.17 + 0.325 * float(row)
		var can: Node3D = art.make_tin_can(accents[i] as Color, 0.34, 0.15)
		can.position = Vector3(cx, cy, -1.50)
		add_child(can)
		_cans.append({"node": can, "rest": can.position, "t": -1.0, "delay": 0.0, "amp": 0.28, "spin": 0.3, "active": false, "row": row})


func _flower(x: float, y: float, z: float, s: float, petal: Color) -> void:
	# Tallo
	art.cutout(art.rect_points(-0.014 * s, -0.02, 0.014 * s, 0.16 * s), 0.04, Color("4c6a35"), Vector3(x, y, z), Vector3.ZERO, self, 0.0)
	for i in 5:
		var a: float = TAU * float(i) / 5.0 - 0.3
		var c: Vector2 = Vector2(x, y + 0.16 * s) + Vector2(cos(a), sin(a)) * 0.062 * s
		art.cutout(art.circle_points(0.048 * s, c, 12), 0.04, petal, Vector3(0, 0, z + 0.02), Vector3.ZERO, self, 0.018, {"tex": "paper"})
	art.cutout(art.circle_points(0.042 * s, Vector2(x, y + 0.16 * s), 12), 0.04, art.MUSTARD, Vector3(0, 0, z + 0.06), Vector3.ZERO, self, 0.018, {"tex": "paper"})


func _fg_top(x: float) -> float:
	if x < 0.2:
		return -3.62
	if x < 3.5:
		var t: float = (x - 0.2) / 3.3
		var s: float = t * t * (3.0 - 2.0 * t)
		return lerpf(-3.62, -1.28, s)
	if x < 7.6:
		return -1.28 - 0.013 * (x - 3.5)
	return -1.333 - 0.35 * clampf((x - 7.6) / 2.6, 0.0, 1.0)


func _build_foreground() -> void:
	var z := 2.3
	var half := 16.0
	var bottom: float = CAM_Y - _half_h(z) * 1.5
	var pts := PackedVector2Array()
	var n := 150
	for i in n + 1:
		var x: float = lerpf(-half, half, float(i) / float(n))
		pts.append(Vector2(x, _fg_top(x)))
	pts.append(Vector2(half, bottom))
	pts.append(Vector2(-half, bottom))
	art.cutout(pts, 0.26, OLIVE_FG, Vector3(0, 0, z), Vector3.ZERO, self, 0.085, {"tex": "board", "uv": 0.85})

	# Pinos del borde derecho (detras de la colina)
	for item in [[5.30, 2.25, 1.50, "56713d"], [5.95, 2.85, 1.15, "4c6737"], [6.75, 2.1, 1.45, "56713d"], [7.5, 2.6, 1.1, "4c6737"]]:
		var px: float = float(item[0])
		var p: Node3D = art.make_pine(float(item[1]), Color(str(item[3])))
		p.position = Vector3(px, _fg_top(px) - 0.55, float(item[2]))
		add_child(p)

	# Matas de hierba sobre la cresta
	var rng := RandomNumberGenerator.new()
	rng.seed = 99
	var x := 1.9
	while x < 7.4:
		var gy: float = _fg_top(x)
		var s: float = rng.randf_range(0.9, 1.5)
		var tint := Color("89a85a") if rng.randf() > 0.45 else Color("537039")
		_grass(x, gy - 0.01, z + 0.14, s, tint)
		x += rng.randf_range(0.22, 0.5)

	# Florecillas de papel sobre la colina
	var fx := 2.05
	while fx < 7.2:
		var fy: float = _fg_top(fx) + rng.randf_range(0.10, 0.34)
		var fs: float = rng.randf_range(0.75, 1.1)
		var petal := Color("fff0d4") if rng.randf() > 0.35 else Color("f4b53f")
		_flower(fx, fy, z + 0.16, fs, petal)
		fx += rng.randf_range(0.45, 0.95)

	# Cartel de madera en la colina
	var sx := 2.72
	var sy := _fg_top(sx)
	var sign := Node3D.new()
	sign.position = Vector3(sx, sy - 0.02, z + 0.2)
	sign.rotation_degrees.z = 7.0
	add_child(sign)
	art.cutout(art.rect_points(-0.045, -0.02, 0.045, 0.55), 0.10, art.KRAFT_DEEP, Vector3(0, 0, 0), Vector3.ZERO, sign, 0.035)
	art.cutout(art.rounded_rect_points(-0.52, 0.36, 0.52, 0.72, 0.05, 3), 0.10, art.KRAFT_LIGHT, Vector3(0, 0, 0.03), Vector3.ZERO, sign, 0.045, {"tex": "paper"})
	art.stamp(sign, "SIN MIEDO", Vector3(0.0, 0.545, 0.10), 0.155, art.INK)
	# Clavos del cartel
	for bx in [-0.44, 0.44]:
		art.cutout(art.circle_points(0.03, Vector2(bx, 0.54), 10), 0.03, art.INK, Vector3(0, 0, 0.085), Vector3.ZERO, sign, 0.0)


func _build_sniper() -> void:
	_sniper = art.make_sniper()
	var gy: float = _fg_top(4.42) - 0.04
	_sniper.position = Vector3(4.42, gy, 2.2)
	_sniper_rest = _sniper.position
	add_child(_sniper)
	_rifle = _sniper.get_node("Rifle")
	_rifle_rest = _rifle.position
	_muzzle = _rifle.get_node("Muzzle")
	_contact_shadow(Vector2(4.44, _fg_top(4.42) + 0.015), 0.76, 0.115, 0.55, 2.43)

	# Fogonazo del canon (hijo del punto de salida)
	_flash = Node3D.new()
	_flash.name = "MuzzleFlash"
	_flash.position = Vector3(0.05, 0.0, 0.06)
	_muzzle.add_child(_flash)
	art.cutout(art.star_points(0.46, 0.18, 10, 0.0), 0.05, art.MUSTARD, Vector3.ZERO, Vector3.ZERO, _flash, 0.035, {"tex": "paper"})
	art.cutout(art.star_points(0.30, 0.12, 8, 0.35), 0.04, art.CREAM, Vector3(0, 0, 0.04), Vector3.ZERO, _flash, 0.0, {"tex": "paper"})
	art.cutout(art.circle_points(0.09, Vector2.ZERO, 14), 0.04, art.RED, Vector3(0, 0, 0.075), Vector3.ZERO, _flash, 0.0)
	_flash.visible = false


func _build_fx() -> void:
	# Anillo de impacto
	_ring_mat = StandardMaterial3D.new()
	_ring_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_ring_mat.albedo_texture = art.tex("ring")
	_ring_mat.albedo_color = Color(1.0, 0.95, 0.8, 0.0)
	_ring_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_ring_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_ring_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	_ring_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var rc: Vector2 = _project_to_z(TARGET_POS, -1.94)
	_ring = art.quad(Vector2(3.2, 3.2), _ring_mat, Vector3(rc.x, rc.y, -1.94), Vector3.ZERO, self, "HitRing")
	_ring.visible = false
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# Estrella de impacto (detras de la diana: la diana queda delante)
	var bc: Vector2 = _project_to_z(TARGET_POS, -2.02)
	_burst = Node3D.new()
	_burst.name = "Burst"
	_burst.position = Vector3(bc.x, bc.y, -2.02)
	add_child(_burst)
	var b1: MeshInstance3D = art.cutout(art.star_points(1.34, 0.80, 12, 0.0), 0.05, art.CREAM, Vector3.ZERO, Vector3.ZERO, _burst, 0.05, {"tex": "paper"})
	b1.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var b2: MeshInstance3D = art.cutout(art.star_points(1.02, 0.58, 12, 0.26), 0.05, art.MUSTARD, Vector3(0, 0, 0.03), Vector3.ZERO, _burst, 0.035, {"tex": "paper"})
	b2.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_burst.visible = false

	# Texto +100
	_popup = Label3D.new()
	_popup.text = "+100"
	_popup.font = art.font("display")
	_popup.font_size = 110
	_popup.pixel_size = 0.0056
	_popup.modulate = Color("ffd257")
	_popup.outline_modulate = art.INK
	_popup.outline_size = 30
	_popup.shaded = false
	_popup.double_sided = false
	var pc: Vector2 = _project_to_z(TARGET_POS + Vector3(0, 1.22, 0), -1.45)
	_popup_rest = Vector3(pc.x, pc.y, -1.45)
	_popup.position = _popup_rest
	_popup.visible = false
	add_child(_popup)

	# Trazadora (quad estirado que se recoloca en cada disparo)
	_tracer = art.quad(Vector2(1.0, 0.055), art.flat(Color("fff3c4")), Vector3.ZERO, Vector3.ZERO, self, "Tracer")
	_tracer.visible = false
	_tracer.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# Confeti reutilizable
	var palette: Array = [art.RED, art.MUSTARD, art.TEAL, art.CREAM, art.KRAFT_LIGHT, art.TEAL_DARK, art.RED]
	for i in 24:
		var q: MeshInstance3D = art.quad(Vector2(0.18, 0.09), art.flat(palette[i % palette.size()]), Vector3.ZERO, Vector3.ZERO, self, "Confetti")
		q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		q.visible = false
		_confetti.append({"node": q, "vel": Vector2.ZERO, "spin": 0.0, "t": -1.0, "life": 0.8})


# ------------------------------------------------------------------ Efectos
func _do_hit() -> void:
	_target_hit = 0.0
	_ring_t = 0.0
	_ring.visible = true
	_kicked = 1.0
	_popup_t = 0.0
	_popup.visible = true
	_popup.position = _popup_rest
	_popup.scale = Vector3.ONE * 0.6
	_burst_t = 0.0
	_burst.visible = true
	_burst.rotation.z = _rng.randf_range(-0.25, 0.25)
	_burst.scale = Vector3.ONE * 0.5
	_trigger_cans()
	_spawn_confetti()
	emit_signal("target_hit", 100)


func _trigger_cans() -> void:
	for c in _cans:
		var row: int = int(c["row"])
		c["active"] = true
		c["delay"] = 0.02 * float(row) + _rng.randf_range(0.0, 0.03)
		c["t"] = -float(c["delay"])
		c["amp"] = _rng.randf_range(0.2, 0.4) * (1.0 + 0.25 * float(row))
		c["spin"] = _rng.randf_range(-0.55, 0.55)


func _spawn_confetti() -> void:
	var z_far := -1.55
	var z_near := 2.55
	for c in _confetti:
		var node: MeshInstance3D = c["node"]
		var z: float = _rng.randf_range(z_far, z_near)
		var base: Vector2 = _project_to_z(TARGET_POS, z)
		var off := Vector2(_rng.randf_range(-0.42, 0.42), _rng.randf_range(-0.42, 0.42))
		node.position = Vector3(base.x + off.x, base.y + off.y, z)
		node.visible = true
		node.rotation.z = _rng.randf_range(0.0, TAU)
		var sc: float = _rng.randf_range(0.65, 1.25)
		node.scale = Vector3(sc, sc, sc)
		c["vel"] = Vector2(_rng.randf_range(-2.5, 2.5), _rng.randf_range(1.2, 4.4))
		c["spin"] = _rng.randf_range(-10.0, 10.0)
		c["t"] = 0.0
		c["life"] = _rng.randf_range(0.62, 1.02)
		c["size"] = sc


func _update_fx(delta: float) -> void:
	# Diana golpeada
	if _target_hit >= 0.0:
		_target_hit += delta
		var u: float = _target_hit
		var wob: float = exp(-u * 4.6) * sin(u * 25.0)
		_target.rotation.z = wob * 0.14
		_target.position = TARGET_POS + Vector3(0.0, wob * 0.02, 0.0) + Vector3(sin(u * 31.0) * 0.035 * exp(-u * 4.0), 0.0, 0.0)
		var sq: float = exp(-u * 6.0) * cos(u * 30.0)
		_target.scale = Vector3(1.0 + 0.055 * sq, 1.0 - 0.065 * sq, 1.0)
		if u > 1.5:
			_target_hit = -1.0
			_target.rotation.z = 0.0
			_target.position = TARGET_POS
			_target.scale = Vector3.ONE
	# Estrella de impacto
	if _burst_t >= 0.0:
		_burst_t += delta
		var u: float = _burst_t
		_burst.scale = Vector3.ONE * (0.58 + 0.62 * minf(u / 0.15, 1.0))
		if u > 0.16:
			_burst_t = -1.0
			_burst.visible = false
	# Anillo
	if _ring_t >= 0.0:
		_ring_t += delta
		var u: float = _ring_t / 0.42
		_ring.scale = Vector3.ONE * (0.52 + 0.78 * u)
		_ring_mat.albedo_color = Color(1.0, 0.96, 0.82, 0.85 * clampf(1.0 - u, 0.0, 1.0))
		if u >= 1.0:
			_ring_t = -1.0
			_ring.visible = false
	# Texto +100
	if _popup_t >= 0.0:
		_popup_t += delta
		var u: float = _popup_t / 0.85
		_popup.position = _popup_rest + Vector3(0.0, 0.55 * (1.0 - pow(1.0 - minf(u, 1.0), 2.0)), 0.0)
		var s: float = 0.6 + 0.55 * minf(u / 0.18, 1.0) + 0.08 * sin(minf(u / 0.18, 1.0) * PI)
		_popup.scale = Vector3.ONE * s
		if u >= 1.0:
			_popup_t = -1.0
			_popup.visible = false
	# Latas que saltan
	for c in _cans:
		if not c["active"]:
			continue
		var ct: float = float(c["t"]) + delta
		c["t"] = ct
		if ct < 0.0:
			continue
		var node: Node3D = c["node"]
		var rest: Vector3 = c["rest"]
		var u: float = ct
		var damp: float = exp(-u * 4.6)
		var hop: float = absf(sin(u * 12.0)) * damp
		node.position = rest + Vector3(0.0, float(c["amp"]) * hop, 0.0)
		node.rotation.z = float(c["spin"]) * 0.85 * sin(u * 12.0) * damp
		if u > 0.95:
			node.position = rest
			node.rotation.z = 0.0
			c["active"] = false
	# Confeti
	for c in _confetti:
		var t: float = float(c["t"])
		if t < 0.0:
			continue
		t += delta
		c["t"] = t
		var node: MeshInstance3D = c["node"]
		var vel: Vector2 = c["vel"]
		vel.y -= 7.2 * delta
		vel.x *= 1.0 - 0.6 * delta
		c["vel"] = vel
		node.position += Vector3(vel.x, vel.y, 0.0) * delta
		node.rotation.z += float(c["spin"]) * delta
		var life: float = float(c["life"])
		var rem: float = life - t
		if rem <= 0.0:
			node.visible = false
			c["t"] = -1.0
		else:
			var sc: float = minf(rem / 0.22, 1.0)
			node.scale = Vector3(sc, sc, sc)


func _update_ambient(delta: float) -> void:
	_t += delta
	# Nubes a la deriva
	for c in _clouds:
		var node: Node3D = c["node"]
		node.position.x = float(c["x"]) + sin(_t * float(c["speed"]) + float(c["phase"])) * float(c["amp"])
		node.position.y = float(c["y"]) + sin(_t * 0.4 + float(c["phase"]) * 2.0) * 0.035
	# Molino
	if _rotor:
		_rotor.rotation.z = -_t * 0.55
	# Latas colgantes
	for h in _hanging:
		var node: Node3D = h["node"]
		node.rotation.z = sin(_t * float(h["speed"]) + float(h["phase"])) * float(h["amp"])
	# Respiracion del franco
	if _sniper and _fire_t < 0.0:
		_sniper.position.y = _sniper_rest.y + sin(_t * 1.7) * 0.016
		_sniper.rotation.z = sin(_t * 0.85) * 0.008
	# Camara: vaiven suave + patada del disparo
	if cam:
		_kicked = maxf(0.0, _kicked - delta * 7.0)
		cam.position = Vector3(sin(_t * 0.23) * 0.10, CAM_Y + sin(_t * 0.31) * 0.045 + _kicked * 0.035, CAM_Z)
		cam.look_at(Vector3(sin(_t * 0.23) * 0.03, CAM_Y + 0.10, 0.0), Vector3.UP)


func step(delta: float) -> void:
	_update_ambient(delta)

	if _fire_t >= 0.0:
		_fire_t += delta
		var u: float = _fire_t
		# Retroceso con muelle
		var k: float = exp(-u * 12.0) * cos(u * 36.0)
		_rifle.position = _rifle_rest + Vector3(0.11 * k, 0.012 * k, 0.0)
		_rifle.rotation.z = deg_to_rad(164.0 - 5.0 * k)
		_sniper.rotation.z = deg_to_rad(-1.8 * k)
		_sniper.position.x = _sniper_rest.x + 0.045 * k
		# Fogonazo
		if _flash.visible:
			_flash.scale = Vector3.ONE * (0.78 + 1.15 * clampf(u / 0.075, 0.0, 1.0))
			if u >= 0.075:
				_flash.visible = false
		# Trazadora
		if _tracer.visible:
			var mp: Vector3 = _muzzle.global_position
			var a: Vector2 = _project_to_z(mp, TRACER_Z)
			var b: Vector2 = _project_to_z(TARGET_POS, TRACER_Z)
			var d: Vector2 = b - a
			_tracer.position = Vector3((a.x + b.x) * 0.5, (a.y + b.y) * 0.5, TRACER_Z)
			_tracer.rotation.z = d.angle()
			_tracer.scale = Vector3(maxf(d.length(), 0.01), 1.0, 1.0)
			if u >= 0.058:
				_tracer.visible = false
		if _hit_pending and u >= SHOT_DELAY:
			_hit_pending = false
			_do_hit()
		if u > 0.95:
			_fire_t = -1.0
			_rifle.position = _rifle_rest
			_rifle.rotation.z = deg_to_rad(164.0)
			_sniper.rotation.z = 0.0
			_sniper.position.x = _sniper_rest.x

	_update_fx(delta)
