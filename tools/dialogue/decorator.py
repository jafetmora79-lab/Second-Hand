import sys; sys.path.insert(0, __file__.rsplit("\\", 1)[0] if "\\" in __file__ else __file__.rsplit("/", 1)[0])
from common import Book
b = Book("decorator")
L = b.L
# Jo, from the lodge. Talkative, energetic, generous, a little impulsive; buys household pieces, curios and folk art for the lodge, and
# brings the town's news. Her story: 0 furnishing the lodge before the season (week 1-2) -> 1 the guests arrive and talk (once the lodge
# opens, after you've sold to her) -> 2 a special request for the winter festival display -> 3 "recommends" (sends her guests your way) or
# "burned" (a copy you sold her was spotted by a guest).
b.style = {"voice": "quick, warm"}
b.tactics = {
	"maker": {"raise": 0.06, "trust": 1, "patience": 0},     ## marks matter less to her than charm
	"story": {"raise": 0.12, "trust": 2, "patience": 1},     ## a story is something she can tell the guests
	"rival": {"raise": 0.06, "trust": -1, "patience": -1},
}

# ---- porch and door (14) ----
L("porch.first", "porch", "A young woman in a red coat and a cream knit hat, stamping her feet and grinning at the camera.", {"visits": [0, 0]})
L("porch.back", "porch", "Jo from the lodge, waving at the camera with a whole arm.", {"visits": [1, 99]}, repeat=True, cd=4)
L("porch.list", "porch", "Jo, reading a long list off the back of an envelope, lips moving.", {"stage": [0, 1]}, repeat=True, cd=5)
L("porch.storm", "porch", "Jo, scarf over her face, hopping from foot to foot in the storm.", {"weather": ["storm"]}, prio=1)
L("porch.festival", "porch", "Jo with a basket of pine garlands, a ribbon in her hat.", {"events": ["winter_festival"]}, prio=1)
L("porch.guests", "porch", "Jo, and behind her two guests from the lodge peering in your window.", {"flags": ["recommends"]}, prio=2)
L("porch.burned", "porch", "Jo, not waving this time.", {"flags": ["burned"]}, prio=2)
L("porch.snow", "porch", "Jo, catching snow on her mitten and showing it to the camera.", {"weather": ["snow"], "visits": [1, 99]}, repeat=True, cd=5)
L("door_answer.1", "door_answer", "\"Jo, from the lodge! Let me in, it's freezing.\"")
L("door_answer.2", "door_answer", "\"It's Jo! I'm buying, I promise!\"", {"visits": [1, 99]})
L("door_answer.3", "door_answer", "\"Jo! I've got news AND money!\"", {"stage": [1, 3]}, prio=1)
L("door_reject.1", "door_reject", "Oh! Okay! Busy day? Next time!")
L("door_reject.2", "door_reject", "Fine, fine. I'll try the hardware store. They've got a lamp shaped like a fish.", {"visits": [2, 99]})
L("door_reject.3", "door_reject", "Twice now. I'm starting to take it personally.", {"prev": ["turned_away"]}, prio=1)

# ---- greetings (15) ----
L("greet.first", "greet", "Hi! Jo, from the lodge. We're reopening for the season and I need pieces with a bit of character.", {"visits": [1, 1]}, prio=3)
L("greet.second", "greet", "Me again! The lobby's coming together. Got anything for the bedrooms?", {"visits": [2, 2]}, prio=1)
L("greet.sold", "greet", "The {prev_item} you sold me? It's on the mantel and everybody touches it. Good sign.", {"prev": ["sold"]}, prio=2)
L("greet.refused", "greet", "You're open! I knocked last time. I may have knocked a lot.", {"prev": ["turned_away"]}, prio=2)
L("greet.walked", "greet", "Okay, I've had a think and I'm ready to haggle properly this time. Probably.", {"prev": ["walked"]}, prio=2)
L("greet.guests", "greet", "Guests keep asking about our antiques. I send them your way.", {"stage": [1, 3], "not_flags": ["burned"]}, prio=1)
L("greet.festival", "greet", "The festival's nearly here and the display's half empty. Help me.", {"stage": [2, 2]}, prio=1)
L("greet.recommends", "greet", "The lodge is full and half of it came from your shelves. I tell everyone. EVERYONE.", {"flags": ["recommends"]}, prio=2)
L("greet.burned", "greet", "Okay. Before anything. One of the guests said that piece was a copy. Was it?", {"flags": ["burned"], "not_flags": ["burned_said"]}, prio=3, do={"flag": "burned_said"})
L("greet.after_burned", "greet", "Hi. Let's just be careful this time, yeah?", {"flags": ["burned_said"]}, prio=1)
L("greet.plain1", "greet", "Hi hi hi. I've got twenty minutes and a budget. Mostly twenty minutes.", {"visits": [2, 99]}, repeat=True, cd=4)
L("greet.plain2", "greet", "Morning! What've you got that would look good next to a fireplace?", {"visits": [2, 99]}, repeat=True, cd=4)
L("greet.storm", "greet", "I walked! In THAT! I deserve a bargain.", {"weather": ["storm"]}, prio=1)
L("greet.open", "greet", "We're OPEN! Fourteen guests! One of them is a baron. Or he says he is.", {"events": ["lodge_open"], "not_flags": ["opened_told"]}, prio=2, do={"flag": "opened_told"})
L("greet.dark", "greet", "We had guests during the power cut and I told ghost stories. Two of them checked out. Worth it.", {"happened": ["power_outage"], "not_flags": ["ghost_told"]}, prio=1, do={"flag": "ghost_told"})

# ---- looking at the shelves (12) ----
L("browse.1", "browse", "What have you got?", repeat=True, cd=1)
L("browse.2", "browse", "Show me something cosy. Or old. Old and cosy.", repeat=True, cd=2)
L("browse.3", "browse", "Anything for the lobby? It needs a centrepiece. Or ten.", repeat=True, cd=2)
L("browse.4", "browse", "Ooh. Okay. Show me what you'd put in your own house.", repeat=True, cd=3)
L("browse.5", "browse", "Something for the festival display? Wood, ideally. Carved, ideally. Bear-shaped, ideally.", {"stage": [2, 2]})
L("browse.6", "browse", "Show me, but tell me honestly what it is this time.", {"flags": ["burned_said"]})
L("empty.1", "empty", "Nothing quite right for the lodge today.", repeat=True, cd=1)
L("empty.2", "empty", "Oh, nothing homey? That's okay! I'll be back. I'm always back.", repeat=True, cd=2)
L("empty.3", "empty", "Nothing for me. Get some lamps! Everyone needs lamps.", repeat=True, cd=3)
L("empty.4", "empty", "Bare shelves. The storm, huh? Everybody's hibernating.", {"happened": ["snowstorm"]})
L("empty.5", "empty", "No folk art? The festival's coming! Find me a carving. Please.", {"stage": [2, 2]})
L("more.1", "more", "Ooh. What else have you got?", repeat=True, cd=1)

# ---- offers (10) ----
L("offer.1", "offer", "I'll give you {price} for the {item}.", repeat=True, cd=1)
L("offer.2", "offer", "Oh, I love it. {price}?", repeat=True, cd=2)
L("offer.3", "offer", "The guests would go mad for this {item}. {price}!", repeat=True, cd=2)
L("offer.4", "offer", "This is perfect for the reading room. {price}.", repeat=True, cd=3)
L("offer.5", "offer", "Okay, I shouldn't, but... {price}.", repeat=True, cd=3)
L("offer.6", "offer", "For the festival display? {price}, easy.", {"stage": [2, 2], "wants": True})
L("offer.7", "offer", "{price}. Is it real? Tell me it's real.", {"flags": ["burned_said"]}, repeat=True, cd=2)
L("offer.8", "offer", "{price}. Mates' rates. We're mates, right?", {"flags": ["recommends"]})
L("offer.9", "offer", "That {item} has a face. Things with faces sell rooms. {price}.", repeat=True, cd=4)
L("offer.10", "offer", "{price}! Don't tell my manager. I'm the manager.", {"visits": [3, 99]})

# ---- the player pushes (14) ----
L("push_up.1", "push_up", "Hm. I could go to {price}.", repeat=True, cd=1)
L("push_up.2", "push_up", "Ugh. Okay. {price}. You're good at this.", repeat=True, cd=2)
L("push_up.3", "push_up", "Fine! {price}! I'll take it out of the coffee budget.", repeat=True, cd=2)
L("push_up.4", "push_up", "{price}, because I already know where it's going.", repeat=True, cd=2)
L("push_up.5", "push_up", "Oh you're tough today. {price}.", repeat=True, cd=3)
L("push_up.6", "push_up", "{price}. For the festival. For the bears.", {"stage": [2, 2]})
L("push_last.1", "push_last", "All right. {price}, and not a cent more.", repeat=True, cd=1)
L("push_last.2", "push_last", "{price}. That's it. That's all the lodge has.", repeat=True, cd=2)
L("push_last.3", "push_last", "{price}. Really. I'll have to sell a chair.", repeat=True, cd=2)
L("push_last.4", "push_last", "{price}, and I'm making a face about it.", repeat=True, cd=3)
L("push_walk.1", "push_walk", "Then I'll look elsewhere.", repeat=True, cd=1)
L("push_walk.2", "push_walk", "Too rich for the lodge! Bye for now!", repeat=True, cd=2)
L("push_walk.3", "push_walk", "Okay, no. I like you, but no.", repeat=True, cd=2)
L("push_walk.4", "push_walk", "I'll find a cheaper bear. Somewhere. Probably.", {"stage": [2, 2]})

# ---- sold, refused, fake (13) ----
L("sold.1", "sold", "A pleasure doing business.", repeat=True, cd=1)
L("sold.2", "sold", "Yes! It's going right by the fire.", repeat=True, cd=2)
L("sold.3", "sold", "Wrap it up! No, don't, I'll carry it like a baby.", repeat=True, cd=3)
L("sold.4", "sold", "The guests are going to love this. I'm going to love this.", repeat=True, cd=3)
L("sold.5", "sold", "The festival display is DONE. You've saved me. Come see it.", {"stage": [2, 2], "wants": True})
L("sold.6", "sold", "Thank you! Come up to the lodge sometime. Half of it's yours anyway.", {"flags": ["recommends"]})
L("decline.1", "decline", "Suit yourself.", repeat=True, cd=1)
L("decline.2", "decline", "Not for sale? Then why's it so pretty?", repeat=True, cd=2)
L("decline.3", "decline", "Fair. I'd keep it too.", repeat=True, cd=3)
L("spot_fake.1", "spot_fake", "Hm, this looks newer than you said. No thanks.", repeat=True, cd=2)
L("spot_fake.2", "spot_fake", "Wait, this {item}... the paint's too bright. A copy?", repeat=True, cd=2)
L("spot_fake.3", "spot_fake", "My gran had the real one. This isn't it.", repeat=True, cd=3)
L("spot_fake.4", "spot_fake", "Uh-uh. Not after last time.", {"flags": ["burned"]}, prio=1)

# ---- standing requests (6) ----
L("request.lobby", "request", "Keep an eye out for a big lantern for the lobby. I'll pay a quarter over.",
	{"stage": [0, 0], "visits": [2, 99]}, do={"stage": 1, "request": {"kind": "lantern", "bonus": 0.25, "days": 7}, "note": True}, prio=1)
L("request.festival", "request", "Special request! The festival display needs a carved bear. A real one. I'll pay a lot.",
	{"stage": [0, 1], "day": [14, 999], "not_happened": ["winter_festival"]}, do={"stage": 2, "request": {"kind": "carved_bear", "bonus": 0.4, "days": 6}, "note": True}, prio=2)
L("request.festival2", "request", "Or a decoy duck! For the pond scene. Don't ask about the pond scene.",
	{"stage": [2, 2]}, do={"request": {"kind": "duck_decoy", "bonus": 0.3, "days": 5}}, prio=1)
L("request.recommends", "request", "I've told every guest about you. Expect strangers with money. You're welcome.",
	{"stage": [1, 2], "min": {"sold_to_them": 3}, "trust": [55, 100], "not_flags": ["burned"], "day": [15, 999]},
	do={"stage": 3, "flag": "recommends", "trust": 3, "standing": 3, "note": True}, prio=3)
L("request.reminder", "request", "Still looking for my thing? You're a star.", {"min": {"active_requests": 1}}, repeat=True, cd=3)
L("request.burned", "request", "I was going to ask you to find something for the festival. Maybe I'll do it myself.", {"flags": ["burned"]}, do={"stage": 3}, prio=2)

# ---- selling tactics (9) ----
L("tactic_maker.1", "tactic_maker", "A real maker's mark! I can put that on a little card! {price}.", {"found": ["mark"]})
L("tactic_maker.2", "tactic_maker", "Ooh, signed. Guests love signed. {price}.", {"found": ["mark"]})
L("tactic_maker.3", "tactic_maker", "Okay, a mark. Fine. {price}. I don't really know what that means but okay.", {"found": ["mark"]})
L("tactic_story.1", "tactic_story", "Oh, I can tell that story at dinner! {price}!")
L("tactic_story.2", "tactic_story", "Stop, I'm going to cry. {price}.")
L("tactic_story.3", "tactic_story", "That's so good. The guests will eat that up. {price}.")
L("tactic_rival.1", "tactic_rival", "Pell? Ugh. He'd stick it in a drawer with a label. {price}, and it gets a fireplace.")
L("tactic_rival.2", "tactic_rival", "Don't play me off against people! ... {price}. Fine.")
L("tactic_rival.3", "tactic_rival", "Miss Vale wants it? Then it MUST be good. {price}.")

# ---- asides (10) ----
L("aside.estate", "aside", "I went to the Harlan sale. Bought a moose head. Nobody stopped me.", {"events": ["estate_sale"]})
L("aside.prep", "aside", "Fourteen rooms to fill before the guests come. I dream about armchairs.", {"events": ["lodge_prep"]})
L("aside.storm", "aside", "We're snowed in up there! Well, not right now. Right now I'm here. But mostly.", {"events": ["snowstorm"]})
L("aside.pass", "aside", "With the pass shut, guests can't leave. Great for business. Terrible for the guests.", {"events": ["pass_closed"]})
L("aside.lindgren", "aside", "The Lindgrens are moving! They gave me their piano. I don't play. Nobody plays. It's beautiful.", {"events": ["family_moving"]})
L("aside.mine", "aside", "Mine's reopening! The bosses are staying at the lodge. They tip in coins. Lots of coins.", {"happened": ["mine_reopening"]})
L("aside.drifter", "aside", "I hired that quiet stranger to split wood. He's very good at it. He's very good at not talking.", {"others": {"drifter": {"flags": ["employed"]}}})
L("aside.toby", "aside", "Toby helped me carry chairs. He told me the whole history of sleds. The WHOLE history.", {"others": {"kid": {"visits": 1}}})
L("aside.festival", "aside", "The festival! Lanterns everywhere, mulled wine, and Mr. Pell judging ice sculptures with a magnifying glass.", {"events": ["winter_festival"]})
L("aside.snow", "aside", "More snow! The guests are going to love it. I'm going to need more blankets.", {"weather": ["snow"]}, repeat=True, cd=7)

# ---- "about her" (10) ----
L("them.lodge", "them", "My aunt's. She left it to me and I said yes before I'd seen the roof. The roof is a whole story.",
	{}, player="How did you end up running the lodge?", do={"trust": 1, "note": True})
L("them.style", "them", "Cosy. Warm. Like your grandmother's house if your grandmother had taste and fourteen bedrooms.",
	{"visits": [1, 99]}, player="What look are you going for?")
L("them.guests", "them", "A baron, maybe. Two schoolteachers. A man who only eats toast. A honeymoon couple who never come out.",
	{"happened": ["lodge_open"]}, player="Who's staying at the lodge?", do={"trust": 1})
L("them.news", "them", "Okay, news: the Lindgrens are leaving, the mine's hiring, and Miss Vale had a shouting match with the post office.",
	{"day": [12, 999]}, player="Any news from town?", do={"trust": 1})
L("them.pell", "them", "Mr. Pell has taken rooms with us. He sends his eggs back if they're not exactly four minutes. I time them now.",
	{"others": {"collector_b": {"visits": 1}}, "happened": ["lodge_open"]}, player="How's Mr. Pell as a guest?")
L("them.burned", "them", "I'm not angry. I'm embarrassed. A guest knew more than me in my own lobby. Just... be straight with me.",
	{"flags": ["burned"]}, player="About that copy...", do={"trust": 2})
L("them.recommends", "them", "Best decision I made this winter was walking into this shop. Second best was the moose.",
	{"flags": ["recommends"]}, player="How's the lodge doing?", do={"trust": 1})
L("them.before", "them", "I sold hats in Seattle. Then I inherited a lodge. Life is very silly.",
	{"visits": [2, 99]}, player="What did you do before the lodge?")
L("them.festival", "them", "We're doing the whole lobby as a winter forest. Carvings, lanterns, the lot. Bears are essential.",
	{"stage": [2, 2]}, player="What are you planning for the festival?")
L("them.amos", "them", "Old Amos fixed our sleigh runners for free and then wouldn't take a coffee. Who doesn't take a coffee?",
	{"others": {"trapper": {"visits": 1}}}, player="Do you know Old Amos?")

L("farewell.1", "farewell", "Bye! Get some lamps!", repeat=True, cd=1)
L("farewell.2", "farewell", "Okay, next time! Save me something cosy!", repeat=True, cd=2)
L("farewell.3", "farewell", "Bye bye! Come up to the lodge for a cocoa sometime!", repeat=True, cd=2)
L("farewell.4", "farewell", "See you! Don't freeze!", {"weather": ["snow", "storm"]}, repeat=True, cd=3)

L("porch.extra1", "porch", "Jo, waving with a mitten.", {"visits": [1, 99]}, repeat=True, cd=2)
L("porch.extra2", "porch", "Jo, humming something and rocking on her heels.", {"visits": [1, 99]}, repeat=True, cd=2)
L("porch.extra3", "porch", "Jo, peering past the camera into the shop.", {"visits": [1, 99]}, repeat=True, cd=2)

L("them.toys", "them", "We've turned the old boot room into a games room for the guests' kids. Bring me toys! Old ones. Tin ones. Ones that go.",
	{"happened": ["lodge_open"]}, player="Anything new at the lodge?", do={"note": True}, prio=1)

b.save()
