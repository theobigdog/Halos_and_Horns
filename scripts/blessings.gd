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
}


static func names() -> Array:
	return KINDS.keys()


static func label(kind: String) -> String:
	return KINDS[kind]["label"]


static func color(kind: String) -> Color:
	return KINDS[kind]["color"]
