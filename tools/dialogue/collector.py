import sys; sys.path.insert(0, __file__.rsplit("\\", 1)[0] if "\\" in __file__ else __file__.rsplit("/", 1)[0])
from common import Book
b = Book("collector")
L = b.L
# Miss Vale, the antique enthusiast. Proud, educated, competitive, defensive. Believes she knows more than you; sometimes buys fakes herself
# and hates admitting it. Her Harlan-estate story: 0 testing you -> 1 inconsistencies in the estate pieces -> 2 worried about counterfeits
# (once copies have been exposed in town) -> 3 a respected contact ("contact": you exposed her copy honestly and she trusts you; she passes
# on leads) or a bitter rival ("rival").
b.style = {"voice": "precise, proud", "fake_chance": 0.3}
b.tactics = {
	"damage": {"cut": 0.04, "trust": -2, "patience": -1},   ## takes criticism of her pieces personally
	"history": {"cut": 0.0, "trust": 2, "patience": 1},     ## loves to be asked
	"margin": {"cut": 0.07, "trust": 0, "patience": 0},     ## a businesswoman: she understands margins
}

# ---- porch (8) ----
L("porch.first", "porch", "A woman in a camel coat and a red hat, checking her wristwatch. A parcel in brown paper under her arm.", {"visits": [0, 0]})
L("porch.back", "porch", "Miss Vale. Checking her watch. Impatient.", {"visits": [1, 99]}, repeat=True, cd=4)
L("porch.notebook", "porch", "Miss Vale, reading from a little notebook while she waits. She underlines something twice.", {"stage": [1, 2]}, prio=1)
L("porch.storm", "porch", "Miss Vale, hat held on with both hands, glaring at the snow as if it had insulted her.", {"weather": ["storm"], "visits": [1, 99]}, prio=1, repeat=True, cd=5)
L("porch.rival", "porch", "Miss Vale. She doesn't look at the camera. She knows it's there.", {"flags": ["rival"]}, prio=2)
L("porch.contact", "porch", "Miss Vale, almost smiling. She taps the parcel, then the door.", {"flags": ["contact"]}, prio=2)
L("porch.magnifier", "porch", "Miss Vale, peering at something through a jeweller's loupe on the step.", {"visits": [2, 99]}, repeat=True, cd=6)
L("porch.cold", "porch", "Miss Vale, stamping her neat boots on the step.", {"weather": ["snow", "clear"], "visits": [1, 99]}, repeat=True, cd=6)
L("door_reject.1", "door_reject", "I shall remember that.")
L("door_reject.2", "door_reject", "How very provincial.", {"visits": [2, 99]})
L("door_reject.3", "door_reject", "Twice now. I'm told the city dealers open their doors.", {"prev": ["turned_away"]}, prio=1)

# ---- greetings (15) ----
L("greet.first", "greet", "Miss Vale. I collect. I have something rather unusual, and I trust you know your antiques.", {"visits": [1, 1]}, prio=3)
L("greet.second", "greet", "I trust you've learned a little more about antiques since our last meeting.", {"visits": [2, 2]}, prio=1)
L("greet.after_fake", "greet", "Before you say anything, I checked this one myself.", {"prev": ["fake_exposed"]}, prio=2)
L("greet.fair", "greet", "You handled our last transaction rather professionally. I appreciate that.", {"prev": ["bought"], "min": {"fair_deals": 1}}, prio=2)
L("greet.lowball", "greet", "I hope you've reconsidered how you value things. I certainly have.", {"prev": ["lowball"]}, prio=2)
L("greet.walked", "greet", "Let's see if we can manage a civilised price this time.", {"prev": ["walked", "declined"]}, prio=2)
L("greet.refused", "greet", "Ah. Open today. How fortunate for us both.", {"prev": ["turned_away"]}, prio=2)
L("greet.estate", "greet", "I've just come from the estate sale. The Harlan pieces went for a song. Some of them should have.", {"events": ["estate_sale"]}, prio=1)
L("greet.questions", "greet", "I've been looking into the Harlan estate. Some of those pieces are rather questionable.", {"stage": [1, 1]}, prio=1)
L("greet.worried", "greet", "Someone in this valley is passing reproductions off as originals. I mean to find out who.", {"stage": [2, 2]}, prio=1)
L("greet.contact", "greet", "I owe you an apology. Your eye is better than I expected. Shall we?", {"flags": ["contact"]}, prio=2)
L("greet.rival", "greet", "I'll be brief. I assume you'll try to rob me, and I'll decline.", {"flags": ["rival"]}, prio=2)
L("greet.plain1", "greet", "Good morning. I won't keep you long, I have three other calls to make.", {"visits": [2, 99]}, repeat=True, cd=5)
L("greet.plain2", "greet", "I've brought you something genuinely interesting. Do try to recognise it.", {"visits": [2, 99]}, repeat=True, cd=5)
L("greet.storm", "greet", "Don't comment on the snow on my coat. Just look at this.", {"weather": ["storm"]}, prio=1)

# ---- naming her price (5) ----
L("ask.1", "ask", "I'd want {price} for this {item}.", repeat=True, cd=2)
L("ask.2", "ask", "{price} for the {item}. And before you object, I've done my research.", repeat=True, cd=2)
L("ask.3", "ask", "The {item} is {price}. A city dealer would ask double.", repeat=True, cd=3)
L("ask.4", "ask", "{price}. I'm only selling to make room for better pieces.", repeat=True, cd=3)
L("ask.5", "ask", "For you, {price}. That's a courtesy, not a habit.", {"flags": ["contact"]})

# ---- asides (10) ----
L("aside.estate", "aside", "An estate sale down by the old railway station. The owner had quite a collection.", {"events": ["estate_sale"]})
L("aside.estate_after", "aside", "Half of what went at that estate sale is sitting in parlours all over the valley now. Some of it shouldn't be.", {"happened": ["estate_sale"], "not_events": ["estate_sale"]})
L("aside.rumors", "aside", "I hear someone's been caught with copies. I can't say I'm surprised. Standards in this valley.", {"events": ["fake_rumors"]})
L("aside.pass", "aside", "With the pass closed I can't get anything to my dealer in the city. Hence my visit.", {"events": ["pass_closed"]})
L("aside.storm", "aside", "My housekeeper refused to walk me here. I've let her go home. She thinks for good. I haven't decided.", {"events": ["snowstorm"]})
L("aside.lodge", "aside", "Jo's lodge is buying anything with a varnish. She has charm, I'll give her that. Not taste.", {"happened": ["lodge_prep"], "others": {"decorator": {"visits": 1}}})
L("aside.pell", "aside", "If Mr. Pell has been in, don't believe a word about his catalogue. He's been 'nearly finished' since 1949.", {"others": {"collector_b": {"visits": 1}}})
L("aside.festival", "aside", "The festival. Mulled wine and accordions. I'll be at home with a good reference book.", {"events": ["winter_festival"]})
L("aside.mine", "aside", "The mine reopening will bring money into the valley. And with money, people who think they understand antiques.", {"happened": ["mine_reopening"]})
L("aside.snow", "aside", "Snow again. One begins to understand why the Harlans drank.", {"weather": ["snow"]}, repeat=True, cd=7)

# ---- "about her" (15) ----
L("them.collecting", "them", "Twenty years. Porcelain, then clocks, now the valley's own makers. Most people here can't tell a hallmark from a thumbprint.",
	{"stage": [0, 3]}, player="How long have you been collecting?", do={"trust": 1, "note": True})
L("them.test", "them", "Tell me what you'd look at first on a piece like this. No, don't. Show me. I'm curious what you notice.",
	{"stage": [0, 0], "visits": [1, 3]}, player="What do you collect, exactly?", do={"flag": "tested"})
L("them.harlan", "them", "Eli Harlan carved the best folk pieces this valley ever made. His nephew sold the lot in a week after he died. Indecent.",
	{"stage": [0, 1]}, player="What's the story with the Harlan estate?", do={"flag": "harlan", "note": True})
L("them.inconsistent", "them", "Two of my Harlan bears have the same chip in the same ear. Harlan never carved the same bear twice. Somebody has.",
	{"stage": [0, 0], "day": [7, 999], "visits": [2, 99]}, player="Find anything good at the estate sale?", do={"stage": 1, "flag": "doubts", "note": True}, prio=2)
L("them.concern", "them", "If copies are going round, they're going round through someone. I've a list. You're not on it. Yet.",
	{"stage": [1, 1], "town_min": {"fakes_exposed": 1}}, player="You seem worried.", do={"stage": 2, "flag": "worried", "note": True}, prio=2)
L("them.concern_wait", "them", "I'm comparing marks. It's slow, careful work. Unlike most of what passes for expertise here.",
	{"stage": [1, 1], "town_max": {"fakes_exposed": 0}}, player="How's your research going?")
L("them.contact", "them", "Perhaps I was mistaken. That does not happen often. Here: the real Harlan pieces went to auction in forty-nine. Anything since is suspect. Use it.",
	{"stage": [2, 2], "day": [14, 999], "min": {"fake_exposed": 1}, "trust": [55, 100]}, player="Have you found who's behind the copies?",
	do={"stage": 3, "flag": "contact", "trust": 3, "standing": 2, "note": True}, prio=3)
L("them.rival", "them", "I've found you more interesting as a competitor than a dealer. Good day.",
	{"stage": [2, 2], "day": [14, 999], "trust": [0, 39]}, player="Have you found who's behind the copies?", do={"stage": 3, "flag": "rival"}, prio=3)
L("them.lead", "them", "I heard something rather interesting about the Harlan collection. A crate never made it to the auction. If it surfaces, it'll surface here.",
	{"flags": ["contact"]}, player="Any leads for me?", do={"note": True})
L("them.lead2", "them", "Mr. Pell will pay over the odds for a genuine Hall and Sons compass. Don't tell him I told you.",
	{"flags": ["contact"], "others": {"collector_b": {"visits": 1}}}, player="Anyone buying what you can't use?", do={"note": True})
L("them.family", "them", "My father was a jeweller in Spokane. I learned to look before I learned to read. Hence my impatience with people who don't.",
	{"visits": [2, 99]}, player="Where did you learn all this?", do={"trust": 1})
L("them.city", "them", "I tried the city. Too many dealers, too little honesty. Here there's only too little honesty.",
	{"visits": [3, 99]}, player="Why stay in Pinecrest?")
L("them.amos", "them", "Mr. Amos brings things in like he's found them in the snow. Which he has. One of them was a Lindqvist. He used it for buttons.",
	{"others": {"trapper": {"visits": 1}}}, player="Do you know Old Amos?")
L("them.rival2", "them", "We have nothing further to discuss beyond the price.",
	{"flags": ["rival"]}, player="How have you been?", repeat=True, cd=4)
L("them.mistake", "them", "Everyone buys a copy once. I bought mine in 1947. I still have it, to remind me.",
	{"min": {"fake_exposed": 1}}, player="Ever been fooled yourself?", do={"trust": 2})

# ---- about the piece (12) ----
L("item.curios", "item", "A parlour piece. The family that owned it had money and very little else to do with it.", {"cat": ["curios"]}, player="Where did you acquire this {item}?")
L("item.watches", "item", "An estate sale down by the old railway station. It belonged to a railway conductor, or so the card said.", {"cat": ["watches"]}, player="Where did you acquire this {item}?")
L("item.instruments", "item", "From a surveyor's widow. She had no idea. I didn't enlighten her. Don't look at me like that.", {"cat": ["instruments"]}, player="Where's this {item} from?")
L("item.folk", "item", "From the Harlan estate. I believe it's his work. I'd welcome your opinion. I'd be surprised by it.", {"cat": ["folk art"]}, player="Is this {item} Harlan's?", do={"note": True})
L("item.household", "item", "A house clearance in Cedar Falls. The rest was junk. This was not.", {"cat": ["household"]}, player="Where did you find this {item}?")
L("item.toys", "item", "I don't collect toys. I collect what toys become, after sixty years. This one's nearly there.", {"cat": ["toys"]}, player="I didn't think you collected toys.")
L("item.mark", "item", "Naturally. Though I doubt you'll find anything I haven't already noticed.", {"not_found": ["mark"]}, player="May I examine the maker's mark?")
L("item.mark_found", "item", "You found it. Good. Most people turn it over and look at the price sticker.", {"found": ["mark"]}, player="I see the mark on this {item}.", do={"trust": 1})
L("item.damage", "item", "A minor scratch hardly makes it worthless.", {"found": ["damage"]}, player="You know about the damage on this {item}?", do={"trust": -1})
L("item.receipt", "item", "I have the original receipt at home. Somewhere. I'm not in the habit of carrying paperwork to snowdrifts.", {}, player="Any papers for this {item}?")
L("item.generic", "item", "Good provenance. Respectable owners. It's all in my notebook, if you need to see it.", {}, player="What do you know about this {item}?", repeat=True, cd=3)
L("item.estate", "item", "From the estate sale, yes. Before you ask: no, I'm not certain about all of them. This one I am.", {"happened": ["estate_sale"]}, player="Did this {item} come from the estate sale?")

# ---- about the price (4) ----
L("price.research", "price", "I was thinking {price}. And before you object, I've done my research.", {}, player="How did you arrive at {price}?", repeat=True, cd=3)
L("price.city", "price", "It would fetch half again in Spokane. I'm giving you the benefit of the snow.", {}, player="{price} seems high.")
L("price.contact", "price", "{price}. I'm leaving you room. Don't make me regret it.", {"flags": ["contact"]}, player="Is there room in {price}?")
L("price.rival", "price", "{price}, because you'll try to take it from me for nothing otherwise.", {"flags": ["rival"]}, player="Why {price}?")

# ---- counter, final, insult (13) ----
L("counter.1", "counter", "Please. {price}, and that's generous.", repeat=True, cd=1)
L("counter.2", "counter", "I have spent twenty years collecting. I think I know what I'm looking at. {price}.", repeat=True, cd=3)
L("counter.3", "counter", "I'll accept {price}. Grudgingly.", repeat=True, cd=2)
L("counter.4", "counter", "{price}. Don't push your luck with me.", {"patience": [0, 1]})
L("counter.5", "counter", "You're testing me. {price}.", repeat=True, cd=2)
L("counter.6", "counter", "Let's both be adults. {price}.", repeat=True, cd=2)
L("counter.7", "counter", "{price}. I'm told I'm too generous. By nobody, but still.", {"rel": ["warm", "friend"]})
L("final.1", "final", "I won't entertain anything under {price}.", repeat=True, cd=1)
L("final.2", "final", "{price}. My last word, and I rarely give those out.", repeat=True, cd=2)
L("final.3", "final", "{price}, or I take it to someone who appreciates it.", repeat=True, cd=2)
L("insult.1", "insult", "You must be joking.", repeat=True, cd=2)
L("insult.2", "insult", "I'll pretend I didn't hear that.", repeat=True, cd=2)
L("insult.3", "insult", "Is that what you offer people who don't know better? I do.", repeat=True, cd=3)

# ---- tactics (6) ----
L("tactic_damage.1", "tactic_damage", "A minor scratch hardly makes it worthless. {price}.", {"found": ["damage"]})
L("tactic_damage.2", "tactic_damage", "You'd find fault with the Mona Lisa. Fine. {price}, and I'm offended.", {"found": ["damage"]})
L("tactic_history.1", "tactic_history", "It belonged to a railway conductor. I have the original receipt at home. Not that a receipt proves anything, as you'd know.")
L("tactic_history.2", "tactic_history", "A family of some standing. Three owners, all of them careful. More than I can say for most of this valley.")
L("tactic_margin.1", "tactic_margin", "You have a point. I suppose {price} would be acceptable.")
L("tactic_margin.2", "tactic_margin", "Everyone has to eat, even dealers. {price}.")

# ---- accept, leave, decline (12) ----
L("accept.1", "accept", "Fine. You drive a hard bargain.", repeat=True, cd=3)
L("accept.2", "accept", "Agreed. Take care of it. Better care than the last owner.", repeat=True, cd=3)
L("accept.3", "accept", "Done. You handled that rather professionally.", {"rel": ["warm", "friend"]})
L("accept.4", "accept", "Very well. I'll be checking what you sell it for.", repeat=True, cd=4)
L("accept.5", "accept", "Agreed. Don't tell anyone what I took for it.", repeat=True, cd=4)
L("accept.6", "accept", "Fine. Business is business.", {"flags": ["rival"]})
L("leave.1", "leave", "I'll take it to the city.", repeat=True, cd=2)
L("leave.2", "leave", "Then we've both wasted a morning.", repeat=True, cd=3)
L("leave.3", "leave", "Good day. I know my way out.", repeat=True, cd=3)
L("leave.4", "leave", "I won't be insulted twice in one morning.", {"min": {"lowballs": 1}})
L("decline.1", "decline", "Your loss. Truly.", repeat=True, cd=2)
L("decline.2", "decline", "Not interested? In this? Remarkable.", repeat=True, cd=3)

# ---- caught with a copy (5) ----
L("fake.1", "fake", "Let me see that mark. Good heavens.", repeat=True, cd=5)
L("fake.2", "fake", "Perhaps I was mistaken. That does not happen often.", {"min": {"fake_exposed": 0}}, prio=1)
L("fake.3", "fake", "That's not possible. I checked. I... checked.", {"visits": [2, 99]})
L("fake.4", "fake", "Again. Someone is very good, or I'm getting very careless. I prefer the first.", {"min": {"fake_exposed": 1}}, prio=1)
L("fake.5", "fake", "I paid good money for that at the estate sale. I'd like a word with that nephew.", {"happened": ["estate_sale"]})

L("porch.extra1", "porch", "Miss Vale, tapping one neat boot.", {"visits": [1, 99]}, repeat=True, cd=2)
L("porch.extra2", "porch", "Miss Vale, straightening her hat in the reflection of your window.", {"visits": [1, 99]}, repeat=True, cd=2)
L("porch.extra3", "porch", "Miss Vale, parcel under her arm, looking at your sign as if grading it.", {"visits": [1, 99]}, repeat=True, cd=2)

b.save()
