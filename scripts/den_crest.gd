# The crest of the Demon Den: the great horned skull on its front gable.
#
# Ted, Nov 30, after five rounds of patching the old one: "I just can't get happy with them. Let's start over
# with that one too. I want it to have really wicked horns, and I want some visible texture. Use the horns from
# the skins that we already worked out as a starting place. My favorites are Devil, Corkscrew and 4-horns, so
# that kind of style. Maybe try this approach - build the skull out front, starting from the horns as a model?
# ... The teeth on the skull still never looked like teeth. But I like the charcoal/ember background for eye-
# and nose-sockets."
#
# So, horns first. They ARE the wardrobe's horns (horn_crowns.gd) grown to the size of a building: the same
# swept tube with a tapering, keeled, twisting cross-section and ridged growth rings, and the same shader
# (copied below with one more number, `grain`, because the wardrobe's is measured on a horn 0.6 tall).
#   - the great pair is the Devil ("horns"): out and up from the temples, the tips hooking back in;
#   - the second pair is the Corkscrew ("horns_twist"): black, a sharp keel winding round a spiralling
#     shaft, angry red streaks following the twist;
#   - two pairs at once is the 4-horns layout.
# What he threw out before, so nobody goes back there: pale smooth bone horns sweeping straight out sideways
# ("steer horns"), a fat pale lyre ("too massive, or too wide"), thin smooth glowing iron blades.
#
# Then the skull, fitted to them: one sheet of bone laid out in rows (top of the head down to the gum line)
# and columns (wall to wall round the face), the grid lines placed ON the features, so the eye sockets and the
# nose are holes cut exactly along grid lines. Behind each hole is a real funnel of darkening bone with a bed
# of coals at the bottom. A boss of bone stands round each horn where it leaves the skull. The upper jaw ends
# in a thick ridge with a row of teeth rooted in its underside (incisors, long canines, cheek teeth, each its
# own shape, set along the jaw's curve); the lower jaw hangs open under it with its own row.
#
# Everything is in the building's space: +z is the front, the gable wall's face is z = 5. Hard limits for
# anything drawn here: |x| <= 4.4, y 4.0 to 11.65, z 4.6 to 6.2. Budget: 5,000 triangles.
# tools/_crest_view.gd shows it alone from every side and prints the count and the box.
extends RefCounted

const WALL := 5.0
const BACK_LIMIT := 4.72   # (nothing may reach back into the room: its wall face is z = 4.6)
const PALE := Color(0.9, 0.86, 0.72)
const ENAMEL := Color(0.9, 0.82, 0.6)   # (Ted, Dec 1: "a little yellowing is necessary too")

# The wardrobe's horn shader (HornCrowns.SHADER), measured for a horn metres long: `grain` turns metres into
# the wardrobe's units for every pattern laid in space, `relief` deepens the bump to match, and `fibre` adds
# the long fibres of keratin that only show at this size. UV = (round the horn, along it); the streaks follow
# UV.x, which here turns with the keel.
const SHADER := """
shader_type spatial;
uniform vec3 base_col;
uniform vec3 crest_col;
uniform vec3 tip_col;
uniform float rings = 9.0;
uniform float heat_amount = 1.0;
uniform float crack_glow = 0.5;
uniform float gloss = 0.5;
uniform float streaks = 0.0;
uniform float grain = 0.17;
uniform float relief = 5.0;
uniform float fibre = 0.5;
uniform float root_heat = 0.0;
uniform bool detail = true;
varying vec3 lp;
void vertex() { lp = VERTEX * grain; }
float h3(vec3 p) { p = fract(p * 0.1031); p += dot(p, p.zyx + 31.32); return fract((p.x + p.y) * p.z); }
float n3(vec3 p) {
	vec3 i = floor(p); vec3 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h3(i), h3(i + vec3(1, 0, 0)), f.x), mix(h3(i + vec3(0, 1, 0)), h3(i + vec3(1, 1, 0)), f.x), f.y),
			mix(mix(h3(i + vec3(0, 0, 1)), h3(i + vec3(1, 0, 1)), f.x), mix(h3(i + vec3(0, 1, 1)), h3(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
void fragment() {
	float u = UV.y;
	float ring = rings > 0.0 ? 0.5 + 0.5 * cos(6.28318 * u * rings) : 0.5;
	float ridge = pow(ring, 6.0);
	float groove = smoothstep(0.3, 0.0, ring) * step(0.5, rings);
	float g = n3(lp * 30.0);
	float g2 = n3(lp * 90.0);
	float fine = 0.5 + 0.5 * sin(u * 140.0 + g * 5.0);
	float fib = 0.5 + 0.5 * sin(UV.x * 6.28318 * 17.0 + g * 4.0 + n3(lp * 11.0) * 6.0);
	vec3 col = mix(base_col * 0.7, base_col * 1.3, g);
	col = mix(col, crest_col, ridge * 0.7 * (1.0 - smoothstep(0.75, 0.95, u)));
	col = mix(col, crest_col * 0.6, fibre * smoothstep(0.6, 1.0, fib) * 0.3 * (1.0 - smoothstep(0.7, 0.95, u)));
	col *= (1.0 - groove * 0.5) * (0.84 + 0.16 * fine) * (0.75 + 0.25 * g2);
	float crack = 1.0 - smoothstep(0.0, 0.05, abs(n3(lp * vec3(14.0, 45.0, 14.0) + vec3(0.0, u * 6.0, 0.0)) - 0.5));
	crack *= smoothstep(0.45, 0.6, n3(lp * 9.0 + 3.0)) * crack_glow;
	col *= 1.0 - crack * 0.7;
	float tipw = smoothstep(0.62, 1.0, u);
	col = mix(col, tip_col * (heat_amount > 0.0 ? 0.3 : 1.0), tipw * 0.85);
	float flick = 0.85 + 0.15 * sin(TIME * 3.0 + u * 12.0) * sin(TIME * 1.7 + 2.0);
	float glow = heat_amount * (pow(tipw, 3.0) * 2.0 + groove * tipw) + crack * (0.4 + heat_amount) * 1.4;
	// where it comes out of the skull it still smoulders in its grooves
	float rootw = 1.0 - smoothstep(0.03, 0.3, u + 0.06 * (g - 0.5));
	glow += root_heat * rootw * (groove * 0.9 + smoothstep(0.75, 1.0, 1.0 - fib) * 0.35);
	if (streaks > 0.0) {
		float sv = fract(UV.x * streaks + 0.5 + 0.05 * sin(u * 40.0 + g * 6.0));
		float streak = 1.0 - smoothstep(0.0, 0.085, abs(sv - 0.5));
		streak *= 0.45 + 0.55 * smoothstep(0.0, 0.7, u);
		streak *= 0.55 + 0.45 * smoothstep(0.3, 0.7, n3(lp * vec3(8.0, 8.0, 8.0) + 5.0));
		col = mix(col, tip_col * 0.35, streak * 0.8);
		glow += streak * 1.6;
	}
	ALBEDO = col;
	EMISSION = tip_col * glow * flick;
	ROUGHNESS = mix(0.9, 0.35, gloss * (0.5 + 0.5 * ridge));
	SPECULAR = 0.25 + 0.3 * gloss;
	if (detail) {
		float height = (fine * 0.002 - groove * 0.006 - crack * 0.008 + g2 * 0.003 + fib * 0.004 * fibre) * relief;
		vec3 dpx = dFdx(VERTEX);
		vec3 dpy = dFdy(VERTEX);
		vec3 r1 = cross(dpy, NORMAL);
		vec3 r2 = cross(NORMAL, dpx);
		float det = dot(dpx, r1);
		vec3 grad = sign(det) * (dFdx(height) * r1 + dFdy(height) * r2);
		NORMAL = normalize(abs(det) * NORMAL - grad);
	}
}
"""

# This file's buckets and how each looks (the colours are the wardrobe's own: HornCrowns.LOOKS "horns" and
# "horns_twist"). "rings" must match between the mesh (ridges) and the shader (colour bands).
const LOOKS := {
	"crest_horn": {"base": Color(0.06, 0.012, 0.012), "crest": Color(0.3, 0.05, 0.04), "tip": Color(0.9, 0.08, 0.02),
			"rings": 13.0, "heat": 1.0, "cracks": 0.6, "gloss": 0.65, "streaks": 0.0, "root": 0.3},
	"crest_twist": {"base": Color(0.025, 0.018, 0.02), "crest": Color(0.12, 0.03, 0.03), "tip": Color(1.0, 0.12, 0.02),
			"rings": 0.0, "heat": 0.5, "cracks": 0.7, "gloss": 0.8, "streaks": 3.0, "root": 0.0},
}

static var _mats := {}
# The eye and nose hollows seen from the front (their outlines, a little enlarged): nothing behind the face may
# stand in them. (Ted, Dec 1: "the eye-sockets of the front skull are being clipped just a little bit, in the
# back of each socket". The horns' roots and their collars of bone reached in behind the face and showed
# through the holes.)
static var _zones: Array = []


# The material for one of this file's own buckets (any bucket whose name begins "crest_": DemonDen.part_material
# sends those here). Everything else it draws goes in the Den's ordinary buckets ("bone", "tooth", "coal"...).
static func material(bucket: String, low: bool) -> ShaderMaterial:
	var key := "%s_%d" % [bucket, int(low)]
	if not _mats.has(key):
		if not _mats.has("shader"):
			var sh: Shader = load("res://scripts/shader_ahead.gd").of(SHADER)
			_mats["shader"] = sh
		var look: Dictionary = LOOKS.get(bucket, LOOKS["crest_horn"])
		var m := ShaderMaterial.new()
		m.shader = _mats["shader"]
		for n: String in ["base", "crest", "tip"]:
			var c: Color = look[n]
			m.set_shader_parameter(n + "_col", Vector3(c.r, c.g, c.b))
		m.set_shader_parameter("rings", look["rings"])
		m.set_shader_parameter("heat_amount", look["heat"])
		m.set_shader_parameter("crack_glow", look["cracks"])
		m.set_shader_parameter("gloss", look["gloss"])
		m.set_shader_parameter("streaks", look["streaks"])
		m.set_shader_parameter("root_heat", look["root"])
		m.set_shader_parameter("detail", not low)
		_mats[key] = m
	return _mats[key]


# ---------------------------------------------------------------- the horns

# The great pair's centre line (right-hand horn): the wardrobe's Devil, out and up, the tip hooking back in.
static func _devil(u: float) -> Vector3:
	var t := clampf((u - 0.55) / 0.45, 0.0, 1.0)
	return Vector3(0.75 + 1.15 * u + 0.75 * sin(u * PI) - 0.9 * t * t,
			7.2 + 3.0 * u - 0.2 * t * t,
			5.3 + 0.46 * sin(minf(u * 6.0, 1.0) * PI * 0.5) + 0.2 * t * t)


static func _devil_r(u: float) -> float:
	return 0.34 * pow(1.0 - u, 0.95) + 0.012


# The second pair: the wardrobe's Corkscrew, a straight shaft leaning out, its centre line spiralling round it.
static func _twist(u: float) -> Vector3:
	var axis := Vector3(0.84, 0.5, 0.25).normalized()
	var a := axis.cross(Vector3.FORWARD).normalized()
	var b := axis.cross(a)
	var th := u * TAU * 3.0
	var hr := 0.09 * (1.0 - 0.6 * u)
	return Vector3(0.86, 6.62, 5.42) + axis * 2.7 * u + (a * cos(th) + b * sin(th)) * hr - a * 0.09


static func _twist_r(u: float) -> float:
	return 0.2 * pow(1.0 - u, 0.9) + 0.008


# One horn, as HornCrowns._mesh builds them: rings of points round a centre line, the cross-section tapering,
# keeled, flattened and turning as it goes. `us` are the places along it (0 root to 1 tip) where rings of
# points stand: for a ringed horn they are put on every crest and in every groove. The points turn WITH the
# twist, so the keel is always on a corner and stays sharp. o: "rings", "ridge" (height of a growth ring),
# "twist" (turns), "keel", "flat". No root cap: the root is inside its boss of bone.
static func _horn(K, st: SurfaceTool, path: Callable, rad: Callable, us: Array, sides: int, o: Dictionary, mirror: bool) -> void:
	var rings: float = o.get("rings", 0.0)
	var ridge_h: float = o.get("ridge", 0.0)
	var turns: float = o.get("twist", 0.0)
	var keel: float = o.get("keel", 0.0)
	var flat: float = o.get("flat", 0.0)
	var n := us.size()
	var tan0: Vector3 = (path.call(0.01) - path.call(0.0)).normalized()
	var nrm := (Vector3.BACK - tan0 * Vector3.BACK.dot(tan0)).normalized()
	var rows := []
	var mids := []
	var tg := tan0
	for i in n:
		var u: float = us[i]
		var c: Vector3 = path.call(u)
		tg = (path.call(minf(u + 0.01, 1.0)) - path.call(maxf(u - 0.01, 0.0))).normalized()
		nrm = (nrm - tg * nrm.dot(tg)).normalized()
		var bin := tg.cross(nrm)
		var r: float = rad.call(u)
		var ridge := 1.0
		if rings > 0.0:
			ridge += ridge_h * pow(0.5 + 0.5 * cos(TAU * u * rings), 3.0) * (1.0 - smoothstep(0.8, 0.95, u))
		var tw := u * TAU * turns
		var row := PackedVector3Array()
		for j in sides:
			var ph := TAU * j / sides
			var shape := 1.0 - flat * cos(2.0 * ph) + keel * pow(maxf(cos(ph), 0.0), 6.0)
			shape *= 1.0 + 0.04 * sin(ph * 3.0 + u * 23.0)   # a gnarled, uneven surface
			var p := _clear(c + (nrm * cos(ph + tw) + bin * sin(ph + tw)) * r * ridge * shape, c)
			p.z = maxf(p.z, BACK_LIMIT)
			if mirror:
				p.x = -p.x
			row.append(p)
		if mirror:
			c.x = -c.x
		rows.append(row)
		mids.append(c)
	K._grp(st)
	var white := Color(1, 1, 1)
	for i in n - 1:
		var u0: float = us[i]
		var u1: float = us[i + 1]
		for j in sides:
			var j1 := (j + 1) % sides
			var a: Vector3 = rows[i][j]
			var b: Vector3 = rows[i + 1][j]
			var c: Vector3 = rows[i + 1][j1]
			var d: Vector3 = rows[i][j1]
			var out: Vector3 = (a + c) * 0.5 - (mids[i] + mids[i + 1]) * 0.5
			var x0 := float(j) / sides
			var x1 := float(j + 1) / sides
			K._t(st, a, b, c, white, out, Vector2(x0, u0), Vector2(x0, u1), Vector2(x1, u1))
			K._t(st, a, c, d, white, out, Vector2(x0, u0), Vector2(x1, u1), Vector2(x1, u0))
	# the point
	if mirror:
		tg.x = -tg.x
	var tip: Vector3 = mids[n - 1] + tg * float(rad.call(1.0)) * 3.0
	for j in sides:
		var j1 := (j + 1) % sides
		var a: Vector3 = rows[n - 1][j]
		var d: Vector3 = rows[n - 1][j1]
		K._t(st, a, tip, d, white, (a + d) * 0.5 - mids[n - 1] + tg * 0.001, Vector2(float(j) / sides, 1.0), Vector2((j + 0.5) / sides, 1.0), Vector2(float(j + 1) / sides, 1.0))


# Where a ringed horn's rings of points go: three to a growth ring (its crest, the foot of it, its groove)
# as far as the rings run, then a few to the tip.
static func _ring_places(rings: float, upto: int) -> Array:
	var us := []
	for kk in upto:
		for f: float in [0.0, 0.25, 0.6]:
			us.append((kk + f) / rings)
	var last: float = us[us.size() - 1]
	for f: float in [0.3, 0.55, 0.78, 1.0]:
		us.append(lerpf(last, 1.0, f))
	return us


static func _even(n: int) -> Array:
	var us := []
	for i in n + 1:
		us.append(float(i) / n)
	return us


# Is p behind the face and in line with one of its hollows?
static func _in_zone(p: Vector3) -> bool:
	if p.z > _front(p.x, p.y) + 0.03:
		return false
	for z: PackedVector2Array in _zones:
		if Geometry2D.is_point_in_polygon(Vector2(p.x, p.y), z):
			return true
	return false


# p, drawn in toward c (the middle of its ring) until it is clear of the hollows.
static func _clear(p: Vector3, c: Vector3) -> Vector3:
	if _zones.is_empty() or not _in_zone(p):
		return p
	for t: float in [0.9, 0.8, 0.7, 0.6, 0.5, 0.4, 0.3, 0.2, 0.1]:
		var q := c.lerp(p, t)
		if not _in_zone(q):
			return q
	return c


# A hollow's outline, enlarged about its middle.
static func _zone(loop: Array, grow: float) -> PackedVector2Array:
	var c := Vector2.ZERO
	for p: Vector3 in loop:
		c += Vector2(p.x, p.y) / loop.size()
	var out := PackedVector2Array()
	for p: Vector3 in loop:
		out.append(c + (Vector2(p.x, p.y) - c) * grow)
	return out


# ---------------------------------------------------------------- the skull's sheet of bone

# Rows, top of the head to the gum line: [height, half width, how far the middle stands off the wall].
const ROWS := [
	[7.60, 0.06, 0.30],
	[7.53, 0.40, 0.50],
	[7.38, 0.64, 0.68],
	[7.20, 0.77, 0.80],
	[7.04, 0.84, 0.90],   # 4 the forehead above the brow
	[6.95, 0.87, 1.00],   # 5 the brow's crest
	[6.88, 0.86, 0.93],   # 6 under the brow: the sockets' top edge
	[6.67, 0.84, 0.84],   # 7 the middle of the sockets
	[6.46, 0.88, 0.88],   # 8 the sockets' bottom edge, the cheekbones
	[6.36, 0.87, 0.92],   # 9 the top of the nose
	[6.16, 0.70, 0.93],   # 10 hollow cheeks
	[5.98, 0.58, 0.97],   # 11 the bottom of the nose
	[5.84, 0.55, 1.03],
	[5.74, 0.56, 1.07],   # 13 the jaw ridge the teeth grow from
	[5.66, 0.55, 1.05],   # 14 the gum line
]
# Columns, wall to wall round the face, as a share of each row's half width. The middle is column 7.
const COLS := [-1.0, -0.97, -0.88, -0.74, -0.6, -0.46, -0.33, -0.19, -0.095, 0.0, 0.095, 0.19, 0.33, 0.46, 0.6, 0.74, 0.88, 0.97, 1.0]
const MID := 9


# The face's outline seen from above, wall to front: 0 at the sides (s = +-1), 1 in the middle.
static func _prof(s: float) -> float:
	return pow(maxf(1.0 - pow(minf(absf(s), 1.0), 2.4), 0.0), 0.5)


# A row's half width and depth at any height.
static func _wd(y: float) -> Vector2:
	var n := ROWS.size()
	if y >= float(ROWS[0][0]):
		return Vector2(ROWS[0][1], ROWS[0][2])
	for i in n - 1:
		var y0: float = ROWS[i][0]
		var y1: float = ROWS[i + 1][0]
		if y <= y0 and y >= y1:
			var t := (y0 - y) / (y0 - y1)
			return Vector2(lerpf(ROWS[i][1], ROWS[i + 1][1], t), lerpf(ROWS[i][2], ROWS[i + 1][2], t))
	return Vector2(ROWS[n - 1][1], ROWS[n - 1][2])


# How far forward the skull's face is at (x, y), roughly (the sheet before its features are pushed about).
static func _front(x: float, y: float) -> float:
	var wd := _wd(y)
	return WALL + wd.y * _prof(x / wd.x)


static func _inside(p: Vector3) -> bool:
	if p.y > float(ROWS[0][0]) or p.y < float(ROWS[ROWS.size() - 1][0]):
		return false
	return absf(p.x) < _wd(p.y).x and p.z < _front(p.x, p.y)


# One corner of the sheet: [place, how high a surface it is (0 hollow .. 1 proud)].
static func _corner(r: int, c: int) -> Array:
	var row: Array = ROWS[r]
	var s: float = COLS[c]
	var a := absf(s)
	# 0 the middle, 1, 2 the nose's sides (2 is also the sockets' inner edge), 3, 4, 5 across the socket, 6 its
	# outer edge, 7, 8, 9 round the side to the wall
	var ca := absi(c - MID)
	var y: float = row[0]
	var w: float = row[1]
	var d: float = row[2]
	var x := a * w
	var push := 0.0
	match r:
		4:
			y += 0.045 * (minf(a, 0.9) - 0.4)
		5:   # an angry brow: low in the middle, high at the temples, heaviest over the eyes
			y += 0.1 * (minf(a, 0.9) - 0.4)
			push += 0.07 * exp(-pow((a - 0.45) / 0.3, 2.0))
		6:   # the sockets' top edge, slanting up and out
			y += [-0.05, -0.05, -0.12, -0.07, -0.02, 0.02, -0.03, 0.03, 0.02, 0.0][ca]
			if ca == 6:
				x -= 0.045
		7:
			if ca <= 1:
				push += 0.04
			elif ca == 2:
				y -= 0.03
			elif ca == 7:
				push -= 0.04
		8:   # their bottom edge, and the cheekbones
			y += [0.0, 0.0, 0.03, -0.03, -0.04, 0.0, 0.08, 0.0, 0.0, 0.0][ca]
			if ca <= 1:
				push += 0.04
			elif ca == 2:
				x += 0.04
			elif ca == 6:
				x -= 0.075
				push += 0.04
			elif ca == 7:
				push += 0.05
		9:
			if ca == 1:
				x = 0.035
			elif ca == 2:
				x = 0.08
				y -= 0.03
		10:
			if ca == 1:
				x = 0.09
			elif ca == 2:
				x = 0.17
		11:
			if ca == 0:
				y += 0.035
			elif ca == 1:
				x = 0.1
				y -= 0.01
			elif ca == 2:
				x = 0.19
				y += 0.04
	var pr := _prof(x / w)
	var z := WALL + d * pr + push
	if ca == 9:
		z = WALL - 0.03
	var hi := smoothstep(0.3, 0.95, pr)
	if r == 5:
		hi = maxf(hi, 0.75 * smoothstep(1.0, 0.8, a))
	elif r == 7:
		hi *= 0.55
	elif r == 10:
		hi *= 0.65
	elif r <= 1:
		hi *= 0.6
	elif r == 14:
		hi *= 0.7
	return [Vector3(x * signf(s), y, z), hi]


static func _is_hole(r: int, c: int) -> bool:
	# (cell r, c lies between rows r, r + 1 and columns c, c + 1)
	if (r == 6 or r == 7) and ((c >= MID + 2 and c < MID + 6) or (c >= MID - 6 and c < MID - 2)):
		return true
	return (r == 9 or r == 10) and c >= MID - 2 and c < MID + 2


# A point on the sheet's own triangles, by row and column (fractions allowed).
static func _on_sheet(pts: Array, rf: float, cf: float) -> Vector3:
	var r := clampi(int(floorf(rf)), 0, ROWS.size() - 2)
	var c := clampi(int(floorf(cf)), 0, COLS.size() - 2)
	var fr := rf - r
	var fc := cf - c
	var a: Vector3 = pts[r][c]
	var b: Vector3 = pts[r][c + 1]
	var cc: Vector3 = pts[r + 1][c + 1]
	var d: Vector3 = pts[r + 1][c]
	if c >= MID:   # (split a-cc)
		if fc >= fr:
			return a + (b - a) * fc + (cc - b) * fr
		return a + (d - a) * fr + (cc - d) * fc
	if fc + fr <= 1.0:   # (split b-d)
		return a + (b - a) * fc + (d - a) * fr
	return cc + (d - cc) * (1.0 - fc) + (b - cc) * (1.0 - fr)


static func _skull(K, k: Dictionary) -> Array:
	var st: SurfaceTool = K._st(k, "bone")
	var old: Color = K.OLD_BONE
	var pts := []
	var cols := []
	var uvs := []
	for r in ROWS.size():
		var pr := []
		var cr := []
		var ur := []
		for c in COLS.size():
			var v := _corner(r, c)
			pr.append(v[0])
			cr.append(old.lerp(PALE, v[1]))
			ur.append(Vector2(0.0, lerpf(0.16, 0.78, v[1])))
		pts.append(pr)
		cols.append(cr)
		uvs.append(ur)
	K._grp(st)
	for r in ROWS.size() - 1:
		for c in COLS.size() - 1:
			if _is_hole(r, c):
				continue
			var q := [[r, c], [r, c + 1], [r + 1, c + 1], [r + 1, c]]
			var mid: Vector3 = (pts[r][c] + pts[r][c + 1] + pts[r + 1][c + 1] + pts[r + 1][c]) * 0.25
			var out := mid - Vector3(0.0, clampf(mid.y, 6.0, 7.0), 4.5)
			var tris := [[0, 1, 2], [0, 2, 3]] if c >= MID else [[0, 1, 3], [1, 2, 3]]
			# (both halves wound in the grid's own order, the way the whole quad faces: each turned on its own, a sliver
			# half by the nose came out wound against its neighbours, Dec 9 sweep)
			var qn: Vector3 = (pts[r + 1][c + 1] - pts[r][c]).cross(pts[r + 1][c] - pts[r][c + 1])
			var qs := 1.0 if qn.dot(out) > 0.0 else -1.0
			for t: Array in tris:
				var i0: Array = q[t[0]]
				var i1: Array = q[t[1]]
				var i2: Array = q[t[2]]
				var p0: Vector3 = pts[i0[0]][i0[1]]
				var p1: Vector3 = pts[i1[0]][i1[1]]
				var p2: Vector3 = pts[i2[0]][i2[1]]
				if (p1 - p0).cross(p2 - p0).length() < 0.00001:
					continue
				K._t(st, p0, p1, p2, cols[i0[0]][i0[1]], (p1 - p0).cross(p2 - p0) * qs, uvs[i0[0]][i0[1]], uvs[i1[0]][i1[1]], uvs[i2[0]][i2[1]], cols[i1[0]][i1[1]], cols[i2[0]][i2[1]])
	# under the gum line: the ridge's thickness, then the roof of the mouth back to the wall
	var last: int = ROWS.size() - 1
	var dark := old.darkened(0.45)
	var lip := []
	var roof := []
	for c in COLS.size():
		var p: Vector3 = pts[last][c]
		lip.append(Vector3(p.x * 0.76, 5.7, WALL + (p.z - WALL) * 0.78))
		roof.append(Vector3(p.x * 0.66, 5.86, WALL + (p.z - WALL) * 0.25))
	K._grp(st)
	for c in COLS.size() - 1:
		var uv := Vector2(0.0, 0.12)
		K._t(st, pts[last][c], pts[last][c + 1], lip[c + 1], cols[last][c], Vector3.DOWN, uvs[last][c], uvs[last][c + 1], uv, cols[last][c + 1], old.darkened(0.2))
		K._t(st, pts[last][c], lip[c + 1], lip[c], cols[last][c], Vector3.DOWN, uvs[last][c], uv, uv, old.darkened(0.2), old.darkened(0.2))
		K._t(st, lip[c], lip[c + 1], roof[c + 1], old.darkened(0.2), Vector3.DOWN, uv, uv, uv, old.darkened(0.2), dark)
		K._t(st, lip[c], roof[c + 1], roof[c], old.darkened(0.2), Vector3.DOWN, uv, uv, uv, dark, dark)
	# its back, closed flat against the wall's plane (where the skull stands above the gable there is no wall
	# behind it, and from the roof the sheet was open: Dec 9 sweep). The rim all round, a skirt back to that
	# plane where it stands forward of it, then a fan.
	var ring := []
	var nc := COLS.size()
	for c in nc:
		ring.append(pts[0][c])
	for r in range(1, ROWS.size()):
		ring.append(pts[r][nc - 1])
	for c in range(nc - 1, -1, -1):
		ring.append(roof[c])
	for r in range(ROWS.size() - 1, 0, -1):
		ring.append(pts[r][0])
	var bz := WALL - 0.03
	var flat := []
	var mid := Vector3.ZERO
	for p: Vector3 in ring:
		flat.append(Vector3(p.x, p.y, minf(p.z, bz)))
		mid += Vector3(p.x, p.y, minf(p.z, bz))
	mid /= ring.size()
	var uvb := Vector2(0.0, 0.1)
	K._grp(st)
	for i in ring.size():
		var j := (i + 1) % ring.size()
		var a: Vector3 = ring[i]
		var b: Vector3 = ring[j]
		var fa: Vector3 = flat[i]
		var fb: Vector3 = flat[j]
		var away := (a + b) * 0.5 - mid
		away.z = 0.0
		if a.distance_to(fa) > 0.005 or b.distance_to(fb) > 0.005:
			K._t(st, a, b, fb, dark, away, uvb, uvb, uvb, dark, dark)
			K._t(st, a, fb, fa, dark, away, uvb, uvb, uvb, dark, dark)
		if (fb - fa).cross(mid - fa).length() > 0.000001:
			K._t(st, fa, fb, mid, dark, Vector3.FORWARD, uvb, uvb, uvb, dark, dark)
	return pts


# A socket: from the hole's edge (a loop of the sheet's own corners) a funnel of bone going back and darkening,
# and a bed of coals at the bottom of it.
static func _socket(K, k: Dictionary, loop: Array, depth: float, shrink: float) -> void:
	var bone: SurfaceTool = K._st(k, "bone")
	var coal: SurfaceTool = K._st(k, "coal")
	var old: Color = K.OLD_BONE
	var n := loop.size()
	var c := Vector3.ZERO
	for p: Vector3 in loop:
		c += p / n
	var lo := c.y
	var hi := c.y
	var near := c.z
	for p: Vector3 in loop:
		lo = minf(lo, p.y)
		hi = maxf(hi, p.y)
		near = minf(near, p.z)
	# (the bed of coals leans forward at the top, to face the people looking up at it from the ground)
	var bed := func(y: float) -> float: return maxf(near - depth * (1.0 - 0.55 * clampf((y - lo) / (hi - lo), 0.0, 1.0)), WALL + 0.04)
	var inner := []
	var ring := []
	for i in n:
		var p: Vector3 = loop[i]
		var q := c + (p - c) * shrink
		q.z = bed.call(q.y)
		inner.append(q)
		var m := c + (p - c) * shrink * 0.5
		m.z = float(bed.call(m.y)) + 0.04 + 0.04 * (i % 2)
		ring.append(m)
	var deep := Vector3(c.x, c.y, float(bed.call(c.y)) + 0.1)
	var rim := Color(0.3, 0.22, 0.15)
	var pit := Color(0.05, 0.035, 0.03)
	var uv0 := Vector2(0.0, 0.2)
	var uv1 := Vector2(0.0, 0.02)
	K._grp(bone)
	K._grp(coal)
	for i in n:
		var j := (i + 1) % n
		var a: Vector3 = loop[i]
		var b: Vector3 = loop[j]
		var out: Vector3 = (c + Vector3(0, 0, 0.25)) - (a + b + inner[i] + inner[j]) * 0.25   # (toward a point in FRONT of the hole: aimed behind it, the shallow ones turned over, Dec 9 sweep)
		K._t(bone, a, b, inner[j], rim, out, uv0, uv0, uv1, rim, pit)
		K._t(bone, a, inner[j], inner[i], rim, out, uv0, uv1, uv1, pit, pit)
		var warm := Color(0.6, 0, 0)
		var hot := Color(0.95, 0, 0)
		K._t(coal, inner[i], inner[j], ring[j], warm, Vector3.BACK, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, warm, hot)
		K._t(coal, inner[i], ring[j], ring[i], warm, Vector3.BACK, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, hot, hot)
		K._t(coal, ring[i], ring[j], deep, hot, Vector3.BACK, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, hot, Color(1, 0, 0))


# A boss of bone round a horn where it leaves the skull, the horn's root inside it.
static func _boss(K, k: Dictionary, path: Callable, rad: Callable, mirror: bool) -> void:
	var st: SurfaceTool = K._st(k, "bone")
	var old: Color = K.OLD_BONE
	var u := 0.0
	while u < 0.3 and _inside(path.call(u)):
		u += 0.005
	var p: Vector3 = path.call(u)
	var tg: Vector3 = (path.call(u + 0.01) - path.call(maxf(u - 0.01, 0.0))).normalized()
	var r: float = rad.call(u)
	if mirror:
		p.x = -p.x
		tg.x = -tg.x
	# (a closed drum, like the burr at the foot of an antler: the horn's ridges stand 1.5 r out, so it is that
	# wide. Built ring by ring so every point can be kept out of the eye hollows: _clear.)
	var nrm := (Vector3.BACK - tg * Vector3.BACK.dot(tg)).normalized()
	var bin := tg.cross(nrm)
	if mirror:
		bin = -bin
	var along := [-0.45, -0.38, 0.2, 0.7, 0.82]
	var radii := [0.02, r * 1.5, r * 1.62, r * 1.52, r * 1.0]
	var rows := []
	var mids := []
	var tones := []
	for i in along.size():
		var c: Vector3 = p + tg * r * float(along[i])
		var uu := float(i) / (along.size() - 1)
		var row := []
		for j in 8:
			var a := TAU * j / 8.0
			var wob := 1.0 + (0.07 * sin(a * 5.0 + 0.7) + 0.04 * sin(a * 3.0 + 2.0)) * smoothstep(0.0, 0.3, uu)
			row.append(_clear(c + (nrm * cos(a) + bin * sin(a)) * float(radii[i]) * wob, c))
		rows.append(row)
		mids.append(c)
		tones.append(old.darkened(0.15).lerp(PALE, smoothstep(0.2, 0.7, uu)))
	K._grp(st)
	var uv := Vector2(0.0, 0.5)
	for i in along.size() - 1:
		for j in 8:
			var j1 := (j + 1) % 8
			var a: Vector3 = rows[i][j]
			var b: Vector3 = rows[i + 1][j]
			var c: Vector3 = rows[i + 1][j1]
			var d: Vector3 = rows[i][j1]
			var out: Vector3 = (a + b + c + d) * 0.25 - (mids[i] + mids[i + 1]) * 0.5
			if (b - a).cross(c - a).length() > 0.000001:
				K._t(st, a, b, c, tones[i], out, uv, uv, uv, tones[i + 1], tones[i + 1])
			if (c - a).cross(d - a).length() > 0.000001:
				K._t(st, a, c, d, tones[i], out, uv, uv, uv, tones[i + 1], tones[i])


# A crack over the bone: a dark sliver lying on the sheet's own triangles, in short steps so it bends with them (one
# strip from bend to bend hung up to 16 mm off the bone). `line` = [[row, s], ...] (s as in COLS).
static func _crack(K, k: Dictionary, pts: Array, line: Array, width: float) -> void:
	var st: SurfaceTool = K._st(k, "soot")
	var dark := Color(0.03, 0.02, 0.02)
	K._flat(st)
	var n := line.size()
	var at := []   # [row, column with its fraction, half width] of every bend
	for i in n:
		var c := 0
		while c < COLS.size() - 2 and float(COLS[c + 1]) < float(line[i][1]):
			c += 1
		var t := float(i) / (n - 1)
		at.append(Vector3(line[i][0], c + (float(line[i][1]) - float(COLS[c])) / (float(COLS[c + 1]) - float(COLS[c])),
			width * (1.0 - t * t) * (0.6 + 0.4 * sin(i * 2.3 + 1.0))))
	const STEPS := 8
	var pl := Vector3.ZERO
	var pr := Vector3.ZERO
	var pn := Vector3.ZERO
	for i in (n - 1) * STEPS + 1:
		var g := mini(i / STEPS, n - 2)
		var a: Vector3 = at[g]
		var b: Vector3 = at[g + 1]
		var q := a.lerp(b, float(i) / STEPS - g)
		# how far a row and a column go here, and the way out of the bone
		var dr := (_on_sheet(pts, q.x + 0.15, q.y) - _on_sheet(pts, q.x - 0.15, q.y)) / 0.3
		var dc := (_on_sheet(pts, q.x, q.y + 0.15) - _on_sheet(pts, q.x, q.y - 0.15)) / 0.3
		var nrm := dc.cross(dr).normalized()
		if nrm.z < 0.0:
			nrm = -nrm
		# half the width across, turned into rows and columns: both edges lie on the bone
		var across := (dr * (b.x - a.x) + dc * (b.y - a.y)).cross(nrm).normalized() * q.z
		var rc := dr.dot(dc)
		var off := Vector2(across.dot(dr) * dc.dot(dc) - across.dot(dc) * rc, across.dot(dc) * dr.dot(dr) - across.dot(dr) * rc) / (dr.dot(dr) * dc.dot(dc) - rc * rc)
		var l := _on_sheet(pts, q.x + off.x, q.y + off.y) + nrm * 0.004
		var rr := _on_sheet(pts, q.x - off.x, q.y - off.y) + nrm * 0.004
		if i > 0:
			K._q(st, pl, pr, rr, l, dark, pn + nrm)
		pl = l
		pr = rr
		pn = nrm


# ---------------------------------------------------------------- the jaws and their teeth

# A jaw's curve seen from above: s = -1 .. 1 from the wall round the front and back to the wall.
static func _arch(s: float, w: float, d: float, y: float) -> Vector3:
	return Vector3(s * w, y, WALL + d * _prof(s))


# The place `along` metres round a jaw's curve from its front middle (negative: the other side):
# [place, the curve's direction there, the way out of the mouth there].
static func _arch_at(along: float, w: float, d: float, y: float) -> Array:
	var s := 0.0
	var run := 0.0
	var prev := _arch(0.0, w, d, y)
	while run < absf(along) and s < 0.995:
		s += 0.004
		var p := _arch(s, w, d, y)
		run += p.distance_to(prev)
		prev = p
	var sg := signf(along) if along != 0.0 else 1.0
	var p0 := _arch(maxf(s - 0.01, -1.0), w, d, y)
	var p1 := _arch(minf(s + 0.01, 1.0), w, d, y)
	var tg := (p1 - p0).normalized()
	var out := Vector3(-tg.z, 0.0, tg.x)
	if out.dot(prev - Vector3(0, y, WALL)) < 0.0:
		out = -out
	return [Vector3(prev.x * sg, prev.y, prev.z), Vector3(tg.x * sg, tg.y, tg.z), Vector3(out.x * sg, out.y, out.z)]


# One tooth, its root a point buried in the bone behind `base` (the middle of where it leaves the jaw), growing
# along `dir`. (Ted, Dec 1: "change all the flat-tipped teeth to something sharper, more wicked". The front
# ones were chisels and the cheek teeth blocks.) Every one is a fang now: kind 0 a front tooth (a broad blade
# drawn to a needle), 1 a canine (a long tusk curling back into the mouth), 2 a cheek tooth (a stout thorn,
# hooked back toward the throat). Each a little crooked, by `seed`. UV.y runs root 0 to tip 1.
static func _tooth(K, st: SurfaceTool, base: Vector3, dir: Vector3, along: Vector3, outw: Vector3, ln: float, w: float, kind: int, seed: float) -> void:
	var r := w * 0.5
	dir = (dir + along * 0.09 * sin(seed * 12.9898) + outw * 0.05 * sin(seed * 7.233 + 1.0)).normalized()
	match kind:
		0:
			K._sweep(st, [base - dir * ln * 0.3, base - dir * ln * 0.04, base + dir * ln * 0.4 + outw * ln * 0.045,
					base + dir * ln * 0.78 + outw * ln * 0.035, base + dir * ln - outw * ln * 0.05],
					[0.005, r, r * 0.84, r * 0.44, 0.003], 6, ENAMEL, {"side": along, "squash": Vector2(1.0, 0.72)})
		1:
			K._sweep(st, [base - dir * ln * 0.25, base - dir * ln * 0.04, base + dir * ln * 0.42 + outw * ln * 0.035,
					base + dir * ln * 0.78 + outw * ln * 0.02, base + dir * ln - outw * ln * 0.07],
					[0.005, r, r * 0.8, r * 0.43, 0.003], 6, ENAMEL, {"side": along, "squash": Vector2(0.92, 1.0)})
		_:
			K._sweep(st, [base - dir * ln * 0.3, base - dir * ln * 0.05, base + dir * ln * 0.38 + outw * ln * 0.05,
					base + dir * ln * 0.76 + outw * ln * 0.02 - along * ln * 0.03, base + dir * ln - outw * ln * 0.1 - along * ln * 0.12],
					[0.005, r * 1.04, r * 0.9, r * 0.48, 0.003], 6, ENAMEL, {"side": along, "squash": Vector2(1.0, 0.86)})


# [how far round the jaw from the front middle, width, length, kind]: one side; the other is its mirror.
const UPPER_TEETH := [[0.065, 0.12, 0.25, 0], [0.19, 0.11, 0.21, 0], [0.335, 0.15, 0.5, 1],
		[0.5, 0.12, 0.2, 2], [0.635, 0.13, 0.23, 2], [0.78, 0.14, 0.17, 2]]
const LOWER_TEETH := [[0.047, 0.088, 0.17, 0], [0.14, 0.088, 0.19, 0], [0.25, 0.12, 0.31, 1],
		[0.41, 0.12, 0.19, 2], [0.54, 0.13, 0.16, 2]]
const UPPER_ARCH := [0.47, 0.93, 5.685]   # half width, depth, height of the teeth's own line under the ridge
const LOWER_ARCH := [0.49, 0.84, 4.82]    # the lower jaw's centre line


static func _teeth(K, k: Dictionary) -> void:
	var st: SurfaceTool = K._st(k, "tooth")
	var n := 0.0
	for side: float in [1.0, -1.0]:
		for t: Array in UPPER_TEETH:
			var at := _arch_at(float(t[0]) * side, UPPER_ARCH[0], UPPER_ARCH[1], UPPER_ARCH[2])
			var outw: Vector3 = at[2]
			n += 1.0
			_tooth(K, st, at[0], (Vector3.DOWN + outw * 0.1).normalized(), at[1], outw, t[2], t[1], t[3], n)
		for t: Array in LOWER_TEETH:
			var at := _arch_at(float(t[0]) * side, LOWER_ARCH[0] * 0.95, LOWER_ARCH[1] * 0.95, LOWER_ARCH[2] + 0.115)
			var outw: Vector3 = at[2]
			n += 1.0
			_tooth(K, st, at[0], (Vector3.UP + outw * 0.08).normalized(), at[1], outw, t[2], t[1], t[3], n)


# The lower jaw, hanging open: from one hinge under the cheekbone down the back of the jaw, round the chin
# and up to the other hinge. One swept bar of bone, tall and thin.
static func _mandible(K, k: Dictionary) -> void:
	var st: SurfaceTool = K._st(k, "bone")
	var old: Color = K.OLD_BONE
	var half := []
	var radii_half := []
	for s: float in [0.985, 0.9, 0.78, 0.62, 0.44, 0.24]:
		half.append(_arch(s, LOWER_ARCH[0], LOWER_ARCH[1], LOWER_ARCH[2] - 0.03 * (1.0 - s)))
		radii_half.append(0.13 + 0.03 * (1.0 - s))
	var pts := []
	var radii := []
	for i in half.size():
		var p: Vector3 = half[i]
		pts.append(Vector3(-p.x, p.y, p.z))
		radii.append(radii_half[i])
	pts.append(_arch(0.0, LOWER_ARCH[0], LOWER_ARCH[1], LOWER_ARCH[2] - 0.05))
	radii.append(0.17)
	for i in range(half.size() - 1, -1, -1):
		pts.append(half[i])
		radii.append(radii_half[i])
	K._sweep(st, pts, radii, 6, old, {"side": Vector3.LEFT, "squash": Vector2(0.55, 1.0),
			"col": func(u: float) -> Color: return old.darkened(0.2).lerp(PALE, smoothstep(0.2, 0.5, 1.0 - absf(u * 2.0 - 1.0)))})
	# the back of the jaw: a broad plate up each side to the hinge under the cheekbone
	for side: float in [1.0, -1.0]:
		K._sweep(st, [Vector3(0.72 * side, 6.34, 5.05), Vector3(0.69 * side, 5.7, 5.07), Vector3(0.6 * side, 5.1, 5.1), Vector3(0.53 * side, 4.72, 5.1)],
				[0.09, 0.1, 0.14, 0.12], 6, old.darkened(0.12), {"side": Vector3.RIGHT, "squash": Vector2(0.9, 0.6)})


# ---------------------------------------------------------------- all of it

# Into the Den's buckets (k). The front gable wall's outer face is the plane z = 5.0; the gable is a triangle
# from the eaves (y = 3.8, x = +-4) to the ridge (y = 9.2, x = 0). The doorway's arch tops out at y = 3.3.
static func build(k: Dictionary) -> void:
	var K = load("res://scripts/demon_den.gd")
	# the eye and nose hollows first (the horns and their collars keep out of them)
	var at := func(r: int, c: int) -> Vector3: return _corner(r, c)[0]
	_zones = []
	for side: int in [1, -1]:
		var eye := []
		for ca in range(2, 7):
			eye.append(at.call(6, MID + ca * side))
		eye.append(at.call(7, MID + 6 * side))
		for ca in range(6, 1, -1):
			eye.append(at.call(8, MID + ca * side))
		eye.append(at.call(7, MID + 2 * side))
		_zones.append(_zone(eye, 1.22))
	# the horns
	var horn: SurfaceTool = K._st(k, "crest_horn")
	var twist: SurfaceTool = K._st(k, "crest_twist")
	var ringed := _ring_places(13.0, 11)
	for mirror: bool in [false, true]:
		_horn(K, horn, _devil, _devil_r, ringed, 10, {"rings": 13.0, "ridge": 0.26, "twist": 1.2, "keel": 0.22, "flat": 0.1}, mirror)
		_horn(K, twist, _twist, _twist_r, _even(32), 7, {"twist": 3.0, "keel": 0.55, "flat": 0.22}, mirror)
	# the skull they grow from
	var pts := _skull(K, k)
	for mirror: bool in [false, true]:
		_boss(K, k, _devil, _devil_r, mirror)
		_boss(K, k, _twist, _twist_r, mirror)
	for side: int in [1, -1]:
		var loop := []
		for ca in range(2, 7):
			loop.append(pts[6][MID + ca * side])
		loop.append(pts[7][MID + 6 * side])
		for ca in range(6, 1, -1):
			loop.append(pts[8][MID + ca * side])
		loop.append(pts[7][MID + 2 * side])
		_socket(K, k, loop, 0.2, 0.93)
	var nose := []
	for c in range(MID - 2, MID + 3):
		nose.append(pts[9][c])
	nose.append(pts[10][MID + 2])
	for c in range(MID + 2, MID - 3, -1):
		nose.append(pts[11][c])
	nose.append(pts[10][MID - 2])
	_socket(K, k, nose, 0.22, 0.92)
	_crack(K, k, pts, [[1.3, 0.16], [2.0, 0.06], [2.7, 0.2], [3.4, 0.1], [4.1, 0.25], [4.7, 0.2]], 0.022)
	_crack(K, k, pts, [[2.7, 0.2], [3.0, 0.4], [3.6, 0.55], [3.9, 0.7]], 0.016)
	_crack(K, k, pts, [[9.2, -0.63], [9.9, -0.48], [10.6, -0.57], [11.5, -0.4], [12.3, -0.46]], 0.018)
	# the jaws
	_mandible(K, k)
	_teeth(K, k)
	# the back of the mouth: black
	var soot: SurfaceTool = K._st(k, "soot")
	K._flat(soot)
	var z := WALL + 0.02
	K._q(soot, Vector3(-0.42, 4.85, z), Vector3(0.42, 4.85, z), Vector3(0.36, 5.86, z), Vector3(-0.36, 5.86, z), Color(0.03, 0.02, 0.02), Vector3.BACK)
