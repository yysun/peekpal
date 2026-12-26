# One latest story per physical project and verified Codex account/user pair. Without one, the pair is empty.
extends RefCounted
const Win := preload("res://common/windows.gd")
const Shell := preload("res://common/shell.gd")
const Story := preload("res://common/story.gd")
const LIMIT := 65536
var path: String
var uid: String

func _init(project: String, home: String, user: String, owners: Array) -> void:
	uid = user
	var key := JSON.stringify([project,owners]).sha256_text()
	path = home.path_join("skills").path_join(key + ".json")

# macOS stat inspects the link itself. Never read a link or a shared file.
func private_path(name: String, directory: bool) -> bool:
	if OS.get_name() == "Windows": return Win.run("directory" if directory else "file",name)
	var out := []
	if Shell.run("/usr/bin/stat", ["-f","%u %l %Op",name], out) != 0: return false
	var fields: PackedStringArray = out[0].strip_edges().split(" ")
	if fields.size() != 3 or fields[0] != uid or not fields[2].ends_with("00"): return false
	if directory: return fields[2].begins_with("4")
	return fields[2].begins_with("100") and fields[1] == "1"

func read_story() -> String:
	if not path.is_absolute_path() or not FileAccess.file_exists(path): return ""
	if not private_path(path.get_base_dir(),true) or not private_path(path,false): return ""
	var file := FileAccess.open(path,FileAccess.READ)
	if not file or file.get_length() > LIMIT: return ""
	var parser := JSON.new()
	if parser.parse(file.get_as_text()) != OK or not parser.data is Dictionary: return ""
	var data: Dictionary = parser.data
	if data.get("version") != 1 or not valid(data,"headline"): return ""
	var points = data.get("workstreams")
	if not points is Array or points.size() > 4: return ""
	for point in points:
		if not point is Dictionary or not valid(point,"name") or not valid(point,"changed") or not valid(point,"open",true): return ""
	# Older v1 stories can also contain a project description. Ignore it.
	return Story.markdown(data.headline,points)

func valid(data: Dictionary, key: String, optional := false) -> bool:
	var value = data.get(key)
	return value is String and (optional or not value.strip_edges().is_empty()) and not value.contains("\n") and not value.contains("\r")

func save(data: String) -> bool:
	var folder := path.get_base_dir()
	if not path.is_absolute_path() or data.to_utf8_buffer().size() > LIMIT: return false
	var out := []
	var temp: String
	if OS.get_name() == "Windows":
		if FileAccess.file_exists(path) and not private_path(path,false): return false
		if not Win.run("mkdir",folder,out) or out[0].is_empty(): return false
		temp = folder.path_join(out[0])
	else:
		if not DirAccess.dir_exists_absolute(folder):
			if Shell.run("/bin/mkdir", ["-m","700","-p",folder]) != 0: return false
		if not private_path(folder,true): return false
		if FileAccess.file_exists(path) and not private_path(path,false): return false
		if Shell.run("/usr/bin/mktemp", [path + ".XXXXXXXX"], out) != 0: return false
		temp = out[0].trim_suffix("\n")
	var file := FileAccess.open(temp,FileAccess.WRITE)
	if file:
		var written := file.store_string(data)
		file.flush()
		var ok := written and file.get_error() == OK
		file.close()
		if ok:
			if OS.get_name() == "Windows":
				if Win.run("replace",path,[],temp): return true
			elif DirAccess.rename_absolute(temp,path) == OK: return true
	DirAccess.remove_absolute(temp)
	return false
