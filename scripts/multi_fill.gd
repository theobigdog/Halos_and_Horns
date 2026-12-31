# The places (and colours) of a MultiMesh written in one go, and read in one go (Dec 25).
#
# Why: without a window Godot remembers only a `buffer` that is set whole. What `set_instance_transform` and its kin are given
# there is lost, and `get_instance_transform` answers that everything stands at zero. The copies of the game that make a
# map's pieces after an update (piece_copies.gd) run without one, and what they make is what the player sees. So whatever
# map_cache.gd may keep writes and reads through here; and each place asked for by itself, from a worker, was a question to the main thread.
#
#   MultiFill.fill(mm, places, colours)            (all of them at once; mm.instance_count is set first)
#   var to := MultiFill.of(mm)                     (or one after another, by the engine's own names)
#   to.set_instance_transform(i, xf); to.set_instance_color(i, c); to.done()
#   MultiFill.places(mm)  .colors(mm)  .numbers(mm)   (read back: where each stands, its colour, all of it as the engine has it)
#
# `lost`: somebody read a MultiMesh that remembers nothing: what is made from it is wrong, and so may be whatever is made after it: this game keeps
# nothing more (map_cache.gd), and a copy ends itself.
# tests/test_piece_copies.gd fails when a script reads them one by one; a piece with one written so is never kept by a copy.
# (No class_name: use it through `const MultiFill = preload("res://scripts/multi_fill.gd")`.)
extends RefCounted

static var lost := false

var _mm: MultiMesh
var _b := PackedFloat32Array()
var _step := 12
var _custom := 12       # where a place's own numbers start, after its colour if it has one


static func of(mm: MultiMesh) -> RefCounted:
	var me = new()
	me._mm = mm
	me._custom = 16 if mm.use_colors else 12
	me._step = me._custom + (4 if mm.use_custom_data else 0)
	me._b.resize(me._step * mm.instance_count)
	return me


func set_instance_transform(i: int, t: Transform3D) -> void:
	var o := i * _step
	var b := t.basis
	_b[o] = b.x.x; _b[o + 1] = b.y.x; _b[o + 2] = b.z.x; _b[o + 3] = t.origin.x
	_b[o + 4] = b.x.y; _b[o + 5] = b.y.y; _b[o + 6] = b.z.y; _b[o + 7] = t.origin.y
	_b[o + 8] = b.x.z; _b[o + 9] = b.y.z; _b[o + 10] = b.z.z; _b[o + 11] = t.origin.z


func set_instance_color(i: int, c: Color) -> void:
	if _custom == 16:
		_four(i * _step + 12, c)


func set_instance_custom_data(i: int, c: Color) -> void:
	if _step > _custom:
		_four(i * _step + _custom, c)


func _four(o: int, c: Color) -> void:
	_b[o] = c.r; _b[o + 1] = c.g; _b[o + 2] = c.b; _b[o + 3] = c.a


func done() -> void:
	if not _b.is_empty():
		_mm.buffer = _b


static func fill(mm: MultiMesh, places: Array, cols := []) -> void:
	var n := mm.instance_count
	if n == 0 or places.size() != n or mm.use_custom_data or (mm.use_colors and cols.size() != n):
		var to = of(mm)
		for i in places.size():
			to.set_instance_transform(i, places[i])
			if not cols.is_empty():
				to.set_instance_color(i, cols[i])
		to.done()
		return
	# (the same rows, four numbers at a time and without a call for each place: a tree line has tens of thousands of leaves)
	var tinted := mm.use_colors
	var rows := PackedVector4Array()
	rows.resize(n * (4 if tinted else 3))
	var o := 0
	for i in n:
		var t: Transform3D = places[i]
		var b := t.basis
		var x := b.x
		var y := b.y
		var z := b.z
		var at := t.origin
		rows[o] = Vector4(x.x, y.x, z.x, at.x)
		rows[o + 1] = Vector4(x.y, y.y, z.y, at.y)
		rows[o + 2] = Vector4(x.z, y.z, z.z, at.z)
		o += 3
		if tinted:
			var c: Color = cols[i]
			rows[o] = Vector4(c.r, c.g, c.b, c.a)
			o += 1
	mm.buffer = rows.to_byte_array().to_float32_array()


# ---- reading ----

# Its numbers (a row of `step` for each place: the transform's 12, its colour's 4, its own 4), or none, and `lost`.
static func numbers(mm: MultiMesh) -> PackedFloat32Array:
	var b := mm.buffer
	if b.is_empty() and mm.instance_count > 0:
		lost = true
	return b


# Where each stands. (All at zero when they are lost, as the engine says itself.)
static func places(mm: MultiMesh) -> Array[Transform3D]:
	var out: Array[Transform3D] = []
	var b := numbers(mm)
	out.resize(mm.instance_count)
	if b.is_empty():
		return out
	var step := b.size() / mm.instance_count
	for i in out.size():
		var o := i * step
		out[i] = Transform3D(Basis(Vector3(b[o], b[o + 4], b[o + 8]), Vector3(b[o + 1], b[o + 5], b[o + 9]), Vector3(b[o + 2], b[o + 6], b[o + 10])),
				Vector3(b[o + 3], b[o + 7], b[o + 11]))
	return out


# The colour of each (black, if they have none, as the engine says itself).
static func colors(mm: MultiMesh) -> Array[Color]:
	var out: Array[Color] = []
	var b := numbers(mm) if mm.use_colors else PackedFloat32Array()
	out.resize(mm.instance_count)
	out.fill(Color())
	if not b.is_empty():
		var step := b.size() / mm.instance_count
		for i in out.size():
			var o := i * step + 12
			out[i] = Color(b[o], b[o + 1], b[o + 2], b[o + 3])
	return out
