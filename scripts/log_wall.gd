extends RefCounted
class_name LogWall
## A straight log wall, built whole: unbroken horizontal courses of low-poly logs over a dark core, cut cleanly round its openings,
## each opening framed in timber, with a plank wainscot where asked. Nothing ends mid-wall; walls meet only at the room's corners.
##
## A wall runs along x ("along_x", standing at z = `at`) or along z (at x = `at`), from `u0` to `u1`. An opening is a Rect2 in
## (along, height): the same rect makes the hole, its frame and (in Shop) its glass, so they can't drift apart.

const COURSE := 0.268                ## from one log's middle to the next
const FIRST := 0.11                  ## the lowest log's middle
const HALF_H := 0.147                ## a log's half height (they bed into each other)
const HALF_D := 0.1                  ## and half depth: the wall's faces stand this far from its middle
const HEIGHT := 2.95
const SIDES := 10
const TINT := Color(0.64, 0.6, 0.57)  ## the bark toned to the kit's aged wood

static var _bark: StandardMaterial3D
static var _board: StandardMaterial3D
static var _core: StandardMaterial3D
static var _frame: StandardMaterial3D

static func _materials() -> void:
	if _bark != null:
		return
	_bark = StandardMaterial3D.new()
	_bark.albedo_texture = load("res://assets/shop/log_bark.png") as Texture2D
	_bark.albedo_color = TINT
	_bark.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	_bark.vertex_color_use_as_albedo = true               ## each log shaded toward where it beds on the next
	_bark.roughness = 0.85
	_board = _bark.duplicate() as StandardMaterial3D
	_board.vertex_color_use_as_albedo = false
	_board.albedo_color = TINT * Color(0.92, 0.9, 0.88)
	_core = StandardMaterial3D.new()
	_core.albedo_color = Color(0.14, 0.09, 0.06)
	_core.roughness = 1.0
	_frame = _board.duplicate() as StandardMaterial3D
	_frame.albedo_color = TINT * Color(0.82, 0.74, 0.66)

static func _point(along_x: bool, u: float, y: float, d: float, at: float) -> Vector3:
	return Vector3(u, y, at + d) if along_x else Vector3(at + d, y, u)

static func _box(root: Node3D, along_x: bool, at: float, u0: float, u1: float, y0: float, y1: float, d0: float, d1: float, m: Material) -> void:
	if u1 - u0 < 0.005 or y1 - y0 < 0.005:
		return
	var a := _point(along_x, u0, y0, d0, at)
	var b := _point(along_x, u1, y1, d1, at)
	Shop._box(root, (a + b) * 0.5, (b - a).abs(), m)

## One log from u0 to u1, its middle at height y, `ry` half high.
static func _log(root: Node3D, along_x: bool, at: float, u0: float, u1: float, y: float, ry: float, shift: float) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ring: Array = []
	for i in SIDES + 1:
		var a := TAU * i / SIDES
		var shade := 0.34 + 0.78 * pow(absf(cos(a)), 0.8)
		ring.append([sin(a) * ry, cos(a) * HALF_D, Vector2(sin(a) / maxf(ry, 0.001), cos(a) / HALF_D).normalized(), float(i) / SIDES, shade])
	var vert := func(u: float, r: Array) -> void:
		var n: Vector2 = r[2]
		st.set_normal(Vector3(0, n.x, n.y) if along_x else Vector3(n.y, n.x, 0))
		st.set_uv(Vector2((u + shift) / 2.4, r[3]))
		var s: float = r[4]
		st.set_color(Color(s, s, s))
		st.add_vertex(_point(along_x, u, y + float(r[0]), float(r[1]), at))
	for i in SIDES:
		var p: Array = ring[i]
		var q: Array = ring[i + 1]
		var quad := [[u0, p], [u1, p], [u1, q], [u0, p], [u1, q], [u0, q]]
		if along_x:                                          ## (wound so the outside faces show)
			quad = [[u0, p], [u1, q], [u1, p], [u0, p], [u0, q], [u1, q]]
		for c: Array in quad:
			vert.call(c[0], c[1])
	for end: Array in [[u0, -1.0], [u1, 1.0]]:             ## the sawn ends, seen where the logs cross at the cabin's corners
		var n := Vector3(end[1], 0, 0) if along_x else Vector3(0, 0, end[1])
		for i in SIDES:
			var tri := [ring[i], ring[i + 1]]
			if (end[1] > 0.0) != along_x:
				tri.reverse()
			st.set_normal(n)
			st.set_uv(Vector2(0.5, 0.5))
			st.set_color(Color(1.35, 1.2, 1.0))
			st.add_vertex(_point(along_x, end[0], y, 0.0, at))
			for r: Array in tri:
				st.set_normal(n)
				st.set_uv(Vector2(0.52, 0.52))
				st.set_color(Color(0.9, 0.8, 0.68))
				st.add_vertex(_point(along_x, end[0], y + float(r[0]), float(r[1]), at))
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = _bark
	root.add_child(mi)

## The parts of [y0, y1] left free by the openings that span `u`.
static func _free(y0: float, y1: float, u: float, openings: Array) -> Array:
	var out: Array = [[y0, y1]]
	for o: Rect2 in openings:
		if u <= o.position.x or u >= o.end.x:
			continue
		var next: Array = []
		for s: Array in out:
			if o.end.y <= s[0] or o.position.y >= s[1]:
				next.append(s)
				continue
			if o.position.y > s[0]:
				next.append([s[0], o.position.y])
			if o.end.y < s[1]:
				next.append([o.end.y, s[1]])
		out = next
	return out

## Builds the wall under `root`. `inside` (+1 or -1) is which way the room lies, across the wall; `wainscot` panels that face.
static func build(root: Node3D, name: String, along_x: bool, at: float, u0: float, u1: float, openings: Array, inside: float, wainscot: bool) -> Node3D:
	_materials()
	var wall := Node3D.new()
	wall.name = name
	root.add_child(wall)
	var cuts: Array = [u0, u1]
	for o: Rect2 in openings:
		cuts.append(clampf(o.position.x, u0, u1))
		cuts.append(clampf(o.end.x, u0, u1))
	cuts.sort()
	for i in cuts.size() - 1:
		var a: float = cuts[i]
		var b: float = cuts[i + 1]
		if b - a < 0.005:
			continue
		var mid := (a + b) * 0.5
		for s: Array in _free(0.0, HEIGHT, mid, openings):
			_box(wall, along_x, at, maxf(a, u0 + 0.22), minf(b, u1 - 0.22), s[0], s[1], -0.04, 0.04, _core)
		var y := FIRST
		var k := 0
		while y - HALF_H < HEIGHT - 0.05:
			for s: Array in _free(y - HALF_H, minf(y + HALF_H, HEIGHT), mid, openings):
				if s[1] - s[0] > 0.035:
					_log(wall, along_x, at, a, b, (s[0] + s[1]) * 0.5, (s[1] - s[0]) * 0.5, k * 0.37)
			y += COURSE
			k += 1
	for o: Rect2 in openings:
		var j := 0.09
		var d := HALF_D + 0.025
		var sill := o.position.y > 0.05
		var bottom := o.position.y if sill else 0.0
		# Cover the cut logs without leaving the inner jamb faces on the
		# same planes as their end caps when both materials are two-sided.
		var inset := 0.003
		_box(wall, along_x, at, o.position.x - j, o.position.x + inset, bottom, o.end.y, -d, d, _frame)
		_box(wall, along_x, at, o.end.x - inset, o.end.x + j, bottom, o.end.y, -d, d, _frame)
		_box(wall, along_x, at, o.position.x - j - 0.04, o.end.x + j + 0.04, o.end.y, o.end.y + 0.11, -d - 0.01, d + 0.01, _frame)
		if sill:
			_box(wall, along_x, at, o.position.x - j - 0.05, o.end.x + j + 0.05, o.position.y - 0.075, o.position.y, -d - 0.05, d + 0.05, _frame)
	if wainscot:
		var face := inside * HALF_D
		var from := u0 + 0.3                                   ## (inside the room only)
		var n := maxi(1, roundi((u1 - u0 - 0.6) / 0.17))
		var w := (u1 - u0 - 0.6) / n
		for i in n:
			var a := from + w * i
			_box(wall, along_x, at, a + 0.004, a + w - 0.004, 0.0, 0.82, minf(face - inside * 0.02, face + inside * 0.018), maxf(face - inside * 0.02, face + inside * 0.018), _board)
		_box(wall, along_x, at, u0 + 0.3, u1 - 0.3, 0.82, 0.875, minf(face - inside * 0.02, face + inside * 0.034), maxf(face - inside * 0.02, face + inside * 0.034), _frame)
	return wall
