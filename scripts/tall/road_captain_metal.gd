# The Road Captain's metal (Dec 30): what his wings (road_captain_wings.gd), his halo (road_captain_halo.gd) and the pipes
# on his back share. The reflections are painted (a plain metallic surface only mirrors a flat sky and reads as grey
# plastic): GLSL's seen(). The motorcycle chain is one flat figure-eight plate a link, the links' two heights and a dark
# core under them real, its bevel and the pins' heads painted by CHAIN_GLSL from the plate's own UV: about 12 triangles a
# link. (The halo's, seen from the side as well, is built with rollers and both plates: road_captain_halo.gd.)
extends RefCounted

const PITCH := 2.067            # from pin to pin, in the plates' round ends' radii

const GLSL := """
float ihash(vec3 p) { p = fract(p * 0.1031); p += dot(p, p.zyx + 31.32); return fract((p.x + p.y) * p.z); }
float mn3(vec3 p) {
	vec3 i = floor(p); vec3 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	vec3 j = floor(i + 1.5);
	return mix(mix(mix(ihash(i), ihash(vec3(j.x, i.y, i.z)), f.x), mix(ihash(vec3(i.x, j.y, i.z)), ihash(vec3(j.x, j.y, i.z)), f.x), f.y),
			mix(mix(ihash(vec3(i.x, i.y, j.z)), ihash(vec3(j.x, i.y, j.z)), f.x), mix(ihash(vec3(i.x, j.y, j.z)), ihash(j), f.x), f.y), f.z);
}
vec3 munit(vec3 v, vec3 fb) { float l2 = dot(v, v); return l2 > 1e-20 ? v * inversesqrt(l2) : fb; }
// how bright what the steel sees that way is, 0..1: a dark road, a hard black horizon, a white haze over it, a dim sky
// with one long bright cloud: contrasty, so it reads as metal under any light
float seen(vec3 d) {
	float y = d.y + 0.06 * sin(atan(d.z, abs(d.x) < 1e-5 ? 1e-5 : d.x) * 3.0);
	float c = mix(0.46, 0.24, smoothstep(-0.95, -0.25, y));
	c = mix(c, 0.05, smoothstep(-0.2, -0.05, y));
	c = mix(c, 0.95, smoothstep(0.0, 0.07, y));
	c = mix(c, 0.40, smoothstep(0.14, 0.40, y));
	c = mix(c, 0.82, smoothstep(0.52, 0.68, y));
	return mix(c, 0.55, smoothstep(0.74, 0.95, y));
}
"""

# q: the plate's UV (pin 0 at 0,0, pin 1 at PITCH,0, in radii). x, y: how far the surface leans along the plate and across
# it; z: 1 on a pin's head; w: how deep in a groove (round a pin's head, at the plate's waist).
const CHAIN_GLSL := """
vec4 chain_relief(vec2 q) {
	const float P = 2.067;
	vec2 c = vec2(q.x < P * 0.5 ? 0.0 : P, 0.0);
	vec2 d = q - c;
	float r = length(d);
	vec2 o = d / max(r, 1e-4);
	float px = max(fwidth(q.x) + fwidth(q.y), 1e-4);
	float fine = 1.0 - smoothstep(0.25, 0.8, px);
	// the rim rolls over: round the ends by the pin's distance, along the waist by the plate's own middle line
	float across = abs(q.y) / mix(1.0, 0.62, 1.0 - smoothstep(0.35, 0.95, abs(d.x)));
	float end = smoothstep(0.70, 0.97, r) * step(0.0, (q.x < P * 0.5 ? -1.0 : 1.0) * d.x + 0.25);
	vec2 lean = o * end * 0.75;
	lean.y += sign(q.y) * smoothstep(0.62, 0.95, across) * 0.6 * (1.0 - end);
	float pin = 1.0 - smoothstep(0.40 - px, 0.40 + px, r);
	lean = mix(lean, o * smoothstep(0.08, 0.40, r) * 0.9, pin);
	float groove = smoothstep(0.13, 0.03, abs(r - 0.49));
	groove = max(groove, 0.55 * smoothstep(0.80, 1.0, across) * (1.0 - end));
	return vec4(lean * fine, pin * mix(0.5, 1.0, fine), groove * mix(0.45, 1.0, fine));
}
"""


# A turned piece: table rows [radius, height along n]. Every row pair its own smoothing group (crisp steps), but for a row
# with a third entry, which is smoothed over. Nothing is drawn where a row has no radius.
static func disc(b, c: Vector3, n: Vector3, table: Array, sides := 10, from := 0.0) -> void:
	var up := Vector3.UP if absf(n.y) < 0.9 else Vector3.RIGHT
	var x := n.cross(up).normalized()
	var y := n.cross(x)
	for i in table.size() - 1:
		if i == 0 or table[i].size() < 3:
			b.group()
		var r0 := float(table[i][0])
		var r1 := float(table[i + 1][0])
		var base: int = b.v.size()
		for k in 2:
			for j in sides:
				var a := TAU * j / sides + from
				b.add(c + (x * cos(a) + y * sin(a)) * float(table[i + k][0]) + n * float(table[i + k][1]), Vector2(float(j) / sides, float(i + k)))
		var dr := r1 - r0
		var dh := float(table[i + 1][1]) - float(table[i][1])
		for j in sides:
			var j2 := (j + 1) % sides
			var a := TAU * (j + 0.5) / sides + from
			var o := (x * cos(a) + y * sin(a)) * dh - n * dr
			if r0 > 0.0:
				b.tri(base + j, base + j2, base + sides + j2 if r1 > 0.0 else base + sides + j, o)
			if r1 > 0.0:
				b.tri(base + j, base + sides + j2, base + sides + j, o)


# A tube between two points: table rows [radius, share of the way].
static func tube(b, a: Vector3, e: Vector3, table: Array, sides := 12) -> void:
	var L := a.distance_to(e)
	var t := []
	for r: Array in table:
		t.append([r[0], float(r[1]) * L])
	disc(b, a, (e - a) / L, t, sides)


static func bolt(b, c: Vector3, n: Vector3, r: float) -> void:
	disc(b, c - n * r * 0.3, n, [[r, 0.0], [r * 0.86, r * 0.75], [0.0, r * 1.1]], 6)


# The figure eight round two pins, as two fans' worth of points: [[lobe points], [lobe points]], in radii.
static func _eight(ends := 5) -> Array:
	var out := []
	for e in 2:
		var pts := [Vector2(PITCH * 0.5, 0.60 if e == 0 else -0.60)]
		for i in ends:
			var a := (PI if e == 0 else 0.0) + lerpf(-PI * 0.70, PI * 0.70, float(i) / (ends - 1))
			pts.append(Vector2((0.0 if e == 0 else PITCH) + cos(a), sin(a)))
		pts.append(Vector2(PITCH * 0.5, -0.60 if e == 0 else 0.60))
		out.append(pts)
	return out


# One flat plate from pin c0 to pin c1, facing n, at height `off` along it. UV: chain_relief's q.
static func plate(b, c0: Vector3, c1: Vector3, n: Vector3, off: float, r: float, seed := 0.0, ends := 5) -> void:
	var x := (c1 - c0).normalized()
	var k := c0.distance_to(c1) / (PITCH * r)      # (a last link a hair short or long)
	var y := n.cross(x).normalized()
	b.group()
	for pts: Array in _eight(ends):
		var base: int = b.v.size()
		for q: Vector2 in pts:
			b.add(c0 + x * q.x * r * k + y * q.y * r + n * off, q, Vector2(seed, 0.0))
		for i in range(1, pts.size() - 1):
			b.tri(base, base + i, base + i + 1, n)


# A roller chain lying flat through the pins `pins`, seen from n's side only. COLOR.b: 1 an outer plate, 0.75 an inner one,
# 0.5 the dark core under them.
static func chain(b, pins: Array, n: Vector3, r: float, h: float, seed: float) -> void:
	var col: Color = b.cur_col
	for i in pins.size() - 1:
		var outer := i % 2 == 0
		b.paint(Color(col.r, col.g, 1.0 if outer else 0.75, col.a), b.cur_part)
		plate(b, pins[i], pins[i + 1], n, h if outer else h - r * 0.38, r, seed + i * 0.013)
	b.paint(Color(col.r, col.g, 0.5, col.a), b.cur_part)
	var i := 0
	while i < pins.size() - 1:
		var j := mini(i + 2, pins.size() - 1)
		var p0: Vector3 = pins[i]
		var p1: Vector3 = pins[j]
		var y := n.cross((p1 - p0).normalized()).normalized() * r * 0.56
		for s: float in [-1.0, 1.0]:
			b.group()
			var base: int = b.v.size()
			for p: Vector3 in [p0, p1]:
				b.add(p + y * s + n * (h - r * 0.42))
				b.add(p + y * s + n * (h - r * 2.0))
			b.tri(base, base + 1, base + 3, y * s)
			b.tri(base, base + 3, base + 2, y * s)
		i = j
	b.paint(col, b.cur_part)


# The same chain from far away: one flat ribbon along it (UV.x along it in pitches, COLOR.b 0.25).
static func ribbon(b, pins: Array, n: Vector3, r: float, h: float, every := 3) -> void:
	var col: Color = b.cur_col
	b.paint(Color(col.r, col.g, 0.25, col.a), b.cur_part)
	b.group()
	var base: int = b.v.size()
	var rows := 0
	var i := 0
	while true:
		var p: Vector3 = pins[i]
		var t := ((pins[mini(i + 1, pins.size() - 1)] as Vector3) - (pins[maxi(i - 1, 0)] as Vector3)).normalized()
		var y := n.cross(t).normalized() * r * 0.80
		b.add(p + y + n * h, Vector2(i, 1.0))
		b.add(p - y + n * h, Vector2(i, -1.0))
		rows += 1
		if i == pins.size() - 1:
			break
		i = mini(i + every, pins.size() - 1)
	for k in rows - 1:
		b.tri(base + k * 2, base + k * 2 + 1, base + k * 2 + 3, n)
		b.tri(base + k * 2, base + k * 2 + 3, base + k * 2 + 2, n)
	b.paint(col, b.cur_part)


# Pins `pitch` apart along a path of points.
static func pins(path: Array, pitch: float) -> Array:
	var out := [path[0]]
	var i := 0
	var at: Vector3 = path[0]
	while i < path.size() - 1:
		var q: Vector3 = path[i + 1]
		if at.distance_to(q) < pitch:
			i += 1
			continue
		# (where the ball round the last pin meets this piece)
		var lo := 0.0
		var hi := 1.0
		var p0: Vector3 = path[i] if (path[i] as Vector3).distance_to(at) < pitch else at
		for k in 18:
			var m := (lo + hi) * 0.5
			if p0.lerp(q, m).distance_to(at) < pitch:
				lo = m
			else:
				hi = m
		at = p0.lerp(q, hi)
		out.append(at)
	return out


# The Bag's mesh with a plainer one for far away: triangles from index `cut` on are the far one's own, `far` the near ones
# it keeps. The engine changes over where a pixel is as wide as `coarse` (in the mesh's own units, as it is drawn).
static func with_far(b, cut: int, far: PackedInt32Array, coarse: float) -> ArrayMesh:
	var m: ArrayMesh = b.commit_rigid()
	var arr := m.surface_get_arrays(0)
	var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	arr[Mesh.ARRAY_INDEX] = idx.slice(0, cut)
	var small := far.duplicate()
	small.append_array(idx.slice(cut))
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {coarse: small}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	return out
