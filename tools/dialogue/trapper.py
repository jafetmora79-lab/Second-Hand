import sys; sys.path.insert(0, __file__.rsplit("\\", 1)[0] if "\\" in __file__ else __file__.rsplit("/", 1)[0])
from common import Book
b = Book("trapper")
L = b.L
# Old Amos, the mountain trapper. Humble, practical, dry. Clearing out his late brother Ned's cabin; doesn't know what things are worth.
# Story: 0 week 1, the cabin and the coming winter -> 1 week 2, the roof (needs timber money) -> 2 the shed's finds -> 3 week 3: if treated
# fairly he brings you his best and sends people your way ("recommends"); if lowballed he goes cool ("cool").
b.style = {"voice": "plain, dry", "fake_chance": 0.18}
b.tactics = {
	"damage": {"cut": 0.10, "trust": 0, "patience": 0},     ## practical: a fault is a fault
	"history": {"cut": 0.0, "trust": 1, "patience": 1},     ## likes talking about Ned
	"margin": {"cut": 0.08, "trust": 1, "patience": 0},     ## respects a man with a living to make
}

# ---- the porch camera (8) ----
L("porch.first", "porch", "An old man in a fur hat, stamping snow off his boots. Something wrapped in sacking under his arm.", {"visits": [0, 0]})
L("porch.back", "porch", "Old Amos, beard white with frost, a bundle under his arm. He nods at the camera.", {"visits": [1, 99]}, repeat=True, cd=4)
L("porch.storm", "porch", "Amos, bent into the wind, one mitten holding his hat on.", {"weather": ["storm"], "visits": [1, 99]}, prio=1, repeat=True, cd=5)
L("porch.timber", "porch", "Amos, a coil of rope over one shoulder and sawdust on his coat.", {"stage": [1, 2], "visits": [1, 99]}, prio=1)
L("porch.lowballed", "porch", "Amos. He looks at the door a long moment before he rings.", {"prev": ["lowball"]}, prio=2)
L("porch.friend", "porch", "Amos, grinning through his beard. He holds up a sack and gives it a shake.", {"rel": ["friend"], "visits": [2, 99]}, prio=1, repeat=True, cd=5)
L("porch.snowshoes", "porch", "Amos, a pair of snowshoes strapped to his back as well as a bundle under his arm.", {"week": [2, 9]})
L("porch.cold", "porch", "Amos, blowing on his fingers, his breath steaming in the porch light.", {"weather": ["snow", "clear"], "visits": [1, 99]}, repeat=True, cd=6)
L("door_reject.1", "door_reject", "Right. I'll try again another day.")
L("door_reject.2", "door_reject", "Fair enough. Door's locked, I can read.", {"visits": [2, 99]})
L("door_reject.3", "door_reject", "Long walk for a locked door. Never mind.", {"prev": ["turned_away"]}, prio=1)

# ---- greetings (15) ----
L("greet.first", "greet", "Morning. Name's Amos. Found this in my late brother's cabin. Thought you might know what it's worth.", {"visits": [1, 1]}, prio=3, anim="talk")
L("greet.second", "greet", "Me again. Nearly froze my fingers off getting here.", {"visits": [2, 2]}, prio=1)
L("greet.fair", "greet", "Figured I'd come to you first. You treated me right last time.", {"prev": ["bought"], "visits": [2, 99], "min": {"fair_deals": 1}}, prio=2)
L("greet.lowball", "greet", "Before we start: I'm not giving it away this time.", {"prev": ["lowball"]}, prio=2)
L("greet.refused", "greet", "Door works today, then. Good.", {"prev": ["turned_away"]}, prio=2)
L("greet.walked", "greet", "Thought about your offer the whole walk home. Still no. But here's something else.", {"prev": ["walked"]}, prio=2)
L("greet.fake", "greet", "After that last business I checked this one over myself. Can't tell a thing, mind you.", {"prev": ["fake_exposed"]}, prio=2)
L("greet.storm", "greet", "Wind nearly took me off the road twice. Had to come though. Need the money.", {"weather": ["storm"]}, prio=1)
L("greet.roof", "greet", "Up on the roof since dawn. Came down long enough to sell you this.", {"stage": [1, 1]}, prio=1)
L("greet.shed", "greet", "Another one from the shed. Ned never threw anything away. Not a bent nail.", {"stage": [2, 2]}, prio=1)
L("greet.best", "greet", "Saved this one for you. Didn't show it to anybody else.", {"flags": ["recommends"]}, prio=2)
L("greet.cool", "greet", "Morning. Let's keep it short.", {"flags": ["cool"]}, prio=2)
L("greet.plain1", "greet", "Morning. Cold enough to freeze the whiskers off a bobcat.", {"visits": [2, 99]}, repeat=True, cd=5)
L("greet.plain2", "greet", "Brought you something. Don't ask me what it is, that's your job.", {"visits": [2, 99]}, repeat=True, cd=5)
L("greet.late", "greet", "Still at it. One more box and I'll see the back wall of that shed.", {"stage": [3, 3], "day": [16, 999]}, repeat=True, cd=6)

# ---- naming his price (5) ----
L("ask.1", "ask", "I'd want {price} for this {item}.", repeat=True, cd=2)
L("ask.2", "ask", "Thought {price} for the {item}. That sound about right to you?", repeat=True, cd=2)
L("ask.3", "ask", "{price} would buy me a good stack of timber. That's what I'm after for this {item}.", {"stage": [1, 2]})
L("ask.4", "ask", "Ned would've wanted {price} for the {item}. Ned wanted a lot of things.", repeat=True, cd=4)
L("ask.5", "ask", "For you, {price}. I'm not much of a haggler.", {"rel": ["warm", "friend"]}, repeat=True, cd=3)

# ---- asides: weather, rumours, the town (10) ----
L("aside.storm", "aside", "Barometer in Ned's cabin dropped like a stone last night. Should've listened.", {"events": ["snowstorm"]})
L("aside.snow", "aside", "Snow's soft today. Good for tracks, bad for knees.", {"weather": ["snow"]}, repeat=True, cd=7)
L("aside.clear", "aside", "Clear sky. That means a cold night. Mountain's honest like that.", {"weather": ["clear"]}, repeat=True, cd=7)
L("aside.pass", "aside", "Pass is shut. Nothing in or out. Suits me, I wasn't going anywhere.", {"events": ["pass_closed"]})
L("aside.estate", "aside", "Half the valley went down to that sale at the old railway station. Ned bought from Harlan, back when.", {"events": ["estate_sale"]})
L("aside.cabin", "aside", "Somebody broke into the old Sorensen cabin up the north road. Took the stove door, of all things.", {"happened": ["abandoned_cabin"]})
L("aside.outage", "aside", "Lights went out all down the valley last night. Didn't notice. Never had any.", {"events": ["power_outage"]})
L("aside.mine", "aside", "Copper Creek's taking men on again. Fifty years on and that mine still won't lie down.", {"happened": ["mine_reopening"]})
L("aside.festival", "aside", "Festival on the green. I'll be the one by the chestnuts, keeping warm.", {"events": ["winter_festival"]})
L("aside.jo", "aside", "Jo up at the lodge sent a boy round asking about my roof. Word gets about.", {"others": {"decorator": {"visits": 1}}, "stage": [1, 3]})

# ---- "about them" (15) ----
L("them.cabin", "them", "Drafty. Ned built it in thirty-one and never fixed a thing after. More holes in that roof than a fishing net.",
	{"stage": [0, 0]}, player="What's your brother's cabin like?", do={"flag": "told_cabin", "trust": 1, "note": True})
L("them.winter", "them", "Wood's stacked, traps are oiled. Winter can come when it likes. It usually does.",
	{"stage": [0, 0]}, player="Ready for the winter up there?", do={"trust": 1})
L("them.brother", "them", "Ned? Trapped this mountain forty years. Talked to his mule more than to me. Good man, mind.",
	{"stage": [0, 3]}, player="Tell me about your brother.", do={"flag": "told_ned", "trust": 2, "note": True})
L("them.roof", "them", "Started on the roof. Need timber, and timber needs money. Everything I get from you goes on nails.",
	{"stage": [0, 0], "day": [8, 999], "visits": [2, 99]}, player="How's the cabin coming along?", do={"stage": 1, "flag": "roof", "note": True}, prio=2)
L("them.roof2", "them", "Roof's holding up. Still got half the shed to clear. Might have something else for you next week.",
	{"stage": [1, 1], "day": [10, 999]}, player="Is the roof holding?", do={"stage": 2, "flag": "shed", "note": True}, prio=2)
L("them.roof_wait", "them", "Got the ridge beam up. Waiting on shingles from the mill. Waiting's most of building, turns out.",
	{"stage": [1, 1], "day": [8, 9]}, player="How's the roof?")
L("them.shed", "them", "Boxes of it. Traps, tins, a gramophone horn, three left boots. I bring you the ones that look like money.",
	{"stage": [2, 2]}, player="What's in the old shed?", do={"note": True})
L("them.best", "them", "Figured I'd come to you first. You've been square with me. I tell folk the same when they ask.",
	{"stage": [2, 2], "day": [15, 999], "min": {"fair_deals": 2}, "max": {"lowballs": 0}}, player="You've been bringing me a lot lately.",
	do={"stage": 3, "flag": "recommends", "trust": 3, "standing": 2, "note": True}, prio=3)
L("them.cool", "them", "I come here because it's close. That's about the size of it.",
	{"stage": [2, 2], "day": [15, 999], "min": {"lowballs": 2}}, player="Glad you keep coming back.", do={"stage": 3, "flag": "cool"}, prio=3)
L("them.snowshoes", "them", "Don't suppose you're buying old snowshoes? I've got enough to outfit an army.",
	{"visits": [2, 99]}, player="Anything else turning up?")
L("them.mule", "them", "Mule's called Judge. Ned named him. Said he had the same look as the circuit judge. He wasn't wrong.",
	{"flags": ["told_ned"]}, player="Did your brother keep animals?")
L("them.toby", "them", "The Henderson boy follows me round asking if I've found gold. Told him I found a sock. He looked disappointed in me.",
	{"others": {"kid": {"visits": 1}}}, player="Seen Toby about?")
L("them.holt", "them", "Margaret Holt used to send Ned a pie at Christmas. He'd eat it in one sitting and blame the mule.",
	{"others": {"widow": {"visits": 1}}}, player="Do you know Mrs. Holt?")
L("them.late", "them", "Roof's done, shed's nearly empty. Might get a dog. Somebody to talk to that isn't a mule.",
	{"stage": [3, 3]}, player="What'll you do when the cabin's cleared?", repeat=True, cd=6)
L("them.mountain", "them", "You learn to read it. Where the snow's soft, where the wind turns. Mountain tells you most things if you shut up long enough.",
	{"visits": [2, 99]}, player="How long have you lived up the mountain?", repeat=True, cd=7)

# ---- "about the piece" (12) ----
L("item.curios", "item", "Ned kept it on the windowsill. Said it caught the light. He wasn't a man for pretty things, so it must have mattered.",
	{"cat": ["curios"]}, player="Where did this {item} come from?")
L("item.watches", "item", "Found it in his good coat. Never saw him wear the coat. Or the watch.",
	{"cat": ["watches"]}, player="Was this {item} your brother's?")
L("item.instruments", "item", "My brother bought it off a railway man. Couldn't tell you much more than that.",
	{"cat": ["instruments"]}, player="Do you know who made this {item}?")
L("item.instruments2", "item", "Ned swore by it. Said it got him off the ridge in the fog of thirty-eight. Could be true. Could be Ned.",
	{"cat": ["instruments"]}, player="Did he use this {item}?")
L("item.folk", "item", "Old Harlan carved things in the winters. Ned traded him furs for some. Don't know if this is one.",
	{"cat": ["folk art"]}, player="Who carved this {item}?", do={"note": True})
L("item.household", "item", "Used it every day, I'd guess. Ned didn't own anything for show.",
	{"cat": ["household"]}, player="Did your brother use this {item}?")
L("item.toys", "item", "No idea. Ned never had children. Maybe it was ours, when we were boys. I don't remember it.",
	{"cat": ["toys"]}, player="Why would a trapper keep a {item}?")
L("item.shed", "item", "Out of the shed, under a tarp, under a canoe. It's had a quiet few years.",
	{"stage": [2, 3]}, player="Where was this {item} hiding?")
L("item.floor", "item", "Under the floorboards, if you'll believe it. Ned didn't trust banks. Didn't trust floorboards much either, apparently.",
	{"stage": [1, 3]}, player="Where did you find this {item}?")
L("item.generic", "item", "Cabin, same as the rest. I'd tell you more if I knew it.", {}, player="What can you tell me about this {item}?", repeat=True, cd=3)
L("item.mark", "item", "Mark on the bottom? Didn't look. My eyes aren't what they were.", {"found": ["mark"]}, player="Did you see the mark on the {item}?")
L("item.damage", "item", "That? Ned dropped half of what he owned. Mostly on purpose.", {"found": ["damage"]}, player="Did you know about the damage on this {item}?")

# ---- "about the price" (4) ----
L("price.timber", "price", "{price} would buy me enough nails and timber to finish the shed.", {"stage": [1, 2]}, player="Why {price}?")
L("price.guess", "price", "Honestly? I guessed. You tell me if I'm off.", {}, player="How did you settle on {price}?", repeat=True, cd=3)
L("price.supplies", "price", "Flour, lamp oil, cartridges. Winter's a list. {price} crosses most of it off.", {"stage": [0, 0]}, player="What's the money for?")
L("price.fair", "price", "You've been straight with me, so I'm being straight with you. {price}.", {"rel": ["warm", "friend"]}, player="Is {price} your best?")

# ---- counter-offers, last word, insult (13) ----
L("counter.1", "counter", "Can't go that low. How about {price}?", repeat=True, cd=1)
L("counter.2", "counter", "That price won't even buy me enough nails to fix the roof. {price}.", {"stage": [1, 2]})
L("counter.3", "counter", "Meet me a bit closer. {price}.", repeat=True, cd=1)
L("counter.4", "counter", "Ned would turn in his grave. Quietly, he was a quiet man. {price}.", repeat=True, cd=2)
L("counter.5", "counter", "I'll come down some. {price}, and you've had the best of me.", {"patience": [0, 1]})
L("counter.6", "counter", "You're a hard man to sell to. {price}.", repeat=True, cd=2)
L("counter.7", "counter", "Split the difference with an old man. {price}.", repeat=True, cd=2)
L("final.1", "final", "That's as low as I go: {price}.", repeat=True, cd=1)
L("final.2", "final", "{price}. Any lower and I'd rather keep it for kindling.", repeat=True, cd=2)
L("final.3", "final", "{price}, and that's the bottom of the barrel.", repeat=True, cd=2)
L("insult.1", "insult", "Ha! That's an insult, and you know it.", repeat=True, cd=2, anim="talk")
L("insult.2", "insult", "I've been offered more for a dead muskrat.", repeat=True, cd=3)
L("insult.3", "insult", "You're having me on. Try again.", repeat=True, cd=2)

# ---- tactics (6) ----
L("tactic_damage.1", "tactic_damage", "Hm. Didn't see that. Fair's fair. {price}.", {"found": ["damage"]})
L("tactic_damage.2", "tactic_damage", "You've got a sharp eye. Knock it down to {price}, then.", {"found": ["damage"]})
L("tactic_history.1", "tactic_history", "Only what I told you. Ned kept it, now I've got it. That's the whole family tree.")
L("tactic_history.2", "tactic_history", "Story's simple. Ned bought things he liked and never sold any. I'm doing the selling for him.")
L("tactic_margin.1", "tactic_margin", "Fair enough. You've got a business to run too. {price}.")
L("tactic_margin.2", "tactic_margin", "I know you've got to eat as well. {price} and we're both fed.")

# ---- deals done, walked out, declined (12) ----
L("accept.1", "accept", "Deal. Buy yourself something warm with the change.", repeat=True, cd=3, anim="talk")
L("accept.2", "accept", "Done. That's a good few nails, that is.", {"stage": [1, 2]})
L("accept.3", "accept", "Pleasure. I'll be back when the shed coughs up something else.", repeat=True, cd=3)
L("accept.4", "accept", "Good. Ned would've haggled you down to your boots. I'm not Ned.", repeat=True, cd=4)
L("accept.5", "accept", "Square deal. I'll tell folk so.", {"rel": ["warm", "friend"]})
L("accept.6", "accept", "Right. Back up the hill before the light goes.", repeat=True, cd=3)
L("leave.1", "leave", "Forget it. I'll keep it.", repeat=True, cd=2)
L("leave.2", "leave", "Then it goes back on Ned's shelf. He won't mind.", repeat=True, cd=3)
L("leave.3", "leave", "We're too far apart. Another day, maybe.", repeat=True, cd=3)
L("leave.4", "leave", "That's me done. Long walk home, longer with this under my arm.", repeat=True, cd=3)
L("decline.1", "decline", "Fair enough. You know your trade.", repeat=True, cd=2)
L("decline.2", "decline", "No? Well, it's been a nice walk anyway. It hasn't.", repeat=True, cd=3)

# ---- caught with a copy (5) ----
L("fake.1", "fake", "Well, I'll be. He must have been fooled too.", repeat=True, cd=5)
L("fake.2", "fake", "Ned bought a fake? He'd be mortified. I'm a bit tickled, honestly.", {"visits": [2, 99]})
L("fake.3", "fake", "Didn't know, and I'd not have brought it if I did. You believe that?", {"rel": ["neutral", "warm", "friend"]})
L("fake.4", "fake", "Huh. Good eye. I'll take it home and use it for a doorstop.", repeat=True, cd=5)
L("fake.5", "fake", "Another one? Ned, you old fool. Somebody saw you coming.", {"min": {"fake_exposed": 1}}, prio=1)

L("porch.extra1", "porch", "Old Amos, pipe in his teeth, looking up at the clouds.", {"visits": [1, 99]}, repeat=True, cd=2)
L("porch.extra2", "porch", "Old Amos, knocking snow off his hat against the post.", {"visits": [1, 99]}, repeat=True, cd=2)
L("porch.extra3", "porch", "Old Amos, a sack over one shoulder, patient as a fence post.", {"visits": [1, 99]}, repeat=True, cd=2)

b.save()
