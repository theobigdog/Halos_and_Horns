# Writes scripts/building_owners.gd: which script makes each kind of building (hollow_buildings.gd reads it instead of loading and asking
# all of them), and how many looks and styles each has (map_data.gd clean goes by that). Run it after adding a kind, a LOOK or a STYLE: a new kind works
# without it, only found the long way, but a new look or style that isn't in the table is set back to the last known one as a map is loaded or saved.
# tests/test_building_owners.gd says so, and the release build runs it by itself.
#   godot --headless -s res://tools/make_building_owners.gd            (-- --check: writes nothing, exit code 1 if it is out of date)
extends SceneTree

const OUT := "res://scripts/building_owners.gd"
# In the order hollow_buildings.gd asks (_other). A name alone: that script's own KINDS.
const LISTS := {"Plants": "PLANTS", "HolyLights": "HOLY_LIGHTS", "CloudHouses": "CLOUD_HOUSES", "Trees": "TREES", "RoadSigns": "SIGNS", "Curbs": "CURBS",
	"Hooks": "HOOKS", "Waterfall": "WATERFALLS", "Playground": "PLAYGROUND", "Rides": "RIDES", "Disco": "PARTY", "LogCabin": "LOGS", "SandPile": "SANDPILES"}
const ORDER := ["PowerTriggers", "Plants", "SmallThings", "HolyLights", "WaysideShrine", "CloudHouses", "HolyHouses", "PearlyCheckpoint", "HellGate",
	"GallowsStocks", "Hoops", "VolleyNet", "NetCourts", "NetGear", "HotTub", "Firepit", "Outhouse", "BoneBridge", "SwampPieces", "TreeOfLife", "SwingOak", "Trees", "RoadSigns", "Curbs", "Hooks",
	"Waterfall", "Playground", "Rides", "Disco", "LogCabin", "SandPile", "AshStone", "AcrePieces", "WinterPieces", "DayPieces", "NeonSigns", "WetStreet",
	"UndercroftPieces", "AcreHeights", "WellDonePieces", "MuseumPieces", "FunfairPieces", "OfficePieces", "HaloWorksPieces", "ChoirPieces", "LostPieces", "Blankets", "Stickers", "SkyPieces"]


func _initialize() -> void:
	var text := made()
	if "--check" in OS.get_cmdline_user_args():
		var same := FileAccess.get_file_as_string(OUT).replace("\r", "") == text
		print("[owners] scripts/building_owners.gd is %s" % ("up to date" if same else "out of date: run tools/make_building_owners.gd"))
		quit(0 if same else 1)
		return
	if text.count("\n") < 300:
		print("[owners] hollow_buildings.gd did not load: nothing written")
		quit(1)
		return
	var f := FileAccess.open(OUT, FileAccess.WRITE)
	f.store_string(text)
	f.close()
	print("[owners] written")
	quit()


static func owner(hb: GDScript, kind: String) -> String:
	for o: String in ORDER:
		var part: GDScript = hb.get(o)
		var its: bool = kind in hb.get_script_constant_map()[LISTS[o]] if LISTS.has(o) else (part.has(kind) if o == "DayPieces" else kind in part.KINDS)
		if its:
			return "DanceFloor" if kind == "dance_floor" else o
	return ""


static func made() -> String:
	var hb: GDScript = load("res://scripts/hollow_buildings.gd")
	hb.use_owners = false
	var of := PackedStringArray()
	var scalable := PackedStringArray()
	for kind: String in hb.KINDS:
		of.append("\t\"%s\": \"%s\"," % [kind, owner(hb, kind)])
		if hb.scalable(kind):
			scalable.append("\t\"%s\": true," % kind)
	# How many looks (hollow_buildings.gd count_looks) and styles (models.gd count_styles) there are, for whoever reads a map
	var looks := PackedStringArray()
	for kind: String in hb.KINDS:
		var n: int = hb.count_looks(kind)
		if n >= 0:
			looks.append("\t\"%s\": %d," % [kind, n])
	var models: GDScript = load("res://scripts/models.gd")
	var styles := PackedStringArray()
	for id: String in models.ids():
		var n: int = models.styles(id).size()
		if n > 0 or id.begins_with("city/") and models.Refined.has(id):
			styles.append("\t\"%s\": %d," % [id, n])
	hb.use_owners = true
	return "# Written by tools/make_building_owners.gd: which building script makes each kind (\"\": hollow_buildings.gd itself), and which kinds Creative may resize.\nextends RefCounted\n\nconst OF := {\n%s\n}\n\nconst SCALABLE := {\n%s\n}\n\n# (how many looks and styles there are, for whoever reads a map: map_data.gd)\nconst LOOKS := {\n%s\n}\n\nconst STYLES := {\n%s\n}\n" % ["\n".join(of), "\n".join(scalable), "\n".join(looks), "\n".join(styles)]
