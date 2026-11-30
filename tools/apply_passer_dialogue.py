"""The owner-approved lines for the five ordinary callers (polish brief, Phase 8 and 9), written into data/dialogue/<npc>.json.
The categories listed here are replaced by these lines, verbatim; every other category in the file is left as it was.
Run from the project folder: python tools/apply_passer_dialogue.py (running it again changes nothing)."""
import json, io

# after a deal / after none (NpcMemory's prev_tx), and after a bigger shop (no such thing in the game yet: waits for the event)
DEAL = ["bought", "sold"]
NO_DEAL = ["lowball", "walked", "declined"]

BOOK = {
 "hiker": {
  "greet": ["Morning. That's quite a climb getting up here.", "Hope you don't mind the snow on my boots.", "Saw your sign from the road. Thought I'd try my luck.", "You've got a nice little place here. Warmer than my tent, anyway."],
  "aside": ["I used to work in an office. Turns out I prefer getting lost in the woods.", "There's a beautiful view from the northern ridge. Terrible place to spend the night, though.", "Every town has a diner. Finding one that serves decent coffee is another matter."],
  "ask": ["I'd take {price} for the {item}.", "I was hoping to get {price} for this."],
  "counter": ["I was hoping for {price}. I've still got a fair way to travel.", "Meet me at {price}, and you've saved me carrying it another ten miles.", "That's a little low, friend. How about {price}?"],
  "final": ["{price}. Any lower and I'll carry it."],
  "fake": ["Well, that's disappointing. I was told otherwise."],
  "accept": ["Much obliged. That's supper taken care of.", "My back thanks you."],
  "leave": ["Fair enough. Plenty of road ahead of me."],
  "after": ["You treated me fairly last time. Thought I'd stop by again.", "Let's see if we can agree on a price today.", "Place is looking good. You've been busy."],
 },
 "peddler": {
  "greet": ["Ah! A fellow businessman. Just the person I wanted to see.", "I've brought something that deserves a better home than my traveling bag.", "You buy old things, I find old things. Seems like we're destined to get along.", "Business treating you well? No? Then we're already friends."],
  "aside": ["I've sold everything from sewing needles to church furniture. The furniture was easier.", "The secret to business is knowing when to stop talking. Never quite mastered that myself.", "A fellow offered me a goat in exchange for a clock last week. Nearly took it."],
  "ask": ["For the {item}, I'd say {price}.", "Have a good look. I think {price} is quite reasonable."],
  "counter": ["For you, {price}. I'd ask considerably more elsewhere.", "You're a difficult customer. I respect that. Let's say {price}.", "At {price}, there's still a handsome profit in it for you."],
  "final": ["{price}. Any lower and I might as well keep it."],
  "fake": ["Well, that's embarrassing. For both of us, I suppose.", "That's not what the last fellow told me."],
  "accept": ["Wonderful! May we both make a little money."],
  "leave": ["A shame. I thought we were getting somewhere."],
  "after": ["Ah, my favorite mountain businessman. Shall we make another deal?", "Perhaps we'll have better luck with each other this time.", "Well, look at this! Business must be treating you kindly."],
 },
 "craftswoman": {
  "greet": ["Morning. I've got something you might appreciate.", "Clearing a little space in my workshop. Interested?", "Thought I'd bring this to someone who knows what they're looking at.", "Good to see another business opening around here."],
  "aside": ["People throw away perfectly good furniture because a single joint comes loose.", "My father taught me woodworking. Took me years to stop hitting my thumb.", "Good tools aren't cheap. Cheap tools usually end up costing more.", "I spent yesterday repairing a chair somebody had already repaired badly."],
  "ask": ["I think {price} is fair for the {item}.", "I'd like {price} for it."],
  "counter": ["I'd be comfortable with {price}.", ["I understand it needs work. Would {price} be reasonable?", {"found": ["damage"]}], "I know the difference between old and worn out. Let's settle on {price}."],
  "final": ["{price}. That's as far as I can go."],
  "fake": ["Interesting. I suppose appearances can fool anyone."],
  "accept": ["Good. I'd rather it went somewhere useful."],
  "leave": ["No hard feelings. I'll find something else to do with it."],
  "after": ["We did good business last time. I've brought something else.", "Different piece today. Perhaps we'll find a price that suits us both.", "That's a fine bit of work you've done here."],
 },
 "oldwoman": {
  "greet": ["Good morning, dear. I hope I'm not interrupting.", "It's lovely to see this shop open again.", "I've been sorting through some old belongings.", "My goodness, it's cold outside. Thank you for letting me in."],
  "aside": ["There used to be dances at the lodge every Saturday. I haven't danced in years.", "My husband kept everything. Even the things he couldn't remember buying.", "When you've lived as long as I have, most of your belongings become antiques.", "The mountains haven't changed much. Everything else seems to."],
  "ask": ["Would {price} be right for the {item}?", "I was hoping it might be worth {price}."],
  "counter": ["Would {price} be too much to ask?", "I hadn't expected quite so little. Perhaps {price}?", "Let's say {price}, dear. That seems fair."],
  "final": ["I couldn't go below {price}, dear."],
  "fake": ["Oh, goodness. I'd always thought otherwise."],
  "accept": ["Thank you. I hope someone enjoys it."],
  "leave": ["That's quite all right. It can spend another winter with me."],
  "after": ["Hello again, dear. I thought I'd pay you another visit.", "I hope you don't mind me coming back.", "How lovely. It's beginning to feel like the old shop again."],
 },
 "youngman": {
  "greet": ["Morning. You pay cash for old things?", "I've got something here. Don't know if it's worth much.", "Someone at the diner said you might buy this.", "Hope you've got better luck with business than I've had with work."],
  "aside": ["Been looking for work since the weather turned.", "My truck starts whenever it feels like it. Usually when I've got nowhere to go.", "I'd like to get out of town someday. Just haven't figured out where I'd go.", "My uncle always said there was money in old junk. Suppose we'll find out."],
  "ask": ["I was hoping for {price} for the {item}.", "Think you could give me {price} for it?"],
  "counter": ["Could you manage {price}? I'd really appreciate it.", "Come on, there's got to be a little more in it than that.", "All right. How about {price}?"],
  "final": ["{price}. That's the best I can do."],
  "fake": ["You're kidding. I thought it was worth something.", "Well, there goes that idea."],
  "accept": ["Thanks. You've helped me out more than you know."],
  "leave": ["All right. Guess I'll try somewhere else."],
  "after": ["Hey. Thought I'd try you first this time.", "Figured I'd give it another shot.", "Wow. You've done all this since I was here?"],
 },
}

for npc, book in BOOK.items():
    path = "data/dialogue/%s.json" % npc
    d = json.load(io.open(path, encoding="utf-8"))
    new = []
    for cat, said in book.items():
        if cat == "after":
            for n, (text, when) in enumerate(zip(said, [{"prev": DEAL}, {"prev": NO_DEAL}, {"happened": ["shop_expanded"], "min": {"visits": 2}}]), 1):
                new.append({"id": "return.%d" % n, "cat": "greet", "text": text, "when": when, "priority": 3 if n == 3 else 2, "repeat": True, "cooldown": 6})
            continue
        for n, entry in enumerate(said, 1):
            text, when = (entry[0], entry[1]) if isinstance(entry, list) else (entry, None)
            line = {"id": "%s.o%d" % (cat, n), "cat": cat, "text": text, "repeat": True, "cooldown": 1 if len(said) < 3 else 2}
            if when:
                line["when"] = when
            new.append(line)
    # "Unsuccessful sale" is said whether they walk out or you turn the piece down
    for n, text in enumerate(book["leave"], 1):
        new.append({"id": "decline.o%d" % n, "cat": "decline", "text": text, "repeat": True, "cooldown": 1})
    replaced = set(book) - {"after"} | {"decline"}
    kept = [x for x in d["lines"] if x["cat"] not in replaced]
    d["lines"] = new + kept
    io.open(path, "w", encoding="utf-8", newline="\n").write(json.dumps(d, indent=1, ensure_ascii=False) + "\n")
    print(npc, len(new), "approved,", len(kept), "kept")
