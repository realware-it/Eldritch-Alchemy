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
- Codex with Bestiary and Collection, specimen sacrifice and fusion.
- Expanded creature detail cards with lore, profile data and genetic traits; traits are descriptive in M001 and have no active slot/bonus system.
- Three-room presentation: Reactor, Summon and Synth. Summon hosts the Summoner and creature-creation interface; Synth hosts the Essence Refinery and reagent-refining interface only.
- Touch swipe and navigation buttons switch rooms; Codex, DEV and audio controls remain available in the main interface.
- DEV tools include adjustable Reactor X/Y world coordinates; any visible machine can be dragged to a new position, saved automatically, and retained between sessions.
- Room artwork: `assets/lab/bg_reactor.png`, `assets/lab/bg_summon.png` and `assets/lab/bg_synthesis.png`. Reactor uses `assets/lab/reactor.png`; Summon uses `assets/machines/synthesis_chamber.png`; Synth includes `assets/machines/essence_refinery.png` and `assets/machines/summoner.png`.

## Open on Windows

1. Install Godot 4.6 from https://godotengine.org/download/windows/.
2. Clone or download the `develop` branch.
3. In Godot Project Manager choose **Import**, then select `project.godot`.
4. Press **F5** to run the project.

## Save data

Game progress is stored locally in `user://eldritch_save.json`. Machine placement defaults are configured in `scripts/main.gd`; DEV TOOLS provides Reactor X/Y world coordinates and saves the layout to `user://machine_layout.cfg`.

## Validation status

The M001 economy, save/offline flow, specimen progression, Codex, effects and room-navigation shell are implemented in source but still require local Godot runtime testing. Validate save/load migration, offline completion, unlock progression, fusion consumption, creature detail cards, room swipe/navigation, background fitting, reactor coordinate placement, responsive layout and a complete progression loop before calling the vertical slice stable.

See `docs/GDD_M001.md` for the design baseline, `docs/TEST_CHECKLIST_M001.md` for the runtime test sequence, and `docs/ROOM_BACKGROUND_PROMPTS.md` for room background prompts.
