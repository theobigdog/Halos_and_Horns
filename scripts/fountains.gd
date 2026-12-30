# Nine more fountains (Ted, Dec 10: "can we maybe get a couple more fountains? Maybe three sizes with 3 variants each -
# holy, evil, neutral... At least one or two fairly elaborate options would be most wonderful."). "building" kinds
# (HollowBuildings.PLAYGROUND and FOUNTAINS), made through playground.gd's make(), which adds the wear look; one
# palette entry each (each shows its own picture), in "Playground" and "Decorations", the holy ones also in "Heavenly
# garden" and the evil ones in "Hell garden". The old "fountain" (fountain.gd) is untouched.
#   small    a basin about 1.8 m across, one bowl or figure       (neutral: octagonal, a scalloped bowl and bubbler;
#            holy: a marble quatrefoil, a scallop-shell bowl, a golden dove spouting from its beak; evil: a hexagon
#            of ember-cracked basalt ringed with iron spikes, a horned skull on a crag spitting blood)
#   medium   about 3.3 m across                                     (neutral: a square pool, stone balls on its
#            corners, a bowl with a tall jet opening into a parasol; holy: a hexagon, fluted column, three marble
#            wings holding up a golden halo with a jet rising through it; evil: a pentagon, a crag ringed with five
#            horned skulls spitting black-green ichor, a bigger one with green eyes on top)
#   large    about 6 m across, the showpieces                        (neutral: a quatrefoil pool, two tiers, a
#            pine-cone finial, four bronze frogs spitting arcs; holy: an octagon in white marble and gold, two gilded
#            tiers, an angel with golden wings and halo pouring from a golden ewer, gold scallop shells spouting from
#            the rim; evil: basalt glowing through its cracks, iron spikes, a crag carrying an iron cauldron with a
#            great horned skull pouring blood into it, four small skulls spitting blood from the rim)
# Water and spray are shader-driven (no particles, no instance uniforms): falls stream down from TIME, jets are
# tubes along their own parabolas with streaks running along them, pools ripple where the water lands. Colours per
# theme (WATERS): clear; holy clear with gold glints; blood dark red; ichor green-black with a faint glow.
# Flowing or not: the piece's "dry" (Creative's "Flowing" box), set_flowing() as fountain.gd's: falls and jets
# hidden, pools calm, the sound stopped. Sound: the waterfall's loop, as the old fountain's, by size.
# Stone takes the piece's "color" (a stain, playground.gd paint()); gold, iron, bronze, bone and the glow keep theirs.
# Collision: the basin wall to the coping's top (a step up), the floor under the water (you wade in), columns, bowls,
# figures. Front +z, origin the basin's middle on the ground. Built once per kind and shared.
extends RefCounted

const PG = preload("res://scripts/playground.gd")
const FN = preload("res://scripts/fountain.gd")
const Sfx = preload("res://scripts/sfx.gd")

const KINDS := {
	"fountain_small_neutral": "Fountain, small (octagonal stone)",
	"fountain_small_holy": "Fountain, small, holy (shell and golden dove)",
	"fountain_small_evil": "Fountain, small, evil (horned skull, blood)",
	"fountain_medium_neutral": "Fountain, medium (square pool, tall jet)",
	"fountain_medium_holy": "Fountain, medium, holy (winged golden halo)",
	"fountain_medium_evil": "Fountain, medium, evil (skull totem, black ichor)",
	"fountain_large_neutral": "Fountain, large (quatrefoil, bronze frogs)",
	"fountain_large_holy": "Fountain, large, holy (angel, marble and gold)",
	"fountain_large_evil": "Fountain, large, evil (demon skull, blood cauldron)",
}

# Vertex colours as seen. Evil stone's alpha is how much its cracks glow (0 = fully, 1 = not at all).
const PALS := {
	"neutral": {"pale": Color(0.8, 0.78, 0.72), "mid": Color(0.72, 0.7, 0.64), "wall": Color(0.7, 0.68, 0.62),
		"wet": Color(0.5, 0.52, 0.47), "dark": Color(0.42, 0.44, 0.4)},
	"holy": {"pale": Color(0.97, 0.96, 0.93), "mid": Color(0.92, 0.91, 0.88), "wall": Color(0.93, 0.92, 0.9),
		"wet": Color(0.78, 0.8, 0.82), "dark": Color(0.7, 0.73, 0.76)},
	"evil": {"pale": Color(0.3, 0.28, 0.29, 0.9), "mid": Color(0.23, 0.21, 0.22, 0.55), "wall": Color(0.22, 0.2, 0.21, 0.55),
		"wet": Color(0.14, 0.12, 0.13, 1.0), "dark": Color(0.11, 0.09, 0.1, 1.0)},
}
const GOLD := Color(0.96, 0.77, 0.36)
const IRON := Color(0.3, 0.29, 0.3)
const BRONZE := Color(0.62, 0.43, 0.24)
const BONE := Color(0.86, 0.8, 0.66)
const HORN := Color(0.2, 0.16, 0.14)
const SOCKET := Color(0.08, 0.06, 0.05)
const EMBER := Color(1.0, 0.32, 0.08)
const VENOM := Color(0.45, 1.0, 0.22)
const MARBLE := Color(0.97, 0.96, 0.94)

# Water colours as seen (each shader turns them linear once).
const WATERS := {
	"clear": {"deep": Vector3(0.16, 0.36, 0.42), "light": Vector3(0.62, 0.82, 0.86), "foam": Vector3(0.95, 0.98, 1.0),
		"glint": Vector3.ZERO, "alpha": 0.62, "body": 1.0, "glow": 0.0},
	"holy": {"deep": Vector3(0.26, 0.5, 0.58), "light": Vector3(0.74, 0.9, 0.94), "foam": Vector3(0.98, 0.99, 1.0),
		"glint": Vector3(1.0, 0.8, 0.34), "alpha": 0.5, "body": 0.95, "glow": 0.0},
	"blood": {"deep": Vector3(0.17, 0.0, 0.015), "light": Vector3(0.44, 0.03, 0.04), "foam": Vector3(0.58, 0.12, 0.1),
		"glint": Vector3.ZERO, "alpha": 0.93, "body": 1.4, "glow": 0.0},
	"ichor": {"deep": Vector3(0.012, 0.025, 0.016), "light": Vector3(0.05, 0.1, 0.035), "foam": Vector3(0.28, 0.4, 0.12),
		"glint": Vector3.ZERO, "alpha": 0.94, "body": 1.4, "glow": 0.22},
}

# Parts: bucket -> [node name, shader mode]. Stone's mode comes from the theme (limestone 0, marble 1, basalt 2).
const BUCKETS := {"stone": ["Stone", -1], "gold": ["Gold", 3], "iron": ["Iron", 4], "bronze": ["Bronze", 5],
		"glow": ["Glow", 6], "bone": ["Bone", 7]}
const STONE_MODE := {"neutral": 0, "holy": 1, "evil": 2}

static var _built := {}
static var _calm := {}
static var _mats := {}
static var _shaders := {}


static func theme(kind: String) -> String:
	return kind.get_slice("_", 2)


static func size(kind: String) -> Vector3:
	return _data(kind)["size"]


static func _data(kind: String) -> Dictionary:
	if not _built.has(kind):
		_built[kind] = _build(kind)
	return _built[kind]


static func make(kind: String, _look := 0) -> Node3D:
	if not KINDS.has(kind):
		kind = "fountain_small_neutral"
	var b := _data(kind)
	var root := Node3D.new()
	root.name = kind.to_pascal_case()
	root.set_meta("fountains", kind)
	var th := theme(kind)
	for e: Array in b["parts"]:
		var bk: Array = BUCKETS[e[0]]
		var mode: int = STONE_MODE[th] if bk[1] < 0 else int(bk[1])
		var mi := MeshInstance3D.new()
		mi.name = bk[0]
		mi.mesh = e[1]
		mi.material_override = mat(mode, Color.WHITE)
		mi.set_meta("fmode", mode)
		if e[0] == "stone":
			mi.set_meta("mat", "stone")   # (playground.gd paint(): stained by the piece's colour)
			mi.set_meta("paint", Color.WHITE)
		if e[0] == "glow":
			mi.set_meta("no_grime", true)
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(mi)
	for w: Array in b["water"]:
		var mi := MeshInstance3D.new()
		mi.name = w[0]
		mi.mesh = w[1]
		mi.material_override = w[2]
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.set_meta("no_grime", true)
		mi.set_meta("no_collide", true)
		root.add_child(mi)
	var body := StaticBody3D.new()
	body.name = "Body"
	body.collision_layer = 1
	root.add_child(body)
	for s: Array in b["shapes"]:
		var cs := CollisionShape3D.new()
		cs.shape = s[0]
		cs.transform = s[1]
		body.add_child(cs)
	var asp := AudioStreamPlayer3D.new()
	asp.name = "Splash"
	asp.stream = load("res://scripts/waterfall.gd")._rush(false)
	asp.bus = Sfx.BUS
	var big: int = ["small", "medium", "large"].find(kind.get_slice("_", 1))
	asp.volume_db = [-21.0, -18.0, -15.5][big]
	asp.pitch_scale = [1.7, 1.5, 1.32][big]
	asp.unit_size = [2.5, 3.2, 4.2][big]
	asp.max_distance = [16.0, 20.0, 26.0][big]
	asp.position = Vector3(0, 0.8, 0)
	asp.autoplay = true
	root.add_child(asp)
	return root


# Flowing or not (as fountain.gd's: the map piece's "dry"): pools calm, falls and jets hidden, sound off. Looks only.
static func set_flowing(root: Node, on: bool) -> void:
	if root == null or not root.has_meta("fountains"):
		return
	var b := _data(str(root.get_meta("fountains")))
	for w: Array in b["water"]:
		var mi := root.get_node_or_null(NodePath(str(w[0]))) as MeshInstance3D
		if mi == null:
			continue
		if w[3]:
			var m: ShaderMaterial = w[2]
			if not _calm.has(m):
				var c: ShaderMaterial = m.duplicate()
				c.set_shader_parameter("flow", 0.0)
				_calm[m] = c
			mi.material_override = m if on else _calm[m]
		else:
			mi.visible = on
	var asp := root.get_node_or_null("Splash") as AudioStreamPlayer3D
	if asp != null:
		asp.autoplay = on
		if not on:
			asp.stop()
		elif asp.is_inside_tree() and not asp.playing:
			asp.play()


# ---------------------------------------------------------------- building

static func _build(kind: String) -> Dictionary:
	var k := PG.Kit.new()
	var w := []
	match kind:
		"fountain_small_neutral": _small_neutral(k, w)
		"fountain_small_holy": _small_holy(k, w)
		"fountain_small_evil": _small_evil(k, w)
		"fountain_medium_neutral": _medium_neutral(k, w)
		"fountain_medium_holy": _medium_holy(k, w)
		"fountain_medium_evil": _medium_evil(k, w)
		"fountain_large_neutral": _large_neutral(k, w)
		"fountain_large_holy": _large_holy(k, w)
		"fountain_large_evil": _large_evil(k, w)
	var d := k.done()
	var box := AABB()
	var first := true
	for e: Array in d["parts"]:
		var bb: AABB = (e[1] as ArrayMesh).get_aabb()
		box = bb if first else box.merge(bb)
		first = false
	var half := maxf(maxf(absf(box.position.x), absf(box.end.x)), maxf(absf(box.position.z), absf(box.end.z)))
	return {"parts": d["parts"], "shapes": d["shapes"], "water": w, "size": Vector3(half * 2.0, box.end.y, half * 2.0)}


# The radius factor of a basin's outline at angle a: a polygon (sides > 0, corners at rot + TAU * i / sides, so the
# radius given is the apothem), a quatrefoil (lobe > 0) or round.
static func _shape(a: float, sides: int, rot: float, lobe: float) -> float:
	if sides > 0:
		var seg := TAU / sides
		return 1.0 / cos(fposmod(a - rot, seg) - seg * 0.5)
	if lobe > 0.0:
		return 1.0 + lobe * _quatre(a)
	return 1.0


static func _quatre(a: float) -> float:
	return pow(absf(cos(a * 2.0)), 0.6) - 0.5


# A turned or polygonal ring: prof = [[radius (apothem for a polygon), height, colour?, crisp?], ...] traced so the
# surface faces to its left (out going up, up going in, in going down). sides > 0: a polygon, each side its own
# smoothing group (crisp corners); else n segments round, `wob(a, y)` pushing the radius out by that fraction.
static func _ring(k, s: SurfaceTool, prof: Array, n: int, sides := 0, rot := 0.0, wob := Callable(), at := Vector3.ZERO) -> void:
	var segs := sides if sides > 0 else n
	var sec := 1.0 / cos(PI / sides) if sides > 0 else 1.0
	var pt := func(p: Array, a: float) -> Vector3:
		var r: float = float(p[0]) * sec
		if wob.is_valid():
			r *= 1.0 + float(wob.call(a, float(p[1])))
		return at + Vector3(cos(a) * r, float(p[1]), sin(a) * r)
	if sides <= 0:
		k.grp(s)
	for j in segs:
		var a0 := rot + TAU * j / segs
		var a1 := rot + TAU * (j + 1) / segs
		var am := (a0 + a1) * 0.5
		var nrm := Vector3(cos(am), 0.0, sin(am))
		if sides > 0:
			k.grp(s)
		var col := Color.WHITE
		for i in prof.size() - 1:
			var p0: Array = prof[i]
			var p1: Array = prof[i + 1]
			if p0.size() > 2 and p0[2] != null:
				col = p0[2]
			if p0.size() > 3 and p0[3] and i > 0 and sides > 0:
				k.grp(s)
			var out := nrm * (float(p1[1]) - float(p0[1])) - Vector3.UP * (float(p1[0]) - float(p0[0]))
			if out.length() < 0.000001:
				continue
			var v00: Vector3 = pt.call(p0, a0)
			var v01: Vector3 = pt.call(p0, a1)
			var v10: Vector3 = pt.call(p1, a0)
			var v11: Vector3 = pt.call(p1, a1)
			if float(p0[0]) < 0.00001:
				k.tri(s, v00, v10, v11, col, out)
			elif float(p1[0]) < 0.00001:
				k.tri(s, v00, v10, v01, col, out)
			else:
				k.quad(s, v00, v10, v11, v01, col, out)


# Kit.lathe with the same wave amplitude on every point (a quatrefoil basin, a lobed bowl).
static func _amp(prof: Array, amp: float) -> Array:
	var out := []
	for p: Array in prof:
		var q := p.duplicate()
		while q.size() < 4:
			q.append(null if q.size() == 2 else false)
		if q[3] == null:
			q[3] = false
		if q.size() < 5:
			q.append(amp)
		out.append(q)
	return out


# A tube along pts, its radius going through radii (0 = a point), n sides, ends capped.
static func _taper(k, s: SurfaceTool, pts: Array, radii: Array, col: Color, n := 8) -> void:
	k.grp(s)
	var rings := []
	var side := Vector3.ZERO
	var last := pts.size() - 1
	for i in pts.size():
		var t: Vector3 = (pts[mini(i + 1, last)] - pts[maxi(i - 1, 0)]).normalized()
		if side == Vector3.ZERO:
			side = t.cross(Vector3.UP if absf(t.y) < 0.9 else Vector3.RIGHT)
		side = (side - t * side.dot(t)).normalized()
		var up := t.cross(side)
		var ring := []
		for j in n:
			var a := TAU * j / n
			ring.append(pts[i] + (side * cos(a) + up * sin(a)) * float(radii[i]))
		rings.append(ring)
	for i in last:
		for j in n:
			var j1 := (j + 1) % n
			var a: Vector3 = rings[i][j]
			var b: Vector3 = rings[i][j1]
			var c: Vector3 = rings[i + 1][j1]
			var d: Vector3 = rings[i + 1][j]
			var mid: Vector3 = (pts[i] + pts[i + 1]) * 0.5
			k.quad(s, a, b, c, d, col, (a + c) * 0.5 - mid)
	for e: Array in [[0, pts[0] - pts[1]], [last, pts[last] - pts[last - 1]]]:
		if float(radii[e[0]]) > 0.0005:
			k.grp(s)
			for j in n:
				k.tri(s, pts[e[0]], rings[e[0]][j], rings[e[0]][(j + 1) % n], col, e[1])


# An ellipsoid at c with half-sizes r, in the frame xf.
static func _blob(k, s: SurfaceTool, xf: Transform3D, c: Vector3, r: Vector3, col: Color, lat := 8, lon := 12) -> void:
	k.grp(s)
	var pt := func(i: int, j: int) -> Vector3:
		var t := PI * i / lat
		var a := TAU * j / lon
		return c + Vector3(cos(a) * sin(t) * r.x, -cos(t) * r.y, sin(a) * sin(t) * r.z)
	for i in lat:
		for j in lon:
			var l00: Vector3 = pt.call(i, j)
			var l01: Vector3 = pt.call(i, j + 1)
			var l10: Vector3 = pt.call(i + 1, j)
			var l11: Vector3 = pt.call(i + 1, j + 1)
			var out: Vector3 = xf.basis * ((l00 + l11) * 0.5 - c)
			if i == 0:
				k.tri(s, xf * l00, xf * l10, xf * l11, col, out)
			elif i == lat - 1:
				k.tri(s, xf * l00, xf * l10, xf * l01, col, out)
			else:
				k.quad(s, xf * l00, xf * l10, xf * l11, xf * l01, col, out)


# A feather (or a blade of a wing): a leaf with some thickness from root along dir, its flat facing nrm.
static func _feather(k, s: SurfaceTool, root: Vector3, dir: Vector3, nrm: Vector3, length: float, width: float, col: Color, thick := 0.016) -> void:
	k.grp(s)
	dir = dir.normalized()
	var across := dir.cross(nrm).normalized()
	var n := across.cross(dir).normalized()
	var ws := [0.32, 0.86, 1.0, 0.78, 0.0]
	var top := []
	var bot := []
	for i in ws.size():
		var t := float(i) / (ws.size() - 1)
		var c := root + dir * length * t + n * sin(t * PI) * length * 0.05
		var hw: float = width * 0.5 * float(ws[i])
		var th := thick * 0.5 * (1.0 - t * 0.7)
		top.append([c - across * hw + n * th, c + across * hw + n * th])
		bot.append([c - across * hw - n * th, c + across * hw - n * th])
	for i in ws.size() - 1:
		k.quad(s, top[i][0], top[i][1], top[i + 1][1], top[i + 1][0], col, n)
		k.quad(s, bot[i][0], bot[i][1], bot[i + 1][1], bot[i + 1][0], col, -n)
		k.quad(s, top[i][0], bot[i][0], bot[i + 1][0], top[i + 1][0], col, -across)
		k.quad(s, top[i][1], bot[i][1], bot[i + 1][1], top[i + 1][1], col, across)
	k.quad(s, top[0][0], top[0][1], bot[0][1], bot[0][0], col, -dir)


# A wing of feathers from the shoulder: `ax` out along the wing, `upv` up its plane. Primaries fan up from the wrist,
# secondaries hang out and down along the arm, coverts lie over them (each row a little proud of the last).
static func _wing(k, s: SurfaceTool, sh: Vector3, ax: Vector3, upv: Vector3, size: float, col: Color) -> void:
	var nrm := ax.cross(upv).normalized()
	var wrist := sh + ax * 0.34 * size + upv * 0.2 * size
	var elbow := sh + ax * 0.17 * size + upv * 0.06 * size
	k.blob(s, sh, Vector3(0.05, 0.05, 0.05) * size, col, 5, 8)
	_taper(k, s, [sh, elbow, wrist], [0.045 * size, 0.04 * size, 0.03 * size], col, 7)
	for i in 7:   # primaries
		var ang := deg_to_rad(18.0 + i * 11.0)
		var d := ax * cos(ang) + upv * sin(ang)
		_feather(k, s, wrist - d * 0.04 * size, d, nrm, (0.62 - absf(i - 2.5) * 0.04) * size, 0.13 * size, col, 0.016 * size)
	for i in 6:   # secondaries
		var f := float(i) / 5.0
		var root := sh.lerp(wrist, 0.25 + f * 0.7) - nrm * 0.012 * size
		var ang := deg_to_rad(-78.0 + f * 80.0)
		var d := ax * cos(ang) + upv * sin(ang)
		_feather(k, s, root, d, nrm, (0.44 + f * 0.08) * size, 0.12 * size, col, 0.016 * size)
	for i in 6:   # coverts
		var f := float(i) / 5.0
		var root := sh.lerp(wrist, 0.15 + f * 0.8) + nrm * 0.014 * size
		var ang := deg_to_rad(-55.0 + f * 95.0)
		var d := ax * cos(ang) + upv * sin(ang)
		_feather(k, s, root, d, nrm, 0.24 * size, 0.1 * size, col, 0.014 * size)


# A smooth deterministic wobble for crags (angle, height, seed): no randomness at run time.
static func _crag_wob(seed: float, amt: float) -> Callable:
	return func(a: float, y: float) -> float:
		return amt * (0.5 * sin(a * 3.0 + seed + y * 2.1) + 0.3 * sin(a * 7.0 + seed * 1.7 - y * 3.3) + 0.2 * sin(a * 13.0 + y * 5.3 + seed * 0.6))


# A rough rock pillar from y0 (radius r0) to y1 (r1), domed on top.
static func _crag(k, s: SurfaceTool, y0: float, y1: float, r0: float, r1: float, col: Color, seed: float, at := Vector3.ZERO) -> void:
	var prof := [[0.0, y0, col], [r0 * 1.1, y0]]
	for i in 9:
		var t := (i + 1) / 9.0
		prof.append([lerpf(r0, r1, t) * (1.0 + 0.08 * sin(t * 11.0 + seed)), lerpf(y0, y1, t)])
	prof.append([r1 * 0.6, y1 + r1 * 0.35])
	prof.append([0.0, y1 + r1 * 0.45])
	_ring(k, s, prof, 18, 0, seed, _crag_wob(seed, 0.22), at)


# The basin: plinth, outer wall, a moulded coping you stand on, the inner wall down to the floor. b: r (apothem or
# radius), rim, wall, floor, sides, rot, lobe, n, gold (a gilded bead under the coping). Its collision too. Returns
# the water's height and the inner outline's radius factor.
static func _basin(k, b: Dictionary, pal: Dictionary) -> Dictionary:
	var s: SurfaceTool = k.st("stone")
	var R: float = b["r"]
	var H: float = b["rim"]
	var t: float = b["wall"]
	var F: float = b["floor"]
	var sides: int = b.get("sides", 0)
	var rot: float = b.get("rot", 0.0)
	var lobe: float = b.get("lobe", 0.0)
	var n: int = b.get("n", 64)
	var prof := [[0.0, 0.0, pal["mid"]], [R, 0.0, null, true], [R, 0.07, null, true], [R - 0.03, 0.1, null, true],
			[R - 0.045, 0.12, pal["wall"], true], [R - 0.045, H - 0.11, null, true], [R - 0.015, H - 0.09, pal["pale"], true],
			[R, H - 0.06], [R - 0.005, H - 0.02], [R - 0.03, H, null, true], [R - t + 0.03, H, null, true],
			[R - t, H - 0.03], [R - t, H - 0.08, pal["wet"], true], [R - t, F + 0.02, pal["dark"]], [R - t - 0.02, F, null, true], [0.0, F]]
	var bead := [[R - 0.06, H - 0.2, GOLD], [R + 0.004, H - 0.19], [R + 0.012, H - 0.17], [R + 0.004, H - 0.15], [R - 0.06, H - 0.14]]
	if lobe > 0.0:
		var q := func(a: float) -> float: return _quatre(a)
		k.lathe(s, _amp(prof, lobe), n, Vector3.ZERO, q)
		if b.get("gold", false):
			k.lathe(k.st("gold"), _amp(bead, lobe), n, Vector3.ZERO, q)
	else:
		_ring(k, s, prof, n, sides, rot)
		if b.get("gold", false):
			_ring(k, k.st("gold"), bead, n, sides, rot)
	# collision: the wall in blocks round the ring, the floor
	if sides > 0:
		for j in sides:
			var am := rot + TAU * (j + 0.5) / sides
			k.box_shape(Vector3(cos(am), 0, sin(am)) * (R - t * 0.5) + Vector3(0, H * 0.5, 0),
					Vector3(t, H, 2.0 * R * tan(PI / sides) + 0.02), Basis(Vector3.UP, -am))
	else:
		var m := 32
		for j in m:
			var am := TAU * (j + 0.5) / m
			var f := _shape(am, 0, 0.0, lobe)
			var rr := (R - t * 0.5) * f
			k.box_shape(Vector3(cos(am) * rr, H * 0.5, sin(am) * rr), Vector3(t * f, H, TAU * R * f / m + 0.06), Basis(Vector3.UP, -am))
	k.cyl_shape(Vector3(0, F * 0.5, 0), R - t * 0.5, F)
	return {"water_y": H - 0.1, "in": R - t}


# The basin's water: a fan to its inner outline (UV = x, z in metres).
static func _pool_mesh(r_in: float, sides: int, rot: float, lobe: float, y: float, n := 64) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var segs := sides * maxi(1, int(n / maxi(sides, 1))) if sides > 0 else n
	for j in segs:
		var a0 := rot + TAU * j / segs
		var a1 := rot + TAU * (j + 1) / segs
		var r0 := (r_in + 0.006) * _shape(a0, sides, rot, lobe)
		var r1 := (r_in + 0.006) * _shape(a1, sides, rot, lobe)
		for p: Vector3 in [Vector3(0, y, 0), Vector3(cos(a1) * r1, y, sin(a1) * r1), Vector3(cos(a0) * r0, y, sin(a0) * r0)]:
			st.set_normal(Vector3.UP)
			st.set_uv(Vector2(p.x, p.z))
			st.add_vertex(p)
	return st.commit()


# A column from y0 to y1, thickest radius about r: base mouldings, a swelling shaft (fluted if flutes > 0), a collar
# and a capital flaring out to carry a bowl. Gold rings at the collar and capital if gold.
static func _column(k, y0: float, y1: float, r: float, pal: Dictionary, flutes := 0, gold := false) -> void:
	var s: SurfaceTool = k.st("stone")
	var h := y1 - y0
	var fa := 0.07 if flutes > 0 else 0.0
	var prof := [[0.0, y0, pal["mid"]], [r * 1.55, y0, null, true], [r * 1.55, y0 + 0.05 * h, null, true], [r * 1.35, y0 + 0.08 * h, null, true],
			[r * 1.3, y0 + 0.11 * h, pal["pale"], true], [r * 1.08, y0 + 0.14 * h, null, true],
			[r * 0.96, y0 + 0.18 * h, null, true, fa], [r * 1.04, y0 + 0.42 * h, null, false, fa], [r * 0.9, y0 + 0.7 * h, null, false, fa],
			[r * 0.78, y0 + 0.82 * h, null, true, fa], [r * 0.95, y0 + 0.84 * h, null, true], [r * 0.95, y0 + 0.88 * h], [r * 0.8, y0 + 0.9 * h, null, true],
			[r * 1.1, y0 + 0.96 * h], [r * 1.4, y1, null, true], [0.0, y1]]
	var fl := func(a: float) -> float: return absf(sin(a * flutes * 0.5)) - 0.5 if flutes > 0 else 0.0
	k.lathe(s, _amp(prof, 0.0), 32, Vector3.ZERO, fl)
	if gold:
		var g: SurfaceTool = k.st("gold")
		for yy: float in [y0 + 0.86 * h, y0 + 0.11 * h]:
			var rr: float = r * (0.97 if yy > y0 + 0.5 * h else 1.33)
			k.torus(g, Vector3(0, yy, 0), Vector3.UP, rr, 0.012 + r * 0.05, GOLD, 32, 6)
	k.cyl_shape(Vector3(0, (y0 + y1) * 0.5, 0), r * 1.1, h)


# A bowl on its stem: underside from the stem (r_stem at y0) out to the lip (r, lip_y), a rolled lip, the dish
# inside down to its water. lobes scallops (0 = round), amp how deep. Its water, the fall off its lip to y_to
# (out: how fast it leaves the lip) and collision. Returns the bowl's water height.
static func _bowl(k, w: Array, name: String, r_stem: float, y0: float, r: float, lip_y: float, lobes: int, amp: float,
		pal: Dictionary, water: String, y_to: float, out: float, land: float, gold := false, iron := false) -> float:
	var s: SurfaceTool = k.st("iron" if iron else "stone")
	var h := lip_y - y0
	var wy := lip_y - 0.045
	var wave := func(a: float) -> float: return pow(absf(cos(a * lobes * 0.5)), 0.6) - 0.5 if lobes > 0 else 0.0
	var c_mid: Color = IRON if iron else pal["mid"]
	var c_pale: Color = IRON.lightened(0.15) if iron else pal["pale"]
	var c_wet: Color = IRON.darkened(0.3) if iron else pal["wet"]
	var c_dark: Color = IRON.darkened(0.45) if iron else pal["dark"]
	k.lathe(s, [[r_stem, y0, c_mid, false, 0.0], [r * 0.4, y0 + h * 0.28, null, false, amp * 0.3], [r * 0.62, y0 + h * 0.52, null, false, amp * 0.6],
			[r * 0.84, y0 + h * 0.78, null, false, amp * 0.85], [r - 0.035, lip_y - 0.035, c_pale, true, amp],
			[r, lip_y - 0.015, null, false, amp], [r + 0.004, lip_y + 0.005, null, false, amp], [r - 0.025, lip_y + 0.018, null, false, amp],
			[r - 0.065, lip_y + 0.005, null, true, amp], [r - 0.08, wy + 0.025, c_wet, true, amp],
			[r * 0.7, wy - 0.07, c_dark, false, 0.0], [r * 0.3, wy - 0.1], [0.0, wy - 0.1]], 48 if r > 0.6 else 36, Vector3.ZERO, wave)
	if gold:
		k.lathe(k.st("gold"), [[r - 0.03, lip_y - 0.07, GOLD, false, amp], [r + 0.011, lip_y - 0.05, null, false, amp],
				[r + 0.011, lip_y - 0.028, null, false, amp], [r - 0.01, lip_y - 0.016, null, false, amp]], 48 if r > 0.6 else 36, Vector3.ZERO, wave)
	_add_pool(w, name + "Water", _bowl_water(r - 0.075, wy, lobes, amp), water, r - 0.07, land, -1.0, 1)
	_add_fall(w, name + "Fall", FN._fall(Vector2(r + 0.012, lip_y + 0.004), y_to, out, 64 if r > 0.6 else 40, 12), water, float(lobes) if lobes > 0 else 0.0, 0.25, 1.2, 0)
	var cy := CylinderShape3D.new()
	cy.radius = r
	cy.height = h * 0.55
	k.shapes.append([cy, Transform3D(Basis(), Vector3(0, lip_y - h * 0.275, 0))])
	return wy


static func _bowl_water(r: float, y: float, lobes: int, amp: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 48
	for j in n:
		var a0 := TAU * j / n
		var a1 := TAU * (j + 1) / n
		var pts := []
		for a: float in [a0, a1]:
			var f := 1.0 + (amp * (pow(absf(cos(a * lobes * 0.5)), 0.6) - 0.5) if lobes > 0 else 0.0)
			pts.append(Vector3(cos(a) * r * f, y, sin(a) * r * f))
		for p: Vector3 in [Vector3(0, y, 0), pts[1], pts[0]]:
			st.set_normal(Vector3.UP)
			st.set_uv(Vector2(p.x, p.z))
			st.add_vertex(p)
	return st.commit()


# A jet of water from p0 leaving at v0, along its parabola until it comes down to y_end: a tube r0 -> r1.
# UV.x round it, UV.y along it.
static func _jet(p0: Vector3, v0: Vector3, y_end: float, r0: float, r1: float, n := 8, rows := 16) -> ArrayMesh:
	var tt := (v0.y + sqrt(maxf(v0.y * v0.y + 19.6 * (p0.y - y_end), 0.0))) / 9.8
	var pts := []
	for i in rows + 1:
		var t := tt * i / rows
		pts.append(p0 + v0 * t + Vector3(0, -4.9 * t * t, 0))
	return _tube_mesh(pts, r0, r1, n)


static func _jet_land(p0: Vector3, v0: Vector3, y_end: float) -> Vector3:
	var tt := (v0.y + sqrt(maxf(v0.y * v0.y + 19.6 * (p0.y - y_end), 0.0))) / 9.8
	return p0 + v0 * tt + Vector3(0, -4.9 * tt * tt, 0)


static func _tube_mesh(pts: Array, r0: float, r1: float, n: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings := []
	var side := Vector3.ZERO
	var last := pts.size() - 1
	for i in pts.size():
		var t: Vector3 = (pts[mini(i + 1, last)] - pts[maxi(i - 1, 0)]).normalized()
		if side == Vector3.ZERO:
			side = t.cross(Vector3.UP if absf(t.y) < 0.9 else Vector3.RIGHT)
		side = (side - t * side.dot(t)).normalized()
		var up := t.cross(side)
		var r := lerpf(r0, r1, float(i) / last)
		var ring := []
		for j in n + 1:
			var a := TAU * j / n
			ring.append(pts[i] + (side * cos(a) + up * sin(a)) * r)
		rings.append(ring)
	for i in last:
		for j in n:
			var q := [[rings[i][j], Vector2(float(j) / n, float(i) / last)], [rings[i][j + 1], Vector2(float(j + 1) / n, float(i) / last)],
					[rings[i + 1][j + 1], Vector2(float(j + 1) / n, float(i + 1) / last)], [rings[i + 1][j], Vector2(float(j) / n, float(i + 1) / last)]]
			for e in [0, 2, 1, 0, 3, 2]:
				st.set_uv(q[e][1])
				st.add_vertex(q[e][0])
	st.generate_normals()
	return st.commit()


# A jet straight up from y0, h high, opening into a parasol that comes down at r_out on y_end (UV.y along it).
static func _parasol(y0: float, h: float, r_out: float, y_end: float, seg := 24) -> ArrayMesh:
	var top := y0 + h
	var rt := 0.05 + r_out * 0.06
	var prof := [Vector2(0.012, y0 - 0.01), Vector2(0.017, y0 + h * 0.55), Vector2(0.026, y0 + h * 0.9), Vector2(rt, top)]
	for i in 6:
		var t := (i + 1) / 6.0
		prof.append(Vector2(rt + (r_out - rt) * t, top + (y_end - top) * t * t + 0.03 * h * sin(t * PI)))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in prof.size() - 1:
		for j in seg:
			var a0 := TAU * j / seg
			var a1 := TAU * (j + 1) / seg
			var q := []
			for e: Array in [[i, a0, j], [i, a1, j + 1], [i + 1, a1, j + 1], [i + 1, a0, j]]:
				var p: Vector2 = prof[e[0]]
				q.append([Vector3(cos(e[1]) * p.x, p.y, sin(e[1]) * p.x), Vector2(float(e[2]) / seg, float(e[0]) / (prof.size() - 1))])
			for e in [0, 2, 1, 0, 3, 2]:
				st.set_uv(q[e][1])
				st.add_vertex(q[e][0])
	st.generate_normals()
	return st.commit()


# ---------------------------------------------------------------- figures

# A horned skull (local: facing +z, the middle of its head at the origin, about 0.45 m wide at sc 1), its lower jaw
# hanging open. Eyes glow. Returns where its mouth is, in xf.
static func _skull(k, xf: Transform3D, eye: Color, sc := 1.0, cut := -1) -> Vector3:
	return load("res://scripts/finish2_b16.gd").horned_skull(k, xf, eye, sc, cut)   # (Dec 24: sculpted, with a back to it)


# A standing angel in marble with golden wings, halo and a golden ewer she pours from (local: facing +z, feet at
# the origin, sc 1 about 1.6 m to the halo, wings to 2.1 m). Returns [the ewer's mouth, its pouring direction].
static func _angel(k, at: Vector3, sc := 1.0) -> Array:
	var s: SurfaceTool = k.st("stone")
	var g: SurfaceTool = k.st("gold")
	var xf := Transform3D(Basis.from_scale(Vector3.ONE * sc), at)
	var robe := func(a: float) -> float: return absf(sin(a * 7.0)) - 0.5
	var squash := Basis.from_scale(Vector3(sc, sc, sc * 0.78))
	# the gown: a flared, folded hem with her toes showing, a fitted waist, a full bodice
	k.lathe(s, [[0.0, 0.0, MARBLE], [0.3, 0.0, null, true, 0.1], [0.295, 0.05, null, false, 0.1], [0.24, 0.32, null, false, 0.08],
			[0.19, 0.62, null, false, 0.05], [0.158, 0.8, null, false, 0.03], [0.128, 0.88, null, false, 0.02], [0.142, 0.98, null, false, 0.01],
			[0.158, 1.07, null, false, 0.0], [0.155, 1.15], [0.1, 1.215], [0.0, 1.23]], 32, at, robe, squash)
	for sx: float in [-1.0, 1.0]:
		_blob(k, s, xf, Vector3(0.07 * sx, 0.025, 0.215), Vector3(0.04, 0.025, 0.06), MARBLE, 4, 8)
	# a gilded girdle and its hanging ends
	k.lathe(g, [[0.122, 0.85, GOLD], [0.136, 0.862], [0.136, 0.895], [0.122, 0.907]], 32, at, Callable(), squash)
	_taper(k, g, [xf * Vector3(0.03, 0.86, 0.105), xf * Vector3(0.05, 0.7, 0.13), xf * Vector3(0.06, 0.5, 0.16)], [0.012 * sc, 0.011 * sc, 0.01 * sc], GOLD, 5)
	_taper(k, g, [xf * Vector3(-0.02, 0.86, 0.105), xf * Vector3(-0.03, 0.66, 0.135), xf * Vector3(-0.025, 0.46, 0.17)], [0.012 * sc, 0.011 * sc, 0.01 * sc], GOLD, 5)
	_blob(k, s, xf, Vector3(0, 1.165, -0.005), Vector3(0.19, 0.06, 0.1), MARBLE, 6, 14)
	k.lathe(s, [[0.045, 1.19, MARBLE], [0.042, 1.25], [0.041, 1.33]], 12, at, Callable(), Basis.from_scale(Vector3.ONE * sc))
	# head, hair gathered back into a fall down her back, nose and chin
	_blob(k, s, xf, Vector3(0, 1.39, 0.006), Vector3(0.075, 0.095, 0.085), MARBLE, 10, 14)
	_blob(k, s, xf, Vector3(0, 1.415, -0.016), Vector3(0.085, 0.09, 0.09), MARBLE.darkened(0.05), 9, 14)
	_blob(k, s, xf, Vector3(0, 1.28, -0.06), Vector3(0.09, 0.16, 0.05), MARBLE.darkened(0.05), 8, 12)
	_blob(k, s, xf, Vector3(0, 1.385, 0.086), Vector3(0.012, 0.022, 0.018), MARBLE, 4, 8)
	_blob(k, s, xf, Vector3(0, 1.325, 0.062), Vector3(0.028, 0.02, 0.02), MARBLE, 4, 8)
	# arms in wide sleeves, forward to the ewer held at her waist
	var e_local := Vector3(0, 0.98, 0.27)
	for sx: float in [-1.0, 1.0]:
		var shp := xf * Vector3(0.16 * sx, 1.15, -0.01)
		var elb := xf * Vector3(0.2 * sx, 0.97, 0.1)
		var wri := xf * Vector3(0.095 * sx, 1.0, 0.26)
		_taper(k, s, [shp, elb], [0.05 * sc, 0.056 * sc], MARBLE, 10)
		_taper(k, s, [elb, elb.lerp(wri, 0.6), wri], [0.055 * sc, 0.066 * sc, 0.074 * sc], MARBLE, 10)
		_blob(k, s, xf, Vector3(0.08 * sx, 1.0, 0.29), Vector3(0.03, 0.035, 0.04), MARBLE, 5, 8)
	# the ewer, tipped forward
	var tip := Basis(Vector3.RIGHT, deg_to_rad(58.0))
	k.lathe(g, [[0.0, 0.0, GOLD], [0.045, 0.0, null, true], [0.075, 0.06], [0.072, 0.12], [0.04, 0.165], [0.03, 0.19, null, true],
			[0.05, 0.22], [0.045, 0.225, null, true], [0.0, 0.205]], 16, xf * e_local, Callable(), tip * Basis.from_scale(Vector3.ONE * sc))
	# halo and wings
	k.torus(g, xf * Vector3(0, 1.56, -0.03), Vector3(0, 1, -0.25), 0.13 * sc, 0.014 * sc, GOLD, 28, 6)
	for sx: float in [-1.0, 1.0]:
		var ax := Vector3(0.82 * sx, 0.12, -0.56).normalized()
		var upv := Vector3(0.12 * sx, 1.0, -0.22).normalized()
		_wing(k, g, xf * Vector3(0.07 * sx, 1.16, -0.1), ax, upv, 1.15 * sc, GOLD)
	k.box_shape(xf * Vector3(0, 0.7, 0), Vector3(0.5, 1.4, 0.45) * sc)
	return [xf * (e_local + tip * Vector3(0, 0.215, 0.03)), tip * Vector3.UP]


# A bronze frog sitting on a ledge at pos, facing yaw (local +z); returns its mouth (world).
static func _frog(k, pos: Vector3, yaw: float, sc := 1.0) -> Vector3:
	var s: SurfaceTool = k.st("bronze")
	var xf := Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * sc), pos)
	_blob(k, s, xf, Vector3(0, 0.15, -0.03), Vector3(0.2, 0.14, 0.24), BRONZE, 8, 14)
	_blob(k, s, xf, Vector3(0, 0.25, 0.15), Vector3(0.17, 0.1, 0.13), BRONZE, 7, 14)
	_blob(k, s, xf, Vector3(0, 0.215, 0.215), Vector3(0.12, 0.03, 0.07), BRONZE.darkened(0.25), 5, 10)
	for sx: float in [-1.0, 1.0]:
		_blob(k, s, xf, Vector3(0.085 * sx, 0.335, 0.17), Vector3(0.048, 0.045, 0.045), BRONZE, 6, 10)
		_blob(k, s, xf, Vector3(0.098 * sx, 0.345, 0.205), Vector3(0.018, 0.018, 0.012), BRONZE.darkened(0.5), 4, 8)
		_blob(k, s, xf, Vector3(0.17 * sx, 0.09, -0.1), Vector3(0.085, 0.1, 0.17), BRONZE, 6, 10)
		_taper(k, s, [xf * Vector3(0.11 * sx, 0.14, 0.12), xf * Vector3(0.15 * sx, 0.06, 0.2), xf * Vector3(0.16 * sx, 0.01, 0.24)],
				[0.04 * sc, 0.032 * sc, 0.03 * sc], BRONZE, 7)
		_blob(k, s, xf, Vector3(0.17 * sx, 0.012, 0.27), Vector3(0.05, 0.012, 0.045), BRONZE, 4, 8)
	k.box_shape(xf * Vector3(0, 0.18, 0.02), Vector3(0.4, 0.36, 0.5) * sc, xf.basis.orthonormalized())
	return xf * Vector3(0, 0.22, 0.29)


# A gilded scallop shell on the coping at pos, opening toward yaw (local +z), its hinge low: a fan of ribs cupped
# back. Returns its spout (world).
static func _shell(k, pos: Vector3, yaw: float, size: float) -> Vector3:
	var g: SurfaceTool = k.st("gold")
	var xf := Transform3D(Basis(Vector3.UP, yaw), pos)
	k.grp(g)
	var nr := 5
	var na := 16
	var spread := 1.25
	var pt := func(i: int, j: int, back: float) -> Vector3:
		var r := size * float(i) / nr
		var a := -spread + 2.0 * spread * j / na
		var rib := absf(sin(a * 4.5)) * 0.06 * r
		return xf * Vector3(sin(a) * r, 0.04 + cos(a) * r * 0.95, -0.35 * r * r / size + rib + 0.04 - back)
	for i in nr:
		for j in na:
			var out := xf.basis * Vector3(0, 0.3, 1)
			k.quad(g, pt.call(i, j, 0.0), pt.call(i, j + 1, 0.0), pt.call(i + 1, j + 1, 0.0), pt.call(i + 1, j, 0.0), GOLD, out)
			k.quad(g, pt.call(i, j, 0.022), pt.call(i, j + 1, 0.022), pt.call(i + 1, j + 1, 0.022), pt.call(i + 1, j, 0.022), GOLD, -out)
	for j in na:
		var mid: Vector3 = pt.call(nr, j, 0.011)
		k.quad(g, pt.call(nr, j, 0.0), pt.call(nr, j + 1, 0.0), pt.call(nr, j + 1, 0.022), pt.call(nr, j, 0.022), GOLD, mid - xf * Vector3(0, 0.04, 0))
	_blob(k, g, xf, Vector3(0, 0.05, 0.03), Vector3(0.05, 0.04, 0.04) * size / 0.3, GOLD, 5, 8)
	k.box_shape(xf * Vector3(0, size * 0.5, -0.05), Vector3(size * 1.9, size, 0.25), xf.basis)
	return xf * Vector3(0, 0.07, 0.07)


# Iron spikes, one per point in pts, h tall.
static func _spikes(k, pts: Array, h: float, r: float) -> void:
	var s: SurfaceTool = k.st("iron")
	for p: Vector3 in pts:
		_taper(k, s, [p, p + Vector3(0, h * 0.35, 0), p + Vector3(0, h, 0)], [r, r * 0.62, 0.0], IRON, 7)


static func _corners(R: float, sides: int, rot: float, y: float, inset := 0.1) -> Array:
	var out := []
	for j in sides:
		var a := rot + TAU * j / sides
		out.append(Vector3(cos(a), 0, sin(a)) * (R - inset) / cos(PI / sides) + Vector3(0, y, 0))
	return out


# yaw for a figure at angle a on a ring to face the middle
static func _inward(a: float) -> float:
	return atan2(-cos(a), -sin(a))


# ---------------------------------------------------------------- the nine

static func _small_neutral(k, w: Array) -> void:
	var pal: Dictionary = PALS["neutral"]
	var bs := _basin(k, {"r": 0.9, "rim": 0.42, "wall": 0.16, "floor": 0.1, "sides": 8, "rot": PI / 8.0}, pal)
	_column(k, 0.1, 0.72, 0.1, pal)
	var wy := _bowl(k, w, "Bowl", 0.13, 0.64, 0.42, 0.82, 8, 0.045, pal, "clear", bs["water_y"], 0.32, 0.15)
	k.lathe(k.st("stone"), [[0.0, wy - 0.1, pal["mid"]], [0.05, wy - 0.1], [0.045, wy + 0.02], [0.03, wy + 0.05, null, true], [0.0, wy + 0.05]], 16)
	_add_fall(w, "Bubbler", _parasol(wy + 0.05, 0.08, 0.16, wy, 16), "clear", 0.0, 0.5, 1.6, 2)
	_add_pool(w, "BasinWater", _pool_mesh(bs["in"], 8, PI / 8.0, 0.0, bs["water_y"]), "clear", bs["in"], 0.52, -1.0, 0)


static func _small_holy(k, w: Array) -> void:
	var pal: Dictionary = PALS["holy"]
	var bs := _basin(k, {"r": 0.92, "rim": 0.42, "wall": 0.15, "floor": 0.1, "lobe": 0.12, "gold": true}, pal)
	_column(k, 0.1, 0.68, 0.09, pal, 10, true)
	var wy := _bowl(k, w, "Shell", 0.12, 0.62, 0.46, 0.84, 12, 0.08, pal, "holy", bs["water_y"], 0.3, 0.24, true)
	var s: SurfaceTool = k.st("stone")
	k.lathe(s, [[0.0, wy - 0.1, pal["mid"]], [0.06, wy - 0.1, null, true], [0.04, wy + 0.03], [0.025, 0.95], [0.035, 0.98, null, true], [0.0, 0.985]], 16)
	var g: SurfaceTool = k.st("gold")
	k.blob(g, Vector3(0, 1.0, 0), Vector3(0.035, 0.03, 0.035), GOLD, 6, 10)
	# the dove, wings raised, spouting from its beak
	var xf := Transform3D()
	_blob(k, g, xf, Vector3(0, 1.075, -0.005), Vector3(0.045, 0.045, 0.08), GOLD, 7, 12)
	_blob(k, g, xf, Vector3(0, 1.125, 0.06), Vector3(0.03, 0.03, 0.032), GOLD, 6, 10)
	_taper(k, g, [Vector3(0, 1.12, 0.085), Vector3(0, 1.116, 0.112)], [0.008, 0.0], GOLD, 6)
	_feather(k, g, Vector3(0, 1.08, -0.06), Vector3(0, 0.25, -1), Vector3.UP, 0.09, 0.06, GOLD, 0.01)
	for sx: float in [-1.0, 1.0]:
		for i in 3:
			var d := Vector3(0.55 * sx, 0.8, -0.25 - i * 0.18)
			_feather(k, g, Vector3(0.03 * sx, 1.1, 0.01 - i * 0.015), d, Vector3(-0.8 * sx, 0.5, 0.0), 0.13 - i * 0.015, 0.055, GOLD, 0.01)
	var beak := Vector3(0, 1.116, 0.112)
	var v := Vector3(0, 0.35, 0.5)
	_add_fall(w, "Beak", _jet(beak, v, wy, 0.006, 0.012, 6, 10), "holy", 0.0, 0.6, 1.8, 2)
	var land := _jet_land(beak, v, wy)
	_add_pool(w, "BasinWater", _pool_mesh(bs["in"], 0, 0.0, 0.12, bs["water_y"]), "holy", bs["in"], 0.53, -1.0, 0)
	# (the shell's own pool rings where the dove's water lands)
	(w[0][2] as ShaderMaterial).set_shader_parameter("land", Vector2(land.x, land.z).length())
	k.cyl_shape(Vector3(0, 1.05, 0), 0.06, 0.2)


static func _small_evil(k, w: Array) -> void:
	var pal: Dictionary = PALS["evil"]
	var bs := _basin(k, {"r": 0.88, "rim": 0.42, "wall": 0.16, "floor": 0.1, "sides": 6, "rot": 0.0}, pal)
	_spikes(k, _corners(0.88, 6, 0.0, 0.41, 0.07), 0.22, 0.035)
	_crag(k, k.st("stone"), 0.1, 0.8, 0.17, 0.1, Color(0.24, 0.21, 0.22, 0.5), 1.3)
	k.cyl_shape(Vector3(0, 0.47, 0), 0.15, 0.75)
	var mouth := _skull(k, Transform3D(Basis(), Vector3(0, 0.98, 0)), EMBER, 0.48)
	var v := Vector3(0, 0.05, 0.55)
	_add_fall(w, "Mouth", _jet(mouth, v, bs["water_y"], 0.018, 0.03, 8, 12), "blood", 0.0, 0.7, 1.6, 2)
	var land := _jet_land(mouth, v, bs["water_y"])
	_add_pool(w, "BasinWater", _pool_mesh(bs["in"], 6, 0.0, 0.0, bs["water_y"]), "blood", bs["in"], Vector2(land.x, land.z).length(), -1.0, 0)
	k.box_shape(Vector3(0, 1.0, 0.0), Vector3(0.3, 0.32, 0.3))


static func _medium_neutral(k, w: Array) -> void:
	var pal: Dictionary = PALS["neutral"]
	var R := 1.6
	var bs := _basin(k, {"r": R, "rim": 0.46, "wall": 0.2, "floor": 0.12, "sides": 4, "rot": PI / 4.0}, pal)
	var s: SurfaceTool = k.st("stone")
	for c: Vector3 in _corners(R, 4, PI / 4.0, 0.46, 0.1):
		var cc := c * Vector3(0.98, 1, 0.98)
		k.cbox(s, cc + Vector3(0, 0.06, 0), Vector3(0.24, 0.12, 0.24), 0.015, pal["pale"])
		k.blob(s, cc + Vector3(0, 0.12 + 0.12, 0), Vector3(0.12, 0.12, 0.12), pal["pale"], 8, 12)
		k.box_shape(cc + Vector3(0, 0.18, 0), Vector3(0.24, 0.36, 0.24))
	_column(k, 0.12, 1.0, 0.14, pal)
	var wy := _bowl(k, w, "Bowl", 0.18, 0.9, 0.85, 1.12, 8, 0.05, pal, "clear", bs["water_y"], 0.45, 0.6)
	k.lathe(s, [[0.0, wy - 0.1, pal["mid"]], [0.08, wy - 0.1], [0.06, wy + 0.02], [0.03, wy + 0.06, null, true], [0.0, wy + 0.06]], 16)
	_add_fall(w, "Jet", _parasol(wy + 0.06, 0.82, 0.6, wy, 24), "clear", 0.0, 0.42, 1.6, 2)
	_add_pool(w, "BasinWater", _pool_mesh(bs["in"], 4, PI / 4.0, 0.0, bs["water_y"]), "clear", bs["in"], 1.03, -1.0, 0)


static func _medium_holy(k, w: Array) -> void:
	var pal: Dictionary = PALS["holy"]
	var bs := _basin(k, {"r": 1.65, "rim": 0.46, "wall": 0.18, "floor": 0.12, "sides": 6, "rot": 0.0, "gold": true}, pal)
	_column(k, 0.12, 0.92, 0.13, pal, 12, true)
	var wy := _bowl(k, w, "Bowl", 0.17, 0.84, 0.9, 1.04, 6, 0.05, pal, "holy", bs["water_y"], 0.45, 0.8, true)
	# a slender fluted column, three marble wings rising from it to hold up a golden halo
	var s: SurfaceTool = k.st("stone")
	var fl := func(a: float) -> float: return absf(sin(a * 4.0)) - 0.5
	k.lathe(s, [[0.0, wy - 0.1, pal["mid"]], [0.11, wy - 0.1, null, true], [0.11, wy - 0.02, null, true], [0.08, wy + 0.02, pal["pale"], true],
			[0.065, wy + 0.1, null, false, 0.08], [0.06, 1.62, null, false, 0.08], [0.075, 1.66, null, true], [0.075, 1.7], [0.1, 1.76, null, true],
			[0.06, 1.8, null, true], [0.0, 1.8]], 20, Vector3.ZERO, fl)
	k.cyl_shape(Vector3(0, 1.4, 0), 0.09, 0.8)
	var g: SurfaceTool = k.st("gold")
	k.torus(g, Vector3(0, 1.68, 0), Vector3.UP, 0.077, 0.012, GOLD, 20, 6)
	for i in 3:   # three full marble wings, spread outward, their longest feathers holding the halo
		var a := PI * 0.5 + TAU * i / 3.0
		var rad := Vector3(cos(a), 0, sin(a))
		_wing(k, s, rad * 0.06 + Vector3(0, 1.74, 0), (rad + Vector3.UP * 0.15).normalized(), (Vector3.UP - rad * 0.12).normalized(), 0.72, MARBLE)
	k.torus(g, Vector3(0, 2.24, 0), Vector3.UP, 0.34, 0.032, GOLD, 40, 8)
	_add_fall(w, "Jet", _parasol(1.8, 1.05, 0.8, wy, 28), "holy", 0.0, 0.4, 1.6, 2)
	_add_pool(w, "BasinWater", _pool_mesh(bs["in"], 6, 0.0, 0.0, bs["water_y"]), "holy", bs["in"], 1.06, -1.0, 0)


static func _medium_evil(k, w: Array) -> void:
	var pal: Dictionary = PALS["evil"]
	var rot := deg_to_rad(54.0)
	var bs := _basin(k, {"r": 1.6, "rim": 0.46, "wall": 0.2, "floor": 0.12, "sides": 5, "rot": rot}, pal)
	_spikes(k, _corners(1.6, 5, rot, 0.45, 0.08), 0.3, 0.045)
	_crag(k, k.st("stone"), 0.12, 1.92, 0.36, 0.2, Color(0.23, 0.2, 0.21, 0.5), 4.1)
	k.cyl_shape(Vector3(0, 1.0, 0), 0.32, 1.8)
	var lands := 0.0
	for i in 5:   # a ring of five horned skulls set into the crag, each spitting ichor
		var a := PI * 0.5 + TAU * i / 5.0
		var rad := Vector3(cos(a), 0, sin(a))
		var mouth := _skull(k, Transform3D(Basis(Vector3.UP, atan2(cos(a), sin(a))), rad * 0.34 + Vector3(0, 1.32, 0)), VENOM, 0.34)
		var v := rad * 0.7 + Vector3(0, 0.05, 0)
		_add_fall(w, "Skull%d" % i, _jet(mouth, v, bs["water_y"], 0.02, 0.032, 8, 12), "ichor", 0.0, 0.7, 1.4, 2)
		var lp := _jet_land(mouth, v, bs["water_y"])
		lands = Vector2(lp.x, lp.z).length()
	_skull(k, Transform3D(Basis(), Vector3(0, 2.15, 0.0)), VENOM, 0.62)
	k.box_shape(Vector3(0, 2.15, 0.0), Vector3(0.6, 0.5, 0.4))
	_add_pool(w, "BasinWater", _pool_mesh(bs["in"], 5, rot, 0.0, bs["water_y"]), "ichor", bs["in"], lands, -1.0, 0)


static func _large_neutral(k, w: Array) -> void:
	var pal: Dictionary = PALS["neutral"]
	var R := 2.9
	var lobe := 0.14
	var bs := _basin(k, {"r": R, "rim": 0.5, "wall": 0.26, "floor": 0.12, "lobe": lobe, "n": 96}, pal)
	_column(k, 0.12, 1.33, 0.24, pal)
	var wy1 := _bowl(k, w, "Bowl", 0.3, 1.22, 1.25, 1.52, 8, 0.04, pal, "clear", bs["water_y"], 0.5, 0.75)
	_column(k, wy1 - 0.1, 2.2, 0.12, pal)
	var wy2 := _bowl(k, w, "TopBowl", 0.17, 2.12, 0.65, 2.32, 6, 0.05, pal, "clear", wy1, 0.3, 0.42)
	# a pine-cone finial
	var cone := func(a: float) -> float: return absf(sin(a * 5.0)) - 0.5
	k.lathe(k.st("stone"), [[0.0, wy2 - 0.1, pal["mid"]], [0.11, wy2 - 0.1, null, true, 0.0], [0.1, wy2 + 0.04, null, true, 0.0],
			[0.13, wy2 + 0.1, pal["pale"], false, 0.12], [0.15, wy2 + 0.2, null, false, 0.12], [0.13, wy2 + 0.31, null, false, 0.12],
			[0.08, wy2 + 0.4, null, false, 0.12], [0.03, wy2 + 0.45, null, false, 0.05], [0.0, wy2 + 0.46]], 20, Vector3.ZERO, cone)
	_add_fall(w, "Bubbler", _parasol(wy2 + 0.46, 0.07, 0.45, wy2, 20), "clear", 0.0, 0.45, 1.6, 3)
	# four bronze frogs on the lobes, spitting into the pool
	var lip := (R - 0.13) * (1.0 + lobe * 0.5)
	for i in 4:
		var a := TAU * i / 4.0 + PI * 0.5
		var pos := Vector3(cos(a), 0, sin(a)) * lip + Vector3(0, 0.5, 0)
		var mouth := _frog(k, pos, _inward(a), 1.35)
		var v := -Vector3(cos(a), 0, sin(a)) * 1.55 + Vector3(0, 1.7, 0)
		_add_fall(w, "Frog%d" % i, _jet(mouth, v, bs["water_y"], 0.016, 0.03, 8, 18), "clear", 0.0, 0.62, 1.8, 2)
	var land := _jet_land(Vector3(0, 0.8, lip - 0.39), Vector3(0, 1.7, -1.55), bs["water_y"])
	_add_pool(w, "BasinWater", _pool_mesh(bs["in"], 0, 0.0, lobe, bs["water_y"], 96), "clear", bs["in"] * 1.07, 1.49, absf(land.z), 0)


static func _large_holy(k, w: Array) -> void:
	var pal: Dictionary = PALS["holy"]
	var R := 3.0
	var rot := PI / 8.0
	var bs := _basin(k, {"r": R, "rim": 0.5, "wall": 0.28, "floor": 0.12, "sides": 8, "rot": rot, "gold": true}, pal)
	_column(k, 0.12, 1.46, 0.24, pal, 16, true)
	var wy1 := _bowl(k, w, "Bowl", 0.3, 1.36, 1.45, 1.64, 8, 0.035, pal, "holy", bs["water_y"], 0.5, 0.95, true)
	_column(k, wy1 - 0.1, 2.4, 0.14, pal, 12, true)
	var wy2 := _bowl(k, w, "TopBowl", 0.2, 2.31, 0.85, 2.52, 6, 0.05, pal, "holy", wy1, 0.35, 0.5, true)
	# the angel's drum: marble with gilded mouldings
	var s: SurfaceTool = k.st("stone")
	k.lathe(s, [[0.0, wy2 - 0.1, pal["mid"]], [0.25, wy2 - 0.1, null, true], [0.25, wy2 - 0.02, null, true], [0.2, wy2 + 0.03, pal["pale"], true],
			[0.19, 2.72, null, true], [0.26, 2.77, null, true], [0.34, 2.82], [0.36, 2.845, null, true], [0.34, 2.86, null, true], [0.0, 2.86]], 40)
	var g: SurfaceTool = k.st("gold")
	k.torus(g, Vector3(0, wy2 + 0.06, 0), Vector3.UP, 0.2, 0.018, GOLD, 32, 6)
	k.torus(g, Vector3(0, 2.7, 0), Vector3.UP, 0.195, 0.018, GOLD, 32, 6)
	k.cyl_shape(Vector3(0, (wy2 + 2.86) * 0.5, 0), 0.3, 2.86 - wy2)
	var pour: Array = _angel(k, Vector3(0, 2.86, 0), 1.3)
	var v: Vector3 = (pour[1] as Vector3) * 0.2
	_add_fall(w, "Ewer", _jet(pour[0], v, wy2, 0.02, 0.034, 8, 14), "holy", 0.0, 0.62, 1.6, 2)
	var ew := _jet_land(pour[0], v, wy2)
	(w[w.size() - 3][2] as ShaderMaterial).set_shader_parameter("land", Vector2(ew.x, ew.z).length())
	# gold shells on the four diagonal sides, spouting arcs into the pool; marble posts with gold balls at the corners
	var mid := R - 0.14
	var land := 0.0
	for i in 4:
		var a := PI * 0.25 + TAU * i / 4.0
		var pos := Vector3(cos(a), 0, sin(a)) * mid + Vector3(0, 0.5, 0)
		k.cbox(s, pos + Vector3(0, 0.05, 0) - Vector3(cos(a), 0, sin(a)) * 0.02, Vector3(0.36, 0.1, 0.22), 0.012, pal["pale"], Basis(Vector3.UP, _inward(a)))
		var spout := _shell(k, pos + Vector3(0, 0.1, 0), _inward(a), 0.34)
		var v2 := -Vector3(cos(a), 0, sin(a)) * 1.9 + Vector3(0, 2.3, 0)
		_add_fall(w, "Shell%d" % i, _jet(spout, v2, bs["water_y"], 0.016, 0.03, 8, 18), "holy", 0.0, 0.62, 1.8, 2)
		var lp := _jet_land(spout, v2, bs["water_y"])
		land = Vector2(lp.x, lp.z).length()
	for c: Vector3 in _corners(R, 8, rot, 0.5, 0.14):
		k.lathe(s, [[0.0, 0.5, pal["mid"]], [0.1, 0.5, null, true], [0.1, 0.56, null, true], [0.075, 0.6, pal["pale"], true], [0.07, 0.76], [0.09, 0.8, null, true],
				[0.09, 0.83, null, true], [0.0, 0.83]], 16, c - Vector3(0, 0.5, 0))
		k.blob(g, c + Vector3(0, 0.37, 0), Vector3(0.055, 0.055, 0.055), GOLD, 6, 10)
		k.cyl_shape(c + Vector3(0, 0.17, 0), 0.1, 0.34)
	_add_pool(w, "BasinWater", _pool_mesh(bs["in"], 8, rot, 0.0, bs["water_y"]), "holy", bs["in"], 1.7, land, 0)


static func _large_evil(k, w: Array) -> void:
	var pal: Dictionary = PALS["evil"]
	var R := 3.0
	var rot := PI / 8.0
	var bs := _basin(k, {"r": R, "rim": 0.5, "wall": 0.3, "floor": 0.12, "sides": 8, "rot": rot}, pal)
	_spikes(k, _corners(R, 8, rot, 0.49, 0.1), 0.48, 0.06)
	var s: SurfaceTool = k.st("stone")
	_crag(k, s, 0.12, 1.95, 0.78, 0.44, Color(0.23, 0.2, 0.21, 0.4), 2.2)
	k.cyl_shape(Vector3(0, 1.0, 0), 0.65, 1.8)
	# the iron cauldron, spikes round its lip
	var wy := _bowl(k, w, "Cauldron", 0.46, 1.86, 1.25, 2.42, 8, 0.03, pal, "blood", bs["water_y"], 0.4, 0.4, false, true)
	for i in 8:
		var a := TAU * i / 8.0
		var rad := Vector3(cos(a), 0, sin(a))
		var p0 := rad * 1.2 + Vector3(0, 2.36, 0)
		_taper(k, k.st("iron"), [p0, p0 + rad * 0.12 + Vector3(0, 0.08, 0), p0 + rad * 0.26 + Vector3(0, 0.22, 0)], [0.04, 0.026, 0.0], IRON, 7)
	_crag(k, s, wy - 0.1, 3.08, 0.26, 0.17, Color(0.23, 0.2, 0.21, 0.4), 5.7)
	k.cyl_shape(Vector3(0, (wy + 3.08) * 0.5, 0), 0.22, 3.08 - wy)
	var mouth := _skull(k, Transform3D(Basis(), Vector3(0, 3.56, 0.05)), EMBER, 1.5)
	k.box_shape(Vector3(0, 3.6, 0.0), Vector3(1.1, 1.0, 0.8))
	var v := Vector3(0, 0.1, 0.75)
	_add_fall(w, "Mouth", _jet(mouth, v, wy, 0.05, 0.075, 10, 14), "blood", 0.0, 0.75, 1.5, 2)
	var ml := _jet_land(mouth, v, wy)
	(w[w.size() - 3][2] as ShaderMaterial).set_shader_parameter("land", Vector2(ml.x, ml.z).length())
	# small skulls on crag posts on the four diagonal sides, spitting blood into the pool
	var mid := R - 0.15
	var land := 0.0
	for i in 4:
		var a := PI * 0.25 + TAU * i / 4.0
		var pos := Vector3(cos(a), 0, sin(a)) * mid
		_crag(k, s, 0.5, 0.78, 0.16, 0.12, Color(0.23, 0.2, 0.21, 0.6), 7.0 + i, pos)
		var m2 := _skull(k, Transform3D(Basis(Vector3.UP, _inward(a)), pos + Vector3(0, 0.98, 0)), EMBER, 0.45)
		k.box_shape(pos + Vector3(0, 0.75, 0), Vector3(0.36, 0.5, 0.36))
		var v2 := -Vector3(cos(a), 0, sin(a)) * 1.5 + Vector3(0, 1.2, 0)
		_add_fall(w, "Skull%d" % i, _jet(m2, v2, bs["water_y"], 0.02, 0.034, 8, 16), "blood", 0.0, 0.7, 1.6, 2)
		var lp := _jet_land(m2, v2, bs["water_y"])
		land = Vector2(lp.x, lp.z).length()
	_add_pool(w, "BasinWater", _pool_mesh(bs["in"], 8, rot, 0.0, bs["water_y"]), "blood", bs["in"], 1.51, land, 0)


# ---------------------------------------------------------------- water and materials

static func _add_pool(w: Array, name: String, mesh: Mesh, water: String, radius: float, land: float, land2 := -1.0, prio := 0) -> void:
	var c: Dictionary = WATERS[water]
	var m := ShaderMaterial.new()
	m.shader = _sh("pool", POOL_SHADER)
	for key in ["deep", "light", "foam", "glint", "glow"]:
		m.set_shader_parameter(key, c[key])
	m.set_shader_parameter("alpha0", c["alpha"])
	m.set_shader_parameter("radius", radius)
	m.set_shader_parameter("land", land)
	m.set_shader_parameter("land2", land2)
	m.render_priority = prio
	w.append([name, mesh, m, true])


static func _add_fall(w: Array, name: String, mesh: Mesh, water: String, lobes: float, sheet: float, speed: float, prio := 0) -> void:
	var c: Dictionary = WATERS[water]
	var m := ShaderMaterial.new()
	m.shader = _sh("fall", FALL_SHADER)
	for key in ["deep", "light", "foam", "glint", "glow", "body"]:
		m.set_shader_parameter(key, c[key])
	m.set_shader_parameter("lobes", lobes)
	m.set_shader_parameter("speed", speed)
	m.set_shader_parameter("sheet", sheet)
	m.render_priority = 3 + prio
	w.append([name, mesh, m, false])


# The stone, metal and glow material for a shader mode, stained by col (playground.gd paint() calls this for stone).
static func mat(mode: int, col := Color.WHITE) -> ShaderMaterial:
	var id := "%d|%s" % [mode, col.to_html(false)]
	if not _mats.has(id):
		var m := ShaderMaterial.new()
		m.shader = _sh("stone", STONE_SHADER)
		m.set_shader_parameter("mode", mode)
		m.set_shader_parameter("tint", Vector3(col.r, col.g, col.b))
		_mats[id] = m
	return _mats[id]


static func _sh(key: String, code: String) -> Shader:
	if not _shaders.has(key):
		var s: Shader = load("res://scripts/shader_ahead.gd").of(code)
		_shaders[key] = s
	return _shaders[key]


# Colours come in as seen; each shader turns them linear once (pow 2.2). Whole-number hashes (no sin hash).
const STONE_SHADER := """
shader_type spatial;
uniform int mode = 0;
uniform vec3 tint = vec3(1.0);
uniform float clean = 0.0;   // the Clean look: no lichen, no cracks, bronze still brown
varying vec3 lp;
varying vec3 ln;
void vertex() {
	lp = VERTEX;
	ln = NORMAL;
}
float h3(vec3 p) {
	uvec3 q = uvec3(ivec3(floor(p)) + ivec3(32768));
	uint h = q.x * 1597334677u ^ q.y * 3812015801u ^ q.z * 2798796415u;
	h = (h ^ (h >> 16u)) * 2246822519u;
	return float(h ^ (h >> 13u)) / 4294967295.0;
}
float n3(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = mix(mix(h3(i), h3(i + vec3(1.0, 0.0, 0.0)), f.x), mix(h3(i + vec3(0.0, 1.0, 0.0)), h3(i + vec3(1.0, 1.0, 0.0)), f.x), f.y);
	float b = mix(mix(h3(i + vec3(0.0, 0.0, 1.0)), h3(i + vec3(1.0, 0.0, 1.0)), f.x), mix(h3(i + vec3(0.0, 1.0, 1.0)), h3(i + vec3(1.0, 1.0, 1.0)), f.x), f.y);
	return mix(a, b, f.z);
}
float fbm(vec3 p) {
	return n3(p) * 0.5 + n3(p * 2.03 + 11.0) * 0.27 + n3(p * 4.1 + 23.0) * 0.15 + n3(p * 8.3 + 5.0) * 0.08;
}
// (mode 7, finish2_b16.gd's horned skull: its UVs say where on the skull this is)
vec3 tilt(vec3 nn, vec3 v, float h) {
	vec3 dx = dFdx(v); vec3 dy = dFdy(v);
	vec3 r1 = cross(dy, nn); vec3 r2 = cross(nn, dx);
	float det = dot(dx, r1);
	return normalize(abs(det) * nn - sign(det) * (dFdx(h) * r1 + dFdy(h) * r2));
}
// a seam between two plates of a skull: d how far off its line, s how far along it; it wanders like a river (0..1)
float seam(float d, float s, float px) {
	d += 0.021 * sin(s * 31.0 + 2.2 * sin(s * 13.0)) + 0.012 * sin(s * 83.0 + 1.7 * sin(s * 29.0));
	return (1.0 - smoothstep(0.005, 0.013 + px, abs(d))) * min(1.0, 0.012 / (px + 0.001));
}
void fragment() {
	vec3 base = pow(clamp(COLOR.rgb, vec3(0.0), vec3(1.0)), vec3(2.2)) * pow(max(tint, vec3(0.0)), vec3(2.2));
	float n = fbm(lp * 3.0);
	float rough = 0.88;
	float metal = 0.0;
	float spec = 0.5;
	vec3 emit = vec3(0.0);
	if (mode == 0) {            // weathered limestone, a little lichen on what faces up
		base *= 0.84 + 0.3 * n;
		base *= 0.93 + 0.1 * n3(lp * 45.0);
		float lichen = smoothstep(0.6, 0.74, fbm(lp * 1.7 + 4.0)) * smoothstep(0.1, 0.8, ln.y + 0.3);
		base = mix(base, base * vec3(0.8, 0.9, 0.55), lichen * 0.6 * (1.0 - clean));
	} else if (mode == 1) {     // white marble, grey veins, polished
		float wv = fbm(lp * 1.1 + vec3(7.0, 2.0, 5.0));
		float v = abs(fract(dot(lp, vec3(0.55, 0.4, 0.3)) + wv * 2.4) - 0.5);
		float vein = (1.0 - smoothstep(0.0, 0.028, v)) * (0.35 + 0.65 * n);
		float fine = (1.0 - smoothstep(0.0, 0.012, abs(fbm(lp * 3.7 + 3.0) - 0.5))) * 0.35;
		base *= mix(vec3(1.0), vec3(0.6, 0.63, 0.7), clamp(vein + fine, 0.0, 1.0));
		base *= 0.96 + 0.06 * n;
		rough = 0.3;
		spec = 0.6;
	} else if (mode == 2) {     // basalt, its cracks glowing where the vertex alpha says (0 = fully)
		base *= 0.7 + 0.55 * n3(lp * 22.0) * n;
		float c = abs(fbm(lp * 2.2 + 9.0) - 0.5);
		float crack = 1.0 - smoothstep(0.0, 0.013, c);
		float ember = 1.0 - COLOR.a;
		base *= 1.0 - crack * 0.7 * (1.0 - clean * COLOR.a);   // (Clean: whole stone, but for the cracks it burns in)
		emit = vec3(1.0, 0.22, 0.03) * crack * ember * (0.65 + 0.35 * sin(TIME * 1.6 + lp.y * 3.0 + lp.x)) * 2.2;
		rough = 0.7 - 0.25 * n;
	} else if (mode == 3) {     // gold
		metal = 0.55;
		rough = 0.25 + 0.12 * n;
		emit = base * 0.08;
		base *= 0.92 + 0.12 * n;
	} else if (mode == 4) {     // dark iron
		metal = 0.6;
		rough = 0.5 + 0.25 * n;
		base *= 0.75 + 0.45 * n;
	} else if (mode == 5) {     // bronze going green
		metal = 0.5;
		rough = 0.42 + 0.2 * n;
		float verd = smoothstep(0.5, 0.72, fbm(lp * 5.0) + max(ln.y, 0.0) * 0.15) * (1.0 - clean);
		base = mix(base, pow(vec3(0.33, 0.58, 0.48), vec3(2.2)), verd * 0.8);
		metal *= 1.0 - verd * 0.8;
		rough = mix(rough, 0.8, verd);
	} else if (mode == 6) {     // glowing: eyes and coals
		emit = base * (2.2 + 0.8 * sin(TIME * 2.1 + lp.x * 7.0));
		base *= 0.25;
		rough = 0.6;
	} else {                    // bone and horn
		float big = fbm(lp * 9.0 + 3.0);
		float w = length(fwidth(lp)) + 0.00001;
		float hh = 0.0;
		rough = 0.68;
		if (UV.x > 30.0) {      // horn: rings of growth, close at the foot, worn off toward the tip; fibers along it
			float f = UV.y;
			float a = (UV.x - 40.0) * 6.28318;
			vec3 c = vec3(cos(a), sin(a), 0.0);
			float ph = pow(max(f, 0.0), 0.8) * 17.0 + 0.5 * n3(c * 1.5 + vec3(0.0, 0.0, f * 6.0));
			float t = fract(ph);
			float px = fwidth(ph);
			float worn = 1.0 - smoothstep(0.55, 0.85, f);
			float ring = smoothstep(0.0, 0.5, t) * (1.0 - smoothstep(0.82, 1.0, t)) * (1.0 - smoothstep(0.3, 0.9, px));
			float fib = n3(vec3(c.xy * 13.0, f * 7.0));
			base *= mix(1.0, 0.55 + 0.75 * ring, worn);
			base *= 0.72 + 0.56 * fib;
			base = mix(base, base * vec3(1.35, 1.1, 0.85), smoothstep(0.5, 0.75, big) * 0.6);
			hh = ring * worn * w * 1.6 + fib * w * 0.35;
			rough = 0.42 + 0.25 * (1.0 - ring) * worn;
		} else {
			float pore = smoothstep(0.66, 0.84, n3(lp * 430.0)) * (1.0 - smoothstep(0.0007, 0.002, w));
			base *= 0.86 + 0.24 * n;
			base = mix(base, base * vec3(0.72, 0.55, 0.36), smoothstep(0.46, 0.74, big) * 0.7);   // tea-colored stains
			base = mix(base, base * 1.12, (1.0 - smoothstep(0.3, 0.56, big)) * 0.5);
			base *= 1.0 - pore * 0.28;
			hh = -pore * 0.00025;
			if (UV.x > 5.0) {   // the braincase: its plates and their seams, a crack, the rough patch the neck held on to
				vec2 q = UV - vec2(14.0);
				float x = abs(q.x);
				float px = length(fwidth(q));
				float s = 0.0;
				if (q.y > -0.42 && q.y < 0.84) { s = max(s, seam(q.x, q.y + 3.0, px)); }                        // along the crown
				if (x < 1.62) { s = max(s, seam(q.y - 0.82 + 0.105 * x * x, q.x + 9.0, px)); }                    // across it, ear to ear
				if (x < 1.2) { s = max(s, seam((q.y + 0.41 + 0.3 * x) * 0.95, q.x * 1.05 + 5.0, px)); }            // the roof shape at the back
				float r = length(vec2(x - 1.7, (q.y + 0.2) / 1.6));
				if (x < 1.75) { s = max(s, seam(r - 0.5, atan(q.y + 0.2, x - 1.7) * 0.5 + 2.0, px) * 0.75); }      // the scale over the ear
				vec2 cq = q - vec2(0.34, 0.12);
				float run = cq.x * 0.55 + cq.y * 0.83;
				float off = cq.x * 0.83 - cq.y * 0.55 + 0.09 * (n3(vec3(run * 6.0, 1.0, 4.0)) - 0.5) + 0.03 * (n3(vec3(run * 23.0, 7.0, 2.0)) - 0.5);
				float wide = 0.016 * (1.0 - smoothstep(0.0, 0.62, abs(run))) + 0.05 * (1.0 - smoothstep(0.0, 0.11, length(cq * vec2(1.0, 0.7)) + 0.03 * n3(vec3(q * 22.0, 3.0))));
				float ck = wide > 0.001 ? 1.0 - smoothstep(wide * 0.6, wide + px, abs(off)) : 0.0;
				float neck = (1.0 - smoothstep(-1.25, -0.85, q.y)) * (1.0 - smoothstep(0.9, 1.5, x));
				float pits = smoothstep(0.52, 0.75, n3(vec3(q * 26.0, 1.0))) * neck * (1.0 - smoothstep(0.02, 0.06, px));
				base *= 1.0 - s * 0.72;
				base = mix(base, vec3(0.012, 0.007, 0.005), ck * 0.93);
				base *= 1.0 - pits * 0.35;
				hh -= s * 0.0011 + ck * 0.002 + pits * 0.0008;
			}
			rough = 0.7 - 0.16 * (1.0 - smoothstep(0.3, 0.55, big));
		}
		NORMAL = tilt(NORMAL, VERTEX, hh * (1.0 - smoothstep(0.004, 0.02, w)));
	}
	rough *= 1.0 - 0.45 * clean;   // (scrubbed and polished)
	base *= 1.0 + 0.1 * clean;
#ifdef LOOK
	// (look_layer.gd: what the look lays on. The stone itself is smooth here, so the layer brings its own bump)
	vec3 col = pow(max(base, vec3(0.0)), vec3(1.0 / 2.2));
	float height = 0.0;
	float px = max(length(dFdx(lk_lp)), length(dFdy(lk_lp)));
	lk_wear(lk_lp, lk_ln, lk_at, (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y, 0.0, px, col, height, rough, spec, metal);
	base = pow(max(col, vec3(0.0)), vec3(2.2));
	NORMAL = lk_bump(VERTEX, NORMAL, dFdx(VERTEX), dFdy(VERTEX), dFdx(height), dFdy(height), px);
#endif
	ALBEDO = base;
	ROUGHNESS = rough;
	METALLIC = metal;
	SPECULAR = spec;
	EMISSION = emit;
}
"""

const _NOISE := """
float hh(vec2 p) {
	uvec2 q = uvec2(ivec2(floor(p)) + ivec2(32768));
	uint h = q.x * 1597334677u ^ q.y * 3812015801u;
	h = (h ^ (h >> 16u)) * 2246822519u;
	return float(h ^ (h >> 13u)) / 4294967295.0;
}
float vn(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hh(i), hh(i + vec2(1.0, 0.0)), f.x), mix(hh(i + vec2(0.0, 1.0)), hh(i + vec2(1.0, 1.0)), f.x), f.y);
}
"""

# A pool: deeper toward the middle, rings running out both ways from the circles where water lands (land, land2),
# churned white along them, a lap of foam at the edge; gold glints twinkling over the holy water.
const POOL_SHADER := """
shader_type spatial;
render_mode cull_disabled, depth_draw_never;
uniform vec3 deep;
uniform vec3 light;
uniform vec3 foam;
uniform vec3 glint = vec3(0.0);
uniform float radius = 2.0;
uniform float land = 1.0;
uniform float land2 = -1.0;
uniform float flow = 1.0;   // 0: the fountain is off, the water lies calm
uniform float alpha0 = 0.62;
uniform float glow = 0.0;
""" + _NOISE + """
void fragment() {
	vec2 p = UV;
	float r = length(p);
	float d = abs(r - land);
	if (land2 > 0.0) {
		d = min(d, abs(r - land2));
	}
	float ang = atan(p.y, p.x);
	float ring = sin(d * 38.0 - TIME * 4.5 + vn(vec2(ang * 8.0, TIME * 0.3)) * 1.5) * 0.5 + 0.5;
	ring *= (1.0 - smoothstep(0.0, radius * 0.6, d)) * flow;
	float churn = (1.0 - smoothstep(0.03, 0.2, d + (vn(p * 5.0 + TIME * 0.6) - 0.5) * 0.08)) * smoothstep(0.25, 0.8, vn(p * 14.0 + vec2(TIME * 1.3, -TIME)) * 0.6 + vn(p * 31.0 - TIME * 2.1) * 0.4) * flow;
	float lap = smoothstep(radius - 0.08, radius - 0.01, r) * (0.5 + 0.5 * vn(vec2(ang * 20.0, TIME * 0.7))) * flow;
	vec3 col = mix(light, deep, 0.55 + 0.4 * smoothstep(0.0, radius, radius - r));
	col = mix(col, light, ring * 0.3);
	col = mix(col, foam, clamp(churn * 0.85 + lap * 0.4, 0.0, 1.0));
	float tw = 0.0;
	if (glint.r + glint.g + glint.b > 0.0) {
		vec2 gp = p * 11.0 + vec2(TIME * 0.05, 0.0);
		vec2 cell = floor(gp);
		float hc = hh(cell + 17.0);
		vec2 fp = fract(gp) - 0.5 - (vec2(hh(cell + 3.0), hh(cell + 9.0)) - 0.5) * 0.6;
		tw = step(0.88, hc) * pow(max(0.0, sin(TIME * (1.5 + hc * 3.0) + hc * 40.0)), 10.0) * (1.0 - smoothstep(0.0, 0.12, length(fp)));
		tw *= 0.4 + 0.6 * flow;
		col = mix(col, glint, clamp(tw, 0.0, 1.0));
	}
	ALBEDO = pow(max(col, vec3(0.0)), vec3(2.2));
	ALPHA = clamp(alpha0 + 0.3 * churn + 0.1 * ring + tw * 0.5, 0.0, 0.97);
	ROUGHNESS = 0.04 + churn * 0.4;
	SPECULAR = 0.7;
	EMISSION = pow(glint, vec3(2.2)) * tw * 3.0 + pow(foam, vec3(2.2)) * glow * (0.25 + churn + lap * 0.5);
	vec2 g = vec2(vn(p * 9.0 + TIME * 0.35) - vn(p * 9.0 + vec2(0.4, 0.0) + TIME * 0.35), vn(p * 9.0 + vec2(0.0, 0.4) - TIME * 0.25) - 0.5);
	NORMAL_MAP = normalize(vec3(g * 0.5 + vec2(cos(ang), sin(ang)) * (ring - 0.5 * flow) * 0.35, 1.0)) * 0.5 + 0.5;
}
"""

# Falling water and jets: a thin glassy sheet with thicker streams where a bowl's lobes pour (lobes = how many;
# 0 = even, `sheet` how full: a jet is nearly all stream), streaks running along it, white where it lands; `body`
# thickens dark water, gold glints in the holy water.
const FALL_SHADER := """
shader_type spatial;
render_mode cull_disabled, depth_draw_never;
uniform vec3 deep;
uniform vec3 light;
uniform vec3 foam;
uniform vec3 glint = vec3(0.0);
uniform float lobes = 8.0;
uniform float speed = 1.2;
uniform float sheet = 0.3;
uniform float body = 1.0;
uniform float glow = 0.0;
""" + _NOISE + """
void fragment() {
	vec2 uv = UV;
	float t = TIME * speed;
	float around = uv.x * (lobes > 0.0 ? lobes : 12.0);
	float down = uv.y * uv.y * 2.0 + uv.y;
	float s1 = vn(vec2(uv.x * 170.0, down * 1.6 - t * 2.4)) * 0.6 + vn(vec2(uv.x * 60.0 + 7.0, down * 1.0 - t * 1.7)) * 0.4;
	float s2 = vn(vec2(uv.x * 380.0 + 3.0, down * 3.5 - t * 4.5));
	float streak = s1 * 0.6 + s2 * 0.4;
	float stream = lobes > 0.0 ? smoothstep(0.62, 0.97, abs(cos(around * 3.14159)) + (s1 - 0.5) * 0.15) : sheet;
	float hold = mix(1.0, smoothstep(0.5, 0.8, streak + stream * 0.7), smoothstep(0.05, 0.6, uv.y));
	vec3 col = mix(deep, light, smoothstep(0.25, 0.85, streak));
	float white = (smoothstep(0.66, 0.95, streak) * 0.45 + smoothstep(0.86, 1.0, uv.y) * (0.4 + 0.5 * s2)) * (0.25 + 0.75 * stream) + (1.0 - smoothstep(0.0, 0.08, uv.y)) * 0.15;
	col = mix(col, foam, clamp(white, 0.0, 1.0));
	float tw = 0.0;
	if (glint.r + glint.g + glint.b > 0.0) {
		vec2 gp = vec2(uv.x * 90.0, down * 9.0 - t * 3.2);
		tw = step(0.93, hh(floor(gp) + 5.0)) * (1.0 - smoothstep(0.1, 0.35, length(fract(gp) - 0.5)));
		col = mix(col, glint, tw * 0.8);
	}
	float a = mix(0.04, 0.78, stream) * hold + white * 0.25;
	a *= 1.0 - smoothstep(0.96, 1.0, uv.y) * 0.5;
	ALBEDO = pow(max(col, vec3(0.0)), vec3(2.2));
	ALPHA = clamp(a * body + tw * 0.4, 0.0, 0.94);
	ROUGHNESS = 0.06 + white * 0.4;
	SPECULAR = 0.65;
	EMISSION = pow(glint, vec3(2.2)) * tw * 2.5 + pow(foam, vec3(2.2)) * glow * (0.2 + white);
	NORMAL_MAP = normalize(vec3((vn(vec2(uv.x * 170.0 + 0.5, down * 1.6 - t * 2.4)) - vn(vec2(uv.x * 170.0 - 0.5, down * 1.6 - t * 2.4))) * 1.5, 0.0, 1.0)) * 0.5 + 0.5;
}
"""
