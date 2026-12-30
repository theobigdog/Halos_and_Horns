# The propane tank that stands beside the grill (Dec 27): a twenty-pound cylinder in white powder coat, knocked about, with a collar to carry it by,
# a brass valve and a sticker. Drawn with the yard sale's pen (yard_sale_pen.gd), one material of its own (STEEL below). Meters, front +z, up y.
# E: the valve opens, it hisses and hops about on its own gas, then shuts itself off. Laid out as town_props.gd: Act_ nodes are what moves, a
# press ends exactly as built. Nothing blows up. Every number here is a first guess.
extends RefCounted

const Pen = preload("res://scripts/yard_sale_pen.gd")
const S = preload("res://scripts/beach_pieces_shaders.gd")
const FS = preload("res://scripts/fine_shaders.gd")

# id: [label, size (measured: built_size()), E kind, its palette sections]
const SPECS := {
	"propane_tank": ["Propane tank", Vector3(0.336, 0.502, 0.336), "g_hiss", ["Kitchen", "Party", "Decorations"]],
}

const R := 0.165          # the shell
const LOW := 0.122        # where its foot dome begins
const HIGH := 0.302       # ... and its top dome
const DOME := 0.088
const COLLAR := 0.106     # the collar's radius
const TOP := 0.497        # ... and its height
const OPEN := 2.30        # radians either way from the back: how far round it goes
const WHITE := Color(0.90, 0.90, 0.87)

static var _cache := {}   # id -> [{part: mesh}, how it is moved to stand on the ground, its size]
static var _mat: ShaderMaterial


static func has(t: String) -> bool:
	return SPECS.has(t)


static func act(id: String) -> String:
	return SPECS[id][2]


static func cats(id: String) -> Array:
	return (SPECS[id][3] as Array).duplicate() if SPECS.has(id) else []


static func types() -> Dictionary:
	var out := {}
	for id: String in SPECS:
		var s: Vector3 = SPECS[id][1]
		var k := pow(s.x * s.y * s.z, 1.0 / 3.0)   # (health, speed and weight as every model prop's: prop_library.gd _by_size)
		out[id] = {"shape": "cylinder", "radius": s.x * 0.5, "height": s.y, "label": SPECS[id][0], "cat": SPECS[id][3][0], "hp": int(clampf(20.0 + 100.0 * k, 30.0, 220.0)),
				"speed": snappedf(clampf(8.2 - 3.0 * k, 4.0, 8.0), 0.1), "mass": snappedf(clampf(2.3 * k, 0.3, 4.0), 0.1)}
	return out


static func make(id: String) -> Node3D:
	if not _cache.has(id):
		_cache[id] = _put_together()
	var c: Array = _cache[id]
	var root := Node3D.new()
	var body := Node3D.new()
	body.name = "Act_Body"
	body.position = c[1]
	root.add_child(body)
	for part: String in c[0]:
		for i in (3 if part == "Gas" else 1):
			var into: Node3D = body
			if part != "Body":
				into = Node3D.new()
				into.name = "Act_%s%s" % [part, str(i) if part == "Gas" else ""]
				into.position = WHEEL_AT if part == "Wheel" else MOUTH
				into.visible = part != "Gas"
				body.add_child(into)
			var mi := MeshInstance3D.new()
			mi.name = "m_%s" % part
			mi.mesh = c[0][part]
			mi.material_override = material()
			mi.set_meta("no_grime", true)   # (it is weathered by its own shader)
			into.add_child(mi)
	return root


static func built_size(id: String) -> Vector3:
	make(id).free()
	return _cache[id][2]


static func _put_together() -> Array:
	var made := {}
	var body := Pen.new()
	_shell(body)
	_collar(body)
	_valve(body)
	_sticker(body)
	made["Body"] = body.mesh()
	var wheel := Pen.new()
	_wheel(wheel)
	made["Wheel"] = wheel.mesh()
	var gas := Pen.new()
	for q: Array in [[Vector3(0, 0, 0.0), 0.026], [Vector3(0.016, 0.014, 0.022), 0.022], [Vector3(-0.018, 0.004, 0.026), 0.021], [Vector3(0.004, -0.014, 0.032), 0.019], [Vector3(-0.004, 0.012, 0.046), 0.017]]:
		gas.egg(q[0], Vector3.ONE * float(q[1]), 6, 9, Color(0.93, 0.95, 0.97), S.GLOW)
	made["Gas"] = gas.mesh()
	var box: AABB = (made["Body"] as ArrayMesh).get_aabb().merge(Transform3D(Basis(), WHEEL_AT) * (made["Wheel"] as ArrayMesh).get_aabb())
	return [made, Vector3(0, -box.position.y, 0), box.size]


# ---------------------------------------------------------------- the shapes

static func _dome(r: float) -> float:   # (the top dome's height at r from the middle)
	return HIGH + DOME * sqrt(maxf(1.0 - pow(r / R, 2.0), 0.0))


static func _shell(k: Pen) -> void:
	var prof := []
	for i in 10:   # (two deep-drawn halves, welded round the middle)
		var t := PI * 0.5 * (1.0 - i / 9.0)
		prof.append([R * cos(t), LOW - DOME * sin(t)])
	prof[0][0] = 0.0
	prof.append([R, 0.208])
	prof.append([R + 0.0022, 0.2105])
	prof.append([R + 0.0030, 0.2140])
	prof.append([R + 0.0022, 0.2175])
	prof.append([R, 0.220])
	for i in 11:
		var t := PI * 0.5 * i / 10.0
		prof.append([R * cos(t), HIGH + DOME * sin(t)])
	prof[prof.size() - 1][0] = 0.0
	k.lathe(Vector3.ZERO, prof, 44, WHITE, S.PAINT)
	# the foot: a rolled ring, tacked on in six places, holes for the rain to run out
	k.lathe(Vector3.ZERO, [[0.1085, 0.060], [0.1085, 0.007], [0.1115, 0.001], [0.1185, 0.0], [0.1230, 0.004], [0.1225, 0.010], [0.1175, 0.016], [0.1165, 0.066]], 40, Pen.a(WHITE, 0.55), S.PAINT)
	for i in 6:
		var an := TAU * (i + 0.5) / 6.0
		var d := Vector3(cos(an), 0, sin(an))
		k.egg(d * 0.1185 + Vector3(0, 0.0625, 0), Vector3(0.011, 0.0055, 0.0055), 5, 8, Pen.a(WHITE, 0.35), S.PAINT, Basis(Vector3.UP, -an + PI * 0.5))
	for i in 3:
		var an := TAU * i / 3.0 + 0.5
		var out := Vector3(cos(an), 0, sin(an))
		var pts := PackedVector2Array()
		for q in 12:
			pts.append(Vector2(cos(TAU * q / 12.0) * 0.013, sin(TAU * q / 12.0) * 0.0075))
		k.plate(pts, 0.004, Transform3D(Basis(Vector3.UP.cross(out), Vector3.UP, out), out * 0.1163 + Vector3(0, 0.036, 0)), Color(0.05, 0.045, 0.04), S.ROUGH)


# A band of steel round the valve, open in front, a hand's hole in either side, its upper edge rolled.
static func _collar(k: Pen) -> void:
	var n := 56
	var last := []
	var rim := []
	var edges := [[[], []], [[], []]]
	for i in n + 1:
		var a := lerpf(-OPEN, OPEN, float(i) / n)   # (0: the back)
		var d := Vector3(sin(a), 0, -cos(a))
		var lean := func(y: float) -> float: return COLLAR + 0.10 * (y - 0.37) * (y - 0.37) / 0.13
		var top := TOP - 0.052 * smoothstep(OPEN - 0.55, OPEN, absf(a))
		var foot := _dome(COLLAR) - 0.004
		var u := absf(absf(a) - 1.35) * COLLAR / 0.044
		var half := 0.0175 * sqrt(maxf(1.0 - pow(u, 3.0), 0.0)) if u < 1.0 else 0.0
		var mid := 0.441
		var row := []
		for y: float in [foot, mid - half, mid + half, top]:
			for sg: float in [1.0, -1.0]:
				var p := d * (float(lean.call(y)) + sg * 0.0016) + Vector3(0, y, 0)
				row.append([p, d * sg, Vector2(a * COLLAR, y)])
		rim.append(d * float(lean.call(top)) + Vector3(0, top, 0))
		if half > 0.0:
			var s := 0 if a < 0.0 else 1
			edges[s][0].append(d * float(lean.call(mid + half)) + Vector3(0, mid + half, 0))
			edges[s][1].push_front(d * float(lean.call(mid - half)) + Vector3(0, mid - half, 0))
		if not last.is_empty():
			for b: int in [0, 4]:   # (under the holes, over them)
				for sg in 2:
					var ids := []
					for q: Array in [last[b + sg], row[b + sg], row[b + 2 + sg], last[b + 2 + sg]]:
						ids.append(k.solid.add(q[0], q[1], WHITE, q[2], Vector2(S.PAINT, 0.37)))
					if (last[b][0] as Vector3).distance_to(last[b + 2][0]) > 0.0005:
						k.solid.quad(ids[0], ids[1], ids[2], ids[3])
		last = row
	k.tube(rim, 0.0052, 8, Pen.a(WHITE, 0.35), S.PAINT)
	for e: Array in edges:   # (the holes' rolled lips)
		k.tube(e[0] + e[1], 0.0034, 7, Pen.a(WHITE, 0.4), S.PAINT, 0, true)
	for sg: float in [-1.0, 1.0]:   # (its two upright ends, and the weld it stands in)
		var d := Vector3(sin(sg * OPEN), 0, -cos(sg * OPEN))
		k.tube([d * COLLAR + Vector3(0, _dome(COLLAR) - 0.004, 0), rim[0] if sg < 0.0 else rim[n]], 0.0036, 7, Pen.a(WHITE, 0.35), S.PAINT)
	for i in 9:
		var a := lerpf(-OPEN + 0.1, OPEN - 0.1, i / 8.0)
		k.egg(Vector3(sin(a) * (COLLAR + 0.003), _dome(COLLAR + 0.003), -cos(a) * (COLLAR + 0.003)), Vector3(0.012, 0.0042, 0.0042), 4, 8, Pen.a(WHITE, 0.3), S.PAINT, Basis(Vector3.UP, -a))


const WHEEL_AT := Vector3(0, 0.474, 0)
const MOUTH := Vector3(0, 0.436, 0.078)


static func _valve(k: Pen) -> void:
	var brass := Color(0.80, 0.62, 0.30)
	var crown := HIGH + DOME
	k.lathe(Vector3(0, crown, 0), [[0.030, -0.004], [0.028, 0.006], [0.021, 0.008]], 20, Pen.a(WHITE, 0.3), S.PAINT)                                  # (the boss it is screwed into)
	k.lathe(Vector3(0, crown, 0), [[0.0205, 0.006], [0.0205, 0.018], [0.0190, 0.020]], 6, brass, S.METAL)                                              # (a hexagon for the wrench)
	k.lathe(Vector3(0, crown, 0), [[0.0155, 0.018], [0.0150, 0.060], [0.0110, 0.066], [0.0110, 0.074], [0.0130, 0.075], [0.0130, 0.080], [0.0, 0.081]], 16, brass, S.METAL)
	var out := Transform3D(Pen.basis_y(Vector3.BACK), Vector3(0, MOUTH.y, 0.010))
	k.lathe(out.origin, [[0.0115, 0.0], [0.0115, 0.026], [0.0170, 0.028]], 14, brass, S.METAL, out.basis)
	k.lathe(out.origin, [[0.0215, 0.026], [0.0232, 0.028], [0.0232, 0.034], [0.0212, 0.036], [0.0212, 0.042], [0.0232, 0.044], [0.0232, 0.050], [0.0212, 0.052], [0.0212, 0.058], [0.0225, 0.060], [0.0215, 0.064], [0.0130, 0.064], [0.0110, 0.052], [0.0, 0.052]], 22, Color(0.09, 0.09, 0.10), S.GLOSS, out.basis)
	k.lathe(out.origin, [[0.0225, 0.026], [0.0, 0.0262]], 22, Color(0.09, 0.09, 0.10), S.GLOSS, out.basis)
	# the relief valve on the side, a little plug on a chain
	var side := Pen.basis_y(Vector3(-0.8, 0.0, -0.6).normalized())
	k.lathe(Vector3(0, crown + 0.040, 0), [[0.0085, 0.010], [0.0085, 0.024], [0.0105, 0.0245], [0.0105, 0.033], [0.0070, 0.0345], [0.0, 0.0345]], 10, brass, S.METAL, side)
	var chain := []
	for i in 9:
		var t := i / 8.0
		chain.append(Vector3(0.012, crown + 0.050, 0.004).lerp(Vector3(0.045, _dome(0.055) + 0.003, 0.036), t) - Vector3(0, 0.018 * sin(PI * t), 0))
	k.tube(chain, 0.0014, 5, Color(0.60, 0.60, 0.58), S.METAL)
	k.lathe(Vector3(0.045, _dome(0.055) - 0.002, 0.036), [[0.0145, 0.0], [0.0145, 0.010], [0.0130, 0.013], [0.0, 0.0135]], 14, Color(0.80, 0.16, 0.12), S.GLOSS)


static func _wheel(k: Pen) -> void:
	var red := Color(0.72, 0.13, 0.10)
	k.lathe(Vector3.ZERO, [[0.0, -0.004], [0.0140, -0.004], [0.0150, 0.0], [0.0150, 0.011], [0.0120, 0.014], [0.0, 0.0145]], 16, red, S.GLOSS)
	k.lathe(Vector3.ZERO, [[0.0065, 0.0140], [0.0065, 0.0185], [0.0045, 0.0195], [0.0, 0.0195]], 6, Color(0.66, 0.65, 0.62), S.METAL)
	var pts := []
	for i in 40:   # (a rim with waves for fingers)
		var a := TAU * i / 40.0
		var r := 0.0345 + 0.0016 * cos(a * 10.0)
		pts.append(Vector3(cos(a) * r, 0.005, sin(a) * r))
	k.tube(pts, 0.0062, 8, red, S.GLOSS, 0, true, Vector3.UP)
	for i in 5:
		var d := Vector3(cos(TAU * i / 5.0), 0, sin(TAU * i / 5.0))
		k.tube([d * 0.012 + Vector3(0, 0.005, 0), d * 0.032 + Vector3(0, 0.005, 0)], 0.0042, 6, red, S.GLOSS, 0)


# On the shell in front: what it is, what it does, and the one thing not to do with it.
static func _sticker(k: Pen) -> void:
	var on := func(r: float) -> Callable:   # (x round it, y up it)
		return func(x: float, y: float, w: float) -> Array:
			var a := x / R
			var d := Vector3(sin(a), 0, cos(a))
			return [d * (R + r + w) + Vector3(0, y, 0), d]
	var sheet := func(c: Vector2, s: Vector2, r: float, col: Color, round_: float) -> void:
		var n := 14
		var rows := 6
		for i in n:
			for j in rows:
				var ids := []
				for q: Array in [[i, j], [i + 1, j], [i + 1, j + 1], [i, j + 1]]:
					var x := s.x * (float(q[0]) / n - 0.5)
					var y := s.y * (float(q[1]) / rows - 0.5)
					var ex := absf(x) - (s.x * 0.5 - round_)
					if ex > 0.0:   # (round corners)
						y *= 1.0 - (1.0 - sqrt(maxf(1.0 - pow(ex / round_, 2.0), 0.0))) * round_ / (s.y * 0.5)
					var p: Array = (on.call(r) as Callable).call(c.x + x, c.y + y, 0.0)
					ids.append(k.solid.add(p[0], p[1], col, Vector2(x, y), Vector2(S.VARNISH, 0.61)))
				k.solid.quad(ids[0], ids[1], ids[2], ids[3])
	var ink := Color(0.10, 0.10, 0.12)
	var red := Color(0.80, 0.14, 0.10)
	sheet.call(Vector2(0, 0.262), Vector2(0.190, 0.066), 0.0006, Color(0.95, 0.94, 0.90), 0.008)
	sheet.call(Vector2(0, 0.158), Vector2(0.190, 0.076), 0.0006, Color(0.98, 0.78, 0.16), 0.008)
	k.words("PROPANE", _at_y(on.call(0.0010), 0.250), 0.034, red, {"weight": 0.21, "gap": 0.20, "fit": 0.168, "sub": S.VARNISH})
	k.words("UNDER A LOT OF PRESSURE", _at_y(on.call(0.0010), 0.234), 0.0082, ink, {"weight": 0.17, "gap": 0.24, "fit": 0.168, "sub": S.VARNISH})
	k.words("DO NOT HUG", _at_y(on.call(0.0010), 0.163), 0.0215, ink, {"weight": 0.21, "gap": 0.22, "fit": 0.168, "sub": S.VARNISH})
	k.words("KEEP AWAY FROM", _at_y(on.call(0.0010), 0.146), 0.0105, ink, {"weight": 0.18, "gap": 0.24, "fit": 0.168, "sub": S.VARNISH})
	k.words("FIRE AND BRIMSTONE", _at_y(on.call(0.0010), 0.130), 0.0105, ink, {"weight": 0.18, "gap": 0.24, "fit": 0.168, "sub": S.VARNISH})


static func _at_y(on: Callable, y: float) -> Callable:
	return func(x: float, yy: float, w: float) -> Array: return on.call(x, y + yy, w * 0.15)   # (each stroke of a letter lies a little over the last: 0.2 mm is enough on a sticker)


# ---------------------------------------------------------------- how it is painted

# The pen's numbers of substances (UV2.x), of which a tank has: PAINT the powder coat (COLOR.a: 1 a face, toward 0 an edge or a weld, where it goes
# first), METAL, GLOSS plastic, VARNISH the stickers, ROUGH a hole's dark, GLOW the gas.
const STEEL := """
shader_type spatial;
render_mode diffuse_burley;
varying vec3 lp;
varying flat int sub;
varying flat float seed;
NOISE
void vertex() { lp = VERTEX; sub = int(UV2.x + 0.5); seed = UV2.y; }
void fragment() {
	vec3 base = COLOR.rgb; vec3 col = base; vec3 glow = vec3(0.0);
	float rough = 0.5; float spec = 0.45; float metal = 0.0;
	float pw = length(fwidth(lp)) * 0.7 + 1e-6;
	float near = 1.0 - smoothstep(0.0012, 0.004, pw);
	vec3 rv = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, NORMAL), 0.0)).xyz;
	if (sub == 0) {
		float worn = 1.0 - COLOR.a;
		float big = fb(lp * 9.0 + 3.0);
		float mott = fb(lp * 37.0 + 1.0);
		float an = atan(lp.x, lp.z);
		col = base * (0.93 + 0.10 * big);
		col = mix(col, col * vec3(1.0, 0.965, 0.88), smoothstep(0.35, 0.7, big) * 0.6);            // yellowed by the sun, unevenly
		// dust and splashes round the foot, and in the crook under the collar
		float foot = 1.0 - smoothstep(0.02, 0.15, lp.y + 0.09 * (mott - 0.5));
		float crook = (1.0 - smoothstep(0.004, 0.028, abs(length(lp.xz) - 0.106))) * (1.0 - smoothstep(0.366, 0.386, lp.y)) * smoothstep(0.34, 0.36, lp.y);
		col = mix(col, vec3(0.50, 0.44, 0.35) * (0.8 + 0.4 * mott), clamp(foot * 0.42 + crook * 0.36, 0.0, 1.0));
		// gray scrapes round its widest part, where it has stood among others and ridden in trunks
		float belt = smoothstep(0.1640, 0.1655, length(lp.xz)) * (0.35 + 0.65 * smoothstep(0.44, 0.62, fb(vec3(an * 1.7, lp.y * 11.0, 2.0))));
		float scrape = smoothstep(0.66, 0.72, n3(vec3(an * 6.0, lp.y * 620.0, 4.0)) * 0.72 + n3(vec3(an * 24.0, lp.y * 90.0, 8.0)) * 0.28);
		col = mix(col, vec3(0.46, 0.46, 0.46), belt * scrape * 0.62 * smoothstep(0.004, 0.0015, pw));
		col = mix(col, col * 0.93, belt * 0.5);
		// chips, down to rust; most on the edges, the welds and the foot
		float nk = fb(lp * 31.0 + seed * 3.0) * 0.56 + n3(lp * 118.0 + seed) * 0.29 + mix(0.5, n3(lp * 330.0), near) * 0.15;
		float th = 0.275 + 0.22 * worn + 0.07 * (1.0 - smoothstep(0.0, 0.07, lp.y)) + 0.05 * (1.0 - smoothstep(0.003, 0.008, abs(lp.y - 0.214)));
		float bare = 1.0 - smoothstep(th - 0.010, th + 0.006, nk);
		float ring = (1.0 - smoothstep(th, th + 0.05, nk)) * (1.0 - bare);
		vec3 rust = mix(vec3(0.45, 0.22, 0.10), vec3(0.25, 0.13, 0.08), smoothstep(0.3, 0.7, n3(lp * 160.0 + 5.0)));
		// it runs down from the weld and from under the collar
		float rx = an * 13.0;
		float len = 0.02 + 0.11 * pow(abs(n3(vec3(rx, 9.0, 1.0))), 2.0);
		float start = smoothstep(0.60, 0.72, n3(vec3(rx, 2.0, 3.0)));
		float d1 = 0.213 - lp.y;
		float d2 = 0.362 - lp.y;
		float drip = start * max((1.0 - smoothstep(len * 0.2, len, d1)) * step(0.0, d1), 0.8 * (1.0 - smoothstep(len * 0.2, len, d2)) * step(0.0, d2)) * step(0.10, length(lp.xz));
		col = mix(col, vec3(0.62, 0.42, 0.26), drip * 0.42);
		col = mix(col, vec3(0.55, 0.38, 0.25), ring * 0.55);
		col = mix(col, rust, bare);
		rough = mix(0.36 + 0.14 * big + 0.25 * foot, 0.92, max(bare, drip * 0.6));
		spec = mix(0.5, 0.25, bare);
	} else if (sub == 4) {
		float up = smoothstep(-0.2, 0.6, rv.y);
		float pat = smoothstep(0.50, 0.76, fb(lp * 70.0 + seed * 5.0));
		col = base * (mix(0.55, 1.15, up) + 0.35 * exp(-pow(abs((atan(rv.x, rv.z) + 0.7) / 0.35), 2.0)) * up);
		col = mix(col, base * vec3(0.52, 0.45, 0.36), pat * 0.6);
		metal = 0.35 * (1.0 - pat); rough = mix(0.30, 0.7, pat); spec = 0.6;
	} else if (sub == 5) {
		float scuff = smoothstep(0.62, 0.74, fb(lp * 90.0 + seed * 3.0));
		col = mix(base * (0.92 + 0.14 * fb(lp * 30.0)), base * 0.7 + 0.14, scuff * 0.5);
		rough = mix(0.38, 0.75, scuff);
	} else if (sub == 6) {
		// a sticker: faded, its corners rubbed, gone where the coat is gone
		float wn = fb(vec3(lp.xy * 60.0, 4.0)) * 0.6 + n3(vec3(lp.xy * 210.0, 2.0)) * 0.4;
		float gone = 1.0 - smoothstep(0.25, 0.28, wn);
		col = mix(base, vec3(dot(base, vec3(0.35, 0.5, 0.15))), 0.14) * (0.90 + 0.14 * fb(lp * 30.0));
		col = mix(col, vec3(0.84, 0.83, 0.78), gone);
		rough = 0.42 + 0.3 * gone;
	} else if (sub == 9) {
		col = base; glow = base * 0.35; rough = 1.0; spec = 0.0;
	} else {
		rough = 0.95; spec = 0.2;
	}
	ALBEDO = pow(clamp(col, vec3(0.0), vec3(1.0)), vec3(2.2));
	EMISSION = pow(max(glow, vec3(0.0)), vec3(2.2));
	ROUGHNESS = rough;
	SPECULAR = spec;
	METALLIC = metal;
}
"""


static func material() -> ShaderMaterial:
	if _mat == null:
		_mat = ShaderMaterial.new()
		_mat.shader = load("res://scripts/shader_ahead.gd").of(STEEL.replace("NOISE", FS.NOISE))
	return _mat


# (fx_warmup.gd draws it once behind the menus)
static func materials() -> Array:
	return [material()]


# ---------------------------------------------------------------- E

const TIME := {"g_hiss": 2.5}
const VERBS := {"g_hiss": "open the valve"}
const HOPS := [[0.52, 0.36, 0.115], [0.88, 0.30, 0.080], [1.18, 0.34, 0.100], [1.52, 0.24, 0.050], [1.76, 0.16, 0.022]]   # [when, how long, how high]
const GAS := [0.30, 2.02]     # s: from the first hiss to the last
const SPITS := [2.10, 2.19, 2.27]


# [when, sound (prop_anim_sounds.gd), dB]
static func sounds(_kind: String) -> Array:
	var out := [[0.0, "valve_opens", -9.0], [GAS[0], "foam_more", -15.0], [1.98, "valve_shuts", -9.0], [2.3, "y_latch", -20.0]]
	for h: Array in HOPS:
		out.append([float(h[0]) + float(h[1]), "y_clank", -21.0 + 60.0 * float(h[2])])
	return out


static func pose(id: String, acts: Dictionary, t: float) -> void:
	for n: String in acts:   # (everything home first)
		var nd: Node3D = acts[n]
		nd.transform = nd.get_meta("rest")
		nd.visible = nd.get_meta("shown", true)
	if t <= 0.0 or t >= float(TIME[act(id)]):
		return
	acts["Wheel"].transform *= Transform3D(Basis(Vector3.UP, -TAU * 1.5 * (smoothstep(0.02, 0.42, t) - smoothstep(1.98, 2.42, t))), Vector3.ZERO)
	# it shivers, then hops, leaning a little another way each time and turning back again
	var up := 0.0
	var tip := Vector2.ZERO
	var on := smoothstep(GAS[0], GAS[0] + 0.1, t) * (1.0 - smoothstep(GAS[1] - 0.12, GAS[1], t))
	for i in HOPS.size():
		var u: float = (t - float(HOPS[i][0])) / float(HOPS[i][1])
		if u > 0.0 and u < 1.0:
			up = 4.0 * float(HOPS[i][2]) * u * (1.0 - u)
			tip = Vector2.from_angle(i * 2.4 + 0.6) * sin(PI * u) * float(HOPS[i][2]) * 1.15
	var body: Node3D = acts["Body"]
	var rest: Transform3D = body.get_meta("rest")
	# (up is up however it lies: sports_props.gd bounced)
	var lies := body.get_parent_node_3d().global_basis.orthonormalized() if body.is_inside_tree() else Basis()
	body.transform = Transform3D(Basis(Vector3.RIGHT, tip.x) * Basis(Vector3.BACK, tip.y) * Basis(Vector3.UP, 0.022 * on * sin(t * 71.0)), lies.inverse() * Vector3(0, up, 0)) * rest
	# puffs out of the mouth, one after another: small, swelling as they go, gone
	for i in 3:
		var g: Node3D = acts["Gas%d" % i]
		var f := -1.0
		if t > GAS[0] and t < GAS[1]:
			f = fposmod((t - GAS[0]) / 0.33 + i / 3.0, 1.0)
			if t - GAS[0] < f * 0.33 or GAS[1] - t < (1.0 - f) * 0.33:   # (each whole, none cut off in the middle)
				f = -1.0
		elif t > SPITS[i] and t < SPITS[i] + 0.16:
			f = (t - SPITS[i]) / 0.16
		g.visible = f >= 0.0
		if g.visible:
			var size := maxf((0.35 + 1.1 * f) * (1.0 - smoothstep(0.62, 1.0, f)), 0.02) * (1.0 if t < GAS[1] else 0.55)
			g.transform = (g.get_meta("rest") as Transform3D) * Transform3D(Basis(Vector3.BACK, i * 2.1).scaled(Vector3.ONE * size), Vector3(0, 0.035 * f, 0.015 + 0.17 * f))
