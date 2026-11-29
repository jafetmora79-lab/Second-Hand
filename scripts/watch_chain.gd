extends Node3D
class_name WatchChain
## A watch chain of separate links, hung from the bow and left to physics: points kept a link apart (position-based Verlet), pulled
## down by gravity in the world, pushed out of the watch case, and resting on whatever surface it is told lies under it. The links are
## one shared mesh drawn together (one draw call); the T-bar hangs on the end. It runs at a fixed step, so it behaves the same at any
## frame rate, and sleeps once it hangs still and the watch isn't moving.
## Its node sits at the anchor inside the model; the points are kept in the world, so the chain lags when the watch is turned.

const STEP := 1.0 / 90.0                   ## the simulation's fixed step
const MAX_STEPS := 6                       ## per frame: a long hitch is dropped, not caught up
const GRAVITY := 3.2                       ## metres a second squared, at the size the piece is shown (slower than life reads better)
const DAMP := 0.975                        ## of the speed kept each step: swings die away
const ITERATIONS := 14
const SLEEP_AFTER := 45                    ## still steps before it stops working

var length := 0.9                          ## model units
var count := 30
var case_radius := 0.31                    ## model units: the case the links keep out of (a flat drum about the front axis)
var case_half := 0.075
var floor_y := -INF                        ## a world height the chain can't pass (the mat, the shelf, the bench)
var item: Dictionary = {}                  ## the watch: its grime and a copy's tint colour the chain
var _shade := -1.0

var _p := PackedVector3Array()             ## world points, [0] at the anchor
var _q := PackedVector3Array()             ## ...a step ago
var _links: MultiMeshInstance3D
var _bar: MultiMeshInstance3D               ## (a batch of one, so nothing takes the chain's end for a part of the case)
var _mat: StandardMaterial3D
var _clock := 0.0
var _still := 0
var _scale := 1.0
var _last := Transform3D()
var _floor_seen := -INF
var _base := Color(0.8, 0.74, 0.64)
var _tarnish := Color(0.26, 0.2, 0.15)

func _ready() -> void:
	_mat = StandardMaterial3D.new()
	_mat.albedo_color = _base
	_mat.metallic = 0.35
	_mat.roughness = 0.45
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = _link_mesh()
	mm.instance_count = count
	_links = MultiMeshInstance3D.new()
	_links.name = "Links"
	_links.multimesh = mm
	_links.material_override = _mat
	_links.top_level = true
	add_child(_links)
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.016
	cyl.bottom_radius = 0.016
	cyl.height = 0.11
	cyl.radial_segments = 8
	cyl.rings = 0
	var one := MultiMesh.new()
	one.transform_format = MultiMesh.TRANSFORM_3D
	one.mesh = cyl
	one.instance_count = 1
	_bar = MultiMeshInstance3D.new()
	_bar.name = "TBar"
	_bar.multimesh = one
	_bar.material_override = _mat
	_bar.top_level = true
	add_child(_bar)

## One link, one unit long along y: an oval loop of square wire.
func _link_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 12
	var path: Array = []
	for i in n:
		var a := TAU * float(i) / float(n)
		path.append(Vector3(cos(a) * 0.33, sin(a) * 0.72, 0))
	var ring := func(i: int) -> Array:
		var p: Vector3 = path[i % n]
		var tan: Vector3 = ((path[(i + 1) % n] as Vector3) - (path[(i + n - 1) % n] as Vector3)).normalized()
		var side := tan.cross(Vector3.BACK).normalized()
		var r := 0.16
		return [p + side * r, p + Vector3.BACK * r, p - side * r, p - Vector3.BACK * r]
	for i in n:
		var a: Array = ring.call(i)
		var b: Array = ring.call(i + 1)
		for k in 4:
			var quad := [a[k], a[(k + 1) % 4], b[(k + 1) % 4], b[k]]
			var nrm: Vector3 = ((quad[0] + quad[1] + quad[2] + quad[3]) / 4.0 - ((path[i] as Vector3) + (path[(i + 1) % n] as Vector3)) * 0.5).normalized()
			var order := [0, 1, 2, 0, 2, 3]
			if (quad[1] - quad[0]).cross(quad[2] - quad[0]).dot(nrm) > 0.0:        ## (Godot's front faces wind clockwise)
				order = [0, 2, 1, 0, 3, 2]
			for j: int in order:
				st.set_normal(nrm)
				st.add_vertex(quad[j])
	return st.commit()

## Tarnished while the watch is dirty, brighter bit by bit as it is cleaned.
func _finish() -> void:
	var grime := clampf(maxf(float(item.get("grime", 0.0)), float(item.get("tarnish", 0.0))), 0.0, 1.0)
	if absf(grime - _shade) > 0.005:
		_shade = grime
		_mat.albedo_color = _base.lerp(_tarnish, grime * 0.8) * (item.get("tint", Color.WHITE) as Color)

## Where the chain's points are now (world), for tests.
func points() -> PackedVector3Array:
	return _p

func asleep() -> bool:
	return _still >= SLEEP_AFTER

## Lays the chain out as it starts: out to the watch's right of the bow, then down, and lets it settle at once.
func reset() -> void:
	var xf := global_transform
	_scale = xf.basis.get_scale().x
	_last = xf
	var seg := length / float(count) * _scale
	_p.resize(count + 1)
	var way := (case_radius + 0.055)                     ## round the outside of the case, down its right side
	for i in count + 1:
		var along := length * float(i) / float(count)
		var a := minf(along / way, PI * 0.5)              ## from the bow out to the side, then straight down
		var m := Vector3(sin(a) * way, cos(a) * way, 0.0) + Vector3(0, -maxf(along - way * PI * 0.5, 0.0), 0)
		if i > 0 and along < 0.12:
			m = position.lerp(m, along / 0.12)
		_p[i] = xf.origin if i == 0 else xf * (m - position)
	_q = _p.duplicate()
	for i in 160:
		_step(xf)
	_q = _p.duplicate()
	_still = 0
	_draw(xf)

func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_finish()
	var xf := global_transform
	var s := xf.basis.get_scale().x
	if s < 0.0001:
		return
	if _p.is_empty() or xf.origin.distance_to(_last.origin) > 0.35 * maxf(s, _scale):
		reset()                                          ## first seen, or moved right across the room
		return
	if absf(s - _scale) > _scale * 0.001:               ## the piece grew or shrank: the whole chain with it, about the bow
		var k := s / _scale
		for i in _p.size():
			_p[i] = xf.origin + (_p[i] - _last.origin) * k
			_q[i] = xf.origin + (_q[i] - _last.origin) * k
		_scale = s
		_still = 0
	var moved := not xf.is_equal_approx(_last) or floor_y != _floor_seen
	_floor_seen = floor_y
	if moved:
		_still = 0
	if _still >= SLEEP_AFTER:
		return
	_clock = minf(_clock + delta, STEP * MAX_STEPS)
	var from := _last
	var steps := int(_clock / STEP)
	if steps == 0:
		return
	for n in steps:
		_step(from.interpolate_with(xf, float(n + 1) / float(steps)))
		_clock -= STEP
	_last = xf
	_draw(xf)

func _step(xf: Transform3D) -> void:
	var seg := length / float(count) * _scale
	var fall := Vector3.DOWN * GRAVITY * STEP * STEP
	var most := 0.0
	for i in range(1, _p.size()):
		var p := _p[i]
		var v := (p - _q[i]) * DAMP
		v = v.limit_length(seg * 0.9)                     ## never so fast it could jump through the case
		_q[i] = p
		_p[i] = p + v + fall
	_p[0] = xf.origin
	var inv := xf.affine_inverse()
	var anchor := position                               ## the bow in the model's space
	var thick := seg / _scale * 0.5
	for it in ITERATIONS:
		for i in _p.size() - 1:
			var d := _p[i + 1] - _p[i]
			var l := d.length()
			if l < 0.000001:
				continue
			var fix := d * ((l - seg) / l)
			if i == 0:
				_p[i + 1] -= fix
			else:
				_p[i] += fix * 0.5
				_p[i + 1] -= fix * 0.5
		if it % 3 == 2 or it == ITERATIONS - 1:
			for i in range(3, _p.size()):                    ## (the first links ride in the bow, above the case)
				var m: Vector3 = (inv * _p[i]) + anchor
				var rad := Vector2(m.x, m.y).length()
				var depth := absf(m.z)
				if rad < case_radius + thick and depth < case_half + thick:
					if rad > case_radius * 0.55:                       ## near the rim it slides off the edge, nearer the middle off the face
						var k := (case_radius + thick) / rad
						m.x *= k
						m.y *= k
					else:
						m.z = (case_half + thick) * (1.0 if m.z >= 0.0 else -1.0)
					_p[i] = xf * (m - anchor)
				if _p[i].y < floor_y + thick * _scale:
					_p[i].y = floor_y + thick * _scale
					_q[i] = _q[i].lerp(_p[i], 0.5)                ## it drags on the surface
	for pass_n in 8:                                       ## whatever the case pushed, the links close up again from the bow
		for i in _p.size() - 1:
			var d := _p[i + 1] - _p[i]
			var l := d.length()
			if l > seg * 1.02:
				_p[i + 1] = _p[i] + d * (seg * 1.02 / l)
	for i in range(1, _p.size()):
		most = maxf(most, _p[i].distance_to(_q[i]))
	_still = _still + 1 if most < seg * 0.03 else 0

func _draw(xf: Transform3D) -> void:
	var seg := length / float(count) * _scale
	var mm := _links.multimesh
	_links.global_transform = Transform3D()
	var ref := xf.basis.z.normalized()
	for i in count:
		var a := _p[i]
		var b := _p[i + 1]
		var y := (b - a).normalized()
		if y.length_squared() < 0.5:
			y = Vector3.DOWN
		var x := y.cross(ref)
		if x.length_squared() < 0.001:
			x = y.cross(Vector3.UP if absf(y.y) < 0.9 else Vector3.RIGHT)
		x = x.normalized()
		var z := x.cross(y)
		ref = z                                              ## carried along, so the links don't flip
		var basis := Basis(x, y, z) if i % 2 == 0 else Basis(z, y, -x)
		mm.set_instance_transform(i, Transform3D(basis * Basis.from_scale(Vector3.ONE * seg * 0.98), (a + b) * 0.5))
	var end := (_p[count] - _p[count - 1]).normalized()
	var across := end.cross(ref)
	if across.length_squared() < 0.001:
		across = end.cross(Vector3.RIGHT)
	across = across.normalized()
	var bar := Basis(end.cross(across).normalized(), across, end.cross(across).normalized().cross(across))
	_bar.global_transform = Transform3D()
	_bar.multimesh.set_instance_transform(0, Transform3D(bar * Basis.from_scale(Vector3.ONE * _scale), _p[count] + end * 0.016 * _scale))
