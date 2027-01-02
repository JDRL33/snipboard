extends Node3D
## Modo MISIONES estilo Hitman / Silent Assassin: villa-jardín grande de cartón,
## objetivo concreto (persona o maletín), guardias con visión y sospecha,
## escondites entre arbustos, alarma, huida del objetivo, extracción en
## furgoneta y valoración final (ASESINO SILENCIOSO / PROFESIONAL / BRUTO).
## La cámara vive aquí; game.gd mueve al jugador, apunta y dispara.

signal bot_eliminated(points: int, headshot: bool)
signal bot_fired(hit: bool, origin: Vector3)
signal mission_event(kind: String, text: String)

const ArtScript = preload("res://art.gd")
const CharactersScript = preload("res://characters.gd")
const StoryScript = preload("res://story.gd")

const EYE_HEIGHT := 1.62
const FOV_NORMAL := 72.0
const FOV_SCOPE := 16.0
const CROUCH_EYE := 0.92
const BOT_SCALE := 1.12
const PLAYER_RADIUS := 0.42
const BOT_HIDE_Y := -2.35
const BOUNDS_MIN_X := -26.2
const BOUNDS_MAX_X := 26.2
const BOUNDS_MIN_Z := -18.2
const BOUNDS_MAX_Z := 22.6
const EXTRACT_POS := Vector2(-17.8, 20.2)
const EXTRACT_RADIUS := 2.4
const GUARD_VIEW_RANGE := 17.5
const GUARD_VIEW_HALF := 0.95
const GUARD_ALERT_HALF := 1.35
const FOUNTAIN := Vector2(0.0, -2.2)
const CASE_POS := Vector3(4.9, 1.68, 0.75)
const VAN_POS := Vector2(-23.2, 18.6)
const PANIC_POS := Vector2(0.0, 21.4)
const OLIVE_FAR := Color("b3c08c")
const OLIVE_MID := Color("8fa965")

const MISSIONS := StoryScript.MISSIONS

# Obstáculos: kind box/circle + h (altura), opcional wall para arrimarse.
const OBSTACLES := [
	{"kind": "box", "x": -13.0, "z": -9.4, "hw": 2.2, "hd": 0.55, "h": 1.5, "tex": "hedge"},
	{"kind": "box", "x": -4.5, "z": -9.4, "hw": 1.8, "hd": 0.55, "h": 1.5, "tex": "hedge"},
	{"kind": "box", "x": 5.4, "z": -9.4, "hw": 2.0, "hd": 0.55, "h": 1.5, "tex": "hedge"},
	{"kind": "box", "x": 15.2, "z": -9.4, "hw": 1.5, "hd": 0.55, "h": 1.5, "tex": "hedge"},
	{"kind": "box", "x": -20.2, "z": -3.0, "hw": 0.55, "hd": 2.2, "h": 1.5, "tex": "hedge"},
	{"kind": "box", "x": 20.2, "z": -1.0, "hw": 0.55, "hd": 2.2, "h": 1.5, "tex": "hedge"},
	{"kind": "box", "x": -7.2, "z": 6.6, "hw": 2.4, "hd": 0.55, "h": 1.5, "tex": "hedge"},
	{"kind": "box", "x": 8.0, "z": 6.6, "hw": 1.6, "hd": 0.55, "h": 1.5, "tex": "hedge"},
	{"kind": "box", "x": -16.5, "z": 4.5, "hw": 1.2, "hd": 0.8, "h": 1.15, "tex": "crate"},
	{"kind": "box", "x": -9.8, "z": -1.2, "hw": 1.1, "hd": 0.75, "h": 1.1, "tex": "crate"},
	{"kind": "box", "x": 6.9, "z": -0.8, "hw": 1.0, "hd": 0.7, "h": 1.0, "tex": "crate"},
	{"kind": "box", "x": -16.8, "z": 9.0, "hw": 0.28, "hd": 1.8, "h": 1.8, "wall": true, "tex": "wall"},
	{"kind": "box", "x": 8.4, "z": 4.2, "hw": 0.28, "hd": 1.8, "h": 1.8, "wall": true, "tex": "wall"},
	{"kind": "box", "x": 9.2, "z": 8.4, "hw": 0.9, "hd": 0.7, "h": 1.0, "tex": "crate"},
	{"kind": "box", "x": 20.8, "z": 8.6, "hw": 1.0, "hd": 0.8, "h": 1.2, "tex": "crate"},
	{"kind": "box", "x": -7.5, "z": 16.4, "hw": 1.1, "hd": 0.8, "h": 1.15, "tex": "crate"},
	{"kind": "box", "x": 5.5, "z": 18.2, "hw": 1.2, "hd": 0.75, "h": 1.1, "tex": "crate"},
	{"kind": "box", "x": 12.5, "z": 16.5, "hw": 1.0, "hd": 0.7, "h": 1.2, "tex": "crate"},
	{"kind": "circle", "x": 0.0, "z": -2.2, "r": 2.35, "h": 0.95, "tex": "fountain"},
	{"kind": "box", "x": 4.9, "z": 0.75, "hw": 0.48, "hd": 0.48, "h": 1.0, "tex": "pedestal"},
	{"kind": "circle", "x": -14.6, "z": 12.4, "r": 0.34, "h": 2.5, "tex": "pillar"},
	{"kind": "circle", "x": -10.0, "z": 12.4, "r": 0.34, "h": 2.5, "tex": "pillar"},
	{"kind": "circle", "x": -14.6, "z": 15.4, "r": 0.34, "h": 2.5, "tex": "pillar"},
	{"kind": "circle", "x": -10.0, "z": 15.4, "r": 0.34, "h": 2.5, "tex": "pillar"},
	{"kind": "box", "x": 15.0, "z": 12.0, "hw": 4.0, "hd": 2.5, "h": 0.55, "tex": "pool"},
	{"kind": "box", "x": -23.2, "z": 18.6, "hw": 1.35, "hd": 2.2, "h": 1.9, "tex": "van"},
	{"kind": "box", "x": -21.4, "z": 6.8, "hw": 0.8, "hd": 0.8, "h": 1.0, "tex": "hedge"},
	{"kind": "box", "x": 22.2, "z": 13.0, "hw": 1.1, "hd": 1.1, "h": 1.15, "tex": "crate"},
]

# Zonas para ocultarse entre arbustos: x, z, radio
const HIDE_ZONES := [
	[-10.2, -6.2, 1.35],
	[11.6, -6.8, 1.35],
	[-20.5, 7.8, 1.35],
	[7.0, 14.0, 1.35],
	[-3.0, 18.4, 1.35],
	[21.5, 6.5, 1.35],
]

var art: Node
var cam: Camera3D
var rng := RandomNumberGenerator.new()

# Estado del jugador (game.gd)
var player_pos := Vector3(10.5, 0.0, 19.4)
var player_moving := 0.0
var player_yaw := 0.0
var player_crouch := 0.0
var player_eye_height := EYE_HEIGHT
var qa_alert := false

# Compatibilidad con game.gd / arena
var bots_enabled := true
var qa_freeze := false
var max_active := 4
var spawn_delay := 1.0
var roam_time := 6.0
var bot_hit_chance := 0.24
var bot_first_shot := 1.1

# Misión
var mission_idx := 0
var mission_time := 360.0
var target_done := false
var extracted := false
var alarm := false
var alarm_text := ""
var hidden := false
var near_extract := false
var bodies_found := 0
var collateral := 0
var headshot := false
var target_killed := false
var _objective_claimed := false
var _case_node: Node3D
var _case_marker: Node3D
var _case_alive := true
var _extract_ring: MeshInstance3D
var _extract_label: Label3D
var _case_pedestal_lbl: Label3D

# NPCs
var _npcs: Array = []
var _guards: Array = []
var _civilians: Array = []
var _target: Dictionary = {}
var _done_bodies: Array = []
var _fx: Array = []
var _decals: Array = []
var _clouds: Array = []
var _rotor: Node3D
var _vm: Node3D
var _vm_rest := Vector3.ZERO
var _vm_bob := Vector3.ZERO
var _vm_crouch := 0.0
var _vm_flash: Node3D
var _vm_flash_t := -1.0
var _recoil := 0.0
var _hide_nodes: Array = []
var _markers: Array = []
var _obstacles: Array = []
var _t := 0.0
var _body_check_t := 0.0
var _qa_mode := false
var qa_debug := false
var _qa_log_t := 0.0


func _ready() -> void:
	rng.seed = 20260808
	art = ArtScript.new()
	for o in OBSTACLES:
		_obstacles.append(o)
	_build_environment()
	_build_sky()
	_build_backdrop()
	_build_villa()
	_build_garden()
	_build_covers_visual()
	_build_hide_zones()
	_build_extract()
	_build_theme_props()
	_build_camera()
	_build_viewmodel()
	reset_round()


func _process(delta: float) -> void:
	_update_ambient(delta)
	if qa_freeze:
		_update_fx(delta)
		_update_markers(delta)
		return
	_t += delta
	if bots_enabled and not extracted:
		mission_time = maxf(0.0, mission_time - delta)
		_update_objective_zone()
		_update_hidden()
		_update_npcs(delta)
		_update_body_checks(delta)
		_check_extract()
		if qa_debug:
			_qa_log_t += delta
			if _qa_log_t >= 0.8:
				_qa_log_t = 0.0
				var st := ""
				for g in _guards:
					if bool(g.alive):
						st += "%s:%.2f " % [str(g.state), float(g.suspicion)]
				print("QA npc t=%.1f alarm=%s hidden=%s alive=%d states=%s" % [_t, str(alarm), str(hidden), active_bot_count(), st])
	else:
		_update_markers(delta)
	_update_fx(delta)


# ================================================================== API publica
func reset_round() -> void:
	for b in _npcs:
		var n: Node3D = b.node
		if is_instance_valid(n):
			n.queue_free()
	_npcs.clear()
	_guards.clear()
	_civilians.clear()
	_target = {}
	_done_bodies.clear()
	_markers.clear()
	if _case_marker and is_instance_valid(_case_marker):
		_markers.append({"node": _case_marker, "base_y": 2.5, "phase": 0.4})
	for f in _fx:
		var fn: Node = f.node
		if is_instance_valid(fn):
			fn.queue_free()
	_fx.clear()
	# Estado limpio
	target_done = false
	extracted = false
	alarm = false
	alarm_text = ""
	hidden = false
	near_extract = false
	bodies_found = 0
	collateral = 0
	headshot = false
	target_killed = false
	_objective_claimed = false
	_case_alive = true
	_qa_mode = false
	_t = 0.0
	_body_check_t = 0.0
	_vm_bob = Vector3.ZERO
	_vm_crouch = 0.0
	_recoil = 0.0
	bots_enabled = true
	qa_freeze = false
	qa_alert = false
	alarm = false
	player_pos = Vector3(10.5, 0.0, 19.4)
	player_moving = 0.0
	player_yaw = 0.0
	player_crouch = 0.0
	player_eye_height = EYE_HEIGHT
	var info: Dictionary = MISSIONS[clampi(mission_idx, 0, MISSIONS.size() - 1)]
	mission_time = float(info.time)
	player_pos = Vector3(float(info.start_x), 0.0, float(info.start_z))
	player_yaw = float(info.start_yaw)
	# Maletín / objetivo
	var is_obj: bool = str(info.target_kind) == "object"
	if _case_node:
		_case_node.visible = is_obj
		_case_marker.visible = is_obj
	if _case_pedestal_lbl:
		_case_pedestal_lbl.visible = is_obj
	if _extract_ring:
		_extract_ring.visible = true
	_spawn_mission()
	_update_objective_zone()
	_update_hidden()
	if cam:
		cam.fov = float(Settings.fov)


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


func mission_info() -> Dictionary:
	return MISSIONS[clampi(mission_idx, 0, MISSIONS.size() - 1)]


func best_suspicion() -> float:
	var m := 0.0
	for b in _guards:
		if not bool(b.alive):
			continue
		if str(b.state) == "alert":
			return 1.0
		m = maxf(m, float(b.suspicion))
	return clampf(m, 0.0, 1.0)


func guard_state_text() -> String:
	if hidden:
		return "OCULTO"
	var any_susp := false
	for b in _guards:
		if not bool(b.alive):
			continue
		var st: String = str(b.state)
		if st == "alert":
			return "ALERTA"
		if st == "suspicious" or st == "search" or float(b.suspicion) > 0.12:
			any_susp = true
	return "SOSPECHA" if any_susp else "EN CALMA"


func in_extract_zone() -> bool:
	return Vector2(player_pos.x, player_pos.z).distance_to(EXTRACT_POS) <= EXTRACT_RADIUS


func objective_text() -> String:
	var info: Dictionary = mission_info()
	if target_done:
		return "ESCAPA A LA FURGONETA"
	return str(info.objective)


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
	var n := 0
	for b in _npcs:
		if bool(b.alive):
			n += 1
	return n


func active_bot() -> Dictionary:
	# Objetivo o guardia vivo con línea de visión libre (piloto QA).
	var eye := player_pos + Vector3(0.0, player_eye_height, 0.0)
	for b in _npcs:
		if not bool(b.alive):
			continue
		var node: Node3D = b.node
		var origin := Vector3(node.position.x, node.position.y + 1.3 * BOT_SCALE, node.position.z)
		if _has_los(origin, eye):
			return b
	return {}


func active_target() -> Dictionary:
	for b in _npcs:
		if bool(b.alive) and str(b.kind) == "target":
			return b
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


func _point_blocked(x: float, z: float, margin: float, check_bounds: bool = true, skip_kind: String = "") -> bool:
	if check_bounds:
		if x < BOUNDS_MIN_X + margin or x > BOUNDS_MAX_X - margin or z < BOUNDS_MIN_Z + margin or z > BOUNDS_MAX_Z - margin:
			return true
	for o in _obstacles:
		if skip_kind != "" and str(o.get("tex", "")) == skip_kind:
			continue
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
	return _ray_world(a, delta / dist, dist, b, boost_near_b).is_empty()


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
	if absf(d.y) > 0.00001 and (a.y > oh or d.y < 0.0):
		var tt2: float = (oh - a.y) / d.y
		if tt2 >= 0.0 and tt2 <= max_t:
			var px: float = a.x + d.x * tt2
			var pz: float = a.z + d.z * tt2
			if (px - cx) * (px - cx) + (pz - cz) * (pz - cz) <= r * r:
				return {"dist": tt2, "point": a + d * tt2, "normal": Vector3.UP}
	return {}


func _ray_world(o: Vector3, d: Vector3, max_t: float, near_pt: Vector3 = Vector3.INF, boost: float = 0.0) -> Dictionary:
	var best: Dictionary = {}
	var best_d: float = max_t
	for ob in _obstacles:
		var oh: float = float(ob.h)
		if boost > 0.0 and near_pt != Vector3.INF:
			var near_d := 0.0
			if str(ob.kind) == "box":
				var qx2: float = maxf(absf(near_pt.x - float(ob.x)) - float(ob.hw), 0.0)
				var qz2: float = maxf(absf(near_pt.z - float(ob.z)) - float(ob.hd), 0.0)
				near_d = sqrt(qx2 * qx2 + qz2 * qz2)
			else:
				near_d = maxf(Vector2(near_pt.x - float(ob.x), near_pt.z - float(ob.z)).length() - float(ob.r), 0.0)
			if near_d < 1.9:
				oh += boost
		var hit: Dictionary = {}
		if str(ob.kind) == "box":
			hit = _ray_box_seg(o, d, best_d, float(ob.x), float(ob.z), float(ob.hw), float(ob.hd), oh)
		else:
			hit = _ray_cyl_seg(o, d, best_d, float(ob.x), float(ob.z), float(ob.r), oh)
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
	var best_t := 100000.0
	var best: Dictionary = {}
	var info: Dictionary = mission_info()
	if str(info.target_kind) == "object" and _case_alive and not target_done:
		var tc: float = _ray_sphere(o, d, CASE_POS, 0.62)
		if tc >= 0.0 and tc < best_t and _has_los(o, o + d * tc):
			best_t = tc
			best = {"kind": "case"}
	if best.is_empty() or str(best.kind) != "case":
		for b in _npcs:
			if not bool(b.alive):
				continue
			var node: Node3D = b.node
			var s: float = BOT_SCALE
			var bx: float = node.position.x
			var bz: float = node.position.z
			var target: Node3D = b.target
			var base_y: float = node.position.y + target.position.y
			var hc := Vector3(bx, base_y + 1.67 * s, bz)
			var th: float = _ray_sphere(o, d, hc, 0.36 * s)
			if th >= 0.0 and th < best_t:
				best_t = th
				best = {"kind": "npc", "npc": b, "head": true}
			var y0: float = base_y + 0.30 * s
			var y1: float = base_y + 1.45 * s
			var tb: float = _ray_cyl_y(o, d, bx, bz, 0.47 * s, y0, y1)
			if tb >= 0.0 and tb < best_t:
				best_t = tb
				best = {"kind": "npc", "npc": b, "head": false}
	_hear_gunshot(o)
	var wall: Dictionary = _ray_world(o, d, 130.0)
	var wall_d: float = 100000.0 if wall.is_empty() else float(wall.dist)
	if best.is_empty() or best_t > wall_d:
		if not wall.is_empty():
			var wp: Vector3 = wall.point
			_spawn_wall_impact(wp, wall.normal)
			_spawn_tracer_simple(o + d * 1.1, wp)
			return {"hit": false, "headshot": false, "points": 0, "pos": wp, "name": "", "kind": "wall"}
		return {"hit": false, "headshot": false, "points": 0, "pos": Vector3.ZERO, "name": "", "kind": "miss"}
	var hit_pos: Vector3 = o + d * best_t
	if str(best.kind) == "case":
		_destroy_case(hit_pos)
		return {"hit": true, "headshot": false, "points": 1000, "pos": hit_pos, "name": "LA VALIJA", "kind": "target"}
	var npc: Dictionary = best.npc
	var head: bool = bool(best.head)
	return _neutralize_npc(npc, head, hit_pos)


func _destroy_case(hit_pos: Vector3) -> void:
	_case_alive = false
	target_done = true
	target_killed = true
	headshot = false
	if _case_node:
		_case_node.visible = false
	if _case_marker:
		_case_marker.visible = false
	_spawn_impact_fx(hit_pos, false)
	_float_text("+1000  ¡VALIJA DESTRUIDA!", hit_pos, Color("ffd257"))
	emit_signal("bot_eliminated", 1000, false)
	emit_signal("mission_event", "objective", "OBJETIVO CUMPLIDO · ESCAPA A LA FURGONETA")


func _neutralize_npc(b: Dictionary, head: bool, hit_pos: Vector3) -> Dictionary:
	var node: Node3D = b.node
	var target: Node3D = b.target
	b.alive = false
	b.state = "down"
	b.t = 0.0
	b.bang.visible = false
	b.flash.visible = false
	b.flash_t = -1.0
	if b.marker != null:
		var mk: Node3D = b.marker
		mk.visible = false
	target.position.y = 0.0
	target.rotation_degrees.x = -78.0
	_spawn_impact_fx(hit_pos, head)
	var kind: String = str(b.kind)
	var nm: String = str(b.name)
	var pts: int = 0
	if kind == "target":
		target_done = true
		target_killed = true
		headshot = head
		pts = 1000 + (300 if head else 0)
		_float_text("+%d  ¡OBJETIVO!" % pts, hit_pos, Color("ffd257"))
		emit_signal("mission_event", "objective", "OBJETIVO ELIMINADO · ESCAPA A LA FURGONETA")
	else:
		collateral += 1
		if kind == "civilian":
			_float_text("CIVIL ABATIDO", hit_pos, Color("ff8b5e"))
			emit_signal("mission_event", "collateral", "¡BAJA CIVIL! La valoración empeora")
		else:
			_float_text("GUARDIA ABATIDO", hit_pos, Color("ffb347"))
			emit_signal("mission_event", "collateral", "Guardia abatido: busca dónde esconder el cuerpo")
	emit_signal("bot_eliminated", pts, head)
	return {"hit": true, "headshot": head, "points": pts, "pos": hit_pos, "name": nm, "kind": kind, "target": kind == "target"}


func _spawn_impact_fx(hit_pos: Vector3, head: bool) -> void:
	var yaw: float = 0.0
	if cam:
		yaw = cam.rotation.y
	var star_root := Node3D.new()
	star_root.position = hit_pos
	star_root.rotation.y = yaw
	add_child(star_root)
	art.cutout(art.star_points(0.62, 0.34, 12, 0.0), 0.05, art.CREAM, Vector3.ZERO, Vector3.ZERO, star_root, 0.045, {"tex": "paper"})
	art.cutout(art.star_points(0.46, 0.25, 12, 0.26), 0.05, art.MUSTARD, Vector3(0, 0, 0.03), Vector3.ZERO, star_root, 0.03, {"tex": "paper"})
	star_root.scale = Vector3.ONE * 0.45
	star_root.rotation.z = rng.randf_range(-0.3, 0.3)
	_fx.append({"kind": "star", "node": star_root, "t": 0.0, "life": 0.2})
	var cols: Array = [art.RED, art.MUSTARD, art.TEAL, art.CREAM, art.KRAFT_LIGHT, art.RED]
	var right := Vector3(cos(yaw), 0.0, -sin(yaw))
	var toward := Vector3(sin(yaw), 0.0, cos(yaw))
	for i in 12:
		var q: MeshInstance3D = art.quad(Vector2(0.16, 0.08), art.flat(cols[i % cols.size()]), Vector3.ZERO, Vector3.ZERO, self, "Confetti")
		q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		q.position = hit_pos + right * rng.randf_range(-0.3, 0.3) + Vector3.UP * rng.randf_range(0.0, 0.35) + toward * rng.randf_range(0.0, 0.25)
		q.rotation = Vector3(0.0, yaw, rng.randf_range(0.0, TAU))
		var sc: float = rng.randf_range(0.8, 1.3)
		q.scale = Vector3(sc, sc, sc)
		var vel: Vector3 = right * rng.randf_range(-2.2, 2.2) + Vector3.UP * rng.randf_range(1.4, 3.6) + toward * rng.randf_range(0.2, 1.0)
		_fx.append({"kind": "confetti", "node": q, "t": 0.0, "life": rng.randf_range(0.55, 0.85), "vel": vel, "spin": rng.randf_range(-11.0, 11.0), "size": sc})
	if head:
		_float_text("+300", hit_pos + Vector3(0.0, 0.45, 0.0), Color("ffd257"))


func _spawn_tracer_simple(a: Vector3, b: Vector3) -> void:
	var dist_tr: float = a.distance_to(b)
	if dist_tr < 0.5:
		return
	var mid: Vector3 = (a + b) * 0.5
	var tr: MeshInstance3D = art.box(Vector3(0.07, 0.07, dist_tr), art.flat(Color("fff0b0")), mid, Vector3.ZERO, self, "Tracer")
	tr.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	tr.look_at_from_position(mid, b, Vector3.UP)
	_fx.append({"kind": "tracer", "node": tr, "t": 0.0, "life": 0.09})


func _spawn_wall_impact(pos: Vector3, normal: Vector3) -> void:
	var mark_root := Node3D.new()
	add_child(mark_root)
	mark_root.position = pos + normal * 0.03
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
	lbl.pixel_size = 0.0038
	lbl.modulate = col
	lbl.outline_modulate = art.INK
	lbl.outline_size = 24
	lbl.shaded = false
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	var fp := pos + Vector3(0.0, 0.65, 0.0)
	lbl.position = fp
	add_child(lbl)
	_fx.append({"kind": "float", "node": lbl, "t": 0.0, "life": 0.95, "base": fp})


# ================================================================== Misión / NPCs
func _guard_style() -> Dictionary:
	return {"suit": Color("3f5a66"), "suit_dark": Color("2d434c"), "pants": Color("2d3540"), "accent": Color("e0a83a"), "hat": "cap", "hat_col": Color("344c56"), "shirt": art.CREAM, "tie": true, "mustache": true, "mustache_col": Color("3a2a1c")}


func _style_for(key: String) -> Dictionary:
	match key:
		"baron":
			return {"suit": Color("7c2030"), "suit_dark": Color("591622"), "pants": Color("3d1a22"), "accent": Color("e0a83a"), "shirt": art.CREAM, "hat": "fedora", "hat_col": Color("e8d2a8"), "mustache": true, "handlebar": true, "mustache_col": Color("ece6d8"), "beard": Color("d8d2c4"), "coat": true, "sash": true, "star": true}
		"doctor":
			return {"suit": Color("ece2cc"), "suit_dark": Color("c9bda6"), "pants": Color("4b4a5c"), "accent": Color("4f8d82"), "shirt": Color("9fc9c1"), "tie": true, "hat": "none", "hair": Color("9d9a94"), "glasses": true, "beard": Color("b5b0a6"), "mustache": false, "coat": true}
		"chef":
			return {"suit": Color("f6f1e4"), "suit_dark": Color("d8d0bd"), "pants": Color("4b4a5c"), "accent": art.RED, "shirt": Color("fffaf0"), "hat": "toque", "apron": Color("f1e7d2"), "mustache": true, "mustache_col": Color("4a2f1e"), "bowtie": false}
		"gardener":
			return {"suit": Color("6f8a4f"), "suit_dark": Color("566e3c"), "pants": Color("5b4632"), "accent": art.MUSTARD, "shirt": Color("d8c7a8"), "hat": "straw", "hat_col": Color("d9b46a"), "apron": Color("7a5a3a"), "mustache": true, "mustache_col": Color("5a3a22")}
		"guest":
			return {"suit": Color("c95d4e"), "suit_dark": Color("a8443a"), "accent": art.CREAM, "shirt": art.CREAM, "hat": "sunhat", "hat_col": Color("f1e2bf"), "skirt": true, "mustache": false, "hair": Color("5a3a22"), "scarf": true}
		"waiter":
			return {"suit": Color("3d4352"), "suit_dark": Color("2b303c"), "pants": Color("2b303c"), "accent": Color("b23a2c"), "shirt": art.CREAM, "hat": "none", "hair": Color("3a2a1c"), "bowtie": true, "mustache": true, "mustache_col": Color("3a2a1c")}
		"captain":
			return {"suit": Color("27486b"), "suit_dark": Color("1b334f"), "pants": Color("1f2f42"), "accent": Color("e0a83a"), "shirt": art.CREAM, "hat": "captain", "hat_col": Color("f2efe4"), "coat": true, "beard": Color("4a3a2a"), "mustache": true, "mustache_col": Color("4a3a2a")}
		"director":
			return {"suit": Color("30323d"), "suit_dark": Color("1f212a"), "pants": Color("20222b"), "accent": Color("b23a2c"), "shirt": art.CREAM, "hat": "fedora", "hat_col": Color("23252d"), "coat": true, "glasses": true, "mustache": true, "mustache_col": Color("2a2520")}
		_:
			return {"suit": art.OLIVE, "suit_dark": art.OLIVE.darkened(0.2), "pants": Color("3f3c52"), "accent": art.MUSTARD, "hat": "cap", "hat_col": art.OLIVE.darkened(0.15), "shirt": art.CREAM, "mustache": true, "mustache_col": Color("3a2a1c")}


func _spawn_mission() -> void:
	_spawn_target()
	var guard_routes: Array = [
		[Vector2(-12, -15.6), Vector2(12, -15.6), Vector2(12, -12.2), Vector2(-12, -12.2)],
		[Vector2(-12.4, -8.0), Vector2(-12.4, 12.0), Vector2(-7.0, 12.0), Vector2(-12.4, 4.0)],
		[Vector2(9.8, -7.5), Vector2(9.8, 3.0), Vector2(14.6, 3.0), Vector2(14.6, -7.8)],
		[Vector2(1.5, 4.2), Vector2(4.2, 4.2), Vector2(4.2, 12.8), Vector2(-2.0, 12.8), Vector2(-2.0, 4.2)],
	]
	var info: Dictionary = mission_info()
	for er in info.get("extra_guards", []):
		guard_routes.append(er)
	for i in guard_routes.size():
		var g: Dictionary = _spawn_npc("guard", guard_routes[i], _style_for("guard"), "GUARDIA %d" % (i + 1), _guard_style())
		_guards.append(g)
	var civs: Array = [
		["civilian", [Vector2(-8, -13), Vector2(0, -13), Vector2(0, -6.2), Vector2(-8, -6.2)], "chef", "CHEF"],
		["civilian", [Vector2(-6, -6), Vector2(6, -6), Vector2(6, 2.8), Vector2(-6, 2.8)], "gardener", "JARDINERO"],
		["civilian", [Vector2(-1, 15), Vector2(3, 15), Vector2(3, 20), Vector2(-1, 20)], "guest", "INVITADA"],
	]
	for c in civs:
		var cv: Dictionary = _spawn_npc("civilian", c[1], _style_for(str(c[2])), str(c[3]), _style_for(str(c[2])))
		_civilians.append(cv)


func _spawn_target() -> void:
	var info: Dictionary = mission_info()
	var kind: String = str(info.target_kind)
	if kind == "object":
		_case_node.visible = _case_alive
		_case_marker.visible = _case_alive
		return
	var route: Array = info.get("target_route", [])
	if route.is_empty():
		route = [Vector2(0.0, -14.0), Vector2(0.0, -10.0)]
	var tstyle: String = str(info.get("target_style", "baron"))
	var tname: String = str(info.get("target_name", str(info.target)))
	_target = _spawn_npc("target", route, _style_for(tstyle), tname, _style_for(tstyle))

func _make_marker() -> Node3D:
	var root := Node3D.new()
	root.name = "ObjMarker"
	# Rombo dorado + etiqueta flotante
	var pts := PackedVector2Array([Vector2(0, 0.34), Vector2(0.24, 0.0), Vector2(0, -0.34), Vector2(-0.24, 0.0)])
	art.cutout(pts, 0.06, Color("ffd257"), Vector3.ZERO, Vector3.ZERO, root, 0.05, {"tex": "paper"})
	var lbl := Label3D.new()
	lbl.text = "OBJETIVO"
	lbl.font = art.font("display")
	lbl.font_size = 50
	lbl.pixel_size = 0.0030
	lbl.modulate = Color("ffd257")
	lbl.outline_modulate = art.INK
	lbl.outline_size = 16
	lbl.shaded = false
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.position = Vector3(0.0, 0.56, 0.0)
	root.add_child(lbl)
	return root


func _spawn_npc(kind: String, route: Array, style: Dictionary, nm: String, visual_style: Dictionary = {}) -> Dictionary:
	var node := Node3D.new()
	node.name = nm.capitalize().replace(" ", "")
	add_child(node)
	var p0: Vector2 = route[0]
	node.position = Vector3(p0.x, 0.0, p0.y)
	var yaw: float = 0.0
	if route.size() > 1:
		var p1: Vector2 = route[1]
		yaw = atan2(p1.x - p0.x, p1.y - p0.y)
	node.rotation.y = yaw
	var target: Node3D = art.make_person(visual_style if not visual_style.is_empty() else style)
	target.name = "Body"
	target.scale = Vector3.ONE * BOT_SCALE
	node.add_child(target)
	art.blob_shadow(node, Vector3(0.0, 0.02, 0.0), 0.85, 0.55, 0.38)
	var flash := Node3D.new()
	flash.position = Vector3(0.42, 1.2, 0.42)
	flash.visible = false
	node.add_child(flash)
	art.cutout(art.star_points(0.42, 0.16, 10, 0.0), 0.04, art.MUSTARD, Vector3.ZERO, Vector3.ZERO, flash, 0.035, {"tex": "paper"})
	art.cutout(art.star_points(0.27, 0.11, 8, 0.35), 0.04, art.CREAM, Vector3(0, 0, 0.04), Vector3.ZERO, flash, 0.0, {"tex": "paper"})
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
	bang.position = Vector3(0.0, 2.95, 0.1)
	bang.visible = false
	node.add_child(bang)
	var marker: Node3D = null
	if kind == "target":
		marker = _make_marker()
		marker.position = Vector3(0.0, 3.35, 0.0)
		node.add_child(marker)
		_markers.append({"node": marker, "base_y": 3.35, "phase": rng.randf_range(0.0, TAU)})
	var b := {
		"kind": kind,
		"name": nm,
		"node": node,
		"target": target,
		"flash": flash,
		"bang": bang,
		"marker": marker,
		"route": route,
		"wp": 1 % route.size(),
		"yaw": yaw,
		"state": "patrol",
		"alive": true,
		"suspicion": 0.0,
		"see": false,
		"seen_t": 0.0,
		"lost_t": 0.0,
		"search_t": 0.0,
		"fire_t": 999.0,
		"flash_t": -1.0,
		"timer": 0.0,
		"wait": rng.randf_range(0.4, 1.8),
		"walk": rng.randf_range(0.0, TAU),
		"phase": rng.randf_range(0.0, TAU),
		"last_seen": player_pos,
		"found": false,
		"t": 0.0,
	}
	_npcs.append(b)
	return b


func _remove_npc(b: Dictionary) -> void:
	var node: Node3D = b.node
	if is_instance_valid(node):
		node.queue_free()
	_npcs.erase(b)


func _turn_yaw(cur: float, want: float, rate: float, delta: float) -> float:
	return cur + clampf(wrapf(want - cur, -PI, PI), -rate * delta, rate * delta)


func _npc_try_move(node: Node3D, dir: Vector3, speed: float, delta: float, margin: float = 0.55) -> bool:
	var base: float = atan2(dir.x, dir.z)
	for off in [0.0, 0.55, -0.55, 1.05, -1.05, 1.55, -1.55]:
		var a: float = base + off
		var nx: float = node.position.x + sin(a) * speed * delta
		var nz: float = node.position.z + cos(a) * speed * delta
		if _point_blocked(nx, nz, margin, true):
			continue
		if Vector2(nx - player_pos.x, nz - player_pos.z).length() < 1.0:
			continue
		node.position.x = nx
		node.position.z = nz
		return true
	return false


func _anim_walk(b: Dictionary, moving: bool, delta: float, speed_k: float = 7.0) -> void:
	var target: Node3D = b.target
	if moving:
		b.walk = float(b.walk) + delta * speed_k
		target.position.y = absf(sin(float(b.walk))) * 0.045
		target.rotation_degrees.z = sin(float(b.walk)) * 2.2
	else:
		target.position.y = move_toward(target.position.y, 0.0, delta * 0.35)
		target.rotation_degrees.z = move_toward(target.rotation_degrees.z, 0.0, delta * 12.0)


func _npc_patrol(b: Dictionary, delta: float, speed: float) -> bool:
	var node: Node3D = b.node
	var target: Node3D = b.target
	var route: Array = b.route
	if route.size() < 2:
		return false
	var moving := false
	if float(b.wait) > 0.0:
		b.wait = float(b.wait) - delta
		# Otear a los lados durante la pausa
		b.yaw = float(b.yaw) + sin(_t * 0.9 + float(b.phase)) * 0.55 * delta
		_anim_walk(b, false, delta)
		return false
	var wp: int = int(b.wp) % route.size()
	var p: Vector2 = route[wp]
	var dx: float = p.x - node.position.x
	var dz: float = p.y - node.position.z
	var dist: float = sqrt(dx * dx + dz * dz)
	if dist < 0.26:
		b.wp = (wp + 1) % route.size()
		b.wait = rng.randf_range(0.5, 2.0) if (wp == 3 or wp == 0) else rng.randf_range(0.1, 0.5)
	else:
		var dir := Vector3(dx / dist, 0.0, dz / dist)
		if _npc_try_move(node, dir, speed, delta):
			b.yaw = _turn_yaw(float(b.yaw), atan2(dir.x, dir.z), 3.2, delta)
			moving = true
		else:
			b.wait = 0.5
	_anim_walk(b, moving, delta, 7.0)
	node.rotation.y = float(b.yaw)
	return moving


# ================================================================== IA de sigilo
var _hidden_prev := false
var qa_aim_target := Vector3.INF


func _update_npcs(delta: float) -> void:
	for i in range(_npcs.size() - 1, -1, -1):
		var b: Dictionary = _npcs[i]
		var node: Node3D = b.node
		if not is_instance_valid(node):
			_npcs.remove_at(i)
			continue
		if not bool(b.alive):
			continue
		var kind: String = str(b.kind)
		if kind == "civilian":
			_update_civilian(b, delta)
		elif kind == "target":
			_update_target(b, delta)
		else:
			_update_guard(b, delta)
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
				fl.visible = false


func _update_civilian(b: Dictionary, delta: float) -> void:
	if str(b.state) == "panic":
		var p := Vector2(float(b.last_seen.x), float(b.last_seen.z))
		if float(b.last_seen.x) == 0.0 and float(b.last_seen.z) == 0.0:
			p = PANIC_POS
			b.last_seen = Vector3(PANIC_POS.x, 0.0, PANIC_POS.y)
		var node: Node3D = b.node
		var dx: float = PANIC_POS.x - node.position.x
		var dz: float = PANIC_POS.y - node.position.z
		var dist: float = sqrt(dx * dx + dz * dz)
		var moving := false
		if dist > 0.5:
			var dir := Vector3(dx / dist, 0.0, dz / dist)
			if _npc_try_move(node, dir, 3.1, delta, 0.5):
				b.yaw = _turn_yaw(float(b.yaw), atan2(dir.x, dir.z), 5.0, delta)
				moving = true
		_anim_walk(b, moving, delta, 10.0)
		node.rotation.y = float(b.yaw)
		return
	_npc_patrol(b, delta, 1.05)


func _update_target(b: Dictionary, delta: float) -> void:
	if alarm and str(b.state) != "flee" and str(b.state) != "cower":
		b.state = "flee"
		b.wait = 0.0
	if str(b.state) == "flee":
		var node: Node3D = b.node
		var goal := Vector2(0.0, -16.6)
		var dx: float = goal.x - node.position.x
		var dz: float = goal.y - node.position.z
		var dist: float = sqrt(dx * dx + dz * dz)
		if dist < 1.0:
			b.state = "cower"
			b.see = false
			_anim_walk(b, false, delta)
			return
		var dir := Vector3(dx / dist, 0.0, dz / dist)
		var moving2 := false
		if _npc_try_move(node, dir, 2.25, delta, 0.55):
			b.yaw = _turn_yaw(float(b.yaw), atan2(dir.x, dir.z), 4.0, delta)
			moving2 = true
		_anim_walk(b, moving2, delta, 9.0)
		node.rotation.y = float(b.yaw)
		return
	if str(b.state) == "cower":
		_anim_walk(b, false, delta)
		return
	_npc_patrol(b, delta, 1.05)


func _guard_sees(b: Dictionary) -> bool:
	var node: Node3D = b.node
	var dx: float = player_pos.x - node.position.x
	var dz: float = player_pos.z - node.position.z
	var dist: float = sqrt(dx * dx + dz * dz)
	var state: String = str(b.state)
	if hidden:
		if state != "alert" or dist > 2.4:
			return false
	if dist > GUARD_VIEW_RANGE:
		return false
	if dist < 0.05:
		return true
	var half: float = GUARD_ALERT_HALF if state == "alert" else GUARD_VIEW_HALF
	if state == "suspicious":
		half = GUARD_ALERT_HALF
	var yaw: float = float(b.yaw)
	var dot: float = (dx * sin(yaw) + dz * cos(yaw)) / dist
	if dist > 1.4 and dot < cos(half):
		return false
	var eye_b := Vector3(node.position.x, node.position.y + 1.55 * BOT_SCALE, node.position.z)
	var eye_pl: Vector3 = player_pos + Vector3(0.0, player_eye_height, 0.0)
	var boost: float = 0.95 if player_crouch > 0.55 else 0.0
	return _has_los(eye_b, eye_pl, boost)


func _update_guard(b: Dictionary, delta: float) -> void:
	var node: Node3D = b.node
	var can_see: bool = _guard_sees(b)
	b.see = can_see
	var st: String = str(b.state)
	if can_see:
		b.last_seen = player_pos
		b.lost_t = 0.0
	if st == "patrol":
		if can_see:
			var dist: float = Vector2(player_pos.x - node.position.x, player_pos.z - node.position.z).length()
			var rate: float = clampf(2.8 - dist * 0.06, 0.9, 2.8)
			if player_crouch < 0.35:
				rate *= 1.35
			b.suspicion = minf(1.0, float(b.suspicion) + delta * rate)
			b.yaw = _turn_yaw(float(b.yaw), atan2(player_pos.x - node.position.x, player_pos.z - node.position.z), 2.4, delta)
			node.rotation.y = float(b.yaw)
			_anim_walk(b, false, delta)
			if float(b.suspicion) >= 1.0:
				_enter_alert(b)
			elif float(b.suspicion) >= 0.35:
				b.state = "suspicious"
				b.timer = 0.0
				_set_bang(b, "?", true)
		else:
			b.suspicion = maxf(0.0, float(b.suspicion) - delta * 0.45)
			_set_bang(b, "?", false)
			_npc_patrol(b, delta, 1.05)
	elif st == "suspicious":
		b.timer = float(b.timer) + delta
		if can_see:
			var dist2: float = Vector2(player_pos.x - node.position.x, player_pos.z - node.position.z).length()
			b.suspicion = minf(1.0, float(b.suspicion) + delta * clampf(3.6 - dist2 * 0.08, 1.2, 3.6))
			b.yaw = _turn_yaw(float(b.yaw), atan2(player_pos.x - node.position.x, player_pos.z - node.position.z), 3.2, delta)
			if float(b.suspicion) >= 1.0:
				_enter_alert(b)
			else:
				_anim_walk(b, false, delta)
				# Acercarse un poco a investigar
				if dist2 > 4.2:
					var dir := Vector3((player_pos.x - node.position.x) / dist2, 0.0, (player_pos.z - node.position.z) / dist2)
					_npc_try_move(node, dir, 0.95, delta)
		else:
			b.suspicion = maxf(0.0, float(b.suspicion) - delta * 0.28)
			_set_bang(b, "?", true)
			var ldx: float = float(b.last_seen.x) - node.position.x
			var ldz: float = float(b.last_seen.z) - node.position.z
			var ldist: float = sqrt(ldx * ldx + ldz * ldz)
			if ldist > 1.6:
				var dir2 := Vector3(ldx / ldist, 0.0, ldz / ldist)
				if _npc_try_move(node, dir2, 1.05, delta):
					b.yaw = _turn_yaw(float(b.yaw), atan2(dir2.x, dir2.z), 3.0, delta)
					_anim_walk(b, true, delta)
				else:
					_anim_walk(b, false, delta)
			else:
				_anim_walk(b, false, delta)
				b.yaw = float(b.yaw) + delta * 1.2
			if float(b.suspicion) < 0.12 and float(b.timer) > 2.6:
				b.state = "patrol"
				b.suspicion = 0.0
				_set_bang(b, "?", false)
				_npc_patrol(b, delta, 1.05)
		node.rotation.y = float(b.yaw)
	elif st == "alert":
		_set_bang(b, "!", true)
		if can_see:
			b.lost_t = 0.0
			var dx: float = player_pos.x - node.position.x
			var dz: float = player_pos.z - node.position.z
			var dist3: float = sqrt(dx * dx + dz * dz)
			b.yaw = _turn_yaw(float(b.yaw), atan2(dx, dz), 4.6, delta)
			var moving := false
			if dist3 > 7.5:
				var dir3 := Vector3(dx / dist3, 0.0, dz / dist3)
				if _npc_try_move(node, dir3, 1.6, delta):
					moving = true
			elif dist3 < 3.2 and dist3 > 0.05:
				var dir4 := Vector3(-dx / dist3, 0.0, -dz / dist3)
				if _npc_try_move(node, dir4, 1.3, delta):
					moving = true
			_anim_walk(b, moving, delta, 9.0)
			b.fire_t = float(b.fire_t) - delta
			if float(b.fire_t) <= 0.0:
				b.fire_t = rng.randf_range(1.25, 1.85)
				_guard_fire(b)
		else:
			b.lost_t = float(b.lost_t) + delta
			_anim_walk(b, false, delta)
			var ldx2: float = float(b.last_seen.x) - node.position.x
			var ldz2: float = float(b.last_seen.z) - node.position.z
			var ldist2: float = sqrt(ldx2 * ldx2 + ldz2 * ldz2)
			if ldist2 > 1.2 and float(b.lost_t) < 4.5:
				var dir5 := Vector3(ldx2 / ldist2, 0.0, ldz2 / ldist2)
				if _npc_try_move(node, dir5, 1.55, delta):
					b.yaw = _turn_yaw(float(b.yaw), atan2(dir5.x, dir5.z), 4.0, delta)
					_anim_walk(b, true, delta, 9.0)
			elif float(b.lost_t) >= 4.5:
				b.state = "search"
				b.search_t = 4.0
				_set_bang(b, "?", true)
		node.rotation.y = float(b.yaw)
	elif st == "search":
		if can_see:
			b.suspicion = 1.0
			_enter_alert(b)
			return
		_set_bang(b, "?", true)
		b.search_t = float(b.search_t) - delta
		b.lost_t = float(b.lost_t) + delta
		var sdx: float = float(b.last_seen.x) - node.position.x
		var sdz: float = float(b.last_seen.z) - node.position.z
		var sdist: float = sqrt(sdx * sdx + sdz * sdz)
		if sdist > 1.5:
			var dir6 := Vector3(sdx / sdist, 0.0, sdz / sdist)
			if _npc_try_move(node, dir6, 1.35, delta):
				b.yaw = _turn_yaw(float(b.yaw), atan2(dir6.x, dir6.z), 3.4, delta)
				_anim_walk(b, true, delta, 8.0)
			else:
				_anim_walk(b, false, delta)
		else:
			_anim_walk(b, false, delta)
			b.yaw = float(b.yaw) + delta * 1.5
		b.suspicion = maxf(0.35, float(b.suspicion) - delta * 0.1)
		if float(b.search_t) <= 0.0:
			b.state = "patrol"
			b.suspicion = 0.15
			_set_bang(b, "?", false)
			b.wait = 0.8
			_npc_patrol(b, delta, 1.05)
		node.rotation.y = float(b.yaw)


func _set_bang(b: Dictionary, text: String, on: bool) -> void:
	var bang: Label3D = b.bang
	if not on:
		bang.visible = false
		return
	bang.text = text
	bang.modulate = art.RED if text == "!" else art.MUSTARD
	bang.visible = true


func _enter_alert(b: Dictionary) -> void:
	b.state = "alert"
	b.suspicion = 1.0
	b.lost_t = 0.0
	b.last_seen = player_pos
	b.fire_t = rng.randf_range(0.75, 1.0)
	_set_bang(b, "!", true)
	_raise_alarm("¡UN GUARDIA TE HA VISTO! ALERTA GENERAL")


func _raise_alarm(text: String) -> void:
	if not alarm:
		alarm = true
		alarm_text = text
		emit_signal("mission_event", "alarm", text)
	for b in _npcs:
		if not bool(b.alive):
			continue
		var kind: String = str(b.kind)
		if kind == "guard":
			var st: String = str(b.state)
			if st == "patrol" or st == "suspicious":
				b.state = "search"
				b.suspicion = 0.85
				b.search_t = 6.5
				b.last_seen = player_pos
				b.lost_t = 0.0
				_set_bang(b, "?", true)
		elif kind == "civilian":
			_set_panic(b)
		elif kind == "target" and str(b.state) == "patrol":
			b.state = "flee"
			b.wait = 0.0


func _set_panic(b: Dictionary) -> void:
	if str(b.kind) != "civilian":
		return
	if str(b.state) != "panic":
		b.state = "panic"
		b.last_seen = Vector3(PANIC_POS.x, 0.0, PANIC_POS.y)
		b.bang.visible = false


func _panic(b: Dictionary) -> void:
	if str(b.state) == "panic":
		return
	_set_panic(b)
	_raise_alarm("¡UN CIVIL TE HA VISTO Y DIO LA ALARMA!")


func _hear_gunshot(origin: Vector3) -> void:
	# Un disparo alerta a los guardias cercanos; a los civiles muy cercanos los hace huir.
	var alerted := false
	for b in _npcs:
		if not bool(b.alive):
			continue
		var node: Node3D = b.node
		var dist: float = Vector2(node.position.x - origin.x, node.position.z - origin.z).length()
		var kind: String = str(b.kind)
		if kind == "guard":
			var st: String = str(b.state)
			if st == "alert":
				continue
			if dist < 7.2:
				b.state = "alert"
				b.suspicion = 1.0
				b.last_seen = player_pos
				b.lost_t = 0.0
				b.fire_t = rng.randf_range(0.85, 1.15)
				_set_bang(b, "!", true)
				alerted = true
			elif dist < 22.0:
				if st == "patrol" or st == "suspicious":
					b.state = "search"
					b.search_t = 4.6
					b.suspicion = maxf(float(b.suspicion), 0.4)
					b.last_seen = origin
					_set_bang(b, "?", true)
		elif kind == "civilian" and dist < 9.0:
			_set_panic(b)
		elif kind == "target" and dist < 12.0 and str(b.state) == "patrol":
			b.state = "flee"
			b.wait = 0.0
	if alerted:
		_raise_alarm("¡DISPAROS! LOS GUARDIAS TE HAN OÍDO")


func _guard_fire(b: Dictionary) -> void:
	var fl: Node3D = b.flash
	fl.visible = true
	b.flash_t = 0.0
	b.bang.visible = false
	var node: Node3D = b.node
	var origin := Vector3(node.position.x, node.position.y + 1.3 * BOT_SCALE, node.position.z)
	var dist: float = Vector2(node.position.x - player_pos.x, node.position.z - player_pos.z).length()
	var dist_k: float = clampf(1.12 - dist * 0.035, 0.45, 1.0)
	var dodge_k: float = 1.0 - 0.42 * clampf(player_moving, 0.0, 1.0)
	var chance: float = bot_hit_chance * dist_k * dodge_k
	var hit: bool = rng.randf() < chance
	var from: Vector3 = node.to_global(Vector3(0.42, 1.2, 0.42))
	var to: Vector3 = cam.global_position + Vector3(0.0, -0.24, 0.0)
	if not hit:
		to += Vector3(rng.randf_range(-1.6, 1.6), rng.randf_range(-0.5, 1.0), rng.randf_range(-1.6, 1.6))
	var gdir: Vector3 = to - from
	var gdist: float = gdir.length()
	if gdist > 0.01:
		gdir = gdir / gdist
	var gwall: Dictionary = _ray_world(from, gdir, gdist + 0.2)
	if not gwall.is_empty() and float(gwall.dist) < gdist - 0.05:
		to = gwall.point
		hit = false
		_spawn_wall_impact(gwall.point, gwall.normal)
	var dist_tr: float = from.distance_to(to)
	if dist_tr > 0.6:
		var mid: Vector3 = (from + to) * 0.5
		var tr: MeshInstance3D = art.box(Vector3(0.055, 0.055, dist_tr), art.flat(Color("ffe9a8")), mid, Vector3.ZERO, self, "Tracer")
		tr.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		tr.look_at_from_position(mid, to, Vector3.UP)
		_fx.append({"kind": "tracer", "node": tr, "t": 0.0, "life": 0.08})
	emit_signal("bot_fired", hit, origin)


func _update_body_checks(delta: float) -> void:
	_body_check_t -= delta
	if _body_check_t > 0.0:
		return
	_body_check_t = 0.35
	for body in _npcs:
		if bool(body.alive) or bool(body.found):
			continue
		var bnode: Node3D = body.node
		var body_pos: Vector3 = Vector3(bnode.position.x, 0.75, bnode.position.z)
		for obs in _npcs:
			if not bool(obs.alive):
				continue
			var kind: String = str(obs.kind)
			if kind != "guard" and kind != "civilian":
				continue
			var st: String = str(obs.state)
			if kind == "guard" and st == "alert":
				continue
			if kind == "civilian" and st == "panic":
				continue
			var onode: Node3D = obs.node
			var max_d: float = 6.2 if kind == "guard" else 5.0
			if Vector2(onode.position.x - bnode.position.x, onode.position.z - bnode.position.z).length() > max_d:
				continue
			var eye := Vector3(onode.position.x, 1.55, onode.position.z)
			if not _has_los(eye, body_pos):
				continue
			body.found = true
			bodies_found += 1
			if kind == "guard":
				obs.last_seen = Vector3(bnode.position.x, 0.0, bnode.position.z)
				_enter_alert(obs)
				_raise_alarm("¡UN GUARDIA ENCONTRÓ UN CUERPO!")
				emit_signal("mission_event", "body", "¡Cuerpo descubierto! La alarma está activa")
			else:
				_panic(obs)
				emit_signal("mission_event", "body", "Una invitada vio el cuerpo y gritó")
			break


func _update_hidden() -> void:
	var h := false
	for z in HIDE_ZONES:
		if Vector2(player_pos.x - float(z[0]), player_pos.z - float(z[1])).length() <= float(z[2]):
			h = true
			break
	hidden = h
	if hidden != _hidden_prev:
		_hidden_prev = hidden
		if not _qa_mode:
			emit_signal("mission_event", "hide", "Estás OCULTO entre los arbustos" if hidden else "Has salido del escondite")


func _update_objective_zone() -> void:
	near_extract = in_extract_zone()
	if _extract_ring:
		var pulse: float = 0.5 + 0.5 * sin(_t * 4.2)
		if target_done:
			_extract_ring.set_meta("pulse", pulse)
		if _extract_label:
			_extract_label.text = "EXTRACCIÓN" if target_done else "FURGONETA"
			_extract_label.modulate = Color("7fe3a0") if target_done else Color("ffe6bd")


func _check_extract() -> void:
	near_extract = in_extract_zone()
	if target_done and near_extract and not extracted:
		extracted = true
		emit_signal("mission_event", "extracted", "¡Has llegado a la furgoneta!")


func mission_result() -> Dictionary:
	# Calcula valoración y desglose de puntos al terminar.
	var info: Dictionary = mission_info()
	var no_alarm: bool = not alarm
	var clean: bool = no_alarm and collateral == 0 and bodies_found == 0
	var rating := "MISIÓN FALLIDA"
	var sub := ""
	if extracted and target_done:
		if clean:
			rating = "ASESINO SILENCIOSO"
			sub = "Nadie te vio, nadie oyó la alarma. El objetivo cayó y desapareciste sin dejar rastro."
		elif no_alarm and collateral <= 1 and bodies_found == 0:
			rating = "PROFESIONAL"
			sub = "Objetivo cumplido con algún cabo suelto. Podrías haberlo hecho sin dejar huella."
		else:
			rating = "BRUTO"
			sub = "Objetivo cumplido, pero la alarma o las bajas colaterales mancharon el trabajo."
	var score := 0
	var base := 0
	if target_done:
		base = 1000 + (300 if headshot else 0)
		score += base
	var bonus_alarm := 700 if no_alarm else 0
	var bonus_clean := 400 if bodies_found == 0 else 0
	var bonus_coll := 300 if collateral == 0 else 0
	var bonus_time := int(mission_time * 2.0) if extracted else 0
	score += bonus_alarm + bonus_clean + bonus_coll + bonus_time
	var objs := 1 if target_done else 0
	return {
		"win": extracted and target_done,
		"rating": rating,
		"sub": sub,
		"code": str(info.code),
		"title": str(info.title),
		"score": score,
		"base": base,
		"bonus_alarm": bonus_alarm,
		"bonus_clean": bonus_clean,
		"bonus_coll": bonus_coll,
		"bonus_time": bonus_time,
		"headshot": headshot,
		"alarm": alarm,
		"collateral": collateral,
		"bodies_found": bodies_found,
		"objective": objs,
		"mission_idx": mission_idx,
	}


func spawn_bot(point: Vector3 = Vector3.INF, variant: int = -1, instant: bool = false) -> Dictionary:
	# Compatibilidad QA/genérica: guardia en un punto.
	var p: Vector3 = point
	if p == Vector3.INF:
		p = Vector3(0.0, 0.0, 5.0)
	var route: Array = [Vector2(p.x, p.z), Vector2(p.x + 1.0, p.z)]
	var b: Dictionary = _spawn_npc("guard", route, _style_for("guard"), "GUARDIA", _style_for("guard"))
	_guards.append(b)
	b.node.position = Vector3(p.x, 0.0, p.z)
	if instant:
		b.state = "patrol"
		b.wait = 999.0
	return b


func qa_spawn(pts: Array) -> void:
	qa_freeze = true
	for p in pts:
		spawn_bot(Vector3(float(p.get("x", 0.0)), 0.0, float(p.get("z", 0.0))), int(p.get("variant", -1)), true)


func qa_setup(kind: String) -> void:
	# Posados para capturas y pruebas headless.
	_qa_mode = true
	qa_aim_target = Vector3.INF
	qa_freeze = true
	bots_enabled = false
	var info: Dictionary = mission_info()
	if kind == "stealth" or kind == "stealth_mission":
		player_pos = Vector3(float(info.start_x), 0.0, float(info.start_z))
		player_yaw = float(info.start_yaw)
		target_done = false
		alarm = false
		return
	if kind == "stealth_target" or kind == "stealth_object":
		target_done = false
		alarm = false
		if mission_idx == 1:
			player_pos = Vector3(4.9, 0.0, 9.0)
			player_yaw = 0.0
			qa_aim_target = CASE_POS
		elif mission_idx == 0:
			_place_npc_at("target", Vector2(0.0, -14.2), 0.0)
			player_pos = Vector3(0.0, 0.0, -5.5)
			player_yaw = 0.0
			qa_aim_target = Vector3(0.0, 1.67 * BOT_SCALE + 0.55, -14.2)
		elif mission_idx == 2:
			_place_npc_at("target", Vector2(17.6, 3.2), 0.0)
			player_pos = Vector3(17.6, 0.0, 8.8)
			player_yaw = 0.0
			qa_aim_target = Vector3(17.6, 1.67 * BOT_SCALE + 0.5, 3.2)
		else:
			var route: Array = info.get("target_route", [])
			var tp: Vector2 = Vector2(0.0, -14.2) if route.is_empty() else (route[0] as Vector2)
			_place_npc_at("target", tp, 0.0)
			player_pos = Vector3(tp.x, 0.0, tp.y + 8.6)
			player_yaw = 0.0
			qa_aim_target = Vector3(tp.x, 1.67 * BOT_SCALE + 0.5, tp.y)
		player_pos = resolve_position(player_pos, PLAYER_RADIUS)
		_update_hidden()
		return
	if kind == "stealth_hide":
		player_pos = Vector3(-10.2, 0.0, -6.2)
		player_yaw = -15.0
		_hidden_prev = false
		_update_hidden()
		# Un guardia cerca, sospechando, para ver la barra
		if _guards.size() > 1:
			var g: Dictionary = _guards[1]
			var gn: Node3D = g.node
			gn.position = Vector3(-10.4, 0.0, -2.4)
			g.yaw = atan2(player_pos.x - gn.position.x, player_pos.z - gn.position.z)
			gn.rotation.y = float(g.yaw)
			g.state = "suspicious"
			g.suspicion = 0.45
			g.see = false
			_set_bang(g, "?", true)
		return
	if kind == "stealth_alert":
		player_pos = Vector3(2.5, 0.0, 6.0)
		player_yaw = 0.0
		var g2: Dictionary = _guards[3] if _guards.size() > 3 else _guards[0]
		var gn2: Node3D = g2.node
		gn2.position = Vector3(2.5, 0.0, -4.4)
		g2.yaw = atan2(player_pos.x - gn2.position.x, player_pos.z - gn2.position.z)
		gn2.rotation.y = float(g2.yaw)
		g2.state = "alert"
		g2.suspicion = 1.0
		g2.fire_t = 0.4
		_set_bang(g2, "!", true)
		alarm = true
		alarm_text = "¡UN GUARDIA TE HA VISTO!"
		hidden = false
		return
	if kind == "stealth_extract" or kind == "stealth_extract_live":
		target_done = true
		target_killed = true
		headshot = true
		alarm = false
		if not _target.is_empty():
			var tn: Node3D = _target.node
			tn.position = Vector3(0.0, 0.0, -16.0)
			_target.alive = false
			_target.state = "down"
			if _target.marker != null:
				_target.marker.visible = false
			var tt: Node3D = _target.target
			tt.rotation_degrees.x = -78.0
		if _case_marker:
			_case_marker.visible = false
		player_pos = Vector3(EXTRACT_POS.x, 0.0, EXTRACT_POS.y)
		player_yaw = 73.0
		near_extract = true
		hidden = false
		_update_objective_zone()
		return
	if kind == "stealth_end":
		target_done = true
		target_killed = true
		headshot = true
		extracted = true
		alarm = false
		bodies_found = 0
		collateral = 0
		mission_time = 214.0
		player_pos = Vector3(EXTRACT_POS.x, 0.0, EXTRACT_POS.y)
		if not _target.is_empty():
			_target.alive = false
			if _target.marker != null:
				_target.marker.visible = false
		return


func _place_npc_at(kind: String, pos: Vector2, yaw: float) -> Dictionary:
	for b in _npcs:
		if str(b.kind) == kind and bool(b.alive):
			var n: Node3D = b.node
			n.position = Vector3(pos.x, 0.0, pos.y)
			b.yaw = yaw
			n.rotation.y = yaw
			b.state = "patrol"
			b.wait = 999.0
			b.suspicion = 0.0
			b.see = false
			_set_bang(b, "?", false)
			return b
	return {}


# ================================================================== Construcción del mapa
func _glow_mat(col: Color, alpha: float = 1.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_color = Color(col.r, col.g, col.b, alpha)
	return m




func _theme() -> Dictionary:
	return StoryScript.location_of(mission_idx)


func _build_theme_props() -> void:
	# Atrezo distintivo de cada localización (contenedores, columnas de museo, faroles).
	var m: Dictionary = mission_info()
	var loc: String = str(m.location)
	var th: Dictionary = _theme()
	if loc == "harbor":
		var cols: Array = [Color("3f6f8f"), Color("b8563a"), Color("e0a83a"), Color("4f8d82")]
		for i in 6:
			var cx: float = [-22.5, 22.5, -23.0, 23.0, 0.0, -22.0][i]
			var cz: float = [-16.0, -15.0, 2.0, 4.0, 17.5, 13.0][i]
			if i == 4: cz = 21.0
			art.box(Vector3(2.8, 2.3, 5.2 if i < 2 else 2.8), art.board(cols[i % cols.size()], {"tex": "board", "uv": 1.0}), Vector3(cx, 1.15, cz), Vector3.ZERO, self, "Container")
			art.box(Vector3(2.9, 0.18, 5.3 if i < 2 else 2.9), art.board(cols[i % cols.size()].darkened(0.2), {"tex": "board", "uv": 1.0}), Vector3(cx, 2.34, cz), Vector3.ZERO, self, "ContainerTop")
		art.stamp(self, "PUERTO DE CARTÓN", Vector3(0, 5.6, -19.3), 0.34, art.CREAM)
	elif loc == "museum":
		for px in [-5.0, -1.7, 1.7, 5.0]:
			art.cyl(0.36, 4.4, art.board(Color("f4e6cc"), {"tex": "board", "uv": 1.2}), Vector3(px, 2.2, -17.8), Vector3.ZERO, self, "MuseumColumn")
			art.cyl(0.52, 0.26, art.board(Color("d8b98e"), {"tex": "board", "uv": 1.2}), Vector3(px, 4.45, -17.8), Vector3.ZERO, self, "MuseumCap")
		art.stamp(self, "MUSEO DE CARTÓN", Vector3(0, 6.0, -19.1), 0.34, art.CREAM)
	elif loc == "rooftop":
		for lp in [[-19.0, 6.0], [19.0, 6.0], [-19.0, 16.0], [19.0, 16.0], [0.0, 17.0]]:
			art.cyl(0.09, 3.4, art.board(art.KRAFT_DEEP, {"tex": "board", "uv": 1.0}), Vector3(float(lp[0]), 1.7, float(lp[1])), Vector3.ZERO, self, "RoofLampPost")
			var gl: MeshInstance3D = art.box(Vector3(0.36, 0.42, 0.36), _glow_mat(Color("ffe08a"), 1.0), Vector3(float(lp[0]), 3.55, float(lp[1])), Vector3.ZERO, self, "RoofLampGlow")
			gl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	elif loc == "greenhouse":
		for gp in [[-21.0, -13.0], [-21.0, -8.0], [-17.0, -13.0]]:
			art.box(Vector3(3.2, 1.9, 2.6), art.board(Color("cfe6dc"), {"tex": "board", "uv": 1.0}), Vector3(float(gp[0]), 0.95, float(gp[1])), Vector3.ZERO, self, "MiniGreenhouse")
			art.cutout(art.circle_points(0.55, Vector2(float(gp[0]), 2.30), 14), 0.16, Color("5f8f4a"), Vector3(0, 0, float(gp[1])), Vector3.ZERO, self, 0.05, {"tex": "paper"})
	elif loc == "villa_day" or loc == "villa_night":
		var extra: Color = Color("ffd979") if bool(th.get("moon", false)) else Color("f6e7c8")
		for wp in [[-18.0, 21.0], [18.0, 21.0], [0.0, 22.5]]:
			art.cyl(0.10, 2.9, art.board(art.KRAFT_DEEP, {"tex": "board", "uv": 1.0}), Vector3(float(wp[0]), 1.45, float(wp[1])), Vector3.ZERO, self, "GardenLamp")
			var g2: MeshInstance3D = art.box(Vector3(0.32, 0.38, 0.32), _glow_mat(extra, 1.0), Vector3(float(wp[0]), 3.02, float(wp[1])), Vector3.ZERO, self, "GardenLampGlow")
			g2.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _build_environment() -> void:
	var th: Dictionary = _theme()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(str(th.bg))
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(str(th.ambient))
	env.ambient_light_energy = 0.78
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42.0, -34.0, 0.0)
	sun.light_color = Color(str(th.sun))
	sun.light_energy = float(th.sun_e)
	sun.shadow_enabled = false
	add_child(sun)
	art.box(Vector3(260, 0.2, 260), art.board(Color(str(th.ground)), {"tex": "board", "uv": 24.0, "outline": 0.0}), Vector3(0, -0.1, 0.0), Vector3.ZERO, self, "Ground")
	# Caminos y plazas de cartón claro
	_add_ground_rect(0.0, -15.2, 35.0, 7.2, Color("ddbf90"))
	_add_ground_rect(0.0, -1.2, 22.0, 12.0, Color("ead5ad"))
	_add_ground_rect(0.0, 10.0, 4.2, 17.0, Color("e2c796"))
	_add_ground_rect(10.5, 4.0, 4.0, 24.0, Color("e2c796"))
	_add_ground_rect(-12.0, 6.0, 4.0, 26.0, Color("e2c796"))
	_add_ground_rect(-15.0, 18.8, 16.0, 4.0, Color("d8c08e"))
	_add_ground_rect(15.5, 9.0, 12.0, 8.0, Color("d7c79c"))


func _add_ground_rect(x: float, z: float, w: float, d: float, col: Color) -> void:
	art.box(Vector3(w, 0.035, d), art.board(col, {"tex": "board", "uv": 2.4, "outline": 0.0}), Vector3(x, 0.018, z), Vector3.ZERO, self, "Path")


func _build_sky() -> void:
	var th: Dictionary = _theme()
	var sky_tint: Color = Color(str(th.sky_tint))
	var sky_mat: StandardMaterial3D = art.textured_unshaded(art.tex("sky"), sky_tint)
	var walls := [
		[Vector2(260, 92), Vector3(0.0, 18.0, -70.0), Vector3.ZERO],
		[Vector2(260, 92), Vector3(0.0, 18.0, 70.0), Vector3(0.0, 180.0, 0.0)],
		[Vector2(260, 92), Vector3(-70.0, 18.0, 0.0), Vector3(0.0, 90.0, 0.0)],
		[Vector2(260, 92), Vector3(70.0, 18.0, 0.0), Vector3(0.0, -90.0, 0.0)],
	]
	for w in walls:
		var sky: MeshInstance3D = art.quad(w[0], sky_mat, w[1], w[2], self, "Sky")
		sky.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var roof: MeshInstance3D = art.quad(Vector2(260, 260), art.textured_unshaded(art.tex("skyroof"), sky_tint), Vector3(0.0, 64.0, 0.0), Vector3(-90.0, 0.0, 0.0), self, "SkyRoof")
	roof.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var sx := 20.0
	var sy := 14.0
	art.cutout(art.circle_points(4.8, Vector2.ZERO, 48), 0.05, Color("fbe0ae"), Vector3(sx, sy, -64.0), Vector3.ZERO, self, 0.0, {"tex": "paper"})
	art.cutout(art.circle_points(3.4, Vector2.ZERO, 44), 0.06, Color("f7bd4f"), Vector3(sx, sy, -63.8), Vector3.ZERO, self, 0.0, {"tex": "paper"})
	art.cutout(art.circle_points(2.4, Vector2.ZERO, 40), 0.06, Color("ffe29a"), Vector3(sx, sy, -63.6), Vector3.ZERO, self, 0.0, {"tex": "paper"})
	var data := [
		[Vector3(-18.0, 19.5, -61.5), 6.0, Color("fff1da"), 0.6, 0.07, 0.0],
		[Vector3(5.0, 23.0, -60.5), 6.8, Color("ffe9cc"), 0.65, 0.055, 1.7],
		[Vector3(-38.0, 15.5, -59.0), 5.2, Color("fff1da"), 0.55, 0.08, 3.1],
		[Vector3(40.0, 16.5, -60.5), 6.0, Color("ffe9cc"), 0.6, 0.06, 4.4],
		[Vector3(14.0, 26.0, -62.5), 4.6, Color("fff1da"), 0.5, 0.09, 5.2],
		[Vector3(-28.0, 25.0, -62.0), 5.2, Color("ffe9cc"), 0.55, 0.07, 2.4],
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


func _ridge_poly(base_y: float, peaks: Array, width: float, samples: int = 120) -> PackedVector2Array:
	var half_w: float = width * 0.5
	var pts := PackedVector2Array()
	for i in samples + 1:
		var x: float = lerpf(-half_w, half_w, float(i) / float(samples))
		pts.append(Vector2(x, _ridge_y(base_y, peaks, x)))
	pts.append(Vector2(half_w, -2.0))
	pts.append(Vector2(-half_w, -2.0))
	return pts


func _build_backdrop() -> void:
	var th: Dictionary = _theme()
	var ridge_far: Color = Color(str(th.sky_far))
	var ridge_mid: Color = Color(str(th.sky_mid))
	var far_peaks := [[-50.0, 11.0, 19.0], [-22.0, 8.2, 14.0], [4.0, 6.0, 12.0], [26.0, 9.2, 15.0], [52.0, 11.4, 18.0]]
	art.cutout(_ridge_poly(0.6, far_peaks, 180.0), 0.25, ridge_far, Vector3(0, 0, -52.0), Vector3.ZERO, self, 0.10, {"tex": "board", "uv": 0.85})
	var mid_peaks := [[-42.0, 9.0, 14.0], [-18.0, 7.0, 11.0], [4.0, 5.2, 10.0], [24.0, 7.4, 11.0], [44.0, 9.6, 14.0]]
	art.cutout(_ridge_poly(0.2, mid_peaks, 150.0), 0.26, ridge_mid, Vector3(0, 0, -44.0), Vector3.ZERO, self, 0.10, {"tex": "board", "uv": 0.85})
	var side_far := [[-34.0, 9.4, 16.0], [-8.0, 6.4, 13.0], [16.0, 8.2, 14.0], [38.0, 10.4, 17.0]]
	for cfg in [[Vector3(-56.0, 0.0, 0.0), 90.0], [Vector3(56.0, 0.0, 0.0), -90.0], [Vector3(0.0, 0.0, 56.0), 180.0]]:
		art.cutout(_ridge_poly(0.6, side_far, 170.0), 0.25, ridge_far, cfg[0] as Vector3, Vector3(0, float(cfg[1]), 0), self, 0.10, {"tex": "board", "uv": 0.85})
	var side_mid := [[-30.0, 7.6, 12.0], [-6.0, 5.0, 10.0], [14.0, 6.6, 10.5], [34.0, 8.6, 13.0]]
	for cfg2 in [[Vector3(-49.0, 0.0, 0.0), 90.0], [Vector3(49.0, 0.0, 0.0), -90.0], [Vector3(0.0, 0.0, 49.0), 180.0]]:
		art.cutout(_ridge_poly(0.2, side_mid, 150.0), 0.26, ridge_mid, cfg2[0] as Vector3, Vector3(0, float(cfg2[1]), 0), self, 0.10, {"tex": "board", "uv": 0.85})
	# Pinos perimetrales (fuera de los límites jugables)
	var pine_pts := [
		[-29.2, -19.0, 8.2, "6e8a55"], [-29.6, -9.0, 7.0, "7d9660"], [-29.2, 2.0, 7.6, "6e8a55"],
		[-29.8, 12.0, 8.4, "7d9660"], [-29.4, 21.0, 7.2, "6e8a55"],
		[29.2, -19.2, 8.0, "7d9660"], [29.6, -9.4, 7.2, "6e8a55"], [29.2, 1.6, 7.8, "7d9660"],
		[29.8, 11.6, 8.2, "6e8a55"], [29.4, 21.2, 7.0, "7d9660"],
		[-20.0, 26.0, 7.6, "6e8a55"], [-10.0, 26.4, 8.0, "7d9660"], [0.0, 26.2, 7.2, "6e8a55"],
		[10.0, 26.6, 8.2, "7d9660"], [20.0, 26.0, 7.6, "6e8a55"],
		[-26.6, -23.0, 8.6, "5f7d43"], [-17.0, -23.4, 8.0, "6b8b4b"], [-7.0, -23.0, 8.8, "5f7d43"],
		[3.0, -23.5, 8.2, "6b8b4b"], [13.0, -23.2, 8.8, "5f7d43"], [24.0, -23.4, 8.0, "6b8b4b"],
	]
	for p in pine_pts:
		var pine: Node3D = art.make_pine(float(p[2]), Color(str(p[3])))
		pine.position = Vector3(float(p[0]), 0.0, float(p[1]))
		add_child(pine)
	# Valla de estacas al fondo y en los laterales
	_build_fence_span(Vector3(0.0, 0.0, 25.2), 59.0, 0.0, 2.0)
	_build_fence_span(Vector3(-27.8, 0.0, 0.0), 51.0, 90.0, 2.0)
	_build_fence_span(Vector3(27.8, 0.0, 0.0), 51.0, -90.0, 2.0)
	_build_fence_span(Vector3(0.0, 0.0, -21.6), 59.0, 0.0, 2.0)


func _build_fence_span(center: Vector3, length: float, rot_y: float, h: float = 2.05) -> void:
	var x0 := -length * 0.5
	var x1 := length * 0.5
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
	art.cutout(pts, 0.16, art.KRAFT_LIGHT, center, Vector3(0.0, rot_y, 0.0), self, 0.05, {"tex": "board", "uv": 0.7})
	art.cutout(art.rect_points(x0 - 0.08, 0.42, x1 + 0.08, 0.58), 0.2, art.KRAFT_DARK, center, Vector3(0.0, rot_y, 0.0), self, 0.04)
	art.cutout(art.rect_points(x0 - 0.08, 0.95, x1 + 0.08, 1.09), 0.2, art.KRAFT_DARK, center, Vector3(0.0, rot_y, 0.0), self, 0.04)


func _win(wx: float, wy: float, z: float, lit: bool, k: float = 1.0, rot_y: float = 0.0) -> void:
	var ww: float = 0.52 * k
	var wh: float = 0.68 * k
	var rz: Vector3 = Vector3(0, rot_y, 0)
	art.cutout(art.rounded_rect_points(wx - ww * 0.5, wy - wh * 0.5, wx + ww * 0.5, wy + wh * 0.5, 0.06 * k, 2), 0.07, art.INK, Vector3(0, 0, z), rz, self, 0.03 * k)
	var pane: Color = Color("ffd979") if lit else Color("9fc3c0")
	art.cutout(art.rect_points(wx - ww * 0.36, wy - wh * 0.36, wx + ww * 0.36, wy + wh * 0.36), 0.05, pane, Vector3(0, 0, z + 0.05), rz, self, 0.0, {"tex": "paper"})
	art.cutout(art.rect_points(wx - 0.028 * k, wy - wh * 0.36, wx + 0.028 * k, wy + wh * 0.36), 0.05, art.INK, Vector3(0, 0, z + 0.09), rz, self, 0.0)
	art.cutout(art.rect_points(wx - ww * 0.36, wy - 0.028 * k, wx + ww * 0.36, wy + 0.028 * k), 0.05, art.INK, Vector3(0, 0, z + 0.095), rz, self, 0.0)
	art.cutout(art.rect_points(wx - ww * 0.5 - 0.10 * k, wy - wh * 0.5 - 0.13 * k, wx + ww * 0.5 + 0.10 * k, wy - wh * 0.5 - 0.02 * k), 0.08, art.KRAFT_LIGHT, Vector3(0, 0, z + 0.03), rz, self, 0.03 * k, {"tex": "paper"})
	art.cutout(art.rect_points(wx - ww * 0.5 - 0.10 * k, wy + wh * 0.5 + 0.02 * k, wx + ww * 0.5 + 0.10 * k, wy + wh * 0.5 + 0.11 * k), 0.08, art.KRAFT_DARK, Vector3(0, 0, z + 0.03), rz, self, 0.03 * k, {"tex": "paper"})


func _build_villa() -> void:
	# Fachada de la mansión al norte (z = -19.6)
	var z := -19.6
	var th: Dictionary = _theme()
	var wall_col: Color = Color(str(th.wall))
	var roof_main: Color = Color(str(th.roof))
	var roof_dark: Color = roof_main.darkened(0.18)
	# Cuerpo central y alas
	art.cutout(art.rounded_rect_points(-20.5, 0.0, 20.5, 6.6, 0.12, 3), 0.55, wall_col, Vector3(0, 0, z), Vector3.ZERO, self, 0.10, {"tex": "board", "uv": 0.7})
	art.cutout(art.rounded_rect_points(-9.5, 6.5, 9.5, 8.4, 0.10, 3), 0.45, wall_col.darkened(0.08), Vector3(0, 0, z + 0.02), Vector3.ZERO, self, 0.09, {"tex": "board", "uv": 0.7})
	# Tejados de cartón
	art.cutout(PackedVector2Array([Vector2(-21.8, 6.55), Vector2(21.8, 6.55), Vector2(17.2, 9.3), Vector2(-17.2, 9.3)]), 0.60, roof_main, Vector3(0, 0, z + 0.05), Vector3.ZERO, self, 0.10, {"tex": "paper"})
	art.cutout(PackedVector2Array([Vector2(-10.6, 8.35), Vector2(10.6, 8.35), Vector2(0.0, 10.6)]), 0.50, roof_dark, Vector3(0, 0, z + 0.10), Vector3.ZERO, self, 0.09, {"tex": "paper"})
	# Torres laterales
	for tx in [-17.2, 17.2]:
		art.cutout(art.rounded_rect_points(tx - 2.5, 0.0, tx + 2.5, 9.4, 0.08, 2), 0.62, wall_col.lightened(0.04), Vector3(0, 0, z + 0.22), Vector3.ZERO, self, 0.10, {"tex": "board", "uv": 0.7})
		art.cutout(PackedVector2Array([Vector2(tx - 3.1, 9.3), Vector2(tx + 3.1, 9.3), Vector2(tx, 11.5)]), 0.56, roof_main.darkened(0.3), Vector3(0, 0, z + 0.30), Vector3.ZERO, self, 0.09, {"tex": "paper"})
		_win(tx, 7.8, z + 0.62, true, 1.5)
		_win(tx, 4.6, z + 0.62, false, 1.4)
		_win(tx, 1.9, z + 0.62, true, 1.2)
	# Ventanas del cuerpo
	for wx2 in [-14.0, -10.4, 10.4, 14.0]:
		_win(wx2, 2.0, z + 0.36, true, 1.3)
		_win(wx2, 4.6, z + 0.36, false, 1.3)
	for wx3 in [-7.4, -4.4, 4.4, 7.4]:
		_win(wx3, 5.0, z + 0.36, false, 1.25)
	# Pórtico central con columnas
	art.cutout(art.rounded_rect_points(-4.6, 4.4, 4.6, 6.8, 0.10, 2), 0.55, wall_col.lightened(0.08), Vector3(0, 0, z + 0.42), Vector3.ZERO, self, 0.09, {"tex": "board", "uv": 0.7})
	art.cutout(PackedVector2Array([Vector2(-5.2, 6.7), Vector2(5.2, 6.7), Vector2(0.0, 8.2)]), 0.55, roof_main, Vector3(0, 0, z + 0.46), Vector3.ZERO, self, 0.09, {"tex": "paper"})
	for cx in [-3.7, -1.35, 1.35, 3.7]:
		art.box(Vector3(0.42, 4.5, 0.42), art.board(Color("f8ecd4"), {"tex": "board", "uv": 0.8}), Vector3(cx, 2.25, z + 0.72), Vector3.ZERO, self, "Column")
		art.box(Vector3(0.62, 0.24, 0.62), art.board(Color("d8bd92"), {"tex": "board", "uv": 0.8}), Vector3(cx, 4.5, z + 0.72), Vector3.ZERO, self, "Cap")
		art.box(Vector3(0.62, 0.24, 0.62), art.board(Color("d8bd92"), {"tex": "board", "uv": 0.8}), Vector3(cx, 0.12, z + 0.72), Vector3.ZERO, self, "Base")
	# Puerta doble
	art.cutout(art.rounded_rect_points(-1.3, 0.0, 1.3, 3.4, 0.25, 4), 0.10, Color("5d3a22"), Vector3(0, 0, z + 0.40), Vector3.ZERO, self, 0.06, {"tex": "paper"})
	art.cutout(art.rect_points(-0.06, 0.0, 0.06, 3.3), 0.05, Color("2f1a0e"), Vector3(0, 0, z + 0.47), Vector3.ZERO, self, 0.0)
	for hx in [-0.28, 0.28]:
		art.cutout(art.circle_points(0.07, Vector2(hx, 1.55), 12), 0.04, art.MUSTARD, Vector3(0, 0, z + 0.50), Vector3.ZERO, self, 0.015, {"tex": "paper"})
	# Escudo / estrella sobre la puerta
	art.cutout(art.star_points(0.62, 0.28, 5, 0.0, Vector2(0, 5.35)), 0.08, art.MUSTARD, Vector3(0, 0, z + 0.90), Vector3.ZERO, self, 0.05, {"tex": "paper"})
	# Escalinata y alfombra
	art.box(Vector3(7.2, 0.14, 1.3), art.board(Color("e6d2ae"), {"tex": "board", "uv": 1.2}), Vector3(0, 0.07, -18.35), Vector3.ZERO, self, "Step")
	art.box(Vector3(5.4, 0.14, 0.9), art.board(Color("d9c29b"), {"tex": "board", "uv": 1.2}), Vector3(0, 0.16, -18.7), Vector3.ZERO, self, "Step")
	art.box(Vector3(1.9, 0.05, 4.6), art.board(Color("a83a2d"), {"tex": "paper", "uv": 1.0, "outline": 0.0}), Vector3(0, 0.045, -15.6), Vector3.ZERO, self, "Carpet")
	art.stamp(self, str(th.name), Vector3(0, 6.0, z + 0.90), 0.30, art.CREAM)
	# Banderines en las torres
	for tx2 in [-17.2, 17.2]:
		art.cutout(art.rect_points(tx2 - 0.04, 11.3, tx2 + 0.04, 12.6), 0.08, art.KRAFT_DEEP, Vector3(0, 0, z + 0.20), Vector3.ZERO, self, 0.02)
		art.cutout(PackedVector2Array([Vector2(tx2 + 0.04, 12.55), Vector2(tx2 + 1.5, 12.2), Vector2(tx2 + 0.04, 11.75)]), 0.05, art.TEAL if tx2 < 0.0 else art.RED, Vector3(0, 0, z + 0.18), Vector3.ZERO, self, 0.04, {"tex": "paper"})


func _build_garden() -> void:
	# --- Fuente central ---
	var fx0: float = FOUNTAIN.x
	var fz0: float = FOUNTAIN.y
	art.blob_shadow(self, Vector3(fx0, 0.02, fz0), 6.4, 6.4, 0.36)
	art.cyl(2.65, 0.42, art.board(Color("e4d0aa"), {"tex": "board", "uv": 1.2}), Vector3(fx0, 0.21, fz0), Vector3.ZERO, self, "FountainRim")
	art.cyl(2.42, 0.08, _glow_mat(Color("7fc4d6"), 0.95), Vector3(fx0, 0.46, fz0), Vector3.ZERO, self, "FountainWater")
	art.cyl(0.42, 1.5, art.board(Color("d8c29a"), {"tex": "board", "uv": 1.2}), Vector3(fx0, 1.2, fz0), Vector3.ZERO, self, "FountainColumn")
	art.cyl(1.15, 0.22, art.board(Color("e4d0aa"), {"tex": "board", "uv": 1.2}), Vector3(fx0, 1.62, fz0), Vector3.ZERO, self, "FountainBowl")
	art.cyl(0.92, 0.06, _glow_mat(Color("8fd0df"), 0.95), Vector3(fx0, 1.75, fz0), Vector3.ZERO, self, "FountainTop")
	art.cutout(art.star_points(0.42, 0.18, 5, 0.0, Vector2(0, 2.25)), 0.12, art.MUSTARD, Vector3(fx0, 0, fz0), Vector3.ZERO, self, 0.05, {"tex": "paper"})
	art.stamp(self, "PLAZA DEL BARÓN", Vector3(fx0, 2.95, fz0 + 0.2), 0.26, art.CREAM)

	# --- Pedestal y valija (objetivo 2) ---
	art.box(Vector3(0.92, 1.0, 0.92), art.board(Color("efe0c0"), {"tex": "board", "uv": 1.4}), Vector3(4.9, 0.5, 0.75), Vector3.ZERO, self, "Pedestal")
	art.box(Vector3(1.08, 0.10, 1.08), art.board(Color("d6bf96"), {"tex": "board", "uv": 1.4}), Vector3(4.9, 1.04, 0.75), Vector3.ZERO, self, "PedestalTop")
	art.box(Vector3(0.78, 0.07, 0.62), art.board(Color("a83a2d"), {"tex": "paper", "uv": 1.0, "outline": 0.0}), Vector3(4.9, 1.11, 0.75), Vector3.ZERO, self, "Cushion")
	_case_node = art.make_briefcase()
	_case_node.position = Vector3(4.9, 1.20, 0.75)
	_case_node.scale = Vector3.ONE * 1.12
	_case_node.rotation_degrees.y = 10.0
	add_child(_case_node)
	_case_pedestal_lbl = art.stamp(self, "PRUEBAS", Vector3(4.9, 0.62, 0.75 + 0.52), 0.16, art.INK)
	_case_marker = _make_marker()
	_case_marker.position = Vector3(4.9, 2.5, 0.75)
	add_child(_case_marker)
	_markers.append({"node": _case_marker, "base_y": 2.5, "phase": 0.4})

	# --- Invernadero (noreste) ---
	_obstacles.append({"kind": "box", "x": 21.5, "z": -12.5, "hw": 2.5, "hd": 1.9, "h": 2.4, "tex": "greenhouse"})
	art.box(Vector3(5.0, 0.32, 3.8), art.board(Color("d8c29a"), {"tex": "board", "uv": 1.2}), Vector3(21.5, 0.16, -12.5), Vector3.ZERO, self, "GreenhouseBase")
	var glass: StandardMaterial3D = _glow_mat(Color("bfe6e0"), 0.42)
	art.box(Vector3(4.8, 2.3, 0.08), glass, Vector3(21.5, 1.5, -10.65), Vector3.ZERO, self, "GlassFront")
	art.box(Vector3(0.08, 2.3, 3.7), glass, Vector3(19.05, 1.5, -12.5), Vector3.ZERO, self, "GlassSide")
	art.box(Vector3(4.9, 0.10, 4.0), art.board(Color("8fb3a8"), {"tex": "board", "uv": 1.5}), Vector3(21.5, 2.75, -12.5), Vector3(-8, 0, 0), self, "GreenhouseRoof")
	for px in [19.1, 23.9]:
		for pz in [-10.6, -14.4]:
			art.box(Vector3(0.14, 2.6, 0.14), art.board(art.KRAFT_LIGHT, {"tex": "board", "uv": 1.0}), Vector3(px, 1.4, pz), Vector3.ZERO, self, "GHPost")
	# Plantas dentro
	for i in 6:
		var gx: float = 19.8 + float(i % 3) * 1.6
		var gz: float = -11.6 - float(i / 3) * 1.5
		art.cutout(art.circle_points(0.42, Vector2.ZERO, 16), 0.14, Color("5f8f4a") if i % 2 == 0 else Color("7aa45c"), Vector3(gx, 1.0, gz), Vector3.ZERO, self, 0.04, {"tex": "paper"})
		art.cutout(art.ellipse_points(Vector2(0.0, 0.85), 0.24, 0.18, 0.0, 14), 0.10, Color("d9a45a"), Vector3(gx, 0.9, gz + 0.04), Vector3.ZERO, self, 0.035, {"tex": "paper"})
	art.stamp(self, "INVERNADERO", Vector3(21.5, 2.35, -10.55), 0.22, art.INK)

	# --- Piscina (sureste) ---
	art.box(Vector3(8.4, 0.26, 5.4), art.board(Color("e8d7b4"), {"tex": "board", "uv": 1.4}), Vector3(15.0, 0.13, 12.0), Vector3.ZERO, self, "PoolRim")
	art.box(Vector3(7.5, 0.12, 4.5), _glow_mat(Color("5fb7cc"), 0.95), Vector3(15.0, 0.30, 12.0), Vector3.ZERO, self, "PoolWater")
	for lx in [13.0, 15.0]:
		art.cutout(art.rect_points(lx - 0.04, 0.3, lx + 0.04, 1.0), 0.05, Color("e9e1d0"), Vector3(0, 0, 14.65), Vector3.ZERO, self, 0.02)
	art.cutout(art.circle_points(0.42, Vector2.ZERO, 20), 0.10, art.RED, Vector3(17.2, 0.42, 11.0), Vector3(-90, 0, 0), self, 0.04, {"tex": "paper"})
	art.stamp(self, "PISCINA", Vector3(15.0, 0.62, 14.45), 0.22, art.INK)

	# --- Gazebo (suroeste) ---
	var gz0 := Vector2(-12.0, 13.9)
	art.box(Vector3(5.6, 0.22, 4.4), art.board(Color("e3c796"), {"tex": "board", "uv": 1.4}), Vector3(gz0.x, 0.11, gz0.y), Vector3.ZERO, self, "GazeboFloor")
	for px2 in [-14.6, -10.0]:
		for pz2 in [12.4, 15.4]:
			art.cyl(0.22, 2.6, art.board(art.CREAM, {"tex": "board", "uv": 1.4}), Vector3(px2, 1.52, pz2), Vector3.ZERO, self, "GazeboPillar")
	art.cyl(3.3, 0.75, art.board(Color("3f8a86"), {"tex": "board", "uv": 1.3}), Vector3(gz0.x, 3.15, gz0.y), Vector3.ZERO, self, "GazeboRoof", 0.25, 8)
	art.cyl(3.42, 0.14, art.board(art.CREAM, {"tex": "board", "uv": 1.3}), Vector3(gz0.x, 2.78, gz0.y), Vector3.ZERO, self, "GazeboTrim", -1.0, 8)
	art.stamp(self, "GAZEBO", Vector3(gz0.x, 2.45, 15.15), 0.2, art.CREAM)

	# --- Furgoneta de extracción (suroeste) ---
	var vx: float = VAN_POS.x
	var vz: float = VAN_POS.y
	art.blob_shadow(self, Vector3(vx, 0.025, vz), 3.4, 5.2, 0.4)
	art.box(Vector3(2.6, 2.1, 4.3), art.board(Color("f1e7d0"), {"tex": "board", "uv": 1.2}), Vector3(vx, 1.2, vz - 0.2), Vector3.ZERO, self, "VanBody")
	art.box(Vector3(2.5, 1.5, 1.3), art.board(Color("e9dcc0"), {"tex": "board", "uv": 1.2}), Vector3(vx, 0.95, vz + 2.4), Vector3.ZERO, self, "VanCab")
	art.box(Vector3(2.12, 0.72, 0.08), art.board(Color("8fc6cf"), {"tex": "paper", "uv": 1.0}), Vector3(vx, 1.25, vz + 3.06), Vector3.ZERO, self, "VanGlass")
	art.box(Vector3(2.64, 0.42, 4.34), art.board(Color("3f8a86"), {"tex": "paper", "uv": 1.0}), Vector3(vx, 0.72, vz - 0.2), Vector3.ZERO, self, "VanStripe")
	for wx in [vx - 1.25, vx + 1.25]:
		for wz in [vz - 1.4, vz + 1.4, vz + 2.45]:
			art.cyl(0.46, 0.28, art.flat(Color("2f2b2a")), Vector3(wx, 0.46, wz), Vector3(0, 0, 90), self, "Wheel")
	art.stamp(self, "EXTRACCIÓN", Vector3(vx, 1.55, vz - 2.38), 0.24, art.INK)
	# Lateral visible desde la zona de extracción (cara este, +x)
	art.box(Vector3(0.06, 0.82, 1.15), art.board(Color("8fc6cf"), {"tex": "paper", "uv": 1.0}), Vector3(vx + 1.33, 1.62, vz - 0.2), Vector3.ZERO, self, "VanSideWin")
	art.box(Vector3(0.07, 1.5, 0.10), art.board(Color("c9bda6"), {"tex": "board", "uv": 1.0}), Vector3(vx + 1.32, 1.25, vz + 0.45), Vector3.ZERO, self, "VanDoorSeam")
	art.box(Vector3(0.09, 0.16, 0.3), art.board(art.INK, {"tex": "paper", "uv": 1.0}), Vector3(vx + 1.35, 1.45, vz + 0.28), Vector3.ZERO, self, "VanHandle")
	var vlbl: Label3D = art.stamp(self, "SNIPBOARD", Vector3(vx + 1.40, 1.42, vz - 1.55), 0.17, art.CREAM)
	vlbl.rotation_degrees = Vector3(0.0, 90.0, 0.0)

	# --- Garitas / columnas, macetas y atrezo ---
	for p in [[-18.2, -12.4], [18.2, -12.4], [-17.6, 16.0], [18.6, 16.4], [7.0, -15.0], [-7.0, -15.0]]:
		art.cyl(0.52, 0.55, art.board(Color("c77a4a"), {"tex": "board", "uv": 1.0}), Vector3(float(p[0]), 0.28, float(p[1])), Vector3.ZERO, self, "Pot")
		art.cutout(art.circle_points(0.62, Vector2.ZERO, 18), 0.18, Color("6b9a52"), Vector3(float(p[0]), 1.0, float(p[1])), Vector3.ZERO, self, 0.05, {"tex": "paper"})
		art.cutout(art.circle_points(0.30, Vector2(-0.24, 0.14), 12), 0.06, art.RED, Vector3(float(p[0]), 1.0, float(p[1]) + 0.12), Vector3.ZERO, self, 0.03, {"tex": "paper"})
		art.cutout(art.circle_points(0.26, Vector2(0.26, 0.05), 12), 0.06, art.MUSTARD, Vector3(float(p[0]), 1.0, float(p[1]) + 0.14), Vector3.ZERO, self, 0.03, {"tex": "paper"})
	for bp in [[-5.6, 2.8, "TEAL"], [6.0, 11.0, "RED"], [-18.0, 14.0, "MUSTARD"], [12.0, -4.6, "RED"], [-2.4, -6.8, "TEAL"]]:
		art.make_can_decor(self, Vector3(float(bp[0]), 0.0, float(bp[1])), art.get(str(bp[2])), 1.0)
	# Banderines de fiesta
	for px3 in [-16.2, 16.2]:
		for pz3 in [-17.6, -3.8]:
			art.cutout(art.rounded_rect_points(px3 - 0.11, 0.0, px3 + 0.11, 5.9, 0.04, 2), 0.2, art.KRAFT_DARK, Vector3(0, 0, pz3), Vector3.ZERO, self, 0.05)
			art.cutout(art.circle_points(0.22, Vector2(px3, 5.95), 14), 0.22, art.MUSTARD, Vector3(0, 0, pz3 + 0.02), Vector3.ZERO, self, 0.05, {"tex": "paper"})
	_bunting_line(-16.2, 5.78, 16.2, 5.78, -17.4, 0.9, 26, 0)
	_bunting_line(-16.2, 5.72, 16.2, 5.72, -3.6, 1.25, 26, 1)


func _ring_points(outer: float, inner: float, seg: int = 24) -> PackedVector2Array:
	return PackedVector2Array()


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
	art.cutout(_rope_polygon(line_pts, 0.035), 0.06, art.KRAFT_DEEP, Vector3(0, 0, z), Vector3.ZERO, self, 0.0, {"tex": "paper"})
	var colors: Array = [art.RED, art.CREAM, art.TEAL, art.MUSTARD]
	var rng_f := RandomNumberGenerator.new()
	rng_f.seed = 200 + seed_i
	for i in count:
		var t: float = (float(i) + 0.5) / float(count)
		var p := Vector2(lerpf(x0, x1, t), lerpf(y0, y1, t) - 4.0 * sag * t * (1.0 - t))
		var col: Color = colors[(i + seed_i) % colors.size()]
		var tri := PackedVector2Array([p + Vector2(-0.24, -0.01), p + Vector2(0.24, -0.01), p + Vector2(0.0, -0.56)])
		art.cutout(tri, 0.04, col, Vector3(0, 0, z + 0.06), Vector3.ZERO, self, 0.042, {"tex": "paper"})


func _build_covers_visual() -> void:
	var th: Dictionary = _theme()
	var hedge_a: Color = Color(str(th.hedge))
	var hedge_b: Color = Color(str(th.hedge2))
	var handled := ["fountain", "pedestal", "pool", "van", "greenhouse"]
	for i in OBSTACLES.size():
		var o: Dictionary = OBSTACLES[i]
		var tex: String = str(o.get("tex", ""))
		if tex in handled:
			continue
		var x: float = float(o.x)
		var z: float = float(o.z)
		var h: float = float(o.h)
		var kind: String = str(o.kind)
		if tex == "hedge":
			var hw: float = float(o.hw)
			var hd: float = float(o.hd)
			var col: Color = hedge_a if i % 2 == 0 else hedge_b
			art.box(Vector3(hw * 2.0, h, hd * 2.0), art.board(col, {"tex": "board", "uv": 1.1}), Vector3(x, h * 0.5, z), Vector3.ZERO, self, "Hedge")
			art.box(Vector3(hw * 2.0 + 0.16, 0.16, hd * 2.0 + 0.16), art.board(col.lightened(0.12), {"tex": "board", "uv": 1.1}), Vector3(x, h + 0.02, z), Vector3.ZERO, self, "HedgeTop")
			art.blob_shadow(self, Vector3(x, 0.02, z), hw * 2.5, hd * 3.2, 0.34)
			# Manchas de follaje
			for k in 3:
				var lx: float = x - hw + (float(k) + 0.5) * (hw * 2.0 / 3.0)
				art.cutout(art.circle_points(0.34, Vector2(lx, 0.86 + 0.14 * (k % 2)), 14), 0.06, col.lightened(0.1), Vector3(0, 0, z + hd + 0.02), Vector3.ZERO, self, 0.04, {"tex": "paper"})
		elif tex == "crate" or (kind == "box" and tex == ""):
			var w: float = float(o.hw) * 2.0
			var d: float = float(o.hd) * 2.0
			var tint: Color = [art.KRAFT, art.KRAFT_LIGHT, art.KRAFT_DARK][i % 3]
			art.add_crate(self, Vector3(x, 0.0, z), Vector3(w, h, d), tint, "FRÁGIL" if i % 4 == 0 else "", 0.0)
			art.blob_shadow(self, Vector3(x, 0.02, z), w * 1.3, d * 1.9, 0.38)
		elif tex == "wall":
			var half: float = float(o.hw) if float(o.hw) >= float(o.hd) else float(o.hd)
			var px0: float = x - float(o.hw)
			var px1: float = x + float(o.hw)
			if float(o.hd) > float(o.hw):
				px0 = x - 0.14
				px1 = x + 0.14
				art.cutout(art.rounded_rect_points(px0, 0.0, px1, h, 0.05, 2), 0.22, Color("dfae72"), Vector3(0, 0, z - float(o.hd)), Vector3.ZERO, self, 0.06, {"tex": "board", "uv": 0.9})
				art.cutout(art.rounded_rect_points(px0, 0.0, px1, h, 0.05, 2), 0.22, Color("d49f63"), Vector3(0, 0, z + float(o.hd)), Vector3.ZERO, self, 0.06, {"tex": "board", "uv": 0.9})
				for ez in [z - float(o.hd) + 0.06, z + float(o.hd) - 0.06]:
					art.cutout(art.rect_points(px0 - 0.06, h - 0.16, px1 + 0.06, h + 0.05), 0.26, art.KRAFT_DEEP, Vector3(0, 0, ez), Vector3.ZERO, self, 0.04, {"tex": "paper"})
				art.blob_shadow(self, Vector3(x, 0.02, z), 1.4, float(o.hd) * 2.4, 0.34)
			else:
				art.cutout(art.rounded_rect_points(px0, 0.0, px1, h, 0.06, 2), 0.22, Color("dfae72"), Vector3(0, 0, z), Vector3.ZERO, self, 0.075, {"tex": "board", "uv": 0.9})
				art.cutout(art.rect_points(px0 - 0.05, h - 0.16, px1 + 0.05, h + 0.05), 0.27, art.KRAFT_DEEP, Vector3(0, 0, z - 0.02), Vector3.ZERO, self, 0.05, {"tex": "paper"})
				art.cutout(art.rect_points(px0 - 0.05, 0.0, px1 + 0.05, 0.18), 0.27, art.KRAFT_DEEP, Vector3(0, 0, z - 0.02), Vector3.ZERO, self, 0.05, {"tex": "paper"})
				for sx in [-1.0, 1.0]:
					var tape: MeshInstance3D = art.quad(Vector2(0.42, 0.14), art.textured_unshaded(art.tex("tape")), Vector3(x + sx * (half - 0.08), h - 0.24, z + 0.14), Vector3(0, 0, 38.0 * sx), self, "Tape")
					tape.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				art.stamp(self, "CUBIERTO", Vector3(x, h * 0.58, z + 0.14), 0.19, art.INK)
				art.blob_shadow(self, Vector3(x, 0.02, z), half * 2.4, 1.2, 0.36)
		elif tex == "pillar":
			art.cyl(0.30, h, art.board(art.CREAM, {"tex": "board", "uv": 1.4}), Vector3(x, h * 0.5, z), Vector3.ZERO, self, "Pillar")
			art.cyl(0.40, 0.18, art.board(Color("d8bd92"), {"tex": "board", "uv": 1.2}), Vector3(x, h * 0.5 + 0.2, z), Vector3.ZERO, self, "PillarCap")


func _build_hide_zones() -> void:
	for i in HIDE_ZONES.size():
		var hz = HIDE_ZONES[i]
		var hx: float = float(hz[0])
		var hzz: float = float(hz[1])
		var hr: float = float(hz[2])
		var disc_mat: StandardMaterial3D = _glow_mat(Color("83d88f"), 0.22)
		art.cyl(hr, 0.025, disc_mat, Vector3(hx, 0.045, hzz), Vector3.ZERO, self, "HideDisc")
		# Arbustos alrededor con huecos de entrada
		for j in 4:
			var ang: float = deg_to_rad(45.0 + 90.0 * float(j) + 15.0 * float(i % 2))
			var bx: float = hx + cos(ang) * (hr + 0.62)
			var bz: float = hzz + sin(ang) * (hr + 0.62)
			_bush(bx, bz, 0.78, j % 2 == 0, ang)
		var lbl := Label3D.new()
		lbl.text = "OCULTO"
		lbl.font = art.font("display")
		lbl.font_size = 44
		lbl.pixel_size = 0.0028
		lbl.modulate = Color("c9f5cf")
		lbl.outline_modulate = art.INK
		lbl.outline_size = 14
		lbl.shaded = false
		lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		lbl.position = Vector3(hx, 2.15, hzz)
		add_child(lbl)


func _bush(bx: float, bz: float, s: float, dark: bool, ang: float) -> void:
	var thb: Dictionary = _theme()
	var bcol: Color = Color(str(thb.bush))
	var col: Color = bcol.darkened(0.12) if dark else bcol.lightened(0.06)
	for cross in 2:
		var rr: float = ang + (0.0 if cross == 0 else PI * 0.5)
		for k in 3:
			var ox: float = (float(k) - 1.0) * s * 0.55
			var oy: float = 0.62 + 0.16 * (k % 2)
			var pts: PackedVector2Array = art.circle_points(s * (0.72 if k == 1 else 0.56), Vector2(ox, oy), 14)
			art.cutout(pts, 0.22, col.lightened(0.05 if k == 1 else 0.0), Vector3(bx, 0.0, bz), Vector3(0, rad_to_deg(rr), 0), self, 0.045, {"tex": "paper"})


func _build_extract() -> void:
	var mat: StandardMaterial3D = _glow_mat(Color("7fe3a0"), 0.26)
	_extract_ring = art.cyl(EXTRACT_RADIUS, 0.03, mat, Vector3(EXTRACT_POS.x, 0.05, EXTRACT_POS.y), Vector3.ZERO, self, "ExtractRing")
	_extract_label = Label3D.new()
	_extract_label.text = "FURGONETA"
	_extract_label.font = art.font("display")
	_extract_label.font_size = 50
	_extract_label.pixel_size = 0.0030
	_extract_label.modulate = Color("ffe6bd")
	_extract_label.outline_modulate = art.INK
	_extract_label.outline_size = 18
	_extract_label.shaded = false
	_extract_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_extract_label.position = Vector3(EXTRACT_POS.x, 2.45, EXTRACT_POS.y)
	add_child(_extract_label)


func _build_camera() -> void:
	cam = Camera3D.new()
	cam.name = "PlayerCamera"
	cam.position = player_pos + Vector3(0.0, EYE_HEIGHT, 0.0)
	cam.rotation_degrees = Vector3(-2.0, 0.0, 0.0)
	cam.fov = float(Settings.fov)
	cam.near = 0.08
	cam.far = 180.0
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


# ================================================================== Efectos y ambiente
var _mark_rot := 0.0
var _mark_t := 0.0


func _update_markers(delta: float) -> void:
	_mark_t += delta
	_mark_rot += delta
	for m in _markers:
		var node: Node3D = m.node
		if not is_instance_valid(node) or not node.visible:
			continue
		var ph: float = float(m.phase)
		node.position.y = float(m.base_y) + sin(_mark_t * 2.2 + ph) * 0.12
		node.rotation.y = _mark_rot * 1.4 + ph
		var sc: float = 1.0 + 0.09 * sin(_mark_t * 4.0 + ph)
		node.scale = Vector3.ONE * sc
	if _extract_ring and _extract_ring.visible:
		var p: float = 1.0 + 0.035 * sin(_mark_t * 4.0)
		_extract_ring.scale = Vector3(p, 1.0, p)
	if _extract_label and _extract_label.visible:
		_extract_label.position.y = 2.45 + sin(_mark_t * 2.4) * 0.10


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
		elif kind == "tracer":
			var a: float = clampf(1.0 - u * 2.4, 0.0, 1.0)
			var mi: MeshInstance3D = node
			if mi.material_override is StandardMaterial3D:
				var mm: StandardMaterial3D = mi.material_override
				mm.albedo_color.a = a


func _update_ambient(delta: float) -> void:
	for c in _clouds:
		var node: Node3D = c.node
		node.position.x = float(c.x) + sin(_t * float(c.speed) + float(c.phase)) * float(c.amp)
		node.position.y = float(c.y) + sin(_t * 0.35 + float(c.phase) * 2.0) * 0.05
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
