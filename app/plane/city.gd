# The map and flights share one destination. Read the system zone once per flight,
# and refresh when the user changes home or a paired Mac sends a new city.
extends RefCounted
const Shell := preload("res://common/shell.gd")
const Earth := preload("res://plane/earth.gd")
var settings: RefCounted
var given := [] # On the phone, the city supplied by the Mac.
var zone := "": # Tests can supply a time zone.
	set(value):
		zone = value
		reset()
var flying := false
var target := Vector3.ZERO
var label := ""
var resolved := false

func reset() -> void:
	resolved = false

func update(flying_home: bool) -> Vector3:
	if not resolved or flying_home and not flying:
		var place := given
		if place.is_empty() and OS.get_name() != "iOS":
			place = home(settings, zone)
		label = "" if place.is_empty() else place[0]
		target = Vector3.ZERO if place.is_empty() else Earth.spot(place[1], place[2])
		resolved = true
	flying = flying_home
	return target if flying_home else Vector3.ZERO

static func home(from: RefCounted, zone_name := "") -> Array:
	if from != null and from.read("home") == "city":
		var pick: String = from.read("city")
		if pick != "": return [pick.get_slice(",", 0), from.Cities.CITIES[pick][0], from.Cities.CITIES[pick][1]]
	return zone_city(system_zone() if zone_name == "" else zone_name)

static func valid(home) -> bool:
	return home is Array and home.size() == 3 and home[0] is String and home[0].length() in range(1,60) and (home[1] is float or home[1] is int) and absf(home[1]) <= 90 and (home[2] is float or home[2] is int) and absf(home[2]) <= 180

static func system_zone() -> String:
	if OS.get_name() == "Windows":
		var output := []
		if Shell.run(OS.get_environment("SystemRoot").path_join("System32/tzutil.exe"), ["/g"], output) != 0: return ""
		return output[0].strip_edges().trim_suffix("_dstoff")
	var folder := DirAccess.open("/etc")
	return folder.read_link("localtime").get_slice("zoneinfo/", 1) if folder != null else ""

# Name, latitude and longitude. Empty for a zone without a city, such as UTC.
static func zone_city(zone: String) -> Array:
	var windows: Dictionary = preload("res://plane/zones.gd").CITIES
	if windows.has(zone): return windows[zone]
	var found := table_city(zone)
	if not found.is_empty(): return found
	# An older name, such as Asia/Calcutta, links to the current one.
	for line in read("tzdata.zi"):
		if line.begins_with("L ") and line.ends_with(" " + zone): return table_city(line.get_slice(" ", 1))
	return []

# The system's own list has lines such as "CA +4339-07923 America/Toronto", with tabs between.
static func table_city(zone: String) -> Array:
	for line in read("zone.tab"):
		var fields := line.split("\t")
		if line.begins_with("#") or fields.size() < 3 or fields[2] != zone: continue
		var split := maxi(fields[1].rfind("+"), fields[1].rfind("-"))
		return [zone.get_file().replace("_", " "), degrees(fields[1].left(split), 2), degrees(fields[1].substr(split), 3)]
	return []

static func read(name: String) -> PackedStringArray:
	var path := "/usr/share/zoneinfo/" + name
	return FileAccess.get_file_as_string(path).split("\n") if FileAccess.file_exists(path) else PackedStringArray()

# Degrees and minutes after a sign. Seconds do not matter here.
static func degrees(text: String, digits: int) -> float:
	var size := text.substr(1, digits).to_float() + text.substr(1 + digits, 2).to_float() / 60.0
	return -size if text.begins_with("-") else size
