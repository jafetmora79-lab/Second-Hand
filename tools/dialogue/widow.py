import sys; sys.path.insert(0, __file__.rsplit("\\", 1)[0] if "\\" in __file__ else __file__.rsplit("/", 1)[0])
from common import Book
b = Book("widow")
L = b.L
# Mrs. Holt, the widow. Gentle, sentimental, honest; selling her late husband Edwin's things a piece at a time. Her story:
# 0 memories (week 1) -> 1 the house is cold, coal is dear (week 2) -> 2 her daughter wants her to move down the valley (when the Lindgrens
# move) -> 3 she leaves grateful ("thanks": treated fairly) or regretful ("regret": haggled hard over Edwin's things).
b.style = {"voice": "gentle, wandering", "fake_chance": 0.1}
b.tactics = {
	"damage": {"cut": 0.06, "trust": -1, "patience": 0},
	"history": {"cut": 0.02, "trust": 2, "patience": 2},
	"margin": {"cut": 0.05, "trust": 0, "patience": 0},
}

# ---- porch (8) ----
L("porch.first", "porch", "An old woman in a grey shawl, a bundle held close like a sleeping cat.", {"visits": [0, 0]})
L("porch.back", "porch", "Mrs. Holt, with another bundle wrapped in a tea towel.", {"visits": [1, 99]}, repeat=True, cd=4)
L("porch.cold", "porch", "Mrs. Holt, blowing on her fingers. Her shawl is the same one, a little more darned.", {"stage": [1, 1]}, prio=1)
L("porch.storm", "porch", "Mrs. Holt, out in this. She's wrapped the bundle in her own scarf.", {"weather": ["storm"]}, prio=2)
L("porch.boxes", "porch", "Mrs. Holt, with a wooden box under each arm. More than usual.", {"stage": [2, 2]}, prio=1)
L("porch.thanks", "porch", "Mrs. Holt, smiling at the camera as if it were an old friend.", {"flags": ["thanks"]}, prio=2)
L("porch.regret", "porch", "Mrs. Holt, looking at the door a long time before she rings.", {"flags": ["regret"]}, prio=2)
L("porch.snow", "porch", "Mrs. Holt, snow on her shoulders, waiting patiently.", {"weather": ["snow"], "visits": [1, 99]}, repeat=True, cd=6)
L("door_reject.1", "door_reject", "Oh. Another time, then, dear.")
L("door_reject.2", "door_reject", "I'll try the post office. They sometimes know someone.", {"visits": [2, 99]})
L("door_reject.3", "door_reject", "I'd hoped... never mind. It's cold. I'll go home.", {"prev": ["turned_away"]}, prio=1)

# ---- greetings (15) ----
L("greet.first", "greet", "Hello, dear. My name's Mrs. Holt. My husband passed in the spring, and I'm finding homes for his things.", {"visits": [1, 1]}, prio=3)
L("greet.second", "greet", "Hello again, dear. You were kind last time. I've brought another of Edwin's.", {"visits": [2, 2]}, prio=1)
L("greet.fair", "greet", "You treated me right last time. I told my sister about you.", {"prev": ["bought"], "min": {"fair_deals": 1}}, prio=2)
L("greet.lowball", "greet", "I thought about what you offered last time. I suppose things are only worth what someone will pay.", {"prev": ["lowball"]}, prio=2)
L("greet.walked", "greet", "I took it home again last time. It sat on the table looking at me. Here it is.", {"prev": ["walked", "declined"]}, prio=2)
L("greet.refused", "greet", "Oh, you're open. I came the other day, but the door stayed shut.", {"prev": ["turned_away"]}, prio=2)
L("greet.cold", "greet", "Forgive the gloves, dear. The parlour's like an icebox. I've been keeping to the kitchen.", {"stage": [1, 1]}, prio=1)
L("greet.moving", "greet", "I've been sorting everything into boxes. Keep, give, sell. The sell box is the fullest.", {"stage": [2, 2]}, prio=1)
L("greet.thanks", "greet", "There you are. My favourite shop. Don't tell the grocer.", {"flags": ["thanks"]}, prio=2)
L("greet.regret", "greet", "Good morning. I'll keep it short. I know you're busy.", {"flags": ["regret"]}, prio=2)
L("greet.plain1", "greet", "Good morning, dear. I've walked down slowly, so forgive my breath.", {"visits": [2, 99]}, repeat=True, cd=5)
L("greet.plain2", "greet", "Hello, dear. Edwin always said I'd end up talking to shopkeepers. Here I am.", {"visits": [2, 99]}, repeat=True, cd=5)
L("greet.storm", "greet", "Don't scold me, dear. I couldn't sit in that house another minute.", {"weather": ["storm"]}, prio=1)
L("greet.festival", "greet", "Have you been to the green? They've hung lanterns. Edwin and I used to dance there. Badly.", {"events": ["winter_festival"]}, prio=1)
L("greet.dark", "greet", "Did your lights go too? I sat with a candle and his old radio, which of course doesn't work without the lights.", {"events": ["power_outage"]}, prio=1)

# ---- naming her price (5) ----
L("ask.1", "ask", "I'd want {price} for this {item}, if that's not too much.", repeat=True, cd=2)
L("ask.2", "ask", "Would {price} be fair for the {item}? I never know these things.", repeat=True, cd=2)
L("ask.3", "ask", "My sister said to ask {price}. She's braver than me.", repeat=True, cd=3)
L("ask.4", "ask", "{price}, dear. It needs to go to someone who'll look after it.", repeat=True, cd=3)
L("ask.5", "ask", "I'd want {price}. I'm sorry, the coal man was round this morning.", {"stage": [1, 2]})

# ---- asides (10) ----
L("aside.estate", "aside", "They're selling the Harlan things down by the station. All that work, gone in an afternoon. I couldn't watch.", {"events": ["estate_sale"]})
L("aside.storm", "aside", "My neighbour's boy dug out my path. I gave him a biscuit tin. Edwin's, actually, but he'd have wanted it.", {"events": ["snowstorm"]})
L("aside.pass", "aside", "No trains. My daughter can't come up, and I can't go down. We write a great deal.", {"events": ["pass_closed"]})
L("aside.lindgren", "aside", "The Lindgrens are leaving. Thirty years next door to the church. It makes one think.", {"events": ["family_moving"]})
L("aside.lodge", "aside", "Jo from the lodge stopped by my gate. Such a bright girl. She wants everything 'cosy'. I said, you should feel my parlour.", {"happened": ["lodge_prep"], "others": {"decorator": {"visits": 1}}})
L("aside.amos", "aside", "Mr. Amos brought me a sack of firewood and left before I could thank him. He's like that.", {"others": {"trapper": {"story_stage": 1}}, "stage": [1, 3]})
L("aside.toby", "aside", "That little Toby carried my shopping up the hill. He told me all about a sled. At length.", {"others": {"kid": {"visits": 1}}})
L("aside.cabin", "aside", "Someone broke into a cabin up the north road. I keep my door locked now. Edwin never did.", {"events": ["abandoned_cabin"]})
L("aside.mine", "aside", "They're opening the mine again. Edwin worked it, before the war. He'd come home grey with it.", {"happened": ["mine_reopening"]})
L("aside.snow", "aside", "Pretty, isn't it. Edwin would say that every single morning. Every single one.", {"weather": ["snow"]}, repeat=True, cd=7)

# ---- "about her" (15) ----
L("them.edwin", "them", "Edwin. He fixed clocks and radios, and anything else that ticked or hummed. Forty-one years. He was terrible at dancing.",
	{"stage": [0, 3]}, player="Tell me about your husband.", do={"trust": 1, "note": True})
L("them.alone", "them", "It's quiet. I talk to the kettle. The kettle doesn't answer, which makes it a better listener than Edwin, God rest him.",
	{"visits": [1, 4]}, player="How are you managing?", do={"trust": 1})
L("them.cold", "them", "Coal's gone up again with the pass shut. I've closed off the front rooms. Edwin's things are in there, getting cold. Better they go to someone warm.",
	{"stage": [0, 0], "day": [8, 999], "visits": [2, 99]}, player="How are you managing this winter?", do={"stage": 1, "flag": "cold", "note": True}, prio=2)
L("them.daughter", "them", "My daughter wants me to come down the valley and live with them. The Lindgrens are going, and I keep thinking: why not me too?",
	{"stage": [1, 1], "happened": ["family_moving"]}, player="Have you thought about the future?", do={"stage": 2, "flag": "moving", "note": True}, prio=2)
L("them.daughter_wait", "them", "My daughter writes every week. She worries. I tell her I've got a good fire. I haven't, but I tell her.",
	{"stage": [1, 1], "not_happened": ["family_moving"]}, player="Does your family visit?")
L("them.thanks", "them", "I've decided. I'm going down to my daughter's in spring. I wanted you to know you made this easier. Edwin's things went to someone fair.",
	{"stage": [2, 2], "day": [15, 999], "min": {"fair_deals": 2}, "max": {"lowballs": 0}}, player="Have you decided about moving?",
	do={"stage": 3, "flag": "thanks", "trust": 4, "standing": 2, "note": True}, prio=3)
L("them.regret", "them", "I'm going down to my daughter's. I wish I'd kept a few more of his things. Some of them went for so little.",
	{"stage": [2, 2], "day": [15, 999], "min": {"lowballs": 1}}, player="Have you decided about moving?", do={"stage": 3, "flag": "regret", "trust": -2}, prio=3)
L("them.unsure", "them", "Some days yes, some days no. The house has his shape in it. Hard to leave a shape.",
	{"stage": [2, 2], "day": [1, 14]}, player="Have you decided about moving?")
L("them.after_thanks", "them", "Packing slowly. I've kept his watch and his reading glasses. The rest is just things. You helped me see that.",
	{"flags": ["thanks"]}, player="How's the packing going?", do={"trust": 1})
L("them.after_regret", "them", "Fine, dear. Fine. Let's just see what you think of this one.",
	{"flags": ["regret"]}, player="How are you?", repeat=True, cd=4)
L("them.sister", "them", "Ruth, in Cedar Falls. She sells everything. I've never seen a woman so cheerful about getting rid of things.",
	{"visits": [2, 99]}, player="Who's this sister of yours?")
L("them.dance", "them", "The winter festival, nineteen twenty-nine. He stood on my foot six times and I married him anyway.",
	{"visits": [3, 99]}, player="How did you two meet?", do={"trust": 2, "note": True})
L("them.workshop", "them", "His bench is still in the back room, with a clock in pieces on it. I can't bring myself to touch it.",
	{"visits": [2, 99], "stage": [0, 2]}, player="Did he work from home?")
L("them.amos", "them", "Amos? He and Edwin went hunting once. They came back with nothing and didn't speak for a week. Best friends after.",
	{"others": {"trapper": {"visits": 1}}}, player="Do you know Old Amos?")
L("them.vale", "them", "Miss Vale came round asking to see Edwin's workshop. I said no. She looked at my mantelpiece like a hawk at a hen house.",
	{"others": {"collector": {"visits": 1}}}, player="Has anyone else asked about his things?")

# ---- about the piece (12) ----
L("item.curios", "item", "This was in our parlour forty years. I can't look at it without hearing him whistle.", {"cat": ["curios"]}, player="Where's this {item} from?")
L("item.watches", "item", "He wound it every morning before his tea. I forget, so it stops. That seems wrong.", {"cat": ["watches"]}, player="Tell me about this {item}.")
L("item.instruments", "item", "He took it walking. He was never lost once, and never once on time.", {"cat": ["instruments"]}, player="Where's this {item} from?")
L("item.folk", "item", "Someone made it by hand for him, years ago. He kept it on the windowsill.", {"cat": ["folk art"]}, player="Who made this {item}?")
L("item.household", "item", "We used it every day. I still reach for it.", {"cat": ["household"]}, player="Tell me about this {item}.")
L("item.toys", "item", "Our boy's. He's grown, in Portland. He said sell it. He doesn't know what he's saying.", {"cat": ["toys"]}, player="Whose was this {item}?", do={"note": True})
L("item.mark", "item", "A mark? I wouldn't know, dear. Edwin did the knowing. Look all you like.", {"not_found": ["mark"]}, player="May I check the maker's mark?")
L("item.mark_found", "item", "Oh, you've found something. Edwin used to get that same look.", {"found": ["mark"]}, player="There's a maker's mark on this {item}.", do={"trust": 1})
L("item.damage", "item", "Oh dear. I hadn't seen that. I'm sorry. I don't want to cheat anyone.", {"found": ["damage"]}, player="You know about the damage on this {item}?", do={"trust": 1})
L("item.keep", "item", "I've thought about it. My hands aren't steady enough to look after it now.", {}, player="Are you sure you want to sell this {item}?", do={"trust": 1})
L("item.generic", "item", "It's been in the house since before the war. Edwin always looked after it.", {}, player="What do you know about this {item}?", repeat=True, cd=3)
L("item.last", "item", "One of the last. The house is very bare now. It echoes.", {"stage": [2, 3]}, player="Do you have much left?")

# ---- about the price (4) ----
L("price.sister", "price", "My sister said {price}. I don't know where she gets her numbers.", {}, player="How did you arrive at {price}?", repeat=True, cd=3)
L("price.coal", "price", "That's what a ton of coal costs this week, dear. I worked it out on the back of an envelope.", {"stage": [1, 2]}, player="Why {price}?", do={"note": True})
L("price.unsure", "price", "Is it too much? Tell me honestly. Edwin always said I underprice my scones.", {}, player="{price} seems high.")
L("price.ticket", "price", "That's a train ticket down the valley, and a little over for the porter.", {"stage": [2, 3]}, player="Why {price}?", do={"note": True})

# ---- counter, final, insult (13) ----
L("counter.1", "counter", "Could we say {price}? It meant a lot to him.", repeat=True, cd=1)
L("counter.2", "counter", "Oh dear. {price}? I'd feel better.", repeat=True, cd=2)
L("counter.3", "counter", "{price}, perhaps? I'm no good at this.", repeat=True, cd=2)
L("counter.4", "counter", "How about {price}? My sister will tell me off otherwise.", repeat=True, cd=2)
L("counter.5", "counter", "{price}. I'm sorry, I'm getting tired.", {"patience": [0, 1]})
L("counter.6", "counter", "Meet me at {price}, dear. Edwin always said meet in the middle.", repeat=True, cd=3)
L("counter.7", "counter", "{price}. For you, because you've been kind.", {"rel": ["warm", "friend"]})
L("final.1", "final", "I'm sorry, dear, I couldn't go below {price}.", repeat=True, cd=1)
L("final.2", "final", "{price}. That's as low as I can bear.", repeat=True, cd=2)
L("final.3", "final", "{price}. The coal man won't take less from me.", {"stage": [1, 2]})
L("insult.1", "insult", "Oh. I see. I'd hoped it was worth more than that.", repeat=True, cd=2)
L("insult.2", "insult", "Is it really so little? Oh dear.", repeat=True, cd=2)
L("insult.3", "insult", "Edwin paid more than that for it in nineteen thirty.", repeat=True, cd=3)

# ---- tactics (6) ----
L("tactic_damage.1", "tactic_damage", "Oh, I hadn't seen that. You're right, of course. {price}?", {"found": ["damage"]})
L("tactic_damage.2", "tactic_damage", "That must have been the move to the back room. I'm sorry. {price}.", {"found": ["damage"]})
L("tactic_history.1", "tactic_history", "He bought it the year we married. He said every house needs one good thing. This was ours.")
L("tactic_history.2", "tactic_history", "It sat by his chair. When he was ill, he'd hold it. I don't know why. Something to hold.")
L("tactic_margin.1", "tactic_margin", "Of course, dear. You need to sell it on. {price}, then.")
L("tactic_margin.2", "tactic_margin", "I hadn't thought of that. Everyone must live. {price}.")

# ---- accept, leave, decline (12) ----
L("accept.1", "accept", "Thank you, dear. Look after it.", repeat=True, cd=3)
L("accept.2", "accept", "Thank you. That will keep the fire going.", {"stage": [1, 2]})
L("accept.3", "accept", "He'd be glad it went to you.", {"rel": ["warm", "friend"]})
L("accept.4", "accept", "There. That's done. I always feel lighter going home.", repeat=True, cd=3)
L("accept.5", "accept", "Thank you. I'll buy something nice for my daughter's children.", {"stage": [2, 3]})
L("accept.6", "accept", "Lovely. Don't sell it to anyone unkind.", repeat=True, cd=4)
L("leave.1", "leave", "I'll try somewhere else.", repeat=True, cd=2)
L("leave.2", "leave", "I'd rather keep it, then. Good day, dear.", repeat=True, cd=3)
L("leave.3", "leave", "Never mind. It can go back on the windowsill.", repeat=True, cd=3)
L("leave.4", "leave", "I'm sorry I wasted your time.", {"patience": [0, 0]})
L("decline.1", "decline", "Oh. I understand. Another time.", repeat=True, cd=2)
L("decline.2", "decline", "That's all right, dear. Not everything suits everyone.", repeat=True, cd=3)

# ---- caught with a copy (5) ----
L("fake.1", "fake", "A copy? But it was Edwin's... Oh. Oh, he must have known.", {}, prio=1)
L("fake.2", "fake", "Edwin bought it from a man at a fair. He always said he'd been had. I thought he was joking.", repeat=True, cd=5)
L("fake.3", "fake", "I'm so sorry. I'd never knowingly... please don't think that.", {"visits": [2, 99]})
L("fake.4", "fake", "Well. It still sat on our mantel forty years. That was real enough.", {"min": {"fake_exposed": 1}})
L("fake.5", "fake", "Oh, how embarrassing. Do you want me to take it home?", repeat=True, cd=5)

L("porch.extra1", "porch", "Mrs. Holt, holding her bundle with both hands, smiling at nobody in particular.", {"visits": [1, 99]}, repeat=True, cd=2)
L("porch.extra2", "porch", "Mrs. Holt, pulling her shawl tighter.", {"visits": [1, 99]}, repeat=True, cd=2)
L("porch.extra3", "porch", "Mrs. Holt, looking at your window display with interest.", {"visits": [1, 99]}, repeat=True, cd=2)

b.save()
