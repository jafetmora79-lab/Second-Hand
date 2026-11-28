import sys; sys.path.insert(0, __file__.rsplit("\\", 1)[0] if "\\" in __file__ else __file__.rsplit("/", 1)[0])
from common import Book
b = Book("drifter")
L = b.L
# The stranger (the drifter). Calm, guarded, unpredictable; might be honest, might be the man who robs you. His story:
# 0 guarded, passing through (week 1) -> 1 stranded when the pass closes -> 2 looking for work, running out of money ->
# 3 "employed" (a job at the lodge or the mine: trust built, he stops being a risk) or "desperate" (treated badly; more likely to turn).
b.style = {"voice": "quiet, clipped", "fake_chance": 0.55}
b.tactics = {
	"damage": {"cut": 0.07, "trust": 0, "patience": -1},
	"history": {"cut": 0.0, "trust": -1, "patience": -1},   ## he doesn't like questions about where things came from
	"margin": {"cut": 0.06, "trust": 1, "patience": 0},
}

# ---- porch (8) ----
L("porch.first", "porch", "A man in a long coat, hat low. He hasn't looked at the camera once.", {"visits": [0, 0]})
L("porch.back", "porch", "The stranger again. Coat collar up, hands in his pockets.", {"visits": [1, 99]}, repeat=True, cd=4)
L("porch.stranded", "porch", "The stranger, unshaven now. The same coat. He looks like he slept in it.", {"stage": [1, 2]}, prio=1)
L("porch.storm", "porch", "The stranger, standing in the storm like it isn't there.", {"weather": ["storm"]}, prio=1)
L("porch.employed", "porch", "The stranger, in a lodge work jacket. He nods at the camera.", {"flags": ["employed"]}, prio=2)
L("porch.desperate", "porch", "The stranger. He keeps glancing up and down the street.", {"flags": ["desperate"]}, prio=2)
L("porch.robbed", "porch", "The stranger. You know that coat. You know those hands.", {"min": {"robbed": 1}}, prio=3)
L("porch.snow", "porch", "The stranger, snow on his hat brim, perfectly still.", {"weather": ["snow"], "visits": [1, 99]}, repeat=True, cd=5)
L("door_reject.1", "door_reject", "Suit yourself.")
L("door_reject.2", "door_reject", "Figured.", {"visits": [2, 99]})
L("door_reject.3", "door_reject", "Everybody in this town has a locked door for me.", {"prev": ["turned_away"]}, prio=1)

# ---- greetings (15) ----
L("greet.first", "greet", "Got something you might want. Won't take long.", {"visits": [1, 1]}, prio=3)
L("greet.second", "greet", "Me again. Don't look so worried.", {"visits": [2, 2]}, prio=1)
L("greet.fair", "greet", "You were straight with me last time. Not many are.", {"prev": ["bought"], "min": {"fair_deals": 1}}, prio=2)
L("greet.lowball", "greet", "Last time you tried to take me. I remember faces.", {"prev": ["lowball"]}, prio=2)
L("greet.walked", "greet", "Let's not waste each other's time like last time.", {"prev": ["walked", "declined"]}, prio=2)
L("greet.refused", "greet", "Open today. Lucky me.", {"prev": ["turned_away"]}, prio=2)
L("greet.stranded", "greet", "Pass is shut. I'm stuck here same as everybody. Need cash.", {"stage": [1, 1]}, prio=1)
L("greet.work", "greet", "Still no work. Still need money. Here.", {"stage": [2, 2], "not_flags": ["employed", "desperate"]}, prio=1)
L("greet.employed", "greet", "Got the job. Selling this because I don't need it anymore. Fair price, that's all.", {"flags": ["employed"]}, prio=2)
L("greet.desperate", "greet", "Look. I need this sale. Don't make it hard.", {"flags": ["desperate"]}, prio=2)
L("greet.plain1", "greet", "Morning.", {"visits": [2, 99]}, repeat=True, cd=4)
L("greet.plain2", "greet", "Quiet in here. I like that.", {"visits": [2, 99]}, repeat=True, cd=4)
L("greet.storm", "greet", "Wind's bad. Mind if I stand by the door a minute?", {"weather": ["storm"]}, prio=1)
L("greet.robbed", "greet", "I know. I know. I'm not here for that.", {"min": {"robbed": 1}}, prio=3)
L("greet.festival", "greet", "Whole town's at the festival. You and me, the only two working.", {"events": ["winter_festival"]}, prio=1)

# ---- naming his price (5) ----
L("ask.1", "ask", "I'd want {price} for this {item}.", repeat=True, cd=1)
L("ask.2", "ask", "{price}. Cash.", repeat=True, cd=2)
L("ask.3", "ask", "{price} for the {item}. Don't ask where it's from.", repeat=True, cd=3)
L("ask.4", "ask", "{price}. That's a train ticket, if the trains ever run again.", {"stage": [1, 2]})
L("ask.5", "ask", "{price}. Fair. I'm done with unfair.", {"flags": ["employed"]})

# ---- asides (10) ----
L("aside.estate", "aside", "Estate sale down by the tracks. Lot of people with money and not much sense.", {"events": ["estate_sale"]})
L("aside.storm", "aside", "Slept in the church porch last night. Pastor didn't mind. Pastor didn't know.", {"events": ["snowstorm"]})
L("aside.pass", "aside", "Pass is shut. Nobody in, nobody out. Makes people nervous. Makes them look at strangers.", {"events": ["pass_closed"]})
L("aside.cabin", "aside", "Somebody broke into a cabin up north. People look at me when they say it. I was here.", {"events": ["abandoned_cabin"]}, do={"trust": 1})
L("aside.lodge", "aside", "Lodge is hiring for the season. Woman there talks like a train. Might be worth asking.", {"events": ["lodge_prep"]})
L("aside.mine", "aside", "Mine's taking men on. Hard work. Honest. I could do worse.", {"events": ["mine_reopening"]})
L("aside.dark", "aside", "Lights went out all over town last night. Funny how loud the dark is.", {"events": ["power_outage"]})
L("aside.robber", "aside", "Heard there's a fella in a mask working this street. Lock your door at closing.", {"town_min": {"robberies": 1}})
L("aside.amos", "aside", "Old trapper let me sleep in his shed. Didn't say a word. Just left a lamp.", {"others": {"trapper": {"story_stage": 2}}, "stage": [1, 3]})
L("aside.snow", "aside", "Snow covers tracks. Good and bad.", {"weather": ["snow"]}, repeat=True, cd=7)

# ---- "about him" (15) ----
L("them.from", "them", "South. West. Places. Does it matter?",
	{"stage": [0, 0]}, player="Where are you from?", do={"trust": -1})
L("them.passing", "them", "Passing through. Was supposed to be a week. Then the snow came.",
	{"stage": [0, 0], "visits": [1, 99]}, player="What brings you to Pinecrest?")
L("them.stranded", "them", "Was going to catch the train Tuesday. Pass shut Monday night. I've got four dollars and a coat.",
	{"stage": [0, 0], "happened": ["pass_closed"], "visits": [2, 99]}, player="Why are you still in town?", do={"stage": 1, "flag": "stranded", "note": True}, prio=2)
L("them.work", "them", "Looking for work. Anything. Nobody hires a man they don't know.",
	{"stage": [1, 1], "day": [11, 999]}, player="What are you going to do?", do={"stage": 2, "flag": "job_hunt", "note": True}, prio=2)
L("them.employed", "them", "Lodge took me on. Splitting wood, hauling. Thought you'd want to know. Someone in this town treated me fair first.",
	{"stage": [2, 2], "day": [15, 999], "trust": [55, 100]}, player="Any luck finding work?", do={"stage": 3, "flag": "employed", "trust": 3, "standing": 1, "note": True}, prio=3)
L("them.desperate", "them", "No. No luck. No work. No money. Don't ask me again.",
	{"stage": [2, 2], "day": [15, 999], "trust": [0, 44]}, player="Any luck finding work?", do={"stage": 3, "flag": "desperate", "note": True}, prio=3)
L("them.work_wait", "them", "Asked at the store. The church. The garage. Same face every time.",
	{"stage": [2, 2], "day": [1, 14]}, player="Any luck finding work?")
L("them.name", "them", "Names are for people who are staying.",
	{"stage": [0, 2], "not_flags": ["employed"]}, player="What's your name?")
L("them.name2", "them", "Cal. Since I'm staying. Don't wear it out.",
	{"flags": ["employed"]}, player="What's your name?", do={"trust": 2, "note": True}, prio=1)
L("them.past", "them", "Did some things I'm not proud of. Doing better now. Mostly.",
	{"trust": [50, 100], "visits": [3, 99]}, player="What did you do before?", do={"trust": 1})
L("them.robber", "them", "That wasn't me. Wasn't. Some days I wish I'd had the nerve. Most days I'm glad I didn't.",
	{"town_min": {"robberies": 1}, "max": {"robbed": 0}, "trust": [45, 100]}, player="There's been a robber on this street.")
L("them.amos", "them", "The old trapper. He doesn't ask questions. That's the nicest thing anyone's done for me.",
	{"others": {"trapper": {"visits": 1}}, "stage": [1, 3]}, player="Know Old Amos?")
L("them.employed2", "them", "Lodge is fine. Jo talks a lot. I nod. We get along.",
	{"flags": ["employed"]}, player="How's the job?", do={"trust": 1})
L("them.desperate2", "them", "Leave it.",
	{"flags": ["desperate"]}, player="How are you holding up?", repeat=True, cd=4)
L("them.why", "them", "Because you don't look at me like the others do. Or you do, but you open the door anyway.",
	{"trust": [60, 100]}, player="Why do you keep coming here?", do={"trust": 1})

# ---- about the piece (12) ----
L("item.curios", "item", "Won it in a card game in Butte. The other fella cheated worse than me.", {"cat": ["curios"]}, player="Where'd you get this {item}?")
L("item.watches", "item", "Mine. Was. Doesn't matter now.", {"cat": ["watches"]}, player="Whose was this {item}?")
L("item.instruments", "item", "Kept me alive in the Bitterroots. Pointing south's no good to me now.", {"cat": ["instruments"]}, player="Does this {item} work?")
L("item.folk", "item", "Some old man carved it. Gave it to me for splitting his wood.", {"cat": ["folk art"]}, player="Where'd you get this {item}?")
L("item.household", "item", "Found it. Don't ask where.", {"cat": ["household"]}, player="Where'd this {item} come from?", do={"trust": -1})
L("item.toys", "item", "Had a kid once. Well. Have one. She's in Denver. Doesn't know me.", {"cat": ["toys"]}, player="A {item}? Not what I expected from you.", do={"trust": 1, "note": True})
L("item.mark", "item", "Go ahead. I don't know what you're looking for, but go ahead.", {"not_found": ["mark"]}, player="Mind if I check the maker's mark?")
L("item.mark_found", "item", "Means something to you, I guess.", {"found": ["mark"]}, player="There's a maker's mark on this {item}.")
L("item.damage", "item", "It's been places. So've I.", {"found": ["damage"]}, player="This {item} is damaged.")
L("item.cabin", "item", "No. Not from any cabin. I know what people are saying.", {"happened": ["abandoned_cabin"]}, player="This {item} isn't from that cabin up north?")
L("item.generic", "item", "Had it a while. That's all I know.", {}, player="What can you tell me about this {item}?", repeat=True, cd=3)
L("item.stolen", "item", "If it was stolen I'd be selling it in Butte, not to the only shop in a town with one road.", {}, player="Is this {item} stolen?", do={"trust": -1})

# ---- about the price (4) ----
L("price.need", "price", "It's what I need. That's how I price things now.", {}, player="How did you arrive at {price}?", repeat=True, cd=3)
L("price.room", "price", "Maybe. Make an offer. I'll tell you.", {}, player="Is there room in {price}?")
L("price.ticket", "price", "Train ticket and a meal. When the trains run.", {"stage": [1, 2]}, player="Why {price}?")
L("price.fair", "price", "It's fair. I checked with the man at the lodge.", {"flags": ["employed"]}, player="{price} seems high.")

# ---- counter, final, insult (13) ----
L("counter.1", "counter", "{price}. That's what I need.", repeat=True, cd=1)
L("counter.2", "counter", "{price}. Don't push it.", repeat=True, cd=2)
L("counter.3", "counter", "Fine. {price}.", repeat=True, cd=2)
L("counter.4", "counter", "{price}. My patience is short today.", {"patience": [0, 1]})
L("counter.5", "counter", "{price}. And that's me being friendly.", repeat=True, cd=2)
L("counter.6", "counter", "{price}. I've been worse places for less.", repeat=True, cd=3)
L("counter.7", "counter", "{price}. Because it's you.", {"rel": ["warm", "friend"]})
L("final.1", "final", "{price}. Not a cent less.", repeat=True, cd=1)
L("final.2", "final", "{price}, or I walk.", repeat=True, cd=2)
L("final.3", "final", "{price}. Don't make me ask twice.", {"flags": ["desperate"]})
L("insult.1", "insult", "Funny.", repeat=True, cd=2)
L("insult.2", "insult", "You think I'm desperate enough for that?", repeat=True, cd=2)
L("insult.3", "insult", "I've had better offers at gunpoint.", repeat=True, cd=3)

# ---- tactics (6) ----
L("tactic_damage.1", "tactic_damage", "Yeah. I see it. {price}.", {"found": ["damage"]})
L("tactic_damage.2", "tactic_damage", "Didn't notice. Doesn't matter. {price}.", {"found": ["damage"]})
L("tactic_history.1", "tactic_history", "History's my business. The price is yours.")
L("tactic_history.2", "tactic_history", "It's got a story. Not one I'm telling.")
L("tactic_margin.1", "tactic_margin", "Everybody's got to eat. {price}.")
L("tactic_margin.2", "tactic_margin", "Fair point. You sell it, you eat. {price}.")

# ---- accept, leave, decline (12) ----
L("accept.1", "accept", "Pleasure doing business.", repeat=True, cd=2)
L("accept.2", "accept", "Done.", repeat=True, cd=2)
L("accept.3", "accept", "Thanks. Means more than you'd think.", {"stage": [1, 2]})
L("accept.4", "accept", "Good. You're all right.", {"rel": ["warm", "friend"]})
L("accept.5", "accept", "Done. I'll be at the lodge if anyone's looking. Nobody's looking.", {"flags": ["employed"]})
L("accept.6", "accept", "Fine. Take it.", repeat=True, cd=3)
L("leave.1", "leave", "Shame.", repeat=True, cd=2)
L("leave.2", "leave", "Somebody else'll want it.", repeat=True, cd=3)
L("leave.3", "leave", "Remember you said no.", {"flags": ["desperate"]})
L("leave.4", "leave", "Fine. Doesn't matter.", repeat=True, cd=3)
L("decline.1", "decline", "Your call.", repeat=True, cd=2)
L("decline.2", "decline", "Right. Course not.", repeat=True, cd=3)

# ---- caught with a copy (5) ----
L("fake.1", "fake", "Huh. Guess I got taken too.", repeat=True, cd=4)
L("fake.2", "fake", "Wasn't trying to cheat you. Believe what you want.", {}, prio=1)
L("fake.3", "fake", "Man who sold me that's in Butte. Lucky for him.", repeat=True, cd=5)
L("fake.4", "fake", "Again? I'm out of luck in this town.", {"min": {"fake_exposed": 1}})
L("fake.5", "fake", "Fine. Keep your money. I'll keep my junk.", repeat=True, cd=5)

# ---- when he comes to rob instead (desperate) (8) ----
L("door_answer.robbing", "door_answer", "\"Can we talk inside?\" He doesn't take his hands out of his pockets.", repeat=True, cd=1)
L("door_answer.robbing2", "door_answer", "\"It's me. Open up.\" He won't look at the camera.", {"visits": [1, 99]}, repeat=True, cd=1)
L("demand.1", "demand", "I'm sorry about this. Open the till.", repeat=True, cd=1)
L("demand.2", "demand", "Don't make me do something stupid. The money.", repeat=True, cd=1)
L("demand.desperate", "demand", "You could've helped. Nobody helped. The till.", {"flags": ["desperate"]}, prio=2)
L("flee.1", "flee", "He flinches at the alarm and runs, coat flapping.", repeat=True, cd=1)
L("grab.1", "grab", "He grabs something off a shelf on his way out, not even looking what!", repeat=True, cd=1)
L("paid.1", "paid", "He takes {price} without looking at you, and goes.", repeat=True, cd=1)

L("porch.extra1", "porch", "The stranger, leaning on the post, hands in his pockets.", {"visits": [1, 99]}, repeat=True, cd=2)
L("porch.extra2", "porch", "The stranger, studying the lane one way, then the other.", {"visits": [1, 99]}, repeat=True, cd=2)
L("porch.extra3", "porch", "The stranger, collar up, waiting.", {"visits": [1, 99]}, repeat=True, cd=2)

b.save()
