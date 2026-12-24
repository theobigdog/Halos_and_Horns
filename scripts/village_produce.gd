# Real produce for the village market's bins (Dec 13, Ted: the "food" in the bins "looks like shit. It's all just
# playdough"; Dec 23: its flat sides did not match the rest of the builds). Each bin is a low mound of more of the same in
# the shade, with whole fruit and vegetables heaped on it: display_produce.gd's shapes and skins, in refined_village_a.gd's
# "fruit" bucket. Seeded from the building's own rng, so every copy and every screen is the same.
#   fill(st, floor_mid, basis, inner_size, height, kind, rng)    kind: apple, green_apple, pear, cabbage, carrot,
#                                                                       onion, beet, potato
extends RefCounted

const DP = preload("res://scripts/display_produce.gd")

# [radius, grid across the bin's longer side, extra on top, the shade of the pieces underneath]
const KINDS := {
	"apple": [0.058, 5, 7, Color(0.5, 0.07, 0.06)],
	"green_apple": [0.056, 5, 7, Color(0.42, 0.55, 0.14)],
	"pear": [0.05, 5, 6, Color(0.62, 0.56, 0.18)],
	"cabbage": [0.1, 3, 2, Color(0.3, 0.46, 0.18)],
	"carrot": [0.024, 4, 6, Color(0.7, 0.32, 0.07)],
	"onion": [0.048, 5, 6, Color(0.6, 0.36, 0.15)],
	"beet": [0.052, 4, 5, Color(0.32, 0.06, 0.12)],
	"potato": [0.05, 6, 6, Color(0.52, 0.41, 0.25)],
}


# Heap a bin: floor_mid = the middle of its floor, b its turn, inner = its inside (x, z), hgt its sides' height.
static func fill(st: SurfaceTool, floor_mid: Vector3, b: Basis, inner: Vector2, hgt: float, kind: String, rng: RandomNumberGenerator) -> void:
	var spec: Array = KINDS[kind]
	var r: float = spec[0]
	var mound := func(u: float, v: float) -> float:   # (u, v: -1..1 across the bin)
		return maxf(hgt - r * 1.6, hgt * 0.3) + r * 1.4 * (1.0 - u * u) * (1.0 - v * v)
	DP.bed(st, Transform3D.IDENTITY, floor_mid, b, inner, mound, spec[3], r)
	var h := DP.over_bed(floor_mid, b, inner, mound)
	# a jittered grid over the mound, then a few more piled on the middle
	var n: int = spec[1]
	var nx := n if inner.x >= inner.y else maxi(2, int(round(n * inner.x / inner.y)))
	var nz := n if inner.y >= inner.x else maxi(2, int(round(n * inner.y / inner.x)))
	var spots := []
	for i in nx:
		for j in nz:
			var u := ((i + 0.5) / nx * 2.0 - 1.0) * 0.86 + rng.randf_range(-0.07, 0.07)
			var v := ((j + 0.5) / nz * 2.0 - 1.0) * 0.86 + rng.randf_range(-0.07, 0.07)
			spots.append(Vector3(u, v, 0.0))
	for i in int(spec[2]):
		spots.append(Vector3(rng.randf_range(-0.45, 0.45), rng.randf_range(-0.45, 0.45), 1.0))
	for s: Vector3 in spots:
		var lift := r * (0.45 if s.z < 0.5 else 1.15)
		var at := floor_mid + b * Vector3(s.x * inner.x * 0.5, mound.call(s.x, s.y) + lift, s.y * inner.y * 0.5)
		match kind:
			"apple": DP.apple(h, at, r, rng, "red", DP.pose(rng, 0.7))
			"green_apple": DP.apple(h, at, r, rng, "green", DP.pose(rng, 0.7))
			"pear": DP.pear(h, at, r, rng)
			"cabbage": DP.cabbage(h, at, r, rng)
			"onion": DP.onion(h, at, r, rng)
			"beet": DP.beet(h, at, r, rng)
			"potato": DP.potato(h, at, r, rng)
			"carrot":
				var dir := b * Vector3(cos(rng.randf_range(-0.35, 0.35)), rng.randf_range(-0.15, 0.15), sin(rng.randf_range(-0.35, 0.35)))
				DP.carrot(h, at, dir if rng.randf() < 0.5 else -dir, r, rng)
	h.emit(st)
