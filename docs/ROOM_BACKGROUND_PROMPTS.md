# Eldritch Alchemy — Room Background Prompts

## Shared art direction

Use these constraints for all room backgrounds so the four spaces feel like one connected facility:

- Landscape 16:9 composition, designed for a wide horizontal game viewport.
- Dark Lovecraftian alchemy laboratory in detailed pixel art; crisp pixel clusters, controlled texture density, no painterly or photorealistic rendering.
- Gothic-industrial architecture, aged stone and dark iron, brass/copper trims, glass conduits, subtle occult engravings.
- The rooms are different parts of the same building: same camera height, same perspective, same floor material family, same architectural scale and lighting language.
- Keep the central and lower-middle floor area relatively open because separate machine sprites will be placed in Godot on top of the background.
- Background only: do not draw machines, reactor, tanks, workbenches, characters, creatures, furniture that blocks the floor, UI, text, logos, frames or interface panels.
- No checkerboard transparency, no fake transparency grid, no borders, no vignette that hides the corners.
- Strong readable silhouettes and restrained emissive accents. The room must remain legible behind UI and machine sprites.

Recommended output: 16:9 PNG, ideally 1920x1080 or 1600x900. Keep the floor and wall horizon in a consistent position across all rooms.

## 02 — Synthesis Chamber

**Filename:** `assets/lab/bg_synthesis.png`

**Prompt:**

A wide horizontal 16:9 environment background for a Lovecraftian alchemy incremental game, rendered entirely in high-quality detailed pixel art. The interior of a dedicated gothic-industrial synthesis laboratory, clearly part of the same ancient alchemical facility as a neighboring reactor room. Broad dark stone floor with subtle worn tile variation, consistent floor plane and camera perspective, tall ribbed stone walls, iron arches, copper pipes running along the walls, restrained violet and muted cyan occult illumination, a few recessed glass conduits and engraved alchemical wall sigils. The room should feel precise, clinical and mysterious, built for combining strange substances. Leave the central floor and lower-middle area completely open and unobstructed for separately placed game machines. Architectural depth at the sides and rear wall, but no large objects on the floor. Cohesive dark palette of charcoal stone, aged bronze, desaturated purple and faint teal light. Crisp pixel clusters, clean readable pixel-art edges, sophisticated game environment background, consistent orthographic/isometric-inspired game camera, no perspective distortion.

**Negative prompt:**

reactor, machine, synthesis tank, refinery, laboratory equipment, furniture, table, desk, shelves in foreground, character, creature, person, text, letters, logo, UI, buttons, border, frame, checkerboard, transparency grid, photorealism, 3D render, smooth vector art, blurry pixels, excessive neon, bright rainbow colors, cluttered floor, objects blocking center.

## 03 — Summoning Room

**Filename:** `assets/lab/bg_summoning.png`

**Prompt:**

A wide horizontal 16:9 environment background for a dark Lovecraftian alchemy game, entirely in richly detailed pixel art. A solemn occult summoning chamber inside the same gothic-industrial alchemical facility: broad dark stone floor, same camera height and floor perspective as the other rooms, tall gothic masonry walls, heavy iron ribs, aged brass inlays and discreet copper conduits integrated into the architecture. A large ancient ritual circle is engraved directly into the floor, centered but subtle and low-contrast enough that separate game objects can be placed over it; intricate concentric runes, geometric occult markings and faint muted crimson-violet and sickly emerald illumination. Wall-mounted candles and small recessed braziers provide restrained atmospheric light, with faint drifting dust motes. The room feels ceremonial, ominous and ancient, not like a fantasy dungeon or cave. Keep the central floor plane open and unobstructed; no altar, no pedestal, no machines, no creatures. Same visual identity, scale and architecture as the neighboring alchemy laboratory, crisp high-quality pixel-art background, 16:9 landscape.

**Negative prompt:**

reactor, machinery, tanks, workbench, altar, pedestal, throne, character, monster, cultist, person, text, letters, logo, UI, buttons, border, frame, checkerboard, transparency grid, photorealism, 3D render, smooth vector art, blurry pixels, excessive neon, rainbow colors, cluttered floor, props blocking ritual circle.

## 04 — Workshop

**Filename:** `assets/lab/bg_workshop.png`

**Prompt:**

A wide horizontal 16:9 environment background for a dark Lovecraftian alchemy incremental game, entirely in detailed high-quality pixel art. A practical machinery workshop wing connected to the same gothic-industrial alchemy facility: broad dark stone floor with subtle worn tile pattern, identical camera height and perspective to the reactor and synthesis rooms, tall stone walls reinforced with dark iron beams, aged brass pipework, wall-mounted valves, cable conduits and small recessed shelves built into the far walls. Add architectural wall details suggesting maintenance and engineering, with a few dim amber work lights and restrained green-violet occult glow from narrow wall conduits. Keep the center and lower-middle floor area wide, empty and unobstructed for separate machine sprites such as a refinery and a research apparatus. The room should feel functional, spacious and believable, not cluttered, not a cave, not a generic dungeon. Cohesive palette: charcoal, dark slate, aged bronze, muted green and subtle magenta accents. Crisp pixel clusters, readable pixel-art silhouettes, consistent game environment art, 16:9 landscape.

**Negative prompt:**

reactor, synthesis tank, refinery machine, grimoire, workbench in foreground, large machinery, character, creature, person, text, letters, logo, UI, buttons, border, frame, checkerboard, transparency grid, photorealism, 3D render, smooth vector art, blurry pixels, excessive neon, rainbow colors, cluttered floor, objects blocking center.

## Integration notes

- Keep the current Reactor background as `assets/lab/bg_lab.png`.
- Save the three new images using the exact filenames above.
- The code already attempts to load each room-specific path and falls back to `bg_lab.png` if an image is missing.
- Generate all three with the same model, pixel-art preset and aspect ratio. If the generator supports a reference image, use the existing `bg_lab.png` as the style/composition reference, not as a layout to copy literally.
