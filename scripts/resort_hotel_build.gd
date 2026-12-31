# The hotel itself (kind resort_hotel, see resort_hotel.gd): a rounded house of three storeys on a ring of cloud. The ground floor is an open
# lobby (floor at 0.3 m, ceiling at 3.2) with an arch in front and one at each side; a curved stair on the left (-x) climbs to a terrace at 3.6 m
# round the second storey, whose railing leaves a gap with a diving board over the front. The left turret is heaven's (dome, halo, wings),
# the right one hell's (horns, and a tail that turns with the wind).
extends RefCounted

const S = preload("res://scripts/resort_hotel_shapes.gd")
const SH = preload("res://scripts/resort_hotel_shaders.gd")
const CH = preload("res://scripts/cloud_houses.gd")
const UP := Vector3.UP

# the ground floor's plan: core corner and radii (outer wall, inner wall, slab edge, foot)
const GA := 1.7
const GB := 1.0
const RW := 3.6
const RI := 3.15
const RS := 4.0
const FLOOR := 0.3
const CEIL := 3.2
const DECK := 3.6
# the storeys above: core, radius, foot, roof
const A2 := 0.7
const R2 := 2.9
const ROOF2 := 7.1
const A3 := 0.6
const R3 := 2.0
const ROOF3 := 10.1
const TX := 2.55         # the turrets' middles
const EAVE := 11.1
# the stair winds round the front left corner: degrees from the front, 11 treads and a landing
const TH0 := 4.0
const DTH := 5.4
const TH1 := 63.4
const TH2 := 85.0
const S_IN := 3.98
const S_CLR := 5.34
const S_OUT := 5.48
const FAN_AT := Vector3(0.0, 0.0, 0.5)

const LOOKS := [
	{"wall": "#ffdab3", "trim": "#cf6f43", "stone": "#fee7cf", "sash": "#f4fbf6", "pane": "#2fb7b9", "shutter": "#1fa9a6", "wood": "#a5683a", "deck": "#c77a4d", "roof": "#d2683a", "cap": "#1fa9a6",
		"in": "#fff0d6", "ca": "#ea5a3c", "cb": "#fff5e2", "sign": "#d8452a", "face": "#fff4d8", "dome": "#35bccb", "gold": "#f5cc6b", "wing": "#fffaf0", "hell": "#c4281d", "horn": "#5a2a26", "tail": "#e0301c",
		"box": "#b5633a", "cloud": "#ffffff", "plaque": "#1fa9a6", "ink": "#fff5e2", "key": "#fff5e2", "leaf": "#4f8f3a", "vine": "#e8327c", "blooms": ["#f0457a", "#ff8a5c", "#ffd24a", "#fff3ea", "#e23b4e"],
		"tiles": ["#f8ecd2", "#1b9a9c", "#e0633a", "#f3b53a", "#1f4f70"]},
	{"wall": "#f6b0ae", "trim": "#fdf4ec", "stone": "#fdf4ec", "sash": "#ffffff", "pane": "#5cc6cf", "shutter": "#fdfaf4", "wood": "#f3e4d0", "deck": "#e9b79c", "roof": "#e98d78", "cap": "#ee7f86",
		"in": "#fff3ee", "ca": "#ef7f92", "cb": "#ffffff", "sign": "#e8546c", "face": "#ffffff", "dome": "#fff4ea", "gold": "#f2c886", "wing": "#ffffff", "hell": "#d8425a", "horn": "#7a3a44", "tail": "#e23a4e",
		"box": "#fbeee2", "cloud": "#fff6f6", "plaque": "#e8546c", "ink": "#ffffff", "key": "#c2405a", "leaf": "#6fa257", "vine": "#fff2ee", "blooms": ["#ffffff", "#ffd3dd", "#ff6f91", "#ffe08a", "#f04e78"],
		"tiles": ["#fff4ec", "#ee8f9a", "#f7bfb4", "#f2c886", "#c65a72"]},
	{"wall": "#c2512a", "trim": "#3a2b28", "stone": "#5b4a45", "sash": "#241a19", "pane": "#e2662a", "shutter": "#4a1614", "wood": "#4a342a", "deck": "#6b463a", "roof": "#40302e", "cap": "#b3261a",
		"in": "#a9583a", "ca": "#b3261a", "cb": "#2c2222", "sign": "#2a1c1b", "face": "#ff9a3c", "dome": "#5a1512", "gold": "#d79a48", "wing": "#3d3130", "hell": "#8e1a12", "horn": "#241a1a", "tail": "#e8381c",
		"box": "#33241f", "cloud": "#8a7672", "plaque": "#a3241a", "ink": "#ffd9a0", "key": "#ffb45a", "leaf": "#3a2a22", "vine": "#ff6a1f", "blooms": ["#ff7a2a", "#e0301c", "#ffb347", "#8e1a12", "#ff5a2a"],
		"tiles": ["#c9a78e", "#7c1d15", "#d2531f", "#e8993a", "#2b1d1c"]},
]


static func material(look: int) -> ShaderMaterial:
	var t := []
	for c: String in LOOKS[look]["tiles"]:
		t.append(Color(c))
	return SH.solid("hotel%d" % look, t, 1.0 if look == 2 else 0.0, FAN_AT, Vector3(TX, 0.0, 0.0), 1.0 if look == 2 else 0.0, 1.0)


static func build(look: int) -> Dictionary:
	var P := {}
	for key: String in LOOKS[look]:
		var v = LOOKS[look][key]
		P[key] = Color(v) if v is String else (v as Array).map(func(c): return Color(c))
	var k := S.K.new()
	var ink := Color.WHITE      # (tile patterns bring their own colors)
	_ground(k, P, ink)
	_stair(k, P, ink)
	_terrace(k, P)
	_lobby(k, P, ink)
	_storeys(k, P)
	_heaven(k, P)
	_hell(k, P)
	_sign(k, P)
	var cl := SurfaceTool.new()
	cl.begin(Mesh.PRIMITIVE_TRIANGLES)
	_clouds(cl, k, P)
	var mesh := ArrayMesh.new()
	k.s.generate_normals()
	k.s.index()
	k.s.commit(mesh)
	mesh.surface_set_material(0, material(look))
	cl.index()
	cl.commit(mesh)
	mesh.surface_set_material(1, CH.material("cloud"))
	return {"mesh": mesh, "shapes": k.shapes}


# A point of the stair: degrees from the front toward -x, meters from the corner's middle.
static func _sp(th: float, r: float, y: float) -> Vector3:
	return Vector3(-GA, y, GB) + S.dir(-th) * r


# The line the stair's edge follows: 0.1 over the treads' noses.
static func _edge(th: float) -> float:
	return minf((th - TH0) / DTH * 0.3 + 0.3, DECK) + 0.1


# ---------------------------------------------------------------- the ground floor's shell

static func _arch_side(k, P: Dictionary, deg: float, half: float, hw: float, rise: float) -> void:
	var xf := S.spot(GA, GB, RW, deg, 0.0)
	var path := S.K.arch(hw, FLOOR, 2.05, rise, 14)
	k.m(SH.STUCCO)
	k.arch_face(xf, path, half, FLOOR, CEIL + 0.05, 0.0, 1.0, P["wall"])
	k.arch_face(xf, path, half, FLOOR, CEIL + 0.05, RI - RW, -1.0, P["in"])
	k.reveal(xf, path, RI - RW, 0.0, P["wall"])
	k.arch_wall(xf, path, half, 0.0, CEIL + 0.1, RI - RW, 0.0)
	k.m(SH.TERRA)
	k.frame(path, [[0.0, 0.0], [0.0, 0.05], [0.035, 0.075, true], [0.19, 0.06], [0.225, 0.03, true], [0.225, -0.03, true]], xf, P["trim"])
	var back := Transform3D(xf.basis * Basis(UP, PI), xf * Vector3(0.0, 0.0, RI - RW))
	k.frame(path, [[0.0, 0.0], [0.0, 0.03], [0.03, 0.045, true], [0.14, 0.035], [0.16, -0.03, true]], back, P["trim"])
	for sg: float in [-1.0, 1.0]:
		# feet of the piers outside, painted tiles and a rail inside
		var w := half - hw
		if w > 0.3:
			k.m(SH.TERRA)
			k.cbox(k.s, xf * Vector3(sg * (hw + w * 0.5 + 0.13), FLOOR + 0.16, 0.0), Vector3(w - 0.18, 0.36, 0.08), 0.012, P["trim"], xf.basis)
			k.m(SH.MOSAIC, 0.0)
			k.bx(xf * Vector3(sg * (hw + w * 0.5 + 0.08), 0.74, RI - RW), Vector3(w - 0.155, 0.9, 0.016), Color.WHITE, xf.basis)
			k.m(SH.WOOD)
			k.bx(xf * Vector3(sg * (hw + w * 0.5 + 0.075), 1.215, RI - RW), Vector3(w - 0.15, 0.085, 0.09), P["wood"], xf.basis)


static func _ground(k, P: Dictionary, ink: Color) -> void:
	# the foot, and the floor over it out to its rounded edge (one step up from outside)
	var all := S.loop(GA, GB, 10.0)
	k.band(all, [[3.92, -0.02, P["stone"], false, SH.STONE], [3.92, 0.22], [3.96, 0.235, P["trim"], true, SH.TERRA], [3.96, 0.28], [3.94, FLOOR], [3.68, FLOOR]])
	k.m(SH.LOBBY)
	k.fill(S.pts(all.slice(0, -1), 3.68, FLOOR), 1.0, ink)
	k.hull(S.pts(all, 3.95, -0.15) + S.pts(all, 3.95, FLOOR))
	_arch_side(k, P, 0.0, GA, 1.2, 0.78)
	_arch_side(k, P, 90.0, GB, 0.8, 0.72)
	_arch_side(k, P, 270.0, GB, 0.8, 0.72)
	# the corners and the back: outside, inside, solid
	var out := [[RW + 0.035, FLOOR, P["trim"], false, SH.TERRA], [RW + 0.035, 0.62], [RW, 0.66, P["wall"], true, SH.STUCCO], [RW, CEIL + 0.05]]
	for e: Array in [[0.0, 90.0], [90.0, 270.0], [270.0, 276.0], [355.5, 360.0]]:
		k.band(S.run(GA, GB, e[0], e[1]), out)
	var low := [[RI, 1.2, ink, false, SH.MOSAIC, 0.0], [RI, FLOOR]]
	var cap := [[RI, 1.262, P["wood"], false, SH.WOOD], [RI - 0.045, 1.25], [RI - 0.05, 1.2], [RI, 1.175, null, true]]
	for e: Array in [[0.0, 90.0], [90.0, 270.0], [270.0, 360.0]]:
		var r := S.run(GA, GB, e[0], e[1], 9.0)
		k.band(r, low)
		k.band(r, cap)
	var high := [[RI, CEIL + 0.05, P["in"], false, SH.STUCCO], [RI, 1.2]]
	k.band(S.run(GA, GB, 0.0, 90.0, 9.0), high)
	k.band(S.run(GA, GB, 90.0, 270.0, 9.0), high)
	k.wall(S.run(GA, GB, 0.0, 90.0, 15.0), RI, RW, 0.0, CEIL + 0.1)
	k.wall(S.run(GA, GB, 90.0, 270.0, 15.0), RI, RW, 0.0, CEIL + 0.1)
	# front left, inside: two niches in the wall the stair leans on
	var at := 270.0
	for mid: float in [302.0, 332.0, 999.0]:
		var to := minf(mid - 9.0, 360.0)
		var r := S.run(GA, GB, at, to, 9.0)
		k.band(r, high)
		k.wall(r, RI, RW, 0.0, CEIL + 0.1)
		at = mid + 9.0
		if mid < 900.0:
			_niche(k, P, mid)
	# windows, flowers under them
	var c := _win(P)
	var i := 0
	for deg: float in [27.0, 63.0, 117.0, 153.0, 180.0, 207.0, 243.0]:
		k.window(S.spot(GA, GB, RW, deg, 1.28), 0.45, 0.95, 0.42, c, 0.0 if deg == 180.0 else RW)
		if deg != 180.0:
			k.flowers(S.spot(GA, GB, RW + 0.005, deg, 0.98), 1.0, P["box"], 11 + i, P["blooms"], P["leaf"])
		i += 1
	# beam ends under the slab
	k.m(SH.WOOD)
	for deg: float in [6.0, 18.0, 30.0, 42.0, 54.0, 66.0, 78.0, 102.0, 114.0, 126.0, 138.0, 150.0, 162.0, 174.0, 186.0, 198.0, 210.0, 222.0, 234.0, 246.0, 258.0]:
		var xf := S.spot(GA, GB, RW, deg, 3.07)
		k.bx(xf * Vector3(0.0, 0.0, 0.12), Vector3(0.11, 0.13, 0.34), P["wood"].darkened(0.1), xf.basis)
	for x: float in [-1.35, -0.45, 0.45, 1.35]:
		k.bx(Vector3(x, 3.07, -GB - RW - 0.12), Vector3(0.11, 0.13, 0.34), P["wood"].darkened(0.1))
	# the crest over the front arch: a halo with horns and little wings
	var z := GB + RW
	k.m(SH.STONE)
	k.cbox(k.s, Vector3(0.0, 2.98, z + 0.05), Vector3(0.36, 0.4, 0.18), 0.03, P["stone"])
	k.m(SH.GILT)
	k.torus(k.s, Vector3(0.0, 2.98, z + 0.17), Vector3.BACK, 0.13, 0.024, P["gold"], 18, 6)
	k.m(SH.PAINT)
	k.blob(k.s, Vector3(0.0, 2.98, z + 0.14), Vector3(0.1, 0.1, 0.05), P["ca"], 6, 12)
	k.m(SH.HORN)
	for sg: float in [-1.0, 1.0]:
		k.taper([Vector3(sg * 0.08, 3.08, z + 0.17), Vector3(sg * 0.14, 3.14, z + 0.18), Vector3(sg * 0.16, 3.21, z + 0.19), Vector3(sg * 0.13, 3.28, z + 0.2)], [0.032, 0.026, 0.016, 0.0], P["horn"], 6)
	k.m(SH.PAINT)
	for sg: float in [-1.0, 1.0]:
		for q in 4:
			var a := deg_to_rad(74.0 - q * 23.0)
			var d := Vector3(sg * cos(a), sin(a), 0.0)
			var ln: float = [0.24, 0.31, 0.32, 0.24][q]
			CH._ell(k, k.s, Vector3(sg * 0.19, 2.95, z + 0.12 + q * 0.006) + d * ln * 0.5, Basis(d, Vector3.BACK.cross(d), Vector3.BACK), Vector3(ln * 0.5, 0.045, 0.02), P["wing"], 3, 6)
	# striped awnings over the side arches
	for deg: float in [90.0, 270.0]:
		var xf := S.spot(GA, GB, RW, deg, 0.0)
		var a := []
		var b := []
		for j in 10:
			var x := lerpf(-1.17, 1.17, j / 9.0)
			a.append(xf * Vector3(x, 3.1, 0.0 if absf(x) < 1.0 else -0.004))
			b.append(xf * Vector3(x * 1.04, 2.84, 0.8))
		k.awning(a, b, P["ca"], P["cb"], 0.17)


static func _win(P: Dictionary) -> Dictionary:
	return {"pane": P["pane"], "sash": P["sash"], "trim": P["trim"], "sill": P["stone"], "shutter": P["shutter"]}


# An arched niche in the inner wall, 0.72 wide, 0.36 deep; its sill is 0.98 m over the lobby's floor.
static func _niche(k, P: Dictionary, deg: float) -> void:
	var n := S.dir(deg)
	var core := Vector3(-GA, 0.0, GB)
	var d := RI * cos(deg_to_rad(9.0))
	var half := RI * sin(deg_to_rad(9.0))
	var xf := Transform3D(Basis(UP.cross(-n), UP, -n), core + n * d)
	var path := S.K.arch(0.36, 1.2, 2.02, 0.36, 10)
	k.m(SH.STUCCO)
	k.arch_face(xf, path, half, 1.2, CEIL + 0.05, 0.0, 1.0, P["in"])
	k.reveal(xf, path, -0.36, 0.0, P["in"])
	k.m(SH.MOSAIC, 3.0)
	k.grp(k.s)
	for i in range(1, path.size() - 1):
		var a: Vector2 = path[0][0]
		var b: Vector2 = path[i][0]
		var c: Vector2 = path[i + 1][0]
		k.tri(k.s, xf * Vector3(a.x, a.y, -0.36), xf * Vector3(b.x, b.y, -0.36), xf * Vector3(c.x, c.y, -0.36), Color.WHITE, -n, a, b, c)
	k.m(SH.TERRA)
	k.frame(path, [[0.0, 0.0], [0.0, 0.025], [0.025, 0.035, true], [0.08, 0.025], [0.095, -0.03, true]], xf, P["trim"])
	k.cbox(k.s, xf * Vector3(0.0, 1.24, -0.155), Vector3(0.86, 0.08, 0.44), 0.012, P["trim"], xf.basis)
	k.box_shape(xf * Vector3(0.0, 1.24, -0.155), Vector3(0.86, 0.08, 0.44), xf.basis)
	var sec := S.run(GA, GB, deg - 9.0, deg + 9.0, 9.0)
	k.wall(sec, RI, RW, 0.0, 1.2)
	k.wall(sec, RI, RW, 2.38, CEIL + 0.1)
	for sg: float in [-1.0, 1.0]:
		k.box_shape(xf * Vector3(sg * (0.36 + half) * 0.5, 1.8, -0.24), Vector3(half - 0.36, 1.3, 0.48), xf.basis)
	k.box_shape(xf * Vector3(0.0, 1.8, -0.43), Vector3(half * 2.0, 1.3, 0.13), xf.basis)


# ---------------------------------------------------------------- the outside stair

static func _stair(k, P: Dictionary, ink: Color) -> void:
	var s: SurfaceTool = k.s
	# treads of clay on risers of painted tiles
	for i in 11:
		var a := TH0 + i * DTH
		var b := a + DTH
		var y := (i + 1) * 0.3
		var a1 := a - 0.4
		var back := S.dir(-a).cross(UP) * -1.0      # (down the stair)
		k.m(SH.TERRA)
		k.grp(s)
		k.quad(s, _sp(a1, S_IN - 0.02, y), _sp(a1, S_CLR + 0.02, y), _sp(b, S_CLR + 0.02, y), _sp(b, S_IN - 0.02, y), P["deck"], UP)
		k.grp(s)
		k.quad(s, _sp(a1, S_IN - 0.02, y), _sp(a1, S_CLR + 0.02, y), _sp(a1, S_CLR + 0.02, y - 0.04), _sp(a1, S_IN - 0.02, y - 0.04), P["trim"], back)
		k.grp(s)
		k.quad(s, _sp(a1, S_IN - 0.02, y - 0.04), _sp(a1, S_CLR + 0.02, y - 0.04), _sp(a, S_CLR + 0.02, y - 0.04), _sp(a, S_IN - 0.02, y - 0.04), P["trim"], -UP)
		k.m(SH.MOSAIC, float(i % 5))
		k.grp(s)
		var near := S_IN if i == 0 else S_IN - 0.02      # (beside the first one the wall's own end stands in the same plane)
		k.quad(s, _sp(a, near, y - 0.3), _sp(a, S_CLR + 0.02, y - 0.3), _sp(a, S_CLR + 0.02, y - 0.03), _sp(a, near, y - 0.03), ink, back,
				Vector2(0.0, 0.0), Vector2(1.35, 0.0), Vector2(1.35, 0.27), Vector2(0.0, 0.27))
		k.hull([_sp(a, RW, -0.15), _sp(b, RW, -0.15), _sp(a, S_OUT, -0.15), _sp(b, S_OUT, -0.15), _sp(a, RW, y), _sp(b, RW, y), _sp(a, S_OUT, y), _sp(b, S_OUT, y)])
		k.hull([_sp(a, S_CLR, 0.0), _sp(b, S_CLR, 0.0), _sp(a, S_OUT, 0.0), _sp(b, S_OUT, 0.0), _sp(a, S_CLR, _edge(a)), _sp(b, S_CLR, _edge(b)), _sp(a, S_OUT, _edge(a)), _sp(b, S_OUT, _edge(b))])
	# the last riser, the landing (flush with the terrace)
	k.m(SH.MOSAIC, 1.0)
	k.grp(s)
	k.quad(s, _sp(TH1, S_IN - 0.02, 3.3), _sp(TH1, S_CLR + 0.02, 3.3), _sp(TH1, S_CLR + 0.02, DECK), _sp(TH1, S_IN - 0.02, DECK), ink, -S.dir(-TH1).cross(UP),
			Vector2(0.0, 0.0), Vector2(1.35, 0.0), Vector2(1.35, 0.3), Vector2(0.0, 0.3))
	k.m(SH.TERRACE)
	k.grp(s)
	var block := []
	for i in 4:
		var a := lerpf(TH1, TH2, i / 4.0)
		var b := lerpf(TH1, TH2, (i + 1) / 4.0)
		k.quad(s, _sp(a, RS, DECK), _sp(a, S_OUT - 0.03, DECK), _sp(b, S_OUT - 0.03, DECK), _sp(b, RS, DECK), P["deck"], UP)
	for i in 5:
		var a := lerpf(TH1, TH2, i / 4.0)
		for r: float in [RW, S_OUT]:
			block.append(_sp(a, r, -0.15))
			block.append(_sp(a, r, DECK))
	k.hull(block)
	# its outer wall, the wall between it and the house, the two ends
	var ang := []
	for i in 12:
		ang.append(TH0 + i * DTH)
	for i in range(1, 5):
		ang.append(lerpf(TH1, TH2, i / 4.0))
	var n := ang.size() - 1
	k.m(SH.STUCCO)
	k.grp(s)
	for i in n:
		var a: float = ang[i]
		var b: float = ang[i + 1]
		var ya := _edge(a) if a < TH1 else DECK - 0.02
		var yb := _edge(b) if b < TH1 + 0.01 and i < 11 else DECK - 0.02
		k.quad(s, _sp(a, S_OUT, -0.02), _sp(b, S_OUT, -0.02), _sp(b, S_OUT, yb), _sp(a, S_OUT, ya), P["wall"], S.dir(-(a + b) * 0.5))
	k.grp(s)
	for i in 11:
		k.quad(s, _sp(ang[i], S_CLR, _edge(ang[i]) - 0.5), _sp(ang[i + 1], S_CLR, _edge(ang[i + 1]) - 0.5), _sp(ang[i + 1], S_CLR, _edge(ang[i + 1])), _sp(ang[i], S_CLR, _edge(ang[i])), P["wall"], -S.dir(-ang[i]))
	k.grp(s)
	for i in 11:
		k.quad(s, _sp(ang[i], S_IN, 0.0), _sp(ang[i + 1], S_IN, 0.0), _sp(ang[i + 1], S_IN, 3.36), _sp(ang[i], S_IN, 3.36), P["wall"], S.dir(-ang[i]))
		if i % 2 == 0:
			var j := mini(i + 2, 11)
			k.hull([_sp(ang[i], RW, 0.0), _sp(ang[j], RW, 0.0), _sp(ang[i], S_IN, 0.0), _sp(ang[j], S_IN, 0.0), _sp(ang[i], RW, 3.3), _sp(ang[j], RW, 3.3), _sp(ang[i], S_IN, 3.3), _sp(ang[j], S_IN, 3.3)])
	k.grp(s)
	k.quad(s, _sp(TH0, RW - 0.05, 0.0), _sp(TH0, S_IN, 0.0), _sp(TH0, S_IN, 3.36), _sp(TH0, RW - 0.05, 3.36), P["wall"], -S.dir(-TH0).cross(UP))
	k.grp(s)
	k.quad(s, _sp(TH2, RW - 0.05, -0.02), _sp(TH2, S_OUT, -0.02), _sp(TH2, S_OUT, DECK - 0.02), _sp(TH2, RW - 0.05, DECK - 0.02), P["wall"], S.dir(-TH2).cross(UP))
	# clay along the edge you hold on to, round the landing and along the foot
	var slope := []
	var ups := []
	for i in 12:
		slope.append(_sp(ang[i], (S_CLR + S_OUT) * 0.5, _edge(ang[i])))
		ups.append(UP)
	k.m(SH.TERRA)
	k.sweep(s, [Vector2(-0.1, -0.03), Vector2(0.1, -0.03), Vector2(0.1, 0.015), Vector2(0.08, 0.03), Vector2(-0.08, 0.03), Vector2(-0.1, 0.015)], slope, ups, P["trim"])
	var plan := []
	for i in n + 1:
		plan.append([Vector3(-GA, 0.0, GB), S.dir(-float(ang[i]))])
	plan.reverse()
	k.band(plan, [[S_OUT + 0.035, -0.02, P["trim"], false, SH.TERRA], [S_OUT + 0.035, 0.3], [S_OUT - 0.01, 0.345]])
	var high := plan.slice(0, 5)
	k.band(high, [[S_OUT - 0.02, 3.34, P["trim"], false, SH.TERRA], [S_OUT + 0.04, 3.4, null, true], [S_OUT + 0.04, 3.57], [S_OUT + 0.01, DECK, null, true], [S_OUT - 0.04, DECK + 0.004]])
	k.bx(_sp(TH2, 4.72, 3.49) + S.dir(-TH2).cross(UP) * 0.01, Vector3(0.05, 0.19, 1.56), P["trim"], Basis(S.dir(-TH2).cross(UP), UP, S.dir(-TH2) * -1.0).orthonormalized())
	# a sun of painted tiles on the wall under the landing
	var sun := Transform3D(Basis(UP.cross(S.dir(-75.0)), UP, S.dir(-75.0)), _sp(75.0, S_OUT, 1.95))
	var ringp := []
	for i in 25:
		var a := TAU * i / 24.0
		ringp.append([Vector2(cos(a), sin(a)) * 0.56, Vector2(cos(a), sin(a))])
	k.m(SH.TERRA)
	k.frame(ringp, [[0.0, 0.02], [0.0, 0.06], [0.03, 0.08, true], [0.1, 0.06], [0.12, -0.06, true]], sun, P["trim"])
	k.m(SH.PAINT)
	var gold: Color = P["blooms"][2]
	var disc := func(r: float, z: float, col: Color, pts: int, wob: float) -> void:
		k.grp(s)
		for i in pts:
			var a0 := TAU * i / pts
			var a1 := TAU * (i + 1) / pts
			var r0 := r * (1.0 if i % 2 == 0 else 1.0 - wob)
			var r1 := r * (1.0 if i % 2 == 1 else 1.0 - wob)
			k.tri(s, sun * Vector3(0, 0, z), sun * Vector3(cos(a0) * r0, sin(a0) * r0, z), sun * Vector3(cos(a1) * r1, sin(a1) * r1, z), col, sun.basis.z)
	disc.call(0.57, 0.012, P["shutter"], 24, 0.0)
	disc.call(0.5, 0.02, P["ca"], 32, 0.3)
	disc.call(0.42, 0.028, gold, 32, 0.24)
	disc.call(0.27, 0.036, P["cb"], 24, 0.0)
	disc.call(0.24, 0.044, gold, 24, 0.0)
	k.m(SH.HORN)
	for sg: float in [-1.0, 1.0]:      # (it smiles, and it has horns)
		k.taper([sun * Vector3(sg * 0.13, 0.17, 0.05), sun * Vector3(sg * 0.2, 0.26, 0.06), sun * Vector3(sg * 0.19, 0.36, 0.065)], [0.035, 0.026, 0.0], P["horn"], 6)
		k.blob(s, sun * Vector3(sg * 0.085, 0.05, 0.045), Vector3(0.022, 0.032, 0.022), P["horn"], 4, 6)
	k.taper([sun * Vector3(-0.12, -0.05, 0.045), sun * Vector3(-0.06, -0.11, 0.05), sun * Vector3(0.0, -0.125, 0.052), sun * Vector3(0.06, -0.11, 0.05), sun * Vector3(0.12, -0.05, 0.045)], [0.008, 0.016, 0.018, 0.016, 0.008], P["horn"], 5)
	k.m(SH.GILT)
	k.torus(s, sun * Vector3(0.0, 0.4, 0.075), (sun.basis.y * 0.9 + sun.basis.z * 0.5), 0.12, 0.014, P["gold"], 16, 5)
	var climb := func(p: Vector2) -> Array:
		var th := 51.0 - p.x * 10.4
		return [_sp(th, S_OUT, p.y), S.dir(-th)]
	k.vine(climb, [[0.0, 0.55, 0.16], [0.16, 0.8, 0.22], [-0.12, 0.98, 0.2], [0.42, 0.86, 0.17], [0.1, 1.2, 0.27], [0.62, 1.08, 0.24], [-0.22, 1.38, 0.24], [0.36, 1.36, 0.3], [0.86, 1.3, 0.22], [0.08, 1.66, 0.29], [0.62, 1.52, 0.27],
			[-0.3, 1.8, 0.24], [0.34, 1.86, 0.27], [-0.02, 2.12, 0.27], [-0.4, 2.2, 0.21], [-0.22, 2.46, 0.22], [0.22, 2.24, 0.18]], P["leaf"], P["vine"])
	# the pier at its foot
	var foot := _sp(TH0 - 1.6, S_OUT + 0.01, 0.0)
	var fb := Basis(UP, deg_to_rad(-TH0))
	k.m(SH.STUCCO)
	k.cbox(s, foot + UP * 0.6, Vector3(0.26, 1.24, 0.26), 0.02, P["wall"], fb)
	k.box_shape(foot + UP * 0.65, Vector3(0.28, 1.36, 0.28), fb)
	k.m(SH.TERRA)
	k.cbox(s, foot + UP * 0.15, Vector3(0.32, 0.34, 0.32), 0.015, P["trim"], fb)
	k.cbox(s, foot + UP * 1.25, Vector3(0.36, 0.08, 0.36), 0.02, P["trim"], fb)
	k.m(SH.GILT)
	k.lathe(s, [[0.07, 1.28, P["gold"]], [0.05, 1.33], [0.11, 1.42], [0.115, 1.48], [0.07, 1.57], [0.0, 1.6]], 12, foot)
	k.torus(s, foot + UP * 1.66, Vector3(0.25, 1.0, 0.1), 0.115, 0.014, P["gold"], 16, 5)
	k.bar(s, foot + UP * 1.55, foot + UP * 1.66 + Vector3(-0.1, 0.025, 0.0), 0.007, P["gold"], 4)
	# the railing down it
	var way := []
	for i in 12:
		way.append(_sp(ang[11 - i] if i < 11 else TH0 - 0.5, (S_CLR + S_OUT) * 0.5, _edge(ang[11 - i]) + 0.02))
	k.rail(way, P["wood"], P["cap"], true, false)


# ---------------------------------------------------------------- the terrace

static func _terrace(k, P: Dictionary) -> void:
	var all := S.loop(GA, GB, 10.0)
	k.band(all, [[RW - 0.1, CEIL, P["wall"], false, SH.STUCCO], [RW + 0.16, CEIL], [RW + 0.22, 3.27], [RS - 0.07, 3.3, null, true], [RS - 0.07, 3.36, P["trim"], true, SH.TERRA],
			[RS, 3.4], [RS, 3.565], [RS - 0.035, DECK], [RS - 0.24, DECK]])
	k.m(SH.TERRACE)
	k.fill(S.pts(all.slice(0, -1), RS - 0.24, DECK), 1.0, P["deck"])
	k.hull(S.pts(all, RS, CEIL) + S.pts(all, RS, DECK))
	# the railing: from the gap over the front all the way round to the landing, round that, and from the stair's top back to the gap
	var z := GB + 3.84
	k.rail([Vector3(0.68, DECK, z)] + S.pts(S.run(GA, GB, 0.0, 360.0 - TH2, 9.0), 3.84, DECK), P["wood"], P["cap"])
	k.rail(S.pts(S.run(GA, GB, 360.0 - TH1, 360.0, 9.0), 3.84, DECK) + [Vector3(-0.68, DECK, z)], P["wood"], P["cap"])
	var mid := (S_CLR + S_OUT) * 0.5
	k.rail([_sp(TH2 - 0.6, 3.9, DECK), _sp(TH2 - 0.6, mid, DECK)], P["wood"], P["cap"], false, true)
	var turn := []
	for i in 5:
		turn.append(_sp(lerpf(TH2 - 0.6, TH1, i / 4.0), mid, DECK))
	k.rail(turn, P["wood"], P["cap"], false, false)
	# a diving board through the gap
	k.m(SH.PAINT)
	k.cbox(k.s, Vector3(0.0, 3.66, 5.35), Vector3(0.52, 0.05, 2.1), 0.015, P["face"])
	k.cbox(k.s, Vector3(0.0, 3.618, 4.42), Vector3(0.62, 0.05, 0.16), 0.01, P["shutter"])
	k.cbox(k.s, Vector3(0.0, 3.618, 4.92), Vector3(0.62, 0.05, 0.12), 0.01, P["shutter"])
	for i in 6:
		k.bx(Vector3(0.0, 3.684, 5.0 + i * 0.26), Vector3(0.42, 0.012, 0.13), P["ca"])
	k.box_shape(Vector3(0.0, 3.64, 5.35), Vector3(0.52, 0.09, 2.1))
	k.m(SH.CHROME)
	for sg: float in [-1.0, 1.0]:
		k.bar(k.s, Vector3(sg * 0.16, 3.45, 4.95), Vector3(sg * 0.16, 3.65, 5.85), 0.022, Color(0.86, 0.88, 0.9), 6)
	# what the management thinks of it
	for e: Array in [[1.2, ["LEAP OF", "FAITH"]], [-1.2, ["NO", "REFUNDS"]]]:
		k.m(SH.WOOD)
		k.board(k.s, Vector3(e[0], 4.09, z + 0.085), Vector3(0.94, 0.56, 0.045), P["wood"].lightened(0.06), Basis(), 0.012)
		k.m(SH.PAINT)
		k.bx(Vector3(e[0], 4.09, z + 0.1), Vector3(0.86, 0.48, 0.03), P["plaque"])
		for i in 2:
			k.words(e[1][i], Transform3D(Basis(), Vector3(e[0], 4.13 - i * 0.215, z + 0.116)), 0.15, 0.1, 0.006, P["ink"], null, 0.16, false, 14.0)
	# flower boxes on the railing
	var j := 0
	for deg: float in [22.0, 62.0, 118.0, 158.0, 202.0, 242.0]:
		k.flowers(S.spot(GA, GB, 3.84 + 0.03, deg, DECK + 0.42), 1.1, P["box"], 31 + j, P["blooms"], P["leaf"])
		j += 1


# ---------------------------------------------------------------- the lobby

static func _lobby(k, P: Dictionary, ink: Color) -> void:
	var s: SurfaceTool = k.s
	k.m(SH.STUCCO)
	k.fill(S.pts(S.loop(GA, GB, 15.0).slice(0, -1), RI + 0.1, CEIL), -1.0, P["in"])
	k.m(SH.WOOD)
	for i in 7:
		var x := (i - 3) * 1.25
		var z := GB + (RI if absf(x) <= GA else sqrt(RI * RI - pow(absf(x) - GA, 2.0)))
		k.board(s, Vector3(x, 3.125, 0.0), Vector3(0.15, 0.17, z * 2.0 + 0.1), P["wood"].darkened(0.06), Basis(), 0.014)
	# two turned pillars
	for sg: float in [-1.0, 1.0]:
		var at := Vector3(sg * 2.5, 0.0, -0.35)
		k.m(SH.TERRA)
		k.lathe(s, [[0.27, FLOOR, P["trim"]], [0.27, 0.4, null, true], [0.23, 0.44], [0.24, 0.5], [0.19, 0.55]], 16, at)
		k.m(SH.STONE)
		k.lathe(s, [[0.19, 0.55, P["stone"]], [0.2, 1.2], [0.185, 2.5]], 16, at)
		k.m(SH.GILT)
		k.torus(s, at + UP * 2.52, UP, 0.185, 0.028, P["gold"], 18, 5)
		k.m(SH.STONE)
		k.lathe(s, [[0.18, 2.54, P["stone"]], [0.2, 2.62], [0.3, 2.78], [0.31, 2.84, null, true], [0.31, 3.03]], 16, at)
		k.cyl_shape(at + UP * 1.75, 0.2, 2.9)
	# the desk: a bow of painted tiles under a stone top, open at both ends behind
	var c := Vector3(0.0, 0.0, -4.25)
	var bow := S.run(0.0, 0.0, -52.0, 52.0, 8.0, c)
	k.band(bow, [[2.21, FLOOR, P["wood"], false, SH.WOOD], [2.21, 0.42], [2.17, 0.45, ink, true, SH.MOSAIC, 1.0], [2.17, 0.6, ink, true, SH.MOSAIC, 0.0], [2.17, 1.05, ink, true, SH.MOSAIC, 1.0],
			[2.17, 1.2, P["wood"], true, SH.WOOD], [2.24, 1.22], [2.25, 1.31]])
	k.band(bow, [[2.24, 1.305, P["stone"], false, SH.STONE], [2.31, 1.31], [2.325, 1.34], [2.31, 1.37], [1.61, 1.37, null, true], [1.595, 1.34], [1.61, 1.31], [1.68, 1.305]])
	k.band(bow, [[1.68, 1.31, P["wood"], false, SH.WOOD], [1.68, FLOOR]])
	k.wall(bow, 1.64, 2.3, FLOOR, 1.37)
	for sg: float in [-1.0, 1.0]:
		var n := S.dir(sg * 52.0)
		var b := Basis(n.cross(UP) * -sg, UP, n).orthonormalized()
		if b.determinant() < 0.0:
			b.x = -b.x
		k.board(s, c + n * 1.96 + UP * 0.838, Vector3(0.06, 1.07, 0.72), P["wood"], b, 0.012)
	k.m(SH.GILT)
	var bell := c + S.dir(13.0) * 2.08
	k.lathe(s, [[0.1, 1.37, P["gold"]], [0.1, 1.385, null, true], [0.085, 1.39], [0.082, 1.41], [0.066, 1.445], [0.03, 1.465], [0.012, 1.468], [0.012, 1.485], [0.018, 1.492], [0.0, 1.5]], 16, bell)
	# (the guest book)
	k.m(SH.PAINT)
	var bk := Basis(UP, deg_to_rad(-12.0))
	k.cbox(s, c + S.dir(-14.0) * 1.98 + UP * 1.385, Vector3(0.5, 0.026, 0.34), 0.005, P["sign"], bk)
	for sg: float in [-1.0, 1.0]:
		k.cbox(s, c + S.dir(-14.0) * 1.98 + UP * 1.405 + bk.x * sg * 0.116, Vector3(0.222, 0.024, 0.31), 0.008, P["cb"], bk * Basis(Vector3.BACK, sg * -0.05))
	# keys on the wall behind
	var z := -GB - RI
	k.m(SH.WOOD)
	k.board(s, Vector3(0.0, 2.04, z + 0.03), Vector3(2.1, 0.98, 0.06), P["wood"].darkened(0.12), Basis(), 0.014)
	for i in 3:
		k.board(s, Vector3(0.0, 2.45 - i * 0.31, z + 0.075), Vector3(2.02, 0.05, 0.05), P["wood"].lightened(0.08), Basis(), 0.008)
		for j in 9:
			var x := (j - 4) * 0.22
			var y := 2.41 - i * 0.31
			var out := (i * 5 + j * 3) % 7 == 2
			k.m(SH.GILT)
			if out:
				k.m(SH.WOOD)
				continue
			k.torus(s, Vector3(x, y - 0.035, z + 0.118), Vector3(0.3, 0.0, 1.0), 0.026, 0.006, P["gold"], 7, 3)
			k.bx(Vector3(x, y - 0.098, z + 0.118), Vector3(0.011, 0.075, 0.008), P["gold"])
			k.m(SH.PAINT)
			k.bx(Vector3(x - 0.035, y - 0.105, z + 0.098), Vector3(0.042, 0.1, 0.014), P["wing"] if j < 4 else (P["hell"] if j > 4 else P["gold"]), Basis(Vector3.BACK, 0.12))
			k.m(SH.WOOD)
	k.board(s, Vector3(0.0, 2.76, z + 0.035), Vector3(2.5, 0.3, 0.07), P["wood"].lightened(0.05), Basis(), 0.014)
	k.m(SH.PAINT)
	k.words("BACK IN FIVE ETERNITIES", Transform3D(Basis(), Vector3(0.0, 2.695, z + 0.07)), 0.13, 0.1, 0.006, P["key"], null, 0.16, false, 14.0)
	# a bench of clay and tiles along each back corner, a shelf in the front right one
	for e: Array in [[98.0, 150.0], [210.0, 262.0]]:
		var r := S.run(GA, GB, e[0], e[1], 9.0)
		k.band(r, [[RI + 0.02, 0.86, P["deck"], false, SH.TERRA], [2.62, 0.86], [2.6, 0.845], [2.6, 0.8], [2.66, 0.79, ink, true, SH.MOSAIC, 1.0], [2.66, FLOOR]])
		k.wall(r, 2.6, RI + 0.05, FLOOR, 0.86)
		for d: float in e:
			var xf := S.spot(GA, GB, 0.0, d, 0.0)
			k.m(SH.TERRA)
			k.cbox(s, xf * Vector3(0.0, 0.585, 2.88), Vector3(0.07, 0.57, 0.58), 0.012, P["trim"], xf.basis)
	var shelf := S.run(GA, GB, 22.0, 68.0, 9.0)
	k.band(shelf, [[RI + 0.02, 1.3, P["wood"], false, SH.WOOD], [2.83, 1.3], [2.81, 1.285], [2.81, 1.255], [2.83, 1.24], [RI + 0.02, 1.24]])
	k.wall(shelf, 2.81, RI + 0.05, 1.24, 1.3)
	for d: float in [22.0, 45.0, 68.0]:
		var xf := S.spot(GA, GB, 0.0, d, 0.0)
		k.m(SH.WOOD)
		k.board(s, xf * Vector3(0.0, 1.27, 2.985), Vector3(0.05, 0.085, 0.37), P["wood"].darkened(0.1), xf.basis, 0.01)
		k.m(SH.GILT)
		k.taper([xf * Vector3(0.0, 0.94, 3.13), xf * Vector3(0.0, 0.98, 3.04), xf * Vector3(0.0, 1.12, 2.96), xf * Vector3(0.0, 1.235, 2.88)], [0.014, 0.016, 0.016, 0.012], P["gold"], 5)
	# the fan
	var f := FAN_AT
	k.m(SH.GILT)
	k.bar(s, f + UP * 2.8, f + UP * 3.06, 0.018, P["gold"], 6)
	k.lathe(s, [[0.0, 2.975, P["gold"]], [0.09, 2.98], [0.1, 3.0], [0.08, 3.045]], 12, f)
	k.m(SH.GILT, SH.FAN)
	k.lathe(s, [[0.0, 2.68, P["gold"]], [0.09, 2.69], [0.13, 2.73], [0.13, 2.77], [0.07, 2.82], [0.0, 2.83]], 14, f)
	for i in 5:
		var b := Basis(UP, TAU * i / 5.0)
		k.m(SH.GILT, SH.FAN)
		k.bx(f + b * Vector3(0.19, 0.0, 0.0) + UP * 2.75, Vector3(0.16, 0.016, 0.05), P["gold"], b)
		k.m(SH.WOOD, SH.FAN)
		k.board(s, f + b * Vector3(0.72, 0.0, 0.0) + UP * 2.75, Vector3(0.95, 0.022, 0.19), P["wood"].lightened(0.1), b * Basis(Vector3.RIGHT, 0.2), 0.008)
	k.m(SH.GLOBE)
	k.lathe(s, [[0.0, 2.47, Color(1.0, 0.9, 0.7)], [0.07, 2.49], [0.105, 2.55], [0.1, 2.62], [0.06, 2.68]], 12, f)


# ---------------------------------------------------------------- the storeys above

static func _storey(k, P: Dictionary, a: float, r: float, y0: float, y1: float, step: float, tile: float) -> void:
	var all := S.loop(a, 0.0, step)
	k.band(all, [[r + 0.05, y0 - 0.05, P["trim"], false, SH.TERRA], [r + 0.05, y0 + 0.3], [r, y0 + 0.36, P["wall"], true, SH.STUCCO], [r, y1 - 0.68, P["stone"], true, SH.STONE], [r + 0.055, y1 - 0.65],
			[r + 0.07, y1 - 0.6], [r + 0.055, y1 - 0.55], [r, y1 - 0.52, P["wall"], true, SH.STUCCO], [r, y1 - 0.36, P["wood"], true, SH.WOOD], [r + 0.46, y1 - 0.37], [r + 0.46, y1 - 0.305]])
	k.tiles(a, 0.0, r - 0.04, y1, r + 0.46, y1 - 0.3, tile, P["roof"])
	k.m(SH.TERRACE)
	k.fill(S.pts(all.slice(0, -1), r - 0.04, y1), 1.0, P["deck"])
	k.hull(S.pts(all, r + 0.02, y0 - 0.1) + S.pts(all, r + 0.02, y1))
	k.hull(S.pts(all, r + 0.46, y1 - 0.37) + S.pts(all, r + 0.46, y1 - 0.26) + S.pts(all, r, y1))


static func _storeys(k, P: Dictionary) -> void:
	_storey(k, P, A2, R2, DECK, ROOF2, 11.25, 0.235)
	_storey(k, P, A3, R3, ROOF2, ROOF3, 15.0, 0.235)
	var c := _win(P)
	for i in 8:
		var deg := i * 45.0
		var hw := 0.52 if i % 4 == 0 else 0.44
		var xf := S.spot(A2, 0.0, R2, deg, 4.42)
		k.window(xf, hw, 1.05, 0.46, c, 0.0 if i in [0, 4] else R2)
		k.box_shape(xf * Vector3(0.0, -0.045, 0.06), Vector3(hw * 2.0 + 0.42, 0.09, 0.26), xf.basis)
	k.window(S.spot(A3, 0.0, R3, 0.0, 7.72), 0.48, 1.05, 0.44, c)
	k.window(S.spot(A3, 0.0, R3, 180.0, 7.9), 0.45, 0.95, 0.42, c)
	# the terrace's awning, on struts
	var top := []
	var low := []
	for i in 21:
		var e: Array
		if i <= 8:
			e = [Vector3(-A2, 0, 0), S.dir(lerpf(-44.0, 0.0, i / 8.0))]
		elif i < 12:
			e = [Vector3(lerpf(-A2, A2, (i - 8) / 4.0), 0, 0), S.dir(0.0)]
		else:
			e = [Vector3(A2, 0, 0), S.dir(lerpf(0.0, 44.0, (i - 12) / 8.0))]
		top.append(e[0] + e[1] * (R2 + 0.0) + UP * 6.36)
		low.append(e[0] + e[1] * 4.3 + UP * 6.02)
	k.awning(top, low, P["ca"], P["cb"], 0.2)
	k.m(SH.PAINT)
	for deg: float in [-43.0, -20.0, 20.0, 43.0]:
		var o := Vector3(signf(deg) * A2, 0.0, 0.0)
		k.bar(k.s, o + S.dir(deg) * (R2 - 0.02) + UP * 5.5, o + S.dir(deg) * 4.2 + UP * 6.0, 0.02, P["cb"], 5, false)
	# a wooden balcony before the top storey, open to the roof at both sides
	k.m(SH.WOOD)
	for i in 8:
		k.bx(Vector3(0.0, 7.275, 2.07 + i * 0.235), Vector3(2.7, 0.05, 0.225), P["wood"].lightened(0.04 * (i % 3)))
	for x: float in [-1.28, 0.0, 1.28]:
		k.board(k.s, Vector3(x, 7.17, 2.84), Vector3(0.1, 0.16, 1.7), P["wood"].darkened(0.1), Basis(), 0.012)
	for x: float in [-1.2, 1.2]:
		var a := Vector3(x, 6.6, sqrt(R2 * R2 - 0.25))
		var b := Vector3(x, 7.12, 3.62)
		var d := (b - a).normalized()
		k.board(k.s, (a + b) * 0.5, Vector3(0.09, a.distance_to(b), 0.09), P["wood"].darkened(0.06), Basis(Vector3.RIGHT, d, Vector3.RIGHT.cross(d)), 0.012)
	k.box_shape(Vector3(0.0, 7.2, 2.89), Vector3(2.7, 0.2, 1.88))
	k.rail([Vector3(-1.29, 7.3, 2.85), Vector3(-1.29, 7.3, 3.74)], P["wood"], P["cap"], true, true)
	k.rail([Vector3(-1.29, 7.3, 3.74), Vector3(1.29, 7.3, 3.74)], P["wood"], P["cap"], false, false)
	k.rail([Vector3(1.29, 7.3, 3.74), Vector3(1.29, 7.3, 2.85)], P["wood"], P["cap"], true, true)
	# the turrets
	for sg: float in [-1.0, 1.0]:
		var mid := Vector3(sg * TX, 0.0, 0.0)
		var ring := S.loop(0.0, 0.0, 15.0, mid)
		k.band(ring, [[1.05, ROOF2 - 0.05, P["trim"], false, SH.TERRA], [1.05, 7.4], [1.0, 7.46, P["wall"], true, SH.STUCCO], [1.0, 10.45, P["stone"], true, SH.STONE], [1.05, 10.48], [1.06, 10.54], [1.0, 10.6, P["wall"], true, SH.STUCCO],
				[1.0, 10.72, P["stone"], true, SH.STONE], [1.09, 10.8], [1.11, 10.9, null, true], [1.2, 10.95], [1.22, 11.02], [1.2, EAVE]])
		k.cyl_shape(mid + UP * (ROOF2 + EAVE) * 0.5, 1.02, EAVE - ROOF2)
		for d: float in [22.0, 90.0, 158.0]:
			k.window(S.spot(0.0, 0.0, 1.0, sg * d, 8.45).translated(mid), 0.3, 0.8, 0.3, c, 1.0, 0, 8)
		# a round eye high up
		var eye := S.spot(0.0, 0.0, 1.0, sg * 22.0, 10.05).translated(mid)
		k.m(SH.GILT)
		k.torus(k.s, eye * Vector3(0, 0, 0.005), eye.basis.z, 0.17, 0.035, P["gold"], 16, 5)
		k.m(SH.PANE)
		k.grp(k.s)
		for i in 14:
			var a0 := TAU * i / 14.0
			var a1 := TAU * (i + 1) / 14.0
			k.tri(k.s, eye * Vector3(0, 0, 0.012), eye * Vector3(cos(a0) * 0.17, sin(a0) * 0.17, 0.012), eye * Vector3(cos(a1) * 0.17, sin(a1) * 0.17, 0.012), P["pane"], eye.basis.z,
					Vector2(0.5, 0.5), Vector2(0.5 + cos(a0) * 0.25, 0.5 + sin(a0) * 0.5), Vector2(0.5 + cos(a1) * 0.25, 0.5 + sin(a1) * 0.5))
		# a little balcony, too shallow to stand in
		var bal := S.spot(0.0, 0.0, 1.0, sg * 22.0, 8.1).translated(mid)
		k.m(SH.WOOD)
		k.board(k.s, bal * Vector3(0.0, -0.04, 0.12), Vector3(1.24, 0.09, 0.56), P["wood"], bal.basis, 0.014)
		for x: float in [-0.45, 0.45]:
			k.board(k.s, bal * Vector3(x, -0.17, 0.0), Vector3(0.08, 0.18, 0.5), P["wood"].darkened(0.1), bal.basis, 0.012)
		k.rail([bal * Vector3(-0.56, 0.0, -0.12), bal * Vector3(-0.56, 0.0, 0.34)], P["wood"], P["cap"], false, true)
		k.rail([bal * Vector3(-0.56, 0.0, 0.34), bal * Vector3(0.56, 0.0, 0.34)], P["wood"], P["cap"], false, false)
		k.rail([bal * Vector3(0.56, 0.0, 0.34), bal * Vector3(0.56, 0.0, -0.12)], P["wood"], P["cap"], true, false)
		k.box_shape(bal * Vector3(0.0, 0.42, 0.1), Vector3(1.24, 1.06, 0.58), bal.basis)


# The left turret: a little dome under a halo, and wings.
static func _heaven(k, P: Dictionary) -> void:
	var at := Vector3(-TX, 0.0, 0.0)
	var s: SurfaceTool = k.s
	k.m(SH.GILT)
	k.lathe(s, [[1.2, EAVE, P["gold"]], [1.23, EAVE + 0.05], [1.2, EAVE + 0.1], [1.04, EAVE + 0.13]], 28, at)
	k.m(SH.PAINT)
	var prof := [[1.04, EAVE + 0.12, P["dome"]]]
	var hullp := []
	for i in range(1, 9):
		var a := deg_to_rad(i * 11.25)
		prof.append([1.05 * cos(a), EAVE + 0.14 + 1.0 * sin(a)])
	prof[-1][0] = 0.0
	k.lathe(s, prof, 28, at)
	k.m(SH.GILT)
	for j in 8:
		var a := TAU * (j + 0.5) / 8.0
		var line := []
		for i in 7:
			var e := deg_to_rad(4.0 + i * 13.0)
			line.append(at + Vector3(cos(a) * (1.05 * cos(e) + 0.008), EAVE + 0.15 + 1.0 * sin(e), sin(a) * (1.05 * cos(e) + 0.008)))
		k.tube(s, line, 0.026, P["gold"], 4)
	k.lathe(s, [[0.17, 12.2, P["gold"]], [0.16, 12.28], [0.07, 12.32], [0.05, 12.42], [0.1, 12.5], [0.1, 12.55], [0.03, 12.63], [0.022, 13.0], [0.0, 13.03]], 12, at)
	var tilt := Vector3(0.18, 1.0, 0.14).normalized()
	var hc := at + UP * 12.92
	k.torus(s, hc, tilt, 0.8, 0.078, P["gold"], 36, 7)
	for j in 3:
		var u := tilt.cross(Vector3.RIGHT.rotated(UP, TAU * j / 3.0 + 0.4)).normalized()
		k.bar(s, hc, hc + u * 0.76, 0.011, P["gold"], 4)
	k.m(SH.PAINT)
	for deg: float in [-62.0, -128.0]:
		CH._wing(k, at + S.dir(deg) * 0.98 + UP * (EAVE + 0.2), S.dir(deg), 2.0, P["wing"])
	for i in 13:
		var a := TAU * i / 12.0
		for e: Array in [[1.2, EAVE], [1.05, EAVE + 0.3], [0.75, EAVE + 0.82], [0.2, EAVE + 1.14]]:
			hullp.append(at + Vector3(cos(a) * e[0], e[1], sin(a) * e[0]))
	k.hull(hullp)


# The right turret: a red cap with horns; on its pole a tail turns with the wind.
static func _hell(k, P: Dictionary) -> void:
	var at := Vector3(TX, 0.0, 0.0)
	var s: SurfaceTool = k.s
	k.m(SH.PAINT)
	k.lathe(s, [[1.2, EAVE, P["horn"]], [1.25, EAVE + 0.04], [1.2, EAVE + 0.1, P["hell"], true], [1.08, EAVE + 0.2], [0.98, 11.6], [0.8, 12.0], [0.56, 12.32], [0.3, 12.52], [0.12, 12.62], [0.09, 12.8]], 28, at)
	k.m(SH.HORN)
	k.lathe(s, [[0.13, 12.66, P["horn"]], [0.16, 12.72], [0.12, 12.8], [0.03, 12.86], [0.024, 14.2], [0.06, 14.24], [0.05, 14.3], [0.0, 14.36]], 10, at)
	for j in 8:
		var a := TAU * (j + 0.5) / 8.0
		var line := []
		for e: Array in [[1.2, 11.22], [1.075, 11.32], [0.985, 11.62], [0.805, 12.02], [0.565, 12.335], [0.3, 12.54]]:
			line.append(at + Vector3(cos(a) * e[0], e[1], sin(a) * e[0]))
		k.tube(s, line, 0.024, P["horn"], 4)
	for sg: float in [-1.0, 1.0]:
		k.taper([at + Vector3(sg * 0.6, 11.9, 0.22), at + Vector3(sg * 0.86, 12.04, 0.25), at + Vector3(sg * 1.08, 12.27, 0.27), at + Vector3(sg * 1.18, 12.57, 0.28), at + Vector3(sg * 1.13, 12.88, 0.28), at + Vector3(sg * 0.98, 13.14, 0.27)],
				[0.21, 0.185, 0.15, 0.11, 0.062, 0.0], P["horn"], 10)
	k.m(SH.PAINT, SH.VANE)
	var y := 13.62
	k.lathe(s, [[0.03, y - 0.1, P["horn"]], [0.055, y - 0.06], [0.055, y + 0.06], [0.03, y + 0.1]], 8, at)
	var line := []
	var rad := []
	for i in 15:
		var t := i / 14.0
		line.append(at + Vector3(lerpf(-0.55, 1.12, t), y + 0.17 * sin(t * 7.2 + 2.9) * (0.35 + 0.65 * t), 0.0))
		rad.append(lerpf(0.02, 0.05, sin(PI * minf(t * 1.6, 1.0) * 0.5)) if t < 0.65 else lerpf(0.05, 0.028, (t - 0.65) / 0.35))
	k.taper(line, rad, P["tail"], 7)
	var d: Vector3 = (line[14] - line[13]).normalized()
	var tip := Transform3D(Basis(d, Vector3.BACK.cross(d), Vector3.BACK), line[14])
	k.plate(PackedVector2Array([Vector2(-0.03, 0.0), Vector2(-0.12, 0.17), Vector2(0.06, 0.13), Vector2(0.2, 0.06), Vector2(0.34, 0.0), Vector2(0.2, -0.06), Vector2(0.06, -0.13), Vector2(-0.12, -0.17)]), tip, -0.022, 0.022, P["tail"], P["tail"].darkened(0.15))
	var cap := []
	for i in 12:
		var a := TAU * i / 12.0
		for e: Array in [[1.2, EAVE], [1.0, 11.6], [0.56, 12.32], [0.12, 12.75]]:
			cap.append(at + Vector3(cos(a) * e[0], e[1], sin(a) * e[0]))
	k.hull(cap)


# Big letters on a timber frame, between the turrets.
static func _sign(k, P: Dictionary) -> void:
	var z := 1.38
	var s: SurfaceTool = k.s
	k.m(SH.WOOD)
	for x: float in [-1.35, -0.45, 0.45, 1.35]:
		k.board(s, Vector3(x, 11.29, z - 0.13), Vector3(0.09, 2.42, 0.09), P["wood"].darkened(0.08), Basis(), 0.012)
		var a := Vector3(x, 10.08, z - 1.3)
		var b := Vector3(x, 11.62, z - 0.16)
		var d := (b - a).normalized()
		k.board(s, (a + b) * 0.5, Vector3(0.07, a.distance_to(b), 0.07), P["wood"].darkened(0.14), Basis(Vector3.RIGHT, d, Vector3.RIGHT.cross(d)), 0.01)
	k.board(s, Vector3(0.0, 10.64, z), Vector3(4.7, 0.08, 0.24), P["wood"], Basis(), 0.014)
	k.board(s, Vector3(0.0, 11.78, z), Vector3(4.2, 0.08, 0.22), P["wood"], Basis(), 0.014)
	k.board(s, Vector3(0.0, 11.34, z - 0.2), Vector3(4.5, 0.09, 0.05), P["wood"].darkened(0.1), Basis(), 0.01)
	k.board(s, Vector3(0.0, 12.34, z - 0.2), Vector3(4.0, 0.09, 0.05), P["wood"].darkened(0.1), Basis(), 0.01)
	k.m(SH.PAINT)
	k.words("RESORT", Transform3D(Basis(), Vector3(0.0, 10.68, z - 0.04)), 0.98, 0.14, 0.11, P["sign"], P["face"], 0.12)
	k.words("THE LAST", Transform3D(Basis(), Vector3(0.0, 11.82, z - 0.04)), 0.72, 0.14, 0.1, P["sign"], P["face"], 0.12)
	k.box_shape(Vector3(0.0, 11.33, z - 0.06), Vector3(4.6, 2.5, 0.32))
	var brace := []      # (too steep to stand on)
	for x: float in [-1.4, 1.4]:
		brace.append_array([Vector3(x, 10.08, z - 0.15), Vector3(x, 12.2, z - 0.15), Vector3(x, 10.08, z - 1.36)])
	k.hull(brace)


# ---------------------------------------------------------------- the cloud it stands on

static func _clouds(cl: SurfaceTool, k, P: Dictionary) -> void:
	var i := 0
	var at := []
	for e: Array in [[13.0, 0.66], [30.0, 0.86], [47.0, 0.74], [62.0, 0.88], [76.0, 0.62], [104.0, 0.64], [119.0, 0.88], [136.0, 0.76], [153.0, 0.9], [169.0, 0.72],
			[191.0, 0.76], [207.0, 0.9], [224.0, 0.74], [241.0, 0.88], [256.0, 0.62]]:
		at.append([Vector3(GA * signf(sin(deg_to_rad(e[0]))), 0.0, GB * signf(cos(deg_to_rad(e[0])))), S.dir(e[0]), e[1]])
	for x: float in [-1.15, 0.05, 1.2]:
		at.append([Vector3(x, 0.0, -GB), Vector3.FORWARD, 0.78 + 0.1 * sin(x * 3.0)])
	for e: Array in at:      # (a big billow against the foot, two small ones before it)
		var r: float = e[2]
		var n: Vector3 = e[1]
		var side := n.cross(UP)
		_heap(cl, k.shapes, e[0] + n * (3.34 + r), r, P["cloud"], i, 5, 13)
		var h := sin(i * 2.7)
		_heap(cl, k.shapes, e[0] + n * (3.72 + r * (0.86 + 0.1 * h)) + side * r * 0.55, r * (0.56 + 0.08 * h), P["cloud"], i + 20, 4, 10)
		_heap(cl, k.shapes, e[0] + n * (3.72 + r * (0.82 - 0.1 * h)) - side * r * 0.62, r * (0.5 - 0.08 * h), P["cloud"], i + 40, 4, 10)
		i += 1
	for e: Array in [[17.0, 0.34], [23.0, 0.5], [31.0, 0.38], [58.0, 0.36], [64.5, 0.54], [73.0, 0.42], [79.0, 0.3]]:
		_heap(cl, k.shapes, _sp(e[0], S_OUT + 0.06, 0.0), e[1], P["cloud"], i, 4, 11)
		i += 1


# One heap: the upper part of a lumpy egg, its foot in the ground.
static func _heap(cl: SurfaceTool, shapes: Array, c: Vector3, r: float, tint: Color, seed: int, lat: int, lon: int) -> void:
	var rr := Vector3(r, r * 0.9, r)
	var cy := r * 0.12
	var grid := []
	var hull := PackedVector3Array()
	for i in lat + 1:
		var t := deg_to_rad(102.0) * i / lat
		var row := []
		for j in lon + 1:
			var a := TAU * j / lon + seed * 0.7
			var kk := 1.0 + 0.085 * sin(a * 3.0 + seed * 1.9 + t * 2.0) * sin(t) + 0.05 * sin(a * 5.0 - seed * 1.3 + t * 3.0) * sin(t)
			var d := Vector3(cos(a) * sin(t), cos(t), sin(a) * sin(t))
			var p := c + UP * cy + d * rr * kk
			var n := (d / rr).normalized().lerp(UP, 0.12).normalized()
			row.append([p, n])
			if (i + lat) % 2 == 0 and j < lon:
				hull.append(Vector3(p.x, maxf(p.y, 0.0), p.z))
		grid.append(row)
	var col := Color(tint.r, tint.g, tint.b, fmod(seed * 0.618, 1.0))
	for i in lat:
		for j in lon:
			var q := [grid[i][j], grid[i + 1][j], grid[i + 1][j + 1], grid[i][j + 1]]
			for t: Array in ([[0, 1, 2]] if i == 0 else [[0, 1, 2], [0, 2, 3]]):
				var a: Vector3 = q[t[0]][0]
				var o := (q[t[1]][0] - a as Vector3).cross(q[t[2]][0] - a)
				var ord := t if o.dot(q[t[1]][1]) < 0.0 else [t[0], t[2], t[1]]
				for v: int in ord:
					cl.set_color(col)
					cl.set_normal(q[v][1])
					cl.add_vertex(q[v][0])
	var sh := ConvexPolygonShape3D.new()
	sh.points = hull
	shapes.append([sh, Transform3D()])
