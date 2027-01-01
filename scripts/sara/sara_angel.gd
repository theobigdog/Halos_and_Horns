# Sara's angel: a fairy-warrior (Ted: "her angel almost looked like it had been crossed with a Fairy at some point";
# "she looks bad-ass and she wears amazing, whimsical items. Each slot does something whimsical, even if barely
# noticeable"). sara_set.gd calls these (has_method first); her face, hair and figure are sara_body.gd's.
#   wings  - two pairs of slender veined membranes instead of feathers, iridescent (the colour turns with the angle
#            you see them at), glowing softly along the veins. A slow shimmer runs out along them; they flutter all
#            the time and faster when she moves (sara_flutter.gd). Their roots sit on her back (measured).
#   crown  - "sara_crown": a fine gold halo with a vine woven round it, leaves and five little flowers; the flowers
#            slowly close and open again, and a glowing mote drifts round the ring with a little tail of sparks.
#   head   - flowers and leaves tucked into her hair tie; they nod, and their hearts glow.
#   upper  - a fitted moss-green bodice laced with gold, a petal peplum, a rose sash knotted at the hip (its tails
#            sway), fitted sleeves with petal caps, gilded leaf pauldrons (a glint runs over them now and then), a
#            leaf bracer on the right forearm and a living vine round the left one whose tendril slowly curls.
#   lower  - a high-low skirt of layered petals over leggings (the hem petals stir), a vine waistband, knee boots
#            laced up the front with leaf cuffs, a little glowing bellflower swinging from each.
# Everything that sits on her is measured from the mesh it sits on (rays and cross-sections of the parts actually
# worn: her own body once it's in, any KayKit body otherwise), in that part's rest pose. Clothing that must bend with
# her is a "shell" (mage.gd: a copy of the part's own triangles, skinned like it, a hair proud of it) drawn by
# CLOTH_SHADER; the skirt is skinned to her hips and thighs; hard pieces ride on a bone.
# Model space: +Z is her front, +Y up, +X her left. KayKit units (2.35 tall; the game scales to 1.7 m).
# No particles, no instance uniforms; every mesh and material is made once and shared (_cache).
extends RefCounted

const M = preload("res://scripts/skin_details/mage.gd")
const FLUTTER = preload("res://scripts/sara/sara_flutter.gd")

static var _cache := {}


# ================================================================ small kit

# A SurfaceTool with the two custom channels every piece here carries:
#   CUSTOM0 = a hinge point (xyz) + a phase (w); CUSTOM1 = the hinge axis (xyz) + how far it turns (w)
# (the shaders swing petals, leaves and tendrils about their own hinges with these)
static func _st() -> SurfaceTool:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_custom_format(0, SurfaceTool.CUSTOM_RGBA_FLOAT)
	st.set_custom_format(1, SurfaceTool.CUSTOM_RGBA_FLOAT)
	return st


# A sheet over a grid: pos(u, v) for u, v in 0..1 (nu x nv quads). att(u, v) -> [uv, colour, c0, c1].
# Normals from the grid itself (flip turns them over); each triangle wound to face its normals.
static func _sheet(st: SurfaceTool, nu: int, nv: int, pos: Callable, att: Callable, flip := false) -> void:
	var P := []
	var A := []
	for i in nu + 1:
		var row := []
		var arow := []
		for j in nv + 1:
			var u := float(i) / nu
			var v := float(j) / nv
			row.append(pos.call(u, v))
			arow.append(att.call(u, v))
		P.append(row)
		A.append(arow)
	var N := []
	for i in nu + 1:
		var row := []
		for j in nv + 1:
			var du: Vector3 = P[mini(i + 1, nu)][j] - P[maxi(i - 1, 0)][j]
			var dv: Vector3 = P[i][mini(j + 1, nv)] - P[i][maxi(j - 1, 0)]
			# (where a row closes to a point, borrow the next row's spread)
			if dv.length() < 1e-6:
				var i2 := i - 1 if i == nu else i + 1
				dv = P[i2][mini(j + 1, nv)] - P[i2][maxi(j - 1, 0)]
			if du.length() < 1e-6:
				var j2 := j - 1 if j == nv else j + 1
				du = P[mini(i + 1, nu)][j2] - P[maxi(i - 1, 0)][j2]
			var n := du.cross(dv)
			n = n.normalized() if n.length() > 1e-12 else Vector3.UP
			row.append(-n if flip else n)
		N.append(row)
	for i in nu:
		for j in nv:
			_tri(st, [P[i][j], P[i + 1][j], P[i + 1][j + 1]], [N[i][j], N[i + 1][j], N[i + 1][j + 1]], [A[i][j], A[i + 1][j], A[i + 1][j + 1]])
			_tri(st, [P[i][j], P[i + 1][j + 1], P[i][j + 1]], [N[i][j], N[i + 1][j + 1], N[i][j + 1]], [A[i][j], A[i + 1][j + 1], A[i][j + 1]])


static func _tri(st: SurfaceTool, p: Array, n: Array, a: Array) -> void:
	var f: Vector3 = (p[1] - p[0]).cross(p[2] - p[0])
	if f.length_squared() < 1e-16:
		return
	var order := [0, 1, 2]
	if f.dot(n[0] + n[1] + n[2]) > 0.0:   # (Godot's front faces wind clockwise)
		order = [0, 2, 1]
	for k in order:
		var at: Array = a[k]
		st.set_uv(at[0])
		st.set_color(at[1])
		st.set_custom(0, at[2])
		st.set_custom(1, at[3])
		if at.size() > 4:   # (skinned: bones and weights)
			st.set_bones(at[4])
			st.set_weights(at[5])
		st.set_normal(n[k])
		st.add_vertex(p[k])


static func _att(uv: Vector2, col: Color, c0 := Color(0, 0, 0, 0), c1 := Color(0, 0, 0, 0)) -> Array:
	return [uv, col, c0, c1]


static func _c(v: Vector3, w: float) -> Color:
	return Color(v.x, v.y, v.z, w)


# A tube along pts with radii (closed ends), every vertex given `att(u, v)`
static func _tube(st: SurfaceTool, pts: Array, radii: Array, sides: int, att: Callable) -> void:
	var n := pts.size()
	var frames := []
	var prev_x := Vector3.ZERO
	for i in n:
		var tg: Vector3 = ((pts[mini(i + 1, n - 1)] as Vector3) - (pts[maxi(i - 1, 0)] as Vector3)).normalized()
		var x := prev_x - tg * prev_x.dot(tg)
		if x.length() < 0.01:
			x = tg.cross(Vector3.UP if absf(tg.y) < 0.9 else Vector3.RIGHT)
		x = x.normalized()
		prev_x = x
		frames.append([x, tg.cross(x)])
	var pos := func(u: float, v: float) -> Vector3:
		var i := clampi(int(roundf(u * (n - 1))), 0, n - 1)
		var a := TAU * v
		var r: float = radii[i]
		if i == 0 or i == n - 1:
			r *= 0.35   # (rounded-off ends)
		return (pts[i] as Vector3) + ((frames[i][0] as Vector3) * cos(a) + (frames[i][1] as Vector3) * sin(a)) * r
	_sheet(st, n - 1, sides, pos, att, true)


# A material for one of the shaders below (made once)
static func _mat(key: String, code: String, params := {}) -> ShaderMaterial:
	var k := "mat_" + key
	if _cache.has(k):
		return _cache[k]
	var sk := "shader_" + code.md5_text()
	if not _cache.has(sk):
		var sh := Shader.new()
		sh.code = code
		_cache[sk] = sh
	var m := ShaderMaterial.new()
	m.shader = _cache[sk]
	for p in params:
		m.set_shader_parameter(p, params[p])
	m.set_meta("key", key)   # (mage.gd's shell() caches the shell mesh per part and material key)
	_cache[k] = m
	return m


static func _mi(parent: Node3D, mesh: Mesh, mat: Material, name := "") -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	if name != "":
		mi.name = name
	mi.mesh = mesh
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_meta("sara_extra", true)
	parent.add_child(mi)
	return mi


# ================================================================ her colours

# sara_set.gd reads this for her base body (sara_body.gd PALETTE's keys). Hair, skin and eyes stay S1's; the plain
# base garments under the outfit are set to the outfit's own colours, so nothing odd shows wherever a shell thins out.
static func palette(_role := "angel") -> Dictionary:
	return {"top": "#3e7a52", "trim": "#d9b45a", "legs": "#2b1d3d", "boots": "#5a3222", "soles": "#2a1812"}


# ================================================================ wings

# The wings' frame (characters.gd `_wings`, character_rig.gd): a "Wings" node holding "L" and "R"; each wing lies in its
# own XY plane reaching out along +X (R) or -X (L); the rig turns them about Y (fold / spread / beat) and Z. Inside
# each: "Upper" and "Lower" (the two membranes, each on its own pivot at the root, which sara_flutter.gd flutters)
# and "Bud" (the gold-green knot they grow from, sitting on her back).
static func wings(_skin := "") -> Node3D:
	var n := Node3D.new()
	n.set_script(FLUTTER)
	n.name = "Wings"
	var mat := _mat("wing", WING_SHADER)
	for side in [-1.0, 1.0]:
		var wing := Node3D.new()
		wing.name = "L" if side < 0 else "R"
		wing.position = Vector3(0.12 * side, 1.12, -0.32)   # (sara_flutter.gd pulls z in to the back actually worn)
		n.add_child(wing)
		for lobe in ["Upper", "Lower"]:
			var piv := Node3D.new()
			piv.name = lobe
			wing.add_child(piv)
			var mi := _mi(piv, _membrane(side, lobe == "Lower"), mat, "Membrane")
			mi.extra_cull_margin = 0.3
		_mi(wing, _bud(side), _mat("crown", CROWN_SHADER), "Bud")
	return n


# One membrane, as one mesh (cached per side). Laid out along an axis from the root: long and slender, narrow at
# the root, widest about two thirds out, a rounded tip, the leading edge straighter than the trailing one; bowed
# back a little through the middle and curling back toward the tip. UV: x = 0 root .. 1 tip, y = 0 trailing ..
# 1 leading edge; COLOR.r = which (0 upper, 1 lower), COLOR.g = side.
static func _membrane(side: float, lower: bool) -> ArrayMesh:
	var key := "membrane_%d_%s" % [int(side), lower]
	if _cache.has(key):
		return _cache[key]
	var ang := -0.92 if lower else 0.66          # the axis's angle from straight out (+ up)
	var length := 0.86 if lower else 1.24
	var w_lead := 0.15 if lower else 0.17        # half widths at the widest
	var w_trail := 0.19 if lower else 0.23
	var bend := -0.05 if lower else 0.07         # the axis curves (toward the leading edge if > 0)
	var d := Vector3(cos(ang), sin(ang), 0.0)
	var p := Vector3(-sin(ang), cos(ang), 0.0)   # toward the leading edge (up-ish for the upper wing)
	if lower:
		p = -p                                    # (the lower wing's leading edge faces down-and-out... its top edge trails)
	var st := _st()
	var pos := func(u: float, v: float) -> Vector3:
		var x := u * length
		# half width: zero at the root, swelling, widest ~0.65, round at the tip
		var prof := pow(sin(PI * pow(u, 0.72)), 0.75) * (1.0 - 0.15 * u)
		var s := v * 2.0 - 1.0
		var w := (w_lead if s > 0.0 else w_trail) * prof
		var q := d * x + p * (s * w + bend * length * sin(PI * u) * 0.5)
		q.z = -0.06 * sin(PI * u) * (1.0 - s * s * 0.6) - 0.07 * u * u   # bowed back, the tip curling back
		q.x *= side
		return q + Vector3(0.0, 0.0, -0.004)
	var att := func(u: float, v: float) -> Array:
		return _att(Vector2(u, v), Color(1.0 if lower else 0.0, 0.5 + 0.5 * side, 0.0, 1.0))
	_sheet(st, 14, 10, pos, att)
	var m := st.commit()
	_cache[key] = m
	return m


# The knot at each wing's root: a little gold-green bud, round, along Z (into her back), sunk part way in
static func _bud(side: float) -> ArrayMesh:
	var key := "bud_%d" % int(side)
	if _cache.has(key):
		return _cache[key]
	var st := _st()
	var r := 0.034
	var pos := func(u: float, v: float) -> Vector3:
		var a := TAU * v
		var t := u * PI
		var rr := r * sin(t) * (1.0 + 0.12 * sin(a * 5.0) * sin(t))   # five soft lobes, like a closed bud
		return Vector3(cos(a) * rr, sin(a) * rr, r * 1.25 * cos(t) - 0.006)
	var att := func(_u: float, _v: float) -> Array:
		return _att(Vector2(_u * 4.0, _v), Color(0.0, 0.0, 0.0, K_VINE))   # (the vine's gilded green)
	_sheet(st, 8, 10, pos, att)
	var m := st.commit()
	_cache[key] = m
	return m


const WING_SHADER := """
shader_type spatial;
render_mode cull_disabled, depth_draw_never, diffuse_burley, specular_schlick_ggx;
varying float lobe;

float h21(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

// an antialiased line of half width w (in the coordinate x's own units, but never thinner than ~0.7 px)
float line(float x, float w) {
	float fw = fwidth(x);
	float ww = max(w, fw * 0.7);
	return (1.0 - smoothstep(ww - fw, ww + fw, abs(x))) * min(1.0, w / ww * 1.5);
}

void vertex() {
	lobe = COLOR.r;
}

void fragment() {
	// (held to the wing: read past its end, edge on, the rim's blue went below zero, and pow() of that is no number)
	float u = clamp(UV.x, 0.0, 1.0);     // root .. tip
	float v = clamp(UV.y, 0.0, 1.0);     // trailing .. leading edge
	float s = v * 2.0 - 1.0;
	// --- veins: long ones from the root out to the edge, cross veins between them in an uneven ladder
	float nv = 5.0;
	float vy = (v + 0.06 * sin(u * 7.0 + lobe * 2.0)) * nv;
	float col_id = floor(vy);
	float lv = line(fract(vy) - 0.5, 0.02) * step(0.06, u);          // (fract - 0.5: on the long vein at 0.5)
	lv = max(lv, line(vy - floor(vy + 0.5), 0.022));
	float cu = u * 9.0 + 0.45 * h21(vec2(col_id, 3.0 + lobe)) + 0.25 * sin(v * 9.0 + col_id);
	float cv = line(cu - floor(cu + 0.5), 0.018) * step(0.1, u) * step(u, 0.93);
	// the rim: a strong vein all round the edge, strongest along the leading edge
	float edge = 1.0 - smoothstep(0.0, 0.05, min(1.0 - abs(s), (1.0 - u) * 3.0));
	float lead = (1.0 - smoothstep(0.0, 0.09, 1.0 - s)) * 0.6;
	float vein = clamp(max(max(lv * 0.8, cv * 0.55), max(edge, lead)), 0.0, 1.0);
	// --- colour: a thin film's colours, turning with the angle you see it at
	float fres = 1.0 - abs(dot(NORMAL, VIEW));
	float hue = fract(0.56 + 0.5 * fres + 0.28 * u + 0.18 * lobe + 0.05 * sin(v * 6.0 + TIME * 0.3));
	vec3 irid = 0.5 + 0.5 * cos(6.2832 * (hue + vec3(0.0, 0.33, 0.67)));
	vec3 tint = mix(vec3(0.78, 0.7, 1.0), vec3(1.0, 0.76, 0.9), lobe);   // lilac upper, rose lower
	vec3 col = mix(tint, irid, 0.5);
	col = mix(col, vec3(1.0, 0.86, 0.55), smoothstep(0.2, 0.0, u) * 0.7);   // warm gold at the root
	vec3 vcol = mix(vec3(1.0, 0.9, 0.62), vec3(0.85, 0.95, 1.0), u);           // veins: gold near the root, silver out
	// --- the shimmer: a soft bright band running slowly out along the wing, a sprinkle of glints in it
	float sweep = fract(TIME * 0.16 + lobe * 0.45);
	float band = exp(-pow(abs((u - sweep * 1.3 + 0.15) * 6.0), 2.0));
	vec2 cell = floor(vec2(u * 46.0, v * 14.0));
	float tw = step(0.93, h21(cell + floor(TIME * 2.0 + h21(cell) * 3.0)));
	vec2 fc = fract(vec2(u * 46.0, v * 14.0)) - 0.5;
	float glint = tw * exp(-dot(fc, fc) * 30.0) * (0.3 + 0.7 * band);
	vec3 c = mix(col, vcol, vein);
	vec3 lin = pow(max(c, vec3(0.0)), vec3(2.2));
	ALBEDO = lin * 0.45;
	ROUGHNESS = 0.18;
	SPECULAR = 0.65;
	BACKLIGHT = lin * 0.6;
	EMISSION = lin * (0.12 + 0.55 * vein * (0.6 + 0.4 * band)) + pow(irid, vec3(2.2)) * band * 0.22 + vec3(1.0, 0.95, 0.85) * glint * 0.9;
	ALPHA = clamp(0.26 + 0.3 * fres + 0.7 * vein + band * 0.12 + glint, 0.0, 0.96);
}
"""


# ================================================================ crown ("sara_crown")

# In the head bone's space (as characters.gd `_crown`); `hull` is her head (+ hat) there.
static func crown(hull := PackedVector3Array()) -> Node3D:
	var n := Node3D.new()
	n.name = "SaraCrown"
	var top := 1.15
	if not hull.is_empty():
		top = -INF
		for v in hull:
			top = maxf(top, v.y)
	var holder := Node3D.new()
	holder.position.y = top + 0.13
	holder.rotation.x = -0.08   # (the front tipped up a touch, the way a circlet sits)
	n.add_child(holder)
	var mi := _mi(holder, _crown_mesh(), _mat("crown", CROWN_SHADER), "Halo")
	mi.extra_cull_margin = 0.1
	var mote := _mi(holder, _mote_mesh(), _mat("mote", MOTE_SHADER, {"ring": RING_R}), "Mote")
	mote.custom_aabb = AABB(Vector3(-0.6, -0.2, -0.6), Vector3(1.2, 0.4, 1.2))
	var l := OmniLight3D.new()
	l.light_color = Color(0.9, 1.0, 0.75)
	l.light_energy = 0.32
	l.omni_range = 1.4
	l.light_specular = 0.0
	l.position.y = top + 0.1
	n.add_child(l)
	return n


const RING_R := 0.37
# Kinds (COLOR.a * 10) CROWN_SHADER draws: gold, vine, leaf, petal, a flower's heart, rose satin, gilded leaf armour,
# a glowing bellflower
const K_GOLD := 0.0
const K_VINE := 0.1
const K_LEAF := 0.2
const K_PETAL := 0.3
const K_HEART := 0.4
const K_SATIN := 0.5
const K_ARMOUR := 0.6
const K_BELL := 0.7


static func _ring_dir(a: float) -> Vector3:
	return Vector3(sin(a), 0.0, cos(a))   # a = 0 at her front


static func _crown_mesh() -> ArrayMesh:
	if _cache.has("crown_mesh"):
		return _cache["crown_mesh"]
	var st := _st()
	var R := RING_R
	# the gold ring: an oval section, a raised rib every so often
	var ring_pos := func(u: float, v: float) -> Vector3:
		var a := TAU * u
		var b := TAU * v
		var k := 1.0 + 0.22 * pow(absf(cos(a * 6.0)), 30.0)
		return _ring_dir(a) * (R + cos(b) * 0.019 * k) + Vector3.UP * sin(b) * 0.014 * k
	var ring_att := func(u: float, v: float) -> Array:
		return _att(Vector2(u, v), Color(0.5 + 0.5 * sin(TAU * v), pow(absf(cos(TAU * u * 6.0)), 30.0), 0.0, K_GOLD))
	_sheet(st, 52, 6, ring_pos, ring_att, true)
	# the vine wound round it, seven turns
	var wraps := 7.0
	var vine_c := func(a: float) -> Vector3:
		return _ring_dir(a) * (R + 0.026 * cos(a * wraps)) + Vector3.UP * 0.026 * sin(a * wraps)
	var pts := []
	var rad := []
	for i in 113:
		var a := TAU * i / 112.0
		pts.append(vine_c.call(a))
		rad.append(0.0062 + 0.0012 * sin(a * 3.0))
	var vine_att := func(u: float, v: float) -> Array:
		return _att(Vector2(u * 30.0, v), Color(0, 0, 0, K_VINE))
	_tube(st, pts, rad, 5, vine_att)
	# leaves sprouting from the vine, between the flowers
	var flowers := [[0.0, 1.0], [1.0, 0.78], [-1.0, 0.78], [2.25, 0.72], [-2.25, 0.72]]
	var nleaf := 16
	for k in nleaf:
		var a := TAU * (k + 0.5) / nleaf + 0.07
		var near := false
		for f in flowers:
			if absf(wrapf(a - f[0], -PI, PI)) < 0.22:
				near = true
		if near:
			continue
		var base: Vector3 = vine_c.call(a)
		var outw := (base - _ring_dir(a) * R).normalized()
		var tang := Vector3(cos(a), 0.0, -sin(a))
		var dir := (outw * 0.75 + tang * (0.55 if k % 2 == 0 else -0.55) + Vector3.UP * (0.35 if k % 3 == 0 else -0.1)).normalized()
		_leaf(st, base, dir, outw, 0.052 - 0.008 * (k % 3), 0.019, float(k) * 1.7)
	# five flowers, the front one biggest; three of them slowly close and open
	var fi := 0
	for f in flowers:
		var a: float = f[0]
		var s: float = f[1]
		var at := _ring_dir(a) * (R + 0.03) + Vector3.UP * 0.012
		var face := (_ring_dir(a) + Vector3.UP * 0.55).normalized()
		_flower(st, at, face, s * 1.55, fi, 1.0 if fi in [0, 3, 4] else 0.25)
		fi += 1
	var m := st.commit()
	_cache["crown_mesh"] = m
	return m


# A leaf from `base` along `dir`, its face turned toward `up_hint`; it sways a breath about its stalk
static func _leaf(st: SurfaceTool, base: Vector3, dir: Vector3, up_hint: Vector3, length: float, width: float, phase: float,
		sway := 0.12, kind := K_LEAF) -> void:
	var side := dir.cross(up_hint).normalized()
	var nrm := side.cross(dir).normalized()
	var pos := func(u: float, v: float) -> Vector3:
		var w := width * pow(sin(PI * pow(u, 0.8)), 0.9) + 0.0006
		var s := v * 2.0 - 1.0
		return base + dir * (u * length) + side * (s * w) + nrm * (0.25 * w * (1.0 - s * s) - 0.12 * length * u * u)
	var att := func(u: float, v: float) -> Array:
		return _att(Vector2(u, v), Color(fposmod(phase * 0.37, 1.0), 0.0, 0.0, kind), _c(base, phase), _c(side, sway * u))
	_sheet(st, 5, 4, pos, att)


# A five-petalled flower at `at` facing `face`, `s` its size. `moves`: how far its petals close (1 = all the way)
static func _flower(st: SurfaceTool, at: Vector3, face: Vector3, s: float, idx: int, moves: float) -> void:
	var x := face.cross(Vector3.UP if absf(face.y) < 0.95 else Vector3.RIGHT).normalized()
	var y := face.cross(x)
	var phase := float(idx) * 2.39
	for i in 5:
		var a := TAU * i / 5.0 + idx * 0.4
		var pd := (x * cos(a) + y * sin(a))
		var tg := pd.cross(face).normalized()
		var hinge := at + pd * 0.006 * s
		var plen := 0.046 * s
		var pw := 0.022 * s
		var open := pd * cos(0.25) + face * sin(0.25)   # (open, the petals lift a little toward the front)
		var pos := func(u: float, v: float) -> Vector3:
			var w := pw * pow(sin(PI * clampf(pow(u, 0.65) * 0.92, 0.0, 1.0)), 0.7) + 0.0006
			var q := v * 2.0 - 1.0
			return hinge + open * (u * plen) + tg * (q * w) + face * (0.3 * w * (1.0 - q * q) + 0.004 * u)
		var att := func(u: float, v: float) -> Array:
			return _att(Vector2(u, v), Color(float(idx) / 4.0, s, 0.0, K_PETAL), _c(hinge, phase), _c(tg, moves))
		_sheet(st, 5, 4, pos, att)
	# its heart: a little round dome
	var r := 0.011 * s
	var hpos := func(u: float, v: float) -> Vector3:
		var t := u * PI * 0.5
		var b := TAU * v
		return at + face * (cos(t) * r * 0.8) + (x * cos(b) + y * sin(b)) * sin(t) * r
	var hatt := func(u: float, v: float) -> Array:
		return _att(Vector2(u, v), Color(float(idx) / 4.0, 0, 0, K_HEART))
	_sheet(st, 4, 8, hpos, hatt, true)


# The mote: one glowing bead and four fading ones behind it, all at the origin: MOTE_SHADER flies them round the ring
static func _mote_mesh() -> ArrayMesh:
	if _cache.has("mote_mesh"):
		return _cache["mote_mesh"]
	var st := _st()
	for i in 5:
		var lag := float(i) / 4.0
		var r := 0.014 * (1.0 - lag * 0.6)
		var pos := func(u: float, v: float) -> Vector3:
			var t := u * PI
			var b := TAU * v
			return Vector3(cos(b) * sin(t), cos(t), sin(b) * sin(t)) * r
		var att := func(u: float, v: float) -> Array:
			return _att(Vector2(u, v), Color(lag, 0, 0, 1))
		_sheet(st, 5 if i == 0 else 3, 8 if i == 0 else 5, pos, att, true)
	var m := st.commit()
	_cache["mote_mesh"] = m
	return m

const CROWN_SHADER := """
shader_type spatial;
render_mode cull_disabled, diffuse_burley;
varying float kind;
varying vec2 uv;
varying vec4 vc;
varying float far;
varying vec3 lp;

vec3 rot(vec3 v, vec3 k, float a) {
	return v * cos(a) + cross(k, v) * sin(a) + k * dot(k, v) * (1.0 - cos(a));
}

void vertex() {
	kind = COLOR.a * 10.0;
	vc = COLOR;
	uv = UV;
	float sc = max(length(MODEL_MATRIX[0].xyz), 1e-4);
	float d = length((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz);
	float px = 2.0 * d / (PROJECTION_MATRIX[1][1] * max(VIEWPORT_SIZE.y, 1.0));
	far = smoothstep(0.006, 0.02, px);
	// swinging about a hinge (CUSTOM0.xyz the hinge, .w the phase; CUSTOM1.xyz the axis, .w how far)
	if (CUSTOM1.w != 0.0) {
		float ph = CUSTOM0.w;
		float a;
		if (ph >= 100.0) {
			// a tendril: every point turns about the root by an angle growing along it (a straight shoot becomes a
			// spiral), slowly curling tighter and letting go again
			a = CUSTOM1.w * (2.3 + 1.4 * sin(TIME * 0.42 + ph));
		} else if (kind > 2.5 && kind < 3.5) {
			// petals: slowly close up into a bud and open again (about 9 s), resting open
			float c = 0.5 - 0.5 * cos(TIME * 0.7 + ph);
			a = CUSTOM1.w * smoothstep(0.45, 1.0, c) * 1.25;
		} else if (kind > 6.5 && kind < 7.5) {
			a = CUSTOM1.w * (sin(TIME * 1.9 + ph) + 0.35 * sin(TIME * 3.1 + ph * 1.7));   // a bell swinging
		} else {
			a = CUSTOM1.w * sin(TIME * 1.3 + ph);   // leaves, sash tails: a breath of a sway
		}
		vec3 k = normalize(CUSTOM1.xyz);
		VERTEX = CUSTOM0.xyz + rot(VERTEX - CUSTOM0.xyz, k, a);
		NORMAL = rot(NORMAL, k, a);
	}
	if (kind < 0.5) {
		// (as the stock halos: never thinner than about two pixels, so it doesn't flicker far off)
		VERTEX += NORMAL * max(0.0, px * 1.1 - 0.012 * sc) / sc;
	}
	lp = VERTEX;
}

void fragment() {
	int k = int(kind + 0.5);
	vec3 col;
	vec3 emit = vec3(0.0);
	float metal = 0.0;
	float rough = 0.6;
	float spec = 0.5;
	float h = 0.0;
	vec3 rv = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, NORMAL), 0.0)).xyz;
	float sky = smoothstep(-0.3, 0.8, rv.y);
	if (k == 0) {
		vec3 gold = mix(vec3(0.75, 0.47, 0.12), vec3(1.0, 0.82, 0.4), vc.r);
		col = gold * (0.55 + 0.6 * sky) * (0.85 + 0.3 * vc.g);
		float a = atan(lp.z, lp.x);
		float glint = pow(max(0.0, sin(a - TIME * 1.4)), 6.0) * (1.0 - far);
		emit = pow(max(gold, vec3(0.0)), vec3(1.6)) * 0.55 + vec3(1.0, 0.85, 0.5) * glint * 0.25;
		metal = 0.55 * (1.0 - 0.6 * far);
		rough = mix(0.24, 0.6, far);
		spec = 0.7;
	} else if (k == 1) {
		// a living vine, gilded at the edges: green bark with a thread of gold running round it
		float stripe = 0.5 + 0.5 * sin(uv.x * 6.0 + uv.y * 6.2832);
		col = mix(vec3(0.28, 0.45, 0.2), vec3(0.62, 0.66, 0.26), stripe * 0.6) * (0.75 + 0.35 * sky);
		col = mix(col, vec3(0.95, 0.78, 0.36), smoothstep(0.85, 1.0, stripe) * 0.6);
		emit = vec3(0.35, 0.45, 0.15) * 0.12;
		metal = 0.25;
		rough = 0.45;
	} else if (k == 2) {
		float s = uv.y * 2.0 - 1.0;
		float vein = exp(-s * s * 90.0) * smoothstep(1.0, 0.6, uv.x);
		float side_v = pow(abs(sin((uv.x * 7.0 - abs(s) * 2.0) * 3.1416)), 12.0) * 0.4 * (1.0 - abs(s));
		col = mix(vec3(0.28, 0.55, 0.22), vec3(0.55, 0.78, 0.3), uv.x * 0.6 + abs(s) * 0.3);
		col = mix(col, vec3(0.75, 0.85, 0.4), max(vein, side_v) * 0.6);
		col = mix(col, vec3(0.95, 0.8, 0.4), smoothstep(0.75, 1.0, abs(s)) * 0.35);   // gilded edges
		emit = col * 0.12;
		rough = 0.5;
		spec = 0.4;
	} else if (k == 3) {
		float s = uv.y * 2.0 - 1.0;
		vec3 tip = mix(vec3(0.99, 0.94, 1.0), vec3(1.0, 0.9, 0.95), vc.r);
		vec3 base = mix(vec3(0.78, 0.6, 1.0), vec3(1.0, 0.62, 0.82), vc.r);
		col = mix(base, tip, smoothstep(0.0, 0.75, uv.x));
		col *= 0.92 + 0.08 * sin(s * 18.0);
		col = mix(col, vec3(0.6, 0.4, 0.85), exp(-s * s * 60.0) * (1.0 - uv.x) * 0.5);
		emit = col * 0.18;
		rough = 0.55;
		spec = 0.3;
	} else if (k == 4) {
		col = vec3(1.0, 0.85, 0.35);
		float dots = pow(abs(0.5 + 0.5 * sin(uv.y * 6.2832 * 7.0) * sin(uv.x * 9.0)), 4.0);
		emit = vec3(1.0, 0.8, 0.3) * (0.55 + 0.3 * dots) * (0.85 + 0.15 * sin(TIME * 2.0 + vc.r * 6.0));
		rough = 0.7;
	} else if (k == 5) {
		// rose satin: soft folds running along it, a sheen across them, a gold edge
		float s = uv.y * 2.0 - 1.0;
		float fold = 0.5 + 0.5 * sin(uv.y * 18.0 + uv.x * 3.0);
		col = mix(vec3(0.72, 0.36, 0.5), vec3(0.95, 0.66, 0.76), fold);
		float sheen = pow(clamp(dot(normalize(NORMAL + VIEW), VIEW), 0.0, 1.0), 3.0);
		col += vec3(0.25, 0.18, 0.2) * sheen * fold;
		col = mix(col, vec3(0.98, 0.8, 0.42), smoothstep(0.86, 0.95, abs(s)) * 0.85);
		rough = 0.35;
		spec = 0.55;
		h = fold * 0.002;
	} else if (k == 6) {
		// gilded leaf armour: verdigris-green metal, raised veins, a gold rim, and now and then a glint sweeping
		// across it (a slow beat: every ~5 s)
		float s = uv.y * 2.0 - 1.0;
		float vein = exp(-s * s * 160.0) * (1.0 - uv.x * 0.6);
		float side_v = pow(abs(sin((uv.x * 6.0 - abs(s) * 1.6) * 3.1416)), 10.0) * (1.0 - abs(s)) * smoothstep(0.05, 0.2, uv.x);
		vec3 green = mix(vec3(0.24, 0.42, 0.3), vec3(0.45, 0.6, 0.36), uv.x * 0.5 + 0.3 * abs(s));
		col = green * (0.6 + 0.55 * sky);
		col = mix(col, vec3(0.98, 0.8, 0.4) * (0.7 + 0.5 * sky), max(vein, side_v * 0.7) * 0.75);
		float rim = smoothstep(0.82, 0.93, abs(s)) + smoothstep(0.9, 0.98, uv.x);
		col = mix(col, vec3(1.0, 0.82, 0.4) * (0.7 + 0.5 * sky), clamp(rim, 0.0, 1.0));
		float g = fract(TIME * 0.2 + vc.r * 0.37);
		float glint = exp(-pow(abs((uv.x + s * 0.4 - g * 2.6 + 0.6) * 9.0), 2.0)) * (1.0 - far);
		emit = vec3(1.0, 0.92, 0.7) * glint * 0.7 + col * 0.05;
		metal = 0.6;
		rough = 0.32;
		spec = 0.7;
		h = (vein + side_v * 0.6) * 0.003 + rim * 0.002;
	} else {
		// a bellflower: pale lilac outside, glowing from within at its mouth
		col = mix(vec3(0.52, 0.36, 0.86), vec3(0.86, 0.72, 1.0), uv.x * uv.x);
		float pulse = 0.75 + 0.25 * sin(TIME * 1.6 + vc.r * 4.0);
		emit = vec3(0.8, 0.62, 1.0) * smoothstep(0.8, 1.0, uv.x) * 0.45 * pulse + vec3(1.0, 0.92, 0.7) * vc.g * 1.4 * pulse;
		rough = 0.5;
	}
	if (h > 0.0) {
		vec3 dpx = dFdx(VERTEX);
		vec3 dpy = dFdy(VERTEX);
		vec3 r1 = cross(dpy, NORMAL);
		vec3 r2 = cross(NORMAL, dpx);
		float det = dot(dpx, r1);
		vec3 grad = sign(det) * (dFdx(h) * r1 + dFdy(h) * r2);
		NORMAL = normalize(abs(det) * NORMAL - grad);
	}
	ALBEDO = pow(max(col, vec3(0.0)), vec3(2.2)) * (k == 0 ? 0.7 : 1.0);
	EMISSION = pow(max(emit, vec3(0.0)), vec3(2.2)) * 1.6;
	METALLIC = metal;
	ROUGHNESS = rough;
	SPECULAR = spec;
	if (k >= 2 && k != 6) {
		BACKLIGHT = pow(max(col, vec3(0.0)), vec3(2.2)) * 0.35;
	}
}
"""
const MOTE_SHADER := """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_back, shadows_disabled;
uniform float ring = 0.37;
varying float lag;
void vertex() {
	lag = COLOR.r;
	float t = TIME * 0.5 - lag * 0.2;
	float r = ring + 0.07 + 0.03 * sin(t * 3.7);
	vec3 c = vec3(sin(t) * r, 0.055 * sin(t * 2.3) + 0.025, cos(t) * r);
	VERTEX = VERTEX + c;
}
void fragment() {
	float f = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	vec3 c = mix(vec3(0.7, 1.0, 0.75), vec3(1.0, 0.97, 0.8), f);
	float tw = 0.8 + 0.2 * sin(TIME * 9.0 + lag * 5.0);
	vec3 lit = pow(max(c, vec3(0.0)), vec3(2.2)) * (1.6 - lag * 1.2) * (0.35 + 0.65 * f) * tw;
	// there is as much of it as it shows: with nothing behind it, in the Wardrobe, it stood there black (the light it adds is lit, whatever ALPHA is)
	ALPHA = pow(clamp(max(lit.r, max(lit.g, lit.b)), 0.000001, 1.0), 0.227);
	ALBEDO = lit / ALPHA;
}
"""

# ================================================================ measuring what she wears

# The meshes actually on this skeleton whose names contain one of `keys` (her own parts, or a KayKit body's), each
# surface as a dict mage.gd's shell / hit / section understand (rest pose, skeleton space). Our own extras skipped.
static func _worn(sk: Skeleton3D, keys: Array) -> Array:
	var out := []
	for ch in sk.get_children():
		var mi := ch as MeshInstance3D
		if mi == null or mi.mesh == null or mi.has_meta("sara_extra"):
			continue
		var nm := String(mi.name)
		var hit := false
		for k in keys:
			if nm.contains(k):
				hit = true
		if not hit:
			continue
		for s in mi.mesh.get_surface_count():
			out.append(_surface(mi, s))
	return out


static func _surface(mi: MeshInstance3D, s: int) -> Dictionary:
	var key := "surf_%d_%d" % [mi.mesh.get_instance_id(), s]
	if not _cache.has(key):
		var arr := mi.mesh.surface_get_arrays(s)
		var xf := mi.transform
		var verts := PackedVector3Array()
		var nrms := PackedVector3Array()
		for v in arr[Mesh.ARRAY_VERTEX]:
			verts.append(xf * v)
		for n in arr[Mesh.ARRAY_NORMAL]:
			nrms.append((xf.basis * n).normalized())
		var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(verts.size()))
		var tri := PackedVector3Array()
		for i in idx:
			tri.append(verts[i])
		# ("mi" is only a token for shell()'s cache: one per mesh surface)
		_cache[key] = {"mi": RefCounted.new(), "arr": arr, "xf": xf, "bone": "", "verts": verts, "nrms": nrms, "idx": idx,
			"tri": tri, "id": key}
	var d: Dictionary = (_cache[key] as Dictionary).duplicate()
	d["skin"] = mi.skin
	return d


static func _all(parts: Array) -> Dictionary:
	var tri := PackedVector3Array()
	var ids := ""
	for d in parts:
		tri.append_array(d["tri"])
		ids += str(d["id"]) + ";"
	return {"tri": tri, "id": ids}


# Where her bones stand at rest (skeleton space), and the heights the clothes are cut to
static func _marks(sk: Skeleton3D) -> Dictionary:
	var at := func(b: String, d: Vector3) -> Vector3:
		var i := sk.find_bone(b)
		return sk.get_bone_global_rest(i).origin if i >= 0 else d
	var m := {
		"hips": at.call("hips", Vector3(0, 0.406, 0)), "spine": at.call("spine", Vector3(0, 0.598, 0)),
		"chest": at.call("chest", Vector3(0, 0.973, 0)), "head": at.call("head", Vector3(0, 1.241, 0)),
		"ua": at.call("upperarm.l", Vector3(0.212, 1.107, 0)), "la": at.call("lowerarm.l", Vector3(0.454, 1.107, 0)),
		"wr": at.call("wrist.l", Vector3(0.713, 1.107, 0)), "ul": at.call("upperleg.l", Vector3(0.171, 0.519, 0)),
		"ll": at.call("lowerleg.l", Vector3(0.171, 0.292, 0.008)), "ft": at.call("foot.l", Vector3(0.171, 0.145, -0.019)),
	}
	m["waist"] = (m["spine"] as Vector3).y + 0.045
	m["boot"] = (m["ll"] as Vector3).y + 0.0
	m["key"] = "%.3f_%.3f_%.3f_%.3f" % [m["waist"], (m["chest"] as Vector3).y, absf((m["wr"] as Vector3).x), (m["ll"] as Vector3).y]
	return m


# Clothing shells over the parts: each a copy of the part's triangles (the ones `keep` accepts), skinned like it
static func _dress(sk: Skeleton3D, att: Node3D, parts: Array, keep: Callable, mat: ShaderMaterial) -> void:
	for d in parts:
		var mi := M.shell(sk, att, d, keep, mat)
		mi.name = "SaraShell"
		mi.set_meta("sara_extra", true)


static func _cloth_mat(piece: int, mk: Dictionary) -> ShaderMaterial:
	var ua: Vector3 = mk["ua"]
	var ll: Vector3 = mk["ll"]
	return _mat("cloth_%d_%s" % [piece, mk["key"]], CLOTH_SHADER, {
		"piece": piece, "lift": 0.0045 if piece == 0 else 0.004,
		"torso": Vector4((mk["hips"] as Vector3).y, mk["waist"], (mk["chest"] as Vector3).y, (mk["head"] as Vector3).y),
		"arm": Vector4(absf(ua.x), absf((mk["la"] as Vector3).x), absf((mk["wr"] as Vector3).x), ua.y),
		"leg": Vector4(ll.y, (mk["ft"] as Vector3).y, absf(ll.x), mk["boot"]),
	})


static func _pivot(sk: Skeleton3D, bone: String) -> Node3D:
	var piv := M.bone_pivot(sk, bone)
	piv.get_parent().set_meta("sara_extra", true)
	piv.get_parent().name = "Sara_" + bone
	return piv


# The outline her skirt (and the sash's tails) must clear: for heights from the skirt's top down, how far out her
# body and legs reach at each of OUT_N angles round her middle (a = 0 her front, + toward her left), never less
# than anything above (a skirt can't go back in under a bulge). Measured once per body.
const OUT_N := 48
const OUT_STEP := 0.02


static func _outline(body: Array, legs: Array, mk: Dictionary) -> Dictionary:
	var both := _all(body + legs)
	var key := "outline_" + str(both["id"]).md5_text() + str(mk["key"])
	if _cache.has(key):
		return _cache[key]
	var top: float = mk["waist"] - 0.03
	var levels := []
	var y := top
	var prev := PackedFloat32Array()
	while y > 0.12:
		var r := M.section(both, Vector3(0, y, 0), Vector3.UP, Vector3.BACK, OUT_N)
		for p in 3:   # (no dips between the legs: a skirt hangs straight across)
			var r2 := r.duplicate()
			for i in OUT_N:
				r2[i] = maxf(r[i], 0.5 * (r[posmod(i - 1, OUT_N)] + r[(i + 1) % OUT_N]))
			r = r2
		if not prev.is_empty():
			for i in OUT_N:
				r[i] = maxf(r[i], prev[i])
		levels.append(r)
		prev = r
		y -= OUT_STEP
	var o := {"top": top, "levels": levels, "id": key}
	_cache[key] = o
	return o


static func _reach(o: Dictionary, a: float, y: float) -> float:
	var levels: Array = o["levels"]
	var f := clampf((float(o["top"]) - y) / OUT_STEP, 0.0, levels.size() - 1.001)
	var l0 := int(f)
	var t := f - l0
	var b := fposmod(a / TAU * OUT_N, OUT_N)
	var b0 := int(b) % OUT_N
	var b1 := (b0 + 1) % OUT_N
	var u := b - floorf(b)
	var r0: PackedFloat32Array = levels[l0]
	var r1: PackedFloat32Array = levels[mini(l0 + 1, levels.size() - 1)]
	return lerpf(lerpf(r0[b0], r0[b1], u), lerpf(r1[b0], r1[b1], u), t)


static func _dir(a: float) -> Vector3:
	return Vector3(sin(a), 0.0, cos(a))


# ================================================================ head: flowers in her hair tie

const TIE_FROM := Vector3(0.5, 2.15, -0.9)
const TIE_AIM := Vector3(0.0, 1.78, 0.02)


static func head(sk: Skeleton3D, att: BoneAttachment3D, _role: String, _bare: bool) -> void:
	var parts := _worn(sk, ["Ponytail", "Hair", "Head"])
	if parts.is_empty():
		return
	var hd := _all(parts)
	var key := "hairflowers_" + str(hd["id"]).md5_text()
	if not _cache.has(key):
		# Where her hair is gathered: aimed at the back of the head, high, a little to her left (where a ponytail is
		# tied); the first surface hit from outside is the hair itself
		var h := M.hit(hd, TIE_FROM, TIE_AIM)
		if h.is_empty():
			_cache[key] = null
		else:
			var p: Vector3 = h[0]
			var n: Vector3 = (h[1] as Vector3).normalized()
			var side := n.cross(Vector3.UP).normalized()
			var up := side.cross(n).normalized()
			var st := _st()
			# three leaves tucked in behind, then the flowers (a big one, a small one beside it)
			_leaf(st, p - n * 0.006, (side * 0.8 + up * 0.5 + n * 0.25).normalized(), n, 0.085, 0.03, 1.0, 0.1)
			_leaf(st, p - n * 0.006, (-side * 0.7 + up * 0.7 + n * 0.25).normalized(), n, 0.075, 0.027, 2.3, 0.1)
			_leaf(st, p - n * 0.006, (side * 0.2 - up * 0.95 + n * 0.3).normalized(), n, 0.07, 0.026, 3.1, 0.1)
			_flower(st, p + n * 0.012, (n + up * 0.15).normalized(), 1.55, 1, 0.35)
			_flower(st, p + n * 0.006 - side * 0.07 - up * 0.035, (n - side * 0.35).normalized(), 1.05, 3, 0.45)
			_cache[key] = st.commit()
	if _cache[key] == null:
		return
	var piv := M.pivot(sk, att)
	_mi(piv, _cache[key], _mat("crown", CROWN_SHADER), "HairFlowers")


# ================================================================ upper

static func upper(sk: Skeleton3D, att: BoneAttachment3D, _role: String, _bare: bool) -> void:
	var mk := _marks(sk)
	var body := _worn(sk, ["Body", "Torso"])
	var arm_l := _worn(sk, ["ArmLeft"])
	var arm_r := _worn(sk, ["ArmRight"])
	var everything := func(_c: Vector3, _n: Vector3, _uv: Vector2) -> bool: return true
	_dress(sk, att, body, everything, _cloth_mat(0, mk))
	var wrist := absf((mk["wr"] as Vector3).x)
	var sleeve := func(c: Vector3, _n: Vector3, _uv: Vector2) -> bool: return absf(c.x) < wrist - 0.004
	_dress(sk, att, arm_l + arm_r, sleeve, _cloth_mat(1, mk))
	var crown_mat := _mat("crown", CROWN_SHADER)
	for side: float in [1.0, -1.0]:
		var arm := _all(arm_l if side > 0.0 else arm_r)
		if (arm["tri"] as PackedVector3Array).is_empty():
			continue
		var sfx := ".l" if side > 0.0 else ".r"
		_mi(_pivot(sk, "upperarm" + sfx), _pauldron(arm, side, mk), crown_mat, "Pauldron")
		if side > 0.0:
			_mi(_pivot(sk, "lowerarm" + sfx), _arm_vine(arm, side, mk), crown_mat, "ArmVine")
		else:
			_mi(_pivot(sk, "lowerarm" + sfx), _bracer(arm, side, mk), crown_mat, "Bracer")
	if not body.is_empty():
		var o := _outline(body, _worn(sk, ["Leg"]), mk)
		var bow = _sash_bow(_all(body), o, mk)
		if bow != null:
			_mi(_pivot(sk, "hips"), bow, crown_mat, "SashBow")


# A leaf-shaped plate lying over a limb that runs along `axis` (at rest) through `o`: from `x0` to `x1` along it (from
# o), round it `span` radians each way at the widest about `mid` (the direction it's centred on); `gap` off the surface
# measured there. Pointed at the x1 end, round at x0.
static func _plate(st: SurfaceTool, part: Dictionary, o: Vector3, axis: Vector3, mid: Vector3, x0: float, x1: float,
		span: float, gap: float, idx: int) -> void:
	axis = axis.normalized()
	var ref := (mid - axis * mid.dot(axis)).normalized()
	var side := axis.cross(ref)
	var nu := 9
	var radii := []
	for i in nu + 1:
		var t := float(i) / nu
		radii.append(M.section(part, o + axis * lerpf(x0, x1, t), axis, ref, 32))
	var pos := func(u: float, v: float) -> Vector3:
		var i := clampi(int(roundf(u * nu)), 0, nu)
		var w := pow(sin(PI * clampf(0.12 + 0.88 * pow(u, 0.75), 0.0, 1.0)), 0.6) + 0.02
		var a := (v * 2.0 - 1.0) * span * w
		var r: PackedFloat32Array = radii[i]
		var b := fposmod(a / TAU * 32.0, 32.0)
		var rr := lerpf(r[int(b) % 32], r[(int(b) + 1) % 32], b - floorf(b))
		var q := v * 2.0 - 1.0
		var bulge := 0.01 * sin(PI * u) * (1.0 - q * q)
		return o + axis * lerpf(x0, x1, u) + (ref * cos(a) + side * sin(a)) * (rr + gap + bulge)
	var att := func(u: float, v: float) -> Array:
		return _att(Vector2(u, v), Color(float(idx) * 0.23, 0, 0, K_ARMOUR))
	_sheet(st, nu, 10, pos, att)


static func _pauldron(arm: Dictionary, side: float, mk: Dictionary) -> ArrayMesh:
	var key := "pauldron_%d_%s" % [int(side), str(arm["id"]).md5_text()]
	if _cache.has(key):
		return _cache[key]
	var ua: Vector3 = mk["ua"]
	var o := Vector3(0.0, ua.y, 0.0)
	var axis := Vector3(side, 0, 0)
	var sx := absf(ua.x)
	var st := _st()
	# three gilded leaves overlapping down the arm, the shoulder's on top; centred a little toward her back
	var mid := Vector3(0, 1, -0.25)
	_plate(st, arm, o, axis, mid, sx - 0.035, sx + 0.17, 1.75, 0.03, 0)
	_plate(st, arm, o, axis, mid, sx + 0.035, sx + 0.215, 1.55, 0.018, 1)
	_plate(st, arm, o, axis, mid, sx + 0.095, sx + 0.25, 1.3, 0.007, 2)
	var m := st.commit()
	_cache[key] = m
	return m


static func _bracer(arm: Dictionary, side: float, mk: Dictionary) -> ArrayMesh:
	var key := "bracer_%d_%s" % [int(side), str(arm["id"]).md5_text()]
	if _cache.has(key):
		return _cache[key]
	var ua: Vector3 = mk["ua"]
	var la := absf((mk["la"] as Vector3).x)
	var wr := absf((mk["wr"] as Vector3).x)
	var o := Vector3(0.0, ua.y, 0.0)
	var axis := Vector3(side, 0, 0)
	var st := _st()
	_plate(st, arm, o, axis, Vector3.UP, la + 0.05, la + 0.2, 2.2, 0.016, 3)
	_plate(st, arm, o, axis, Vector3.UP, la + 0.12, wr - 0.005, 1.9, 0.007, 4)
	var m := st.commit()
	_cache[key] = m
	return m


# A vine wound twice round the left forearm, leaves along it, and a tendril off its elbow end that slowly curls
static func _arm_vine(arm: Dictionary, side: float, mk: Dictionary) -> ArrayMesh:
	var key := "armvine_%d_%s" % [int(side), str(arm["id"]).md5_text()]
	if _cache.has(key):
		return _cache[key]
	var ua: Vector3 = mk["ua"]
	var la := absf((mk["la"] as Vector3).x)
	var wr := absf((mk["wr"] as Vector3).x)
	var o := Vector3(0.0, ua.y, 0.0)
	var axis := Vector3(side, 0, 0)
	var ref := Vector3.UP
	var sd := axis.cross(ref)
	var x0 := la + 0.045
	var x1 := wr - 0.035
	var n := 56
	var pts := []
	var rad := []
	var secs := {}
	for i in n + 1:
		var t := float(i) / n
		var x := lerpf(x0, x1, t)
		var si := int(roundf(t * 6.0))
		if not secs.has(si):
			secs[si] = M.section(arm, o + axis * lerpf(x0, x1, si / 6.0), axis, ref, 32)
		var r: PackedFloat32Array = secs[si]
		var a := 0.6 + t * TAU * 2.1
		var b := fposmod(a / TAU * 32.0, 32.0)
		var rr := lerpf(r[int(b) % 32], r[(int(b) + 1) % 32], b - floorf(b))
		pts.append(o + axis * x + (ref * cos(a) + sd * sin(a)) * (rr + 0.012))
		rad.append(0.0075 * (1.0 - 0.35 * t))
	var st := _st()
	var vatt := func(u: float, v: float) -> Array:
		return _att(Vector2(u * 14.0, v), Color(0, 0, 0, K_VINE))
	_tube(st, pts, rad, 5, vatt)
	for k in 5:
		var i := 6 + k * 11
		var p: Vector3 = pts[i]
		var out := (p - (o + axis * axis.dot(p - o))).normalized()
		var tg := ((pts[i + 1] as Vector3) - (pts[i - 1] as Vector3)).normalized()
		_leaf(st, p + out * 0.004, (out * 0.55 + tg * (0.7 if k % 2 == 0 else -0.45)).normalized(), out, 0.05, 0.02, k * 1.3, 0.12)
	# the tendril: a straight shoot from the vine's elbow end, out and back toward the elbow; the shader curls it
	var root: Vector3 = pts[0]
	var out0 := (root - (o + axis * axis.dot(root - o))).normalized()
	var dir := (out0 * 0.55 - axis * 0.8).normalized()
	var curl_axis := dir.cross(out0).normalized()
	var tp := []
	var tr := []
	for i in 13:
		tp.append(root + dir * (0.11 * i / 12.0))
		tr.append(0.0045 * (1.0 - 0.75 * i / 12.0))
	var tatt := func(u: float, v: float) -> Array:
		return _att(Vector2(u * 4.0, v), Color(0, 0, 0, K_VINE), _c(root, 100.0 + 1.3), _c(curl_axis, u * 1.0))
	_tube(st, tp, tr, 4, tatt)
	var m := st.commit()
	_cache[key] = m
	return m


# The sash's bow at her left hip, two loops and two tails hanging down over the skirt (they sway)
static func _sash_bow(body: Dictionary, o: Dictionary, mk: Dictionary):
	var key := "bow_" + str(body["id"]).md5_text() + str(mk["key"])
	if _cache.has(key):
		return _cache[key]
	var waist: float = mk["waist"]
	var a := 0.95
	var h := M.hit(body, _dir(a) * 1.2 + Vector3(0, waist, 0), Vector3(0, waist, 0))
	if h.is_empty():
		_cache[key] = null
		return null
	var n := (h[1] as Vector3)
	n.y = 0.0
	n = n.normalized()
	var k: Vector3 = (h[0] as Vector3) + n * 0.026
	var tg := Vector3.UP.cross(n).normalized()
	var up := Vector3.UP
	var st := _st()
	var satin := func(u: float, v: float) -> Array:
		return _att(Vector2(u, v), Color(0, 0, 0, K_SATIN))
	# the knot: a plump round bead of satin
	var kr := 0.024
	var kpos := func(u: float, v: float) -> Vector3:
		var t := u * PI
		var b := TAU * v
		return k + (tg * cos(b) * sin(t) * 1.2 + up * cos(t) + n * sin(b) * sin(t) * 0.75) * kr
	_sheet(st, 6, 10, kpos, satin, true)
	# two loops: ribbons from the knot out and back, puffed
	for sgn: float in [-1.0, 1.0]:
		var lpos := func(u: float, v: float) -> Vector3:
			var t := u * PI
			var c := k + tg * sgn * (0.012 + 0.07 * sin(t) * (0.6 + 0.4 * sin(t))) + up * (0.03 * sin(2.0 * t) + 0.012 * sin(t)) + n * (0.012 * sin(t))
			var w := 0.017 * (0.55 + 0.45 * sin(t))
			var across := (n * 0.35 + up).normalized()
			return c + across * (v * 2.0 - 1.0) * w
		_sheet(st, 10, 3, lpos, satin)
	# two tails hanging down over the skirt, outside it, a swallowtail notch at each end; they sway from the knot
	var kr2 := Vector2(k.x, k.z).length()
	var top: float = o["top"]
	for sgn: float in [-1.0, 1.0]:
		var drop := 0.24 if sgn < 0 else 0.2
		var spread := 0.1 * sgn
		var tpos := func(u: float, v: float) -> Vector3:
			var y := k.y - 0.01 - u * drop
			var aa := a + spread * u + 0.05 * sgn
			var r := kr2 + 0.004 * (1.0 - u)
			if y < top:
				r = maxf(r, _reach(o, aa, y) + 0.05 + 0.01 * u)
			var c := _dir(aa) * r + Vector3(0, y, 0)
			var s := v * 2.0 - 1.0
			var w := 0.022 * (1.0 + 0.25 * u)
			var notch := 0.03 * (1.0 - absf(s)) * smoothstep(0.85, 1.0, u)
			var cross_dir := Vector3(cos(aa), 0.0, -sin(aa))
			return c + cross_dir * s * w + Vector3(0, notch, 0)
		var tatt := func(u: float, v: float) -> Array:
			return _att(Vector2(u, v), Color(0, 0, 0, K_SATIN), _c(k, 2.0 + sgn), _c(tg, 0.09 * u))
		_sheet(st, 8, 3, tpos, tatt)
	var m := st.commit()
	_cache[key] = m
	return m


# ================================================================ lower

static func lower(sk: Skeleton3D, att: BoneAttachment3D, _role: String, _bare: bool) -> void:
	var mk := _marks(sk)
	var legs := _worn(sk, ["Leg"])
	var body := _worn(sk, ["Body", "Torso"])
	var everything := func(_c: Vector3, _n: Vector3, _uv: Vector2) -> bool: return true
	_dress(sk, att, legs, everything, _cloth_mat(2, mk))
	var crown_mat := _mat("crown", CROWN_SHADER)
	if not body.is_empty():
		var o := _outline(body, legs, mk)
		_skirt(sk, o, mk)
		_mi(_pivot(sk, "hips"), _waistband(o), crown_mat, "Waistband")
	for side: float in [1.0, -1.0]:
		var leg := _all(_worn(sk, ["LegLeft" if side > 0.0 else "LegRight"]))
		if (leg["tri"] as PackedVector3Array).is_empty():
			continue
		_mi(_pivot(sk, "lowerleg" + (".l" if side > 0.0 else ".r")), _cuff(leg, side, mk), crown_mat, "BootCuff")


# The skirt: two rings of petals, the inner a little longer, short at her front and long at the back, skinned to her
# hips and thighs (the further down, the more each petal goes with the thigh it lies over), its hem stirring.
const SKIRT_PETALS := 9


static func _skirt(sk: Skeleton3D, o: Dictionary, mk: Dictionary) -> void:
	var key := "skirt_" + str(o["id"])
	if not _cache.has(key):
		var top: float = o["top"]
		var hy: float = (mk["hips"] as Vector3).y
		var ky: float = (mk["ll"] as Vector3).y
		var lx: float = absf((mk["ul"] as Vector3).x)
		var front_hem := hy - 0.005
		var back_hem := ky - 0.005
		var st := _st()
		for layer in 2:
			var n := SKIRT_PETALS
			var span := TAU / n * 1.32
			for i in n:
				var ac := TAU * (i + 0.5 * layer) / n
				var hem := lerpf(front_hem, back_hem, pow(0.5 - 0.5 * cos(ac), 0.9)) - 0.03 * layer
				var gap := 0.019 if layer == 0 else 0.008
				var pos := func(u: float, v: float) -> Vector3:
					var w := 1.0 if u < 0.5 else sqrt(maxf(1.0 - pow((u - 0.5) / 0.5, 2.2), 0.0)) * 0.97 + 0.03
					var s := v * 2.0 - 1.0
					var a := ac + s * span * 0.5 * w
					var y := lerpf(top, hem, u)
					var r := _reach(o, a, y) + gap + 0.012 * u * (1.0 - s * s) + 0.05 * u * u
					return _dir(a) * r + Vector3(0, y, 0)
				var att := func(u: float, v: float) -> Array:
					var p: Vector3 = pos.call(u, v)
					var f := clampf((top - p.y) / maxf(top - back_hem, 0.05), 0.0, 1.0)
					var lw := 0.72 * pow(f, 1.2)
					var wl := smoothstep(-0.35, 0.35, p.x / maxf(lx, 0.05))
					var wr := 1.0 - wl
					return [Vector2(u, v), Color(float(layer), float(i) / n, 0.0, 1.0), Color(0, 0, 0, 0), Color(0, 0, 0, 0),
						PackedInt32Array([0, 1, 2, 0]), PackedFloat32Array([1.0 - lw, lw * wl, lw * wr, 0.0])]
				_sheet(st, 9, 6, pos, att)
		_cache[key] = st.commit()
	var skin_key := "skirt_skin_" + str(mk["key"])
	if not _cache.has(skin_key):
		var skin := Skin.new()
		for b in ["hips", "upperleg.l", "upperleg.r"]:
			var bi := sk.find_bone(b)
			skin.add_named_bind(b, sk.get_bone_global_rest(bi).affine_inverse() if bi >= 0 else Transform3D.IDENTITY)
		_cache[skin_key] = skin
	var mi := MeshInstance3D.new()
	mi.name = "SaraSkirt"
	mi.mesh = _cache[key]
	mi.material_override = _mat("skirt", SKIRT_SHADER)
	mi.set_meta("sara_extra", true)
	sk.add_child(mi)
	mi.skeleton = NodePath("..")
	mi.skin = _cache[skin_key]


# A vine wound round the top of the skirt, a few leaves off it
static func _waistband(o: Dictionary) -> ArrayMesh:
	var key := "waistband_" + str(o["id"])
	if _cache.has(key):
		return _cache[key]
	var top: float = o["top"]
	var y := top - 0.004
	var st := _st()
	var n := 150
	var pts := []
	var rad := []
	for i in n + 1:
		var a := TAU * i / n
		var w := a * 11.0
		var r := _reach(o, a, y) + 0.03 + 0.007 * cos(w)
		pts.append(_dir(a) * r + Vector3(0, y + 0.007 * sin(w), 0))
		rad.append(0.0068)
	pts[n] = pts[0]
	var vatt := func(u: float, v: float) -> Array:
		return _att(Vector2(u * 40.0, v), Color(0, 0, 0, K_VINE))
	_tube(st, pts, rad, 5, vatt)
	for k in 7:
		var a := TAU * (k + 0.3) / 7.0 + 0.4
		var r := _reach(o, a, y) + 0.034
		var p := _dir(a) * r + Vector3(0, y, 0)
		var out := _dir(a)
		var tg := Vector3(cos(a), 0, -sin(a))
		_leaf(st, p, (tg * (1.0 if k % 2 == 0 else -1.0) + out * 0.35 + Vector3.DOWN * 0.45).normalized(), out, 0.06, 0.022, k * 0.9, 0.1)
	var m := st.commit()
	_cache[key] = m
	return m


# Each boot's top: a ring of leaves folded down over it, and a little bellflower hanging off the outer side that
# swings as she goes (its heart glows)
static func _cuff(leg: Dictionary, side: float, mk: Dictionary) -> ArrayMesh:
	var key := "cuff_%d_%s" % [int(side), str(leg["id"]).md5_text() + str(mk["key"])]
	if _cache.has(key):
		return _cache[key]
	var ll: Vector3 = mk["ll"]
	var y0: float = mk["boot"]
	var c := Vector3(side * absf(ll.x), y0, ll.z)
	var levels := []
	for i in 6:
		levels.append(M.section(leg, c + Vector3(0, 0.015 - i * 0.018, 0), Vector3.UP, Vector3.BACK, 32))
	var rad := func(a: float, y: float) -> float:
		var f := clampf((y0 + 0.015 - y) / 0.018, 0.0, 4.999)
		var b := int(fposmod(a / TAU * 32.0, 32.0)) % 32
		var mx := 0.0
		for li in mini(int(f) + 2, 6):
			mx = maxf(mx, (levels[li] as PackedFloat32Array)[b])
		return mx
	var st := _st()
	var n := 7
	for i in n:
		var ac := TAU * i / n + (0.2 if side > 0.0 else -0.2)
		var span := TAU / n * 1.38
		var pos := func(u: float, v: float) -> Vector3:
			var w := pow(sin(PI * clampf(0.15 + 0.85 * pow(u, 0.8), 0.0, 1.0)), 0.55) + 0.02
			var s := v * 2.0 - 1.0
			var a := ac + s * span * 0.5 * w
			var y := y0 + 0.016 - u * 0.075
			var r: float = rad.call(a, y) + 0.008 + 0.022 * u * u + 0.006 * (1.0 - s * s) * sin(PI * u)
			return c + _dir(a) * r + Vector3(0, y - y0, 0)
		var att := func(u: float, v: float) -> Array:
			return _att(Vector2(u, v), Color(float(i) / n, 0, 0, K_LEAF))
		_sheet(st, 6, 5, pos, att)
	# the bellflower, hanging off her outer side a little to the front
	var ab := side * 1.25
	var top: Vector3 = c + _dir(ab) * (float(rad.call(ab, y0 - 0.05)) + 0.03) + Vector3(0, -0.05, 0)   # (from under the leaves' hem)
	var hinge := top
	var swing := _dir(ab)
	var stem := [top, top + _dir(ab) * 0.022 + Vector3(0, 0.008, 0), top + _dir(ab) * 0.038 - Vector3(0, 0.024, 0), top + _dir(ab) * 0.042 - Vector3(0, 0.05, 0)]
	var satt := func(u: float, v: float) -> Array:
		return _att(Vector2(u, v), Color(0, 0, 0, K_VINE), _c(hinge, 0.7), _c(swing, 0.22))
	_tube(st, stem, [0.0045, 0.0045, 0.004, 0.0036], 5, satt)
	var bc: Vector3 = stem[3]
	var bpos := func(u: float, v: float) -> Vector3:
		var b := TAU * v
		var scallop := 1.0 + 0.12 * pow(absf(cos(b * 2.5)), 3.0) * smoothstep(0.6, 1.0, u)
		var r := 0.022 * pow(sin(PI * 0.5 * u), 0.8) * scallop * (1.0 + 0.25 * smoothstep(0.75, 1.0, u)) + 0.002
		var y := -0.032 * u + 0.006 * smoothstep(0.8, 1.0, u) * (1.0 - absf(cos(b * 2.5)))
		return bc + Vector3(cos(b) * r, y, sin(b) * r)
	var batt := func(u: float, v: float) -> Array:
		return _att(Vector2(u, v), Color(0.5 + 0.5 * side, 0.0, 0, K_BELL), _c(hinge, 0.7), _c(swing, 0.22))
	_sheet(st, 6, 10, bpos, batt)
	# its glowing heart, just inside the mouth
	var gc := bc - Vector3(0, 0.047, 0)
	var gpos := func(u: float, v: float) -> Vector3:
		var t := u * PI
		var b := TAU * v
		return gc + Vector3(cos(b) * sin(t), cos(t), sin(b) * sin(t)) * 0.0065
	var gatt := func(_u: float, v: float) -> Array:
		return _att(Vector2(1.0, v), Color(0.5 + 0.5 * side, 1.0, 0, K_BELL), _c(hinge, 0.7), _c(swing, 0.22))
	_sheet(st, 4, 6, gpos, gatt, true)
	var m := st.commit()
	_cache[key] = m
	return m


# ================================================================ shaders: her clothes

# The shells over her body (piece 0: bodice, sash and petal peplum), arms (1: sleeves, petal caps, leaf cuffs) and legs
# (2: leggings with a vine up the outside, knee boots laced up the front). Drawn on her REST positions (CUSTOM0), so
# the pattern stays put on the cloth as she moves. Colours written as seen, made linear at the end. A glint climbs up
# her now and then and catches every bit of gold as it passes.
const CLOTH_SHADER := """
shader_type spatial;
render_mode cull_back, diffuse_burley;
uniform int piece = 0;
uniform float lift = 0.004;
uniform vec4 torso = vec4(0.41, 0.64, 0.97, 1.24);   // hips, waist, chest, neck (heights)
uniform vec4 arm = vec4(0.21, 0.45, 0.71, 1.107);    // shoulder, elbow, wrist (out from the middle), the arm's height
uniform vec4 leg = vec4(0.29, 0.145, 0.171, 0.29);   // knee, ankle (heights), the leg's middle (out), the boots' top
varying vec3 rp;
varying vec3 rn;

void vertex() {
	rp = CUSTOM0.xyz;
	rn = CUSTOM1.xyz;
	VERTEX += TANGENT * lift;
}

float fill(float d) {
	float w = max(fwidth(d), 1e-5);
	return 1.0 - smoothstep(-w, w, d);
}

float seg(vec2 p, vec2 a, vec2 b) {
	vec2 pa = p - a;
	vec2 ba = b - a;
	float t = clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0);
	return length(pa - ba * t);
}

// a petal hanging from y = 0 down to -len, half width w: full width at the top, rounding to a soft point
float sd_petal(vec2 p, float w, float len) {
	float t = clamp(-p.y / len, 0.0, 1.0);
	float hw = w * sqrt(max(1.0 - pow(max(t - 0.3, 0.0) / 0.7, 2.0), 0.0)) * (1.0 - 0.15 * t);
	return max(abs(p.x) - hw, max(p.y, -p.y - len));
}

// ---- a few sparkly green hearts (fixed spots on her outfit; the same on every screen)
float hh3(vec3 p) { p = fract(p * 0.1031); p += dot(p, p.zyx + 31.32); return fract((p.x + p.y) * p.z); }
float sd_heart(vec2 p) {
	// tip at (0, 0), lobes up to about y = 1.1, about 1.2 wide
	p.x = abs(p.x);
	if (p.y + p.x > 1.0) { return length(p - vec2(0.25, 0.75)) - 0.35355; }
	vec2 a = p - vec2(0.0, 1.0);
	vec2 b = p - 0.5 * max(p.x + p.y, 0.0);
	return sqrt(min(dot(a, a), dot(b, b))) * sign(p.x - p.y);
}
// q: offset from the heart's middle (metres of rest space, x across, y up); s: its height. Returns colour and
// coverage; edge: its thin metal rim; glow: what it gives off (glitter flakes twinkling, each on its own beat)
vec4 green_heart(vec2 q, float s, vec3 at, out float edge, out vec3 glow) {
	float d = sd_heart(q / s + vec2(0.0, 0.55)) * s;
	float fw = max(fwidth(d), 1e-5);
	float cov = 1.0 - smoothstep(-fw, fw, d);
	edge = 0.0;
	glow = vec3(0.0);
	if (d > 0.01) { return vec4(0.0); }
	edge = 1.0 - smoothstep(0.0022 - fw, 0.0022 + fw, abs(d + 0.0022));
	float t = clamp(q.y / s + 0.55, 0.0, 1.0);
	vec3 base = mix(vec3(0.03, 0.4, 0.17), vec3(0.32, 0.92, 0.5), smoothstep(0.0, 0.9, t));
	vec3 gc = floor(at * 380.0);
	float r = hh3(gc);
	float near = 1.0 - smoothstep(0.4, 1.2, length(fwidth(at * 380.0)));
	float tw = pow(max(sin(TIME * (1.3 + 2.2 * r) + r * 40.0), 0.0), 14.0) * step(0.5, r) * near;
	vec3 c = base * (0.82 + 0.36 * hh3(gc + 7.0) * near) + vec3(0.75, 1.0, 0.82) * tw;
	glow = (pow(vec3(0.6, 1.0, 0.72), vec3(2.2)) * (tw * 2.2 + 0.05) + pow(base, vec3(2.2)) * 0.18) * cov;
	return vec4(c, cov);
}

// a pointed leaf from y = 0 down to -len (narrow at both ends)
float sd_leaf(vec2 p, float w, float len) {
	float t = clamp(-p.y / len, 0.0, 1.0);
	float hw = w * pow(max(sin(3.1416 * pow(t, 0.8)), 0.0), 0.8);
	return max(abs(p.x) - hw, max(p.y, -p.y - len));
}

void fragment() {
	vec3 col = vec3(0.5);
	float h = 0.0;
	float gold = 0.0;
	float rough = 0.8;
	float sheen = 0.0;
	vec3 hglow = vec3(0.0);
	if (piece == 0) {
		float hips = torso.x;
		float waist = torso.y;
		float chest = torso.z;
		float neck = torso.w;
		float ang = atan(rp.x, rp.z);
		float rad = max(length(rp.xz), 0.1);
		float s = ang * rad;
		col = vec3(0.2, 0.36, 0.26);
		// a fishbone leaf-vein pattern pressed into the bodice
		float fbx = rp.y * 24.0 + abs(s) * 12.0;
		float fb = abs(fract(fbx) - 0.5);
		float fw = fwidth(fbx);
		float fbl = smoothstep(0.09 + fw, 0.0, fb) * clamp(1.0 - fw * 2.0, 0.0, 1.0);
		h = fbl * 0.0011;
		col *= 0.95 + 0.09 * fbl;
		float sh = 0.042;
		float dy = rp.y - waist;
		if (abs(dy) < sh) {
			// the sash: rose satin round the waist, its folds running round her, gold edging
			float fold = 0.5 + 0.5 * sin(dy / sh * 6.5 + s * 10.0 + sin(s * 23.0) * 0.6);
			col = mix(vec3(0.6, 0.27, 0.4), vec3(0.93, 0.62, 0.72), fold);
			h = fold * 0.002;
			rough = 0.38;
			sheen = 0.5;
			gold = fill(abs(abs(dy) - sh + 0.006) - 0.0032);
		} else if (dy < 0.0) {
			// below it: a peplum of petals, three overlapping rows, violet to lilac, a blush at the tips, gold edges
			float top = waist - sh;
			float pw = 0.05;
			float pl = 0.085;
			bool got = false;
			vec3 pc = col;
			for (int r = 0; r < 3; r++) {
				float y0 = top + 0.006 - float(r) * 0.05;
				float u = s / (pw * 1.75) + float(r) * 0.5;
				float cx = (fract(u) - 0.5) * pw * 1.75;
				vec2 q = vec2(cx, rp.y - y0);
				float d = sd_petal(q, pw, pl);
				if (d < 0.0) {
					float t = clamp(-(rp.y - y0) / pl, 0.0, 1.0);
					vec3 c = mix(vec3(0.38, 0.24, 0.58), vec3(0.78, 0.62, 0.95), t);
					c = mix(c, vec3(0.97, 0.76, 0.88), smoothstep(0.7, 1.0, t) * 0.6);
					c *= 0.92 + 0.08 * sin(cx / pw * 14.0 + t * 2.0);
					c = mix(c, c * 0.72, exp(-cx * cx / (pw * pw) * 70.0) * (1.0 - t * 0.7));
					pc = c;
					gold = fill(-d - 0.0035);
					h = 0.0025 + 0.0015 * t;
					got = true;
					break;
				}
			}
			col = got ? pc : col * 0.7;
		} else {
			// the bodice: laced up the front over a lilac under-layer, princess seams in gold thread, a vine
			// embroidered down her back, and a collar of leaves standing up round her neck
			float front = smoothstep(0.05, 0.35, rn.z);
			float x = rp.x;
			float y = rp.y;
			float lace_top = chest + 0.07;
			if (rp.z > 0.0 && y < lace_top) {
				float gap = fill(abs(x) - 0.012) * front;
				col = mix(col, vec3(0.6, 0.48, 0.78), gap);
				float step_y = 0.048;
				float y_lo = waist + sh;
				float k = floor((y - y_lo) / step_y);
				float y0 = y_lo + k * step_y + 0.012;
				float y1 = y0 + step_y;
				vec2 p2 = vec2(x, y);
				float lace = min(seg(p2, vec2(-0.027, y0), vec2(0.027, y1)), seg(p2, vec2(0.027, y0), vec2(-0.027, y1)));
				lace = min(lace, min(seg(p2, vec2(-0.027, y0 - step_y), vec2(0.027, y0)), seg(p2, vec2(0.027, y0 - step_y), vec2(-0.027, y0))));
				float lm = fill(lace - 0.003) * front * step(y, lace_top - 0.012);
				col = mix(col, vec3(0.97, 0.88, 0.66), lm);
				h += lm * 0.0025;
				float eye = min(abs(length(p2 - vec2(0.027, y0)) - 0.0055), abs(length(p2 - vec2(-0.027, y0)) - 0.0055));
				gold = max(gold, fill(eye - 0.0022) * front * step(y0, lace_top - 0.01));
				gold = max(gold, fill(abs(abs(x) - 0.016) - 0.0018) * front);
			}
			// princess seams, front and back: from her waist curving out toward the armholes
			float sx = 0.1 + 0.1 * pow(smoothstep(waist, chest + 0.16, y), 1.5);
			gold = max(gold, fill(abs(abs(x) - sx) - 0.0022) * step(y, chest + 0.15));
			// a vine down her back
			if (rp.z < 0.0) {
				float wv = 0.022 * sin(y * 32.0);
				float below = step(y, neck - 0.12);
				float vine = fill(abs(x - wv) - 0.003) * below;
				float lp = fract(y * 16.0) - 0.5;
				float lx = x - wv - sign(sin(y * 32.0 + 1.6)) * 0.016;
				float lf = fill(length(vec2(lx, lp * 0.056)) - 0.01) * below;
				col = mix(col, vec3(0.45, 0.68, 0.32), max(vine, lf));
				h += max(vine, lf) * 0.002;
			}
			// the collar: leaves standing up round her neck, gold-edged
			float yb = neck - 0.1;
			if (y > yb - 0.01) {
				float u = ang / 6.2832 * 18.0;
				float cx = (fract(u) - 0.5) * 0.07;
				vec2 q = vec2(cx, -(y - yb));
				float d = sd_leaf(q, 0.026, 0.11);
				if (d < 0.0) {
					float t = clamp((y - yb) / 0.11, 0.0, 1.0);
					col = mix(vec3(0.3, 0.52, 0.27), vec3(0.58, 0.78, 0.36), t);
					col = mix(col, col * 0.7, exp(-cx * cx * 4000.0));
					gold = max(gold, fill(-d - 0.003));
					h = 0.003;
				} else {
					col *= 0.8;
				}
			}
			// sparkly green hearts: high on the left of the bodice, a little one low on the right (two more on the skirt)
			float fz = smoothstep(0.25, 0.5, rn.z);
			vec4 spots[2] = vec4[](vec4(0.088, chest + 0.03, 0.062, fz), vec4(-0.074, waist + 0.085, 0.042, fz));
			for (int i = 0; i < 2; i++) {
				if (spots[i].w <= 0.0) { continue; }
				float ed;
				vec3 gl;
				vec4 hc = green_heart(vec2(x, y) - spots[i].xy, spots[i].z, rp, ed, gl);
				float k = hc.a * spots[i].w;
				col = mix(col, hc.rgb, k);
				gold = mix(gold, ed, k);
				h = mix(h, 0.002, k);
				sheen = mix(sheen, 0.5, k);
				hglow += gl * spots[i].w;
			}
		}
	} else if (piece == 1) {
		// sleeves: fitted, a fine rib along them, two rows of petals capping the shoulder, a cuff of leaves at the wrist
		float ax = abs(rp.x);
		float ay = rp.y - arm.w;
		float rr = max(length(vec2(ay, rp.z)), 0.04);
		float s = atan(ay, rp.z) * rr;
		col = vec3(0.18, 0.31, 0.23);
		float rib = sin(s * 260.0);
		col *= 0.95 + 0.05 * rib * clamp(1.0 - fwidth(s * 260.0) * 0.4, 0.0, 1.0);
		float along = ax - (arm.x - 0.035);
		for (int r = 1; r >= 0; r--) {
			float x0 = float(r) * 0.065;
			float u = s / 0.07 + float(r) * 0.5;
			float cx = (fract(u) - 0.5) * 0.07;
			vec2 q = vec2(cx, -(along - x0));
			float d = sd_petal(q, 0.04, 0.1);
			if (d < 0.0 && along > x0) {
				float t = clamp((along - x0) / 0.1, 0.0, 1.0);
				col = mix(vec3(0.4, 0.26, 0.6), vec3(0.8, 0.64, 0.96), t);
				col = mix(col, vec3(0.97, 0.77, 0.88), smoothstep(0.7, 1.0, t) * 0.5);
				col = mix(col, col * 0.75, exp(-cx * cx * 2500.0) * (1.0 - t));
				gold = fill(-d - 0.003);
				h = 0.002 + 0.002 * t;
			}
		}
		float wc = ax - (arm.z - 0.085);
		if (wc > 0.0) {
			float u = s / 0.06;
			float cx = (fract(u) - 0.5) * 0.06;
			float d = sd_leaf(vec2(cx, -wc), 0.024, 0.085);
			col = d < 0.0 ? mix(vec3(0.3, 0.5, 0.26), vec3(0.55, 0.75, 0.34), wc / 0.085) : col * 0.75;
			gold = max(gold, d < 0.0 ? fill(-d - 0.0028) : fill(abs(wc - 0.004) - 0.003));
			h = d < 0.0 ? 0.003 : h;
		}
	} else {
		// legs: leggings above the boots, the boots below
		float lx = abs(rp.x) - leg.z;
		float y = rp.y;
		float ang = atan(lx, rp.z - 0.01);
		float rr = max(length(vec2(lx, rp.z - 0.01)), 0.04);
		float s = ang * rr;
		float top = leg.w;
		if (y > top) {
			col = vec3(0.17, 0.13, 0.21);
			// quilted diamonds, faint
			float q1 = abs(fract(y * 16.0 + s * 16.0) - 0.5);
			float q2 = abs(fract(y * 16.0 - s * 16.0) - 0.5);
			float ql = smoothstep(0.06, 0.0, min(q1, q2)) * clamp(1.0 - fwidth(y * 16.0) * 2.0, 0.0, 1.0);
			col *= 1.0 - 0.18 * ql;
			h = (1.0 - ql) * 0.0012;
			sheen = 0.25;
			// a vine embroidered up the outer side, leaves off it
			float vx = s - (1.5708 * rr + 0.018 * sin(y * 30.0));
			float vine = fill(abs(vx) - 0.0028);
			float lp = fract(y * 14.0) - 0.5;
			float lf = fill(length(vec2(vx - sign(sin(y * 30.0)) * 0.014, lp * 0.063)) - 0.0085);
			col = mix(col, vec3(0.42, 0.66, 0.32), max(vine, lf));
			h += max(vine, lf) * 0.0018;
		} else {
			// boots: dark chestnut leather, laced up the front, a stitched sole, a gold-stitched top
			float grain = fract(sin(dot(floor(rp * 380.0), vec3(12.9898, 78.233, 37.719))) * 43758.5453);
			col = vec3(0.32, 0.19, 0.17) * (0.93 + 0.1 * grain * clamp(1.0 - fwidth(rp.y * 380.0) * 0.5, 0.0, 1.0));
			rough = 0.55;
			sheen = 0.35;
			float front = smoothstep(0.1, 0.45, rn.z) * step(0.0, rp.z);
			float ankle = leg.y;
			if (front > 0.0 && y > ankle - 0.04 && y < top - 0.018) {
				float x = s;
				float tongue = fill(abs(x) - 0.024);
				col = mix(col, vec3(0.42, 0.28, 0.24), tongue * front);
				float step_y = 0.036;
				float k = floor((y - ankle + 0.04) / step_y);
				float y0 = ankle - 0.04 + k * step_y + 0.01;
				float y1 = y0 + step_y;
				vec2 p2 = vec2(x, y);
				float lace = min(seg(p2, vec2(-0.026, y0), vec2(0.026, y1)), seg(p2, vec2(0.026, y0), vec2(-0.026, y1)));
				float lm = fill(lace - 0.0028) * front * step(y1, top - 0.012);
				col = mix(col, vec3(0.93, 0.84, 0.66), lm);
				h += lm * 0.0025;
				float eye = min(length(p2 - vec2(0.027, y0)), length(p2 - vec2(-0.027, y0)));
				gold = max(gold, fill(eye - 0.0048) * front * step(y0, top - 0.02));
			}
			if (y < 0.035) {
				col = vec3(0.13, 0.09, 0.08);
				rough = 0.8;
			}
			float stitch = fill(abs(y - 0.046) - 0.0018) * step(0.5, fract(s * 90.0 + rp.z * 90.0));
			gold = max(gold, stitch * 0.8);
			gold = max(gold, fill(abs(y - (top - 0.008)) - 0.0022));
		}
	}
	float glint = exp(-pow(abs((rp.y - (fract(TIME * 0.11) * 2.6 - 0.2)) * 22.0), 2.0));
	vec3 gc = vec3(0.98, 0.78, 0.38);
	col = mix(col, gc, gold);
	ALBEDO = pow(max(col, vec3(0.0)), vec3(2.2));
	ROUGHNESS = mix(rough, 0.3, gold);
	METALLIC = gold * 0.5;
	SPECULAR = mix(0.35 + sheen * 0.3, 0.7, gold);
	RIM = sheen * 0.4;
	RIM_TINT = 0.6;
	EMISSION = pow(max(gc, vec3(0.0)), vec3(2.2)) * gold * (0.06 + glint * 0.9) + hglow;
	vec3 dpx = dFdx(VERTEX);
	vec3 dpy = dFdy(VERTEX);
	vec3 r1 = cross(dpy, NORMAL);
	vec3 r2 = cross(NORMAL, dpx);
	float det = dot(dpx, r1);
	float hh = h + gold * 0.0015;
	vec3 g = sign(det) * (dFdx(hh) * r1 + dFdy(hh) * r2);
	NORMAL = normalize(abs(det) * NORMAL - g * 1.5);
}
"""

# The skirt's petals (both layers, one skinned mesh): violet deepening at the waist, lilac, blushing at the tips, a gold
# rim, a midrib and fine veins; the inner layer paler. The hem stirs (each petal its own phase).
const SKIRT_SHADER := """
shader_type spatial;
render_mode cull_disabled, diffuse_burley;
varying vec2 puv;
varying vec4 pc;
const int PETALS = 9;   // (SKIRT_PETALS)
// ---- a few sparkly green hearts (fixed spots on her outfit; the same on every screen)
float hh3(vec3 p) { p = fract(p * 0.1031); p += dot(p, p.zyx + 31.32); return fract((p.x + p.y) * p.z); }
float sd_heart(vec2 p) {
	// tip at (0, 0), lobes up to about y = 1.1, about 1.2 wide
	p.x = abs(p.x);
	if (p.y + p.x > 1.0) { return length(p - vec2(0.25, 0.75)) - 0.35355; }
	vec2 a = p - vec2(0.0, 1.0);
	vec2 b = p - 0.5 * max(p.x + p.y, 0.0);
	return sqrt(min(dot(a, a), dot(b, b))) * sign(p.x - p.y);
}
// q: offset from the heart's middle (metres of rest space, x across, y up); s: its height. Returns colour and
// coverage; edge: its thin metal rim; glow: what it gives off (glitter flakes twinkling, each on its own beat)
vec4 green_heart(vec2 q, float s, vec3 at, out float edge, out vec3 glow) {
	float d = sd_heart(q / s + vec2(0.0, 0.55)) * s;
	float fw = max(fwidth(d), 1e-5);
	float cov = 1.0 - smoothstep(-fw, fw, d);
	edge = 0.0;
	glow = vec3(0.0);
	if (d > 0.01) { return vec4(0.0); }
	edge = 1.0 - smoothstep(0.0022 - fw, 0.0022 + fw, abs(d + 0.0022));
	float t = clamp(q.y / s + 0.55, 0.0, 1.0);
	vec3 base = mix(vec3(0.03, 0.4, 0.17), vec3(0.32, 0.92, 0.5), smoothstep(0.0, 0.9, t));
	vec3 gc = floor(at * 380.0);
	float r = hh3(gc);
	float near = 1.0 - smoothstep(0.4, 1.2, length(fwidth(at * 380.0)));
	float tw = pow(max(sin(TIME * (1.3 + 2.2 * r) + r * 40.0), 0.0), 14.0) * step(0.5, r) * near;
	vec3 c = base * (0.82 + 0.36 * hh3(gc + 7.0) * near) + vec3(0.75, 1.0, 0.82) * tw;
	glow = (pow(vec3(0.6, 1.0, 0.72), vec3(2.2)) * (tw * 2.2 + 0.05) + pow(base, vec3(2.2)) * 0.18) * cov;
	return vec4(c, cov);
}


void vertex() {
	puv = UV;
	pc = COLOR;
	float w = UV.x * UV.x;
	float ph = COLOR.g * 37.0 + COLOR.r * 2.0;
	VERTEX += NORMAL * w * 0.016 * (0.7 * sin(TIME * 1.5 + ph) + 0.3 * sin(TIME * 2.6 + ph * 1.3 + UV.y * 3.0));
}

void fragment() {
	float u = puv.x;
	float s = puv.y * 2.0 - 1.0;
	float inner = pc.r;
	vec3 base = mix(vec3(0.3, 0.17, 0.48), vec3(0.62, 0.5, 0.82), inner);
	vec3 mid = mix(vec3(0.66, 0.5, 0.92), vec3(0.88, 0.76, 0.98), inner);
	vec3 tip = vec3(0.98, 0.78, 0.9);
	vec3 col = mix(base, mid, smoothstep(0.0, 0.6, u));
	col = mix(col, tip, smoothstep(0.65, 1.0, u) * 0.55);
	col *= 0.93 + 0.07 * sin(s * 16.0 + u * 3.0);
	col = mix(col, col * 0.7, exp(-s * s * 70.0) * (1.0 - u * 0.6));
	float edge = smoothstep(0.86, 0.94, abs(s)) * step(0.06, u) * (1.0 - inner * 0.5);
	vec3 gold = vec3(0.98, 0.8, 0.42);
	// a sparkly green heart on two of the outer petals (front left, back right), the petal's own shape, roughly metres
	vec3 hglow = vec3(0.0);
	float pi = pc.g * float(PETALS);
	if (inner < 0.5 && (abs(pi - 1.0) < 0.1 || abs(pi - 6.0) < 0.1)) {
		float ed;
		vec4 hc = green_heart(vec2(s * 0.05, (0.5 - u) * 0.16), 0.05, vec3(puv * vec2(0.16, 0.1), pc.g), ed, hglow);
		col = mix(col, hc.rgb, hc.a);
		edge = max(edge * (1.0 - hc.a), ed * hc.a);
	}
	col = mix(col, gold, edge);
	ALBEDO = pow(max(col, vec3(0.0)), vec3(2.2));
	ROUGHNESS = mix(0.62, 0.3, edge);
	METALLIC = edge * 0.4;
	SPECULAR = 0.4;
	BACKLIGHT = pow(max(col, vec3(0.0)), vec3(2.2)) * 0.3;
	RIM = 0.25;
	RIM_TINT = 0.5;
	EMISSION = pow(max(gold, vec3(0.0)), vec3(2.2)) * edge * 0.06 + hglow;
}
"""
