extends RefCounted

const SCENES := {
	"route_opening": [
		["Mira", "Easy. You tried to stand twice already."],
		["Aren", "Where am I? Who are you?"],
		["Mira", "I'm Mira. I found you on the forest road. Can you walk? The village is west of here."],
		["Voice", "Lightkeeper Vale. Return to the beacon."],
		["Aren", "Did that come from my lantern?"],
		["Mira", "I heard it too. Come on. We can talk once we're off this road."],
	],
	"route_thornbound_warning": [
		["Mira", "Wait. Something moved in the trees. Aren, watch out!"],
	],
	"route_shards": [
		["Aren", "Those last three dropped something. Is that light inside the stone?"],
		["Mira", "Light shards. I've seen them in old lanterns. I've never seen one fall out of a Thornbound."],
		["Aren", "My lantern brightens when I bring one close. I'll keep them."],
		["Mira", "The fog's lifting. Keep west and we'll reach the village."],
	],

	"route_village_arrival": [
		["Mira", "I know this bend. That's my old house with the dark roof."],
		["Aren", "Something's moving above the roofs."],
		["Mira", "A moth. Watch where it points before it fires."],
	],
	"route_seal": [
		["Aren", "A Lightkeeper seal. I knew where to press before I saw the catch."],
		["Mira", "That broken ring is carved into the statue at the Lantern Court."],
		["Aren", "Then that's where we go next."],
	],
	"route_court_ambush": [
		["Mira", "Wait. The fog is moving in. Something else is coming."],
	],
	"route_court_records": [
		["Aren", "These records say the beacon held memories. The first patients signed their names."],
		["Mira", "The first page has signatures. Why do the rest just have names?"],
		["Aren", "These are village names. Someone kept taking memories after they stopped asking."],
	],
	"route_ridge_rest": [
		["Mira", "We can catch our breath here. If you're hurt, take the green sprig by the trail."],
		["Mira", "If you find my mother’s name, tell me."],
	],
	"route_scarf": [
		["Mira", "My scarf. Eva used to tie it right here by the door."],
		["Eva", "There’s home. See the marks on the doorframe? You’ll have to measure me again this year."],
		["Eva", "Wrap it twice, little bird. Once won't keep the wind out."],
		["Young Mira", "What if I only wrap it once?"],
		["Eva", "Then you come home cold, and I'll warm you up."],
		["Mira", "Eva was my mother. I remembered what she said, but I'd forgotten how she sounded."],
	],
	"route_order": [
		["Aren", "An order from the Lightkeepers. It authorizes taking memories from the village."],
		["Mira", "Who's named at the bottom?"],
		["Aren", "That's my hand. I signed it."],
	],
	"route_ledger": [
		["Aren", "Mira. There's an entry for Eva Fen. They took memories of her."],
		["Eva", "Wrap it twice, little bird."],
		["Young Mira", "Say it again, Mama. I'll get it right this time."],
		["Mira", "I thought I was forgetting her because it had been so long."],
	],
	"route_return_note": [
		["Aren", "Another note in my hand. ‘I came back to destroy the last beacon. If I forget again, follow the trail and—’"],
		["Voice", "Leave it. The beacon is close."],
		["Aren", "I got this far once already. I'm taking it with me."],
	],
	"route_vaela": [
		["Vaela", "You made it back, Lightkeeper Vale."],
		["Aren", "The Voice in my lantern. Who are you?"],
		["Vaela", "My name is Vaela. The beacon kept burning because we fed it memories, even after people stopped giving them freely."],
		["Aren", "And when I came back to destroy it?"],
		["Vaela", "I took that night from you. I know what it is to want relief from grief. I thought the beacon was worth keeping."],
		["Aren", "You took away their choice. Then you took mine."],
		["Vaela", "If you break it, everything it holds goes with it. I won't let you."],
	],
	"route_aftermath": [
		["Mira", "Wrap it twice. I can hear her saying it now."],
		["Aren", "When we get back, I'll tell them what we did."],
	],
}
