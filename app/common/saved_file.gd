# The iPhone pairing, the relay, the headline source and the view apply to every project. Each file is still named after
# the folder it was first saved in, as in 5.0.0, and Keychain accounts depend on that name. So use the one saved last.
extends RefCounted

# Newest first. A name settles equal times, as they are whole seconds.
static func all(kind: String, home: String) -> Array:
	var folder := home.path_join("skills")
	if not folder.is_absolute_path() or not DirAccess.dir_exists_absolute(folder): return []
	var named := RegEx.create_from_string("^" + kind + "-[0-9a-f]{64}\\.json$")
	var files := []
	for name in DirAccess.get_files_at(folder):
		if named.search(name): files.append([FileAccess.get_modified_time(folder.path_join(name)),folder.path_join(name)])
	files.sort()
	files.reverse()
	return files.map(func(file): return file[1])

static func path(kind: String, home: String) -> String:
	var files := all(kind,home)
	# Forgetting a relay once meant one folder only. Anything else ends the choice, even a file that cannot be read.
	for file in files:
		if kind != "relay" or not blank(file,kind): return file
	return files[0] if not files.is_empty() else home.path_join("skills").path_join(kind + "-" + "mac".sha256_text() + ".json")

static func blank(file: String, kind: String) -> bool:
	return FileAccess.get_file_as_string(file) == JSON.stringify({"version":1,kind:""})
