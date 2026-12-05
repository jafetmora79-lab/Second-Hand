extends Node
class_name LatePack
## The web build's second download. The first pack (index.pck) holds what the menu and the tutorial's first caller need; this one
## (late.pck: the rest of the cast, the other antiques) is fetched while the menu is up and mounted when it is here. It lives under the
## tree's root so it carries on across the scene reload that the main menu does. Where the file isn't served (a one-pack build) nothing
## asks for it: see Main._start_up.

static var inst: LatePack

var mounted := false
var failed := false
var _http: HTTPRequest
var _tries := 0

## Starts the download if it hasn't started (once: asking again returns the same one).
static func ensure(tree: SceneTree) -> LatePack:
	if inst == null or not is_instance_valid(inst):
		inst = LatePack.new()
		inst.name = "LatePack"
		tree.root.add_child.call_deferred(inst)
		inst.begin.call_deferred()
	elif inst.failed:
		inst.failed = false
		inst._tries = 0
		inst.begin.call_deferred()
	return inst

func begin() -> void:
	for a in OS.get_cmdline_user_args():                    ## (a test run from a local file)
		if String(a).begins_with("--late-pack="):
			mounted = ProjectSettings.load_resource_pack(String(a).substr(12))
			failed = not mounted
			return
	if not OS.has_feature("web"):
		failed = true
		return
	_fetch()

## 0..1
func progress() -> float:
	if mounted:
		return 1.0
	if _http != null and is_instance_valid(_http) and _http.get_body_size() > 0:
		return clampf(float(_http.get_downloaded_bytes()) / float(_http.get_body_size()), 0.0, 0.99)
	return 0.0

func _fetch() -> void:
	_http = HTTPRequest.new()
	_http.download_file = "user://late.pck"
	_http.download_chunk_size = 4 * 1024 * 1024              ## (the browser's HTTPRequest takes one chunk a frame: 64 KB a frame made 24 MB last for minutes on a slow screen)
	_http.accept_gzip = false                                ## (the pack is plain: a host that compresses it on the way made the engine's own unpacking fail, and the stock never came)
	add_child(_http)
	_http.request_completed.connect(_done)
	var url := String(JavaScriptBridge.eval("new URL('late.pck', location.href).href"))
	if _http.request(url) != OK:
		_done(HTTPRequest.RESULT_CANT_CONNECT, 0, PackedStringArray(), PackedByteArray())

func _done(result: int, code: int, _headers: PackedStringArray, _body: PackedByteArray) -> void:
	if _http != null and is_instance_valid(_http):
		_http.queue_free()
	if result == HTTPRequest.RESULT_SUCCESS and code == 200 and ProjectSettings.load_resource_pack("user://late.pck"):
		mounted = true
		return
	_tries += 1
	if _tries > 5:
		failed = true
		return
	await get_tree().create_timer(2.0 * _tries).timeout
	_fetch()
