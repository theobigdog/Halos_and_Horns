# The Siren's wings (siren.gd): a pair of great fans, half stage curtain, half ray fin. Each is one wide frill of midnight
# blue running to violet on four long brass rays (and a finer one drawn between each two), pleated between them as a curtain hangs, its edge loose and waved and paling
# to a clear sea-blue hem; rings of sound run out through it from the wrist, off the clock. A navy arm with fine scales grows
# out of her back, a brass shell at its wrist, a pearl at the end of every ray.
# Built as demon_wings.gd's (its skeleton of a wing, more fingers), tagged for wing_motion.gd and folded by wing_fold.gd.
# Wing space: x out from the body (times side), y up, z toward the front; the origin is the wing's root on her back.
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const DW = preload("res://scripts/demon_wings.gd")
const WingMotion = preload("res://scripts/wing_motion.gd")

const ROOT := Vector3(0.09, 1.7, -0.115)
const SCALE := 0.85
# How they hang shut (wing_fold.gd): spread wide like a tied-back curtain, off her gown, the inner edge beside her hair.
const SHUT := {"fan": 0.14, "layer": 0.018, "pleat": 0.075, "back": 0.06, "hand": Vector3(0.24, -0.96, -0.1)}

const S := Vector3(0.0, 0.0, 0.0)          # shoulder, elbow, wrist
const E := Vector3(0.3, 0.27, -0.07)
const W := Vector3(0.6, 0.5, -0.03)
# each ray: [its middle, its tip], from the wrist: a fan from straight up and out round to straight down
const FINGERS := [
	[Vector3(0.17, 0.34, 0.01), Vector3(0.41, 0.66, -0.03)],
	[Vector3(0.37, 0.07, 0.0), Vector3(0.81, 0.13, -0.06)],
	[Vector3(0.3, -0.26, -0.01), Vector3(0.66, -0.58, -0.07)],
	[Vector3(0.06, -0.44, -0.01), Vector3(0.12, -0.95, -0.05)],
]

const PALETTE := {
	"deep": "#0b1140", "mid": "#2a2f9c", "violet": "#7a3fd6", "hem": "#8fe6ff", "wave": "#57d4ff", "through": "#6a4cff",
	"brass": "#d9a441", "brass_dark": "#96621f", "brass_hi": "#fff0b8", "pearl": "#f6eff2", "arm": "#1a2562", "arm_hi": "#4f7be0",
}

static var _cache := {}


static func wings() -> Node3D:
	var n := Node3D.new()
	n.name = "Wings"
	n.set_meta("fold", SHUT)
	var mats := materials()
	for side: float in [-1.0, 1.0]:
		var wing := Node3D.new()
		wing.name = "L" if side < 0 else "R"
		wing.position = Vector3(ROOT.x * side, ROOT.y, ROOT.z)
		n.add_child(wing)
		var mi := MeshInstance3D.new()
		mi.name = "Wing"
		mi.mesh = mesh(side)
		mi.scale = Vector3.ONE * SCALE
		mi.set_surface_override_material(0, mats[0])
		mi.set_surface_override_material(1, mats[1])
		wing.add_child(mi)
	return n


static func materials() -> Array:
	if not _cache.has("mats"):
		var p := {}
		for k in PALETTE:
			p[k + "_col"] = Color(PALETTE[k])
		_cache["mats"] = [K.material("siren_wing", FIN, p), K.material("siren_wing_bone", BONE, p)]
	return _cache["mats"]


static func mesh(side: float) -> ArrayMesh:
	var key := "wing_%d" % int(side)
	if _cache.has(key):
		return _cache[key]
	var m := Vector3(side, 1.0, 1.0)
	var fin := SurfaceTool.new()
	fin.begin(Mesh.PRIMITIVE_TRIANGLES)
	var bone := SurfaceTool.new()
	bone.begin(Mesh.PRIMITIVE_TRIANGLES)
	var arm: Array = DW._curve([W, E, S], 12)
	var rays := []
	for f in FINGERS:
		rays.append(DW._curve([W, W + f[0], W + f[1]], 12))
	var ribs: Array = rays + [arm]
	for i in ribs.size() - 1:
		_pleats(fin, ribs[i], ribs[i + 1], i, i == ribs.size() - 2, m, side)
	fin.generate_normals()
	var out := fin.commit()
	# the arm, out of her back (COLOR.a says what a bone is made of: 0 the navy arm, 0.5 a pearl, 1 brass)
	var navy := Color(1, 1, 1, 0)
	var brass := Color(1, 1, 1, 1)
	var pearl := Color(1, 1, 1, 0.5)
	var root_pts: Array = DW._curve([Vector3(-0.08, -0.04, 0.05), Vector3(-0.02, 0.0, 0.0), E * 0.45], 6)
	DW._tube(bone, root_pts, [0.084, 0.078, 0.071, 0.066, 0.058, 0.053, 0.05], navy, m, side, 10)
	var upper: Array = DW._curve([E * 0.4, E * 0.75, E], 6)
	DW._tube(bone, upper, [0.042, 0.0485, 0.0475, 0.0455, 0.043, 0.0415, 0.04], navy, m, side, 9)
	var fore: Array = DW._curve([E, E.lerp(W, 0.5) + Vector3(-0.01, 0.02, 0.01), W], 8)
	DW._tube(bone, fore, DW._taper(fore.size(), 0.043, 0.032, 0.006), navy, m, side, 9)
	DW._tube(bone, DW._curve([E - Vector3(0.02, 0.01, 0.0), E + Vector3(0.022, 0.018, 0.0)], 3), [0.034, 0.049, 0.036], navy, m, side, 9)
	# the rays: fine brass, a small ring where each leaves the wrist, a pearl at its end
	for i in rays.size():
		var r: Array = rays[i]
		DW._tube(bone, r, DW._taper(r.size(), 0.0145, 0.0062, 0.0022), brass, m, side, 5)
		var tip: Vector3 = r[-1]
		var dir: Vector3 = (tip - (r[-2] as Vector3)).normalized()
		var a: Array = []
		var rr: Array = []
		for k in 7:
			var t := k / 6.0
			a.append(tip + dir * 0.036 * t)
			rr.append(maxf(0.0185 * sqrt(maxf(1.0 - pow(2.0 * t - 1.0, 2.0), 0.0)), 0.0015 if k < 6 else 0.0))
		DW._tube(bone, a, rr, pearl, m, side, 7)
	# the shell at the wrist: a domed fan of ribs over the place the rays come from, front and back
	for face: float in [1.0, -1.0]:
		_wrist_shell(bone, face, m, side, brass)
		var pc := W + Vector3(-0.028, -0.014, face * 0.046)
		var bead := []
		var br := []
		for k in 7:
			var t := k / 6.0
			bead.append(pc + Vector3(0, 0, face * 0.034 * (t - 0.5)))
			br.append(maxf(0.018 * sqrt(maxf(1.0 - pow(2.0 * t - 1.0, 2.0), 0.0)), 0.0015 if k < 6 else 0.0))
		DW._tube(bone, bead, br, pearl, m, side, 9)
	bone.generate_normals()
	out = bone.commit(out)
	WingMotion.tag(out, WingMotion.membrane(S, E, W, FINGERS))
	_cache[key] = out
	return out


# The stretch between two rays: pleats running out from the wrist, deeper toward the edge, which swells out past the rays' ends
# in a loose wave. UV.x along the rays (0 the wrist .. 1 the edge), UV.y stretch + across, COLOR.r how far from a ray, COLOR.g
# how far down in a pleat.
const FOLDS := 5.0           # curtain folds between two rays (FIN draws and lifts the same ones)


static func _pleats(st: SurfaceTool, a: Array, b: Array, panel: int, inner: bool, m: Vector3, side: float) -> void:
	var rows := 8
	var cols := 20
	var folds := FOLDS
	var grid := []
	var root: Vector3 = a[0]
	for r in rows + 1:
		var u := float(r) / rows
		var pa: Vector3 = DW._at(a, u)
		var pb: Vector3 = DW._at(b, u)
		var wide := pa.distance_to(pb)
		var row := []
		for c in cols + 1:
			var v := float(c) / cols
			var bow := sin(PI * v)
			var p := pa.lerp(pb, v)
			# (out to the rays' own circle and a little past it)
			var reach := lerpf(pa.distance_to(root), pb.distance_to(root), v)
			var d := (p - root)
			if not inner:
				p = root + d.normalized() * reach * (1.0 + 0.05 * absf(sin(TAU * v)) * pow(u, 3.0)) if d.length() > 1e-5 else root
			else:
				p += Vector3(0.05, -0.24, 0.0) * bow * pow(u, 2.0)
			var ph := TAU * folds * v
			var deep := sin(ph) * (1.0 if v > 0.0 and v < 1.0 else 0.0)
			p.z += deep * wide * 0.055 * pow(u, 0.8) - 0.085 * bow * wide * sin(PI * minf(u * 1.1, 1.0))
			# (the edge: a second, quicker wave)
			p.z += 0.016 * pow(u, 6.0) * sin(ph * 2.0 + 1.0 + panel) * bow
			p += d.normalized() * 0.014 * pow(u, 8.0) * cos(ph) * bow if d.length() > 1e-5 else Vector3.ZERO
			row.append([p * m, Vector2(u, panel + v * 0.999), Color(bow, 0.5 + 0.5 * deep, 0.0)])
		grid.append(row)
	for r in rows:
		for c in cols:
			var q := [grid[r][c], grid[r + 1][c], grid[r + 1][c + 1], grid[r][c + 1]]
			for tri in ([[0, 1, 2], [0, 2, 3]] if side > 0.0 else [[0, 2, 1], [0, 3, 2]]):
				if r == 0 and tri != ([0, 1, 2] if side > 0.0 else [0, 2, 1]):
					continue       # (at the wrist the row is one point)
				for k in tri:
					var e: Array = q[k]
					st.set_uv(e[1])
					st.set_color(e[2])
					st.add_vertex(e[0])


static func _wrist_shell(st: SurfaceTool, face: float, m: Vector3, side: float, col: Color) -> void:
	var c := W + Vector3(-0.03, -0.016, face * 0.022)
	var ribs := 7
	var n := ribs * 3
	var grid := []
	for i in 6:
		var t := i / 5.0
		var row := []
		for j in n + 1:
			var a := lerpf(1.35, -1.95, float(j) / n)      # (from up and out round to down)
			var rib := absf(sin(float(j) / n * PI * ribs))
			var l := 0.105 * (0.93 + 0.07 * rib) * (1.0 - 0.1 * pow((a + 0.3) / 1.65, 2.0))
			var lift := 0.03 * sin(PI * clampf(t * 0.8 + 0.12, 0.0, 1.0)) + 0.005 * rib * t - 0.036 * smoothstep(0.78, 1.0, t)
			row.append((c + Vector3(cos(a), sin(a), 0.0) * l * t + Vector3(0, 0, face * lift)) * m)
		grid.append(row)
	for i in 5:
		for j in n:
			var q := [grid[i][j], grid[i + 1][j], grid[i + 1][j + 1], grid[i][j + 1]]
			for tri in [[0, 1, 2], [0, 2, 3]]:
				if i == 0 and tri[2] == 3:
					continue
				var o: Array = tri
				if ((q[tri[1]] as Vector3) - q[tri[0]]).cross((q[tri[2]] as Vector3) - q[tri[0]]).z * face > 0.0:
					o = [tri[0], tri[2], tri[1]]
				for k in o:
					st.set_color(col)
					st.add_vertex(q[k])


const FIN := """
shader_type spatial;
render_mode cull_disabled, depth_draw_opaque, diffuse_burley;
uniform vec3 deep_col; uniform vec3 mid_col; uniform vec3 violet_col; uniform vec3 hem_col; uniform vec3 wave_col; uniform vec3 through_col;
uniform vec3 brass_col; uniform vec3 brass_dark_col; uniform vec3 brass_hi_col;
varying vec2 pv;
varying vec3 vc;
vec3 lin(vec3 c) { return pow(max(c, vec3(0.0)), vec3(2.2)); }
void vertex() {
	pv = UV;
	vc = COLOR.rgb;
	// the curtain's folds again, lifted here so that they stay when the wing is shut (its shut shape is smooth)
	float v = fract(UV.y);
	VERTEX += NORMAL * sin(v * 6.2832 * 5.0) * sin(3.1416 * v) * 0.017 * smoothstep(0.05, 0.7, UV.x);
}
void fragment() {
	float panel = floor(pv.y);
	float v = pv.y - panel;
	float u = pv.x;
	// each fold rounds the light
	float h = sin(v * 6.2832 * 5.0) * sin(3.1416 * v) * 0.017 * smoothstep(0.05, 0.7, u) * (1.0 - smoothstep(0.12, 0.35, fwidth(v) * 5.0));
	vec3 px = dFdx(VERTEX);
	vec3 py = dFdy(VERTEX);
	vec3 nb = normalize(NORMAL);
	vec3 r1 = cross(py, nb);
	vec3 r2 = cross(nb, px);
	float det = dot(px, r1);
	vec3 gr = sign(det) * (dFdx(h) * r1 + dFdy(h) * r2);
	nb = normalize(abs(det) * nb - 0.9 * gr + nb * 1e-9);
	NORMAL = nb;
	float ndv = clamp(abs(dot(nb, normalize(VIEW))), 0.0, 1.0);
	// navy at the wrist, through a royal blue to violet, a clear pale hem
	vec3 c = mix(deep_col, mid_col, smoothstep(0.08, 0.52, u));
	c = mix(c, violet_col, smoothstep(0.42, 0.86, u));
	float edge = u + 0.014 * sin(v * 6.2832 * 6.0 + panel) + 0.006 * sin(v * 6.2832 * 14.0 + panel * 2.0);
	float hem = smoothstep(0.885, 0.965, edge);
	// satin: the pleats' crowns light, their beds deep
	c *= mix(0.42, 1.18, smoothstep(0.05, 0.95, vc.g));
	c = mix(c, c * 1.5 + vec3(0.03, 0.05, 0.1), 0.5 * smoothstep(0.55, 0.0, ndv));
	// fine soft rays between the brass ones (finer toward the edge)
	float fx = v * mix(20.0, 40.0, step(0.5, u));
	float ffw = fwidth(v) * 40.0;
	c *= 1.0 - 0.15 * (1.0 - smoothstep(0.05, 0.3, abs(fract(fx) - 0.5))) * (1.0 - smoothstep(0.25, 0.8, ffw)) * smoothstep(0.1, 0.3, u);
	c = mix(c, hem_col, hem * 0.86);
	// sound: rings running out from the wrist, each a fine trace that trembles as a loud note's does, swelling and dying away
	float w = 0.0;
	for (int i = 0; i < 3; i++) {
		float t = fract(TIME * 0.16 + float(i) / 3.0);
		float at = mix(0.1, 1.02, t);
		float shake = 0.02 * sin(v * 6.2832 * 8.0 + TIME * 2.6 + panel * 1.3) * abs(sin(v * 6.2832)) * (0.4 + t);
		float d = abs(u + shake - at);
		float fw = fwidth(u) + 0.001;
		w += (1.0 - smoothstep(0.0055, 0.0055 + fw * 1.5 + 0.004, d)) * sin(3.1416 * t) + 0.24 * exp(-d * d * 900.0) * sin(3.1416 * t);
	}
	w = min(w, 1.0);
	c = mix(c, wave_col, w * 0.75);
	// the finer ray halfway between two: a brass rib on the cloth, its light down one side
	float gap = max(u, 0.03) * (panel > 2.5 ? 0.75 : 0.8);
	float rd = (v - 0.5) * gap / mix(0.0105, 0.0052, u);
	float rfw = fwidth(rd);
	float ray = (panel > 2.5 ? 0.0 : 1.0) * (1.0 - smoothstep(1.0 - rfw, 1.0 + rfw, abs(rd))) * step(u, 0.975);
	c = mix(c, mix(brass_dark_col, mix(brass_col, brass_hi_col, smoothstep(0.1, 0.55, rd) * smoothstep(1.0, 0.6, rd)), smoothstep(-1.0, -0.1, rd)), ray);
	w *= 1.0 - ray;
	ALBEDO = lin(c);
	ROUGHNESS = 0.42;
	SPECULAR = 0.5;
	BACKLIGHT = lin(mix(through_col, hem_col, hem)) * mix(0.25, 0.8, hem) * smoothstep(0.1, 0.5, u);
	EMISSION = lin(wave_col) * w * 0.55 + lin(c) * 0.1 + lin(hem_col) * hem * 0.14;
}
"""

const BONE := """
shader_type spatial;
render_mode diffuse_burley;
uniform vec3 brass_col; uniform vec3 brass_dark_col; uniform vec3 brass_hi_col; uniform vec3 pearl_col; uniform vec3 arm_col; uniform vec3 arm_hi_col;
varying vec3 rp;
varying float kind;
vec3 lin(vec3 c) { return pow(max(c, vec3(0.0)), vec3(2.2)); }
void vertex() {
	rp = VERTEX;
	kind = COLOR.a;
}
void fragment() {
	vec3 wn = normalize((INV_VIEW_MATRIX * vec4(normalize(NORMAL), 0.0)).xyz);
	vec3 wv = normalize((INV_VIEW_MATRIX * vec4(normalize(VIEW), 0.0)).xyz);
	float ry = reflect(-wv, wn).y;
	float fres = pow(1.0 - clamp(dot(wn, wv), 0.0, 1.0), 3.0);
	vec3 c;
	if (kind > 0.75) {
		c = mix(brass_dark_col, brass_col, smoothstep(-0.7, 0.05, ry));
		c = mix(c, brass_hi_col, smoothstep(0.1, 0.62, ry) * 0.85);
		c = mix(c, brass_dark_col, 0.4 * smoothstep(0.13, 0.0, abs(ry - 0.03)));
		ROUGHNESS = 0.26; SPECULAR = 0.6; METALLIC = 0.35;
	} else if (kind > 0.25) {
		c = mix(pearl_col * vec3(0.66, 0.68, 0.8), pearl_col, smoothstep(-0.7, 0.35, ry));
		c = mix(c, mix(vec3(0.98, 0.78, 0.86), vec3(0.68, 0.94, 0.98), smoothstep(-0.3, 0.3, wn.x)), 0.5 * fres + 0.1);
		EMISSION = lin(c) * 0.1;
		ROUGHNESS = 0.16; SPECULAR = 0.6;
	} else {
		c = mix(arm_col * 0.6, arm_col, smoothstep(-0.8, 0.2, ry));
		c = mix(c, arm_hi_col, 0.6 * smoothstep(0.2, 0.85, ry) + 0.4 * fres);
		ROUGHNESS = 0.34; SPECULAR = 0.55;
	}
	ALBEDO = lin(c);
}
"""
