extends CanvasLayer
class_name Intro
## The opening of a new game: a short scene in the existing scenery, with the dealer's own words under it, ending behind the counter
## where play begins. Nothing counts down while it runs, it never plays when a week is continued, and it can be skipped.

signal done

const LENGTH := 16.0
## [from, until, subtitle, eye at the start, looking at, eye at the end, looking at, outside?]
const SHOTS := [
	[0.0, 7.0, "Pinecrest, winter 1956. When the auction house closed, I used my savings to take over this little antique shop.",
		Vector3(-2.8, 2.5, -13.0), Vector3(-0.9, 1.8, -4.0), Vector3(-1.9, 1.5, -8.4), Vector3(-0.9, 1.8, -4.0), true],
	[7.0, 14.0, "The last owner sold the stock and left me a brush and a cloth. Rent is due in a week. I’ll have to start by buying well.",
		Vector3(0.9, 1.85, -0.3), Vector3(-2.6, 1.3, -2.0), Vector3(0.7, 1.75, 0.2), Vector3(4.0, 1.0, 0.1), false],
	[14.0, 16.0, "", Vector3(0.0, 1.78, 1.0), Vector3(0.0, 1.2, -2.2), Vector3(0.0, 1.62, 0.35), Vector3(0.0, 1.3, -2.2), false],
]

var game: Node3D
var t := 0.0
var shot := -1
var _sub: Label
var _card: VBoxContainer
var _shade: ColorRect
var _over := false
var _outside := false                                ## (what the lights were last set to; the opening shot is from the lane, so the first pose sets them)

func _ready() -> void:
	layer = 5
	var root := Control.new()                            ## carries the game's theme: the pixel font on every word of it
	root.theme = UiStyle.menu_theme()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	_shade = ColorRect.new()
	_shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_shade.color = Color(0, 0, 0, 1)
	_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_shade)
	_sub = UiStyle.text_label("", 26, Color(0.98, 0.93, 0.82))
	_sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_sub.add_theme_color_override("font_outline_color", Color(0.05, 0.03, 0.02))
	_sub.add_theme_constant_override("outline_size", 8)
	_sub.anchor_left = 0.12
	_sub.anchor_right = 0.88
	_sub.anchor_top = 1.0
	_sub.anchor_bottom = 1.0
	_sub.offset_top = -132.0
	_sub.offset_bottom = -40.0
	root.add_child(_sub)
	var middle := CenterContainer.new()
	middle.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	middle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(middle)
	_card = VBoxContainer.new()
	_card.add_theme_constant_override("separation", 18)
	_card.visible = false
	middle.add_child(_card)
	_card.add_child(UiStyle.logo(1.0))
	for line: Array in [["Winter, 1956", 26], ["DAY 1 — OPEN FOR BUSINESS", 26]]:
		var l := UiStyle.text_label(String(line[0]), int(line[1]), Color(0.98, 0.9, 0.7))
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.add_theme_color_override("font_outline_color", Color(0.05, 0.03, 0.02))
		l.add_theme_constant_override("outline_size", 10)
		_card.add_child(l)
	var skip := Button.new()
	skip.name = "Skip"
	skip.text = "Skip (Esc)"
	UiStyle.style_button(skip, "paper", 13)
	skip.focus_mode = Control.FOCUS_NONE
	skip.anchor_left = 1.0
	skip.anchor_right = 1.0
	skip.offset_left = -150.0
	skip.offset_right = -24.0
	skip.offset_top = 24.0
	skip.offset_bottom = 60.0
	skip.pressed.connect(finish)
	root.add_child(skip)
	Sound.warm("bell")                                   ## (read now, in the dark: the card's bell is heard without a hitch)
	_card.visible = true                                 ## and the card is drawn once now, under the black, so its picture and font are ready
	_card.modulate.a = 0.01
	_pose()

func _input(event: InputEvent) -> void:
	if event is InputEventKey and (event as InputEventKey).pressed and not (event as InputEventKey).echo:
		if (event as InputEventKey).keycode in [KEY_ESCAPE, KEY_SPACE, KEY_ENTER]:
			finish()
		get_viewport().set_input_as_handled()               ## no key reaches the shop behind

func _process(delta: float) -> void:
	if _over:
		return
	t += delta
	if t >= LENGTH:
		finish()
		return
	_pose()

func _pose() -> void:
	var i := 0
	while i < SHOTS.size() - 1 and t >= float(SHOTS[i][1]):
		i += 1
	var s: Array = SHOTS[i]
	if i != shot:
		shot = i
		_sub.text = String(s[2])
		var last := i == SHOTS.size() - 1
		_card.modulate.a = 1.0 if last else 0.01
		if last:
			game.ui.bell()                                     ## the bell over the door
		if bool(s[7]) != _outside:                           ## (the lights are only touched when the view really goes out or in)
			_outside = bool(s[7])
			game.intro_lights(_outside)
	var k := smoothstep(0.0, 1.0, inverse_lerp(float(s[0]), float(s[1]), t))
	game.intro_view((s[3] as Vector3).lerp(s[5], k), (s[4] as Vector3).lerp(s[6], k))
	var dark := 1.0 - t / 1.4                              ## out of the dark at the start
	for b: float in [7.0, 14.0]:                     ## and a short dip between shots
		dark = maxf(dark, 1.0 - absf(t - b) / 0.35)
	_shade.color.a = clampf(maxf(dark, 0.35 if _card.modulate.a > 0.5 else 0.0), 0.0, 1.0)

func finish() -> void:
	if _over:
		return
	_over = true
	done.emit()
	queue_free()
