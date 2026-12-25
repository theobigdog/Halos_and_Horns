# The Vacuum Orb's sounds (vortex.gd plays them), all four finished files (sfx.gd).
extends RefCounted

const Sfx = preload("res://scripts/sfx.gd")


# The moment the orb bursts open into a vortex (plays once).
static func open() -> AudioStream:
	return Sfx.file("vacuum_open")


# The vortex sucking (LOOPS while it lasts; vortex.gd can raise its pitch/volume as it tightens).
static func suck_loop() -> AudioStream:
	return Sfx.file("vacuum_suck")


# A demon is caught in it (LOOPS while one is; layered over suck_loop, drastically different).
static func caught_loop() -> AudioStream:
	return Sfx.file("vacuum_caught")


# The vortex collapsing at the end (plays once).
static func close() -> AudioStream:
	return Sfx.file("vacuum_close")
