# Her demon's head on the tall body (the owner-only set): Vesper's head (vesper_head.gd, shared, not copied, so the two stay
# one face) on the women's shared skull, with green-grey eyes that glow faintly of their own; her skin is the outfit's. Dark
# makeup over it, and hair of her own: a deep blue-violet cap parted down the back, high pigtails, jagged bangs, a thin
# braid before each ear (demon_hair.gd; until Dec 30 it was Vesper's sleek cap in violet with the angel's low pigtails and
# teal bows).
#
#   add(sk, role, palette)  the head, neck, ears, hair and studs on the skeleton (palette overrides PALETTE keys)
#   hull()                  points of her head and her hair's cap above y 1.97 in head-bone space (her horns fit to it)
#   ANCHORS                 model-space rest points for the outfit (earlobes, ties, crown, nape)
#   NECK                    the neck table (the outfit's choker and collar are fitted to it)
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const WF = preload("res://scripts/tall/woman_face.gd")
const VH = preload("res://scripts/tall/vesper_head.gd")
const AH = preload("res://scripts/sara/tall/angel_head.gd")
const Hair = preload("res://scripts/sara/tall/demon_hair.gd")

const NECK := [[1.84, 0.083], [1.9, 0.078], [1.918, 0.0665], [1.95, 0.0635], [2.04, 0.063]]   # (VH.NECK)
const DC := VH.DC
const GROW := VH.GROW
const PIVOT := VH.PIVOT
const HEAD_C := VH.HEAD_C

# Colours as seen (vesper_head.gd's keys: its shader, with the makeup's lines in it, paints her). The eyes are the classic
# set's green-grey (Dec 17, its owner's note: they were a vibrant blue-green #13c9b4), with a faint green glow. "hair" is
# only what her scalp is painted with, under the cap's edge: the hair's own colors are in demon_hair.gd.
const PALETTE := {
	"skin": "#f2dcc8",
	"hair": "#8f4fd0", "hair_dark": "#3f1f66", "hair_light": "#c79bf2", "hair_teal": "#a36ae6",
	"eyes": "#7f9c8a", "eyes_ring": "#33493f", "amber": "#d6e6cf", "eye_glow": "#a8d6b4",
	"lids": "#2a0f28", "brows": "#150a1c", "lashes": "#040206", "blush": "#8a5560", "lips": "#7a1322", "lips_dark": "#33070f",
	"teal": "#b45cc8",
}

const ANCHORS := {
	"ear_l": PIVOT + (Vector3(0.0932, 2.0582, -0.0068) - PIVOT) * GROW,
	"ear_r": PIVOT + (Vector3(-0.0932, 2.0582, -0.0068) - PIVOT) * GROW,
	"tie_l": AH.ANCHORS["tie_l"],
	"tie_r": AH.ANCHORS["tie_r"],
	"crown": PIVOT + (Vector3(0.0, 2.2833, 0.0003) - PIVOT) * GROW,
	"nape": PIVOT + (Vector3(0.0, 2.022, -0.0755) - PIVOT) * GROW,
}

static var _cache := {}


static func add(sk: Skeleton3D, role: String, palette := {}) -> void:
	var _r := role
	var pal := PALETTE.duplicate()
	for k in palette:
		pal[k] = palette[k]
	var face := Hair.makeup(pal)
	# (the lower face casts no shadow on her neck and chest, as every women's head: woman_face.gd put_skin)
	WF.put_skin(sk, "SaraDHead_Skin", VH._skin_mesh(), face)
	K.put(sk, "SaraDHead_Ears", Hair.ears(), face)
	K.put(sk, "SaraDHead_Hair", Hair.cap(), Hair.material())
	K.put(sk, "SaraDHead_Locks", Hair.locks(), Hair.material())
	K.put(sk, "SaraDHead_Bits", Hair.bits(), Hair.bits_material())


static func hull() -> PackedVector3Array:
	if _cache.has("hull"):
		return _cache["hull"]
	var out := PackedVector3Array()
	var to_bone := K.space("head")
	for m in [VH._skin_mesh(), Hair.cap()]:
		for p: Vector3 in (m as ArrayMesh).surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
			if p.y > 1.97:
				out.append(to_bone * p)
	_cache["hull"] = out
	return out
