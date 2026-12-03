# The Last Lightkeeper — Dialogue Script

This version tells the story in one night at the forest beacon. Aren wakes with gaps in their memory. Mira Fen, a ranger in a red scarf, helps them keep the beacon standing while the voice in Aren’s lantern urges them to restore its white light. By dawn, Mira learns whose scarf she’s been wearing, and Aren has to decide what keeping the light means after remembering what they did in its name.

The playable cast is Aren and the existing enemies. Mira can speak from the edge of the clearing or appear as a portrait. Vaela speaks through the lantern. Eva appears in a single memory that can play over a still image or a darkened screen. Bram, Tessa, and the other beacons stay outside this adaptation. The Hush Warden is the beacon’s old guardian, carrying memories the beacon stored during the Black Vigil.

## Opening and tutorial

### The red scarf

*On Start, fade in at the edge of the existing clearing, under the remains of a shelter. The beacon flickers white. The wave timer is idle. A ranger kneels beside Aren, binding a cut with a strip of cloth from her pack. Her red scarf is already frayed.*

**Mira:** Easy. You tried to stand twice already.

**Aren:** Did I tell you my name either time?

**Mira:** Aren Vale. It’s stamped inside your lantern.

**Voice:** Lightkeeper Vale. Return to the beacon.

**Aren:** Did you hear that?

**Mira:** I heard it. Come on. I’ve got people on the road who need that light to find the turnoff.

*As Aren gets up, show a scratched message on the shelter post. Aren recognizes the handwriting before they can explain why.*

> If you wake without your memories, do not trust the first light you see.

### A light to walk toward

*Give the player control. Show one objective at a time as they practice. Mira’s lines play over movement.*

| Step | Dialogue | HUD prompt | Advance when |
| --- | --- | --- | --- |
| Reach the beacon | **Mira:** See the white light through the trees? I used to be able to see it from the river. | `WASD · Walk to the beacon` | Aren reaches interaction range. |
| Practice melee | **Mira:** Try your blade on that bundle. I want to see what your hands remember. | `Aim with the mouse · Left-click to strike the near target` | A melee attack hits the near practice target. |
| Practice ranged | **Aren:** The lantern’s still warm. **Voice:** You can send a spark farther than you can swing. | `Aim at the far target · Right-click to fire` | A projectile hits the far practice target. |
| Practice pulse | *A practice Thornbound shuffles into close range.* **Mira:** Lantern, now. Give yourself room. | `Q · Stagger the Thornbound with a lantern pulse` | The pulse hits the Thornbound. Then show `Defeat the Thornbound`. |
| Gather shards | **Aren:** It dropped something. **Mira:** A light shard. The beacon will take it. | `Walk over the light shards to collect them` | The player collects three tutorial shards. |
| Repair the beacon | **Mira:** See the crack at the base? Fit the shards there. | `E · Repair the beacon (3 shards)` | The player repairs the beacon. |

*Use two inert targets and one tutorial Thornbound outside the wave manager. During the drill, its attacks deal zero damage and its health stays above zero until the player lands the pulse. Drop three shards on defeat. Begin with the beacon exactly 30 HP below full so the existing repair brings it back to full. Clear the practice props and let the pulse recharge before offering the start prompt.*

**Mira:** I’ll watch the road. If you see my scarf by the trees, that’s me.

**Aren:** Is that why you keep it so bright?

**Mira:** I couldn’t tell you. I just know I’d come back for it.

*At the beacon, show `E · Begin the vigil`. The player starts Wave 1 when ready.*

## The six waves

### Wave 1 — Keep the road lit

*Before the first spawn, deliver Mira’s warning as a subtitle with controls live.*

**Mira:** Three shapes in the trees. Stay where you can see the beacon. They’re coming for it.

*After the wave clears, a family passes beyond the edge of the clearing. A small light moves with them. The family can be suggested by footsteps and a voice offscreen.*

**Traveler:** We found the turn. Thank you.

**Mira:** Keep the river on your left. There’s a house with the kettle on.

### Wave 2 — A song cut short

*When the first Cinder Wisp spawns, give one combat subtitle. Keep all controls live.*

**Mira:** That one throws embers. Step out of its line and shoot back.

*After the wave clears, Mira hums three notes while the white core flares. She tries the phrase again and stops at the same place.*

**Mira:** There was another note. I had it on the road here.

**Voice:** A little forgetting can be a mercy.

**Mira:** I’ll tell you when I need mercy.

### Wave 3 — The forty-seven

*On the first Hush Brute spawn, before it reaches the beacon, give a single combat subtitle.*

**Mira:** The big one’s headed for the base. Hit it before it reaches the stone.

*After the wave clears, a loose metal plate swings open at the beacon’s base. Behind it is a folded copy of the Black Vigil order, hidden there by Aren before their memories were erased.*

**Aren:** “Forty-seven living anchors. Consent waived.” There are two signatures.

**Mira:** Read the second one.

**Aren:** Mine.

**Mira:** Who were they?

**Aren:** I don’t remember. The date’s three years ago. Someone folded this small enough to hide it in the hinge.

**Mira:** Keep it. I want the names when we’re through tonight.

### Wave 4 — The mist carries voices

*At the start of Wave 4, as mist rolls in, briefly hold the first spawn for a line from the Hush. Reuse the melody from Wave 2. The mist completes the missing note.*

**Woman in the mist:** Wrap it twice, little bird. Once won’t keep the wind out.

**Mira:** Who said that?

*After the wave clears, the voice in the lantern answers a question Aren didn’t ask.*

**Voice:** After the Ashfall, people came to us because they couldn’t sleep. We learned how to lift a memory out for a night. You built the part that held it.

**Aren:** We were supposed to give them back.

**Voice:** Some of them begged us to keep them.

**Mira:** Did the forty-seven beg you too?

### Wave 5 — Vaela

*Let the faster wave play without a dialogue interruption. After it clears, Aren opens a small service hatch on the beacon. A name and a second setting are engraved beside a switch.*

**Aren:** Vaela Rhos. That’s the other signature. Is that you?

**Vaela:** Yes.

**Aren:** What happened to my memory?

**Vaela:** You came here nine nights ago to open the return channel. I took that night from you. More of you went with it than I meant to take.

**Aren:** “Witness Rite.” I wrote those words inside the hatch. Why?

**Vaela:** The stored memories can be returned if someone stays to receive them. My son Cass was seven. After he died, I set his bowl out every morning for a month. I would have given anything to get through one breakfast.

**Mira:** And if someone had taken his name from you while you slept?

*Vaela goes quiet. The beacon continues to flicker white.*

### Wave 6 — The Hush Warden

*At the start of the wave, bring back the mist. Wait for the actual boss spawn to reveal the Warden, since the final wave’s spawn order can vary.*

**Vaela:** The Warden has one order. Keep the reservoir sealed.

**Aren:** Is that my voice coming out of it?

**Warden** *in Aren’s recorded voice:* Hold the door. I’ve signed the order.

*Optional first-use attack subtitles, only if the dialogue channel is free.*

**Mira, on slam windup:** Move out of the marked ground!

**Mira, on first volley:** Watch the gaps between the bolts!

*Once the entire wave is clear, the Warden’s memory plays across the beacon. The remembered Eva kneels to wrap a scarf around a child. The tune is the same one Mira heard in the mist.*

**Eva:** Wrap it twice, little bird. Once won’t keep the wind out.

**Young Mira:** What if I lose it?

**Eva:** Then you come home cold, and I’ll warm you up.

*The memory fades. Mira turns up the hem of her scarf. Inside is a line of uneven stitching.*

> For Mira. Find your way home. — Eva

**Mira:** Eva Fen. She was my mother.

**Aren:** I remember her name on the order. I asked Vaela how long the beacon would hold. Then I signed.

**Mira:** Give me the paper, Aren.

*Aren hands her the order. Mira folds it into her scarf.*

## Finale — The Witness Rite

### Say her name

*After the final memory, return control. Show `Return to the beacon`, then `E · Perform the Witness Rite` in range. This interaction costs zero shards. Pressing E begins the existing rite animation.*

**Vaela:** If you open it, everything in there comes back. The good years too. All the years after.

**Mira:** I’ll start. Eva Fen. She used to warm my boots by the stove. She burned a hole in one and told me a mouse had done it.

*Mira almost laughs. She presses the scarf to her mouth and takes a breath. The core settles into amber as the animation completes.*

**Aren:** We’ll read the other names when the people from the road get here. I’ll tell them whose signature they’re looking at.

**Mira:** I’ll bring the paper. You can do the talking.

### The road at dawn

*Hold on the same clearing before showing the victory overlay. The forest beyond the amber light is still dark. A bird calls. Down the road, someone opens a door.*

**Mira:** Do you think they can see us from the river now?

**Aren:** We can walk down and check.

*Mira wraps the scarf twice. They start toward the road.*

**Victory text:** The beacon burned amber. By morning, there were forty-seven names to read aloud.

## Implementation notes

- **Opening and tutorial.** Insert these before `WaveManager.start_run()`. Track tutorial completion using the actions’ results, such as a target hit or a successful repair. Route tutorial repair and the vigil start through separate interaction states so a press of E only performs the action currently shown. Replay should offer `Skip tutorial` after the player has completed it once. A skip starts at `Begin the vigil` with full beacon health, zero shards, and a ready pulse, matching the end of the drill.
- **Wave timing.** Use `wave_started` for pre-spawn lines, `wave_cleared` for story scenes, and `boss_spawned` for the Warden reveal. Wisp and Brute hints need a first-spawn event for those enemy types. Preserve the seven-second intermission as movement and repair time. For a story scene, hold the wave timer until the scene is dismissed, then give the player the full intermission. Use `all_waves_cleared` to register the finale state and expose the rite prompt once the memory scene has closed.
- **Dialogue presentation.** Use player-advanced text during safe scenes and brief, non-blocking subtitles during combat. Show speaker names and put combat prompts where they won’t cover attack telegraphs or the repair prompt. Keep compulsory story lines out of combat-only subtitles so players can follow the plot while fighting. Consume dialogue advance input so closing a scene can’t also trigger an attack or beacon interaction.
- **Rite and reset.** Keep the existing white-to-amber transition. Use `witness_rite_completed` to start the epilogue and show Victory after its last line. On defeat, dismiss active subtitles and discard queued dialogue. On restart, reset scene and bark flags for the run while preserving tutorial completion for the replay option.
