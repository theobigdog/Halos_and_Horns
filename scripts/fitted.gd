# The nodes of the pieces that are never stretched: scaled, such a piece is made again at the size it then has, by the script that builds it
# (its fit()). They are here together and not in those scripts, so that a finished piece (finished_pieces.gd) is put back without its own
# being read, some of them a second long. Each of those calls its own Fitted (a sticker's: Sticker).
extends RefCounted


class Any extends Node3D:
	@export var kind := ""            # (exported: a copy of the node knows them too)
	@export var look := 0
	@export var made_at := Vector3.ONE

	func _init() -> void:
		set_notify_local_transform(true)

	func _notification(what: int) -> void:
		if what == NOTIFICATION_LOCAL_TRANSFORM_CHANGED and kind != "" and not scale.is_equal_approx(made_at):
			_again()

	func _again() -> void:
		pass


class Volley extends Any:
	func _again() -> void:
		load("res://scripts/volley_net.gd").fit(self)


class NetCourts extends Any:
	func _again() -> void:
		load("res://scripts/net_courts.gd").fit(self)


class Choir extends Any:
	@export var color := ""   # (choir_colors.gd; "": as it comes)

	func _again() -> void:
		load("res://scripts/choir_pieces.gd").fit(self)


class Funfair extends Any:
	func _again() -> void:
		load("res://scripts/funfair_pieces.gd").fit(self)


class HaloWorks extends Any:
	func _again() -> void:
		load("res://scripts/halo_works_pieces.gd").fit(self)


class Lost extends Any:
	@export var color := ""   # (a sign's: choir_colors.gd)

	func _again() -> void:
		load("res://scripts/lost_pieces.gd").fit(self)


class Museum extends Any:
	func _again() -> void:
		load("res://scripts/museum_pieces.gd").fit(self)


class Office extends Any:
	func _again() -> void:
		load("res://scripts/office_pieces.gd").fit(self)


class WellDone extends Any:
	func _again() -> void:
		load("res://scripts/well_done_pieces.gd").fit(self)


class Sticker extends Any:
	@export var words := ""
	@export var color := ""
	@export var stamp := ""
	@export var picked := false

	func _again() -> void:
		load("res://scripts/sticker_props.gd").fit(self)
