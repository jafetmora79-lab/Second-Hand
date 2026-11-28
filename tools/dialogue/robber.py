import sys; sys.path.insert(0, __file__.rsplit("\\", 1)[0] if "\\" in __file__ else __file__.rsplit("/", 1)[0])
from common import Book
b = Book("robber")
L = b.L
# The man in the balaclava. Nervous under the bluster; remembers the shop (the alarm, the till) and the town's news. Never redeemed:
# but he gets warier, and the town talks about him ("robberies" in the town's tally).
b.style = {"voice": "hoarse, jumpy"}

# ---- porch (8) ----
L("porch.1", "porch", "A man with his face covered. Hands in his pockets. He doesn't look at the camera.", repeat=True, cd=1)
L("porch.2", "porch", "Someone in a dark scarf pulled up to the eyes, shoulders hunched.", repeat=True, cd=2)
L("porch.3", "porch", "A big man, hood up, scarf over his face. He keeps checking the lane.", repeat=True, cd=2)
L("porch.storm", "porch", "A figure in the storm, face wrapped. Everyone's face is wrapped today. Almost everyone's.", {"weather": ["storm"]}, prio=1, repeat=True, cd=3)
L("porch.back", "porch", "That green coat. That scarf. You've seen them before.", {"min": {"robbed": 1}}, prio=2, repeat=True, cd=2)
L("porch.festival", "porch", "Someone in a festival mask. Not a festive one.", {"events": ["winter_festival"]}, prio=1)
L("porch.dark", "porch", "A shape on the step in the half dark, very still.", {"happened": ["power_outage"]}, repeat=True, cd=6)
L("porch.snow", "porch", "A man with his face covered, snow on his shoulders. He's been standing a while.", {"weather": ["snow"]}, repeat=True, cd=3)

# ---- at the door (6) ----
L("door_answer.1", "door_answer", "\"Open up. I've got something to sell.\" He doesn't say what.", repeat=True, cd=1)
L("door_answer.2", "door_answer", "\"Delivery.\" There's no parcel.", repeat=True, cd=2)
L("door_answer.3", "door_answer", "\"It's cold. Just let me in a minute.\" His voice is muffled. He doesn't say who he is.", repeat=True, cd=2)
L("door_answer.4", "door_answer", "\"Selling. Antiques. Old ones.\" He doesn't seem sure.", repeat=True, cd=3)
L("door_answer.back", "door_answer", "\"Open the door.\" Nothing else.", {"min": {"robbed": 1}}, prio=1, repeat=True, cd=2)
L("door_answer.pass", "door_answer", "\"Trains aren't running. Need to sell something.\" He doesn't hold anything up.", {"events": ["pass_closed"]}, prio=1)
L("door_reject.1", "door_reject", "\"Fine. Your loss.\" He trudges off up the lane.", repeat=True, cd=1)
L("door_reject.2", "door_reject", "He kicks the step once and walks off.", repeat=True, cd=2)
L("door_reject.3", "door_reject", "\"Smart.\" He goes.", {"min": {"robbed": 1}}, prio=1, repeat=True, cd=2)

# ---- the demand (12) ----
L("demand.1", "demand", "Hands where I can see them. Open the till.", repeat=True, cd=1)
L("demand.2", "demand", "Nice and quiet now. All the cash, in the bag.", repeat=True, cd=1)
L("demand.3", "demand", "Don't. Move. Just the money and nobody gets hurt.", repeat=True, cd=2)
L("demand.4", "demand", "Till. Now. I'm not asking twice.", repeat=True, cd=2)
L("demand.5", "demand", "Easy. Easy. I just want the cash.", repeat=True, cd=2)
L("demand.storm", "demand", "Nobody's coming in this weather. Just you and me. The till.", {"weather": ["storm"]}, prio=1)
L("demand.dark", "demand", "Nobody saw me come in. Keep it that way. Cash.", {"events": ["power_outage"]}, prio=1)
L("demand.festival", "demand", "Whole town's on the green. Nobody's listening. Open it.", {"events": ["winter_festival"]}, prio=1)
L("demand.pass", "demand", "Pass is shut and I need out of this valley. Your money's my ticket.", {"events": ["pass_closed"]}, prio=1)
L("repeat_demand.1", "repeat_demand", "Remember me? Same as last time. Don't make it hard.", {"min": {"robbed": 1}}, prio=2, repeat=True, cd=3)
L("repeat_demand.alarm", "repeat_demand", "And keep your hand away from that button under the counter. I know it's there.", {"flags": ["alarm"]}, prio=3, repeat=True, cd=3)
L("repeat_demand.paid", "repeat_demand", "You were sensible last time. Be sensible again.", {"flags": ["paid"]}, prio=3, repeat=True, cd=3)

# ---- how it ends (12) ----
L("flee.1", "flee", "He bolts for the door as the alarm screams.", repeat=True, cd=1)
L("flee.2", "flee", "The alarm howls. He swears and runs.", repeat=True, cd=1)
L("flee.3", "flee", "He jumps at the noise like a cat and is gone.", repeat=True, cd=2)
L("flee.4", "flee", "\"You'll regret that!\" He doesn't stay to explain how.", repeat=True, cd=2, do={"flag": "alarm"})
L("flee.back", "flee", "\"Again?!\" He's out the door before it finishes the first wail.", {"flags": ["alarm"]}, prio=1, repeat=True, cd=2)
L("grab.1", "grab", "He snatches something off a shelf on his way out!", repeat=True, cd=1)
L("grab.2", "grab", "He sweeps something off the shelf into his coat as he runs!", repeat=True, cd=1)
L("grab.3", "grab", "On his way past he grabs the nearest thing worth grabbing!", repeat=True, cd=2)
L("paid.1", "paid", "He stuffs {price} in his coat and is gone.", repeat=True, cd=1, do={"flag": "paid"})
L("paid.2", "paid", "He counts it with shaking hands. {price}. Then he's gone.", repeat=True, cd=1, do={"flag": "paid"})
L("paid.3", "paid", "\"Pleasure.\" {price}, gone into the dark.", repeat=True, cd=2, do={"flag": "paid"})
L("paid.4", "paid", "He takes {price} and backs out, never turning his back.", repeat=True, cd=2, do={"flag": "paid"})

b.save()
