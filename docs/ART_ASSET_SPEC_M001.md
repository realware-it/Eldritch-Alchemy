# M001 art production specification

## Canonical style
Approved reference: user's Primordial Reactor pixel art, isolated gothic-industrial isometric machine with cyan-glowing vessel and tentacled specimen, dark metal, pipes, purple accents. Preserve original master PNG with true alpha (user cleaned in Paint.NET).

## Required assets only
1. Primordial Reactor — approved visual; original PNG to be integrated.
2. Essence Refinery — three glass distillation vessels, copper coils, dark industrial metal; 2/3 reactor height.
3. Synthesis Chamber — occult industrial vessel; same visual scale and projection.
4. Repeatable isometric floor tile(s) — only after machinery alignment test.
5. Three bestiary portraits — after synthesis implementation.

## Export
Individual machines: PNG RGBA with true alpha, square 1:1 source canvas, whole machine visible with margins; no fake checkerboard. Retain high-resolution master. Consistent 2:1 isometric projection, pixel density, light direction, contrast. Godot nearest-neighbor filtering. Origin at center of machine footprint, not center of full canvas. Sprite display dimensions determined after integration, not from source canvas.

## Target layout
Mobile portrait 9:16, reference 720x1280. Current Godot prototype remains landscape 1280x720; mobile layout conversion is pending and should be tested separately.

## Planned paths
assets/machines/primordial_reactor.png
assets/machines/essence_refinery.png
assets/machines/synthesis_chamber.png
assets/tiles/lab_floor.png
assets/creatures/vhor_keth.png
assets/creatures/omm_raal.png
assets/creatures/thul_vess.png

These paths are targets, not evidence that files have been uploaded.
