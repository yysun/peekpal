# What was last picked in a menu, the "model" or the "view", or the "agent" that last started work. Only the agent is kept
# per project. host.gd and relay_access.gd use one file for all of them. See saved_file.gd.
extends "res://common/story_cache.gd"
var kind := ""

func _init(what: String, project: String, home: String, user: String) -> void:
	super(project, home, user, [])
	kind = what
	path = home.path_join("skills").path_join(kind + "-" + project.sha256_text() + ".json")

func remember(name: String, base_url := "") -> bool:
	var data := {"version":1,kind:name}
	if base_url != "": data.base_url = base_url
	return save(JSON.stringify(data))

func recall() -> String:
	return selection().get(kind,"")

# Read the server and the model in one snapshot. Older choices only contain a name.
func selection() -> Dictionary:
	if not path.is_absolute_path() or not FileAccess.file_exists(path): return {}
	if not private_path(path.get_base_dir(),true) or not private_path(path,false): return {}
	var file := FileAccess.open(path,FileAccess.READ)
	if not file or file.get_length() > 1024: return {}
	var parser := JSON.new()
	if parser.parse(file.get_as_text()) != OK or not parser.data is Dictionary or parser.data.get("version") != 1: return {}
	return parser.data if parser.data.get(kind) is String else {}
