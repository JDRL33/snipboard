extends Node
## Kit de arte de Snipboard: paleta, fuentes, texturas procedurales, materiales,
## helpers de construccion 3D y estilos de interfaz. Todo el look "carton" sale de aqui.

# ---------------------------------------------------------------- Paleta
const INK := Color("2a180e")
const INK_SOFT := Color("4a2f1e")
const KRAFT := Color("e0a566")
const KRAFT_LIGHT := Color("f3d09c")
const KRAFT_DARK := Color("b3753f")
const KRAFT_DEEP := Color("7e4e28")
const CREAM := Color("fff2d8")
const PAPER := Color("f6e7cb")
const RED := Color("d54a2c")
const RED_DARK := Color("93301c")
const TEAL := Color("2f8a86")
const TEAL_DARK := Color("1b5a58")
const MUSTARD := Color("f4b53f")
const MUSTARD_DARK := Color("b97f1f")
const OLIVE := Color("7fa057")
const OLIVE_DARK := Color("4d6b39")
const SKY := Color("3f7e93")
const SKIN := Color("f7cfa2")
const WHITE := Color("fffaf0")

const SHADER_BOARD := preload("res://shaders/cardboard.gdshader")
const SHADER_CUTOUT := preload("res://shaders/cutout.gdshader")
const SHADER_OUTLINE := preload("res://shaders/outline.gdshader")

var _mats: Dictionary = {}
var _fonts: Dictionary = {}
var _textures: Dictionary = {}


# ---------------------------------------------------------------- Fuentes
func font(kind: String = "ui") -> Font:
	if not _fonts.has(kind):
		if kind == "display":
			_fonts[kind] = load("res://assets/fonts/LuckiestGuy-Regular.ttf")
		else:
			_fonts[kind] = load("res://assets/fonts/RussoOne-Regular.ttf")
	return _fonts[kind]


# ---------------------------------------------------------------- Texturas procedurales
func tex(name: String) -> Texture2D:
	if not _textures.has(name):
		_textures[name] = _build_texture(name)
	return _textures[name]


func _hash(x: float, y: float) -> float:
	var v: float = sin(x * 127.1 + y * 311.7) * 43758.5453
	return v - floor(v)


func _build_texture(name: String) -> Texture2D:
	match name:
		"board":
			return _make_paper_tex(true)
		"paper":
			return _make_paper_tex(false)
		"radial":
			return _make_radial_tex()
		"sky":
			return _make_sky_tex()
		"skyroof":
			return _make_skyroof_tex()
		"hole":
			return _make_hole_tex()
		"tape":
			return _make_tape_tex()
		"corrugated":
			return _make_corrugated_tex()
		"ring":
			return _make_ring_tex()
	return null


func _make_paper_tex(corrugated: bool) -> ImageTexture:
	var size := 128
	var img := Image.create(size, size, false, Image.FORMAT_RGB8)
	for y in size:
		for x in size:
			var u := float(x) / size
			var v := float(y) / size
			# Grano fino de fibra
			var grain: float = (_hash(float(x), float(y)) - 0.5) * 0.05
			# Fibras largas horizontales
			var fiber: float = sin((v * 9.0 + _hash(floor(v * 22.0), 3.0) * 2.0) * TAU) * 0.012
			# Ondas del corrugado (verticales)
			var flute := 0.0
			if corrugated:
				flute = (0.5 + 0.5 * sin(u * TAU * 16.0)) * 0.085 - 0.02
				flute += (0.5 + 0.5 * sin(u * TAU * 16.0 + 1.2)) * 0.025
			# Manchas suaves de humedad/impresion
			var stain: float = sin((u * 2.0 + v * 1.3) * TAU) * sin((v * 2.4 - u * 0.8) * TAU) * 0.03
			var val: float = 0.90 + grain + fiber + flute + stain
			img.set_pixel(x, y, Color(val, val * 0.965, val * 0.915, 1.0))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


func _make_radial_tex() -> ImageTexture:
	var size := 64
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	for y in size:
		for x in size:
			var d := Vector2((x + 0.5) / size - 0.5, (y + 0.5) / size - 0.5).length() * 2.0
			var a: float = clampf(1.0 - d, 0.0, 1.0)
			a = pow(a, 1.5)
			img.set_pixel(x, y, Color(1.0, 1.0, 1.0, a))
	return ImageTexture.create_from_image(img)


func _make_sky_tex() -> ImageTexture:
	var w := 32
	var h := 256
	var img := Image.create(w, h, false, Image.FORMAT_RGB8)
	var stops: Array = [
		[0.0, Color("2f6d86")],
		[0.22, Color("5f95a2")],
		[0.46, Color("e08b79")],
		[0.68, Color("f6b27c")],
		[0.86, Color("fbd9a3")],
		[1.0, Color("fdecc9")],
	]
	for y in h:
		var t := float(y) / float(h - 1)
		var c: Color = stops[stops.size() - 1][1]
		for i in range(stops.size() - 1):
			if t >= stops[i][0] and t <= stops[i + 1][0]:
				var f: float = (t - stops[i][0]) / (stops[i + 1][0] - stops[i][0])
				c = (stops[i][1] as Color).lerp(stops[i + 1][1], f)
				break
		for x in w:
			var grain: float = (_hash(float(x), float(y)) - 0.5) * 0.035
			img.set_pixel(x, y, Color(c.r + grain, c.g + grain, c.b + grain, 1.0))
	return ImageTexture.create_from_image(img)


func _make_skyroof_tex() -> ImageTexture:
	# Techo de cielo para cuando se mira hacia arriba: mismo azul que el borde
	# superior de las paredes de cielo, aclarando hacia el cénit, con grano de papel.
	var size := 128
	var img := Image.create(size, size, false, Image.FORMAT_RGB8)
	var edge := Color("2f6d86")
	var mid := Color("4a8fa4")
	var top := Color("5fa3b4")
	for y in size:
		for x in size:
			var u := (float(x) + 0.5) / size * 2.0 - 1.0
			var v := (float(y) + 0.5) / size * 2.0 - 1.0
			var d: float = clampf(sqrt(u * u + v * v), 0.0, 1.0)
			var c: Color = mid.lerp(edge, smoothstep(0.35, 0.98, d))
			c = c.lerp(top, clampf(1.0 - d / 0.35, 0.0, 1.0) * 0.55)
			var grain: float = (_hash(float(x), float(y)) - 0.5) * 0.03
			var fiber: float = sin((float(x) * 0.22 + float(y) * 0.11)) * 0.01
			img.set_pixel(x, y, Color(c.r + grain + fiber, c.g + grain + fiber, c.b + grain + fiber, 1.0))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


func _make_hole_tex() -> ImageTexture:
	var size := 64
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	for y in size:
		for x in size:
			var p := Vector2((x + 0.5) / size - 0.5, (y + 0.5) / size - 0.5) * 2.0
			var d := p.length()
			var ang := atan2(p.y, p.x)
			var edge: float = 0.44 + 0.05 * sin(ang * 5.0 + 1.3) + 0.03 * sin(ang * 9.0)
			var col := Color(0, 0, 0, 0)
			if d < edge:
				col = Color(0.13, 0.075, 0.04, 1.0)
			elif d < edge + 0.16:
				var f := (d - edge) / 0.16
				col = Color(0.72, 0.55, 0.37, 1.0 - f)
			img.set_pixel(x, y, col)
	return ImageTexture.create_from_image(img)


# ---------------------------------------------------------------- Materiales
func board(tint: Color = KRAFT, opts: Dictionary = {}) -> ShaderMaterial:
	var outline: float = float(opts.get("outline", 0.014))
	var uv_scale: float = float(opts.get("uv", 1.0))
	var tex_name: String = str(opts.get("tex", "board"))
	var key := "board|%s|%s|%s|%s" % [tint.to_html(), outline, uv_scale, tex_name]
	if _mats.has(key):
		return _mats[key]
	var m := ShaderMaterial.new()
	m.shader = SHADER_BOARD
	m.set_shader_parameter("albedo_tex", tex(tex_name))
	m.set_shader_parameter("tint", tint)
	m.set_shader_parameter("uv_scale", uv_scale)
	if outline > 0.0:
		m.next_pass = _outline_mat(outline)
	_mats[key] = m
	return m


func cutout_mat(tint: Color, opts: Dictionary = {}) -> ShaderMaterial:
	var uv_scale: float = float(opts.get("uv", 1.0))
	var tex_name: String = str(opts.get("tex", "board"))
	var key := "cutout|%s|%s|%s" % [tint.to_html(), uv_scale, tex_name]
	if _mats.has(key):
		return _mats[key]
	var m := ShaderMaterial.new()
	m.shader = SHADER_CUTOUT
	m.set_shader_parameter("albedo_tex", tex(tex_name))
	m.set_shader_parameter("tint", tint)
	m.set_shader_parameter("uv_scale", uv_scale)
	_mats[key] = m
	return m


func _outline_mat(width: float) -> ShaderMaterial:
	var key := "outline|%s" % width
	if not _mats.has(key):
		var om := ShaderMaterial.new()
		om.shader = SHADER_OUTLINE
		om.set_shader_parameter("width", width)
		om.set_shader_parameter("color", INK)
		_mats[key] = om
	return _mats[key]


func flat(color: Color) -> StandardMaterial3D:
	var key := "flat|%s" % color.to_html()
	if not _mats.has(key):
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = color
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		_mats[key] = m
	return _mats[key]


func textured_unshaded(texture: Texture2D, color: Color = Color.WHITE) -> StandardMaterial3D:
	var key := "texun|%s|%s" % [texture.get_rid().get_id(), color.to_html()]
	if not _mats.has(key):
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_texture = texture
		m.albedo_color = color
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		_mats[key] = m
	return _mats[key]


func decal_mat(texture: Texture2D, color: Color = Color.WHITE) -> StandardMaterial3D:
	var key := "decal|%s|%s" % [texture.get_rid().get_id(), color.to_html()]
	if not _mats.has(key):
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_texture = texture
		m.albedo_color = color
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		_mats[key] = m
	return _mats[key]


func shadow_mat(alpha: float = 0.5) -> StandardMaterial3D:
	var key := "shadow|%s" % alpha
	if not _mats.has(key):
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_texture = tex("radial")
		m.albedo_color = Color(0.12, 0.07, 0.04, alpha)
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		_mats[key] = m
	return _mats[key]


# ---------------------------------------------------------------- Primitivas 3D
func box(size: Vector3, material: Material, pos: Vector3 = Vector3.ZERO, rot_deg: Vector3 = Vector3.ZERO, parent: Node3D = null, node_name: String = "") -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = material
	mi.position = pos
	mi.rotation_degrees = rot_deg
	if node_name != "":
		mi.name = node_name
	if parent != null:
		parent.add_child(mi)
	return mi


func cyl(radius: float, height: float, material: Material, pos: Vector3 = Vector3.ZERO, rot_deg: Vector3 = Vector3.ZERO, parent: Node3D = null, node_name: String = "", top_radius: float = -1.0, segments: int = 18) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = top_radius if top_radius >= 0.0 else radius
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = segments
	mesh.rings = 1
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = material
	mi.position = pos
	mi.rotation_degrees = rot_deg
	if node_name != "":
		mi.name = node_name
	if parent != null:
		parent.add_child(mi)
	return mi


func sphere(radius: float, material: Material, pos: Vector3 = Vector3.ZERO, parent: Node3D = null, node_name: String = "") -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = 18
	mesh.rings = 9
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = material
	mi.position = pos
	if node_name != "":
		mi.name = node_name
	if parent != null:
		parent.add_child(mi)
	return mi


func quad(size: Vector2, material: Material, pos: Vector3 = Vector3.ZERO, rot_deg: Vector3 = Vector3.ZERO, parent: Node3D = null, node_name: String = "") -> MeshInstance3D:
	var mesh := QuadMesh.new()
	mesh.size = size
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = material
	mi.position = pos
	mi.rotation_degrees = rot_deg
	if node_name != "":
		mi.name = node_name
	if parent != null:
		parent.add_child(mi)
	return mi


func blob_shadow(parent: Node3D, pos: Vector3, rx: float, rz: float, alpha: float = 0.45) -> MeshInstance3D:
	var mi := quad(Vector2(rx, rz), shadow_mat(alpha), pos, Vector3(-90, 0, 0), parent)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


func stamp(parent: Node3D, text: String, pos: Vector3, height: float = 0.28, color: Color = Color(0.25, 0.14, 0.08, 0.9), kind: String = "display") -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font = font(kind)
	l.font_size = 64
	l.pixel_size = height / 64.0
	l.modulate = color
	l.outline_size = 0
	l.shaded = false
	l.double_sided = false
	l.position = pos
	l.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	parent.add_child(l)
	return l


# ---------------------------------------------------------------- Formas 2D (para recortes)
func circle_points(radius: float, center: Vector2 = Vector2.ZERO, segments: int = 28) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in segments:
		var a: float = TAU * float(i) / float(segments)
		pts.append(center + Vector2(cos(a), sin(a)) * radius)
	return pts


func ellipse_points(center: Vector2, rx: float, ry: float, rot_deg: float = 0.0, segments: int = 20) -> PackedVector2Array:
	var pts := PackedVector2Array()
	var rot: float = deg_to_rad(rot_deg)
	for i in segments:
		var a: float = TAU * float(i) / float(segments)
		var p := Vector2(cos(a) * rx, sin(a) * ry).rotated(rot)
		pts.append(center + p)
	return pts


func rect_points(x0: float, y0: float, x1: float, y1: float) -> PackedVector2Array:
	return PackedVector2Array([Vector2(x0, y0), Vector2(x1, y0), Vector2(x1, y1), Vector2(x0, y1)])


func rotated_rect_points(center: Vector2, w: float, h: float, rot_deg: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for p in [Vector2(-w * 0.5, -h * 0.5), Vector2(w * 0.5, -h * 0.5), Vector2(w * 0.5, h * 0.5), Vector2(-w * 0.5, h * 0.5)]:
		pts.append(center + p.rotated(deg_to_rad(rot_deg)))
	return pts


func rounded_rect_points(x0: float, y0: float, x1: float, y1: float, r: float, corner_segments: int = 5) -> PackedVector2Array:
	var pts := PackedVector2Array()
	var corners: Array = [
		[Vector2(x1 - r, y0 + r), -PI * 0.5],
		[Vector2(x1 - r, y1 - r), 0.0],
		[Vector2(x0 + r, y1 - r), PI * 0.5],
		[Vector2(x0 + r, y0 + r), PI],
	]
	for c in corners:
		for i in corner_segments + 1:
			var a: float = c[1] + (PI * 0.5) * float(i) / float(corner_segments)
			pts.append(c[0] + Vector2(cos(a), sin(a)) * r)
	return pts


func hill_points(width: float, base_y: float, peaks: Array, samples: int = 44) -> PackedVector2Array:
	# peaks: [[x_centro, altura, radio], ...]
	var top := PackedVector2Array()
	var half: float = width * 0.5
	for i in samples + 1:
		var x: float = lerpf(-half, half, float(i) / float(samples))
		var y: float = 0.0
		for pk in peaks:
			var d: float = abs(x - float(pk[0])) / float(pk[2])
			if d < 1.0:
				y = max(y, float(pk[1]) * pow(cos(d * PI * 0.5), 0.85))
		top.append(Vector2(x, base_y + y))
	var pts := PackedVector2Array()
	pts.append_array(top)
	pts.append(Vector2(half, base_y - 2.0))
	pts.append(Vector2(-half, base_y - 2.0))
	return pts


func cloud_points(width: float) -> PackedVector2Array:
	# Nube de recortables: varias cupulas sobre una base plana
	var bumps: Array = [
		[-0.31, 0.00, 0.19],
		[-0.10, 0.09, 0.26],
		[0.15, 0.06, 0.23],
		[0.35, 0.00, 0.15],
	]
	var n := 30
	var pts := PackedVector2Array()
	for i in n + 1:
		var fx: float = lerpf(-0.5, 0.5, float(i) / float(n))
		var best := 0.0
		for b in bumps:
			var dx: float = fx - float(b[0])
			var r: float = float(b[2])
			if abs(dx) < r:
				best = max(best, float(b[1]) + sqrt(r * r - dx * dx))
		pts.append(Vector2(fx * width, best * width))
	for i in n + 1:
		var fx: float = lerpf(0.5, -0.5, float(i) / float(n))
		pts.append(Vector2(fx * width, -0.225 * width))
	return pts


# ---------------------------------------------------------------- Recortes 3D
func _polygon_mesh(points: PackedVector2Array, depth: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tris: PackedInt32Array = Geometry2D.triangulate_polygon(points)
	if tris.is_empty():
		# Poligono degenerado: abanico simple desde el centro
		var c := Vector2.ZERO
		for p in points:
			c += p
		c /= float(max(points.size(), 1))
		var fan := PackedVector2Array([c])
		fan.append_array(points)
		tris = Geometry2D.triangulate_polygon(fan)
		points = fan
	var hz: float = depth * 0.5
	# Area con signo para orientar las caras laterales
	var area := 0.0
	for i in points.size():
		var a: Vector2 = points[i]
		var b: Vector2 = points[(i + 1) % points.size()]
		area += a.x * b.y - b.x * a.y
	var sign_dir: float = 1.0 if area >= 0.0 else -1.0
	for i in range(0, tris.size(), 3):
		var a: Vector2 = points[tris[i]]
		var b: Vector2 = points[tris[i + 1]]
		var c: Vector2 = points[tris[i + 2]]
		for nz in [1.0, -1.0]:
			st.set_normal(Vector3(0, 0, nz))
			st.set_uv(a * 0.35)
			st.add_vertex(Vector3(a.x, a.y, hz * nz))
			st.set_uv(c * 0.35)
			st.add_vertex(Vector3(c.x, c.y, hz * nz))
			st.set_uv(b * 0.35)
			st.add_vertex(Vector3(b.x, b.y, hz * nz))
	# Laterales
	for i in points.size():
		var p: Vector2 = points[i]
		var q: Vector2 = points[(i + 1) % points.size()]
		var edge: Vector2 = q - p
		var nrm := Vector2(edge.y, -edge.x).normalized() * sign_dir
		var n3 := Vector3(nrm.x, nrm.y, 0.0)
		st.set_normal(n3)
		st.set_uv(p * 0.35)
		st.add_vertex(Vector3(p.x, p.y, hz))
		st.set_uv(q * 0.35)
		st.add_vertex(Vector3(q.x, q.y, hz))
		st.set_uv(q * 0.35)
		st.add_vertex(Vector3(q.x, q.y, -hz))
		st.set_normal(n3)
		st.set_uv(p * 0.35)
		st.add_vertex(Vector3(p.x, p.y, hz))
		st.set_uv(q * 0.35)
		st.add_vertex(Vector3(q.x, q.y, -hz))
		st.set_uv(p * 0.35)
		st.add_vertex(Vector3(p.x, p.y, -hz))
	return st.commit()


func _expanded_points(points: PackedVector2Array, grow: float) -> PackedVector2Array:
	var c := Vector2.ZERO
	for p in points:
		c += p
	c /= float(points.size())
	var out := PackedVector2Array()
	for p in points:
		var d: Vector2 = p - c
		if d.length() > 0.0001:
			out.append(p + d.normalized() * grow)
		else:
			out.append(p)
	return out


func _ring_mesh(outer: PackedVector2Array, inner: PackedVector2Array) -> ArrayMesh:
	# Anillo plano entre dos contornos del mismo numero de puntos (borde de recorte).
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n: int = mini(outer.size(), inner.size())
	st.set_normal(Vector3(0, 0, 1))
	for i in n:
		var j: int = (i + 1) % n
		var a: Vector2 = inner[i]
		var b: Vector2 = inner[j]
		var c: Vector2 = outer[j]
		var d: Vector2 = outer[i]
		st.set_uv(a * 0.35)
		st.add_vertex(Vector3(a.x, a.y, 0.0))
		st.set_uv(b * 0.35)
		st.add_vertex(Vector3(b.x, b.y, 0.0))
		st.set_uv(c * 0.35)
		st.add_vertex(Vector3(c.x, c.y, 0.0))
		st.set_uv(a * 0.35)
		st.add_vertex(Vector3(a.x, a.y, 0.0))
		st.set_uv(c * 0.35)
		st.add_vertex(Vector3(c.x, c.y, 0.0))
		st.set_uv(d * 0.35)
		st.add_vertex(Vector3(d.x, d.y, 0.0))
	return st.commit()


func cutout(points: PackedVector2Array, depth: float, tint: Color, pos: Vector3 = Vector3.ZERO, rot_deg: Vector3 = Vector3.ZERO, parent: Node3D = null, edge: float = 0.04, opts: Dictionary = {}) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = _polygon_mesh(points, depth)
	mi.material_override = cutout_mat(tint, opts)
	mi.position = pos
	mi.rotation_degrees = rot_deg
	if parent != null:
		parent.add_child(mi)
	if edge > 0.0:
		# Contorno de tinta SOLO como anillo alrededor del recorte: si fuera un
		# poligono relleno, la parte trasera del recorte se veria negra.
		var back := MeshInstance3D.new()
		back.mesh = _ring_mesh(_expanded_points(points, edge), points)
		back.material_override = flat(INK)
		back.position = Vector3(0, 0, -depth * 0.5 - 0.004)
		back.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.add_child(back)
	return mi


func ground_cutout(points_xz: PackedVector2Array, depth: float, tint: Color, y: float = 0.0, parent: Node3D = null, edge: float = 0.0, opts: Dictionary = {}) -> MeshInstance3D:
	var pts := PackedVector2Array()
	for p in points_xz:
		pts.append(Vector2(p.x, -p.y))
	return cutout(pts, depth, tint, Vector3(0.0, y - depth * 0.5, 0.0), Vector3(-90, 0, 0), parent, edge, opts)


# ---------------------------------------------------------------- Modelos reutilizables
func make_cloud(width: float, tint: Color = CREAM) -> Node3D:
	var root := Node3D.new()
	root.name = "Cloud"
	cutout(cloud_points(width), 0.22, tint, Vector3.ZERO, Vector3.ZERO, root, 0.07, {"tex": "paper"})
	return root


func make_pine(height: float, green: Color = OLIVE_DARK) -> Node3D:
	var root := Node3D.new()
	root.name = "Pine"
	var w: float = height * 0.46
	cutout(rect_points(-w * 0.09, 0.0, w * 0.09, height * 0.30), 0.10, KRAFT_DEEP, Vector3.ZERO, Vector3.ZERO, root, 0.03, {"tex": "paper"})
	for i in 3:
		var y0: float = height * (0.20 + 0.20 * float(i))
		var top: float = height * (0.55 + 0.22 * float(i))
		var half: float = w * (0.50 - 0.11 * float(i))
		var tri := PackedVector2Array([Vector2(-half, y0), Vector2(half, y0), Vector2(0.0, top)])
		cutout(tri, 0.12, green.lightened(0.08 * float(i)), Vector3(0, 0, 0.04 + 0.03 * float(i)), Vector3.ZERO, root, 0.04)
	return root


func bullseye(parent: Node3D, center: Vector3, radius: float, facing_z: float = 1.0) -> void:
	# Diana de carton: discos apilados hacia +Z (o -Z si facing_z < 0)
	var rings: Array = [
		[1.0, RED],
		[0.78, CREAM],
		[0.56, RED],
		[0.34, CREAM],
		[0.15, RED],
	]
	var z: float = 0.0
	for r in rings:
		var depth: float = 0.035
		var pts := circle_points(radius * float(r[0]), Vector2.ZERO, 32)
		cutout(pts, depth, r[1] as Color, center + Vector3(0, 0, z * facing_z), Vector3.ZERO, parent, 0.0 if z > 0.0 else 0.02, {"tex": "paper"})
		z += 0.028
		# el centro queda en center.z + z*facing_z: para facing_z negativo hay que espejar
		if facing_z < 0.0:
			pass


func make_target(variant: int = 0) -> Node3D:
	var root := Node3D.new()
	root.name = "Target"
	var is_teal: bool = variant % 2 == 0
	var uniform: Color = TEAL if is_teal else OLIVE
	var uniform_dark: Color = TEAL_DARK if is_teal else OLIVE_DARK
	var accent: Color = MUSTARD if variant % 3 != 2 else RED
	var pants: Color = Color("3f3c52") if is_teal else Color("51402f")

	# Piernas y botas
	for sx in [-0.16, 0.16]:
		_piece(root, rect_points(sx - 0.13, 0.12, sx + 0.13, 0.64), 0.10, pants, -0.02, 0.025)
		_piece(root, rounded_rect_points(sx - 0.18, 0.0, sx + 0.18, 0.17, 0.05, 3), 0.12, Color("3a2416"), 0.0, 0.028)
	# Torso
	var torso_pts := PackedVector2Array([Vector2(-0.34, 0.58), Vector2(0.34, 0.58), Vector2(0.46, 1.14), Vector2(0.35, 1.36), Vector2(-0.35, 1.36), Vector2(-0.46, 1.14)])
	_piece(root, torso_pts, 0.16, uniform, 0.0, 0.04)
	# Cinturon con hebilla
	_piece(root, rounded_rect_points(-0.37, 0.58, 0.37, 0.70, 0.03), 0.035, Color("3a2416"), 0.095, 0.02)
	_piece(root, rounded_rect_points(-0.08, 0.585, 0.08, 0.715, 0.02), 0.03, accent, 0.125, 0.015)
	# Hombreras
	_piece(root, rounded_rect_points(-0.49, 1.23, -0.30, 1.37, 0.04), 0.05, accent, 0.08, 0.022)
	_piece(root, rounded_rect_points(0.30, 1.23, 0.49, 1.37, 0.04), 0.05, accent, 0.08, 0.022)
	# Brazos en jarras
	_piece(root, PackedVector2Array([Vector2(-0.45, 1.26), Vector2(-0.65, 1.15), Vector2(-0.60, 0.72), Vector2(-0.40, 0.70), Vector2(-0.39, 1.08)]), 0.10, uniform_dark, 0.0, 0.035)
	_piece(root, PackedVector2Array([Vector2(0.45, 1.26), Vector2(0.65, 1.15), Vector2(0.60, 0.72), Vector2(0.40, 0.70), Vector2(0.39, 1.08)]), 0.10, uniform_dark, 0.0, 0.035)
	# Manos
	_piece(root, circle_points(0.085, Vector2(-0.50, 0.68), 18), 0.13, SKIN, 0.04, 0.025)
	_piece(root, circle_points(0.085, Vector2(0.50, 0.68), 18), 0.13, SKIN, 0.04, 0.025)
	# Escarapela-diana en el pecho
	_chest_bullseye(root, Vector2(0.0, 1.0), 0.17)
	# Cabeza y orejas
	_piece(root, circle_points(0.31, Vector2(0.0, 1.67), 30), 0.16, SKIN, 0.02, 0.04)
	_piece(root, circle_points(0.065, Vector2(-0.31, 1.64), 14), 0.10, SKIN, 0.0, 0.02)
	_piece(root, circle_points(0.065, Vector2(0.31, 1.64), 14), 0.10, SKIN, 0.0, 0.02)
	# Ojos
	for sx in [-0.115, 0.115]:
		_piece(root, circle_points(0.08, Vector2(sx, 1.70), 20), 0.03, WHITE, 0.10, 0.02)
		_piece(root, circle_points(0.036, Vector2(sx * 0.82, 1.692), 14), 0.03, INK, 0.13, 0.0)
		_piece(root, circle_points(0.013, Vector2(sx * 0.82 - 0.013, 1.707), 10), 0.02, WHITE, 0.15, 0.0)
	# Cejas enfadadas
	_piece(root, rotated_rect_points(Vector2(-0.118, 1.825), 0.21, 0.05, -17.0), 0.03, INK, 0.12, 0.015)
	_piece(root, rotated_rect_points(Vector2(0.118, 1.825), 0.21, 0.05, 17.0), 0.03, INK, 0.12, 0.015)
	# Nariz y bigote
	_piece(root, circle_points(0.052, Vector2(0.0, 1.625), 16), 0.06, Color("e79f70"), 0.12, 0.015)
	_piece(root, ellipse_points(Vector2(-0.078, 1.54), 0.105, 0.048, 14.0, 18), 0.03, INK, 0.12, 0.018)
	_piece(root, ellipse_points(Vector2(0.078, 1.54), 0.105, 0.048, -14.0, 18), 0.03, INK, 0.12, 0.018)
	# Casco
	var dome := PackedVector2Array()
	var seg := 24
	for i in seg + 1:
		var a: float = PI * float(i) / float(seg)
		dome.append(Vector2(cos(a) * 0.36, 1.75 + sin(a) * 0.31))
	_piece(root, dome, 0.14, accent, 0.05, 0.038)
	_piece(root, rounded_rect_points(-0.43, 1.72, 0.43, 1.81, 0.045), 0.18, accent.darkened(0.12), 0.07, 0.03)
	# Placa del casco
	_piece(root, circle_points(0.065, Vector2(0.0, 1.90), 18), 0.03, CREAM, 0.125, 0.018)
	_piece(root, circle_points(0.025, Vector2(0.0, 1.90), 12), 0.02, accent, 0.15, 0.0)
	return root


func make_person(style: Dictionary = {}) -> Node3D:
	# Personaje de carton configurable: objetivo VIP, doctor, chef, jardinero,
	# invitada, camarero, mensajero... Misma silueta que make_target (para que
	# las colisiones y el disparo funcionen igual) pero con ropa y accesorios.
	var root := Node3D.new()
	root.name = "Person"
	var suit: Color = style.get("suit", OLIVE)
	var suit_dark: Color = style.get("suit_dark", suit.darkened(0.2))
	var pants: Color = style.get("pants", Color("3f3c52"))
	var accent: Color = style.get("accent", MUSTARD)
	var skin: Color = style.get("skin", SKIN)
	var shirt: Color = style.get("shirt", CREAM)
	var hat: String = str(style.get("hat", "cap"))
	var hat_col: Color = style.get("hat_col", accent)
	var hair: Color = style.get("hair", Color("4a2f1e"))
	var long_coat: bool = bool(style.get("coat", false))
	var skirt: bool = bool(style.get("skirt", false))
	var tie: bool = bool(style.get("tie", false))
	var apron: Color = style.get("apron", Color(0, 0, 0, 0))
	var glasses: bool = bool(style.get("glasses", false))
	var beard: Color = style.get("beard", Color(0, 0, 0, 0))
	var mustache: bool = bool(style.get("mustache", true))
	var star: bool = bool(style.get("star", false))
	var sash: bool = bool(style.get("sash", false))
	var bag: bool = bool(style.get("bag", false))
	var scarf: bool = bool(style.get("scarf", false))
	var bowtie: bool = bool(style.get("bowtie", false))
	var mustache_col: Color = style.get("mustache_col", hair)

	# Piernas o falda
	if skirt:
		for sx in [-0.12, 0.12]:
			_piece(root, rect_points(sx - 0.07, 0.12, sx + 0.07, 0.46), 0.09, skin, -0.02, 0.02)
			_piece(root, rounded_rect_points(sx - 0.13, 0.0, sx + 0.13, 0.15, 0.045, 3), 0.11, Color("3a2416"), 0.0, 0.026)
		var skirt_pts := PackedVector2Array([Vector2(-0.25, 0.90), Vector2(0.25, 0.90), Vector2(0.50, 0.34), Vector2(0.42, 0.28), Vector2(-0.42, 0.28), Vector2(-0.50, 0.34)])
		_piece(root, skirt_pts, 0.18, suit, 0.0, 0.04)
		_piece(root, rounded_rect_points(-0.46, 0.25, 0.46, 0.34, 0.03, 3), 0.06, suit_dark, 0.08, 0.02)
	else:
		for sx in [-0.16, 0.16]:
			_piece(root, rect_points(sx - 0.13, 0.12, sx + 0.13, 0.64), 0.10, pants, -0.02, 0.025)
			_piece(root, rounded_rect_points(sx - 0.18, 0.0, sx + 0.18, 0.17, 0.05, 3), 0.12, Color("3a2416"), 0.0, 0.028)

	# Torso o abrigo largo
	if long_coat:
		var coat_pts := PackedVector2Array([Vector2(-0.34, 0.40), Vector2(0.34, 0.40), Vector2(0.46, 1.16), Vector2(0.35, 1.38), Vector2(-0.35, 1.38), Vector2(-0.46, 1.16)])
		_piece(root, coat_pts, 0.18, suit, 0.0, 0.04)
		_piece(root, PackedVector2Array([Vector2(-0.15, 1.37), Vector2(0.15, 1.37), Vector2(0.05, 0.80), Vector2(-0.05, 0.80)]), 0.035, shirt, 0.095, 0.016)
		_piece(root, PackedVector2Array([Vector2(-0.22, 1.36), Vector2(-0.05, 1.36), Vector2(-0.01, 0.96), Vector2(-0.16, 1.0)]), 0.03, suit_dark, 0.11, 0.015)
		_piece(root, PackedVector2Array([Vector2(0.22, 1.36), Vector2(0.05, 1.36), Vector2(0.01, 0.96), Vector2(0.16, 1.0)]), 0.03, suit_dark, 0.11, 0.015)
		for by in [0.58, 0.76, 0.94]:
			_piece(root, circle_points(0.026, Vector2(0.13, by), 10), 0.03, accent, 0.10, 0.0)
	else:
		var torso_pts := PackedVector2Array([Vector2(-0.33, 0.58), Vector2(0.33, 0.58), Vector2(0.46, 1.14), Vector2(0.35, 1.36), Vector2(-0.35, 1.36), Vector2(-0.46, 1.14)])
		_piece(root, torso_pts, 0.16, suit, 0.0, 0.04)
		_piece(root, PackedVector2Array([Vector2(-0.13, 1.36), Vector2(0.13, 1.36), Vector2(0.02, 1.05), Vector2(-0.02, 1.05)]), 0.03, shirt, 0.09, 0.015)
		if tie:
			_piece(root, PackedVector2Array([Vector2(-0.05, 1.31), Vector2(0.05, 1.31), Vector2(0.065, 1.05), Vector2(0.0, 0.94), Vector2(-0.065, 1.05)]), 0.025, accent, 0.11, 0.016)
		if bowtie:
			_piece(root, PackedVector2Array([Vector2(-0.005, 1.29), Vector2(-0.13, 1.35), Vector2(-0.13, 1.23)]), 0.025, accent, 0.115, 0.015)
			_piece(root, PackedVector2Array([Vector2(0.005, 1.29), Vector2(0.13, 1.35), Vector2(0.13, 1.23)]), 0.025, accent, 0.115, 0.015)
			_piece(root, circle_points(0.035, Vector2(0.0, 1.29), 12), 0.03, accent, 0.125, 0.012)
		_piece(root, rounded_rect_points(-0.37, 0.58, 0.37, 0.70, 0.03), 0.035, Color("3a2416"), 0.095, 0.02)
		_piece(root, rounded_rect_points(-0.075, 0.585, 0.075, 0.715, 0.02), 0.03, accent, 0.125, 0.015)

	# Delantal, banda y estrella de VIP
	if apron.a > 0.01:
		var ap := Color(apron.r, apron.g, apron.b, 1.0)
		_piece(root, PackedVector2Array([Vector2(-0.25, 1.13), Vector2(0.25, 1.13), Vector2(0.31, 0.46), Vector2(-0.31, 0.46)]), 0.05, ap, 0.092, 0.022)
		_piece(root, rounded_rect_points(-0.16, 0.60, 0.16, 0.74, 0.04), 0.025, ap.darkened(0.16), 0.135, 0.014)
	if sash:
		_piece(root, rotated_rect_points(Vector2(0.0, 0.98), 0.14, 1.02, 38.0), 0.035, accent, 0.095, 0.022)
	if star:
		_piece(root, star_points(0.12, 0.058, 5, 0.0, Vector2(0.21, 1.17)), 0.035, accent, 0.14, 0.018)
		_piece(root, circle_points(0.04, Vector2(0.21, 1.17), 10), 0.03, CREAM, 0.155, 0.0)

	# Brazos, puños y manos
	_piece(root, PackedVector2Array([Vector2(-0.45, 1.26), Vector2(-0.65, 1.15), Vector2(-0.60, 0.72), Vector2(-0.40, 0.70), Vector2(-0.39, 1.08)]), 0.10, suit_dark, 0.0, 0.035)
	_piece(root, PackedVector2Array([Vector2(0.45, 1.26), Vector2(0.65, 1.15), Vector2(0.60, 0.72), Vector2(0.40, 0.70), Vector2(0.39, 1.08)]), 0.10, suit_dark, 0.0, 0.035)
	_piece(root, rounded_rect_points(-0.62, 0.70, -0.42, 0.80, 0.03), 0.075, shirt, 0.055, 0.018)
	_piece(root, rounded_rect_points(0.42, 0.70, 0.62, 0.80, 0.03), 0.075, shirt, 0.055, 0.018)
	_piece(root, circle_points(0.085, Vector2(-0.50, 0.68), 18), 0.13, skin, 0.04, 0.025)
	_piece(root, circle_points(0.085, Vector2(0.50, 0.68), 18), 0.13, skin, 0.04, 0.025)
	if bag:
		_piece(root, rotated_rect_points(Vector2(0.18, 1.0), 0.075, 0.8, 52.0), 0.025, Color("5a3a22"), 0.10, 0.014)
		_piece(root, rounded_rect_points(0.44, 0.54, 0.80, 0.86, 0.05, 3), 0.12, Color("7a4a2a"), 0.02, 0.03)
		_piece(root, rounded_rect_points(0.44, 0.70, 0.80, 0.78, 0.025, 2), 0.035, accent, 0.09, 0.012)

	# Pelo trasero (si lleva sombrero), cuello y cabeza
	if hat != "none":
		_piece(root, rounded_rect_points(-0.34, 1.56, 0.34, 1.82, 0.12, 4), 0.10, hair, -0.04, 0.03)
	_piece(root, rounded_rect_points(-0.12, 1.34, 0.12, 1.50, 0.04, 2), 0.10, skin.darkened(0.06), 0.01, 0.02)
	if scarf:
		_piece(root, PackedVector2Array([Vector2(-0.22, 1.40), Vector2(0.22, 1.40), Vector2(0.0, 1.20)]), 0.06, accent, 0.085, 0.022)
	_piece(root, circle_points(0.31, Vector2(0.0, 1.67), 30), 0.16, skin, 0.02, 0.04)
	_piece(root, circle_points(0.065, Vector2(-0.31, 1.64), 14), 0.10, skin, 0.0, 0.02)
	_piece(root, circle_points(0.065, Vector2(0.31, 1.64), 14), 0.10, skin, 0.0, 0.02)
	if beard.a > 0.01:
		_piece(root, ellipse_points(Vector2(0.0, 1.42), 0.28, 0.33, 0.0, 22), 0.10, beard, 0.075, 0.032)
	if glasses:
		for sx in [-0.118, 0.118]:
			_piece(root, circle_points(0.132, Vector2(sx, 1.70), 22), 0.03, Color("c9952e"), 0.082, 0.022)
		_piece(root, rounded_rect_points(-0.04, 1.685, 0.04, 1.72, 0.012, 2), 0.03, Color("c9952e"), 0.082, 0.012)
	for sx in [-0.115, 0.115]:
		_piece(root, circle_points(0.08, Vector2(sx, 1.70), 20), 0.03, WHITE, 0.10, 0.02)
		_piece(root, circle_points(0.036, Vector2(sx * 0.82, 1.692), 14), 0.03, INK, 0.13, 0.0)
		_piece(root, circle_points(0.013, Vector2(sx * 0.82 - 0.013, 1.707), 10), 0.02, WHITE, 0.15, 0.0)
	_piece(root, rotated_rect_points(Vector2(-0.118, 1.825), 0.21, 0.05, -10.0), 0.03, hair, 0.12, 0.015)
	_piece(root, rotated_rect_points(Vector2(0.118, 1.825), 0.21, 0.05, 10.0), 0.03, hair, 0.12, 0.015)
	_piece(root, circle_points(0.052, Vector2(0.0, 1.625), 16), 0.06, Color("e79f70"), 0.12, 0.015)
	if mustache:
		_piece(root, ellipse_points(Vector2(-0.082, 1.548), 0.115, 0.052, 14.0, 18), 0.03, mustache_col, 0.12, 0.02)
		_piece(root, ellipse_points(Vector2(0.082, 1.548), 0.115, 0.052, -14.0, 18), 0.03, mustache_col, 0.12, 0.02)
		if bool(style.get("handlebar", false)):
			_piece(root, circle_points(0.045, Vector2(-0.185, 1.57), 12), 0.03, mustache_col, 0.12, 0.016)
			_piece(root, circle_points(0.045, Vector2(0.185, 1.57), 12), 0.03, mustache_col, 0.12, 0.016)
	else:
		_piece(root, rounded_rect_points(-0.06, 1.505, 0.06, 1.535, 0.014, 2), 0.03, Color("8a3a2a"), 0.115, 0.012)

	# Sombreros / tocados
	match hat:
		"fedora":
			_piece(root, ellipse_points(Vector2(0.0, 1.86), 0.60, 0.13, -4.0, 26), 0.14, hat_col, 0.045, 0.036)
			_piece(root, rounded_rect_points(-0.35, 1.84, 0.35, 2.20, 0.10, 4), 0.16, hat_col, 0.06, 0.04)
			_piece(root, ellipse_points(Vector2(0.0, 2.16), 0.13, 0.036, 0.0, 14), 0.03, hat_col.darkened(0.22), 0.145, 0.014)
			_piece(root, rounded_rect_points(-0.35, 1.86, 0.35, 1.98, 0.03, 2), 0.04, accent, 0.145, 0.022)
		"toque":
			_piece(root, rounded_rect_points(-0.29, 1.84, 0.29, 1.97, 0.04, 3), 0.12, Color("fffaf0"), 0.06, 0.03)
			_piece(root, rounded_rect_points(-0.25, 1.94, 0.25, 2.28, 0.06, 3), 0.14, Color("fffaf0"), 0.055, 0.036)
			for px in [-0.21, 0.0, 0.21]:
				_piece(root, circle_points(0.165, Vector2(px, 2.30), 18), 0.14, Color("fffaf0"), 0.07, 0.03)
			_piece(root, rounded_rect_points(-0.25, 1.88, 0.25, 1.93, 0.02, 2), 0.03, Color("d8cdb8"), 0.135, 0.0)
		"straw":
			_piece(root, ellipse_points(Vector2(0.0, 1.86), 0.66, 0.15, 0.0, 26), 0.12, hat_col, 0.045, 0.034)
			_piece(root, rounded_rect_points(-0.27, 1.85, 0.27, 2.16, 0.08, 4), 0.14, hat_col, 0.06, 0.036)
			_piece(root, rounded_rect_points(-0.27, 1.86, 0.27, 1.96, 0.025, 2), 0.035, accent, 0.135, 0.018)
		"sunhat":
			_piece(root, ellipse_points(Vector2(0.0, 1.86), 0.70, 0.17, -5.0, 28), 0.12, hat_col, 0.04, 0.034)
			_piece(root, rounded_rect_points(-0.28, 1.87, 0.28, 2.13, 0.09, 4), 0.14, hat_col, 0.06, 0.036)
			_piece(root, rounded_rect_points(-0.28, 1.87, 0.28, 1.98, 0.025, 2), 0.04, accent, 0.135, 0.02)
			_piece(root, circle_points(0.075, Vector2(0.22, 1.97), 14), 0.04, accent, 0.155, 0.018)
		"cap":
			_piece(root, rounded_rect_points(-0.33, 1.85, 0.33, 2.12, 0.14, 4), 0.15, hat_col, 0.06, 0.038)
			_piece(root, rounded_rect_points(-0.42, 1.82, 0.34, 1.93, 0.05, 3), 0.10, hat_col.darkened(0.16), 0.115, 0.03)
			_piece(root, circle_points(0.045, Vector2(0.0, 2.12), 12), 0.04, accent, 0.14, 0.018)
		"mirror":
			_piece(root, rounded_rect_points(-0.33, 1.86, 0.33, 1.94, 0.03, 2), 0.07, Color("4a3a2c"), 0.06, 0.022)
			_piece(root, circle_points(0.135, Vector2(0.0, 1.96), 20), 0.05, Color("2a180e"), 0.10, 0.02)
			_piece(root, circle_points(0.105, Vector2(0.0, 1.96), 20), 0.05, Color("d7e2de"), 0.115, 0.0)
			_piece(root, circle_points(0.035, Vector2(-0.035, 1.99), 10), 0.03, WHITE, 0.14, 0.0)
		_:
			_piece(root, ellipse_points(Vector2(0.0, 1.86), 0.33, 0.17, 0.0, 20), 0.10, hair, 0.03, 0.03)
	return root


func make_briefcase(tint: Color = Color("7a4a2a")) -> Node3D:
	# Maletin de carton con refuerzos dorados (objetivo de la mision 2).
	var root := Node3D.new()
	root.name = "Briefcase"
	var gold := Color("f4b53f")
	var dark := tint.darkened(0.28)
	var light := tint.lightened(0.10)
	# Asa
	_piece(root, rect_points(-0.15, 0.58, -0.09, 0.74), 0.07, dark, 0.0, 0.02)
	_piece(root, rect_points(0.09, 0.58, 0.15, 0.74), 0.07, dark, 0.0, 0.02)
	_piece(root, rounded_rect_points(-0.17, 0.70, 0.17, 0.78, 0.035, 3), 0.08, dark, 0.0, 0.022)
	# Cuerpo
	_piece(root, rounded_rect_points(-0.44, 0.0, 0.44, 0.60, 0.08, 4), 0.26, tint, 0.0, 0.045)
	_piece(root, rounded_rect_points(-0.26, 0.0, -0.20, 0.60, 0.02, 2), 0.05, dark, 0.075, 0.016)
	_piece(root, rounded_rect_points(0.20, 0.0, 0.26, 0.60, 0.02, 2), 0.05, dark, 0.075, 0.016)
	# Esquinas y broches dorados
	for sx in [-0.44, 0.44]:
		for sy in [0.0, 0.60]:
			var cx: float = sx + (-0.075 if sx < 0.0 else 0.075)
			var cy: float = sy + (0.065 if sy < 0.01 else -0.065)
			_piece(root, rounded_rect_points(cx - 0.10, cy - 0.065, cx + 0.10, cy + 0.065, 0.03, 2), 0.04, gold, 0.085, 0.02)
	for bx in [-0.23, 0.23]:
		_piece(root, rounded_rect_points(bx - 0.055, 0.47, bx + 0.055, 0.57, 0.018, 2), 0.04, gold, 0.095, 0.018)
	# Bolsillo frontal y placa
	_piece(root, rounded_rect_points(-0.24, 0.10, 0.24, 0.36, 0.05, 3), 0.05, light, 0.09, 0.022)
	_piece(root, rounded_rect_points(-0.17, 0.40, 0.17, 0.50, 0.025, 2), 0.035, gold, 0.10, 0.016)
	var lbl := Label3D.new()
	lbl.text = "CONFIDENCIAL"
	lbl.font = font("ui")
	lbl.font_size = 34
	lbl.pixel_size = 0.00155
	lbl.modulate = CREAM
	lbl.outline_modulate = INK
	lbl.outline_size = 12
	lbl.shaded = false
	lbl.position = Vector3(0.0, 0.45, 0.125)
	root.add_child(lbl)
	return root


func _piece(root: Node3D, pts: PackedVector2Array, depth: float, tint: Color, z_off: float, edge: float) -> void:
	var opts: Dictionary = {"tex": "paper"} if tint in [CREAM, WHITE, RED, INK, SKIN] else {}
	cutout(pts, depth, tint, Vector3(0.0, 0.0, z_off), Vector3.ZERO, root, edge, opts)


func _chest_bullseye(root: Node3D, c: Vector2, r: float) -> void:
	var rings: Array = [[1.0, RED], [0.76, CREAM], [0.52, RED], [0.28, CREAM]]
	var z: float = 0.088
	for ring in rings:
		_piece(root, circle_points(r * float(ring[0]), c, 24), 0.025, ring[1] as Color, z, 0.016)
		z += 0.012


func make_crate(size: Vector3, tint: Color = KRAFT, label_text: String = "", label_height: float = 0.26) -> Node3D:
	# Origen en la base central de la caja.
	var root := Node3D.new()
	root.name = "Crate"
	box(size, board(tint, {"uv": 1.0}), Vector3(0.0, size.y * 0.5, 0.0), Vector3.ZERO, root)
	# Cinta adhesiva: tapa, frente y dorso
	var tape := board(Color("f7e7c4"), {"tex": "paper", "outline": 0.0})
	box(Vector3(size.x * 1.012, 0.018, size.z * 0.2), tape, Vector3(0.0, size.y + 0.006, 0.0), Vector3.ZERO, root)
	box(Vector3(size.x * 0.2, size.y * 0.55, 0.014), tape, Vector3(0.0, size.y * 0.70, size.z * 0.5 + 0.005), Vector3.ZERO, root)
	box(Vector3(size.x * 0.2, size.y * 0.55, 0.014), tape, Vector3(0.0, size.y * 0.70, -size.z * 0.5 - 0.005), Vector3.ZERO, root)
	if label_text != "":
		var l := stamp(root, label_text, Vector3(0.0, size.y * 0.36, size.z * 0.5 + 0.012), label_height)
		l.modulate = Color(0.24, 0.13, 0.07, 0.92)
		var l2 := stamp(root, label_text, Vector3(0.0, size.y * 0.36, -size.z * 0.5 - 0.012), label_height)
		l2.modulate = Color(0.24, 0.13, 0.07, 0.92)
		l2.rotation_degrees.y = 180.0
	return root


func add_crate(parent: Node3D, pos: Vector3, size: Vector3, tint: Color = KRAFT, label_text: String = "", rot_y: float = 0.0) -> Node3D:
	var c := make_crate(size, tint, label_text)
	c.position = pos
	c.rotation_degrees.y = rot_y
	parent.add_child(c)
	return c


# ---------------------------------------------------------------- Estilos de interfaz
func panel_style(bg: Color, border: Color = INK, bw: int = 4, radius: int = 18, shadow: bool = true, shadow_size: int = 8, shadow_offset: Vector2 = Vector2(0, 5)) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(bw)
	s.set_corner_radius_all(radius)
	if shadow:
		s.shadow_color = Color(0.07, 0.04, 0.02, 0.38)
		s.shadow_size = shadow_size
		s.shadow_offset = shadow_offset
	s.anti_aliasing = true
	return s


func label(text: String, size: int, color: Color = INK, kind: String = "ui", outline: int = 0, outline_color: Color = INK, shadow_color: Color = Color(0, 0, 0, 0), shadow_offset: Vector2 = Vector2(0, 3)) -> Label:
	var l := Label.new()
	l.text = text
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_override("font", font(kind))
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	if outline > 0:
		l.add_theme_color_override("font_outline_color", outline_color)
		l.add_theme_constant_override("outline_size", outline)
	if shadow_color.a > 0.0:
		l.add_theme_color_override("font_shadow_color", shadow_color)
		l.add_theme_constant_override("shadow_offset_x", int(shadow_offset.x))
		l.add_theme_constant_override("shadow_offset_y", int(shadow_offset.y))
	return l


func style_box(bg: Color, shadow_size: int = 6, shadow_offset: Vector2 = Vector2(0, 5), radius: int = 18, bw: int = 5) -> StyleBoxFlat:
	var s := panel_style(bg, INK, bw, radius, true, shadow_size, shadow_offset)
	s.content_margin_left = 26.0
	s.content_margin_right = 26.0
	s.content_margin_top = 12.0
	s.content_margin_bottom = 14.0
	return s


func button(text: String, bg: Color, fg: Color = CREAM, font_size: int = 42, kind: String = "display", min_size: Vector2 = Vector2(430, 92)) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = min_size
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.add_theme_font_override("font", font(kind))
	b.add_theme_font_size_override("font_size", font_size)
	b.add_theme_stylebox_override("normal", style_box(bg, 7, Vector2(0, 6)))
	b.add_theme_stylebox_override("hover", style_box(bg.lightened(0.07), 7, Vector2(0, 6)))
	b.add_theme_stylebox_override("pressed", style_box(bg.darkened(0.14), 2, Vector2(0, 2)))
	b.add_theme_stylebox_override("disabled", style_box(Color("8d7c6a"), 2, Vector2(0, 2)))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	b.add_theme_color_override("font_color", fg)
	b.add_theme_color_override("font_hover_color", fg)
	b.add_theme_color_override("font_pressed_color", fg)
	b.add_theme_color_override("font_focus_color", fg)
	b.add_theme_color_override("font_disabled_color", Color(0.95, 0.9, 0.82, 0.7))
	b.add_theme_color_override("font_outline_color", INK)
	b.add_theme_constant_override("outline_size", 8)
	b.add_theme_color_override("font_shadow_color", Color(0.05, 0.03, 0.01, 0.35))
	b.add_theme_constant_override("shadow_offset_x", 0)
	b.add_theme_constant_override("shadow_offset_y", 3)
	return b


func round_button(text: String, bg: Color, diameter: int = 120, font_size: int = 26, fg: Color = CREAM) -> Button:
	var b := button(text, bg, fg, font_size, "display", Vector2(diameter, diameter))
	var s := panel_style(bg, INK, 5, diameter / 2, true, 8, Vector2(0, 6))
	s.content_margin_left = 6.0
	s.content_margin_right = 6.0
	s.set_corner_radius_all(diameter / 2)
	for slot in ["normal", "hover", "pressed", "disabled"]:
		var sb: StyleBoxFlat = s.duplicate()
		if slot == "hover":
			sb.bg_color = bg.lightened(0.07)
		elif slot == "pressed":
			sb.bg_color = bg.darkened(0.14)
			sb.shadow_size = 2
			sb.shadow_offset = Vector2(0, 2)
		elif slot == "disabled":
			sb.bg_color = Color("8d7c6a")
			sb.shadow_size = 2
			sb.shadow_offset = Vector2(0, 2)
		b.add_theme_stylebox_override(slot, sb)
	return b


func full_rect(c: Control) -> void:
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	c.offset_left = 0.0
	c.offset_top = 0.0
	c.offset_right = 0.0
	c.offset_bottom = 0.0


func vignette_layer(parent: Node, color: Color = Color(0.12, 0.06, 0.03, 0.55), strength: float = 1.0) -> CanvasLayer:
	var layer := CanvasLayer.new()
	layer.layer = 1
	parent.add_child(layer)
	var rect := TextureRect.new()
	rect.texture = tex("radial")
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_SCALE
	rect.modulate = Color(color.r, color.g, color.b, color.a * strength)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	full_rect(rect)
	layer.add_child(rect)
	return layer


# ---------------------------------------------------------------- Extras del diorama
func spaced_font(kind: String = "ui", spacing: int = 3) -> FontVariation:
	var key := "spaced|%s|%d" % [kind, spacing]
	if not _fonts.has(key):
		var fv := FontVariation.new()
		fv.base_font = font(kind)
		fv.spacing_glyph = spacing
		_fonts[key] = fv
	return _fonts[key]


func _build_extra_tex(name: String) -> Texture2D:
	match name:
		"tape":
			return _make_tape_tex()
		"corrugated":
			return _make_corrugated_tex()
		"ring":
			return _make_ring_tex()
	return null


func _make_tape_tex() -> ImageTexture:
	# Cinta adhesiva de papel: rectangulo claro con bordes dentados y brillo suave.
	var w := 96
	var h := 34
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for y in h:
		for x in w:
			var edge := 2.0 + absf(_hash(float(y), 3.0) - 0.5) * 5.0
			var a := 1.0
			if x < edge or x > w - edge:
				a = 0.0
			var col := Color(0.985, 0.93, 0.80)
			var n := (_hash(float(x), float(y)) - 0.5) * 0.05
			col = Color(col.r + n, col.g + n, col.b + n)
			# linea de brillo horizontal
			var gloss: float = exp(-pow((float(y) / h - 0.28) / 0.09, 2.0)) * 0.16
			col = col.lightened(gloss)
			if y < 2 or y > h - 3:
				col = col.darkened(0.10)
			img.set_pixel(x, y, Color(col.r, col.g, col.b, a * 0.86))
	return ImageTexture.create_from_image(img)


func _make_corrugated_tex() -> ImageTexture:
	# Borde de carton ondulado (tira vertical de 24 px de ancho).
	var w := 24
	var h := 64
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for y in h:
		for x in w:
			var col := Color(0.62, 0.40, 0.20, 1.0)
			var wave: float = sin(float(y) / h * TAU * 4.0)
			var band: float = wave * 0.5 + 0.5
			var dist: float = absf(float(x) / w - 0.5) * 2.0
			if dist < 0.82:
				col = Color(0.86, 0.64, 0.39).darkened(band * 0.28)
			img.set_pixel(x, y, col)
	return ImageTexture.create_from_image(img)


func make_tin_can(accent: Color, height: float = 0.34, radius: float = 0.15) -> Node3D:
	var root := Node3D.new()
	root.name = "TinCan"
	cyl(radius, height, board(CREAM, {"tex": "paper", "outline": 0.016}), Vector3(0, 0, 0), Vector3.ZERO, root, "Body", -1.0, 16)
	cyl(radius + 0.007, height * 0.46, board(accent, {"tex": "paper", "outline": 0.0}), Vector3(0, 0.01, 0), Vector3.ZERO, root, "Band", -1.0, 16)
	cyl(radius + 0.012, 0.035, board(KRAFT_LIGHT, {"tex": "paper", "outline": 0.013}), Vector3(0, height * 0.5, 0), Vector3.ZERO, root, "RimTop", -1.0, 16)
	cyl(radius + 0.012, 0.035, board(KRAFT_LIGHT, {"tex": "paper", "outline": 0.013}), Vector3(0, -height * 0.5, 0), Vector3.ZERO, root, "RimBottom", -1.0, 16)
	return root


func make_can_decor(parent: Node3D, pos: Vector3, accent: Color, scale_k: float = 1.0) -> Node3D:
	# Lata de conserva decorativa apoyada en pos (base en pos.y)
	var can := make_tin_can(accent, 0.3 * scale_k, 0.13 * scale_k)
	can.position = pos + Vector3(0.0, 0.15 * scale_k, 0.0)
	parent.add_child(can)
	return can


func make_windmill(height: float = 2.5) -> Node3D:
	var root := Node3D.new()
	root.name = "Windmill"
	var w: float = height * 0.44
	# Torre de carton (ligeramente mas estrecha arriba) y puerta
	cutout(PackedVector2Array([Vector2(-w * 0.50, 0.0), Vector2(w * 0.50, 0.0), Vector2(w * 0.34, height * 0.70), Vector2(-w * 0.34, height * 0.70)]), 0.14, KRAFT_LIGHT, Vector3.ZERO, Vector3.ZERO, root, 0.05, {"tex": "paper"})
	cutout(PackedVector2Array([Vector2(-w * 0.40, height * 0.68), Vector2(w * 0.40, height * 0.68), Vector2(0.0, height * 0.92)]), 0.18, RED, Vector3(0, 0, 0.03), Vector3.ZERO, root, 0.05, {"tex": "paper"})
	cutout(rounded_rect_points(-w * 0.11, 0.02, w * 0.11, height * 0.26, 0.05, 3), 0.03, KRAFT_DEEP, Vector3(0, 0, 0.085), Vector3.ZERO, root, 0.025, {"tex": "paper"})
	cutout(circle_points(w * 0.075, Vector2(0, height * 0.44), 14), 0.03, INK, Vector3(0, 0, 0.085), Vector3.ZERO, root, 0.02)
	# Aspas
	var rotor := Node3D.new()
	rotor.name = "Rotor"
	rotor.position = Vector3(0.0, height * 0.72, 0.16)
	root.add_child(rotor)
	for i in 4:
		var arm := Node3D.new()
		arm.rotation_degrees.z = 90.0 * float(i)
		rotor.add_child(arm)
		cutout(rect_points(0.0, -0.035, height * 0.62, 0.035), 0.05, KRAFT_DEEP, Vector3.ZERO, Vector3.ZERO, arm, 0.03)
		cutout(PackedVector2Array([Vector2(height * 0.16, 0.035), Vector2(height * 0.60, 0.035), Vector2(height * 0.60, height * 0.24), Vector2(height * 0.30, height * 0.20), Vector2(height * 0.16, height * 0.10)]), 0.04, CREAM, Vector3(0, 0, -0.02), Vector3.ZERO, arm, 0.035, {"tex": "paper"})
	cutout(circle_points(0.10, Vector2.ZERO, 16), 0.10, RED, Vector3(0, 0, 0.04), Vector3.ZERO, rotor, 0.035)
	cutout(circle_points(0.04, Vector2.ZERO, 12), 0.04, CREAM, Vector3(0, 0, 0.10), Vector3.ZERO, rotor, 0.0)
	return root


func make_sniper(palette: Dictionary = {}) -> Node3D:
	# Franco de carton mirando a la IZQUIERDA (-X). Origen en los pies.
	# Devuelve la raiz; el rifle cuelga de "Rifle" (para el retroceso).
	var root := Node3D.new()
	root.name = "Sniper"
	var pants: Color = palette.get("pants", Color("7d5a38"))
	var jacket: Color = palette.get("jacket", Color("6f8f4c"))
	var jacket_dark: Color = palette.get("jacket_dark", Color("506b38"))
	var boot: Color = palette.get("boot", Color("3c2718"))
	var hat: Color = palette.get("hat", TEAL)
	var hat_dark: Color = palette.get("hat_dark", TEAL_DARK)
	var scarf: Color = palette.get("scarf", RED)
	var scarf_dark: Color = palette.get("scarf_dark", RED_DARK)
	var pack: Color = palette.get("pack", KRAFT_DARK)
	var roll: Color = palette.get("roll", TEAL)

	# Botas
	_cut(root, rounded_rect_points(-0.42, 0.0, -0.04, 0.22, 0.07, 3), 0.16, boot, 0.0, 0.035)
	_cut(root, rounded_rect_points(0.06, 0.0, 0.44, 0.22, 0.07, 3), 0.16, boot, 0.0, 0.035)
	# Piernas
	_cut(root, PackedVector2Array([Vector2(-0.37, 0.18), Vector2(-0.05, 0.18), Vector2(-0.02, 0.95), Vector2(-0.35, 0.96)]), 0.16, pants, 0.0, 0.035)
	_cut(root, PackedVector2Array([Vector2(0.05, 0.18), Vector2(0.40, 0.18), Vector2(0.38, 0.95), Vector2(0.04, 0.95)]), 0.16, pants, 0.0, 0.035)
	# Rodilleras
	_cut(root, rounded_rect_points(-0.30, 0.50, -0.08, 0.64, 0.04, 3), 0.03, KRAFT_LIGHT, 0.085, 0.022, {"tex": "paper"})
	_cut(root, rounded_rect_points(0.08, 0.50, 0.32, 0.64, 0.04, 3), 0.03, KRAFT_LIGHT, 0.085, 0.022, {"tex": "paper"})
	# Mochila con manta enrollada
	_cut(root, rounded_rect_points(0.36, 0.98, 0.72, 1.50, 0.09, 4), 0.16, pack, -0.06, 0.04)
	_cut(root, rounded_rect_points(0.40, 1.02, 0.52, 1.46, 0.03, 3), 0.03, KRAFT_DEEP, -0.13, 0.022, {"tex": "paper"})
	_cut(root, rounded_rect_points(0.30, 1.47, 0.78, 1.66, 0.09, 4), 0.18, roll, -0.05, 0.035, {"tex": "paper"})
	_cut(root, rotated_rect_points(Vector2(0.40, 1.565), 0.05, 0.20, 8.0), 0.03, hat_dark if roll == hat else roll.darkened(0.18), -0.15, 0.0)
	_cut(root, rotated_rect_points(Vector2(0.62, 1.565), 0.05, 0.20, -10.0), 0.03, hat_dark if roll == hat else roll.darkened(0.18), -0.15, 0.0)

	# Torso (cazadora)
	var torso := PackedVector2Array([Vector2(-0.38, 0.86), Vector2(0.36, 0.86), Vector2(0.45, 1.42), Vector2(0.32, 1.66), Vector2(-0.30, 1.66), Vector2(-0.46, 1.42)])
	_cut(root, torso, 0.22, jacket, 0.0, 0.042)
	# Solapas y bolsillos
	_cut(root, PackedVector2Array([Vector2(-0.46, 1.42), Vector2(-0.30, 1.66), Vector2(-0.12, 1.52), Vector2(-0.22, 1.30)]), 0.04, jacket_dark, 0.12, 0.025)
	_cut(root, rounded_rect_points(-0.34, 0.98, -0.10, 1.16, 0.03, 3), 0.035, jacket_dark, 0.115, 0.025)
	_cut(root, rounded_rect_points(-0.34, 1.12, -0.10, 1.17, 0.02, 2), 0.03, KRAFT_LIGHT, 0.13, 0.018, {"tex": "paper"})
	# Cinturon
	_cut(root, rounded_rect_points(-0.40, 0.84, 0.40, 0.97, 0.03, 3), 0.035, INK, 0.10, 0.025)
	_cut(root, rounded_rect_points(-0.12, 0.82, 0.12, 0.99, 0.03, 3), 0.03, MUSTARD, 0.13, 0.02, {"tex": "paper"})

	# Bufanda roja con cola al viento
	var scarf_tail := PackedVector2Array([Vector2(0.18, 1.62), Vector2(0.58, 1.80), Vector2(0.76, 1.72), Vector2(0.62, 1.64), Vector2(0.84, 1.50), Vector2(0.62, 1.50), Vector2(0.26, 1.56)])
	_cut(root, scarf_tail, 0.10, scarf, -0.02, 0.035, {"tex": "paper"})
	_cut(root, rounded_rect_points(-0.36, 1.56, 0.30, 1.76, 0.09, 4), 0.16, scarf, 0.06, 0.04, {"tex": "paper"})
	_cut(root, rotated_rect_points(Vector2(0.04, 1.66), 0.05, 0.16, -14.0), 0.03, scarf_dark, 0.15, 0.0)

	# Cabeza
	_cut(root, circle_points(0.315, Vector2(-0.06, 1.98), 30), 0.20, SKIN, 0.04, 0.042)
	_cut(root, circle_points(0.070, Vector2(0.245, 1.95), 14), 0.12, SKIN, 0.03, 0.03)
	# Gorro de punto teal
	var dome := PackedVector2Array()
	for i in 25:
		var a: float = PI * float(i) / 24.0
		dome.append(Vector2(-0.06 + cos(a) * 0.36, 2.06 + sin(a) * 0.33))
	_cut(root, dome, 0.18, hat, 0.06, 0.042, {"tex": "paper"})
	_cut(root, rounded_rect_points(-0.44, 2.00, 0.33, 2.17, 0.07, 4), 0.20, hat_dark, 0.09, 0.035, {"tex": "paper"})
	_cut(root, circle_points(0.115, Vector2(-0.04, 2.46), 16), 0.15, CREAM, 0.07, 0.035, {"tex": "paper"})
	# Ojos mirando a la izquierda
	_cut(root, ellipse_points(Vector2(-0.185, 1.995), 0.105, 0.088, 0.0, 20), 0.03, WHITE, 0.15, 0.022)
	_cut(root, circle_points(0.047, Vector2(-0.232, 1.985), 14), 0.03, INK, 0.18, 0.0)
	_cut(root, circle_points(0.016, Vector2(-0.247, 2.005), 10), 0.02, WHITE, 0.20, 0.0)
	_cut(root, ellipse_points(Vector2(0.055, 1.99), 0.075, 0.07, 0.0, 18), 0.03, WHITE, 0.15, 0.022)
	_cut(root, circle_points(0.038, Vector2(0.028, 1.982), 14), 0.03, INK, 0.18, 0.0)
	# Ceja decidida y sonrisa
	_cut(root, rotated_rect_points(Vector2(-0.165, 2.115), 0.24, 0.052, -14.0), 0.03, INK, 0.17, 0.018)
	_cut(root, rotated_rect_points(Vector2(-0.215, 1.835), 0.15, 0.032, 10.0), 0.03, INK, 0.16, 0.016)
	# Nariz y colorete
	_cut(root, circle_points(0.062, Vector2(-0.40, 1.925), 14), 0.06, Color("eda87c"), 0.14, 0.022)
	_cut(root, ellipse_points(Vector2(0.10, 1.87), 0.085, 0.05, -8.0, 16), 0.03, Color("e79a72"), 0.145, 0.0)
	# Oreja interna
	_cut(root, circle_points(0.032, Vector2(0.25, 1.945), 10), 0.03, Color("e09a70"), 0.085, 0.0)

	# Rifle (hijo de un pivote en el hombro). Apunta hacia -X con +16 grados de
	# elevacion. La rotacion de 164 grados deja el eje local +Y mirando hacia
	# abajo, asi que en el espacio local del rifle la mira va en -Y y las manos
	# en +Y (debajo del canon).
	var rifle := Node3D.new()
	rifle.name = "Rifle"
	rifle.position = Vector3(0.02, 1.42, 0.18)
	rifle.rotation_degrees.z = 164.0
	root.add_child(rifle)
	var wood := Color("8a5a33")
	var metal := Color("3d2c22")
	# Culata
	cutout(PackedVector2Array([Vector2(-0.46, 0.10), Vector2(0.05, 0.085), Vector2(0.05, -0.085), Vector2(-0.46, -0.13), Vector2(-0.52, -0.06), Vector2(-0.52, 0.04)]), 0.12, wood, Vector3.ZERO, Vector3.ZERO, rifle, 0.035)
	cutout(rounded_rect_points(-0.56, -0.12, -0.47, 0.10, 0.03, 3), 0.14, INK, Vector3(0, 0, 0.01), Vector3.ZERO, rifle, 0.02)
	# Cajon de mecanismos y guardamanos
	cutout(rounded_rect_points(0.0, -0.08, 0.52, 0.08, 0.03, 3), 0.14, metal, Vector3(0, 0, 0.03), Vector3.ZERO, rifle, 0.03)
	cutout(rounded_rect_points(0.46, -0.085, 1.02, 0.075, 0.04, 3), 0.13, wood, Vector3(0, 0, 0.02), Vector3.ZERO, rifle, 0.032)
	# Canon
	cutout(rect_points(0.98, -0.042, 1.50, 0.042), 0.11, metal, Vector3(0, 0, 0.03), Vector3.ZERO, rifle, 0.03)
	cutout(rounded_rect_points(1.44, -0.065, 1.58, 0.065, 0.025, 3), 0.13, INK, Vector3(0, 0, 0.04), Vector3.ZERO, rifle, 0.025)
	# Mira de tubo, montada encima del canon
	cutout(rounded_rect_points(0.16, -0.225, 0.60, -0.085, 0.06, 4), 0.13, KRAFT_DARK, Vector3(0, 0, 0.05), Vector3.ZERO, rifle, 0.032)
	cutout(rounded_rect_points(0.22, -0.20, 0.52, -0.11, 0.04, 3), 0.03, KRAFT_LIGHT, Vector3(0, 0, 0.115), Vector3.ZERO, rifle, 0.02, {"tex": "paper"})
	cutout(circle_points(0.055, Vector2(0.585, -0.155), 14), 0.03, MUSTARD, Vector3(0, 0, 0.12), Vector3.ZERO, rifle, 0.025, {"tex": "paper"})
	cutout(rect_points(0.24, -0.10, 0.31, -0.07), 0.10, INK, Vector3(0, 0, 0.04), Vector3.ZERO, rifle, 0.0)
	cutout(rect_points(0.46, -0.10, 0.53, -0.07), 0.10, INK, Vector3(0, 0, 0.04), Vector3.ZERO, rifle, 0.0)
	# Manos y mangas (hijas del rifle para que acompanen el retroceso).
	# Sujetan el arma por debajo: manga y mano adelantada, y mano del gatillo.
	cutout(PackedVector2Array([Vector2(0.86, 0.20), Vector2(0.72, 0.03), Vector2(0.08, 0.04), Vector2(0.04, 0.25)]), 0.13, jacket, Vector3(0, 0, 0.02), Vector3.ZERO, rifle, 0.04)
	cutout(circle_points(0.14, Vector2(0.80, 0.11), 16), 0.14, SKIN, Vector3(0, 0, 0.10), Vector3.ZERO, rifle, 0.03)
	cutout(PackedVector2Array([Vector2(0.18, 0.05), Vector2(0.15, 0.25), Vector2(-0.14, 0.26), Vector2(-0.10, 0.05)]), 0.13, jacket_dark, Vector3(0, 0, 0.01), Vector3.ZERO, rifle, 0.04)
	cutout(circle_points(0.095, Vector2(0.10, 0.13), 16), 0.14, SKIN, Vector3(0, 0, 0.105), Vector3.ZERO, rifle, 0.03)
	# Punto de salida de la bala (marca vacia)
	var muzzle := Node3D.new()
	muzzle.name = "Muzzle"
	muzzle.position = Vector3(1.62, 0.0, 0.04)
	rifle.add_child(muzzle)
	return root


func _cut(root: Node3D, pts: PackedVector2Array, depth: float, tint: Color, z_off: float, edge: float, opts: Dictionary = {}) -> MeshInstance3D:
	var o := opts.duplicate()
	if not o.has("tex"):
		var flat_like: bool = tint in [CREAM, WHITE, RED, INK, SKIN, WHITE]
		if flat_like and tint != SKIN:
			o["tex"] = "paper"
	return cutout(pts, depth, tint, Vector3(0.0, 0.0, z_off), Vector3.ZERO, root, edge, o)


func _make_ring_tex() -> ImageTexture:
	# Anillo blanco con borde suave (para ondas de impacto).
	var size := 96
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	for y in size:
		for x in size:
			var d := Vector2((x + 0.5) / size - 0.5, (y + 0.5) / size - 0.5).length() * 2.0
			var band: float = 0.80
			var w: float = 0.085
			var a: float = clampf(1.0 - absf(d - band) / w, 0.0, 1.0)
			a = smoothstep(0.0, 1.0, a)
			# segundo anillo interior fino
			var a2: float = clampf(1.0 - absf(d - (band - 0.17)) / (w * 0.45), 0.0, 1.0)
			a = maxf(a, a2 * 0.7)
			img.set_pixel(x, y, Color(1.0, 1.0, 1.0, a))
	return ImageTexture.create_from_image(img)


func star_points(outer: float, inner: float, n: int = 10, rot: float = 0.0, center: Vector2 = Vector2.ZERO) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in n * 2:
		var a: float = rot + TAU * float(i) / float(n * 2)
		var r: float = outer if i % 2 == 0 else inner
		pts.append(center + Vector2(cos(a), sin(a)) * r)
	return pts
