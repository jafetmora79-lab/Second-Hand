# Gameplay and visual polish pass

- **Shop:** the displays start empty and hold only your own stock. The loose brass post beside the register (the inner of two
  rail posts at the right arm's end, `scripts/shop.gd`) is gone; the outer one, which ends the glass rail, stays.
- **Workbench:** stations `COUNTER`, `TO_BENCH`, `BENCH`, `TO_COUNTER` (`main.station()`); the walk takes 0.45 s along the same
  path; the button shows whenever the bench can be reached and nobody is talking.
- **Speech:** Space, Enter or a click finishes the line, turns the page, then dismisses it. Buttons and choices stay.
- **Screen:** `shop_ui._arbitrate()` gives a held page (catalogue, ledger, day's accounts) the screen to itself. The controls
  strip is gone; a small hint shows only for lids and keys. Controls are listed in the menus.
- **Notes and catalogue:** readable sizes (`UiStyle.read_label`), one heading per finding, scrolling when long.
- **Magnifying glass:** pixel art (`tools/make_loupe.py`) over a 1.5x to 2x view of what lies under it. Inactive pointer: a
  small square sight.
- **Expert Insight (V):** picks out one visible detail and says what it makes you think.
- **Tutorial:** first customer, one step at a time, each moving on when done; skippable; remembered in `user://settings.cfg`.
- **Menus** (`scripts/menus.gd`): main (Continue, New game, Settings, Controls, Credits, Quit on desktop) and pause (Esc).
- **Loading picture:** rendered at 4K (`tests/title_shot.gd`) and scaled down by `tools/make_web_shell.py`.

## Saving

The save holds a morning. "Save game" works until the day is under way; after that the pause menu says why not, and the week
saves itself at closing as before. Leaving mid-day loses that day.

## Replacing the cash register

Replace `assets/shop/cash_register.glb`. `shop.ring_up()` looks for nodes named `Drawer` (slides toward -x) and `Crank`
(turns about z), and writes the amount at a node named `PriceDisplay` if there is one (else at the current window's place).
Separate key nodes aren't animated yet.

## Checks

Headless `tests/menus.gd` with the earlier headless tests.
