extends Node
class_name Mechanism
## The working insides of the mechanical pieces, and how they are repaired on the bench (Phase 4's prototypes, then the toy car, lantern, phone, camera, snow globe,
## dog bank, carved bear, duck decoy and jug):
##   compass       clean the dial, clean the case, back the hinge pin out, oil the hinge, seat the pin, work the lid, test the needle
##   pocket_watch  open the back, brush the movement clean, oil its three pivots, wind it, close the back
##   music_box     clean the case, open the lid, tighten the click spring's screw, wind it and listen
##   toy_car       clean the tin, wind it and listen, open the base, then a new mainspring (a broken one) or a brush through the works
##                 (a sound one), oil the arbors, close and fasten the base, wind it and watch it run
##   lantern       clean it, tip the globe back, change the wick, free the wick wheel, unscrew the filler cap, fill it, cap it, lower
##                 the globe and light it
##   candlestick_phone  clean it, listen, unscrew the mouthpiece, brush the packed carbon out, screw it back, pull the frayed cord,
##                 fit a new one at both ends, oil the switch hook, try the line, hang up
##   camera        clean it, hold the bellows to the light, then a patch (pinholes) or a brush through the folds (sound), polish the
##                 haze off the lens, oil the rails, run the front along them, free the shutter lever, fire the shutter
##   snow_globe    clean it, hold the dome to the light, peel the felt back, draw the stopper, then (a leaking one) top up the water
##                 and fit a new stopper, or (a full one) brush the old stopper and refit it; press the felt down, shake it
##   dog_bank      an old coin bank: clean the rust off it, then brush out the coin slot
##   carved_bear   a carving: clean it, then wax and buff the wood with the cloth
##   duck_decoy    a decoy: clean it, then polish each glass eye with the cloth
##   jug           clean it, draw the cork, brush out the neck, cork it again
##
## The Meshy models weren't made to come apart, so their geometry is fixed first, every time a piece is built (Models.build, then
## Mechanism.attach, then Dirt.prepare):
##   - the compass's card (its raised rose, needle and pivot cap) was fused into the body: it is cut out and hung on the dial's own
##     centre, where it turns and settles on north;
##   - the watch's back was a flat disc painted like the dial's paper: it is cut away, a hinged silver back takes its place (carrying
##     the hallmark struck on it), and behind it there is now a movement: a plate, a train of gears, a balance wheel, jewels, bridges;
##   - the music box gets the winding work it never had: a ratchet wheel on the key's arbor, the click that holds it, and the click
##     spring's screw;
##   - the toy car's underside was one flat sheet: a base plate is cut out of it, hinged at one end and held by tin tabs (cross-head
##     screws on the copy that gives itself away with them), carrying whatever is printed there; behind it, a tray with a coil spring in
##     its drum, a train of gears and the drive axle. Its wheels turn about their axles' true line (the model stands a little askew);
##   - the lantern's globe (modelled as one with its tank) is cut free with its wire guard, made see-through and hinged to tip back over
##     a new burner; its filler cap comes off a neck;
##   - the phone's earpiece, switch hook, mouthpiece and cord come apart from the stand: the cord bends as the earpiece lifts, there
##     is a transmitter behind the mouthpiece and a terminal box where the cord reaches the base;
##   - the camera's front standard comes apart from its case and slides on the rails, the bellows stretching after it (a twin of the
##     one modelled rail is laid on the left); its glass has a haze, a shutter behind it and a lever;
##   - the snow globe's felt is cut out of its base along its ten sides and hinged, over a recess with the filling hole and stopper.
## Every moving part turns about its own true pivot: the pin along the hinge's axis, the back about its hinge on the rim, each gear
## about its own arbor, the card about the dial's centre, the click about its stud, the screw along its own axis. New parts are low-poly
## primitives in flat colours, and each has a collision shape that follows it, so the tools and the loupe meet it where it is.
##
## Progress lives in the item: item["repair"] = {"done": [step ids], "dust": the movement's dust, "fixed": all done}. It survives the
## doorbell and saving; a step half-held when someone rings simply starts again.

const PROTOTYPES := ["compass", "pocket_watch", "music_box", "toy_car", "lantern", "candlestick_phone", "camera", "snow_globe", "dog_bank", "carved_bear", "duck_decoy", "jug"]
const FIX := {"compass": 0.14, "pocket_watch": 0.3, "music_box": 0.22, "toy_car": 0.1, "lantern": 0.18, "candlestick_phone": 0.2, "camera": 0.12, "snow_globe": 0.06, "dog_bank": 0.08, "carved_bear": 0.06, "duck_decoy": 0.05, "jug": 0.05}   ## a repaired mechanism's share of the price,
                                                          ## by kind (a running watch is worth far more than a freed lid), x quality
const FIX_SPRING := 0.45                   ## ...and a toy car that didn't run at all, given a new mainspring
const FIX_PATCH := 0.3                     ## ...and a camera whose leaking bellows are patched
const FIX_REFILL := 0.15                   ## ...and a snow globe topped up after it had leaked

## Each step: what to do, how. "clean": the piece's grime (or the named meshes') is down to `below`; "tool": hold `tool` at `target`
## for `hold` seconds (0: one touch; a target named in MULTI is several places, each done in turn); "brush": rub `target` with `tool`
## until the movement's dust is gone; "button": the card's button.
const STEPS := {
	"compass": [
		{"id": "dial", "text": "Clean the dial", "kind": "clean", "meshes": ["Dial", "Card"], "below": 0.12},
		{"id": "case", "text": "Clean the case", "kind": "clean", "below": 0.15},
		{"id": "pin_out", "text": "Unscrew the hinge screw", "kind": "tool", "tool": "screwdriver", "target": "pin", "hold": 1.0},
		{"id": "oil_hinge", "text": "Oil the hinge", "kind": "tool", "tool": "oiler", "target": "hinge", "hold": 0.0, "cost": 3, "uses": "clock oil"},
		{"id": "pin_in", "text": "Screw the hinge screw back in", "kind": "tool", "tool": "screwdriver", "target": "pin", "hold": 1.0},
		{"id": "lid", "text": "Work the lid", "kind": "button", "button": "Work the lid"},
		{"id": "needle", "text": "Turn it: the needle should settle on north", "kind": "test"},
	],
	"pocket_watch": [
		{"id": "open", "text": "Open the back (opening tool at the lip)", "kind": "tool", "tool": "case_opener", "target": "lip", "hold": 0.8},
		{"id": "brush", "text": "Brush the movement clean", "kind": "brush", "tool": "soft_brush", "target": "movement"},
		{"id": "oil", "text": "Oil the three jewelled pivots", "kind": "tool", "tool": "oiler", "target": "jewels", "hold": 0.0, "cost": 6, "uses": "watch oil"},
		{"id": "wind", "text": "Wind it", "kind": "button", "button": "Wind it"},
		{"id": "close", "text": "Close the back", "kind": "button", "button": "Close the back"},
	],
	"music_box": [
		{"id": "case", "text": "Clean the case", "kind": "clean", "below": 0.15},
		{"id": "lid", "text": "Open the lid", "kind": "button", "button": "Open the lid"},
		{"id": "click", "text": "Fit a new click spring and tighten its screw", "kind": "tool", "tool": "screwdriver", "target": "click_screw", "hold": 1.2, "cost": 8, "uses": "a click spring"},
		{"id": "comb", "text": "Pick the grit out of the comb", "kind": "tool", "tool": "tweezers", "target": "comb", "hold": 0.8},
		{"id": "play", "text": "Wind it and listen", "kind": "button", "button": "Wind it"},
	],
	"lantern": [
		{"id": "case", "text": "Clean the lantern", "kind": "clean", "below": 0.15},
		{"id": "tilt", "text": "Tip the glass back", "kind": "button", "button": "Tip it back"},
		{"id": "old_wick", "text": "Pull out the old wick", "kind": "tool", "tool": "pliers", "target": "wick", "hold": 0.8},
		{"id": "new_wick", "text": "Fit a new wick", "kind": "tool", "tool": "pliers", "target": "wick", "hold": 1.0, "cost": 3, "uses": "a new wick"},
		{"id": "wheel", "text": "Free the wick wheel with a drop of oil", "kind": "tool", "tool": "oiler", "target": "wheel", "hold": 0.0},
		{"id": "cap", "text": "Unscrew the filler cap by hand", "kind": "tool", "tool": "", "target": "cap", "hold": 1.0},
		{"id": "fill", "text": "Pour in the lamp oil from its bottle", "kind": "tool", "tool": "", "target": "filler", "hold": 1.0, "cost": 5, "uses": "lamp oil"},
		{"id": "cap_on", "text": "Screw the cap on", "kind": "button", "button": "Screw it on"},
		{"id": "shut", "text": "Lower the glass", "kind": "button", "button": "Lower it"},
		{"id": "light", "text": "Light it", "kind": "button", "button": "Strike a match"},
	],
	"dog_bank": [
		{"id": "case", "text": "Clean the rust off the bank", "kind": "clean", "below": 0.15},
		{"id": "slot", "text": "Brush the rust out of the coin slot", "kind": "brush", "tool": "rust_brush", "target": "slot", "meter": "slot"},
	],
	"carved_bear": [
		{"id": "case", "text": "Clean the carving", "kind": "clean", "below": 0.15},
		{"id": "wax", "text": "Wax and buff the wood with the cloth", "kind": "brush", "tool": "cloth", "target": "flank", "meter": "wax"},
	],
	"duck_decoy": [
		{"id": "case", "text": "Clean the decoy", "kind": "clean", "below": 0.15},
		{"id": "eye_l", "text": "Polish the left glass eye", "kind": "brush", "tool": "cloth", "target": "eye_l", "meter": "eye_l"},
		{"id": "eye_r", "text": "Polish the right glass eye", "kind": "brush", "tool": "cloth", "target": "eye_r", "meter": "eye_r"},
	],
	"jug": [
		{"id": "case", "text": "Clean the jug", "kind": "clean", "below": 0.15},
		{"id": "uncork", "text": "Draw the cork by hand", "kind": "tool", "tool": "", "target": "cork", "hold": 0.8},
		{"id": "neck", "text": "Brush out the neck", "kind": "brush", "tool": "soft_brush", "target": "neck", "meter": "neck"},
		{"id": "cork", "text": "Cork it again", "kind": "button", "button": "Cork it"},
	],
	"candlestick_phone": [
		{"id": "case", "text": "Clean the telephone", "kind": "clean", "below": 0.15},
		{"id": "listen", "text": "Lift the earpiece and listen", "kind": "button", "button": "Listen"},
		{"id": "old_cord", "text": "Pull out the frayed cord by hand", "kind": "tool", "tool": "", "target": "cord_ear", "hold": 1.0},
		{"id": "new_cord", "text": "Fit a new cord (screwdriver, at both terminals)", "kind": "tool", "tool": "screwdriver", "target": "cord_ends", "hold": 0.6, "cost": 6, "uses": "a cloth cord"},
		{"id": "hook", "text": "Oil the switch hook", "kind": "tool", "tool": "oiler", "target": "hook", "hold": 0.0},
		{"id": "test", "text": "Lift the earpiece again", "kind": "button", "button": "Try the line"},
		{"id": "hang", "text": "Hang it up", "kind": "button", "button": "Hang up"},
	],
}
## Targets that are several places.
const MULTI := {"jewels": ["jewel0", "jewel1", "jewel2"], "tabs": ["tab0", "tab1", "tab2", "tab3"], "arbors": ["arbor0", "arbor1", "arbor2"],
	"cord_ends": ["end_ear", "end_base"],
	"rails": ["rail0", "rail1"]}
## The toy car's steps: what comes before the works are looked at, what a broken or a sound spring then needs, and the rest. Until it has
## been wound and listened to, the card doesn't say which (it mustn't give away a fault you haven't found).
const CAR_FIRST := [
	{"id": "case", "text": "Clean the tin", "kind": "clean", "below": 0.15},
	{"id": "listen", "text": "Wind it and listen", "kind": "button", "button": "Wind it"},
	{"id": "tabs", "text": "Bend the base's folded tabs open (pliers, each one)", "kind": "tool", "tool": "pliers", "target": "tabs", "hold": 0.5},
	{"id": "plate", "text": "Swing the base plate open", "kind": "button", "button": "Open the base"},
]
const CAR_UNKNOWN := [{"id": "works", "text": "See to what the works need", "kind": "later"}]
const CAR_BROKEN := [
	{"id": "old_spring", "text": "Hook out the broken spring", "kind": "tool", "tool": "pliers", "target": "spring", "hold": 0.8},
	{"id": "new_spring", "text": "Fit a new mainspring", "kind": "tool", "tool": "pliers", "target": "spring", "hold": 1.0, "cost": 12, "uses": "a mainspring"},
]
const CAR_SOUND := [{"id": "brush", "text": "Brush the works clean", "kind": "brush", "tool": "soft_brush", "target": "movement"}]
const CAR_LAST := [
	{"id": "oil", "text": "Oil the three arbors", "kind": "tool", "tool": "oiler", "target": "arbors", "hold": 0.0, "cost": 4, "uses": "light oil"},
	{"id": "shut", "text": "Close the base plate", "kind": "button", "button": "Close the base"},
	{"id": "fold", "text": "Fold the tabs down again (pliers, each one)", "kind": "tool", "tool": "pliers", "target": "tabs", "hold": 0.5},
	{"id": "run", "text": "Wind it and watch it run", "kind": "button", "button": "Wind it"},
]
## The camera's, in the same way: which middle step it needs isn't said until its bellows have been looked at.
const CAM_FIRST := [
	{"id": "case", "text": "Clean the camera", "kind": "clean", "below": 0.15},
	{"id": "unfold", "text": "Open the camera: draw the front out on its rails", "kind": "button", "button": "Open it"},
	{"id": "light_check", "text": "Hold the bellows to the light", "kind": "button", "button": "To the lamp"},
]
const CAM_UNKNOWN := [{"id": "bellows_work", "text": "See to what the bellows need", "kind": "later"}]
const CAM_HOLED := [{"id": "patch", "text": "Glue a leather patch over the pinholes", "kind": "tool", "tool": "adhesive", "target": "pinholes", "hold": 1.0, "cost": 5, "uses": "bellows leather"}]
const CAM_SOUND := [{"id": "folds", "text": "Brush out the bellows' folds", "kind": "brush", "tool": "soft_brush", "target": "folds"}]
const CAM_LAST := [
	{"id": "polish", "text": "Polish the haze off the lens", "kind": "brush", "tool": "cloth", "target": "lens", "meter": "haze"},
	{"id": "rails", "text": "Oil the focusing rails, both sides", "kind": "tool", "tool": "oiler", "target": "rails", "hold": 0.0},
	{"id": "run", "text": "Run the front along its rails", "kind": "button", "button": "Run it"},
	{"id": "lever", "text": "Free the shutter lever with a drop of oil", "kind": "tool", "tool": "oiler", "target": "lever", "hold": 0.0},
	{"id": "fire", "text": "Fire the shutter", "kind": "button", "button": "Fire"},
	{"id": "fold", "text": "Fold the camera shut: slide the front home on its rails", "kind": "button", "button": "Fold it"},
]
## The snow globe's, the same way.
const GLOBE_FIRST := [
	{"id": "case", "text": "Clean the globe", "kind": "clean", "below": 0.15},
	{"id": "check", "text": "Hold the dome to the light", "kind": "button", "button": "To the light"},
	{"id": "felt", "text": "Lift the felt back by hand", "kind": "tool", "tool": "", "target": "felt", "hold": 0.8},
	{"id": "stopper", "text": "Draw out the stopper by hand", "kind": "tool", "tool": "", "target": "stopper", "hold": 0.8},
]
const GLOBE_UNKNOWN := [{"id": "water_work", "text": "See to what the globe needs", "kind": "later"}]
const GLOBE_LEAK := [
	{"id": "fill", "text": "Top it up with distilled water from the dropper", "kind": "tool", "tool": "", "target": "stopper", "hold": 1.2, "cost": 4, "uses": "distilled water"},
	{"id": "plug", "text": "Fit a new stopper by hand", "kind": "tool", "tool": "", "target": "stopper", "hold": 0.8, "cost": 2, "uses": "a stopper"},
]
const GLOBE_FULL := [
	{"id": "wash", "text": "Brush the old stopper clean", "kind": "brush", "tool": "soft_brush", "target": "loose"},
	{"id": "refit", "text": "Fit the stopper back by hand", "kind": "tool", "tool": "", "target": "stopper", "hold": 0.8},
]
const GLOBE_LAST := [
	{"id": "glue", "text": "Glue the felt back, pressing it flat", "kind": "brush", "tool": "adhesive", "target": "glue", "meter": "press"},
	{"id": "shake", "text": "Shake it", "kind": "button", "button": "Shake it"},
]
## What the appraisal says once it's done.
const FIXED_TEXT := {"compass": "repaired: the lid swings free and the needle finds north", "pocket_watch": "serviced: it runs and keeps time",
	"music_box": "repaired: it holds a full wind and plays",
	"lantern": "repaired: a new wick and fresh oil; it burns clean",
	"candlestick_phone": "repaired: a new cord and the switch hook oiled; the line is clear",
	"dog_bank": "restored: the coin slot is clear again",
	"carved_bear": "restored: waxed and buffed to a soft shine",
	"duck_decoy": "restored: both glass eyes polished bright",
	"jug": "restored: the neck brushed out and corked again"}

var root: Node3D
var item: Dictionary
var kind := ""
var parts := {}                            ## name -> Node3D (the parts this script moves)
var targets := {}                          ## name -> [Node3D, local point, radius]
var views := {}                            ## name -> the side (item space) it's reached from: turn that side to the eye
var _shapes := {}                          ## name -> CollisionShape3D in the piece's Hit body, following that part
var _hold := 0.0                           ## how long the right tool has been held on the step's target
var _holding := ""                         ## ...and which target that is
var still := false                         ## the game sets this: the button still down where it was pressed. A hold once begun then
                                           ## counts on, though the part moves out from under the tool (a pin backing out, a tab bending)
var _dabbed_now := false                  ## this press has given its touch (a dab of oil): lift before the next
var _mats: Array = []                      ## the movement's materials (dust dims them)
var _clean_cols: Array = []
var _run := 0.0                            ## the watch: seconds left running
var _tick_t := 0.0
var _osc := 0.0
var _pallet: Node3D                         ## the pallet fork, swinging as the balance beats
var _back := 0.0                           ## the watch's back: 0 shut .. 1 open
var _back_want := 0.0
var _card_a := 0.0                         ## the compass card's turn, and its swing
var _card_w := 0.0
var _turned := 0.0                         ## how far the compass has been turned since its needle came free
var _prev_q := Quaternion.IDENTITY
var _lid_jiggle := 0.0
var _test_armed := false
var _dabbed := {}                          ## the places of a several-place step done so far (this sitting): the jewels, tabs, arbors
var locked := false                        ## its works are beyond what's been learned: only cleaning counts
var on_bench := false                      ## the game sets this while the piece is on the bench
signal step_done(id: String, text: String)

# ---- building -----------------------------------------------------------------------------------------------------------------------

## Gives a freshly built piece its working parts (and fixes the model so they can move). Call right after Models.build.
static func attach(item_root: Node3D, it: Dictionary) -> Mechanism:
	var t0 := Perf.now()
	var m := _attach(item_root, it)
	Perf.add("  attach: _attach (build parts)", t0)
	t0 = Perf.now()
	ClueMount.mount(item_root, it)                          ## each detail goes with the part it is on
	Perf.add("  attach: ClueMount.mount", t0)
	if m != null:
		m.shut_lid()
	return m

static func _attach(item_root: Node3D, it: Dictionary) -> Mechanism:
	var k := String(it.get("kind", ""))
	if FrontierItems.has_kind(k):                            ## (scripts/frontier/frontier_bench.gd)
		return FrontierBench.attach_frontier(item_root, it)
	if not k in PROTOTYPES or not item_root.has_node("Hit"):
		return null
	ensure(it)
	var m := Mechanism.new()
	m.name = "Mechanism"
	m.root = item_root
	m.item = it
	m.kind = k
	item_root.add_child(m)
	match k:
		"compass":
			m._build_compass()
		"pocket_watch":
			m._build_watch()
		"music_box":
			m._build_box()
		"toy_car":
			m._build_car()
		"lantern":
			m._build_lantern()
		"candlestick_phone":
			m._build_phone()
		"camera":
			m._build_camera()
		"snow_globe":
			m._build_globe()
		"dog_bank":
			m._build_bank()
		"carved_bear":
			m._build_bear()
		"duck_decoy":
			m._build_duck()
		"jug":
			m._build_jug()
	m._apply_state()
	return m

static func of(item_root: Node3D) -> Mechanism:
	return item_root.get_node_or_null("Mechanism") as Mechanism if item_root != null and is_instance_valid(item_root) else null

static func ensure(it: Dictionary) -> void:
	if (String(it.get("kind", "")) in PROTOTYPES or FrontierItems.has_kind(String(it.get("kind", "")))) and not it.has("repair"):
		it["repair"] = {"done": [], "dust": 1.0, "fixed": false}

static func fixed(it: Dictionary) -> bool:
	return (it.get("repair", {}) as Dictionary).get("fixed", false)

static func done(it: Dictionary, id: String) -> bool:
	return id in ((it.get("repair", {}) as Dictionary).get("done", []) as Array)

## What a piece actually needs (not every one comes in worn): a hidden condition each piece has from its own wear, `pct` in a hundred
## pieces. item["needs"] overrides it (["*"]: everything, [] nothing: tests and the debug player). Only what it needs is asked of the
## player: a sound piece is cleaned and tried, not taken to bits.
static var all_needs := false              ## (tests) every piece needs everything
static func needs(it: Dictionary, key: String, pct: int) -> bool:
	if all_needs:
		return true
	var n: Variant = it.get("needs")
	if n is Array:
		return "*" in (n as Array) or key in (n as Array)
	return absi(hash("%s|%d|%s" % [it.get("kind", ""), int(it.get("wear_seed", 0)), key])) % 100 < pct

## step id -> [the need it belongs to, how common the need is], per kind. A step not listed here is always asked.
const NEED := {
	"music_box": {"click": ["spring_wear", 45], "comb": ["debris", 45]},
	"pocket_watch": {"open": ["movement", 65], "brush": ["movement", 65], "oil": ["movement", 65], "close": ["movement", 65]},
	"compass": {"pin_out": ["hinge", 60], "oil_hinge": ["hinge", 60], "pin_in": ["hinge", 60]},
	"lantern": {"old_wick": ["wick", 55], "new_wick": ["wick", 55], "wheel": ["wheel", 45], "cap": ["tank", 60], "fill": ["tank", 60], "cap_on": ["tank", 60]},
	"candlestick_phone": {"old_cord": ["cord", 50], "new_cord": ["cord", 50], "hook": ["hook", 45]},
	"carved_bear": {"wax": ["dry_wood", 60]},
	"duck_decoy": {"eye_l": ["eyes", 70], "eye_r": ["eyes", 70]},
	"jug": {"uncork": ["neck", 60], "neck": ["neck", 60], "cork": ["neck", 60]},
}

static func _wanted(it: Dictionary, kind: String, list: Array) -> Array:
	var table: Dictionary = NEED.get(kind, {})
	var out: Array = []
	for s: Dictionary in list:
		var need: Array = table.get(s["id"], [])
		if need.is_empty() or needs(it, String(need[0]), int(need[1])):
			out.append(s)
	if kind == "music_box" and not (needs(it, "spring_wear", 45) or needs(it, "debris", 45)):
		out = out.filter(func(s: Dictionary) -> bool: return String(s["id"]) != "lid")      ## (nothing inside to see to: the lid stays as it came)
	if kind == "compass" and not needs(it, "hinge", 60):
		out = out.filter(func(s: Dictionary) -> bool: return String(s["id"]) != "lid")      ## (a hinge that moves freely isn't worked)
	if kind == "lantern":                                    ## the glass only tips back for work inside it (the wick, the wheel)
		var inside := needs(it, "wick", 55) or needs(it, "wheel", 45)
		out = out.filter(func(s: Dictionary) -> bool: return inside or not String(s["id"]) in ["tilt", "shut"])
	if kind == "dog_bank" and not "corrosion" in Condition.layers(it):
		out = out.filter(func(s: Dictionary) -> bool: return String(s["id"]) != "slot")     ## (no rust: the slot is only dusty, and the surface brush has done it)
	return out

static func steps_of(it: Dictionary) -> Array:
	var kind := String(it.get("kind", ""))
	if FrontierItems.has_kind(kind):
		return FrontierBench.steps(it)
	if kind == "snow_globe":
		if not done(it, "check"):
			return [GLOBE_FIRST[0], GLOBE_FIRST[1]] + GLOBE_UNKNOWN + [GLOBE_LAST[1]]
		if not leaking(it) and not needs(it, "stopper", 35):
			return [GLOBE_FIRST[0], GLOBE_FIRST[1], GLOBE_LAST[1]]                ## sealed and sound: not opened
		return GLOBE_FIRST + (GLOBE_LEAK if leaking(it) else GLOBE_FULL) + GLOBE_LAST
	if kind == "camera":
		var needs_c: Array = CAM_UNKNOWN if not done(it, "light_check") else (CAM_HOLED if bellows_holed(it) else CAM_SOUND)
		var all_c: Array = CAM_FIRST + needs_c + CAM_LAST
		var skip_c := {}
		if not needs(it, "haze", 70):
			skip_c["polish"] = true
		if not needs(it, "rails", 50):
			skip_c["rails"] = true
			skip_c["run"] = true
		if not needs(it, "lever", 40):
			skip_c["lever"] = true
		if done(it, "light_check") and not bellows_holed(it) and not needs(it, "folds", 50):
			skip_c["folds"] = true
		return all_c.filter(func(s: Dictionary) -> bool: return not skip_c.has(s["id"]))
	if kind == "toy_car":
		if not done(it, "listen"):
			return [CAR_FIRST[0], CAR_FIRST[1]] + CAR_UNKNOWN + [CAR_LAST[3]]
		if not spring_broken(it) and not needs(it, "works", 50):
			return [CAR_FIRST[0], CAR_FIRST[1], CAR_LAST[3]]                       ## runs sweetly: not opened
		return CAR_FIRST + (CAR_BROKEN if spring_broken(it) else CAR_SOUND) + CAR_LAST
	return _wanted(it, kind, STEPS.get(kind, []))

## A toy car that came in with its mainspring broken (the clue you hear when you wind it).
static func spring_broken(it: Dictionary) -> bool:
	for c: Dictionary in it.get("clues", []):
		if c["id"] == "spring":
			return true
	return false

## The repair's share of the price. `known`: from what the player has found (a spring not yet heard isn't counted).
static func worth(it: Dictionary, known := false) -> float:
	var k := String(it.get("kind", ""))
	if k == "toy_car" and spring_broken(it) and (not known or "spring" in (it.get("found", []) as Array)):
		return FIX_SPRING
	if k == "camera" and bellows_holed(it) and (not known or "bellows" in (it.get("found", []) as Array)):
		return FIX_PATCH
	if k == "snow_globe" and leaking(it) and (not known or "water" in (it.get("found", []) as Array)):
		return FIX_REFILL
	return float(FIX.get(k, 0.0))

static func fixed_text(it: Dictionary) -> String:
	if FrontierItems.has_kind(String(it.get("kind", ""))):
		return FrontierBench.restored_text(it)
	if String(it.get("kind", "")) == "toy_car":
		return "repaired: a new mainspring, and it runs" if spring_broken(it) else "serviced: it runs freely"
	if String(it.get("kind", "")) == "camera":
		return "repaired: the bellows patched and light-tight; it focuses and fires" if bellows_holed(it) else "serviced: it focuses and fires"
	if String(it.get("kind", "")) == "snow_globe":
		return "repaired: topped up and sealed; the snow falls through clear water" if leaking(it) else "serviced: sealed, and the snow falls well"
	return FIXED_TEXT[it["kind"]]

## The step to do next ({} when it's all done).
static func next_step(it: Dictionary) -> Dictionary:
	for s: Dictionary in steps_of(it):
		if not done(it, s["id"]):
			return s
	return {}

static func _rel(r: Node3D, n: Node3D) -> Transform3D:
	return Dirt._rel(r, n)

static func _mat(c: Color, rough := 0.5, metal := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	m.metallic = metal
	return m

func _mesh_node(pname: String, mesh: Mesh, mat: Material, parent: Node3D, xf := Transform3D.IDENTITY) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = pname
	mi.mesh = mesh
	mi.material_override = mat
	mi.transform = xf
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi

## A collision shape for `node`'s mesh in the piece's Hit body, kept on the node as it moves.
func _collide(pname: String, mi: MeshInstance3D) -> void:
	var body := root.get_node("Hit") as StaticBody3D
	var cs := CollisionShape3D.new()
	cs.shape = mi.mesh.create_trimesh_shape() if mi.mesh is ArrayMesh else mi.mesh.create_convex_shape()
	cs.transform = _rel(root, mi)
	body.add_child(cs)
	_shapes[pname] = [cs, mi]

## The body's own collision shape, rebuilt after its mesh was cut.
func _recollide(mi: MeshInstance3D) -> void:
	var xf := _rel(root, mi)
	for cs in root.get_node("Hit").get_children():
		if cs is CollisionShape3D and (cs as CollisionShape3D).transform.is_equal_approx(xf) and not cs.has_meta("living_part"):
			(cs as CollisionShape3D).shape = mi.mesh.create_trimesh_shape()
			return

## Cuts the triangles `pick` chooses (it gets each triangle's centroid and normal in root space) out of `mi`'s mesh: `mi` keeps the
## rest, and the cut ones come back as a mesh in `mi`'s own space (null if none were picked).
func _cut(mi: MeshInstance3D, pick: Callable, corners := false) -> ArrayMesh:   ## (corners: a triangle also goes when all three of its corners pass `pick`)
	var xf := _rel(root, mi)
	var keep := ArrayMesh.new()
	var cut := ArrayMesh.new()
	var any := false
	for si in mi.mesh.get_surface_count():
		var arr := mi.mesh.surface_get_arrays(si)
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var nrm = arr[Mesh.ARRAY_NORMAL]
		var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] is PackedInt32Array else PackedInt32Array()
		if idx.is_empty():
			idx.resize(v.size())
			for k in v.size():
				idx[k] = k
		var ik := PackedInt32Array()
		var ic := PackedInt32Array()
		for k in range(0, idx.size() - 2, 3):
			var a := v[idx[k]]
			var b := v[idx[k + 1]]
			var c := v[idx[k + 2]]
			var n: Vector3 = (b - a).cross(c - a)
			if nrm is PackedVector3Array and (nrm as PackedVector3Array).size() == v.size():
				n = (nrm[idx[k]] as Vector3) + (nrm[idx[k + 1]] as Vector3) + (nrm[idx[k + 2]] as Vector3)
			var take: bool = pick.call(xf * ((a + b + c) / 3.0), (xf.basis * n).normalized())
			if corners and not take:
				take = pick.call(xf * a, Vector3.UP) and pick.call(xf * b, Vector3.UP) and pick.call(xf * c, Vector3.UP)
			(ic if take else ik).append_array([idx[k], idx[k + 1], idx[k + 2]])
		var mat := mi.get_surface_override_material(si)
		if mat == null:
			mat = mi.mesh.surface_get_material(si)
		for pair: Array in [[keep, ik], [cut, ic]]:
			if (pair[1] as PackedInt32Array).is_empty():
				continue
			var a2 := arr.duplicate()
			a2[Mesh.ARRAY_INDEX] = pair[1]
			(pair[0] as ArrayMesh).add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a2)
			(pair[0] as ArrayMesh).surface_set_material((pair[0] as ArrayMesh).get_surface_count() - 1, mat)
		any = any or not ic.is_empty()
	if not any:
		return null
	mi.mesh = keep
	for si in mi.get_surface_override_material_count():
		mi.set_surface_override_material(si, null)
	_recollide(mi)
	return cut

## Moves the marks (clues, wear) that sit within `radius` of `at` and near the plane through it facing `n` onto `part`, so they go with it.
func _carry_marks(part: Node3D, at: Vector3, n: Vector3, radius: float) -> void:
	for mi in root.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		if not m.has_meta("clue") or not m.visible:
			continue
		var holder: Node3D = m if m.get_parent() == root else m.get_parent() as Node3D     ## (wear sits on its own little frame)
		if holder == null or holder.get_parent() != root:
			continue
		var p := (_rel(root, m) * m.get_aabb()).get_center()      ## (a decal's mesh is built where it lies: its node sits at the origin)
		if (p - at).length() < radius and absf((p - at).dot(n)) < radius * 0.25:
			var xf_root := _rel(root, holder)
			root.remove_child(holder)
			part.add_child(holder)
			holder.transform = _rel(root, part).affine_inverse() * xf_root

## A gear: a toothed disc `r` across, `teeth` teeth, `thick` thick, about its own +Y axis.
## A flat coil: a spiral strip from radius r0 out to r1 in `turns` turns, `w` wide and `th` thick (the balance's hairspring).
static func spiral_mesh(r0: float, r1: float, turns: float, w: float, th: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var steps := int(turns * 16.0)
	for i in steps:
		var t0 := float(i) / float(steps)
		var t1 := float(i + 1) / float(steps)
		var a0 := t0 * turns * TAU
		var a1 := t1 * turns * TAU
		var p0 := Vector2.from_angle(a0) * lerpf(r0, r1, t0)
		var p1 := Vector2.from_angle(a1) * lerpf(r0, r1, t1)
		var o0 := Vector2.from_angle(a0)
		var o1 := Vector2.from_angle(a1)
		var q: Array = [Vector3(p0.x, th, p0.y) - Vector3(o0.x, 0, o0.y) * w * 0.5, Vector3(p0.x, th, p0.y) + Vector3(o0.x, 0, o0.y) * w * 0.5,
			Vector3(p1.x, th, p1.y) + Vector3(o1.x, 0, o1.y) * w * 0.5, Vector3(p1.x, th, p1.y) - Vector3(o1.x, 0, o1.y) * w * 0.5]
		st.set_normal(Vector3.UP)
		for v: int in [0, 1, 2, 0, 2, 3]:
			st.add_vertex(q[v])
		st.set_normal(Vector3.DOWN)
		for v: int in [0, 2, 1, 0, 3, 2]:
			st.add_vertex((q[v] as Vector3) - Vector3(0, th, 0))
	return st.commit()

static func gear_mesh(r: float, teeth: int, thick: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pts: Array[Vector2] = []
	for t in teeth:
		var a0 := TAU * float(t) / float(teeth)
		var s := TAU / float(teeth)
		for f: Array in [[0.0, 0.84], [0.2, 1.0], [0.5, 1.0], [0.7, 0.84]]:
			pts.append(Vector2.from_angle(a0 + s * float(f[0])) * r * float(f[1]))
	var h := thick * 0.5
	for i in pts.size():
		var p0 := pts[i]
		var p1 := pts[(i + 1) % pts.size()]
		for side: float in [1.0, -1.0]:                       ## the two faces, fanned from the arbor
			st.set_normal(Vector3(0, side, 0))
			var tri := [Vector3(0, side * h, 0), Vector3(p0.x, side * h, p0.y), Vector3(p1.x, side * h, p1.y)]
			if side < 0.0:
				tri = [tri[0], tri[2], tri[1]]
			for q: Vector3 in tri:
				st.add_vertex(q)
		var out := Vector3(p0.x + p1.x, 0, p0.y + p1.y).normalized()   ## the rim
		st.set_normal(out)
		var a := Vector3(p0.x, h, p0.y)
		var b := Vector3(p1.x, h, p1.y)
		var c := Vector3(p1.x, -h, p1.y)
		var d := Vector3(p0.x, -h, p0.y)
		for q: Vector3 in [a, c, b, a, d, c]:
			st.add_vertex(q)
	return st.commit()

static func _cyl(r: float, h: float, segs := 12) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = r
	c.bottom_radius = r
	c.height = h
	c.radial_segments = segs
	c.rings = 1
	return c

static func _box(x: float, y: float, z: float) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = Vector3(x, y, z)
	return b

## A basis whose +Y is `y` (and X as near `x` as it can be).
static func _frame(y: Vector3, x := Vector3.RIGHT) -> Basis:
	y = y.normalized()
	var xx := x - y * x.dot(y)
	if xx.length() < 0.01:
		xx = y.cross(Vector3.FORWARD)
	xx = xx.normalized()
	return Basis(xx, y, xx.cross(y))

# ---- the compass ----------------------------------------------------------------------------------------------------------------------

var _c_up := Vector3.UP
var _c_lifter: Node3D                       ## the needle lifter: a small brass lever on the rim that lifts the card off its pivot when the lid shuts
var _c_lift := 0.0
var _c_card_y := 0.0
var _c_R := 0.07
var _pin_rest := Transform3D()
var _pin_len := 0.02

func _build_compass() -> void:
	var body := root.find_child("Body", true, false) as MeshInstance3D
	var dial := root.find_child("Dial", true, false) as MeshInstance3D
	var lv := root.get_node_or_null("Living") as Living
	if body == null or dial == null or lv == null:
		return
	var dab := _rel(root, dial) * dial.get_aabb()
	var c := dab.get_center()
	var R := dab.size.x * 0.5
	_c_R = R
	var y0 := dab.position.y
	dial.set_meta("bare", true)                              ## paper: no tarnish, no verdigris on it
	# the card: the raised rose, needle and pivot cap, cut out of the body and hung on the dial's centre
	var card_mesh := _cut(body, func(p: Vector3, _n: Vector3) -> bool:
		var h := (p.y - y0) / R
		return Vector2(p.x - c.x, p.z - c.z).length() / R < 0.62 and h > 0.006 and h < 0.4)
	if card_mesh != null:
		var pivot := Node3D.new()
		pivot.name = "CardPivot"
		pivot.position = c
		root.add_child(pivot)
		var xb := _rel(root, body)
		var card := _mesh_node("Card", card_mesh, null, pivot, Transform3D(xb.basis, xb.origin - c))
		card.material_override = body.material_override
		card.set_meta("bare", true)
		parts["card"] = pivot
		_collide("card", card)
	# the hinge pin, along the lid's hinge, its slotted head at one end of the knuckles
	var p: Dictionary = {}
	for q: Dictionary in lv.parts:
		if q["type"] == "hinge":
			p = q
	if p.is_empty():
		return
	var lid: Node3D = p["node"]
	var xp := _rel(root, lid.get_parent())
	var axis: Vector3 = (xp.basis * (p["axis"] as Vector3)).normalized()
	var piv: Vector3 = xp * (p["rest_pos"] as Vector3)
	var lo := INF
	var hi := -INF
	for mi in lid.find_children("*", "MeshInstance3D", true, false) + ([lid] if lid is MeshInstance3D else []):
		var m := mi as MeshInstance3D
		var xm := _rel(root, m)
		for f in m.mesh.get_faces():
			var w: Vector3 = xm * f
			var along := (w - piv).dot(axis)
			if ((w - piv) - axis * along).length() < R * 0.12:
				lo = minf(lo, along)
				hi = maxf(hi, along)
	if lo == INF:
		lo = -R * 0.25
		hi = R * 0.25
	_pin_len = hi - lo
	var pin := Node3D.new()
	pin.name = "Pin"
	root.add_child(pin)
	_pin_rest = Transform3D(_frame(axis), piv + axis * (lo + hi) * 0.5)
	pin.transform = _pin_rest
	var steel := _mat(Color(0.55, 0.5, 0.42), 0.35, 0.8)
	_mesh_node("Shank", _cyl(R * 0.03, _pin_len, 8), steel, pin)
	var head := _mesh_node("Head", _cyl(R * 0.07, R * 0.035, 12), steel, pin, Transform3D(Basis(), Vector3(0, _pin_len * 0.5 + R * 0.0175, 0)))
	_mesh_node("Slot", _box(R * 0.11, R * 0.012, R * 0.018), _mat(Color(0.12, 0.1, 0.08), 0.8), pin, Transform3D(Basis(), Vector3(0, _pin_len * 0.5 + R * 0.035, 0)))
	parts["pin"] = pin
	_collide("pin", head)
	targets["pin"] = [pin, Vector3(0, _pin_len * 0.5 + R * 0.035, 0), R * 0.14]
	targets["hinge"] = [pin, Vector3.ZERO, R * 0.42]               ## the knuckles, along the pin (oil goes in at the joint)
	var outward := Vector3(piv.x - c.x, 0, piv.z - c.z).normalized()       ## the hinge is on the compass's back edge
	views["pin"] = (axis * 0.85 + _c_up * 0.35 + outward * 0.2).normalized()
	views["hinge"] = views["pin"]
	# the needle lifter: a thumb-piece on the rim, a quarter of the way round from the hinge, and the little arm under the card it works;
	# shutting the lid presses it and the card is lifted off its pivot, so the needle isn't left swinging on it in a pocket
	_c_card_y = c.y
	var side := outward.rotated(_c_up, PI * 0.5)
	var brass := _mat(Color(0.82, 0.62, 0.28), 0.4, 0.7)
	_c_lifter = Node3D.new()
	_c_lifter.name = "Lifter"
	_c_lifter.position = c + side * R * 1.0 + _c_up * R * 0.1
	root.add_child(_c_lifter)
	_mesh_node("Thumb", _box(R * 0.2, R * 0.05, R * 0.14), brass, _c_lifter, Transform3D(_frame(_c_up, side), side * R * 0.08))
	_mesh_node("Arm", _box(R * 0.55, R * 0.025, R * 0.045), brass, _c_lifter, Transform3D(_frame(_c_up, side), -side * R * 0.28 + _c_up * R * 0.02))
	_mesh_node("Fork", _cyl(R * 0.05, R * 0.02, 8), brass, _c_lifter, Transform3D(_frame(_c_up), -side * R * 0.55 + _c_up * R * 0.03))
	var jewel := _mesh_node("PivotPost", _cyl(R * 0.04, R * 0.12, 8), _mat(Color(0.7, 0.55, 0.25), 0.4, 0.6), root, Transform3D(_frame(_c_up), c - _c_up * R * 0.02))
	jewel.set_meta("no_dirt", true)

## The compass's card, each frame: stuck in its grime until the dial is clean, then a magnet on a pivot, swinging round to north.
func _compass_frame(delta: float) -> void:
	var pivot: Node3D = parts.get("card")
	if pivot == null:
		return
	var pin: Node3D = parts.get("pin")
	if pin != null:
		var out := 0.0
		var s := next_step(item)
		if done(item, "pin_out") and not done(item, "pin_in"):
			out = 1.0
		if s.get("id", "") == "pin_out":
			out = _hold / float(s["hold"])
		elif s.get("id", "") == "pin_in":
			out = 1.0 - _hold / float(s["hold"])
		pin.transform = _pin_rest * Transform3D(Basis(Vector3.UP, -out * TAU * 3.0), Vector3(0, out * _c_R * 0.2, 0))
	var shut := 0.0
	var lvc := root.get_node_or_null("Living") as Living
	if lvc != null:
		for hp: Dictionary in lvc.parts:
			if hp["type"] == "hinge":
				shut = float(hp["t"])
	_c_lift = move_toward(_c_lift, 1.0 if shut > 0.6 else 0.0, delta * 3.5)       ## (the lid shut: the lifter presses and the card comes off its pivot)
	if _c_lifter != null:
		_c_lifter.basis = Basis(_c_up, -_c_lift * 0.55)
	pivot.position.y = _c_card_y + _c_R * 0.06 * _c_lift
	if not done(item, "dial"):
		return
	var q := root.global_transform.basis.get_rotation_quaternion()
	_turned += minf((q * _prev_q.inverse()).get_angle(), 0.5)
	_prev_q = q
	var up := root.global_transform.basis * _c_up
	var north := Vector3.FORWARD - up.normalized() * Vector3.FORWARD.dot(up.normalized())
	var needle := root.global_transform.basis * (Basis(_c_up, _card_a) * Vector3.RIGHT)
	needle -= up.normalized() * needle.dot(up.normalized())
	if north.length() < 0.05 or needle.length() < 0.05:
		return
	var err := needle.normalized().signed_angle_to(north.normalized(), up.normalized())
	_card_w += (err * 26.0 - _card_w * 2.2) * delta
	_card_a += _card_w * delta
	pivot.transform.basis = Basis(_c_up, _card_a)

## The needle has come to rest on north after a good turn of the compass.
func needle_settled() -> bool:
	var pivot: Node3D = parts.get("card")
	if pivot == null:
		return false
	var up := root.global_transform.basis * _c_up
	var north := Vector3.FORWARD - up.normalized() * Vector3.FORWARD.dot(up.normalized())
	var needle := root.global_transform.basis * (Basis(_c_up, _card_a) * Vector3.RIGHT)
	needle -= up.normalized() * needle.dot(up.normalized())
	return _turned > 1.5 and absf(_card_w) < 0.08 and needle.normalized().angle_to(north.normalized()) < 0.08

## The lid: stiff and grating until the hinge is oiled and the pin seated, then it swings free.
func work_lid() -> bool:
	var lv := root.get_node_or_null("Living") as Living
	if lv == null:
		return false
	var free := done(item, "pin_in") or kind != "compass" or not needs(item, "hinge", 60)       ## (a hinge that was never stiff swings free as it is)
	if not free:
		Sound.play("mech_creak", -6.0)
		_lid_jiggle = 0.6
		return false
	lv.toggle("")                                            ## shut ...
	Sound.play("tool_down", -10.0, 1.4)
	if kind == "compass" and root.is_inside_tree():
		root.get_tree().create_timer(Living.HINGE_TIME + 0.35, false).timeout.connect(func() -> void:
			if is_instance_valid(lv) and not lid_open():
				lv.toggle(""))                               ## ... and open again: worked through, and the dial in view for the test
	return true

func lid_open() -> bool:
	var lv := root.get_node_or_null("Living") as Living
	if lv == null:
		return false
	for p: Dictionary in lv.parts:
		if p["type"] == "hinge":
			return float(p["t"]) < 0.1                       ## (as modelled, the lids are open)
	return false

# ---- the pocket watch -----------------------------------------------------------------------------------------------------------------

const WATCH_BACK := {"centre": Vector2(0, 0), "r": 0.25, "z": -0.05}          ## where the case opens at the back, in the model's own units (tools/build_pocket_watch.py)
var _w_back_rest := Transform3D()
var _w_axis := Vector3.UP
var _w_sign := 1.0
var _gears: Array = []                     ## [node, speed]
var _balance: Node3D

func _build_watch() -> void:
	var body := root.find_child("Body", true, false) as MeshInstance3D
	if body == null:
		return
	var xb := _rel(root, body)
	var s := xb.basis.get_scale().x
	var cen := xb * Vector3(WATCH_BACK["centre"].x, WATCH_BACK["centre"].y, WATCH_BACK["z"])
	var n := (xb.basis * Vector3(0, 0, -1)).normalized()                  ## the back faces out this way
	var rr: float = WATCH_BACK["r"] * s
	# the back: a silver lid on a hinge at the rim, on the same side as the front cover's
	var left := (xb.basis * Vector3.LEFT).normalized()
	left = (left - n * left.dot(n)).normalized()
	_w_axis = n.cross(left).normalized()
	var hinge_at := cen + left * rr * 1.04
	var back := Node3D.new()
	back.name = "Back"
	root.add_child(back)
	_w_back_rest = Transform3D(Basis(), hinge_at)
	back.transform = _w_back_rest
	var silver := _mat(Color(0.62, 0.57, 0.5), 0.4, 0.4)
	var disc := root.find_child("CaseBack", true, false) as MeshInstance3D      ## the watch's own engraved back, hung on the hinge
	var seat := _rel(root, disc)
	disc.get_parent().remove_child(disc)
	disc.owner = null
	disc.name = "Plate"
	back.add_child(disc)
	disc.transform = back.transform.affine_inverse() * seat
	_mesh_node("Knuckle", _cyl(rr * 0.07, rr * 0.3, 10), silver, back, Transform3D(_frame(_w_axis), Vector3.ZERO))
	parts["back"] = back
	_collide("back", disc)
	_carry_marks(back, cen, n, rr * 1.1)
	# which way is "open": the back swings out, away from the case
	var test := Basis(_w_axis, 1.0) * (-left)
	_w_sign = 1.0 if test.dot(n) > 0.0 else -1.0
	targets["lip"] = [back, -left * rr * 2.06 + n * rr * 0.06, rr * 0.3]
	views["lip"] = (n * 0.8 - left * 0.6).normalized()
	# the movement, set into the case behind it
	var mv := Node3D.new()
	mv.name = "Movement"
	root.add_child(mv)
	mv.transform = Transform3D(_frame(n, left), cen - n * rr * 0.12)
	parts["movement"] = mv
	# A going-barrel lever watch as it is: a gilt main plate sunk in the case's rim; the mainspring barrel (the great wheel) under a
	# barrel bridge with the ratchet wheel and its click on top; the train (centre, third, fourth wheel) under a train bridge; the escape
	# wheel and the pallet fork under their own small bridge; and, on the outside, the balance with its hairspring under the balance cock.
	var brass := Color(1.0, 0.82, 0.4)
	var steel := Color(0.8, 0.82, 0.85)
	var gilt := _mat(Color(1.0, 0.78, 0.32), 0.4, 0.25)       ## the main plate: gilt brass, as in a real movement
	var bright := _mat(brass, 0.35, 0.4)
	var blued := _mat(steel, 0.35, 0.4)
	var dark_steel := _mat(Color(0.3, 0.31, 0.34), 0.4, 0.6)   ## the great wheels are dark steel with a polished cap
	var polished := _mat(Color(0.88, 0.9, 0.93), 0.2, 0.7)
	var slot_dark := _mat(Color(0.08, 0.08, 0.1), 0.5, 0.2)
	var screw := func(at: Vector3, r: float, turn: float) -> void:   ## a slotted screw head on the plate or a bridge
		var sc := _mesh_node("Screw", _cyl(r, rr * 0.03, 10), blued, mv, Transform3D(Basis(), at))
		_mesh_node("Slot", _box(r * 1.7, rr * 0.012, r * 0.28), slot_dark, sc, Transform3D(Basis(Vector3.UP, turn), Vector3(0, rr * 0.016, 0)))
	var plate := _mesh_node("Plate", _cyl(rr * 0.99, rr * 0.06, 28), gilt, mv, Transform3D(Basis(), Vector3(0, -rr * 0.03, 0)))
	_collide("movement", plate)
	var rim := TorusMesh.new()                               ## the case's middle: a wall round the movement, so it sits down in the case
	rim.inner_radius = rr * 0.99
	rim.outer_radius = rr * 1.07
	rim.rings = 28
	rim.ring_segments = 6
	_mesh_node("Rim", rim, _mat(Color(0.6, 0.55, 0.48), 0.4, 0.5), mv, Transform3D(Basis().scaled(Vector3(1, 1.6, 1)), Vector3(0, rr * 0.03, 0)))
	var mk := func(pname: String, at: Vector2, h: float, mesh: Mesh, m: Material, turn := 0.0) -> Node3D:
		var piece := _mesh_node(pname, mesh, m, mv, Transform3D(Basis(Vector3.UP, turn), Vector3(at.x * rr, h * rr, at.y * rr)))
		return piece
	var wheel := func(pname: String, at: Vector2, r: float, teeth: int, h: float, speed: float, m: Material, tall := 0.0) -> Node3D:
		var gn := Node3D.new()
		gn.name = pname
		gn.position = Vector3(at.x * rr, h * rr, at.y * rr)
		mv.add_child(gn)
		_mesh_node("Wheel", gear_mesh(r * rr, teeth, rr * 0.035), m, gn)
		var arbor_len := rr * 0.14 + tall * rr                  ## (a tall arbor stands up through the back lid)
		_mesh_node("Arbor", _cyl(rr * 0.025, arbor_len, 8), polished, gn, Transform3D(Basis(), Vector3(0, arbor_len * 0.5 - rr * 0.03, 0)))
		if speed != 0.0:
			_gears.append([gn, speed])                       ## (the ratchet wheel stands still while it runs: only the click lets it go)
		return gn
	# the barrel: the great wheel, the mainspring's drum, with its bridge screwed on top and the ratchet wheel and click above that
	var barrel_at := Vector2(-0.36, -0.2)
	wheel.call("Barrel", barrel_at, 0.4, 36, 0.035, 0.12, dark_steel)
	mk.call("BarrelBridge", barrel_at + Vector2(0.0, 0.0), 0.095, _cyl(rr * 0.27, rr * 0.035, 20), polished)
	screw.call(Vector3(barrel_at.x * rr, 0.13 * rr, barrel_at.y * rr), rr * 0.05, 0.3)
	for k in 3:
		var sa := Vector2.from_angle(TAU * float(k) / 3.0 + 0.4) * 0.19
		mk.call("BarrelScrew%d" % k, barrel_at + sa, 0.12, _cyl(rr * 0.028, rr * 0.03, 8), _mat(Color(0.25, 0.25, 0.3), 0.3, 0.6))
	var ratchet := wheel.call("Ratchet", barrel_at, 0.13, 18, 0.135, 0.0, bright) as Node3D
	mk.call("Click", barrel_at + Vector2(0.12, 0.1), 0.135, _box(rr * 0.13, rr * 0.03, rr * 0.035), blued, 0.6)
	mk.call("ClickSpring", barrel_at + Vector2(0.17, 0.2), 0.12, _box(rr * 0.2, rr * 0.012, rr * 0.016), _mat(Color(0.3, 0.3, 0.34), 0.3, 0.6), -0.4)
	# the train, from the barrel to the escape wheel: centre, third, fourth, each smaller and faster than the one before
	wheel.call("Centre", Vector2(0.1, 0.1), 0.27, 30, 0.07, -0.5, dark_steel, 0.2)
	mk.call("CentreCap", Vector2(0.1, 0.1), 0.1, _cyl(rr * 0.17, rr * 0.03, 16), polished)
	screw.call(Vector3(0.1 * rr, 0.12 * rr, 0.1 * rr), rr * 0.04, 1.1)
	wheel.call("Third", Vector2(0.42, -0.14), 0.19, 24, 0.09, 2.0, bright)
	wheel.call("Fourth", Vector2(0.3, -0.5), 0.14, 18, 0.11, -9.0, _mat(steel, 0.35, 0.4))
	mk.call("TrainBridge", Vector2(0.27, -0.18), 0.17, _box(rr * 1.0, rr * 0.035, rr * 0.2), bright, -0.55)
	for end: float in [-1.0, 1.0]:
		var ep := Vector2(0.27, -0.18) + Vector2.from_angle(-0.55) * 0.4 * end
		screw.call(Vector3(ep.x * rr, 0.2 * rr, ep.y * rr), rr * 0.035, 0.6 * end)
	# the escape wheel (sharp teeth) and the pallet fork that lets it go a tooth at a time: its two ruby pallets
	var esc := wheel.call("Escape", Vector2(0.02, -0.6), 0.1, 15, 0.13, -16.0, _mat(steel, 0.3, 0.5), 0.12) as Node3D
	_pallet = Node3D.new()
	_pallet.name = "PalletFork"
	_pallet.position = Vector3(-0.2 * rr, 0.13 * rr, -0.64 * rr)
	mv.add_child(_pallet)
	_mesh_node("Stem", _box(rr * 0.04, rr * 0.025, rr * 0.34), blued, _pallet, Transform3D(Basis(), Vector3(0.0, 0.0, -0.17 * rr)))
	for side: float in [-1.0, 1.0]:                          ## the two arms of the anchor, reaching round the escape wheel
		_mesh_node("Arm", _box(rr * 0.2, rr * 0.025, rr * 0.035), blued, _pallet,
			Transform3D(Basis(Vector3.UP, side * 0.55), Vector3(side * 0.07 * rr, 0.0, 0.1 * rr)))
		_mesh_node("Pallet", _box(rr * 0.04, rr * 0.03, rr * 0.05), _mat(Color(0.75, 0.08, 0.12), 0.15, 0.2), _pallet,
			Transform3D(Basis(), Vector3(side * 0.15 * rr, rr * 0.005, 0.13 * rr)))
	_mesh_node("Lever", _box(rr * 0.025, rr * 0.02, rr * 0.18), blued, _pallet, Transform3D(Basis(), Vector3(0.0, rr * 0.01, -0.34 * rr)))
	mk.call("PalletBridge", Vector2(-0.16, -0.72), 0.17, _box(rr * 0.34, rr * 0.03, rr * 0.14), bright, 0.5)
	screw.call(Vector3(-0.3 * rr, 0.2 * rr, -0.8 * rr), rr * 0.03, 0.2)
	screw.call(Vector3(-0.02 * rr, 0.2 * rr, -0.64 * rr), rr * 0.03, 1.4)
	# the balance: rim with its weight screws, three arms, the roller, the hairspring coiled on its staff; under the balance cock
	_balance = Node3D.new()
	_balance.name = "Balance"
	_balance.position = Vector3(-0.28 * rr, rr * 0.22, 0.5 * rr)
	mv.add_child(_balance)
	var ring := TorusMesh.new()
	ring.inner_radius = rr * 0.3
	ring.outer_radius = rr * 0.35
	ring.rings = 24
	ring.ring_segments = 6
	var gold := _mat(Color(0.95, 0.8, 0.4), 0.3, 0.4)
	_mesh_node("Ring", ring, gold, _balance, Transform3D(Basis().scaled(Vector3(1, 0.5, 1)), Vector3.ZERO))
	for k in 3:
		_mesh_node("Spoke%d" % k, _box(rr * 0.64, rr * 0.02, rr * 0.035), gold, _balance, Transform3D(Basis(Vector3.UP, PI * float(k) / 3.0 + 0.5), Vector3.ZERO))
	for k in 8:
		_mesh_node("Weight%d" % k, _cyl(rr * 0.022, rr * 0.03, 6), _mat(Color(0.7, 0.55, 0.2), 0.3, 0.6), _balance,
			Transform3D(Basis(), Vector3(cos(TAU * float(k) / 8.0), 0.0, sin(TAU * float(k) / 8.0)) * rr * 0.325 + Vector3(0, rr * 0.03, 0)))
	_mesh_node("Hairspring", spiral_mesh(rr * 0.035, rr * 0.25, 4.0, rr * 0.012, rr * 0.012), _mat(Color(0.8, 0.42, 0.16), 0.3, 0.7), _balance, Transform3D(Basis(), Vector3(0, rr * 0.045, 0)))
	_mesh_node("Roller", _cyl(rr * 0.07, rr * 0.03, 10), blued, _balance, Transform3D(Basis(), Vector3(0, -rr * 0.02, 0)))
	_mesh_node("Cock", _box(rr * 0.75, rr * 0.03, rr * 0.2), bright, mv, Transform3D(Basis(Vector3.UP, 0.62), Vector3(-0.1 * rr, rr * 0.32, 0.5 * rr)))
	var reg := _mesh_node("Regulator", _box(rr * 0.5, rr * 0.016, rr * 0.16), bright, mv, Transform3D(Basis(), Vector3(0.15 * rr, rr * 0.32, 0.8 * rr)))
	for wi in 2:                                             ## RETARD and AVANCE, engraved on it
		var word := Label3D.new()
		word.text = ["RETARD", "AVANCE"][wi]
		word.pixel_size = rr * 0.0016
		word.modulate = Color(0.12, 0.09, 0.05)
		word.rotation = Vector3(-PI * 0.5, 0.0, 0.0)
		word.position = Vector3(0.0, rr * 0.012, (-0.045 + 0.09 * float(wi)) * rr)
		word.no_depth_test = false
		reg.add_child(word)
	for k in 2:
		mk.call("CockScrew%d" % k, Vector2(-0.38 + 0.42 * float(k), 0.38 + 0.16 * float(k)), 0.335, _cyl(rr * 0.028, rr * 0.03, 8), _mat(Color(0.25, 0.25, 0.3), 0.3, 0.6))
	# three jewels in their gilt settings (the oil goes here): on the train bridge, the pallet bridge, the balance cock
	var jewels := [Vector3(0.43 * rr, rr * 0.2, -0.28 * rr), Vector3(-0.3 * rr, rr * 0.2, -0.72 * rr), Vector3(-0.28 * rr, rr * 0.35, 0.5 * rr)]
	for k in jewels.size():
		_mesh_node("Chaton%d" % k, _cyl(rr * 0.065, rr * 0.02, 10), _mat(Color(0.9, 0.72, 0.3), 0.3, 0.5), mv, Transform3D(Basis(), (jewels[k] as Vector3) - Vector3(0, rr * 0.012, 0)))
		var jw := _mesh_node("Jewel%d" % k, _cyl(rr * 0.045, rr * 0.03, 8), _mat(Color(0.75, 0.08, 0.12), 0.15, 0.2), mv, Transform3D(Basis(), jewels[k]))
		_collide("jewel%d" % k, jw)
		targets["jewel%d" % k] = [mv, jewels[k], rr * 0.3]       ## (a dab anywhere on the jewel's setting)
	targets["movement"] = [mv, Vector3(0, rr * 0.1, 0), rr * 0.95]
	for tn in ["movement", "jewel0", "jewel1", "jewel2"]:
		views[tn] = n
	for mi in mv.find_children("*", "MeshInstance3D", true, false):
		mi.set_meta("no_dirt", true)                        ## its dust is its own (it's inside the case: the case's grime can't reach it)
		var m := (mi as MeshInstance3D).material_override as StandardMaterial3D
		if m != null and not m in _mats:
			_mats.append(m)
			_clean_cols.append(m.albedo_color)

func _watch_frame(delta: float) -> void:
	var back: Node3D = parts.get("back")
	if back == null:
		return
	var s := next_step(item)
	if s.get("id", "") == "open" and _hold > 0.0:
		_back = minf(0.12, _hold / float(s["hold"]) * 0.12)  ## the lip lifting under the blade
	elif _back_want != _back:
		_back = move_toward(_back, _back_want, delta / 0.5)
	var e := _back * _back * (3.0 - 2.0 * _back)
	back.transform = Transform3D(Basis(_w_axis, _w_sign * 1.9 * e), _w_back_rest.origin)
	var mvt := parts.get("movement") as Node3D
	if mvt != null:
		mvt.visible = e > 0.04                               ## (shut, the case hides it: its pins and bridges must not show through the back)
	var lv := root.get_node_or_null("Living") as Living
	if lv != null:
		lv.ticking = fixed(item) or done(item, "wind")
	var dust := float(item["repair"].get("dust", 1.0))
	for i in _mats.size():
		var cc: Color = _clean_cols[i]
		(_mats[i] as StandardMaterial3D).albedo_color = cc.lerp(Color(0.33, 0.29, 0.24), dust * 0.75)
		(_mats[i] as StandardMaterial3D).roughness = lerpf(0.35, 0.95, dust)
	if _run > 0.0:
		_run -= delta
		var k := clampf(_run / 2.0, 0.0, 1.0) if _run < 2.0 else 1.0
		for g: Array in _gears:
			(g[0] as Node3D).rotate_object_local(Vector3.UP, float(g[1]) * delta * k)
		_osc += delta * TAU * 2.5
		_balance.rotation.y = sin(_osc) * 2.4 * k
		if _pallet != null:
			_pallet.rotation.y = sin(_osc + 0.4) * 0.16 * k          ## (the fork rocks once a beat, letting a tooth by)
		_tick_t -= delta
		if _tick_t <= 0.0 and k > 0.2:
			_tick_t = 0.2
			Sound.play("mech_tick", -14.0, randf_range(0.97, 1.03))

## Winds the watch: it runs, if it's been cleaned and oiled.
func wind_watch() -> bool:
	Sound.play("mech_ratchet", -8.0)
	var lv := root.get_node_or_null("Living") as Living
	if lv != null:
		lv.turn_crown()
	var serviced := not needs(item, "movement", 65) or (done(item, "brush") and done(item, "oil"))      ## (a sound movement runs as it is: nothing to service first)
	if not serviced:
		return false
	_run = 14.0
	return true

func set_back(open: bool) -> void:
	if (_back_want > 0.5) != open:
		Sound.play("mech_pop", -6.0)
	_back_want = 1.0 if open else 0.0

func running() -> bool:
	return _run > 0.0

# ---- the music box ----------------------------------------------------------------------------------------------------------------------

var _click_rest := Transform3D()
var _screw_rest := Transform3D()
var _ratchet: Node3D
var _key_p: Dictionary = {}

func _build_box() -> void:
	var lv := root.get_node_or_null("Living") as Living
	var body := root.find_child("Body", true, false) as MeshInstance3D
	if lv == null or body == null:
		return
	for q: Dictionary in lv.parts:
		if q["type"] == "spin" and q["role"] == "key":
			_key_p = q
	if _key_p.is_empty():
		return
	var key: Node3D = _key_p["node"]
	var xk := _rel(root, key.get_parent())
	var axis: Vector3 = (xk.basis * (_key_p["axis"] as Vector3)).normalized()
	var kp := xk * key.position
	var bab := _rel(root, body) * body.get_aabb()
	var drum := root.find_child("Drum", true, false) as MeshInstance3D
	var dab := _rel(root, drum) * drum.get_aabb() if drum != null else bab
	# the winding work sits on the bedplate at the drum's height, just inside the key's wall, on the key's line across the box
	var floor_y := dab.position.y
	var x_in := bab.end.x - bab.size.x * 0.1
	var at := Vector3(x_in - bab.size.x * 0.06, floor_y, kp.z)
	var u := bab.size.x                                      ## the box's size: everything is scaled to it
	var steel := _mat(Color(0.62, 0.64, 0.66), 0.35, 0.85)
	var brass := _mat(Color(0.8, 0.62, 0.3), 0.4, 0.75)
	var work := Node3D.new()
	work.name = "Winding"
	work.position = at
	root.add_child(work)
	_mesh_node("Bracket", _box(u * 0.03, u * 0.07, u * 0.1), brass, work, Transform3D(Basis(), Vector3(u * 0.02, u * 0.035, 0)))
	_ratchet = Node3D.new()
	_ratchet.name = "Ratchet"
	_ratchet.transform = Transform3D(_frame(axis), Vector3(-u * 0.005, u * 0.07, 0))
	work.add_child(_ratchet)
	_mesh_node("Wheel", gear_mesh(u * 0.045, 16, u * 0.012), steel, _ratchet)
	_mesh_node("Barrel", _cyl(u * 0.07, u * 0.045, 20), brass, work, Transform3D(_frame(axis), Vector3(-u * 0.005, u * 0.035, 0)))        ## the spring's barrel the ratchet sits on
	var stop := Node3D.new()                                  ## the start/stop lever: a little brass lever on the bedplate that holds the governor still
	stop.name = "StartStop"
	stop.position = Vector3(-u * 0.03, u * 0.01, u * 0.085)
	work.add_child(stop)
	_mesh_node("Lever", _box(u * 0.075, u * 0.008, u * 0.012), brass, stop, Transform3D(Basis(Vector3.UP, 0.3), Vector3(-u * 0.035, 0, 0)))
	_mesh_node("Knob", _cyl(u * 0.012, u * 0.02, 8), brass, stop, Transform3D(Basis(), Vector3(-u * 0.07, u * 0.008, -u * 0.012)))
	_mesh_node("Pivot", _cyl(u * 0.01, u * 0.012, 8), steel, stop, Transform3D(Basis(), Vector3(0, u * 0.004, 0)))
	_mesh_node("Arbor", _cyl(u * 0.008, u * 0.05, 8), steel, _ratchet)
	# the click: a pawl on its stud, dropped off the ratchet until its spring's screw is tight
	var click := Node3D.new()
	click.name = "Click"
	_click_rest = Transform3D(_frame(axis), Vector3(-u * 0.012, u * 0.07, -u * 0.07))
	click.transform = _click_rest
	work.add_child(click)
	_mesh_node("Pawl", _box(u * 0.008, u * 0.01, u * 0.05), steel, click, Transform3D(Basis(Vector3.UP, 0.0), Vector3(0, 0, u * 0.025)))
	parts["click"] = click
	var screw := Node3D.new()
	screw.name = "Screw"
	_screw_rest = Transform3D(Basis(), Vector3(-u * 0.04, u * 0.002, -u * 0.07))
	screw.transform = _screw_rest
	work.add_child(screw)
	var head := _mesh_node("Head", _cyl(u * 0.014, u * 0.008, 12), steel, screw, Transform3D(Basis(), Vector3(0, u * 0.004, 0)))
	_mesh_node("Slot", _box(u * 0.024, u * 0.003, u * 0.004), _mat(Color(0.1, 0.1, 0.1), 0.8), screw, Transform3D(Basis(), Vector3(0, u * 0.0085, 0)))
	_mesh_node("Shank", _cyl(u * 0.006, u * 0.03, 8), steel, screw, Transform3D(Basis(), Vector3(0, -u * 0.012, 0)))
	parts["screw"] = screw
	_collide("screw", head)
	targets["click_screw"] = [screw, Vector3(0, u * 0.009, 0), u * 0.04]
	var lid_side := Vector3(0, 0, -1)                         ## the lid's hinge is along the back: come in over the front edge
	for q: Dictionary in lv.parts:
		if q["type"] == "hinge":
			var hp: Vector3 = _rel(root, (q["node"] as Node3D).get_parent()) * (q["rest_pos"] as Vector3)
			lid_side = Vector3(hp.x - bab.get_center().x, 0, hp.z - bab.get_center().z).normalized()
	views["click_screw"] = (Vector3.UP * 0.75 - lid_side * 0.55 + Vector3.RIGHT * 0.25).normalized()
	# the comb lies along the drum, on the side away from the lid's hinge: the tweezers go between its teeth
	var dc := dab.get_center()
	targets["comb"] = [root, Vector3(dc.x, dab.end.y - dab.size.y * 0.2, dc.z - lid_side.z * dab.size.z * 0.9), u * 0.07]
	views["comb"] = views["click_screw"]
	_u = u

var _u := 0.1

func _box_frame(_delta: float) -> void:
	if _ratchet == null:
		return
	if not _key_p.is_empty():
		_ratchet.transform.basis = _frame((_ratchet.transform.basis.y)) * Basis(Vector3.UP, float(_key_p.get("a", 0.0)))
	var tight := 1.0 if done(item, "click") else 0.0
	var s := next_step(item)
	if s.get("id", "") == "click":
		tight = _hold / float(s["hold"])
	var screw: Node3D = parts.get("screw")
	screw.transform = _screw_rest * Transform3D(Basis(Vector3.UP, tight * TAU * 2.5), Vector3(0, (1.0 - tight) * _u * 0.012, 0))
	var click: Node3D = parts.get("click")
	click.transform = _click_rest * Transform3D(Basis(Vector3.UP, (1.0 - tight) * 0.45), Vector3.ZERO)   ## swung off the wheel until held

## How much of a full run the box gives: a worn click lets the spring slip back, so a short one until it's put right.
static func run_share(it: Dictionary) -> float:
	if String(it.get("kind", "")) != "music_box":
		return 1.0
	return 1.0 if done(it, "click") else 0.3

# ---- the toy car ----------------------------------------------------------------------------------------------------------------------

## The base plate, in the Meshy body's own units: the underside's height, the plate's middle (x, z), the car's length axis (the model
## stands a little askew), and half the plate's length and width. It lies between the two axles.
const CAR_BASE := {"y": -0.15, "mid": Vector2(-0.0229, -0.019), "along": Vector2(0.983, 0.181), "half": Vector2(0.2, 0.1)}
const CAR_SWING := 2.0                     ## how far the plate swings open about its end (radians)
const TAB_SWING := 1.75                    ## ...and how far a tab is bent up, to stand clear of it
var _frame_car := Transform3D()            ## the plate's frame in the body: x along the car, y out of the underside, z across
var _base: Node3D
var _base_a := 0.0                         ## the plate: 0 shut .. 1 open
var _fast: Array = []                      ## per fastening: [node, rest Transform3D, side (+1/-1)]
var _screwed := false                      ## fastened with cross-head screws, not tin tabs
var _old_spring: Node3D
var _new_spring: Node3D

func _build_car() -> void:
	var body := root.find_child("Body", true, false) as MeshInstance3D
	var lv := root.get_node_or_null("Living") as Living
	if body == null:
		return
	var a := Vector3(CAR_BASE["along"].x, 0, CAR_BASE["along"].y).normalized()
	var out := Vector3.DOWN
	var across := a.cross(out)
	_frame_car = Transform3D(Basis(a, out, across), Vector3(CAR_BASE["mid"].x, CAR_BASE["y"], CAR_BASE["mid"].y))
	var s := _rel(root, body).basis.get_scale().x
	var half: Vector2 = CAR_BASE["half"]
	if lv != null:
		for p: Dictionary in lv.parts:
			if p["type"] == "spin" and p["role"] == "wheel":      ## each about its own axle (Meshy didn't set them quite alike)
				p["axis"] = (p["rest"] as Basis) * disc_axis((p["node"] as MeshInstance3D).mesh, across)
	var sheet := _cut_hatch(body, _frame_car, half)
	if sheet == null:
		return
	# the plate: the cut piece of the underside, on a hinge at one end, with a thickness of dark tin behind it
	_base = Node3D.new()
	_base.name = "Base"
	body.add_child(_base)
	var hinge := _frame_car * Transform3D(Basis(), Vector3(half.x, 0, 0))
	_base.transform = hinge
	var plate := _mesh_node("Plate", sheet, null, _base, hinge.affine_inverse())
	plate.material_override = body.material_override
	var back := _mesh_node("Backing", _box(half.x * 1.98, 0.004, half.y * 1.96), _mat(Color(0.16, 0.15, 0.14), 0.6, 0.5), _base,
		Transform3D(Basis(), Vector3(-half.x, -0.014, 0)))
	back.set_meta("no_dirt", true)
	parts["base"] = _base
	_collide("base", plate)
	_carry_onto_base(plate, half)
	# what holds it: four tin tabs bent over its edges, or (the copy that has them) cross-head screws
	for c: Dictionary in item.get("clues", []):
		_screwed = _screwed or c.get("part", "") == "screws"
	var bright := _mat(Color(0.66, 0.63, 0.57), 0.4, 0.7)
	var dark := _mat(Color(0.1, 0.09, 0.08), 0.8)
	var k := 0
	for sx: float in [-0.12, 0.12]:
		for side: float in [1.0, -1.0]:
			var n := Node3D.new()
			n.name = "Fastening%d" % k
			body.add_child(n)
			var head: MeshInstance3D
			var at := Vector3.ZERO
			if _screwed:
				n.transform = _frame_car * Transform3D(Basis(), Vector3(sx, 0.007, side * (half.y - 0.018)))
				head = _mesh_node("Head", _cyl(0.017, 0.01, 12), bright, n)
				for turn: float in [0.0, PI * 0.5]:
					_mesh_node("Cross", _box(0.026, 0.003, 0.005), dark, n, Transform3D(Basis(Vector3.UP, turn), Vector3(0, 0.0055, 0))).set_meta("no_dirt", true)
				at = Vector3(0, 0.008, 0)
			else:
				n.transform = _frame_car * Transform3D(Basis(), Vector3(sx, 0.006, side * (half.y + 0.008)))
				head = _mesh_node("Tab", _box(0.022, 0.006, 0.04), bright, n, Transform3D(Basis(), Vector3(0, 0.002, -side * 0.02)))
				var tip := _mesh_node("Tip", _cyl(0.011, 0.006, 10), bright, n, Transform3D(Basis(), Vector3(0, 0.002, -side * 0.04)))
				tip.set_meta("no_dirt", true)
				var fold := _mesh_node("Fold", _box(0.034, 0.01, 0.009), dark, n, Transform3D(Basis(), Vector3(0, 0.0, side * 0.002)))
				fold.set_meta("no_dirt", true)                  ## the slot it comes through
				at = Vector3(0, 0.006, -side * 0.026)
			head.set_meta("no_dirt", true)
			_fast.append([n, n.transform, side])
			_collide("tab%d" % k, head)
			targets["tab%d" % k] = [n, at, 0.034 * s]
			views["tab%d" % k] = Vector3.DOWN
			k += 1
	_build_works(body, s, half)

## The line a wheel stands across: the direction most of its faces' normals agree on (starting near `near`).
static func disc_axis(mesh: Mesh, near: Vector3) -> Vector3:
	var faces := mesh.get_faces()
	var ax := near.normalized()
	for pass_n in 8:
		var sum := Vector3.ZERO
		for i in range(0, faces.size() - 2, 3):
			var n := (faces[i + 1] - faces[i]).cross(faces[i + 2] - faces[i])
			sum += n * n.dot(ax) / maxf(n.length(), 1e-12)
		if sum.length() < 1e-12:
			break
		ax = sum.normalized()
	return ax

## Cuts the plate's rectangle out of the underside, splitting the triangles along its edges (so the cut is straight and the texture
## stays where it was), and clears the shallow space above it for the works. Returns the underside's cut-out piece.
func _cut_hatch(body: MeshInstance3D, frame: Transform3D, half: Vector2) -> ArrayMesh:
	var inv := frame.affine_inverse()
	var keep := ArrayMesh.new()
	var cut := ArrayMesh.new()
	for si in body.mesh.get_surface_count():
		var arr := body.mesh.surface_get_arrays(si)
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var nrm: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
		var uv: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
		var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] is PackedInt32Array else PackedInt32Array()
		if idx.is_empty():
			idx.resize(v.size())
			for i in v.size():
				idx[i] = i
		var stay: Array = []                                    ## triangle corners, three at a time: [position, normal, uv]
		var gone: Array = []
		for i in range(0, idx.size() - 2, 3):
			var tri: Array = []
			var low := INF                                      ## depth in the plate's frame: + out of the underside, - into the car
			var high := -INF
			for j in 3:
				var q := idx[i + j]
				tri.append([v[q], nrm[q], uv[q]])
				var d := (inv * v[q]).y
				low = minf(low, d)
				high = maxf(high, d)
			if high > 0.02 or low < -0.095:                      ## not on the underside, nor in the space above the plate
				stay.append_array(tri)
				continue
			var under := low > -0.015 and (nrm[idx[i]] + nrm[idx[i + 1]] + nrm[idx[i + 2]]).normalized().y < -0.5
			var poly := tri
			var outside: Array = []
			for plane: Array in [[0, 1.0], [0, -1.0], [2, 1.0], [2, -1.0]]:
				var sides := _split(poly, inv, int(plane[0]), float(plane[1]), half.x if plane[0] == 0 else half.y)
				_fan(sides[1], outside)
				poly = sides[0]
				if poly.is_empty():
					break
			if poly.is_empty():
				stay.append_array(tri)                           ## wholly beside the hatch: left as it was
				continue
			stay.append_array(outside)
			if under:
				_fan(poly, gone)
		for pair: Array in [[keep, stay], [cut, gone]]:
			var list: Array = pair[1]
			if list.is_empty():
				continue
			var pv := PackedVector3Array()
			var pn := PackedVector3Array()
			var pu := PackedVector2Array()
			for q: Array in list:
				pv.append(q[0])
				pn.append(q[1])
				pu.append(q[2])
			var a2 := []
			a2.resize(Mesh.ARRAY_MAX)
			a2[Mesh.ARRAY_VERTEX] = pv
			a2[Mesh.ARRAY_NORMAL] = pn
			a2[Mesh.ARRAY_TEX_UV] = pu
			var mesh := pair[0] as ArrayMesh
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a2)
			var mat := body.get_surface_override_material(si)
			if mat == null:
				mat = body.mesh.surface_get_material(si)
			mesh.surface_set_material(mesh.get_surface_count() - 1, mat)
	if cut.get_surface_count() == 0:
		return null
	body.mesh = keep
	for si in body.get_surface_override_material_count():
		body.set_surface_override_material(si, null)
	_recollide(body)
	return cut

## Splits a polygon at the plane where its coordinate `axis` (in the plate's frame) times `sgn` equals `lim`: [inside, outside].
static func _split(poly: Array, inv: Transform3D, axis: int, sgn: float, lim: float) -> Array:
	var inside: Array = []
	var outside: Array = []
	for i in poly.size():
		var p: Array = poly[i]
		var q: Array = poly[(i + 1) % poly.size()]
		var dp: float = (inv * (p[0] as Vector3))[axis] * sgn - lim
		var dq: float = (inv * (q[0] as Vector3))[axis] * sgn - lim
		(inside if dp <= 0.0 else outside).append(p)
		if (dp <= 0.0) != (dq <= 0.0):
			var t := dp / (dp - dq)
			var m := [(p[0] as Vector3).lerp(q[0], t), (p[1] as Vector3).lerp(q[1], t), (p[2] as Vector2).lerp(q[2], t)]
			inside.append(m)
			outside.append(m)
	return [inside, outside]

## A convex polygon as triangles.
static func _fan(poly: Array, into: Array) -> void:
	for i in range(1, poly.size() - 1):
		var a: Vector3 = poly[0][0]
		if ((poly[i][0] as Vector3) - a).cross((poly[i + 1][0] as Vector3) - a).length() > 1e-9:
			into.append_array([poly[0], poly[i], poly[i + 1]])

## Whatever is printed or worn on the plate's part of the underside goes with the plate.
func _carry_onto_base(plate: MeshInstance3D, half: Vector2) -> void:
	var body := _base.get_parent() as Node3D
	var to_plate := (_rel(root, body) * _frame_car).affine_inverse()
	for mi in root.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		if m == plate or not m.has_meta("clue") or not m.visible:
			continue
		var holder: Node3D = m if m.get_parent() == root else m.get_parent() as Node3D
		if holder == null or holder.get_parent() != root:
			continue
		var p := to_plate * (_rel(root, m) * m.get_aabb()).get_center()
		if absf(p.x) < half.x and absf(p.z) < half.y and absf(p.y) < 0.04:
			var xf_root := _rel(root, holder)
			root.remove_child(holder)
			_base.add_child(holder)
			holder.transform = _rel(root, _base).affine_inverse() * xf_root

## A flat coil spring: a steel ribbon wound from `r0` out to `r1` in `turns`, drawn from share `t0` to `t1` of its length.
static func coil_mesh(r0: float, r1: float, turns: float, t0: float, t1: float, tall: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := int(turns * 24.0 * (t1 - t0)) + 1
	var wide := (r1 - r0) / turns * 0.38
	var ring := func(i: int) -> Array:
		var f := lerpf(t0, t1, float(i) / float(n))
		var d := Vector3(cos(f * turns * TAU), 0, sin(f * turns * TAU))
		var r := lerpf(r0, r1, f)
		var h := Vector3(0, tall * 0.5, 0)
		return [d * r + h, d * (r + wide) + h, d * (r + wide) - h, d * r - h, d]
	for i in n:
		var a: Array = ring.call(i)
		var b: Array = ring.call(i + 1)
		var d: Vector3 = a[4]
		for face: Array in [[0, 1, Vector3.UP], [1, 2, d], [2, 3, Vector3.DOWN], [3, 0, -d]]:
			st.set_normal(face[2])
			var q: Array = [a[face[0]], b[face[0]], b[face[1]], a[face[1]]]
			var flip: bool = ((q[1] as Vector3) - q[0]).cross((q[2] as Vector3) - q[0]).dot(face[2]) > 0.0   ## (fronts wind clockwise)
			for j: int in ([0, 2, 1, 0, 3, 2] if flip else [0, 1, 2, 0, 2, 3]):
				st.add_vertex(q[j])
	return st.commit()

## The works behind the plate: a tray, the spring in its drum, a train of three wheels and the drive axle.
func _build_works(body: MeshInstance3D, s: float, half: Vector2) -> void:
	var mv := Node3D.new()
	mv.name = "Works"
	body.add_child(mv)
	mv.transform = _frame_car
	parts["works"] = mv
	var tray := _mat(Color(0.2, 0.18, 0.15), 0.75, 0.3)
	var brass := _mat(Color(0.92, 0.74, 0.32), 0.35, 0.4)
	var steel := _mat(Color(0.8, 0.82, 0.85), 0.3, 0.4)
	var floor_mi := _mesh_node("Floor", _box(half.x * 2.0, 0.004, half.y * 2.0), tray, mv, Transform3D(Basis(), Vector3(0, -0.084, 0)))
	_collide("floor", floor_mi)
	for side: float in [1.0, -1.0]:
		_mesh_node("WallLong", _box(half.x * 2.0, 0.07, 0.004), tray, mv, Transform3D(Basis(), Vector3(0, -0.049, side * (half.y + 0.001))))
		_mesh_node("WallEnd", _box(0.004, 0.07, half.y * 2.0), tray, mv, Transform3D(Basis(), Vector3(side * (half.x + 0.001), -0.049, 0)))   ## (below the sheet's unevenness)
	# the spring in its drum
	var drum_at := Vector3(-0.108, 0, 0)
	var drum := _mesh_node("Drum", _cyl(0.083, 0.006, 24), _mat(Color(0.34, 0.26, 0.13), 0.6, 0.3), mv, Transform3D(Basis(), drum_at + Vector3(0, -0.066, 0)))
	_collide("drum", drum)
	var rim := TorusMesh.new()
	rim.inner_radius = 0.077
	rim.outer_radius = 0.086
	rim.rings = 28
	rim.ring_segments = 6
	_mesh_node("DrumRim", rim, brass, mv, Transform3D(Basis(), drum_at + Vector3(0, -0.052, 0)))
	var worn := _mat(Color(0.62, 0.55, 0.5), 0.5, 0.4)
	_old_spring = Node3D.new()
	_old_spring.name = "OldSpring"
	_old_spring.position = drum_at + Vector3(0, -0.047, 0)
	mv.add_child(_old_spring)
	if spring_broken(item):                                   ## snapped: the inner coil, and the outer length sprung loose across the drum
		_mesh_node("Inner", coil_mesh(0.014, 0.07, 4.0, 0.0, 0.5, 0.024), worn, _old_spring)
		_mesh_node("Loose", coil_mesh(0.014, 0.07, 4.0, 0.68, 0.9, 0.018), worn, _old_spring,
			Transform3D(Basis(Vector3(1, 0, 0.4).normalized(), 0.3), Vector3(0.022, 0.016, -0.012)))
		_mesh_node("End", _box(0.08, 0.008, 0.01), worn, _old_spring,
			Transform3D(Basis(Vector3.UP, 0.7) * Basis(Vector3.BACK, 0.22), Vector3(0.04, 0.025, 0.026)))
	else:
		_mesh_node("Coil", coil_mesh(0.014, 0.07, 4.0, 0.0, 1.0, 0.024), steel, _old_spring)
	_new_spring = Node3D.new()
	_new_spring.name = "NewSpring"
	_new_spring.position = _old_spring.position
	mv.add_child(_new_spring)
	_mesh_node("Coil", coil_mesh(0.014, 0.07, 4.0, 0.0, 1.0, 0.024), _mat(Color(0.62, 0.74, 0.92), 0.25, 0.4), _new_spring)
	_mesh_node("DrumArbor", _cyl(0.012, 0.06, 10), steel, mv, Transform3D(Basis(), drum_at + Vector3(0, -0.04, 0)))
	var grip := _mesh_node("SpringHit", _cyl(0.06, 0.004, 12), steel, mv, Transform3D(Basis(), drum_at + Vector3(0, -0.05, 0)))
	grip.visible = false                                     ## the tweezers meet the coil (and the gaps between its turns)
	_collide("spring", grip)
	targets["spring"] = [mv, drum_at + Vector3(0, -0.046, 0), 0.075 * s]
	# the train: three wheels, each on its arbor, the last on the drive axle
	var train := [[Vector3(0.02, -0.05, 0.028), 0.05, 26, -1.2], [Vector3(0.088, -0.038, -0.037), 0.044, 22, 3.0],
		[Vector3(0.152, -0.055, 0.03), 0.034, 16, -7.0]]
	for i in train.size():
		var g: Array = train[i]
		var at: Vector3 = g[0]
		var gn := Node3D.new()
		gn.name = "Cog%d" % i
		gn.position = at
		mv.add_child(gn)
		var w := _mesh_node("Gear", gear_mesh(float(g[1]), int(g[2]), 0.01), brass if i != 1 else steel, gn)
		_collide("gear%d" % i, w)
		_gears.append([gn, float(g[3])])
		var top := Vector3(at.x, -0.018, at.z)
		var arbor := _mesh_node("Arbor%d" % i, _cyl(0.01, top.y - at.y + 0.02, 8), steel, mv,
			Transform3D(Basis(), Vector3(at.x, (top.y + at.y - 0.02) * 0.5, at.z)))
		_collide("arbor%d" % i, arbor)
		targets["arbor%d" % i] = [mv, top, 0.034 * s]
	_mesh_node("Axle", _cyl(0.008, half.y * 2.0, 8), steel, mv, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.152, -0.068, 0)))
	# the governor that stops the spring running down all at once: a pinion off the train driving a little two-bladed fly; and the brake lever
	# that holds the train still until it is let go (a clockwork motor has both)
	var gv := Node3D.new()
	gv.name = "Governor"
	gv.position = Vector3(half.x * 0.6, -0.05, -half.y * 0.7)
	mv.add_child(gv)
	_mesh_node("Pinion", gear_mesh(0.018, 10, 0.01), steel, gv)
	_mesh_node("Spindle", _cyl(0.0035, 0.06, 6), steel, gv, Transform3D(Basis(), Vector3(0, 0.02, 0)))
	var fly := Node3D.new()
	fly.name = "Fly"
	fly.position = Vector3(0, 0.04, 0)
	gv.add_child(fly)
	for blade: float in [0.0, PI]:
		_mesh_node("Blade", _box(0.032, 0.002, 0.014), brass, fly, Transform3D(Basis(Vector3.UP, blade) * Basis(Vector3.RIGHT, 0.5), Vector3(cos(blade) * 0.017, 0, sin(blade) * 0.0)))
	_gears.append([fly, 14.0])
	var brake := Node3D.new()
	brake.name = "Brake"
	brake.position = Vector3(half.x * 0.05, -0.052, half.y * 0.86)
	mv.add_child(brake)
	_mesh_node("Lever", _box(0.09, 0.004, 0.009), steel, brake, Transform3D(Basis(Vector3.UP, -0.18), Vector3(0.03, 0, 0)))
	_mesh_node("Stud", _cyl(0.007, 0.012, 8), brass, brake, Transform3D(Basis(), Vector3(-0.02, 0.0, 0)))
	_mesh_node("Pin", _box(0.006, 0.014, 0.006), steel, brake, Transform3D(Basis(), Vector3(0.07, 0.008, -0.012)))
	targets["movement"] = [mv, Vector3(0.0, -0.045, 0), 0.2 * s]
	var to_item := _rel(root, body).basis
	var open_view := (to_item * (_frame_car.basis * Vector3(-0.35, 1.0, 0.0))).normalized()    ## away from the open plate
	for tn in ["spring", "movement", "arbor0", "arbor1", "arbor2"]:
		views[tn] = open_view
	for mi in mv.find_children("*", "MeshInstance3D", true, false):
		mi.set_meta("no_dirt", true)                          ## their dust is their own (shut away inside the car)
		var m := (mi as MeshInstance3D).material_override as StandardMaterial3D
		if m != null and not m in _mats:
			_mats.append(m)
			_clean_cols.append(m.albedo_color)

func _car_frame(delta: float) -> void:
	if _base == null:
		return
	var s := next_step(item)
	var sid := String(s.get("id", ""))
	var open := done(item, "plate") and not done(item, "shut")
	_base_a = move_toward(_base_a, 1.0 if open else 0.0, delta / 0.5)
	var e := _base_a * _base_a * (3.0 - 2.0 * _base_a)
	var hinge := _frame_car * Transform3D(Basis(), Vector3(CAR_BASE["half"].x, 0, 0))
	_base.transform = hinge * Transform3D(Basis(Vector3.BACK, -CAR_SWING * e), Vector3.ZERO)
	# the fastenings: undone one by one, then done up one by one
	var undone := done(item, "tabs") and not done(item, "fold")
	for k in _fast.size():
		var tn := "tab%d" % k
		var at := 1.0 if undone else 0.0
		var working := _hold / float(s["hold"]) if (sid == "tabs" or sid == "fold") and _holding == tn else 0.0
		if sid == "tabs":
			at = 1.0 if _dabbed.has(tn) else working
		elif sid == "fold":
			at = 0.0 if _dabbed.has(tn) else 1.0 - working
		var n: Node3D = _fast[k][0]
		var rest: Transform3D = _fast[k][1]
		if _screwed:
			n.transform = rest * Transform3D(Basis(Vector3.UP, -at * TAU * 2.0), Vector3(0, at * 0.03, 0))
			n.visible = at < 0.99                              ## (taken right out, set aside)
		else:
			n.transform = rest * Transform3D(Basis(Vector3.RIGHT, float(_fast[k][2]) * TAB_SWING * at), Vector3.ZERO)
	# the spring: the old one drawn out, the new one set in
	var broken := spring_broken(item)
	if broken:
		var lift := 1.0 if done(item, "old_spring") else (_hold / float(s["hold"]) if sid == "old_spring" else 0.0)
		_old_spring.position.y = -0.047 + lift * 0.12
		_old_spring.visible = lift < 0.99
		var seat := 1.0 if done(item, "new_spring") else (_hold / float(s["hold"]) if sid == "new_spring" else 0.0)
		_new_spring.position.y = -0.047 + (1.0 - seat) * 0.12
		_new_spring.visible = seat > 0.0
	else:
		_new_spring.visible = false
	var dust := float(item["repair"].get("dust", 1.0)) * (0.5 if broken else 1.0)
	for i in _mats.size():
		var cc: Color = _clean_cols[i]
		(_mats[i] as StandardMaterial3D).albedo_color = cc.lerp(Color(0.33, 0.29, 0.24), dust * 0.7)
	# running: the train turns with the wheels
	var lv := root.get_node_or_null("Living") as Living
	if lv != null and lv.running > 0.0:
		var k2 := sqrt(lv.running / maxf(lv.run_len, 0.01))
		for g: Array in _gears:
			(g[0] as Node3D).rotate_object_local(Vector3.UP, float(g[1]) * delta * k2)

## The car's buttons: winding it (to listen, and at the end to watch it go), and the plate.
func _press_car(s: Dictionary) -> void:
	match String(s["id"]):
		"listen", "run":
			var lv := root.get_node_or_null("Living") as Living
			if lv == null:
				return
			lv.works = not spring_broken(item) or done(item, "new_spring")
			if lv.wind():
				lv.wound.connect(func(_runs: bool) -> void: _complete(s), CONNECT_ONE_SHOT)    ## done once you've heard it
		"plate", "shut":
			Sound.play("mech_pop", -6.0)
			_complete(s)

# ---- the lantern ----------------------------------------------------------------------------------------------------------------------

## Where things are in the Meshy lantern, in its mesh's own units (it is one mesh of loose pieces).
const LAMP := {"glass_from": -0.243, "glass_to": 0.027,           ## the globe's height on the tank
	"hinge": Vector3(0.0, 0.02, -0.09),                              ## it tips back about its top, behind
	"burner": Vector3(0.0, -0.245, 0.0),                             ## where the burner sits, inside the globe
	"cap": Vector3(0.0025, -0.297, 0.133)}                           ## the filler cap's middle, on the tank's front
const GLASS_TILT := 0.9                    ## how far the globe tips back (radians), lifted GLASS_LIFT on the way
const GLASS_LIFT := 0.05
var _glass: Node3D
var _glass_a := 0.0
var _lift_lever: Node3D
var _cap: Node3D
var _cap_rest := Transform3D()
var _cap_axis := Vector3.UP
var _old_wick: Node3D
var _new_wick: Node3D
var _wheel: Node3D
var _wheel_a := 0.0
var _oil: MeshInstance3D
var _flame: Node3D
var _light: OmniLight3D
var _flicker := 0.0

## The mesh's separate pieces: per triangle the piece it belongs to (corners at the same place join them), and each piece's box.
static func pieces(v: PackedVector3Array, idx: PackedInt32Array) -> Array:
	var parent := PackedInt32Array()
	var at := {}
	var of_vert := PackedInt32Array()
	of_vert.resize(v.size())
	for i in v.size():
		var key := Vector3i((v[i] * 20000.0).round())
		if not at.has(key):
			at[key] = parent.size()
			parent.append(parent.size())
		of_vert[i] = at[key]
	for i in range(0, idx.size() - 2, 3):
		for j in [1, 2]:
			var a: int = of_vert[idx[i]]
			var b: int = of_vert[idx[i + j]]
			while parent[a] != a:
				parent[a] = parent[parent[a]]
				a = parent[a]
			while parent[b] != b:
				parent[b] = parent[parent[b]]
				b = parent[b]
			if a != b:
				parent[a] = b
	var roots := PackedInt32Array()
	var boxes := {}
	for i in range(0, idx.size() - 2, 3):
		var r: int = of_vert[idx[i]]
		while parent[r] != r:
			r = parent[r]
		roots.append(r)
		for j in 3:
			var p := v[idx[i + j]]
			boxes[r] = (boxes[r] as AABB).expand(p) if boxes.has(r) else AABB(p, Vector3.ZERO)
	return [roots, boxes]

func _build_lantern() -> void:
	var body := root.find_child("geometry_0", true, false) as MeshInstance3D
	if body == null:
		return
	var s := _rel(root, body).basis.get_scale().x
	var cut := _take_lantern_parts(body)
	if cut.is_empty():
		return
	var skin := body.get_surface_override_material(0) if body.get_surface_override_material_count() > 0 else null
	if skin == null:
		skin = (cut[0] as ArrayMesh).surface_get_material(0)
	# the globe and its wire guard, on a hinge: the glass see-through, so the burner shows inside it
	_glass = Node3D.new()
	_glass.name = "Glass"
	_glass.position = LAMP["hinge"]
	body.add_child(_glass)
	var globe := _mesh_node("Globe", cut[0], null, _glass, Transform3D(Basis(), -(LAMP["hinge"] as Vector3)))
	var pane := (skin as BaseMaterial3D).duplicate() as BaseMaterial3D
	pane.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS
	pane.albedo_color = pane.albedo_color * Color(1, 1, 1, 0.42)
	pane.cull_mode = BaseMaterial3D.CULL_BACK
	pane.render_priority = -1                                   ## (the glass is drawn before the flame, the grime and the wire, so their order never swaps as the lamp turns)
	globe.material_override = pane
	globe.set_meta("bare", true)                                ## glass takes dirt, never rust
	_collide("globe", globe)
	if cut[1] != null:
		var guard := _mesh_node("Guard", cut[1], null, _glass, Transform3D(Basis(), -(LAMP["hinge"] as Vector3)))
		guard.material_override = skin
		_collide("guard", guard)
	parts["glass"] = _glass
	_carry_onto_glass(globe)
	_build_burner(body, s)
	_build_filler(body, cut[2], skin, s)

## Cuts the globe, its wire guard and the filler cap out of the lantern's mesh: [globe, guard, cap] (null where nothing was found).
func _take_lantern_parts(body: MeshInstance3D) -> Array:
	var arr := body.mesh.surface_get_arrays(0)
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] is PackedInt32Array else PackedInt32Array()
	if idx.is_empty():
		idx.resize(v.size())
		for i in v.size():
			idx[i] = i
	var pc := pieces(v, idx)
	var roots: PackedInt32Array = pc[0]
	var boxes: Dictionary = pc[1]
	var cap_piece := -1
	var tank := -1
	for r: int in boxes:
		var b: AABB = boxes[r]
		if b.position.y < -0.45 and b.size.x > 0.3 and b.size.z > 0.3:
			tank = r
		elif b.get_center().distance_to(LAMP["cap"]) < 0.03 and b.size.x < 0.1:
			cap_piece = r
	var lists: Array = [[], [], [], []]                          ## corner indices: kept, globe, guard, cap
	for t in roots.size():
		var r := roots[t]
		var b: AABB = boxes[r]
		var which := 0
		if r == cap_piece:
			which = 3
		elif r == tank:                                          ## the globe was modelled as one with the tank
			var y := (v[idx[t * 3]].y + v[idx[t * 3 + 1]].y + v[idx[t * 3 + 2]].y) / 3.0
			if y > float(LAMP["glass_from"]):
				which = 1
		elif b.position.y >= -0.295 and b.end.y <= 0.0:           ## the guard's wires and their knots
			which = 2
		(lists[which] as Array).append_array([idx[t * 3], idx[t * 3 + 1], idx[t * 3 + 2]])
	if (lists[1] as Array).is_empty():
		return []
	var mat := body.get_surface_override_material(0) if body.get_surface_override_material_count() > 0 else null
	if mat == null:
		mat = body.mesh.surface_get_material(0)
	var meshes: Array = []
	for list: Array in lists:
		if list.is_empty():
			meshes.append(null)
			continue
		var a2 := arr.duplicate()
		a2[Mesh.ARRAY_INDEX] = PackedInt32Array(list)
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a2)
		m.surface_set_material(0, mat)
		meshes.append(m)
	body.mesh = meshes[0]
	for si in body.get_surface_override_material_count():
		body.set_surface_override_material(si, null)
	_recollide(body)
	return [meshes[1], meshes[2], meshes[3]]

## Marks and tells on the glass go with it.
func _carry_onto_glass(globe: MeshInstance3D) -> void:
	var body := _glass.get_parent() as Node3D
	var to_body := _rel(root, body).affine_inverse()
	for mi in root.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		if m == globe or not m.has_meta("clue") or not m.visible:
			continue
		var holder: Node3D = m if m.get_parent() == root else m.get_parent() as Node3D
		if holder == null or holder.get_parent() != root:
			continue
		var p := to_body * (_rel(root, m) * m.get_aabb()).get_center()
		if p.y > float(LAMP["glass_from"]) and p.y < float(LAMP["glass_to"]) and Vector2(p.x, p.z).length() < 0.17:
			var xf_root := _rel(root, holder)
			root.remove_child(holder)
			_glass.add_child(holder)
			holder.transform = _rel(root, _glass).affine_inverse() * xf_root

## The burner under the globe: a deck, the collar and cone, the wick in its tube, the wheel that raises it, and the flame.
func _build_burner(body: MeshInstance3D, s: float) -> void:
	var b := Node3D.new()
	b.name = "Burner"
	b.position = LAMP["burner"]
	body.add_child(b)
	parts["burner"] = b
	var brass := _mat(Color(0.74, 0.55, 0.26), 0.4, 0.6)
	var dull := _mat(Color(0.36, 0.28, 0.17), 0.6, 0.4)
	var deck := _mesh_node("Deck", _cyl(0.078, 0.014, 20), dull, b, Transform3D(Basis(), Vector3(0, -0.003, 0)))
	_collide("deck", deck)
	var collar := _mesh_node("Collar", _cyl(0.042, 0.03, 14), brass, b, Transform3D(Basis(), Vector3(0, 0.019, 0)))
	_collide("collar", collar)
	var cone := CylinderMesh.new()
	cone.top_radius = 0.022
	cone.bottom_radius = 0.042
	cone.height = 0.028
	cone.radial_segments = 14
	cone.rings = 1
	_mesh_node("Cone", cone, brass, b, Transform3D(Basis(), Vector3(0, 0.048, 0)))
	_mesh_node("Tube", _box(0.05, 0.016, 0.016), brass, b, Transform3D(Basis(), Vector3(0, 0.068, 0)))
	# the old wick: burnt short, ragged and black; the new one: clean cotton, cut square
	_old_wick = Node3D.new()
	_old_wick.name = "OldWick"
	_old_wick.position = Vector3(0, 0.084, 0)
	b.add_child(_old_wick)
	var char_m := _mat(Color(0.09, 0.07, 0.06), 0.95)
	var brown := _mat(Color(0.36, 0.24, 0.14), 0.95)
	_mesh_node("Stub", _box(0.034, 0.016, 0.007), brown, _old_wick, Transform3D(Basis(Vector3.BACK, 0.16), Vector3.ZERO))
	_mesh_node("TagA", _box(0.01, 0.014, 0.008), char_m, _old_wick, Transform3D(Basis(Vector3.BACK, 0.5), Vector3(-0.011, 0.012, 0)))
	_mesh_node("TagB", _box(0.007, 0.022, 0.008), char_m, _old_wick, Transform3D(Basis(Vector3.BACK, -0.35), Vector3(0.012, 0.012, 0)))
	_new_wick = Node3D.new()
	_new_wick.name = "NewWick"
	_new_wick.position = _old_wick.position
	b.add_child(_new_wick)
	_mesh_node("Cotton", _box(0.038, 0.032, 0.007), _mat(Color(0.93, 0.88, 0.74), 0.9), _new_wick, Transform3D(Basis(), Vector3(0, 0.004, 0)))
	var grip := _mesh_node("WickHit", _box(0.05, 0.03, 0.02), brass, b, Transform3D(Basis(), Vector3(0, 0.084, 0)))
	grip.visible = false                                      ## the tweezers meet the wick, however short
	_collide("wick", grip)
	targets["wick"] = [b, Vector3(0, 0.092, 0), 0.045 * s]
	# the wick wheel, on its stem out to the side
	_mesh_node("Stem", _cyl(0.005, 0.075, 8), dull, b, Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(0.066, 0.024, 0.022)))
	_wheel = Node3D.new()
	_wheel.name = "Wheel"
	_wheel.position = Vector3(0.108, 0.024, 0.022)
	b.add_child(_wheel)
	var disc := _mesh_node("Knurl", gear_mesh(0.024, 18, 0.01), brass, _wheel, Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3.ZERO))
	_collide("wheel", disc)
	targets["wheel"] = [_wheel, Vector3.ZERO, 0.04 * s]
	# the globe lift lever: a thumb lever on the font's shoulder with its wire up to the globe's rim; pressed, it lifts the globe clear
	_lift_lever = Node3D.new()
	_lift_lever.name = "LiftLever"
	_lift_lever.position = Vector3(-0.1, 0.012, 0.0)
	b.add_child(_lift_lever)
	_mesh_node("Thumb", _box(0.075, 0.008, 0.014), brass, _lift_lever, Transform3D(Basis(), Vector3(-0.03, 0, 0)))
	_mesh_node("Stud", _cyl(0.008, 0.016, 8), dull, _lift_lever, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3.ZERO))
	_mesh_node("Wire", _box(0.005, 0.2, 0.005), dull, b, Transform3D(Basis(), Vector3(-0.11, 0.11, 0.0)))
	# the flame, and the light it gives (only once it's lit)
	_flame = Node3D.new()
	_flame.name = "Flame"
	_flame.position = Vector3(0, 0.1, 0)
	b.add_child(_flame)
	for layer: Array in [[0.024, 0.095, Color(1.0, 0.45, 0.05), 0.034, 0.0], [0.013, 0.055, Color(1.0, 0.95, 0.65), 0.018, 0.019]]:
		var drop := SphereMesh.new()
		drop.radius = layer[0]
		drop.height = layer[1]
		drop.radial_segments = 10
		drop.rings = 6
		var fm := _mat(layer[2])
		fm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_mesh_node("Tongue", drop, fm, _flame, Transform3D(Basis(), Vector3(0, layer[3], layer[4])))   ## (the bright heart in front)
	_light = OmniLight3D.new()
	_light.light_color = Color(1.0, 0.68, 0.32)
	_light.omni_range = 0.8
	_light.omni_attenuation = 1.6
	_light.position = Vector3(0, 0.05, 0)
	_flame.add_child(_light)
	_flame.visible = false
	var front := Vector3(0.1, 0.42, 1.0).normalized()           ## from the front, a little above: under the tipped globe
	views["wick"] = front
	views["wheel"] = Vector3(0.65, 0.3, 0.7).normalized()
	for mi in b.find_children("*", "MeshInstance3D", true, false):
		mi.set_meta("no_dirt", true)

## The filler cap on its own thread, and the neck under it.
func _build_filler(body: MeshInstance3D, cap_mesh: ArrayMesh, skin: Material, s: float) -> void:
	if cap_mesh == null:
		return
	var at: Vector3 = LAMP["cap"]
	_cap_axis = Vector3(0, 0.87, 0.49).normalized()            ## square to the tank's slope
	_cap = Node3D.new()
	_cap.name = "Cap"
	_cap.position = at
	body.add_child(_cap)
	_cap_rest = _cap.transform
	var lid := _mesh_node("CapSkin", cap_mesh, null, _cap, Transform3D(Basis(), -at))
	lid.material_override = skin
	_collide("cap", lid)
	parts["cap"] = _cap
	var neck := Node3D.new()
	neck.name = "Neck"
	neck.transform = Transform3D(_frame(_cap_axis), at - _cap_axis * 0.018)
	body.add_child(neck)
	var ring := _mesh_node("Ring", _cyl(0.027, 0.022, 14), _mat(Color(0.7, 0.52, 0.25), 0.45, 0.6), neck)
	_mesh_node("Hole", _cyl(0.019, 0.002, 14), _mat(Color(0.05, 0.03, 0.02), 1.0), neck, Transform3D(Basis(), Vector3(0, 0.012, 0)))
	_oil = _mesh_node("Oil", _cyl(0.018, 0.002, 14), _mat(Color(0.86, 0.56, 0.12), 0.1, 0.2), neck, Transform3D(Basis(), Vector3(0, 0.0135, 0)))
	_collide("neck", ring)
	for mi in neck.find_children("*", "MeshInstance3D", true, false):
		mi.set_meta("no_dirt", true)
	targets["cap"] = [_cap, _cap_axis * 0.035, 0.05 * s]
	targets["filler"] = [neck, Vector3(0, 0.016, 0), 0.04 * s]
	views["cap"] = (_cap_axis + Vector3(0, -0.1, 0.35)).normalized()
	views["filler"] = views["cap"]

func _lantern_frame(delta: float) -> void:
	if _glass == null:
		return
	var s := next_step(item)
	var sid := String(s.get("id", ""))
	var progress := _hold / float(s["hold"]) if float(s.get("hold", 0.0)) > 0.0 else 0.0
	var open := done(item, "tilt") and not done(item, "shut")
	_glass_a = move_toward(_glass_a, 1.0 if open else 0.0, delta / 0.6)
	var e := _glass_a * _glass_a * (3.0 - 2.0 * _glass_a)
	_glass.transform = Transform3D(Basis(Vector3.RIGHT, GLASS_TILT * e), (LAMP["hinge"] as Vector3) + Vector3(0, GLASS_LIFT * e, 0))
	if _lift_lever != null:
		_lift_lever.basis = Basis(Vector3.BACK, -0.45 * e)                ## (the thumb lever goes down as the globe comes up)
	# the wick: the old one drawn up and out, the new one let down into the tube
	var out := 1.0 if done(item, "old_wick") else (progress if sid == "old_wick" else 0.0)
	_old_wick.position.y = 0.084 + out * 0.09
	_old_wick.visible = out < 0.99
	var seat := 1.0 if done(item, "new_wick") else (progress if sid == "new_wick" else 0.0)
	_new_wick.position.y = 0.084 + (1.0 - seat) * 0.09
	_new_wick.visible = seat > 0.0
	# the wheel: freed by its drop of oil, it runs round
	var want := (TAU * 1.5 if done(item, "wheel") else 0.0) + (TAU * 0.5 if done(item, "light") else 0.0)
	_wheel_a = move_toward(_wheel_a, want, delta * 8.0)
	_wheel.basis = Basis(Vector3.RIGHT, _wheel_a)
	if _cap != null:
		var off := 1.0 if done(item, "cap") and not done(item, "cap_on") else (progress if sid == "cap" else 0.0)
		_cap.transform = _cap_rest * Transform3D(Basis(_cap_axis, off * TAU * 3.0), _cap_axis * off * 0.06)
		_cap.visible = off < 0.99                               ## (off its thread, set aside)
		if _shapes.has("cap"):                                 ## ...and out of the oiler's way
			(_shapes["cap"][0] as CollisionShape3D).disabled = done(item, "cap") and not done(item, "cap_on")   ## (only once it is off)
		var full := 1.0 if done(item, "fill") else (progress if sid == "fill" else 0.0)
		_oil.visible = full > 0.0
		_oil.scale = Vector3(full, 1.0, full)
	var lit := on_bench and done(item, "light")
	_flame.visible = lit
	if lit:
		_flicker += delta
		var f := 1.0 + 0.09 * sin(_flicker * 13.0) + 0.06 * sin(_flicker * 31.0)
		_flame.scale = Vector3(1.0, f, 1.0)
		_light.light_energy = 0.28 * f                       ## a warm glow on the counter, not a flood

## The lantern's buttons: tipping the globe back and down, capping the tank, striking a match.
func _press_lantern(s: Dictionary) -> void:
	match String(s["id"]):
		"tilt", "shut":
			Sound.play("mech_creak" if s["id"] == "tilt" else "mech_pop", -8.0)
		"cap_on":
			Sound.play("tool_screw", -6.0)
		"light":
			Sound.play("mech_match", -4.0)
	_complete(s)

# ---- the candlestick telephone --------------------------------------------------------------------------------------------------------

## Where things are in the Meshy phone, in its mesh's own units (one mesh of loose pieces; the mouthpiece looks along +z).
const PHONE := {"ferrule": Vector3(-0.1425, 0.129, 0.0025),       ## where the cord goes into the top of the earpiece
	"mouth": Vector3(0.057, 0.349, 0.165),                           ## the transmitter's face, which the mouthpiece screws on to
	"hook": Vector3(0.002, 0.078, 0.004),                            ## the switch hook's pivot, in the stand
	"column": Vector2(0.056, 0.009)}
const EAR_LIFT := Vector3(-0.13, 0.15, 0.09)                         ## the earpiece off its hook, held to the ear
const EAR_TILT := -0.5
const HOOK_RISE := -0.24                   ## radians the freed hook springs up once the earpiece is off it
var _ear: Node3D
var _ear_a := 0.0
var _listen := 0.0                         ## seconds the earpiece is still held up, listening
var _hook: Node3D
var _hook_a := 0.0
var _horn: Node3D
var _cord: MeshInstance3D
var _cord_arrays: Array = []
var _cord_w := PackedFloat32Array()        ## per cord vertex: how far it follows the earpiece (1 at the earpiece, 0 at the base)
var _cord_old: Material
var _cord_new: Material
var _fray: Node3D
var _grit: Node3D
var _capsule: Node3D

func _build_phone() -> void:
	var body := root.find_child("geometry_0", true, false) as MeshInstance3D
	if body == null:
		return
	var s := _rel(root, body).basis.get_scale().x
	var cut := _take_phone_parts(body)
	if cut.is_empty():
		return
	var skin := body.get_surface_override_material(0) if body.get_surface_override_material_count() > 0 else null
	if skin == null:
		skin = (cut["ear"] as ArrayMesh).surface_get_material(0)
	# each loose part on its own pivot
	_ear = _phone_part(body, "Earpiece", PHONE["ferrule"], cut["ear"], skin)
	_hook = _phone_part(body, "Hook", PHONE["hook"], cut["hook"], skin)
	_horn = _phone_part(body, "Mouthpiece", PHONE["mouth"], cut["horn"], skin)
	parts["earpiece"] = _ear
	parts["hook"] = _hook
	parts["mouthpiece"] = _horn
	# the cord, which bends as the earpiece is lifted
	_cord = _mesh_node("Cord", cut["cord"], null, body)
	_cord.material_override = skin
	_cord_old = skin
	_cord_new = _mat(Color(0.2, 0.3, 0.22), 0.9)               ## new green cloth-covered flex
	_collide("cord", _cord)
	parts["cord"] = _cord
	_weigh_cord()
	for pair: Array in [["ear", _ear], ["horn", _horn]]:
		_carry_onto(pair[1], (cut[pair[0]] as ArrayMesh).get_aabb().grow(0.02))
	_build_phone_works(body, s)

func _phone_part(body: MeshInstance3D, pname: String, at: Vector3, mesh: ArrayMesh, skin: Material) -> Node3D:
	var n := Node3D.new()
	n.name = pname
	n.position = at
	body.add_child(n)
	var mi := _mesh_node(pname + "Skin", mesh, null, n, Transform3D(Basis(), -at))
	mi.material_override = skin
	_collide(pname.to_lower(), mi)
	return n

## Takes the earpiece, the switch hook, the mouthpiece (with its pierced plate) and the cord out of the phone's mesh.
func _take_phone_parts(body: MeshInstance3D) -> Dictionary:
	var arr := body.mesh.surface_get_arrays(0)
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var nrm: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var uv: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
	var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] is PackedInt32Array else PackedInt32Array()
	if idx.is_empty():
		idx.resize(v.size())
		for i in v.size():
			idx[i] = i
	var pc := pieces(v, idx)
	var roots: PackedInt32Array = pc[0]
	var boxes: Dictionary = pc[1]
	var lists := {"body": [], "ear": [], "hook": [], "horn": [], "cord": []}     ## triangle corners, [position, normal, uv]
	var mouth: Vector3 = PHONE["mouth"]
	for t in roots.size():
		var b: AABB = boxes[roots[t]]
		var c := b.get_center()
		var tri: Array = []
		for j in 3:
			var q := idx[t * 3 + j]
			tri.append([v[q], nrm[q], uv[q]])
		if b.size.y > 0.5 and c.x < -0.05 and b.end.y < 0.2:
			(lists["cord"] as Array).append_array(tri)
		elif c.x < 0.0 and c.y > 0.05 and c.y < 0.1 and b.size.y < 0.07:
			(lists["hook"] as Array).append_array(tri)
		elif c.x < -0.1 and b.end.y <= 0.135:
			(lists["ear"] as Array).append_array(tri)
		elif b.size.z < 0.03 and c.z > 0.2 and c.y > 0.3:         ## the pierced plate
			(lists["horn"] as Array).append_array(tri)
		elif b.size.z > 0.3 and b.end.y > 0.4:                    ## the mouthpiece was modelled as one with the neck: cut at its seat
			var sides := _split(tri, Transform3D.IDENTITY, 2, 1.0, mouth.z)
			_fan(sides[0], lists["body"])
			_fan(sides[1], lists["horn"])
		else:
			(lists["body"] as Array).append_array(tri)
	for k: String in lists:
		if (lists[k] as Array).is_empty():
			return {}
	var mat := body.get_surface_override_material(0) if body.get_surface_override_material_count() > 0 else null
	if mat == null:
		mat = body.mesh.surface_get_material(0)
	var out := {}
	for k: String in lists:
		var pv := PackedVector3Array()
		var pn := PackedVector3Array()
		var pu := PackedVector2Array()
		for q: Array in lists[k]:
			pv.append(q[0])
			pn.append(q[1])
			pu.append(q[2])
		var a2 := []
		a2.resize(Mesh.ARRAY_MAX)
		a2[Mesh.ARRAY_VERTEX] = pv
		a2[Mesh.ARRAY_NORMAL] = pn
		a2[Mesh.ARRAY_TEX_UV] = pu
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a2)
		m.surface_set_material(0, mat)
		out[k] = m
	body.mesh = out["body"]
	for si in body.get_surface_override_material_count():
		body.set_surface_override_material(si, null)
	_recollide(body)
	return out

## Marks and tells lying on a part that moves go with it (`box`: the part's own, in the mesh's units).
func _carry_onto(part: Node3D, box: AABB) -> void:
	var body := part.get_parent() as Node3D
	var to_body := _rel(root, body).affine_inverse()
	for mi in root.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		if not m.has_meta("clue") or not m.visible:
			continue
		var holder: Node3D = m if m.get_parent() == root else m.get_parent() as Node3D
		if holder == null or holder.get_parent() != root:
			continue
		if box.has_point(to_body * (_rel(root, m) * m.get_aabb()).get_center()):
			var xf_root := _rel(root, holder)
			root.remove_child(holder)
			part.add_child(holder)
			holder.transform = _rel(root, part).affine_inverse() * xf_root

## How far each part of the cord follows the earpiece: by how far along the cord it lies from the earpiece end.
func _weigh_cord() -> void:
	_cord_arrays = _cord.mesh.surface_get_arrays(0)
	var v: PackedVector3Array = _cord_arrays[Mesh.ARRAY_VERTEX]
	var spot := {}
	var at: Array[Vector3] = []
	var of_vert := PackedInt32Array()
	for p in v:
		var key := Vector3i((p * 20000.0).round())
		if not spot.has(key):
			spot[key] = at.size()
			at.append(p)
		of_vert.append(spot[key])
	var links: Array = []
	for i in at.size():
		links.append({})
	for i in range(0, of_vert.size() - 2, 3):
		for j in 3:
			var a := of_vert[i + j]
			var b := of_vert[i + (j + 1) % 3]
			links[a][b] = true
			links[b][a] = true
	var far := PackedFloat32Array()
	far.resize(at.size())
	far.fill(INF)
	var open: Array = []
	for i in at.size():
		if at[i].distance_to(PHONE["ferrule"]) < 0.035:
			far[i] = 0.0
			open.append(i)
	while not open.is_empty():                                  ## shortest way along the cord from the earpiece
		var a: int = open.pop_front()
		for b: int in links[a]:
			var d := far[a] + at[a].distance_to(at[b])
			if d < far[b] - 0.0001:
				far[b] = d
				open.append(b)
	var longest := 0.001
	for d in far:
		if d != INF:
			longest = maxf(longest, d)
	_cord_w.resize(v.size())
	for i in v.size():
		var d := far[of_vert[i]]
		_cord_w[i] = 0.0 if d == INF else pow(1.0 - d / longest, 1.6)

func _bend_cord(delta_at_ear: Vector3) -> void:
	var a2 := _cord_arrays.duplicate()
	var v: PackedVector3Array = (_cord_arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).duplicate()
	for i in v.size():
		v[i] += delta_at_ear * _cord_w[i]
	a2[Mesh.ARRAY_VERTEX] = v
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a2)
	_cord.mesh = m

## The transmitter behind the mouthpiece, the cord's two screws, its frayed end, and the terminal box at the base.
func _build_phone_works(body: MeshInstance3D, s: float) -> void:
	var mouth: Vector3 = PHONE["mouth"]
	var brass := _mat(Color(0.76, 0.57, 0.27), 0.4, 0.6)
	var steel := _mat(Color(0.78, 0.76, 0.7), 0.35, 0.7)
	var dark := _mat(Color(0.08, 0.07, 0.06), 0.9)
	var capsule := Node3D.new()
	capsule.name = "Transmitter"
	capsule.position = mouth
	body.add_child(capsule)
	_capsule = capsule
	var face := _mesh_node("Face", _cyl(0.062, 0.008, 22), brass, capsule, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 0, 0.002)))
	_collide("transmitter", face)
	_mesh_node("Diaphragm", _cyl(0.046, 0.003, 22), _mat(Color(0.62, 0.62, 0.66), 0.35, 0.5), capsule, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 0, 0.008)))
	for k in 4:
		var a := TAU * float(k) / 4.0 + PI * 0.25
		_mesh_node("Stud%d" % k, _cyl(0.006, 0.006, 8), steel, capsule, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(cos(a) * 0.052, sin(a) * 0.052, 0.008)))
	_grit = Node3D.new()
	_grit.name = "Grit"
	capsule.add_child(_grit)
	var r := RandomNumberGenerator.new()
	r.seed = 11
	var clump := _mat(Color(0.04, 0.035, 0.03), 1.0)
	var pale := _mat(Color(0.42, 0.34, 0.24), 1.0)
	for k in 34:
		var q := Vector2.from_angle(r.randf() * TAU) * sqrt(r.randf()) * 0.044
		var sz := r.randf_range(0.006, 0.014)
		_mesh_node("Clump%d" % k, _box(sz, sz * 0.8, sz * 0.5), clump if k % 3 != 0 else pale, _grit,
			Transform3D(Basis(Vector3.BACK, r.randf() * PI), Vector3(q.x, q.y, 0.011 + r.randf() * 0.004)))
	targets["carbon"] = [capsule, Vector3(0, 0, 0.014), 0.11 * s]             ## (room to brush round it)
	targets["seat"] = [capsule, Vector3(0, 0.052, 0.012), 0.045 * s]
	targets["mouthpiece"] = [_horn, Vector3(0, 0, 0.062), 0.055 * s]      ## on its axis: it stays put as it turns
	var front := Vector3(0.28, 0.25, 1.0).normalized()
	for tn in ["carbon", "seat", "mouthpiece"]:
		views[tn] = front
	# the cord's screw at the earpiece, and the strands showing where it has frayed
	var top := Vector3.ZERO                                    ## (the earpiece's pivot is the ferrule)
	var screw := _mesh_node("EarScrew", _cyl(0.014, 0.012, 10), steel, _ear, Transform3D(Basis(), top + Vector3(0.022, 0.006, 0.0)))
	_mesh_node("Slot", _box(0.02, 0.002, 0.004), dark, screw, Transform3D(Basis(), Vector3(0, 0.0065, 0)))
	_collide("ear_screw", screw)
	targets["end_ear"] = [_ear, Vector3(0.022, 0.014, 0.0), 0.04 * s]
	targets["cord_ear"] = [_ear, Vector3(-0.002, 0.018, 0.0), 0.045 * s]
	views["end_ear"] = Vector3(-0.15, 0.75, 0.65).normalized()
	views["cord_ear"] = views["end_ear"]
	_fray = Node3D.new()
	_fray.name = "Fray"
	_ear.add_child(_fray)
	for k in 6:
		_mesh_node("Strand%d" % k, _box(0.003, 0.034, 0.003), _mat(Color(0.82, 0.55, 0.28) if k % 2 == 0 else Color(0.55, 0.45, 0.32), 0.7), _fray,
			Transform3D(Basis(Vector3(cos(k * 1.9), 0, sin(k * 1.9)).normalized(), 0.65 + 0.1 * k), Vector3(sin(k * 2.2) * 0.012, 0.026, cos(k * 1.4) * 0.012)))
	var knot := _mesh_node("CordHit", _box(0.03, 0.03, 0.03), steel, _ear, Transform3D(Basis(), Vector3(-0.002, 0.012, 0)))
	knot.visible = false                                       ## the tweezers meet the cord's end
	_collide("cord_end", knot)
	# the terminal box where the cord reaches the base
	var v: PackedVector3Array = _cord_arrays[Mesh.ARRAY_VERTEX]
	var end := Vector3.ZERO
	var n := 0
	for i in v.size():
		if _cord_w[i] < 0.004:
			end += v[i]
			n += 1
	end = end / float(maxi(1, n))
	var col: Vector2 = PHONE["column"]
	var out := Vector3(end.x - col.x, 0, end.z - col.y)
	var reach := out.length()
	out = out.normalized()
	var inner := 0.2
	var block := Node3D.new()
	block.name = "Terminal"
	block.transform = Transform3D(Basis(Vector3.UP, atan2(out.x, out.z)), Vector3(col.x, end.y, col.y) + out * (inner + reach) * 0.5)
	body.add_child(block)
	var wood := _mesh_node("Box", _box(0.075, 0.04, maxf(0.05, reach - inner + 0.02)), _mat(Color(0.2, 0.12, 0.07), 0.6), block)
	_collide("terminal", wood)
	var bs := _mesh_node("BaseScrew", _cyl(0.016, 0.012, 10), steel, block, Transform3D(Basis(), Vector3(0, 0.026, 0.0)))
	_mesh_node("Slot", _box(0.024, 0.002, 0.004), dark, bs, Transform3D(Basis(), Vector3(0, 0.0065, 0)))
	_collide("base_screw", bs)
	targets["end_base"] = [block, Vector3(0, 0.034, 0), 0.045 * s]
	views["end_base"] = (Vector3(0, 0.8, 0) + out * 0.65).normalized()
	targets["hook"] = [_hook, Vector3(-0.012, 0.016, 0.0), 0.045 * s]
	views["hook"] = Vector3(-0.25, 0.55, 0.8).normalized()
	for node: Node3D in [capsule, block, _fray]:
		for mi in node.find_children("*", "MeshInstance3D", true, false):
			mi.set_meta("no_dirt", true)
	screw.set_meta("no_dirt", true)
	knot.set_meta("no_dirt", true)

func _phone_frame(delta: float) -> void:
	if _ear == null:
		return
	var s := next_step(item)
	var sid := String(s.get("id", ""))
	var progress := _hold / float(s["hold"]) if float(s.get("hold", 0.0)) > 0.0 else 0.0
	# the earpiece: held to the ear for a listen, and while the line is tried; otherwise on its hook
	_listen = maxf(0.0, _listen - delta)
	var up := _listen > 0.0 or (on_bench and done(item, "test") and not done(item, "hang"))
	var before := _ear_a
	_ear_a = move_toward(_ear_a, 1.0 if up else 0.0, delta / 0.6)
	var e := _ear_a * _ear_a * (3.0 - 2.0 * _ear_a)
	_ear.transform = Transform3D(Basis(Vector3.BACK, EAR_TILT * e), (PHONE["ferrule"] as Vector3) + EAR_LIFT * e)
	if before != _ear_a:
		_bend_cord(EAR_LIFT * e)
	# the hook springs up once it's free; stiff, it barely stirs
	_hook_a = move_toward(_hook_a, (1.0 if done(item, "hook") else 0.12) * e, delta * 4.0)
	_hook.basis = Basis(Vector3.BACK, HOOK_RISE * _hook_a)
	# the mouthpiece, off its thread and back
	var off := 0.0
	if done(item, "mouth_off") and not done(item, "mouth_on"):
		off = 1.0 - progress if sid == "mouth_on" else 1.0
	elif sid == "mouth_off":
		off = progress
	_horn.transform = Transform3D(Basis(Vector3.BACK, off * TAU * 2.0), (PHONE["mouth"] as Vector3) + Vector3(0, 0, off * 0.09))
	_horn.visible = off < 0.99
	_capsule.visible = off > 0.02                              ## (shut away until the mouthpiece starts off)
	if _shapes.has("mouthpiece"):
		(_shapes["mouthpiece"][0] as CollisionShape3D).disabled = done(item, "mouth_off") and not done(item, "mouth_on")
	var dust := float(item["repair"].get("dust", 1.0))
	_grit.visible = dust > 0.02 and not done(item, "carbon")
	_grit.scale = Vector3(1.0, 1.0, 1.0) * (0.35 + 0.65 * dust)
	# the cord: frayed, drawn out, and the new one fastened end by end
	var pulled := done(item, "old_cord") and not done(item, "new_cord")
	var fastening := sid == "new_cord" and not _dabbed.is_empty()
	_cord.visible = not pulled or fastening
	_cord.material_override = _cord_new if done(item, "new_cord") or fastening else _cord_old
	var drawing := progress if sid == "old_cord" else 0.0
	_cord.position = Vector3(-0.1, 0.03, 0) * drawing
	_fray.visible = not done(item, "old_cord")
	_fray.position = _cord.position

## The phone's buttons: lifting the earpiece to listen, trying the line, and hanging up.
func _press_phone(s: Dictionary) -> void:
	match String(s["id"]):
		"listen":
			_listen = 2.4
			Sound.play("mech_crackle", -6.0)
		"test":
			Sound.play("mech_pop", -12.0)
			Sound.play("mech_tone", -8.0)
		"hang":
			Sound.play("tool_down", -6.0, 0.8)
	_complete(s)

# ---- the folding camera ---------------------------------------------------------------------------------------------------------------

## Where things are in the camera, in its mesh's own units (it looks along +z).
const CAMERA := {"lens": Vector3(0.001, -0.123, 0.2845),         ## the front glass's middle
	"glass_r": 0.079, "z0": -0.11, "z1": 0.215,                      ## the bellows stretch between these, carrying all in front of z1
	"lever": Vector3(0.132, 0.035, 0.282)}
var _front: Node3D                         ## the front standard: arms, lens board's fittings, the lens
var _bellows: MeshInstance3D
var _bellows_arrays: Array = []
var _pins: Node3D                          ## the pinholes' marks, riding on the bellows
var _pin_at := Vector3.ZERO                ## ...and where they are, as modelled
var _patch: MeshInstance3D
var _lever: Node3D
var _lever_a := 0.0
var _haze: MeshInstance3D
var _fluff: Node3D                         ## the dust lying in sound bellows' creases, till it's brushed out
var _blades: MeshInstance3D
const CAM_FOLDED := -0.14                 ## how far the front stands in when the camera is folded (the run goes to -0.11 and back)
var _slide := 0.0                          ## the front standard's place along the rails (+ forward)
var _run_t := -1.0                         ## seconds into a run along the rails (-1: still)
var _blink := 0.0                          ## seconds left of the shutter's blink

## A camera whose bellows came in with pinholes (the loupe's clue).
static func bellows_holed(it: Dictionary) -> bool:
	for c: Dictionary in it.get("clues", []):
		if c["id"] == "bellows":
			return true
	return false

func _build_camera() -> void:
	var body := root.find_child("geometry_0", true, false) as MeshInstance3D
	if body == null or body.mesh.get_surface_count() < 3:
		return
	var s := _rel(root, body).basis.get_scale().x
	_front = Node3D.new()
	_front.name = "Front"
	body.add_child(_front)
	_lever = Node3D.new()
	_lever.name = "Lever"
	_lever.position = CAMERA["lever"]
	_front.add_child(_lever)
	# sort the model's loose pieces: the bellows, the front standard, its shutter lever; the case, bed and struts stay
	var keep := ArrayMesh.new()
	var front := ArrayMesh.new()
	var lever := ArrayMesh.new()
	var bellows := ArrayMesh.new()
	for si in body.mesh.get_surface_count():
		var arr := body.mesh.surface_get_arrays(si)
		var mat := body.get_surface_override_material(si) if si < body.get_surface_override_material_count() else null
		if mat == null:
			mat = body.mesh.surface_get_material(si)
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
		var pc := pieces(v, idx)
		var roots: PackedInt32Array = pc[0]
		var boxes: Dictionary = pc[1]
		var lists: Array = [[], [], [], []]                     ## kept, front, lever, bellows
		for t in roots.size():
			var b: AABB = boxes[roots[t]]
			var which := 0
			if si > 0:                                           ## the lens and its glass
				which = 1
			elif b.size.z > 0.4 and b.size.y > 0.3 and b.end.x < 0.19 and b.position.x > -0.19:     ## (the right rail is as long, but flat)
				which = 3
			elif b.position.z > 0.25 and b.position.y > 0.0:
				which = 2
			elif b.position.z > 0.2 and b.end.y < 0.11 and absf(b.get_center().x) < 0.2:
				which = 1
			(lists[which] as Array).append_array([idx[t * 3], idx[t * 3 + 1], idx[t * 3 + 2]])
		for k in 4:
			if (lists[k] as Array).is_empty():
				continue
			var a2 := arr.duplicate()
			a2[Mesh.ARRAY_INDEX] = PackedInt32Array(lists[k])
			var into: ArrayMesh = [keep, front, lever, bellows][k]
			into.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a2)
			into.surface_set_material(into.get_surface_count() - 1, mat)
			if k == 3:
				_bellows_arrays = a2
	if bellows.get_surface_count() == 0 or front.get_surface_count() == 0:
		return
	body.mesh = keep
	for si in body.get_surface_override_material_count():
		body.set_surface_override_material(si, null)
	_recollide(body)
	_bellows = _mesh_node("Bellows", bellows, null, body)
	_collide("bellows", _bellows)
	var fm := _mesh_node("Standard", front, null, _front)
	_collide("standard", fm)
	if lever.get_surface_count() > 0:
		var lm := _mesh_node("LeverSkin", lever, null, _lever, Transform3D(Basis(), -(CAMERA["lever"] as Vector3)))
		_collide("lever", lm)
	parts["front"] = _front
	parts["bellows"] = _bellows
	parts["lever"] = _lever
	_sort_camera_marks(body)
	_build_camera_works(body, s)

## The lens engraving and anything else on the front goes with the front; marks on the bellows ride on the bellows.
func _sort_camera_marks(body: MeshInstance3D) -> void:
	_pins = Node3D.new()
	_pins.name = "Pins"
	body.add_child(_pins)
	var to_body := _rel(root, body).affine_inverse()
	var found := 0
	for mi in root.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		if not m.has_meta("clue") or not m.visible:
			continue
		var holder: Node3D = m if m.get_parent() == root else m.get_parent() as Node3D
		if holder == null or holder.get_parent() != root:
			continue
		var p := to_body * (_rel(root, m) * m.get_aabb()).get_center()
		var to: Node3D = null
		if p.z > 0.24 and p.y < 0.12 and p.y > -0.32 and absf(p.x) < 0.2:
			to = _front
		elif p.z > -0.12 and p.z <= 0.24 and p.y > -0.32 and p.y < 0.19 and absf(p.x) < 0.2:
			to = _pins                                           ## (wear and tells on the bellows too: they ride along)
		if to != null:
			var xf_root := _rel(root, holder)
			root.remove_child(holder)
			to.add_child(holder)
			holder.transform = _rel(root, to).affine_inverse() * xf_root
	for c: Dictionary in item.get("clues", []):
		if c["id"] == "bellows" and c.has("pos"):
			_pin_at = to_body * (c["pos"] as Vector3)
			found += 1
	if found == 0:
		_pin_at = Vector3(0.17, 0.02, 0.1)

func _build_camera_works(body: MeshInstance3D, s: float) -> void:
	var lens: Vector3 = CAMERA["lens"]
	var r: float = CAMERA["glass_r"]
	# the patch: a square of new black leather laid over the holes
	_patch = _mesh_node("Patch", _box(0.006, 0.046, 0.06), _mat(Color(0.24, 0.12, 0.06), 0.5), _pins, Transform3D(Basis(), _pin_at + Vector3(0.002, -0.006, 0)))
	_patch.set_meta("no_dirt", true)
	_collide("patch", _patch)
	# the haze on the glass, the shutter's blades behind it
	var fog := _mat(Color(0.62, 0.66, 0.6, 0.6), 0.9)
	fog.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	fog.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_haze = _mesh_node("Haze", _cyl(r * 0.96, 0.002, 24), fog, _front, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), lens + Vector3(0, 0, 0.006)))
	_haze.set_meta("no_dirt", true)
	var black := _mat(Color(0.015, 0.012, 0.012), 1.0)
	black.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_blades = _mesh_node("Blades", _cyl(r, 0.002, 6), black, _front, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), lens + Vector3(0, 0, 0.009)))
	_blades.set_meta("no_dirt", true)
	_blades.visible = false
	var grip := _mesh_node("LensHit", _cyl(r, 0.004, 16), black, _front, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), lens + Vector3(0, 0, 0.004)))
	grip.visible = false
	grip.set_meta("no_dirt", true)
	_collide("glass", grip)
	targets["lens"] = [_front, lens + Vector3(0, 0, 0.008), 0.11 * s]
	views["lens"] = Vector3(0.12, 0.2, 1.0).normalized()
	targets["pinholes"] = [_pins, _pin_at + Vector3(0.008, 0, 0), 0.06 * s]
	views["pinholes"] = Vector3(1.0, 0.12, 0.28).normalized()
	if not bellows_holed(item):
		_dust_folds(body)
	targets["folds"] = [_bellows, Vector3(0.0, 0.14, 0.07), 0.16 * s]
	views["folds"] = Vector3(0.15, 0.85, 0.5).normalized()
	# the rails: only the right one was modelled; its twin is laid on the left
	var rail := _mirrored_rail(body.mesh as ArrayMesh)
	if rail != null:
		_collide("left_rail", _mesh_node("LeftRail", rail, null, body))
	# the focusing rack: a toothed strip down the middle of the bed, and the pinion knob that runs the front along it
	var rack := _mesh_node("Rack", _box(0.018, 0.012, 0.3), _mat(Color(0.7, 0.55, 0.28), 0.4, 0.7), body, Transform3D(Basis(), Vector3(0.0, -0.372, 0.2)))
	rack.set_meta("no_dirt", true)
	for t in 14:
		var tooth := _mesh_node("Tooth%d" % t, _box(0.02, 0.006, 0.008), _mat(Color(0.7, 0.55, 0.28), 0.4, 0.7), body, Transform3D(Basis(), Vector3(0.0, -0.364, 0.07 + 0.02 * float(t))))
		tooth.set_meta("no_dirt", true)
	var knob := _mesh_node("FocusKnob", gear_mesh(0.026, 16, 0.016), _mat(Color(0.6, 0.45, 0.22), 0.45, 0.7), body, Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(0.05, -0.352, 0.05)))
	knob.set_meta("no_dirt", true)
	var k := 0
	for spot: Vector3 in [Vector3(0.158, -0.356, 0.175), Vector3(-0.158, -0.356, 0.175)]:
		targets["rail%d" % k] = [body, spot, 0.045 * s]
		views["rail%d" % k] = Vector3(signf(spot.x) * 0.75, 0.5, 0.55).normalized()
		k += 1
	targets["lever"] = [_lever, Vector3(0.0, 0.015, 0.024), 0.055 * s]
	views["lever"] = Vector3(0.3, 0.35, 1.0).normalized()
	if _bellows_arrays.size() > 0 and (not done(item, "unfold") or done(item, "fold")):
		_slide = CAM_FOLDED                                   ## it comes folded: the front home against the case
		_stretch(_slide)

## Pale clumps of dust lying along the top of the bellows.
func _dust_folds(body: MeshInstance3D) -> void:
	_fluff = Node3D.new()
	_fluff.name = "Fluff"
	body.add_child(_fluff)
	var faces := _bellows.mesh.get_faces()
	var tops: Array = []                                      ## the triangles that face up, on the top of the bellows
	for i in range(0, faces.size() - 2, 3):
		var n := (faces[i + 2] - faces[i]).cross(faces[i + 1] - faces[i]).normalized()
		var c := (faces[i] + faces[i + 1] + faces[i + 2]) / 3.0
		if n.y > 0.6 and c.y > 0.02 and c.z < float(CAMERA["z1"]):
			tops.append(i)
	if tops.is_empty():
		return
	var r := RandomNumberGenerator.new()
	r.seed = 23
	var mats := [_mat(Color(0.68, 0.6, 0.48), 1.0), _mat(Color(0.5, 0.43, 0.34), 1.0)]
	for k in 70:
		var i: int = tops[r.randi() % tops.size()]
		var u := r.randf()
		var w := r.randf() * (1.0 - u)
		var p := faces[i] + (faces[i + 1] - faces[i]) * u + (faces[i + 2] - faces[i]) * w
		var sz := r.randf_range(0.006, 0.016)
		var bit := _mesh_node("Mote%d" % k, _box(sz, 0.003, sz * r.randf_range(0.4, 1.0)), mats[k % 2], _fluff,
			Transform3D(Basis(Vector3.UP, r.randf() * PI), p + Vector3(0, 0.003, 0)))
		bit.set_meta("no_dirt", true)

## The right-hand rail's triangles, mirrored across the camera.
static func _mirrored_rail(mesh: ArrayMesh) -> ArrayMesh:
	var arr := mesh.surface_get_arrays(0)
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	var pc := pieces(v, idx)
	var roots: PackedInt32Array = pc[0]
	var list := PackedInt32Array()
	for t in roots.size():
		var b: AABB = pc[1][roots[t]]
		if b.position.x > 0.12 and b.size.z > 0.35 and b.end.y < -0.34:
			list.append_array([idx[t * 3], idx[t * 3 + 2], idx[t * 3 + 1]])      ## (mirrored: wound the other way)
	if list.is_empty():
		return null
	var a2 := arr.duplicate()
	var mv := v.duplicate()
	var mn: PackedVector3Array = (arr[Mesh.ARRAY_NORMAL] as PackedVector3Array).duplicate()
	for i in mv.size():
		mv[i].x = -mv[i].x
		mn[i].x = -mn[i].x
	a2[Mesh.ARRAY_VERTEX] = mv
	a2[Mesh.ARRAY_NORMAL] = mn
	a2[Mesh.ARRAY_TANGENT] = null
	a2[Mesh.ARRAY_INDEX] = list
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a2)
	out.surface_set_material(0, mesh.surface_get_material(0))
	return out

## The bellows drawn out (or pushed in) by `d`, all in front of them going along.
func _stretch(d: float) -> void:
	var z0: float = CAMERA["z0"]
	var z1: float = CAMERA["z1"]
	var a2 := _bellows_arrays.duplicate()
	var v: PackedVector3Array = (_bellows_arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).duplicate()
	for i in v.size():
		v[i].z += d * clampf((v[i].z - z0) / (z1 - z0), 0.0, 1.0)
	a2[Mesh.ARRAY_VERTEX] = v
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a2)
	m.surface_set_material(0, _bellows.mesh.surface_get_material(0))
	_bellows.mesh = m
	_front.position.z = d
	_pins.position.z = d * clampf((_pin_at.z - z0) / (z1 - z0), 0.0, 1.0)

func _camera_frame(delta: float) -> void:
	if _front == null:
		return
	var s := next_step(item)
	var sid := String(s.get("id", ""))
	var rep: Dictionary = item["repair"]
	# the patch, over the pinholes
	var patched := done(item, "patch")
	_patch.visible = patched or (sid == "patch" and _hold > 0.0)
	if _shapes.has("patch"):
		(_shapes["patch"][0] as CollisionShape3D).disabled = not patched
	for mi in _pins.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		if m != _patch and m.get_parent() != null and (_rel(_pins, m) * m.get_aabb()).get_center().distance_to(_pin_at) < 0.045:
			m.visible = not patched
	# the dust in the folds: fewer clumps as the brush goes over them
	if _fluff != null:
		var left := 0.0 if done(item, "folds") else float(rep.get("dust", 1.0))
		var n := _fluff.get_child_count()
		for i in n:
			(_fluff.get_child(i) as Node3D).visible = float(i) < left * n
	# the glass: clouded until it's polished
	var haze := 0.0 if done(item, "polish") else float(rep.get("haze", 1.0))
	_haze.visible = haze > 0.02
	(_haze.material_override as StandardMaterial3D).albedo_color.a = 0.6 * haze
	# the lever drops once freed
	_lever_a = move_toward(_lever_a, 1.0 if done(item, "lever") else 0.0, delta * 3.0)
	_lever.transform = Transform3D(Basis(Vector3.BACK, -0.65 * _lever_a), (CAMERA["lever"] as Vector3) + Vector3(0, -0.012 * _lever_a, 0))
	# folded: the front pushed home against the case, the bellows closed; opened, it is drawn out to where it works (and folded again at the end)
	if _run_t < 0.0:
		var rest_d := CAM_FOLDED if (not done(item, "unfold") or done(item, "fold")) else 0.0
		if absf(_slide - rest_d) > 0.0005:
			_slide = move_toward(_slide, rest_d, delta * 0.2)
			_stretch(_slide)
	# a run along the rails: in toward the case, out past its mark, and home
	if _run_t >= 0.0:
		_run_t += delta
		var path := [[0.0, 0.0], [0.7, -0.11], [1.0, -0.11], [1.8, 0.045], [2.1, 0.045], [2.6, 0.0]]
		var d := 0.0
		for i in range(1, path.size()):
			if _run_t <= float(path[i][0]):
				var t: float = (_run_t - float(path[i - 1][0])) / (float(path[i][0]) - float(path[i - 1][0]))
				d = lerpf(path[i - 1][1], path[i][1], t * t * (3.0 - 2.0 * t))
				break
		if _run_t >= float(path[-1][0]):
			_run_t = -1.0
			d = 0.0
		if d != _slide:
			_slide = d
			_stretch(d)
	# the shutter
	if _blink > 0.0:
		_blink = maxf(0.0, _blink - delta)
	_blades.visible = _blink > 0.0

## The camera's buttons: a look at the bellows against the lamp, a run along the rails, the shutter.
func _press_camera(s: Dictionary) -> void:
	match String(s["id"]):
		"run":
			if _run_t >= 0.0:
				return
			_run_t = 0.0
			Sound.play("mech_ratchet", -14.0, 0.7)
		"fire":
			_blink = 0.22
			Sound.play("mech_shutter", -4.0)
		"unfold", "fold":
			Sound.play("mech_creak", -8.0)                    ## (the front draws out or slides home: _camera_frame moves it)
	_complete(s)

# ---- the snow globe -------------------------------------------------------------------------------------------------------------------

## The base's underside, in the Meshy mesh's units: the felt is a ten-sided disc let into it (its middle, and how far its flat sides
## are from there), turned by "turn".
const GLOBE := {"mid": Vector2(-0.004, -0.022), "apothem": 0.3, "turn": 0.0, "deep": 0.03}
const FELT_SWING := 2.2                    ## how far the felt swings down about its back edge (radians)
var _felt: Node3D
var _felt_a := 0.0
var _plug_old: Node3D
var _plug_new: Node3D
var _water: MeshInstance3D
var _gap: Node3D                           ## the air gap's mark under the top of the dome (a leaking globe)
var _low := 0.0                            ## the underside's height
var _shake_t := -1.0
var _model_rest := Basis.IDENTITY

## A snow globe that came in short of water (the loupe's clue).
static func leaking(it: Dictionary) -> bool:
	for c: Dictionary in it.get("clues", []):
		if c["id"] == "water":
			return true
	return false

func _build_globe() -> void:
	var body := root.find_child("geometry_0", true, false) as MeshInstance3D
	if body == null:
		return
	var s := _rel(root, body).basis.get_scale().x
	var faces := body.mesh.get_faces()
	_low = INF
	for p in faces:
		_low = minf(_low, p.y)
	var mid := Vector3((GLOBE["mid"] as Vector2).x, _low, (GLOBE["mid"] as Vector2).y)
	var a: float = GLOBE["apothem"]
	var sheet := _cut_felt(body, mid, a)
	if sheet == null:
		return
	# the felt, on its hinge at the back edge, with its glued side behind it
	_felt = Node3D.new()
	_felt.name = "Felt"
	_felt.position = mid + Vector3(0, 0, -a)
	body.add_child(_felt)
	var skin := _mesh_node("FeltSkin", sheet, null, _felt, Transform3D(Basis(), -_felt.position))
	skin.material_override = body.material_override
	var back := _mesh_node("Glued", _cyl(a * 0.97, 0.002, 10), _mat(Color(0.42, 0.33, 0.2), 0.95), _felt, Transform3D(Basis(), Vector3(0, 0.006, a)))
	back.set_meta("no_dirt", true)
	var hem := TorusMesh.new()                                ## the felt's turned-over edge, ten-sided like the base it covers, with its stitching
	hem.inner_radius = a * 0.925
	hem.outer_radius = a * 1.0
	hem.rings = 10
	hem.ring_segments = 4
	var hem_mat := _mat(Color(0.3, 0.14, 0.09), 0.95)
	hem_mat.albedo_texture = null
	var hem_mi := _mesh_node("Hem", hem, hem_mat, _felt, Transform3D(Basis(Vector3.UP, float(GLOBE["turn"])).scaled(Vector3(1, 0.45, 1)), Vector3(0, 0.0, a)))
	hem_mi.set_meta("no_dirt", true)
	for k in 10:                                              ## a stitch across the hem at every corner and every side's middle
		var ang := float(GLOBE["turn"]) + TAU * (float(k) + 0.5) / 10.0
		var st := _mesh_node("Stitch%d" % k, _box(0.004, 0.003, 0.016), _mat(Color(0.82, 0.7, 0.5), 0.9), _felt,
			Transform3D(Basis(Vector3.UP, -ang), Vector3(sin(ang) * a * 0.9, 0.003, a + cos(ang) * a * 0.9)))
		st.set_meta("no_dirt", true)
	_collide("felt", skin)
	parts["felt"] = _felt
	_carry_onto_felt(mid, a)
	# under it: the base's wooden recess, the filling hole with its brass collar, the water, and the stopper
	var deep: float = GLOBE["deep"]
	var wood := _mat(Color(0.34, 0.17, 0.08), 0.8)
	var floor_mi := _mesh_node("Recess", _cyl(a * 1.04, 0.004, 10), wood, body, Transform3D(Basis(), mid + Vector3(0, deep, 0)))
	_collide("recess", floor_mi)
	var wall := _cyl(a * 1.04, deep, 10)
	wall.cap_top = false
	wall.cap_bottom = false
	var wm := _mat(Color(0.26, 0.12, 0.06), 0.85)
	wm.cull_mode = BaseMaterial3D.CULL_DISABLED
	var wall_mi := _mesh_node("Wall", wall, wm, body, Transform3D(Basis(), mid + Vector3(0, deep * 0.5, 0)))
	var brass := _mat(Color(0.76, 0.57, 0.27), 0.4, 0.6)
	var collar := _mesh_node("Collar", _cyl(0.085, 0.012, 18), brass, body, Transform3D(Basis(), mid + Vector3(0, deep - 0.006, 0)))
	_mesh_node("Hole", _cyl(0.056, 0.002, 18), _mat(Color(0.03, 0.03, 0.04), 1.0), body, Transform3D(Basis(), mid + Vector3(0, deep - 0.013, 0)))
	_water = _mesh_node("Water", _cyl(0.052, 0.002, 18), _mat(Color(0.35, 0.62, 0.85), 0.05, 0.3), body, Transform3D(Basis(), mid + Vector3(0, deep - 0.0145, 0)))
	_plug_old = _stopper(body, "OldStopper", _mat(Color(0.34, 0.2, 0.14) if leaking(item) else Color(0.2, 0.17, 0.15), 0.9), leaking(item))
	_plug_new = _stopper(body, "NewStopper", _mat(Color(0.09, 0.09, 0.1), 0.55), false)
	for mi: MeshInstance3D in [floor_mi, wall_mi, collar, _water]:
		mi.set_meta("no_dirt", true)
	for mi in body.find_children("Hole", "MeshInstance3D", false, false):
		mi.set_meta("no_dirt", true)
	_collide("collar", collar)
	var hit := _mesh_node("StopperHit", _cyl(0.07, 0.004, 14), brass, body, Transform3D(Basis(), mid + Vector3(0, deep - 0.03, 0)))
	hit.visible = false                                       ## the tool meets the hole whether the stopper is in it or not
	hit.set_meta("no_dirt", true)
	_collide("hole", hit)
	var under := Vector3(0.0, -1.0, 0.42).normalized()        ## from below and in front, clear of the swung felt
	targets["felt"] = [body, mid + Vector3(0, 0.0, a * 0.78), 0.1 * s]
	targets["stopper"] = [body, mid + Vector3(0, deep - 0.032, 0), 0.09 * s]
	targets["loose"] = [body, mid + _aside(), 0.11 * s]
	targets["glue"] = [_felt, Vector3(0, -0.004, a), 0.3 * s]      ## on the felt itself: it moves as it's pressed home
	for tn in ["felt", "glue"]:
		views[tn] = Vector3(0.0, -1.0, 0.12).normalized()
	views["stopper"] = under
	views["loose"] = under
	# the air gap's mark
	for c: Dictionary in item.get("clues", []):
		if c["id"] == "water" and c.has("pos"):
			for mi in root.find_children("*", "MeshInstance3D", true, false):
				var m := mi as MeshInstance3D
				if m.has_meta("clue") and m.get_parent() != null and m.get_parent().get_parent() == root \
						and (_rel(root, m) * m.get_aabb()).get_center().distance_to(c["pos"]) < 0.035:
					_gap = m.get_parent() as Node3D
	var model := body.get_parent() as Node3D
	_model_rest = model.basis

## Where a stopper that has been drawn out lies, from the felt's middle: to one side of the recess.
func _aside() -> Vector3:
	return Vector3(0.18, float(GLOBE["deep"]) - 0.014, 0.08)

func _stopper(body: MeshInstance3D, pname: String, mat: Material, cracked: bool) -> Node3D:
	var n := Node3D.new()
	n.name = pname
	body.add_child(n)
	var head := _mesh_node("Head", _cyl(0.058, 0.018, 16), mat, n, Transform3D(Basis(), Vector3(0, -0.012, 0)))
	var plug := CylinderMesh.new()
	plug.top_radius = 0.036
	plug.bottom_radius = 0.05
	plug.height = 0.03
	plug.radial_segments = 16
	plug.rings = 1
	_mesh_node("Plug", plug, mat, n, Transform3D(Basis(), Vector3(0, 0.012, 0)))
	for k in 3:                                               ## the rubber stopper's ribs, that grip the hole
		var rib := TorusMesh.new()
		rib.inner_radius = 0.037 + 0.004 * float(k)
		rib.outer_radius = 0.046 + 0.004 * float(k)
		rib.rings = 14
		rib.ring_segments = 4
		_mesh_node("Rib%d" % k, rib, mat, n, Transform3D(Basis().scaled(Vector3(1, 0.5, 1)), Vector3(0, 0.0 + 0.011 * float(k), 0)))
	_mesh_node("Tab", _box(0.05, 0.008, 0.012), mat, n, Transform3D(Basis(), Vector3(0, -0.025, 0)))
	if cracked:                                               ## perished: split across
		var dark := _mat(Color(0.05, 0.03, 0.02), 1.0)
		for k in 3:
			_mesh_node("Crack%d" % k, _box(0.05 - 0.01 * k, 0.002, 0.004), dark, n, Transform3D(Basis(Vector3.UP, 1.1 * k), Vector3(0.008 * k - 0.008, -0.0222, 0.01 * k)))
	for mi in n.get_children():
		(mi as MeshInstance3D).set_meta("no_dirt", true)
	_collide(pname.to_lower(), head)
	return n

## Cuts the felt out of the underside along its ten straight sides: `body` keeps the rim round it, the felt comes back as its own mesh.
func _cut_felt(body: MeshInstance3D, mid: Vector3, a: float) -> ArrayMesh:
	var keep := ArrayMesh.new()
	var cut := ArrayMesh.new()
	for si in body.mesh.get_surface_count():
		var arr := body.mesh.surface_get_arrays(si)
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var nrm: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
		var uv: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
		var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
		var stay: Array = []
		var gone: Array = []
		for i in range(0, idx.size() - 2, 3):
			var tri: Array = []
			var high := -INF
			for j in 3:
				var q := idx[i + j]
				tri.append([v[q], nrm[q], uv[q]])
				high = maxf(high, v[q].y)
			if high > _low + 0.02:                               ## not on the underside
				stay.append_array(tri)
				continue
			var poly := tri
			var outside: Array = []
			for k in 10:
				var side := Transform3D(Basis(Vector3.UP, float(GLOBE["turn"]) + TAU * float(k) / 10.0), mid)
				var halves := _split(poly, side.affine_inverse(), 0, 1.0, a)
				_fan(halves[1], outside)
				poly = halves[0]
				if poly.is_empty():
					break
			if poly.is_empty():
				stay.append_array(tri)
				continue
			stay.append_array(outside)
			_fan(poly, gone)
		for pair: Array in [[keep, stay], [cut, gone]]:
			if (pair[1] as Array).is_empty():
				continue
			var pv := PackedVector3Array()
			var pn := PackedVector3Array()
			var pu := PackedVector2Array()
			for q: Array in pair[1]:
				pv.append(q[0])
				pn.append(q[1])
				pu.append(q[2])
			var a2 := []
			a2.resize(Mesh.ARRAY_MAX)
			a2[Mesh.ARRAY_VERTEX] = pv
			a2[Mesh.ARRAY_NORMAL] = pn
			a2[Mesh.ARRAY_TEX_UV] = pu
			var mesh := pair[0] as ArrayMesh
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a2)
			var mat := body.get_surface_override_material(si)
			if mat == null:
				mat = body.mesh.surface_get_material(si)
			mesh.surface_set_material(mesh.get_surface_count() - 1, mat)
	if cut.get_surface_count() == 0:
		return null
	body.mesh = keep
	for si in body.get_surface_override_material_count():
		body.set_surface_override_material(si, null)
	_recollide(body)
	return cut

## A copy's price sticker, and any wear under the base, goes with the felt.
func _carry_onto_felt(mid: Vector3, a: float) -> void:
	var body := _felt.get_parent() as Node3D
	var to_body := _rel(root, body).affine_inverse()
	for mi in root.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		if not m.has_meta("clue") or not m.visible:
			continue
		var holder: Node3D = m if m.get_parent() == root else m.get_parent() as Node3D
		if holder == null or holder.get_parent() != root:
			continue
		var p := to_body * (_rel(root, m) * m.get_aabb()).get_center()
		if p.y < _low + 0.04 and Vector2(p.x - mid.x, p.z - mid.z).length() < a:
			var xf_root := _rel(root, holder)
			root.remove_child(holder)
			_felt.add_child(holder)
			holder.transform = _rel(root, _felt).affine_inverse() * xf_root

func _globe_frame(delta: float) -> void:
	if _felt == null:
		return
	var s := next_step(item)
	var sid := String(s.get("id", ""))
	var progress := _hold / float(s["hold"]) if float(s.get("hold", 0.0)) > 0.0 else 0.0
	var rep: Dictionary = item["repair"]
	var mid := Vector3((GLOBE["mid"] as Vector2).x, _low, (GLOBE["mid"] as Vector2).y)
	var deep: float = GLOBE["deep"]
	var leaks := leaking(item)
	# the felt: peeled back, and pressed down again under the cloth
	var open := 0.0
	if done(item, "glue"):
		open = 0.0
	elif sid == "glue":
		open = 0.28 * float(rep.get("press", 1.0))        ## laid nearly to, then pressed home
	elif done(item, "felt"):
		open = 1.0
	elif sid == "felt":
		open = progress * 0.25
	_felt_a = move_toward(_felt_a, open, delta * 2.5)
	_felt.basis = Basis(Vector3.RIGHT, FELT_SWING * _felt_a)
	# the stopper: out to one side, and back (or a new one in)
	var in_at := mid + Vector3(0, deep - 0.012, 0)
	var out_at := mid + _aside()
	var back_in := "plug" if leaks else "refit"
	var out := 0.0
	if done(item, "stopper") and not done(item, back_in):
		out = 1.0
	elif sid == "stopper":
		out = progress
	if leaks:
		_plug_old.position = in_at.lerp(out_at, out)
		_plug_old.visible = not done(item, "fill") and not done(item, "plug")      ## (perished: thrown away)
		var seat := 1.0 if done(item, "plug") else (progress if sid == "plug" else 0.0)
		_plug_new.position = out_at.lerp(in_at, seat)
		_plug_new.visible = seat > 0.0
	else:
		var seat2 := progress if sid == "refit" else 0.0
		_plug_old.position = in_at.lerp(out_at, out * (1.0 - seat2))
		_plug_old.visible = true
		_plug_new.visible = false
		var grime := 0.0 if done(item, "wash") else float(rep.get("dust", 1.0))
		((_plug_old.get_child(0) as MeshInstance3D).material_override as StandardMaterial3D).albedo_color = Color(0.2, 0.17, 0.15).lerp(Color(0.5, 0.43, 0.3), grime)
	if _felt_a < 0.02:                                        ## shut away under the felt: nothing of it shows through
		_plug_old.visible = false
		_plug_new.visible = false
	for tn in ["oldstopper", "newstopper"]:
		if _shapes.has(tn):
			(_shapes[tn][0] as CollisionShape3D).disabled = not (_shapes[tn][1] as Node3D).is_visible_in_tree()
	# the water comes up in the hole as it's filled, and the air under the dome goes
	var full := 1.0 if done(item, "fill") else (progress if sid == "fill" else (0.0 if leaks else 1.0))
	_water.visible = full > 0.02
	_water.scale = Vector3(full, 1.0, full)
	if _gap != null:
		_gap.visible = full < 0.98
		_gap.scale = Vector3.ONE * (1.0 - full * 0.9)
	# shaken: rocked to and fro, so the snow goes up
	if _shake_t >= 0.0:
		_shake_t += delta
		var model := (_felt.get_parent() as Node3D).get_parent() as Node3D
		var k := clampf(1.0 - _shake_t / 2.2, 0.0, 1.0)
		model.basis = Basis(Vector3.BACK, sin(_shake_t * 11.0) * 0.28 * k) * _model_rest
		if _shake_t >= 2.2:
			_shake_t = -1.0
			model.basis = _model_rest

## The globe's buttons: a look at the dome against the light, and a shake.
func _press_globe(s: Dictionary) -> void:
	match String(s["id"]):
		"shake":
			if _shake_t >= 0.0:
				return
			_shake_t = 0.0
			Sound.play("tool_cloth", -8.0, 0.7)
		"check":
			Sound.play("tool_pick", -8.0)
	_complete(s)

# ---- the dog bank ---------------------------------------------------------------------------------------------------------------------

var _crust: Node3D                         ## the rust caked in the coin slot, till it's brushed out

## An old coin bank has no works: only its slot, clogged with rust. The crumbs of it lie along the slot (the model's own second
## surface is the slot's worn rim, tools/repair_antiques.py), from one end to the other.
func _build_bank() -> void:
	var body := root.find_child("geometry_0", true, false) as MeshInstance3D
	if body == null or body.mesh.get_surface_count() < 2:
		return
	var s := _rel(root, body).basis.get_scale().x
	var rim: PackedVector3Array = body.mesh.surface_get_arrays(1)[Mesh.ARRAY_VERTEX]
	var idx: PackedInt32Array = body.mesh.surface_get_arrays(1)[Mesh.ARRAY_INDEX]
	# the slot runs down the dog's back: the rim's line in x and y (least squares), its two ends, and how wide it is
	var n := 0.0
	var sx := 0.0
	var sy := 0.0
	var sxx := 0.0
	var sxy := 0.0
	var lo := INF
	var hi := -INF
	for i in idx:
		var p := rim[i]
		n += 1.0
		sx += p.x
		sy += p.y
		sxx += p.x * p.x
		sxy += p.x * p.y
		lo = minf(lo, p.x)
		hi = maxf(hi, p.x)
	if n < 3.0:
		return
	var slope := (n * sxy - sx * sy) / (n * sxx - sx * sx)
	var base := (sy - slope * sx) / n
	var along := Vector3(1.0, slope, 0.0).normalized()
	var out := Vector3(-slope, 1.0, 0.0).normalized()
	_crust = Node3D.new()
	_crust.name = "Crust"
	body.add_child(_crust)
	var r := RandomNumberGenerator.new()
	r.seed = 31
	var mats := [_mat(Color(0.55, 0.26, 0.09), 0.95), _mat(Color(0.36, 0.15, 0.06), 0.95), _mat(Color(0.68, 0.4, 0.16), 0.95)]
	for k in 60:
		var x := lerpf(lo + 0.006, hi - 0.006, (float(k % 20) + r.randf()) / 20.0)
		var p := Vector3(x, base + slope * x, r.randf_range(-0.014, 0.014)) + out * r.randf_range(0.0, 0.006)
		var sz := r.randf_range(0.008, 0.017)
		var bit := _mesh_node("Flake%d" % k, _box(sz, sz * 0.45, sz * r.randf_range(0.6, 1.0)), mats[k % 3], _crust,
			Transform3D(Basis(out, r.randf() * PI) * _frame(out, along), p))
		bit.set_meta("no_dirt", true)
	var mid_x := (lo + hi) * 0.5
	var mid := Vector3(mid_x, base + slope * mid_x, 0.0) + out * 0.008
	parts["slot"] = _crust
	targets["slot"] = [body, mid, 0.12 * s]
	views["slot"] = (out * 0.95 + Vector3(0, 0, 0.3)).normalized()

func _bank_frame() -> void:
	if _crust == null:
		return
	var left := 0.0 if done(item, "slot") else float(item["repair"].get("slot", 1.0))
	var n := _crust.get_child_count()
	for i in n:                                              ## brushed out a flake at a time, here and there along the slot
		(_crust.get_child(i) as Node3D).visible = float((i * 37) % n) < left * n

# ---- the carved bear ------------------------------------------------------------------------------------------------------------------

const WAXED := Color(0.86, 0.76, 0.68)     ## wax warms the wood and deepens it a little...
const WAXED_ROUGH := 0.62                  ## ...and buffed, it takes a soft shine: far short of a resin copy's gloss
const WAXED_SPECULAR := 0.32
var _wax: Array = []                       ## per surface of the carving: [its own material, its colour, its roughness] as it came
var _waxed := -1.0

## A carving has no works: once clean, it is waxed and buffed. The wood's own materials (a copy of them, for this piece alone) take the
## wax as the cloth works it in. The cloth goes anywhere on the broad of its side.
func _build_bear() -> void:
	var body: MeshInstance3D
	for mi in root.find_children("*", "MeshInstance3D", true, false):
		if not mi.has_meta("clue"):
			body = mi as MeshInstance3D
			break
	if body == null:
		return
	for si in body.mesh.get_surface_count():
		var mat := body.get_active_material(si) as BaseMaterial3D
		if mat == null:
			continue
		var own := mat.duplicate() as BaseMaterial3D
		body.set_surface_override_material(si, own)
		_wax.append([own, own.albedo_color, own.roughness, own.metallic_specular])
	var xf := _rel(root, body)
	var s := xf.basis.get_scale().x
	var box := body.mesh.get_aabb()
	var at := box.get_center() + Vector3(0, box.size.y * 0.1, 0)
	var tris := body.mesh.get_faces()
	var hit := Models._ray(tris, at + Vector3(box.size.x, 0, 0), Vector3.LEFT)      ## on its flank
	if hit == Vector3.INF:
		hit = at + Vector3(box.size.x * 0.4, 0, 0)
	targets["flank"] = [body, hit, box.size.z * 0.28 * s]
	views["flank"] = Vector3(1.0, 0.3, 0.2).normalized()

func _bear_frame() -> void:
	var k := 1.0 if done(item, "wax") else 1.0 - float(item["repair"].get("wax", 1.0))
	if k == _waxed:
		return
	_waxed = k
	for w: Array in _wax:
		var m := w[0] as BaseMaterial3D
		m.albedo_color = (w[1] as Color) * Color.WHITE.lerp(WAXED, k)
		m.roughness = lerpf(float(w[2]), minf(WAXED_ROUGH, float(w[2])), k)
		m.metallic_specular = lerpf(float(w[3]), minf(WAXED_SPECULAR, float(w[3])), k)

# ---- the duck decoy -------------------------------------------------------------------------------------------------------------------

const DUCK_EYE := Vector2(0.257, 0.287)    ## where the eyes sit on the head, in the Meshy mesh's units: height, and along (z)
var _eyes: Array = []                      ## per eye: [meter and step id, bead's material, haze, glint]

## A decoy has no works either: it has glass eyes, gone dull. A bead is set in each (the model's are only painted), under a film that
## the cloth takes off.
func _build_duck() -> void:
	var body := root.find_child("geometry_0", true, false) as MeshInstance3D
	if body == null:
		return
	var s := _rel(root, body).basis.get_scale().x
	var tris := body.mesh.get_faces()
	for side: float in [1.0, -1.0]:                           ## the duck looks along +z: its left eye is on +x
		var key := "eye_l" if side > 0.0 else "eye_r"
		var hit := Models._ray(tris, Vector3(side, DUCK_EYE.x, DUCK_EYE.y), Vector3(-side, 0, 0))
		if hit == Vector3.INF:
			continue
		var eye := Node3D.new()
		eye.name = key
		var out := Vector3.ZERO                                              ## square to the head just there
		for i in range(0, tris.size() - 2, 3):
			if ((tris[i] + tris[i + 1] + tris[i + 2]) / 3.0).distance_to(hit) < 0.03:
				out += (tris[i + 2] - tris[i]).cross(tris[i + 1] - tris[i])
		if out.x * side <= 0.0:
			out = Vector3(side, 0, 0)
		out = out.normalized()
		eye.transform = Transform3D(_frame(out), hit)                        ## (+y out of the head)
		body.add_child(eye)
		var ring := _mesh_node("Setting", _cyl(0.0138, 0.004, 16), _mat(Color(0.22, 0.14, 0.05), 0.7), eye)
		var glass := _mat(Color(0.16, 0.07, 0.015), 0.9)
		var dome := SphereMesh.new()
		dome.radius = 0.0108
		dome.height = 0.009
		dome.radial_segments = 14
		dome.rings = 7
		var bead := _mesh_node("Bead", dome, glass, eye, Transform3D(Basis(), Vector3(0, 0.0022, 0)))
		var glint := _mesh_node("Glint", _box(0.0035, 0.0012, 0.0035), _mat(Color(1, 1, 1)), eye, Transform3D(Basis(Vector3.UP, 0.6), Vector3(0.003, 0.0068, -0.003)))
		(glint.material_override as StandardMaterial3D).shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		var film := _mat(Color(0.5, 0.45, 0.36, 0.8), 1.0)
		film.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		var cap := SphereMesh.new()
		cap.radius = 0.0118
		cap.height = 0.0105
		cap.radial_segments = 14
		cap.rings = 7
		var haze := _mesh_node("Film", cap, film, eye, Transform3D(Basis(), Vector3(0, 0.0024, 0)))
		for mi: MeshInstance3D in [ring, bead, glint, haze]:
			mi.set_meta("no_dirt", true)
		_collide(key, bead)
		_eyes.append([key, glass, haze, glint])
		targets[key] = [eye, Vector3(0, 0.008, 0), 0.115 * s]          ## (room to rub round it)
		views[key] = Vector3(side * 0.92, 0.18, 0.35).normalized()

func _duck_frame() -> void:
	for e: Array in _eyes:
		var left := 0.0 if done(item, e[0]) else float(item["repair"].get(e[0], 1.0))
		var glass := e[1] as StandardMaterial3D
		glass.roughness = lerpf(0.05, 0.9, left)
		(e[2] as MeshInstance3D).visible = left > 0.02
		((e[2] as MeshInstance3D).material_override as StandardMaterial3D).albedo_color.a = 0.8 * left
		(e[3] as MeshInstance3D).visible = left < 0.25

# ---- the stoneware jug ----------------------------------------------------------------------------------------------------------------

const JUG_MOUTH := Vector3(-0.0165, 0.405, 0.0)    ## the top of the neck, under the cork, in the Meshy mesh's units
var _cork: Node3D
var _cork_a := 0.0                         ## the cork: 0 home .. 1 drawn out
var _muck: Node3D

## The jug's cork is a loose piece of the model: it comes out, and under it is the neck's mouth, furred with old muck.
func _build_jug() -> void:
	var body := root.find_child("geometry_0", true, false) as MeshInstance3D
	if body == null:
		return
	var s := _rel(root, body).basis.get_scale().x
	var arr := body.mesh.surface_get_arrays(0)
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	var pc := pieces(v, idx)
	var roots: PackedInt32Array = pc[0]
	var keep := PackedInt32Array()
	var lid := PackedInt32Array()
	for t in roots.size():
		var b: AABB = pc[1][roots[t]]
		var corner := [idx[t * 3], idx[t * 3 + 1], idx[t * 3 + 2]]
		if b.position.y > 0.38 and b.size.x < 0.2:
			lid.append_array(corner)
		else:
			keep.append_array(corner)
	if lid.is_empty():
		return
	var mat := body.get_surface_override_material(0) if body.get_surface_override_material_count() > 0 else null
	if mat == null:
		mat = body.mesh.surface_get_material(0)
	var meshes: Array = []
	for list: PackedInt32Array in [keep, lid]:
		var a2 := arr.duplicate()
		a2[Mesh.ARRAY_INDEX] = list
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a2)
		m.surface_set_material(0, mat)
		meshes.append(m)
	body.mesh = meshes[0]
	for si in body.get_surface_override_material_count():
		body.set_surface_override_material(si, null)
	_recollide(body)
	_cork = Node3D.new()
	_cork.name = "Cork"
	_cork.position = JUG_MOUTH
	body.add_child(_cork)
	var skin := _mesh_node("CorkSkin", meshes[1], null, _cork, Transform3D(Basis(), -JUG_MOUTH))
	_collide("cork", skin)
	parts["cork"] = _cork
	# the mouth: a glazed lip, the dark of the neck, and the muck furred round inside it
	var lip := TorusMesh.new()
	lip.inner_radius = 0.043
	lip.outer_radius = 0.062
	lip.rings = 20
	lip.ring_segments = 6
	var ring := _mesh_node("Lip", lip, _mat(Color(0.3, 0.13, 0.05), 0.3), body, Transform3D(Basis().scaled(Vector3(1, 0.5, 1)), JUG_MOUTH + Vector3(0, 0.004, 0)))
	var hole := _mesh_node("Neck", _cyl(0.046, 0.002, 18), _mat(Color(0.05, 0.03, 0.02), 1.0), body, Transform3D(Basis(), JUG_MOUTH + Vector3(0, 0.0045, 0)))
	_collide("lip", ring)
	_collide("neck", hole)
	_muck = Node3D.new()
	_muck.name = "Muck"
	body.add_child(_muck)
	var r := RandomNumberGenerator.new()
	r.seed = 41
	var mats := [_mat(Color(0.52, 0.47, 0.3), 1.0), _mat(Color(0.34, 0.36, 0.2), 1.0), _mat(Color(0.62, 0.55, 0.42), 1.0)]
	for k in 46:
		var q := Vector2.from_angle(r.randf() * TAU) * lerpf(0.008, 0.047, sqrt(r.randf()))
		var sz := r.randf_range(0.007, 0.015)
		var bit := _mesh_node("Fur%d" % k, _box(sz, 0.004, sz * r.randf_range(0.5, 1.0)), mats[k % 3], _muck,
			Transform3D(Basis(Vector3.UP, r.randf() * PI), JUG_MOUTH + Vector3(q.x, 0.008 + r.randf() * 0.004, q.y)))
		bit.set_meta("no_dirt", true)
	for mi: MeshInstance3D in [ring, hole]:
		mi.set_meta("no_dirt", true)
	targets["cork"] = [_cork, Vector3(0, 0.07, 0), 0.075 * s]
	targets["neck"] = [body, JUG_MOUTH + Vector3(0, 0.012, 0), 0.1 * s]
	views["cork"] = Vector3(-0.25, 0.7, 0.68).normalized()
	views["neck"] = views["cork"]

func _jug_frame(delta: float) -> void:
	if _cork == null:
		return
	var s := next_step(item)
	var out := done(item, "uncork") and not done(item, "cork")
	var want := 1.0 if out else (_hold / float(s["hold"]) * 0.5 if s.get("id", "") == "uncork" else 0.0)
	_cork_a = move_toward(_cork_a, want, delta * 3.0)
	_cork.position = JUG_MOUTH + Vector3(0, _cork_a * 0.16, 0)
	_cork.visible = _cork_a < 0.99                            ## (drawn right out, set aside)
	if _shapes.has("cork"):
		(_shapes["cork"][0] as CollisionShape3D).disabled = not _cork.visible
	var left := 0.0 if done(item, "neck") else float(item["repair"].get("neck", 1.0))
	var n := _muck.get_child_count()
	for i in n:
		(_muck.get_child(i) as Node3D).visible = _cork_a > 0.05 and float((i * 29) % n) < left * n

# ---- each frame, and the bench's steps ------------------------------------------------------------------------------------------------

var _marker: MeshInstance3D
static var seeking := false                 ## Expert Insight on the bench is on: the place to mend shows as a small green pulse

func _apply_state() -> void:
	var open_back := kind == "pocket_watch" and done(item, "open") and not done(item, "close")      ## (set aside open)
	_back = 1.0 if open_back else 0.0
	_back_want = _back
	_marker = MeshInstance3D.new()
	_marker.name = "Marker"
	var sm := SphereMesh.new()
	sm.radius = 0.5
	sm.height = 1.0
	sm.radial_segments = 10
	sm.rings = 5
	_marker.mesh = sm
	var mm := StandardMaterial3D.new()
	mm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mm.albedo_color = Color(0.396, 1.0, 0.196, 0.75)           ## lime, as the dirt's glow; depth-tested, so it is never seen through the piece
	mm.no_depth_test = false
	_marker.material_override = mm
	_marker.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_marker.visible = false
	_marker.top_level = true
	_marker.set_meta("no_dirt", true)                       ## (no grime on it; it isn't a mark on the piece either)
	_marker.set_meta("marker", true)                        ## ...nor part of its size: it mustn't count when the piece is stood on a shelf
	add_child(_marker)

## A music box comes in with its lid shut, until the lid has been opened. Called by attach AFTER the details are mounted on their parts
## (ClueMount works from the parts as modelled: a lid already shut would take none of its details, and they'd float when it opened).
func shut_lid() -> void:
	if kind != "music_box":
		return
	var lv := root.get_node_or_null("Living") as Living
	if lv != null:
		for hp: Dictionary in lv.parts:
			if hp["type"] == "hinge":
				hp["t"] = 0.0 if done(item, "lid") else 1.0
				hp["target"] = hp["t"]
				lv._pose(hp)

## The faint ring of light at where the next step wants a tool (only on the bench).
func _mark_target() -> void:
	if _marker == null:
		return
	var ts := step_targets() if on_bench and seeking else []         ## (only with Expert Insight on)
	if ts.is_empty() or (kind == "pocket_watch" and String(next_step(item).get("id", "")) != "open" and _back < 0.9):
		_marker.visible = false
		return
	var tw := target_world(ts[0])
	if tw.is_empty():
		_marker.visible = false
		return
	var r: float = minf(float(tw[1]), 0.012)                       ## a small spot on the surface
	var pulse := 1.0 + 0.3 * sin(Time.get_ticks_msec() * 0.006)
	_marker.global_transform = Transform3D(Basis().scaled(Vector3.ONE * r * pulse), tw[0])
	_marker.visible = true

func _process(delta: float) -> void:
	if root == null or not is_instance_valid(root) or not root.is_inside_tree():
		return
	match kind:
		"compass":
			_compass_frame(delta)
		"pocket_watch":
			_watch_frame(delta)
		"music_box":
			_box_frame(delta)
		"toy_car":
			_car_frame(delta)
		"lantern":
			_lantern_frame(delta)
		"candlestick_phone":
			_phone_frame(delta)
		"camera":
			_camera_frame(delta)
		"snow_globe":
			_globe_frame(delta)
		"dog_bank":
			_bank_frame()
		"carved_bear":
			_bear_frame()
		"duck_decoy":
			_duck_frame()
		"jug":
			_jug_frame(delta)
	if _lid_jiggle > 0.0:
		_lid_jiggle = maxf(0.0, _lid_jiggle - delta)
		var lv := root.get_node_or_null("Living") as Living
		if lv != null:
			for p: Dictionary in lv.parts:
				if p["type"] == "hinge":
					p["t"] = clampf(float(p["t"]) + sin(_lid_jiggle * 40.0) * 0.004, 0.0, 1.0)
					lv._pose(p)
	_mark_target()
	for k: String in _shapes:
		var sh: Array = _shapes[k]
		if is_instance_valid(sh[0]) and is_instance_valid(sh[1]):
			(sh[0] as CollisionShape3D).transform = _rel(root, sh[1])

## Where target `name` is in the world, and how near the tool must be.
func target_world(tname: String) -> Array:
	if not targets.has(tname):
		return []
	var t: Array = targets[tname]
	var n: Node3D = t[0]
	return [n.global_transform * (t[1] as Vector3), float(t[2]) * root.global_transform.basis.get_scale().x]

## The side target `tname` is reached from, in the piece's own space (UP if it has none).
func view_of(tname: String) -> Vector3:
	return views.get(tname, Vector3.UP)

## The targets the next step wants a tool at (a several-place step: those not yet done).
func step_targets() -> Array:
	var s := next_step(item)
	if locked or s.get("kind", "") != "tool" and s.get("kind", "") != "brush":
		return []
	if MULTI.has(s["target"]):
		return (MULTI[s["target"]] as Array).filter(func(tn: String) -> bool: return not _dabbed.has(tn))
	return [s["target"]]

## Each frame on the bench: is the next step done? `tip` is where the tool's tip is (INF if none), `tool` the one in hand, `touching`
## whether it's pressed on the piece, `moving` whether it's rubbing. Cleaning steps are checked against the piece's grime.
func bench_update(delta: float, tool: String, tip: Vector3, touching: bool, moving: bool) -> void:
	var s := next_step(item)
	if s.is_empty():
		return
	if String(s.get("id", "")) == "lid" and kind == "music_box" and not locked and lid_open():
		_complete(s)                                             ## already opened by hand: the task doesn't ask for it again (no closing and reopening to get on)
		return
	if not touching:
		_dabbed_now = false
	if locked and String(s["kind"]) != "clean":
		return
	match String(s["kind"]):
		"clean":
			if _clean_enough(s):
				_complete(s)
		"test":
			if not _test_armed:                                  ## the test counts the turns made for it, not the ones before
				_test_armed = true
				_turned = 0.0
			if needle_settled():
				_complete(s)
		"tool", "brush":
			if s["kind"] == "tool" and tool == s["tool"] and _hold > 0.0 and still and _holding in step_targets():
				_count_hold(s, delta)
				return
			if tool != s["tool"] or not touching:
				_hold = 0.0
				return
			var near := ""
			for tn: String in step_targets():
				var tw := target_world(tn)
				if tw.is_empty():
					continue
				var there := tip.distance_to(tw[0]) <= float(tw[1])
				if there:
					near = tn
			if near == "":
				_hold = 0.0
				return
			if near != _holding:                                 ## (moved to another place: that one starts afresh)
				_holding = near
				_hold = 0.0
			if s["kind"] == "brush":
				var meter := String(s.get("meter", "dust"))
				if moving:
					item["repair"][meter] = maxf(0.0, float(item["repair"].get(meter, 1.0)) - delta * 0.45)
				if float(item["repair"].get(meter, 1.0)) <= 0.05:
					item["repair"][meter] = 0.0
					_complete(s)
				return
			if float(s["hold"]) <= 0.0:
				if not _dabbed_now:                              ## (once the tip is there: it may take a frame or two to come down)
					_dabbed_now = true
					_place_done(s, near)
				return
			_count_hold(s, delta)

## Another moment of the tool held on `_holding`.
func _count_hold(s: Dictionary, delta: float) -> void:
	_hold += delta
	if _hold >= float(s["hold"]):
		_hold = 0.0
		if s["id"] == "open":
			set_back(true)
		_place_done(s, _holding)

## The tool has done its work at `tn`: a several-place step is done once every place is.
func _place_done(s: Dictionary, tn: String) -> void:
	if not MULTI.has(s["target"]):
		_complete(s)
		return
	_dabbed[tn] = true
	if kind == "toy_car":
		Sound.play("tool_screw" if s["tool"] == "screwdriver" else "tool_oil", -8.0)
	if step_targets().is_empty():
		_complete(s)
		if not done(item, s["id"]):                          ## (no money for it: do the last place again)
			_dabbed.erase(tn)

func _clean_enough(s: Dictionary) -> bool:
	var below := float(s["below"])
	if s.has("meshes"):
		var d: Dirt = Dirt.of(root, item, "dirt") if root.has_meta("dirt") else null
		return d != null and d.region_grime(s["meshes"]) <= below
	for layer: String in Condition.layers(item):
		if Condition.amount(item, layer) > below:
			return false
	return true

var wallet: Callable                       ## the game's purse: wallet.call(cost, what) pays for a step's materials (false: it can't)

## The card's button for the next step: [label, enabled] or [] if the step has none.
func button() -> Array:
	var s := next_step(item)
	if locked or s.get("kind", "") != "button":
		return []
	return [s["button"], true]

## The card's button was pressed.
func press() -> void:
	var s := next_step(item)
	if s.get("kind", "") != "button":
		return
	if kind == "toy_car":
		_press_car(s)
		return
	if kind == "lantern":
		_press_lantern(s)
		return
	if kind == "candlestick_phone":
		_press_phone(s)
		return
	if kind == "camera":
		_press_camera(s)
		return
	if kind == "snow_globe":
		_press_globe(s)
		return
	if kind == "jug":
		Sound.play("mech_pop", -8.0, 0.8)
		_complete(s)
		return
	match String(s["id"]):
		"lid":
			if kind == "compass":
				if work_lid():
					_complete(s)
			else:
				if not lid_open():
					work_lid()
				_complete(s)
		"wind":
			if wind_watch():
				_complete(s)
		"close":
			set_back(false)
			_complete(s)
		"play":
			var lv := root.get_node_or_null("Living") as Living
			if lv != null and lv.wind():
				_complete(s)

func _complete(s: Dictionary) -> void:
	var rep: Dictionary = item["repair"]
	if s["id"] in rep["done"]:
		return
	if int(s.get("cost", 0)) > 0 and wallet.is_valid() and not wallet.call(int(s["cost"]), String(s.get("uses", "materials"))):
		_hold = 0.0                                          ## no money for the materials: not done
		return
	(rep["done"] as Array).append(s["id"])
	_hold = 0.0
	_dabbed.clear()
	if s["id"] == "listen" and spring_broken(item) and not "spring" in item["found"]:
		item["found"].append("spring")                       ## hearing it is finding it
	if s["id"] == "light_check" and bellows_holed(item) and not "bellows" in item["found"]:
		item["found"].append("bellows")                      ## ...and so is seeing light through them
	if s["id"] == "check" and leaking(item) and not "water" in item["found"]:
		item["found"].append("water")
	if s["id"] == "new_spring" or s["id"] == "brush":
		rep["dust"] = 0.0
	if s["id"] == "dial":
		_turned = 0.0
		_prev_q = root.global_transform.basis.get_rotation_quaternion()
	if next_step(item).is_empty():
		rep["fixed"] = true
	step_done.emit(s["id"], s["text"])

## Done for this sitting: the watch's back shuts, a half-held step lets go. `keep_open`: set aside for a caller, so everything stays
## just as it is (open covers stay open, places already done stay done).
func leave_bench(keep_open: bool = false) -> void:
	_hold = 0.0
	on_bench = false
	if keep_open:
		_test_armed = false
		return
	if kind == "pocket_watch" and done(item, "open") and not done(item, "close"):
		_back_want = 0.0                                     ## (it shuts on the shelf; open it again next time)
		item["repair"]["done"].erase("open")
	if kind == "toy_car" and done(item, "plate") and not done(item, "shut"):
		item["repair"]["done"].erase("tabs")                 ## (shut and fastened for the shelf; open it again next time)
		item["repair"]["done"].erase("plate")
	if kind == "lantern":
		if done(item, "cap") and not done(item, "cap_on"):      ## (not left open on the shelf: the cap goes on, the glass down)
			item["repair"]["done"].erase("cap")
		if done(item, "tilt") and not done(item, "shut"):
			item["repair"]["done"].erase("tilt")
	if kind == "snow_globe" and done(item, "felt") and not done(item, "glue"):   ## (closed up for the shelf; open it again next time)
		item["repair"]["done"].erase("felt")
		if not done(item, "plug") and not done(item, "refit"):
			item["repair"]["done"].erase("stopper")
	if kind == "jug" and done(item, "uncork") and not done(item, "cork"):      ## (not left open on the shelf)
		item["repair"]["done"].erase("uncork")
	if kind == "candlestick_phone":
		_listen = 0.0
		if done(item, "mouth_off") and not done(item, "mouth_on"):
			item["repair"]["done"].erase("mouth_off")
		if done(item, "test") and not done(item, "hang"):       ## (hung up for the shelf; try it again next time)
			item["repair"]["done"].erase("test")
	_dabbed.clear()
	_test_armed = false
