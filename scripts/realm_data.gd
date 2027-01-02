# What the realm map, Surprise me and the vote know of each map: its card's words and pictures, and its place on the big
# pictures (assets/realms/realms.json, made with them). A new built-in map needs a line here, its two pictures and a place
# there: tests/test_realm_map.gd says what is missing. A map without one still shows up, in the harbor.
extends RefCounted

const MapData = preload("res://scripts/map_data.gd")
const PLACES := "res://assets/realms/realms.json"

# Id (as in realms.json) -> [where on the drawing, size, time of day, sky, era, what it is, the words under its two pictures].
# The pictures: assets/realms/cards/<id>_1.webp and _2 (from the game itself: tools/realm_cards.sh).
const CARDS := {
	"cloud_nine": ["a cloud of its own, right by her hem", "72 m across", "Morning", "Sunny", "any",
			"A round garden in the sky, with marble paths, golden trees and a gate you have to queue for.", "The arrivals gate", "The cascade"],
	"snowed_in": ["high on the left wing, because it's cold up there", "68 m across", "Dusk", "Snow", "old",
			"A tiny mountain village under deep snow, with string lights and a frozen pond.", "The campfire", "The pond"],
	"day_care": ["in her arms. Nap time is contagious", "44 m across, 14 m high", "Nap time", "Indoors", "new",
			"A nursery built for giants. The blocks and cribs are huge, and you run around at mouse height.", "The carousel", "The slide"],
	"choir": ["up on the right wing, where nobody minds the scales", "57 m across", "Evening", "Indoors", "old",
			"Heaven's opera house, on a ten-minute break that began an hour ago. Bump into a harp and it sounds, demon or not.", "The Great Organ", "The foyer"],
	"playground": ["the top loop", "56 m across", "Day", "Clear", "new",
			"The very first map: a small green field with big blocks. Great for trying out your worst ideas.", "The blocks", "The field"],
	"yard_sale": ["the other side of the loop", "62 m across", "Saturday morning", "Sunny", "new",
			"A quiet street on yard-sale day. The whole house is out on the lawn, so a sofa on the grass is perfectly normal.", "The street", "The cul-de-sac"],
	"last_call": ["the crossing", "72 m across", "Night", "Rain", "new",
			"A rainy city street after midnight: neon, puddles, taxis and a night market.", "The night market", "The school bus"],
	"museum": ["the long stroke, in the quietest park", "53 m across", "Closing time", "Indoors", "new",
			"A museum at closing time. A mop bucket on a pedestal is exactly as suspicious as the vase next to it.", "The great hall", "Modern art"],
	"halo_works": ["on her halo, where else?", "55 m across", "Morning shift", "Indoors", "new",
			"The factory where every halo in heaven is pressed, polished and boxed. Count the boxes twice.", "The Great Press", "The packing hall"],
	"lost_found": ["at her feet, where everything ends up sooner or later", "56 m across", "Noon", "Indoors", "new",
			"Heaven's lost property: a barn full of what nobody came back for, and one mountain of single socks. Climb it, or slide down it.", "Mount Sock", "Lost at Sea"],
	"restless": ["the bottom bowl", "64 m across", "Night", "Fog", "old",
			"A walled graveyard with a chapel, a hedge maze and a pumpkin patch. The residents are light sleepers.", "The chapel", "The pumpkin patch"],
	"battle": ["the rocky arm, which both sides want", "64 m across", "Dusk", "Clear", "old",
			"Half of it is a village with a castle and a tavern, the other half is hell already. Hold the bridge of bones, or hide under it.", "The bone bridge", "The wrong side of town"],
	"stairway": ["a stray cloud below the left wing. Mind the gap", "60 m across, 40 m high", "Day", "Clear", "any",
			"The stairway to Heaven, closed for repairs. Angels hop up the clouds, demons ride the vents, and the ramps are for everybody.", "The foot of the stairs", "The top landing"],
	"last_resort": ["the tail that runs into the sea", "76 m across", "Noon", "Sunny", "new",
			"A holiday island where both sides take a day off. The hot tub is lava.", "From above", "The dock"],
	"no_refunds": ["the wing, where the ground is good and flat", "65 m across", "Dusk", "Embers", "new",
			"Hell's traveling funfair. The rides are real, the prizes are not, and the ticket booth will be back in five minutes.", "The Line", "The big wheel"],
	"well_done": ["the mouth", "49 m across", "Dinner time", "Indoors", "new",
			"The kitchen of hell's best restaurant, with ovens you can run through and a walk-in freezer to cool off in.", "The kitchen", "The dining room"],
	"take_number": ["the lower lip. The line goes all the way along it", "52 m across", "Office hours", "Indoors", "new",
			"Hell's waiting room. Now serving number 7. Your ticket says 4,881,206. Please remain seated.", "The waiting room", "The cubicles"],
	"undercroft": ["deep in the belly", "57 m across", "Torchlight", "Indoors", "old",
			"The dungeon under a castle: a great hall, cells, a treasure room, and no dead ends to get cornered in.", "The great hall", "The treasure room"],
	"lava_swamp": ["the chest, between his own ribs", "76 m across", "Red sky", "Hot", "any",
			"A burnt swamp with giant ribs (guess whose), stepping stones, and a tree stump you can walk into.", "The ribs", "The burnt stump"],
	"ash_island": ["the tip of the tail, which nearly fits back on", "84 m across", "Day", "Cloudy", "old",
			"A gray island with one huge dead tree, a dark tower, and lava creeping between the rocks.", "The dead tree", "From above"],
}
enum { SPOT, SIZE, TIME, SKY, ERA, LINE, CAPTION }

# Community maps that have a card too (Dec 26). They stay in the harbor; the card is the game's own and goes by the map's NAME,
# which stands where the others say where they lie: saving the map again keeps it, giving it another name loses it. (By the name,
# because that is all a guest is sent of a community map: map_vote.gd.) The rest as above, and the pictures lie with the others:
# tools/realm_cards.sh <id> <the map's file>.
const HARBOR_CARDS := {
	"battleground": ["Battleground", "64 m across", "Dusk", "Clear", "old",
			"A medieval village on one side, hell on the other, and a bridge of bones between them. The tavern is still open.", "The bone bridge", "The wrong side of town"],
	"holy_haven": ["Muffy's Holy Haven", "104 m across", "Day and night", "Sunny", "any",
			"A small town in heaven, with a carousel, a chapel and very polite ghosts. A whole day takes five minutes.", "The chapel by night", "The carousel"],
}

static var _doc := {}
static var _heads := {}     # community maps: path -> [its time, what its file says of it]


# realms.json, with every shape as points.
static func doc() -> Dictionary:
	if _doc.is_empty():
		var raw = JSON.parse_string(FileAccess.get_file_as_string(PLACES))
		if not raw is Dictionary:
			return {}
		for land in raw["lands"].values():
			land["outline"] = land["outline"].map(_points)
			for m in land["maps"] + land["ideas"] + land["open"]:
				m["shape"] = m["shape"].map(_points)
		for k in ["harbor", "hall"]:
			raw[k]["outline"] = raw[k]["outline"].map(_points)
		_doc = raw
	return _doc


static func _points(flat: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in range(0, flat.size() - 1, 2):
		out.append(Vector2(flat[i], flat[i + 1]))
	return out


# A built-in map's place: {"id", "land", "at", "label", "shape"}, or {} if it has none.
static func place(path: String) -> Dictionary:
	var d := doc()
	for land in d.get("lands", {}):
		for m in d["lands"][land]["maps"]:
			if m["path"] == path:
				return {"id": m["id"], "land": land, "at": Vector2(m["at"][0], m["at"][1]),
						"label": [float(m["label"][0]), float(m["label"][1]), str(m["label"][2])], "shape": m["shape"][0]}
	return {}


# In the middle of a line: no capital, but for a day of the week.
static func _small(words: String) -> String:
	return words if words.begins_with("Saturday") else words.to_lower()


# The id in HARBOR_CARDS of a community map with this name, or "". (Two files with the same name are listed as "Name  [file]":
# MapData.list_maps.)
static func harbor_id(name: String) -> String:
	for id: String in HARBOR_CARDS:
		if HARBOR_CARDS[id][SPOT] == name.get_slice("  [", 0):
			return id
	return ""


# A map as a card shows it: {"path", "name", "land", "under", "pic", "by"}. `path` "" with `by`: somebody else's community map.
static func card(path: String, name: String, by := "") -> Dictionary:
	var at := place(path) if path != "" else {}
	if at.is_empty():
		var id := harbor_id(name)
		return {"path": path, "name": name, "land": "harbor", "by": by, "under": "Community Harbor" + (", by " + by if by != "" else ""),
				"pic": "cards/%s_1" % id if id != "" else ""}
	var words: Array = CARDS.get(at["id"], [])
	var land: String = {"angel": "Holy Horizon", "amp": "Human Heartland", "demon": "Heinous Hellscape"}[at["land"]]
	return {"path": path, "name": name, "land": at["land"], "by": "", "under": land + (", " + _small(words[TIME]) if not words.is_empty() else ""),
			"pic": "cards/%s_1" % at["id"]}


# What a community map's file says of itself. (All of it is read and parsed: `keep` what a background task has read.)
static func head(path: String) -> Dictionary:
	var at := FileAccess.get_modified_time(path)
	var was: Array = _heads.get(path, [])
	if was.is_empty() or was[0] != at:
		was = [at, read_head(path)]
		_heads[path] = was
	return was[1]


static func known(path: String) -> bool:
	return _heads.has(path) and _heads[path][0] == FileAccess.get_modified_time(path)


static func keep(path: String, at: int, what: Dictionary) -> void:
	_heads[path] = [at, what]


# {} if it can't be read. (May run on a background task: it touches nothing here.)
static func read_head(path: String) -> Dictionary:
	var text := MapData.read_text(path)
	var raw = JSON.parse_string(text) if text != "" and text.length() <= MapData.MAX_BYTES else null
	if not raw is Dictionary or not raw.get("pieces") is Array:
		return {}
	var half = raw.get("size")
	return {"by": MapData._text(raw.get("author"), "", 40), "saved_by": MapData._text(raw.get("saved_by"), "", 16), "half": clampf(float(half) if typeof(half) in [TYPE_FLOAT, TYPE_INT] else 28.0, 5.0, 500.0),
			"time": MapData._text(raw.get("time"), "day", 12), "weather": MapData._text(raw.get("weather"), "clear", 16), "pieces": raw["pieces"].size(),
			"shrine": raw["pieces"].any(func(p): return p is Dictionary and str(p.get("type", "")) == "shrine")}
