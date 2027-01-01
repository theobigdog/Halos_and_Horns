# A light-up dance floor on a map (dance_floor.gd builds it and calls this Lit): it sets the clock of the materials all floors share, once a frame,
# and gives the light over it the beat's color. In a script of its own, so that a finished one (finished_pieces.gd) is put back without the
# building one, and finds those materials here.
extends Node3D

const Kits = preload("res://scripts/prop_kits.gd")
static var Disco: GDScript:     # (not a preload: that reads the whole of it once more, though it is there. Nor a load() as this one is read: prop_kits.gd)
	get: return Kits.of("disco")

const BEAT := 0.5                       # 120 beats a minute
const TEMPOS := [0.0, 0.1, 0.2, 0.4, 0.7, 1.0, 1.2, 1.4, 1.6, 1.8, 2.0]
const TEMPO := 5
const PALETTES := [
	[Color(1.0, 0.16, 0.1), Color(1.0, 0.58, 0.08), Color(1.0, 0.9, 0.06), Color(0.58, 0.92, 0.1),
		Color(0.55, 0.96, 0.72), Color(0.45, 0.8, 1.0), Color(0.46, 0.24, 0.9), Color(0.98, 0.28, 0.75)],
	[Color(1.0, 0.1, 0.62), Color(0.1, 0.95, 1.0), Color(0.62, 0.18, 1.0), Color(0.2, 0.4, 1.0),
		Color(0.55, 1.0, 0.15), Color(1.0, 0.35, 0.9), Color(0.1, 1.0, 0.7), Color(1.0, 0.9, 0.2)],
	[Color(1.0, 0.76, 0.2), Color(0.96, 0.93, 0.85), Color(0.3, 0.62, 1.0), Color(1.0, 0.5, 0.66),
		Color(0.62, 0.48, 1.0), Color(1.0, 0.86, 0.45), Color(0.45, 0.85, 1.0), Color(0.9, 0.62, 0.22)],
	[Color(1.0, 0.12, 0.04), Color(1.0, 0.5, 0.04), Color(1.0, 0.82, 0.2), Color(0.55, 0.06, 0.5),
		Color(0.8, 0.02, 0.12), Color(1.0, 0.32, 0.12), Color(0.35, 0.04, 0.62), Color(1.0, 0.65, 0.3)],
	[Color(1.0, 0.98, 0.94), Color(1.0, 0.98, 0.94), Color(1.0, 0.98, 0.94), Color(1.0, 0.98, 0.94),
		Color(1.0, 0.98, 0.94), Color(1.0, 0.98, 0.94), Color(1.0, 0.98, 0.94), Color(1.0, 0.98, 0.94)],
]

static var _mats := {}           # a look and a speed -> material: dance_floor.gd's own `_mats`, the very same
static var _clock_frame := -1

var look := 0
var tempo := TEMPO
var _glow: OmniLight3D
var _last_beat := -1.0


# How fast it changes (a place in TEMPOS). Floors alike in colours and speed share one material.
func set_tempo(k: int) -> void:
	tempo = clampi(k, 0, TEMPOS.size() - 1)
	var panels := get_node("Panels") as MeshInstance3D
	var m: ShaderMaterial = load("res://scripts/dance_floor.gd").material(look, tempo)
	if panels.has_meta("power_mat") and panels.material_override != panels.get_meta("power_mat"):
		panels.set_meta("power_mat", m)   # (switched off: it comes back on at this speed)
	else:
		panels.material_override = m
		if panels.has_meta("power_mat"):
			panels.set_meta("power_mat", m)
	_last_beat = -1.0
	_tick(Disco.now())


func _ready() -> void:
	# (resized: the glow reaches over the whole floor)
	var sc := global_transform.basis.get_scale()
	_glow.omni_range = 5.5 * maxf(1.0, maxf(sc.x, sc.z))


func _process(_delta: float) -> void:
	_tick(Disco.now())


func _tick(t: float) -> void:
	var fr := Engine.get_process_frames()
	var c := fposmod(t, 3600.0)
	if fr != _clock_frame:   # (one write a frame for every floor on the map: they share their materials)
		_clock_frame = fr
		for m: ShaderMaterial in _mats.values():
			m.set_shader_parameter("clock", c)
	var beat := floorf(c * TEMPOS[tempo] / BEAT)
	if beat != _last_beat and _glow != null:
		_last_beat = beat
		var pal: Array = PALETTES[look]
		if tempo == 0:   # (held still: all its colours at once make a warm white)
			var mix := Color(0, 0, 0)
			for q: Color in pal:
				mix += q / pal.size()
			_glow.light_color = mix.lerp(Color.WHITE, 0.35)
		else:
			_glow.light_color = (pal[int(beat) % pal.size()] as Color).lerp(Color.WHITE, 0.15)
