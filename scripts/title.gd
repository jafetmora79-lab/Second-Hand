extends Control

const ShopLoading = preload("res://scripts/shop_loading.gd")

var menus := Menus.new()
var entering := false

func _ready() -> void:
	var picture := TextureRect.new()
	picture.texture = load("res://assets/ui/title_shop.jpg")
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	picture.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(picture)
	Prefs.load_prefs()
	Prefs.apply_audio()
	Prefs.apply_screen()
	Touch.on = Touch.handheld()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	Input.emulate_mouse_from_touch = true
	var window := get_window()
	Touch.fit(window)
	window.size_changed.connect(_fit)
	Sound.attach(self)
	Sound.music("title", 0.0)
	Sound.room(true)
	menus.game = self
	add_child(menus)
	menus.show_main()
	await get_tree().process_frame
	Perf.mark("title menu ready")
	if OS.has_feature("web"):
		JavaScriptBridge.eval("window.gameLoadDone && window.gameLoadDone()")

func _fit() -> void:
	Touch.fit(get_window())

func has_save() -> bool:
	return WeekFile.exists()

func saved_day() -> int:
	return WeekFile.day()

func menu_continue() -> void:
	_enter("continue")

func menu_new() -> void:
	_enter("new")

func _enter(action: String) -> void:
	if entering:
		return
	entering = true
	var loading := ShopLoading.show_on(self)
	loading["word"].text = "Building the shop…"
	loading["fill"].get_parent().hide()
	if DisplayServer.get_name() == "headless":
		await get_tree().process_frame
	else:
		await RenderingServer.frame_post_draw
	get_tree().set_meta("shop_entry", action)
	var error := get_tree().change_scene_to_file("res://main.tscn")
	if error != OK:
		entering = false
		get_tree().remove_meta("shop_entry")
		loading["curtain"].queue_free()
		menus.show_main()
		menus.set_notice("The shop could not be opened. Try again.")
