# The Sara set: one person's own look, a slot of each kind (head, upper, lower, crown, skin, trail) and a matching set
# for each team. Only its owner's game lists it in the Wardrobe (its options, the matching set, their pictures);
# nobody else's game lists, pictures or names it. Every game still ACCEPTS its ids (Characters.clean_outfit), so when
# the owner wears it online, everyone sees it drawn.
#
# The owner is a machine: the sha256 of "halos-and-horns:sara:" + OS.get_unique_id(). Only the hash is kept here.
# To hand the set over, replace the hash in OWNERS with the new owner's (one line; get it by running
#   print(("halos-and-horns:sara:" + OS.get_unique_id()).sha256_text())
# on their machine, or on Windows without Godot, in PowerShell (the same id: the hardware profile's GUID):
#   $g=(Get-ItemProperty 'HKLM:\SYSTEM\CurrentControlSet\Control\IDConfigDB\Hardware Profiles\0001').HwProfileGuid
#   -join ([Security.Cryptography.SHA256]::Create().ComputeHash([Text.Encoding]::UTF8.GetBytes('halos-and-horns:sara:'+$g)) | % { $_.ToString('x2') })
# ) and bump OutfitThumbs.VERSION so the old owner's cached pictures are not reused.
# A big Windows upgrade can give the same PC a new id (Dec 29). So the owner's game notes with its progress that the set is
# theirs (Progress.keep_own_set), and goes by that when the id is no longer in the list. (After a hand-over, the old owner's
# game would still have that note.)
#
# The pieces: scripts/sara/sara_body.gd (her face, hair and figure, both teams), sara_angel.gd and sara_demon.gd
# (each team's extras: head / upper / lower / crown / wings / trail). Either of those may be missing: every call
# into them goes through has_method, so a missing piece never breaks a build.
extends RefCounted

const OWNERS := [
	"858266c016e5f872e1f134bbd5952e4d7b53428dc785c0642a2973f840681ad3",   # her PC (handed over Dec 3)
	"52fc579c8a1f8252dad96d5b3c6394315c1e6f8eed9e0619b42df6a22773b721",   # the same PC after its Windows upgrade of Dec 29
]
const SALT := "halos-and-horns:sara:"

# The ids. Characters registers them; clean_outfit accepts them from anyone.
const NAME := "Sara"
const CROWN := "sara_crown"
const SKIN := "sara"
const TRAILS := {"angel": "sara_pixie", "demon": "sara_hearts"}
const SLOTS := ["head", "upper", "lower"]
const ANGEL := "res://scripts/sara/sara_angel.gd"
const DEMON := "res://scripts/sara/sara_demon.gd"
# Her tall set (Ted, Dec 6: remodelled on the tall body; scripts/sara/tall/). Each team's is one whole tall body
# (Characters.TALL) with its own crown; the set above stays as "Sara (classic)", hers to pick either.
const TALL_BODY := {"angel": "SaraAngel", "demon": "SaraDemon"}
const TALL_CROWN := {"angel": "sara_tall_halo", "demon": "sara_tall_horns"}
const TALL_PATHS := {"angel": "res://scripts/sara/tall/sara_angel_tall.gd", "demon": "res://scripts/sara/tall/sara_demon_tall.gd"}
# What the Wardrobe calls each team's set (Dec 17, its owner's names; the ids above are unchanged).
const LABELS := {"angel": "Purple Pixie", "demon": "Violet Vixen"}
const CROWN_LABELS := {"angel": "Purple Pixie's Halo", "demon": "Violet Vixen's Horns"}


static func has_tall(role: String) -> bool:
	return ResourceLoader.exists(TALL_PATHS[role])

# Her skin, as seen: the Wardrobe's pale tone ("Fair", Characters SKINS "pale"), both teams (Dec 17, its owner's note:
# pale as the default; it was a warm #f0c7a8, the demon a lilac-rose #e3b7cf). The demon's is sara_demon.gd's call
# (`palette()["skin"]`), this until it says otherwise.
const SKIN_COLOURS := {"angel": "#f2dcc8", "demon": "#f2dcc8"}
# Trail colours (the wardrobe's swatch and, for the demon, the flying flames' tint until sara_demon.gd has its own).
const TRAIL_COLOURS := {"sara_pixie": "#c9a3ff", "sara_hearts": "#ff5fa2"}

static var force_owned = null   # tests: true or false overrides the machine check (null: the real check)
static var base_only := false   # previews: her own body and head only, no team extras
static var _owned = null        # the machine check, made once


static func owned() -> bool:
	if force_owned != null:
		return bool(force_owned)
	if _owned == null:
		var progress = load("res://scripts/progress.gd")
		_owned = (SALT + progress._id()).sha256_text() in OWNERS
		if _owned:
			progress.keep_own_set()
		else:
			_owned = bool(progress.data()["own_set"])
	return _owned


# Any of the set's ids for that slot and team (accepted from anyone, whoever owns it).
static func accepts(slot: String, value, role: String) -> bool:
	if typeof(value) != TYPE_STRING:
		return false
	match slot:
		"head", "upper", "lower":
			return value == NAME or value == TALL_BODY.get(role, "")
		"crown":
			return value == CROWN or value == TALL_CROWN.get(role, "")
		"skin":
			return value == SKIN
		"trail":
			return value == TRAILS.get(role, "")
	return false


# The Wardrobe's extra options for a slot: [id, label], or none at all when this isn't the owner's game.
static func options(slot: String, role: String) -> Array:
	if not owned():
		return []
	var tall := has_tall(role)
	match slot:
		"head", "upper", "lower":
			return ([[TALL_BODY[role], LABELS[role]]] if tall else []) + [[NAME, LABELS[role] + " (Classic)"]]
		"crown":
			var classic: String = CROWN_LABELS[role]
			return ([[TALL_CROWN[role], classic]] if tall else []) + [[CROWN, classic + " (Classic)"]]
		"skin":
			return [[SKIN, LABELS[role]]]
		"trail":
			return [[TRAILS[role], "Pixie Dust" if role == "angel" else "Hearts"]]
	return []


# The whole set for a team (the classic one), and the tall one.
static func outfit(role: String) -> Dictionary:
	return {"crown": CROWN, "head": NAME, "upper": NAME, "lower": NAME, "skin": SKIN, "trail": TRAILS[role]}


static func tall_outfit(role: String) -> Dictionary:
	var b: String = TALL_BODY[role]
	return {"crown": TALL_CROWN[role], "head": b, "upper": b, "lower": b, "skin": SKIN, "trail": TRAILS[role]}


# The Wardrobe's matching sets ([label, outfit]), only in the owner's game.
static func matching_sets(role: String) -> Array:
	if not owned():
		return []
	return ([[LABELS[role], tall_outfit(role)]] if has_tall(role) else []) + [[LABELS[role] + " (Classic)", outfit(role)]]


# Does this outfit wear any of it? (OutfitThumbs won't draw such a picture in anyone else's game.)
static func worn(o: Dictionary) -> bool:
	for slot in o:
		if accepts(slot, o[slot], "angel") or accepts(slot, o[slot], "demon"):
			return true
	return false


static func skin_hex(role: String) -> String:
	var p := palette(role)
	return str(p.get("skin", SKIN_COLOURS[role]))


static func trail_hex(trail: String) -> String:
	return TRAIL_COLOURS.get(trail, "")


# The team's extras script (sara_angel.gd / sara_demon.gd), or null if it isn't there yet.
static var _pieces := {}


static func piece(role: String) -> Script:
	if base_only:
		return null
	if not _pieces.has(role):
		var path := ANGEL if role == "angel" else DEMON
		_pieces[role] = load(path) if ResourceLoader.exists(path) else null
	return _pieces[role]


# Call a team piece's static func if it has one; `fallback` if not.
static func call_piece(role: String, fn: String, args: Array, fallback = null):
	var s := piece(role)
	if s != null and s.has_method(fn):
		return s.callv(fn, args)
	return fallback


# Colours the team piece wants on her base body (sara_body.gd reads these): see sara_body.gd PALETTE for the keys.
static func palette(role: String) -> Dictionary:
	var p = call_piece(role, "palette", [role], {})
	return p if typeof(p) == TYPE_DICTIONARY else {}
