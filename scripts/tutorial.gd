extends Control
class_name Tutorial
## Teaching by doing. One step at a time: a short note, something pointing at the thing it means (a button picked out of a dimmed
## screen, or a brass marker over something in the shop, or an arrow at the screen's edge toward it), the mouse button or key to use,
## and nothing moves on until that has been done. A step's "allow" list is what may be done while it shows (main.gd and the interface
## ask `allows()` before acting, on every route: a button, a key, a click in the shop, a touch); everything else is refused.
## The steps themselves are data (the shop tour and Old Amos below, the workbench tools in tool_lesson()).

signal finished(tag: String, skipped: bool)

const ART := "res://assets/ui/tutorial/%s.png"
const FADE := 0.22                       ## seconds for a step to come and go
const DONE_SHOW := 0.18                  ## a step to read (a button, an explanation) goes this soon after it is done
const DONE_HOLD := 1.0                   ## a step the player did something for stays up this long after, so they see it landed, then it fades
const NOTE_W := 330.0
const NARROW_W := 224.0
## Never held back: looking round, turning the piece in hand, the pause menu and its settings, and the register and lamp, which are for fun.
const ALWAYS := ["look", "turn", "pause", "setting", "play"]

var game: Node3D
var steps: Array = []                    ## {"id", "text", "done": Callable, ...} (see _enter)
var at := -1
var tag := ""                            ## which sequence is running ("tour", or a tool's name)
var _ui_alpha := 0.0
var _dim_alpha := 0.0                    ## the spotlight on a target, eased in and out on its own (a press or a camera move never snaps it)
var _kept := Rect2()                     ## the last target seen, held through a blink of the target going missing
var _gap := 0.0
var _done_for := -1.0                    ## >= 0: the step is done, its tick showing
var _shade: ColorRect
var _frame: NinePatchRect
var _arrow: TextureRect
var _marker: TextureRect
var _note: PanelContainer
var _text: Label
var _icons: HBoxContainer
var _next: Button
var _skip: Button
var _confirm: PanelContainer
var _t := 0.0
var _shown_for := 0.0                    ## seconds this step's note has been on screen
var _wide := 0.0                         ## > 0: the note squeezed to this width to stay off the piece

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	theme = UiStyle.menu_theme()                             ## the shop's pixel font
	_shade = ColorRect.new()
	_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh := Shader.new()
	sh.code = """shader_type canvas_item;
uniform vec4 hole = vec4(0.0);
uniform vec2 area = vec2(1280.0, 720.0);
uniform float strength = 0.0;
void fragment() {
	vec2 p = UV * area;
	vec2 d = max(hole.xy - p, p - (hole.xy + hole.zw));
	float outside = step(0.0, max(d.x, d.y));
	COLOR = vec4(0.04, 0.025, 0.015, 0.58 * outside * strength);
}"""
	var m := ShaderMaterial.new()
	m.shader = sh
	_shade.material = m
	add_child(_shade)
	_frame = NinePatchRect.new()
	_frame.texture = _tex("frame")
	_frame.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	for side: String in ["left", "right", "top", "bottom"]:
		_frame.set("patch_margin_" + side, 10)
	_frame.draw_center = false
	_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_frame)
	_arrow = _picture("arrow_down", 3.0)
	_marker = _picture("arrow_down", 3.0)
	_note = PanelContainer.new()
	_note.add_theme_stylebox_override("panel", UiStyle.parchment_box(18.0))
	_note.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_note)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	_note.add_child(v)
	_text = UiStyle.text_label("", 13, UiStyle.INK)
	v.add_child(_text)
	_icons = HBoxContainer.new()
	_icons.alignment = BoxContainer.ALIGNMENT_CENTER
	_icons.add_theme_constant_override("separation", 10)
	v.add_child(_icons)
	_next = Button.new()
	_next.text = "Continue"
	_next.focus_mode = Control.FOCUS_NONE
	_next.custom_minimum_size = Vector2(0, 32)
	UiStyle.style_button(_next, "go", 13)
	_next.pressed.connect(func() -> void: complete())
	v.add_child(_next)
	_skip = Button.new()
	_skip.text = "Skip tutorial"
	_skip.focus_mode = Control.FOCUS_NONE
	_skip.size_flags_horizontal = Control.SIZE_SHRINK_END
	UiStyle.style_button(_skip, "paper", 13)
	_skip.pressed.connect(func() -> void: ask_skip())
	v.add_child(_skip)                                       ## (in the note: it never has to be dodged, and it never moves)
	visible = false

func _tex(n: String) -> Texture2D:
	return load(ART % n) as Texture2D

## A pixel picture at a whole multiple of its size.
func _picture(n: String, times: float) -> TextureRect:
	var r := TextureRect.new()
	r.texture = _tex(n)
	r.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.size = r.texture.get_size() * times
	r.custom_minimum_size = Vector2.ZERO
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.visible = false
	add_child(r)
	return r

# ---- running -------------------------------------------------------------------------------------------------------------------------

func active() -> bool:
	return at >= 0 and at < steps.size()

func step_id() -> String:
	return String(steps[at]["id"]) if active() else ""

func start(sequence: Array, name_: String) -> void:
	steps = sequence
	tag = name_
	at = -1
	visible = true
	_ui_alpha = 0.0
	game.ui.hide_tip()                                      ## one instruction at a time
	_advance()

## True if `action` may be done now. While a sequence shows a step, only what that step lists ("allow"; "*" for anything) and ALWAYS;
## a tool's short lesson holds nothing back. Once the tutorial is over (or skipped) nothing is ever refused.
func allows(action: String) -> bool:
	if not active() or action in ALWAYS:
		return true
	var s: Dictionary = steps[at]
	if s.has("allow"):
		var list: Array = s["allow"]
		return "*" in list or action in list
	return tag != "tour" and tag != "bench"

## True while the day's callers must wait for the tour.
func holds_callers() -> bool:
	return active() and bool(steps[at].get("hold", false))

## True while a caller on the step must not give up (their own lesson is going on).
func holds_door() -> bool:
	return active() and tag == "tour"

## The current step is done: its note fades away and the next one comes in.
func complete() -> void:
	if not active() or _done_for >= 0.0:
		return
	if confirming():
		return
	_done_for = 0.0

func _advance() -> void:
	_done_for = -1.0
	if at >= 0 and at < steps.size() and steps[at].has("leave"):
		(steps[at]["leave"] as Callable).call()
	at += 1
	_observe()
	while at < steps.size() and _satisfied(steps[at]):       ## already done, early: nothing to ask for
		at += 1
	if at >= steps.size():
		_end(false)
		return
	_enter(steps[at])

func _satisfied(s: Dictionary) -> bool:
	return s.has("done") and (s["done"] as Callable).call()

func _observe() -> void:
	if tag == "tour":
		TutorialSteps.observe(game, game.marks)

## A step's "text" or "icons" may be fixed, or a Callable that says how things stand now.
func _now(v: Variant) -> Variant:
	return (v as Callable).call() if v is Callable else v

var _said := ""
func _say(s: Dictionary) -> void:
	var words := Touch.words(String(_now(s.get("text", ""))))
	var wide := 290.0 if Touch.phone else NOTE_W
	var key := "%s|%d" % [words, wide]
	if key != _said:
		_said = key
		_text.text = ShopUi.wrap_text(words, wide - 44.0, UiStyle.px(13))
		_note.reset_size()
	var icons: Array = _now(s.get("icons", []))
	if Touch.on:                                             ## a finger: no mouse buttons or keys to show
		icons = icons.filter(func(i: String) -> bool: return not (i.begins_with("mouse") or i.begins_with("key:")))
	if icons != _drawn:
		_drawn = icons.duplicate()
		_draw_icons(icons)

var _drawn: Array = ["-"]
func _draw_icons(icons: Array) -> void:
	for c in _icons.get_children():
		_icons.remove_child(c)
		c.queue_free()
	for i: String in icons:
		if i.begins_with("key:"):
			_icons.add_child(_key(i.substr(4)))
		else:
			var r := TextureRect.new()
			r.texture = _tex(i)
			r.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			r.custom_minimum_size = r.texture.get_size() * 2.0
			r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			_icons.add_child(r)
	_icons.visible = _icons.get_child_count() > 0
	_note.reset_size()

## A step: "text"; "done" (Callable, true once the player has done it) or "continue" (a button, for something to read);
## optionally "when" (Callable: the step waits, unseen, until true), "allow", "hold", "skip_if", "enter", "leave",
## "target" (Callable -> Rect2 on screen), "world" (Callable -> Vector3 in the shop), "icons" (["mouse_left", "key:E", ...]).
func _enter(s: Dictionary) -> void:
	_ui_alpha = 0.0
	_dim_alpha = 0.0
	_kept = Rect2()
	_gap = 0.0
	_said = ""
	_drawn = ["-"]
	_wide = 0.0
	_shown_for = 0.0
	_say(s)
	_next.visible = bool(s.get("continue", false))
	_next.text = String(s.get("button", "Continue"))
	_note.reset_size()
	if s.has("enter"):
		(s["enter"] as Callable).call()

func _key(label: String) -> Control:
	return KeyCap.make(label)

func _end(skipped: bool) -> void:
	var was := tag
	steps = []
	at = -1
	tag = ""
	visible = false
	_confirm_away()
	finished.emit(was, skipped)

## Stops the sequence without counting it done (a lesson left half way: it comes again).
func drop() -> void:
	steps = []
	at = -1
	tag = ""
	visible = false
	_confirm_away()

func skip() -> void:
	if active():
		_end(true)

func confirming() -> bool:
	return _confirm != null and is_instance_valid(_confirm)

func _confirm_away() -> void:
	if confirming():
		_confirm.queue_free()
	_confirm = null

func ask_skip() -> void:
	if confirming() or not active():
		return
	_confirm = PanelContainer.new()
	_confirm.add_theme_stylebox_override("panel", UiStyle.parchment_box(24.0, "parch_tall"))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	_confirm.add_child(v)
	var what := "the whole tutorial" if tag == "tour" else "this lesson"
	var l := UiStyle.text_label("Skip %s?" % what, 26, UiStyle.INK)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(l)
	for pair: Array in [["Keep going", "go", func() -> void: _confirm_away()], ["Skip it", "stop", func() -> void: skip()]]:
		var b := Button.new()
		b.name = "Confirm_" + String(pair[0]).replace(" ", "")
		b.text = pair[0]
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(240, 36)
		UiStyle.style_button(b, pair[1], 13)
		b.pressed.connect(pair[2])
		v.add_child(b)
	add_child(_confirm)
	_confirm.reset_size()
	var box := _confirm.get_combined_minimum_size()
	_confirm.position = ((size - box) * 0.5).round()
	if game.restoring or game.state == "inspect":
		_confirm.position = Vector2(18.0, 168.0)             ## beside the piece, not over it

# ---- each frame ------------------------------------------------------------------------------------------------------------------------

func _process(delta: float) -> void:
	if not active():
		return
	_t += delta
	_observe()
	var s: Dictionary = steps[at]
	## pages held up over everything (the post, the day's accounts, the ledger) have the screen to themselves
	var covered: bool = game.ui.reading() or game.ui.cinema
	var waiting: bool = s.has("when") and not (s["when"] as Callable).call()
	var holding: bool = _done_for >= 0.0 and s.has("done")      ## done by the player: the note stays a moment before it fades
	var show: bool = not covered and not waiting and (_done_for < 0.0 or holding) and String(_now(s.get("text", ""))) != ""
	if _done_for >= 0.0:
		_done_for += delta
		if _done_for >= (DONE_HOLD if s.has("done") else DONE_SHOW):
			_advance()
			return
	elif _satisfied(s):                                      ## looked at every frame, shown or not
		complete()
	elif show and s.has("linger"):                           ## an explanation: it has had its time on screen
		_shown_for += delta
		if _shown_for >= float(s["linger"]):
			complete()
	_say(s)
	_ui_alpha = move_toward(_ui_alpha, 1.0 if show else 0.0, delta / FADE)
	modulate.a = 1.0
	var target := Rect2()
	if show and s.has("target"):
		target = (s["target"] as Callable).call()
	if show and target.size.x <= 1.0 and Touch.on and String(s.get("id", "")) in ["monitor", "door"]:
		target = Touch.button_rect("Monitor")                 ## a touch screen: the porch monitor is its Monitor button
	if target.size.x > 1.0 and not game.view_settled():
		target = Rect2()                                      ## (not while the camera is still moving: it would point at where it was)
	var seen := target.size.x > 1.0
	if seen:
		_kept = target
		_gap = 0.0
	else:
		_gap += delta
	var has_target := seen or (show and _kept.size.x > 1.0 and _gap < 0.12)    ## (a button that hides as it is pressed, or a camera still settling: the spotlight lets go slowly, not at once)
	var lit := has_target and bool(s.get("dim", true))
	_dim_alpha = move_toward(_dim_alpha, _ui_alpha if lit else 0.0, delta / 0.25)
	_shade.size = size
	var m := _shade.material as ShaderMaterial
	m.set_shader_parameter("area", size)
	var hole := _kept.grow(8.0)
	m.set_shader_parameter("hole", Vector4(hole.position.x, hole.position.y, hole.size.x, hole.size.y))
	m.set_shader_parameter("strength", _dim_alpha)
	var ring := has_target or _dim_alpha > 0.0
	_frame.visible = ring
	_frame.position = hole.position
	_frame.size = hole.size
	_frame.modulate.a = minf(_ui_alpha, maxf(_dim_alpha, 1.0 if has_target and not lit else 0.0))
	var bob := roundf(3.0 * sin(_t * 5.0))
	_arrow.visible = ring
	if ring:
		# beside the target, on the side with room, pointing at it
		var side := "left" if hole.position.x > 70.0 else ("right" if size.x - hole.end.x > 70.0 else "up")
		if hole.end.x < 200.0:
			side = "up"                                      ## (the two looking tools sit side by side: from below)
		if hole.end.y > size.y - 80.0 and absf(hole.get_center().x - size.x * 0.5) < 320.0:
			side = "above"                                   ## (along the foot, buttons sit side by side)
		var dir: String = {"left": "right", "right": "left", "up": "up", "above": "down"}[side]
		_arrow.texture = _tex("arrow_" + dir)
		_arrow.size = _arrow.texture.get_size() * 3.0
		var c := hole.get_center()
		match side:
			"left":
				_arrow.position = Vector2(hole.position.x - _arrow.size.x - 6.0 + bob, c.y - _arrow.size.y * 0.5)
			"right":
				_arrow.position = Vector2(hole.end.x + 6.0 - bob, c.y - _arrow.size.y * 0.5)
			"above":
				_arrow.position = Vector2(c.x - _arrow.size.x * 0.5, hole.position.y - _arrow.size.y - 6.0 + bob)
			_:
				_arrow.position = Vector2(c.x - _arrow.size.x * 0.5, hole.end.y + (52.0 if hole.end.x < 200.0 else 6.0) + bob)      ## (under the keycap)
		_arrow.modulate.a = _ui_alpha
	_place_marker(s, show and not has_target, bob)
	_note.visible = _ui_alpha > 0.0
	_note.modulate.a = _ui_alpha
	_place_note()
	_next.disabled = _done_for >= 0.0
	_skip.visible = not covered
	if confirming():
		move_child(_confirm, get_child_count() - 1)

## A marker over something in the shop; when that is out of view, an arrow at the screen's edge toward it. Gone once looked straight at.
func _place_marker(s: Dictionary, on: bool, bob: float) -> void:
	_marker.visible = false
	if not on or not s.has("world") or _done_for >= 0.0 or game.ui._supplies != null:      ## (no pointing into the shop over a page)
		return
	var p: Vector3 = (s["world"] as Callable).call()
	if p == Vector3.INF:
		return
	var cam: Camera3D = game.cam
	var local := cam.global_transform.affine_inverse() * p
	var screen := Vector2(size.x * 0.5, size.y * 0.5)
	var inside := false
	if local.z < 0.0:
		screen = cam.unproject_position(p)
		inside = Rect2(Vector2(50, 90), size - Vector2(100, 180)).has_point(screen)
	var dir := "down"
	if not inside:
		var off := Vector2(local.x, -local.y)
		if absf(off.x) >= absf(off.y):
			dir = "right" if off.x > 0.0 else "left"
		else:
			dir = "down" if off.y > 0.0 else "up"
	_marker.texture = _tex("arrow_" + dir)
	_marker.size = _marker.texture.get_size() * 3.0
	var at_ := screen - Vector2(_marker.size.x * 0.5, _marker.size.y + 14.0 - bob)
	if not inside:
		var mid := size * 0.5
		match dir:
			"left":
				at_ = Vector2(28.0 + bob, mid.y)
			"right":
				at_ = Vector2(size.x - _marker.size.x - 28.0 - bob, mid.y)
			"up":
				at_ = Vector2(mid.x, 96.0 + bob)
			_:
				at_ = Vector2(mid.x, size.y - _marker.size.y - 90.0 - bob)
	_marker.position = at_.round()
	_marker.modulate.a = _ui_alpha
	_marker.visible = true

## The note's place: the opening tour (looking round, the monitor, the bench, the catalogue, back to the counter) has it at the top
## in the middle, where nothing else is (except while the catalogue is open). Once a customer is at the door, and for the bench lessons, it moves to the left of the screen
## under the top plaques (and the shop's hours buttons): the room for it is kept clear on that side (the bench's slips start under it,
## the piece is framed to the right of it), and it stays there whatever is being done, never moved by a piece turning, never faded
## because a piece is behind it; only the pointer moves. A phone's is narrower, right of its buttons.
const NOTE_TOP := 100.0
const CENTRE_TOP := 84.0
const CENTRE_STEPS := ["look", "monitor", "to_bench", "catalogue", "back"]      ## (not while the catalogue is open: it fills the middle, so its two steps keep the left)
func _centred() -> bool:
	if not (active() and tag == "tour" and at >= 0 and at < steps.size() and String(steps[at].get("id", "")) in CENTRE_STEPS):
		return false
	if game.ui._supplies != null:
		return false                                             ## the catalogue is up (or opening): the note is already where its layout leaves room
	if _done_for >= 0.0 and at + 1 < steps.size() and not String(steps[at + 1].get("id", "")) in CENTRE_STEPS:
		return false                                             ## done, and what comes next keeps the left: go there now, not when the next one arrives
	return true
## Is there a note to keep clear of (a step with words is showing)?
func note_shown() -> bool:
	return _note != null and _note.visible
func note_rect() -> Rect2:
	if not Touch.phone and _centred():
		var w := NOTE_W
		_note.size = Vector2(w, 0.0)
		var h := maxf(_note.get_combined_minimum_size().y, 40.0)
		return Rect2(Vector2(roundf((size.x - w) * 0.5), CENTRE_TOP), Vector2(w, h))
	return left_rect()

## Where the note sits on the left, under the top plaques. Pages that lay themselves out round the note (the catalogue) use this, not
## note_rect(), so they don't depend on where the note happens to be at the moment they open.
func left_rect() -> Rect2:
	var phone := Touch.phone
	var w := 290.0 if phone else NOTE_W
	var x := 128.0 if phone else 24.0
	_note.size = Vector2(w, 0.0)
	var h := maxf(_note.get_combined_minimum_size().y, 40.0)
	return Rect2(Vector2(x, NOTE_TOP), Vector2(w, h))

func _place_note() -> void:
	var r := note_rect()
	_note.custom_minimum_size.x = r.size.x
	_note.size = r.size
	_note.position = r.position
