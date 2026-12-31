# How the pieces of a map are made, its hills and the scenery round it, all but in it: the one way, whoever asks (main.gd and its workers, the copies of
# the game without a window, the tools and tests). In a file of its own because of those copies (piece_copies.gd): each has to read whatever this needs
# before it can make its first piece, and main.gd with all it brings along, the menus, the round, online play, was nearly half of that (Dec 31: 2.5 of
# 5.7 s). So nothing may be preloaded here that a piece doesn't need.
extends RefCounted

const Models = preload("res://scripts/models.gd")
const MapData = preload("res://scripts/map_data.gd")
const MapCache = preload("res://scripts/map_cache.gd")
const Finished = preload("res://scripts/finished_pieces.gd")
const HollowBuildings = preload("res://scripts/hollow_buildings.gd")
const PropLib = preload("res://scripts/prop_library.gd")
const GroundBlock = preload("res://scripts/ground_block.gd")
const Terrain = preload("res://scripts/terrain.gd")
const Drape = preload("res://scripts/drape.gd")
const Backdrop = preload("res://scripts/backdrop.gd")
const LightDim = preload("res://scripts/light_dim.gd")
const Bouncy = preload("res://scripts/bouncy.gd")
const Shrine = preload("res://scripts/shrine.gd")

# The types of piece made here; the others (a prop, a checkpoint, a spawn) are main.load_map's.
const MADE_AHEAD := ["ground", "building", "model", "shrine", "bouncy", "bouncy_super"]


# A piece of a map of one of these types, all but in it: the one way they are made, whoever asks. Touches
# neither the tree nor a node of the game's, so a worker may do it (main._warm_pieces).
# (map_cache.gd puts back what the scripts made of it in an earlier run, or keeps what they make now.)
static func node(p: Dictionary, terrain: Dictionary, later := false) -> Node3D:
	return Finished.piece(p, terrain, make, later)   # (as it stood when it was last made: finished_pieces.gd)


static func make(p: Dictionary, terrain: Dictionary) -> Node3D:
	var pos := MapData.vec(p["pos"])
	match p["type"]:
		"ground":
			var gb := GroundBlock.from_piece(p, not terrain.is_empty())   # (on hills a privacy fence is built by Drape.ground, once)
			gb.position = pos
			gb.rotation = MapData.rot_rad(p)
			Drape.ground(gb, gb.transform, terrain, MapCache.key(p, terrain) if MapCache.enabled else "")   # (lies on the hills: Dec 2)
			return gb
		"building":
			var hb := HollowBuildings.make(p["kind"], int(p.get("look", 0)), p.get("sign"))   # (the shop's own name)
			hb.position = pos
			hb.rotation = MapData.rot_rad(p)
			if HollowBuildings.is_of(p["kind"], "Trees") and HollowBuildings.Trees.Palms.PALMS.has(p["kind"]) and hb.has_node("Coconuts"):
				hb.get_node("Coconuts").free()   # (in a game its coconuts are real props: PLACED_PROPS)
			hb.scale = MapData.vec(p["size"]) if p.has("size") else Vector3.ONE
			if p.has("color") and p["kind"] in HollowBuildings.CURBS:
				Models.tint(hb, Color(p["color"]), int(p.get("look", 0)))
			elif p.has("color") and p["kind"] in HollowBuildings.PLAYGROUND:
				HollowBuildings.Playground.paint(hb, Color(p["color"]))
			elif p.has("color") and p["kind"] in HollowBuildings.RIDES:
				HollowBuildings.Rides.recolor(hb, Color(p["color"]))
			elif p.has("color") and p["kind"] in ["disco_ball", "disco_ball_stand"]:
				HollowBuildings.Disco.recolor(hb, Color(p["color"]))
			elif p.has("color") and PropLib.ChoirColors.label(p["kind"], int(p.get("look", 0))) != "":   # (Dec 28; the signs: Dec 29)
				HollowBuildings.ChoirPieces.paint(hb, p["kind"], int(p.get("look", 0)), Color(p["color"]))
			if p.get("still", false) == true and p["kind"] in HollowBuildings.RIDES:
				HollowBuildings.Rides.set_still(hb, true)   # (Ted, Dec 10: a ride that stands still)
			if p.get("dry", false) == true and p["kind"] in HollowBuildings.FOUNTAINS:
				HollowBuildings.Playground.set_flowing(hb, false)   # (Ted, Dec 10: a fountain turned off)
			if p["kind"] == "darkhouse":
				HollowBuildings.Darkhouse.set_beam(hb, p.get("beam", "dark"))   # (Ted, Dec 15: darkness or flames)
				HollowBuildings.Darkhouse.set_gloom(hb, p.get("gloom", false) == true)   # (Ted, Dec 22: it darkens the day)
			if p["kind"] == "dance_floor":
				hb.set_tempo(int(p.get("tempo", HollowBuildings.DanceFloor.TEMPO)))   # (Dec 21: stopped, slow, fast)
			if p.has("fire"):
				HollowBuildings.Firepit.set_fire(hb, p["fire"])   # (Dec 22: out, or dusk to dawn)
			if HollowBuildings.is_of(p["kind"], "HotTub"):
				HollowBuildings.HotTub.set_up(hb, p)   # (its lights and jets: Dec 25)
			if HollowBuildings.is_of(p["kind"], "Blankets"):
				HollowBuildings.Blankets.set_up(hb, p)   # (how it lies: Dec 27)
			if HollowBuildings.is_of(p["kind"], "Stickers"):
				HollowBuildings.Stickers.set_up(hb, p)   # (what it says: Dec 27)
			if p["kind"] == "resort_pool":
				load("res://scripts/resort_hotel_pool.gd").set_up(hb, p)   # (its bars and its sign: Dec 25)
			LightDim.apply_piece(hb, p)   # (a lamp's Brightness)
			HollowBuildings.size(p["kind"])   # (asked as it goes in: some kinds build their first look, or all, to know it, and what they built is kept with the piece)
			return hb
		"model":
			var sc: Vector3 = MapData.vec(p["size"]) if p.has("size") else Vector3.ONE
			Models.set_style(p)
			var body := Models.make_row(p["model"], sc, int(p.get("repeat", 1)), int(p.get("repeat2", 1)), int(p.get("look", 0)),
					not p.has("color"), MapData.rot_rad(p).y)   # (long rows drawn as one batch: Models._batched_row)
			Models.set_style({})
			if p.has("color"):
				if Models.is_rug(p["model"]):
					Models.recolor(body, Color(p["color"]))   # a rug in its chosen colour
				else:
					Models.tint(body, Color(p["color"]), int(p.get("look", 0)))
			if p.get("lights", false):
				body.add_child(Models.car_lights(p["model"], sc))
			LightDim.apply_piece(body, p)   # (a lamp's Brightness)
			body.position = pos
			body.rotation = MapData.rot_rad(p)
			return body
		"bouncy", "bouncy_super":
			var b := Bouncy.new()
			b.super_bouncy = p["type"] == "bouncy_super"
			b.skin = int(p.get("look", 0))
			b.build()
			b.position = pos
			return b
		"shrine":
			var sh := Shrine.new()
			sh.build()
			sh.position = pos
			return sh
	return null


# The hills of a map that has any (else null) and the scenery round it, not in the tree: made on a worker as its pieces are.
static func round_about(m: Dictionary, later := false) -> Array:
	var was := Models.festive
	Models.festive = m["weather"] == "snow"
	var half: float = m["size"]
	var hills: Node3D = null
	var what := about(m)
	if what.size() > 1:
		var h := Terrain.unpack(m["terrain"])
		hills = Finished.thing(what[1], func(): return bare_hills(m, h), later)
		Terrain.listen(hills, m["terrain"], h)
	var hole := 0.0 if hills == null else half + 1.5
	var far := Finished.thing(what[0], func(): return Backdrop.make(m["backdrop"], half, str(m.get("name", "")), hole, ground_color(m), MapData.MapEdge.of(m), m.get("snowed", false),
			m["pieces"]), later)
	Models.festive = was
	return [hills, far]


# What these two are known by: all that decides how they look. [the scenery's, the hills' if there are any]
static func about(m: Dictionary) -> Array:
	var bare: bool = m.get("terrain", {}).is_empty()
	var half: float = m["size"]
	var out := [["scenery", m["backdrop"], half, str(m.get("name", "")), 0.0 if bare else half + 1.5, ground_color(m).to_html(), m.get("outline", []), m.get("snowed", false),
			hash(JSON.stringify(m["pieces"])) if m["backdrop"] == "haven" else 0]]
	if not bare:
		out.append(["hills", JSON.stringify(m["terrain"]).sha1_text()])
	return out


static func bare_hills(m: Dictionary, h: PackedFloat32Array) -> Node3D:
	var n := Terrain.bare(m["terrain"], m["weather"] == "snow", h)
	n.set_meta("no_holes", true)
	return n


static func ground_color(m: Dictionary) -> Color:
	var c := Color(m["ground_color"])
	return c.lerp(Color(0.92, 0.94, 0.98), 0.75) if m["weather"] == "snow" else c   # (snow on the ground)
