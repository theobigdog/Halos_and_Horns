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
	{"version": "0.21.1", "date": "December 28", "title": "Lava Swamp, finished", "look": "hl", "map": "lava_swamp",
		"says": "Basalt columns, a high road of giant backbones, three lava tubes to run through, and the bone pickers' three shacks.",
		"also": "Also: a coffee shop, a market and a carnival, 33 new things to be."},
	{"version": "0.21.0", "date": "December 27", "title": "Six new maps", "look": "hv", "map": "museum",
		"says": "A museum, a halo factory, a funfair, a waiting room, a barn full of lost things, and a choir on a ten-minute break. And a conveyor belt you can ride as a chair.",
		"also": ""},
]
