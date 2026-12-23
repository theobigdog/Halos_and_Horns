# Creative: pulling an edging or a world border longer, round corners of three kinds, in one go (Ted, Dec 21: "drag a
# straight line first, then change to circle-mode, set the radius, and drag... mitered corners... in addition to keeping
# the current option... turn the options on and off AS I extend the same piece").
#
# While one is pulled (V, or its end tab) the run is a list of LEGS. Each leg sets off from the end of the one before:
#   a line: its length follows the mouse; swung out to the side it turns a corner, STRAIGHT (a second piece square across
#           the end, as it always was; of a curb, which has a road side, a square corner cut to a clean seam) or MITER (any 15 degrees up to 120: both pieces cut to one clean seam)
#   an arc: CURVE, the set radius, as far round as the mouse has gone (15-degree steps; Shift or Alt: freely)
# (Backspace takes the last leg back.) C changes the style; going between a line and an arc keeps what is drawn so far. Space keeps it and starts another leg
# in the same style. The wheel sets the radius. Nothing is measured from the last frame: the mouse and the legs give the
# same pieces every time, so changing your mind leaves nothing behind.
# The pieces are ordinary ones (run_bend.gd's "bend" and "cut"), so everything else in Creative works on them. Let go,
# all the pieces of one pull are a group (editor.gd _end_drag; Ted, Dec 21); Ungroup splits them.
extends RefCounted

const RunBend = preload("res://scripts/run_bend.gd")
const MapData = preload("res://scripts/map_data.gd")
const GroundBlock = preload("res://scripts/ground_block.gd")

const STRAIGHT := 0
const MITER := 1
const CURVE := 2
const NAMES := ["Straight", "Mitered", "Curved"]
const ANGLE := 15.0
const MOST_TURN := 120.0

var ed                      # the editor (editor.gd)
var on := false             # an edging or border is being pulled
var style := STRAIGHT       # kept from one pull to the next
var radii := {}             # kind -> the radius set for it (metres, to the middle of the run)
var legs := []              # [{"arc": bool, "from": piece, "side": which end of it, "auto": bool, "own": it stretches `from` itself}]
var _kept := []             # the pieces of the legs done with, `from` of the first one first
var _ids := []              # the ids of the pieces added in this pull, in order
var _mouse := Vector3.INF   # where the mouse last pointed, at the top of the piece
var _snap := true
var _side := 0.0            # the arc being pulled: which way it goes (+ toward its own +z)...
var _sweep := 0.0           # ...and how far round, unrounded (so it can go past half way)
var _lock := -1.0           # a mitre's first length, held while the mouse is out to the side


static func fits(p: Dictionary) -> bool:
	return p.get("type", "") == "ground" and GroundBlock.takes_bend(GroundBlock.kind_of(p))


# A straight curb piece (curbs.gd): it has the corner buttons too, and becomes the stretchable curb when one is picked.
static func is_curb(p: Dictionary) -> bool:
	return p.get("type", "") == "building" and p.get("kind", "") == "curb"


static func from_curb(p: Dictionary) -> Dictionary:
	return GroundBlock.CurbRun.from_curb(p, GroundBlock.KINDS.keys().find(GroundBlock.CurbRun.KIND))


# ---- the radius ----

func radius_for(p: Dictionary) -> float:
	var kind := GroundBlock.kind_of(p)
	var thick := _thick(p)
	var r: float = radii.get(kind, snappedf(maxf(1.5, thick * 1.5 + 0.5), 0.25))
	return clampf(r, snappedf(RunBend.least_radius(thick) + 0.049, 0.05), 100.0)


func set_radius(p: Dictionary, r: float) -> void:
	radii[GroundBlock.kind_of(p)] = snappedf(clampf(r, RunBend.least_radius(_thick(p)), 100.0), 0.01)
	if on:
		update()


func wheel(dir: int, fine: bool) -> void:
	var r := radius_for(_now())
	var step := 0.05 if fine else (0.25 if r < 4.0 else (0.5 if r < 10.0 else 1.0))
	set_radius(_now(), snappedf(r + dir * step, step))


func _now() -> Dictionary:
	return legs[-1]["from"] if on else ed.piece(ed.selected)


static func _thick(p: Dictionary) -> float:
	return float(p["size"][2]) if RunBend.bends(p) else minf(float(p["size"][0]), float(p["size"][2]))


# ---- a pull ----

# `p` was grabbed by one of its ends (axis 2: its own x, 3: its own z).
func begin(p: Dictionary, axis: int, side: int) -> void:
	on = true
	_ids.clear()
	_kept.clear()
	_mouse = Vector3.INF
	_new_leg()
	var first := {"arc": false, "from": p.duplicate(true), "side": side, "axis": axis, "auto": false, "own": true}
	if absf(float(p.get("bend", 0.0))) > 0.0:
		first["arc"] = style == CURVE      # (a curve is bent further round, or carried on from in a straight line)
		first["own"] = style == CURVE
		if style == CURVE:
			radii[GroundBlock.kind_of(p)] = snappedf(float(p["size"][0]) / deg_to_rad(absf(p["bend"])), 0.01)
			_side = signf(p["bend"])
			_sweep = absf(p["bend"])
	legs = [first]
	if not first["own"]:
		_kept = [p.duplicate(true)]
	elif style == CURVE and not first["arc"]:
		_push_leg(true, true, [p.duplicate(true)])
		legs[0]["style"] = STRAIGHT


func stop() -> void:
	on = false
	legs.clear()
	_kept.clear()


func added() -> Array:
	return _ids


func _new_leg() -> void:
	_side = 0.0
	_sweep = 0.0
	_lock = -1.0


func _push_leg(arc: bool, auto: bool, keep: Array) -> void:
	legs[-1]["state"] = [_side, _sweep, _lock]
	legs[-1]["before"] = _kept.duplicate()
	legs[-1]["style"] = style
	if keep[0].has("_cut_from"):
		_kept.pop_back()         # (the same piece, cut)
	_kept.append_array(keep)
	var last: Dictionary = keep[-1]
	var way: Array = last.get("_out", [legs[-1]["axis"], legs[-1]["side"]])   # (which of its ends the run goes on from)
	var next := {"arc": arc, "from": last.duplicate(true), "axis": way[0], "side": way[1], "auto": auto, "own": false}
	next["from"].erase("_out")
	next["from"].erase("_cut_from")
	legs.append(next)
	_new_leg()


func _pop_leg() -> void:
	legs.pop_back()
	var was: Dictionary = legs[-1]
	_kept = was["before"]
	_side = was["state"][0]
	_sweep = was["state"][1]
	_lock = was["state"][2]


# C, or a button: another style. What is drawn so far stays.
func set_style(s: int) -> void:
	if s == style:
		return
	var was := style
	style = s
	if not on:
		return
	var arc := s == CURVE
	if arc != (was == CURVE):
		style = was
		var drew := _draw()
		if drew.is_empty() or (arc and drew[0].has("_cut_from")):
			if legs[-1]["auto"] and legs[-2]["arc"] == arc:
				_pop_leg()                      # (nothing pulled since the last change: straight back to that leg)
			else:
				legs[-1]["arc"] = arc
				_new_leg()
		else:
			_push_leg(arc, true, [_line_only(drew)] if arc else drew)
	style = s
	update()


# Going from a corner to a curve, the curve takes the corner's place: only the first piece is kept, its end square again.
func _line_only(drew: Array) -> Dictionary:
	var p: Dictionary = drew[0].duplicate(true)
	if drew.size() > 1 and p.has("cut"):
		_set_cut(p, p["_out"][1], 0.0)
	return p


# Space: this much is right; go on from here.
func keep_leg() -> void:
	var drew := _draw()
	if drew.is_empty() or (legs[-1]["own"] and drew.size() == 1 and not legs[-1]["arc"] and drew[0]["size"] == legs[-1]["from"]["size"]):
		return
	_push_leg(legs[-1]["arc"], false, drew)
	update()


# Backspace: the last leg goes; the one before follows the mouse again, in the style it had.
func drop_leg() -> void:
	if legs.size() < 2:
		return
	var back: int = legs[-2]["style"]
	_pop_leg()
	style = back
	update()


func aim(at: Vector3, snap: bool) -> void:
	_mouse = at
	_snap = snap
	update()


# Every piece of the run as it stands, the pulled one first, put into the map.
func update() -> void:
	if not on or _mouse == Vector3.INF:
		return
	var all := _kept.duplicate()
	var drew := _draw()
	if all.is_empty() and drew.is_empty():
		drew = [legs[0]["from"]]
	elif not all.is_empty() and not drew.is_empty() and drew[0].has("_cut_from"):
		# (a mitred corner on the end of a leg already done with: that piece is cut too)
		all[-1] = drew.pop_front()
	all.append_array(drew)
	for i in all.size():
		var q: Dictionary = all[i].duplicate(true)
		q.erase("_out")
		q.erase("_cut_from")
		if i == 0:
			q["id"] = legs[0]["from"].get("id", "")
			if legs[0]["from"].has("group"):
				q["group"] = legs[0]["from"]["group"]
			ed.run_put(q, true)
		else:
			q.erase("group")
			if i > _ids.size():
				_ids.append(ed._new_id())
			q["id"] = _ids[i - 1]
			ed.run_put(q, false)
	while _ids.size() > all.size() - 1:
		ed.run_drop(_ids.pop_back())
	ed.run_say(words(all))


func words(all: Array) -> String:
	var name: String = ed.piece_name(legs[0]["from"])
	var last: Dictionary = all[-1]
	var out := ""
	if legs[-1]["arc"]:
		out = "%s: curving, radius %s m, %d° round" % [name, _short(radius_for(last)), roundi(absf(float(last.get("bend", 0.0))) if RunBend.bends(last) else 0.0)]
	else:
		out = "%s: %s m%s" % [name, _short(maxf(float(last["size"][0]), float(last["size"][2]))), " (%d pieces)" % all.size() if all.size() > 1 else ""]
	return out + ". Let go or click to finish, Esc to cancel."


static func _short(v: float) -> String:
	return str(snappedf(v, 0.01))


# ---- the leg being pulled ----

# Its pieces, by the mouse: [] when nothing has been pulled out yet.
func _draw() -> Array:
	if _mouse == Vector3.INF:
		return []
	return _draw_arc(legs[-1]) if legs[-1]["arc"] else _draw_line(legs[-1])


# A piece as a run along its own x: [piece, side] ( a plain one may run along z; its front stays where it was).
static func along_x(p: Dictionary, axis: int, side: int) -> Array:
	var q := p.duplicate(true)
	if axis == 2:
		return [q, side]
	q["size"] = [p["size"][2], p["size"][1], p["size"][0]]
	_set_basis(q, Basis.from_euler(MapData.rot_rad(p)) * Basis(Vector3.UP, PI * 0.5))
	return [q, -side]


static func _xf(p: Dictionary) -> Transform3D:
	return Transform3D(Basis.from_euler(MapData.rot_rad(p)), MapData.vec(p["pos"]))


static func _set_basis(p: Dictionary, b: Basis) -> void:
	var e := b.get_euler()
	p["rot"] = [snappedf(rad_to_deg(e.x), 0.01), snappedf(rad_to_deg(e.y), 0.01), snappedf(rad_to_deg(e.z), 0.01)]


static func _set_pos(p: Dictionary, at: Vector3) -> void:
	p["pos"] = [snappedf(at.x, 0.001), snappedf(at.y, 0.001), snappedf(at.z, 0.001)]


static func _set_cut(p: Dictionary, side: int, deg: float) -> void:
	var c: Array = p.get("cut", [0.0, 0.0]).duplicate()
	c[0 if side < 0 else 1] = snappedf(deg, 0.01)
	if absf(c[0]) < 0.01 and absf(c[1]) < 0.01:
		p.erase("cut")
	else:
		p["cut"] = c


# The next piece on from an end of p (one that runs along x).
static func _onward(p: Dictionary, side: int, length: float, bend: float, kink: float) -> Dictionary:
	var q := p.duplicate(true)
	q.erase("bend")
	q.erase("cut")
	q.erase("id")
	q["size"] = [snappedf(length, 0.001), p["size"][1], p["size"][2]]
	if absf(bend) > 0.0:
		q["bend"] = snappedf(bend, 0.01)
	var o := RunBend.onward(p, _xf(p), side, float(q["size"][0]), float(q.get("bend", 0.0)), kink)
	_set_pos(q, o[0])
	_set_basis(q, o[1])
	return q


# An end of p in the map: [where, the way out of it, its +z]. p runs along x.
static func _end(p: Dictionary, side: int) -> Array:
	var e := RunBend.end(p, side)
	var xf := _xf(p)
	var turn := deg_to_rad(float(p.get("bend", 0.0))) * 0.5 * side
	return [xf * Vector3(e[0].x, 0.0, e[0].y), xf.basis * Vector3(cos(e[1]), 0.0, sin(e[1])), xf.basis * Vector3(-sin(turn), 0.0, cos(turn))]


func _draw_line(leg: Dictionary) -> Array:
	var step: float = ed.grid if _snap else 0.01
	var a := along_x(leg["from"], leg["axis"], leg["side"])
	var p: Dictionary = a[0]       # the piece that is stretched, or the one a new length sets off from
	var side: int = a[1]
	var thick := float(p["size"][2])
	var own: bool = leg["own"]
	var e := _end(p, -side if own else side)
	var fixed: Vector3 = e[0]
	var dir: Vector3 = -e[1] if own else e[1]
	var out_z: Vector3 = e[2]
	var rel := _mouse - fixed
	rel.y = 0.0
	var fwd := rel.dot(dir)
	var lat := rel.dot(out_z)
	var turning := absf(lat) > thick * 0.5 + maxf(0.6, step)
	var least := maxf(step, 0.1)
	var square := style == STRAIGHT and not GroundBlock.has_front(GroundBlock.kind_of(p))
	var length := clampf(snappedf(fwd, step), least if own else 0.0, 200.0)
	if own and (square or not turning) and not RunBend.bends(leg["from"]):
		# (just as it always was, corner and all)
		if not turning:
			_lock = length
		return _square(leg["from"], leg["axis"], leg["side"], fixed, dir, out_z, maxf(length, thick) if turning else length, lat if turning else 0.0, step)
	if not turning:
		_lock = length
		if length < least:
			return []
		return [_length_of(p, side, length, own)]
	if square:
		length = maxf(length, thick)
		return _square(_length_of(p, side, length, own), 2, side, fixed, dir, out_z, length, lat, step)
	# a mitre: the corner stays where the mouse left the line, and the next length points at the mouse
	if _lock < 0.0:
		_lock = length
	# Straight out of the last leg's end, that piece itself is cut; but a curve isn't, nor one too short: then a little
	# straight goes between.
	var share := 2.0 if p.has("cut") else 1.0     # (cut at its other end as well)
	var on_last := not own and _lock < least and not p.has("bend") and float(p["size"][0]) >= _room(thick, MOST_TURN) * share
	var hold := 0.0 if on_last else maxf(_lock, least)
	var turn := 0.0
	var corner := Vector3.ZERO
	for i in 2:   # (the corner may have to move out to have room for the cut)
		corner = fixed + dir * hold
		turn = rad_to_deg(atan2(absf(lat), (_mouse - corner).dot(dir)))
		turn = 90.0 if style == STRAIGHT else clampf(snappedf(turn, ANGLE) if _snap else snappedf(turn, 0.1), ANGLE if _snap else 1.0, MOST_TURN)
		if not on_last:
			hold = maxf(hold, _room(thick, turn) * (share if own else 1.0))
	corner = fixed + dir * hold
	var kink := turn * signf(lat) * side
	var first: Dictionary
	if on_last:
		first = p.duplicate(true)
		first["_cut_from"] = true
	else:
		first = _length_of(p, side, hold, own)
	var way: Vector3 = dir * cos(deg_to_rad(turn)) + out_z * signf(lat) * sin(deg_to_rad(turn))
	var run := clampf(snappedf((_mouse - corner).dot(way), step), snappedf(_room(thick, turn) + 0.05, 0.05), 200.0)
	var next := _onward(first, side, run, 0.0, kink)
	next.erase("_cut_from")
	_set_cut(first, side, -kink * 0.5)
	_set_cut(next, -side, kink * 0.5)
	first["_out"] = [2, side]
	next["_out"] = [2, side]
	return [first, next]


# The least length with an end cut for a corner this sharp (room for a cut at its other end too).
static func _room(thick: float, turn: float) -> float:
	return thick * tan(deg_to_rad(turn * 0.5)) / 0.9 + 0.02


# p at a new length, its other end staying put (own), or a new length on from its end.
func _length_of(p: Dictionary, side: int, length: float, own: bool) -> Dictionary:
	if not own:
		var n := _onward(p, side, length, 0.0, 0.0)
		n["_out"] = [2, side]
		return n
	var q := p.duplicate(true)
	var fixed: Vector3 = _end(p, -side)[0]
	q["size"] = [snappedf(length, 0.001), p["size"][1], p["size"][2]]
	_set_pos(q, fixed + _xf(p).basis * Vector3(side * length * 0.5, 0.0, 0.0))
	_set_cut(q, side, 0.0)
	q["_out"] = [2, side]
	return q


# The corner Creative always had: the second piece square across the end of the first. `lat` 0: no corner.
func _square(p: Dictionary, axis: int, side: int, fixed: Vector3, dir: Vector3, out_z: Vector3, length: float, lat: float, step: float) -> Array:
	var ai := 0 if axis == 2 else 2
	var oi := 2 - ai
	var width := float(p["size"][oi])
	var q := p.duplicate(true)
	q["size"][ai] = snappedf(length, 0.001)
	_set_pos(q, fixed + dir * length * 0.5)
	q["_out"] = [axis, side]
	if lat == 0.0:
		return [q]
	var run := clampf(snappedf(absf(lat) - width * 0.5, step), maxf(step, 0.1), 200.0)
	var c := p.duplicate(true)
	c.erase("cut")
	c["size"][ai] = snappedf(width, 0.001)
	c["size"][oi] = snappedf(run, 0.001)
	_set_pos(c, fixed + dir * (length - width * 0.5) + out_z * signf(lat) * (width * 0.5 + run * 0.5))
	var own_z := _xf(p).basis * (Vector3.BACK if ai == 0 else Vector3.RIGHT)
	c["_out"] = [5 - axis, int(signf(out_z.dot(own_z) * lat))]
	return [q, c]


func _draw_arc(leg: Dictionary) -> Array:
	var a := along_x(leg["from"], leg["axis"], leg["side"])
	var p: Dictionary = a[0]
	var side: int = a[1]
	var own: bool = leg["own"]
	var e := _end(p, -side if own else side)
	var from: Vector3 = e[0]
	var dir: Vector3 = -e[1] if own else e[1]
	var z: Vector3 = e[2]
	var r := radius_for(p)
	var rel := _mouse - from
	var fwd := rel.dot(dir)
	var lat := rel.dot(z)
	if _side == 0.0 or (_sweep < 90.0 and signf(lat) != _side and lat != 0.0):
		_side = 1.0 if lat >= 0.0 else -1.0
		_sweep = 0.0
	var round_ := rad_to_deg(atan2(fwd, r - lat * _side))    # (0 at the start, 90 a quarter of the way round)
	if round_ < 0.0:
		round_ += 360.0
	if _sweep < 90.0 and round_ > 270.0:
		round_ = 0.0       # (behind the start)
	elif _sweep > 270.0 and round_ < 90.0:
		round_ = 360.0     # (all the way round and past it: a closed ring)
	_sweep = round_
	var bend := snappedf(round_, ANGLE) if _snap else snappedf(round_, 0.1)
	bend = minf(bend, rad_to_deg(200.0 / r))
	if bend < 1.0:
		if own:
			bend = ANGLE
		else:
			return []
	var length := deg_to_rad(bend) * r
	if own:
		# (the curve itself, further round: set off again from its fixed end)
		var stub := p.duplicate(true)
		stub.erase("bend")
		stub.erase("cut")
		stub["size"] = [1.0, p["size"][1], p["size"][2]]
		_set_basis(stub, Basis(dir * side, _xf(p).basis.y, z))
		_set_pos(stub, from - dir * 0.5)
		var q := _onward(stub, side, length, bend * _side, 0.0)
		if p.has("cut"):
			_set_cut(q, -side, float(p["cut"][0 if -side < 0 else 1]))
		q["_out"] = [2, side]
		return [q]
	var n := _onward(p, side, length, bend * _side, 0.0)
	n["_out"] = [2, side]
	return [n]


# ---- what the hint bar shows ----

func hints() -> Array:
	var out := [["C", "corners: %s (then %s)" % [NAMES[style], NAMES[(style + 1) % 3]]]]
	if style == CURVE:
		out.append(["Wheel", "radius: %s m (Alt: 5 cm)" % _short(radius_for(_now()))])
	out.append(["Space", "keep this, go on from its end"])
	if legs.size() > 1:
		out.append(["Backspace", "take the last bit back"])
	return out
