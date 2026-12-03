extends RefCounted
class_name Perf
## Start-up and preparation timing, off unless the game is run with `-- --perf` (godot --path . -- --perf [--perf-quit]).
## Prints "[perf]" lines and keeps per-stage totals, so a change to the loading pipeline is judged on measured time.

static var on := OS.get_cmdline_user_args().has("--perf") or (OS.has_feature("web") and bool(JavaScriptBridge.eval("location.search.indexOf('perf') >= 0")))   ## (on the web: add ?perf to the address)
static var sums := {}
static var menu_ready := -1                 ## when the menu became usable (ms since the engine started)

## A moment in the start-up, as milliseconds since the engine started.
static func mark(label: String) -> void:
	if label.contains("menu ready"):
		menu_ready = Time.get_ticks_msec()
	if on:
		print("[perf] %7d ms  %s" % [Time.get_ticks_msec(), label])

## Adds the time since `t0` (Time.get_ticks_usec) to the named stage's total.
static func add(key: String, t0: int) -> void:
	if on:
		var a: Array = sums.get(key, [0, 0, 0])
		var d := Time.get_ticks_usec() - t0
		a[0] += d
		a[1] += 1
		a[2] = maxi(int(a[2]), d)
		sums[key] = a

## Frame times while preparation runs: how many frames came late.
static var frames := 0
static var late25 := 0
static var late50 := 0
static var worst := 0.0
static func frame(delta: float) -> void:
	if on:
		frames += 1
		late25 += 1 if delta > 0.025 else 0
		late50 += 1 if delta > 0.05 else 0
		worst = maxf(worst, delta)

static func now() -> int:
	return Time.get_ticks_usec() if on else 0

static func report() -> void:
	if not on:
		return
	var keys := sums.keys()
	keys.sort()
	for k: String in keys:
		print("[perf]   %-36s %8.0f ms total  %6.1f ms mean  %6.1f ms worst  (%d calls)" % [k, sums[k][0] / 1000.0, sums[k][0] / 1000.0 / maxf(1.0, sums[k][1]), sums[k][2] / 1000.0, sums[k][1]])
	print("[perf] frames while preparing: %d, over 25 ms: %d, over 50 ms: %d, worst %.0f ms" % [frames, late25, late50, worst * 1000.0])
	print("[perf] static memory %.0f MB" % (OS.get_static_memory_usage() / 1048576.0))
