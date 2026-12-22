# Builds a body for the view tools from a spec, the way Characters.build does:
#   "kk:Knight"  "kk:Knight:bare"         a KayKit character (a matching set, its head and upper bare or not)
#   "Treetopper"                            a tall body registered in Characters.TALL
#   "res://scripts/tall/....gd"             a tall body's script that isn't registered (yet): built as _build_tall does
extends RefCounted

const Characters = preload("res://scripts/characters.gd")
const Bodies = preload("res://scripts/bodies.gd")
const TallRig = preload("res://scripts/tall_rig.gd")


static func role_of(spec: String, def := "angel") -> String:
	if spec.begins_with("mix:"):
		return Characters.tall_info(spec.trim_prefix("mix:").get_slice("+", 0))[0]
	if spec.begins_with("kk:"):
		return "angel" if spec.get_slice(":", 1) in Characters.TEAM_CHARS["angel"] else "demon"
	if spec.begins_with("res://"):
		return load(spec).ROLE
	if Characters.TALL.has(spec):
		return load(Characters.TALL[spec]).ROLE
	return def


static func make(spec: String, skin := "natural", crown := "") -> Node3D:
	var role := role_of(spec)
	if spec.begins_with("mix:"):   # mix:Head+Upper+Lower (Wardrobe names; an outfit the Wardrobe could make)
		var p := spec.trim_prefix("mix:").split("+")
		return Bodies.make(role, {"head": p[0], "upper": p[1], "lower": p[2], "skin": skin, "trail": "",
				"crown": crown if crown != "" else Characters.default_outfit(role)["crown"]})
	if spec.begins_with("kk:"):
		var c := spec.get_slice(":", 1)
		var bare := spec.ends_with(":bare")
		var o := Characters.default_outfit(role)
		o["head"] = c + (":bare" if bare else "")
		o["upper"] = c + (":bare" if bare else "")
		o["lower"] = c
		o["skin"] = skin
		return Bodies.make(role, o)
	if not spec.begins_with("res://"):
		var s0 = load(Characters.TALL[spec])
		var o := {"head": spec, "upper": spec, "lower": spec, "skin": skin, "trail": "",
				"crown": crown if crown != "" else (Characters.set_crown(spec) if Characters.set_crown(spec) != "" else Characters.default_outfit(role)["crown"])}
		return Bodies.make(role, o)
	# an unregistered tall script: Characters.build + _build_tall by hand
	var s = load(spec)
	var rig: Node3D = load("res://scripts/character_rig.gd").new()
	var base := (load(Characters.DIR + Characters.SOURCES["Knight"] + ".glb") as PackedScene).instantiate() as Node3D
	var sk: Skeleton3D = base.find_children("*", "Skeleton3D", true, false)[0]
	for ch in sk.get_children():
		ch.free()
	base.scale = Vector3.ONE * (Bodies.BODY_HEIGHT / Characters.MODEL_HEIGHT)
	base.rotation.y = PI
	rig.add_child(base)
	# (a woman's narrower shoulders: by what the script is built on)
	var woman := false
	for w in ["tall_figure.gd", "tall_rogue", "tall_mage", "lightkeeper", "treetopper", "deeplure", "sara"]:
		woman = woman or spec.contains(w) or s.source_code.contains(w)
	woman = woman and not s.source_code.contains("tall_figure_m.gd")
	TallRig.apply(base, TallRig.WOMAN_IN if woman else 0.0)
	Characters._helper_bones(sk)
	base.scale *= Characters.TALL_SIZE
	var skin_col := ""
	for k in Characters.SKINS:
		if k[0] == skin:
			skin_col = k[2]
	for slot in ["head", "upper", "lower"]:
		s.add(sk, slot, role, skin_col)
	var head_att := BoneAttachment3D.new()
	head_att.bone_name = "head"
	sk.add_child(head_att)
	var ck: String = crown if crown != "" else (s.CROWN if s.CROWN != "" else Characters.default_outfit(role)["crown"])
	head_att.add_child(Characters._crown_for(ck, role, false, s.hull()))
	var wings: Node3D = s.wings(skin)
	Characters._mount_wings(sk, base, wings)
	rig.tall = true
	rig.tall_body = s
	rig.setup(base.find_children("*", "AnimationPlayer", true, false)[0], wings, role)
	if Bodies.scale_for(role) != 1.0:
		rig.scale = Vector3.ONE * Bodies.scale_for(role)
	return rig
