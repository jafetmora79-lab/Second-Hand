extends Control
class_name DocumentView
## A letter or newspaper held up to read: the finished picture (assets/ui/documents/) in the middle of a dimmed screen, nothing of the
## game's own drawn over it. It is shown at a clean fraction of its own size where one fits (half at 720p), with nearest-neighbour
## filtering; the wheel, a click on the sheet or the Zoom button bring it closer, and it can then be dragged. Shows one sheet or
## several in turn; `closed` fires after the last.

signal closed

const DIR := "res://assets/ui/documents/"
const FILES := {
	"paper_estate": "01_paper_estate", "paper_theft": "02_paper_theft", "letter_rep": "03_letter_rep",
	"letter_vale": "04_letter_vale", "letter_mercer": "05_letter_mercer", "letter_report": "06_letter_report",
	"letter_family": "07_letter_family", "paper_questions": "08_paper_questions", "paper_reopened": "09_paper_reopened",
}
const SHARP := [0.5, 0.75, 1.0, 1.5]     ## sizes (of the picture's own pixels, per screen pixel) that keep its lettering even
const MARGIN := 20.0                     ## clear space round the sheet, canvas units
const BAR := 62.0                        ## the buttons' strip under it

var ids: Array = []
var at := 0
var last_label := "Keep it"
var zoomed := false
var _frame: Control                      ## clips the sheet to the space it has
var _sheet: TextureRect
var _next: Button
var _zoom: Button
var _drag := false
var _dragged := 0.0

static var _made := {}                   ## the sheets already put together

## The finished sheet: the shared paper with this document's ink laid over it (the nine used to be nine full pictures; most of each was the
## same paper, so the paper is kept once and only the ink per document: see tools/split_documents.py).
static func texture(id: String) -> Texture2D:
	if _made.has(id):
		return _made[id]
	var paper := (load(DIR + "paper.png") as Texture2D).get_image()
	var ink := (load(DIR + "ink_" + String(FILES[id]).get_slice("_", 0) + ".png") as Texture2D).get_image()
	paper.convert(Image.FORMAT_RGBA8)
	ink.convert(Image.FORMAT_RGBA8)
	paper.blend_rect(ink, Rect2i(Vector2i.ZERO, ink.get_size()), Vector2i.ZERO)
	var tex := ImageTexture.create_from_image(paper)
	_made[id] = tex
	return tex

func _init(which: Array, final_label: String = "Keep it") -> void:
	ids = which.duplicate()
	last_label = final_label

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP                 ## nothing behind it can be clicked
	var dim := ColorRect.new()
	dim.color = Color(0.03, 0.02, 0.015, 0.86)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)
	_frame = Control.new()
	_frame.clip_contents = true
	_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_frame)
	_sheet = TextureRect.new()
	_sheet.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_sheet.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_sheet.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_frame.add_child(_sheet)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 12)
	row.anchor_right = 1.0
	row.anchor_top = 1.0
	row.anchor_bottom = 1.0
	row.offset_top = -BAR
	row.offset_bottom = -MARGIN * 0.6
	add_child(row)
	_zoom = _button("Zoom", "paper", toggle_zoom)
	row.add_child(_zoom)
	_next = _button("", "go", advance)
	row.add_child(_next)
	resized.connect(_fit)
	_show()

func _button(text: String, kind: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(170, 40)
	b.focus_mode = Control.FOCUS_NONE
	UiStyle.style_button(b, kind, 18)
	b.pressed.connect(cb)
	return b

func current() -> String:
	return String(ids[at])

func _show() -> void:
	zoomed = false
	_sheet.texture = texture(current())
	_next.text = "Next  (%d more)" % (ids.size() - 1 - at) if at < ids.size() - 1 else last_label
	_fit()

## The next sheet, or away with the last.
func advance() -> void:
	Sound.play("page", -4.0)
	if at < ids.size() - 1:
		at += 1
		_show()
		return
	closed.emit()
	queue_free()

func toggle_zoom() -> void:
	zoomed = not zoomed
	_fit()

## Sizes and centres the sheet: all of it on screen, or close up (its own pixels, at least) to be dragged about.
func _fit() -> void:
	if _sheet == null or _sheet.texture == null:
		return
	var space := Vector2(size.x - MARGIN * 2.0, size.y - BAR - MARGIN * 1.4)
	_frame.position = Vector2(MARGIN, MARGIN * 0.5)
	_frame.size = space
	var native := _sheet.texture.get_size()
	var per := maxf(get_viewport().get_final_transform().get_scale().x, 0.01)     ## screen pixels to a canvas unit
	var fits := minf(space.x / native.x, space.y / native.y) * per                ## the largest that shows it all
	var k := fits
	for s: float in SHARP:
		if s <= fits + 0.001 and s >= fits * 0.82:                                ## an even size, if one is nearly as large
			k = s
	if zoomed:
		k = maxf(1.0, k * 1.6)
		for s: float in SHARP:
			if s > fits * 1.3:
				k = s
				break
	_sheet.size = native * (k / per)
	_sheet.position = ((space - _sheet.size) * 0.5).round()
	if zoomed and _sheet.size.y > space.y:
		_sheet.position.y = 0.0                              ## read from the top
	_zoom.text = "Whole page" if zoomed else "Zoom"

## Moves a close-up by `by`, keeping the sheet over the space.
func pan(by: Vector2) -> void:
	var space := _frame.size
	for i in 2:
		if _sheet.size[i] > space[i]:
			_sheet.position[i] = clampf(_sheet.position[i] + by[i], space[i] - _sheet.size[i], 0.0)

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				_drag = true
				_dragged = 0.0
			else:
				if _drag and _dragged < 6.0 and _sheet.get_global_rect().has_point(mb.global_position):
					toggle_zoom()                            ## a click, not a drag
				_drag = false
		elif mb.pressed and mb.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			var up := mb.button_index == MOUSE_BUTTON_WHEEL_UP
			if not zoomed and up:
				toggle_zoom()
			elif zoomed:
				if not up and _sheet.position.y <= _frame.size.y - _sheet.size.y + 0.5:
					toggle_zoom()                            ## scrolled past the foot: the whole page again
				else:
					pan(Vector2(0, 70.0 if up else -70.0))
		accept_event()
	elif event is InputEventMouseMotion and _drag:
		var rel := (event as InputEventMouseMotion).relative
		_dragged += rel.length()
		if zoomed:
			pan(rel)

## Space or Enter turns the page; Escape closes (or steps back from a close-up). No key reaches the shop behind.
func _input(event: InputEvent) -> void:
	if not event is InputEventKey or not (event as InputEventKey).pressed or (event as InputEventKey).echo:
		return
	match (event as InputEventKey).keycode:
		KEY_SPACE, KEY_ENTER, KEY_KP_ENTER:
			advance()
		KEY_ESCAPE:
			if zoomed:
				toggle_zoom()
			else:
				advance()
		KEY_Z:
			toggle_zoom()
		_:
			pass
	get_viewport().set_input_as_handled()
