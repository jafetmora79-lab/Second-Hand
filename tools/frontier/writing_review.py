"""docs/FRONTIER_WRITING_REVIEW.md from the game's own data, with what is physically on each model noted by inspection.

godot --headless --path <patched copy> -s tools/frontier/dump_writing.gd      # writes tools/shots/frontier_dump.json
python tools/frontier/writing_review.py <patched copy>/tools/shots/frontier_dump.json
"""
import json, os, sys
ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..")
D = json.load(open(os.path.abspath(sys.argv[1] if len(sys.argv) > 1 else os.path.join(ROOT, "tools", "shots", "frontier_dump.json")), encoding="utf-8"))
os.chdir(ROOT)

# what the player can see at each clue (an observation of the asset, not new copy)
SEE = {
 "buckle_silver_eagle": {"maker": "Dark lettering painted with a cut-in bevel on the back plate: HALE & CROW / STERLING / ELKO NEV. 1912.", "stones": "Left of two faceted turquoise-textured stones, dark veins, in a raised octagonal bezel (modelled)."},
 "buckle_brass_longhorn": {"maker": "Back plate lettering: BITTERROOT / BRASS WORKS / MILES CITY · 1898.", "relief": "Longhorn skull painted as raised work (cast shadow, lit edge) on a darker field. The plate is geometrically flat."},
 "buckle_rodeo_champion": {"maker": "Back plate lettering: SADDLE BRONC / 1ST PRIZE / TIMBER FORK 1938 / W. DUNNE, SMITH.", "lettering": "Brass-coloured RODEO and CHAMPION curved on a silver-coloured face, painted rope border."},
 "buckle_copper_horseshoe": {"maker": "Back plate lettering: J. ORTEGA / HAND WROUGHT / 1924.", "verdigris": "Green patches painted round the outer face."},
 "buckle_tourist_replica": {"maker": "Back plate, raised-style lettering set crooked: FRONTEIR / SOUVENIR CO. / GENUINE WESTREN, with a straight parting line.", "tell": "Hard-edged grey patches in the gilt; the mountain scene is flat paint with an offset ghost."},
 "revolver_frontier_standard": {"maker": "Barrel lettering: WHITMORE ARMS HARTFORD.", "serial": "4127 on the frame."},
 "revolver_silver_presentation": {"maker": "Barrel lettering: WHITMORE ARMS CO.", "engraving": "Dark scroll and flourish artwork on the frame under and behind the cylinder."},
 "revolver_ranchers_companion": {"maker": "Barrel lettering: WHITMORE ARMS CO.", "brand": "R–C over a bar on the grip, five short cuts above."},
 "revolver_collectors_edition": {"maker": "Gold-coloured barrel lettering: WHITMORE  1 OF 100.", "serial": "Gold-coloured 0042 on the frame."},
 "revolver_western_replica": {"maker": "White barrel lettering: WHITMOOR ARMS CO.", "tell": "Straight, evenly spaced diagonal lines across the orange-brown grip.", "serial": "0000 on the frame."},
 "canteen_military_surplus": {"maker": "Lettering on the back panel: TARBELL MFG. CO. / 1918.", "stencil": "U.S. / 1917 PATTERN on an olive panel with a painted weave."},
 "canteen_ranchers": {"maker": "Back panel lettering: OAKES SADDLERY / SHERIDAN WYO.", "brand": "An R in a ring with a curved bar under it, dark on brown leather."},
 "canteen_mountain_expedition": {"maker": "Back panel lettering: SUMMIT OUTFITTERS / 1928.", "patch": "Painted green oval with a gold-coloured edge, mountains and pines."},
 "canteen_copper_traveler": {"maker": "Back lettering: J. ORTEGA / HAND WROUGHT / 1922.", "initials": "E.M.W. inside a double ring with a star and flourishes."},
 "canteen_tourist_reproduction": {"maker": "Back lettering set crooked: FRONTIER DAYS / GENUINE LEATHUR.", "tell": "Identical round dark spots in a regular grid; stitches are painted dashes."},
 "flask_longhorn_leather": {"maker": "Lettering on the underside: OAKES SADDLERY / SHERIDAN WYO.", "tooling": "Longhorn skull, flourishes and star modelled in relief on the front (the original Meshy geometry)."},
 "flask_silver_gentleman": {"maker": "Underside lettering: HALE & CROW / STERLING.", "initials": "J.W.C. in a double ring with scrollwork."},
 "flask_mountain_hunter": {"maker": "Underside lettering: SUMMIT OUTFITTERS / 1931.", "tooling": "Mountains, pines and a star painted as raised work. The leather is geometrically smooth."},
 "flask_copper_traveler": {"maker": "Underside lettering: J. ORTEGA / 1924.", "border": "A star inside a dashed rounded frame, flourishes above and below."},
 "flask_tourist_replica": {"maker": "Underside lettering set crooked: GENUNE LEATHER / JAPAN.", "tell": "A flat pale skull with an offset red ghost; painted dashes for stitching; a line down each side."},
 "badge_county_sheriff": {"maker": "Back: PARRISH STAMP CO. above the pin, DENVER below.", "lettering": "LARKIN COUNTY (arc), SHERIFF (raised style), MONTANA, two stars."},
 "badge_deputy_sheriff": {"maker": "Back: PARRISH STAMP CO. / DENVER.", "lettering": "LARKIN CO. / DEPUTY / SHERIFF on a brass colour."},
 "badge_frontier_marshal": {"maker": "Back: J. DUBOIS, SMITH / HELENA 1884.", "territory": "OF MONTANA below MARSHAL, TERRITORY above, inside a ring."},
 "badge_commemorative": {"maker": "Back: PARRISH STAMP CO. / DENVER 1926.", "jubilee": "PEACE OFFICERS / JUBILEE / 1876–1926."},
 "badge_souvenir_replica": {"maker": "Bare grey back: MADE IN / OCCUPIED JAPAN.", "tell": "STATE OF MONTANA / SHERIFF / EST. 1875, misregistered, flaking gilt."},
}
SHARED = {"dent": "A small painted hollow on the surface (a texture laid on the model, not a change of shape).",
 "stud_fault": "The hook stud on the back is tilted over.", "stone_fault": "The right-hand bezel is empty, with a dark seat.",
 "cap_fault": "The cap sits tilted and squashed, in a duller tone.", "strap_fault": "The strap is torn right through low in its left loop; the two frayed ends hang apart.",
 "stitch_fault": "A dark gap with loose thread ends in the top seam, front.", "pin_fault": "The pin bar is swung out of its catch.",
 "bent_fault": "The top point is lifted out of the plane (clear from the side, slight from straight above)."}
CLAIMS = {
 "buckle_silver_eagle": ["Fictional silversmith in a real town (Elko, Nevada).", "\"Sterling\" and \"real turquoise\" are asserted by the text only."],
 "buckle_brass_longhorn": ["Fictional works in Miles City, Montana, 1898."],
 "buckle_rodeo_champion": ["Fictional rodeo (Timber Fork) and smith."],
 "buckle_copper_horseshoe": ["Fictional smith J. Ortega (also on the copper canteen, 1922, and copper flask, 1924)."],
 "buckle_tourist_replica": [], "revolver_frontier_standard": ["Fictional gunmaker set in Hartford, 1884. \"Works long since seized\" is not visible."],
 "revolver_silver_presentation": ["Fictional gunmaker, 1892."], "revolver_ranchers_companion": ["Fictional gunmaker, 1878."],
 "revolver_collectors_edition": ["\"One of a numbered hundred\" with number 0042; ivory-coloured grip (check whether the text should say ivory)."],
 "revolver_western_replica": ["\"No gunmaker sold a number nought\" is a sweeping claim."],
 "canteen_military_surplus": ["\"1917 Pattern\" U.S. canteen with a 1918 maker: verify the pattern designation.", "Fictional maker."],
 "canteen_ranchers": ["Fictional saddlery in Sheridan, Wyoming (also on the longhorn flask, 1919)."],
 "canteen_mountain_expedition": ["Fictional outfitter (also on the hunter's flask, 1931)."], "canteen_copper_traveler": ["Initials E.M.W. belong to nobody in the game."],
 "canteen_tourist_reproduction": [],
 "flask_longhorn_leather": ["1919: Prohibition began in 1920; check any wording about use."], "flask_silver_gentleman": ["Sterling, 1908: asserted by text only."],
 "flask_mountain_hunter": ["Dated 1931, during Prohibition."], "flask_copper_traveler": ["Dated 1924, during Prohibition."], "flask_tourist_replica": ["Marked Japan, made 1954."],
 "badge_county_sheriff": ["Larkin County is fictional.", "Fictional stamp company in Denver."], "badge_deputy_sheriff": ["\"The county saved its silver for the sheriff\" is invented history."],
 "badge_frontier_marshal": ["Montana was a territory until 1889 (statehood November 1889): consistent with 1884. Fictional smith."],
 "badge_commemorative": ["The Peace Officers Jubilee 1876-1926 is fictional."],
 "badge_souvenir_replica": ["\"Made in Occupied Japan\" was a real marking of 1947-1952; the item is dated 1949. Statehood 1889 contradicts \"Est. 1875\" as intended."],
}
MISMATCH = {
 "buckle_brass_longhorn": ["Text speaks of relief and die ridges; the relief is painted on a flat plate."],
 "buckle_silver_eagle": ["The description does not mention the star and scrollwork also shown."],
 "revolver_silver_presentation": ["Text says scrolls are \"cut\"; they are painted."],
 "canteen_military_surplus": ["\"Real woven canvas\" is a painted weave."],
 "canteen_mountain_expedition": ["\"Thick gold thread\" is a flat painted edge."],
 "canteen_ranchers": ["\"Rocking R\" appears as an R in a ring over a curved bar."],
 "flask_mountain_hunter": ["\"Raised from the dark leather\" is painted; there is no wildlife although the design brief asked for it."],
 "badge_frontier_marshal": ["Text quotes \"Territory of Montana\"; the badge reads TERRITORY above MARSHAL and OF MONTANA below."],
 "badge_county_sheriff": [], "badge_deputy_sheriff": [],
}
COMMON_MISMATCH = ["Maker texts say struck, stamped, tooled or engraved: all lettering is painted (with a bevel), none is cut into the geometry."]

side = {"top": "top face", "bottom": "underside / back (Godot -Y)", "front": "front (Godot +Z)", "back": "rear (Godot -Z)", "left": "left side", "right": "right side"}
out = ["# Frontier collection: writing review", "",
 "An inventory of the existing placeholder content for the owner to replace. Generated from the game's data; observations were",
 "noted from the models. Nothing here is new writing for the game.", "",
 "**In game, a piece is called by its family name** (\"Belt buckle\", \"Old revolver\" ...). The variant names below appear only in the",
 "developer panel; decide whether the shop should show them.", "",
 "**To change any of it, edit `data/frontier/writing.json`**: names, descriptions, clue texts, \"noticed\" phrases, mended-clue",
 "texts, repair task names and the appraisal's restoration wording. Expert Insight, dialogue and messages (yours, verbatim) are",
 "in the other files of `data/frontier/`. This document is generated; regenerate it after editing (`tools/frontier/writing_review.py`).", "",
 "Applying to every variant:", ""] + ["- " + m for m in COMMON_MISMATCH] + ["- Dent clues are a painted hollow, not a change of shape.",
 "- Descriptions are not shown anywhere in the game yet.", ""]
for fam, fname in D["kinds"].items():
    out += ["## " + fname, ""]
    for it in [i for i in D["items"] if i["kind"] == fam]:
        i = it["id"]
        out += ["### `%s`" % i, "",
         "| Field | Current |", "|---|---|",
         "| Name in the data / in game | %s / %s |" % (it["name"], fname),
         "| Description | %s |" % it["desc"],
         "| Claimed period, maker | %d, %s |" % (it["year"], it["maker"]),
         "| Actual authenticity | %s |" % ("genuine" if it["authentic"] else "**reproduction**"),
         "| Rarity, base value | %s, $%d |" % (it["rarity"], it["base"]), "",
         "| Clue | Where on the model (model units) | Current text | What can be seen | Expert Insight line |", "|---|---|---|---|---|"]
        for c in it["clues"]:
            see = SEE[i].get(c["id"], SHARED.get(c["id"], ""))
            kind = " (reproduction tell)" if c["fake"] else (" (damage)" if c["damage"] else "")
            text = c["text"] + (" After repair: " + c["after"] if c["after"] else "")
            out.append("| `%s`%s | %s, (%.3f, %.3f) | %s | %s | %s |" % (c["id"], kind, side[c["from"]], c["spot"][0], c["spot"][1], text.replace("\n", " "), see, c["insight"] or "(game's general line)"))
        out += ["", "Restoration tasks (those with a fault or mark appear only on pieces that have it): " + "; ".join(
            "%s [%s%s]" % (s["text"], s["tool"] or "cloth and brush", ", " + s["kit"] + " kit" if s["kit"] else "") for s in it["steps"]) + ".", ""]
        claims = CLAIMS.get(i, [])
        out.append("Claims to verify: " + (" ".join(claims) if claims else "none noted."))
        mm = list(MISMATCH.get(i, []))
        out += ["", "Text and picture mismatches: " + (" ".join(mm) if mm else "none beyond the general ones above."), ""]
doc = json.load(open("data/frontier/expert_insight.json", encoding="utf-8"))
out += ["## Expert Insight lines switched off", "", "| Line | Why |", "|---|---|"]
out += ["| %s | %s |" % (l["text"], l["why_off"]) for l in doc["lines"] if not l["enabled"]]
out += ["", "## Developer-written wording elsewhere", "",
 "- \"I noticed ...\" phrases used when arguing a price (`noticed` on each clue).",
 "- Repair card task names (the Restoration tasks above).",
 "- Appraisal: \"restored: cleaned and finished\" and the mended-part phrases.",
 "- Family names in game: " + ", ".join(D["kinds"].values()) + ".",
 "- Developer panel labels beyond the ones you listed (it is not seen by players).", ""]
open("docs/FRONTIER_WRITING_REVIEW.md", "w", encoding="utf-8", newline="\n").write("\n".join(out))
print("items", len(D["items"]))
