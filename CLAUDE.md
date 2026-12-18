# Notes for Claude

Anton designs and tests, Claude writes the code. Anton can't program and uses this project to learn how AI and code work, not to become a developer. Explain changes in short, plain German and tell him what he will see in the window.

## Rules
- Content lives in `data/teile.json`, rules in `scripts/daten.gd`, drawing in `scripts/monster.gd`, UI in `scripts/main.gd`. Keep that split: new parts, numbers and synergies go into the JSON, never hard-coded.
- A new `form` needs a drawing in `monster.gd` and an entry in `FORMEN`.
- Godot 4.7.2, GL Compatibility, everything drawn from code (no external assets yet).
- Style: dark, Diablo / Halls of Torment. Dry, grim humour in texts. No cute generic fantasy.

## Before you say "done"
- `godot --headless --path . --import` once, then `godot --headless --path . -s res://tools/test_daten.gd` must print `FERTIG: 0 Fehler`.
- Screenshot: `MONSTER_SHOT=/tmp/x.png MONSTER_AUSWAHL='{"koerper":"glocke",...}' xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 1600x900`. `MONSTER_DATENBLICK=1` opens the data view.
