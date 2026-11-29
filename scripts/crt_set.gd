extends RefCounted
class_name CrtSet
## Fits the porch camera's screen into the walnut television. The model came with a ragged screen baked into it: those triangles are
## cut away, and the opening gets a new picture tube: a bezel proud of the cabinet, stepping back through a dark surround to a rounded
## glass that sits inside it. All measurements are in the monitor node's space (the cabinet 0.4 m wide, standing on y = 0).

const MIDDLE := Vector2(0.001, 0.2525)      ## the opening's middle (x, y)
const CUT := Vector2(0.146, 0.112)          ## half size of what is cut out of the model (the old screen and its rim)
const CUT_BEHIND := 0.05                    ## ...in front of this depth
## The bezel's rings from the outside in: [half width, half height, depth z, roundness (superellipse power), colour].
const RINGS := [
	[0.156, 0.121, 0.112, 9.0, Color(0.2, 0.09, 0.04)],
	[0.152, 0.117, 0.138, 8.0, Color(0.34, 0.16, 0.07)],
	[0.142, 0.107, 0.141, 7.0, Color(0.75, 0.57, 0.34)],
	[0.134, 0.101, 0.137, 6.0, Color(0.66, 0.48, 0.28)],
	[0.131, 0.098, 0.134, 5.0, Color(0.035, 0.03, 0.028)],
	[0.122, 0.090, 0.114, 5.0, Color(0.02, 0.02, 0.02)],
]
const SCREEN := Vector2(0.250, 0.186)       ## the picture's quad (4:3, like the camera's feed); its corners are rounded by the shader
const SCREEN_Z := 0.111                     ## its edge's depth; the shader bows the middle out by DOME
const DOME := 0.017
const STEPS := 48

## Cuts the old screen out of `tv` (a child of `mon`) and builds the new bezel and the dark behind it. Returns the screen's place.
static func fit(mon: Node3D, tv: Node3D) -> Vector3:
	if tv != null:
		for mi in tv.find_children("*", "MeshInstance3D", true, false):
			_cut(mon, mi as MeshInstance3D)
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.65
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for r in RINGS.size() - 1:
		for i in STEPS:
			var a := _ring(RINGS[r], i)
			var b := _ring(RINGS[r], i + 1)
			var c := _ring(RINGS[r + 1], i + 1)
			var d := _ring(RINGS[r + 1], i)
			for tri: Array in [[a, b, c], [a, c, d]]:
				var n: Vector3 = ((tri[1] as Vector3) - tri[0]).cross((tri[2] as Vector3) - tri[0]).normalized()
				if n.z < 0.0:
					n = -n
				for p: Vector3 in tri:
					st.set_color(RINGS[r + 1][4])
					st.set_normal(n)
					st.add_vertex(p)
	var bezel := MeshInstance3D.new()
	bezel.name = "Bezel"
	bezel.mesh = st.commit()
	bezel.material_override = mat
	mon.add_child(bezel)
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color(0.015, 0.015, 0.015)
	dark.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var back := Shop._box(mon, Vector3(MIDDLE.x, MIDDLE.y, 0.085), Vector3(CUT.x * 2.0 + 0.008, CUT.y * 2.0 + 0.008, 0.006), dark)
	back.name = "TubeBack"
	return Vector3(MIDDLE.x, MIDDLE.y, SCREEN_Z)

static func _ring(r: Array, i: int) -> Vector3:
	var a := TAU * i / STEPS
	var p: float = r[3]
	var c := cos(a)
	var s := sin(a)
	return Vector3(MIDDLE.x + float(r[0]) * signf(c) * pow(absf(c), 2.0 / p), MIDDLE.y + float(r[1]) * signf(s) * pow(absf(s), 2.0 / p), r[2])

static func _cut(mon: Node3D, mi: MeshInstance3D) -> void:
	var xf := Models._rel(mon, mi)
	var src := mi.mesh
	var out := ArrayMesh.new()
	for s in src.get_surface_count():
		var arrays := src.surface_get_arrays(s)
		var v: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var idx: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		var keep := PackedInt32Array()
		for t in idx.size() / 3:
			var c: Vector3 = xf * ((v[idx[t * 3]] + v[idx[t * 3 + 1]] + v[idx[t * 3 + 2]]) / 3.0)
			if c.z > CUT_BEHIND and absf(c.x - MIDDLE.x) < CUT.x and absf(c.y - MIDDLE.y) < CUT.y:
				continue
			for k in 3:
				keep.append(idx[t * 3 + k])
		arrays[Mesh.ARRAY_INDEX] = keep
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		out.surface_set_material(s, mi.get_active_material(s))
	mi.mesh = out
