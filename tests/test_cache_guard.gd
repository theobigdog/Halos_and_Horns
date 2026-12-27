# The pipeline cache file Godot saves too long (and then refuses at the next start) is cut to the size its own header
# gives; any other file is left alone (cache_guard.gd `mend`, Dec 20).
#   godot --headless -s res://tests/test_cache_guard.gd
extends SceneTree

const Guard = preload("res://scripts/cache_guard.gd")
const BgTasks = preload("res://scripts/bg_tasks.gd")
const Kept = preload("res://scripts/kept_shaders.gd")
const PATH := "user://guard_test.cache"

var failures := 0


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func _file(magic: int, says: int, holds: int) -> PackedByteArray:
	var f := FileAccess.open(PATH, FileAccess.WRITE)
	f.store_32(magic)
	f.store_32(says)
	while f.get_position() < Guard.HEADER:
		f.store_8(7)
	for i in holds:
		f.store_8(i % 251)
	f.close()
	return FileAccess.get_file_as_bytes(PATH)


func _initialize() -> void:
	var was := _file(Guard.MAGIC, 1000, 1300)
	check(Guard.mend(PATH), "300 bytes too long: mended")
	check(FileAccess.get_file_as_bytes(PATH) == was.slice(0, Guard.HEADER + 1000), "...to what the header says, the rest untouched")
	check(not Guard.mend(PATH), "...once")
	for e in [[Guard.MAGIC, 1000, 1000, "the right length"], [Guard.MAGIC, 1000, 700, "cut short"], [1, 1000, 1300, "some other file"], [Guard.MAGIC, 0, 300, "an empty one"]]:
		was = _file(e[0], e[1], e[2])
		check(not Guard.mend(PATH) and FileAccess.get_file_as_bytes(PATH) == was, "%s: left alone" % e[3])
	DirAccess.remove_absolute(PATH)
	check(not Guard.mend(PATH), "no file: nothing done")
	var t := Time.get_ticks_msec()
	while not Guard.drained() and Time.get_ticks_msec() - t < 5000:
		OS.delay_msec(1)
	check(Time.get_ticks_msec() - t < 5000, "an idle thread pool counts as drained")
	_kept()
	_shown()
	print("\n%s: %d failure(s)" % ["ALL PASSED" if failures == 0 else "FAILURES", failures])
	BgTasks.finish_all()   # (as main._exit_tree does: a task never waited for crashes the engine as it closes)
	quit(1 if failures else 0)


# Which sets this PC has shown all of (first_draw.gd): kept from start to start, forgotten with the pipelines.
func _shown() -> void:
	var FirstDraw := preload("res://scripts/first_draw.gd")
	var Graphics := preload("res://scripts/graphics.gd")
	FirstDraw.shown_file = "user://guard_test_sets.txt"
	FirstDraw.forget_shown()
	FirstDraw.fresh = false
	check(not FirstDraw.known("title"), "a set never shown is not known, though the last start left its pipelines")
	FirstDraw.now_known("title")
	FirstDraw.now_known("title")
	FirstDraw.now_known("map user://maps/a b.json")
	check(FirstDraw.known("title") and FirstDraw.known("map user://maps/a b.json") and not FirstDraw.known("map user://maps/c.json"), "one shown is, and no other")
	check(FirstDraw._shown().size() == 2, "...written down once")
	FirstDraw.fresh = true
	check(not FirstDraw.known("title"), "without the last start's pipelines none is")
	FirstDraw.fresh = false
	var was := Graphics.quality
	Graphics.quality = (was + 1) % 3
	check(not FirstDraw.known("title"), "...nor with other graphics settings")
	Graphics.quality = was
	FirstDraw.forget_shown()
	check(not FirstDraw.known("title"), "...nor once they are forgotten")


# One material of each kind is kept (kept_shaders.gd): never two for one shader, or they would pile up map after map.
func _kept() -> void:
	var plain := StandardMaterial3D.new()
	Kept.keep(plain)
	var had := Kept.count()
	var red := StandardMaterial3D.new()
	red.albedo_color = Color.RED
	red.roughness = 0.2
	red.albedo_texture = GradientTexture2D.new()
	Kept.keep(red)
	check(had == 1 and Kept.count() == had, "a plain material is kept, one of another color, shine and picture is the same kind")
	var kinds := {Kept.kind_of(plain): true}
	for change: Array in [["transparency", BaseMaterial3D.TRANSPARENCY_ALPHA], ["cull_mode", BaseMaterial3D.CULL_DISABLED], ["shading_mode", BaseMaterial3D.SHADING_MODE_UNSHADED],
			["emission_enabled", true], ["normal_enabled", true], ["vertex_color_use_as_albedo", true], ["uv1_triplanar", true], ["billboard_mode", BaseMaterial3D.BILLBOARD_ENABLED],
			["blend_mode", BaseMaterial3D.BLEND_MODE_ADD], ["texture_filter", BaseMaterial3D.TEXTURE_FILTER_NEAREST], ["no_depth_test", true], ["rim_enabled", true]]:
		var other := StandardMaterial3D.new()
		other.set(change[0], change[1])
		kinds[Kept.kind_of(other)] = true
	check(kinds.size() == 13, "...one that is seen through, lit from within and so on is another (%d of 13)" % kinds.size())
	var under := ShaderMaterial.new()
	under.shader = Shader.new()
	red.next_pass = under
	Kept.keep(red)
	check(Kept.count() == had + 1, "...and what is drawn over it is kept with it")
