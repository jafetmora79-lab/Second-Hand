extends RefCounted
class_name Secrets
## The writing hidden under the grime, one for each kind of antique (art: tools/extract_secrets.py). It is laid on the piece when the
## piece is built, fades in as the dirt over it is rubbed off (shaders/secret_mark.gdshader, fed by scripts/dirt.gd), and once it can
## be read it becomes a detail like any other: in your findings, worth more, and somebody is looking for it.

const MULT := 1.35
## kind: [side, spot on that side, width in metres, buyer, what it means]
const TABLE := {
	"music_box": ["front", Vector2(0.45, -0.55), 0.085, "teacher", "A gift to Ned himself. The town will want to remember that."],
	"pocket_watch": ["back", Vector2(0, 0.35), 0.065, "decorator", "A wedding year keepsake. Somebody loved the man who wore it."],
	"compass": ["bottom", Vector2(0, 0.55), 0.065, "ranger", "A Pinecrest patrol carried this through the passes."],
	"carved_bear": ["front", Vector2(0, -0.6), 0.06, "collector_b", "The carver's very first bear. There is only one first."],
	"lantern": ["front", Vector2(0, -0.68), 0.085, "ranger", "Issued at the old Pinecrest mine."],
	"camera": ["back", Vector2(0, 0), 0.085, "teacher", "The town newspaper's own camera."],
	"snow_globe": ["back", Vector2(0, -0.72), 0.06, "decorator", "Rosie's Christmas present, label and all."],
	"toy_car": ["left", Vector2(0, -0.1), 0.07, "decorator", "Tommy guarded this one. It was loved hard."],
	"candlestick_phone": ["front", Vector2(0, -0.78), 0.045, "teacher", "The very first line from the town exchange."],
	"dog_bank": ["left", Vector2(0, -0.1), 0.065, "decorator", "A child saved for a puppy in this."],
	"duck_decoy": ["left", Vector2(0, -0.25), 0.07, "collector_b", "A. Vale's own brand, number twelve."],
	"jug": ["front", Vector2(0, -0.68), 0.075, "collector_b", "A Hollow Creek kiln piece. The kiln is long gone."],
	"carriage_clock": ["back", Vector2(0, -0.78), 0.065, "teacher", "Given for thirty years of service."],
	"belt_buckle": ["bottom", Vector2(0, 0.6), 0.05, "collector_b", "A prize from the 1912 rodeo."],
	"canteen": ["front", Vector2(0, -0.68), 0.075, "ranger", "Carried by the party that first surveyed the valley."],
	"flask": ["back", Vector2(0, -0.2), 0.08, "ranger", "A present to the old mountain doctor."],
	"revolver": ["top", Vector2(0.6, -0.3), 0.05, "collector_b", "Sheriff Cole's own, from the county's first years."],
	"sheriff_badge": ["bottom", Vector2(0, 0.55), 0.042, "teacher", "The first deputy's badge."],
}
const DARK_CARD := ["camera", "toy_car", "dog_bank", "lantern", "flask", "revolver"]     ## pale lettering: it needs a dark ground on the card
static var _shader: Shader

static func mark(kind: String) -> Dictionary:
	var t: Array = TABLE[kind]
	return {"id": "secret", "from": t[0], "at": t[1], "w": t[2], "tex": "secret/" + kind}

## Lays the writing on a piece being built.
static func lay(root: Node3D, item: Dictionary, tris: PackedVector3Array) -> void:
	var c: Dictionary = item["secret_mark"]
	if tris.is_empty() or not c.has("pos"):
		return
	var m := Marks.patch(root, tris, c["pos"], c["normal"], String(c["tex"]), float(c["w"]))
	if m == null:
		return
	if _shader == null:
		_shader = load("res://shaders/secret_mark.gdshader")
	var mat := ShaderMaterial.new()
	mat.shader = _shader
	mat.render_priority = 2
	mat.set_shader_parameter("art", load(Marks.DIR % String(c["tex"])))
	m.material_override = mat
	m.name = "SecretMark"
	m.set_meta("secret_mark", true)
	m.set_meta("clue_id", "secret")                      ## (so it rides a lid or a back)
	m.visible = item.has("grime") or item.has("secret")     ## (not before the piece has its grime to hide under)

## Whether enough of the grime over the writing is gone to read it.
static func uncovered(n: Node3D, item: Dictionary) -> bool:
	var c: Dictionary = item["secret_mark"]
	if not c.has("pos"):
		return false
	var normal: Vector3 = c["normal"]
	var side := Models._frame(normal).x * float(c["w"]) * 0.3
	for d: Dirt in Dirt.all(n, item):
		for p: Vector3 in [c["pos"], (c["pos"] as Vector3) + side, (c["pos"] as Vector3) - side]:
			if d.at(p, normal) > 0.25:
				return false
	return true
