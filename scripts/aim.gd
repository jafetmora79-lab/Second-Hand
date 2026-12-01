extends Control
class_name Aim
## The first-person look's reticle: a very small, thin, hollow ring at the middle of the screen (about 6 px across at 1080p, faint),
## a little clearer, with a thin amber ring and a short word, over something that can be used. Like Timberline's: drawn, no picture.
## A faint line low on the screen says how to get the cursor, and a discreet instruction shows while the page has not the mouse.
## Takes no clicks; hidden whenever the cursor is free.

var active := false                          ## the mouse is turning the view: show the ring
var label := ""                              ## what the ring is on now ("" nothing)
var hint := ""                               ## shown instead, until the page has the mouse ("Click to look around")
var foot := ""                               ## a faint line low on the screen
var _loc := Vector2.INF                      ## where the cursor has just come back: a ring closes on it so it is never lost
var _loc_t := 0.0

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

func locate(at: Vector2) -> void:
	_loc = at
	_loc_t = 1.3
	visible = true
	queue_redraw()

func _process(delta: float) -> void:
	if _loc_t > 0.0:
		_loc_t -= delta
		if _loc_t <= 0.0:
			_loc = Vector2.INF
			visible = active or hint != "" or _loc_t > 0.0
		queue_redraw()

func show_state(on: bool, over: String, wait_hint: String, low: String) -> void:
	if on == active and over == label and wait_hint == hint and low == foot:
		return
	active = on
	label = over
	hint = wait_hint
	foot = low
	visible = active or hint != "" or _loc_t > 0.0
	queue_redraw()

func _draw() -> void:
	if _loc_t > 0.0 and _loc != Vector2.INF:
		var t := 1.0 - _loc_t / 1.3                          ## rings closing on the cursor, then fading
		for i in 2:
			var tt := fposmod(t * 1.6 + float(i) * 0.5, 1.0)
			draw_arc(_loc, lerpf(46.0, 10.0, tt), 0.0, TAU, 28, Color(1.0, 0.8, 0.4, (1.0 - tt) * minf(_loc_t * 2.0, 1.0)), 2.5, true)
	if not active and hint == "":
		return                                               ## (only the locator was showing)
	var c := (size * 0.5).round()
	var u := clampf(size.y / 1080.0, 0.7, 2.0)
	var font := UiStyle.ui_font()
	var cream := Color(0.98, 0.93, 0.78)
	var ink := Color(0.1, 0.06, 0.03)
	if hint != "":
		var fs := 18
		var w := font.get_string_size(hint, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var r := Rect2(c + Vector2(-w * 0.5 - 16.0, 36.0), Vector2(w + 32.0, 38.0))
		draw_style_box(UiStyle.parchment_box(0.0, "parch_strip"), r)
		draw_string(font, Vector2(r.position.x + 16.0, UiStyle.baseline_in(r.position.y + 4.0, 30.0, fs)), hint, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(ink, 0.9))
		return
	var on_thing := label != ""
	var rad := maxf(2.5, 3.0 * u)                                    ## about 6 px across at 1080p, never under 5
	if on_thing:
		rad = maxf(3.5, 4.2 * u)
	draw_arc(c, rad + 0.8, 0.0, TAU, 20, Color(ink, 0.30), 1.0, true)         ## a hair of shadow so it holds on light walls
	if on_thing:
		draw_arc(c, rad, 0.0, TAU, 24, Color(0.96, 0.75, 0.38, 0.85), 1.2, true)
		var fs := maxi(13, roundi(13.0 * u))
		var w := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var pos := Vector2(roundf(c.x - w * 0.5), c.y + rad + 22.0 * u)
		for o: Vector2 in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]:
			draw_string(font, pos + o, label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(ink, 0.75))
		draw_string(font, pos, label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(cream, 0.85))
	else:
		draw_arc(c, rad, 0.0, TAU, 24, Color(1, 1, 1, 0.5), 1.0, true)
	if foot != "":
		var fw := font.get_string_size(foot, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
		var fp := Vector2(roundf(c.x - fw * 0.5), size.y - 18.0)
		draw_string(font, fp + Vector2(1, 1), foot, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(ink, 0.5))
		draw_string(font, fp, foot, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(cream, 0.4))
