extends CanvasLayer
class_name Touch
## Phones and tablets.
##
## The interface size. The game is laid out for a 1280x720 canvas, scaled to the window: on a phone held sideways (about 390 CSS px
## tall) that shrinks every word to half size. On a small screen the interface is drawn larger instead (Window.content_scale_factor),
## so the canvas the HUD lays itself out in is about 480-540 units tall and its text reads at a phone's arm's length. Desktop windows
## of ordinary size are left exactly as they were. Turned upright, a phone is asked to be turned sideways.
##
## Fingers. On a touch screen Godot's own finger-as-mouse is switched off and fingers are read here, so a tap, a long press and a
## second finger can mean different things; every action is then sent on as the mouse event the game already understands:
##   one finger: the left button (a tap is a click, a drag a drag: look round, turn a piece, scrub)
##   a long press (held still): a right click there (work a lid, a key, a part: what the right button does)
##   two fingers moving together: a right-button drag (turning a piece on the bench)
##   two fingers pinching: the mouse wheel (the magnifying glass's power)
## The game's mouse and keyboard code is untouched, and with a mouse nothing here does anything.
##
## The skills: what the keyboard switches on and off (the closer look, the porch monitor, the glass, Expert Insight, the bench's
## close look) are buttons stacked at the left: tap to switch on (the button lights up), tap again to switch off. On a touch screen
## the game's own buttons for these are put away, so there is one place for them.
## The touch bar: the few other things that are only keys (pause, turning a piece over or back, laying the tool down...), under the
## skills (at the bench, a row along the bottom). Both show only what means something now.
## On a touch screen the keyboard's hints are taken off the interface: key caps hidden, "(V)" and the like dropped from labels, and
## the words that say "click" or "right-click" say "tap" and "press and hold" (Touch.words).

const HOLD := 0.5                          ## seconds held still before a press counts as a long one
const SLOP := 14.0                         ## canvas units a finger may wander and still be "still"
const PINCH := 22.0                        ## canvas units of pinch for one notch of the wheel

static var on := false                     ## fingers are read here (a touch screen)
static var phone := false                  ## a small screen: the interface is drawn larger
static var forced := ""                    ## "phone": act as a phone (tests on a desktop: the env var TOUCH_UI=phone)

var game: Node
var _fingers := {}                         ## index -> {"start", "pos", "t"} in canvas units
var _left := false                         ## the left button is held down (sent)
var _left_at := Vector2.ZERO
var _long_done := false                    ## this press already became a right click
var _two := false                          ## two fingers are down
var _right := false                        ## the right button is held down (sent)
var _c0 := Vector2.ZERO                    ## two fingers: where their middle started, and their spread
var _d0 := 0.0
var _turned := false
var bar: BoxContainer
var skills: VBoxContainer
static var me: Touch
var _bar_keys: Array = []                  ## [Button, keycode, hold]
var _upright: Control

## Sets the interface's size for this window (and again whenever it changes).
## The smallest text, in canvas units: 13 (the font's own size), or 18 on a small screen, where 13 comes out a few pixels tall.
## Decided once, before the interface is built (UiStyle.px asks); the smaller side counts, so a phone held upright still gets it.
## Also larger in a small desktop window (under 700 CSS px tall, such as 1024x640), where 13 comes out about 10 px.
static var _small := 0
static func small_px() -> int:
	if _small == 0:
		var css := _css_size()
		_small = 18 if small_screen() or (css.y > 0.0 and css.y < 700.0) else 13
	return _small

## A phone-sized screen: the interface is laid out for it (the conversation along the bottom, the touch buttons' room...). A small
## desktop window is not one: it only gets the larger small text.
static var _phone_screen := -1
static func small_screen() -> bool:
	if _phone_screen < 0:
		var css := _css_size()
		_phone_screen = 1 if OS.get_environment("TOUCH_UI") == "phone" or (handheld() and minf(css.x, css.y) < 640.0 and css.x > 0.0) else 0
	return _phone_screen == 1

static func _css_size() -> Vector2:
	var sc := maxf(DisplayServer.screen_get_scale(), 1.0) if OS.has_feature("web") else 1.0
	return Vector2(DisplayServer.window_get_size()) / sc

## A phone or tablet: a touch screen as its main pointer (the browser's "coarse" pointer). A laptop with a touch screen as well as a
## trackpad or mouse is not one, and keeps the mouse and keyboard interface. (TOUCH_UI=phone forces it, for tests on a desktop.)
static var _hand := -1
static func handheld() -> bool:
	if _hand < 0:
		var h := OS.get_environment("TOUCH_UI") == "phone" or OS.has_feature("mobile")
		if not h and OS.has_feature("web"):
			var r: Variant = JavaScriptBridge.eval("(navigator.maxTouchPoints > 0 && window.matchMedia('(pointer: coarse)').matches) ? 1 : 0", true)
			h = r != null and int(r) == 1
		_hand = 1 if h else 0
	return _hand == 1

## CSS pixels (on a phone, about its own points) per canvas unit: how large a word of a given size really is on the glass.
static func css_per_unit() -> float:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		return 1.0
	var sc := maxf(DisplayServer.screen_get_scale(), 1.0) if OS.has_feature("web") else 1.0
	var css_h := float(DisplayServer.window_get_size().y) / sc
	return css_h / maxf(tree.root.get_visible_rect().size.y, 1.0)

## The size, in canvas units, that comes out about `css` pixels tall on the screen (never under the font's own 13).
static func units_for(css: float) -> int:
	return maxi(13, roundi(css / maxf(css_per_unit(), 0.05)))

static func fit(win: Window) -> void:
	var sc := maxf(DisplayServer.screen_get_scale(), 1.0) if OS.has_feature("web") else 1.0
	var css := Vector2(win.size) / sc
	phone = forced == "phone" or (handheld() and css.y < 640.0 and css.x > 0.0)      ## (a small desktop window is not a phone)
	var f := 1.0
	if phone:
		var target := clampf(maxf(css.y * 1.25, 1040.0 * css.y / maxf(css.x, 1.0)), 480.0, 720.0)    ## the canvas's height: 390 CSS px
		## tall -> 487 units, drawn at 0.8 a unit; and never under 1040 units wide (the top plaques and the day's pages need that)
		f = 720.0 / target
	win.content_scale_factor = f

func _ready() -> void:
	layer = 20
	me = self
	forced = OS.get_environment("TOUCH_UI")
	on = handheld()                                          ## a phone or tablet: not a laptop that merely has a touch screen
	if on:
		Input.emulate_mouse_from_touch = false             ## (fingers are read here instead)
	var win := get_tree().root
	fit(win)
	win.size_changed.connect(func() -> void:
		fit(win)
		_check_upright())
	_build_bar()
	_build_upright()
	_check_upright()

# ---- fingers -----------------------------------------------------------------------------------------------------------------------

func _input(event: InputEvent) -> void:
	if not (event is InputEventScreenTouch or event is InputEventScreenDrag):
		return
	get_viewport().set_input_as_handled()
	if event is InputEventScreenTouch:
		var t := event as InputEventScreenTouch
		if t.pressed:
			_fingers[t.index] = {"start": t.position, "pos": t.position, "t": 0.0}
			if _fingers.size() == 1:
				_long_done = false
				_left_at = t.position
				_send_button(MOUSE_BUTTON_LEFT, true, t.position)
				_left = true
			elif _fingers.size() == 2:
				_cancel_left()
				_two = true
				_turned = false
				_c0 = _middle()
				_d0 = _spread()
		else:
			var was: Dictionary = _fingers.get(t.index, {})
			_fingers.erase(t.index)
			if _two:
				if _fingers.is_empty():
					if _right:
						_send_button(MOUSE_BUTTON_RIGHT, false, _c0)
						_right = false
					_two = false
				return
			if _left:
				_send_button(MOUSE_BUTTON_LEFT, false, t.position if not was.is_empty() else _left_at)
				_left = false
	else:
		var d := event as InputEventScreenDrag
		if not _fingers.has(d.index):
			return
		var f: Dictionary = _fingers[d.index]
		f["pos"] = d.position
		if _two:
			_two_fingers()
		elif _left:
			_send_motion(d.position, d.relative, MOUSE_BUTTON_MASK_LEFT)

func _process(delta: float) -> void:
	# a long press: one finger, held still, not on the touch bar -> the right button's click there
	if _fingers.size() == 1 and _left and not _long_done:
		var f: Dictionary = _fingers.values()[0]
		f["t"] = float(f["t"]) + delta
		if float(f["t"]) >= HOLD and (f["pos"] as Vector2).distance_to(f["start"]) < SLOP and not _on_bar(f["pos"]):
			_long_done = true
			_cancel_left()
			_send_button(MOUSE_BUTTON_RIGHT, true, f["pos"])
			_send_button(MOUSE_BUTTON_RIGHT, false, f["pos"])
			Input.vibrate_handheld(15)
	_update_bar()
	if on:
		_unkey_t -= delta
		if _unkey_t <= 0.0:
			_unkey_t = 0.4
			_unkey(get_tree().root)

## Takes the keyboard's hints off the interface (on a touch screen): key caps hidden, " (V)" and its like dropped from the end of a
## button's or a label's text.
var _unkey_t := 0.0
## The mouse's words, said for a finger (the tutorial, the bench's guide, the hints while looking a piece over). Longest first.
const PHONE_WORDS := [
	["Hold the left mouse button and drag to look around.", "Drag a finger across the screen to look around."],
	["Hold and drag to turn the piece.", "Drag a finger across the piece to turn it."],
	["Hold the left button on the piece and rub", "Hold a finger on the piece and rub"],
	["hold the left button on the piece and rub", "hold a finger on the piece and rub"],
	["Hold the left mouse button and gently brush away the dirt.", "Hold a finger on the piece and gently brush away the dirt."],
	["Hold the right mouse button on the piece and drag to turn it", "Drag two fingers across the piece to turn it"],
	["Hold the right button and drag to turn it.", "Drag two fingers to turn it."],
	["V shows where the dirt is; H turns that side to you.", "Find the dirt shows where it is; Where? turns that side to you."],
	["hold the left button on it and rub", "hold a finger on it and rub"],
	["Right-click a moving part to operate it.", "Press and hold a moving part to operate it."],
	["Press V to concentrate.", "Tap Insight to concentrate."],
	["When you see Look closer, use your magnifying glass.", "When you see Look closer, tap Glass."],
	["Use your magnifying glass to examine", "Tap Glass to examine"],
	[": right-click it, or press", ": press and hold it, or tap"],
	["Right-click the key or E: wind", "Hold the key: wind"],
	["Right-click the key: wind", "Hold the key: wind"],
	["Right-click or E: open and shut", "Hold: open and shut"],
	["Right-click the ", "Press and hold the "],
	["Left-drag: turn", "Drag: turn"],
	["Click: examine", "Tap: examine"],
	[" with the left button.", "."],
	["click each glowing mark", "tap each glowing mark"],
	["click the glowing mark", "tap the glowing mark"],
	["Click it", "Tap it"],
	[": press \"", ": tap \""],
]
static func words(t: String) -> String:
	if not on:
		return t
	for p: Array in PHONE_WORDS:
		if t.contains(p[0]):
			t = t.replace(p[0], p[1])
	return keyless(t)

static var _hint_re: RegEx
## A line without its keyboard hints (" (C)", " (Esc)"...) on a touch screen; as it is otherwise.
static func keyless(t: String) -> String:
	if not on or not t.contains(" ("):
		return t
	if _hint_re == null:
		_hint_re = RegEx.create_from_string(" [(](?:[VILZEQCHFRMAD0-9]|Esc|Space|Tab)[)]")
	return _hint_re.sub(t, "", true)

func _unkey(n: Node) -> void:
	for c in n.get_children():
		if c is KeyCap:
			(c as CanvasItem).visible = false
			continue
		if c is Button or c is Label:
			var t: String = c.text
			if t == "SPACE  >":                                 ## the speech box's "more to come": a tap, not a key
				c.text = "TAP  >"
			elif t.contains(" ("):
				var k := keyless(t)
				if k != t:
					c.text = k
		if c.get_child_count() > 0 and c != bar:
			_unkey(c)

func _two_fingers() -> void:
	var c := _middle()
	var spread := _spread()
	if absf(spread - _d0) >= PINCH:                         ## pinching: the wheel, a notch at a time
		var up := spread > _d0
		_send_button(MOUSE_BUTTON_WHEEL_UP if up else MOUSE_BUTTON_WHEEL_DOWN, true, c)
		_send_button(MOUSE_BUTTON_WHEEL_UP if up else MOUSE_BUTTON_WHEEL_DOWN, false, c)
		_d0 = spread
		return
	if not _right and c.distance_to(_c0) >= SLOP:           ## moving together: a right-button drag from where they started
		_send_button(MOUSE_BUTTON_RIGHT, true, _c0)
		_right = true
	if _right:
		_send_motion(c, c - _c0, MOUSE_BUTTON_MASK_RIGHT)
		_c0 = c

func _middle() -> Vector2:
	var s := Vector2.ZERO
	for f: Dictionary in _fingers.values():
		s += f["pos"]
	return s / maxf(1.0, float(_fingers.size()))

func _spread() -> float:
	var ps: Array = _fingers.values().map(func(f: Dictionary) -> Vector2: return f["pos"])
	return (ps[0] as Vector2).distance_to(ps[1]) if ps.size() >= 2 else 0.0

## Lets go of the left button so that it does nothing: it is moved far off (so it isn't a click where it went down), then let go.
func _cancel_left() -> void:
	if not _left:
		return
	var away := _left_at + Vector2(100000, 100000)
	_send_motion(away, Vector2.ZERO, MOUSE_BUTTON_MASK_LEFT)
	_send_button(MOUSE_BUTTON_LEFT, false, away)
	_left = false

## The window's coordinates for a point on the canvas (events sent on are in window pixels, as a real mouse's are).
func _win(p: Vector2) -> Vector2:
	return get_viewport().get_final_transform() * p

func _send_button(button: MouseButton, down: bool, at: Vector2) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = button
	e.pressed = down
	e.position = _win(at)
	e.global_position = e.position
	var mask := 0
	if _left and button != MOUSE_BUTTON_LEFT:
		mask |= MOUSE_BUTTON_MASK_LEFT
	if down and button == MOUSE_BUTTON_LEFT:
		mask |= MOUSE_BUTTON_MASK_LEFT
	if down and button == MOUSE_BUTTON_RIGHT:
		mask |= MOUSE_BUTTON_MASK_RIGHT
	e.button_mask = mask
	Input.parse_input_event(e)

func _send_motion(at: Vector2, rel: Vector2, mask: int) -> void:
	var e := InputEventMouseMotion.new()
	e.position = _win(at)
	e.global_position = e.position
	e.relative = get_viewport().get_final_transform().basis_xform(rel)
	e.button_mask = mask
	Input.parse_input_event(e)

# ---- the touch bar -----------------------------------------------------------------------------------------------------------------

## Every button the bar may show: [label, key, held (pressed while the finger is down, like Z's closer look)].
const KEYS := {
	"pause": ["Menu", KEY_ESCAPE, false],
	"open": ["Open / wind", KEY_E, false],
	"flip": ["Turn over", KEY_F, false],
	"reset": ["Reset", KEY_R, false],
	"where": ["Where?", KEY_H, false],
	"down": ["Put down", KEY_0, false],
}

func _build_bar() -> void:
	var holder := Control.new()
	holder.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.theme = UiStyle.menu_theme()
	add_child(holder)
	bar = BoxContainer.new()
	bar.vertical = true                              ## down the left edge, from just under the middle
	bar.add_theme_constant_override("separation", 5)
	bar.anchor_left = 0.0
	bar.anchor_right = 0.0
	bar.anchor_top = 0.42
	bar.anchor_bottom = 0.42
	bar.offset_left = 8
	bar.offset_right = 8
	holder.add_child(bar)
	for id: String in KEYS:
		var k: Array = KEYS[id]
		var b := Button.new()
		b.text = String(k[0])
		b.name = id
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(112, 38)
		UiStyle.style_button(b, "dark", 13)
		var code: Key = k[1]
		if k[2]:
			b.button_down.connect(func() -> void: _key(code, true))
			b.button_up.connect(func() -> void: _key(code, false))
		else:
			b.pressed.connect(func() -> void:
				_key(code, true)
				_key(code, false))
		b.visible = false
		bar.add_child(b)
	_build_skills(holder)

func _key(code: Key, down: bool) -> void:
	var e := InputEventKey.new()
	e.keycode = code
	e.physical_keycode = code
	e.pressed = down
	Input.parse_input_event(e)

func _on_bar(p: Vector2) -> bool:
	for b in bar.get_children() + skills.get_children():
		if (b as Control).visible and (b as Control).get_global_rect().has_point(p):
			return true
	return false

# ---- the skills: tap on, tap off ---------------------------------------------------------------------------------------------------

const SKILLS := ["closer", "monitor", "glass", "insight", "seek"]
const SKILL_WORDS := {"closer": "Look closer", "monitor": "Monitor", "glass": "Glass", "insight": "Insight", "seek": "Find the dirt"}
var _z_down := false                       ## the closer look is on (Z held down for it)
var _lit := {}

func _build_skills(holder: Control) -> void:
	skills = VBoxContainer.new()
	skills.add_theme_constant_override("separation", 5)
	skills.position = Vector2(8, 200)
	holder.add_child(skills)
	for id: String in SKILLS:
		var b := Button.new()
		b.text = String(SKILL_WORDS[id])
		b.name = id
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(112, 38)
		UiStyle.style_button(b, "dark", 13)
		b.pressed.connect(_skill.bind(id))
		b.visible = false
		skills.add_child(b)

func _skill(id: String) -> void:
	match id:
		"closer":
			_z_down = not _z_down
			_key(KEY_Z, _z_down)
		"monitor":
			if game.at_monitor:
				game.look_at_counter()
			else:
				game.look_at_porch()
		"glass":
			game.toggle_lens()
		"insight":
			game.set_eye(not game.eye_on)
		"seek":
			game.set_seek(not game.seeking)

func skill_on(id: String) -> bool:
	match id:
		"closer":
			return _z_down
		"monitor":
			return game.at_monitor
		"glass":
			return game.lens_up
		"insight":
			return game.eye_on
		"seek":
			return game.seeking
	return false

## Which skills mean something now.
func wanted_skills() -> Array:
	if game == null or not on or wanted().is_empty():
		return []
	var s: String = game.state
	if game.restoring:
		return ["seek"]
	if s == "inspect":
		return ["glass", "insight"]
	if s in game.VIEW_STATES and s != "talk" and not game.at_bench and String(game.browsing) == "":
		return ["closer", "monitor"]
	return []

## Where a button of the touch screen's own is (for the tutorial's arrow), by its words; nothing off a touch screen.
static func button_rect(words: String) -> Rect2:
	if me == null or not on:
		return Rect2()
	for b: Button in me.skills.get_children() + me.bar.get_children():
		if b.visible and (b.text.begins_with(words) or String(b.name) == words.to_lower()):
			return b.get_global_rect()
	return Rect2()

## Which of the bar's buttons mean something now.
func wanted() -> Array:
	if game == null or not on:
		return []
	var s: String = game.state
	if s == "menu" or game.menus.open != "" or game.ui.cinema or (game.ui._summary != null and is_instance_valid(game.ui._summary)) 			or game.ui._supplies != null or game.ui._ledger != null:      ## (nor over the catalogue or the ledger)      ## (nor over a day's page)
		return []
	var out := ["pause"]
	if s == "haggle":
		return []                                             ## (the offer has the screen and its own buttons; Menu comes back after)
	if game.restoring:
		out.append_array(["flip", "reset", "where", "down"])
	elif s == "haggle":
		pass                                                  ## (the offer has the screen: "Look again" turns the piece)
	elif s == "inspect":
		out.append_array(["flip", "reset"])
		var lv: Node = game._living()
		if lv != null:
			out.append("open")
	return out

var _shown: Array = []
func _update_bar() -> void:
	var area := (bar.get_parent() as Control).size
	var row: bool = game != null and (game.restoring or game.state == "inspect")      ## at the bench and looking a piece over: a row
	## along the bottom (the bench's slips hold the left side; a piece in hand has Glass and Insight there, and the tutorial's note)
	if bar.vertical == row:
		bar.vertical = not row
		bar.reset_size()
	var sk := wanted_skills()
	if _z_down and not "closer" in sk:                    ## nowhere to look closer now: the closer look is let go
		_z_down = false
		_key(KEY_Z, false)
	for b: Button in skills.get_children():
		b.visible = String(b.name) in sk
		var lit := b.visible and skill_on(String(b.name))
		if _lit.get(b.name, false) != lit:
			_lit[b.name] = lit
			UiStyle.style_button(b, "go" if lit else "dark", 13)
	var want := wanted()
	if want != _shown:
		_shown = want
		for b in bar.get_children():
			(b as Control).visible = String(b.name) in want
	skills.reset_size()
	bar.reset_size()
	var sk_h := skills.get_combined_minimum_size().y + 5.0 if not sk.is_empty() else 0.0
	var top := area.y * 0.42                                 ## the skills, then the bar under them
	if row and game.ui.bench_progress >= 0.0:              ## at the bench: under its Clean and Repair slips
		top = game.ui._slip_top() + (56.0 if game.ui.repair_progress < 0.0 else 106.0) + 6.0
	elif not row:                                            ## a long column starts higher: clear of the hint strip along the bottom
		var floor_y := area.y - 44.0                           ## ...and of the speech box in the bottom-left corner, while it shows
		var sp: Control = game.ui._speech if game != null else null
		if sp != null and sp.visible and sp.modulate.a > 0.05:
			floor_y = minf(floor_y, sp.get_global_rect().position.y - (40.0 if String(game.ui._tag_text) != "" else 8.0))      ## (and the tag over it)
		var ceil_y := 60.0                                    ## ...and under the tutorial's "Skip tutorial", while it shows
		if game != null and game.tutor != null and game.tutor._skip != null and game.tutor._skip.is_visible_in_tree():
			ceil_y = game.tutor._skip.get_global_rect().end.y + 6.0
		top = maxf(ceil_y, minf(top, floor_y - sk_h - bar.get_combined_minimum_size().y))
	if absf(skills.position.y - top) > 0.5:
		skills.position.y = top
	var bar_top := area.y - bar.get_combined_minimum_size().y - 8.0 if row else top + sk_h
	if absf(bar.position.y - bar_top) > 0.5:
		bar.position.y = bar_top

# ---- held upright ------------------------------------------------------------------------------------------------------------------

func _build_upright() -> void:
	_upright = ColorRect.new()
	(_upright as ColorRect).color = Color(0.08, 0.06, 0.09, 0.96)
	_upright.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_upright.mouse_filter = Control.MOUSE_FILTER_STOP
	_upright.visible = false
	add_child(_upright)
	var l := Label.new()
	l.text = "Turn your phone sideways to play."
	l.add_theme_font_override("font", UiStyle.ui_font())
	l.add_theme_font_size_override("font_size", 26)
	l.add_theme_color_override("font_color", UiStyle.CREAM)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_upright.add_child(l)

func _check_upright() -> void:
	if _upright == null:
		return
	var s := get_tree().root.size
	_upright.visible = on and s.y > s.x
