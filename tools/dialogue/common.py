"""Authoring helper for Worth a Fortune's dialogue: each caller's lines live in tools/dialogue/<id>.py, written with Book.L(...), and
`python tools/dialogue/<id>.py` (or build_all.py) writes data/dialogue/<id>.json, which the game reads (scripts/dialogue/dialogue_manager.gd
documents the conditions and effects). Edit the .py, rebuild, then run tests/story.gd and tests/sim_week.gd."""
import json, os
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "data", "dialogue")
class Book:
    def __init__(self, npc):
        self.npc = npc; self.lines = []; self.tactics = {}; self.style = {}
    def L(self, id, cat, text, when=None, player=None, do=None, prio=0, repeat=False, cd=3, anim=None):
        e = {"id": id, "cat": cat, "text": text}
        if when: e["when"] = when
        if player: e["player"] = player
        if do: e["do"] = do
        if prio: e["priority"] = prio
        if repeat: e["repeat"] = True; e["cooldown"] = cd
        if anim: e["anim"] = anim
        self.lines.append(e)
    def save(self):
        ids = [e["id"] for e in self.lines]
        dup = {i for i in ids if ids.count(i) > 1}
        assert not dup, dup
        with open(os.path.join(OUT, self.npc + ".json"), "w", encoding="utf-8") as f:
            json.dump({"npc": self.npc, "style": self.style, "tactics": self.tactics, "lines": self.lines}, f, ensure_ascii=False, indent=1)
        cats = {}
        for e in self.lines: cats[e["cat"]] = cats.get(e["cat"], 0) + 1
        print(self.npc, len(self.lines), cats)
CATS = ["curios", "watches", "folk art", "instruments", "household", "toys"]
