# M001 — Manual Runtime Test Checklist

Use this checklist in Godot 4.6 after pulling the latest `develop` branch. Record the first failing step and the exact Godot error/output; do not continue past a blocking failure.

## 1. Launch and presentation
- [ ] Project opens and runs with F5 without parse errors or missing-resource errors.
- [ ] Header, tick bar and tick counter are readable at the normal desktop window size.
- [ ] Resize the window and check that the room viewport and lower controls remain usable.
- [ ] Check the portrait-sized window (minimum 360 × 640) for clipped or inaccessible controls.
- [ ] Room buttons navigate to Reactor, Summon and Synth.
- [ ] Selecting the Summoner in SUMMON shows Vhor'Keth, Omm'Raal and Thul'Vess recipe choices and summon progress.
- [ ] Selecting the Synthesis Chamber in SYNTH shows only reagent refining controls; no creature recipe buttons or specimen summon controls appear.
- [ ] Horizontal swipe navigates rooms when started on empty background.
- [ ] Each visible machine can be selected and dragged; its position is saved after release.
- [ ] Leave and re-enter a room: machine positions remain correct.
- [ ] Close and relaunch: saved machine positions remain correct.

## 2. Reactor and economy
- [ ] New save starts at Reactor level 1 and 5 Essence/sec.
- [ ] Essence increases continuously and the tick counter advances to 5 seconds.
- [ ] Reactor upgrade costs 25 Essence at level 1 and increases production.
- [ ] DEV speed controls do not permanently alter normal progression.
- [ ] Save, close, relaunch: Essence and Reactor level are restored.
- [ ] Offline production is granted on return and never exceeds the 8-hour cap.

## 3. Refinery
- [ ] Void Ichor costs 350 Essence and takes 15 seconds.
- [ ] Sepulchral Salts costs 600 Essence and takes 20 seconds.
- [ ] Only one refining job can run at a time.
- [ ] Progress bar, remaining time and reagent inventory update correctly.
- [ ] A running refining job completes after closing and reopening the game.
- [ ] Astral Residue remains locked until the first Vhor'Keth discovery.

## 4. Synthesis and discoveries
- [ ] Vhor'Keth requires 2 Void Ichor + 1 Sepulchral Salts and takes 30 seconds.
- [ ] First Vhor'Keth discovery grants 10 Forbidden Knowledge and unlocks Omm'Raal and Astral Residue.
- [ ] Omm'Raal requires 2 Astral Residue + 1 Void Ichor, takes 45 seconds and consumes exactly 1 selected Vhor'Keth.
- [ ] First Omm'Raal discovery grants 15 Knowledge and unlocks Thul'Vess.
- [ ] Thul'Vess requires 2 Sepulchral Salts + 2 Astral Residue, takes 60 seconds and consumes exactly 2 selected Omm'Raal.
- [ ] Each synthesis creates one specimen with rarity, power and a species-valid trait.
- [ ] First Thul'Vess discovery grants 25 Knowledge; duplicate discoveries grant no Knowledge.
- [ ] Synthesis progress and reveal card display the correct species and rarity.
- [ ] First-discovery reveal card is larger, creature artwork has no opaque rectangular backing, and transparent PNG edges blend into the occult frame.

## 5. Codex, storage and creature detail cards
- [ ] Codex opens and its Bestiary and Collection pages work.
- [ ] Tapping a discovered species in Bestiary opens its expanded detail card.
- [ ] Detail card shows the correct illustration, name, lore, base profile, best recorded power and genetic traits.
- [ ] Detail card closes cleanly and returns to the Bestiary without losing the current page.
- [ ] First discoveries remain recorded even after specimens are consumed.
- [ ] Each discovered species starts with 3 storage slots.
- [ ] Storage expansion costs 10, 20 and 30 Knowledge for slots 4, 5 and 6.
- [ ] A full species inventory prevents further synthesis until space is available.
- [ ] Fusion consumes exactly 2 eligible same-species duplicates and adds 5% power to the retained target.
- [ ] Fusion cannot exceed 5 upgrades per target.

## 6. Audio, effects and final regression
- [ ] Music settings independently control music and sound effects.
- [ ] Click, select, refine, synthesis, discovery, upgrade and error SFX play at sensible volume.
- [ ] Reactor shows production activity; Synthesis Chamber shows refining activity in SYNTH; Summoner shows creature-synthesis activity in SUMMON.
- [ ] Completion effects appear at the correct machine.
- [ ] No machine or particle effect causes a visible performance drop.
- [ ] Complete a fresh progression run through all three species and record elapsed play time.
- [ ] Check the save again after a full run and after one offline return.

## Report format

For each failure, send:
1. Checklist section and step.
2. What you expected.
3. What happened instead.
4. Full Godot error text, if any.
5. Screenshot only when it helps show a layout or visual issue.

Do not use the DEV toolbox for the fresh-progression timing test; use it only for isolated feature checks.
