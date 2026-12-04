extends CanvasLayer
class_name Menus
## The main menu and the pause menu, with their Controls, Settings and Credits pages. It keeps running while the game is paused.
## The game does the work (scripts/main.gd: menu_continue, menu_new, save_now, to_main_menu); this only asks.

var game: Node
var open := ""                             ## "" (shut), "main" or "pause"
var page := ""                             ## "" the menu itself, or "controls", "settings", "credits", "confirm"
var _root: Control
var _box: VBoxContainer
var _note := ""
var _ask := {}                             ## the question on the confirm page: {"text", "yes", "do"}

## The same, for a finger (a touch screen shows this one instead).
const TOUCH_CONTROLS := [
	["Around the shop", [["Look about", "Drag a finger"], ["Look closer", "Tap Look closer (again to step back)"], ["Porch monitor", "Tap Monitor (again to look away)"],
		["Walk to the workbench", "Tap the button"], ["Banker's lamp", "Tap it"], ["Turn a page of speech", "Tap the box"], ["Say something", "Tap a question"],
		["Ledger", "Tap Ledger"], ["Pause", "Tap Menu"]]],
	["Looking a piece over", [["Turn it", "Drag a finger"], ["Work a lid, cover or key", "Press and hold it, or Open / wind"],
		["Examine a detail", "Tap it (the glass or Insight for some)"], ["Magnifying glass", "Tap Glass (again to put it down)"], ["Glass strength", "Pinch while it is up"],
		["Expert Insight", "Tap Insight (again to stop)"], ["Flip / reset", "Turn over / Reset"]]],
	["At the workbench", [["Choose a piece", "Select an antique, then tap it"], ["Pick up a tool", "Tap it on the bench"], ["Put the tool down", "Put down"],
		["Use it", "Hold a finger on the piece"], ["Turn the piece", "Drag two fingers on it"], ["Work a lid or cover", "Press and hold it"],
		["Work lamp", "Tap it"], ["Where the dirt is", "Find the dirt (again to stop)"], ["Show the place", "Where?"], ["Appraisal", "Tap Appraisal"],
		["Put it back", "Tap the button"]]],
]

const CONTROLS := [
	["Around the shop", [["Look about", "Move the mouse (the ring is where you look), or WASD / arrows"], ["Use what the ring is on", "Click it: the workbench, the porch monitor, the ledger; the register and the lamp too"],
		["Cursor for the buttons", "Tab (Tab again to look); it comes by itself when someone needs you"],
		["Look closer", "Hold Z, over what you want to see"], ["Porch monitor", "C (looking answers the door)"], ["Straighten the view", "Q"],
		["Walk to the workbench", "E, or click it"], ["Banker's lamp", "Click it"],
		["Turn a page of speech", "Space, Enter or click the box"], ["Say something", "1, 2, 3"], ["Ledger", "L"], ["Music on and off", "M"], ["Pause", "Esc"]]],
	["Looking a piece over", [["Turn it", "Hold the left button and drag, or WASD / arrows"], ["Work a lid, cover or key", "Right-click it, or E"],
		["Examine a detail", "Click it (the glass or Insight for some)"], ["Magnifying glass", "Z, or its button"], ["Glass strength", "Wheel while it is up"],
		["Expert Insight", "V, or its button"], ["Flip / reset", "F / R"]]],
	["At the workbench", [["Choose a piece", "Select an antique, then click it"], ["Pick up a tool", "Click it on the bench"], ["Put the tool down", "Esc"],
		["Use it", "Hold the left button on the piece"], ["Turn the piece", "Hold the right button on it and drag, or WASD"],
		["Work a lid or cover", "Right-click it"], ["Work lamp", "Click it"], ["Flip / reset", "F / R"], ["Show the place", "H"], ["Appraisal", "I"], ["Put it back", "The button, or Q"]]],
]

func _init() -> void:
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS

func _ready() -> void:
	get_viewport().size_changed.connect(_refit)              ## a phone turned, or its interface enlarged (scripts/touch.gd)

func _refit() -> void:
	if open != "" and _root != null:
		_build.call_deferred()

func show_main() -> void:
	open = "main"
	page = ""
	_note = ""
	_build()

func set_notice(message: String) -> void:
	_note = message
	_build()

func show_pause() -> void:
	open = "pause"
	page = ""
	_note = ""
	get_tree().paused = true
	_build()

func close() -> void:
	open = ""
	page = ""
	if _root != null:
		_root.queue_free()
		_root = null
	get_tree().paused = false

## Escape: back a page, or out of the pause menu.
func back() -> void:
	if page != "":
		page = ""
		_build()
	elif open == "pause":
		close()

func _input(event: InputEvent) -> void:
	if open != "" and event is InputEventKey and (event as InputEventKey).pressed and not (event as InputEventKey).echo \
			and (event as InputEventKey).keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		back()

func _go(to: String) -> void:
	page = to
	_note = ""
	_build()

func _build() -> void:
	if _root != null:
		_root.queue_free()
	_root = Control.new()
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.theme = UiStyle.menu_theme()
	add_child(_root)
	var dim := ColorRect.new()
	dim.color = Color(0.03, 0.02, 0.04, 0.55 if open == "pause" else 0.18)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.add_child(center)
	if open == "main" and page != "controls":
		center.anchor_right = 0.5                                 ## to the left, so the shop stands clear
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", UiStyle.parchment_box(28.0, "parch_tall"))
	card.custom_minimum_size = Vector2(760 if page == "controls" else 460, 0)
	center.add_child(card)
	_box = VBoxContainer.new()
	_box.add_theme_constant_override("separation", 9)
	card.add_child(_box)
	match page:
		"controls":
			_controls()
		"settings":
			_settings()
		"credits":
			_credits()
		"confirm":
			_title(String(_ask["text"]), 17)
			_button(String(_ask["yes"]), "stop", _ask["do"])
			_button("No, go back", "paper", func() -> void: _go(""))
		_:
			if open == "main":
				_main()
			else:
				_pause()
	_fit_card.call_deferred(card)

## A card taller than the screen (a phone on its side) is drawn smaller, about its middle, so all of it shows.
func _fit_card(card: Control) -> void:
	await get_tree().process_frame                           ## (laid out first: its real size)
	if not is_instance_valid(card) or not card.is_inside_tree() or not is_instance_valid(_root) or not _root.is_inside_tree():
		return
	var need := card.size.max(card.get_combined_minimum_size())
	var room := get_viewport().get_visible_rect().size - Vector2(16, 16)
	var f := minf(1.0, minf(room.y / maxf(need.y, 1.0), room.x / maxf(need.x, 1.0)))
	if f >= 1.0:
		return
	var holder := card.get_parent() as Control               ## (a container puts its child's scale back to 1: scale the holder)
	var area := Vector2(_root.size.x * (holder.anchor_right - holder.anchor_left), _root.size.y)      ## (it grew to the card: not its own size)
	holder.set_anchors_preset(Control.PRESET_TOP_LEFT)
	holder.position = Vector2(_root.size.x * holder.anchor_left, 0.0)
	holder.size = area / f
	holder.scale = Vector2(f, f)

func _title(text: String, size: int) -> void:
	var l := UiStyle.read_label(text, size)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.custom_minimum_size = Vector2(380, 0)
	_box.add_child(l)

func _button(text: String, kind: String, cb: Callable, on := true) -> Button:
	var b := Button.new()
	b.text = text
	b.disabled = not on
	b.custom_minimum_size = Vector2(0, 40)
	UiStyle.style_button(b, kind, 18)
	b.add_theme_font_size_override("font_size", 17)
	b.add_theme_color_override("font_disabled_color", Color(UiStyle.INK, 0.55))
	b.pressed.connect(cb)
	_box.add_child(b)
	return b

func _confirm(text: String, yes: String, then: Callable) -> void:
	_ask = {"text": text, "yes": yes, "do": then}
	_go("confirm")

func _main() -> void:
	_box.add_child(UiStyle.logo(0.95))
	_title("Pinecrest, winter 1956", 15)
	if _note != "":
		_title(_note, 14)
	var saved: int = game.saved_day()
	if saved > 0:
		_button("Continue: day %d" % saved, "go", func() -> void:
			close()
			game.menu_continue())
	_button("New game", "go" if saved <= 0 else "paper", func() -> void:
		var begin := func() -> void:
			close()
			game.menu_new()
		if game.has_save():
			_confirm("Start again? Your saved week will be lost.", "Yes, start a new game", begin)
		else:
			begin.call())
	_button("Settings", "paper", func() -> void: _go("settings"))
	_button("Controls", "paper", func() -> void: _go("controls"))
	_button("Credits", "paper", func() -> void: _go("credits"))
	if not OS.has_feature("web"):
		_button("Quit", "stop", func() -> void: get_tree().quit())

func _pause() -> void:
	_title("PAUSED", 24)
	_button("Resume", "go", close)
	var why: String = game.why_no_save()
	_button("Save game", "paper", func() -> void:
		_note = "Saved." if game.save_now() else "The game couldn't be saved."
		_build(), why == "")
	if why != "" or _note != "":
		_title(why if why != "" else _note, 14)
	_button("Controls", "paper", func() -> void: _go("controls"))
	_button("Settings", "paper", func() -> void: _go("settings"))
	_button("Save and main menu" if why == "" else "Main menu", "stop", func() -> void:
		if game.why_no_save() == "":
			game.save_now()
			close()
			game.to_main_menu()
		else:
			_confirm("Leave without saving? What has happened since this morning will be lost.", "Yes, leave", func() -> void:
				close()
				game.to_main_menu()))

func _controls() -> void:
	_title("CONTROLS", 22)
	var again := _make_replay()
	if again != null:
		_box.add_child(again)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.custom_minimum_size = Vector2(700, minf(430.0, _root.get_viewport_rect().size.y - 220.0))
	_box.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(list)
	for group: Array in (TOUCH_CONTROLS if Touch.on else CONTROLS):
		list.add_child(UiStyle.read_label(group[0], 17, Color(0.5, 0.17, 0.08)))
		var grid := GridContainer.new()
		grid.columns = 2
		grid.add_theme_constant_override("h_separation", 18)
		list.add_child(grid)
		for row: Array in group[1]:
			var what := UiStyle.read_label(row[0], 14)
			what.custom_minimum_size = Vector2(230, 0)
			grid.add_child(what)
			grid.add_child(_how(String(row[1])))
	_button("Back", "paper", back)

## How it's done: its keys as keycaps, the rest as words under them.
func _how(text: String) -> Control:
	var box := VBoxContainer.new()
	box.custom_minimum_size = Vector2(440, 0)
	var keys := HFlowContainer.new()
	var re := RegEx.new()
	re.compile("\\b(WASD|Space|Enter|Esc|Shift|[A-Z]|[0-9])\\b")
	for m in re.search_all(text):
		var found := m.get_string(1)
		for k: String in (["W", "A", "S", "D"] if found == "WASD" else [found]):
			keys.add_child(KeyCap.make(k, 0.7))
	if keys.get_child_count() > 0:
		box.add_child(keys)
	var words := UiStyle.read_label(text, 14)
	words.custom_minimum_size = Vector2(440, 0)
	if text.length() > 2:                                     ## (a lone key needs no words as well)
		box.add_child(words)
	return box

func _settings() -> void:
	_title("SETTINGS", 22)
	for pair: Array in [["Music", "music"], ["Sound", "sound"], ["Voices", "voice"]]:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 14)
		var name := UiStyle.read_label(pair[0], 16)
		name.custom_minimum_size = Vector2(90, 0)
		row.add_child(name)
		var s := HSlider.new()
		s.min_value = 0.0
		s.max_value = 1.0
		s.step = 0.05
		s.value = float({"music": Prefs.music, "sound": Prefs.sound, "voice": Prefs.voice}[pair[1]])
		s.custom_minimum_size = Vector2(260, 28)
		s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var which: String = pair[1]
		s.value_changed.connect(func(v: float) -> void:
			if which == "music":
				Prefs.music = v
			elif which == "voice":
				Prefs.voice = v
			else:
				Prefs.sound = v
			Prefs.apply_audio()
			Prefs.save_prefs())
		row.add_child(s)
		_box.add_child(row)
	_button("Full screen: %s" % ("on" if Prefs.fullscreen else "off"), "paper", func() -> void:
		Prefs.fullscreen = not Prefs.fullscreen
		Prefs.apply_screen()
		Prefs.save_prefs()
		_build())
	_button("Back", "paper", back)

## "Teach me the workbench tools again": every lesson comes back the next time there is work for its tool.
func _make_replay() -> Button:
	if open != "pause" or game == null or game.lessons.is_empty():
		return null
	var b := Button.new()
	b.name = "Replay"
	b.text = "Replay the tool lessons"
	UiStyle.style_button(b, "paper", 13)
	b.pressed.connect(func() -> void:
		game.lessons.clear()
		b.text = "They'll come again at the bench."
		b.disabled = true)
	return b

func _credits() -> void:
	_title("CREDITS", 22)
	_title("Worth a Fortune, made for OpenGame Game Jam #1.", 15)
	_title("3D models made with Meshy AI, some rebuilt or modelled in Blender.", 15)
	_title("Made with Godot Engine, (c) Godot Engine contributors, MIT licence.", 15)
	_button("Back", "paper", back)
