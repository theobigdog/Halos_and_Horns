# The graveyard's small things, hand-built (Ted, Dec 9 night: "finish up the remaining props and structures"):
# the skull and the skull candle, the four pumpkins and the two jack-o'lanterns (the ribcage and the loose bones are
# graveyard_bones.gd's, Dec 20). They replace the KayKit models of the same ids, at the same catalog size and
# footprint, and keep their read (players know these props): a skull as big as a pumpkin, squat ribbed pumpkins.
#
#   Skulls: the Demon Den's own anatomy (den_skull.gd, den_skeleton.gd: called, never edited), built at life size in
#     the mesh and drawn bigger by the MeshInstance's scale, so the shader's grain, growth lines and stains stay
#     life-sized on a bone of any size. The bone shader here adds what a graveyard does to bone: earth on what
#     touched the ground, moss and lichen on what faces up. The skull candle's crown is broken away (a jagged edge,
#     the bone's thickness along it), old wax pooled in the bowl, three candles: "light" kind as the jacks are.
#   Pumpkins: a ribbed rind (uneven lobes, grooves running into the dimples top and bottom), a real stalk (ribbed,
#     twisted, flared and corky where it joins, a dry cut end). The rind's streaks, speckles, scars and the pale
#     spot it sat on are the shader's.
#   Jack-o'-lanterns: the pumpkin is hollow (a rind about 5 cm thick) and the face is cut THROUGH it: the surface is
#     a grid in (round, up) that is clipped against the face's holes cell by cell (Geometry2D), the same holes for
#     the outside and the scraped inside, and the cut walls between them are pale flesh with the rind's skin at the
#     outer edge. The lid is cut free with a zigzag kerf. A candle stands inside; lit, the flesh glows from it.
#     E action ("light" kind): flame_spots on the root, the flame is a mesh marked "own_flame", and the flesh and
#     wax swap their "lit_mat" / "unlit_mat". Models._add_glow gives the OmniLight (Models.LIT).
#
# Every mesh is made once and shared; every MeshInstance has the same name on every copy. Colours are written as
# seen and turned linear once in the shader. No particles, no instance uniforms.
extends RefCounted

const MossGL = preload("res://scripts/moss_glsl.gd")   # (Dec 14: fuzzy moss)
const DenSkull = preload("res://scripts/den_skull.gd")
const DenSkeleton = preload("res://scripts/den_skeleton.gd")
const FlameFX = preload("res://scripts/flame_fx.gd")

static var live := true

const BUILDERS := {
	"halloween/pumpkin_orange": "_pumpkin",
	"halloween/pumpkin_orange_small": "_pumpkin",
	"halloween/pumpkin_yellow": "_pumpkin",
	"halloween/pumpkin_yellow_small": "_pumpkin",
	"halloween/pumpkin_orange_jackolantern": "_jack",
	"halloween/pumpkin_yellow_jackolantern": "_jack",
	"halloween/skull": "_bone",
	"halloween/skull_candle": "_skull_candle",
}

static var _meshes := {}
static var _mats := {}
static var _shader: Shader

# ---------------------------------------------------------------- materials

const SHADER := """
shader_type spatial;
render_mode diffuse_burley;
uniform int mode = 0;          // 0 bone, 1 rind, 2 flesh, 3 stalk, 4 wax, 5 flame
uniform float lit = 0.0;       // flesh / wax: the candle is burning
uniform vec3 candle = vec3(0.0);   // flesh: where the flame is (model space)
uniform float reach = 0.5;     // flesh: how far its light carries (model space)
varying vec3 lp;
varying vec3 ln;

float h3(vec3 p) {
	p = fract(p * 0.1031);
	p += dot(p, p.zyx + 31.32);
	return fract((p.x + p.y) * p.z);
}
float n3(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	vec3 j = floor(i + 1.5);   // (not i + 1.0: rounded another way than the neighbour's own i, h3 jumps, worst along 0: see fine_shaders.gd)
	return mix(mix(mix(h3(i), h3(vec3(j.x, i.yz)), f.x), mix(h3(vec3(i.x, j.y, i.z)), h3(vec3(j.xy, i.z)), f.x), f.y),
			mix(mix(h3(vec3(i.xy, j.z)), h3(vec3(j.x, i.y, j.z)), f.x), mix(h3(vec3(i.x, j.yz)), h3(j), f.x), f.y), f.z);
}
float fbm(vec3 p) {
	return n3(p) * 0.55 + n3(p * 2.03 + 7.1) * 0.3 + n3(p * 4.1 + 3.7) * 0.15;
}

""" + MossGL.LIB + """
void vertex() {
	lp = VERTEX;
	ln = NORMAL;
	if (mode == 5) {
		// the flame leans, shivers and reaches, its tip most (the colour's alpha), each copy to its own time
		vec3 o = MODEL_MATRIX[3].xyz;
		float ph = o.x * 3.1 + o.z * 1.7 + o.y * 2.3 + COLOR.r * 17.0;
		float gust = 0.6 + 0.4 * sin(TIME * 2.3 + ph * 1.7);
		float a = COLOR.a * COLOR.a;
		VERTEX.x += a * 0.012 * sin(TIME * 6.1 + ph) * gust;
		VERTEX.z += a * 0.010 * sin(TIME * 4.7 + ph * 2.1) * gust;
		VERTEX.y += COLOR.a * (0.008 * sin(TIME * 9.0 + ph * 0.7) + 0.005 * sin(TIME * 3.1 + ph));
	}
}

void fragment() {
	vec3 col = COLOR.rgb;
	vec3 emit = vec3(0.0);
	float rough = 0.7;
	float spec = 0.4;
	float height = 0.0;
	vec3 n = normalize(ln);
	if (mode == 0) {
		// old bone (life-size model space): growth lines, hairline cracks, brown where it grew from (UV.y under
		// ~0.45, the Den's rule), grey weathering, pits; earth where it lay on the ground, moss and lichen on top
		float u = UV.y;
		float g = n3(lp * 90.0);
		float g2 = n3(lp * 370.0);
		float fine = 0.5 + 0.5 * sin(u * 70.0 + g * 5.0);
		float crack = (1.0 - smoothstep(0.0, 0.02, abs(n3(lp * vec3(210.0, 90.0, 210.0)) - 0.5))) * smoothstep(0.58, 0.72, n3(lp * 50.0 + 3.0)) * 0.6;
		col *= (0.8 + 0.28 * g) * (0.93 + 0.07 * fine);
		col = mix(col, col * vec3(0.55, 0.4, 0.25), max(smoothstep(0.45, 0.0, u) * 0.4, smoothstep(0.55, 0.8, n3(lp * 33.0 + 7.0)) * 0.3));
		col = mix(col, col * vec3(0.82, 0.82, 0.78), smoothstep(0.5, 0.8, n3(lp * 21.0 + 2.0)) * 0.4);
		float pit = smoothstep(0.75, 0.9, n3(lp * 700.0)) * (0.3 + 0.7 * smoothstep(0.5, 0.15, u));
		col *= (1.0 - crack * 0.55) * (1.0 - pit * 0.45);
		// earth: on the underside and the lowest few centimetres (life size), in blotches
		float low = 1.0 - smoothstep(0.0, 0.028, lp.y + 0.01 * (n3(lp * 60.0) - 0.5));
		float dirt = clamp(low * (0.55 + 0.6 * n3(lp * 80.0)) + smoothstep(-0.3, -0.9, n.y) * 0.35, 0.0, 1.0);
		col = mix(col, vec3(0.27, 0.21, 0.15) * (0.8 + 0.4 * g2), dirt * 0.75);
		// lichen crusts (pale grey-green rosettes) and a little moss on what faces up
		float up = smoothstep(0.25, 0.85, n.y);
		float lich = smoothstep(0.71, 0.77, fbm(lp * 55.0 + 11.0)) * up;
		col = mix(col, mix(vec3(0.62, 0.64, 0.5), vec3(0.75, 0.72, 0.52), n3(lp * 400.0)), lich * 0.5);
		float moss = smoothstep(0.72, 0.8, fbm(lp * 30.0 + 5.0) + 0.06 * up) * up * (0.4 + 0.6 * smoothstep(0.5, 0.15, u));
		vec2 mq = moss_q(lp, n);   // (Dec 14: fuzzy, moss_glsl.gd)
		float mzh;
		vec4 mzf = moss_fuzz(mq, moss, max(fwidth(mq.x), fwidth(mq.y)), vec3(0.16, 0.24, 0.07), vec3(0.32, 0.4, 0.12), mzh);
		moss = mzf.a;
		col = mix(col, mzf.rgb, moss * 0.6);
		rough = mix(0.45 + 0.2 * g2, 0.92, max(moss, dirt));
		spec = 0.45;
		height = (fine * 0.0012 - crack * 0.003 + g2 * 0.0012 - pit * 0.0015 + mzh * 0.6) * 0.25;
	} else if (mode == 1) {
		// pumpkin rind (metres at the model's own size): fine streaks down the lobes, pale freckles, the odd corky
		// scar, the pale ground spot it grew on and earth on its underside, waxy
		float v = UV.y;
		float a = UV.x * 6.28318;
		// (laid round a ring, not along UV.x: that starts again where the skin meets itself, a dotted line down one groove)
		vec2 rd = vec2(cos(a), sin(a));
		float streak = n3(vec3(rd * 41.4, v * 7.0)) * 0.6 + n3(vec3(rd * 97.0, v * 13.0 + 3.0)) * 0.4;
		col *= 0.86 + 0.24 * streak;
		col *= 0.9 + 0.14 * n3(lp * 9.0);
		float freck = smoothstep(0.82, 0.9, n3(lp * 170.0)) * 0.5;
		col = mix(col, col * vec3(1.15, 1.12, 0.9) + 0.05, freck);
		float scar = smoothstep(0.75, 0.79, fbm(lp * 14.0 + 31.0)) * smoothstep(0.08, 0.3, v) * smoothstep(0.9, 0.7, v);
		float cork = n3(lp * 260.0);
		col = mix(col, vec3(0.62, 0.5, 0.32) * (0.75 + 0.4 * cork), scar * 0.6);
		float ground = (1.0 - smoothstep(0.05, 0.2, v + 0.05 * n3(lp * 20.0)));
		col = mix(col, col * vec3(0.95, 0.95, 0.7) + vec3(0.12, 0.1, 0.02), ground * 0.55);
		float earth = (1.0 - smoothstep(0.0, 0.07, v + 0.04 * n3(lp * 30.0))) * (0.5 + 0.5 * n3(lp * 70.0));
		col = mix(col, vec3(0.3, 0.23, 0.15), earth * 0.6);
		rough = 0.38 + 0.16 * streak + 0.4 * scar + 0.3 * earth;
		spec = 0.55 - 0.3 * scar;
		// (what runs by faster than the pixels has no slope to show: down a groove's wall seen edge-on it came out as black dashes)
		vec2 rw = fwidth(rd);
		float pw = length(fwidth(lp));
		height = streak * 0.0008 * (1.0 - smoothstep(0.002, 0.009, max(rw.x, rw.y))) + (scar * cork * 0.002 + freck * 0.0004) * (1.0 - smoothstep(0.0012, 0.004, pw));
	} else if (mode == 2) {
		// pumpkin flesh: COLOR.a 1 = the scraped inside (fibres, a few seeds left), under 1 = a fresh cut wall
		// (UV.y 0 at the outside: the skin's band, then the flesh). Lit, the candle shines through it.
		float cut = 1.0 - step(0.99, COLOR.a);
		float fib = n3(vec3(lp.x * 30.0, lp.y * 160.0, lp.z * 30.0)) * 0.6 + n3(lp * 70.0) * 0.4;
		col *= 0.82 + 0.3 * fib;
		float seed = smoothstep(0.86, 0.9, n3(lp * vec3(26.0, 13.0, 26.0) + 5.0)) * (1.0 - cut);
		col = mix(col, vec3(0.93, 0.87, 0.68), seed);
		float skin = cut * (1.0 - smoothstep(0.05, 0.09, UV.y));
		col = mix(col, vec3(0.75, 0.33, 0.05), skin * 0.85);
		rough = mix(0.62 - 0.2 * fib, 0.42, cut);
		spec = 0.35;
		height = fib * 0.0012 * (1.0 - cut) + seed * 0.0015;
		col *= mix(1.0, 0.36, (1.0 - cut) * (1.0 - lit));   // (unlit, the hollow inside is in its own shade)
		float d = length(lp - candle) / reach;
		float shine = lit * (1.0 / (0.6 + 2.5 * d * d)) * (0.85 + 0.15 * sin(TIME * 7.3 + lp.y * 3.0) * sin(TIME * 2.9 + 1.0));
		emit = col * vec3(1.0, 0.62, 0.25) * shine * (cut > 0.5 ? 1.2 * (1.0 - skin) : 1.0);
	} else if (mode == 3) {
		// the stalk: woody ridges along it (UV.x round, UV.y along), dry and corky, its cut end pale
		float along = UV.y;
		float rid = 0.5 + 0.5 * cos(UV.x * 6.28318 * 18.0 + n3(lp * 40.0) * 3.0);
		float g = n3(vec3(cos(UV.x * 6.28318) * 14.3, sin(UV.x * 6.28318) * 14.3, along * 12.0));   // (round a ring: no seam)
		col *= (0.8 + 0.3 * g) * (0.88 + 0.16 * rid);
		float corky = smoothstep(0.55, 0.75, n3(lp * 120.0)) * 0.6;
		col = mix(col, vec3(0.6, 0.55, 0.42), corky);
		rough = 0.78;
		spec = 0.25;
		height = rid * 0.0012 + g * 0.0008 - corky * 0.0006;
	} else if (mode == 4) {
		// wax: smooth, lumpy runs, lit near the flame from inside (COLOR.a: how near the top)
		float lump = n3(lp * 160.0);
		col *= 0.9 + 0.08 * n3(lp * 40.0) + 0.05 * lump;
		rough = 0.5 + 0.15 * lump;
		spec = 0.3;
		emit = col * vec3(1.0, 0.62, 0.3) * (0.02 + lit * 0.8 * pow(max(COLOR.a, 0.0), 3.0));
		height = lump * 0.0004;
	} else if (mode == 5) {
		// a flame: blue at the wick, white-gold in its body, amber at the tip
		col = vec3(0.0);
		emit = mix(vec3(1.0, 0.85, 0.45), vec3(1.0, 0.42, 0.07), smoothstep(0.3, 1.0, COLOR.a));
		emit = mix(vec3(0.35, 0.3, 0.55), emit, smoothstep(0.0, 0.08, COLOR.a));
		emit *= 1.25 + 0.2 * sin(TIME * 9.0 + lp.x * 40.0 + lp.z * 31.0);
		rough = 1.0;
		spec = 0.0;
	}
	ALBEDO = pow(clamp(col, vec3(0.0), vec3(1.0)), vec3(2.2));
	EMISSION = pow(max(emit, vec3(0.0)), vec3(2.2)) * (mode == 5 ? 2.4 : 1.6);
	ROUGHNESS = clamp(rough, 0.04, 1.0);
	SPECULAR = spec;
	// (every pixel takes its slopes, the flat ones too: taken only where the height was not 0 they were rubbish along
	// the edge of every line, which broke up into dashes)
	{
		vec3 dpx = dFdx(VERTEX);
		vec3 dpy = dFdy(VERTEX);
		vec3 r1 = cross(dpy, NORMAL);
		vec3 r2 = cross(NORMAL, dpx);
		float det = dot(dpx, r1);
		// (nor steeper than a dent can be; and in a sharp groove the smoothed normal can lie flat along the facet: det goes
		// through 0 there and the slope flips from side to side)
		float hold = min(1.0, abs(det) * 0.6 / max(length(dFdx(height) * r1 + dFdy(height) * r2), 1e-14));
		hold *= smoothstep(0.15, 0.5, abs(det) / max(length(cross(dpx, dpy)), 1e-14));
		r1 *= hold;
		r2 *= hold;
		vec3 grad = sign(det) * (dFdx(height) * r1 + dFdy(height) * r2);
		vec3 bent = abs(det) * NORMAL - grad;
		NORMAL = dot(bent, bent) > 0.0 ? normalize(bent) : NORMAL;
	}
}
"""

const MODES := {"bone": 0, "rind": 1, "flesh": 2, "flesh_lit": 2, "stalk": 3, "wax": 4, "wax_lit": 4, "flame": 5}


# One material per bucket (warm-up: material(b) for every b in MODES).
static func material(bucket: String) -> ShaderMaterial:
	if not _mats.has(bucket):
		if _shader == null:
			_shader = load("res://scripts/shader_ahead.gd").of(SHADER)
		var m := ShaderMaterial.new()
		m.shader = _shader
		m.set_shader_parameter("mode", MODES.get(bucket, 0))
		m.set_shader_parameter("lit", 1.0 if bucket.ends_with("_lit") else 0.0)
		if bucket.begins_with("flesh"):
			m.set_shader_parameter("candle", JACK_FLAME)
			m.set_shader_parameter("reach", 0.42)
		_mats[bucket] = m
	return _mats[bucket]


# ---------------------------------------------------------------- a mesh in the making

class Mk:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var uv := PackedVector2Array()
	var ix := PackedInt32Array()

	func put(p: Vector3, nn: Vector3, col: Color, u := Vector2.ZERO) -> int:
		v.append(p)
		n.append(nn)
		c.append(col)
		uv.append(u)
		return v.size() - 1

	# a triangle whose front faces `out` (Godot's front faces wind clockwise seen from the front)
	func tri(a: int, b: int, d: int, out: Vector3) -> void:
		if (v[b] - v[a]).cross(v[d] - v[a]).dot(out) > 0.0:
			ix.append_array([a, d, b])
		else:
			ix.append_array([a, b, d])

	# normals from the faces round each corner (for parts put with zero normals)
	func smooth_from(first: int) -> void:
		var acc := {}
		for t in range(0, ix.size(), 3):
			var a := ix[t]
			if a < first:
				continue
			var fn := (v[ix[t + 2]] - v[a]).cross(v[ix[t + 1]] - v[a])
			for k in 3:
				var i := ix[t + k]
				n[i] = n[i] + fn
		for i in range(first, v.size()):
			n[i] = n[i].normalized() if n[i].length() > 1e-12 else Vector3.UP

	func mesh() -> ArrayMesh:
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = v
		arr[Mesh.ARRAY_NORMAL] = n
		arr[Mesh.ARRAY_COLOR] = c
		arr[Mesh.ARRAY_TEX_UV] = uv
		arr[Mesh.ARRAY_INDEX] = ix
		var out := ArrayMesh.new()
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		return out


static func _add(root: Node3D, nm: String, mesh: Mesh, bucket: String, scale := 1.0, collide := true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = nm
	mi.mesh = mesh
	mi.material_override = material(bucket)
	mi.scale = Vector3.ONE * scale
	if not collide:
		mi.set_meta("no_collide", true)
	root.add_child(mi)
	return mi


static func _rng(key: String) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = hash(key)
	return r


# A tube along pts (radius per point, colour per point), `sides` round, UV = (round, along); `ribs` ridges round it
# `rib` deep (a share of the radius), twisting `twist` radians end to end; cap 1 first end, 2 last, 3 both.
static func _tube(m: Mk, pts: Array, radii: Array, cols: Array, sides: int, ribs := 0, rib := 0.0, twist := 0.0, cap := 0, cap_col := Color(-1, 0, 0)) -> void:
	var first := m.v.size()
	var cnt := pts.size()
	var side := Vector3.RIGHT
	var rings := []
	for i in cnt:
		var tg: Vector3 = ((pts[mini(i + 1, cnt - 1)] as Vector3) - (pts[maxi(i - 1, 0)] as Vector3)).normalized()
		side = side - tg * side.dot(tg)
		if side.length() < 0.05:
			side = tg.cross(Vector3.FORWARD if absf(tg.z) < 0.9 else Vector3.UP)
		side = side.normalized()
		var up := tg.cross(side)
		var row := []
		var t := float(i) / (cnt - 1)
		for j in sides + 1:
			var a := TAU * j / sides
			var r: float = radii[i]
			if ribs > 0:
				r *= 1.0 - rib * (0.5 - 0.5 * cos(ribs * a + twist * t))
			row.append(m.put(pts[i] + (side * cos(a) + up * sin(a)) * r, Vector3.ZERO, cols[i], Vector2(float(j) / sides, t)))
		rings.append(row)
	for i in cnt - 1:
		for j in sides:
			var a: int = rings[i][j]
			var b: int = rings[i + 1][j]
			var cc: int = rings[i + 1][j + 1]
			var d: int = rings[i][j + 1]
			var mid: Vector3 = ((pts[i] as Vector3) + (pts[i + 1] as Vector3)) * 0.5
			var out := (m.v[a] + m.v[cc]) * 0.5 - mid
			m.tri(a, b, cc, out)
			m.tri(a, cc, d, out)
	m.smooth_from(first)
	for e in [0, cnt - 1]:
		if cap & (1 if e == 0 else 2) == 0:
			continue
		var away: Vector3 = ((pts[0] as Vector3) - (pts[1] as Vector3)) if e == 0 else ((pts[cnt - 1] as Vector3) - (pts[cnt - 2] as Vector3))
		away = away.normalized()
		var cc2: Color = cols[e] if cap_col.r < 0.0 else cap_col
		var centre := m.put(pts[e], away, cc2, Vector2(0.5, 1.0 if e > 0 else 0.0))
		var ring := []
		for j in sides + 1:
			ring.append(m.put(m.v[rings[e][j]], away, cc2, Vector2(float(j) / sides, 1.0 if e > 0 else 0.0)))
		for j in sides:
			m.tri(centre, ring[j], ring[j + 1], away)


# A lathe round the y axis at `at`: prof = [[radius, y, colour], ...] from bottom to top; smooth.
static func _lathe(m: Mk, prof: Array, at: Vector3, sides: int, uv_y := 0.0) -> void:
	var first := m.v.size()
	var rows := []
	for i in prof.size():
		var row := []
		for j in sides + 1:
			var a := TAU * j / sides
			var r: float = prof[i][0]
			row.append(m.put(at + Vector3(cos(a) * r, float(prof[i][1]), sin(a) * r), Vector3.ZERO, prof[i][2], Vector2(float(j) / sides, uv_y)))
		rows.append(row)
	for i in prof.size() - 1:
		for j in sides:
			var a := TAU * (j + 0.5) / sides
			var d := Vector3(cos(a), 0, sin(a))
			var dr: float = float(prof[i + 1][0]) - float(prof[i][0])
			var dy: float = float(prof[i + 1][1]) - float(prof[i][1])
			var out := d * dy - Vector3.UP * dr
			if out.length() < 1e-9:
				out = Vector3.UP * signf(dy + 1e-6)
			m.tri(rows[i][j], rows[i + 1][j], rows[i + 1][j + 1], out)
			m.tri(rows[i][j], rows[i + 1][j + 1], rows[i][j + 1], out)
	m.smooth_from(first)


# ================================================================ pumpkins

# KayKit: pumpkin 0.751 x 0.525 x 0.751, small 0.45 x 0.413 x 0.45, jack-o'-lantern 1.125 x 0.975 x 1.05.
# R = widest radius, H = the body's height (the stalk stands over it), lobes, how deep the grooves cut (share of R),
# the stalk's [height, radius, lean], the face (jacks), seed; zs = depth over width (the jacks are a little oval).
const PUMPKINS := {
	"pumpkin_orange": {"R": 0.375, "H": 0.52, "lobes": 9, "depth": 0.12, "stalk": [0.15, 0.034, 0.5], "kind": "orange"},
	"pumpkin_orange_small": {"R": 0.225, "H": 0.4, "lobes": 8, "depth": 0.1, "stalk": [0.12, 0.024, -0.6], "kind": "orange"},
	"pumpkin_yellow": {"R": 0.375, "H": 0.515, "lobes": 10, "depth": 0.12, "stalk": [0.15, 0.034, -0.4], "kind": "yellow"},
	"pumpkin_yellow_small": {"R": 0.225, "H": 0.4, "lobes": 8, "depth": 0.1, "stalk": [0.12, 0.024, 0.8], "kind": "yellow"},
	"pumpkin_orange_jackolantern": {"R": 0.5625, "H": 1.1, "zs": 0.933, "lobes": 11, "depth": 0.08, "stalk": [0.16, 0.05, 0.3], "kind": "orange", "face": 1},
	"pumpkin_yellow_jackolantern": {"R": 0.5625, "H": 1.1, "zs": 0.933, "lobes": 11, "depth": 0.08, "stalk": [0.16, 0.05, -0.5], "kind": "yellow", "face": 2},
}

# rind colours: groove, body, ridge (as seen)
const RIND := {
	"orange": [Color(0.6, 0.24, 0.03), Color(0.92, 0.45, 0.06), Color(1.0, 0.6, 0.17)],
	"yellow": [Color(0.72, 0.52, 0.12), Color(0.97, 0.79, 0.3), Color(1.0, 0.89, 0.52)],
}
const FLESH := Color(0.98, 0.72, 0.3)
const STALK := Color(0.42, 0.48, 0.2)
const STALK_DRY := Color(0.55, 0.46, 0.28)
const RIND_T := 0.05          # the jack's rind, thick (metres at its size)
const JACK_FLAME := Vector3(0.0, 0.3, 0.0)   # (set from the built jack: _jack_made)


class Pk:
	var R := 0.375
	var H := 0.42
	var lobes := 10
	var depth := 0.075
	var zs := 1.0
	var amp := []      # each lobe's swell
	var warp := []     # [amplitude, phase] x 2: lobes of uneven widths
	var low := 0.0     # the body's lowest y before standing it on 0

	# a = round from +z (0 = the front, +x at a = PI / 2), v 0 bottom .. 1 top
	func lobe(a: float) -> Vector2:
		var w: float = a + warp[0] * sin(a * 2.0 + warp[1]) + warp[2] * sin(a * 3.0 + warp[3])
		var t := fposmod(w, TAU) / TAU * lobes
		var k := int(t) % lobes
		var s := t - floorf(t)
		var prof := pow(sin(PI * s), 0.42)
		return Vector2(prof * float(amp[k]), prof)

	func at(a: float, v: float) -> Vector3:
		a = wrapf(a, -PI, PI)   # (where the skin meets itself both edges are the very same points: a hair apart, the dark inside showed as a dashed line)
		var th := PI * clampf(v, 0.0, 1.0)
		var sn := sin(th)
		var lb := lobe(a)
		var rr := R * pow(sn, 0.6) * (1.0 - depth + depth * lb.x)
		rr *= 1.0 - 0.06 * (1.0 - sn) * smoothstep(0.5, 1.0, v)   # (shoulders roll in toward the stalk)
		var y := H * 0.5 * (1.0 - cos(th))
		y -= H * 0.2 * pow(1.0 - sn, 2.3) * smoothstep(0.5, 1.0, v)          # the dimple the stalk sits in
		y += H * 0.09 * pow(1.0 - sn, 2.3) * (1.0 - smoothstep(0.0, 0.5, v)) # and the one underneath
		y += H * 0.035 * (lb.y - 0.6) * sn * smoothstep(0.55, 0.85, v)      # lobes swell over the shoulders
		return Vector3(sin(a) * rr, y - low, cos(a) * rr * zs)

	func normal(a: float, v: float) -> Vector3:
		var e := 0.0015
		var vv := clampf(v, e * 2.0, 1.0 - e * 2.0)
		var pa := at(a + e, vv) - at(a - e, vv)
		var pv := at(a, vv + e) - at(a, vv - e)
		var nn := pa.cross(pv)
		if nn.length() < 1e-10:
			return Vector3.UP if v > 0.5 else Vector3.DOWN
		nn = nn.normalized()
		if v <= e * 2.0:
			return nn.lerp(Vector3.DOWN, 0.8).normalized()
		if v >= 1.0 - e * 2.0:
			return nn.lerp(Vector3.UP, 0.8).normalized()
		return nn

	# the inside of the rind, `t` in from the outside
	func inner(a: float, v: float, t: float) -> Vector3:
		var p := at(a, v)
		var nn := normal(a, v)
		var q := p - nn * t
		# (near the poles the rind is cut flat: keep the inside off the axis's far side)
		return q


static func _pk(id: String) -> Pk:
	var sp: Dictionary = PUMPKINS[id]
	var p := Pk.new()
	p.R = sp["R"]
	p.H = sp["H"]
	p.lobes = sp["lobes"]
	p.depth = sp["depth"]
	p.zs = sp.get("zs", 1.0)
	var rng := _rng(id)
	for i in p.lobes:
		p.amp.append(rng.randf_range(0.9, 1.06))
	p.warp = [rng.randf_range(0.03, 0.06), rng.randf_range(0.0, TAU), rng.randf_range(0.02, 0.04), rng.randf_range(0.0, TAU)]
	p.low = 0.0
	var low := 1e9
	for i in 24:
		low = minf(low, p.at(TAU * i / 24.0, 0.0).y)
		for j in 6:
			low = minf(low, p.at(TAU * i / 24.0, j / 40.0).y)
	p.low = low
	return p


static func _rind_col(id: String, p: Pk, a: float, v: float) -> Color:
	var cs: Array = RIND[PUMPKINS[id]["kind"]]
	var lb := p.lobe(a)
	var c: Color = (cs[0] as Color).lerp(cs[1], smoothstep(0.0, 0.55, lb.y))
	c = c.lerp(cs[2], smoothstep(0.7, 1.0, lb.y) * (0.3 + 0.5 * sin(PI * v)))
	c = c * (0.94 + 0.1 * float(p.amp[int(fposmod(a / TAU * p.lobes, p.lobes))] - 0.97) * 5.0)
	c = c.lerp(Color(0.48, 0.4, 0.14), smoothstep(0.86, 1.0, v) * 0.55)   # greener-brown round the stalk
	c.a = 1.0
	return c


# The rind as a grid in (u, v), u = 0..1 round from the BACK (the face is at u = 0.5, a = 0), clipped against holes
# (polygons in (u, v)). out: +1 the outside, -1 the inside (t in). A cell is clipped by Geometry2D and its pieces
# triangulated; every corner is put on the surface, so cut edges lie exactly on it.
static func _shell(m: Mk, p: Pk, nu: int, nv: int, holes: Array, side: float, t: float, colf: Callable) -> void:
	var cell := {}
	for i in nu:
		for j in nv:
			var u0 := float(i) / nu
			var u1 := float(i + 1) / nu
			var v0 := float(j) / nv
			var v1 := float(j + 1) / nv
			var polys := [PackedVector2Array([Vector2(u0, v0), Vector2(u1, v0), Vector2(u1, v1), Vector2(u0, v1)])]
			var box := Rect2(u0, v0, u1 - u0, v1 - v0)
			var clipped := false
			for h: Dictionary in holes:
				if not (h["box"] as Rect2).intersects(box):
					continue
				var nxt := []
				for poly: PackedVector2Array in polys:
					for r: PackedVector2Array in Geometry2D.clip_polygons(poly, h["pts"]):
						if Geometry2D.is_polygon_clockwise(r) and Geometry2D.clip_polygons(poly, h["pts"]).size() > 1:
							push_warning("graveyard_small: a hole inside one cell")
						nxt.append(r)
				polys = nxt
				clipped = true
			for poly: PackedVector2Array in polys:
				if poly.size() < 3:
					continue
				var tris := PackedInt32Array([0, 1, 2, 0, 2, 3]) if not clipped else Geometry2D.triangulate_polygon(poly)
				var ids := []
				for q in poly:
					var key := Vector2i(roundi(q.x * 1e6), roundi(q.y * 1e6))
					if not cell.has(key):
						var a := (q.x - 0.5) * TAU
						var pos := p.at(a, q.y) if side > 0.0 else p.inner(a, q.y, t)
						var nn := p.normal(a, q.y) * side
						cell[key] = m.put(pos, nn, colf.call(a, q.y), q)
					ids.append(cell[key])
				for k in range(0, tris.size(), 3):
					var ia: int = ids[tris[k]]
					var ib: int = ids[tris[k + 1]]
					var ic: int = ids[tris[k + 2]]
					m.tri(ia, ib, ic, m.n[ia] + m.n[ib] + m.n[ic])


# The cut walls round a hole's outline (u, v points, closed or open), from the outside in, facing into the hole.
static func _walls(m: Mk, p: Pk, line: PackedVector2Array, closed: bool, hole: PackedVector2Array, t: float, nu: int, nv: int) -> void:
	var pts := _with_crossings(line, closed, nu, nv)
	var cnt := pts.size()
	for i in (cnt if closed else cnt - 1):
		var q0: Vector2 = pts[i]
		var q1: Vector2 = pts[(i + 1) % cnt]
		var a0 := (q0.x - 0.5) * TAU
		var a1 := (q1.x - 0.5) * TAU
		var o0 := p.at(a0, q0.y)
		var o1 := p.at(a1, q1.y)
		var i0 := p.inner(a0, q0.y, t)
		var i1 := p.inner(a1, q1.y, t)
		# which way is into the hole: test a point a hair to one side of the edge's middle
		var mid := (q0 + q1) * 0.5
		var d := (q1 - q0)
		var perp := Vector2(-d.y, d.x).normalized() * 0.002
		var into := 1.0 if Geometry2D.is_point_in_polygon(mid + perp, hole) else -1.0
		var mid3 := p.at((mid.x - 0.5) * TAU, mid.y)
		var side3 := p.at((mid.x + perp.x * into - 0.5) * TAU, mid.y + perp.y * into) - mid3
		var nn := side3.normalized()
		var fc := FLESH
		fc.a = 0.5
		var ia := m.put(o0, nn, fc, Vector2(float(i) / cnt, 0.0))
		var ib := m.put(o1, nn, fc, Vector2(float(i + 1) / cnt, 0.0))
		var ic := m.put(i1, nn, fc, Vector2(float(i + 1) / cnt, 1.0))
		var id := m.put(i0, nn, fc, Vector2(float(i) / cnt, 1.0))
		m.tri(ia, ib, ic, nn)
		m.tri(ia, ic, id, nn)


# Adds the points where the outline crosses the grid's lines, so the walls meet the clipped rind exactly.
static func _with_crossings(line: PackedVector2Array, closed: bool, nu: int, nv: int) -> PackedVector2Array:
	var out := PackedVector2Array()
	var cnt := line.size()
	for i in (cnt if closed else cnt - 1):
		var a := line[i]
		var b := line[(i + 1) % cnt]
		out.append(a)
		var ts := []
		for axis in 2:
			var na := nu if axis == 0 else nv
			var lo := minf(a[axis], b[axis])
			var hi := maxf(a[axis], b[axis])
			for k in range(int(ceil(lo * na)), int(floor(hi * na)) + 1):
				var g := float(k) / na
				if g <= lo or g >= hi:
					continue
				ts.append((g - a[axis]) / (b[axis] - a[axis]))
		ts.sort()
		for tt: float in ts:
			out.append(a.lerp(b, tt))
	if not closed:
		out.append(line[cnt - 1])
	return out


# From the front view (x across, y up, metres) to (u, v) on the pumpkin's front.
static func _front_uv(p: Pk, x: float, y: float) -> Vector2:
	# (two bisections in turn: the height fixes v, then the width fixes a; both are monotonic over the front)
	var a := asin(clampf(x / p.R, -0.95, 0.95))
	var v := 0.5
	for it in 8:
		var lo := 0.0
		var hi := 0.88
		for k in 24:
			var mid := (lo + hi) * 0.5
			if p.at(a, mid).y < y:
				lo = mid
			else:
				hi = mid
		v = (lo + hi) * 0.5
		lo = -1.5
		hi = 1.5
		for k in 24:
			var mid := (lo + hi) * 0.5
			if p.at(mid, v).x < x:
				lo = mid
			else:
				hi = mid
		a = (lo + hi) * 0.5
	return Vector2(a / TAU + 0.5, v)


# An outline (front view, metres) resampled every `step` and turned into (u, v).
static func _hole(p: Pk, front: Array, step: float) -> Dictionary:
	var dense := PackedVector2Array()
	for i in front.size():
		var a: Vector2 = front[i]
		var b: Vector2 = front[(i + 1) % front.size()]
		var k := maxi(1, ceili(a.distance_to(b) / step))
		for j in k:
			dense.append(a.lerp(b, float(j) / k))
	var uvp := PackedVector2Array()
	for q in dense:
		uvp.append(_front_uv(p, q.x, q.y))
	var lo := uvp[0]
	var hi := uvp[0]
	for q in uvp:
		lo = Vector2(minf(lo.x, q.x), minf(lo.y, q.y))
		hi = Vector2(maxf(hi.x, q.x), maxf(hi.y, q.y))
	return {"pts": uvp, "box": Rect2(lo, hi - lo)}


# The faces, in front-view units of the pumpkin's radius (x across, y up from its middle height).
# 0: the classic grin (triangle eyes, triangle nose, a crescent mouth with two teeth down and one up).
# 1: a meaner one (slanted eyes with a notch, a diamond nose, a jagged mouth).
static func _face(f: int) -> Array:
	var out := []
	if f == 0:
		for sx: float in [-1.0, 1.0]:
			out.append([Vector2(sx * 0.62, 0.1), Vector2(sx * 0.16, 0.12), Vector2(sx * 0.4, 0.48)])
		out.append([Vector2(-0.11, -0.06), Vector2(0.11, -0.06), Vector2(0.0, 0.12)])
		var mouth := []
		var w := 0.74
		var n := 24
		for i in n + 1:   # the upper edge, left to right, two teeth hanging down
			var x := -w + 2.0 * w * i / n
			var y := -0.2 + 0.2 * pow(x / w, 2.0)
			mouth.append(Vector2(x, y))
		var low := []
		for i in n + 1:   # the lower edge, right to left, one tooth standing up
			var x := w - 2.0 * w * i / n
			low.append(Vector2(x, -0.6 + 0.6 * pow(x / w, 2.0)))
		var lt := _teeth(low, [[0.09, -0.09, 0.14]])
		out.append(_teeth(mouth, [[-0.34, -0.14, -0.13], [0.14, 0.34, -0.13]]) + lt.slice(1, lt.size() - 1))
	else:
		# the KayKit jack's angry face: eyes slanting down to the nose under a straight brow cut, a small nose,
		# a wide grin with jagged teeth (1) or fangs (2)
		for sx: float in [-1.0, 1.0]:
			if f == 1:
				out.append([Vector2(sx * 0.66, 0.34), Vector2(sx * 0.14, 0.15), Vector2(sx * 0.2, 0.06), Vector2(sx * 0.38, 0.02), Vector2(sx * 0.56, 0.08)])
			else:
				out.append([Vector2(sx * 0.62, 0.38), Vector2(sx * 0.13, 0.17), Vector2(sx * 0.3, 0.03), Vector2(sx * 0.5, 0.1)])
		out.append([Vector2(-0.09, -0.11), Vector2(0.09, -0.11), Vector2(0.0, 0.03)])
		var w2 := 0.72
		var n2 := 14
		var up := []
		for i in n2 + 1:   # upper edge, left to right
			var x := -w2 + 2.0 * w2 * i / n2
			var tooth := (0.1 if i % 2 == 1 and f == 1 else 0.0) * (1.0 - pow(x / w2, 2.0))
			up.append(Vector2(x, -0.2 + 0.22 * pow(x / w2, 2.0) - tooth))
		var low := []
		for i in n2 + 1:   # lower edge, right to left
			var x := w2 - 2.0 * w2 * i / n2
			var tooth := (0.1 if i % 2 == 0 and i > 0 and i < n2 and f == 1 else 0.0) * (1.0 - pow(x / w2, 2.0))
			low.append(Vector2(x, -0.6 + 0.62 * pow(x / w2, 2.0) + tooth))
		if f == 2:
			up = _teeth(up, [[-0.36, -0.18, -0.15], [0.18, 0.36, -0.15]])
			low = _teeth(low, [[0.1, -0.1, 0.15]])
		out.append(up + low.slice(1, low.size() - 1))
	return out


# Square teeth set into an edge (points along x, in order): [x0, x1, how far they reach (+ up / - down)].
static func _teeth(edge: Array, teeth: Array) -> Array:
	var out := []
	for i in edge.size():
		var p: Vector2 = edge[i]
		out.append(p)
		if i == edge.size() - 1:
			break
		var q: Vector2 = edge[i + 1]
		for t: Array in teeth:
			var x0: float = t[0]
			var x1: float = t[1]
			var lo := minf(p.x, q.x)
			var hi := maxf(p.x, q.x)
			var y_at := func(x: float) -> float: return lerpf(p.y, q.y, (x - p.x) / (q.x - p.x))
			if x0 > lo and x0 <= hi:
				var y0: float = y_at.call(x0)
				out.append(Vector2(x0, y0))
				out.append(Vector2(x0 + (x1 - x0) * 0.08, y0 + float(t[2])))
			if x1 > lo and x1 <= hi:
				var y1: float = y_at.call(x1)
				out.append(Vector2(x1 - (x1 - x0) * 0.08, y1 + float(t[2])))
				out.append(Vector2(x1, y1))
	return out


static func _pumpkin(root: Node3D, id: String) -> void:
	var key := id.get_slice("/", 1)
	if not _meshes.has(key):
		var p := _pk(key)
		var m := Mk.new()
		var nu := p.lobes * 7
		var nv := 22
		_shell(m, p, nu, nv, [], 1.0, 0.0, func(a: float, v: float) -> Color: return _rind_col(key, p, a, v))
		var s := Mk.new()
		_stalk(s, p, PUMPKINS[key]["stalk"], _rng(key + "stalk"))
		_meshes[key] = [m.mesh(), s.mesh()]
	_add(root, "Rind", _meshes[key][0], "rind")
	_add(root, "Stalk", _meshes[key][1], "stalk")


# The stalk: out of the dimple, ribbed and twisted, flared and corky at its foot, bending over, a dry cut top.
static func _stalk(m: Mk, p: Pk, sp: Array, rng: RandomNumberGenerator, lid_drop := 0.0) -> void:
	var h: float = sp[0]
	var r: float = sp[1]
	var lean: float = sp[2]
	var top := p.at(0.0, 1.0)
	var dir := Vector3(sin(lean), 0.0, cos(lean))
	var pts := []
	var radii := []
	var cols := []
	var n := 9
	for i in n:
		var t := float(i) / (n - 1)
		var bend := h * (0.08 * t * t + 0.22 * pow(t, 3.0))
		pts.append(top + Vector3(0, -h * 0.12 + h * t - h * 0.12 * pow(t, 3.0), 0) + dir * bend)
		radii.append(r * (1.0 + 0.9 * pow(1.0 - minf(t / 0.28, 1.0), 2.0)) * (1.0 - 0.12 * t))
		cols.append(STALK.lerp(STALK_DRY, smoothstep(0.1, 0.9, t) * rng.randf_range(0.7, 1.0)))
	_tube(m, pts, radii, cols, 14, 6, 0.22, rng.randf_range(0.8, 1.6), 2, Color(0.76, 0.68, 0.5))


# ---------------------------------------------------------------- jack-o'-lanterns

static func _jack(root: Node3D, id: String) -> void:
	var key := id.get_slice("/", 1)
	var made: Dictionary = _jack_made(key)
	material("flesh_lit").set_shader_parameter("candle", (made["flame_at"] + Vector3(0, 0.04, 0)).snappedf(0.02))   # (rounded, it is the same place in both jacks: they share the material)
	_add(root, "Rind", made["rind"], "rind")
	_add(root, "Stalk", made["stalk"], "stalk")
	var flesh := _add(root, "Flesh", made["flesh"], "flesh_lit")
	flesh.set_meta("lit_mat", material("flesh_lit"))
	flesh.set_meta("unlit_mat", material("flesh"))
	var wax := _add(root, "Candle", made["wax"], "wax_lit", 1.0, false)
	wax.set_meta("lit_mat", material("wax_lit"))
	wax.set_meta("unlit_mat", material("wax"))
	var flame := _add(root, "Flame", made["flame"], "flame", 1.0, false)
	flame.material_override = FlameFX.material("candle")
	FlameFX.dress(flame)
	flame.set_meta("own_flame", true)
	for mi: MeshInstance3D in [flesh, wax, flame]:
		mi.set_meta("no_grime", true)   # (grime over a glow turns it to mud)
	root.set_meta("flame_spots", [made["flame_at"]])
	root.set_meta("flame_size", 1.6)
	root.set_meta("light_color", Color(1.0, 0.6, 0.25))


static func _jack_made(key: String) -> Dictionary:
	if _meshes.has(key):
		return _meshes[key]
	var p := _pk(key)
	var sp: Dictionary = PUMPKINS[key]
	var nu := p.lobes * 7
	var nv := 26
	var holes := []
	var ymid := p.H * 0.46
	for f: Array in _face(int(sp["face"])):
		var front := []
		for q: Vector2 in f:
			front.append(Vector2(q.x * p.R, ymid + q.y * p.R))
		holes.append(_hole(p, front, 0.012))
	# the lid's kerf: a zigzag band round the stalk
	var kerf_top := PackedVector2Array()
	var kerf_low := PackedVector2Array()
	var v0 := 0.83
	var amp := 0.025
	var w := 0.006
	var teeth := 9
	var ksteps := teeth * 2
	for i in ksteps + 1:
		var u := float(i) / ksteps
		var vc := v0 + (amp if i % 2 == 0 else -amp)
		kerf_top.append(Vector2(u, vc + w))
		kerf_low.append(Vector2(u, vc - w))
	var band := PackedVector2Array()
	band.append(Vector2(-0.02, kerf_top[0].y))
	band.append_array(kerf_top)
	band.append(Vector2(1.02, kerf_top[ksteps].y))
	band.append(Vector2(1.02, kerf_low[ksteps].y))
	var rev := kerf_low.duplicate()
	rev.reverse()
	band.append_array(rev)
	band.append(Vector2(-0.02, kerf_low[0].y))
	var all := holes.duplicate()
	all.append({"pts": band, "box": Rect2(-0.02, v0 - amp - w, 1.04, 2.0 * (amp + w))})
	var rind := Mk.new()
	_shell(rind, p, nu, nv, all, 1.0, 0.0, func(a: float, v: float) -> Color: return _rind_col(key, p, a, v))
	var flesh := Mk.new()
	_shell(flesh, p, nu, nv, all, -1.0, RIND_T, func(a: float, v: float) -> Color: return FLESH)
	for h: Dictionary in holes:
		_walls(flesh, p, h["pts"], true, h["pts"], RIND_T, nu, nv)
	_walls(flesh, p, kerf_top, false, band, RIND_T, nu, nv)
	_walls(flesh, p, kerf_low, false, band, RIND_T, nu, nv)
	var stalk := Mk.new()
	_stalk(stalk, p, sp["stalk"], _rng(key + "stalk"))
	# the candle: a fat stub of wax on the scraped floor, drips down its side, a wick and a flame
	var floor_y := p.inner(0.0, 0.03, RIND_T).y
	var wax := Mk.new()
	var cr := 0.075
	var ch := 0.13
	var base := Vector3(0.0, floor_y - 0.01, -0.04)
	var wc := Color(0.93, 0.86, 0.7)
	var prof := []
	for i in 7:
		var t := i / 6.0
		var c := wc
		c.a = t
		prof.append([cr * (1.12 - 0.12 * smoothstep(0.0, 0.25, t)), ch * t, c])
	var ct := wc
	ct.a = 1.0
	prof.append([cr * 0.86, ch + 0.004, ct])
	prof.append([cr * 0.5, ch - 0.008, ct])
	prof.append([0.0, ch - 0.01, ct])
	_lathe(wax, prof, base, 20)
	var flame_at := base + Vector3(0, ch + 0.012, 0)
	var wick := []
	for i in 3:
		wick.append(base + Vector3(0.0, ch - 0.012 + 0.016 * i, 0.0))
	_tube(wax, wick, [0.005, 0.005, 0.004], [Color(0.08, 0.06, 0.05), Color(0.08, 0.06, 0.05), Color(0.1, 0.07, 0.05)], 5, 0, 0.0, 0.0, 2)
	var fl := FlameFX.begin()   # (the shared flame, flame_fx.gd: Dec 14)
	FlameFX.add(fl, flame_at - Vector3(0, 0.004, 0), 0.11, 0.026, {"seed": 0.6})
	var made := {"rind": rind.mesh(), "flesh": flesh.mesh(), "stalk": stalk.mesh(), "wax": wax.mesh(), "flame": fl.commit(), "flame_at": flame_at}
	_meshes[key] = made
	return made


# ================================================================ bones

# The skulls: built life-sized from the Den's anatomy (den_skull.gd, den_skeleton.gd), made rounder
# (_pn) and drawn at the KayKit box's size by their MeshInstance's scale, so the shader's detail stays life-sized.
# (The ribcage and the loose bones: graveyard_bones.gd, Dec 20.)
const BOX := {
	"skull": Vector3(0.688, 0.674, 0.68),
	"skull_candle": Vector3(0.688, 0.89, 0.702),
}
const SKULL_VARIANT := 2    # (den_skull.gd: no jaw, as the KayKit skull: it sits on its upper teeth)
const PN_SEG := {"skull": 3, "skull_candle": 3}


# Everything the Den's kit draws into k's buckets, as one mesh (life size).
static func _den(build: Callable) -> Mk:
	var K = load("res://scripts/demon_den.gd")
	DenSkeleton.K = K
	var k := {}
	build.call(k, K)
	DenSkeleton.K = null
	var m := Mk.new()
	for bucket: String in k:
		var st: SurfaceTool = k[bucket]
		st.index()
		st.generate_normals()
		var arr := st.commit_to_arrays()
		var vv: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var nn: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
		var cc: PackedColorArray = arr[Mesh.ARRAY_COLOR]
		var uu = arr[Mesh.ARRAY_TEX_UV]
		var ii: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
		var teeth := bucket == "tooth"
		if teeth:
			var fixed := _damage_teeth(vv, nn, cc, ii)
			vv = fixed[0]
			nn = fixed[1]
			cc = fixed[2]
		var base := m.v.size()
		for i in vv.size():
			var c: Color = cc[i] if cc.size() > i else DenSkeleton.PALE
			c = c.lerp(Color(0.93, 0.89, 0.78), 0.4)   # (paler than the Den's: bleached out in the weather)
			var uvi: Vector2 = (uu as PackedVector2Array)[i] if uu != null and (uu as PackedVector2Array).size() > i else Vector2(0, 0.6)
			if teeth:
				uvi = Vector2(0, 0.6)   # (see _damage_teeth: clean enamel, no growth lines)
			m.put(vv[i], nn[i], c, uvi)
		for i in ii:
			m.ix.append(base + i)
	return m


# Ted, Dec 13, the prop skull close up: "The rings around the teeth ... should be smoothed out, and, perhaps a couple
# teeth can be fucked up?" The rings were this file's bone shader: the Den gives enamel a UV.y running 0 at the root
# to 1 at the tip (for its own tooth material), and mode 0 drew that slope as growth lines across every tooth and
# browned its lower half. So teeth get clean bone's flat UV.y in _den. And two teeth are damaged (this skull,
# den_skull variant 2, has already lost its left canine): its right central incisor CHIPPED (the corner by the middle
# broken off on a slant), its left lateral incisor CROOKED (leaning into the canine's gap, twisted a little). Both are
# moved corners only: no triangles added. [side (+1 its right), index in DenSkull.UPPER]
const CHIPPED := [1.0, 0]
const CROOKED := [-1.0, 1]

static func _damage_teeth(vv: PackedVector3Array, nn: PackedVector3Array, cc: PackedColorArray, ii: PackedInt32Array) -> Array:
	vv = vv.duplicate()
	nn = nn.duplicate()
	cc = cc.duplicate()
	# group the corners into teeth: corners in one place are one, a triangle joins its three
	var key_of := []
	var keys := {}
	for p in vv:
		var kk := Vector3i((p * 100000.0).round())
		if not keys.has(kk):
			keys[kk] = keys.size()
		key_of.append(keys[kk])
	var par: Array = range(keys.size())
	for t in range(0, ii.size(), 3):
		var r0 := _uf(par, key_of[ii[t]])
		for q in [1, 2]:
			var r1 := _uf(par, key_of[ii[t + q]])
			if r1 != r0:
				par[r1] = r0
	var islands := {}
	for i in vv.size():
		var r := _uf(par, key_of[i])
		if not islands.has(r):
			islands[r] = []
		(islands[r] as Array).append(i)
	var fw: float = DenSkull.SPECS[SKULL_VARIANT]["fw"]
	for job: Array in [CHIPPED, CROOKED]:
		var side: float = job[0]
		var row: Array = DenSkull.UPPER[job[1]]
		var yaw := deg_to_rad(float(row[2]))
		var n := Vector3(sin(yaw) * side, 0.0, cos(yaw))    # its outer face's way
		var a := Vector3(cos(yaw) * side, 0.0, -sin(yaw))   # along the arch, away from the middle
		var p0 := Vector3(float(row[0]) * side * fw, DenSkull.YU, float(row[1])) * 0.001
		var mid := p0 - n * (float(row[5]) * 0.0005)
		var best: Array = []
		var bd := 0.004
		for r in islands:
			var c := Vector3.ZERO
			for i: int in islands[r]:
				c += vv[i]
			c /= float((islands[r] as Array).size())
			var d := Vector2(c.x - mid.x, c.z - mid.z).length()
			if d < bd:
				bd = d
				best = islands[r]
		if best.is_empty():
			push_warning("graveyard_small: tooth %s not found" % [job])
			continue
		var w := float(row[3]) * 0.001 * lerpf(1.0, fw, 0.6)
		var h := float(row[4]) * 0.001
		if job == CHIPPED:
			# a slanting break: nothing lower than 42% of its length at the middle edge, rising to 92% at
			# the far edge; the broken face a touch yellower (dentine)
			var moved := {}
			for i: int in best:
				var s := (vv[i] - p0).dot(a) / (w * 0.5)
				var dn := (p0.y - vv[i].y) / h
				var cut := 0.42 + 0.5 * clampf((s + 1.0) * 0.5, 0.0, 1.0)
				if dn > cut:
					vv[i].y = p0.y - cut * h
					moved[i] = true
			for i: int in moved:
				var c: Color = cc[i]
				cc[i] = Color(c.r * 0.97, c.g * 0.93, c.b * 0.8, c.a)
		else:
			# leaning ~23 degrees into the gap beside it (from its root, which stays in the bone), twisted ~17
			var pivot := p0 + Vector3(0.0, 0.0025, 0.0) - n * 0.0016
			var lean := Basis(n, 0.4)
			if (lean * Vector3.DOWN).dot(a) < 0.0:
				lean = Basis(n, -0.4)
			var turn := lean * Basis(Vector3.UP, 0.3)
			for i: int in best:
				vv[i] = pivot + turn * (vv[i] - pivot)
				nn[i] = (turn * nn[i]).normalized()
	return [vv, nn, cc]


static func _uf(par: Array, x: int) -> int:
	while par[x] != x:
		par[x] = par[par[x]]
		x = par[x]
	return x


# Rounder: every triangle becomes a curved patch (point-normal triangles) cut `seg` ways along each edge. The shape
# follows the normal shared by every corner at one place (so no seams open at hard edges); the shading keeps each
# triangle's own normals.
static func _pn(m: Mk, seg: int) -> Mk:
	var avg := {}
	for i in m.v.size():
		var key := Vector3i((m.v[i] * 200000.0).round())
		avg[key] = (avg.get(key, Vector3.ZERO) as Vector3) + m.n[i]
	var out := Mk.new()
	for t in range(0, m.ix.size(), 3):
		var ids := [m.ix[t], m.ix[t + 1], m.ix[t + 2]]
		var P := []
		var G := []
		var S := []
		for i: int in ids:
			P.append(m.v[i])
			var g: Vector3 = avg[Vector3i((m.v[i] * 200000.0).round())]
			G.append(g.normalized() if g.length() > 1e-9 else m.n[i])
			S.append(m.n[i])
		var b := _pn_points(P, G)
		var sn := _pn_normals(P, S)
		var grid := {}
		for i in seg + 1:
			for j in seg + 1 - i:
				var u := float(i) / seg     # toward corner 1
				var v := float(j) / seg     # toward corner 2
				var w := 1.0 - u - v
				var p: Vector3 = b[0] * w * w * w + b[1] * u * u * u + b[2] * v * v * v \
						+ b[3] * 3.0 * w * w * u + b[4] * 3.0 * w * u * u + b[5] * 3.0 * w * w * v \
						+ b[6] * 3.0 * u * u * v + b[7] * 3.0 * w * v * v + b[8] * 3.0 * u * v * v + b[9] * 6.0 * w * u * v
				var nrm: Vector3 = sn[0] * w * w + sn[1] * u * u + sn[2] * v * v + sn[3] * w * u + sn[4] * u * v + sn[5] * w * v
				var col: Color = m.c[ids[0]] * w + m.c[ids[1]] * u + m.c[ids[2]] * v
				var uvp: Vector2 = m.uv[ids[0]] * w + m.uv[ids[1]] * u + m.uv[ids[2]] * v
				grid[Vector2i(i, j)] = out.put(p, nrm.normalized() if nrm.length() > 1e-9 else S[0], col, uvp)
		for i in seg:
			for j in seg - i:
				out.ix.append_array([grid[Vector2i(i, j)], grid[Vector2i(i + 1, j)], grid[Vector2i(i, j + 1)]])
				if i + j < seg - 1:
					out.ix.append_array([grid[Vector2i(i + 1, j)], grid[Vector2i(i + 1, j + 1)], grid[Vector2i(i, j + 1)]])
	return out


# b300 b030 b003 b210 b120 b201 b021 b102 b012 b111 (corner 0 = w, 1 = u, 2 = v)
static func _pn_points(P: Array, N: Array) -> Array:
	var e := func(i: int, j: int) -> Vector3:
		var pi: Vector3 = P[i]
		var pj: Vector3 = P[j]
		var ni: Vector3 = N[i]
		return (2.0 * pi + pj - (pj - pi).dot(ni) * ni) / 3.0
	var b210: Vector3 = e.call(0, 1)
	var b120: Vector3 = e.call(1, 0)
	var b201: Vector3 = e.call(0, 2)
	var b021: Vector3 = e.call(1, 2)
	var b102: Vector3 = e.call(2, 0)
	var b012: Vector3 = e.call(2, 1)
	var E := (b210 + b120 + b201 + b021 + b102 + b012) / 6.0
	var V := ((P[0] as Vector3) + (P[1] as Vector3) + (P[2] as Vector3)) / 3.0
	return [P[0], P[1], P[2], b210, b120, b201, b021, b102, b012, E + (E - V) * 0.5]


# n200 n020 n002 n110 n011 n101
static func _pn_normals(P: Array, N: Array) -> Array:
	var h := func(i: int, j: int) -> Vector3:
		var d: Vector3 = (P[j] as Vector3) - (P[i] as Vector3)
		var s: Vector3 = (N[i] as Vector3) + (N[j] as Vector3)
		var dd := d.dot(d)
		var v := 2.0 * d.dot(s) / dd if dd > 1e-14 else 0.0
		var r := s - v * d
		return r.normalized() if r.length() > 1e-9 else s.normalized()
	return [N[0], N[1], N[2], h.call(0, 1), h.call(1, 2), h.call(0, 2)]


# Turn a mesh about x by `roll` (and about y by `yaw`), then rest it on y = 0, centred over the origin.
static func _rest(m: Mk, bas: Basis) -> AABB:
	for i in m.v.size():
		m.v[i] = bas * m.v[i]
		m.n[i] = (bas * m.n[i]).normalized()
	var box := _box_of(m.v)
	var shift := Vector3(box.get_center().x, box.position.y, box.get_center().z)
	for i in m.v.size():
		m.v[i] -= shift
	return _box_of(m.v)


static func _box_of(pts: PackedVector3Array) -> AABB:
	var lo := pts[0]
	var hi := pts[0]
	for p in pts:
		lo = Vector3(minf(lo.x, p.x), minf(lo.y, p.y), minf(lo.z, p.z))
		hi = Vector3(maxf(hi.x, p.x), maxf(hi.y, p.y), maxf(hi.z, p.z))
	return AABB(lo, hi - lo)


# The eye sockets' rims, eight straight edges in the Den's skull, eased onto a soft rounded square (Ted, Dec 20: "smooth
# sockets on the skull"): what is inside moves with the rim, the bone round it a little less the further out.
const SOCKET := [[19.5, 19.5], [45.0, 18.0], [51.5, 11.5], [51.5, -11.0], [45.0, -18.5], [23.0, -17.5], [15.5, -11.5], [14.5, 12.0]]   # (mm: den_skull.gd _face, o1..o8)
static func _round_sockets(m: Mk) -> void:
	var c := Vector2(33.0, 0.5)
	var rim := []
	for q: Array in SOCKET:
		rim.append(Vector2(q[0], q[1]) - c)
	for i in m.v.size():
		var p := m.v[i] * 1000.0
		if p.z < 48.0:
			continue
		var s := signf(p.x)
		var q := Vector2(absf(p.x), p.y) - c
		var d := q.length()
		if d < 0.5 or d > 34.0:
			continue
		var dir := q / d
		var edge := 0.0
		for j in 8:
			var hit = Geometry2D.segment_intersects_segment(Vector2.ZERO, dir * 60.0, rim[j], rim[(j + 1) % 8])
			if hit != null:
				edge = (hit as Vector2).length()
		if edge <= 0.0:
			continue
		# (the target: a rounded square, its outer lower corner drooping a touch)
		var a := Vector2(dir.x * 0.985 + dir.y * 0.17, dir.y * 0.985 - dir.x * 0.17)
		var want := 1.0 / pow(pow(absf(a.x) / 19.3, 2.5) + pow(absf(a.y) / 18.4, 2.5), 0.4)
		var k := lerpf(1.0, want / edge, 1.0 - smoothstep(1.0, 1.5, d / edge))
		var np := c + q * k
		m.v[i] = Vector3(np.x * s, np.y, p.z) * 0.001


static func _bone_made(key: String) -> Array:   # [mesh, scale]
	if _meshes.has(key):
		return _meshes[key]
	var m: Mk
	var bas := Basis()
	match key:
		"skull", "skull_candle":
			m = _den(func(k: Dictionary, K) -> void:
				DenSkull.skull(k, Transform3D(), 1.0, SKULL_VARIANT))
	m = _pn(m, PN_SEG[key])
	_round_sockets(m)
	var want: Vector3 = BOX[key]
	var box := _rest(m, bas)
	if key == "skull_candle":
		want = BOX["skull"]
	var s := Vector3(want.x / box.size.x, want.y / box.size.y, want.z / box.size.z)
	var made := [m, s, box]
	_meshes[key] = made
	return made


static func _bone(root: Node3D, id: String) -> void:
	var key := id.get_slice("/", 1)
	var made := _bone_made(key)
	if made.size() < 4:
		made.append((made[0] as Mk).mesh())
	var mi := _add(root, "Bone", made[3], "bone")
	mi.scale = made[1]


# ---------------------------------------------------------------- the skull candle

# The skull with its crown broken away (a jagged edge round CUT of its height), the bone's thickness showing along
# the break, a pool of old wax down in the bowl, three candles standing in it. The bone is drawn at the skull's own
# scale; the candles are built at their real size, over the pool.
const CUT := 0.76
const TEETH := 7            # (the points of the broken edge)
const JAG := 0.07           # (how far they rise and fall, of the skull's height)
const CANDLES := [[Vector3(0.0, 0, -0.085), 0.06, 0.346], [Vector3(-0.1, 0, 0.06), 0.055, 0.25], [Vector3(0.105, 0, 0.035), 0.05, 0.18]]   # place, radius, height (metres, over the pool's middle)


static func _skull_candle(root: Node3D, id: String) -> void:
	var made := _skull_candle_made()
	var bone := _add(root, "Bone", made["bone"], "bone")
	bone.scale = made["s"]
	var pool := _add(root, "Pool", made["pool"], "wax_lit", 1.0, false)
	pool.scale = made["s"]
	var wax := _add(root, "Candles", made["wax"], "wax_lit")
	var flame := _add(root, "Flames", made["flame"], "flame", 1.0, false)
	flame.material_override = FlameFX.material("candle")
	FlameFX.dress(flame)
	flame.set_meta("own_flame", true)
	for mi: MeshInstance3D in [pool, wax]:
		mi.set_meta("lit_mat", material("wax_lit"))
		mi.set_meta("unlit_mat", material("wax"))
	for mi: MeshInstance3D in [pool, wax, flame]:
		mi.set_meta("no_grime", true)
	root.set_meta("flame_spots", made["spots"])
	root.set_meta("light_color", Color(1.0, 0.7, 0.38))


# The broken edge's height round the skull (life size, about its middle).
static func _break_y(p: Vector3, h: float) -> float:
	var a := atan2(p.x, p.z)
	var t := a / TAU * TEETH + 0.13 * sin(a * 3.0 + 0.7) + 0.4
	var tooth := absf(fposmod(t, 1.0) * 2.0 - 1.0)
	tooth = pow(tooth, 1.6) * (0.75 + 0.25 * sin(a * 2.0 + 1.3))
	return h * (CUT + JAG * (tooth - 0.45))


static func _skull_candle_made() -> Dictionary:
	if _meshes.has("skull_candle_parts"):
		return _meshes["skull_candle_parts"]
	var src: Array = _bone_made("skull_candle")
	var m: Mk = src[0]
	var s: Vector3 = src[1]
	var box: AABB = src[2]
	var h := box.size.y
	var segs := []
	var bone := _cut_below(m, func(p: Vector3) -> float: return _break_y(p, h), segs)
	var loop := _longest_loop(segs)
	var centre := Vector3.ZERO
	for p in loop:
		centre += p
	centre /= loop.size()
	var low := 1e9
	for p: Vector3 in loop:
		low = minf(low, p.y)
	var pool_y := low - h * 0.06
	# the break: the bone's thickness along the edge (raw, pale), then the inside of the bowl down to the wax
	var thick := 0.0045
	var rim_in := []
	var wall_lo := []
	for p: Vector3 in loop:
		var d := Vector3(centre.x - p.x, 0, centre.z - p.z).normalized()
		rim_in.append(p + d * thick - Vector3(0, 0.0012, 0))
		wall_lo.append(Vector3(p.x, pool_y, p.z) + d * (thick + 0.002))
	var raw := Color(0.9, 0.85, 0.72)
	var inside := Color(0.55, 0.46, 0.34)
	for i in loop.size():
		var j := (i + 1) % loop.size()
		var inw := Vector3(centre.x - (loop[i].x + loop[j].x) * 0.5, 0, centre.z - (loop[i].z + loop[j].z) * 0.5).normalized()
		var up := (inw * 0.35 + Vector3.UP).normalized()
		_quad(bone, loop[i], loop[j], rim_in[j], rim_in[i], up, raw, raw, Vector2(0, 0.6))
		_quad(bone, rim_in[i], rim_in[j], wall_lo[j], wall_lo[i], inw, raw.lerp(inside, 0.6), inside, Vector2(0, 0.3))
	# the pool
	var pool := Mk.new()
	var flat := PackedVector2Array()
	for p: Vector3 in wall_lo:
		flat.append(Vector2(p.x, p.z))
	var tris := Geometry2D.triangulate_polygon(flat)
	var wc := Color(0.9, 0.84, 0.68, 0.5)
	var ids := []
	for p: Vector3 in wall_lo:
		ids.append(pool.put(p, Vector3.UP, wc, Vector2.ZERO))
	for k in range(0, tris.size(), 3):
		pool.tri(ids[tris[k]], ids[tris[k + 1]], ids[tris[k + 2]], Vector3.UP)
	# the candles, at their real size, over the pool's middle (in the skull's scaled space)
	var top := Vector3(centre.x * s.x, pool_y * s.y, centre.z * s.z)
	var wax := Mk.new()
	var fl := FlameFX.begin()
	var spots := []
	var rng := _rng("skull_candle")
	for i in CANDLES.size():
		var cd: Array = CANDLES[i]
		var at: Vector3 = top + (cd[0] as Vector3) - Vector3(0, 0.01, 0)
		var f := _candle(wax, at, cd[1], cd[2], rng)
		spots.append(f)
		_flame(fl, f, 0.085, i * 0.31)
	var made := {"bone": bone.mesh(), "pool": pool.mesh(), "wax": wax.mesh(), "flame": fl.commit(), "s": s, "spots": spots}
	_meshes["skull_candle_parts"] = made
	return made


static func _quad(m: Mk, a: Vector3, b: Vector3, c: Vector3, d: Vector3, out: Vector3, c0: Color, c1: Color, uv: Vector2) -> void:
	var ia := m.put(a, out, c0, uv)
	var ib := m.put(b, out, c0, uv)
	var ic := m.put(c, out, c1, uv)
	var id := m.put(d, out, c1, uv)
	m.tri(ia, ib, ic, out)
	m.tri(ia, ic, id, out)


# The triangles under the height cut_y(p) (those across it cut along it); each cut adds its edge [a, b] to segs.
static func _cut_below(m: Mk, cut_y: Callable, segs: Array) -> Mk:
	var out := Mk.new()
	for t in range(0, m.ix.size(), 3):
		var ids := [m.ix[t], m.ix[t + 1], m.ix[t + 2]]
		var poly := []
		var cut := []
		for k in 3:
			var i: int = ids[k]
			var j: int = ids[(k + 1) % 3]
			var di: float = m.v[i].y - float(cut_y.call(m.v[i]))
			var dj: float = m.v[j].y - float(cut_y.call(m.v[j]))
			if di <= 0.0:
				poly.append([m.v[i], m.n[i], m.c[i], m.uv[i]])
			if (di <= 0.0) != (dj <= 0.0):
				var f := di / (di - dj)
				var p := m.v[i].lerp(m.v[j], f)
				poly.append([p, m.n[i].lerp(m.n[j], f).normalized(), m.c[i].lerp(m.c[j], f), m.uv[i].lerp(m.uv[j], f)])
				cut.append(p)
		if poly.size() < 3:
			continue
		var base := out.v.size()
		for q: Array in poly:
			out.put(q[0], q[1], q[2], q[3])
		for k in range(1, poly.size() - 1):
			out.ix.append_array([base, base + k, base + k + 1])
		if cut.size() == 2:
			segs.append(cut)
	return out


# Chains cut edges into loops; returns the longest (as points).
static func _longest_loop(segs: Array) -> Array:
	var key := func(p: Vector3) -> Vector3i: return Vector3i((p * 1e5).round())
	var nxt := {}
	for sg: Array in segs:
		var a: Vector3i = key.call(sg[0])
		var b: Vector3i = key.call(sg[1])
		if a == b:
			continue
		if not nxt.has(a):
			nxt[a] = []
		if not nxt.has(b):
			nxt[b] = []
		nxt[a].append([b, sg[1]])
		nxt[b].append([a, sg[0]])
	var seen := {}
	var best := []
	var pos := {}
	for sg: Array in segs:
		pos[key.call(sg[0])] = sg[0]
		pos[key.call(sg[1])] = sg[1]
	for start: Vector3i in nxt:
		if seen.has(start):
			continue
		var loop := [pos[start]]
		seen[start] = true
		var prev: Vector3i = start
		var cur: Vector3i = start
		while true:
			var went := false
			for e: Array in nxt[cur]:
				if not seen.has(e[0]):
					prev = cur
					cur = e[0]
					seen[cur] = true
					loop.append(e[1])
					went = true
					break
			if not went:
				break
		if loop.size() > best.size():
			best = loop
	# (thin out points closer than a millimetre: the patches' edges meet the plane in short steps)
	var thin := []
	for p: Vector3 in best:
		if thin.is_empty() or (thin[-1] as Vector3).distance_to(p) > 0.001:
			thin.append(p)
	return thin


# A pillar candle at `at` (its foot), radius r, h tall: a little irregular, its top melted into a cup with a raised
# rim, runs of wax down its side, a wick. Returns where its flame stands. COLOR.a = how near the top (the glow).
static func _candle(m: Mk, at: Vector3, r: float, h: float, rng: RandomNumberGenerator) -> Vector3:
	var wc := Color(0.94, 0.89, 0.76)
	var prof := []
	var rings := 9
	for i in rings + 1:
		var t := float(i) / rings
		var c := wc.darkened(0.06 * (1.0 - t))
		c.a = t
		var rr := r * (1.0 + 0.25 * pow(1.0 - minf(t / 0.12, 1.0), 2.0) + rng.randf_range(-0.025, 0.025))
		prof.append([rr, h * t, c])
	var ct := wc.lightened(0.05)
	ct.a = 1.0
	prof.append([r * 1.02, h + r * 0.06, ct])     # the rim, raised where the wax ran over
	prof.append([r * 0.86, h + r * 0.04, ct])
	prof.append([r * 0.55, h - r * 0.1, ct])      # the cup the flame has melted
	prof.append([0.0, h - r * 0.14, ct])
	_lathe(m, prof, at, 22)
	# runs of wax down the side, each ending in a bead
	for k in 4:
		var a := rng.randf_range(0.0, TAU)
		var dir := Vector3(cos(a), 0, sin(a))
		var ln := h * rng.randf_range(0.25, 0.8)
		var pts := []
		var radii := []
		var cols := []
		var n := 6
		for i in n:
			var t := float(i) / (n - 1)
			var y := h + r * 0.04 - ln * t
			var wob := dir.rotated(Vector3.UP, 0.12 * sin(t * 5.0 + a))
			pts.append(at + Vector3(0, y, 0) + wob * (r * 1.01 + r * 0.04))
			radii.append(r * (0.16 - 0.05 * t + 0.05 * pow(t, 6.0)))
			var c := wc
			c.a = clampf(y / h, 0.0, 1.0)
			cols.append(c)
		_tube(m, pts, radii, cols, 6, 0, 0.0, 0.0, 2)
	# the wick
	var w0 := at + Vector3(0, h - r * 0.14, 0)
	var wick := [w0, w0 + Vector3(0.002, 0.018, 0.0), w0 + Vector3(0.006, 0.03, 0.002)]
	var dark := Color(0.08, 0.06, 0.05, 1.0)
	_tube(m, wick, [0.0045, 0.004, 0.003], [dark, dark, Color(0.2, 0.08, 0.04, 1.0)], 5, 0, 0.0, 0.0, 2)
	return w0 + Vector3(0.004, 0.026, 0.001)


# A flame standing at `at`, h tall: the shared flame (flame_fx.gd, Dec 14), a card the shader turns to the camera.
static func _flame(st: SurfaceTool, at: Vector3, h: float, phase: float) -> void:
	FlameFX.add(st, at - Vector3(0, 0.003, 0), h, h * 0.13, {"seed": phase})

