extends RefCounted
class_name FrontierSkins
## Dresses a frontier-collection model as one of its variants: the shared geometry carries no pictures, each variant has its own
## textures (assets/frontier/<kind>/<variant>_<surface>.png). Nothing else in the game depends on this file yet
## (docs/FRONTIER_COLLECTION_HANDOFF.md).

const DIR := "res://assets/frontier/%s/%s.png"

## kind -> variant -> how its metal takes the light: [roughness, metallic]; "gems": the stones are set on it.
const VARIANTS := {
	"belt_buckle": {
		"silver_eagle": {"metal": [0.42, 0.45], "gems": true},
		"brass_longhorn": {"metal": [0.45, 0.4]},
		"rodeo_champion": {"metal": [0.42, 0.4]},
		"copper_horseshoe": {"metal": [0.5, 0.35]},
		"tourist_replica": {"metal": [0.24, 0.12]},
	},
}

const SURFACES := {"Body": "body", "Face": "face", "Back": "back"}

static var _cache := {}

static func apply(model: Node3D, kind: String, variant: String) -> void:
	var look: Dictionary = VARIANTS[kind][variant]
	for mi in model.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		if m.mesh == null or m.has_meta("clue"):
			continue
		if String(m.name) == "Gems":
			m.visible = look.get("gems", false)
		for s in m.mesh.get_surface_count():
			var src := m.mesh.surface_get_material(s)
			var name := String(src.resource_name) if src != null else ""
			if SURFACES.has(name):
				m.set_surface_override_material(s, _mat(kind, "%s_%s" % [variant, SURFACES[name]], look["metal"]))
			elif name == "Turquoise":
				m.set_surface_override_material(s, _mat(kind, "turquoise", [0.25, 0.0]))
			elif name == "Bezel":
				m.set_surface_override_material(s, _mat(kind, "%s_body" % variant, look["metal"]))

static func _mat(kind: String, tex: String, metal: Array) -> StandardMaterial3D:
	var key := kind + "/" + tex
	if not _cache.has(key):
		var m := StandardMaterial3D.new()
		m.resource_name = tex
		m.albedo_texture = load(DIR % [kind, tex])
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
		m.roughness = metal[0]
		m.metallic = metal[1]
		_cache[key] = m
	return _cache[key]
