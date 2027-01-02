# What the News page of the menus shows (menu_info.gd): the newest releases, newest first. Nothing is asked of any server: it
# ships with the game, so a release brings its own news. Only what that release's public notes say, in two sentences.
# A new release is one more block at the top:
#   version, date    as the notes have them
#   title, look      a few words, carved, in heaven's colors ("hv") or hell's ("hl")
#   says             the two sentences; or one, and the other in "also", which is smaller ("": none)
#   map              the map whose picture stands beside it: its id in realm_data.gd
extends RefCounted

const RELEASES := [
	# The next one goes here:
	# {"version": "", "date": "", "title": "", "look": "hv", "says": "", "also": "", "map": ""},
	{"version": "0.26.2", "date": "January 2", "title": "Large and in charge", "look": "hl", "map": "lava_swamp",
		"says": "The Cursed Djinn is rebuilt from the ground up: a great big demon with a great big belly, skulls on chains, and a mouthful of fangs. He grits his teeth at you, and roars when he has a moment.",
		"also": "Also: the Siren's rings of sound stay behind her gown."},
	{"version": "0.26.1", "date": "January 2", "title": "Mind the gap", "look": "hv", "map": "stairway",
		"says": "A new map, Stairway Under Repair: angels hop up its clouds, and ember vents throw demons sky-high. Restless Acre has a bell tower to climb and a catacomb to hide in.",
		"also": "Also: Skin Swap replaces Possess, and round props roll downhill."},
	{"version": "0.26.0", "date": "January 1", "title": "Out of the sky", "look": "hv", "map": "holy_haven",
		"says": "Angels fall out of the sky as the exorcising begins, and demons climb out of the ground. Four new skills: Wing and a Prayer, Righteous Chains, Hound Out of Hell and Skin Swap.",
		"also": "Also: try on what you don't own yet, and ride a demon's back."},
	{"version": "0.25.3", "date": "January 1", "title": "Fire and song", "look": "hl", "map": "lava_swamp",
		"says": "Three Epic sets and a Legendary: two djinn who know their way around a welding torch, a Valkyrie who sings into battle, and a Siren with loudspeakers for horns. Each has its own wings, crown, aura and bonus.",
		"also": "Also: two new blessings and two new flames to throw."},
	{"version": "0.25.2", "date": "January 1", "title": "A quicker start", "look": "hv", "map": "take_number",
		"says": "The menu is there in about two seconds on the PC we measured. It used to take five and a half, and the very first start eight; that one takes four now.",
		"also": "Also: Join and the Wardrobe open right away, even if you are quick."},
	{"version": "0.25.1", "date": "January 1", "title": "Easy on the eyes", "look": "hv", "map": "well_done",
		"says": "A new switch, \"Softer flashes\", calms explosions, neon and Blinding Powder for anyone who can't take flashes. Saved looks have a pencil to rename them, and none goes without asking.",
		"also": "Also: new names in the Wardrobe, whiter eyes, and the wartiest pickle yet."},
	{"version": "0.25.0", "date": "December 31", "title": "No more waiting", "look": "hv", "map": "holy_haven",
		"says": "Maps load in about two seconds on most starts, and even the very first visit is many times quicker. Joining a friend is, too.",
		"also": "Also: the game no longer hangs while closing, and a Minion always has room to appear."},
	{"version": "0.24.0", "date": "December 30", "title": "A new map", "look": "hl", "map": "battle",
		"says": "Battleground: half a medieval village, half hell already, and a bridge of bones in between. Quiet skills like Teleport have a sound now.",
		"also": "Also: a demon press that makes horns, a rebuilt Road Captain, random skills, bouncing balls, and a sea to wade in."},
	{"version": "0.23.0", "date": "December 29", "title": "Box 27", "look": "hv", "map": "snowed_in",
		"says": "A bell is missing, and you are the new clerk: a small mystery on paper waits in the Truce Hall, halfway between heaven and hell. Close the case, and pick any one piece for your Wardrobe.",
		"also": "Also: colors for stools, benches and signs, and a ducky that laughs."},
	{"version": "0.22.1", "date": "December 29", "title": "Safer saves", "look": "hv", "map": "lost_found",
		"says": "A big Windows update could lock you out of everything you had earned. It can't anymore.",
		"also": "And a save the game can't open is now kept, never written over."},
	{"version": "0.22.0", "date": "December 29", "title": "New menus", "look": "hv", "map": "cloud_nine",
		"says": "Every menu is new: heaven on the left, hell on the right, and Play a Game in the middle. The Wardrobe, the maps, house rules and settings have pages of their own.",
		"also": "Also: passwords for rooms, a little rowing boat and an instant camera."},
	{"version": "0.21.1", "date": "December 28", "title": "Lava Swamp, finished", "look": "hl", "map": "lava_swamp",
		"says": "Basalt columns, a high road of giant backbones, three lava tubes to run through, and the bone pickers' three shacks.",
		"also": "Also: a coffee shop, a market and a carnival, 33 new things to be."},
	{"version": "0.21.0", "date": "December 27", "title": "Six new maps", "look": "hv", "map": "museum",
		"says": "A museum, a halo factory, a funfair, a waiting room, a barn full of lost things, and a choir on a ten-minute break. And a conveyor belt you can ride as a chair.",
		"also": ""},
]
