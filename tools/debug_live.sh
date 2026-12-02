#!/usr/bin/env bash
# Plays every antique through its repairs live, one after another, in the game window (tests/debug_play.gd): each sound
# (needs nothing: cleaned and tried) and each worn (needs everything), the damaged variants, and every frontier piece with all its faults.
#   bash tools/debug_live.sh            (GODOT=path/to/Godot_..._win64.exe if it isn't the default)
cd "$(dirname "$0")/.." || exit 2
G="${GODOT:-C:/Users/Themo/Documents/godot43/Godot_v4.3-stable_win64.exe}"
rm -rf build/play
for k in music_box pocket_watch compass toy_car lantern candlestick_phone camera snow_globe dog_bank carved_bear duck_decoy jug; do
  for n in none all; do echo "$k:0:$n"; done
done > build/play_list.txt
printf '%s\n' toy_car:0:broken camera:0:holed snow_globe:0:leak >> build/play_list.txt
for id in buckle_silver_eagle buckle_brass_longhorn canteen_ranchers canteen_military_surplus flask_longhorn_leather flask_silver_gentleman \
          badge_county_sheriff badge_frontier_marshal revolver_frontier_standard; do echo "frontier:$id" >> build/play_list.txt; done
while read -r spec; do
  NO_CAPTURE=1 timeout 300 "$G" --path . --resolution 1280x720 -s tests/debug_play.gd -- "$spec" > "build/play_$(echo $spec | tr ':' '_').log" 2>&1
  d="build/play/$(echo $spec | tr ':' '_')"
  echo "$spec  steps: $(grep -c 'frames' "$d/log.txt" 2>/dev/null)  $(grep -E '!|repaired' "$d/log.txt" 2>/dev/null | tr '\n' ' ')" | tee -a build/play_summary.txt
done < build/play_list.txt
