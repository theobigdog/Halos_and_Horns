# The harp's strings (choir_props_shapes.gd), drawn so that they can swing, and what swings them while the harp plays its part in the
# band (band_player.gd: Dec 27). One mesh for all 24, the longest first: UV.y says how far up its string a corner sits, UV2.y which
# string it is. At rest they are the same straight strings on every harp; one that plays has a copy of the material to itself.
extends RefCounted

const BandMusic = preload("res://scripts/band_music.gd")

const COUNT := 24
const LOWEST := 43             # the G the longest one sounds; a harp's strings are a scale's seven notes, not the twelve
# A run up to an accent, as tools/band_stems.py `harp` plays it: so many strings, so long after one another (s).
const RUN := 13
const RUN_STEP := 0.033
const WIDE := Vector2(0.018, 0.01)   # how far the longest and the shortest one swing (m; they stand 28 mm apart)
const RINGS := Vector2(0.85, 0.3)       # how fast that dies away (s)

const CODE := """
shader_type spatial;
render_mode diffuse_burley;
// (COLOR as seen: its alpha 0 is brass wire, 1 gut)
uniform float swing[24];
uniform float beat = 0.0;
varying float wire;
void vertex() {
	int s = clamp(int(UV2.y + 0.5), 0, 23);
	float to = swing[s] * sin(3.14159265 * clamp(UV.y, 0.0, 1.0));
	float turn = beat * (96.0 + float(s) * 3.7) + float(s) * 2.4;
	VERTEX += vec3(cos(turn), 0.0, 0.5 * sin(turn)) * to;
	wire = 1.0 - COLOR.a;
}
void fragment() {
	ALBEDO = pow(max(COLOR.rgb, vec3(0.0)), vec3(2.2));
	METALLIC = 0.85 * wire;
	ROUGHNESS = mix(0.5, 0.3, wire);
}
"""

static var _mat: ShaderMaterial
static var _plucks := {}   # song -> [the times (s, in order), [[string, how hard], ...]]


static func material() -> ShaderMaterial:
	if _mat == null:
		_mat = ShaderMaterial.new()
		_mat.shader = load("res://scripts/shader_ahead.gd").of(CODE)
		still(_mat)
	return _mat


static func still(m: ShaderMaterial) -> void:
	var none := PackedFloat32Array()
	none.resize(COUNT)
	m.set_shader_parameter("swing", none)
	m.set_shader_parameter("beat", 0.0)


# Which string sounds a note.
static func string_of(pitch: int) -> int:
	return clampi(roundi((pitch - LOWEST) * 7.0 / 12.0), 0, COUNT - 1)


# Every string plucked in a song, the run up to each accent with it.
static func plucks(song: int) -> Array:
	if not _plucks.has(song):
		var all := []
		for e: Array in BandMusic.events(song, "harp"):
			var top := 0
			for p: int in e[2]:
				all.append([e[0], string_of(p), e[3]])
				top = maxi(top, string_of(p))
			if float(e[3]) > 0.9:
				for k in mini(RUN, top):
					all.append([fposmod(float(e[0]) - RUN_STEP * (k + 1), BandMusic.SONG_LENGTH), top - 1 - k, 0.62 - 0.02 * k])
		all.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
		var times := PackedFloat32Array()
		for a: Array in all:
			times.append(a[0])
		_plucks[song] = [times, all]
	return _plucks[song]


# How far every string is swinging, `pos` seconds into a song (m).
static func swings(song: int, pos: float) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(COUNT)
	var seen := {}
	var times: PackedFloat32Array = plucks(song)[0]
	var all: Array = plucks(song)[1]
	var at := times.bsearch(pos, false)
	for back in all.size():   # (the latest pluck of each string is the one that counts)
		var i := posmod(at - 1 - back, all.size())
		var since := fposmod(pos - times[i], BandMusic.SONG_LENGTH)
		if since > 3.0 or seen.size() == COUNT:
			break
		var s: int = all[i][1]
		if seen.has(s):
			continue
		seen[s] = true
		var f := s / float(COUNT - 1)
		out[s] = lerpf(WIDE.x, WIDE.y, f) * float(all[i][2]) * minf(since / 0.012, 1.0) * exp(-since / lerpf(RINGS.x, RINGS.y, f))
	return out


static func play(m: ShaderMaterial, song: int, pos: float, clock: float) -> void:
	m.set_shader_parameter("swing", swings(song, pos))
	m.set_shader_parameter("beat", fposmod(clock, 100.0))
