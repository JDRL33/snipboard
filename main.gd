extends Node3D
## Snipboard - pantalla de prueba de compilacion.
## Muestra una caja de carton 3D girando, un boton tactil y contador de FPS.
## Todo se construye por codigo para que la escena sea minima.

const COLOR_KRAFT := Color(0.79, 0.62, 0.40)
const COLOR_KRAFT_DARK := Color(0.66, 0.48, 0.28)
const COLOR_INK := Color(0.23, 0.14, 0.07)
const COLOR_PAPER := Color(0.96, 0.91, 0.80)

var _box: MeshInstance3D
var _fps_label: Label
var _touch_label: Label
var _button: Button
var _style_normal: StyleBoxFlat
var _style_pressed: StyleBoxFlat
var _style_ok: StyleBoxFlat
var _style_ok_pressed: StyleBoxFlat
var _fps_timer := 0.0
var _time := 0.0
var _touches := 0
var _button_ok := false


func _ready() -> void:
	DisplayServer.screen_set_keep_on(true)
	_build_world()
	_build_ui()


func _build_world() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = COLOR_PAPER
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(1.0, 0.95, 0.86)
	env.ambient_light_energy = 0.55
	var world_env := WorldEnvironment.new()
	world_env.environment = env
	add_child(world_env)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50.0, -35.0, 0.0)
	sun.light_energy = 1.25
	sun.shadow_enabled = true
	add_child(sun)

	var camera := Camera3D.new()
	camera.position = Vector3(0.0, 1.65, 5.4)
	camera.rotation_degrees = Vector3(-7.0, 0.0, 0.0)
	camera.fov = 48.0
	add_child(camera)

	# Mesa de carton.
	var table := MeshInstance3D.new()
	var table_mesh := BoxMesh.new()
	table_mesh.size = Vector3(16.0, 0.2, 12.0)
	table.mesh = table_mesh
	table.position = Vector3(0.0, -0.1, 0.0)
	var table_mat := StandardMaterial3D.new()
	table_mat.albedo_color = Color(0.84, 0.71, 0.52)
	table_mat.roughness = 0.95
	table.material_override = table_mat
	add_child(table)

	var box_mat := _make_cardboard_material()

	# Caja principal.
	_box = _make_box(Vector3(1.8, 1.8, 1.8), box_mat)
	_box.position = Vector3(0.0, 0.9, 0.0)
	add_child(_box)

	# Cinta adhesiva (hija de la caja para que gire con ella).
	var tape := MeshInstance3D.new()
	var tape_mesh := BoxMesh.new()
	tape_mesh.size = Vector3(1.85, 0.32, 1.85)
	tape.mesh = tape_mesh
	tape.position = Vector3(0.0, 0.18, 0.0)
	var tape_mat := StandardMaterial3D.new()
	tape_mat.albedo_color = Color(0.93, 0.85, 0.62)
	tape_mat.roughness = 0.45
	tape.material_override = tape_mat
	_box.add_child(tape)

	# Cajas de fondo para dar profundidad.
	var back_left := _make_box(Vector3(0.9, 0.9, 0.9), box_mat)
	back_left.position = Vector3(-2.7, 0.45, -1.4)
	add_child(back_left)

	var back_right := _make_box(Vector3(1.2, 1.2, 1.2), box_mat)
	back_right.position = Vector3(2.8, 0.6, -1.8)
	back_right.rotation_degrees = Vector3(0.0, 24.0, 0.0)
	add_child(back_right)


func _make_box(size: Vector3, material: Material) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = material
	return instance


func _make_cardboard_material() -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = _make_cardboard_texture()
	mat.roughness = 0.95
	mat.metallic = 0.0
	return mat


func _make_cardboard_texture() -> ImageTexture:
	var size := 128
	var img := Image.create(size, size, false, Image.FORMAT_RGB8)
	for y in size:
		for x in size:
			# Ondas de la fibra del carton corrugado.
			var stripe: float = 0.5 + 0.5 * sin(float(x) * TAU / 8.0)
			# Grano determinista.
			var hash_value: float = sin(float(x * 37 + y * 91)) * 43758.5453
			var grain: float = (hash_value - floor(hash_value)) * 0.05 - 0.025
			var base: Color = COLOR_KRAFT.lerp(COLOR_KRAFT_DARK, stripe * 0.35)
			img.set_pixel(x, y, Color(base.r + grain, base.g + grain, base.b + grain, 1.0))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


func _make_label(text: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


func _make_button_style(bg: Color, border: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = bg
	style.border_color = border
	style.set_border_width_all(4)
	style.set_corner_radius_all(20)
	style.content_margin_left = 28.0
	style.content_margin_right = 28.0
	style.content_margin_top = 12.0
	style.content_margin_bottom = 12.0
	return style


func _build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)

	var root := Control.new()
	root.name = "Hud"
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(root)

	# Titulo.
	var title := _make_label("SNIPBOARD", 78, COLOR_INK)
	title.set_anchors_preset(Control.PRESET_TOP_WIDE)
	title.offset_left = 0.0
	title.offset_right = 0.0
	title.offset_top = 22.0
	title.offset_bottom = 128.0
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title.add_theme_color_override("font_outline_color", Color(0.97, 0.93, 0.84, 0.9))
	title.add_theme_constant_override("outline_size", 12)
	root.add_child(title)

	# Subtitulo.
	var subtitle := _make_label("PRUEBA DE COMPILACION  ·  ANDROID  ·  HORIZONTAL", 22, Color(0.36, 0.24, 0.13))
	subtitle.set_anchors_preset(Control.PRESET_TOP_WIDE)
	subtitle.offset_left = 0.0
	subtitle.offset_right = 0.0
	subtitle.offset_top = 132.0
	subtitle.offset_bottom = 168.0
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	root.add_child(subtitle)

	# FPS arriba a la izquierda.
	_fps_label = _make_label("FPS: --", 22, COLOR_INK)
	_fps_label.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_fps_label.offset_left = 26.0
	_fps_label.offset_top = 18.0
	_fps_label.offset_right = 280.0
	_fps_label.offset_bottom = 54.0
	_fps_label.add_theme_color_override("font_outline_color", Color(0.97, 0.93, 0.84, 0.85))
	_fps_label.add_theme_constant_override("outline_size", 8)
	root.add_child(_fps_label)

	# Toques arriba a la derecha.
	_touch_label = _make_label("Toques: 0", 22, COLOR_INK)
	_touch_label.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_touch_label.offset_left = -460.0
	_touch_label.offset_top = 18.0
	_touch_label.offset_right = -26.0
	_touch_label.offset_bottom = 54.0
	_touch_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_touch_label.add_theme_color_override("font_outline_color", Color(0.97, 0.93, 0.84, 0.85))
	_touch_label.add_theme_constant_override("outline_size", 8)
	root.add_child(_touch_label)

	# Pie de pantalla.
	var footer := _make_label("Godot 4.8  ·  v0.1.0  ·  build de prueba automatica", 18, Color(0.36, 0.24, 0.13))
	footer.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	footer.offset_left = 26.0
	footer.offset_top = -46.0
	footer.offset_right = 760.0
	footer.offset_bottom = -14.0
	footer.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	root.add_child(footer)

	# Boton de prueba tactil, centrado abajo.
	var button_holder := CenterContainer.new()
	button_holder.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	button_holder.offset_left = 0.0
	button_holder.offset_right = 0.0
	button_holder.offset_top = -182.0
	button_holder.offset_bottom = -52.0
	button_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(button_holder)

	_style_normal = _make_button_style(Color(0.93, 0.77, 0.48), Color(0.29, 0.18, 0.09))
	_style_pressed = _make_button_style(Color(0.78, 0.62, 0.36), Color(0.29, 0.18, 0.09))
	_style_ok = _make_button_style(Color(0.42, 0.70, 0.40), Color(0.15, 0.33, 0.15))
	_style_ok_pressed = _make_button_style(Color(0.33, 0.58, 0.32), Color(0.15, 0.33, 0.15))

	_button = Button.new()
	_button.name = "BotonPrueba"
	_button.custom_minimum_size = Vector2(440.0, 104.0)
	_button.text = "TOCA AQUI"
	_button.focus_mode = Control.FOCUS_NONE
	_button.add_theme_font_size_override("font_size", 36)
	_apply_button_style(false)
	_button.pressed.connect(_on_button_pressed)
	button_holder.add_child(_button)


func _apply_button_style(ok: bool) -> void:
	var font_color := Color(0.98, 0.95, 0.88) if ok else COLOR_INK
	if ok:
		_button.add_theme_stylebox_override("normal", _style_ok)
		_button.add_theme_stylebox_override("hover", _style_ok)
		_button.add_theme_stylebox_override("pressed", _style_ok_pressed)
	else:
		_button.add_theme_stylebox_override("normal", _style_normal)
		_button.add_theme_stylebox_override("hover", _style_normal)
		_button.add_theme_stylebox_override("pressed", _style_pressed)
	_button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	for slot in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		_button.add_theme_color_override(slot, font_color)


func _on_button_pressed() -> void:
	_button_ok = not _button_ok
	_button.text = "¡FUNCIONA!" if _button_ok else "TOCA OTRA VEZ"
	_apply_button_style(_button_ok)


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch and event.pressed:
		_touches += 1
		if _touch_label:
			_touch_label.text = "Toques: %d" % _touches


func _process(delta: float) -> void:
	_time += delta
	if _box:
		_box.rotation.y = _time * 0.55
		_box.rotation.x = 0.10 * sin(_time * 0.8)

	_fps_timer += delta
	if _fps_timer >= 0.25:
		_fps_timer = 0.0
		if _fps_label:
			_fps_label.text = "FPS: %d" % int(Engine.get_frames_per_second())
