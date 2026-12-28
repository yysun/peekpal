# One opt-in pairing for the Mac. It covers every project the window shows. Use the same private directory, ownership and atomic replacement checks as stories.
extends "res://common/story_cache.gd"

const SavedFile := preload("res://common/saved_file.gd")
var revision := ""
var home := ""

# Another window can stop or revoke sharing. Never restore a stale copy.
func current() -> bool:
	if not FileAccess.file_exists(path): return revision == ""
	if revision == "": return false
	var file := FileAccess.open(path,FileAccess.READ)
	return file != null and file.get_length() <= LIMIT and file.get_as_text().sha256_text() == revision

func _init(folder: String, user: String) -> void:
	super("",folder,user,[])
	home = folder
	path = SavedFile.path("iphone",home)

func load_pair() -> Dictionary:
	if not FileAccess.file_exists(path): return {}
	if not private_path(path.get_base_dir(),true) or not private_path(path,false): return {"error":true}
	var file := FileAccess.open(path,FileAccess.READ)
	if not file or file.get_length() > LIMIT: return {"error":true}
	var parser := JSON.new()
	var raw := file.get_as_text()
	revision = raw.sha256_text()
	if parser.parse(raw) != OK or not parser.data is Dictionary: return {"error":true}
	var d: Dictionary = parser.data
	if d.get("version") != 1 or not d.get("enabled") is bool: return {"error":true}
	if not d.get("key") is String or not d.get("cert") is String or not d.get("verifier") is String: return {"error":true}
	if d.verifier.length() != 64 or not d.verifier.is_valid_hex_number(): return {"error":true}
	return d

func remember(enabled: bool, key: CryptoKey, pem: String, verifier: String) -> bool:
	var raw := JSON.stringify({"version":1,"enabled":enabled,"key":key.save_to_string(),"cert":pem,"verifier":verifier})
	if not current() or not save(raw): return false
	revision = raw.sha256_text()
	return true

func forget() -> bool:
	# Pairings of older folders go too. The one in use goes last, so a failure cannot bring an older one back.
	var complete := true
	var files := SavedFile.all("iphone",home)
	if path in files:
		files.erase(path)
		files.append(path)
	for file in files:
		# A file that fails the checks is never used either. It must not keep the one in use.
		if not private_path(file.get_base_dir(),true) or not private_path(file,false): complete = false
		elif DirAccess.remove_absolute(file) != OK: return false
	path = SavedFile.path("iphone",home)
	revision = ""
	return complete
