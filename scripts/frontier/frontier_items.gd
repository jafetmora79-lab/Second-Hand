extends RefCounted
class_name FrontierItems
## The frontier collection as game data: five kinds, five variants each (four genuine pieces and one reproduction).
## Kept apart from Items: nothing in the game reads this until it is wired in (docs/FRONTIER_COLLECTION_HANDOFF.md).
## make() returns the same shape Items.make() does, so inspection, appraisal, haggling and the bench need no new rules.
##
## A clue's "spot" is a point on its side in the model's own units (as exported): top/bottom (x, z), front/back (x, y),
## right/left (z, y). make() turns it into the "at" fractions Models._aim_clues expects. Every clue describes something
## painted or modelled on that variant at that spot; "insight" is Expert Insight's line (what to look at, never a verdict).

## Each kind's model bounds [min, max] (assets/frontier/<kind>/<kind>.glb), for the spots.
const BOUNDS := {
	"belt_buckle": [Vector3(-0.4448, -0.0615, -0.343), Vector3(0.5123, 0.0632, 0.3445)],
	"revolver": [Vector3(-0.4791, -0.0702, -0.2237), Vector3(0.4784, 0.0827, 0.2235)],
	"canteen": [Vector3(-0.4421, -0.4763, -0.2927), Vector3(0.4431, 0.4763, 0.2966)],
	"flask": [Vector3(-0.4089, -0.4758, -0.1443), Vector3(0.4089, 0.4758, 0.1526)],
	"sheriff_badge": [Vector3(-0.429, -0.0627, -0.4758), Vector3(0.4275, 0.0828, 0.4753)],
}

## The entries Items.KINDS needs. "base" is what an unexamined reproduction passes for (the plain genuine piece's worth).
const KINDS := {
	"belt_buckle": {"name": "Belt buckle", "cat": "frontier", "base": 85, "fake_value": 7, "clues": []},
	"revolver": {"name": "Old revolver", "cat": "frontier", "base": 145, "fake_value": 14, "clues": []},
	"canteen": {"name": "Canteen", "cat": "frontier", "base": 65, "fake_value": 6, "clues": []},
	"flask": {"name": "Hip flask", "cat": "frontier", "base": 80, "fake_value": 8, "clues": []},
	"sheriff_badge": {"name": "Lawman's badge", "cat": "frontier", "base": 115, "fake_value": 8, "clues": []},
}

## The entries Condition.KINDS needs: which removable layers the bench's tools take off. "mech" puts the restoration's line on
## the appraisal card.
const CONDITION := {
	"belt_buckle": {"layers": ["dirt", "tarnish"], "metal": "belt metal", "patina": "edges rubbed bright where it was worn", "mech": "restoration", "mech_label": "Restoration"},
	"revolver": {"layers": ["dirt", "tarnish"], "metal": "steel", "patina": "bluing worn at the muzzle and grip", "mech": "restoration", "mech_label": "Restoration"},
	"canteen": {"layers": ["dirt", "corrosion"], "metal": "tin and brass", "patina": "straps darkened by hands", "mech": "restoration", "mech_label": "Restoration"},
	"flask": {"layers": ["dirt", "tarnish"], "metal": "flask metal", "patina": "corners polished by a coat pocket", "mech": "restoration", "mech_label": "Restoration"},
	"sheriff_badge": {"layers": ["dirt", "tarnish", "corrosion"], "metal": "badge metal", "patina": "wear on the ball tips", "mech": "restoration", "mech_label": "Restoration"},
}

## Cosmetic wear in particular places that the bench can put right (never part of authenticity). Each turns up on 65% of pieces.
const MARKS := {
	"belt_buckle": ["engraving", "polish"],
	"revolver": ["grip", "engraving", "polish"],
	"canteen": ["covering", "decor"],
	"flask": ["leather", "decor", "polish"],
	"sheriff_badge": ["engraving", "polish"],
}
## Only these flasks have a leather wrap to clean or stitch (the others are bare metal); only this buckle was set with stones.
const LEATHER := ["longhorn_leather", "mountain_hunter", "tourist_replica"]
const STONES := ["silver_eagle"]

## Broken things, each also a clue the loupe can find, put right at the bench (FrontierBench.TASKS). Each turns up on 40% of the
## pieces that can have it, real or reproduction. "mult": what it takes off the price until mended.
const KIND_FAULTS := {"belt_buckle": ["stud", "stone"], "revolver": [], "canteen": ["cap", "strap"], "flask": ["cap", "stitch"], "sheriff_badge": ["pin", "bent"]}
const FAULTS := {
	"stud": {"mult": 0.88, "done": "a new hook stud", "after": "A new hook stud, seated square.",
		"clue": {"from": "bottom", "spot": Vector2(-0.265, 0.0), "text": "The hook stud is bent right over: the belt would slip off it.",
			"noticed": "the bent hook stud", "insight": "What holds the belt on deserves a look."}},
	"stone": {"mult": 0.8, "done": "the stone replaced", "after": "A matching turquoise, newly set: not the old stone.",
		"clue": {"from": "top", "spot": Vector2(0.293, 0.0), "text": "An empty setting: one of the two stones is gone.",
			"noticed": "the missing stone", "insight": "Two settings. Are there two stones?"}},
	"cap": {"mult": 0.9, "done": "a replacement cap", "after": "A replacement cap that seats squarely.",
		"clue": {"from": "top", "spot": Vector2(0.0, 0.0), "text": "The cap is crushed and sits crooked: it would never seal.",
			"noticed": "the crushed cap", "insight": "Does that cap sit true?"}},
	"strap": {"mult": 0.85, "done": "a new strap", "after": "A new leather strap, laced in: honest, if not original.",
		"clue": {"from": "left", "spot": Vector2(0.09, -0.2), "text": "The carrying strap is torn through.",
			"noticed": "the torn strap", "insight": "Follow the strap all the way round."}},
	"stitch": {"mult": 0.88, "done": "the seam restitched", "after": "The seam has been restitched in waxed thread.",
		"clue": {"from": "front", "spot": Vector2(-0.065, 0.172), "text": "The stitching along the top seam has burst, and the ends hang loose.",
			"noticed": "the burst stitching", "insight": "Run your eye along the seam."}},
	"pin": {"mult": 0.85, "done": "a new pin", "after": "A new pin, snug in its catch.",
		"clue": {"from": "bottom", "spot": Vector2(0.05, 0.0), "text": "The pin on the back has sprung from its catch and is bent.",
			"noticed": "the sprung pin", "insight": "See how it fastens."}},
	"bent": {"mult": 0.85, "done": "the point set straight", "after": "The top point has been eased back true; a faint crease shows where.",
		"clue": {"from": "top", "spot": Vector2(0.0, -0.37), "text": "The top point is bent up out of true.",
			"noticed": "the bent point", "insight": "Is every point lying in the same plane?"}},
}

const MARK_INSIGHT := "There's lettering here. How it was put on, and how it's spelled, will say a lot about who made this."

## id -> variant. "weight": how often it turns up among the genuine pieces of its kind (rarity).
const ITEMS := {
	# ------------------------------------------------------------------------------------------------ belt buckles
	"buckle_silver_eagle": {"kind": "belt_buckle", "skin": "silver_eagle", "name": "Silver eagle buckle", "year": 1912,
		"maker": "Hale & Crow, Elko", "authentic": true, "rarity": "rare", "weight": 2, "base": 105,
		"desc": "A beaded silver buckle with a spread eagle between two turquoise stones, made by a Nevada silversmith.",
		"clues": [
			{"id": "maker", "from": "bottom", "spot": Vector2(0.0, 0.0), "mult": 1.5, "text": "Struck on the back: \"Hale & Crow, Sterling, Elko Nev. 1912\"."},
			{"id": "stones", "noticed": "the turquoise", "from": "top", "spot": Vector2(-0.293, 0.0), "mult": 1.2, "text": "Real turquoise, veined all through, each stone in its own raised silver setting.", "insight": "Those blue stones. Are they set, or only painted?"},
			{"id": "dent", "from": "top", "spot": Vector2(0.0, 0.31), "mult": 0.85, "damage": true, "part": "dent", "text": "A dent in the rim from a hard knock."},
		]},
	"buckle_brass_longhorn": {"kind": "belt_buckle", "skin": "brass_longhorn", "name": "Brass longhorn buckle", "year": 1898,
		"maker": "Bitterroot Brass Works, Miles City", "authentic": true, "rarity": "common", "weight": 5, "base": 70,
		"desc": "A heavy brass buckle with a longhorn skull standing proud of a darkened field.",
		"clues": [
			{"id": "maker", "from": "bottom", "spot": Vector2(0.0, 0.0), "mult": 1.4, "text": "Struck on the back: \"Bitterroot Brass Works, Miles City, 1898\"."},
			{"id": "relief", "noticed": "how sharp the die was", "from": "top", "spot": Vector2(0.0, -0.06), "mult": 1.15, "text": "The skull is crisp, every horn ridge distinct: a sharp die, struck hard.", "insight": "See how sharp the raised work is. A tired mould goes soft."},
			{"id": "dent", "from": "top", "spot": Vector2(0.0, 0.31), "mult": 0.85, "damage": true, "part": "dent", "text": "A dent in the rim."},
		]},
	"buckle_rodeo_champion": {"kind": "belt_buckle", "skin": "rodeo_champion", "name": "Rodeo champion buckle", "year": 1938,
		"maker": "W. Dunne, silversmith", "authentic": true, "rarity": "rare", "weight": 2, "base": 120,
		"desc": "A prize buckle from the Timber Fork rodeo, silver with brass lettering and a rope border.",
		"clues": [
			{"id": "maker", "from": "bottom", "spot": Vector2(0.0, 0.0), "mult": 1.5, "text": "Engraved on the back: \"Saddle Bronc, 1st Prize, Timber Fork 1938, W. Dunne, Smith\"."},
			{"id": "lettering", "noticed": "the laid-on lettering", "from": "top", "spot": Vector2(0.0, -0.17), "mult": 1.15, "text": "The brass lettering is laid on over the silver, evenly spaced round the curve: a silversmith's work.", "insight": "The lettering curves with the oval. Look how it was laid on."},
			{"id": "dent", "from": "top", "spot": Vector2(0.0, 0.31), "mult": 0.85, "damage": true, "part": "dent", "text": "A dent in the rope border."},
		]},
	"buckle_copper_horseshoe": {"kind": "belt_buckle", "skin": "copper_horseshoe", "name": "Copper horseshoe buckle", "year": 1924,
		"maker": "J. Ortega", "authentic": true, "rarity": "uncommon", "weight": 3, "base": 75,
		"desc": "A hand-wrought copper buckle with a horseshoe, ends up to hold the luck in.",
		"clues": [
			{"id": "maker", "from": "bottom", "spot": Vector2(0.0, 0.0), "mult": 1.4, "text": "Struck on the back: \"J. Ortega, Hand Wrought, 1924\"."},
			{"id": "verdigris", "noticed": "the green in the low places", "from": "top", "spot": Vector2(-0.24, 0.1), "mult": 1.1, "text": "Green has gathered in the low places round the edge, where a cloth never reaches: honest age.", "insight": "Where has the green gathered? Age is particular about that."},
			{"id": "dent", "from": "top", "spot": Vector2(0.0, 0.31), "mult": 0.85, "damage": true, "part": "dent", "text": "A dent in the rim."},
		]},
	"buckle_tourist_replica": {"kind": "belt_buckle", "skin": "tourist_replica", "name": "Western buckle", "year": 1955,
		"maker": "Souvenir maker, unnamed", "authentic": false, "rarity": "common", "weight": 1,
		"desc": "A gilt buckle with a printed mountain scene, sold at roadside stands.",
		"clues": [
			{"id": "maker", "from": "bottom", "spot": Vector2(0.0, 0.0), "fake": true, "text": "Moulded on the back: \"Fronteir Souvenir Co., Genuine Westren\". Two words spelled wrong."},
			{"id": "tell", "noticed": "the paint flaking off grey metal", "from": "top", "spot": Vector2(-0.26, 0.12), "fake": true, "text": "The gold is paint: it flakes in hard-edged patches to grey pot metal, and the picture is printed flat.", "insight": "Something shows through the finish here. What is under it?"},
		]},
	# ------------------------------------------------------------------------------------------------ revolvers (display pieces)
	"revolver_frontier_standard": {"kind": "revolver", "skin": "frontier_standard", "name": "Frontier revolver", "year": 1884,
		"maker": "Whitmore Arms Co., Hartford", "authentic": true, "rarity": "common", "weight": 5, "base": 140,
		"desc": "A plain working sidearm, dark steel and walnut, its works long since seized.",
		"clues": [
			{"id": "maker", "from": "top", "spot": Vector2(-0.235, -0.158), "mult": 1.4, "text": "Along the barrel: \"Whitmore Arms Hartford\"."},
			{"id": "serial", "noticed": "the serial number", "from": "top", "spot": Vector2(0.178, -0.076), "mult": 1.15, "text": "Serial 4127 on the frame, evenly struck.", "insight": "A number on the frame. Does it look struck, or added?"},
			{"id": "dent", "from": "top", "spot": Vector2(0.29, 0.195), "mult": 0.85, "damage": true, "part": "dent", "text": "The butt has been used to drive a nail or two."},
		]},
	"revolver_silver_presentation": {"kind": "revolver", "skin": "silver_presentation", "name": "Silver presentation revolver", "year": 1892,
		"maker": "Whitmore Arms Co.", "authentic": true, "rarity": "rare", "weight": 2, "base": 180,
		"desc": "A silver-finished revolver with floral engraving, made to be given rather than carried.",
		"clues": [
			{"id": "maker", "from": "top", "spot": Vector2(-0.235, -0.158), "mult": 1.45, "text": "On the barrel: \"Whitmore Arms Co.\"."},
			{"id": "engraving", "noticed": "the engraving", "from": "top", "spot": Vector2(0.06, -0.037), "mult": 1.2, "text": "Floral scrolls cut into the frame, the lines clean to their tips.", "insight": "The scrollwork on the frame is worth following to its ends."},
			{"id": "dent", "from": "top", "spot": Vector2(0.29, 0.195), "mult": 0.85, "damage": true, "part": "dent", "text": "A dent in the butt."},
		]},
	"revolver_ranchers_companion": {"kind": "revolver", "skin": "ranchers_companion", "name": "Rancher's revolver", "year": 1878,
		"maker": "Whitmore Arms Co.", "authentic": true, "rarity": "uncommon", "weight": 3, "base": 115,
		"desc": "Worn to bare steel, with a brand burned into the grip.",
		"clues": [
			{"id": "maker", "from": "top", "spot": Vector2(-0.235, -0.158), "mult": 1.35, "text": "On the barrel: \"Whitmore Arms Co.\", softened by years of holsters."},
			{"id": "brand", "noticed": "the brand on the grip", "from": "top", "spot": Vector2(0.377, 0.122), "mult": 1.2, "text": "\"R-C\" over a bar, burned into the grip, and a row of tally cuts above it. Someone's own.", "insight": "Someone marked this grip. Owners leave stories."},
			{"id": "dent", "from": "top", "spot": Vector2(0.29, 0.195), "mult": 0.85, "damage": true, "part": "dent", "text": "A dent in the butt."},
		]},
	"revolver_collectors_edition": {"kind": "revolver", "skin": "collectors_edition", "name": "Collector's revolver", "year": 1912,
		"maker": "Whitmore Arms Co.", "authentic": true, "rarity": "rare", "weight": 1, "base": 200,
		"desc": "Deep blued steel, gold inlay and an ivory-coloured grip, one of a numbered hundred.",
		"clues": [
			{"id": "maker", "from": "top", "spot": Vector2(-0.235, -0.158), "mult": 1.45, "text": "Inlaid in gold along the barrel: \"Whitmore, 1 of 100\"."},
			{"id": "serial", "noticed": "the matching number", "from": "top", "spot": Vector2(0.178, -0.076), "mult": 1.2, "text": "Number 0042, inlaid to match: it belongs to the hundred.", "insight": "Another number in gold. Does it fit what the barrel claims?"},
			{"id": "dent", "from": "top", "spot": Vector2(0.29, 0.195), "mult": 0.85, "damage": true, "part": "dent", "text": "A knock at the foot of the grip."},
		]},
	"revolver_western_replica": {"kind": "revolver", "skin": "western_replica", "name": "Frontier revolver", "year": 1954,
		"maker": "Unnamed novelty works", "authentic": false, "rarity": "common", "weight": 1,
		"desc": "A cast display piece dressed up to look like a working man's sidearm.",
		"clues": [
			{"id": "maker", "from": "top", "spot": Vector2(-0.235, -0.158), "fake": true, "text": "Painted on the barrel: \"Whitmoor Arms Co.\". The maker was Whitmore."},
			{"id": "tell", "noticed": "the grip is printed plastic", "from": "top", "spot": Vector2(0.38, 0.12), "fake": true, "text": "The grip's grain runs in dead-straight, evenly spaced lines: printed plastic, not wood.", "insight": "This grain is very regular. Trees seldom are."},
			{"id": "serial", "noticed": "a serial number of nought", "from": "top", "spot": Vector2(0.178, -0.076), "fake": true, "text": "Serial number 0000. No gunmaker sold a number nought."},
		]},
	# ------------------------------------------------------------------------------------------------ canteens
	"canteen_military_surplus": {"kind": "canteen", "skin": "military_surplus", "name": "Army canteen", "year": 1918,
		"maker": "Tarbell Mfg. Co.", "authentic": true, "rarity": "common", "weight": 5, "base": 55,
		"desc": "An olive canvas cover over a dull metal body, surplus from the Great War.",
		"clues": [
			{"id": "maker", "from": "back", "spot": Vector2(0.03, -0.11), "mult": 1.4, "text": "Stamped on the back of the cover: \"Tarbell Mfg. Co., 1918\"."},
			{"id": "stencil", "noticed": "the army stencil", "from": "front", "spot": Vector2(0.03, -0.095), "mult": 1.15, "text": "\"U.S., 1917 Pattern\" stencilled into a real woven canvas.", "insight": "The weave and the stencil should agree with each other."},
			{"id": "dent", "from": "front", "spot": Vector2(0.03, -0.43), "mult": 0.85, "damage": true, "part": "dent", "text": "A dent low in the metal body: it has been dropped."},
		]},
	"canteen_ranchers": {"kind": "canteen", "skin": "ranchers_canteen", "name": "Rancher's canteen", "year": 1910,
		"maker": "Oakes Saddlery, Sheridan", "authentic": true, "rarity": "common", "weight": 4, "base": 65,
		"desc": "Brown saddle leather with a cattle brand burned into the face.",
		"clues": [
			{"id": "maker", "from": "back", "spot": Vector2(0.03, -0.11), "mult": 1.4, "text": "Tooled into the back: \"Oakes Saddlery, Sheridan Wyo.\"."},
			{"id": "brand", "noticed": "the burned brand", "from": "front", "spot": Vector2(0.03, -0.2), "mult": 1.15, "text": "A Rocking R brand, burned deep into the leather with a hot iron.", "insight": "A brand like that tells whose it was, if it's burned and not painted."},
			{"id": "dent", "from": "front", "spot": Vector2(0.03, -0.43), "mult": 0.85, "damage": true, "part": "dent", "text": "A dent low in the metal body."},
		]},
	"canteen_mountain_expedition": {"kind": "canteen", "skin": "mountain_expedition", "name": "Expedition canteen", "year": 1928,
		"maker": "Summit Outfitters", "authentic": true, "rarity": "uncommon", "weight": 3, "base": 75,
		"desc": "A tan cloth cover with a stitched mountain patch.",
		"clues": [
			{"id": "maker", "from": "back", "spot": Vector2(0.03, -0.11), "mult": 1.4, "text": "On the back: \"Summit Outfitters, 1928\"."},
			{"id": "patch", "noticed": "the stitched patch", "from": "front", "spot": Vector2(0.03, -0.055), "mult": 1.15, "text": "The mountain patch is edged in thick gold thread, the peaks picked out cleanly.", "insight": "The emblem deserves a close look at its edges."},
			{"id": "dent", "from": "front", "spot": Vector2(0.03, -0.43), "mult": 0.85, "damage": true, "part": "dent", "text": "A dent low in the metal body."},
		]},
	"canteen_copper_traveler": {"kind": "canteen", "skin": "copper_traveler", "name": "Copper canteen", "year": 1922,
		"maker": "J. Ortega", "authentic": true, "rarity": "rare", "weight": 2, "base": 90,
		"desc": "A copper body engraved with its owner's initials, carried on dark leather straps.",
		"clues": [
			{"id": "maker", "from": "back", "spot": Vector2(0.03, -0.11), "mult": 1.45, "text": "Struck into the copper: \"J. Ortega, Hand Wrought, 1922\"."},
			{"id": "initials", "noticed": "the engraved initials", "from": "front", "spot": Vector2(0.03, -0.105), "mult": 1.1, "text": "\"E.M.W.\" engraved inside a double ring: ordered by someone.", "insight": "Initials, and the cutting around them. Engraved by hand?"},
			{"id": "dent", "from": "front", "spot": Vector2(0.03, -0.43), "mult": 0.85, "damage": true, "part": "dent", "text": "A dent low in the metal body."},
		]},
	"canteen_tourist_reproduction": {"kind": "canteen", "skin": "tourist_reproduction", "name": "Frontier canteen", "year": 1955,
		"maker": "Souvenir maker, unnamed", "authentic": false, "rarity": "common", "weight": 1,
		"desc": "A bright orange canteen with a printed Old West scene.",
		"clues": [
			{"id": "maker", "from": "back", "spot": Vector2(0.03, -0.11), "fake": true, "text": "Moulded on the back: \"Frontier Days, Genuine Leathur\". Leather makers can spell leather."},
			{"id": "tell", "noticed": "the wear is all identical blots", "from": "front", "spot": Vector2(0.03, -0.24), "fake": true, "text": "The \"age\" is identical round blots, evenly spaced, and the stitching is only painted on.", "insight": "These marks of wear keep very good order."},
		]},
	# ------------------------------------------------------------------------------------------------ flasks
	"flask_longhorn_leather": {"kind": "flask", "skin": "longhorn_leather", "name": "Longhorn hip flask", "year": 1919,
		"maker": "Oakes Saddlery, Sheridan", "authentic": true, "rarity": "uncommon", "weight": 3, "base": 80,
		"desc": "A flask in a stitched leather wrap with a longhorn skull raised on the front.",
		"clues": [
			{"id": "maker", "from": "bottom", "spot": Vector2(0.0, 0.0), "mult": 1.4, "text": "Stamped underneath: \"Oakes Saddlery, Sheridan Wyo.\"."},
			{"id": "tooling", "noticed": "the raised skull", "from": "front", "spot": Vector2(0.0, -0.05), "mult": 1.2, "text": "The skull stands up out of the leather, moulded and finished by hand.", "insight": "Feel along the skull: is it raised, or merely drawn?"},
			{"id": "dent", "from": "right", "spot": Vector2(0.0, -0.43), "mult": 0.85, "damage": true, "part": "dent", "text": "A dent in the metal foot."},
		]},
	"flask_silver_gentleman": {"kind": "flask", "skin": "silver_gentleman", "name": "Gentleman's silver flask", "year": 1908,
		"maker": "Hale & Crow", "authentic": true, "rarity": "rare", "weight": 2, "base": 125,
		"desc": "An engraved silver flask with a gentleman's initials.",
		"clues": [
			{"id": "maker", "from": "bottom", "spot": Vector2(0.0, 0.0), "mult": 1.5, "text": "Struck underneath: \"Hale & Crow, Sterling\"."},
			{"id": "initials", "noticed": "the engraved initials", "from": "front", "spot": Vector2(0.0, -0.095), "mult": 1.1, "text": "\"J.W.C.\" engraved in a ringed panel, with scrollwork round it.", "insight": "Engraving around the initials may show the hand that cut them."},
			{"id": "dent", "from": "right", "spot": Vector2(0.0, -0.43), "mult": 0.85, "damage": true, "part": "dent", "text": "A dent near the foot."},
		]},
	"flask_mountain_hunter": {"kind": "flask", "skin": "mountain_hunter", "name": "Hunter's flask", "year": 1931,
		"maker": "Summit Outfitters", "authentic": true, "rarity": "common", "weight": 4, "base": 70,
		"desc": "Dark leather over brass, tooled with the high country.",
		"clues": [
			{"id": "maker", "from": "bottom", "spot": Vector2(0.0, 0.0), "mult": 1.4, "text": "Stamped underneath: \"Summit Outfitters, 1931\"."},
			{"id": "tooling", "noticed": "the tooled mountains", "from": "front", "spot": Vector2(0.0, 0.025), "mult": 1.15, "text": "Peaks and pines raised from the dark leather, with a brass star set low.", "insight": "The country tooled here was worked into the leather. How deeply?"},
			{"id": "dent", "from": "right", "spot": Vector2(0.0, -0.43), "mult": 0.85, "damage": true, "part": "dent", "text": "A dent in the metal foot."},
		]},
	"flask_copper_traveler": {"kind": "flask", "skin": "copper_traveler", "name": "Copper travelling flask", "year": 1924,
		"maker": "J. Ortega", "authentic": true, "rarity": "uncommon", "weight": 3, "base": 80,
		"desc": "A copper flask with an engraved border and a single star.",
		"clues": [
			{"id": "maker", "from": "bottom", "spot": Vector2(0.0, 0.0), "mult": 1.4, "text": "Struck underneath: \"J. Ortega, 1924\"."},
			{"id": "border", "noticed": "the cut border", "from": "front", "spot": Vector2(0.0, -0.09), "mult": 1.15, "text": "A star in a stitched-pattern frame, scrollwork above and below, all cut into the copper.", "insight": "Follow the border round. A patient hand shows."},
			{"id": "dent", "from": "right", "spot": Vector2(0.0, -0.43), "mult": 0.85, "damage": true, "part": "dent", "text": "A dent near the foot."},
		]},
	"flask_tourist_replica": {"kind": "flask", "skin": "tourist_replica", "name": "Western hip flask", "year": 1954,
		"maker": "Unnamed, Japan", "authentic": false, "rarity": "common", "weight": 1,
		"desc": "A glossy flask with a longhorn printed on an orange wrap.",
		"clues": [
			{"id": "maker", "from": "bottom", "spot": Vector2(0.0, 0.0), "fake": true, "text": "Underneath: \"Genune Leather, Japan\". Neither genuine nor spelled so."},
			{"id": "tell", "noticed": "the decoration is only printed", "from": "front", "spot": Vector2(0.0, -0.06), "fake": true, "text": "The skull is printed flat and out of register, and the stitches are painted dashes.", "insight": "This design sits oddly flat. Look at its edges."},
		]},
	# ------------------------------------------------------------------------------------------------ badges
	"badge_county_sheriff": {"kind": "sheriff_badge", "skin": "county_sheriff", "name": "County sheriff's badge", "year": 1905,
		"maker": "Parrish Stamp Co., Denver", "authentic": true, "rarity": "uncommon", "weight": 3, "base": 135,
		"desc": "A silver star from Larkin County, Montana.",
		"clues": [
			{"id": "maker", "from": "bottom", "spot": Vector2(0.0, -0.095), "mult": 1.5, "text": "Struck on the back: \"Parrish Stamp Co., Denver\"."},
			{"id": "lettering", "noticed": "the county lettering", "from": "top", "spot": Vector2(0.0, 0.0), "mult": 1.15, "text": "\"Larkin County, Sheriff, Montana\", the title raised and the rest cut in.", "insight": "Title, county, state. Each was put on somehow."},
			{"id": "dent", "from": "top", "spot": Vector2(0.2, -0.12), "mult": 0.85, "damage": true, "part": "dent", "text": "A dent near one point."},
		]},
	"badge_deputy_sheriff": {"kind": "sheriff_badge", "skin": "deputy_sheriff", "name": "Deputy's badge", "year": 1912,
		"maker": "Parrish Stamp Co., Denver", "authentic": true, "rarity": "common", "weight": 5, "base": 100,
		"desc": "A brass deputy's star from Larkin County.",
		"clues": [
			{"id": "maker", "from": "bottom", "spot": Vector2(0.0, -0.095), "mult": 1.4, "text": "Struck on the back: \"Parrish Stamp Co., Denver\"."},
			{"id": "lettering", "noticed": "the deputy's lettering", "from": "top", "spot": Vector2(0.0, -0.042), "mult": 1.15, "text": "\"Larkin Co., Deputy Sheriff\": brass, as the county saved its silver for the sheriff.", "insight": "The wording and the metal say what rank wore it."},
			{"id": "dent", "from": "top", "spot": Vector2(0.2, -0.12), "mult": 0.85, "damage": true, "part": "dent", "text": "A dent near one point."},
		]},
	"badge_frontier_marshal": {"kind": "sheriff_badge", "skin": "frontier_marshal", "name": "Territorial marshal's badge", "year": 1884,
		"maker": "J. Dubois, Helena", "authentic": true, "rarity": "rare", "weight": 1, "base": 175,
		"desc": "A dark silver star from before Montana was a state.",
		"clues": [
			{"id": "maker", "from": "bottom", "spot": Vector2(0.0, 0.095), "mult": 1.55, "text": "Struck on the back: \"J. Dubois, Smith, Helena 1884\"."},
			{"id": "territory", "noticed": "it says Territory", "from": "top", "spot": Vector2(0.0, -0.14), "mult": 1.2, "text": "\"Territory of Montana\". It was a territory until 1889: the words and the date agree.", "insight": "\"Territory\". That word belongs to certain years."},
			{"id": "dent", "from": "top", "spot": Vector2(0.2, -0.12), "mult": 0.85, "damage": true, "part": "dent", "text": "A dent near one point."},
		]},
	"badge_commemorative": {"kind": "sheriff_badge", "skin": "commemorative", "name": "Jubilee badge", "year": 1926,
		"maker": "Parrish Stamp Co., Denver", "authentic": true, "rarity": "uncommon", "weight": 3, "base": 85,
		"desc": "A gilt star struck for the peace officers' fiftieth jubilee. Honest about what it is.",
		"clues": [
			{"id": "maker", "from": "bottom", "spot": Vector2(0.0, -0.095), "mult": 1.35, "text": "On the back: \"Parrish Stamp Co., Denver 1926\"."},
			{"id": "jubilee", "noticed": "the jubilee dates", "from": "top", "spot": Vector2(0.0, 0.08), "mult": 1.15, "text": "\"Peace Officers Jubilee, 1876-1926\": a presentation piece, never a badge of office.", "insight": "Two dates. What was it made to mark?"},
			{"id": "dent", "from": "top", "spot": Vector2(0.2, -0.12), "mult": 0.85, "damage": true, "part": "dent", "text": "A dent near one point."},
		]},
	"badge_souvenir_replica": {"kind": "sheriff_badge", "skin": "souvenir_replica", "name": "Sheriff's badge", "year": 1949,
		"maker": "Unnamed, Occupied Japan", "authentic": false, "rarity": "common", "weight": 1,
		"desc": "A stamped tin star with printed lettering.",
		"clues": [
			{"id": "maker", "from": "bottom", "spot": Vector2(0.0, -0.095), "fake": true, "text": "Stamped on the bare tin back: \"Made in Occupied Japan\"."},
			{"id": "tell", "noticed": "the state and the date don't agree", "from": "top", "spot": Vector2(0.0, 0.095), "fake": true, "text": "\"State of Montana, Est. 1875\". Montana wasn't a state until 1889.", "insight": "A state and a year. Do they belong together?"},
		]},
}

## Optional lines a seller might say with the piece: customer id -> kind -> line. Suggestions only (the dialogue system is not touched).
const DIALOGUE := {
	"trapper": {"canteen": "Carried one of those canteens for twenty years. Lost it before I lost my teeth.",
		"flask": "Held coffee, mostly. I said mostly.",
		"belt_buckle": "Held my trousers up through two blizzards. Ask no more of a thing."},
	"kid": {"sheriff_badge": "The fellow who sold me this badge said I was practically a sheriff.",
		"belt_buckle": "It's a champion's buckle. I haven't got the belt yet. Or the horse.",
		"canteen": "I filled it with cocoa. Was that wrong?"},
	"widow": {"flask": "He told me it was for cough syrup. Forty years of coughs.",
		"revolver": "It hung over the stove. I dusted round it and never once liked it.",
		"sheriff_badge": "It was in the button tin. I don't ask the buttons where they've been."},
	"collector": {"revolver": "I want to know who made it before I want to know who carried it.",
		"belt_buckle": "Silver says one thing on the front and the truth on the back."},
	"collector_b": {"sheriff_badge": "Every second barn has a marshal's badge. Show me one that can count its years.",
		"revolver": "Numbered pieces interest me. Numbered correctly, they interest me more."},
	"decorator": {"canteen": "The lodge wants something rustic by the fireplace. Is this rustic or only dirty?",
		"flask": "It would look handsome on the mantel. Empty, I should think."},
	"drifter": {"revolver": "Doesn't fire. Hasn't in years. It's the looking at it you're paying for.",
		"flask": "Empty. Believe me, I checked."},
	"sheriff": {"sheriff_badge": "Being a sheriff and owning a sheriff's badge are two very different things."},
}

static func model_path(kind: String) -> String:
	return "res://assets/frontier/%s/%s.glb" % [kind, kind]

static func has_kind(kind: String) -> bool:
	return KINDS.has(kind)

## The n-th variant of a kind (0-4, the reproduction last), or "" for a negative n: Items.make's force_variant.
static func id_at(kind: String, n: int) -> String:
	if n < 0:
		return ""
	var ids: Array = []
	for key: String in ITEMS:
		if ITEMS[key]["kind"] == kind:
			ids.append(key)
	return ids[n % ids.size()]

## One frontier piece, shaped like Items.make()'s. A reproduction with the chance the seller carries (the same rule as every
## other object); otherwise a genuine variant, the rarer ones less often. Then its condition: which broken things and which dirty
## places it has (independent of whether it is genuine). force_id: this exact variant; every: all of its damage, faults and
## marks (tests, renders).
static func make(kind: String, rng: RandomNumberGenerator, fake_chance: float = 0.2, force_id: String = "", every := false) -> Dictionary:
	var id := force_id
	if id == "":
		var fake := rng.randf() < fake_chance
		var pool: Array = []
		for key: String in ITEMS:
			var d: Dictionary = ITEMS[key]
			if d["kind"] == kind and d["authentic"] != fake:
				for n in int(d["weight"]):
					pool.append(key)
		id = pool[rng.randi() % pool.size()]
	var def: Dictionary = ITEMS[id]
	var k: Dictionary = KINDS[def["kind"]]
	var genuine: bool = def["authentic"]
	var base := int(def.get("base", k["base"]))
	var clues: Array = []
	var value := float(base)
	for c0: Dictionary in def["clues"]:
		var c := c0.duplicate()
		if c.has("damage") and not every and rng.randf() < 0.45:
			continue                                     ## not every piece is damaged
		c["at"] = at(String(def["kind"]), String(c["from"]), c["spot"])
		c["pos"] = Vector3.ZERO
		value *= float(c.get("mult", 1.0))
		clues.append(c)
	var faults: Array = []
	for f: String in KIND_FAULTS[def["kind"]]:
		if (f == "stone" and not def["skin"] in STONES) or (f == "stitch" and not def["skin"] in LEATHER):
			continue
		if every or rng.randf() < 0.4:
			faults.append(f)
			var c: Dictionary = (FAULTS[f]["clue"] as Dictionary).duplicate()
			c.merge({"id": f + "_fault", "fault": f, "damage": true, "mult": FAULTS[f]["mult"], "pos": Vector3.ZERO})
			c["at"] = at(String(def["kind"]), String(c["from"]), c["spot"])
			clues.append(c)
			value *= float(FAULTS[f]["mult"])
	var marks: Array = []
	for m: String in MARKS[def["kind"]]:
		if m == "leather" and not def["skin"] in LEATHER:
			continue
		if every or rng.randf() < 0.65:
			marks.append(m)
	if not genuine:
		value = float(k["fake_value"])
	return {"kind": def["kind"], "id": id, "skin": def["skin"], "name": k["name"], "cat": k["cat"], "clues": clues, "fake": not genuine,
		"value": roundi(value), "found": [], "base": base, "variant": 0 if genuine else 1, "tint": Color.WHITE, "gloss": -1.0,
		"wear_seed": rng.randi(), "faults": faults, "marks": marks}

## A spot in model units as fractions of the half-size on that side (Models._aim_clues).
static func at(kind: String, from: String, spot: Vector2) -> Vector2:
	var lo: Vector3 = BOUNDS[kind][0]
	var hi: Vector3 = BOUNDS[kind][1]
	var c := (lo + hi) * 0.5
	var h := (hi - lo) * 0.5
	if from in ["top", "bottom"]:
		return Vector2((spot.x - c.x) / h.x, (spot.y - c.z) / h.z)
	if from in ["front", "back"]:
		return Vector2((spot.x - c.x) / h.x, (spot.y - c.y) / h.y)
	return Vector2((spot.x - c.z) / h.z, (spot.y - c.y) / h.y)
