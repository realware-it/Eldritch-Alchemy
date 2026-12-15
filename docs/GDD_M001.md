# Eldritch Alchemy — M001: The First Experiment
Status: design baseline v0.1 (balance provisional). Scope locked until vertical slice is playable.

## Core loop
Idle reactor generates Primordial Essence -> one refinery converts essence to ingredients -> known recipes synthesize species -> higher-tier summons consume explicitly selected specimens from the previous tier -> each new specimen rolls an individual rarity, power and trait -> Bestiary records permanent discoveries and detailed creature lore -> Collection manages limited specimen storage and fusion.

## Goal / acceptance
Discover Vhor'Keth, Omm'Raal, Thul'Vess; obtain at least one Rare-or-better specimen; reactor level >=10; save/load and capped offline production work. Aim for 60–120 minutes across sessions, subject to playtesting.

## Resources
Primordial Essence: passive currency.
Void Ichor: 350 Essence, 15 seconds, 1 unit.
Sepulchral Salts: 600 Essence, 20 seconds, 1 unit.
Astral Residue: 800 Essence, 30 seconds, 1 unit.
Forbidden Knowledge: earned once per first discovery (10 / 15 / 25); spendable to expand specimen storage.

## Reactor economy
Production P(L)=5*1.18^(L-1) Essence/sec.
Upgrade cost C(L)=ceil(25*1.35^(L-1)) Essence.
Offline cap: 8 hours; autosave: 15 sec.
M001-B currently calls this the Extractor; naming must be unified when integrating the reactor sprite.

## Refining
One job at a time. Offline completion of an existing job; no automatic queue.

## Recipes
R-001 Vhor'Keth: 2 Ichor + 1 Salts; 30 sec; base power 12.
R-002 Omm'Raal: 2 Residue + 1 Ichor; 45 sec; base power 28.
R-003 Thul'Vess: 2 Salts + 2 Residue; 60 sec; base power 65.
Recipe determines species; specimen attributes vary. Refining ingredient Essence costs respectively 350, 600, 800.

## Rarity
Common 65% (x1.0), Uncommon 25% (x1.25), Rare 9% (x1.6), Legendary 1% (x2.2).
Power = round(base_power * rarity_multiplier * uniform(0.95,1.05)).
Trait rolled from a small species-specific pool.
Specimens need persistent unique IDs and data that can later support combat, without implementing combat now.

## Specimen storage, sacrifice and fusion
Each discovered species starts with 3 specimen storage slots. Storage can be expanded independently for each species up to 6 slots. The first, second and third extra slots cost 10, 20 and 30 Forbidden Knowledge respectively.
Vhor'Keth has no specimen sacrifice requirement. Summoning Omm'Raal consumes 1 explicitly selected Vhor'Keth. Summoning Thul'Vess consumes 2 explicitly selected Omm'Raal. Reagents are also consumed as specified by the recipe.
The player must select the exact specimens to sacrifice in the Bestiary before the synthesis begins. Discoveries are permanent records and remain unlocked even after all specimens of that species are consumed.
Fusion consumes 2 explicitly selected duplicates of the same species to increase a retained target specimen's power by 5%; max five fusions per target. This keeps the target plus two duplicates within the initial three storage slots.
## Forbidden Codex interface
The CODEX button opens one Codex with two internal pages:
- Bestiary: permanent species discovery records. Tapping a discovered species opens an expanded detail card with its illustration, lore, profile statistics and known genetic traits. A species entry remains visible after every specimen has been sacrificed; undiscovered entries are shown as unknown.
- Collection: owned specimens, per-species storage capacity, storage expansion, specimen selection and fusion.
Summon sacrifice selection is a temporary selection mode opened from the synthesis recipe. It lists owned specimens and requires explicit confirmation.
Traits are species-specific descriptive characteristics in M001; they do not currently activate passive bonuses. Void Attunement is a descriptive genetic characteristic. Trait effects and any future progression system built around genetic traits are deferred for a separate redesign.

## Discovery
First Vhor'Keth: +10 Knowledge; unlock Astral Residue and Omm'Raal.
First Omm'Raal: +15 Knowledge; unlock Thul'Vess.
First Thul'Vess: +25 Knowledge.
No Knowledge for duplicates.

## Deferred
PvE/PvP/ranked, combat stats, relics, prestige, additional substances/species, genetic trees, expeditions and storefront systems. No implementation in M001.

## Milestones
M001-A: isometric lab scaffold, camera, machine selection and code-defined machine positions (implemented; runtime validation pending). DEV coordinate controls allow precise placement and persist the machine layout in a local configuration file.
M001-B: idle economy, autosave and capped offline progress (implemented; runtime validation pending).
M001-C: three reagents, sequential refining and progressive unlocks (implemented; runtime validation pending).
M001-D: three species, rarity rolls, species-specific traits and discovery rewards (implemented; runtime validation pending).
M001-E: Bestiary, Collection, descriptive genetic traits and specimen fusion (implemented; runtime validation pending).
M001-F: visual effects, audio, responsive mobile layout, balance, regression tests and stable vertical slice (in progress). The simulation clock advances in 5-second steps, shown by a framed occult-pink progress bar. Economy jobs still advance by elapsed seconds, preserving their intended durations. The presentation is being reorganized into a compact horizontal room viewport above the persistent lower interface. The three-room navigation is implemented in source: Reactor, Summon and Synth. Summon contains the Summoner and all creature-creation controls; Synth contains only the Essence Refinery and reagent-refining controls. Left/right touch swipes and room buttons navigate between rooms; Codex, DEV and audio controls sit below the tick bar. Room-specific backgrounds are wired to bg_reactor.png, bg_summon.png and bg_synthesis.png; Reactor and Summon machine artwork are assigned to their matching rooms. Runtime validation is pending.

## Open validation
Reactor cost curve versus ingredient throughput; refining bottleneck; synthesis wait; rarity distribution; actual playtime; portrait UX; no claims of validated gameplay before Godot tests. At the current upgrade curve, a player who spends only on Reactor upgrades reaches level 10 in roughly 1.5 minutes before tick rounding; level 10 is therefore only a minimum acceptance check, not a meaningful long-term goal. Validate the combined upgrade-and-reagent path in a fresh run before changing the curve.
## M001-F visual development plan

### Implemented in current pass
- First-discovery reveal card: removed the opaque portrait panel so creature PNG transparency is visible; enlarged the card and portrait stage while preserving the existing text layout. Source implementation complete; visual fit awaits Godot runtime verification.
- Machine shader activity effects: a slow reactor pulse, refinery scan motion, synthesis-chamber liquid shimmer and Summoner rune shimmer, activated only for the corresponding machine state.
- Horizontal laboratory viewport with a persistent lower information/menu area; four-room navigation shell and DEV X/Y positioning controls for the reactor and direct drag repositioning for every visible machine are implemented in source, pending Godot runtime verification.
- Machine artwork and identifiers are aligned: Reactor, Extractor, SynthesisChamber and Summoner.
- Machine sprite heights are independently configurable in `scripts/laboratory.gd`; current targets are 276 / 190 / 205 / 220 px.
- The Open Codex button has 12 px side margins, 8 px top margin and 12 px bottom margin.
- Procedurally generated contextual SFX for clicks/events: start, refining completion, synthesis completion, discovery, upgrade and error feedback. No extra audio downloads required.
- Audio settings popup with independent music/effects volume and effects/music enable toggles.
- Refinery progress bar with reagent-specific colors: Void Ichor crimson, Sepulchral Salts amethyst, Astral Residue cyan.
- Synthesis Chamber progress bar with remaining-time label.
- Completion particle bursts at the Refinery and Synthesis Chamber, tinted to match the refined reagent or synthesized species.

### Visual improvements
1. **Machine activity states — implemented:** Reactor has a continuous green activity glow; Refinery glows crimson while refining; Synthesis Chamber glows violet while synthesizing. Refinery and synthesis completion trigger a short colored flash. The Summoner becomes active only while a creature synthesis is running.
2. Refining feedback: reagent-colored particles and a small reagent icon/count animation.
3. Synthesis sequence: pulsing chamber, rotating runes and a short specimen reveal animation with rarity-colored frame.
- Every synthesis presents a specimen reveal card, including duplicate specimens; first discoveries retain their special Knowledge reward banner. Card frame and rarity text use Common/Uncommon/Rare/Legendary colors, with stronger presentation for Legendary.
- Original creature artwork is integrated into reveal cards and permanent Bestiary records; tapping a discovered species opens its expanded lore/profile card. Species icons appear in Collection and sacrifice/fusion selection lists.
- The reveal card uses the occult frame, a species-tinted ritual circle and atlas-cropped green/purple particle sprites for its burst effect.
4. Resource HUD: compact animated Essence counter, reagent inventory chips and clear affordability states on recipe buttons.
5. Laboratory atmosphere: subtle ambient particles, animated emissive details and restrained parallax/depth layers that preserve the continuous floor.

### Development roadmap after M001-F
- F1 — Interaction readability: progress bars, machine states, button feedback and error states.
- F2 — Motion and sound: machine animations, refining/synthesis effects, UI transitions and restrained audio cues.
- F3 — Visual hierarchy: resource HUD, machine panel consistency, rarity presentation and responsive portrait layout.
- F4 — Economy validation: costs, production/refining throughput, synthesis pacing, offline completion and save/load regression.
- F5 — Vertical-slice checkpoint: test all three species, rarity rolls, expanded Bestiary detail cards, window sizing and a complete 60–120 minute progression loop.
- M002 — Research and temporal calibration:
  - Activate the Summoner as a Forbidden Knowledge/research system only after the M001 slice is stable.
  - Add a Chronal Calibration research branch: upgrades can shorten the 5-second simulation interval. Keep the tick clock and its progress indicator synchronized, and preserve real-time economy rates across production, refining and synthesis.

Implementation rule: each milestone must remain playable; do not introduce combat, prestige, expeditions or extra currencies before the M001 vertical slice is validated.


### Room responsibility correction — 2026-12-15
- SUMMON: the Summoner machine owns the creature recipe list, specimen requirements, summon progress and synthesis completion effects.
- SYNTH: the Synthesis Chamber owns only raw-essence refining, reagent inventory and refining progress. Creature recipes are not shown in this room.
- Source and documentation updated; verify both machine panels and their effects in Godot after pulling.
