extends Node
class_name RavenFlight
## Puts the raven (a model sculpted perched, wings folded, no animations of its own) into flight: the body levelled out, its legs
## drawn up behind with the toes curled, and a pair of low-poly wings that beat, the long feathers following a little late, with a
## short glide now and then. Works in the model's own units, on the holder Outside._place made.

const MIDDLE := 0.85                 ## the model's middle height
const PITCH := 0.5                   ## tipped forward so the body lies along its flight
const BEAT := 15.0                   ## radians a second (a little over two beats)
## Leg bones -> the turn about their own x that tucks them up: thighs and shins back, front and side toes curled down, back toes under.
const TUCK := {"Bone_015": 0.65, "Bone_014": 0.5, "Bone_011": 0.65, "Bone_010": 0.5,
	"Bone_038": 0.8, "Bone_037": 0.7, "Bone_036": 0.5, "Bone_032": 0.8, "Bone_031": 0.7, "Bone_030": 0.5,
	"Bone_044": 0.8, "Bone_043": 0.7, "Bone_035": 0.8, "Bone_034": 0.7,
	"Bone_041": -0.8, "Bone_040": -0.7, "Bone_029": -0.8, "Bone_028": -0.7}

var _wings: Array = []               ## [shoulder, wrist, side] for each wing
var _t := 0.0

static func rig(holder: Node3D) -> RavenFlight:
	if holder == null or holder.get_child_count() == 0:
		return null
	var model := holder.get_child(0) as Node3D
	var body := Node3D.new()
	body.name = "Body"
	body.position = Vector3(0, MIDDLE, 0)
	holder.add_child(body)
	holder.remove_child(model)
	body.add_child(model)
	model.position -= Vector3(0, MIDDLE, 0)
	body.rotation.x = PITCH
	for found in model.find_children("*", "Skeleton3D", true, false):
		var sk := found as Skeleton3D
		for bone: String in TUCK.keys():
			var i := sk.find_bone(bone)
			if i >= 0:
				sk.set_bone_pose_rotation(i, sk.get_bone_rest(i).basis.get_rotation_quaternion() * Quaternion(Vector3.RIGHT, TUCK[bone]))
	var flight := RavenFlight.new()
	flight.name = "Flight"
	var layers := 1
	for mi in model.find_children("*", "MeshInstance3D", true, false):
		layers = (mi as MeshInstance3D).layers
	for side: float in [-1.0, 1.0]:
		var shoulder := Node3D.new()
		shoulder.position = Vector3(side * 0.17, 0.98, 0.1)
		holder.add_child(shoulder)
		var wrist := Node3D.new()
		wrist.position = Vector3(side * 0.82, 0, 0)
		shoulder.add_child(wrist)
		## the arm of the wing: leading edge forward (+z), trailing edge ragged with the flight feathers
		_panel(shoulder, side, [Vector2(0.0, 0.34), Vector2(0.45, 0.44), Vector2(0.84, 0.36)],
			[Vector2(0.0, -0.46), Vector2(0.24, -0.58), Vector2(0.42, -0.46), Vector2(0.62, -0.62), Vector2(0.84, -0.5)], layers)
		## the hand: narrowing to separate long feathers at the tip
		_panel(wrist, side, [Vector2(0.0, 0.36), Vector2(0.5, 0.27), Vector2(0.98, 0.12)],
			[Vector2(0.0, -0.5), Vector2(0.18, -0.62), Vector2(0.3, -0.4), Vector2(0.5, -0.52), Vector2(0.62, -0.28),
			Vector2(0.82, -0.36), Vector2(0.86, -0.12), Vector2(1.08, -0.14)], layers)
		flight._wings.append([shoulder, wrist, side])
	holder.add_child(flight)
	return flight

## A flat low-poly piece of wing between a leading and a trailing edge (x outward, z forward), each facet its own shade.
static func _panel(parent: Node3D, side: float, lead: Array, trail: Array, layers: int) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var a := 0
	var b := 0
	var n := 0
	while a < lead.size() - 1 or b < trail.size() - 1:
		var p: Vector2 = lead[a]
		var q: Vector2 = trail[b]
		var r: Vector2
		if b >= trail.size() - 1 or a < lead.size() - 1 and (lead[a + 1] as Vector2).x <= (trail[b + 1] as Vector2).x:
			a += 1
			r = lead[a]
		else:
			b += 1
			r = trail[b]
		var shade := [1.0, 0.78, 1.18, 0.9][n % 4] as float
		n += 1
		for v: Vector2 in [p, r, q]:
			st.set_normal(Vector3.UP)
			st.set_color(Color(0.17, 0.15, 0.17) * shade)
			st.add_vertex(Vector3(v.x * side, 0.0, v.y))
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.roughness = 0.9
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = m
	mi.layers = layers
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)

func _process(delta: float) -> void:
	_t += delta
	pose(_t)

## The wings as they are `t` seconds into the flight.
func pose(t: float) -> void:
	var glide := smoothstep(0.55, 0.85, sin(t * 0.9))            ## now and then the beating eases into a glide
	var amount := 1.0 - 0.9 * glide
	for w: Array in _wings:
		var side: float = w[2]
		(w[0] as Node3D).rotation.z = side * (0.12 + 0.62 * sin(t * BEAT) * amount)
		(w[1] as Node3D).rotation.z = side * (0.05 + 0.5 * sin(t * BEAT - 1.0) * amount)
