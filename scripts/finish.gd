extends RefCounted
class_name Finish
## Surfaces for the shop's fittings, made in code (no new art): aged brass, display glass, a worked bench top's scratches and stains,
## the green restoration mat, painted metal, and a bevelled block. Small pixel textures, drawn once and shared.

static var _made := {}

static func _noise_image(w: int, h: int, base: Color, spread: float, specks: float, seed_value: int) -> Image:
	var r := RandomNumberGenerator.new()
	r.seed = seed_value
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for y in h:
		for x in w:
			var k := 1.0 + r.randf_range(-spread, spread)
			var c := Color(base.r * k, base.g * k, base.b * k, base.a)
			if r.randf() < specks:
				c = Color(c.r * 0.6, c.g * 0.58, c.b * 0.55, c.a)
			img.set_pixel(x, y, c)
	return img

static func _blot(img: Image, at: Vector2, radius: float, tint: Color, strength: float) -> void:
	for y in range(maxi(0, int(at.y - radius)), mini(img.get_height(), int(at.y + radius) + 1)):
		for x in range(maxi(0, int(at.x - radius)), mini(img.get_width(), int(at.x + radius) + 1)):
			var d := Vector2(x, y).distance_to(at) / radius
			if d < 1.0:
				var c := img.get_pixel(x, y)
				var k := strength * (1.0 - d * d)
				img.set_pixel(x, y, Color(lerpf(c.r, tint.r, k), lerpf(c.g, tint.g, k), lerpf(c.b, tint.b, k), maxf(c.a, tint.a * k)))

static func _mat_from(img: Image, rough: float, metal: float, triplanar: float) -> StandardMaterial3D:
	img.generate_mipmaps()
	var m := StandardMaterial3D.new()
	m.albedo_texture = ImageTexture.create_from_image(img)
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	m.roughness = rough
	m.metallic = metal
	if triplanar > 0.0:
		m.uv1_triplanar = true
		m.uv1_world_triplanar = true
		m.uv1_scale = Vector3.ONE * triplanar
	return m

## Brown-gold brass, tarnished in patches.
static func brass() -> StandardMaterial3D:
	if not _made.has("brass"):
		var img := _noise_image(48, 48, Color(0.48, 0.36, 0.19), 0.07, 0.015, 11)
		for p: Array in [[Vector2(9, 12), 11.0], [Vector2(34, 30), 13.0], [Vector2(20, 41), 8.0]]:
			_blot(img, p[0], p[1], Color(0.3, 0.22, 0.12), 0.45)
		_made["brass"] = _mat_from(img, 0.44, 0.55, 5.0)
	return _made["brass"]

## The dark of old joints and fittings.
static func joint() -> StandardMaterial3D:
	if not _made.has("joint"):
		_made["joint"] = _mat_from(_noise_image(16, 16, Color(0.17, 0.12, 0.08), 0.15, 0.1, 3), 0.6, 0.45, 8.0)
	return _made["joint"]

## Painted metal, rubbed through here and there.
static func enamel(base: Color, seed_value: int) -> StandardMaterial3D:
	var key := "enamel%d" % seed_value
	if not _made.has(key):
		var img := _noise_image(48, 48, base, 0.08, 0.02, seed_value)
		var r := RandomNumberGenerator.new()
		r.seed = seed_value
		for i in 14:
			_blot(img, Vector2(r.randf() * 48, r.randf() * 48), r.randf_range(1.0, 3.5), Color(0.28, 0.22, 0.16), 0.8)
		_made[key] = _mat_from(img, 0.5, 0.25, 6.0)
	return _made[key]

## The tool board's pale pressed board.
static func board() -> StandardMaterial3D:
	if not _made.has("board"):
		var img := _noise_image(64, 64, Color(0.5, 0.41, 0.27), 0.06, 0.012, 61)
		_blot(img, Vector2(14, 50), 15.0, Color(0.36, 0.28, 0.18), 0.5)
		_made["board"] = _mat_from(img, 0.9, 0.0, 3.0)
	return _made["board"]

## The shop's counter wood, darkened: a working bench, not a sales counter.
static func bench_wood(tone: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = load("res://assets/shop/counter_wood.png") as Texture2D
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3.ONE * 2.2
	m.albedo_color = tone
	m.roughness = 0.82
	return m

## Scratches, rings and oil stains over the bench top (see-through but for the marks).
static func wear() -> StandardMaterial3D:
	if not _made.has("wear"):
		var img := Image.create(160, 220, false, Image.FORMAT_RGBA8)
		img.fill(Color(0.1, 0.06, 0.03, 0.0))
		var r := RandomNumberGenerator.new()
		r.seed = 77
		for i in 9:
			_blot(img, Vector2(r.randf() * 160, r.randf() * 220), r.randf_range(5.0, 17.0), Color(0.07, 0.04, 0.02, 0.5), 0.9)
		for i in 120:
			var p := Vector2(r.randf() * 160, r.randf() * 220)
			var d := Vector2.from_angle(r.randfn(0.2, 0.7))
			var light := r.randf() < 0.55
			var c := Color(0.75, 0.55, 0.36, r.randf_range(0.18, 0.4)) if light else Color(0.06, 0.03, 0.02, r.randf_range(0.3, 0.55))
			for s in r.randi_range(3, 18):
				var q := p + d * s
				if q.x >= 0 and q.y >= 0 and q.x < 160 and q.y < 220:
					img.set_pixelv(Vector2i(q), c)
		var m := _mat_from(img, 0.8, 0.0, 0.0)
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_made["wear"] = m
	return _made["wear"]

## The shop's mats (the bench's green one, the counter's red one): woven, a stitched binding, rubbed corners, a few old marks
## away from the middle. `w` x `h` pixels, at the bench mat's grain (about 243 to the metre), so the binding is the same width on both.
static func mat_cloth(w: int = 112, h: int = 104, base: Color = Color(0.075, 0.19, 0.125)) -> StandardMaterial3D:
	var key := "mat %dx%d %s" % [w, h, base.to_html()]
	if not _made.has(key):
		var img := _noise_image(w, h, base, 0.09, 0.0, 21)
		var green := base.g > base.r                     ## (the corners rub pale and the old marks sit darker, in the cloth's own hue)
		for y in h:
			for x in w:
				var c := img.get_pixel(x, y)
				var k := 1.07 if (x + y) % 2 == 0 else 0.93
				c = Color(c.r * k, c.g * k, c.b * k)
				var edge := mini(mini(x, y), mini(w - 1 - x, h - 1 - y))
				if edge < 6:
					c = Color(c.r * 0.55, c.g * 0.55, c.b * 0.55)
				if edge == 4 and (x + y) / 3 % 2 == 0:
					c = Color(0.62, 0.55, 0.36)
				img.set_pixel(x, y, c)
		for p: Vector2 in [Vector2(3, 3), Vector2(w - 4, 4), Vector2(4, h - 4), Vector2(w - 3, h - 3)]:
			_blot(img, p, 11.0, Color(0.3, 0.32, 0.22) if green else base.lerp(Color(0.62, 0.4, 0.3), 0.6), 0.65)
		var to := Vector2(w / 112.0, h / 104.0)
		for p: Array in [[Vector2(20, 82), 9.0, Color(0.05, 0.08, 0.05)], [Vector2(92, 18), 7.0, Color(0.16, 0.15, 0.07)], [Vector2(88, 86), 5.0, Color(0.04, 0.06, 0.05)]]:
			_blot(img, (p[0] as Vector2) * to, p[1] * minf(1.0, minf(to.x, to.y) + 0.25), p[2] if green else base.darkened(0.55), 0.6)
		_made[key] = _mat_from(img, 0.97, 0.0, 0.0)
	return _made[key]

static func glass() -> ShaderMaterial:
	if not _made.has("glass"):
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/pane.gdshader") as Shader
		_made["glass"] = m
	return _made["glass"]

## One sheet of glass (a single surface), `size` across and high, facing along `out`.
static func pane(root: Node3D, at: Vector3, size: Vector2, out: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = size
	mi.mesh = q
	mi.material_override = glass()
	mi.position = at
	mi.rotation.y = atan2(out.x, out.z)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)
	return mi

## A block from `lo` to `hi` with its edges chamfered by `c`.
static func bevel(root: Node3D, lo: Vector3, hi: Vector3, c: float, m: Material) -> MeshInstance3D:
	var half := (hi - lo) * 0.5
	var pts := PackedVector3Array()
	for sx: float in [-1.0, 1.0]:
		for sy: float in [-1.0, 1.0]:
			for sz: float in [-1.0, 1.0]:
				var s := Vector3(sx, sy, sz)
				for a in 3:                                  ## at each corner, a point on each of its three faces
					var p := half - Vector3(c, c, c)
					p[a] = half[a]
					pts.append(p * s)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var face := func(ids: Array) -> void:
		var mid := Vector3.ZERO
		for i: int in ids:
			mid += pts[i]
		mid /= ids.size()
		var n := mid.normalized()
		var u := (pts[ids[0]] - mid).normalized()
		var v := n.cross(u)
		ids.sort_custom(func(a: int, b: int) -> bool:
			return atan2((pts[a] - mid).dot(v), (pts[a] - mid).dot(u)) > atan2((pts[b] - mid).dot(v), (pts[b] - mid).dot(u)))
		var flat: Vector3 = (pts[ids[1]] - pts[ids[0]]).cross(pts[ids[2]] - pts[ids[0]]).normalized()
		if flat.dot(n) < 0.0:
			flat = -flat
		for k in range(1, ids.size() - 1):
			for i: int in [ids[0], ids[k], ids[k + 1]]:
				st.set_normal(flat)
				st.add_vertex(pts[i])
	var idx := func(sx: int, sy: int, sz: int, a: int) -> int:
		return ((sx * 4 + sy * 2 + sz) * 3) + a
	for a in 3:                                               ## the six faces
		for s in 2:
			var ids: Array = []
			for i in 2:
				for j in 2:
					var k := [i, j]
					k.insert(a, s)
					ids.append(idx.call(k[0], k[1], k[2], a))
			face.call(ids)
	for a in 3:                                               ## the twelve edges
		var o := [0, 1, 2]
		o.erase(a)
		for i in 2:
			for j in 2:
				var ids: Array = []
				for t in 2:
					var k := [0, 0, 0]
					k[a] = t
					k[o[0]] = i
					k[o[1]] = j
					ids.append(idx.call(k[0], k[1], k[2], o[0]))
					ids.append(idx.call(k[0], k[1], k[2], o[1]))
				face.call(ids)
	for sx in 2:                                              ## the eight corners
		for sy in 2:
			for sz in 2:
				face.call([idx.call(sx, sy, sz, 0), idx.call(sx, sy, sz, 1), idx.call(sx, sy, sz, 2)])
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = m
	mi.position = (lo + hi) * 0.5
	root.add_child(mi)
	return mi

## Draws every solid surface under `root` from both sides. The web build compiles a separate graphics program for each way a
## surface is drawn, while the player waits; the Meshy models already come two-sided and the shop's own pieces didn't, which made
## two of nearly everything. A closed solid looks the same either way.
static func both_sides(root: Node) -> void:
	for n in root.find_children("*", "MeshInstance3D", true, false):
		var m := n as MeshInstance3D
		if m.mesh == null:
			continue
		for i in m.mesh.get_surface_count():
			var mat := m.get_active_material(i) as BaseMaterial3D
			if mat != null and mat.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED and mat.cull_mode == BaseMaterial3D.CULL_BACK:
				mat.cull_mode = BaseMaterial3D.CULL_DISABLED
