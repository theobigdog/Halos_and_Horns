# Writes scripts/building_owners.gd: which script makes each kind of building (hollow_buildings.gd reads it instead of loading and asking
# all of them). Run it after adding kinds; without that a new kind works all the same, only found the long way.
#   godot --headless -s res://tools/make_building_owners.gd            (-- --check: writes nothing, exit code 1 if it is out of date)
extends SceneTree

const OUT := "res://scripts/building_owners.gd"
# In the order hollow_buildings.gd asks (_other). A name alone: that script's own KINDS.
const LISTS := {"Plants": "PLANTS", "HolyLights": "HOLY_LIGHTS", "CloudHouses": "CLOUD_HOUSES", "Trees": "TREES", "RoadSigns": "SIGNS", "Curbs": "CURBS",
	"Hooks": "HOOKS", "Waterfall": "WATERFALLS", "Playground": "PLAYGROUND", "Rides": "RIDES", "Disco": "PARTY", "LogCabin": "LOGS", "SandPile": "SANDPILES"}
const ORDER := ["PowerTriggers", "Plants", "SmallThings", "HolyLights", "WaysideShrine", "CloudHouses", "HolyHouses", "PearlyCheckpoint", "HellGate",
	"GallowsStocks", "Hoops", "VolleyNet", "NetCourts", "NetGear", "HotTub", "Firepit", "Outhouse", "BoneBridge", "SwampPieces", "TreeOfLife", "SwingOak", "Trees", "RoadSigns", "Curbs", "Hooks",
	"Waterfall", "Playground", "Rides", "Disco", "LogCabin", "SandPile", "AshStone", "AcrePieces", "WinterPieces", "DayPieces", "NeonSigns", "WetStreet",
	"UndercroftPieces", "WellDonePieces", "MuseumPieces", "FunfairPieces", "OfficePieces", "HaloWorksPieces", "ChoirPieces", "LostPieces", "Blankets", "Stickers"]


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
	hb.use_owners = true
	return "# Written by tools/make_building_owners.gd: which building script makes each kind (\"\": hollow_buildings.gd itself), and which kinds Creative may resize.\nextends RefCounted\n\nconst OF := {\n%s\n}\n\nconst SCALABLE := {\n%s\n}\n" % ["\n".join(of), "\n".join(scalable)]
