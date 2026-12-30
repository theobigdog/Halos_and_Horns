# Ceiling lamps for the two everyday styles, beside the heavenly and hellish chandeliers: holy_lights.gd's KINDS list them, and it makes,
# lights and sizes them like its own (one small steady OmniLight, a soft fill on the fixture). This file only shapes them. They hang:
# their top is the ceiling mount, the origin is the bottom middle.
#   chandelier_wheel    medieval: a wagon wheel on chains, candles on its rim
#   ceiling_enamel      contemporary: an enamelled steel shade on a cord
#   ceiling_globes      contemporary: five glass globes hanging from a brass plate
extends RefCounted

const FT = preload("res://scripts/fountains.gd")
const FlameFX = preload("res://scripts/flame_fx.gd")
const WS = preload("res://scripts/wall_sconces.gd")

const KINDS := {
	"chandelier_wheel": "Medieval chandelier (wagon wheel, candles)",
	"ceiling_enamel": "Contemporary ceiling lamp (enamel shade)",
	"ceiling_globes": "Contemporary ceiling lamp (glass globes)",
}
const BUCKETS := []   # (drawn by material() here)


static func has(kind: String) -> bool:
	return KINDS.has(kind)


static func material(_bucket: String) -> Material:
	return null


# Fill Kit k; returns the light: [where, colour, energy, range, the fill's reach].
static func build(_kind: String, k) -> Array:
	var s: SurfaceTool = k.st("satin")
	k.lathe(s, [[0.0, 0.0, WS.BLACK], [0.2, 0.0, null, true], [0.05, 0.3, null, true], [0.0, 0.3]], 36, Vector3.ZERO)
	return [Vector3(0, -0.05, 0), WS.WARM, 1.0, 6.0, 1.5]
