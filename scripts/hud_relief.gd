# The drawing engine of the play screen's gauges and of the skill icons (Ted, Dec 20: "something really cool looking"):
# little sculpted pictures made of shapes, no image files.
# A picture is a list of layers, each a closed shape ("poly", from an SVG-like path) or a tapered line ("stroke").
# One shader draws them all from their outlines (signed distances), so edges are smooth at any size and every piece is
# lit the same way, from the upper left: bevelled metal, glass, bone, molten fire. A layer can be partly "lit" (a gauge's
# level) from below, along a stroke, sideways or round like a clock.
#   var pic := Relief.new()
#   pic.view = Rect2(0, 0, 100, 100)            # the part of the drawing its rect shows
#   var i := pic.poly("M10 10 L90 10 L50 80 Z", {"c1": Color.GOLD, "c2": Color.BROWN, "mat": Relief.METAL})
#   pic.set_level(i, 0.5)
# Numbers only go to the graphics card when something changed. Its own material each (no instance uniforms).
# Cost: each pixel walks the edges of the layers whose box it is in (about 60 edges in a skill icon), so it is meant to be
# shown through hud_picture.gd, which draws it once and keeps the picture until `stale` says it changed.
extends Control

enum { MATTE, METAL, GLASS, GLOW, BONE, FLAT }
enum { FILL_NONE, FILL_UP, FILL_ALONG, FILL_CLOCK, FILL_ALL, FILL_RIGHT }
enum { PLAIN, RIDGES, MOLTEN, BARBS, GRAIN, SCALES, LIGHT }
const MAX_PTS := 800
const MAX_LAYERS := 48

const CODE := """
shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
uniform vec4 pts[800];
uniform vec4 box[48];
uniform vec4 la[48];   // first point, how many, stroke?, material
uniform vec4 lb[48];   // bevel, outline, glow reach, pattern
uniform vec4 c1[48] : source_color;
uniform vec4 c2[48] : source_color;
uniform vec4 l1[48] : source_color;
uniform vec4 l2[48] : source_color;
uniform vec4 gc[48] : source_color;
uniform vec4 lf[48];   // fill mode, level, wave, seed
uniform int layers = 0;
uniform vec4 view;
uniform vec4 state = vec4(0.0, 1.0, 0.0, 0.0);   // grey, brightness, flash, unused
uniform vec4 tint : source_color = vec4(1.0, 1.0, 1.0, 0.0);
uniform int state_layers = 48;                 // the state touches the layers before this one
uniform vec4 line_color : source_color = vec4(0.035, 0.02, 0.04, 1.0);
uniform vec4 flash_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform float clock = 0.0;                     // seconds, for what flows and ripples (hud_picture.gd sets it)
varying vec2 pp;

float hash(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = p - i; f = f * f * f * (f * (f * 6.0 - 15.0) + 10.0);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
float fbm(vec2 p) { return noise(p) * 0.68 + noise(p * 2.1 + 7.3) * 0.32; }

void vertex() { pp = view.xy + UV * view.zw; }

void fragment() {
	float now = clock;
	vec2 p = pp;
	float px = max(length(dFdx(pp)), length(dFdy(pp)));
	vec4 col = vec4(0.0);
	vec3 L = normalize(vec3(-0.5, -0.72, 0.62));
	for (int k = 0; k < layers; k++) {
		vec4 b = box[k];
		if (p.x < b.x || p.y < b.y || p.x > b.z || p.y > b.w) continue;
		int s = int(la[k].x); int n = int(la[k].y);
		bool stroke = la[k].z > 0.5;
		float m = 1e9; vec2 near = vec2(0.0); float sg = 1.0; float along = 0.0; float rad = 1.0;
		if (stroke) {
			for (int i = s; i < s + n - 1; i++) {
				vec4 a = pts[i]; vec4 c = pts[i + 1];
				if (c.w < a.w) continue;   // (a new line starts)
				vec2 ba = c.xy - a.xy; vec2 pa = p - a.xy;
				float h = clamp(dot(pa, ba) / max(dot(ba, ba), 1e-5), 0.0, 1.0);
				vec2 q = pa - ba * h; float r = mix(a.z, c.z, h); float d0 = length(q) - r;
				if (d0 < m) { m = d0; near = q; along = mix(a.w, c.w, h); rad = r; }
			}
		} else {
			for (int i = s; i < s + n; i++) {
				vec4 e = pts[i];
				vec2 ba = e.zw - e.xy; vec2 pa = p - e.xy;
				float h = clamp(dot(pa, ba) / max(dot(ba, ba), 1e-5), 0.0, 1.0);
				vec2 q = pa - ba * h; float dd = dot(q, q);
				if (dd < m) { m = dd; near = q; }
				if ((e.y > p.y) != (e.w > p.y) && p.x < ba.x * (p.y - e.y) / ba.y + e.x) sg = -sg;
			}
			m = sg * sqrt(m);
		}
		float d = m;
		vec2 dir = near / max(length(near), 1e-4) * sg;
		float bevel = stroke ? max(rad, 0.01) : lb[k].x;
		float x = clamp(-d / max(bevel, 0.01), 0.0, 1.0);
		float tilt = (1.0 - x);
		int mat = int(la[k].w); int pat = int(lb[k].w); int mode = int(lf[k].x);
		float level = lf[k].y; float seed = lf[k].w;
		vec2 uv = (p - b.xy) / max(b.zw - b.xy, vec2(0.01));
		// How lit this spot is.
		float lit = 0.0; float edge = 0.0; float spill = 0.0;
		float pad = lb[k].y + lb[k].z;
		vec2 lo = b.xy + pad; vec2 hi = b.zw - pad;
		if (mode == 1) {
			float w = lf[k].z * (sin(p.x * 0.16 + now * 2.6 + seed) + 0.6 * sin(p.x * 0.31 - now * 3.7)) * step(0.001, level) * step(level, 0.999);
			float y = mix(hi.y + 1.0, lo.y - 1.0, level) + w;
			spill = (p.y - y) / 16.0 + 0.5; lit = clamp((p.y - y) / px + 0.5, 0.0, 1.0); edge = exp(-abs(p.y - y) * 0.55) * lit;
		} else if (mode == 2) {
			float g = level * 1.002 - 0.001 - along;
			float soft = max(fwidth(along), 0.002);
			soft = min(soft, 0.02);
			spill = g / 0.07 + 0.5; lit = clamp(g / soft + 0.5, 0.0, 1.0); edge = exp(-abs(g) * 55.0) * lit * step(level, 0.999);
		} else if (mode == 3) {
			vec2 c = p - (lo + hi) * 0.5;
			float a = atan(c.x, -c.y) / TAU; a = a < 0.0 ? a + 1.0 : a;
			float g = (a - (1.0 - level)) * TAU * length(c);
			lit = clamp(g / px + 0.5, 0.0, 1.0) * step(0.0005, level); edge = exp(-abs(g) * 0.8) * step(level, 0.999) * step(0.001, level);
		} else if (mode == 4) {
			lit = level;
		} else if (mode == 5) {
			float xx = mix(lo.x - 1.0, hi.x + 1.0, level);
			spill = (xx - p.x) / 22.0 + 0.5; lit = clamp((xx - p.x) / px + 0.5, 0.0, 1.0); edge = exp(-abs(xx - p.x) * lf[k].z) * lit * step(level, 0.999);
		}
		// Light spilling out of it.
		vec4 g = gc[k];
		if (lb[k].z > 0.0 && g.a > 0.0) {
			float near_lit = mode == 0 ? 1.0 : (mode == 4 ? lit : smoothstep(0.0, 1.0, spill));
			float f = g.a * near_lit * exp(-max(d, 0.0) * 3.2 / lb[k].z) * smoothstep(lb[k].z, lb[k].z * 0.6, d);
			float solid = 1.0 - 0.65 * max(g.r, max(g.g, g.b));
			col = vec4(g.rgb * f, f * solid) + col * (1.0 - f * solid);
		}
		float o = lb[k].y;
		if (o > 0.0) {
			float a = clamp(0.5 - (d - o) / px, 0.0, 1.0) * line_color.a * max(c1[k].a, 0.0);
			col = vec4(line_color.rgb * a, a) + col * (1.0 - a);
		}
		float cov = clamp(0.5 - d / px, 0.0, 1.0);
		if (cov <= 0.0) continue;
		float v = clamp((p.y - lo.y) / max(hi.y - lo.y, 0.01), 0.0, 1.0);
		vec4 base = mix(c1[k], c2[k], v);
		vec4 hot = mix(l1[k], l2[k], v);
		// Surface marks.
		vec2 bump = vec2(0.0); float shade = 1.0;
		if (pat == 1) {   // rings round a horn
			float w = along * lf[k].z; float r = fract(w * 1.0 + tilt * tilt * 0.35);
			shade = mix(0.55, 1.12, smoothstep(0.0, 0.35, r)) * mix(0.8, 1.0, smoothstep(1.0, 0.85, r));
		} else if (pat == 3) {   // a feather's barbs
			float w = fract((p.x * 0.9 + abs(p.y - (lo.y + hi.y) * 0.5) * 1.1) * 0.22);
			shade = mix(0.8, 1.06, smoothstep(0.0, 0.3, w) * smoothstep(1.0, 0.7, w));
		} else if (pat == 4) {
			shade = 0.8 + 0.4 * fbm(p * 0.35 + seed);
		} else if (pat == 5) {
			vec2 q = p * 0.22; q.x += 0.5 * mod(floor(q.y), 2.0); vec2 f = fract(q) - vec2(0.5, 0.15);
			shade = mix(1.1, 0.68, smoothstep(0.25, 0.75, length(f)));
		}
		vec3 N = normalize(vec3(dir * tilt * 1.25 + bump, 0.42 + 0.8 * x));
		if (mat == 3) N = vec3(0, 0, 1);
		float dif = max(dot(N, L), 0.0);
		vec3 H = normalize(L + vec3(0, 0, 1));
		float sp = max(dot(N, H), 0.0);
		vec3 c = base.rgb * shade;
		if (mat == 0) c = c * (0.5 + 0.72 * dif);
		else if (mat == 1) {
			float sky = 0.5 - 0.5 * N.y;
			c = c * (0.22 + 0.75 * dif + 0.42 * sky * sky) + mix(base.rgb, vec3(1.0), 0.55) * pow(sp, 26.0) * 0.6;
			c += base.rgb * 0.3 * smoothstep(0.35, 1.0, tilt) * max(dot(N.xy, vec2(0.6, 0.75)), 0.0);   // light back off the ground
		} else if (mat == 2) {
			c = c * (0.55 + 0.45 * dif) + vec3(1.0) * pow(sp, 60.0) * 0.55 + base.rgb * 0.75 * pow(tilt, 2.0) * max(dot(N.xy, vec2(0.55, 0.8)), 0.0);
		} else if (mat == 3) c = mix(base.rgb, vec3(1.0), 0.45 * smoothstep(0.35, 1.0, x));
		else if (mat == 4) {
			c = c * (0.42 + 0.78 * dif) + vec3(1.0, 0.93, 0.8) * pow(sp, 18.0) * 0.16;
			c = mix(c, c * vec3(0.7, 0.5, 0.45), smoothstep(0.55, 1.0, tilt) * 0.45);
		}
		if (lit > 0.0) {
			// Lit: molten or bright, darker to the rim like something thick and glowing inside glass.
			vec3 h = hot.rgb;
			if (pat == 2 || pat == 1) {
				vec2 w = vec2(fbm(p * 0.045 + vec2(seed, now * 0.16)), fbm(p * 0.045 + vec2(9.1, -now * 0.13)));
				float n1 = fbm(p * 0.055 + w * 2.6 + vec2(0.0, now * 0.1));
				h = mix(hot.rgb * vec3(0.95, 0.62, 0.5), hot.rgb, smoothstep(0.25, 0.5, n1));
				h = mix(h, vec3(1.0, 0.86, 0.36), smoothstep(0.5, 0.78, n1));
				if (pat == 1) h *= mix(0.6, 1.02, shade);
			} else if (pat == 6) {   // holy light: slow pale veils in gold
				vec2 w = vec2(fbm(p * 0.03 + vec2(seed, now * 0.12)), fbm(p * 0.03 + vec2(4.7, -now * 0.1)));
				float n1 = fbm(p * vec2(0.03, 0.045) + w * 2.2 - vec2(0.0, now * 0.1));
				h = mix(h, vec3(1.0, 0.98, 0.82), smoothstep(0.42, 0.8, n1) * 0.85);
			} else h *= shade;
			if (mat == 5) { }
			else if (mat == 3) h = mix(h, vec3(1.0), 0.4 * smoothstep(0.35, 1.0, x));
			else {
				h *= mix(1.12, 0.6, tilt * tilt);
				h += hot.rgb * 0.35 * tilt * max(dot(N.xy, vec2(0.5, 0.8)), 0.0) + vec3(1.0) * pow(sp, 50.0) * 0.45;
			}
			h = mix(h, vec3(1.0, 1.0, 0.94), clamp(edge * 0.75, 0.0, 1.0));
			c = mix(c, h, lit * hot.a);
			base.a = mix(base.a, hot.a, lit);
		}
		if (k < state_layers) {
			float grey = dot(c, vec3(0.3, 0.55, 0.15));
			c = mix(c, vec3(grey), state.x) * state.y;
			c = mix(c, tint.rgb * (0.25 + grey), tint.a);
			c = mix(c, flash_color.rgb, state.z);
		}
		float a = cov * base.a;
		col = vec4(c * a, a) + col * (1.0 - a);
	}
	COLOR = col * COLOR.a;
}
"""
static var _shader: Shader

var view := Rect2(0, 0, 100, 100)
var xf := Transform2D.IDENTITY   # where the next shapes go (mirror, turn, move a part)
var _pts := PackedVector4Array()
var _n := 0
var _a := {}                     # shader array name -> PackedVector4Array
var _mat: ShaderMaterial
var _dirty := true
var shown_layers := -1        # draw only this many of the layers (-1: all)
var stale := true                # changed since it was last drawn (hud_picture.gd clears it)
var _state := []
var _params := {}


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if _shader == null:
		_shader = load("res://scripts/shader_ahead.gd").of(CODE)
	_mat = ShaderMaterial.new()
	_mat.shader = _shader
	material = _mat
	clear()


func clear() -> void:
	_pts = PackedVector4Array()
	_n = 0
	for k in ["box", "la", "lb", "c1", "c2", "l1", "l2", "gc", "lf"]:
		_a[k] = PackedVector4Array()
	xf = Transform2D.IDENTITY
	_touch()


func _touch() -> void:
	_dirty = true
	stale = true
	queue_redraw()


# SVG-like path (absolute M L C Q Z; numbers split by spaces or commas) -> a list of point lists.
static func trace(d: String, steps := 9) -> Array:
	var out := []
	var cur := PackedVector2Array()
	var re := RegEx.create_from_string("[MLCQZ]|-?[0-9]*\\.?[0-9]+")
	var t := []
	for m in re.search_all(d):
		t.append(m.get_string())
	var i := 0
	var cmd := "M"
	var at := Vector2.ZERO
	while i < t.size():
		if str(t[i]) in ["M", "L", "C", "Q", "Z"]:
			cmd = t[i]
			i += 1
			if cmd == "Z":
				if cur.size() > 1:
					out.append(cur)
				cur = PackedVector2Array()
				continue
		var v := func(k: int) -> Vector2: return Vector2(float(t[i + k * 2]), float(t[i + k * 2 + 1]))
		match cmd:
			"M":
				if cur.size() > 1:
					out.append(cur)
				at = v.call(0)
				cur = PackedVector2Array([at])
				i += 2
				cmd = "L"
			"L":
				at = v.call(0)
				cur.append(at)
				i += 2
			"C":
				var a: Vector2 = v.call(0)
				var b: Vector2 = v.call(1)
				var c: Vector2 = v.call(2)
				for s in range(1, steps + 1):
					cur.append(at.bezier_interpolate(a, b, c, float(s) / steps))
				at = c
				i += 6
			"Q":
				var a: Vector2 = v.call(0)
				var c: Vector2 = v.call(1)
				for s in range(1, steps + 1):
					cur.append(at.bezier_interpolate(at.lerp(a, 2.0 / 3.0), c.lerp(a, 2.0 / 3.0), c, float(s) / steps))
				at = c
				i += 4
	if cur.size() > 1:
		out.append(cur)
	return out


static func ring(c: Vector2, rx: float, ry := -1.0, n := 28, from := 0.0, to := TAU) -> PackedVector2Array:
	var o := PackedVector2Array()
	for i in (n if to - from >= TAU - 0.001 else n + 1):
		var a := from + (to - from) * i / n
		o.append(c + Vector2(cos(a) * rx, sin(a) * (ry if ry >= 0.0 else rx)))
	return o


# A closed shape, from a path or from ready-made outlines. Returns its layer number.
func poly(shape, opt := {}, steps := 9) -> int:
	var rings: Array = trace(shape, steps) if shape is String else (shape if shape is Array else [shape])
	var first := _pts.size()
	var box := Rect2()
	var any := false
	for r: PackedVector2Array in rings:
		for i in r.size():
			var a := xf * r[i]
			var b := xf * r[(i + 1) % r.size()]
			box = box.expand(a) if any else Rect2(a, Vector2.ZERO)
			any = true
			if a.distance_squared_to(b) > 0.0001:
				_pts.append(Vector4(a.x, a.y, b.x, b.y))
	return _layer(first, false, box, opt)


# A round line whose thickness runs through `radii` from start to end. Several lines in one layer are fine.
func stroke(shape, radii, opt := {}, steps := 9) -> int:
	var lines: Array = trace(shape, steps) if shape is String else (shape if shape is Array else [shape])
	var rr: Array = radii if radii is Array else [radii]
	var first := _pts.size()
	var box := Rect2()
	var any := false
	var sc := xf.get_scale().abs().x
	for l: PackedVector2Array in lines:
		var total := 0.0
		for i in range(1, l.size()):
			total += l[i].distance_to(l[i - 1])
		var run := 0.0
		for i in l.size():
			if i > 0:
				run += l[i].distance_to(l[i - 1])
			var t := run / maxf(total, 0.001)
			var f := t * (rr.size() - 1)
			var r: float = lerpf(rr[int(f)], rr[mini(int(f) + 1, rr.size() - 1)], f - int(f)) * sc
			var q := xf * l[i]
			_pts.append(Vector4(q.x, q.y, r, t))
			var here := Rect2(q - Vector2(r, r), Vector2(r, r) * 2.0)
			box = box.merge(here) if any else here
			any = true
	return _layer(first, true, box, opt)


func _layer(first: int, is_stroke: bool, box: Rect2, o: Dictionary) -> int:
	assert(_pts.size() <= MAX_PTS and _n < MAX_LAYERS, "hud_relief: too much in one picture (%d points, %d layers)" % [_pts.size(), _n + 1])
	var line: float = o.get("line", 0.0)
	var reach: float = o.get("reach", 0.0)
	var b := box.grow(line + reach)
	var c1: Color = o.get("c1", Color.WHITE)
	var c2: Color = o.get("c2", c1)
	var l1: Color = o.get("l1", c1)
	var l2: Color = o.get("l2", l1)
	var glow: Color = o.get("glow", Color(0, 0, 0, 0))
	_a["box"].append(Vector4(b.position.x, b.position.y, b.end.x, b.end.y))
	_a["la"].append(Vector4(first, _pts.size() - first, 1.0 if is_stroke else 0.0, o.get("mat", MATTE)))
	_a["lb"].append(Vector4(o.get("bevel", 4.0), line, reach, o.get("pat", PLAIN)))
	for k in [["c1", c1], ["c2", c2], ["l1", l1], ["l2", l2], ["gc", glow]]:
		var lin: Color = k[1]
		_a[k[0]].append(Vector4(lin.r, lin.g, lin.b, lin.a))
	_a["lf"].append(Vector4(o.get("fill", FILL_NONE), o.get("level", 0.0), o.get("wave", 0.0), o.get("seed", float(_n) * 3.7)))
	_n += 1
	_touch()
	return _n - 1


func set_level(i: int, level: float) -> void:
	var v: Vector4 = _a["lf"][i]
	if absf(v.y - level) > 0.0005:
		v.y = level
		_a["lf"][i] = v
		_touch()


func set_glow(i: int, c: Color) -> void:
	var v := Vector4(c.r, c.g, c.b, c.a)
	if _a["gc"][i] != v:
		_a["gc"][i] = v
		_touch()


# A look over the whole picture (or the layers before `upto`): grey 0..1, brightness, a flash, a tint.
func set_state(grey: float, bright := 1.0, flash := 0.0, tint := Color(1, 1, 1, 0), upto := MAX_LAYERS) -> void:
	var want := [grey, bright, flash, tint, upto]
	if want == _state:
		return
	_state = want
	stale = true
	_mat.set_shader_parameter("state", Vector4(grey, bright, flash, 0.0))
	_mat.set_shader_parameter("tint", tint)
	_mat.set_shader_parameter("state_layers", upto)


func set_param(what: String, v) -> void:
	if _params.get(what) == v:
		return
	_params[what] = v
	_mat.set_shader_parameter(what, v)


func layer_count() -> int:
	return _n


func point_count() -> int:
	return _pts.size()


func _draw() -> void:
	if _dirty:
		_dirty = false
		_mat.set_shader_parameter("pts", _pts)
		for k in _a:
			_mat.set_shader_parameter(k, _a[k])
		_mat.set_shader_parameter("layers", _n if shown_layers < 0 else mini(shown_layers, _n))
		_mat.set_shader_parameter("view", Vector4(view.position.x, view.position.y, view.size.x, view.size.y))
	draw_rect(Rect2(Vector2.ZERO, size), Color.WHITE)
