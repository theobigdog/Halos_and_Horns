# Finds a place for every fallen stone of the Ruined House and writes scripts/ruin_rubble.gd (headless):
#   godot --headless --path . -s res://tools/_ruin_rubble.gd
# Run it again whenever the house's walls, floors or mounds change. Each stone is a box dropped straight down until it
# touches something (the house's own solid boxes, the broken course ends, a stone already there): none overlap.
extends SceneTree

const HB = preload("res://scripts/hollow_buildings.gd")
const Ruin = preload("res://scripts/ruin_house.gd")

var fixed: Array = []
var stones: Array = []


func _overlap(a: Array, b: Array) -> bool:
	var d: Vector3 = b[0] - a[0]
	if d.length_squared() > pow(float(a[3]) + float(b[3]), 2.0):
		return false
	var A: Basis = a[2]
	var B: Basis = b[2]
	var ha: Vector3 = a[1]
	var hb: Vector3 = b[1]
	var ax := [A.x, A.y, A.z, B.x, B.y, B.z]
	for i in 3:
		for j in 3:
			var c: Vector3 = ax[i].cross(ax[3 + j])
			if c.length_squared() > 0.0001:
				ax.append(c.normalized())
	for n: Vector3 in ax:
		var ra := absf(n.dot(A.x)) * ha.x + absf(n.dot(A.y)) * ha.y + absf(n.dot(A.z)) * ha.z
		var rb := absf(n.dot(B.x)) * hb.x + absf(n.dot(B.y)) * hb.y + absf(n.dot(B.z)) * hb.z
		if absf(n.dot(d)) >= ra + rb:
			return false
	return true


func _low(a: Array) -> float:
	var A: Basis = a[2]
	var h: Vector3 = a[1]
	return (a[0] as Vector3).y - (absf(A.x.y) * h.x + absf(A.y.y) * h.y + absf(A.z.y) * h.z)


func _hit(a: Array, near: Array) -> bool:
	if _low(a) < 0.0:
		return true
	for b: Array in near:
		if _overlap(a, b):
			return true
	return false


# Drop a box of half-size h from `top`; returns it at rest, or [] if it starts inside something.
func _drop(x: float, z: float, h: Vector3, bas: Basis, top: float) -> Array:
	var r := h.length()
	var it := [Vector3(x, top, z), h, bas, r]
	var near := []
	for list: Array in [fixed, stones]:
		for b: Array in list:
			var reach: float = r + (b[3] as float)
			if Vector2(b[0].x - x, b[0].z - z).length() < reach:
				near.append(b)
	if _hit(it, near):
		return []
	var y := top
	var step := minf(h.x, minf(h.y, h.z)) * 0.6
	while true:
		it[0] = Vector3(x, y - step, z)
		if _hit(it, near):
			break
		y -= step
		if y < -1.0:
			return []
	var lo := y - step
	for k in 9:
		var m := (lo + y) * 0.5
		it[0] = Vector3(x, m, z)
		if _hit(it, near):
			lo = m
		else:
			y = m
	it[0] = Vector3(x, y, z)
	# it has to be lying ON something: its middle, and both its ends, a little lower, must meet what holds it up
	var held := 0
	for o: Vector3 in [Vector3.ZERO, Vector3(0.6, 0, 0.5), Vector3(-0.6, 0, 0.5), Vector3(0.6, 0, -0.5), Vector3(-0.6, 0, -0.5)]:
		var probe := [it[0] + bas * Vector3(o.x * h.x, 0, o.z * h.z) - Vector3(0, minf(0.05, h.y * 0.6), 0), Vector3(h.x * 0.25, h.y * 0.98, h.z * 0.25), bas, r]
		if _hit(probe, near.filter(func(b: Array) -> bool: return b.size() < 5)):
			held += 1
	return it if held >= 3 else []


func _initialize() -> void:
	var b: Dictionary = HB._built("ruin", 0)
	var mounds := Ruin.mounds()
	for s: Array in b["shapes"]:
		var sh: BoxShape3D = s[0]
		var xf: Transform3D = s[1]
		if mounds.any(func(m: Array) -> bool: return (m[0] as Vector3).is_equal_approx(xf.origin) and (m[1] as Vector3).is_equal_approx(sh.size)):
			continue
		fixed.append([xf.origin, sh.size * 0.5, xf.basis.orthonormalized(), sh.size.length() * 0.5])
	for m: Array in b["marks"]["snapped"]:
		fixed.append([m[0], (m[1] as Vector3) * 0.5, Basis(), (m[1] as Vector3).length() * 0.5, true])   # (in the way, but nothing to lie on)
	var rng := RandomNumberGenerator.new()
	rng.seed = 20
	# how high the heap should stand at a spot
	var high := func(x: float, z: float) -> float:
		var best := 0.0
		for m: Array in mounds:
			var q: Vector3 = Basis(Vector3.UP, m[2]).inverse() * (Vector3(x, 0, z) - Vector3((m[0] as Vector3).x, 0, (m[0] as Vector3).z))
			var s: Vector3 = m[1]
			var e := maxf(absf(q.x) / s.x, absf(q.z) / s.z) * 2.0
			best = maxf(best, ((m[0] as Vector3).y + s.y * 0.5) * (1.0 - smoothstep(0.8, 1.35, e)))
		return best
	for pass_n: Array in [[0.2, 0.3, 800], [0.13, 0.22, 2200], [0.08, 0.14, 2600], [0.04, 0.08, 1400]]:
		for i in int(pass_n[2]):
			if stones.size() >= 340:
				break
			var x := rng.randf_range(1.6, 6.3)
			var z := rng.randf_range(-0.6, 5.0)
			var want: float = high.call(x, z)
			if want < 0.06:
				continue
			var r := rng.randf_range(pass_n[0], pass_n[1])
			var h := Vector3(r * rng.randf_range(0.8, 1.3), r * rng.randf_range(0.5, 0.8), r * rng.randf_range(0.7, 1.0))
			var bas := Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, rng.randf_range(-0.3, 0.3)) * Basis(Vector3.BACK, rng.randf_range(-0.3, 0.3))
			var it := _drop(x, z, h, bas, 2.6)
			if it.is_empty() or (it[0] as Vector3).y + h.y * 0.6 > want + 0.1:
				continue
			stones.append(it)
	var heap := stones.size()
	# lying about, in and out; and left on the tops of the broken walls
	for i in 46:
		var p := Vector2(rng.randf_range(-3.9, 4.0), rng.randf_range(-2.9, 2.9)) if i < 26 else Vector2(rng.randf_range(2.0, 6.4), rng.randf_range(-3.0, 5.2))
		var r := rng.randf_range(0.045, 0.12)
		var it := _drop(p.x, p.y, Vector3(r, r * 0.65, r * 0.85), Basis(Vector3.UP, rng.randf() * TAU), 1.4)
		if not it.is_empty() and (it[0] as Vector3).y < 1.0:
			stones.append(it)
	for w: Array in Ruin._walls():
		for i in 26:
			var u := lerpf(float(w[3]) + 0.15, float(w[4]) - 0.15, rng.randf())
			var t := Ruin.top_of(w[0], u)
			if t > Ruin.EAVES - 0.1 or t < 0.5:
				continue
			var r := rng.randf_range(0.07, 0.14)
			var off := rng.randf_range(-0.06, 0.06)
			var it := _drop(u if w[1] == 0 else float(w[2]) + off, float(w[2]) + off if w[1] == 0 else u, Vector3(r * 1.1, r * 0.6, r * 0.85), Basis(Vector3.UP, rng.randf() * TAU), t + 0.8)
			if not it.is_empty() and absf((it[0] as Vector3).y - t) < 0.35:
				stones.append(it)
	var worst := 0
	for i in stones.size():
		for j in range(i + 1, stones.size()):
			var a: Array = stones[i].duplicate()
			a[1] = (a[1] as Vector3) * 0.99
			if _overlap(a, stones[j]):
				worst += 1
	print("heap %d, all %d stones, %d pairs overlapping" % [heap, stones.size(), worst])
	var nums := PackedStringArray()
	for s: Array in stones:
		var q := (s[2] as Basis).get_rotation_quaternion()
		for v: float in [s[0].x, s[0].y, s[0].z, s[1].x, s[1].y, s[1].z, q.x, q.y, q.z, q.w]:
			nums.append("%.3f" % v)
	var f := FileAccess.open("res://scripts/ruin_rubble.gd", FileAccess.WRITE)
	f.store_string("# Written by tools/_ruin_rubble.gd: where every fallen stone of the Ruined House lies. Ten numbers a stone: its middle,\n# half its size, its turn (a quaternion).\nextends RefCounted\n\nconst STONES := [\n")
	for i in range(0, nums.size(), 30):
		f.store_string("\t" + ", ".join(nums.slice(i, i + 30)) + ",\n")
	f.store_string("]\n")
	f.close()
	quit()
