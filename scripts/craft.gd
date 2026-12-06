extends RefCounted
class_name Craft
## The restoration bench's equipment: bought by mail order from the catalogue, paid for when ordered, delivered at the start of a later
## day. Nothing is taught and nothing waits for a calendar day; each kit only needs the one before it. All prices, delivery times and
## prerequisites are in KITS (balance them here).

const SUPPLIER := "Mountain County Hardware & Supply Co."
const PRECISION := ["pocket_watch", "camera"]   ## works that need the precision kit (they can always be cleaned)
## "days": delivered at the start of the day this many days after ordering. "needs": the kit that must have arrived first.
## "proof": the tools that show an older save already had the kit (all of "tools" if not given).
const KITS := [
	{"id": "cleaning", "name": "Basic Cleaning Kit", "short": "cleaning kit", "price": 45, "days": 1, "needs": "",
		"tools": ["soft_brush", "cloth"], "contents": "Soft brush and polishing cloth.", "unlocks": "Cleaning and polishing"},
	{"id": "mechanical", "name": "Mechanical Repair Kit", "short": "repair kit", "price": 85, "days": 2, "needs": "cleaning",
		"tools": ["screwdriver", "oiler", "pliers"], "contents": "Screwdriver, precision oiler and small padded pliers.", "unlocks": "Basic mechanical repairs",
		"proof": ["screwdriver"], "note": "Real screws, pivots, pins and small metal fittings."},
	{"id": "advanced", "name": "Advanced Restoration Kit", "short": "advanced kit", "price": 150, "days": 2, "needs": "mechanical",
		"tools": ["rust_brush", "needle_thread", "adhesive"], "contents": "Corrosion brush, needle and thread, and an adhesive applicator.", "unlocks": "Advanced restoration",
		"proof": ["tweezers", "rust_brush"], "note": "Corrosion, leather seams, patches and coverings."},
	{"id": "precision", "name": "Precision Restoration Kit", "short": "precision kit", "price": 250, "days": 3, "needs": "advanced",
		"tools": ["tweezers", "case_opener"], "contents": "Precision tweezers and a precision case-opening tool.", "unlocks": "Precision repairs and collector commissions",
		"note": "Delicate components, stones and press-fit casings."},
]
## The first-use card for each tool (the owner's approved text): [title, what it does, how to use it].
const CARDS := {
	"soft_brush": ["Soft Brush", "Removes loose dirt without harming the original finish.", "Hold left-click and brush across the dirty surface."],
	"cloth": ["Polishing Cloth", "Brings back the original finish without removing its character.", "Hold left-click and gently rub the surface."],
	"screwdriver": ["Screwdriver", "Loosens and secures mechanical fastenings.", "Hold left-click over the screw to turn it."],
	"oiler": ["Precision Oiler", "A little oil can free a stiff mechanical fitting.", "Left-click the indicated pivot to apply a drop."],
	"pliers": ["Precision Pliers", "Grips small metal fittings and corrects minor bends.", "Hold left-click over the affected fitting."],
	"rust_brush": ["Corrosion Brush", "Removes surface corrosion from suitable metal fittings.", "Hold left-click and scrub the affected area."],
	"needle_thread": ["Needle and Thread", "Repairs split seams in leather and fabric coverings.", "Hold left-click along the damaged seam."],
	"adhesive": ["Adhesive Applicator", "Secures loose coverings and suitable restoration patches.", "Apply the adhesive to the indicated area, then fit the patch."],
	"tweezers": ["Precision Tweezers", "Handles delicate parts that are too small to grip comfortably.", "Hold left-click over the small component."],
	"case_opener": ["Precision Opening Tool", "Releases delicate press-fit covers without damaging their edges.", "Hold left-click at the indicated opening lip."],
}
## Shown on the bench's guide the first time a tool is used (the card's own words, in one line).
const FIRST_USE := {
	"soft_brush": "Hold the left button on the piece and rub: it lifts dirt and harms nothing.",
	"cloth": "Brush the loose dirt off first; then rub the haze and any tarnish with it until the finish shows.",
	"screwdriver": "Hold it on the glowing mark to turn a screw.",
	"tweezers": "Hold them on the glowing mark to lift small parts out or set them in.",
	"oiler": "Touch the glowing mark: one drop is enough. Oil costs money each time it's used up.",
	"rust_brush": "Only for rust and verdigris: rub in short strokes where it shows.",
	"pliers": "Hold them on the glowing mark to grip a small fitting.",
	"needle_thread": "Hold the needle along the damaged seam.",
	"adhesive": "Touch the glowing area, then fit the patch.",
	"case_opener": "Hold it at the glowing lip to release the cover.",
}

var delivered: Array = []                   ## kit ids that have arrived
var orders: Array = []                      ## on their way: {"id", "ordered", "arrives", "price"}
var spent := 0                              ## all that equipment has cost
var seen: Array = []                        ## tools already used once
var legacy := false                         ## an older week that could already work on watches and cameras

static func kit(id: String) -> Dictionary:
	for k: Dictionary in KITS:
		if k["id"] == id:
			return k
	return {}

## The kit that brings `tool`.
static func kit_for(tool: String) -> Dictionary:
	for k: Dictionary in KITS:
		if tool in k["tools"]:
			return k
	return {}

func order_of(id: String) -> Dictionary:
	for o: Dictionary in orders:
		if o["id"] == id:
			return o
	return {}

## "delivered", "transit", "locked" (the kit before it hasn't arrived), "poor" (not enough money) or "available".
func status(id: String, money: int) -> String:
	if id in delivered:
		return "delivered"
	if not order_of(id).is_empty():
		return "transit"
	var k := kit(id)
	if String(k["needs"]) != "" and not String(k["needs"]) in delivered:
		return "locked"
	return "available" if money >= int(k["price"]) else "poor"

## Records an order. False (and nothing changes) unless it can be ordered with `money`; the caller takes the price from the till.
func order(id: String, day: int, money: int) -> bool:
	if kit(id).is_empty() or status(id, money) != "available":
		return false
	var k := kit(id)
	orders.append({"id": id, "ordered": day, "arrives": day + int(k["days"]), "price": int(k["price"])})
	spent += int(k["price"])
	return true

## The kits that arrive by the start of `day`, moved from the orders to what's delivered.
func arrivals(day: int) -> Array:
	var out: Array = []
	var keep: Array = []
	for o: Dictionary in orders:
		if int(o["arrives"]) <= day:
			delivered.append(o["id"])
			out.append(o["id"])
		else:
			keep.append(o)
	orders = keep
	return out

func tools() -> Array:
	var out: Array = []
	for id: String in delivered:
		out.append_array(kit(id).get("tools", []))
	return out

## May this piece's works be repaired? (Cleaning it is never held back.)
func allows(it: Dictionary) -> bool:
	return legacy or "precision" in delivered or not String(it.get("kind", "")) in PRECISION

func to_save() -> Dictionary:
	return {"delivered": delivered, "orders": orders, "spent": spent, "seen": seen, "legacy": legacy}

## Reads a save's equipment. `d`: its "craft" entry ({} if it has none); `tools`: the tools it had. A week from before the catalogue
## keeps everything it had without paying: its kits count as delivered.
func from_save(d: Dictionary, tools_had: Array) -> void:
	delivered = (d.get("delivered", []) as Array).duplicate()
	orders = (d.get("orders", []) as Array).duplicate(true)
	spent = int(d.get("spent", 0))
	seen = (d.get("seen", []) as Array).duplicate()
	legacy = bool(d.get("legacy", false))
	if d.has("delivered"):
		return
	var level := int(d.get("level", 0))     ## (a week from the lessons: its level)
	if d.is_empty():
		legacy = true                       ## (older still: the bench could work on anything it had the tools for)
	for i in KITS.size():
		var k: Dictionary = KITS[i]
		var proof: Array = k.get("proof", k["tools"])
		var had_all: bool = not proof.is_empty() and proof.all(func(t: String) -> bool: return t in tools_had)
		if i < level or had_all:
			delivered.append(k["id"])
	seen = tools_had.duplicate()
