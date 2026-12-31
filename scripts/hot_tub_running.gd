# A hot tub on a map (hot_tub.gd builds it and calls this Tub): its lights and jets as they go, and the outline of its water. In a script of its
# own, so that a finished one (finished_pieces.gd) is put back without the building one and all that brings; that is read when the tub gets another size.
extends Node3D

const Lamps = preload("res://scripts/lamp.gd")

const COLORS := {"blue": Color(0.12, 0.32, 1.0), "aqua": Color(0.08, 0.82, 0.95), "green": Color(0.12, 0.9, 0.35), "violet": Color(0.5, 0.18, 1.0), "pink": Color(1.0, 0.25, 0.65),
		"red": Color(1.0, 0.1, 0.08), "amber": Color(1.0, 0.52, 0.1), "white": Color(1.0, 0.86, 0.68)}
const ROUND := ["blue", "aqua", "green", "amber", "pink", "violet"]   # (what it changes through)
const EACH := 9.0          # s a color, fading into the next all the while
const WAKES := 1.6         # s the lights and jets take to come up or go
const ENERGY := 1.15       # the light it throws round it

@export var kind := ""
@export var look := 0
@export var made_at := Vector3.ONE
var lights := ""
var color := ""
var jets := ""
var flipped := false
var glow := -1.0        # how far up the lights are, and the jets (0..1)
var boil := -1.0
var button: Node3D
var shell: ShaderMaterial
var water: ShaderMaterial
var swallow: ShaderMaterial
var bubbles: ShaderMaterial
var foam: MeshInstance3D
var light: OmniLight3D
var sound: AudioStreamPlayer3D
var _told := Vector2(-1, -1)


func _init() -> void:
	set_notify_local_transform(true)


func _notification(what: int) -> void:
	if what == NOTIFICATION_LOCAL_TRANSFORM_CHANGED and kind != "" and not scale.is_equal_approx(made_at):
		load("res://scripts/hot_tub.gd").fit(self)


# [are the lights on, do the jets run]
func wants() -> Array:
	var dark: bool = Lamps.darkness >= Lamps.DUSK
	var lit := lights == "" or (lights == "dusk" and dark)
	var run := jets == ""
	if flipped:   # (whatever of it goes is turned off; if nothing does, all of it on)
		var any := lit or run
		return [not any, not any]
	return [lit, run]


func settle() -> void:   # (put as it should be, at once)
	glow = -1.0
	boil = -1.0
	_told = Vector2(-1, -1)
	_process(0.0)


static func color_now(which: String, t: float) -> Color:
	if COLORS.has(which):
		return COLORS[which]
	var u := fposmod(t / EACH, float(ROUND.size()))
	var i := int(u)
	return (COLORS[ROUND[i]] as Color).lerp(COLORS[ROUND[(i + 1) % ROUND.size()]], smoothstep(0.35, 1.0, u - i))


func _process(delta: float) -> void:
	if shell == null:
		return
	var w := wants()
	var g := 1.0 if w[0] else 0.0
	var b := 1.0 if w[1] else 0.0
	var step: float = delta / WAKES
	glow = g if glow < 0.0 else move_toward(glow, g, step)
	boil = b if boil < 0.0 else move_toward(boil, b, step)
	var haze: float = load("res://scripts/water_deep.gd")._haze
	if swallow.get_shader_parameter("haze") != haze:
		swallow.set_shader_parameter("haze", haze)
	if boil != _told.y:
		water.set_shader_parameter("jets", boil)
		shell.set_shader_parameter("jets", boil)
		bubbles.set_shader_parameter("jets", boil)
		foam.visible = boil > 0.0
		if sound != null:
			sound.volume_db = lerpf(-42.0, -20.0, sqrt(boil))
			if (boil > 0.0) != sound.playing and sound.is_inside_tree():
				sound.playing = boil > 0.0
	if glow != _told.x:
		light.visible = glow > 0.0
		light.light_energy = ENERGY * glow
		for m: ShaderMaterial in [water, shell, bubbles]:
			m.set_shader_parameter("glow", glow)
	if glow > 0.0 and (color == "" or glow != _told.x):
		var c := color_now(color, Time.get_unix_time_from_system() if is_inside_tree() else 0.0)
		light.light_color = c.lerp(Color.WHITE, 0.12)
		for m: ShaderMaterial in [water, shell, bubbles]:
			m.set_shader_parameter("glow_col", c)
	_told = Vector2(glow, boil)


func _ready() -> void:
	_told = Vector2(-1, -1)


# ---------------------------------------------------------------- its outline

# A rectangle with round corners, clockwise from above from its (-x, -z) corner, `inn` in from the cabinet's own; every ring has as
# many points, so one can be drawn to the next.
class Plan:
	var h: Vector2      # half of it
	var r: float
	var long := 28      # points on a side
	var bend := 8       # ...and round a corner
	var poly := PackedVector2Array()
	var rounded := true

	func _init(half := Vector2.ONE, corner := 0.0, sides := 28) -> void:
		h = half
		r = minf(corner, minf(h.x, h.y) * 0.95)
		long = sides

	func ring(inn: float) -> PackedVector2Array:
		var q := (h - Vector2.ONE * inn).max(Vector2.ONE * 0.02)
		var c := clampf(r - inn * 0.55, minf(0.07, minf(q.x, q.y) * 0.5), minf(q.x, q.y))
		var out := PackedVector2Array()
		for i in 4:
			var m: Vector2 = [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)][i] * (q - Vector2.ONE * c)
			var a0 := PI + PI * 0.5 * i
			for j in bend:
				var a := a0 + PI * 0.5 * j / bend
				out.append(m + Vector2(cos(a), sin(a)) * c)
			var from := m + Vector2(cos(a0 + PI * 0.5), sin(a0 + PI * 0.5)) * c
			var n: Vector2 = [Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1), Vector2(-1, -1)][i] * (q - Vector2.ONE * c)
			var to := n + Vector2(cos(a0 + PI * 0.5), sin(a0 + PI * 0.5)) * c
			for j in long:
				out.append(from.lerp(to, float(j) / long))
		return out

	# (water_deep.gd: how far outside it a spot is, less than 0 within)
	func out(x: float, z: float) -> float:
		var q := Vector2(absf(x), absf(z)) - h + Vector2.ONE * r
		return q.max(Vector2.ZERO).length() + minf(maxf(q.x, q.y), 0.0) - r
