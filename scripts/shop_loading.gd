extends RefCounted

static func show_on(parent: Node) -> Dictionary:
	var curtain := CanvasLayer.new()
	curtain.layer = 100
	parent.add_child(curtain)
	var bg := ColorRect.new()
	bg.color = Color(0.106, 0.078, 0.125)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_STOP              ## (nothing under it is pressed meanwhile)
	curtain.add_child(bg)
	var pic := TextureRect.new()
	pic.texture = load("res://assets/ui/boot_splash.png") as Texture2D
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	pic.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bg.add_child(pic)
	var word := UiStyle.text_label("Opening up the shop...", 13, UiStyle.CREAM)
	word.add_theme_font_override("font", UiStyle.ui_font())
	word.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	word.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	word.offset_top = -64
	word.offset_bottom = -30
	word.add_theme_color_override("font_outline_color", Color(0.06, 0.04, 0.03))
	word.add_theme_constant_override("outline_size", 6)
	bg.add_child(word)
	var track := ColorRect.new()                              ## the bar: one run from empty to full, the menu ready at the end
	track.color = Color(0.1, 0.05, 0.03)
	track.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	track.offset_left = -220
	track.offset_right = 220
	track.offset_top = -96
	track.offset_bottom = -80
	bg.add_child(track)
	var fill := ColorRect.new()
	fill.color = Color(0.9, 0.7, 0.35)
	fill.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE)
	fill.offset_right = 0
	track.add_child(fill)
	return {"curtain": curtain, "bg": bg, "word": word, "fill": fill}
