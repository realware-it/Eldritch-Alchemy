# Eldritch Alchemy

Lovecraftian incremental alchemy game. **M001-B — Idle Economy**.

## First playable foundation
- Modular isometric pixel-inspired laboratory, rendered procedurally by Godot (temporary art).
- Selectable Primordial Reactor, Essence Extractor, Containment Tank and Research Desk.
- Pan with left mouse drag, zoom with mouse wheel; select machines via sidebar or the scene.
- Context panel and disabled buttons for upcoming milestones.

## Open on Windows
1. Install Godot **4.3 or newer** from https://godotengine.org/download/windows/.
2. Clone this repository or download the `develop` branch as ZIP.
3. In Godot Project Manager choose **Import**, then select `project.godot`.
4. Press **F6** on `scenes/main.tscn` or **F5** to run the project.

**This is M001-A only:** economy, synthesis, persistence and final sprites are NOT implemented yet. The isometric scene is made from replaceable procedural placeholders, not the final illustrated reference art.

## Workflow
`main` stays stable; M001 work is submitted to `develop`. Next: M001-B — Idle Economy.

## M001-B economy
- Essence production begins at 5 per second.
- Extractor upgrades increase production by 18%; costs grow by 35%.
- Essence, upgrade level and lifetime earnings autosave every 15 seconds to `user://eldritch_save.json`.
- Offline income is credited on next launch, capped at 8 hours.
- Upgrade button activates when enough essence is available.
- Synthesis, creature cards and final pixel-art assets remain future milestones.

## Test checklist
1. Run F5; essence counter should increase continuously.
2. After 5 seconds, buy the first extractor upgrade (cost 25).
3. Verify production changes from 5.0 to 5.9 per second.
4. Close the game, wait at least 30 seconds and relaunch.
5. Verify the extractor level is preserved and offline essence was credited.

**Note:** Changes were committed to GitHub, but Godot runtime validation must be performed locally.
