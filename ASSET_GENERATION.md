# Asset Generation

This checklist covers the playable MVP from the title screen through the Witness Rite. Frame counts are starting estimates for animation at normal gameplay size. Use a painted storybook dark-fantasy style with bold silhouettes and broad painted shadows on gameplay sprites. Approve each character design from a front-and-back sheet, then use it as the reference for the remaining views and clips. For props, approve a representative concept before creating variants.

## Naming and delivery

- Expand `{Dir}` into `Down`, `Left`, `Right`, and `Up`. For example, `Aren-Idle-Left`, `Aren-Run-Up`, and `Aren-Melee-Down`.
- Deliver each clip as a transparent PNG strip, with frames left to right in equal-size cells. Individual frames are also usable if numbered in playback order, such as `Aren-Run-Up-01.png`.
- Use the same canvas, scale, and foot or hover pivot across every frame and direction of a character. Keep enough padding for swings and poses. Export effect pieces separately so the game can position them at the actual attack or impact.
- Use four directions initially. Resolve diagonal movement to the nearest cardinal animation and use cursor facing for aimed attacks. Consider eight directions after the four-direction set reads well in gameplay. Mirror Left and Right only if equipment and attack handedness still look correct.

## In-game size and PNG source size

The game is composed at 1280 × 720 with a 1× gameplay camera and opens in borderless fullscreen. Godot scales the scene and HUD together. The original sprite scale was 1/3. Aren and the four enemies render at 2.6× the original sprite scale. The beacon still renders at 4×, and dropped shards render at 0.8×. The size table below lists source art sizes before gameplay scaling.

| Asset | Target visible size in game units | Existing PNG cell or layer |
|---|---|---|
| Aren | 144 × 192 | 192 × 192 px |
| Thornbound | 152 × 192 | 192 × 192 px |
| Cinder Wisp | 144 × 168 including tight glow | 168 × 168 px |
| Hush Brute | 240 × 256 | 240 × 240 px |
| Hush Warden | 352 × 416 | 336 × 336 px |
| Beacon base and core | About 220 × 360, with a glow up to 400 units across | 216 × 312 px for aligned layers, with a ground pivot at (108, 270). Use a separate 300 × 300 px glow if drawn. |
| Light Shard | 96 × 120 including glow | 96 × 120 px |

Visible sizes are approximate and exclude transparent padding. Keep the same cell size and pivot across a character's animations, including death clips, and anchor larger silhouettes at their feet or hover pivot. Align the beacon hit and repair strips with the enlarged base. Preserve the existing collision dimensions, movement, camera framing, and attack radii when placing the artwork.

## Aren Vale

Aren uses the approved Veiled Wayfarer design. Keep the pointed hood, obscured face, asymmetrical indigo cloak, and round light-blue lantern in the right hand. Aren draws and strikes with a one-handed sword in the left hand. The scabbard sits on the left hip and is concealed by the cloak in rear views. The current melee poses use a sword overlay aligned to the existing sprite frames.

Store Aren's idle strips in `assets/characters/aren/idle/` and run strips in `assets/characters/aren/run/`. Idle strips are 960 × 192 px with five cells. Run strips are 1536 × 192 px with eight cells. Both use 192 × 192 px cells and a ground pivot at (96, 168). Aim for a standing height of about 144 source pixels and leave room for the feet to lift during a run. Use linear texture filtering for the painted artwork.

Store Aren's melee strips in `assets/characters/aren/melee/`. Each strip is 1152 × 192 px with six cells using the same 192 × 192 px canvas and ground pivot. Keep the slash effect separate so it can follow the existing attack direction and reach.

Store Aren's ranged strips in `assets/characters/aren/ranged/`. Each strip is 960 × 192 px with five cells using the same 192 × 192 px canvas and ground pivot. Release on frame 3 (index 2). The lantern centers on that frame, in source pixels relative to the top-left of the individual cell, are Down (89, 76), Left (50, 68), Right (144, 70), and Up (133, 52). Use these as visual launch anchors when integrating the separate projectile.

Store Aren's pulse strips in `assets/characters/aren/pulse/`. Each strip is 576 × 192 px with three cells using the same 192 × 192 px canvas and ground pivot.

| Asset name | Function | Frames per clip / playback |
|---|---|---|
| `Aren-Idle-{Dir}` | Standing loop with a gentle side-to-side weight shift, soft knee bounce, and a slight delayed lantern sway. Keep the planted foot and ground position stable. | 5 at 6 FPS, looping |
| `Aren-Run-{Dir}` | Sustained movement with alternating footfalls and a smooth return to the starting stride. | 8 at 12 FPS, looping |
| `Aren-Melee-{Dir}` | Draw, wind up, strike, and recover. The extended strike is frame 4 (index 3) in all four directions. Sync it with the existing hit event when integrating the art. | 6 at 18–20 FPS, once |
| `Aren-Ranged-{Dir}` | Raise the lantern, release on frame 3, recoil, and settle. | 5 at 16–20 FPS, once |
| `Aren-Pulse-{Dir}` | Gather the lantern toward the body, raise it to cast, and settle. Trigger the separate ring on frame 2 (index 1). | 3 at 10–12 FPS, once |
| `Aren-Hurt-{Dir}` | Quick recoil and recovery on damage. | 2 at 14–18 FPS, once |
| `Aren-Defeat` | Collapse into a readable resting pose. Hold the final frame for the defeat screen. | 7 at 12 FPS, once |

**Estimate** · 25 clips and 123 frames with all four directions drawn.

## Enemies

Directional locomotion clips can also supply a standing or hovering pose when an enemy pauses. Use a shared hit flash and pulse-stun tint for the first pass. Death clips are single-direction estimates.

| Asset name | Function | Frames per clip / playback |
|---|---|---|
| `Thornbound-Chase-{Dir}` | Approach the beacon with a repeating walk or run cycle. | 6 at 10–12 FPS, looping |
| `Thornbound-Strike-{Dir}` | Wind up, strike the beacon, then recover. | 6 at 12 FPS, once |
| `Thornbound-Death` | Collapse or disperse where the light shard drops. | 6 at 12 FPS, once |
| `Cinder-Wisp-Hover-{Dir}` | Drift toward, away from, or around its firing range. The same loop works while stationary. | 6 at 8–10 FPS, looping |
| `Cinder-Wisp-Fire-{Dir}` | Gather energy, launch the separate projectile on frame 4 (index 3), and recover. | 6 at 12 FPS, once |
| `Cinder-Wisp-Death` | Disperse where the shard drops. | 6 at 12 FPS, once |
| `Hush-Brute-March-{Dir}` | Move with deliberate, alternating footfalls. | 8 at 8–10 FPS, looping |
| `Hush-Brute-Strike-{Dir}` | Plant feet, wind up, strike, and recover. | 8 at 10–12 FPS, once |
| `Hush-Brute-Death` | Heavy collapse at the shard drop point. | 8 at 10–12 FPS, once |
| `Hush-Warden-Advance-{Dir}` | Approach the beacon. A held pose from this set can cover brief pauses. | 8 at 10–12 FPS, looping |
| `Hush-Warden-Volley-{Dir}` | Aim, release the three-shot volley, and recover. One release pose covers the simultaneous spread. | 8 at 12–16 FPS, once |
| `Hush-Warden-Slam-{Dir}` | Raise into the warning pose, hold while the ground warning is active, then slam and recover. | 10 frames, with a timed hold during the warning |
| `Hush-Warden-Death` | Collapse or disperse before the return-to-beacon prompt. | 10 at 12 FPS, once |

**Estimate** · 40 clips and 294 frames. Combined with Aren, budget **65 clips and 417 character frames** before mirroring or reusing poses. These frames can be delivered as 65 strips.

## Beacon, pickups, and combat effects

These are the in-game display sizes for beacon, pickup, and combat effects. Rectangular sizes include transparent padding.

| Asset | Target display size in game units |
|---|---|
| `Beacon-Hit`, `Beacon-Repair` | 288 × 416 per frame, aligned to the 288 × 416 base and core layers |
| `Light-Shard-Pickup` | 192 × 192 per frame |
| Sword arc | Match the 105-unit sweep and its 54-degree hit angle |
| `FX-Hit` | 160 × 160 per frame, centered on contact |
| `Projectile-Light`, `Projectile-Cinder` | 160 × 96 per sprite, aligned to the launch point and direction |
| `FX-Projectile-Impact` | 192 × 192 per frame, centered on contact |
| `FX-Lantern-Pulse` | 220-unit visible diameter at full reach |
| `FX-Warden-Slam-Warning`, `FX-Warden-Slam-Impact` | 180-unit diameter for the danger rim and main impact |

| Asset name | Function | Suggested delivery |
|---|---|---|
| `Beacon-Base`, `Beacon-Core-Blue`, `Beacon-Core-Amber`, `Beacon-Core-Red`, `Beacon-Core-Dark` | Shared Thornroot Shrine base and aligned core states for normal play, the Witness Rite, critical health, and destruction. | 5 still layers in `assets/beacon/`. At 25% HP or less, the live core turns red. Repair above 25% restores blue. The Rite crossfades the current core to amber, and destruction switches to dark. |
| `Beacon-Hit`, `Beacon-Repair` | Crimson impact flash on damage and rising mint wisps on successful repair. | 6-frame strips in `assets/beacon/`, with 216 × 312 px cells and the same ground pivot as the base. Play once at 20 FPS for Hit and 12.5 FPS for Repair. |
| `Light-Shard`, `Light-Shard-Pickup` | Collectible in the arena and a brief confirmation when picked up. | 1 shard sprite with a bob or spin, plus a 4–5 frame burst. |
| `FX-Hit` | Confirm contact across targets. The sword swing is drawn with Aren’s melee animation. | One hit strip. |
| `Projectile-Light`, `Projectile-Cinder`, `FX-Projectile-Impact` | Distinguish Aren’s shot from hostile fire. Reuse the hostile bolt for the Warden’s volley. | 2 stills with optional trails, plus a 4–6 frame impact. |
| `FX-Lantern-Pulse` | Show the expanding pulse radius and its fade. | 1 ring shape scaled and faded in Godot. |
| `FX-Warden-Slam-Warning`, `FX-Warden-Slam-Impact` | Indicate the exact danger area during the windup and clearly mark when the slam lands. | 1 ring or decal with a timed fill, plus a 6–8 frame impact. |

## Arena and UI

Keep the ground repeat at 300 × 300 game units and the border repeat at 100 × 24, with 24 × 24 corners. The beacon decal uses 448 × 448 game units and spawn decals use 32 × 32. At the 1280 × 720 layout size, the shard and pulse icons use 104 × 104 layout units and the interact key uses 128 × 128. The menu background fills the 1280 × 720 layout. Fit panels to their content and use a 44-unit minimum menu button height.

| Asset name | Function | Suggested delivery |
|---|---|---|
| `Arena-Ground` | Cover the 1800 × 1100 walkable area. | One seamless tile set or one background. |
| `Arena-Border-Edge`, `Arena-Border-Corner`, `Arena-Beacon-Marker` | Communicate the playable boundary and guide the player to the center. | Repeatable edge, reusable corner, and center decal. Align border art with the existing walls. |
| `Arena-Spawn-Marker` | Optional visual for perimeter spawn points if they stay visible in the final arena. | One reusable decal. |
| `Border-Fog` | Cover the space beyond the grass in white-gray clouds, with wisps drifting over the boundary. | Seamless 1024 × 1024 px alpha texture in `assets/fog/`. Scroll two layers at different speeds. |
| `Wave-Mist` | Reduce distant visibility while enemies gain 30% max HP during waves 4–6. | Seamless 512 × 512 px alpha texture in `assets/fog/`. Drift two layers and fade the mist at wave transitions. |
| `UI-Shard-Icon`, `UI-Pulse-Icon`, `UI-Interact-Key` | Support the existing HUD readouts and interaction prompt. | Three stills. Keep numbers, prompts, and key labels live in Godot. |
| `UI-Menu-Background`, `Weathered-Arch-Frame`, `Weathered-Arch-Title` | Frame the title menu. | One background, arch frame, and title texture. |
| `Slate-Frame`, `Weathered-Arch-Button` | Frame dialogue, HUD, and message boxes, and give menu and modal buttons the same plaque style. | One reusable panel texture and one button texture. |

The wave mist leaves a clear 250-unit radius around Aren and thickens out to 490 units. The beacon clears a smaller area with a 65-unit inner radius and a fade out to 145 units. Draw pulse and slam telegraphs above the fog.

## Sound effects

Store positional gameplay cues as mono WAV files in `assets/audio/`. Aren has distinct cues for the sword swing, light shot, lantern pulse, and taking damage. Enemy cues cover Thornbound and Brute strikes, Cinder Wisp fire, and the Warden’s volley, slam warning, and impact. Shared impact, shard pickup, and beacon hit, repair, and Rite cues mark confirmed events.

## Production order and feel checks

1. Approve Aren's front-and-back design sheet, then produce `Aren-Idle-Down` as a five-frame sample. Check silhouette, lantern readability, foot pivot, and loop at gameplay scale. Use `Aren-Run-Down` to check the idle-to-run transition before expanding the set. Handle routine direction and playback checks within each batch.
2. Finish Aren and the combat effects, then the standard enemies, Warden, and beacon effects. Add the arena and UI pieces once the moving subjects remain easy to track.
3. Preview idle-to-run, movement-to-attack, hit reactions, and the idle loop seam. Change facing promptly and keep input responsive. Treat animation FPS as presentation timing and sync effects to the existing gameplay events and cooldowns.
4. Keep collisions and attack areas anchored to gameplay. Let the visuals ease, sway, or settle around those anchors. Check the slam warning against its actual hit radius and check the blue-to-amber transition in the arena.
