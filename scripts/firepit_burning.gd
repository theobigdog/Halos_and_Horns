# A fire pit on a map (firepit.gd builds it and calls this Pit): how its fire burns, dies down and flares up. In a script of its own, so that a
# finished one (finished_pieces.gd) is put back without the building one and all that brings.
extends Node3D

const Lights = preload("res://scripts/lamp.gd")
const Coals = preload("res://scripts/holy_lights_solid.gd")

const ENERGY := 1.5        # first guesses
const CATCH := 1.8         # s it takes to flare up or die down

var fire := ""          # "", "out", "dusk"
var flipped := false    # (a power link has turned it over)
var coals: MeshInstance3D
var flames: MeshInstance3D
var light: OmniLight3D
var dead: Material      # (the coals' look when it is out)
var level := -1.0       # 0 out .. 1 burning
var _shown := -1.0


func set_fire(f: String) -> void:
	fire = f
	level = -1.0
	_process(0.0)


func burning() -> bool:
	var on := fire != "out" and (fire != "dusk" or Lights.darkness >= Lights.DUSK)
	return on != flipped


func _process(delta: float) -> void:
	var want := 1.0 if burning() else 0.0
	level = want if level < 0.0 else move_toward(level, want, delta / CATCH)
	show_at(level)


# How high it burns. (The light only breathes, slowly: flicker safety, lamp.gd.)
func show_at(v: float) -> void:
	if v <= 0.0 and _shown == 0.0:
		return
	if (v > 0.0) != (_shown > 0.0) or _shown < 0.0:
		flames.visible = v > 0.0
		light.visible = v > 0.0
		coals.material_override = Coals.material("coals") if v > 0.0 else dead
	if v != _shown:
		flames.scale = Vector3(lerpf(0.55, 1.0, v), maxf(v, 0.05), lerpf(0.55, 1.0, v))
	_shown = v
	if v > 0.0:
		var t := Time.get_unix_time_from_system() if is_inside_tree() else 0.0
		light.light_energy = ENERGY * v * (0.93 + 0.05 * sin(t * 1.9) + 0.02 * sin(t * 3.1 + 1.0))
