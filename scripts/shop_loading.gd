extends RefCounted
## The loading curtain inside the game, made to match the web page's own loading screen (web/shell_template.html): the same picture
## (with the page's shade and sign), the line under the sign, a tip, and the bar in the same dark wood frame. `fill` is the bar's gold: callers set
## its offset_right from 0 to 440 (its full width).

const TIPS := [
	"Turn a piece over: makers stamp the underside.",
	"Rest the loupe on anything that catches your eye.",
	"Someone at the door? Press C to check the porch camera.",
	"At the till, look right and press E to work at the bench. Q brings you back.",
	"Clean a copy and it gives itself away.",
	"Rent falls due every seventh day.",
]
const BAR_W := 520.0
const FRAME := 16.0

static func _label(text: String, size: int, col: Color) -> Label:
	var l := UiStyle.text_label(text, size, col)
	l.add_theme_font_override("font", UiStyle.ui_font())
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_color_override("font_outline_color", Color(0.06, 0.04, 0.03))
	l.add_theme_constant_override("outline_size", 6)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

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
	pic.texture = load("res://assets/ui/title_shop.jpg") as Texture2D
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	pic.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bg.add_child(pic)
	var g := Gradient.new()                                  ## the page's shade: dark above, clear through the middle, dark below
	g.offsets = PackedFloat32Array([0.0, 0.4, 0.55, 1.0])
	g.colors = PackedColorArray([Color(0.063, 0.039, 0.086, 0.62), Color(0.063, 0.039, 0.086, 0.0), Color(0.063, 0.039, 0.086, 0.0), Color(0.063, 0.039, 0.086, 0.9)])
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill_from = Vector2(0, 0)
	gt.fill_to = Vector2(0, 1)
	var shade := TextureRect.new()
	shade.texture = gt
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bg.add_child(shade)
	var sign := TextureRect.new()                            ## the sign, a third of the width as on the page (not the whole screen's)
	sign.texture = load("res://assets/ui/title/logo_load.png") as Texture2D
	sign.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	sign.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	sign.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	sign.anchor_left = 0.34
	sign.anchor_right = 0.66
	sign.anchor_top = 0.025
	sign.anchor_bottom = 0.025 + 0.32 * 0.507 * 16.0 / 9.0     ## (its shape: 900 by 456, on a 16:9 screen)
	sign.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bg.add_child(sign)
	var line := _label("A second-hand shop in a snowed-in mountain town", 13, Color(0.953, 0.851, 0.769))
	line.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	line.anchor_top = 0.335                                  ## (just under the sign, where the page puts it)
	line.anchor_bottom = 0.335
	line.offset_top = -10
	line.offset_bottom = 10
	bg.add_child(line)
	var foot := VBoxContainer.new()                          ## the tip, the bar, what it says, the credit
	foot.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	foot.offset_top = -170
	foot.offset_bottom = -14
	foot.alignment = BoxContainer.ALIGNMENT_END
	foot.add_theme_constant_override("separation", 8)
	foot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bg.add_child(foot)
	var tip := _label(TIPS[0], 13, Color(1.0, 0.89, 0.682))
	foot.add_child(tip)
	var bar := Control.new()                                 ## the bar, in its frame
	bar.custom_minimum_size = Vector2(BAR_W + FRAME * 2.0, 16.0 + FRAME * 2.0)
	bar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	foot.add_child(bar)
	var frame := NinePatchRect.new()
	frame.texture = load("res://assets/ui/dark_long.png") as Texture2D
	frame.patch_margin_left = 18
	frame.patch_margin_right = 18
	frame.patch_margin_top = 18
	frame.patch_margin_bottom = 18
	frame.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_child(frame)
	var track := ColorRect.new()
	track.color = Color(0.102, 0.051, 0.027)
	track.clip_contents = true
	track.position = Vector2(FRAME, FRAME)
	track.size = Vector2(BAR_W, 16.0)
	track.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_child(track)
	var fill := ColorRect.new()
	fill.color = Color(0.79, 0.56, 0.21)
	fill.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE)
	fill.offset_right = 0
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	track.add_child(fill)
	var gold := Gradient.new()                               ## the same gold, light on top and darker below, as the page's
	gold.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	gold.colors = PackedColorArray([Color(0.965, 0.812, 0.478), Color(0.788, 0.561, 0.208), Color(0.557, 0.353, 0.114)])
	var gold_t := GradientTexture2D.new()
	gold_t.gradient = gold
	gold_t.fill_from = Vector2(0, 0)
	gold_t.fill_to = Vector2(0, 1)
	var sheen := TextureRect.new()
	sheen.texture = gold_t
	sheen.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	sheen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sheen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fill.add_child(sheen)
	var word := _label("Opening up the shop...", 13, UiStyle.CREAM)
	foot.add_child(word)
	foot.add_child(_label("Made with Godot Engine, © Godot Engine contributors, MIT licence", 9, Color(0.725, 0.655, 0.678)))
	var turn := curtain.create_tween().set_loops()           ## the tips turn over as the page's do
	turn.tween_interval(4.0)
	turn.tween_property(tip, "modulate:a", 0.0, 0.4)
	turn.tween_callback(func() -> void: tip.text = TIPS[(TIPS.find(tip.text) + 1) % TIPS.size()])
	turn.tween_property(tip, "modulate:a", 1.0, 0.4)
	return {"curtain": curtain, "bg": bg, "word": word, "fill": fill, "bar": bar}
