# A certificate identifies a computer. Service names hint at an address, never authority.
# Keep each v1 file independently readable, including the original Mac and its sidecars.
extends RefCounted
const Link := preload("res://common/iphone/link.gd")
var saved := {}
var active := ""
var manual := ""
var last := ""
var failed := {}
var browser: Callable
var nearby := {}
var next_poll := 0
var started := -1

func _init() -> void:
	if Engine.has_meta("peekpal_browse"): browser = Engine.get_meta("peekpal_browse")

func stop() -> void:
	if browser.is_valid() and started >= 0: browser.call("stop")
	started = -1
	next_poll = 0
	nearby.clear()

func poll(now: int) -> void:
	if not browser.is_valid() or now < next_poll: return
	if started >= 0 and now - started > 20000: stop()
	if started < 0: started = now
	next_poll = now + 350
	for key in failed.keys():
		if failed[key] <= now: failed.erase(key)
	var found = JSON.parse_string(browser.call("list"))
	nearby.clear()
	if not found is Dictionary: return
	for service in found:
		var parts: PackedStringArray = service.split("-")
		if service == "PeekPal" and found[service] is String and Link.local_ip(found[service]):
			nearby["legacy"] = {"ip":found[service],"platform":"Mac"}
			continue
		if parts.size() != 2 or parts[0] not in ["Windows","Mac"]: continue
		if parts[1].length() != 16 or not parts[1].is_valid_hex_number(false): continue
		if found[service] is String and Link.local_ip(found[service]):
			nearby[parts[1]] = {"ip":found[service], "platform":parts[0]}

# Only offer unsaved services. Updated Macs advertise a second name for old phones.
func choices(now: int) -> Dictionary:
	poll(now)
	var found := {}
	var known := {}
	for id in saved: known[id.left(16)] = true
	var modern := {}
	for prefix in nearby:
		if prefix == "legacy": continue
		var item: Dictionary = nearby[prefix]
		modern[item.ip] = true
		if prefix not in known:
			found[prefix] = {"ip":item.ip,"platform":item.platform,"label":item.platform + " " + prefix.left(6).to_upper()}
	if nearby.has("legacy") and not modern.has(nearby.legacy.ip):
		found.legacy = {"ip":nearby.legacy.ip,"platform":"Mac","label":"Mac · Older viewer"}
	return found

# Give a preferred service time to resolve. A stale hint yields to other saved hosts.
func target(now: int, fixed: bool) -> Dictionary:
	poll(now)
	var ids := saved.keys()
	if active in ids:
		ids.erase(active)
		ids.push_front(active)
	if fixed or manual != "" or now - started < 1600: ids = [active] if active in saved else []
	for id in ids:
		if saved[id].get("relay_only", false): continue
		var hint: Dictionary = nearby.get(id.left(16),{})
		if not hint.is_empty() and failed.get(id + hint.ip,0) <= now:
			return {"ip":hint.ip,"id":id}
		# A legacy Mac has no identity in its advertisement. Try the preferred
		# pin first, then let other Macs try the same address if that fails.
		if nearby.has("legacy") and now - started >= 1600:
			if saved[id].platform == "Mac" and failed.get(id + nearby.legacy.ip,0) <= now:
				return {"ip":nearby.legacy.ip,"id":id}
	return {}

func preferred() -> String:
	if manual in saved: return manual
	if last in saved: return last
	return "" if saved.is_empty() else saved.keys()[0]

func identity(id: String) -> String:
	return saved[id].platform + " " + id.left(6).to_upper()

func label(id: String) -> String:
	var name: String = saved[id].get("nickname","")
	return identity(id) if name == "" else name + " · " + identity(id)

func clean_name(value) -> String:
	return value.strip_escapes().strip_edges().left(24) if value is String else ""

func rename(id: String, value: String) -> bool:
	if not saved.has(id): return false
	var host: Dictionary = saved[id]
	var row := {"version":1,"key":host.key,"pem":host.pem,"platform":host.platform}
	var name := clean_name(value)
	if name != "": row.nickname = name
	if host.path == "" or not write(host.path,row): return false
	host.nickname = name
	return true

func read_file(path: String):
	var file := FileAccess.open(path, FileAccess.READ)
	if not file or file.get_length() > 8192: return null
	return JSON.parse_string(file.get_as_text())

func restore(base: String) -> void:
	saved.clear()
	var files := [base]
	var folder := base.get_base_dir()
	if DirAccess.dir_exists_absolute(folder):
		for file in DirAccess.get_files_at(folder):
			if file.begins_with(base.get_file() + ".host-") and file.length() == base.get_file().length() + 70:
				files.append(folder.path_join(file))
	for path in files:
		var row = read_file(path)
		if not row is Dictionary or row.get("version") != 1 or not row.get("pem") is String: continue
		if not row.get("key") is String or row.key.length() != 64 or not row.key.is_valid_hex_number(false): continue
		var cert := X509Certificate.new()
		if cert.load_from_string(row.pem) != OK or cert.save_to_string() != row.pem: continue
		var id: String = row.pem.sha256_text()
		if path != base and path != base + ".host-" + id: continue
		saved[id] = {"path":path, "nickname":clean_name(row.get("nickname")), "pem":row.pem, "key":row.key, "platform":"Windows" if row.get("platform") == "Windows" else "Mac"}
	var prefs = read_file(base + ".choice")
	manual = prefs.manual if prefs is Dictionary and saved.has(prefs.get("manual")) else ""
	last = prefs.last if prefs is Dictionary and saved.has(prefs.get("last")) else ""
	if prefs is Dictionary and prefs.get("relay_only") is Array:
		for id in prefs.relay_only:
			if id is String and id in saved: saved[id].relay_only = true
	active = preferred()

func write(path: String, data: Dictionary) -> bool:
	if DirAccess.make_dir_recursive_absolute(path.get_base_dir()) != OK: return false
	var file := FileAccess.open(path + ".new",FileAccess.WRITE)
	if not file: return false
	var written := file.store_string(JSON.stringify(data))
	file.flush()
	var ok := written and file.get_error() == OK
	file.close()
	if ok and DirAccess.rename_absolute(path + ".new",path) == OK: return true
	DirAccess.remove_absolute(path + ".new")
	return false

func remember(base: String, pem: String, key: String, platform: String) -> bool:
	var id := pem.sha256_text()
	var path := base
	if base != "" and FileAccess.file_exists(base): path += ".host-" + id
	if saved.has(id): return saved[id].key == key
	var row := {"version":1,"pem":pem,"key":key,"platform":platform}
	var ok := write(path,row) if base != "" else OS.get_name() != "iOS"
	row.path = path if ok else ""
	saved[id] = row
	active = id
	if manual != "": manual = id
	return ok

func preference(base: String) -> bool:
	if base == "": return true
	if saved.is_empty():
		return not FileAccess.file_exists(base+".choice") or DirAccess.remove_absolute(base+".choice") == OK
	var prefs := {"manual":manual,"last":last}
	var forced := saved.keys().filter(func(id): return saved[id].get("relay_only", false))
	if not forced.is_empty(): prefs.relay_only = forced
	return write(base+".choice",prefs)
