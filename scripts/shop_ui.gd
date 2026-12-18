extends Control
class_name ShopUi
## Everything on screen in the shop, in a period look kept out of the way of the antique and the customer:
## - two small plaques at the top (the day and the rent; the stock and the cash);
## - the speech box in dark wood and brass, with a set portrait of whoever is talking (assets/ui/portraits, tools/make_portraits.gd);
## - the appraisal notes, a parchment notebook page: the piece's name, each finding (a tick, a warning or a cross, a title, the detail),
##   the estimate, the asking price, and the two choices;
## - the negotiation card: the asking price and your estimate, your offer with arrows, and the choices;
## - the buttons for what you can do, a strip of controls while you inspect, the loupe, the day title, toasts and the summary.

var game: Node
const SPEECH_TOP := -128.0                 ## where the speech box rests (offsets from the bottom of the screen); it grows upward to fit
const SPEECH_BOTTOM := -14.0
const SPEECH_W := 610.0
const PORTRAIT := 76.0                     ## the speaker's picture, square
const CHOICES_W := 360.0                   ## the column of questions, bottom left, clear of whoever you're talking to
const PORTRAITS := "res://assets/ui/portraits/%s.png"
var loupe_at := Vector2.ZERO
var loupe_on := false
var loupe_progress := 0.0
var loupe_hint := ""
var lens_up := false                       ## the jeweller's loupe is in use: the little ring gives way to it
var _speech: PanelContainer
var _speech_name: Label
var _speech_text: RichTextLabel
var _hop := HopText.new()                  ## letters typed in one by one, each with a little hop
var _speech_tween: Tween
var _door_shown := 1.0                    ## the porch camera's words fade out when you look away from the monitor
var _speech_alpha := 1.0                   ## fades the speech box out a little after a customer has gone
var _pages: Array = []                     ## [who, text] still to show after this one (Space, Enter or a click on the box turns the page)
var _page_n := 0
var _page_total := 1
var _page_who := ""
var _more: Label                           ## the little "Space" prompt while more of the line is waiting
var _choices: VBoxContainer                ## what you could say: up to three, numbered (keys 1-3), apart from the deal's buttons
var _tactic_row: VBoxContainer            ## the haggle's arguments
var _fade_tween: Tween
var _veil: ColorRect
var cinema := false                        ## the camera is outside for the day's opening or closing shot: no HUD
var _portrait: TextureRect                 ## the speaker's picture
var _portrait_frame: PanelContainer
var _actions: VBoxContainer
var _inspect: PanelContainer
var _notes_title: Label
var _clues: VBoxContainer
var _estimate: Label
var _asking: Label
var _haggle: PanelContainer
var _neg_item: Label
var _neg_line: Label
var _offer_label: LineEdit                ## the number you offer: arrows step it, or click it and type your own
var _offer := 0
var _offer_max := 50
var _pips: Array = []                      ## patience as five drawn pips
var _hint: PanelContainer                  ## the controls strip while inspecting
var _hint_label: Label
var _summary: Control = null
var _tip: PanelContainer                   ## the guided first customer's tips, top left
var _tip_text: Label
var _tip_ok: Button
var _title: Label
var _sub: Label
var _toast_t := 0.0
var _toast_text := ""
var _cash_fx: Array = []
var _shown_money := 0.0

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST     ## the HUD sheet is pixel art: keep its edges crisp
	theme = UiStyle.menu_theme()
	_veil = ColorRect.new()                                 ## black, over the plaques but under every panel: the day's fades
	_veil.color = Color(0, 0, 0, 0)
	_veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_veil)
	_build_speech()
	_actions = VBoxContainer.new()
	_actions.anchor_left = 1.0
	_actions.anchor_right = 1.0
	_actions.anchor_top = 1.0
	_actions.anchor_bottom = 1.0
	_actions.offset_left = -290
	_actions.offset_right = -24
	_actions.offset_top = -176
	_actions.offset_bottom = -26
	_actions.grow_vertical = Control.GROW_DIRECTION_BEGIN     ## more buttons (a buyer's choices) stack upward
	_actions.grow_horizontal = Control.GROW_DIRECTION_BEGIN   ## and a long label widens the column leftward, never off the screen
	_actions.alignment = BoxContainer.ALIGNMENT_END
	_actions.add_theme_constant_override("separation", 8)
	add_child(_actions)
	_choices = VBoxContainer.new()                           ## what you could say: bottom left, beside the speech box, never over the caller
	_choices.anchor_top = 1.0
	_choices.anchor_bottom = 1.0
	_choices.offset_left = 24.0
	_choices.offset_right = 24.0 + CHOICES_W
	_choices.offset_top = -16.0
	_choices.offset_bottom = -14.0
	_choices.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_choices.alignment = BoxContainer.ALIGNMENT_END
	_choices.add_theme_constant_override("separation", 6)
	add_child(_choices)
	_build_inspect()
	_build_haggle()
	_build_hint()
	_build_ledger_button()
	_build_tip()
	_title = UiStyle.title_label("", 64, UiStyle.CREAM)
	_title.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.offset_left = -400
	_title.offset_right = 400
	_title.offset_top = -80
	_title.offset_bottom = 0
	_title.modulate.a = 0.0
	add_child(_title)
	_sub = UiStyle.text_label("", 20, UiStyle.AMBER)
	_sub.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_sub.offset_left = -400
	_sub.offset_right = 400
	_sub.offset_top = 0
	_sub.offset_bottom = 40
	_sub.modulate.a = 0.0
	add_child(_sub)

# ---- building ----------------------------------------------------------------------------------------------------------------------------

func _build_speech() -> void:
	_speech = PanelContainer.new()
	_speech.add_theme_stylebox_override("panel", UiStyle.wood_box(16.0))      ## (the words stay clear of the frame)
	_speech.anchor_left = 0.5
	_speech.anchor_right = 0.5
	_speech.anchor_top = 1.0
	_speech.anchor_bottom = 1.0
	_speech.offset_left = -SPEECH_W * 0.5
	_speech.offset_right = SPEECH_W * 0.5
	_speech.offset_top = SPEECH_TOP
	_speech.offset_bottom = SPEECH_BOTTOM
	_speech.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_speech.grow_horizontal = Control.GROW_DIRECTION_BEGIN   ## too narrow for its words: wider to the left, never under the buttons
	_speech.visible = false
	add_child(_speech)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	_speech.add_child(h)
	# the portrait: the speaker's picture, in a brass frame
	_portrait_frame = PanelContainer.new()
	var pf := UiStyle.wood_box(8.0, "dark_square")
	_portrait_frame.add_theme_stylebox_override("panel", pf)
	_portrait_frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(_portrait_frame)
	_portrait = TextureRect.new()
	_portrait.custom_minimum_size = Vector2(PORTRAIT, PORTRAIT)
	_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_portrait_frame.add_child(_portrait)
	# the name on its plaque, and the line
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 3)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(v)
	_speech_name = UiStyle.text_label("", 18, UiStyle.AMBER)      ## the name and every line start at the same place, beside the picture
	if Touch.small_screen():                                     ## a phone: smaller words, so the box fits beside the buttons
		_speech_name.add_theme_font_size_override("font_size", 18)
	v.add_child(_speech_name)
	_speech_text = RichTextLabel.new()
	_speech_text.bbcode_enabled = true
	_speech_text.fit_content = true
	_speech_text.scroll_active = false
	_speech_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_speech_text.custom_minimum_size = Vector2(260.0 if not Touch.small_screen() else 170.0, 0)        ## grows with the box; the box narrows on small screens
	_speech_text.custom_effects = [_hop]
	_speech_text.add_theme_font_override("normal_font", UiStyle.ui_font())
	_speech_text.add_theme_font_size_override("normal_font_size", speech_px())
	_speech_text.add_theme_color_override("default_color", UiStyle.CREAM)
	_speech_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(_speech_text)
	_more = UiStyle.text_label("SPACE  >", 13, UiStyle.AMBER)
	_more.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_more.visible = false
	v.add_child(_more)
	_speech.mouse_filter = Control.MOUSE_FILTER_STOP
	_speech.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and (e as InputEventMouseButton).pressed and (e as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
			advance())

func _card(width: float) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UiStyle.parchment_box(20.0, "parch_tall"))
	p.anchor_left = 1.0
	p.anchor_right = 1.0
	p.grow_horizontal = Control.GROW_DIRECTION_BEGIN         ## a long word widens the card to the left, never off the right edge of the screen
	p.offset_left = -width - 24
	p.offset_right = -24
	p.offset_top = 74
	p.visible = false
	add_child(p)
	return p

func _ink(text: String, size: int, col: Color = UiStyle.INK) -> Label:
	var l := UiStyle.text_label(text, size, col)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l

func _rule() -> ColorRect:
	var r := ColorRect.new()
	r.color = Color(UiStyle.INK_SOFT, 0.45)
	r.custom_minimum_size = Vector2(0, 2)
	return r

func _build_inspect() -> void:
	_inspect = _card(NOTES_W)
	_inspect.custom_minimum_size = Vector2(NOTES_W, 0)      ## its full width even with nothing noted yet
	_inspect.add_theme_stylebox_override("panel", UiStyle.parchment_box(18.0, "parch_tall"))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	_inspect.add_child(v)
	var head := HBoxContainer.new()
	var what := UiStyle.read_label("APPRAISAL NOTES", 13, UiStyle.INK_SOFT)
	what.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(what)
	var fold := Button.new()                                 ## the notes fold away to the name, the prices and the two buttons
	fold.name = "Collapse"
	fold.focus_mode = Control.FOCUS_NONE
	fold.text = "Hide"
	UiStyle.style_button(fold, "paper", 13)
	fold.pressed.connect(func() -> void:
		_notes_scroll.visible = not _notes_scroll.visible
		fold.text = "Hide" if _notes_scroll.visible else "Show"
		_inspect.reset_size())
	head.add_child(fold)
	v.add_child(head)
	_notes_title = UiStyle.read_label("", 26)
	v.add_child(_notes_title)
	v.add_child(_rule())
	_notes_scroll = ScrollContainer.new()
	_notes_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(_notes_scroll)
	_clues = VBoxContainer.new()
	_clues.add_theme_constant_override("separation", 8)
	_clues.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_notes_scroll.add_child(_clues)
	v.add_child(_rule())
	_estimate = UiStyle.read_label("", 26)
	v.add_child(_estimate)
	_asking = UiStyle.read_label("", 26)
	v.add_child(_asking)
	for pair: Array in [["Make an offer", "go", func() -> void: game.start_haggle(), "Offer"], ["Put it down", "paper", func() -> void: game.stop_inspect(), "PutDown"]]:
		var b := Button.new()
		b.name = pair[3]
		b.focus_mode = Control.FOCUS_NONE
		b.text = pair[0]
		UiStyle.style_button(b, pair[1], 26)
		b.custom_minimum_size = Vector2(0, 44)
		b.pressed.connect(pair[2])
		v.add_child(b)

## The notes grow with what's in them up to what the screen can spare, then scroll; the prices and buttons below stay in reach.
var _notes_scroll: ScrollContainer
func _fit_notes() -> void:
	if _inspect == null or not _inspect.visible:
		return
	var others := _inspect.get_combined_minimum_size().y - (_notes_scroll.custom_minimum_size.y if _notes_scroll.visible else 0.0)
	var room := maxf(40.0 if Touch.phone else 70.0, get_viewport_rect().size.y - _inspect.offset_top - others - 16.0)
	var want := minf(_clues.get_combined_minimum_size().y, room)
	if absf(_notes_scroll.custom_minimum_size.y - want) > 0.5:
		_notes_scroll.custom_minimum_size.y = want
		_inspect.reset_size()
	elif _inspect.size.y > _inspect.get_combined_minimum_size().y + 1.0:
		_inspect.reset_size()

## Beside the piece, away from the sheet: the two ways of looking closer (their keys are V and Z).
var _look_tools: HBoxContainer
var _look_made := false
func _frame_look_tools() -> void:
	if not _look_made:
		_look_made = true
		_look_tools = HBoxContainer.new()
		_look_tools.add_theme_constant_override("separation", 10)
		_look_tools.position = Vector2(24, 170)
		add_child(_look_tools)
		for pair: Array in [["eye", "Insight", "Expert Insight (V)"], ["loupe", "Glass", "Magnifying glass (Z)"]]:
			var b := TextureButton.new()
			b.name = pair[1]
			b.texture_normal = load("res://assets/ui/tutorial/%s.png" % pair[0]) as Texture2D
			b.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			b.ignore_texture_size = true
			b.stretch_mode = TextureButton.STRETCH_SCALE
			b.custom_minimum_size = Vector2(56, 56)
			b.focus_mode = Control.FOCUS_NONE
			b.tooltip_text = pair[2]
			var which: String = pair[1]
			b.pressed.connect(func() -> void:
				if which == "Glass":
					game.toggle_lens()
				elif game.restoring:
					game.set_seek(not game.seeking)                  ## at the bench the same button shows where dirt is left
				else:
					game.set_eye(not game.eye_on))
			var col := VBoxContainer.new()
			col.name = which
			col.add_child(b)
			var cap := KeyCap.make("V" if which == "Insight" else "Z", 0.75)
			cap.name = "Cap"
			col.add_child(cap)
			_look_tools.add_child(col)
	var at_bench: bool = game.restoring
	_look_tools.visible = (game.state == "inspect" or at_bench) and not Touch.on      ## (a touch screen has them among its own buttons)
	_look_tools.get_node("Glass").visible = not at_bench                ## (no glass at the bench; and no key to learn: the button is the way)
	_look_tools.get_node("Insight/Cap").visible = not at_bench
	var shown: bool = game.tutor != null and game.tutor.active() and game.tutor.note_shown()
	if at_bench:
		var top := size.y - 160.0
		if _actions.get_child_count() > 0:                                           ## (above the whole column of buttons, however many there are)
			top = minf(top, _actions.position.y - 56.0 - 10.0)
		_look_tools.position = Vector2(size.x - 24.0 - 56.0, top)          ## on the right, above "Put it back"
	else:
		_look_tools.position = Vector2(game.tutor.note_rect().end.x + 16.0, game.tutor.note_rect().position.y) if shown else Vector2(24, 170)    ## (never under the lesson's note)
	for b: TextureButton in _look_tools.find_children("*", "TextureButton", true, false):
		var on: bool = (game.seeking if at_bench else game.eye_on) if b.name == "Insight" else game.lens_up
		b.modulate = (Color(0.95, 1.3, 0.8) if at_bench else Color(1.25, 1.18, 0.9)) if on else (Color(1.1, 1.08, 1.0) if b.is_hovered() else Color(0.9, 0.88, 0.84))

## By the pointer over a detail: the word in parchment lettering, with the glass's key when it wants the glass. Fades in and out.
var _guide_box: HBoxContainer
var _guide_word: Label
var _guide_key: KeyCap
func _frame_guidance(delta: float) -> void:
	if _guide_box == null:
		_guide_box = HBoxContainer.new()
		_guide_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_guide_box.add_theme_constant_override("separation", 6)
		_guide_word = Label.new()
		_guide_word.add_theme_font_size_override("font_size", 26)
		_guide_word.add_theme_color_override("font_color", Color(0.98, 0.91, 0.72))
		_guide_word.add_theme_color_override("font_outline_color", Color(0.1, 0.06, 0.03))
		_guide_word.add_theme_constant_override("outline_size", 8)
		_guide_box.add_child(_guide_word)
		_guide_key = KeyCap.make("Z", 0.7)
		_guide_box.add_child(_guide_key)
		_guide_box.modulate.a = 0.0
		add_child(_guide_box)
	var on: bool = game.state == "inspect" and loupe_on and loupe_hint != "" and get_viewport().gui_get_hovered_control() == null
	if on:
		_guide_word.text = loupe_hint
		_guide_key.visible = loupe_hint == "Look closer" and not game.lens_up
	_guide_box.modulate.a = move_toward(_guide_box.modulate.a, 1.0 if on else 0.0, delta * 6.0)
	_guide_box.visible = _guide_box.modulate.a > 0.0
	if not _guide_box.visible:
		return
	_guide_box.reset_size()
	var below := 96.0 if game.lens_up else 28.0               ## clear of the glass, or just under the pointer
	var at: Vector2 = loupe_at + Vector2(-_guide_box.size.x * 0.5, below)
	_guide_box.position = at.clamp(Vector2(8, 8), get_viewport_rect().size - _guide_box.size - Vector2(8, 8)).round()
	move_child(_guide_box, get_child_count() - 1)

## The ledger on the counter says what it is when the pointer is on it.
var _ledger_tag: Label
func _frame_ledger_tag(delta: float) -> void:
	if _ledger_tag == null:
		_ledger_tag = Label.new()
		_ledger_tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_ledger_tag.text = "Ledger (L)"
		_ledger_tag.add_theme_font_size_override("font_size", 26)
		_ledger_tag.add_theme_color_override("font_color", Color(0.98, 0.91, 0.72))
		_ledger_tag.add_theme_color_override("font_outline_color", Color(0.1, 0.06, 0.03))
		_ledger_tag.add_theme_constant_override("outline_size", 8)
		_ledger_tag.modulate.a = 0.0
		add_child(_ledger_tag)
	var mp := get_viewport().get_mouse_position()
	var on: bool = not Touch.on and _ledger == null and not cinema and game.state in game.VIEW_STATES and not game.restoring and not game.at_bench 		and String(game.browsing) == "" and get_viewport().gui_get_hovered_control() == null and game.tutor.allows("ledger") and game.ledger_at(mp)
	_ledger_tag.modulate.a = move_toward(_ledger_tag.modulate.a, 1.0 if on else 0.0, delta * 8.0)
	_ledger_tag.visible = _ledger_tag.modulate.a > 0.0
	if _ledger_tag.visible:
		_ledger_tag.reset_size()
		_ledger_tag.position = (mp + Vector2(-_ledger_tag.size.x * 0.5, 34.0)).clamp(Vector2(8, 8), get_viewport_rect().size - _ledger_tag.size - Vector2(8, 8)).round()
		move_child(_ledger_tag, get_child_count() - 1)

## At the bench, a small label by the pointer: the name of the tool you are over, or of the one in your hand where it will work.
var _cursor_sign: HBoxContainer
var _cursor_pic: TextureRect
var _cursor_word: Label
func _frame_bench_cursor() -> void:
	if _cursor_sign == null:
		_cursor_sign = HBoxContainer.new()
		_cursor_sign.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_cursor_pic = TextureRect.new()
		_cursor_pic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_cursor_pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_cursor_sign.add_child(_cursor_pic)
		_cursor_word = Label.new()
		_cursor_word.add_theme_font_size_override("font_size", 26)
		_cursor_word.add_theme_color_override("font_color", Color(0.98, 0.91, 0.72))
		_cursor_word.add_theme_color_override("font_outline_color", Color(0.1, 0.06, 0.03))
		_cursor_word.add_theme_constant_override("outline_size", 8)
		_cursor_sign.add_child(_cursor_word)
		add_child(_cursor_sign)
	var at := get_viewport().get_mouse_position()
	var word := ""
	var pic := ""
	if game.restoring and game._bench_ready and get_viewport().gui_get_hovered_control() == null:
		var over: String = game.tool_at(at)
		if game._turning:
			pic = "mouse_right"                              ## (while the piece is being turned nothing else is offered under the pointer)
		elif game._scrubbing or game._right_from != Vector2.INF:
			pass
		elif over != "":
			word = String(BenchTools.INFO[over]["name"])
			pic = "mouse_left"
		elif game.lamp_at(at):
			word = "Turn lamp off" if game.bench_lamp else "Turn lamp on"
	elif game.station() == game.Station.BENCH and get_viewport().gui_get_hovered_control() == null and game.lamp_at(at):
		word = "Turn lamp off" if game.bench_lamp else "Turn lamp on"
	_cursor_sign.visible = word != "" or pic != ""
	if not _cursor_sign.visible:
		return
	_cursor_pic.visible = pic != ""
	if pic != "":
		_cursor_pic.texture = load("res://assets/ui/tutorial/%s.png" % pic) as Texture2D
	_cursor_word.text = word
	_cursor_sign.reset_size()
	_cursor_sign.position = (at + Vector2(22, 18)).clamp(Vector2(8, 8), get_viewport_rect().size - _cursor_sign.size - Vector2(8, 8)).round()
	move_child(_cursor_sign, get_child_count() - 1)

## A thought of your own, along the foot of the screen, clear of the piece. A click or Space puts it away sooner.
var _thought: Label
var _thought_t := 0.0
func think(text: String, secs: float) -> void:
	if _thought == null:
		_thought = Label.new()
		_thought.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_thought.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_thought.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_thought.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
		_thought.add_theme_font_size_override("font_size", 26)
		_thought.add_theme_color_override("font_color", Color(0.98, 0.92, 0.76))
		_thought.add_theme_color_override("font_outline_color", Color(0.08, 0.05, 0.03))
		_thought.add_theme_constant_override("outline_size", 8)
		add_child(_thought)
	_thought.text = text
	_thought_t = secs

func _frame_thought(delta: float) -> void:
	if _thought == null:
		return
	_thought_t = maxf(0.0, _thought_t - delta)
	_thought.visible = _thought_t > 0.0
	_thought.modulate.a = minf(1.0, _thought_t * 3.0)
	var vp := get_viewport_rect().size
	var wide := minf(vp.x - 48.0, 760.0)
	var right := vp.x * 0.5 + wide * 0.5
	if _inspect != null and _inspect.visible:
		right = minf(right, _inspect.position.x - 16.0)       ## never under the sheet
		wide = minf(wide, right - 24.0)
	_thought.size = Vector2(wide, 130)
	_thought.position = Vector2(right - wide, vp.y - 130 - 60)
	if _guide != null and _guide.is_visible_in_tree():
		_thought.position.y = minf(_thought.position.y, _guide.get_global_rect().position.y - 136.0)      ## over the bench's task card, not across it

func _build_haggle() -> void:
	var phone := Touch.small_screen()                       ## a phone's short screen: wider and shorter (two buttons to a row)
	_haggle = _card(470 if phone else 380)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4 if phone else 8)
	_haggle.add_child(v)
	v.add_child(_ink("NEGOTIATION", 13, UiStyle.INK_SOFT))
	_neg_item = _ink("", 26)
	v.add_child(_neg_item)
	_neg_line = _ink("", 13, UiStyle.INK_SOFT)
	v.add_child(_neg_line)
	var prow := HBoxContainer.new()
	prow.add_theme_constant_override("separation", 6)
	var pl := UiStyle.text_label("Patience", 13, UiStyle.INK_SOFT)     ## no wrapping: in a row it would wrap letter by letter
	prow.add_child(pl)
	for k in 5:
		var pip := TextureRect.new()
		pip.texture = UiStyle.ui_tex("pip_full")
		pip.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pip.custom_minimum_size = Vector2(18, 18)
		pip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		prow.add_child(pip)
		_pips.append(pip)
	v.add_child(prow)
	v.add_child(_rule())
	var yo := _ink("Your offer", 13, UiStyle.INK_SOFT)
	yo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(yo)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 6)
	for d: int in [-10, -5]:
		row.add_child(_step_button("arrow_ll" if d == -10 else "arrow_l", d))
	_offer_label = _offer_edit()
	row.add_child(_offer_label)
	for d2: int in [5, 10]:
		row.add_child(_step_button("arrow_r" if d2 == 5 else "arrow_rr", d2))
	v.add_child(row)
	_tactic_row = VBoxContainer.new()                        ## the arguments you can make, each once: one tidy column, all the card's width
	_tactic_row.add_theme_constant_override("separation", 5)
	v.add_child(_tactic_row)
	var present := Button.new()
	present.text = "Present offer"
	UiStyle.style_button(present, "go", 18)
	present.pressed.connect(func() -> void: game.make_offer(_offer))
	var take := Button.new()
	take.text = "Pay their price"
	UiStyle.style_button(take, "paper", 18)
	take.pressed.connect(func() -> void: game.accept_ask())
	if phone:
		var pair := HBoxContainer.new()
		pair.add_theme_constant_override("separation", 8)
		for b: Button in [present, take]:
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			pair.add_child(b)
		v.add_child(pair)
	else:
		v.add_child(present)
		v.add_child(take)
	var two := HBoxContainer.new()
	two.add_theme_constant_override("separation", 8)
	var again := Button.new()                                ## back to the loupe without losing the haggle: same ask, same patience
	again.text = "Look again"
	UiStyle.style_button(again, "paper", 13)
	again.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	again.pressed.connect(func() -> void:
		_haggle.visible = false
		game.start_inspect())
	two.add_child(again)
	var walk := Button.new()
	walk.text = "No thanks"
	UiStyle.style_button(walk, "stop", 13)
	walk.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	walk.pressed.connect(func() -> void:
		_haggle.visible = false
		game.decline())
	two.add_child(walk)
	v.add_child(two)

## The offer as a number you can click and type over (digits only; any amount counts, odd ones too, never over the cap).
func _offer_edit() -> LineEdit:
	var e := LineEdit.new()
	e.alignment = HORIZONTAL_ALIGNMENT_CENTER
	e.custom_minimum_size = Vector2(110, 0)
	e.max_length = 5
	e.context_menu_enabled = false
	e.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_NUMBER
	e.select_all_on_focus = true
	e.tooltip_text = "Click to type your own offer (any amount up to what you have)"
	e.add_theme_font_size_override("font_size", 26)
	e.add_theme_color_override("font_color", UiStyle.INK)
	e.add_theme_color_override("font_selected_color", UiStyle.CREAM)
	e.add_theme_color_override("caret_color", UiStyle.INK)
	e.add_theme_color_override("selection_color", Color(UiStyle.INK, 0.8))
	var calm := UiStyle.label_box(26)
	e.add_theme_stylebox_override("normal", calm)
	e.add_theme_stylebox_override("read_only", calm)
	var lit := StyleBoxFlat.new()                            ## clicked: a little underlined field in the card's own ink
	lit.bg_color = Color(UiStyle.INK, 0.08)
	lit.border_color = UiStyle.INK_SOFT
	lit.border_width_bottom = 2
	lit.content_margin_top = calm.content_margin_top
	lit.content_margin_bottom = calm.content_margin_bottom
	lit.content_margin_left = 6
	lit.content_margin_right = 6
	e.add_theme_stylebox_override("focus", lit)
	e.focus_entered.connect(func() -> void: e.text = str(_offer))
	e.text_changed.connect(func(t: String) -> void:
		var digits := ""
		for ch in t:
			if ch >= "0" and ch <= "9":
				digits += ch
		if digits != t:
			e.text = digits
			e.caret_column = digits.length())
	e.text_submitted.connect(func(_t: String) -> void: e.release_focus())
	e.focus_exited.connect(func() -> void:
		if e.text.is_valid_int():
			_set_offer(int(e.text))                           ## exactly what was typed (the arrows then step from it)
		else:
			_set_offer(_offer))                              ## (empty or nonsense: the number you had)
	e.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventKey and (ev as InputEventKey).pressed and (ev as InputEventKey).keycode == KEY_ESCAPE:
			e.release_focus()
			e.accept_event())
	return e

## Sets the offer within $5 and what the card allows (the ask, or the cash in the till, whichever is less).
func _set_offer(v: int) -> void:
	_offer = clampi(v, 1, _offer_max)
	_offer_label.text = "$%d" % _offer

func _step_button(piece: String, d: int) -> Button:
	var b := Button.new()
	UiStyle.style_button(b, piece, 18)                       ## the arrow is drawn on the sheet's button
	b.custom_minimum_size = Vector2(42, 38)
	b.pressed.connect(func() -> void:
		_set_offer(_offer + d))
	return b

## The controls while inspecting, in one small strip under the piece.
func _build_hint() -> void:
	_hint = PanelContainer.new()
	_hint.add_theme_stylebox_override("panel", UiStyle.wood_box(9.0, "dark_long"))
	_hint.anchor_left = 0.5
	_hint.anchor_right = 0.5
	_hint.anchor_top = 1.0
	_hint.anchor_bottom = 1.0
	_hint.offset_left = -430                                 ## left of the middle: the notes card takes the right side
	_hint.offset_right = -90
	_hint.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_hint.offset_top = -44
	_hint.offset_bottom = -10
	if Touch.small_screen():                                ## a phone: from the left edge (the screen is too narrow to centre it),
		_hint.anchor_left = 0.0                                  ## just above its row of buttons along the bottom
		_hint.anchor_right = 0.0
		_hint.offset_left = 10
		_hint.offset_right = 350
		_hint.offset_top = -92
		_hint.offset_bottom = -58
		_hint.grow_horizontal = Control.GROW_DIRECTION_END
	_hint.visible = false
	_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_hint)
	var l := UiStyle.text_label("", 13, UiStyle.CREAM)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint_label = l
	_hint.add_child(l)

func _build_tip() -> void:
	_tip = PanelContainer.new()
	_tip.add_theme_stylebox_override("panel", UiStyle.parchment_box(15.0))      ## (inside its frame)
	_tip.anchor_left = 0.5
	_tip.anchor_right = 0.5
	_tip.offset_left = -560
	_tip.offset_right = -240
	_tip.offset_top = 112                                    ## under the shop's hours buttons
	if Touch.small_screen():                                ## a phone: from the left edge, clear of the touch buttons down it
		_tip.anchor_left = 0.0
		_tip.anchor_right = 0.0
		_tip.offset_left = 132
		_tip.offset_right = 452
	_tip.visible = false
	add_child(_tip)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	_tip.add_child(h)
	_tip_text = _ink("", 13)
	_tip_text.custom_minimum_size = Vector2(230, 0)
	_tip_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(_tip_text)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(col)
	_tip_ok = Button.new()
	_tip_ok.text = "Got it"
	UiStyle.style_button(_tip_ok, "go", 11)
	_tip_ok.focus_mode = Control.FOCUS_NONE
	_tip_ok.pressed.connect(func() -> void: game.close_hint())
	col.add_child(_tip_ok)
	var skip := Button.new()
	skip.text = "Skip tips"
	UiStyle.style_button(skip, "paper", 11)
	skip.focus_mode = Control.FOCUS_NONE
	skip.pressed.connect(func() -> void: game.skip_tips())
	col.add_child(skip)

# ---- the ledger: customers, antiques, accounts (only what you've found out) -------------------------------------------------------

var _ledger: Control = null
var _ledger_tab := "customers"
var _ledger_record := ""
var _ledger_body: VBoxContainer
var _ledger_tabs: Dictionary = {}

func _build_ledger_button() -> void:
	var b := Button.new()
	b.text = "Ledger (L)"
	UiStyle.style_button(b, "paper", 13)
	b.anchor_left = 0.5
	b.anchor_right = 0.5
	b.offset_left = -70
	b.offset_right = 70
	b.offset_top = 18
	b.offset_bottom = 58
	b.pressed.connect(toggle_ledger)
	b.name = "LedgerButton"
	add_child(b)

func _input(event: InputEvent) -> void:
	if not (event is InputEventKey) or not (event as InputEventKey).pressed or (event as InputEventKey).echo or _ledger != null or (_summary != null and is_instance_valid(_summary)):
		return
	if get_viewport().gui_get_focus_owner() is LineEdit:
		return                                               ## typing a number: those keys are the number's
	var k := (event as InputEventKey).keycode
	if k == KEY_SPACE or k == KEY_ENTER or k == KEY_KP_ENTER:
		if advance():
			get_viewport().set_input_as_handled()            ## (or a focused button would take the Space too)
	elif k >= KEY_1 and k <= KEY_3:
		var i := k - KEY_1
		var buttons := _choices.get_children().filter(func(c: Node) -> bool: return c is Button and not c.is_queued_for_deletion())
		if _choices.visible and i < buttons.size():
			(buttons[i] as Button).pressed.emit()
			get_viewport().set_input_as_handled()

func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and (event as InputEventKey).pressed and not (event as InputEventKey).echo and (event as InputEventKey).keycode == KEY_L:
		toggle_ledger()
	elif event is InputEventKey and (event as InputEventKey).pressed and (event as InputEventKey).keycode == KEY_ESCAPE and _supplies != null:
		close_supplies()
		game._bench_shown = false
		get_viewport().set_input_as_handled()
	elif event is InputEventKey and (event as InputEventKey).pressed and (event as InputEventKey).keycode == KEY_ESCAPE and _ledger != null:
		toggle_ledger()
		get_viewport().set_input_as_handled()

func toggle_ledger() -> void:
	if cinema or (_ledger == null and not game.tutor.allows("ledger")):
		return
	Sound.play("page", -4.0)
	if _ledger != null:
		_ledger.queue_free()
		_ledger = null
		_ledger_record = ""
		return
	var dim := ColorRect.new()                               ## the shop dims behind the book; clicks stop here
	dim.color = Color(0, 0, 0, 0.45)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	_ledger = dim
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.add_child(center)
	var book := PanelContainer.new()
	book.add_theme_stylebox_override("panel", UiStyle.parchment_box(26.0, "parch_tall"))
	book.custom_minimum_size = Vector2(760, 560)
	center.add_child(book)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	book.add_child(v)
	var head := HBoxContainer.new()
	var title := _ink("THE LEDGER", 26)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	var close := Button.new()
	close.text = "Close"
	UiStyle.style_button(close, "paper", 13)
	close.pressed.connect(toggle_ledger)
	head.add_child(close)
	v.add_child(head)
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 8)
	_ledger_tabs.clear()
	var pages: Array = [["customers", "People"], ["antiques", "Items"], ["accounts", "Accounts"]]
	if not (game.story.state["found"] as Array).is_empty():
		pages.append(["case", "Private notes"])
	if not (game.story.state["mail"] as Array).is_empty():
		pages.append(["post", "Post"])
	if not pages.any(func(p: Array) -> bool: return p[0] == _ledger_tab):
		_ledger_tab = "customers"
	for t: Array in pages:
		var tb := Button.new()
		tb.text = t[1]
		var key: String = t[0]
		tb.pressed.connect(func() -> void:
			_ledger_tab = key
			_ledger_record = ""
			_fill_ledger())
		tabs.add_child(tb)
		_ledger_tabs[key] = tb
	v.add_child(tabs)
	v.add_child(_rule())
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(700, 400)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(scroll)
	_ledger_body = VBoxContainer.new()
	_ledger_body.add_theme_constant_override("separation", 10)
	_ledger_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_ledger_body)
	_fill_ledger()

func _fill_ledger() -> void:
	for key: String in _ledger_tabs.keys():
		UiStyle.style_button(_ledger_tabs[key], "go" if key == _ledger_tab else "paper", 13)
	var scroll := _ledger_body.get_parent() as ScrollContainer
	scroll.scroll_vertical = 0
	for c in _ledger_body.get_children():
		_ledger_body.remove_child(c)
		c.queue_free()
	var rows: Array
	match _ledger_tab:
		"case":
			_fill_case()
		"post":
			_fill_post()
		"customers":
			_fill_people_almanac()
		"antiques":
			_fill_item_almanac()
		_:
			var reserve: int = game.money - game.rent_for(game.next_rent_day(game.day))
			_ledger_body.add_child(_ink("After setting aside rent: $%d" % reserve if reserve >= 0 else "Still needed for rent: $%d" % -reserve, 18))
			for line: String in game.trade_notes():
				_ledger_body.add_child(_ink(line, 14, UiStyle.INK_SOFT))
			_ledger_body.add_child(_rule())
			rows = game.ledger_accounts()
			var total := 0
			var had: int = game.START_MONEY                    ## what the till held as the day began
			for r: Dictionary in rows:
				var head := "Day %d%s" % [r["day"], " (so far)" if r.get("today", false) else ""]
				_ledger_body.add_child(_ink(head, 18))
				var robbed := ("   robbed of $%d" % r["robbed"]) if int(r["robbed"]) > 0 else ""
				if int(r.get("equipment", 0)) > 0:
					robbed += "   Restoration supplies $%d." % r["equipment"]
				if int(r.get("parts", 0)) > 0:
					robbed += "   Repair parts $%d." % r["parts"]
				if int(r.get("rent", 0)) > 0:
					robbed += "   Rent $%d." % r["rent"]
				_ledger_body.add_child(_ink("Started with $%d.   Bought %d, sold %d.   Out $%d, in $%d.   Gross profit $%d.%s   Till $%d." % [had, r["bought"], r["sold"], r["spent"], r["earned"], r["profit"], robbed, r["money"]], 13, UiStyle.INK_SOFT))
				had = int(r["money"])
				total += int(r["profit"])
			_ledger_body.add_child(_rule())
			if game.craft.spent > 0:
				_ledger_body.add_child(_ink("Spent on restoration equipment: $%d." % game.craft.spent, 15))
			for o: Dictionary in game.craft.orders:
				_ledger_body.add_child(_ink("On its way: %s, ordered Day %d, due Day %d." % [Craft.kit(o["id"])["name"], o["ordered"], o["arrives"]], 13, UiStyle.INK_SOFT))
			var nd: int = game.next_rent_day(game.day)
			_ledger_body.add_child(_ink("Gross sales profit: $%d.   Rent paid: $%d.   Rent of $%d due on day %d." % [total, game.rent_paid_total, game.rent_for(nd), nd], 18))

## A silhouette for an undiscovered person or an item without a thumbnail.
class AlmanacSilhouette extends Control:
	var person := false
	func _draw() -> void:
		var center := size * 0.5
		var ink := Color(0.21, 0.15, 0.12)
		if person:
			draw_circle(center - Vector2(0, 13), 15.0, ink)
			draw_rect(Rect2(center - Vector2(10, 1), Vector2(20, 12)), ink)
			draw_colored_polygon(PackedVector2Array([
				center + Vector2(-31, 27), center + Vector2(-27, 15), center + Vector2(-12, 6),
				center + Vector2(12, 6), center + Vector2(27, 15), center + Vector2(31, 27)]), ink)
		else:
			draw_rect(Rect2(center - Vector2(24, 13), Vector2(48, 29)), ink)
			draw_rect(Rect2(center - Vector2(28, 17), Vector2(56, 7)), ink)

func _almanac_grid(columns := 5) -> GridContainer:
	var grid := GridContainer.new()
	grid.columns = columns
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 12)
	_ledger_body.add_child(grid)
	return grid

func _almanac_picture(path: String, person: bool, locked: bool) -> Control:
	if path != "" and ResourceLoader.exists(path):
		var picture := TextureRect.new()
		picture.texture = load(path) as Texture2D
		picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		if locked and not person:
			picture.modulate = Color(0.17, 0.12, 0.09)
		return picture
	var silhouette := AlmanacSilhouette.new()
	silhouette.person = person
	return silhouette

func _almanac_tile(grid: GridContainer, title: String, path: String, person: bool, locked: bool, record := "") -> void:
	var tile := VBoxContainer.new()
	tile.custom_minimum_size.x = 126
	var frame := Button.new()
	frame.custom_minimum_size = Vector2(88, 88)
	frame.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	frame.tooltip_text = title
	frame.disabled = locked or record == ""
	if not frame.disabled:
		frame.pressed.connect(func() -> void:
			_ledger_record = record
			_fill_ledger())
	for state_name: String in ["normal", "hover", "pressed", "disabled", "focus"]:
		var style := StyleBoxFlat.new()
		style.set_corner_radius_all(9)
		style.set_border_width_all(2)
		style.bg_color = Color("#b59871") if locked else Color("#d9c29a")
		style.border_color = Color("#936a3b") if state_name in ["normal", "disabled"] else Color("#5a6a34")
		if state_name == "focus":
			style.draw_center = false
		frame.add_theme_stylebox_override(state_name, style)
	tile.add_child(frame)
	var picture := _almanac_picture(path, person, locked)
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	picture.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	picture.offset_left = 5
	picture.offset_top = 5
	picture.offset_right = -5
	picture.offset_bottom = -5
	frame.add_child(picture)
	var caption := _ink(title, 13, UiStyle.INK_SOFT if locked else UiStyle.INK)
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tile.add_child(caption)
	grid.add_child(tile)

func _almanac_detail(title: String, path: String, person: bool) -> void:
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 12)
	var picture := _almanac_picture(path, person, false)
	picture.custom_minimum_size = Vector2(88, 88)
	head.add_child(picture)
	var heading := _ink(title, 20)
	heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	heading.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(heading)
	var back := _page_button("Back", "paper", func() -> void:
		_ledger_record = ""
		_fill_ledger())
	back.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(back)
	_ledger_body.add_child(head)
	_ledger_body.add_child(_rule())

func _fill_people_almanac() -> void:
	var records := {}
	for row: Dictionary in game.ledger_customers():
		records[row["id"]] = row
	if records.has(_ledger_record):
		var entry: Dictionary = records[_ledger_record]
		_almanac_detail(entry["name"], PORTRAITS % _ledger_record, true)
		_ledger_body.add_child(_ink(entry["facts"], 15, UiStyle.INK_SOFT))
		for note: String in entry["notes"]:
			_ledger_body.add_child(_ink("“%s”" % note, 15))
		return
	var grid := _almanac_grid()
	for roster: Dictionary in [People.FOLK, People.BUYERS, People.PASSERS, People.STORY, People.ROBBERS]:
		for id: String in roster:
			var known := records.has(id)
			var title := String(records[id]["name"]) if known else "Unknown"
			var path := (PORTRAITS if known else "res://assets/ui/silhouettes/%s.png") % id
			_almanac_tile(grid, title, path, true, not known, id)

func _fill_item_almanac() -> void:
	var by_kind := {}
	for row: Dictionary in game.ledger_antiques():
		var key := String(row["kind"])
		if key == "":
			key = "record:" + String(row["item_name"])
		if not by_kind.has(key):
			by_kind[key] = []
		by_kind[key].append(row)
	if by_kind.is_empty():
		_ledger_body.add_child(_ink("Buy an antique to add it to the Ledger.", 15, UiStyle.INK_SOFT))
		return
	if not by_kind.has(_ledger_record):
		var index := _almanac_grid()
		for key: String in by_kind:
			var latest: Dictionary = by_kind[key].back()
			_almanac_tile(index, latest["item_name"], "res://assets/ui/items/%s.png" % latest["kind"], false, false, key)
		return
	var records: Array = by_kind[_ledger_record]
	var latest: Dictionary = records.back()
	var kind := String(latest["kind"])
	var path := "res://assets/ui/items/%s.png" % kind
	_almanac_detail(latest["item_name"], path, false)
	var variants: Array = []
	if FrontierItems.has_kind(kind):
		for id: String in FrontierItems.ITEMS:
			if FrontierItems.ITEMS[id]["kind"] == kind:
				variants.append(id)
	elif Items.KINDS.has(kind):
		for i in range(1 + (Items.COPIES.get(kind, []) as Array).size()):
			variants.append(str(i))
	for id: String in Story.ITEMS:
		if Story.ITEMS[id]["kind"] == kind:
			variants.append("story:" + id)
	var seen: Array = game.ledger_seen.get(kind, [])
	if variants.size() > 1:
		_ledger_body.add_child(_ink("Variants seen  %d / %d" % [variants.filter(func(id: String) -> bool: return id in seen).size(), variants.size()], 15))
		var grid := _almanac_grid()
		for i in variants.size():
			var known: bool = variants[i] in seen
			var owned := records.any(func(row: Dictionary) -> bool: return row["variant"] == variants[i] and row["fate"] == "on the shelf")
			var caption := "Unseen"
			if known:
				caption = "Variation %d" % (seen.find(variants[i]) + 1)
				if owned:
					caption += "\nOn the shelf"
			_almanac_tile(grid, caption, path, false, not known)
		_ledger_body.add_child(_rule())
	_ledger_body.add_child(_ink("Purchase history", 17))
	for row: Dictionary in records:
		_ledger_body.add_child(_ink(row["name"], 15))
		_ledger_body.add_child(_ink(String(row["fate"]).capitalize(), 13, UiStyle.INK_SOFT))
		for finding: String in row["findings"]:
			_ledger_body.add_child(_ink("- " + finding, 13))

## A tick, a warning or a cross for a finding, drawn (the pixel font has no such symbols).
class Mark extends Control:
	## A finding's little badge, in the game's square pixels: a green tick, a rust-red cross for something doubtful, and for damage a
	## brown exclamation.
	const ART := {"good": [".......", "......#", ".....##", "#...##.", "##.##..", ".###...", "..#...."],
		"warn": ["..###..", "..###..", "..###..", "..###..", ".......", "..###..", "..###.."],
		"bad": ["##...##", "###.###", ".#####.", "..###..", ".#####.", "###.###", "##...##"]}
	var kind := "good"
	func _init(k: String) -> void:
		kind = k
		custom_minimum_size = Vector2(16, 18)
		size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _draw() -> void:
		var back: Color = {"good": Color(0.2, 0.37, 0.17), "warn": Color(0.45, 0.25, 0.1), "bad": Color(0.52, 0.13, 0.09)}[kind]
		var box := Rect2(0, 2, 14, 14)
		draw_rect(box, UiStyle.INK)
		draw_rect(box.grow(-1.0), back)
		var rows: Array = ART[kind]
		for y in rows.size():
			var line: String = rows[y]
			for x in line.length():
				if line[x] == "#":
					draw_rect(Rect2(box.position + Vector2(3.5 + x, 3.5 + y), Vector2.ONE), Color(0.96, 0.9, 0.76))

# ---- what the game calls -------------------------------------------------------------------------------------------------------------

## A line of speech. The box rises from below the screen with a small overshoot the first time (and gives a little bounce for each new
## line after that); the words are typed in letter by letter, each letter hopping as it lands.
func say(who: String, text: String) -> void:
	say_pages([[who, text]])                                 ## cut into pages as it's shown, measured against the box

## Several pages of speech, perhaps from different people ([who, text] each): the first now, the rest as the player turns the page.
func say_pages(pages: Array) -> void:
	_pages = []
	for pg: Array in pages:                                  ## no quote marks in the box: the name over it says who is talking
		var said: Array = pg.duplicate()
		said[1] = String(said[1]).replace("\"", "").replace("\u201c", "").replace("\u201d", "")
		_pages.append(said)
	_page_total = 0
	for pg: Array in pages:
		_page_total += 1
	_page_n = 0
	_next_page()

## Space, Enter or a click on the box: finish typing the line, or turn to its next page. True if it did either.
func advance() -> bool:
	if not _speech.visible:
		return false
	if speaking():
		_hop.finish()
		Sound.hush_voice()                                   ## skipped: they stop talking
		return true
	if not _pages.is_empty():
		_next_page()
		return true
	hide_speech()                                            ## read to the end: away it goes (buttons and choices stay)
	return true

const PAGE_LINES := 3                       ## lines of speech a page holds

## Splits `text` into [what fits the speech box in PAGE_LINES lines, the rest], measured with the real font at the box's real width.
## It breaks at the end of a sentence when there's one far enough in, otherwise between words.
func _fit(text: String) -> Array:
	var paras := text.split("\n")
	var took := 0
	while took < paras.size() and _fits("\n".join(paras.slice(0, took + 1))):
		took += 1
	if took > 0:                                              ## whole remarks, as many as fit
		return ["\n".join(paras.slice(0, took)), "\n".join(paras.slice(took))]
	# one remark too long for a page: as many words as fit, ending a sentence if one ends in its second half
	var words := paras[0].split(" ")
	var n := 1
	while n < words.size() and _fits(" ".join(words.slice(0, n + 1))):
		n += 1
	var best := n
	for k in range(n, maxi(1, n / 2), -1):
		var wd: String = words[k - 1]
		if wd.ends_with(".") or wd.ends_with("?") or wd.ends_with("!") or wd.ends_with(".\"") or wd.ends_with("?\"") or wd.ends_with("!\""):
			best = k
			break
	var rest := " ".join(words.slice(best))
	if paras.size() > 1:
		rest += "\n" + "\n".join(paras.slice(1))
	return [" ".join(words.slice(0, best)), rest.strip_edges()]

## The size of the words in the speech box: the interface's usual, or on a phone the smallest text's size (18 on the larger canvas).
static func speech_px() -> int:
	return clampi(Touch.units_for(14.4), 16, 26) if Touch.small_screen() else 26      ## (NPC speech keeps its size: only the other text was trimmed)

func _fits(t: String) -> bool:
	var font := UiStyle.ui_font()
	var fs := speech_px()
	var box_w := _speech.size.x if _speech.size.x > 300.0 else SPEECH_W      ## the box's own width (the label's is its minimum until laid out)
	var w := box_w - PORTRAIT - 12.0 - 64.0                                  ## less the portrait, the gap, the margins and a little to spare
	return font.get_multiline_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, w, fs).y <= font.get_height(fs) * PAGE_LINES + 2.0

## True while there's more of the line to read.
func more_to_read() -> bool:
	return not _pages.is_empty()

func _next_page() -> void:
	if _pages.is_empty():
		return
	var pg: Array = _pages.pop_front()
	var cut := _fit(String(pg[1]))
	if cut[1] != "":
		_pages.push_front([pg[0], cut[1]])                ## the rest of it on the next page
		_page_total += 1
		pg = [pg[0], cut[0]]
	_page_n += 1
	var who := String(pg[0])
	_say_now(who, String(pg[1]))
	_more.visible = not _pages.is_empty()                    ## no page numbers: just that there is more, and the key for it

func _say_now(who: String, text: String) -> void:
	if _fade_tween != null and _fade_tween.is_valid():
		_fade_tween.kill()
	_speech_alpha = 1.0
	_speech_name.text = who.to_upper()
	_speech_name.visible = who != ""
	_speech_text.text = "[hop]" + text.replace("[", "[lb]") + "[/hop]"
	_hop.restart()
	Sound.hush_voice()
	_babble_said = -20                                    ## the first syllable with the first letter
	# The last visitor is still recorded when the shop asks about staying late.
	_night_notice = who == NIGHT_HEADING
	if _night_notice:
		_portrait_frame.hide()
		_tag_text = ""
	_babble_npc = "" if _night_notice else _voice_for(who)
	_babble_text = text
	_babble_mood = mood if mood != "" else ("surprise" if text.ends_with("!") else ("story" if "..." in text else ""))
	mood = ""
	if _speech_tween != null and _speech_tween.is_valid():
		_speech_tween.kill()
	_speech_tween = create_tween().set_parallel(true)
	if not _speech.visible:
		_speech.visible = true
		_speech.offset_top = _speech_top() + 260.0
		_speech.offset_bottom = _speech_bottom() + 260.0
		_speech.modulate.a = 1.0
		_speech_tween.tween_property(_speech, "offset_top", _speech_top(), 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_speech_tween.tween_property(_speech, "offset_bottom", _speech_bottom(), 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	else:
		_speech.offset_top = _speech_top() + 14.0
		_speech.offset_bottom = _speech_bottom() + 14.0
		_speech_tween.tween_property(_speech, "offset_top", _speech_top(), 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_speech_tween.tween_property(_speech, "offset_bottom", _speech_bottom(), 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

## True while a line is still being typed out.
func speaking() -> bool:
	return _speech.visible and not _hop.done(_speech_text.get_total_character_count())

var actions_owner := ""                     ## whose buttons are in the column ("" none): nobody takes down another's

func hide_actions() -> void:
	if _note_panel != null:
		_note_panel.visible = false
	actions_owner = ""
	for c in _actions.get_children():
		c.queue_free()
	_inspect.visible = false
	_haggle.visible = false
	_hint.visible = false
	hide_choices()

func _action(text: String, cb: Callable, kind: String = "wood") -> void:
	var b := Button.new()
	b.name = "Act_" + _plain(text)                           ## (a name that stays, however the words are decorated)
	b.text = text
	b.custom_minimum_size = Vector2(0, 44)
	UiStyle.style_button(b, kind, 18)
	b.pressed.connect(cb)
	_actions.add_child(b)

static func _plain(t: String) -> String:
	var out := ""
	for ch in t:
		if ch >= "a" and ch <= "z" or ch >= "A" and ch <= "Z" or ch >= "0" and ch <= "9":
			out += ch
	return out

## Closing time with work waiting: stay at the bench through the night, or close up and end the day.
const NIGHT_HEADING := "Closing time"
func show_night_prompt(stay: Callable, close: Callable) -> void:
	say(NIGHT_HEADING, "Would you like to stay tonight and work at the bench?")
	hide_actions()
	actions_owner = "night"
	_action("Stay and work at the bench", stay, "go")
	_action("Close up for the night", close)

## A caller about the Harlan affair: your answers.
func show_story_actions(choices: Array) -> void:
	hide_actions()
	actions_owner = "story"
	for c: Dictionary in choices:
		var id := String(c["id"])
		_action(String(c["label"]), func() -> void:
			hide_actions()
			game.story_answer(id), String(c.get("kind", "wood")))

var _post: Control = null

## True while the morning's post is open.
func reading() -> bool:
	return _post != null and is_instance_valid(_post)

## The morning's letters and newspapers, one sheet at a time (scripts/document_view.gd). They stay in the ledger.
func show_post(ids: Array) -> void:
	if reading():
		_post.queue_free()
	var view := DocumentView.new(ids, "Keep it")
	add_child(view)
	_post = view
	view.closed.connect(func() -> void: _post = null)

var _document: DocumentView = null          ## a page taken out of the ledger to read again

func open_document(id: String) -> void:
	if _document != null and is_instance_valid(_document):
		return
	Sound.play("page", -4.0)
	_document = DocumentView.new([id], "Back to the ledger")
	add_child(_document)
	_document.closed.connect(func() -> void: _document = null)

## Everything that has come in the post, newest first, as small pages: click one to read it.
func _fill_post() -> void:
	var mail: Array = (game.story.state["mail"] as Array).duplicate()
	mail.reverse()
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 22)
	grid.add_theme_constant_override("v_separation", 14)
	_ledger_body.add_child(grid)
	for id: String in mail:
		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation", 4)
		grid.add_child(col)
		var page := TextureButton.new()
		page.name = id
		page.texture_normal = DocumentView.texture(id)
		page.ignore_texture_size = true
		page.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
		page.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		page.custom_minimum_size = Vector2(210, 228)
		page.focus_mode = Control.FOCUS_NONE
		page.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		page.pressed.connect(open_document.bind(id))
		col.add_child(page)
		var l := _ink(String(Story.POST[id]["title"]), 13, UiStyle.INK_SOFT)
		l.custom_minimum_size = Vector2(210, 0)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		col.add_child(l)

## The private notes: what has been found out about the Harlan business, and what the sheriff has.
func _fill_case() -> void:
	var st: Dictionary = game.story.state
	if (st["found"] as Array).is_empty():
		_ledger_body.add_child(_ink("Nothing written down yet.", 13, UiStyle.INK_SOFT))
	for cat: String in Story.CATEGORIES:
		var mine: Array = (st["found"] as Array).filter(func(s: String) -> bool: return Story.SOURCES[s][0] == cat)
		if mine.is_empty():
			continue
		_ledger_body.add_child(_ink(String(Story.CATEGORY_NAMES[cat]), 18))
		for s: String in mine:
			var l := _ink("- %s%s" % [Story.SOURCES[s][1], "  (Reed has it)" if s in st["submitted"] else ""], 13)
			l.custom_minimum_size = Vector2(680, 0)
			_ledger_body.add_child(l)
	if game.story.can_send_word():
		var b := Button.new()
		b.text = "Send word to Sheriff Reed"
		UiStyle.style_button(b, "go", 13)
		b.pressed.connect(func() -> void:
			toggle_ledger()
			game.send_word())
		_ledger_body.add_child(b)
	elif st["send_word"]:
		_ledger_body.add_child(_ink("You have sent word to Sheriff Reed.", 13, UiStyle.INK_SOFT))
	if game.story.over():
		_ledger_body.add_child(_rule())
		var e: Array = Story.ENDINGS[st["conclusion"]]
		_ledger_body.add_child(_ink(String(e[0]), 18))
		var l2 := _ink(String(e[1]), 13)
		l2.custom_minimum_size = Vector2(680, 0)
		_ledger_body.add_child(l2)

## Someone rang: what you can tell about them (they're on the desk monitor, and their picture in the box), and the two choices.
func show_door(title: String, look: String, note: String) -> void:
	say(title, look)
	set_tag(note)                                            ## what the shop remembers about them: a tag above their portrait
	show_door_actions(false)

## The door's choices; you can ask a caller what they want once.
func show_door_actions(can_ask: bool) -> void:
	hide_actions()
	actions_owner = "door"
	_action("Let them in", func() -> void:
		if not game.tutor.allows("admit"):
			return
		hide_actions()
		game.buzz_in(), "go")
	if can_ask:                                              ## (no longer offered: they say why they're here when they come in)
		_action("Ask what they want", func() -> void: game.ask_door())
	_action("Turn them away", func() -> void:
		if not game.tutor.allows("refuse"):
			return
		hide_actions()
		game.turn_away(), "stop")

func show_robbery_actions() -> void:
	hide_actions()
	actions_owner = "robbery"
	_action("Hand over the cash", func() -> void:
		hide_actions()
		game.rob_pay(), "wood")
	_action("Hit the alarm", func() -> void:
		hide_actions()
		game.rob_alarm(), "stop")

func show_seller_actions() -> void:
	hide_actions()
	actions_owner = "seller"
	_action("Take a closer look", func() -> void:
		if not game.tutor.allows("inspect"):
			return
		hide_actions()
		game.start_inspect(), "go")
	_action("Make an offer", func() -> void:
		if not game.tutor.allows("offer"):
			return
		hide_actions()
		game.start_haggle())
	if game.can_confront():                                  ## only once you've found the tell
		_action("\"This is a copy.\"", func() -> void: game.confront(), "dark")
	_action("Not interested", func() -> void: game.decline(), "stop")
	show_choices()

## The workbench: the way back, the catalogue, any orders on their way, and (once there are tools) the pieces that want work.
## `message` is a note, not a button.
func show_bench_choices(can_choose: bool, message: String = "", pending: bool = false) -> void:
	hide_actions()
	actions_owner = "bench"
	_action("Back to the counter", func() -> void: game.to_counter(), "paper")
	_keyed(_actions.get_child(_actions.get_child_count() - 1) as Button, "Q")
	_action("Equipment Catalogue", func() -> void: game.open_catalogue(), "paper")
	if pending:
		_action("Equipment Orders", func() -> void: game.open_catalogue(true), "paper")
	if can_choose:
		_action("Select an antique", func() -> void: game.open_selection(), "go")
	_show_note(message)

## While choosing a piece: back, and the other displays.
func show_selection() -> void:
	hide_actions()
	actions_owner = "select"
	_action("Back", func() -> void: game.close_selection(), "paper")
	var available: Array = game.browse_areas()
	for area: String in ["case", "left", "front"]:
		_action(game.AREA_LABELS[area], func() -> void: game.select_display(area), "go" if game.browsing == area else "paper")
		var button := _actions.get_child(_actions.get_child_count() - 1) as Button
		button.disabled = not area in available

## Over the displays: the pointed-at piece's name and what can be done for it; now and then a glint on the finished ones.
var _tag: PanelContainer
var _tag_name: Label
var _tag_state: Label
var _glints: Control
func _frame_selection() -> void:
	if _tag == null:
		_glints = Control.new()
		_glints.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_glints.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_glints.draw.connect(_draw_glints)
		add_child(_glints)
		_tag = PanelContainer.new()
		_tag.add_theme_stylebox_override("panel", UiStyle.parchment_box(14.0, "parch_strip"))
		_tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var v := VBoxContainer.new()
		_tag.add_child(v)
		_tag_name = UiStyle.read_label("", 26)
		_tag_name.autowrap_mode = TextServer.AUTOWRAP_OFF
		v.add_child(_tag_name)
		_tag_state = UiStyle.read_label("", 13, UiStyle.INK_SOFT)
		_tag_state.autowrap_mode = TextServer.AUTOWRAP_OFF
		v.add_child(_tag_state)
		add_child(_tag)
	_glints.visible = game._finishing or Time.get_ticks_msec() * 0.001 < shine_until or not _shelf_shiners().is_empty()
	if _glints.visible:
		_glints.queue_redraw()
	var st: Dictionary = game.browse_over
	_tag.visible = game.browsing != "" and not st.is_empty()
	if not _tag.visible:
		return
	_tag_name.text = String(st["item"]["name"])
	_tag_state.text = game.restore_state(st)
	_tag_state.visible = _tag_state.text != ""
	_tag.reset_size()
	var box: Rect2 = game.screen_rect_of(st["node"])           ## under the piece, clear of it
	_tag.position = Vector2(box.get_center().x - _tag.size.x * 0.5, box.end.y + 26.0).clamp(Vector2(8, 8), get_viewport_rect().size - _tag.size - Vector2(8, 8)).round()

var shine_until := 0.0                     ## a piece has just come clean: its aura and stars show until then (whether it has repairs still to do or not)
func start_shine() -> void:
	shine_until = Time.get_ticks_msec() * 0.001 + 3.2

## The restored pieces on the shelves that are in sight (they keep their shine, so a clean one can always be told).
func _shelf_shiners() -> Array:
	var out: Array = []
	if game.restoring:
		return out
	for st: Dictionary in game.stock:
		var n: Node3D = st["node"]
		var it: Dictionary = st["item"]
		if n != null and is_instance_valid(n) and it.get("restored", false) and Condition.clean(it, game.CLEAN_ENOUGH) and n.is_visible_in_tree() and not game.cam.is_position_behind(n.global_position):
			out.append(n)
	return out

func _draw_glints() -> void:
	var now := Time.get_ticks_msec() * 0.001
	if game.restoring and not game.restore_st.is_empty():
		if now < shine_until:
			_draw_shine(game.restore_st["node"], now, clampf(minf(shine_until - now, (now - (shine_until - 3.2)) * 2.5), 0.0, 1.0))
		elif game._finishing and not Restore.unfinished(game.restore_st["item"]):
			_draw_shine(game.restore_st["node"], now)
		return
	var k := 0
	for n: Node3D in _shelf_shiners():
		_draw_shine(n, now + float(k) * 0.73, 0.9, 3, true)
		k += 1

## A pristine piece: a warm aura round it and little pixel stars leaping off it.
func _draw_shine(n: Node3D, now: float, fade: float = 1.0, stars: int = 18, compact := false) -> void:
	if n == null or not is_instance_valid(n):
		return
	var box: Rect2 = game.screen_rect_of(n)
	var mid := box.get_center()
	var rad := maxf(box.size.x, box.size.y) * 0.5
	if compact:
		rad = minf(rad, 26.0)                                ## on a shelf: a small glint however big the piece (a rifle, a stack of them), never a cloud
	var pulse := 0.5 + 0.5 * sin(now * 3.0)
	for k in 9:                                              ## the aura: layers of soft gold, wider and fainter outward
		_glints.draw_circle(mid, rad * (0.7 + 0.09 * k) + pulse * 6.0, Color(1.0, 0.9, 0.55, (0.032 * (1.0 - float(k) / 9.0) + 0.008) * fade * (0.55 if compact else 1.0)))
	for i in stars:                                          ## the stars: each lives a second, lifting off the piece and fading
		var life := fposmod(now * 0.85 + float(i) * 0.337, 1.0)
		var ang := float(i) * 2.399 + floorf(now * 0.85 + float(i) * 0.337) * 1.7
		var start := mid + Vector2.from_angle(ang) * rad * (0.45 + 0.4 * fposmod(float(i) * 0.618, 1.0))
		var reach := 0.35 if compact else 1.0
		var at := start + Vector2.from_angle(ang) * (life * 46.0 * reach) + Vector2(0, -life * 26.0 * reach)
		var q := (at / 4.0).floor() * 4.0
		var a := sin(PI * life) * fade
		var sz := (2.0 if compact else 4.0) if i % 3 != 0 else (4.0 if compact else 8.0)
		var col := Color(1.0, 0.96, 0.7, a)
		_glints.draw_rect(Rect2(q - Vector2(sz * 0.5, sz * 0.5), Vector2(sz, sz)), col)                       ## a plus-shaped pixel star
		_glints.draw_rect(Rect2(q - Vector2(sz * 1.5, sz * 0.5), Vector2(sz, sz)), Color(col, a * 0.8))
		_glints.draw_rect(Rect2(q + Vector2(sz * 0.5, -sz * 0.5), Vector2(sz, sz)), Color(col, a * 0.8))
		_glints.draw_rect(Rect2(q - Vector2(sz * 0.5, sz * 1.5), Vector2(sz, sz)), Color(col, a * 0.8))
		_glints.draw_rect(Rect2(q + Vector2(-sz * 0.5, sz * 0.5), Vector2(sz, sz)), Color(col, a * 0.8))

## The finished piece's worth, in a small card at the left, clear of the piece.
var _result: PanelContainer
func show_result(pristine: bool, before: Vector2i, after: Vector2i, gain: int, parts := 0) -> void:
	hide_result()
	hide_actions()
	hide_guide()
	hide_appraisal()
	_result = PanelContainer.new()
	_result.add_theme_stylebox_override("panel", UiStyle.parchment_box(20.0, "parch_tall"))
	_result.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_result.position = Vector2(24, 224)                      ## (below the passing notes at the top)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	_result.add_child(v)
	if pristine:
		v.add_child(UiStyle.text_label("Pristine!", 39, UiStyle.INK))
	for pair: Array in [["Previous estimated value:", "$%d - $%d" % [before.x, before.y]], ["New estimated value:", "$%d - $%d" % [after.x, after.y]]]:
		v.add_child(UiStyle.text_label(pair[0], 13, UiStyle.INK_SOFT))
		v.add_child(UiStyle.text_label(pair[1], 26, UiStyle.INK))
	if gain > 0:
		v.add_child(UiStyle.text_label("+$%d in value" % gain, 26, Color(0.17, 0.34, 0.12)))
	if parts > 0:
		v.add_child(UiStyle.text_label("Parts this visit: $%d" % parts, 15, UiStyle.INK))
	v.add_child(UiStyle.text_label("Returning to the display shelf...", 13, UiStyle.INK_SOFT))
	add_child(_result)

func hide_result() -> void:
	if _result != null and is_instance_valid(_result):
		_result.queue_free()
	_result = null

var _note_panel: PanelContainer
var _note_label: Label
func _show_note(text: String) -> void:
	if _note_panel == null:
		_note_panel = PanelContainer.new()
		_note_panel.add_theme_stylebox_override("panel", UiStyle.parchment_box(16.0, "parch_strip"))
		_note_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_note_panel.anchor_top = 1.0
		_note_panel.anchor_bottom = 1.0
		_note_panel.offset_left = 24
		_note_panel.offset_right = 480
		_note_panel.offset_bottom = -26
		_note_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
		_note_label = _ink("", 15)
		_note_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_note_label.custom_minimum_size = Vector2(420, 0)
		_note_panel.add_child(_note_label)
		add_child(_note_panel)
	_note_label.text = text
	_note_panel.visible = text != ""

## A parcel has come: what it is, and what it lets you do.
var _delivery: PanelContainer
func show_delivery(title: String, news: String) -> void:
	if _delivery != null and is_instance_valid(_delivery):
		_delivery.queue_free()
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UiStyle.parchment_box(18.0, "parch_wide"))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.anchor_left = 0.5
	p.anchor_right = 0.5
	p.offset_left = -300
	p.offset_right = 300
	p.offset_top = 112
	var v := VBoxContainer.new()
	p.add_child(v)
	for line: Array in [[title, 20, UiStyle.INK], [news, 14, UiStyle.INK_SOFT]]:
		var l := _ink(line[0], line[1], line[2])
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(l)
	add_child(p)
	_delivery = p
	var tw := p.create_tween()
	tw.tween_interval(8.0)
	tw.tween_property(p, "modulate:a", 0.0, 0.8)
	tw.tween_callback(p.queue_free)

# ---- the mail-order catalogue ------------------------------------------------------------------------------------------------------

var _supplies: Control = null
var _supplies_orders := false
var _confirming := ""

func close_supplies() -> void:
	if _supplies != null:
		_supplies.queue_free()
		_supplies = null
	_order_box = null
	_confirming = ""
	_receipt_t = 0.0

## The catalogue (every kit, its state, and ordering), or just the orders on their way.
func show_supplies(orders_only: bool = false) -> void:
	close_supplies()
	_supplies_orders = orders_only
	Sound.play("page", -4.0)
	_build_supplies()

const STATUS_GREEN := Color(0.17, 0.34, 0.12)
const STATUS_MUTED := Color(0.46, 0.34, 0.22)
const STATUS_RED := Color(0.56, 0.15, 0.09)

func _build_supplies() -> void:
	var dim := ColorRect.new()                               ## the shop dims behind the page; clicks stop here
	dim.color = Color(0, 0, 0, 0.55)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	_supplies = dim
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var left := 0.0                                          ## in the middle of the screen; only if the tutorial's note would be covered does it move over, and only that far
	var vw := get_viewport_rect().size.x
	var wide := minf(820.0, vw - 40.0)
	if game.tutor.active() and game.tutor.tag == "tour":
		wide = clampf(vw - 2.0 * (game.tutor.left_rect().end.x + 8.0), 520.0, wide)      ## always centred: during the tour it is only a little narrower, clear of the note
	center.offset_left = left
	dim.add_child(center)
	var page := PanelContainer.new()
	page.name = "Page"
	page.add_theme_stylebox_override("panel", UiStyle.parchment_box(24.0, "parch_tall"))
	page.custom_minimum_size = Vector2(wide, 0)
	center.add_child(page)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	page.add_child(v)
	var head := HBoxContainer.new()
	var title := UiStyle.read_label("EQUIPMENT ORDERS" if _supplies_orders else "RESTORATION SUPPLIES", 26)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	var close := _page_button("Close", "paper", func() -> void:
		if not game.tutor.allows("catalogue_close"):
			return
		close_supplies()
		game._bench_shown = false)
	close.name = "CloseCatalogue"
	head.add_child(close)
	v.add_child(head)
	v.add_child(UiStyle.read_label("%s     In the till: $%d     Today: Day %d" % [Craft.SUPPLIER, game.money, game.day], 13, UiStyle.INK_SOFT))
	v.add_child(_rule())
	var scroll := ScrollContainer.new()                      ## on a short screen the list scrolls; the text keeps its size
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(scroll)
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 6)
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(list)
	for k: Dictionary in Craft.KITS:
		var id: String = k["id"]
		var state: String = game.craft.status(id, game.money)
		if _supplies_orders and state != "transit":
			continue
		var row := HBoxContainer.new()
		row.name = "Kit_" + id
		row.add_theme_constant_override("separation", 14)
		var picture := TextureRect.new()
		picture.texture = load("res://assets/ui/kits/%s.png" % id) as Texture2D
		picture.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		picture.custom_minimum_size = Vector2(96, 72)
		picture.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(picture)
		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation", 0)
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col.add_child(UiStyle.read_label(k["name"], 26))
		var holds := UiStyle.read_label(String(k["contents"]), 13, UiStyle.INK_SOFT.darkened(0.2))
		holds.custom_minimum_size = Vector2(maxf(200.0, wide - 390.0), 0)
		col.add_child(holds)
		var line := ""
		var tint := STATUS_GREEN
		match state:
			"delivered":
				line = "Delivered."
			"transit":
				line = "On its way: Day %d." % game.craft.order_of(id)["arrives"]
			"locked":
				line = "Needs the %s first." % Craft.kit(k["needs"])["name"]
				tint = STATUS_MUTED
			"poor":
				line = "$%d short." % (int(k["price"]) - game.money)
				tint = STATUS_RED
			_:
				line = "Would arrive Day %d." % (game.day + int(k["days"]))
				tint = UiStyle.INK
		var said := UiStyle.read_label(line, 13, tint)
		said.name = "Status"
		col.add_child(said)
		row.add_child(col)
		var side := VBoxContainer.new()                        ## the price, and under it the order button, in one column
		side.custom_minimum_size = Vector2(200, 0)
		side.alignment = BoxContainer.ALIGNMENT_CENTER
		side.add_theme_constant_override("separation", 4)
		var price := UiStyle.read_label("$%d" % k["price"], 26)
		price.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		side.add_child(price)
		if state == "available":
			var order := _page_button("Place order", "go", func() -> void: show_order(id))
			order.name = "Order_" + String(id)
			order.name = "Order_" + id
			side.add_child(order)
		row.add_child(side)
		list.add_child(row)
		list.add_child(_rule())
	if _supplies_orders and game.craft.orders.is_empty():
		list.add_child(UiStyle.read_label("Nothing on its way.", 26))
	_supplies_scroll = scroll
	_supplies_list = list

## True while the mail-order slip or its receipt lies over the catalogue.
func supplies_modal() -> bool:
	return _order_box != null and is_instance_valid(_order_box)

## A small slip over the page: the sheet itself, with the page behind it out of reach.
func _slip() -> VBoxContainer:
	var cover := ColorRect.new()
	cover.color = Color(0, 0, 0, 0.35)
	cover.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_supplies.add_child(cover)
	_order_box = cover
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cover.add_child(center)
	var slip := PanelContainer.new()
	slip.name = "Slip"
	slip.add_theme_stylebox_override("panel", UiStyle.parchment_box(24.0, "parch_tall"))
	slip.custom_minimum_size = Vector2(440, 0)
	center.add_child(slip)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	slip.add_child(v)
	_fit_slip.call_deferred(center, slip)
	return v

## A slip taller than the screen (a phone on its side) is drawn smaller, so its last button shows. (A container puts its child's
## scale back to 1: the holder is scaled, over a larger area, so the slip stays in the middle.)
func _fit_slip(center: Control, slip: Control) -> void:
	await get_tree().process_frame
	if not is_instance_valid(slip):
		return
	var room := get_viewport_rect().size - Vector2(16, 16)
	var f := minf(1.0, room.y / maxf(slip.size.y, 1.0))
	if f >= 1.0:
		return
	var area := get_viewport_rect().size
	center.set_anchors_preset(Control.PRESET_TOP_LEFT)
	center.position = Vector2.ZERO
	center.size = area / f
	center.scale = Vector2(f, f)

func _drop_slip() -> void:
	if supplies_modal():
		_order_box.get_parent().remove_child(_order_box)
		_order_box.queue_free()
	_order_box = null
	_confirming = ""
	_receipt_t = 0.0

## The mail order for `id`, to confirm or cancel. Nothing is paid or ordered until it is confirmed.
func show_order(id: String) -> void:
	if _supplies == null or supplies_modal() or game.craft.status(id, game.money) != "available" or not game.tutor.allows("order"):
		return
	_confirming = id
	Sound.play("page", -6.0)
	var k := Craft.kit(id)
	var v := _slip()
	var title := UiStyle.read_label("MAIL ORDER", 26)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(title)
	var from := UiStyle.read_label(Craft.SUPPLIER, 13, UiStyle.INK_SOFT)
	from.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(from)
	v.add_child(_rule())
	v.add_child(UiStyle.read_label(k["name"], 26))
	for pair: Array in [["Order total", "$%d" % k["price"]], ["Cash available", "$%d" % game.money],
			["Remaining cash", "$%d" % (game.money - int(k["price"]))], ["Expected delivery", "Day %d" % (game.day + int(k["days"]))]]:
		var row := HBoxContainer.new()
		var name := UiStyle.read_label(pair[0], 13)
		name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(name)
		var value := UiStyle.text_label(pair[1], 26, UiStyle.INK)
		value.name = String(pair[0]).replace(" ", "")
		row.add_child(value)
		v.add_child(row)
	v.add_child(_rule())
	var due: int = game.next_rent_day(game.day)
	var note := UiStyle.read_label(game.rent_note(int(k["price"])), 13, STATUS_RED if game.money - int(k["price"]) < game.rent_for(due) else UiStyle.INK_SOFT)
	note.custom_minimum_size = Vector2(390, 0)
	v.add_child(note)
	var confirm := _page_button("Confirm order", "go", func() -> void: _confirm_order(id))
	confirm.name = "Confirm"
	confirm.custom_minimum_size = Vector2(0, 40)
	confirm.disabled = true                                  ## (a double click on "Place order" can't fall through to it)
	get_tree().create_timer(0.35).timeout.connect(func() -> void:
		if is_instance_valid(confirm):
			confirm.disabled = false)
	v.add_child(confirm)
	var cancel := _page_button("Cancel", "paper", func() -> void: _drop_slip())
	cancel.name = "Cancel"
	v.add_child(cancel)

## Confirmed: ordered (if it still can be) once, and the receipt for a moment.
func _confirm_order(id: String) -> void:
	if _confirming != id:                                    ## already dealt with
		return
	_confirming = ""
	if not game.order_kit(id):                               ## (the money or the kit before it no longer there)
		_drop_slip()
		_redraw_supplies()
		return
	var arrives: int = game.craft.order_of(id)["arrives"]
	_redraw_supplies()
	var v := _slip()
	var done := UiStyle.read_label("Order placed.", 26)
	done.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(done)
	var when := UiStyle.read_label("Your equipment will arrive on Day %d." % arrives, 26)
	when.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	when.custom_minimum_size = Vector2(390, 0)
	v.add_child(when)
	var close := _page_button("Close", "paper", func() -> void: _drop_slip())
	close.name = "ReceiptClose"
	v.add_child(close)
	_receipt_t = 3.5

var _order_box: Control
var _receipt_t := 0.0
var _supplies_scroll: ScrollContainer
var _supplies_list: VBoxContainer
func _fit_supplies() -> void:
	if _supplies != null and is_instance_valid(_supplies_scroll):
		_supplies_scroll.custom_minimum_size.y = minf(_supplies_list.get_combined_minimum_size().y, get_viewport_rect().size.y - 160.0)
	if _receipt_t > 0.0:                                     ## the receipt puts itself away
		_receipt_t -= get_process_delta_time()
		if _receipt_t <= 0.0:
			_drop_slip()

func _redraw_supplies() -> void:
	if _supplies != null:
		_order_box = null
		_supplies.queue_free()
		_supplies = null
		_build_supplies()

func _page_button(text: String, kind: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	UiStyle.style_button(b, kind, 13)
	b.pressed.connect(cb)
	return b

## The first-use card of a tool, shown the first time it is picked up: its picture, name, what it is for, how to use it, and the mouse
## button to use. It sits at the left, clear of the piece and the tools, and goes (smoothly) once the tool has been used on the piece,
## or when another is taken up, or when skipped. Nothing waits on it.
var _tool_card: PanelContainer
var _tool_card_kind := ""
var _tool_card_alpha := 0.0
var _tool_card_going := -1.0               ## >= 0: the tool has been used; the card stays this many seconds more, then fades
func show_tool_card(kind: String) -> void:
	if not Craft.CARDS.has(kind):
		return
	if _tool_card == null:
		_tool_card = PanelContainer.new()
		_tool_card.name = "ToolCard"
		_tool_card.add_theme_stylebox_override("panel", UiStyle.parchment_box(14.0, "parch_tall"))
		_tool_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_tool_card.modulate.a = 0.0
		add_child(_tool_card)
	_tool_card_kind = kind
	_tool_card_going = -1.0
	for c in _tool_card.get_children():
		c.queue_free()
	var card: Array = Craft.CARDS[kind]
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 5)
	var pic := TextureRect.new()
	pic.texture = load("res://assets/ui/toolcards/%s.png" % kind) as Texture2D
	pic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	pic.custom_minimum_size = Vector2(190, 140)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(pic)
	var title := _ink(String(card[0]), 18)
	title.add_theme_font_override("font", UiStyle.ui_font())
	v.add_child(title)
	var what := _ink(String(card[1]), 13, UiStyle.INK_SOFT)
	what.add_theme_font_override("font", UiStyle.ui_font())
	what.custom_minimum_size.x = 200
	v.add_child(what)
	var how := HBoxContainer.new()
	var mouse := TextureRect.new()
	mouse.texture = load("res://assets/ui/tutorial/mouse_left.png") as Texture2D
	mouse.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	mouse.custom_minimum_size = Vector2(26, 34)
	mouse.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	mouse.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	mouse.mouse_filter = Control.MOUSE_FILTER_IGNORE
	how.add_child(mouse)
	var line := _ink(String(card[2]), 13)
	line.add_theme_font_override("font", UiStyle.ui_font())
	line.custom_minimum_size.x = 168
	how.add_child(line)
	v.add_child(how)
	var skip := _page_button("Skip", "paper", func() -> void: game.skip_tool_card(kind))
	skip.size_flags_horizontal = Control.SIZE_SHRINK_END
	v.add_child(skip)
	_tool_card.add_child(v)
	_tool_card.reset_size()

func hide_tool_card() -> void:
	_tool_card_kind = ""
	_tool_card_going = -1.0

## The tool has done its work on the piece: the card stays a moment (so it can be read), then fades.
func tool_card_used(kind: String) -> void:
	if kind == _tool_card_kind and _tool_card_going < 0.0:
		_tool_card_going = 1.6

func _frame_tool_card(delta: float) -> void:
	if _tool_card == null:
		return
	if _tool_card_going >= 0.0:
		_tool_card_going -= delta
		if _tool_card_going <= 0.0:
			hide_tool_card()
	var want := 1.0 if _tool_card_kind != "" and game.restoring and not game._finishing else 0.0
	_tool_card_alpha = move_toward(_tool_card_alpha, want, delta * 3.0)
	_tool_card.modulate.a = _tool_card_alpha
	_tool_card.visible = _tool_card_alpha > 0.0
	if _tool_card.visible:
		_tool_card.mouse_filter = Control.MOUSE_FILTER_STOP if _tool_card_kind != "" else Control.MOUSE_FILTER_IGNORE
		_tool_card.reset_size()
		var top := _slip_top() + (110.0 if bench_progress >= 0.0 else 0.0)
		_tool_card.position = Vector2(24.0, minf(top, get_viewport_rect().size.y - _tool_card.size.y - 60.0)).round()

## While a piece is on the bench.
func show_restore_actions() -> void:
	hide_actions()
	actions_owner = "restore"
	_action("Put it back", func() -> void: game.stop_restore(), "stop")

var bench_progress := -1.0                 ## 0..1 while a piece is being cleaned, -1 otherwise
var repair_progress := -1.0                ## 0..1 while there is a repair the tools can carry on, -1 otherwise

## The shop's hours and what's waiting for you, along the top: shut for a while or reopen, close for the day, finish the day; and
## under the till, the caller on the step (with the seconds they'll still wait) or the job you set aside.
var _hours_row: HBoxContainer
var _hours_a: Button
var _hours_b: Button
var _notice: Button
var _status := {}
var _bench_prompt: Button
func update_status(st: Dictionary) -> void:
	if _hours_row == null:
		_hours_row = HBoxContainer.new()
		_hours_row.offset_left = 26                         ## under the day's plate, clear of the money and the shelf count
		_hours_row.offset_top = 66
		_hours_row.add_theme_constant_override("separation", 6)
		add_child(_hours_row)
		_hours_a = _status_button(_hours_row, "paper")
		_hours_a.pressed.connect(func() -> void: game.set_hours("paused" if _status.get("hours") == "open" else "open"))
		_hours_b = _status_button(_hours_row, "paper")
		_hours_b.pressed.connect(func() -> void:
			if _status.get("hours") == "closed":
				game.finish_day()
			else:
				game.set_hours("closed"))
		_notice = _status_button(self, "go")
		_notice.anchor_left = 1.0
		_notice.anchor_right = 1.0
		_notice.grow_horizontal = Control.GROW_DIRECTION_BEGIN
		_notice.offset_right = -24
		_notice.offset_left = -24
		_notice.offset_top = 70
		_notice.pressed.connect(func() -> void:
			if int(_status.get("door", -1)) >= 0:
				game.answer_door()
			else:
				game.resume_restore())
	_status = st
	var on: bool = st["show"] and not cinema and _ledger == null and _supplies == null and (_summary == null or not is_instance_valid(_summary))
	var hours := String(st["hours"])
	_hours_row.visible = on and bool(st["can_change"])   ## (out of the way while someone is being seen to)
	_hours_a.visible = hours != "closed"
	_hours_a.text = "Close a while" if hours == "open" else "Reopen"
	_hours_b.text = "Finish the day" if hours == "closed" else "Close for today"
	if _bench_prompt == null:
		_bench_prompt = _status_button(self, "go")
		_bench_prompt.anchor_left = 0.5
		_bench_prompt.anchor_right = 0.5
		_bench_prompt.anchor_top = 1.0
		_bench_prompt.anchor_bottom = 1.0
		_bench_prompt.grow_horizontal = Control.GROW_DIRECTION_BOTH
		_bench_prompt.offset_top = -64
		_bench_prompt.offset_bottom = -26
		_bench_prompt.text = "Work at the bench"
		_bench_prompt.pressed.connect(func() -> void: game.to_bench())
	_bench_prompt.visible = on and bool(st.get("bench_prompt", false))
	_bench_prompt.text = "Work at the bench" if st.get("bench_ready", true) else "Go to the workbench"
	var door := int(st["door"])
	var resume := String(st["resume"])
	_notice.visible = on and (door >= 0 or resume != "")
	_notice.text = ("Someone at the door  %ds" if Touch.on else "Someone at the door: check (C)  %ds") % door if door >= 0 else "Resume the %s" % resume.to_lower()
	var wide := ceilf(_notice.get_combined_minimum_size().x)      ## as wide as what it says now (it kept an earlier, shorter width)
	_notice.offset_right = -24.0
	_notice.offset_left = -24.0 - wide

func _status_button(into: Node, kind: String) -> Button:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(0, 34)
	UiStyle.style_button(b, kind, 13)
	into.add_child(b)
	return b

## The bench's tools, a slim bar along the bottom while a piece is on the bench: only those delivered, the one in hand lit, each with
## its number key.
var _tools: HBoxContainer
func show_tools(kinds: Array, held: String, owned: Array = []) -> void:
	if _tools == null:
		_tools = HBoxContainer.new()
		_tools.anchor_left = 0.5
		_tools.anchor_right = 0.5
		_tools.anchor_top = 1.0
		_tools.anchor_bottom = 1.0
		_tools.offset_top = -48
		_tools.offset_bottom = -12
		_tools.grow_horizontal = Control.GROW_DIRECTION_BOTH
		_tools.add_theme_constant_override("separation", 6)
		add_child(_tools)
	for c in _tools.get_children():
		_tools.remove_child(c)
		c.queue_free()
	for i in kinds.size():
		var kind: String = kinds[i]
		if not kind in owned:
			continue                                     ## only what has arrived (its key stays its place in the set of six)
		var b := Button.new()
		b.text = "%d %s" % [i + 1, BenchTools.INFO[kind]["short"]]
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(0, 36)
		b.tooltip_text = String(BenchTools.INFO[kind]["name"])
		UiStyle.style_button(b, "go" if kind == held else "paper", 13)
		b.pressed.connect(func() -> void: game.choose_tool(kind))
		_tools.add_child(b)
	_tools.visible = true

func hide_tools() -> void:
	if _tools != null:
		_tools.visible = false

## The bench's appraisal, a parchment card on the right while a piece is on the bench: what you thought it was worth when you bought it,
## what it's worth now and once it's done (your estimate, from what you've found), and its condition, line by line (Condition.appraisal).
var _appraisal: PanelContainer
var _appraisal_rows: GridContainer
func show_appraisal(lines: Array) -> void:
	if _appraisal == null:
		_appraisal = PanelContainer.new()
		_appraisal.add_theme_stylebox_override("panel", UiStyle.parchment_box(14.0))
		_appraisal.anchor_left = 1.0
		_appraisal.anchor_right = 1.0
		_appraisal.offset_left = -372
		_appraisal.offset_right = -18
		_appraisal.offset_top = 112                    ## under its own tab
		_appraisal.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var box := VBoxContainer.new()
		box.add_theme_constant_override("separation", 6)
		_appraisal.add_child(box)
		var title := Label.new()
		title.text = "Appraisal"
		title.add_theme_font_size_override("font_size", UiStyle.px(15))
		title.add_theme_color_override("font_color", UiStyle.INK)
		box.add_child(title)
		_appraisal_rows = GridContainer.new()
		_appraisal_rows.columns = 2
		_appraisal_rows.add_theme_constant_override("h_separation", 10)
		_appraisal_rows.add_theme_constant_override("v_separation", 3)
		box.add_child(_appraisal_rows)
		add_child(_appraisal)
	for c in _appraisal_rows.get_children():
		_appraisal_rows.remove_child(c)
		c.queue_free()
	for row: Array in lines:
		for i in 2:
			var l := Label.new()
			l.text = String(row[i])
			l.add_theme_font_size_override("font_size", UiStyle.px(12))
			l.add_theme_color_override("font_color", Color(UiStyle.INK, 0.7) if i == 0 else UiStyle.INK)
			if i == 1:
				l.custom_minimum_size = Vector2(228, 0)
				l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			_appraisal_rows.add_child(l)
	if _appraisal_tab == null:
		_appraisal_tab = _status_button(self, "paper")
		_appraisal_tab.anchor_left = 1.0
		_appraisal_tab.anchor_right = 1.0
		_appraisal_tab.grow_horizontal = Control.GROW_DIRECTION_BEGIN
		_appraisal_tab.offset_left = -18
		_appraisal_tab.offset_right = -18
		_appraisal_tab.offset_top = 70
		_appraisal_tab.pressed.connect(toggle_appraisal)
	_appraisal_tab.visible = true
	_appraisal_tab.text = "Appraisal %s (I)" % ("-" if appraisal_open else "+")
	_appraisal.visible = appraisal_open
	_appraisal.reset_size()

var appraisal_open := false                ## the bench's detailed appraisal, folded away until asked for
var _appraisal_tab: Button
func toggle_appraisal() -> void:
	if _appraisal == null or _appraisal_tab == null or not _appraisal_tab.visible:
		return
	appraisal_open = not appraisal_open
	_appraisal.visible = appraisal_open
	_appraisal_tab.text = "Appraisal %s (I)" % ("-" if appraisal_open else "+")
	_appraisal.reset_size()

## While a piece is on the bench: one slim strip above the tools. What to do now, how far the repair has got, and the buttons that
## belong to this moment (the step's own button, "Show me", the catalogue when nothing more can be done).
var _guide: PanelContainer
var _guide_task: Label
var _guide_note: Label
var _guide_button: Button
var _guide_show: Button
var _guide_shop: Button
var _guide_cb: Callable
func _build_guide() -> void:
	_guide = PanelContainer.new()
	_guide.add_theme_stylebox_override("panel", UiStyle.parchment_box(16.0))
	_guide.anchor_left = 0.0
	_guide.anchor_right = 0.0
	_guide.anchor_top = 1.0
	_guide.anchor_bottom = 1.0
	_guide.offset_left = 24
	_guide.offset_right = 24 + 300
	_guide.offset_bottom = -24
	if Touch.small_screen():                                ## a phone: above its row of buttons, small
		_guide.offset_left = 12
		_guide.offset_right = 12 + 250
		_guide.offset_bottom = -58
	_guide.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_guide.visible = false
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	_guide.add_child(col)
	var title := UiStyle.read_label("To do", 13, UiStyle.INK_SOFT)
	title.autowrap_mode = TextServer.AUTOWRAP_OFF
	title.visible = false                                    ## (no check list: Expert Insight shows what is left, and the percentages say there is more to do)
	col.add_child(title)
	_guide_rows = VBoxContainer.new()
	_guide_rows.add_theme_constant_override("separation", 5)
	_guide_rows.visible = false
	col.add_child(_guide_rows)
	_guide_task = _guide_label(col, 13, UiStyle.INK)         ## (the one-line instruction is kept for tests and screen readers, but the list says it)
	_guide_task.visible = false
	_guide_note = _guide_label(col, 11, UiStyle.INK_SOFT)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	col.add_child(row)
	_guide_button = _status_button(row, "go")
	_guide_button.pressed.connect(func() -> void:
		if _guide_cb.is_valid():
			_guide_cb.call())
	_guide_show = _status_button(row, "paper")
	_guide_show.text = "Show me (H)"
	_guide_show.pressed.connect(func() -> void: game.bench_show())
	_guide_shop = _status_button(row, "paper")
	_guide_shop.text = "Catalogue"
	_guide_shop.pressed.connect(func() -> void: game.open_catalogue())
	for b: Button in [_guide_button, _guide_show, _guide_shop]:
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		b.visible = false
	add_child(_guide)

var _guide_rows: VBoxContainer
var _guide_sig := ""
## The check list: a square to tick and a line for each thing to do, the next one in dark ink.
func _frame_checklist() -> void:
	if _guide == null or not _guide.visible or _guide_rows == null:
		return
	## The card shows only what needs a button or a cost note; with neither it is not there at all.
	var used: bool = _guide_button.visible or _guide_shop.visible or _guide_show.visible or _guide_note.visible
	_guide.modulate.a = 1.0 if used else 0.0
	_guide.mouse_filter = Control.MOUSE_FILTER_STOP if used else Control.MOUSE_FILTER_IGNORE
	_guide.offset_top = _guide.offset_bottom - _guide.get_combined_minimum_size().y      ## (it stands on the corner and grows upward)
	if true:
		return
	var rows: Array = game.bench_checklist()
	var sig := str(rows)
	if sig == _guide_sig:
		return
	_guide_sig = sig
	for c in _guide_rows.get_children():
		c.queue_free()
		_guide_rows.remove_child(c)
	for r: Array in rows:
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 8)
		var box := Panel.new()
		box.custom_minimum_size = Vector2(14, 14)
		box.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.3, 0.55, 0.28) if int(r[1]) == 2 else Color(0.98, 0.94, 0.86, 0.6)
		sb.border_color = UiStyle.INK
		sb.set_border_width_all(2)
		box.add_theme_stylebox_override("panel", sb)
		line.add_child(box)
		var t := UiStyle.read_label(String(r[0]), 13, UiStyle.INK if int(r[1]) == 1 else UiStyle.INK_SOFT)
		t.custom_minimum_size = Vector2(240, 0)
		t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if int(r[1]) == 2:
			t.modulate = Color(1, 1, 1, 0.6)
		line.add_child(t)
		_guide_rows.add_child(line)

func show_repair(note: String, button_text: String, cb: Callable, stuck := false) -> void:
	if _guide == null:
		_build_guide()
	_guide_cb = cb
	_guide_button.text = button_text
	_guide_button.visible = button_text != ""
	_guide_shop.visible = stuck
	_guide_show.visible = false
	_guide_note.text = note
	_guide_note.visible = note.contains("Next uses")          ## (the list shows what is done: only the cost is said here)
	_guide.offset_top = _guide.offset_bottom

func hide_repair() -> void:
	if _guide_button != null:
		_guide_button.visible = false

## What to do now (kept up to date every frame while a piece is on the bench).
func show_guide(task: String) -> void:
	if _guide == null:
		_build_guide()
	if game.tutor.active() or task == "":                   ## (one instruction at a time)
		_guide.visible = false
		return
	if _guide_task.text != task or not _guide.visible:
		_guide_task.text = task
		_guide.visible = true
		_guide_sig = ""
		_guide.offset_top = _guide.offset_bottom             ## (it grows upward to fit)

func _guide_label(box: VBoxContainer, px: int, col: Color) -> Label:
	var l := Label.new()
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(540, 0)
	l.add_theme_font_size_override("font_size", UiStyle.px(px))
	l.add_theme_color_override("font_color", col)
	box.add_child(l)
	return l

func hide_guide() -> void:
	if _guide != null:
		_guide.visible = false

func hide_appraisal() -> void:
	if _appraisal != null:
		_appraisal.visible = false
	if _appraisal_tab != null:
		_appraisal_tab.visible = false

## What you could say to whoever is at the counter: up to three things, numbered, each once a visit. Saying nothing is always fine.
func show_choices() -> void:
	hide_choices()
	var n := 0
	var phone := Touch.phone
	_q_slots = []
	for e: Dictionary in game.talk_choices():
		n += 1
		var slot := String(e["slot"])
		_q_slots.append(slot)
		var b := Button.new()
		b.name = "Ask_" + slot
		if phone:                                            ## a phone: in the buttons' place, at their width, in smaller words
			b.text = wrap_text(String(e["player_say"]), _phone_w() - 44.0, _phone_px())
		else:
			b.text = wrap_text("%d   %s" % [n, String(e["player_say"])], CHOICES_W - 44.0, UiStyle.px(18))
		b.alignment = HORIZONTAL_ALIGNMENT_CENTER
		## (no autowrap on the button: Godot measures an autowrapped button's height at whatever width it has while hidden, one letter
		## to a line, and keeps it; the lines are broken here instead, so its height is simply that of its text)
		b.custom_minimum_size = Vector2(0, 40)
		b.size_flags_vertical = Control.SIZE_SHRINK_END
		b.focus_mode = Control.FOCUS_NONE                    ## Space turns the speech page, never presses a choice
		UiStyle.style_button(b, "paper", 18)
		if phone:
			b.add_theme_font_size_override("font_size", _phone_px())
		b.pressed.connect(func() -> void: game.talk(slot))
		_choices.add_child(b)
	if phone and n > 0:                                      ## and a way back to the deal's buttons
		var back := Button.new()
		back.name = "Back"
		back.text = "Back"
		back.focus_mode = Control.FOCUS_NONE
		back.custom_minimum_size = Vector2(0, 40)
		UiStyle.style_button(back, "dark", 18)
		back.add_theme_font_size_override("font_size", _phone_px())
		back.pressed.connect(func() -> void: _q_shut.append_array(_q_slots))
		_choices.add_child(back)
		if game.tutor.active():                                  ## the tutorial is pointing at the deal's buttons: the questions wait
			_q_shut.append_array(_q_slots)
	_choices.visible = n > 0
	_choices_wanted = n > 0
	_fit_choices()

var _insight: PanelContainer              ## Expert Insight's note, at the left edge
var _insight_text: Label
var _insight_k := 0.0                     ## 0 away .. 1 in place
const INSIGHT_W := 270.0

func _build_insight() -> void:
	_insight = PanelContainer.new()
	_insight.add_theme_stylebox_override("panel", UiStyle.parchment_box(16.0))
	_insight.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_insight.visible = false
	_insight.anchor_top = 0.5
	_insight.anchor_bottom = 0.5
	add_child(_insight)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	_insight.add_child(v)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	v.add_child(head)
	var icon := TextureRect.new()
	icon.texture = load("res://assets/ui/tutorial/eye.png") as Texture2D
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.custom_minimum_size = icon.texture.get_size() * 2.0
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	head.add_child(icon)
	var title := _ink("Expert Insight (V)", 13, UiStyle.INK_SOFT)
	title.autowrap_mode = TextServer.AUTOWRAP_OFF             ## (wrapped, it was measured at no width: a letter to a line)
	head.add_child(title)
	_insight_text = _ink("", 13)
	_insight_text.autowrap_mode = TextServer.AUTOWRAP_OFF
	v.add_child(_insight_text)

## Slides the note in while the eye is on and there's a thought, and keeps it wholly left of the piece: if the piece reaches that
## far across (brought close), the note draws back to the edge.
func _frame_insight(delta: float) -> void:
	if _insight == null:
		_build_insight()
	var on: bool = game.eye_on and game.state == "inspect" and game.eye != null and game.eye.thought != ""
	if on:
		var said := wrap_text(game.eye.thought, INSIGHT_W - 40.0, UiStyle.px(13))
		if _insight_text.text != said:
			_insight_text.text = said
			_insight.reset_size()
	_insight_k = move_toward(_insight_k, 1.0 if on else 0.0, delta * 5.0)
	_insight.visible = _insight_k > 0.0
	if not _insight.visible:
		return
	var w := maxf(INSIGHT_W, _insight.get_combined_minimum_size().x)
	var room := w + 20.0
	if game.item_node != null and is_instance_valid(game.item_node):
		room = game.screen_rect_of(game.item_node).position.x - 12.0
	var gap := 116.0 if Touch.on else 0.0                    ## a touch screen: right of its buttons down the left
	room -= gap
	var show := clampf((room - 40.0) / (w - 20.0), 0.0, 1.0)      ## how much of it fits beside the piece
	var x := gap + lerpf(-w + 40.0, 20.0, show) - (1.0 - _insight_k) * w
	_insight.offset_left = x
	_insight.offset_right = x + w
	var h := _insight.get_combined_minimum_size().y
	_insight.offset_top = -h * 0.5 + 24.0
	_insight.offset_bottom = h * 0.5 + 24.0
	_insight.modulate.a = _insight_k * (1.0 if show > 0.5 else 0.6)

var _choices_wanted := false                ## there are things to say: shown once the line on screen has been read

## The column takes just the height of its buttons, from its foot up (a container grows to fit but never shrinks back by itself).
func _fit_choices() -> void:
	if Touch.phone:
		return                                               ## (a phone's are placed every frame: _phone_layout)
	_choices.offset_bottom = -14.0
	_choices.offset_top = -14.0 - _choices.get_combined_minimum_size().y

## `text` broken into lines no wider than `wide` in the game's font at `size`, between words.
static func wrap_text(text: String, wide: float, size: int) -> String:
	var font := UiStyle.ui_font()
	var lines: Array = []
	var line := ""
	for word: String in text.split(" "):
		var trial := word if line == "" else line + " " + word
		if line != "" and font.get_string_size(trial, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > wide:
			lines.append(line)
			line = word
		else:
			line = trial
	lines.append(line)
	return "\n".join(lines)

## Hides the speech box at once (a caller walks in from the porch: what the camera saw is no longer news).
func hide_speech() -> void:
	Sound.hush_voice()
	if _fade_tween != null and _fade_tween.is_valid():
		_fade_tween.kill()
	_speech.visible = false
	_tag_text = ""
	_pages.clear()
	_more.visible = false

func hide_choices() -> void:
	for c in _choices.get_children():
		_choices.remove_child(c)                              ## at once, so the next set is measured alone
		c.queue_free()
	_choices.visible = false
	_choices_wanted = false

## A buyer is here: show them one of the pieces they collect (what you paid, and what your appraisal says it could fetch, beside each), or nothing.
func show_present_choices(choices: Array) -> void:
	hide_actions()
	actions_owner = "present"
	for st: Dictionary in choices.slice(0, 6):
		var it: Dictionary = st["item"]
		var worth: Vector2i = game.value_range(it)              ## (as far as your findings go: the same range the appraisal notes give)
		var range_text := "$%d" % worth.x if worth.x == worth.y else "$%d-$%d" % [worth.x, worth.y]
		var mark := " (asked for)" if game._asked_for(String(game.visitor.get("id", "")), it) else ""
		_action("%s%s: cost $%d, worth %s" % [String(it["name"]).capitalize(), mark, game.piece_cost(st), range_text.replace("-$", "-")], func() -> void:
			hide_actions()
			game.present(st))
	_action("Nothing for you today", func() -> void:
		hide_actions()
		game.sell_decline(), "stop")
	show_choices()

## Someone who came to sell, about to go: sell them something first?
func show_offer_start() -> void:
	hide_actions()
	actions_owner = "buyer"
	_action("Offer something", func() -> void: game.offer_choose(), "go")
	_action("Goodbye", func() -> void: game.offer_end(), "stop")

func show_offer_pieces(pieces: Array) -> void:
	hide_actions()
	actions_owner = "buyer"
	for st: Dictionary in pieces.slice(0, 6):
		_action(String(st["item"]["name"]), func() -> void: game.offer_piece(st), "paper")
	_action("Goodbye", func() -> void: game.offer_end(), "stop")

## A townsperson's price for a piece off your shelves: what it makes you over what you paid, and (once) asking for more.
func show_offer_price(price: int, paid: int, can_ask: bool) -> void:
	hide_actions()
	actions_owner = "buyer"
	var gain := price - paid
	var note := ("profit $%d" % gain) if gain >= 0 else ("a loss of $%d" % -gain)
	_action("Sell for $%d (%s)" % [price, note], func() -> void: game.offer_accept(), "go")
	if can_ask:
		_action("Ask for more", func() -> void: game.offer_more())
	_action("Keep it", func() -> void: game.offer_end(), "stop")

func show_buyer_actions(price: int) -> void:
	hide_actions()
	actions_owner = "buyer"
	for t: Array in game.tactics():                          ## the arguments for a better price, each once
		var kind := String(t[0])
		_action(String(t[1]), func() -> void: game.use_tactic(kind), "paper")
	var net: int = price - game.piece_cost(game.visitor["deal"])
	_action("Sell for $%d (%s$%d)" % [price, "+" if net >= 0 else "-", absi(net)], func() -> void: game.sell_accept(), "go")
	_action("Ask for more", func() -> void: game.sell_push())
	_action("Not for sale", func() -> void: game.sell_decline(), "stop")
	show_choices()

func show_inspect(item: Dictionary) -> void:
	for c in _actions.get_children():
		c.queue_free()
	_haggle.visible = false
	_inspect.visible = true
	var lv: Living = game._living()
	var controls := "Drag to turn · Tap to examine" if Touch.on else "Left-drag to turn · Click to examine"
	if lv != null and (lv.has_hinges() or lv.has_key()):
		controls += "\nHold a moving part to use it" if Touch.on else "\nRight-click a moving part to use it"
	_hint_label.text = controls
	_hint.visible = false                                    ## (the tutorial teaches the controls: no strip of them over the counter)
	refresh_inspect(item)

## A finding's one heading: what kind of thing was noticed.
static func _finding_title(c: Dictionary) -> String:
	var kind := Expert.category(c)
	if c.get("fake", false):
		return "Doubtful: %s" % kind.to_lower()
	if c.get("damage", false):
		return "Damaged mechanism" if kind == "Mechanism" else "Damage"
	return kind

var _price_pulse: Tween

func highlight_estimate() -> void:
	if _price_pulse != null:
		_price_pulse.kill()
	_estimate.modulate = Color.WHITE
	_estimate.add_theme_color_override("font_color", Color(0.14, 0.40, 0.17))
	_price_pulse = create_tween()
	_price_pulse.tween_interval(0.85)
	_price_pulse.tween_callback(func() -> void: _estimate.add_theme_color_override("font_color", UiStyle.INK))

func refresh_inspect(item: Dictionary) -> void:
	_notes_title.text = String(item["name"])
	for c in _clues.get_children():
		_clues.remove_child(c)
		c.queue_free()
	if Condition.TRYABLE.has(item.get("kind", "")):          ## whether it works is part of what it is worth
		var how := Condition.working(item)
		var lines: Array = [how[1]]
		if String(how[2] if how.size() > 2 else "") != "":
			lines.append(how[2])
		var row := _note_row(how[0] if how[0] != "" else null, "Mechanical condition", lines)
		_clues.add_child(row)
	if item["found"].is_empty():
		_clues.add_child(_note_row(null, "", ["Nothing noted yet. Turn it over and look closely."]))
	var condition: Array = []                                ## the knocks and breakages together, under one heading
	for cl: Dictionary in item["clues"]:
		if not cl["id"] in item["found"]:
			continue
		if cl.get("damage", false) and not cl.get("fake", false):
			condition.append(String(cl["text"]))
		else:
			_clues.add_child(_note_row("bad" if cl.get("fake", false) else "good", _finding_title(cl), [String(cl["text"])]))
	if not condition.is_empty():
		_clues.add_child(_note_row("warn", "Condition", condition))
	var est := Items.estimate(item)
	_estimate.text = "Value: $%d - $%d" % [int(est.x), int(est.y)]
	_asking.text = "Asking: $%d" % int(game.ask)

## One entry on the sheet: its badge, its heading, what was seen.
func _note_row(badge: Variant, title: String, lines: Array) -> Control:
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 0)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if title != "":
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		if badge != null:
			var mark := Mark.new(String(badge))
			mark.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			row.add_child(mark)
		var head := UiStyle.read_label(title, 19)
		head.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(head)
		col.add_child(row)
	for line: String in lines:
		var detail := UiStyle.read_label(line, 17, UiStyle.INK_SOFT.darkened(0.15))
		detail.custom_minimum_size = Vector2(NOTES_W - 60.0, 0)
		col.add_child(detail)
	return col

var _keep_offer := false                   ## the card was put away while they answered: when it comes back, the offer you had is still there
func hide_haggle_card() -> void:
	_keep_offer = true
	_haggle.visible = false

func show_haggle(item: Dictionary, ask: int, patience: int) -> void:
	for c in _actions.get_children():
		c.queue_free()
	var again := _haggle.visible or _keep_offer                          ## shown again after their counter: keep the offer you had, not a fresh lowball
	_inspect.visible = false
	_hint.visible = false
	_haggle.visible = true
	var est := Items.estimate(item)
	_neg_item.text = String(item["name"])
	_neg_line.text = "Asking $%d      Your estimate $%d - $%d" % [ask, int(est.x), int(est.y)]
	for k in _pips.size():
		(_pips[k] as TextureRect).texture = UiStyle.ui_tex("pip_full" if k < patience else "pip_empty")
	for c in _tactic_row.get_children():
		c.queue_free()
	for t: Array in game.tactics():
		var kind := String(t[0])
		var b := Button.new()
		b.name = "Tactic_" + kind
		b.text = String(t[1]) + game.mood_note(kind)
		b.focus_mode = Control.FOCUS_NONE
		UiStyle.style_button(b, "paper", 13)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART     ## a long line wraps inside the card instead of pushing it wider
		b.custom_minimum_size = Vector2(300.0, 0)
		b.pressed.connect(func() -> void: game.use_tactic(kind))
		_tactic_row.add_child(b)
	if game.can_confront():                                  ## the tell found: you can say so from here too
		var call_out := Button.new()
		call_out.name = "CallOut"
		call_out.text = "\"This is a copy.\""
		call_out.focus_mode = Control.FOCUS_NONE
		UiStyle.style_button(call_out, "dark", 13)
		call_out.custom_minimum_size = Vector2(300.0, 0)
		call_out.pressed.connect(func() -> void: game.confront())
		_tactic_row.add_child(call_out)
	_tactic_row.visible = _tactic_row.get_children().any(func(n: Node) -> bool: return not n.is_queued_for_deletion())
	hide_choices()                                           ## haggling: the arguments are here instead
	## The arrows go in fives and tens; a typed offer can be any amount. Never above the ask (past it, you pay the ask anyway) nor the cash in the till.
	_offer_max = maxi(1, int(minf(ceilf(float(ask) / 5.0) * 5.0, float(game.money))))
	_set_offer(_offer if again else maxi(5, roundi(minf(ask * 0.6, est.y) / 5.0) * 5))

func found_clue(c: Dictionary) -> void:
	Sound.play("pencil", -4.0)
	game.discovered(c)

func toast(text: String) -> void:
	if game.tutor != null and game.tutor.holds_door():
		return                                               ## the first morning: one instruction at a time
	if game.tutor != null and game.tutor.active() and game.tutor.tag == "bench" and not _vital(text):
		return                                               ## a bench lesson is on: no second voice, only a refusal is worth a slip
	_toast_text = Touch.words(text)
	_toast_t = 3.5

## A notice that says why something didn't happen (or can't): the only kind shown over a lesson.
static func _vital(text: String) -> bool:
	for w in ["don't have", "can't", "cannot", "full", "No ", "not enough", "unable"]:
		if text.contains(w):
			return true
	return false

## The hidden engraving, shown: what is written, where it is (a ring on the spot while the piece is on the bench), and what it
## does to the price. Stays until "Got it".
var _secret: Control
func secret_card(tex: Texture2D, dark: bool, where: String, meaning: String, worth: String, buyer: String, spot: Callable) -> void:
	if _secret != null and is_instance_valid(_secret):
		_secret.queue_free()
	var root := Control.new()
	root.name = "Secret"
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	_secret = root
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", UiStyle.parchment_box(18.0, "parch_tall"))
	root.add_child(card)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	card.add_child(v)
	var add := func(text: String, size: int, col: Color) -> void:
		var l := _line(text, size, col, HORIZONTAL_ALIGNMENT_CENTER)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size = Vector2(320, 0)
		v.add_child(l)
	add.call("HIDDEN WRITING", 30, UiStyle.INK)
	var art := TextureRect.new()
	art.texture = tex
	art.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	art.custom_minimum_size = Vector2(320, 140)
	if dark:
		var back := ColorRect.new()
		back.color = Color(0.16, 0.11, 0.09)
		back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		back.show_behind_parent = true
		art.add_child(back)
	v.add_child(art)
	add.call(where, 18, UiStyle.INK)
	add.call(meaning, 18, UiStyle.INK)
	add.call(worth, 20, GAINED)
	add.call(buyer, 18, UiStyle.INK)
	var ok := Button.new()
	ok.text = "Got it"
	ok.focus_mode = Control.FOCUS_NONE
	UiStyle.style_button(ok, "paper", 16)
	ok.pressed.connect(root.queue_free)
	v.add_child(ok)
	card.reset_size()
	card.position = Vector2(36, 110)
	if spot.is_valid():
		var ring := Control.new()
		ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ring.draw.connect(func() -> void: ring.draw_arc(Vector2.ZERO, 46.0, 0.0, TAU, 40, Color(1.0, 0.85, 0.35), 4.0))
		ring.position = Vector2(-200, -200)
		root.add_child(ring)
		var tw := ring.create_tween().set_loops()
		tw.tween_method(func(t: float) -> void:
			ring.position = spot.call()
			ring.scale = Vector2.ONE * (1.0 + 0.12 * sin(t * TAU)), 0.0, 1.0, 1.0)

## A rubber stamp slapped across the upper part of the screen: in big, a moment to read, gone. It never takes a click.
var _stamp: Control
func stamp(word: String, col: Color) -> void:
	if _stamp != null and is_instance_valid(_stamp):
		_stamp.queue_free()
	var card := PanelContainer.new()
	card.name = "Stamp"
	card.add_theme_stylebox_override("panel", UiStyle.parchment_box(18.0, "parch_wide"))
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(_line(word, 56, col, HORIZONTAL_ALIGNMENT_CENTER))
	card.get_child(0).mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(card)
	_stamp = card
	card.reset_size()
	var view := get_viewport().get_visible_rect().size
	card.position = Vector2((view.x - card.size.x) * 0.5, view.y * 0.16)
	card.pivot_offset = card.size * 0.5
	card.rotation = -0.09
	card.scale = Vector2.ONE * 2.2
	card.modulate.a = 0.0
	var tw := card.create_tween()
	tw.tween_property(card, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(card, "modulate:a", 1.0, 0.1)
	tw.tween_interval(1.3)
	tw.tween_property(card, "modulate:a", 0.0, 0.35)
	tw.tween_callback(card.queue_free)

func cash(delta: int) -> void:
	_cash_fx.append([delta, 1.6])

func bell() -> void:
	Sound.play("bell", -5.0)                              ## the brass bell on its spring over the door

# ---- the babble: nonsense syllables as a line is typed, pitched for who's talking --------------------------------------------------

var _babble_said := 0                       ## letters of the current page already voiced
var _babble_npc := ""                       ## whose voice ("": nobody talking: narration, the shop's own notes)
var _babble_text := ""                      ## the page being typed, for its pauses
var _babble_mood := ""
var mood := ""                              ## what kind of line comes next (main.gd sets it as it picks one)

## Who is speaking a page: a caller's id for their name (or the caller at the door), none for narration.
func _voice_for(who: String) -> String:
	if who == "":
		return ""
	for id: String in Sound.SPEECH:
		for book: Dictionary in [People.FOLK, People.PASSERS, People.ROBBERS, People.BUYERS, People.STORY]:
			if book.has(id) and who.begins_with(String(book[id]["name"]).split(",")[0]):
				return id
	if who == "Cal":
		return "drifter"
	if game != null and not game.visitor.is_empty():
		return String(game.visitor.get("id", ""))
	return ""

## A syllable every few letters as they land, at the speaker's own pace, with a breath at commas and full stops.
func _babble() -> void:
	if _babble_npc == "" or not speaking():
		return
	var typed := int((Time.get_ticks_msec() / 1000.0 - _hop._start) * _hop.rate)
	if typed < _babble_said + Sound.pace(_babble_npc) or typed >= _babble_text.length():
		return
	for back in 7:                                            ## just past a stop: quiet for a moment
		var i := typed - back
		if i >= 0 and (_babble_text[i] in ".?!…" or (back < 4 and _babble_text[i] in ",;:")):
			return
	_babble_said = typed
	var at_door: bool = game != null and game.state == "at_door"
	Sound.voice(_babble_npc, _babble_mood, -7.0 if at_door else 0.0)      ## through the porch speaker it's quieter

func show_tip(text: String, can_close: bool = false) -> void:
	_tip_text.text = text
	_tip_ok.visible = can_close                              ## a passing hint can be put away; the guided steps move on by themselves
	_tip.visible = true

func hide_tip() -> void:
	_tip.visible = false

func show_day_title(t: String, sub: String) -> void:
	_title.text = t
	_sub.text = sub
	var tw := create_tween()
	tw.tween_property(_title, "modulate:a", 1.0, 0.5)
	tw.parallel().tween_property(_sub, "modulate:a", 1.0, 0.5)
	tw.tween_interval(1.4)
	tw.tween_property(_title, "modulate:a", 0.0, 0.6)
	tw.parallel().tween_property(_sub, "modulate:a", 0.0, 0.6)

func show_summary(t: String, text: String, button: String, cb: Callable) -> void:
	hide_actions()
	_speech.visible = false
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var parts := PanelContainer.new()
	parts.add_theme_stylebox_override("panel", UiStyle.parchment_box(30.0, "parch_tall"))
	parts.custom_minimum_size = Vector2(560, 0)
	center.add_child(parts)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	parts.add_child(v)
	v.add_child(_ink(t, 34))
	v.add_child(_rule())
	var l := _ink(text, 18)
	l.custom_minimum_size = Vector2(500, 0)
	v.add_child(l)
	var b := Button.new()
	b.text = button
	UiStyle.style_button(b, "go", 18)
	b.pressed.connect(func() -> void:
		center.queue_free()
		cb.call())
	v.add_child(b)
	_summary = center

# ---- closing time: the day's page --------------------------------------------------------------------------------------------------------

const CLOSING_ART := "res://assets/ui/closing/%s.png"
const GAINED := Color(0.14, 0.36, 0.13)    ## money coming your way
const LOST := Color(0.55, 0.12, 0.07)      ## money gone

func _art(name: String, scale: float = 1.0, flip := false) -> TextureRect:
	var r := TextureRect.new()
	r.texture = load(CLOSING_ART % name) as Texture2D
	r.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_SCALE
	r.custom_minimum_size = r.texture.get_size() * scale
	r.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	r.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	r.flip_h = flip
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r

func _line(text: String, size: int, col: Color = UiStyle.INK, align: int = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = align as HorizontalAlignment
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_override("font", UiStyle.pixel_font())
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	return l

func _thin_rule() -> ColorRect:
	var r := ColorRect.new()
	r.color = Color(0.72, 0.52, 0.24, 0.45)
	r.custom_minimum_size = Vector2(0, 2)
	return r

## The day's books as a ledger page: the shop at night, the figures in rows, what the town thinks, and on to tomorrow.
## `d`: day, bought, sold, spent, earned, profit, robbed, equipment, rent_paid, money, pieces, stock_value, opinion, good; and for an
## ending, "title", "story" (its words) and "button".
func show_closing(d: Dictionary, cb: Callable) -> void:
	hide_actions()
	_speech.visible = false
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var page := PanelContainer.new()
	page.name = "ClosingPage"
	page.add_theme_stylebox_override("panel", UiStyle.parchment_box(18.0, "parch_tall"))
	page.custom_minimum_size = Vector2(1040, 696)
	var card := Control.new()                                ## (a card on the view, not the whole of it: the page, drawn at three quarters)
	card.custom_minimum_size = Vector2(1040, 696) * 0.74
	page.scale = Vector2(0.74, 0.74)
	page.size = Vector2(1040, 696)
	card.add_child(page)
	center.add_child(card)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	page.add_child(v)
	var head := HBoxContainer.new()
	v.add_child(head)
	head.add_child(_art("corner"))
	var ending := d.has("story")
	var title := _line(String(d.get("title", "Closing Time \u2014 Day %d" % int(d["day"]))), 52, UiStyle.INK, HORIZONTAL_ALIGNMENT_CENTER)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	head.add_child(_art("corner", 1.0, true))
	v.add_child(_art("divider"))
	var body := HBoxContainer.new()
	body.add_theme_constant_override("separation", 22)
	body.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(body)
	var frame := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.18, 0.11, 0.06)
	sb.border_color = Color(0.74, 0.52, 0.22)
	sb.set_border_width_all(4)
	sb.set_corner_radius_all(8)
	sb.corner_detail = 1                                     ## cut corners, as the mockup's
	sb.set_content_margin_all(10)
	frame.add_theme_stylebox_override("panel", sb)
	frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	body.add_child(frame)
	frame.add_child(_art("shop_night", 2.0))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 0)
	col.custom_minimum_size = Vector2(570, 0)
	col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	body.add_child(col)
	var notes: Array = []                                    ## [text, colour]
	if int(d["day"]) == 1 and not ending:
		notes.append(["A quiet end to the first day.\nA good start for the shop.", UiStyle.INK])
	if int(d.get("rent_paid", 0)) > 0:
		notes.append(["Rent paid: $%d." % int(d["rent_paid"]), LOST])
	if int(d.get("robbed", 0)) > 0:
		notes.append(["Robbed of $%d." % int(d["robbed"]), LOST])
	if ending:
		var tale := _line(String(d["story"]), 26, UiStyle.INK)
		tale.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		tale.custom_minimum_size = Vector2(570, 0)
		col.add_child(tale)
	for n: Array in notes:
		if not ending:                                       ## (an ending's own words say how it went)
			col.add_child(_line(n[0], 26, n[1]))
	if ending or not notes.is_empty():
		var gap := Control.new()
		gap.custom_minimum_size = Vector2(0, 8)
		col.add_child(gap)
	var money := func(x: int) -> String: return ("-$%d" % -x) if x < 0 else "$%d" % x
	var supplies := int(d.get("equipment", 0))
	var pieces := int(d["pieces"])
	var rows := [
		["crate", "Items bought:", str(int(d["bought"])), UiStyle.INK],
		["tag", "Items sold:", str(int(d["sold"])), UiStyle.INK],
		["coins", "Cash out:", money.call(int(d["spent"])), LOST if int(d["spent"]) > 0 else UiStyle.INK],
		["coins", "Cash in:", money.call(int(d["earned"])), GAINED if int(d["earned"]) > 0 else UiStyle.INK],
		["scales", "Gross profit:", money.call(int(d["profit"])), GAINED if int(d["profit"]) > 0 else (LOST if int(d["profit"]) < 0 else UiStyle.INK)],
		["books", "Till at closing:", money.call(int(d["money"])), UiStyle.INK],
		["sparkle", "On the shelves:", "%d piece%s (\u2248 $%d)" % [pieces, "" if pieces == 1 else "s", int(d["stock_value"])], UiStyle.INK],
		["tools", "Restoration supplies:", "%s%s" % [money.call(supplies), "  (in cash out)" if supplies > 0 else ""], LOST if supplies > 0 else UiStyle.INK],
	]
	col.add_child(_thin_rule())
	for r: Array in rows:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 16)
		row.custom_minimum_size = Vector2(0, 30 if ending else 39)      ## (closer on an ending's page, under its words)
		var slot := CenterContainer.new()
		slot.custom_minimum_size = Vector2(46, 28 if ending else 36)
		slot.add_child(_art(r[0], 0.8 if ending else 1.0))
		row.add_child(slot)
		row.add_child(_line(r[1], 26))
		var value := _line(r[2], 26, r[3], HORIZONTAL_ALIGNMENT_RIGHT)
		value.name = String(r[1]).trim_suffix(":").replace(" ", "")
		value.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(value)
		var pad := Control.new()
		pad.custom_minimum_size = Vector2(0, 0)
		row.add_child(pad)
		col.add_child(row)
		col.add_child(_thin_rule())
	var town := HBoxContainer.new()
	town.alignment = BoxContainer.ALIGNMENT_CENTER
	town.add_theme_constant_override("separation", 18)
	v.add_child(town)
	town.add_child(_art("laurel_l"))
	var banner := PanelContainer.new()
	banner.add_theme_stylebox_override("panel", UiStyle.parchment_box(10.0, "parch_strip"))
	banner.custom_minimum_size = Vector2(680, 58)
	banner.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	town.add_child(banner)
	var words := HBoxContainer.new()
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.add_theme_constant_override("separation", 14)
	banner.add_child(words)
	words.add_child(_line("The town's opinion of you:", 26))
	var opinion := String(d["opinion"])
	words.add_child(_line(opinion.left(1).to_upper() + opinion.substr(1) + ".", 39, GAINED if d.get("good", false) else LOST))
	town.add_child(_art("laurel_r"))
	var b := Button.new()
	b.text = String(d.get("button", "Open Tomorrow"))
	UiStyle.style_button(b, "go", 39)
	b.add_theme_font_size_override("font_size", 39)
	b.custom_minimum_size = Vector2(640, 66)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	for side: Array in [["arrow_l", 0.0, 44.0], ["arrow_r", 1.0, -99.0]]:
		var a := _art(side[0], 1.0)
		a.anchor_left = side[1]
		a.anchor_right = side[1]
		a.anchor_top = 0.5
		a.anchor_bottom = 0.5
		a.offset_left = side[2]
		a.offset_right = float(side[2]) + a.custom_minimum_size.x
		a.offset_top = -13
		a.offset_bottom = 13
		b.add_child(a)
	b.pressed.connect(func() -> void:
		b.disabled = true
		center.queue_free()
		cb.call())
	v.add_child(b)
	center.modulate.a = 0.0
	create_tween().tween_property(center, "modulate:a", 1.0, 0.5).set_trans(Tween.TRANS_SINE)
	_summary = center

# ---- every frame: the portrait, the speech box's place, the plaques, the loupe, toasts ---------------------------------------------------

## Leaning in on the piece folds the appraisal notes away to a slim edge at the right of the screen (and fades the speech box back), so
## nothing covers what you are looking at; zoom out, or move the mouse onto the folded edge, and they slide back.
const NOTES_W := 400.0
const NOTES_PEEK := 34.0                   ## how much of the folded card stays on screen
var _fold := 0.0                           ## 0 open .. 1 folded away
func _fold_notes(delta: float) -> void:
	var want := 0.0
	if _inspect.visible and game.state == "inspect":
		var near: float = minf(game.inspect_distance(), 0.85)     ## (a small piece starts closer: it is your leaning in that folds them)
		want = clampf(inverse_lerp(near - 0.1, maxf(near - 0.22, 0.3), float(game.zoom)), 0.0, 1.0)
		if game.lens_up or game.eye_on:
			want = 1.0                                          ## looking hard: the notes stand aside
		if want > 0.0 and _inspect.get_global_rect().has_point(get_viewport().get_mouse_position()):
			want = 0.0                                          ## the mouse is on it: you want to read it
		if game.tutor.step_id() == "notes":
			want = 0.0                                          ## the tutorial is pointing at one of its buttons
	_fold = lerpf(_fold, want, clampf(delta * 8.0, 0.0, 1.0))
	var shift := _fold * (NOTES_W + 24.0 - NOTES_PEEK)
	_inspect.offset_left = -NOTES_W - 24.0 + shift
	_inspect.offset_right = -24.0 + shift
	_inspect.modulate.a = (1.0 - 0.35 * _fold) * (1.0 - 0.7 * float(game.focus_k))      ## (back while you study a detail)
	var door_k := 1.0 if game.state != "at_door" or game.at_monitor else 0.0
	_door_shown = move_toward(_door_shown, door_k, delta * 6.0)
	## held up to look at, the piece has the screen: what was said waits until you put it down
	_speech.modulate.a = _speech_alpha * (1.0 - 0.65 * _fold) * _door_shown * (0.0 if game.state == "inspect" else 1.0)
	_speech.mouse_filter = Control.MOUSE_FILTER_IGNORE if game.state == "inspect" else Control.MOUSE_FILTER_STOP
	_choices.visible = _choices_wanted and not speaking() and _pages.is_empty() and game.state != "inspect" and not _q_waiting()
	_actions.visible = not (Touch.phone and _choices.visible)      ## a phone: the questions stand in the buttons' place for a while
	if actions_owner in ["story", "seller", "buyer", "robbery"] and (speaking() or not _pages.is_empty()):
		_actions.visible = false                               ## their answers wait until all of what was said has been read
	_hint.modulate.a = 1.0 - 0.5 * _fold

## Every line is read through before anything moves on: once a page has finished typing it waits for Space (or a click), and turns
## itself after PAGE_WAIT seconds, so no page is ever missed.
const PAGE_WAIT := 5.0
var _page_idle := 0.0

func _frame_pages(delta: float) -> void:
	if not _speech.visible or speaking():
		_page_idle = 0.0
		return
	_page_idle += delta
	if _page_idle >= PAGE_WAIT and not _pages.is_empty():
		_page_idle = 0.0
		_next_page()

## True when what was being said has been read: nothing showing, or the last page typed out and given a moment to be read.
func speech_read() -> bool:
	return not _speech.visible or (not speaking() and _pages.is_empty() and _page_idle >= 2.5)

func _process(delta: float) -> void:
	_frame_pages(delta)
	_babble()
	if Touch.phone:
		_phone_layout()
	else:
		_desk_speech(delta)
	_fold_notes(delta)
	_stack_right()
	_frame_insight(delta)
	_frame_look_tools()
	_frame_checklist()
	_frame_bench_cursor()
	_frame_selection()
	_frame_guidance(delta)
	_frame_ledger_tag(delta)
	_frame_tool_card(delta)
	_frame_rest(delta)

## The speech box on a computer's screen.
func _desk_speech(delta: float) -> void:
	# the speech box moves left, out from under the notes or negotiation card while one is open, and back when it closes
	# and never runs under the column of buttons on the right: it slides left of them, and narrows if the screen is too small
	var vw := get_viewport_rect().size.x
	var limit := vw - 24.0                                         ## the furthest right its edge may go
	if _actions.get_child_count() > 0:
		var edge := minf(vw + _actions.offset_left, _actions.position.x)       ## its real left edge, if a long label widened it...
		for c in _actions.get_children():
			if c is Control and (c as Control).visible:
				edge = minf(edge, (c as Control).global_position.x)      ## ...or a button wider than the column (larger text on a phone)
		limit = edge - 18.0
	var from := 24.0                                               ## ...and the furthest left: beside the questions, while there are any
	if _choices_wanted and not (_inspect.visible or _haggle.visible):
		from = 24.0 + CHOICES_W + 14.0
	var w := minf(SPEECH_W, limit - from)
	var side := -vw * 0.5 + 24.0 if (_inspect.visible or _haggle.visible) else maxf(from - vw * 0.5, minf(-w * 0.5, limit - vw * 0.5 - w))
	_speech.offset_left = lerpf(_speech.offset_left, side, clampf(delta * 10.0, 0.0, 1.0))
	_speech.offset_right = _speech.offset_left + w

# ---- a phone held sideways: the conversation along the bottom -------------------------------------------------------------------
## The speech box in the bottom-left corner (about 42% of the width, as tall as its words), the deal's buttons in the bottom-right
## (about 29%, all one size), and while there are questions to ask, the questions in the buttons' place (with Back). Laid out every
## frame from the canvas's size, so any phone shape (16:9 to 20:9) and a turn of the phone are followed.

## The conversation's words on a phone: about 14 CSS pixels tall whatever the phone's shape (18 units on a 19.5:9 phone, more on a
## 16:9 one, whose canvas is drawn smaller), so they are never shrunk past reading.
func _phone_px() -> int:
	return clampi(Touch.units_for(14.4), 16, 26)
const PHONE_BTN_H := 46.0
var _q_slots: Array = []                    ## the questions on offer now
var _q_shut: Array = []                     ## questions put away with Back: the buttons come back until there's a new one
var _ask_b: Button

func _phone_w() -> float:
	return clampf(roundf(get_viewport_rect().size.x * 0.29), 250.0, 340.0)

func _phone_side() -> float:
	return roundf(get_viewport_rect().size.x * 0.02)

func _phone_bottom() -> float:
	return roundf(get_viewport_rect().size.y * 0.03)

func _speech_bottom() -> float:
	return -_phone_bottom() if Touch.phone else SPEECH_BOTTOM

func _speech_top() -> float:
	return _speech_bottom() - 92.0 if Touch.phone else SPEECH_TOP     ## (the least it is: it grows upward to fit its words)

## The questions are waiting behind the buttons (put away with Back, or every one of them already put away).
## The appraisal notes and the negotiation card on a phone: started just under the top plaques, and if still taller than the screen,
## drawn a little smaller from their top-right corner so their last buttons show. On a computer, as they were.
func _fit_cards() -> void:
	for card: Control in [_inspect, _haggle]:
		if card == null:
			continue
		var top := 54.0 if Touch.phone else 74.0
		if card.offset_top != top:
			card.offset_top = top
		var f := 1.0
		if Touch.phone and card.visible:
			var room := get_viewport_rect().size.y - top - 8.0
			f = clampf(room / maxf(card.size.y, 1.0), 0.7, 1.0)
		if absf(card.scale.x - f) > 0.001:
			card.pivot_offset = Vector2(card.size.x, 0.0)
			card.scale = Vector2(f, f)

func _q_waiting() -> bool:
	if not Touch.phone or _q_slots.is_empty() or game.tutor.step_id() == "talk":
		return false
	for q: String in _q_slots:
		if not q in _q_shut:
			return false
	return true

func _phone_layout() -> void:
	var vp := get_viewport_rect().size
	if game.state in ["idle", "walking"] and not _q_shut.is_empty():
		_q_shut.clear()                                      ## (the next caller's questions are new)
	var w := _phone_w()
	var side := _phone_side()
	var bottom := _phone_bottom()
	# the deal's buttons: one width, one height, from the bottom-right corner up
	for c in _actions.get_children():
		var b := c as Button
		if b == null:
			continue
		if b.custom_minimum_size != Vector2(w, PHONE_BTN_H):
			b.custom_minimum_size = Vector2(w, PHONE_BTN_H)
			b.clip_text = true
			var fs := clampi(Touch.units_for(17.0), 18, 30)       ## about 17 CSS pixels; a long label (a buyer's "Show the ...") smaller
			if UiStyle.ui_font().get_string_size(b.text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > w - 40.0:
				fs = _phone_px()
			b.add_theme_font_size_override("font_size", fs)
	_actions.size_flags_vertical = Control.SIZE_SHRINK_END
	var ah := _actions.get_combined_minimum_size().y
	_actions.offset_right = -side
	_actions.offset_left = -side - w
	_actions.offset_bottom = -bottom
	_actions.offset_top = -bottom - ah
	_actions.size = Vector2(w, ah)                            ## (never left taller than its buttons: no stretched buttons)
	# the questions, in the same place
	for c in _choices.get_children():
		var b := c as Button
		if b != null and b.custom_minimum_size.x != w:
			b.custom_minimum_size = Vector2(w, 40)
	var ch := _choices.get_combined_minimum_size().y
	_choices.anchor_left = 1.0
	_choices.anchor_right = 1.0
	_choices.offset_right = -side
	_choices.offset_left = -side - w
	_choices.offset_bottom = -bottom
	_choices.offset_top = -bottom - ch
	_choices.size = Vector2(w, ch)
	# "Ask a question": while there are questions put away, above the buttons
	if _ask_b == null:
		_ask_b = Button.new()
		_ask_b.text = "Ask a question"
		_ask_b.focus_mode = Control.FOCUS_NONE
		UiStyle.style_button(_ask_b, "paper", 18)
		_ask_b.pressed.connect(func() -> void: _q_shut.clear())
		add_child(_ask_b)
	_ask_b.visible = _choices_wanted and _q_waiting() and _actions.visible and _actions.get_child_count() > 0 \
		and not speaking() and game.state != "inspect" and not (_inspect.visible or _haggle.visible)
	var afs := clampi(Touch.units_for(17.0), 18, 30)           ## (in the deal buttons' size)
	if _ask_b.get_theme_font_size("font_size") != afs:
		_ask_b.add_theme_font_size_override("font_size", afs)
	_ask_b.custom_minimum_size = Vector2(w, PHONE_BTN_H)
	_ask_b.size = Vector2(w, PHONE_BTN_H)
	_ask_b.position = Vector2(vp.x - side - w, vp.y - bottom - ah - 8.0 - PHONE_BTN_H)
	# the speech box: bottom left, as wide as there is room for (about 42%), as tall as its words
	var fs := speech_px()                                     ## (followed as the phone turns or the canvas changes)
	if _speech_text.get_theme_font_size("normal_font_size") != fs:
		_speech_text.add_theme_font_size_override("normal_font_size", fs)
		_speech_name.add_theme_font_size_override("font_size", fs)
	var right_edge := vp.x - side - w - 14.0
	var sw := minf(roundf(vp.x * 0.42), right_edge - side)      ## (clear of the piece, which stands a little left of the middle)
	_speech.offset_left = -vp.x * 0.5 + side
	_speech.offset_right = _speech.offset_left + sw

## (what _process does after placing the conversation; split out so both kinds of screen share it)
func _frame_rest(delta: float) -> void:
	_fit_cards()
	_frame_thought(delta)
	_dim_refused()
	_station_button()
	_fit_notes()
	_fit_supplies()
	_arbitrate()
	_update_portrait()
	_toast_t = maxf(0.0, _toast_t - delta)
	for fx: Array in _cash_fx:
		fx[1] -= delta
	_cash_fx = _cash_fx.filter(func(f: Array) -> bool: return f[1] > 0.0)
	_shown_money = lerpf(_shown_money, float(game.money), clampf(delta * 6.0, 0.0, 1.0))
	queue_redraw()

## The top right corner holds the caller's notice (or "Resume") and the bench's appraisal: the notice on top, the appraisal's tab and
## card moved down under it while it shows.
func _stack_right() -> void:
	var top := 70.0
	if _notice != null and _notice.visible:
		top = _notice.offset_top + _notice.size.y + 8.0
	if _appraisal_tab != null:
		_appraisal_tab.offset_top = top
		_appraisal_tab.reset_size()
		_appraisal_tab.offset_left = -18.0 - _appraisal_tab.size.x      ## kept to the right edge (a shorter label once left it wide)
		_appraisal_tab.offset_right = -18.0
	if _appraisal != null:
		_appraisal.offset_top = maxf(112.0, top + (_appraisal_tab.size.y + 8.0 if _appraisal_tab != null else 42.0))
		_appraisal.reset_size()

## A key's cap at the left end of a button that has one (the button's words move over to make room).
const KEY_DAYS := 4                       ## the keys are shown on the buttons for the first days; after that the buttons are plain, their words centred
func _keyed(b: Button, key: String) -> void:
	var cap := b.get_node_or_null("Cap") as KeyCap
	if game.day > KEY_DAYS:
		if cap != null:
			b.remove_child(cap)
			cap.queue_free()
			for st: String in ["normal", "hover", "pressed", "hover_pressed"]:
				b.remove_theme_stylebox_override(st)
		return
	if cap != null and cap.label == key:
		return
	if cap != null:
		b.remove_child(cap)
		cap.queue_free()
	else:
		for st: String in ["normal", "hover", "pressed", "hover_pressed"]:
			var box := b.get_theme_stylebox(st).duplicate() as StyleBox
			box.content_margin_left = 52.0
			b.add_theme_stylebox_override(st, box)
	cap = KeyCap.make(key, 0.75)
	cap.name = "Cap"
	cap.size = cap.custom_minimum_size
	cap.anchor_top = 0.5
	cap.anchor_bottom = 0.5
	cap.offset_left = 10.0
	cap.offset_right = 10.0 + cap.custom_minimum_size.x
	cap.offset_top = -cap.custom_minimum_size.y * 0.5
	cap.offset_bottom = cap.custom_minimum_size.y * 0.5
	b.add_child(cap)

## Beside the workbench button at the counter, one small one for the other way: to the porch monitor, or back from looking about.
var _porch_prompt: Button
func _station_button() -> void:
	if _bench_prompt == null:
		return
	_keyed(_bench_prompt, "E")
	if _porch_prompt == null:
		_porch_prompt = _status_button(self, "paper")
		for side: String in ["anchor_left", "anchor_right"]:
			_porch_prompt.set(side, 0.5)
		_porch_prompt.anchor_top = 1.0
		_porch_prompt.anchor_bottom = 1.0
		_porch_prompt.grow_horizontal = Control.GROW_DIRECTION_BEGIN
		_porch_prompt.offset_top = -64
		_porch_prompt.offset_bottom = -26
		_porch_prompt.pressed.connect(func() -> void:
			if _porch_prompt.text == "Counter":
				game.look_at_counter()
			else:
				game.look_at_porch())
	_porch_prompt.visible = _bench_prompt.visible and not game.at_bench
	var away: bool = game.at_monitor or absf(game.look_yaw) > 0.35 or absf(game.look_pitch) > 0.3
	_porch_prompt.text = "Counter" if away else "Porch"
	_keyed(_porch_prompt, "Q" if away else "C")
	_porch_prompt.offset_right = -_bench_prompt.size.x * 0.5 - 10.0
	_porch_prompt.offset_left = _porch_prompt.offset_right

## A button the tutorial holds back stays in view, plainly not to be pressed.
func _dim_refused() -> void:
	const GATED := {"Turn them away": "refuse", "Not interested": "decline", "Let them in": "admit", "Take a closer look": "inspect",
		"Make an offer": "offer", "Back to the counter": "counter", "Equipment Catalogue": "catalogue", "Select an antique": "select"}
	for c in _actions.get_children():
		var b := c as Button
		if b != null and GATED.has(b.text):
			b.disabled = not game.tutor.allows(String(GATED[b.text]))
			b.modulate.a = 0.45 if b.disabled else 1.0
	if _hours_row != null:                                   ## the shop's hours and the ledger, while a lesson is on
		for h in _hours_row.get_children():
			if h is Button:
				(h as Button).disabled = not game.tutor.allows("hours")
				(h as Button).modulate.a = 0.45 if (h as Button).disabled else 1.0
	var lb := get_node_or_null("LedgerButton") as Button
	if lb != null:
		lb.disabled = not game.tutor.allows("ledger")
		lb.modulate.a = 0.45 if lb.disabled else 1.0

## What is on screen that a tutorial note shouldn't cover: the panels, the buttons, and the piece in hand.
func occupied() -> Array:
	var out: Array = []
	for c: Control in [_speech, _choices, _inspect, _insight, _haggle, _guide, _tools, _appraisal, _appraisal_tab, _notice, _hours_row, _porch_prompt, _look_tools, _supplies.find_child("Page", true, false) if _supplies != null and is_instance_valid(_supplies) else null]:
		if c != null and is_instance_valid(c) and c.is_visible_in_tree() and c.modulate.a > 0.1 and c.size.x > 1.0:
			out.append(c.get_global_rect())
	for c in _actions.get_children():
		if c is Button and not c.is_queued_for_deletion():
			out.append((c as Button).get_global_rect())
	if game.restoring and is_instance_valid(game.restore_st.get("node")):
		out.append(game.screen_rect_of(game.restore_st["node"]))
	elif game.state == "inspect" and game.item_node != null and is_instance_valid(game.item_node):
		out.append(game.screen_rect_of(game.item_node))
	if _result != null and is_instance_valid(_result):
		out.append(_result.get_global_rect())
	if bench_progress >= 0.0:
		out.append(Rect2(24, _slip_top(), 300, 46 if repair_progress < 0.0 else 96))
	return out

## What may share the screen. A page held up (the catalogue, the ledger, the day's accounts) has it to itself; the ledger button
## stays away from the work, the inspection and the haggling.
func _arbitrate() -> void:
	_hint.visible = false                                    ## (no controls strip: the tutorial teaches them)
	var page := _supplies != null or _ledger != null or (_summary != null and is_instance_valid(_summary)) or reading() \
			or (_document != null and is_instance_valid(_document))
	for c: Control in [_actions, _guide, _tools, _appraisal, _appraisal_tab, _note_panel, _tip, _bench_prompt, _porch_prompt, _notice, _hours_row, _inspect, _haggle, _hint, _choices]:
		if c != null and is_instance_valid(c):
			if page:
				c.modulate.a = 0.0
				c.set_meta("under_page", true)
			elif c.has_meta("under_page"):
				c.remove_meta("under_page")
				c.modulate.a = 1.0
	if page:
		_speech.modulate.a = 0.0
	if _bench_prompt != null and (_speech.visible or _haggle.visible or _inspect.visible):
		_bench_prompt.visible = false                        ## not while someone is talking, haggling or being looked after
	if _porch_prompt != null and not _bench_prompt.visible:
		_porch_prompt.visible = false
	var lb := get_node_or_null("LedgerButton") as Control
	if lb != null:
		lb.visible = Touch.on and not cinema and not game.restoring and not page and not game.state in ["inspect", "haggle"]      ## (a finger has no L key and no cursor: the button stays there; with a mouse the book on the counter is the ledger)

## Where the bench's slips begin: at the left, off the piece, under the tip card or the tutorial's skip button.
func _slip_top() -> float:
	if _tip.visible:
		return _tip.position.y + _tip.size.y + 8.0
	if game.tutor.active() and game.tutor._note != null and game.tutor._note.visible:
		return game.tutor.note_rect().end.y + 8.0              ## (under the tutorial's note, which stays where it is)
	return 74.0

## One of the bench's slips: its word and a rounded bar with the figure on it.
func _progress_slip(font: Font, top: float, word: String, share: float, col: Color) -> void:
	var br := Rect2(Vector2(24, top), Vector2(300, 46))
	draw_style_box(UiStyle.parchment_box(0.0, "parch_strip"), br)
	draw_string(font, Vector2(br.position.x + 16, _mid_y(font, br, 13)), word, HORIZONTAL_ALIGNMENT_LEFT, -1, UiStyle.px(13), UiStyle.INK)
	var bar := Rect2(br.position + Vector2(76, 12), Vector2(206, 22))
	var done := clampf(share, 0.0, 1.0)
	var groove := StyleBoxFlat.new()
	groove.bg_color = Color(0.26, 0.17, 0.09, 0.45)
	groove.set_corner_radius_all(11)
	draw_style_box(groove, bar)
	if done > 0.0:
		var fill := StyleBoxFlat.new()
		fill.bg_color = col
		fill.set_corner_radius_all(11)
		draw_style_box(fill, Rect2(bar.position, Vector2(maxf(22.0, bar.size.x * done), bar.size.y)))
	var figure := "%d%%" % floori(done * 100.0 + 0.001)
	var at := Vector2(bar.position.x, _mid_y(font, bar, 26))
	draw_string(font, at, figure, HORIZONTAL_ALIGNMENT_CENTER, bar.size.x, UiStyle.px(26), UiStyle.CREAM if done >= 0.55 else UiStyle.INK)      ## (no outline: it clots the small figures)

## The pointer while you look a piece over: a small square sight, brighter on the piece, filling square by square as a detail is read.
func _reticle(font: Font) -> void:
	var at := loupe_at.round()
	var col := Color(Color(1.0, 0.84, 0.42) if loupe_on else UiStyle.CREAM, 0.95 if loupe_on else 0.35)      ## (gold on a detail)
	var shade := Color(0, 0, 0, 0.45 if loupe_on else 0.25)
	for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		var c := at + corner * 11.0
		for arm: Rect2 in [Rect2(c - Vector2(3 if corner.x > 0 else 0, 1.5), Vector2(3, 3)), Rect2(c - Vector2(1.5, 3 if corner.y > 0 else 0), Vector2(3, 3)),
				Rect2(c - corner * Vector2(3, 0) - Vector2(1.5, 1.5), Vector2(3, 3)), Rect2(c - corner * Vector2(0, 3) - Vector2(1.5, 1.5), Vector2(3, 3))]:
			draw_rect(Rect2(arm.position + Vector2(1, 1), arm.size), shade)
			draw_rect(arm, col)
	draw_rect(Rect2(at - Vector2(1.5, 1.5), Vector2(3, 3)), col)
	for i in int(ceil(clampf(loupe_progress, 0.0, 1.0) * 12.0)):
		var a := -PI * 0.5 + TAU * float(i) / 12.0
		draw_rect(Rect2((at + Vector2(cos(a), sin(a)) * 21.0).round() - Vector2(2, 2), Vector2(4, 4)), UiStyle.AMBER)

## The portrait: the set picture of whoever is at the door or the counter; none when there's nobody (or no picture of them).
var _night_notice := false
var _portrait_of := ""
func _update_portrait() -> void:
	if _night_notice or not _speech.visible:
		return
	var id := String(game.visitor.get("id", ""))
	if id != _portrait_of:
		_portrait_of = id
		_portrait.texture = load(PORTRAITS % id) if id != "" and ResourceLoader.exists(PORTRAITS % id) else null
	_portrait_frame.visible = _portrait.texture != null

const PLAQUE_H := 44.0

## The baseline that puts a line of text in the middle of a plaque, up and down (a hair high: the plaque's frame is deeper at the bottom).
static func _mid_y(_font: Font, r: Rect2, size: int) -> float:
	return UiStyle.baseline_in(r.position.y, r.size.y - 2.0, UiStyle.px(size))     ## (the plaques' bottom edge is 2 px of shadow)
static func _mid_y_exact(r: Rect2, size: int) -> float:
	return UiStyle.baseline_in(r.position.y, r.size.y - 2.0, size)     ## (a size already on the grid)
func _plaque(r: Rect2) -> void:
	draw_style_box(UiStyle.wood_box(0.0, "dark_long"), r)

## One of the sheet's icon plaques (calendar, coins, shelf) at the plaques' height; returns its width.
func _icon_plaque(piece: String, at: Vector2) -> float:
	var t := UiStyle.ui_tex(piece)
	var w := t.get_width() * PLAQUE_H / t.get_height()
	draw_texture_rect(t, Rect2(at, Vector2(w, PLAQUE_H)), false)
	return w

## After `delay` seconds the speech box fades away (the customer has gone and nobody is talking).
## A small tag above the speaker's portrait (what the shop remembers about them); "" removes it.
var _tag_text := ""
func set_tag(text: String) -> void:
	_tag_text = text

func fade_speech(delay: float = 2.5) -> void:
	if not _speech.visible:
		return
	if _fade_tween != null and _fade_tween.is_valid():
		_fade_tween.kill()
	_fade_tween = create_tween()
	_fade_tween.tween_interval(delay)
	_fade_tween.tween_property(self, "_speech_alpha", 0.0, 0.9).set_trans(Tween.TRANS_SINE)
	_fade_tween.tween_callback(func() -> void:
		_speech.visible = false
		_tag_text = ""
		_speech_alpha = 1.0)

## The screen fades toward black (`a` = 1) or back (`a` = 0) over `secs`.
func veil_to(a: float, secs: float) -> Tween:
	var tw := create_tween()
	tw.tween_property(_veil, "color:a", a, secs).set_trans(Tween.TRANS_SINE)
	return tw

## A full-screen overlay (the loupe, Expert's Eye): over the 3D view, under every card and button.
func add_overlay(c: Control) -> void:
	add_child(c)
	move_child(c, 1 if c is Loupe else 0)

func set_cinema(on: bool) -> void:
	cinema = on
	if on:
		hide_actions()
		_speech.visible = false
		_tip.visible = false

func _draw() -> void:
	if cinema:
		return
	var size := get_viewport_rect().size
	var font := UiStyle.ui_font()
	# two small plaques: the day and the rent on the left, the stock and the cash on the right
	var rent_left: int = game.next_rent_day(game.day) - game.day
	var rent := ("Rent due in %d days" % rent_left) if rent_left > 1 else ("Rent due tomorrow" if rent_left == 1 else "Rent due tonight")
	var day := "DAY %d" % game.day
	var dw := font.get_string_size(day, HORIZONTAL_ALIGNMENT_LEFT, -1, UiStyle.GRID_BIG).x
	var rw := font.get_string_size(rent, HORIZONTAL_ALIGNMENT_LEFT, -1, UiStyle.GRID_SMALL).x
	var lw := dw + rw + 18 + 44
	if game.restoring:                                   ## at work: just the day and the till, small
		var small := Rect2(Vector2(18, 14), Vector2(dw + 28, 34))
		_plaque(small)
		draw_string(font, Vector2(small.position.x + 14, _mid_y_exact(small, UiStyle.GRID_BIG)), day, HORIZONTAL_ALIGNMENT_LEFT, -1, UiStyle.GRID_BIG, UiStyle.AMBER)
		var till := "$%d" % int(round(_shown_money))
		var tw0 := font.get_string_size(till, HORIZONTAL_ALIGNMENT_LEFT, -1, UiStyle.GRID_BIG).x
		var tr0 := Rect2(Vector2(size.x - 18 - tw0 - 28, 14), Vector2(tw0 + 28, 34))
		_plaque(tr0)
		draw_string(font, Vector2(tr0.position.x + 14, _mid_y_exact(tr0, UiStyle.GRID_BIG)), till, HORIZONTAL_ALIGNMENT_LEFT, -1, UiStyle.GRID_BIG, UiStyle.MONEY)
		_draw_overlays(size, font)
		return
	var iw := _icon_plaque("icon_calendar", Vector2(24, 16))
	var left := Rect2(Vector2(24 + iw + 6, 16), Vector2(lw, PLAQUE_H))
	_plaque(left)
	var x0 := left.position.x + (left.size.x - (dw + 18 + rw)) * 0.5
	draw_string(font, Vector2(x0, _mid_y_exact(left, UiStyle.GRID_BIG)), day, HORIZONTAL_ALIGNMENT_LEFT, -1, UiStyle.GRID_BIG, UiStyle.AMBER)
	draw_string(font, Vector2(x0 + dw + 18, _mid_y_exact(left, UiStyle.GRID_SMALL)), rent, HORIZONTAL_ALIGNMENT_LEFT, -1, UiStyle.GRID_SMALL, UiStyle.DANGER if rent_left <= 1 else UiStyle.CREAM)
	var shelves := "On the shelves: %d" % game.stock.size()
	var money := "$%d" % int(round(_shown_money))
	var sw := font.get_string_size(shelves, HORIZONTAL_ALIGNMENT_LEFT, -1, UiStyle.GRID_SMALL).x
	var mw := font.get_string_size("$00000", HORIZONTAL_ALIGNMENT_LEFT, -1, UiStyle.GRID_BIG).x
	# right to left: the cash plaque and its coins, then the shelves plaque and its shelf
	var cash_r := Rect2(Vector2(size.x - 24 - (mw + 32), 16), Vector2(mw + 32, PLAQUE_H))
	_plaque(cash_r)
	draw_string(font, Vector2(cash_r.position.x, _mid_y_exact(cash_r, UiStyle.GRID_BIG)), money, HORIZONTAL_ALIGNMENT_CENTER, cash_r.size.x, UiStyle.GRID_BIG, UiStyle.MONEY)
	var cw := UiStyle.ui_tex("icon_coins").get_width() * PLAQUE_H / UiStyle.ui_tex("icon_coins").get_height()
	_icon_plaque("icon_coins", Vector2(cash_r.position.x - 6 - cw, 16))
	var shelf_r := Rect2(Vector2(cash_r.position.x - 12 - cw - (sw + 32), 16), Vector2(sw + 32, PLAQUE_H))
	_plaque(shelf_r)
	draw_string(font, Vector2(shelf_r.position.x, _mid_y_exact(shelf_r, UiStyle.GRID_SMALL)), shelves, HORIZONTAL_ALIGNMENT_CENTER, shelf_r.size.x, UiStyle.GRID_SMALL, UiStyle.CREAM)
	var shw := UiStyle.ui_tex("icon_shelf").get_width() * PLAQUE_H / UiStyle.ui_tex("icon_shelf").get_height()
	_icon_plaque("icon_shelf", Vector2(shelf_r.position.x - 6 - shw, 16))
	var lb := get_node_or_null("LedgerButton") as Control       ## the ledger between the two: centred, unless that crowds a plaque
	if lb != null and lb.visible:
		var gap_l := left.end.x + 12.0
		var gap_r := shelf_r.position.x - 6.0 - shw - 12.0
		var lx := size.x * 0.5 - lb.size.x * 0.5
		if lx < gap_l or lx + lb.size.x > gap_r:
			lx = (gap_l + gap_r) * 0.5 - lb.size.x * 0.5
		if absf(lb.position.x - lx) > 0.5:
			lb.position.x = lx
	var right := cash_r
	for fx: Array in _cash_fx:
		var a := clampf(fx[1], 0.0, 1.0)
		var d: int = fx[0]
		draw_string(font, right.position + Vector2(18, 76 + (1.6 - fx[1]) * 20), ("%+d" % d).replace("+", "+$").replace("-", "-$"), HORIZONTAL_ALIGNMENT_LEFT, -1, UiStyle.px(18), Color(UiStyle.MONEY if d > 0 else UiStyle.DANGER, a))
	_draw_overlays(size, font)

## What lies over the view besides the plaques: the loupe's ring, the cleaning slip, the caller's tag, a notice slip.
func _draw_overlays(size: Vector2, font: Font) -> void:
	# the loupe
	if game.state == "inspect" and lens_up:
		pass                                              ## (the loupe draws itself, and how far it has read)
	elif game.state == "inspect":
		_reticle(font)
	# cleaning progress, a slip at the top
	if bench_progress >= 0.0:
		var top := _slip_top()
		_progress_slip(font, top, "Clean", bench_progress, UiStyle.GREEN)
		if repair_progress >= 0.0 and game.can_repair():
			_progress_slip(font, top + 50.0, "Repair", repair_progress, Color(0.62, 0.42, 0.12))
	# the speaker's tag, above the portrait
	if _tag_text != "" and _speech.visible and not _hint.visible:      ## (the controls strip has that spot while you inspect)
		var tfs := UiStyle.px(13)
		var tsz := font.get_string_size(_tag_text, HORIZONTAL_ALIGNMENT_LEFT, -1, tfs)
		var tr := Rect2(_speech.position + Vector2(10, -38), Vector2(tsz.x + 34, 34))
		var tsb := UiStyle.parchment_box(0.0, "parch_tag")
		tsb.modulate_color = Color(1, 1, 1, _speech.modulate.a)
		draw_style_box(tsb, tr)
		draw_string(font, Vector2(tr.position.x + 17, UiStyle.baseline_in(tr.position.y, tr.size.y - 2.0, tfs)),
			_tag_text, HORIZONTAL_ALIGNMENT_LEFT, -1, tfs, Color(UiStyle.INK, _speech.modulate.a))
	# a toast: a slip of paper at the top, in the free space between the tip card and the notes card, never over either
	if _toast_t > 0.0:
		var fade := minf(1.0, _toast_t * 2.0)
		var t_left := 24.0
		if _tip.visible:
			t_left = _tip.position.x + _tip.size.x + 14.0
		if Touch.phone:                                          ## a narrow screen: clear of the buttons down the left too
			for c: Control in [_hours_row, game.tutor._note if game.tutor != null and game.tutor.active() else null]:
				if c != null and c.is_visible_in_tree():
					t_left = maxf(t_left, c.get_global_rect().end.x + 14.0)
		var t_right := size.x - 24.0
		if _inspect.visible:
			t_right = _inspect.position.x - 14.0
		elif _haggle.visible:
			t_right = _haggle.position.x - 14.0
		var t_top := 74.0 if bench_progress < 0.0 else _slip_top() + (56.0 if repair_progress < 0.0 else 106.0)     ## under the bench slips while they are there
		for c: Control in [_appraisal, _appraisal_tab, _notice]:      ## ...and clear of whatever holds the top right corner
			if c != null and c.is_visible_in_tree() and c.modulate.a > 0.0:
				t_right = minf(t_right, c.position.x - 14.0)
		if Touch.phone and game.restoring:                       ## a phone's bench: along the top, between the slips and the notices
			t_left = maxf(t_left, 340.0)
			t_top = 56.0
		elif game.restoring and is_instance_valid(game.restore_st.get("node")):      ## at the bench, left of the piece
			t_right = minf(t_right, maxf(320.0, game.screen_rect_of(game.restore_st["node"]).position.x - 14.0))
		if t_right - t_left < 420.0 and _tip.visible:            ## too narrow up there: the free space under the tip card instead
			t_left = _tip.position.x
			t_right = _tip.position.x + _tip.size.x
			t_top = _tip.position.y + _tip.size.y + 12.0
		var pad_x := 28.0                                        ## clear of the slip's 16 px gilt border, with room to breathe
		var pad_y := 20.0
		var tw := clampf(t_right - t_left - pad_x * 2.0, 200.0, 640.0)
		var fs := UiStyle.px(18)
		tw = minf(tw, maxf(font.get_string_size(_toast_text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + 8.0, 120.0))     ## a short notice, a small slip
		var ts := font.get_multiline_string_size(_toast_text, HORIZONTAL_ALIGNMENT_CENTER, tw, fs)
		var rr := Rect2(Vector2((t_left + t_right) * 0.5 - tw * 0.5 - pad_x, t_top), Vector2(tw + pad_x * 2.0, ts.y + pad_y * 2.0))
		if game.tutor.active() and game.tutor._note != null and game.tutor._note.visible:
			var said: Rect2 = game.tutor._note.get_global_rect()
			if rr.intersects(said):
				rr.position.y = said.end.y + 10.0
		var sb := UiStyle.parchment_box(0.0, "parch_strip")
		sb.modulate_color = Color(1, 1, 1, fade)
		draw_style_box(sb, rr)
		draw_multiline_string(font, Vector2(rr.position.x + pad_x, rr.position.y + pad_y + font.get_ascent(fs)), _toast_text, HORIZONTAL_ALIGNMENT_CENTER, tw, fs, -1, Color(UiStyle.INK, fade))
