# The materials of finish2_b12.gd by name, which makes them: its own `_mats`, the very same. In a script of their own, because one of them
# changes with the dark (b_croom, the rooms behind the cloud houses' panes: cloud_houses_night.gd), so a finished piece that has it
# (finished_pieces.gd) must find the one everybody uses, without that big script being read.
extends RefCounted

static var _mats := {}
