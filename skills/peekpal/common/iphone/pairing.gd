# One opt-in workspace. Use the same private directory, ownership and atomic replacement checks as stories.
extends "res://common/story_cache.gd"

func _init(project: String, home: String, user: String) -> void:
	super(project,home,user,[])
	path = home.path_join("skills").path_join("iphone-" + project.sha256_text() + ".json")

func load_pair() -> Dictionary:
	if not FileAccess.file_exists(path): return {}
	if not private_path(path.get_base_dir(),true) or not private_path(path,false): return {"error":true}
	var file := FileAccess.open(path,FileAccess.READ)
	if not file or file.get_length() > LIMIT: return {"error":true}
	var parser := JSON.new()
	if parser.parse(file.get_as_text()) != OK or not parser.data is Dictionary: return {"error":true}
	var d: Dictionary = parser.data
	if d.get("version") != 1 or not d.get("enabled") is bool: return {"error":true}
	if not d.get("key") is String or not d.get("cert") is String or not d.get("verifier") is String: return {"error":true}
	if d.verifier.length() != 64 or not d.verifier.is_valid_hex_number(): return {"error":true}
	return d

func remember(enabled: bool, key: CryptoKey, pem: String, verifier: String) -> bool:
	return save(JSON.stringify({"version":1,"enabled":enabled,"key":key.save_to_string(),"cert":pem,"verifier":verifier}))

func forget() -> bool:
	if not FileAccess.file_exists(path): return true
	return private_path(path.get_base_dir(),true) and private_path(path,false) and DirAccess.remove_absolute(path) == OK
