# Eldritch Alchemy

Godot 4 isometric pixel-art eldritch incremental game.

## M001-A — Laboratory Foundation

First interactive **prototype**. Four modular, selectable machines (reactor, extractor, containment, research), programmatic isometric tiles, contextual inspector, navigation, pan and zoom. The game artwork is placeholder geometry; original pixel-art sprites will replace it in a later art milestone. No economy, synthesis or save system yet.

### Windows quick start

1. Install the official Godot 4.x Standard editor (Godot 4.3+).
2. Clone this repository and check out `feature/m001-a-isometric-lab` (or `develop` after review/merge).
3. In Godot Project Manager select Import and choose `project.godot`.
4. Press F5 to run. Left-click machines, right-drag to move the view, mouse wheel to zoom.

### Milestones

- M001-A: Isometric Laboratory (this prototype)
- M001-B: Idle resources, upgrades and autosave
- M001-C: Alchemical synthesis and first specimens
- M001-D: Bestiary and monster cards
- M001-E: Offline progress, polish, balancing

### Files

- `scenes/main.tscn`: entry scene.
- `scripts/main.gd`: isometric geometry, rendering, UI and interaction.
- `project.godot`: Godot project settings.

No binary assets are required for M001-A.
