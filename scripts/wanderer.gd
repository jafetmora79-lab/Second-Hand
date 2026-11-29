extends Node3D
class_name Wanderer
## An animal that lives out in the snow: it ambles to a spot inside its patch, stands a while, and ambles on. A flier circles its
## patch overhead instead. Looks only: its own dice, and it never touches the game's.

var patch := Rect2()                 ## where it keeps to, in (x, z)
var speed := 0.8
var flies := false
var height := 0.0
var body: Node3D                     ## the model (facing +z), a child of this node
var dice := RandomNumberGenerator.new()
var _target := Vector2.ZERO
var _rest := 0.0
var _angle := 0.0

func start(seed_value: int) -> void:
	dice.seed = seed_value
	position = Vector3(dice.randf_range(patch.position.x, patch.end.x), height, dice.randf_range(patch.position.y, patch.end.y))
	rotation.y = dice.randf() * TAU
	_angle = dice.randf() * TAU
	_rest = dice.randf_range(0.0, 3.0)
	_target = Vector2(position.x, position.z)
	if flies:
		RavenFlight.rig(body)
	else:
		_rest = dice.randf_range(0.05, 0.8)                      ## off they go soon after the shot opens

func _process(delta: float) -> void:
	if flies:                                                    ## round and round the patch's middle, rising and falling a little
		var r := patch.size * 0.5
		_angle += delta * speed / maxf(r.x, 1.0)
		var mid := patch.get_center()
		var next := Vector3(mid.x + cos(_angle) * r.x, height + sin(_angle * 3.0) * 0.5, mid.y + sin(_angle) * r.y)
		var d := next - position
		if Vector2(d.x, d.z).length() > 0.001:
			rotation.y = atan2(d.x, d.z)
		position = next
		return
	if _rest > 0.0:
		_rest -= delta
		if _rest <= 0.0:
			_target = Vector2(dice.randf_range(patch.position.x, patch.end.x), dice.randf_range(patch.position.y, patch.end.y))
			People.play(body, "walk")
		return
	var to := _target - Vector2(position.x, position.z)
	var step := speed * delta
	if to.length() <= step:
		_rest = dice.randf_range(2.0, 8.0)
		if not People.play(body, "idle"):
			People.stop(body)
		return
	rotation.y = lerp_angle(rotation.y, atan2(to.x, to.y), minf(1.0, delta * 4.0))
	position += Vector3(to.x, 0, to.y).normalized() * step
