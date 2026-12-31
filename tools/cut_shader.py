#!/usr/bin/env python3
"""Takes what this game never uses out of Godot's own big shader, in a Godot program: the one that makes our shaders and the one our game is made from.

    python3 tools/cut_shader.py <program> [<program> ...]          (changes the files; a second time changes nothing)

Why: every look in the game is a copy of that shader (5,200 lines) with some lines of ours in it. The graphics card's driver makes machine code of each,
about 2,800 pieces for a big map, and that is most of what a new player waits for at a first visit. A seventh of the text is for things we don't have:
Godot's three kinds of global light, area lamps, shadows that get softer with distance, reflections found in the picture. It is all in there, switched off,
and the driver works through it every time: without it a quarter less work for the driver, files 8 % smaller, a frame 5 % quicker, every pixel the same.
(Tried too and not worth it: room for 2 suns instead of 8, loops the driver may not unroll, no reflection probes.)
How: the shader's text lies readable in the program. Whole blocks are taken out of it, the rest moves up, and it ends earlier: nothing else in the file
moves. Nothing that is drawn can look different, as long as the game really has none of what is in CUTS (tests/test_cut_shader.gd looks for that).
A new Godot has another text: this stops then, and every cut has to be looked at again. (Godot is under the MIT license: changing it is allowed.)
"""
import hashlib
import sys

GODOT = "4.7.2"
BEGIN = b"bool sc_use_forward_gi()"      # in both texts, the one for points and the one for pixels
SUMS = {"vertex": "d66c7275522eb7d7", "fragment": "6a571119cae076fa"}      # of the texts as they come (sha256, the first 16)
FIRST = "#version 450\n"                  # nothing may stand before this line...
MARK = "#define HH_CUT 1\n"               # ...and this one after it says that it was cut

ON = "bool(instances.data[instance_index].flags & INSTANCE_FLAGS_"
# What goes: [what it is, how its block begins]. The block goes to its last brace; what stands behind an `else` stays.
CUTS = [
	["global light (SDFGI)", "if (sc_use_forward_gi() && " + ON + "USE_SDFGI)) {"],
	["global light (VoxelGI)", "if (sc_use_forward_gi() && " + ON + "USE_VOXEL_GI)) {"],
	["global light (what those two leave in the picture)", "if (!sc_use_forward_gi() && " + ON + "USE_GI_BUFFERS)) {"],
	["area lamps", "if (sc_cluster_has_area_light()) {"],
	["lamps with a size: their light", "if (sc_use_light_soft_shadows() && omni_lights.data[idx].size > 0.0) {"],
	["lamps with a size: their shadow", "if (sc_use_light_soft_shadows() && omni_lights.data[idx].soft_shadow_size > 0.0) {"],
	["spots with a size: their light", "if (sc_use_light_soft_shadows() && spot_lights.data[idx].size > 0.0) {"],
	["spots with a size: their shadow", "if (sc_use_light_soft_shadows() && spot_lights.data[idx].soft_shadow_size > 0.0) {"],
	["a sun with a size", "if (sc_use_directional_soft_shadows() && directional_lights.data[i].softshadow_angle > 0) {"],
	["a sun's shadows blended where they meet", "if (directional_lights.data[i].blend_splits) {"],
	["pictures thrown by spots (lamps have them: the disco balls)", "if (sc_use_light_projector() && spot_lights.data[idx].projector_rect != vec4(0.0)) {"],
	["reflections found in the picture (SSR)", "if (bool(implementation_data.ss_effects_flags & SCREEN_SPACE_EFFECTS_FLAGS_USE_SSR)) {"],
	["bumps of decals", "if (decals.data[decal_index].normal_rect != vec4(0.0)) {"],
	["shine of decals", "if (decals.data[decal_index].orm_rect != vec4(0.0)) {"],
]
# ...and what is said in other words: [what it is, in which text, as it was, as it is]
SAID = [
	["a sun with a size", "fragment", "sc_use_directional_soft_shadows() ? directional_lights.data[i].size : 0.0", "0.0"],
	["flat crowds (MultiMesh in 2D)", "vertex", "return ((sc_packed_1() >> 1) & 1U) != 0;", "return false;"],
]


def block(text, head):
	if text.count(head) != 1:
		raise SystemExit("there %d times, not once: %s" % (text.count(head), head))
	a = text.index(head)
	depth = 0
	for i in range(a + len(head) - 1, len(text)):
		depth += (text[i] == "{") - (text[i] == "}")
		if depth == 0:
			break
	rest = text[i + 1:]
	if rest.startswith(" else {"):
		rest = rest[6:]
	elif rest.lstrip().startswith("else"):
		raise SystemExit("an else that is not known: " + head)
	return text[:a] + rest


def cut(kind, text):
	if kind == "fragment":
		for what, head in CUTS:
			was = len(text)
			text = block(text, head)
			print("  %6d letters  %s" % (was - len(text), what))
	for what, where, old, new in SAID:
		if where == kind:
			if text.count(old) != 1:
				raise SystemExit("there %d times, not once: %s" % (text.count(old), old))
			text = text.replace(old, new)
	return text


def program(path):
	with open(path, "rb") as f:
		data = bytearray(f.read())
	found = []
	at = data.find(BEGIN)
	while at >= 0:
		a, b = data.rfind(b"\0", 0, at) + 1, data.find(b"\0", at)
		found.append((a, b))
		at = data.find(BEGIN, b)
	if len(found) != 2:
		raise SystemExit("%s: Godot's shader is there %d times, not twice" % (path, len(found)))
	done = 0
	for a, b in found:
		text = data[a:b].decode()
		if FIRST + MARK in text:
			done += 1
			continue
		kind = "fragment" if "light_process_omni(" in text else "vertex"
		if hashlib.sha256(data[a:b]).hexdigest()[:16] != SUMS[kind]:
			raise SystemExit("%s: not the shader of Godot %s (%s). Look at every cut again." % (path, GODOT, kind))
		new = cut(kind, text).replace(FIRST, FIRST + MARK, 1).encode()
		if len(new) > b - a:
			raise SystemExit("longer than before?")
		data[a:b] = new + b"\0" * (b - a - len(new))
		print("%s, for %s: %d letters, now %d" % (path, "points" if kind == "vertex" else "pixels", len(text), len(new)))
	if done == 2:
		print("%s: was cut before" % path)
		return
	if done:
		raise SystemExit("%s: half of it was cut before" % path)
	with open(path, "r+b") as f:
		f.write(data)


if __name__ == "__main__":
	if len(sys.argv) < 2:
		raise SystemExit(__doc__)
	for p in sys.argv[1:]:
		program(p)
