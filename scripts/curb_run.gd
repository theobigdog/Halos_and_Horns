# The curb as a run (Dec 22: with straight, mitered or curved corners): the ground kind "edge_curb", pulled out to any
# length and round corners like the edgings (editor_run.gd, run_bend.gd). It is curbs.gd's own section, concrete, color and
# conditions, so it carries on from the four curb pieces and from the curbs built into the roads. Those four stay as they were;
# a straight one becomes this when a mitered or curved corner is picked for it (`from_curb`).
# Its road side, the sloped one, is its +z, and stays on the same side all along a run.
extends RefCounted

const Curbs = preload("res://scripts/curbs.gd")

const KIND := "edge_curb"
const TOP := Color("7d878c")
const FACE := Color("70797e")
const LENGTH := 1.0        # m: its long faces are laid in lengths of this at the most, so it follows hilly land (drape.gd)


# (ground_block.gd _build_edging) As curbs.gd draws it, stretched to its size: the slope is always the same share of it.
static func parts(length: float, tall: float, thick: float, turn: Basis, shadow: int) -> Array:
	var w := thick / Curbs.W
	var h := tall / Curbs.H
	var prof := [Vector2(-Curbs.W * 0.5, 0.0), Vector2(-Curbs.W * 0.5, Curbs.H), Vector2(Curbs.W * 0.5 - Curbs.SLOPE, Curbs.H),
			Vector2(Curbs.W * 0.5, Curbs.ROAD), Vector2(Curbs.W * 0.5, 0.0)].map(func(v: Vector2) -> Vector2: return v * Vector2(w, h))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var half := length * 0.5
	var n := prof.size()
	var many := maxi(1, ceili(length / LENGTH - 0.001))
	for k in n:
		var a: Vector2 = prof[k]
		var b: Vector2 = prof[(k + 1) % n]
		var e := (b - a).normalized()
		for i in many:
			var x0 := -half + length * i / many
			var x1 := -half + length * (i + 1) / many
			_quad(st, [Vector3(x0, a.y, a.x), Vector3(x1, a.y, a.x), Vector3(x1, b.y, b.x), Vector3(x0, b.y, b.x)], Vector3(0, e.x, -e.y), TOP if k == 1 else FACE)
	for side: float in [-1.0, 1.0]:
		for k in range(1, n - 1):
			var t := [prof[0], prof[k], prof[k + 1]] if side < 0.0 else [prof[0], prof[k + 1], prof[k]]
			for v: Vector2 in t:
				st.set_normal(Vector3(side, 0, 0))
				st.set_color(FACE)
				st.add_vertex(Vector3(half * side, v.y, v.x))
	return [[st.commit(), Curbs.mat(), shadow, Transform3D(turn, Vector3.ZERO)]]


static func _quad(st: SurfaceTool, q: Array, out: Vector3, col: Color) -> void:
	if ((q[1] as Vector3) - q[0]).cross((q[2] as Vector3) - q[0]).dot(out) > 0.0:   # (front faces wind clockwise)
		q = [q[3], q[2], q[1], q[0]]
	for i in [0, 1, 2, 0, 2, 3]:
		st.set_normal(out)
		st.set_color(col)
		st.add_vertex(q[i])


# Its condition and its color, as a curb piece's: an overlay, so the concrete stays one material.
static func dress(root: Node3D, color: Color, wear: int) -> void:
	var Models = load("res://scripts/models.gd")
	Models._add_grime(root, wear)
	if color != Color.WHITE:
		Models.tint(root, color, wear)


# A straight curb piece as this kind: the same size, place, color and condition.
static func from_curb(p: Dictionary, look: int) -> Dictionary:
	var k: Array = p.get("size", [1, 1, 1])
	var q := {"type": "ground", "look": look, "pos": p["pos"], "size": [snappedf(float(k[0]) * Curbs.LENGTH, 0.001), snappedf(float(k[1]) * Curbs.H, 0.001), snappedf(float(k[2]) * Curbs.W, 0.001)]}
	if int(p.get("look", 0)) > 0:
		q["wear"] = int(p["look"])
	for key: String in p:
		if not key in ["type", "kind", "look", "pos", "size"]:
			q[key] = p[key]
	return q
