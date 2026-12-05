# Top-Down Implementation Guide

The game has three chapters in order: **Village → Forest → Lightkeeper’s Ruins**. Each chapter is a separate map. Once Aren enters the next map, the previous one is closed. Build Aren and the enemies first, tune combat with the new sprites, then build the maps with simple shapes. Produce the final environment art last.

## 1. Aren and enemy sprites

**Recommended tools and model:** ImageGen for art drafts, GPT-6.2-sol for preparing and importing sheets in Godot.

- [x] Start with Aren. Use his current look as the design reference and target roughly **70% of his current visible height** at equivalent camera framing. Measure the visible character from feet to head, excluding transparent padding.
- [x] Try a few boxy, slightly cute pixel-art silhouettes. Check that Aren’s outfit, lantern, and sword still read at gameplay size. Get the user’s approval on the look and scale before making the full animation set.
- [x] Generate Thornbound next for the first fight preview. Then generate the moth, golem, and Vaela using their current designs and relative sizes as references.
- [x] Import the sheets with crisp pixel filtering and consistent foot positions. Connect walk, attack, and other animation states to existing game events.

## 2. Combat preview and tuning

**Recommended model:** GPT-6.2-sol for sprite integration and routine tuning. Use GPT-6.2-astra if collisions, aiming, or animation timing affect several systems at once.

- [x] Put Aren and a Thornbound in a small test area with a plain floor. Offer this as the first game-window review.
- [x] Keep movement, mouse aim, sword, Light Shot, Lantern Pulse, and their existing rules and sounds. Fit hitboxes and projectile origins to the new sprites. Keep the enemy roster and signature behaviors.
- [x] Check that Aren’s feet determine where he stands and that attacks line up with what the player sees. Add each remaining enemy to the test area and check that its wind-up and danger area are readable at the new scale.
- [x] Run headless checks for attacks, damage, cooldowns, drops, and enemy behavior. Wait for the user’s visual feedback before finalizing the scale and animations.

## 3. Chapter 2 — Forest

The Village is approved. Start from the existing west-to-east Forest in **Forest Preview** or enter it through the Village border fight. Use the [Story Guide](STORY_GUIDE.md#chapter-2--forest) for the story beats and the [Asset List](ASSET_LIST.md#forest-production-list) for the art checklist.

- [x] **Route and atmosphere.** The long, winding trail has seven encounter clearings, trees and undergrowth, and light that grows darker and mistier toward the Ruins. The entry and exit trails are visible past the collision boundaries.
- [x] **Encounters and rewards.** Fights gate the outpost record, Lantern Tonic, Bramble Brew, Speed Tonic, Lightkeeper seal, signed order, and Ruins entry in that order. The existing enemies, recipes, and drops are wired up.
- [x] **Dress the Village-side entrance.** Place weathered fences, old house foundations, scattered timber and masonry, and a broken route marker. Keep the trail and first clearing open.
- [x] **Build the collapsed outpost.** Add broken walls or roof remnants, fallen beams, and rubble. Place the existing record in an easy-to-spot location reached after the first fight.
- [x] **Dress the reward stops.** Give the recipe pages, seal, and signed order readable surfaces such as a crate, shelf, or stone ledge. Keep space to gather drops, read, and prepare potions before the next fight.
- [x] **Finish the Forest side of the Ruins entrance.** Add cracked paving, mossy stone markers, and a sealed threshold that matches the Chapter 3 entrance. Use the existing gate after the final fight and the seal and order reveals.
- [x] **Verify progression after dressing.** Recheck all seven fight gates, three recipe unlocks, both collision boundaries, and the transition into the Ruins. Verify that a Forest retry resets encounter and clue state consistently and that chapter travel carries Aren’s health and inventory forward.
- [ ] **Review a full Forest run in the game window.** Check walking time between fights, enemy difficulty, availability of drops, and visibility of warnings and clues in the darker areas. Adjust the clearings or encounters based on that review.

## 4. Chapter 3 — Lightkeeper’s Ruins

The Forest leads into the playable Ruins blockout. Vaela’s combat is available in **Test Vaela** and still needs to be connected to the chapter. Use the [Ruins map sketch](design/map-sketches/lightkeepers-ruins.png), the [Story Guide](STORY_GUIDE.md#chapter-3--lightkeepers-ruins), and the [Ruins asset checklist](ASSET_LIST.md#lightkeepers-ruins-production-list).

- [x] **Clue preview.** The inscription, Eva Fen’s ledger, and Aren’s note are placed and readable.
- [x] **Boss assets and combat preview.** Vaela’s sprites, attacks, warning effects, and defeat animation are available in **Test Vaela**.
- [x] **Build the playable layout.** A west-to-east corridor leads from the Forest threshold past the clues, widens into a preparation space near Aren’s note, and opens into Vaela’s chamber. The visible wall outline also defines collision.
- [x] **Dress the route and chamber.** The chamber entrance has a lit threshold and arch, warm pools mark clues, and a nearby **E** prompt identifies the focused interaction. Fog sits outside the walking route, and Vaela’s warnings draw over arena props. Review readability in the game window during the full chapter check.
- [x] **Implement the retry checkpoint near Aren’s note.** Press **E** at the marker to save Aren’s current health, inventory, and clue progress for this run. Retry after defeat returns Aren to the preparation space and rebuilds Vaela’s encounter, clearing her attacks. Before activation, retry returns Aren to the Ruins entrance.
- [x] **Connect Vaela’s reveal and fight.** The reveal plays before combat, the chamber seals during the fight, and defeating Vaela opens the route and unlocks the beacon. Volley warnings end where the bolts hit a wall or expire. Review warning visibility in the game window during the full chapter check.
- [ ] **Confirm and implement the ending.** Settle the beacon interaction and resulting story state before making the beacon art. If the memory-release ending is selected, wire the post-fight **E** interaction, the release effect, and the closing scene.
- [ ] **Verify the complete chapter.** Run headless checks for the Forest handoff, clue order, checkpoint, boss defeat, retry, and ending trigger. Review the dialogue, HUD, audio, fog, and combat visibility in the game window.

## Testing rule

**The user opens the game window and does all visual playtesting. Codex must never open the game window for testing or verification.** Codex may run Godot headlessly, inspect assets and code, and run automated checks. Report which checks passed and leave visual approval to the user.

**Windows test executable**

Use the existing `build/windows-top-down/The Last Lightkeeper.exe` as-is for future Windows test references. Do not export a new executable, overwrite this one, or create extra builds for testing unless the user explicitly changes this instruction. Use headless project checks for later source changes and tell the user when those changes are absent from the existing executable.
