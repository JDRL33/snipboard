extends Node3D
## Escenario 3D del modo 1 jugador, estilo FPS: plaza de carton recorrible en
## primera persona, con coberturas, muros de cajas, pueblo de fondo y bots
## recortables que deambulan, avisan con "!" y disparan.
## La camara vive aqui; game.gd mueve al jugador y controla su orientacion
## (yaw/pitch), el FOV y la colision.

signal bot_eliminated(points: int, headshot: bool)
signal bot_fired(hit: bool, origin: Vector3)

const ArtScript = preload("res://art.gd")

const EYE_HEIGHT := 1.62
const FOV_NORMAL := 72.0
const FOV_SCOPE := 16.0
const BOT_SCALE := 1.12
const BOT_HIDE_Y := -2.35
const PLAYER_START := Vector3(0.0, 0.0, 6.6)
const PLAYER_RADIUS := 0.42
const BOUNDS_MIN_X := -10.7
const BOUNDS_MAX_X := 10.7
const BOUNDS_MIN_Z := -9.3
const BOUNDS_MAX_Z := 8.3

const BOT_NAMES := ["RECLUTA", "VERDE", "SARGENTO", "CAPITÁN"]

const ST_RISING := 1
const ST_ROAM := 2
const ST_HIT := 3
const ST_GONE := 4

const OLIVE_FAR := Color("b3c08c")
const OLIVE_MID := Color("8fa965")

const COVERS := [
	{"kind": "crate", "x": -4.7, "z": 2.1, "w": 2.15, "h": 1.16, "d": 1.0, "label": "FRÁGIL"},
	{"kind": "barrels", "x": 4.6, "z": 1.1, "h": 1.08},
	{"kind": "crate", "x": 0.3, "z": -1.7, "w": 2.35, "h": 1.22, "d": 1.05, "label": "SNIP"},
	{"kind": "crate", "x": -8.1, "z": -3.6, "w": 2.0, "h": 1.1, "d": 0.95, "label": ""},
	{"kind": "barrels", "x": -2.3, "z": -5.3, "h": 1.08},
	{"kind": "crate", "x": 6.9, "z": -4.0, "w": 2.1, "h": 1.15, "d": 0.95, "label": ""},
	{"kind": "barrels", "x": 8.2, "z": -7.3, "h": 1.08},
	{"kind": "crate", "x": -4.3, "z": -7.8, "w": 2.0, "h": 1.1, "d": 0.95, "label": ""},
	{"kind": "crate", "x": 2.0, "z": -7.2, "w": 1.9, "h": 1.05, "d": 0.9, "label": ""},
	{"kind": "crate", "x": 9.2, "z": 4.4, "w": 1.6, "h": 1.0, "d": 0.95, "label": "SNIP"},
	{"kind": "barrels", "x": -9.5, "z": 4.6, "h": 1.08},
	{"kind": "crate", "x": -8.3, "z": 7.1, "w": 1.7, "h": 1.0, "d": 0.9, "label": ""},
]

var art: Node
var cam: Camera3D
var rng := RandomNumberGenerator.new()

# Estado del jugador (lo actualiza game.gd cada fotograma)
var player_pos := PLAYER_START
var player_moving := 0.0

# Ajustes de dificultad (game.gd los modifica durante la partida)
var bots_enabled := false
var qa_freeze := false
var max_active := 2
var spawn_delay := 1.1
var roam_time := 6.2
var bot_hit_chance := 0.26
var bot_first_shot := 1.55

var _t := 0.0
var _spawn_cd := 0.8
var _bots: Array = []
var _fx: Array = []
var _clouds: Array = []
var _rotor: Node3D
var _vm: Node3D
var _vm_rest := Vector3.ZERO
var _vm_bob := Vector3.ZERO
var _vm_flash: Node3D
var _vm_flash_t := -1.0
var _recoil := 0.0
var _bunting_nodes: Array = []
var _obstacles: Array = []


func _ready() -> void:
	rng.seed = 20260101
	art = ArtScript.new()
	_build_environment()
	_build_sky()
	_build_backdrop()
	_build_bunting()
	_build_covers()
	_build_props()
	_build_perimeter()
	_build_camera()
	_build_viewmodel()
	reset_round()


func _process(delta: float) -> void:
	if qa_freeze:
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
		var n: Node3D = b.node
		if is_instance_valid(n):
			n.queue_free()
	_bots.clear()
	for f in _fx:
		var fn: Node = f.node
		if is_instance_valid(fn):
			fn.queue_free()
	_fx.clear()
	player_pos = PLAYER_START
	player_moving = 0.0
	_vm_bob = Vector3.ZERO
	_spawn_cd = 0.8
	_t = 0.0
	bots_enabled = true
	qa_freeze = false
	max_active = 2
	spawn_delay = 1.1
	roam_time = 6.2
	bot_hit_chance = 0.26
	bot_first_shot = 1.55
	if cam:
		cam.fov = FOV_NORMAL


func set_zoom(amount: float) -> void:
	if cam:
		cam.fov = lerpf(FOV_NORMAL, FOV_SCOPE, clampf(amount, 0.0, 1.0))


func set_viewmodel_visible(on: bool) -> void:
	if _vm:
		_vm.visible = on


func set_motion(bob_phase: float, move_amt: float) -> void:
	_vm_bob = Vector3(sin(bob_phase) * 0.018, -absf(sin(bob_phase)) * 0.022, 0.0) * clampf(move_amt, 0.0, 1.0)


func active_bot_count() -> int:
	var n := 0
	for b in _bots:
		if int(b.state) == ST_ROAM or int(b.state) == ST_RISING:
			n += 1
	return n


func active_bot() -> Dictionary:
	# Primer bot visible y con linea de vision libre (para el piloto de QA)
	var eye := player_pos + Vector3(0.0, EYE_HEIGHT, 0.0)
	for b in _bots:
		if int(b.state) != ST_ROAM:
			continue
		var node: Node3D = b.node
		var origin := Vector3(node.position.x, node.position.y + 1.3 * BOT_SCALE, node.position.z)
		if _has_los(origin, eye):
			return b
	return {}


func resolve_position(pos: Vector3, radius: float) -> Vector3:
	# Colision circulo (jugador) contra limites y coberturas.
	var x: float = clampf(pos.x, BOUNDS_MIN_X + radius, BOUNDS_MAX_X - radius)
	var z: float = clampf(pos.z, BOUNDS_MIN_Z + radius, BOUNDS_MAX_Z - radius)
	for pass_i in 2:
		for o in _obstacles:
			var kind: String = str(o.kind)
			if kind == "box":
				var cx: float = float(o.x)
				var cz: float = float(o.z)
				var hw: float = float(o.hw) + radius
				var hd: float = float(o.hd) + radius
				var dx: float = x - cx
				var dz: float = z - cz
				if absf(dx) < hw and absf(dz) < hd:
					var px: float = hw - absf(dx)
					var pz: float = hd - absf(dz)
					if px < pz:
						x = cx + (hw if dx >= 0.0 else -hw)
					else:
						z = cz + (hd if dz >= 0.0 else -hd)
			else:
				var ccx: float = float(o.x)
				var ccz: float = float(o.z)
				var rr: float = float(o.r) + radius
				var vx: float = x - ccx
				var vz: float = z - ccz
				var dist: float = sqrt(vx * vx + vz * vz)
				if dist < rr:
					if dist < 0.0001:
						x = ccx + rr
					else:
						x = ccx + vx / dist * rr
						z = ccz + vz / dist * rr
	x = clampf(x, BOUNDS_MIN_X + radius, BOUNDS_MAX_X - radius)
	z = clampf(z, BOUNDS_MIN_Z + radius, BOUNDS_MAX_Z - radius)
	return Vector3(x, pos.y, z)


func _point_blocked(x: float, z: float, margin: float, check_bounds: bool = true) -> bool:
	if check_bounds:
		if x < BOUNDS_MIN_X + margin or x > BOUNDS_MAX_X - margin or z < BOUNDS_MIN_Z + margin or z > BOUNDS_MAX_Z - margin:
			return true
	for o in _obstacles:
		if str(o.kind) == "box":
			if absf(x - float(o.x)) < float(o.hw) + margin and absf(z - float(o.z)) < float(o.hd) + margin:
				return true
		else:
			if Vector2(x - float(o.x), z - float(o.z)).length() < float(o.r) + margin:
				return true
	return false


func _has_los(a: Vector3, b: Vector3) -> bool:
	# True si el segmento a->b no lo corta ninguna cobertura por debajo de su altura.
	var dx: float = b.x - a.x
	var dz: float = b.z - a.z
	var dy: float = b.y - a.y
	var len2: float = dx * dx + dz * dz
	if len2 < 0.0001:
		return true
	for o in _obstacles:
		var oh: float = float(o.h)
		if str(o.kind) == "box":
			var cx: float = float(o.x)
			var cz: float = float(o.z)
			var hw: float = float(o.hw)
			var hd: float = float(o.hd)
			var tmin := 0.0
			var tmax := 1.0
			if absf(dx) < 0.00001:
				if absf(a.x - cx) > hw:
					continue
			else:
				var t1: float = (cx - hw - a.x) / dx
				var t2: float = (cx + hw - a.x) / dx
				if t1 > t2:
					var tmp: float = t1
					t1 = t2
					t2 = tmp
				tmin = maxf(tmin, t1)
				tmax = minf(tmax, t2)
			if tmin > tmax:
				continue
			if absf(dz) < 0.00001:
				if absf(a.z - cz) > hd:
					continue
			else:
				var t3: float = (cz - hd - a.z) / dz
				var t4: float = (cz + hd - a.z) / dz
				if t3 > t4:
					var tmp2: float = t3
					t3 = t4
					t4 = tmp2
				tmin = maxf(tmin, t3)
				tmax = minf(tmax, t4)
			if tmin <= tmax and tmax >= 0.0 and tmin <= 1.0:
				var th: float = clampf(tmin, 0.0, 1.0)
				var yy: float = a.y + dy * th
				if yy < oh:
					return false
		else:
			var ccx: float = float(o.x)
			var ccz: float = float(o.z)
			var rr: float = float(o.r)
			var fx: float = a.x - ccx
			var fz: float = a.z - ccz
			var bb: float = 2.0 * (fx * dx + fz * dz)
			var cc: float = fx * fx + fz * fz - rr * rr
			var disc: float = bb * bb - 4.0 * len2 * cc
			if disc < 0.0:
				continue
			var sq: float = sqrt(disc)
			var t0: float = (-bb - sq) / (2.0 * len2)
			if t0 < 0.0:
				t0 = (-bb + sq) / (2.0 * len2)
			if t0 >= 0.0 and t0 <= 1.0:
				var y2: float = a.y + dy * t0
				if y2 < oh:
					return false
	return true


func _ray_sphere(o: Vector3, d: Vector3, c: Vector3, r: float) -> float:
	var oc: Vector3 = o - c
	var b: float = oc.dot(d)
	var cc: float = oc.dot(oc) - r * r
	var disc: float = b * b - cc
	if disc < 0.0:
		return -1.0
	var sq: float = sqrt(disc)
	var t: float = -b - sq
	if t < 0.15:
		t = -b + sq
	return t if t >= 0.15 else -1.0


func _ray_cyl_y(o: Vector3, d: Vector3, cx: float, cz: float, r: float, y0: float, y1: float) -> float:
	var ox: float = o.x - cx
	var oz: float = o.z - cz
	var a: float = d.x * d.x + d.z * d.z
	if a < 0.000001:
		return -1.0
	var b: float = 2.0 * (ox * d.x + oz * d.z)
	var c: float = ox * ox + oz * oz - r * r
	var disc: float = b * b - 4.0 * a * c
	if disc < 0.0:
		return -1.0
	var sq: float = sqrt(disc)
	var t0: float = (-b - sq) / (2.0 * a)
	var t1: float = (-b + sq) / (2.0 * a)
	for t in [t0, t1]:
		if t < 0.15:
			continue
		var y: float = o.y + d.y * t
		if y >= y0 and y <= y1:
			return t
	return -1.0


func _bot_name(b: Dictionary) -> String:
	return BOT_NAMES[int(b.variant) % BOT_NAMES.size()]


func player_fire(spread_deg: float = 0.0) -> Dictionary:
	# Dispara desde el centro de la vista (rayo de la camara) contra los bots.
	# spread_deg > 0 dispersa el disparo (disparo sin mira / en movimiento).
	_recoil = 1.0
	if _vm_flash:
		_vm_flash.visible = true
		_vm_flash_t = 0.0
		_vm_flash.rotation.z = rng.randf_range(0.0, TAU)
	var o: Vector3 = cam.global_position
	var basis: Basis = cam.global_transform.basis
	var d: Vector3 = (-basis.z).normalized()
	if spread_deg > 0.01:
		var sy: float = deg_to_rad(rng.randf_range(-spread_deg, spread_deg))
		var sp: float = deg_to_rad(rng.randf_range(-spread_deg, spread_deg))
		d = d.rotated(basis.x, sp).rotated(basis.y, sy).normalized()
	var best_t := 100000.0
	var best: Dictionary = {}
	for b in _bots:
		var st: int = int(b.state)
		if st != ST_ROAM and st != ST_RISING:
			continue
		var node: Node3D = b.node
		var base_y: float = node.position.y
		if base_y < -1.0:
			continue
		var s: float = BOT_SCALE
		var bx: float = node.position.x
		var bz: float = node.position.z
		var target: Node3D = b.target
		var hop: float = target.position.y
		# Cabeza (esfera)
		var hc := Vector3(bx, base_y + hop + 1.67 * s, bz)
		var th: float = _ray_sphere(o, d, hc, 0.36 * s)
		if th >= 0.0 and th < best_t:
			best_t = th
			best = {"bot": b, "head": true}
		# Cuerpo (cilindro vertical)
		var y0: float = base_y + hop + 0.30 * s
		var y1: float = base_y + hop + 1.45 * s
		var tb: float = _ray_cyl_y(o, d, bx, bz, 0.47 * s, y0, y1)
		if tb >= 0.0 and tb < best_t:
			best_t = tb
			best = {"bot": b, "head": false}
	if best.is_empty():
		return {"hit": false, "headshot": false, "points": 0, "pos": Vector3.ZERO, "name": ""}
	var hit_pos: Vector3 = o + d * best_t
	if not _has_los(o, hit_pos):
		return {"hit": false, "headshot": false, "points": 0, "pos": Vector3.ZERO, "name": ""}
	var bot: Dictionary = best.bot
	var head: bool = bool(best.head)
	var pts: int = 150 if head else 100
	var bname: String = _bot_name(bot)
	_kill_bot(bot, head, hit_pos)
	return {"hit": true, "headshot": head, "points": pts, "pos": hit_pos, "name": bname}


func qa_spawn(pts: Array) -> void:
	# Coloca bots quietos en puntos concretos: [{x, z, variant}]
	qa_freeze = true
	for p in pts:
		var b: Dictionary = spawn_bot(Vector3(float(p.get("x", 0.0)), 0.0, float(p.get("z", 0.0))), int(p.get("variant", -1)), true)
		if not b.is_empty():
			b.state = ST_ROAM
			b.timer = 999.0
			b.fire_t = 999.0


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
	art.box(Vector3(100, 0.2, 80), art.board(Color("8fa65c"), {"tex": "board", "uv": 9.0, "outline": 0.0}), Vector3(0, -0.1, -9.0), Vector3.ZERO, self, "Ground")


func _build_sky() -> void:
	var sky: MeshInstance3D = art.quad(Vector2(130, 60), art.textured_unshaded(art.tex("sky")), Vector3(0, 11.0, -37.0), Vector3.ZERO, self, "Sky")
	sky.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Sol por capas
	var sx := 13.5
	var sy := 10.5
	art.cutout(art.circle_points(4.5, Vector2.ZERO, 48), 0.05, Color("fbe0ae"), Vector3(sx, sy, -36.0), Vector3.ZERO, self, 0.0, {"tex": "paper"})
	art.cutout(art.circle_points(3.25, Vector2.ZERO, 44), 0.06, Color("f7bd4f"), Vector3(sx, sy, -35.8), Vector3.ZERO, self, 0.0, {"tex": "paper"})
	art.cutout(art.circle_points(2.4, Vector2.ZERO, 40), 0.06, Color("ffe29a"), Vector3(sx, sy, -35.6), Vector3.ZERO, self, 0.0, {"tex": "paper"})

	var data := [
		[Vector3(-11.0, 15.0, -34.0), 5.2, Color("fff1da"), 0.55, 0.07, 0.0],
		[Vector3(2.0, 18.5, -33.0), 6.0, Color("ffe9cc"), 0.6, 0.055, 1.7],
		[Vector3(-25.0, 12.0, -31.0), 4.6, Color("fff1da"), 0.5, 0.08, 3.1],
		[Vector3(29.0, 13.0, -33.0), 5.4, Color("ffe9cc"), 0.6, 0.06, 4.4],
		[Vector3(10.0, 22.0, -35.0), 4.0, Color("fff1da"), 0.45, 0.09, 5.2],
	]
	for d in data:
		var p: Vector3 = d[0]
		var c: Node3D = art.make_cloud(float(d[1]), d[2] as Color)
		c.position = p
		add_child(c)
		_clouds.append({"node": c, "x": p.x, "y": p.y, "amp": float(d[3]), "speed": float(d[4]), "phase": float(d[5])})


func _ridge_y(base_y: float, peaks: Array, x: float) -> float:
	var y: float = base_y
	for pk in peaks:
		var d: float = absf(x - float(pk[0])) / float(pk[2])
		if d < 1.0:
			y = maxf(y, base_y + float(pk[1]) * pow(cos(d * PI * 0.5), 0.9))
	return y


func _build_hill(z: float, tint: Color, base_y: float, peaks: Array, width: float, depth: float, edge: float) -> void:
	var half_w: float = width * 0.5
	var samples := 140
	var pts := PackedVector2Array()
	for i in samples + 1:
		var x: float = lerpf(-half_w, half_w, float(i) / float(samples))
		pts.append(Vector2(x, _ridge_y(base_y, peaks, x)))
	pts.append(Vector2(half_w, -2.0))
	pts.append(Vector2(-half_w, -2.0))
	art.cutout(pts, depth, tint, Vector3(0, 0, z), Vector3.ZERO, self, edge, {"tex": "board", "uv": 0.85})


func _build_backdrop() -> void:
	# Colinas lejanas
	var far_peaks := [[-36.0, 9.3, 15.0], [-16.5, 7.2, 12.0], [1.5, 5.4, 10.5], [18.7, 8.1, 12.7], [37.5, 9.6, 15.0]]
	_build_hill(-30.0, OLIVE_FAR, 0.6, far_peaks, 135.0, 0.25, 0.10)
	# Colinas medias
	var mid_peaks := [[-30.0, 8.4, 12.7], [-13.5, 6.3, 9.7], [3.7, 4.8, 9.0], [17.2, 6.6, 9.7], [33.0, 8.7, 12.0]]
	_build_hill(-22.0, OLIVE_MID, 0.2, mid_peaks, 110.0, 0.26, 0.10)

	# Pinos detras de las casas
	var pines_back := [
		[-23.0, -19.0, 7.2, Color("6e8a55")], [-19.5, -18.4, 6.0, Color("7d9660")],
		[-14.0, -18.6, 6.8, Color("6e8a55")], [-9.0, -18.4, 5.8, Color("7d9660")],
		[0.6, -18.8, 6.4, Color("6e8a55")], [9.2, -18.6, 6.6, Color("7d9660")],
		[14.0, -18.2, 5.8, Color("6e8a55")], [19.6, -18.8, 7.0, Color("7d9660")],
		[23.2, -18.5, 7.4, Color("6e8a55")],
	]
	for p in pines_back:
		var pine: Node3D = art.make_pine(float(p[2]), p[3] as Color)
		pine.position = Vector3(float(p[0]), 0.0, float(p[1]))
		add_child(pine)

	# Molino de viento detras, a la izquierda
	var wm: Node3D = art.make_windmill(7.4)
	wm.position = Vector3(-18.6, -0.2, -17.8)
	add_child(wm)
	_rotor = wm.get_node("Rotor")

	# Casas de carton del pueblo (mas grandes y al fondo)
	var houses := [
		# x, ancho, alto, pared, tejado, alto_tejado, estilo
		[-18.0, 3.9, 3.5, art.KRAFT_DARK, art.RED, 1.3, 0],
		[-13.9, 3.8, 4.55, art.CREAM, art.TEAL, 1.5, 1],
		[-9.6, 4.35, 3.8, art.KRAFT, art.MUSTARD, 1.24, 2],
		[-5.1, 4.2, 4.95, art.PAPER, art.RED, 1.56, 0],
		[-0.6, 4.35, 3.65, art.KRAFT_LIGHT, art.TEAL, 1.3, 1],
		[4.1, 4.5, 4.3, art.KRAFT, art.RED, 1.37, 2],
		[8.7, 3.9, 3.65, art.CREAM, art.MUSTARD, 1.43, 0],
		[13.1, 4.35, 4.55, art.KRAFT_DARK, art.TEAL, 1.5, 1],
		[17.8, 3.9, 3.4, art.KRAFT, art.RED, 1.24, 2],
	]
	for i in houses.size():
		var h: Array = houses[i]
		_house(float(h[0]), float(h[1]), float(h[2]), h[3] as Color, h[4] as Color, float(h[5]), int(h[6]), i)
	# Torre del reloj en la casa central izquierda
	_clock(-4.6, 6.75, -15.05, 1.3)

	# Cerca de estacas tras los muros
	_picket_fence(-21.0, 21.0, -12.3, 2.05)

	# Pinos en los laterales, fuera de la plaza
	for p in [[-15.6, -7.2, 4.4, "5f7d43"], [-15.2, 1.4, 3.4, "6b8b4b"], [15.6, -7.6, 4.6, "5f7d43"], [15.4, 1.0, 3.2, "6b8b4b"]]:
		var pine2: Node3D = art.make_pine(float(p[2]), Color(str(p[3])))
		pine2.position = Vector3(float(p[0]), 0.0, float(p[1]))
		add_child(pine2)


func _house(x: float, w: float, h: float, wall: Color, roof: Color, roof_h: float, style: int, idx: int) -> void:
	var z := -15.5
	var body: PackedVector2Array = art.rounded_rect_points(x - w * 0.5, 0.0, x + w * 0.5, h, 0.09, 2)
	art.cutout(body, 0.4, wall, Vector3(0, 0, z), Vector3.ZERO, self, 0.085, {"tex": "board", "uv": 0.8})
	# Tejado triangular desalineado a proposito
	var peak_x: float = x + (0.62 if style == 1 else (-0.55 if style == 2 else 0.0))
	var roof_pts := PackedVector2Array([
		Vector2(x - w * 0.5 - 0.38, h - 0.08),
		Vector2(x + w * 0.5 + 0.38, h - 0.08),
		Vector2(peak_x, h + roof_h),
	])
	art.cutout(roof_pts, 0.44, roof, Vector3(0, 0, z + 0.07), Vector3.ZERO, self, 0.09, {"tex": "paper"})
	# Chimenea
	if idx % 3 == 1:
		art.cutout(art.rect_points(x + w * 0.22, h + roof_h * 0.35, x + w * 0.22 + 0.44, h + roof_h * 0.35 + 0.84), 0.36, art.KRAFT_DEEP, Vector3(0, 0, z - 0.06), Vector3.ZERO, self, 0.06)
		art.cutout(art.rect_points(x + w * 0.22 - 0.07, h + roof_h * 0.35 + 0.84, x + w * 0.22 + 0.51, h + roof_h * 0.35 + 1.0), 0.44, art.KRAFT_LIGHT, Vector3(0, 0, z - 0.05), Vector3.ZERO, self, 0.055)
	# Ventanas
	var cols: int = 2 if w >= 3.8 else 1
	var lit: bool = idx % 2 == 0
	for r in 2:
		for c in cols:
			var wy: float = h * (0.44 if r == 0 else 0.70)
			if wy > h - 0.7:
				continue
			var wx: float = x + (float(c) - float(cols - 1) * 0.5) * (w * 0.52)
			if r == 0 and c == 0:
				continue
			_window(wx, wy, z + 0.18, lit, 1.3)
	# Puerta
	var dx: float = x - w * 0.18
	art.cutout(art.rounded_rect_points(dx - 0.36, 0.0, dx + 0.36, 1.22, 0.15, 3), 0.08, art.KRAFT_DEEP, Vector3(0, 0, z + 0.2), Vector3.ZERO, self, 0.05, {"tex": "paper"})
	art.cutout(art.circle_points(0.06, Vector2(dx + 0.2, 0.64), 10), 0.05, art.MUSTARD, Vector3(0, 0, z + 0.25), Vector3.ZERO, self, 0.022, {"tex": "paper"})
	# Toldo sobre la puerta
	art.cutout(PackedVector2Array([Vector2(dx - 0.56, 1.46), Vector2(dx + 0.56, 1.46), Vector2(dx + 0.45, 1.22), Vector2(dx - 0.45, 1.22)]), 0.06, roof, Vector3(0, 0, z + 0.21), Vector3.ZERO, self, 0.045, {"tex": "paper"})


func _window(wx: float, wy: float, z: float, lit: bool, k: float = 1.0) -> void:
	var ww: float = 0.46 * k
	var wh: float = 0.58 * k
	art.cutout(art.rounded_rect_points(wx - ww * 0.5, wy - wh * 0.5, wx + ww * 0.5, wy + wh * 0.5, 0.05 * k, 2), 0.05, art.INK, Vector3(0, 0, z), Vector3.ZERO, self, 0.03 * k)
	var pane: Color = Color("ffd979") if lit else Color("9fc3c0")
	art.cutout(art.rect_points(wx - ww * 0.36, wy - wh * 0.36, wx + ww * 0.36, wy + wh * 0.36), 0.04, pane, Vector3(0, 0, z + 0.04), Vector3.ZERO, self, 0.0, {"tex": "paper"})
	art.cutout(art.rect_points(wx - 0.025 * k, wy - wh * 0.36, wx + 0.025 * k, wy + wh * 0.36), 0.04, art.INK, Vector3(0, 0, z + 0.07), Vector3.ZERO, self, 0.0)
	art.cutout(art.rect_points(wx - ww * 0.36, wy - 0.025 * k, wx + ww * 0.36, wy + 0.025 * k), 0.04, art.INK, Vector3(0, 0, z + 0.075), Vector3.ZERO, self, 0.0)
	# Alfefizar
	art.cutout(art.rect_points(wx - ww * 0.5 - 0.09 * k, wy - wh * 0.5 - 0.12 * k, wx + ww * 0.5 + 0.09 * k, wy - wh * 0.5 - 0.02 * k), 0.07, art.KRAFT_LIGHT, Vector3(0, 0, z + 0.03), Vector3.ZERO, self, 0.03 * k, {"tex": "paper"})


func _clock(x: float, y: float, z: float, k: float = 1.0) -> void:
	art.cutout(art.circle_points(0.62 * k, Vector2(x, y), 30), 0.14, art.INK, Vector3(0, 0, z), Vector3.ZERO, self, 0.05)
	art.cutout(art.circle_points(0.53 * k, Vector2(x, y), 30), 0.07, art.CREAM, Vector3(0, 0, z + 0.07), Vector3.ZERO, self, 0.0, {"tex": "paper"})
	art.cutout(art.rect_points(x - 0.035 * k, y, x + 0.035 * k, y + 0.38 * k), 0.04, art.INK, Vector3(0, 0, z + 0.11), Vector3.ZERO, self, 0.0)
	art.cutout(art.rotated_rect_points(Vector2(x + 0.16 * k, y - 0.03 * k), 0.36 * k, 0.07 * k, -12.0), 0.04, art.INK, Vector3(0, 0, z + 0.125), Vector3.ZERO, self, 0.0)
	art.cutout(art.circle_points(0.075 * k, Vector2(x, y), 12), 0.04, art.RED, Vector3(0, 0, z + 0.15), Vector3.ZERO, self, 0.0, {"tex": "paper"})


func _picket_fence(x0: float, x1: float, z: float, h: float) -> void:
	# Cerca de estacas: un solo recorte con dientes
	var pts := PackedVector2Array()
	pts.append(Vector2(x0, 0.0))
	pts.append(Vector2(x0, h - 0.18))
	var count: int = maxi(14, int((x1 - x0) / 0.62))
	for i in count:
		var a: float = lerpf(x0, x1, float(i) / float(count))
		var b: float = lerpf(x0, x1, float(i + 0.78) / float(count))
		pts.append(Vector2(a, h - 0.18))
		pts.append(Vector2((a + b) * 0.5, h))
		pts.append(Vector2(b, h - 0.18))
	pts.append(Vector2(x1, 0.0))
	art.cutout(pts, 0.16, art.KRAFT_LIGHT, Vector3(0, 0, z), Vector3.ZERO, self, 0.05, {"tex": "board", "uv": 0.7})
	# Largueros
	art.cutout(art.rect_points(x0 - 0.08, 0.42, x1 + 0.08, 0.58), 0.2, art.KRAFT_DARK, Vector3(0, 0, z + 0.035), Vector3.ZERO, self, 0.04)
	art.cutout(art.rect_points(x0 - 0.08, 0.95, x1 + 0.08, 1.09), 0.2, art.KRAFT_DARK, Vector3(0, 0, z + 0.035), Vector3.ZERO, self, 0.04)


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
	var n := 44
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
		var tri := PackedVector2Array([p + Vector2(-0.25, -0.01), p + Vector2(0.25, -0.01), p + Vector2(0.0, -0.58)])
		var flag: MeshInstance3D = art.cutout(tri, 0.04, col, Vector3(0, 0, z + 0.06), Vector3.ZERO, self, 0.045, {"tex": "paper"})
		_bunting_nodes.append({"node": flag, "phase": rng_f.randf_range(0.0, TAU)})


func _build_bunting() -> void:
	# Postes y guirnaldas: una al fondo y otra cruzando la plaza por lo alto
	for px in [-11.6, 11.6]:
		for pz in [-10.2, 1.0]:
			var zoff := -0.04 if pz < 0.0 else 0.04
			art.cutout(art.rounded_rect_points(px - 0.13, 0.0, px + 0.13, 5.7, 0.05, 3), 0.22, art.KRAFT_DARK, Vector3(0, 0, pz + zoff), Vector3.ZERO, self, 0.06)
			art.cutout(art.circle_points(0.24, Vector2(px, 5.76), 16), 0.24, art.MUSTARD, Vector3(0, 0, pz + zoff + 0.02), Vector3.ZERO, self, 0.055, {"tex": "paper"})
	_bunting_line(-11.6, 5.5, 11.6, 5.5, -10.2, 0.95, 19, 0)
	_bunting_line(-11.6, 5.45, 11.6, 5.45, 1.0, 1.15, 21, 1)


func _build_covers() -> void:
	for i in COVERS.size():
		var c: Dictionary = COVERS[i]
		var x: float = float(c.x)
		var z: float = float(c.z)
		if str(c.kind) == "crate":
			var w: float = float(c.w)
			var h: float = float(c.h)
			var d: float = float(c.d)
			var label: String = str(c.get("label", ""))
			var tint: Color = art.KRAFT if i % 3 == 0 else (art.KRAFT_LIGHT if i % 3 == 1 else art.KRAFT_DARK)
			art.add_crate(self, Vector3(x, 0.0, z), Vector3(w, h, d), tint, label, 0.0)
			# Cajita decorativa al lado (tambien es obstaculo)
			var sx: float = x + w * 0.5 + 0.46
			var sz: float = z + 0.26
			var srot: float = 7.0 if i % 2 == 0 else -6.0
			art.add_crate(self, Vector3(sx, 0.0, sz), Vector3(0.64, 0.58, 0.6), art.KRAFT_DARK if i % 2 == 0 else art.KRAFT, "", srot)
			art.make_can_decor(self, Vector3(x - w * 0.2, h, z - 0.05), art.RED if i % 2 == 0 else art.TEAL, 1.0)
			_obstacles.append({"kind": "box", "x": x, "z": z, "hw": w * 0.5, "hd": d * 0.5, "h": h})
			_obstacles.append({"kind": "box", "x": sx, "z": sz, "hw": 0.38, "hd": 0.36, "h": 0.58})
			art.blob_shadow(self, Vector3(x, 0.015, z), w * 1.3, d * 1.85, 0.4)
		else:
			var hh: float = float(c.get("h", 1.08))
			for bx in [-0.56, 0.56]:
				var bx0: float = x + bx
				var mat: ShaderMaterial = art.board(art.KRAFT_DARK if bx < 0.0 else art.KRAFT, {"tex": "board", "uv": 1.4})
				art.cyl(0.52, hh, mat, Vector3(bx0, hh * 0.5, z), Vector3.ZERO, self, "Barrel")
				for hy in [0.24, 0.76]:
					art.cyl(0.535, 0.07, art.board(art.KRAFT_DEEP, {"outline": 0.0, "tex": "paper"}), Vector3(bx0, hh * hy, z), Vector3.ZERO, self)
				art.cyl(0.38, 0.03, art.board(art.KRAFT_LIGHT, {"outline": 0.0, "tex": "paper"}), Vector3(bx0, hh + 0.015, z), Vector3.ZERO, self)
				art.make_can_decor(self, Vector3(bx0, hh + 0.03, z), art.MUSTARD if bx < 0.0 else art.RED, 0.9)
				_obstacles.append({"kind": "circle", "x": bx0, "z": z, "r": 0.54, "h": hh})
			art.blob_shadow(self, Vector3(x, 0.015, z), 2.3, 1.35, 0.4)


func _build_props() -> void:
	# Cartel de "CAMPO DE TIRO" al fondo a la izquierda
	var sign := Node3D.new()
	sign.position = Vector3(-9.6, 0.0, -9.0)
	add_child(sign)
	art.cutout(art.rect_points(-0.09, 0.0, 0.09, 2.6), 0.14, art.KRAFT_DEEP, Vector3.ZERO, Vector3.ZERO, sign, 0.05)
	art.cutout(art.rounded_rect_points(-1.45, 1.95, 1.45, 3.0, 0.1, 3), 0.14, art.KRAFT_LIGHT, Vector3(0, 0, 0.05), Vector3.ZERO, sign, 0.06, {"tex": "paper"})
	art.stamp(sign, "CAMPO DE TIRO", Vector3(0.0, 2.48, 0.15), 0.27, art.INK)

	# Latas y cajas pequenas sueltas junto a los muros
	art.add_crate(self, Vector3(-10.0, 0.0, -8.4), Vector3(0.84, 0.68, 0.74), art.KRAFT_DARK, "", 12.0)
	art.make_can_decor(self, Vector3(-10.0, 0.68, -8.4), art.MUSTARD)
	art.add_crate(self, Vector3(10.0, 0.0, -8.6), Vector3(0.8, 0.62, 0.72), art.KRAFT, "", -9.0)
	art.make_can_decor(self, Vector3(10.0, 0.62, -8.6), art.TEAL)
	for p in [[-6.2, 8.0, "RED"], [6.9, 7.7, "TEAL"], [-0.6, 7.9, "MUSTARD"]]:
		art.make_can_decor(self, Vector3(float(p[0]), 0.0, float(p[1])), art.get(str(p[2])), 1.0)


func _build_perimeter() -> void:
	# Muros de cajas de carton alrededor de la plaza
	for i in 11:
		var cx: float = -13.5 + i * 2.7
		var tint: Color = [art.KRAFT, art.KRAFT_LIGHT, art.KRAFT_DARK][i % 3]
		var lbl: String = "SNIP" if i % 4 == 1 else ("FRÁGIL" if i % 4 == 3 else "")
		art.add_crate(self, Vector3(cx, 0.0, -11.4 + (0.12 if i % 2 == 0 else -0.05)), Vector3(2.62, 1.78 + (0.18 if i % 3 == 1 else 0.0), 0.95), tint, lbl, 0.0)
	for side in [-1.0, 1.0]:
		var wx: float = 12.6 * side
		for i in 8:
			var cz: float = -9.6 + i * 2.72
			var tint2: Color = [art.KRAFT_LIGHT, art.KRAFT, art.KRAFT_DARK][i % 3]
			art.add_crate(self, Vector3(wx + (0.1 * side if i % 2 == 0 else 0.0), 0.0, cz), Vector3(2.62, 1.62 + (0.2 if i % 3 == 2 else 0.0), 0.95), tint2, "", 90.0)
	for i in 10:
		var cx2: float = -12.2 + i * 2.72
		art.add_crate(self, Vector3(cx2, 0.0, 10.6), Vector3(2.64, 1.72, 0.95), [art.KRAFT, art.KRAFT_DARK, art.KRAFT_LIGHT][i % 3], "", 0.0)


func _build_camera() -> void:
	cam = Camera3D.new()
	cam.name = "PlayerCamera"
	cam.position = PLAYER_START + Vector3(0.0, EYE_HEIGHT, 0.0)
	cam.rotation_degrees = Vector3(-2.0, 0.0, 0.0)
	cam.fov = FOV_NORMAL
	cam.near = 0.08
	cam.far = 160.0
	add_child(cam)
	cam.make_current()


func _build_viewmodel() -> void:
	# Rifle de carton en primera persona, al estilo FPS clasico: asoma por la
	# esquina inferior derecha apuntando en diagonal hacia la mira. Reutiliza
	# el rifle del franco (el diseno aprobado).
	_vm = Node3D.new()
	_vm.name = "ViewModel"
	_vm.position = Vector3(0.56, -0.42, -1.10)
	_vm.rotation_degrees.z = -30.0
	_vm.scale = Vector3.ONE * 0.34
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
func _random_spawn_point() -> Vector3:
	var best := Vector3(0.0, 0.0, -4.0)
	for tries in 40:
		var x: float = rng.randf_range(-9.8, 9.8)
		var z: float = rng.randf_range(-8.4, 5.4)
		if _point_blocked(x, z, 0.95, true):
			continue
		var dist: float = Vector2(x - player_pos.x, z - player_pos.z).length()
		if dist < 6.2 or dist > 17.5:
			continue
		if not _has_los(Vector3(x, 1.5, z), player_pos + Vector3(0.0, EYE_HEIGHT, 0.0)):
			continue
		return Vector3(x, 0.0, z)
	# Sin sitio ideal: cualquiera libre a una distancia razonable
	for tries in 40:
		var x2: float = rng.randf_range(-9.8, 9.8)
		var z2: float = rng.randf_range(-8.4, 5.4)
		if _point_blocked(x2, z2, 0.95, true):
			continue
		if Vector2(x2 - player_pos.x, z2 - player_pos.z).length() < 5.5:
			continue
		return Vector3(x2, 0.0, z2)
	return best


func spawn_bot(point: Vector3 = Vector3.INF, variant: int = -1, instant: bool = false) -> Dictionary:
	var p: Vector3 = point
	if p == Vector3.INF:
		p = _random_spawn_point()
	if variant < 0:
		variant = rng.randi_range(0, 3)
	var node := Node3D.new()
	node.name = "Bot"
	add_child(node)
	node.position = Vector3(p.x, 0.0 if instant else BOT_HIDE_Y, p.z)
	var ddx: float = player_pos.x - p.x
	var ddz: float = player_pos.z - p.z
	if absf(ddx) + absf(ddz) > 0.01:
		node.rotation.y = atan2(ddx, ddz)

	var target: Node3D = art.make_target(variant)
	target.name = "Target"
	target.scale = Vector3.ONE * BOT_SCALE
	node.add_child(target)

	# Sombra de contacto
	art.blob_shadow(node, Vector3(0, 0.02, 0.0), 0.85, 0.55, 0.38)

	# Fogonazo del bot
	var flash := Node3D.new()
	flash.position = Vector3(0.42, 1.2, 0.42)
	flash.visible = false
	node.add_child(flash)
	art.cutout(art.star_points(0.42, 0.16, 10, 0.0), 0.04, art.MUSTARD, Vector3.ZERO, Vector3.ZERO, flash, 0.035, {"tex": "paper"})
	art.cutout(art.star_points(0.27, 0.11, 8, 0.35), 0.04, art.CREAM, Vector3(0, 0, 0.04), Vector3.ZERO, flash, 0.0, {"tex": "paper"})

	# Aviso "!" antes de disparar
	var bang := Label3D.new()
	bang.text = "!"
	bang.font = art.font("display")
	bang.font_size = 96
	bang.pixel_size = 0.0062
	bang.modulate = art.RED
	bang.outline_modulate = Color("fff3dc")
	bang.outline_size = 26
	bang.shaded = false
	bang.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	bang.position = Vector3(0.0, 2.62, 0.1)
	bang.visible = false
	node.add_child(bang)

	var b := {
		"node": node,
		"target": target,
		"flash": flash,
		"bang": bang,
		"variant": variant,
		"state": ST_ROAM if instant else ST_RISING,
		"t": 0.0,
		"timer": 999.0 if instant else 0.0,
		"fire_t": 999.0 if instant else bot_first_shot,
		"flash_t": -1.0,
		"tx": p.x,
		"tz": p.z,
		"roam_t": rng.randf_range(0.8, 2.0),
		"walk": rng.randf_range(0.0, TAU),
		"moving": 0.0,
		"no_los_t": 0.0,
	}
	_bots.append(b)
	return b


func _remove_bot(b: Dictionary) -> void:
	var node: Node3D = b.node
	if is_instance_valid(node):
		node.queue_free()
	_bots.erase(b)


func _bot_pick_target(b: Dictionary) -> void:
	var node: Node3D = b.node
	for tries in 12:
		var ang: float = rng.randf_range(0.0, TAU)
		var dist: float = rng.randf_range(1.3, 3.0)
		var nx: float = node.position.x + cos(ang) * dist
		var nz: float = node.position.z + sin(ang) * dist
		if _point_blocked(nx, nz, 0.62, true):
			continue
		if Vector2(nx - player_pos.x, nz - player_pos.z).length() < 4.2:
			continue
		b.tx = nx
		b.tz = nz
		b.roam_t = rng.randf_range(1.3, 2.6)
		return
	b.tx = node.position.x
	b.tz = node.position.z
	b.roam_t = 0.6


func _update_bots(delta: float) -> void:
	var eye: Vector3 = player_pos + Vector3(0.0, EYE_HEIGHT, 0.0)
	if bots_enabled:
		_spawn_cd -= delta
		if _spawn_cd <= 0.0:
			if active_bot_count() < max_active:
				var nb: Dictionary = spawn_bot()
				if not nb.is_empty():
					_spawn_cd = spawn_delay * rng.randf_range(0.85, 1.2)
				else:
					_spawn_cd = 0.3
			else:
				_spawn_cd = 0.3

	for i in range(_bots.size() - 1, -1, -1):
		var b: Dictionary = _bots[i]
		var node: Node3D = b.node
		if not is_instance_valid(node):
			_bots.remove_at(i)
			continue
		var target: Node3D = b.target
		var st: int = int(b.state)
		# Mirar siempre al jugador (recortable que gira sobre su base)
		var ddx: float = player_pos.x - node.position.x
		var ddz: float = player_pos.z - node.position.z
		node.rotation.y = atan2(ddx, ddz)
		if st == ST_RISING:
			b.t = float(b.t) + delta
			var k: float = clampf(float(b.t) / 0.34, 0.0, 1.0)
			var e: float = 1.0 - pow(1.0 - k, 3.0) + 0.08 * sin(k * PI)
			node.position.y = lerpf(BOT_HIDE_Y, 0.0, e)
			if k >= 1.0:
				b.state = ST_ROAM
				b.timer = roam_time * rng.randf_range(0.9, 1.15)
				b.fire_t = bot_first_shot
				b.roam_t = rng.randf_range(0.6, 1.6)
				node.position.y = 0.0
		elif st == ST_ROAM:
			b.timer = float(b.timer) - delta
			b.fire_t = float(b.fire_t) - delta
			var origin := Vector3(node.position.x, 1.35 * BOT_SCALE, node.position.z)
			var los: bool = _has_los(origin, eye)
			var bang: Label3D = b.bang
			if los:
				b.no_los_t = 0.0
			else:
				b.no_los_t = float(b.no_los_t) + delta
				b.fire_t = maxf(float(b.fire_t), 0.55)
				if float(b.no_los_t) > 0.9:
					b.no_los_t = 0.0
					_bot_pick_target(b)
			# Movimiento deambulante
			var moving := false
			if float(b.fire_t) > 0.5 and float(b.no_los_t) <= 0.0:
				b.roam_t = float(b.roam_t) - delta
				if float(b.roam_t) <= 0.0:
					_bot_pick_target(b)
				var tx: float = float(b.tx)
				var tz: float = float(b.tz)
				var mx: float = tx - node.position.x
				var mz: float = tz - node.position.z
				var md: float = sqrt(mx * mx + mz * mz)
				if md > 0.12:
					var step: float = 1.35 * delta
					var nx: float = node.position.x + mx / md * minf(step, md)
					var nz: float = node.position.z + mz / md * minf(step, md)
					if not _point_blocked(nx, nz, 0.56, true):
						node.position.x = nx
						node.position.z = nz
						moving = true
					else:
						b.roam_t = 0.0
			if moving:
				b.walk = float(b.walk) + delta * 9.0
				target.position.y = absf(sin(float(b.walk))) * 0.045
				target.rotation_degrees.z = sin(float(b.walk)) * 2.2
			else:
				target.position.y = move_toward(target.position.y, 0.0, delta * 0.3)
				target.rotation_degrees.z = move_toward(target.rotation_degrees.z, 0.0, delta * 12.0)
			# Aviso y disparo
			if los and float(b.fire_t) <= 0.46 and float(b.fire_t) > 0.0:
				bang.visible = true
				bang.scale = Vector3.ONE * (1.0 + 0.18 * sin(_t * 26.0))
			else:
				bang.visible = false
			if los and float(b.fire_t) <= 0.0:
				b.fire_t = rng.randf_range(1.45, 2.0)
				_bot_fire(b)
			if float(b.timer) <= 0.0:
				bang.visible = false
				b.state = ST_GONE
				b.t = 0.0
				b.timer = 0.34
		elif st == ST_GONE:
			if int(b.timer) == 0:
				# Hundirse en el suelo al retirarse
				b.t = float(b.t) + delta
				var k2: float = clampf(float(b.t) / 0.32, 0.0, 1.0)
				node.position.y = lerpf(0.0, BOT_HIDE_Y, k2 * k2)
				if k2 >= 1.0:
					_remove_bot(b)
					continue
			else:
				b.timer = float(b.timer) - delta
				if float(b.timer) <= 0.0:
					_remove_bot(b)
					continue
		elif st == ST_HIT:
			b.t = float(b.t) + delta
			var k3: float = clampf(float(b.t) / 0.5, 0.0, 1.0)
			var e3: float = k3 * k3
			target.rotation_degrees.x = -78.0 * e3
			target.position.y = 0.05 * e3
			b.bang.visible = false
			if k3 >= 1.0:
				b.state = ST_GONE
				b.timer = 0.42
				b.t = 0.0
		# Fogonazo
		var ft: float = float(b.flash_t)
		if ft >= 0.0:
			ft += delta
			b.flash_t = ft
			var fl: Node3D = b.flash
			fl.visible = ft < 0.12
			fl.scale = Vector3.ONE * (0.7 + 0.9 * clampf(ft / 0.08, 0.0, 1.0))
			fl.rotation.z = ft * 9.0
			if ft >= 0.12:
				b.flash_t = -1.0


func _bot_fire(b: Dictionary) -> void:
	var fl: Node3D = b.flash
	fl.visible = true
	b.flash_t = 0.0
	b.bang.visible = false
	var node: Node3D = b.node
	var origin := Vector3(node.position.x, node.position.y + 1.3 * BOT_SCALE, node.position.z)
	var dist: float = Vector2(node.position.x - player_pos.x, node.position.z - player_pos.z).length()
	# Mas cerca = mas punteria; moverse ayuda a esquivar
	var dist_k: float = clampf(1.12 - dist * 0.03, 0.5, 1.0)
	var dodge_k: float = 1.0 - 0.42 * clampf(player_moving, 0.0, 1.0)
	var chance: float = bot_hit_chance * dist_k * dodge_k
	var hit: bool = rng.randf() < chance
	# Trazadora de carton desde la boca del bot hacia el jugador (desviada si falla)
	var from: Vector3 = node.to_global(Vector3(0.42, 1.2, 0.42))
	var to: Vector3 = cam.global_position + Vector3(0.0, -0.24, 0.0)
	if not hit:
		to += Vector3(rng.randf_range(-1.6, 1.6), rng.randf_range(-0.5, 1.0), rng.randf_range(-1.6, 1.6))
	var dist_tr: float = from.distance_to(to)
	if dist_tr > 0.6:
		var mid: Vector3 = (from + to) * 0.5
		var tr: MeshInstance3D = art.box(Vector3(0.055, 0.055, dist_tr), art.flat(Color("ffe9a8")), mid, Vector3.ZERO, self, "Tracer")
		tr.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		tr.look_at_from_position(mid, to, Vector3.UP)
		_fx.append({"kind": "tracer", "node": tr, "t": 0.0, "life": 0.08})
	emit_signal("bot_fired", hit, origin)


func _kill_bot(b: Dictionary, head: bool, hit_pos: Vector3) -> void:
	var node: Node3D = b.node
	var target: Node3D = b.target
	b.state = ST_HIT
	b.t = 0.0
	b.bang.visible = false
	b.flash.visible = false
	b.flash_t = -1.0
	target.position.y = 0.0
	var yaw: float = 0.0
	if cam:
		yaw = cam.rotation.y
	# Estrella de impacto mirando a la camara
	var star_root := Node3D.new()
	star_root.position = hit_pos + Vector3(0.0, 0.0, 0.0)
	star_root.rotation.y = yaw
	add_child(star_root)
	art.cutout(art.star_points(0.62, 0.34, 12, 0.0), 0.05, art.CREAM, Vector3.ZERO, Vector3.ZERO, star_root, 0.045, {"tex": "paper"})
	art.cutout(art.star_points(0.46, 0.25, 12, 0.26), 0.05, art.MUSTARD, Vector3(0, 0, 0.03), Vector3.ZERO, star_root, 0.03, {"tex": "paper"})
	star_root.scale = Vector3.ONE * 0.45
	star_root.rotation.z = rng.randf_range(-0.3, 0.3)
	_fx.append({"kind": "star", "node": star_root, "t": 0.0, "life": 0.2})
	# Confeti en 3D
	var cols: Array = [art.RED, art.MUSTARD, art.TEAL, art.CREAM, art.KRAFT_LIGHT, art.RED, art.TEAL]
	var right := Vector3(cos(yaw), 0.0, -sin(yaw))
	var toward := Vector3(sin(yaw), 0.0, cos(yaw))
	for i in 16:
		var q: MeshInstance3D = art.quad(Vector2(0.16, 0.08), art.flat(cols[i % cols.size()]), Vector3.ZERO, Vector3.ZERO, self, "Confetti")
		q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		q.position = hit_pos + right * rng.randf_range(-0.3, 0.3) + Vector3.UP * rng.randf_range(0.0, 0.35) + toward * rng.randf_range(0.0, 0.25)
		q.rotation = Vector3(0.0, yaw, rng.randf_range(0.0, TAU))
		var sc: float = rng.randf_range(0.8, 1.3)
		q.scale = Vector3(sc, sc, sc)
		var vel: Vector3 = right * rng.randf_range(-2.4, 2.4) + Vector3.UP * rng.randf_range(1.6, 4.2) + toward * rng.randf_range(0.2, 1.2)
		_fx.append({"kind": "confetti", "node": q, "t": 0.0, "life": rng.randf_range(0.6, 0.95), "vel": vel, "spin": rng.randf_range(-11.0, 11.0), "size": sc})
	# Texto flotante
	var txt: String = ("+%d  ¡A LA CABEZA!" % 150) if head else "+100"
	var lbl := Label3D.new()
	lbl.text = txt
	lbl.font = art.font("display")
	lbl.font_size = 96
	lbl.pixel_size = 0.0036 if head else 0.0042
	lbl.modulate = Color("ffd257") if not head else Color("ff8b5e")
	lbl.outline_modulate = art.INK
	lbl.outline_size = 24
	lbl.shaded = false
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	var fp := hit_pos + Vector3(0.0, 0.7, 0.0)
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
			var vel: Vector3 = f.vel
			vel.y -= 7.4 * delta
			vel.x *= 1.0 - 0.5 * delta
			vel.z *= 1.0 - 0.5 * delta
			f.vel = vel
			node.position += vel * delta
			node.rotation.z = float(node.rotation.z) + float(f.spin) * delta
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
		_vm.position = _vm_rest + _vm_bob + Vector3(0.035 * k, 0.02 * k, 0.11 * k)
		_vm.rotation_degrees.z = -30.0 + 7.5 * k
		if _vm_flash.visible:
			_vm_flash_t += delta
			_vm_flash.scale = Vector3.ONE * (0.8 + 1.0 * clampf(_vm_flash_t / 0.06, 0.0, 1.0))
			if _vm_flash_t >= 0.06:
				_vm_flash.visible = false
