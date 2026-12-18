extends RefCounted
class_name Outside
## What you see through the shop window: the snowed-in mountain town of Timberline. A snowfield, a cottage across the lane, pines,
## the big Meshy peaks far off in the haze, a winter sky and snow falling past the glass. Models come from Timberline (assets/outside).
## Everything out here is on render layer 2, lit by its own cold sun that never reaches inside the shop.
##
## From behind the counter (eye at 0, 1.62, 0.35) the window (x 0.3..2.5, y 0.9..2.4, z -4) looks out toward +x, -z,
## about one metre right for every three metres out, so the view is built along that line.

const LAYER := 2
const DIR := "res://assets/outside/%s.glb"

## Loads a model, scales it so it is `h` tall, stands it on the ground at `pos`, turned `yaw`, on the outside layer.
static func _place(root: Node3D, file: String, pos: Vector3, h: float, yaw: float = 0.0, stretch: Vector3 = Vector3.ONE) -> Node3D:
	var path := DIR % file
	if not ResourceLoader.exists(path):
		return null
	var m := (load(path) as PackedScene).instantiate() as Node3D
	var box := AABB()
	var first := true
	for mi in m.find_children("*", "MeshInstance3D", true, false):
		var inst := mi as MeshInstance3D
		inst.layers = LAYER
		# Sub-pixel pine needles and distant mountains need fewer triangles.
		if file == "TREE_meshy_pine" or file.begins_with("MTN_"):
			inst.lod_bias = 0.38 if pos.length() > 25.0 else 0.75
		inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var b := inst.get_aabb()
		box = b if first else box.merge(b)
		first = false
	var s := h / maxf(box.size.y, 0.001)
	var holder := Node3D.new()
	holder.position = pos
	holder.rotation.y = yaw
	holder.scale = stretch * s
	m.position = Vector3(-box.get_center().x, -box.position.y, -box.get_center().z)
	holder.add_child(m)
	root.add_child(holder)
	return holder

static func _mesh(root: Node3D, mesh: Mesh, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.layers = LAYER
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)
	return mi

static func build(root: Node3D) -> Node3D:
	var out := Node3D.new()
	out.name = "Outside"
	root.add_child(out)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1907
	# the cold sun, only for the outside layer
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.5, 0.9, 0)
	sun.light_energy = 1.1
	sun.light_color = Color(0.92, 0.95, 1.0)
	sun.light_cull_mask = LAYER
	sun.shadow_enabled = false
	out.add_child(sun)
	_sun = sun
	# the snowfield, in Timberline's pixel snow
	var snow := StandardMaterial3D.new()
	_snow = snow
	snow.albedo_color = Color(0.93, 0.95, 1.0)
	snow.roughness = 0.95
	var tex := load("res://assets/outside/T_snow_pixel.png") as Texture2D
	if tex != null:
		snow.albedo_texture = tex
		snow.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		snow.uv1_triplanar = true
		snow.uv1_world_triplanar = true
		snow.uv1_scale = Vector3.ONE * 0.25
	var ground := PlaneMesh.new()
	ground.size = Vector2(900, 700)
	_mesh(out, ground, Vector3(120, 0, -354.2), snow)
	# the lane past the shop: trodden snow, a little greyer
	var lane_m := snow.duplicate() as StandardMaterial3D
	_lane = lane_m
	lane_m.albedo_color = Color(0.78, 0.8, 0.86)
	var lane := PlaneMesh.new()
	lane.size = Vector2(120, 3.2)
	_mesh(out, lane, Vector3(10, 0.01, -7.6), lane_m)
	# across the lane: a cottage, and a fence along it
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color(0.3, 0.21, 0.15)
	var post := BoxMesh.new()
	post.size = Vector3(0.1, 0.9, 0.1)
	var rail := BoxMesh.new()
	rail.size = Vector3(2.0, 0.07, 0.05)
	for k in 9:
		var x := -1.0 + k * 2.0
		_mesh(out, post, Vector3(x, 0.45, -9.6), wood)
		if k < 8:
			_mesh(out, rail, Vector3(x + 1.0, 0.7, -9.6), wood)
			_mesh(out, rail, Vector3(x + 1.0, 0.35, -9.6), wood)
	# pines: a few close ones by the lane, then the forest getting thicker toward the hills
	for p: Vector3 in [Vector3(1.2, 0, -11.5), Vector3(11.5, 0, -12.5), Vector3(-1.5, 0, -18.0), Vector3(14.0, 0, -20.0)]:
		_place(out, "TREE_meshy_pine", p, rng.randf_range(6.5, 9.0), rng.randf() * TAU)
	for i in 80:                                               ## either side of the line of sight, leaving a clear way to the peaks
		var z := -rng.randf_range(28.0, 140.0)
		var side := -1.0 if rng.randf() < 0.5 else 1.0
		var x := absf(z) * (0.33 + side * rng.randf_range(0.1, 0.55))
		_place(out, "TREE_meshy_pine", Vector3(x, 0, z), rng.randf_range(7.0, 13.0), rng.randf() * TAU)
	# the rest of the town along the lane, and the forest behind it: this is what the door's window looks out on (left of the
	# shop window's view, about x = -0.55 |z| from behind the counter)
	cabin(out, Vector3(-7.5, 0, -15.5), 0.35, 6.0, 5.0)
	cabin(out, Vector3(-17.0, 0, -27.5), -0.25, 7.5, 6.0)
	cabin(out, Vector3(-30.0, 0, -45.0), 0.7, 6.5, 5.5)
	cabin(out, Vector3(6.5, 0, -24.0), -0.45, 6.0, 5.0)
	cabin(out, Vector3(5.0, 0, -44.0), -0.6, 6.5, 5.5)
	for i in 45:
		var z2 := -rng.randf_range(11.0, 110.0)
		var x2 := -absf(z2) * rng.randf_range(0.25, 1.1) - 2.5
		if Vector2(x2, z2).distance_to(Vector2(-7.5, -15.0)) < 5.0 or Vector2(x2, z2).distance_to(Vector2(-17.0, -27.0)) < 7.0:
			continue                                             ## leave the houses their gardens
		_place(out, "TREE_meshy_pine", Vector3(x2, 0, z2), rng.randf_range(6.0, 12.0), rng.randf() * TAU)
	for i in 7:
		_place(out, "PL_snowbush", Vector3(rng.randf_range(-2.0, 16.0), 0, -rng.randf_range(10.5, 22.0)), rng.randf_range(0.4, 0.8), rng.randf() * TAU)
	# behind and beside the shop (only seen in the closing and opening shots from the lane): snow, pines, and two more peaks
	var back := PlaneMesh.new()
	back.size = Vector2(300, 90)
	_mesh(out, back, Vector3(0, -0.02, 40.8), snow)                ## from the shop's front wall back; the shop's floor covers it inside
	for p2: Vector3 in [Vector3(-13.5, 0, 9.5), Vector3(-9.0, 0, 4.0), Vector3(-5.0, 0, 9.0), Vector3(8.0, 0, -1.0), Vector3(9.5, 0, 5.5),
			Vector3(4.0, 0, 11.0), Vector3(-1.5, 0, 14.0), Vector3(-13.0, 0, 12.0), Vector3(12.0, 0, 14.0), Vector3(-18.0, 0, 3.0),
			Vector3(17.0, 0, 2.0), Vector3(2.5, 0, 22.0), Vector3(-8.0, 0, 24.0)]:
		_place(out, "TREE_meshy_pine", p2, rng.randf_range(7.0, 11.0), rng.randf() * TAU)
	# a stand of tall pines right behind the roof, so the shop sits in the forest when you see it from the lane
	for p3: Vector3 in [Vector3(-3.5, 0, 7.0), Vector3(1.0, 0, 8.5), Vector3(4.5, 0, 7.5), Vector3(-6.0, 0, 11.0), Vector3(-0.5, 0, 13.0),
			Vector3(3.0, 0, 16.0), Vector3(7.0, 0, 12.0), Vector3(-4.0, 0, 18.0)]:
		_place(out, "TREE_meshy_pine", p3, rng.randf_range(11.0, 15.0), rng.randf() * TAU)
	# and a range behind it all, near enough to stand clear of the haze and fill the sky over the roof
	## (shallow front to back: a peak's foot is about twice its height across, and must stay well clear of the town)
	_place(out, "MTN_peak_2", Vector3(-110, -2, 215), 62.0, 1.0, Vector3(2.6, 1, 0.9))
	_place(out, "MTN_peak_1", Vector3(5, -2, 240), 80.0, 0.0, Vector3(2.8, 1, 0.9))
	_place(out, "MTN_peak_3", Vector3(120, -2, 220), 60.0, 0.0, Vector3(2.6, 1, 0.9))
	_place(out, "MTN_peak_0", Vector3(-45, -2, 300), 76.0, 0.3, Vector3(3.0, 1, 1.0))
	# the mountains, far off: Timberline's Meshy peaks, wide and tall enough to fill the top of the window
	## low enough that their tops sit inside the window (from the counter it shows up to ~0.18 rad above eye level), wide like a range
	var peaks := [
		["MTN_peak_1", Vector3(95, -2, -300), 30.0, 0.4, Vector3(3.2, 1, 2.4)],
		["MTN_peak_0", Vector3(150, -2, -390), 38.0, 2.1, Vector3(3.4, 1, 2.6)],
		["MTN_peak_2", Vector3(40, -2, -350), 26.0, 4.0, Vector3(3.4, 1, 2.6)],
		["MTN_peak_3", Vector3(215, -2, -330), 28.0, 1.0, Vector3(3.2, 1, 2.6)],
		["MTN_peak_0", Vector3(-30, -2, -420), 34.0, 5.3, Vector3(3.4, 1, 2.6)],
	]
	for p: Array in peaks:
		_place(out, p[0], p[1], p[2], p[3], p[4])
	out.add_child(snowfall())
	_forest(out)
	return out

# ---- the snow in the air -----------------------------------------------------------------------------------------------------------

const FLAKES := 9000

## Falling snow wherever you look out of doors: before the shop, past its windows, round the whole view from the lane. One draw
## call, moved wholly by its shader (shaders/snowfall.gdshader), which also keeps it out of the shop and from under the porch.
static func snowfall() -> MultiMeshInstance3D:
	var flake := QuadMesh.new()
	flake.size = Vector2.ONE
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/snowfall.gdshader") as Shader
	flake.material = mat
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = flake
	many.instance_count = FLAKES
	for i in FLAKES:
		many.set_instance_transform(i, Transform3D.IDENTITY)
	var snow := MultiMeshInstance3D.new()
	snow.name = "Snowfall"
	snow.multimesh = many
	snow.custom_aabb = AABB(Vector3(-500, -10, -500), Vector3(1000, 60, 1000))   ## (the shader moves them: never culled away)
	snow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	snow.layers = LAYER
	return snow

# ---- the forest round about -------------------------------------------------------------------------------------------------------

## Added trees and animals stand behind the shop only (z >= 0, the side away from the lane): they fill the shots from the lane, at
## the start of the game and at closing, and nothing new is seen from the shop's windows. Kept clear: the shop and the animals' patches.
const CLEARINGS := [Rect2(-4.5, -9.0, 10.5, 15.0), Rect2(-13.0, -4.0, 8.5, 11.5), Rect2(5.5, -5.5, 3.5, 6.0)]

static func _clear_of(p: Vector2) -> bool:
	for r: Rect2 in CLEARINGS:
		if r.has_point(p):
			return false
	return true

## More of the same Meshy pine round the back of the shop.
static func _forest(out: Node3D) -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = 5150
	var placed: Array[Vector2] = []
	var spot := func(area: Rect2, gap: float) -> Vector2:
		for i in 20:
			var p := Vector2(dice.randf_range(area.position.x, area.end.x), dice.randf_range(area.position.y, area.end.y))
			if not _clear_of(p):
				continue
			var free := true
			for q: Vector2 in placed:
				if p.distance_to(q) < gap:
					free = false
					break
			if free:
				placed.append(p)
				return p
		return Vector2.INF
	## near: round the back of the shop, behind the animals
	for area: Array in [[Rect2(-23, 3, 16, 15), 12], [Rect2(11, 6, 14, 14), 10], [Rect2(-12, 9, 24, 12), 10]]:
		for i in int(area[1]):
			var p: Vector2 = spot.call(area[0], 2.6)
			if p != Vector2.INF:
				_place(out, "TREE_meshy_pine", Vector3(p.x, 0, p.y), dice.randf_range(5.5, 10.0), dice.randf() * TAU)
	## the open side (on the left as seen from the lane): two more pines and one nearer peak close it off
	_place(out, "TREE_meshy_pine", Vector3(22.8, 0, 0.7), 10.0, 0.7)
	_place(out, "TREE_meshy_pine", Vector3(21.0, 0, 6.5), 8.0, 3.9)
	_place(out, "MTN_peak_1", Vector3(100.0, -2.0, 55.0), 34.0, -0.9, Vector3(2.6, 1.0, 1.8))

# ---- who's about in the shots from the lane --------------------------------------------------------------------------------------

## Each pan in or out has one kind of visitor beside the shop, drawn afresh every time: a deer or two, a rabbit or two, or a raven.
## [model, height, speed, flies, how high, patches (x, z): one for each of them, either side of the shop as seen from the lane]
const CAST := {
	"deer": ["ANI_deer", 1.65, 0.55, false, 0.0, [Rect2(-6.8, -3.8, 1.8, 1.8), Rect2(5.9, -4.4, 1.1, 1.6)]],
	"rabbit": ["ANI_rabbit", 0.55, 1.0, false, 0.0, [Rect2(-6.0, -4.6, 1.8, 1.4), Rect2(5.6, -5.2, 1.4, 1.2)]],
	"raven": ["ANI_raven", 0.8, 2.6, true, 3.6, [Rect2(-5.0, -7.0, 6.5, 1.8)]],        ## across the front, over the roof line
}

## Sends the last shot's visitors away and brings new ones. `kind` and `count` are drawn with `dice` unless given. Returns the kind.
static func cast_pan(out: Node3D, dice: RandomNumberGenerator, kind: String = "", count: int = 0) -> String:
	clear_pan(out)
	if kind == "":
		kind = ["deer", "rabbit", "raven"][dice.randi() % 3]
	var c: Array = CAST[kind]
	var patches: Array = (c[5] as Array).duplicate()
	if count <= 0:
		count = dice.randi_range(1, patches.size())
	var first := 0                                           ## one on its own takes the first patch: nothing stands in front of it there
	for i in mini(count, patches.size()):
		var w := Wanderer.new()
		w.patch = patches[(first + i) % patches.size()]
		w.speed = c[2]
		w.flies = c[3]
		w.height = c[4]
		var model := _place(w, String(c[0]), Vector3.ZERO, float(c[1]) * dice.randf_range(0.9, 1.05))
		if model == null:
			w.free()
			continue
		w.body = model
		w.add_to_group("pan_cast")
		out.add_child(w)
		w.start(dice.randi())
	return kind

static func clear_pan(out: Node3D) -> void:
	for n in out.get_children():
		if n.is_in_group("pan_cast"):
			out.remove_child(n)
			n.queue_free()

## A log cabin from Timberline's house kit (assets/kit), put together the way Timberline builds its town: chinked log walls, a pitched
## roof section with a log gable at each end, a panelled door and shuttered windows on the front, a brick chimney up one end, a porch.
## `pos` is the middle of the floor, the front (door) faces +z turned by `yaw`; w across the front, d deep. Outside layer only.
static func cabin(parent: Node3D, pos: Vector3, yaw: float, w: float, d: float) -> Node3D:
	var c := Node3D.new()
	c.position = pos
	c.rotation.y = yaw
	parent.add_child(c)
	var h := 2.6
	var hx := w * 0.5
	var hz := d * 0.5
	var k := func(piece: String, p: Vector3, y: float, size: Vector3) -> void:
		Shop._kit_layer(c, piece, p, y, size, LAYER)
	k.call("HK_wall_plain", Vector3(0, -0.1, -hz), PI, Vector3(w + 0.4, h + 0.1, 0.4))
	k.call("HK_wall_plain", Vector3(0, -0.1, hz), 0.0, Vector3(w + 0.4, h + 0.1, 0.4))
	k.call("HK_wall_chinked", Vector3(-hx, -0.1, 0), -PI * 0.5, Vector3(d, h + 0.1, 0.4))
	k.call("HK_wall_chinked", Vector3(hx, -0.1, 0), PI * 0.5, Vector3(d, h + 0.1, 0.4))
	var span := d + 1.0
	var rise := span * 0.38
	k.call("HK_roof_section", Vector3(0, h - 0.4, 0), PI * 0.5, Vector3(span, rise, w + 0.8))
	for gs: float in [-1.0, 1.0]:
		k.call("HK_gable", Vector3(gs * (hx + 0.02), h - 0.38, 0), gs * PI * 0.5, Vector3(span - 0.12, rise - 0.02, 0.4))
	k.call("HK_door", Vector3(0, 0.1, hz + 0.12), 0.0, Vector3(1.25, 2.2, 0.5))
	for ws: float in [-1.0, 1.0]:
		k.call("HK_window", Vector3(ws * w * 0.31, 0.85, hz + 0.15), 0.0, Vector3(1.9, 1.35, 0.3))
	k.call("HK_window", Vector3(hx + 0.15, 0.85, 0), PI * 0.5, Vector3(1.9, 1.35, 0.3))
	k.call("HK_window", Vector3(-hx - 0.15, 0.85, 0), -PI * 0.5, Vector3(1.9, 1.35, 0.3))
	k.call("HK_chimney_brick", Vector3(-(hx + 0.55), -0.1, 0), 0.0, Vector3(1.1, h + rise + 0.8, 1.1))
	k.call("HK_porch", Vector3(0, 0.0, hz + 1.5), 0.0, Vector3(minf(w - 1.0, 4.2), 2.6, 3.0))
	for mesh in c.find_children("*", "MeshInstance3D", true, false):
		(mesh as MeshInstance3D).lod_bias = 0.5
	return c

## The winter sky behind it all, with haze that swallows the far peaks a little. Applied to the shop's environment
## (inside, the walls hide the sky and the fog is too thin over a few metres to notice).
static func sky_env(env: Environment) -> void:
	var sm := ProceduralSkyMaterial.new()
	sm.sky_top_color = Color(0.5, 0.6, 0.75)
	sm.sky_horizon_color = Color(0.82, 0.85, 0.9)
	sm.ground_horizon_color = Color(0.82, 0.85, 0.9)
	sm.ground_bottom_color = Color(0.7, 0.72, 0.78)
	sm.sun_angle_max = 20.0
	var sky := Sky.new()
	sky.sky_material = sm
	_sky = sm
	_env = env
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.fog_enabled = true
	env.fog_light_color = Color(0.8, 0.84, 0.9)
	env.fog_density = 0.0018
	env.fog_sky_affect = 0.0

# ---- time of day --------------------------------------------------------------------------------------------------------------------

static var _sun: DirectionalLight3D
static var _sky: ProceduralSkyMaterial
static var _env: Environment
static var _snow: StandardMaterial3D
static var _lane: StandardMaterial3D

## The look of the sky at four times of day: morning, midday, sunset, night. Each: sky top, horizon, sun colour, sun energy, sun height (radians
## below level: the light's x rotation), sun bearing, snow brightness, ambient energy. set_time() blends between neighbours.
const TIMES := [
	{"name": "Morning", "top": Color(0.48, 0.6, 0.82), "horizon": Color(0.80, 0.86, 0.95), "sun": Color(0.87, 0.93, 1.0), "energy": 0.85, "pitch": -0.22, "yaw": 2.3, "snow": 0.95, "ambient": 0.35},
	{"name": "Midday", "top": Color(0.36, 0.56, 0.88), "horizon": Color(0.84, 0.9, 0.96), "sun": Color(1.0, 0.98, 0.94), "energy": 1.25, "pitch": -0.95, "yaw": 0.9, "snow": 1.0, "ambient": 0.38},
	{"name": "Sunset", "top": Color(0.3, 0.3, 0.55), "horizon": Color(0.86, 0.64, 0.60), "sun": Color(1.0, 0.72, 0.55), "energy": 0.75, "pitch": -0.1, "yaw": -0.5, "snow": 0.8, "ambient": 0.3},
	{"name": "Night", "top": Color(0.015, 0.02, 0.06), "horizon": Color(0.06, 0.08, 0.16), "sun": Color(0.55, 0.65, 0.95), "energy": 0.28, "pitch": -0.85, "yaw": 1.4, "snow": 0.38, "ambient": 0.22},
]

## t from 0 (morning) to 1 (night), in thirds: 0 morning, 1/3 midday, 2/3 sunset, 1 night.
static func set_time(t: float) -> void:
	if _sky == null:
		return
	t = clampf(t, 0.0, 1.0) * 3.0
	var i := mini(int(t), 2)
	var f := t - float(i)
	var a: Dictionary = TIMES[i]
	var b: Dictionary = TIMES[i + 1]
	_sky.sky_top_color = (a["top"] as Color).lerp(b["top"], f)
	_sky.sky_horizon_color = (a["horizon"] as Color).lerp(b["horizon"], f)
	_sky.ground_horizon_color = _sky.sky_horizon_color
	_sky.ground_bottom_color = _sky.sky_horizon_color.darkened(0.2)
	_env.fog_light_color = _sky.sky_horizon_color
	_env.ambient_light_energy = lerpf(a["ambient"], b["ambient"], f)
	_sun.light_color = (a["sun"] as Color).lerp(b["sun"], f)
	_sun.light_energy = lerpf(a["energy"], b["energy"], f)
	_sun.rotation = Vector3(lerpf(a["pitch"], b["pitch"], f), lerp_angle(a["yaw"], b["yaw"], f), 0)
	var k := lerpf(a["snow"], b["snow"], f)
	_snow.albedo_color = Color(0.89, 0.94, 1.0) * k
	_lane.albedo_color = Color(0.78, 0.8, 0.86) * k

## The cold outdoor light also lights the shop's walls (layer 1) while the camera is outside.
static func light_front(on: bool) -> void:
	if _sun != null:
		_sun.light_cull_mask = (LAYER | 1) if on else LAYER

static func time_name(t: float) -> String:
	return String(TIMES[clampi(roundi(clampf(t, 0.0, 1.0) * 3.0), 0, 3)]["name"])

# ---- animals ------------------------------------------------------------------------------------------------------------------------

## Who might wander past the window: model, height, speed (m/s), and whether it flies.
const ANIMALS := [
	["ANI_rabbit", 0.35, 2.2, false],
	["ANI_rabbit", 0.3, 1.8, false],
	["wolf_standing", 0.85, 1.6, false],
	["ANI_deer", 1.3, 1.5, false],
	["wolf_standing", 0.75, 1.9, false],
	["ANI_raven", 0.35, 4.5, true],
]

## Sends one animal across the view from the window, from one side to the other, then removes it. Out at 9..22 m, along the line of sight.
static func spawn_animal(root: Node3D, rng: RandomNumberGenerator) -> void:
	var a: Array = ANIMALS[rng.randi() % ANIMALS.size()]
	var z := -rng.randf_range(9.0, 22.0)
	var mid := absf(z) * 0.32                                  ## the middle of the window's view at that distance
	var half := absf(z) * 0.3 + 3.0
	var dir := 1.0 if rng.randf() < 0.5 else -1.0
	var y := rng.randf_range(2.5, 5.0) if a[3] else 0.0
	var from := Vector3(mid - dir * half, y, z)
	var to := Vector3(mid + dir * half, y, z + rng.randf_range(-3.0, 3.0))
	var n := _place(root, String(a[0]), from, float(a[1]))
	if n == null:
		return
	n.look_at(to + Vector3(0, 0, 0.001), Vector3.UP, true)
	if a[3]:
		RavenFlight.rig(n)
	else:
		People.play(n, "walk")
	var secs := from.distance_to(to) / float(a[2])
	var tw := n.create_tween()
	tw.tween_property(n, "position:x", to.x, secs)
	tw.parallel().tween_property(n, "position:z", to.z, secs)
	tw.tween_callback(n.queue_free)
	if a[3]:                                                  ## a raven flaps: a gentle rise and fall
		var bob := n.create_tween().set_loops(int(secs / 0.6) + 1)
		bob.tween_property(n, "position:y", 0.25, 0.3).as_relative().set_trans(Tween.TRANS_SINE)
		bob.tween_property(n, "position:y", -0.25, 0.3).as_relative().set_trans(Tween.TRANS_SINE)
