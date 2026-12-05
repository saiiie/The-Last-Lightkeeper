# Top-Down Asset List

Use a boxy, slightly cute pixel-art style with clear silhouettes and a midnight slate blue palette. Reference the current designs for Aren and the enemies. Aim for Aren’s visible sprite height to be about **70% of his current on-screen height** at equivalent camera framing. Confirm the exact size and facing directions on the first sheet before producing the rest.

## 1. Aren and enemies first

At the same camera zoom, aim for Thornbound and Golem to read at roughly twice Aren's visible height. Towering Vaela is implemented at roughly 2.7 times Aren's height, pending visual review. Make the Moth taller than Aren as well, with a wide flying silhouette. Check these proportions together once the chosen sprites are in the combat preview.

- [x] **Aren.** Replaced and integrated directional idle, movement, sword, Light Shot, Lantern Pulse, hit reaction, and defeat sprites, plus his dialogue portrait. Visual review is pending.
- [x] **Thornbound.** Integrated thorn crown and bramble horns appearances with directional chase, strike, hit flash, and defeat.
- [x] **Moth.** Integrated charcoal and copper appearances with directional hover, ranged wind-up and release, hit flash, and defeat.
- [x] **Golem.** Integrated mossy stone and carved ruin appearances with directional march, slam wind-up and impact, hit flash, and defeat.
- [x] **Vaela.** Integrated towering silhouette, broken stone halo, directional hover, attack poses, collapse, and dissolve. Implemented Halo Volley bolts and flashes, Falling Keystone stone and shockwave, Cloak Sweep arc, and The Last Light impact sequence.
- [x] **Selected combat effects.** Steel-and-cyan sword arc, cyan diamond Light Shot, runic Lantern Pulse at 220 radius, amber Moth projectiles, and violet Vaela projectiles. Moths use their wind-up animation without aiming beams.
- [x] **Light Shards and attack warnings.** Use the bright faceted shard and dashed orange warnings with directional chevrons. Moths retain their wind-up animation without aiming beams.
- [ ] **Remaining combat art.** Review shared hit and projectile impact effects.
- [x] **Potion Book and herbs.** Integrated the Field Journal, glass vials, three-leaf herb pickup, Aren’s directional overhand toss and drink, and the selected impact and enemy effects. Speed Tonic uses gold bubbles and causes dizziness when thrown. Visual review is pending.

## 2. Story and tutorial pieces

- [x] **Sanctuary UI.** A pixel-art forest approach backs the title screen, with swaying leaves, staggered blue candle flicker, and a floating beacon crystal. Carved slate plaques have aged brass hardware and cyan focus states. Story and How to Play share a bound parchment folio. The chapter map uses three round medallions showing the Village roof, Forest oak leaf, and Ruins arch. Speaker portraits remain above the dialogue frame on their existing sides.

- [x] **Practice target.** Straw bullseye dummy with distinct reactions to sword, Light Shot, and Lantern Pulse.
- [x] **Village NPCs.** Mira has directional idle, walk, and trembling poses. The herbalist has a basket and idle loop. Both have matching pixel portraits.
- [x] **Selected clue props.** Closed Field Journal, scarf on keepsake box, mossy outpost ledger, three sealed recipe pages, brass seal, torn order, Eva’s open ledger, and Aren’s note by a spent lantern. Placed with **E** prompts in the chapter blockouts.
- [ ] **Remaining presentation.** Review Eva, young Mira, the Voice, Vaela, and the HUD in context. Place the chapter props in the final maps.

## 3. Environment art last

| Map | Assets |
| --- | --- |
| Village | Grass and dirt paths, house walls and roofs, varied doors and windows, fences, planters or stalls, damaged buildings and debris, and a visibly marked border into the Forest. Use soft pastels on inhabited details. |
| Forest | See the Forest production checklist below for terrain, vegetation, atmosphere, encounter clearings, and story landmarks. |
| Lightkeeper’s Ruins | See the Lightkeeper’s Ruins production checklist below for stonework, clue spaces, Vaela’s chamber, and the beacon. |
| Shared | Terrain edges and corners, shadows, foreground overlays, and clear entrance and exit tiles. Add fog variations if needed for the approved maps and combat visibility. |

### Village production list

Use eight structures across the widened footprint, including a second placement of the lived-in cottage by the courtyard and a separate cottage in the northwest corner. The herbalist shop sits near the north edge. Keep a small open dirt courtyard in the middle, with the practice target at its edge. Connect the cottage doors, courtyard, and workshop with walkable paths that narrow into the lower-right Forest approach.

- [x] **Three cottages.** Starting Cottage B, Lived-In Cottage A, and Mira’s House B are placed in the Village. Eva’s scarf is a separate clue at Mira’s house.
- [x] **Herbalist shop.** Near the north edge, with a leaf sign, herb planters, drying bundles, and a sage awning.
- [x] **Old Lightkeeper workshop.** Open bay, workbench, tools, and broken lantern housing. The Field Journal, herbs, and Light Shard are accessible in front.
- [x] **Damaged cottage.** Option A is placed with exposed rafters, a boarded window, and separate plank and masonry debris.
- [x] **Reusable building parts.** Separate sprites for wall, roof, gable trim, chimney, door, doorstep, lit and dark windows, shutters, timber bracket, stone footing, rubble, and footprint shadow. The Village uses the doorstep, stone footing, rubble, and shadows.
- [x] **Grass, paths, and courtyard.** Warm and Worn terrain with olive grass, worn patches, pale dirt paths and junctions, scalloped grass-to-dirt edges, limestone doorstep stones, and a small clearing for the practice target.
- [x] **Village props.** Fence segments and broken ends, a window box, barrels, crates, lantern posts, shrubs, wildflowers, and rocks. Blue, violet, and yellow wildflowers plus plain semi-tall grass are shared vegetation sprites for later Forest use.
- [x] **Village woodland border and exit.** Layered oak, pine, forked broadleaf, and paired fir sprites surround the Village. Shaded ground joins the grass edge to the woods. The northeastern trail stays visible and the nearby clearing has room for the border fight. All four trees are available for later Forest use.

### Forest production list

The Forest runs west to east from the Village entrance to the Lightkeeper’s Ruins. Choose **Forest** on the chapter map to start there. Forest-specific art is in [the Forest asset folder](assets/environment/forest), with reusable trees and plants in [shared vegetation](assets/environment/vegetation).

#### Implemented

- [x] **Ground materials.** Mossy grass, leaf litter, deep damp moss, compact trail dirt, worn ground, and blended borders between trail and undergrowth.
- [x] **Main trail and map border.** Long horizontal route with winding paths, narrow stretches, and seven wider clearings. The entry and exit trails continue visually past the collision boundaries.
- [x] **Trees.** Reused the Village oak, pine, forked broadleaf, and paired firs. Tree trunks inside the map have collision, with space left along the main trail and in encounter clearings.
- [x] **Undergrowth.** Ferns, brambles, fallen logs, stumps, exposed roots, and mossy rocks. Shared semi-tall grass and blue, violet, and yellow wildflowers are also in use.
- [x] **Lighting and mist.** Warmer light near the Village gradually gives way to cooler, darker ground and trees. Drifting mist thickens toward the Ruins.
- [x] **Existing clue and pickup art.** Placed the outpost record, Lantern Tonic page, Bramble Brew page, Speed Tonic page, Lightkeeper seal, and signed order. Herbs and Light Shards are available along the route and after fights.
- [x] **Encounter progression.** A fight precedes the outpost record, each of the three recipes, the seal, the signed order, and the Ruins entry. The sequence starts with one Thornbound and builds to a group of four with a Golem, a Moth, and two Thornbound.

#### Still to make or review

- [x] **Village remnants.** Weathered fences and broken ends, old house foundations, scattered timber and masonry, and a broken road marker near the Village-side entrance.
- [x] **Collapsed outpost.** Partial walls or a roof remnant, fallen beams, rubble, and a readable place for the existing outpost record.
- [x] **Clue surroundings.** Small ledges, crates, or stone surfaces for the recipe pages, seal, and signed order. Dress the quieter stretches around these rewards.
- [x] **Ruins approach.** Cracked paving, mossy stone markers, and a sealed entrance with a visible place to use the seal. The art is in [the Ruins asset folder](assets/environment/ruins) and is generated by [tools/ruins_entrance_art.gd](tools/ruins_entrance_art.gd), so Chapter 3 can reuse the same threshold.
- [ ] **In-game visual and balance review.** Check the clearing sizes, the spacing and difficulty of fights, the visibility of enemy warnings against the mist, and the readability of the Ruins approach. Headless checks have passed for the seven gated fights, all three recipe unlocks, both collision boundaries, and the Ruins transition.

### Lightkeeper’s Ruins production list

Use the [Ruins map sketch](design/map-sketches/lightkeepers-ruins.png) as the starting footprint. The Forest entrance leads into a quiet clue route and a preparation space before opening into Vaela’s chamber. Use midnight slate-blue stone and cool shadows, with restrained warm light around the clues and checkpoint.

#### Art direction from the Forest comparison

- The Forest boulders have uneven silhouettes, distinct top and side planes, moss gathered on ledges, and small stones tucked against the base. Their texture describes the shape of each rock.
- The Forest lantern post has a braced silhouette, visible fasteners, worn timber, and a lamp made of distinguishable metal and glass. Around the outpost ledger, beams, stones, and planks overlap and cast contact shadows. The warm light leaves enough neutral color to read the materials.
- In the Ruins, the ledger and Aren’s note already have irregular outlines, overlapping parts, and readable materials. The broad, flat stone backing and dark horizontal bands around them read more simply. The wall candle hardware is small and mostly outlined, and blue light can make stone, metal, paper, and wax look too similar.
- Match the Forest’s pixel scale, directional highlights, grouped wear, contact shadows, and material separation. Keep the hallway dark around Aren’s moving light, with blue candlelight falling off locally. Give the arena props a few recognizable architectural fragments and keep candle groups sparse around the perimeter.

#### Implemented

- [x] **Clue props and first placement.** The inscription, Eva Fen’s ledger, and Aren’s note by a spent lantern are placed with interactions in the [Ruins clue preview](scripts/story/ruins.gd).
- [x] **Vaela art and attacks.** The towering sprite, broken stone halo, hover, defeat animation, and attack effects are available in **Test Vaela**.
- [x] **Shared gameplay assets.** Reuse Aren, potion icons and effects, Light Shards, and attack warnings.
- [x] **Flagstones and exterior ground.** Staggered, chipped Weathered Ashlar flagstones dress the corridor. The arena uses low-contrast octagons and recessed diamond keys. Charcoal rubble ground and scattered masonry fill the shadowed space outside the walls.
- [x] **Stone walls.** The playable route uses a continuous Weathered Ashlar strip with chipped capstones, staggered courses, and lichen along the toe course. The strip follows the existing wall outline and mitered bends.
- [x] **Architecture sprites.** The entrance uses a weathered arch with a star keystone, carved posts, and a low brass-inlaid sill. The chamber uses an intact pillar and tall and low snapped columns.
- [x] **Rubble and entrance vegetation sprites.** Fractured slate pavers, small chips of carved stone, layered moss, and branching roots frame the entrance. Fallen blocks and rubble piles dress the arena perimeter.
- [x] **Clue settings.** The inscription has a carved chevron mount, Eva Fen’s ledger rests on a stone lectern with a tarnished brass rim, and Aren’s note and spent lantern sit on the shelf of a carved alcove.
- [x] **Ruins chapter entry.** Choose **Lightkeeper’s Ruins** on the chapter map to start there.
- [x] **Checkpoint and chamber sprites.** A chipped waystone near Aren’s note with dim and blue-lit rune states, and a dark octagonal arena floor.
- [x] **Arena edge dressing.** Weathered fluted columns, exposed stone fractures, layered rubble, and a half-buried star medallion carry the Sanctuary carvings around the perimeter. The combat floor stays clear.
- [x] **Fog and localized lighting.** Border fog and entrance mist frame the dark route. Aren’s lantern gives the materials a mostly neutral light. Patinated bronze sconces cast small blue pools down the hallway and light three points along the chamber perimeter.
- [x] **Beacon sprites.** The larger Constellation Crown suspends a flat-faceted blue crystal between engraved bronze arcs with sapphire pivots. Its dormant and released sprites share the base anchor. The memory-release sheet contains ten 128 × 128 frames in a five-column, two-row grid, read left to right.
- [x] **Idle effects.** Single and triple candle sconces use separate eight-frame blue flame sheets in four columns and two rows, staggered by placement. The Constellation Crown uses a forty-frame orbital mote sheet in eight columns and five rows. Its idle loop pauses for the release sequence.

#### Still to make or review

- [ ] **Review the dressed floors and walls.** Check the floor transitions, wall joins, and chamber floor contrast in the Ruins.
- [ ] **Review the architecture, rubble, and vegetation.** Check prop placement near the entrance and chamber edges and keep the clue route and combat floor clear.
- [x] **Preparation and retry point.** Activating the waystone lights its rune and saves this run’s checkpoint.
- [ ] **Vaela’s chamber.** A wide stone arena with a recognizable entry, room to dodge, and rubble and pillars concentrated toward the edges. Check that the floor keeps Vaela’s warnings and projectiles readable.
- [ ] **Review the Ruins atmosphere in play.** Check the fog joins, entrance mist, localized lighting, and warning and projectile contrast once Vaela is integrated.
- [x] **Beacon and ending integration.** The post-fight interaction plays the memory-release sheet, swaps to the released core, and starts the aftermath dialogue.
- [ ] **Chapter integration and review.** Place the final clue spaces and checkpoint, bring the Vaela encounter into the chapter, connect the ending interaction, and verify the route from the Forest through the finale.

## Reuse from the current project

- [ ] Keep existing music and sound effects for movement where applicable, attacks, impacts, enemies, and menus. Review gaps after the first combat playtest.
- [ ] Use current Aren and enemy assets as references until their new sheets are approved. Keep any temporary textures still referenced by a scene through the swap.
