# The Wardrobe's pictures of pieces and whole outfits, made ahead of time and shipped with the game (Ted, Dec 9:
# "Even on my beefy computer, the Wardrobe is starting to take quite some time to load up all the thumbnails... if a
# demon wanted to change skins in the middle of a round, having to wait an additional 30 seconds for every option to
# show up isn't terribly realistic", and "thumbnails of single-slot swaps... just show the slot-item by itself... and
# just show full bodies if it will change the whole look").
#
# A piece's card shows the piece ALONE (a halo or horns, a head, an upper or a lower body), drawn in its own outfit's
# colours; a card that swaps the whole outfit shows that whole outfit. Neither depends on what you wear, so
# tools/bake_wardrobe.ps1 draws every one once into assets/wardrobe_thumbs/ (<id>.png) and the Wardrobe loads them at
# once. Only what can't be baked is drawn while you play: saved looks, and the owner-only set (never baked or shipped).
#
# Staleness: the manifest (assets/wardrobe_thumbs/manifest.tres) keeps, for every picture, a hash of the sources that
# draw it (its skin scripts and everything they load, the bits of characters.gd that build a body or a crown, STYLE).
# tests/test_wardrobe.gd fails with "re-bake: <ids>" when one no longer matches. Bump STYLE when the way pictures are
# shot changes (camera, lights, size: outfit_thumbs.gd `shoot`), so they are all made again.
#   ids: "<team>-crown-<crown>", "<team>-head-<head>", "<team>-upper-<piece>", "<team>-lower-<piece>",
#        "<team>-set-<head>-<upper>-<lower>" (a whole outfit with its head's own crown, in its own colours),
#        "<team>-skin-<color>" (a skin color: SKIN_HEAD in it; "own:DeepLure" is "own_DeepLure" here), and
#        "<team>-skinlight-<color>" (the same head in it as the heads in SKIN_LIGHT show it)
extends RefCounted

const Characters = preload("res://scripts/characters.gd")
const SaraSet = preload("res://scripts/sara/sara_set.gd")
const DIR := "res://assets/wardrobe_thumbs"
const MANIFEST := "res://assets/wardrobe_thumbs/manifest.tres"
const STYLE := 1
# Head pictures alone (Dec 11: framed from the chin up at one scale, outfit_thumbs.gd `chin_point`): bump when the way a
# head card is framed changes (CHIN, HEAD_VIEW...), so only the head pictures are made again.
const HEAD_STYLE := 3   # (3, Dec 16: chin found on the face's front silhouette, the neck dropped under a beard or beak)
# Single pictures a change to how they are framed makes come out different, when all the others stay as they are (Dec 24:
# outfit_thumbs.gd `shoot` frames a crown that came out cut, or a head whose hair pushed it aside, once more, and leaves
# no strip of the skull's underside hanging below the dropped neck): bump one's number and only that one is made again.
const RESHOT := {"demon-head-DeepLure": 1, "demon-crown-horns_foxfire": 1, "angel-head-TreetopperDerpy": 1, "angel-head-PegasusKnight": 1,
		"demon-head-DemonBrawler": 1, "demon-head-DemonDerpy": 1, "demon-head-DemonScamp": 1, "demon-head-DemonTrickster": 1,
		"demon-head-DemonCultist": 1, "angel-head-BasicDustAngel": 1, "angel-head-BasicGlowAngel": 1, "demon-head-BasicEmberDemon": 1,
		"demon-head-BasicBurnDemon": 1}
const PIECE_SLOTS := ["crown", "head", "upper", "lower"]
# The head every skin color of a team is shown on (Dec 28; it was a disc of the color before): one of the basic ones, a plain
# face with nothing over the skin.
const SKIN_HEAD := {"angel": "BasicBuzzAngel", "demon": "BasicPonyDemon"}
# One color comes out in two ways: these heads' scripts show it as its hex is, all the others deeper. So there are two
# pictures of each, and the Skin tab has the one that is true for the head you wear (measured Dec 28, tools/skin_colors_view.gd;
# tools/skin_cycle_check.gd says whether the list is right: run it after adding a skin).
const SKIN_LIGHT := ["SysopSeraph", "DoomHerald", "BasicManDemon", "BasicEmberDemon", "BasicBruiserDemon", "BasicLocsDemon",
		"PlagueDoctor", "FoxfireSwindler", "GloatImp", "BrimstoneSaucier", "PanTrickster", "TheoDemon"]
const SkinCycle = preload("res://scripts/skin_cycle.gd")
const SKIN_CYCLE_PATH := "res://scripts/skin_cycle.gd"
# The parts of characters.gd that draw a tall body, and a crown (the rest of it is lists the lead edits every day: a
# change there must not mark every picture stale).
const BODY_CODE := ["_build_tall", "_natural_skin", "_piece_on", "LEGS_IN_UPPER", "_move_legs", "_part_mesh",
	"_mount_wings", "_helper_bones", "_ensure_sway"]
const CROWN_CODE := ["_crown_for", "tilt_crown", "crown_hull", "_crown", "HALO_SHADER", "_halo_mat", "_halo_mesh", "_cone", "_align_y"]
const CHARACTERS_PATH := "res://scripts/characters.gd"
const HORNS_PATH := "res://scripts/horn_crowns.gd"
# (followed from a skin's script: never these. characters.gd is hashed by the parts above; the Wardrobe's own files
# don't draw a piece, nor does what keeps the pieces, whose table of hashes would be hashed into itself and never be right
# (the Horn Mill's horns are kept too); the owner-only set is never baked: OWN_SET)
const OWN_SET := "res://scripts/sara/"
const NOT_FOLLOWED := ["res://scripts/characters.gd", "res://scripts/wardrobe.gd", "res://scripts/outfit_thumbs.gd",
	"res://scripts/wardrobe_pieces.gd", "res://scripts/piece_cache.gd"]


# ---------------- names ----------------

static func path(id: String) -> String:
	return "%s/%s.png" % [DIR, id]


# A piece's own picture (upper and lower by the piece they draw: a listed head standing for its piece is that piece).
static func item_id(role: String, slot: String, value) -> String:
	var v := str(value)
	if slot in ["upper", "lower"]:
		v = Characters.body_piece(v)
	return "%s-%s-%s" % [role, slot, v.replace(":", "_")]


# The whole outfit a set picture shows: the head, the pieces drawn under it, the head's own crown (else the team's
# first), its own colours.
static func set_outfit(role: String, o: Dictionary) -> Dictionary:
	var h := str(o.get("head", ""))
	var out := Characters.classic_outfit(role)
	out["head"] = h
	out["upper"] = Characters._piece_on(str(o.get("upper", h)), h)
	out["lower"] = Characters._piece_on(str(o.get("lower", h)), h)
	if Characters.is_tall(h) and Characters.set_crown(h) != "":
		out["crown"] = Characters.set_crown(h)
	if Characters.SET_SKINS.has(h):
		out["skin"] = Characters.SET_SKINS[h]   # (the Rainbow Keeper's set wears its rainbow)
	return out


static func set_id(role: String, o: Dictionary) -> String:
	var s := set_outfit(role, o)
	return "%s-set-%s-%s-%s" % [role, s["head"], s["upper"], s["lower"]]


# Is this outfit exactly a set picture (its own crown and colours, whatever blessing it throws)?
static func is_set(role: String, o: Dictionary) -> bool:
	var h := str(o.get("head", ""))
	if not Characters.is_tall(h) or str(o.get("skin", "")) != str(Characters.SET_SKINS.get(h, "natural")):
		return false
	var s := set_outfit(role, o)
	for k in ["crown", "head", "upper", "lower"]:
		if k in ["upper", "lower"]:
			if Characters._piece_on(str(o.get(k, "")), str(o["head"])) != s[k]:
				return false
		elif str(o.get(k, "")) != s[k]:
			return false
	return true


# What picking a piece for another body puts on (a FULL OUTFIT SWAP): that piece's own outfit, whatever you wore.
static func swap_outfit(role: String, slot: String, value: String) -> Dictionary:
	return set_outfit(role, Characters.with_body(Characters.classic_outfit(role), slot, value, role))


# Which of a skin color's pictures is what it looks like with this head on.
static func skin_slot(head: String) -> String:
	return "skinlight" if head in SKIN_LIGHT else "skin"


# The outfit a piece's own picture is drawn from (the piece is shown alone): its own outfit; a crown on the outfit
# that brings it, or the team's default head; a skin color ("skin" or "skinlight": skin_slot) on SKIN_HEAD, and
# its "card" says which of the two it is.
static func piece_outfit(role: String, slot: String, value: String) -> Dictionary:
	if slot.begins_with("skin"):
		var worn := swap_outfit(role, "head", SKIN_HEAD[role])
		worn["skin"] = value
		worn["card"] = slot
		return worn
	if slot != "crown":
		return swap_outfit(role, slot, value)
	for t in Characters.tall_names(role) + Characters._tall_all(role):
		if str(Characters.tall_script(t).CROWN) == value:
			return swap_outfit(role, "head", t)
	var o := set_outfit(role, Characters.default_outfit(role))
	o["crown"] = value
	return o


# ---------------- what is baked ----------------

# Every picture the game ships: [{id, role, outfit, show}] ("show": "crown", "head", "upper", "lower" or "all"). The
# listed pieces whose scripts load (a skin still being written is left out until it does), never the owner-only set.
static func jobs() -> Array:
	var out := {}
	for role in ["angel", "demon"]:
		for o in Characters.options("crown", role):
			if not SaraSet.accepts("crown", o[0], role) and o[0] != "none":   # (No halo: a drawn card, wardrobe.gd)
				_job(out, item_id(role, "crown", o[0]), role, piece_outfit(role, "crown", str(o[0])), "crown")
		for slot in Characters.BODY_SLOTS:
			for o in Characters.options(slot, role):
				var v := str(o[0])
				if SaraSet.accepts(slot, v, role) or not Characters.is_tall(v):
					continue
				var whole := swap_outfit(role, slot, v)
				_job(out, item_id(role, slot, v), role, whole, slot)
				_job(out, set_id(role, whole), role, whole, "all")
		for o in Characters.options("skin", role):
			if str(o[0]) != "natural" and not SaraSet.accepts("skin", o[0], role):
				for slot in ["skin", "skinlight"]:
					_job(out, item_id(role, slot, o[0]), role, piece_outfit(role, slot, str(o[0])), "head")
		for m in Characters.matching_sets(role):
			if SaraSet.worn(m[1]) or not Characters.is_tall(str(m[1]["head"])):
				continue
			_job(out, set_id(role, m[1]), role, set_outfit(role, m[1]), "all")
	return out.values()


static func _job(out: Dictionary, id: String, role: String, outfit: Dictionary, show: String) -> void:
	if not out.has(id):
		out[id] = {"id": id, "role": role, "outfit": outfit, "show": show}


# ---------------- the manifest and staleness ----------------

static var _manifest = null


# id -> the hash of the sources its picture was drawn from (what tools/bake_wardrobe.gd last wrote).
static func manifest() -> Dictionary:
	if _manifest == null:
		_manifest = {}
		if ResourceLoader.exists(MANIFEST):
			var r: Resource = load(MANIFEST)
			if r != null and r.has_meta("pictures"):
				_manifest = (r.get_meta("pictures") as Dictionary).duplicate()
	return _manifest


static func save_manifest(pictures: Dictionary) -> void:
	var r := Resource.new()
	var keys := pictures.keys()
	keys.sort()
	var sorted := {}
	for k in keys:
		sorted[k] = pictures[k]
	r.set_meta("pictures", sorted)
	DirAccess.make_dir_recursive_absolute(DIR)
	ResourceSaver.save(r, MANIFEST)
	_manifest = sorted.duplicate()


# The pictures that must be baked again: missing, or drawn from sources that have changed since.
static func stale(every := jobs()) -> Array:
	var have := manifest()
	var out := []
	for j in every:
		if have.get(j["id"], "") != source_hash(j) or not FileAccess.file_exists(path(j["id"])):
			out.append(j["id"])
	out.sort()
	return out


# Baked pictures nothing lists any more (a skin taken out of the Wardrobe).
static func orphans(every := jobs()) -> Array:
	var ids := {}
	for j in every:
		ids[j["id"]] = true
	var out := []
	for f in DirAccess.get_files_at(DIR):
		if f.ends_with(".png") and not ids.has(f.get_basename()):
			out.append(f.get_basename())
	return out


# What drew a saved look (for its picture's name on disk, OutfitThumbs.key): each piece's baked hash, "?" for one that
# isn't baked (the owner-only set's, a skin not baked yet).
static func drawn_by(role: String, o: Dictionary) -> String:
	var have := manifest()
	var parts := PackedStringArray()
	for slot in PIECE_SLOTS:
		parts.append(str(have.get(item_id(role, slot, o.get(slot, "")), "?")).left(10))
	return ",".join(parts)


static var _text := {}   # path -> its source (one bake, one test)


# A hash of everything that draws a picture.
static func source_hash(j: Dictionary) -> String:
	var o: Dictionary = j["outfit"]
	var role: String = j["role"]
	var show: String = j["show"]
	var h := str(o["head"])
	var roots := [Characters.TALL.get(h, "")]
	var code := BODY_CODE.duplicate()
	if show in ["upper", "lower", "all"]:
		roots.append(Characters.TALL.get(Characters._piece_on(str(o[show if show != "all" else "upper"]), h), ""))
	if show == "all":
		roots.append(Characters.TALL.get(Characters._piece_on(str(o["lower"]), h), ""))
	if show == "lower" and Characters.LEGS_IN_UPPER.has(Characters.body_piece(str(o["upper"]))):
		roots.append(Characters.TALL.get(Characters._piece_on(str(o["upper"]), h), ""))
	if show in ["crown", "all"]:
		code += CROWN_CODE
		var own := ""
		var own_s = Characters._crown_owner(str(Characters.head_crown(o)["crown"]), role)   # (only that skin's script is loaded)
		if own_s != null:
			own = (own_s as Script).resource_path
		roots.append(own if own != "" else HORNS_PATH)
	var files := {}
	for r in roots:
		_follow(str(r), files)
	var names := files.keys()
	names.sort()
	var all := PackedStringArray(["style %d" % STYLE, "show %s" % show])
	if show == "head":
		all.append("head style %d" % HEAD_STYLE)
	if RESHOT.has(j["id"]):
		all.append("reshot %d" % RESHOT[j["id"]])
	if role == "demon" and show in ["upper", "all"]:
		all.append("wings open")   # (Dec 20: outfit_thumbs.gd shoot)
	var skin := str(o.get("skin", "natural"))
	if skin != "natural":   # (a skin color's card: the color itself, and for one that moves how it does)
		all.append("%s %s %s" % [o.get("card", "skin"), skin, Characters.skin_hex_of(skin)])
		if SkinCycle.is_cycle(skin):
			for c in ["PERIOD", "EMBER_PERIOD", "colour"]:
				all.append(_chunk(_source(SKIN_CYCLE_PATH), c))
	for n in names:
		all.append(n)
		all.append(_source(n))
	var chars := _source(CHARACTERS_PATH)
	for c in code:
		all.append(_chunk(chars, c))
	return "\n".join(all).sha1_text()


static var _refs := RegEx.create_from_string("res://[A-Za-z0-9_/.\\-]+\\.(?:gd|gdshader|gdshaderinc)")


# (`own`: the owner-only set's files too. Only piece_cache.gd asks for them, for that set's own pieces.)
static func _follow(p: String, files: Dictionary, own := false) -> void:
	if p == "" or files.has(p) or NOT_FOLLOWED.any(func(n): return p.begins_with(n)) or (not own and p.begins_with(OWN_SET)):
		return
	files[p] = true
	for m in _refs.search_all(_source(p)):
		_follow(m.get_string(), files, own)


static func _source(p: String) -> String:
	if not _text.has(p):
		_text[p] = FileAccess.get_file_as_string(p).replace("\r", "") if FileAccess.file_exists(p) else "(missing)"
	return _text[p]


# Forget the sources read (a long-running tool: they may have changed on disk).
static func forget_sources() -> void:
	_text.clear()


# One top-level function or constant of a script's source, up to the next declaration.
static func _chunk(src: String, name: String) -> String:
	var lines := src.split("\n")
	var out := PackedStringArray()
	var on := false
	for l in lines:
		var top := l.begins_with("static func ") or l.begins_with("func ") or l.begins_with("const ") \
				or l.begins_with("static var ") or l.begins_with("var ") or l.begins_with("class ")
		if top:
			if on:
				break
			on = l.begins_with("static func %s(" % name) or l.begins_with("func %s(" % name) \
					or l.begins_with("const %s " % name) or l.begins_with("const %s:" % name)
		if on:
			out.append(l)
	return "\n".join(out) if not out.is_empty() else "(no %s)" % name


# ---------------- building one ----------------

# A character built as the game builds it (characters.gd `_build_tall`), each node marked with the slot that put it
# there ("wslot": head, upper with the wings, lower, crown), so a picture can show one piece alone (`show_only`).
# A classic (KayKit) body is built whole.
# (under Characters.build_lock: the background body builder shares the skin scripts' static state. Godot's Mutex
# is recursive, so Characters.build locking again inside is fine.)
static func build(role: String, outfit: Dictionary, show := "all") -> Node3D:
	Characters.build_lock.lock()
	var rig := _build(role, outfit, show)
	Characters.build_lock.unlock()
	return rig


static func _build(role: String, outfit: Dictionary, show := "all") -> Node3D:
	var light: bool = outfit.get("card", "") == "skinlight"
	outfit = Characters.clean_outfit(outfit, role)
	var head := str(outfit["head"])
	if not Characters.is_tall(head):
		return Characters.build(role, outfit, 1.7)
	var C = Characters
	var rig: Node3D = load("res://scripts/character_rig.gd").new()
	var base := (load(C.DIR + C.SOURCES["Knight"] + ".glb") as PackedScene).instantiate() as Node3D
	var sk: Skeleton3D = C._skeleton_of(base)
	for ch in sk.get_children():
		ch.free()
	base.scale = Vector3.ONE * (1.7 / C.MODEL_HEIGHT)
	base.rotation.y = PI
	rig.add_child(base)
	C.TallRig.apply(base, C.TallRig.WOMAN_IN if C.body_kind(head) == "woman" else 0.0)
	base.scale *= C.TALL_SIZE
	C._helper_bones(sk)
	sk.set_meta("hh_body", C.worn_body(outfit))
	var ps := {}
	for slot in C.BODY_SLOTS:
		ps[slot] = C.tall_script(head if slot == "head" else C._piece_on(str(outfit[slot]), head))
	var s = ps["head"]
	var skin_col: String = C.skin_hex_of(str(outfit["skin"]))
	var moves := SkinCycle.is_cycle(str(outfit["skin"]))
	if light and skin_col != "" and not moves:   # (SKIN_HEAD's shaders make a color linear twice: handed over the other way first, it comes out as it is)
		skin_col = "#" + Color(skin_col).linear_to_srgb().to_html(false)
	var natural: String = skin_col if skin_col != "" else C._natural_skin(s)
	var before := []
	for slot in C.BODY_SLOTS:
		before = sk.get_children()
		ps[slot].add(sk, slot, role, skin_col if ps[slot] == s else natural)
		_mark(sk, before, slot)
	before = sk.get_children()
	C._move_legs(sk, role, str(outfit["upper"]), str(outfit["lower"]), skin_col if ps["lower"] == s else natural)
	_mark(sk, before, "lower")
	C._ensure_sway(sk, [ps["upper"], ps["lower"]])
	var head_att := BoneAttachment3D.new()
	head_att.bone_name = "head"
	sk.add_child(head_att)
	var crown := str(C.head_crown(outfit)["crown"])
	head_att.add_child(C.tilt_crown(C._crown_for(crown, role, false, C.crown_hull(crown, role, s)), s))
	head_att.set_meta("wslot", "crown")
	var wings: Node3D = ps["upper"].wings(skin_col if str(outfit["skin"]).begins_with(C.OWN_SKIN) else outfit["skin"])
	before = sk.get_children()
	C._mount_wings(sk, base, wings)
	_mark(sk, before, "upper")
	rig.tall = true
	rig.tall_body = ps["lower"]
	rig.setup(base.find_children("*", "AnimationPlayer", true, false)[0], wings, role)
	rig.set_meta("wupper", C.body_piece(str(outfit["upper"])))
	SkinCycle.dress(rig, str(outfit["skin"]))
	if light and moves:
		for d in rig.get_node("SkinCycle").drive:
			d[2] = "srgb" if d[2] == "raw" else d[2]
	show_only(rig, show)
	return rig


static func _mark(sk: Skeleton3D, before: Array, slot: String) -> void:
	for n in sk.get_children():
		if not n in before and not n.has_meta("wslot"):
			n.set_meta("wslot", slot)


# Show one slot's nodes ("all": every one). The Rogue's and Barbarian's legs are drawn with their upper body
# (Characters.LEGS_IN_UPPER): their upper picture leaves the legs out, their lower picture is the legs.
static func show_only(rig: Node3D, show: String) -> void:
	var found := rig.find_children("*", "Skeleton3D", true, false)
	if found.is_empty():
		return
	var sk: Skeleton3D = found[0]
	for n in sk.get_children():
		if n is Node3D and n.has_meta("wslot"):
			n.visible = show == "all" or n.get_meta("wslot") == show
	var u := str(rig.get_meta("wupper", ""))
	if not Characters.LEGS_IN_UPPER.has(u):
		return
	var mi := sk.get_node_or_null(str(Characters.LEGS_IN_UPPER[u][0])) as MeshInstance3D
	if mi == null:
		return
	if not mi.has_meta("whole"):
		mi.set_meta("whole", mi.mesh)
	var whole: Mesh = mi.get_meta("whole")
	var part: float = Characters.LEGS_IN_UPPER[u][1]
	if show == "upper" or show == "lower":
		mi.mesh = Characters._part_mesh(whole, part, show == "lower")
		mi.visible = mi.mesh != null
	else:
		mi.mesh = whole
