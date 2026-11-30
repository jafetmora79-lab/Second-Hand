# How each clue is appraised

Made by `tests/clues.gd` (AUDIT=1) from the game's data; the ways are set in `scripts/inspect_rules.gd`.
Version 0 is the genuine piece for the older kinds; the frontier kinds' versions are their five variants.
Ways: { "magnifier": 108, "insight": 116, "normal": 97, "combined": 1 }.

| Antique | Version | Clue | Description | Place | Way | Seen | Mechanism | Affects |
|---|---|---|---|---|---|---|---|---|
| belt_buckle | 0 | dent | A dent in the rim from a hard knock. | face top | normal | side facing you | - | condition |
| belt_buckle | 0 | maker | Struck on the back: "Hale & Crow, Sterling, Elko Nev. 1912". | face bottom | magnifier | side facing you | - | value |
| belt_buckle | 0 | stone_fault | An empty setting: one of the two stones is gone. | face top | normal | side facing you | - | condition |
| belt_buckle | 0 | stones | Real turquoise, veined all through, each stone in its own raised silver setting. | face top | insight | side facing you | - | value |
| belt_buckle | 0 | stud_fault | The hook stud is bent right over: the belt would slip off it. | face bottom | normal | side facing you | - | condition |
| belt_buckle | 1 | dent | A dent in the rim. | face top | normal | side facing you | - | condition |
| belt_buckle | 1 | maker | Struck on the back: "Bitterroot Brass Works, Miles City, 1898". | face bottom | magnifier | side facing you | - | value |
| belt_buckle | 1 | relief | The skull is crisp, every horn ridge distinct: a sharp die, struck hard. | face top | insight | side facing you | - | value |
| belt_buckle | 1 | stud_fault | The hook stud is bent right over: the belt would slip off it. | face bottom | normal | side facing you | - | condition |
| belt_buckle | 2 | dent | A dent in the rope border. | face top | normal | side facing you | - | condition |
| belt_buckle | 2 | lettering | The brass lettering is laid on over the silver, evenly spaced round the curve: a silversmith's work. | face top | insight | side facing you | - | value |
| belt_buckle | 2 | maker | Engraved on the back: "Saddle Bronc, 1st Prize, Timber Fork 1938, W. Dunne, Smith". | face bottom | magnifier | side facing you | - | value |
| belt_buckle | 2 | stud_fault | The hook stud is bent right over: the belt would slip off it. | face bottom | normal | side facing you | - | condition |
| belt_buckle | 3 | dent | A dent in the rim. | face top | normal | side facing you | - | condition |
| belt_buckle | 3 | maker | Struck on the back: "J. Ortega, Hand Wrought, 1924". | face bottom | magnifier | side facing you | - | value |
| belt_buckle | 3 | stud_fault | The hook stud is bent right over: the belt would slip off it. | face bottom | normal | side facing you | - | condition |
| belt_buckle | 3 | verdigris | Green has gathered in the low places round the edge, where a cloth never reaches: honest age. | face top | insight | side facing you | - | value |
| belt_buckle | 4 | maker | Moulded on the back: "Fronteir Souvenir Co., Genuine Westren". Two words spelled wrong. | face bottom | magnifier | side facing you | - | authenticity |
| belt_buckle | 4 | stud_fault | The hook stud is bent right over: the belt would slip off it. | face bottom | normal | side facing you | - | condition |
| belt_buckle | 4 | tell | The gold is paint: it flakes in hard-edged patches to grey pot metal, and the picture is printed flat. | face top | insight | side facing you | - | authenticity |
| camera | 0 | bellows | Pinholes in the bellows: light leaks. | face right | magnifier | side facing you | - | condition |
| camera | 0 | craft | The leather has worn along the folds, just where I'd expect. | face left | insight | side facing you | - | observation |
| camera | 0 | lens | The lens ring reads "Tessar 1:4.5": a good lens. | face front | magnifier | side facing you | - | value |
| camera | 0 | photo | A developed photograph tucked behind the bellows: the Harlan pieces being packed into crates. The date on the calendar behind is a week before the burglary. | face right | normal | side facing you | - | story evidence |
| camera | 1 | bellows | Pinholes in the bellows: light leaks. | face right | magnifier | side facing you | - | condition |
| camera | 1 | craft | The leather has worn along the folds, just where I'd expect. | face left | insight | side facing you | - | observation |
| camera | 1 | lens | The ring says "TESSAR" and then nothing: no aperture, no serial. Zeiss engraved both. The lens is plastic. | face front | magnifier | side facing you | - | authenticity |
| camera | 2 | bellows | Pinholes in the bellows: light leaks. | face right | magnifier | side facing you | - | condition |
| camera | 2 | craft | The leather has worn along the folds, just where I'd expect. | face left | insight | side facing you | - | observation |
| camera | 2 | lens | "Tesar" with one S: a fake lens ring. | face front | magnifier | side facing you | - | authenticity |
| camera | 3 | bellows | Pinholes in the bellows: light leaks. | face right | magnifier | side facing you | - | condition |
| camera | 3 | craft | Curious. The leather looks old, but the folds show hardly any wear. | face left | insight | side facing you | - | observation |
| camera | 3 | lens | The lens ring reads "Tessar 1:4.5": a good lens. | face front | magnifier | side facing you | - | value |
| camera | 3 | tell | The bellows are vinyl, not leather: no cracks at the folds, and a moulded seam along them. | face right | insight | side facing you | - | authenticity |
| camera | 4 | bellows | Pinholes in the bellows: light leaks. | face right | magnifier | side facing you | - | condition |
| camera | 4 | craft | The leather has worn along the folds, just where I'd expect. | face left | insight | side facing you | - | observation |
| camera | 4 | lens | The lens ring reads "Tessar 1:4.5": a good lens. | face front | magnifier | side facing you | - | value |
| camera | 4 | tell | A plastic tripod socket held in with cross-head screws: put together recently. | face bottom | insight | side facing you | - | authenticity |
| candlestick_phone | 0 | dent | A dent in the mouthpiece's rim: it has been knocked off a desk. | face front | normal | side facing you | - | condition |
| candlestick_phone | 0 | earpiece | The earpiece is hard black rubber, gone brown at the edges with age: the original. | face left | insight | side facing you | - | value |
| candlestick_phone | 0 | plate | A nickel plate under the base: "Northern Bell, No. 20". The telephone company's own desk set, from before the dial. | face bottom | magnifier | side facing you | - | value |
| candlestick_phone | 1 | dent | A dent in the mouthpiece's rim: it has been knocked off a desk. | face front | normal | side facing you | - | condition |
| candlestick_phone | 1 | earpiece | The earpiece is hard black rubber, gone brown at the edges with age: the original. | face left | insight | side facing you | - | value |
| candlestick_phone | 1 | plate | A nickel plate under the base: "Northern Bell, No. 20". The telephone company's own desk set, from before the dial. | face bottom | magnifier | side facing you | - | value |
| candlestick_phone | 1 | tell | Cross-head screws hold the base plate on. The telephone works used slotted screws; these are new. | face bottom | insight | side facing you | - | authenticity |
| candlestick_phone | 2 | dent | A dent in the mouthpiece's rim: it has been knocked off a desk. | face front | normal | side facing you | - | condition |
| candlestick_phone | 2 | earpiece | The earpiece is hard black rubber, gone brown at the edges with age: the original. | face left | insight | side facing you | - | value |
| candlestick_phone | 2 | plate | A nickel plate under the base: "Northern Bell, No. 20". The telephone company's own desk set, from before the dial. | face bottom | magnifier | side facing you | - | value |
| candlestick_phone | 2 | tell | A moulding seam runs up the stand: it's cast plastic painted black, not lacquered brass. | face right | insight | side facing you | - | authenticity |
| candlestick_phone | 3 | dent | A dent in the mouthpiece's rim: it has been knocked off a desk. | face front | normal | side facing you | - | condition |
| candlestick_phone | 3 | earpiece | The earpiece is hard black rubber, gone brown at the edges with age: the original. | face left | insight | side facing you | - | value |
| candlestick_phone | 3 | plate | A nickel plate under the base: "Northern Bell, No. 20". The telephone company's own desk set, from before the dial. | face bottom | magnifier | side facing you | - | value |
| candlestick_phone | 3 | tell | The brass showing through the black is painted on: flat even blotches, not worn edges. | face front | insight | side facing you | - | authenticity |
| candlestick_phone | 4 | dent | A dent in the mouthpiece's rim: it has been knocked off a desk. | face front | normal | side facing you | - | condition |
| candlestick_phone | 4 | earpiece | The earpiece is hard black rubber, gone brown at the edges with age: the original. | face left | insight | side facing you | - | value |
| candlestick_phone | 4 | plate | A nickel plate under the base: "Northern Bell, No. 20". The telephone company's own desk set, from before the dial. | face bottom | magnifier | side facing you | - | value |
| candlestick_phone | 4 | tell | Spot welds where the stand meets the base: a telephone works would have screwed it together. | face back | insight | side facing you | - | authenticity |
| canteen | 0 | cap_fault | The cap is crushed and sits crooked: it would never seal. | face top | normal | side facing you | - | condition |
| canteen | 0 | dent | A dent low in the metal body: it has been dropped. | face front | normal | side facing you | - | condition |
| canteen | 0 | maker | Stamped on the back of the cover: "Tarbell Mfg. Co., 1918". | face back | magnifier | side facing you | - | value |
| canteen | 0 | stencil | "U.S., 1917 Pattern" stencilled into a real woven canvas. | face front | insight | side facing you | - | value |
| canteen | 0 | strap_fault | The carrying strap is torn through. | face left | normal | side facing you | - | condition |
| canteen | 1 | brand | A Rocking R brand, burned deep into the leather with a hot iron. | face front | insight | side facing you | - | value |
| canteen | 1 | cap_fault | The cap is crushed and sits crooked: it would never seal. | face top | normal | side facing you | - | condition |
| canteen | 1 | dent | A dent low in the metal body. | face front | normal | side facing you | - | condition |
| canteen | 1 | maker | Tooled into the back: "Oakes Saddlery, Sheridan Wyo.". | face back | magnifier | side facing you | - | value |
| canteen | 1 | strap_fault | The carrying strap is torn through. | face left | normal | side facing you | - | condition |
| canteen | 2 | cap_fault | The cap is crushed and sits crooked: it would never seal. | face top | normal | side facing you | - | condition |
| canteen | 2 | dent | A dent low in the metal body. | face front | normal | side facing you | - | condition |
| canteen | 2 | maker | On the back: "Summit Outfitters, 1928". | face back | magnifier | side facing you | - | value |
| canteen | 2 | patch | The mountain patch is edged in thick gold thread, the peaks picked out cleanly. | face front | insight | side facing you | - | value |
| canteen | 2 | strap_fault | The carrying strap is torn through. | face left | normal | side facing you | - | condition |
| canteen | 3 | cap_fault | The cap is crushed and sits crooked: it would never seal. | face top | normal | side facing you | - | condition |
| canteen | 3 | dent | A dent low in the metal body. | face front | normal | side facing you | - | condition |
| canteen | 3 | initials | "E.M.W." engraved inside a double ring: ordered by someone. | face front | insight | side facing you | - | value |
| canteen | 3 | maker | Struck into the copper: "J. Ortega, Hand Wrought, 1922". | face back | magnifier | side facing you | - | value |
| canteen | 3 | strap_fault | The carrying strap is torn through. | face left | normal | side facing you | - | condition |
| canteen | 4 | cap_fault | The cap is crushed and sits crooked: it would never seal. | face top | normal | side facing you | - | condition |
| canteen | 4 | maker | Moulded on the back: "Frontier Days, Genuine Leathur". Leather makers can spell leather. | face back | magnifier | side facing you | - | authenticity |
| canteen | 4 | strap_fault | The carrying strap is torn through. | face left | normal | side facing you | - | condition |
| canteen | 4 | tell | The "age" is identical round blots, evenly spaced, and the stitching is only painted on. | face front | insight | side facing you | - | authenticity |
| carriage_clock | 0 | receipt | Folded flat under a loose plate in the base: a receipt to V. Mercer "for authentication of five replacements", signed R. Harlan and V. Mercer. | face bottom | normal | side facing you | - | story evidence |
| carved_bear | 0 | craft | The cuts follow the grain. Whoever carved this knew his wood. | face back | insight | side facing you | - | observation |
| carved_bear | 0 | ear | One ear was snapped off and glued back. | face top | magnifier | side facing you | - | condition |
| carved_bear | 0 | signature | Carved under the base: "E.H." Eli Harlan, the trapper-carver up the mountain (1874-1949). | face bottom | magnifier | side facing you | - | value |
| carved_bear | 1 | craft | These marks look remarkably alike. I'd expect more variation in hand carving. | face back | insight | side facing you | - | observation |
| carved_bear | 1 | ear | One ear was snapped off and glued back. | face top | magnifier | side facing you | - | condition |
| carved_bear | 1 | signature | Carved under the base: "E.H." Eli Harlan, the trapper-carver up the mountain (1874-1949). | face bottom | magnifier | side facing you | - | value |
| carved_bear | 1 | tell | The knife cuts are all the same depth and spacing: machine-carved, then roughened by hand. | face right | insight | side facing you | - | authenticity |
| carved_bear | 2 | craft | The cuts follow the grain. Whoever carved this knew his wood. | face back | insight | side facing you | - | observation |
| carved_bear | 2 | ear | One ear was snapped off and glued back. | face top | magnifier | side facing you | - | condition |
| carved_bear | 2 | signature | Signed "E.H. 1952". Eli Harlan died in 1949. | face bottom | magnifier | side facing you | - | authenticity |
| carved_bear | 3 | craft | The cuts follow the grain. Whoever carved this knew his wood. | face back | insight | side facing you | - | observation |
| carved_bear | 3 | ear | One ear was snapped off and glued back. | face top | magnifier | side facing you | - | condition |
| carved_bear | 3 | signature | The initials are "E.K.", not Eli Harlan's "E.H.". | face bottom | magnifier | side facing you | - | authenticity |
| carved_bear | 4 | craft | These marks look remarkably alike. I'd expect more variation in hand carving. | face back | insight | side facing you | - | observation |
| carved_bear | 4 | ear | One ear was snapped off and glued back. | face top | magnifier | side facing you | - | condition |
| carved_bear | 4 | signature | Carved under the base: "E.H." Eli Harlan, the trapper-carver up the mountain (1874-1949). | face bottom | magnifier | side facing you | - | value |
| carved_bear | 4 | tell | It's resin, not wood: cold, too light, with a mould seam down its back. | face back | insight | side facing you | - | authenticity |
| compass | 0 | dent | A dent in the rim from a fall. | face right | normal | side facing you | - | condition |
| compass | 0 | gift | "For Arthur Vale, with the gratitude of E. Harlan, 1946." | face bottom | magnifier | side facing you | - | story evidence |
| compass | 0 | maker | Engraved underneath: "Hall & Sons, Survey No. 2". | face bottom | magnifier | side facing you | - | value |
| compass | 0 | needle | The needle still swings true to north. | face top | insight | side facing you | - | value |
| compass | 1 | dent | A dent in the rim from a fall. | face right | normal | side facing you | - | condition |
| compass | 1 | maker | Engraved underneath: "Hall & Sons, Survey No. 2". | face bottom | magnifier | side facing you | - | value |
| compass | 1 | needle | The needle still swings true to north. | face top | insight | side facing you | - | value |
| compass | 1 | tell | The green patina rubs off on your finger: painted on to look old. | face bottom | insight | side facing you | - | authenticity |
| compass | 2 | dent | A dent in the rim from a fall. | face right | normal | side facing you | - | condition |
| compass | 2 | maker | "Hall & Son": the London firm was Hall & Sons, always plural. | face bottom | magnifier | side facing you | - | authenticity |
| compass | 2 | needle | The needle still swings true to north. | face top | insight | side facing you | - | value |
| compass | 3 | dent | A dent in the rim from a fall. | face right | normal | side facing you | - | condition |
| compass | 3 | maker | Engraved underneath: "Hall & Sons, Survey No. 2". | face bottom | magnifier | side facing you | - | value |
| compass | 3 | needle | The needle still swings true to north. | face top | insight | side facing you | - | value |
| compass | 3 | tell | The needle floats in liquid with a bubble in it: a modern hiking compass set in an old case. | face top | insight | side facing you | - | authenticity |
| compass | 4 | dent | A dent in the rim from a fall. | face right | normal | side facing you | - | condition |
| compass | 4 | maker | Under the maker's name: "Made in China". Hall & Sons was a London firm: an export copy. | face bottom | magnifier | side facing you | - | authenticity |
| compass | 4 | needle | The needle still swings true to north. | face top | insight | side facing you | - | value |
| dog_bank | 0 | dent | The base has been dropped: a dent along its edge. | face front | normal | side facing you | - | condition |
| dog_bank | 0 | mark | Cast into the base: "Halvorsen Iron, Pat. 1888". One of the old foundry banks. | face bottom | magnifier | side facing you | - | value |
| dog_bank | 0 | slot | The coin slot is worn bright and smooth: years of pennies went in here. | face top | insight | side facing you | - | value |
| dog_bank | 1 | dent | The base has been dropped: a dent along its edge. | face front | normal | side facing you | - | condition |
| dog_bank | 1 | mark | Cast into the base: "Halvorsen Iron, Pat. 1888". One of the old foundry banks. | face bottom | magnifier | side facing you | - | value |
| dog_bank | 1 | slot | The coin slot is worn bright and smooth: years of pennies went in here. | face top | insight | side facing you | - | value |
| dog_bank | 1 | tell | A fine moulding seam down the dog's side: it's resin, not iron. Far too light in the hand, too. | face right | insight | side facing you | - | authenticity |
| dog_bank | 2 | dent | The base has been dropped: a dent along its edge. | face front | normal | side facing you | - | condition |
| dog_bank | 2 | mark | Cast into the base: "Halvorsen Iron, Pat. 1888". One of the old foundry banks. | face bottom | magnifier | side facing you | - | value |
| dog_bank | 2 | slot | The coin slot is worn bright and smooth: years of pennies went in here. | face top | insight | side facing you | - | value |
| dog_bank | 2 | tell | The rust and wear are painted on in flat blotches: nothing has worn through to the iron. | face front | insight | side facing you | - | authenticity |
| dog_bank | 3 | dent | The base has been dropped: a dent along its edge. | face front | normal | side facing you | - | condition |
| dog_bank | 3 | mark | Cast into the base: "Halvorsen Iron, Pat. 1888". One of the old foundry banks. | face bottom | magnifier | side facing you | - | value |
| dog_bank | 3 | slot | The coin slot is worn bright and smooth: years of pennies went in here. | face top | insight | side facing you | - | value |
| dog_bank | 3 | tell | A cross-head screw holds the two halves together. The old foundries used a single slotted bolt. | face bottom | insight | side facing you | - | authenticity |
| dog_bank | 4 | dent | The base has been dropped: a dent along its edge. | face front | normal | side facing you | - | condition |
| dog_bank | 4 | mark | Cast into the base: "Halvorsen Iron, Pat. 1888". One of the old foundry banks. | face bottom | magnifier | side facing you | - | value |
| dog_bank | 4 | slot | The coin slot is worn bright and smooth: years of pennies went in here. | face top | insight | side facing you | - | value |
| dog_bank | 4 | tell | The red of the base is bright, glossy and even: new paint over a cheap casting. | face back | insight | side facing you | - | authenticity |
| duck_decoy | 0 | eyes | Glass eyes, set in by hand, and real wear on the paint where it rode in a hunter's sack. | face left | insight | side facing you | - | value |
| duck_decoy | 0 | neck | The head was snapped off at the neck and glued back on. | face top | magnifier | side facing you | - | condition |
| duck_decoy | 0 | signature | Branded into the wood underneath: "W. Pike, 1921". Walt Pike carved for the duck hunters on the lake below town. | face bottom | magnifier | side facing you | - | value |
| duck_decoy | 1 | eyes | Glass eyes, set in by hand, and real wear on the paint where it rode in a hunter's sack. | face left | insight | side facing you | - | value |
| duck_decoy | 1 | neck | The head was snapped off at the neck and glued back on. | face top | magnifier | side facing you | - | condition |
| duck_decoy | 1 | signature | Branded into the wood underneath: "W. Pike, 1921". Walt Pike carved for the duck hunters on the lake below town. | face bottom | magnifier | side facing you | - | value |
| duck_decoy | 1 | tell | The feather cuts on the back are all exactly alike: cut by a machine, not a carver's knife. | face right | insight | side facing you | - | authenticity |
| duck_decoy | 2 | eyes | Glass eyes, set in by hand, and real wear on the paint where it rode in a hunter's sack. | face left | insight | side facing you | - | value |
| duck_decoy | 2 | neck | The head was snapped off at the neck and glued back on. | face top | magnifier | side facing you | - | condition |
| duck_decoy | 2 | signature | Branded into the wood underneath: "W. Pike, 1921". Walt Pike carved for the duck hunters on the lake below town. | face bottom | magnifier | side facing you | - | value |
| duck_decoy | 2 | tell | The chipped paint is painted on: the 'chips' are flat blotches, with no bare wood under them. | face front | insight | side facing you | - | authenticity |
| duck_decoy | 3 | eyes | Glass eyes, set in by hand, and real wear on the paint where it rode in a hunter's sack. | face left | insight | side facing you | - | value |
| duck_decoy | 3 | neck | The head was snapped off at the neck and glued back on. | face top | magnifier | side facing you | - | condition |
| duck_decoy | 3 | signature | Branded into the wood underneath: "W. Pike, 1921". Walt Pike carved for the duck hunters on the lake below town. | face bottom | magnifier | side facing you | - | value |
| duck_decoy | 3 | tell | The bottom is stained with tea to look old, but the wood under the stain is fresh and pale. | face bottom | insight | side facing you | - | authenticity |
| duck_decoy | 4 | eyes | Glass eyes, set in by hand, and real wear on the paint where it rode in a hunter's sack. | face left | insight | side facing you | - | value |
| duck_decoy | 4 | neck | The head was snapped off at the neck and glued back on. | face top | magnifier | side facing you | - | condition |
| duck_decoy | 4 | signature | Branded into the wood underneath: "W. Pike, 1921". Walt Pike carved for the duck hunters on the lake below town. | face bottom | magnifier | side facing you | - | value |
| duck_decoy | 4 | tell | A moulding seam along the body: it's cast resin, not carved cedar. It wouldn't float. | face left | insight | side facing you | - | authenticity |
| flask | 0 | cap_fault | The cap is crushed and sits crooked: it would never seal. | face top | normal | side facing you | - | condition |
| flask | 0 | dent | A dent in the metal foot. | face right | normal | side facing you | - | condition |
| flask | 0 | maker | Stamped underneath: "Oakes Saddlery, Sheridan Wyo.". | face bottom | magnifier | side facing you | - | value |
| flask | 0 | stitch_fault | The stitching along the top seam has burst, and the ends hang loose. | face front | normal | side facing you | - | condition |
| flask | 0 | tooling | The skull stands up out of the leather, moulded and finished by hand. | face front | insight | side facing you | - | value |
| flask | 1 | cap_fault | The cap is crushed and sits crooked: it would never seal. | face top | normal | side facing you | - | condition |
| flask | 1 | dent | A dent near the foot. | face right | normal | side facing you | - | condition |
| flask | 1 | initials | "J.W.C." engraved in a ringed panel, with scrollwork round it. | face front | insight | side facing you | - | value |
| flask | 1 | maker | Struck underneath: "Hale & Crow, Sterling". | face bottom | magnifier | side facing you | - | value |
| flask | 2 | cap_fault | The cap is crushed and sits crooked: it would never seal. | face top | normal | side facing you | - | condition |
| flask | 2 | dent | A dent in the metal foot. | face right | normal | side facing you | - | condition |
| flask | 2 | maker | Stamped underneath: "Summit Outfitters, 1931". | face bottom | magnifier | side facing you | - | value |
| flask | 2 | stitch_fault | The stitching along the top seam has burst, and the ends hang loose. | face front | normal | side facing you | - | condition |
| flask | 2 | tooling | Peaks and pines raised from the dark leather, with a brass star set low. | face front | insight | side facing you | - | value |
| flask | 3 | border | A star in a stitched-pattern frame, scrollwork above and below, all cut into the copper. | face front | insight | side facing you | - | value |
| flask | 3 | cap_fault | The cap is crushed and sits crooked: it would never seal. | face top | normal | side facing you | - | condition |
| flask | 3 | dent | A dent near the foot. | face right | normal | side facing you | - | condition |
| flask | 3 | maker | Struck underneath: "J. Ortega, 1924". | face bottom | magnifier | side facing you | - | value |
| flask | 4 | cap_fault | The cap is crushed and sits crooked: it would never seal. | face top | normal | side facing you | - | condition |
| flask | 4 | maker | Underneath: "Genune Leather, Japan". Neither genuine nor spelled so. | face bottom | magnifier | side facing you | - | authenticity |
| flask | 4 | stitch_fault | The stitching along the top seam has burst, and the ends hang loose. | face front | normal | side facing you | - | condition |
| flask | 4 | tell | The skull is printed flat and out of register, and the stitches are painted dashes. | face front | insight | side facing you | - | authenticity |
| jug | 0 | chip | A chip on the lip of the neck. | face front | normal | side facing you | - | condition |
| jug | 0 | craft | Small irregularities in the glaze. Quite consistent with older pottery. | face left | insight | side facing you | - | observation |
| jug | 0 | crown | A blue crown stamp: the mark of Red Wing Union Stoneware, Minnesota, 1906 to 1936. | face front | magnifier | side facing you | - | value |
| jug | 1 | chip | A chip on the lip of the neck. | face front | normal | side facing you | - | condition |
| jug | 1 | craft | That surface is remarkably uniform for a piece of this supposed age. | face left | insight | side facing you | - | observation |
| jug | 1 | crown | A blue crown stamp: the mark of Red Wing Union Stoneware, Minnesota, 1906 to 1936. | face front | magnifier | side facing you | - | value |
| jug | 1 | tell | The unglazed foot is too clean under a brown tea stain: a new jug made to look old. | face back | insight | side facing you | - | authenticity |
| jug | 2 | chip | A chip on the lip of the neck. | face front | normal | side facing you | - | condition |
| jug | 2 | craft | Small irregularities in the glaze. Quite consistent with older pottery. | face left | insight | side facing you | - | observation |
| jug | 2 | crown | The stamp says "Red Wings": the pottery was Red Wing. | face front | magnifier | side facing you | - | authenticity |
| jug | 3 | chip | A chip on the lip of the neck. | face front | normal | side facing you | - | condition |
| jug | 3 | craft | That surface is remarkably uniform for a piece of this supposed age. | face left | insight | side facing you | - | observation |
| jug | 3 | crown | A blue crown stamp: the mark of Red Wing Union Stoneware, Minnesota, 1906 to 1936. | face front | magnifier | side facing you | - | value |
| jug | 3 | tell | The glaze on the shoulder is bright white and perfectly even: modern glaze. | face back | insight | side facing you | - | authenticity |
| jug | 4 | chip | A chip on the lip of the neck. | face front | normal | side facing you | - | condition |
| jug | 4 | craft | Small irregularities in the glaze. Quite consistent with older pottery. | face left | insight | side facing you | - | observation |
| jug | 4 | crown | A ® beside the crown. Red Wing Union never marked it so; the sign wasn't used until 1946, after they stopped. | face front | magnifier | side facing you | - | authenticity |
| lantern | 0 | craft | The discoloration is concentrated around the burner. Consistent with years of use. | face front | insight | side facing you | - | observation |
| lantern | 0 | glass | The glass globe has a chip near the top. | face front | normal | side facing you | - | condition |
| lantern | 0 | stamp | Embossed on the tank: "Dietz No. 2 Blizzard". Collectors want these. | face back | magnifier | side facing you | - | value |
| lantern | 1 | craft | The finish looks aged, but there's remarkably little wear around the burner. | face front | insight | side facing you | - | observation |
| lantern | 1 | glass | The glass globe has a chip near the top. | face front | normal | side facing you | - | condition |
| lantern | 1 | stamp | Embossed on the tank: "Dietz No. 2 Blizzard". Collectors want these. | face back | magnifier | side facing you | - | value |
| lantern | 1 | tell | A row of spot welds where Dietz used rivets: a reproduction. | face right | insight | side facing you | - | authenticity |
| lantern | 2 | craft | The discoloration is concentrated around the burner. Consistent with years of use. | face front | insight | side facing you | - | observation |
| lantern | 2 | glass | The glass globe has a chip near the top. | face front | normal | side facing you | - | condition |
| lantern | 2 | stamp | "Deitz", not Dietz: a knock-off. | face back | magnifier | side facing you | - | authenticity |
| lantern | 3 | craft | The finish looks aged, but there's remarkably little wear around the burner. | face front | insight | side facing you | - | observation |
| lantern | 3 | glass | The glass globe has a chip near the top. | face front | normal | side facing you | - | condition |
| lantern | 3 | stamp | Embossed on the tank: "Dietz No. 2 Blizzard". Collectors want these. | face back | magnifier | side facing you | - | value |
| lantern | 3 | tell | The globe is plastic, not glass: it gives when you press it, and it's scratched all over. | face front | insight | side facing you | - | authenticity |
| lantern | 4 | craft | The discoloration is concentrated around the burner. Consistent with years of use. | face front | insight | side facing you | - | observation |
| lantern | 4 | glass | The glass globe has a chip near the top. | face front | normal | side facing you | - | condition |
| lantern | 4 | stamp | Small letters under the name: "REPRO". An honest reproduction, sold as old. | face back | magnifier | side facing you | - | authenticity |
| music_box | 0 | comb | The steel comb is missing two teeth: it plays, but not every note. | face top | normal | side facing you | wind it | condition |
| music_box | 0 | dedication | A little brass plate: "To Edward, Christmas 1931. E.H." | face back | magnifier | side facing you | - | story evidence |
| music_box | 0 | inlay | The flower inlay is real pearwood, cut by hand. | face front | insight | side facing you | - | value |
| music_box | 0 | mark | Struck into the wood underneath: "J. Lindqvist, Oslo 1904". A known maker. | face bottom | magnifier | side facing you | - | value |
| music_box | 1 | comb | The steel comb is missing two teeth: it plays, but not every note. | face top | normal | side facing you | wind it | condition |
| music_box | 1 | inlay | The flower inlay is real pearwood, cut by hand. | face front | insight | side facing you | - | value |
| music_box | 1 | mark | A printed paper label glued underneath, not a stamp struck into the wood: a modern copy. | face bottom | magnifier | side facing you | - | authenticity |
| music_box | 2 | comb | The steel comb is missing two teeth: it plays, but not every note. | face top | normal | side facing you | wind it | condition |
| music_box | 2 | inlay | The flower inlay is real pearwood, cut by hand. | face front | insight | side facing you | - | value |
| music_box | 2 | mark | It says "Lindquist". The maker spelled it Lindqvist, always. | face bottom | magnifier | side facing you | - | authenticity |
| music_box | 3 | comb | The steel comb is missing two teeth: it plays, but not every note. | face top | normal | side facing you | wind it | condition |
| music_box | 3 | inlay | The flower inlay is real pearwood, cut by hand. | face front | insight | side facing you | - | value |
| music_box | 3 | mark | Struck into the wood underneath: "J. Lindqvist, Oslo 1904". A known maker. | face bottom | magnifier | side facing you | - | value |
| music_box | 3 | tell | Under the lid: a stamped tin movement, not a steel comb. A cheap new box. | face top | insight | side facing you | wind it | authenticity |
| music_box | 4 | comb | The steel comb is missing two teeth: it plays, but not every note. | face top | normal | side facing you | wind it | condition |
| music_box | 4 | inlay | The flower inlay is real pearwood, cut by hand. | face front | insight | side facing you | - | value |
| music_box | 4 | mark | Struck into the wood underneath: "J. Lindqvist, Oslo 1904". A known maker. | face bottom | magnifier | side facing you | - | value |
| music_box | 4 | tell | Cross-head screws hold the back on. Lindqvist used slotted screws; these went in long after 1904. | face back | insight | side facing you | - | authenticity |
| pocket_watch | 0 | crystal | A hairline crack across the crystal. | face front | magnifier | side facing you | - | condition |
| pocket_watch | 0 | hallmark | Hallmarks on the back of the case: sterling silver, 1911. | face back | magnifier | side facing you | - | value |
| pocket_watch | 0 | serial | Stamped on the movement: No. 18472. | face back | magnifier | side facing you | - | story evidence |
| pocket_watch | 0 | winder | The winding crown turns smoothly: the movement runs. | face front | insight | side facing you | - | value |
| pocket_watch | 1 | crystal | A hairline crack across the crystal. | face front | magnifier | side facing you | - | condition |
| pocket_watch | 1 | hallmark | The hallmark stops at 925: no date, no assay mark, only a blur. And the case is light: gold-plated brass. | face back | magnifier | side facing you | - | authenticity |
| pocket_watch | 1 | winder | The winding crown turns smoothly: the movement runs. | face front | insight | side facing you | - | value |
| pocket_watch | 2 | crystal | A hairline crack across the crystal. | face front | magnifier | side facing you | - | condition |
| pocket_watch | 2 | hallmark | The hallmark reads 952, not 925: struck by someone who didn't know silver. | face back | magnifier | side facing you | - | authenticity |
| pocket_watch | 2 | winder | The winding crown turns smoothly: the movement runs. | face front | insight | side facing you | - | value |
| pocket_watch | 3 | crystal | A hairline crack across the crystal. | face front | magnifier | side facing you | - | condition |
| pocket_watch | 3 | hallmark | Hallmarks on the back of the case: sterling silver, 1911. | face back | magnifier | side facing you | - | value |
| pocket_watch | 3 | tell | The dial is printed paper glued behind the glass, not enamel: its edge is lifting. | face front | insight | side facing you | - | authenticity |
| pocket_watch | 3 | winder | The winding crown turns smoothly: the movement runs. | face front | insight | side facing you | - | value |
| pocket_watch | 4 | crystal | A hairline crack across the crystal. | face front | magnifier | side facing you | - | condition |
| pocket_watch | 4 | hallmark | Hallmarks on the back of the case: sterling silver, 1911. | face back | magnifier | side facing you | - | value |
| pocket_watch | 4 | tell | Two serial numbers that don't match: a 1911 case with a cheap pin-lever movement put in it. A marriage. | face back | combined | side facing you | - | authenticity |
| pocket_watch | 4 | winder | The winding crown turns smoothly: the movement runs. | face front | insight | side facing you | - | value |
| revolver | 0 | dent | The butt has been used to drive a nail or two. | face top | normal | side facing you | - | condition |
| revolver | 0 | maker | Along the barrel: "Whitmore Arms Hartford". | face top | magnifier | side facing you | - | value |
| revolver | 0 | serial | Serial 4127 on the frame, evenly struck. | face top | insight | side facing you | - | value |
| revolver | 1 | dent | A dent in the butt. | face top | normal | side facing you | - | condition |
| revolver | 1 | engraving | Floral scrolls cut into the frame, the lines clean to their tips. | face top | insight | side facing you | - | value |
| revolver | 1 | maker | On the barrel: "Whitmore Arms Co.". | face top | magnifier | side facing you | - | value |
| revolver | 2 | brand | "R-C" over a bar, burned into the grip, and a row of tally cuts above it. Someone's own. | face top | insight | side facing you | - | value |
| revolver | 2 | dent | A dent in the butt. | face top | normal | side facing you | - | condition |
| revolver | 2 | maker | On the barrel: "Whitmore Arms Co.", softened by years of holsters. | face top | magnifier | side facing you | - | value |
| revolver | 3 | dent | A knock at the foot of the grip. | face top | normal | side facing you | - | condition |
| revolver | 3 | maker | Inlaid in gold along the barrel: "Whitmore, 1 of 100". | face top | magnifier | side facing you | - | value |
| revolver | 3 | serial | Number 0042, inlaid to match: it belongs to the hundred. | face top | insight | side facing you | - | value |
| revolver | 4 | maker | Painted on the barrel: "Whitmoor Arms Co.". The maker was Whitmore. | face top | magnifier | side facing you | - | authenticity |
| revolver | 4 | serial | Serial number 0000. No gunmaker sold a number nought. | face top | insight | side facing you | - | authenticity |
| revolver | 4 | tell | The grip's grain runs in dead-straight, evenly spaced lines: printed plastic, not wood. | face top | insight | side facing you | - | authenticity |
| sheriff_badge | 0 | bent_fault | The top point is bent up out of true. | face top | normal | side facing you | - | condition |
| sheriff_badge | 0 | dent | A dent near one point. | face top | normal | side facing you | - | condition |
| sheriff_badge | 0 | lettering | "Larkin County, Sheriff, Montana", the title raised and the rest cut in. | face top | insight | side facing you | - | value |
| sheriff_badge | 0 | maker | Struck on the back: "Parrish Stamp Co., Denver". | face bottom | magnifier | side facing you | - | value |
| sheriff_badge | 0 | pin_fault | The pin on the back has sprung from its catch and is bent. | face bottom | normal | side facing you | - | condition |
| sheriff_badge | 1 | bent_fault | The top point is bent up out of true. | face top | normal | side facing you | - | condition |
| sheriff_badge | 1 | dent | A dent near one point. | face top | normal | side facing you | - | condition |
| sheriff_badge | 1 | lettering | "Larkin Co., Deputy Sheriff": brass, as the county saved its silver for the sheriff. | face top | insight | side facing you | - | value |
| sheriff_badge | 1 | maker | Struck on the back: "Parrish Stamp Co., Denver". | face bottom | magnifier | side facing you | - | value |
| sheriff_badge | 1 | pin_fault | The pin on the back has sprung from its catch and is bent. | face bottom | normal | side facing you | - | condition |
| sheriff_badge | 2 | bent_fault | The top point is bent up out of true. | face top | normal | side facing you | - | condition |
| sheriff_badge | 2 | dent | A dent near one point. | face top | normal | side facing you | - | condition |
| sheriff_badge | 2 | maker | Struck on the back: "J. Dubois, Smith, Helena 1884". | face bottom | magnifier | side facing you | - | value |
| sheriff_badge | 2 | pin_fault | The pin on the back has sprung from its catch and is bent. | face bottom | normal | side facing you | - | condition |
| sheriff_badge | 2 | territory | "Territory of Montana". It was a territory until 1889: the words and the date agree. | face top | insight | side facing you | - | value |
| sheriff_badge | 3 | bent_fault | The top point is bent up out of true. | face top | normal | side facing you | - | condition |
| sheriff_badge | 3 | dent | A dent near one point. | face top | normal | side facing you | - | condition |
| sheriff_badge | 3 | jubilee | "Peace Officers Jubilee, 1876-1926": a presentation piece, never a badge of office. | face top | insight | side facing you | - | value |
| sheriff_badge | 3 | maker | On the back: "Parrish Stamp Co., Denver 1926". | face bottom | magnifier | side facing you | - | value |
| sheriff_badge | 3 | pin_fault | The pin on the back has sprung from its catch and is bent. | face bottom | normal | side facing you | - | condition |
| sheriff_badge | 4 | bent_fault | The top point is bent up out of true. | face top | normal | side facing you | - | condition |
| sheriff_badge | 4 | maker | Stamped on the bare tin back: "Made in Occupied Japan". | face bottom | magnifier | side facing you | - | authenticity |
| sheriff_badge | 4 | pin_fault | The pin on the back has sprung from its catch and is bent. | face bottom | normal | side facing you | - | condition |
| sheriff_badge | 4 | tell | "State of Montana, Est. 1875". Montana wasn't a state until 1889. | face top | insight | side facing you | - | authenticity |
| snow_globe | 0 | craft | Look at the little brush marks. Someone painted that cabin by hand. | face front | insight | side facing you | - | observation |
| snow_globe | 0 | plate | The brass plate reads "Pinecrest 1952": made here in town, at the Pinecrest works. | face front | magnifier | side facing you | - | value |
| snow_globe | 0 | water | An air gap at the top of the dome: some water has leaked out. | face top | normal | side facing you | - | condition |
| snow_globe | 1 | craft | The colors are unusually uniform. I'd like a closer look at the finish. | face front | insight | side facing you | - | observation |
| snow_globe | 1 | plate | Not a brass plate at all: a thin printed paper sticker. | face front | magnifier | side facing you | - | authenticity |
| snow_globe | 1 | water | An air gap at the top of the dome: some water has leaked out. | face top | normal | side facing you | - | condition |
| snow_globe | 2 | craft | Look at the little brush marks. Someone painted that cabin by hand. | face front | insight | side facing you | - | observation |
| snow_globe | 2 | plate | The plate says 1925. Pinecrest wasn't founded until 1938. | face front | magnifier | side facing you | - | authenticity |
| snow_globe | 2 | water | An air gap at the top of the dome: some water has leaked out. | face top | normal | side facing you | - | condition |
| snow_globe | 3 | craft | The colors are unusually uniform. I'd like a closer look at the finish. | face front | insight | side facing you | - | observation |
| snow_globe | 3 | plate | The brass plate reads "Pinecrest 1952": made here in town, at the Pinecrest works. | face front | magnifier | side facing you | - | value |
| snow_globe | 3 | tell | The snow is metal glitter. Pinecrest globes used bone-white flakes. | face front | insight | side facing you | - | authenticity |
| snow_globe | 3 | water | An air gap at the top of the dome: some water has leaked out. | face top | normal | side facing you | - | condition |
| snow_globe | 4 | craft | The colors are unusually uniform. I'd like a closer look at the finish. | face front | insight | side facing you | - | observation |
| snow_globe | 4 | plate | The brass plate reads "Pinecrest 1952": made here in town, at the Pinecrest works. | face front | magnifier | side facing you | - | value |
| snow_globe | 4 | tell | A Woolworth's price sticker under the base, 49¢: a dime-store souvenir, not Pinecrest work. | face bottom | normal | side facing you | - | authenticity |
| snow_globe | 4 | water | An air gap at the top of the dome: some water has leaked out. | face top | normal | side facing you | - | condition |
| toy_car | 0 | litho | The paint is printed on the tin before it was folded: the pattern runs unbroken into the seams. Proper German tinwork. | face left | insight | side facing you | - | value |
| toy_car | 0 | mark | Printed on the tin underneath: "Brandt, Nürnberg". The Nuremberg toy works made the best tin toys in the world before the war. | face bottom | magnifier | side facing you | - | value |
| toy_car | 0 | spring | Wound up, the key just turns and turns: the mainspring is broken. It won't run. | face bottom | by ear | heard by winding | wind it | condition |
| toy_car | 1 | litho | The paint is printed on the tin before it was folded: the pattern runs unbroken into the seams. Proper German tinwork. | face left | insight | side facing you | - | value |
| toy_car | 1 | mark | Printed on the tin underneath: "Brandt, Nürnberg". The Nuremberg toy works made the best tin toys in the world before the war. | face bottom | magnifier | side facing you | - | value |
| toy_car | 1 | spring | Wound up, the key just turns and turns: the mainspring is broken. It won't run. | face bottom | by ear | heard by winding | wind it | condition |
| toy_car | 1 | tell | Cross-head screws hold the base on. The old German toy works folded tin tabs to close a car; never screws. | face bottom | insight | side facing you | - | authenticity |
| toy_car | 2 | litho | The paint is printed on the tin before it was folded: the pattern runs unbroken into the seams. Proper German tinwork. | face left | insight | side facing you | - | value |
| toy_car | 2 | mark | Printed on the tin underneath: "Brandt, Nürnberg". The Nuremberg toy works made the best tin toys in the world before the war. | face bottom | magnifier | side facing you | - | value |
| toy_car | 2 | spring | Wound up, the key just turns and turns: the mainspring is broken. It won't run. | face bottom | by ear | heard by winding | wind it | condition |
| toy_car | 2 | tell | A row of spot welds along the body: tin toys were folded and tabbed, not welded. A cheap new copy. | face left | insight | side facing you | - | authenticity |
| toy_car | 3 | litho | The paint is printed on the tin before it was folded: the pattern runs unbroken into the seams. Proper German tinwork. | face left | insight | side facing you | - | value |
| toy_car | 3 | mark | Printed on the tin underneath: "Brandt, Nürnberg". The Nuremberg toy works made the best tin toys in the world before the war. | face bottom | magnifier | side facing you | - | value |
| toy_car | 3 | spring | Wound up, the key just turns and turns: the mainspring is broken. It won't run. | face bottom | by ear | heard by winding | wind it | condition |
| toy_car | 3 | tell | The wear is painted on: even flat blotches of rust colour, not real rubbed-through tin. | face top | insight | side facing you | - | authenticity |
| toy_car | 4 | litho | The paint is printed on the tin before it was folded: the pattern runs unbroken into the seams. Proper German tinwork. | face left | insight | side facing you | - | value |
| toy_car | 4 | mark | Printed on the tin underneath: "Brandt, Nürnberg". The Nuremberg toy works made the best tin toys in the world before the war. | face bottom | magnifier | side facing you | - | value |
| toy_car | 4 | spring | Wound up, the key just turns and turns: the mainspring is broken. It won't run. | face bottom | by ear | heard by winding | wind it | condition |
| toy_car | 4 | tell | A moulding seam runs down the body: it isn't tin at all, it's painted plastic. | face right | insight | side facing you | - | authenticity |
