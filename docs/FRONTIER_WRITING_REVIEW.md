# Frontier collection: writing review

An inventory of the existing placeholder content for the owner to replace. Generated from the game's data; observations were
noted from the models. Nothing here is new writing for the game.

**In game, a piece is called by its family name** ("Belt buckle", "Old revolver" ...). The variant names below appear only in the
developer panel; decide whether the shop should show them.

Where the text lives: names, descriptions, clue texts, "noticed" phrases and mended-clue texts in
`scripts/frontier/frontier_items.gd`; repair task names and the appraisal's restoration wording in
`scripts/frontier/frontier_bench.gd`; Expert Insight, dialogue and messages (yours, verbatim) in `data/frontier/`.

Applying to every variant:

- Maker texts say struck, stamped, tooled or engraved: all lettering is painted (with a bevel), none is cut into the geometry.
- Dent clues are a painted hollow, not a change of shape.
- Descriptions are not shown anywhere in the game yet.

## Belt buckle

### `buckle_silver_eagle`

| Field | Current |
|---|---|
| Name in the data / in game | Silver eagle buckle / Belt buckle |
| Description | A beaded silver buckle with a spread eagle between two turquoise stones, made by a Nevada silversmith. |
| Claimed period, maker | 1912, Hale & Crow, Elko |
| Actual authenticity | genuine |
| Rarity, base value | rare, $105 |

| Clue | Where on the model (model units) | Current text | What can be seen | Expert Insight line |
|---|---|---|---|---|
| `maker` | underside / back (Godot -Y), (0.000, 0.000) | Struck on the back: "Hale & Crow, Sterling, Elko Nev. 1912". | Dark lettering painted with a cut-in bevel on the back plate: HALE & CROW / STERLING / ELKO NEV. 1912. | The back of a buckle can tell you just as much as the front. |
| `stones` | top face, (-0.293, 0.000) | Real turquoise, veined all through, each stone in its own raised silver setting. | Left of two faceted turquoise-textured stones, dark veins, in a raised octagonal bezel (modelled). | That setting deserves a closer look. Notice how the stone meets the metal. |
| `dent` (damage) | top face, (0.000, 0.310) | A dent in the rim from a hard knock. | A small painted hollow on the surface (a texture laid on the model, not a change of shape). | A little wear is expected. What interests me is where it appears. |
| `stud_fault` (damage) | underside / back (Godot -Y), (-0.265, 0.000) | The hook stud is bent right over: the belt would slip off it. After repair: A new hook stud, seated square. | The hook stud on the back is tilted over. | (game's general line) |
| `stone_fault` (damage) | top face, (0.293, 0.000) | An empty setting: one of the two stones is gone. After repair: A matching turquoise, newly set: not the old stone. | The right-hand bezel is empty, with a dark seat. | That setting deserves a closer look. Notice how the stone meets the metal. |

Restoration tasks (those with a fault or mark appear only on pieces that have it): Brush and wipe it clean [cloth and brush]; Clean out the engraving [soft_brush]; Back out the bent hook stud [screwdriver]; Fit a new hook stud [screwdriver]; Polish the metal to a finish [cloth, advanced kit]; Set a matching turquoise [tweezers, precision kit].

Claims to verify: Fictional silversmith in a real town (Elko, Nevada). "Sterling" and "real turquoise" are asserted by the text only.

Text and picture mismatches: The description does not mention the star and scrollwork also shown.

### `buckle_brass_longhorn`

| Field | Current |
|---|---|
| Name in the data / in game | Brass longhorn buckle / Belt buckle |
| Description | A heavy brass buckle with a longhorn skull standing proud of a darkened field. |
| Claimed period, maker | 1898, Bitterroot Brass Works, Miles City |
| Actual authenticity | genuine |
| Rarity, base value | common, $70 |

| Clue | Where on the model (model units) | Current text | What can be seen | Expert Insight line |
|---|---|---|---|---|
| `maker` | underside / back (Godot -Y), (0.000, 0.000) | Struck on the back: "Bitterroot Brass Works, Miles City, 1898". | Back plate lettering: BITTERROOT / BRASS WORKS / MILES CITY · 1898. | The back of a buckle can tell you just as much as the front. |
| `relief` | top face, (0.000, -0.060) | The skull is crisp, every horn ridge distinct: a sharp die, struck hard. | Longhorn skull painted as raised work (cast shadow, lit edge) on a darker field. The plate is geometrically flat. | The decoration is quite elaborate. I'd like to see how it was applied. |
| `dent` (damage) | top face, (0.000, 0.310) | A dent in the rim. | A small painted hollow on the surface (a texture laid on the model, not a change of shape). | A little wear is expected. What interests me is where it appears. |
| `stud_fault` (damage) | underside / back (Godot -Y), (-0.265, 0.000) | The hook stud is bent right over: the belt would slip off it. After repair: A new hook stud, seated square. | The hook stud on the back is tilted over. | (game's general line) |

Restoration tasks (those with a fault or mark appear only on pieces that have it): Brush and wipe it clean [cloth and brush]; Clean out the engraving [soft_brush]; Back out the bent hook stud [screwdriver]; Fit a new hook stud [screwdriver]; Polish the metal to a finish [cloth, advanced kit].

Claims to verify: Fictional works in Miles City, Montana, 1898.

Text and picture mismatches: Text speaks of relief and die ridges; the relief is painted on a flat plate.

### `buckle_rodeo_champion`

| Field | Current |
|---|---|
| Name in the data / in game | Rodeo champion buckle / Belt buckle |
| Description | A prize buckle from the Timber Fork rodeo, silver with brass lettering and a rope border. |
| Claimed period, maker | 1938, W. Dunne, silversmith |
| Actual authenticity | genuine |
| Rarity, base value | rare, $120 |

| Clue | Where on the model (model units) | Current text | What can be seen | Expert Insight line |
|---|---|---|---|---|
| `maker` | underside / back (Godot -Y), (0.000, 0.000) | Engraved on the back: "Saddle Bronc, 1st Prize, Timber Fork 1938, W. Dunne, Smith". | Back plate lettering: SADDLE BRONC / 1ST PRIZE / TIMBER FORK 1938 / W. DUNNE, SMITH. | The back of a buckle can tell you just as much as the front. |
| `lettering` | top face, (0.000, -0.170) | The brass lettering is laid on over the silver, evenly spaced round the curve: a silversmith's work. | Brass-coloured RODEO and CHAMPION curved on a silver-coloured face, painted rope border. | The decoration is quite elaborate. I'd like to see how it was applied. |
| `dent` (damage) | top face, (0.000, 0.310) | A dent in the rope border. | A small painted hollow on the surface (a texture laid on the model, not a change of shape). | A little wear is expected. What interests me is where it appears. |
| `stud_fault` (damage) | underside / back (Godot -Y), (-0.265, 0.000) | The hook stud is bent right over: the belt would slip off it. After repair: A new hook stud, seated square. | The hook stud on the back is tilted over. | (game's general line) |

Restoration tasks (those with a fault or mark appear only on pieces that have it): Brush and wipe it clean [cloth and brush]; Clean out the engraving [soft_brush]; Back out the bent hook stud [screwdriver]; Fit a new hook stud [screwdriver]; Polish the metal to a finish [cloth, advanced kit].

Claims to verify: Fictional rodeo (Timber Fork) and smith.

Text and picture mismatches: none beyond the general ones above.

### `buckle_copper_horseshoe`

| Field | Current |
|---|---|
| Name in the data / in game | Copper horseshoe buckle / Belt buckle |
| Description | A hand-wrought copper buckle with a horseshoe, ends up to hold the luck in. |
| Claimed period, maker | 1924, J. Ortega |
| Actual authenticity | genuine |
| Rarity, base value | uncommon, $75 |

| Clue | Where on the model (model units) | Current text | What can be seen | Expert Insight line |
|---|---|---|---|---|
| `maker` | underside / back (Godot -Y), (0.000, 0.000) | Struck on the back: "J. Ortega, Hand Wrought, 1924". | Back plate lettering: J. ORTEGA / HAND WROUGHT / 1924. | The back of a buckle can tell you just as much as the front. |
| `verdigris` | top face, (-0.240, 0.100) | Green has gathered in the low places round the edge, where a cloth never reaches: honest age. | Green patches painted round the outer face. | The raised edges have worn differently from the recessed areas. That's worth a closer look. |
| `dent` (damage) | top face, (0.000, 0.310) | A dent in the rim. | A small painted hollow on the surface (a texture laid on the model, not a change of shape). | A little wear is expected. What interests me is where it appears. |
| `stud_fault` (damage) | underside / back (Godot -Y), (-0.265, 0.000) | The hook stud is bent right over: the belt would slip off it. After repair: A new hook stud, seated square. | The hook stud on the back is tilted over. | (game's general line) |

Restoration tasks (those with a fault or mark appear only on pieces that have it): Brush and wipe it clean [cloth and brush]; Clean out the engraving [soft_brush]; Back out the bent hook stud [screwdriver]; Fit a new hook stud [screwdriver]; Polish the metal to a finish [cloth, advanced kit].

Claims to verify: Fictional smith J. Ortega (also on the copper canteen, 1922, and copper flask, 1924).

Text and picture mismatches: none beyond the general ones above.

### `buckle_tourist_replica`

| Field | Current |
|---|---|
| Name in the data / in game | Western buckle / Belt buckle |
| Description | A gilt buckle with a printed mountain scene, sold at roadside stands. |
| Claimed period, maker | 1955, Souvenir maker, unnamed |
| Actual authenticity | **reproduction** |
| Rarity, base value | common, $85 |

| Clue | Where on the model (model units) | Current text | What can be seen | Expert Insight line |
|---|---|---|---|---|
| `maker` (reproduction tell) | underside / back (Godot -Y), (0.000, 0.000) | Moulded on the back: "Fronteir Souvenir Co., Genuine Westren". Two words spelled wrong. | Back plate, raised-style lettering set crooked: FRONTEIR / SOUVENIR CO. / GENUINE WESTREN, with a straight parting line. | The back of a buckle can tell you just as much as the front. |
| `tell` (reproduction tell) | top face, (-0.260, 0.120) | The gold is paint: it flakes in hard-edged patches to grey pot metal, and the picture is printed flat. | Hard-edged grey patches in the gilt; the mountain scene is flat paint with an offset ghost. | The raised edges have worn differently from the recessed areas. That's worth a closer look. |
| `stud_fault` (damage) | underside / back (Godot -Y), (-0.265, 0.000) | The hook stud is bent right over: the belt would slip off it. After repair: A new hook stud, seated square. | The hook stud on the back is tilted over. | (game's general line) |

Restoration tasks (those with a fault or mark appear only on pieces that have it): Brush and wipe it clean [cloth and brush]; Clean out the engraving [soft_brush]; Back out the bent hook stud [screwdriver]; Fit a new hook stud [screwdriver]; Polish the metal to a finish [cloth, advanced kit].

Claims to verify: none noted.

Text and picture mismatches: none beyond the general ones above.

## Canteen

### `canteen_military_surplus`

| Field | Current |
|---|---|
| Name in the data / in game | Army canteen / Canteen |
| Description | An olive canvas cover over a dull metal body, surplus from the Great War. |
| Claimed period, maker | 1918, Tarbell Mfg. Co. |
| Actual authenticity | genuine |
| Rarity, base value | common, $55 |

| Clue | Where on the model (model units) | Current text | What can be seen | Expert Insight line |
|---|---|---|---|---|
| `maker` | rear (Godot -Z), (0.030, -0.110) | Stamped on the back of the cover: "Tarbell Mfg. Co., 1918". | Lettering on the back panel: TARBELL MFG. CO. / 1918. | (game's general line) |
| `stencil` | front (Godot +Z), (0.030, -0.095) | "U.S., 1917 Pattern" stencilled into a real woven canvas. | U.S. / 1917 PATTERN on an olive panel with a painted weave. | (game's general line) |
| `dent` (damage) | front (Godot +Z), (0.030, -0.430) | A dent low in the metal body: it has been dropped. | A small painted hollow on the surface (a texture laid on the model, not a change of shape). | Most wear follows the places people touch. Does this pattern make sense? |
| `cap_fault` (damage) | top face, (0.000, 0.000) | The cap is crushed and sits crooked: it would never seal. After repair: A replacement cap that seats squarely. | The cap sits tilted and squashed, in a duller tone. | (game's general line) |
| `strap_fault` (damage) | left side, (0.090, -0.200) | The carrying strap is torn through. After repair: A new leather strap, laced in: honest, if not original. | The strap is worn to a thread low in its left loop, ends frayed. | (game's general line) |

Restoration tasks (those with a fault or mark appear only on pieces that have it): Brush and wipe it clean [cloth and brush]; Clean the covering and straps [soft_brush]; Clean the decoration [soft_brush]; Take off the damaged cap [screwdriver]; Fit a replacement cap [screwdriver]; Take the stains off the metal [cloth and brush, advanced kit]; Draw out the torn strap [tweezers, advanced kit]; Lace in a new strap [tweezers, advanced kit].

Claims to verify: "1917 Pattern" U.S. canteen with a 1918 maker: verify the pattern designation. Fictional maker.

Text and picture mismatches: "Real woven canvas" is a painted weave. The strap fault text says "torn through"; the model shows it hanging by a thread.

### `canteen_ranchers`

| Field | Current |
|---|---|
| Name in the data / in game | Rancher's canteen / Canteen |
| Description | Brown saddle leather with a cattle brand burned into the face. |
| Claimed period, maker | 1910, Oakes Saddlery, Sheridan |
| Actual authenticity | genuine |
| Rarity, base value | common, $65 |

| Clue | Where on the model (model units) | Current text | What can be seen | Expert Insight line |
|---|---|---|---|---|
| `maker` | rear (Godot -Z), (0.030, -0.110) | Tooled into the back: "Oakes Saddlery, Sheridan Wyo.". | Back panel lettering: OAKES SADDLERY / SHERIDAN WYO. | (game's general line) |
| `brand` | front (Godot +Z), (0.030, -0.200) | A Rocking R brand, burned deep into the leather with a hot iron. | An R in a ring with a curved bar under it, dark on brown leather. | (game's general line) |
| `dent` (damage) | front (Godot +Z), (0.030, -0.430) | A dent low in the metal body. | A small painted hollow on the surface (a texture laid on the model, not a change of shape). | Most wear follows the places people touch. Does this pattern make sense? |
| `cap_fault` (damage) | top face, (0.000, 0.000) | The cap is crushed and sits crooked: it would never seal. After repair: A replacement cap that seats squarely. | The cap sits tilted and squashed, in a duller tone. | (game's general line) |
| `strap_fault` (damage) | left side, (0.090, -0.200) | The carrying strap is torn through. After repair: A new leather strap, laced in: honest, if not original. | The strap is worn to a thread low in its left loop, ends frayed. | (game's general line) |

Restoration tasks (those with a fault or mark appear only on pieces that have it): Brush and wipe it clean [cloth and brush]; Clean the covering and straps [soft_brush]; Clean the decoration [soft_brush]; Take off the damaged cap [screwdriver]; Fit a replacement cap [screwdriver]; Take the stains off the metal [cloth and brush, advanced kit]; Draw out the torn strap [tweezers, advanced kit]; Lace in a new strap [tweezers, advanced kit].

Claims to verify: Fictional saddlery in Sheridan, Wyoming (also on the longhorn flask, 1919).

Text and picture mismatches: "Rocking R" appears as an R in a ring over a curved bar. The strap fault text says "torn through"; the model shows it hanging by a thread.

### `canteen_mountain_expedition`

| Field | Current |
|---|---|
| Name in the data / in game | Expedition canteen / Canteen |
| Description | A tan cloth cover with a stitched mountain patch. |
| Claimed period, maker | 1928, Summit Outfitters |
| Actual authenticity | genuine |
| Rarity, base value | uncommon, $75 |

| Clue | Where on the model (model units) | Current text | What can be seen | Expert Insight line |
|---|---|---|---|---|
| `maker` | rear (Godot -Z), (0.030, -0.110) | On the back: "Summit Outfitters, 1928". | Back panel lettering: SUMMIT OUTFITTERS / 1928. | (game's general line) |
| `patch` | front (Godot +Z), (0.030, -0.055) | The mountain patch is edged in thick gold thread, the peaks picked out cleanly. | Painted green oval with a gold-coloured edge, mountains and pines. | (game's general line) |
| `dent` (damage) | front (Godot +Z), (0.030, -0.430) | A dent low in the metal body. | A small painted hollow on the surface (a texture laid on the model, not a change of shape). | Most wear follows the places people touch. Does this pattern make sense? |
| `cap_fault` (damage) | top face, (0.000, 0.000) | The cap is crushed and sits crooked: it would never seal. After repair: A replacement cap that seats squarely. | The cap sits tilted and squashed, in a duller tone. | (game's general line) |
| `strap_fault` (damage) | left side, (0.090, -0.200) | The carrying strap is torn through. After repair: A new leather strap, laced in: honest, if not original. | The strap is worn to a thread low in its left loop, ends frayed. | (game's general line) |

Restoration tasks (those with a fault or mark appear only on pieces that have it): Brush and wipe it clean [cloth and brush]; Clean the covering and straps [soft_brush]; Clean the decoration [soft_brush]; Take off the damaged cap [screwdriver]; Fit a replacement cap [screwdriver]; Take the stains off the metal [cloth and brush, advanced kit]; Draw out the torn strap [tweezers, advanced kit]; Lace in a new strap [tweezers, advanced kit].

Claims to verify: Fictional outfitter (also on the hunter's flask, 1931).

Text and picture mismatches: "Thick gold thread" is a flat painted edge. The strap fault text says "torn through"; the model shows it hanging by a thread.

### `canteen_copper_traveler`

| Field | Current |
|---|---|
| Name in the data / in game | Copper canteen / Canteen |
| Description | A copper body engraved with its owner's initials, carried on dark leather straps. |
| Claimed period, maker | 1922, J. Ortega |
| Actual authenticity | genuine |
| Rarity, base value | rare, $90 |

| Clue | Where on the model (model units) | Current text | What can be seen | Expert Insight line |
|---|---|---|---|---|
| `maker` | rear (Godot -Z), (0.030, -0.110) | Struck into the copper: "J. Ortega, Hand Wrought, 1922". | Back lettering: J. ORTEGA / HAND WROUGHT / 1922. | (game's general line) |
| `initials` | front (Godot +Z), (0.030, -0.105) | "E.M.W." engraved inside a double ring: ordered by someone. | E.M.W. inside a double ring with a star and flourishes. | (game's general line) |
| `dent` (damage) | front (Godot +Z), (0.030, -0.430) | A dent low in the metal body. | A small painted hollow on the surface (a texture laid on the model, not a change of shape). | Most wear follows the places people touch. Does this pattern make sense? |
| `cap_fault` (damage) | top face, (0.000, 0.000) | The cap is crushed and sits crooked: it would never seal. After repair: A replacement cap that seats squarely. | The cap sits tilted and squashed, in a duller tone. | (game's general line) |
| `strap_fault` (damage) | left side, (0.090, -0.200) | The carrying strap is torn through. After repair: A new leather strap, laced in: honest, if not original. | The strap is worn to a thread low in its left loop, ends frayed. | (game's general line) |

Restoration tasks (those with a fault or mark appear only on pieces that have it): Brush and wipe it clean [cloth and brush]; Clean the covering and straps [soft_brush]; Clean the decoration [soft_brush]; Take off the damaged cap [screwdriver]; Fit a replacement cap [screwdriver]; Take the stains off the metal [cloth and brush, advanced kit]; Draw out the torn strap [tweezers, advanced kit]; Lace in a new strap [tweezers, advanced kit].

Claims to verify: Initials E.M.W. belong to nobody in the game.

Text and picture mismatches: The strap fault text says "torn through"; the model shows it hanging by a thread.

### `canteen_tourist_reproduction`

| Field | Current |
|---|---|
| Name in the data / in game | Frontier canteen / Canteen |
| Description | A bright orange canteen with a printed Old West scene. |
| Claimed period, maker | 1955, Souvenir maker, unnamed |
| Actual authenticity | **reproduction** |
| Rarity, base value | common, $65 |

| Clue | Where on the model (model units) | Current text | What can be seen | Expert Insight line |
|---|---|---|---|---|
| `maker` (reproduction tell) | rear (Godot -Z), (0.030, -0.110) | Moulded on the back: "Frontier Days, Genuine Leathur". Leather makers can spell leather. | Back lettering set crooked: FRONTIER DAYS / GENUINE LEATHUR. | (game's general line) |
| `tell` (reproduction tell) | front (Godot +Z), (0.030, -0.240) | The "age" is identical round blots, evenly spaced, and the stitching is only painted on. | Identical round dark spots in a regular grid; stitches are painted dashes. | Most wear follows the places people touch. Does this pattern make sense? |
| `cap_fault` (damage) | top face, (0.000, 0.000) | The cap is crushed and sits crooked: it would never seal. After repair: A replacement cap that seats squarely. | The cap sits tilted and squashed, in a duller tone. | (game's general line) |
| `strap_fault` (damage) | left side, (0.090, -0.200) | The carrying strap is torn through. After repair: A new leather strap, laced in: honest, if not original. | The strap is worn to a thread low in its left loop, ends frayed. | (game's general line) |

Restoration tasks (those with a fault or mark appear only on pieces that have it): Brush and wipe it clean [cloth and brush]; Clean the covering and straps [soft_brush]; Clean the decoration [soft_brush]; Take off the damaged cap [screwdriver]; Fit a replacement cap [screwdriver]; Take the stains off the metal [cloth and brush, advanced kit]; Draw out the torn strap [tweezers, advanced kit]; Lace in a new strap [tweezers, advanced kit].

Claims to verify: none noted.

Text and picture mismatches: The strap fault text says "torn through"; the model shows it hanging by a thread.

## Hip flask

### `flask_longhorn_leather`

| Field | Current |
|---|---|
| Name in the data / in game | Longhorn hip flask / Hip flask |
| Description | A flask in a stitched leather wrap with a longhorn skull raised on the front. |
| Claimed period, maker | 1919, Oakes Saddlery, Sheridan |
| Actual authenticity | genuine |
| Rarity, base value | uncommon, $80 |

| Clue | Where on the model (model units) | Current text | What can be seen | Expert Insight line |
|---|---|---|---|---|
| `maker` | underside / back (Godot -Y), (0.000, 0.000) | Stamped underneath: "Oakes Saddlery, Sheridan Wyo.". | Lettering on the underside: OAKES SADDLERY / SHERIDAN WYO. | There's more to learn from those markings than from the shine of the metal. |
| `tooling` | front (Godot +Z), (0.000, -0.050) | The skull stands up out of the leather, moulded and finished by hand. | Longhorn skull, flourishes and star modelled in relief on the front (the original Meshy geometry). | Notice the way the decoration meets the leather. Is it pressed into the surface or printed on top? |
| `dent` (damage) | right side, (0.000, -0.430) | A dent in the metal foot. | A small painted hollow on the surface (a texture laid on the model, not a change of shape). | (game's general line) |
| `cap_fault` (damage) | top face, (0.000, 0.000) | The cap is crushed and sits crooked: it would never seal. After repair: A replacement cap that seats squarely. | The cap sits tilted and squashed, in a duller tone. | The cap and the body don't appear to have aged quite the same way. |
| `stitch_fault` (damage) | front (Godot +Z), (-0.065, 0.172) | The stitching along the top seam has burst, and the ends hang loose. After repair: The seam has been restitched in waxed thread. | A dark gap with loose thread ends in the top seam, front. | The seam deserves a closer look. Workmanship often shows in the smallest details. |

Restoration tasks (those with a fault or mark appear only on pieces that have it): Brush and wipe it clean [cloth and brush]; Clean the leather [soft_brush]; Clean the decoration [soft_brush]; Take off the damaged cap [screwdriver]; Fit a replacement cap [screwdriver]; Polish the metal to a finish [cloth, advanced kit]; Stitch up the burst seam [tweezers, advanced kit].

Claims to verify: 1919: Prohibition began in 1920; check any wording about use.

Text and picture mismatches: none beyond the general ones above.

### `flask_silver_gentleman`

| Field | Current |
|---|---|
| Name in the data / in game | Gentleman's silver flask / Hip flask |
| Description | An engraved silver flask with a gentleman's initials. |
| Claimed period, maker | 1908, Hale & Crow |
| Actual authenticity | genuine |
| Rarity, base value | rare, $125 |

| Clue | Where on the model (model units) | Current text | What can be seen | Expert Insight line |
|---|---|---|---|---|
| `maker` | underside / back (Godot -Y), (0.000, 0.000) | Struck underneath: "Hale & Crow, Sterling". | Underside lettering: HALE & CROW / STERLING. | There's more to learn from those markings than from the shine of the metal. |
| `initials` | front (Godot +Z), (0.000, -0.095) | "J.W.C." engraved in a ringed panel, with scrollwork round it. | J.W.C. in a double ring with scrollwork. | I'd like a closer look at the edges of that decoration. |
| `dent` (damage) | right side, (0.000, -0.430) | A dent near the foot. | A small painted hollow on the surface (a texture laid on the model, not a change of shape). | (game's general line) |
| `cap_fault` (damage) | top face, (0.000, 0.000) | The cap is crushed and sits crooked: it would never seal. After repair: A replacement cap that seats squarely. | The cap sits tilted and squashed, in a duller tone. | The cap and the body don't appear to have aged quite the same way. |

Restoration tasks (those with a fault or mark appear only on pieces that have it): Brush and wipe it clean [cloth and brush]; Clean the decoration [soft_brush]; Take off the damaged cap [screwdriver]; Fit a replacement cap [screwdriver]; Polish the metal to a finish [cloth, advanced kit].

Claims to verify: Sterling, 1908: asserted by text only.

Text and picture mismatches: none beyond the general ones above.

### `flask_mountain_hunter`

| Field | Current |
|---|---|
| Name in the data / in game | Hunter's flask / Hip flask |
| Description | Dark leather over brass, tooled with the high country. |
| Claimed period, maker | 1931, Summit Outfitters |
| Actual authenticity | genuine |
| Rarity, base value | common, $70 |

| Clue | Where on the model (model units) | Current text | What can be seen | Expert Insight line |
|---|---|---|---|---|
| `maker` | underside / back (Godot -Y), (0.000, 0.000) | Stamped underneath: "Summit Outfitters, 1931". | Underside lettering: SUMMIT OUTFITTERS / 1931. | There's more to learn from those markings than from the shine of the metal. |
| `tooling` | front (Godot +Z), (0.000, 0.025) | Peaks and pines raised from the dark leather, with a brass star set low. | Mountains, pines and a star painted as raised work. The leather is geometrically smooth. | Notice the way the decoration meets the leather. Is it pressed into the surface or printed on top? |
| `dent` (damage) | right side, (0.000, -0.430) | A dent in the metal foot. | A small painted hollow on the surface (a texture laid on the model, not a change of shape). | (game's general line) |
| `cap_fault` (damage) | top face, (0.000, 0.000) | The cap is crushed and sits crooked: it would never seal. After repair: A replacement cap that seats squarely. | The cap sits tilted and squashed, in a duller tone. | The cap and the body don't appear to have aged quite the same way. |
| `stitch_fault` (damage) | front (Godot +Z), (-0.065, 0.172) | The stitching along the top seam has burst, and the ends hang loose. After repair: The seam has been restitched in waxed thread. | A dark gap with loose thread ends in the top seam, front. | The seam deserves a closer look. Workmanship often shows in the smallest details. |

Restoration tasks (those with a fault or mark appear only on pieces that have it): Brush and wipe it clean [cloth and brush]; Clean the leather [soft_brush]; Clean the decoration [soft_brush]; Take off the damaged cap [screwdriver]; Fit a replacement cap [screwdriver]; Polish the metal to a finish [cloth, advanced kit]; Stitch up the burst seam [tweezers, advanced kit].

Claims to verify: Dated 1931, during Prohibition.

Text and picture mismatches: "Raised from the dark leather" is painted; there is no wildlife although the design brief asked for it.

### `flask_copper_traveler`

| Field | Current |
|---|---|
| Name in the data / in game | Copper travelling flask / Hip flask |
| Description | A copper flask with an engraved border and a single star. |
| Claimed period, maker | 1924, J. Ortega |
| Actual authenticity | genuine |
| Rarity, base value | uncommon, $80 |

| Clue | Where on the model (model units) | Current text | What can be seen | Expert Insight line |
|---|---|---|---|---|
| `maker` | underside / back (Godot -Y), (0.000, 0.000) | Struck underneath: "J. Ortega, 1924". | Underside lettering: J. ORTEGA / 1924. | There's more to learn from those markings than from the shine of the metal. |
| `border` | front (Godot +Z), (0.000, -0.090) | A star in a stitched-pattern frame, scrollwork above and below, all cut into the copper. | A star inside a dashed rounded frame, flourishes above and below. | I'd like a closer look at the edges of that decoration. |
| `dent` (damage) | right side, (0.000, -0.430) | A dent near the foot. | A small painted hollow on the surface (a texture laid on the model, not a change of shape). | (game's general line) |
| `cap_fault` (damage) | top face, (0.000, 0.000) | The cap is crushed and sits crooked: it would never seal. After repair: A replacement cap that seats squarely. | The cap sits tilted and squashed, in a duller tone. | The cap and the body don't appear to have aged quite the same way. |

Restoration tasks (those with a fault or mark appear only on pieces that have it): Brush and wipe it clean [cloth and brush]; Clean the decoration [soft_brush]; Take off the damaged cap [screwdriver]; Fit a replacement cap [screwdriver]; Polish the metal to a finish [cloth, advanced kit].

Claims to verify: Dated 1924, during Prohibition.

Text and picture mismatches: none beyond the general ones above.

### `flask_tourist_replica`

| Field | Current |
|---|---|
| Name in the data / in game | Western hip flask / Hip flask |
| Description | A glossy flask with a longhorn printed on an orange wrap. |
| Claimed period, maker | 1954, Unnamed, Japan |
| Actual authenticity | **reproduction** |
| Rarity, base value | common, $80 |

| Clue | Where on the model (model units) | Current text | What can be seen | Expert Insight line |
|---|---|---|---|---|
| `maker` (reproduction tell) | underside / back (Godot -Y), (0.000, 0.000) | Underneath: "Genune Leather, Japan". Neither genuine nor spelled so. | Underside lettering set crooked: GENUNE LEATHER / JAPAN. | There's more to learn from those markings than from the shine of the metal. |
| `tell` (reproduction tell) | front (Godot +Z), (0.000, -0.060) | The skull is printed flat and out of register, and the stitches are painted dashes. | A flat pale skull with an offset red ghost; painted dashes for stitching; a line down each side. | Notice the way the decoration meets the leather. Is it pressed into the surface or printed on top? |
| `cap_fault` (damage) | top face, (0.000, 0.000) | The cap is crushed and sits crooked: it would never seal. After repair: A replacement cap that seats squarely. | The cap sits tilted and squashed, in a duller tone. | The cap and the body don't appear to have aged quite the same way. |
| `stitch_fault` (damage) | front (Godot +Z), (-0.065, 0.172) | The stitching along the top seam has burst, and the ends hang loose. After repair: The seam has been restitched in waxed thread. | A dark gap with loose thread ends in the top seam, front. | The seam deserves a closer look. Workmanship often shows in the smallest details. |

Restoration tasks (those with a fault or mark appear only on pieces that have it): Brush and wipe it clean [cloth and brush]; Clean the leather [soft_brush]; Clean the decoration [soft_brush]; Take off the damaged cap [screwdriver]; Fit a replacement cap [screwdriver]; Polish the metal to a finish [cloth, advanced kit]; Stitch up the burst seam [tweezers, advanced kit].

Claims to verify: Marked Japan, made 1954.

Text and picture mismatches: none beyond the general ones above.

## Old revolver

### `revolver_frontier_standard`

| Field | Current |
|---|---|
| Name in the data / in game | Frontier revolver / Old revolver |
| Description | A plain working sidearm, dark steel and walnut, its works long since seized. |
| Claimed period, maker | 1884, Whitmore Arms Co., Hartford |
| Actual authenticity | genuine |
| Rarity, base value | common, $140 |

| Clue | Where on the model (model units) | Current text | What can be seen | Expert Insight line |
|---|---|---|---|---|
| `maker` | top face, (-0.235, -0.158) | Along the barrel: "Whitmore Arms Hartford". | Barrel lettering: WHITMORE ARMS HARTFORD. | (game's general line) |
| `serial` | top face, (0.178, -0.076) | Serial 4127 on the frame, evenly struck. | 4127 on the frame. | (game's general line) |
| `dent` (damage) | top face, (0.290, 0.195) | The butt has been used to drive a nail or two. | A small painted hollow on the surface (a texture laid on the model, not a change of shape). | Notice the difference in wear between the wood and the metal. |

Restoration tasks (those with a fault or mark appear only on pieces that have it): Brush and wipe it clean [cloth and brush]; Clean out the engraving [soft_brush]; Clean the wooden grip [cloth]; Polish the metal to a finish [cloth, advanced kit].

Claims to verify: Fictional gunmaker set in Hartford, 1884. "Works long since seized" is not visible.

Text and picture mismatches: none beyond the general ones above.

### `revolver_silver_presentation`

| Field | Current |
|---|---|
| Name in the data / in game | Silver presentation revolver / Old revolver |
| Description | A silver-finished revolver with floral engraving, made to be given rather than carried. |
| Claimed period, maker | 1892, Whitmore Arms Co. |
| Actual authenticity | genuine |
| Rarity, base value | rare, $180 |

| Clue | Where on the model (model units) | Current text | What can be seen | Expert Insight line |
|---|---|---|---|---|
| `maker` | top face, (-0.235, -0.158) | On the barrel: "Whitmore Arms Co.". | Barrel lettering: WHITMORE ARMS CO. | (game's general line) |
| `engraving` | top face, (0.060, -0.037) | Floral scrolls cut into the frame, the lines clean to their tips. | Dark scroll and flourish artwork on the frame under and behind the cylinder. | The decorative markings deserve a more careful examination. |
| `dent` (damage) | top face, (0.290, 0.195) | A dent in the butt. | A small painted hollow on the surface (a texture laid on the model, not a change of shape). | Notice the difference in wear between the wood and the metal. |

Restoration tasks (those with a fault or mark appear only on pieces that have it): Brush and wipe it clean [cloth and brush]; Clean out the engraving [soft_brush]; Clean the wooden grip [cloth]; Polish the metal to a finish [cloth, advanced kit].

Claims to verify: Fictional gunmaker, 1892.

Text and picture mismatches: Text says scrolls are "cut"; they are painted.

### `revolver_ranchers_companion`

| Field | Current |
|---|---|
| Name in the data / in game | Rancher's revolver / Old revolver |
| Description | Worn to bare steel, with a brand burned into the grip. |
| Claimed period, maker | 1878, Whitmore Arms Co. |
| Actual authenticity | genuine |
| Rarity, base value | uncommon, $115 |

| Clue | Where on the model (model units) | Current text | What can be seen | Expert Insight line |
|---|---|---|---|---|
| `maker` | top face, (-0.235, -0.158) | On the barrel: "Whitmore Arms Co.", softened by years of holsters. | Barrel lettering: WHITMORE ARMS CO. | (game's general line) |
| `brand` | top face, (0.377, 0.122) | "R-C" over a bar, burned into the grip, and a row of tally cuts above it. Someone's own. | R–C over a bar on the grip, five short cuts above. | The decorative markings deserve a more careful examination. |
| `dent` (damage) | top face, (0.290, 0.195) | A dent in the butt. | A small painted hollow on the surface (a texture laid on the model, not a change of shape). | Notice the difference in wear between the wood and the metal. |

Restoration tasks (those with a fault or mark appear only on pieces that have it): Brush and wipe it clean [cloth and brush]; Clean out the engraving [soft_brush]; Clean the wooden grip [cloth]; Polish the metal to a finish [cloth, advanced kit].

Claims to verify: Fictional gunmaker, 1878.

Text and picture mismatches: none beyond the general ones above.

### `revolver_collectors_edition`

| Field | Current |
|---|---|
| Name in the data / in game | Collector's revolver / Old revolver |
| Description | Deep blued steel, gold inlay and an ivory-coloured grip, one of a numbered hundred. |
| Claimed period, maker | 1912, Whitmore Arms Co. |
| Actual authenticity | genuine |
| Rarity, base value | rare, $200 |

| Clue | Where on the model (model units) | Current text | What can be seen | Expert Insight line |
|---|---|---|---|---|
| `maker` | top face, (-0.235, -0.158) | Inlaid in gold along the barrel: "Whitmore, 1 of 100". | Gold-coloured barrel lettering: WHITMORE  1 OF 100. | (game's general line) |
| `serial` | top face, (0.178, -0.076) | Number 0042, inlaid to match: it belongs to the hundred. | Gold-coloured 0042 on the frame. | The finish is interesting, particularly around the engraved areas. |
| `dent` (damage) | top face, (0.290, 0.195) | A knock at the foot of the grip. | A small painted hollow on the surface (a texture laid on the model, not a change of shape). | Notice the difference in wear between the wood and the metal. |

Restoration tasks (those with a fault or mark appear only on pieces that have it): Brush and wipe it clean [cloth and brush]; Clean out the engraving [soft_brush]; Clean the wooden grip [cloth]; Polish the metal to a finish [cloth, advanced kit].

Claims to verify: "One of a numbered hundred" with number 0042; ivory-coloured grip (check whether the text should say ivory).

Text and picture mismatches: none beyond the general ones above.

### `revolver_western_replica`

| Field | Current |
|---|---|
| Name in the data / in game | Frontier revolver / Old revolver |
| Description | A cast display piece dressed up to look like a working man's sidearm. |
| Claimed period, maker | 1954, Unnamed novelty works |
| Actual authenticity | **reproduction** |
| Rarity, base value | common, $145 |

| Clue | Where on the model (model units) | Current text | What can be seen | Expert Insight line |
|---|---|---|---|---|
| `maker` (reproduction tell) | top face, (-0.235, -0.158) | Painted on the barrel: "Whitmoor Arms Co.". The maker was Whitmore. | White barrel lettering: WHITMOOR ARMS CO. | (game's general line) |
| `tell` (reproduction tell) | top face, (0.380, 0.120) | The grip's grain runs in dead-straight, evenly spaced lines: printed plastic, not wood. | Straight, evenly spaced diagonal lines across the orange-brown grip. | That wood grain looks unusually regular. Look closer at the surface. |
| `serial` (reproduction tell) | top face, (0.178, -0.076) | Serial number 0000. No gunmaker sold a number nought. | 0000 on the frame. | (game's general line) |

Restoration tasks (those with a fault or mark appear only on pieces that have it): Brush and wipe it clean [cloth and brush]; Clean out the engraving [soft_brush]; Clean the wooden grip [cloth]; Polish the metal to a finish [cloth, advanced kit].

Claims to verify: "No gunmaker sold a number nought" is a sweeping claim.

Text and picture mismatches: none beyond the general ones above.

## Lawman's badge

### `badge_county_sheriff`

| Field | Current |
|---|---|
| Name in the data / in game | County sheriff's badge / Lawman's badge |
| Description | A silver star from Larkin County, Montana. |
| Claimed period, maker | 1905, Parrish Stamp Co., Denver |
| Actual authenticity | genuine |
| Rarity, base value | uncommon, $135 |

| Clue | Where on the model (model units) | Current text | What can be seen | Expert Insight line |
|---|---|---|---|---|
| `maker` | underside / back (Godot -Y), (0.000, -0.095) | Struck on the back: "Parrish Stamp Co., Denver". | Back: PARRISH STAMP CO. above the pin, DENVER below. | A convincing badge is one thing. Establishing where it came from is another. |
| `lettering` | top face, (0.000, 0.000) | "Larkin County, Sheriff, Montana", the title raised and the rest cut in. | LARKIN COUNTY (arc), SHERIFF (raised style), MONTANA, two stars. | The lettering is interesting. Look closely at the depth and spacing. |
| `dent` (damage) | top face, (0.200, -0.120) | A dent near one point. | A small painted hollow on the surface (a texture laid on the model, not a change of shape). | (game's general line) |
| `pin_fault` (damage) | underside / back (Godot -Y), (0.050, 0.000) | The pin on the back has sprung from its catch and is bent. After repair: A new pin, snug in its catch. | The pin bar is swung out of its catch. | The fastening on the back deserves some attention. |
| `bent_fault` (damage) | top face, (0.000, -0.370) | The top point is bent up out of true. After repair: The top point has been eased back true; a faint crease shows where. | The top point is lifted out of the plane (clear from the side, slight from straight above). | (game's general line) |

Restoration tasks (those with a fault or mark appear only on pieces that have it): Brush and wipe it clean [cloth and brush]; Clean out the engraving [soft_brush]; Take the stains off the metal [cloth and brush, advanced kit]; Polish the metal to a finish [cloth, advanced kit]; Take out the sprung pin [tweezers, precision kit]; Seat a new pin [tweezers, precision kit]; Ease the bent point back [tweezers, precision kit].

Claims to verify: Larkin County is fictional. Fictional stamp company in Denver.

Text and picture mismatches: none beyond the general ones above.

### `badge_deputy_sheriff`

| Field | Current |
|---|---|
| Name in the data / in game | Deputy's badge / Lawman's badge |
| Description | A brass deputy's star from Larkin County. |
| Claimed period, maker | 1912, Parrish Stamp Co., Denver |
| Actual authenticity | genuine |
| Rarity, base value | common, $100 |

| Clue | Where on the model (model units) | Current text | What can be seen | Expert Insight line |
|---|---|---|---|---|
| `maker` | underside / back (Godot -Y), (0.000, -0.095) | Struck on the back: "Parrish Stamp Co., Denver". | Back: PARRISH STAMP CO. / DENVER. | A convincing badge is one thing. Establishing where it came from is another. |
| `lettering` | top face, (0.000, -0.042) | "Larkin Co., Deputy Sheriff": brass, as the county saved its silver for the sheriff. | LARKIN CO. / DEPUTY / SHERIFF on a brass colour. | The lettering is interesting. Look closely at the depth and spacing. |
| `dent` (damage) | top face, (0.200, -0.120) | A dent near one point. | A small painted hollow on the surface (a texture laid on the model, not a change of shape). | (game's general line) |
| `pin_fault` (damage) | underside / back (Godot -Y), (0.050, 0.000) | The pin on the back has sprung from its catch and is bent. After repair: A new pin, snug in its catch. | The pin bar is swung out of its catch. | The fastening on the back deserves some attention. |
| `bent_fault` (damage) | top face, (0.000, -0.370) | The top point is bent up out of true. After repair: The top point has been eased back true; a faint crease shows where. | The top point is lifted out of the plane (clear from the side, slight from straight above). | (game's general line) |

Restoration tasks (those with a fault or mark appear only on pieces that have it): Brush and wipe it clean [cloth and brush]; Clean out the engraving [soft_brush]; Take the stains off the metal [cloth and brush, advanced kit]; Polish the metal to a finish [cloth, advanced kit]; Take out the sprung pin [tweezers, precision kit]; Seat a new pin [tweezers, precision kit]; Ease the bent point back [tweezers, precision kit].

Claims to verify: "The county saved its silver for the sheriff" is invented history.

Text and picture mismatches: none beyond the general ones above.

### `badge_frontier_marshal`

| Field | Current |
|---|---|
| Name in the data / in game | Territorial marshal's badge / Lawman's badge |
| Description | A dark silver star from before Montana was a state. |
| Claimed period, maker | 1884, J. Dubois, Helena |
| Actual authenticity | genuine |
| Rarity, base value | rare, $175 |

| Clue | Where on the model (model units) | Current text | What can be seen | Expert Insight line |
|---|---|---|---|---|
| `maker` | underside / back (Godot -Y), (0.000, 0.095) | Struck on the back: "J. Dubois, Smith, Helena 1884". | Back: J. DUBOIS, SMITH / HELENA 1884. | A convincing badge is one thing. Establishing where it came from is another. |
| `territory` | top face, (0.000, -0.140) | "Territory of Montana". It was a territory until 1889: the words and the date agree. | OF MONTANA below MARSHAL, TERRITORY above, inside a ring. | The lettering is interesting. Look closely at the depth and spacing. |
| `dent` (damage) | top face, (0.200, -0.120) | A dent near one point. | A small painted hollow on the surface (a texture laid on the model, not a change of shape). | (game's general line) |
| `pin_fault` (damage) | underside / back (Godot -Y), (0.050, 0.000) | The pin on the back has sprung from its catch and is bent. After repair: A new pin, snug in its catch. | The pin bar is swung out of its catch. | The fastening on the back deserves some attention. |
| `bent_fault` (damage) | top face, (0.000, -0.370) | The top point is bent up out of true. After repair: The top point has been eased back true; a faint crease shows where. | The top point is lifted out of the plane (clear from the side, slight from straight above). | (game's general line) |

Restoration tasks (those with a fault or mark appear only on pieces that have it): Brush and wipe it clean [cloth and brush]; Clean out the engraving [soft_brush]; Take the stains off the metal [cloth and brush, advanced kit]; Polish the metal to a finish [cloth, advanced kit]; Take out the sprung pin [tweezers, precision kit]; Seat a new pin [tweezers, precision kit]; Ease the bent point back [tweezers, precision kit].

Claims to verify: Montana was a territory until 1889 (statehood November 1889): consistent with 1884. Fictional smith.

Text and picture mismatches: Text quotes "Territory of Montana"; the badge reads TERRITORY above MARSHAL and OF MONTANA below.

### `badge_commemorative`

| Field | Current |
|---|---|
| Name in the data / in game | Jubilee badge / Lawman's badge |
| Description | A gilt star struck for the peace officers' fiftieth jubilee. Honest about what it is. |
| Claimed period, maker | 1926, Parrish Stamp Co., Denver |
| Actual authenticity | genuine |
| Rarity, base value | uncommon, $85 |

| Clue | Where on the model (model units) | Current text | What can be seen | Expert Insight line |
|---|---|---|---|---|
| `maker` | underside / back (Godot -Y), (0.000, -0.095) | On the back: "Parrish Stamp Co., Denver 1926". | Back: PARRISH STAMP CO. / DENVER 1926. | A convincing badge is one thing. Establishing where it came from is another. |
| `jubilee` | top face, (0.000, 0.080) | "Peace Officers Jubilee, 1876-1926": a presentation piece, never a badge of office. | PEACE OFFICERS / JUBILEE / 1876–1926. | There's a date beneath the lettering. I wonder whether the dates agree. |
| `dent` (damage) | top face, (0.200, -0.120) | A dent near one point. | A small painted hollow on the surface (a texture laid on the model, not a change of shape). | (game's general line) |
| `pin_fault` (damage) | underside / back (Godot -Y), (0.050, 0.000) | The pin on the back has sprung from its catch and is bent. After repair: A new pin, snug in its catch. | The pin bar is swung out of its catch. | The fastening on the back deserves some attention. |
| `bent_fault` (damage) | top face, (0.000, -0.370) | The top point is bent up out of true. After repair: The top point has been eased back true; a faint crease shows where. | The top point is lifted out of the plane (clear from the side, slight from straight above). | (game's general line) |

Restoration tasks (those with a fault or mark appear only on pieces that have it): Brush and wipe it clean [cloth and brush]; Clean out the engraving [soft_brush]; Take the stains off the metal [cloth and brush, advanced kit]; Polish the metal to a finish [cloth, advanced kit]; Take out the sprung pin [tweezers, precision kit]; Seat a new pin [tweezers, precision kit]; Ease the bent point back [tweezers, precision kit].

Claims to verify: The Peace Officers Jubilee 1876-1926 is fictional.

Text and picture mismatches: none beyond the general ones above.

### `badge_souvenir_replica`

| Field | Current |
|---|---|
| Name in the data / in game | Sheriff's badge / Lawman's badge |
| Description | A stamped tin star with printed lettering. |
| Claimed period, maker | 1949, Unnamed, Occupied Japan |
| Actual authenticity | **reproduction** |
| Rarity, base value | common, $115 |

| Clue | Where on the model (model units) | Current text | What can be seen | Expert Insight line |
|---|---|---|---|---|
| `maker` (reproduction tell) | underside / back (Godot -Y), (0.000, -0.095) | Stamped on the bare tin back: "Made in Occupied Japan". | Bare grey back: MADE IN / OCCUPIED JAPAN. | A convincing badge is one thing. Establishing where it came from is another. |
| `tell` (reproduction tell) | top face, (0.000, 0.095) | "State of Montana, Est. 1875". Montana wasn't a state until 1889. | STATE OF MONTANA / SHERIFF / EST. 1875, misregistered, flaking gilt. | There's a date beneath the lettering. I wonder whether the dates agree. |
| `pin_fault` (damage) | underside / back (Godot -Y), (0.050, 0.000) | The pin on the back has sprung from its catch and is bent. After repair: A new pin, snug in its catch. | The pin bar is swung out of its catch. | The fastening on the back deserves some attention. |
| `bent_fault` (damage) | top face, (0.000, -0.370) | The top point is bent up out of true. After repair: The top point has been eased back true; a faint crease shows where. | The top point is lifted out of the plane (clear from the side, slight from straight above). | (game's general line) |

Restoration tasks (those with a fault or mark appear only on pieces that have it): Brush and wipe it clean [cloth and brush]; Clean out the engraving [soft_brush]; Take the stains off the metal [cloth and brush, advanced kit]; Polish the metal to a finish [cloth, advanced kit]; Take out the sprung pin [tweezers, precision kit]; Seat a new pin [tweezers, precision kit]; Ease the bent point back [tweezers, precision kit].

Claims to verify: "Made in Occupied Japan" was a real marking of 1947-1952; the item is dated 1949. Statehood 1889 contradicts "Est. 1875" as intended.

Text and picture mismatches: none beyond the general ones above.

## Expert Insight lines switched off

| Line | Why |
|---|---|
| That covering may have been replaced at some point. | No canteen shows evidence of a replaced covering. |
| The markings near the neck deserve a closer look. | No canteen carries markings near its neck (the stamps are on the back panel). |
| I wonder whether the strap and the body are from the same period. | Nothing on any canteen shows the strap and body differing in period. |
| There's something interesting about the finish beneath the covering. | No clue shows a finish beneath the covering. |
| Notice how the finish has worn around the points. | No badge has a clue about finish worn around its points (the souvenir badge's flaking is under its lettering clue). |
| I'd like to establish whether the decorative work belongs to the same period as the rest of the piece. | No revolver shows decoration from a different period than the piece. |

## Developer-written wording elsewhere

- "I noticed ..." phrases used when arguing a price (`noticed` on each clue).
- Repair card task names (the Restoration tasks above).
- Appraisal: "restored: cleaned and finished" and the mended-part phrases.
- Family names in game: Belt buckle, Canteen, Hip flask, Old revolver, Lawman's badge.
- Developer panel labels beyond the ones you listed (it is not seen by players).
