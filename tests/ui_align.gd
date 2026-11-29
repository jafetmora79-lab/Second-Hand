extends SceneTree
## Is the text centred in its boxes? Draws every kind of button at both text sizes, a label in a parchment card, a HUD plaque's text
## and a key cap, each with its text in pure magenta, finds the magenta (capital letters only, "HAMBURG"), and reports how far the ink's
## middle sits from the box's: + is too low / too far right. Fails past 1.5 px. Run windowed: godot --path . -s tests/ui_align.gd
## (also saves tools/shots/ui_align.png).
const MAGENTA := Color(1, 0, 1)
var fails := 0
func _initialize() -> void:
	call_deferred("run")
func run() -> void:
	var ui := Control.new()                                  ## the game's theme, as ShopUi has it
	ui.size = Vector2(1280, 720)
	ui.theme = UiStyle.menu_theme()
	root.add_child(ui)
	var bg := ColorRect.new()
	bg.color = Color(0.1, 0.1, 0.12)
	bg.size = Vector2(1280, 720)
	ui.add_child(bg)
	var items: Array = []                                  ## [name, Control, rect getter]
	var x := 20.0
	var y := 20.0
	for size: int in [15, 18]:
		for kind: String in ["wood", "go", "stop", "paper", "dark"]:
			var b := Button.new()
			b.text = "HAMBURG"
			UiStyle.style_button(b, kind, size)
			for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
				b.add_theme_color_override(c, MAGENTA)
			b.custom_minimum_size = Vector2(220, 36 if size == 15 else 44)
			b.position = Vector2(x, y)
			ui.add_child(b)
			items.append(["button %s %d" % [kind, UiStyle.px(size)], b])
			y += 60
		x += 260
		y = 20
	# a label on a parchment card (the appraisal, the repair card)
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", UiStyle.parchment_box(14.0))
	card.position = Vector2(560, 20)
	ui.add_child(card)
	var lab := Label.new()
	lab.text = "HAMBURG"
	lab.add_theme_font_override("font", UiStyle.ui_font())
	lab.add_theme_font_size_override("font_size", UiStyle.px(12))
	lab.add_theme_color_override("font_color", MAGENTA)
	card.add_child(lab)
	items.append(["card label 16 (in its line)", lab])
	var lab2 := Label.new()
	lab2.text = "HAMBURG"
	lab2.add_theme_font_override("font", UiStyle.ui_font())
	UiStyle.fit_label(lab2, UiStyle.px(18))
	lab2.add_theme_color_override("font_color", MAGENTA)
	lab2.position = Vector2(560, 120)
	ui.add_child(lab2)
	items.append(["label 24 (in its line)", lab2])
	for ts: int in [39, 52]:                                 ## titles, in the bold
		var tl := UiStyle.title_label("HAMBURG", ts, MAGENTA)
		tl.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0))
		tl.position = Vector2(900, 300 + (ts - 32) * 6)
		ui.add_child(tl)
		items.append(["title %d (in its line)" % ts, tl])
	# hand-drawn: a plaque's text and a key cap
	var canvas := Control.new()
	canvas.size = Vector2(1280, 720)
	ui.add_child(canvas)
	var plaque := Rect2(560, 200, 260, 46)
	var plaque2 := Rect2(560, 270, 200, 40)
	canvas.draw.connect(func() -> void:
		canvas.draw_style_box(UiStyle.wood_box(0.0, "dark_long"), plaque)
		canvas.draw_string(UiStyle.ui_font(), Vector2(plaque.position.x + 20, UiStyle.baseline_in(plaque.position.y, plaque.size.y - 2.0, 26)), "HAMBURG", HORIZONTAL_ALIGNMENT_LEFT, -1, 26, MAGENTA)
		canvas.draw_style_box(UiStyle.wood_box(0.0, "dark_long"), plaque2)
		canvas.draw_string(UiStyle.ui_font(), Vector2(plaque2.position.x + 20, UiStyle.baseline_in(plaque2.position.y, plaque2.size.y - 2.0, 13)), "HAMBURG", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, MAGENTA)
		UiStyle.key_cap(canvas, Vector2(900, 230), "E", 13))
	for i in 6:
		await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_viewport().get_texture().get_image()
	img.save_png("res://tools/shots/ui_align.png")
	for it: Array in items:
		var c: Control = it[1]
		report(img, it[0], Rect2(c.global_position, c.size), c is Button)
	report(img, "plaque text 26", plaque.grow_side(SIDE_BOTTOM, -2.0), false)
	report(img, "plaque text 13", plaque2.grow_side(SIDE_BOTTOM, -2.0), false)
	print("RESULT: ui_align, %d failures" % fails)
	quit(1 if fails > 0 else 0)
## The magenta ink's bounds within `r`, against `r`'s middle.
func report(img: Image, what: String, r: Rect2, horizontal: bool) -> void:
	var lo := Vector2i(99999, 99999)
	var hi := Vector2i(-1, -1)
	for yy in range(int(r.position.y), int(r.end.y)):
		for xx in range(int(r.position.x), int(r.end.x)):
			var p := img.get_pixel(xx, yy)
			if p.r > 0.8 and p.b > 0.8 and p.g < 0.3:
				lo = Vector2i(mini(lo.x, xx), mini(lo.y, yy))
				hi = Vector2i(maxi(hi.x, xx), maxi(hi.y, yy))
	if hi.x < 0:
		print("FAIL %s: no text found" % what)
		fails += 1
		return
	var dy := (lo.y + hi.y + 1) * 0.5 - (r.position.y + r.size.y * 0.5)
	var dx := (lo.x + hi.x + 1) * 0.5 - (r.position.x + r.size.x * 0.5)
	var ok := absf(dy) <= 1.5 and (not horizontal or absf(dx) <= 1.5)
	if not ok:
		fails += 1
	print("%s %s: capitals %d px tall; off the middle by %+.1f px down%s" % ["ok  " if ok else "FAIL", what, hi.y - lo.y + 1, dy, (", %+.1f px right" % dx) if horizontal else ""])
