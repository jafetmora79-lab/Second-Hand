extends Node
class_name Prep
## Prepares the callers and antiques the day will need, a stage at a time and out of sight, so the main menu does not wait for them and
## nobody's arrival freezes the game.
##
## Each caller and each antique is one task made of short stages (load its files, build it, fit its working parts, draw it once under
## the counter, put it away). A stage runs on the main thread (the scene tree and the renderer must), at most one per tick, then the
## preparer rests for a few times what it just cost, so its share of the time is small and it is quiet while the player is busy.
## Files are read on a worker thread through ResourceLoader where the platform has threads (not the single-threaded web export,
## which loads them one a stage).
##
## It never touches the game's dice: the pieces it builds are made with its own generator, and are thrown away once drawn. What stays
## is what the engine keeps: the loaded scenes and textures (`keep`), the compiled shaders and the uploaded meshes.
##
## Order of work: what the next callers in the queue need first, then everything else, real pieces before their copies.

const REST_MIN := 0.05                     ## seconds to rest after a stage at the very least
const SLACK_FRAME := 0.05                  ## a frame this slow is already a stutter: let it pass before more work

var game: Node3D
var departing: Node3D
var look_ahead_only := false
# Only the next three scheduled callers. Release references as their visits pass.
var _upcoming_paths: Array[String] = []
var _upcoming_resources := {}
var _requested_path := ""

## What stays loaded between one session and the next (the scene reloads for the main menu, these do not): packed scenes and textures.
static var keep: Array = []
## What has been drawn once already, so a returning session does not do it twice: "person:<id>", "item:<kind>:<copy>".
static var warmed := {}

var _tasks: Array = []                     ## [priority, key, kind, data], lowest priority number first
var _queued := {}
var _cur: Dictionary = {}                  ## the task being worked: {key, steps: Array[Callable], at, node}
var _rest := 0.0
var _view: SubViewport
var _eye: Camera3D
var _dice := RandomNumberGenerator.new()
var paused := false                        ## set while something must not be disturbed (a restoration cut-scene, say)

const URGENT := 0
const SOON := 1
const LATER := 2

func _ready() -> void:
	name = "Prep"
	_dice.seed = 7
	_view = SubViewport.new()
	_view.size = Vector2i(64, 64)
	_view.world_3d = get_viewport().find_world_3d()
	_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_view)
	_eye = Camera3D.new()
	_view.add_child(_eye)
	_eye.current = true
	_eye.cull_mask = WARM_LAYER
	_eye.transform = Transform3D(Basis.looking_at(Vector3(0, 1.1, -1.5) - Vector3(0, 1.62, 0.45)), Vector3(0, 1.62, 0.45))

## The tutorial's first caller and piece come first, then the rest of the cast and the pieces, copies last.
func boot() -> void:
	person("trapper", URGENT)
	item("music_box", 0, URGENT)
	for book: Dictionary in [People.FOLK, People.PASSERS, People.BUYERS, People.STORY, People.ROBBERS]:
		for id: String in book:
			person(id, LATER)
	for kind: String in Items.KINDS:
		item(kind, 0, LATER)
	for kind: String in Items.KINDS:                         ## the copies: their marks fitted to the surface once, here, not as they arrive
		if not FrontierItems.has_kind(kind) and Items.COPIES.has(kind):
			for v in range(1, (Items.COPIES[kind] as Array).size() + 1):
				item(kind, v, LATER + 1)

## Everything but the first caller and piece (the New Game's warm-up has drawn those): a stage at a time, in the opening and then as
## each caller is next in line.
func boot_rest() -> void:
	for book: Dictionary in [People.FOLK, People.PASSERS, People.BUYERS, People.STORY, People.ROBBERS]:
		for id: String in book:
			if id != "trapper":
				person(id, LATER)
	for kind: String in Items.KINDS:
		if kind != "music_box":
			item(kind, 0, LATER)
	for kind: String in Items.KINDS:
		if not FrontierItems.has_kind(kind) and Items.COPIES.has(kind):
			for v in range(1, (Items.COPIES[kind] as Array).size() + 1):
				item(kind, v, LATER + 1)

## The callers about to come through the door (the day's queue, in order): the next two now, the third soon.
func plan(queue: Array) -> void:
	if look_ahead_only:
		_upcoming_paths.clear()
		for i in mini(3, queue.size()):
			var id := String(queue[i].get("id", ""))
			var info := _person_info(id)
			if info.is_empty() or id == "trapper":
				continue
			for path: String in ["res://assets/people/%s.glb" % info.get("model", id), "res://assets/ui/portraits/%s.png" % id]:
				if not _upcoming_paths.has(path) and ResourceLoader.exists(path):
					_upcoming_paths.append(path)
		for path: String in _upcoming_resources.keys():
			if not _upcoming_paths.has(path):
				_upcoming_resources.erase(path)
		return
	for i in mini(queue.size(), 3):
		var v: Dictionary = queue[i]
		person(String(v.get("id", "")), URGENT if i < 2 else SOON)
		if v.get("tutorial", false):
			item("music_box", 0, URGENT)

func person(id: String, priority: int) -> void:
	var info := _person_info(id)
	if info.is_empty():
		return
	_add(priority, "person:" + id, "person", [info, id])

## Variant 0 is the real one, 1 and up the copies (a frontier kind's variants are its own pieces: only the first is prepared, the rest
## share its files and shaders and are told apart by their skins' textures, which load as they are wanted).
func item(kind: String, variant: int, priority: int) -> void:
	if not Items.KINDS.has(kind) and not FrontierItems.has_kind(kind):
		return
	_add(priority, "item:%s:%d" % [kind, variant], "item", [kind, variant])

func _person_info(id: String) -> Dictionary:
	for book: Dictionary in [People.FOLK, People.BUYERS, People.PASSERS, People.STORY, People.ROBBERS]:
		if book.has(id):
			return book[id]
	return {}

func _add(priority: int, key: String, kind: String, data: Array) -> void:
	if warmed.has(key):
		return
	if _queued.has(key):                                   ## already waiting: only ever moved up
		for t: Array in _tasks:
			if t[1] == key and priority < int(t[0]):
				t[0] = priority
		_tasks.sort_custom(func(a: Array, b: Array) -> bool: return int(a[0]) < int(b[0]))
		return
	_queued[key] = true
	_tasks.append([priority, key, kind, data])
	_tasks.sort_custom(func(a: Array, b: Array) -> bool: return int(a[0]) < int(b[0]))

func pending() -> int:
	return _tasks.size() + (1 if not _cur.is_empty() else 0)

var _reported := false

var _last_input := 0                     ## (msec of the last key, click or mouse move: the long tail of copies waits for a still moment)
func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion or event is InputEventKey or event is InputEventMouseButton or event is InputEventJoypadMotion:
		_last_input = Time.get_ticks_msec()

func _process(delta: float) -> void:
	if paused or game == null or not is_instance_valid(game):
		return
	# Web loads are synchronous even at stage zero. Never start the NEXT
	# visitor while the current one crosses the window or during a shot.
	if is_instance_valid(departing) or game.state in ["intro", "walking"] or (game.ui != null and game.ui.cinema):
		return
	# Keep synchronous model loads out of the guided arrival and first conversation.
	if game.tutor != null and game.tutor.active() and game.tutor.tag == "tour" and game.tutor.step_id() not in ["ledger", "ledger_close"]:
		return
	if look_ahead_only:
		if not OS.has_feature("web") and game.state == "idle" and not game.restoring and not game.at_bench and delta <= SLACK_FRAME:
			_prefetch_one()
		return
	if not _cur.is_empty():
		Perf.frame(delta)
	if _cur.is_empty():
		if _tasks.is_empty():
			if Perf.on and not _reported and warmed.size() > 0:
				_reported = true
				Perf.mark("prep: everything prepared")
				Perf.report()
				if OS.get_cmdline_user_args().has("--perf-quit"):
					get_tree().quit()
			return
		_begin(_tasks.pop_front())
	if _burst():
		var end := Time.get_ticks_usec() + (LESSON_BURST_US if game.tutor.step_id() in ["ledger", "ledger_close"] else BURST_US)
		while Time.get_ticks_usec() < end:
			if _cur.is_empty():
				if _tasks.is_empty():
					break
				_begin(_tasks.pop_front())
			if bool(_stage()["again"]):
				break
		_rest = 0.0
		return
	if _rest > 0.0:
		_rest -= delta
		return
	if delta > SLACK_FRAME:
		return                                              ## the game is struggling right now: not on top of that
	var pr := int(_cur.get("priority", LATER))
	if pr > LATER and Time.get_ticks_msec() - _last_input < 2500:
		return                                              ## the copies' marks: not while the player is turning, moving or clicking, only when they are still
	if pr > URGENT and not _quiet():
		return                                              ## only what the next caller needs while the player is busy
	if pr > SOON and not (game.state in ["menu"] or (game.state == "idle" and delta <= SLACK_FRAME * 0.6 and not game.ui.reading())):
		return                                              ## the rest only where a hitch is least seen: the menu, or the shop at rest on a smooth frame
	var done := _stage()
	_rest = maxf(REST_MIN if not done["again"] else 0.0, float(done["cost"]) * _duty())

## Runs the current task's next stage; says how long it took and whether it must be asked again (a file still loading).
func _stage() -> Dictionary:
	var t0 := Time.get_ticks_usec()
	var steps: Array = _cur["steps"]
	var at: int = _cur["at"]
	var again: bool = bool(steps[at].call())                 ## true: not ready yet (a file still loading), same stage next tick
	var cost := float(Time.get_ticks_usec() - t0) / 1000000.0
	Perf.add("prep stage", t0)
	if Perf.on and cost > 0.03:
		print("[perf]   slow stage: %s step %d took %.0f ms" % [_cur["key"], at, cost * 1000.0])
	if not again:
		_cur["at"] = at + 1
		if int(_cur["at"]) >= steps.size():
			warmed[_cur["key"]] = true
			_queued.erase(_cur["key"])
			_cur = {}
	return {"again": again, "cost": cost}

## A screen the player is reading (the morning's post, the ledger lesson) hides a burst of work: stages run back to back, a slice of
## each frame, with none of the usual waiting for a quiet moment.
const BURST_US := 4500
const LESSON_BURST_US := 8000          ## (the ledger lesson: a still page, nothing to hitch)
func _burst() -> bool:
	return game.ui.reading() or game.tutor.step_id() in ["ledger", "ledger_close"]

## Tasks the next callers need (not the long tail of copies): the shop is ready for them when there are none.
func urgent_pending(up_to: int = SOON) -> int:
	var n := 0
	for t: Array in _tasks:
		if int(t[0]) <= up_to:
			n += 1
	if not _cur.is_empty() and int(_cur.get("priority", LATER)) <= up_to:
		n += 1
	return n

func _exit_tree() -> void:
	if _requested_path != "":
		# Godot requires collecting a threaded request. Only one can be outstanding.
		ResourceLoader.load_threaded_get(_requested_path)
		_requested_path = ""

## One outstanding read and six resident paths at most. Web exports without
## workers use the existing admission path for a cold resource.
func _prefetch_one() -> void:
	if _requested_path != "":
		var status := ResourceLoader.load_threaded_get_status(_requested_path)
		if status == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			return
		if status == ResourceLoader.THREAD_LOAD_LOADED:
			var resource := ResourceLoader.load_threaded_get(_requested_path)
			if _upcoming_paths.has(_requested_path):
				_upcoming_resources[_requested_path] = resource
		_requested_path = ""
		return
	for path in _upcoming_paths:
		if _upcoming_resources.has(path):
			continue
		if ResourceLoader.has_cached(path):
			_upcoming_resources[path] = load(path)
		elif ResourceLoader.load_threaded_request(path) == OK:
			_requested_path = path
		return

## Is the player waiting about, or watching something that doesn't ask for their hands? (Nothing optional runs on the menu's snow,
## nor while a piece is looked at or restored.)
func _quiet() -> bool:
	return game.state in ["menu", "idle", "walking", "at_door", "intro"] and not game.restoring

## How many times a stage's cost to rest after it: little where nothing is going on, a lot while the player is looking closely.
func _duty() -> float:
	match game.state:
		"menu", "intro":
			return 0.7
		"inspect", "haggle", "talk":
			return 6.0
		_:
			return 4.0 if not game.restoring else 8.0

func _begin(t: Array) -> void:
	var data: Array = t[3]
	var task := {"key": t[1], "at": 0, "node": null, "priority": t[0]}
	if String(t[2]) == "person":
		task["steps"] = [_p_files.bind(task, data), _p_draw.bind(task, data), _drop.bind(task)]
	else:
		var steps := [_i_request.bind(task, data), _i_wait.bind(task, data), _i_begin.bind(task, data), _i_clues.bind(task, data)]
		if int(data[1]) == 0:                                ## (a copy's marks are all that is wanted of it: no working parts)
			steps.append(_i_parts.bind(task, data))
		steps.append_array([_i_draw.bind(task, data), _drop.bind(task)])
		task["steps"] = steps
	_cur = task

# ---- files ----------------------------------------------------------------------------------------------------------------------------

## Reads `path` on a worker thread (a request now, collected by `_fetched`), or at once where there are no threads.
static func _request(path: String) -> void:
	if not OS.has_feature("web") and ResourceLoader.exists(path) and not ResourceLoader.has_cached(path):
		ResourceLoader.load_threaded_request(path)

## Takes the loaded resource (and keeps it); false if it is still being read.
static func _fetched(path: String) -> bool:
	if not ResourceLoader.exists(path):
		return true
	if not OS.has_feature("web") and not ResourceLoader.has_cached(path):
		var st := ResourceLoader.load_threaded_get_status(path)
		if st == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			return false
		if st == ResourceLoader.THREAD_LOAD_LOADED:
			keep.append(ResourceLoader.load_threaded_get(path))
			return true
	keep.append(load(path))
	return true

# ---- a caller -----------------------------------------------------------------------------------------------------------------------

func _p_files(task: Dictionary, data: Array) -> bool:
	var info: Dictionary = data[0]
	var id: String = data[1]
	var model := "res://assets/people/%s.glb" % String(info.get("model", id))
	var portrait := "res://assets/ui/portraits/%s.png" % id
	if not task.has("asked"):
		_request(model)
		_request(portrait)
		task["asked"] = true
		return true
	if not task.has("model_ready"):
		if not _fetched(model):
			return true
		task["model_ready"] = true
		if OS.has_feature("web"):
			return true
	return not _fetched(portrait)

# Keep the original bits for lighting. Only the temporary models also
# have this bit, so warming one mesh never redraws the town behind it.
const WARM_LAYER := 1 << 18

static func draw_once(view: SubViewport, eye: Camera3D, model: Node3D, center: Vector3) -> void:
	for child in model.find_children("*", "GeometryInstance3D", true, false):
		var geometry := child as GeometryInstance3D
		geometry.layers |= WARM_LAYER
	eye.position = center + Vector3(0, 0, 1.65)
	view.render_target_update_mode = SubViewport.UPDATE_ONCE

func _p_draw(task: Dictionary, data: Array) -> bool:
	var info: Dictionary = data[0]
	var id: String = data[1]
	var f := People.figure(info, id)
	var outside := hash(id) % 2 == 0                         ## (some through the porch camera, as at the door)
	f.position = game.PORCH if outside else Vector3(0, 0, -1.5)
	f.scale = Vector3.ONE * 0.02                             ## (cloaked: still drawn once, so its shaders are made, but too small for anyone to see)
	game.add_child(f)
	if outside:
		People.set_layers(f, 2)
	draw_once(_view, _eye, f, f.position + Vector3.UP * 0.02)
	task["node"] = f
	return false

# ---- an antique ---------------------------------------------------------------------------------------------------------------------

func _i_paths(kind: String) -> Array:
	if FrontierItems.has_kind(kind):
		return [FrontierItems.model_path(kind)]
	return ["res://assets/items/%s.glb" % kind, "res://assets/items/%s_parts.glb" % kind]

func _i_request(task: Dictionary, data: Array) -> bool:
	var kind := String(data[0])
	var it := Items.make(kind, _dice, 1.0 if int(data[1]) > 0 else 0.0, int(data[1]))
	task["it"] = it
	for p: String in _i_paths(kind):
		_request(p)
	for c: Dictionary in it.get("clues", []):                ## the artwork of each mark, read on the worker thread too
		if String(c.get("tex", "")) != "":
			_request(Marks.DIR % String(c["tex"]))
	return false

func _i_wait(task: Dictionary, data: Array) -> bool:
	var paths := _i_paths(String(data[0]))
	for c: Dictionary in (task["it"] as Dictionary).get("clues", []):
		if String(c.get("tex", "")) != "":
			paths.append(Marks.DIR % String(c["tex"]))
	for p: String in paths:
		if not task.get("got", {}).has(p):
			if not _fetched(p):
				return true
			if not task.has("got"):
				task["got"] = {}
			task["got"][p] = true
			if OS.has_feature("web"):
				return true
	return false

func _i_begin(task: Dictionary, _data: Array) -> bool:
	task["build"] = Models.build_begin(task["it"])
	task["node"] = task["build"]["root"]
	return false

## One clue a stage, then the colliders.
func _i_clues(task: Dictionary, _data: Array) -> bool:
	return not Models.build_step(task["build"])

func _i_parts(task: Dictionary, _data: Array) -> bool:
	Mechanism.attach(task["node"], task["it"])
	Dirt.prepare(task["node"])
	return false

func _i_draw(task: Dictionary, data: Array) -> bool:
	var n: Node3D = task["node"]
	n.position = Shop.MAT + Vector3(0, -0.02, 0)             ## inside the counter's top: drawn, never seen
	n.scale = Vector3.ONE * 0.02
	game.add_child(n)
	if int(data[1]) == 0:
		Dirt.show(n, task["it"])
	draw_once(_view, _eye, n, n.position)
	return false

func _drop(task: Dictionary) -> bool:
	var n = task.get("node")
	if n != null and is_instance_valid(n):
		(n as Node).queue_free()
	return false
