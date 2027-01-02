extends Node3D
## Modo 1 jugador estilo FPS: camara en primera persona que se mueve por la
## plaza de carton (joystick izquierdo / WASD), mira con el lado derecho o el
## raton, disparo, recarga, vidas, puntos y panel de fin de ronda.

signal exit_requested
signal next_mission_requested(mission_idx: int)

const ArtScript = preload("res://art.gd")
const ArenaScript = preload("res://arena.gd")
const StealthScript = preload("res://stealth.gd")
const DuelScript = preload("res://duel.gd")
const CharactersScript = preload("res://characters.gd")
const StoryScript = preload("res://story.gd")
const ScopeShader = preload("res://shaders/scope.gdshader")

const TARGET_KILLS := 6
const MAX_HP := 3
const ROUND_TIME := 90.0
const MAG_SIZE := 5
const RELOAD_TIME := 1.05
const PITCH_MIN := -68.0
const PITCH_MAX := 62.0
const BASE_PITCH := -3.0
const WALK_SPEED := 3.9
const RUN_SPEED := 5.6
const JOY_RADIUS := 62.0

var art: Node
var arena: Node3D
var sfx_play := Callable()

# Modo campaña sigilosa (Hitman). -1 = campo de tiro clásico.
var mission_idx := -1
var _is_mission := false
var _is_duel := false
var _mission_result: Dictionary = {}
var _progress_caps: Array = []

# Estado de la partida
var _yaw := 0.0
var _pitch := BASE_PITCH
var _scoped := false
var _scope_amt := 0.0
var _hp := MAX_HP
var _kills := 0
var _score := 0
var _shots := 0
var _hits := 0
var _time_left := ROUND_TIME
var _ammo := MAG_SIZE
var _reloading := 0.0
var _reload_wait := 0.0
var _cooldown := 0.0
var _round_active := false
var _ended := false
var _qa_mode := false
var _end_pending := false
var _end_delay := 0.0
var _end_win := false
var _end_reason := ""
var _kick := 0.0
var _shake := 0.0
var _cross_spread := 0.0
var _hitmarker_t := -1.0
var _hitmarker_head := false
var _t := 0.0
var _hint_shown := false
var _streak := 0
var _multi_t := 0.0
var _multi_count := 0
var _regen_t := 0.0
var _feed: Array = []
var _medal_tw: Tween
var _bob_phase := 0.0
var _bob_amt := 0.0
var _sprint := false
var _crouch := 0.0
var _qa_live := false
var _qa_auto := false
var _qa_next_shot := 0.0
var _qa_restarts := 0
var _qa_end_wait := -1.0

# Entrada
var _drag_id := -1
var _dragging := false
var _drag_moved := 0.0
var _drag_t := 0.0
var _touch_mode := false
var _look_id := -1
var _joy_id := -1
var _joy_vec := Vector2.ZERO
var _joy_origin := Vector2.ZERO
var _joy_knob := Vector2.ZERO
var _joy_visible := false

# HUD
var _root: Control
var _scope_rect: ColorRect
var _scope_mat: ShaderMaterial
var _reticle: ScopeReticle
var _damage_rect: ColorRect
var _joy_indicator: JoystickDraw
var _crosshair: CrosshairDraw
var _hitmarker: HitMarkerDraw
var _kills_label: Label
var _time_label: Label
var _score_label: Label
var _ammo_label: Label
var _ammo_caption: Label
var _ammo_chip: PanelContainer
var _feed_box: VBoxContainer
var _medal: Label
var _hearts: Array = []
var _fire_btn: Button
var _fire_left_btn: Button
var _reload_btn: Button
var _scope_btn: Button
var _banner: Label
var _hint: Label
var _end_root: Control
var _end_card: PanelContainer
var _end_title: Label
var _end_sub: Label
var _end_bajas: Label
var _end_puntos: Label
var _end_precision: Label
var _end_again: Button
var _end_menu: Button
var _progress_card: PanelContainer
var _hearts_card: PanelContainer
var _exit_btn: Button

# HUD de misión sigilosa
var _m_card: PanelContainer
var _m_code: Label
var _m_objective: Label
var _m_timer: Label
var _m_state: Label
var _m_susp: SuspicionBar
var _m_intel: PanelContainer
var _m_intel_body: Label
var _m_prompt: Label
var _end_cap: Label
var _end_stat_caps: Array = []
var _end_next: Button
var _end_tip: Label

# HUD de misión sigilosa
var _m_last_prompt_col := Color("fff3dc")
var _extracted_qa := false
var _qa_end_delay := 0.0
var _paused := false
var _pause_root: Control
var _pause_tab := 0
var _pause_tab_btns: Array = []
var _pause_main_box: Control
var _pause_opt_box: Control
var _pause_title: Label
var _pause_info: Label
var _pause_agent: Label
var _pause_btn: Button
var _opt_sliders: Dictionary = {}
var _opt_values: Dictionary = {}
var _opt_buttons: Dictionary = {}
var _story_mode := false
var _cutscene_active := false
var _cutscene_data: Array = []
var _cutscene_shot := 0
var _cutscene_t := 0.0
var _cutscene_shot_t := 0.0
var _cut_ui: Control
var _cut_layer: CanvasLayer
var _cut_bar_top: ColorRect
var _cut_bar_bot: ColorRect
var _cut_card: PanelContainer
var _cut_chapter: Label
var _cut_title: Label
var _cut_location: Label
var _cut_speaker: Label
var _cut_line: Label
var _cut_skip: Button
var _cut_fade: ColorRect
var _cut_vignette: TextureRect
var _cut_char_art: Control
var _story_recorded := false
var _story_mission_order: Array = []
var _cut_cam: Camera3D
var _cut_was_bots := true
var _pause_hud_btn: Button
var story_mode := false
var duel_map := -1


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	art = ArtScript.new()
	_story_mode = story_mode and mission_idx >= 0
	if mission_idx >= 0:
		_is_mission = true
		arena = StealthScript.new()
		arena.mission_idx = mission_idx
	elif mission_idx == -2:
		_is_duel = true
		arena = DuelScript.new()
		arena.duel_map = duel_map if duel_map >= 0 else int(Settings.duel_map)
	else:
		arena = ArenaScript.new()
	arena.name = "Arena"
	arena.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(arena)
	arena.process_priority = 1
	arena.bot_eliminated.connect(_on_bot_eliminated)
	arena.bot_fired.connect(_on_bot_fired)
	if _is_mission:
		arena.mission_event.connect(_on_mission_event)
	elif _is_duel:
		arena.mission_event.connect(_on_duel_event)
	_build_hud()
	_build_pause()
	_build_cutscene()
	reset_round()
	if _is_mission and _story_mode and not _qa_mode and Settings.story_cinematics:
		_start_cutscene()


# ================================================================== Ciclo de ronda
func reset_round() -> void:
	_yaw = 0.0
	_pitch = BASE_PITCH
	_scoped = false
	_scope_amt = 0.0
	_hp = MAX_HP
	_kills = 0
	_score = 0
	_shots = 0
	_hits = 0
	_time_left = float(DuelScript.ROUND_TIME) if _is_duel else ROUND_TIME
	_ammo = MAG_SIZE
	_reloading = 0.0
	_reload_wait = 0.0
	_cooldown = 0.0
	_ended = false
	_round_active = true
	_end_pending = false
	_kick = 0.0
	_shake = 0.0
	_cross_spread = 0.0
	_hitmarker_t = -1.0
	_dragging = false
	_drag_id = -1
	_drag_moved = 0.0
	_look_id = -1
	_joy_id = -1
	_joy_vec = Vector2.ZERO
	_joy_visible = false
	_bob_phase = 0.0
	_bob_amt = 0.0
	_sprint = false
	_crouch = 0.0
	_streak = 0
	_multi_t = 0.0
	_multi_count = 0
	_regen_t = 0.0
	_clear_feed()
	if _medal:
		if _medal_tw and _medal_tw.is_valid():
			_medal_tw.kill()
		_medal.modulate.a = 0.0
	if _joy_indicator:
		_joy_indicator.active = false
		_joy_indicator.queue_redraw()
	arena.reset_round()
	if _is_duel:
		arena.bot_hit_chance = clampf(0.58 * Settings.difficulty_hit_mult(), 0.08, 0.88)
	elif not _is_mission:
		arena.bot_hit_chance = clampf(0.26 * Settings.difficulty_hit_mult(), 0.08, 0.6)
	else:
		arena.bot_hit_chance = clampf(0.24 * Settings.difficulty_hit_mult(), 0.06, 0.7)
	_mission_result = {}
	if _is_mission:
		_time_left = float(arena.mission_time)
		_yaw = float(arena.player_yaw)
		_pitch = BASE_PITCH
		if _hint:
			_hint.text = "MOVER: IZQUIERDA / WASD   ·   APUNTAR: DERECHA   ·   LOS ARBUSTOS TE OCULTAN   ·   DISPARA SOLO CON VENTAJA"
	elif _is_duel:
		_yaw = float(arena.player_yaw)
		_pitch = BASE_PITCH
		if _hint:
			_hint.text = "MOVER: IZQUIERDA / WASD   ·   APUNTAR: DERECHA   ·   EL BRILLO DELATA SU MIRA   ·   CÚBRETE Y DISPARA"
	if _scope_rect:
		_scope_rect.visible = false
		_scope_rect.modulate.a = 0.0
	if _end_root:
		_end_root.visible = false
	_restyle_round(_scope_btn, ArtScript.TEAL, 92)
	if _fire_btn:
		_fire_btn.disabled = false
	if _fire_left_btn:
		_fire_left_btn.disabled = false
	if _reload_btn:
		_reload_btn.disabled = false
		_reload_btn.text = "RECARGA"
	# HUD clásico vs HUD de misión
	if _progress_card:
		_progress_card.visible = not _is_mission
	if not _progress_caps.is_empty():
		_progress_caps[0].text = "RIVAL" if _is_duel else "BAJAS"
	if _m_card:
		_m_card.visible = _is_mission
	if _m_intel:
		_m_intel.visible = _is_mission
	if _m_prompt:
		_m_prompt.visible = false
	if _feed_box:
		_feed_box.offset_top = 122.0 if _is_mission else 88.0
		_feed_box.offset_bottom = 300.0 if _is_mission else 250.0
	_update_hud()
	if _is_mission:
		_update_mission_hud()
	_apply_cam()
	if not _qa_mode:
		_play_sfx("start", -6.0)
		if _is_mission:
			var minfo: Dictionary = arena.mission_info()
			_show_banner("%s  ·  %s" % [str(minfo.code), str(minfo.title)], ArtScript.MUSTARD)
		elif _is_duel:
			_show_banner("DUELO SNIPER  ·  PUEBLO", ArtScript.MUSTARD)
		else:
			_show_banner("¡A POR ELLOS!", ArtScript.MUSTARD)
		if not _hint_shown and _hint:
			_hint_shown = true
			var tw := create_tween()
			tw.tween_interval(7.0)
			tw.tween_property(_hint, "modulate:a", 0.0, 1.4)


func _finish(win: bool, reason: String = "", immediate: bool = false) -> void:
	if _ended:
		return
	_ended = true
	_round_active = false
	_end_win = win
	_end_reason = reason
	_scoped = false
	_dragging = false
	_drag_id = -1
	arena.bots_enabled = false
	if _fire_btn:
		_fire_btn.disabled = true
	if _fire_left_btn:
		_fire_left_btn.disabled = true
	if _reload_btn:
		_reload_btn.disabled = true
	if immediate:
		_show_end()
	else:
		_end_pending = true
		_end_delay = 0.7
		_play_sfx("end", -2.0)


func _show_end() -> void:
	_end_pending = false
	_end_again.disabled = false
	var acc: int = int(round(100.0 * float(_hits) / float(max(_shots, 1))))
	if _is_mission:
		var res: Dictionary = arena.mission_result()
		_mission_result = res
		var win: bool = bool(res.win)
		var rating: String = str(res.rating)
		if _story_mode and win and not _story_recorded:
			_story_recorded = true
			Settings.record_story(mission_idx, rating, int(res.score))
		_end_cap.text = "%s  ·  %s" % [str(res.code), str(res.title)]
		if _story_mode:
			var sminfo: Dictionary = arena.mission_info()
			var ch: Dictionary = StoryScript.chapter_of(mission_idx)
			var locd: Dictionary = StoryScript.location_of(mission_idx)
			_end_cap.text = "%s  ·  %s  ·  %s" % [str(ch.code), str(locd.name), str(res.title)]
		_end_title.add_theme_font_size_override("font_size", 56)
		_end_sub.add_theme_font_size_override("font_size", 19)
		if not _end_stat_caps.is_empty():
			_end_stat_caps[0].text = "OBJETIVO"
			_end_stat_caps[1].text = "PUNTOS"
			_end_stat_caps[2].text = "PRECISIÓN"
		if win:
			_end_title.text = rating
			var col: Color = ArtScript.TEAL_DARK
			if rating == "ASESINO SILENCIOSO":
				col = Color("9a6400")
			elif rating == "BRUTO":
				col = Color("8a4a1c")
			_end_title.add_theme_color_override("font_color", col)
			_end_sub.text = str(res.sub)
			var extras: Array = []
			if int(res.bonus_alarm) > 0:
				extras.append("SIN ALARMA +%d" % int(res.bonus_alarm))
			if int(res.bonus_clean) > 0:
				extras.append("SIN CUERPOS +%d" % int(res.bonus_clean))
			if int(res.bonus_coll) > 0:
				extras.append("SIN BAJAS +%d" % int(res.bonus_coll))
			if int(res.bonus_time) > 0:
				extras.append("TIEMPO +%d" % int(res.bonus_time))
			if not extras.is_empty():
				_end_sub.text += "\n" + "  ·  ".join(extras)
			if _end_tip:
				_end_tip.text = "ASESINO SILENCIOSO: SIN ALARMA, SIN BAJAS Y SIN CUERPOS DESCUBIERTOS"
		else:
			_end_title.text = "MISIÓN FALLIDA"
			_end_title.add_theme_color_override("font_color", ArtScript.RED)
			_end_sub.text = _end_reason if _end_reason != "" else "Vuelve a intentarlo, agente."
			if _end_tip:
				_end_tip.text = "CONSEJO: OBSERVA LA RONDA, ESPERA EL MOMENTO Y HUYE SIN ALARMA"
		_end_bajas.text = "%d / 1" % int(res.objective)
		_end_puntos.text = "%04d" % int(res.score)
		_end_precision.text = "%d%%" % acc
		if _end_next:
			_end_next.visible = win and int(res.mission_idx) < StealthScript.MISSIONS.size() - 1
		_end_again.text = "REINTENTAR" if not win else "OTRA VEZ"
		_end_again.custom_minimum_size = Vector2(210, 70)
	elif _is_duel:
		var mname: String = str(arena.map_name()) if arena.has_method("map_name") else "PUEBLO"
		_end_cap.text = "DUELO SNIPER  ·  %s" % mname
		_end_title.add_theme_font_size_override("font_size", 66)
		_end_sub.add_theme_font_size_override("font_size", 20)
		if not _end_stat_caps.is_empty():
			_end_stat_caps[0].text = "RIVAL"
			_end_stat_caps[1].text = "PUNTOS"
			_end_stat_caps[2].text = "PRECISIÓN"
		_end_title.text = "¡DUELO GANADO!" if _end_win else "DERROTA"
		_end_title.add_theme_color_override("font_color", ArtScript.TEAL_DARK if _end_win else ArtScript.RED)
		if _end_win:
			_end_sub.text = "¡Rival abatido! El campo de %s es tuyo, francotirador." % mname
		else:
			_end_sub.text = _end_reason if _end_reason != "" else "El francotirador te abatió."
		_end_bajas.text = "%d / 1" % _kills
		_end_puntos.text = "%04d" % _score
		_end_precision.text = "%d%%" % acc
		if _end_next:
			_end_next.visible = false
		_end_again.text = "REINTENTAR"
		if _end_tip:
			_end_tip.text = "CONSEJO: CÚBRETE TRAS MUROS Y CAJAS · EL BRILLO EN EL CAMPANARIO DELATA SU MIRA"
	else:
		_end_title.add_theme_font_size_override("font_size", 78)
		_end_sub.add_theme_font_size_override("font_size", 21)
		_end_title.text = "¡VICTORIA!" if _end_win else "DERROTA"
		_end_title.add_theme_color_override("font_color", ArtScript.TEAL_DARK if _end_win else ArtScript.RED)
		if _end_win:
			_end_sub.text = "¡Campo despejado! Eres el mejor francotirador de cartón."
		else:
			_end_sub.text = _end_reason if _end_reason != "" else "Vuelve a intentarlo."
		_end_bajas.text = "%d / %d" % [_kills, TARGET_KILLS]
		_end_puntos.text = "%04d" % _score
		_end_precision.text = "%d%%" % acc
		if _end_next:
			_end_next.visible = false
	_end_root.visible = true
	_end_root.modulate.a = 0.0
	_end_card.scale = Vector2(0.86, 0.86)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(_end_root, "modulate:a", 1.0, 0.16)
	tw.tween_property(_end_card, "scale", Vector2.ONE, 0.26).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if not _qa_mode:
		_play_sfx("start" if _end_win else "end", -3.0)
	if _qa_mode and _is_mission:
		print("QA mission: win=%s rating=%s score=%d objetivo=%d alarma=%s colaterales=%d cuerpos=%d" % [str(_end_win), str(_mission_result.get("rating", "")), int(_mission_result.get("score", 0)), int(_mission_result.get("objective", 0)), str(_mission_result.get("alarm", false)), int(_mission_result.get("collateral", 0)), int(_mission_result.get("bodies_found", 0))])
	if _qa_live:
		print("QA live: fin win=%s motivo=%s bajas=%d puntos=%d tiros=%d aciertos=%d vida=%d tiempo_restante=%.1f" % [str(_end_win), _end_reason, _kills, _score, _shots, _hits, _hp, _time_left])
		_qa_end_wait = 0.8


func _play_sfx(sfx_name: String, db: float = 0.0) -> void:
	if sfx_play.is_valid():
		sfx_play.call(sfx_name, db)


func _vibrate(ms: int) -> void:
	if Settings.vibration:
		Input.vibrate_handheld(ms)


func _show_banner(text: String, color: Color) -> void:
	if _banner == null:
		return
	_banner.text = text
	_banner.add_theme_color_override("font_color", color)
	_banner.modulate.a = 0.0
	_banner.scale = Vector2(0.8, 0.8)
	var tw := create_tween()
	tw.tween_property(_banner, "modulate:a", 1.0, 0.16)
	tw.parallel().tween_property(_banner, "scale", Vector2.ONE, 0.26).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(0.75)
	tw.tween_property(_banner, "modulate:a", 0.0, 0.35)


# ================================================================== Entrada
func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE or event.keycode == KEY_P:
			if _cutscene_active:
				_end_cutscene()
				return
			if _paused:
				_resume_game()
				return
			if _round_active and not _ended:
				_open_pause()
				return
	if _paused or _cutscene_active:
		return
	if not _round_active or _ended:
		return
	if event is InputEventScreenTouch:
		_touch_mode = true
		var left_zone: bool = event.position.x < _root.size.x * 0.42 and event.position.y > 74.0
		if event.pressed:
			if left_zone and _joy_id < 0:
				_joy_id = event.index
				_joy_origin = event.position
				_joy_knob = event.position
				_joy_vec = Vector2.ZERO
				_joy_visible = true
				_joy_refresh()
			elif not left_zone and _look_id < 0:
				_look_id = event.index
				_dragging = true
				_drag_moved = 0.0
				_drag_t = 0.0
		else:
			if event.index == _joy_id:
				_joy_id = -1
				_joy_vec = Vector2.ZERO
				_joy_visible = false
				_joy_refresh()
			elif event.index == _look_id:
				var tap: bool = _drag_moved < 16.0 and _drag_t < 0.34
				_dragging = false
				_look_id = -1
				if tap:
					_try_shoot()
	elif event is InputEventScreenDrag:
		if event.index == _joy_id:
			_joy_update(event.position)
		elif event.index == _look_id:
			_aim_by(event.relative)
			_drag_moved += event.relative.length()
	elif event is InputEventMouseButton:
		if _touch_mode:
			return
		if event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed and _drag_id < 0:
				_drag_id = 0
				_dragging = true
				_drag_moved = 0.0
				_drag_t = 0.0
			elif not event.pressed and _drag_id == 0:
				var tap2: bool = _drag_moved < 9.0 and _drag_t < 0.34
				_dragging = false
				_drag_id = -1
				if tap2:
					_try_shoot()
		elif event.button_index == MOUSE_BUTTON_RIGHT and event.pressed:
			_toggle_scope()
	elif event is InputEventMouseMotion:
		if _touch_mode:
			return
		if _dragging and _drag_id == 0:
			_aim_by(event.relative)
			_drag_moved += event.relative.length()
	elif event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_SPACE, KEY_ENTER:
				_try_shoot()
			KEY_Z:
				_toggle_scope()
			KEY_R:
				_start_reload()


func _joy_update(pos: Vector2) -> void:
	var d: Vector2 = pos - _joy_origin
	if d.length() > JOY_RADIUS:
		d = d.normalized() * JOY_RADIUS
	_joy_knob = _joy_origin + d
	_joy_vec = d / JOY_RADIUS
	_joy_refresh()


func _joy_refresh() -> void:
	if _joy_indicator == null:
		return
	_joy_indicator.active = _joy_visible
	_joy_indicator.origin = _joy_origin
	_joy_indicator.knob = _joy_knob
	_joy_indicator.radius = JOY_RADIUS
	_joy_indicator.queue_redraw()


func _aim_by(rel: Vector2) -> void:
	var factor: float = lerpf(1.0, float(Settings.scope_sensitivity), _scope_amt) * float(Settings.sensitivity)
	_yaw = wrapf(_yaw - rel.x * 0.105 * factor, -180.0, 180.0)
	var inv: float = 1.0 if Settings.invert_y else -1.0
	_pitch = clampf(_pitch + inv * rel.y * 0.082 * factor, PITCH_MIN, PITCH_MAX)


func _toggle_scope() -> void:
	if not _round_active or _ended:
		return
	_scoped = not _scoped
	_restyle_round(_scope_btn, ArtScript.RED if _scoped else ArtScript.TEAL, 92)
	_play_sfx("click", -8.0)


func _try_shoot() -> void:
	if not _round_active or _ended:
		return
	if _cooldown > 0.0 or _reloading > 0.0 or _reload_wait > 0.0:
		return
	if _ammo <= 0:
		_play_sfx("empty", -6.0)
		_start_reload()
		return
	_cooldown = 0.36
	_ammo -= 1
	_shots += 1
	_kick = 2.4
	_shake = maxf(_shake, 0.5)
	_cross_spread = 14.0
	_play_sfx("shot", -1.0)
	# Sin mira el disparo se dispersa (y mas aun en movimiento); con la mira es preciso.
	var spread: float = 0.0
	if not _qa_mode:
		spread = lerpf(2.1, 0.04, _scope_amt) + arena.player_moving * 1.6
	var res: Dictionary = arena.player_fire(spread)
	if bool(res.hit):
		var pts: int = int(res.points)
		_hits += 1
		_hitmarker_t = 0.0
		_hitmarker_head = bool(res.headshot)
		_play_sfx("headshot" if bool(res.headshot) else "hit", -3.0)
		if _is_mission:
			var rkind: String = str(res.get("kind", ""))
			var rname: String = str(res.get("name", "OBJETIVO"))
			_score += pts
			if rkind == "target":
				_add_feed("TÚ  ▸  %s   +%d%s" % [rname, pts, "  ★" if bool(res.headshot) else ""], bool(res.headshot))
				if rname == "LA VALIJA":
					_show_medal("VALIJA DESTRUIDA  ·  +%d" % pts, true)
				else:
					_show_medal("OBJETIVO %s  ·  +%d" % ["A LA CABEZA" if bool(res.headshot) else "ELIMINADO", pts], true)
			else:
				_add_feed("TÚ  ▸  %s   BAJA COLATERAL" % rname, false)
				_show_medal("BAJA COLATERAL  ·  LA VALORACIÓN BAJA", false)
			_update_hud()
			_update_mission_hud()
		elif _is_duel:
			_kills = 1
			_score += pts
			_on_kill_fx(pts, bool(res.headshot), str(res.get("name", "FRANCOTIRADOR RIVAL")))
			_update_hud()
			_finish(true)
		else:
			_kills += 1
			_score += pts
			_on_kill_fx(pts, bool(res.headshot), str(res.get("name", "BOT")))
			_update_hud()
			# La dificultad sube poco a poco
			arena.max_active = 2 if _kills < 2 else 3
			arena.spawn_delay = clampf(0.95 - 0.06 * float(_kills), 0.55, 1.0)
			arena.roam_time = clampf(6.2 - 0.3 * float(_kills), 4.2, 6.2)
			arena.bot_hit_chance = clampf((0.26 + 0.02 * float(_kills)) * Settings.difficulty_hit_mult(), 0.08, 0.62)
			arena.bot_first_shot = clampf(1.55 - 0.06 * float(_kills), 1.15, 1.55)
			if _kills >= TARGET_KILLS:
				_finish(true)
	else:
		_update_hud()
	if _ammo <= 0 and not _ended:
		_reload_wait = 0.26


func _on_reload_pressed() -> void:
	if _ended or _reloading > 0.0 or _reload_wait > 0.0:
		return
	if _ammo >= MAG_SIZE:
		_play_sfx("click", -10.0)
		return
	_start_reload()


func _start_reload() -> void:
	if _ended or _reloading > 0.0 or _ammo >= MAG_SIZE:
		return
	_reload_wait = 0.0
	_reloading = RELOAD_TIME
	_play_sfx("reload", -4.0)
	_update_hud()


func _on_bot_eliminated(points: int, _headshot: bool) -> void:
	# El nanos de la puntuacion se aplica en _try_shoot; aqui solo el sonido.
	pass


func _on_bot_fired(hit: bool, _origin: Vector3) -> void:
	if not _round_active or _ended:
		return
	_play_sfx("shot", -12.0)
	if not hit:
		return
	_hp -= 1
	_regen_t = 0.0
	_streak = 0
	_shake = 1.0
	_damage_flash()
	_vibrate(90)
	_play_sfx("hit", -4.0)
	_update_hud()
	if _hp <= 0:
		_finish(false, "Los guardias te abatieron." if _is_mission else ("El francotirador te abatió." if _is_duel else "Te alcanzaron demasiadas veces."))


func _on_mission_event(kind: String, text: String) -> void:
	if not _is_mission:
		return
	if _qa_mode:
		print("QA event: %s | %s" % [kind, text])
	match kind:
		"objective":
			_show_banner("¡OBJETIVO CUMPLIDO!", ArtScript.MUSTARD)
			_add_feed(text, true)
			_update_mission_hud()
		"extracted":
			_play_sfx("start", -4.0)
			_finish(true, "")
		"alarm":
			_show_banner("¡ALARMA!", ArtScript.RED)
			_add_feed(text, false)
			_update_mission_hud()
		"collateral", "body", "hide", "info":
			_add_feed(text, kind == "hide")
			_update_mission_hud()


func _on_duel_event(kind: String, text: String) -> void:
	if not _is_duel:
		return
	if _qa_mode:
		print("QA duel event: %s | %s" % [kind, text])
	match kind:
		"spotted":
			_add_feed(text, false)
			if float(arena.enemy_aim_progress()) > 0.0 or str(arena.enemy_state_kind()) == "aim":
				_show_banner("¡TE HA VISTO!", ArtScript.RED)
		"hunt":
			_show_banner("¡BAJA A BUSCARTE!", ArtScript.MUSTARD)
			_add_feed(text, false)
		"perch":
			_add_feed(text, false)
		"win":
			_add_feed(text, true)


func _damage_flash() -> void:
	if _damage_rect == null:
		return
	_damage_rect.modulate.a = 0.5
	var tw := create_tween()
	tw.tween_property(_damage_rect, "modulate:a", 0.0, 0.45)


func _on_exit_pressed() -> void:
	if _paused:
		_resume_game()
	if _cutscene_active:
		_cutscene_active = false
	_play_sfx("click", -6.0)
	emit_signal("exit_requested")


# ================================================================== Proceso
func _process(delta: float) -> void:
	if _paused:
		return
	if _cutscene_active:
		_update_cutscene(delta)
		_cooldown = 0.0
		_drag_t += delta
		return
	_t += delta
	_cooldown = maxf(0.0, _cooldown - delta)
	_kick = maxf(0.0, _kick - delta * 13.0)
	_shake = maxf(0.0, _shake - delta * 5.0)
	_cross_spread = maxf(0.0, _cross_spread - delta * 46.0)
	_drag_t += delta

	if _round_active and not _ended:
		_update_move(delta)
		_time_left = maxf(0.0, _time_left - delta)
		if _reload_wait > 0.0:
			_reload_wait -= delta
			if _reload_wait <= 0.0:
				_reload_wait = 0.0
				_start_reload()
		if _reloading > 0.0:
			_reloading -= delta
			if _reloading <= 0.0:
				_reloading = 0.0
				_ammo = MAG_SIZE
				_update_hud()
		if _is_mission:
			_time_left = float(arena.mission_time)
		_update_time_hud()
		if _is_mission:
			_update_mission_hud()
		if _time_left <= 0.0:
			_finish(false, "Se agotó el tiempo." if _is_mission else ("Se agotó el tiempo. El rival sigue en el campanario." if _is_duel else "Se acabó el tiempo."))
		# Regeneracion lenta de vida si no te han dado en un rato
		if _hp < MAX_HP:
			_regen_t += delta
			if _regen_t >= 4.2:
				_regen_t = 0.0
				_hp += 1
				_update_hud()
	if _multi_t > 0.0:
		_multi_t -= delta
		if _multi_t <= 0.0:
			_multi_count = 0
	_update_feed(delta)

	if _end_pending:
		_end_delay -= delta
		if _end_delay <= 0.0:
			_show_end()
	if _extracted_qa:
		_qa_end_delay -= delta
		if _qa_end_delay <= 0.0:
			_extracted_qa = false
			_finish(true, "")

	if _qa_live and _qa_auto and _round_active and not _ended:
		_qa_autopilot(delta)
	if _qa_live and _qa_end_wait > 0.0:
		_qa_end_wait -= delta
		if _qa_end_wait <= 0.0:
			if _qa_restarts < 1:
				_qa_restarts += 1
				print("QA live: reintentando ronda")
				_on_again_pressed()
			else:
				print("QA live: saliendo al menu")
				_qa_live = false
				_on_exit_pressed()

	# Mira telescopica
	var target_scope: float = 1.0 if _scoped and _round_active else 0.0
	_scope_amt = move_toward(_scope_amt, target_scope, delta * 6.5)
	arena.set_zoom(_scope_amt)
	arena.set_viewmodel_visible(_scope_amt < 0.4)
	if _scope_rect:
		_scope_rect.visible = _scope_amt > 0.01
		_scope_rect.modulate.a = clampf(_scope_amt * 1.15, 0.0, 1.0)
		if _scope_rect.visible:
			_scope_mat.set_shader_parameter("aspect", _root.size.x / maxf(_root.size.y, 1.0))
	if _crosshair:
		_crosshair.visible = _scope_amt < 0.5
		_crosshair.gap = 8.0 + _cross_spread + arena.player_moving * 9.0 * (1.0 - _scope_amt)
		_crosshair.queue_redraw()
	# Marcador de impacto
	if _hitmarker_t >= 0.0:
		_hitmarker_t += delta
		var a: float = clampf(1.0 - _hitmarker_t / 0.24, 0.0, 1.0)
		_hitmarker.modulate.a = a
		_hitmarker.head = _hitmarker_head
		_hitmarker.queue_redraw()
		if _hitmarker_t >= 0.24:
			_hitmarker_t = -1.0
			_hitmarker.modulate.a = 0.0
	_apply_cam()


func _update_move(delta: float) -> void:
	# WASD / flechas + joystick tactil de la mitad izquierda.
	var mv := Vector2.ZERO
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		mv.y -= 1.0
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		mv.y += 1.0
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		mv.x -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		mv.x += 1.0
	mv += _joy_vec
	if mv.length() > 1.0:
		mv = mv.normalized()
	_sprint = Input.is_key_pressed(KEY_SHIFT)
	var speed: float = RUN_SPEED if _sprint else WALK_SPEED
	var amt: float = clampf(mv.length(), 0.0, 1.0)
	if arena != null and amt > 0.03:
		var yr: float = deg_to_rad(_yaw)
		var fwd := Vector2(-sin(yr), -cos(yr))
		var right := Vector2(cos(yr), -sin(yr))
		var dir: Vector2 = right * mv.x - fwd * mv.y
		if dir.length() > 0.001:
			var next: Vector3 = arena.player_pos + Vector3(dir.x, 0.0, dir.y).normalized() * speed * minf(amt, 1.0) * delta
			arena.player_pos = arena.resolve_position(next, arena.player_radius())
			arena.player_moving = amt
		else:
			arena.player_moving = 0.0
	else:
		arena.player_moving = 0.0
	# Agacharse solo al acercarse a un obstaculo y arrimarse al muro al llegar a su borde.
	if arena != null:
		var cov: Dictionary = arena.cover_at(arena.player_pos)
		var want_crouch: float = clampf((float(cov.crouch) - 0.08) / 0.6, 0.0, 1.0)
		if _sprint and want_crouch < _crouch:
			want_crouch = _crouch
		_crouch = move_toward(_crouch, want_crouch, delta * 4.8)
		arena.player_crouch = _crouch
		arena.player_eye_height = lerpf(arena.eye_height(), arena.crouch_height(), _crouch)
		arena.set_crouch(_crouch)
		var lean: Vector2 = cov.lean
		if lean.length() > 0.001 and _crouch > 0.15:
			var shifted: Vector3 = arena.player_pos + Vector3(lean.x, 0.0, lean.y)
			arena.player_pos = arena.resolve_position(shifted, arena.player_radius())
	# Balanceo de cabeza y arma al caminar
	var target_bob: float = amt * (1.0 - 0.8 * _scope_amt)
	if target_bob > 0.02:
		_bob_phase += delta * (11.5 if _sprint else 9.2)
	_bob_amt = move_toward(_bob_amt, target_bob, delta * 5.0)
	arena.set_motion(_bob_phase, _bob_amt)


func _apply_cam() -> void:
	if arena == null or arena.cam == null:
		return
	if _cutscene_active:
		return
	var sway_scale: float = 1.0 - 0.75 * _scope_amt
	var sway_yaw: float = sin(_t * 0.7) * 0.22 * sway_scale
	var sway_pitch: float = sin(_t * 0.9 + 1.0) * 0.14 * sway_scale
	var sh_p: float = sin(_t * 57.0) * 1.5 * _shake
	var sh_y: float = sin(_t * 71.0 + 1.3) * 1.5 * _shake
	var bob_y: float = absf(sin(_bob_phase)) * 0.055 * _bob_amt * sway_scale
	arena.player_yaw = _yaw
	arena.cam.position = arena.player_pos + Vector3(0.0, arena.player_eye_height + bob_y, 0.0)
	arena.cam.rotation_degrees = Vector3(_pitch + _kick + sway_pitch + sh_p, _yaw + sway_yaw + sh_y, 0.0)
	arena.cam.force_update_transform()


# ================================================================== HUD
func _chip_style(bg: Color, radius: int = 14, pad_x: float = 14.0, pad_y: float = 6.0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = ArtScript.INK
	s.set_border_width_all(3)
	s.set_corner_radius_all(radius)
	s.shadow_color = Color(0.07, 0.04, 0.02, 0.32)
	s.shadow_size = 4
	s.shadow_offset = Vector2(0, 3)
	s.content_margin_left = pad_x
	s.content_margin_right = pad_x
	s.content_margin_top = pad_y
	s.content_margin_bottom = pad_y + 2.0
	s.anti_aliasing = true
	return s


func _card_style(bg: Color = Color("fff3dc"), bw: int = 4, radius: int = 18, pad_x: float = 16.0, pad_y: float = 10.0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = ArtScript.INK
	s.set_border_width_all(bw)
	s.set_corner_radius_all(radius)
	s.shadow_color = Color(0.07, 0.04, 0.02, 0.36)
	s.shadow_size = 7
	s.shadow_offset = Vector2(0, 5)
	s.content_margin_left = pad_x
	s.content_margin_right = pad_x
	s.content_margin_top = pad_y
	s.content_margin_bottom = pad_y + 2.0
	s.anti_aliasing = true
	return s


func _place(c: Control, al: float, at: float, ar: float, ab: float, ol: float, ot: float, or_: float, ob: float) -> void:
	c.anchor_left = al
	c.anchor_top = at
	c.anchor_right = ar
	c.anchor_bottom = ab
	c.offset_left = ol
	c.offset_top = ot
	c.offset_right = or_
	c.offset_bottom = ob


func _chip(text: String, size: int = 15, bg: Color = Color("fff3dc")) -> Label:
	var l: Label = art.label(text, size, ArtScript.INK, "ui")
	l.add_theme_font_override("font", art.spaced_font("ui", 1))
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_stylebox_override("normal", _chip_style(bg))
	return l


func _build_hud() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 7
	add_child(layer)
	_root = Control.new()
	_root.name = "GameHUD"
	art.full_rect(_root)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_root)

	# Boton de pausa (siempre visible durante la partida)
	_pause_hud_btn = Button.new()
	_pause_hud_btn.text = "II  PAUSA"
	_pause_hud_btn.focus_mode = Control.FOCUS_NONE
	_pause_hud_btn.add_theme_font_override("font", art.spaced_font("ui", 1))
	_pause_hud_btn.add_theme_font_size_override("font_size", 15)
	for slot in ["normal", "hover", "pressed"]:
		var psb: StyleBoxFlat = _chip_style(Color("fff3dc"), 14, 12.0, 6.0)
		if slot == "hover":
			psb.bg_color = Color("fffaf0")
		elif slot == "pressed":
			psb.bg_color = Color("f0dcb8")
		_pause_hud_btn.add_theme_stylebox_override(slot, psb)
	_pause_hud_btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		_pause_hud_btn.add_theme_color_override(c, ArtScript.INK)
	_pause_hud_btn.anchor_left = 1.0
	_pause_hud_btn.anchor_right = 1.0
	_pause_hud_btn.offset_left = -164.0
	_pause_hud_btn.offset_right = -24.0
	_pause_hud_btn.offset_top = 20.0
	_pause_hud_btn.offset_bottom = 58.0
	_pause_hud_btn.pressed.connect(_open_pause)
	_root.add_child(_pause_hud_btn)

	# --- Mira telescopica (fondo) ---
	_scope_mat = ShaderMaterial.new()
	_scope_mat.shader = ScopeShader
	_scope_mat.set_shader_parameter("radius", 0.44)
	_scope_rect = ColorRect.new()
	_scope_rect.color = Color(1, 1, 1, 1)
	_scope_rect.material = _scope_mat
	_scope_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	art.full_rect(_scope_rect)
	_scope_rect.visible = false
	_root.add_child(_scope_rect)
	_reticle = ScopeReticle.new()
	_reticle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	art.full_rect(_reticle)
	_scope_rect.add_child(_reticle)

	# --- Flash de dano ---
	_damage_rect = ColorRect.new()
	_damage_rect.color = Color(0.82, 0.16, 0.07, 1.0)
	_damage_rect.modulate = Color(1, 1, 1, 0.0)
	_damage_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	art.full_rect(_damage_rect)
	_root.add_child(_damage_rect)

	# --- Joystick virtual (mitad izquierda) ---
	_joy_indicator = JoystickDraw.new()
	_joy_indicator.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_joy_indicator.active = false
	art.full_rect(_joy_indicator)
	_root.add_child(_joy_indicator)

	# --- Punto de mira y marcador de impacto ---
	_crosshair = CrosshairDraw.new()
	_crosshair.ink = ArtScript.INK
	_crosshair.cream = Color("fff3dc")
	_crosshair.red = ArtScript.RED
	_crosshair.mouse_filter = Control.MOUSE_FILTER_IGNORE
	art.full_rect(_crosshair)
	_root.add_child(_crosshair)
	_hitmarker = HitMarkerDraw.new()
	_hitmarker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	art.full_rect(_hitmarker)
	_hitmarker.modulate.a = 0.0
	_root.add_child(_hitmarker)

	# --- Cartel de inicio de ronda ---
	_banner = art.label("¡A POR ELLOS!", 66, ArtScript.MUSTARD, "display", 18, ArtScript.INK, Color(0.05, 0.03, 0.01, 0.35), Vector2(0, 5))
	_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place(_banner, 0.0, 0.32, 1.0, 0.32, -320.0, -56.0, 320.0, 56.0)
	_banner.pivot_offset = Vector2(320, 56)
	_banner.modulate.a = 0.0
	_root.add_child(_banner)

	# --- SALIR ---
	_exit_btn = Button.new()
	_exit_btn.text = "‹  SALIR"
	_exit_btn.focus_mode = Control.FOCUS_NONE
	_exit_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_exit_btn.add_theme_font_override("font", art.spaced_font("ui", 1))
	_exit_btn.add_theme_font_size_override("font_size", 16)
	for slot in ["normal", "hover", "pressed"]:
		var sb: StyleBoxFlat = _chip_style(Color("fff3dc"), 14, 16.0, 9.0)
		if slot == "hover":
			sb.bg_color = Color("fffaf0")
		elif slot == "pressed":
			sb.bg_color = Color("f0dcb8")
			sb.shadow_size = 2
			sb.shadow_offset = Vector2(0, 1)
		_exit_btn.add_theme_stylebox_override(slot, sb)
	_exit_btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		_exit_btn.add_theme_color_override(c, ArtScript.INK)
	_place(_exit_btn, 0.0, 0.0, 0.0, 0.0, 26.0, 22.0, 158.0, 66.0)
	_exit_btn.pressed.connect(_on_exit_pressed)
	_root.add_child(_exit_btn)

	# --- Marcador central: bajas / tiempo / puntos ---
	_progress_card = PanelContainer.new()
	_progress_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_progress_card.add_theme_stylebox_override("panel", _card_style(Color("fff3dc"), 4, 18, 22.0, 7.0))
	_place(_progress_card, 0.5, 0.0, 0.5, 0.0, -236.0, 18.0, 236.0, 94.0)
	_root.add_child(_progress_card)
	var prow := HBoxContainer.new()
	prow.add_theme_constant_override("separation", 14)
	prow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_progress_card.add_child(prow)
	_kills_label = _stat_col(prow, "BAJAS", "0 / 6", 34, _progress_caps)
	_col_sep(prow)
	_time_label = _stat_col(prow, "TIEMPO", "01:30", 34)
	_col_sep(prow)
	_score_label = _stat_col(prow, "PUNTOS", "0000", 34)

	# --- Vidas (arriba a la derecha) ---
	_hearts_card = PanelContainer.new()
	_hearts_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hearts_card.add_theme_stylebox_override("panel", _card_style(Color("fff3dc"), 4, 18, 18.0, 6.0))
	_place(_hearts_card, 1.0, 0.0, 1.0, 0.0, -206.0, 18.0, -26.0, 74.0)
	_root.add_child(_hearts_card)
	var hrow := HBoxContainer.new()
	hrow.add_theme_constant_override("separation", 5)
	hrow.alignment = BoxContainer.ALIGNMENT_CENTER
	hrow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hearts_card.add_child(hrow)
	var vcap: Label = art.label("VIDAS", 13, Color(ArtScript.INK.r, ArtScript.INK.g, ArtScript.INK.b, 0.75), "ui")
	vcap.add_theme_font_override("font", art.spaced_font("ui", 2))
	vcap.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hrow.add_child(vcap)
	for i in MAX_HP:
		var h := HeartIcon.new()
		h.custom_minimum_size = Vector2(30, 28)
		h.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hrow.add_child(h)
		_hearts.append(h)

	# --- Botones de accion (abajo a la derecha) ---
	_fire_btn = art.round_button("DISPARAR", ArtScript.RED, 132, 21, Color("fff3dc"))
	_fire_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_place(_fire_btn, 1.0, 1.0, 1.0, 1.0, -166.0, -160.0, -34.0, -28.0)
	_fire_btn.pressed.connect(_try_shoot)
	_root.add_child(_fire_btn)

	_fire_left_btn = art.round_button("DISPARAR", ArtScript.RED, 132, 21, Color("fff3dc"))
	_fire_left_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_place(_fire_left_btn, 0.0, 1.0, 0.0, 1.0, 34.0, -160.0, 166.0, -28.0)
	_fire_left_btn.pressed.connect(_try_shoot)
	_root.add_child(_fire_left_btn)

	_scope_btn = art.round_button("MIRA", ArtScript.TEAL, 92, 20, Color("fff3dc"))
	_scope_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_place(_scope_btn, 1.0, 1.0, 1.0, 1.0, -280.0, -140.0, -188.0, -48.0)
	_scope_btn.pressed.connect(_toggle_scope)
	_root.add_child(_scope_btn)

	_reload_btn = art.round_button("RECARGA", ArtScript.MUSTARD, 92, 16, Color("fff3dc"))
	_reload_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_place(_reload_btn, 1.0, 1.0, 1.0, 1.0, -386.0, -144.0, -294.0, -52.0)
	_reload_btn.pressed.connect(_on_reload_pressed)
	_root.add_child(_reload_btn)

	_ammo_chip = PanelContainer.new()
	_ammo_chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ammo_chip.add_theme_stylebox_override("panel", _card_style(Color("fff3dc"), 3, 14, 14.0, 5.0))
	_place(_ammo_chip, 1.0, 1.0, 1.0, 1.0, -248.0, -238.0, -34.0, -176.0)
	_root.add_child(_ammo_chip)
	var acol := VBoxContainer.new()
	acol.add_theme_constant_override("separation", -7)
	acol.alignment = BoxContainer.ALIGNMENT_CENTER
	acol.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ammo_chip.add_child(acol)
	_ammo_caption = art.label("SNIPER DE CARTÓN", 11, Color(ArtScript.INK.r, ArtScript.INK.g, ArtScript.INK.b, 0.72), "ui")
	_ammo_caption.add_theme_font_override("font", art.spaced_font("ui", 2))
	_ammo_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	acol.add_child(_ammo_caption)
	_ammo_label = art.label("5 / 5", 32, ArtScript.INK, "display")
	_ammo_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	acol.add_child(_ammo_label)

	# --- Ayuda abajo a la izquierda ---
	_hint = art.label("IZQUIERDA: MOVER  ·  DERECHA: APUNTAR  ·  JUNTO A COBERTURAS TE AGACHAS SOLO", 13, Color("fff3dc"), "ui", 8, ArtScript.INK, Color(0, 0, 0, 0.25), Vector2(0, 2))
	_hint.add_theme_font_override("font", art.spaced_font("ui", 1))
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place(_hint, 0.0, 1.0, 0.0, 1.0, 178.0, -50.0, 1120.0, -16.0)
	_root.add_child(_hint)

	# --- Feed de bajas (estilo Call of Duty) ---
	_feed_box = VBoxContainer.new()
	_feed_box.alignment = BoxContainer.ALIGNMENT_BEGIN
	_feed_box.add_theme_constant_override("separation", 5)
	_feed_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place(_feed_box, 1.0, 0.0, 1.0, 0.0, -440.0, 88.0, -26.0, 250.0)
	_root.add_child(_feed_box)

	# --- Medalla de baja (bajo la mira) ---
	_medal = art.label("", 30, Color("fff3dc"), "display", 12, ArtScript.INK, Color(0.04, 0.02, 0.01, 0.6), Vector2(0, 3))
	_medal.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_medal.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_medal.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place(_medal, 0.5, 0.5, 0.5, 0.5, -340.0, 66.0, 340.0, 118.0)
	_medal.pivot_offset = Vector2(340, 26)
	_medal.modulate.a = 0.0
	_root.add_child(_medal)

	_build_mission_hud()
	_build_end_panel()


func _build_mission_hud() -> void:
	# Tarjeta central de misión: expediente, objetivo, reloj, estado y detección.
	_m_card = PanelContainer.new()
	_m_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_m_card.add_theme_stylebox_override("panel", _card_style(Color("fff3dc"), 4, 18, 20.0, 8.0))
	_place(_m_card, 0.5, 0.0, 0.5, 0.0, -305.0, 12.0, 305.0, 112.0)
	_m_card.visible = false
	_root.add_child(_m_card)
	var mcol := VBoxContainer.new()
	mcol.add_theme_constant_override("separation", 2)
	mcol.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_m_card.add_child(mcol)
	var mrow1 := HBoxContainer.new()
	mrow1.add_theme_constant_override("separation", 8)
	mrow1.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mcol.add_child(mrow1)
	_m_code = art.label("EXPEDIENTE 01 · EL BARÓN", 14, Color(ArtScript.INK.r, ArtScript.INK.g, ArtScript.INK.b, 0.78), "ui")
	_m_code.add_theme_font_override("font", art.spaced_font("ui", 2))
	_m_code.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_m_code.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	mrow1.add_child(_m_code)
	_m_state = art.label("EN CALMA", 14, ArtScript.INK, "ui")
	_m_state.add_theme_font_override("font", art.spaced_font("ui", 1))
	_m_state.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_m_state.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_m_state.add_theme_stylebox_override("normal", _chip_style(Color("fff3dc"), 10, 10.0, 2.0))
	mrow1.add_child(_m_state)
	var mrow2 := HBoxContainer.new()
	mrow2.add_theme_constant_override("separation", 10)
	mrow2.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mcol.add_child(mrow2)
	_m_objective = art.label("ELIMINA AL OBJETIVO", 24, ArtScript.INK, "display")
	_m_objective.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_m_objective.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	mrow2.add_child(_m_objective)
	_m_timer = art.label("06:00", 26, ArtScript.INK, "display")
	_m_timer.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	mrow2.add_child(_m_timer)
	_m_susp = SuspicionBar.new()
	_m_susp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_m_susp.custom_minimum_size = Vector2(0, 16)
	_m_susp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mcol.add_child(_m_susp)

	# Informe de inteligencia (izquierda)
	_m_intel = PanelContainer.new()
	_m_intel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_m_intel.add_theme_stylebox_override("panel", _card_style(Color("fff3dc"), 3, 14, 12.0, 7.0))
	_place(_m_intel, 0.0, 0.0, 0.0, 0.0, 26.0, 78.0, 332.0, 190.0)
	_m_intel.visible = false
	_root.add_child(_m_intel)
	var icol := VBoxContainer.new()
	icol.add_theme_constant_override("separation", 3)
	icol.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_m_intel.add_child(icol)
	var icap: Label = art.label("INFORME DEL OBJETIVO", 12, Color(ArtScript.INK.r, ArtScript.INK.g, ArtScript.INK.b, 0.72), "ui")
	icap.add_theme_font_override("font", art.spaced_font("ui", 2))
	icol.add_child(icap)
	_m_intel_body = art.label("", 14, ArtScript.INK_SOFT, "ui")
	_m_intel_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_m_intel_body.custom_minimum_size = Vector2(270, 0)
	icol.add_child(_m_intel_body)

	# Aviso dinámico inferior (OCULTO / ESCAPA / ALARMA)
	_m_prompt = art.label("", 28, Color("fff3dc"), "display", 16, ArtScript.INK, Color(0.05, 0.03, 0.01, 0.35), Vector2(0, 4))
	_m_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_m_prompt.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_m_prompt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place(_m_prompt, 0.5, 0.82, 0.5, 0.82, -440.0, -30.0, 440.0, 30.0)
	_m_prompt.visible = false
	_root.add_child(_m_prompt)


func _update_mission_hud() -> void:
	if not _is_mission or _m_card == null or arena == null:
		return
	if not _m_card.visible:
		_m_card.visible = true
		if _m_intel:
			_m_intel.visible = true
	var info: Dictionary = arena.mission_info()
	_m_code.text = "%s  ·  %s" % [str(info.code), str(info.title)]
	_m_objective.text = str(arena.objective_text())
	var sec: int = int(ceil(float(arena.mission_time)))
	_m_timer.text = "%02d:%02d" % [sec / 60, sec % 60]
	_m_timer.add_theme_color_override("font_color", ArtScript.RED if sec <= 30 else ArtScript.INK)
	var st: String = str(arena.guard_state_text())
	_m_state.text = st
	var sbg: Color = Color("fff3dc")
	if st == "OCULTO":
		sbg = Color("bfe8c2")
	elif st == "ALERTA":
		sbg = Color("f4a28f")
	elif st == "SOSPECHA":
		sbg = Color("ffe08a")
	_m_state.add_theme_stylebox_override("normal", _chip_style(sbg, 10, 10.0, 2.0))
	_m_susp.value = float(arena.best_suspicion())
	_m_susp.hidden_flag = bool(arena.hidden)
	_m_susp.alarm = bool(arena.alarm)
	_m_susp.queue_redraw()
	if _m_intel_body:
		_m_intel_body.text = str(info.intel)
	var prompt := ""
	var pcol: Color = Color("fff3dc")
	if bool(arena.hidden):
		prompt = "OCULTO · LOS GUARDIAS NO TE VEN"
		pcol = Color("b9f5c4")
	elif bool(arena.target_done) and bool(arena.near_extract):
		prompt = "EXTRACCIÓN EN CURSO"
		pcol = Color("b9f5c4")
	elif bool(arena.target_done):
		prompt = "OBJETIVO CUMPLIDO · ESCAPA A LA FURGONETA DEL OESTE"
		pcol = Color("ffd257")
	elif bool(arena.alarm):
		prompt = "¡ALARMA! " + str(arena.alarm_text)
		pcol = Color("ff9a86")
	elif float(arena.best_suspicion()) > 0.35:
		prompt = "TE ESTÁN MIRANDO · ROMPE LA LÍNEA DE VISIÓN"
		pcol = Color("ffd257")
	if prompt == "":
		if _m_prompt:
			_m_prompt.visible = false
	else:
		if _m_prompt:
			_m_prompt.visible = true
			_m_prompt.text = prompt
			_m_prompt.add_theme_color_override("font_color", pcol)


func _stat_col(parent: HBoxContainer, caption: String, value: String, size: int, caps_out: Array = []) -> Label:
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", -4)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(col)
	var cap: Label = art.label(caption, 13, Color(ArtScript.INK.r, ArtScript.INK.g, ArtScript.INK.b, 0.72), "ui")
	cap.add_theme_font_override("font", art.spaced_font("ui", 2))
	cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(cap)
	caps_out.append(cap)
	var val: Label = art.label(value, size, ArtScript.INK, "display")
	val.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(val)
	return val


func _col_sep(parent: HBoxContainer) -> void:
	var line := ColorRect.new()
	line.color = Color(ArtScript.INK.r, ArtScript.INK.g, ArtScript.INK.b, 0.22)
	line.custom_minimum_size = Vector2(2, 46)
	line.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(line)


func _restyle_round(btn: Button, bg: Color, diameter: int) -> void:
	if btn == null:
		return
	btn.add_theme_font_override("font", art.font("display"))
	btn.add_theme_font_size_override("font_size", 22 if diameter > 100 else 20)
	for slot in ["normal", "hover", "pressed", "disabled"]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = bg
		sb.border_color = ArtScript.INK
		sb.set_border_width_all(5)
		sb.set_corner_radius_all(diameter / 2)
		sb.anti_aliasing = true
		sb.shadow_color = Color(0.07, 0.04, 0.02, 0.34)
		if slot == "hover":
			sb.bg_color = bg.lightened(0.08)
			sb.shadow_size = 8
			sb.shadow_offset = Vector2(0, 6)
		elif slot == "pressed":
			sb.bg_color = bg.darkened(0.16)
			sb.shadow_size = 2
			sb.shadow_offset = Vector2(0, 2)
		elif slot == "disabled":
			sb.bg_color = Color("9a8876")
			sb.shadow_size = 2
			sb.shadow_offset = Vector2(0, 2)
		else:
			sb.shadow_size = 8
			sb.shadow_offset = Vector2(0, 6)
		sb.content_margin_left = 4.0
		sb.content_margin_right = 4.0
		sb.content_margin_top = 4.0
		sb.content_margin_bottom = 8.0
		btn.add_theme_stylebox_override(slot, sb)


func _build_end_panel() -> void:
	_end_root = Control.new()
	_end_root.name = "EndPanel"
	art.full_rect(_end_root)
	_end_root.visible = false
	_root.add_child(_end_root)

	var dim := ColorRect.new()
	dim.color = Color(0.1, 0.06, 0.03, 0.58)
	art.full_rect(dim)
	_end_root.add_child(dim)

	_end_card = PanelContainer.new()
	_end_card.add_theme_stylebox_override("panel", _card_style(Color("fff3dc"), 5, 28, 34.0, 24.0))
	_place(_end_card, 0.5, 0.5, 0.5, 0.5, -345.0, -226.0, 345.0, 226.0)
	_end_card.pivot_offset = Vector2(345, 226)
	_end_root.add_child(_end_card)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	_end_card.add_child(col)

	_end_cap = art.label("1 JUGADOR  ·  CAMPO DE TIRO", 15, Color(ArtScript.INK.r, ArtScript.INK.g, ArtScript.INK.b, 0.72), "ui")
	_end_cap.add_theme_font_override("font", art.spaced_font("ui", 2))
	_end_cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(_end_cap)

	_end_title = art.label("¡VICTORIA!", 78, ArtScript.TEAL_DARK, "display", 14, ArtScript.INK, Color(0.05, 0.03, 0.01, 0.28), Vector2(0, 4))
	_end_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(_end_title)

	_end_sub = art.label("", 21, ArtScript.INK_SOFT, "ui")
	_end_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_end_sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_end_sub.custom_minimum_size = Vector2(0, 34)
	col.add_child(_end_sub)

	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 8)
	col.add_child(spacer)

	var stats_card := PanelContainer.new()
	stats_card.add_theme_stylebox_override("panel", _card_style(Color("f6e3c2"), 3, 18, 18.0, 10.0))
	stats_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(stats_card)
	var srow := HBoxContainer.new()
	srow.add_theme_constant_override("separation", 10)
	stats_card.add_child(srow)
	_end_stat_caps.clear()
	_end_bajas = _stat_col(srow, "BAJAS", "0 / 6", 40, _end_stat_caps)
	_col_sep(srow)
	_end_puntos = _stat_col(srow, "PUNTOS", "0000", 40, _end_stat_caps)
	_col_sep(srow)
	_end_precision = _stat_col(srow, "PRECISIÓN", "0%", 40, _end_stat_caps)

	var spacer2 := Control.new()
	spacer2.custom_minimum_size = Vector2(0, 8)
	col.add_child(spacer2)

	var brow := HBoxContainer.new()
	brow.alignment = BoxContainer.ALIGNMENT_CENTER
	brow.add_theme_constant_override("separation", 18)
	col.add_child(brow)
	_end_again = art.button("OTRA VEZ", ArtScript.RED, Color("fff3dc"), 34, "display", Vector2(240, 74))
	_end_again.pressed.connect(_on_again_pressed)
	brow.add_child(_end_again)
	_end_next = art.button("SIGUIENTE", ArtScript.MUSTARD, ArtScript.INK, 34, "display", Vector2(230, 74))
	_end_next.add_theme_constant_override("outline_size", 0)
	_end_next.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0))
	_end_next.visible = false
	_end_next.pressed.connect(_on_next_pressed)
	brow.add_child(_end_next)
	_end_menu = art.button("MENÚ", ArtScript.TEAL, Color("fff3dc"), 34, "display", Vector2(190, 74))
	_end_menu.pressed.connect(_on_exit_pressed)
	brow.add_child(_end_menu)

	var spacer3 := Control.new()
	spacer3.custom_minimum_size = Vector2(0, 2)
	col.add_child(spacer3)
	_end_tip = art.label("CONSEJO: APUNTA A LA CABEZA PARA +150", 13, Color(ArtScript.INK.r, ArtScript.INK.g, ArtScript.INK.b, 0.62), "ui")
	_end_tip.add_theme_font_override("font", art.spaced_font("ui", 1))
	_end_tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_end_tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(_end_tip)


func _on_again_pressed() -> void:
	_play_sfx("click", -6.0)
	reset_round()


func _on_next_pressed() -> void:
	_play_sfx("click", -6.0)
	if _is_mission:
		emit_signal("next_mission_requested", mission_idx + 1)


func _update_hud() -> void:
	if _kills_label:
		_kills_label.text = ("%d / 1" % _kills) if _is_duel else ("%d / %d" % [_kills, TARGET_KILLS])
	if _score_label:
		_score_label.text = "%04d" % _score
	if _ammo_label:
		_ammo_label.add_theme_font_override("font", art.font("display") if _reloading <= 0.0 else art.spaced_font("ui", 1))
		if _reload_btn:
			_reload_btn.text = "..." if _reloading > 0.0 else "RECARGA"
			_reload_btn.disabled = _reloading > 0.0 or _ended
		if _reloading > 0.0:
			_ammo_label.text = "RECARGANDO…"
			_ammo_label.add_theme_font_size_override("font_size", 17)
			_ammo_label.add_theme_color_override("font_color", ArtScript.RED_DARK)
			if _ammo_chip:
				_ammo_chip.add_theme_stylebox_override("panel", _card_style(Color("ffd98a"), 3, 14, 14.0, 5.0))
		else:
			_ammo_label.text = "%d / %d" % [_ammo, MAG_SIZE]
			_ammo_label.add_theme_font_size_override("font_size", 32)
			_ammo_label.add_theme_color_override("font_color", ArtScript.RED if _ammo == 0 else ArtScript.INK)
			if _ammo_chip:
				_ammo_chip.add_theme_stylebox_override("panel", _card_style(Color("fff3dc"), 3, 14, 14.0, 5.0))
	for i in _hearts.size():
		var h: HeartIcon = _hearts[i]
		h.full = i < _hp
		h.queue_redraw()


func _on_kill_fx(pts: int, head: bool, bname: String) -> void:
	_streak += 1
	if _multi_t > 0.0:
		_multi_count += 1
	else:
		_multi_count = 1
	_multi_t = 3.4
	_add_feed("TÚ  ▸  %s   +%d%s" % [bname, pts, "  ★" if head else ""], head)
	var parts: Array = []
	if _multi_count == 2:
		parts.append("DOBLE BAJA")
	elif _multi_count >= 3:
		parts.append("TRIPLE BAJA")
	parts.append("¡A LA CABEZA!" if head else "BAJA")
	parts.append("+%d" % pts)
	if _streak >= 3:
		parts.append("RACHA x%d" % _streak)
	_show_medal("  ·  ".join(parts), head)


func _show_medal(text: String, head: bool) -> void:
	if _medal == null:
		return
	_medal.text = text
	_medal.add_theme_color_override("font_color", ArtScript.MUSTARD if head else Color("fff3dc"))
	_medal.modulate.a = 0.0
	_medal.scale = Vector2(0.72, 0.72)
	if _medal_tw and _medal_tw.is_valid():
		_medal_tw.kill()
	_medal_tw = create_tween()
	_medal_tw.set_parallel(true)
	_medal_tw.tween_property(_medal, "modulate:a", 1.0, 0.12)
	_medal_tw.tween_property(_medal, "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_medal_tw.set_parallel(false)
	_medal_tw.tween_interval(0.9)
	_medal_tw.tween_property(_medal, "modulate:a", 0.0, 0.3)


func _add_feed(text: String, head: bool) -> void:
	if _feed_box == null:
		return
	var p := PanelContainer.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.size_flags_horizontal = Control.SIZE_SHRINK_END
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.10, 0.06, 0.03, 0.74)
	sb.border_color = Color(0.95, 0.85, 0.66, 0.38)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(10)
	sb.content_margin_left = 12.0
	sb.content_margin_right = 12.0
	sb.content_margin_top = 4.0
	sb.content_margin_bottom = 5.0
	p.add_theme_stylebox_override("panel", sb)
	var l: Label = art.label(text, 14, ArtScript.MUSTARD if head else Color("fff3dc"), "ui")
	l.add_theme_font_override("font", art.spaced_font("ui", 1))
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	p.add_child(l)
	_feed_box.add_child(p)
	_feed.append({"node": p, "t": 0.0})
	if _feed.size() > 4:
		var old: Dictionary = _feed.pop_front()
		var on: Node = old.node
		if is_instance_valid(on):
			on.queue_free()


func _update_feed(delta: float) -> void:
	for i in range(_feed.size() - 1, -1, -1):
		var e: Dictionary = _feed[i]
		e.t = float(e.t) + delta
		var node: Control = e.node
		if not is_instance_valid(node):
			_feed.remove_at(i)
			continue
		if float(e.t) > 3.0:
			node.modulate.a = clampf(1.0 - (float(e.t) - 3.0) / 0.4, 0.0, 1.0)
		if float(e.t) >= 3.4:
			node.queue_free()
			_feed.remove_at(i)


func _clear_feed() -> void:
	for e in _feed:
		var node: Node = e.node
		if is_instance_valid(node):
			node.queue_free()
	_feed.clear()


func _update_time_hud() -> void:
	if _time_label == null:
		return
	var sec: int = int(ceil(_time_left))
	_time_label.text = "%02d:%02d" % [sec / 60, sec % 60]
	_time_label.add_theme_color_override("font_color", ArtScript.RED if sec <= 15 else ArtScript.INK)


# ================================================================== QA
func qa_prepare(kind: String) -> void:
	_qa_mode = true
	arena.bots_enabled = false
	arena.qa_freeze = true
	_cooldown = 0.0
	_ammo = MAG_SIZE
	if _banner:
		_banner.visible = false
	if kind.begins_with("story_cut"):
		_story_mode = true
		_start_cutscene()
		if kind == "story_cut_dialogue":
			_cut_apply_shot(1)
			_cutscene_t = 0.4
			_cut_scene_update_camera()
		return
	if kind == "pause" or kind == "options":
		_open_pause()
		if kind == "options":
			_pause_show_tab(1)
		return
	if kind.begins_with("duel"):
		arena.qa_setup(kind)
		_yaw = float(arena.player_yaw)
		_pitch = BASE_PITCH
		_apply_cam()
		var dqt: Vector3 = arena.qa_aim_target
		if dqt != Vector3.INF:
			_aim_at(dqt)
		if kind == "duel_scope":
			_scoped = true
			_scope_amt = 1.0
			arena.set_zoom(1.0)
			arena.set_viewmodel_visible(false)
		if kind == "duel_live" or kind == "duel_hunt_live" or kind == "duel_hunt_path":
			arena.qa_freeze = false
			arena.bots_enabled = true
			arena.qa_debug = true
			if kind == "duel_live":
				_qa_live = true
		if kind == "duel_end":
			_kills = 1
			_score = 1500
			_shots = 3
			_hits = 1
			_time_left = 96.0
			_hp = 2
			_update_hud()
			_round_active = false
			_ended = true
			_end_win = true
			_end_reason = ""
			_show_end()
		elif kind == "duel_lose":
			_hp = 0
			_kills = 0
			_score = 0
			_shots = 2
			_hits = 0
			_time_left = 71.0
			_update_hud()
			_round_active = false
			_ended = true
			_end_win = false
			_end_reason = "El francotirador te abatió."
			_show_end()
		if kind == "duel_wall":
			var wr: Dictionary = arena.player_fire(0.0)
			print("QA WALL result=", wr, " enemy_alive=", arena.enemy_alive)
		_update_time_hud()
		return
	if kind.begins_with("stealth"):
		arena.qa_setup("stealth" if kind == "stealth_up" else kind)
		if kind == "stealth_live":
			arena.qa_freeze = false
			arena.bots_enabled = true
			arena.qa_debug = true
			arena.player_pos = Vector3(2.5, 0.0, 9.0)
			arena.player_yaw = 0.0
			_qa_live = true
		elif kind == "stealth_extract_live":
			arena.qa_freeze = false
			arena.bots_enabled = true
		_yaw = float(arena.player_yaw)
		_pitch = PITCH_MAX if kind == "stealth_up" else BASE_PITCH
		_apply_cam()
		var qt: Vector3 = arena.qa_aim_target
		if qt != Vector3.INF:
			_aim_at(qt)
		if kind == "stealth_end":
			_extracted_qa = true
			_shots = 4
			_hits = 1
			_qa_end_delay = 0.35
		if _m_card:
			_m_card.visible = true
		if _m_intel:
			_m_intel.visible = true
		if _progress_card:
			_progress_card.visible = false
		_update_mission_hud()
		return
	if kind == "livelose":
		_qa_live = true
		_qa_auto = false
		arena.qa_alert = true
		arena.qa_freeze = false
		arena.bots_enabled = true
		arena.max_active = 1
		arena.spawn_delay = 0.3
		arena.roam_time = 12.0
		arena.bot_first_shot = 0.35
		arena.bot_hit_chance = 1.0
		_update_hud()
		return
	if kind == "live":
		_qa_live = true
		_qa_auto = true
		_qa_next_shot = 0.4
		arena.qa_freeze = false
		arena.bots_enabled = true
		arena.max_active = 2
		arena.spawn_delay = 0.35
		arena.roam_time = 9.0
		arena.bot_first_shot = 0.55
		arena.bot_hit_chance = 0.5
		_update_hud()
		return
	match kind:
		"cover":
			arena.player_pos = Vector3(0.75, 0.0, -2.6)
			_yaw = 0.0
			_pitch = -6.0
			_apply_cam()
		"lookleft":
			_yaw = 90.0
			_pitch = -3.0
			_apply_cam()
		"lookright":
			_yaw = -90.0
			_pitch = -3.0
			_apply_cam()
		"lookback":
			_yaw = 180.0
			_pitch = -3.0
			_apply_cam()
		"botback":
			var bb: Dictionary = _qa_spawn(Vector3(1.0, 0.0, -2.6), 1)
			if not bb.is_empty():
				bb.yaw = float(bb.yaw) + PI
				var bnode: Node3D = bb.node
				bnode.rotation.y = float(bb.yaw)
			_yaw = 0.0
			_pitch = -2.0
			_apply_cam()
		"down":
			_pitch = PITCH_MIN
			_apply_cam()
		"up":
			_pitch = PITCH_MAX
			_apply_cam()
		"novm":
			arena.set_viewmodel_visible(false)
		"bots":
			_qa_spawn(Vector3(-3.4, 0.0, -1.2), 0)
			_qa_spawn(Vector3(1.2, 0.0, -4.4), 1)
			_qa_spawn(Vector3(5.6, 0.0, -0.6), 2)
			_yaw = 0.0
			_pitch = -2.5
			_apply_cam()
		"near":
			_qa_spawn(Vector3(-1.8, 0.0, 1.2), 2)
			_qa_spawn(Vector3(3.2, 0.0, -1.4), 0)
			_yaw = 0.0
			_pitch = -2.0
			_apply_cam()
		"scope":
			var b: Dictionary = _qa_spawn(Vector3(2.4, 0.0, -5.2), 1)
			_aim_at_bot(b, false)
			_scoped = true
			_scope_amt = 1.0
			arena.set_zoom(1.0)
			arena.set_viewmodel_visible(false)
		"hit":
			var b: Dictionary = _qa_spawn(Vector3(1.0, 0.0, -5.0), 3)
			_aim_at_bot(b, false)
		"head":
			var b: Dictionary = _qa_spawn(Vector3(0.8, 0.0, -4.6), 2)
			_aim_at_bot(b, true)
		"scopehit":
			var b: Dictionary = _qa_spawn(Vector3(2.0, 0.0, -5.4), 0)
			_aim_at_bot(b, true)
			_scoped = true
			_scope_amt = 1.0
			arena.set_zoom(1.0)
			arena.set_viewmodel_visible(false)
		"endwin":
			_kills = TARGET_KILLS
			_score = 1250
			_shots = 14
			_hits = 9
			_time_left = 41.0
			_hp = 2
			_update_hud()
			_round_active = false
			_ended = true
			_end_win = true
			_end_reason = ""
			_show_end()
		"endlose":
			_hp = 0
			_kills = 3
			_score = 650
			_shots = 11
			_hits = 5
			_time_left = 27.0
			_update_hud()
			_round_active = false
			_ended = true
			_end_win = false
			_end_reason = "Te alcanzaron demasiadas veces."
			_show_end()
	_update_time_hud()


func _qa_autopilot(delta: float) -> void:
	# Piloto automatico solo para la prueba headless: apunta y dispara.
	if _qa_next_shot > 0.0:
		_qa_next_shot -= delta
		if _qa_next_shot > 0.0:
			return
	_qa_next_shot = 0.55
	if _ammo <= 0 or _reloading > 0.0 or _reload_wait > 0.0 or _cooldown > 0.0:
		return
	var b: Dictionary = arena.active_bot()
	if b.is_empty():
		return
	_aim_at_bot(b, false)
	_try_shoot()


func _qa_spawn(pos: Vector3, variant: int) -> Dictionary:
	return arena.spawn_bot(pos, variant, true)


func _aim_at_bot(b: Dictionary, head: bool) -> void:
	if b.is_empty():
		return
	var node: Node3D = b.node
	var target: Node3D = b.target
	var s: float = arena.bot_scale()
	var y: float = node.position.y + target.position.y + (1.67 if head else 1.13) * s
	_aim_at(Vector3(node.position.x, y, node.position.z))


func _aim_at(target: Vector3) -> void:
	var eye: Vector3 = arena.player_pos + Vector3(0.0, arena.player_eye_height, 0.0)
	var d: Vector3 = target - eye
	_yaw = rad_to_deg(atan2(-d.x, -d.z))
	_pitch = clampf(rad_to_deg(atan2(d.y, sqrt(d.x * d.x + d.z * d.z))), PITCH_MIN, PITCH_MAX)
	_apply_cam()


func qa_fire() -> void:
	if _ended:
		return
	_cooldown = 0.0
	_try_shoot()


# ================================================================== CONTROLES DIBUJADOS
class JoystickDraw extends Control:
	var active := false
	var origin := Vector2.ZERO
	var knob := Vector2.ZERO
	var radius := 62.0

	func _draw() -> void:
		if not active:
			return
		var ink := Color("2a180e")
		var cream := Color("fff3dc")
		draw_circle(origin, radius * 1.16, Color(ink.r, ink.g, ink.b, 0.30))
		draw_arc(origin, radius * 1.16, 0.0, TAU, 48, Color(cream.r, cream.g, cream.b, 0.55), 3.5, true)
		draw_circle(origin, radius * 0.42, Color(cream.r, cream.g, cream.b, 0.35))
		draw_circle(knob, radius * 0.56, ink)
		draw_circle(knob, radius * 0.44, cream)
		draw_circle(knob, radius * 0.18, Color("d54a2c"))


class CrosshairDraw extends Control:
	var ink: Color
	var cream: Color
	var red: Color
	var gap := 8.0

	func _draw() -> void:
		var c := size * 0.5
		for d in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]:
			var a: Vector2 = c + d * gap
			var b: Vector2 = c + d * (gap + 11.0)
			draw_line(a, b, ink, 6.0, true)
			draw_line(a, b, cream, 2.6, true)
		draw_circle(c, 5.2, ink)
		draw_circle(c, 2.6, red)


class HitMarkerDraw extends Control:
	var head := false

	func _draw() -> void:
		var c := size * 0.5
		var col: Color = Color("ffd257") if head else Color("fff3dc")
		var ink := Color("2a180e")
		for d in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
			var a: Vector2 = c + d * 15.0
			var b: Vector2 = c + d * 31.0
			draw_line(a, b, ink, 9.0, true)
			draw_line(a, b, col, 4.5, true)


class ScopeReticle extends Control:
	func _draw() -> void:
		if size.y <= 0.0:
			return
		var c := size * 0.5
		var r: float = size.y * 0.44
		var ink := Color(0.055, 0.036, 0.024)
		var soft := Color(0.08, 0.05, 0.03, 0.95)
		# Anillo exterior grueso y aro interior
		draw_arc(c, r + 2.0, 0.0, TAU, 128, ink, 26.0, true)
		draw_arc(c, r - 13.0, 0.0, TAU, 128, Color(0.95, 0.88, 0.76, 0.65), 3.0, true)
		# Cruz fina
		draw_line(c + Vector2(-r, 0), c + Vector2(r, 0), soft, 3.0, true)
		draw_line(c + Vector2(0, -r), c + Vector2(0, r), soft, 3.0, true)
		# Postes gruesos en los extremos
		for d in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]:
			draw_line(c + d * (r * 0.62), c + d * (r - 6.0), soft, 12.0, true)
		# Marcas de telemetria
		for i in range(1, 5):
			var off: float = r * 0.115 * float(i)
			var ln: float = 8.0 if i % 2 == 1 else 13.0
			for sgn in [-1.0, 1.0]:
				draw_line(c + Vector2(-ln, off * sgn), c + Vector2(ln, off * sgn), soft, 2.6, true)
				draw_line(c + Vector2(off * sgn, -ln), c + Vector2(off * sgn, ln), soft, 2.6, true)
		# Punto central
		draw_circle(c, 6.0, ink)
		draw_circle(c, 3.2, Color("e04b2c"))


class HeartIcon extends Control:
	var full := true

	func _draw() -> void:
		var w := size.x
		var h := size.y
		var c := Vector2(w * 0.5, h * 0.40)
		var r := w * 0.255
		var col: Color = Color("d54a2c") if full else Color("c9b79c")
		var ink := Color("2a180e")
		for pass_i in 2:
			var grow: float = 1.16 if pass_i == 0 else 1.0
			var pc: Color = ink if pass_i == 0 else col
			draw_circle(Vector2(c.x - r * 0.95 * grow, c.y - r * 0.12), r * 1.0 * grow, pc)
			draw_circle(Vector2(c.x + r * 0.95 * grow, c.y - r * 0.12), r * 1.0 * grow, pc)
			draw_colored_polygon(PackedVector2Array([
				Vector2(c.x - r * 1.88 * grow, c.y + r * 0.22),
				Vector2(c.x + r * 1.88 * grow, c.y + r * 0.22),
				Vector2(c.x, h * 0.94),
			]), pc)
		if full:
			draw_circle(Vector2(c.x - r * 1.1, c.y - r * 0.4), r * 0.28, Color(1, 1, 1, 0.42))


class SuspicionBar extends Control:
	var value := 0.0
	var hidden_flag := false
	var alarm := false
	var _t := 0.0

	func _process(delta: float) -> void:
		_t += delta
		if visible:
			queue_redraw()

	func _draw() -> void:
		var w := size.x
		var h := size.y
		var r := h * 0.5
		var ink := Color("2a180e")
		# Fondo
		var bg := Color("fff3dc")
		if hidden_flag:
			bg = Color("bfe8c2")
		draw_style_box_simple(Rect2(0, 0, w, h), bg, ink, 2.5, r)
		# Relleno
		var v: float = clampf(value, 0.0, 1.0)
		if v > 0.01:
			var col := Color("e0a83a")
			if alarm:
				col = Color("d54a2c").lerp(Color("ff7a5c"), 0.5 + 0.5 * sin(_t * 9.0))
			elif v > 0.75:
				col = Color("d54a2c")
			elif v > 0.4:
				col = Color("e08a2c")
			var fw: float = maxf(h - 5.0, (w - 5.0) * v)
			draw_style_box_simple(Rect2(2.5, 2.5, fw, h - 5.0), col, Color(0, 0, 0, 0), 0.0, maxf(r - 2.5, 1.0))

	func draw_style_box_simple(rect: Rect2, fill: Color, border: Color, bw: float, rad: float) -> void:
		var sb := StyleBoxFlat.new()
		sb.bg_color = fill
		sb.corner_radius_top_left = int(rad)
		sb.corner_radius_top_right = int(rad)
		sb.corner_radius_bottom_left = int(rad)
		sb.corner_radius_bottom_right = int(rad)
		if bw > 0.0:
			sb.border_color = border
			sb.set_border_width_all(int(ceil(bw)))
		draw_style_box(sb, rect)



# ================================================================== PAUSA Y OPCIONES
func _build_pause() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 9
	layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(layer)
	_pause_root = Control.new()
	_pause_root.name = "PauseOverlay"
	art.full_rect(_pause_root)
	_pause_root.visible = false
	layer.add_child(_pause_root)
	var dim := ColorRect.new()
	dim.color = Color(0.08, 0.05, 0.02, 0.72)
	art.full_rect(dim)
	_pause_root.add_child(dim)

	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", _card_style(Color("fff3dc"), 5, 28, 28.0, 18.0))
	_place(panel, 0.5, 0.5, 0.5, 0.5, -470.0, -305.0, 470.0, 305.0)
	_pause_root.add_child(panel)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	panel.add_child(col)

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 14)
	col.add_child(head)
	_pause_title = art.label("PAUSA", 46, ArtScript.INK, "display")
	_pause_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	head.add_child(_pause_title)
	var t1: Button = art.button("PAUSA", ArtScript.RED, Color("fff3dc"), 22, "display", Vector2(150, 46))
	t1.pressed.connect(_pause_show_tab.bind(0))
	head.add_child(t1)
	_pause_tab_btns.append(t1)
	var t2: Button = art.button("OPCIONES", ArtScript.TEAL, Color("fff3dc"), 22, "display", Vector2(180, 46))
	t2.pressed.connect(_pause_show_tab.bind(1))
	head.add_child(t2)
	_pause_tab_btns.append(t2)
	var hsp := Control.new()
	hsp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(hsp)
	_pause_agent = art.label("AGENTE  ·  KRAFT", 15, ArtScript.INK, "ui")
	_pause_agent.add_theme_font_override("font", art.spaced_font("ui", 1))
	_pause_agent.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_pause_agent.add_theme_stylebox_override("normal", _chip_style(Color("f0dcb8"), 10, 12.0, 4.0))
	head.add_child(_pause_agent)

	var rule := ColorRect.new()
	rule.color = Color(ArtScript.INK.r, ArtScript.INK.g, ArtScript.INK.b, 0.22)
	rule.custom_minimum_size = Vector2(0, 3)
	col.add_child(rule)

	var box := VBoxContainer.new()
	box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 8)
	col.add_child(box)

	# Pestana PAUSA
	_pause_main_box = VBoxContainer.new()
	_pause_main_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_pause_main_box.add_theme_constant_override("separation", 12)
	box.add_child(_pause_main_box)
	_pause_info = art.label("", 18, ArtScript.INK_SOFT, "ui")
	_pause_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_pause_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_pause_main_box.add_child(_pause_info)
	var pc := PanelContainer.new()
	pc.add_theme_stylebox_override("panel", _card_style(Color("f7e6c6"), 3, 16, 16.0, 12.0))
	pc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_pause_main_box.add_child(pc)
	var pcc := VBoxContainer.new()
	pcc.alignment = BoxContainer.ALIGNMENT_CENTER
	pcc.add_theme_constant_override("separation", 10)
	pc.add_child(pcc)
	var ctitle: Label = art.label("CONTROLES", 15, ArtScript.INK_SOFT, "ui")
	ctitle.add_theme_font_override("font", art.spaced_font("ui", 1))
	ctitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pcc.add_child(ctitle)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 28)
	grid.add_theme_constant_override("v_separation", 4)
	grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	pcc.add_child(grid)
	var crows: Array = [
		["MOVER", "WASD  ·  JOYSTICK"],
		["APUNTAR", "RATÓN  ·  ARRASTRAR"],
		["DISPARAR", "ESPACIO  ·  BOTÓN"],
		["MIRA", "Z  ·  BOTÓN MIRA"],
		["RECARGAR", "R  ·  BOTÓN RECARGA"],
		["PAUSA", "ESC  ·  P  ·  BOTÓN II"],
	]
	for cr in crows:
		var cl: Label = art.label(str(cr[0]), 14, ArtScript.INK, "ui")
		cl.add_theme_font_override("font", art.spaced_font("ui", 1))
		grid.add_child(cl)
		var cv: Label = art.label(str(cr[1]), 14, ArtScript.INK_SOFT, "ui")
		grid.add_child(cv)
	var btn_row := HBoxContainer.new()
	btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	btn_row.add_theme_constant_override("separation", 16)
	_pause_main_box.add_child(btn_row)
	var b_res: Button = art.button("REANUDAR", ArtScript.TEAL, Color("fff3dc"), 32, "display", Vector2(260, 68))
	b_res.pressed.connect(_resume_game)
	btn_row.add_child(b_res)
	var b_rst: Button = art.button("REINICIAR", ArtScript.MUSTARD, ArtScript.INK, 32, "display", Vector2(240, 68))
	b_rst.add_theme_constant_override("outline_size", 0)
	b_rst.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0))
	b_rst.pressed.connect(_pause_restart)
	btn_row.add_child(b_rst)
	var b_out: Button = art.button("SALIR AL MENÚ", ArtScript.RED, Color("fff3dc"), 30, "display", Vector2(280, 68))
	b_out.pressed.connect(_pause_menu)
	btn_row.add_child(b_out)
	var tip: Label = art.label("CONSEJO: AJUSTA SENSIBILIDAD Y VOLUMEN EN LA PESTAÑA OPCIONES", 13, Color(ArtScript.INK.r, ArtScript.INK.g, ArtScript.INK.b, 0.62), "ui")
	tip.add_theme_font_override("font", art.spaced_font("ui", 1))
	tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_pause_main_box.add_child(tip)

	# Pestana OPCIONES
	_pause_opt_box = HBoxContainer.new()
	_pause_opt_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_pause_opt_box.add_theme_constant_override("separation", 26)
	_pause_opt_box.visible = false
	box.add_child(_pause_opt_box)
	var col_l := VBoxContainer.new()
	col_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col_l.add_theme_constant_override("separation", 8)
	_pause_opt_box.add_child(col_l)
	var col_r := VBoxContainer.new()
	col_r.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col_r.add_theme_constant_override("separation", 8)
	_pause_opt_box.add_child(col_r)
	var cap_l: Label = _opt_caption("CONTROLES Y AUDIO")
	col_l.add_child(cap_l)
	_opt_slider(col_l, "sensitivity", "SENSIBILIDAD", 0.3, 2.5, 0.05, "%.2f")
	_opt_slider(col_l, "scope_sensitivity", "SENSIB. DE MIRA", 0.2, 1.5, 0.05, "%.2f")
	_opt_slider(col_l, "fov", "CAMPO DE VISIÓN", 60.0, 90.0, 1.0, "%.0f°")
	_opt_slider(col_l, "volume_master", "VOLUMEN GENERAL", 0.0, 100.0, 1.0, "%.0f")
	_opt_slider(col_l, "volume_music", "MÚSICA", 0.0, 100.0, 1.0, "%.0f")
	_opt_slider(col_l, "volume_sfx", "EFECTOS", 0.0, 100.0, 1.0, "%.0f")
	var cap_r: Label = _opt_caption("JUEGO")
	col_r.add_child(cap_r)
	_opt_toggle(col_r, "invert_y", "INVERTIR EJE Y")
	_opt_toggle(col_r, "vibration", "VIBRACIÓN")
	_opt_toggle(col_r, "laser_hint", "AVISO LÁSER (DUELO)")
	_opt_toggle(col_r, "story_cinematics", "CINEMÁTICAS (HISTORIA)")
	_opt_cycle(col_r, "difficulty", "DIFICULTAD")
	_opt_cycle(col_r, "character", "PERSONAJE")

	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 14)
	col.add_child(foot)
	var back: Button = art.button("VOLVER", ArtScript.TEAL, Color("fff3dc"), 26, "display", Vector2(200, 54))
	back.pressed.connect(_resume_game)
	foot.add_child(back)
	var foot_tip: Label = art.label("LOS CAMBIOS SE GUARDAN AUTOMÁTICAMENTE", 13, Color(ArtScript.INK.r, ArtScript.INK.g, ArtScript.INK.b, 0.62), "ui")
	foot_tip.add_theme_font_override("font", art.spaced_font("ui", 1))
	foot_tip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot_tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	foot_tip.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	foot.add_child(foot_tip)


func _opt_caption(text: String) -> Label:
	var l: Label = art.label(text, 14, Color("fff3dc"), "ui")
	l.add_theme_font_override("font", art.spaced_font("ui", 2))
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_stylebox_override("normal", _chip_style(ArtScript.INK, 8, 8.0, 4.0))
	return l


func _opt_slider(parent: Control, key: String, text: String, mn: float, mx: float, step: float, fmt: String) -> void:
	var row := HBoxContainer.new()
	row.custom_minimum_size = Vector2(0, 46)
	row.add_theme_constant_override("separation", 10)
	parent.add_child(row)
	var l: Label = art.label(text, 15, ArtScript.INK, "ui")
	l.custom_minimum_size = Vector2(190, 0)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(l)
	var sl := HSlider.new()
	sl.min_value = mn
	sl.max_value = mx
	sl.step = step
	sl.value = float(Settings.get_val(key))
	sl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	sl.custom_minimum_size = Vector2(150, 34)
	sl.add_theme_stylebox_override("slider", _chip_style(Color("e3cda8"), 6, 0.0, 5.0))
	var fill_sb := _chip_style(ArtScript.RED, 6, 0.0, 5.0)
	sl.add_theme_stylebox_override("grabber_area", fill_sb)
	sl.add_theme_stylebox_override("grabber_area_highlight", fill_sb)
	row.add_child(sl)
	var vl: Label = art.label(fmt % sl.value, 16, ArtScript.INK, "ui")
	vl.custom_minimum_size = Vector2(78, 0)
	vl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	vl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(vl)
	_opt_sliders[key] = sl
	_opt_values[key] = {"label": vl, "fmt": fmt}
	sl.value_changed.connect(func(v: float) -> void:
		Settings.set_val(key, v)
		vl.text = fmt % v
		Settings.commit()
	)


func _opt_toggle(parent: Control, key: String, text: String) -> void:
	var row := HBoxContainer.new()
	row.custom_minimum_size = Vector2(0, 46)
	row.add_theme_constant_override("separation", 10)
	parent.add_child(row)
	var l: Label = art.label(text, 15, ArtScript.INK, "ui")
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(l)
	var b: Button = art.button("SÍ" if bool(Settings.get_val(key)) else "NO", ArtScript.TEAL if bool(Settings.get_val(key)) else Color("9a8a76"), Color("fff3dc"), 20, "display", Vector2(120, 42))
	b.pressed.connect(func() -> void:
		var nv: bool = not bool(Settings.get_val(key))
		Settings.set_val(key, nv)
		b.text = "SÍ" if nv else "NO"
		_style_toggle_btn(b, nv)
		Settings.commit()
		_play_sfx("click", -8.0)
	)
	row.add_child(b)
	_opt_buttons[key] = b


func _style_toggle_btn(b: Button, on: bool) -> void:
	for slot in ["normal", "hover", "pressed"]:
		var sb = b.get_theme_stylebox(slot, "Button")
		if sb is StyleBoxFlat:
			(sb as StyleBoxFlat).bg_color = ArtScript.TEAL if on else Color("9a8a76")


func _opt_cycle(parent: Control, kind: String, text: String) -> void:
	var row := HBoxContainer.new()
	row.custom_minimum_size = Vector2(0, 46)
	row.add_theme_constant_override("separation", 10)
	parent.add_child(row)
	var l: Label = art.label(text, 15, ArtScript.INK, "ui")
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(l)
	var prev: Button = art.button("‹", ArtScript.MUSTARD, ArtScript.INK, 24, "display", Vector2(42, 42))
	prev.add_theme_constant_override("outline_size", 0)
	prev.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0))
	row.add_child(prev)
	var val: Label = art.label(_cycle_text(kind), 18, ArtScript.INK, "display")
	val.custom_minimum_size = Vector2(118, 0)
	val.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	val.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(val)
	var nxt: Button = art.button("›", ArtScript.MUSTARD, ArtScript.INK, 24, "display", Vector2(42, 42))
	nxt.add_theme_constant_override("outline_size", 0)
	nxt.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0))
	row.add_child(nxt)
	_opt_buttons[kind] = val
	prev.pressed.connect(_cycle_step.bind(kind, -1))
	nxt.pressed.connect(_cycle_step.bind(kind, 1))


func _cycle_text(kind: String) -> String:
	if kind == "difficulty":
		return Settings.difficulty_label()
	if kind == "character":
		return str(CharactersScript.get_char(Settings.character_id).name)
	return ""


func _cycle_step(kind: String, dir: int) -> void:
	if kind == "difficulty":
		Settings.difficulty = posmod(Settings.difficulty + dir, 3)
	elif kind == "character":
		var ids: Array = []
		for c in CharactersScript.LIST:
			ids.append(str(c.id))
		var i: int = maxi(0, ids.find(Settings.character_id))
		Settings.character_id = str(ids[posmod(i + dir, ids.size())])
	Settings.commit()
	if _opt_buttons.has(kind):
		(_opt_buttons[kind] as Label).text = _cycle_text(kind)
	if _pause_agent:
		_pause_agent.text = "AGENTE  ·  %s" % str(CharactersScript.get_char(Settings.character_id).name)
	_play_sfx("click", -8.0)


func _refresh_pause_opts() -> void:
	for key in _opt_sliders:
		var sl: HSlider = _opt_sliders[key]
		sl.set_value_no_signal(float(Settings.get_val(key)))
		var meta: Dictionary = _opt_values[key]
		(meta.label as Label).text = str(meta.fmt) % float(Settings.get_val(key))
	for key in _opt_buttons:
		var ctl = _opt_buttons[key]
		if ctl is Button:
			var on: bool = bool(Settings.get_val(key))
			(ctl as Button).text = "SÍ" if on else "NO"
			_style_toggle_btn(ctl as Button, on)
		elif ctl is Label:
			(ctl as Label).text = _cycle_text(key)
	_pause_agent.text = "AGENTE  ·  %s" % str(CharactersScript.get_char(Settings.character_id).name)


func _build_pause_hud_button() -> void:
	pass


func _open_pause() -> void:
	if _paused or _ended or _cutscene_active:
		return
	_paused = true
	_dragging = false
	_drag_id = -1
	_look_id = -1
	_joy_id = -1
	_joy_vec = Vector2.ZERO
	_joy_visible = false
	if _joy_indicator:
		_joy_indicator.active = false
		_joy_indicator.queue_redraw()
	if arena:
		arena.process_mode = Node.PROCESS_MODE_DISABLED
	if _pause_hud_btn:
		_pause_hud_btn.visible = false
	_pause_root.visible = true
	_refresh_pause_opts()
	var loc: String = ""
	if _is_duel:
		var mname: String = str(arena.map_name()) if arena.has_method("map_name") else "PUEBLO"
		loc = "DUELO SNIPER  ·  %s" % mname
	elif _is_mission:
		var info: Dictionary = arena.mission_info()
		if _story_mode:
			var chd: Dictionary = StoryScript.chapter_of(mission_idx)
			var locd: Dictionary = StoryScript.location_of(mission_idx)
			loc = "%s  ·  %s\n%s\nOBJETIVO: %s" % [str(chd.code), str(locd.name), str(info.get("title", "")), str(info.get("objective", ""))]
		else:
			loc = "%s  ·  %s\nOBJETIVO: %s" % [str(info.get("code", "")), str(info.get("title", "")), str(info.get("objective", ""))]
	else:
		loc = "1 JUGADOR  ·  CAMPO DE TIRO\nBAJAS %d / %d  ·  PUNTOS %04d" % [_kills, TARGET_KILLS, _score]
	_pause_info.text = loc
	_pause_show_tab(0)
	_play_sfx("click", -6.0)


func _pause_show_tab(idx: int) -> void:
	_pause_tab = idx
	_pause_main_box.visible = idx == 0
	_pause_opt_box.visible = idx == 1
	_pause_title.text = "PAUSA" if idx == 0 else "OPCIONES"
	if _pause_tab_btns.size() >= 2:
		_style_toggle_btn(_pause_tab_btns[0] as Button, idx == 0)
		_style_toggle_btn(_pause_tab_btns[1] as Button, idx == 1)
	if idx == 1:
		_refresh_pause_opts()


func _resume_game() -> void:
	if not _paused:
		return
	_paused = false
	if arena:
		arena.process_mode = Node.PROCESS_MODE_PAUSABLE
	if _pause_root:
		_pause_root.visible = false
	if _pause_hud_btn:
		_pause_hud_btn.visible = true
	_play_sfx("click", -6.0)


func _pause_restart() -> void:
	_resume_game()
	if _is_mission and _story_mode:
		reset_round()
	else:
		reset_round()


func _pause_menu() -> void:
	_resume_game()
	_on_exit_pressed()


# ================================================================== CINEMÁTICAS (MODO HISTORIA)
func _build_cutscene() -> void:
	_cut_layer = CanvasLayer.new()
	_cut_layer.layer = 8
	_cut_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_cut_layer)
	_cut_ui = Control.new()
	_cut_ui.name = "CutsceneUI"
	art.full_rect(_cut_ui)
	_cut_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cut_ui.visible = false
	_cut_layer.add_child(_cut_ui)

	# Barra superior de letterbox
	_cut_bar_top = ColorRect.new()
	_cut_bar_top.color = Color(0.05, 0.03, 0.02, 1.0)
	_cut_bar_top.anchor_left = 0.0
	_cut_bar_top.anchor_right = 1.0
	_cut_bar_top.anchor_top = 0.0
	_cut_bar_top.anchor_bottom = 0.0
	_cut_bar_top.offset_bottom = 64.0
	_cut_bar_top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cut_ui.add_child(_cut_bar_top)
	_cut_bar_bot = ColorRect.new()
	_cut_bar_bot.color = Color(0.05, 0.03, 0.02, 1.0)
	_cut_bar_bot.anchor_left = 0.0
	_cut_bar_bot.anchor_right = 1.0
	_cut_bar_bot.anchor_top = 1.0
	_cut_bar_bot.anchor_bottom = 1.0
	_cut_bar_bot.offset_top = -64.0
	_cut_bar_bot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cut_ui.add_child(_cut_bar_bot)

	# Tarjeta de capitulo / localizacion (arriba a la izquierda)
	_cut_card = PanelContainer.new()
	_cut_card.add_theme_stylebox_override("panel", _card_style(Color("211711"), 3, 14, 22.0, 12.0))
	_cut_card.anchor_left = 0.0
	_cut_card.anchor_top = 0.0
	_cut_card.offset_left = 44.0
	_cut_card.offset_top = 92.0
	_cut_card.offset_right = 560.0
	_cut_card.offset_bottom = 250.0
	_cut_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cut_ui.add_child(_cut_card)
	var cc := VBoxContainer.new()
	cc.add_theme_constant_override("separation", 2)
	cc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cut_card.add_child(cc)
	_cut_chapter = art.label("", 17, Color("e0a83a"), "ui")
	_cut_chapter.add_theme_font_override("font", art.spaced_font("ui", 3))
	cc.add_child(_cut_chapter)
	_cut_title = art.label("", 50, Color("fff3dc"), "display")
	cc.add_child(_cut_title)
	_cut_location = art.label("", 15, Color("e6d4b4"), "ui")
	_cut_location.add_theme_font_override("font", art.spaced_font("ui", 2))
	cc.add_child(_cut_location)

	# Subtitulo con bocadillo de dialogo (abajo centrado)
	var sub_panel := PanelContainer.new()
	sub_panel.name = "SubtitlePanel"
	sub_panel.add_theme_stylebox_override("panel", _card_style(Color(0.09, 0.06, 0.04, 0.88), 3, 16, 26.0, 12.0))
	sub_panel.anchor_left = 0.5
	sub_panel.anchor_right = 0.5
	sub_panel.anchor_top = 1.0
	sub_panel.anchor_bottom = 1.0
	sub_panel.offset_left = -470.0
	sub_panel.offset_right = 470.0
	sub_panel.offset_top = -196.0
	sub_panel.offset_bottom = -86.0
	sub_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cut_ui.add_child(sub_panel)
	_cut_speaker = art.label("", 16, Color("e0a83a"), "ui")
	_cut_speaker.name = "CutSpeaker"
	_cut_speaker.add_theme_font_override("font", art.spaced_font("ui", 2))
	_cut_line = art.label("", 24, Color("fff3dc"), "ui")
	_cut_line.name = "CutLine"
	_cut_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_cut_line.custom_minimum_size = Vector2(0, 74)
	var sub_col := VBoxContainer.new()
	sub_col.add_theme_constant_override("separation", 3)
	sub_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sub_panel.add_child(sub_col)
	sub_col.add_child(_cut_speaker)
	sub_col.add_child(_cut_line)

	# Boton saltar
	_cut_skip = art.button("SALTAR  ▶", Color("fff3dc"), ArtScript.INK, 20, "display", Vector2(170, 46))
	_cut_skip.add_theme_constant_override("outline_size", 0)
	_cut_skip.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0))
	_cut_skip.anchor_left = 1.0
	_cut_skip.anchor_right = 1.0
	_cut_skip.anchor_top = 0.0
	_cut_skip.offset_left = -210.0
	_cut_skip.offset_right = -30.0
	_cut_skip.offset_top = 88.0
	_cut_skip.offset_bottom = 140.0
	_cut_skip.pressed.connect(_end_cutscene)
	_cut_ui.add_child(_cut_skip)

	# Franja de cine / fade
	_cut_fade = ColorRect.new()
	_cut_fade.color = Color(0, 0, 0, 0)
	art.full_rect(_cut_fade)
	_cut_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cut_ui.add_child(_cut_fade)

	_cut_cam = Camera3D.new()
	_cut_cam.name = "CutsceneCamera"
	_cut_cam.fov = 58.0
	_cut_cam.near = 0.08
	_cut_cam.far = 260.0
	add_child(_cut_cam)


func _start_cutscene() -> void:
	_cutscene_data = StoryScript.CUTSCENES.get(mission_idx, [])
	if _cutscene_data.is_empty():
		return
	_cutscene_active = true
	_cutscene_shot = 0
	_cutscene_t = 0.0
	_cut_scene_apply_shot(0)
	_cut_ui.visible = true
	_cut_ui.modulate.a = 1.0
	_cut_fade.color = Color(0, 0, 0, 0.85)
	var tw := create_tween()
	tw.tween_property(_cut_fade, "color:a", 0.0, 0.7)
	if _root:
		_root.visible = false
	if arena:
		_cut_was_bots = arena.bots_enabled
		arena.bots_enabled = false
		arena.set_process(false)
	if _cut_cam:
		_cut_cam.make_current()
	_play_sfx("start", -4.0)


func _cut_apply_shot(idx: int) -> void:
	_cut_scene_apply_shot(idx)


func _cut_scene_apply_shot(idx: int) -> void:
	if idx < 0 or idx >= _cutscene_data.size():
		return
	_cutscene_shot = idx
	_cutscene_shot_t = 0.0
	var sh: Dictionary = _cutscene_data[idx]
	var has_title: bool = str(sh.get("title", "")) != ""
	_cut_card.visible = has_title
	if has_title:
		_cut_chapter.text = str(sh.title)
		_cut_title.text = str(sh.get("sub", ""))
		var locd: Dictionary = StoryScript.location_of(mission_idx)
		_cut_location.text = "%s  ·  %s" % [str(locd.name), str(locd.sub)]
		_cut_card.offset_right = 760.0
	var has_line: bool = str(sh.get("line", "")) != ""
	var sp: Node = _cut_ui.find_child("SubtitlePanel", true, false)
	if sp:
		(sp as Control).visible = has_line
	if has_line:
		_cut_speaker.text = str(sh.get("speaker", "")) + "  ·  COMUNICADO"
		var full: String = str(sh.line)
		_cut_line.text = full
		if _qa_mode:
			_cut_line.visible_characters = -1
		else:
			_cut_line.visible_characters = 0
	_cut_ui.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(_cut_ui, "modulate:a", 1.0, 0.35)


func _cut_scene_update_camera() -> void:
	if not _cutscene_active or _cutscene_data.is_empty() or _cut_cam == null:
		return
	var sh: Dictionary = _cutscene_data[_cutscene_shot]
	var dur: float = maxf(0.1, float(sh.get("dur", 5.0)))
	var k: float = clampf(_cutscene_shot_t / dur, 0.0, 1.0)
	var e: float = k * k * (3.0 - 2.0 * k)
	var ca: Vector3 = sh.cam_a
	var cb: Vector3 = sh.cam_b
	var pos: Vector3 = ca.lerp(cb, e)
	pos += Vector3(sin(_t * 0.6 + 0.4) * 0.08, sin(_t * 0.8) * 0.05, 0.0)
	_cut_cam.position = pos
	var la: Vector3 = sh.look_a
	var lb: Vector3 = sh.look_b
	var target: Vector3 = la.lerp(lb, e)
	_cut_cam.look_at(target, Vector3.UP)


func _update_cutscene(delta: float) -> void:
	if not _cutscene_active:
		return
	_t += delta
	_cutscene_t += delta
	_cutscene_shot_t += delta
	_cut_scene_update_camera()
	var sh: Dictionary = _cutscene_data[_cutscene_shot]
	if str(sh.get("line", "")) != "" and not _qa_mode:
		var total: int = _cut_line.text.length()
		var cps: float = 34.0
		_cut_line.visible_characters = mini(total, int(_cutscene_shot_t * cps))
	var dur: float = float(sh.get("dur", 5.0)) + (0.4 if str(sh.get("line", "")) != "" else 0.0)
	if _cutscene_shot_t >= dur:
		if _cutscene_shot + 1 < _cutscene_data.size():
			_cut_scene_apply_shot(_cutscene_shot + 1)
		else:
			_end_cutscene()


func _end_cutscene() -> void:
	if not _cutscene_active:
		return
	_cutscene_active = false
	_cutscene_t = 0.0
	if _cut_ui:
		_cut_ui.visible = false
	if _root:
		_root.visible = true
	if _pause_hud_btn:
		_pause_hud_btn.visible = true
	if arena:
		arena.bots_enabled = _cut_was_bots
		arena.set_process(true)
		if arena.cam:
			arena.cam.make_current()
	_play_sfx("click", -6.0)
