extends RefCounted
class_name FrontierSkins
## Dresses a frontier-collection model as one of its variants: the shared geometry carries no pictures, each variant has its own
## textures (assets/frontier/<kind>/<variant>_<surface>.png). Nothing else in the game depends on this file yet
## (docs/FRONTIER_COLLECTION_HANDOFF.md).

const DIR := "res://assets/frontier/%s/%s.png"

## kind -> variant -> how its metal takes the light: [roughness, metallic]; "gems": the stones are set on it.
const VARIANTS := {
	"belt_buckle": {
		"silver_eagle": {"metal": [0.52, 0.35], "gems": true},
		"brass_longhorn": {"metal": [0.45, 0.4]},
		"rodeo_champion": {"metal": [0.42, 0.4]},
		"copper_horseshoe": {"metal": [0.5, 0.35]},
		"tourist_replica": {"metal": [0.52, 0.18]},
	},
	"revolver": {
		"frontier_standard": {"metal": [0.45, 0.35]},
		"silver_presentation": {"metal": [0.5, 0.35]},
		"ranchers_companion": {"metal": [0.55, 0.3]},
		"collectors_edition": {"metal": [0.48, 0.3]},
		"western_replica": {"metal": [0.5, 0.18]},
	},
	"canteen": {
		"military_surplus": {"metal": [0.7, 0.15]},
		"ranchers_canteen": {"metal": [0.6, 0.2]},
		"mountain_expedition": {"metal": [0.65, 0.15]},
		"copper_traveler": {"metal": [0.55, 0.3]},
		"tourist_reproduction": {"metal": [0.55, 0.1]},
	},
	"flask": {
		"longhorn_leather": {"metal": [0.55, 0.2], "emblem": true},
		"silver_gentleman": {"metal": [0.55, 0.32]},
		"mountain_hunter": {"metal": [0.6, 0.2]},
		"copper_traveler": {"metal": [0.55, 0.3]},
		"tourist_replica": {"metal": [0.54, 0.1]},
	},
	"sheriff_badge": {
		"county_sheriff": {"metal": [0.52, 0.35]},
		"deputy_sheriff": {"metal": [0.55, 0.32]},
		"frontier_marshal": {"metal": [0.5, 0.35]},
		"commemorative": {"metal": [0.5, 0.35]},
		"souvenir_replica": {"metal": [0.52, 0.16]},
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
		if String(m.name) == "StrapTorn":                   ## kept aside: the bench stands it in when the strap is torn
			model.set_meta("torn_strap", m.mesh)
			m.get_parent().remove_child(m)
			m.queue_free()
			continue
		## another variant's stones or emblem come off altogether: hidden, they would still catch clue rays and the loupe
		var stone := String(m.name).begins_with("Gem") or String(m.name).begins_with("Bezel")
		if (stone and not look.get("gems", false)) or (String(m.name) == "Emblem" and not look.get("emblem", false)):
			m.get_parent().remove_child(m)
			m.queue_free()
			continue
		for s in m.mesh.get_surface_count():
			var src := m.mesh.surface_get_material(s)
			var name := String(src.resource_name) if src != null else ""
			if kind != "belt_buckle":                       ## one atlas per variant paints every surface
				m.set_surface_override_material(s, _mat(kind, variant, look["metal"]))
			elif SURFACES.has(name):
				m.set_surface_override_material(s, _mat(kind, "%s_%s" % [variant, SURFACES[name]], look["metal"]))
			elif name == "Turquoise":
				m.set_surface_override_material(s, _mat(kind, "turquoise", [0.25, 0.0]))
			elif name == "Socket":
				m.set_surface_override_material(s, _socket())
			elif name == "Bezel":
				m.set_surface_override_material(s, _mat(kind, "%s_body" % variant, look["metal"]))

## Every surface of these antiques is drawn from both sides: the corrected Meshy shells still have a few slivers folded the wrong
## way, and culled, each would show as a pinhole through the piece.
static func _both_sides() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m

static func _socket() -> StandardMaterial3D:
	if not _cache.has("socket"):
		var m := _both_sides()
		m.albedo_color = Color(0.09, 0.07, 0.05)
		m.roughness = 0.95
		_cache["socket"] = m
	return _cache["socket"]

static func _mat(kind: String, tex: String, metal: Array) -> StandardMaterial3D:
	var key := kind + "/" + tex
	if not _cache.has(key):
		var m := _both_sides()
		m.resource_name = tex
		m.albedo_texture = load(DIR % [kind, tex])
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
		m.roughness = metal[0]
		m.metallic = metal[1]
		_cache[key] = m
	return _cache[key]
