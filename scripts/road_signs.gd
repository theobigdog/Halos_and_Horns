# Road signs (Ted, Nov 27: "stop signs, speed limit signs, yield signs, etc, as structures"). Built in code like
# the trees and gates: map pieces of type "building" with these kinds, placed, turned and resized in Creative.
# Each is a galvanised steel post (a square tube with its row of holes) set in a little concrete footing,
# with an aluminium plate bolted on: the coloured face, a white or black border inset on it, the lettering
# (Label3D, lit like everything else), and a bare metal back. The speed limit sign's look is the speed.
# Solid: the post and the plate, so you can hide behind one (a skinny demon, anyway).
extends RefCounted

const Surfaces = preload("res://scripts/surfaces.gd")

const KINDS := {
	"sign_stop": "Stop sign",
	"sign_yield": "Yield sign",
	"sign_speed": "Speed limit sign",
	"sign_noentry": "Do Not Enter sign",
	"sign_oneway": "One Way sign",
	"sign_noparking": "No Parking sign",
	"sign_crossing": "Pedestrian crossing sign",
	"sign_deadend": "Dead End sign",
	"sign_railroad": "Railroad crossing sign",
	"sign_demons": "Demon crossing sign",
}
const SPEEDS := [10, 15, 20, 25, 35, 45, 55, 65]
# Each layer of paint stands this many times further off the plate than it was drawn: 3 mm between the border and
# the face fought for the same pixels at a distance and the signs flickered as you moved (Ted, Dec 2).
const LAYER := 3.0
const POST_H := 2.1         # the plate's bottom edge sits about this high
const STOP_W := 0.57        # how wide STOP is drawn: the red between the border's flats is 0.632

const RED := Color(0.72, 0.05, 0.06)
const WHITE := Color(0.95, 0.95, 0.93)
const YELLOW := Color(0.98, 0.78, 0.08)
const BLACK := Color(0.05, 0.05, 0.05)

static var _mats := {}
static var _st: SurfaceTool   # every flat piece of the sign being built goes into this one mesh


static func looks(kind: String) -> Array:
	if kind == "sign_speed":
		return SPEEDS.map(func(s): return "%d mph" % s)
	return ["Clean", "Faded", "Rusty", "Stickered"]


static func size(kind: String) -> Vector3:
	var w := 1.0 if kind == "sign_railroad" else 0.8
	return Vector3(w, POST_H + (1.3 if kind == "sign_railroad" else 0.95), 0.3)


static func make(kind: String, look: int) -> Node3D:
	look = clampi(look, 0, 7)
	var root := Node3D.new()
	root.name = "Sign"
	var wear := 0 if kind == "sign_speed" else look % 4
	var plate := Node3D.new()
	plate.name = "Plate"
	plate.position = Vector3(0, POST_H, 0.045)
	root.add_child(plate)
	_post(root, kind, wear)
	_st = SurfaceTool.new()
	_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var top := 0.0   # the plate's top, above POST_H
	match kind:
		"sign_stop":
			# (Sara, Dec 13: "laminate the parts of the stop sign so that the STOP letters and the red and white
			# backgrounds are one (like you did with the no parking sign)". As the No Parking sign: the white plate,
			# the red face a coat of paint 1.5 mm on it, STOP painted 1.5 mm on that, drawn as paint, not a Label3D
			# (the red stood 2.1 cm off the white and the word 6.5 cm off the red). Same sizes as before: the word
			# 0.23 high, 0.57 across (Sara, Nov 28 and Dec 11), the red's border 3.5 cm.)
			var oct: Array = _ngon(8, 0.38, PI / 8.0).map(func(p): return p + Vector2(0, 0.38))
			_flat(plate, oct, WHITE, 0.0, _metal_back(wear), 0.006)
			_flat(plate, _inset(oct, 0.035), RED, 0.0025, Color(0, 0, 0, 0), 0.0, 1)
			_flat(plate, _stop_letters(Vector2(0, 0.38), 0.23, STOP_W), WHITE, 0.003, Color(0, 0, 0, 0), 0.0, 2)
			_bolts(plate, Vector2.ZERO, 0.76, 0.0127)
			top = 0.76
		"sign_yield":
			var tri := [Vector2(-0.45, 0.78), Vector2(0.45, 0.78), Vector2(0, 0.0)]
			top = _shape_plate(plate, tri, WHITE, RED, wear, 0.0, 0.12)
			_text(plate, "YIELD", Vector3(0, 0.55, 0), 0.085, RED)
		"sign_speed":
			top = _rect_plate(plate, 0.6, 0.76, WHITE, BLACK, wear)
			_text(plate, "SPEED", Vector3(0, 0.6, 0), 0.1, BLACK)
			_text(plate, "LIMIT", Vector3(0, 0.48, 0), 0.1, BLACK)
			_text(plate, str(SPEEDS[look]), Vector3(0, 0.24, 0), 0.26, BLACK)
		"sign_noentry":
			top = _shape_plate(plate, _ngon(32, 0.37, 0.0), RED, WHITE, wear, 0.37)
			_flat(plate, _rect(0.5, 0.11, Vector2(0, 0.37)), WHITE, 0.012)
			_text(plate, "DO NOT", Vector3(0, 0.55, 0), 0.08, WHITE)
			_text(plate, "ENTER", Vector3(0, 0.2, 0), 0.08, WHITE)
		"sign_oneway":
			top = _rect_plate(plate, 0.9, 0.3, BLACK, WHITE, wear, Vector2(0, 0.15))
			plate.position.y += 0.35
			_flat(plate, _arrow(0.78, 0.17, Vector2(0, 0.15)), WHITE, 0.012)
			_text(plate, "ONE WAY", Vector3(-0.06, 0.15, 0), 0.075, BLACK)
			top += 0.35
		"sign_noparking":
			# Its paint lies ON the face (a sign's friend, Dec 11: "the paint ... is not attached to the sign"; it stood
			# 3-5 cm off it): the border line and the P 1.5 mm up, the ring 3 mm, the slash 4.5 mm (each coat's z is
			# times LAYER), and the face shader keeps the coats from fighting at a distance. The P is drawn in the
			# paint (a Label3D can't lie that close without flickering).
			top = _rect_plate(plate, 0.46, 0.6, WHITE, RED, wear, Vector2.ZERO, 0.0025)
			_flat(plate, _letter_p(Vector2(0, 0.3), 0.2), BLACK, 0.0025, Color(0, 0, 0, 0), 0.0, 1)
			_flat(plate, _ring(0.18, 0.025, Vector2(0, 0.3)), RED, 0.003, Color(0, 0, 0, 0), 0.0, 2)
			_flat(plate, _rect(0.38, 0.045, Vector2(0, 0.3), -PI / 4.0), RED, 0.0035, Color(0, 0, 0, 0), 0.0, 3)
		"sign_crossing", "sign_demons", "sign_deadend":
			var diamond := _ngon(4, 0.42, 0.0)
			top = _shape_plate(plate, diamond, YELLOW, BLACK, wear, 0.42)
			if kind == "sign_deadend":
				_text(plate, "DEAD", Vector3(0, 0.5, 0), 0.09, BLACK)
				_text(plate, "END", Vector3(0, 0.34, 0), 0.09, BLACK)
			elif kind == "sign_crossing":
				_walker(plate, Vector2(0, 0.42), false)
			else:
				_walker(plate, Vector2(0, 0.42), true)
		"sign_railroad":
			for a in [PI / 4.0, -PI / 4.0]:
				var board := _rect(1.2, 0.2, Vector2(0, 0.6), a)
				_flat(plate, board, WHITE, 0.0 if a > 0.0 else 0.022, BLACK, 0.025)
			# (RAIL and ROAD either side of where the boards cross, as on the real thing)
			for part in [["RAIL", -0.32], ["ROAD", 0.32]]:
				var along := Vector2(cos(PI / 4.0), sin(PI / 4.0)) * float(part[1])
				var t1 := _text(plate, part[0], Vector3(along.x, 0.6 + along.y, 0), 0.075, BLACK)
				t1.rotation.z = PI / 4.0
				t1.position.z = 0.04
			var t2 := _text(plate, "CROSSING", Vector3(0, 0.6, 0), 0.07, BLACK)
			t2.rotation.z = -PI / 4.0
			t2.position.z = 0.1
			top = 1.03
	var face := MeshInstance3D.new()
	face.name = "Face"
	face.mesh = _st.commit()
	face.material_override = _face_mat(wear, kind)
	plate.add_child(face)
	_st = null
	# solid: the post, and the plate
	var body := StaticBody3D.new()
	body.collision_layer = 1
	var post := CollisionShape3D.new()
	var pb := BoxShape3D.new()
	pb.size = Vector3(0.06, POST_H + top, 0.06)
	post.shape = pb
	post.position.y = (POST_H + top) * 0.5
	body.add_child(post)
	var ps := CollisionShape3D.new()
	var pbox := BoxShape3D.new()
	pbox.size = Vector3(0.75 if kind != "sign_oneway" else 0.9, maxf(top - (0.35 if kind == "sign_oneway" else 0.0), 0.2), 0.04)
	ps.shape = pbox
	ps.position = Vector3(0, POST_H + (0.35 if kind == "sign_oneway" else 0.0) + pbox.size.y * 0.5, 0.045)
	body.add_child(ps)
	root.add_child(body)
	return root


# ---------------------------------------------------------------- the post

static func _post(root: Node3D, kind: String, wear: int) -> void:
	var key := "post_%d" % wear
	if not _mats.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.62, 0.64, 0.64).lerp(Color(0.45, 0.3, 0.2), 0.45 if wear == 2 else 0.0)
		m.metallic = 0.75
		m.roughness = 0.45 if wear != 2 else 0.8
		Surfaces.apply(m, "metal")
		_mats[key] = m
		var c := StandardMaterial3D.new()
		c.albedo_color = Color(0.62, 0.61, 0.58)
		c.roughness = 0.95
		Surfaces.apply(c, "stone")
		_mats["concrete"] = c
	var h := POST_H + (1.25 if kind == "sign_railroad" else 0.85)
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.055, h, 0.055)
	mi.mesh = bm
	mi.material_override = _mats[key]
	mi.position.y = h * 0.5
	root.add_child(mi)
	# its row of holes up the front (dark dots), and the footing
	var holes := MultiMeshInstance3D.new()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var dot := QuadMesh.new()
	dot.size = Vector2(0.011, 0.011)
	mm.mesh = dot
	var n := int((h - 0.4) / 0.0508)
	mm.instance_count = n
	for i in n:
		mm.set_instance_transform(i, Transform3D(Basis(), Vector3(0, 0.3 + i * 0.0508, 0.0282)))
	holes.multimesh = mm
	holes.material_override = _flat_mat(Color(0.08, 0.08, 0.08))
	root.add_child(holes)
	var foot := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.13
	cm.bottom_radius = 0.16
	cm.height = 0.12
	cm.radial_segments = 12
	foot.mesh = cm
	foot.material_override = _mats["concrete"]
	foot.position.y = 0.04
	root.add_child(foot)


# ---------------------------------------------------------------- plates

# A flat-shaped plate: its back (bare metal), the face colour, and a border inset `rim` in from the edge
# (a wide-angle triangle like Yield gets a wider one). Returns the plate's height above its bottom.
static func _shape_plate(plate: Node3D, outline: Array, face: Color, border: Color, wear: int, lift: float, rim := 0.035) -> float:
	var pts: Array = outline.map(func(p): return p + Vector2(0, lift))
	_flat(plate, pts, border, 0.0, _metal_back(wear), 0.006)
	_flat(plate, _inset(pts, rim), face, 0.009)
	var top := 0.0
	for p in pts:
		top = maxf(top, p.y)
	_bolts(plate, Vector2(0, lift - 0.0), top)
	return top


static func _rect_plate(plate: Node3D, w: float, h: float, face: Color, border: Color, wear: int, centre := Vector2.ZERO,
		line_z := 0.011) -> float:
	var c := centre if centre != Vector2.ZERO else Vector2(0, h * 0.5)
	var outer := _rect(w, h, c)
	_flat(plate, outer, face, 0.0, _metal_back(wear), 0.006)
	# a thin border line just inside the edge
	_flat(plate, _ring_rect(w - 0.05, h - 0.05, 0.016, c), border, line_z, Color(0, 0, 0, 0), 0.0, 1 if line_z < 0.005 else 0)
	_bolts(plate, Vector2(0, c.y - h * 0.5), c.y + h * 0.5, 0.0112 if line_z < 0.005 else 0.032)   # (paint on the face: bolt heads on it too)
	return c.y + h * 0.5


static func _bolts(plate: Node3D, bottom: Vector2, top: float, z := 0.032) -> void:
	for y in [bottom.y + (top - bottom.y) * 0.2, bottom.y + (top - bottom.y) * 0.8]:
		var b := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.012
		cm.bottom_radius = 0.014
		cm.height = 0.01
		cm.radial_segments = 8
		cm.rings = 1
		b.mesh = cm
		b.material_override = _flat_mat(Color(0.7, 0.7, 0.7), 0.6)
		b.rotation.x = PI / 2.0
		b.position = Vector3(0, y, z)
		plate.add_child(b)


static func _metal_back(wear: int) -> Color:
	return Color(0.66, 0.67, 0.68) if wear != 2 else Color(0.5, 0.38, 0.28)


# A flat polygon facing +z at depth `z`; with a `back` colour it gets a back face (and edge) too, `thick` deep.
# A list of polygons does each. Everything goes into the sign's one mesh (_st).
static func _flat(parent: Node3D, pts: Array, col: Color, z: float, back := Color(0, 0, 0, 0), thick := 0.0, coat := 0) -> void:
	if not pts.is_empty() and pts[0] is Array:
		for q in pts:
			_flat(parent, q, col, z, back, thick, coat)
		return
	var st := _st
	var c := Vector2.ZERO
	for p in pts:
		c += p
	c /= pts.size()
	var n := pts.size()
	for i in n:
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[(i + 1) % n]
		st.set_normal(Vector3.BACK)
		st.set_color(Color(col, 1.0 - coat * 0.1))   # (alpha: which coat of paint, for the shader)
		for v in [c, b, a] if _ccw(pts) else [c, a, b]:
			st.set_uv(v)
			st.add_vertex(Vector3(v.x, v.y, z * LAYER + thick))
	if back.a > 0.0:
		for i in n:
			var a: Vector2 = pts[i]
			var b: Vector2 = pts[(i + 1) % n]
			st.set_normal(Vector3.FORWARD)
			st.set_color(back)
			for v in [c, a, b] if _ccw(pts) else [c, b, a]:
				st.set_uv(v)
				st.add_vertex(Vector3(v.x, v.y, z * LAYER))
			# the edge
			var out := Vector3(b.y - a.y, a.x - b.x, 0).normalized() * (1.0 if _ccw(pts) else -1.0)
			st.set_normal(out)
			var q := [Vector3(a.x, a.y, z * LAYER), Vector3(b.x, b.y, z * LAYER), Vector3(b.x, b.y, z * LAYER + thick), Vector3(a.x, a.y, z * LAYER + thick)]
			for k in ([0, 2, 1, 0, 3, 2] if _ccw(pts) else [0, 1, 2, 0, 2, 3]):
				st.set_uv(Vector2(q[k].x, q[k].y))
				st.add_vertex(q[k])


static func _ccw(pts: Array) -> bool:
	var s := 0.0
	for i in pts.size():
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[(i + 1) % pts.size()]
		s += a.x * b.y - b.x * a.y
	return s > 0.0


# Reflective sign paint (vertex colour); worn ones get faded, rusty or covered in stickers by the shader.
const FACE_SHADER := """
shader_type spatial;
uniform int wear = 0;
uniform vec4 stickers[3];   // where it is on the plate (x, y), how far it is turned, 1 blue or 2 yellow (0: none)
varying float front_side;
float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float n2(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
// Coats of paint lying close on the face (the No Parking sign's, 1.5 mm apart; COLOR.a = 1 - coat / 10) are
// drawn, seen from the front, a little nearer the camera than they are, along the view ray (so the picture doesn't
// move), more for each coat and more with distance: they never fight for the same pixels however far off.
void vertex() {
	front_side = step(0.5, NORMAL.z);
	vec4 vv = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	vec3 front = (MODELVIEW_MATRIX * vec4(0.0, 0.0, 1.0, 0.0)).xyz;
	float coat = floor((1.0 - COLOR.a) * 10.0 + 0.5);
	if (PROJECTION_MATRIX[3][3] < 0.5 && coat > 0.0 && dot(front, -vv.xyz) > 0.0) {
		vv.xyz *= 1.0 - coat * 0.0001;   // (at 50 m: 5 mm a coat, on top of the 1.5 mm they really are apart)
	}
	POSITION = PROJECTION_MATRIX * vv;
}
void fragment() {
	vec3 c = pow(COLOR.rgb, vec3(2.2));   // (the colours are given in sRGB)
	float rough = 0.35;
	float metal = 0.0;
	if (wear == 1) {           // faded by the sun: paler, chalky
		c = mix(c, vec3(dot(c, vec3(0.33))) * 1.2 + 0.05, 0.35 + 0.2 * n2(UV * 6.0));
		rough = 0.7;
	} else if (wear == 2) {    // rust blooming from the edges and the bolt holes
		float r = smoothstep(0.55, 0.75, n2(UV * 9.0) * 0.7 + n2(UV * 31.0) * 0.4);
		c = mix(c, vec3(0.12, 0.035, 0.01) * (0.7 + 0.5 * n2(UV * 50.0)), r);
		rough = mix(0.45, 0.95, r);
	} else if (wear == 3) {    // a few stickers slapped on, 12 x 7.5 cm
		for (int i = 0; i < 3; i++) {
			vec2 p = UV - stickers[i].xy;
			float s = sin(stickers[i].z), t = cos(stickers[i].z);
			p = abs(vec2(p.x * t + p.y * s, p.y * t - p.x * s));
			float st = step(p.x, 0.06) * step(p.y, 0.0375) * step(0.5, stickers[i].w) * step(0.5, front_side);
			c = mix(c, stickers[i].w < 1.5 ? vec3(0.02, 0.2, 0.8) : vec3(0.9, 0.8, 0.04), st);
		}
	}
	c *= 0.92 + 0.08 * n2(UV * 80.0);
	ALBEDO = c;
	ROUGHNESS = rough;
	METALLIC = metal;
	SPECULAR = 0.6;
}
"""


# Where each sign's stickers are (see FACE_SHADER): on the plate, clear of what it says. Blue only on yellow signs.
const STICKERS := {
	"sign_stop": [Vector4(0.13, 0.6, -0.14, 2.0), Vector4(-0.12, 0.165, 0.2, 1.0)],
	"sign_yield": [Vector4(0.25, 0.719, 0.06, 2.0), Vector4(-0.17, 0.42, -1.0, 1.0)],
	"sign_noentry": [Vector4(-0.311, 0.38, 1.5, 1.0), Vector4(0.232, 0.195, 0.6, 2.0)],
	"sign_oneway": [Vector4(-0.27, 0.236, 0.09, 2.0), Vector4(-0.12, 0.062, -0.1, 1.0), Vector4(0.36, 0.232, -0.2, 1.0)],
	"sign_noparking": [Vector4(-0.135, 0.528, 0.12, 1.0), Vector4(0.13, 0.076, -0.16, 2.0)],
	"sign_crossing": [Vector4(-0.18, 0.56, 0.87, 1.0), Vector4(0.15, 0.25, 0.72, 1.0)],
	"sign_demons": [Vector4(-0.18, 0.56, 0.72, 1.0), Vector4(0.15, 0.25, 0.86, 1.0)],
	"sign_deadend": [Vector4(-0.11, 0.637, 0.7, 1.0), Vector4(0.18, 0.28, 0.88, 1.0)],
	"sign_railroad": [Vector4(-0.31, 0.92, -0.65, 2.0), Vector4(0.33, 0.27, -0.9, 1.0), Vector4(0.37, 0.965, 0.9, 1.0)],
}


static func _face_mat(wear: int, kind: String) -> Material:
	var key := "face_%d" % wear if wear != 3 else "face_3_" + kind
	if not _mats.has(key):
		if not _mats.has("face_shader"):
			var sh := Shader.new()
			sh.code = FACE_SHADER
			_mats["face_shader"] = sh
		var m := ShaderMaterial.new()
		m.shader = _mats["face_shader"]
		m.set_shader_parameter("wear", wear)
		if wear == 3:
			var at := PackedVector4Array(STICKERS.get(kind, []))
			at.resize(3)
			m.set_shader_parameter("stickers", at)
		_mats[key] = m
	return _mats[key]


static func _flat_mat(c: Color, rough := 0.8) -> StandardMaterial3D:
	var key := "flat_%s_%s" % [c.to_html(), rough]
	if not _mats.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = c
		m.roughness = rough
		_mats[key] = m
	return _mats[key]


static func _text(plate: Node3D, s: String, at: Vector3, height: float, col: Color, fit_w := 0.0) -> Label3D:
	var l := Label3D.new()
	l.text = s
	l.font_size = 96
	l.outline_size = 10
	l.outline_modulate = col
	l.modulate = col
	l.pixel_size = height / 96.0 * 1.15
	l.shaded = true
	l.double_sided = false
	l.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	l.position = at + Vector3(0, 0, 0.065)
	l.alpha_cut = Label3D.ALPHA_CUT_OPAQUE_PREPASS   # (blended text was sorted against the plate, and flickered)
	if fit_w > 0.0:
		# squeezed (or stretched) across to just fit_w wide, its height kept: the glyphs' ink, outline included
		var f: Font = l.font if l.font != null else ThemeDB.fallback_font
		var w := (f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, l.font_size).x + l.outline_size) * l.pixel_size
		l.scale.x = fit_w / w
	plate.add_child(l)
	return l


# ---------------------------------------------------------------- outlines

static func _ngon(n: int, r: float, turn: float) -> Array:
	var out := []
	for i in n:
		var a := turn + TAU * i / n
		out.append(Vector2(cos(a), sin(a)) * r)
	return out


static func _rect(w: float, h: float, c: Vector2, turn := 0.0) -> Array:
	var out := []
	for p in [Vector2(-w, -h), Vector2(w, -h), Vector2(w, h), Vector2(-w, h)]:
		out.append(c + (p * 0.5).rotated(turn))
	return out


# Each point moved `d` toward the middle (fine for these convex shapes).
static func _inset(pts: Array, d: float) -> Array:
	var n := pts.size()
	var out := []
	for i in n:
		var p: Vector2 = pts[i]
		var a: Vector2 = (pts[(i - 1 + n) % n] - p).normalized()
		var b: Vector2 = (pts[(i + 1) % n] - p).normalized()
		var bis := (a + b).normalized()
		var s := sin(a.angle_to(b) * 0.5)
		out.append(p + bis * d / maxf(absf(s), 0.1))
	return out


# A ring (strip of quads) as one polygon list won't do: make it as a fan of thin quads, drawn by _flat calls.
static func _ring(r: float, w: float, c: Vector2) -> Array:
	# (approximated by a 24-sided polygon outline with a hole: returned as a list of quads' points, see _flat_many)
	var out := []
	for i in 24:
		var a0 := TAU * i / 24.0
		var a1 := TAU * (i + 1) / 24.0
		out.append([c + Vector2(cos(a0), sin(a0)) * (r + w * 0.5), c + Vector2(cos(a1), sin(a1)) * (r + w * 0.5),
				c + Vector2(cos(a1), sin(a1)) * (r - w * 0.5), c + Vector2(cos(a0), sin(a0)) * (r - w * 0.5)])
	return out


static func _ring_rect(w: float, h: float, t: float, c: Vector2) -> Array:
	return [_rect(w, t, c + Vector2(0, (h - t) * 0.5)), _rect(w, t, c - Vector2(0, (h - t) * 0.5)),
			_rect(t, h - t * 2.0, c + Vector2((w - t) * 0.5, 0)), _rect(t, h - t * 2.0, c - Vector2((w - t) * 0.5, 0))]


static func _arrow(len: float, h: float, c: Vector2) -> Array:
	var head := h * 1.6
	var x0 := c.x - len * 0.5
	var x1 := c.x + len * 0.5
	var xs := x1 - head
	# the shaft, then the head (two convex pieces)
	return [[Vector2(x0, c.y - h * 0.25), Vector2(xs, c.y - h * 0.25), Vector2(xs, c.y + h * 0.25), Vector2(x0, c.y + h * 0.25)],
			[Vector2(xs, c.y - h * 0.5), Vector2(x1, c.y), Vector2(xs, c.y + h * 0.5)]]


# A sign-lettering capital P `h` tall centred on c, as convex pieces: the stem, the bowl's two straight runs and its
# round end (a half ring of quads). Stroke a fifth of its height.
static func _letter_p(c: Vector2, h: float) -> Array:
	var t := h * 0.2
	var ro := h * 0.325                 # the bowl's outer radius (the bowl is the top 0.65 of the letter)
	var ri := ro - t * 0.9
	var w := t + ro * 1.35              # stem, straight run (ro * 0.35), round end
	var x0 := c.x - w * 0.5
	var y0 := c.y - h * 0.5
	var y1 := c.y + h * 0.5
	var xb := x0 + t + ro * 0.35        # where the round end starts
	var yc := y1 - ro
	var out := [_rect(t, h, Vector2(x0 + t * 0.5, c.y)),
			[Vector2(x0 + t, y1 - (ro - ri)), Vector2(xb, y1 - (ro - ri)), Vector2(xb, y1), Vector2(x0 + t, y1)],
			[Vector2(x0 + t, yc - ro), Vector2(xb, yc - ro), Vector2(xb, yc - ri), Vector2(x0 + t, yc - ri)]]
	for i in 12:
		var a0 := -PI * 0.5 + PI * i / 12.0
		var a1 := -PI * 0.5 + PI * (i + 1) / 12.0
		var d0 := Vector2(cos(a0), sin(a0))
		var d1 := Vector2(cos(a1), sin(a1))
		var cc := Vector2(xb, yc)
		out.append([cc + d0 * ri, cc + d0 * ro, cc + d1 * ro, cc + d1 * ri])
	return out


# STOP in sign lettering, `h` tall and `w` across, centred on c, as convex quads (painted, so the stop sign's word lies
# on its face: Sara, Dec 13). Each letter is a stroke swept along its middle line, a sixth of the height thick.
static func _stop_letters(c: Vector2, h: float, w: float) -> Array:
	var t := h * 0.165                    # the stroke
	var gap := w * 0.045                  # between letters
	var lw := (w - gap * 3.0) / 4.0       # a letter's width
	var hw := (lw - t) * 0.5              # half its middle line's width
	var hh := (h - t) * 0.5               # half its middle line's height
	var out := []
	for i in 4:
		var o := c + Vector2(-w * 0.5 + lw * 0.5 + i * (lw + gap), 0.0)
		var lines := []
		match i:
			0:   # S: two stacked half-ellipses, the top one round over the left, the bottom one round the right
				var s := []
				for k in 15:
					var a := deg_to_rad(lerpf(28.0, 270.0, k / 14.0))
					s.append(Vector2(cos(a) * hw, hh * 0.5 + sin(a) * hh * 0.5))
				for k in range(1, 15):
					var a := deg_to_rad(lerpf(90.0, -152.0, k / 14.0))
					s.append(Vector2(cos(a) * hw, -hh * 0.5 + sin(a) * hh * 0.5))
				lines.append([s, false])
			1:   # T
				lines.append([[Vector2(-lw * 0.5, hh), Vector2(lw * 0.5, hh)], false])
				lines.append([[Vector2(0, hh), Vector2(0, -h * 0.5)], false])
			2:   # O: straight sides, round ends
				var s := []
				var r := hw
				for k in 13:
					var a := PI * k / 12.0
					s.append(Vector2(cos(a) * r, hh - r + sin(a) * r))
				for k in 13:
					var a := PI + PI * k / 12.0
					s.append(Vector2(cos(a) * r, -hh + r + sin(a) * r))
				lines.append([s, true])
			3:   # P: the stem, and a bowl over the top 0.55 of it
				lines.append([[Vector2(-hw, -h * 0.5), Vector2(-hw, h * 0.5)], false])
				var yb := hh - (h - t) * 0.55
				var r := (hh - yb) * 0.5
				var s := [Vector2(-hw, hh)]
				for k in 13:
					var a := PI * 0.5 - PI * k / 12.0
					s.append(Vector2(hw - r + cos(a) * r, yb + r + sin(a) * r))
				s.append(Vector2(-hw, yb))
				lines.append([s, false])
		for ln: Array in lines:
			for q in _stroke(ln[0], t, ln[1]):
				out.append((q as Array).map(func(p): return p + o))
	return out


# A stroke `t` thick along a line of points (closed: back round to the first), as quads, mitred at the joins.
static func _stroke(pts: Array, t: float, closed: bool) -> Array:
	var n := pts.size()
	var side := []
	for i in n:
		var p: Vector2 = pts[i]
		var prv: Vector2 = pts[(i - 1 + n) % n] if (closed or i > 0) else p
		var nxt: Vector2 = pts[(i + 1) % n] if (closed or i < n - 1) else p
		var d0 := (p - prv).normalized() if p != prv else (nxt - p).normalized()
		var d1 := (nxt - p).normalized() if nxt != p else d0
		var nrm := Vector2(-(d0 + d1).y, (d0 + d1).x).normalized()
		var k := 1.0 / maxf(nrm.dot(Vector2(-d1.y, d1.x)), 0.5)   # (the mitre: wider round a bend)
		side.append(nrm * t * 0.5 * k)
	var out := []
	for i in (n if closed else n - 1):
		var j := (i + 1) % n
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[j]
		out.append([a - side[i], b - side[j], b + side[j], a + side[i]])
	return out


# A walking figure (a person, or a little horned demon with a pitchfork-ish tail) in black on the diamond.
static func _walker(plate: Node3D, c: Vector2, demon: bool) -> void:
	var parts := []
	parts.append(_ngon(10, 0.045, 0.0).map(func(p): return p + c + Vector2(0.02, 0.17)))          # head
	parts.append(_rect(0.07, 0.17, c + Vector2(0.0, 0.05), -0.15))                                 # body
	parts.append(_rect(0.04, 0.16, c + Vector2(-0.045, -0.1), 0.45))                               # back leg
	parts.append(_rect(0.04, 0.16, c + Vector2(0.05, -0.1), -0.4))                                  # front leg
	parts.append(_rect(0.035, 0.13, c + Vector2(-0.06, 0.07), -0.7))                               # arm back
	parts.append(_rect(0.035, 0.13, c + Vector2(0.06, 0.06), 0.8))                                  # arm forward
	if demon:
		parts.append([c + Vector2(-0.01, 0.2), c + Vector2(-0.05, 0.27), c + Vector2(-0.025, 0.2)])  # horns
		parts.append([c + Vector2(0.045, 0.2), c + Vector2(0.075, 0.27), c + Vector2(0.06, 0.19)])
		parts.append(_rect(0.025, 0.16, c + Vector2(-0.1, -0.02), 1.1))                             # tail
		parts.append([c + Vector2(-0.17, -0.08), c + Vector2(-0.13, -0.03), c + Vector2(-0.19, -0.02)])  # tail tip
	for p in parts:
		_flat(plate, p, BLACK, 0.012)
