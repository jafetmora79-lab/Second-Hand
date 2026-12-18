extends RefCounted
class_name Shop
## The shop: a warm little room with plank walls and floor, the counter you stand behind with a velvet mat and a brass lamp on it, shelves of stock,
## a frosted window with snow falling outside, and the door with its bell. You stand at z = 0 looking toward -z; customers come in from the door and
## stop across the counter.

const COUNTER_Z := -0.62
const COUNTER_TOP := 1.0                   ## the glass counter's top, 2.4 m wide
const WING_X := 1.0                        ## the counter's side wings (a U round you): their middles, either side of you
const WING_Z := 0.22
const WING_LEN := 0.88
## the counter's mat, red: in the middle of the counter, filling the customer's opening between the two middle posts (x +-0.26),
## from the rail (z -0.66) to your edge (-0.42)
const MAT := Vector3(0.0, 1.025, -0.545)
const MAT_SIZE := Vector2(0.47, 0.23)
## The banker's lamp stands just right of the mat, its green shade turned to face it: its light falls across the mat, not the counter.
const LAMP_AT := Vector3(0.43, COUNTER_TOP, -0.50)           ## clear of the mat
const LAMP_YAW := -1.25                    ## the lamp faces +Z at 0; this turns it to look along -X, a little toward you
const LAMP_SHADE := Vector3(0.36, COUNTER_TOP + 0.23, -0.50)     ## under the shade: where its light comes from
const LAMP_ON := 3.4                       ## the lamp's light on the mat (pulled off: none at all)
const BULB_ON := 1.3                       ## the glow under its shade
const SHADE_GLOW := 0.8                    ## the light coming through the green glass
const CUSTOMER_SPOT := Vector3(0.0, 0.0, -1.45)
const DOOR := Vector3(-2.2, 0.0, -3.9)
const DOOR_W := 0.92                       ## the opening in the kit's doorway wall, at 3 m wide and 2.95 m tall
const DOOR_H := 2.38
## The room: the walls' middles. The right wall stands EXT further out than it once did, making room for the workshop corner.
const ROOM_L := -3.0
const EXT := 1.75
const ROOM_R := 3.0 + EXT
const ROOM_MID := (ROOM_L + ROOM_R) * 0.5
const ROOM_W := ROOM_R - ROOM_L
const SHELF_X := 2.6                       ## the left shelving unit's distance out from the middle
const SHELF_FRONT := Vector3(3.58, 0.0, -3.63)  ## the second unit: against the front wall, right of the window, facing you
const SHELF_FRONT_H := 2.1
## The openings, in (along the wall, height): the wall's hole, its frame and its glass all come from these.
const DOOR_OPENING := Rect2(-2.66, -0.1, 0.92, 2.48)
const FRONT_WALL_Z := -4.0
const FRONT_WINDOW := Rect2(0.4, 0.87, 2.2, 1.36)   ## along x
const SIDE_WINDOW := Rect2(-0.12, 1.64, 0.76, 0.52) ## the workshop's high window, along z on the right wall
## The line between the customers' side (beyond it, -z) and yours: the counter, and from its ends to the side walls, cupboards with a
## brass-framed glass screen over them and a locked gate. Nobody walks round.
const BARRIER_Z := -0.45
const BARRIER_END := 1.27                  ## where each run meets the counter
const SCREEN_TOP := 1.7
## The restoration workstation, against the right wall. Every place on it is set here; you face +x there, so +z is on your right.
const WORK_BENCH := Rect2(3.78, -0.33, 0.85, 1.19)      ## its top, seen from above: x, z, width (x), length (z); its back on the wall
const WORK_EYE := Vector3(3.06, 1.62, 0.35)             ## where you stand to work (the camera leans in from here)
const WORK_SPOT := Vector3(4.2, 1.17, 0.265)           ## where a piece sits: right over the middle of the mat; it turns about a point just above this
const WORK_TOOL_ROLL := Vector3(4.17, COUNTER_TOP, 0.665)  ## the tool roll's middle, to the right of the piece
const WORK_TRAY := Vector3(4.09, COUNTER_TOP + 0.04, -0.135)      ## the parts tray, to the left of the mat, raised on its little crate: six squares
const TRAY_CELLS := [Vector2(-0.1, 0.055), Vector2(0.0, 0.055), Vector2(0.1, 0.055), Vector2(-0.1, -0.055), Vector2(0.0, -0.055), Vector2(0.1, -0.055)]   ## (x, z) of each square from the tray's middle: the top row holds what the repair at hand needs
const PEG_X := ROOM_R - 0.1 - 0.065                   ## where the tools hang on the pegboard, just off the board (LogWall.HALF_D is 0.1)
const WORK_LAMP_BASE := Vector3(4.52, COUNTER_TOP, -0.23)
const WORK_LAMP_HEAD := Vector3(4.37, 1.43, -0.11)      ## the work lamp's shade: its light falls from here on the piece
## The way on foot between the till and the bench: out through the gap behind the right arm of the counter.
const STATION_PATH := [Vector3(0.0, 1.62, 0.35), Vector3(0.62, 1.62, 0.47), Vector3(1.62, 1.62, 0.47), WORK_EYE]

static func _mat(c: Color, rough: float = 0.8, metal: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	m.metallic = metal
	return m

## A one-sided dark plane facing into the room (yaw 0 faces +z): it fills the chinks between logs seen from inside, and is invisible outside.
static func _backing(root: Node3D, pos: Vector3, size: Vector2, yaw: float, m: Material) -> void:
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = size
	mi.mesh = q
	mi.material_override = m
	mi.position = pos
	mi.rotation.y = yaw
	root.add_child(mi)

static func _pane(parent: Node3D, at: Vector3, size: Vector2, material: Material, yaw := 0.0) -> void:
	var quad := QuadMesh.new()
	quad.size = size - Vector2(0.004, 0.004)
	var pane := MeshInstance3D.new()
	pane.mesh = quad
	pane.material_override = material
	pane.position = at
	pane.rotation.y = yaw
	pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(pane)

static func _box(root: Node3D, pos: Vector3, size: Vector3, m: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	mi.mesh = b
	mi.material_override = m
	mi.position = pos
	root.add_child(mi)
	return mi

## Combine only fixed, opaque construction pieces. Keep separate rooms and
## materials so the renderer can still cull walls independently. No doors,
## glass, moving parts or tools are included.
static func _batch_fixtures(holder: Node3D) -> void:
	var groups := {}
	for child in holder.get_children():
		var part := child as MeshInstance3D
		if part == null or part.get_child_count() != 0 or not part.visible:
			continue
		if not (part.mesh is BoxMesh or (part.mesh is ArrayMesh and holder.name.begins_with("Wall"))):
			continue
		var mat := part.material_override as BaseMaterial3D
		if mat == null or mat.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
			continue
		var key := [mat, part.mesh.get_class()]
		if not groups.has(key):
			groups[key] = []
		groups[key].append(part)
	for key: Array in groups:
		var parts: Array = groups[key]
		if parts.size() < 3:
			continue
		var batch := SurfaceTool.new()
		for part: MeshInstance3D in parts:
			batch.append_from(part.mesh, 0, part.transform)
		var joined := MeshInstance3D.new()
		joined.mesh = batch.commit()
		joined.material_override = key[0]
		holder.add_child(joined)
		for part: MeshInstance3D in parts:
			part.free()

static func build(root: Node3D) -> Dictionary:
	var shop := Node3D.new()
	shop.name = "Shop"
	root.add_child(shop)
	var dark := _mat(Color(0.25, 0.17, 0.11))
	var trim := _mat(Color(0.3, 0.2, 0.13))
	# room: 7.75 m wide, 5 m deep, 2.9 m high, built from Timberline's house kit (assets/kit)
	for fx: float in [-1.5, 1.5]:                              ## plank floor
		for fz: float in [-2.75, -0.25]:
			_kit(shop, "HK_floor_finished", Vector3(fx, -0.06, fz), 0.0, Vector3(3.02, 0.06, 2.52))
	var ext_x := 3.0 + EXT * 0.5                                  ## the middle of the new bay
	for fz: float in [-2.75, -0.25]:
		_kit(shop, "HK_floor_finished", Vector3(ext_x, -0.06, fz), 0.0, Vector3(EXT + 0.02, 0.06, 2.52))
		var c2 := _kit(shop, "HK_floor_finished", Vector3(ext_x, 2.96, fz), 0.0, Vector3(EXT + 0.02, 0.06, 2.52))
		if c2 != null:
			c2.rotation.x = PI
	for fx: float in [-1.5, 1.5]:                              ## plank ceiling: the kit's floorboards, face down
		for fz: float in [-2.75, -0.25]:
			var c := _kit(shop, "HK_floor_finished", Vector3(fx, 2.96, fz), 0.0, Vector3(3.02, 0.06, 2.52))
			if c != null:
				c.rotation.x = PI
	_box(shop, Vector3(ROOM_MID, 3.0, -1.5), Vector3(ROOM_W + 0.4, 0.06, 5.4), dark)          ## the roof boards above it, so no sky shows between planks
	# the walls: unbroken log courses, cut round the door and the windows (scripts/log_wall.gd); panelled below, except the front
	var front_z := FRONT_WALL_Z
	var over := 0.27                                          ## the logs run on past the corners outside, as a cabin's do
	LogWall.build(shop, "WallFront", true, front_z, ROOM_L - over, ROOM_R + over, [DOOR_OPENING, FRONT_WINDOW], 1.0, false)
	LogWall.build(shop, "WallRear", true, 1.0, ROOM_L - over, ROOM_R + over, [], -1.0, true)
	LogWall.build(shop, "WallLeft", false, ROOM_L, -4.0 - over, 1.0 + over, [], 1.0, true)
	LogWall.build(shop, "WallRight", false, ROOM_R, -4.0 - over, 1.0 + over, [SIDE_WINDOW], -1.0, true)
	var stone := _mat(Color(0.2, 0.19, 0.2), 1.0)                                  ## the footing the cabin stands on
	for f: Array in [[Vector3((ROOM_L + DOOR_OPENING.position.x) * 0.5 - 0.1, -0.14, -4.05), Vector3(DOOR_OPENING.position.x - ROOM_L + 0.2, 0.26, 0.3)],
			[Vector3((DOOR_OPENING.end.x + ROOM_R) * 0.5 + 0.1, -0.14, -4.05), Vector3(ROOM_R - DOOR_OPENING.end.x + 0.2, 0.26, 0.3)],
			[Vector3(ROOM_MID, -0.14, 1.05), Vector3(ROOM_W + 0.3, 0.26, 0.3)], [Vector3(ROOM_L - 0.02, -0.14, -1.5), Vector3(0.3, 0.26, 5.3)],
			[Vector3(ROOM_R + 0.02, -0.14, -1.5), Vector3(0.3, 0.26, 5.3)]]:
		_box(shop, f[0], f[1], stone)
	# beams
	for z in [-3.0, -1.5, 0.0]:
		for x: float in [-2.0, 0.0, 2.0]:
			if _prop(shop, "shop/beam", Vector3(x, 2.7, z), 0.0, 0.0, 1, Vector3(2.02, 0.2, 0.22)) == null:
				_box(shop, Vector3(x, 2.8, z), Vector3(2.0, 0.16, 0.18), dark)
		if _prop(shop, "shop/beam", Vector3(ext_x, 2.7, z), 0.0, 0.0, 1, Vector3(EXT + 0.02, 0.2, 0.22)) == null:
			_box(shop, Vector3(ext_x, 2.8, z), Vector3(EXT, 0.16, 0.18), dark)
	# posts only in the corners, where wall meets wall (the one behind the bench is slim, to let it stand against the wall)
	for p: Vector3 in [Vector3(-2.82, 0, -3.84), Vector3(ROOM_R - 0.18, 0, -3.84), Vector3(-2.82, 0, 0.82)]:
		if _prop(shop, "shop/post", p, 0.0, 0.0, 1, Vector3(0.3, 2.95, 0.28)) == null:
			_box(shop, p + Vector3(0, 1.425, 0), Vector3(0.3, 2.95, 0.3), dark)
	_box(shop, Vector3(ROOM_R - 0.11, 1.47, 0.9), Vector3(0.09, 2.94, 0.08), trim)
	for z: float in [-3.0, -1.5, 0.0]:                                        ## a bracket on the wall under each beam's end
		for side: float in [-1.0, 1.0]:
			var wx := (ROOM_L + 0.1) if side < 0.0 else (ROOM_R - 0.1)
			_box(shop, Vector3(wx - side * 0.04, 2.62, z), Vector3(0.1, 0.24, 0.14), trim)
			_rod(shop, Vector3(wx, 2.45, z), Vector3(wx - side * 0.3, 2.72, z), 0.035, trim)
	# the counter: a pawn-shop glass case with security screens (Meshy), its places for the shop's own stock inside, the velvet mat on top
	var case_spots := _glass_counter(shop)
	# the counter's two wings coming back toward you, a U round where you stand (Timberline's plain counter, the same height as the
	# glass case): the security monitor on the left wing, the restoration bench on the right
	## (the U counter's own arms are the wings now: see _glass_counter)
	_counter_mat(shop)
	# the warm light on the mat, from your right so nothing stands between you and the customer; a wall lantern by the window
	_prop(shop, "shop/HK_lantern", Vector3(0.05, 1.75, -3.72), 0.36, -PI * 0.5)       ## plate on the back wall beside the window
	for side: float in [-1.0, 1.0]:                                                     ## one on each side wall, by the counter
		_prop(shop, "shop/HK_lantern", Vector3(-2.7 if side < 0.0 else ROOM_R - 0.3, 1.85, -0.75), 0.4, 0.0 if side < 0.0 else PI)
	var lamp := SpotLight3D.new()                       ## the banker's lamp's light: out from under its shade, onto the middle of the mat
	lamp.position = LAMP_SHADE
	lamp.look_at_from_position(LAMP_SHADE, Vector3(-0.07, COUNTER_TOP, MAT.z), Vector3.UP)
	lamp.spot_angle = 50.0
	lamp.spot_angle_attenuation = 0.5
	lamp.spot_attenuation = 0.35                       ## a gentle falloff: the mat's far edge nearly as bright as its near one, no hot spot by the lamp
	lamp.spot_range = 1.6
	lamp.light_energy = LAMP_ON
	lamp.light_color = Color(1.0, 0.91, 0.77)
	lamp.shadow_enabled = false                       ## (no shadow: in the browser it alone added some twelve seconds to the first frame)
	lamp.set_meta("own", true)
	shop.add_child(lamp)
	var room_light := OmniLight3D.new()
	room_light.position = Vector3(0, 2.5, -1.8)
	room_light.omni_range = 7.0
	room_light.light_energy = 0.85
	room_light.light_color = Color(1.0, 0.86, 0.70)
	shop.add_child(room_light)
	# strings of warm bulbs slung under the beams (Timberline's string lights), in place of a lantern hanging in mid-air
	for z: float in [-3.0, -1.5]:
		for x: float in [-2.0, 0.0, 2.0]:
			_prop(shop, "shop/HK_string_lights", Vector3(x, 2.4, z), 0.0, 0.0, 1, Vector3(1.9, 0.0, 0.0))
	for z: float in [-3.0, -1.5]:
		_prop(shop, "shop/HK_string_lights", Vector3(ext_x, 2.4, z), 0.0, 0.0, 1, Vector3(EXT - 0.1, 0.0, 0.0))
	var side_light := OmniLight3D.new()                     ## the new bay's own warm light
	side_light.position = Vector3(ext_x, 2.3, -0.9)
	side_light.omni_range = 3.4
	side_light.light_energy = 0.55
	side_light.light_color = Color(1.0, 0.84, 0.66)
	shop.add_child(side_light)
	# glass in the shop window: you see the town through it (Outside builds the view), cold light coming in
	var glass := _mat(Color(0.8, 0.88, 0.95, 0.05), 0.05)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.metallic_specular = 0.8
	glass.cull_mode = BaseMaterial3D.CULL_DISABLED
	var fw := FRONT_WINDOW
	var fc := fw.get_center()
	# A single sheet inset into the opening avoids overlapping front and back
	# glass surfaces and keeps its edges away from the timber faces.
	_pane(shop, Vector3(fc.x, fc.y, FRONT_WALL_Z - 0.015), fw.size, glass)
	for mx: float in [fw.position.x + fw.size.x / 3.0, fw.position.x + fw.size.x * 2.0 / 3.0]:
		_box(shop, Vector3(mx, fc.y, FRONT_WALL_Z), Vector3(0.04, fw.size.y - 0.012, 0.06), trim)
	var cold := OmniLight3D.new()
	cold.position = Vector3(fc.x, fc.y + 0.05, -3.3)
	cold.omni_range = 3.5
	cold.light_energy = 0.85
	cold.light_color = Color(0.65, 0.80, 1.0)
	shop.add_child(cold)
	# the workshop's high window: glass, glazing bars, and iron bars across it outside
	var sw := SIDE_WINDOW
	var sc := sw.get_center()
	var iron := _mat(Color(0.1, 0.1, 0.11), 0.5, 0.7)
	_pane(shop, Vector3(ROOM_R + 0.015, sc.y, sc.x), sw.size, glass, PI * 0.5)
	_box(shop, Vector3(ROOM_R, sc.y, sc.x), Vector3(0.05, sw.size.y - 0.012, 0.03), trim)
	for i in 4:
		var bz := sw.position.x + sw.size.x * (i + 0.5) / 4.0
		_box(shop, Vector3(ROOM_R + 0.11, sc.y, bz), Vector3(0.018, sw.size.y + 0.06, 0.018), iron)
	for by: float in [sw.position.y + 0.1, sw.end.y - 0.1]:
		_box(shop, Vector3(ROOM_R + 0.11, by, sc.x), Vector3(0.018, 0.018, sw.size.x + 0.08), iron)
	var daylight := OmniLight3D.new()
	daylight.position = Vector3(ROOM_R - 0.32, sc.y + 0.1, sc.x)
	daylight.omni_range = 1.7
	daylight.light_energy = 0.55
	daylight.light_color = Color(0.65, 0.80, 1.0)
	shop.add_child(daylight)
	# the electric door (Timberline's shop door): hinged on its left, swings in when you buzz someone through
	var hinge := Node3D.new()
	hinge.name = "Door"
	hinge.position = Vector3(DOOR.x - DOOR_W * 0.5, 0, -4.0)
	shop.add_child(hinge)
	if _kit(hinge, "HK_door_shop", Vector3(DOOR_W * 0.5, 0, 0), 0.0, Vector3(DOOR_W, DOOR_H, 0.08)) == null:
		_box(hinge, Vector3(DOOR_W * 0.5, DOOR_H * 0.5, 0), Vector3(DOOR_W, DOOR_H, 0.06), _mat(Color(0.33, 0.2, 0.12)))
	# the OPEN sign hanging in the door's window, facing the street (from inside you see its back); it lights up while the shop is open
	var sign := _prop(hinge, "shop/HK_open_sign", Vector3(DOOR_W * 0.5, 1.48, -0.055), 0.24, PI)
	if sign != null:
		for mi in sign.find_children("*", "MeshInstance3D", true, false):
			var m := mi as MeshInstance3D
			var base := m.get_active_material(0) as StandardMaterial3D
			if base != null:
				m.material_override = base.duplicate()          ## its own copy, so switching it off dims only this sign
		var glow := OmniLight3D.new()                         ## the neon's red glow on the porch while the shop is open
		glow.name = "Glow"
		glow.light_color = Color(1.0, 0.25, 0.2)
		glow.omni_range = 1.4
		glow.light_energy = 0.7
		glow.light_cull_mask = 2
		glow.position = Vector3(0, 0.1, -0.3)
		sign.add_child(glow)
	var buzzer := _box(shop, Vector3(DOOR.x + DOOR_W * 0.5 + 0.2, 1.2, -3.88), Vector3(0.1, 0.16, 0.04), _mat(Color(0.2, 0.2, 0.22), 0.5, 0.5))   ## the lock box
	var lock_led := _box(buzzer, Vector3(0, 0.05, 0.025), Vector3(0.025, 0.025, 0.01), _mat(Color(0.9, 0.1, 0.08)))
	(lock_led.material_override as StandardMaterial3D).emission_enabled = true
	(lock_led.material_override as StandardMaterial3D).emission = Color(1.0, 0.1, 0.05)
	# two shelving units of stock, four shelves each: one on the left wall, one on the front wall right of the window
	var shelves: Array = []
	var left := _prop(shop, "shop/shelves", Vector3(-SHELF_X, 0, -2.1), 2.3, PI * 0.5)
	if left != null:
		_shelf_doors(shop, "ShelfDoorsL", left, 2.3)
	var front := _prop(shop, "shop/shelves", SHELF_FRONT, SHELF_FRONT_H, 0.0)
	if front != null:
		_shelf_doors(shop, "ShelfDoorsR", front, SHELF_FRONT_H)
	var cabinet_light := OmniLight3D.new()                   ## so the stock on the front unit reads from across the room
	cabinet_light.position = SHELF_FRONT + Vector3(-0.35, 2.0, 0.8)
	cabinet_light.omni_range = 1.9
	cabinet_light.light_energy = 0.6
	cabinet_light.light_color = Color(1.0, 0.88, 0.72)
	shop.add_child(cabinet_light)
	var k := SHELF_FRONT_H / 2.3
	var shelf_meta := {}                                     ## each place: its shelf, where that shelf's middle is, which way it runs, and the place's number on it
	for y: float in [0.81, 1.28, 1.73, 0.29]:                ## eye level first, then the top, then the bottom
		for idx in 6:                                        ## six places to a shelf, three behind each door: where in its bay each really is depends on how many are taken (Main.slot_world)
			var lbase := Vector3(-SHELF_X + 0.02, y, -2.1)
			var lkey := lbase + Vector3(0, 0, idx * 0.001)
			shelves.append(lkey)                             ## left and right units in turn
			shelf_meta[lkey] = {"group": "L%.2f" % y, "base": lbase, "axis": Vector3(0, 0, 1), "idx": idx, "k": 1.0}
			var fbase := SHELF_FRONT + Vector3(0, y * k, 0.02)
			var fkey := fbase + Vector3(idx * 0.001, 0, 0)
			shelves.append(fkey)
			shelf_meta[fkey] = {"group": "F%.2f" % y, "base": fbase, "axis": Vector3(1, 0, 0), "idx": idx, "k": k}
	# a wood stove in the corner (Timberline's), glowing, a log pile by it
	if _prop(shop, "shop/FURN_stove", Vector3(-0.77, 0, -3.55), 1.0, STOVE_YAW) == null:
		_box(shop, Vector3(-0.77, 0.45, -3.55), Vector3(0.6, 0.9, 0.6), _mat(Color(0.1, 0.1, 0.11), 0.6, 0.4))
	_prop(shop, "shop/HK_log_pile", Vector3(-0.08, 0, -3.62), 0.42, 0.1)
	_prop(shop, "shop/bench", Vector3(FRONT_WINDOW.get_center().x, 0, -3.66), 0.0, 0.0, 1, Vector3(1.6, 0.0, 0.0))   ## a low bench under the window
	var stove_light := OmniLight3D.new()
	stove_light.position = Vector3(-0.77, 0.6, -3.1)
	stove_light.omni_range = 2.6
	stove_light.light_color = Color(1.0, 0.55, 0.25)
	stove_light.light_energy = 0.9
	shop.add_child(stove_light)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.05, 0.05, 0.06)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.55, 0.5, 0.48)
	env.ambient_light_energy = 0.4
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	Outside.sky_env(env)
	Outside.build(root)
	var we := WorldEnvironment.new()
	we.environment = env
	root.add_child(we)
	_dress(shop)
	_barrier(shop)
	_workstation(shop)
	for section: String in ["WallFront", "WallRear", "WallLeft", "WallRight", "Barrier", "Workstation"]:
		_batch_fixtures(shop.get_node(section))
	var props := _furnish(shop)
	return {"node": shop, "window_light": cold, "shelves": shelves, "shelf_meta": shelf_meta, "decor": case_spots, "lamp": lamp, "door": hinge, "lock_led": lock_led, "sign": sign,
		"desk_lamp": props["desk_lamp"], "clock_hands": props["clock_hands"]}

static func _wood(tone: Color) -> StandardMaterial3D:
	var w := StandardMaterial3D.new()
	w.albedo_texture = load("res://assets/shop/counter_wood.png") as Texture2D
	w.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	w.uv1_triplanar = true
	w.uv1_world_triplanar = true
	w.uv1_scale = Vector3.ONE * 1.7
	w.roughness = 0.75
	w.albedo_color = tone
	return w

## The shelving unit's front opening, measured on the model standing 2.3 m tall facing +z (its crown, feet and outer posts lie
## outside it): half the width, the base board's top, the crown's underside, and the depth the doors' mounting frame is built out from.
const DOOR_HALF := 0.745
const DOOR_Y := Vector2(0.215, 2.195)
const DOOR_Z := Vector2(0.165, 0.258)       ## the mounting frame's back (inside the posts) and its front (clear of them)

const DOOR_SWING := 1.7                      ## radians each leaf swings, outward

## Opens a shelving unit's doors by `open` (0 shut .. 1 wide). `unit`: "L" the left wall's, "R" the front wall's.
static func set_doors(shop: Node3D, unit: String, open: float) -> void:
	var holder := shop.find_child("ShelfDoors" + unit, true, false)
	if holder == null:
		return
	for k in 2:
		var leaf := holder.get_node_or_null("Leaf%d" % k) as Node3D
		if leaf != null:
			leaf.rotation.y = (-1.0 if k == 0 else 1.0) * DOOR_SWING * clampf(open, 0.0, 1.0)

## Locked glass doors on `unit`: a timber mounting frame in the unit's opening and two hinged leaves in it, each four timbers round a
## recessed sheet of glass. No two faces share a plane. Brass only for the hinges, the handles and the lock.
static func _shelf_doors(shop: Node3D, name: String, unit: Node3D, h: float) -> void:
	var holder := Node3D.new()
	holder.name = name
	holder.transform = Transform3D(Basis(Vector3.UP, unit.rotation.y).scaled(Vector3.ONE * (h / 2.3)), unit.position)
	shop.add_child(holder)
	var frame := _cabinet_wood(Color(0.86, 0.84, 0.82))
	var leaf_wood := _cabinet_wood(Color(1.0, 0.97, 0.94))
	var glass := _cabinet_glass()
	var brass := Finish.brass()
	var b := func(x0: float, x1: float, y0: float, y1: float, z0: float, z1: float, m: Material) -> void:
		_box(holder, Vector3((x0 + x1) * 0.5, (y0 + y1) * 0.5, (z0 + z1) * 0.5), Vector3(x1 - x0, y1 - y0, z1 - z0), m)
	var w := 0.045                                                  ## the timbers' width
	var lo := DOOR_Y.x
	var hi := DOOR_Y.y
	var back := DOOR_Z.x
	var front := DOOR_Z.y
	for s: float in [-1.0, 1.0]:                                     ## the mounting frame: two uprights, head and sill between them
		b.call(minf(s * DOOR_HALF, s * (DOOR_HALF - w)), maxf(s * DOOR_HALF, s * (DOOR_HALF - w)), lo, hi, back, front, frame)
	var inner := DOOR_HALF - w
	b.call(-inner, inner, hi - w, hi, back, front, frame)
	b.call(-inner, inner, lo, lo + w, back, front, frame)
	var z1 := front - 0.005                                          ## the leaves sit a little back in the frame, 30 mm thick
	var z0 := z1 - 0.03
	var y0 := lo + w + 0.003
	var y1 := hi - w - 0.003
	var leaves := {}
	for s: float in [-1.0, 1.0]:
		var first := holder.get_child_count()
		var x0 := minf(s * 0.002, s * (inner - 0.003))
		var x1 := maxf(s * 0.002, s * (inner - 0.003))
		b.call(x0, x0 + w, y0, y1, z0, z1, leaf_wood)
		b.call(x1 - w, x1, y0, y1, z0, z1, leaf_wood)
		b.call(x0 + w, x1 - w, y1 - w, y1, z0, z1, leaf_wood)
		b.call(x0 + w, x1 - w, y0, y0 + w * 1.5, z0, z1, leaf_wood)      ## (the bottom rail a bit deeper, as a joiner makes it)
		var pane := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(x1 - x0 - w * 2.0 + 0.008, y1 - y0 - w * 2.5 + 0.008)     ## its edges let into the timbers
		pane.mesh = q
		pane.material_override = glass
		pane.position = Vector3((x0 + x1) * 0.5, (y0 + w * 1.5 + y1 - w) * 0.5, z0 + 0.008)
		pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		holder.add_child(pane)
		for hy: float in [y0 + 0.17, (y0 + y1) * 0.5, y1 - 0.17]:          ## hinges over the seam at the outer edge
			_cyl(holder, Vector3(s * (inner - 0.0015), hy, front + 0.004), 0.009, 0.009, 0.062, brass)
		var hx := s * 0.027                                          ## a handle on each meeting stile
		for py: float in [1.09, 1.17]:
			b.call(hx - 0.007, hx + 0.007, py - 0.007, py + 0.007, z1, z1 + 0.024, brass)
		_cyl(holder, Vector3(hx, 1.13, z1 + 0.028), 0.0085, 0.0085, 0.115, brass)
		if s > 0.0:
			b.call(0.012, 0.042, 0.955, 1.01, z1, z1 + 0.006, brass)            ## the lock under the right-hand handle
			b.call(0.024, 0.030, 0.968, 0.992, z1 + 0.006, z1 + 0.0075, Finish.joint())
		var leaf := Node3D.new()                                  ## the whole leaf swings about its hinges
		leaf.name = "Leaf%d" % (0 if s < 0.0 else 1)
		leaf.position = Vector3(s * (inner - 0.0015), 0.0, front)
		var parts := holder.get_children().slice(first)
		holder.add_child(leaf)
		for part: Node3D in parts:
			var at := part.position
			holder.remove_child(part)
			leaf.add_child(part)
			part.position = at - leaf.position
		leaves[s] = leaf

## The shelving unit's own wood (a plank cut from its texture).
static func _cabinet_wood(tone: Color) -> StandardMaterial3D:
	var m := _wood(tone)
	m.albedo_texture = load("res://assets/shop/cabinet_wood.png") as Texture2D
	m.uv1_scale = Vector3.ONE * 1.3
	return m

## Old clear glass: nearly colourless, faint, with a soft highlight from the lamps.
static func _cabinet_glass() -> StandardMaterial3D:
	var m := _mat(Color(0.86, 0.91, 0.9, 0.06), 0.2)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.metallic_specular = 0.35
	m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED      ## (a see-through pane never hides what is behind it by depth...)
	m.render_priority = 4                                        ## ...and is always drawn after the pieces behind it: as a door swings, the
	return m                                                     ## order of "glass, piece" never flips from one frame to the next (a flicker)

## From each end of the counter to the side wall: panelled cupboards with a brass-framed glass screen above them; on the left run, the
## staff gate, barred and padlocked.
static func _barrier(shop: Node3D) -> void:
	var holder := Node3D.new()
	holder.name = "Barrier"
	shop.add_child(holder)
	var wood := _wood(Color.WHITE)
	var dark := _wood(Color(0.62, 0.55, 0.5))
	var brass: Material = Finish.brass()
	var iron := _mat(Color(0.12, 0.11, 0.1), 0.5, 0.7)
	var z := BARRIER_Z
	var b := func(lo: Vector3, hi: Vector3, m: Material) -> void:
		_box(holder, (lo + hi) * 0.5, hi - lo, m)
	var gate := [-2.4, -1.65]                                      ## the staff gate's opening, on the left run
	for run: Array in [[ROOM_L + 0.08, gate[0]], [gate[1], -BARRIER_END], [BARRIER_END, ROOM_R - 0.08]]:
		var x0: float = run[0]
		var x1: float = run[1]
		b.call(Vector3(x0, 0.0, z - 0.06), Vector3(x1, 0.07, z + 0.06), dark)                     ## plinth
		b.call(Vector3(x0, 0.07, z - 0.08), Vector3(x1, COUNTER_TOP - 0.05, z + 0.08), wood)      ## cupboards
		b.call(Vector3(x0, COUNTER_TOP - 0.05, z - 0.11), Vector3(x1, COUNTER_TOP, z + 0.11), wood)  ## top
		var bays := maxi(1, roundi((x1 - x0) / 0.62))
		var w := (x1 - x0) / bays
		for i in bays:
			var a := x0 + w * i
			for face: float in [-1.0, 1.0]:                                                      ## a raised panel each side
				b.call(Vector3(a + 0.07, 0.17, z + face * 0.08 - 0.006), Vector3(a + w - 0.07, COUNTER_TOP - 0.15, z + face * 0.08 + 0.006), dark)
			Finish.pane(holder, Vector3(a + w * 0.5, (COUNTER_TOP + 0.03 + SCREEN_TOP) * 0.5, z), Vector2(w - 0.02, SCREEN_TOP - COUNTER_TOP - 0.03), Vector3(0, 0, -1))
		for i in bays + 1:                                                                       ## the screen's brass posts
			var px := clampf(x0 + w * i, x0 + 0.018, x1 - 0.018)
			b.call(Vector3(px - 0.013, COUNTER_TOP, z - 0.013), Vector3(px + 0.013, SCREEN_TOP + 0.022, z + 0.013), brass)
			for cy: float in [COUNTER_TOP + 0.008, SCREEN_TOP]:                       ## collars at the foot and the top, and a cap
				b.call(Vector3(px - 0.018, cy - 0.012, z - 0.018), Vector3(px + 0.018, cy + 0.012, z + 0.018), Finish.joint())
			b.call(Vector3(px - 0.009, SCREEN_TOP + 0.022, z - 0.009), Vector3(px + 0.009, SCREEN_TOP + 0.036, z + 0.009), brass)
		for y: float in [COUNTER_TOP + 0.03, SCREEN_TOP]:                                        ## and rails
			b.call(Vector3(x0, y - 0.008, z - 0.008), Vector3(x1, y + 0.008, z + 0.008), brass)
	# the gate: a low wooden half door, iron bars above, a padlock on a hasp
	var gx0: float = gate[0]
	var gx1: float = gate[1]
	b.call(Vector3(gx0, 0.04, z - 0.035), Vector3(gx1, COUNTER_TOP - 0.05, z + 0.035), dark)
	for y: float in [0.16, 0.52, COUNTER_TOP - 0.14]:
		b.call(Vector3(gx0 + 0.02, y - 0.025, z - 0.045), Vector3(gx1 - 0.02, y + 0.025, z + 0.045), wood)
	for i in 7:
		var bx := lerpf(gx0 + 0.04, gx1 - 0.04, i / 6.0)
		b.call(Vector3(bx - 0.008, COUNTER_TOP - 0.05, z - 0.008), Vector3(bx + 0.008, SCREEN_TOP, z + 0.008), iron)
	for y: float in [COUNTER_TOP - 0.03, SCREEN_TOP]:
		b.call(Vector3(gx0, y - 0.015, z - 0.015), Vector3(gx1, y + 0.015, z + 0.015), iron)
	b.call(Vector3(gx1 - 0.09, 0.74, z - 0.065), Vector3(gx1 - 0.02, 0.8, z - 0.045), iron)      ## hasp
	b.call(Vector3(gx1 - 0.085, 0.66, z - 0.08), Vector3(gx1 - 0.035, 0.73, z - 0.05), brass)    ## padlock

## The restorer's workbench: thick planks with worn, chamfered edges on square legs, recessed drawers and a hinged cupboard under
## them, the bound green mat, the parts tray, the jointed work lamp, and a tool board with jars on the wall behind.
static func _workstation(shop: Node3D) -> void:
	var holder := Node3D.new()
	holder.name = "Workstation"
	shop.add_child(holder)
	var planks: Array = [Finish.bench_wood(Color(0.6, 0.5, 0.42)), Finish.bench_wood(Color(0.52, 0.44, 0.38)), Finish.bench_wood(Color(0.56, 0.45, 0.36))]
	var wood: Material = planks[0]
	var dark := Finish.bench_wood(Color(0.34, 0.28, 0.24))
	var panel := Finish.bench_wood(Color(0.47, 0.39, 0.33))
	var seam := Finish.joint()
	var brass := Finish.brass()
	var b := func(lo: Vector3, hi: Vector3, m: Material) -> void:
		_box(holder, (lo + hi) * 0.5, hi - lo, m)
	var x0 := WORK_BENCH.position.x
	var x1 := WORK_BENCH.end.x
	var z0 := WORK_BENCH.position.y
	var z1 := WORK_BENCH.end.y
	var top := COUNTER_TOP
	# the top: a lipped front timber and four planks behind it, dark in the seams
	b.call(Vector3(x0 + 0.01, top - 0.07, z0 + 0.006), Vector3(x1, top - 0.01, z1 - 0.006), seam)
	var px := x0 - 0.01
	var widths := [0.12, 0.2, 0.19, 0.185, 0.165]
	for i in widths.size():
		var w: float = widths[i]
		Finish.bevel(holder, Vector3(px, top - (0.08 if i == 0 else 0.062), z0), Vector3(minf(px + w - 0.0025, x1), top, z1), 0.006, dark if i == 0 else planks[i % 3])
		px += w
	var scuffs := MeshInstance3D.new()                              ## the years' scratches and stains, laid over the planks
	var sq := PlaneMesh.new()
	sq.size = Vector2(x1 - x0 - 0.03, z1 - z0 - 0.02)
	scuffs.mesh = sq
	scuffs.material_override = Finish.wear()
	scuffs.position = Vector3((x0 + x1) * 0.5, top + 0.0006, (z0 + z1) * 0.5)
	scuffs.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	holder.add_child(scuffs)
	for pz: float in [z0 + 0.035, z1 - 0.035]:                       ## pegs through the front timber
		_cyl(holder, Vector3(x0 + 0.05, top + 0.001, pz), 0.009, 0.009, 0.002, seam)
	for lx: float in [x0 + 0.02, x1 - 0.09]:
		for lz: float in [z0 + 0.02, z1 - 0.09]:
			Finish.bevel(holder, Vector3(lx, 0.0, lz), Vector3(lx + 0.07, top - 0.07, lz + 0.07), 0.008, dark)
			b.call(Vector3(lx - 0.003, 0.14, lz - 0.003), Vector3(lx + 0.073, 0.155, lz + 0.073), seam)
	Finish.bevel(holder, Vector3(x0 + 0.04, 0.16, z0 + 0.05), Vector3(x1 - 0.04, 0.2, z1 - 0.05), 0.006, wood)
	# under it, facing you: a carcase framed in timber, three drawers set back in it, a cupboard of two panelled doors
	var split := z0 + 0.46
	b.call(Vector3(x0 + 0.095, 0.2, z0 + 0.09), Vector3(x1 - 0.06, top - 0.075, z1 - 0.09), dark)
	var fx := x0 + 0.07
	for rail: Array in [[z0 + 0.09, z0 + 0.115], [split - 0.015, split + 0.015], [z1 - 0.115, z1 - 0.09]]:
		b.call(Vector3(fx, 0.2, rail[0]), Vector3(fx + 0.026, top - 0.075, rail[1]), wood)
	for i in 4:
		var ry := 0.222 + 0.231 * i
		b.call(Vector3(fx, ry - 0.022, z0 + 0.11), Vector3(fx + 0.026, ry + 0.004, split - 0.01), wood)
	for i in 3:
		var y := 0.23 + 0.231 * i
		Finish.bevel(holder, Vector3(fx + 0.012, y, z0 + 0.119), Vector3(fx + 0.03, y + 0.197, split - 0.019), 0.005, panel)
		var hz := (z0 + 0.115 + split - 0.015) * 0.5
		b.call(Vector3(fx + 0.009, y + 0.112, hz - 0.055), Vector3(fx + 0.012, y + 0.142, hz + 0.055), seam)
		b.call(Vector3(fx - 0.008, y + 0.124, hz - 0.036), Vector3(fx, y + 0.134, hz + 0.036), brass)
		for s: float in [-0.034, 0.034]:
			b.call(Vector3(fx - 0.004, y + 0.124, hz + s - 0.005), Vector3(fx + 0.01, y + 0.134, hz + s + 0.005), brass)
	var dm := (split + z1 - 0.1) * 0.5
	for door: Array in [[split + 0.019, dm - 0.003, -1.0], [dm + 0.003, z1 - 0.119, 1.0]]:
		var a: float = door[0]
		var c: float = door[1]
		b.call(Vector3(fx + 0.012, 0.23, a), Vector3(fx + 0.026, 0.895, c), panel)
		for e: Array in [[a, a + 0.028], [c - 0.028, c]]:
			b.call(Vector3(fx + 0.003, 0.23, e[0]), Vector3(fx + 0.013, 0.895, e[1]), wood)
		for ey: float in [0.23, 0.545, 0.865]:
			b.call(Vector3(fx + 0.003, ey, a + 0.028), Vector3(fx + 0.013, ey + 0.03, c - 0.028), wood)
		var hinge := a + 0.004 if float(door[2]) < 0.0 else c - 0.004
		for hy: float in [0.3, 0.8]:
			b.call(Vector3(fx - 0.004, hy, hinge - 0.007), Vector3(fx + 0.004, hy + 0.05, hinge + 0.007), brass)
	for kz: float in [dm - 0.028, dm + 0.028]:
		_cyl(holder, Vector3(fx - 0.006, 0.6, kz), 0.011, 0.014, 0.018, brass).rotation.z = PI * 0.5
	_felt(holder, "bench", Vector3(WORK_SPOT.x, top + 0.0002, WORK_SPOT.z))      ## the restoration mat (tools/make_mats.py)
	_parts_tray(holder, WORK_TRAY)
	_work_lamp(holder)
	_tool_board(holder, z0, z1)

## The mat on the counter: burgundy velvet, a little padded. Its face is what a piece rests on.
static func _counter_mat(shop: Node3D) -> void:
	_felt(shop, "counter", Vector3(MAT.x, COUNTER_TOP + 0.0008, MAT.z)).name = "CounterMat"

## One of the two mats: Blender's shape, its own pixel texture laid flat over it.
static func _felt(parent: Node3D, which: String, at: Vector3) -> Node3D:
	var model := (load("res://assets/shop/mat_%s.glb" % which) as PackedScene).instantiate() as Node3D
	var skin := StandardMaterial3D.new()
	skin.albedo_texture = load("res://assets/shop/mat_%s.png" % which) as Texture2D
	skin.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	skin.roughness = 1.0
	skin.metallic_specular = 0.15
	for m: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		m.material_override = skin
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	model.position = at
	parent.add_child(model)
	return model

## A shallow wooden tray in three compartments: screws, washers, and a few little brass pieces.
static func _parts_tray(holder: Node3D, t: Vector3) -> void:
	var rim := Finish.bench_wood(Color(0.66, 0.52, 0.38))
	var floor_m := Finish.bench_wood(Color(0.36, 0.3, 0.25))
	var crate := Finish.bench_wood(Color(0.5, 0.4, 0.3))
	var brass := Finish.brass()
	var steel := _mat(Color(0.55, 0.56, 0.58), 0.4, 0.6)
	var hx := 0.15                                            ## half its length (x) and half its width (z): six squares, big enough for a cap or a strap
	var hz := 0.105
	_box(holder, t + Vector3(0, -0.02, 0), Vector3(hx * 2.0 + 0.016, 0.04, hz * 2.0 + 0.016), crate)          ## the crate it rests on
	for k in 3:                                               ## (the crate's slats)
		_box(holder, t + Vector3(0, -0.032 + 0.012 * float(k), 0), Vector3(hx * 2.0 + 0.02, 0.003, hz * 2.0 + 0.02), Finish.joint())
	_box(holder, t + Vector3(0, 0.003, 0), Vector3(hx * 2.0, 0.006, hz * 2.0), floor_m)
	for s: float in [-1.0, 1.0]:
		Finish.bevel(holder, t + Vector3(-hx - 0.006, 0.0, s * hz - 0.006), t + Vector3(hx + 0.006, 0.027, s * hz + 0.006), 0.003, rim)
		Finish.bevel(holder, t + Vector3(s * hx - 0.006, 0.0, -hz), t + Vector3(s * hx + 0.006, 0.027, hz), 0.003, rim)
	_box(holder, t + Vector3(0.0, 0.013, 0.0), Vector3(hx * 2.0 - 0.012, 0.016, 0.005), rim)               ## the dividers: two rows of three
	for dx: float in [-0.05, 0.05]:
		_box(holder, t + Vector3(dx, 0.013, 0.0), Vector3(0.005, 0.016, hz * 2.0 - 0.012), rim)
	var mark := holder.get_child_count()
	var c0: Vector2 = TRAY_CELLS[3]                             ## screws in one square
	for p: Array in [[-0.03, -0.028, 0.6], [-0.01, -0.012, 2.1], [0.015, -0.03, 1.2], [0.032, -0.008, -0.5], [0.0, 0.03, -1.4]]:
		var at := t + Vector3(c0.x + float(p[0]), 0.0085, c0.y + float(p[1]))
		var dir := Vector3(cos(p[2]), 0, sin(p[2])) * 0.011
		_rod(holder, at - dir, at + dir, 0.0017, steel)
		_rod(holder, at + dir, at + dir * 1.3, 0.0042, steel)
	var c1: Vector2 = TRAY_CELLS[4]                             ## washers in the next
	for p: Vector2 in [Vector2(-0.025, 0.012), Vector2(0.0, -0.02), Vector2(0.026, 0.02), Vector2(-0.01, 0.035)]:
		var ring := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = 0.0035
		tm.outer_radius = 0.0075
		tm.rings = 10
		tm.ring_segments = 5
		ring.mesh = tm
		ring.material_override = steel if p.y > 0.03 else brass
		ring.position = t + Vector3(c1.x + p.x, 0.008, c1.y + p.y)
		ring.scale.y = 0.5
		holder.add_child(ring)
	_kit_group(holder, mark, "mechanical")
	mark = holder.get_child_count()
	var c2: Vector2 = TRAY_CELLS[5]                             ## little wheels in the third
	for p: Array in [[-0.02, -0.012, 0.011], [0.022, 0.012, 0.009], [-0.004, 0.034, 0.0075]]:
		_cyl(holder, t + Vector3(c2.x + float(p[0]), 0.0085, c2.y + float(p[1])), p[2], p[2], 0.004, brass)
		_cyl(holder, t + Vector3(c2.x + float(p[0]), 0.012, c2.y + float(p[1])), 0.0018, 0.0018, 0.005, steel)
	_kit_group(holder, mark, "precision")

const LIGHT_OFF := 0.001                ## a switched-off lamp: not zero, so the light stays in the renderer's list and switching it costs no hitch
const BENCH_LIGHT := 4.4                  ## the work lamp's light (modest: brass mustn't burn out)

static func set_work_lamp(shop: Node3D, on: bool) -> void:
	var light := shop.find_child("BenchLight", true, false) as SpotLight3D
	if light != null:
		light.light_energy = BENCH_LIGHT if on else LIGHT_OFF
	var face := shop.find_child("LampGlow", true, false) as MeshInstance3D
	if face != null:
		var m := face.material_override as StandardMaterial3D
		m.emission_enabled = true                           ## (always on in the material: only its strength changes, so the switch is never a shader rebuild)
		m.emission = Color(1.0, 0.82, 0.5)
		m.emission_energy_multiplier = 1.4 if on else 0.0

## The jointed lamp: a weighted foot, two pairs of arms with knurled knobs at the joints, and a spun shade, its paint rubbed.
static func _work_lamp(holder: Node3D) -> void:
	var paint := Finish.enamel(Color(0.1, 0.25, 0.18), 31)
	var iron := Finish.enamel(Color(0.09, 0.09, 0.1), 9)
	var brass := Finish.brass()
	var foot := WORK_LAMP_BASE
	var elbow := Vector3(foot.x + 0.04, 1.34, foot.z - 0.03)
	var head := WORK_LAMP_HEAD
	_cyl(holder, foot + Vector3(0, 0.011, 0), 0.07, 0.078, 0.022, iron)
	_cyl(holder, foot + Vector3(0, 0.03, 0), 0.032, 0.06, 0.018, iron)
	_cyl(holder, foot + Vector3(0, 0.046, 0), 0.014, 0.018, 0.016, brass)
	for arm: Array in [[foot + Vector3(0, 0.05, 0), elbow], [elbow, head]]:
		var along: Vector3 = ((arm[1] as Vector3) - arm[0]).normalized()
		var off := along.cross(Vector3(0, 0, 1)).normalized() * 0.011
		for s: float in [-1.0, 1.0]:
			_rod(holder, (arm[0] as Vector3) + off * s, (arm[1] as Vector3) + off * s, 0.0045, iron)
	for joint: Vector3 in [foot + Vector3(0, 0.055, 0), elbow, head]:
		_rod(holder, joint + Vector3(0, 0, -0.02), joint + Vector3(0, 0, 0.02), 0.014, iron)
		_rod(holder, joint + Vector3(0, 0, 0.02), joint + Vector3(0, 0, 0.032), 0.008, brass)
	var aim := (WORK_SPOT + Vector3(0, 0.0, 0) - head).normalized()
	aim = (aim + Vector3.DOWN * 1.1).normalized()                      ## the shade hoods the bulb: tipped down, its mouth out of your eye
	var turn := Basis(Quaternion(Vector3.DOWN, aim))
	for ring: Array in [[0.0, 0.018, 0.024, 0.022, iron], [0.022, 0.024, 0.044, 0.022, paint], [0.045, 0.044, 0.062, 0.024, paint],
			[0.064, 0.062, 0.071, 0.014, paint]]:                                            ## back to front, widening toward the piece
		_cyl(holder, head + aim * (float(ring[0]) + 0.004), ring[1], ring[2], ring[3], ring[4]).basis = turn
	var mouth := head + aim * 0.076
	var inner := _mat(Color(0.7, 0.66, 0.55), 0.7)                      ## the inside of the shade (it glows with the lamp on)
	var face := _cyl(holder, mouth, 0.062, 0.062, 0.003, inner)
	face.basis = turn
	face.name = "LampGlow"
	var light := SpotLight3D.new()                                      ## its warm pool on the mat
	light.name = "BenchLight"
	light.set_meta("own", true)
	light.position = mouth + aim * 0.02
	light.basis = Basis.looking_at(WORK_SPOT + Vector3(0, 0.03, 0) - light.position)         ## on the piece held over the mat, the mat lit round it
	light.spot_angle = 40.0
	light.spot_angle_attenuation = 0.55
	light.spot_range = 1.2
	light.spot_attenuation = 0.5
	light.light_color = Color(1.0, 0.95, 0.86)                          ## warm-neutral: metal, wood and leather keep their own colours
	light.light_energy = LIGHT_OFF
	light.shadow_enabled = false
	holder.add_child(light)
	var rim := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.065
	torus.outer_radius = 0.074
	torus.rings = 14
	torus.ring_segments = 5
	rim.mesh = torus
	rim.material_override = brass
	rim.position = mouth
	rim.basis = turn
	holder.add_child(rim)
	var work := SpotLight3D.new()
	work.name = "WorkLight"
	work.position = head + aim * 0.085
	work.look_at_from_position(work.position, WORK_SPOT + Vector3(0, 0.04, 0), Vector3.UP)
	work.spot_angle = 48.0
	work.spot_angle_attenuation = 0.6
	work.spot_attenuation = 0.5
	work.spot_range = 1.4
	work.light_energy = 1.9
	work.light_color = Color(1.0, 0.96, 0.9)
	holder.add_child(work)
	var fill := OmniLight3D.new()                           ## a soft fill from your side, so the face toward you isn't in shadow
	fill.name = "WorkFill"
	fill.position = WORK_SPOT + Vector3(-0.5, 0.35, 0.18)
	fill.omni_range = 1.2
	fill.light_energy = 0.8                                 ## (the dirt's glow doesn't need it: it lights itself)
	fill.light_color = Color(0.97, 0.97, 0.95)
	holder.add_child(fill)

## On the wall behind, under the window: a board of tools on their hooks, and a shelf each side with a tin and a jar of screws.
static func _tool_board(holder: Node3D, z0: float, z1: float) -> void:
	var wall := ROOM_R - LogWall.HALF_D - 0.02
	var board := Finish.board()                                       ## an old pale board: the tools stand out against it
	var frame := Finish.bench_wood(Color(0.4, 0.32, 0.27))
	var brass := Finish.brass()
	var steel := Finish.enamel(Color(0.3, 0.31, 0.34), 5)
	var grip := Finish.enamel(Color(0.42, 0.09, 0.06), 17)
	var a := z0 + 0.12
	var c := z1 - 0.16
	_box(holder, Vector3(wall - 0.012, 1.31, (a + c) * 0.5), Vector3(0.024, 0.42, c - a), board)
	for y: float in [1.095, 1.525]:
		_box(holder, Vector3(wall - 0.02, y, (a + c) * 0.5), Vector3(0.04, 0.022, c - a + 0.03), frame)
	for z: float in [a - 0.004, c + 0.004]:
		_box(holder, Vector3(wall - 0.02, 1.31, z), Vector3(0.04, 0.42, 0.022), frame)
	var x := wall - 0.045                                          ## where the tools hang, just off the board
	var hook := func(y: float, z: float) -> void:
		_rod(holder, Vector3(wall - 0.024, y, z), Vector3(x - 0.012, y, z), 0.0028, brass)
		_rod(holder, Vector3(x - 0.012, y, z), Vector3(x - 0.012, y + 0.014, z), 0.0028, brass)
	var rod := func(p: Vector2, q: Vector2, r: float, m: Material) -> void:      ## in (z, y) on the board
		_rod(holder, Vector3(x, p.y, p.x), Vector3(x, q.y, q.x), r, m)
	var mark := holder.get_child_count()                           ## (the screwdriver, pliers, opening tool, tweezers and corrosion brush hang here as real tools: BenchTools)
	# a file: tang in a turned handle, the blade tapering
	var f := a + 0.55
	_box(holder, Vector3(x, 1.285, f), Vector3(0.006, 0.15, 0.017), steel)
	rod.call(Vector2(f, 1.36), Vector2(f, 1.385), 0.0045, steel)
	rod.call(Vector2(f, 1.382), Vector2(f, 1.392), 0.012, brass)
	rod.call(Vector2(f, 1.392), Vector2(f, 1.465), 0.014, Finish.bench_wood(Color(0.7, 0.45, 0.28)))
	hook.call(1.462, f)
	_kit_group(holder, mark, "advanced")
	mark = holder.get_child_count()
	# a small open-ended wrench
	var w := a + 0.66
	rod.call(Vector2(w, 1.2), Vector2(w, 1.37), 0.0075, steel)
	for end: Array in [[1.39, 1.0, 0.024], [1.185, -1.0, 0.018]]:
		var half: float = end[2]
		_box(holder, Vector3(x, end[0], w), Vector3(0.01, 0.018, half * 2.0), steel)
		for s: float in [-1.0, 1.0]:
			_box(holder, Vector3(x, float(end[0]) + float(end[1]) * 0.019, w + s * (half - 0.006)), Vector3(0.01, 0.026, 0.011), steel)
	hook.call(1.355, w)
	_kit_group(holder, mark, "mechanical")
	# an oil tin with a long spout, and a jar of screws, on little shelves either side of the board
	for shelf: Vector2 in [Vector2(-0.42, -0.23), Vector2(z1 - 0.12, z1 + 0.01)]:
		_box(holder, Vector3(wall - 0.062, 1.7, (shelf.x + shelf.y) * 0.5), Vector3(0.125, 0.022, shelf.y - shelf.x), frame)
		for z: float in [shelf.x + 0.025, shelf.y - 0.025]:
			_rod(holder, Vector3(wall - 0.005, 1.62, z), Vector3(wall - 0.09, 1.69, z), 0.006, Finish.joint())
	mark = holder.get_child_count()
	var tin := Vector3(wall - 0.065, 1.711, -0.34)
	_cyl(holder, tin + Vector3(0, 0.035, 0), 0.037, 0.04, 0.07, Finish.enamel(Color(0.36, 0.27, 0.08), 41))
	_cyl(holder, tin + Vector3(0, 0.082, 0), 0.008, 0.032, 0.024, brass)
	_rod(holder, tin + Vector3(0, 0.09, 0.0), tin + Vector3(-0.015, 0.14, 0.075), 0.0035, brass)
	_kit_group(holder, mark, "mechanical")
	mark = holder.get_child_count()
	var jar := Vector3(wall - 0.065, 1.711, z1 - 0.055)
	var r := RandomNumberGenerator.new()
	r.seed = 8
	for i in 34:                                                   ## the screws in it
		var s := jar + Vector3(r.randf_range(-0.025, 0.025), r.randf_range(0.006, 0.05), r.randf_range(-0.025, 0.025))
		var d := Vector3(r.randf_range(-1, 1), r.randf_range(-0.4, 0.4), r.randf_range(-1, 1)).normalized() * 0.01
		_rod(holder, s - d, s + d, 0.0022, brass if i % 3 == 0 else steel)
	var jg := _cyl(holder, jar + Vector3(0, 0.048, 0), 0.04, 0.04, 0.096, Finish.glass())
	jg.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_cyl(holder, jar + Vector3(0, 0.103, 0), 0.034, 0.034, 0.016, Finish.enamel(Color(0.3, 0.2, 0.12), 53))
	_kit_group(holder, mark, "mechanical")
	# the restoration manuals, stacked at the back of the bench
	mark = holder.get_child_count()
	var y := COUNTER_TOP
	for book: Array in [[0.026, Color(0.32, 0.1, 0.08), 0.0], [0.022, Color(0.1, 0.18, 0.24), 0.012], [0.018, Color(0.22, 0.2, 0.1), -0.008]]:
		var th: float = book[0]
		var at := Vector3(wall - 0.12 + float(book[2]) * 0.4, y + th * 0.5, 0.08 + float(book[2]))
		_box(holder, at, Vector3(0.1, th, 0.14), _mat(book[1], 0.85))
		_box(holder, at + Vector3(-0.002, 0, 0), Vector3(0.1, th - 0.006, 0.142), _mat(Color(0.82, 0.76, 0.6), 0.95))
		y += th
	_kit_group(holder, mark, "precision")

## Moves what was added to `holder` since it had `from` children into a group shown only when kit `id` has arrived.
static func _kit_group(holder: Node3D, from: int, id: String) -> void:
	var g := Node3D.new()
	g.name = "Kit_%s_%d" % [id, from]
	g.add_to_group("kit_" + id)
	g.visible = false
	var move: Array = holder.get_children().slice(from)
	holder.add_child(g)
	for n: Node in move:
		holder.remove_child(n)
		g.add_child(n)

## What's on the bench for the kits that have arrived.
static func show_equipment(shop: Node3D, delivered: Array) -> void:
	for n in shop.find_children("Kit_*", "Node3D", true, false):
		(n as Node3D).visible = String(n.name).get_slice("_", 1) in delivered

## A cardboard parcel, taped and labelled. No longer placed on the bench (it sat over the second tool roll); the delivery card says what came.
static func _parcel(holder: Node3D, at: Vector3) -> void:
	var p := Node3D.new()
	p.name = "Parcel"
	p.position = at
	p.rotation.y = 0.35
	p.visible = false
	holder.add_child(p)
	var card := _mat(Color(0.55, 0.39, 0.22), 0.95)
	var tape := _mat(Color(0.74, 0.62, 0.4), 0.6)
	_box(p, Vector3(0, 0.06, 0), Vector3(0.17, 0.12, 0.2), card)
	_box(p, Vector3(0, 0.1215, 0), Vector3(0.035, 0.003, 0.202), tape)
	for s: float in [-1.0, 1.0]:
		_box(p, Vector3(0, 0.09, s * 0.101), Vector3(0.035, 0.062, 0.002), tape)
	_box(p, Vector3(-0.0865, 0.065, 0.02), Vector3(0.002, 0.045, 0.07), _mat(Color(0.9, 0.86, 0.74), 0.9))

static func show_parcel(shop: Node3D, on: bool) -> void:
	var p := shop.find_child("Parcel", true, false) as Node3D
	if p != null:
		p.visible = on

static func _cyl(root: Node3D, pos: Vector3, top_r: float, bottom_r: float, h: float, m: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = top_r
	c.bottom_radius = bottom_r
	c.height = h
	c.radial_segments = 10
	c.rings = 1
	mi.mesh = c
	mi.material_override = m
	mi.position = pos
	root.add_child(mi)
	return mi

## A straight rod from `a` to `b`.
static func _rod(root: Node3D, a: Vector3, b: Vector3, r: float, m: Material) -> void:
	var mi := _cyl(root, (a + b) * 0.5, r, r, a.distance_to(b), m)
	mi.basis = Basis(Quaternion(Vector3.UP, (b - a).normalized()))

## A prop's bounding box in its parent's space (for placing things on its face: the clock's hands, the monitor's screen).
static func prop_box(holder: Node3D) -> AABB:
	var box := AABB()
	var first := true
	for mi in holder.find_children("*", "MeshInstance3D", true, false):
		var b := Models._rel(holder.get_parent(), mi as Node3D) * (mi as MeshInstance3D).get_aabb()
		box = b if first else box.merge(b)
		first = false
	return box

## The Meshy props made from the user's images: the banker's lamp and the ledger on the counter, the wall clock, the rug.
## Returns the lamp (its chain and light, for the pull cord) and the clock's hands (the game sets the time).
static func _furnish(shop: Node3D) -> Dictionary:
	# the rug where customers stand (the user's woven rug, a flat texture: no model needed)
	var rug := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(1.8, 1.8)
	rug.mesh = pm
	var rm := StandardMaterial3D.new()
	rm.albedo_texture = load("res://assets/shop/rug.png") as Texture2D
	rm.roughness = 1.0
	rug.material_override = rm
	rug.position = Vector3(0, 0.008, -2.3)
	shop.add_child(rug)
	# the ledger, open on the counter left of the mat
	_prop(shop, "shop/ledger", Vector3(-0.6, COUNTER_TOP, -0.57), 0.0, 0.12, 1, Vector3(0.24, 0.0, 0.0))
	# the banker's lamp right of the mat: its pull chain is a separate part (tools/split_props.py) so it can be pulled
	var lamp := _prop(shop, "shop/bankers_lamp_parts", LAMP_AT, 0.3, LAMP_YAW)
	var chain: Node3D = null
	if lamp != null:
		chain = lamp.find_child("Chain", true, false) as Node3D
		for mi in lamp.find_children("*", "MeshInstance3D", true, false):
			(mi as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF    ## its own shade mustn't shadow its light
	var bulb := OmniLight3D.new()                                ## the glow under the green shade
	bulb.light_color = Color(1.0, 0.9, 0.7)
	bulb.light_energy = BULB_ON
	bulb.omni_range = 1.1
	bulb.position = LAMP_SHADE + Vector3(0, -0.03, 0)
	bulb.set_meta("own", true)
	shop.add_child(bulb)
	var shade: Array = []                                        ## the green glass: lit from inside, the light comes through it
	if lamp != null:
		for mi: MeshInstance3D in lamp.find_children("*", "MeshInstance3D", true, false):
			var m := mi.get_active_material(0) as StandardMaterial3D
			if m == null or (chain != null and (mi == chain or chain.is_ancestor_of(mi))):
				continue
			m = m.duplicate()
			m.emission_enabled = true
			m.emission = Color.WHITE
			m.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
			m.emission_texture = load("res://assets/shop/bankers_lamp_glow.png") as Texture2D
			m.emission_energy_multiplier = SHADE_GLOW
			mi.material_override = m
			shade.append(m)
	# the wall clock on the back wall, between the door and the stove; hands made for its blank dial
	var hands: Array = []
	var clock := _prop(shop, "shop/wall_clock", Vector3(-1.25, 1.42, -3.8), 0.78, 0.0)
	if clock != null:
		var box := prop_box(clock)
		## The dial's own centre: the painted pin (measured on a straight-on render of the model), and the surface of the dial itself.
		## (The box's front is the case's top ornaments, well proud of the dial: hands set there floated and slid off-centre in any oblique view.)
		var dx := box.get_center().x + box.size.x * -0.01058
		var dy := box.position.y + box.size.y * 0.6738
		var dz := _front_z(clock, dx, dy)
		if dz == -INF:
			dz = box.end.z - 0.04
		var ink := _mat(Color(0.1, 0.075, 0.055), 0.55)
		var brass := Finish.brass()
		var specs: Array = [
			[PackedVector2Array([Vector2(-0.002, -0.012), Vector2(0.002, -0.012), Vector2(0.0026, 0.004), Vector2(0.0026, 0.026), Vector2(0.0085, 0.034), Vector2(0.0, 0.052),
				Vector2(-0.0085, 0.034), Vector2(-0.0026, 0.026), Vector2(-0.0026, 0.004)]), 0.0022],                     ## the hour hand: short, with a spade
			[PackedVector2Array([Vector2(-0.0016, -0.016), Vector2(0.0016, -0.016), Vector2(0.0022, 0.0), Vector2(0.0022, 0.06), Vector2(0.0036, 0.064), Vector2(0.0, 0.082),
				Vector2(-0.0036, 0.064), Vector2(-0.0022, 0.06), Vector2(-0.0022, 0.0)]), 0.0042]]                        ## the minute hand: long and slim, in front
		for spec: Array in specs:
			var pivot := Node3D.new()
			pivot.position = Vector3(dx, dy, dz)
			shop.add_child(pivot)
			var hand := MeshInstance3D.new()
			hand.mesh = _hand_mesh(spec[0] as PackedVector2Array, 0.0012)
			hand.material_override = ink
			hand.position = Vector3(0, 0, float(spec[1]))                 ## the hour hand lies on the dial, the minute hand over it
			pivot.add_child(hand)
			hands.append(pivot)
		var cap := MeshInstance3D.new()                                   ## the little brass boss the hands turn on: it hides the pivot exactly
		var cm := CylinderMesh.new()
		cm.top_radius = 0.0055
		cm.bottom_radius = 0.0055
		cm.height = 0.0022
		cm.radial_segments = 12
		cap.mesh = cm
		cap.material_override = brass
		cap.position = Vector3(dx, dy, dz + 0.0058)
		cap.rotation.x = PI * 0.5
		shop.add_child(cap)
	return {"desk_lamp": {"node": lamp, "chain": chain, "bulb": bulb, "shade": shade, "on": true}, "clock_hands": hands}

## A flat hand: the outline (x across, y along from the pivot) as a thin double-sided plate `thick` deep.
static func _hand_mesh(outline: PackedVector2Array, thick: float) -> ArrayMesh:
	var idx := Geometry2D.triangulate_polygon(outline)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side in [1.0, -1.0]:
		for i in range(0, idx.size(), 3):
			var tri := [idx[i], idx[i + 1], idx[i + 2]] if side > 0.0 else [idx[i + 2], idx[i + 1], idx[i]]
			for k: int in tri:
				st.add_vertex(Vector3(outline[k].x, outline[k].y, thick * 0.5 * side))
	st.generate_normals()
	return st.commit()

## The frontmost surface of a prop at (x, y) in the shop's space (a ray straight in from the front), or -INF.
static func _front_z(holder: Node3D, x: float, y: float) -> float:
	var best := -INF
	for mi in holder.find_children("*", "MeshInstance3D", true, false):
		var xf := Models._rel(holder.get_parent(), mi as Node3D)
		var f := (mi as MeshInstance3D).mesh.get_faces()
		for i in range(0, f.size(), 3):
			var a := xf * f[i]
			var b := xf * f[i + 1]
			var c := xf * f[i + 2]
			var d := (b.x - a.x) * (c.y - a.y) - (c.x - a.x) * (b.y - a.y)
			if absf(d) < 1e-9:
				continue
			var u := ((x - a.x) * (c.y - a.y) - (c.x - a.x) * (y - a.y)) / d
			var v := ((b.x - a.x) * (y - a.y) - (x - a.x) * (b.y - a.y)) / d
			if u >= 0.0 and v >= 0.0 and u + v <= 1.0:
				best = maxf(best, a.z + u * (b.z - a.z) + v * (c.z - a.z))
	return best

## The clock's hands at `hours` (0..24).
static func set_clock(hands: Array, hours: float) -> void:
	if hands.size() < 2:
		return
	(hands[0] as Node3D).rotation.z = -fmod(hours, 12.0) / 12.0 * TAU     ## (clockwise from the front; the hour hand creeps with the minutes, as on a real clock)
	(hands[1] as Node3D).rotation.z = -fmod(hours, 1.0) * TAU

## The OPEN sign's glow, 0 (switched off: a dull board) to 1 (lit).
static func set_sign(sign: Node3D, k: float) -> void:
	if sign == null:
		return
	for mi in sign.find_children("*", "MeshInstance3D", true, false):
		var mat := (mi as MeshInstance3D).material_override as StandardMaterial3D
		if mat != null:
			mat.albedo_color = Color(0.3, 0.3, 0.33).lerp(Color.WHITE, k)
	var glow := sign.get_node_or_null("Glow") as OmniLight3D
	if glow != null:
		glow.light_energy = 0.7 * k

## The lights inside the shop (on layer 1), turned down to `k` of their full strength: closing time.
static func set_room_lights(shop_node: Node3D, k: float) -> void:
	for l in shop_node.find_children("*", "Light3D", true, false):
		var light := l as Light3D
		if light.light_cull_mask & 1 == 0 or light.has_meta("outdoor") or light.has_meta("own"):
			continue                                         ## the porch lamp outside stays on
		if not light.has_meta("full"):
			light.set_meta("full", light.light_energy)
		light.light_energy = float(light.get_meta("full")) * k

## While the camera is outside (the day's opening and closing shots), the outdoor lights also light the shop's own walls.
static func light_front(shop_node: Node3D, on: bool) -> void:
	for l in shop_node.find_children("*", "Light3D", true, false):
		var light := l as Light3D
		if light.has_meta("own"):
			continue                                         ## the two lamps you can switch: only their own switches change them
		if light.has_meta("outdoor") or (light.light_cull_mask & 2 != 0 and light.light_cull_mask != 0xFFFFF):
			light.set_meta("outdoor", true)
			light.light_cull_mask = (light.light_cull_mask | 1) if on else (light.light_cull_mask & ~1)

## Loads a model from assets/<file>.glb, scales it to `h` tall (or into `fit_box` when given), stands it on the floor at `pos`, turned `yaw`.
## The heights of the four shelves in the shelving unit when it stands 2.3 m tall (measured off the model).
const SHELF_Y := [0.29, 0.81, 1.28, 1.73]
const STOVE_YAW := 0.0                     ## the stove's door faces the room

## The Meshy glass counter, 2.4 m wide, its paned front toward the customer and its security screens on their side of the mat.
## Its glass is made see-through by a shader (shaders/glass_case.gdshader). Returns the spots inside the case for the shop's collection.
static func _glass_counter(shop: Node3D) -> Array:
	var spots: Array = []
	if ResourceLoader.exists("res://assets/shop/counter_u_shell.glb"):
		return _u_counter(shop)
	var n := _prop(shop, "shop/counter_glass", Vector3(0, 0, COUNTER_Z), 0.0, PI, 1, Vector3(2.4, 0, 0))
	if n == null:
		_kit(shop, "HK_counter", Vector3(0, 0, COUNTER_Z), 0.0, Vector3(2.4, COUNTER_TOP, 0.8))
		return spots
	var sh := load("res://shaders/glass_case.gdshader") as Shader
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		for i in m.mesh.get_surface_count():
			var src := m.get_active_material(i) as BaseMaterial3D
			var g := ShaderMaterial.new()
			g.shader = sh
			if src != null:
				g.set_shader_parameter("tex", src.albedo_texture)
			m.set_surface_override_material(i, g)
	for x: float in [-0.95, -0.65, -0.35, 0.35, 0.65, 0.95]:
		spots.append(Vector3(x, 0.56, COUNTER_Z - 0.08))
	return spots

## The U-shaped counter (Meshy, from the user's image): the glass case in front of you, an arm either side coming back toward you
## (the monitor on the left arm, the restoration bench on the right). Its painted glass is made see-through and its security screens
## squashed below the eye line by the glass_case shader. Returns the spots inside the case for the shop's own collection.
const U_SIZE := Vector3(2.6, 1.541, 1.6)    ## fitted so its countertop is at COUNTER_TOP
const U_Z := 0.06
static func _u_counter(shop: Node3D) -> Array:
	## the customer-facing shell (tools/strip_counter.py took out Meshy's malformed rear); proper cabinetry is built behind it
	var shell := "shop/counter_u_shell" if ResourceLoader.exists("res://assets/shop/counter_u_shell.glb") else "shop/counter_u"
	var n := _prop(shop, shell, Vector3(0, 0, U_Z), 0.0, 0.0, 1, U_SIZE)
	var sh := load("res://shaders/glass_case.gdshader") as Shader
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		for i in m.mesh.get_surface_count():
			var src := m.get_active_material(i) as BaseMaterial3D
			var g := ShaderMaterial.new()
			g.shader = sh
			if src != null:
				g.set_shader_parameter("tex", src.albedo_texture)
			g.set_shader_parameter("top_y", Vector2(9.0, 9.0))               ## a continuous wooden countertop
			g.set_shader_parameter("screen_base", 0.075)        ## just above its countertop (model space)
			m.set_surface_override_material(i, g)
	if shell.ends_with("_shell"):
		_u_cabinetry(shop)
	var spots: Array = []                                    ## on the display compartments' floors: four along the front, one in each corner bay
	for x: float in [-1.03, -0.55, -0.25, 0.25, 0.55, 1.03]:
		spots.append(Vector3(x, CAB_FLOOR, -0.2 if absf(x) > 1.0 else -0.555))   ## (corner bays: x +-1.03 sits within the arms' 0.8..1.22)
	return spots

## The counter's working side, as real cabinetry (clean low-poly wood in the counter's own texture): a continuous countertop; open display
## compartments under it, their floors flat and supported, divided by vertical boards that run from the top to the base; solid cupboards
## with doors beneath; a recessed plinth. The front between the arms, and each arm as an L that turns the corner, so the corner bays open
## toward you. The customer-facing shell (glass, brass) stays in front of all of it.
const CAB_TOP := 0.9                       ## the countertop's underside
const CAB_FLOOR := 0.49                    ## the display compartments' floor
const CAB_FRONT := -0.69                   ## just inside the shell's front
const CAB_BACK := -0.42                    ## the front section's open side, toward you
const CAB_IN := 0.8                        ## an arm's inner face (toward you), either side
const CAB_OUT := 1.18                      ## an arm's outer wall, inside the shell
const CAB_FH := 0.74                       ## the front section's half width: inside the shell's angled corners at the front
const CAB_ARM_FRONT := -0.43               ## the arms' cabinets start here: clear of the shell's angled glass corners
const CAB_END := 0.84                      ## the left arm's back end
const ARM_CUT := 0.05                      ## the right arm ends here (tools/strip_counter.py cuts the shell to match): the way to the bench
const CAB_END_RIGHT := 0.035
static func _u_cabinetry(shop: Node3D) -> void:
	var wood := StandardMaterial3D.new()
	wood.albedo_texture = load("res://assets/shop/counter_wood.png") as Texture2D
	wood.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	wood.uv1_triplanar = true
	wood.uv1_world_triplanar = true
	wood.uv1_scale = Vector3.ONE * 1.7
	wood.roughness = 0.75
	var dark := wood.duplicate() as StandardMaterial3D
	dark.albedo_color = Color(0.62, 0.55, 0.5)                 ## the plinth and the insides of compartments, in shadow
	var door := wood.duplicate() as StandardMaterial3D
	door.albedo_color = Color(1.08, 1.02, 0.96)
	var brass: Material = Finish.brass()
	var b := func(lo: Vector3, hi: Vector3, m: Material) -> void:
		_box(shop, (lo + hi) * 0.5, hi - lo, m)
	var t := 0.03                                             ## board thickness
	# --- the front section, between the arms
	b.call(Vector3(-CAB_FH, CAB_TOP, CAB_FRONT - 0.03), Vector3(CAB_FH, 0.985, CAB_BACK), wood)                 ## countertop (under the shell's top)
	b.call(Vector3(-CAB_FH, CAB_FLOOR - t, CAB_FRONT), Vector3(CAB_FH, CAB_FLOOR, CAB_BACK), wood)              ## display floor
	b.call(Vector3(-CAB_FH, 0.06, CAB_FRONT), Vector3(CAB_FH, CAB_FLOOR - t, CAB_BACK - 0.01), dark)            ## cupboard body
	b.call(Vector3(-CAB_FH, 0.0, CAB_FRONT), Vector3(CAB_FH, 0.06, CAB_BACK - 0.04), dark)                      ## recessed plinth
	b.call(Vector3(-CAB_FH, CAB_TOP - 0.05, CAB_BACK - t), Vector3(CAB_FH, CAB_TOP, CAB_BACK), wood)            ## rail under the top
	for x: float in [-CAB_FH, 0.0, CAB_FH]:                                                                     ## dividers, top to base
		b.call(Vector3(x - t * 0.5, 0.06, CAB_FRONT), Vector3(x + t * 0.5, CAB_TOP, CAB_BACK), wood)
	for bay: Array in [[-CAB_FH, 0.0], [0.0, CAB_FH]]:                                                          ## two doors a bay, knobs in the middle
		var x0: float = bay[0] + t * 0.5
		var x1: float = bay[1] - t * 0.5
		var mid := (x0 + x1) * 0.5
		for half: Array in [[x0, mid], [mid, x1]]:
			b.call(Vector3(half[0] + 0.01, 0.09, CAB_BACK - 0.01), Vector3(half[1] - 0.01, CAB_FLOOR - t - 0.03, CAB_BACK + 0.004), door)
		for kx: float in [mid - 0.03, mid + 0.03]:
			b.call(Vector3(kx - 0.012, 0.36, CAB_BACK + 0.004), Vector3(kx + 0.012, 0.384, CAB_BACK + 0.02), brass)
	# --- the corner pockets between the front section and each arm (kept behind the shell's angled glass corner)
	for sd: float in [-1.0, 1.0]:
		var c0 := minf(sd * CAB_FH, sd * 0.88)
		var c1 := maxf(sd * CAB_FH, sd * 0.88)
		b.call(Vector3(c0, CAB_TOP, -0.54), Vector3(c1, 0.985, CAB_BACK), wood)
		b.call(Vector3(c0, CAB_FLOOR - t, -0.54), Vector3(c1, CAB_FLOOR, CAB_BACK), wood)
		b.call(Vector3(c0, 0.06, -0.54), Vector3(c1, CAB_FLOOR - t, CAB_BACK), dark)
	# --- the angled corners: cabinetry set at the shell's own corner angle, just inside its angled glass, joining the front to each arm
	for sd: float in [-1.0, 1.0]:
		var p0 := Vector2(sd * CAB_FH, CAB_FRONT)
		var p1 := Vector2(sd * CAB_OUT, -0.47)
		var d := p1 - p0
		var inward := Vector2(-d.y, d.x).normalized()
		if inward.y < 0.0:
			inward = -inward                                 ## toward you, inside the counter
		var depth := 0.2
		var mid := (p0 + p1) * 0.5 + inward * depth * 0.5
		var yaw := atan2(-d.y, d.x)
		for slab: Array in [[CAB_TOP, 0.985, wood], [CAB_FLOOR - t, CAB_FLOOR, wood], [0.06, CAB_FLOOR - t, dark]]:
			var mi := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = Vector3(d.length(), float(slab[1]) - float(slab[0]), depth)
			mi.mesh = bm
			mi.material_override = slab[2]
			mi.position = Vector3(mid.x, (float(slab[0]) + float(slab[1])) * 0.5, mid.y)
			mi.rotation.y = yaw
			shop.add_child(mi)
	# --- each arm, an L from the front's corner to its back end
	for sd: float in [-1.0, 1.0]:
		var xin := sd * CAB_IN
		var xout := sd * CAB_OUT
		var lo_x := minf(xin, xout)
		var hi_x := maxf(xin, xout)
		var end := CAB_END if sd < 0.0 else CAB_END_RIGHT
		b.call(Vector3(lo_x, CAB_TOP, CAB_ARM_FRONT - 0.03), Vector3(hi_x, 0.985, end), wood)                    ## countertop
		b.call(Vector3(lo_x, CAB_FLOOR - t, CAB_ARM_FRONT), Vector3(hi_x, CAB_FLOOR, end), wood)                 ## display floor
		b.call(Vector3(lo_x + (0.01 if sd > 0 else 0.0), 0.06, CAB_ARM_FRONT), Vector3(hi_x - (0.0 if sd > 0 else 0.01), CAB_FLOOR - t, end), dark)   ## cupboards
		b.call(Vector3(lo_x + (0.04 if sd > 0 else 0.0), 0.0, CAB_ARM_FRONT), Vector3(hi_x - (0.0 if sd > 0 else 0.04), 0.06, end), dark)           ## plinth
		b.call(Vector3(minf(xin, xin + sd * t), CAB_TOP - 0.05, CAB_BACK), Vector3(maxf(xin, xin + sd * t), CAB_TOP, end), wood)  ## rail under the top
		b.call(Vector3(lo_x, 0.06, CAB_ARM_FRONT), Vector3(hi_x, CAB_TOP, CAB_ARM_FRONT + t), wood)                      ## the corner bay's far wall
		for z: float in ([0.21, end - t * 0.5] if sd < 0.0 else [end - t * 0.5]):                ## dividers across the arm
			b.call(Vector3(lo_x, 0.06, z - t * 0.5), Vector3(hi_x, CAB_TOP, z + t * 0.5), wood)
		for bay: Array in ([[CAB_BACK, 0.21], [0.21, end]] if sd < 0.0 else [[CAB_BACK, end]]):   ## doors on the arm's face toward you
			var z0: float = bay[0] + t * 0.5
			var z1: float = bay[1] - t * 0.5
			var zm := (z0 + z1) * 0.5
			for half: Array in [[z0, zm], [zm, z1]]:
				b.call(Vector3(minf(xin, xin - sd * 0.004), 0.09, half[0] + 0.01), Vector3(maxf(xin, xin - sd * 0.004) + (0.0 if sd > 0 else 0.0), CAB_FLOOR - t - 0.03, half[1] - 0.01), door)
			for kz: float in [zm - 0.03, zm + 0.03]:
				b.call(Vector3(minf(xin - sd * 0.004, xin - sd * 0.02), 0.36, kz - 0.012), Vector3(maxf(xin - sd * 0.004, xin - sd * 0.02), 0.384, kz + 0.012), brass)
	# the left arm's screens have wooden backs up to their rail: through the glass, the counter's own end and the wall's rail beyond it
	# (and the barrier's cupboard at the front) read as a second, crooked counter running off the corner
	for run: Array in [[Vector2(-1.246, -0.37), Vector2(-1.246, 0.585)], [Vector2(-1.246, 0.585), Vector2(-0.9, 0.79)]]:
		_screen_back(shop, run[0], run[1], wood, dark)
	var px := CAB_OUT + 0.08                                          ## a brass post finishes the glass's rail where the right arm stops
	b.call(Vector3(px - 0.015, 0.985, ARM_CUT - 0.035), Vector3(px + 0.015, 1.19, ARM_CUT - 0.005), brass)
	b.call(Vector3(CAB_OUT + 0.0, 0.07, ARM_CUT - 0.04), Vector3(CAB_OUT + 0.11, 0.985, ARM_CUT - 0.01), wood)
	_till(shop, TILL_AT)

## A wooden board with a darker raised panel along the counter's screen, from `a` to `b` (x, z), standing on the countertop.
static func _screen_back(shop: Node3D, a: Vector2, b: Vector2, wood: Material, panel: Material) -> void:
	var d := b - a
	var inward := Vector2(-d.y, d.x).normalized()
	if inward.x < 0.0:
		inward = -inward                                     ## toward you, inside the counter
	for slab: Array in [[d.length(), 0.975, 1.25, 0.018, 0.0, wood], [d.length() - 0.08, 1.03, 1.205, 0.006, 0.011, panel]]:
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(float(slab[0]), float(slab[2]) - float(slab[1]), float(slab[3]))
		mi.mesh = bm
		mi.material_override = slab[5]
		var mid := (a + b) * 0.5 + inward * float(slab[4])
		mi.position = Vector3(mid.x, (float(slab[1]) + float(slab[2])) * 0.5, mid.y)
		mi.rotation.y = atan2(-d.y, d.x)
		shop.add_child(mi)

const TILL_AT := Vector3(0.84, COUNTER_TOP, -0.52)       ## on the counter past the lamp: in view as you deal
const TILL_YAW := 0.73                                    ## its keys turned to you

## The cash register (tools/build_register.py), its keys and drawer toward you (-x), with the amount written in its window.
static func _till(shop: Node3D, at: Vector3) -> void:
	var holder := Node3D.new()
	holder.name = "CashRegister"
	holder.position = at + Vector3(0, 0.007, 0)
	holder.rotation.y = TILL_YAW
	holder.scale = Vector3.ONE * 0.84
	shop.add_child(holder)
	var model := (load("res://assets/shop/cash_register.glb") as PackedScene).instantiate() as Node3D
	model.name = "Till"
	holder.add_child(model)
	var amount := Label3D.new()
	amount.name = "Amount"
	amount.text = ""
	amount.font = UiStyle.ui_font()
	amount.font_size = 40
	amount.pixel_size = 0.0006
	amount.modulate = Color(1.0, 0.84, 0.5)
	amount.outline_size = 0
	amount.position = Vector3(0.0398, 0.2245, 0.0)
	amount.rotation.y = -PI * 0.5
	var window := model.find_child("PriceDisplay", true, false) as Node3D     ## a model may say where its window is
	if window != null:
		amount.position = holder.position * 0.0 + Models._rel(holder, window).origin + Vector3(-0.002, 0, 0)
	holder.add_child(amount)

const DRAWER_OUT := 0.062

## What the register's window reads.
static func till_window(shop: Node3D, text: String) -> void:
	var label := shop.find_child("Amount", true, false) as Label3D
	if label != null and label.text != text:
		label.text = text
		label.font_size = 60 if text.length() <= 6 else (46 if text.length() <= 9 else 36)

## The drawer rung open: the crank goes round, the drawer slides out and shuts again with a chink.
static func ring_up(shop: Node3D) -> void:
	var holder := shop.find_child("CashRegister", true, false) as Node3D
	if holder == null:
		return
	var drawer := holder.find_child("Drawer", true, false) as Node3D
	var crank := holder.find_child("Crank", true, false) as Node3D
	if drawer == null or crank == null:
		return
	var shut := _drawer_ready(holder, drawer)
	drawer.position = shut
	crank.rotation = Vector3.ZERO
	var tw := holder.create_tween()
	holder.set_meta("ringing", tw)
	tw.tween_property(crank, "rotation:z", TAU, 0.35).set_trans(Tween.TRANS_SINE)
	tw.tween_property(drawer, "position", shut + Vector3(-DRAWER_OUT, 0, 0), 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(1.1)
	tw.tween_property(drawer, "position", shut, 0.25).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(func() -> void:
		holder.set_meta("open", false)
		Sound.play("clink", -13.0, 0.75))

## Stops whatever the drawer is doing and says where it sits shut.
static func _drawer_ready(holder: Node3D, drawer: Node3D) -> Vector3:
	if holder.has_meta("ringing"):
		(holder.get_meta("ringing") as Tween).kill()
	if not holder.has_meta("shut"):
		holder.set_meta("shut", drawer.position)
	holder.set_meta("open", false)
	return holder.get_meta("shut")

## The drawer pulled out by hand, or pushed home: it stays as you leave it.
static func toggle_drawer(shop: Node3D) -> void:
	var holder := shop.find_child("CashRegister", true, false) as Node3D
	var drawer := holder.find_child("Drawer", true, false) as Node3D if holder != null else null
	if drawer == null:
		return
	var out := not (holder.get_meta("open", false) as bool)
	if holder.has_meta("shut"):
		out = drawer.position.distance_to(holder.get_meta("shut")) < DRAWER_OUT * 0.5
	var shut := _drawer_ready(holder, drawer)
	holder.set_meta("open", out)
	var tw := holder.create_tween()
	holder.set_meta("ringing", tw)
	tw.tween_property(drawer, "position", shut + Vector3(-DRAWER_OUT if out else 0.0, 0, 0), 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT if out else Tween.EASE_IN)
	if out:
		Sound.play("tool_pick", -8.0, 0.65)
	else:
		tw.tween_callback(func() -> void: Sound.play("clink", -11.0, 0.75))

## One key goes down under the finger and springs back.
static func press_key(shop: Node3D, key: Node3D) -> void:
	if not key.has_meta("rest"):
		key.set_meta("rest", key.position)
	if key.has_meta("pressing"):
		(key.get_meta("pressing") as Tween).kill()
	var rest: Vector3 = key.get_meta("rest")
	key.position = rest
	var tw := key.create_tween()
	key.set_meta("pressing", tw)
	tw.tween_property(key, "position", rest - key.basis.y.normalized() * 0.007, 0.05)
	tw.tween_property(key, "position", rest, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	Sound.play("click", -9.0, randf_range(1.15, 1.45))

## A Timberline house-kit piece (assets/kit), stretched to `size` (x along it, y up, z through it), bottom at pos.y, centred on pos.
## A kit piece on a given render layer (the outside one for buildings in the town), toned like the shop's.
static func _kit_layer(root: Node3D, piece: String, pos: Vector3, yaw: float, size: Vector3, layer: int) -> Node3D:
	var n := _prop(root, "kit/" + piece, pos, 0.0, yaw, layer, size)
	_grade(n, KIT_GRADE)
	return n

static func _kit(root: Node3D, piece: String, pos: Vector3, yaw: float, size: Vector3) -> Node3D:
	var n := _prop(root, "kit/" + piece, pos, 0.0, yaw, 1, size)
	_grade(n, KIT_GRADE)
	return n

## The kit's logs and planks are a loud orange; inside the lamp-lit shop they are toned down to aged wood (a multiply on each material's colour).
const KIT_GRADE := Color(0.6, 0.57, 0.54)
static var _graded := {}

static func _grade(n: Node, tint: Color) -> void:
	if n == null:
		return
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		if m.mesh == null:
			continue
		for i in m.mesh.get_surface_count():
			var mat := m.get_active_material(i)
			if not (mat is BaseMaterial3D):
				continue
			if not _graded.has(mat):                   ## one graded copy per kit material, shared by every piece that uses it
				var g := (mat as BaseMaterial3D).duplicate() as BaseMaterial3D
				g.albedo_color = g.albedo_color * tint
				_graded[mat] = g
			m.set_surface_override_material(i, _graded[mat])

static func _prop(root: Node3D, file: String, pos: Vector3, h: float, yaw: float = 0.0, layer: int = 1, fit_box: Vector3 = Vector3.ZERO) -> Node3D:
	var path := "res://assets/%s.glb" % file
	if not ResourceLoader.exists(path):
		return null
	var m := (load(path) as PackedScene).instantiate() as Node3D
	var box := AABB()
	var first := true
	for mi in m.find_children("*", "MeshInstance3D", true, false):
		var inst := mi as MeshInstance3D
		inst.layers = layer
		var b := Models._rel(m, inst) * inst.get_aabb()
		box = b if first else box.merge(b)
		first = false
	var holder := Node3D.new()
	holder.position = pos
	holder.rotation.y = yaw
	if fit_box != Vector3.ZERO:
		var k := Vector3(fit_box.x / maxf(box.size.x, 0.001), fit_box.y / maxf(box.size.y, 0.001), fit_box.z / maxf(box.size.z, 0.001))
		var keep := maxf(k.x, maxf(k.y, k.z))
		for a in 3:                                    ## an axis left at 0 keeps the proportion of the others
			if fit_box[a] <= 0.0:
				k[a] = keep
		holder.scale = k
	else:
		holder.scale = Vector3.ONE * h / maxf(box.size.y, 0.001)
	m.position = Vector3(-box.get_center().x, -box.position.y, -box.get_center().z)
	holder.add_child(m)
	root.add_child(holder)
	return holder

## Furnishes the shop with Timberline's own props: a barrel of odds and ends, an axe; outside, steps,
## a mailbox and a lantern by the door.
static func _dress(shop: Node3D) -> void:
	_prop(shop, "shop/HK_barrel_crate", Vector3(2.55 + EXT, 0, -0.95), 0.8, 0.4)
	_prop(shop, "shop/TOOL_axe", Vector3(2.88 + EXT, 0, -0.75), 0.85, 0.3)
	# a pitched roof like the town's cabins (Timberline's roof section and log gables), sitting on the walls; the plank ceiling hides it inside
	var span := 6.0
	var rise := span * 0.38
	_kit_layer(shop, "HK_roof_section", Vector3(ROOM_MID, 2.62, -1.5), PI * 0.5, Vector3(span, rise, ROOM_W + 0.8), 2)
	for gs: float in [-1.0, 1.0]:
		_kit_layer(shop, "HK_gable", Vector3((ROOM_L - 0.02) if gs < 0.0 else (ROOM_R + 0.02), 2.64, -1.5), gs * PI * 0.5, Vector3(span - 0.12, rise - 0.02, 0.4), 2)
	# outside the door
	_kit_layer(shop, "HK_porch", Vector3(DOOR.x, -0.535, -5.25), PI, Vector3(2.6, 3.11, 2.3), 2)    ## a covered porch at the door, its deck level with the shop's floor (the step is under the snow; the roof stays where it was)
	## the threshold board, and shadow under the porch's planks: no snow showing through between them or at the door
	_box(shop, Vector3(DOOR.x, -0.014, -4.04), Vector3(DOOR_W + 0.1, 0.032, 0.3), _mat(Color(0.2, 0.11, 0.06), 0.85))
	var under := _box(shop, Vector3(DOOR.x, -0.014, -5.07), Vector3(1.9, 0.01, 1.85), _mat(Color(0.12, 0.07, 0.04), 1.0))
	under.layers = 2
	_prop(shop, "shop/HK_mailbox", Vector3(DOOR.x - 1.95, 0, -5.8), 1.1, -PI * 0.5, 2)      ## beside the porch steps, its door toward the lane
	_prop(shop, "shop/HK_lantern", Vector3(DOOR.x + 0.75, 1.75, -4.12), 0.32, PI, 2)
	var porch := OmniLight3D.new()                                   ## the porch lamp: lights whoever is waiting outside (outside layer only)
	porch.position = Vector3(DOOR.x + 0.7, 1.9, -4.6)
	porch.omni_range = 3.5
	porch.light_energy = 1.2
	porch.light_color = Color(1.0, 0.82, 0.55)
	porch.light_cull_mask = 2
	shop.add_child(porch)
