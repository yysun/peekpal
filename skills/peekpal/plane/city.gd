# One permission-controlled fix per idle period or flight home. Never put coordinates in arguments or logs.
extends RefCounted
var idle := false
var request := {}
var target := Vector3.ZERO
var label := HERE
var zone := "" # Set by tests. Empty reads that of the system.
var settings: RefCounted # What the user picked as home. None in a view on its own.
var given := [] # On the iPhone: the home that the Mac sent, as name, latitude and longitude.
var tried := false # The time zone is read once per flight.
const HERE := "Your city"
const Shell := preload("res://common/shell.gd")
const Earth := preload("res://plane/earth.gd")

static func destination(text: String) -> Vector3:
	var parts := text.strip_edges().split(" ")
	if parts.size() != 2 or not parts[0].is_valid_float() or not parts[1].is_valid_float(): return Vector3.ZERO
	var lat := parts[0].to_float()
	var lon := parts[1].to_float()
	if absf(lat) > 90 or absf(lon) > 180: return Vector3.ZERO
	return Earth.spot(lat, lon)

func update(resting: bool) -> Vector3:
	if resting != idle:
		idle = resting
		target = Vector3.ZERO
		label = HERE
		tried = false
		if not idle:
			cancel()
		elif not given.is_empty():
			label = given[0]
			target = Earth.spot(given[1], given[2])
		elif choice() == "city":
			var pick: String = settings.read("city")
			label = pick.get_slice(",", 0)
			target = Earth.spot(settings.Cities.CITIES[pick][0], settings.Cities.CITIES[pick][1])
		elif choice() == "auto" and DisplayServer.get_name() != "headless":
			var name := "city.exe" if OS.get_name() == "Windows" else "PeekPal.app/Contents/MacOS/PeekPal"
			var path := ProjectSettings.globalize_path("res://location/" + name)
			if FileAccess.file_exists(path): request = Shell.start(path)
	if not request.is_empty() and not OS.is_process_running(request.pid):
		if OS.get_process_exit_code(request.pid) == 0:
			target = destination(request.stdio.get_line())
		request.clear()
	if idle and target == Vector3.ZERO and request.is_empty() and not tried:
		tried = true
		use_zone(system_zone() if zone == "" else zone)
	return target

# A city that was never picked, or is gone from the list, counts as automatic.
func choice() -> String:
	if settings == null: return "auto"
	var home: String = settings.read("home")
	return "auto" if home == "city" and settings.read("city") == "" else home

# Another home was chosen. The next update looks again, also during a flight.
func reset() -> void:
	cancel()
	idle = false

# The home to tell the iPhone, which cannot read its own time zone: the city that was picked, or that of the time zone.
# Never where this computer is.
static func to_tell(from: RefCounted) -> Array:
	var pick: String = from.read("city")
	if from.read("home") == "city" and pick != "": return [pick.get_slice(",", 0), from.Cities.CITIES[pick][0], from.Cities.CITIES[pick][1]]
	return zone_city(system_zone())

static func valid(home) -> bool:
	return home is Array and home.size() == 3 and home[0] is String and home[0].length() in range(1,60) and (home[1] is float or home[1] is int) and absf(home[1]) <= 90 and (home[2] is float or home[2] is int) and absf(home[2]) <= 180

# Without a fix, the main city of the system's time zone. It needs no permission and no network.
func use_zone(from: String) -> void:
	var found := zone_city(from)
	if found.is_empty(): return
	label = found[0]
	target = Earth.spot(found[1], found[2])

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

func waiting() -> bool: return target == Vector3.ZERO and not request.is_empty()

# The last fix failed. Let the next update ask again.
func retry() -> void:
	if target == Vector3.ZERO and request.is_empty(): idle = false

func cancel() -> void:
	if not request.is_empty() and OS.is_process_running(request.pid): OS.kill(request.pid)
	request.clear()
