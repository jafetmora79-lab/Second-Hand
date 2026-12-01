extends Control
class_name Aim
## The centre dot of the shop's first-person look, with a word under it for what it is on ("Workbench", "Porch monitor"...), and a
## line that says what to do while the pointer is not yet captured by the page. Drawn over everything, takes no clicks.

var active := false                          ## the mouse is turning the view: show the dot
var label := ""                              ## what the dot is on now ("" nothing)
var hint := ""                               ## shown instead, in the middle, until the page has the mouse ("Click to look around")
var foot := ""                               ## a small line low on the screen (how to get the cursor back)

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

func show_state(on: bool, over: String, wait_hint: String, low: String) -> void:
	if on == active and over == label and wait_hint == hint and low == foot:
		return
	active = on
	label = over
	hint = wait_hint
	foot = low
	visible = active or hint != ""
	queue_redraw()

func _draw() -> void:
	var c := size * 0.5
	var font := UiStyle.ui_font()
	var cream := Color(0.98, 0.93, 0.78)
	var ink := Color(0.1, 0.06, 0.03)
	if hint != "":
		var w := font.get_string_size(hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 26).x
		var r := Rect2(c + Vector2(-w * 0.5 - 22.0, 40.0), Vector2(w + 44.0, 52.0))
		draw_style_box(UiStyle.parchment_box(0.0, "parch_strip"), r)
		draw_string(font, Vector2(r.position.x + 22.0, UiStyle.baseline_in(r.position.y + 6.0, 40.0, 26)), hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 26, ink)
		return
	var on_thing := label != ""
	var rad := 6.0 if on_thing else 3.0
	draw_circle(c, rad + 2.0, Color(ink, 0.75))                      ## dark rim, so it shows on light walls and on dark
	draw_circle(c, rad, cream if on_thing else Color(cream, 0.9))
	if on_thing:
		draw_arc(c, rad + 7.0, 0.0, TAU, 28, Color(cream, 0.85), 2.0)
		var w := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 26).x
		var pos := Vector2(roundf(c.x - w * 0.5), c.y + 52.0)
		for o: Vector2 in [Vector2(2, 0), Vector2(-2, 0), Vector2(0, 2), Vector2(0, -2), Vector2(2, 2), Vector2(-2, 2), Vector2(2, -2), Vector2(-2, -2)]:
			draw_string(font, pos + o, label, HORIZONTAL_ALIGNMENT_LEFT, -1, 26, ink)
		draw_string(font, pos, label, HORIZONTAL_ALIGNMENT_LEFT, -1, 26, cream)
	if foot != "":
		var fw := font.get_string_size(foot, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
		var fp := Vector2(roundf(c.x - fw * 0.5), size.y - 22.0)
		draw_string(font, fp + Vector2(1, 1), foot, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(ink, 0.8))
		draw_string(font, fp, foot, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(cream, 0.75))
