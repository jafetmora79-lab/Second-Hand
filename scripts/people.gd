extends RefCounted
class_name People
## The townsfolk who come through the door. Each has a look and a temperament that drives how they haggle; what they say lives in
## data/dialogue/<id>.json (scripts/dialogue/dialogue_manager.gd).
## - belief: how much they think their things are worth, against the truth (under 1: they undervalue it, over 1: they think it is treasure).
## - floor: the lowest share of their own belief they will take.  - patience: how many counter-offers they sit through.
## Meshy characters replace the stand-ins when assets/people/<id>.glb exists.

const FOLK := {
	"trapper": {"name": "Old Amos", "coat": Color(0.38, 0.27, 0.18), "hat": Color(0.45, 0.36, 0.25), "skin": Color(0.86, 0.68, 0.55), "height": 1.72,
		"belief": 0.8, "floor": 0.7, "patience": 4},
	"collector": {"name": "Miss Vale", "coat": Color(0.66, 0.52, 0.36), "hat": Color(0.62, 0.12, 0.12), "skin": Color(0.9, 0.74, 0.62), "height": 1.68,
		"belief": 1.35, "floor": 0.88, "patience": 2},
	"widow": {"name": "Mrs. Holt", "coat": Color(0.3, 0.32, 0.4), "hat": Color(0.2, 0.2, 0.25), "skin": Color(0.88, 0.72, 0.62), "height": 1.6,
		"belief": 0.7, "floor": 0.6, "patience": 5},
	"kid": {"name": "Toby", "coat": Color(0.2, 0.42, 0.55), "hat": Color(0.85, 0.55, 0.15), "skin": Color(0.92, 0.76, 0.64), "height": 1.4,
		"belief": 1.1, "floor": 0.5, "patience": 3},
	"drifter": {"name": "A stranger", "coat": Color(0.18, 0.18, 0.2), "hat": Color(0.12, 0.12, 0.14), "skin": Color(0.8, 0.64, 0.52), "height": 1.82,
		"belief": 1.25, "floor": 0.45, "patience": 2},
}

## Passers-by with something to sell: no story of their own, any kind of piece, a few extra chances to make money each day.
const PASSERS := {
	"hiker": {"model": "adventurer", "name": "A hiker", "coat": Color(0.34, 0.22, 0.14), "hat": Color(0.4, 0.27, 0.16), "skin": Color(0.86, 0.68, 0.55), "height": 1.78,
		"belief": 1.0, "floor": 0.65, "patience": 3},
	"peddler": {"model": "peddler", "name": "A peddler", "coat": Color(0.38, 0.25, 0.14), "hat": Color(0.3, 0.3, 0.3), "skin": Color(0.84, 0.66, 0.54), "height": 1.76,
		"belief": 1.2, "floor": 0.6, "patience": 4},
	"craftswoman": {"model": "craftswoman", "name": "A craftswoman", "coat": Color(0.42, 0.22, 0.18), "hat": Color(0.55, 0.18, 0.16), "skin": Color(0.88, 0.72, 0.6), "height": 1.65,
		"belief": 1.05, "floor": 0.75, "patience": 3},
	"oldwoman": {"model": "oldwoman", "name": "An old woman", "coat": Color(0.4, 0.24, 0.16), "hat": Color(0.5, 0.2, 0.15), "skin": Color(0.88, 0.72, 0.62), "height": 1.57,
		"belief": 0.75, "floor": 0.65, "patience": 5},
	"youngman": {"model": "youngman", "name": "A young man", "coat": Color(0.45, 0.28, 0.14), "hat": Color(0.32, 0.2, 0.12), "skin": Color(0.9, 0.72, 0.58), "height": 1.78,
		"belief": 0.9, "floor": 0.55, "patience": 2},
}

## People who come to take, not to trade. They ring like anyone else; let them in and they go for the till.
const ROBBERS := {
	"robber": {"name": "A man in a balaclava", "coat": Color(0.2, 0.28, 0.2), "hat": Color(0.08, 0.08, 0.08), "skin": Color(0.8, 0.64, 0.52), "height": 1.85},
}

## Characters of the Harlan affair (scripts/story.gd). They only come when the story brings them.
const STORY := {
	"sheriff": {"name": "Sheriff Reed", "coat": Color(0.36, 0.25, 0.16), "hat": Color(0.3, 0.2, 0.12), "skin": Color(0.86, 0.68, 0.55), "height": 1.8},
	"mercer": {"name": "Victor Mercer", "coat": Color(0.22, 0.22, 0.24), "hat": Color(0.6, 0.6, 0.62), "skin": Color(0.88, 0.72, 0.62), "height": 1.76},
}

## People who come to buy: what they collect, how well they pay, and how sharp their eye is for a copy.
const BUYERS := {
	"collector_b": {"name": "Mr. Pell, a collector", "coat": Color(0.25, 0.3, 0.26), "hat": Color(0.3, 0.22, 0.15), "skin": Color(0.84, 0.7, 0.6), "height": 1.75,
		"want": ["instruments", "watches"], "pays": 1.35, "patience": 3, "eye": 1.0},
	"decorator": {"name": "Jo, from the lodge", "coat": Color(0.55, 0.25, 0.28), "hat": Color(0.9, 0.86, 0.78), "skin": Color(0.9, 0.75, 0.64), "height": 1.66,
		"want": ["household", "curios", "folk art"], "pays": 1.25, "patience": 3, "eye": 0.6},
	"ranger": {"model": "adventurer", "name": "Ranger Pike", "coat": Color(0.3, 0.34, 0.26), "hat": Color(0.3, 0.27, 0.2), "skin": Color(0.86, 0.68, 0.55), "height": 1.78,
		"want": ["curios", "folk art", "instruments"], "pays": 1.2, "patience": 3, "eye": 0.8},
	"teacher": {"model": "oldwoman", "name": "Miss Ames, the schoolteacher", "coat": Color(0.2, 0.25, 0.4), "hat": Color(0.4, 0.2, 0.2), "skin": Color(0.88, 0.72, 0.62), "height": 1.62,
		"want": ["toys", "household", "watches"], "pays": 1.15, "patience": 4, "eye": 0.7},
}
## Who may come to buy, in the order they are tried. (Pell and Jo have their own stories; the others are townsfolk with a want.)
const BUYER_POOL := ["collector_b", "decorator", "ranger", "teacher"]

static func figure(info: Dictionary, id: String) -> Node3D:
	var root := Node3D.new()
	root.name = "Customer"
	var path := "res://assets/people/%s.glb" % String(info.get("model", id))
	if ResourceLoader.exists(path):
		var m := (load(path) as PackedScene).instantiate() as Node3D
		root.add_child(m)
		var box := AABB()
		var first := true
		for mi in m.find_children("*", "MeshInstance3D", true, false):
			var b := (mi as MeshInstance3D).get_aabb()
			box = b if first else box.merge(b)
			first = false
		var s := float(info["height"]) / maxf(box.size.y, 0.01)
		m.scale = Vector3.ONE * s
		m.position = Vector3(-box.get_center().x * s, -box.position.y * s, -box.get_center().z * s)
		return root
	var h := float(info["height"])
	var coat := StandardMaterial3D.new()
	coat.albedo_color = info["coat"]
	coat.roughness = 0.9
	var skin := StandardMaterial3D.new()
	skin.albedo_color = info["skin"]
	var hat := StandardMaterial3D.new()
	hat.albedo_color = info["hat"]
	var body := MeshInstance3D.new()
	var cap := CapsuleMesh.new()
	cap.radius = 0.24
	cap.height = h * 0.78
	body.mesh = cap
	body.material_override = coat
	body.position = Vector3(0, h * 0.39, 0)
	root.add_child(body)
	var head := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.13
	sm.height = 0.28
	head.mesh = sm
	head.material_override = skin
	head.position = Vector3(0, h * 0.86, 0)
	root.add_child(head)
	var top := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.12
	cm.bottom_radius = 0.15
	cm.height = 0.12
	top.mesh = cm
	top.material_override = hat
	top.position = Vector3(0, h * 0.86 + 0.12, 0)
	root.add_child(top)
	for ex: float in [-0.045, 0.045]:
		var eye := MeshInstance3D.new()
		var em := SphereMesh.new()
		em.radius = 0.016
		em.height = 0.032
		eye.mesh = em
		var ek := StandardMaterial3D.new()
		ek.albedo_color = Color(0.08, 0.07, 0.07)
		eye.material_override = ek
		eye.position = Vector3(ex, h * 0.875, 0.115)
		root.add_child(eye)
	return root

## Plays the figure's own animation whose name contains `what` ("walk", "idle", "talk", "wave"...), looping, if its model has one
## (Meshy rigged and animated models carry an AnimationPlayer). Returns false when there is none, so the stand-in bob is used.
const GESTURE := 4.0

static func play(figure: Node, what: String) -> bool:
	if figure == null or not is_instance_valid(figure):
		return false
	for ap in figure.find_children("*", "AnimationPlayer", true, false):
		var player := ap as AnimationPlayer
		for anim_name in player.get_animation_list():
			if String(anim_name).to_lower().contains(what):
				var a := player.get_animation(anim_name)
				a.loop_mode = Animation.LOOP_LINEAR if what in ["walk", "idle", "run"] else Animation.LOOP_NONE
				player.play(anim_name, 0.25)
				if a.loop_mode == Animation.LOOP_NONE and player.is_inside_tree():
					## a gesture: after at most GESTURE seconds (Amos's angry talk runs 21 s) ease back to its first frame, a neutral stance,
					## unless something else has started playing since
					var n := StringName(anim_name)
					var turn := player.get_meta("gesture", 0) as int + 1
					player.set_meta("gesture", turn)
					var ref: WeakRef = weakref(player)                ## the customer may have left (and been freed) before the timer fires
					player.get_tree().create_timer(minf(a.length, GESTURE), false).timeout.connect(func() -> void:
						var player2 := ref.get_ref() as AnimationPlayer
						if player2 != null and player2.get_meta("gesture", 0) == turn and player2.assigned_animation == n:
							for other in player2.get_animation_list():     ## back to standing idle when the model has one
								if String(other).to_lower().contains("idle"):
									player2.get_animation(other).loop_mode = Animation.LOOP_LINEAR
									player2.play(other, 0.5)
									return
							player2.play(n, 0.5)
							player2.seek(0.0, true)
							player2.pause())
				return true
	return false

## Stops whatever the figure is playing (a walk would otherwise keep looping on the spot).
static func stop(figure: Node) -> void:
	if figure == null or not is_instance_valid(figure):
		return
	for ap in figure.find_children("*", "AnimationPlayer", true, false):
		(ap as AnimationPlayer).stop()

## Moves a figure onto other render layers: 2 while it waits outside (lit by the cold sun and the porch lamp), 1 indoors.
static func set_layers(figure: Node, mask: int) -> void:
	if figure == null or not is_instance_valid(figure):
		return
	for mi in figure.find_children("*", "VisualInstance3D", true, false):
		(mi as VisualInstance3D).layers = mask
