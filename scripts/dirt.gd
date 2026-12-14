extends RefCounted
class_name Dirt
## Grime that lives on the surface of one piece, so the bench cleans only where the brush touches.
##
## The piece's box (in the item's own space, at rest) is cut into a GRID^3 lattice of cells, and each cell holds six dirt values, one per
## facing (+x, -x, +y, -y, +z, -z). A surface looks up the cells it passes through, blending the facings its normal points along, so the
## front and back of a thin wall are separate dirt even inside one cell; rubbing the outside of a jug never cleans its inside. No UVs are
## used: Meshy atlases, stand-in boxes and split parts all work the same, and the brush is the same size on every part of the piece.
##
## The values live in one small R8 texture (GRID*GRID wide, 6*GRID high; a z slice sits beside the next) that an overlay shader reads in
## item space, so the grime stays put as the piece turns and moving parts (a lid) carry their own. Works in Compatibility and on the web.
##
## In the item dictionary: "grime" (0 clean .. 1 attic-fresh, the surface average) and, once anything was rubbed, "dirt" (the cells,
## deflated). A piece with only "grime" (an older save, or never touched) is that much dirt all over.
##
## One Dirt per layer (Condition.LAYERS: "dirt", and on metal pieces "tarnish" and "corrosion", keyed in the item as Condition.KEYS
## says); each layer is its own overlay pass (chained by next_pass), with its own colour and patchiness. They share the surface samples.

const GRID := 32
const W := GRID * GRID
const H := GRID * 6
const SAMPLES := 2400                      ## surface points that average the grime (fixed seed, so a piece always reads the same)
const TINT := Color(0.22, 0.16, 0.1, 0.62) ## the film at full grime (the old all-over look)

static var _shader: Shader
static var _noise: NoiseTexture2D

var root: Node3D
var layer := "dirt"
var box := AABB()                          ## the cells' box, in item space at rest
var cells := PackedByteArray()             ## W*H bytes, 255 = full grime; empty while the piece is uniformly `amount` dirty
var amount := 1.0                          ## uniform grime (when `cells` is empty)
var mats: Array[ShaderMaterial] = []
var marks: Array[ShaderMaterial] = []      ## writing hidden under the grime (scripts/secrets.gd): told what this layer covers
var image: Image
var tex: ImageTexture
var _samples := PackedInt32Array()         ## per surface sample: the byte index of its +x cell (bins add H/6*W) ...
var _sweights := PackedVector3Array()      ## ... and its normal's signed weights
var _sbare := PackedByteArray()            ## ... 1 where it lies on a "bare" part (no tarnish or rust there)
var _snames := PackedStringArray()         ## ... and the name of the part it lies on
var _dirty_tex := false
var _mask_on := false

## Notes where every part of a freshly built piece sits at rest (before anyone opens a lid), so dirt maps the same way every time the piece
## is built. Call right after Models.build.
static func prepare(item_root: Node3D) -> void:
	for mi in item_root.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		m.set_meta("dirt_rest", _rel(item_root, m))
	var body := item_root.get_node_or_null("Hit")
	if body != null:
		for cs in body.get_children():
			if cs is CollisionShape3D:
				cs.set_meta("dirt_rest", (cs as CollisionShape3D).transform)

static func _meta(layer_name: String) -> String:
	return "dirt" if layer_name == "dirt" else "dirt_" + layer_name

## The piece's Dirt for `layer_name` (made on first use), showing what `item` says.
static func of(item_root: Node3D, item: Dictionary, layer_name: String = "dirt") -> Dirt:
	var key := _meta(layer_name)
	if item_root.has_meta(key):
		return item_root.get_meta(key)
	var d := Dirt.new()
	d.layer = layer_name
	d._setup(item_root, item)
	d.load_from(item)
	item_root.set_meta(key, d)
	return d

## Shows every layer of `item`'s condition on its piece (the bench, the shelves, a loaded save).
static func show(item_root: Node3D, item: Dictionary) -> void:
	if item_root == null or not is_instance_valid(item_root):
		return
	for l: String in _names(item):
		var key := _meta(l)
		if item_root.has_meta(key):
			(item_root.get_meta(key) as Dirt).load_from(item)
		else:
			of(item_root, item, l)

static func _names(item: Dictionary) -> Array:
	return Condition.layers(item) if item.has("as_found") else ["dirt"]

## Every layer this piece shows.
static func all(item_root: Node3D, item: Dictionary) -> Array[Dirt]:
	var out: Array[Dirt] = []
	for l: String in _names(item):
		out.append(of(item_root, item, l))
	return out

static func _rel(item_root: Node3D, n: Node3D) -> Transform3D:
	var t := Transform3D.IDENTITY
	var cur: Node = n
	while cur != null and cur != item_root:
		if cur is Node3D:
			t = (cur as Node3D).transform * t
		cur = cur.get_parent()
	return t

func _rest(n: Node3D) -> Transform3D:
	return n.get_meta("dirt_rest") if n.has_meta("dirt_rest") else _rel(root, n)

## The meshes this layer lies on: not the marks (clues, wear), not parts with their own dust ("no_dirt": a watch's movement), and for
## tarnish and corrosion not the paper or painted parts ("bare": a compass's dial and card).
func _meshes(all_layers := false) -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	for mi in root.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		if m.mesh == null or m.has_meta("clue") or m.has_meta("no_dirt"):
			continue
		if not all_layers and layer != "dirt" and m.has_meta("bare"):
			continue
		out.append(m)
	return out

func _setup(item_root: Node3D, item: Dictionary) -> void:
	root = item_root
	var first := true
	for m in _meshes(true):
		var b := _rest(m) * m.mesh.get_aabb()
		box = b if first else box.merge(b)
		first = false
	box = box.grow(maxf(box.get_longest_axis_size(), 0.01) * 0.03)
	if _shader == null:
		_shader = load("res://shaders/dirt.gdshader")
		_noise = NoiseTexture2D.new()
		_noise.width = 128
		_noise.height = 128
		_noise.seamless = true
		var n := FastNoiseLite.new()
		n.frequency = 0.06
		_noise.noise = n
	var tint: Color = Condition.TINT[layer]
	if layer == "corrosion" and Condition.info(String(item.get("kind", ""))).get("verdigris", false):
		tint = Condition.VERDIGRIS
	var offs := {"dirt": 0.0, "tarnish": 0.37, "corrosion": 0.71}
	for m in _meshes():
		var mat := ShaderMaterial.new()
		mat.shader = _shader
		mat.set_shader_parameter("noise_tex", _noise)
		mat.set_shader_parameter("to_item", _rest(m))
		mat.set_shader_parameter("box_pos", box.position)
		mat.set_shader_parameter("box_size", box.size)
		mat.set_shader_parameter("grid", float(GRID))
		mat.set_shader_parameter("tint", tint)
		mat.set_shader_parameter("blotch", float(Condition.BLOTCH[layer]))
		mat.set_shader_parameter("seed_off", float(offs[layer]))
		if m.name == "Globe":
			mat.render_priority = 1                                 ## (over the glass, always)
		if m.material_overlay == null:
			m.material_overlay = mat
		else:                                                   ## the next layer draws over the last
			var last: Material = m.material_overlay
			while last.next_pass != null:
				last = last.next_pass
			last.next_pass = mat
		mats.append(mat)
	for found in root.find_children("SecretMark*", "MeshInstance3D", true, false):
		var s := found as MeshInstance3D
		var sm := s.material_override as ShaderMaterial
		sm.set_shader_parameter("to_item", _rest(s))
		sm.set_shader_parameter("box_pos", box.position)
		sm.set_shader_parameter("box_size", box.size)
		sm.set_shader_parameter("grid", float(GRID))
		marks.append(sm)

## Takes the grime from `item`: its cells if it has any, else its overall amount.
func load_from(item: Dictionary) -> void:
	var keys: Array = Condition.KEYS[layer]
	amount = clampf(float(item.get(keys[0], 0.0)), 0.0, 1.0)
	var packed = item.get(keys[1], null)
	cells = PackedByteArray()
	if packed is PackedByteArray and (packed as PackedByteArray).size() > 0 and amount > 0.0:
		var raw := (packed as PackedByteArray).decompress(W * H, FileAccess.COMPRESSION_DEFLATE)
		if raw.size() == W * H:
			cells = raw
	_push(true)

## The grime as the item keeps it.
func store(item: Dictionary) -> void:
	var keys: Array = Condition.KEYS[layer]
	if cells.is_empty():
		item[keys[0]] = amount
		item.erase(keys[1])
		return
	item[keys[0]] = grime()
	if float(item[keys[0]]) <= 0.0:
		item.erase(keys[1])
	else:
		item[keys[1]] = cells.compress(FileAccess.COMPRESSION_DEFLATE)

func _cells_on() -> void:
	if cells.is_empty():
		cells.resize(W * H)
		cells.fill(floori(amount * 255.0))                    ## (down, never up: grime that wasn't touched must not grow)

## Everything clean (or everything at `a`).
func set_all(a: float) -> void:
	amount = clampf(a, 0.0, 1.0)
	cells = PackedByteArray()
	_push(true)

## The texture and the shaders, after a change; `now` updates at once, else once a frame via flush().
func _push(now: bool) -> void:
	var use := not cells.is_empty()
	_mask_on = use
	if use:
		if image == null:
			image = Image.create_from_data(W, H, false, Image.FORMAT_R8, cells)
			tex = ImageTexture.create_from_image(image)
		elif now:
			image.set_data(W, H, false, Image.FORMAT_R8, cells)
			tex.update(image)
			_dirty_tex = false
		else:
			_dirty_tex = true
	for mat in mats:
		mat.set_shader_parameter("use_mask", use)
		mat.set_shader_parameter("amount", amount)
		mat.set_shader_parameter("mask", tex if use else null)
	if layer == "dirt":                                      ## (writing hides under the grime alone)
		for sm in marks:
			sm.set_shader_parameter("use_mask", use)
			sm.set_shader_parameter("amount", amount)
			sm.set_shader_parameter("mask", tex if use else null)

## Uploads the texture if rubbing changed it (call once a frame while a piece is on the bench).
func flush() -> void:
	if _dirty_tex and tex != null:
		image.set_data(W, H, false, Image.FORMAT_R8, cells)
		tex.update(image)
		_dirty_tex = false

## Rubs at `p` (item space, at rest) facing `n`: cells within `radius` lose up to `strength` (0..1) of full grime, less toward the edge
## and less on facings the surface doesn't point along. Returns how much grime came off, summed over the cells (0 if it was clean there).
func rub(p: Vector3, n: Vector3, radius: float, strength: float, floor_frac: float = 0.0) -> float:
	_cells_on()
	var floor_v := roundi(floor_frac * amount * 255.0)       ## the least this tool can leave: a haze only a finer tool clears
	n = n.normalized()
	var cell := box.size / float(GRID)
	var lo := ((p - Vector3.ONE * radius - box.position) / cell).floor()
	var hi := ((p + Vector3.ONE * radius - box.position) / cell).floor()
	var bins: Array[float] = [maxf(n.x, 0.0), maxf(-n.x, 0.0), maxf(n.y, 0.0), maxf(-n.y, 0.0), maxf(n.z, 0.0), maxf(-n.z, 0.0)]
	for b in 6:
		bins[b] = clampf(bins[b] * 1.8, 0.0, 1.0) if bins[b] > 0.12 else 0.0
	var took := 0.0
	for z in range(maxi(0, int(lo.z)), mini(GRID - 1, int(hi.z)) + 1):
		for y in range(maxi(0, int(lo.y)), mini(GRID - 1, int(hi.y)) + 1):
			for x in range(maxi(0, int(lo.x)), mini(GRID - 1, int(hi.x)) + 1):
				var c := box.position + Vector3(x + 0.5, y + 0.5, z + 0.5) * cell
				var d := c.distance_to(p) / radius
				if d >= 1.0:
					continue
				var f := (1.0 - d * d) * strength * 255.0
				for b in 6:
					if bins[b] <= 0.0:
						continue
					var i := (y + b * GRID) * W + x + z * GRID
					var v := cells[i]
					if v == 0 or v <= floor_v:
						continue
					var nv := maxi(floor_v, v - maxi(1, roundi(f * bins[b])))
					cells[i] = nv
					took += float(v - nv) / 255.0
	if took > 0.0:
		if not _mask_on:
			_push(true)
		else:
			_dirty_tex = true
	return took

## The surface's average grime, 0..1.
func grime() -> float:
	if cells.is_empty():
		return amount
	if _samples.is_empty():
		_shared_samples()
	if _samples.is_empty():
		return amount
	var sum := 0.0
	var plane := GRID * W
	var count := 0
	for k in _samples.size():
		if layer != "dirt" and _sbare[k] == 1:
			continue
		count += 1
		var i := _samples[k]
		var w := _sweights[k]
		var wx := w.x * w.x
		var wy := w.y * w.y
		var wz := w.z * w.z
		sum += (wx * cells[i + (0 if w.x >= 0.0 else 1) * plane] + wy * cells[i + (2 if w.y >= 0.0 else 3) * plane] \
			+ wz * cells[i + (4 if w.z >= 0.0 else 5) * plane]) / 255.0
	return sum / float(maxi(count, 1))

## The average grime on the named parts only (a compass's dial and card), 0..1.
func region_grime(names: Array) -> float:
	if _samples.is_empty():
		_shared_samples()
	if cells.is_empty():
		return amount
	var sum := 0.0
	var count := 0
	for k in _samples.size():
		if not _snames[k] in names:
			continue
		count += 1
		var w := _sweights[k]
		var i := _samples[k]
		var plane := GRID * W
		sum += (w.x * w.x * cells[i + (0 if w.x >= 0.0 else 1) * plane] + w.y * w.y * cells[i + (2 if w.y >= 0.0 else 3) * plane] \
			+ w.z * w.z * cells[i + (4 if w.z >= 0.0 else 5) * plane]) / 255.0
	return amount if count == 0 else sum / float(count)

## The grime at item-space point `p` on a surface facing `n` (what the shader shows there), 0..1.
func at(p: Vector3, n: Vector3) -> float:
	if cells.is_empty():
		return amount
	var g := ((p - box.position) / (box.size / float(GRID))).floor().clamp(Vector3.ZERO, Vector3.ONE * (GRID - 1))
	var i := int(g.y) * W + int(g.x) + int(g.z) * GRID
	var plane := GRID * W
	n = n.normalized()
	return (n.x * n.x * cells[i + (0 if n.x >= 0.0 else 1) * plane] + n.y * n.y * cells[i + (2 if n.y >= 0.0 else 3) * plane] \
		+ n.z * n.z * cells[i + (4 if n.z >= 0.0 else 5) * plane]) / 255.0

## How many surface points the grime is averaged over (those a brush can reach).
func sample_count() -> int:
	if _samples.is_empty():
		_shared_samples()
	return _samples.size()

## The surface samples are the same for every layer of a piece: worked out once, kept on the piece.
func _shared_samples() -> void:
	if root.has_meta("dirt_samples"):
		var sv: Array = root.get_meta("dirt_samples")
		_samples = sv[0]
		_sweights = sv[1]
		_sbare = sv[2]
		_snames = sv[3]
		return
	_sample()
	if not _samples.is_empty():
		root.set_meta("dirt_samples", [_samples, _sweights, _sbare, _snames])

## Picks the surface points that average the grime: area-weighted, from the faces at rest, with a fixed seed. A point counts only if a
## brush could reach it (some straight line out from it leaves the piece): the inside of a lantern's glass or a closed box isn't asked
## for. Needs the piece in the world (it is, on the bench).
func _sample() -> void:
	var tris := PackedVector3Array()
	var norms := PackedVector3Array()                          ## one per triangle: the mesh's own normals there (what the shader uses)
	var tri_mesh := PackedInt32Array()                         ## ... and which of `meshes` it's on
	var meshes := _meshes(true)
	for mi_i in meshes.size():
		var m := meshes[mi_i]
		var xf := _rest(m)
		for si in m.mesh.get_surface_count():
			var arr := m.mesh.surface_get_arrays(si)
			var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var ns = arr[Mesh.ARRAY_NORMAL]
			var ix = arr[Mesh.ARRAY_INDEX]
			var has_n: bool = ns is PackedVector3Array and (ns as PackedVector3Array).size() == vs.size()
			var idx: PackedInt32Array = ix if ix is PackedInt32Array else PackedInt32Array()
			if idx.is_empty():
				idx.resize(vs.size())
				for k in vs.size():
					idx[k] = k
			for k in range(0, idx.size() - 2, 3):
				var i0 := idx[k]
				var i1 := idx[k + 1]
				var i2 := idx[k + 2]
				var a := xf * vs[i0]
				var b := xf * vs[i1]
				var c := xf * vs[i2]
				tris.append_array([a, b, c])
				var fn := (b - a).cross(c - a)
				if has_n:
					var vn: Vector3 = xf.basis * ((ns[i0] as Vector3) + (ns[i1] as Vector3) + (ns[i2] as Vector3))
					fn = vn if vn.length_squared() > 1e-10 else fn
				norms.append(fn.normalized())
				tri_mesh.append(mi_i)
	var nt := tris.size() / 3
	if nt == 0:
		return
	var acc := PackedFloat32Array()
	acc.resize(nt)
	var total := 0.0
	for t in nt:
		total += (tris[t * 3 + 1] - tris[t * 3]).cross(tris[t * 3 + 2] - tris[t * 3]).length() * 0.5
		acc[t] = total
	if total <= 0.0:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var cell := box.size / float(GRID)
	var space: PhysicsDirectSpaceState3D = root.get_world_3d().direct_space_state if root.is_inside_tree() else null
	var xw := root.global_transform if root.is_inside_tree() else Transform3D.IDENTITY
	var body := root.get_node_or_null("Hit")
	var reach := maxf(box.get_longest_axis_size(), 0.05) * xw.basis.get_scale().x * 1.5
	for s in SAMPLES:
		var t := mini(acc.bsearch(rng.randf() * total), nt - 1)
		var a := tris[t * 3]
		var b := tris[t * 3 + 1]
		var c := tris[t * 3 + 2]
		var r1 := sqrt(rng.randf())
		var r2 := rng.randf()
		var p := a * (1.0 - r1) + b * (r1 * (1.0 - r2)) + c * (r1 * r2)
		var n := norms[t]
		if space != null and body != null and not _reachable(space, body, xw * p, (xw.basis * n).normalized(), reach, rng):
			continue
		var g := ((p - box.position) / cell).floor().clamp(Vector3.ZERO, Vector3.ONE * (GRID - 1))
		_samples.append(int(g.y) * W + int(g.x) + int(g.z) * GRID)
		_sweights.append(n)
		var on := meshes[tri_mesh[t]]
		_sbare.append(1 if on.has_meta("bare") else 0)
		_snames.append(String(on.name))

## True if world point `p` (on a face looking along `n`) lies open to a brush: of the lines going out from it, most of them leave the
## piece. Deep seams, wheel wells and the inside of anything aren't asked for.
func _reachable(space: PhysicsDirectSpaceState3D, body: Node, p: Vector3, n: Vector3, reach: float, rng: RandomNumberGenerator) -> bool:
	var out := 0
	var tried := 0
	var from := p + n * 0.003
	for k in 14:
		var d := n
		if k > 0:
			d = (n + Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), rng.randf_range(-1, 1)).normalized() * 0.85).normalized()
		if d.dot(n) < 0.45:
			continue
		var q := PhysicsRayQueryParameters3D.create(from, from + d * reach)
		var hit := space.intersect_ray(q)
		tried += 1
		if hit.is_empty() or hit.get("collider") != body:
			out += 1
		if tried >= 8:
			break
	return out * 3 >= tried * 2

## Lights up what is left of this layer (the bench's close look), or puts it out.
## `tools` is what the bench owns: a layer no owned tool can take off (rust with no rust brush) doesn't glow, or it would never go out.
static func reveal(item_root: Node3D, item: Dictionary, on: bool, tools: Array = []) -> void:
	for d: Dirt in all(item_root, item):
		var lit := on and (tools.is_empty() or String(Restore.LAYER_TOOL.get(d.layer, "")) in tools)
		for mat in d.mats:
			mat.set_shader_parameter("reveal", 1.0 if lit else 0.0)

## What the glow measures against with `tool` in hand: the soft brush only ever lifts its own half, so what it leaves doesn't glow,
## and the glow fades with what is still to come off.
static func aim_glow(item_root: Node3D, item: Dictionary, tool: String) -> void:
	for d: Dirt in all(item_root, item):
		var start := maxf(float((item.get("cond0", {}) as Dictionary).get(d.layer, 1.0)), 0.05)
		var lo := 0.0
		var hi := start
		if d.layer == "dirt" and tool == "soft_brush":
			lo = start * Restore.BRUSH_LEAVES
		elif d.layer == "dirt" and tool == "cloth" and Restore.dirt_share(item) <= Restore.HAZE:
			hi = start * Restore.HAZE
		for mat in d.mats:
			mat.set_shader_parameter("glow_lo", lo)
			mat.set_shader_parameter("glow_hi", hi)

## Where a ray hit the piece's "Hit" body (a dictionary from intersect_ray), in item space at rest: [point, normal], or [] if it hit
## something else. The normal faces back toward `ray_dir`'s origin.
func hit_at(hit: Dictionary, ray_dir: Vector3) -> Array:
	if hit.is_empty():
		return []
	var body := hit.get("collider") as CollisionObject3D
	if body == null or body.get_parent() != root:
		return []
	var owner_id := body.shape_find_owner(int(hit.get("shape", 0)))
	var cs := body.shape_owner_get_owner(owner_id) as Node3D
	if cs == null:
		return []
	var to_rest := _rest(cs) * cs.global_transform.affine_inverse()
	var n: Vector3 = hit["normal"]
	if n.dot(ray_dir) > 0.0:
		n = -n
	return [to_rest * (hit["position"] as Vector3), (to_rest.basis * n).normalized()]

## The side (item space, one of the six) with the most of this layer left on it.
func worst_side() -> Vector3:
	var sides: Array[Vector3] = [Vector3.RIGHT, Vector3.LEFT, Vector3.UP, Vector3.DOWN, Vector3.BACK, Vector3.FORWARD]
	var sum := [0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
	for i in _samples.size():
		if layer != "dirt" and _sbare[i] != 0:
			continue
		var w := _sweights[i]
		for axis in 3:
			if w[axis] == 0.0:
				continue
			var bin := axis * 2 + (0 if w[axis] > 0.0 else 1)
			var v := amount if cells.is_empty() else float(cells[_samples[i] + bin * (H / 6) * W]) / 255.0
			sum[bin] += v * absf(w[axis])
	var best := 0
	for k in 6:
		if sum[k] > sum[best]:
			best = k
	return sides[best]
