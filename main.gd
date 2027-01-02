extends Node3D
## Snipboard - menu principal y demo de estilo.
## Diorama de carton (diorama.gd) + interfaz dibujada a medida (este archivo).
## Toca la pantalla (o pulsa espacio) para que el franco dispare a la diana.

const ArtScript = preload("res://art.gd")
const DioramaScript = preload("res://diorama.gd")
const GameScript = preload("res://game.gd")
const StealthScript = preload("res://stealth.gd")

const SFX := {
	"shot": "res://assets/sfx/shot.wav",
	"hit": "res://assets/sfx/hit.wav",
	"pop": "res://assets/sfx/pop.wav",
	"click": "res://assets/sfx/click.wav",
	"start": "res://assets/sfx/start.wav",
	"reload": "res://assets/sfx/reload.wav",
	"headshot": "res://assets/sfx/headshot.wav",
	"empty": "res://assets/sfx/empty.wav",
	"end": "res://assets/sfx/end.wav",
}

const MODES := [
	{"title": "1 JUGADOR", "body": "FPS de francotiradores contra bots en una plaza grande de cartón."},
	{"title": "DUELO LAN", "body": "1 contra 1 por red local, sin internet. Próximamente."},
	{"title": "FFA LAN", "body": "Todos contra todos, hasta 4 francotiradores. Próximamente."},
]

const PANEL_POS := Vector2(26, 22)
const PANEL_SIZE := Vector2(526, 676)

var art: Node
var diorama: Node3D
var _game: Node3D
var _ui_layer: CanvasLayer

var _score := 0
var _cooldown := 0.0
var _t := 0.0
var _muted := false
var _players: Dictionary = {}
var _sfx_queue: Array = []

var _score_label: Label
var _score_tag: Control
var _hint_label: Label
var _sound_button: Button
var _fps_chip: Label
var _toast: PanelContainer
var _toast_title: Label
var _toast_body: Label
var _toast_left := 0.0
var _toast_tween: Tween
var _score_tween: Tween
var _fps_timer := 0.0
var _panel: Control

# Captura de pantalla y pruebas automaticas (QA)
var _screenshot_path := ""
var _shot_frame := 30
var _qa_mode := false
var _qa_shot := false
var _qa_tap := false
var _qa_step := 0.12
var _qa_toast := -1
var _qa_game := ""
var _qa_fire := false
var _qa_click_play := false
var _qa_mission := 0
var _qa_missions := false
var _qa_next := false
var _qa_next_done := false
var _qa_next_frame := 0
var _missions_root: Control
var _missions_anim: Tween
var _qa_done := false
var _qa_fired := false
var _frame := 0


func _ready() -> void:
	DisplayServer.screen_set_keep_on(true)
	_parse_args()
	art = ArtScript.new()
	_build_audio()

	diorama = DioramaScript.new()
	diorama.name = "Diorama"
	add_child(diorama)
	diorama.target_hit.connect(_on_target_hit)
	if _qa_mode:
		diorama.manual_step = true

	_build_ui()


func _parse_args() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--screenshot="):
			_screenshot_path = arg.trim_prefix("--screenshot=")
		elif arg.begins_with("--shot-frame="):
			_shot_frame = int(arg.trim_prefix("--shot-frame="))
		elif arg == "--qa":
			_qa_mode = true
		elif arg == "--qa-shot":
			_qa_shot = true
			_qa_mode = true
		elif arg == "--qa-tap":
			_qa_tap = true
			_qa_mode = true
		elif arg.begins_with("--qa-step="):
			_qa_step = float(arg.trim_prefix("--qa-step="))
		elif arg.begins_with("--qa-toast="):
			_qa_toast = int(arg.trim_prefix("--qa-toast="))
		elif arg.begins_with("--qa-game="):
			_qa_game = arg.trim_prefix("--qa-game=")
			_qa_mode = true
		elif arg == "--qa-fire":
			_qa_fire = true
			_qa_mode = true
		elif arg == "--qa-click-play":
			_qa_click_play = true
			_qa_mode = true
		elif arg.begins_with("--qa-mission="):
			_qa_mission = int(arg.trim_prefix("--qa-mission="))
			_qa_mode = true
		elif arg == "--qa-missions":
			_qa_missions = true
			_qa_mode = true
		elif arg == "--qa-next":
			_qa_next = true
			_qa_mode = true


# ================================================================== AUDIO
func _build_audio() -> void:
	for key in SFX:
		var p := AudioStreamPlayer.new()
		p.stream = load(str(SFX[key]))
		p.max_polyphony = 4
		add_child(p)
		_players[key] = p


func _play(sfx_name: String, db: float = 0.0) -> void:
	if _muted or not _players.has(sfx_name):
		return
	var p: AudioStreamPlayer = _players[sfx_name]
	p.volume_db = db
	p.play()


func _queue_sfx(sfx_name: String, delay: float, db: float = 0.0) -> void:
	_sfx_queue.append({"name": sfx_name, "left": delay, "db": db})


# ================================================================== DISPARO
func shoot() -> void:
	if _cooldown > 0.0:
		return
	_cooldown = 0.32
	diorama.fire()
	_play("shot", -2.0)
	_queue_sfx("hit", 0.07, -5.0)
	_queue_sfx("pop", 0.125, -8.0)


func _on_target_hit(points: int) -> void:
	_score += points
	if _score_label:
		_score_label.text = "%03d" % _score
	if _score_tag:
		if _score_tween and _score_tween.is_valid():
			_score_tween.kill()
		_score_tag.scale = Vector2(1.22, 1.22)
		_score_tween = create_tween()
		_score_tween.tween_property(_score_tag, "scale", Vector2.ONE, 0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _unhandled_input(event: InputEvent) -> void:
	if _game != null:
		return
	if event is InputEventScreenTouch and event.pressed:
		shoot()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		shoot()
	elif event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_SPACE or event.keycode == KEY_ENTER:
			shoot()


func _process(delta: float) -> void:
	_t += delta
	_cooldown = maxf(0.0, _cooldown - delta)

	# Cola de sonidos
	for i in range(_sfx_queue.size() - 1, -1, -1):
		var s: Dictionary = _sfx_queue[i]
		s["left"] = float(s["left"]) - delta
		if float(s["left"]) <= 0.0:
			_play(str(s["name"]), float(s["db"]))
			_sfx_queue.remove_at(i)

	# FPS
	_fps_timer += delta
	if _fps_timer >= 0.25:
		_fps_timer = 0.0
		if _fps_chip:
			_fps_chip.text = "%d FPS" % int(Engine.get_frames_per_second())

	# Brillo del aviso
	if _hint_label:
		_hint_label.modulate.a = 0.82 + 0.18 * sin(_t * 3.2)

	# Toast
	if _toast_left > 0.0:
		_toast_left -= delta
		if _toast_left <= 0.0 and _toast:
			_toast.visible = false

	# Pruebas automaticas
	_frame += 1
	if _qa_mode and _qa_missions and _frame == 8:
		_show_missions(true)
	if _qa_mode and _qa_game != "" and _frame == 10:
		var qmode: int = -2 if _qa_game.begins_with("duel") else (_qa_mission if _qa_game.begins_with("stealth") else -1)
		_start_game(qmode)
		_game.qa_prepare(_qa_game)
	if _qa_fire and _game != null and not _qa_fired and _frame == 14:
		_qa_fired = true
		_game.qa_fire()
	if _qa_game == "drag" and _game != null:
		if _frame == 11:
			# Arrastre: pulsar, mover y soltar (no debe disparar)
			var p0 := Vector2(820.0, 300.0)
			var pr := InputEventScreenTouch.new()
			pr.index = 0
			pr.position = p0
			pr.pressed = true
			get_viewport().push_input(pr, true)
			for i in 4:
				var dr := InputEventScreenDrag.new()
				dr.index = 0
				dr.relative = Vector2(-12.0, 5.0)
				dr.position = p0 + dr.relative * float(i + 1)
				get_viewport().push_input(dr, true)
			var rl := InputEventScreenTouch.new()
			rl.index = 0
			rl.position = p0 + Vector2(-48.0, 20.0)
			rl.pressed = false
			get_viewport().push_input(rl, true)
		elif _frame == 12:
			# Toque rapido: debe disparar
			for pressed in [true, false]:
				var tp := InputEventScreenTouch.new()
				tp.index = 0
				tp.position = Vector2(820.0, 300.0)
				tp.pressed = pressed
				get_viewport().push_input(tp, true)
	if _qa_game == "move" and _game != null:
		if _frame == 11:
			# Joystick izquierdo: tocar y empujar hacia adelante
			var jp := Vector2(170.0, 520.0)
			var jt := InputEventScreenTouch.new()
			jt.index = 0
			jt.position = jp
			jt.pressed = true
			get_viewport().push_input(jt, true)
			var jd := InputEventScreenDrag.new()
			jd.index = 0
			jd.position = jp + Vector2(0.0, -80.0)
			jd.relative = Vector2(0.0, -80.0)
			get_viewport().push_input(jd, true)
		elif _frame == 55:
			print("QA move t=55 pos=%s" % str(_game.arena.player_pos))
		elif _frame == 100:
			var jr := InputEventScreenTouch.new()
			jr.index = 0
			jr.position = Vector2(170.0, 440.0)
			jr.pressed = false
			get_viewport().push_input(jr, true)
			print("QA move t=100 pos=%s" % str(_game.arena.player_pos))
		elif _frame == 140:
			print("QA move t=140 pos=%s" % str(_game.arena.player_pos))
	if _qa_click_play and _frame == 10:
		_qa_click_play = false
		# Toque real sobre el boton JUGAR del panel (pipeline de entrada normal)
		for pressed in [true, false]:
			var evm := InputEventMouseButton.new()
			evm.button_index = MOUSE_BUTTON_LEFT
			evm.pressed = pressed
			evm.position = Vector2(289.0, 428.0)
			evm.global_position = evm.position
			get_viewport().push_input(evm)
	if _qa_next and not _qa_next_done and _game != null and _game._is_mission and _game._ended:
		_qa_next_frame += 1
		if _qa_next_frame >= 8:
			_qa_next_done = true
			_game._on_next_pressed()
			print("QA next: mission=%d" % int(_game.mission_idx))
	if _qa_mode and not _qa_done and _frame == 10:
		_qa_done = true
		if _qa_toast >= 0:
			_show_toast(_qa_toast)
		if _qa_tap:
			# Simula un toque real en mitad del diorama (pasa por el pipeline de entrada)
			for pressed in [true, false]:
				var ev := InputEventScreenTouch.new()
				ev.index = 0
				ev.position = Vector2(760.0, 320.0)
				ev.pressed = pressed
				get_viewport().push_input(ev, true)
			diorama.step(_qa_step)
		elif _qa_shot:
			shoot()
			diorama.step(_qa_step)
	if _screenshot_path != "" and _frame >= _shot_frame:
		var img := get_viewport().get_texture().get_image()
		img.save_png(_screenshot_path)
		_screenshot_path = ""
		get_tree().quit()


# ================================================================== INTERFAZ
func _build_ui() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 5
	add_child(layer)
	_ui_layer = layer

	var root := Control.new()
	root.name = "UI"
	art.full_rect(root)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(root)

	_build_panel(root)
	_build_chips(root)
	_build_score(root)
	_build_toast(root)
	_build_missions_overlay(root)


func _build_panel(root: Control) -> void:
	_panel = PaperPanelDraw.new()
	_panel.position = PANEL_POS
	_panel.size = PANEL_SIZE
	_panel.tex = art.tex("board")
	_panel.bg = Color("e2a868")
	_panel.ink = ArtScript.INK
	_panel.hi = Color(1.0, 0.93, 0.80, 0.22)
	root.add_child(_panel)

	# Cinta adhesiva en las esquinas
	for t in [[Vector2(-28, -14), -33.0], [Vector2(444, -12), 31.0], [Vector2(-26, 648), 24.0]]:
		var tape := TextureRect.new()
		tape.texture = art.tex("tape")
		tape.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tape.stretch_mode = TextureRect.STRETCH_SCALE
		tape.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tape.size = Vector2(124, 40)
		tape.position = t[0]
		tape.rotation_degrees = float(t[1])
		_panel.add_child(tape)

	# Cabecera con sello
	var head: HBoxContainer = HBoxContainer.new()
	head.position = Vector2(34, 36)
	head.size = Vector2(458, 22)
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_theme_constant_override("separation", 12)
	_panel.add_child(head)
	for side in 2:
		var line := ColorRect.new()
		line.color = Color(ArtScript.INK.r, ArtScript.INK.g, ArtScript.INK.b, 0.42)
		line.custom_minimum_size = Vector2(24, 2)
		line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		line.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		head.add_child(line)
		if side == 0:
			var stamp_label: Label = art.label("FRANCOTIRADORES DE CARTÓN", 15, Color(ArtScript.INK.r, ArtScript.INK.g, ArtScript.INK.b, 0.78))
			stamp_label.add_theme_font_override("font", art.spaced_font("ui", 3))
			stamp_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			head.add_child(stamp_label)

	# Logotipo dibujado a mano
	var logo := LogoDraw.new()
	logo.f = art.font("display")
	logo.size_px = 132
	logo.ink = ArtScript.INK
	logo.fill = Color("fff0d4")
	logo.accent = ArtScript.RED
	logo.cream = Color("fff0d4")
	logo.position = Vector2(22, 56)
	logo.size = Vector2(478, 280)
	logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_child(logo)

	# Lema en cinta roja
	var ribbon := RibbonDraw.new()
	ribbon.f = art.spaced_font("ui", 3)
	ribbon.text = "SNIPER DE CARTÓN"
	ribbon.bg = ArtScript.RED
	ribbon.ink = ArtScript.INK
	ribbon.fg = Color("fff3dc")
	ribbon.font_size = 23
	ribbon.position = Vector2(40, 310)
	ribbon.size = Vector2(408, 44)
	ribbon.pivot_offset = Vector2(24, 22)
	ribbon.rotation_degrees = -3.0
	ribbon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_child(ribbon)

	# Botones de modo
	var box := VBoxContainer.new()
	box.position = Vector2(30, 370)
	box.size = Vector2(466, 264)
	box.add_theme_constant_override("separation", 7)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_child(box)

	var b_duel_solo: Button = _menu_button("DUELO SNIPER", "1 VS 1 · PUEBLO", ArtScript.RED, Color("fff3dc"), 72, 38, false, 466.0, 17)
	b_duel_solo.pressed.connect(_on_menu_pressed.bind(1))
	box.add_child(b_duel_solo)
	var b_missions: Button = _menu_button("MISIONES SIGILOSAS", "3 EXPEDIENTES", ArtScript.MUSTARD, ArtScript.INK, 60, 27, true, 466.0, 13)
	b_missions.pressed.connect(_on_menu_pressed.bind(0))
	box.add_child(b_missions)
	var b_play: Button = _menu_button("1 JUGADOR", "CAMPO DE TIRO", ArtScript.TEAL, Color("fff3dc"), 56, 29, false, 466.0, 15)
	b_play.pressed.connect(_on_menu_pressed.bind(2))
	box.add_child(b_play)
	var lan_row := HBoxContainer.new()
	lan_row.add_theme_constant_override("separation", 10)
	lan_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(lan_row)
	var b_duel: Button = _menu_button("DUELO LAN", "", Color("8a5f36"), Color("fff3dc"), 52, 24, false, 228.0)
	b_duel.pressed.connect(_on_menu_pressed.bind(3))
	lan_row.add_child(b_duel)
	var b_ffa: Button = _menu_button("FFA LAN", "", Color("3f8a86"), ArtScript.INK, 52, 24, true, 228.0)
	b_ffa.pressed.connect(_on_menu_pressed.bind(4))
	lan_row.add_child(b_ffa)

	# Pie del panel
	var foot := HBoxContainer.new()
	foot.position = Vector2(32, 648)
	foot.size = Vector2(462, 20)
	foot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_child(foot)
	var foot_l: Label = art.label("v0.9  ·  WEB", 14, Color(ArtScript.INK.r, ArtScript.INK.g, ArtScript.INK.b, 0.66))
	foot_l.add_theme_font_override("font", art.spaced_font("ui", 2))
	foot_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot.add_child(foot_l)
	var foot_r: Label = art.label("GODOT 4.8", 14, Color(ArtScript.INK.r, ArtScript.INK.g, ArtScript.INK.b, 0.66))
	foot_r.add_theme_font_override("font", art.spaced_font("ui", 2))
	foot_r.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	foot.add_child(foot_r)


func _menu_button(title: String, caption: String, bg: Color, fg: Color, height: float, font_size: int, dark_text: bool, width: float = 466.0, cap_size: int = 16) -> Button:
	var b: Button = art.button(title, bg, fg, font_size, "display", Vector2(width, height))
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT if caption != "" else HORIZONTAL_ALIGNMENT_CENTER
	b.mouse_default_cursor_shape = Control.CURSOR_ARROW
	for slot in ["normal", "hover", "pressed", "disabled"]:
		var sb: StyleBoxFlat = b.get_theme_stylebox(slot, "Button")
		if sb:
			sb.content_margin_left = 26.0 if caption != "" else 8.0
			sb.content_margin_right = 26.0 if caption != "" else 8.0
			sb.content_margin_top = 3.0 if font_size > 30 else 2.0
			sb.content_margin_bottom = 7.0 if font_size > 30 else 4.0
	if dark_text:
		b.add_theme_constant_override("outline_size", 0)
		b.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0))
	if caption == "":
		return b
	var cap: Label = art.label(caption, cap_size, Color(fg.r, fg.g, fg.b, 0.88 if not dark_text else 0.78), "ui")
	cap.add_theme_font_override("font", art.spaced_font("ui", 1))
	cap.set_anchors_preset(Control.PRESET_FULL_RECT)
	cap.offset_right = -24.0
	cap.offset_top = 2.0
	cap.offset_bottom = -4.0
	cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	cap.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	if dark_text:
		cap.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0))
		cap.add_theme_constant_override("outline_size", 0)
	if not dark_text:
		# pequeno contorno para que el texto pequeno se lea sobre el color
		cap.add_theme_color_override("font_outline_color", Color(ArtScript.INK.r, ArtScript.INK.g, ArtScript.INK.b, 0.55))
		cap.add_theme_constant_override("outline_size", 4)
	b.add_child(cap)
	return b


func _chip_box(bg: Color, radius: int = 14, pad_x: float = 14.0, pad_y: float = 6.0) -> StyleBoxFlat:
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


func _build_chips(root: Control) -> void:
	# Sonido (arriba a la derecha, junto al marcador de FPS)
	_sound_button = Button.new()
	_sound_button.text = "SONIDO: SÍ"
	_sound_button.focus_mode = Control.FOCUS_NONE
	_sound_button.add_theme_font_override("font", art.spaced_font("ui", 1))
	_sound_button.add_theme_font_size_override("font_size", 15)
	for slot in ["normal", "hover", "pressed", "disabled"]:
		var sb: StyleBoxFlat = _chip_box(Color("fff3dc"))
		if slot == "hover":
			sb.bg_color = Color("fffaf0")
		elif slot == "pressed":
			sb.bg_color = Color("f0dcb8")
			sb.shadow_size = 2
			sb.shadow_offset = Vector2(0, 1)
		elif slot == "disabled":
			sb.bg_color = Color("d8c7ad")
		_sound_button.add_theme_stylebox_override(slot, sb)
	_sound_button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		_sound_button.add_theme_color_override(c, ArtScript.INK)
	_sound_button.anchor_left = 1.0
	_sound_button.anchor_right = 1.0
	_sound_button.offset_left = -276.0
	_sound_button.offset_right = -128.0
	_sound_button.offset_top = 24.0
	_sound_button.offset_bottom = 62.0
	_sound_button.pressed.connect(_toggle_sound)
	root.add_child(_sound_button)

	_fps_chip = art.label("60 FPS", 16, ArtScript.INK)
	_fps_chip.add_theme_font_override("font", art.spaced_font("ui", 1))
	_fps_chip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_fps_chip.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_fps_chip.add_theme_stylebox_override("normal", _chip_box(Color("fff3dc")))
	_fps_chip.anchor_left = 1.0
	_fps_chip.anchor_right = 1.0
	_fps_chip.offset_left = -118.0
	_fps_chip.offset_right = -26.0
	_fps_chip.offset_top = 24.0
	_fps_chip.offset_bottom = 62.0
	root.add_child(_fps_chip)


func _build_score(root: Control) -> void:
	# Aviso
	_hint_label = art.label("TOCA LA PANTALLA PARA DISPARAR", 19, Color("fff3dc"), "ui", 10, ArtScript.INK, Color(0, 0, 0, 0.25), Vector2(0, 2))
	_hint_label.add_theme_font_override("font", art.spaced_font("ui", 1))
	_hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_hint_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_hint_label.anchor_left = 1.0
	_hint_label.anchor_right = 1.0
	_hint_label.anchor_top = 1.0
	_hint_label.anchor_bottom = 1.0
	_hint_label.offset_left = -660.0
	_hint_label.offset_right = -256.0
	_hint_label.offset_top = -80.0
	_hint_label.offset_bottom = -46.0
	root.add_child(_hint_label)

	# Tarjeta de puntos
	_score_tag = PanelContainer.new()
	_score_tag.anchor_left = 1.0
	_score_tag.anchor_right = 1.0
	_score_tag.anchor_top = 1.0
	_score_tag.anchor_bottom = 1.0
	_score_tag.offset_left = -238.0
	_score_tag.offset_right = -28.0
	_score_tag.offset_top = -106.0
	_score_tag.offset_bottom = -26.0
	_score_tag.pivot_offset = Vector2(105, 40)
	_score_tag.rotation_degrees = 2.0
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("fff3dc")
	sb.border_color = ArtScript.INK
	sb.set_border_width_all(4)
	sb.set_corner_radius_all(18)
	sb.shadow_color = Color(0.07, 0.04, 0.02, 0.35)
	sb.shadow_size = 7
	sb.shadow_offset = Vector2(0, 5)
	sb.content_margin_left = 14.0
	sb.content_margin_right = 18.0
	sb.content_margin_top = 6.0
	sb.content_margin_bottom = 6.0
	_score_tag.add_theme_stylebox_override("panel", sb)
	root.add_child(_score_tag)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_score_tag.add_child(row)

	var icon := TargetIcon.new()
	icon.ink = ArtScript.INK
	icon.red = ArtScript.RED
	icon.cream = Color("fff0d4")
	icon.custom_minimum_size = Vector2(48, 48)
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(icon)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", -6)
	col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(col)

	var cap: Label = art.label("PUNTOS", 12, Color(ArtScript.INK.r, ArtScript.INK.g, ArtScript.INK.b, 0.72))
	cap.add_theme_font_override("font", art.spaced_font("ui", 2))
	col.add_child(cap)

	_score_label = art.label("000", 40, ArtScript.INK, "display")
	col.add_child(_score_label)


func _build_toast(root: Control) -> void:
	_toast = PanelContainer.new()
	_toast.anchor_left = 1.0
	_toast.anchor_right = 1.0
	_toast.offset_left = -724.0
	_toast.offset_right = -300.0
	_toast.offset_top = 76.0
	_toast.offset_bottom = 172.0
	_toast.pivot_offset = Vector2(212, 40)
	_toast.visible = false
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("fff3dc")
	sb.border_color = ArtScript.INK
	sb.set_border_width_all(4)
	sb.set_corner_radius_all(18)
	sb.shadow_color = Color(0.07, 0.04, 0.02, 0.36)
	sb.shadow_size = 8
	sb.shadow_offset = Vector2(0, 6)
	sb.content_margin_left = 20.0
	sb.content_margin_right = 20.0
	sb.content_margin_top = 12.0
	sb.content_margin_bottom = 14.0
	_toast.add_theme_stylebox_override("panel", sb)
	root.add_child(_toast)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast.add_child(row)

	var stamp := StampIcon.new()
	stamp.fill = ArtScript.RED
	stamp.ink = ArtScript.INK
	stamp.cream = Color("fff3dc")
	stamp.custom_minimum_size = Vector2(46, 46)
	stamp.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	stamp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(stamp)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 2)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(col)

	_toast_title = art.label("", 23, ArtScript.RED, "display")
	col.add_child(_toast_title)

	_toast_body = art.label("", 16, ArtScript.INK_SOFT, "ui")
	_toast_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_toast_body.custom_minimum_size = Vector2(300, 0)
	col.add_child(_toast_body)


func _on_menu_pressed(idx: int) -> void:
	_play("click", -5.0)
	if idx == 0:
		if _toast:
			_toast.visible = false
		_show_missions(true)
		return
	if idx == 1:
		if _toast:
			_toast.visible = false
		_start_game(-2)
		return
	if idx == 2:
		_start_game(-1)
		return
	_show_toast(idx - 2)


# ================================================================== PARTIDA (1 JUGADOR)
func _start_game(mission_idx: int = -1) -> void:
	if _game != null:
		return
	if _toast:
		_toast.visible = false
	_show_missions(false)
	diorama.visible = false
	diorama.set_process(false)
	_ui_layer.visible = false
	_game = GameScript.new()
	_game.name = "Game"
	_game.mission_idx = mission_idx
	_game.sfx_play = Callable(self, "_play")
	_game.exit_requested.connect(_exit_game)
	_game.next_mission_requested.connect(_on_next_mission)
	add_child(_game)


func _on_next_mission(mission_idx: int) -> void:
	if _game != null:
		remove_child(_game)
		_game.queue_free()
		_game = null
	_start_game(mission_idx)


func _exit_game() -> void:
	if _game != null:
		remove_child(_game)
		_game.queue_free()
		_game = null
	if _qa_done or _screenshot_path != "":
		return
	_show_missions(false)
	diorama.visible = true
	diorama.set_process(true)
	if diorama.cam:
		diorama.cam.make_current()
	_ui_layer.visible = true
	_play("click", -6.0)


func _build_missions_overlay(root: Control) -> void:
	_missions_root = Control.new()
	_missions_root.name = "MissionsOverlay"
	art.full_rect(_missions_root)
	_missions_root.visible = false
	root.add_child(_missions_root)

	var dim := ColorRect.new()
	dim.color = Color(0.1, 0.06, 0.03, 0.62)
	art.full_rect(dim)
	_missions_root.add_child(dim)

	var panel := PanelContainer.new()
	var psb: StyleBoxFlat = art.panel_style(Color("fff3dc"), ArtScript.INK, 5, 26, true, 9, Vector2(0, 7))
	psb.content_margin_left = 26.0
	psb.content_margin_right = 26.0
	psb.content_margin_top = 18.0
	psb.content_margin_bottom = 16.0
	panel.add_theme_stylebox_override("panel", psb)
	panel.anchor_left = 0.5
	panel.anchor_top = 0.5
	panel.anchor_right = 0.5
	panel.anchor_bottom = 0.5
	panel.offset_left = -590.0
	panel.offset_top = -302.0
	panel.offset_right = 590.0
	panel.offset_bottom = 302.0
	_missions_root.add_child(panel)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 12)
	panel.add_child(col)

	# Cabecera
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 14)
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(head)
	var title_col := VBoxContainer.new()
	title_col.add_theme_constant_override("separation", -6)
	title_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_child(title_col)
	var ttl: Label = art.label("MISIONES SIGILOSAS", 44, ArtScript.INK, "display")
	title_col.add_child(ttl)
	var subt: Label = art.label("ELIGE TU CONTRATO · MATA AL OBJETIVO Y ESCAPA SIN DEJAR RASTRO", 13, Color(ArtScript.INK.r, ArtScript.INK.g, ArtScript.INK.b, 0.72))
	subt.add_theme_font_override("font", art.spaced_font("ui", 2))
	title_col.add_child(subt)
	var stamp: Label = art.label("AGENTE 47 DE CARTÓN", 13, ArtScript.CREAM, "ui")
	stamp.add_theme_font_override("font", art.spaced_font("ui", 2))
	stamp.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stamp.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	stamp.add_theme_stylebox_override("normal", _chip_box(ArtScript.RED, 10))
	head.add_child(stamp)
	var rule := ColorRect.new()
	rule.color = Color(ArtScript.INK.r, ArtScript.INK.g, ArtScript.INK.b, 0.24)
	rule.custom_minimum_size = Vector2(0, 3)
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(rule)

	# Tarjetas
	var cards := HBoxContainer.new()
	cards.add_theme_constant_override("separation", 14)
	cards.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(cards)
	var accents: Array = [Color("a83a2d"), Color("2f7d78"), Color("b57a18")]
	var mins: Array = StealthScript.MISSIONS
	for i in mins.size():
		var info: Dictionary = mins[i]
		var acc: Color = accents[i % accents.size()]
		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.add_theme_stylebox_override("panel", art.panel_style(Color("f8ecd6"), ArtScript.INK, 4, 18, true, 5, Vector2(0, 4)))
		cards.add_child(card)
		var cc := VBoxContainer.new()
		cc.add_theme_constant_override("separation", 6)
		card.add_child(cc)
		# Banda de color
		var band := PanelContainer.new()
		band.add_theme_stylebox_override("panel", _chip_box(acc, 8, 12.0, 4.0))
		cc.add_child(band)
		var code_row := HBoxContainer.new()
		code_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		band.add_child(code_row)
		var code_l: Label = art.label(str(info.code), 14, Color("fff3dc"), "ui")
		code_l.add_theme_font_override("font", art.spaced_font("ui", 2))
		code_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		code_row.add_child(code_l)
		var time_l: Label = art.label("06:00", 15, Color("fff3dc"), "ui")
		time_l.add_theme_font_override("font", art.spaced_font("ui", 1))
		code_row.add_child(time_l)
		var title: Label = art.label(str(info.title), 38, ArtScript.INK, "display")
		cc.add_child(title)
		var obj_row := HBoxContainer.new()
		obj_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		obj_row.add_theme_constant_override("separation", 8)
		cc.add_child(obj_row)
		var obj_tag: Label = art.label("OBJETIVO", 12, Color("fff3dc"), "ui")
		obj_tag.add_theme_font_override("font", art.spaced_font("ui", 1))
		obj_tag.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		obj_tag.add_theme_stylebox_override("normal", _chip_box(ArtScript.INK, 8, 8.0, 2.0))
		obj_row.add_child(obj_tag)
		var obj_l: Label = art.label(str(info.objective), 18, acc.darkened(0.2), "display")
		obj_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		obj_l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		obj_row.add_child(obj_l)
		var brief: Label = art.label(str(info.brief), 15, ArtScript.INK_SOFT, "ui")
		brief.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		brief.custom_minimum_size = Vector2(0, 86)
		brief.size_flags_vertical = Control.SIZE_EXPAND_FILL
		cc.add_child(brief)
		var intel_panel := PanelContainer.new()
		intel_panel.add_theme_stylebox_override("panel", art.panel_style(Color("f2e0bf"), Color(ArtScript.INK.r, ArtScript.INK.g, ArtScript.INK.b, 0.35), 2, 12, false, 0, Vector2.ZERO))
		cc.add_child(intel_panel)
		var icol := VBoxContainer.new()
		icol.add_theme_constant_override("separation", 1)
		intel_panel.add_child(icol)
		var icap: Label = art.label("PISTA DE INTELIGENCIA", 11, Color(ArtScript.INK.r, ArtScript.INK.g, ArtScript.INK.b, 0.66), "ui")
		icap.add_theme_font_override("font", art.spaced_font("ui", 1))
		icol.add_child(icap)
		var intel: Label = art.label(str(info.intel), 13, ArtScript.INK, "ui")
		intel.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		intel.custom_minimum_size = Vector2(0, 58)
		icol.add_child(intel)
		var reward: Label = art.label("SILENCIO TOTAL  ·  CABEZA +300", 12, Color(ArtScript.INK.r, ArtScript.INK.g, ArtScript.INK.b, 0.62), "ui")
		reward.add_theme_font_override("font", art.spaced_font("ui", 1))
		reward.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cc.add_child(reward)
		var go: Button = art.button("ACEPTAR MISIÓN", acc, Color("fff3dc") if i != 2 else ArtScript.INK, 28, "display", Vector2(0, 62))
		go.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if i == 2:
			go.add_theme_constant_override("outline_size", 0)
			go.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0))
		go.pressed.connect(_start_mission_from_overlay.bind(i))
		cc.add_child(go)

	# Pie
	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 14)
	col.add_child(foot)
	var back: Button = art.button("VOLVER", ArtScript.TEAL, Color("fff3dc"), 28, "display", Vector2(210, 58))
	back.pressed.connect(_on_missions_back)
	foot.add_child(back)
	var tip: Label = art.label("UN DISPARO BIEN COLOCADO VALE MÁS QUE CIEN ALARMAS", 13, Color(ArtScript.INK.r, ArtScript.INK.g, ArtScript.INK.b, 0.62), "ui")
	tip.add_theme_font_override("font", art.spaced_font("ui", 1))
	tip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	tip.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	foot.add_child(tip)


func _show_missions(on: bool) -> void:
	if _missions_root == null:
		return
	if _missions_anim and _missions_anim.is_valid():
		_missions_anim.kill()
	if on:
		_missions_root.visible = true
		_missions_root.modulate.a = 0.0
		_missions_anim = create_tween()
		_missions_anim.tween_property(_missions_root, "modulate:a", 1.0, 0.16)
	else:
		_missions_root.visible = false


func _on_missions_back() -> void:
	_play("click", -5.0)
	_show_missions(false)


func _start_mission_from_overlay(mission_idx: int) -> void:
	_play("click", -4.0)
	_start_game(mission_idx)


func _show_toast(idx: int) -> void:
	if _toast == null:
		return
	var info: Dictionary = MODES[clampi(idx, 0, MODES.size() - 1)]
	_toast_title.text = str(info["title"])
	_toast_body.text = str(info["body"])
	_toast.visible = true
	_toast.modulate.a = 0.0
	_toast.scale = Vector2(0.86, 0.86)
	_toast_left = 3.4
	if _toast_tween and _toast_tween.is_valid():
		_toast_tween.kill()
	_toast_tween = create_tween().set_parallel(true)
	_toast_tween.tween_property(_toast, "modulate:a", 1.0, 0.14)
	_toast_tween.tween_property(_toast, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _toggle_sound() -> void:
	_muted = not _muted
	AudioServer.set_bus_mute(0, _muted)
	if _sound_button:
		_sound_button.text = "SONIDO: NO" if _muted else "SONIDO: SÍ"
	if not _muted:
		_play("click", -5.0)


# ================================================================== CONTROLES DIBUJADOS
class LogoDraw extends Control:
	var f: Font
	var size_px := 132
	var ink: Color
	var fill: Color
	var accent: Color
	var cream: Color

	func _draw() -> void:
		var s := size_px
		var l1 := Vector2(3.0, 134.0)
		var l2 := Vector2(3.0, 268.0)
		var w1: float = f.get_string_size("SNIP", HORIZONTAL_ALIGNMENT_LEFT, -1, s).x
		var w2: float = f.get_string_size("BOARD", HORIZONTAL_ALIGNMENT_LEFT, -1, s).x
		_draw_word("SNIP", l1, s)
		_draw_word("BOARD", l2, s)
		var r := 42.0
		var c := Vector2(l1.x + w1 + 62.0, l1.y - 88.0)
		c.x = minf(c.x, l1.x + w2 - r - 8.0)
		_draw_reticle(c, r)

	func _draw_word(text: String, pos: Vector2, s: int) -> void:
		var sh := Vector2(8.0, 10.0)
		draw_string_outline(f, pos + sh, text, HORIZONTAL_ALIGNMENT_LEFT, -1, s, 24, ink)
		draw_string(f, pos + sh, text, HORIZONTAL_ALIGNMENT_LEFT, -1, s, ink)
		draw_string_outline(f, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, s, 24, ink)
		draw_string(f, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, s, fill)

	func _draw_reticle(c: Vector2, r: float) -> void:
		var sh := Vector2(6.0, 8.0)
		draw_circle(c + sh, r + 6.0, ink)
		draw_circle(c, r + 6.0, ink)
		draw_circle(c, r, accent)
		draw_circle(c, r - 11.0, cream)
		draw_circle(c, r - 22.0, accent)
		draw_circle(c, r - 32.0, cream)
		draw_circle(c, r - 38.0, ink)
		for dir in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]:
			draw_line(c + dir * (r * 0.34), c + dir * (r + 15.0), ink, 11.0, true)
		draw_circle(c, 5.0, ink)


class RibbonDraw extends Control:
	var f: Font
	var text := ""
	var bg: Color
	var ink: Color
	var fg: Color
	var font_size := 23

	func _draw() -> void:
		var w := size.x
		var h := size.y
		var pts := PackedVector2Array([
			Vector2(0, 0), Vector2(w, 0), Vector2(w - 16, h * 0.5), Vector2(w, h),
			Vector2(0, h), Vector2(16, h * 0.5),
		])
		var sh := PackedVector2Array()
		for p in pts:
			sh.append(p + Vector2(5, 6))
		draw_colored_polygon(sh, Color(ink.r, ink.g, ink.b, 0.36))
		draw_colored_polygon(pts, bg)
		var closed := PackedVector2Array(pts)
		closed.append(pts[0])
		draw_polyline(closed, ink, 4.0, true)
		var ts: Vector2 = f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
		var asc: float = f.get_ascent(font_size)
		var desc: float = f.get_descent(font_size)
		var base_y: float = h * 0.5 + (asc - desc) * 0.5 - 1.0
		draw_string(f, Vector2((w - ts.x) * 0.5, base_y), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, fg)


class PaperPanelDraw extends Control:
	var tex: Texture2D
	var bg: Color
	var ink: Color
	var hi: Color

	func _ready() -> void:
		texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED

	func _draw() -> void:
		var r := 26
		var sb_sh := StyleBoxFlat.new()
		sb_sh.bg_color = Color(0.08, 0.04, 0.02, 0.34)
		sb_sh.set_corner_radius_all(r)
		sb_sh.anti_aliasing = true
		draw_style_box(sb_sh, Rect2(Vector2(7, 9), size))
		var sb := StyleBoxFlat.new()
		sb.bg_color = bg
		sb.border_color = ink
		sb.set_border_width_all(5)
		sb.set_corner_radius_all(r)
		sb.anti_aliasing = true
		draw_style_box(sb, Rect2(Vector2.ZERO, size))
		if tex:
			draw_texture_rect(tex, Rect2(7, 7, size.x - 14, size.y - 14), true, Color(1, 0.92, 0.82, 0.35))
		var sb_in := StyleBoxFlat.new()
		sb_in.bg_color = Color(0, 0, 0, 0)
		sb_in.border_color = hi
		sb_in.set_border_width_all(2)
		sb_in.set_corner_radius_all(20)
		sb_in.anti_aliasing = true
		draw_style_box(sb_in, Rect2(14, 14, size.x - 28, size.y - 28))


class TargetIcon extends Control:
	var ink: Color
	var red: Color
	var cream: Color

	func _draw() -> void:
		var c := size * 0.5
		var r: float = minf(size.x, size.y) * 0.5 - 1.0
		draw_circle(c, r, ink)
		draw_circle(c, r - 4.5, red)
		draw_circle(c, r - 11.0, cream)
		draw_circle(c, r - 17.0, red)
		draw_circle(c, r - 22.0, cream)
		draw_circle(c, r - 26.0, red)


class StampIcon extends Control:
	var fill: Color
	var ink: Color
	var cream: Color

	func _draw() -> void:
		var c := size * 0.5
		var r := size.x * 0.5 - 2.0
		draw_circle(c, r, ink)
		draw_circle(c, r - 3.5, fill)
		draw_arc(c, r - 7.0, 0.0, TAU, 28, cream, 2.0, true)
		var w := 5.0
		var h := r * 0.62
		draw_rect(Rect2(c.x - w * 0.5, c.y - h, w, h * 1.25), cream)
		draw_circle(Vector2(c.x, c.y + h * 0.52), w * 0.62, cream)
