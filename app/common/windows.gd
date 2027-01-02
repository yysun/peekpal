# Windows paths in Desktop metadata can use either separator or the extended
# drive prefix. Compare only local workspace names, never resolve chat input.
extends RefCounted
const Shell := preload("res://common/shell.gd")

static func matches(cwd: String, workspace: String) -> bool:
	var path := cwd.replace("\\","/").trim_prefix("//?/")
	if path.length() < 3 or path.substr(1,2) != ":/": return false
	return path.trim_suffix("/").nocasecmp_to(workspace.trim_suffix("/")) == 0

# Only consume a complete inventory. A failed scan could hide another account.
static func run(action: String, path: String, output := [], extra := "") -> bool:
	var helper := OS.get_environment("PEEKPAL_INVENTORY")
	var args := [action,Marshalls.utf8_to_base64(path)]
	if extra != "": args.append(Marshalls.utf8_to_base64(extra))
	return helper.is_absolute_path() and Shell.run(helper,args,output) == 0

static func list_logs(folder: String, flat: bool, projects := false):
	var action := "projects" if projects else ("claude" if flat else "codex")
	# Moving a log can interrupt the scanner after it has emitted some rows.
	# Repeat the entire ownership check once, discarding the partial result.
	for attempt in 2:
		var output := []
		if run(action, folder, output): return decode(folder, output[0])
		if attempt == 0: OS.delay_msec(15)
	return null

static func decode(folder: String, text: String):
	var files := []
	for line in text.replace("\r","").split("\n",false):
		var fields := line.split(" ")
		if fields.size() != 4 or not fields[1].is_valid_int() or not fields[2].is_valid_int(): return null
		var path := Marshalls.base64_to_utf8(fields[3])
		if not path.begins_with(folder + "/") or path.simplify_path() != path: return null
		var changed := fields[2].to_int() / 10000000.0 - 11644473600.0
		files.append({"path":path,"inode":fields[0],"size":fields[1].to_int(),"changed":changed,"stamp":fields.slice(0,3)})
	return files
