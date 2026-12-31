# Heavenly and Hellish houses (Ted, Dec 17: "a few generic, non-enterrable, demon and angel houses... the equivalents
# of contemporary and medieval builds"). Not walk-in: solid "building" kinds (HollowBuildings routes every kind in
# KINDS here). One theming layer over buildings the game already has, not 30 new ones:
#   - the medieval village's hand-built buildings (refined_village_a/b.gd) and three of the town buildings
#     (town_buildings.gd) come from Models._raw(id), exactly as a placed structure would, with collision from
#     Models.faces(id) (the same solid shape the plain one has);
#   - the walk-in Cottage and Townhouse come from HollowBuildings.make(kind) and are closed up: the furnished inside is
#     dropped, the doors lose their script (they stay shut), and a lit liner box just inside the outer walls fills the
#     rooms (seen through every window as a glowing pane, and it is the solid core you bump into).
# Then:
#   1. every vertex colour is swapped for the theme's (`_recolor`): a bucket's own class where the bucket says what it
#      is (stone, plaster, oak, slate...), else a class read off the colour itself (`_classify`). A colour keeps how
#      light or dark it was against its class (stone courses, grain and stripes still read). Alpha (which stone,
#      which town material) is never touched. Window glass glows (`_pane`): warm gold for heaven, ember for hell.
#   2. ornaments go on each building's own anchors (BASES): ridge ends ("g", gables: a winged halo / a pair of horns),
#      ridges ("r": gilt cresting balls / iron spikes), peaks ("p": a gilt finial under a floating halo / an iron
#      spike with an ember bead) and the door ("d": a small winged halo / small horns).
# Looks: heaven 0 Morning (white marble, honey oak, sky-blue roof), 1 Gilded (sandstone, white-painted timber, golden
# roof); hell 0 Charred (black basalt, charred oak, oxblood plaster), 1 Hellstone (red stone, ash plaster, red roof).
# No instance uniforms (Creative pieces); materials are shared, meshes cached per base, theme and look. Everything an
# ornament adds stands a few cm off the faces it sits on (no coplanar faces); ornaments don't collide (all small).
# Front +z, origin the bottom middle, like the buildings they come from.
extends RefCounted

const BK = preload("res://scripts/holy_houses/bird_kit.gd")
const CW = preload("res://scripts/cobweb.gd")
const LK = preload("res://scripts/holy_houses/lantern_kit.gd")
const Potting = preload("res://scripts/potting.gd")
const PG = preload("res://scripts/playground.gd")
const RM = preload("res://scripts/refined_models.gd")

# key -> source: "m" a model id (Models._raw), "w" a walk-in kind (closed up; "shut": its script, whose door(0) is shut).
# Each key's dressing (ornaments, and any change to the built building) is its own file, scripts/holy_houses/<key>.gd:
#   static func build(k: PG.Kit, hv: bool, look: int)      required: geometry into k's buckets (see _mat)
#   static func adjust(root: Node3D, hv: bool, look: int)  optional: change the built building
#   static func material(bucket: String) -> Material       optional: the file's own buckets, named "own_*"
# dress_anchors() below is the first, generic pass (anchors: "g" ridge ends, "r" ridges, "p" peaks, "d" doors).
const BASES := {
	"home_a": {"m": "medieval/building_home_A_blue", "label": "Home A"},
	"home_b": {"m": "medieval/building_home_B_blue", "label": "Home B"},
	"blacksmith": {"m": "medieval/building_blacksmith_blue", "label": "Blacksmith"},
	"tavern": {"m": "medieval/building_tavern_blue", "label": "Tavern"},
	"archery": {"m": "medieval/building_archeryrange_blue", "label": "Archery range"},
	"lumbermill": {"m": "medieval/building_lumbermill_blue", "label": "Lumber mill"},
	"barracks": {"m": "medieval/building_barracks_blue", "label": "Barracks"},
	"castle": {"m": "medieval/building_castle_blue", "label": "Castle"},
	"church": {"m": "medieval/building_church_blue", "label": "Church"},
	"market": {"m": "medieval/building_market_blue", "label": "Market"},
	"windmill": {"m": "medieval/building_windmill_blue", "label": "Windmill"},
	"watermill": {"m": "medieval/building_watermill_blue", "label": "Watermill"},
	"well": {"m": "medieval/building_well_blue", "label": "Well"},
	"cottage": {"w": "cottage", "label": "Cottage", "shut": "res://scripts/house_cottage.gd"},
	"townhouse": {"w": "townhouse", "label": "Townhouse", "shut": "res://scripts/house_townhouse.gd"},
	"town_a": {"m": "city/building_A_withoutBase", "label": "Town building A"},
	"town_c": {"m": "city/building_C_withoutBase", "label": "Town building C"},
	"town_e": {"m": "city/building_E_withoutBase", "label": "Town building E"},
}
const ORDER := ["home_a", "home_b", "blacksmith", "tavern", "archery", "lumbermill", "barracks", "castle", "church", "market",
	"windmill", "watermill", "well", "cottage", "townhouse", "town_a", "town_c", "town_e"]

const KINDS := {
	"holy_home_a": "Heavenly Home A", "hell_home_a": "Hellish Home A",
	"holy_home_b": "Heavenly Home B", "hell_home_b": "Hellish Home B",
	"holy_blacksmith": "Heavenly Blacksmith", "hell_blacksmith": "Hellish Blacksmith",
	"holy_tavern": "Heavenly Tavern", "hell_tavern": "Hellish Tavern",
	"holy_archery": "Heavenly Archery range", "hell_archery": "Hellish Archery range",
	"holy_lumbermill": "Heavenly Lumber mill", "hell_lumbermill": "Hellish Lumber mill",
	"holy_barracks": "Heavenly Barracks", "hell_barracks": "Hellish Barracks",
	"holy_castle": "Heavenly Castle", "hell_castle": "Hellish Castle",
	"holy_church": "Heavenly Church", "hell_church": "Hellish Church",
	"holy_market": "Heavenly Market", "hell_market": "Hellish Market",
	"holy_windmill": "Heavenly Windmill", "hell_windmill": "Hellish Windmill",
	"holy_watermill": "Heavenly Watermill", "hell_watermill": "Hellish Watermill",
	"holy_well": "Heavenly Well", "hell_well": "Hellish Well",
	"holy_cottage": "Heavenly Cottage (solid)", "hell_cottage": "Hellish Cottage (solid)",
	"holy_townhouse": "Heavenly Townhouse (solid)", "hell_townhouse": "Hellish Townhouse (solid)",
	"holy_town_a": "Heavenly Town building A", "hell_town_a": "Hellish Town building A",
	"holy_town_c": "Heavenly Town building C", "hell_town_c": "Hellish Town building C",
	"holy_town_e": "Heavenly Town building E", "hell_town_e": "Hellish Town building E",
}
const HOLY_LOOKS := ["Morning (white marble, sky-blue roof)", "Gilded (sandstone, golden roof)"]
const HELL_LOOKS := ["Charred (black basalt, oxblood)", "Hellstone (red stone, ash)"]
const CASTLE_SET := ["archery", "barracks", "castle"]

# Theme colours, as seen: class -> [look 0, look 1]
const HOLY := {
	"stone": [Color(0.93, 0.91, 0.87), Color(0.95, 0.87, 0.74)],
	"brick": [Color(0.95, 0.93, 0.89), Color(0.96, 0.89, 0.78)],
	"plaster": [Color(0.99, 0.98, 0.95), Color(0.99, 0.95, 0.86)],
	"wood": [Color(0.8, 0.65, 0.42), Color(0.93, 0.91, 0.86)],
	"roof": [Color(0.49, 0.7, 0.92), Color(0.88, 0.72, 0.38)],
	"metal": [Color(0.93, 0.77, 0.4), Color(0.93, 0.77, 0.4)],
	"gold": [Color(0.96, 0.8, 0.42), Color(0.96, 0.8, 0.42)],
	"paint": [Color(0.55, 0.74, 0.95), Color(0.96, 0.8, 0.5)],
	"thatch": [Color(0.95, 0.85, 0.56), Color(0.97, 0.92, 0.76)],
}
const HELL := {
	"stone": [Color(0.31, 0.26, 0.25), Color(0.5, 0.18, 0.13)],
	"brick": [Color(0.3, 0.1, 0.08), Color(0.2, 0.16, 0.15)],
	"plaster": [Color(0.27, 0.11, 0.09), Color(0.27, 0.24, 0.23)],
	"wood": [Color(0.13, 0.1, 0.09), Color(0.17, 0.11, 0.09)],
	"roof": [Color(0.2, 0.15, 0.14), Color(0.38, 0.09, 0.07)],
	"metal": [Color(0.12, 0.1, 0.1), Color(0.12, 0.1, 0.1)],
	"gold": [Color(0.55, 0.24, 0.1), Color(0.55, 0.24, 0.1)],
	"paint": [Color(0.55, 0.07, 0.05), Color(0.12, 0.1, 0.1)],
	"thatch": [Color(0.2, 0.13, 0.1), Color(0.32, 0.1, 0.07)],
}
# how light a class usually is: a colour keeps its own lightness against this (clamped)
const REF := {"stone": 0.5, "brick": 0.33, "plaster": 0.8, "wood": 0.3, "roof": 0.38, "metal": 0.16, "gold": 0.65, "paint": 0.45, "thatch": 0.5}
# bucket (MeshInstance name, lower case, "m_" dropped) -> class; "" = keep as it is; "?" = read each colour
const BUCKETS := {"stone": "stone", "stoneuv": "stone", "plaster": "plaster", "lime": "plaster", "oak": "wood",
	"timber": "wood", "lumber": "wood", "planks": "wood", "slate": "roof", "shakes": "roof", "tiles": "roof", "lead": "roof",
	"glass": "glass", "iron": "metal", "gold": "gold", "canvas": "?", "cloth": "?", "flag": "?", "paint": "?",
	"rope": "", "water": "", "coal": "", "beer": "", "fruit": "", "leaf": "", "bounds": ""}

const GOLD := Color(0.96, 0.8, 0.42)
const HORN := Color(0.86, 0.8, 0.68)
const HORN_TIP := Color(0.16, 0.12, 0.1)
const IRON := Color(0.13, 0.11, 0.1)

static var _meshes := {}
static var _orn := {}
static var _mats := {}
static var _liners := {}


static func holy(kind: String) -> bool:
	return kind.begins_with("holy_")


static func base(kind: String) -> String:
	return kind.substr(5)


static func looks(kind: String) -> Array:
	return HOLY_LOOKS if holy(kind) else HELL_LOOKS


# Creative's palette sections
static func cats(kind: String) -> Array:
	var out := ["Buildings", "Heavenly garden" if holy(kind) else "Hell garden"]
	if base(kind) in CASTLE_SET:
		out.append("Castle")
	return out


static func _HB() -> GDScript:
	return load("res://scripts/hollow_buildings.gd")


static func _Models() -> GDScript:
	return load("res://scripts/models.gd")


static func size(kind: String) -> Vector3:
	var b: Dictionary = BASES.get(base(kind), BASES["home_a"])
	if b.has("w"):
		return _HB().size(b["w"])
	return _Models().size(b["m"])


static func make(kind: String, look := 0) -> Node3D:
	if not KINDS.has(kind):
		kind = "holy_home_a"
	look = clampi(look, 0, 1)
	var hv := holy(kind)
	var key := base(kind)
	var b: Dictionary = BASES[key]
	var root := Node3D.new()
	root.name = "Building"
	var body := StaticBody3D.new()
	body.name = "Body"
	body.collision_layer = 1
	if b.has("w"):
		var HK = load("res://scripts/house_kit.gd")
		HK.shut_all = true   # (Ted, Dec 19: no window that looks like a way in)
		var w: Node3D = _HB().make(b["w"], 0)
		HK.shut_all = false
		_close_up(w, b["w"], hv, look, body)
		root.add_child(w)
	else:
		var h: Node3D = _Models()._raw(b["m"])
		for mi in h.find_children("*", "MeshInstance3D", true, false):
			_theme_mi(mi, hv, look, false, str(b["m"]).begins_with("city/"))
		root.add_child(h)
		var cs := CollisionShape3D.new()
		var sh := ConcavePolygonShape3D.new()
		sh.set_faces(_Models().solid_faces(b["m"]))
		cs.shape = sh
		body.add_child(cs)
	root.add_child(body)
	var pair := _pair(key)
	for e: Array in _ornaments(key, hv, look):
		var mi := MeshInstance3D.new()
		mi.name = "Ornament" + str(e[0]).capitalize()
		mi.mesh = e[1]
		mi.material_override = pair.material(e[0]) if str(e[0]).begins_with("own_") else _mat(e[0])
		if str(e[0]).begins_with("lk_"):
			LK.dress(mi, e[0])
		elif e[0] == "cobweb":
			CW.dress(mi)
		root.add_child(mi)
	if _has(pair, "adjust"):
		pair.adjust(root, hv, look)
	if not hv:
		_slump(root, key, pair.get_script_constant_map().get("SLUMP_SLICED", false))
	return root


# Hell's houses have settled (note #25: "decrepit"): the roof line sags in the middle of the longer run and the whole
# house leans a little, every mesh (ornaments too) bent by the same smooth field, so nothing parts. A few cm at most
# (~1.5 % of its length at the ridge, ~1 cm per metre of height); collision keeps the straight shape. Per base its own
# lean direction. Cached per mesh and base.
static var _slumped := {}
static func _slump(root: Node3D, key: String, sliced := false) -> void:
	var s := size("hell_" + key)
	var along_x := s.x >= s.z
	var L := maxf(s.x, s.z)
	var H := maxf(s.y, 1.0)
	var sag := clampf(L * 0.024, 0.05, 0.22)
	var hsh := float(hash(key) % 1000) / 1000.0
	var lean := Vector2(cos(hsh * TAU), sin(hsh * TAU)) * 0.011
	for mi in root.find_children("*", "MeshInstance3D", true, false):
		var m: MeshInstance3D = mi
		if not (m.mesh is ArrayMesh):
			continue
		var ck := "%d:%s" % [m.mesh.get_instance_id(), key]
		if not _slumped.has(ck):
			var xf: Transform3D = root.global_transform.affine_inverse() * m.global_transform if m.is_inside_tree() else _rel(root, m)
			var src: ArrayMesh = m.mesh
			var out := ArrayMesh.new()
			for si in src.get_surface_count():
				var arrays := src.surface_get_arrays(si)
				if sliced and String(m.name).begins_with("Town_") and src.surface_get_primitive_type(si) == Mesh.PRIMITIVE_TRIANGLES:
					arrays = _sliced(arrays, xf, along_x, H * 0.35)
				var vs: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
				var inv := xf.affine_inverse()
				for i in vs.size():
					var w := xf * vs[i]
					var c := w.x if along_x else w.z
					var fa := _bow(c, L)
					if sliced:
						var c0 := floorf((c - SLICE_AT) / SLICE) * SLICE + SLICE_AT
						fa = lerpf(_bow(c0, L), _bow(c0 + SLICE, L), (c - c0) / SLICE)
					var dy := -sag * fa * smoothstep(H * 0.35, H, w.y)
					var h := maxf(w.y, 0.0)
					w += Vector3(lean.x * h, dy, lean.y * h)
					vs[i] = inv * w
				arrays[Mesh.ARRAY_VERTEX] = vs
				var fmt := src.surface_get_format(si)
				var flags := 0
				for ch in 4:
					var sh := Mesh.ARRAY_FORMAT_CUSTOM_BASE + ch * Mesh.ARRAY_FORMAT_CUSTOM_BITS
					flags |= ((fmt >> sh) & Mesh.ARRAY_FORMAT_CUSTOM_MASK) << sh
				out.add_surface_from_arrays(src.surface_get_primitive_type(si), arrays, [], {}, flags)
				out.surface_set_material(si, src.surface_get_material(si))
				out.surface_set_name(si, src.surface_get_name(si))
			_slumped[ck] = out
		m.mesh = _slumped[ck]


# (Dec 20, Ted's slit over Hellish Town E's upper windows: a long face kept a straight edge where the parts against
# it, cut at every window, bent; sky showed between them.) A pair script with `const SLUMP_SLICED := true` (the town
# buildings, whose walls are long quads cut round the windows) gets a sag that is straight between planes SLICE apart
# along the bend (`_bow` sampled on them), and `_sliced` cuts the base's own sagging triangles (its Town_ meshes; the
# ornaments are small and only follow the straight pieces) at those planes: what meets there meets on the same
# straight pieces, and nothing parts. (Every one in the sagging part that crosses a plane: cutting only the long ones
# left hairlines where a short one crossed a plane beside a long one. Town E 35.1k -> 39.0k triangles; cutting every
# kind's meshes would put the market, lumber mill and Home B over 40k, so the others keep the smooth bend.)
const SLICE := 1.0
const SLICE_AT := 0.37    # (the planes sit off round numbers: a seam on a building's middle lay where test_faces aims)


static func _bow(c: float, L: float) -> float:
	var a := c / (L * 0.5)
	return maxf(0.0, 1.0 - a * a)


# arrays (a triangle surface) cut by the planes k * SLICE across the bend axis, in root space through xf: every
# triangle reaching above ylo (below it nothing sags). New corners are blended from the two ends of the edge they
# cut (colours, normals, UVs; custom data and bones taken from the nearer end).
static func _sliced(arrays: Array, xf: Transform3D, along_x: bool, ylo: float) -> Array:
	var vs: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var nv := vs.size()
	var ax := 0 if along_x else 2
	var idx := PackedInt32Array()
	if arrays[Mesh.ARRAY_INDEX] != null and (arrays[Mesh.ARRAY_INDEX] as PackedInt32Array).size() > 0:
		idx = arrays[Mesh.ARRAY_INDEX]
	else:
		idx.resize(nv)
		for i in nv:
			idx[i] = i
	var ws := PackedVector3Array()
	ws.resize(nv)
	# each corner's place along the bend; one within 2 mm of a plane counts as on it (the same for every triangle that
	# uses it), so no cut leaves a sliver thinner than that
	var se := PackedFloat32Array()
	se.resize(nv)
	for i in nv:
		ws[i] = xf * vs[i]
		var sv: float = ws[i][ax] - SLICE_AT
		var pn := roundf(sv / SLICE) * SLICE
		se[i] = pn if absf(sv - pn) < 0.002 else sv
	var extra: Array = []    # [lo, hi, t] per new corner
	var made := {}
	var tris := PackedInt32Array()
	var cut := false
	for f in range(0, idx.size(), 3):
		var t0 := idx[f]
		var t1 := idx[f + 1]
		var t2 := idx[f + 2]
		var s0 := se[t0]
		var s1 := se[t1]
		var s2 := se[t2]
		var smin := minf(s0, minf(s1, s2))
		var smax := maxf(s0, maxf(s1, s2))
		var k0 := floori(smin / SLICE) + 1
		var k1 := ceili(smax / SLICE) - 1
		if k0 > k1 or maxf(ws[t0].y, maxf(ws[t1].y, ws[t2].y)) < ylo:
			tris.append(t0)
			tris.append(t1)
			tris.append(t2)
			continue
		cut = true
		# a polygon corner: [index, s, lo, hi] (lo == hi == -1 for an original corner)
		var poly: Array = [[t0, s0, -1, -1], [t1, s1, -1, -1], [t2, s2, -1, -1]]
		for k in range(k0, k1 + 1):
			var p := k * SLICE
			var left: Array = []
			var right: Array = []
			for i in poly.size():
				var a: Array = poly[i]
				var b: Array = poly[(i + 1) % poly.size()]
				if a[1] <= p:
					left.append(a)
				if a[1] >= p:
					right.append(a)
				if (a[1] < p and b[1] > p) or (a[1] > p and b[1] < p):
					# the original edge this piece lies on
					var ends: Array = []
					for e: int in [a[0], b[0], a[2], a[3], b[2], b[3]]:
						if e >= 0 and e < nv and not ends.has(e):
							ends.append(e)
					var lo: int = ends[0]
					var hi: int = ends[1]
					if se[hi] < se[lo]:
						var sw := lo
						lo = hi
						hi = sw
					var key := "%d:%d:%d" % [lo, hi, k]
					if not made.has(key):
						made[key] = nv + extra.size()
						extra.append([lo, hi, (p - se[lo]) / (se[hi] - se[lo])])
					var x: Array = [made[key], p, lo, hi]
					left.append(x)
					right.append(x)
			for i in range(1, left.size() - 1):
				tris.append(left[0][0])
				tris.append(left[i][0])
				tris.append(left[i + 1][0])
			poly = right
		for i in range(1, poly.size() - 1):
			tris.append(poly[0][0])
			tris.append(poly[i][0])
			tris.append(poly[i + 1][0])
	if not cut:
		return arrays
	var out := arrays.duplicate()
	for slot in Mesh.ARRAY_MAX:
		var src = arrays[slot]
		if src == null or slot == Mesh.ARRAY_INDEX:
			continue
		if src is PackedVector3Array:
			var d: PackedVector3Array = (src as PackedVector3Array).duplicate()
			for e: Array in extra:
				var v: Vector3 = d[e[0]].lerp(d[e[1]], e[2])
				d.append(v.normalized() if slot == Mesh.ARRAY_NORMAL else v)
			out[slot] = d
		elif src is PackedVector2Array:
			var d: PackedVector2Array = (src as PackedVector2Array).duplicate()
			for e: Array in extra:
				d.append(d[e[0]].lerp(d[e[1]], e[2]))
			out[slot] = d
		elif src is PackedColorArray:
			var d: PackedColorArray = (src as PackedColorArray).duplicate()
			for e: Array in extra:
				d.append(d[e[0]].lerp(d[e[1]], e[2]))
			out[slot] = d
		elif src is PackedFloat32Array or src is PackedByteArray or src is PackedInt32Array:
			var d = src.duplicate()
			var stride: int = d.size() / nv
			for e: Array in extra:
				var near: int = e[0] if e[2] < 0.5 else e[1]
				for j in stride:
					if slot == Mesh.ARRAY_TANGENT and j < 3:
						d.append(lerpf(d[e[0] * stride + j], d[e[1] * stride + j], e[2]))
					else:
						d.append(d[near * stride + j])
			out[slot] = d
	out[Mesh.ARRAY_INDEX] = tris
	return out


# m's transform in root's space, outside the tree.
static func _rel(root: Node3D, m: Node3D) -> Transform3D:
	var xf := Transform3D.IDENTITY
	var n: Node = m
	while n != null and n != root:
		if n is Node3D:
			xf = (n as Node3D).transform * xf
		n = n.get_parent()
	return xf


# ---------------------------------------------------------------- the swap

static func _theme_mi(mi: MeshInstance3D, hv: bool, look: int, linear: bool, town := false) -> void:
	if not (mi.mesh is ArrayMesh):
		return
	var nm := String(mi.name).to_lower().replace("m_", "")
	if nm.begins_with("arm_"):
		return
	var cls: String = BUCKETS.get(nm, "?")
	if cls == "":
		return
	if cls == "glass":
		mi.mesh = _pane_uv(mi.mesh)
		mi.material_override = _mat(glass_name(hv, look))
		return
	mi.mesh = _recolor(mi.mesh, cls, hv, look, linear)
	_condition(mi, hv)


# Heaven's glass by look: Morning clear, Gilded stained. A pair file may pick per window with _mat(glass_name(...)).
static func glass_name(hv: bool, look: int, stained := -1) -> String:
	if not hv:
		return "glass_hell"
	return "glass_stained" if (stained == 1 or (stained == -1 and look == 1)) else "glass_clear"


# The condition (note #25): a village surface shader (refined_village_a.gd's, with its `cond` uniform) swapped for a
# copy at -1 (heaven: pristine) or +1 (hell: decrepit). Other materials are left alone.
static var _conds := {}
static func _condition(mi: MeshInstance3D, hv: bool) -> void:
	mi.material_override = cond_mat(mi.material_override, -1.0 if hv else 1.0)
	if mi.mesh is ArrayMesh:
		var m: ArrayMesh = mi.mesh
		for si in m.get_surface_count():
			var sm := m.surface_get_material(si)
			var cm := cond_mat(sm, -1.0 if hv else 1.0)
			if cm != sm:
				mi.set_surface_override_material(si, cm)


static func cond_mat(m: Material, c: float) -> Material:
	if not (m is ShaderMaterial) or (m as ShaderMaterial).shader == null:
		return m
	var sm: ShaderMaterial = m
	if not ("uniform float cond" in sm.shader.code):
		return m
	var key := "%d:%f" % [sm.get_instance_id(), c]
	if not _conds.has(key):
		var cp := sm.duplicate() as ShaderMaterial
		cp.set_shader_parameter("cond", c)
		_conds[key] = cp
		recipes[cp] = ["cond_mat", [m, c]]
	return _conds[key]


# A glass mesh's panes, each given UV (where on the pane, 0..1) and UV2 (its size in metres) for ROOM_SHADER: the
# triangles are grouped into panes by shared corners, each pane measured across (level, on its own face) and up.
static var _panes := {}
static func _pane_uv(src: ArrayMesh) -> ArrayMesh:
	var key := src.get_instance_id()
	if not _panes.has(key):
		_panes[key] = _with_panes(src)
	return _panes[key]


# (cottage.gd and townhouse.gd ask for this one, about a mesh they throw away: a note about it would be a note about nothing.)
static func _with_panes(src: ArrayMesh) -> ArrayMesh:
	var out := ArrayMesh.new()
	for si in src.get_surface_count():
		var arrays := src.surface_get_arrays(si)
		var vs: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var ns: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		var idx = arrays[Mesh.ARRAY_INDEX]
		var tri := PackedInt32Array()
		if idx == null or (idx as PackedInt32Array).is_empty():
			for i in vs.size():
				tri.append(i)
		else:
			tri = idx
		# union corners that share a place (welded or not)
		var par := PackedInt32Array()
		par.resize(vs.size())
		for i in vs.size():
			par[i] = i
		var at := {}
		for i in vs.size():
			var kk := Vector3i((vs[i] * 500.0).round())
			if at.has(kk):
				_u(par, i, at[kk])
			else:
				at[kk] = i
		for i in range(0, tri.size() - 2, 3):
			_u(par, tri[i], tri[i + 1])
			_u(par, tri[i], tri[i + 2])
		var groups := {}
		for i in vs.size():
			var r := _f(par, i)
			if not groups.has(r):
				groups[r] = []
			groups[r].append(i)
		var uv := PackedVector2Array()
		uv.resize(vs.size())
		var uv2 := PackedVector2Array()
		uv2.resize(vs.size())
		for r in groups:
			var nn := Vector3.ZERO
			for i: int in groups[r]:
				nn += ns[i] if ns.size() > i else Vector3.BACK
			nn = Vector3(nn.x, 0, nn.z).normalized()
			if nn.length() < 0.5:
				nn = Vector3.BACK
			var t := Vector3.UP.cross(nn).normalized()
			var mn := Vector2(INF, INF)
			var mx := Vector2(-INF, -INF)
			for i: int in groups[r]:
				var q := Vector2(vs[i].dot(t), vs[i].y)
				mn = mn.min(q)
				mx = mx.max(q)
			var sz := (mx - mn).max(Vector2(0.02, 0.02))
			for i: int in groups[r]:
				uv[i] = (Vector2(vs[i].dot(t), vs[i].y) - mn) / sz
				uv2[i] = sz
		arrays[Mesh.ARRAY_TEX_UV] = uv
		arrays[Mesh.ARRAY_TEX_UV2] = uv2
		out.add_surface_from_arrays(src.surface_get_primitive_type(si), arrays)
		out.surface_set_name(si, src.surface_get_name(si))
	return out


static func _f(par: PackedInt32Array, i: int) -> int:
	while par[i] != i:
		par[i] = par[par[i]]
		i = par[i]
	return i


static func _u(par: PackedInt32Array, a: int, b: int) -> void:
	var ra := _f(par, a)
	var rb := _f(par, b)
	if ra != rb:
		par[ra] = rb


# A walk-in's surface material -> class (hollow_buildings.gd's enum and house_kit.gd's 400s); unlisted: read each colour.
const MAT_CLASS := {0: "plaster", 1: "brick", 2: "stone", 3: "wood", 4: "roof", 6: "thatch", 7: "wood", 9: "wood", 10: "metal",
	11: "gold", 13: "stone", 14: "stone", 15: "stone", 16: "stone", 18: "", 21: "", 22: "stone", 23: "stone",
	400: "thatch", 401: "roof", 402: "roof", 403: "roof", 404: "roof", 406: "plaster", 408: "wood", 413: "roof"}
static var _mat_cls := {}


static func _surface_class(mat: Material) -> String:
	if mat == null:
		return "?"
	if _mat_cls.is_empty():
		var HB := _HB()
		for m: int in MAT_CLASS:
			for low: bool in [false, true]:
				var mm = HB._mat(m, low)
				if mm != null:
					_mat_cls[mm.get_instance_id()] = MAT_CLASS[m]
	return _mat_cls.get(mat.get_instance_id(), "?")


static func _recolor(src: ArrayMesh, cls: String, hv: bool, look: int, linear: bool) -> ArrayMesh:
	var key := "%d:%s:%s:%d" % [src.get_instance_id(), cls, hv, look]
	if _meshes.has(key):
		return _meshes[key]
	var out := ArrayMesh.new()
	for si in src.get_surface_count():
		var arrays := src.surface_get_arrays(si)
		var cols = arrays[Mesh.ARRAY_COLOR]
		var sc := cls if cls != "mat" else _surface_class(src.surface_get_material(si))
		if sc != "" and cols != null and (cols as PackedColorArray).size() > 0:
			var pc: PackedColorArray = cols
			for i in pc.size():
				pc[i] = _swap(pc[i], sc, hv, look, linear)
			arrays[Mesh.ARRAY_COLOR] = pc
		var fmt := src.surface_get_format(si)
		var flags := 0
		for ch in 4:
			var sh := Mesh.ARRAY_FORMAT_CUSTOM_BASE + ch * Mesh.ARRAY_FORMAT_CUSTOM_BITS
			flags |= ((fmt >> sh) & Mesh.ARRAY_FORMAT_CUSTOM_MASK) << sh
		out.add_surface_from_arrays(src.surface_get_primitive_type(si), arrays, [], {}, flags)
		var smat := src.surface_get_material(si)
		out.surface_set_material(si, _clean_thatch(smat) if sc == "thatch" and smat is ShaderMaterial else smat)
		out.surface_set_name(si, src.surface_get_name(si))
	_meshes[key] = out
	return out


static func _swap(c: Color, cls: String, hv: bool, look: int, linear: bool) -> Color:
	var s := c.linear_to_srgb() if linear else c
	var k := cls if cls != "?" else _classify(s)
	if k == "":
		return c
	var t: Color = (HOLY if hv else HELL)[k][look]
	var lum := s.r * 0.3 + s.g * 0.59 + s.b * 0.11
	var r := clampf(lum / float(REF[k]), 0.68, 1.28)
	var o := Color(minf(t.r * r, 1.0), minf(t.g * r, 1.0), minf(t.b * r, 1.0), c.a)
	return o.srgb_to_linear() if linear else o


# A colour's class when its bucket doesn't say (canvas stripes, the walk-ins' one mesh, the town buildings).
static func _classify(s: Color) -> String:
	var lum := s.r * 0.3 + s.g * 0.59 + s.b * 0.11
	var hue := s.h * 360.0
	if s.s < 0.13:
		return "plaster" if lum > 0.68 else ("metal" if lum < 0.13 else "stone")
	if hue >= 70.0 and hue < 170.0:
		return "paint" if s.s > 0.25 else "stone"   # (green shutters, doors and shopfronts; the plants aren't vertex-coloured)
	if hue >= 185.0 and hue < 265.0:
		return "roof" if lum < 0.62 else "paint"
	if hue < 16.0 or hue >= 335.0:
		return "brick" if s.s > 0.3 else "stone"
	if hue < 52.0:
		if s.v < 0.62:
			return "wood"
		return "plaster" if s.s < 0.35 else "gold"
	if hue < 70.0:
		return "gold" if s.s > 0.4 else "plaster"
	return "paint"


# house_kit.gd's thatch mixes fixed silver-grey and moss-green patches in its shader: on golden or charred straw they
# read as blotches, so the themed thatch has those two lines left out (a copy of the material, same parameters).
static var _thatch := {}
static var recipes := {}   # a material of our own -> [the function here that gives it, what it was given]: map_cache.gd asks for it again so
static func _clean_thatch(m: ShaderMaterial) -> ShaderMaterial:
	var key := m.get_instance_id()
	if not _thatch.has(key):
		var lines := []
		for l: String in m.shader.code.split("\n"):
			if not ("vec3(0.42, 0.4, 0.36)" in l or "vec3(0.2, 0.26, 0.11)" in l):
				lines.append(l)
		var sh: Shader = load("res://scripts/shader_ahead.gd").of("\n".join(lines))
		var c := m.duplicate() as ShaderMaterial
		c.shader = sh
		_thatch[key] = c
		recipes[c] = ["_clean_thatch", [m]]
	return _thatch[key]


# Stained glass and the like: vertex colour (as seen), half lit from inside.
const STAINED_SHADER := """
shader_type spatial;
render_mode diffuse_burley;
void fragment() {
	vec3 c = pow(max(COLOR.rgb, vec3(0.0)), vec3(2.2));
	ALBEDO = c * 0.55;
	EMISSION = c * 0.6;
	ROUGHNESS = 0.18;
	SPECULAR = 0.6;
}
"""

# Hell's stone and plaster: thin glowing ember cracks in patches over the walls (an added overlay pass; model space,
# no instance values). Faces that face up or down get none. A crack is never thinner than ~1.5 px: where it would be,
# it fades out (no shimmer). Steady, never pulsing.
const CRACKS_SHADER := """
shader_type spatial;
render_mode blend_add, unshaded, depth_draw_never, shadows_disabled, fog_disabled, cull_back;
varying vec3 mp;
varying vec3 mn;
void vertex() {
	mp = VERTEX;
	mn = NORMAL;
}
float h3(vec3 p) {
	p = fract(p * 0.3183099 + 0.1);
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}
float vn(vec3 x) {
	vec3 i = floor(x);
	vec3 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h3(i), h3(i + vec3(1, 0, 0)), f.x), mix(h3(i + vec3(0, 1, 0)), h3(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(h3(i + vec3(0, 0, 1)), h3(i + vec3(1, 0, 1)), f.x), mix(h3(i + vec3(0, 1, 1)), h3(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
vec3 h33(vec3 p) {
	return vec3(h3(p), h3(p + vec3(19.1, 7.3, 3.7)), h3(p + vec3(5.9, 31.7, 11.3)));
}
// (cell edges: F2 - F1 of a jittered 3D grid, small in a thin band along each border,
// so the glow runs as straight-ish branching cracks, not wavy loops)
float edge(vec3 x) {
	vec3 i = floor(x);
	vec3 f = fract(x);
	float d1 = 8.0;
	float d2 = 8.0;
	for (int z = -1; z <= 1; z++) {
		for (int y = -1; y <= 1; y++) {
			for (int k = -1; k <= 1; k++) {
				vec3 g = vec3(float(k), float(y), float(z));
				vec3 r = g + h33(i + g) * 0.9 - f;
				float d = dot(r, r);
				if (d < d1) { d2 = d1; d1 = d; } else if (d < d2) { d2 = d; }
			}
		}
	}
	return sqrt(d2) - sqrt(d1);
}
void fragment() {
	float wall = 1.0 - smoothstep(0.35, 0.6, abs(normalize(mn).y));
	vec3 q = mp * 0.9 + (vec3(vn(mp * 2.3), vn(mp * 2.3 + 4.1), vn(mp * 2.3 + 8.7)) - 0.5) * 0.35;
	float d = edge(q);
	float px = fwidth(d);
	float w = max(0.022, px * 0.8);
	float line = 1.0 - smoothstep(w, w + max(px, 0.01), d);
	line *= 1.0 - smoothstep(0.12, 0.3, px);
	float patch = smoothstep(0.55, 0.72, vn(mp * 0.3 + 3.0));
	float m = line * patch * wall;
	ALBEDO = vec3(1.0, 0.2, 0.03) * m * 0.85;
}
"""


# Windows (note #25, Dec 18, Ted: "the orange, boring, 100% opaque windows"): glass you see INTO. Behind every pane a
# room, found in depth along the line of sight (interior mapping: its walls, floor and ceiling; the town glass's trick),
# lit the theme's way; on the pane the glass itself (leaded quarries where the village had them, the sky's sheen at a
# glancing look). UV: where on the pane 0..1, UV2: its size in metres (both written by _pane_uv from the pane's own
# quad); COLOR.a > 0.75: diamond quarries (the village's leaded lights), else squares.
#   theme 0 heaven: a bright, warm room lit from within (ivory walls, a gilt dado, honey boards, a glowing ceiling, a
#     gilt-framed icon on the back wall); glass 1 clear crown glass in gilt cames, glass 2 stained glass (jewel
#     quarries round a gold sun, lit through from inside).
#   theme 1 hell: a dim room (charred walls, smoke under the ceiling) lit from below by a floor of embers; the glass
#     smoked, sooted toward the top, cracked here and there, some quarries broken out (the room plain through them).
#   liner (walk-ins: the lit box behind their own real windows): the room only, no glass, floors every `storey` m.
const ROOM_SHADER := """
shader_type spatial;
render_mode diffuse_burley, cull_back;
uniform int theme = 0;
uniform int glass = 1;
uniform bool liner = false;
uniform float storey = 3.2;
uniform float floor0 = 0.3;
varying vec3 cam;
varying vec3 lp;
varying vec3 ln;
float h21(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float vn(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1.0, 0.0)), f.x), mix(h21(i + vec2(0.0, 1.0)), h21(i + vec2(1.0, 1.0)), f.x), f.y);
}
void vertex() {
	vec3 s = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	lp = VERTEX * s;
	ln = NORMAL;
	cam = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz * s;
}
void fragment() {
	vec3 n = normalize(ln);
	vec3 t = abs(n.y) > 0.9 ? vec3(1.0, 0.0, 0.0) : normalize(cross(vec3(0.0, 1.0, 0.0), n));
	vec3 v = normalize(lp - cam);
	vec3 d = vec3(dot(v, t), v.y, dot(v, n));
	vec2 size = liner ? vec2(1.0) : max(UV2, vec2(0.05));
	vec2 p = liner ? vec2(dot(lp, t), lp.y) : UV * size;
	vec2 lo;
	vec2 hi;
	float depth = 3.4;
	if (liner) {
		float fl = floor((lp.y - floor0) / storey) * storey + floor0;
		lo = vec2(-1e5, fl);
		hi = vec2(1e5, fl + storey - 0.25);
	} else {
		lo = vec2(-1.2, -0.95);
		hi = vec2(size.x + 1.2, size.y + 0.6);
	}
	float tx = d.x > 0.0 ? (hi.x - p.x) / d.x : (lo.x - p.x) / min(d.x, -1e-4);
	float ty = d.y > 0.0 ? (hi.y - p.y) / d.y : (lo.y - p.y) / min(d.y, -1e-4);
	float tz = depth / max(-d.z, 1e-4);
	float th = min(tx, min(ty, tz));
	vec3 hit = vec3(p, 0.0) + vec3(d.x, d.y, -d.z) * th;
	vec2 rid = liner ? floor(vec2(hit.x / 2.6, lo.y)) : floor(lp.xz * 0.7) + floor(lp.y / 3.0) * 7.0;
	float h1 = h21(rid + 1.3);
	float h2 = h21(rid * 1.7 + 5.1);
	float up = clamp((hit.y - lo.y) / max(hi.y - lo.y, 0.1), 0.0, 1.0);
	float into = clamp(-hit.z / depth, 0.0, 1.0);
	vec3 c;
	vec3 glow = vec3(0.0);
	if (theme == 0) {
		vec3 wall = mix(vec3(0.96, 0.91, 0.8), vec3(0.93, 0.89, 0.95), h1 * 0.5);
		if (th == tz) {
			c = wall;
			// a gilt dado rail, and an icon in a gilt frame (a golden halo on blue) on the back wall
			c = mix(c, vec3(0.92, 0.72, 0.32), step(abs(hit.y - lo.y - 0.95), 0.03));
			vec2 b = hit.xy - vec2(liner ? (floor(hit.x / 2.6) + 0.5) * 2.6 : size.x * (0.35 + 0.3 * h2), lo.y + 1.75);
			float fr = step(abs(b.x), 0.36) * step(abs(b.y), 0.44);
			float inner = step(abs(b.x), 0.3) * step(abs(b.y), 0.38);
			float halo = smoothstep(0.03, 0.0, abs(length(b - vec2(0.0, 0.08)) - 0.14));
			vec3 icon = mix(vec3(0.3, 0.45, 0.78), vec3(1.0, 0.85, 0.45), halo);
			c = mix(c, mix(vec3(0.95, 0.76, 0.35), icon, inner), fr * step(0.25, h2));
		} else if (th == ty) {
			c = d.y > 0.0 ? vec3(1.0, 0.97, 0.9) : vec3(0.86, 0.68, 0.45) * (0.88 + 0.12 * step(0.5, fract(hit.x * 5.0)));
		} else {
			c = wall * 0.9;
		}
		// lit from within: bright all through, a pool of gold light from the ceiling
		c *= 0.92 + 0.15 * up;
		glow = c * 0.55 + vec3(1.0, 0.82, 0.5) * 0.12 * (1.0 - into);
	} else {
		vec3 wall = vec3(0.11, 0.05, 0.04) * (0.7 + 0.5 * vn(hit.xy * 3.0 + rid));
		float emb = 0.0;
		if (th == tz) {
			c = wall;
			// brick courses glimpsed in the glow
			float br = step(0.9, fract(hit.y / 0.075)) + step(0.94, fract(hit.x / 0.23 + 0.5 * floor(hit.y / 0.075)));
			c *= 1.0 - 0.4 * min(br, 1.0);
		} else if (th == ty) {
			if (d.y > 0.0) {
				c = vec3(0.03, 0.025, 0.025);   // the ceiling, black with smoke
			} else {
				// a floor of embers: dark ash with hot patches, brightest deep in the room
				float e = vn(hit.xz * vec2(2.2, 2.2) + rid * 3.0) * 0.7 + vn(hit.xz * 7.0) * 0.3;
				// charred floorboards; only a few embers still smoulder in the cracks and deep in the room
				emb = smoothstep(0.74, 0.95, e) * (0.25 + 0.75 * into);
				float gap = step(0.92, fract(hit.x / 0.16));
				c = vec3(0.07, 0.05, 0.04) * (0.8 + 0.4 * vn(vec2(floor(hit.x / 0.16), hit.z * 0.7))) * (1.0 - 0.6 * gap);
				emb = max(emb, gap * smoothstep(0.6, 0.8, e) * 0.5 * into);
			}
		} else {
			c = wall * 0.8;
		}
		// the embers light the room from below, fading upward; smoke gathers under the ceiling
		float fromfloor = pow(1.0 - up, 2.0) * (0.35 + 0.65 * into);
		vec3 ember = vec3(1.0, 0.32, 0.06);
		c += ember * 0.12 * fromfloor;
		c = mix(c, vec3(0.05, 0.03, 0.03), smoothstep(0.55, 1.0, up) * 0.6);
		// now and then, two eyes in the dark at the back (goofy, rare)
		if (th == tz && h1 > 0.9) {
			vec2 eb = hit.xy - vec2(liner ? (floor(hit.x / 2.6) + 0.5) * 2.6 : size.x * 0.5, lo.y + 1.5);
			float eyes = step(length(vec2(abs(eb.x) - 0.09, eb.y * 1.6)), 0.035);
			glow += vec3(1.0, 0.6, 0.1) * eyes * 1.5;
		}
		glow += ember * emb * 0.6 + ember * 0.06 * fromfloor;
	}
	vec3 albedo = c * 0.25;
	vec3 em = glow;
	float rough = 0.6;
	float spec = 0.3;
	if (!liner && glass > 0) {
		bool dia = COLOR.a > 0.75;
		vec2 u = dia ? vec2(p.x / 0.11 + p.y / 0.16, p.y / 0.16 - p.x / 0.11) : vec2(p.x / 0.14, p.y / 0.18);
		vec2 cid = floor(u);
		vec2 f = fract(u);
		float px = max(fwidth(u.x), fwidth(u.y)) * 0.12;
		float e = min(min(f.x, 1.0 - f.x), min(f.y, 1.0 - f.y)) * (dia ? 0.065 : 0.14);
		float lead = 1.0 - smoothstep(0.004, 0.0055 + px, e);
		float pid = h21(cid + 4.0);
		float fres = pow(max(1.0 - abs(d.z), 0.0), 3.0);
		vec3 sky = vec3(0.7, 0.8, 0.92);
		vec3 lc;
		if (theme == 0 && glass == 2) {
			// stained: jewel quarries, a gold sun in the middle of the light, lit through from inside
			vec2 q = (UV - 0.5) * size;
			float r = length(q / vec2(max(size.x, 0.3), max(size.y, 0.3)) * 2.0);
			vec3 jw = pid < 0.3 ? vec3(0.12, 0.25, 0.75) : (pid < 0.5 ? vec3(0.7, 0.1, 0.15) : (pid < 0.68 ? vec3(0.15, 0.55, 0.3) : (pid < 0.82 ? vec3(0.5, 0.25, 0.7) : vec3(0.95, 0.9, 0.75))));
			jw = mix(jw, vec3(1.0, 0.8, 0.3), smoothstep(0.42, 0.36, r));
			jw = mix(jw, vec3(0.15, 0.3, 0.8), smoothstep(0.85, 0.9, r));
			jw *= 0.85 + 0.3 * vn(u * 1.3 + pid * 9.0);
			albedo = jw * 0.35;
			em = jw * (0.55 + 0.35 * dot(glow, vec3(0.33)));
			lc = vec3(0.12, 0.11, 0.1);
			rough = 0.1;
			spec = 0.6;
		} else if (theme == 0) {
			// clear crown glass: the room plain behind it, a cool sheen and the sky at a slant
			albedo = mix(c * 0.25, sky * 0.6, fres);
			em = glow * (1.0 - 0.6 * fres);
			lc = vec3(0.95, 0.76, 0.36);
			rough = 0.05;
			spec = 0.7;
		} else {
			// smoked glass: soot toward the top of each pane and in smudges; cracks; some quarries broken out
			bool broke = pid < 0.16;
			float soot = clamp(smoothstep(0.3, 1.0, UV.y) * 0.6 + smoothstep(0.5, 0.85, vn(p * 6.0 + pid * 3.0)) * 0.5, 0.0, 1.0);
			float see = broke ? 1.0 : mix(0.6, 0.12, soot);
			albedo = broke ? c * 0.2 : mix(vec3(0.06, 0.045, 0.035), sky * 0.25, fres * (1.0 - soot));
			em = glow * see;
			float ck = (1.0 - smoothstep(0.0, 0.012 + px, abs(vn(vec2(dot(p, vec2(0.8, 0.6)) * 9.0, pid * 30.0)) - 0.5))) * step(0.72, pid);
			albedo += vec3(0.25, 0.22, 0.2) * ck;
			lc = vec3(0.06, 0.05, 0.05);
			rough = broke ? 0.9 : mix(0.12, 0.6, soot);
			spec = broke ? 0.1 : 0.5;
			// a broken quarry's jagged edge
			float jag = (1.0 - smoothstep(0.0, 0.03, min(min(f.x, 1.0 - f.x), min(f.y, 1.0 - f.y)) - 0.05 * vn(u * 8.0))) * float(broke);
			albedo = mix(albedo, vec3(0.1, 0.09, 0.08), jag * 0.7);
		}
		albedo = mix(albedo, lc, lead);
		em *= 1.0 - lead;
		rough = mix(rough, 0.5, lead);
		METALLIC = theme == 0 && glass == 1 ? lead * 0.8 : 0.0;
	}
	ALBEDO = pow(clamp(albedo, vec3(0.0), vec3(1.0)), vec3(2.2));
	EMISSION = pow(clamp(em, vec3(0.0), vec3(4.0)), vec3(2.2));
	ROUGHNESS = rough;
	SPECULAR = spec;
}
"""


static func _mat(m: String) -> Material:
	if _mats.has(m):
		return _mats[m]
	if m.begins_with("lk_"):   # (the shared lantern's own parts)
		return LK.material(m)
	if m in ["soil", "clay", "zinc"]:   # (flower pots and what is in them: potting.gd)
		return Potting.material(m)
	if m == "cobweb":
		return CW.material(m)
	if m.begins_with("bk_"):   # (the shared bird's)
		return BK.material(m)
	var out: Material
	match m:
		"glass_clear", "glass_stained", "glass_hell", "room_holy", "room_hell":
			var sh: Shader = load("res://scripts/shader_ahead.gd").of(ROOM_SHADER)
			var sm := ShaderMaterial.new()
			sm.shader = sh
			sm.set_shader_parameter("theme", 1 if m.ends_with("hell") else 0)
			sm.set_shader_parameter("glass", 2 if m == "glass_stained" else 1)
			sm.set_shader_parameter("liner", m.begins_with("room"))
			out = sm
		"pane_holy", "liner_holy":
			var p := StandardMaterial3D.new()
			p.albedo_color = Color(1.0, 0.94, 0.78)
			p.roughness = 0.25
			p.emission_enabled = true
			p.emission = Color(1.0, 0.78, 0.45)
			p.emission_energy_multiplier = 0.5 if m == "pane_holy" else 0.35
			out = p
		"pane_hell", "liner_hell":
			var p := StandardMaterial3D.new()
			p.albedo_color = Color(0.3, 0.05, 0.02)
			p.roughness = 0.35
			p.emission_enabled = true
			p.emission = Color(1.0, 0.3, 0.07)
			p.emission_energy_multiplier = 0.9 if m == "pane_hell" else 0.6
			out = p
		"gilt":
			out = load("res://scripts/cloud_houses.gd").material("gilt")
		"lava":
			out = RM._glow(Color(1.0, 0.3, 0.06), 2.2)
		"stained", "cracks":
			var sh: Shader = load("res://scripts/shader_ahead.gd").of(STAINED_SHADER if m == "stained" else CRACKS_SHADER)
			var sm := ShaderMaterial.new()
			sm.shader = sh
			out = sm
		"horn", "bone":   # (bone: Kit-built skulls etc., kept apart from the UV-less horn tubes)
			out = RM._paint(Color.WHITE, 0.55, 0.0)
		"iron":
			out = RM._paint(Color.WHITE, 0.6, 0.45)
		"ember":
			out = RM._glow(Color(1.0, 0.38, 0.1), 1.6)
		_:
			out = RM._paint(Color.WHITE, 0.8, 0.0)
	_mats[m] = out
	return out


# ---------------------------------------------------------------- walk-ins, closed up

static func _close_up(w: Node3D, wkind: String, hv: bool, look: int, body: StaticBody3D) -> void:
	var gone := []
	var leaves := []
	for n in w.find_children("*", "", true, false):
		if n.has_meta("inside") or String(n.name).ends_with("Inside") or String(n.name).begins_with("BoxSoil"):
			gone.append(n)
		elif n.get_script() != null and n is Node3D and String((n.get_script() as Script).resource_path).ends_with("door_leaf.gd"):
			n.call("set_open", false, true)   # (Ted, Dec 19: "If you can't enter it. Shut the door"; it stood open since note #25)
			n.set_script(null)   # (shut for good: no "door" group, nothing to toggle)
			leaves.append(n)
	for n in gone:
		if is_instance_valid(n):
			n.get_parent().remove_child(n)
			n.free()
	for mi in w.find_children("*", "MeshInstance3D", true, false):
		var m: MeshInstance3D = mi
		if m.mesh is ArrayMesh:
			m.mesh = _recolor(m.mesh, "mat", hv, look, String(m.name) == "Mesh")
	if not hv:
		_char_floor(w, load("res://scripts/perf.gd").INSIDE[wkind])
	# the walls' own collision moves to our body; the liner is the solid core
	var ob := w.get_node_or_null("Body")
	if ob != null:
		for cs in ob.get_children():
			ob.remove_child(cs)
			body.add_child(cs)
		w.remove_child(ob)
		ob.free()
	var box: Array = load("res://scripts/perf.gd").INSIDE[wkind]
	var x0: float = box[0] + 0.1
	var x1: float = box[1] - 0.1
	var z0: float = box[2] + 0.1
	var z1: float = box[3] - 0.1
	var y0 := 0.16
	var y1: float = box[4] - 0.05
	# the liner: a box just inside the walls whose faces show a room in depth (ROOM_SHADER, liner mode); behind the
	# open front door a hall cut out of it (as deep as the open leaves need), and an unseen wall across the doorway
	# (the house is still solid: you look in, you don't walk in)
	var boxes := [[Vector3(x0, y0, z0), Vector3(x1, y1, z1)]]
	var door: Dictionary = load(BASES[_walkin_key(wkind)]["shut"]).door(0)
	var dat: Vector3 = door["at"]
	var dw: float = float(door.get("w", float(door["lw"]) * 2.0))
	var dh: float = float(door["h"]) + float(door["bottom"])
	var hall := [dat.x - dw * 0.5 - 0.15, dat.x + dw * 0.5 + 0.15, z1 - minf(dw + 0.3, z1 - z0 - 1.0), dat.y + dh + 0.25]
	for lf in leaves:
		var lb: Node3D = lf
		for c in lb.find_children("*", "CollisionShape3D", true, false):
			var cs0: CollisionShape3D = c
			if cs0.shape is BoxShape3D:
				var ex: Vector3 = (cs0.shape as BoxShape3D).size * 0.5
				var gx: Transform3D = _rel(w, cs0)
				for sx: float in [-1.0, 1.0]:
					for sz: float in [-1.0, 1.0]:
						var pt: Vector3 = gx * Vector3(ex.x * sx, 0, ex.z * sz)
						hall[0] = minf(hall[0], pt.x - 0.06)
						hall[1] = maxf(hall[1], pt.x + 0.06)
						hall[2] = minf(hall[2], pt.z - 0.06)
	hall[0] = maxf(hall[0], x0 + 0.05)
	hall[1] = minf(hall[1], x1 - 0.05)
	hall[2] = maxf(hall[2], z0 + 0.5)
	boxes = [[Vector3(x0, y0, z0), Vector3(x1, y1, hall[2])],
		[Vector3(x0, y0, hall[2]), Vector3(hall[0], y1, z1)],
		[Vector3(hall[1], y0, hall[2]), Vector3(x1, y1, z1)],
		[Vector3(hall[0], minf(hall[3], y1 - 0.05), hall[2]), Vector3(hall[1], y1, z1)]]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for bx: Array in boxes:
		if (bx[1] - bx[0]).x > 0.01 and (bx[1] - bx[0]).y > 0.01 and (bx[1] - bx[0]).z > 0.01:
			if not _liners.has(wkind):
				_liner_box(st, bx[0], bx[1])
			var cs := CollisionShape3D.new()
			var bs := BoxShape3D.new()
			bs.size = bx[1] - bx[0]
			cs.shape = bs
			cs.position = (bx[0] + bx[1]) * 0.5
			body.add_child(cs)
	var liner := MeshInstance3D.new()
	liner.name = "Liner"
	if not _liners.has(wkind):   # (one for all houses of the kind, its first look with its doors shut: _slump notes what it makes of each)
		_liners[wkind] = st.commit()
	liner.mesh = _liners[wkind]
	liner.material_override = _mat("room_holy" if hv else "room_hell")
	liner.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	w.add_child(liner)
	var csd := CollisionShape3D.new()
	var bsd := BoxShape3D.new()
	bsd.size = Vector3(hall[1] - hall[0], hall[3] - y0, 0.1)
	csd.shape = bsd
	csd.position = Vector3((hall[0] + hall[1]) * 0.5, (y0 + hall[3]) * 0.5, z1 + 0.05)
	body.add_child(csd)


# Hell's hall: the boards seen through the open front door are charred, like the rooms behind (recoloured with the rest of
# the house they came out a flat bright red in the sun: Ted, Dec 18).
static func _char_floor(w: Node3D, box: Array) -> void:
	var mi: MeshInstance3D = w.get_node_or_null("Mesh")
	if mi == null or not (mi.mesh is ArrayMesh):
		return
	var src: ArrayMesh = mi.mesh
	var key := "char:%d" % src.get_instance_id()
	if not _slumped.has(key):
		var out := ArrayMesh.new()
		for si in src.get_surface_count():
			var arr := src.surface_get_arrays(si)
			var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var ns: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
			if arr[Mesh.ARRAY_COLOR] != null:
				var cs: PackedColorArray = arr[Mesh.ARRAY_COLOR]
				for i in vs.size():
					var p := vs[i]
					if ns[i].y > 0.9 and p.y < 1.2 and p.x > box[0] - 0.3 and p.x < box[1] + 0.3 and p.z > box[2] - 0.3 and p.z < box[3] + 0.3:
						cs[i] = Color(0.021, 0.0125, 0.0095, cs[i].a)
				arr[Mesh.ARRAY_COLOR] = cs
			var fmt := src.surface_get_format(si)
			var flags := 0
			for ch in 4:
				var sh := Mesh.ARRAY_FORMAT_CUSTOM_BASE + ch * Mesh.ARRAY_FORMAT_CUSTOM_BITS
				flags |= ((fmt >> sh) & Mesh.ARRAY_FORMAT_CUSTOM_MASK) << sh
			out.add_surface_from_arrays(src.surface_get_primitive_type(si), arr, [], {}, flags)
			out.surface_set_material(si, src.surface_get_material(si))
			out.surface_set_name(si, src.surface_get_name(si))
		_slumped[key] = out
	mi.mesh = _slumped[key]


static func _walkin_key(wkind: String) -> String:
	for k: String in BASES:
		if BASES[k].get("w", "") == wkind:
			return k
	return "cottage"


# (Until Dec 18 its faces were wound the wrong way: the near side was culled and the room was drawn on the BACK of the far
# sides, so whatever of the map stood inside the walls, Ted's hedge, showed through every window and doorway.)
static func _liner_box(st: SurfaceTool, a: Vector3, b: Vector3) -> void:
	var c := [Vector3(a.x, a.y, a.z), Vector3(b.x, a.y, a.z), Vector3(b.x, a.y, b.z), Vector3(a.x, a.y, b.z),
		Vector3(a.x, b.y, a.z), Vector3(b.x, b.y, a.z), Vector3(b.x, b.y, b.z), Vector3(a.x, b.y, b.z)]
	for f: Array in [[3, 2, 6, 7, Vector3.BACK], [1, 0, 4, 5, Vector3.FORWARD], [2, 1, 5, 6, Vector3.RIGHT], [0, 3, 7, 4, Vector3.LEFT], [7, 6, 5, 4, Vector3.UP], [0, 1, 2, 3, Vector3.DOWN]]:
		st.set_normal(f[4])
		for i in [0, 2, 1, 0, 3, 2]:   # (clockwise seen from outside: Godot's front)
			st.add_vertex(c[f[i]])


# ---------------------------------------------------------------- ornaments

static func _pair(key: String) -> GDScript:
	return load("res://scripts/holy_houses/%s.gd" % key)


static func _has(scr: GDScript, fn: String) -> bool:
	for m: Dictionary in scr.get_script_method_list():
		if m["name"] == fn:
			return true
	return false


static func _ornaments(key: String, hv: bool, look: int) -> Array:
	var ck := "%s:%s:%d" % [key, hv, look]
	if _orn.has(ck):
		return _orn[ck]
	var k := PG.Kit.new()
	var b: Dictionary = BASES[key]
	_pair(key).build(k, hv, look)
	# (the walk-ins' front doors are their own, shut: K.shut_all, Ted, Dec 19)
	var out := []
	var names: Array = k.sts.keys()
	names.sort()
	for m: String in names:
		var st: SurfaceTool = k.sts[m]
		st.generate_normals()
		st.index()
		out.append([m, st.commit()])
	_orn[ck] = out
	return out


# The generic first pass (a pair file may call it): a: {"g": [[ridge end, out, scale]], "r": [[a, b, spacing]],
# "p": [[top, scale]], "d": [[over the door, out, scale]]}.
static func dress_anchors(k, hv: bool, b: Dictionary) -> void:
	for g: Array in b.get("g", []):
		if hv:
			_winged_halo(k, g[0], g[1], g[2])
		else:
			_horn_pair(k, g[0] - Vector3.UP * 0.32 * float(g[2]), g[1], g[2])
	for r: Array in b.get("r", []):
		_ridge(k, r[0], r[1], r[2], hv)
	for p: Array in b.get("p", []):
		if hv:
			_finial(k, p[0], p[1])
		else:
			_spike(k, p[0], p[1])
	for d: Array in b.get("d", []):
		if hv:
			_winged_halo(k, d[0], d[1], d[2])
		else:
			_door_skull(k, d[0], d[1], d[2])


# The walk-in's front door is drawn propped open INTO the house (gone with the inside): a pair of shut leaves in the
# middle of the wall's thickness instead (behind the frame and linings, so nothing lies in their planes), white with a
# gilt halo knocker, or charred with an iron ring. Under a transom the leaves stop at it (the light above glows).
static func _shut_door(k, d: Dictionary, hv: bool) -> void:
	var at: Vector3 = d["at"]
	var y0: float = at.y + float(d["bottom"])
	var y1: float = at.y + (float(d["transom"]) if float(d.get("transom", 0.0)) > 0.0 else float(d["h"]))
	var lw: float = float(d["lw"]) + 0.02
	var col := Color(0.96, 0.94, 0.89) if hv else Color(0.12, 0.08, 0.07)
	var s: SurfaceTool = k.st("paint")
	for side: float in [-1.0, 1.0]:
		var cx := at.x + side * (lw * 0.5 + 0.004)
		k.cbox(s, Vector3(cx, (y0 + y1) * 0.5, at.z + side * 0.002), Vector3(lw, y1 - y0, 0.06), 0.008, col)
	var kn := Vector3(at.x, y0 + (y1 - y0) * 0.55, at.z + 0.04)
	if hv:
		k.torus(k.st("gilt"), kn, Vector3.BACK, 0.09, 0.014, GOLD, 20, 6)
	else:
		k.torus(k.st("iron"), kn, Vector3.BACK, 0.08, 0.016, IRON, 16, 6)


# A halo standing up over the ridge end, facing out, with a gilt wing spread to either side of it.
static func _winged_halo(k, at: Vector3, out: Vector3, sc: float) -> void:
	var CH: GDScript = load("res://scripts/cloud_houses.gd")
	var o := Vector3(out.x, 0, out.z).normalized()
	var side := o.cross(Vector3.UP).normalized()
	var g: SurfaceTool = k.st("gilt")
	var c := at + o * 0.12 * sc + Vector3.UP * 0.42 * sc
	k.torus(g, c, o, 0.3 * sc, 0.045 * sc, GOLD, 28, 6)
	k.blob(g, at + o * 0.1 * sc + Vector3.UP * 0.06 * sc, Vector3.ONE * 0.09 * sc, GOLD, 6, 12)
	for s: float in [-1.0, 1.0]:
		CH._wing(k, at + o * 0.1 * sc + side * s * 0.12 * sc + Vector3.UP * 0.1 * sc, side * s, 1.35 * sc)


# A gilt finial (a turned boss, a ball) with a level halo hovering over it.
static func _finial(k, top: Vector3, sc: float) -> void:
	var g: SurfaceTool = k.st("gilt")
	k.lathe(g, [[0.0, 0.0, GOLD], [0.11 * sc, 0.0], [0.07 * sc, 0.12 * sc, null, true], [0.035 * sc, 0.3 * sc], [0.0, 0.32 * sc]], 12, top)
	k.blob(g, top + Vector3.UP * 0.42 * sc, Vector3.ONE * 0.11 * sc, GOLD, 6, 12)
	k.torus(g, top + Vector3.UP * 0.78 * sc, Vector3.UP, 0.36 * sc, 0.045 * sc, GOLD, 28, 6)


# An iron spike with a glowing ember bead at its collar.
static func _spike(k, top: Vector3, sc: float) -> void:
	var s: SurfaceTool = k.st("iron")
	k.lathe(s, [[0.0, 0.0, IRON], [0.16 * sc, 0.0], [0.12 * sc, 0.1 * sc, null, true], [0.06 * sc, 0.2 * sc], [0.0, 1.15 * sc]], 8, top)
	k.blob(k.st("ember"), top + Vector3.UP * 0.2 * sc, Vector3(0.1, 0.07, 0.1) * sc, Color(1, 0.5, 0.2), 5, 10)
	# two little horns swept back from the collar
	for sd: float in [-1.0, 1.0]:
		_horn(k, top + Vector3(sd * 0.1 * sc, 0.12 * sc, 0), Basis(Vector3(sd, 0, 0), Vector3.UP, Vector3.BACK), 0.35 * sc)


# Cresting along a ridge: gilt balls on little stems (heaven), or iron spikes (hell), every `step` m.
static func _ridge(k, a: Vector3, b: Vector3, step: float, hv: bool) -> void:
	var n := maxi(1, roundi(a.distance_to(b) / step))
	for i in n + 1:
		var p := a.lerp(b, float(i) / n) + Vector3.UP * 0.02
		if hv:
			var g: SurfaceTool = k.st("gilt")
			k.lathe(g, [[0.0, 0.0, GOLD], [0.045, 0.0], [0.02, 0.1], [0.0, 0.11]], 8, p)
			k.blob(g, p + Vector3.UP * 0.15, Vector3.ONE * 0.055, GOLD, 5, 10)
		else:
			k.lathe(k.st("iron"), [[0.0, 0.0, IRON], [0.085, 0.0], [0.05, 0.08], [0.0, 0.55 if i % 2 == 0 else 0.38]], 6, p)


# A horned skull over the door, half sunk in the wall (the crooked crypt's relief skull), little horns at its temples.
static func _door_skull(k, at: Vector3, out: Vector3, sc: float) -> void:
	var o := Vector3(out.x, 0, out.z).normalized()
	var side := o.cross(Vector3.UP).normalized()
	load("res://scripts/crooked_crypt.gd")._skull(k.st("bone"), at, o, 1.4 * sc, Color(0.84, 0.79, 0.68), 0)
	for s: float in [-1.0, 1.0]:
		_horn(k, at + side * s * 0.16 * sc + Vector3.UP * 0.14 * sc + o * 0.08 * sc, Basis(side * s, Vector3.UP, o), 0.42 * sc)


# Two horns out of a gable just under its ridge, curling out to the sides and up (a demon's brow on the house).
static func _horn_pair(k, at: Vector3, out: Vector3, sc: float) -> void:
	var o := Vector3(out.x, 0, out.z).normalized()
	var side := o.cross(Vector3.UP).normalized()
	for s: float in [-1.0, 1.0]:
		_horn(k, at + side * s * 0.28 * sc + o * 0.05, Basis(side * s, Vector3.UP, o), sc)


# One horn from root: bas.x = the side it sweeps to, bas.z = out. A tapering ribbed tube along a cubic curve, bone
# to a black tip (brimstone_forge.gd's horn, turned to any face and scaled).
static func _horn(k, root: Vector3, bas: Basis, sc: float) -> void:
	var ctl := [Vector3(0, 0, 0.04), Vector3(0.45, -0.05, 0.32), Vector3(1.05, 0.2, 0.45), Vector3(1.0, 1.05, 0.6)]
	var pts := [root - bas.z * 0.08 * sc]
	var radii := [0.0]
	var cols := [HORN]
	var N := 18
	for i in N + 1:
		var t := float(i) / N
		var u := 1.0 - t
		var lp: Vector3 = ctl[0] * u * u * u + ctl[1] * 3.0 * u * u * t + ctl[2] * 3.0 * u * t * t + ctl[3] * t * t * t
		pts.append(root + bas * lp * sc)
		var rib := sin(t * 30.0) * (1.0 - t)
		radii.append(0.17 * sc * pow(1.0 - t, 0.8) * (1.0 + 0.06 * rib) if i < N else 0.0)
		cols.append(HORN.lerp(HORN_TIP, smoothstep(0.35, 0.95, t)).darkened(0.12 * maxf(-rib, 0.0)))
	_tube(k.st("horn"), pts, radii, cols, 9)


static func _tube(st: SurfaceTool, pts: Array, radii: Array, cols: Array, sides: int) -> void:
	var rings := []
	var side := Vector3.RIGHT
	var n := pts.size()
	for i in n:
		var t: Vector3
		if i == 0:
			t = ((pts[1] as Vector3) - (pts[0] as Vector3)).normalized()
		elif i == n - 1:
			t = ((pts[i] as Vector3) - (pts[i - 1] as Vector3)).normalized()
		else:
			t = ((pts[i + 1] as Vector3) - (pts[i - 1] as Vector3)).normalized()
		side = side - t * side.dot(t)
		if side.length() < 0.01:
			side = t.cross(Vector3.FORWARD)
		side = side.normalized()
		var up := t.cross(side)
		var ring := []
		for j in sides:
			var a := TAU * j / sides
			ring.append((pts[i] as Vector3) + (side * cos(a) + up * sin(a)) * float(radii[i]))
		rings.append(ring)
	for i in n - 1:
		for j in sides:
			var j2 := (j + 1) % sides
			var a: Vector3 = rings[i][j]
			var b: Vector3 = rings[i][j2]
			var c: Vector3 = rings[i + 1][j2]
			var d: Vector3 = rings[i + 1][j]
			for tri: Array in [[a, c, b, cols[i], cols[i + 1], cols[i]], [a, d, c, cols[i], cols[i + 1], cols[i + 1]]]:
				if ((tri[1] as Vector3) - (tri[0] as Vector3)).cross((tri[2] as Vector3) - (tri[0] as Vector3)).length_squared() < 1e-12:
					continue
				st.set_color(tri[3])
				st.add_vertex(tri[0])
				st.set_color(tri[4])
				st.add_vertex(tri[1])
				st.set_color(tri[5])
				st.add_vertex(tri[2])
