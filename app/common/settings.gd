# What the user changed, for all projects on this computer. Keys, screen and views share this one object.
# The file holds only changed values, so an untouched setting follows a later default.
extends "res://common/story_cache.gd"
signal changed(key: String)
const Cities := preload("res://plane/cities.gd")
const Voices := preload("res://common/voices.gd")
# Up to 4.2.0 "voice_muted" also needed a project switch. Alone it does not say that the user wants to hear headlines.
const DEFAULTS := {"main":40, "music":100, "effects":100, "voice":100, "speaker":"kokoro", "voice_en":"", "voice_zh":"", "kokoro_en":"af_heart", "kokoro_zh":"zf_001", "qwen_fast":false, "qwen_en":"ryan", "qwen_zh":"vivian", "cosyvoice_en":"english", "cosyvoice_zh":"shanghai", "muted":false, "play_voice":false, "home":"zone", "city":"", "messages":"on", "labels":false, "events":true, "headline_language":"auto"}
const SPEAKERS := ["kokoro", "system", "qwen", "cosyvoice"]
const LANGUAGES := ["auto", "en", "zh"]
# Older versions can leave an inactive city saved. Only an explicit city choice overrides the zone.
const HOMES := ["zone", "city"]
var chosen := {} # Also names this version does not know, for a newer one that shares the file.
var unsaved := false
var failed := false
var wait := 0.0

func _init(home: String, user: String) -> void:
	super("", home, user, [])
	path = home.path_join("skills").path_join("settings.json")
	if not path.is_absolute_path() or not FileAccess.file_exists(path): return
	if not private_path(path.get_base_dir(),true) or not private_path(path,false): return
	var file := FileAccess.open(path,FileAccess.READ)
	if not file or file.get_length() > LIMIT: return
	var parser := JSON.new()
	if parser.parse(file.get_as_text()) != OK or not parser.data is Dictionary or parser.data.get("version") != 1: return
	chosen = parser.data
	chosen.erase("version")
	# The previous CosyVoice engine defaulted to Mandarin, often without storing the key.
	if chosen.get("speaker") == "cosyvoice3":
		chosen.speaker = "cosyvoice"
		chosen.cosyvoice_zh = chosen.get("cosyvoice3_zh", "mandarin")
	elif chosen.has("cosyvoice3_zh") and not chosen.has("cosyvoice_zh"):
		chosen.cosyvoice_zh = chosen.cosyvoice3_zh
	chosen.erase("cosyvoice3_zh")
	chosen.erase("cosyvoice3_en")

func valid_value(key: String, value) -> bool:
	match key:
		"main", "music", "effects", "voice": return (value is float or value is int) and value >= 0 and value <= 100
		"muted", "play_voice", "qwen_fast", "labels", "events": return value is bool
		"messages": return value is String and value in ["on", "echo", "off"]
		"voice_en", "voice_zh": return value is String and value.length() < 300
		"kokoro_en", "kokoro_zh", "qwen_en", "qwen_zh", "cosyvoice_en", "cosyvoice_zh": return value is String and Voices.of(key).has(value)
		"speaker": return value is String and value in SPEAKERS
		"headline_language": return value is String and value in LANGUAGES
		"home": return value is String and value in HOMES
		"city": return value is String and Cities.CITIES.has(value)
	return false

func read(key: String):
	var value = chosen.get(key)
	# A saved cue never gave permission to display or speak a request.
	if key == "messages" and value == "cue": return "off"
	if not valid_value(key, value): return DEFAULTS[key]
	return roundi(value) if DEFAULTS[key] is int else value

func write(key: String, value) -> void:
	if not valid_value(key, value) or read(key) == value: return
	chosen[key] = value
	later(key)

func later(key: String) -> void:
	unsaved = true
	wait = 0.6 # One save for a whole drag of a slider.
	changed.emit(key)

func reset() -> void:
	chosen.clear()
	later("")

func step(d: float) -> void:
	wait -= d
	if unsaved and wait <= 0.0: flush()

func flush() -> void:
	if not unsaved: return
	unsaved = false
	var before := failed
	failed = not save(JSON.stringify({"version":1}.merged(chosen)))
	if failed != before: changed.emit("failed")

# --- Sound. The keys and the screen come here, so they always agree. "muted" is the sound of this Mac. The voice has its own.

func set_main(value: int) -> void:
	var before: int = read("main")
	write("main", clampi(value, 0, 100))
	if value <= 0 or before == 0: write("muted", value <= 0) # Otherwise a muted Mac stays muted.

func set_muted(on: bool) -> void:
	if not on and read("main") == 0: write("main", 10)
	write("muted", on)

func gain(part: String) -> float:
	return 0.0 if read("muted") else read("main") * read(part) / 10000.0
