"""Rebuilds every caller's data/dialogue/<id>.json from tools/dialogue/<id>.py."""
import os, runpy
HERE = os.path.dirname(os.path.abspath(__file__))
for npc in ["trapper", "collector", "widow", "kid", "drifter", "collector_b", "decorator", "robber"]:
    runpy.run_path(os.path.join(HERE, npc + ".py"), run_name="__main__")
