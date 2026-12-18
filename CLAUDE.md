# Notes for Claude

Anton designs and tests, Claude writes the code. Anton can't program and uses this project to learn how AI and code work, not to become a developer. Explain changes in short, plain German and tell him what he will see in the window.

## Rules
- Content lives in `data/teile.json`, rules in `scripts/daten.gd`, 3D stage and part builders in `scripts/monster.gd` (post filter `scripts/dunkel.gdshader`), UI in `scripts/main.gd`. Keep that split: new parts, numbers and synergies go into the JSON, never hard-coded.
- A new `form` needs a builder in `monster.gd` and an entry in `FORMEN`.
- Godot 4.7.2, GL Compatibility, everything built from primitive meshes in code (no external assets yet). Must run on Anton's laptop iGPU (Ryzen 5 7430U): keep lights few, no volumetric fog.
- Style: dark, Diablo / Halls of Torment: torchlight, fog, glow, grain. Anton rejected flat 2D shapes as boring. Dry, grim humour in texts. No cute generic fantasy.

## Before you say "done"
- `godot --headless --path . --import` once, then `godot --headless --path . -s res://tools/test_daten.gd` must print `FERTIG: 0 Fehler`.
- Screenshot: `MONSTER_SHOT=/tmp/x.png MONSTER_AUSWAHL='{"koerper":"glocke",...}' xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 1600x900`. `MONSTER_DATENBLICK=1` opens the data view.
