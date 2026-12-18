extends Node3D
class_name BenchTools
## The restoration bench's six hand tools, laid out on a leather roll beside the piece, and the one in your hand.
##
## Each tool is a low-poly model (assets/handtools, made by tools/make_workshop_tools.py; no rig, no skeleton: a few MeshInstances) whose
## local origin is the working tip, +Y running from the tip up the handle. Every frame the game hands update() where the eye's ray through the mouse
## meets the piece; the tool's tip goes exactly there (hovering a hair above it until you press), its handle leaning back toward your
## hand, and it is never let through the piece: if the line up the handle would pass into the piece, the handle swings toward the eye
## (the eye's own ray to that spot is always clear, by definition).
##
## States: "rest" (on the roll) -> "pickup" (lifted to the piece in an arc) -> "idle" (hovering, breathing a little) <-> "contact"
## (pressed on the surface: each tool moves its own way) -> "putdown" (back to its place on the roll) -> "rest".
## While working, a tool makes its sound now and then through the Sound box, and shows a little of what it does (dust, a glint, a drop).
##
## What each tool takes off is in INFO "removes" (by Condition layer) and "reach" (its brush size); the wire brush "needs" rust to work on.
## "cleans" is how hard it takes dirt. The screwdriver, the tweezers and the oiler only touch, for now.

const KINDS: Array[String] = ["soft_brush", "cloth", "screwdriver", "tweezers", "oiler", "rust_brush", "pliers", "needle_thread", "adhesive", "case_opener"]
const INFO := {
	"soft_brush": {"name": "Soft brush", "short": "Brush", "cleans": 1.0, "reach": 1.0, "sound": "tool_brush", "every": 0.16, "lean": 0.62,
		"removes": {"dirt": 1.0},
		"fx": Color(0.5, 0.4, 0.28), "tip": "Sweeps loose grime away. Gentle on anything."},
	"cloth": {"name": "Polishing cloth", "short": "Cloth", "cleans": 0.6, "reach": 1.35, "sound": "tool_cloth", "every": 0.24, "lean": 0.03,
		"removes": {"dirt": 0.6, "tarnish": 1.0},
		"fx": Color(1.0, 0.95, 0.8), "tip": "Polishes tarnish off brass, silver and nickel, and finishes the haze the brush leaves. Too weak for caked dirt."},
	"screwdriver": {"name": "Precision screwdriver", "short": "Screwdriver", "cleans": 0.0, "reach": 0.0, "sound": "tool_screw", "every": 0.2, "removes": {},
		"lean": 0.55, "fx": null, "tip": "For screws, covers and backs. It cleans nothing."},
	"tweezers": {"name": "Tweezers", "short": "Tweezers", "cleans": 0.0, "reach": 0.0, "sound": "tool_tweeze", "every": 0.0, "lean": 0.55, "removes": {},
		"fx": null, "tip": "Picks out small things. It cleans nothing."},
	"oiler": {"name": "Oil applicator", "short": "Oiler", "cleans": 0.0, "reach": 0.0, "sound": "tool_oil", "every": 0.0, "lean": 0.5, "removes": {},
		"fx": Color(0.55, 0.38, 0.08), "tip": "A drop of oil where it's wanted. It cleans nothing."},
	"rust_brush": {"name": "Rust brush", "short": "Rust brush", "cleans": 1.6, "reach": 0.6, "sound": "tool_rust", "every": 0.12, "lean": 0.6,
		"removes": {"dirt": 1.6, "corrosion": 1.0, "tarnish": 0.4}, "needs": "corrosion",
		"fx": Color(0.62, 0.32, 0.14), "tip": "Stiff brass wire for rust and verdigris, in a narrow line. Only where there's rust: it would scar anything else."},
	"pliers": {"name": "Precision pliers", "short": "Pliers", "cleans": 0.0, "reach": 0.0, "sound": "tool_tweeze", "every": 0.0, "lean": 0.55, "removes": {},
		"fx": null, "tip": "Small padded jaws for pins, fittings and minor bends. It cleans nothing."},
	"needle_thread": {"name": "Needle and thread", "short": "Needle", "cleans": 0.0, "reach": 0.0, "sound": "tool_cloth", "every": 0.3, "lean": 0.5, "removes": {},
		"fx": null, "tip": "Stitches split leather and fabric seams. It cleans nothing."},
	"adhesive": {"name": "Adhesive applicator", "short": "Adhesive", "cleans": 0.0, "reach": 0.0, "sound": "tool_oil", "every": 0.0, "lean": 0.5, "removes": {},
		"fx": Color(0.78, 0.55, 0.2), "tip": "Glue for patches and loose coverings. It cleans nothing."},
	"case_opener": {"name": "Precision opening tool", "short": "Opener", "cleans": 0.0, "reach": 0.0, "sound": "tool_screw", "every": 0.0, "lean": 0.55, "removes": {},
		"fx": null, "tip": "A broad blunt blade for press-fit covers. It cleans nothing."},
}
const HOVER := 0.01                        ## the tip's gap above the surface while you aren't pressing (m)
const PICK_TIME := 0.38                    ## seconds to lift a tool off the roll (or lay it back)
const ROLL_GAP := 0.06                     ## between the tools on the roll
const SIZE := 1.35                         ## the tools drawn a little larger than life, so they read beside a piece shown at 1.25x

var held := ""                             ## the tool in your hand ("" for none)
var state := "rest"
var models := {}                           ## kind -> Node3D
var rests := {}                            ## kind -> Transform3D, its place on the roll
var item_body: CollisionObject3D           ## the piece's collision body (the handle is kept out of it)
var tip_world := Vector3.INF               ## where the held tool's tip is now
var axis_world := Vector3.UP               ## ...and which way its handle runs
var normal_world := Vector3.UP             ## the surface's normal where it's aimed (toward the eye)
var touching := false                      ## pressed on the piece's surface this frame
var contacts := 0                          ## working sounds made (the tests count them)
var clipped_fix := 0                       ## frames the handle had to swing toward the eye to stay out of the piece
var _queue := ""                           ## the next tool to pick up, once this one is put down
var _t := 0.0                              ## pickup / putdown progress
var _from := Transform3D()
var _pose := Transform3D()                 ## the held tool's transform last frame
var _clock := 0.0
var _sound_t := 0.0
var _twist := 0.0
var _was_pressing := false
var _pinch := 0.0                          ## how far the tweezers are closed, 0 open .. 1
const PINCH_ANGLE := 0.05                  ## radians each arm turns about the joint to bring the tips together
var fx: CPUParticles3D

## Lays the roll and the tools out on the bench: `at` the roll's middle on the countertop, tools pointing `along` (away from you), in a
## row `across`.
## Where each tool lives: on the roll beside the mat (the things that lie flat), on the pegboard hooks (the long metal ones), or in the
## parts tray (the needle). The same everywhere, whoever owns what: only what has arrived is shown.
const ROLL_KINDS := ["soft_brush", "cloth", "oiler", "adhesive"]
const ROLL2_KINDS := ["screwdriver", "pliers", "case_opener", "tweezers", "rust_brush"]     ## the second roll, behind the first
const ROLL2_GAP := 0.05
const ROLL2_LEN := 0.26
const ROLL2_LIFT := {"pliers": 0.025}      ## the pliers' long handles hang lower than the rest: seated a little higher
const ROLL2_AHEAD := 0.34                 ## its middle, this far beyond the first roll's (away from you)
const BACK_ROW := {}                                       ## (the oil can and the adhesive now lie in their lanes on the tool mat)
const PEGGED := {}    ## (z along the board)
const IN_TRAY := ["needle_thread"]

func setup(at: Vector3, along: Vector3, across: Vector3) -> void:
	along = along.normalized()
	across = across.normalized()
	_at = at
	_along = along
	_across = across
	_make_roll("ToolRoll", "tool_mat_4", Vector2(0.30, ROLL_GAP * ROLL_KINDS.size() + 0.03), at, along, across, true)
	_make_roll("ToolRoll2", "tool_mat2_5", Vector2(ROLL2_LEN, ROLL2_GAP * ROLL2_KINDS.size() + 0.03), at + along * ROLL2_AHEAD, along, across, false)
	for i in KINDS.size():
		var kind := KINDS[i]
		var m := _build(kind)
		m.name = kind
		add_child(m)
		models[kind] = m
		var lie: float = m.get_meta("lie")
		var slot := ROLL_KINDS.find(kind)
		if PEGGED.has(kind):                                 ## hung on the board by its handle end, its tip down
			rests[kind] = Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(Shop.PEG_X, 1.46 - float(m.get_meta("length")), float(PEGGED[kind])))
			m.global_transform = rests[kind]
			continue
		if BACK_ROW.has(kind):
			var by := -along
			var bx := across
			var bz := bx.cross(by)
			if bz.y < 0.0:
				bx = -bx
				bz = -bz
			rests[kind] = Transform3D(Basis(bx, by, bz), Vector3(4.47, Shop.COUNTER_TOP + 0.004 + lie, float(BACK_ROW[kind])))
			m.global_transform = rests[kind]
			continue
		if kind in IN_TRAY:                                  ## laid across the parts tray
			var ty := -along
			var tx := across
			var tz := tx.cross(ty)
			if tz.y < 0.0:
				tx = -tx
				tz = -tz
			rests[kind] = Transform3D(Basis(tx, ty, tz), Shop.WORK_TRAY + Vector3(0.0, 0.0, -0.055) + along * 0.095 + Vector3(0, 0.014 + lie, 0))
			m.global_transform = rests[kind]
			continue
		if kind in ROLL2_KINDS:
			rests[kind] = _rest(kind, ROLL2_KINDS.find(kind), ROLL2_KINDS.size())
		else:
			rests[kind] = _rest(kind, slot, ROLL_KINDS.size())
		m.global_transform = rests[kind]
	fx = CPUParticles3D.new()
	fx.emitting = false
	fx.amount = 14
	fx.lifetime = 0.5
	fx.local_coords = false
	var q := QuadMesh.new()
	q.size = Vector2(0.0035, 0.0035)
	var qm := StandardMaterial3D.new()
	qm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	qm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	qm.vertex_color_use_as_albedo = true
	qm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	q.material = qm
	fx.mesh = q
	fx.direction = Vector3(0, 1, 0)
	fx.spread = 55.0
	fx.initial_velocity_min = 0.04
	fx.initial_velocity_max = 0.11
	fx.gravity = Vector3(0, -0.35, 0)
	fx.scale_amount_min = 0.6
	fx.scale_amount_max = 1.2
	var ramp := Gradient.new()
	ramp.set_color(0, Color(1, 1, 1, 0.9))
	ramp.set_color(1, Color(1, 1, 1, 0.0))
	fx.color_ramp = ramp
	fx.name = "ToolFx"
	add_child(fx)

func _make_roll(nm: String, tex: String, size: Vector2, at: Vector3, along: Vector3, across: Vector3, with_curl: bool) -> void:
	var roll := MeshInstance3D.new()
	var rb := PlaneMesh.new()                                ## (a plane, so the whole texture lies on it; a box would show only a slice)
	rb.size = size
	roll.mesh = rb
	var skin := StandardMaterial3D.new()                     ## a tan canvas tool roll, a stitched pocket to each tool (tools/make_toolmat.py)
	skin.albedo_texture = load("res://assets/shop/%s.png" % tex) as Texture2D
	skin.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	skin.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	skin.alpha_scissor_threshold = 0.5
	skin.roughness = 1.0
	skin.metallic_specular = 0.15
	roll.material_override = skin
	roll.name = nm
	add_child(roll)
	roll.global_transform = Transform3D(_flat(along, across), at + Vector3(0, 0.002, 0))
	if not with_curl:
		return
	var curl := MeshInstance3D.new()                         ## the mat's far end, rolled up along its edge, with a strap round it
	var cm := CylinderMesh.new()
	cm.top_radius = 0.019
	cm.bottom_radius = 0.019
	cm.height = rb.size.y - 0.01
	cm.radial_segments = 14
	curl.mesh = cm
	var roll_skin := StandardMaterial3D.new()
	roll_skin.albedo_texture = load("res://assets/shop/tool_mat_roll.png") as Texture2D
	roll_skin.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	roll_skin.roughness = 1.0
	curl.material_override = roll_skin
	curl.name = "Curl"
	roll.add_child(curl)
	curl.transform = Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(rb.size.x * 0.5 + 0.014, 0.017, 0.0))
	var strap := MeshInstance3D.new()
	var sm := CylinderMesh.new()
	sm.top_radius = 0.0205
	sm.bottom_radius = 0.0205
	sm.height = 0.012
	sm.radial_segments = 14
	strap.mesh = sm
	strap.material_override = _mat(Color(0.30, 0.19, 0.10), 0.8)
	roll.add_child(strap)
	strap.transform = Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(rb.size.x * 0.5 + 0.014, 0.017, 0.05))

var _at := Vector3.ZERO
var _along := Vector3.RIGHT
var _across := Vector3.BACK
## Where `kind` lies in pocket `slot` of `n` on its roll: the pockets stand about the roll's middle, handles toward you.
func _rest(kind: String, slot: int, n: int) -> Transform3D:
	var lie: float = (models[kind] as Node3D).get_meta("lie")
	var y := -_along
	var x := _across
	var z := x.cross(y)
	if z.y < 0.0:
		x = -x
		z = -z
	if kind in ROLL2_KINDS:
		var c := _at + _along * ROLL2_AHEAD + _across * ((float(slot) - (n - 1) * 0.5) * ROLL2_GAP)
		return Transform3D(Basis(x, y, z), c + _along * (0.065 + float(ROLL2_LIFT.get(kind, 0.0))) + Vector3(0, 0.004 + lie, 0))
	var side := _across * ((float(slot) - (n - 1) * 0.5) * ROLL_GAP)
	if kind == "cloth":                                      ## the cloth lies flat, as folded
		return Transform3D(Basis(), _at + side + _along * 0.085 + Vector3(0, 0.0045, 0))
	return Transform3D(Basis(x, y, z), _at + side + _along * 0.1 + Vector3(0, 0.004 + lie, 0))

## Each roll is only as big as the tools that have arrived for it, packed side by side.
func _refit(owned: Array) -> void:
	for cfg: Array in [["ToolRoll", "tool_mat_%d", ROLL_KINDS, ROLL_GAP], ["ToolRoll2", "tool_mat2_%d", ROLL2_KINDS, ROLL2_GAP]]:
		var roll := get_node_or_null(cfg[0] as String) as MeshInstance3D
		if roll == null:
			continue
		var have: Array = (cfg[2] as Array).filter(func(k: String) -> bool: return k in owned)
		var n: int = maxi(have.size(), 1)
		(roll.mesh as PlaneMesh).size.y = n * float(cfg[3]) + 0.03
		(roll.material_override as StandardMaterial3D).albedo_texture = load("res://assets/shop/%s.png" % (cfg[1] as String % n)) as Texture2D
		var curl := roll.get_node_or_null("Curl") as MeshInstance3D
		if curl != null:
			(curl.mesh as CylinderMesh).height = n * float(cfg[3]) + 0.02
		for i in have.size():
			var k: String = have[i]
			rests[k] = _rest(k, i, n)
			if k != held:
				(models[k] as Node3D).global_transform = rests[k]

func _flat(along: Vector3, across: Vector3) -> Basis:
	return Basis(along, Vector3.UP, along.cross(Vector3.UP)).orthonormalized() if absf(along.dot(Vector3.UP)) < 0.9 else Basis()

## Only the tools that have arrived lie on the roll, and with none there's no roll.
func set_owned(owned: Array) -> void:
	_refit(owned)
	for k: String in KINDS:
		if models.has(k):
			(models[k] as Node3D).visible = k in owned
	var roll := get_node_or_null("ToolRoll") as Node3D
	if roll != null:
		roll.visible = not owned.is_empty()
	var roll2 := get_node_or_null("ToolRoll2") as Node3D
	if roll2 != null:
		roll2.visible = ROLL2_KINDS.any(func(k: String) -> bool: return k in owned)

## Takes `kind` in hand (putting down whatever is held first).
func pick(kind: String) -> void:
	if not INFO.has(kind):
		return
	if held == kind and state != "putdown":
		return
	if held != "" and state != "rest":
		_queue = kind
		if state != "putdown":
			put_down()
		return
	held = kind
	_pinch = 0.0
	state = "pickup"
	_t = 0.0
	_from = (models[kind] as Node3D).global_transform
	Sound.play("tool_pick", -6.0, randf_range(0.95, 1.05))

## Lays the held tool back on its place on the roll.
func put_down() -> void:
	if held == "" or state == "rest" or state == "putdown":
		return
	state = "putdown"
	_t = 0.0
	_from = (models[held] as Node3D).global_transform
	touching = false
	fx.emitting = false

## True while a tool is in hand, ready to work.
func in_hand() -> bool:
	return state == "idle" or state == "contact"

## Each frame. `aim`: {} when there's nothing to aim at, else "origin" and "dir" (the eye's ray through the mouse), "hand_dir" (the way
## your hand comes in: from the right, below, a little nearer than the piece), "right" (the view's right), "far" (how far out to hover when the ray misses), "hit" (bool) with "pos" and "normal"
## (facing the eye) where it meets the piece, "press" (the button held), "moving" (rubbing this frame).
func update(delta: float, aim: Dictionary) -> void:
	_clock += delta
	if held == "":
		touching = false
		return
	var m: Node3D = models[held]
	var target: Transform3D = _target(aim) if not aim.is_empty() else (m.global_transform if state != "pickup" else rests[held])
	match state:
		"pickup":
			_t = minf(1.0, _t + delta / PICK_TIME)
			m.global_transform = _arc(_from, target, _t)
			if _t >= 1.0:
				state = "idle"
				_fx_for(held)
		"putdown":
			_t = minf(1.0, _t + delta / PICK_TIME)
			m.global_transform = _arc(_from, rests[held], _t)
			_reset_parts(m)
			if _t >= 1.0:
				m.global_transform = rests[held]
				Sound.play("tool_down", -6.0, randf_range(0.95, 1.05))
				state = "rest"
				held = ""
				tip_world = Vector3.INF
				if _queue != "":
					var nxt := _queue
					_queue = ""
					pick(nxt)
				return
		_:
			var press: bool = aim.get("press", false) and aim.get("hit", false)
			state = "contact" if press else "idle"
			m.global_transform = _animate(m, target, aim, press, delta)
	_pose = m.global_transform
	tip_world = target.origin if state == "contact" and held in ["soft_brush", "cloth"] else m.global_position
	if state in ["idle", "contact", "pickup"] and aim.get("hit", false) and held in ["soft_brush", "cloth"]:
		# The cleaning pad has width. A clear line along the handle alone
		# still lets its corners clip through a tilted lid or case.
		m.global_position += _pad_clearance(m, aim["pos"], aim["normal"])
	axis_world = m.global_transform.basis.y.normalized()
	normal_world = aim.get("normal", normal_world)
	touching = state == "contact"
	_feedback(aim, delta)
	_was_pressing = touching

## Lift the visible pad only enough to clear the contact plane. Scrubbing and
## effects still use the exact hit point, rather than the offset display mesh.
func _pad_clearance(tool: Node3D, point: Vector3, normal: Vector3) -> Vector3:
	var low := INF
	for part: Node3D in tool.get_children():
		if not part is MeshInstance3D or not part.visible:
			continue
		var shape: MeshInstance3D = part
		var box := shape.get_aabb()
		var xf := shape.global_transform
		var center := xf * box.get_center()
		var half := box.size * 0.5
		var extent := absf(normal.dot(xf.basis.x)) * half.x + absf(normal.dot(xf.basis.y)) * half.y + absf(normal.dot(xf.basis.z)) * half.z
		low = minf(low, normal.dot(center - point) - extent)
	return normal * maxf(0.0, 0.0008 - low)

## Where the held tool should be, before its own movement: the tip on the surface (or hovering), the handle toward your hand.
func _target(aim: Dictionary) -> Transform3D:
	var info: Dictionary = INFO[held]
	var dir: Vector3 = aim["dir"]
	var tip: Vector3
	var n: Vector3
	if aim.get("hit", false):
		n = aim["normal"]
		tip = aim["pos"] + n * (0.0 if aim.get("press", false) else HOVER)
	else:
		n = -dir
		tip = aim["origin"] + dir * float(aim.get("far", 0.6))
	var to_hand: Vector3 = aim["hand_dir"]
	var axis := n.slerp(to_hand, float(info["lean"])).normalized() if n.dot(to_hand) > -0.95 else n
	if aim.get("hit", false):
		axis = _clear(tip, axis, -dir)
	return Transform3D(_frame(axis, aim["right"]), tip)

## Swings `axis` toward the eye (`to_eye`) until the tool's length up it no longer runs into the piece.
func _clear(tip: Vector3, axis: Vector3, to_eye: Vector3) -> Vector3:
	if item_body == null or not is_instance_valid(item_body) or not is_inside_tree():
		return axis
	var space := get_world_3d().direct_space_state
	var len: float = (models[held] as Node3D).get_meta("length")
	for k in 4:
		var a := axis.slerp(to_eye, float(k) / 3.0).normalized()
		var q := PhysicsRayQueryParameters3D.create(tip + a * 0.008, tip + a * len)
		q.hit_back_faces = true
		var hit := space.intersect_ray(q)
		if hit.is_empty() or hit.get("collider") != item_body:
			if k > 0:
				clipped_fix += 1
			return a
	return to_eye

func _frame(y: Vector3, right: Vector3) -> Basis:
	y = y.normalized()
	var x := (right - y * right.dot(y))
	if x.length_squared() < 1e-6:
		x = y.cross(Vector3.FORWARD)
	x = x.normalized()
	return Basis(x, y, x.cross(y)).orthonormalized()

## From `a` to `b` at `t`, eased, lifting up and over on the way (as a hand does).
func _arc(a: Transform3D, b: Transform3D, t: float) -> Transform3D:
	var e := t * t * (3.0 - 2.0 * t)
	var p := a.origin.lerp(b.origin, e) + Vector3(0, sin(PI * t) * 0.05, 0)
	var q := a.basis.get_rotation_quaternion().slerp(b.basis.get_rotation_quaternion(), e)
	return Transform3D(Basis(q), p)

## The held tool's own movement: breathing while it hovers, working while pressed. The tip stays on the surface while working.
func _animate(m: Node3D, target: Transform3D, aim: Dictionary, press: bool, delta: float) -> Transform3D:
	var b := target.basis
	var tip := target.origin
	_reset_parts(m)
	if held == "tweezers" or held == "pliers":              ## closing on what they're pressed to, held, and opening again as you let go
		_pinch = move_toward(_pinch, 1.0 if press else 0.0, delta * (9.0 if press else 6.0))
		var shut := smoothstep(0.0, 1.0, _pinch) * (PINCH_ANGLE if held == "tweezers" else 0.07)
		_part(m, "arm_a").rotation.z = -shut
		_part(m, "arm_b").rotation.z = shut
	if not press:
		var bob := sin(_clock * 2.3) * 0.0025
		var n: Vector3 = aim.get("normal", b.y)
		tip += n * (bob + 0.0025)
		b = b.rotated(b.x, sin(_clock * 1.4) * 0.03)
		m.global_transform = Transform3D(_pose.basis.slerp(b, clampf(delta * 14.0, 0.0, 1.0)).orthonormalized(), tip)
		return m.global_transform
	var moving: bool = aim.get("moving", false)
	var n: Vector3 = aim["normal"]
	match held:
		"soft_brush", "rust_brush":
			var fast := 22.0 if held == "rust_brush" else 14.0
			var amp := (0.2 if held == "soft_brush" else 0.1) * (1.0 if moving else 0.35)
			b = b.rotated(b.x, sin(_clock * fast) * amp)
			var give := absf(sin(_clock * fast)) * (1.0 if moving else 0.3)
			if held == "soft_brush":                             ## soft hair gives much more than wire
				_squash(_part(m, "head"), 0.8 - 0.08 * give, 1.16 + 0.12 * give)
			else:
				_squash(_part(m, "head"), 0.94 - 0.03 * give, 1.04 + 0.02 * give)
		"cloth":
			var r := 0.003 if moving else 0.001
			var ang := _clock * TAU * 2.5
			tip += (b.x * cos(ang) + b.z * sin(ang)) * r
			var rub := sin(_clock * TAU * 2.5) if moving else 0.0
			_squash(_part(m, "pad"), 0.72, 1.09)
			_squash(_part(m, "bunch"), 0.7 + 0.07 * rub, 1.1 - 0.05 * rub)
			_squash(_part(m, "corner"), 0.75 - 0.08 * rub, 1.06)
		"screwdriver":
			_twist += delta * 7.0
			b = _frame(b.y.slerp(n, 0.55), aim["right"])          ## stood up over the screw, turning about its own length
			b = b.rotated(b.y, sin(_twist) * 0.9)
		"oiler":
			_part(m, "body").position.y = float(_part(m, "body").get_meta("y")) - 0.003 * SIZE
		"needle_thread":                                     ## a short stitching motion: in through the seam and back out
			var stitch := (0.5 + 0.5 * sin(_clock * 7.0)) if moving else 0.0
			tip -= b.y * stitch * 0.009
			b = b.rotated(b.x, sin(_clock * 3.5) * 0.12 * (1.0 if moving else 0.3))
		"adhesive":                                          ## dabbed on, the brush giving a little
			b = b.rotated(b.x, sin(_clock * 5.0) * 0.1 * (1.0 if moving else 0.3))
			_squash(_part(m, "brush"), 0.9 - 0.06 * absf(sin(_clock * 5.0)), 1.1)
		"case_opener":                                       ## a small controlled lever at the lip, and back
			b = b.rotated(b.x, -0.32 * smoothstep(0.0, 1.0, absf(sin(_clock * 1.6))))
	tip = _onto(tip, n)
	return Transform3D(b.orthonormalized(), tip)

## Puts `p` back onto the piece's surface, along `n`.
func _onto(p: Vector3, n: Vector3) -> Vector3:
	if item_body == null or not is_instance_valid(item_body) or not is_inside_tree():
		return p
	var q := PhysicsRayQueryParameters3D.create(p + n * 0.012, p - n * 0.012)
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	return hit["position"] if not hit.is_empty() and hit.get("collider") == item_body else p

## Sounds and specks, while working.
var metal_finish := false

func _feedback(aim: Dictionary, delta: float) -> void:
	var info: Dictionary = INFO[held]
	var moving: bool = aim.get("moving", false)
	var started := touching and not _was_pressing
	_sound_t -= delta
	var sound := false
	if touching:
		var every := float(info["every"])
		if every > 0.0 and (moving or held == "screwdriver") and _sound_t <= 0.0:
			sound = true
			_sound_t = every * randf_range(0.85, 1.2)
		elif every <= 0.0 and started:
			sound = true
	if sound:
		contacts += 1
		var pitch := randf_range(0.94, 1.06)
		if held in ["cloth", "soft_brush"]:
			pitch *= 1.16 if metal_finish else 0.92
		Sound.play(String(info["sound"]), -9.0, pitch)
	if info["fx"] == null or not touching:
		fx.emitting = false
		return
	fx.global_transform = Transform3D(_frame(aim["normal"], aim["right"]), tip_world)
	if held == "oiler" or held == "adhesive":
		if started:
			fx.restart()                                         ## a drop or two, once per dab
		return
	fx.emitting = moving

## Sets the specks up for `kind` (once, when it's taken up: changing them while they fly would restart them).
func _fx_for(kind: String) -> void:
	fx.emitting = false
	var col = INFO[kind]["fx"]
	if col == null:
		return
	fx.color = col
	match kind:
		"oiler", "adhesive":
			fx.amount = 2
			fx.one_shot = true
			fx.explosiveness = 1.0
			fx.gravity = Vector3(0, -1.2, 0)
			fx.initial_velocity_min = 0.0
			fx.initial_velocity_max = 0.02
		"cloth":
			fx.amount = 6
			fx.one_shot = false
			fx.explosiveness = 0.0
			fx.gravity = Vector3.ZERO
			fx.initial_velocity_min = 0.01
			fx.initial_velocity_max = 0.03
		_:
			fx.amount = 14
			fx.one_shot = false
			fx.explosiveness = 0.0
			fx.gravity = Vector3(0, -0.35, 0)
			fx.initial_velocity_min = 0.04
			fx.initial_velocity_max = 0.11

## Presses a part flatter (`k` of its height, `w` wider) keeping its bottom, the working face, where it was: on the surface.
func _squash(p: Node3D, k: float, w: float) -> void:
	p.scale = Vector3(w, k, w) * SIZE
	p.position.y = float(p.get_meta("y")) * k

func _part(m: Node3D, pname: String) -> Node3D:
	var p := m.get_node_or_null(pname) as Node3D
	return p if p != null else m

func _reset_parts(m: Node3D) -> void:
	for c in m.get_children():
		if c.has_meta("y"):
			(c as Node3D).position.y = c.get_meta("y")
		(c as Node3D).scale = Vector3.ONE * SIZE
		if String(c.name).begins_with("arm_"):
			(c as Node3D).rotation.z = c.get_meta("open")

# ---- the models: origin at the working tip, +Y up the handle ------------------------------------------------------------------------

static func _mat(c: Color, rough: float = 0.6, metal: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	m.metallic = metal
	return m

static var _skins := {}

## The two surfaces every tool shares: the pixel atlas, matte (wood, hair, cloth) or metal.
static func _skin(metal: bool) -> StandardMaterial3D:
	if not _skins.has(metal):
		var m := StandardMaterial3D.new()
		m.albedo_texture = load("res://assets/handtools/tool_atlas.png") as Texture2D
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		m.roughness = 0.42 if metal else 0.82
		m.metallic = 0.45 if metal else 0.0
		_skins[metal] = m
	return _skins[metal]

## [length up the handle, half thickness as it lies on the roll], metres before SIZE.
const SHAPE := {"soft_brush": [0.15, 0.009], "rust_brush": [0.13, 0.0065], "cloth": [0.03, 0.001], "screwdriver": [0.125, 0.007],
	"tweezers": [0.115, 0.004], "oiler": [0.09, 0.0155], "pliers": [0.142, 0.007], "needle_thread": [0.144, 0.011], "adhesive": [0.133, 0.0155],
	"case_opener": [0.112, 0.008]}

static func _build(kind: String) -> Node3D:
	var r := Node3D.new()
	var src := (load("res://assets/handtools/%s.glb" % kind) as PackedScene).instantiate()
	for found in src.find_children("*", "MeshInstance3D", true, false):
		var mi := found as MeshInstance3D
		var part := mi.duplicate() as MeshInstance3D
		part.name = mi.name
		part.owner = null
		for s in part.mesh.get_surface_count():
			var from := part.mesh.surface_get_material(s)
			part.set_surface_override_material(s, _skin(from != null and from.resource_name.begins_with("metal")))
		part.position = mi.position * SIZE
		part.scale = Vector3.ONE * SIZE
		part.set_meta("y", mi.position.y * SIZE)
		if String(part.name).begins_with("arm_"):
			part.set_meta("open", 0.0)
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		r.add_child(part)
	src.free()
	r.set_meta("length", float(SHAPE[kind][0]) * SIZE)
	r.set_meta("lie", float(SHAPE[kind][1]) * SIZE)
	return r
