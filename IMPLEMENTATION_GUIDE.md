# Top-Down Implementation Guide

The game has three chapters in order: **Village → Forest → Lightkeeper’s Ruins**. Each chapter is a separate map. **Play** opens a chapter map with all three starting points unlocked for the demo. Once a run starts, completing a chapter takes Aren straight into the next one with his health and inventory. Build Aren and the enemies first, tune combat with the new sprites, then build the maps with simple shapes. Produce the final environment art last.

Chapter entries and handoffs fade through darkness. Starting the Village from the chapter map shows Aren’s opening quote on the dark screen and waits for **Continue** before revealing the chapter. Checkpoint and chapter retries skip the quote.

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

The Village is approved. Choose **Forest** on the chapter map or enter it through the Village border fight. Use the [Story Guide](STORY_GUIDE.md#chapter-2--forest) for the story beats and the [Asset List](ASSET_LIST.md#forest-production-list) for the art checklist.

- [x] **Route and atmosphere.** The long, winding trail has seven encounter clearings, trees and undergrowth, and light that grows darker and mistier toward the Ruins. The entry and exit trails are visible past the collision boundaries.
- [x] **Encounters and rewards.** Fights gate the outpost record, Lantern Tonic, Bramble Brew, Speed Tonic, Lightkeeper seal, signed order, and Ruins entry in that order. The existing enemies, recipes, and drops are wired up.
- [x] **Dress the Village-side entrance.** Place weathered fences, old house foundations, scattered timber and masonry, and a broken route marker. Keep the trail and first clearing open.
- [x] **Build the collapsed outpost.** Add broken walls or roof remnants, fallen beams, and rubble. Place the existing record in an easy-to-spot location reached after the first fight.
- [x] **Dress the reward stops.** Give the recipe pages, seal, and signed order readable surfaces such as a crate, shelf, or stone ledge. Keep space to gather drops, read, and prepare potions before the next fight.
- [x] **Finish the Forest side of the Ruins entrance.** Add cracked paving, mossy stone markers, and a sealed threshold that matches the Chapter 3 entrance. Use the existing gate after the final fight and the seal and order reveals.
- [x] **Verify progression after dressing.** Recheck all seven fight gates, three recipe unlocks, both collision boundaries, and the transition into the Ruins. Verify that a Forest retry resets encounter and clue state consistently and that chapter travel carries Aren’s health and inventory forward.
- [ ] **Review a full Forest run in the game window.** Check walking time between fights, enemy difficulty, availability of drops, and visibility of warnings and clues in the darker areas. Adjust the clearings or encounters based on that review.

## 4. Chapter 3 — Lightkeeper’s Ruins

The Forest leads into the dressed Ruins. Use the [Ruins map sketch](design/map-sketches/lightkeepers-ruins.png), the [Story Guide](STORY_GUIDE.md#chapter-3--lightkeepers-ruins), and the [Ruins asset checklist](ASSET_LIST.md#lightkeepers-ruins-production-list).

- [x] **Clue progression.** Reading the inscription, Eva Fen’s ledger, and Aren’s note in order opens the next stretch of the Ruins after each dialogue. The note unlocks the route to the checkpoint and chamber.
- [x] **Boss assets and combat preview.** Vaela’s sprites, attacks, warning effects, and defeat animation are available in **Test Vaela**.
- [x] **Build the playable layout.** A west-to-east corridor leads from the Forest threshold past the clues, widens into a preparation space near Aren’s note, and opens into Vaela’s chamber. The visible wall outline also defines collision.
- [x] **Dress the route and chamber.** The chamber entrance has a lit threshold and arch, warm pools mark clues, and a nearby **E** prompt identifies the focused interaction. Fog sits outside the walking route, and Vaela’s warnings draw over arena props. Review readability in the game window during the full chapter check.
- [x] **Implement the retry checkpoint near Aren’s note.** Press **E** at the marker to save Aren’s current health, inventory, and clue progress for this run. Retry after defeat returns Aren to the preparation space and rebuilds Vaela’s encounter, clearing her attacks. Before activation, retry returns Aren to the Ruins entrance.
- [x] **Connect Vaela’s reveal and fight.** The reveal plays before combat, the chamber seals during the fight, and defeating Vaela opens the route and unlocks the beacon. Volley warnings end where the bolts hit a wall or expire. Review warning visibility in the game window during the full chapter check.
- [x] **Ruins audio.** Aren’s stone footsteps have a faint room tail. Vaela’s four attacks have separate wind-up and release cues, and she cries once per attempt when she survives a hit at or below 35% health.
- [x] **Beacon ending.** After Vaela falls, press **E** at the beacon to play the existing memory-release animation. The core changes to its released state, and Mira and Aren’s dialogue closes the story in the chamber before the victory screen.
- [x] **Headless chapter verification.** Verified the Forest handoff and carried inventory, clue order, checkpoint activation and retry, Vaela’s defeat, and chapter completion after the release and aftermath dialogue.
- [ ] **In-game chapter review.** The user reviews dialogue, HUD, audio, fog, combat visibility, and the beacon finale in the Windows build.

## Testing rule

**The user opens the game window and does all visual playtesting. Codex must never open the game window for testing or verification.** Codex may run Godot headlessly, inspect assets and code, and run automated checks. Report which checks passed and leave visual approval to the user.

**Windows test executable**

After gameplay changes pass headless checks, back up the current executable with a non-`.exe` extension. Use the existing **Windows Desktop** export preset with embedded game data to replace `D:\The Last Lightkeeper\build\windows-top-down\The Last Lightkeeper.exe` in place. Verify that the updated executable launches headlessly at that exact path. Keep it as the only playable test executable and use the existing path without a shortcut.
