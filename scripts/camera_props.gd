# The instant camera, a thing you can be, in three colors (Dec 28): numbers and moves; its shapes are in camera_props_shapes.gd, all the
# rest in coffee_props_kit.gd (SETS), which is what the game asks. E takes a picture: the button, a click and a flash, and the motor
# pushes a print out of the slot. It comes up slowly, drops in front of the camera and is gone.
# The print is painted (coffee_props_shaders.gd PHOTO), one of PRINTS by the number of the press, which every game counts alike. Never what
# stands in front of the camera: that would show a hidden player, and draw the map a second time.
extends RefCounted

const SPECS := {
	"camera_red": ["Instant camera (red)", Vector3(0.465, 0.476, 0.342), ["Decorations", "Electronics"], false],
	"camera_teal": ["Instant camera (teal)", Vector3(0.465, 0.476, 0.342), ["Decorations", "Electronics"], false],
	"camera_black": ["Instant camera (black)", Vector3(0.465, 0.476, 0.342), ["Decorations", "Electronics"], false],
}
const SCALE := {}
const TIME := {"camera_red": 4.6, "camera_teal": 4.6, "camera_black": 4.6}
const VERBS := {"camera_red": "take a picture", "camera_teal": "take a picture", "camera_black": "take a picture"}
const TOGGLES := {}
const CLICK := 0.13                  # the shutter, in camera_snap (tools/sound_lab/camera_sounds.py)
const MOTOR := 0.50                  # ...and when the motor starts: camera_motor, 1.2 s
const _HEARD := [[0.0, "i_snap", -8.0], [MOTOR, "i_motor", -13.0]]
const SOUNDS := {"camera_red": _HEARD, "camera_teal": _HEARD, "camera_black": _HEARD}
const PRINTS := 5


static func shapes() -> GDScript:
	return load("res://scripts/camera_props_shapes.gd")


static func toggle(_id: String, _acts: Dictionary, _u: float) -> void:
	pass


static func pose(_id: String, acts: Dictionary, t: float) -> void:
	var K: GDScript = load("res://scripts/coffee_props_kit.gd")
	var S := shapes()
	# the button, the kick of the shutter, and the shiver of the motor
	K.move(acts, "Button", K.turned(Vector3.UP, 0.0, Vector3(0, -0.011 * K.there_and_back(t, 0.0, 0.10, 0.24, 0.42), 0)))
	var runs: float = K.there_and_back(t, MOTOR, MOTOR + 0.05, MOTOR + 1.08, MOTOR + 1.18)
	K.move(acts, "Body", K.turned(Vector3.RIGHT, 0.016 * K.ring(t, CLICK, 9.0, 11.0, 0.7), Vector3(0.0008 * runs * sin(t * 173.0), 0, 0)))
	K.move(acts, "Ring", K.turned(Vector3.UP, 0.42 * K.there_and_back(t, MOTOR, MOTOR + 0.3, MOTOR + 0.75, MOTOR + 1.1)))
	# the flash: up at once, gone in a quarter of a second
	var lit: float = smoothstep(CLICK - 0.02, CLICK + 0.015, t) * (1.0 - smoothstep(CLICK + 0.05, CLICK + 0.27, t))
	(acts["Flash"] as Node3D).visible = lit > 0.0
	K.fx(acts, "Flash", lit, "t", 0.0)
	# the print: out of the slot as fast as the motor turns, a picture little by little, down to the ground, and away
	var out := smoothstep(MOTOR + 0.05, MOTOR + 1.12, t)
	var pr: Node3D = acts["Print"]
	pr.visible = out > 0.0
	var pic: int = posmod(int((acts["Body"] as Node3D).get_meta("n", 1)) - 1, PRINTS)
	K.fx(acts, "Print", pic + 0.99 * smoothstep(MOTOR + 0.7, 3.0, t))
	var long: float = S.PRINT.y
	var falls := clampf((t - 3.05) / 0.26, 0.0, 1.0)
	var at: Vector3 = Vector3(0, 0, out * long * 0.93)
	var bends := 0.13 * out * out     # (held by its last edge, it hangs a little)
	var q := Transform3D(Basis(), Vector3(0, 0, -long * 0.5)) * Transform3D(Basis(Vector3.RIGHT, bends), at) * Transform3D(Basis(), Vector3(0, 0, long * 0.5))
	if falls > 0.0:
		var down := Transform3D(Basis(Vector3.UP, 0.16), Vector3(0.012, S.FLAT - S.SLOT.y, S.SLOT.z + long * 0.62 - S.REST.z))
		var tips := 0.45 * sin(PI * falls)
		q = Transform3D(q.basis.slerp(down.basis, falls) * Basis(Vector3.RIGHT, tips), Vector3(lerpf(q.origin.x, down.origin.x, falls),
				lerpf(q.origin.y, down.origin.y, falls * falls), lerpf(q.origin.z, down.origin.z, falls)))
		var under: float = absf(q.basis.x.y) * S.PRINT.x * 0.5 + absf(q.basis.z.y) * long * 0.5
		q.origin.y = maxf(q.origin.y, down.origin.y + under)   # (its front edge touches first, and the rest comes down after it)
	var gone := smoothstep(4.15, 4.55, t)
	if gone > 0.0:   # (picked up by nobody: it turns once, smaller and smaller)
		q = Transform3D(Basis(Vector3.UP, 0.16 + 2.6 * gone * gone) * Basis.from_scale(Vector3.ONE * maxf(1.0 - gone, 0.03)), q.origin + Vector3(0, 0.16 * gone, 0))
	K.move(acts, "Print", q)
