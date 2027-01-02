# The words of the Lore book (lore_screen.gd shows it, lore_art.gd draws the pictures). Ted, Dec 25: a story in short
# chapters that explains what the players see, hints at why the angels can't fly and what the new fortress is, and never
# says. So: no answers in here, nor in a comment. Everything it says of the game is true in the game: look again when a rule
# changes. No numbers of a skill, so a tuned one can't make it wrong. No real religion's figures, no real people.
# After a change: tests/test_lore.gd (does it still fit its page?) and tools/lore_view.gd -- --text=<file> (all of it, to read).
#   "page": the paragraphs. One that begins with "- " is a line of a list, with "| " a line of verse, with "# " a small heading.
#   "notes": what the book's two keepers have scribbled under the picture, "angel" (Marjoram) or "demon" (Soot).
extends RefCounted

const TITLE := "The Lore, So Far"
const KEEPERS := {"angel": "Marjoram", "demon": "Soot"}

const CHAPTERS := [
	{"id": "lands", "title": "Three Lands and a Lot of Sea",
		"page": [
			"This book is kept by Marjoram, an angel with a library, and Soot, a demon who was her inkwell for eleven days before anybody noticed. He had corrections. She let him stay.",
			"Start with the map. The Holy Horizon is made of cloud, and it's shaped like an enormous angel with her wings out and her eyes shut. The Heinous Hellscape is rock and lava, shaped like an enormous demon on tiptoe. Between them lies the Human Heartland, an island shaped exactly like this: &.",
			"Humans live on the &. They own far too much furniture, and they have made their peace with some of it moving.",
			"Nobody knows who put the lands where they are. Every angel will tell you the big one in the clouds is asleep. Ask a demon, and he'll look up at her for a while. Then he'll whisper, for some reason.",
			"\"Asleep? I always thought she was counting.\""],
		"notes": [["angel", "She is asleep. It says so on the postcards."], ["demon", "Then why's the other one on tiptoe?"]]},

	{"id": "wings", "title": "Wings, and What They're For",
		"page": [
			"Every angel has wings. They're lovely. They fold, they rustle, they spring open at every jump, and they don't hold anybody up.",
			"An angel can throw herself through the air fist first, for about as long as a sneeze. She can leap onto a roof and come down through somebody's afternoon. That isn't flying. That's falling, with ambition.",
			"Now the demons. In the stories humans tell, plenty of demons have no wings at all. Ours all do, and every last one of them can learn to fly. Not for long: up he goes on pure Hatred, the Hatred runs out, and down he comes.",
			"Coming down never hurts, by the way. Not angels, not demons, not from any height. You'd think the ground was used to it.",
			"And then there are the cherubs. They're round, they're small, they have wings like two slices of toast, and they hover all day long. Grown angels have asked them how. The cherubs only shrug.",
			"\"Nobody ever asked us for ours.\""],
		"notes": [["angel", "I have asked what they mean by that. They blew a horn at me."], ["demon", "Too little to play, that's all."], ["angel", "To play what?"]]},

	{"id": "two_tales", "title": "Where the Flying Went",
		"page": [
			"There are two versions. Please don't read them aloud in mixed company.",
			"# As told by angels",
			"Once, all of us could fly. Then one evening the demons stole it, right out of our feathers, every bit, while nobody was looking.",
			"(A pupil once asked why nobody was looking. An entire sky full of angels, and not one of them had her eyes open? The lesson ended early that day.)",
			"# As told by demons",
			"We never stole a thing. They gave it up themselves, one after another, in a nice straight line, and said thank you. Then they all turned to face the wall.",
			"(Gave it up to whom? Here the demon telling it always finds something interesting on the ceiling.)",
			"# What both sides agree on",
			"It was a warm evening. Supper was nearly ready. And somebody shouted, \"No peeking!\""],
		"notes": [["angel", "The end of this picture has been torn off."], ["demon", "Wasn't me. I only noticed."]]},

	{"id": "barrel", "title": "How to Be a Barrel",
		"page": [
			"A demon can turn into nearly anything he can point at. You'd expect terrible beasts. What you get is a bucket.",
			"Ask why, and demons say it's tradition. You hide as what was in the house. Which house? \"The first one,\" they say, and change the subject, or change into a stool. Every little imp still learns the rhyme:",
			"| Kettle on the hearthstone, bucket by the door,",
			"| Barrel in the cellar, basket on the floor,",
			"| Blanket on the bedpost, and that makes five.",
			"| One of us is missing. Look alive!",
			"There is one more thing. A demon who sits still for too long makes a noise. A cackle, a hoot, something rude. He can't help it, and it has ruined some beautiful barrels.",
			"The old demons say it's only manners. If you've hidden so well that they'll never find you, you owe them a clue."],
		"notes": [["demon", "I was the blanket. Found second. I don't want to talk about it."], ["angel", "Soot, that rhyme is older than the mountains."], ["demon", "I said I don't want to talk about it."]]},

	{"id": "hatred", "title": "A Word About Hatred",
		"page": [
			"Demons run on Hatred. They keep it in a horn, it fills up by itself, and it pays for the flying, the fire and the shrieking.",
			"It's an ugly word, and Marjoram thinks it's a bad translation. In the oldest books it's much longer. It means something like \"the feeling of having hidden somewhere brilliant, and nobody has come.\"",
			"That would explain a lot. Hatred creeps back when a demon is alone. But let him make a rude noise with an angel just around the corner, and it leaps up. That's an odd way for hatred to behave.",
			"Angels throw Blessings: little handfuls of light that wear a demon down until he has to give up. That's an old word too. She looked it up twice.",
			"It used to mean \"found you.\"",
			"An angel's breath, meanwhile, is kept in a feather. Run, and it empties. Stop, and it fills again, a little at a time, as if somebody far away were blowing on it."],
		"notes": [["demon", "It is NOT a feeling. It's hot, and it's in a horn."], ["angel", "He was humming when he wrote that."]]},

	{"id": "waking", "title": "Waking Up Good",
		"page": [
			"A demon who gets caught doesn't stay caught. He goes down as a gravy boat, and he gets up as an angel: halo straight, feathers in, and slightly offended.",
			"He'll be very good at exorcising, since he knows all the best spots. What he'll be bad at is roofs. In the first week they all step off one, out of habit.",
			"Marjoram has asked hundreds of them what it was like, the flying going out of them. She expected \"cold,\" or \"sad.\" This is what they say:",
			"- \"Like handing somebody my coat.\"",
			"- \"Like when you say, here, hold this a minute.\"",
			"- \"Didn't see who took it. I had my eyes shut. Small hands, though. Sticky.\"",
			"And one more thing, which she has never told the other angels. They all wake up counting. Quietly, under their breath. They get to about seven, notice that they're doing it, and stop."],
		"notes": [["demon", "So where does it go, all that flying?"], ["angel", "East, I think. My feathers always lean east."]]},

	{"id": "rules", "title": "The Writing on the Wall",
		"page": [
			"Down in the Undercroft, behind a wine rack, somebody has scratched a list into the stone. The letters are old and wobbly, and about as high up as your knee.",
			"| ONE. Not in the kitchen, somebody's cooking.",
			"| TWO. Whoever is It shuts their eyes and counts.",
			"| THREE. No peeking. Not from up high either!!!",
			"| FOUR. The littlest looks after the",
			"The rest of rule four is under a large smear of jam.",
			"| FIVE. Nobody goes home till everybody's found.",
			"Under that are six marks in a row. Five of them have been crossed out.",
			"Angels say it's a school notice. Demons say it's a contract. Neither side can say why they both still keep to it. The clock runs out, somebody wins, somebody sulks, and then the angels put their blindfolds back on without being told."],
		"notes": [["angel", "Strawberry. I have tested it."], ["demon", "You LICKED the EVIDENCE?"], ["angel", "It was still sweet. That's the part that bothers me."]]},

	{"id": "fortress", "title": "The Thing in the Middle",
		"page": [
			"There's a fortress in the middle of the Heinous Hellscape, about where the big demon would have a pocket. It wasn't there on Tuesday.",
			"No demon built it. They've all asked each other. What the neighbors have noticed so far:",
			"- It has seven towers. Some mornings it has eight, and looks embarrassed.",
			"- The gate is shut. It has no keyhole, no hinges, and no back.",
			"- Demons who walk past it get light on their feet. Their heels come right off the ground.",
			"- An angel once brought it a letter. All her feathers stood up and pointed at the wall, like a dog that hears its own front door.",
			"- Now and then, when it has been quiet for a long while, it makes a small noise. The guards wrote down \"hiccup.\" Then they crossed that out and wrote \"giggle.\"",
			"Somebody did try knocking. Three knocks. Something inside knocked back four times, and then went very, very still."],
		"notes": [["demon", "Both sides have posted guards. Nobody's sure which way they should face."], ["angel", "It smells of strawberries."]]},

	{"id": "maps", "title": "Marjoram's Old Maps",
		"page": [
			"Marjoram went looking for a map without the fortress on it. She found plenty. She also found that there has always been something in that exact spot.",
			"- On last year's map, it's a windmill.",
			"- On the one before, a well.",
			"- Before that, a haystack, in a land with no hay.",
			"- Before that, a chest of drawers the size of a hill.",
			"- And on the oldest map of all, which is done in crayon, a teapot.",
			"The mapmakers all blame each other. But she laid the maps on top of one another and held them up to a lamp, and the spot is the same, to the inch.",
			"There's a word in the corner of each one, too, always in the same round, wobbly handwriting. On the teapot it says \"cold.\" The haystack says \"cold\" as well. The windmill says \"warmer.\"",
			"She turned over the newest map, the one with the fortress. The ink wasn't dry."],
		"notes": [["angel", "It says \"WARM,\" underlined twice."], ["demon", "Can we stop here? My tail's gone funny."]]},

	{"id": "again", "title": "One More Round",
		"page": [
			"So why do they keep at it? Angels say they play to win. Demons say they play to annoy angels. Then the clock runs out, and there they all stand, out of breath and covered in pumpkin, until somebody says, \"Again?\"",
			"It has never once been a different word.",
			"Every game needs somebody to call out that it's over, so that everybody can come in. Marjoram has read every book in her library. She can't find a single line that says anybody ever did.",
			"On the Last Resort, where both sides go on their day off, they eat at one long table. There's always one plate too many. Nobody admits to setting it. Nobody clears it away, either, and somebody keeps it warm.",
			"So look properly, next time you're out there. Look at the dull things. Look at the things you walked past because there was obviously nobody there.",
			"The rest of the book is blank, except for one thumbprint on the very last page. It's in jam. It's quite small. It's quite fresh."],
		"notes": [["demon", "What if they come in, and then it's over?"], ["angel", "Then we eat supper, Soot. And then somebody says, \"Again?\""]]},
]


static func index_of(id: String) -> int:
	for i in CHAPTERS.size():
		if CHAPTERS[i]["id"] == id:
			return i
	return -1


# All of it as one text to read (tools/lore_view.gd --text=...).
static func as_markdown() -> String:
	var out := "# %s\n" % TITLE
	for i in CHAPTERS.size():
		var c: Dictionary = CHAPTERS[i]
		out += "\n## %d. %s\n" % [i + 1, c["title"]]
		var verse := false
		for p: String in c["page"]:
			var line := p
			if p.begins_with("| "):
				line = "> " + p.substr(2) + "  "
			elif p.begins_with("# "):
				line = "**%s**" % p.substr(2)
			out += ("" if verse and p.begins_with("| ") else "\n") + line + "\n"
			verse = p.begins_with("| ")
		out += "\n*Scribbled under the picture:*\n\n"
		for n in c["notes"]:
			out += "- **%s:** %s\n" % [KEEPERS[n[0]], n[1]]
	return out
