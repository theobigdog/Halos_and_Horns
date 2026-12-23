# The Lantern Ghost's head (Dec 9, from Ted's picture tools/previews/concepts/dec9/ghost.png: a hooded spectre with
# glowing eyes, chains, a lantern, wisps), its crown and the one shader every part of it is painted with. An ORIGINAL
# design in our tall, stylized style, kept clearly apart from the Air Elemental (a dark violet smoke wraith with a
# muscled body and ram's horns): this one is cold cyan-white and see-through, and all you see of its face is darkness.
#   - a deep, worn hood of slate-teal cloth with a soft point that flops back: ONE closed surface whose front dives in
#     on itself into a deep pocket (the face opening's rolled lip, the dark lining, and the pocket's back wall), so the
#     face is nothing but darkness with two slanted glowing eyes (a slow blink now and then) and a wide, jagged glowing
#     grin in it (it stretches into a silent cackle as mouth_rig.gd opens it: the grin is painted, no jaw); the lip of
#     the hood is lit faintly from inside;
#   - its crown (ghost_flames): two tongues of cold ghost-fire rising off the hood like horns, curling back at the tips,
#     flickering (see-through, the same spectral paint as its body).
# Model space at rest (tall_kit.gd: KayKit units, +Z its front, +X its left), skinned by the Bag. One shader (SHADER)
# paints everything from the rest position (CUSTOM0.xyz), part id (CUSTOM0.w), COLOR and the UVs; it is compiled three
# ways: opaque (cloth, iron, glass), SPECTRAL (the see-through ghost flesh, wisps and ghost-fire: blend_mix, no depth
# writes, casts no shadow) and HANG (the lantern swinging from its pivot by gravity, glass_saint.gd's way).
# Colours are written as seen and turned linear once; the noise is an integer hash (never the sin hash).
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")

# Colours as seen (the shader turns them linear). "skin" is the ghost's own glow (a picked skin colour replaces it).
const PALETTE := {
	"skin": "#79e6ff",
	"cloth": "#7a8f97", "cloth_dark": "#34434a", "cloth_edge": "#a9c1c7",
	"void": "#020407", "eye": "#86f4ff", "eye_hot": "#f4ffff",
	"rune": "#a6f6ff",
	"iron": "#4a5258", "iron_dark": "#15191c", "frost": "#c8f3ff",
	"glass": "#4fd8f5", "flame": "#eaffff",
}

# Part ids (CUSTOM0.w)
const P_FLESH := 0.0   # the see-through ghost flesh (SPECTRAL)
const P_CLOTH := 1.0   # hood, cowl, shroud: COLOR.r how far into the hood's dark pocket, COLOR.b 1 in a rune band;
					   # UV2 (along the hem in metres, height above the hem's line in metres; y < 0 = no hem)
const P_IRON := 2.0    # chains, shackles, the lantern's frame (COLOR.r a shade)
const P_GLASS := 3.0   # a lantern pane (UV 0..1 over it), the ghost-flame inside showing through it
const P_WISP := 4.0    # a spectral wisp (SPECTRAL): UV2 (along 0..1 from its root, across -1..1), COLOR.a a seed
const P_FLAME := 5.0   # a ghost-fire tongue of the crown (SPECTRAL): UV2 as a wisp

# ---------------- the hood (a surface of directions round HC) ----------------
const HC := Vector3(0.0, 2.112, -0.014)
const HR := Vector3(0.142, 0.165, 0.172)
const FLOOR_Z := 0.086                  # the pocket's back wall: this far in front of HC (its middle a little nearer)
const TIP_DIR := Vector3(-0.2, 0.6, -0.78)   # the hood's point, flopping back and a little to its right
const OPEN_LO := -0.5                   # the face opening's bottom and top (elevation, radians from HC)
const OPEN_HI := 0.74
const OPEN_W := 0.88                    # its half width (azimuth, radians) at its widest

# ---------------- the face in the dark (on the pocket's back wall; x, y from HC) ----------------
const EYE := Vector2(0.034, 0.012)
const EYE_L := 0.025                    # an eye's half length, half height
const EYE_H := 0.0105
const EYE_TILT := 0.36                  # the inner end lower (a scowl; the grin makes it goofy)
const GRIN_Y := -0.035
const GRIN_W := 0.056

static var _cache := {}


# ---------------- the contract ----------------

static func add(sk: Skeleton3D, mat: ShaderMaterial) -> void:
	K.put(sk, "Ghost_Hood", hood_mesh(), mat)


# Points over the hood's crown, in the head bone's space (horns and halos sit on these).
static func hull() -> PackedVector3Array:
	if _cache.has("hull"):
		return _cache["hull"]
	var out := PackedVector3Array()
	var to_bone := K.space("head")
	for i in 13:
		var th := PI * (0.45 + 0.55 * float(i) / 12.0)
		for j in 24:
			var ph := TAU * float(j) / 24.0
			var d := _dir(th, ph)
			out.append(to_bone * (HC + _outer(d, false)))
	_cache["hull"] = out
	return out


# The hood with its slumped point too, for a crown that lies on it (Characters.crown_hull).
static func worn_hull() -> PackedVector3Array:
	var out := PackedVector3Array()
	var to_bone := K.space("head")
	for i in 24:
		for j in 48:
			out.append(to_bone * (HC + _outer(_dir(PI * lerpf(0.45, 1.0, i / 23.0), TAU * j / 48.0))))
	return out


# ---------------- small tools ----------------

static func g(x: float, s: float) -> float:
	return exp(-(x / s) * (x / s))


static func _dir(th: float, ph: float) -> Vector3:
	return Vector3(sin(th) * sin(ph), -cos(th), sin(th) * cos(ph))


# n + 1 values from lo to hi, spaced 1 / dens(value) apart (closer where dens is bigger).
static func spread(n: int, lo: float, hi: float, dens: Callable) -> Array:
	var steps := 600
	var cum := [0.0]
	for k in steps:
		cum.append(float(cum[k]) + float(dens.call(lerpf(lo, hi, (k + 0.5) / steps))))
	var total: float = cum[steps]
	var out := []
	var kk := 0
	for i in n + 1:
		var want := total * i / n
		while kk < steps - 1 and float(cum[kk + 1]) < want:
			kk += 1
		var f := clampf((want - float(cum[kk])) / maxf(float(cum[kk + 1]) - float(cum[kk]), 1e-9), 0.0, 1.0)
		out.append(lerpf(lo, hi, (kk + f) / steps))
	return out


# A flat ribbon along `path` (a closed flattened tube: across `acr`, its face `nrm`), half width hw(t), thickness th(t),
# t 0..1 along. UV2 = (along 0..1, across -1..1); COLOR.a its seed.
static func ribbon(b, path: Array, acr: Array, nrm: Array, hw: Callable, th: Callable, seed: float, part := P_WISP, sides := 6) -> void:
	var cnt := path.size()
	var rings := []
	for i in cnt:
		var t := float(i) / (cnt - 1)
		var w: float = hw.call(t)
		var h: float = th.call(t)
		var ring := []
		for j in sides:
			var a := TAU * j / sides
			ring.append((path[i] as Vector3) + (acr[i] as Vector3) * cos(a) * w + (nrm[i] as Vector3) * sin(a) * h)
		rings.append(ring)
	b.group()
	b.paint(Color(0, 0, 0, seed), part)
	var base: int = b.v.size()
	b.tube(rings, false)
	for i in cnt:
		for j in sides:
			b.uv2[base + i * sides + j] = Vector2(float(i) / (cnt - 1), cos(TAU * j / sides))


# A ribbon through the points (a spline of n), its face turned by twist(t) about the path.
static func ribbon_free(b, pts: Array, up0: Vector3, n: int, hw: Callable, th: Callable, twist: Callable, seed: float, part := P_WISP, sides := 6) -> void:
	var path := K.spline(pts, n)
	var fr := K.frames(path, up0)
	var acr := []
	var nrm := []
	for i in path.size():
		var t := float(i) / (path.size() - 1)
		var tw: float = twist.call(t)
		var sd: Vector3 = fr[i][0]
		var up: Vector3 = fr[i][1]
		acr.append(sd * cos(tw) + up * sin(tw))
		nrm.append(up * cos(tw) - sd * sin(tw))
	ribbon(b, path, acr, nrm, hw, th, seed, part, sides)


# ---------------- the hood ----------------

# The face opening's half width (azimuth) at elevation el: rounded at the chin, a pointed arch at the top.
static func open_w(el: float) -> float:
	if el <= OPEN_LO or el >= OPEN_HI:
		return -0.3
	var t := (el - OPEN_LO) / (OPEN_HI - OPEN_LO)
	return OPEN_W * sqrt(smoothstep(0.0, 0.3, t)) * (1.0 - pow(smoothstep(0.42, 1.0, t), 1.5)) - 0.0001


# How far inside the face opening the direction d is (radians; < 0 outside).
static func _inside(d: Vector3) -> float:
	var el := asin(clampf(d.y, -1.0, 1.0))
	var az := atan2(d.x, d.z)
	return open_w(el) - absf(az)


# The hood's outer surface the way d points (unit), from HC. tip: with its floppy point.
static func _outer(d: Vector3, tip := true) -> Vector3:
	var p := d * HR
	# below the face it hangs out into a soft bell resting toward the shoulders (the cowl carries on from its edge, the
	# two one garment), then tucks in under itself (hidden in the cowl)
	var bell := smoothstep(-0.15, -0.74, d.y)
	var tuck := smoothstep(-0.8, -0.97, d.y)
	var wide := 1.0 + 0.8 * bell - 1.1 * tuck
	p.x *= wide
	p.z *= wide
	p.y -= 0.03 * bell
	# a little fuller at the back of the skull, and the brow over the opening reaching forward (a deep hood)
	p.z *= 1.0 + 0.06 * smoothstep(0.0, -0.8, d.z) * smoothstep(-0.5, 0.3, d.y)
	p.z += 0.03 * smoothstep(0.0, 0.8, d.z) * smoothstep(-0.35, 0.45, d.y)
	p.x *= 1.0 + 0.04 * smoothstep(0.2, 0.9, d.z) * g(d.y - 0.1, 0.5)
	var ins := _inside(d)
	# soft folds: falling from the crown round the back and sides, deepest where the cloth hangs in the bell; creases
	# running back from the opening's sides (none on the lip itself)
	var az := atan2(d.x, d.z)
	var away := 1.0 - smoothstep(-0.45, -0.1, ins)
	var fall := sin(az * 7.0 + 1.3 + 2.2 * d.y) + 0.45 * sin(az * 12.0 - 3.1 * d.y + 0.4)
	var crease := sin(d.y * 11.0 + absf(az) * 3.0) * smoothstep(0.3, 1.2, absf(az)) * smoothstep(-0.6, 0.1, d.y) * (1.0 - bell)
	var f := (0.006 + 0.013 * bell) * fall * (0.4 + 0.6 * smoothstep(0.2, -0.6, d.y)) + 0.005 * crease
	p += Vector3(d.x, 0.0, d.z).normalized() * f * away * (1.0 - tuck) if Vector2(d.x, d.z).length() > 1e-4 else Vector3.ZERO
	# its rolled lip round the face opening: a fat roll of the cloth turned back on itself
	p *= 1.0 + 0.075 * g(ins + 0.045, 0.05) * smoothstep(-0.2, 0.3, d.z)
	if tip:
		# the point: drawn up and back into a soft sack that slumps over backward and down
		var k := pow(maxf(d.dot(TIP_DIR.normalized()), 0.0), 6.0)
		p += TIP_DIR.normalized() * 0.11 * k + Vector3(-0.02, -0.15, -0.02) * k * k
	return p


# The hood the way d points: the outer surface, diving in through the opening to the pocket's back wall. `ins`: how far
# inside the face opening d is (radians; < 0 outside). [point, how far into the pocket (0 outside .. 1 on its back wall)]
static func _hood(d: Vector3, ins: float) -> Array:
	var outer := _outer(d)
	var m := smoothstep(0.0, 0.16, ins)
	if m <= 0.0:
		return [outer, 0.0]
	# the back wall: a shallow dome (the face's middle a little nearer), met along the ray that way
	var dz := maxf(d.z, 0.35)
	var wall := (FLOOR_Z + 0.016 * g(d.x, 0.45) * g(d.y - 0.05, 0.5)) / dz
	var inner := d * wall
	var t := m * m * (3.0 - 2.0 * m)
	return [outer.lerp(inner, t), m]


# The hood is laid out round the face opening (so its rows follow the opening's lip, with no stairs): directions by
# psi, the angle from FWD (the opening's middle, tilted up a little), and chi round it (0 its left, PI / 2 up).
const FWD_TILT := 0.12

static func _pdir(psi: float, chi: float) -> Vector3:
	var f := Vector3(0.0, sin(FWD_TILT), cos(FWD_TILT))
	var y := Vector3(0.0, cos(FWD_TILT), -sin(FWD_TILT))
	return f * cos(psi) + (Vector3.RIGHT * cos(chi) + y * sin(chi)) * sin(psi)


# The opening's edge that way round (psi where _inside comes to 0).
static func _psi_open(chi: float) -> float:
	var lo := 0.0
	var hi := 1.7
	for i in 30:
		var mid := (lo + hi) * 0.5
		if _inside(_pdir(mid, chi)) > 0.0:
			lo = mid
		else:
			hi = mid
	return (lo + hi) * 0.5


static func hood_mesh() -> ArrayMesh:
	if _cache.has("hood"):
		return _cache["hood"]
	var b := K.Bag.new()
	# (the head turns it; its bell, resting toward the shoulders, eases onto the chest with the cowl it runs into)
	b.use(func(p: Vector3) -> Dictionary:
		var t := smoothstep(1.965, 2.055, p.y)
		if t >= 1.0:
			return {"head": 1.0}
		return {"head": maxf(t, 0.001), "chest": 1.0 - t})
	var n := 96
	var n_in := 18
	var n_out := 44
	var base: int = b.v.size()
	b.group()
	var rows := n_in + n_out + 1
	var pos := []
	for j in n:
		pos.append(_psi_open(TAU * j / n))
	for i in rows:
		for j in n:
			var chi := TAU * j / n
			var po: float = pos[j]
			var psi: float
			var ins: float
			if i <= n_in:
				var u := float(i) / n_in
				var rho := 1.0 - pow(1.0 - u, 1.6)
				psi = rho * po
				ins = (1.0 - rho) * po
			else:
				var w := float(i - n_in) / n_out
				psi = po + (PI - po) * pow(w, 1.45)
				ins = -(psi - po)
			var d := _pdir(psi, chi)
			var h := _hood(d, ins)
			b.paint(Color(float(h[1]), 0, 0, 1), P_CLOTH)
			b.add(HC + (h[0] as Vector3), Vector2(ins, 0.0), Vector2(0.0, -1.0))
	# ONE winding for the whole sheet (read off a quad well outside the pocket): the surface folds in through the
	# opening, and wound the same its outside carries on round the fold as the pocket's inside
	var i0 := n_in + n_out / 2
	var qa := base + i0 * n
	var qb := base + i0 * n + 1
	var qc := base + (i0 + 1) * n + 1
	var flip := (b.v[qb] - b.v[qa]).cross(b.v[qc] - b.v[qa]).dot(b.v[qa] - HC) > 0.0
	for i in rows - 1:
		for j in n:
			var j2 := (j + 1) % n
			var a := base + i * n + j
			var bb := base + i * n + j2
			var c := base + (i + 1) * n + j2
			var dd := base + (i + 1) * n + j
			if flip:
				b.idx.append_array([a, c, bb, a, dd, c])
			else:
				b.idx.append_array([a, bb, c, a, c, dd])
	_cache["hood"] = b.commit()
	return _cache["hood"]


# ---------------- the crown: ghost-flame horns ----------------

static func crown(hull_pts: PackedVector3Array, mat: Material) -> Node3D:
	var n := Node3D.new()
	n.name = "GhostFlames"
	var mi := MeshInstance3D.new()
	mi.name = "Flames"
	mi.mesh = crown_mesh()
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var own := hull()
	var top0 := -INF
	var hs0 := 0.0
	for p in own:
		top0 = maxf(top0, p.y)
		hs0 = maxf(hs0, absf(p.x))
	var top := -INF
	var hs := 0.0
	for p in hull_pts:
		top = maxf(top, p.y)
		hs = maxf(hs, absf(p.x))
	var k := hs / hs0 if hs0 > 0.0 and hs > 0.0 else 1.0
	mi.scale = Vector3.ONE * k
	mi.position = Vector3(0, top - top0 * k, 0) if top > -INF else Vector3.ZERO
	n.add_child(mi)
	return n


static func crown_mesh() -> ArrayMesh:
	if _cache.has("crown"):
		return _cache["crown"]
	var b := K.Bag.new()
	b.use(K.HEAD)
	var to_bone := K.space("head")
	var rng := RandomNumberGenerator.new()
	rng.seed = 90417
	for s: float in [-1.0, 1.0]:
		var root_d := Vector3(0.6 * s, 0.72, 0.12).normalized()
		var root := HC + _outer(root_d, false) * 0.9
		# the main tongue: out and up off the hood like a horn, its tip curling back
		var pts := [root, root + Vector3(0.03 * s, 0.02, 0.0), root + Vector3(0.075 * s, 0.05, -0.01), root + Vector3(0.12 * s, 0.1, -0.02),
				root + Vector3(0.14 * s, 0.17, -0.035), root + Vector3(0.13 * s, 0.235, -0.05), root + Vector3(0.1 * s, 0.28, -0.07),
				root + Vector3(0.075 * s, 0.3, -0.085)]
		_tongue(b, pts, 0.038, 1.6 * s, rng.randf(), to_bone)
		# a smaller one licking out off its outside, and one up off its back
		var p2 := [root + Vector3(0.06 * s, 0.04, -0.01), root + Vector3(0.12 * s, 0.065, -0.015), root + Vector3(0.175 * s, 0.105, -0.02),
				root + Vector3(0.2 * s, 0.155, -0.03), root + Vector3(0.205 * s, 0.18, -0.04)]
		_tongue(b, p2, 0.02, -1.4 * s, rng.randf(), to_bone)
		var p3 := [root + Vector3(0.015 * s, 0.02, -0.02), root + Vector3(0.04 * s, 0.075, -0.05), root + Vector3(0.06 * s, 0.13, -0.075),
				root + Vector3(0.06 * s, 0.175, -0.1)]
		_tongue(b, p3, 0.018, 0.9 * s, rng.randf(), to_bone)
	_cache["crown"] = b.commit_rigid()
	return _cache["crown"]


# One flame tongue: a flattened tube swelling a little above its root and thinning to a point, twisting as it rises.
static func _tongue(b, pts: Array, r: float, twist: float, seed: float, to_bone: Transform3D) -> void:
	var path := K.spline(pts, 26)
	var bone_path := []
	for p in path:
		bone_path.append(to_bone * (p as Vector3))
	var fr := K.frames(bone_path, to_bone.basis * Vector3(0, 0, 1))
	var acr := []
	var nrm := []
	for i in bone_path.size():
		var t := float(i) / (bone_path.size() - 1)
		var tw := twist * t
		var sd: Vector3 = fr[i][0]
		var up: Vector3 = fr[i][1]
		acr.append(sd * cos(tw) + up * sin(tw))
		nrm.append(up * cos(tw) - sd * sin(tw))
	ribbon(b, bone_path, acr, nrm, func(t: float) -> float: return r * (0.75 + 0.5 * sin(PI * minf(t * 1.6, 1.0))) * pow(1.0 - t, 0.9) + 0.0008,
			func(t: float) -> float: return r * 0.55 * pow(1.0 - t, 0.8) + 0.0006, seed, P_FLAME, 8)


# ---------------- the materials ----------------

static func _params(skin_hex: String) -> Dictionary:
	var params := {}
	for k in PALETTE:
		params[k + "_col"] = Color(PALETTE[k])
	if skin_hex != "":
		params["skin_col"] = Color(skin_hex)
	return params


# Cloth, iron, glass: opaque, two-sided (the hood's lining, the cloth's undersides).
static func material(skin_hex := "") -> ShaderMaterial:
	return K.material("lantern_ghost", "shader_type spatial;\nrender_mode diffuse_burley, cull_disabled;\n" + _code(), _params(skin_hex))


# The see-through ghost flesh, its wisps and the crown's ghost-fire.
static func spectral(skin_hex := "") -> ShaderMaterial:
	return K.material("lantern_ghost_spectral", "shader_type spatial;\n#define SPECTRAL\nrender_mode blend_mix, cull_back, depth_draw_opaque, diffuse_burley;\n" + _code(), _params(skin_hex))


# Cloth that tears away into rags, fading to the ghost's glow at their ends (the shroud's strips, the cloak): drawn
# see-through, its solid parts still writing depth.
static func rag(skin_hex := "") -> ShaderMaterial:
	return K.material("lantern_ghost_rag", "shader_type spatial;\n#define RAG\nrender_mode blend_mix, depth_prepass_alpha, cull_disabled, diffuse_burley;\n" + _code(), _params(skin_hex))


# The lantern: hung from `pivot` by gravity and swinging (HANG).
static func hang_material(skin_hex: String, pivot: Vector3, out_dir: Vector3, phase: float) -> ShaderMaterial:
	var params := _params(skin_hex)
	params["pivot"] = pivot
	params["out_dir"] = out_dir
	params["phase"] = phase
	return K.material("lantern_ghost_hang", "shader_type spatial;\n#define HANG\nrender_mode diffuse_burley, cull_disabled;\n" + _code(), params)


# A material of one body's own, the same shader and values (its grin opens with its own mouth alone).
static func own(shared: ShaderMaterial) -> ShaderMaterial:
	var o := ShaderMaterial.new()
	o.shader = shared.shader
	for u in shared.shader.get_shader_uniform_list():
		o.set_shader_parameter(u["name"], shared.get_shader_parameter(u["name"]))
	return o


static func _v3(v: Vector3) -> String:
	return "vec3(%.5f, %.5f, %.5f)" % [v.x, v.y, v.z]


static func _code() -> String:
	if _cache.has("code"):
		return _cache["code"]
	var code := SHADER.replace("$HC", _v3(HC)).replace("$EYE_X", "%.5f" % EYE.x).replace("$EYE_Y", "%.5f" % EYE.y) \
			.replace("$EYE_L", "%.5f" % EYE_L).replace("$EYE_H", "%.5f" % EYE_H).replace("$EYE_TILT", "%.5f" % EYE_TILT) \
			.replace("$GRIN_Y", "%.5f" % GRIN_Y).replace("$GRIN_W", "%.5f" % GRIN_W) \
			.replace("$OPEN_LO", "%.5f" % OPEN_LO).replace("$OPEN_HI", "%.5f" % OPEN_HI).replace("$OPEN_W", "%.5f" % OPEN_W)
	_cache["code"] = code
	return code


const NOISE := """
uint ih(uint x) { x ^= x >> 16u; x *= 2146121005u; x ^= x >> 15u; x *= 2221713035u; x ^= x >> 16u; return x; }
float h2(vec2 p) {
	ivec2 c = ivec2(floor(p));
	uint h = ih(uint(c.x) ^ ih(uint(c.y) + 2654435769u));
	return float(h & 16777215u) / 16777215.0;
}
float n2(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h2(i), h2(i + vec2(1, 0)), f.x), mix(h2(i + vec2(0, 1)), h2(i + vec2(1, 1)), f.x), f.y);
}
float fbm2(vec2 p) { return 0.5 * n2(p) + 0.27 * n2(p * 2.03 + 7.1) + 0.15 * n2(p * 4.11 + 3.3) + 0.08 * n2(p * 8.3 + 1.7); }
vec3 lin(vec3 c) { return pow(max(c, vec3(0.0)), vec3(2.2)); }
// a few twinkling motes in a 3-D lattice (cells of 1 / scale)
float motes(vec3 p, float scale, float speed) {
	vec3 q = p * scale;
	ivec3 c = ivec3(floor(q));
	uint h = ih(uint(c.x) ^ ih(uint(c.y) + 2654435769u) ^ ih(uint(c.z) + 1013904223u));
	float r = float(h & 65535u) / 65535.0;
	if (r < 0.86) { return 0.0; }
	vec3 o = vec3(float((h >> 16u) & 255u), float((h >> 8u) & 255u), float(h & 255u)) / 255.0 * 0.5 + 0.25;
	float d = length(fract(q) - o);
	float tw = 0.5 + 0.5 * sin(TIME * speed + r * 80.0);
	return (1.0 - smoothstep(0.0, 0.16, d)) * tw * tw;
}
"""

const SHADER := """
uniform vec3 skin_col;
uniform vec3 cloth_col; uniform vec3 cloth_dark_col; uniform vec3 cloth_edge_col;
uniform vec3 void_col; uniform vec3 eye_col; uniform vec3 eye_hot_col; uniform vec3 rune_col;
uniform vec3 iron_col; uniform vec3 iron_dark_col; uniform vec3 frost_col;
uniform vec3 glass_col; uniform vec3 flame_col;
uniform float mouth_open = 0.0;   // (0 shut .. 1 its widest: scripts/mouth_rig.gd, on its own copy)
#ifdef HANG
uniform vec3 pivot; uniform vec3 out_dir; uniform float phase;
#endif
varying vec3 rp;
varying float part;
varying vec4 vc;
varying vec2 uvv;
varying vec2 uv2v;
// where its wings pass through its cloak (rest space: |x|, y of the middle, half width, half height)
const vec4 WING_HOLE = vec4(0.15, 1.69, 0.1, 0.085);

const vec3 HC = $HC;
const float EYE_X = $EYE_X;
const float EYE_Y = $EYE_Y;
const float EYE_L = $EYE_L;
const float EYE_H = $EYE_H;
const float EYE_TILT = $EYE_TILT;
const float GRIN_Y = $GRIN_Y;
const float GRIN_W = $GRIN_W;
const float OPEN_LO = $OPEN_LO;
const float OPEN_HI = $OPEN_HI;
const float OPEN_W = $OPEN_W;

// the face opening's half width (azimuth) at elevation el (open_w in the script)
float open_w(float el) {
	if (el <= OPEN_LO || el >= OPEN_HI) { return -0.3; }
	float t = (el - OPEN_LO) / (OPEN_HI - OPEN_LO);
	return OPEN_W * sqrt(smoothstep(0.0, 0.3, t)) * (1.0 - pow(smoothstep(0.42, 1.0, t), 1.5)) - 0.0001;
}
""" + NOISE + """
vec3 rot(vec3 v, vec3 k, float a) {
	return v * cos(a) + cross(k, v) * sin(a) + k * dot(k, v) * (1.0 - cos(a));
}

void vertex() {
	rp = CUSTOM0.xyz;
	part = CUSTOM0.w;
	vc = COLOR;
	uvv = UV;
	uv2v = UV2;
#ifdef RAG
	// a rag's torn end stirs, more toward its tip
	if (UV2.y > -0.5) {
		float lo = 1.0 - smoothstep(0.0, 0.5, UV2.y);
		float sd = UV2.x * 9.0;
		VERTEX += vec3(sin(TIME * 1.7 + sd + UV2.y * 6.0), 0.25 * sin(TIME * 1.1 + sd), cos(TIME * 1.3 + sd * 1.3 + UV2.y * 5.0)) * 0.013 * lo * lo;
	}
#endif
#ifdef SPECTRAL
	// wisps and ghost-fire never hold still: more the further out along them
	if (part > 3.5) {
		float t = uv2v.x;
		float sd = vc.a * 37.0;
		float amp = (part > 4.5 ? 0.02 : 0.014) * t * t;
		VERTEX += vec3(sin(TIME * 2.1 + t * 7.0 + sd), 0.6 * sin(TIME * 1.6 + t * 5.0 + sd * 1.3), cos(TIME * 1.8 + t * 6.0 + sd * 0.7)) * amp;
	}
#endif
#ifdef HANG
	// hung from its pivot the way the world's down is (never in through the body), swaying and twisting a little
	vec3 down = normalize(inverse(mat3(MODEL_MATRIX)) * vec3(0.0, -1.0, 0.0));
	vec3 od = normalize(vec3(out_dir.x, 0.0, out_dir.z));
	float inw = dot(down, od);
	if (inw < 0.0) { down = normalize(down - od * inw * 0.85); }
	vec3 d0 = vec3(0.0, -1.0, 0.0);
	vec3 ax = cross(d0, down);
	float s = length(ax);
	float ang = min(atan(s, dot(d0, down)), 1.0);
	float sw = 0.1 * sin(TIME * 2.1 + phase) + 0.05 * sin(TIME * 3.7 + phase * 1.7);
	float tw = 0.14 * sin(TIME * 1.2 + phase * 0.7);
	vec3 q = VERTEX - pivot;
	vec3 nn = NORMAL;
	q = rot(q, od, sw);
	nn = rot(nn, od, sw);
	q = rot(q, vec3(0.0, 1.0, 0.0), tw);
	nn = rot(nn, vec3(0.0, 1.0, 0.0), tw);
	if (s > 1e-5) {
		q = rot(q, ax / s, ang);
		nn = rot(nn, ax / s, ang);
	}
	VERTEX = pivot + q;
	NORMAL = nn;
#endif
}

// The ribs and breastbone seen glowing faintly through its chest (rest position): 0..1.
float ribs(vec3 p) {
	if (p.y < 1.3 || p.y > 1.71 || abs(p.x) > 0.2) { return 0.0; }
	float ax = abs(p.x);
	float front = smoothstep(-0.03, 0.04, p.z);
	float st = (1.0 - smoothstep(0.008, 0.013, ax)) * smoothstep(1.49, 1.52, p.y) * smoothstep(1.69, 1.66, p.y) * front;
	// five ribs each side, sweeping down and out from the breastbone (behind: nearly level, to the spine)
	float v = (1.662 - p.y - mix(0.25 * ax + 0.3 * ax * ax, 0.55 * ax + 1.3 * ax * ax, front)) / 0.046;
	float k = floor(v + 0.5);
	float line = abs(v - k) * 0.046;
	float band = (1.0 - smoothstep(0.0022, 0.0062, line)) * step(-0.5, k) * step(k, 4.5);
	// the arch under the breastbone opens downward (in front)
	float arch = smoothstep(0.0, 0.014, ax - 0.85 * (1.53 - p.y)) * smoothstep(0.014, 0.024, ax);
	band *= mix(1.0, arch, front);
	band *= smoothstep(0.19, 0.12, ax) * (0.75 + 0.25 * smoothstep(0.08, 0.02, ax));
	// the spine behind
	float sp = (1.0 - smoothstep(0.006, 0.011, ax)) * (1.0 - front) * smoothstep(1.3, 1.36, p.y) * (0.55 + 0.45 * step(0.45, fract(p.y / 0.03)));
	return max(max(st, band), sp) * 0.7;
}

// A rune of the cowl's band (cell coordinates q in -0.5..0.5, kind 0..5): curves and dots only.
float rune(vec2 q, float kind) {
	float d = 1.0;
	if (kind < 1.0) { d = abs(length(q) - 0.27) - 0.055; }
	else if (kind < 2.0) { d = max(length(q) - 0.33, -(length(q - vec2(0.14, 0.05)) - 0.27)); }
	else if (kind < 3.0) { d = min(length(q - vec2(0.0, 0.2)) - 0.1, length(q + vec2(0.0, 0.2)) - 0.1); }
	else if (kind < 4.0) { d = max(abs(q.y - 0.16 * sin(q.x * 9.0)) - 0.055, abs(q.x) - 0.36); }
	else if (kind < 5.0) { d = min(max(abs(length(q) - 0.25) - 0.05, -(q.x + 0.12)), length(q) - 0.07); }
	else { d = min(min(length(q - vec2(0.0, 0.22)) - 0.085, length(q - vec2(-0.2, -0.15)) - 0.085), length(q - vec2(0.2, -0.15)) - 0.085); }
	return 1.0 - smoothstep(-0.02, 0.03, d);
}

void fragment() {
	vec3 sk = skin_col;
	vec3 core = mix(sk, vec3(1.0), 0.68);
	vec3 deep = sk * vec3(0.2, 0.42, 0.56);
#ifdef SPECTRAL
	float fr = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float rim = smoothstep(0.3, 0.95, fr);
	if (part < 0.5) {
		// ghost flesh: a cold glow with mist drifting up through it, its edges bright, ribs showing through
		float m1 = fbm2(vec2(rp.x * 8.0 + rp.z * 6.0, rp.y * 6.0 - TIME * 0.3));
		float m2 = fbm2(vec2(rp.x * 19.0 - rp.z * 15.0 + 4.0, rp.y * 15.0 - TIME * 0.55));
		vec3 rimc = mix(sk, vec3(1.0), 0.35);
		vec3 c = mix(deep, sk, 0.25 + 0.55 * m1);
		c = mix(c, core, 0.2 * smoothstep(0.6, 0.85, m2));
		float bn = ribs(rp);
		c = mix(c, rimc, rim * 0.6);
		c = mix(c, core, bn * 0.6);
		float a = mix(0.3, 0.88, rim) * (0.8 + 0.3 * m2);
		a = max(a, bn * 0.75);
		// the legs thin away into mist from the knees down, their last edge glowing
		float glow_edge = 0.0;
		if (rp.y < 1.0 && abs(rp.x) < 0.33 && abs(rp.x) > 0.02 && rp.y < 0.95) {
			float yy = rp.y + (m2 - 0.5) * 0.16 + (m1 - 0.5) * 0.1;
			float fade = smoothstep(0.26, 0.68, yy);
			glow_edge = (1.0 - smoothstep(0.0, 0.1, abs(yy - 0.36))) * (1.0 - fade * 0.5);
			a *= fade;
		}
		if (a < 0.03) { discard; }
		float mo = motes(rp, 60.0, 3.0);
		ALBEDO = lin(c);
		ROUGHNESS = 0.28;
		SPECULAR = 0.45;
		EMISSION = lin(sk) * (0.2 + 0.3 * m1) + lin(rimc) * rim * 0.45 + lin(core) * (bn * 0.55 + mo * 2.2 + glow_edge * 0.6);
		ALPHA = clamp(a + mo * 0.3, 0.0, 1.0);
	} else {
		// a wisp or a tongue of ghost-fire: brightest at its root and down its middle, blowing apart toward its end
		float t = uv2v.x;
		float ac = uv2v.y;
		float w = fbm2(vec2(t * 4.0 - TIME * (part > 4.5 ? 1.6 : 0.8) + vc.a * 13.0, ac * 1.2 + vc.a * 7.0));
		float tip = 1.0 - smoothstep(0.3, 1.0, t + (w - 0.5) * 0.5);
		float mid = 1.0 - ac * ac;
		float a = tip * (0.35 + 0.6 * mid) * mix(0.75, 1.0, rim);
		float hot = (part > 4.5 ? 1.0 : 0.6) * (1.0 - smoothstep(0.0, 0.55, t)) * mid;
		if (a < 0.03) { discard; }
		vec3 c = mix(sk, core, 0.12 + 0.55 * hot);
		float mo = motes(rp, 80.0, 4.0);
		float fire = part > 4.5 ? 1.0 : 0.0;
		ALBEDO = lin(c);
		ROUGHNESS = 0.4;
		SPECULAR = 0.3;
		EMISSION = lin(sk) * (0.35 + 0.4 * w + fire * (0.4 + 0.5 * w)) + lin(core) * (hot * mix(0.7, 2.2, fire) + mo * 2.0);
		ALPHA = clamp(a, 0.0, 1.0);
	}
#else
	if (part < 1.5) {
		// cloth: worn slate-teal, mottled and faded, a fine weave; the lining in shadow
		float mot = fbm2(vec2(rp.x * 7.0 + rp.z * 5.0, rp.y * 5.0));
		float fine = fbm2(vec2(rp.x * 31.0 - rp.z * 23.0, rp.y * 27.0));
		float wv = n2(vec2((rp.x + rp.z) * 300.0, rp.y * 300.0));
		vec3 c = mix(cloth_dark_col, cloth_col, 0.5 + 0.5 * mot);
		c = mix(c, cloth_edge_col, 0.18 * smoothstep(0.6, 0.85, fine));
		c *= 0.9 + 0.1 * wv;
		// folds hanging down it (a soft shade by long noise)
		float fold = n2(vec2(atan(rp.x, rp.z + 0.01) * 7.0, rp.y * 1.5));
		c *= 0.82 + 0.3 * fold;
		// the hood's seam up the middle of its back, over the top, stitched
		if (uv2v.y < -0.5 && rp.y > 2.08 && rp.z < HC.z + 0.06) {
			float sx = abs(rp.x);
			c *= 0.65 + 0.35 * smoothstep(0.0012, 0.003, sx);
			float st = step(0.5, fract((rp.y - rp.z) / 0.012)) * (1.0 - smoothstep(0.003, 0.0045, abs(sx - 0.0045)));
			c = mix(c, cloth_edge_col, st * 0.5);
		}
		vec3 em = vec3(0.0);
		// the hem: frayed away, the ghost's glow seeping through the tears
		float up = uv2v.y;
		if (up > -0.5) {
			float fray = n2(vec2(uv2v.x * 160.0, 3.0)) * 0.7 + n2(vec2(uv2v.x * 45.0, 9.0)) * 0.5;
			if (up < 0.014 * fray) { discard; }
			float seep = 1.0 - smoothstep(0.0, 0.06, up);
			c = mix(c, cloth_dark_col * 0.7, 0.4 * seep);
			em += lin(sk) * seep * seep * 0.55;
			// a band of glowing signs round the cowl
			if (vc.b > 0.5 && uvv.y > 0.03 && uvv.y < 0.064) {
				float cw = 0.03;
				float cell = floor(uvv.x / cw);
				vec2 q = vec2(fract(uvv.x / cw) - 0.5, (uvv.y - 0.047) / cw);
				float kind = floor(h2(vec2(cell, 17.0)) * 6.0);
				float rr = rune(q, kind) * step(0.18, h2(vec2(cell, 5.0)));
				float fl = 0.75 + 0.25 * sin(TIME * 2.0 + cell * 1.7);
				c = mix(c, rune_col, rr * 0.8);
				em += lin(rune_col) * rr * fl * 0.9;
			}
		}
#ifdef RAG
		// (its inside is seen through the ghost's chest: a paler lining with a little of the glow on it)
		if (!FRONT_FACING) { c = mix(c * 0.7, mix(sk, vec3(1.0), 0.3), 0.3); em += lin(sk) * 0.1; }
#else
		if (!FRONT_FACING) { c *= 0.42; }
#endif
#ifdef RAG
		// a rag: the slate cloth thinning toward its torn end (over COLOR.g metres) into the ghost's own cold glow, then
		// to nothing
		float ra = 1.0;
		if (up > -0.5) {
			float wv2 = n2(vec2(uv2v.x * 37.0, up * 7.0 - TIME * 0.35));
			float fd = smoothstep(0.0, max(vc.g, 0.05), up + (wv2 - 0.5) * 0.1);
			vec3 ghost = mix(sk, vec3(1.0), 0.4);
			c = mix(ghost * 0.85, c, fd);
			em += lin(sk) * (1.0 - fd) * (0.3 + 0.25 * wv2);
			ra = mix(0.08, 1.0, fd * fd * (3.0 - 2.0 * fd));
		}
		// the wings pass through the cloak (no hole): round each, the cloth thins into a cold glow that ripples outward
		if (rp.z < -0.05) {
			vec2 wq = vec2((abs(rp.x) - WING_HOLE.x) / WING_HOLE.z, (rp.y - WING_HOLE.y) / WING_HOLE.w);
			float wd = length(wq);
			float rip = n2(vec2(atan(wq.y, wq.x) * 3.0, wd * 4.0 - TIME * 0.9));
			float wg = 1.0 - smoothstep(0.35, 1.0 + 0.25 * rip, wd);
			if (wg > 0.0) {
				vec3 ghost2 = mix(sk, vec3(1.0), 0.45);
				c = mix(c, ghost2 * 0.9, wg * 0.75);
				float ring = 0.5 + 0.5 * sin(wd * 18.0 - TIME * 2.4);
				em += lin(sk) * wg * (0.45 + 0.35 * ring * (1.0 - wd)) + lin(ghost2) * pow(wg, 3.0) * 0.6;
				ra *= mix(1.0, 0.45, wg * wg);
			}
		}
		ALPHA = ra;
#endif
		// the hood's pocket: darkness, the lip lit faintly from inside, the face's eyes and grin
		float m = 0.0;
		if (vc.r > 0.0) {
			// (from how far inside the opening it was built, UV.x: smooth along the lip's own rows)
			m = smoothstep(0.0, 0.16, uvv.x);
		}
		if (m > 0.0) {
			// the lip: the cloth rolled back on itself, a shade paler on its crest, then into the dark; only a faint cold
			// light deep inside (no bright ring)
			c = mix(c, cloth_edge_col * (0.8 + 0.2 * mot), 0.35 * (1.0 - smoothstep(0.0, 0.1, m)));
			float dk = smoothstep(0.1, 0.5, m);
			c = mix(c, void_col, dk);
			em += lin(sk) * 0.07 * smoothstep(0.3, 0.6, m) * (1.0 - smoothstep(0.7, 0.98, m));
			if (m > 0.6) {
				vec2 f = vec2(rp.x - HC.x, rp.y - HC.y);
				// the eyes: slanted almonds (the inner end lower), a slow blink now and then
				vec2 q = vec2(abs(f.x) - EYE_X, f.y - EYE_Y);
				q = vec2(q.x * cos(EYE_TILT) + q.y * sin(EYE_TILT), -q.x * sin(EYE_TILT) + q.y * cos(EYE_TILT));
				float bt = fract(TIME * 0.19 + 0.13);
				float blink = smoothstep(0.0, 0.012, abs(bt - 0.5)) ;
				q.y /= max(blink, 0.08);
				float R = (EYE_L * EYE_L + EYE_H * EYE_H) / (2.0 * EYE_H);
				float off = R - EYE_H;
				float de = max(length(q - vec2(0.0, -off)) - R, length(q + vec2(0.0, -off)) - R);
				de *= max(blink, 0.08);
				float eye_in = 1.0 - smoothstep(-0.0015, 0.0008, de);
				float eye_hot = 1.0 - smoothstep(-0.008, -0.002, de);
				float halo = exp(-max(de, 0.0) / 0.007) * (1.0 - eye_in);
				// the grin: wide, its corners drawn up, a row of jagged teeth top and bottom; it stretches open
				float x = f.x;
				float xr = clamp(abs(x) / GRIN_W, 0.0, 1.0);
				float lift = 0.019 * xr * xr;
				float yu = GRIN_Y + 0.006 + lift + 0.003 * mouth_open;
				float hgt = (0.017 + 0.02 * mouth_open) * pow(max(1.0 - xr * xr, 0.0), 0.55);
				float yl = yu - hgt - 0.002;
				float in_m = step(abs(x), GRIN_W) * smoothstep(yl - 0.0008, yl + 0.0008, f.y) * smoothstep(yu + 0.0008, yu - 0.0008, f.y);
				float tri = abs(fract(x / 0.0115 + 0.5) - 0.5) * 2.0;           // 0 at a tooth's point, 1 between
				float tri2 = abs(fract(x / 0.0115) - 0.5) * 2.0;                // the lower row out of step
				float toothu = step(yu - f.y, 0.0095 * (1.0 - tri) + 0.0015);
				float toothl = step(f.y - yl, 0.0085 * (1.0 - tri2) + 0.0015);
				float teeth = max(toothu, toothl) * in_m;
				float throat = in_m * (1.0 - teeth);
				float gh = exp(-max(max(f.y - yu, yl - f.y), 0.0) / 0.006) * step(abs(x), GRIN_W + 0.006) * (1.0 - in_m);
				c = mix(c, eye_col, eye_in * 0.6 + teeth * 0.6);
				em += lin(eye_col) * (eye_in * 1.8 + halo * 0.7 + teeth * 1.5 + throat * 0.35 + gh * 0.35) + lin(eye_hot_col) * (eye_hot * 2.6 + teeth * 0.6);
			}
		}
		ALBEDO = lin(c);
		ROUGHNESS = 0.93;
		SPECULAR = 0.18;
		EMISSION = em;
	} else if (part < 2.5) {
		// iron: dark, pitted, a pale ghost-frost blooming over it
		float rs = fbm2(vec2(rp.x * 55.0 + rp.z * 40.0, rp.y * 55.0));
		float fz = fbm2(vec2(rp.x * 23.0 - rp.z * 31.0, rp.y * 19.0 + 4.0));
		vec3 c = mix(iron_dark_col, iron_col, 0.35 + 0.65 * rs) * (0.55 + 0.45 * vc.r);
		float frost = smoothstep(0.5, 0.75, fz);
		c = mix(c, frost_col * 0.8, frost * 0.45);
		ALBEDO = lin(c);
		METALLIC = 0.55 * (1.0 - frost);
		ROUGHNESS = 0.4 + 0.35 * rs + 0.2 * frost;
		SPECULAR = 0.5;
		EMISSION = lin(sk) * 0.05 * frost;
	} else {
		// lantern glass: cold glowing panes, a ghost-flame dancing behind them, the lead frame dark
		vec2 u = uvv;
		float fx = u.x - 0.5;
		float fy = u.y;
		float wob = (n2(vec2(fy * 4.0 - TIME * 3.1, 2.0)) - 0.5) * 0.12 * fy;
		float fw = 0.26 * pow(max(sin(3.1416 * clamp((fy - 0.08) / 0.82, 0.0, 1.0)), 0.0), 0.8) * (1.0 - 0.6 * fy);
		float fl = 1.0 - smoothstep(fw * 0.6, fw, abs(fx - wob));
		float fcore = 1.0 - smoothstep(fw * 0.15, fw * 0.5, abs(fx - wob));
		fcore *= 1.0 - smoothstep(0.35, 0.7, fy);
		float frame = max(smoothstep(0.42, 0.5, abs(u.x - 0.5)), smoothstep(0.42, 0.5, abs(u.y - 0.5)));
		float flick = 0.85 + 0.15 * sin(TIME * 13.0) * sin(TIME * 7.3 + 1.0);
		vec3 c = mix(glass_col * 0.55, flame_col, fl * 0.7);
		c = mix(c, iron_dark_col, frame);
		ALBEDO = lin(c);
		ROUGHNESS = 0.15;
		SPECULAR = 0.6;
		EMISSION = (lin(glass_col) * (0.55 + 0.4 * fl) + lin(flame_col) * (fl * 1.2 + fcore * 2.5)) * flick * (1.0 - frame);
	}
#endif
}
"""
