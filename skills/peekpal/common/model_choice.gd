# The model last picked in the menu, kept per project. Picking one here must not send another project's chats to it.
extends "res://common/story_cache.gd"

func _init(project: String, home: String, user: String) -> void:
	super(project, home, user, [])
	path = home.path_join("skills").path_join("model-" + project.sha256_text() + ".json")

func remember(name: String) -> bool:
	return save(JSON.stringify({"version":1,"model":name}))

# Empty means No Ollama, or nothing picked yet. Discovery still checks that the model is local.
func recall() -> String:
	if not path.is_absolute_path() or not FileAccess.file_exists(path): return ""
	if not private_path(path.get_base_dir(),true) or not private_path(path,false): return ""
	var file := FileAccess.open(path,FileAccess.READ)
	if not file or file.get_length() > 1024: return ""
	var parser := JSON.new()
	if parser.parse(file.get_as_text()) != OK or not parser.data is Dictionary or parser.data.get("version") != 1: return ""
	return parser.data.model if parser.data.get("model") is String else ""
