extends SceneTree
## The nine letters and newspapers: their pictures load as supplied, are shown whole, centred, in proportion and unfiltered, with the
## HUD out of the way; they can be turned, brought closer, closed and read again from the ledger.
## Headless: godot --headless -s tests/documents.gd. Windowed it also saves tools/shots/doc_<height>_<id>.png (use --resolution).
var g: Node3D
var fails := 0
func _initialize() -> void:
	call_deferred("run")
func check(ok: bool, what: String) -> void:
	print("ok   " if ok else "FAIL ", what)
	if not ok:
		fails += 1
func frames(n: int) -> void:
	for i in n:
		await process_frame
func key(code: int) -> void:
	var e := InputEventKey.new()
	e.keycode = code
	e.pressed = true
	Input.parse_input_event(e)
	await frames(3)
func shot(n: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://tools/shots/doc_%d_%s.png" % [root.size.y, n])
func run() -> void:
	g = (load("res://main.tscn") as PackedScene).instantiate()
	g.cinematics = false
	g.seed_override = 21
	root.add_child(g)
	await frames(30)
	g.skip_tips()
	g.visits.next_in = -1.0
	check(DocumentView.FILES.keys() == Story.POST.keys(), "a picture for each of the nine documents, in order")
	var all: Array = Story.POST.keys()
	g.ui.show_post(all)
	await frames(6)
	var view: DocumentView = g.ui._post
	check(g.ui.reading() and view.mouse_filter == Control.MOUSE_FILTER_STOP, "the post opens over everything")
	for i in all.size():
		var id: String = all[i]
		await frames(6)
		var t: Texture2D = view._sheet.texture
		var img := t.get_image()
		check(view.current() == id and t.get_size() == Vector2(1152, 1248), "%s: its own page at 1152 x 1248" % id)
		var orig := Image.load_from_file(ProjectSettings.globalize_path("res://art_src/documents/%02d_%s.png" % [i + 1, DocumentView.FILES[id].substr(3)]))
		var worst := 0.0
		for y in range(0, 1248, 7):
			for x in range(0, 1152, 7):
				var c1 := img.get_pixel(x, y)
				var c2 := orig.get_pixel(x, y)
				if c2.a > 0.99 and c1.a > 0.99:
					worst = maxf(worst, maxf(absf(c1.r - c2.r), maxf(absf(c1.g - c2.g), absf(c1.b - c2.b))))
		check(worst < 0.07, "%s: the sheet put together from paper and ink matches the original picture (off by at most %.3f)" % [id, worst])
		check(img.get_pixel(0, 0).a == 0.0 and img.get_pixel(1151, 1247).a == 0.0 and img.get_pixel(576, 624).a == 1.0,
			"%s: transparent round the paper, solid on it" % id)
		var r: Rect2 = view._sheet.get_global_rect()
		var screen: Vector2 = view.size
		check(r.position.x >= 8 and r.position.y >= 0 and r.end.x <= screen.x - 8 and r.end.y <= screen.y - 50
			and absf(r.get_center().x - screen.x * 0.5) < 2.0, "%s: whole, centred, clear of the edges and buttons %s in %s" % [id, r, screen])
		check(absf(r.size.x / r.size.y - 1152.0 / 1248.0) < 0.002 and view._sheet.texture_filter == CanvasItem.TEXTURE_FILTER_NEAREST,
			"%s: in proportion, nearest filtering" % id)
		var per := root.get_final_transform().get_scale().x
		print("     shown at %.3f of its pixels (%d x %d on a %d-high screen)" % [r.size.x * per / 1152.0, roundi(r.size.x * per), roundi(r.size.y * per), root.size.y])
		check(not g.ui._hours_row.visible or g.ui._hours_row.modulate.a == 0.0, "%s: the HUD stands aside" % id)
		await shot(id)
		if i == 0:
			view.toggle_zoom()
			await frames(3)
			var z: Rect2 = view._sheet.get_global_rect()
			check(z.size.x > r.size.x * 1.3, "zoom brings it closer (%d wide from %d)" % [z.size.x, r.size.x])
			await shot("zoom")
			view.pan(Vector2(0, -100000))
			var tall: bool = view._sheet.size.y > view._frame.size.y
			check(not tall or absf(view._sheet.position.y + view._sheet.size.y - view._frame.size.y) < 1.5,
				"dragged to the foot, and no further (sheet %d, space %d)" % [view._sheet.size.y, view._frame.size.y])
			await key(KEY_ESCAPE)
			check(is_instance_valid(view) and not view.zoomed, "Escape steps back to the whole page")
		await key(KEY_SPACE)
	await frames(3)
	check(not g.ui.reading(), "after the last, it is put away")
	await frames(3)
	check(g.ui._hours_row.modulate.a == 1.0, "and the HUD is back")
	# the ledger: only what has come, each can be opened, closed and opened again
	g.story.state["mail"] = ["paper_estate", "letter_vale", "paper_theft"]
	g.ui.toggle_ledger()
	g.ui._ledger_tab = "post"
	g.ui._fill_ledger()
	await frames(6)
	var pages: Array = g.ui._ledger_body.find_children("*", "TextureButton", true, false).filter(func(b: Node) -> bool: return not b.is_queued_for_deletion())
	check(pages.map(func(b: Node) -> String: return String(b.name)) == ["paper_theft", "letter_vale", "paper_estate"], "the ledger holds what has come, newest first")
	await shot("ledger")
	for k in 2:
		(pages[1] as TextureButton).pressed.emit()
		await frames(6)
		var open: DocumentView = g.ui._document
		check(open != null and open.current() == "letter_vale", "opened from the ledger (time %d)" % (k + 1))
		if k == 0:
			await shot("from_ledger")
		await key(KEY_ESCAPE)
		await frames(3)
		check((g.ui._document == null) and g.ui._ledger != null, "closed, back at the ledger")
	g.ui.toggle_ledger()
	check(g.story.state["found"].is_empty(), "looking at pages adds no evidence")
	print("RESULT: documents, %d failures" % fails)
	quit(1 if fails > 0 else 0)
