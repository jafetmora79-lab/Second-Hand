extends Node3D

const ShopLoading = preload("res://scripts/shop_loading.gd")
## Worth a Fortune: the day in the shop.
## Customers come in one at a time. A seller puts their object on the mat: inspect it (drag to turn, scroll to zoom, hold the loupe over details to find
## clues), then make an offer and haggle, or send them away. A buyer looks over your shelves and makes you an offer for what they like.
## Rent is due on day 7. Everyone rings at the electric door first: look at them on the porch camera and buzz them in, or don't.
## The shop remembers who brought fakes and who robbed it, and says so on the camera next time.

const START_MONEY := 500
const RENT := 600                          ## the first week's rent (RENTS has every week's)
const RENT_DAY := 7                        ## the first rent day: rent falls due every RENT_EVERY days
const RENTS := [600, 750, 900]             ## weeks 1, 2 and 3; every week after the third costs the last
const RENT_EVERY := 7
const FINALE_DAY := 21                     ## the third rent: the town makes up its mind about you (and the shop can stay open after)
const MOOD_BONUS := 0.06                   ## how much more the argument a caller warms to moves the price
const LOUPE_REACH := 0.032                 ## metres from a clue's spot that still counts
const CLICK_SLIP := 6.0                    ## pixels: a left press that moves less than this is a click (examine), more is a turn
const PORCH := Vector3(-2.2, 0, -6.0)      ## where callers wait, outside the door
const STREET := Vector3(12.0, 0, -7.6)     ## where they come from and go back to: up the lane, out of sight to the right
const LANE := Vector3(-2.2, 0, -7.6)       ## the lane in front of the door; callers walk along it past the window
const WALK_SPEED := 1.4                    ## metres a second along the lane
const DOORWAY_X := -2.08                   ## through the door a little right of its middle: the leaf stands open on the left
const INSIDE := Vector3(DOORWAY_X, 0, -3.15)       ## just inside the door
## The way through the shop between the door and the counter: from just inside the door, along the aisle, then straight up to the
## counter (and the same in reverse), so nobody slides sideways across the room.
const ROUTE_IN := [Vector3(-1.55, 0, -2.75), Vector3(-0.3, 0, -2.35), Vector3(0.0, 0, -1.95)]
const ROUTE_OUT := [Vector3(-0.3, 0, -2.35), Vector3(-1.55, 0, -2.75)]
const RAIL_CLEAR := -0.635                 ## nothing on the mat reaches further back than this (the rail is at -0.66)
const SILL := Vector3(DOORWAY_X, 0, -4.35)         ## just outside the door, on the porch
const TURN_TIME := 0.3                     ## seconds to turn toward the next leg of a walk

const DEFAULT_SEED := 2026
var rng := RandomNumberGenerator.new()     ## everything that decides the game: who comes, what they bring, prices, robberies
var fx_rng := RandomNumberGenerator.new()  ## looks only (animals, how an object lies on the mat): never touches the game's own dice
var game_seed := DEFAULT_SEED              ## a run is fully reproducible from this; set with --seed=N after -- on the command line
var seed_override := -1                    ## set before the node enters the tree (tests) to choose the seed without the command line
var cam: Camera3D
var shop: Dictionary
var ui: ShopUi
var money := START_MONEY
var day := 1
var queue: Array = []                      ## today's visitors: {"type": "seller"/"buyer", "id": ...}
var visitor: Dictionary = {}               ## who is at the counter
var figure: Node3D = null
var item: Dictionary = {}                  ## the object on the mat
var item_node: Node3D = null
var pivot: Node3D
var stock: Array = []                      ## {"item", "paid", "node"}
var state := "idle"                        ## idle, walking, talk, inspect, haggle, sell, day_end, over
var ask := 0                               ## the price on the table
var patience := 0
var dwell := 0.0
var dwell_clue := ""
var zoom := 0.85
var _press_at := Vector2.INF               ## where the left button went down on a held piece, while it may still be a click
var focus_k := 0.0                         ## 0 .. 1: how far the view has gone to the detail just found
var _focus := {}                           ## {"clue", "t", "hold", "in" (full close-up or a glance)}
const FOCUS_IN := 0.32
const FOCUS_OUT := 0.32
var dragging := false
# the view from behind the counter: look around by dragging the scenery with the left button (or the arrow keys / WASD); while a customer talks, the camera turns to
# frame their face and narrows a little, as The Veil's conversation camera does (world.gd talk camera: FOV x0.9, ~0.4 s to settle)
const SHOP_EYE := Vector3(0, 1.62, 0.35)
const SHOP_LOOK := Vector3(0, 1.3, -2.2)
const SHOP_FOV := 66.0                     ## the view from behind the counter
const INSPECT_FOV := 60.0                  ## a piece held up to look at (as before: the loupe's distances are set by it)
const MONITOR_FOV := 37.0                  ## leaning in on the porch camera's monitor
const TALK_FOV_SCALE := 0.86               ## the zoom on a speaker: a touch tighter than The Veil's 0.9, the shop is small
const TALK_EASE := 7.0                     ## ~0.4 s to settle on the speaker
const LOOK_EASE := 10.0
var look_yaw := 0.0                        ## the player's own look-around, relative to the counter view
var look_pitch := 0.0
const DRAG_START := 6.0                    ## pixels the held left button must move before a click becomes a drag of the view
const DRAG_TURN := 3.5                     ## radians the view turns for a drag the width of the screen
var _look_from := Vector2.INF              ## where the left button went down on the scenery (INF: it isn't held there)
var _look_dragging := false
var marks := {}                            ## what the player has done during the tour (TutorialSteps.observe), saved with the week
var talk_focus := false                    ## a customer is talking: frame them (until the player looks away)
var visits: Visits                         ## when callers come, how long they wait, and the shop's hours (scripts/visits.gd)
var door_engaged := false                  ## you are answering the caller on the step (until then they wait while you finish up)
var visit_n := 0                           ## which encounter this is: a delayed reply meant for an earlier one is dropped
var suspended: Dictionary = {}             ## the shelf entry of a job set aside for a caller, to take up again ({} none)
const VIEW_STATES := ["idle", "walking", "at_door", "talk", "sell", "robbery", "refused", "story"]
const MONITOR_SNAP := 0.26                 ## look within this angle (radians) of the monitor and the view zooms in to it
var want_q := Quaternion.IDENTITY          ## where the held object is turning to (drags and the turn buttons set it; it eases there)
var rest_q := Quaternion.IDENTITY          ## how it lay on the mat, for "Reset"
const MAT_TOP := Shop.COUNTER_TOP + 0.011  ## the velvet's surface
var _lift_tw: Tween                        ## the piece being raised or set down
var lens: Loupe                            ## the jeweller's loupe (Z or its button while inspecting)
var lens_up := false
var eye: EyeOverlay                        ## Expert's Eye (V while inspecting)
var eye_on := false
var _inspect_light: OmniLight3D            ## a soft fill by your eye while a piece is held up, so undersides can be read
var rest_h := 0.15                         ## the centre of the object on the mat above Shop.MAT: its underside then touches the velvet
const HELD_H := 0.3                        ## ...and while you hold it up to look: clear of the mat however you turn it
var day_log := {"bought": 0, "sold": 0, "spent": 0, "earned": 0, "profit": 0, "robbed": 0}
var week_profit := 0                       ## realised profit all week: what sold pieces fetched, less what you paid for them
## The town's opinion of the shop, 0..100 (starts at 50). Each kind of thing counts once per encounter: a fair purchase +2,
## a lowball -4, turning away someone with a clean record -2, knowingly offering a copy as genuine -8. Buyers pay a little more
## or less for it; a good name at the end of the week is the best ending.
const STANDING_START := 50
const STANDING_GOOD := 70                  ## rent paid and at least this: "A Place in Town"
var standing := STANDING_START
const RENT_DAY_PIECES := 4                 ## how many pieces each rent-day buyer will take
var ending := ""                           ## set on day 21 ("A Place in Town" or "Open for Business"), or "The Last Customer" on any rent
                                           ## day you can't pay
var shelf_slots: Array = []
var shelf_meta: Dictionary = {}            ## (see Shop.build) each shelf place: its group, middle, direction and number
var rep := {}                              ## what the shop remembers about each caller: {"visits", "fakes", "robbed"}
var feed: SubViewport                      ## the porch camera
var day_total := 1                         ## callers today, for the time of day: morning at the first, night after the last
var day_time := 0.0                        ## 0 morning .. 1 night, shown through the window (worked out from game_hour: nothing tweens it)
var game_hour := 8.0                       ## THE time of day, 8.0 (opening) to 20.0 (dark): the clock's hands and the sky both read it
var _night := false                        ## the day's trading is over (or the shop is shut for the day): the evening runs on to dark
const NIGHT_WORK := 120.0                  ## seconds at the bench after closing before trouble can come ...
var night_risk := 0.3                      ## ... and the chance that it does, once a night
var _night_work := 0.0
var _night_rolled := false
var _resume_hour := -1.0                   ## a saved afternoon's hour, for the day that starts from it
var _lit_time := -1.0
var tutorial := 0                          ## the guided first customer on day 1: the step shown (0 not started, -1 done or skipped)

## The tutorial itself is scripts/tutorial.gd and scripts/tutorial_steps.gd; `tutorial` above only says whether this week has had it.
var tutor: Tutorial
var lessons: Array = []                    ## workbench tools whose lesson has been had (or skipped), saved with the week
var _steps_by_tool := {}                   ## repair steps finished this session, by the tool they took

## Frontier developer testing: its script exists only in debug builds (see export_presets.cfg).
const FRONTIER_DEV := "res://scripts/frontier/dev/frontier_dev.gd"
var test_session := false                  ## a testing session: nothing is saved and the day never ends

func _ready() -> void:
	Perf.mark("_ready begin")
	var dev: GDScript = load(FRONTIER_DEV) as GDScript if OS.is_debug_build() and ResourceLoader.exists(FRONTIER_DEV) else null
	if dev != null:
		dev.call("prepare", self)
	game_seed = seed_override if seed_override >= 0 else _seed_from_args()
	rng.seed = game_seed
	fx_rng.seed = game_seed + 1
	events = TownEvents.new(game_seed)
	visits = Visits.new(game_seed)
	var t_shop := Perf.now()
	shop = Shop.build(self)
	Perf.add("Shop.build", t_shop)
	Finish.both_sides.call_deferred(self)               ## fewer graphics programs to compile as the page loads
	shelf_slots = shop["shelves"]
	shelf_meta = shop["shelf_meta"]
	_build_feed()
	_animal_loop()
	cam = Camera3D.new()
	cam.fov = SHOP_FOV
	cam.near = 0.02
	add_child(cam)
	cam.current = true
	_shop_view(true)
	pivot = Node3D.new()
	pivot.position = Shop.MAT + Vector3(0, 0.15, 0)
	add_child(pivot)
	var grade := CanvasLayer.new()                       ## the Winter Amber vignette and grain, under the HUD
	grade.layer = 0
	add_child(grade)
	var veil := ColorRect.new()
	veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	amber = ShaderMaterial.new()
	amber.shader = load("res://shaders/winter_amber.gdshader") as Shader
	amber.set_shader_parameter("inspection", 0.0)
	veil.material = amber
	grade.add_child(veil)
	var layer := CanvasLayer.new()
	add_child(layer)
	ui = ShopUi.new()
	ui.game = self
	layer.add_child(ui)
	tutor = Tutorial.new()
	tutor.game = self
	layer.add_child(tutor)
	tutor.finished.connect(_tutor_finished)
	Sound.attach(self)
	bench_tools = BenchTools.new()
	bench_tools.name = "BenchTools"
	add_child(bench_tools)
	bench_tools.setup(TOOL_ROLL, Vector3(1, 0, 0), Vector3(0, 0, 1))
	bench_tools.set_owned(tools_owned)
	Shop.show_equipment(shop["node"], craft.delivered)
	cine_cam = Camera3D.new()
	cine_cam.fov = 50.0
	add_child(cine_cam)
	prep = Prep.new()
	prep.game = self
	add_child(prep)
	menus = Menus.new()
	menus.game = self
	add_child(menus)
	var touch := Touch.new()                             ## phones: fingers, a larger interface, the touch bar (scripts/touch.gd)
	touch.name = "Touch"
	touch.game = self
	add_child(touch)
	aim = Aim.new()                                      ## the centre dot of the first-person look (scripts/aim.gd)
	aim.name = "Aim"
	aim.visible = false
	ui.add_child(aim)
	if dev != null:
		add_child(dev.new())
	if cinematics:
		Prefs.load_prefs()
		Prefs.apply_audio()
		Prefs.apply_screen()
		if get_tree().has_meta("shop_entry"):
			var action: String = get_tree().get_meta("shop_entry")
			get_tree().remove_meta("shop_entry")
			_title_view(false)
			if DisplayServer.get_name() != "headless":
				prep_on = true
				await _prepare_entry(action == "new")
			if action == "continue":
				menu_continue()
			else:
				menu_new()
		elif title_menu:
			_title_view()
			if DisplayServer.get_name() != "headless":
				prep_on = true
				_warm_behind_curtain()
		else:
			_open_day()
	else:
		_start_day()

# ---- the menus ----------------------------------------------------------------------------------------------------------------------

var menus: Menus
var title_menu := true                     ## tests of the day itself start past the main menu

## The shop from the lane, still, snow falling: what the main menu stands in front of.
func _title_view(show_menu := true) -> void:
	state = "menu"
	ui.set_cinema(true)
	Outside.light_front(true)
	Shop.light_front(shop["node"], true)
	Shop.set_sign(shop.get("sign"), 1.0)
	_set_time(0.74, 0.1)
	cine_cam.fov = 52.0
	cine_cam.transform = Transform3D(Basis.looking_at(Vector3(0.1, 2.0, -4.0) - Vector3(-4.2, 2.0, -11.4)), Vector3(-4.2, 2.0, -11.4))
	cine_cam.current = true
	Sound.music("title", 0.0)
	Sound.room(true)
	if show_menu:
		menus.show_main()

func menu_continue() -> void:
	ui.veil_to(1.0, 0.0)                                  ## dark at once: nothing of the default first morning shows behind the menu, the curtain or the load
	if tiered and not late_warm:
		await _late_gate()
		late_warm = true
	_leave_title()
	load_game()
	_open_day(day > 1)                                    ## (past the first morning: no establishing shot, straight into the shop out of the dark)

func menu_new() -> void:
	ui.veil_to(1.0, 0.0)
	if tiered and not late_warm and OS.has_feature("web") and bool(JavaScriptBridge.eval("location.search.indexOf('gate') >= 0")):
		await _late_gate()                                    ## (a test: ?gate on the address walks the second pack's gate before the new week)
	delete_save()
	if not "cleaning" in craft.delivered:
		craft.delivered.append("cleaning")
	_equip()
	_leave_title()
	if cinematics:
		_play_intro()
	else:
		_open_day()

func _leave_title() -> void:
	ui.veil_to(1.0, 0.0)                                   ## the day's own opening starts out of the dark
	ui.set_cinema(false)
	state = "idle"

func to_main_menu() -> void:
	Sound.hush(false)
	get_tree().change_scene_to_file("res://title.tscn")

## "" if the week can be saved as it stands, else why not. The save holds a morning: a day under way can't be put back as it was.
func why_no_save() -> String:
	var untouched := state == "idle" and not restoring and queue.size() >= day_total \
		and int(day_log.get("bought", 0)) + int(day_log.get("sold", 0)) + int(day_log.get("spent", 0)) + int(day_log.get("robbed", 0)) == 0
	if untouched and not _morning.is_empty():
		return ""
	return "A day under way can't be saved. The week saves itself each night at closing."

## Saves the week as this morning found it.
func save_now() -> bool:
	if why_no_save() != "":
		return false
	_morning["tutorial"] = tutorial                           ## what you've been shown stays shown (and a skipped tour skipped)
	_morning["lessons"] = lessons.duplicate()
	_morning["marks"] = marks.duplicate()
	_morning["hints"] = hints.duplicate(true)
	return _write_save(_morning)

## --seed=N among the user arguments (godot ... -- --seed=N) picks the run; otherwise DEFAULT_SEED.
func _seed_from_args() -> int:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--seed="):
			return int(a.substr(7))
	return DEFAULT_SEED

## Array.shuffle() uses the global generator; this uses the game's own, so a seed always gives the same week.
func _shuffle(a: Array) -> void:
	for i in range(a.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var t = a[i]
		a[i] = a[j]
		a[j] = t

# ---- the opening (a new game only; scripts/intro.gd) -----------------------------------------------------------------------------

var intro: Intro = null

func _play_intro() -> void:
	state = "intro"                                      ## no caller is counted down to until the day starts
	Sound.music("title", 1.0)
	Sound.room(false)
	_set_time(0.0, 0.0)
	Shop.set_sign(shop.get("sign"), 1.0)
	_shot_begin()
	ui.veil_to(0.0, 0.0)                                 ## (the intro does its own fades)
	intro = Intro.new()
	intro.game = self
	intro.done.connect(_intro_over)
	add_child(intro)

func intro_view(eye: Vector3, at: Vector3) -> void:
	cine_cam.transform = Transform3D(Basis.looking_at(at - eye), eye)

## The shot front's lights for the views from the lane; the shop's own inside.
func intro_lights(outside: bool) -> void:
	Outside.light_front(outside)
	Shop.light_front(shop["node"], outside)

func _intro_over() -> void:
	intro = null
	prep.paused = false                                      ## the rest of the cast is prepared from here, in the quiet moments (see Prep._quiet)
	_shot_end()
	_shop_view(true)
	ui.veil_to(0.0, 0.0)
	_start_day()
	if not queue.is_empty() and queue[0].get("tutorial", false):
		_opening_amos = true
		_next_visitor()

# ---- the day -----------------------------------------------------------------------------------------------------------------------

func _start_day() -> void:
	_night = false
	_night_work = 0.0
	_night_rolled = false
	if not _kinds_today.is_empty():
		_kinds_yesterday = _kinds_today
	_kinds_today = []
	_last_caller = ""
	_called_today = []
	game_hour = _resume_hour if _resume_hour >= 8.0 and _resume_hour < 20.0 else 8.0      ## a morning opens at eight
	_resume_hour = -1.0
	_push_light(true)
	_morning = _save_data().duplicate(true)
	Sound.music("shop", 4.0)                              ## the day's tune comes in as the shop opens (out of the title, on the first morning)
	Sound.room(true)
	day_log = {"bought": 0, "sold": 0, "spent": 0, "earned": 0, "profit": 0, "robbed": 0, "rent": 0, "equipment": 0}
	queue.clear()
	_story_tick()
	var today: Array = events.active(day, town)
	var sellers := ["trapper", "widow", "kid", "collector", "drifter"]
	_shuffle(sellers)
	if day == 1 and tutorial == 0:                      ## the guided first customer: Old Amos, first in, with a real piece
		sellers.erase("trapper")
		sellers.push_front("trapper")
	var n_sellers := mini(2 + mini(day, 3), sellers.size())
	if "snowstorm" in today:
		n_sellers -= 1                                  ## the storm keeps someone at home
	var legit := rng.randi() % n_sellers                ## one seller a day always brings the real thing, so the rent can be made
	for i in n_sellers:
		var honest: bool = i == legit or (sellers[i] == "trapper" and NpcMemory.has_flag(_rec("trapper"), "recommends"))
		queue.append({"type": "seller", "id": sellers[i], "legit": honest})
	if day == 1 and tutorial == 0:
		queue[0]["legit"] = true
		queue[0]["tutorial"] = true
	var rent_day := rent_for(day) > 0
	var crowd := _day_buyers(today)                    ## who comes to buy today: each a different person, and never the one who came last
	queue.insert(mini(2, queue.size()), {"type": "buyer", "id": crowd[0]})
	if day >= 2 and not rent_day:
		if "winter_festival" in today and events.is_on("winter_festival", day - 1) == false:
			queue.append({"type": "buyer", "id": "decorator", "many": true})       ## the festival's first day: Jo buys for the display
		else:
			queue.append({"type": "buyer", "id": crowd[1]})
	if rent_day:                                        ## rent day: both buyers, last, each willing to take several pieces
		queue.append({"type": "buyer", "id": "collector_b", "many": true})
		queue.append({"type": "buyer", "id": "decorator", "many": true})
	elif "lodge_open" in today and day % 3 == 0 and not queue.any(func(v: Dictionary) -> bool: return v["type"] == "buyer" and v["id"] == "decorator"):
		queue.append({"type": "buyer", "id": "decorator"})        ## the lodge is full: Jo comes by for a second look now and then
	if day >= 2 and not rent_day:                       ## and a third through the door, so there is someone to sell to
		queue.insert(mini(5, queue.size()), {"type": "buyer", "id": crowd[2]})
	var rob := 0.35 if "pass_closed" in today else 0.25    ## nobody can leave the valley: harder times on the street
	if day >= 2 and rng.randf() < rob:                  ## from day 2, trouble: a masked man, now and then
		queue.insert(rng.randi_range(1, queue.size()), {"type": "robber", "id": "robber"})
	if day >= 2:                                      ## the stranger: desperate men rob, men with work and a friend in town don't
		for v: Dictionary in queue:
			if v["type"] == "seller" and v["id"] == "drifter" and not v.get("legit", false) and rng.randf() < _drifter_risk():
				v["type"] = "robber"
	_add_passers(today)
	_demand_calls = 0
	if day == 1 and tutorial == 0:                      ## the second seller: a piece that looks better than it is (see _roll_piece)
		for v: Dictionary in queue:
			if v["type"] == "seller" and not v.get("tutorial", false):
				v["trap"] = true
				v["legit"] = true
				break
	var told := _plan_story()
	_theft_news()
	ui.show_day_title("Day %d" % day, _day_line())
	state = "idle"
	day_total = maxi(1, queue.size())
	_push_light(true)                                    ## (the sky as game_hour has it: eight, or a saved afternoon)
	at_bench = false
	walk_t = 0.0
	visits.open_day(bool(queue[0].get("tutorial", false)))
	tutor.drop()
	if queue[0].get("tutorial", false):
		tutor.start(TutorialSteps.tour(self), "tour")
	elif day > 1:
		tutorial = -1
	_show_sign()
	_deliveries()
	_morning_post(told)
	if prep_on:
		prep.plan(queue)                                      ## and the first callers of the day, ahead of the doorbell

## The day's three buyers: different people, rotated by the day, and the first never the last day's last. Rent day brings Pell and Jo
## itself (see _start_day), so the pool is theirs then.
func _day_buyers(today: Array) -> Array:
	var dice := RandomNumberGenerator.new()
	dice.seed = game_seed * 131 + day
	var pool: Array = People.BUYER_POOL.duplicate()
	for i in range(pool.size() - 1, 0, -1):            ## (a shuffle on its own dice, so the week's other rolls are what they would have been)
		var j := dice.randi() % (i + 1)
		var t: Variant = pool[i]
		pool[i] = pool[j]
		pool[j] = t
	var at: int = pool.find(_last_buyer)
	if at == 0 and pool.size() > 1:                    ## yesterday's last buyer doesn't open today
		pool.push_back(pool.pop_front())
	for i in pool.size():                              ## whoever asked for a piece you now have comes today (not two days running)
		if String(pool[i]) != _called_for and _request_in_stock(String(pool[i])):
			_called_for = String(pool[i])
			pool.push_front(pool.pop_at(i))
			break
		if i == pool.size() - 1:
			_called_for = ""
	_last_buyer = String(pool[mini(1, pool.size() - 1)])
	return pool

var _last_buyer := ""
var _called_for := ""                      ## who came yesterday for a piece they had asked for

## Passers-by with something to sell, over and above the townsfolk: one on the first day, two after it (one fewer in a snowstorm).
## Their own dice, so the week's other callers and goods are what they would have been; never ahead of the day's first caller, nor
## among the rent day's last buyers.
const PASSERS_A_DAY := 1
func _add_passers(today: Array) -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = game_seed * 977 + day
	var faces: Array = queue.filter(func(v: Dictionary) -> bool: return v["type"] == "buyer").map(func(v: Dictionary) -> String: return String(People.BUYERS[v["id"]].get("model", v["id"])))
	var ids: Array = People.PASSERS.keys().filter(func(i: String) -> bool: return not String(People.PASSERS[i].get("model", i)) in faces)      ## (nobody twice in one coat)
	var n := (1 if day == 1 else PASSERS_A_DAY) - (1 if "snowstorm" in today else 0)
	for i in n:
		var id: String = ids.pop_at(dice.randi() % ids.size())
		var last := queue.size()
		for k in queue.size():
			if queue[k].get("many", false):
				last = k
				break
		queue.insert(dice.randi_range(mini(1, last), last), {"type": "seller", "id": id, "legit": false})

## The day's subtitle: what's happening in town today, and the rent.
func _day_line() -> String:
	var parts: Array = []
	for id: String in events.active(day, town):
		if events.days.has(id) and int((events.days[id] as Array)[0]) == day:
			parts.append(_first_upper(String(TownEvents.NAMES[id])))
	var due := rent_for(day)
	if due > 0:
		parts.append("Rent is due tonight: $%d" % due)
	else:
		parts.append("Rent of $%d due on day %d" % [rent_for(next_rent_day(day)), next_rent_day(day)])
	return ".  ".join(parts)

static func _first_upper(t: String) -> String:
	return t.substr(0, 1).to_upper() + t.substr(1)

## The rent that falls due at the close of day `d` (0 if it isn't a rent day).
static func rent_for(d: int) -> int:
	if d <= 0 or d % RENT_EVERY != 0:
		return 0
	return int(RENTS[mini(d / RENT_EVERY - 1, RENTS.size() - 1)])

## The next rent day on or after day `d`.
static func next_rent_day(d: int) -> int:
	return ((maxi(d, 1) - 1) / RENT_EVERY + 1) * RENT_EVERY

## Brings the day's next caller up the lane now (the countdown in visits normally calls it; so do tests).
var _opening_amos := false

func _next_visitor() -> void:
	if queue.is_empty():
		_trading_done()
		return
	if tiered and not late_warm and not bool((queue[0] as Dictionary).get("tutorial", false)):
		if not _late_begin():
			visits.next_in = -1.0                               ## still on its way: the rest of the cast and the antiques first (see _late_gate)
			_late_then(_next_visitor)
			return
	visits.next_in = -1.0
	visit_n += 1
	door_engaged = false
	_last_caller = String(visitor.get("id", ""))
	_no_repeat_caller()
	visitor = queue.pop_front()
	_called_today.append(String(visitor["id"]))
	if visitor["type"] == "buyer" and not visitor.get("many", false) and not _wants_any(visitor["id"]):
		var other := _buyer_who_wants(String(visitor["id"]), String(_last_caller))
		if other != "":
			visitor["id"] = other
		elif not visitor.get("waited", false) and queue.any(func(v: Dictionary) -> bool: return v["type"] == "seller"):
			visitor["waited"] = true                           ## nothing for either of them yet: they call later, after the next seller
			var at := 0
			while queue[at]["type"] != "seller":
				at += 1
			queue.insert(at + 1, visitor)
			visitor = queue.pop_front()
	if prep_on:
		prep.plan(queue)                                      ## the callers after this one, got ready while this one walks in
	var info: Dictionary
	match String(visitor["type"]):
		"seller":
			info = _info_of(visitor["id"])
			if visitor["id"] == "drifter" and (_rec("drifter")["heard"] as Dictionary).has("drifter.them.name2"):
				info = info.duplicate()
				info["name"] = "Cal"                     ## he told you his name, once he was staying
		"buyer":
			info = People.BUYERS[visitor["id"]]
		"story":
			info = _info_of(visitor["id"])
		_:
			info = People.ROBBERS["robber"].duplicate()
			if visitor["id"] != "robber":                ## someone you know, come to rob you
				info.merge(People.FOLK[visitor["id"]], false)
				info["name"] = People.FOLK[visitor["id"]]["name"]
	visitor["info"] = info
	figure = People.figure(info, visitor["id"])
	var start := Vector3(5.4, STREET.y, STREET.z) if _opening_amos else STREET
	_opening_amos = false
	figure.position = start
	add_child(figure)
	People.set_layers(figure, 2)                         ## outside: lit by the cold daylight and the porch lamp
	state = "walking"
	figure.look_at(LANE + Vector3(0, 0, 0.001), Vector3.UP, true)
	People.play(figure, "walk")
	_amos_window_cue = visitor.get("tutorial", false) and tutor.active() and tutor.tag == "tour"
	_cue_seen = false
	var tw := create_tween()
	var f0 := figure
	tw.tween_property(figure, "position", LANE, start.distance_to(LANE) / WALK_SPEED)        ## along the lane, past the window
	tw.tween_callback(func() -> void: f0.look_at(PORCH + Vector3(0, 0, 0.001), Vector3.UP, true))
	tw.tween_property(figure, "position", PORCH, LANE.distance_to(PORCH) / WALK_SPEED)
	tw.tween_callback(_at_door)

## A piece standing on the mat stays clear of the counter's rail behind it, however it lies and whatever lid is open.
func _clear_of_rail(delta: float) -> void:
	if pivot == null or item_node == null or not is_instance_valid(item_node):
		return
	var back := INF
	if not state in ["inspect", "haggle"]:
		for mi in item_node.find_children("*", "MeshInstance3D", true, false):
			var m := mi as MeshInstance3D
			if m.is_visible_in_tree() and not m.has_meta("clue") and not m.has_meta("marker"):
				back = minf(back, (m.global_transform * m.get_aabb()).position.z)
	var off := pivot.position.z - Shop.MAT.z
	var want := 0.0 if back == INF else clampf(RAIL_CLEAR - (back - off), 0.0, 0.2)
	pivot.position.z = Shop.MAT.z + move_toward(off, want, delta * 0.8)

## What this seller has brought: rolled once, when they are let in (or on arrival, if nobody prepared it).
var _kinds_today: Array = []                ## what the day's callers have brought (a kind comes once a day: only the story may bring a second)
var _kinds_yesterday: Array = []

## A kind not seen today, not on the shelves, and if the choice allows not yesterday's either (it falls back, never running dry).
func _fresh_kind() -> String:
	var kinds: Array = Items.KINDS.keys()
	var shelved: Array = stock.map(func(st: Dictionary) -> String: return String(st["item"]["kind"]))
	for avoid: Array in [_kinds_today + shelved + _kinds_yesterday, _kinds_today + shelved, _kinds_today]:
		var open: Array = kinds.filter(func(k: String) -> bool: return not k in avoid)
		if not open.is_empty():
			return String(open[rng.randi() % open.size()])
	return String(kinds[rng.randi() % kinds.size()])

func _roll_piece() -> Dictionary:
	var kind := _fresh_kind()
	if visitor.get("tutorial", false):
		kind = "music_box"                               ## the guided piece: a real one
	elif visitor.get("trap", false):
		kind = "toy_car"                                 ## the first real decision: a true Brandt mark on a tin car whose mainspring is broken
	var fake_chance := float(DialogueManager.style(visitor["id"]).get("fake_chance", 0.18))
	if visitor.get("legit", false) or (int(town.get("secrets", 0)) == 0 and day <= 2):      ## (the first written piece must be real)
		fake_chance = 0.0
	var it: Dictionary
	if visitor.has("story"):                              ## one of the five Harlan pieces (its own dice: the week's don't change)
		var own := RandomNumberGenerator.new()
		own.seed = game_seed * 31 + String(visitor["story"]).hash()
		it = story.make_item(String(visitor["story"]), own)
		story.moved(String(visitor["story"]), "offered", day)
	else:
		it = Items.make("jug" if visitor.get("epilogue", false) else kind, rng, 0.0 if visitor.get("epilogue", false) else fake_chance)
	if visitor.get("trap", false) and not visitor.has("story"):
		it = Items.make("toy_car", rng, 0.0, 0, true)    ## (real, and with every flaw it can have: the mark says "valuable", the key says "broken")
	if visitor.has("test_item"):                          ## (developer testing: the piece chosen)
		it = visitor["test_item"]
	if visitor.get("epilogue", false):
		story.state["epilogue"] = true
	if visitor.get("tutorial", false):
		it["needs"] = ["spring_wear"]                    ## (one repair to learn, with the tool roll that comes with it: the click spring)
	it["seller"] = visitor["id"]
	## Writing under the grime: every piece has it until you have bought one that does (so your second piece, after Amos's box, which
	## has the story's own plate), after that about one real piece in three.
	if not it["fake"] and not visitor.has("story") and not visitor.get("tutorial", false) and Secrets.TABLE.has(String(it["kind"])):
		var roll := absi(hash("secret|%s|%d" % [it["kind"], int(it.get("wear_seed", 0))]))
		if int(town.get("secrets", 0)) == 0 or roll % 100 < 33:
			it["secret_mark"] = Secrets.mark(String(it["kind"]))
	visitor["piece"] = it
	_kinds_today.append(String(it["kind"]))
	return it

var _warm: Node3D                          ## where a piece waits, out of sight, while its owner walks to the counter

## The slow work of putting a piece on the mat, done during the walk in and a step to a frame: the model and its textures, the
## working parts, the grime, and then each mesh drawn once (tiny, under the counter) so the graphics are ready for it. On the web the
## whole lot at once froze the game for about two seconds just as the piece appeared.
func _prepare_piece() -> void:
	var who := visit_n
	var it := _roll_piece()
	var still := func() -> bool: return who == visit_n and visitor.get("piece") == it and not visitor.has("node") and state == "walking"
	var path := "res://assets/ui/portraits/%s.png" % String(visitor["id"])
	if ResourceLoader.exists(path):
		load(path)
	await get_tree().process_frame
	if not still.call():
		return
	var build := Models.build_begin(it)
	var node: Node3D = build["root"]
	while not Models.build_step(build):
		await get_tree().process_frame
		if not still.call():
			node.free()
			return
	await get_tree().process_frame
	if not still.call():
		node.free()
		return
	Mechanism.attach(node, it)
	await get_tree().process_frame
	if not still.call():
		node.free()
		return
	Dirt.prepare(node)
	if _warm == null:
		_warm = Node3D.new()
		add_child(_warm)
	for old in _warm.get_children():
		old.queue_free()
	var shown: Array = node.find_children("*", "GeometryInstance3D", true, false).filter(func(m: Node3D) -> bool: return m.visible)
	for m: Node3D in shown:
		m.visible = false
	_warm.position = Shop.MAT + Vector3(0, -0.02, 0)         ## inside the counter's top: drawn, and not seen
	_warm.scale = Vector3.ONE * 0.02
	_warm.add_child(node)
	visitor["warm"] = [node, shown]
	for m: Node3D in shown:
		await get_tree().process_frame
		if not is_instance_valid(m) or who != visit_n or not visitor.has("warm"):
			return
		m.visible = true
	await get_tree().process_frame
	if who == visit_n and visitor.has("warm"):
		node.visible = false

## The prepared model of the piece, if it is ready for this visit (taking it out of waiting), else null.
func _prepared_node() -> Node3D:
	var w: Array = visitor.get("warm", [])
	visitor.erase("warm")
	if w.is_empty() or not is_instance_valid(w[0]) or visitor.get("piece") != item:
		return null
	var node: Node3D = w[0]
	for m: Node3D in w[1]:
		if is_instance_valid(m):
			m.visible = true
	node.visible = true
	node.get_parent().remove_child(node)
	return node

## Adds to `tw` a walk for `f` from `from` through `pts` at `speed`, turning to face each leg as it starts. Returns the last point.
func _walk(tw: Tween, f: Node3D, from: Vector3, pts: Array, speed: float) -> Vector3:
	var at := from
	for p: Vector3 in pts:
		var d := p - at
		if d.length() < 0.01:
			continue
		var yaw := atan2(d.x, d.z)                       ## the figures face +Z
		tw.tween_callback(func() -> void: _turn(f, yaw))
		tw.tween_property(f, "position", p, d.length() / speed)
		at = p
	return at

## Turns a figure to `yaw` over TURN_TIME, the short way round.
func _turn(f: Node3D, yaw: float) -> void:
	if not is_instance_valid(f):
		return
	var y0 := f.rotation.y
	var tw := create_tween()
	tw.tween_method(func(t: float) -> void:
		if is_instance_valid(f):
			f.rotation = Vector3(0, lerp_angle(y0, yaw, t), 0), 0.0, 1.0, TURN_TIME).set_trans(Tween.TRANS_SINE)

# ---- callers' timing and the shop's hours ------------------------------------------------------------------------------------------

## Nobody else is coming today. The shop is shut and the bench is yours; the day ends when you say.
func _trading_done() -> void:
	visits.hours = "closed"
	visits.next_in = -1.0
	state = "idle"
	_night = true                                         ## the evening runs on to dark (_clock_frame)
	_show_sign()
	_closing_time("That was the day's last caller.")

## Night falls on a shut shop (the last caller gone, or you closed for the day). With something on the shelves to work on, you are asked
## whether to stay at the bench; with nothing, the shop says so and closes up by itself.
func _closing_time(lead: String) -> void:
	var due_now := rent_for(day)
	if due_now > money:
		lead += " Rent of $%d is due tonight and the till holds $%d: sell something before you close." % [due_now, money]
	if test_session or tutor.active() or tutorial >= 0:
		ui.toast("%s Work at the bench as long as you like, then finish the day." % lead)
		return
	if not _work_waiting():
		ui.toast("%s Nothing to work on tonight. Closing the shop." % lead)
		get_tree().create_timer(3.2, false).timeout.connect(func() -> void:
			if state == "idle" and visits.hours == "closed" and not _work_waiting():
				finish_day())
		return
	ui.show_night_prompt(func() -> void:
		ui.hide_actions()
		ui.hide_speech()
		ui.toast("The bench is yours. Finish the day when you're ready."),
		func() -> void: finish_day())

## A caller has been seen to and is on their way: the wait for the next one starts now.
## Staying up at the bench after closing is noticed: after a couple of minutes, once a night, the masked man may force the door.
func _night_frame(delta: float) -> void:
	if _night_rolled or not _night or not restoring or visits.hours != "closed" or state != "idle" or test_session or tutorial >= 0 or tutor.active():
		return
	_night_work += minf(delta, 0.1)
	if _night_work < NIGHT_WORK:
		return
	_night_rolled = true
	if fx_rng.randf() < night_risk:                      ## (its own dice: the week's don't change)
		_break_in()

## From here it is the daytime robbery, as if you had let him in: the job is set aside, he walks to the counter and makes his demand.
func _break_in() -> void:
	suspend_restore()
	ui.close_supplies()
	close_selection()
	to_counter()
	_bench_shown = false
	ui.hide_actions()
	visitor = {"type": "robber", "id": "robber", "info": People.ROBBERS["robber"].duplicate(), "night": true}
	figure = People.figure(visitor["info"], "robber")
	figure.position = PORCH
	add_child(figure)
	People.set_layers(figure, 2)
	state = "at_door"
	door_engaged = true
	Sound.play("chain", -2.0)
	ui.toast("Someone is forcing the door!")
	buzz_in(true)

func _leaving_lane(caller: Node3D) -> void:
	# The next countdown starts now, but the outgoing figure is still visible through the window.
	prep.departing = caller
	_encounter_over()

func _encounter_over() -> void:
	talk_focus = false                                    ## nobody to look at: free look again
	monitor_view = false
	_zoom_dir = Vector3.ZERO
	ui.hide_speech()                                      ## nothing said stays on screen after they have gone
	ui.hide_choices()
	state = "idle"
	item = {}
	door_engaged = false
	visit_n += 1                                          ## whatever they had still to say (a delayed reply) is dropped with them
	get_tree().create_timer(1.5, false).timeout.connect(func() -> void:
		if state == "idle":
			ui.hide_speech()                              ## (nobody is at the counter: no last word is left hanging, Amos's and the day's last caller's included)
			ui.hide_choices())
	if visitor.get("night", false):                      ## the day was already over: no "last caller" again
		return
	if queue.is_empty():
		_trading_done()
	else:
		_schedule_next()
	if _can_resume():
		ui.toast("The %s is where you left it: take it up again when you like." % String(suspended["item"]["name"]).to_lower())

## Does `what` after `secs`, unless that encounter is over by then (or the day is).
func _later(secs: float, what: Callable) -> void:
	var n := visit_n
	get_tree().create_timer(secs, false).timeout.connect(func() -> void:
		if n == visit_n and state != "day_end" and state != "over":
			what.call())

## Each frame: the countdown to the next caller, and the patience of the one on the step.
func _visits_frame(delta: float) -> void:
	if ui.reading():                                     ## the morning's post is open: nobody rings while you read
		pass
	elif tutor.holds_callers():                          ## the tour comes first: nobody is on the way yet
		pass
	elif state == "idle" and visits.next_in > 0.0 and visits.hours == "open" and visits.tier != String(Visits.PACE["idle"]) 			and not restoring and not _work_waiting():
		visits.hurry()                                   ## the work has run out: the next caller comes sooner (checked each frame)
	elif restoring and state == "idle" and not _finishing and _bench_ready and ui.actions_owner == "":
		ui.show_restore_actions()                         ## (the way to put the piece back is never left off the bench)
	elif state == "idle" and visits.tick_next(delta):
		if visits.hours == "paused":
			_missed_caller()
		else:
			_next_visitor()
	elif state == "at_door" and not tutor.holds_door() and visits.tick_wait(delta):
		_caller_gives_up("Whoever was at the door has given up waiting and gone.")
	ui.update_status(_status())

## Closed for a while, and someone would have come: they find the door shut and are lost to the day. (Rent day's buyers and the guided
## first caller come back later instead.)
func _missed_caller() -> void:
	for i in queue.size():
		var v: Dictionary = queue[i]
		if not v.get("many", false) and not v.get("tutorial", false):
			queue.remove_at(i)
			ui.toast("Someone tried the door, found the shop shut and went away.")
			break
	if queue.is_empty():
		_trading_done()
	else:
		_schedule_next()

## Starts the countdown to the next caller, as quick as the shop's equipment and waiting work allow.
func _schedule_next() -> void:
	_balance_queue()
	visits.tier = _pace_tier()
	visits.schedule(true)
	_hurry_first_buyer()

## Keep the normal buyer pool and prices. Protect the lesson, then shorten just the first wait.
func _hurry_first_buyer() -> void:
	if day != 1 or day_log["sold"] != 0 or visits.hours != "open" or visits.next_in <= 0.0:
		return
	if not queue.is_empty() and queue[0]["type"] == "buyer" and not stock.is_empty():
		visits.next_in = minf(visits.next_in, 5.0 * visits.scale)

## Who is called next follows what the shop holds and has: with things on the shelves a buyer comes (all the sooner if the till is
## low); with bare shelves and money in hand, a seller. The day's queue is moved or topped up (a few extra callers at most, and none
## late in the afternoon), never taken from a story caller or a rent-day buyer.
const MAX_DEMAND_CALLS := 4
var _demand_calls := 0

func _sellable_count() -> int:
	var n := 0
	for st: Dictionary in stock:
		for b: String in People.BUYERS:
			if _looks_at(b, st["item"]):
				n += 1
				break
	return n

## Nobody calls twice running: if the next in the queue is the one who has just left, someone else comes first (a story caller, the
## tutorial's, and a rent-day buyer keep their place).
func _no_repeat_caller() -> void:
	if queue.size() < 2 or _last_caller == "":
		return
	var plain := func(v: Dictionary) -> bool: return not (v.has("story") or v.has("enc") or v.get("tutorial", false) or v.get("epilogue", false) or v.get("many", false) or v["type"] == "story")
	if String(queue[0]["id"]) != _last_caller or not plain.call(queue[0]):
		return
	for k in range(1, queue.size()):
		if String(queue[k]["id"]) != _last_caller and plain.call(queue[k]):
			queue.insert(0, queue.pop_at(k))
			return

## Someone from the pool who collects something on the shelves: not `not_id` nor the last caller, nor already waiting in the queue if
## anyone else will do. "" if no one else wants anything.
func _buyer_who_wants(not_id: String, last: String) -> String:
	var waiting: Array = queue.filter(func(v: Dictionary) -> bool: return v["type"] == "buyer").map(func(v: Dictionary) -> String: return String(v["id"]))
	var best := ""
	for id: String in People.BUYER_POOL:
		if id == not_id or id == last or not _wants_any(id):
			continue
		if not id in waiting:
			return id
		if best == "":
			best = id
	return best

var _called_today: Array = []
var _last_caller := ""                     ## who came to the door before the one now here

func _balance_queue() -> void:
	if visits.hours != "open" or (not queue.is_empty() and queue[0].get("tutorial", false)):
		return
	var sellable := _sellable_count()
	var kept := stock.size()
	var last := String(visitor.get("type", ""))
	var want := "seller"
	var relief := _relief_buyers > 0 and sellable > 0
	if relief:
		want = "buyer"
	elif sellable > 0 and (money < 150 or kept >= 3 or last == "seller"):
		want = "buyer"
	elif kept < 3 and money >= 80:
		want = "seller"
	elif sellable > 0:
		want = "buyer"
	var at := -1
	for i in queue.size():
		var v: Dictionary = queue[i]
		if v["type"] == want and not v.get("many", false) and not v.has("story") and not v.get("epilogue", false) and not v.get("tutorial", false):
			at = i
			break
	if relief and (at >= 0 or _demand_calls < MAX_DEMAND_CALLS):
		_relief_buyers -= 1
	if at > 0:
		queue.insert(0, queue.pop_at(at))
	elif at < 0 and _demand_calls < MAX_DEMAND_CALLS and game_hour < 17.0 and not (want == "seller" and money < 40) \
			and not queue.any(func(q: Dictionary) -> bool: return q["type"] == "story" or q.has("enc") or q.has("story")):
		var dice := RandomNumberGenerator.new()
		dice.seed = game_seed * 31 + day * 7 + _demand_calls
		_demand_calls += 1
		if want == "buyer":
			var who := _buyer_who_wants(String(visitor.get("id", "")), String(_last_caller))
			if who == "":
				who = "collector_b"
			queue.insert(0, {"type": "buyer", "id": who})
		else:
			var ids := ["trapper", "widow", "kid", "collector"].filter(func(i: String) -> bool:
				return i != String(visitor.get("id", "")) and not queue.any(func(q: Dictionary) -> bool: return q["id"] == i))
			if ids.is_empty():
				return
			var fresh: Array = ids.filter(func(i: String) -> bool: return not i in _called_today)      ## (someone who hasn't been in today, if anyone hasn't)
			if not fresh.is_empty():
				ids = fresh
			queue.insert(0, {"type": "seller", "id": ids[dice.randi() % ids.size()], "legit": dice.randf() < 0.6})
		day_total += 1

## The best kit delivered ("none" without one); the "idle" tier if there is nothing at the bench to use it on. A shop shut for a
## while keeps the longest gap, so stepping away doesn't use up the day's callers any faster than before.
func _pace_tier() -> String:
	if visits.hours == "paused":
		return "precision"
	var tier := "none"
	for k: Dictionary in Craft.KITS:
		if k["id"] in craft.delivered:
			tier = k["id"]
	if not _work_waiting():                                  ## (no kit on its way counts, and no tools with nothing to use them on)
		return String(Visits.PACE["idle"])
	return tier

## A job set aside, or anything on the shelf the tools can still do something to.
func _work_waiting() -> bool:
	if not suspended.is_empty() and suspended in stock:
		return true
	return stock.any(func(st: Dictionary) -> bool: return Restore.actionable(st["item"], tools_owned, craft))

## What the status buttons at the top show.
func _status() -> Dictionary:
	var playing := state in ["idle", "walking", "at_door", "talk", "inspect", "haggle", "sell", "robbery", "refused", "story"] and not ui.cinema
	var free := state == "idle" or state == "at_door"
	return {"show": playing, "hours": visits.hours, "can_change": free and not restoring, "bench_prompt": station() == Station.COUNTER and state in VIEW_STATES and _bench_open() and not free_look, "bench_ready": not tools_owned.is_empty(),
		"door": ceili(visits.wait_left / maxf(visits.scale, 0.001)) if state == "at_door" and not door_engaged else -1,
		"resume": String(suspended["item"]["name"]) if _can_resume() else ""}

## Opens the shop, shuts it for a while, or closes it for the day.
func set_hours(to: String) -> void:
	if not tutor.allows("hours"):
		return
	if not to in Visits.HOURS or to == visits.hours or not (state == "idle" or state == "at_door"):
		return
	if visits.hours == "closed":
		return                                            ## closed for the day stays closed: the day is finished instead
	if state == "at_door" and to != "open":
		_caller_gives_up("They read the sign you've turned, and go.")
	visits.hours = to
	match to:
		"open":
			if visits.next_in < 0.0 and state == "idle" and not queue.is_empty():
				_schedule_next()
			ui.toast("Open again.")
		"paused":
			ui.toast("Closed for a while. Whoever calls now will find the door shut.")
		"closed":
			queue.clear()
			visits.next_in = -1.0
			_night = true
			_show_sign()
			_closing_time("Closed for the day.")
	_show_sign()

## Ends the day when you choose: after closing for the day (or with nobody else coming).
func finish_day() -> void:
	if test_session:
		ui.toast("Testing session: the day does not end.")
		return
	if state != "idle" or visits.hours != "closed":
		return
	if restoring:
		suspend_restore()
	ui.hide_actions()
	_bench_shown = false
	_end_day()

func _show_sign() -> void:
	Shop.set_sign(shop.get("sign"), 1.0 if visits.hours == "open" else 0.0)

## Turns to the caller on the step: the job on the bench is set aside, the view goes to the monitor, the door's choices come up.
func answer_door() -> void:
	if state != "at_door" or door_engaged:
		return
	if restoring:
		suspend_restore()
	ui.close_supplies()                                  ## (a catalogue left open is put away when they are answered, not when they ring)
	door_engaged = true
	close_selection()                                    ## (the shelves, if they were being looked at, are put away before the door's choices come up)
	to_counter()                                         ## (at once: nothing of the bench's can come back while they are seen to)
	_bench_shown = false
	ui.hide_actions()
	talk_focus = false
	_aim_at(monitor_screen)                                ## turn to the monitor to see who it is
	var id: String = visitor["id"]
	var r: Dictionary = rep.get(id, {})
	var title := String(visitor["info"]["name"]) if int(r.get("visits", 0)) > 0 else "Someone at the door"
	if id == "sheriff":
		title = "Sheriff Reed"                           ## the badge says it
	var known := int(r.get("visits", 0)) > 0
	var who := String(visitor["info"]["name"]).get_slice(",", 0)
	ui.show_door(title, "*Bzzz.*" + ("  Look at that, %s is back." % who if known else ""), _memory(id))

## The caller on the step goes away unanswered.
func _caller_gives_up(why: String) -> void:
	if state != "at_door":
		return
	var engaged := door_engaged
	_porch_off()
	if engaged:
		leave_monitor()
		ui.hide_actions()
	ui.hide_speech()
	ui.toast(why)
	if visitor.get("tutorial", false) and tutorial >= 0 and visits.hours == "open":      ## the guided first caller tries again
		var again := {}
		for key: String in ["type", "id", "legit", "tutorial", "story", "hello"]:
			if visitor.has(key):
				again[key] = visitor[key]
		queue.push_front(again)
		tutorial = 0
		ui.hide_tip()
	if visitor["type"] != "robber":
		NpcMemory.end_visit(_rec(visitor["id"]), "turned_away", "", day)
	_walk_off()

func _porch_off() -> void:
	visits.answered()
	door_engaged = false
	feed.render_target_update_mode = SubViewport.UPDATE_DISABLED
	screen_mat.set_shader_parameter("on", 0.0)

## The caller leaves the step, back down the path and up the lane; then the encounter is over.
func _walk_off() -> void:
	state = "walking"
	var f := figure
	People.play(f, "walk")
	f.look_at(LANE + Vector3(0, 0, 0.001), Vector3.UP, true)
	var tw := create_tween()
	var lane_out := LANE + Vector3(0, 0, -0.8)              ## (the far side of the lane: the next caller may pass on the near side)
	tw.tween_interval(0.8)
	tw.tween_property(f, "position", lane_out, lane_out.distance_to(PORCH) / WALK_SPEED)
	tw.tween_callback(func() -> void: f.look_at(STREET + Vector3(0, 0, -0.799), Vector3.UP, true))
	tw.tween_callback(_leaving_lane.bind(f))                      ## off the step: the next caller may be on the way
	tw.tween_property(f, "position", STREET + Vector3(0, 0, -0.8), STREET.distance_to(LANE) / WALK_SPEED)
	tw.tween_callback(func() -> void:
		if is_instance_valid(f):
			f.queue_free())

# ---- jobs set aside ------------------------------------------------------------------------------------------------------------------

## Sets the job on the bench aside just as it stands (a lid left open stays open), to be taken up again.
func suspend_restore() -> void:
	if not restoring:
		return
	var st := restore_st
	var n: Node3D = st.get("node")
	stop_restore(true)
	suspended = st
	ui.toast("The %s is set aside on its shelf, just as it was." % String(st["item"]["name"]).to_lower())

func _can_resume() -> bool:
	return not suspended.is_empty() and suspended in stock and not restoring and _bench_open()

func resume_restore() -> void:
	if _can_resume():
		start_restore(suspended)

## True when looking across at the bench from the till, free to go to it.
func looking_at_bench() -> bool:
	return not at_bench and walk_t <= 0.0 and state in VIEW_STATES and _bench_open() \
		and (-cam.global_transform.basis.z).angle_to((BENCH_SPOT - SHOP_EYE).normalized()) < BENCH_SNAP

## Where you are: at the counter, on the way to the bench, at it, or on the way back. The button and the keys set it at once; the
## walk between is only the picture catching up.
func station() -> Station:
	if at_bench:
		return Station.BENCH if walk_t >= 1.0 else Station.TO_BENCH
	return Station.TO_COUNTER if walk_t > 0.0 else Station.COUNTER

## Walk over to the bench (the button, or E).
func to_bench() -> void:
	if not tutor.allows("bench"):
		return
	if station() != Station.COUNTER or not _bench_open():          ## one trip at a time
		return
	ui.hide_speech()
	monitor_view = false
	at_bench = true
	talk_focus = false
	bench_yaw = 0.0
	bench_pitch = 0.0

## Walk back to the till (Q), putting down whatever is in hand.
func to_counter() -> void:
	if at_bench and state != "at_door" and not tutor.allows("counter"):
		return
	ui.close_supplies()
	if restoring:
		stop_restore()
	if not at_bench:
		return
	at_bench = false
	_bench_shown = false
	if ui.actions_owner == "bench":
		ui.hide_actions()
	_aim_at(Vector3.ZERO)

## The point `t` (0..1) of the way along the walk, by distance.
func _walk_point(t: float) -> Vector3:
	var path: Array = Shop.STATION_PATH
	var total := 0.0
	for i in path.size() - 1:
		total += (path[i] as Vector3).distance_to(path[i + 1])
	var left := clampf(t, 0.0, 1.0) * total
	for i in path.size() - 1:
		var seg := (path[i] as Vector3).distance_to(path[i + 1])
		if left <= seg:
			return (path[i] as Vector3).lerp(path[i + 1], left / seg)
		left -= seg
	return path[-1]

## May your eye take you to the workstation? Not once a caller is on the way in or at the counter.
func _bench_open() -> bool:
	if state == "walking":
		return figure == null or not is_instance_valid(figure) or figure.global_position.z <= -3.9
	return bench_free()

## True while nobody needs you and the bench may be used.
func bench_free() -> bool:
	return state == "idle" or (state == "at_door" and not door_engaged)

# ---- the restoration bench: something to do between customers ---------------------------------------------------------------------
## The workstation on the right, behind the barrier (scripts/shop.gd places it). Look toward it while nobody needs you and you can bring a piece down off the shelves and scrub the
## grime off it: hold the left mouse button and rub over the piece, and only the part under the brush comes clean (scripts/dirt.gd keeps
## the grime on the surface itself); drag beside it (or with no tool in hand, or the arrow keys / WASD) to turn it and reach every side. A genuine
## piece, cleaned, is worth more (RESTORE_GAIN, once); a copy, cleaned, gives itself away: its tell shows through. If someone rings, the
## piece goes back on its shelf, keeping exactly what was cleaned, through saving too.
const BENCH_SPOT := Shop.WORK_SPOT           ## the workstation's places are all in Shop
const TRAVEL_EASE := 7.0                     ## how fast the view turns while you walk
const WALK_TIME := 1.0                       ## seconds on foot between the till and the bench: a few unhurried steps
enum Station {COUNTER, TO_BENCH, BENCH, TO_COUNTER}
var at_bench := false                        ## you've gone (or are going) to the bench: E to go, Q to come back
var walk_t := 0.0                            ## 0 at the till, 1 at the bench
var bench_yaw := 0.0                         ## your look about while standing at the bench
var bench_pitch := 0.0
const BENCH_SNAP := 0.55                   ## look within this angle (radians) of the bench to be offered the walk to it
const RESTORE_GAIN := 1.12                 ## a cleaned genuine piece's value
const BRUSH := 0.108                        ## the brush's radius, as a fraction of the piece's size
const BRUSH_STEP := 6.0                    ## pixels between brush touches along a stroke
const BRUSH_STRENGTH := 0.19               ## grime off per touch at the brush's middle (a few passes clean a spot)
const CLEAN_ENOUGH := 0.03                 ## surface grime left when the last specks are wiped and the piece counts as clean
const TURN_RATE := 0.008                   ## radians the piece turns per pixel of dragging
const HOLD_LIFT := 0.08                    ## the piece is held this far above the bench spot, so turning it never meets the bench
const BENCH_LEAN := 0.2                    ## the bench view: how far in from where you stand,
const BENCH_FOV := 48.0                    ## its lens,
const BENCH_AIM := 0.07                    ## and the height above the spot it looks at
const BENCH_FILL := 0.34                   ## a piece's reach (its radius) as a share of the screen's height: clear of the panels
const BENCH_PITCH := 60.0                  ## working on a piece: the camera looks down on it at this angle (degrees below level),
const BENCH_WORK_AIM := 0.11               ## ...at this height above the spot (the mat's face, with the piece standing a little over it)
const BENCH_DIST := 0.85                   ## this far from it, on the side you stand
## Where the camera is while a piece is being worked on: where you stand at the bench (the -x side, tools to the right and the tray to the
## left), square in front of the mat's middle, above it, looking straight along +x and down at BENCH_PITCH degrees: no sideways offset
## and no roll, so the mat's edges run level across the screen.
func bench_work_eye() -> Vector3:
	var p := deg_to_rad(BENCH_PITCH)
	return BENCH_SPOT + Vector3(0, BENCH_WORK_AIM, 0) + Vector3(-cos(p), sin(p), 0) * BENCH_DIST

## How large to hold `n` on the bench so that however it is turned, lid open or chain hanging, it stays inside the open middle of
## the view, whatever its own size.
func bench_scale(n: Node3D) -> float:
	var half_view := BENCH_DIST * tan(deg_to_rad(BENCH_FOV) * 0.5)
	return clampf(half_view * 2.0 * BENCH_FILL / maxf(reach_of(n), 0.02), 0.55, 2.2)

## The radius of a piece about its middle, in its own units: every solid mesh of it (not the loupe's marks).
static func reach_of(n: Node3D) -> float:
	var box := AABB()
	var first := true
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		if m.mesh == null or m.has_meta("clue") or m.has_meta("marker") or not m.visible:
			continue
		var b := Models._rel(n, m) * m.get_aabb()
		box = b if first else box.merge(b)
		first = false
	return box.size.length() * 0.5 if not first else 0.17

## The piece on the bench rests on the mat, however it is turned: its lowest point (the watch's chain, which hangs and has its own floor,
## aside) sits just on the mat's face, as an object put down would, instead of floating in the air.
func _rest_on_mat(n: Node3D, delta: float) -> void:
	var low := INF
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		if m.mesh == null or m.has_meta("clue") or m.has_meta("marker") or not m.is_visible_in_tree():
			continue
		var p: Node = m.get_parent()
		var chain := false
		while p != null and p != n:
			if p is WatchChain:
				chain = true
				break
			p = p.get_parent()
		if chain:
			continue
		var b := m.get_aabb()
		var xf := m.global_transform
		for k in 8:
			low = minf(low, (xf * (b.position + b.size * Vector3(k & 1, (k >> 1) & 1, (k >> 2) & 1))).y)
	if low == INF:
		return
	var dy := (Shop.COUNTER_TOP + 0.008 - low) * clampf(delta * 9.0, 0.0, 1.0)
	if absf(dy) > 0.00005:
		var par := n.get_parent() as Node3D
		n.position += (par.global_transform.basis.inverse() * Vector3(0, dy, 0)) if par != null else Vector3(0, dy, 0)       ## (only its place moves: its turn and size are left exactly as they are)

## The piece's outline on screen (for checking that nothing is drawn over it).
func screen_rect_of(n: Node3D) -> Rect2:
	var r := Rect2()
	var first := true
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		if m.mesh == null or m.has_meta("clue") or m.has_meta("marker") or not m.is_visible_in_tree():
			continue
		var b := m.get_aabb()
		for i in 8:
			var p := cam.unproject_position(m.global_transform * b.get_endpoint(i))
			r = Rect2(p, Vector2.ZERO) if first else r.expand(p)
			first = false
	return r
var restoring := false
var _turning := false                      ## the left button is turning the piece (pressed beside it, or with no tool in hand)
var bench_q0 := Quaternion.IDENTITY        ## how the piece lay when it came to the bench (the Reset button)
var bench_q := Quaternion.IDENTITY         ## the piece's turn on the bench
var _bench_ready := false                  ## it has arrived on the bench (the turn applies from then on)
var _rubbed := false                       ## grime came off this frame: the progress and the texture catch up once a frame
var restore_st: Dictionary = {}            ## the shelf entry on the bench
var _scrubbing := false
var _bench_shown := false                  ## the bench's choices are on screen
var bench_tools: BenchTools                ## the six hand tools on their roll beside the bench (scripts/bench_tools.gd)
var tool_kind := "soft_brush"              ## the one you work with (it stays your choice between pieces)
var bench_mouse := Vector2(-1, -1)         ## where the mouse is over the view while a piece is on the bench (-1: the middle)
var _stroke_t := 0.0                       ## a little while after each stroke: the tool is "moving" (its sound, its specks)
var _wire_warned := false                  ## told once a piece that the wire brush would scar it
const BASE_TOOLS := ["soft_brush", "cloth", "screwdriver"]   ## what a week saved before the lessons had from the start
var craft := Craft.new()                   ## the bench's equipment and its orders (scripts/craft.gd)
var tools_owned: Array = []                ## the tools you can use: none until a kit arrives
var _tried := ""                           ## a tool used for the first time (its instructions go once you move on)
const TOOL_ROLL := Shop.WORK_TOOL_ROLL

## Grime on a piece: a dark, blotchy film, only where the item's dirt says (scripts/dirt.gd).
func _grime(node: Node3D, item: Dictionary) -> void:
	if item.has("grime"):
		for found in node.find_children("SecretMark*", "MeshInstance3D", true, false):
			(found as Node3D).visible = true
	Dirt.show(node, item)

## The bench's choices, while you look at it and nobody needs you.
func _bench_offer() -> void:
	## The bench only ever puts up (and takes down) its own buttons: never a caller's.
	if browsing != "" and (not at_bench or not _bench_open()):
		close_selection()                                 ## (someone needs you, or you walked off)
	var looking := station() == Station.BENCH
	var free := _bench_open() and not restoring and browsing == "" and not _fetching     ## ...and while a caller is still out in the lane
	if looking and free and not _bench_shown and ui.actions_owner in ["", "bench"]:
		_bench_shown = true
		var work: Array = []                          ## only what the equipment here can do something about
		var waiting := false
		for st: Dictionary in stock:
			var seen_as := _conditioned(st["item"])
			if Restore.actionable(seen_as, tools_owned, craft):
				work.append(st)
			elif Restore.unfinished(seen_as):
				waiting = true
		ui.show_bench_choices(not stock.is_empty() and not tools_owned.is_empty(), "" if tutor.active() else bench_message(work, waiting), not craft.orders.is_empty())    ## (no running note mid-lesson)
	elif _bench_shown and (not looking or not free):
		_bench_shown = false
		if ui.actions_owner == "bench":
			ui.hide_actions()

# ---- choosing a piece from the displays ----------------------------------------------------------------------------------------------
## "Select an antique": the view turns to the shelves or the case where your pieces stand; point at one and click it. Its door opens, it
## comes out, the view returns to the bench and the work begins. No walking.
const AREAS := ["left", "front", "case"]
const AREA_LABELS := {"left": "Left shelf", "front": "Right shelf", "case": "Vitrine"}
var browsing := ""                         ## the display being looked at ("" not choosing)
var browse_over := {}                      ## the stock entry under the pointer
var _fetching := false                     ## a piece is on its way out

static func area_of(slot: Vector3) -> String:
	return "front" if slot.z < -3.0 else ("left" if slot.x < -2.0 else "case")

## The displays that have something of yours in them.
func browse_areas() -> Array:
	return AREAS.filter(func(a: String) -> bool: return stock.any(func(st: Dictionary) -> bool: return area_of(st["slot"]) == a))

## [eye, point looked at] for a display.
func _browse_view(area: String) -> Array:
	match area:
		"left":
			return [Vector3(-Shop.SHELF_X + 2.45, 1.22, -2.1), Vector3(-Shop.SHELF_X, 1.13, -2.1)]
		"front":
			return [Shop.SHELF_FRONT + Vector3(0, 1.17, 2.4), Shop.SHELF_FRONT + Vector3(0, 1.04, 0)]
	## the case under the counter: crouched to its shelf, centred on what is in it, back far enough to see all of that
	var lo := Vector3(INF, INF, INF)
	var hi := -lo
	for st: Dictionary in stock:
		if area_of(st["slot"]) == "case":
			lo = lo.min(st["slot"])
			hi = hi.max(st["slot"])
	if lo.x == INF:
		lo = Vector3(0, Shop.CAB_FLOOR, -0.55)
		hi = lo
	var at := (lo + hi) * 0.5 + Vector3(0, 0.1, 0)
	var spread := hi.x - lo.x
	if spread < 0.5 and absf(at.x) > 0.9:                      ## a corner bay: from the middle of the counter, looking straight along at it (no wall between)
		return [Vector3(at.x - signf(at.x) * 0.95, at.y + 0.12, at.z), at]
	if spread < 0.5:                                          ## one bay: down close, looking straight in
		return [Vector3(at.x * (0.35 if absf(at.x) > 0.8 else 0.9), at.y + 0.19, minf(at.z + 0.92, 0.82)), at]
	return [Vector3(at.x * (0.15 if absf(at.x) > 0.8 else 0.8), at.y + 0.22, minf(at.z + clampf(spread * 0.65 + 0.76, 1.05, 1.9), 0.82)), at]

var _case_light: OmniLight3D               ## a hand lamp's worth of light while you crouch at the case

var _browse_mouse := Vector2.ZERO          ## where the pointer is over the displays

func open_selection() -> void:
	if restoring or _fetching or not at_bench or stock.is_empty() or not tutor.allows("select"):
		return
	var areas := browse_areas()
	browsing = areas[0]
	for a: String in areas:                   ## begin where there is something to do
		if stock.any(func(st: Dictionary) -> bool: return area_of(st["slot"]) == a and restore_state(st) == ""):
			browsing = a
			break
	browse_over = {}
	_browse_mouse = get_viewport().get_mouse_position()
	_bench_shown = false
	ui.show_selection()

func select_display(area: String) -> void:
	if browsing == "" or _fetching or browsing == area or not area in browse_areas():
		return
	browsing = area
	browse_over = {}
	ui.show_selection()

func turn_selection(by: int) -> void:
	var areas := browse_areas()
	if browsing != "" and not areas.is_empty():
		select_display(areas[posmod(areas.find(browsing) + by, areas.size())])

func close_selection() -> void:
	if browsing == "":
		return
	browsing = ""
	browse_over = {}
	_bench_shown = false
	if ui.actions_owner in ["select", "bench", ""]:         ## (only its own buttons: a caller's choices are never taken down by the shelves closing)
		ui.hide_actions()

## "" if the bench can do something for the piece now, else what to say about it (the owner's words).
func restore_state(st: Dictionary) -> String:
	var seen_as := _conditioned(st["item"])
	if Restore.actionable(seen_as, tools_owned, craft):
		return ""
	if not Restore.unfinished(seen_as):
		return "Fully restored."
	## (say what is left and what it wants, so a half-done piece doesn't read as locked)
	if not "rust_brush" in tools_owned and "corrosion" in Condition.layers(seen_as) and Condition.amount(seen_as, "corrosion") > Restore.CLEAN_ENOUGH:
		return "The rest is rust: it needs a rust brush, which you don't have yet."
	return "Nothing more to restore with your current equipment."

## The piece of yours under screen point `at` in the display being looked at, or {}.
func piece_at(at: Vector2) -> Dictionary:
	var from := cam.project_ray_origin(at)
	var q := PhysicsRayQueryParameters3D.create(from, from + cam.project_ray_normal(at) * 6.0)
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	if not hit.is_empty():
		for st: Dictionary in stock:
			if area_of(st["slot"]) == browsing and st["node"] != null and st["node"].is_ancestor_of(hit["collider"]):
				return st
	var best := {}
	var near := 60.0                          ## (a small piece is easier to point at than to hit)
	for st: Dictionary in stock:
		if area_of(st["slot"]) != browsing or st["node"] == null:
			continue
		var piece: Node3D = st["node"]
		var p := piece.to_global(Models.turn_center(piece))
		if not cam.is_position_behind(p) and cam.unproject_position(p).distance_to(at) < near:
			near = cam.unproject_position(p).distance_to(at)
			best = st
	return best

## Which way a piece comes out of its display.
func _out_of(slot: Vector3) -> Vector3:
	return {"left": Vector3(0.45, 0.05, 0), "front": Vector3(0, 0.05, 0.45), "case": Vector3(0, 0.42, 0)}[area_of(slot)]

func _doors(slot: Vector3, from: float, to: float, secs: float, tw: Tween) -> void:
	var unit: String = {"left": "L", "front": "R"}.get(area_of(slot), "")
	if unit == "":
		return
	tw.tween_method(func(v: float) -> void: Shop.set_doors(shop["node"], unit, v), from, to, secs).set_trans(Tween.TRANS_SINE)
	if to > from:
		Sound.play("door_open", -16.0, 1.5)

## Takes `st` out of its display and sets to work on it.
func fetch_piece(st: Dictionary) -> void:
	if _fetching or restoring or not st in stock or restore_state(st) != "" or not tutor.allows("fetch"):
		return
	_settle_return()
	_fetching = true
	browse_over = {}
	ui.hide_actions()
	var n: Node3D = st["node"]
	var slot: Vector3 = st["slot"]
	var tw := create_tween()
	_doors(slot, 0.0, 1.0, 0.3, tw)
	tw.tween_property(n, "global_position", n.global_position + _out_of(slot), 0.35).set_trans(Tween.TRANS_SINE)
	tw.tween_callback(func() -> void:
		_fetching = false
		browsing = ""
		if at_bench and st in stock and not restoring:
			start_restore(st))
	_doors(slot, 1.0, 0.0, 0.3, tw)

## A copy of a shelf piece with its condition worked out (as the bench would), without touching the piece itself.
func _conditioned(it: Dictionary) -> Dictionary:
	if it.has("as_found"):
		return it
	var c := it.duplicate(true)
	Condition.ensure(c)
	return c

## The piece's repair steps answer to the bench only while the next one can be done with what has been delivered.
func _lock_works() -> void:
	var mech := Mechanism.of(restore_st.get("node"))
	if mech == null:
		return
	var it: Dictionary = restore_st["item"]
	var nxt := Mechanism.next_step(it)
	mech.locked = not nxt.is_empty() and String(nxt["kind"]) != "clean" and Restore.step(it, tools_owned, craft).is_empty()

## Brings a piece from its shelf to the bench.
const TO_BENCH_SECS := 1.5                ## the carry from the shelf to the mat, slow enough to follow

func start_restore(st: Dictionary) -> void:
	if restoring or not st in stock:
		return
	if tools_owned.is_empty():
		ui.toast("The bench has no tools yet. Order supplies from the catalogue.")
		return
	if st == suspended:
		suspended = {}
		visits.resumed()                                  ## some peace to work in
	_settle_return()
	restoring = true
	at_bench = true
	talk_focus = false
	restore_st = st
	_turning = false
	_scrubbing = false
	_right_from = Vector2.INF
	tool_down = true                                     ## nothing in your hand until you pick it up off the bench
	ui.hide_actions()
	var n: Node3D = st["node"]
	Condition.ensure(st["item"])
	Dirt.show(n, st["item"])                             ## the item says how grimy (tarnished, rusty) it is, and where
	_wire_warned = false
	_cloth_warned = false
	_finishing = false
	_session = {"before": value_range(st["item"]), "changed": false, "settle": 0.0, "layers": _layers_left(st["item"])}
	bench_q = n.quaternion
	bench_q0 = bench_q
	_bench_ready = false
	var tw := create_tween()
	var held_y := minf(BENCH_SPOT.y + HOLD_LIFT, Shop.COUNTER_TOP + 0.03 + reach_of(n) * bench_scale(n) * 1.0)    ## just clear of the mat: it sits on it, the lamp's pool on it
	FrontierBench.bench_size = bench_scale(n)
	var target_scale := Vector3.ONE * FrontierBench.bench_size
	var target_center := Vector3(BENCH_SPOT.x, held_y, BENCH_SPOT.z)
	var origin := target_center - Basis(n.global_basis.get_rotation_quaternion()).scaled(target_scale) * Models.turn_center(n)
	tw.tween_property(n, "global_position", origin, TO_BENCH_SECS).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.parallel().tween_property(n, "scale", target_scale, TO_BENCH_SECS).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_callback(func() -> void:
		if restoring and restore_st == st:
			_bench_ready = true)
	bench_tools.metal_finish = "tarnish" in Condition.layers(st["item"]) or "corrosion" in Condition.layers(st["item"])
	bench_tools.item_body = n.get_node_or_null("Hit") as CollisionObject3D
	_bench_tool_reach = reach_of(n) * FrontierBench.bench_size
	Models.set_floor(n, Shop.COUNTER_TOP + 0.03)
	if not tool_kind in tools_owned:
		tool_kind = String(tools_owned[0])
	ui.show_restore_actions()
	ui.show_appraisal(Condition.appraisal(st["item"]))
	var mech := Mechanism.of(n)
	if mech != null:
		_lock_works()
		mech.on_bench = true
		mech.wallet = _pay_materials
		if not mech.step_done.is_connected(_repair_step):
			mech.step_done.connect(_repair_step)
		_windup_bench(n, st["item"])
	_show_repair()
	ui.show_guide(Touch.words(bench_guide()))                             ## what to do next, and how to turn the piece: up while it's here
	if FrontierItems.has_kind(String(st["item"].get("kind", ""))) and not ((st["item"].get("repair", {}) as Dictionary).get("done", []) as Array).is_empty() \
			and not Mechanism.fixed(st["item"]):
		ui.toast(FrontierText.message("resuming"))

## Takes up another of the bench's tools (keys 1-6, or the tool buttons).
func select_tool(kind: String) -> void:
	if not BenchTools.INFO.has(kind) or _finishing:
		return
	if not kind in tools_owned:
		ui.toast("No %s on the bench: it comes in the %s." % [String(BenchTools.INFO[kind]["name"]).to_lower(), Craft.kit_for(kind)["name"]])
		return
	_note_tried()
	tool_kind = kind
	tool_down = false
	if restoring:
		bench_tools.pick(kind)
		_show_repair()
		if not kind in craft.seen and not (tutor.active() and tutor.tag == "bench"):
			ui.show_tool_card(kind)                          ## the first time in hand: what it is for and how to use it
		else:
			ui.hide_tool_card()

## Puts the piece back on its shelf (progress kept).
func stop_restore(keep_open: bool = false) -> void:
	if not restoring:
		return
	if ui._secret != null and is_instance_valid(ui._secret):    ## (its ring belongs to the piece on the bench)
		ui._secret.queue_free()
	_note_tried()
	set_seek(false)
	_finishing = false
	_session = {}
	ui.hide_result()
	if tutor.active() and tutor.tag != "tour" and tutor.tag != "bench":
		tutor.drop()                                     ## a lesson broken off comes again
	restoring = false
	_scrubbing = false
	_turning = false
	_bench_ready = false
	ui.bench_progress = -1.0
	ui.repair_progress = -1.0
	ui.hide_actions()
	ui.hide_tools()
	ui.hide_appraisal()
	ui.hide_repair()
	ui.hide_guide()
	var mech0 := Mechanism.of(restore_st.get("node"))
	if mech0 != null:
		mech0.leave_bench(keep_open)
	bench_tools.put_down()                               ## the tool goes back on its roll (a caller at the door, or you're done)
	_bench_shown = false
	var st := restore_st
	restore_st = {}
	var n: Node3D = st["node"]
	_keep_dirt(st)
	if n != null and is_instance_valid(n):
		var tw := create_tween()
		_returning = tw
		var home := _seat(n, st["slot"])
		var at_door := Transform3D(home.basis, home.origin + _out_of(st["slot"]))
		_doors(st["slot"], 0.0, 1.0, 0.25, tw)
		tw.tween_property(n, "global_transform", at_door, 0.45).set_trans(Tween.TRANS_SINE)
		tw.tween_property(n, "global_transform", home, 0.25).set_trans(Tween.TRANS_SINE)
		_doors(st["slot"], 1.0, 0.0, 0.25, tw)

var _session := {}                         ## this sitting at the piece: what it was worth before, and whether anything was done
var _finishing := false                    ## the finished piece is being shown
var _stocking: Tween                       ## the last bought piece's way into its shelf
var _returning: Tween                      ## the last piece's way back to its display

## A piece still on its way back arrives at once (before anything else takes hold of it or its doors).
func _settle_return() -> void:
	if _stocking != null and _stocking.is_valid() and _stocking.is_running():
		_stocking.custom_step(5.0)                           ## (and one still going into its shelf, doors and all)
	_stocking = null
	if _returning != null and _returning.is_valid() and _returning.is_running():
		_returning.custom_step(5.0)
	_returning = null

## What the piece is worth to you now, as the appraisal says it (from what you've found; a known copy gains nothing).
func value_range(it: Dictionary) -> Vector2i:
	var est := Items.estimate(it)
	var g := 1.0 if Items.known_fake(it) else Condition.gain(it, true)
	return Vector2i(roundi(est.x * g), roundi(est.y * g))

func _layers_left(it: Dictionary) -> Array:
	return Condition.layers(it).filter(func(l: String) -> bool: return Condition.amount(it, l) > CLEAN_ENOUGH)

## While a piece is worked: a word as a surface comes clean, and once nothing more can be done here, the finish.
func _check_finished(delta: float) -> void:
	if not restoring or _finishing or not _bench_ready or _session.is_empty():
		return
	var it: Dictionary = restore_st["item"]
	var left := _layers_left(it)
	if left.size() < (_session["layers"] as Array).size():
		var gone: Array = (_session["layers"] as Array).filter(func(l: String) -> bool: return not l in left)
		_session["layers"] = left
		_session["changed"] = true
		ui.think("That brought the old shine back." if "tarnish" in gone else "Much better. Look at that finish.", 3.0)
	if not _session["changed"] or Restore.actionable(it, tools_owned, craft):
		_session["settle"] = 0.0
		return
	_session["settle"] = float(_session["settle"]) + delta
	if float(_session["settle"]) >= 0.7:                    ## (the last movement finished)
		_finish_session()

func _finish_session() -> void:
	set_seek(false)
	_finishing = true
	var first_piece := tutorial < 0 and ("bench" not in lessons or (tutor.active() and tutor.tag == "bench"))     ## the lesson's own piece: after it you run the shop alone
	ui.hide_guide()                                       ## (no more instructions over a finished piece)
	ui.hide_repair()
	var st := restore_st
	var it: Dictionary = st["item"]
	put_tool_down()
	_scrubbing = false
	bench_q = showcase_q(st["node"])                      ## turned to show its best side, to be admired
	var before: Vector2i = _session["before"]
	var after := value_range(it)
	var gain := roundi((after.x + after.y) * 0.5 - (before.x + before.y) * 0.5)
	var pristine := not Restore.unfinished(it)
	var said := "Pristine! Couldn't ask for better." if pristine else "Much better. Look at that finish."
	if gain <= 0 and not pristine:
		said = "Looks better, at least."
	ui.think(said, 3.4)
	ui.show_result(pristine, before, after, gain, int(_session.get("parts", 0)))
	Sound.play("clink", -6.0)
	Sound.play("clue", -9.0)
	get_tree().create_timer(3.4, false).timeout.connect(func() -> void:
		if restoring and restore_st == st and _finishing:
			stop_restore()
			if first_piece:
				_hurry_first_buyer()
				to_counter()
				get_tree().create_timer(1.6, false).timeout.connect(func() -> void:
					if state == "idle" and day == 1 and not stock.is_empty():
						ui.think("When a buyer calls, compare their offer with your costs.", 3.0)))

## How a finished piece is shown to the camera looking down at it: the face that matters tipped up toward it. That is its front, or, if it
## is longer front to back than across (a gun, a car), its side (turned a quarter so its length runs across the view); a flat piece is left
## lying. Always a touch off square, so it reads as a solid thing.
func showcase_q(n: Node3D) -> Quaternion:
	var ylo := INF
	var yhi := -INF
	var lo := Vector2(INF, INF)                          ## its extent toward you (x) and across the view (z), as it lay when it came
	var hi := Vector2(-INF, -INF)
	var inv := n.global_transform.affine_inverse()
	var basis := Basis(bench_q0)
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		if m.mesh == null or m.has_meta("clue") or m.has_meta("marker"):
			continue
		var b := m.get_aabb()
		for i in 8:
			var pt: Vector3 = basis * (inv * (m.global_transform * b.get_endpoint(i)))
			ylo = minf(ylo, pt.y)
			yhi = maxf(yhi, pt.y)
			lo = Vector2(minf(lo.x, pt.x), minf(lo.y, pt.z))
			hi = Vector2(maxf(hi.x, pt.x), maxf(hi.y, pt.z))
	var ext := hi - lo
	var side := ext.x > ext.y * 1.25                      ## deeper than wide: show it from the side
	var turned := Quaternion(Vector3.UP, (PI * 0.5 if side else 0.0) + 0.14) * bench_q0
	var lying := (bench_q0 * Vector3.UP).angle_to(Vector3.UP) > 0.6 or yhi - ylo < 0.1     ## a flat piece (a badge, a revolver) already shows its face to a camera above
	if lying:
		return turned
	if not side and restore_st.get("node") == n:
		return Quaternion(Vector3.UP, 0.14) * _facing(Vector3.BACK)          ## an upright one turns its own front square to the eye, a touch off true
	return Quaternion(Vector3.BACK, -deg_to_rad(BENCH_PITCH)) * turned    ## (a long one shows its side)

## True if the piece in hand could be repaired with what you own (the repair bar is only worth showing then).
func can_repair() -> bool:
	return tools_owned.any(func(t: String) -> bool: return t in ["screwdriver", "tweezers", "oiler"])

## Writes what the bench has done to the piece's grime back into its item (so the shelves, the save and the bench list agree).
func _keep_dirt(st: Dictionary) -> void:
	var n: Node3D = st.get("node")
	if n != null and is_instance_valid(n) and n.has_meta("dirt"):
		for d: Dirt in Dirt.all(n, st["item"]):
			d.store(st["item"])
		Condition.revalue(st["item"])

## Scrubbing: the mouse moved `motion` to `at` with the button held. The brush touches the piece every few pixels along the stroke, where a
## ray from the eye meets its surface; only the grime there comes off. Returns the grime taken (summed over cells).
var _cloth_warned := false
func _scrub(motion: Vector2, at: Vector2) -> float:
	if not restoring or not _bench_ready or not bench_tools.in_hand():
		return 0.0
	if motion.length() > 0.5:
		_stroke_t = 0.12
	var info: Dictionary = BenchTools.INFO[bench_tools.held]
	var removes: Dictionary = info["removes"]
	if removes.is_empty():                               ## the screwdriver, the tweezers and the oiler touch, but clean nothing
		return 0.0
	var it: Dictionary = restore_st["item"]
	var layers := Condition.layers(it)
	if info.has("needs") and not String(info["needs"]) in layers:
		if not _wire_warned:                             ## the wire would scar a piece with no rust on it: it isn't used
			_wire_warned = true
			ui.toast("Not the wire brush on the %s: it has no rust, and the wire would scar it." % String(it["name"]).to_lower())
		return 0.0
	var n: Node3D = restore_st["node"]
	var dirt := Dirt.of(n, it)
	var steps := maxi(1, ceili(motion.length() / BRUSH_STEP))
	var radius := dirt.box.get_longest_axis_size() * BRUSH * float(info["reach"])
	var took := 0.0
	for k in steps:
		var sp := at - motion * (1.0 - float(k + 1) / float(steps))
		var touch := _bench_ray(sp)
		if touch.is_empty():
			continue
		for layer: String in layers:
			var kl := float(removes.get(layer, 0.0))
			if layer == "dirt" and bench_tools.held == "cloth" and Restore.dirt_share(it) > Restore.HAZE:
				if not _cloth_warned:                    ## the cloth only finishes what the brush leaves: caked dirt smears under it
					_cloth_warned = true
					ui.toast("Too much grime for the cloth: brush the loose dirt off first. The cloth finishes what is left.")
				continue
			if kl > 0.0:
				took += Dirt.of(n, it, layer).rub(touch[0], touch[1], radius, BRUSH_STRENGTH * kl, _brush_floor(it, Dirt.of(n, it, layer)) if (layer == "dirt" and bench_tools.held == "soft_brush") else 0.0)    ## (the soft brush takes half: the cloth is what finishes it)
	if took > 0.0:
		_rubbed = true
		_finish_specks(n, it, layers, removes)
	return took

const SPECKS := 0.05                                     ## what is left of a layer when the last specks in the details are not worth chasing: it comes clean by itself
func _finish_specks(n: Node3D, it: Dictionary, layers: Array, removes: Dictionary) -> void:
	for layer: String in layers:
		var left := Condition.amount(it, layer)
		if left > 0.0 and left <= SPECKS and float(removes.get(layer, 0.0)) > 0.0:
			var d := Dirt.of(n, it, layer)
			d.set_all(0.0)
			it[Condition.KEYS[layer][0]] = 0.0

## Where the eye's ray through screen point `sp` meets the piece on the bench: [point, normal] in the piece's own space, or [].
func _bench_ray(sp: Vector2) -> Array:
	var n: Node3D = restore_st["node"]
	var from := cam.project_ray_origin(sp)
	var dir := cam.project_ray_normal(sp)
	var hit := _bench_surface(from, dir)
	return Dirt.of(n, restore_st["item"]).hit_at(hit, dir)

func _bench_surface(from: Vector3, dir: Vector3) -> Dictionary:
	var body := bench_tools.item_body
	if not is_instance_valid(body):
		return {}
	# Bench rotation and mat placement happen this frame. Flush the
	# collider transform before aiming or a ray can hit its previous pose.
	body.force_update_transform()
	var ray := PhysicsRayQueryParameters3D.create(from, from + dir * 3.0)
	ray.hit_back_faces = true
	var hit := get_world_3d().direct_space_state.intersect_ray(ray)
	return hit if hit.get("collider") == body else {}

var _bench_tool_reach := 0.17

## What the tool in hand is aimed at this frame (see BenchTools.update): the eye's ray through the mouse, and where it meets the piece.
func _tool_aim() -> Dictionary:
	if not restoring:
		return {}
	var n: Node3D = restore_st["node"]
	if n == null or not is_instance_valid(n):
		return {}
	var sp := bench_mouse if bench_mouse.x >= 0.0 else get_viewport().get_visible_rect().size * 0.5
	var from := cam.project_ray_origin(sp)
	var dir := cam.project_ray_normal(sp)
	var xf := cam.global_transform
	var aim := {"origin": from, "dir": dir, "hand_dir": (xf.basis.x * 0.75 + Vector3(xf.basis.z.x, 0.0, xf.basis.z.z).normalized() * 0.5 + Vector3.UP * 0.55).normalized(), "right": xf.basis.x,
		"far": maxf(0.05, from.distance_to(n.to_global(Models.turn_center(n))) - _bench_tool_reach), "press": _scrubbing and _bench_ready, "moving": _stroke_t > 0.0, "hit": false}
	var hit := _bench_surface(from, dir)
	if not hit.is_empty():
		var nrm: Vector3 = hit["normal"]
		aim["hit"] = true
		aim["pos"] = hit["position"]
		aim["normal"] = -nrm if nrm.dot(dir) > 0.0 else nrm
	return aim

## Turns the piece on the bench: `drag` in pixels, around the view's own axes (dragging, or the keys).
func _turn_bench(drag: Vector2) -> void:
	var b := cam.global_transform.basis
	bench_q = (Quaternion(b.y, drag.x * TURN_RATE) * Quaternion(b.x, drag.y * TURN_RATE) * bench_q).normalized()

## Turns the piece a step (the guide's buttons, and F and R): "left", "right", "up", "down", "flip", "reset".
func bench_turn(how: String) -> void:
	if not restoring:
		return
	var step := PI * 0.25 / TURN_RATE
	match how:
		"left":
			_turn_bench(Vector2(-step, 0))
		"right":
			_turn_bench(Vector2(step, 0))
		"up":
			_turn_bench(Vector2(0, -step))
		"down":
			_turn_bench(Vector2(0, step))
		"flip":
			_turn_bench(Vector2(0, PI / TURN_RATE))
		"reset":
			bench_q = bench_q0

## "Show me": turns toward the eye the side where the next thing is to be done: the repair step's place, or else the grimiest side.
func bench_show() -> void:
	if not restoring:
		return
	var n: Node3D = restore_st["node"]
	var it: Dictionary = restore_st["item"]
	var mech := Mechanism.of(n)
	var side := Vector3.ZERO
	var s := Mechanism.next_step(it) if mech != null else {}
	match String(s.get("kind", "")):
		"tool", "brush":
			var at: Array = mech.step_targets()
			if not at.is_empty():
				side = mech.view_of(at[0])
		"test":
			side = Vector3.UP
		"button":
			pass
		_:
			var job := _cleaning_job(it)
			if not job.is_empty():
				var meshes: Array = s.get("meshes", [])
				side = Vector3.UP if not meshes.is_empty() else Dirt.of(n, it, job[0]).worst_side()
	if side != Vector3.ZERO:
		bench_q = _facing(side)

## The turn that brings the piece's own side `side` to the eye, the piece kept the right way up (a top or bottom side has no "up" to
## keep: the shortest turn).
func _facing(side: Vector3) -> Quaternion:
	var n: Node3D = restore_st["node"]
	var to_eye := (cam.global_position - n.global_position).normalized()
	side = side.normalized()
	if absf(side.y) > 0.9:
		return Quaternion(side, to_eye)
	var own := Basis.looking_at(-side, Vector3.UP)           ## (its +z is `side`)
	var seen := Basis.looking_at(-to_eye, Vector3.UP)
	return (seen * own.transposed()).get_rotation_quaternion()

const LAYER_TOOL := {"corrosion": "rust_brush", "tarnish": "cloth", "dirt": "soft_brush"}
const ALL_BUT_DONE := 0.10                 ## with this little of a layer left, it finishes itself

## The layer to clean next with a tool that's here, [layer, tool]: rust first, then tarnish, then dirt. [] if there's none.
func _cleaning_job(it: Dictionary) -> Array:
	return Restore.cleaning(it, tools_owned)

static func _tool_name(kind: String) -> String:
	return String(BenchTools.INFO[kind]["name"]).to_lower()

## The bench's check list for the piece in hand: [what, 0 to do / 1 next / 2 done] for each cleaning to be done and each repair its tools allow.
func bench_checklist() -> Array:
	var out: Array = []
	if not restoring or restore_st.is_empty():
		return out
	var it: Dictionary = restore_st["item"]
	var names := {"dirt": "Brush off the dirt", "tarnish": "Polish off the tarnish",
		"corrosion": "Scrub off the verdigris" if Condition.info(String(it["kind"])).get("verdigris", false) else "Scrub off the rust"}
	var layers: Array = _session.get("layers", [])
	for l: String in layers:
		if LAYER_TOOL.has(l) and LAYER_TOOL[l] in tools_owned:
			out.append([names[l], 2 if Condition.amount(it, l) <= CLEAN_ENOUGH else 0])
	var can := Restore.doable(it, tools_owned, craft)
	var open := 0
	for s: Dictionary in Mechanism.steps_of(it):
		if String(s.get("kind", "")) == "clean":
			continue
		if Mechanism.done(it, String(s["id"])):
			out.append([String(s["text"]), 2])
		elif open < can:
			out.append([String(s["text"]), 0])
			open += 1
		else:
			break
	for r: Array in out:                                   ## the first thing not yet done is the next
		if int(r[1]) == 0:
			r[1] = 1
			break
	return out

## What to do now with the piece on the bench, in a sentence or two (the guide card).
func bench_guide() -> String:
	if not restoring:
		return ""
	return _bench_next()

func _bench_next() -> String:
	var it: Dictionary = restore_st["item"]
	var mech := Mechanism.of(restore_st["node"])
	var s := Mechanism.next_step(it) if mech != null else {}
	var kind := String(s.get("kind", ""))
	if kind != "" and Restore.step(it, tools_owned, craft).is_empty():     ## beyond the equipment: not offered
		s = {}
		kind = ""
	if kind == "button" and s["id"] == "lid":
		return "%s: right-click it." % s["text"]
	if kind == "button":
		return "%s: press \"%s\" on the repair card." % [s["text"], s["button"]]
	if kind == "test":
		return "Turn it with its face toward you, then leave it: the needle should settle on north."
	if kind == "tool" or kind == "brush":
		var tool := String(s["tool"])
		if tool == "" and int(s.get("cost", 0)) <= money:    ## by hand: nothing to pick up
			return "%s: put any tool down, then hold the left button on the glowing mark." % s["text"] if not tool_down else "%s: hold the left button on the glowing mark." % s["text"]
		if int(s.get("cost", 0)) > money:
			if FrontierItems.has_kind(String(it["kind"])):
				return FrontierText.message("cash")
			return "%s: it needs $%d of %s, more than is in the till." % [s["text"], int(s["cost"]), s["uses"]]
		if tool_down or tool_kind != tool:
			return "%s: pick up the %s." % [s["text"], _tool_name(tool)]
		var touch := "click each glowing mark" if Mechanism.MULTI.has(s["target"]) else "click the glowing mark"
		var how := "rub it over the glowing mark" if kind == "brush" else (touch if float(s["hold"]) <= 0.0 else "hold it on the glowing mark")
		return "%s: %s with the left button." % [s["text"], how]
	if s.has("meshes"):                                      ## a part to be cleared of its dirt (the compass's dial): the brush's work
		var part: float = Dirt.of(restore_st["node"], it, "dirt").region_grime(s["meshes"])
		return "%s: with the %s, hold the left button on it and rub. %d%% dirt left on it." % [s["text"],
			_tool_name("soft_brush"), ceili(part * 100.0)]
	var job := _cleaning_job(it)
	if job.is_empty():
		return "All done."
	var layer: String = job[0]
	var tool2: String = job[1]
	var what: String = {"dirt": "dirt", "tarnish": "tarnish", "corrosion": "verdigris" if Condition.info(String(it["kind"])).get("verdigris", false) else "rust"}[layer]
	var head := String(s.get("text", "Clean it"))
	var left := "%d%% %s left." % [ceili(Condition.amount(it, layer) * 100.0), what]
	if layer == "dirt" and tool2 == "cloth":
		left += " The brush leaves a haze: the cloth finishes it."
	if tool_down or tool_kind != tool2:
		return "%s: pick up the %s. %s" % [head, _tool_name(tool2), left]
	return "%s: with the %s, hold the left button on the piece and rub. %s\nHold the right button and drag to turn it. V shows where the dirt is; H turns that side to you." % [head, String(BenchTools.INFO[tool2]["name"]).to_lower(), left]

## True if a press at screen point `sp` is meant for the piece (on it, or very nearly): beside it, a drag turns it instead.
func _on_piece(sp: Vector2) -> bool:
	var space := get_world_3d().direct_space_state
	for k in 9:
		var p := sp if k == 0 else sp + Vector2.from_angle(TAU * float(k) / 8.0) * GRAB_MARGIN
		var from := cam.project_ray_origin(p)
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + cam.project_ray_normal(p) * 3.0))
		if not hit.is_empty() and hit.get("collider") == bench_tools.item_body:
			return true
	return false

const GRAB_MARGIN := 18.0                  ## pixels
const STILL := 24.0                        ## ...and how far the mouse may stray from where it was pressed and still be holding there
var _press_pos := Vector2.INF              ## where the button went down on the bench (INF: it's up)

## Each frame while a piece is on the bench: its turn, the grime's texture, the progress, and done once it's clean.
## The repair card (Mechanism's steps for this piece), up to date.
func _show_repair() -> void:
	if not restoring:
		return
	var it: Dictionary = restore_st["item"]
	_lock_works()
	var steps := Mechanism.steps_of(it)
	var done := steps.filter(func(s: Dictionary) -> bool: return Mechanism.done(it, s["id"])).size()
	var nxt := Mechanism.next_step(it)
	var can := Restore.doable(it, tools_owned, craft)
	var note := "" if steps.is_empty() or can == 0 else "Repair: %d of %d steps done" % [done, steps.size()]
	if int(nxt.get("cost", 0)) > 0 and not Restore.step(it, tools_owned, craft).is_empty():
		note += "   Next uses $%d of %s" % [int(nxt["cost"]), String(nxt["uses"])]
	var mech := Mechanism.of(restore_st["node"])
	var b: Array = mech.button() if mech != null else []
	if String(nxt.get("id", "")) == "lid":
		b = []                                             ## (the lid is worked by right-click on it: no button left over the cleaning)
	var stuck := false                                     ## (what your tools can't do isn't spoken of at the bench)
	ui.show_repair(note, String(b[0]) if not b.is_empty() else "", func() -> void:
		var m2 := Mechanism.of(restore_st.get("node"))
		if m2 != null:
			m2.press()
			_show_repair(), stuck)

## Pays for a repair step's materials (clock oil, a click spring). False if the till can't cover it.
func _pay_materials(cost: int, what: String) -> bool:
	if money < cost:
		ui.toast("Not enough in the till for %s ($%d)." % [what, cost])
		return false
	money -= cost
	ui.cash(-cost)
	day_log["spent"] += cost
	day_log["parts"] = int(day_log.get("parts", 0)) + cost
	var receipt: Dictionary = restore_st.get("record", {})
	if not receipt.is_empty():
		receipt["parts"] = int(receipt.get("parts", 0)) + cost
	if not _session.is_empty():
		_session["parts"] = int(_session.get("parts", 0)) + cost
	return true

## The bench's note while you stand at it, with nothing in your hands.
func bench_message(work: Array, waiting := false) -> String:
	if tools_owned.is_empty():
		if craft.orders.is_empty():
			return "Your restoration bench needs equipment. Order supplies from the catalogue to get started."
		var o: Dictionary = craft.orders[0]
		return "Your %s is on its way. Expected delivery: Day %d." % [Craft.kit(o["id"])["short"], o["arrives"]]
	if not work.is_empty():
		return ""
	return Restore.NONE if waiting else "Nothing on your shelves needs work."

## The mail-order catalogue, from the bench.
func open_catalogue(orders_only: bool = false) -> void:
	if not tutor.allows("catalogue"):
		return
	ui.show_supplies(orders_only)

## Orders a kit: paid for now, delivered at the start of a later day. False if it can't be (no money, no earlier kit, ordered already).
func order_kit(id: String) -> bool:
	if not tutor.allows("order"):
		return false
	if not craft.order(id, day, money):
		return false
	var k := Craft.kit(id)
	var price := int(k["price"])
	money -= price
	ui.cash(-price)
	day_log["spent"] += price
	day_log["equipment"] = int(day_log.get("equipment", 0)) + price
	Sound.play("till", -6.0)
	_bench_shown = false
	return true

## Keep purchase price and cash flow intact. Parts follow the piece through the existing save record.
func piece_cost(st: Dictionary) -> int:
	return int(st["paid"]) + int(st.get("record", {}).get("parts", 0))

func trade_notes() -> Array:
	var lines := []
	var best := 0
	var winner := ""
	for rec: Dictionary in purchases:
		if rec.get("sold_day", 0) != day or int(rec.get("sold_for", 0)) <= 0:
			continue
		var net := int(rec["sold_for"]) - int(rec["paid"]) - int(rec.get("parts", 0))
		lines.append("%s   $%d sale - $%d paid - $%d parts = $%d" % [rec["name"], rec["sold_for"], rec["paid"], rec.get("parts", 0), net])
		if net > best:
			best = net
			winner = rec["name"]
	if best > 0:
		lines.push_front("Best sale today: %s (+$%d)" % [winner, best])
	var highest := -1
	var top := ""
	for st: Dictionary in stock:
		var estimate := value_range(st["item"])
		if estimate.x + estimate.y > highest:
			highest = estimate.x + estimate.y
			top = "%s ($%d-$%d)" % [st["item"]["name"], estimate.x, estimate.y]
	if top != "":
		lines.push_front("Highest estimate on display: " + top)
	return lines

## After a sale: what it cost, what it fetched, and what the rent still asks.
func _sale_note(price: int, paid: int) -> void:
	var gain := price - paid
	var due := next_rent_day(day)
	var when := "tonight" if due == day else "on day %d" % due
	ui.toast("Cost $%d, sold for $%d: %s$%d.  In the till: $%d. Rent of $%d is due %s." % [paid, price, "profit +" if gain >= 0 else "loss -", absi(gain), money, rent_for(due), when])

## The word across the screen when a deal is struck. A purchase is judged by your own appraisal, never by what the piece really
## is, so it gives no copy away.
func _stamp_purchase(price: int) -> void:
	var est := Items.estimate(item)
	if price < int(est.x):
		ui.stamp("BARGAIN!", ShopUi.GAINED)
	elif price <= int(est.y):
		ui.stamp("FAIR DEAL", UiStyle.INK)
	else:
		ui.stamp("PRICEY...", ShopUi.LOST)

func _stamp_sale(price: int, paid: int) -> void:
	var gain := price - paid
	if gain <= 0:
		ui.stamp("SOLD AT A LOSS" if gain < 0 else "SOLD", ShopUi.LOST if gain < 0 else UiStyle.INK)
	else:
		ui.stamp("%s  +$%d" % ["GREAT SALE!" if price >= paid * 2 else "SOLD!", gain], ShopUi.GAINED)

## What paying `price` now leaves in the till, set against the next rent.
func rent_note(price: int) -> String:
	var due := next_rent_day(day)
	var when := "tonight" if due == day else "on day %d" % due
	return "This leaves $%d; rent of $%d is due %s." % [money - price, rent_for(due), when]

## Amos hands over Ned's tool roll with the first piece, so the first morning at the bench ends in a real repair.
func _neds_tool_roll() -> void:
	if "mechanical" in craft.delivered:
		return
	craft.delivered.append("mechanical")
	craft.orders = craft.orders.filter(func(o: Dictionary) -> bool: return o["id"] != "mechanical")
	_equip()
	visitor["parting"] = ["\"Oh, and take Ned's tool roll while I'm at it. It's no use to me.\""]   ## (said after his goodbye: _leave)

## Every kit delivered at once (tests and screenshot scripts).
func equip_all() -> void:
	for k: Dictionary in Craft.KITS:
		if not k["id"] in craft.delivered:
			craft.delivered.append(k["id"])
	craft.seen = BenchTools.KINDS.duplicate()
	_equip()

## The bench shows what has arrived: the tools on their roll, the board and the tray.
func _equip() -> void:
	for k: String in craft.tools():
		if not k in tools_owned:
			tools_owned.append(k)
	bench_tools.set_owned(tools_owned)
	Shop.show_equipment(shop["node"], craft.delivered)

## The start of a day: whatever is due arrives, in a parcel on the bench.
func _deliveries() -> void:
	var got := craft.arrivals(day)
	Shop.show_parcel(shop["node"], not got.is_empty())
	if got.is_empty():
		return
	_equip()
	var titles: Array = []
	var news: Array = []
	for id: String in got:
		var k := Craft.kit(id)
		titles.append("Your %s has arrived!" % k["name"])
		news.append("%s %s now available." % [k["unlocks"], "are" if " and " in String(k["unlocks"]) or String(k["unlocks"]).ends_with("s") else "is"])
		if id == "precision":
			_add_request("collector_b", {"kind": "pocket_watch", "bonus": 0.3, "days": 10})   ## word gets round to a collector
	ui.show_delivery("\n".join(titles), "\n".join(news))
	Sound.play("clink", -6.0)

## A tool used for the first time has been tried: no more instructions for it.
func _note_tried() -> void:
	if _tried != "" and not _tried in craft.seen:
		craft.seen.append(_tried)                            ## shown how, and used: not shown again (saved with the week)
	_tried = ""
	ui.hide_tool_card()

## "Skip" on a tool's card: counted as seen.
func skip_tool_card(kind: String) -> void:
	if not kind in craft.seen:
		craft.seen.append(kind)
	ui.hide_tool_card()

## A repair step done: say so, and the card and the appraisal catch up.
func _repair_step(id: String, text: String) -> void:
	for s: Dictionary in Mechanism.steps_of(restore_st.get("item", {})):
		if s.get("id", "") == id and s.has("tool"):
			_steps_by_tool[s["tool"]] = tool_steps_done(String(s["tool"])) + 1
	if not restoring:
		return
	var it: Dictionary = restore_st["item"]
	Condition.revalue(it)
	if not _session.is_empty():
		_session["changed"] = true
		if Restore.actionable(it, tools_owned, craft):
			if Mechanism.fixed(it):
				ui.think("There we go. Working as it should.", 2.6)
	if id == "new_spring":                                   ## it runs now: its sounds with it
		_windup_bench(restore_st["node"], it)
	Sound.play("clink", -8.0)
	if FrontierItems.has_kind(String(it["kind"])):
		var said: Array = [FrontierText.step_message(it, id)]
		if Mechanism.fixed(it):                              ## (a copy is only named as one if you've found it out)
			said.append(FrontierText.message("counterfeit" if Items.known_fake(it) else "complete"))
			var book: Dictionary = restore_st.get("record", {})
			if book.has("findings") and not "Repaired on the bench." in book["findings"]:
				(book["findings"] as Array).append("Repaired on the bench.")
		said = said.filter(func(t: String) -> bool: return t != "")
		ui.toast(" ".join(said) if not said.is_empty() else "Done: %s." % text.to_lower())
	elif Mechanism.fixed(it):
		var how := "is restored" if it["kind"] in ["dog_bank", "carved_bear", "duck_decoy", "jug"] or FrontierItems.has_kind(it["kind"]) else "works as it should"    ## (no works in a bank, a carving, a decoy or a jug)
		ui.toast("Done: %s. The %s %s." % [text.to_lower(), String(it["name"]).to_lower(), how])
		var rec: Dictionary = restore_st.get("record", {})
		if rec.has("findings") and not "Repaired on the bench." in rec["findings"]:
			(rec["findings"] as Array).append("Repaired on the bench.")
	else:
		ui.toast("Done: %s." % text.to_lower())
	var finds: String = {"listen": "spring", "light_check": "bellows", "check": "water"}.get(id, "")
	if finds != "":
		for c: Dictionary in it["clues"]:
			if c["id"] == finds and finds in it["found"]:
				ui.found_clue(c)
	if it["kind"] == "snow_globe" and id in ["check", "shake"]:   ## held upright: tipped to see the top of the water, level for the snow
		bench_q = _facing(Vector3(0.0, 0.75, 0.66) if id == "check" else Vector3(0.0, 0.25, 1.0))
	if it["kind"] == "camera" and id in ["light_check", "run", "fire"]:    ## held so you see it happen: side-on for the bellows and
		bench_q = _facing(Mechanism.of(restore_st["node"]).view_of("lens" if id == "fire" else "pinholes"))     ## rails, face-on to fire
	_show_repair()
	ui.show_appraisal(Condition.appraisal(it))
	if Condition.clean(it, CLEAN_ENOUGH) and Mechanism.fixed(it) and not it.get("restored", false):
		_restored(restore_st)

func _bench_frame() -> void:
	var n: Node3D = restore_st["node"]
	if n == null or not is_instance_valid(n):
		return
	if _bench_ready:
		if not n.quaternion.is_equal_approx(bench_q):
			var center := Models.turn_center(n)
			var offset := n.basis * center
			n.quaternion = n.quaternion.slerp(bench_q, 0.08 if _finishing else 0.5)
			n.position += offset - n.basis * center
		_rest_on_mat(n, get_process_delta_time())
	if _finishing:
		return
	_check_finished(get_process_delta_time())
	if _finishing:
		return
	ui.show_guide(Touch.words(bench_guide()))
	var it: Dictionary = restore_st["item"]
	if bench_tools.touching and not bench_tools.held in craft.seen:
		_tried = bench_tools.held
		ui.tool_card_used(bench_tools.held)
	var mech := Mechanism.of(n)
	if mech != null:
		if not _scrubbing and not _hand_down:
			_press_pos = Vector2.INF
		elif _press_pos == Vector2.INF:
			_press_pos = bench_mouse
		mech.still = (_scrubbing or _hand_down) and bench_mouse.distance_to(_press_pos) < STILL
		var in_hand := bench_tools.held if bench_tools.in_hand() else ""
		var tip := bench_tools.tip_world
		var pressed := bench_tools.touching
		if in_hand == "":                                    ## the hands: the tip is where the pointer meets the piece
			var aim := _tool_aim()
			tip = aim["pos"] if aim.get("hit", false) else Vector3.INF
			pressed = _hand_down and aim.get("hit", false)
		mech.bench_update(get_process_delta_time(), in_hand, tip, pressed, _stroke_t > 0.0)
		if not restoring:
			return
	if _rubbed:
		_rubbed = false
		for d: Dirt in Dirt.all(n, it):
			if d.grime() > 0.0 and d.grime() <= ALL_BUT_DONE and Restore.LAYER_TOOL.get(d.layer, "") in tools_owned:
				d.set_all(0.0)                                   ## the last few specks come away by themselves
			d.flush()
			it[Condition.KEYS[d.layer][0]] = d.grime()
		Condition.revalue(it)
		ui.show_appraisal(Condition.appraisal(it))
		if Condition.clean(it, CLEAN_ENOUGH):                      ## (cleaned again: done again, though it pays nothing twice)
			if not restore_st.get("shone", false):
				restore_st["shone"] = true
				ui.start_shine()                                   ## spotless: the aura and the stars, whether or not repairs are still to do
				Sound.play("clue", -9.0)
			for d: Dirt in Dirt.all(n, it):
				d.set_all(0.0)
				it[Condition.KEYS[d.layer][0]] = 0.0
			_restored(restore_st, not Mechanism.next_step(it).is_empty())   ## (stays on the bench while there's repair work to do)
			return
	if it.has("secret_mark") and not it.has("secret") and Secrets.uncovered(n, it):
		_find_secret(restore_st, it, restore_st.get("record", {}))
		ui.show_appraisal(Condition.appraisal(it))
	if seeking:
		Dirt.aim_glow(n, it, bench_tools.held)
	ui.bench_progress = Restore.clean_share(it, tools_owned) if it.has("as_found") else 1.0 - float(it.get("grime", 0.0))
	ui.repair_progress = Restore.repair_share(it, tools_owned, craft)

## Clean. A genuine piece is worth more; a copy shows what it is.
func _restored(st: Dictionary, stay := false) -> void:
	var it: Dictionary = st["item"]
	var rec: Dictionary = st.get("record", {})
	for layer: String in Condition.LAYERS:
		var keys: Array = Condition.KEYS[layer]
		if it.has(keys[0]):
			it[keys[0]] = 0.0
		it.erase(keys[1])
	if it.get("restored", false):                        ## cleaned once already (a reload, say): nothing more to pay out or reveal
		if stay:
			_show_repair()
			return
		return
	it["restored"] = true
	if not it["fake"]:
		_find_secret(st, it, rec)
	if it["fake"]:
		var tell := ""
		for c: Dictionary in it["clues"]:
			if c.get("fake", false):
				tell = String(c["text"])
				if not c["id"] in it["found"]:
					it["found"].append(c["id"])
		_caught_fake(it)
		Condition.revalue(it)
		if rec.has("findings") and tell != "" and not tell in rec["findings"]:
			(rec["findings"] as Array).append(tell)
		if FrontierItems.has_kind(String(it["kind"])) and Mechanism.fixed(it):
			ui.toast("%s Under the grime: %s" % [FrontierText.message("counterfeit"), tell])
		else:
			ui.toast("Under the grime: %s" % tell)
	else:
		if it.has("story"):                              ## under the grime, the one detail that matters
			for c: Dictionary in it["clues"]:
				if c.has("story") and not c["id"] in it["found"]:
					it["found"].append(c["id"])
					if rec.has("findings"):
						(rec["findings"] as Array).append(String(c["text"]))
		if it.has("as_found"):
			Condition.revalue(it)                        ## worked out from what's left on it (nothing): the same however often
		else:
			it["value"] = roundi(int(it["value"]) * RESTORE_GAIN * Condition.secret_mult(it))
		if rec.has("findings"):
			(rec["findings"] as Array).append("Cleaned and polished on the bench.")
		if FrontierItems.has_kind(String(it["kind"])):    ## (their own words for it)
			ui.toast(FrontierText.message("complete" if Mechanism.fixed(it) else "surface"))
		else:
			ui.toast("Clean as the day it was made. The %s should fetch more now." % String(it["name"]).to_lower())
	ui.show_appraisal(Condition.appraisal(it))
	_show_repair()
	if not _session.is_empty():
		_session["changed"] = true

## The writing under the grime has been uncovered (scripts/secrets.gd): it goes into your findings, raises the price, and one buyer
## starts looking for such a piece.
func _find_secret(st: Dictionary, it: Dictionary, rec: Dictionary) -> void:
	if not it.has("secret_mark") or it.has("secret"):
		return
	var kind := String(it["kind"])
	var row: Array = Secrets.TABLE[kind]
	var mark: Dictionary = it["secret_mark"]
	var before := value_range(it)
	var clue := {"id": "secret", "mult": Secrets.MULT, "text": "Writing under the grime. %s" % row[4]}
	for key: String in ["pos", "normal"]:
		if mark.has(key):
			clue[key] = mark[key]
	(it["clues"] as Array).append(clue)
	(it["found"] as Array).append("secret")
	it["secret"] = {"mult": Secrets.MULT}
	Condition.revalue(it)
	if rec.has("findings"):
		(rec["findings"] as Array).append(String(clue["text"]))
	var who := String(row[3])
	_add_request(who, {"kind": kind, "bonus": 0.3, "days": 10})
	var after := value_range(it)
	Sound.play("clue", -5.0)
	var n: Node3D = st.get("node")
	var spot := Callable()
	if restoring and restore_st == st and n != null and clue.has("pos"):
		spot = func() -> Vector2: return cam.unproject_position(ClueMount.at(n, clue)) if restoring and is_instance_valid(n) else Vector2(-200, -200)
	ui.secret_card(load(Marks.DIR % mark["tex"]) as Texture2D, kind in Secrets.DARK_CARD, "Found on the %s." % String(it["name"]).to_lower(),
		String(row[4]), "Worth $%d - $%d  (was $%d - $%d)" % [after.x, after.y, before.x, before.y],
		"%s is now looking for one, and pays extra." % String(_info_of(who).get("name", "A collector")), spot)

# ---- talking ------------------------------------------------------------------------------------------------------------------------

## At the door: "What do you want?" Once per caller. A robber's answer is the tell (no outfit settles it on its own).
func ask_door() -> void:
	if state != "at_door" or visitor.get("asked", false):
		return
	visitor["asked"] = true
	var id: String = visitor["id"]
	var line: String
	if visitor["type"] == "seller":
		var r := _rec(id)
		r["visits"] = int(r["visits"]) + 1               ## the greeting counts this visit, as it will once they're in
		line = _line(id, "greet")
		r["visits"] = int(r["visits"]) - 1
		visitor["hello"] = line                          ## they've said hello: inside, they get straight to the piece
	else:
		line = _line(id, "door_answer")
	if visitor["type"] != "robber" or id != "robber":
		line = "\"%s\"" % line if not line.begins_with("\"") else line
	var r2: Dictionary = rep.get(id, {})
	var who := String(visitor["info"]["name"]) if int(r2.get("visits", 0)) > 0 else "Someone at the door"
	ui.say(who, line + "\n" + _memory(id))
	ui.show_door_actions(false)

## True while you can still say something to the seller this visit.
func can_talk() -> bool:
	return not talk_choices().is_empty()

## What you could say to the person at the counter now: up to three things, one about them, one about the piece, one about the price,
## each from their own lines for this moment and each asked once a visit. Never needed: the deal goes on without them.
func talk_choices() -> Array:
	if visitor.is_empty() or visitor.get("leaving", false) or visitor["type"] == "robber" or not state in ["talk", "sell"]:
		return []
	var used: Array = visitor.get("asked_slots", [])
	if used.size() >= 3:
		return []
	if not visitor.has("offered"):                       ## chosen once a visit, so the questions don't change under the mouse
		visitor["offered"] = DialogueManager.choices(visitor["id"], _rec(visitor["id"]), _ctx(visitor["id"]), [])
	var out: Array = []
	for e: Dictionary in visitor["offered"]:
		if not e["slot"] in used:
			out.append(e)
	return out

## True once you've found the evidence that the piece on the mat is a copy (and haven't said so yet).
func can_confront() -> bool:
	return state in ["talk", "haggle"] and visitor["type"] == "seller" and not visitor.get("confronted", false) and Items.known_fake(item)

## One of the three things you can say to a seller, once a visit.
func talk(slot: String) -> void:
	if not tutor.allows("ask"):
		return
	var picked: Dictionary = {}
	for e: Dictionary in talk_choices():
		if e["slot"] == slot:
			picked = e
	if picked.is_empty():
		return
	var id: String = visitor["id"]
	var used: Array = visitor.get("asked_slots", [])
	used.append(slot)
	visitor["asked_slots"] = used
	var r := _rec(id)
	r["talks"] = int(r["talks"]) + 1
	DialogueManager.remember(picked, r, day)
	_apply(id, picked)
	var answer := "\"%s\"" % String(picked["say"])
	if visitor["type"] == "seller":
		answer += "\nStill asking $%d." % ask              ## the price stays on screen
	ui.say(String(visitor["info"]["name"]), answer)       ## (no need to repeat the question: the player just read it to choose it)
	talk_focus = true
	if figure != null and is_instance_valid(figure):
		People.play(figure, String(picked.get("anim", "talk")))
	ui.show_choices()

## You show the seller what gives the piece away. They take it back and go (whoever fooled them, it wasn't you).
func confront() -> void:
	if not tutor.allows("confront"):
		return
	if not can_confront():
		return
	visitor["confronted"] = true
	visitor["tx"] = "fake_exposed"
	var id: String = visitor["id"]
	var info: Dictionary = visitor["info"]
	_caught_fake(item)
	_remember(id, "fake_exposed")
	town["fakes_exposed"] += 1
	_standing(2, "honest_eye")
	_note(id, "Brought in a copy of a %s; you showed them the tell." % String(item["name"]).to_lower())
	_say(info["name"], "\"%s\"" % _line(id, "fake"))
	ui.hide_actions()
	state = "refused"
	_later(2.8, func() -> void: _leave(_line(id, "leave")))

# ---- the ledger: only what you've found out --------------------------------------------------------------------------------------

## Everyone who has come in: name, how they feel about you, what they've told you.
func ledger_customers() -> Array:
	var out: Array = []
	for id: String in rep.keys():
		var r := _rec(id)
		if int(r["visits"]) == 0:
			continue
		var name := String(_info_of(id)["name"])
		var facts: Array = ["%d visit%s" % [r["visits"], "" if int(r["visits"]) == 1 else "s"]]
		if People.FOLK.has(id) or People.BUYERS.has(id) or People.PASSERS.has(id):
			facts.append(NpcMemory.trust_word(int(r["trust"])))
			if int(r["fair_deals"]) > 0:
				facts.append("%d fair deal%s" % [r["fair_deals"], "" if int(r["fair_deals"]) == 1 else "s"])
			if int(r["fakes"]) > 0:
				facts.append("brought %d fake%s" % [r["fakes"], "" if int(r["fakes"]) == 1 else "s"])
		if int(r["robbed"]) > 0:
			facts.append("ROBBED THE SHOP")
		facts.append_array(NpcMemory.story_words(r))
		if id == "drifter" and (r["heard"] as Dictionary).has("drifter.them.name2"):
			name = "Cal"
		out.append({"id": id, "name": name, "facts": ", ".join(facts), "notes": (r["notes"] as Array).duplicate()})
	return out

## Seen variants are recorded only on inspection or purchase.
var ledger_seen := {}

static func ledger_variant(antique: Dictionary) -> String:
	if antique.has("story"):
		return "story:" + String(antique["story"])
	if antique.has("id"):
		return String(antique["id"])
	return str(antique["variant"]) if antique.has("variant") else ""

func _record_ledger_variant(antique: Dictionary) -> void:
	var kind := String(antique.get("kind", ""))
	var variant := ledger_variant(antique)
	if kind == "" or variant == "":
		return
	if not ledger_seen.has(kind):
		ledger_seen[kind] = []
	if not variant in ledger_seen[kind]:
		ledger_seen[kind].append(variant)

## Every piece you've bought, what you found on it, and where it went.
func ledger_antiques() -> Array:
	var out: Array = []
	for b: Dictionary in purchases:
		var fate := "on the shelf"
		match String(b["status"]):
			"sold":
				fate = "sold to %s for $%d (%s$%d)" % [b["to"], b["sold_for"], "+" if int(b["sold_for"]) >= int(b["paid"]) else "-", absi(int(b["sold_for"]) - int(b["paid"]))]
			"stolen":
				fate = "stolen"
		out.append({"name": "%s, from %s, day %d: paid $%d" % [b["name"], b["from"], b["day"], b["paid"]], "fate": fate, "findings": b["findings"], "kind": b.get("kind", ""), "item_name": b["name"], "variant": b.get("ledger_variant", "")})
	return out

## Each day's books, and today's so far.
func ledger_accounts() -> Array:
	var out: Array = accounts.duplicate()
	if state != "day_end" and state != "over":
		out.append({"day": day, "spent": day_log["spent"], "earned": day_log["earned"], "profit": day_log["profit"], "robbed": day_log["robbed"],
			"bought": day_log["bought"], "sold": day_log["sold"], "money": money, "today": true, "equipment": int(day_log.get("equipment", 0)),
			"parts": int(day_log.get("parts", 0))})
	return out

## How likely the stranger is to come with a gun instead of something to sell: by how far he trusts you, nothing once he has work.
func _drifter_risk() -> float:
	var r := _rec("drifter")
	if r["employed"] or NpcMemory.has_flag(r, "employed"):
		return 0.0
	var t := int(r["trust"])
	if NpcMemory.has_flag(r, "desperate"):
		t -= 15                                          ## no work, no money, and nobody helped
	elif "pass_closed" in events.active(day, town):
		t -= 5                                           ## stuck in the valley
	if t < 30:
		return 0.65
	if t < 45:
		return 0.4
	if t < 60:
		return 0.15
	if t < 75:
		return 0.05
	return 0.0

## True if the buyer `id` collects anything on the shelves right now.
func _wants_any(id: String) -> bool:
	for st: Dictionary in stock:
		if _looks_at(id, st["item"]):
			return true
	return false

## The town's opinion moves, once per encounter for each kind of reason (`why`).
func _standing(delta: int, why: String) -> void:
	var done: Array = visitor.get("standing", [])
	if why in done:
		return
	done.append(why)
	visitor["standing"] = done
	standing = clampi(standing + delta, 0, 100)

## Sets the time of day at once (0 morning, 1/3 midday, 2/3 sunset, 1 night): the title's evening, the opening shot, a new morning.
## (`secs` is no longer a tween: the day's own time flows in _clock_frame, from game_hour.)
func _set_time(t: float, _secs: float = 0.0) -> void:
	game_hour = 8.0 + 12.0 * clampf(t, 0.0, 1.0)
	_push_light(true)

func _push_light(force: bool = false) -> void:
	day_time = clampf((game_hour - 8.0) / 12.0, 0.0, 1.0)
	if force or absf(day_time - _lit_time) > 0.0012:
		_lit_time = day_time
		Outside.set_time(day_time)
		if shop.has("window_light"):
			var window: OmniLight3D = shop["window_light"]
			var dusk := smoothstep(0.55, 0.95, day_time)
			window.light_energy = lerpf(0.85, 0.32, dusk)
			window.light_color = Color(0.63, 0.79, 1.0).lerp(Color(0.42, 0.57, 1.0), dusk)

const HOUR_RATE := 1.4 / 60.0              ## game hours a real second: the day's 12 hours in about 8.5 minutes, held to the callers' pace below
const NIGHT_RATE := 8.0                    ## the evening after the last caller (or closing early) runs this many times faster, to dark

## Each frame: the one clock. It flows by itself, but never past where the day has got to by its callers (dusk comes with the last, as
## it always did) and catches up smoothly if it is behind them; it holds while the tutorial runs, and in the title, the shots and the
## menus (the tree is paused in a menu, and a long frame, a hidden tab, is not a jump). The hands and the sky are both set from it.
var _tick_wait := 1.0

func _shelf_tick(delta: float) -> void:
	_tick_wait -= delta
	if _tick_wait > 0.0:
		return
	_tick_wait = 1.0
	for st: Dictionary in stock:
		var watch: Dictionary = st["item"]
		if watch.get("kind") == "pocket_watch" and Condition.working(watch)[0] == "good":
			Sound.play("mech_tick", -29.0, 0.88)
			return

func _clock_frame(delta: float) -> void:
	var dt := minf(delta, 0.1)
	var running: bool = state in ["idle", "walking", "at_door", "talk", "inspect", "haggle", "sell", "robbery", "refused", "story"] 		and not ui.cinema and menus.open == "" and not (tutor != null and tutor.active() and tutor.tag == "tour")
	if running:
		if state == "idle" and not restoring and not at_bench and not stock.is_empty():
			_shelf_tick(dt)
		if _night:
			game_hour = minf(game_hour + HOUR_RATE * NIGHT_RATE * dt, 20.0)
		else:
			var slot := 12.0 * 0.85 / float(maxi(day_total, 1))                  ## one caller's share of the day, in hours
			var served := float(day_total - queue.size())
			var floor_h := 8.0 + slot * maxf(served - 1.0, 0.0)
			var cap_h := 8.0 + slot * served
			if game_hour < cap_h:
				var rate := HOUR_RATE * (6.0 if game_hour < floor_h - 0.02 else 1.0)
				game_hour = minf(game_hour + rate * dt, cap_h)
	_push_light()
	Shop.set_clock(shop.get("clock_hands", []), game_hour)

## Now and then an animal wanders past the window (a rabbit, a wolf, a bear far off, a raven overhead).
func _animal_loop() -> void:
	while is_inside_tree():
		await get_tree().create_timer(fx_rng.randf_range(12.0, 30.0), false).timeout
		if state != "inspect" and state != "haggle":
			Outside.spawn_animal(self, fx_rng)

## Shows the guided first customer's tip for step `n`, only while that customer is here and only moving forward.
## What the shop points out when it first matters, one at a time, after the guided first customer.
const HINTS := {
	"sell": "A buyer. Show a piece to hear an offer: what you paid and what it could fetch are on each button. They only look at what they collect.",
	"ledger": "The ledger (L) keeps your callers, your pieces and your accounts.",
	"rent": "Rent falls due every seventh day, at closing. Keep enough in the till.",
	"post": "Something came in the post. Letters and newspapers stay in the ledger, under Post.",
	"notes": "You've written something in your private notes: open the ledger. You can send word to the sheriff from there.",
	"closing": "The buttons at the top shut the shop for a while, or for the day.",
	"saving": "The week saves itself each night at closing.",
}
const HINT_TIME := 14.0
var hints := {"off": false, "seen": ["ledger", "catalogue", "restore"]}      ## (the tour and the bench lesson have said these already)
var _hint_left := 0.0

## "Skip tips": no more guidance in this week at all.
func skip_tips() -> void:
	hints["off"] = true
	_hint_left = 0.0
	skip_tutorial()

func close_hint() -> void:
	_hint_left = 0.0
	ui.hide_tip()

func _hint_due(id: String) -> bool:
	var calm := state == "idle"
	match id:
		"sell": return state == "sell" and not stock.is_empty()
		"catalogue": return calm and not stock.is_empty() and craft.delivered.is_empty() and craft.orders.is_empty()
		"restore": return calm and not tools_owned.is_empty() and _work_waiting()
		"ledger": return calm and not purchases.is_empty()
		"rent": return calm and day >= 2
		"post": return calm and not (story.state["mail"] as Array).is_empty()
		"notes": return calm and story.can_send_word()
		"closing": return calm and day >= 2 and visits.hours == "open"
		"saving": return calm and day >= 2
	return false

func _hint_frame(delta: float) -> void:
	if ui._ledger != null and not "ledger" in hints["seen"]:
		(hints["seen"] as Array).append("ledger")            ## (a ledger already opened needs no tip about the ledger: the tour said it)
	if tutorial >= 0 or hints["off"] or tutor.active():
		_hint_left = 0.0
		return
	if _hint_left > 0.0:
		_hint_left -= delta
		if _hint_left <= 0.0:
			ui.hide_tip()
		return
	if ui.cinema or ui.reading() or restoring:
		return
	for id: String in HINTS:
		if not id in hints["seen"] and _hint_due(id):
			(hints["seen"] as Array).append(id)
			_hint_left = HINT_TIME
			ui.show_tip(HINTS[id], true)
			return

func skip_tutorial() -> void:
	tutorial = -1
	if tutor != null and tutor.active() and tutor.tag == "tour":
		tutor.skip()
	ui.hide_tip()

## The tour is over (or skipped): the day carries on as any other. A lesson, had or skipped, isn't given again.
func _tutor_finished(tag: String, skipped: bool) -> void:
	if tag == "tour":
		tutorial = -1
		if skipped:
			hints["off"] = true
		call_first_customer()
	elif not tag in lessons:
		lessons.append(tag)
		if tag == "bench" and not "soft_brush" in lessons:
			lessons.append("soft_brush")                      ## (the first tool has been taught with the bench)

## The shop is ready for its first caller: the bell is a moment away.
func call_first_customer() -> void:
	if state == "idle" and visit_n == 0 and not queue.is_empty() and (visits.next_in < 0.0 or visits.next_in > 6.0):
		visits.next_in = randf_range(3.0, 6.0) * visits.scale

## A detail needing both tools that Insight has picked out and is in view, or {}.
func _spotted_in_sight() -> Dictionary:
	if item_node == null or not is_instance_valid(item_node):
		return {}
	var kind := String(item.get("kind", ""))
	for c: Dictionary in item.get("clues", []):
		if c["id"] in item.get("spotted", []) and not c["id"] in item["found"] \
				and InspectRules.way(kind, c) == InspectRules.COMBINED and _in_sight(c):
			return c
	return {}

## How much is left for `tool` to clean on the piece on the bench (0 when it cleans nothing).
func work_left(tool: String) -> float:
	if not restoring:
		return 0.0
	var it: Dictionary = restore_st["item"]
	var total := 0.0
	for layer: String in Condition.layers(it):
		if Restore.LAYER_TOOL.get(layer, "") == tool:
			total += Condition.amount(it, layer)
	return total

func tool_steps_done(tool: String) -> int:
	return int(_steps_by_tool.get(tool, 0))

## The first time there is work on the bench for a tool you own, its lesson.
func _lesson_frame() -> void:
	if tutorial < 0 and not hints["off"] and not tutor.active() and not "bench" in lessons and state == "idle" and not ui.cinema and not ui.reading() \
			and at_bench and not restoring and browsing == "" and not _fetching and _work_waiting():
		tutor.start(TutorialSteps.bench_tour(self), "bench")      ## the first time you stand at the bench with something to restore and the means to (the tour's last note already said to go there)
		return
	if tutor.active() and tutor.tag == "bench":
		return
	if tutorial < 0 and not tutor.active() and not "combined" in lessons and state == "inspect" and _focus.is_empty():
		var shown := _spotted_in_sight()
		if not shown.is_empty():
			tutor.start(TutorialSteps.combined_lesson(self, String(shown["id"])), "combined")
			return
	if not restoring or not _bench_ready or tutorial >= 0 or tutor.active():
		return
	var it: Dictionary = restore_st["item"]
	var repair := Restore.step(it, tools_owned, craft)
	## (a tool's first-use card, shown when it is picked up, has taken the place of the old one-line lessons)

## They ring. The porch camera comes on and shows them. At the bench you're told, and left to finish what you're doing; otherwise
## you turn to the monitor.
func _at_door() -> void:
	_amos_window_cue = false
	figure.look_at(PORCH + Vector3(0, 0, 1.0), Vector3.UP, true)
	if not People.play(figure, "idle"):
		People.stop(figure)
	Sound.play("buzzer", -2.0)                           ## the porch intercom
	state = "at_door"
	door_engaged = false
	visits.ring()
	feed.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	screen_mat.set_shader_parameter("on", 1.0)
	create_tween().tween_method(func(v: float) -> void: screen_mat.set_shader_parameter("noise", v), 1.0, 0.0, 0.6)   ## the set warming up
	if restoring or at_bench:
		if restoring:
			_scrubbing = false                            ## the stroke stops where it is; what it did is kept
			_turning = false
			_keep_dirt(restore_st)
		ui.toast(FrontierText.message("waiting") if restoring and FrontierItems.has_kind(String(restore_st["item"].get("kind", ""))) else "Someone's at the door. Finish what you're doing, then check the monitor (C).")
		return
	_bench_shown = false                                  ## (the notification at the top is all: the monitor is looked at when the player chooses)

## What the shop remembers about a caller, for the camera.
func _memory(id: String) -> String:
	var r: Dictionary = rep.get(id, {})
	if r.is_empty() or int(r.get("visits", 0)) == 0:
		return "Never been in before."
	var lines: Array = ["Been in %d time%s." % [r["visits"], "" if r["visits"] == 1 else "s"]]
	if r["fakes"] > 0:
		lines.append("Brought you %d fake%s." % [r["fakes"], "" if r["fakes"] == 1 else "s"])
	if r["robbed"] > 0:
		lines.append("ROBBED THE SHOP.")
	return "  ".join(lines)

## Everything the shop remembers about one caller. Older records get the new fields filled in (saves, later, merge the same way).
const REC_DEFAULT := NpcMemory.DEFAULT
const TOWN_DEFAULT := {"fakes_exposed": 0, "pell_sales": 0, "jo_sales": 0, "robberies": 0, "jo_fakes": [], "thefts": []}
var town := TOWN_DEFAULT.duplicate(true)  ## the town's story so far, for who says what
var purchases: Array = []                  ## every piece you bought: {"name", "from", "day", "paid", "status", "sold_for", "to", "findings"}
var accounts: Array = []                   ## each closed day's books

func _rec(id: String) -> Dictionary:
	if not rep.has(id):
		rep[id] = NpcMemory.DEFAULT.duplicate(true)
	else:
		NpcMemory.merge(rep[id])
	return rep[id]

func _remember(id: String, what: String) -> void:
	_rec(id)[what] += 1

func _trust(id: String, d: int) -> void:
	var r := _rec(id)
	r["trust"] = clampi(int(r["trust"]) + d, 0, 100)

## Something a caller told you, kept for the ledger (once).
func _note(id: String, text: String) -> void:
	var notes: Array = _rec(id)["notes"]
	if not text in notes:
		notes.append(text)

func buzz_in(forced := false) -> void:
	if not tutor.allows("admit"):
		return
	if state != "at_door":
		return
	if restoring:
		suspend_restore()
	ui.hide_actions()
	ui.hide_speech()                                     ## the porch camera's picture and words go as they come in
	_porch_off()
	_snap_to_counter()                                   ## (letting them in: the view is back at the middle of the desk, at once, every time)
	_remember(visitor["id"], "visits")
	state = "walking"
	_door(true, not forced)                              ## (forced: no buzz of the lock, he has it open himself)
	var f := figure
	People.play(f, "walk")
	f.look_at(INSIDE + Vector3(0, 0, 0.001), Vector3.UP, true)
	var tw := create_tween()
	tw.tween_interval(0.5)
	tw.tween_property(f, "position", Vector3(DOORWAY_X, 0, -4.0), 1.2)
	tw.tween_callback(func() -> void: People.set_layers(f, 1))
	tw.tween_property(f, "position", INSIDE, 0.6)
	_walk(tw, f, INSIDE, [ROUTE_IN[0]], WALK_SPEED)
	tw.tween_callback(func() -> void: _door(false))                       ## shut once they're clear of its swing
	_walk(tw, f, ROUTE_IN[0], ROUTE_IN.slice(1) + [Shop.CUSTOMER_SPOT], WALK_SPEED)      ## along the aisle, then straight up to the counter
	tw.tween_callback(_arrived)
	if visitor["type"] == "seller":
		_prepare_piece()

func turn_away() -> void:
	if not tutor.allows("refuse"):
		return
	if state != "at_door":
		return
	if restoring:
		suspend_restore()
	ui.hide_actions()
	_porch_off()
	leave_monitor()
	var vid: String = visitor["id"]
	if visitor.get("tutorial", false):
		skip_tutorial()                                  ## sending the first caller away is an answer too: on to the hints
	if visitor.has("story") or visitor.has("enc"):
		story.refused(visitor, day)                      ## they may come back, or take it elsewhere
	if visitor["type"] == "story":
		ui.say("", "They wait a moment, then go back down the lane.")
		ui.fade_speech(3.5)
		_walk_off()
		return
	var said := _line(vid, "door_reject")
	var reject := said if said.begins_with("\"") or visitor["type"] == "robber" and vid == "robber" else "\"%s\" They trudge off up the lane." % said
	if visitor["type"] != "robber" and int(_rec(vid)["robbed"]) == 0:
		_remember(vid, "rejected")
		_trust(vid, -6 if visitor["type"] == "seller" else -3)
	if visitor["type"] != "robber":
		NpcMemory.end_visit(_rec(vid), "turned_away", "", day)
	ui.say(String(visitor["info"]["name"]) if int(_rec(vid)["visits"]) > 0 else "", reject)
	ui.fade_speech(3.5)
	var r: Dictionary = rep.get(String(visitor["id"]), {})
	if visitor["type"] != "robber" and int(r.get("robbed", 0)) == 0 and int(r.get("fakes", 0)) == 0:
		_standing(-2, "refused")
	_walk_off()

## Swings the electric door open (in toward the shop) or shut; the lock light goes green while it is open.
func _door(open: bool, strike := true) -> void:
	var hinge: Node3D = shop["door"]
	create_tween().tween_property(hinge, "rotation:y", -1.75 if open else 0.0, 0.7).set_trans(Tween.TRANS_SINE)
	var led := shop["lock_led"] as MeshInstance3D
	var m := led.material_override as StandardMaterial3D
	m.albedo_color = Color(0.1, 0.9, 0.2) if open else Color(0.9, 0.1, 0.08)
	m.emission = m.albedo_color
	if open:
		if strike:
			Sound.play("door_unlock", -3.0)              ## the strike buzzes and lets go, the door swings in, the bell over it rings (not for someone leaving: nothing buzzes then)
		var tw := create_tween()
		tw.tween_interval(0.35)
		tw.tween_callback(func() -> void: Sound.play("door_open", -2.0))
		tw.tween_interval(0.25)
		tw.tween_callback(ui.bell)
	else:
		Sound.play("door_close", -3.0)

## The porch camera: a camera over the door looking down at the step, drawn into a small picture for the UI.
## The web's two-pack build (tools/make_tiered_presets.py): these are in the first pack, the rest of the cast and the antiques in the second.
const CORE_PEOPLE := ["trapper"]
const CORE_ITEMS := ["music_box"]
static var tiered := false
static var late_warm := false                ## the second pack's cast and antiques have each been drawn once
var _late_gating := false
var _warm_keep: Array = []                 ## (the old whole-cast warm-up's, see _warm_up)
var prep: Prep                             ## prepares the callers and pieces about to be needed (scripts/prep.gd)
var prep_on := false                       ## the real game, not a test: tests build what they need themselves

## What the menu needs, and nothing more: the shop drawn once from the lane (its shaders and meshes) behind the curtain. The cast and the
## antiques are prepared after it, a stage at a time (Prep), the first caller and the tutorial's piece first. `--full-warmup` brings
## back the old way (every caller and every piece before the menu) for comparison.
func _start_up(report: Callable) -> void:
	Perf.mark("start-up: menu view")
	tiered = not ResourceLoader.exists("res://assets/people/adventurer.glb") or OS.get_cmdline_user_args().has("--tiered-test")      ## (the web's two-pack build: see LatePack)
	if not OS.get_cmdline_user_args().has("--lazy-warmup"):
		prep_on = false                                      ## (the default: everything prepared here, behind the loading screen, so
		                                                     ## nothing is built or drawn for the first time while the player plays)
		await _warm_up(report, 1 if tiered else 0)
		Perf.mark("start-up: menu ready (full warm-up)")
		if tiered:
			LatePack.ensure(get_tree())                      ## the rest is fetched while the menu is up
		return
	for i in 3:
		await get_tree().process_frame
		if report.is_valid():
			report.call(float(i + 1) / 3.0)
	Perf.mark("start-up: menu ready")
	prep.boot()

## The still curtain over the shop (the start-up splash's own picture) with a word and a bar: what hides a warm-up's stalls.

## Each caller and each kind of antique drawn once in a small hidden view under the shop's own lights, one a frame, so the first time
## one walks in nothing has to be prepared for the screen (that was the hitch at the door and on the mat).
## The warm-up stalls the page for a few seconds as each model and its shaders are first drawn (up to half a second at a time): the
## snow would jump and the title stutter. So it runs behind a still curtain, the start-up splash's own picture (the loading page's
## too), with a word that the shop is opening, and the title fades in once it is done.
func _prepare_entry(new_week: bool) -> void:
	var curtain := ShopLoading.show_on(self)
	var fill: ColorRect = curtain["fill"]
	var word: Label = curtain["word"]
	# Draw the real title camera once. The warm-up has its own cameras under
	# the same lights, so the opaque 2D curtain can skip the duplicate world pass.
	await RenderingServer.frame_post_draw
	var previous_mask := cine_cam.cull_mask
	cine_cam.cull_mask = 0
	var progress := func(f: float) -> void:
		fill.offset_right = ShopLoading.BAR_W * f
		word.text = "Preparing callers and antiques · %d%%" % roundi(f * 100.0)
	tiered = not ResourceLoader.exists("res://assets/people/adventurer.glb") or OS.get_cmdline_user_args().has("--tiered-test")
	var scaled := func(a: float, b: float) -> Callable:               ## the bar's share of one stage: from `a` to `b`
		return func(f: float) -> void: progress.call(a + (b - a) * f)
	if new_week and not tiered:
		# Web model loads block the main thread. Warm the cast here, but still defer non-core antiques.
		await _warm_up(scaled.call(0.0, 0.85), 1, OS.has_feature("web"))
		Perf.mark("opening assets ready")
		prep.look_ahead_only = false                         ## the rest of the cast and the antiques are prepared a stage at a time
		prep_on = true                                       ## (during the opening, and then for whoever is next at the door), never at once
		prep.boot_rest()
		prep.paused = true                                   ## (the opening cinematic plays smoothly: it starts once the shop is open, see _intro_over)
	else:
		await _start_up(scaled.call(0.0, 0.85))
	cine_cam.cull_mask = previous_mask
	await _warm_view_sweep(scaled.call(0.85, 1.0), new_week)
	word.text = "Opening the shop…" if new_week else "Restoring your saved week…"
	await RenderingServer.frame_post_draw
	curtain["curtain"].queue_free()

## Every way the player can first look from behind the counter, drawn once behind the curtain: left and right along the shelves, down at
## the counter, over to the monitor and the bench, and into each shelf and the case. Without it the first turn of the head draws what
## it finds there for the first time (shaders, meshes, textures), and the view skips.
func _warm_view_sweep(report: Callable, new_week: bool) -> void:
	var poses: Array = []
	var base := Basis.looking_at(SHOP_LOOK - SHOP_EYE)
	for look: Array in [[-1.45, 0.0], [-0.8, 0.0], [0.8, 0.0], [1.3, 0.0], [0.0, -0.3]]:     ## [yaw, pitch]: the ends and the middle of each side, and down at the counter
		poses.append([SHOP_EYE, Basis(Vector3.UP, float(look[0])) * base * Basis(Vector3.RIGHT, float(look[1])), SHOP_FOV])
	if monitor_screen != Vector3.ZERO:
		poses.append([SHOP_EYE, Basis.looking_at(monitor_screen - SHOP_EYE), MONITOR_FOV])
	var toward := (BENCH_SPOT - Shop.WORK_EYE).normalized()
	var bench_eye: Vector3 = Shop.WORK_EYE + toward * BENCH_LEAN
	poses.append([bench_eye, Basis.looking_at(BENCH_SPOT + Vector3(0, BENCH_AIM, 0) - bench_eye), BENCH_FOV])
	for area: String in ["left", "front", "case"]:
		var v := _browse_view(area)
		poses.append([v[0], Basis.looking_at((v[1] as Vector3) - (v[0] as Vector3)), 46.0])
	# Render the actual travelling shot under the curtain, including its off-counter angles.
	var amos: Node3D
	if new_week:
		for cue in ["door_unlock", "door_open", "door_close"]:
			Sound.warm(cue)
		for syllable in Sound.SYLLABLES:
			Sound.warm("voice_trapper_%d" % syllable)
		var shot: Array = Intro.SHOTS[1]
		for t in [0.0, 0.5, 1.0]:
			var eye := (shot[3] as Vector3).lerp(shot[5], t)
			var aim := (shot[4] as Vector3).lerp(shot[6], t)
			poses.append([eye, Basis.looking_at(aim - eye), cine_cam.fov])
		amos = People.figure(People.FOLK["trapper"], "trapper")
		amos.position = Shop.CUSTOMER_SPOT
		add_child(amos)
		poses.append([SHOP_EYE, base, SHOP_FOV])
	var was := cine_cam.transform
	var was_fov := cine_cam.fov
	Outside.light_front(false)                                ## (drawn under the lights the player will have inside: the title's lights, from the
	Shop.light_front(shop["node"], false)                     ##  lane, make other shaders than the shop's own, which would then be built mid-turn)
	await get_tree().process_frame
	for i in poses.size():
		if not is_inside_tree():
			return
		var pose: Array = poses[i]
		cine_cam.transform = Transform3D(pose[1], pose[0])
		cine_cam.fov = float(pose[2])
		await RenderingServer.frame_post_draw
		if report.is_valid():
			report.call(float(i + 1) / float(poses.size()))
	if amos != null:
		amos.queue_free()
	cine_cam.transform = was
	cine_cam.fov = was_fov
	Outside.light_front(true)                                 ## and the title's own again
	Shop.light_front(shop["node"], true)

func _warm_behind_curtain() -> void:
	if OS.has_feature("web"):                                  ## the page's own loading screen stays up, its bar run on from the download by this
		var report := func(f: float) -> void: JavaScriptBridge.eval("window.gameLoadProgress && window.gameLoadProgress(%f)" % f)
		await _start_up(report)
		if not is_inside_tree():
			return
		await get_tree().process_frame
		JavaScriptBridge.eval("window.gameLoadDone && window.gameLoadDone()")        ## 100%: the title menu is under it, ready
		return
	var cur := ShopLoading.show_on(self)
	var curtain: CanvasLayer = cur["curtain"]
	var bg: ColorRect = cur["bg"]
	var word: Label = cur["word"]
	var fill: ColorRect = cur["fill"]
	await _start_up(func(f: float) -> void:
		fill.offset_right = ShopLoading.BAR_W * f
		word.text = "Loading %d%%" % roundi(f * 100.0))
	if not is_inside_tree():
		return
	await get_tree().process_frame
	var fade := create_tween()
	fade.tween_property(bg, "modulate:a", 0.0, 0.5)
	fade.tween_callback(curtain.queue_free)

## (Its figures stand T-posed on the porch and at the counter for a moment each, and its pieces on the mat: the curtain above hides
## them, as it hides the stalls.)
## `mode`: 0 everything, 1 only what the menu and the tutorial's first caller need, 2 everything else (after the late pack is mounted).
func _warm_up(report: Callable = Callable(), mode: int = 0, all_callers: bool = false) -> void:
	var view := SubViewport.new()
	view.size = Vector2i(64, 64)
	view.world_3d = get_viewport().find_world_3d()
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(view)
	var eye := Camera3D.new()
	view.add_child(eye)
	eye.current = true
	eye.transform = Transform3D(Basis.looking_at(Vector3(0, 1.1, -1.5) - Vector3(0, 1.62, 0.45)), Vector3(0, 1.62, 0.45))
	var porch := Camera3D.new()
	var people: Array = []
	for book: Dictionary in [People.FOLK, People.PASSERS, People.BUYERS, People.STORY, People.ROBBERS]:
		for id: String in book:
			if all_callers or mode == 0 or (mode == 1) == CORE_PEOPLE.has(id):
				people.append([book[id], id])
	var total := float(people.size())
	for kind: String in Items.KINDS:
		if mode != 0 and (mode == 1) != CORE_ITEMS.has(kind):
			continue
		total += float(maxi(1, (Items.kind_info(kind).get("variants", []) as Array).size()))
	var done := 0.0
	if Perf.on and mode != 2 and (OS.get_cmdline_user_args().has("--split") or (OS.has_feature("web") and bool(JavaScriptBridge.eval("location.search.indexOf('split') >= 0")))):   ## (a diagnosis: which part of the scene costs the first frame)
		await _first_frame_split()
	Perf.mark("warm-up: people start")
	for p: Array in people:                                  ## (every file asked for at once, read on worker threads where there are any)
		Prep._request("res://assets/people/%s.glb" % String(p[0].get("model", p[1])))
		Prep._request("res://assets/ui/portraits/%s.png" % String(p[1]))
	for kind: String in Items.KINDS:
		if mode != 0 and (mode == 1) != CORE_ITEMS.has(kind):
			continue
		for path: String in ["res://assets/items/%s.glb" % kind, "res://assets/items/%s_parts.glb" % kind]:
			Prep._request(path)
	for p: Array in people:
		if not is_inside_tree():
			return
		var path := "res://assets/people/%s.glb" % String(p[0].get("model", p[1]))
		if ResourceLoader.exists(path):
			_warm_keep.append(load(path))
		var portrait := "res://assets/ui/portraits/%s.png" % String(p[1])
		if ResourceLoader.exists(portrait):
			_warm_keep.append(load(portrait))
		var t_p := Perf.now()
		var f := People.figure(p[0], p[1])
		Perf.add("People.figure", t_p)
		var outside := people.find(p) % 2 == 0                 ## (and through the porch camera, as at the door)
		f.position = PORCH if outside else Vector3(0, 0, -1.5)
		add_child(f)
		if outside:
			People.set_layers(f, 2)
			if feed != null:
				feed.render_target_update_mode = SubViewport.UPDATE_ONCE
		var t_pf := Time.get_ticks_usec()
		await get_tree().process_frame
		if outside:
			await get_tree().process_frame                       ## (the porch picture takes a frame more)
		if Perf.on:
			print("[perf]     draw person %s: %.0f ms" % [p[1], float(Time.get_ticks_usec() - t_pf) / 1000.0])
		Perf.add("person total (figure+frames)", t_p)
		f.queue_free()
		Prep.warmed["person:" + String(p[1])] = true
		done += 1.0
		if report.is_valid():
			report.call(done / total)
	porch.free()
	Perf.mark("warm-up: people done, items start")
	var dice := RandomNumberGenerator.new()
	for kind: String in Items.KINDS:
		if mode != 0 and (mode == 1) != CORE_ITEMS.has(kind):
			continue
		var variants := maxi(1, (Items.kind_info(kind).get("variants", []) as Array).size())
		for v in variants:
			# A forced variant fixes authenticity. Include every damage clue in one draw.
			if not is_inside_tree():
				return
			var it := Items.make(kind, dice, 0.0, v, true)
			var t_i := Perf.now()
			var n := Models.build(it)
			Perf.add("Models.build", t_i)
			var t_a := Perf.now()
			Mechanism.attach(n, it)
			Perf.add("Mechanism.attach", t_a)
			var t_d := Perf.now()
			Dirt.prepare(n)
			Perf.add("Dirt.prepare", t_d)
			n.position = Shop.MAT + Vector3(0, -0.02, 0)         ## inside the counter's top (as _warm): drawn, never seen, even if the
			n.scale = Vector3.ONE * 0.02                         ## player is already in the shop on a slow machine while this runs
			add_child(n)
			var t_s := Perf.now()
			Dirt.show(n, it)
			Perf.add("Dirt.show", t_s)
			var t_f := Perf.now()
			await get_tree().process_frame
			Perf.add("item first-draw frame", t_f)
			if Perf.on:
				print("[perf]     draw %s v%d: %.0f ms" % [kind, v, float(Time.get_ticks_usec() - t_f) / 1000.0])
			Perf.add("item total", t_i)
			n.queue_free()
			Prep.warmed["item:%s:%d" % [kind, v]] = true
			done += 1.0
			if report.is_valid():
				report.call(minf(done / total, 1.0))
		for path: String in ["res://assets/items/%s.glb" % kind, "res://assets/items/%s_parts.glb" % kind]:
			if ResourceLoader.exists(path):
				_warm_keep.append(load(path))
	view.queue_free()
	Perf.mark("warm-up: items done")
	Perf.report()
	if Perf.on and OS.get_cmdline_user_args().has("--perf-quit"):
		get_tree().quit()

## Behind the curtain until the second pack is here and its cast and antiques are drawn once (the web's two-pack build only).
func _late_gate() -> void:
	var cur := ShopLoading.show_on(self)
	var curtain: CanvasLayer = cur["curtain"]
	var word: Label = cur["word"]
	var fill: ColorRect = cur["fill"]
	var show := func(f: float) -> void:
		fill.offset_right = ShopLoading.BAR_W * f
		word.text = "Loading %d%%" % roundi(f * 100.0)
	var pack := LatePack.ensure(get_tree())
	while not pack.mounted:
		if pack.failed:
			word.text = "Trouble reaching the shop's stock... trying again"
			pack = LatePack.ensure(get_tree())
		else:
			show.call(pack.progress() * 0.4)
		if not is_inside_tree():
			return
		await get_tree().process_frame
	await _warm_up(func(f: float) -> void: show.call(0.4 + 0.6 * f), 2)
	late_warm = true
	if not is_inside_tree():
		return
	var fade := create_tween()
	fade.tween_property(cur["bg"], "modulate:a", 0.0, 0.4)
	fade.tween_callback(curtain.queue_free)
	await fade.finished

## If the second pack is here, starts its cast and antiques being prepared a stage at a time, quietly (no curtain over play).
func _late_begin() -> bool:
	if not tiered or late_warm:
		return true
	if not LatePack.ensure(get_tree()).mounted:
		return false
	late_warm = true
	prep_on = true
	prep.look_ahead_only = false
	prep.boot_rest()
	prep.plan(queue)
	return true

## Is the stock ready? (Always, but in the two-pack build: its second pack here, and every caller and antique prepared; only the copies' marks wait.)
func stock_ready(up_to: int = Prep.LATER) -> bool:
	return not tiered or (_late_begin() and prep.urgent_pending(up_to) == 0)

func _late_then(next: Callable) -> void:
	if _late_gating:
		return
	_late_gating = true
	await _late_gate()
	_late_gating = false
	if is_inside_tree():
		next.call()

## Hides everything under the game node a part at a time and brings each back in its own frame, printing what each frame cost.
func _first_frame_split() -> void:
	var parts: Array = []
	for c in get_children():
		if c is Node3D and (c as Node3D).visible:
			parts.append(c)
	var kids := {}
	for c: Node3D in parts:
		if c.name == "Shop" or c.name == "Outside":
			var k: Array = []
			for g in c.get_children():
				if g is Node3D and (g as Node3D).visible:
					k.append(g)
			kids[c] = k
	for c: Node3D in parts:
		c.visible = false
		for g: Node3D in kids.get(c, []):
			g.visible = false
	await get_tree().process_frame
	for c: Node3D in parts:
		var t := Time.get_ticks_usec()
		c.visible = true
		await get_tree().process_frame
		print("[perf]     first frame, %s: %.0f ms" % [c.name, float(Time.get_ticks_usec() - t) / 1000.0])
		for g: Node3D in kids.get(c, []):
			var t2 := Time.get_ticks_usec()
			g.visible = true
			await get_tree().process_frame
			var ms := float(Time.get_ticks_usec() - t2) / 1000.0
			if ms > 60.0:
				print("[perf]       %s/%s: %.0f ms" % [c.name, g.name, ms])

func _build_feed() -> void:
	feed = SubViewport.new()
	feed.size = Vector2i(384, 288)
	feed.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(feed)
	var c := Camera3D.new()
	c.fov = 56.0
	var eye := Vector3(PORCH.x + 0.5, 1.85, -4.35)          ## just under the porch roof's beam, beside the door
	c.transform = Transform3D(Basis.looking_at(PORCH + Vector3(0.0, 1.05, 0) - eye), eye)
	feed.add_child(c)
	c.current = true
	_build_monitor()

## The desk on your left behind the counter (Timberline's workbench) with the security monitor on it, its screen showing the porch
## camera. Look at it and the view zooms in to the screen; when someone rings, the view turns to it by itself.
## The monitor is a simple boxy CRT until its Meshy model arrives.
const DESK := Vector3(-1.0, 0.0, 0.24)      ## the monitor's spot on the counter's left wing
var monitor_screen := Vector3.ZERO           ## the middle of the screen, world space
var screen_mat: ShaderMaterial
func _build_monitor() -> void:
	var node: Node3D = shop["node"]
	## (the monitor and the bench sit on the counter's wings now: Shop builds them)
	var mon := Node3D.new()
	mon.name = "Monitor"
	var top := DESK + Vector3(0, Shop.COUNTER_TOP, 0)
	mon.position = top
	var to_eye := SHOP_EYE - top
	mon.rotation.y = atan2(to_eye.x, to_eye.z)             ## its screen faces you behind the counter
	node.add_child(mon)
	var tv := Shop._prop(mon, "shop/monitor", Vector3.ZERO, 0.0, 0.0, 1, Vector3(0.4, 0.0, 0.0))    ## the walnut CRT (Meshy)
	var place := CrtSet.fit(mon, tv)                       ## the old screen cut out; a bezel and a dark tube in its place
	var screen := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = CrtSet.SCREEN
	q.subdivide_width = 24                                 ## fine enough for the shader to bow the glass into a dome
	q.subdivide_depth = 18
	screen.mesh = q
	screen_mat = ShaderMaterial.new()
	screen_mat.shader = load("res://shaders/crt_screen.gdshader") as Shader
	screen_mat.set_shader_parameter("feed", feed.get_texture())
	screen_mat.set_shader_parameter("on", 0.0)
	screen.material_override = screen_mat
	screen_mat.set_shader_parameter("dome", CrtSet.DOME)
	screen.position = place
	mon.add_child(screen)
	monitor_screen = mon.position + mon.basis * screen.position

func _arrived() -> void:
	var info: Dictionary = visitor["info"]
	monitor_view = false                                 ## at the counter: the view turns to their face (short and smooth), the cursor comes free
	_zoom_dir = Vector3.ZERO
	_zoom_fov = false
	talk_focus = true
	figure.rotation = Vector3.ZERO                       ## face the counter
	if not People.play(figure, "idle") and not People.play(figure, "talk"):      ## no idle clip: a talking gesture that ends on a standing pose
		People.stop(figure)
		figure.set_meta("bob", true)
	if visitor["type"] == "robber":
		_robbery(info)
		return
	if visitor["type"] == "story":
		_story_arrived()
		return
	if visitor["type"] == "seller":
		item = visitor["piece"] if visitor.has("piece") else _roll_piece()
		var kind := String(item["kind"])
		_place_item()
		var belief := float(info["belief"]) * (float(item["value"]) if not item["fake"] else float(Items.kind_info(kind)["base"]) * 1.3)
		ask = maxi(5, roundi(belief * 1.25 / 5.0) * 5)
		item["floor"] = maxi(3, roundi(belief * float(info["floor"])))
		patience = int(info["patience"])
		var id: String = visitor["id"]
		var r := _rec(id)
		r["last_day"] = day
		var hello: String = visitor.get("hello", "")
		if hello == "" and not visitor.get("tutorial", false) and _ordinary(id, "greet"):
			hello = _frontier_line(id, "frontier_intro", item)
		if hello == "":
			if id == "trapper" and day > 1 and _ordinary(id, "greet") and not r.get("box_recalled", false):
				for receipt: Dictionary in purchases:
					if receipt.get("amos_box", false):
						hello = "Did that music box find a good home? My brother used to wind it every Christmas." if receipt["status"] == "sold" else "Still got my brother's music box? He'd wind it every Christmas."
						r["box_recalled"] = true
						break
			if hello == "":
				hello = _line(id, "greet")
		var text := "\"%s\"" % hello
		if not visitor.has("story") and not visitor.get("epilogue", false):
			if DialogueManager.dice(_ctx(id), id, "aside?").randf() < 0.5:     ## now and then, what's going on in town
				var aside := _frontier_line(id, "frontier_observe", item) if _ordinary(id, "aside") else ""
				if aside == "":
					aside = _try_line(id, "aside")
				if aside != "":
					text += "\n\"%s\"" % aside
			text += "\n\"%s\"" % _line(id, "ask")
		_say(info["name"], text)
		state = "talk"
		ui.show_seller_actions()
		if _free_slot() == Vector3.INF:                  ## say so before any haggling: nothing can be bought until a piece sells
			ui.toast("Your shelves are full: you can't buy until something sells.")
	else:
		_buyer_arrived(info)

func _place_item() -> void:
	if item_node != null:
		item_node.queue_free()
	pivot.basis = Basis(Vector3.UP, fx_rng.randf_range(-0.6, 0.6))
	rest_q = pivot.quaternion
	want_q = rest_q
	item_node = _prepared_node()
	if item_node == null:
		item_node = Models.build(item)
		Mechanism.attach(item_node, item)                ## the working insides (and the model fixed so they can move)
		Dirt.prepare(item_node)
	pivot.add_child(item_node)
	item_node.position = -Models.turn_center(item_node)
	if item.has("seller"):
		Condition.presoil(item)                          ## (a caller's piece: its dirt, tarnish and rust, as it will be on the bench)
	Dirt.show(item_node, item)
	Models.set_floor(item_node, MAT_TOP)
	_windup()
	if _lift_tw != null:
		_lift_tw.kill()                                  ## a piece still being set down mustn't carry this one to its height
	rest_h = Models.rest_height(item_node, MAT_TOP - Shop.MAT.y) - item_node.position.y
	pivot.position = Shop.MAT + Vector3(0, rest_h, 0)
	pivot.scale = Vector3.ONE * 0.01
	create_tween().tween_property(pivot, "scale", Vector3.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _leave(text: String, hurry: bool = false) -> void:
	if visitor.get("leaving", false):                    ## already on their way out: never send the same person off twice
		return
	## The first morning needs its music box, however the talk went (declined, or haggled until he gave up): Amos leaves it at
	## his lowest price rather than carry it home, and the purchase goes through as any other (tool roll included).
	if visitor.get("tutorial", false) and visitor["type"] == "seller" and not visitor.get("kept", false) and item_node != null and int(day_log["bought"]) == 0:
		visitor["kept"] = true
		var price := mini(int(item.get("floor", ask)), money)
		_buy(price)
		if int(day_log["bought"]) > 0:
			(visitor.get("parting", []) as Array).push_front("\"I'm not carrying it home again. $%d, and it's yours.\"" % price)
			return
	visitor["leaving"] = true
	if visitor.has("story") and story.where(String(visitor["story"])) == "offered":
		story.moved(String(visitor["story"]), "elsewhere", day)          ## not bought: it's sold down the road
	if visitor["type"] != "story" and (visitor["type"] != "robber" or visitor["id"] != "robber"):
		var it_name := String(item.get("name", "")) if visitor["type"] == "seller" else String(visitor.get("sold_name", ""))
		NpcMemory.end_visit(_rec(visitor["id"]), String(visitor.get("tx", "declined")), it_name, day)
	var info: Dictionary = visitor["info"]
	_say(info["name"], text)
	var parting: Array = visitor.get("parting", [])
	if not parting.is_empty():                           ## more to say on the way out: further pages of the same speech box
		var pages: Array = [[info["name"], text]]
		for line: String in parting:
			pages.append([info["name"], line])
		ui.say_pages(pages)
	ui.hide_actions()
	ui.hide_choices()
	state = "walking"
	if item_node != null and visitor["type"] == "seller":
		var n := item_node
		item_node = null
		create_tween().tween_property(pivot, "scale", Vector3.ONE * 0.01, 0.25).finished.connect(n.queue_free)
	_shop_view()
	var f := figure
	if f == null or not is_instance_valid(f):              ## nobody to walk out (a test bought straight off the mat)
		if not parting.is_empty():
			ui.stamp("NED'S TOOL ROLL", UiStyle.INK)
		item = {}
		_encounter_over()
		return
	var k := 0.5 if hurry else 1.0
	var tw := create_tween()
	if not hurry and cinematics:
		tw.pause()                                            ## they don't turn for the door until what they said has been read
		_resume_when_read(tw)
	if not parting.is_empty():                           ## the stamp comes once he has said it
		tw.tween_callback(func() -> void: ui.stamp("NED'S TOOL ROLL", UiStyle.INK))
	tw.tween_interval(1.2 * k)
	tw.tween_callback(func() -> void:
		People.play(f, "run" if hurry else "walk")
		_door(true, false))                             ## it swings while they cross the shop, so it's open before they get there
	_walk(tw, f, f.position, ROUTE_OUT, WALK_SPEED / k)                       ## back from the counter and along the aisle
	_walk(tw, f, ROUTE_OUT[-1], [INSIDE], WALK_SPEED / k)                     ## ...square to the doorway, and straight out
	tw.tween_callback(func() -> void: People.set_layers(f, 2))
	_walk(tw, f, INSIDE, [SILL, PORCH], WALK_SPEED * 1.2 / k)
	tw.tween_callback(func() -> void:
		_door(false)
		ui.fade_speech(2.0))
	## off the porch and onto the far side of the lane: the encounter is over here, so the next caller may already be on the way (they
	## pass on the lane, the near side theirs) while this one walks on out of sight
	var lane_out := LANE + Vector3(0, 0, -0.8)
	_walk(tw, f, PORCH, [lane_out], WALK_SPEED / k)
	tw.tween_callback(_leaving_lane.bind(f))
	_walk(tw, f, lane_out, [STREET + Vector3(0, 0, -0.8)], WALK_SPEED / k)
	tw.tween_callback(func() -> void:
		if is_instance_valid(f):
			f.queue_free())

## Lets `tw` go on once the last thing said has been read (Space, or a few seconds after it finished typing).
func _resume_when_read(tw: Tween) -> void:
	await get_tree().process_frame
	while tw.is_valid() and not ui.speech_read():
		await get_tree().process_frame
	if tw.is_valid():
		tw.play()

## A fake is found out (by your loupe, or by a buyer who won't touch it): whoever brought it in is remembered for it, once per object.
func _caught_fake(it: Dictionary) -> void:
	if it.get("caught", false) or not it.has("seller"):
		return
	it["caught"] = true
	_remember(String(it["seller"]), "fakes")

# ---- robbers -----------------------------------------------------------------------------------------------------------------------

func _robbery(info: Dictionary) -> void:
	state = "robbery"
	var id: String = visitor["id"]
	var line := ""
	if int(_rec(id)["robbed"]) > 0:
		line = _try_line(id, "repeat_demand")           ## he remembers the shop: the till, the alarm
	if line == "":
		line = _line(id, "demand")
	_say(info["name"], line)
	ui.show_robbery_actions()

## Give him what is in the till. Letting him in was the mistake, so it costs, but what it costs follows how the shop stands: in the first
## week a third of the till; after that more of it, and a shop with real money in the till loses all of it. The shelves stay yours, and
## the town sends buyers to help you back on your feet. (On a rent day the rent stays in the till if it was there.)
func rob_pay() -> void:
	var id: String = visitor["id"]
	_rec(id)["trust"] = 0
	var share := 0.35 if day <= RENT_EVERY else (0.6 if money < 500 else 1.0)
	var take := mini(money, maxi(mini(money, 40), roundi(float(money) * share / 5.0) * 5))
	var due := rent_for(day)
	if due > 0 and money >= due:                            ## on a rent day he can't take the rent itself: it costs, but doesn't end the game by itself
		take = mini(take, money - due)
	money -= take
	ui.cash(-take)
	day_log["spent"] += take
	day_log["robbed"] += take
	_remember(id, "robbed")
	town["robberies"] = int(town.get("robberies", 0)) + 1
	visitor["tx"] = "robbed"
	_standing(-2, "robbed")
	_relief_for_the_robbed()
	ui.toast("He took $%d from the till." % take if take > 0 else "He found the till holding only the rent, which was locked away. He left empty-handed.")
	_leave(_line(id, "paid", {"price": take}), true)

## Someone who has just lost money has buyers sent their way (the ones who want what is on the shelves), so there is a way back.
var _relief_buyers := 0
func _relief_for_the_robbed() -> void:
	_relief_buyers = 2
	_demand_calls = maxi(0, _demand_calls - 2)

## The alarm under the counter: he runs, but not with nothing. He grabs the best piece off the shelves on his way out (the one worth most),
## or, with the shelves bare, a handful from the till. Half the time the sheriff has him by morning (see _theft_news).
func rob_alarm() -> void:
	var id: String = visitor["id"]
	_rec(id)["trust"] = 0
	_remember(id, "robbed")
	town["robberies"] = int(town.get("robberies", 0)) + 1
	visitor["tx"] = "robbed"
	_standing(-1, "robbed")
	NpcMemory.set_flag(_rec(id), "alarm", day)
	if stock.is_empty():
		var grab := mini(money, 60)
		money -= grab
		ui.cash(-grab)
		day_log["spent"] += grab
		day_log["robbed"] += grab
		if grab > 0:
			_log_theft(grab, {})
			_relief_for_the_robbed()
			ui.toast("The alarm sent him running, but he swept $%d out of the till first." % grab)
		else:
			ui.toast("The alarm sent him running, empty-handed.")
		_leave(_line(id, "flee"), true)
		return
	var best: Dictionary = stock[0]
	for st: Dictionary in stock:
		if int(st["item"]["value"]) > int(best["item"]["value"]):
			best = st
	if best["node"] != null and is_instance_valid(best["node"]):
		(best["node"] as Node3D).queue_free()
	stock.erase(best)
	if suspended == best:
		suspended = {}
	_relayout_shelves()
	var lost: Dictionary = best.get("record", {})
	lost["status"] = "stolen"
	day_log["robbed"] += int(best["paid"])
	if best["item"].has("story"):
		story.moved(String(best["item"]["story"]), "stolen", day)
	_log_theft(0, best)
	ui.toast("He grabbed your %s off the shelf: worth about $%d." % [String(best["item"]["name"]).to_lower(), int(best["item"]["value"])])
	_leave("%s (The %s.)" % [_line(id, "grab"), String(best["item"]["name"]).to_lower()], true)

# ---- the sheriff and the thief ---------------------------------------------------------------------------------------------------------

## What the alarm lost you is written down; whether the sheriff gets him is settled by its own dice (the week's don't change).
func _log_theft(cash: int, st: Dictionary) -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = game_seed * 131 + day * 17 + int(town.get("robberies", 0))
	(town["thefts"] as Array).append({"day": day, "caught": dice.randf() < 0.5, "cash": cash, "item": st.get("item", {}), "paid": int(st.get("paid", 0)),
		"ri": purchases.find(st.get("record", {})) if not st.is_empty() else -1, "done": false})

## The morning after: if the sheriff has the thief he calls in after the second or third customer; if not, there is no word.
func _theft_news() -> void:
	var thefts: Array = town.get("thefts", [])
	for i in thefts.size():
		var t: Dictionary = thefts[i]
		if t.get("done", false) or int(t["day"]) >= day:
			continue
		if not t["caught"]:
			t["done"] = true
			get_tree().create_timer(6.0, false).timeout.connect(func() -> void:
				if state == "idle":
					ui.toast("No word yet on the man who robbed you."))
		elif not queue.any(func(q: Dictionary) -> bool: return q.get("enc", "") == "recovery"):
			queue.insert(mini(2, queue.size()), {"type": "story", "id": "sheriff", "enc": "recovery", "theft": i})
			day_total += 1

## Sheriff Reed brings back what was taken, or, for a piece of the Harlan estate, what the county owes you for it.
func _recovery_arrived() -> void:
	state = "story"
	var t: Dictionary = (town["thefts"] as Array)[int(visitor["theft"])]
	var it: Dictionary = t["item"]
	var say := ""
	if it.is_empty():
		money += int(t["cash"])
		day_log["earned"] += int(t["cash"])
		ui.cash(int(t["cash"]))
		Sound.play("till", -3.0)
		say = "\"Morning. We picked up the man who came at you yesterday, down at the pass. He still had the money on him.\"\n(He counts $%d back into the till.)" % int(t["cash"])
	elif it.has("story"):
		var comp := maxi(int(t["paid"]), roundi(float(it["value"]) * 0.8 / 5.0) * 5)
		money += comp
		day_log["earned"] += comp
		ui.cash(comp)
		Sound.play("till", -3.0)
		var spec: Dictionary = Story.ITEMS[String(it["story"])]
		story.moved(String(it["story"]), "stolen", day, "sheriff", comp)
		story.gain(String(spec["source"]))                   ## (what it shows is in the sheriff's file, and in your notes)
		say = "\"We caught him, and we have your %s. But it turns out to be part of the Harlan estate, so it stays with me as evidence. I'm sorry.\"\n\"The county won't see you out of pocket: $%d.\"" % [String(it["name"]).to_lower(), comp]
		(purchases[int(t["ri"])] if int(t["ri"]) >= 0 and int(t["ri"]) < purchases.size() else {})["status"] = "sold"
	elif _restock(it, int(t["paid"]), int(t["ri"])):
		say = "\"Morning. We caught the man who came at you yesterday. He still had your %s in his coat. It's back on your shelf.\"" % String(it["name"]).to_lower()
	else:
		var comp2 := roundi(float(it["value"]) * 0.8 / 5.0) * 5
		money += comp2
		day_log["earned"] += comp2
		ui.cash(comp2)
		say = "\"We caught the man who came at you yesterday, but your shelves are full and the %s was damaged in the scuffle. The county pays $%d.\"" % [String(it["name"]).to_lower(), comp2]
	t["done"] = true
	_say(String(visitor["info"]["name"]), say)
	ui.show_story_actions([{"id": "bye", "label": "Thank you, Sheriff.", "kind": "go"}])

## A piece back on a shelf, rebuilt as a saved week rebuilds it.
func _restock(it: Dictionary, paid: int, ri: int) -> bool:
	var slot := _free_slot(paid)
	if slot == Vector3.INF:
		return false
	var node := Models.build(it)
	Mechanism.attach(node, it)
	Dirt.prepare(node)
	add_child(node)
	node.global_transform = _seat(node, slot)
	var rec: Dictionary = purchases[ri] if ri >= 0 and ri < purchases.size() else {}
	if not rec.is_empty():
		rec["status"] = "shelf"
	stock.append({"item": it, "paid": paid, "node": node, "slot": slot, "record": rec})
	Condition.ensure(it)
	_grime(node, it)
	_relayout_shelves()
	return true

func _end_day() -> void:
	if test_session:
		return
	if restoring:
		suspend_restore()
	visits.next_in = -1.0
	visits.answered()
	state = "day_end"
	ui.close_supplies()
	Sound.music("closing", 2.5)
	Sound.room(false)
	var due := rent_for(day)
	var paid := due > 0 and money >= due
	if paid:
		money -= due
		day_log["rent"] = due
		rent_paid_total += due
	accounts.append({"day": day, "spent": day_log["spent"], "earned": day_log["earned"], "profit": day_log["profit"], "robbed": day_log["robbed"],
		"bought": day_log["bought"], "sold": day_log["sold"], "money": money, "rent": int(day_log.get("rent", 0)), "equipment": int(day_log.get("equipment", 0)), "parts": int(day_log.get("parts", 0))})
	if cinematics:
		await _close_shot()
	var books := "Bought %d, sold %d.\nCash out $%d, cash in $%d%s.\nProfit on what you sold: $%d.\nIn the till at closing: $%d.   On the shelves: %d piece%s worth about $%d." % [
		day_log["bought"], day_log["sold"], day_log["spent"], day_log["earned"],
		(" (robbed of $%d)" % day_log["robbed"]) if day_log["robbed"] > 0 else "", day_log["profit"],
		money, stock.size(), "" if stock.size() == 1 else "s", _stock_value()]
	if int(day_log.get("equipment", 0)) > 0:
		books += "\nRestoration supplies: $%d (in the cash out)." % day_log["equipment"]
	if day == Story.LAST_DAY and not story.over():
		var c := story.conclude(day)
		if not c.is_empty():                             ## how the affair ends, whatever the till says
			var text := String(c["text"])
			if "paper_reopened" in story.state["mail"]:
				text += "\n\n" + String(Story.POST["paper_reopened"]["text"])
			ui.show_summary(String(c["title"]), text, "Close the ledger", func() -> void: _close_books(books, due, paid))
			return
	_close_books(books, due, paid)

## The day's books, once anything else about the day has been said: the rent, the endings, tomorrow.
func _close_books(books: String, due: int, paid: bool) -> void:
	if due > 0 and not paid:
		_ending(books, due)
		return
	if paid:
		books = "Rent paid: $%d.\n" % due + books
	if day == FINALE_DAY:
		_ending(books, due)
		return
	var page := day_log.duplicate()
	page.merge({"day": day, "money": money, "pieces": stock.size(), "stock_value": _stock_value(), "opinion": _standing_word(),
		"good": standing >= STANDING_GOOD, "rent_paid": due if paid else 0}, true)
	ui.show_closing(page, func() -> void:
		day += 1
		save_game()
		if cinematics:
			ui.veil_to(1.0, 0.5).finished.connect(_open_day)
		else:
			_start_day())

# ---- the day's opening and closing shots ---------------------------------------------------------------------------------------------
## Closing time: from the lane, the camera pulls slowly back from the shop front, the lights inside go down, the OPEN sign flickers
## off, and the picture fades to black. Opening time is the same in reverse at dawn: out of the dark, the sign comes on, the lights
## come up, and the camera moves in toward the door before you're back behind the counter.
var cinematics := true                     ## tests switch the shots off
var cine_cam: Camera3D
var amber: ShaderMaterial                  ## the Winter Amber overlay: eases off while you inspect
const SHOT_NEAR := [Vector3(-1.6, 1.6, -7.4), Vector3(-0.8, 1.5, -4.0)]      ## [eye, looking at]: close in on the door and window
const SHOT_FAR := [Vector3(-2.8, 2.5, -14.5), Vector3(-0.9, 1.8, -4.0)]      ## back across the lane: the shop, pines, the peaks behind

func _shot_pose(a: Array, b: Array, t: float) -> void:
	var eye: Vector3 = (a[0] as Vector3).lerp(b[0], t)
	var at: Vector3 = (a[1] as Vector3).lerp(b[1], t)
	cine_cam.transform = Transform3D(Basis.looking_at(at - eye), eye)

## Sets up a shot. `spread`: a frame apiece for each part (the visitor, the lights, the bars, the camera), so none of it lands in one
## hitch on the way into the pan; the camera goes over last, once everything it will look at is ready.
func _shot_begin(spread: bool = false) -> void:
	Outside.cast_pan(get_node("Outside"), fx_rng)         ## a fresh visitor beside the shop for each pan
	if spread:
		await get_tree().process_frame
	Outside.light_front(true)
	if spread:
		await get_tree().process_frame
	Shop.light_front(shop["node"], true)
	if spread:
		await get_tree().process_frame
	ui.set_cinema(true)
	if spread:
		await get_tree().process_frame
	cine_cam.current = true

func _shot_end() -> void:
	Outside.clear_pan(get_node("Outside"))
	cam.current = true
	Outside.light_front(false)
	Shop.light_front(shop["node"], false)
	ui.set_cinema(false)

## The sign flickers, then settles at `k` (0 off, 1 on).
func _sign_flicker(tw: Tween, k: float) -> void:
	var sign: Node3D = shop.get("sign")
	for v: float in [0.5, 0.05, 0.8, 0.1, k]:
		tw.tween_callback(func() -> void: Shop.set_sign(sign, v))
		tw.tween_interval(0.07)

func _close_shot() -> void:
	_shot_pose(SHOT_NEAR, SHOT_FAR, 0.0)
	await _shot_begin(cinematics)
	var move := create_tween()
	move.tween_method(func(t: float) -> void: _shot_pose(SHOT_NEAR, SHOT_FAR, t), 0.0, 1.0, 5.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	var beats := create_tween()
	beats.tween_interval(1.6)
	beats.tween_method(func(k: float) -> void: Shop.set_room_lights(shop["node"], k), 1.0, 0.15, 1.1)   ## the lights go down inside
	_sign_flicker(beats, 0.0)
	beats.tween_interval(0.5)
	beats.tween_callback(func() -> void: ui.veil_to(1.0, 1.8))
	await move.finished
	_shot_end()
	ui.veil_to(0.88, 0.3)                                   ## the summary reads over the dark

func _open_day(straight := false) -> void:
	ui.veil_to(1.0, 0.0)
	if Sound.current() == "":
		Sound.music("title", 1.0)                         ## the first morning (or after the closing piece has ended): the title under the shot
	Sound.room(false)
	_night = false
	_night_work = 0.0
	_night_rolled = false
	game_hour = 8.0
	_push_light(true)
	Shop.set_sign(shop.get("sign"), 0.0)
	if straight:
		Shop.set_room_lights(shop["node"], 1.0)
		cam.current = true
		ui.set_cinema(false)
		await get_tree().process_frame                  ## (a frame to settle behind the dark, then the shop fades in)
		ui.veil_to(0.0, 0.8)
		_start_day()
		return
	Shop.set_room_lights(shop["node"], 0.15)
	_shot_pose(SHOT_FAR, SHOT_NEAR, 0.0)
	await _shot_begin(cinematics)
	var move := create_tween()
	move.tween_method(func(t: float) -> void: _shot_pose(SHOT_FAR, SHOT_NEAR, t), 0.0, 1.0, 4.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	ui.veil_to(0.0, 1.4)
	var beats := create_tween()
	beats.tween_interval(1.5)
	_sign_flicker(beats, 1.0)
	beats.tween_method(func(k: float) -> void: Shop.set_room_lights(shop["node"], k), 0.15, 1.0, 0.8)
	beats.tween_interval(0.5)
	beats.tween_callback(func() -> void: ui.veil_to(1.0, 0.6))
	await move.finished
	_shot_end()
	ui.veil_to(0.0, 0.6)
	_start_day()

# ---- saving: the week is kept between days (user://, the browser's own storage on the web) ---------------------------------------

const SAVE_PATH := WeekFile.PATH
const SAVE_VERSION := 2                    ## 2: the dialogue's memory in each record, the town's events, rent every week
## What a save holds, with the values a new week starts from: an older save missing a field gets it from here.
const SAVE_DEFAULTS := {"version": 2, "day": 1, "rent_paid_total": 0, "ending": "", "money": START_MONEY, "standing": STANDING_START, "week_profit": 0, "rep": {}, "town": {},
	"purchases": [], "accounts": [], "tutorial": -1, "seed": DEFAULT_SEED, "rng_state": 0, "stock": []}

func has_save() -> bool:
	return WeekFile.exists()

## The day a saved week would continue from (0 if none or unreadable).
func saved_day() -> int:
	return WeekFile.day()

func delete_save() -> void:
	if test_session:
		return
	if has_save():
		var dir := DirAccess.open("user://")
		if dir != null:
			dir.remove(SAVE_PATH.get_file())

## Keeps the week as it stands between days: the money and the town, every caller's memory, the ledger, the shelves, and the dice
## (so tomorrow's callers are the same ones they'd have been). Only in real play: tests and the simulation never touch it.
func save_game() -> void:
	if not cinematics:
		return
	_write_save(_save_data())

## The week as it stands, ready to be written.
func _save_data() -> Dictionary:
	if restoring:
		_keep_dirt(restore_st)
	var shelf: Array = []
	for st: Dictionary in stock:
		shelf.append({"item": st["item"], "paid": st["paid"], "record": purchases.find(st.get("record", {}))})
	var data := {"version": SAVE_VERSION, "day": day, "money": money, "standing": standing, "week_profit": week_profit, "rep": rep,
		"town": town, "purchases": purchases, "accounts": accounts, "tutorial": tutorial, "seed": game_seed, "rng_state": rng.state,
		"stock": shelf, "ledger_seen": ledger_seen.duplicate(true), "rent_paid_total": rent_paid_total, "ending": ending, "tools": tools_owned, "craft": craft.to_save(),
		"suspended": stock.find(suspended) if not suspended.is_empty() else -1, "bench_lamp": bench_lamp, "story": story.state.duplicate(true), "hints": hints.duplicate(true), "lessons": lessons.duplicate(), "marks": marks.duplicate(), "hour": game_hour, "night": _night}
	return data

func _write_save(data: Dictionary) -> bool:
	if test_session:
		return false
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f == null:
		push_warning("couldn't save the week: %s" % FileAccess.get_open_error())
		return false
	f.store_var(data)
	f.close()
	return true

var _morning := {}                         ## the week as this morning found it, before the day's callers were drawn

func _read_save() -> Dictionary:
	return WeekFile.read()

## Fills in what an older save didn't have (and refuses one from a newer game than this).
static func migrate(d: Dictionary) -> Dictionary:
	if int(d.get("version", 0)) > SAVE_VERSION:
		return {}
	var out := d.duplicate(true)
	out.merge(SAVE_DEFAULTS.duplicate(true), false)
	for b: Dictionary in out["purchases"]:
		b.merge({"kind": "", "findings": [], "status": "shelf"}, false)
	for id: String in (out["rep"] as Dictionary).keys():
		NpcMemory.merge(out["rep"][id])                  ## a version-1 caller gets the dialogue's memory, empty: they carry on from here
	(out["town"] as Dictionary).merge(TOWN_DEFAULT.duplicate(true), false)
	if int(d.get("version", 1)) < 2 and int(out["day"]) > RENT_DAY:
		out["rent_paid_total"] = RENT                    ## a version-1 week that got past day 7 had paid the first rent
	out["version"] = SAVE_VERSION
	return out

## Continues a saved week from the start of its next day.
func load_game() -> bool:
	var d := migrate(_read_save())
	if d.is_empty():
		return false
	if tutor != null:
		tutor.drop()                                          ## the loaded morning starts its own, if it has one
	day = int(d["day"])
	money = int(d["money"])
	standing = int(d["standing"])
	week_profit = int(d["week_profit"])
	rep = d["rep"]
	for id: String in rep.keys():
		_rec(id)                                              ## each caller's record gets any fields it was saved without
	town = d["town"]
	town.merge(TOWN_DEFAULT.duplicate(true), false)
	rent_paid_total = int(d["rent_paid_total"])
	craft = Craft.new()                                       ## an older week keeps every tool it had, bought ones too
	tools_owned = (d.get("tools", [] if d.has("craft") else BASE_TOOLS) as Array).duplicate()
	craft.from_save(d.get("craft", {}), tools_owned)
	_equip()
	ending = String(d["ending"])
	purchases = d["purchases"]
	ledger_seen = (d.get("ledger_seen", {}) as Dictionary).duplicate(true)
	for entry: Dictionary in d["stock"]:
		var antique: Dictionary = entry["item"]
		_record_ledger_variant(antique)
		var record_index := int(entry.get("record", -1))
		if record_index >= 0 and record_index < purchases.size():
			var record: Dictionary = purchases[record_index]
			if String(record.get("kind", "")) == "":
				record["kind"] = antique.get("kind", "")
			record["ledger_variant"] = ledger_variant(antique)
	accounts = d["accounts"]
	tutorial = int(d["tutorial"])
	story.load_state((d.get("story", {}) as Dictionary).duplicate(true), day)
	hints = (d.get("hints", {"off": true, "seen": []}) as Dictionary).duplicate(true)      ## an older week isn't walked through anything
	lessons = (d.get("lessons", craft.seen) as Array).duplicate()                          ## tools already used need no lesson
	if day == 1 and "bench" in lessons and not "soft_brush" in lessons and tools_owned == ["soft_brush", "cloth"]:
		lessons.erase("bench") # Older test builds marked the starter tour complete.

	bench_lamp = bool(d.get("bench_lamp", false))
	Shop.set_work_lamp(shop["node"], bench_lamp)
	marks = (d.get("marks", {}) as Dictionary).duplicate()
	marks.erase("_lids")
	_resume_hour = float(d.get("hour", -1.0)) if not bool(d.get("night", false)) else -1.0      ## (a saved afternoon is the sky it was)
	game_seed = int(d["seed"])
	rng.seed = game_seed
	rng.state = int(d["rng_state"])
	events = TownEvents.new(game_seed)
	_shown_stock_reset()
	for e: Dictionary in d["stock"]:
		var slot := _free_slot(int(e["paid"]))
		if slot == Vector3.INF:
			break
		var node := Models.build(e["item"])
		Mechanism.attach(node, e["item"])
		Dirt.prepare(node)
		add_child(node)
		node.global_transform = _seat(node, slot)
		var ri := int(e.get("record", -1))
		stock.append({"item": e["item"], "paid": int(e["paid"]), "node": node, "slot": slot, "record": purchases[ri] if ri >= 0 and ri < purchases.size() else {}})
		Condition.ensure(e["item"])
		_grime(node, e["item"])
	_relayout_shelves(false)
	var si := int(d.get("suspended", -1))
	suspended = stock[si] if si >= 0 and si < stock.size() else {}
	return true

## Clears the shelves (before a saved week's pieces go back on them).
func _shown_stock_reset() -> void:
	for st: Dictionary in stock:
		if st["node"] != null and is_instance_valid(st["node"]):
			(st["node"] as Node3D).queue_free()
	stock.clear()

## How the town speaks of the shop.
func _standing_word() -> String:
	if standing >= 80:
		return "trusted"
	if standing >= STANDING_GOOD:
		return "well liked"
	if standing >= 45:
		return "fair"
	if standing >= 30:
		return "doubtful"
	return "a crook"

## Rent day's close: one of three endings.
func _ending(books: String, due: int) -> void:
	var page := day_log.duplicate()
	page.merge({"day": day, "money": money, "pieces": stock.size(), "stock_value": _stock_value(), "opinion": _standing_word(),
		"good": standing >= STANDING_GOOD, "rent_paid": int(day_log.get("rent", 0))}, true)
	var week := "So far: profit on sales $%d, rent paid $%d." % [week_profit, rent_paid_total]
	if money < due and day_log.get("rent", 0) == 0:
		state = "over"
		delete_save()
		ending = "The Last Customer"
		Sound.music("ending_bad", 1.5)
		page.merge({"title": ending, "button": "Try again", "story": "The rent was $%d and you had $%d. In the morning the landlord changes the locks and nails up a notice: PREMISES VACATED. The bell over the door rings for the last time.\n%s" % [due, money, week]})
		ui.show_closing(page, _restart)
		return
	var keep_on := func() -> void:                       ## the winter goes on: the shop stays open, the rent keeps coming
		day += 1
		state = "day_end"
		save_game()
		if cinematics:
			ui.veil_to(1.0, 0.5).finished.connect(_open_day)
		else:
			_start_day()
	Sound.music("ending_good", 1.5)
	var tale := "Three weeks, three rents paid. People stop you in the street to ask what you've found this week. Worth a Fortune belongs to Pinecrest now."
	ending = "A Place in Town"
	if standing < STANDING_GOOD:
		ending = "Open for Business"
		tale = "Three weeks, three rents paid. The shop stays open, for now. The town hasn't made up its mind about you."
	page.merge({"title": ending, "button": "Keep the shop open", "story": "%s\n%s" % [tale, week]})
	ui.show_closing(page, keep_on)

func _restart() -> void:
	get_tree().change_scene_to_file("res://title.tscn")

func _stock_value() -> int:
	var v := 0
	for s: Dictionary in stock:
		v += int(s["item"]["value"])
	return v

# ---- inspecting --------------------------------------------------------------------------------------------------------------------

func start_inspect() -> void:
	if not tutor.allows("inspect"):
		return
	if item.is_empty():
		return
	state = "inspect"
	_record_ledger_variant(item)
	zoom = inspect_distance()
	_lift(HELD_H)
	ui.show_inspect(item)

func stop_inspect() -> void:
	if not tutor.allows("putdown"):
		return
	state = "talk"
	want_q = rest_q
	_lift(rest_h)
	_shop_view()
	ui.show_seller_actions()

const INSPECT_FILL := 0.27                 ## as BENCH_FILL, for a piece held up to look at

## How far from the eye the piece on the mat is first held, by its size. (The wheel brings it nearer, as before.)
func inspect_distance() -> float:
	if item_node == null or not is_instance_valid(item_node):
		return 0.75
	return clampf(reach_of(item_node) / (2.0 * tan(deg_to_rad(INSPECT_FOV) * 0.5) * INSPECT_FILL), 0.5, 1.0)

## Raises the object off the mat to look at it, or sets it back down.
func _lift(h: float) -> void:
	if _lift_tw != null:
		_lift_tw.kill()
	_lift_tw = create_tween()
	_lift_tw.tween_property(pivot, "position", Shop.MAT + Vector3(0, h, 0), 0.35).set_trans(Tween.TRANS_SINE)

## The turn buttons and keys: a quarter turn left or right (around the vertical), tip it toward or away from you, turn it over, or put it back as it was.
func turn_item(how: String) -> void:
	var right := cam.global_transform.basis.x
	match how:
		"left":
			want_q = Quaternion(Vector3.UP, -PI * 0.5) * want_q
		"right":
			want_q = Quaternion(Vector3.UP, PI * 0.5) * want_q
		"tip_up":
			want_q = Quaternion(right, -PI * 0.5) * want_q
		"tip_down":
			want_q = Quaternion(right, PI * 0.5) * want_q
		"flip":
			want_q = Quaternion(right, PI) * want_q
		"reset":
			want_q = rest_q
			zoom = inspect_distance()
	want_q = want_q.normalized()

## Back to the view from behind the counter. The camera eases there by itself (_view, every frame); `instant` puts it there at once.
func _shop_view(instant: bool = false) -> void:
	if instant:
		cam.transform = Transform3D(Basis.looking_at(SHOP_LOOK - SHOP_EYE), SHOP_EYE)
		cam.fov = SHOP_FOV

## The view from behind the counter, each frame: the counter view turned by the player's look-around, or, while a customer is talking,
## turned to their face with a little zoom.
var _amos_window_cue := false
var _cue_seen := false                    ## the camera has swung to Amos through the window
var _cue_now := 0.0

## The pan to Amos through the window is over (or he is nearly at the door): only then does the tour say anything else.
func cue_over() -> bool:
	if not _amos_window_cue or state != "walking":
		return true
	if _cue_seen and _cue_now <= 0.05:
		return true
	return is_instance_valid(figure) and figure.global_position.distance_to(PORCH) < 3.0
var at_monitor := false                    ## the view is leaning in on the porch camera's monitor
var monitor_view := false                  ## ...because the player asked: nothing turns the view to the monitor by itself any more
var _before_monitor := Vector2.ZERO        ## where the player was looking when it was opened, to go back to
var _zoom_fov := false                     ## Z is held about the shop: the view is narrowed (and, with a free cursor, turned to the spot)
const ZOOM_FOV := 0.42                     ## holding Z, the view takes in this much of what it did
const ZOOM_PULL := 0.95                    ## ...turned this far toward the spot (a free cursor), so a thing near the edge comes to the middle
var _zoom_dir := Vector3.ZERO              ## what Z was pressed over (zero: not zoomed)
var _zoom_state := ""                      ## what you were facing when Z went down ("": it is up)

## Holding Z about the shop: a closer look at whatever the mouse was over as it went down. It stays on that spot, so the mouse is
## free to point and click there; let go to step back. Not while examining a piece (Z is the glass there), nor at the bench.
func _zoom_frame() -> void:
	if not Input.is_key_pressed(KEY_Z):
		_zoom_dir = Vector3.ZERO
		_zoom_state = ""
		_zoom_fov = false
	elif not (state in VIEW_STATES and not at_bench and not restoring and walk_t <= 0.0 and not ui.reading()):
		_zoom_dir = Vector3.ZERO
		_zoom_fov = false
	elif _zoom_state == "":
		_zoom_state = "talk" if talk_focus else "shop"
		_zoom_fov = true
		if free_look or Touch.on:
			_zoom_dir = Vector3.ZERO                           ## the ring (or a finger's view) is at the middle: the lens narrows on it
		else:
			_zoom_dir = cam.project_ray_normal(get_viewport().get_mouse_position())      ## the cursor, in the viewport's own coordinates
	elif talk_focus and _zoom_state != "talk":
		_zoom_dir = Vector3.ZERO                               ## someone is speaking to you: look at them (press Z again to look away)
		_zoom_fov = false
	else:
		_zoom_fov = true                                       ## (held: the lens stays narrowed)

func _view(delta: float) -> void:
	at_monitor = false
	var base := Basis.looking_at(SHOP_LOOK - SHOP_EYE)
	var want := Basis(Vector3.UP, look_yaw) * base * Basis(Vector3.RIGHT, look_pitch)
	var fov := SHOP_FOV
	var rate := LOOK_EASE
	var eye := SHOP_EYE
	var to_mon := (monitor_screen - SHOP_EYE).normalized()
	var near_monitor := false
	if monitor_screen != Vector3.ZERO and not monitor_view and tutor.allows("monitor"):
		var f := (monitor_screen - SHOP_EYE).normalized()
		var bf := -base.z
		var mon_yaw := atan2(-f.x, -f.z) - atan2(-bf.x, -bf.z)
		near_monitor = (-want.z).angle_to(to_mon) < MONITOR_SNAP or look_yaw > mon_yaw - 0.1      ## on it, or turned on past it to the left: the monitor stays zoomed
	if (monitor_view or near_monitor) and not restoring and not at_bench and walk_t <= 0.0 and not talk_focus and monitor_screen != Vector3.ZERO:
		# the monitor, because it was asked for: lean in and zoom until its screen fills the middle of the view
		eye = SHOP_EYE + to_mon * maxf(0.0, SHOP_EYE.distance_to(monitor_screen) - 0.9)    ## near enough to read, the whole set in view
		want = Basis.looking_at(monitor_screen - Vector3(0, 0.045, 0) - eye)    ## a little low, so the screen sits above the speech box
		fov = MONITOR_FOV
		rate = TALK_EASE
		at_monitor = true
		if near_monitor and state == "at_door" and not door_engaged:        ## looking at them is answering
			answer_door()
	elif at_bench and browsing != "":
		var view := _browse_view(browsing)
		eye = view[0]
		want = Basis.looking_at(view[1] - eye)
		fov = 46.0 if browsing != "case" or (view[0] as Vector3).distance_to(view[1]) > 1.1 else 40.0
		rate = TALK_EASE
	elif at_bench:
		# at the workstation: leaning in over the piece, or standing before the bench, looking about
		var toward := (BENCH_SPOT - Shop.WORK_EYE).normalized()
		eye = bench_work_eye() if restoring else Shop.WORK_EYE + toward * BENCH_LEAN     ## working on a piece: from above; standing at the bench: as before
		want = Basis.looking_at(BENCH_SPOT + Vector3(0, BENCH_AIM, 0) - eye)
		if not restoring:
			want = Basis(Vector3.UP, bench_yaw) * want * Basis(Vector3.RIGHT, bench_pitch)
		fov = BENCH_FOV
		rate = TALK_EASE
	elif talk_focus and figure != null and is_instance_valid(figure) and figure.global_position.z > -3.9:
		var info: Dictionary = visitor.get("info", {})
		var face := figure.global_position + Vector3(0, float(info.get("height", 1.7)) * 0.9 - 0.08, 0)
		if Touch.phone:                                       ## a phone's short screen: a little lower and wider, so the face sits high
			face.y -= 0.3                                     ## and the piece and the mat show above the conversation along the bottom
		want = Basis.looking_at(face - SHOP_EYE)
		fov = SHOP_FOV * TALK_FOV_SCALE * (1.1 if Touch.phone else 1.0)
		rate = TALK_EASE
	_cue_now = 0.0
	if _amos_window_cue and state == "walking" and tutor.active() and not monitor_view and is_instance_valid(figure):
		var amos := figure.global_position + Vector3.UP * 1.4
		var through_window := (Shop.FRONT_WALL_Z - eye.z) / (amos.z - eye.z)
		var window_x := lerpf(eye.x, amos.x, through_window)
		var frame := Shop.FRONT_WINDOW
		var edge := minf(window_x - frame.position.x, frame.end.x - window_x)
		var cue := smoothstep(0.02, 0.34, edge)
		_cue_now = cue
		if cue > 0.05:
			_cue_seen = true
		if cue > 0.0:
			var toward := (amos - eye).normalized()
			want = want.slerp(Basis.looking_at(toward), cue)
			eye += toward * (0.9 * cue)
			fov = lerpf(fov, SHOP_FOV * 0.60, cue)
			rate = TALK_EASE
	_zoom_frame()
	if _zoom_fov and not (_amos_window_cue and state == "walking" and tutor.active()):
		if _zoom_dir != Vector3.ZERO:                      ## a free cursor: turned toward what it was on when Z went down
			var ahead := (-want.z).normalized()
			want = Basis.looking_at(ahead.slerp(_zoom_dir, ZOOM_PULL))
		fov *= ZOOM_FOV                                    ## (captured: the ring is at the middle already, so only the lens narrows)
		rate = TALK_EASE
	var walking := walk_t > 0.0 and walk_t < 1.0 or at_bench != (walk_t >= 1.0)
	var move := 1.0 - exp(-rate * delta)
	if walking:                                           ## on foot: along the way round the counter, never through it
		eye = _walk_point(smoothstep(0.0, 1.0, walk_t))
		rate = TRAVEL_EASE
		move = 1.0 - exp(-16.0 * delta)
		fov = SHOP_FOV
	var k := 1.0 - exp(-rate * delta)
	var turn := k
	if rate == LOOK_EASE and (free_look or _look_dragging) and cam.global_transform.basis.get_rotation_quaternion().angle_to(want.get_rotation_quaternion()) < 0.35:
		turn = 1.0                                         ## the mouse turns the view exactly as it moves: no lag behind it (only the bigger moves, to or from the monitor or a person, glide)
	cam.transform = Transform3D(cam.transform.basis.slerp(want.orthonormalized(), turn).orthonormalized(), cam.position.lerp(eye, move))
	cam.fov = lerpf(cam.fov, fov, k)

## True once the camera has been still a moment: the tutorial points at things only then (not at where they were a moment ago).
var _still_t := 0.0
var _last_q := Quaternion.IDENTITY
var _last_pos := Vector3.ZERO
var _last_fov := 0.0
func view_settled() -> bool:
	return _still_t >= 0.2

func _track_settle(delta: float) -> void:
	var q := cam.global_transform.basis.get_rotation_quaternion()
	var moved := q.angle_to(_last_q) > 0.0012 or cam.global_position.distance_to(_last_pos) > 0.002 or absf(cam.fov - _last_fov) > 0.04
	_still_t = 0.0 if moved else _still_t + delta
	_last_q = q
	_last_pos = cam.global_position
	_last_fov = cam.fov

func _process(delta: float) -> void:
	_free_look_frame(delta)
	if _look_dragging and state == "idle" and looking_at_bench() and tutor.allows("bench"):
		to_bench()                                         ## dragging the view round to the workbench walks over to it
	_clock_frame(delta)
	_night_frame(delta)
	_track_settle(delta)
	if amber != null:
		var k: float = amber.get_shader_parameter("inspection")
		amber.set_shader_parameter("inspection", move_toward(k, 1.0 if state in ["inspect", "haggle"] else 0.0, delta * 2.5))
	if _reply and (state != "haggle" or not ui._speech.visible):
		_reply = false
		if state == "haggle":
			ui.show_haggle(item, ask, patience)
	if _reply and figure != null and is_instance_valid(figure):
		var info: Dictionary = visitor.get("info", {})
		var face := figure.global_position + Vector3(0, float(info.get("height", 1.7)) * 0.9 - 0.08, 0)
		if Touch.phone:
			face.y -= 0.3
		var k := 1.0 - exp(-TALK_EASE * delta)
		var look := Basis.looking_at(face - SHOP_EYE).orthonormalized()
		cam.transform = Transform3D(cam.transform.basis.slerp(look, k).orthonormalized(), cam.position.lerp(SHOP_EYE, k))
		cam.fov = lerpf(cam.fov, SHOP_FOV * TALK_FOV_SCALE * (1.1 if Touch.phone else 1.0), k)
	elif state == "inspect" or state == "haggle":
		var dir := Vector3(0, 0.55, 0.85).normalized()
		var target := pivot.global_position
		if state == "inspect":                                ## framed to its size, lids and all
			zoom = lerpf(zoom, inspect_distance(), clampf(delta * 2.0, 0.0, 1.0))
		var want := Transform3D(Basis.looking_at(-dir), target + dir * zoom)
		var seen := _focus_view(delta, want)
		cam.transform = cam.transform.interpolate_with(seen[0], clampf(delta * (14.0 if focus_k > 0.0 else 8.0), 0.0, 1.0))
		cam.fov = lerpf(cam.fov, seen[1], clampf(delta * (14.0 if focus_k > 0.0 else 8.0), 0.0, 1.0))
	elif state in VIEW_STATES:
		var keys := Vector2(float(Input.is_key_pressed(KEY_RIGHT) or Input.is_key_pressed(KEY_D)) - float(Input.is_key_pressed(KEY_LEFT) or Input.is_key_pressed(KEY_A)),
			float(Input.is_key_pressed(KEY_UP) or Input.is_key_pressed(KEY_W)) - float(Input.is_key_pressed(KEY_DOWN) or Input.is_key_pressed(KEY_S)))
		if restoring:
			if keys != Vector2.ZERO:
				_turn_bench(Vector2(keys.x, -keys.y) * 260.0 * delta)          ## the keys turn the piece, not the view
		elif keys != Vector2.ZERO:
			_look(-keys.x * 1.4 * delta, keys.y * 1.0 * delta)
		walk_t = move_toward(walk_t, 1.0 if at_bench else 0.0, delta / WALK_TIME)
		_view(delta)
		_bench_offer()
	if browsing != "" and not _fetching:
		browse_over = piece_at(_browse_mouse) if get_viewport().gui_get_hovered_control() == null else {}
	if restoring:
		_bench_frame()
	_till_frame(delta)
	if browsing != "" and _case_light == null:
		_case_light = OmniLight3D.new()
		_case_light.light_color = Color(1.0, 0.88, 0.7)
		_case_light.set_meta("own", true)
		add_child(_case_light)
	if _case_light != null:
		_case_light.visible = browsing != ""
		if browsing != "":
			var seen := _browse_view(browsing)
			var in_case := browsing == "case"
			_case_light.omni_range = 1.5 if in_case else 2.6
			_case_light.light_energy = 0.4 if in_case else 2.0
			_case_light.position = (seen[0] as Vector3).lerp(seen[1], 0.45 if in_case else 0.55) + Vector3(0, 0.08 if in_case else 0.35, 0)
	_visits_frame(delta)
	_case_frame()
	_lesson_frame()
	_clear_of_rail(delta)
	_hint_frame(delta)
	_stroke_t -= delta
	if bench_tools != null:
		bench_tools.update(delta, _tool_aim())
	if pivot != null:
		pivot.quaternion = pivot.quaternion.slerp(want_q, clampf(delta * 12.0, 0.0, 1.0))
	if state == "inspect":
		_examine_hint()
	_inspect_frame(delta)
	if figure != null and is_instance_valid(figure) and figure.has_meta("bob") and state in ["talk", "inspect", "haggle", "sell", "story"]:
		figure.position.y = absf(sin(Time.get_ticks_msec() * 0.002)) * 0.01          ## a little breathing bob

## A customer's line in the speech panel; the figure gestures while saying it (when its model has a talking clip).
## The least the soft brush leaves, as Dirt.rub counts it: a fixed amount of what came in. Dirt.rub takes it as a share of the dirt
## the piece had when its cells were loaded, so it is divided by that, never by what is on it now (that moves as you brush).
func _brush_floor(it: Dictionary, d: Dirt) -> float:
	var came := float((it.get("cond0", {}) as Dictionary).get("dirt", d.amount))
	return minf(1.0, Restore.BRUSH_LEAVES * came / maxf(d.amount, 0.001))

func _say(who: String, text: String) -> void:
	ui.say(who, text)
	talk_focus = true                                     ## turn to them while they speak (the player can look away again)
	if figure != null and is_instance_valid(figure) and state != "walking":
		People.play(figure, "talk")

## The loupe, Expert's Eye and the inspection fill light, kept to the inspection: all of it goes the moment you put the piece down,
## make an offer or anything else takes you away.
func _inspect_frame(delta: float) -> void:
	var held := state == "inspect" and item_node != null and is_instance_valid(item_node)
	if not held:
		lens_up = false
		if eye_on:
			set_eye(false)
	if _inspect_light == null:
		_inspect_light = OmniLight3D.new()
		_inspect_light.light_color = Color(1.0, 0.94, 0.86)
		_inspect_light.omni_range = 1.6
		_inspect_light.light_energy = 0.0
		_inspect_light.position = Vector3(-0.18, 0.02, 0.0)
		cam.add_child(_inspect_light)
	_inspect_light.light_energy = move_toward(_inspect_light.light_energy, 0.25 if held else 0.0, delta * 2.0)
	_inspect_light.visible = _inspect_light.light_energy > 0.001
	if lens == null:
		lens = Loupe.new()
		eye = EyeOverlay.new()
		ui.add_overlay(eye)
		ui.add_overlay(lens)
	if lens_up:
		lens.progress = ui.loupe_progress
		lens.hold(cam, get_viewport().get_mouse_position())
	else:
		lens.put_away()
	ui.lens_up = lens_up
	if eye_on:
		_eye_frame()

func toggle_lens() -> void:
	if not lens_up and not tutor.allows("lens"):
		return
	if state != "inspect":
		return
	lens_up = not lens_up
	if lens_up:
		Sound.play("tool_pick", -14.0, 1.3)
	ui.lens_up = lens_up

## Expert's Eye on or off: the room's sound drops back while you concentrate.
func set_eye(on: bool) -> void:
	if on and not tutor.allows("eye"):
		return
	if on and state != "inspect":
		return
	eye_on = on
	if eye != null:
		eye.visible = on
		eye.thought = ""
		eye.marks = []
	Sound.hush(on)
	if on:
		Sound.play("concentrate", -8.0)

## One detail on the side facing you, picked out (the nearest to the mouse, never one already found), and the thought it brings.
func _eye_frame() -> void:
	var n := item_node
	var mp := get_viewport().get_mouse_position()
	var seen_pts: Array = []
	var hidden: Array = []
	for p: Dictionary in Expert.points(item):
		var at: Vector3 = ClueMount.at(n, p["clue"])
		if _in_sight(p["clue"]):
			seen_pts.append([cam.unproject_position(at), p["line"]])
			if p["way"] == InspectRules.COMBINED:             ## shown once, the glass can confirm it afterwards
				var spots: Array = item.get("spotted", [])
				if not p["id"] in spots:
					spots.append(p["id"])
					item["spotted"] = spots
		else:
			hidden.append(p)
	seen_pts.sort_custom(func(a: Array, b: Array) -> bool: return (a[0] as Vector2).distance_to(mp) < (b[0] as Vector2).distance_to(mp))
	eye.marks = seen_pts                                     ## every one in sight glints; the thought is about the nearest
	var box := screen_rect_of(n)
	eye.centre = box.get_center()
	eye.radius = maxf(box.size.length() * 0.62, 170.0)          ## the whole piece stays lit
	eye.thought = eye.marks[0][1] if not eye.marks.is_empty() else _eye_elsewhere(hidden)

## With nothing of Insight's in sight: whether to turn it, try the glass, or leave it (the owner's words).
func _eye_elsewhere(hidden: Array) -> String:
	var left: Array = item["clues"].filter(func(c: Dictionary) -> bool: return not c["id"] in item["found"])
	if left.is_empty():
		return "I've examined everything I can find."
	if not hidden.is_empty():
		return "I should examine the other side."
	var kind := String(item.get("kind", ""))
	if left.any(func(c: Dictionary) -> bool: return not c.get("ear_only", false) and InspectRules.way(kind, c) in [InspectRules.MAGNIFIER, InspectRules.COMBINED]):
		return "Some details may need a closer look."
	return "There's nothing else unusual here."

const REACH_PX := [26.0, 62.0]             ## how near the pointer must be, in pixels of a 720-high view: at least, at most
var _hover_id := ""                        ## the detail the pointer is on (kept while it stays near, so neighbours don't flicker)

## Is detail `c` on a side you can see this moment, with nothing in front of it?
func _in_sight(c: Dictionary) -> bool:
	var p := ClueMount.at(item_node, c)
	if cam.is_position_behind(p):
		return false
	var to := p - cam.global_position
	var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(cam.global_position, p - to.normalized() * 0.004))
	return hit.is_empty() or (hit["position"] as Vector3).distance_to(p) < 0.016

## The undiscovered detail at screen point `at`, whatever it takes to read it, or {}. The pointer must be on the piece; of the details
## in sight near it, the nearest (counted against how big each looks).
func _detail_at(at: Vector2) -> Dictionary:
	if item_node == null or not is_instance_valid(item_node):
		return {}
	var space := get_world_3d().direct_space_state
	var scale := get_viewport().get_visible_rect().size.y / 720.0
	var on_piece := false
	for off: Vector2 in [Vector2.ZERO, Vector2(16, 0), Vector2(-16, 0), Vector2(0, 16), Vector2(0, -16)]:
		var from := cam.project_ray_origin(at + off * scale)
		if not space.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + cam.project_ray_normal(at + off * scale) * 3.0)).is_empty():
			on_piece = true
			break
	if not on_piece:
		return {}
	var best := {}
	var near := 1.0
	for c: Dictionary in item["clues"]:
		if c["id"] in item["found"] or c.get("ear_only", false):    ## (a broken spring is heard, not seen)
			continue
		var p := ClueMount.at(item_node, c)
		if cam.is_position_behind(p):
			continue
		var sp := cam.unproject_position(p)
		var size := cam.unproject_position(p + cam.global_transform.basis.x * LOUPE_REACH).distance_to(sp)
		var reach := clampf(size, REACH_PX[0] * scale, REACH_PX[1] * scale)
		var d := sp.distance_to(at) / reach
		if c["id"] == _hover_id:
			d *= 0.75
		if d < near and _in_sight(c):
			near = d
			best = c
	return best

## The detail that can be examined at `at` with what is in hand right now, or {}.
func examinable(at: Vector2) -> Dictionary:
	var c := _detail_at(at)
	if c.is_empty() or not InspectRules.readable(String(item.get("kind", "")), c, lens_up, eye_on, c["id"] in item.get("spotted", [])):
		return {}
	return c

## What to say beside the pointer about detail `c`: "Examine" if a click will note it, "Look closer" if it wants the glass, "" if it
## is for a dealer's eye that isn't on it yet. Never what it is, nor whether it is right.
func guidance(c: Dictionary) -> String:
	if c.is_empty():
		return ""
	var kind := String(item.get("kind", ""))
	var spotted: bool = c["id"] in item.get("spotted", [])
	if InspectRules.readable(kind, c, lens_up, eye_on, spotted):
		return "Examine"
	match InspectRules.way(kind, c):
		InspectRules.MAGNIFIER:
			return "Look closer"
		InspectRules.COMBINED:
			return "Look closer" if spotted or eye_on else ""
	return ""

## Each frame the piece is held: the pointer's guidance. Nothing is ever noted by pointing.
func _examine_hint() -> void:
	var mp := get_viewport().get_mouse_position()
	var c := _detail_at(mp) if _focus.is_empty() and not dragging else {}
	_hover_id = String(c.get("id", ""))
	var word := guidance(c)
	if word == "" and not dragging and tutor.allows("part") and get_viewport().gui_get_hovered_control() == null:
		word = part_label(_part_at(mp))                        ## the moving parts name what a right click does
	ui.loupe_at = mp
	ui.loupe_on = word != ""
	ui.loupe_progress = 0.0
	ui.loupe_hint = word

## A click on the piece: notes the detail there, if the way it takes is being used.
func examine(at: Vector2) -> bool:
	if state != "inspect" or not _focus.is_empty() or not tutor.allows("examine"):
		return false
	var c := examinable(at)
	if c.is_empty():
		return false
	var id := String(c["id"])
	item["found"].append(id)
	ui.found_clue(c)
	if visitor.get("id", "") == "kid" and id in Items.MARK_IDS and not c.get("fake", false) and not visitor.get("taught", false):
		visitor["taught"] = true                             ## he watches you find it, and learns what a maker's mark is
		_remember("kid", "taught_marks")
	if c.get("fake", false):
		_caught_fake(item)
	ui.refresh_inspect(item)
	ui.highlight_estimate()
	return true

## Something new has been found (it is already in the piece's notes): a sound, a thought, and for a detail that matters a look at it
## closer. The camera doesn't move from where it is: it turns to the place and narrows, then goes back, so it can't go through anything.
var _testing := false                      ## a mechanism is being tested: what it shows is a quiet note, not a discovery
func discovered(c: Dictionary) -> void:
	if _testing:
		Sound.play("clue_low", -16.0)                        ## (no sharp chime: the test's own sound was the news; the thought is said by _tried_it)
		return
	var kind := Expert.category(c)
	var slight: bool = kind in ["Wear and damage", "Mechanism"] or c.get("damage", false)
	Sound.play("clue_low" if kind in ["Previous repair", "Construction", "Serial numbers", "Wear and damage"] else "clue", -8.0)
	var it: Dictionary = restore_st.get("item", {}) if restoring else item
	var said := Expert.observed(String(it.get("kind", "")), c)
	if said == "":
		said = String(c.get("text", ""))
	if c.get("story", "") == "box":
		said = '“To Edward, Christmas 1931.” E.H... Could this be the box from the Harlan estate?'
	var secs := clampf(1.4 + said.length() * 0.045, 2.2, 6.0)
	ui.think(said, secs)
	if state == "inspect" and not restoring and c.has("pos") and not c.get("ear_only", false) and not c.get("heard", false):
		_focus = {"clue": c, "t": 0.0, "hold": 0.7 if slight else minf(secs, 2.4), "full": not slight}
		dragging = false

## Ends the look at a detail early (a click or Space), easing back.
func dismiss_focus() -> void:
	if not _focus.is_empty():
		_focus["t"] = maxf(float(_focus["t"]), FOCUS_IN + float(_focus["hold"]))
		ui.think("", 0.0)

## The inspection view `want` (and its lens), turned toward the detail being studied.
func _focus_view(delta: float, want: Transform3D) -> Array:
	if _focus.is_empty() or state != "inspect" or item_node == null or not is_instance_valid(item_node):
		_focus = {}
		focus_k = 0.0
		return [want, INSPECT_FOV]
	_focus["t"] = float(_focus["t"]) + delta
	var t: float = _focus["t"]
	var held: float = _focus["hold"]
	if t >= FOCUS_IN + held + FOCUS_OUT:
		_focus = {}
		focus_k = 0.0
		return [want, INSPECT_FOV]
	focus_k = smoothstep(0.0, 1.0, minf(t / FOCUS_IN, (FOCUS_IN + held + FOCUS_OUT - t) / FOCUS_OUT))
	var full: bool = _focus["full"]
	var at: Vector3 = ClueMount.at(item_node, _focus["clue"])     ## (where its part is now)
	var to := Basis.looking_at(at - want.origin)
	var turned := want.basis.slerp(to.orthonormalized(), focus_k * (0.85 if full else 0.35)).orthonormalized()
	return [Transform3D(turned, want.origin), lerpf(INSPECT_FOV, 40.0 if full else 52.0, focus_k)]

# ---- first-person look (a mouse) --------------------------------------------------------------------------------------------------
## Two states, chosen from what the game is doing. Free look: behind the counter, nobody to see to, the mouse is captured, a tiny
## ring at the middle, the view follows the mouse, and a click uses what the ring is on (the workbench, the porch monitor, the
## ledger, the register's keys, the lamp; an empty counter is nothing). Focused: the cursor is free, the view is not turned by the
## mouse: a caller, a conversation, an appraisal, a negotiation, the bench, the cabinets, a menu, a tutorial button. They switch by
## themselves (Tab gives the cursor for the buttons along the top while looking round; Esc pauses). On a phone, or where the
## browser won't hand the page the mouse, the view is dragged instead.
const LOOK_SENS := 0.0022                  ## radians the view turns for a pixel of mouse
var free_look := false                     ## the mouse is captured and turns the view (and the dot shows)
var _cursor_key := false                   ## Tab: the cursor, while looking round
var aim: Aim
var _lock_failed := false                  ## the browser would not hand the mouse over: the view is dragged instead
var _web_locked := false
var _had_lock := false
var _poll := 0.0
var _capture_click := -1.0                 ## seconds since a click asked the browser for the mouse
var _asked := false                        ## the mouse has been asked for since free look last began (a browser is asked once, then by a click)
var _lock_age := 0.0                       ## seconds the mouse has been captured (the first movements after it resumes are not turns)

## Dragging the view by hand: a phone, or a browser that refused the mouse.
func _drag_look() -> bool:
	return true                                            ## the view is dragged (the owner's choice); the mouse is never captured

## (Test runs in a window set NO_CAPTURE=1 so the real mouse is left alone.)
func _set_mouse(mode: Input.MouseMode) -> void:
	if OS.get_environment("NO_CAPTURE") == "":
		Input.mouse_mode = mode

## Nobody needs the cursor: nothing to click on the screen but the world.
func _look_room() -> bool:
	var calm: bool = state in ["idle", "walking"] or (state == "at_door" and not door_engaged)      ## (a ring alone changes nothing)
	if _drag_look() or not calm or monitor_view or talk_focus or restoring or at_bench or walk_t > 0.0 or String(browsing) != "":
		return false
	if menus.open != "" or ui.cinema or ui.reading() or ui._ledger != null or ui._supplies != null \
			or (ui._summary != null and is_instance_valid(ui._summary)) or ui._tip.visible:
		return false
	if tutor.active() and tutor._next != null and tutor._next.is_visible_in_tree():
		return false                                         ## a tutorial note with a button to press
	return true

func _wants_free_look() -> bool:
	return _look_room() and not _cursor_key and (DisplayServer.get_name() == "headless" or get_window().has_focus())

## What the dot could use: [id, centre, radius, label]. (The register's keys and the lamp have their own tests.)
func hotspots() -> Array:
	return [["monitor", monitor_screen, 0.5, "Porch monitor (C)"],
		["ledger", Vector3(-0.6, Shop.COUNTER_TOP + 0.05, -0.57), 0.3, "Ledger (L)"],
		["bench", Vector3(4.2, 1.0, 0.27), 0.85, "Workbench (E)"]]

## The hotspot the dot is on, as its row (or []): the one nearest the aim among those within their own angular size.
func hot_at_aim() -> Array:
	var from := cam.global_position
	var dir := -cam.global_transform.basis.z
	var best := []
	var best_a := INF
	for h: Array in hotspots():
		var c: Vector3 = h[1]
		if c == Vector3.ZERO or cam.is_position_behind(c):
			continue
		var to := c - from
		var a := dir.angle_to(to)
		var reach := maxf(atan(float(h[2]) / maxf(to.length(), 0.1)), 0.045)
		if a < reach and a < best_a:
			best_a = a
			best = h
	return best

func _aim_click() -> void:
	var mid := get_viewport().get_visible_rect().size * 0.5
	if till_at(mid) != "":
		use_till(till_at(mid))
		return
	if _clicked_lamp(mid):
		pull_lamp()
		return
	var h := hot_at_aim()
	if h.is_empty():
		return
	match String(h[0]):
		"monitor":
			look_at_porch()
		"ledger":
			ui.toggle_ledger()
		"bench":
			to_bench()

## Each frame: take or give back the mouse, and show the dot.
func _free_look_frame(delta: float) -> void:
	if not _look_room():
		_cursor_key = false
	var want := _wants_free_look()
	var web := OS.has_feature("web")
	if web:
		_poll -= delta
		if _poll <= 0.0:
			_poll = 0.12
			var r: Variant = JavaScriptBridge.eval("(document.pointerLockElement ? 1 : 0) + (document.hasFocus() ? 2 : 0)", true)
			var bits := int(r) if r != null else 0
			_web_locked = bits & 1 != 0
			if want and _had_lock and not _web_locked and bits & 2 != 0 and menus.open == "":
				_had_lock = false                            ## the page let go of the mouse (Esc): the pause menu
				menus.show_pause()
	else:
		_web_locked = true
	var locked := _web_locked
	if want:
		if not _asked:
			_asked = true                                    ## asked once as free look begins: a browser may refuse without a click
			_set_mouse(Input.MOUSE_MODE_CAPTURED)
		elif not web and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
			_set_mouse(Input.MOUSE_MODE_CAPTURED)          ## (a desktop window has no such rule)
		if _capture_click >= 0.0:
			_capture_click += delta
			if locked:
				_capture_click = -1.0
			elif _capture_click > 1.6:
				_capture_click = -1.0
				_lock_failed = true                          ## it won't: drag the view, as before
				_set_mouse(Input.MOUSE_MODE_VISIBLE)
				ui.toast("Your browser would not hand over the mouse, so drag to look around.")
		if locked and not free_look:
			_lock_age = 0.0                                  ## (just captured: the first movements are ignored)
		_lock_age += delta
		free_look = locked
	else:
		_asked = false
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			_set_mouse(Input.MOUSE_MODE_VISIBLE)
		if free_look and aim != null:                        ## the cursor comes back: say where it is (a desktop window puts it at the ring)
			var at := get_viewport().get_visible_rect().size * 0.5
			if web:
				at = get_viewport().get_mouse_position()
			else:
				Input.warp_mouse(at)
			aim.locate(at)
		free_look = false
	_had_lock = want and locked
	if aim == null:
		return
	var over := ""
	if free_look:
		var h := hot_at_aim()
		if not h.is_empty() and (String(h[0]) != "bench" or _bench_open()):
			over = String(h[3])                              ## (the register and the lamp are left to be found: no indicator)
	var wait_hint := "Click to look around" if want and not locked and web else ""
	aim.show_state(free_look, over, wait_hint, "Tab: cursor" if free_look else "")

## Dragging the view: once the left button has gone down on the scenery (_unhandled_input: never on a button or panel), the motion and
## the release are followed here, wherever the mouse goes. A press that never moves far is a click.
func _input(event: InputEvent) -> void:
	if event is InputEventKey and (event as InputEventKey).pressed and not (event as InputEventKey).echo \
			and (event as InputEventKey).keycode == KEY_TAB and _look_room():
		_cursor_key = not _cursor_key                      ## the cursor, for the buttons along the top, and back
		get_viewport().set_input_as_handled()
		return
	if free_look:
		if event is InputEventMouseMotion:
			var rel := (event as InputEventMouseMotion).relative
			if _lock_age > 0.15:                             ## (not the jump a browser can report as it hands the mouse back)
				rel = rel.limit_length(160.0)
				var lens := clampf(cam.fov / SHOP_FOV, 0.4, 1.0)      ## (a narrowed lens turns more slowly)
				_look(-rel.x * LOOK_SENS * lens, -rel.y * LOOK_SENS * lens)
			get_viewport().set_input_as_handled()
			return
		if event is InputEventMouseButton and (event as InputEventMouseButton).pressed and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
			_aim_click()
			get_viewport().set_input_as_handled()
			return
	elif OS.has_feature("web") and _wants_free_look() and event is InputEventMouseButton and (event as InputEventMouseButton).pressed \
			and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		_set_mouse(Input.MOUSE_MODE_VISIBLE)             ## (a click is what a browser needs to hand the page the mouse; asked afresh
		_set_mouse(Input.MOUSE_MODE_CAPTURED)            ## in case the engine thinks it already has it)
		_capture_click = 0.0
		get_viewport().set_input_as_handled()
		return
	if _look_from == Vector2.INF:
		return
	if event is InputEventMouseMotion:
		var mm := event as InputEventMouseMotion
		if mm.button_mask & MOUSE_BUTTON_MASK_LEFT == 0 or restoring or not state in VIEW_STATES:
			_end_drag()                                    ## (let go somewhere we didn't hear of it, or the view is no longer free)
			return
		if not _look_dragging and mm.position.distance_to(_look_from) >= DRAG_START:
			_look_dragging = true
		if _look_dragging and _drag_look():
			var k := DRAG_TURN / maxf(get_viewport().get_visible_rect().size.x, 1.0) * (1.9 if Touch.on else 1.0)     ## (a finger: a small screen, a bigger swing)
			if Touch.on:
				_look(mm.relative.x * k, -mm.relative.y * k)   ## a finger: drag left and the view turns right (the owner's choice)
			else:
				_look(mm.relative.x * k, mm.relative.y * k)    ## a mouse dragged: left turns the view right, right turns it left, down looks up, up looks down
	elif event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT and not event.pressed:
		if not _look_dragging and state in VIEW_STATES and not restoring and till_at(_look_from) != "":
			use_till(till_at(_look_from))
		elif not _look_dragging and state in VIEW_STATES and not restoring and not at_bench and ledger_at(_look_from):
			ui.toggle_ledger()                              ## the book on the counter is the ledger
		elif not _look_dragging and state in VIEW_STATES and not restoring and _clicked_lamp(_look_from):
			pull_lamp()
		elif not _look_dragging and state in VIEW_STATES and not restoring and lamp_at(_look_from):
			toggle_bench_lamp()
		_end_drag()

func _end_drag() -> void:
	_look_from = Vector2.INF
	_look_dragging = false

func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_WM_WINDOW_FOCUS_OUT, NOTIFICATION_WM_MOUSE_EXIT, NOTIFICATION_PAUSED]:
		_end_drag()
		if what != NOTIFICATION_WM_MOUSE_EXIT:               ## (a piece being turned or worked is let go too)
			dragging = false
			_scrubbing = false
			_turning = false
			_right_from = Vector2.INF

## C: the porch monitor (answering, if someone is waiting). Q: back to the counter. E: the workbench.
func look_at_porch() -> void:
	if monitor_view:
		leave_monitor()                                    ## (C again, or Q, or the Counter button: back to looking round)
		return
	if not tutor.allows("monitor"):
		return
	if state == "at_door" and not door_engaged:
		answer_door()
		return
	if at_bench:
		if restoring:
			return
		to_counter()
		if at_bench:
			return
	talk_focus = false
	_aim_at(monitor_screen)

func look_at_counter() -> void:
	if at_bench:
		to_counter()
	elif monitor_view:
		leave_monitor()
	else:
		_aim_at(Vector3.ZERO)

## The view at the middle of the counter, at once (no glide): the monitor left, the look-around centred.
func _snap_to_counter() -> void:
	monitor_view = false
	_zoom_dir = Vector3.ZERO
	look_yaw = 0.0
	look_pitch = 0.0
	cam.transform = Transform3D(Basis.looking_at(SHOP_LOOK - SHOP_EYE), SHOP_EYE)
	cam.fov = SHOP_FOV

## Out of the monitor's view, back to looking where they were looking before.
func leave_monitor() -> void:
	monitor_view = false
	_zoom_dir = Vector3.ZERO
	look_yaw = _before_monitor.x
	look_pitch = _before_monitor.y

## Points the look-around at a spot (the monitor), or back to the counter view with Vector3.ZERO.
func _aim_at(p: Vector3) -> void:
	_zoom_dir = Vector3.ZERO                               ## the view is being turned somewhere: no longer over the zoomed spot
	if p == monitor_screen and not monitor_view:
		_before_monitor = Vector2(look_yaw, look_pitch)     ## (where they were looking, to go back to)
	monitor_view = p == monitor_screen and monitor_screen != Vector3.ZERO
	if p == Vector3.ZERO:
		look_yaw = 0.0
		look_pitch = 0.0
		return
	var base := Basis.looking_at(SHOP_LOOK - SHOP_EYE)
	var f := (p - SHOP_EYE).normalized()
	var bf := -base.z
	look_yaw = atan2(-f.x, -f.z) - atan2(-bf.x, -bf.z)
	look_pitch = asin(clampf(f.y, -1.0, 1.0)) - asin(clampf(bf.y, -1.0, 1.0))

## Looking around from behind the counter: turn the view, within what a person turning their head and shoulders could see.
func _look(dyaw: float, dpitch: float) -> void:
	talk_focus = false
	if monitor_view:
		monitor_view = false                               ## (dragging leaves a monitor that was asked for; the view goes on from where it points)
	if at_bench:
		bench_pitch = clampf(bench_pitch + dpitch, -0.45, 0.45)
		if restoring:
			bench_yaw = clampf(bench_yaw + dyaw, -0.9, 0.9)
		else:
			bench_yaw = wrapf(bench_yaw + dyaw, -PI, PI)
			if absf(bench_yaw) > 2.2 and walk_t >= 1.0:
				to_counter()                                ## turned right round, away from the bench: back at the till (no button needed)
		return
	if absf(look_yaw) < 0.001 and absf(look_pitch) < 0.001:
		# starting from the talk framing: continue from where the camera actually points, not jump back to the counter view
		var base := Basis.looking_at(SHOP_LOOK - SHOP_EYE)
		var f := -cam.transform.basis.z
		var bf := -base.z
		look_yaw = atan2(-f.x, -f.z) - atan2(-bf.x, -bf.z)
		look_pitch = asin(clampf(f.y, -1.0, 1.0)) - asin(clampf(bf.y, -1.0, 1.0))
	look_yaw = clampf(wrapf(look_yaw + dyaw, -PI, PI), -1.6, 1.35)     ## further to the right: the workstation
	look_pitch = clampf(look_pitch + dpitch, -0.55, 0.6)

func _unhandled_input(event: InputEvent) -> void:
	if state == "menu":
		return
	if event is InputEventKey and (event as InputEventKey).pressed and not (event as InputEventKey).echo \
			and (event as InputEventKey).keycode == KEY_ESCAPE and not ui.cinema:
		get_viewport().set_input_as_handled()
		if restoring and not tool_down:
			put_tool_down()                              ## first Escape lays the tool down; the next pauses
			return
		if browsing != "":
			close_selection()
			return
		menus.show_pause()
		return
	if event is InputEventKey and (event as InputEventKey).pressed and not (event as InputEventKey).echo \
			and (event as InputEventKey).keycode == KEY_M:
		ui.toast("Music on." if Sound.toggle_music() else "Music off. (M turns it back on.)")
		return
	if event is InputEventKey and (event as InputEventKey).pressed and not (event as InputEventKey).echo \
			and (event as InputEventKey).keycode == KEY_E and not state in ["inspect", "haggle"]:
		if at_bench:
			if not restoring:
				to_counter()
		else:
			to_bench()                                      ## wherever you're looking: it does what the button says (the lamp is a click)
		return
	if event is InputEventKey and (event as InputEventKey).pressed and not (event as InputEventKey).echo \
			and (event as InputEventKey).keycode == KEY_Q and state in VIEW_STATES:
		look_at_counter()                                  ## (from the bench: back to the till; at the till: the view straightened)
		return
	if event is InputEventKey and (event as InputEventKey).pressed and not (event as InputEventKey).echo \
			and (event as InputEventKey).keycode == KEY_C and state in VIEW_STATES:
		look_at_porch()
		return
	if browsing != "":
		if event is InputEventMouse:
			_browse_mouse = (event as InputEventMouse).position
		if event is InputEventMouseButton and (event as InputEventMouseButton).pressed:
			var b := event as InputEventMouseButton
			if b.button_index == MOUSE_BUTTON_LEFT:
				var st := piece_at(b.position)
				if not st.is_empty():
					fetch_piece(st)
			elif b.button_index == MOUSE_BUTTON_RIGHT:
				close_selection()
		elif event is InputEventKey and (event as InputEventKey).pressed and (event as InputEventKey).keycode in [KEY_A, KEY_LEFT, KEY_D, KEY_RIGHT]:
			turn_selection(-1 if (event as InputEventKey).keycode in [KEY_A, KEY_LEFT] else 1)
		return
	if restoring:
		if event is InputEventMouse:
			bench_mouse = (event as InputEventMouse).position
		if event is InputEventKey and (event as InputEventKey).pressed and not (event as InputEventKey).echo and (event as InputEventKey).keycode == KEY_V:
			set_seek(not seeking)
			return
		if event is InputEventKey and (event as InputEventKey).pressed and not (event as InputEventKey).echo 				and (event as InputEventKey).keycode >= KEY_1 and (event as InputEventKey).keycode < KEY_1 + BenchTools.KINDS.size():
			choose_tool(BenchTools.KINDS[(event as InputEventKey).keycode - KEY_1])
			return
		if event is InputEventKey and (event as InputEventKey).pressed and not (event as InputEventKey).echo \
				and (event as InputEventKey).keycode == KEY_I:
			ui.toggle_appraisal()
			return
		if event is InputEventKey and (event as InputEventKey).pressed and not (event as InputEventKey).echo \
				and (event as InputEventKey).keycode == KEY_H:
			bench_show()
			return
		if event is InputEventKey and (event as InputEventKey).pressed and not (event as InputEventKey).echo \
				and (event as InputEventKey).keycode in [KEY_F, KEY_R]:
			bench_turn("flip" if (event as InputEventKey).keycode == KEY_F else "reset")
			return
		if event is InputEventKey and (event as InputEventKey).pressed and not (event as InputEventKey).echo \
				and (event as InputEventKey).keycode == KEY_0:
			put_tool_down()
			return
		if event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
			var down := (event as InputEventMouseButton).pressed
			var at := (event as InputEventMouseButton).position
			if down and lamp_at(at):
				toggle_bench_lamp()
				return
			if down and _right_from == Vector2.INF:
				var tool := tool_at(at)
				if tool != "":                              ## a tool on the bench: take it (the one in hand: lay it back)
					choose_tool(tool)
					return
				_scrubbing = not tool_down and _on_piece(at)
				_hand_down = tool_down and _on_piece(at)
			else:
				_scrubbing = false
				_hand_down = false
		elif event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_RIGHT:
			## held and moved on the piece it turns it; let go where it went down, it works the part there
			var rb := event as InputEventMouseButton
			if rb.pressed:
				if not _scrubbing and _on_piece(rb.position):
					_right_from = rb.position
					_spinning = _cylinder_at(rb.position)       ## (a revolver's cylinder: dragged, it spins round instead of turning the piece)
			else:
				if _spinning != null:
					_spinning.spin_end()
					_spinning = null
				if _right_from != Vector2.INF and not _turning:
					_operate_part(rb.position)
				_right_from = Vector2.INF
				_turning = false
		elif event is InputEventMouseMotion and _right_from != Vector2.INF:
			var mm := event as InputEventMouseMotion
			if mm.button_mask & MOUSE_BUTTON_MASK_RIGHT == 0:    ## (let go where we didn't hear of it)
				_right_from = Vector2.INF
				_turning = false
			elif _turning or mm.position.distance_to(_right_from) >= CLICK_SLIP:
				_turning = true
				_scrubbing = false
				if _spinning != null:
					_spinning.spin_by((mm.relative.x + mm.relative.y) * 0.035)
				else:
					turned_bench += mm.relative.length()
					_turn_bench(mm.relative)
		elif event is InputEventMouseMotion and _scrubbing:
			_scrub((event as InputEventMouseMotion).relative, (event as InputEventMouseMotion).position)
		return
	if state in VIEW_STATES:
		if event is InputEventMouseButton and (event as InputEventMouseButton).pressed \
				and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
			_look_from = (event as InputEventMouseButton).position      ## a click if let go here, a drag of the view if moved
			_look_dragging = false
		return
	if state != "inspect" and state != "haggle":
		focus_k = 0.0
		return
	if not _focus.is_empty() and float(_focus["t"]) > 0.25 and event.is_pressed() and (event is InputEventMouseButton
			and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT or event is InputEventKey and (event as InputEventKey).keycode == KEY_SPACE):
		dismiss_focus()
		get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and (event as InputEventKey).pressed and not (event as InputEventKey).echo:
		match (event as InputEventKey).keycode:
			KEY_A, KEY_LEFT:
				turn_item("left")
			KEY_D, KEY_RIGHT:
				turn_item("right")
			KEY_W, KEY_UP:
				turn_item("tip_up")
			KEY_S, KEY_DOWN:
				turn_item("tip_down")
			KEY_F:
				turn_item("flip")
			KEY_R:
				turn_item("reset")
			KEY_Z:
				toggle_lens()
			KEY_V:
				set_eye(not eye_on)
			KEY_E:
				var lv := _living()
				if lv != null and tutor.allows("part"):
					lv.toggle()                              ## open or shut every lid and cover
		return
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			## held and moved it turns the piece; let go where it went down, it examines that spot
			if mb.pressed:
				_press_at = mb.position
			elif _press_at != Vector2.INF and mb.position.distance_to(_press_at) < CLICK_SLIP:
				examine(mb.position)
			dragging = mb.pressed
			if not mb.pressed:
				_press_at = Vector2.INF
		elif mb.button_index == MOUSE_BUTTON_RIGHT and mb.pressed:
			_click_part(mb.position)                         ## the right button works the lid, cover or key under the mouse
		elif mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed and lens_up:
			lens.adjust(0.25)                                  ## the wheel only sets the glass's power: the view is not zoomed
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed and lens_up:
			lens.adjust(-0.25)
	elif event is InputEventMouseMotion and dragging:
		var mm := event as InputEventMouseMotion
		if _press_at != Vector2.INF:
			if mm.position.distance_to(_press_at) < CLICK_SLIP:
				return                                         ## (not yet a drag)
			_press_at = Vector2.INF
		## left-right spins it like a turntable (around the true vertical, so it never rolls sideways); up-down tips it toward you
		var right := cam.global_transform.basis.x
		want_q = (Quaternion(Vector3.UP, mm.relative.x * 0.008) * Quaternion(right, mm.relative.y * 0.008) * want_q).normalized()

var _hand_down := false                  ## the left button is held on the piece with nothing in hand: the hands at work (a step whose tool is "")
var tool_down := false                     ## the chosen tool is back on the roll: nothing in your hand
var _right_from := Vector2.INF             ## where the right button went down on the piece at the bench (INF: it isn't down)
var bench_lamp := false                    ## the work lamp, as you left it

## True if screen point `at` is on the work lamp's shade, while you stand at the bench.
func lamp_at(at: Vector2) -> bool:
	if not at_bench or cam.is_position_behind(Shop.WORK_LAMP_HEAD):
		return false
	return cam.unproject_position(Shop.WORK_LAMP_HEAD).distance_to(at) < 56.0 * get_viewport().get_visible_rect().size.y / 720.0

func toggle_bench_lamp() -> void:
	if not tutor.allows("lamp"):
		return
	bench_lamp = not bench_lamp
	Shop.set_work_lamp(shop["node"], bench_lamp)
	Sound.play("click", -8.0, 0.9)

var turned_bench := 0.0                    ## pixels the piece on the bench has been turned by hand (the tutorial notices)

## The screen box of an owned tool lying on the bench or in your hand.
func tool_rect(kind: String) -> Rect2:
	if bench_tools == null or not kind in tools_owned or not bench_tools.models.has(kind):
		return Rect2()
	var model: Node3D = bench_tools.models[kind]
	var out := Rect2()
	var first := true
	for mi: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		var box := mi.get_aabb()
		for k in 8:
			var p := mi.global_transform * (box.position + box.size * Vector3(k & 1, (k >> 1) & 1, (k >> 2) & 1))
			if cam.is_position_behind(p):
				return Rect2()
			var s := cam.unproject_position(p)
			out = Rect2(s, Vector2.ZERO) if first else out.expand(s)
			first = false
	return out

## The screen box of the place on the roll (or tray, or peg) where `kind` lies when it is put down: clicking anywhere on it lays the tool back.
func rest_rect(kind: String) -> Rect2:
	var rest: Transform3D = bench_tools.rests[kind]
	var model: Node3D = bench_tools.models[kind]
	var inv := model.global_transform.affine_inverse()
	var out := Rect2(cam.unproject_position(rest.origin), Vector2.ZERO)
	for mi: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		var box := mi.get_aabb()
		var local := inv * mi.global_transform
		for k in 8:
			var p: Vector3 = rest * (local * (box.position + box.size * Vector3(k & 1, (k >> 1) & 1, (k >> 2) & 1)))
			if not cam.is_position_behind(p):
				out = out.expand(cam.unproject_position(p))
	return out.grow(18.0)

## The tool under screen point `at` that can be taken up (one lying on the bench; the one in your hand counts at its own place), or "".
func tool_at(at: Vector2) -> String:
	var best := ""
	var near := 1e9
	for kind: String in tools_owned:
		var r := Rect2()
		if not tool_down and kind == tool_kind:             ## the place on the roll it came from
			r = rest_rect(kind)                              ## the whole slot it lay in, not just a point of it
		else:
			r = tool_rect(kind).grow(10.0)
		if r.has_area() and r.has_point(at):
			var d := r.get_center().distance_to(at)
			if d < near:
				near = d
				best = kind
	return best

## Your own choice of a tool (its key or button): choosing the one already in your hand puts it back on the roll.
func choose_tool(kind: String) -> void:
	if not tutor.allows("tool"):
		return
	if restoring and kind == tool_kind and not tool_down:
		put_tool_down()
	else:
		select_tool(kind)

## Puts the tool in hand back on the roll (key 0, or choosing it again).
var seeking := false                       ## the bench's close look (V): what is left glows, and the place to mend is marked

func set_seek(on: bool) -> void:
	seeking = on and restoring and not _finishing
	Mechanism.seeking = seeking
	if restoring and restore_st.get("node") != null:
		Dirt.reveal(restore_st["node"], restore_st["item"], seeking, tools_owned)
	if seeking:
		Sound.play("concentrate", -8.0)
	if on and seeking and restoring and restore_st.get("item") != null:        ## (only when switched on: finishing or leaving turns it off without a word)
		ui.toast(_seek_report(_conditioned(restore_st["item"])))

## What the close look (V) says of the piece on the bench: work still to do, what is missing to do it, or that it is as good as it gets.
func _seek_report(it: Dictionary) -> String:
	var parts: Array = []
	var clean := Restore.cleaning(it, tools_owned)
	if not clean.is_empty():
		parts.append("Still dirty: keep at it with the %s." % String(BenchTools.INFO[clean[1]]["name"]).to_lower())
	var missing: Array = []
	for l: String in Condition.layers(it):
		var tool := String(Restore.LAYER_TOOL.get(l, ""))
		if Condition.amount(it, l) > CLEAN_ENOUGH and not tool in tools_owned and not tool in missing:
			missing.append(tool)
	for tool: String in missing:
		var kit := Craft.kit_for(tool)
		parts.append("The rest of the grime needs the %s%s." % [String(BenchTools.INFO[tool]["name"]).to_lower(), (" (the %s)" % String(kit["short"])) if not kit.is_empty() else ""])
	var nxt := Mechanism.next_step(it)
	if not nxt.is_empty() and String(nxt.get("kind", "")) != "clean":
		var step := Restore.step(it, tools_owned, craft)
		if not step.is_empty():
			parts.append("Next: %s." % String(step["text"]).to_lower())
		elif nxt.has("kit") and not craft.legacy and not String(nxt["kit"]) in craft.delivered:
			parts.append("To carry on (%s) it needs the %s." % [String(nxt["text"]).to_lower(), String(Craft.kit(String(nxt["kit"]))["short"])])
		elif String(nxt.get("tool", "")) != "" and not String(nxt["tool"]) in tools_owned:
			var kit2 := Craft.kit_for(String(nxt["tool"]))
			parts.append("To carry on (%s) it needs the %s%s." % [String(nxt["text"]).to_lower(), String(BenchTools.INFO[nxt["tool"]]["name"]).to_lower(), (", from the %s" % String(kit2["short"])) if not kit2.is_empty() else ""])
		else:
			parts.append("Further work needs more equipment.")
	if parts.is_empty():
		return "Pristine: nothing left to do." if not Restore.unfinished(it) else "Nothing more to do with your current equipment."
	return " ".join(parts)

## Where on screen the next repair wants a tool (while looking closely).
func seek_marks() -> Array:
	if not seeking or not restoring:
		return []
	var mech := Mechanism.of(restore_st["node"])
	if mech == null or Restore.step(restore_st["item"], tools_owned, craft).is_empty():
		return []
	var out: Array = []
	for tn: String in mech.step_targets():
		var w: Array = mech.target_world(tn)
		if not w.is_empty() and not cam.is_position_behind(w[0]):
			out.append(cam.unproject_position(w[0]))
	return out

func put_tool_down() -> void:
	if not restoring or tool_down:
		return
	tool_down = true
	_scrubbing = false
	ui.hide_tool_card()
	bench_tools.put_down()
	_show_repair()

## Right button on the bench: opens, shuts or winds the part under the mouse, unless the works are held for a repair step.
func _operate_part(mp: Vector2) -> void:
	if not restoring or not _bench_ready or not tutor.allows("part"):
		return
	var n: Node3D = restore_st["node"]
	var mech := Mechanism.of(n)
	var lv := n.get_node_or_null("Living") as Living
	if lv == null:
		if mech is FrontierBench and (mech as FrontierBench).has_fidget():
			_fidget_at(mp, mech as FrontierBench)
		return
	var from := cam.project_ray_origin(mp)
	var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + cam.project_ray_normal(mp) * 3.0))
	if hit.is_empty() or hit.get("collider") != bench_tools.item_body:
		return
	var body := hit["collider"] as CollisionObject3D
	var pname := Living.part_of(body.shape_owner_get_owner(body.shape_find_owner(int(hit["shape"]))) as Node)
	if pname == "":
		return
	if mech != null and mech.locked and not lv.parts.any(func(p: Dictionary) -> bool: return p["name"] == pname and p["type"] == "hinge"):
		return                                               ## (works beyond your tools stay still; a lid is only a lid)
	var s := Mechanism.next_step(restore_st["item"]) if mech != null else {}
	if String(s.get("kind", "")) == "button" and not mech.button().is_empty() and not Restore.step(restore_st["item"], tools_owned, craft).is_empty():
		for p: Dictionary in lv.parts:                       ## working the part the task asks for does the task
			if p["name"] == pname and ((s["id"] == "lid" and p["type"] == "hinge") or (s["id"] in ["play", "listen", "run"] and p.get("role", "") == "key")):
				mech.press()
				_show_repair()
				return
	lv.toggle(pname)

var _spinning: FrontierBench = null          ## the revolver whose cylinder the pointer has hold of

## The bench piece's works, if the pointer is on its cylinder.
func _cylinder_at(mp: Vector2) -> FrontierBench:
	if not restoring or not _bench_ready:
		return null
	var fb := Mechanism.of(restore_st["node"]) as FrontierBench
	if fb == null or not fb.has_fidget():
		return null
	var from := cam.project_ray_origin(mp)
	var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + cam.project_ray_normal(mp) * 3.0))
	if hit.is_empty() or hit.get("collider") != bench_tools.item_body:
		return null
	var body := hit["collider"] as CollisionObject3D
	return fb if Living.part_of(body.shape_owner_get_owner(body.shape_find_owner(int(hit["shape"]))) as Node) == "cylinder" else null

## A right click on a frontier piece with working parts (the revolver's trigger, hammer and cylinder): works that part.
func _fidget_at(mp: Vector2, fb: FrontierBench) -> void:
	var from := cam.project_ray_origin(mp)
	var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + cam.project_ray_normal(mp) * 3.0))
	if hit.is_empty():
		return
	var body := hit["collider"] as CollisionObject3D
	var pname := Living.part_of(body.shape_owner_get_owner(body.shape_find_owner(int(hit["shape"]))) as Node)
	if pname != "":
		fb.fidget(pname)
		_show_repair()

## The banker's lamp: pull its chain (click the lamp). The chain dips, then springs back with a bounce and a little sway,
## and the lamp clicks on or off: its glow, and the light on the mat.
func pull_lamp() -> void:
	var dl: Dictionary = shop.get("desk_lamp", {})
	var chain: Node3D = dl.get("chain")
	if chain == null or not is_instance_valid(chain) or dl.get("pulling", false):
		return
	dl["pulling"] = true
	if not chain.has_meta("rest"):
		chain.set_meta("rest", chain.position)
	var rest: Vector3 = chain.get_meta("rest")
	var tw := create_tween()
	Sound.play("chain", -4.0)
	tw.tween_property(chain, "position", rest + Vector3(0, -0.06, 0), 0.09).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func() -> void:
		dl["on"] = not dl["on"]
		var on: bool = dl["on"]
		(dl["bulb"] as OmniLight3D).light_energy = Shop.BULB_ON if on else Shop.LIGHT_OFF       ## (never to zero, never a material switch: either makes the renderer rebuild shaders, a hitch)
		(shop["lamp"] as SpotLight3D).light_energy = Shop.LAMP_ON if on else Shop.LIGHT_OFF
		for m: StandardMaterial3D in dl.get("shade", []):
			m.emission_energy_multiplier = Shop.SHADE_GLOW if on else 0.0)
	tw.tween_property(chain, "position", rest, 0.7).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func() -> void: dl["pulling"] = false)
	var sway := create_tween()                                ## and it swings a little as it springs back
	for k in 5:
		var a := 0.35 * pow(0.55, k) * (1.0 if k % 2 == 0 else -1.0)
		sway.tween_property(chain, "rotation:z", a, 0.14).set_trans(Tween.TRANS_SINE)
	sway.tween_property(chain, "rotation:z", 0.0, 0.14).set_trans(Tween.TRANS_SINE)

## True if screen point `mp` is on the ledger lying on the counter (within a hand's width of it).
func ledger_at(mp: Vector2) -> bool:
	var at := Vector3(-0.6, Shop.COUNTER_TOP + 0.05, -0.57)
	if cam.is_position_behind(at):
		return false
	var scale := get_viewport().get_visible_rect().size.y / 720.0
	return cam.unproject_position(at).distance_to(mp) < 58.0 * scale

## True if the mouse is on the banker's lamp (within a hand's width of it on screen).
func _clicked_lamp(mp: Vector2) -> bool:
	var dl: Dictionary = shop.get("desk_lamp", {})
	var lamp: Node3D = dl.get("node")
	if lamp == null or not is_instance_valid(lamp):
		return false
	var at := lamp.global_position + Vector3(0, 0.2, 0)
	if cam.is_position_behind(at):
		return false
	return cam.unproject_position(at).distance_to(mp) < 70.0

## What of the cash register is under screen point `mp`: a key's name, "Crank", "Drawer", or "" (nothing of it).
func till_at(mp: Vector2) -> String:
	var holder := (shop["node"] as Node3D).find_child("CashRegister", true, false) as Node3D
	if holder == null or at_bench or cam.is_position_behind(holder.global_position):
		return ""
	var best := ""
	var near := INF
	for part: Node3D in holder.find_children("Key_*", "Node3D", true, false) + [holder.find_child("Crank", true, false), holder.find_child("Drawer", true, false)]:
		if part == null:
			continue
		var spot := Vector3(0, 0.017, 0)                       ## a key's cap
		var reach := 0.017
		if part.name == "Crank":
			spot = Vector3(-0.012, -0.043, 0.014)
			reach = 0.03
		elif part.name == "Drawer":
			spot = Vector3(-0.124, 0.045, 0)
			reach = 0.05
		var at: Vector3 = part.global_transform * spot
		if cam.is_position_behind(at):
			continue
		var p := cam.unproject_position(at)
		var r := p.distance_to(cam.unproject_position(at + cam.global_transform.basis.x * reach))   ## its size on screen
		var d := p.distance_to(mp) / maxf(r, 1.0)
		if d < 1.0 and d < near:
			near = d
			best = String(part.name)
	return best

var till_calc := TillCalc.new()            ## the sums worked on the register, for the fun of it
var _till_wait := 0.0                      ## seconds before an untouched sum gives way to the money again
const TILL_REST := 3.0

## A fidget with the register: keys go down and work real sums, NS and the crank ring the drawer open, the drawer slides.
## Nothing is bought or sold.
func use_till(part: String) -> void:
	var holder := (shop["node"] as Node3D).find_child("CashRegister", true, false) as Node3D
	if part == "Drawer":
		Shop.toggle_drawer(shop["node"])
		return
	var node := holder.find_child(part, true, false) as Node3D
	if node == null:
		return
	var key := part.trim_prefix("Key_")
	if part.begins_with("Key_"):
		Shop.press_key(shop["node"], node)
		if key != "ns":
			till_calc.press(key)
			_till_wait = TILL_REST
			_till_frame(0.0)
			return
	if key == "ns" or part == "Crank":
		Sound.play("till", -6.0)
		Shop.ring_up(shop["node"])

## A sale: the sum on the register is put away, the window shows the money now in the till, and the drawer rings open.
func _ring_sale() -> void:
	till_calc.clear()
	_till_wait = 0.0
	Shop.ring_up(shop["node"])
	_till_frame(0.0)

func _till_frame(delta: float) -> void:
	if till_calc.active:
		_till_wait -= delta
		if _till_wait <= 0.0:
			till_calc.clear()                              ## left alone: back to the balance
	Shop.till_window(shop["node"], till_calc.text() if till_calc.active else "$%d" % money)

const SOUNDS := "res://assets/audio/"

## A wind-up piece on the mat (the music box, the toy car): what winding it sounds like, and what it plays or does. A comb with teeth
## missing drops two notes of the tune; a cheap tin movement plays it thin and buzzy; a broken spring lets the key turn and turn and
## nothing happens. Hearing it is finding it: winding the key finds those clues as surely as the loupe.
func _windup() -> void:
	var lv := _living()
	if lv != null and not lv.operated.is_connected(_operated):
		lv.operated.connect(_operated.bind(lv))
	if lv == null or not lv.has_key():
		return
	var ids: Array = []
	for c: Dictionary in item["clues"]:
		ids.append(String(c["id"]))
		if c.get("part", "") == "tin":
			ids.append("tin")
	lv.works = not "spring" in ids or Mechanism.done(item, "new_spring")
	lv.wind_sound = load(SOUNDS + ("wind.wav" if lv.works else "wind_slip.wav"))
	var run := "car_run.wav"
	var tail := 0.2
	if item["kind"] == "music_box":
		run = "tune_tin.wav" if "tin" in ids else ("tune_gap.wav" if "comb" in ids else "tune.wav")
		tail = 2.3                                                    ## the last notes ring on after the drum stops
	lv.run_sound = load(SOUNDS + run)
	lv.run_len = maxf(1.0, (lv.run_sound as AudioStream).get_length() - tail) * Mechanism.run_share(item)
	lv.wound.connect(func(_runs: bool) -> void:
		if lv == _living():                                  ## (the piece on the mat: winding one on the bench tells nothing about it)
			_heard())

## The same for a piece on the bench (its own Living, its own item): whether it runs, its sounds, how long (a worn click: not long).
func _windup_bench(n: Node3D, it: Dictionary) -> void:
	var lv := n.get_node_or_null("Living") as Living
	if lv == null or not lv.has_key():
		return
	var ids: Array = []
	for c: Dictionary in it["clues"]:
		ids.append(String(c["id"]))
		if c.get("part", "") == "tin":
			ids.append("tin")
	lv.works = not "spring" in ids or Mechanism.done(it, "new_spring")
	lv.wind_sound = load(SOUNDS + ("wind.wav" if lv.works else "wind_slip.wav"))
	var run := "car_run.wav"
	var tail := 0.2
	if it["kind"] == "music_box":
		run = "tune_tin.wav" if "tin" in ids else ("tune_gap.wav" if "comb" in ids else "tune.wav")
		tail = 2.3
	lv.run_sound = load(SOUNDS + run)
	lv.run_len = maxf(1.0, (lv.run_sound as AudioStream).get_length() - tail) * Mechanism.run_share(it)

## A part of the piece on the mat has been worked by hand. Winding the key is heard (see `_windup`); turning a watch's crown tests
## it. Opening a lid is looking, not testing.
func _operated(_part: String, kind: String, lv: Living) -> void:
	if lv != _living():
		return
	if kind == "crown" and Condition.TRYABLE.has(item.get("kind", "")):
		Sound.play("mech_tick", -9.0)
		_tried_it()

## What each part is called under the pointer: the approved wording. "" if it is not a part.
func part_label(pname: String) -> String:
	if pname != "":
		var fb := Mechanism.of(item_node) as FrontierBench
		if fb != null and fb.has_fidget():
			return fb.fidget_label(pname)
	var lv := _living()
	if lv == null or pname == "":
		return ""
	for p: Dictionary in lv.parts:
		if p["name"] != pname:
			continue
		var n := String(pname).to_lower()
		if p["type"] == "spin":
			match String(p["role"]):
				"key":
					return "Wind the key"
				"crown":
					return "Turn the crown"
			return "Turn handle" if "handle" in n or "crank" in n else ""
		if p["type"] == "hinge":
			var shut: bool = float(p["target"]) > 0.5            ## (0 is how the model stands: open; 1 is turned shut: for every piece alike)
			if "shutter" in n:
				return "Press shutter"
			if "cap" in n:
				return "Unscrew cap" if shut else "Tighten cap"
			return "Open lid" if shut else "Close lid"
	return ""

## "Try it", while appraising: the key is wound, or the piece is worked by hand. What its working shows goes into the notes.
func try_mechanism() -> void:
	if state != "inspect" or item.is_empty() or item_node == null or not Condition.TRYABLE.has(item.get("kind", "")):
		return
	var lv := _living()
	var noise := String(Condition.TRYABLE[item["kind"]])
	if noise == "" and lv != null and lv.has_key():
		lv.wind()                                            ## (heard once it has wound: _heard)
		return
	Sound.play(noise if noise != "" else "mech_ratchet", -6.0)
	if lv != null and lv.has_hinges():
		lv.toggle("")
	var rock := create_tween()                                ## turned a little in the hand
	rock.tween_property(pivot, "rotation:z", pivot.rotation.z + 0.12, 0.18).set_trans(Tween.TRANS_SINE)
	rock.tween_property(pivot, "rotation:z", pivot.rotation.z, 0.3).set_trans(Tween.TRANS_SINE)
	_tried_it()

## It has been tried: its working is known from now on, and any detail only working it shows is found.
func _tried_it() -> void:
	if item.get("tried", false):
		return                                               ## (a mechanism already tested says nothing more)
	item["tried"] = true
	var fault := false
	_testing = true
	for c: Dictionary in item["clues"]:
		if Condition.MECH_CLUES.has(c["id"]) and not c["id"] in item["found"] and not (c["id"] == "spring" and Mechanism.done(item, "new_spring")):
			item["found"].append(c["id"])
			fault = fault or not Condition.MECH_CLUES[c["id"]][1]
			ui.found_clue(c)
			if c.get("fake", false):
				_caught_fake(item)
	_testing = false
	var pick := absi(hash(String(item.get("name", "")))) 
	var faults := ["That's not quite right.", "The mechanism isn't engaging.", "Something's interrupting the movement.", "That will need some attention."]
	var goods := ["Still working after all these years.", "That seems to be in good order.", "The mechanism runs smoothly."]
	if fault or Condition.working(item)[0] == "warn":
		ui.think(faults[pick % faults.size()], 3.0)
	else:
		ui.think(goods[pick % goods.size()], 3.0)
	ui.refresh_inspect(item)

## Clues you find by listening (winding the piece on the mat).
func _heard() -> void:
	if item.is_empty() or item_node == null:
		return
	var any := false
	for c: Dictionary in item["clues"]:
		if c.get("heard", false) and not c["id"] in item["found"] and not (c["id"] == "spring" and Mechanism.done(item, "new_spring")):
			item["found"].append(c["id"])
			ui.found_clue(c)
			any = true
			if c.get("fake", false):
				_caught_fake(item)
	if Condition.TRYABLE.has(item.get("kind", "")):
		_tried_it()
	elif any:
		ui.refresh_inspect(item)

## The piece's moving parts, if it has any.
func _living() -> Living:
	if item_node == null or not is_instance_valid(item_node):
		return null
	return item_node.get_node_or_null("Living") as Living

## Opens or shuts the lid (or the watch's cover) the mouse is on.
func _click_part(mp: Vector2) -> void:
	var lv := _living()
	if not tutor.allows("part"):
		return
	var pname := _part_at(mp)
	var fb := Mechanism.of(item_node) as FrontierBench if pname != "" else null
	if fb != null and fb.has_fidget():
		fb.fidget(pname)
	elif pname != "" and lv != null:
		lv.toggle(pname)
	elif pname == "" and _part_hit and Condition.TRYABLE.has(item.get("kind", "")) and (lv == null or not lv.has_key()) and not item.get("tried", false):
		try_mechanism()                                       ## a piece with no key or crown to turn is worked by hand

var _part_hit := false                     ## the last `_part_at` ray met the piece itself
## The name of the moving part of the held piece under screen point `mp` ("" if none).
func _part_at(mp: Vector2) -> String:
	_part_hit = false
	if item_node == null or not is_instance_valid(item_node):
		return ""
	var from := cam.project_ray_origin(mp)
	var q := PhysicsRayQueryParameters3D.create(from, from + cam.project_ray_normal(mp) * 3.0)
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	if hit.is_empty():
		return ""
	_part_hit = true
	var body := hit["collider"] as CollisionObject3D
	var owner_id := body.shape_find_owner(int(hit["shape"]))
	return Living.part_of(body.shape_owner_get_owner(owner_id) as Node)

# ---- haggling ----------------------------------------------------------------------------------------------------------------------

func start_haggle() -> void:
	if not tutor.allows("offer"):
		return
	state = "haggle"
	ui.show_haggle(item, ask, patience)

## The player offers `offer` for the object on the mat. Returns what the seller says.
func make_offer(offer: int) -> void:
	if not tutor.allows("negotiate"):
		return
	var info: Dictionary = visitor["info"]
	var id: String = visitor["id"]
	var floor_p: int = item["floor"]
	if offer >= ask:
		_buy(ask)
		return
	if offer < floor_p * 0.6:
		if not "lowball" in visitor.get("standing", []):
			_remember(id, "lowballs")
			_trust(id, -5)
		visitor["tx"] = "lowball"
		_standing(-4, "lowball")
		patience -= 2
		if patience <= 0:
			_leave(_line(id, "leave"))
			return
		var upset := _haggle_line(id)
		_say(info["name"], "\"%s\"" % (upset if upset != "" else _line(id, "insult")))
	elif offer >= floor_p and offer >= ask * 0.85:
		_buy(offer)
		return
	else:
		patience -= 1
		if patience <= 0:
			if visitor.get("tx", "") != "lowball":
				visitor["tx"] = "walked"
			_leave(_line(id, "leave"))
			return
		ask = maxi(floor_p, roundi(lerpf(ask, maxf(offer, floor_p), 0.45) / 5.0) * 5)
		if offer >= floor_p and patience <= 1:
			_buy(offer)
			return
		var moment := "final" if ask <= floor_p else "counter"
		var grumble := _haggle_line(id) if moment == "counter" else ""
		_say(info["name"], ("\"%s\"\n" % grumble if grumble != "" else "") + "\"%s\"" % _line(id, moment))
	_haggle_card_after_reply()

## A found detail that doesn't fit the piece (a copy's tell or a wrong mark), and found damage: what you can honestly argue from.
func _telling(it: Dictionary) -> Dictionary:
	for c: Dictionary in it.get("clues", []):
		if c.get("fake", false) and c["id"] in it["found"]:
			return c
	return {}

func _damage_found(it: Dictionary) -> Dictionary:
	for c: Dictionary in it.get("clues", []):
		if c.get("damage", false) and c["id"] in it["found"] and not Condition.MECH_CLUES.has(c["id"]):
			return c
	return {}

## A mechanical fault found in the piece (and not repaired): what you can honestly argue from. {} if none.
func _mech_fault(it: Dictionary) -> Dictionary:
	for c: Dictionary in it.get("clues", []):
		if Condition.MECH_CLUES.has(c["id"]) and not Condition.MECH_CLUES[c["id"]][1] and c["id"] in it.get("found", []) \
				and not (c["id"] == "spring" and Mechanism.done(it, "new_spring")):
			return c
	return {}

## What you say of it: the approved lines.
func _mech_line(c: Dictionary) -> String:
	match String(c["id"]):
		"spring":
			return "\"The mechanism isn't working. I'll have to account for the repair.\""
		"comb", "bellows":
			return "\"It's working, but not quite as it should.\""
	return "\"That'll need some work before I can sell it.\""

## The ways to argue a price, each once an encounter. A seller: point out damage you've found (only then), ask the piece's history,
## or explain you need a margin. A buyer: point out the maker's mark (if you found it), tell the piece's story, or mention another buyer.
## Each caller takes them their own way (data/dialogue/<id>.json "tactics"); a seller never goes below their floor.
func tactics() -> Array:
	if visitor.is_empty() or visitor.get("leaving", false):
		return []
	var used: Array = visitor.get("tactics", [])
	var out: Array = []
	if visitor["type"] == "seller" and state == "haggle":
		if not "damage" in used and not _damage_found(item).is_empty():
			out.append(["damage", "Point out the damage"])
		if not "mechanism" in used and not _mech_fault(item).is_empty():
			out.append(["mechanism", _mech_line(_mech_fault(item))])
		if not "evidence" in used and not _telling(item).is_empty():
			out.append(["evidence", "Say what doesn't match"])
		if not "history" in used:
			out.append(["history", "Ask about its history"])
		if not "margin" in used:
			out.append(["margin", "\"I need room for a profit.\""])
	elif visitor["type"] == "buyer" and state == "sell" and visitor.has("deal"):
		var it: Dictionary = (visitor["deal"] as Dictionary)["item"]
		if not "maker" in used and "mark" in _found_types(it):
			out.append(["maker", "Show them the maker's mark"])
		if not "story" in used:
			out.append(["story", "Tell them where it came from"])
		if not "rival" in used:
			out.append(["rival", "\"Someone else is interested.\""])
	return out

## What you have learnt about how this caller takes an argument, for its button ("" until you have tried it on them).
func mood_note(kind: String) -> String:
	if visitor.is_empty() or visitor.get("tutorial", false):
		return ""
	var mood := String((_rec(visitor["id"]).get("moods", {}) as Dictionary).get(kind, ""))
	return "  (they like this)" if mood == "warm" else ("  (touchy subject)" if mood == "sore" else "")

func use_tactic(kind: String) -> void:
	if not tutor.allows("negotiate"):
		return
	var ok := false
	for t: Array in tactics():
		if t[0] == kind:
			ok = true
	if not ok:
		return
	var used: Array = visitor.get("tactics", [])
	used.append(kind)
	visitor["tactics"] = used
	var id: String = visitor["id"]
	var info: Dictionary = visitor["info"]
	var spoken := "damage" if kind == "evidence" else kind      ## (the caller answers either as they answer damage pointed out)
	if kind == "mechanism" and not DialogueManager.has_lines(id, "tactic_mechanism"):
		spoken = "damage"                                        ## (a caller with no words of their own for it answers as they do damage)
	var how := DialogueManager.tactic(id, spoken)
	## Each caller warms to one argument and resents another (data/dialogue "mood"). Not on the first morning: that lesson asks
	## for particular arguments. What you find out is remembered, and the button says so next time.
	var mood := "" if visitor.get("tutorial", false) else String(how.get("mood", ""))
	var trust := int(how.get("trust", 0))
	var patient := int(how.get("patience", 0))
	var cut := float(how.get("cut", 0.0))
	var raise := float(how.get("raise", 0.0))
	var tail := ""
	if mood == "warm":
		patient = maxi(patient, 0) + 1
		cut += MOOD_BONUS
		raise += MOOD_BONUS
		tail = "\n(That went down well.)"
	elif mood == "sore":
		patient = mini(patient, -1)
		trust = mini(trust, -3)
		cut = 0.0
		raise = 0.0
		tail = "\n(You've touched a nerve.)"
	if mood != "":
		var learned: Dictionary = _rec(id).get("moods", {})
		learned[kind] = mood
		_rec(id)["moods"] = learned
	var reply := "sore_" + kind if mood == "sore" and DialogueManager.has_lines(id, "sore_" + kind) else "tactic_" + (spoken if visitor["type"] == "seller" else kind)
	_trust(id, trust)
	patience += patient
	if visitor["type"] == "seller":
		ask = maxi(int(item["floor"]), roundi(ask * (1.0 - cut) / 5.0) * 5)
		if patience <= 0:
			visitor["tx"] = "walked"
			_leave(_line(id, "leave"))
			return
		_say(info["name"], "\"%s\"\nAsking $%d.%s" % [_line(id, reply), ask, tail])
		_haggle_card_after_reply()
	else:
		if patience <= 0:
			visitor["tx"] = "walked"
			_leave(_line(id, "push_walk"))
			return
		ask = roundi(ask * (1.0 + raise) / 5.0) * 5
		_say(info["name"], "\"%s\"%s" % [_line(id, reply), tail])
		ui.show_buyer_actions(ask)

var _reply := false                        ## the caller is answering: the view is on their face and the sheet waits until it is read
## Their answer to an offer or an argument: the view goes to their face and the words are read; only then does the sheet come back
## (so the arguments can't be pressed one after another over the words).
func _haggle_card_after_reply() -> void:
	if ui._speech.visible:
		_reply = true
		ui.hide_haggle_card()
	else:
		ui.show_haggle(item, ask, patience)

func accept_ask() -> void:
	if not tutor.allows("negotiate"):
		return
	_buy(ask)

func decline() -> void:
	if not tutor.allows("decline"):
		return
	visitor["tx"] = "lowball" if visitor.get("tx", "") == "lowball" else "declined"
	_farewell("\"%s\"" % _line(visitor["id"], "decline"))

func _buy(price: int) -> void:
	if price > money:
		ui.toast("You don't have $%d." % price)
		return
	if _free_slot(price) == Vector3.INF:
		ui.toast("Your shelves are full. Sell something first.")
		return
	var info: Dictionary = visitor["info"]
	money -= price
	_stamp_purchase(price)
	Sound.play("till", -3.0)
	_after_frames(1, _ring_sale)                         ## (the show of it is spread over a few frames: no hitch at the moment of the deal)
	if visitor.get("tx", "") != "lowball":
		visitor["tx"] = "bought"
	_rec(visitor["id"])["bought_from_them"] = int(_rec(visitor["id"])["bought_from_them"]) + 1
	if not "lowball" in visitor.get("standing", []):
		_standing(2, "fair")
		_remember(visitor["id"], "fair_deals")
		_trust(visitor["id"], 4)
	_rec(visitor["id"])["paid_total"] += price
	var found: Array = []
	for c: Dictionary in item["clues"]:
		if c["id"] in item["found"]:
			found.append(String(c["text"]))
	var bought := {"name": String(item["name"]), "kind": String(item["kind"]), "from": String(info["name"]), "day": day, "paid": price, "status": "shelf", "findings": found}
	if item.get("story", "") == "box" and visitor["id"] == "trapper":
		bought["amos_box"] = true
	bought["ledger_variant"] = ledger_variant(item)
	_record_ledger_variant(item)
	purchases.append(bought)
	if item.has("story"):
		story.moved(String(item["story"]), "owned", day, "", price)
	day_log["bought"] += 1
	day_log["spent"] += price
	if visitor.get("tutorial", false):
		_neds_tool_roll()
	_after_frames(2, func() -> void: ui.cash(-price))
	# the object goes onto a shelf
	var slot := _free_slot(price)
	var n := item_node
	item_node = null
	if slot != Vector3.INF and n != null:
		var g := n.global_transform
		n.get_parent().remove_child(n)
		add_child(n)
		n.global_transform = g
		var tw := create_tween()                             ## the door opens, it goes in, the door shuts
		_stocking = tw
		_doors(slot, 0.0, 1.0, 0.3, tw)
		tw.tween_property(n, "global_transform", _seat(n, slot), 0.7).set_trans(Tween.TRANS_SINE)
		_doors(slot, 1.0, 0.0, 0.3, tw)
	if not item.has("grime"):
		item["grime"] = 1.0                                  ## straight out of an attic: it wants a clean
	var it := item
	stock.append({"item": it, "paid": price, "node": n, "slot": slot, "record": bought})
	if it.has("secret_mark"):
		town["secrets"] = int(town.get("secrets", 0)) + 1
	_relayout_shelves(true, n)                            ## (the new one is on its way: the rest make room)
	_after_frames(3, func() -> void:
		Condition.ensure(it)                             ## ...and tarnish or rust, if it's that kind of piece (scripts/condition.gd)
		if n != null and is_instance_valid(n):
			_grime(n, it))
	pivot.scale = Vector3.ONE
	visitor["just_bought"] = stock[-1]
	var farewell := "\"%s\"" % _line(visitor["id"], "accept")
	_after_frames(5, func() -> void: _farewell(farewell))

## Runs `cb` now when the shots are off (tests), else after `n` frames, so one frame never carries a whole deal's worth of work.
func _after_frames(n: int, cb: Callable) -> void:
	if not cinematics:
		cb.call()
		return
	for i in n:
		await get_tree().process_frame
	cb.call()

const PRICEY := 150                        ## pay this much or more and the piece goes in the glass case, not on a shelf

## Where a bought piece goes: a pricey one into the glass case while there's room, everything else on the shelves. Only what you own
## is ever on show: a new week starts with the displays empty.
func _free_slot(price: int = 0) -> Vector3:
	if price >= PRICEY:
		for spot: Vector3 in shop["decor"]:
			var taken := false
			for st: Dictionary in stock:
				if st["slot"] == spot:
					taken = true
			if not taken:
				return spot
	return _free_shelf()

## How a piece sits at `slot`: upright, facing into the room (from a side wall's shelves) or out to the customers (in the case),
## its base resting on the surface, slightly smaller than in the hand.
func _seat(n: Node3D, slot: Vector3) -> Transform3D:
	var yaw := PI                                         ## in the case: facing the customers
	if slot.z < -3.0:
		yaw = 0.0                                         ## the front wall's shelves: facing you
	elif slot.x < -2.0:
		yaw = PI * 0.5                                    ## left wall's shelves: facing into the room
	elif absf(slot.x) > 1.0 and slot in shop["decor"]:
		yaw = PI * 0.5 * signf(slot.x)                    ## a corner bay: its glass looks out sideways, so the piece faces that way, not the front of the counter
	var sc := 0.78 if slot in shop["decor"] else 0.9
	var box := AABB()
	var first := true
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		if (mi as MeshInstance3D).has_meta("clue") or (mi as MeshInstance3D).has_meta("marker"):
			continue
		var b := Models._rel(n, mi as Node3D) * (mi as MeshInstance3D).get_aabb()
		box = b if first else box.merge(b)
		first = false
	var basis := Basis(Vector3.UP, yaw) * Basis.from_scale(Vector3.ONE * sc)
	var low := Models.lowest(n)                           ## (its real underside: a tilted part's box reaches lower than it does)
	var centre := basis * Vector3(box.get_center().x, low if low != INF else box.position.y, box.get_center().z)
	Models.set_floor(n, slot.y)
	return Transform3D(basis, slot_world(slot, n) + Vector3(0, 0.004, 0) - centre)

## How wide a piece stands on its shelf (the invisible box round it, along the shelf), as it is seated there.
func _shelf_span(n: Node3D) -> float:
	if n == null or not is_instance_valid(n):
		return 0.15
	if n.has_meta("shelf_span"):
		return float(n.get_meta("shelf_span"))
	var box := AABB()
	var first := true
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		if (mi as MeshInstance3D).has_meta("clue") or (mi as MeshInstance3D).has_meta("marker"):
			continue
		var b := Models._rel(n, mi as Node3D) * (mi as MeshInstance3D).get_aabb()
		box = b if first else box.merge(b)
		first = false
	var span := box.size.x * 0.9                          ## (seated, its own x runs along the shelf, at the shelf scale)
	n.set_meta("shelf_span", span)
	return span

## Where a shelf place really is. A shelf has two bays, one behind each door, and the places take turns between them. The pieces in a
## bay stand side by side, each in its own box with a hand's width between boxes, the whole row centred in the bay; a crowded bay
## closes the gaps up, but never into each other. (The case's places are as they are.)
func slot_world(slot: Vector3, mine: Node3D = null) -> Vector3:
	var m: Dictionary = shelf_meta.get(slot, {})
	if m.is_empty():
		return slot
	var bay := int(m["idx"]) % 2
	var row: Array = []                                    ## [idx, width] of every piece in this bay, and this one
	var found := false
	for st: Dictionary in stock:
		var m2: Dictionary = shelf_meta.get(st["slot"], {})
		if not m2.is_empty() and m2["group"] == m["group"] and int(m2["idx"]) % 2 == bay:
			row.append([int(m2["idx"]), _shelf_span(st["node"])])
			found = found or st["slot"] == slot
	if not found:
		row.append([int(m["idx"]), _shelf_span(mine)])
	row.sort_custom(func(a: Array, b: Array) -> bool: return int(a[0]) < int(b[0]))
	var total := 0.0
	for e: Array in row:
		total += float(e[1])
	var room := 0.54                                       ## the bay's clear width
	var gap := clampf((room - total) / maxf(1.0, float(row.size() - 1)), 0.025, 0.06)
	var width := total + gap * float(row.size() - 1)
	var x := (-0.31 if bay == 0 else 0.31) - width * 0.5
	for e: Array in row:
		if int(e[0]) == int(m["idx"]):
			return (m["base"] as Vector3) + (m["axis"] as Vector3) * (x + float(e[1]) * 0.5) * float(m["k"])
		x += float(e[1]) + gap
	return slot

## Shifts the pieces on the shelves to where they now belong (one came or went).
func _relayout_shelves(animate := true, except: Node3D = null) -> void:
	for st: Dictionary in stock:
		var n: Node3D = st["node"]
		if n == null or not is_instance_valid(n) or not shelf_meta.has(st["slot"]) or st == restore_st or n == except:
			continue
		var home := _seat(n, st["slot"])
		if n.global_position.distance_to(home.origin) < 0.004:
			continue
		if animate:
			create_tween().tween_property(n, "global_transform", home, 0.45).set_trans(Tween.TRANS_SINE)
		else:
			n.global_transform = home

## The next free place on the shelves: the emptiest bay first (so pieces spread across every shelf and both doors before any bay is
## shared by three), eye level first among equals. A bay with room is never passed over for one that is crowded.
func _free_shelf() -> Vector3:
	var crowd := {}
	for st: Dictionary in stock:
		var m: Dictionary = shelf_meta.get(st["slot"], {})
		if not m.is_empty():
			var key := "%s/%d" % [m["group"], int(m["idx"]) % 2]
			crowd[key] = int(crowd.get(key, 0)) + 1
	var best := Vector3.INF
	var best_load := 999
	for s: Vector3 in shelf_slots:
		if stock.any(func(st: Dictionary) -> bool: return st["slot"] == s):
			continue
		var m: Dictionary = shelf_meta.get(s, {})
		var n := 0 if m.is_empty() else int(crowd.get("%s/%d" % [m["group"], int(m["idx"]) % 2], 0))
		if n < best_load:
			best = s
			best_load = n
	return best

# ---- selling to someone who came to sell -----------------------------------------------------------------------------------------

## What each of the townspeople would take off your shelves, and the most they can pay for one piece.
const TASTES := {"trapper": {"cats": ["instruments", "curios"], "purse": 110}, "widow": {"cats": ["household", "folk art"], "purse": 130},
	"kid": {"cats": ["toys", "curios"], "purse": 60}, "collector": {"cats": ["watches", "instruments"], "purse": 220},
	"drifter": {"cats": ["curios", "household"], "purse": 70}}
const TOWN_EYE := 0.4                      ## how often a townsperson sees through a copy

## What they would pay for `st`: about what it is worth (a copy that fools them, as a plain example), less than a buyer after it.
func offer_price(st: Dictionary) -> int:
	var it: Dictionary = st["item"]
	var worth := float(it["base"]) if it["fake"] else float(it["value"])
	var steady := RandomNumberGenerator.new()                  ## the same figure however often it is asked
	steady.seed = hash([game_seed, day, visitor.get("id", ""), it.get("wear_seed", 0), it["kind"]])
	var good_name := 1.0 + float(standing - STANDING_START) / 500.0
	return maxi(5, roundi(worth * steady.randf_range(1.0, 1.15) * good_name / 5.0) * 5)

## The pieces this caller would look at: their kind of thing, within their purse, not what they just sold you, nothing of the story's.
func offerable() -> Array:
	var taste: Dictionary = TASTES.get(visitor.get("id", ""), {})
	if taste.is_empty() or visitor.get("type", "") != "seller" or visitor.get("tutorial", false) or visitor.has("story") or visitor.get("epilogue", false):
		return []
	return stock.filter(func(st: Dictionary) -> bool: return st["item"]["cat"] in taste["cats"] and st != visitor.get("just_bought", {}) \
		and not st["item"].has("story") and offer_price(st) <= int(taste["purse"]))

## Their business done: before they go, a chance to sell them something, if you have what they'd like.
func _farewell(text: String) -> void:
	if figure == null or not is_instance_valid(figure) or visitor.get("shelf_offer", false) or offerable().is_empty():
		_leave(text)
		return
	visitor["shelf_offer"] = true
	var info: Dictionary = visitor["info"]
	if item_node != null:
		var n := item_node
		item_node = null
		create_tween().tween_property(pivot, "scale", Vector3.ONE * 0.01, 0.25).finished.connect(n.queue_free)
	state = "sell"
	_shop_view()
	ui.hide_choices()
	_say(info["name"], text + "\n(They glance along your shelves.)")
	ui.show_offer_start()

func offer_choose() -> void:
	ui.show_offer_pieces(offerable())

func offer_piece(st: Dictionary) -> void:
	var info: Dictionary = visitor["info"]
	var it: Dictionary = st["item"]
	if it["fake"] and rng.randf() < TOWN_EYE:
		if Items.known_fake(it):
			_standing(-8, "fraud")
		_leave("(They turn the %s over, frown, and hand it back.)" % String(it["name"]).to_lower())
		return
	var price := offer_price(st)
	visitor["deal"] = st
	visitor["deal_price"] = price
	visitor.erase("asked_more")
	## [placeholder line, for the owner's own words] they look it over and name their price
	_say(info["name"], "(They'd pay $%d for the %s.)" % [price, String(it["name"]).to_lower()])
	ui.show_offer_price(price, piece_cost(st), true)

## Asking a townsperson for more, once: they pay about 15% more if they trust you enough and it is still within their purse; if not,
## they put it down and go. (Trust 60, the usual, is about an even chance; a friend more, a wary one less.)
const ASK_MORE := 0.15
func offer_more() -> void:
	if not visitor.has("deal") or visitor.get("asked_more", false):
		return
	visitor["asked_more"] = true
	var info: Dictionary = visitor["info"]
	var st: Dictionary = visitor["deal"]
	var taste: Dictionary = TASTES.get(visitor.get("id", ""), {})
	var more := roundi(float(visitor["deal_price"]) * (1.0 + ASK_MORE) / 5.0) * 5
	var trust := int(_rec(visitor["id"])["trust"])
	var chance := clampf(0.2 + float(trust) * 0.005, 0.15, 0.75)
	if more > int(taste.get("purse", 0)) or rng.randf() >= chance:
		visitor.erase("deal")
		## [placeholder line, for the owner's own words] too much: they put it back and go
		_leave("(They shake their head, set the %s down and head for the door.)" % String(st["item"]["name"]).to_lower())
		return
	visitor["deal_price"] = more
	## [placeholder line, for the owner's own words] they agree to the higher price
	_say(info["name"], "(They think it over, then nod: $%d.)" % more)
	ui.show_offer_price(more, piece_cost(st), false)

func offer_accept() -> void:
	if not visitor.has("deal"):
		return
	var deal: Dictionary = visitor["deal"]
	var price: int = visitor["deal_price"]
	var it: Dictionary = deal["item"]
	money += price
	Sound.play("till", -3.0)
	_after_frames(1, _ring_sale)
	day_log["sold"] += 1
	day_log["earned"] += price
	day_log["profit"] += price - int(deal["paid"])
	week_profit += price - int(deal["paid"])
	var sold: Dictionary = deal.get("record", {})
	sold["status"] = "sold"
	sold["sold_day"] = day
	sold["sold_for"] = price
	sold["to"] = String(visitor["info"]["name"])
	_rec(visitor["id"])["sold_to_them"] = int(_rec(visitor["id"])["sold_to_them"]) + 1
	_trust(visitor["id"], 3)
	_stamp_sale(price, piece_cost(deal))
	ui.cash(price)
	_sale_note(price, piece_cost(deal))
	if deal["node"] != null and is_instance_valid(deal["node"]):
		(deal["node"] as Node3D).queue_free()
	stock.erase(deal)
	_relayout_shelves()
	visitor.erase("deal")
	_leave("(Sold. They tuck it under their arm.)")

## Goodbye without a sale.
func offer_end() -> void:
	visitor.erase("deal")
	_leave("(They nod and head for the door.)")

# ---- buyers ------------------------------------------------------------------------------------------------------------------------

func _buyer_arrived(info: Dictionary) -> void:
	state = "sell"
	var id: String = visitor["id"]
	var choices := _buyer_choices(id)
	var named := _asked_line(id, choices)
	var text := "\"%s\"" % _line(id, "greet")
	if DialogueManager.dice(_ctx(id), id, "aside?").randf() < 0.5:
		var aside := _try_line(id, "aside")
		if aside != "":
			text += "\n\"%s\"" % aside
	var req := "" if named != "" else _try_line(id, "request")     ## a standing order, a commission, or how it all turned out
	if req != "":
		text += "\n\"%s\"" % req
	if day == 1 and day_log["sold"] == 0 and named == "" and req == "" and choices.size() == 1 and choices[0]["item"].get("kind") == "music_box":
		var request := "A music box would suit the lodge. May I see yours?" if id == "decorator" else "Is that a music box on the shelf? May I see it?"
		_say(info["name"], text + '\n\"%s\"' % request)
		ui.show_present_choices(choices)
		return
	if choices.is_empty():
		visitor["tx"] = "declined"
		_say(info["name"], text + "\n\"%s\"" % _line(id, "empty"))
		_later(2.5 + text.length() * 0.03, func() -> void: _leave("\"%s\"" % _line(id, "farewell")))
		return
	var asked := named if named != "" else (_buyer_request(id, choices) if req == "" else "")
	_say(info["name"], text + "\n\"%s\"" % (asked if asked != "" else _line(id, "browse")))
	ui.show_present_choices(choices)

## You choose which piece to show the buyer (they never pick by its hidden value). An expert sees through a copy every time;
## an amateur only sometimes. Otherwise they make an offer from what the piece really is.
func present(st: Dictionary) -> void:
	var info: Dictionary = visitor["info"]
	var it: Dictionary = st["item"]
	if it["fake"] and rng.randf() < float(info.get("eye", 1.0)):
		state = "refused"                                ## no sale can go through while they say so and leave
		if Items.known_fake(it):
			_standing(-8, "fraud")                       ## you had found its tell, and offered it anyway
		_caught_fake(it)
		_say(info["name"], "\"%s\"" % _line(visitor["id"], "spot_fake", {"item_name": it["name"], "item_cat": it["cat"], "item_kind": it["kind"]}))
		var seen: Array = visitor.get("seen", [])
		seen.append(st)
		visitor["seen"] = seen
		if visitor.get("many", false) and not _rent_choices().is_empty():
			_later(3.0, func() -> void: _offer_more("\"%s\"" % _line(visitor["id"], "more")))
			return                                       ## rent day: they turn that one down, not the whole shop
		visitor["tx"] = "declined"
		_later(3.5, func() -> void: _leave("\"%s\"" % _line(visitor["id"], "farewell")))
		return
	visitor["deal"] = st
	var worth := float(it["value"]) if not it["fake"] else float(it["base"])     ## a copy that fools them is priced as a plain example
	var good_name := 1.0 + float(standing - STANDING_START) / 500.0
	if visitor.get("many", false):
		good_name *= 0.9                                 ## rent day: they know you need the money
	var id: String = visitor["id"]
	var r := _rec(id)
	var req := _request_for(id, it)
	if not req.is_empty():
		good_name *= 1.0 + float(req["bonus"])           ## what they asked you to find: over the odds, as promised
	if NpcMemory.has_flag(r, "patron") or NpcMemory.has_flag(r, "recommends"):
		good_name *= 1.05
	if NpcMemory.has_flag(r, "wary"):
		good_name *= 0.95
	ask = maxi(5, roundi(worth * float(info["pays"]) * good_name * rng.randf_range(0.85, 1.05) / 5.0) * 5)
	patience = int(info["patience"])
	var remarks := ""
	if it.get("story", "") == "box" and "dedication" in it.get("found", []):
		remarks = '\"Christmas 1931... I wonder who Edward was.\"\n'
	elif it.get("restored", false) and not FrontierItems.has_kind(it["kind"]):
		remarks = '\"Someone took good care of this.\"\n'
	for moment: String in ["frontier_restored", "frontier_mended"]:
		var said := _frontier_line(id, moment, it)
		if said != "":
			remarks += "\"%s\"\n" % said
	_say(info["name"], remarks + "\"%s\"\n(Your cost: $%d.)" % [_line(id, "offer"), piece_cost(st)])
	ui.show_buyer_actions(ask)

func sell_accept() -> void:
	var deal: Dictionary = visitor["deal"]
	var id: String = visitor["id"]
	var r := _rec(id)
	var it: Dictionary = deal["item"]
	var sold_line := _line(id, "sold")                   ## said before the request is struck off: "that completes the request"
	money += ask
	Sound.play("till", -3.0)
	_after_frames(1, _ring_sale)
	day_log["sold"] += 1
	day_log["earned"] += ask
	day_log["profit"] += ask - int(deal["paid"])
	var sold: Dictionary = deal.get("record", {})
	sold["status"] = "sold"
	sold["sold_day"] = day
	sold["sold_for"] = ask
	sold["to"] = String(visitor["info"]["name"])
	if it.has("story"):
		story.moved(String(it["story"]), "sold", day, id, ask)
	if id == "collector_b" or id == "decorator":
		town["pell_sales" if id == "collector_b" else "jo_sales"] += 1
	r["sold_to_them"] = int(r["sold_to_them"]) + 1
	var req := _request_for(id, it)
	if not req.is_empty():
		(r["active_requests"] as Array).erase(req)
		(r["completed_requests"] as Array).append(req)
		_standing(2, "request")
		_trust(id, 3)
	if it["fake"] and id == "decorator":
		(town["jo_fakes"] as Array).append(day)          ## she didn't see it; one of her guests will
	visitor["tx"] = "sold"
	visitor["sold_name"] = String(it["name"])
	week_profit += ask - int(deal["paid"])
	_stamp_sale(ask, piece_cost(deal))
	ui.cash(ask)
	_sale_note(ask, piece_cost(deal))
	if deal["node"] != null and is_instance_valid(deal["node"]):
		(deal["node"] as Node3D).queue_free()
	stock.erase(deal)
	_relayout_shelves()
	visitor.erase("deal")
	visitor.erase("tactics")                             ## each piece is its own argument
	visitor["bought"] = int(visitor.get("bought", 0)) + 1
	if visitor.get("many", false) and int(visitor.get("bought", 0)) < RENT_DAY_PIECES and not _rent_choices().is_empty():
		_offer_more("\"%s\"\n\"%s\"" % [sold_line, _line(id, "more")])
		return
	_leave("\"%s\"" % sold_line)

## Not for sale, or nothing to show them.
func sell_decline() -> void:
	var id: String = visitor["id"]
	if visitor.get("tx", "") != "sold":
		visitor["tx"] = "declined"
	_leave("\"%s\"" % _line(id, "decline"))

## Rent day: the buyer would look at something else, if you have it.
func _offer_more(line: String) -> void:
	var info: Dictionary = visitor["info"]
	state = "sell"
	visitor["round"] = int(visitor.get("round", 0)) + 1
	_say(info["name"], line)
	ui.show_present_choices(_rent_choices())

## What a rent-day buyer would still look at: pieces they collect that they haven't already turned down.
func _rent_choices() -> Array:
	var info: Dictionary = visitor["info"]
	var seen: Array = visitor.get("seen", [])
	return _buyer_choices(String(visitor["id"])).filter(func(st: Dictionary) -> bool: return not st in seen)

func sell_push() -> void:
	var info: Dictionary = visitor["info"]
	var id: String = visitor["id"]
	patience -= 1
	if rng.randf() < 0.55 and patience > 0:
		ask = roundi(ask * 1.12 / 5.0) * 5
		if patience <= 1:                                ## their last word: push again and they walk, so it says so
			_say(info["name"], "\"%s\"" % _line(id, "push_last"))
		else:
			_say(info["name"], "\"%s\"" % _line(id, "push_up"))
		ui.show_buyer_actions(ask)
	else:
		if visitor.get("tx", "") != "sold":
			visitor["tx"] = "walked"
		_leave("\"%s\"" % _line(id, "push_walk"))

# ---- what people say: the dialogue database (data/dialogue), the town's calendar, and what each caller remembers ----------------

var events: TownEvents = TownEvents.new(DEFAULT_SEED)
var talk_turn := 0                         ## lines said so far, for the dialogue's own dice
var rent_paid_total := 0
var fallbacks := 0                         ## times nobody had a line that fit (the dialogue test wants none)
var repeats := 0                           ## times someone said exactly what they said last time in the same moment (the test wants none)
var _last_said := {}

## The moment, as the dialogue's conditions see it.
func _ctx(id: String) -> Dictionary:
	talk_turn += 1
	var r := _rec(id)
	var c := {"seed": game_seed, "day": day, "turn": talk_turn, "events": events.active(day, town), "happened": _happened(),
		"weather": events.weather(day), "town": town, "rep": rep, "patience": patience, "price": ask, "prev_item": String(r.get("prev_item", "")),
		"name": String((visitor.get("info", {}) as Dictionary).get("name", ""))}
	var it: Dictionary = item
	if visitor.get("type", "") == "buyer":
		it = (visitor["deal"] as Dictionary)["item"] if visitor.has("deal") else {}
	if not it.is_empty():
		c["item_name"] = it["name"]
		c["item_cat"] = it["cat"]
		c["item_kind"] = it["kind"]
		c["found"] = _found_types(it)
		c["restored"] = Mechanism.fixed(it)
		c["repaired"] = (it.get("repair", {}) as Dictionary).get("done", [])
		c["has_wanted"] = not _request_for(id, it).is_empty()
	else:
		c["has_wanted"] = _request_in_stock(id)
	return c

## The town's events that have started by today (some may be over).
func _happened() -> Array:
	var out: Array = []
	for ev: String in TownEvents.CALENDAR.keys():
		if events.has_happened(ev, day, town):
			out.append(ev)
	if events.has_happened("fake_rumors", day, town):
		out.append("fake_rumors")
	return out

## What kinds of thing you've found on a piece: "mark" (a genuine maker's mark), "damage", "tell" (it's a copy), "good".
static func _found_types(it: Dictionary) -> Array:
	var out: Array = []
	for c: Dictionary in it.get("clues", []):
		if not c["id"] in it.get("found", []):
			continue
		if c.get("observation", false):
			continue                                        ## (nothing to bargain with)
		var t := "good"
		if c.get("fake", false):
			t = "tell"
		elif c.get("damage", false):
			t = "damage"
		elif String(c["id"]) in Items.MARK_IDS:
			t = "mark"
		if not t in out:
			out.append(t)
	return out

## What `id` says now in `cat` (always something: a plain fallback if none of their lines fit), its effects applied.
func _line(id: String, cat: String, extra: Dictionary = {}) -> String:
	var c := _ctx(id)
	c.merge(extra, true)
	var e := DialogueManager.say(id, cat, _rec(id), c)
	ui.mood = cat                                    ## (their voice takes the moment)
	if e.get("fallback", false):
		fallbacks += 1
		print("dialogue: nothing fits for %s / %s on day %d" % [id, cat, day])
	_heard_check(id, cat, String(e["id"]))
	_apply(id, e)
	return String(e["say"])

func _heard_check(id: String, cat: String, line_id: String) -> void:
	var k := id + "/" + cat
	if line_id != "" and _last_said.get(k, "") == line_id and DialogueManager.lines_of(id, cat).size() > 1:
		repeats += 1
		print("dialogue: %s said %s twice running on day %d" % [id, line_id, day])
	_last_said[k] = line_id

## A frontier antique's own line for this moment ("" if this piece or this caller has none that fits).
func _frontier_line(id: String, cat: String, it: Dictionary) -> String:
	if it.is_empty() or not FrontierItems.has_kind(String(it.get("kind", ""))) or visitor.has("story") or visitor.get("epilogue", false):
		return ""
	var c := _ctx(id)
	c["item_kind"] = it["kind"]
	c["restored"] = Mechanism.fixed(it)
	c["repaired"] = (it.get("repair", {}) as Dictionary).get("done", [])
	var e := DialogueManager.pick(id, cat, _rec(id), c)
	if e.is_empty():
		return ""
	_heard_check(id, cat, String(e["id"]))
	return String(e["say"])

## True if what they'd say in `cat` now is nothing special: a story beat or an answer to what you did keeps its place.
func _ordinary(id: String, cat: String) -> bool:
	return int(DialogueManager.pick(id, cat, _rec(id), _ctx(id), false).get("priority", 0)) <= 0

## A seller's grumble about the offer for a frontier piece, once a visit.
func _haggle_line(id: String) -> String:
	if visitor.get("grumbled", false):
		return ""
	var said := _frontier_line(id, "frontier_haggle", item)
	if said != "":
		visitor["grumbled"] = true
	return said

## A buyer asks after one of the frontier kinds among the pieces they could be shown.
func _buyer_request(id: String, choices: Array) -> String:
	var kinds: Array = []
	for st: Dictionary in choices:
		var kind := String(st["item"].get("kind", ""))
		if FrontierItems.has_kind(kind) and not kind in kinds:
			kinds.append(kind)
	if kinds.is_empty():
		return ""
	var pick: int = DialogueManager.dice(_ctx(id), id, "frontier?").randi() % kinds.size()
	for st: Dictionary in choices:
		if st["item"].get("kind", "") == kinds[pick]:
			return _frontier_line(id, "frontier_request", st["item"])
	return ""

## The same for the moments that are optional (an aside, a request): "" if nothing fits.
func _try_line(id: String, cat: String) -> String:
	var e := DialogueManager.pick(id, cat, _rec(id), _ctx(id))
	if e.is_empty():
		return ""
	_heard_check(id, cat, String(e["id"]))
	_apply(id, e)
	return String(e["say"])

## A line's effects beyond the caller's own record (which DialogueManager.remember has done): the town, the shop's name, orders.
func _apply(id: String, e: Dictionary) -> void:
	var d: Dictionary = e.get("do", {})
	if d.has("standing"):
		_standing(int(d["standing"]), "story")
	if d.has("town"):
		for k: String in (d["town"] as Dictionary).keys():
			town[k] = int(town.get(k, 0)) + int(d["town"][k])
	if d.has("request"):
		_add_request(id, d["request"])
	if String(d.get("flag", "")) == "employed":
		_rec(id)["employed"] = true                      ## he has work: no more desperate nights

## A buyer's standing order: find them a kind of piece and they'll pay over the odds, for a while.
func _add_request(id: String, req: Dictionary) -> void:
	var r := _rec(id)
	var kind := String(req.get("kind", ""))
	for q: Dictionary in r["active_requests"]:
		if q["kind"] == kind:
			return
	var days := int(req.get("days", 7))
	(r["active_requests"] as Array).append({"kind": kind, "bonus": float(req.get("bonus", 0.25)), "from_day": day, "until_day": day + days})
	var what := String(Items.kind_info(kind)["name"]).to_lower() if Items.KINDS.has(kind) else kind.replace("_", " ")
	_note(id, "Asked you to find a %s, and will pay over the odds for it (until day %d)." % [what, day + days])

## The order of theirs this piece fills, or {}.
func _request_for(id: String, it: Dictionary) -> Dictionary:
	if it.is_empty() or it.get("fake", false):
		return {}
	for q: Dictionary in _rec(id)["active_requests"]:
		if q["kind"] == it.get("kind", ""):
			return q
	return {}

func _request_in_stock(id: String) -> bool:
	for st: Dictionary in stock:
		if not _request_for(id, st["item"]).is_empty():
			return true
	return false

## True if buyer `id` will look at this piece: it is what they collect, or the kind they have asked you to find (a copy too: whether
## they see through it is for them to say, and leaving it off the list would give it away).
func _looks_at(id: String, it: Dictionary) -> bool:
	return it["cat"] in wants(id) or _asked_for(id, it)

func _asked_for(id: String, it: Dictionary) -> bool:
	return _rec(id)["active_requests"].any(func(q: Dictionary) -> bool: return q["kind"] == it.get("kind", ""))

## The pieces to put before buyer `id`: what they asked for first, so it is never crowded off the list, then the rest of what they collect.
func _buyer_choices(id: String) -> Array:
	var first: Array = []
	var rest: Array = []
	for st: Dictionary in stock:
		if _asked_for(id, st["item"]):
			first.append(st)
		elif _looks_at(id, st["item"]):
			rest.append(st)
	return first + rest

## A buyer who came for something you have says so.
func _asked_line(id: String, choices: Array) -> String:
	if choices.is_empty() or not _asked_for(id, choices[0]["item"]):
		return ""
	return "I asked you about a %s. Have you got one for me?" % String(choices[0]["item"]["name"]).to_lower()

## What buyer `id` collects today. Once the lodge is open Jo buys toys too, for the guests' children's games room.
func wants(id: String) -> Array:
	var w: Array = (People.BUYERS[id]["want"] as Array).duplicate()
	w.append("frontier")
	if id == "decorator" and events.has_happened("lodge_open", day, town):
		w.append("toys")
	return w

## The morning's bookkeeping for everyone's stories: orders run out, Toby's savings, word getting back to Jo about a copy.
func _story_tick() -> void:
	for id: String in rep.keys():
		var r := _rec(id)
		var keep: Array = []
		for q: Dictionary in r["active_requests"]:
			if day <= int(q["until_day"]):
				keep.append(q)
		r["active_requests"] = keep
	var kid := _rec("kid")
	if int(kid["paid_total"]) >= 90:
		NpcMemory.set_flag(kid, "sled", day)              ## ninety dollars: the Flexible Flyer with red runners
	var jo := _rec("decorator")
	for d: int in town["jo_fakes"]:
		if day - d >= 2:
			NpcMemory.set_flag(jo, "burned", day)         ## a guest knew better

# ---- the Harlan affair (scripts/story.gd holds what happens; here it is put on the shop floor) -------------------------------------

var story := Story.new()
const STORY_PORCH := {"sheriff": "A lawman stamps the snow off his boots and looks up into the camera.",
	"mercer": "A silver-haired man in a long charcoal coat smiles up at the camera as if he knows it well."}

func _info_of(id: String) -> Dictionary:
	for book: Dictionary in [People.FOLK, People.PASSERS, People.BUYERS, People.STORY, People.ROBBERS]:
		if book.has(id):
			return book[id]
	return {}

## Asks the story who is due today and puts them among the day's callers (never more than one at the door: it is one queue). Returns
## the morning's news: {"mail", "income"}.
func _plan_story() -> Dictionary:
	var hostile: Array = rep.keys().filter(func(id: String) -> bool: return int(_rec(id)["robbed"]) > 0 or int(_rec(id)["trust"]) < 30)
	var plan := story.plan(day, {"hostile": hostile})
	var at := 1
	for e: Dictionary in plan["callers"]:
		var entry := e.duplicate()
		var id: String = entry["id"]
		var tutored := false
		var kept_legit := false
		for i in range(queue.size() - 1, -1, -1):
			var q: Dictionary = queue[i]
			if q["id"] == id and q["type"] in ["seller", "robber"]:      ## their ordinary call today gives way to this one
				tutored = tutored or bool(q.get("tutorial", false))
				kept_legit = kept_legit or bool(q.get("legit", false))
				queue.remove_at(i)
		if kept_legit and entry["type"] == "story":      ## the day's sure sale passes to another seller
			for q2: Dictionary in queue:
				if q2["type"] == "seller":
					q2["legit"] = true
					break
		if entry.has("story"):
			entry["hello"] = Story.ITEMS[entry["story"]]["hello"]
		if tutored:
			entry["tutorial"] = true
			if entry.has("story"):
				entry["hello"] = "Morning! You're the new fellow, then? Thought I'd see if you were buying.\"\n\"" + String(entry["hello"])
		if entry.get("epilogue", false):
			entry["hello"] = "You know, my brother used to say an old thing's only worth what someone's willing to give for it.\"\n\"Never quite agreed with him myself."
		if tutored or entry.get("enc", "") == "reed_word":
			queue.push_front(entry)
		else:
			queue.insert(mini(at, queue.size()), entry)
			at += 2
	if int(plan["income"]) > 0:
		money += int(plan["income"])
		day_log["earned"] += int(plan["income"])
	return plan

func _morning_post(plan: Dictionary) -> void:
	if int(plan["income"]) > 0:
		ui.toast("An envelope under the door: $%d, no note." % int(plan["income"]))
	var posts: Array = plan["mail"]
	if posts.is_empty():
		return
	if cinematics:
		ui.show_post(posts)
	else:
		ui.toast("The post has come: it is in the ledger.")

func _story_arrived() -> void:
	if String(visitor.get("enc", "")) == "recovery":
		_recovery_arrived()
		return
	state = "story"
	var enc: String = visitor["enc"]
	var d := story.open(enc, day)
	var choices: Array = d["choices"]
	if choices.is_empty():
		choices = [{"id": "bye", "label": "Thank you for telling me.", "kind": "go"}]
	_say(String(visitor["info"]["name"]), String(d["say"]))
	ui.show_story_actions(choices)

## One of your answers to a story caller.
func story_answer(choice: String) -> void:
	if state != "story" or visitor.get("leaving", false):
		return
	var enc: String = visitor["enc"]
	if enc == "recovery":
		_leave("\"Lock up careful.\"")
		return
	if choice == "bye":
		story.finish(enc, day)
		_leave("\"Good day to you.\"")
		return
	var r := story.answer(enc, choice, day)
	var sale: Dictionary = r["sell"]
	if not sale.is_empty():
		var st := _story_stock(String(sale["item"]))
		if not st.is_empty():
			_hand_over(st, int(sale["price"]), String(visitor["info"]["name"]))
	if int(r["pay"]) > 0:
		money += int(r["pay"])
		day_log["earned"] += int(r["pay"])
		week_profit += int(r["pay"])
		Sound.play("till", -3.0)
		ui.cash(int(r["pay"]))
		for id: String in story.held():                  ## what he came for goes with him
			var st2 := _story_stock(id)
			if not st2.is_empty() and story.state["items"][id].get("recover", false):
				_hand_over(st2, 0, String(visitor["info"]["name"]))
	if not (r["choices"] as Array).is_empty():
		_say(String(visitor["info"]["name"]), String(r["say"]))
		ui.show_story_actions(r["choices"])
		return
	_leave(String(r["say"]))

func _story_stock(id: String) -> Dictionary:
	for st: Dictionary in stock:
		if String(st["item"].get("story", "")) == id:
			return st
	return {}

## A Harlan piece leaves the shelf with the private buyer (or with Mercer's money already paid): it is back where he wants it.
func _hand_over(st: Dictionary, price: int, to: String) -> void:
	money += price
	if price > 0:
		Sound.play("till", -3.0)
		_ring_sale()
		ui.cash(price)
		day_log["sold"] += 1
		day_log["earned"] += price
		day_log["profit"] += price - int(st["paid"])
		week_profit += price - int(st["paid"])
	var rec: Dictionary = st.get("record", {})
	rec["status"] = "sold"
	rec["sold_day"] = day
	rec["sold_for"] = price
	rec["to"] = to
	story.moved(String(st["item"]["story"]), "mercer", day, to, price)
	if st["node"] != null and is_instance_valid(st["node"]):
		(st["node"] as Node3D).queue_free()
	if suspended == st:
		suspended = {}
	stock.erase(st)
	_relayout_shelves()

## Evidence is written down the moment the detail it rests on has been seen, on the mat or on a piece of your own.
func _case_frame() -> void:
	if not story.on() or story.over():
		return
	for st: Dictionary in stock:
		if st["item"].has("story"):
			_note_evidence(st["item"])
	if item.has("story"):
		_note_evidence(item)

func _note_evidence(it: Dictionary) -> void:
	var source := story.looked(it)
	if source == "box_inscription":
		ui.toast("E.H. The Harlan inventory lists this very box. See your private notes.")
	elif source != "":
		ui.toast("Written in your private notes: %s." % String(Story.CATEGORY_NAMES[Story.SOURCES[source][0]]).to_lower())

## From the ledger: ask Sheriff Reed to call. Today if the shop is still open to callers, otherwise tomorrow.
func send_word() -> void:
	if not story.can_send_word():
		return
	story.state["send_word"] = true
	var busy: bool = visitor.get("enc", "") == "reed_word" and state != "idle"
	if visits.hours != "closed" and not busy and not queue.any(func(q: Dictionary) -> bool: return q.get("enc", "") == "reed_word"):
		var was_empty := queue.is_empty()
		queue.push_front({"type": "story", "id": "sheriff", "enc": "reed_word"})
		day_total += 1
		if state == "idle" and (was_empty or visits.next_in < 0.0):
			_schedule_next()
		ui.toast("You've sent word. Sheriff Reed will call today.")
	else:
		ui.toast("You've sent word. Sheriff Reed will call tomorrow.")
