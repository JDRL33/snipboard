extends Node3D
## Modo DUELO SNIPER 1v1: pueblo grande de carton (casas, iglesia con
## campanario, plaza, calles, puestos y coberturas) con un unico rival
## francotirador. El rival otea desde el campanario, te apunta con un brillo
## y un laser, dispara, y si te escondes baja a buscarte entre las casas.
## La camara vive aqui; game.gd mueve al jugador, apunta y dispara.

signal bot_eliminated(points: int, headshot: bool)
signal bot_fired(hit: bool, origin: Vector3)
signal mission_event(kind: String, text: String)

const ArtScript = preload("res://art.gd")
const CharactersScript = preload("res://characters.gd")

const EYE_HEIGHT := 1.62
const FOV_NORMAL := 72.0
const FOV_SCOPE := 16.0
const CROUCH_EYE := 0.92
const ROUND_TIME := 180.0
const BOT_SCALE := 1.12
const PLAYER_RADIUS := 0.42
const BOUNDS_MIN_X := -46.0
const BOUNDS_MAX_X := 46.0
const BOUNDS_MIN_Z := -43.5
const BOUNDS_MAX_Z := 46.0
const PLAYER_START := Vector3(0.0, 0.0, 42.0)
const PLAYER_START_YAW := 0.0

const PERCH_POS := Vector3(0.0, 8.06, -28.4)
const HUNT_SPAWN := Vector3(0.0, 0.0, -25.8)
const PERCH_RANGE := 98.0
const PERCH_CONE := 0.86
const SPOT_TIME_PERCH := 0.55
const SPOT_TIME_GROUND := 0.45
const AIM_TIME_PERCH := 1.35
const AIM_TIME_GROUND := 0.95
const AIM_TIME_AFTER_SHOT := 1.65
const HUNT_SPEED := 2.6
const HUNT_VIEW_RANGE := 46.0
const HUNT_VIEW_HALF := 0.95
const HUNT_LOST_RETURN := 8.0
const PERCH_PATIENCE := 15.0
const far_col := Color("b3c08c")
const mid_col := Color("8fa965")
const MAP_THEMES := [
	{"name": "PUEBLO", "sky": "f6d9ac", "sky_tint": "ffffff", "ground": "86a15c",
		"path": "e0c69a", "path2": "d9bd91", "plaza": "e8d2ac", "stone": "d4ba8e",
		"far": "b3c08c", "mid": "8fa965", "wall": "f2deba", "roof": "b8563a",
		"sun": "ffe6c4", "ambient": "fff4e6", "sun_e": 0.52, "pine": "6e8a55"},
	{"name": "PUERTO", "sky": "cfe4ef", "sky_tint": "d6eaf4", "ground": "7f99a6",
		"path": "b9c2c4", "path2": "a7b2b5", "plaza": "c6cfd0", "stone": "aab6b8",
		"far": "a9c0cc", "mid": "86a4b5", "wall": "f0ead8", "roof": "3f6f8f",
		"sun": "eaf4ff", "ambient": "eef6ff", "sun_e": 0.50, "pine": "5f8a8a"},
	{"name": "DESIERTO", "sky": "f7d7a0", "sky_tint": "ffe0ad", "ground": "e0b87a",
		"path": "eccd98", "path2": "dbb67e", "plaza": "f0d5a2", "stone": "d4b383",
		"far": "d9a86c", "mid": "c98f55", "wall": "f6e2c0", "roof": "b87a3c",
		"sun": "ffe0b0", "ambient": "fff4e0", "sun_e": 0.56, "pine": "7f9a5a"},
]

const HOUSES := [
	{"x": -36.0, "z": -20.0, "w": 12.0, "d": 9.0, "h": 5.2, "front": "+x", "wall": "f2d9b0", "roof": "b8563a", "n": "01"},
	{"x": 36.0, "z": -20.0, "w": 12.0, "d": 9.0, "h": 4.8, "front": "-x", "wall": "e9c9a0", "roof": "9d4430", "n": "02"},
	{"x": -36.0, "z": -5.0, "w": 10.0, "d": 9.0, "h": 4.6, "front": "+x", "wall": "f0dcb8", "roof": "3f8a86", "n": "03"},
	{"x": 36.0, "z": -5.0, "w": 10.0, "d": 9.0, "h": 5.0, "front": "-x", "wall": "dfc49a", "roof": "b8563a", "n": "04"},
	{"x": -13.0, "z": 22.0, "w": 11.0, "d": 9.0, "h": 4.7, "front": "+x", "wall": "f5e2c0", "roof": "a44a34", "n": "05"},
	{"x": 13.0, "z": 22.0, "w": 11.0, "d": 9.0, "h": 5.1, "front": "-x", "wall": "ecd2a8", "roof": "3f8a86", "n": "06"},
	{"x": -13.0, "z": 37.0, "w": 11.0, "d": 9.0, "h": 4.3, "front": "+x", "wall": "f0d8b2", "roof": "b8563a", "n": "07"},
	{"x": 13.0, "z": 37.0, "w": 11.0, "d": 9.0, "h": 4.9, "front": "-x", "wall": "e6c99e", "roof": "9d4430", "n": "08"},
	{"x": -36.0, "z": 20.0, "w": 11.0, "d": 10.0, "h": 4.8, "front": "+x", "wall": "ebd0a4", "roof": "3f8a86", "n": "09"},
	{"x": 36.0, "z": 20.0, "w": 11.0, "d": 10.0, "h": 5.2, "front": "-x", "wall": "f4dfb9", "roof": "b8563a", "n": "10"},
	{"x": -36.0, "z": 36.0, "w": 11.0, "d": 9.0, "h": 4.4, "front": "+x", "wall": "e8cda2", "roof": "a44a34", "n": "11"},
	{"x": 36.0, "z": 36.0, "w": 11.0, "d": 9.0, "h": 4.6, "front": "-x", "wall": "f1dab3", "roof": "3f8a86", "n": "12"},
]

const CRATES := [
	[5.7, 18.0, 2.2, 1.0, 1.1, "SNIP"],
	[-5.7, 24.5, 2.0, 0.9, 1.08, ""],
	[5.7, 30.5, 2.2, 1.0, 1.15, "FRÁGIL"],
	[-5.7, 34.5, 2.0, 0.95, 1.05, ""],
	[2.9, 13.8, 1.8, 0.85, 1.0, ""],
	[-2.9, 28.0, 1.8, 0.85, 1.0, ""],
	[-14.5, -15.5, 1.9, 0.95, 1.1, ""],
	[14.8, -18.5, 1.9, 0.95, 1.1, "SNIP"],
]

const BARRELS := [
	[6.3, 9.3], [-6.3, 5.6], [17.8, 13.6], [-18.2, 13.2],
	[6.8, -8.0], [-6.0, -8.8], [5.0, 33.8], [-20.0, 11.0],
]

const STALLS := [
	[-10.8, -13.0], [10.8, -13.0],
]

const LOW_WALLS := [
	[-7.5, -26.5, 2.6, 0.45, 1.45],
	[7.5, -26.5, 2.6, 0.45, 1.45],
]

const WAGONS := [
	[5.4, 28.0], [-5.4, 18.6],
]

const TREES := [
	[15.6, -24.6, 8.0], [-15.6, -24.6, 7.4], [16.6, -9.4, 7.2], [-16.6, -9.4, 7.8],
	[42.0, 12.0, 8.2], [-42.0, 12.0, 8.6], [42.4, 43.0, 7.6], [-42.4, 43.0, 8.0],
]

const FOUNTAIN := Vector2(-10.0, -18.0)
const WELL := Vector2(10.0, -19.0)

const NAV_POINTS := [
	[0.0, -24.0], [0.0, -17.0], [0.0, -10.0], [0.0, -3.0], [0.0, 8.0],
	[0.0, 15.0], [0.0, 22.0], [0.0, 29.0], [0.0, 36.0], [0.0, 43.0],
	[-42.0, 8.0], [-32.0, 8.0], [-24.5, 8.0], [-16.0, 8.0], [-8.0, 8.0],
	[8.0, 8.0], [16.0, 8.0], [24.5, 8.0], [32.0, 8.0], [42.0, 8.0],
	[-24.5, -20.0], [-24.5, -12.0], [-24.5, -4.0], [-24.5, 16.0], [-24.5, 24.0],
	[-24.5, 32.0], [-24.5, 40.0], [-24.5, 43.0],
	[24.5, -20.0], [24.5, -12.0], [24.5, -4.0], [24.5, 16.0], [24.5, 24.0],
	[24.5, 32.0], [24.5, 40.0], [24.5, 43.0],
	[-14.0, -12.0], [-14.0, -22.0], [-8.0, -24.0], [8.0, -24.0],
	[14.0, -22.0], [14.0, -12.0], [8.0, -11.0], [-8.0, -11.0], [0.0, -18.0],
	[-12.0, 43.0], [12.0, 43.0], [-32.0, 43.0], [32.0, 43.0],
]

var art: Node
var cam: Camera3D
var rng := RandomNumberGenerator.new()

# Estado del jugador (lo actualiza game.gd cada fotograma)
var player_pos := PLAYER_START
var player_moving := 0.0
var player_yaw := PLAYER_START_YAW
var player_crouch := 0.0
var player_eye_height := EYE_HEIGHT
var qa_alert := false
var qa_debug := false
var qa_aim_target := Vector3.INF
var _qa_mode := false

var bots_enabled := true
var qa_freeze := false
var duel_map := 0
var max_active := 1
var spawn_delay := 1.0
var roam_time := 6.0
var bot_hit_chance := 0.58
var bot_first_shot := 1.35

var enemy_alive := true
var enemy_state := "scan"		# scan / aim / hunt / down
var enemy_on_perch := true

var _obstacles: Array = []
var _fx: Array = []
var _decals: Array = []
var _clouds: Array = []
var _vm: Node3D
var _vm_rest := Vector3.ZERO
var _vm_bob := Vector3.ZERO
var _vm_crouch := 0.0
var _vm_flash: Node3D
var _vm_flash_t := -1.0
var _recoil := 0.0

var _enemy_node: Node3D
var _enemy_body: Node3D
var _enemy_glint: Node3D
var _enemy_flash: Node3D
var _enemy_laser: MeshInstance3D
var _enemy_laser_on := false
var _enemy_yaw := 0.0
var _enemy_pos := PERCH_POS
var _spot_t := 0.0
var _aim_t := 0.0
var _aim_duration := AIM_TIME_PERCH
var _aim_lost := 0.0
var _fire_cd := 0.0
var _perch_patience := PERCH_PATIENCE
var _spot_prev := false
var _seen_t := 0.0
var _lost_hunt_t := 0.0
var _hunt_sweep := 0.0
var _enemy_walk := 0.0
var _enemy_step_t := 0.0
var _enemy_path: Array = []
var _enemy_path_i := 0
var _enemy_dest := Vector2.ZERO
var _nav_adj: Array = []
var _qa_log_t := 0.0
var _t := 0.0
var _last_heard_t := -99.0
var _enemy_fired_count := 0
var _enemy_hit_count := 0


func _ready() -> void:
	rng.seed = 20260909
	art = ArtScript.new()
	_build_obstacles()
	_build_nav_graph()
	_build_environment()
	_build_sky()
	_build_backdrop()
	_build_town()
	_build_church()
	_build_map_props()
	_build_square()
	_build_props_visual()
	_build_perimeter()
	_build_camera()
	_build_viewmodel()
	_spawn_enemy()
	reset_round()


func _process(delta: float) -> void:
	_update_ambient(delta)
	if qa_freeze:
		_update_fx(delta)
		_update_enemy_visuals(delta)
		return
	_t += delta
	_update_fx(delta)
	if bots_enabled and enemy_alive:
		_update_enemy(delta)
	_update_enemy_visuals(delta)
	if qa_debug:
		_qa_log_t += delta
		if _qa_log_t >= 0.6:
			_qa_log_t = 0.0
			print("QA duel t=%.1f state=%s sees=%s spot=%.2f aim=%.2f pos=%s fired=%d hits=%d" % [_t, enemy_state, str(_enemy_can_see_now()), _spot_t, _aim_t, str(_enemy_pos), _enemy_fired_count, _enemy_hit_count])


# ================================================================== API publica
func map_name() -> String:
	return ["PUEBLO", "PUERTO", "DESIERTO"][clampi(duel_map, 0, 2)]


func set_duel_map(idx: int) -> void:
	if idx != duel_map:
		duel_map = clampi(idx, 0, 2)
		reset_round()


func reset_round() -> void:
	for f in _fx:
		var fn: Node = f.node
		if is_instance_valid(fn):
			fn.queue_free()
	_fx.clear()
	enemy_alive = true
	enemy_state = "scan"
	enemy_on_perch = true
	_enemy_pos = PERCH_POS
	_enemy_yaw = 0.0
	_spot_t = 0.0
	_aim_t = 0.0
	_aim_duration = AIM_TIME_PERCH
	_aim_lost = 0.0
	_fire_cd = 0.0
	_perch_patience = PERCH_PATIENCE
	_spot_prev = false
	_seen_t = 0.0
	_lost_hunt_t = 0.0
	_hunt_sweep = 0.0
	_enemy_path.clear()
	_enemy_path_i = 0
	_enemy_dest = Vector2(-24.5, 8.0)
	_t = 0.0
	_qa_log_t = 0.0
	_last_heard_t = -99.0
	_enemy_fired_count = 0
	_enemy_hit_count = 0
	qa_alert = false
	qa_freeze = false
	qa_debug = false
	bots_enabled = true
	player_pos = PLAYER_START
	player_moving = 0.0
	player_yaw = PLAYER_START_YAW
	player_crouch = 0.0
	player_eye_height = EYE_HEIGHT
	if _enemy_node:
		_enemy_node.position = PERCH_POS
		_enemy_node.rotation.y = 0.0
		_enemy_node.visible = true
	if _enemy_body:
		_enemy_body.rotation_degrees = Vector3.ZERO
		_enemy_body.position = Vector3.ZERO
	if _enemy_flash:
		_enemy_flash.visible = false
	if _enemy_laser:
		_enemy_laser.visible = false
	_enemy_laser_on = false
	_vm_bob = Vector3.ZERO
	_vm_crouch = 0.0
	_recoil = 0.0
	if cam:
		cam.fov = float(Settings.fov)
	_enemy_glint_build_visible()
	if _vm:
		_vm.visible = true


func set_zoom(amount: float) -> void:
	if cam:
		cam.fov = lerpf(float(Settings.fov), FOV_SCOPE, clampf(amount, 0.0, 1.0))


func set_viewmodel_visible(on: bool) -> void:
	if _vm:
		_vm.visible = on


func set_motion(bob_phase: float, move_amt: float) -> void:
	_vm_bob = Vector3(sin(bob_phase) * 0.018, -absf(sin(bob_phase)) * 0.022, 0.0) * clampf(move_amt, 0.0, 1.0)


func set_crouch(amount: float) -> void:
	_vm_crouch = clampf(amount, 0.0, 1.0)


func eye_height() -> float:
	return EYE_HEIGHT


func crouch_height() -> float:
	return CROUCH_EYE


func player_radius() -> float:
	return PLAYER_RADIUS


func bot_scale() -> float:
	return BOT_SCALE


func enemy_state_text() -> String:
	if not enemy_alive or enemy_state == "down":
		return "RIVAL ABATIDO"
	if enemy_state == "aim":
		if enemy_on_perch:
			return "¡RIVAL APUNTÁNDOTE DESDE EL CAMPANARIO!  ·  CÚBRETE"
		return "¡RIVAL APUNTÁNDOTE!  ·  CÚBRETE"
	if enemy_state == "hunt":
		if _spot_t > 0.05 or _enemy_can_see_now():
			return "¡EL RIVAL TE HA VISTO!"
		return "EL RIVAL TE BUSCA POR EL PUEBLO"
	if _spot_t > 0.08:
		return "EL RIVAL TE HA VISTO ENTRE LAS CASAS"
	return "RIVAL OTEANDO DESDE EL CAMPANARIO"


func enemy_state_kind() -> String:
	if not enemy_alive or enemy_state == "down":
		return "down"
	return enemy_state


func enemy_aim_progress() -> float:
	if enemy_state != "aim" or _aim_duration <= 0.0:
		return 0.0
	return clampf(1.0 - _aim_t / _aim_duration, 0.0, 1.0)


func cover_at(pos: Vector3) -> Dictionary:
	var best := {"crouch": 0.0, "lean": Vector2.ZERO, "wall": false}
	var best_score := 0.0
	for o in _obstacles:
		var oh: float = float(o.h)
		if oh < 0.9 or oh > 2.6:
			continue
		var is_box: bool = str(o.kind) == "box"
		var cx: float = float(o.x)
		var cz: float = float(o.z)
		var dist := 0.0
		if is_box:
			var hw: float = float(o.hw)
			var hd: float = float(o.hd)
			var qx: float = maxf(absf(pos.x - cx) - hw, 0.0)
			var qz: float = maxf(absf(pos.z - cz) - hd, 0.0)
			dist = sqrt(qx * qx + qz * qz)
		else:
			dist = maxf(Vector2(pos.x - cx, pos.z - cz).length() - float(o.r), 0.0)
		if dist > 1.15:
			continue
		var k: float = clampf(1.0 - dist / 1.15, 0.0, 1.0)
		if k <= best_score:
			continue
		best_score = k
		var lean := Vector2.ZERO
		var is_wall: bool = is_box and bool(o.get("wall", false))
		if is_wall:
			var along_x: bool = float(o.hw) >= float(o.hd)
			var along: float = (pos.x - cx) if along_x else (pos.z - cz)
			var half_len: float = float(o.hw) if along_x else float(o.hd)
			var edge_dist: float = absf(absf(along) - half_len)
			if edge_dist < 0.9 and absf(along) > 0.15:
				var toward: float = -signf(along)
				var off: float = 0.26 * clampf(1.0 - edge_dist / 0.9, 0.0, 1.0)
				lean = Vector2(toward * off, 0.0) if along_x else Vector2(0.0, toward * off)
		best = {"crouch": k, "lean": lean, "wall": is_wall}
	return best


func active_bot_count() -> int:
	return 1 if enemy_alive else 0


func active_bot() -> Dictionary:
	if not enemy_alive:
		return {}
	var eye := player_pos + Vector3(0.0, player_eye_height, 0.0)
	var enemy_eye := _enemy_pos + Vector3(0.0, 1.62 * BOT_SCALE, 0.0)
	if _has_los(enemy_eye, eye):
		return {"node": _enemy_node, "target": _enemy_body, "alive": true, "name": "FRANCOTIRADOR RIVAL"}
	return {}


func resolve_position(pos: Vector3, radius: float) -> Vector3:
	var x: float = clampf(pos.x, BOUNDS_MIN_X + radius, BOUNDS_MAX_X - radius)
	var z: float = clampf(pos.z, BOUNDS_MIN_Z + radius, BOUNDS_MAX_Z - radius)
	for pass_i in 2:
		for o in _obstacles:
			if str(o.kind) == "box":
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


func _has_los(a: Vector3, b: Vector3, boost_near_b: float = 0.0) -> bool:
	var delta: Vector3 = b - a
	var dist: float = delta.length()
	if dist < 0.001:
		return true
	return _ray_world(a, delta / dist, dist).is_empty()


func _ray_box_seg(a: Vector3, d: Vector3, max_t: float, cx: float, cz: float, hw: float, hd: float, oh: float) -> Dictionary:
	var tmin: float = 0.0
	var tmax: float = max_t
	var d3: Array = [d.x, d.y, d.z]
	var a3: Array = [a.x, a.y, a.z]
	var lo: Array = [cx - hw, 0.0, cz - hd]
	var hi: Array = [cx + hw, oh, cz + hd]
	for ax in 3:
		var da: float = float(d3[ax])
		var aa: float = float(a3[ax])
		if absf(da) < 0.00001:
			if aa < float(lo[ax]) or aa > float(hi[ax]):
				return {}
		else:
			var t1: float = (float(lo[ax]) - aa) / da
			var t2: float = (float(hi[ax]) - aa) / da
			if t1 > t2:
				var tmp: float = t1
				t1 = t2
				t2 = tmp
			if t1 > tmin:
				tmin = t1
			if t2 < tmax:
				tmax = t2
			if tmin > tmax:
				return {}
	if tmin < 0.0:
		tmin = 0.0
	if tmin > max_t:
		return {}
	var p: Vector3 = a + d * tmin
	var n := Vector3.ZERO
	var best_eps: float = 0.02
	if absf(p.x - (cx - hw)) < best_eps:
		n = Vector3(-1, 0, 0)
	if absf(p.x - (cx + hw)) < best_eps:
		n = Vector3(1, 0, 0)
	if absf(p.z - (cz - hd)) < best_eps:
		n = Vector3(0, 0, -1)
	if absf(p.z - (cz + hd)) < best_eps:
		n = Vector3(0, 0, 1)
	if absf(p.y - oh) < best_eps:
		n = Vector3.UP
	if absf(p.y) < best_eps:
		n = Vector3.DOWN
	if n == Vector3.ZERO:
		n = -d
	return {"dist": tmin, "point": p, "normal": n}


func _ray_cyl_seg(a: Vector3, d: Vector3, max_t: float, cx: float, cz: float, r: float, oh: float) -> Dictionary:
	var ox: float = a.x - cx
	var oz: float = a.z - cz
	var A: float = d.x * d.x + d.z * d.z
	var B: float = 2.0 * (ox * d.x + oz * d.z)
	var C: float = ox * ox + oz * oz - r * r
	if A < 0.000001:
		if C <= 0.0 and a.y <= oh and d.y < 0.0:
			var tt: float = (oh - a.y) / d.y
			if tt >= 0.0 and tt <= max_t:
				return {"dist": tt, "point": a + d * tt, "normal": Vector3.UP}
		return {}
	var disc: float = B * B - 4.0 * A * C
	if disc >= 0.0:
		var sq: float = sqrt(disc)
		for t in [(-B - sq) / (2.0 * A), (-B + sq) / (2.0 * A)]:
			if t < 0.0 or t > max_t:
				continue
			var y: float = a.y + d.y * float(t)
			if y >= 0.0 and y <= oh:
				var p: Vector3 = a + d * float(t)
				var n := Vector3(p.x - cx, 0.0, p.z - cz)
				if n.length() < 0.001:
					n = -d
				return {"dist": float(t), "point": p, "normal": n.normalized()}
	# Tapa superior del cilindro
	if absf(d.y) > 0.00001 and (a.y > oh or d.y < 0.0):
		var tt2: float = (oh - a.y) / d.y
		if tt2 >= 0.0 and tt2 <= max_t:
			var px: float = a.x + d.x * tt2
			var pz: float = a.z + d.z * tt2
			if (px - cx) * (px - cx) + (pz - cz) * (pz - cz) <= r * r:
				return {"dist": tt2, "point": a + d * tt2, "normal": Vector3.UP}
	return {}


func _ray_world(o: Vector3, d: Vector3, max_t: float) -> Dictionary:
	var best: Dictionary = {}
	var best_d: float = max_t
	for ob in _obstacles:
		var hit: Dictionary = {}
		if str(ob.kind) == "box":
			hit = _ray_box_seg(o, d, best_d, float(ob.x), float(ob.z), float(ob.hw), float(ob.hd), float(ob.h))
		else:
			hit = _ray_cyl_seg(o, d, best_d, float(ob.x), float(ob.z), float(ob.r), float(ob.h))
		if not hit.is_empty() and float(hit.dist) < best_d:
			best_d = float(hit.dist)
			best = hit
	if o.y > 0.0 and d.y < -0.0001:
		var tg: float = -o.y / d.y
		if tg >= 0.0 and tg < best_d:
			best_d = tg
			best = {"dist": tg, "point": o + d * tg, "normal": Vector3.UP}
	return best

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


# ================================================================== Disparo del jugador
func player_fire(spread_deg: float = 0.0) -> Dictionary:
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
	_hear_gunshot(o)
	if not enemy_alive:
		return {"hit": false, "headshot": false, "points": 0, "pos": Vector3.ZERO, "name": "", "kind": "miss"}
	var best_t := 100000.0
	var best: Dictionary = {}
	if enemy_state != "down":
		var hc: Vector3 = _enemy_pos + Vector3(0.0, 1.74 * BOT_SCALE, 0.0)
		var th: float = _ray_sphere(o, d, hc, 0.38 * BOT_SCALE)
		if th >= 0.0 and th < best_t:
			best_t = th
			best = {"head": true}
		var y0: float = _enemy_pos.y + 0.15 * BOT_SCALE
		var y1: float = _enemy_pos.y + 1.46 * BOT_SCALE
		var tb: float = _ray_cyl_y(o, d, _enemy_pos.x, _enemy_pos.z, 0.46 * BOT_SCALE, y0, y1)
		if tb >= 0.0 and tb < best_t:
			best_t = tb
			best = {"head": false}
	var wall: Dictionary = _ray_world(o, d, 130.0)
	var wall_d: float = 100000.0 if wall.is_empty() else float(wall.dist)
	if not best.is_empty() and best_t <= wall_d:
		var hit_pos: Vector3 = o + d * best_t
		return _kill_enemy(bool(best.head), hit_pos)
	if not wall.is_empty():
		var wp: Vector3 = wall.point
		var wn: Vector3 = wall.normal
		_spawn_wall_impact(wp, wn)
		_spawn_tracer(o + d * 1.1, wp, Color("fff0b0"), 0.09, 0.032)
		return {"hit": false, "headshot": false, "points": 0, "pos": wp, "name": "", "kind": "wall"}
	return {"hit": false, "headshot": false, "points": 0, "pos": Vector3.ZERO, "name": "", "kind": "miss"}


func _kill_enemy(head: bool, hit_pos: Vector3) -> Dictionary:
	enemy_alive = false
	enemy_state = "down"
	_enemy_laser_on = false
	if _enemy_laser:
		_enemy_laser.visible = false
	if _enemy_glint:
		_enemy_glint.visible = false
	if _enemy_flash:
		_enemy_flash.visible = false
	if _enemy_body:
		_enemy_body.rotation_degrees.x = -78.0
		_enemy_body.position.y = 0.30
	_spawn_impact_fx(hit_pos, head)
	var pts: int = 1000 + (500 if head else 0)
	_float_text("+%d  ¡RIVAL ABATIDO!" % pts, hit_pos, Color("ffd257"))
	emit_signal("bot_eliminated", pts, head)
	emit_signal("mission_event", "win", "FRANCOTIRADOR RIVAL ABATIDO" + (" A LA CABEZA" if head else ""))
	return {"hit": true, "headshot": head, "points": pts, "pos": hit_pos, "name": "FRANCOTIRADOR RIVAL", "kind": "enemy"}


func _spawn_impact_fx(hit_pos: Vector3, head: bool) -> void:
	var yaw: float = 0.0
	if cam:
		yaw = cam.rotation.y
	var star_root := Node3D.new()
	star_root.position = hit_pos
	star_root.rotation.y = yaw
	add_child(star_root)
	art.cutout(art.star_points(0.72, 0.40, 12, 0.0), 0.05, art.CREAM, Vector3.ZERO, Vector3.ZERO, star_root, 0.045, {"tex": "paper"})
	art.cutout(art.star_points(0.54, 0.28, 12, 0.26), 0.05, art.MUSTARD, Vector3(0, 0, 0.03), Vector3.ZERO, star_root, 0.03, {"tex": "paper"})
	star_root.scale = Vector3.ONE * 0.5
	star_root.rotation.z = rng.randf_range(-0.3, 0.3)
	_fx.append({"kind": "star", "node": star_root, "t": 0.0, "life": 0.24})
	var cols: Array = [art.RED, art.MUSTARD, art.TEAL, art.CREAM, art.KRAFT_LIGHT, art.RED]
	var right := Vector3(cos(yaw), 0.0, -sin(yaw))
	var toward := Vector3(sin(yaw), 0.0, cos(yaw))
	for i in 14:
		var q: MeshInstance3D = art.quad(Vector2(0.18, 0.09), art.flat(cols[i % cols.size()]), Vector3.ZERO, Vector3.ZERO, self, "Confetti")
		q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		q.position = hit_pos + right * rng.randf_range(-0.4, 0.4) + Vector3.UP * rng.randf_range(0.0, 0.4) + toward * rng.randf_range(0.0, 0.3)
		q.rotation = Vector3(0.0, yaw, rng.randf_range(0.0, TAU))
		var sc: float = rng.randf_range(0.85, 1.4)
		q.scale = Vector3(sc, sc, sc)
		var vel: Vector3 = right * rng.randf_range(-2.4, 2.4) + Vector3.UP * rng.randf_range(1.5, 4.0) + toward * rng.randf_range(0.2, 1.2)
		_fx.append({"kind": "confetti", "node": q, "t": 0.0, "life": rng.randf_range(0.6, 0.95), "vel": vel, "spin": rng.randf_range(-11.0, 11.0), "size": sc})
	if head:
		_float_text("+500 CABEZA", hit_pos + Vector3(0.0, 0.5, 0.0), Color("fff3dc"))


func _spawn_wall_impact(pos: Vector3, normal: Vector3) -> void:
	_spawn_puff(pos + normal * 0.12, Color("efdfc2"), 0.55)
	# Marca de impacto de cartón (agujero rasgado)
	var mark_root := Node3D.new()
	mark_root.position = pos + normal * 0.03
	add_child(mark_root)
	var up: Vector3 = Vector3.UP if absf(normal.y) < 0.92 else Vector3.RIGHT
	mark_root.look_at(pos + normal * 2.0, up)
	art.cutout(art.star_points(0.24, 0.10, 8, 0.2), 0.015, Color("3a2416"), Vector3.ZERO, Vector3.ZERO, mark_root, 0.05, {"tex": "paper"})
	art.cutout(art.circle_points(0.085, Vector2.ZERO, 10), 0.02, Color("120b07"), Vector3(0, 0, 0.02), Vector3.ZERO, mark_root, 0.03, {"tex": "paper"})
	art.cutout(art.circle_points(0.32, Vector2.ZERO, 9), 0.008, Color("e8d6b2"), Vector3(0, 0, 0.005), Vector3.ZERO, mark_root, 0.07, {"tex": "paper"})
	mark_root.rotation.z = rng.randf_range(0.0, TAU)
	_decals.append(mark_root)
	if _decals.size() > 14:
		var old_d = _decals.pop_front()
		if old_d and is_instance_valid(old_d):
			(old_d as Node).queue_free()
	# Astillas de cartón
	var tangent: Vector3 = normal.cross(Vector3.UP)
	if tangent.length() < 0.05:
		tangent = normal.cross(Vector3.RIGHT)
	tangent = tangent.normalized()
	var bitan: Vector3 = normal.cross(tangent).normalized()
	var cols: Array = [art.KRAFT_LIGHT, art.KRAFT, Color("d8bd90"), Color("8a5f36"), Color("f4e6cc")]
	for i in 7:
		var q: MeshInstance3D = art.quad(Vector2(rng.randf_range(0.08, 0.16), rng.randf_range(0.04, 0.08)), art.flat(cols[i % cols.size()]), Vector3.ZERO, Vector3.ZERO, self, "WallBit")
		q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		q.position = pos + normal * 0.08 + tangent * rng.randf_range(-0.12, 0.12) + bitan * rng.randf_range(-0.12, 0.12)
		q.rotation = Vector3(rng.randf_range(0.0, TAU), rng.randf_range(0.0, TAU), rng.randf_range(0.0, TAU))
		var vel: Vector3 = normal * rng.randf_range(1.2, 3.0) + tangent * rng.randf_range(-1.5, 1.5) + bitan * rng.randf_range(-0.6, 1.8) + Vector3.UP * rng.randf_range(0.2, 1.4)
		_fx.append({"kind": "confetti", "node": q, "t": 0.0, "life": rng.randf_range(0.35, 0.65), "vel": vel, "spin": rng.randf_range(-14.0, 14.0), "size": 1.0})
	# Destello breve de papel
	var star_root := Node3D.new()
	add_child(star_root)
	star_root.position = pos + normal * 0.06
	star_root.look_at(pos + normal * 2.0, up)
	art.cutout(art.star_points(0.34, 0.18, 10, 0.1), 0.02, Color("fff0cf"), Vector3.ZERO, Vector3.ZERO, star_root, 0.04, {"tex": "paper"})
	star_root.rotation.z = rng.randf_range(0.0, TAU)
	star_root.scale = Vector3.ONE * 0.6
	_fx.append({"kind": "star", "node": star_root, "t": 0.0, "life": 0.16})


func _float_text(txt: String, pos: Vector3, col: Color) -> void:
	var lbl := Label3D.new()
	lbl.text = txt
	lbl.font = art.font("display")
	lbl.font_size = 80
	lbl.pixel_size = 0.0040
	lbl.modulate = col
	lbl.outline_modulate = art.INK
	lbl.outline_size = 24
	lbl.shaded = false
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	var fp := pos + Vector3(0.0, 0.7, 0.0)
	lbl.position = fp
	add_child(lbl)
	_fx.append({"kind": "float", "node": lbl, "t": 0.0, "life": 1.1, "base": fp})


func _spawn_tracer(a: Vector3, b: Vector3, col: Color, life: float = 0.16, width: float = 0.045) -> void:
	var mi := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(width, width, 1.0)
	mi.mesh = mesh
	mi.material_override = _glow_mat(col, 0.9)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	var mid: Vector3 = a.lerp(b, 0.5)
	mi.position = mid
	var dir: Vector3 = b - a
	var dist: float = dir.length()
	if dist < 0.01:
		mi.queue_free()
		return
	mi.look_at(b, Vector3.UP if absf(dir.normalized().y) < 0.99 else Vector3.RIGHT)
	mi.scale = Vector3(1.0, 1.0, dist)
	_fx.append({"kind": "tracer", "node": mi, "t": 0.0, "life": life})


func _spawn_puff(pos: Vector3, col: Color = Color("f6e7cb"), size: float = 1.0) -> void:
	for i in 7:
		var ang: float = TAU * float(i) / 7.0 + rng.randf_range(-0.2, 0.2)
		var q: MeshInstance3D = art.quad(Vector2(0.9, 0.9) * size, art.flat(col), Vector3.ZERO, Vector3.ZERO, self, "Puff")
		q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		q.position = pos + Vector3(cos(ang) * 0.35, rng.randf_range(0.0, 0.6), sin(ang) * 0.35)
		q.rotation.y = ang
		q.scale = Vector3.ONE * 0.4
		var vel: Vector3 = Vector3(cos(ang) * rng.randf_range(1.0, 2.2), rng.randf_range(0.6, 1.6), sin(ang) * rng.randf_range(1.0, 2.2))
		_fx.append({"kind": "puff", "node": q, "t": 0.0, "life": rng.randf_range(0.45, 0.8), "vel": vel, "size": size})


func _glow_mat(col: Color, alpha: float = 1.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_color = Color(col.r, col.g, col.b, alpha)
	return m


# ================================================================== IA del rival
func _enemy_eye() -> Vector3:
	return _enemy_pos + Vector3(0.0, 1.74 * BOT_SCALE, 0.0)


func _enemy_muzzle() -> Vector3:
	var c: float = cos(_enemy_yaw)
	var s: float = sin(_enemy_yaw)
	var off := Vector3(0.34, 1.43, 0.34) * BOT_SCALE
	return _enemy_pos + Vector3(off.x * c + off.z * s, off.y, -off.x * s + off.z * c)


func _enemy_forward() -> Vector3:
	return Vector3(sin(_enemy_yaw), 0.0, cos(_enemy_yaw))


func _enemy_can_see(cone_half: float, view_range: float, ignore_cone: bool = false) -> bool:
	if not enemy_alive:
		return false
	var eye: Vector3 = _enemy_eye()
	var target: Vector3 = player_pos + Vector3(0.0, player_eye_height, 0.0)
	var dx: float = target.x - eye.x
	var dz: float = target.z - eye.z
	var horiz: float = sqrt(dx * dx + dz * dz)
	if horiz > view_range:
		return false
	if not ignore_cone and horiz > 2.2:
		var dot: float = (dx * sin(_enemy_yaw) + dz * cos(_enemy_yaw)) / horiz
		if dot < cos(cone_half):
			return false
	return _has_los(eye, target)


func _enemy_can_see_now() -> bool:
	if not enemy_alive:
		return false
	if enemy_state == "hunt" or not enemy_on_perch:
		return _enemy_can_see(HUNT_VIEW_HALF, HUNT_VIEW_RANGE, false)
	return _enemy_can_see(PERCH_CONE, PERCH_RANGE, false)


func _turn_yaw(cur: float, want: float, rate: float, delta: float) -> float:
	return cur + clampf(wrapf(want - cur, -PI, PI), -rate * delta, rate * delta)


func _hear_gunshot(origin: Vector3) -> void:
	if not enemy_alive:
		return
	_last_heard_t = _t
	_spot_prev = true
	if enemy_state == "scan" or enemy_state == "aim":
		# Te ha oido: gira hacia el ruido y afina la busqueda
		_spot_t = maxf(_spot_t, 0.32)
		var to_p: Vector2 = Vector2(player_pos.x - _enemy_pos.x, player_pos.z - _enemy_pos.z)
		if to_p.length() > 0.1:
			var want: float = atan2(to_p.x, to_p.y)
			_enemy_yaw = _turn_yaw(_enemy_yaw, want, 3.2, 0.12)
		if enemy_state == "aim" and _aim_lost > 0.0:
			_aim_lost = 0.0
	else:
		_set_hunt_destination(player_pos)
		_lost_hunt_t = 0.0
		_spot_t = maxf(_spot_t, 0.25)


func _set_hunt_destination(target_pos: Vector3) -> void:
	_enemy_dest = Vector2(target_pos.x, target_pos.z)
	_enemy_path = _find_path(Vector2(_enemy_pos.x, _enemy_pos.z), _enemy_dest)
	_enemy_path_i = 0


func _enter_aim(duration: float) -> void:
	enemy_state = "aim"
	_aim_duration = duration
	_aim_t = duration
	_aim_lost = 0.0
	_fire_cd = 0.0


func _start_hunt() -> void:
	enemy_state = "hunt"
	enemy_on_perch = false
	_spot_t = 0.0
	_aim_lost = 0.0
	_perch_patience = PERCH_PATIENCE
	_lost_hunt_t = 0.0
	if _enemy_glint:
		_enemy_glint.visible = false
	if _enemy_laser:
		_enemy_laser.visible = false
	_enemy_laser_on = false
	_spawn_puff(PERCH_POS + Vector3(0.0, 1.0, 0.0), Color("f6e7cb"), 1.1)
	_enemy_pos = HUNT_SPAWN
	_enemy_yaw = 0.0
	if _enemy_node:
		_enemy_node.position = _enemy_pos
		_enemy_node.rotation.y = _enemy_yaw
	_spawn_puff(HUNT_SPAWN + Vector3(0.0, 0.7, 0.0), Color("f6e7cb"), 1.2)
	_set_hunt_destination(player_pos if _spot_t > 0.05 or _t - _last_heard_t < 2.0 else Vector3(player_pos.x, 0.0, player_pos.z))
	emit_signal("mission_event", "hunt", "EL RIVAL BAJA DEL CAMPANARIO A BUSCARTE")


func _return_to_perch() -> void:
	_spawn_puff(_enemy_pos + Vector3(0.0, 0.7, 0.0), Color("f6e7cb"), 1.0)
	enemy_state = "scan"
	enemy_on_perch = true
	_enemy_pos = PERCH_POS
	_enemy_yaw = 0.0
	_spot_t = 0.0
	_aim_t = 0.0
	_aim_lost = 0.0
	_lost_hunt_t = 0.0
	_perch_patience = PERCH_PATIENCE
	_enemy_path.clear()
	_enemy_path_i = 0
	if _enemy_node:
		_enemy_node.position = _enemy_pos
		_enemy_node.rotation.y = _enemy_yaw
	_spawn_puff(PERCH_POS + Vector3(0.0, 1.0, 0.0), Color("f6e7cb"), 1.1)
	emit_signal("mission_event", "perch", "EL RIVAL VUELVE AL CAMPANARIO")


func _update_enemy(delta: float) -> void:
	_fire_cd = maxf(0.0, _fire_cd - delta)
	if _spot_prev:
		_seen_t += delta
	else:
		_seen_t = maxf(0.0, _seen_t - delta * 2.0)
	if enemy_on_perch:
		_enemy_pos = PERCH_POS
	match enemy_state:
		"scan":
			_update_enemy_scan(delta)
		"aim":
			_update_enemy_aim(delta)
		"hunt":
			_update_enemy_hunt(delta)
	# Posicion / rotacion visual del cuerpo
	if _enemy_node:
		_enemy_node.position = _enemy_pos
		_enemy_node.rotation.y = _enemy_yaw


func _update_enemy_scan(delta: float) -> void:
	_perch_patience -= delta
	var sees: bool = _enemy_can_see(PERCH_CONE, PERCH_RANGE, false)
	if sees:
		_spot_prev = true
		_spot_t += delta
		var want: float = atan2(player_pos.x - _enemy_pos.x, player_pos.z - _enemy_pos.z)
		_enemy_yaw = _turn_yaw(_enemy_yaw, want, 2.8, delta)
		if _spot_t >= SPOT_TIME_PERCH:
			_enter_aim(AIM_TIME_PERCH)
			emit_signal("mission_event", "spotted", "EL RIVAL TE HA VISTO DESDE EL CAMPANARIO")
			return
	else:
		_spot_t = maxf(0.0, _spot_t - delta * 0.7)
		if _spot_t > 0.05:
			# Recien perdido: mira hacia el ultimo sitio
			var want2: float = atan2(player_pos.x - _enemy_pos.x, player_pos.z - _enemy_pos.z)
			_enemy_yaw = _turn_yaw(_enemy_yaw, want2, 2.4, delta)
		else:
			var sweep: float = sin(_t * 0.55) * 0.62
			_enemy_yaw = _turn_yaw(_enemy_yaw, sweep, 1.5, delta)
	# Si pasa demasiado tiempo sin verte, baja a buscarte
	if _perch_patience <= 0.0 and enemy_state == "scan":
		_start_hunt()


func _update_enemy_aim(delta: float) -> void:
	var sees: bool = _enemy_can_see(PERCH_CONE if enemy_on_perch else HUNT_VIEW_HALF, PERCH_RANGE if enemy_on_perch else HUNT_VIEW_RANGE, false)
	var to_p: Vector2 = Vector2(player_pos.x - _enemy_pos.x, player_pos.z - _enemy_pos.z)
	if to_p.length() > 0.05:
		var want: float = atan2(to_p.x, to_p.y)
		_enemy_yaw = _turn_yaw(_enemy_yaw, want, 4.2, delta)
	if sees:
		_spot_prev = true
		_aim_lost = 0.0
		_enemy_laser_on = true
		if _fire_cd <= 0.0:
			_aim_t -= delta
			if _aim_t <= 0.0:
				_enemy_fire()
				if enemy_on_perch:
					_aim_duration = AIM_TIME_AFTER_SHOT
					_aim_t = AIM_TIME_AFTER_SHOT
					_fire_cd = 0.55
				else:
					_aim_duration = AIM_TIME_GROUND
					_aim_t = AIM_TIME_GROUND
					_fire_cd = 0.55
	else:
		_enemy_laser_on = false
		_aim_lost += delta
		if _aim_lost >= 0.65:
			_enemy_laser_on = false
			if enemy_on_perch:
				_start_hunt()
			else:
				# En el suelo: persigue hacia donde estabas
				enemy_state = "hunt"
				_spot_t = 0.0
				_lost_hunt_t = 0.0
				_aim_lost = 0.0
				_set_hunt_destination(player_pos)


func _update_enemy_hunt(delta: float) -> void:
	var sees: bool = _enemy_can_see(HUNT_VIEW_HALF, HUNT_VIEW_RANGE, false) or (Vector2(player_pos.x - _enemy_pos.x, player_pos.z - _enemy_pos.z).length() < 3.0 and _has_los(_enemy_eye(), player_pos + Vector3(0.0, player_eye_height, 0.0)))
	var moving := false
	if sees:
		_spot_prev = true
		_spot_t += delta
		var want: float = atan2(player_pos.x - _enemy_pos.x, player_pos.z - _enemy_pos.z)
		_enemy_yaw = _turn_yaw(_enemy_yaw, want, 3.6, delta)
		_lost_hunt_t = 0.0
		if _spot_t >= SPOT_TIME_GROUND:
			_enter_aim(AIM_TIME_GROUND)
			emit_signal("mission_event", "spotted", "¡EL RIVAL TE HA ENCONTRADO!")
			return
	else:
		_spot_t = maxf(0.0, _spot_t - delta * 0.6)
		# Avanzar por el grafo de calles hacia tu ultima posicion
		if _enemy_path.is_empty() or _enemy_path_i >= _enemy_path.size():
			_set_hunt_destination(player_pos + Vector3(rng.randf_range(-1.5, 1.5), 0.0, rng.randf_range(-1.5, 1.5)) if not sees else player_pos)
		if _enemy_path_i < _enemy_path.size():
			var wp: Vector2 = _enemy_path[_enemy_path_i]
			var dx: float = wp.x - _enemy_pos.x
			var dz: float = wp.y - _enemy_pos.z
			var dist: float = sqrt(dx * dx + dz * dz)
			if dist < 0.55:
				_enemy_path_i += 1
			else:
				var dir := Vector3(dx / dist, 0.0, dz / dist)
				if _enemy_try_move(dir, HUNT_SPEED, delta):
					_enemy_yaw = _turn_yaw(_enemy_yaw, atan2(dir.x, dir.z), 3.2, delta)
					moving = true
				else:
					_enemy_path_i += 1
		# Al llegar y no verte, registrar y mirar alrededor
		if _enemy_path_i >= _enemy_path.size():
			_lost_hunt_t += delta
			_hunt_sweep += delta * 1.3
			_enemy_yaw = _turn_yaw(_enemy_yaw, _enemy_yaw + sin(_hunt_sweep) * 0.5, 1.6, delta)
			# Cada 2.5s reintenta hacia tu posicion (o ruido reciente)
			if int(_lost_hunt_t * 10.0) % 25 == 0:
				_set_hunt_destination(player_pos)
		else:
			_lost_hunt_t = maxf(0.0, _lost_hunt_t - delta * 0.6)
		if _lost_hunt_t >= HUNT_LOST_RETURN:
			_return_to_perch()
	# Animacion de piernas / balanceo
	if _enemy_body:
		if moving:
			_enemy_walk += delta * 8.5
			_enemy_body.position.y = absf(sin(_enemy_walk)) * 0.05
			_enemy_body.rotation_degrees.z = sin(_enemy_walk) * 2.2
		else:
			_enemy_body.position.y = move_toward(_enemy_body.position.y, 0.0, delta * 0.4)
			_enemy_body.rotation_degrees.z = move_toward(_enemy_body.rotation_degrees.z, 0.0, delta * 12.0)


func _enemy_try_move(dir: Vector3, speed: float, delta: float) -> bool:
	var base: float = atan2(dir.x, dir.z)
	for off in [0.0, 0.45, -0.45, 0.9, -0.9]:
		var a: float = base + off
		var nx: float = _enemy_pos.x + sin(a) * speed * delta
		var nz: float = _enemy_pos.z + cos(a) * speed * delta
		if _point_blocked(nx, nz, 0.55, true):
			continue
		if Vector2(nx - player_pos.x, nz - player_pos.z).length() < 1.1:
			continue
		_enemy_pos = Vector3(nx, 0.0, nz)
		return true
	return false


func _enemy_fire() -> void:
	if not enemy_alive:
		return
	enemy_state = "aim"
	_enemy_fired_count += 1
	_enemy_laser_on = false
	var muzzle: Vector3 = _enemy_muzzle()
	var target: Vector3 = player_pos + Vector3(0.0, 1.15, 0.0)
	var sees: bool = _enemy_can_see_now()
	var chance: float = 0.0
	if sees:
		chance = clampf(float(bot_hit_chance) - (0.12 if player_crouch > 0.45 else 0.0) - (0.24 if player_moving > 0.45 else 0.0), 0.05, 0.95)
	var hit: bool = sees and rng.randf() < chance
	if _enemy_flash:
		_enemy_flash.visible = true
		_enemy_flash.scale = Vector3.ONE * rng.randf_range(0.9, 1.35)
		_enemy_flash.rotation.z = rng.randf_range(0.0, TAU)
	var end_pos: Vector3 = target
	if hit:
		_enemy_hit_count += 1
	else:
		var right := Vector3(cos(_enemy_yaw), 0.0, -sin(_enemy_yaw))
		end_pos = target + right * rng.randf_range(-2.8, 2.8) + Vector3.UP * rng.randf_range(-0.7, 0.9) + Vector3(sin(_enemy_yaw), 0.0, cos(_enemy_yaw)) * rng.randf_range(-1.2, 2.0)
	var edir: Vector3 = end_pos - muzzle
	var edist: float = edir.length()
	if edist > 0.01:
		edir = edir / edist
	var ewall: Dictionary = _ray_world(muzzle, edir, edist + 0.2)
	if not ewall.is_empty():
		var wdist: float = float(ewall.dist)
		if wdist < edist - 0.05:
			end_pos = ewall.point
			hit = false
			_spawn_tracer(muzzle, end_pos, Color("fff0b0"), 0.18, 0.055)
			_spawn_wall_impact(ewall.point, ewall.normal)
			_float_text("FALLO", end_pos + ewall.normal * 0.25 + Vector3(0.0, 0.2, 0.0), Color("ffd257"))
		else:
			_spawn_tracer(muzzle, end_pos, Color("fff0b0"), 0.18, 0.055)
			_spawn_impact_fx(end_pos, false)
			_float_text("FALLO" if not hit else "IMPACTO", end_pos + Vector3(0.0, 0.3, 0.0), Color("ffd257") if not hit else Color("ff8b5e"))
	else:
		_spawn_tracer(muzzle, end_pos, Color("fff0b0"), 0.18, 0.055)
		_spawn_impact_fx(end_pos, false)
		_float_text("FALLO" if not hit else "IMPACTO", end_pos + Vector3(0.0, 0.3, 0.0), Color("ffd257") if not hit else Color("ff8b5e"))
	emit_signal("bot_fired", hit, muzzle)
	if _enemy_flash:
		_fx.append({"kind": "enemy_flash", "node": _enemy_flash, "t": 0.0, "life": 0.12})


func _update_enemy_visuals(delta: float) -> void:
	if _enemy_node and _enemy_node.visible:
		_enemy_node.position = _enemy_pos
		if enemy_alive and enemy_state != "aim":
			_enemy_node.rotation.y = _enemy_yaw
		elif enemy_alive:
			# En apuntar ya lo orienta la IA; en QA congelado respetamos yaw
			_enemy_node.rotation.y = _enemy_yaw
	# Brillo de mira (billboard manual hacia la camara)
	if _enemy_glint and _enemy_glint.visible and cam and enemy_alive:
		var gp: Vector3 = _enemy_pos + Vector3(0.0, 1.82 * BOT_SCALE, 0.0)
		_enemy_glint.global_position = gp
		_enemy_glint.global_rotation = cam.global_rotation
		var dist: float = cam.global_position.distance_to(gp)
		var base_s: float = clampf(dist * 0.010 * 1.6, 0.55, 1.65)
		var pulse: float = 0.86 + 0.14 * sin(_t * 5.2)
		var aim_boost: float = 1.55 if enemy_state == "aim" else 1.0
		_enemy_glint.scale = Vector3.ONE * base_s * pulse * aim_boost
	# Laser rojo cuando apunta y tiene linea de vision
	if _enemy_laser:
		var show_laser: bool = enemy_alive and enemy_state == "aim" and _enemy_laser_on and Settings.laser_hint
		_enemy_laser.visible = show_laser
		if show_laser:
			var a: Vector3 = _enemy_muzzle()
			var b: Vector3 = player_pos + Vector3(0.0, 1.2, 0.0)
			var dir: Vector3 = b - a
			var dist2: float = dir.length()
			var vis_len: float = minf(dist2, maxf(dist2 - 2.6, 0.6))
			if dist2 > 0.05:
				var b2: Vector3 = a + dir.normalized() * vis_len
				_enemy_laser.position = a.lerp(b2, 0.5)
				_enemy_laser.look_at(b2, Vector3.UP if absf(dir.normalized().y) < 0.99 else Vector3.RIGHT)
				_enemy_laser.scale = Vector3(1.0, 1.0, vis_len)
				var pulse_a: float = 0.45 + 0.3 * (0.5 + 0.5 * sin(_t * 18.0))
				if _enemy_laser.material_override is StandardMaterial3D:
					var mm: StandardMaterial3D = _enemy_laser.material_override
					mm.albedo_color = Color(0.95, 0.18, 0.1, pulse_a)
	# Fogonazo
	if _enemy_flash and _enemy_flash.visible:
		_enemy_flash.rotation.z += delta * 8.0


func _enemy_glint_build_visible() -> void:
	if _enemy_glint:
		_enemy_glint.visible = true


# ================================================================== Navegacion por calles
func _build_nav_graph() -> void:
	_nav_adj.clear()
	for i in NAV_POINTS.size():
		_nav_adj.append([])
	for i in NAV_POINTS.size():
		var p0: Vector2 = Vector2(float(NAV_POINTS[i][0]), float(NAV_POINTS[i][1]))
		for j in range(i + 1, NAV_POINTS.size()):
			var p1: Vector2 = Vector2(float(NAV_POINTS[j][0]), float(NAV_POINTS[j][1]))
			var d: float = p0.distance_to(p1)
			if d > 16.0 or d < 0.1:
				continue
			if _nav_clear(p0, p1):
				_nav_adj[i].append(j)
				_nav_adj[j].append(i)


func _nav_clear(a: Vector2, b: Vector2) -> bool:
	var d: float = a.distance_to(b)
	var steps: int = maxi(2, int(ceil(d / 0.6)))
	for s in range(1, steps):
		var p: Vector2 = a.lerp(b, float(s) / float(steps))
		if _point_blocked(p.x, p.y, 0.62, true):
			return false
	return true


func _nearest_nav(p: Vector2) -> int:
	var best := -1
	var best_d := 99999.0
	for i in NAV_POINTS.size():
		var q: Vector2 = Vector2(float(NAV_POINTS[i][0]), float(NAV_POINTS[i][1]))
		var d: float = p.distance_squared_to(q)
		if d < best_d:
			best_d = d
			best = i
	return best


func _find_path(from: Vector2, to: Vector2) -> Array:
	var a: int = _nearest_nav(from)
	var b: int = _nearest_nav(to)
	var path: Array = []
	if a < 0 or b < 0:
		return path
	if a == b:
		return [Vector2(float(NAV_POINTS[b][0]), float(NAV_POINTS[b][1]))]
	var parent: Array = []
	parent.resize(NAV_POINTS.size())
	parent.fill(-1)
	parent[a] = a
	var queue: Array = [a]
	var head := 0
	var found := false
	while head < queue.size():
		var cur: int = queue[head]
		head += 1
		if cur == b:
			found = true
			break
		for nb in _nav_adj[cur]:
			if int(parent[nb]) == -1:
				parent[nb] = cur
				queue.append(nb)
	if not found:
		return path
	var cur2: int = b
	var rev: Array = []
	while cur2 != a:
		rev.append(Vector2(float(NAV_POINTS[cur2][0]), float(NAV_POINTS[cur2][1])))
		cur2 = int(parent[cur2])
	rev.append(Vector2(float(NAV_POINTS[a][0]), float(NAV_POINTS[a][1])))
	rev.reverse()
	for p in rev:
		path.append(p)
	return path


# ================================================================== Mundo: colisiones y entorno

func _theme() -> Dictionary:
	return MAP_THEMES[clampi(duel_map, 0, MAP_THEMES.size() - 1)]


func _theme_col(key: String) -> Color:
	return Color(str(_theme().get(key, "ffffff")))


func _build_obstacles() -> void:
	_obstacles.clear()
	# Iglesia: nave y torre-campanario (la torre llega hasta la plataforma del rival)
	_obstacles.append({"kind": "box", "x": 0.0, "z": -36.5, "hw": 7.6, "hd": 5.0, "h": 7.8, "wall": true})
	_obstacles.append({"kind": "box", "x": 0.0, "z": -30.2, "hw": 3.25, "hd": 2.95, "h": 8.0, "wall": true})
	for cfg in HOUSES:
		_obstacles.append({"kind": "box", "x": float(cfg.x), "z": float(cfg.z), "hw": float(cfg.w) * 0.5, "hd": float(cfg.d) * 0.5, "h": float(cfg.h) + 0.4, "wall": true})
	for c in CRATES:
		_obstacles.append({"kind": "box", "x": float(c[0]), "z": float(c[1]), "hw": float(c[2]) * 0.5, "hd": float(c[4]) * 0.5, "h": float(c[3]), "wall": false})
	for b in BARRELS:
		_obstacles.append({"kind": "cyl", "x": float(b[0]), "z": float(b[1]), "r": 0.46, "h": 1.06, "wall": false})
	for s in STALLS:
		_obstacles.append({"kind": "box", "x": float(s[0]), "z": float(s[1]), "hw": 1.95, "hd": 1.08, "h": 2.6, "wall": true})
	for lw in LOW_WALLS:
		_obstacles.append({"kind": "box", "x": float(lw[0]), "z": float(lw[1]), "hw": float(lw[2]), "hd": float(lw[3]), "h": float(lw[4]), "wall": true})
	for w in WAGONS:
		_obstacles.append({"kind": "box", "x": float(w[0]), "z": float(w[1]), "hw": 1.35, "hd": 0.78, "h": 1.38, "wall": false})
	_obstacles.append({"kind": "cyl", "x": FOUNTAIN.x, "z": FOUNTAIN.y, "r": 2.15, "h": 1.2, "wall": false})
	_obstacles.append({"kind": "cyl", "x": WELL.x, "z": WELL.y, "r": 1.18, "h": 1.05, "wall": false})
	for t in TREES:
		_obstacles.append({"kind": "cyl", "x": float(t[0]), "z": float(t[1]), "r": 0.5, "h": 2.6, "wall": false})
	if duel_map == 1:
		for cb in [[-7.45, 38.0, 2.6, 1.35], [7.45, 37.4, 2.6, 1.35]]:
			_obstacles.append({"kind": "box", "x": float(cb[0]), "z": float(cb[1]), "hw": float(cb[2]) * 0.5, "hd": float(cb[3]) * 0.5, "h": 1.05, "wall": false})
	elif duel_map == 2:
		for cc in [[-7.35, 38.6], [7.35, 36.8], [-7.3, 7.0], [7.3, 2.0]]:
			_obstacles.append({"kind": "cyl", "x": float(cc[0]), "z": float(cc[1]), "r": 0.32, "h": 2.3, "wall": false})


func _add_ground_rect(x: float, z: float, w: float, d: float, col: Color, y: float = 0.03) -> void:
	art.box(Vector3(w, 0.035, d), art.board(col, {"tex": "board", "uv": 2.4, "outline": 0.0}), Vector3(x, y, z), Vector3.ZERO, self, "Path")


func _ground_disc(cx: float, cz: float, r: float, col: Color, y: float = 0.06) -> void:
	var pts := PackedVector2Array()
	var cpts: PackedVector2Array = art.circle_points(r, Vector2(cx, cz), 40)
	for p in cpts:
		pts.append(p)
	art.ground_cutout(pts, 0.05, col, y, self, 0.0, {"tex": "board", "uv": 1.2, "outline": 0.04})


func _build_environment() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = _theme_col("sky")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = _theme_col("ambient")
	env.ambient_light_energy = 0.8
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42.0, -32.0, 0.0)
	sun.light_color = _theme_col("sun")
	sun.light_energy = float(_theme().sun_e)
	sun.shadow_enabled = false
	add_child(sun)
	art.box(Vector3(320, 0.2, 320), art.board(_theme_col("ground"), {"tex": "board", "uv": 30.0, "outline": 0.0}), Vector3(0, -0.1, 0), Vector3.ZERO, self, "Ground")
	# Calles, plaza y callejones
	var c_path := _theme_col("path")
	var c_path2 := _theme_col("path2")
	var c_plaza := _theme_col("plaza")
	var c_stone := _theme_col("stone")
	_add_ground_rect(0.0, 1.0, 15.0, 92.0, c_path, 0.020)
	_add_ground_rect(-24.5, 11.0, 11.0, 72.0, c_path2, 0.024)
	_add_ground_rect(24.5, 11.0, 11.0, 72.0, c_path2, 0.024)
	_add_ground_rect(0.0, 8.5, 91.0, 10.0, c_path2.lightened(0.04), 0.028)
	_add_ground_rect(0.0, -13.5, 62.0, 27.0, c_plaza, 0.032)
	_add_ground_rect(0.0, -27.1, 9.0, 1.6, c_path2, 0.040)
	_add_ground_rect(0.0, -13.5, 2.2, 27.0, c_stone, 0.036)
	_add_ground_rect(-30.6, -13.5, 1.3, 27.0, c_stone, 0.036)
	_add_ground_rect(30.6, -13.5, 1.3, 27.0, c_stone, 0.036)
	_ground_disc(FOUNTAIN.x, FOUNTAIN.y, 3.6, c_stone.darkened(0.05), 0.052)
	_ground_disc(WELL.x, WELL.y, 2.4, c_stone.darkened(0.08), 0.052)
	# Parterres de flores junto a la plaza (desierto: matorrales secos)
	var bed_col: Color = Color("6f8f4b") if duel_map != 2 else Color("b99a5e")
	for gx in [-20.5, 20.5]:
		for gz in [-7.0, -19.5]:
			art.box(Vector3(3.4, 0.16, 1.4), art.board(bed_col, {"tex": "board", "uv": 1.0}), Vector3(gx, 0.10, gz), Vector3.ZERO, self, "FlowerBed")
			for fi in 4:
				var fx: float = gx - 1.2 + 0.8 * float(fi)
				var fcol: Color = [art.RED, art.MUSTARD, art.CREAM, art.RED][fi] if duel_map != 2 else [Color("c98f55"), Color("e0b87a"), Color("a87a48"), Color("d9a86c")][fi]
				art.cutout(art.circle_points(0.17, Vector2(fx, 0.42), 12), 0.05, fcol, Vector3(0, 0, gz + 0.72), Vector3.ZERO, self, 0.035, {"tex": "paper"})

func _build_sky() -> void:
	var sky_tint: Color = _theme_col("sky_tint")
	var sky_mat: StandardMaterial3D = art.textured_unshaded(art.tex("sky"), sky_tint)
	var walls := [
		[Vector2(300, 110), Vector3(0.0, 25.0, -80.0), Vector3.ZERO],
		[Vector2(300, 110), Vector3(0.0, 25.0, 80.0), Vector3(0.0, 180.0, 0.0)],
		[Vector2(300, 110), Vector3(-80.0, 25.0, 0.0), Vector3(0.0, 90.0, 0.0)],
		[Vector2(300, 110), Vector3(80.0, 25.0, 0.0), Vector3(0.0, -90.0, 0.0)],
	]
	for w in walls:
		var sky: MeshInstance3D = art.quad(w[0], sky_mat, w[1], w[2], self, "Sky")
		sky.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var roof: MeshInstance3D = art.quad(Vector2(300, 300), art.textured_unshaded(art.tex("skyroof"), sky_tint), Vector3(0.0, 80.0, 0.0), Vector3(-90.0, 0.0, 0.0), self, "SkyRoof")
	roof.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var sx := 24.0
	var sy := 18.0
	var sun_cols: Array = [Color("fbe0ae"), Color("fff3d6"), Color("fff0b8")] if duel_map != 2 else [Color("fff3c4"), Color("ffcf5a"), Color("fff0a0")]
	art.cutout(art.circle_points(5.6, Vector2.ZERO, 48), 0.05, sun_cols[0], Vector3(sx, sy, -74.0), Vector3.ZERO, self, 0.0, {"tex": "paper"})
	art.cutout(art.circle_points(4.0, Vector2.ZERO, 44), 0.06, sun_cols[1], Vector3(sx, sy, -73.8), Vector3.ZERO, self, 0.0, {"tex": "paper"})
	art.cutout(art.circle_points(2.8, Vector2.ZERO, 40), 0.06, sun_cols[2], Vector3(sx, sy, -73.6), Vector3.ZERO, self, 0.0, {"tex": "paper"})
	var data := [
		[Vector3(-24.0, 24.0, -70.0), 7.6, Color("fff1da"), 0.65, 0.07, 0.0, 0.0],
		[Vector3(6.0, 29.0, -69.0), 8.6, Color("ffe9cc"), 0.7, 0.055, 1.7, 0.0],
		[Vector3(-46.0, 20.0, -68.0), 6.6, Color("fff1da"), 0.6, 0.08, 3.1, 0.0],
		[Vector3(48.0, 21.0, -68.0), 7.2, Color("ffe9cc"), 0.6, 0.06, 4.4, 0.0],
		[Vector3(18.0, 34.0, -71.0), 5.8, Color("fff1da"), 0.55, 0.09, 5.2, 0.0],
		[Vector3(-34.0, 32.0, -70.0), 6.4, Color("ffe9cc"), 0.55, 0.07, 2.4, 0.0],
		[Vector3(-72.0, 26.0, -14.0), 7.0, Color("fff1da"), 0.5, 0.06, 1.2, 90.0],
		[Vector3(-72.0, 22.0, 26.0), 6.2, Color("ffe9cc"), 0.5, 0.07, 3.6, 90.0],
		[Vector3(72.0, 25.0, 12.0), 7.2, Color("fff1da"), 0.55, 0.06, 2.0, -90.0],
		[Vector3(72.0, 21.0, -30.0), 6.0, Color("ffe9cc"), 0.5, 0.08, 4.8, -90.0],
		[Vector3(-16.0, 24.0, 72.0), 6.8, Color("fff1da"), 0.55, 0.07, 5.8, 180.0],
		[Vector3(22.0, 27.0, 72.0), 7.4, Color("ffe9cc"), 0.6, 0.06, 0.9, 180.0],
	]
	if duel_map == 2:
		data = data.slice(0, 4)
	elif duel_map == 1:
		for di in data.size():
			data[di][2] = Color("eef6fb") if di % 2 == 0 else Color("dbe8f2")
	for d in data:
		var p: Vector3 = d[0]
		var c: Node3D = art.make_cloud(float(d[1]), d[2] as Color)
		c.position = p
		c.rotation_degrees.y = float(d[6])
		add_child(c)
		_clouds.append({"node": c, "x": p.x, "y": p.y, "amp": float(d[3]), "speed": float(d[4]), "phase": float(d[5])})


func _ridge_y(base_y: float, peaks: Array, x: float) -> float:
	var y: float = base_y
	for pk in peaks:
		var d: float = absf(x - float(pk[0])) / float(pk[2])
		if d < 1.0:
			y = maxf(y, base_y + float(pk[1]) * pow(cos(d * PI * 0.5), 0.9))
	return y


func _ridge_poly(base_y: float, peaks: Array, width: float, samples: int = 140) -> PackedVector2Array:
	var half_w: float = width * 0.5
	var pts := PackedVector2Array()
	for i in samples + 1:
		var x: float = lerpf(-half_w, half_w, float(i) / float(samples))
		pts.append(Vector2(x, _ridge_y(base_y, peaks, x)))
	pts.append(Vector2(half_w, -2.0))
	pts.append(Vector2(-half_w, -2.0))
	return pts


func _build_backdrop() -> void:
	var far_col: Color = _theme_col("far")
	var mid_col: Color = _theme_col("mid")
	var far_peaks := [[-56.0, 13.0, 21.0], [-24.0, 9.4, 15.0], [4.0, 7.0, 13.0], [28.0, 10.2, 16.0], [58.0, 13.4, 20.0]]
	art.cutout(_ridge_poly(0.6, far_peaks, 200.0), 0.25, far_col, Vector3(0, 0, -66.0), Vector3.ZERO, self, 0.10, {"tex": "board", "uv": 0.85})
	var mid_peaks := [[-46.0, 10.2, 15.0], [-19.0, 7.6, 12.0], [4.0, 5.6, 11.0], [26.0, 8.0, 12.0], [48.0, 10.6, 15.0]]
	art.cutout(_ridge_poly(0.2, mid_peaks, 170.0), 0.26, mid_col, Vector3(0, 0, -56.0), Vector3.ZERO, self, 0.10, {"tex": "board", "uv": 0.85})
	var side_far := [[-40.0, 11.0, 18.0], [-10.0, 7.4, 14.0], [18.0, 9.2, 15.0], [44.0, 11.8, 18.0]]
	for cfg in [[Vector3(-68.0, 0.0, 0.0), 90.0], [Vector3(68.0, 0.0, 0.0), -90.0], [Vector3(0.0, 0.0, 68.0), 180.0]]:
		art.cutout(_ridge_poly(0.6, side_far, 190.0), 0.25, far_col, cfg[0] as Vector3, Vector3(0, float(cfg[1]), 0), self, 0.10, {"tex": "board", "uv": 0.85})
	var side_mid := [[-36.0, 8.6, 14.0], [-8.0, 5.8, 11.0], [16.0, 7.4, 12.0], [40.0, 9.4, 15.0]]
	for cfg2 in [[Vector3(-58.0, 0.0, 0.0), 90.0], [Vector3(58.0, 0.0, 0.0), -90.0], [Vector3(0.0, 0.0, 58.0), 180.0]]:
		art.cutout(_ridge_poly(0.2, side_mid, 170.0), 0.26, mid_col, cfg2[0] as Vector3, Vector3(0, float(cfg2[1]), 0), self, 0.10, {"tex": "board", "uv": 0.85})
	# Pinos perimetrales fuera de los limites jugables
	var pines := [
		[-50.5, -36.0, 9.0, "6e8a55"], [-50.0, -22.0, 8.2, "7d9660"], [-50.6, -6.0, 8.8, "6e8a55"],
		[-50.0, 10.0, 9.0, "7d9660"], [-50.6, 26.0, 8.4, "6e8a55"], [-50.0, 40.0, 9.2, "7d9660"],
		[50.5, -36.0, 9.0, "7d9660"], [50.0, -22.0, 8.4, "6e8a55"], [50.6, -6.0, 8.6, "7d9660"],
		[50.0, 10.0, 9.2, "6e8a55"], [50.6, 26.0, 8.2, "7d9660"], [50.0, 40.0, 9.0, "6e8a55"],
		[-36.0, -50.0, 9.4, "5f7d43"], [-24.0, -50.5, 8.6, "6b8b4b"], [-12.0, -50.0, 9.2, "5f7d43"],
		[0.0, -50.5, 8.8, "6b8b4b"], [12.0, -50.0, 9.4, "5f7d43"], [24.0, -50.5, 8.6, "6b8b4b"],
		[36.0, -50.0, 9.2, "5f7d43"],
		[-38.0, 52.0, 9.0, "6b8b4b"], [-26.0, 52.5, 8.4, "5f7d43"], [-13.0, 52.0, 9.2, "6b8b4b"],
		[0.0, 52.5, 8.8, "5f7d43"], [13.0, 52.0, 9.2, "6b8b4b"], [26.0, 52.5, 8.4, "5f7d43"],
		[38.0, 52.0, 9.0, "6b8b4b"],
	]
	for p in pines:
		if duel_map == 1 and int(absf(float(p[0]))) < 45 and absf(float(p[1])) > 30:
			continue
		var pine_col: Color = Color(str(p[3]))
		if duel_map == 2:
			if absf(float(p[1])) > 45 or absf(float(p[0])) > 45:
				continue
			pine_col = Color("a8865a") if int(absf(float(p[0]))) % 2 == 0 else Color("b89464")
		elif duel_map == 1:
			pine_col = Color("5f8a8a") if int(absf(float(p[0]))) % 2 == 0 else Color("6d9996")
		var pine: Node3D = art.make_pine(float(p[2]), pine_col)
		pine.position = Vector3(float(p[0]), 0.0, float(p[1]))
		add_child(pine)


func _build_fence_span(center: Vector3, length: float, rot_y: float, h: float = 2.0) -> void:
	var x0 := -length * 0.5
	var x1 := length * 0.5
	var pts := PackedVector2Array()
	pts.append(Vector2(x0, 0.0))
	pts.append(Vector2(x0, h - 0.18))
	var count: int = maxi(18, int((x1 - x0) / 0.62))
	for i in count:
		var a: float = lerpf(x0, x1, float(i) / float(count))
		var b: float = lerpf(x0, x1, float(i + 0.78) / float(count))
		pts.append(Vector2(a, h - 0.18))
		pts.append(Vector2((a + b) * 0.5, h))
		pts.append(Vector2(b, h - 0.18))
	pts.append(Vector2(x1, 0.0))
	art.cutout(pts, 0.16, art.KRAFT_LIGHT, center, Vector3(0.0, rot_y, 0.0), self, 0.05, {"tex": "board", "uv": 0.7})
	art.cutout(art.rect_points(x0 - 0.08, 0.42, x1 + 0.08, 0.58), 0.2, art.KRAFT_DARK, center, Vector3(0.0, rot_y, 0.0), self, 0.04)
	art.cutout(art.rect_points(x0 - 0.08, 0.95, x1 + 0.08, 1.09), 0.2, art.KRAFT_DARK, center, Vector3(0.0, rot_y, 0.0), self, 0.04)


# ================================================================== Mundo: pueblo, iglesia y plaza
func _window_local(root: Node3D, lx: float, ly: float, lz: float, lit: bool, k: float = 1.0, shutter_col: Color = Color("3f6f6b"), shutters: bool = true, flowers: bool = false) -> void:
	var hw: float = 0.50 * k
	var hh: float = 0.58 * k
	art.cutout(art.rounded_rect_points(lx - hw - 0.09 * k, ly - hh - 0.09 * k, lx + hw + 0.09 * k, ly + hh + 0.09 * k, 0.11 * k, 3), 0.10, art.INK, Vector3(0, 0, lz), Vector3.ZERO, root, 0.03)
	var pane: Color = Color("ffd979") if lit else Color("a7cfcc")
	art.cutout(art.rect_points(lx - hw + 0.01 * k, ly - hh + 0.01 * k, lx + hw - 0.01 * k, ly + hh - 0.01 * k), 0.06, pane, Vector3(0, 0, lz + 0.06), Vector3.ZERO, root, 0.0, {"tex": "paper"})
	art.cutout(art.rect_points(lx - 0.04 * k, ly - hh + 0.01 * k, lx + 0.04 * k, ly + hh - 0.01 * k), 0.06, art.INK, Vector3(0, 0, lz + 0.10), Vector3.ZERO, root, 0.0)
	art.cutout(art.rect_points(lx - hw + 0.01 * k, ly - 0.04 * k, lx + hw - 0.01 * k, ly + 0.04 * k), 0.06, art.INK, Vector3(0, 0, lz + 0.105), Vector3.ZERO, root, 0.0)
	# Alfeizar y dintel de madera
	art.cutout(art.rounded_rect_points(lx - hw - 0.16 * k, ly - hh - 0.21 * k, lx + hw + 0.16 * k, ly - hh - 0.07 * k, 0.03 * k, 2), 0.11, art.KRAFT_LIGHT, Vector3(0, 0, lz + 0.045), Vector3.ZERO, root, 0.03 * k, {"tex": "paper"})
	art.cutout(art.rounded_rect_points(lx - hw - 0.14 * k, ly + hh + 0.03 * k, lx + hw + 0.14 * k, ly + hh + 0.16 * k, 0.03 * k, 2), 0.11, art.KRAFT_DARK, Vector3(0, 0, lz + 0.045), Vector3.ZERO, root, 0.03 * k, {"tex": "paper"})
	if shutters:
		for s in [-1.0, 1.0]:
			var cx: float = lx + s * (hw + 0.29 * k)
			art.cutout(art.rounded_rect_points(cx - 0.17 * k, ly - hh, cx + 0.17 * k, ly + hh, 0.035 * k, 2), 0.07, shutter_col, Vector3(0, 0, lz + 0.01), Vector3.ZERO, root, 0.032 * k, {"tex": "paper"})
			art.cutout(art.rect_points(cx - 0.17 * k, ly - 0.03 * k, cx + 0.17 * k, ly + 0.03 * k), 0.04, shutter_col.darkened(0.22), Vector3(0, 0, lz + 0.06), Vector3.ZERO, root, 0.0)
	if flowers:
		var fy: float = ly - hh - 0.46 * k
		art.cutout(art.rounded_rect_points(lx - hw - 0.06 * k, fy, lx + hw + 0.06 * k, fy + 0.24 * k, 0.05 * k, 2), 0.12, Color("6c8f4c"), Vector3(0, 0, lz + 0.10), Vector3.ZERO, root, 0.035, {"tex": "paper"})
		for fi in 3:
			var fx: float = lx - 0.29 * k + 0.29 * float(fi) * k
			art.cutout(art.circle_points(0.095 * k, Vector2(fx, fy + 0.25 * k), 12), 0.05, [art.RED, art.MUSTARD, art.CREAM][fi], Vector3(0, 0, lz + 0.16), Vector3.ZERO, root, 0.03, {"tex": "paper"})


func _house(cfg: Dictionary) -> void:
	var x: float = float(cfg.x)
	var z: float = float(cfg.z)
	var w: float = float(cfg.w)
	var d: float = float(cfg.d)
	var h: float = float(cfg.h)
	var front: String = str(cfg.front)
	var wall: Color = Color(str(cfg.wall))
	var roof: Color = Color(str(cfg.roof))
	if duel_map == 1:
		wall = wall.lerp(Color("e6e2d4"), 0.45)
		roof = roof.lerp(Color("3f6f8f"), 0.62)
	elif duel_map == 2:
		wall = wall.lerp(Color("f0d6a8"), 0.55)
		roof = roof.lerp(Color("b87a3c"), 0.60)
	var num: String = str(cfg.n)
	var roof_h: float = d * 0.24 + 0.55
	art.blob_shadow(self, Vector3(x, 0.03, z), w * 0.82, d * 1.05, 0.36)
	# Zocalo y cuerpo
	art.box(Vector3(w + 0.12, 0.36, d + 0.12), art.board(wall.darkened(0.17), {"tex": "board", "uv": 1.0}), Vector3(x, 0.18, z), Vector3.ZERO, self, "HouseBase")
	art.box(Vector3(w - 0.08, h - 0.34, d - 0.08), art.board(wall, {"tex": "board", "uv": 1.0, "outline": 0.055}), Vector3(x, 0.34 + (h - 0.34) * 0.5, z), Vector3.ZERO, self, "HouseWall")
	# Tejado a dos aguas (prisma de carton)
	art.cutout(PackedVector2Array([Vector2(-(d * 0.5 + 0.46), 0.0), Vector2(d * 0.5 + 0.46, 0.0), Vector2(0.0, roof_h)]), w + 0.92, roof, Vector3(x, h, z), Vector3(0.0, 90.0, 0.0), self, 0.075, {"tex": "board", "uv": 0.9})
	# Cumbrera y chimenea
	art.box(Vector3(0.18, 0.14, d + 0.96), art.board(roof.darkened(0.22), {"tex": "paper"}), Vector3(x, h + roof_h - 0.02, z), Vector3.ZERO, self, "Ridge")
	var chim_x: float = x + (w * 0.30 if int(num) % 2 == 0 else -w * 0.30)
	var chim_z: float = z - d * 0.18
	art.box(Vector3(0.78, 2.0, 0.78), art.board(Color("b56a4a"), {"tex": "board", "uv": 1.2}), Vector3(chim_x, h + 0.85, chim_z), Vector3.ZERO, self, "Chimney")
	art.box(Vector3(1.0, 0.16, 1.0), art.board(Color("8f5238"), {"tex": "board", "uv": 1.2}), Vector3(chim_x, h + 1.9, chim_z), Vector3.ZERO, self, "ChimneyCap")
	# Fachada orientada a la calle
	var froot := Node3D.new()
	froot.name = "Facade"
	froot.position = Vector3(x, 0.0, z)
	froot.rotation_degrees.y = 90.0 if front == "+x" else -90.0
	add_child(froot)
	var lz: float = d * 0.5 + 0.02
	var door_w: float = 0.66
	var door_lx: float = -d * 0.29
	# Marco y puerta
	art.cutout(art.rounded_rect_points(door_lx - door_w - 0.14, 0.02, door_lx + door_w + 0.14, 2.46, 0.28, 4), 0.11, art.KRAFT_DARK, Vector3(0, 0, lz), Vector3.ZERO, froot, 0.04, {"tex": "paper"})
	art.cutout(art.rounded_rect_points(door_lx - door_w, 0.04, door_lx + door_w, 2.32, 0.22, 4), 0.09, Color("5d3a22"), Vector3(0, 0, lz + 0.06), Vector3.ZERO, froot, 0.05, {"tex": "paper"})
	art.cutout(art.rect_points(door_lx - 0.035, 0.10, door_lx + 0.035, 2.16), 0.05, Color("2f1a0e"), Vector3(0, 0, lz + 0.11), Vector3.ZERO, froot, 0.0)
	for py in [0.62, 1.56]:
		art.cutout(art.rounded_rect_points(door_lx - 0.48, py - 0.30, door_lx - 0.10, py + 0.30, 0.05, 3), 0.04, Color("70472a"), Vector3(0, 0, lz + 0.105), Vector3.ZERO, froot, 0.0)
		art.cutout(art.rounded_rect_points(door_lx + 0.10, py - 0.30, door_lx + 0.48, py + 0.30, 0.05, 3), 0.04, Color("70472a"), Vector3(0, 0, lz + 0.105), Vector3.ZERO, froot, 0.0)
	art.cutout(art.circle_points(0.075, Vector2(door_lx + 0.40, 1.18), 14), 0.06, art.MUSTARD, Vector3(0, 0, lz + 0.14), Vector3.ZERO, froot, 0.03, {"tex": "paper"})
	# Toldo pequeno sobre la puerta y escalon
	art.box(Vector3(1.9, 0.11, 0.62), art.board(roof, {"tex": "board", "uv": 1.0}), Vector3(door_lx, 2.66, lz + 0.28), Vector3(16.0, 0.0, 0.0), froot, "DoorAwning")
	art.box(Vector3(1.8, 0.14, 0.62), art.board(Color("d9c199"), {"tex": "board", "uv": 1.2}), Vector3(door_lx, 0.07, lz + 0.36), Vector3.ZERO, froot, "DoorStep")
	# Ventanas de planta baja y planta alta
	var lit_i: int = int(num)
	_window_local(froot, d * 0.04, 1.66, lz, lit_i % 2 == 0, 0.95, roof.darkened(0.12), true, lit_i % 3 == 0)
	_window_local(froot, d * 0.31, 1.66, lz, lit_i % 3 == 0, 0.95, roof.darkened(0.12), true, false)
	var up_y: float = h - 1.24
	for ui in 3:
		var ulx: float = (-d * 0.29) + float(ui) * (d * 0.29)
		_window_local(froot, ulx, up_y, lz, (lit_i + ui) % 2 == 1, 0.95, roof.darkened(0.12), true, ui == 1 and lit_i % 2 == 0)
	# Placa con el numero de la casa
	art.cutout(art.rounded_rect_points(door_lx + 1.02, 1.86, door_lx + 1.72, 2.30, 0.06, 3), 0.08, art.CREAM, Vector3(0, 0, lz + 0.03), Vector3.ZERO, froot, 0.035, {"tex": "paper"})
	var plate: Label3D = art.stamp(froot, num, Vector3(door_lx + 1.37, 1.98, lz + 0.11), 0.26, art.INK)
	plate.position = Vector3(door_lx + 1.37, 1.98, lz + 0.11)
	# Ventanas en los laterales (los muros que dan a norte y sur)
	for side in [1.0, -1.0]:
		var sroot := Node3D.new()
		sroot.position = Vector3(x, 0.0, z + side * (d * 0.5 + 0.02))
		sroot.rotation_degrees.y = 0.0 if side > 0.0 else 180.0
		add_child(sroot)
		_window_local(sroot, -w * 0.25, 1.7, 0.0, (lit_i + int(side)) % 2 == 0, 0.95, roof.darkened(0.12), true, false)
		_window_local(sroot, w * 0.25, 1.7, 0.0, (lit_i + 1) % 3 == 0, 0.95, roof.darkened(0.12), true, false)
		if h > 4.5:
			_window_local(sroot, 0.0, h - 1.26, 0.0, lit_i % 2 == 1, 0.9, roof.darkened(0.12), true, lit_i % 3 == 0)


func _build_town() -> void:
	for cfg in HOUSES:
		_house(cfg)


func _build_church() -> void:
	var wall: Color = Color("f2deba").lerp(_theme_col("wall"), 0.4)
	var stone: Color = Color("d8bf96").lerp(_theme_col("stone"), 0.4)
	var roof: Color = Color("b8563a").lerp(_theme_col("roof"), 0.65)
	var dark := Color("5d3a22")
	# Escalinata y nave
	art.box(Vector3(9.8, 0.16, 1.5), art.board(stone, {"tex": "board", "uv": 1.2}), Vector3(0, 0.08, -26.8), Vector3.ZERO, self, "ChurchStep")
	art.box(Vector3(8.4, 0.30, 1.1), art.board(stone.darkened(0.08), {"tex": "board", "uv": 1.2}), Vector3(0, 0.15, -27.2), Vector3.ZERO, self, "ChurchStep")
	art.blob_shadow(self, Vector3(0, 0.03, -36.6), 10.0, 7.4, 0.34)
	art.box(Vector3(14.4, 5.0, 9.8), art.board(wall, {"tex": "board", "uv": 1.0, "outline": 0.06}), Vector3(0, 2.5, -36.6), Vector3.ZERO, self, "ChurchNave")
	art.box(Vector3(14.8, 0.42, 10.2), art.board(stone.darkened(0.12), {"tex": "board", "uv": 1.1}), Vector3(0, 0.21, -36.6), Vector3.ZERO, self, "ChurchPlinth")
	# Tejado a dos aguas con la cumbrera a lo largo (mirando al sur)
	art.cutout(PackedVector2Array([Vector2(-7.9, 0.0), Vector2(7.9, 0.0), Vector2(0.0, 3.1)]), 10.3, roof, Vector3(0, 5.0, -36.6), Vector3.ZERO, self, 0.09, {"tex": "board", "uv": 0.9})
	art.box(Vector3(0.2, 0.16, 10.5), art.board(roof.darkened(0.22), {"tex": "paper"}), Vector3(0, 8.06, -36.6), Vector3.ZERO, self, "ChurchRidge")
	# Cruz sobre el tejado
	art.box(Vector3(0.16, 1.5, 0.16), art.board(art.KRAFT_DEEP, {"tex": "paper"}), Vector3(0, 9.3, -36.6), Vector3.ZERO, self, "Cross")
	art.box(Vector3(0.86, 0.16, 0.16), art.board(art.KRAFT_DEEP, {"tex": "paper"}), Vector3(0, 9.62, -36.6), Vector3.ZERO, self, "Cross")
	# Ventanas laterales de la nave
	for side in [-1.0, 1.0]:
		for zi in 3:
			var zz: float = -33.8 - float(zi) * 2.55
			var sroot := Node3D.new()
			sroot.position = Vector3(side * 7.18, 0.0, zz)
			sroot.rotation_degrees.y = 90.0 if side > 0.0 else -90.0
			add_child(sroot)
			_window_local(sroot, 0.0, 2.55, 0.05, (zi + int(side)) % 2 == 0, 1.15, art.TEAL_DARK, false, false)
	# Ventanas frontales de la nave a ambos lados del campanario
	_window_local(self, 5.15, 2.6, -31.66, true, 1.2, art.TEAL_DARK, false, false)
	_window_local(self, -5.15, 2.6, -31.66, false, 1.2, art.TEAL_DARK, false, false)
	# Torre-campanario
	art.box(Vector3(5.6, 7.64, 5.6), art.board(wall, {"tex": "board", "uv": 1.0, "outline": 0.055}), Vector3(0, 3.82, -30.2), Vector3.ZERO, self, "TowerShaft")
	for by in [1.15, 3.6, 6.9, 7.62]:
		art.box(Vector3(5.92, 0.22, 5.92), art.board(stone, {"tex": "board", "uv": 1.1}), Vector3(0, by, -30.2), Vector3.ZERO, self, "TowerBand")
	# Puerta de la iglesia
	var zf: float = -27.40
	art.cutout(art.rounded_rect_points(-1.05, 0.0, 1.05, 2.78, 0.42, 4), 0.12, art.KRAFT_DARK, Vector3(0, 0, zf + 0.05), Vector3.ZERO, self, 0.05, {"tex": "paper"})
	art.cutout(art.rounded_rect_points(-0.88, 0.02, 0.88, 2.56, 0.36, 4), 0.10, dark, Vector3(0, 0, zf + 0.11), Vector3.ZERO, self, 0.06, {"tex": "paper"})
	art.cutout(art.rect_points(-0.045, 0.08, 0.045, 2.38), 0.05, Color("2f1a0e"), Vector3(0, 0, zf + 0.18), Vector3.ZERO, self, 0.0)
	for py in [0.7, 1.62]:
		art.cutout(art.rounded_rect_points(-0.72, py - 0.32, -0.16, py + 0.32, 0.06, 3), 0.04, Color("70472a"), Vector3(0, 0, zf + 0.19), Vector3.ZERO, self, 0.0)
		art.cutout(art.rounded_rect_points(0.16, py - 0.32, 0.72, py + 0.32, 0.06, 3), 0.04, Color("70472a"), Vector3(0, 0, zf + 0.19), Vector3.ZERO, self, 0.0)
	for hx in [-0.20, 0.20]:
		art.cutout(art.circle_points(0.075, Vector2(hx, 1.32), 14), 0.06, art.MUSTARD, Vector3(0, 0, zf + 0.22), Vector3.ZERO, self, 0.03, {"tex": "paper"})
	art.stamp(self, "IGLESIA", Vector3(0, 3.12, zf + 0.13), 0.30, art.INK)
	# Reloj del campanario
	art.cutout(art.circle_points(1.06, Vector2.ZERO, 36), 0.12, art.INK, Vector3(0, 5.62, zf + 0.07), Vector3.ZERO, self, 0.045)
	art.cutout(art.circle_points(0.93, Vector2.ZERO, 34), 0.10, art.MUSTARD, Vector3(0, 5.62, zf + 0.12), Vector3.ZERO, self, 0.03, {"tex": "paper"})
	art.cutout(art.circle_points(0.78, Vector2.ZERO, 32), 0.08, art.CREAM, Vector3(0, 5.62, zf + 0.17), Vector3.ZERO, self, 0.025, {"tex": "paper"})
	for ti in 12:
		var ang: float = TAU * float(ti) / 12.0
		var tick := Vector2(cos(ang), sin(ang))
		art.cutout(art.rotated_rect_points(tick * 0.64, 0.10 if ti % 3 == 0 else 0.055, 0.11 if ti % 3 == 0 else 0.06, rad_to_deg(ang) + 90.0), 0.04, art.INK, Vector3(0, 5.62, zf + 0.24), Vector3.ZERO, self, 0.0)
	art.cutout(art.rect_points(-0.045, 0.02, 0.045, 0.56), 0.05, art.INK, Vector3(0, 5.62, zf + 0.27), Vector3.ZERO, self, 0.0)
	art.cutout(art.rotated_rect_points(Vector2(0.22, 5.62 - 0.14), 0.44, 0.10, 28.0), 0.05, art.INK, Vector3(0, 0, zf + 0.27), Vector3.ZERO, self, 0.0)
	art.cutout(art.circle_points(0.10, Vector2.ZERO, 12), 0.05, art.RED, Vector3(0, 5.62, zf + 0.31), Vector3.ZERO, self, 0.02, {"tex": "paper"})
	# Ventanas gemelas bajo el reloj
	for sx in [-1.7, 1.7]:
		art.cutout(art.rounded_rect_points(sx - 0.36, 3.7, sx + 0.36, 4.85, 0.32, 4), 0.09, art.INK, Vector3(0, 0, zf + 0.08), Vector3.ZERO, self, 0.035)
		art.cutout(art.rounded_rect_points(sx - 0.25, 3.78, sx + 0.25, 4.75, 0.24, 4), 0.07, Color("7fa9a6"), Vector3(0, 0, zf + 0.14), Vector3.ZERO, self, 0.025, {"tex": "paper"})
		art.cutout(art.rect_points(sx - 0.03, 3.78, sx + 0.03, 4.75), 0.04, art.INK, Vector3(0, 0, zf + 0.19), Vector3.ZERO, self, 0.0)
	# Plataforma del campanario (el rival se asoma aqui, y=8.06)
	art.box(Vector3(6.9, 0.36, 7.1), art.board(stone, {"tex": "board", "uv": 1.2}), Vector3(0, 7.88, -30.2), Vector3.ZERO, self, "PerchFloor")
	art.box(Vector3(7.15, 0.14, 7.35), art.board(stone.darkened(0.16), {"tex": "board", "uv": 1.2}), Vector3(0, 7.69, -30.2), Vector3.ZERO, self, "PerchCorbel")
	# Parapeto bajo (solo visual: no bloquea los disparos)
	for px in [-3.1, 3.1]:
		for pz in [-33.3, -27.1]:
			art.box(Vector3(0.5, 0.82, 0.5), art.board(wall.darkened(0.08), {"tex": "board", "uv": 1.2}), Vector3(px, 8.47, pz), Vector3.ZERO, self, "PerchPost")
	art.box(Vector3(6.0, 0.34, 0.26), art.board(wall, {"tex": "board", "uv": 1.1}), Vector3(0, 8.23, -26.85), Vector3.ZERO, self, "PerchRail")
	art.box(Vector3(0.26, 0.34, 6.0), art.board(wall, {"tex": "board", "uv": 1.1}), Vector3(-3.05, 8.23, -30.3), Vector3.ZERO, self, "PerchRail")
	art.box(Vector3(0.26, 0.34, 6.0), art.board(wall, {"tex": "board", "uv": 1.1}), Vector3(3.05, 8.23, -30.3), Vector3.ZERO, self, "PerchRail")
	art.box(Vector3(6.0, 0.34, 0.26), art.board(wall, {"tex": "board", "uv": 1.1}), Vector3(0, 8.23, -33.65), Vector3.ZERO, self, "PerchRail")
	# Tejadillo del campanario sobre cuatro postes
	for px2 in [-2.95, 2.95]:
		for pz2 in [-33.25, -27.15]:
			art.box(Vector3(0.26, 3.45, 0.26), art.board(art.KRAFT_DEEP, {"tex": "board", "uv": 1.0}), Vector3(px2, 9.79, pz2), Vector3.ZERO, self, "CanopyPost")
	art.cyl(4.75, 1.55, art.board(roof.darkened(0.06), {"tex": "board", "uv": 0.9}), Vector3(0, 12.0, -30.2), Vector3(0, 45.0, 0), self, "CanopyRoof", 0.05, 4)
	art.cyl(0.16, 0.55, art.flat(art.MUSTARD), Vector3(0, 12.9, -30.2), Vector3.ZERO, self, "Finial")
	art.cutout(art.circle_points(0.30, Vector2.ZERO, 16), 0.08, art.MUSTARD, Vector3(0, 13.15, -30.2), Vector3.ZERO, self, 0.04, {"tex": "paper"})
	# Campana
	art.cutout(PackedVector2Array([Vector2(-0.46, 9.2), Vector2(0.46, 9.2), Vector2(0.66, 9.95), Vector2(0.82, 10.12), Vector2(0.30, 10.04), Vector2(0.0, 9.92), Vector2(-0.30, 10.04), Vector2(-0.82, 10.12), Vector2(-0.66, 9.95)]), 0.18, Color("d9a33a"), Vector3(0, 0, -31.7), Vector3.ZERO, self, 0.055, {"tex": "paper"})
	art.cutout(art.circle_points(0.18, Vector2(0, 11.38), 14), 0.10, art.KRAFT_DEEP, Vector3(0, 0, -31.7), Vector3.ZERO, self, 0.035)
	# Cuerda de la campana
	art.box(Vector3(0.06, 1.5, 0.06), art.flat(art.KRAFT_DEEP), Vector3(0.0, 10.75, -31.7), Vector3(0, 0, 0), self, "BellRope")


func _build_square() -> void:
	# --- Fuente de la plaza ---
	var fx0: float = FOUNTAIN.x
	var fz0: float = FOUNTAIN.y
	art.blob_shadow(self, Vector3(fx0, 0.04, fz0), 3.2, 3.2, 0.36)
	art.cyl(2.16, 0.56, art.board(Color("e4d0aa"), {"tex": "board", "uv": 1.2}), Vector3(fx0, 0.28, fz0), Vector3.ZERO, self, "FountainRim")
	art.cyl(1.94, 0.10, _glow_mat(Color("7fc4d6"), 0.95), Vector3(fx0, 0.60, fz0), Vector3.ZERO, self, "FountainWater")
	art.cyl(0.40, 1.35, art.board(Color("d8c29a"), {"tex": "board", "uv": 1.2}), Vector3(fx0, 1.10, fz0), Vector3.ZERO, self, "FountainColumn")
	art.cyl(1.02, 0.22, art.board(Color("e4d0aa"), {"tex": "board", "uv": 1.2}), Vector3(fx0, 1.62, fz0), Vector3.ZERO, self, "FountainBowl")
	art.cyl(0.82, 0.07, _glow_mat(Color("8fd0df"), 0.95), Vector3(fx0, 1.76, fz0), Vector3.ZERO, self, "FountainTop")
	art.cutout(art.star_points(0.36, 0.16, 5, 0.0, Vector2(0, 2.22)), 0.10, art.MUSTARD, Vector3(fx0, 0, fz0), Vector3.ZERO, self, 0.05, {"tex": "paper"})
	art.stamp(self, "PLAZA MAYOR", Vector3(fx0, 2.85, fz0 + 0.15), 0.26, art.CREAM)
	# --- Pozo ---
	var wx0: float = WELL.x
	var wz0: float = WELL.y
	art.blob_shadow(self, Vector3(wx0, 0.04, wz0), 1.9, 1.9, 0.34)
	art.cyl(1.16, 0.98, art.board(Color("d9c29a"), {"tex": "board", "uv": 1.4}), Vector3(wx0, 0.49, wz0), Vector3.ZERO, self, "WellRing")
	art.cyl(0.90, 0.06, art.flat(Color("3c6f7a")), Vector3(wx0, 0.99, wz0), Vector3.ZERO, self, "WellWater")
	for px in [-0.98, 0.98]:
		art.box(Vector3(0.18, 2.15, 0.18), art.board(art.KRAFT_DARK, {"tex": "board", "uv": 1.0}), Vector3(wx0 + px, 1.78, wz0), Vector3.ZERO, self, "WellPost")
	art.box(Vector3(2.2, 0.16, 0.16), art.board(art.KRAFT_DEEP, {"tex": "board", "uv": 1.0}), Vector3(wx0, 2.66, wz0), Vector3.ZERO, self, "WellBeam")
	art.cutout(PackedVector2Array([Vector2(-1.45, 0.0), Vector2(1.45, 0.0), Vector2(0.0, 0.95)]), 1.25, art.RED, Vector3(wx0, 2.82, wz0), Vector3.ZERO, self, 0.06, {"tex": "board", "uv": 0.9})
	art.cyl(0.026, 1.1, art.flat(art.KRAFT_DEEP), Vector3(wx0, 2.2, wz0), Vector3.ZERO, self, "WellRope")
	art.cyl(0.20, 0.30, art.board(art.KRAFT_LIGHT, {"tex": "board", "uv": 1.2}), Vector3(wx0, 1.56, wz0), Vector3.ZERO, self, "WellBucket")
	# --- Puestos de mercado ---
	for si in STALLS.size():
		_stall(float(STALLS[si][0]), float(STALLS[si][1]), si)
	# --- Muros bajos junto a la iglesia ---
	for lw in LOW_WALLS:
		var lx: float = float(lw[0])
		var lz: float = float(lw[1])
		var hw: float = float(lw[2])
		var h: float = float(lw[4])
		art.blob_shadow(self, Vector3(lx, 0.04, lz), hw * 1.2, 1.0, 0.34)
		art.box(Vector3(hw * 2.0, h, 0.86), art.board(Color("e2c79c"), {"tex": "board", "uv": 1.0, "outline": 0.05}), Vector3(lx, h * 0.5, lz), Vector3.ZERO, self, "LowWall")
		art.box(Vector3(hw * 2.0 + 0.18, 0.17, 1.02), art.board(art.KRAFT_DARK, {"tex": "board", "uv": 1.0}), Vector3(lx, h + 0.02, lz), Vector3.ZERO, self, "LowWallCap")
		art.box(Vector3(hw * 2.0 + 0.12, 0.16, 0.96), art.board(art.KRAFT_DARK, {"tex": "board", "uv": 1.0}), Vector3(lx, 0.08, lz), Vector3.ZERO, self, "LowWallBase")
		art.stamp(self, "CUBIERTO", Vector3(lx, h * 0.62, lz + 0.45), 0.18, art.INK)
	# --- Carros ---
	for wi in WAGONS.size():
		_wagon(float(WAGONS[wi][0]), float(WAGONS[wi][1]), wi)
	# --- Banderines entre la plaza y la calle ---
	_bunting_line(-16.2, 5.5, 16.2, 5.5, -8.6, 1.0, 24, 0)
	_bunting_line(-16.2, 5.5, 16.2, 5.5, -19.2, 0.75, 22, 1)
	_bunting_line(-7.2, 4.85, 7.2, 4.85, 13.6, 0.55, 14, 2)
	_bunting_line(-7.2, 4.7, 7.2, 4.7, 28.6, 0.55, 14, 3)


func _stall(sx: float, sz: float, idx: int) -> void:
	var wood := Color("b88753")
	var wood_d := Color("8a5f36")
	art.blob_shadow(self, Vector3(sx, 0.03, sz), 2.55, 1.45, 0.36)
	for px in [-1.72, 1.72]:
		for pz in [-0.88, 0.88]:
			art.box(Vector3(0.14, 2.5, 0.14), art.board(wood_d, {"tex": "board", "uv": 1.0}), Vector3(sx + px, 1.25, sz + pz), Vector3.ZERO, self, "StallPost")
	# Mostrador y mercancia
	art.box(Vector3(3.5, 0.92, 1.58), art.board(wood, {"tex": "board", "uv": 1.0, "outline": 0.05}), Vector3(sx, 0.46, sz), Vector3.ZERO, self, "StallCounter")
	art.box(Vector3(3.68, 0.14, 1.76), art.board(art.KRAFT_LIGHT, {"tex": "board", "uv": 1.0}), Vector3(sx, 0.95, sz), Vector3.ZERO, self, "StallTop")
	var goods: Array = [[art.RED, "apple"], [art.MUSTARD, "cheese"], [Color("6f9a4c"), "melon"], [art.CREAM, "bread"]]
	for gi in 4:
		for gj in 2:
			var gx: float = sx - 1.25 + float(gi) * 0.82
			var gz: float = sz + (-0.32 + 0.64 * float(gj))
			var col: Color = goods[(gi + idx) % goods.size()][0]
			art.cyl(0.20, 0.22, art.board(col, {"tex": "paper"}), Vector3(gx, 1.14, gz), Vector3.ZERO, self, "Goods", 0.18, 12)
			art.cutout(art.circle_points(0.06, Vector2(0, 0), 10), 0.02, art.KRAFT_DEEP, Vector3(gx, 1.29, gz), Vector3.ZERO, self, 0.0)
	# Toldo a rayas inclinado
	var cols: Array = [art.RED, art.CREAM] if idx == 0 else [art.TEAL, art.CREAM]
	for stripe in 6:
		var sxx: float = sx - 2.0 + 0.68 * (float(stripe) + 0.5)
		art.box(Vector3(0.68, 0.10, 2.35), art.board(cols[stripe % 2], {"tex": "paper", "outline": 0.04}), Vector3(sxx, 2.65, sz + 0.08), Vector3(14.0, 0.0, 0.0), self, "StallRoof")
	# Letrero del puesto
	var title: String = "FRUTAS" if idx == 0 else "PAN"
	art.cutout(art.rounded_rect_points(-0.85, 2.92, 0.85, 3.42, 0.10, 3), 0.09, art.KRAFT_LIGHT, Vector3(sx, 0, sz + 1.16), Vector3.ZERO, self, 0.05, {"tex": "paper"})
	var lbl: Label3D = art.stamp(self, title, Vector3(sx, 3.02, sz + 1.22), 0.24, art.INK)
	lbl.position = Vector3(sx, 3.02, sz + 1.22)


func _wagon(wx: float, wz: float, idx: int) -> void:
	var wood := Color("b1804c")
	var wood_d := Color("80582f")
	art.blob_shadow(self, Vector3(wx, 0.03, wz), 1.9, 1.25, 0.36)
	for px in [-0.78, 0.78]:
		for pz in [-0.72, 0.72]:
			art.cyl(0.44, 0.13, art.board(art.KRAFT_DEEP, {"tex": "board", "uv": 1.0}), Vector3(wx + px, 0.46, wz + pz), Vector3(90.0, 0.0, 0.0), self, "WagonWheel")
			art.cyl(0.15, 0.16, art.flat(art.MUSTARD), Vector3(wx + px, 0.46, wz + pz), Vector3(90.0, 0.0, 0.0), self, "WagonHub")
	art.box(Vector3(2.5, 0.30, 1.28), art.board(wood, {"tex": "board", "uv": 1.0}), Vector3(wx, 0.92, wz), Vector3.ZERO, self, "WagonBed")
	art.box(Vector3(2.56, 0.36, 0.12), art.board(wood_d, {"tex": "board", "uv": 1.0}), Vector3(wx, 1.22, wz + 0.62), Vector3.ZERO, self, "WagonSide")
	art.box(Vector3(2.56, 0.36, 0.12), art.board(wood_d, {"tex": "board", "uv": 1.0}), Vector3(wx, 1.22, wz - 0.62), Vector3.ZERO, self, "WagonSide")
	for hx in [-1.75, 1.75]:
		art.box(Vector3(1.3, 0.12, 0.12), art.board(wood_d, {"tex": "board", "uv": 1.0}), Vector3(wx + hx, 0.86, wz), Vector3(0, 0, 18.0 if hx > 0 else -18.0), self, "WagonHandle")
	# Carga: cajas y sacos
	if idx == 0:
		art.add_crate(self, Vector3(wx - 0.42, 1.07, wz), Vector3(0.95, 0.78, 0.95), art.KRAFT_LIGHT, "PAN", 12.0)
		art.add_crate(self, Vector3(wx + 0.48, 1.07, wz + 0.08), Vector3(0.78, 0.62, 0.82), art.KRAFT, "", -8.0)
	else:
		art.add_crate(self, Vector3(wx - 0.35, 1.07, wz), Vector3(0.9, 0.72, 0.9), art.KRAFT, "FRÁGIL", -10.0)
		art.sphere(0.36, art.board(Color("d9c08e"), {"tex": "paper"}), Vector3(wx + 0.52, 1.38, wz), self, "Sack")


func _rope_polygon(pts: Array, half_w: float) -> PackedVector2Array:
	var top: Array = []
	var bot: Array = []
	for i in pts.size():
		var p: Vector2 = pts[i]
		var a: Vector2 = pts[maxi(i - 1, 0)]
		var b: Vector2 = pts[mini(i + 1, pts.size() - 1)]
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
	var n := 32
	for i in n + 1:
		var t: float = float(i) / float(n)
		line_pts.append(Vector2(lerpf(x0, x1, t), lerpf(y0, y1, t) - 4.0 * sag * t * (1.0 - t)))
	art.cutout(_rope_polygon(line_pts, 0.035), 0.06, art.KRAFT_DEEP, Vector3(0, 0, z), Vector3.ZERO, self, 0.0, {"tex": "paper"})
	var colors: Array = [art.RED, art.CREAM, art.TEAL, art.MUSTARD]
	for i in count:
		var t: float = (float(i) + 0.5) / float(count)
		var p := Vector2(lerpf(x0, x1, t), lerpf(y0, y1, t) - 4.0 * sag * t * (1.0 - t))
		var col: Color = colors[(i + seed_i) % colors.size()]
		var tri := PackedVector2Array([p + Vector2(-0.24, -0.01), p + Vector2(0.24, -0.01), p + Vector2(0.0, -0.56)])
		art.cutout(tri, 0.04, col, Vector3(0, 0, z + 0.06), Vector3.ZERO, self, 0.042, {"tex": "paper"})


# ================================================================== Mundo: props, perimetro, camara y rival
func _lamp_post(lx: float, lz: float) -> void:
	var toward: float = -signf(lx) if absf(lx) > 0.5 else 0.0
	art.blob_shadow(self, Vector3(lx, 0.03, lz), 0.55, 0.55, 0.32)
	art.box(Vector3(0.42, 0.26, 0.42), art.board(Color("d8c198"), {"tex": "board", "uv": 1.2}), Vector3(lx, 0.13, lz), Vector3.ZERO, self, "LampBase")
	art.box(Vector3(0.14, 3.45, 0.14), art.board(art.KRAFT_DEEP, {"tex": "board", "uv": 1.0}), Vector3(lx, 1.82, lz), Vector3.ZERO, self, "LampPost")
	art.box(Vector3(0.86, 0.12, 0.12), art.board(art.KRAFT_DEEP, {"tex": "board", "uv": 1.0}), Vector3(lx + toward * 0.40, 3.48, lz), Vector3.ZERO, self, "LampArm")
	var hx: float = lx + toward * 0.78
	art.box(Vector3(0.36, 0.46, 0.36), art.board(art.INK, {"tex": "paper", "outline": 0.0}), Vector3(hx, 3.24, lz), Vector3.ZERO, self, "LampFrame")
	var glow: MeshInstance3D = art.box(Vector3(0.26, 0.34, 0.40), _glow_mat(Color("ffe08a"), 1.0), Vector3(hx, 3.24, lz), Vector3.ZERO, self, "LampGlow")
	glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	art.cyl(0.32, 0.24, art.board(art.KRAFT_DEEP, {"tex": "paper"}), Vector3(hx, 3.58, lz), Vector3.ZERO, self, "LampCap", 0.04, 4)


func _signpost(sx: float, sz: float, text: String, rot_y: float = 0.0) -> void:
	var root := Node3D.new()
	root.position = Vector3(sx, 0.0, sz)
	root.rotation_degrees.y = rot_y
	add_child(root)
	art.blob_shadow(root, Vector3(0, 0.03, 0), 0.45, 0.45, 0.3)
	art.box(Vector3(0.16, 2.75, 0.16), art.board(art.KRAFT_DEEP, {"tex": "board", "uv": 1.0}), Vector3(0, 1.38, 0), Vector3.ZERO, root, "SignPost")
	art.cutout(art.rounded_rect_points(-1.05, 2.12, 1.05, 2.96, 0.10, 3), 0.12, art.KRAFT_LIGHT, Vector3(0, 0, 0.06), Vector3.ZERO, root, 0.055, {"tex": "board", "uv": 1.0})
	for nx in [-0.86, 0.86]:
		art.cutout(art.circle_points(0.055, Vector2(nx, 2.74), 10), 0.04, art.INK, Vector3(0, 0, 0.14), Vector3.ZERO, root, 0.0)
	var lbl: Label3D = art.stamp(root, text, Vector3(0, 2.32, 0.16), 0.25, art.INK)
	lbl.position = Vector3(0, 2.32, 0.16)


func _build_props_visual() -> void:
	var crate_tints: Array = [art.KRAFT, art.KRAFT_LIGHT, art.KRAFT_DARK, Color("c49a63")]
	for i in CRATES.size():
		var c = CRATES[i]
		var cw: float = float(c[2])
		var ch: float = float(c[3])
		var cd: float = float(c[4])
		art.add_crate(self, Vector3(float(c[0]), 0.0, float(c[1])), Vector3(cw, ch, cd), crate_tints[i % crate_tints.size()], str(c[5]), 0.0)
		art.blob_shadow(self, Vector3(float(c[0]), 0.03, float(c[1])), cw * 0.95, cd * 1.35, 0.36)
	var barrel_cols: Array = [Color("a8663d"), Color("3f8a86"), Color("b8563a"), Color("b98b52")]
	for i in BARRELS.size():
		var b = BARRELS[i]
		var bx: float = float(b[0])
		var bz: float = float(b[1])
		art.blob_shadow(self, Vector3(bx, 0.03, bz), 0.72, 0.72, 0.34)
		art.cyl(0.42, 1.05, art.board(barrel_cols[i % barrel_cols.size()], {"tex": "board", "uv": 1.4}), Vector3(bx, 0.525, bz), Vector3.ZERO, self, "Barrel")
		for by in [0.24, 0.82]:
			art.cyl(0.445, 0.10, art.board(art.KRAFT_DEEP, {"tex": "paper"}), Vector3(bx, by, bz), Vector3.ZERO, self, "BarrelBand")
		art.cyl(0.38, 0.06, art.flat(Color("d9bf94")), Vector3(bx, 1.07, bz), Vector3.ZERO, self, "BarrelTop")
	var tree_cols: Array = [Color("5f7d43"), Color("6e8a55"), Color("7d9660")]
	for i in TREES.size():
		var t = TREES[i]
		var tx: float = float(t[0])
		var tz: float = float(t[1])
		art.blob_shadow(self, Vector3(tx, 0.03, tz), 1.15, 1.15, 0.32)
		var pine: Node3D = art.make_pine(float(t[2]), tree_cols[i % tree_cols.size()])
		pine.position = Vector3(tx, 0.0, tz)
		add_child(pine)
	# Farolas
	for lp in [[-7.9, 14.8], [7.9, 14.8], [-7.9, 30.5], [7.9, 30.5], [-17.5, -6.5], [17.5, -6.5]]:
		_lamp_post(float(lp[0]), float(lp[1]))
	# Letreros de bienvenida
	_signpost(-5.85, 40.3, "PLAZA MAYOR")
	_signpost(5.85, 40.3, "CAMPANARIO")
	# Bancos de la plaza
	for bp in [[-15.6, -14.2, 90.0], [15.6, -14.2, -90.0], [-15.6, -22.0, 90.0], [15.6, -22.0, -90.0]]:
		var broot := Node3D.new()
		broot.position = Vector3(float(bp[0]), 0.0, float(bp[1]))
		broot.rotation_degrees.y = float(bp[2])
		add_child(broot)
		art.box(Vector3(1.9, 0.16, 0.62), art.board(Color("b88753"), {"tex": "board", "uv": 1.0}), Vector3(0, 0.55, 0), Vector3.ZERO, broot, "BenchSeat")
		art.box(Vector3(1.9, 0.62, 0.14), art.board(Color("a06f40"), {"tex": "board", "uv": 1.0}), Vector3(0, 0.86, -0.30), Vector3.ZERO, broot, "BenchBack")
		for lx in [-0.76, 0.76]:
			art.box(Vector3(0.16, 0.55, 0.52), art.board(art.KRAFT_DEEP, {"tex": "board", "uv": 1.0}), Vector3(lx, 0.27, 0), Vector3.ZERO, broot, "BenchLeg")


func _flag_pole(px: float, pz: float, h: float) -> void:
	art.box(Vector3(0.12, h, 0.12), art.board(art.KRAFT_DEEP, {"tex": "board", "uv": 1.0}), Vector3(px, h * 0.5, pz), Vector3.ZERO, self, "BuntingPole")
	art.cutout(art.circle_points(0.15, Vector2.ZERO, 12), 0.08, art.MUSTARD, Vector3(px, h + 0.08, pz), Vector3.ZERO, self, 0.035, {"tex": "paper"})


func _build_perimeter() -> void:
	# Postes de los banderines
	for pp in [[-16.4, 5.72, -8.6], [16.4, 5.72, -8.6], [-16.4, 5.72, -19.2], [16.4, 5.72, -19.2], [-7.35, 4.95, 13.6], [7.35, 4.95, 13.6], [-7.35, 4.95, 28.6], [7.35, 4.95, 28.6]]:
		_flag_pole(float(pp[0]), float(pp[2]), float(pp[1]) + 0.1)
	# Valla perimetral de madera
	_build_fence_span(Vector3(0.0, 0.0, -45.3), 96.0, 0.0, 2.0)
	_build_fence_span(Vector3(0.0, 0.0, 47.5), 96.0, 0.0, 2.0)
	_build_fence_span(Vector3(-47.5, 0.0, 1.0), 94.0, 90.0, 2.0)
	_build_fence_span(Vector3(47.5, 0.0, 1.0), 94.0, -90.0, 2.0)



func _build_map_props() -> void:
	if duel_map == 1:
		# Puerto: contenedores apilados, grúas y borde de agua fuera de los límites
		var cols: Array = [Color("b8563a"), Color("3f6f8f"), Color("e0a83a"), Color("4f8d82")]
		var conts: Array = [
			[-40.0, -18.0, 5.0, 2.8, 6.4, 0], [-44.0, -17.6, 5.0, 2.8, 6.4, 1], [-40.2, -17.8, 5.0, 2.8, 6.4, 2],
			[40.0, 12.0, 5.0, 2.8, 6.4, 2], [44.0, 12.4, 5.0, 2.8, 6.4, 0], [40.0, 12.2, 5.0, 2.8, 6.4, 3],
			[-14.0, -47.0, 6.4, 2.8, 4.6, 3], [14.0, -47.0, 6.4, 2.8, 4.6, 1], [-30.0, 47.0, 6.4, 2.8, 4.6, 0], [30.0, 47.0, 6.4, 2.8, 4.6, 2],
		]
		for c in conts:
			var bc: Color = cols[int(c[5])]
			art.box(Vector3(float(c[2]), float(c[3]), float(c[4])), art.board(bc, {"tex": "board", "uv": 1.0}), Vector3(float(c[0]), float(c[1]) + 1.4, 1.0), Vector3.ZERO, self, "Container")
			for rib in 4:
				var rz: float = float(c[4]) * (-0.36 + 0.24 * float(rib))
				art.box(Vector3(float(c[2]) + 0.08, float(c[3]) + 0.08, 0.16), art.board(bc.darkened(0.22), {"tex": "board", "uv": 1.0}), Vector3(float(c[0]), float(c[1]) + 1.4, 1.0 + rz), Vector3.ZERO, self, "ContainerRib")
		# Grúas de cartón
		for gx in [-38.0, 38.0]:
			art.box(Vector3(0.7, 10.0, 0.7), art.board(Color("e0a83a"), {"tex": "board", "uv": 1.0}), Vector3(gx, 5.0, -30.0), Vector3.ZERO, self, "CranePost")
			art.box(Vector3(12.0, 0.55, 0.55), art.board(Color("d0922c"), {"tex": "board", "uv": 1.0}), Vector3(gx - (2.0 if gx > 0 else -2.0), 9.6, -30.0), Vector3.ZERO, self, "CraneArm")
			art.box(Vector3(0.12, 3.2, 0.12), art.board(art.INK, {"tex": "paper"}), Vector3(gx - (6.5 if gx > 0 else -6.5), 7.9, -30.0), Vector3.ZERO, self, "CraneCable")
			art.box(Vector3(1.6, 0.9, 1.0), art.board(Color("3f6f8f"), {"tex": "board", "uv": 1.0}), Vector3(gx - (6.5 if gx > 0 else -6.5), 6.2, -30.0), Vector3.ZERO, self, "CraneHook")
		# Agua de cartón en los bordes
		for side in [[Vector3(0, -0.02, -74.0), Vector3(200, 0.1, 26.0)], [Vector3(0, -0.02, 74.0), Vector3(200, 0.1, 26.0)]]:
			var wcol: Color = Color("7fb4c4")
			art.box(side[1] as Vector3, art.board(wcol, {"tex": "board", "uv": 10.0, "outline": 0.0}), side[0] as Vector3, Vector3.ZERO, self, "HarborWater")
		# Cajas de carga apiladas junto a la calle de entrada
		for cb in [[-7.45, 38.0, 2.6, 1.35, 0], [7.45, 37.4, 2.6, 1.35, 1]]:
			var ccol: Color = cols[int(cb[4])]
			art.box(Vector3(float(cb[2]), 1.05, float(cb[3])), art.board(ccol, {"tex": "board", "uv": 1.0}), Vector3(float(cb[0]), 0.525, float(cb[1])), Vector3.ZERO, self, "StreetContainer")
			art.box(Vector3(float(cb[2]) + 0.1, 0.1, float(cb[3]) + 0.1), art.board(ccol.darkened(0.2), {"tex": "board", "uv": 1.0}), Vector3(float(cb[0]), 1.07, float(cb[1])), Vector3.ZERO, self, "StreetContainerLid")
			art.stamp(self, "PUERTO" if int(cb[4]) == 0 else "CARGA", Vector3(float(cb[0]), 0.62, float(cb[1]) + (0.69 if float(cb[1]) > 37.0 else -0.69)), 0.2, art.CREAM)
		# Grúas altas y mástiles de barco en el horizonte
		for gx2 in [-24.0, 24.0]:
			art.box(Vector3(1.1, 22.0, 1.1), art.board(Color("e0a83a"), {"tex": "board", "uv": 1.0}), Vector3(gx2, 11.0, -60.0), Vector3.ZERO, self, "SkyCrane")
			art.box(Vector3(20.0, 0.8, 0.8), art.board(Color("d0922c"), {"tex": "board", "uv": 1.0}), Vector3(gx2 - (7.0 if gx2 > 0 else -7.0), 21.4, -60.0), Vector3.ZERO, self, "SkyCraneArm")
			art.box(Vector3(0.16, 8.0, 0.16), art.board(art.INK, {"tex": "paper"}), Vector3(gx2 - (15.0 if gx2 > 0 else -15.0), 17.0, -60.0), Vector3.ZERO, self, "SkyCraneCable")
		# Farolas portuarias
		for lp in [[-10.0, 22.0], [10.0, 22.0], [-10.0, -5.0], [10.0, -5.0]]:
			art.cyl(0.08, 3.6, art.board(art.KRAFT_DEEP, {"tex": "board", "uv": 1.0}), Vector3(float(lp[0]), 1.8, float(lp[1])), Vector3.ZERO, self, "DockLamp")
			var dg: MeshInstance3D = art.box(Vector3(0.34, 0.4, 0.34), _glow_mat(Color("fff0c0"), 1.0), Vector3(float(lp[0]), 3.72, float(lp[1])), Vector3.ZERO, self, "DockLampGlow")
			dg.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	elif duel_map == 2:
		# Cactus junto a la calle de entrada (visibles desde el inicio)
		for cc in [[-7.35, 38.6], [7.35, 36.8], [-7.3, 7.0], [7.3, 2.0]]:
			var cxc: float = float(cc[0])
			var czc: float = float(cc[1])
			var chc: float = 2.6 if cxc < 0.0 else 2.2
			art.cyl(0.32, chc, art.board(Color("5f8f52"), {"tex": "board", "uv": 1.0}), Vector3(cxc, chc * 0.5, czc), Vector3.ZERO, self, "StreetCactus")
			art.cyl(0.18, 0.8, art.board(Color("558247"), {"tex": "board", "uv": 1.0}), Vector3(cxc - 0.36, chc * 0.64, czc), Vector3(0, 0, 42.0), self, "StreetCactusArm")
			art.cyl(0.16, 0.7, art.board(Color("4d7840"), {"tex": "board", "uv": 1.0}), Vector3(cxc + 0.34, chc * 0.5, czc), Vector3(0, 0, -46.0), self, "StreetCactusArm")
		# Mesas y formaciones rocosas en el horizonte
		for mz in [[-34.0, -64.0, 16.0, 9.0], [32.0, -63.5, 18.0, 10.5], [0.0, -66.0, 12.0, 6.0]]:
			art.cutout(art.rect_points(-float(mz[2]) * 0.5, 0.0, float(mz[2]) * 0.5, float(mz[3])), 0.5, Color("c98f55"), Vector3(float(mz[0]), 0.0, float(mz[1])), Vector3.ZERO, self, 0.14, {"tex": "board", "uv": 0.7})
			art.cutout(art.rect_points(-float(mz[2]) * 0.34, float(mz[3]), float(mz[2]) * 0.34, float(mz[3]) + 1.4), 0.6, Color("b87a45"), Vector3(float(mz[0]), 0.0, float(mz[1])), Vector3.ZERO, self, 0.12, {"tex": "board", "uv": 0.7})
		# Desierto: cactus, rocas planas y huesos de cartón
		var cacti: Array = [[-16.0, 2.0], [17.0, -3.0], [-9.0, -21.0], [10.5, -21.5], [-26.0, -25.0], [26.0, -24.0], [-12.0, 24.0], [12.5, 24.0], [-38.0, 0.0], [38.0, 0.0]]
		for cp in cacti:
			var cx: float = float(cp[0])
			var cz: float = float(cp[1])
			var h: float = 2.2 + float(int(absf(cx * 3.0 + cz)) % 3) * 0.45
			art.cyl(0.26, h, art.board(Color("5f8f52"), {"tex": "board", "uv": 1.0}), Vector3(cx, h * 0.5, cz), Vector3.ZERO, self, "Cactus")
			art.cyl(0.17, 0.9, art.board(Color("558247"), {"tex": "board", "uv": 1.0}), Vector3(cx - 0.42, h * 0.62, cz), Vector3(0, 0, 42.0), self, "CactusArm")
			art.cyl(0.15, 0.8, art.board(Color("4d7840"), {"tex": "board", "uv": 1.0}), Vector3(cx + 0.40, h * 0.52, cz), Vector3(0, 0, -46.0), self, "CactusArm")
		var rocks: Array = [[-40.0, -14.0, 5.0], [41.0, 8.0, 6.0], [-8.0, -46.0, 7.0], [22.0, 45.0, 6.0], [-30.0, 44.0, 5.0]]
		for rk in rocks:
			var rcol: Color = Color("b98b52") if int(absf(float(rk[0]))) % 2 == 0 else Color("a87a48")
			var rr: float = float(rk[2])
			art.cutout(art.circle_points(rr * 0.55, Vector2.ZERO, 7), 0.5, rcol, Vector3(float(rk[0]), rr * 0.42, float(rk[1])), Vector3(0, 0, 90.0), self, 0.08, {"tex": "board", "uv": 1.0})
			art.cutout(art.circle_points(rr * 0.34, Vector2.ZERO, 6), 0.36, rcol.lightened(0.08), Vector3(float(rk[0]) + 0.4, rr * 0.3, float(rk[1]) + 0.6), Vector3(0, 0, 90.0), self, 0.06, {"tex": "board", "uv": 1.0})
		# Cielo de sol abrasador y valla de madera
		art.stamp(self, "DESIERTO", Vector3(0, 7.2, -27.2), 0.5, Color("6b3f22"))


func _build_camera() -> void:
	cam = Camera3D.new()
	cam.name = "PlayerCamera"
	cam.position = player_pos + Vector3(0.0, EYE_HEIGHT, 0.0)
	cam.rotation_degrees = Vector3(-2.0, 0.0, 0.0)
	cam.fov = float(Settings.fov)
	cam.near = 0.08
	cam.far = 240.0
	add_child(cam)
	cam.make_current()


func _build_viewmodel() -> void:
	_vm = Node3D.new()
	_vm.name = "ViewModel"
	_vm.position = Vector3(0.56, -0.42, -1.10)
	_vm.rotation_degrees.z = -30.0
	_vm.scale = Vector3.ONE * 0.34
	cam.add_child(_vm)
	_vm_rest = _vm.position
	var sniper: Node3D = art.make_sniper(CharactersScript.sniper_palette(Settings.character_id))
	var rifle: Node3D = sniper.get_node("Rifle")
	sniper.remove_child(rifle)
	sniper.free()
	rifle.name = "RifleCutout"
	rifle.position = Vector3.ZERO
	rifle.rotation_degrees = Vector3(0.0, 0.0, 180.0)
	rifle.scale = Vector3.ONE
	_vm.add_child(rifle)
	_vm_flash = Node3D.new()
	_vm_flash.name = "MuzzleFlash"
	_vm_flash.position = Vector3(-1.66, 0.05, 0.10)
	_vm.add_child(_vm_flash)
	art.cutout(art.star_points(0.62, 0.24, 10, 0.0), 0.05, art.MUSTARD, Vector3.ZERO, Vector3.ZERO, _vm_flash, 0.04, {"tex": "paper"})
	art.cutout(art.star_points(0.40, 0.16, 8, 0.35), 0.04, art.CREAM, Vector3(0, 0, 0.05), Vector3.ZERO, _vm_flash, 0.0, {"tex": "paper"})
	art.cutout(art.circle_points(0.12, Vector2.ZERO, 14), 0.04, art.RED, Vector3(0, 0, 0.09), Vector3.ZERO, _vm_flash, 0.0, {"tex": "paper"})
	_vm_flash.visible = false


func _spawn_enemy() -> void:
	_enemy_pos = PERCH_POS
	_enemy_yaw = 0.0
	_enemy_node = Node3D.new()
	_enemy_node.name = "RivalSniper"
	_enemy_node.position = _enemy_pos
	_enemy_node.rotation.y = _enemy_yaw
	_enemy_node.scale = Vector3.ONE * BOT_SCALE
	add_child(_enemy_node)
	_enemy_body = Node3D.new()
	_enemy_body.name = "BodyPivot"
	_enemy_node.add_child(_enemy_body)
	var rival_style := {
		"suit": Color("6f8f4c"), "suit_dark": Color("506b38"),
		"pants": Color("6b4d30"), "accent": art.RED, "shirt": art.CREAM,
		"hat": "fedora", "hat_col": Color("44552f"), "hair": Color("3a2a1c"),
		"mustache": true, "mustache_col": Color("3a2a1c"), "scarf": true, "coat": true,
	}
	var model: Node3D = art.make_person(rival_style)
	model.name = "RivalFranco"
	_enemy_body.add_child(model)
	# Rifle de carton cruzado al pecho, apuntando hacia delante
	art.cutout(art.rotated_rect_points(Vector2(-0.27, 0.99), 0.62, 0.17, 34.0), 0.07, Color("8a5a33"), Vector3(0, 0, 0.17), Vector3.ZERO, model, 0.035, {"tex": "paper"})
	art.cutout(art.rotated_rect_points(Vector2(0.24, 1.33), 0.90, 0.085, 34.0), 0.06, Color("3d2c22"), Vector3(0, 0, 0.21), Vector3.ZERO, model, 0.03, {"tex": "paper"})
	art.cutout(art.rotated_rect_points(Vector2(0.04, 1.20), 0.36, 0.12, 34.0), 0.07, art.KRAFT_DARK, Vector3(0, 0, 0.24), Vector3.ZERO, model, 0.025, {"tex": "paper"})
	art.cutout(art.circle_points(0.045, Vector2(0.20, 1.31), 12), 0.04, art.MUSTARD, Vector3(0, 0, 0.28), Vector3.ZERO, model, 0.02, {"tex": "paper"})
	# Manos sujetando el rifle
	art.cutout(art.circle_points(0.10, Vector2(-0.16, 1.02), 14), 0.11, art.SKIN, Vector3(0, 0, 0.20), Vector3.ZERO, model, 0.025)
	art.cutout(art.circle_points(0.10, Vector2(0.22, 1.30), 14), 0.11, art.SKIN, Vector3(0, 0, 0.24), Vector3.ZERO, model, 0.025)
	# Brillo de la mira (estrella de carton que mira a la camara)
	_enemy_glint = Node3D.new()
	_enemy_glint.name = "ScopeGlint"
	add_child(_enemy_glint)
	art.cutout(art.star_points(0.56, 0.16, 8, 0.0), 0.03, art.MUSTARD, Vector3.ZERO, Vector3.ZERO, _enemy_glint, 0.04, {"tex": "paper"})
	art.cutout(art.star_points(0.38, 0.11, 8, PI * 0.25), 0.03, art.CREAM, Vector3(0, 0, 0.035), Vector3.ZERO, _enemy_glint, 0.025, {"tex": "paper"})
	art.cutout(art.circle_points(0.13, Vector2.ZERO, 16), 0.04, art.WHITE, Vector3(0, 0, 0.075), Vector3.ZERO, _enemy_glint, 0.03, {"tex": "paper"})
	# Fogonazo del rival
	_enemy_flash = Node3D.new()
	_enemy_flash.name = "EnemyMuzzleFlash"
	_enemy_flash.visible = false
	add_child(_enemy_flash)
	art.cutout(art.star_points(0.85, 0.30, 10, 0.0), 0.05, art.MUSTARD, Vector3.ZERO, Vector3.ZERO, _enemy_flash, 0.045, {"tex": "paper"})
	art.cutout(art.star_points(0.56, 0.20, 8, 0.35), 0.05, art.CREAM, Vector3(0, 0, 0.05), Vector3.ZERO, _enemy_flash, 0.03, {"tex": "paper"})
	art.cutout(art.circle_points(0.16, Vector2.ZERO, 14), 0.05, art.RED, Vector3(0, 0, 0.10), Vector3.ZERO, _enemy_flash, 0.03, {"tex": "paper"})
	# Laser rojo de aviso cuando apunta
	_enemy_laser = MeshInstance3D.new()
	_enemy_laser.name = "AimLaser"
	var lm := BoxMesh.new()
	lm.size = Vector3(0.055, 0.055, 1.0)
	_enemy_laser.mesh = lm
	_enemy_laser.material_override = _glow_mat(Color(0.95, 0.18, 0.10, 0.7), 0.7)
	_enemy_laser.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_enemy_laser.visible = false
	add_child(_enemy_laser)


# ================================================================== Efectos y ambiente
func _update_fx(delta: float) -> void:
	for i in range(_fx.size() - 1, -1, -1):
		var f: Dictionary = _fx[i]
		f.t = float(f.t) + delta
		var u: float = float(f.t) / float(f.life)
		var node: Node = f.node
		if not is_instance_valid(node):
			_fx.remove_at(i)
			continue
		var kind: String = str(f.kind)
		if u >= 1.0:
			if kind == "enemy_flash":
				var enf: Node3D = node
				enf.visible = false
			else:
				node.queue_free()
			_fx.remove_at(i)
			continue
		if kind == "star":
			var sn: Node3D = node
			var sc: float = 0.45 + 0.85 * clampf(u * 3.2, 0.0, 1.0)
			sn.scale = Vector3.ONE * sc
		elif kind == "confetti":
			var cn: Node3D = node
			var vel: Vector3 = f.vel
			vel.y -= 7.4 * delta
			vel.x *= 1.0 - 0.5 * delta
			vel.z *= 1.0 - 0.5 * delta
			f.vel = vel
			cn.position += vel * delta
			cn.rotation.z = float(cn.rotation.z) + float(f.spin) * delta
			var fade: float = clampf((1.0 - u) * float(f.life) / 0.2, 0.0, 1.0)
			cn.scale = Vector3.ONE * float(f.size) * fade
		elif kind == "float":
			var fn: Label3D = node
			var base: Vector3 = f.base
			fn.position = base + Vector3(0.0, 0.9 * (1.0 - pow(1.0 - u, 2.0)), 0.0)
			var s2: float = 0.55 + 0.6 * clampf(u * 5.0, 0.0, 1.0) + 0.06 * sin(clampf(u * 5.0, 0.0, 1.0) * PI)
			fn.scale = Vector3.ONE * s2
			var mc: Color = fn.modulate
			mc.a = clampf((1.0 - u) * 3.0, 0.0, 1.0)
			fn.modulate = mc
		elif kind == "tracer":
			var tn: MeshInstance3D = node
			var a: float = clampf(1.0 - u * 2.4, 0.0, 1.0)
			if tn.material_override is StandardMaterial3D:
				var mm: StandardMaterial3D = tn.material_override
				mm.albedo_color.a = a
		elif kind == "puff":
			var pn: Node3D = node
			var pvel: Vector3 = f.vel
			pvel.y -= 1.2 * delta
			f.vel = pvel
			pn.position += pvel * delta
			var psc: float = (0.4 + 0.9 * clampf(u * 2.0, 0.0, 1.0)) * (1.0 - 0.5 * u)
			pn.scale = Vector3.ONE * psc * float(f.get("size", 1.0))
		elif kind == "enemy_flash":
			var efn: Node3D = node
			efn.rotation.z += delta * 8.0


func _update_ambient(delta: float) -> void:
	for c in _clouds:
		var node: Node3D = c.node
		node.position.x = float(c.x) + sin(_t * float(c.speed) + float(c.phase)) * float(c.amp)
		node.position.y = float(c.y) + sin(_t * 0.35 + float(c.phase) * 2.0) * 0.06
	if _vm:
		_recoil = maxf(0.0, _recoil - delta * 6.5)
		var k: float = _recoil
		_vm.position = _vm_rest + _vm_bob + Vector3(0.035 * k, 0.02 * k - 0.055 * _vm_crouch, 0.11 * k + 0.03 * _vm_crouch)
		_vm.rotation_degrees.z = -30.0 + 7.5 * k - 5.0 * _vm_crouch
		if _vm_flash.visible:
			_vm_flash_t += delta
			_vm_flash.scale = Vector3.ONE * (0.8 + 1.0 * clampf(_vm_flash_t / 0.06, 0.0, 1.0))
			if _vm_flash_t >= 0.06:
				_vm_flash.visible = false


# ================================================================== QA: poses para capturas y pruebas
func _pose_enemy_down() -> void:
	enemy_alive = false
	enemy_state = "down"
	_enemy_laser_on = false
	if _enemy_laser:
		_enemy_laser.visible = false
	if _enemy_glint:
		_enemy_glint.visible = false
	if _enemy_flash:
		_enemy_flash.visible = false
	if _enemy_body:
		_enemy_body.rotation_degrees.x = -78.0
		_enemy_body.position.y = 0.30


func qa_setup(kind: String) -> void:
	_qa_mode = true
	qa_freeze = true
	bots_enabled = false
	qa_debug = false
	qa_aim_target = Vector3.INF
	enemy_alive = true
	enemy_state = "scan"
	enemy_on_perch = true
	_enemy_pos = PERCH_POS
	_enemy_yaw = 0.0
	_enemy_laser_on = false
	_aim_t = 0.0
	_aim_lost = 0.0
	_fire_cd = 0.0
	_perch_patience = PERCH_PATIENCE
	_spot_t = 0.0
	_lost_hunt_t = 0.0
	if _enemy_node:
		_enemy_node.visible = true
		_enemy_node.position = _enemy_pos
		_enemy_node.rotation.y = 0.0
	if _enemy_body:
		_enemy_body.rotation_degrees = Vector3.ZERO
		_enemy_body.position = Vector3.ZERO
	if _enemy_flash:
		_enemy_flash.visible = false
	if _enemy_laser:
		_enemy_laser.visible = false
	_enemy_glint_build_visible()
	if kind == "duel" or kind == "duel_live":
		player_pos = PLAYER_START
		player_yaw = PLAYER_START_YAW
		if kind == "duel_live":
			player_pos = Vector3(0.0, 0.0, 12.0)
			_perch_patience = 5.0
		return
	if kind == "duel_enemy" or kind == "duel_scope" or kind == "duel_hit" or kind == "duel_aim" or kind == "duel_end" or kind == "duel_lose":
		player_pos = Vector3(0.0, 0.0, -8.5)
		player_yaw = 0.0
		_enemy_yaw = 0.0
		qa_aim_target = _enemy_pos + Vector3(0.0, 1.05 * BOT_SCALE, 0.0)
		if kind == "duel_hit":
			qa_aim_target = _enemy_pos + Vector3(0.0, 1.74 * BOT_SCALE, 0.0)
		elif kind == "duel_aim" or kind == "duel_lose":
			enemy_state = "aim"
			_aim_duration = 1.4
			_aim_t = 0.60 if kind == "duel_aim" else 0.30
			_aim_lost = 0.0
			_enemy_laser_on = true
		elif kind == "duel_end":
			_enemy_node.rotation.y = 0.0
			_pose_enemy_down()
		if _enemy_node:
			_enemy_node.position = _enemy_pos
			_enemy_node.rotation.y = _enemy_yaw
		return
	if kind == "duel_hunt":
		player_pos = Vector3(0.0, 0.0, 16.0)
		player_yaw = 0.0
		enemy_state = "hunt"
		enemy_on_perch = false
		_enemy_pos = Vector3(0.6, 0.0, 6.6)
		_enemy_yaw = 0.0
		_spot_t = 0.3
		qa_aim_target = _enemy_pos + Vector3(0.0, 1.05 * BOT_SCALE, 0.0)
		if _enemy_node:
			_enemy_node.position = _enemy_pos
			_enemy_node.rotation.y = 0.0
		_enemy_glint_build_visible()
		return
	if kind == "duel_hunt_live":
		player_pos = Vector3(0.0, 0.0, 13.0)
		player_yaw = 0.0
		enemy_state = "hunt"
		enemy_on_perch = false
		_enemy_pos = Vector3(0.0, 0.0, 2.5)
		_enemy_yaw = 0.0
		_spot_t = 0.0
		_lost_hunt_t = 0.0
		if _enemy_node:
			_enemy_node.position = _enemy_pos
			_enemy_node.rotation.y = 0.0
		_set_hunt_destination(player_pos)
		return
	if kind == "duel_hunt_path":
		player_pos = Vector3(-24.5, 0.0, 24.0)
		player_yaw = 0.0
		_start_hunt()
		return
	if kind == "duel_wall":
		player_pos = Vector3(-26.5, 0.0, 22.0)
		player_yaw = 90.0
		enemy_state = "scan"
		enemy_on_perch = false
		_enemy_pos = Vector3(-36.0, 0.0, 22.0)
		qa_aim_target = _enemy_pos + Vector3(0.0, 1.05 * BOT_SCALE, 0.0)
		if _enemy_node:
			_enemy_node.position = _enemy_pos
		return


# __DUEL_END__
