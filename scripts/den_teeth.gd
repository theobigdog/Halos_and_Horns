# The teeth of the Demon Den's small skulls (a man's skull: DemonDen._skull calls small() for each one).
# Its own file so it can be worked on apart from the rest of the Den.
extends RefCounted

# One side of the upper jaw, from the midline back: [slot along the arch, crown length, thickness lip to
# tongue, kind] in metres at scale 1. Kinds: 0 incisor (a chisel: thick at the neck, a thin wide edge), 1 canine
# (a shield with one point), 2 premolar (two cusps), 3 molar (a squat block). About 1.1 x life size: the skull
# they sit in is a tall 20 cm one.
const ROW := [
	[0.0096, 0.0118, 0.0074, 0],
	[0.0076, 0.0100, 0.0064, 0],
	[0.0086, 0.0128, 0.0086, 1],
	[0.0074, 0.0092, 0.0090, 2],
	[0.0074, 0.0086, 0.0090, 2],
	[0.0104, 0.0078, 0.0108, 3],
]
const TUBER := 0.009            # (the ridge runs on this far behind the last tooth: the second molars are long gone)
# The dental arch, drawn as four straight stretches a side: how far each turns from straight across the face
# (degrees). Central incisor, lateral, canine, then the cheek teeth in one line running back and a little out.
const TURNS := [7.0, 23.0, 47.0, 77.0]
const ARCH_FRONT := 0.071       # (how far forward of the skull's middle the front teeth stand)
const ARCH_MID := 0.028         # (the middle of the horseshoe, this far behind them)
const BELOW := 0.005            # (the necks of the teeth stand this far above the lowest of the skull's underside)
# [side (+1 = the skull's left), place in ROW]: a tooth that fell out long ago, and one snapped off short.
const GONE := [[1, 4]]
const CHIPPED := [-1, 1]


# The upper teeth of one small skull. st = the SurfaceTool of the Den's "tooth" bucket (smooth enamel, PARTS mode
# 10); xf = the skull's place (its face looks along xf's +z, its middle is at xf's origin); s = its scale (1 is
# a skull about 0.2 m across); relief = it has no back (hung on a wall).
#
# (Ted, Nov 30, third time of asking: "The skull-teeth still don't look at all like teeth." They were a straight
# comb of flat slabs hanging in the air under the nose; before that eight pegs; before that fangs on a snout.)
# What they are now:
# - an upper jaw: a horseshoe ridge of bone (the alveolar process) built here, in bone colour, its upper edge
#   sunk into the skull's own lump and its lower edge following a dental arch 7 cm wide; a palate closes it
#   underneath, so nothing hangs in the air and nothing is seen through;
# - eleven teeth rooted IN that ridge (each starts 4 mm up inside the bone): two wide central incisors, two
#   smaller laterals, two longer pointed canines, then premolars and a molar running BACK along the sides.
#   Each is a closed, smooth-shaded crown, thick front to back: the incisors chisels with rounded corners (12
#   triangles), the canines and premolars kites with a bulge toward the lip and a cusp, the molars squat
#   blocks (10 each). One premolar is missing, one incisor snapped, and the last molars are long gone.
# 145 triangles a skull (the Den's budget allows 150): 27 the ridge and palate, 118 the teeth.
static func small(st: SurfaceTool, xf: Transform3D, s: float, relief: bool, bone_st: SurfaceTool = null) -> void:
	var K = load("res://scripts/demon_den.gd")   # (the Den's kit and the skull's own shape: it preloads us)
	var bas := xf.basis.orthonormalized()
	var rad: Vector3 = K.SKULL_RAD
	var mid: Vector3 = K.SKULL_MID
	# the skull's underside at (x, z), from its own shape
	var under := func(x: float, z: float) -> float:
		var lo := -0.2
		var hi := 0.0
		for i in 14:
			var y := (lo + hi) * 0.5
			var q := (Vector3(x, y, z) - mid) / rad
			if q.length() < K._skull_k(q.normalized(), relief):
				hi = y
			else:
				lo = y
		return hi
	# how low the bone hangs between the two sides of the arch (the lump's jaw is a mound under the face)
	var lowest := 0.0
	for z: float in [0.03, 0.04, 0.05, 0.06]:
		for x: float in [-0.012, 0.0, 0.012]:
			lowest = minf(lowest, float(under.call(x, z)))
	var neck_y := lowest + BELOW
	# the arch, as stations where one tooth meets the next: the midline, then three a side, then the far end
	var side_pts := [Vector3(0.0, neck_y, ARCH_FRONT)]
	var back := TUBER
	for i in range(3, ROW.size()):
		back += float(ROW[i][0])
	for i in 4:
		var ln: float = back if i == 3 else float(ROW[i][0])
		var turn := deg_to_rad(float(TURNS[i]))
		side_pts.append((side_pts[i] as Vector3) + Vector3(cos(turn), 0.0, -sin(turn)) * ln)
	var stations := []   # from the skull's right end, round the front, to its left end
	for i in range(4, 0, -1):
		var p: Vector3 = side_pts[i]
		stations.append(Vector3(-p.x, p.y, p.z))
	for p: Vector3 in side_pts:
		stations.append(p)
	var heart := Vector3(0.0, neck_y, ARCH_FRONT - ARCH_MID)
	var outs := []   # each stretch's own outward direction
	for i in 8:
		var a: Vector3 = stations[i]
		var b: Vector3 = stations[i + 1]
		var o := Vector3(b.z - a.z, 0.0, a.x - b.x).normalized()
		if o.dot((a + b) * 0.5 - heart) < 0.0:
			o = -o
		outs.append(o)

	# ---- the ridge of bone and the palate
	var bone: Color = K.BONE
	var rim := []
	var top := []
	for i in 9:
		var o: Vector3 = ((outs[maxi(i - 1, 0)] as Vector3) + (outs[mini(i, 7)] as Vector3)).normalized()
		var r: Vector3 = (stations[i] as Vector3) + o * 0.0022
		rim.append(r)
		var q := r + Vector3(0.0, 0.016, 0.0) - o * 0.008
		var d := ((q - mid) / rad).normalized()
		top.append(d * rad * (K._skull_k(d, relief) * 0.84) + mid)
	# (the ridge is bone, so it goes in the skull's own matt bone surface when the caller hands it over: in the
	# enamel it shone)
	var ridge: SurfaceTool = bone_st if bone_st != null else st
	var put := func(a: Vector3, b: Vector3, c: Vector3, out: Vector3, ca: Color, cb: Color, cc: Color, va: float, vb: float, vc: float) -> void:
		K._t(ridge, xf * (a * s), xf * (b * s), xf * (c * s), ca, bas * out, Vector2(0.0, va), Vector2(0.0, vb), Vector2(0.0, vc), cb, cc)
	var rim_col := bone.darkened(0.2)
	var top_col := bone.darkened(0.12)
	var roof_col := bone.darkened(0.35)
	K._grp(ridge)
	for i in 8:
		var o: Vector3 = outs[i]
		put.call(rim[i], rim[i + 1], top[i + 1], o, rim_col, rim_col, top_col, 0.3, 0.3, 0.5)
		put.call(rim[i], top[i + 1], top[i], o, rim_col, top_col, top_col, 0.3, 0.5, 0.5)
	# (the back of it, between the two ends)
	put.call(rim[8], rim[0], top[0], Vector3.FORWARD, rim_col, rim_col, top_col, 0.3, 0.3, 0.5)
	put.call(rim[8], top[0], top[8], Vector3.FORWARD, rim_col, top_col, top_col, 0.3, 0.5, 0.5)
	var roof := Vector3(0.0, lowest - 0.001, ARCH_FRONT - ARCH_MID)
	for i in 9:
		put.call(rim[i], rim[(i + 1) % 9], roof, Vector3.DOWN, rim_col, rim_col, roof_col, 0.3, 0.3, 0.2)

	# ---- the teeth
	for side: int in [-1, 1]:
		var seg_far: float = 0.0
		for i in range(3, ROW.size()):
			seg_far += float(ROW[i][0])
		seg_far += TUBER
		var along := 0.0
		for i in ROW.size():
			var spec: Array = ROW[i]
			var seg := mini(i, 3)
			var a: Vector3 = stations[4 + side * seg]
			var b: Vector3 = stations[4 + side * (seg + 1)]
			var o: Vector3 = outs[(4 + seg) if side > 0 else (3 - seg)]
			var f0 := 0.0
			var f1 := 1.0
			if i >= 3:
				f0 = along / seg_far
				along += float(spec[0])
				f1 = along / seg_far
			if [side, i] in GONE:
				continue
			var c := a.lerp(b, (f0 + f1) * 0.5)
			var t := (b - a).normalized()
			var half := a.distance_to(b) * (f1 - f0) * 0.49
			var seed := i * 2.3 + side * 0.9
			var ln: float = float(spec[1]) * (1.0 + 0.07 * sin(seed * 3.1))
			var th: float = spec[2]
			var kind: int = spec[3]
			var chip := side == int(CHIPPED[0]) and i == int(CHIPPED[1])
			if chip:
				ln *= 0.72
			var lean: float = [0.16, 0.1, 0.04, 0.02][kind]
			var ax := (Vector3.DOWN + (o if kind >= 2 else (o * 0.3 + Vector3.BACK * 0.7).normalized()) * lean).normalized()   # (the front teeth lean forward, not apart)
			var nc := c - ax * 0.004
			var tip := c + ax * ln
			var pts := []     # the crown's corners; `vs` = how far down the tooth each is (0 root, 1 tip: the stain)
			var vs := []
			var tris := []
			var quads := []
			if kind == 0:
				# a chisel: a broad face to the lip with its two lower corners rounded off, narrower at the neck, and
				# the back of it sloping away to the thin biting edge
				pts = [nc - t * half * 0.8 + o * th * 0.42, nc + t * half * 0.8 + o * th * 0.42, nc + t * half * 0.66 - o * th * 0.5, nc - t * half * 0.66 - o * th * 0.5,
						c + ax * ln * 0.78 - t * half + o * 0.0019, c + ax * ln * 0.78 + t * half + o * 0.0019,
						tip - t * half * 0.6 + o * 0.0019, tip + t * half * 0.6 + o * 0.0019, c + ax * ln * 0.9 - o * 0.001]
				vs = [0.1, 0.1, 0.1, 0.1, 0.8, 0.8, 1.0, 1.0, 0.9]
				if chip:   # (snapped off on a slant)
					pts[5] = (pts[5] as Vector3) - ax * ln * 0.3
					pts[7] = (pts[7] as Vector3) - ax * ln * 0.24
				tris = [[0, 1, 5], [0, 5, 4], [4, 5, 7], [4, 7, 6], [3, 0, 4], [3, 4, 8], [1, 2, 5], [2, 8, 5], [3, 2, 8], [4, 6, 8], [6, 7, 8], [7, 5, 8]]
			else:
				if kind == 3:
					# a squat block, its biting face a saddle (two corners high, two low)
					pts = [nc - t * half * 0.94 + o * th * 0.46, nc + t * half * 0.94 + o * th * 0.46, nc + t * half * 0.94 - o * th * 0.5, nc - t * half * 0.94 - o * th * 0.5,
							tip - t * half * 0.9 + o * th * 0.4, tip - ax * ln * 0.14 + t * half * 0.9 + o * th * 0.4, tip + t * half * 0.86 - o * th * 0.4, tip - ax * ln * 0.14 - t * half * 0.86 - o * th * 0.4]
					tris = [[4, 5, 6], [4, 6, 7]]
				else:
					# a kite: shoulders either side, a bulge toward the lip running down to the cusp
					var sh: float = 0.6 if kind == 1 else 0.7
					var cusp: float = 0.14 if kind == 1 else 0.26
					pts = [nc - t * half * 0.92 + o * th * 0.2, nc + o * th * 0.5, nc + t * half * 0.92 + o * th * 0.2, nc - o * th * 0.5,
							c + ax * ln * sh - t * half + o * th * 0.16, tip + o * th * cusp, c + ax * ln * sh + t * half + o * th * 0.16, c + ax * ln * 0.9 - o * th * 0.3]
					tris = [[4, 5, 7], [5, 6, 7]]
				vs = [0.1, 0.1, 0.1, 0.1, 1.0, 1.0, 1.0, 1.0]
				quads = [[0, 1, 5, 4], [1, 2, 6, 5], [2, 3, 7, 6], [3, 0, 4, 7]]
			var heart_t := Vector3.ZERO
			for q: Vector3 in pts:
				heart_t += q / pts.size()
			for qd: Array in quads:   # (fold each side the way that bulges)
				var qa: Vector3 = pts[qd[0]]
				var qb: Vector3 = pts[qd[1]]
				var qc: Vector3 = pts[qd[2]]
				var n := (qb - qa).cross(qc - qa)
				if n.dot((qa + qb + qc) / 3.0 - heart_t) < 0.0:
					n = -n
				if ((pts[qd[3]] as Vector3) - qa).dot(n) <= 0.0:
					tris.append([qd[0], qd[1], qd[2]])
					tris.append([qd[0], qd[2], qd[3]])
				else:
					tris.append([qd[0], qd[1], qd[3]])
					tris.append([qd[1], qd[2], qd[3]])
			var tip_col := Color(0.93, 0.9, 0.78).lerp(Color(0.84, 0.77, 0.58), 0.3 + 0.3 * sin(seed * 5.7))
			var root_col := tip_col.lerp(Color(0.8, 0.7, 0.5), 0.5)
			K._grp(st)
			for tr: Array in tris:
				var qa: Vector3 = pts[tr[0]]
				var qb: Vector3 = pts[tr[1]]
				var qc: Vector3 = pts[tr[2]]
				var va: float = vs[tr[0]]
				var vb: float = vs[tr[1]]
				var vc: float = vs[tr[2]]
				K._t(st, xf * (qa * s), xf * (qb * s), xf * (qc * s), root_col.lerp(tip_col, va), bas * ((qa + qb + qc) / 3.0 - heart_t),
						Vector2(int(tr[0]) * 0.13, va), Vector2(int(tr[1]) * 0.13, vb), Vector2(int(tr[2]) * 0.13, vc), root_col.lerp(tip_col, vb), root_col.lerp(tip_col, vc))
