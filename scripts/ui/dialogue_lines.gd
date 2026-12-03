extends RefCounted

const SCENES := {
	"opening": [
		["Mira", "Easy. You tried to stand twice already."],
		["Aren", "Did I tell you my name either time?"],
		["Mira", "Aren Vale. It’s stamped inside your lantern."],
		["Voice", "Lightkeeper Vale. Return to the beacon."],
		["Aren", "Did you hear that?"],
		["Mira", "I heard it. Come on. I’ve got people on the road who need that light to find the turnoff."],
		["Inscription", "If you wake without your memories, do not trust the first light you see."],
	],
	"ready": [
		["Mira", "I’ll watch the road. If you see my scarf by the trees, that’s me."],
		["Aren", "Is that why you keep it so bright?"],
		["Mira", "I couldn’t tell you. I just know I’d come back for it."],
	],
	"w1_intro": [
		["Mira", "Three shapes in the trees. Stay where you can see the beacon. They’re coming for it."],
	],
	"w1_clear": [
		["Traveler", "We found the turn. Thank you."],
		["Mira", "Keep the river on your left. There’s a house with the kettle on."],
	],
	"w2_hint": [
		["Mira", "That one throws embers. Step out of its line and shoot back."],
	],
	"w2_clear": [
		["", "Mira hums three notes. The white light flares, and the last note slips away."],
		["Mira", "There was another note. I had it on the road here."],
		["Voice", "A little forgetting can be a mercy."],
		["Mira", "I’ll tell you when I need mercy."],
	],
	"w3_hint": [
		["Mira", "The big one’s headed for the base. Hit it before it reaches the stone."],
	],
	"w3_clear": [
		["", "A plate hangs loose at the beacon’s base. Aren finds a folded order behind it."],
		["Aren", "“Forty-seven living anchors. Consent waived.” There are two signatures."],
		["Mira", "Read the second one."],
		["Aren", "Mine."],
		["Mira", "Who were they?"],
		["Aren", "I don’t remember. The date’s three years ago. Someone folded this small enough to hide it in the hinge."],
		["Mira", "Keep it. I want the names when we’re through tonight."],
	],
	"w4_intro": [
		["Woman in the mist", "Wrap it twice, little bird. Once won’t keep the wind out."],
		["Mira", "Who said that?"],
	],
	"w4_clear": [
		["Voice", "After the Ashfall, people came to us because they couldn’t sleep. We learned how to lift a memory out for a night. You built the part that held it."],
		["Aren", "We were supposed to give them back."],
		["Voice", "Some of them begged us to keep them."],
		["Mira", "Did the forty-seven beg you too?"],
	],
	"w5_clear": [
		["", "Aren opens a service hatch. Two settings are engraved beside a switch."],
		["Aren", "Vaela Rhos. That’s the other signature. Is that you?"],
		["Vaela", "Yes."],
		["Aren", "What happened to my memory?"],
		["Vaela", "You came here nine nights ago to open the return channel. I took that night from you. More of you went with it than I meant to take."],
		["Aren", "“Witness Rite.” I wrote those words inside the hatch. Why?"],
		["Vaela", "The stored memories can be returned if someone stays to receive them. My son Cass was seven. After he died, I set his bowl out every morning for a month. I would have given anything to get through one breakfast."],
		["Mira", "And if someone had taken his name from you while you slept?"],
	],
	"w6_boss": [
		["Vaela", "The Warden has one order. Keep the reservoir sealed."],
		["Aren", "Is that my voice coming out of it?"],
		["Warden", "Hold the door. I’ve signed the order."],
	],
	"w6_slam": [
		["Mira", "Move out of the marked ground!"],
	],
	"w6_volley": [
		["Mira", "Watch the gaps between the bolts!"],
	],
	"w6_clear": [
		["Eva", "Wrap it twice, little bird. Once won’t keep the wind out."],
		["Young Mira", "What if I lose it?"],
		["Eva", "Then you come home cold, and I’ll warm you up."],
		["", "The memory fades. Mira turns up the hem of her scarf."],
		["Scarf embroidery", "For Mira. Find your way home. — Eva"],
		["Mira", "Eva Fen. She was my mother."],
		["Aren", "I remember her name on the order. I asked Vaela how long the beacon would hold. Then I signed."],
		["Mira", "Give me the paper, Aren."],
	],
	"rite": [
		["Vaela", "If you open it, everything in there comes back. The good years too. All the years after."],
		["Mira", "I’ll start. Eva Fen. She used to warm my boots by the stove. She burned a hole in one and told me a mouse had done it."],
	],
	"rite_after": [
		["Aren", "We’ll read the other names when the people from the road get here. I’ll tell them whose signature they’re looking at."],
		["Mira", "I’ll bring the paper. You can do the talking."],
	],
	"epilogue": [
		["Mira", "Do you think they can see us from the river now?"],
		["Aren", "We can walk down and check."],
	],
}
