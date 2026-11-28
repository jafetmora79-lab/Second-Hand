import sys; sys.path.insert(0, __file__.rsplit("\\", 1)[0] if "\\" in __file__ else __file__.rsplit("/", 1)[0])
from common import Book
b = Book("collector_b")
L = b.L
# Mr. Pell, the buyer who collects instruments and timepieces for his catalogue of the valley. Analytical, formal, wealthy, patient,
# hard to impress. His story: 0 the catalogue (week 1) -> 1 standing requests (a pocket watch first) -> 2 a commission (a surveying compass
# or a camera) -> 3 "patron" (requests filled, he tells his circle about the shop) or "wary" (you offered him a copy: he examines everything).
b.style = {"voice": "formal, exact"}
b.tactics = {
	"maker": {"raise": 0.12, "trust": 1, "patience": 0},     ## he respects a dealer who reads marks
	"story": {"raise": 0.04, "trust": 1, "patience": 0},
	"rival": {"raise": 0.08, "trust": -2, "patience": -1},   ## he dislikes being played off against Miss Vale
}

# ---- porch and door (11) ----
L("porch.first", "porch", "A tall man in a green overcoat, a leather notebook under his arm.", {"visits": [0, 0]})
L("porch.back", "porch", "Mr. Pell, writing in his notebook, the pencil very sharp.", {"visits": [1, 99]}, repeat=True, cd=4)
L("porch.request", "porch", "Mr. Pell, looking expectantly at your window.", {"min": {"active_requests": 1}}, prio=1)
L("porch.wary", "porch", "Mr. Pell, polishing a jeweller's loupe of his own.", {"flags": ["wary"]}, prio=2)
L("porch.storm", "porch", "Mr. Pell, entirely unbothered by the storm, buttoned to the chin.", {"weather": ["storm"]}, prio=1)
L("porch.patron", "porch", "Mr. Pell, with a well-dressed stranger he seems to be showing round.", {"flags": ["patron"]}, prio=2)
L("porch.snow", "porch", "Mr. Pell, brushing snow from his notebook with a handkerchief.", {"weather": ["snow"], "visits": [1, 99]}, repeat=True, cd=5)
L("porch.festival", "porch", "Mr. Pell, a festival rosette pinned crooked on his lapel. Someone else pinned it.", {"events": ["winter_festival"]}, prio=1)
L("door_answer.1", "door_answer", "\"Pell. I'm buying, not selling.\"")
L("door_answer.2", "door_answer", "\"Mr. Pell. For the catalogue.\"", {"visits": [1, 99]})
L("door_answer.3", "door_answer", "\"Pell. I believe you may have something I asked for.\"", {"stage": [1, 2]}, prio=1)
L("door_reject.1", "door_reject", "Noted.")
L("door_reject.2", "door_reject", "I'll call again. Perhaps.", {"visits": [2, 99]})
L("door_reject.3", "door_reject", "There are other dealers in Cedar Falls.", {"prev": ["turned_away"]}, prio=1)

# ---- greetings (15) ----
L("greet.first", "greet", "Mr. Pell. I'm cataloguing the collections of this valley: instruments and timepieces.", {"visits": [1, 1]}, prio=3)
L("greet.second", "greet", "Good day. Your shelves are more interesting than I expected. Let's see if that continues.", {"visits": [2, 2]}, prio=1)
L("greet.sold", "greet", "The last piece you sold me has its own page now. Page forty.", {"prev": ["sold"]}, prio=2)
L("greet.refused", "greet", "Open, I see. Let us make up for lost time.", {"prev": ["turned_away"]}, prio=2)
L("greet.walked", "greet", "You held out for more last time. I respect that. Within limits.", {"prev": ["walked"]}, prio=2)
L("greet.wary", "greet", "Good day. I'll be examining everything myself today, if you don't mind.", {"flags": ["wary"]}, prio=3)
L("greet.request", "greet", "Have you found what I asked for? No? Then show me what you have.", {"stage": [1, 2]}, prio=1)
L("greet.patron", "greet", "I've mentioned your shop at the Spokane society. You may get letters. Answer them promptly.", {"flags": ["patron"]}, prio=2)
L("greet.harlan", "greet", "Have you come across any Harlan pieces? Real ones, I mean.", {"happened": ["estate_sale"]})
L("greet.plain1", "greet", "Good day. I have an hour.", {"visits": [2, 99]}, repeat=True, cd=4)
L("greet.plain2", "greet", "Let's see what the week has brought you.", {"visits": [2, 99]}, repeat=True, cd=4)
L("greet.storm", "greet", "A little snow never stopped a good catalogue.", {"weather": ["storm"]}, prio=1)
L("greet.lodge", "greet", "I've taken rooms at the lodge for the season. The coffee is abominable. The decor came from you, I'm told.", {"happened": ["lodge_open"]}, prio=1)
L("greet.rumors", "greet", "I hear there are copies going round the valley. I trust none have found their way onto your shelves.", {"events": ["fake_rumors"]}, prio=1)
L("greet.festival", "greet", "I've been made a judge at the festival. Something about carved ice. I've no idea why.", {"events": ["winter_festival"]}, prio=1)

# ---- looking at the shelves (12) ----
L("browse.1", "browse", "What have you got?", repeat=True, cd=1)
L("browse.2", "browse", "Show me your instruments and your timepieces. Nothing else interests me.", repeat=True, cd=2)
L("browse.3", "browse", "Let's see what you've found for me.", repeat=True, cd=2)
L("browse.4", "browse", "Your best piece first, please. Time is the one thing I collect that I can't buy.", repeat=True, cd=3)
L("browse.5", "browse", "I'll look at each one carefully. Don't hover.", {"flags": ["wary"]})
L("browse.6", "browse", "And is the piece I asked about among them?", {"stage": [1, 2], "wants": True})
L("empty.1", "empty", "Nothing for my catalogue today, I'm afraid.", repeat=True, cd=1)
L("empty.2", "empty", "No instruments, no timepieces. A shame.", repeat=True, cd=2)
L("empty.3", "empty", "Nothing. Do keep an eye out. A pocket watch would interest me.", {"stage": [0, 1]})
L("empty.4", "empty", "Nothing again. I'll call next week.", {"visits": [3, 99]})
L("empty.5", "empty", "Quiet shelves. The storm, I expect.", {"happened": ["snowstorm"]})
L("more.1", "more", "Good. What else have you got?", repeat=True, cd=1)

# ---- offers (10) ----
L("offer.1", "offer", "I'll give you {price} for the {item}.", repeat=True, cd=1)
L("offer.2", "offer", "A decent example. {price}.", repeat=True, cd=2)
L("offer.3", "offer", "Hm. Not bad. {price} for the {item}.", repeat=True, cd=2)
L("offer.4", "offer", "{price}. That's a fair price in this valley, if not in Spokane.", repeat=True, cd=3)
L("offer.5", "offer", "Now this fills a gap. {price}.", {"wants": True}, repeat=True, cd=3)
L("offer.6", "offer", "I've been looking for one like this. {price}, and I'm being generous.", {"stage": [1, 2]}, repeat=True, cd=3)
L("offer.7", "offer", "I've examined it. It's genuine. {price}.", {"flags": ["wary"]}, repeat=True, cd=2)
L("offer.8", "offer", "{price}. For a dealer whose word I trust.", {"flags": ["patron"]})
L("offer.9", "offer", "The {item}. Yes. {price}, and I'll take it today.", repeat=True, cd=3)
L("offer.10", "offer", "{price}. I've paid more for less, but I'd rather not make a habit of it.", repeat=True, cd=4)

# ---- the player pushes (14) ----
L("push_up.1", "push_up", "Hm. I could go to {price}.", repeat=True, cd=1)
L("push_up.2", "push_up", "You drive a harder bargain than you look. {price}.", repeat=True, cd=2)
L("push_up.3", "push_up", "Very well. {price}.", repeat=True, cd=2)
L("push_up.4", "push_up", "{price}. The catalogue has a budget, you understand.", repeat=True, cd=2)
L("push_up.5", "push_up", "{price}. I'll note your persistence.", repeat=True, cd=3)
L("push_up.6", "push_up", "Because it fills a gap: {price}.", {"wants": True})
L("push_last.1", "push_last", "All right. {price}, and not a cent more.", repeat=True, cd=1)
L("push_last.2", "push_last", "{price}. That is my final figure.", repeat=True, cd=2)
L("push_last.3", "push_last", "{price}. Push again and I'll take my custom elsewhere.", repeat=True, cd=2)
L("push_last.4", "push_last", "{price}. I don't haggle twice.", repeat=True, cd=3)
L("push_walk.1", "push_walk", "Then I'll look elsewhere.", repeat=True, cd=1)
L("push_walk.2", "push_walk", "I'm afraid we're too far apart. Good day.", repeat=True, cd=2)
L("push_walk.3", "push_walk", "No. I know what it's worth, and so do you.", repeat=True, cd=2)
L("push_walk.4", "push_walk", "Greed is unbecoming in a dealer. Good day.", {"visits": [2, 99]})

# ---- sold, refused, fake (13) ----
L("sold.1", "sold", "A pleasure doing business.", repeat=True, cd=1)
L("sold.2", "sold", "Excellent. Page forty-one.", repeat=True, cd=3)
L("sold.3", "sold", "Good. Wrap it in something, would you? The snow.", repeat=True, cd=2)
L("sold.4", "sold", "Done. You may have a future in this, you know.", {"visits": [2, 99]})
L("sold.5", "sold", "Splendid. That completes the request. I'm obliged.", {"stage": [1, 2], "wants": True})
L("sold.6", "sold", "Thank you. My catalogue is better for your shop.", {"flags": ["patron"]})
L("decline.1", "decline", "Suit yourself.", repeat=True, cd=1)
L("decline.2", "decline", "As you wish. I'll remember the price.", repeat=True, cd=2)
L("decline.3", "decline", "Not for sale? Then why is it on a shelf?", repeat=True, cd=3)
L("spot_fake.1", "spot_fake", "This is a reproduction. I'm surprised at you.", repeat=True, cd=2)
L("spot_fake.2", "spot_fake", "The {item}... the mark is wrong. A copy. Did you know?", repeat=True, cd=2)
L("spot_fake.3", "spot_fake", "A reproduction. I'll be checking everything you show me from now on.", {"not_flags": ["wary"]}, prio=1, do={"flag": "wary", "trust": -5})
L("spot_fake.4", "spot_fake", "Another copy. I'm keeping a list, you understand.", {"flags": ["wary"]}, prio=1, do={"trust": -3})

# ---- standing requests (6) ----
L("request.watch", "request", "I'm after a pocket watch, a railway one if possible. Find me one and I'll pay a third over.",
	{"stage": [0, 0], "visits": [2, 99]}, do={"stage": 1, "request": {"kind": "pocket_watch", "bonus": 0.33, "days": 7}, "note": True}, prio=2)
L("request.compass", "request", "A commission, if you'll take it: a surveyor's compass, brass. Bring me a good one and I'll pay well over the odds.",
	{"stage": [1, 1], "min": {"completed_requests": 1}}, do={"stage": 2, "request": {"kind": "compass", "bonus": 0.4, "days": 8}, "note": True}, prio=2)
L("request.camera", "request", "I find myself in need of a folding camera. For the catalogue's photographs. A good one.",
	{"stage": [1, 1], "day": [10, 999], "max": {"completed_requests": 0}}, do={"stage": 2, "request": {"kind": "camera", "bonus": 0.3, "days": 7}, "note": True}, prio=1)
L("request.patron", "request", "I've done well by this shop. I'll be telling the Spokane society. Expect visitors with deep pockets and short patience.",
	{"stage": [2, 2], "min": {"completed_requests": 1}, "trust": [55, 100], "day": [14, 999]}, do={"stage": 3, "flag": "patron", "trust": 3, "standing": 3, "note": True}, prio=3)
L("request.reminder", "request", "The piece I asked about: still looking? Good. Keep looking.", {"min": {"active_requests": 1}}, repeat=True, cd=3)
L("request.wary", "request", "I had meant to ask you to find something for me. I've thought better of it.", {"flags": ["wary"], "stage": [1, 2]}, do={"stage": 3}, prio=2)

# ---- selling tactics (9) ----
L("tactic_maker.1", "tactic_maker", "You've read the mark. Good. Then you know I can't argue. {price}.", {"found": ["mark"]})
L("tactic_maker.2", "tactic_maker", "Ah, you noticed. Few do. {price}.", {"found": ["mark"]})
L("tactic_maker.3", "tactic_maker", "Yes, I saw the mark too. I'd hoped you hadn't. {price}.", {"found": ["mark"]})
L("tactic_story.1", "tactic_story", "A good provenance is worth something. A little. {price}.")
L("tactic_story.2", "tactic_story", "Stories are free. But I like that one. {price}.")
L("tactic_story.3", "tactic_story", "I'll put that in the catalogue entry. {price}.")
L("tactic_rival.1", "tactic_rival", "Miss Vale? She'd pay that and then not know what she owned. {price}, and don't do that again.")
L("tactic_rival.2", "tactic_rival", "Playing me against the lodge? Crude. Effective, but crude. {price}.")
L("tactic_rival.3", "tactic_rival", "Then sell it to them. ... {price}. Fine.")

# ---- asides (10) ----
L("aside.estate", "aside", "The Harlan sale: I bought three pieces. Two are genuine. I'm still deciding about the third.", {"events": ["estate_sale"]})
L("aside.pass", "aside", "The pass being closed suits me. No dealers from the city. Just you and me.", {"events": ["pass_closed"]})
L("aside.storm", "aside", "I spent the storm cataloguing by lamplight. Very productive. Very cold.", {"happened": ["snowstorm"], "not_events": ["snowstorm"]})
L("aside.vale", "aside", "Miss Vale and I correspond. Badly. She thinks I'm a pedant. I think she's right, but it hardly matters.", {"others": {"collector": {"visits": 1}}})
L("aside.mine", "aside", "The mine reopening will bring men with wages and no taste. Your margins will improve.", {"happened": ["mine_reopening"]})
L("aside.cabin", "aside", "The cabin up north: they took a theodolite. If it surfaces, I'd like to see it before the sheriff does.", {"events": ["abandoned_cabin"]})
L("aside.dark", "aside", "The outage stopped every clock in my rooms. I spent the morning setting them. Most rewarding.", {"happened": ["power_outage"]})
L("aside.lodge", "aside", "The lodge is open. My rooms look out on your street. I watch who comes and goes.", {"events": ["lodge_open"]})
L("aside.rumors", "aside", "Copies in the valley. Someone has talent. Misdirected, but talent.", {"events": ["fake_rumors"]})
L("aside.snow", "aside", "Snow is good for business. People stay in and clear their attics.", {"weather": ["snow"]}, repeat=True, cd=7)

# ---- "about him" (10) ----
L("them.catalogue", "them", "Every instrument and timepiece made or used in this valley since eighteen-sixty. Two hundred and twelve entries so far.",
	{}, player="What's the catalogue for?", do={"trust": 1, "note": True})
L("them.why", "them", "Someone has to remember what things were for. Everyone else only wants to know what they're worth.",
	{"visits": [2, 99]}, player="Why catalogue all this?", do={"trust": 1})
L("them.spokane", "them", "Spokane. A house full of clocks, all slightly wrong. My late wife insisted.",
	{"visits": [2, 99]}, player="Where are you from?", do={"note": True})
L("them.vale", "them", "She has a good eye and a poor temper. I have the opposite. We'd make one excellent dealer.",
	{"others": {"collector": {"visits": 1}}}, player="Do you know Miss Vale?")
L("them.request", "them", "The thing I asked you to find. Have you forgotten? I haven't.",
	{"min": {"active_requests": 1}}, player="Anything you're looking for?")
L("them.fake", "them", "Copies offend me less than dealers who sell them knowingly. I hope you're only the first kind.",
	{"flags": ["wary"]}, player="About that copy...", do={"trust": 1})
L("them.patron", "them", "The society meets in March. Your name will come up. Favourably.",
	{"flags": ["patron"]}, player="How's the catalogue coming?", do={"trust": 1})
L("them.lodge", "them", "Jo has good energy and no restraint. The lobby has eleven clocks. None of them agree.",
	{"others": {"decorator": {"visits": 1}}}, player="Have you seen the lodge?")
L("them.hobby", "them", "A hobby? It is a discipline.",
	{"visits": [3, 99]}, player="Is this a hobby for you?")
L("them.nearly", "them", "The catalogue is nearly complete. You've been a great help.",
	{"min": {"completed_requests": 1}, "day": [14, 999]}, player="How's the catalogue coming?", do={"trust": 1})

L("farewell.1", "farewell", "Good day.", repeat=True, cd=1)
L("farewell.2", "farewell", "Another time. Do keep my interests in mind.", repeat=True, cd=2)
L("farewell.3", "farewell", "I'll call again next week. Punctually.", repeat=True, cd=2)
L("farewell.4", "farewell", "Good day. Mind the step, it's icy. I nearly went over.", {"weather": ["snow", "storm"]}, repeat=True, cd=3)

L("porch.extra1", "porch", "Mr. Pell, consulting his pocket watch.", {"visits": [1, 99]}, repeat=True, cd=2)
L("porch.extra2", "porch", "Mr. Pell, reading the notice in your window, lips pursed.", {"visits": [1, 99]}, repeat=True, cd=2)
L("porch.extra3", "porch", "Mr. Pell, perfectly upright, waiting to be let in.", {"visits": [1, 99]}, repeat=True, cd=2)

b.save()
