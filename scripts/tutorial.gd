extends Control
class_name Tutorial
## Teaching by doing. One step at a time: a short note, something pointing at the thing it means (a button picked out of a dimmed
## screen, or a brass marker over something in the shop, or an arrow at the screen's edge toward it), the mouse button or key to use,
## and nothing moves on until that has been done. While a step restricts what may be done, main.gd asks `allows()` before acting.
## The steps themselves are data (the shop tour and Old Amos below, the workbench tools in tool_lesson()).

signal finished(tag: String, skipped: bool)

const ART := "res://assets/ui/tutorial/%s.png"
const FADE := 0.22                       ## seconds for a step to come and go
const DONE_SHOW := 0.55                  ## the tick stays this long after a step is done
const NOTE_W := 330.0
const NARROW_W := 224.0
const RESTRICTABLE := ["admit", "refuse", "bench", "counter", "catalogue", "order", "inspect", "offer", "decline", "ask", "lens", "eye",
	"hours", "ledger", "putdown", "confront"]

var game: Node3D
var steps: Array = []                    ## {"id", "text", "done": Callable, ...} (see _enter)
var at := -1
var tag := ""                            ## which sequence is running ("tour", or a tool's name)
var _ui_alpha := 0.0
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
var _tick: TextureRect
var _t := 0.0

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
	UiStyle.style_button(_skip, "paper", 13)
	_skip.offset_left = 24.0                                 ## under the day's plaques, clear of questions and tools
	_skip.offset_top = 124.0
	_skip.offset_bottom = 156.0
	_skip.pressed.connect(func() -> void: ask_skip())
	add_child(_skip)
	_tick = _picture("check", 4.0)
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

## True if `action` may be done now (anything may, unless the step restricts it).
func allows(action: String) -> bool:
	if not active() or not steps[at].has("allow") or not action in RESTRICTABLE:
		return true
	return action in (steps[at]["allow"] as Array)

## True while the day's callers must wait for the tour.
func holds_callers() -> bool:
	return active() and bool(steps[at].get("hold", false))

## True while a caller on the step must not give up (their own lesson is going on).
func holds_door() -> bool:
	return active() and tag == "tour"

## Marks the current step done: its tick shows, then the next comes in.
func complete() -> void:
	if not active() or _done_for >= 0.0:
		return
	if confirming():
		return
	_done_for = 0.0
	Sound.play("found", -10.0)

func _advance() -> void:
	_done_for = -1.0
	if at >= 0 and at < steps.size() and steps[at].has("leave"):
		(steps[at]["leave"] as Callable).call()
	at += 1
	while at < steps.size() and steps[at].has("skip_if") and (steps[at]["skip_if"] as Callable).call():
		at += 1
	if at >= steps.size():
		_end(false)
		return
	_enter(steps[at])

## A step: "text"; "done" (Callable, true once the player has done it) or "continue" (a button, for something to read);
## optionally "when" (Callable: the step waits, unseen, until true), "allow", "hold", "skip_if", "enter", "leave",
## "target" (Callable -> Rect2 on screen), "world" (Callable -> Vector3 in the shop), "icons" (["mouse_left", "key:E", ...]).
func _enter(s: Dictionary) -> void:
	_ui_alpha = 0.0
	var wide := NARROW_W if bool(s.get("narrow", false)) else NOTE_W      ## (narrow: to sit beside the catalogue's page)
	_text.text = ShopUi.wrap_text(String(s.get("text", "")), wide - 44.0, UiStyle.px(13))
	_next.visible = bool(s.get("continue", false))
	_next.text = String(s.get("button", "Continue"))
	for c in _icons.get_children():
		_icons.remove_child(c)
		c.queue_free()
	for i: String in s.get("icons", []):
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
	if s.has("enter"):
		(s["enter"] as Callable).call()

func _key(label: String) -> Control:
	var cap := PanelContainer.new()
	var box := StyleBoxTexture.new()
	box.texture = _tex("keycap")
	box.set_texture_margin_all(5)
	box.content_margin_left = 12
	box.content_margin_right = 12
	box.content_margin_top = 6
	box.content_margin_bottom = 10
	cap.add_theme_stylebox_override("panel", box)
	cap.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	cap.custom_minimum_size = Vector2(40, 40)
	var l := UiStyle.text_label(label, 13, UiStyle.INK)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cap.add_child(l)
	return cap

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
	_confirm.position = ((size - _confirm.get_combined_minimum_size()) * 0.5).round()

# ---- each frame ------------------------------------------------------------------------------------------------------------------------

func _process(delta: float) -> void:
	if not active():
		return
	_t += delta
	var s: Dictionary = steps[at]
	## pages held up over everything (the post, the day's accounts, the ledger) have the screen to themselves
	var covered: bool = game.ui.reading() or game.ui.cinema
	var waiting: bool = s.has("when") and not (s["when"] as Callable).call()
	var show: bool = not covered and not waiting and String(s.get("text", "")) != ""
	if _done_for >= 0.0:
		_done_for += delta
		if _done_for >= DONE_SHOW:
			_advance()
			return
	elif not waiting and s.has("done") and (s["done"] as Callable).call():
		complete()
	_ui_alpha = move_toward(_ui_alpha, 1.0 if show else 0.0, delta / FADE)
	modulate.a = 1.0
	var target := Rect2()
	if show and s.has("target"):
		target = (s["target"] as Callable).call()
	var has_target := target.size.x > 1.0
	_shade.size = size
	var m := _shade.material as ShaderMaterial
	m.set_shader_parameter("area", size)
	var hole := target.grow(8.0)
	m.set_shader_parameter("hole", Vector4(hole.position.x, hole.position.y, hole.size.x, hole.size.y))
	m.set_shader_parameter("strength", _ui_alpha if has_target and bool(s.get("dim", true)) else 0.0)
	_frame.visible = has_target
	_frame.position = hole.position
	_frame.size = hole.size
	_frame.modulate.a = _ui_alpha
	var bob := roundf(3.0 * sin(_t * 5.0))
	_arrow.visible = has_target
	if has_target:
		# beside the target, on the side with room, pointing at it
		var side := "left" if hole.position.x > 70.0 else ("right" if size.x - hole.end.x > 70.0 else "up")
		var dir: String = {"left": "right", "right": "left", "up": "up"}[side]
		_arrow.texture = _tex("arrow_" + dir)
		_arrow.size = _arrow.texture.get_size() * 3.0
		var c := hole.get_center()
		match side:
			"left":
				_arrow.position = Vector2(hole.position.x - _arrow.size.x - 6.0 + bob, c.y - _arrow.size.y * 0.5)
			"right":
				_arrow.position = Vector2(hole.end.x + 6.0 - bob, c.y - _arrow.size.y * 0.5)
			_:
				_arrow.position = Vector2(c.x - _arrow.size.x * 0.5, hole.end.y + 6.0 + bob)
		_arrow.modulate.a = _ui_alpha
	_place_marker(s, show and not has_target, bob)
	_place_note(target)
	_note.visible = _ui_alpha > 0.0
	_note.modulate.a = _ui_alpha
	_next.disabled = _done_for >= 0.0
	_skip.visible = not covered
	_tick.visible = _done_for >= 0.0
	if _tick.visible:
		var grow := clampf(_done_for / 0.15, 0.4, 1.0)
		_tick.size = _tick.texture.get_size() * 4.0 * grow
		_tick.position = _note.position + Vector2(_note.size.x - _tick.size.x * 0.6, -_tick.size.y * 0.5)
	move_child(_tick, get_child_count() - 1)
	if confirming():
		move_child(_confirm, get_child_count() - 1)

## A marker over something in the shop; when that is out of view, an arrow at the screen's edge toward it. Gone once looked straight at.
func _place_marker(s: Dictionary, on: bool, bob: float) -> void:
	_marker.visible = false
	if not on or not s.has("world") or _done_for >= 0.0:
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

## The note goes to the first place that covers neither the thing it speaks of, nor the piece in hand, nor what you'd press.
func _place_note(target: Rect2) -> void:
	_note.size = _note.get_combined_minimum_size()
	var n := _note.size
	var keep: Array = []
	if target.size.x > 1.0:
		keep.append(target.grow(56.0))
	keep.append_array(game.ui.occupied())
	if _skip.visible:
		keep.append(_skip.get_global_rect())
	var spots: Array = []
	if target.size.x > 1.0:
		var c := target.get_center()
		spots = [Vector2(c.x - n.x * 0.5, target.position.y - n.y - 64.0), Vector2(target.position.x - n.x - 70.0, c.y - n.y * 0.5),
			Vector2(c.x - n.x * 0.5, target.end.y + 64.0), Vector2(target.end.x + 70.0, c.y - n.y * 0.5)]
	spots.append_array([Vector2((size.x - n.x) * 0.5, 78.0), Vector2(18.0, 78.0), Vector2(size.x - n.x - 18.0, 78.0),
		Vector2(18.0, size.y * 0.5 - n.y * 0.5), Vector2(size.x - n.x - 18.0, size.y * 0.5 - n.y * 0.5), Vector2(18.0, size.y - n.y - 100.0),
		Vector2((size.x - n.x) * 0.5, size.y - n.y - 64.0)])
	var best: Vector2 = spots[0]
	var least := INF
	for p: Vector2 in spots:
		var q := p.clamp(Vector2(8, 8), size - n - Vector2(8, 8))
		var r := Rect2(q, n)
		var over := 0.0
		for k: Rect2 in keep:
			over += r.intersection(k).get_area()
		if over < least - 0.5:
			least = over
			best = q
		if over <= 0.0:
			break
	_note.position = best.round()
