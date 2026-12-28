# Cloud houses (Dec 13, Ted's holy/unholy buildings, set 1: "heavenly homes for map-makers"). Three "building"
# kinds (HollowBuildings.CLOUD_HOUSES), each sitting on a puffy cloud whose top you can walk on. NOT walk-in: solid
# structures under 40,000 triangles whose collision matches what you see. Front +z, origin the bottom middle.
#   cloud_cottage  medieval: a jettied cottage of oak timbers and white lime plaster, joist ends under the jetty, a
#                  steep roof of fish-scale tiles with a gilded ridge, bargeboards, a marble chimney with a gilded cap,
#                  a winged halo on the front.
#   cloud_villa    current-day: two clean rendered boxes (the upper one cantilevered out over the lower), gilded
#                  copings, big round portholes, a roof terrace behind a glass balustrade, a dome on a marble drum.
#   cloud_tower    a round tower: marble plinth, plastered shaft with a string course, a corbelled gallery with a
#                  gilded railing (you can stand on it), a pointed tiled roof (or, by look, a gilded onion dome).
# Every one: little golden wings at the eaves, a halo weathervane (a gilded arrow with a winged tail under a hovering
# halo), round windows in gilded rings whose panes glow warm (faintly by day; lit at night, coming on one by one as it
# gets dark, each a slow fade, never a flash). No doors (Ted's Market rule: nothing looks usable unless it works):
# the residents fly in.
# Looks: 0 Morning (white walls, sky-blue roof), 1 Gilded (pale-gold walls, gilded roof), 2 Twilight (lavender),
# 3 Dawn (rose).
#
# The clouds: lumpy superellipsoid puffs (a flat-topped deck to walk on, billows round its rim and under it) with
# smooth normals of their own surface, eased toward the whole cloud's; their rims fade softly (depth-prepass alpha, as
# the angel school's "ax_cloud"), the noise in them broad (about a metre), so nothing fine shimmers. Each puff is its
# own convex shape (a coarser copy of the same surface) to stand on.
# Night: the panes, the clouds' glow and the gilt's faked sky follow Lamp.darkness (the same value graphics.gd gives
# the street lights), read by a small NightSync node in each house; set_night() does it by hand.
# Flicker safety: every glow under the glow threshold (the brightest pane 0.75 linear), nothing pulses; no two faces
# in one plane (timbers stand out of the plaster by different amounts, the roof slabs end in the ridge's plane;
# checked by tools/_ag_cloud_view.gd while it was being built); patterns (tiles, grain, veins) fade out before they
# get fine enough to shimmer.
extends RefCounted

const PG = preload("res://scripts/playground.gd")
const Lamp = preload("res://scripts/lamp.gd")
const Wear = preload("res://scripts/cloud_house_skin.gd")   # (Dec 28: the walls, the hewn timbers, the window rings, the wings)
const B12 = preload("res://scripts/finish2_b12.gd")   # (Dec 24: the tiles, the villa's cladding, the tower's stone, the rooms behind the glass)

const KINDS := {
	"cloud_cottage": "Cloud cottage (heavenly, timber and plaster)",
	"cloud_villa": "Cloud villa (heavenly, modern, domed)",
	"cloud_tower": "Cloud tower (heavenly, round, winged roof)",
}
# (what each takes up, as it was first measured: maps and the palette go by it)
const SIZES := {"cloud_cottage": Vector3(12.32075, 9.9495, 11.52193), "cloud_villa": Vector3(15.42288, 10.5, 13.10991), "cloud_tower": Vector3(9.412341, 15.1, 9.58704)}
const LOOKS := ["Morning (white, sky blue)", "Gilded (pale gold)", "Twilight (lavender)", "Dawn (rose)"]

# Vertex colours, as seen
const GOLD := Color(0.96, 0.8, 0.42)
const ROSE_GOLD := Color(0.93, 0.7, 0.58)
const MARBLE := Color(0.95, 0.94, 0.92)
const WALLS := [Color("#f7f4ec"), Color("#f2e3bb"), Color("#f3f1f6"), Color("#f7e9e4")]
const TILES := [Color("#7db1e8"), Color("#ddb75e"), Color("#a6a1e2"), Color("#e8a5b0")]
const TIMBER := [Color("#8b6a48"), Color("#7a5639"), Color("#857f8c"), Color("#946a4c")]
const RENDER := [Color("#f7f6f2"), Color("#f3e5c0"), Color("#cdc3ec"), Color("#f8ddd6")]
const CLOUD := [Color("#ffffff"), Color("#fff5df"), Color("#f3f0ff"), Color("#fff1f1")]
const SKY := Color("#86baec")
const PANE_LAMP := Color(1.0, 0.8, 0.52)

# bucket -> SOLID_SHADER mode ("cloud", "pane" and "glass" have their own)
const SOLID_MODES := {"plaster": 0, "timber": 1, "tiles": 2, "gilt": 3, "marble": 4, "render": 5, "tiles_cone": 6, "paint": 7}

static var _built := {}
static var _mats := {}
static var _shaders := {}


static func size(kind: String) -> Vector3:
	return SIZES.get(kind, SIZES["cloud_cottage"])


static func looks(_kind := "") -> Array:
	return LOOKS


static func make(kind: String, look := 0) -> Node3D:
	if not KINDS.has(kind):
		kind = "cloud_cottage"
	look = clampi(look, 0, 3)
	var d := _data(kind, look)
	var root := Node3D.new()
	root.name = kind.to_pascal_case()
	root.set_meta("cloud_house", kind)
	var mi := MeshInstance3D.new()
	mi.name = "Mesh"
	mi.mesh = d["mesh"]
	root.add_child(mi)
	foot(root, kind, look)
	var body := StaticBody3D.new()
	body.name = "Body"
	body.collision_layer = 1
	root.add_child(body)
	for s: Array in d["shapes"]:
		var cs := CollisionShape3D.new()
		cs.shape = s[0]
		cs.transform = s[1]
		body.add_child(cs)
	var ns := NightSync.new()
	ns.name = "NightSync"
	ns.mats = night_materials()
	root.add_child(ns)
	return root


# Follows the daylight: hands Lamp.darkness to the shared materials whenever it changes (a float compare a frame).
class NightSync extends Node:
	var mats: Array = []
	var _last := -1.0

	func _process(_delta: float) -> void:
		var n: float = Lamp.darkness
		if n == _last:
			return
		_last = n
		for m: ShaderMaterial in mats:
			m.set_shader_parameter("night", n)


# How dark it is (0 day .. 1 night), by hand (the preview tools; graphics.gd could call it too).
static func set_night(n: float) -> void:
	for m: ShaderMaterial in night_materials():
		m.set_shader_parameter("night", n)


static func night_materials() -> Array:
	var out := []
	for b in ["pane", "cloud", "gilt", "b_croom"]:
		out.append(material(b))
	return out


# Every material these use (fx_warmup.gd can compile them before a round).
static func materials() -> Array:
	var out := []
	for b in SOLID_MODES.keys() + ["cloud", "foot_0", "fluff_0", "pane", "glass", "b_timber"] + B12.CLOUD_MODES.keys():
		out.append(material(b))
	return out


static func material(bucket: String) -> Material:
	if _mats.has(bucket):
		return _mats[bucket]
	if B12.CLOUD_MODES.has(bucket):
		return B12.cloud_material(bucket)
	var m: Material
	match bucket:
		"cloud":
			var sm := ShaderMaterial.new()
			sm.shader = _sh("cloud", CLOUD_SHADER)
			m = sm
		"foot_0", "foot_1", "foot_2", "foot_3":   # (the houses' own clouds)
			m = load("res://scripts/cumulus.gd").cloth(bucket, 0.62, 0.95, FOOT_LIGHT[int(bucket.right(1))], 1.0)
		"fluff_0", "fluff_1", "fluff_2", "fluff_3":
			m = Wear.fluff(FOOT_LIGHT[int(bucket.right(1))])
		"b_timber":
			m = load("res://scripts/board_grain.gd").timbers()
		"pane":
			var sm := ShaderMaterial.new()
			sm.shader = _sh("pane", PANE_SHADER)
			m = sm
		"glass":
			var g := StandardMaterial3D.new()
			g.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			g.albedo_color = Color(0.84, 0.93, 1.0, 0.2)
			g.roughness = 0.06
			g.metallic_specular = 0.7
			m = g
		_:
			var sm := ShaderMaterial.new()
			sm.shader = _sh("solid", SOLID_SHADER)
			sm.set_shader_parameter("mode", SOLID_MODES.get(bucket, 7))
			m = sm
	_mats[bucket] = m
	return m


static func _sh(key: String, code: String) -> Shader:
	if not _shaders.has(key):
		var s: Shader = load("res://scripts/shader_ahead.gd").of(code)
		_shaders[key] = s
	return _shaders[key]


static func _data(kind: String, look: int) -> Dictionary:
	if not KINDS.has(kind):
		kind = "cloud_cottage"
	var key := "%s_%d" % [kind, look]
	if not _built.has(key):
		_built[key] = _build(kind, look)
	return _built[key]


static func _build(kind: String, look: int) -> Dictionary:
	var k := PG.Kit.new()
	var rng := rng_of(kind)
	var top := TOP
	for p: Array in puffs_of(kind, rng):   # (what one stands on; the cloud itself is sculpted: foot())
		k.shapes.append([_puff_solid(p[0], p[1], p[2]), Transform3D()])
	match kind:
		"cloud_villa": _villa(k, look, top, rng)
		"cloud_tower": _tower(k, look, top, rng)
		_: _cottage(k, look, top, rng)
	var mesh := ArrayMesh.new()
	var names: Array = k.sts.keys()
	names.sort()
	for b: String in names:
		var st: SurfaceTool = k.sts[b]
		st.index()
		st.generate_normals()
		st.commit(mesh)
		mesh.surface_set_material(mesh.get_surface_count() - 1, material(b))
	return {"mesh": mesh, "shapes": k.shapes}


# ---------------------------------------------------------------- the cloud

const FOOT_FILE := "res://assets/cloud_feet.res"
const FOOT := {"cloud_cottage": Vector2(5.3, 4.7), "cloud_villa": Vector2(6.7, 5.5), "cloud_tower": Vector2(3.8, 3.8)}   # (half the deck, x and z)
const TOP := 1.2       # the cloud's deck: the house stands on it
# (by look: how it takes the light, as cumulus.gd COLORS)
const FOOT_LIGHT := [
	{"sun": Vector3(1.0, 0.98, 0.60), "open": Vector3(0.63, 0.92, 1.52), "fold": Vector3(0.42, 0.66, 1.42), "edge": Vector3(1.0, 0.78, 0.42), "gild": 0.5},
	{"sun": Vector3(1.0, 0.94, 0.42), "open": Vector3(0.68, 0.92, 1.42), "fold": Vector3(0.46, 0.66, 1.32), "edge": Vector3(1.0, 0.58, 0.10), "gild": 1.1},
	{"sun": Vector3(0.95, 0.90, 0.72), "open": Vector3(0.70, 0.84, 1.62), "fold": Vector3(0.50, 0.54, 1.46), "edge": Vector3(1.0, 0.66, 0.70), "gild": 0.6},
	{"sun": Vector3(1.0, 0.86, 0.56), "open": Vector3(0.86, 0.80, 1.18), "fold": Vector3(0.66, 0.52, 0.98), "edge": Vector3(1.0, 0.56, 0.30), "gild": 0.7},
]

static var _feet: Resource


# The cloud's puffs, [middle, half sizes, exponent]: the deck (a flat-topped superellipsoid, its top at TOP), a ring of billows round
# its rim standing 0.15 to 0.45 m above it (the house is always well inside them), and a ring of lower ones bulging out underneath.
# They are what one bumps into and stands on; tools/cloud_foot_bake.gd sculpts the skin over the same ones.
static func puffs_of(kind: String, rng: RandomNumberGenerator) -> Array:
	var rx: float = (FOOT[kind] as Vector2).x
	var rz: float = (FOOT[kind] as Vector2).y
	var out := [[Vector3(0.0, TOP - 0.85, 0.0), Vector3(rx, 0.85, rz), 4.0]]
	var n := int(PI * (rx + rz) / 1.7)
	for i in n:
		var a := TAU * (i + rng.randf_range(-0.2, 0.2)) / n
		var rr := rng.randf_range(0.85, 1.25)
		var c := Vector3(cos(a) * (rx - rr * 0.35), TOP - rr * 0.62 + rng.randf_range(0.05, 0.3), sin(a) * (rz - rr * 0.35))
		out.append([c, Vector3(rr, rr * 0.75, rr * rng.randf_range(0.9, 1.1)), 2.0])
		rng.randf()   # (spent on something that is gone: the windows' lamps come after it)
	for i in n:
		var a := TAU * (i + 0.5 + rng.randf_range(-0.25, 0.25)) / n
		var rr := rng.randf_range(0.7, 1.0)
		var c := Vector3(cos(a) * (rx + 0.1), rng.randf_range(0.25, 0.5), sin(a) * (rz + 0.1))
		out.append([c, Vector3(rr, rr * 0.7, rr), 2.0])
		rng.randf()
	return out


# The numbers a kind's own things are drawn with: the same for every look and every screen.
static func rng_of(kind: String) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = int({"cloud_cottage": 71213, "cloud_villa": 72431, "cloud_tower": 73693}[kind])
	return rng


# A puff to stand on: its own convex shape.
static func _puff_solid(c: Vector3, r: Vector3, e: float) -> ConvexPolygonShape3D:
	var hull := PackedVector3Array()
	for i in 7:
		var t := PI * i / 6.0
		for j in (1 if i == 0 or i == 6 else 12):
			var a := TAU * j / 12.0
			var d := Vector3(cos(a) * sin(t), cos(t), sin(a) * sin(t))
			hull.append(c + d / pow(_sf(d, r, e), 1.0 / e))
	var sh := ConvexPolygonShape3D.new()
	sh.points = hull
	return sh


# The cloud under a house, sculpted (tools/cloud_foot_bake.gd) and lit as the clouds of cumulus.gd are: billows of many sizes over the same puffs,
# lit from above, shaded underneath, their outline feathered. One mesh and one shader on every graphics setting. The skin throws no shadow,
# a plainer shape a hand inside it does (as cumulus.gd), and is drawn too: it is what one sees where the skin's crests fray.
# Round the outline a fringe of vapor (cloud_house_skin.gd FLUFF), the same on every setting too.
static func foot(root: Node3D, kind: String, look: int) -> void:
	if _feet == null:
		_feet = load(FOOT_FILE)
	for e: Array in [["Cloud", kind, material("foot_%d" % look), GeometryInstance3D.SHADOW_CASTING_SETTING_OFF],
			["Shade", kind + "__shadow", material("foot_%d" % look), GeometryInstance3D.SHADOW_CASTING_SETTING_ON],
			["Fluff", kind + "__fluff", material("fluff_%d" % look), GeometryInstance3D.SHADOW_CASTING_SETTING_OFF]]:
		var mi := MeshInstance3D.new()
		mi.name = e[0]
		mi.mesh = _feet.get_meta(e[1])
		mi.material_override = e[2]
		mi.cast_shadow = e[3]
		mi.set_meta("keep_far", true)
		if e[0] == "Fluff":
			mi.extra_cull_margin = 0.8   # (its corners are spread in the shader)
		root.add_child(mi)


# F(p) = ((x/rx)^2 + (z/rz)^2)^(e/2) + |y/ry|^e: 1 on the puff's surface (round seen from above; e = 2 an
# ellipsoid, 4 flat-topped). Homogeneous of degree e, so a direction d reaches the surface at d / F(d)^(1/e).
static func _sf(p: Vector3, r: Vector3, e: float) -> float:
	var q := (p.x / r.x) * (p.x / r.x) + (p.z / r.z) * (p.z / r.z)
	return pow(q, e * 0.5) + pow(absf(p.y / r.y), e)


static func _sn(p: Vector3, r: Vector3, e: float) -> Vector3:
	var q := (p.x / r.x) * (p.x / r.x) + (p.z / r.z) * (p.z / r.z)
	var k := pow(q, e * 0.5 - 1.0) if q > 0.000001 else 0.0
	var gy := pow(absf(p.y / r.y), e - 1.0) * signf(p.y) / r.y
	return Vector3(k * p.x / (r.x * r.x), gy, k * p.z / (r.z * r.z)).normalized()


# One puff at c, half-sizes r, exponent e, lat x lon (a fixed-seed wobble `lump`); its normals its own surface's,
# eased toward the whole cloud's (whole = [middle, half-sizes]) so the billows shade as one soft mass. COLOR: the
# tint, alpha a number for its own noise. Its convex shape (6 x 12, no wobble) goes into shapes.
static func _puff(cl: SurfaceTool, shapes: Array, c: Vector3, r: Vector3, e: float, lat: int, lon: int, tint: Color, whole: Array, lump: float, seed: float) -> void:
	var pts := []
	var nrm := []
	var wc: Vector3 = whole[0]
	var wr: Vector3 = whole[1]
	for i in lat + 1:
		var t := PI * i / lat
		for j in lon:
			var a := TAU * j / lon + 0.37 * i
			var d := Vector3(cos(a) * sin(t), cos(t), sin(a) * sin(t))
			var p := d / pow(_sf(d, r, e), 1.0 / e)
			var kk := 1.0 + lump * (sin(a * 3.0 + seed + t * 2.0) * 0.6 + sin(a * 5.0 - seed * 1.7 + t * 3.0) * 0.4) * sin(t)
			pts.append(c + p * kk)
			var cn := ((c + p - wc) / (wr * wr)).normalized()
			nrm.append(_sn(p, r, e).lerp(cn, 0.22).normalized())
	var col := Color(tint.r, tint.g, tint.b, fmod(seed * 0.618, 1.0))
	var put := func(ia: int, ib: int, ic: int) -> void:
		var pa: Vector3 = pts[ia]
		var pb: Vector3 = pts[ib]
		var pc: Vector3 = pts[ic]
		if (pb - pa).cross(pc - pa).dot((pa + pb + pc) / 3.0 - c) > 0.0:   # (clockwise seen from outside)
			var t2 := ib
			ib = ic
			ic = t2
		for v: int in [ia, ib, ic]:
			cl.set_color(col)
			cl.set_normal(nrm[v])
			cl.add_vertex(pts[v])
	for i in lat:
		for j in lon:
			var i00 := i * lon + j
			var i01 := i * lon + (j + 1) % lon
			var i10 := i00 + lon
			var i11 := i01 + lon
			if i > 0:
				put.call(i00, i11, i01)
			if i < lat - 1:
				put.call(i00, i10, i11)
	shapes.append([_puff_solid(c, r, e), Transform3D()])


# ---------------------------------------------------------------- shared parts

# A lump (an ellipsoid at c, half-sizes r along the basis' columns): feathers, a wing's shoulder.
static func _ell(k, st: SurfaceTool, c: Vector3, bas: Basis, r: Vector3, col: Color, lat := 5, lon := 10) -> void:
	k.grp(st)
	var pt := func(i: int, j: int) -> Vector3:
		var t := PI * i / lat
		var a := TAU * j / lon
		return c + bas * Vector3(cos(a) * sin(t) * r.x, cos(t) * r.y, sin(a) * sin(t) * r.z)
	for i in lat:
		for j in lon:
			var v00: Vector3 = pt.call(i, j)
			var v01: Vector3 = pt.call(i, j + 1)
			var v10: Vector3 = pt.call(i + 1, j)
			var v11: Vector3 = pt.call(i + 1, j + 1)
			var out := (v00 + v11) * 0.5 - c
			if i == 0:
				k.tri(st, v00, v10, v11, col, out)
			elif i == lat - 1:
				k.tri(st, v00, v10, v01, col, out)
			else:
				k.quad(st, v00, v10, v11, v01, col, out)


# A little golden wing at root, spreading toward `out` (level), standing up in the plane of out and up: a plump
# shoulder and five feathers fanned from nearly upright to level, the long ones in the middle, each turned a few
# degrees from the next (no two in one plane).
static func _wing(k, root: Vector3, out: Vector3, sc: float, col := GOLD) -> void:
	var o := Vector3(out.x, 0.0, out.z).normalized()
	var up := Vector3.UP
	var side := o.cross(up).normalized()
	var g: SurfaceTool = k.st("gilt")
	_ell(k, g, root + o * 0.05 * sc + up * 0.03 * sc, Basis(o, up, side), Vector3(0.12, 0.08, 0.045) * sc, col, 5, 10)
	var fan := [[82.0, 0.34], [63.0, 0.45], [44.0, 0.52], [25.0, 0.47], [7.0, 0.36]]
	for j in fan.size():
		var ang := deg_to_rad(float(fan[j][0]))
		var ln: float = float(fan[j][1]) * sc
		var dir := (o * cos(ang) + up * sin(ang)).normalized()
		var thin := side.rotated(dir, deg_to_rad(4.0 * j - 8.0))
		var wide := thin.cross(dir).normalized()
		_ell(k, g, root + dir * (ln * 0.5 + 0.03 * sc), Basis(dir, wide, thin), Vector3(ln * 0.5, 0.055 * sc, 0.02 * sc), col, 4, 9)


# The halo weathervane: a turned boss, a rod with a ball, a gilded arrow with a winged tail, a halo hovering round
# the rod's top.
static func _vane(k, base: Vector3, h := 1.1) -> void:
	var g: SurfaceTool = k.st("gilt")
	k.lathe(g, [[0.0, 0.0, GOLD], [0.1, 0.0], [0.085, 0.06, null, true], [0.035, 0.16], [0.0, 0.17]], 12, base)
	k.bar(g, base, base + Vector3.UP * h, 0.024, GOLD, 8)
	k.blob(g, base + Vector3.UP * (h * 0.38), Vector3.ONE * 0.065, GOLD, 6, 12)
	var a := base + Vector3.UP * (h * 0.64)
	k.bar(g, a + Vector3(-0.42, 0.0, 0.0), a + Vector3(0.34, 0.0, 0.0), 0.02, GOLD, 6)
	k.lathe(g, [[0.0, 0.0, GOLD], [0.075, 0.0], [0.0, 0.22]], 10, a + Vector3(0.34, 0.0, 0.0), Callable(), Basis(Vector3.UP, Vector3.RIGHT, Vector3.FORWARD))
	_wing(k, a + Vector3(-0.38, -0.03, 0.0), Vector3.LEFT, 0.42)
	k.blob(g, base + Vector3.UP * (h + 0.03), Vector3.ONE * 0.05, GOLD, 6, 12)
	k.torus(g, base + Vector3.UP * (h + 0.03), Vector3.UP, 0.21, 0.03, GOLD, 28, 6)


# A round window on a wall at c (on the wall's face), looking `out`: a pane that glows (COLOR.a: how dark it must get
# before it's lit, so they come on one by one), a gilded ring, a gilded cross of glazing bars (`bars`), and a collar
# reaching back into a curved wall (`collar` deep).
static func _window(k, c: Vector3, out: Vector3, r: float, rng: RandomNumberGenerator, bars: bool, collar := 0.0, ring := GOLD) -> void:
	var up := Vector3.UP
	var side := up.cross(out).normalized()
	var lamp := rng.randf()
	var on := rng.randf_range(0.32, 0.6)
	B12.room_pane(k, c + out * 0.02, out, r + (0.06 if collar > 0.0 else 0.03), lamp, fposmod(lamp * 13.7, 1.0), on)
	if not bars:   # (the villa's portholes)
		B12.porthole(k, c, out, r, MARBLE, ring)
		return
	var g: SurfaceTool = k.st("gilt")
	Wear.ring(k, c, out, r, ring)
	if collar > 0.0:
		k.lathe(g, [[r + 0.07, -collar, ring], [r + 0.07, 0.0]], 40, c, Callable(), Basis(side, out, side.cross(out)))
	if bars:
		var bas := Basis(side, up, out)
		k.cbox(g, c + out * 0.035, Vector3(r * 2.0 + 0.02, 0.04, 0.026), 0.006, ring, bas)
		k.cbox(g, c + out * 0.035, Vector3(0.04, r * 2.0 + 0.02, 0.04), 0.006, ring, bas)


# A slab from its top outline `pts` (in order round it), th thick down its normal (the side facing `hint`), or down
# to `bots` if given; the top face in top_b (with `uvs`), the rest in under_b ("": not drawn); a convex shape to bump into.
static func _slab(k, top_b: String, under_b: String, pts: Array, th: float, col: Color, ucol: Color, uvs: Array = [], hint := Vector3.UP, bots: Array = []) -> void:
	var n := pts.size()
	var nrm := Vector3.ZERO
	for i in n:   # (Newell's normal)
		var a: Vector3 = pts[i]
		var c: Vector3 = pts[(i + 1) % n]
		nrm += Vector3((a.y - c.y) * (a.z + c.z), (a.z - c.z) * (a.x + c.x), (a.x - c.x) * (a.y + c.y))
	nrm = nrm.normalized()
	if nrm.dot(hint) < 0.0:
		nrm = -nrm
	var bot := bots.duplicate()
	if bot.is_empty():
		for p: Vector3 in pts:
			bot.append(p - nrm * th)
	var mid := Vector3.ZERO
	for p: Vector3 in pts + bot:
		mid += p
	mid /= n * 2
	var sh := ConvexPolygonShape3D.new()
	sh.points = PackedVector3Array(pts + bot)
	k.shapes.append([sh, Transform3D()])
	if top_b == "":   # (only the solid)
		return
	var st: SurfaceTool = k.st(top_b)
	k.grp(st)
	for i in range(1, n - 1):
		if uvs.is_empty():
			k.tri(st, pts[0], pts[i], pts[i + 1], col, nrm)
		else:
			k.tri(st, pts[0], pts[i], pts[i + 1], col, nrm, uvs[0], uvs[i], uvs[i + 1])
	var su: SurfaceTool = k.st(under_b)
	k.grp(su)
	for i in range(1, n - 1):
		k.tri(su, bot[0], bot[i], bot[i + 1], ucol, -nrm)
	for i in n:
		var a: Vector3 = pts[i]
		var c: Vector3 = pts[(i + 1) % n]
		var sd := (c - a).cross((bot[i] as Vector3) - a).normalized()
		if sd.dot((a + c) * 0.5 - mid) < 0.0:
			sd = -sd
		k.grp(su)
		k.quad(su, a, c, bot[(i + 1) % n], bot[i], ucol, sd)


# A turned solid round the y axis through `at` (playground.gd's lathe), and, if `collide`, a convex frustum for each
# step of its profile that rises (16-sided, just inside what's drawn). b "": only the solid.
static func _lathe(k, b: String, prof: Array, n: int, collide: bool, at := Vector3.ZERO) -> void:
	if b != "":
		k.lathe(k.st(b), prof, n, at)
	if not collide:
		return
	for i in prof.size() - 1:
		var p0: Array = prof[i]
		var p1: Array = prof[i + 1]
		if absf(float(p1[1]) - float(p0[1])) < 0.02:
			continue
		var pts := PackedVector3Array()
		for p: Array in [p0, p1]:
			var r: float = p[0]
			if r < 0.001:
				pts.append(at + Vector3(0.0, float(p[1]), 0.0))
				continue
			for j in 16:
				var a := TAU * j / 16.0
				pts.append(at + Vector3(cos(a) * r, float(p[1]), sin(a) * r))
		var sh := ConvexPolygonShape3D.new()
		sh.points = pts
		k.shapes.append([sh, Transform3D()])


# A gilded edge round a flat roof: four bars, each with its own box to bump into (x0..x1, z0..z1 the roof's outline;
# the bars stand outside it, w wide, yb..yt).
static func _coping(k, x0: float, x1: float, z0: float, z1: float, yb: float, yt: float, w: float, col: Color) -> void:
	var g: SurfaceTool = k.st("gilt")
	var ym := (yb + yt) * 0.5
	var h := yt - yb
	for sz: float in [-1.0, 1.0]:
		var c := Vector3((x0 + x1) * 0.5, ym, (z1 + w * 0.5) if sz > 0.0 else (z0 - w * 0.5))
		var s := Vector3(x1 - x0 + w * 2.0, h, w)
		k.cbox(g, c, s, 0.012, col)
		k.box_shape(c, s)
		for e: Array in [[yt - 0.045, 0.036], [yb + 0.04, 0.022]]:   # (two fillets run along it: a plain band looked like a strip of card)
			k.cbox(g, Vector3(c.x, e[0], c.z + sz * w * 0.5), Vector3(s.x + 0.024, e[1], 0.026), 0.008, col.darkened(0.04))
	for sx: float in [-1.0, 1.0]:
		var c := Vector3((x1 + w * 0.5) if sx > 0.0 else (x0 - w * 0.5), ym, (z0 + z1) * 0.5)
		var s := Vector3(w, h, z1 - z0)
		k.cbox(g, c, s, 0.012, col)
		k.box_shape(c, s)
		for e: Array in [[yt - 0.045, 0.036], [yb + 0.04, 0.022]]:
			k.cbox(g, Vector3(c.x + sx * w * 0.5, e[0], c.z), Vector3(0.026, e[1], z1 - z0 + w * 2.0 - 0.004), 0.008, col.darkened(0.04))


# ---------------------------------------------------------------- the cottage

# A timber on a wall face (wb: x along the wall, y up, z out of it; o: the face at u = 0, y = 0): its middle at u, y,
# w x h, standing `proud` out of the face and 3 cm + proud into it (so no two kinds share a back face either),
# turned `rot` about the wall's normal.
static func _tw(k, o: Vector3, wb: Basis, u: float, y: float, w: float, h: float, proud: float, col: Color, rot := 0.0) -> void:
	var into := 0.03 + proud
	var c := o + wb.x * u + Vector3.UP * y + wb.z * ((proud - into) * 0.5)
	var bas := wb * Basis(Vector3.BACK, rot) if rot != 0.0 else wb
	Wear.plank(k, c, Vector3(w, h, proud + into), col, bas, 32, 0.012)


# Half-timbering on one storey of one wall, between its corner posts (L apart, inner faces): a sill and a head rail,
# studs either side of each window and between, short rails over and under each window, and a long brace in an end
# panel with no window. Proud of the plaster: rails 4 cm, window rails 4.5, studs 5, braces 3.2 (the posts are 6):
# where two cross, never one plane. wins: [u, y, r, rails?].
static func _frame(k, o: Vector3, wb: Basis, L: float, y0: float, y1: float, wins: Array, col: Color) -> void:
	var hl := L * 0.5
	_tw(k, o, wb, 0.0, y0 + 0.075, L, 0.15, 0.04, col)
	_tw(k, o, wb, 0.0, y1 - 0.075, L, 0.15, 0.04, col)
	var ya := y0 + 0.15
	var yb := y1 - 0.15
	var studs := []
	for w: Array in wins:
		for sg: float in [-1.0, 1.0]:
			studs.append(float(w[0]) + sg * (float(w[2]) + 0.17))
	var n := maxi(roundi(L / 0.7), 2)
	for i in range(1, n):
		studs.append(-hl + L * i / n)
	var keep := []
	for s: float in studs:
		var ok := absf(s) < hl - 0.22
		for w: Array in wins:
			if absf(s - float(w[0])) < float(w[2]) + 0.12:
				ok = false
		for q: float in keep:
			if absf(s - q) < 0.3:
				ok = false
		if ok:
			keep.append(s)
	keep.sort()
	var peg := func(u: float, y: float, proud: float) -> void: Wear.peg(k, o + wb.x * u + Vector3.UP * y + wb.z * proud, wb.z, col)
	for s: float in keep:
		_tw(k, o, wb, s, (ya + yb) * 0.5, 0.13, yb - ya, 0.05, col.darkened(0.03))
		for e: Array in [[ya - 0.06, -0.025], [yb + 0.06, 0.02]]:   # (its tenons pinned in the sill and the head)
			peg.call(s + float(e[1]), e[0], 0.04)
	for w: Array in wins:
		if w.size() > 3 and not w[3]:
			continue
		# (from stud to stud, whichever stand nearest: two rails hung in the air beside the middle window, Dec 28)
		var ul := -hl
		var ur := hl
		for s: float in keep:
			if s < float(w[0]) - float(w[2]):
				ul = maxf(ul, s + 0.065)
			elif s > float(w[0]) + float(w[2]):
				ur = minf(ur, s - 0.065)
		for sg: float in [-1.0, 1.0]:
			var yr := float(w[1]) + sg * (float(w[2]) + 0.14)
			_tw(k, o, wb, (ul + ur) * 0.5, yr, ur - ul, 0.11, 0.045, col)
			for s: float in keep:   # (and pinned to them)
				if absf(s - (ul - 0.065)) < 0.001 or absf(s - (ur + 0.065)) < 0.001:
					peg.call(s, yr, 0.05)
	if keep.is_empty():
		return
	for e: Array in [[-hl, float(keep[0]) - 0.065], [float(keep[keep.size() - 1]) + 0.065, hl]]:
		var ua: float = e[0]
		var ub: float = e[1]
		if ub - ua < 0.45 or ub - ua > 1.4:
			continue
		var clear := true
		for w: Array in wins:
			if float(w[0]) + float(w[2]) > ua and float(w[0]) - float(w[2]) < ub:
				clear = false
		if not clear:
			continue
		var a := Vector2(ua, ya) if ua < 0.0 else Vector2(ub, ya)
		var b := Vector2(ub, yb) if ua < 0.0 else Vector2(ua, yb)
		var m := (a + b) * 0.5
		var d := b - a
		_tw(k, o, wb, m.x, m.y, d.length(), 0.12, 0.032, col.darkened(0.05), atan2(d.y, d.x))


# How far the limewash has gone at u along a wall and y up it: most near the foot, a little wherever; `turn`: every wall its own.
static func _rubbed(u: float, y: float, foot: float, turn: float) -> float:
	return clampf(0.5 * exp(-(y - foot) / 0.45) + 0.13 + 0.13 * sin(u * 1.9 + turn) * sin(y * 1.3 + turn * 2.0), 0.0, 1.0)


# The winged halo on the cottage's front: a gilded ring standing off the plaster, a little wing either side.
static func _cottage(k, look: int, F: float, rng: RandomNumberGenerator) -> void:
	var W := 5.0
	var D := 3.8
	var JET := 0.25
	var DU := D + JET * 2.0
	var hw := W * 0.5
	var hd := D * 0.5
	var hu := DU * 0.5
	var wall: Color = WALLS[look]
	var wood: Color = TIMBER[look]
	var y1 := F + 2.7    # the ground storey's top
	var y2 := F + 2.86   # the upper storey's floor, over the jetty's beam
	var E := F + 5.0     # the eaves
	# a marble plinth sunk in the cloud, the two storeys of plaster, the jetty's beam between them
	# (the plaster itself: under `walls`, a face at a time)
	k.cbox(k.st("b_cmarble"), Vector3(0.0, F - 0.1, 0.0), Vector3(W + 0.16, 0.8, D + 0.16), 0.03, Color(MARBLE, 0.85))
	for sz: float in [-1.0, 1.0]:   # (the jetty's beams: one along the front and one along the back, two between them)
		Wear.plank(k, Vector3(0.0, (y1 + y2) * 0.5, sz * (hu + 0.04 - 0.16)), Vector3(W + 0.1, y2 - y1, 0.32), wood.darkened(0.08), Basis(), 0, 0.015)
	for sx: float in [-1.0, 1.0]:
		Wear.plank(k, Vector3(sx * (hw + 0.047 - 0.1), (y1 + y2) * 0.5, 0.0), Vector3(0.2, y2 - y1, DU + 0.08 - 0.64), wood.darkened(0.12), Basis(), 1 if sx < 0.0 else 2, 0.015)
	k.box_shape(Vector3(0.0, (F - 0.5 + y2) * 0.5, 0.0), Vector3(W + 0.16, y2 - F + 0.5, D + 0.16))
	k.box_shape(Vector3(0.0, (y2 + E) * 0.5, 0.0), Vector3(W + 0.12, E - y2, DU + 0.12))
	# joist ends under the jetty, front and back
	for sz: float in [-1.0, 1.0]:
		for i in 11:
			Wear.plank(k, Vector3(-2.1 + i * 0.42, F + 2.6525, sz * (hd + JET * 0.5)), Vector3(0.11, 0.105, JET + 0.06), wood.darkened(0.12), Basis(), 4 | (32 if sz > 0.0 else 16), 0.01)
	# corner posts, both storeys (6 cm proud of both faces)
	for st: Array in [[F + 0.3, y1, hd], [y2, E, hu]]:
		for sx: float in [-1.0, 1.0]:
			for sz: float in [-1.0, 1.0]:
				Wear.plank(k, Vector3(sx * (hw - 0.05), (float(st[0]) + float(st[1])) * 0.5, sz * (float(st[2]) - 0.05)),
						Vector3(0.22, float(st[1]) - float(st[0]), 0.22), wood, Basis(), 0, 0.016)
	# the walls' framing and windows: [face, basis, length, ground windows, upper windows]
	var R_ := Vector3.RIGHT
	var U_ := Vector3.UP
	var walls := [
		[Basis(R_, U_, Vector3.BACK), W, [[-1.45, F + 1.5, 0.45], [1.45, F + 1.5, 0.45], [0.0, F + 1.5, 0.4]],
				[[-1.55, F + 3.95, 0.36], [0.0, F + 3.95, 0.48], [1.55, F + 3.95, 0.36]]],
		[Basis(Vector3.LEFT, U_, Vector3.FORWARD), W, [[-1.3, F + 1.5, 0.45], [1.3, F + 1.5, 0.45]], [[-1.1, F + 3.95, 0.4], [1.1, F + 3.95, 0.4]]],
		[Basis(Vector3.FORWARD, U_, R_), D, [[0.0, F + 1.5, 0.45]], [[0.0, F + 3.95, 0.42]]],
		[Basis(Vector3.BACK, U_, Vector3.LEFT), DU, [[0.0, F + 1.5, 0.45]], [[0.0, F + 3.95, 0.42]]],
	]
	for wi in walls.size():
		var wb: Basis = walls[wi][0]
		var side := absf(wb.z.x) > 0.5
		var o0 := wb.z * (hw if side else hd)
		var o1 := wb.z * (hw if side else hu)
		var L0 := (D if side else W) - 0.32
		var L1 := (DU if side else W) - 0.32
		# (foot and top of each buried in the beam, the plinth or the roof: no edge in a timber's plane)
		Wear.face(k, "b_clime", o0, wb, -(hd if side else hw), hd if side else hw, F + 0.2, y1 + 0.05, walls[wi][2], wall, 0.3, 0.09, [], [], 1.0, _rubbed.bind(F + 0.3, 3.0 * wi))
		Wear.face(k, "b_clime", o1, wb, -(hu if side else hw), hu if side else hw, y2 - 0.05, E - 0.02, walls[wi][3], wall, 0.3, 0.09, [], [], 0.25, _rubbed.bind(y2 - 1.0, 3.0 * wi + 40.0))
		_frame(k, o0, wb, L0, F + 0.3, y1, walls[wi][2], wood)
		_frame(k, o1, wb, L1, y2, E, walls[wi][3], wood)
		for w: Array in walls[wi][2]:
			_window(k, o0 + wb.x * float(w[0]) + U_ * float(w[1]), wb.z, w[2], rng, true)
		for w: Array in walls[wi][3]:
			_window(k, o1 + wb.x * float(w[0]) + U_ * float(w[1]), wb.z, w[2], rng, true)
	# the roof: two slabs of fish-scale tiles meeting in the ridge's plane (their ends cut plumb there, so neither
	# pokes through the other), boards under the eaves
	var P := 1.05
	var th := 0.16
	var s := sqrt(1.0 + P * P)
	var tv := th * s
	var R := E + tv + hu * P
	var ze := hu + 0.4
	var ye := R - ze * P
	var X := hw + 0.3
	var Ls := ze * s
	var tile: Color = TILES[look]
	var under := wood.lightened(0.15)
	for sz: float in [-1.0, 1.0]:
		var nn := Vector3(0.0, 1.0, sz * P) / s
		var top := [Vector3(-X, R, 0.0), Vector3(X, R, 0.0), Vector3(X, ye, sz * ze), Vector3(-X, ye, sz * ze)]
		var bot := [Vector3(-X, R - tv, 0.0), Vector3(X, R - tv, 0.0), Vector3(X, ye, sz * ze) - nn * th, Vector3(-X, ye, sz * ze) - nn * th]
		# (what you stand on is the slab's top; what is drawn there is tiles whose feet reach it, over a deck a little lower)
		var deck := top.map(func(p: Vector3) -> Vector3: return p - Vector3.UP * 0.05 * s if p.z == 0.0 else p - nn * 0.05)
		_slab(k, "timber", "timber", deck, th, under.darkened(0.3), under, [], Vector3.UP, bot)
		# (the boards one sees from below, under the eaves)
		for i in 3:
			var away := Ls - 0.075 - i * 0.145
			Wear.plank(k, Vector3(0.0, R, 0.0) + Vector3(0.0, -P, sz) / s * away - nn * (th + 0.006), Vector3(X * 2.0 - 0.02, 0.026, 0.138), under.darkened(0.06 * i), Basis(Vector3.RIGHT, nn, Vector3.RIGHT.cross(nn)), 4, 0.004)
		(k.shapes[k.shapes.size() - 1][0] as ConvexPolygonShape3D).points = PackedVector3Array(top + bot)
		var dn := Vector3(0.0, -P, sz) / s
		B12.tile_slope(k, Vector3(0.0, R, 0.0), Vector3.RIGHT, dn, nn, X, Ls, tile, func(x: float, d: float) -> bool: return sz < 0.0 and absf(x - 1.3) < 0.16 and absf(d / s - 0.95) < 0.14)
		if sz < 0.0:   # (lead round the chimney)
			for e: Array in [[Vector3(1.3, 0, 0.95 - 0.31), Vector3(0.76, 0.05, 0.12)], [Vector3(1.3, 0, 0.95 + 0.31), Vector3(0.76, 0.07, 0.2)], [Vector3(1.3 - 0.33, 0, 0.95), Vector3(0.12, 0.055, 0.98)], [Vector3(1.3 + 0.33, 0, 0.95), Vector3(0.12, 0.055, 0.98)]]:
				k.cbox(k.st("paint"), Vector3(e[0].x, R - e[0].z * P, -e[0].z), e[1], 0.012, Color(0.66, 0.68, 0.72), Basis(Vector3.RIGHT, nn, Vector3.RIGHT.cross(nn)))
	# gables of plaster up under the roof, a tie beam and two queen posts on each, a round window between them
	var yr := R - tv   # (the roof's underside at the ridge)
	for sx: float in [-1.0, 1.0]:
		_slab(k, "", "", [Vector3(sx * hw, E - 0.02, -hu - 0.02 / P), Vector3(sx * hw, E - 0.02, hu + 0.02 / P), Vector3(sx * hw, yr, 0.0)], 0.22, wall, wall, [], Vector3(sx, 0.0, 0.0))
		var wb := Basis(Vector3.FORWARD * sx, U_, R_ * sx)
		var o := R_ * sx * hw
		Wear.sheet(k, "b_clime", 12, 7,
				func(i: int, j: int) -> Vector3:
					var y := lerpf(E - 0.02, yr, j / 7.0)
					return o + U_ * y + wb.x * lerpf(-1.0, 1.0, i / 12.0) * maxf((yr - y) / P, 0.001),
				func(_p: Vector3) -> Vector3: return wb.z, wall,
				func(p: Vector3, _i: int, j: int) -> Array:
					return [Vector2(clampf(Wear.dirt(p.dot(wb.x), p.y, -9.0, 9.0, E - 0.02, 99.0, [[0.0, E + 0.85, 0.33]], 0.09, 0.2) + 0.3 * exp(-((yr - p.y) / P - absf(p.z)) / 0.15), 0.0, 1.0), 0.12), Vector2(9.0, 9.0)])
		_tw(k, o, wb, 0.0, E + 0.08, DU - 0.1, 0.16, 0.05, wood)
		for zq: float in [-0.75, 0.75]:
			var yt := yr - 0.75 * P + 0.02
			_tw(k, o, wb, zq, (E + 0.16 + yt) * 0.5, 0.14, yt - E - 0.16, 0.05, wood.darkened(0.03))
		_window(k, o + U_ * (E + 0.85), R_ * sx, 0.33, rng, true)
		# bargeboards under the verges (the two of a gable a few mm apart where they cross), a gilded boss at the apex
		for sz: float in [-1.0, 1.0]:
			var a := Vector3(0.0, -P, sz).normalized()
			var b := Vector3(0.0, 1.0, sz * P) / s
			var xb := sx * (X - 0.005 - (0.008 if sz < 0.0 else 0.0))
			var p0 := Vector3(xb, yr - 0.1 * P, sz * 0.1)
			var p1 := Vector3(xb, yr - (ze - 0.02) * P, sz * (ze - 0.02))
			Wear.plank(k, (p0 + p1) * 0.5 - b * 0.1, Vector3(p0.distance_to(p1), 0.24, 0.05), wood.darkened(0.1), Basis(a, b, a.cross(b)), 0, 0.01)
			for q: float in [0.09, 0.5, 0.91]:   # (pinned to the rafters behind it)
				Wear.peg(k, p0.lerp(p1, q) - b * 0.1 + R_ * sx * 0.025, R_ * sx, wood.darkened(0.1))
			# a little wing at the foot of each verge
			Wear.wing(k, Vector3(sx * (X + 0.05), ye - tv - 0.1, sz * (ze - 0.1)), Vector3(sx, 0.0, sz), 1.15, GOLD)
		k.blob(k.st("gilt"), Vector3(sx * (X + 0.03), yr - 0.06, 0.0), Vector3(0.07, 0.13, 0.13), GOLD, 6, 12)
	# a gilded roll along the ridge, a ball at each end
	k.bar(k.st("gilt"), Vector3(-X - 0.03, R + 0.02, 0.0), Vector3(X + 0.03, R + 0.02, 0.0), 0.09, GOLD, 10)
	for sx: float in [-1.0, 1.0]:
		k.blob(k.st("gilt"), Vector3(sx * (X + 0.08), R + 0.03, 0.0), Vector3.ONE * 0.12, GOLD, 6, 12)
	# the marble chimney through the back slope, a gilded cap
	var cc := Vector3(1.3, 0.0, -0.95)
	var cy0 := E - 0.3
	var cy1 := R + 0.5
	k.cbox(k.st("b_cwall"), Vector3(cc.x, (cy0 + cy1) * 0.5, cc.z), Vector3(0.6, cy1 - cy0, 0.6), 0.02, Color(MARBLE, 0.2))
	k.cbox(k.st("gilt"), Vector3(cc.x, cy1 + 0.05, cc.z), Vector3(0.74, 0.1, 0.74), 0.02, GOLD)
	k.cbox(k.st("gilt"), Vector3(cc.x, cy1 + 0.16, cc.z), Vector3(0.5, 0.12, 0.5), 0.02, GOLD.darkened(0.05))
	k.box_shape(Vector3(cc.x, (cy0 + cy1 + 0.22) * 0.5, cc.z), Vector3(0.74, cy1 + 0.22 - cy0, 0.74))
	_vane(k, Vector3(-1.1, R + 0.08, 0.0), 1.1)


# ---------------------------------------------------------------- the villa

static func _villa(k, look: int, F: float, rng: RandomNumberGenerator) -> void:
	var ren: Color = RENDER[look]
	var ring := GOLD if look != 3 else ROSE_GOLD
	var L1 := F + 3.0    # the lower box's top
	var L2 := F + 3.2    # its roof (the terrace)
	var U1 := F + 6.0    # the upper box's top
	var U2 := F + 6.2    # its roof
	# the lower box on a marble plinth sunk in the cloud, its roof slab, a gilded coping round it
	# (the render on both: below, a face at a time, round the windows)
	k.cbox(k.st("b_cmarble"), Vector3(0.0, F - 0.14, 0.0), Vector3(8.16, 0.52, 4.96), 0.03, Color(MARBLE, 0.85))
	k.cbox(k.st("b_cwall"), Vector3(0.0, (L1 + L2) * 0.5, 0.0), Vector3(8.04, L2 - L1, 4.84), 0.01, ren.darkened(0.03))
	k.box_shape(Vector3(0.0, (F - 0.4 + L2) * 0.5, 0.0), Vector3(8.16, L2 - F + 0.4, 4.96))
	_coping(k, -4.02, 4.02, -2.42, 2.42, L1 - 0.04, L2 + 0.06, 0.1, ring)
	# the upper box, cantilevered 0.6 m out over the front and 0.3 m past the right end
	var ux0 := -1.2
	var ux1 := 4.3
	var uz0 := -2.0
	var uz1 := 3.0
	var uc := Vector3((ux0 + ux1) * 0.5, 0.0, (uz0 + uz1) * 0.5)
	k.cbox(k.st("b_cwall"), Vector3(uc.x, (U1 + U2) * 0.5, uc.z), Vector3(ux1 - ux0 + 0.04, U2 - U1, uz1 - uz0 + 0.04), 0.01, Color(ren.darkened(0.03), 0.5))
	k.box_shape(Vector3(uc.x, (L2 + U2) * 0.5, uc.z), Vector3(ux1 - ux0 + 0.04, U2 - L2, uz1 - uz0 + 0.04))
	_coping(k, ux0 - 0.02, ux1 + 0.02, uz0 - 0.02, uz1 + 0.02, U1 - 0.04, U2 + 0.06, 0.1, ring)
	# the terrace's glass balustrade (front, left and back of the lower roof), a gilded rail on it, posts at the corners
	var gx0 := -3.92
	var gx1 := ux0 - 0.01
	var gz := 2.3
	var gh := 0.9
	var gs: SurfaceTool = k.st("glass")
	for e: Array in [[Vector3((gx0 + gx1) * 0.5 + 0.006, L2 + gh * 0.5, gz), Vector3(gx1 - gx0 - 0.012, gh, 0.024)],
			[Vector3((gx0 + gx1) * 0.5 + 0.006, L2 + gh * 0.5, -gz), Vector3(gx1 - gx0 - 0.012, gh, 0.024)],
			[Vector3(gx0, L2 + gh * 0.5, 0.0), Vector3(0.024, gh, gz * 2.0 + 0.024)]]:
		k.cbox(gs, e[0], e[1], 0.004, Color.WHITE)
		k.box_shape(e[0] + Vector3.UP * 0.05, (e[1] as Vector3) + Vector3(0.06, 0.1, 0.06))
	var g: SurfaceTool = k.st("gilt")
	k.tube(g, [Vector3(gx1, L2 + gh + 0.02, gz), Vector3(gx0, L2 + gh + 0.02, gz), Vector3(gx0, L2 + gh + 0.02, -gz), Vector3(gx1, L2 + gh + 0.02, -gz)], 0.032, ring, 8)
	for p: Vector3 in [Vector3(gx0, 0.0, gz), Vector3(gx0, 0.0, -gz)]:
		k.bar(g, Vector3(p.x, L2 - 0.02, p.z), Vector3(p.x, L2 + gh + 0.02, p.z), 0.04, ring, 10)
	# round windows: big portholes, slim gilded rings, no bars
	var U_ := Vector3.UP
	var faces := [
		[Basis(Vector3.RIGHT, U_, Vector3.BACK), Vector3(0.0, 0.0, 2.4), [[-2.6, F + 1.55, 0.72], [-0.4, F + 1.55, 0.72], [2.4, F + 1.55, 0.55]]],
		[Basis(Vector3.LEFT, U_, Vector3.FORWARD), Vector3(0.0, 0.0, -2.4), [[-1.8, F + 1.55, 0.6], [1.8, F + 1.55, 0.6]]],
		[Basis(Vector3.FORWARD, U_, Vector3.RIGHT), Vector3(4.0, 0.0, 0.0), [[0.0, F + 1.55, 0.62]]],
		[Basis(Vector3.BACK, U_, Vector3.LEFT), Vector3(-4.0, 0.0, 0.0), [[0.0, F + 1.55, 0.62]]],
		[Basis(Vector3.RIGHT, U_, Vector3.BACK), Vector3(0.0, 0.0, uz1), [[0.85, F + 4.6, 1.0], [3.15, F + 4.75, 0.5]]],
		[Basis(Vector3.LEFT, U_, Vector3.FORWARD), Vector3(0.0, 0.0, uz0), [[-1.55, F + 4.6, 0.75]]],
		[Basis(Vector3.FORWARD, U_, Vector3.RIGHT), Vector3(ux1, 0.0, 0.0), [[-0.5, F + 4.6, 0.6]]],
		[Basis(Vector3.BACK, U_, Vector3.LEFT), Vector3(ux0, 0.0, 0.0), [[0.5, F + 4.6, 0.6]]],
	]
	# (each face's own shadow gaps, along it: beside a window or behind a screen, never through one)
	var gaps := [[-1.5, 1.11], [0.0, -3.0, 3.0], [1.2, -1.2], [1.2, -1.2], [-0.55, 2.25], [0.17, -3.1], [0.6, -1.4], [-0.5, 1.4]]
	for fi in faces.size():
		var f: Array = faces[fi]
		var wb: Basis = f[0]
		for w: Array in f[2]:
			_window(k, (f[1] as Vector3) + wb.x * float(w[0]) + U_ * float(w[1]), wb.z, w[2], rng, false, 0.0, ring)
		var up_one := fi >= 4
		var ua := -4.0 if absf(wb.x.x) > 0.5 else -2.4
		var ub := -ua
		if up_one:   # (that box stands off the middle: from where to where along this face)
			var e0 := wb.x.dot(Vector3(ux0, 0.0, uz0))
			var e1 := wb.x.dot(Vector3(ux1, 0.0, uz1))
			ua = minf(e0, e1)
			ub = maxf(e0, e1)
		var yb := L2 if up_one else F
		var yt := U1 if up_one else L1
		Wear.face(k, "b_crender", f[1], wb, ua + 0.02, ub - 0.02, yb, yt, f[2], ren, 0.42, 0.17, gaps[fi], [yt - (0.17 if up_one else 0.34)], 0.12 if up_one else 0.75)
	for e: Array in [[Vector3(4.0, 0, 2.4), F, L1, 0.75], [Vector3(-4.0, 0, 2.4), F, L1, 0.75], [Vector3(4.0, 0, -2.4), F, L1, 0.75], [Vector3(-4.0, 0, -2.4), F, L1, 0.75],
			[Vector3(ux1, 0, uz1), L2, U1, 0.1], [Vector3(ux0, 0, uz1), L2, U1, 0.1], [Vector3(ux1, 0, uz0), L2, U1, 0.1], [Vector3(ux0, 0, uz0), L2, U1, 0.1]]:
		var c: Vector3 = e[0]
		var wx := Vector3.RIGHT if c.x > 0.0 else Vector3.LEFT
		var wz := Vector3.BACK if c.z > 0.0 else Vector3.FORWARD
		Wear.arris(k, "b_crender", c, wx, wz, 0.02, e[1], e[2], ren, e[3])
	# (and the upper box's underside, where it hangs out over the front and past the right end)
	for e: Array in [[12, 2, ux0, ux1, 2.3, uz1], [1, 8, 3.9, ux1, uz0, 2.3]]:
		Wear.sheet(k, "b_crender", e[0], e[1], func(i: int, j: int) -> Vector3: return Vector3(lerpf(e[2], e[3], float(i) / e[0]), L2, lerpf(e[4], e[5], float(j) / e[1])),
				func(_p: Vector3) -> Vector3: return Vector3.DOWN, ren, func(_p: Vector3, _i: int, _j: int) -> Array: return [Vector2(0.1, 0.0), Vector2(9.0, 9.0)])
	# screens of slats between the windows (inside the plinth's and the copings' reach)
	var slat: Color = (TIMBER[look] as Color).lerp(Color(0.86, 0.68, 0.46), 0.35)
	B12.slats(k, faces[0][1], faces[0][0], 0.6, 1.62, F + 0.22, L1 - 0.12, slat)
	B12.slats(k, faces[1][1], faces[1][0], -0.92, 0.92, F + 0.22, L1 - 0.12, slat)
	B12.slats(k, faces[5][1], faces[5][0], -0.5, 0.84, L2 + 0.16, U1 - 0.12, slat)
	# the dome on a marble drum, a gilded lantern, the vane
	var dc := Vector3(uc.x, U2, uc.z)
	_lathe(k, "b_cmarble", [[1.98, -0.02, MARBLE], [1.98, 0.3, null, true], [1.75, 0.3]], 40, true, dc)
	var dprof := [[1.82, 0.28, DOME_COL[look]]]
	for i in range(1, 10):
		var ang := deg_to_rad(i * 10.0)
		dprof.append([1.82 * cos(ang), 0.28 + 1.42 * sin(ang)])
	var db := "paint" if look == 1 or look == 2 else "gilt"   # (sky blue, lavender)
	_lathe(k, db, dprof, 40, true, dc)
	# (ribs down it)
	for j in 8:
		var a := TAU * j / 8.0
		var path := []
		for i in range(1, 9):
			var ang := deg_to_rad(i * 10.0)
			path.append(dc + Vector3(cos(a) * (1.82 * cos(ang) + 0.015), 0.28 + 1.42 * sin(ang) + 0.015, sin(a) * (1.82 * cos(ang) + 0.015)))
		k.tube(g, path, 0.035, ring, 6)
	_lathe(k, "gilt", [[0.26, 1.6, ring], [0.26, 1.9, null, true], [0.34, 1.92, null, true], [0.34, 1.98], [0.0, 2.04]], 16, true, dc)
	# little wings at the copings' corners (none under the upper box's overhang)
	for e: Array in [[Vector3(ux0 - 0.14, U1 + 0.1, uz1 + 0.14), Vector3(-1, 0, 1)], [Vector3(ux1 + 0.14, U1 + 0.1, uz1 + 0.14), Vector3(1, 0, 1)],
			[Vector3(ux0 - 0.14, U1 + 0.1, uz0 - 0.14), Vector3(-1, 0, -1)], [Vector3(ux1 + 0.14, U1 + 0.1, uz0 - 0.14), Vector3(1, 0, -1)],
			[Vector3(-4.16, L1 + 0.1, 2.56), Vector3(-1, 0, 1)], [Vector3(-4.16, L1 + 0.1, -2.56), Vector3(-1, 0, -1)],
			[Vector3(4.16, L1 + 0.1, -2.56), Vector3(1, 0, -1)]]:
		Wear.wing(k, e[0], e[1], 1.05, ring)
	_vane(k, dc + Vector3.UP * 2.02, 1.0)


const DOME_COL := [GOLD, SKY, Color("#9f93de"), ROSE_GOLD]


# ---------------------------------------------------------------- the tower

const TOWER_WINS := [[0.0, 1.75, 0.45], [180.0, 1.75, 0.45], [0.0, 4.7, 0.4], [180.0, 4.7, 0.4], [90.0, 4.7, 0.4], [270.0, 4.7, 0.4], [90.0, 2.3, 0.4], [270.0, 2.3, 0.4]]   # [degrees round from the front, height over the floor, radius]


static func _tower(k, look: int, F: float, rng: RandomNumberGenerator) -> void:
	var wall: Color = WALLS[look]
	var G := F + 6.6    # the gallery's floor
	var U := G + 2.4    # the eaves
	var N := 36
	var y0 := F + 0.3
	var rs := func(y: float) -> float: return lerpf(1.6, 1.5, (y - y0) / (G - 0.55 - y0))
	# the marble plinth sunk in the cloud, its top weathered
	_lathe(k, "b_cmarble", [[2.0, F - 0.5, Color(MARBLE, 0.7)], [2.0, F + 0.18], [1.93, F + 0.26, null, true], [1.93, F + 0.32, null, true], [1.55, F + 0.42, null, true]], N, true)
	# the shaft, plastered, tapering a little; a marble string course
	_lathe(k, "", [[1.6, y0, wall], [1.5, G - 0.55]], N, true)
	Wear.drum(k, "b_cshaft", rs, N, y0, G - 0.55, TOWER_WINS.map(func(w: Array) -> Array: return [w[0], F + float(w[1]), w[2]]), wall, 0.36, [F + 3.05, G - 1.1], 1.0,
			func(t: float, y: float) -> float: return clampf(0.62 * exp(-(y - y0) / 0.7) + (0.42 * exp(-(F + 3.05 - y) / 0.5) if y < F + 3.05 else 0.0) + 0.16 + 0.12 * sin(t * TAU * 2.0 + 1.0) * sin(y * 1.7), 0.0, 1.0))
	B12.tower_dress(k, F, G, rs, MARBLE)
	var yc := F + 3.15
	var rc: float = rs.call(yc)
	_lathe(k, "b_cmarble", [[rc - 0.03, yc - 0.1, MARBLE], [rc + 0.07, yc - 0.08], [rc + 0.1, yc], [rc + 0.07, yc + 0.08], [rc - 0.03, yc + 0.1]], N, false)
	# the gallery: corbelled out, a marble floor you can stand on, a gilded railing round it
	var gf := G + 0.04
	_lathe(k, "b_cmarble", [[1.47, G - 0.6, MARBLE], [1.7, G - 0.4], [2.0, G - 0.12], [2.22, G - 0.08, null, true], [2.22, gf, null, true], [1.3, gf]], N, true)
	_lathe(k, "", [[1.42, G - 0.02, wall], [1.4, U]], N, true)
	Wear.drum(k, "b_cshaft", func(y: float) -> float: return lerpf(1.42, 1.4, (y - G + 0.02) / (U - G + 0.02)), N, G - 0.02, U, [45.0, 135.0, 225.0, 315.0].map(func(d: float) -> Array: return [d, gf + 1.35, 0.36]), wall, 0.4, [], 0.8,
			func(_t: float, y: float) -> float: return 0.2 + 0.35 * exp(-(y - G) / 0.35))
	var g: SurfaceTool = k.st("gilt")
	var rr := 2.1
	var np := 18
	for i in np:
		var a := TAU * (i + 0.5) / np
		k.bar(g, Vector3(cos(a) * rr, gf - 0.02, sin(a) * rr), Vector3(cos(a) * rr, gf + 0.92, sin(a) * rr), 0.035, GOLD, 6)
	k.torus(g, Vector3(0.0, gf + 0.95, 0.0), Vector3.UP, rr, 0.045, GOLD, 56, 6)
	for i in 16:
		var a0 := TAU * i / 16.0
		var a1 := TAU * (i + 1) / 16.0
		var p0 := Vector3(cos(a0), 0.0, sin(a0)) * rr
		var p1 := Vector3(cos(a1), 0.0, sin(a1)) * rr
		var d := p1 - p0
		k.box_shape((p0 + p1) * 0.5 + Vector3.UP * (gf + 0.5), Vector3(d.length(), 1.0, 0.1), Basis(Vector3.UP, -atan2(d.z, d.x)))
	# a gilded band under the eaves
	k.torus(g, Vector3(0.0, U - 0.18, 0.0), Vector3.UP, 1.43, 0.045, GOLD, 48, 6)
	# the roof: a soffit, then a pointed tiled cone (or, Gilded and Dawn, a gilded onion dome)
	var tile: Color = TILES[look]
	_lathe(k, "paint", [[1.3, U - 0.04, tile.darkened(0.3)], [2.05, U - 0.04]], N, false)
	var tip := U + 3.85
	if look == 1 or look == 3:
		var gc := GOLD if look == 1 else ROSE_GOLD
		var dome := [[2.05, U - 0.04, gc], [2.1, U + 0.06], [1.95, U + 0.3], [2.13, U + 0.85], [2.08, U + 1.35], [1.75, U + 1.9], [1.15, U + 2.45],
				[0.6, U + 2.9], [0.28, U + 3.3], [0.13, U + 3.7], [0.0, tip]]
		_lathe(k, "gilt", dome, N, true)
		B12.onion(k, dome, gc)
	else:
		var cone := [[2.05, U - 0.04, tile], [2.08, U + 0.08], [1.72, U + 0.42, null, true], [1.28, U + 1.1], [0.84, U + 1.95], [0.44, U + 2.85],
				[0.14, U + 3.55], [0.0, tip]]
		_lathe(k, "", cone, N, true)
		# (drawn: tiles whose feet reach that surface over a dark deck, a gilded rim under them and a gilded cap on the point)
		k.lathe(k.st("paint"), [[2.02, U + 0.05, tile.darkened(0.45)], [1.67, U + 0.38], [1.23, U + 1.06], [0.79, U + 1.92], [0.39, U + 2.83], [0.1, U + 3.5]], N)
		k.lathe(k.st("gilt"), [[1.98, U - 0.06, GOLD], [2.05, U - 0.06, null, true], [2.075, U - 0.01], [2.06, U + 0.045], [1.98, U + 0.06]], N)
		B12.tile_cone(k, cone.slice(1), 0.62, tile)
		k.lathe(k.st("gilt"), [[0.1, U + 3.23, GOLD], [0.27, U + 3.2, null, true], [0.3, U + 3.23, null, true], [0.29, U + 3.29], [0.225, U + 3.34, null, true], [0.165, U + 3.55], [0.05, U + 3.8], [0.0, tip + 0.03]], 20)
	# little wings round the eaves
	for i in 4:
		var a := TAU * (i + 0.5) / 4.0
		Wear.wing(k, Vector3(cos(a) * 2.16, U - 0.02, sin(a) * 2.16), Vector3(cos(a), 0.0, sin(a)), 1.25, GOLD)
	_vane(k, Vector3(0.0, tip - 0.03, 0.0), 1.0)
	# round windows in collars (the wall curves away behind a flat pane)
	for w: Array in TOWER_WINS:
		var a := deg_to_rad(float(w[0]))
		var out := Vector3(sin(a), 0.0, cos(a))
		var y := F + float(w[1])
		_window(k, out * float(rs.call(y)) + Vector3.UP * y, out, w[2], rng, true, 0.16)
	for a_deg: float in [0.0, 90.0, 180.0, 270.0]:
		var a := deg_to_rad(a_deg + 45.0)
		var out := Vector3(sin(a), 0.0, cos(a))
		_window(k, out * 1.41 + Vector3.UP * (gf + 1.35), out, 0.36, rng, true, 0.14)


# ---------------------------------------------------------------- shaders
# Colours come in as seen; each shader turns them linear once (pow 2.2). Whole-number hashes (no sin hash).

const _NOISE := """
uint ih(uint x) {
	x ^= x >> 16u;
	x *= 0x7feb352du;
	x ^= x >> 15u;
	x *= 0x846ca68bu;
	x ^= x >> 16u;
	return x;
}
float h2(vec2 p) {
	uvec2 q = uvec2(ivec2(floor(p)) + ivec2(32768));
	return float(ih(q.x * 1597334677u ^ ih(q.y))) / 4294967295.0;
}
float h3(vec3 p) {
	uvec3 q = uvec3(ivec3(floor(p)) + ivec3(32768));
	return float(ih(q.x * 1597334677u ^ ih(q.y * 3812015801u ^ ih(q.z)))) / 4294967295.0;
}
float n3(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = mix(mix(h3(i), h3(i + vec3(1.0, 0.0, 0.0)), f.x), mix(h3(i + vec3(0.0, 1.0, 0.0)), h3(i + vec3(1.0, 1.0, 0.0)), f.x), f.y);
	float b = mix(mix(h3(i + vec3(0.0, 0.0, 1.0)), h3(i + vec3(1.0, 0.0, 1.0)), f.x), mix(h3(i + vec3(0.0, 1.0, 1.0)), h3(i + vec3(1.0, 1.0, 1.0)), f.x), f.y);
	return mix(a, b, f.z);
}
"""

const SOLID_SHADER := """
shader_type spatial;
render_mode diffuse_burley;
uniform int mode = 0;
uniform float night = 0.0;
varying vec3 lp;
""" + _NOISE + """
void vertex() {
	lp = VERTEX;
}
void fragment() {
	vec3 base = pow(clamp(COLOR.rgb, vec3(0.0), vec3(1.0)), vec3(2.2));
	float rough = 0.9;
	float metal = 0.0;
	float spec = 0.5;
	vec3 emit = vec3(0.0);
	float n = n3(lp * 1.3) * 0.6 + n3(lp * 3.1 + 7.0) * 0.4;
	if (mode == 0) {            // lime plaster: soft mottling
		base *= 0.94 + 0.08 * n;
		rough = 0.93;
	} else if (mode == 1) {     // timber: the grain along UV.x, fading out before it's fine enough to shimmer
		float det = 1.0 - smoothstep(0.02, 0.08, length(fwidth(UV)));
		float g = n3(vec3(UV.x * 0.8, UV.y * 18.0, 0.5));
		float ring = abs(fract(UV.y * 9.0 + n3(vec3(UV.x * 0.5, UV.y * 2.0, 3.0)) * 2.0) - 0.5) * 2.0;
		base *= mix(1.0, 0.84 + 0.2 * g + 0.08 * ring, det);
		base *= 0.93 + 0.1 * n;
		rough = 0.72;
	} else if (mode == 2 || mode == 6) {   // fish-scale tiles in rows down the slope (6: round a cone)
		vec2 uv = mode == 6 ? vec2(atan(lp.z, lp.x) * length(lp.xz), 12.0 - UV.y) : UV;
		float det = 1.0 - smoothstep(0.02, 0.07, length(fwidth(uv)));
		float row = floor(uv.y / 0.17);
		float fy = fract(uv.y / 0.17);
		float x = uv.x / 0.24 + 0.5 * mod(row, 2.0);
		float xp = uv.x / 0.24 + 0.5 * mod(row + 1.0, 2.0);
		float fxp = fract(xp);
		// the row above hangs its rounded feet down over this one
		float s = 0.6 * sqrt(max(1.0 - pow(2.0 * fxp - 1.0, 2.0), 0.0));
		bool over = fy < s;
		float id = over ? h2(vec2(floor(xp), row - 1.0)) : h2(vec2(floor(x), row));
		float t = 0.86 + 0.24 * id;
		if (over) {
			t *= 1.0 - 0.22 * smoothstep(s - 0.12, s, fy);
		} else {
			t *= 1.0 - 0.32 * (1.0 - smoothstep(s, s + 0.22, fy));
		}
		base *= mix(0.95, t, det);
		base *= 0.95 + 0.07 * n;
		rough = 0.42;
		spec = 0.55;
	} else if (mode == 3) {     // gilt: polished gold whose reflection is faked from the way it faces (house_kit's GILT)
		vec3 r = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, NORMAL), 0.0)).xyz;
		float sky = smoothstep(-0.3, 0.6, r.y);
		vec3 env = mix(vec3(0.25, 0.22, 0.16), vec3(1.2, 1.15, 1.05), sky);
		emit = base * env * 0.3 * (1.0 - 0.75 * night);
		base *= 0.55;
		metal = 0.35;
		rough = 0.24;
		spec = 0.8;
	} else if (mode == 4) {     // white marble, faint grey veins (fading out with distance)
		float wv = n3(lp * 0.9 + vec3(7.0, 2.0, 5.0));
		float v = abs(fract(dot(lp, vec3(0.55, 0.4, 0.3)) * 0.8 + wv * 2.2) - 0.5);
		float det = 1.0 - smoothstep(0.01, 0.05, length(fwidth(lp)));
		float vein = (1.0 - smoothstep(0.0, 0.035, v)) * (0.4 + 0.6 * n) * det;
		base *= mix(vec3(1.0), vec3(0.74, 0.76, 0.82), vein);
		base *= 0.96 + 0.05 * n;
		rough = 0.32;
		spec = 0.6;
	} else if (mode == 5) {     // smooth modern render
		base *= 0.97 + 0.04 * n;
		rough = 0.7;
	} else {                    // paint
		rough = 0.45;
	}
	ALBEDO = base;
	ROUGHNESS = rough;
	METALLIC = metal;
	SPECULAR = spec;
	EMISSION = emit;
}
"""

# The puffs: soft and bright, cool underneath, a silver lining at the rim, which fades out (depth-prepass alpha: what's
# solid hides what's behind it, only the rim blends). The noise is broad, so the rim's edge never shimmers.
const CLOUD_SHADER := """
shader_type spatial;
render_mode diffuse_lambert_wrap, specular_disabled, depth_prepass_alpha, cull_back;
uniform float night = 0.0;
varying vec3 lp;
""" + _NOISE + """
void vertex() {
	lp = VERTEX;
}
void fragment() {
	vec3 tint = pow(clamp(COLOR.rgb, vec3(0.0), vec3(1.0)), vec3(2.2));
	vec3 wn = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	float top = 0.5 + 0.5 * wn.y;
	float n = n3(lp * 0.8 + COLOR.a * 17.0) * 0.6 + n3(lp * 1.9 + 5.0) * 0.4;
	float ndv = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	ALPHA = smoothstep(0.0, 0.34 + 0.14 * n, ndv);
	vec3 col = pow(mix(vec3(0.66, 0.72, 0.86), vec3(1.0), clamp(0.2 + 0.65 * top + 0.25 * (n - 0.5), 0.0, 1.0)), vec3(2.2)) * tint;
	float rim = pow(1.0 - ndv, 2.0);
	ALBEDO = col * 0.85;
	ROUGHNESS = 1.0;
	BACKLIGHT = col * 0.3;
	EMISSION = col * (0.06 + 0.1 * top + 0.22 * rim) * (1.0 - 0.5 * night);
}
"""

# A window's pane: dark glass catching the sky by day with a faint warm glow behind it; after dark (night past its
# own switch-on point, COLOR.a, over a fifth of the dusk) the room lights up: the lamp's colour (COLOR.rgb), brighter
# in the middle. At most 0.75 linear: under the glow threshold.
const PANE_SHADER := """
shader_type spatial;
render_mode diffuse_burley, cull_back;
uniform float night = 0.0;
void fragment() {
	vec3 lamp = pow(clamp(COLOR.rgb, vec3(0.0), vec3(1.0)), vec3(2.2));
	float on = smoothstep(COLOR.a, COLOR.a + 0.2, night);
	float d = length(UV - vec2(0.5)) * 2.0;
	vec3 r = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, NORMAL), 0.0)).xyz;
	float sky = smoothstep(-0.2, 0.7, r.y);
	vec3 refl = mix(vec3(0.05, 0.07, 0.11), vec3(0.42, 0.56, 0.76), sky) * (1.0 - 0.8 * on);
	float glow = mix(0.05, 0.75, on) * (1.0 - 0.45 * d * d);
	ALBEDO = vec3(0.02);
	ROUGHNESS = 0.08;
	SPECULAR = 0.6;
	EMISSION = refl * 0.6 + lamp * glow;
}
"""
