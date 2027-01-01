# The few numbers and short lists that the menu wants out of large scripts a start doesn't read before it (they are read behind it: prop_kits.gd). Each
# stands here and nowhere else: the script it belongs to takes it from here too.
# (No class_name: use it through `const Facts = preload("res://scripts/menu_facts.gd")`.)
extends RefCounted

const PORT := 7777            # net_game.gd DEFAULT_PORT
const NEXT_SECS := 30         # ...NEXT_SECS: the next round starts by itself after so long
const STANDS := 50.0          # knock.gd: degrees, the steepest ground that anything, and anybody, stays on
const SETS_TAB := 6           # wardrobe.gd: the saved looks
