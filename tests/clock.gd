extends SceneTree
## The shop's wall clock: its hands turn on the dial's centre pin, lie on the dial (not floating off it), and tell the hour like a real clock.
## Run: godot --headless -s tests/clock.gd
var fails := 0

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, what: String) -> void:
	print(("ok   " if ok else "FAIL ") + what)
	if not ok:
		fails += 1

func run() -> void:
	var shop := Node3D.new()
	root.add_child(shop)
	var props := Shop._furnish(shop)
	var hands: Array = props["clock_hands"]
	check(hands.size() == 2, "two hands")
	var holder: Node3D = null
	for n in shop.get_children():
		if n is Node3D and (n as Node3D).position.distance_to(Vector3(-1.25, 1.42, -3.8)) < 0.001:
			holder = n
	check(holder != null, "the clock is in the shop")
	var box := Shop.prop_box(holder)
	var h: Node3D = hands[0]
	var m: Node3D = hands[1]
	check(h.position.is_equal_approx(m.position), "both hands share one pivot")
	check(absf(h.position.x - box.get_center().x) < 0.01, "pivot is on the dial's centre line (%.4f vs %.4f)" % [h.position.x, box.get_center().x])
	var dz := Shop._front_z(holder, h.position.x, h.position.y)
	check(absf(h.position.z - dz) < 0.002, "pivot sits on the dial surface (%.4f vs %.4f)" % [h.position.z, dz])
	check(h.position.z < box.end.z - 0.02, "not floating at the case's front")
	Shop.set_clock(hands, 3.0)
	check(absf(wrapf(-h.rotation.z, 0.0, TAU) - TAU / 4.0) < 0.001 and absf(m.rotation.z) < 0.001, "3:00 -> hour hand to 3, minute hand up")
	Shop.set_clock(hands, 6.5)
	check(absf(wrapf(-h.rotation.z, 0.0, TAU) - TAU * 6.5 / 12.0) < 0.001, "6:30 -> hour hand halfway 6..7")
	check(absf(wrapf(-m.rotation.z, 0.0, TAU) - PI) < 0.001, "6:30 -> minute hand at 6")
	Shop.set_clock(hands, 15.25)
	check(absf(wrapf(-h.rotation.z, 0.0, TAU) - TAU * 3.25 / 12.0) < 0.001, "15:15 -> hour hand just past 3")
	quit(1 if fails > 0 else 0)
