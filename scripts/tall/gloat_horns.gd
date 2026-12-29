# The Trash-Talk Imp's crown, "horns_gloat" (gloat_imp.gd): two short glossy horns up through his headset's band,
# each growing from a ring of rainbow light (the same slow hue cycle as his gear: colour moving, never flashing). Black
# at the root warming to a deep red at the tips, ringed as they grow, sweeping up, a little out and back with the tips
# turned forward a touch (cocky). Built on his own head (sysop_head.gd, "smug": the roots sunk in his hair just in
# front of the band) and fitted to any other head the hull describes (scaled to its width, set on its top), as
# fallen_paladin_head.gd's horns are. Model space, then the head bone's space (the crown rides a BoneAttachment3D).
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const H = preload("res://scripts/tall/sysop_head.gd")

const ROOT_DIR := Vector3(0.5, 0.86, 0.06)      # where each horn grows from, from HEAD_C (his left)
# the horn's line from its root (his left; x mirrored): up, a little out and back, the tip turned forward
const LINE := [Vector3(0.0, 0.0, 0.0), Vector3(0.012, 0.03, -0.004), Vector3(0.026, 0.062, -0.012), Vector3(0.038, 0.094, -0.014),
		Vector3(0.044, 0.122, -0.006), Vector3(0.044, 0.142, 0.008)]
const R0 := 0.019

static var _cache := {}


static func crown(hull: PackedVector3Array) -> Node3D:
	var n := Node3D.new()
	n.name = "GloatHorns"
	var mi := MeshInstance3D.new()
	mi.name = "Horns"
	mi.mesh = horn_mesh()
	mi.material_override = K.material("gloat_horns", SHADER)
	var own := H.hull("smug")
	var top0 := -INF
	var hs0 := 0.0
	for p in own:
		top0 = maxf(top0, p.y)
		hs0 = maxf(hs0, absf(p.x))
	var top := -INF
	var hs := 0.0
	for p in hull:
		top = maxf(top, p.y)
		hs = maxf(hs, absf(p.x))
	var k := clampf(hs / hs0, 0.5, 2.5) if hs0 > 0.0 and hs > 0.0 else 1.0
	mi.scale = Vector3.ONE * k
	mi.position = Vector3(0, top - top0 * k, 0) if top > -INF else Vector3.ZERO
	n.add_child(mi)
	return n


# Part ids (CUSTOM0.w): 0 the horn (UV.y along it 0 root .. 1 tip), 1 the light ring (UV.x round it).
static func horn_mesh() -> ArrayMesh:
	if _cache.has("horns"):
		return _cache["horns"]
	H.hull("smug")
	var b := K.Bag.new()
	b.use(K.HEAD)
	var to_bone := K.space("head")
	for side: float in [-1.0, 1.0]:
		var d := Vector3(ROOT_DIR.x * side, ROOT_DIR.y, ROOT_DIR.z).normalized()
		var surf: Vector3 = H.HEAD_C + maxf(H._cap_r(d).length(), H._head_r(d).length()) * d
		var root := surf - d * 0.012
		var pts := []
		for q: Vector3 in LINE:
			pts.append(to_bone * (root + Vector3(q.x * side, q.y, q.z)))
		var path := K.spline(pts, 28)
		var cnt := path.size()
		b.group()
		b.paint(Color(1, 1, 1, 1), 0.0)
		var fr: Array = K.frames(path, to_bone.basis * Vector3.BACK)
		var rings := []
		for i in cnt:
			var t := float(i) / (cnt - 1)
			var ring := []
			for j in 12:
				var a := TAU * j / 12.0
				var rg := 1.0 + 0.07 * pow(absf(sin(t * 30.0)), 0.7) * (1.0 - t)
				var r := lerpf(R0, 0.0022, pow(t, 0.9)) * rg
				ring.append((path[i] as Vector3) + ((fr[i][0] as Vector3) * cos(a) + (fr[i][1] as Vector3) * sin(a)) * r)
			rings.append(ring)
		var uv2s := []
		for i in cnt:
			uv2s.append(Vector2(float(i) / (cnt - 1), 0.0))
		b.tube(rings, true, uv2s)
		# the ring of light round its root, standing just proud of the hair
		var c: Vector3 = to_bone * (surf + d * 0.002)
		var nn: Vector3 = (to_bone.basis * d).normalized()
		var xa := nn.cross(Vector3.UP if absf(nn.y) < 0.9 else Vector3.RIGHT).normalized()
		var ya := nn.cross(xa)
		var rws := []
		var uvs := []
		for i in 25:
			var a := TAU * float(i) / 24.0
			var q: Vector3 = c + (xa * cos(a) + ya * sin(a)) * (R0 + 0.0035)
			var dd := (q - c).normalized()
			var row := []
			var urow := []
			for j in 6:
				var bb := TAU * float(j) / 6.0
				row.append(q + dd * cos(bb) * 0.0034 + nn * sin(bb) * 0.0034)
				urow.append(Vector2(float(i) / 24.0, 0.0))
			rws.append(row)
			uvs.append(urow)
		b.group()
		b.paint(Color(1, 1, 1, 1), 1.0)
		b.grid(rws, func(p: Vector3) -> Vector3:
			var f := p - c
			var fp := f - nn * f.dot(nn)
			return p - (c + fp.normalized() * (R0 + 0.0035)), false, uvs)
	_cache["horns"] = b.commit_rigid()
	return _cache["horns"]


const SHADER := """
shader_type spatial;
render_mode diffuse_burley;
varying float part;
varying vec2 u2;
void vertex() {
	part = CUSTOM0.w;
	u2 = UV2;
}
vec3 hue(float h) { return clamp(abs(fract(h + vec3(0.0, 2.0 / 3.0, 1.0 / 3.0)) * 6.0 - 3.0) - 1.0, 0.0, 1.0); }
void fragment() {
	if (part < 0.5) {
		float t = u2.x;
		vec3 c = mix(vec3(0.05, 0.035, 0.05), vec3(0.55, 0.06, 0.12), smoothstep(0.35, 1.0, t));
		// the growth rings, a little darker in their grooves (faded where they would shimmer)
		float rg = pow(abs(sin(t * 30.0)), 0.7);
		rg = mix(rg, 0.6, smoothstep(0.3, 1.0, fwidth(t * 30.0) / 3.0));
		c *= 0.75 + 0.3 * rg;
		ALBEDO = pow(max(c, vec3(0.0)), vec3(2.2));
		ROUGHNESS = mix(0.35, 0.15, t);
		SPECULAR = 0.65;
	} else {
		vec3 rgb = hue(fract(UV.x - TIME * 0.075));
		ALBEDO = pow(rgb * 0.6, vec3(2.2));
		ROUGHNESS = 0.3;
		EMISSION = pow(rgb, vec3(2.2)) * 0.9;
	}
}
"""
