extends Node3D
## Snipboard - menu principal y demo de estilo.
## Diorama de carton (diorama.gd) + interfaz dibujada a medida (este archivo).
## Toca la pantalla (o pulsa espacio) para que el franco dispare a la diana.

const ArtScript = preload("res://art.gd")
const DioramaScript = preload("res://diorama.gd")
const GameScript = preload("res://game.gd")
const StealthScript = preload("res://stealth.gd")
const StoryScript = preload("res://story.gd")
const CharactersScript = preload("res://characters.gd")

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
var _qa_story := false
var _qa_characters := false
var _qa_duelmaps := false
var _qa_options := false
var _qa_map := -1
var _qa_pause := false
var _qa_pause_options := false
var _missions_root: Control
var _missions_anim: Tween
var _chars_root: Control
var _duelmaps_root: Control
var _options_root: Control
var _char_chip: Button
var _chars_cards: Array = []
var _duelmaps_cards: Array = []
var _main_opt_sliders: Dictionary = {}
var _main_opt_labels: Dictionary = {}
var _main_opt_buttons: Dictionary = {}
var _start_from_overlay: Control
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
		elif arg == "--qa-story":
			_qa_story = true
			_qa_mode = true
		elif arg == "--qa-characters":
			_qa_characters = true
			_qa_mode = true
		elif arg == "--qa-duelmaps":
			_qa_duelmaps = true
			_qa_mode = true
		elif arg == "--qa-options":
			_qa_options = true
			_qa_mode = true
		elif arg == "--qa-pause":
			_qa_pause = true
			_qa_mode = true
		elif arg == "--qa-pause-options":
			_qa_pause_options = true
			_qa_mode = true
		elif arg.begins_with("--qa-map="):
			_qa_map = int(arg.trim_prefix("--qa-map="))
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
	if _qa_mode and _qa_story and _frame == 8:
		_show_missions(true)
	if _qa_mode and _qa_characters and _frame == 8:
		_show_characters(true)
	if _qa_mode and _qa_duelmaps and _frame == 8:
		_show_duelmaps(true)
	if _qa_mode and _qa_options and _frame == 8:
		_show_options(true)
	if _qa_mode and _qa_game != "" and _frame == 10:
		var is_story: bool = _qa_game.begins_with("story")
		var qmode: int = -2 if _qa_game.begins_with("duel") else ((_qa_mission if _qa_mission >= 0 else 0) if (_qa_game.begins_with("stealth") or is_story) else -1)
		var qmap: int = _qa_map if _qa_map >= 0 else int(Settings.duel_map)
		_start_game(qmode, is_story, qmap)
		if _qa_game.begins_with("duel") and _qa_map >= 0 and _game.arena.has_method("set_duel_map"):
			_game.arena.set_duel_map(_qa_map)
		var qkind: String = _qa_game
		if _qa_pause:
			qkind = "pause"
		elif _qa_pause_options:
			qkind = "options"
		elif is_story and not _qa_game.begins_with("story_cut"):
			qkind = "stealth"
		_game.qa_prepare(qkind)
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
	_build_characters_overlay(root)
	_build_duelmaps_overlay(root)
	_build_options_overlay(root)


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

	var b_duel_solo: Button = _menu_button("DUELO SNIPER", "1 VS 1 · 3 MAPAS", ArtScript.RED, Color("fff3dc"), 72, 38, false, 466.0, 17)
	b_duel_solo.pressed.connect(_on_menu_pressed.bind(1))
	box.add_child(b_duel_solo)
	var b_missions: Button = _menu_button("MODO HISTORIA", "6 EXPEDIENTES · 3 ACTOS", ArtScript.MUSTARD, ArtScript.INK, 60, 27, true, 466.0, 13)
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
	var foot_l: Label = art.label("v1.0  ·  WEB", 14, Color(ArtScript.INK.r, ArtScript.INK.g, ArtScript.INK.b, 0.66))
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

	# Chip de opciones
	var opt_btn := Button.new()
	opt_btn.text = "OPCIONES"
	opt_btn.focus_mode = Control.FOCUS_NONE
	opt_btn.add_theme_font_override("font", art.spaced_font("ui", 1))
	opt_btn.add_theme_font_size_override("font_size", 15)
	for slot in ["normal", "hover", "pressed"]:
		var osb: StyleBoxFlat = _chip_box(Color("fff3dc"))
		if slot == "hover":
			osb.bg_color = Color("fffaf0")
		elif slot == "pressed":
			osb.bg_color = Color("f0dcb8")
			osb.shadow_size = 2
			osb.shadow_offset = Vector2(0, 1)
		opt_btn.add_theme_stylebox_override(slot, osb)
	opt_btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		opt_btn.add_theme_color_override(c, ArtScript.INK)
	opt_btn.anchor_left = 1.0
	opt_btn.anchor_right = 1.0
	opt_btn.offset_left = -276.0
	opt_btn.offset_right = -128.0
	opt_btn.offset_top = 70.0
	opt_btn.offset_bottom = 108.0
	opt_btn.pressed.connect(_show_options.bind(true))
	root.add_child(opt_btn)

	# Chip de agente
	_char_chip = Button.new()
	_char_chip.focus_mode = Control.FOCUS_NONE
	_char_chip.add_theme_font_override("font", art.spaced_font("ui", 1))
	_char_chip.add_theme_font_size_override("font_size", 15)
	for slot in ["normal", "hover", "pressed"]:
		var csb: StyleBoxFlat = _chip_box(Color("fff3dc"))
		if slot == "hover":
			csb.bg_color = Color("fffaf0")
		elif slot == "pressed":
			csb.bg_color = Color("f0dcb8")
			csb.shadow_size = 2
			csb.shadow_offset = Vector2(0, 1)
		_char_chip.add_theme_stylebox_override(slot, csb)
	_char_chip.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		_char_chip.add_theme_color_override(c, ArtScript.INK)
	_char_chip.anchor_left = 1.0
	_char_chip.anchor_right = 1.0
	_char_chip.offset_left = -450.0
	_char_chip.offset_right = -286.0
	_char_chip.offset_top = 70.0
	_char_chip.offset_bottom = 108.0
	_char_chip.pressed.connect(_show_characters.bind(true))
	root.add_child(_char_chip)
	_update_char_chip()


func _update_char_chip() -> void:
	if _char_chip:
		_char_chip.text = "AGENTE: %s ▸" % str(CharactersScript.get_char(Settings.character_id).name)
		if _chars_cards.size() > 0:
			_refresh_char_cards()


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
	_toast.offset_top = 118.0
	_toast.offset_bottom = 214.0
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
		_show_duelmaps(true)
		return
	if idx == 2:
		_start_game(-1)
		return
	_show_toast(idx - 2)


# ================================================================== PARTIDA (1 JUGADOR)
func _start_game(mission_idx: int = -1, story: bool = false, map_idx: int = -1) -> void:
	if _game != null:
		return
	if _toast:
		_toast.visible = false
	_show_missions(false)
	_show_characters(false)
	_show_duelmaps(false)
	_show_options(false)
	diorama.visible = false
	diorama.set_process(false)
	_ui_layer.visible = false
	_game = GameScript.new()
	_game.name = "Game"
	_game.mission_idx = mission_idx
	_game.story_mode = story
	_game.duel_map = map_idx
	_game._qa_mode = _qa_mode
	_game.sfx_play = Callable(self, "_play")
	_game.exit_requested.connect(_exit_game)
	_game.next_mission_requested.connect(_on_next_mission)
	add_child(_game)


func _on_next_mission(mission_idx: int) -> void:
	if _game != null:
		remove_child(_game)
		_game.queue_free()
		_game = null
	_start_game(mission_idx, true)


func _exit_game() -> void:
	if _game != null:
		remove_child(_game)
		_game.queue_free()
		_game = null
	if _qa_done or _screenshot_path != "":
		return
	_show_missions(false)
	_show_characters(false)
	_show_duelmaps(false)
	_show_options(false)
	diorama.visible = true
	diorama.set_process(true)
	if diorama.cam:
		diorama.cam.make_current()
	_ui_layer.visible = true
	_play("click", -6.0)


func _build_missions_overlay(root: Control) -> void:
	_missions_root = Control.new()
	_missions_root.name = "StoryOverlay"
	art.full_rect(_missions_root)
	_missions_root.visible = false
	root.add_child(_missions_root)

	var dim := ColorRect.new()
	dim.color = Color(0.1, 0.06, 0.03, 0.72)
	art.full_rect(dim)
	_missions_root.add_child(dim)

	var panel := PanelContainer.new()
	var psb: StyleBoxFlat = art.panel_style(Color("fff3dc"), ArtScript.INK, 5, 26, true, 9, Vector2(0, 7))
	psb.content_margin_left = 24.0
	psb.content_margin_right = 24.0
	psb.content_margin_top = 16.0
	psb.content_margin_bottom = 14.0
	panel.add_theme_stylebox_override("panel", psb)
	panel.anchor_left = 0.5
	panel.anchor_top = 0.5
	panel.anchor_right = 0.5
	panel.anchor_bottom = 0.5
	panel.offset_left = -616.0
	panel.offset_top = -326.0
	panel.offset_right = 616.0
	panel.offset_bottom = 326.0
	_missions_root.add_child(panel)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 9)
	panel.add_child(col)

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 14)
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(head)
	var title_col := VBoxContainer.new()
	title_col.add_theme_constant_override("separation", -6)
	title_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_child(title_col)
	var ttl: Label = art.label("MODO HISTORIA", 42, ArtScript.INK, "display")
	title_col.add_child(ttl)
	var subt: Label = art.label("6 EXPEDIENTES EN 3 ACTOS · SIGILO, ESTRATEGIA Y CINEMÁTICAS", 13, Color(ArtScript.INK.r, ArtScript.INK.g, ArtScript.INK.b, 0.72))
	subt.add_theme_font_override("font", art.spaced_font("ui", 2))
	title_col.add_child(subt)
	var done_n := 0
	for i in StoryScript.MISSIONS.size():
		if not Settings.story_best(i).is_empty():
			done_n += 1
	var stamp: Label = art.label("PROGRESO  %d / %d" % [done_n, StoryScript.MISSIONS.size()], 14, ArtScript.CREAM, "ui")
	stamp.add_theme_font_override("font", art.spaced_font("ui", 2))
	stamp.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stamp.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	stamp.add_theme_stylebox_override("normal", _chip_box(ArtScript.RED, 10, 14.0, 8.0))
	head.add_child(stamp)
	var rule := ColorRect.new()
	rule.color = Color(ArtScript.INK.r, ArtScript.INK.g, ArtScript.INK.b, 0.24)
	rule.custom_minimum_size = Vector2(0, 3)
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(rule)

	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 10)
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(grid)
	var accents: Array = [Color("a83a2d"), Color("b57a18"), Color("2f7d78"), Color("3f6d8f"), Color("8f3a59"), Color("4a4f6a")]
	for i in StoryScript.MISSIONS.size():
		var info: Dictionary = StoryScript.MISSIONS[i]
		var ch: Dictionary = StoryScript.chapter_of(i)
		var loc: Dictionary = StoryScript.location_of(i)
		var acc: Color = accents[i % accents.size()]
		var unlocked: bool = i <= Settings.story_unlocked
		var best: Dictionary = Settings.story_best(i)
		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.size_flags_vertical = Control.SIZE_EXPAND_FILL
		card.add_theme_stylebox_override("panel", art.panel_style(Color("f8ecd6"), ArtScript.INK, 4, 16, true, 4, Vector2(0, 4)))
		grid.add_child(card)
		var cc := VBoxContainer.new()
		cc.add_theme_constant_override("separation", 3)
		card.add_child(cc)
		var band := PanelContainer.new()
		band.add_theme_stylebox_override("panel", _chip_box(acc if unlocked else Color("9a8a76"), 8, 10.0, 3.0))
		cc.add_child(band)
		var code_row := HBoxContainer.new()
		code_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		band.add_child(code_row)
		var code_l: Label = art.label("%s · %s" % [str(ch.code), str(info.code)], 12, Color("fff3dc"), "ui")
		code_l.add_theme_font_override("font", art.spaced_font("ui", 1))
		code_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		code_row.add_child(code_l)
		var loc_l: Label = art.label(str(loc.name), 12, Color("fff3dc"), "ui")
		loc_l.add_theme_font_override("font", art.spaced_font("ui", 1))
		code_row.add_child(loc_l)
		var title: Label = art.label(str(info.title), 30, ArtScript.INK, "display")
		cc.add_child(title)
		var chapter_l: Label = art.label(str(ch.title), 12, acc.darkened(0.15), "ui")
		chapter_l.add_theme_font_override("font", art.spaced_font("ui", 1))
		cc.add_child(chapter_l)
		var obj_row := HBoxContainer.new()
		obj_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		obj_row.add_theme_constant_override("separation", 6)
		cc.add_child(obj_row)
		var obj_tag: Label = art.label("OBJETIVO", 11, Color("fff3dc"), "ui")
		obj_tag.add_theme_font_override("font", art.spaced_font("ui", 1))
		obj_tag.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		obj_tag.add_theme_stylebox_override("normal", _chip_box(ArtScript.INK, 7, 6.0, 1.0))
		obj_row.add_child(obj_tag)
		var obj_l: Label = art.label(str(info.objective), 16, acc.darkened(0.2), "display")
		obj_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		obj_l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		obj_row.add_child(obj_l)
		var brief: Label = art.label(str(info.brief), 13, ArtScript.INK_SOFT, "ui")
		brief.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		brief.custom_minimum_size = Vector2(0, 48)
		brief.size_flags_vertical = Control.SIZE_EXPAND_FILL
		cc.add_child(brief)
		if not best.is_empty():
			var best_l: Label = art.label("MEJOR: %s · %04d PTS" % [str(best.get("rank", "")), int(best.get("score", 0))], 11, Color(0.45, 0.28, 0.08), "ui")
			best_l.add_theme_font_override("font", art.spaced_font("ui", 1))
			cc.add_child(best_l)
		else:
			var hint_l: Label = art.label("SIN COMPLETAR", 11, Color(ArtScript.INK.r, ArtScript.INK.g, ArtScript.INK.b, 0.55), "ui")
			hint_l.add_theme_font_override("font", art.spaced_font("ui", 1))
			cc.add_child(hint_l)
		var go: Button = art.button("INICIAR" if unlocked else "BLOQUEADO", acc if unlocked else Color("9a8a76"), Color("fff3dc") if unlocked else Color("efe6d6"), 24, "display", Vector2(0, 46))
		go.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		go.set_meta("mission_idx", i)
		if not unlocked:
			go.disabled = true
		else:
			go.pressed.connect(_start_story_mission.bind(i))
		cc.add_child(go)

	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 14)
	col.add_child(foot)
	var back: Button = art.button("VOLVER", ArtScript.TEAL, Color("fff3dc"), 26, "display", Vector2(200, 52))
	back.pressed.connect(_on_missions_back)
	foot.add_child(back)
	var tip: Label = art.label("COMPLETA CADA EXPEDIENTE PARA DESBLOQUEAR EL SIGUIENTE ACTO", 12, Color(ArtScript.INK.r, ArtScript.INK.g, ArtScript.INK.b, 0.62), "ui")
	tip.add_theme_font_override("font", art.spaced_font("ui", 1))
	tip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	tip.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	foot.add_child(tip)


func _start_story_mission(idx: int) -> void:
	_play("click", -4.0)
	_start_game(idx, true)


func _show_missions(on: bool) -> void:
	if _missions_root == null:
		return
	if _missions_anim and _missions_anim.is_valid():
		_missions_anim.kill()
	if on:
		var par: Node = _missions_root.get_parent()
		if par:
			par.remove_child(_missions_root)
			_missions_root.queue_free()
			_build_missions_overlay(par as Control)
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
	_start_game(mission_idx, true)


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


# ================================================================== SELECCIÓN DE PERSONAJES
class CharPreviewDraw extends Control:
	var palette: Dictionary = {}
	var accent: Color = Color("b23a2c")

	func _draw() -> void:
		var w := size.x
		var h := size.y
		var ink := Color("2a1a12")
		# Fondo de escenario de cartón
		var bg := StyleBoxFlat.new()
		bg.bg_color = Color("f0dcb8")
		bg.border_color = ink
		bg.set_border_width_all(3)
		bg.set_corner_radius_all(12)
		draw_style_box(bg, Rect2(0, 0, w, h))
		# Foco de papel
		draw_circle(Vector2(w * 0.5, h * 0.46), minf(w, h) * 0.40, Color(1, 0.93, 0.78, 0.8))
		var cx := w * 0.5
		var base := h * 0.96
		var s := minf(w, h) / 200.0
		var pants: Color = palette.get("pants", Color("7d5a38"))
		var jacket: Color = palette.get("jacket", Color("6f8f4c"))
		var jacket_d: Color = palette.get("jacket_dark", Color("506b38"))
		var hat: Color = palette.get("hat", Color("2f7d78"))
		var hat_d: Color = palette.get("hat_dark", Color("235f5b"))
		var scarf: Color = palette.get("scarf", Color("cf4a36"))
		var skin := Color("e9c39a")
		# Bufanda trasera
		_poly(PackedVector2Array([Vector2(cx + 16 * s, base - 118 * s), Vector2(cx + 44 * s, base - 100 * s), Vector2(cx + 38 * s, base - 66 * s), Vector2(cx + 20 * s, base - 86 * s)]), scarf, ink)
		# Piernas
		_poly(PackedVector2Array([Vector2(cx - 30 * s, base - 66 * s), Vector2(cx - 6 * s, base - 66 * s), Vector2(cx - 8 * s, base), Vector2(cx - 32 * s, base)]), pants, ink)
		_poly(PackedVector2Array([Vector2(cx + 6 * s, base - 66 * s), Vector2(cx + 30 * s, base - 66 * s), Vector2(cx + 34 * s, base), Vector2(cx + 10 * s, base)]), pants, ink)
		# Torso / chaqueta
		_poly(PackedVector2Array([Vector2(cx - 34 * s, base - 132 * s), Vector2(cx + 34 * s, base - 132 * s), Vector2(cx + 38 * s, base - 62 * s), Vector2(cx - 38 * s, base - 62 * s)]), jacket, ink)
		draw_line(Vector2(cx, base - 130 * s), Vector2(cx, base - 66 * s), jacket_d, 3.2 * s)
		# Mochila
		_poly(PackedVector2Array([Vector2(cx - 52 * s, base - 128 * s), Vector2(cx - 30 * s, base - 132 * s), Vector2(cx - 30 * s, base - 74 * s), Vector2(cx - 54 * s, base - 82 * s)]), Color("9d7a4c"), ink)
		# Bufanda
		_poly(PackedVector2Array([Vector2(cx - 30 * s, base - 140 * s), Vector2(cx + 30 * s, base - 140 * s), Vector2(cx + 26 * s, base - 122 * s), Vector2(cx - 26 * s, base - 122 * s)]), scarf, ink)
		# Cabeza
		draw_circle(Vector2(cx, base - 160 * s), 22 * s, ink)
		draw_circle(Vector2(cx, base - 160 * s), 19 * s, skin)
		# Ojos
		draw_circle(Vector2(cx - 7 * s, base - 162 * s), 2.6 * s, ink)
		draw_circle(Vector2(cx + 7 * s, base - 162 * s), 2.6 * s, ink)
		# Bigote
		draw_line(Vector2(cx - 10 * s, base - 151 * s), Vector2(cx + 10 * s, base - 151 * s), ink, 3.0 * s)
		# Gorro / sombrero
		_poly(PackedVector2Array([Vector2(cx - 23 * s, base - 174 * s), Vector2(cx + 23 * s, base - 174 * s), Vector2(cx + 18 * s, base - 194 * s), Vector2(cx - 18 * s, base - 194 * s)]), hat, ink)
		_poly(PackedVector2Array([Vector2(cx - 32 * s, base - 174 * s), Vector2(cx + 32 * s, base - 174 * s), Vector2(cx + 28 * s, base - 181 * s), Vector2(cx - 28 * s, base - 181 * s)]), hat_d, ink)
		# Mira / rifle asomando
		draw_line(Vector2(cx + 26 * s, base - 112 * s), Vector2(cx + 68 * s, base - 142 * s), ink, 5.0 * s)
		draw_line(Vector2(cx + 30 * s, base - 114 * s), Vector2(cx + 68 * s, base - 142 * s), Color("c08a52"), 2.6 * s)
		draw_circle(Vector2(cx + 56 * s, base - 138 * s), 7 * s, Color("fff0c0"))
		draw_arc(Vector2(cx + 56 * s, base - 138 * s), 7 * s, 0, TAU, 18, ink, 2.0 * s)
		# Sello de color
		draw_circle(Vector2(w - 22, 22), 9, accent)
		draw_arc(Vector2(w - 22, 22), 9, 0, TAU, 16, ink, 2.5)

	func _poly(pts: PackedVector2Array, fill: Color, ink: Color) -> void:
		var closed := PackedVector2Array(pts)
		closed.append(pts[0])
		draw_colored_polygon(pts, fill)
		draw_polyline(closed, ink, 3.2, true)


func _build_characters_overlay(root: Control) -> void:
	_chars_root = Control.new()
	_chars_root.name = "CharactersOverlay"
	art.full_rect(_chars_root)
	_chars_root.visible = false
	root.add_child(_chars_root)
	var dim := ColorRect.new()
	dim.color = Color(0.1, 0.06, 0.03, 0.72)
	art.full_rect(dim)
	_chars_root.add_child(dim)
	var panel := PanelContainer.new()
	var psb: StyleBoxFlat = art.panel_style(Color("fff3dc"), ArtScript.INK, 5, 24, true, 9, Vector2(0, 7))
	psb.content_margin_left = 24.0
	psb.content_margin_right = 24.0
	psb.content_margin_top = 16.0
	psb.content_margin_bottom = 14.0
	panel.add_theme_stylebox_override("panel", psb)
	panel.anchor_left = 0.5
	panel.anchor_top = 0.5
	panel.anchor_right = 0.5
	panel.anchor_bottom = 0.5
	panel.offset_left = -580.0
	panel.offset_top = -316.0
	panel.offset_right = 580.0
	panel.offset_bottom = 316.0
	_chars_root.add_child(panel)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	panel.add_child(col)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 12)
	col.add_child(head)
	var ttl: Label = art.label("ELIGE TU AGENTE", 40, ArtScript.INK, "display")
	ttl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(ttl)
	var subt: Label = art.label("6 FRANCOTIRADORES DE CARTÓN", 13, Color(ArtScript.INK.r, ArtScript.INK.g, ArtScript.INK.b, 0.7), "ui")
	subt.add_theme_font_override("font", art.spaced_font("ui", 2))
	subt.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	head.add_child(subt)
	var rule := ColorRect.new()
	rule.color = Color(ArtScript.INK.r, ArtScript.INK.g, ArtScript.INK.b, 0.24)
	rule.custom_minimum_size = Vector2(0, 3)
	col.add_child(rule)
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 10)
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(grid)
	for i in CharactersScript.LIST.size():
		var ch: Dictionary = CharactersScript.LIST[i]
		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.size_flags_vertical = Control.SIZE_EXPAND_FILL
		var csb: StyleBoxFlat = art.panel_style(Color("f8ecd6"), ArtScript.INK, 4, 14, true, 4, Vector2(0, 4))
		card.add_theme_stylebox_override("panel", csb)
		grid.add_child(card)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		card.add_child(row)
		var prev := CharPreviewDraw.new()
		prev.custom_minimum_size = Vector2(146, 168)
		prev.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var pal: Dictionary = {}
		for k in ch.palette:
			pal[k] = Color(str(ch.palette[k]))
		prev.palette = pal
		prev.accent = ch.accent as Color
		row.add_child(prev)
		var ccol := VBoxContainer.new()
		ccol.add_theme_constant_override("separation", 2)
		ccol.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(ccol)
		var nm: Label = art.label(str(ch.name), 28, ArtScript.INK, "display")
		ccol.add_child(nm)
		var tt: Label = art.label(str(ch.title), 11, (ch.accent as Color).darkened(0.15), "ui")
		tt.add_theme_font_override("font", art.spaced_font("ui", 1))
		ccol.add_child(tt)
		var desc: Label = art.label(str(ch.desc), 12, ArtScript.INK_SOFT, "ui")
		desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc.size_flags_vertical = Control.SIZE_EXPAND_FILL
		ccol.add_child(desc)
		var pick: Button = art.button("ELEGIR", ch.accent as Color, Color("fff3dc"), 22, "display", Vector2(0, 42))
		pick.set_meta("char_id", str(ch.id))
		pick.pressed.connect(_select_character.bind(str(ch.id)))
		ccol.add_child(pick)
		_chars_cards.append({"id": str(ch.id), "card": card, "button": pick})
	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 14)
	col.add_child(foot)
	var back: Button = art.button("VOLVER", ArtScript.TEAL, Color("fff3dc"), 26, "display", Vector2(200, 52))
	back.pressed.connect(_show_characters.bind(false))
	foot.add_child(back)
	_refresh_char_cards()


func _refresh_char_cards() -> void:
	for c in _chars_cards:
		var selected: bool = str(c.id) == Settings.character_id
		var btn: Button = c.button
		btn.text = "✓ ELEGIDO" if selected else "ELEGIR"
		var card: PanelContainer = c.card
		var sb: StyleBoxFlat = card.get_theme_stylebox("panel", "PanelContainer")
		if sb is StyleBoxFlat:
			var s2: StyleBoxFlat = sb
			s2.bg_color = Color("fff0c8") if selected else Color("f8ecd6")
			s2.set_border_width_all(5 if selected else 4)


func _select_character(id: String) -> void:
	Settings.character_id = id
	Settings.commit()
	_play("click", -5.0)
	_refresh_char_cards()
	_update_char_chip()


func _show_characters(on: bool) -> void:
	if _chars_root == null:
		return
	if on:
		_refresh_char_cards()
		_chars_root.visible = true
	else:
		_chars_root.visible = false


# ================================================================== SELECCIÓN DE MAPA (DUELO)
func _build_duelmaps_overlay(root: Control) -> void:
	_duelmaps_root = Control.new()
	_duelmaps_root.name = "DuelMapsOverlay"
	art.full_rect(_duelmaps_root)
	_duelmaps_root.visible = false
	root.add_child(_duelmaps_root)
	var dim := ColorRect.new()
	dim.color = Color(0.1, 0.06, 0.03, 0.72)
	art.full_rect(dim)
	_duelmaps_root.add_child(dim)
	var panel := PanelContainer.new()
	var psb: StyleBoxFlat = art.panel_style(Color("fff3dc"), ArtScript.INK, 5, 24, true, 9, Vector2(0, 7))
	psb.content_margin_left = 24.0
	psb.content_margin_right = 24.0
	psb.content_margin_top = 16.0
	psb.content_margin_bottom = 14.0
	panel.add_theme_stylebox_override("panel", psb)
	panel.anchor_left = 0.5
	panel.anchor_top = 0.5
	panel.anchor_right = 0.5
	panel.anchor_bottom = 0.5
	panel.offset_left = -540.0
	panel.offset_top = -292.0
	panel.offset_right = 540.0
	panel.offset_bottom = 292.0
	_duelmaps_root.add_child(panel)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	panel.add_child(col)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 12)
	col.add_child(head)
	var ttl: Label = art.label("ELIGE EL MAPA DEL DUELO", 38, ArtScript.INK, "display")
	ttl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(ttl)
	var subt: Label = art.label("1 VS 1 · FRANCOTIRADOR RIVAL", 13, Color(ArtScript.INK.r, ArtScript.INK.g, ArtScript.INK.b, 0.7), "ui")
	subt.add_theme_font_override("font", art.spaced_font("ui", 2))
	subt.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	head.add_child(subt)
	var rule := ColorRect.new()
	rule.color = Color(ArtScript.INK.r, ArtScript.INK.g, ArtScript.INK.b, 0.24)
	rule.custom_minimum_size = Vector2(0, 3)
	col.add_child(rule)
	var cards := HBoxContainer.new()
	cards.add_theme_constant_override("separation", 14)
	cards.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(cards)
	var maps: Array = [
		{"name": "PUEBLO", "sub": "PLAZA MAYOR Y CAMPANARIO", "desc": "Casas de cartón, iglesia con torre y calles estrechas. El clásico de siempre.", "sky": Color("f6d9ac"), "ground": Color("86a15c"), "accent": Color("b8563a")},
		{"name": "PUERTO", "sub": "MUELLE DE CONTENEDORES", "desc": "Amarres, grúas de cartón y contenedores apilados. Cuidado con las líneas de tiro largas.", "sky": Color("cfe4ef"), "ground": Color("8fa3ad"), "accent": Color("3f6f8f")},
		{"name": "DESIERTO", "sub": "ÁRAMO DE LAS DOS LUNAS", "desc": "Cactus, rocas planas y un sol de cartón abrasador. Sin sombras donde esconderse.", "sky": Color("f7d7a0"), "ground": Color("e0b87a"), "accent": Color("c0762c")},
	]
	for i in maps.size():
		var mp: Dictionary = maps[i]
		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var csb: StyleBoxFlat = art.panel_style(Color("f8ecd6"), ArtScript.INK, 4, 16, true, 4, Vector2(0, 4))
		card.add_theme_stylebox_override("panel", csb)
		cards.add_child(card)
		var cc := VBoxContainer.new()
		cc.add_theme_constant_override("separation", 6)
		card.add_child(cc)
		# Miniatura dibujada
		var prev := MapPreviewDraw.new()
		prev.sky = mp.sky as Color
		prev.ground = mp.ground as Color
		prev.accent = mp.accent as Color
		prev.index = i
		prev.custom_minimum_size = Vector2(0, 150)
		cc.add_child(prev)
		var band := PanelContainer.new()
		band.add_theme_stylebox_override("panel", _chip_box(mp.accent as Color, 8, 10.0, 3.0))
		cc.add_child(band)
		var nm: Label = art.label(str(mp.name), 30, Color("fff3dc"), "display")
		nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		band.add_child(nm)
		var sub: Label = art.label(str(mp.sub), 12, (mp.accent as Color).darkened(0.2), "ui")
		sub.add_theme_font_override("font", art.spaced_font("ui", 1))
		sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cc.add_child(sub)
		var desc: Label = art.label(str(mp.desc), 14, ArtScript.INK_SOFT, "ui")
		desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc.custom_minimum_size = Vector2(0, 68)
		desc.size_flags_vertical = Control.SIZE_EXPAND_FILL
		cc.add_child(desc)
		var go: Button = art.button("JUGAR EN %s" % str(mp.name), mp.accent as Color, Color("fff3dc"), 24, "display", Vector2(0, 54))
		go.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		go.pressed.connect(_start_duel_map.bind(i))
		cc.add_child(go)
		_duelmaps_cards.append(card)
	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 14)
	col.add_child(foot)
	var back: Button = art.button("VOLVER", ArtScript.TEAL, Color("fff3dc"), 26, "display", Vector2(200, 52))
	back.pressed.connect(_show_duelmaps.bind(false))
	foot.add_child(back)
	var tip: Label = art.label("EL RIVAL OBSERVA DESDE EL PUNTO MÁS ALTO DE CADA MAPA", 12, Color(ArtScript.INK.r, ArtScript.INK.g, ArtScript.INK.b, 0.62), "ui")
	tip.add_theme_font_override("font", art.spaced_font("ui", 1))
	tip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	tip.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	foot.add_child(tip)


class MapPreviewDraw extends Control:
	var sky := Color("f6d9ac")
	var ground := Color("86a15c")
	var accent := Color("b8563a")
	var index := 0

	func _draw() -> void:
		var w := size.x
		var h := size.y
		var ink := Color("2a1a12")
		var sb := StyleBoxFlat.new()
		sb.bg_color = sky
		sb.border_color = ink
		sb.set_border_width_all(3)
		sb.set_corner_radius_all(12)
		draw_style_box(sb, Rect2(0, 0, w, h))
		# suelo
		draw_rect(Rect2(6, h * 0.68, w - 12, h * 0.32 - 6), ground)
		draw_line(Vector2(6, h * 0.68), Vector2(w - 6, h * 0.68), ink, 2.5)
		# sol / luna
		draw_circle(Vector2(w - 34, 30), 13, Color("ffe29a"))
		draw_arc(Vector2(w - 34, 30), 13, 0, TAU, 20, ink, 2.5)
		if index == 0:
			# iglesia con torre
			draw_rect(Rect2(w * 0.5 - 20, h * 0.34, 40, h * 0.34), accent)
			draw_polygon(PackedVector2Array([Vector2(w * 0.5 - 24, h * 0.34), Vector2(w * 0.5 + 24, h * 0.34), Vector2(w * 0.5, h * 0.16)]), PackedColorArray([accent]))
			draw_rect(Rect2(w * 0.5 + 28, h * 0.42, 26, h * 0.26), Color("f0dcb8"))
			draw_colored_polygon(PackedVector2Array([Vector2(w * 0.5 + 24, h * 0.42), Vector2(w * 0.5 + 58, h * 0.42), Vector2(w * 0.5 + 41, h * 0.30)]), Color("9d4430"))
			draw_polyline(PackedVector2Array([Vector2(w * 0.5 - 20, h * 0.34), Vector2(w * 0.5 - 20, h * 0.68), Vector2(w * 0.5 + 20, h * 0.68), Vector2(w * 0.5 + 20, h * 0.34)]), ink, 2.5)
		elif index == 1:
			# contenedores apilados y grúa
			for ci in 4:
				var cx: float = 20.0 + float(ci) * 42.0
				var cy: float = h * 0.68 - (34.0 if ci % 2 == 0 else 58.0)
				draw_rect(Rect2(cx, cy, 48, 34 if ci % 2 == 0 else 58), [Color("b8563a"), Color("3f6f8f"), Color("e0a83a"), Color("4f8d82")][ci])
				draw_rect(Rect2(cx, cy, 48, 34 if ci % 2 == 0 else 58), ink, false, 2.5)
			draw_line(Vector2(w - 30, h * 0.68), Vector2(w - 30, 18), ink, 3.0)
			draw_line(Vector2(w - 30, 18), Vector2(w - 78, 26), ink, 3.0)
			draw_line(Vector2(w - 78, 26), Vector2(w - 78, 46), ink, 2.0)
		else:
			# cactus y rocas del desierto
			for k in 3:
				var cx2: float = 34.0 + float(k) * 52.0
				var ch: float = 42.0 + float(k % 2) * 18.0
				draw_line(Vector2(cx2, h * 0.68), Vector2(cx2, h * 0.68 - ch), Color("4f8d5a"), 10.0)
				draw_line(Vector2(cx2, h * 0.68 - ch * 0.5), Vector2(cx2 - 12, h * 0.68 - ch * 0.75), Color("4f8d5a"), 7.0)
				draw_line(Vector2(cx2, h * 0.68 - ch * 0.62), Vector2(cx2 + 12, h * 0.68 - ch * 0.86), Color("4f8d5a"), 7.0)
			draw_polygon(PackedVector2Array([Vector2(w * 0.58, h * 0.68), Vector2(w * 0.66, h * 0.48), Vector2(w * 0.74, h * 0.54), Vector2(w * 0.82, h * 0.68)]), PackedColorArray([Color("b98b52")]))
			draw_polyline(PackedVector2Array([Vector2(w * 0.58, h * 0.68), Vector2(w * 0.66, h * 0.48), Vector2(w * 0.74, h * 0.54), Vector2(w * 0.82, h * 0.68)]), ink, 2.5)


func _start_duel_map(map_idx: int) -> void:
	Settings.duel_map = map_idx
	Settings.commit()
	_play("click", -4.0)
	_start_game(-2, false, map_idx)


func _show_duelmaps(on: bool) -> void:
	if _duelmaps_root == null:
		return
	_duelmaps_root.visible = on


# ================================================================== OPCIONES (MENÚ PRINCIPAL)
func _build_options_overlay(root: Control) -> void:
	_options_root = Control.new()
	_options_root.name = "MainOptionsOverlay"
	art.full_rect(_options_root)
	_options_root.visible = false
	root.add_child(_options_root)
	var dim := ColorRect.new()
	dim.color = Color(0.1, 0.06, 0.03, 0.72)
	art.full_rect(dim)
	_options_root.add_child(dim)
	var panel := PanelContainer.new()
	var psb: StyleBoxFlat = art.panel_style(Color("fff3dc"), ArtScript.INK, 5, 26, true, 9, Vector2(0, 7))
	psb.content_margin_left = 28.0
	psb.content_margin_right = 28.0
	psb.content_margin_top = 18.0
	psb.content_margin_bottom = 16.0
	panel.add_theme_stylebox_override("panel", psb)
	panel.anchor_left = 0.5
	panel.anchor_top = 0.5
	panel.anchor_right = 0.5
	panel.anchor_bottom = 0.5
	panel.offset_left = -520.0
	panel.offset_top = -306.0
	panel.offset_right = 520.0
	panel.offset_bottom = 306.0
	_options_root.add_child(panel)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	panel.add_child(col)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 12)
	col.add_child(head)
	var ttl: Label = art.label("OPCIONES", 42, ArtScript.INK, "display")
	ttl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(ttl)
	var subt: Label = art.label("CONTROLES · AUDIO · JUEGO", 13, Color(ArtScript.INK.r, ArtScript.INK.g, ArtScript.INK.b, 0.7), "ui")
	subt.add_theme_font_override("font", art.spaced_font("ui", 2))
	subt.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	head.add_child(subt)
	var rule := ColorRect.new()
	rule.color = Color(ArtScript.INK.r, ArtScript.INK.g, ArtScript.INK.b, 0.24)
	rule.custom_minimum_size = Vector2(0, 3)
	col.add_child(rule)
	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 26)
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(cols)
	var cl := VBoxContainer.new()
	cl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cl.add_theme_constant_override("separation", 6)
	cols.add_child(cl)
	var cr := VBoxContainer.new()
	cr.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cr.add_theme_constant_override("separation", 6)
	cols.add_child(cr)
	cl.add_child(_m_caption("CONTROLES Y AUDIO"))
	_m_slider(cl, "sensitivity", "SENSIBILIDAD", 0.3, 2.5, 0.05, "%.2f")
	_m_slider(cl, "scope_sensitivity", "SENSIB. DE MIRA", 0.2, 1.5, 0.05, "%.2f")
	_m_slider(cl, "fov", "CAMPO DE VISIÓN", 60.0, 90.0, 1.0, "%.0f°")
	_m_slider(cl, "volume_master", "VOLUMEN GENERAL", 0.0, 100.0, 1.0, "%.0f")
	_m_slider(cl, "volume_music", "MÚSICA", 0.0, 100.0, 1.0, "%.0f")
	_m_slider(cl, "volume_sfx", "EFECTOS", 0.0, 100.0, 1.0, "%.0f")
	cr.add_child(_m_caption("JUEGO"))
	_m_toggle(cr, "invert_y", "INVERTIR EJE Y")
	_m_toggle(cr, "vibration", "VIBRACIÓN")
	_m_toggle(cr, "laser_hint", "AVISO LÁSER (DUELO)")
	_m_toggle(cr, "story_cinematics", "CINEMÁTICAS (HISTORIA)")
	_m_cycle(cr, "difficulty", "DIFICULTAD")
	_m_cycle(cr, "character", "PERSONAJE")
	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 14)
	col.add_child(foot)
	var back: Button = art.button("VOLVER", ArtScript.TEAL, Color("fff3dc"), 26, "display", Vector2(200, 52))
	back.pressed.connect(_show_options.bind(false))
	foot.add_child(back)
	var ftip: Label = art.label("LOS CAMBIOS SE GUARDAN AUTOMÁTICAMENTE", 12, Color(ArtScript.INK.r, ArtScript.INK.g, ArtScript.INK.b, 0.62), "ui")
	ftip.add_theme_font_override("font", art.spaced_font("ui", 1))
	ftip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ftip.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	ftip.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	foot.add_child(ftip)


func _m_caption(text: String) -> Label:
	var l: Label = art.label(text, 14, Color("fff3dc"), "ui")
	l.add_theme_font_override("font", art.spaced_font("ui", 2))
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_stylebox_override("normal", _chip_box(ArtScript.INK, 8, 8.0, 4.0))
	return l


func _m_slider(parent: Control, key: String, text: String, mn: float, mx: float, step: float, fmt: String) -> void:
	var row := HBoxContainer.new()
	row.custom_minimum_size = Vector2(0, 44)
	row.add_theme_constant_override("separation", 10)
	parent.add_child(row)
	var l: Label = art.label(text, 15, ArtScript.INK, "ui")
	l.custom_minimum_size = Vector2(186, 0)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(l)
	var sl := HSlider.new()
	sl.min_value = mn
	sl.max_value = mx
	sl.step = step
	sl.value = float(Settings.get_val(key))
	sl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	sl.custom_minimum_size = Vector2(140, 34)
	row.add_child(sl)
	var vl: Label = art.label(fmt % sl.value, 16, ArtScript.INK, "ui")
	vl.custom_minimum_size = Vector2(72, 0)
	vl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	vl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(vl)
	_main_opt_sliders[key] = sl
	_main_opt_labels[key] = {"label": vl, "fmt": fmt}
	sl.value_changed.connect(func(v: float) -> void:
		Settings.set_val(key, v)
		vl.text = fmt % v
		Settings.commit()
	)


func _m_toggle(parent: Control, key: String, text: String) -> void:
	var row := HBoxContainer.new()
	row.custom_minimum_size = Vector2(0, 44)
	row.add_theme_constant_override("separation", 10)
	parent.add_child(row)
	var l: Label = art.label(text, 15, ArtScript.INK, "ui")
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(l)
	var b: Button = art.button("SÍ" if bool(Settings.get_val(key)) else "NO", ArtScript.TEAL if bool(Settings.get_val(key)) else Color("9a8a76"), Color("fff3dc"), 20, "display", Vector2(120, 40))
	b.pressed.connect(func() -> void:
		var nv: bool = not bool(Settings.get_val(key))
		Settings.set_val(key, nv)
		b.text = "SÍ" if nv else "NO"
		for slot in ["normal", "hover", "pressed"]:
			var sb: StyleBoxFlat = b.get_theme_stylebox(slot, "Button")
			if sb:
				sb.bg_color = ArtScript.TEAL if nv else Color("9a8a76")
		Settings.commit()
		_play("click", -8.0)
	)
	row.add_child(b)
	_main_opt_buttons[key] = b


func _m_cycle(parent: Control, kind: String, text: String) -> void:
	var row := HBoxContainer.new()
	row.custom_minimum_size = Vector2(0, 44)
	row.add_theme_constant_override("separation", 10)
	parent.add_child(row)
	var l: Label = art.label(text, 15, ArtScript.INK, "ui")
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(l)
	var prev: Button = art.button("‹", ArtScript.MUSTARD, ArtScript.INK, 24, "display", Vector2(42, 40))
	prev.add_theme_constant_override("outline_size", 0)
	prev.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0))
	row.add_child(prev)
	var val: Label = art.label(_m_cycle_text(kind), 17, ArtScript.INK, "display")
	val.custom_minimum_size = Vector2(128, 0)
	val.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	val.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(val)
	var nxt: Button = art.button("›", ArtScript.MUSTARD, ArtScript.INK, 24, "display", Vector2(42, 40))
	nxt.add_theme_constant_override("outline_size", 0)
	nxt.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0))
	row.add_child(nxt)
	_main_opt_buttons[kind] = val
	prev.pressed.connect(_m_cycle_step.bind(kind, -1))
	nxt.pressed.connect(_m_cycle_step.bind(kind, 1))


func _m_cycle_text(kind: String) -> String:
	if kind == "difficulty":
		return Settings.difficulty_label()
	if kind == "character":
		return str(CharactersScript.get_char(Settings.character_id).name)
	return ""


func _m_cycle_step(kind: String, dir: int) -> void:
	if kind == "difficulty":
		Settings.difficulty = posmod(Settings.difficulty + dir, 3)
	elif kind == "character":
		var ids: Array = []
		for c in CharactersScript.LIST:
			ids.append(str(c.id))
		var i: int = maxi(0, ids.find(Settings.character_id))
		Settings.character_id = str(ids[posmod(i + dir, ids.size())])
	Settings.commit()
	_play("click", -8.0)
	if _main_opt_buttons.has(kind):
		(_main_opt_buttons[kind] as Label).text = _m_cycle_text(kind)
	_update_char_chip()


func _refresh_main_options() -> void:
	for key in _main_opt_sliders:
		var sl: HSlider = _main_opt_sliders[key]
		sl.set_value_no_signal(float(Settings.get_val(key)))
		var meta: Dictionary = _main_opt_labels[key]
		(meta.label as Label).text = str(meta.fmt) % float(Settings.get_val(key))
	for key in _main_opt_buttons:
		var ctl = _main_opt_buttons[key]
		if ctl is Button:
			var on: bool = bool(Settings.get_val(key))
			(ctl as Button).text = "SÍ" if on else "NO"
			for slot in ["normal", "hover", "pressed"]:
				var sb: StyleBoxFlat = (ctl as Button).get_theme_stylebox(slot, "Button")
				if sb:
					sb.bg_color = ArtScript.TEAL if on else Color("9a8a76")
		elif ctl is Label:
			(ctl as Label).text = _m_cycle_text(key)


func _show_options(on: bool) -> void:
	if _options_root == null:
		return
	if on:
		_refresh_main_options()
	_options_root.visible = on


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
