# The acorn halo (crown id "acorn_halo", "Acorn Circlet"): a gold halo wreathed in oak leaves with three gold-capped acorns,
# DJ Sqrltail_'s crown from Dec 10 until the Equalizer halo (eq_halo.gd) took its place on Dec 13. It stays in the game
# as a crown of its own (Characters lists it through this script). Any angel can wear it: set over whatever head the
# hull describes (scaled to its width, the ring wide enough to let a squirrel's ears through), as the Pearly-gates
# Bouncer's is. The mesh and its shader are squirrel_angel_head.gd's (halo_mesh, halo_material).
extends RefCounted

const SH = preload("res://scripts/tall/squirrel_angel_head.gd")

const CROWN := "acorn_halo"
const CROWN_LABEL := "Acorn Circlet"

const HALO_CLEAR := 0.075
const HALO_TILT := 0.1


static func crown(hull_pts: PackedVector3Array) -> Node3D:
	var n := Node3D.new()
	n.name = "AcornHalo"
	var hs := _hull_size(hull_pts)
	if hull_pts.is_empty() or hs[1] <= 0.0:
		hs = _hull_size(SH.hull())   # (his own head: only then, for it builds the whole of it, about a second)
	# (the ring was made for his head before it grew: SH.GROW; sized against that head, SH.OWN_HULL_W, not his
	# reshaped one of Dec 15, so it keeps its size on every head)
	var k := clampf(hs[1] / SH.OWN_HULL_W, 0.6, 2.5) * SH.GROW
	var holder := Node3D.new()
	holder.name = "Halo"
	holder.position = Vector3(0, hs[0] + HALO_CLEAR * k, hs[2])
	holder.rotation.x = HALO_TILT
	holder.scale = Vector3.ONE * k
	n.add_child(holder)
	var mi := MeshInstance3D.new()
	mi.name = "Ring"
	mi.mesh = SH.halo_mesh()
	mi.material_override = SH.halo_material()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	holder.add_child(mi)
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.84, 0.5)
	l.light_energy = 0.25
	l.omni_range = 0.9 * k
	l.light_specular = 0.0
	l.light_volumetric_fog_energy = 0.0
	l.position = holder.position
	n.add_child(l)
	return n


# [top, half-width a little under the top, middle front to back] of a head's hull.
static func _hull_size(pts: PackedVector3Array) -> Array:
	var top := -INF
	for p in pts:
		top = maxf(top, p.y)
	var rx := 0.0
	var z0 := INF
	var z1 := -INF
	for p in pts:
		if absf(p.y - (top - 0.06)) < 0.012:
			rx = maxf(rx, absf(p.x))
		if p.y > top - 0.1:
			z0 = minf(z0, p.z)
			z1 = maxf(z1, p.z)
	return [top if top > -INF else 0.38, rx, (z0 + z1) * 0.5 if z1 > z0 else 0.0]
