# Eldritch Alchemy

Lovecraftian incremental alchemy game built with Godot 4.6. Development branch: `develop`; `main` remains the stable branch.

## Current M001 gameplay

- Primordial Essence generation and Reactor upgrades.
- Autosave every 15 seconds and offline production capped at 8 hours.
- Essence Refinery with one refining job at a time:
  - Void Ichor — 350 Essence, 15 seconds.
  - Sepulchral Salts — 600 Essence, 20 seconds.
  - Astral Residue — 800 Essence, 30 seconds; unlocked after discovering Vhor'Keth.
- Synthesis Chamber with progressive discoveries:
  - Vhor'Keth is available from the beginning.
  - Omm'Raal unlocks after discovering Vhor'Keth.
  - Thul'Vess unlocks after discovering Omm'Raal.
- Specimen rarity, power, species-specific traits and permanent Forbidden Knowledge.
- Bestiary with three resonance slots unlocked after discovering Omm'Raal.
- Resonance bonuses to Essence production, refining speed and synthesis speed.
- Specimen fusion: consume three additional copies to increase a selected specimen's power by 5%, up to five times.
- Laboratory machines have fixed positions defined in code; they cannot be dragged during gameplay. Left-drag pans the view; mouse wheel zooms.

## Open on Windows

1. Install Godot 4.6 from https://godotengine.org/download/windows/.
2. Clone or download the `develop` branch.
3. In Godot Project Manager choose **Import**, then select `project.godot`.
4. Press **F5** to run the project.

## Save data

Game progress is stored locally in `user://eldritch_save.json`. Laboratory machine placement is code-defined and is not stored in a user layout file.

## Validation status

Features above are implemented in source, but the M001 vertical slice still requires local Godot runtime testing: save/load migration, offline completion, unlock progression, fusion consumption, resonance effects, balance and portrait layout.
