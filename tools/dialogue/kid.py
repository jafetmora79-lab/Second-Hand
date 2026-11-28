import sys; sys.path.insert(0, __file__.rsplit("\\", 1)[0] if "\\" in __file__ else __file__.rsplit("/", 1)[0])
from common import Book
b = Book("kid")
L = b.L
# Toby, the kid. Energetic, honest, chatty, easily tricked, wants to grow up. His story: 0 saving for a sled (week 1) ->
# 1 a rival trader, Tommy Briggs, and learning to read maker's marks (week 2) -> 2 the sled bought ("sled": the game sets it once the shop
# has paid him enough) -> 3 a real find, because he checked the mark ("find", when the shop taught him marks) or fooled by Tommy ("fooled").
b.style = {"voice": "fast, excited", "fake_chance": 0.14}
b.tactics = {
	"damage": {"cut": 0.08, "trust": -1, "patience": -1},
	"history": {"cut": 0.0, "trust": 1, "patience": 1},
	"margin": {"cut": 0.04, "trust": -1, "patience": 0},
}

# ---- porch (8) ----
L("porch.first", "porch", "A boy of about ten in a red cap and mittens, bouncing on the step.", {"visits": [0, 0]})
L("porch.back", "porch", "Toby, bouncing. He waves at the camera with both mittens.", {"visits": [1, 99]}, repeat=True, cd=4)
L("porch.sled", "porch", "Toby, with a brand-new sled on a rope behind him. He keeps looking back at it.", {"flags": ["sled"]}, prio=2)
L("porch.storm", "porch", "Toby, nearly hidden in a snowdrift, grinning like the storm is a present.", {"weather": ["storm"]}, prio=1)
L("porch.loupe", "porch", "Toby, squinting at something through a magnifying glass that's far too big for him.", {"min": {"taught_marks": 1}}, prio=1)
L("porch.sack", "porch", "Toby, dragging a flour sack that clinks.", {"stage": [1, 3]}, repeat=True, cd=5)
L("porch.sulk", "porch", "Toby, kicking the step. Not bouncing.", {"flags": ["fooled"]}, prio=2)
L("porch.snow", "porch", "Toby, catching snowflakes on his tongue while he waits.", {"weather": ["snow"], "visits": [1, 99]}, repeat=True, cd=5)
L("door_reject.1", "door_reject", "Aww. Okay. Tomorrow?")
L("door_reject.2", "door_reject", "I'll come back when you're not busy!", {"visits": [2, 99]})
L("door_reject.3", "door_reject", "You never let me in anymore.", {"prev": ["turned_away"]}, prio=1)

# ---- greetings (15) ----
L("greet.first", "greet", "Hi! I'm Toby. I found this in my grandpa's attic. Is it worth something? Is it?", {"visits": [1, 1]}, prio=3)
L("greet.second", "greet", "It's me again! I found more stuff. Grandpa says I can sell it if I stop asking.", {"visits": [2, 2]}, prio=1)
L("greet.fair", "greet", "You gave me a good price last time! I counted it four times.", {"prev": ["bought"], "min": {"fair_deals": 1}}, prio=2)
L("greet.lowball", "greet", "My grandpa said you tried to cheat me last time. Did you? He says you did.", {"prev": ["lowball"]}, prio=2)
L("greet.walked", "greet", "I brought it back. Maybe you changed your mind? People do that.", {"prev": ["walked", "declined"]}, prio=2)
L("greet.refused", "greet", "You didn't open the door last time. I waited ages. Like, five minutes.", {"prev": ["turned_away"]}, prio=2)
L("greet.tommy", "greet", "Tommy Briggs says he's a better trader than me. He's not. Look what I've got.", {"stage": [1, 1]}, prio=1)
L("greet.sled", "greet", "I GOT IT! The sled! Red runners! I went down Miller's Hill eleven times!", {"flags": ["sled"], "not_flags": ["sled_told"]}, prio=4, do={"flag": "sled_told", "trust": 2})
L("greet.after_sled", "greet", "Hi! The sled's outside. Don't let anyone take it. I'll be quick.", {"flags": ["sled_told"]}, prio=1)
L("greet.find", "greet", "I checked the mark first this time! Like you showed me! Look!", {"flags": ["find"]}, prio=2)
L("greet.fooled", "greet", "Tommy tricked me. I'm not talking about it.", {"flags": ["fooled"]}, prio=2)
L("greet.plain1", "greet", "Hi! It's cold! I ran the whole way! Do you want to see?", {"visits": [2, 99]}, repeat=True, cd=4)
L("greet.plain2", "greet", "Okay okay okay. Don't laugh. I think this one's really old.", {"visits": [2, 99]}, repeat=True, cd=4)
L("greet.storm", "greet", "My mom doesn't know I'm out. Don't tell her. The snow's up to here!", {"weather": ["storm"]}, prio=1)
L("greet.festival", "greet", "There's a snow sculpture contest at the festival! I'm doing a bear. It looks like a potato.", {"events": ["winter_festival"]}, prio=1)

# ---- naming his price (5) ----
L("ask.1", "ask", "I'd want {price} for this {item}! Is that a lot? It sounds like a lot.", repeat=True, cd=2)
L("ask.2", "ask", "Grandpa said ask {price} for the {item} and don't take less. I might take less.", repeat=True, cd=2)
L("ask.3", "ask", "{price}! That's what Tommy got for his, and his was worse.", {"stage": [1, 3]}, repeat=True, cd=3)
L("ask.4", "ask", "Um. {price}? I need it for the sled.", {"not_flags": ["sled"]}, repeat=True, cd=3)
L("ask.5", "ask", "{price}. I'm saving for a magnifying glass now. A proper one.", {"flags": ["sled"]})

# ---- asides (10) ----
L("aside.estate", "aside", "There's a sale at the old railway station with a stuffed moose. A whole moose! I didn't buy it.", {"events": ["estate_sale"]})
L("aside.storm", "aside", "No school! The teacher couldn't get down the hill. Best storm ever.", {"events": ["snowstorm"]})
L("aside.pass", "aside", "No trains means no comics. The new ones are stuck in Cedar Falls. It's a tragedy.", {"events": ["pass_closed"]})
L("aside.dark", "aside", "We had candles last night! Mom made shadow puppets. I did a wolf. It was scary.", {"events": ["power_outage"]})
L("aside.cabin", "aside", "Someone broke into the old Peterson cabin. Tommy says it was a bear. Bears don't take radios.", {"events": ["abandoned_cabin"]})
L("aside.lodge", "aside", "The lodge has a moose head now! Jo says I can visit it.", {"happened": ["lodge_open"]})
L("aside.festival", "aside", "Are you going to the festival? There's a sled race! I'll win if I have a sled.", {"events": ["winter_festival"]})
L("aside.widow", "aside", "I carried Mrs. Holt's shopping. She gave me a toffee. It was older than me.", {"others": {"widow": {"visits": 1}}})
L("aside.amos", "aside", "Old Amos showed me a real wolf track. He says he's not scared of anything. Except Mrs. Holt.", {"others": {"trapper": {"visits": 1}}})
L("aside.mine", "aside", "My uncle's going to work at the mine. He says he'll bring me back a rock. I hope it's gold.", {"happened": ["mine_reopening"]})

# ---- "about him" (15) ----
L("them.sled", "them", "A Flexible Flyer at the hardware store! Red runners! It's ninety dollars. I've got eleven.",
	{"not_flags": ["sled"]}, player="What are you saving for?", do={"flag": "saving", "note": True})
L("them.grandpa", "them", "He's got a whole attic. He says most of it is junk but junk is just treasure nobody's looked at.",
	{"visits": [1, 99]}, player="Does your grandpa mind you selling this?")
L("them.tommy", "them", "Tommy Briggs. He trades too. He says he got twenty dollars for a spoon. A SPOON. I bet it was a fancy spoon.",
	{"stage": [0, 0], "day": [8, 999], "visits": [2, 99]}, player="Are you the only kid trading around here?", do={"stage": 1, "flag": "tommy", "note": True}, prio=2)
L("them.marks", "them", "Wait, what's a maker's mark? Like a signature? On a spoon? Show me!",
	{"stage": [1, 3], "max": {"taught_marks": 0}}, player="Do you know how to check a maker's mark?", do={"trust": 1})
L("them.marks_learning", "them", "I've been looking at the bottoms of everything at home. Mom thinks I'm being weird. I found a mark on the gravy boat!",
	{"min": {"taught_marks": 1}}, player="Still checking for marks?", do={"trust": 1})
L("them.sled_bought", "them", "Ninety dollars! I counted it at the counter and the man counted it again and it was right both times!",
	{"flags": ["sled"], "stage": [0, 1]}, player="So, did you get the sled?", do={"stage": 2, "trust": 2, "note": True}, prio=3)
L("them.sled_wait", "them", "Not yet. I'm getting closer though. Like, a quarter. A bit more than a quarter.",
	{"not_flags": ["sled"], "min": {"paid_total": 20}}, player="How's the sled fund?")
L("them.find", "them", "I traded Tommy my marbles for a pocket thing with a mark on it. I looked it up. It's REAL. Tommy's going to be so mad.",
	{"stage": [2, 2], "day": [15, 999], "min": {"taught_marks": 1}}, player="Found anything good lately?", do={"stage": 3, "flag": "find", "trust": 3, "standing": 1, "note": True}, prio=3)
L("them.fooled", "them", "I traded Tommy my whole sled fund for a 'real' bear. Grandpa says it's from a shop. Tommy says no backsies.",
	{"stage": [1, 2], "day": [15, 999], "max": {"taught_marks": 0}}, player="Found anything good lately?", do={"stage": 3, "flag": "fooled", "note": True}, prio=3)
L("them.grown", "them", "When I grow up I'm going to have a shop like this. Bigger. With a bell that plays a song.",
	{"visits": [3, 99]}, player="What do you want to be when you grow up?", do={"trust": 1})
L("them.mom", "them", "She works at the post office. She knows everyone's business. That's what she says, anyway.",
	{"visits": [2, 99]}, player="What do your parents do?")
L("them.school", "them", "School's okay. Arithmetic is easy now because I count my money every night.",
	{"visits": [2, 99]}, player="How's school?")
L("them.after_find", "them", "Tommy's mad at me. It's great. He asked me to look at HIS stuff. I charged him a nickel.",
	{"flags": ["find"]}, player="How's Tommy taking it?", do={"trust": 1})
L("them.after_fooled", "them", "Grandpa says everyone gets fooled once. He got fooled by a mule. I don't know what that means.",
	{"flags": ["fooled"]}, player="Are you all right?", do={"trust": 1})
L("them.jo", "them", "Jo at the lodge gave me a quarter for helping carry chairs. She talks even faster than me.",
	{"others": {"decorator": {"visits": 1}}}, player="Do you know Jo from the lodge?")

# ---- about the piece (12) ----
L("item.curios", "item", "It was on the top shelf. I had to stand on a chair on a box. Don't tell my mom.", {"cat": ["curios"]}, player="Where'd you find this {item}?")
L("item.watches", "item", "Grandpa says it was his dad's. He says it never kept time. Maybe it just needs winding?", {"cat": ["watches"]}, player="Whose was this {item}?")
L("item.instruments", "item", "It points north. Or it used to. Now it points at the stove.", {"cat": ["instruments"]}, player="Does this {item} work?")
L("item.folk", "item", "Somebody carved it! With a knife! I'm not allowed knives yet.", {"cat": ["folk art"]}, player="Do you know who made this {item}?")
L("item.household", "item", "It was in the shed with the spiders. I was very brave.", {"cat": ["household"]}, player="Where'd you find this {item}?")
L("item.toys", "item", "It was my dad's when he was little! He says I can sell it if I promise not to cry.", {"cat": ["toys"]}, player="Are you sure you want to sell this {item}?")
L("item.tommy", "item", "I traded Tommy for it. He said it's real. Is it real? He crossed his heart.", {"stage": [1, 3]}, player="Where'd this {item} come from?", do={"note": True})
L("item.mark", "item", "Where? Show me the mark! I want to learn!", {"not_found": ["mark"]}, player="Want me to check the maker's mark?")
L("item.mark_found", "item", "That's a mark? Like a signature? Cool! So it's real?", {"found": ["mark"]}, player="See this? That's the maker's mark.", do={"trust": 1})
L("item.damage", "item", "That was already there! I swear! Okay, maybe I dropped it once.", {"found": ["damage"]}, player="There's damage on this {item}.")
L("item.clean", "item", "I cleaned it with spit. Mom says that's disgusting. Is it worth more now?", {}, player="Did you clean this {item}?")
L("item.generic", "item", "I don't know much about it. But it's old. Old is good, right?", {}, player="What do you know about this {item}?", repeat=True, cd=3)

# ---- about the price (4) ----
L("price.sled", "price", "That's how much the sled costs divided by... I don't know. It's a good number.", {"not_flags": ["sled"]}, player="How did you come up with {price}?")
L("price.grandpa", "price", "Grandpa said start high, because grown-ups always go lower. Is that true?", {}, player="{price} seems high.", repeat=True, cd=3)
L("price.tommy", "price", "Tommy says always ask more than you want. So I asked more than I want.", {"stage": [1, 3]}, player="Why {price}?")
L("price.honest", "price", "Honestly? I just said a number. What's it really worth?", {"min": {"fair_deals": 1}}, player="Is {price} fair?", do={"trust": 1})

# ---- counter, final, insult (13) ----
L("counter.1", "counter", "{price}? Please? I'm saving for something.", repeat=True, cd=1)
L("counter.2", "counter", "How about {price}? That's like a deal.", repeat=True, cd=2)
L("counter.3", "counter", "Um. {price}? Is that how this works?", repeat=True, cd=2)
L("counter.4", "counter", "{price}! Final answer! No wait. {price}. Yeah.", repeat=True, cd=3)
L("counter.5", "counter", "Grandpa's going to ask. {price}?", repeat=True, cd=2)
L("counter.6", "counter", "{price}. Tommy would've given me more. Probably.", {"stage": [1, 3]})
L("counter.7", "counter", "Okay, {price}, because you're nice.", {"rel": ["warm", "friend"]})
L("final.1", "final", "{price}, okay? I can't go lower or my grandpa'll be mad.", repeat=True, cd=1)
L("final.2", "final", "{price}. That's the lowest. I counted.", repeat=True, cd=2)
L("final.3", "final", "{price}! Last chance! That's what Tommy says.", {"stage": [1, 3]})
L("insult.1", "insult", "What? That's not fair!", repeat=True, cd=2)
L("insult.2", "insult", "Hey! I'm not dumb, you know.", repeat=True, cd=2)
L("insult.3", "insult", "That's not even enough for a soda.", repeat=True, cd=3)

# ---- tactics (6) ----
L("tactic_damage.1", "tactic_damage", "Aw, man. I didn't see that. {price}?", {"found": ["damage"]})
L("tactic_damage.2", "tactic_damage", "That's just a little bit broken. {price}, then. Okay.", {"found": ["damage"]})
L("tactic_history.1", "tactic_history", "It's from Grandpa's attic. He says it came over on a boat. Or a train. Something with a chimney.")
L("tactic_history.2", "tactic_history", "My great-grandma had it. She was really strict and had a mustache. Not a big one.")
L("tactic_margin.1", "tactic_margin", "Oh. You have to sell it again? I didn't think of that. {price}?")
L("tactic_margin.2", "tactic_margin", "So you need to make money too. Okay. That's fair. {price}.")

# ---- accept, leave, decline (12) ----
L("accept.1", "accept", "Yes! Thanks a million!", repeat=True, cd=2)
L("accept.2", "accept", "Deal! Wait till Tommy hears.", {"stage": [1, 3]})
L("accept.3", "accept", "That's sled money! Thanks!", {"not_flags": ["sled"]}, repeat=True, cd=3)
L("accept.4", "accept", "Thanks! You're my favourite shop. You're the only shop, but still.", {"rel": ["warm", "friend"]})
L("accept.5", "accept", "Yes! I'm going to count it outside.", repeat=True, cd=3)
L("accept.6", "accept", "Okay! Shake on it. Your hand's cold.", repeat=True, cd=4)
L("leave.1", "leave", "Fine. I'll try someone else.", repeat=True, cd=2)
L("leave.2", "leave", "Grandpa said you'd be like this.", repeat=True, cd=3)
L("leave.3", "leave", "Okay. Bye. I'm keeping it then.", repeat=True, cd=3)
L("leave.4", "leave", "I'm telling Tommy you're mean.", {"stage": [1, 3]})
L("decline.1", "decline", "Oh. Okay. Bye then.", repeat=True, cd=2)
L("decline.2", "decline", "Nobody wants anything good anymore.", repeat=True, cd=3)

# ---- caught with a copy (5) ----
L("fake.1", "fake", "What?! Tommy said it was real!", {"stage": [1, 3]}, prio=1)
L("fake.2", "fake", "It's fake? How do you know? Show me how you know.", repeat=True, cd=4, do={"trust": 1})
L("fake.3", "fake", "Aw. I thought I'd found treasure.", repeat=True, cd=4)
L("fake.4", "fake", "Not again. I'm checking the marks from now on. Every single one.", {"min": {"fake_exposed": 1}}, prio=1)
L("fake.5", "fake", "Grandpa's going to laugh at me. He laughs at me a lot.", repeat=True, cd=5)

L("porch.extra1", "porch", "Toby, pressing his nose to your window.", {"visits": [1, 99]}, repeat=True, cd=2)
L("porch.extra2", "porch", "Toby, jumping up and down to keep warm.", {"visits": [1, 99]}, repeat=True, cd=2)
L("porch.extra3", "porch", "Toby, talking to himself about something very important.", {"visits": [1, 99]}, repeat=True, cd=2)

b.save()
