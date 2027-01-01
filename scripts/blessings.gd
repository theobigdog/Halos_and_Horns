# The kinds of blessed projectiles angels can throw. All deal holy damage;
# they differ in look and sound. Later these get tied to angel skins/cosmetics.
extends RefCounted

const KINDS := {
	"holy_light": {"label": "Holy Light", "color": Color(1.0, 0.9, 0.4)},
	"blessed_water": {"label": "Blessed Water", "color": Color(0.45, 0.75, 1.0)},
	"halo_ring": {"label": "Halo Ring", "color": Color(1.0, 0.8, 0.2)},
	"feather": {"label": "Feather", "color": Color(0.95, 0.95, 1.0)},
	"choir": {"label": "Choir Note", "color": Color(0.85, 0.65, 1.0)},
	# (Ted, Dec 8: blessings named for the outfits that warrant one, open to every angel, like the plain ones)
	"stained_glass": {"label": "Stained-glass Saint", "color": Color(0.95, 0.45, 0.6)},
	"storm_bolt": {"label": "Storm Seraph", "color": Color(0.55, 0.8, 1.0)},
	"holy_fire": {"label": "Rising Phoenix", "color": Color(1.0, 0.72, 0.25)},
	# (Ted, Dec 9: the Prismatic Seraph brings her own: a crystal of white light in three rainbow orbits)
	"prismatic": {"label": "Prismatic Seraph", "color": Color(1.0, 0.61, 0.9)},
	# (Ted, Dec 11: "one for the Pegasus Maiden... one for the Lantern Guide (a lantern) and one for the Veiled Warden
	# (his cool orb thing)")
	"unicorn_horn": {"label": "Pegasus Maiden", "color": Color(0.97, 0.84, 0.94)},
	"lantern": {"label": "Lantern Guide", "color": Color(1.0, 0.75, 0.4)},
	"warden_orb": {"label": "Veiled Warden", "color": Color(0.25, 0.53, 1.0)},
	# (Ted, Dec 11: "The Alchemist MUST have a Blessing in the form of little potion bottles, which are different colors")
	"potion": {"label": "Alchemist", "color": Color(0.66, 0.42, 1.0)},
	# (Ted, Dec 11: "Please add an acorn Blessing for squirrel": DJ Sqrltail_'s acorn, bonking and splitting where it lands)
	"acorn": {"label": "DJ Sqrltail_", "color": Color(1.0, 0.54, 0.12)},
	# (Ted, Dec 15: "a shuriken, or tiny spinning (end-over-end) dagger": the Doom Herald's throwing dagger, herald_dagger.gd)
	"herald_dagger": {"label": "Doom Herald", "color": Color(0.55, 0.49, 1.0)},
	# (Ted, Dec 17: "Please add a new Blessing for the Rainbow Keeper... make her projectiles the multi-colored bubbles":
	# rainbow_bubble.gd; and "please add a Rolling Pin Blessing" for the Sugarwing Seraph: rolling_pin.gd)
	"rainbow_bubble": {"label": "Rainbow Keeper", "color": Color(0.48, 0.94, 0.78)},
	"rolling_pin": {"label": "Sugarwing Seraph", "color": Color(0.85, 0.63, 0.4)},
	# (Dec 22: the six new angels' own)
	"harp_note": {"label": "Harpist", "color": Color(1.0, 0.84, 0.42)},
	"moon_crescent": {"label": "Moon Priestess", "color": Color(0.73, 0.78, 1.0)},
	"coffee_cup": {"label": "Night-shift Guardian", "color": Color(0.88, 0.27, 0.23)},
	"chrome_wheel": {"label": "Heaven's Road Captain", "color": Color(0.77, 0.8, 0.84)},
	"mirror_ball": {"label": "Disco Angel", "color": Color(1.0, 0.48, 0.88)},
	"snowball": {"label": "Snow Angel", "color": Color(0.66, 0.89, 1.0)},
	# (Dec 23: his own: a block of dark stone wired with lit red crystal, circuit_block.gd)
	"circuit_block": {"label": "Master Crafter", "color": Color(1.0, 0.2, 0.14)},
	# (Dec 26: a note of amber light in a turning wave ring, synth_wave.gd)
	"synth_wave": {"label": "The Oddest Cadet", "color": Color(1.0, 0.68, 0.26)},
	# (Dec 31: a ring of brass round a welding arc, arc_spark.gd; a tuning-fork bolt, singing_bolt.gd)
	"arc_spark": {"label": "Blessed Djinn", "color": Color(1.0, 0.85, 0.63)},
	"singing_bolt": {"label": "Valkyrie", "color": Color(0.62, 0.83, 1.0)},
}


static func names() -> Array:
	return KINDS.keys()


static func label(kind: String) -> String:
	return KINDS[kind]["label"]


static func color(kind: String) -> Color:
	return KINDS[kind]["color"]
