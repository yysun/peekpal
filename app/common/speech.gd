# Reads headlines with an optional local Kokoro or Qwen installation, or with the voice of the system.
extends Node
# A live line, as Kokoro or Qwen makes it, for the iPhone. It stops with every cancel, as the phone runs behind.
signal live_requested(text: String)
signal line_started(rate: int)
signal line_sound(bytes: PackedByteArray)
signal line_ended
signal line_stopped
const Cache := preload("res://common/story_cache.gd")
const Served := preload("res://common/served_voice.gd")
const SAMPLES := {"en":"This is how headlines will sound.", "zh":"标题读出来是这样的。"}
var kokoro := Served.new("kokoro")
var qwen := Served.new("qwen")
var system := false
var wanted := "kokoro" # From the settings. Another one steps in when it is missing.
var tts: Object = DisplayServer
var voices := [] # The system takes a moment to list them, so ask once.
# Voice ids from the settings. The system has "voice_en" and "voice_zh". Empty means the best one installed.
var picked := {"voice_en":"", "voice_zh":"", "kokoro_en":"", "kokoro_zh":"", "qwen_en":"", "qwen_zh":""}
var line := 0 # Numbers the lines given to the system. A cancelled line may report its end late.
var saying := 0 # The line the system reads now.
var spent := 0.0
var last := ""
var live := false # Not a replay and not a sample.
var held := false
var level := 1.0 # From the settings.
var muted := false # On this Mac.
var elsewhere := func(_text): return false # Only for a matching live headline.
var han := RegEx.create_from_string(r"\p{Han}")

func _ready() -> void:
	for one in [kokoro, qwen]:
		add_child(one)
		one.line_started.connect(func(rate): if live: line_started.emit(rate))
		one.line_sound.connect(func(bytes): if live: line_sound.emit(bytes))
		one.line_ended.connect(func(): if live: line_ended.emit())
		one.line_stopped.connect(func(): line_stopped.emit())

func configure(client: Node) -> void:
	var own := Cache.new(client.project, client.store_home, client.uid, [])
	for one in [kokoro, qwen]: one.look(client.uid, own)
	system = tts.has_feature(DisplayServer.FEATURE_TEXT_TO_SPEECH)
	if engine() == "": return
	if system:
		for event in [DisplayServer.TTS_UTTERANCE_ENDED, DisplayServer.TTS_UTTERANCE_CANCELED]:
			tts.tts_set_utterance_callback(event, done)
	# Loading Qwen takes seconds, so do not leave it to the first headline. Following a turn to another project opens a
	# new window. Connecting now also keeps the server of the last one.
	if engine() == "qwen" and listening(): qwen.open()

# Who reads now: "kokoro", "system", "qwen" or, with none of them, "".
func engine() -> String:
	var here := {"kokoro":kokoro.available, "system":system, "qwen":qwen.available}
	for one in [wanted, "kokoro", "system", "qwen"]:
		if here[one]: return one
	return ""

func set_wanted(value: String) -> void:
	var before := engine()
	wanted = value
	if engine() == before: return
	cancel()
	for one in [kokoro, qwen]:
		if one.on: one.close()

func done(id: int) -> void:
	if id == saying: saying = 0

# The system keeps the volume a line started with.
func set_level(value: float) -> void:
	level = value
	for one in [kokoro, qwen]: one.set_level(0.0 if muted else level)

func set_muted(on: bool) -> void:
	muted = on
	set_level(level)
	release_if_idle()

func listening() -> bool:
	return not muted and level > 0.0

func heard(now: bool, text: String) -> bool:
	return listening() or (now and engine() in ["kokoro", "qwen"] and elsewhere.call(text))

# A phone can disconnect or the last browser request can expire during a line.
func release_if_idle() -> void:
	if listening(): return
	hush()
	if not (kokoro.on or qwen.on) or heard(live, last): return
	last = ""
	live = false
	for one in [kokoro, qwen]:
		if one.on: one.close()

# A replay waits for this. It is heard on this Mac only.
func busy() -> bool:
	return listening() and (saying > 0 or kokoro.saying > 0 or qwen.saying > 0)

# Whether the headline on screen is still being read here. A voice that gives no sound holds nothing up for long.
func reading() -> bool:
	return live and busy() and (saying > 0 or served().complete or served().spent < 12.0)

func hold(value: bool) -> void:
	held = value
	for one in [kokoro, qwen]: one.hold(value)
	if saying > 0:
		if value: tts.tts_pause()
		else: tts.tts_resume()

func cancel() -> void:
	held = false
	live = false
	last = ""
	hush()
	for one in [kokoro, qwen]: one.cancel()

func hush() -> void:
	if saying == 0: return
	saying = 0
	tts.tts_stop()

func speak(text: String, now := false) -> void:
	if engine() == "" or text.is_empty() or text == last: return
	cancel()
	if not heard(now, text):
		if now: live_requested.emit(text)
		return
	var language := "zh" if han.search(text) else "en"
	live = now
	if engine() == "system":
		speak_system(text, language)
		return
	last = text
	served().speak(text, language, picked[key(language)])
	if now: live_requested.emit(text)

func served() -> Served:
	return kokoro if engine() == "kokoro" else qwen

# The setting that holds the voice of the one who reads now.
func key(language: String) -> String:
	return ("voice" if engine() == "system" else engine()) + "_" + language

# The installed voices of a language, the best first. The old macOS voices are mostly jokes, such as Bells and Boing.
func installed(language: String) -> Array:
	if voices.is_empty() and system: voices = tts.tts_get_voices()
	var found := []
	for v in voices:
		if not v.language.to_lower().begins_with(language) or v.id.begins_with("com.apple.speech.synthesis."): continue
		var rank := 2
		if v.id.contains(".premium."): rank = 0
		elif v.id.contains(".enhanced."): rank = 1
		elif v.id.contains(".eloquence."): rank = 3
		found.append([rank, found.size(), v])
	found.sort() # The position keeps the order of the system within a rank.
	return found.map(func(one): return one[2])

# A picked voice may have been removed since.
func voice_for(language: String) -> String:
	var all := installed(language)
	var wish: String = picked["voice_" + language]
	if all.any(func(v): return v.id == wish): return wish
	return "" if all.is_empty() else all[0].id

# Voice samples belong to this viewer only.
func sample(language: String) -> void:
	if not listening(): return
	cancel()
	if engine() == "system": speak_system(SAMPLES[language], language)
	elif engine() != "": served().speak(SAMPLES[language], language, picked[key(language)])

func speak_system(text: String, language: String) -> void:
	var voice := voice_for(language)
	if voice == "":
		push_warning("The system has no voice for this language: " + language)
		return
	last = text
	line += 1
	saying = line
	spent = 0.0
	tts.tts_speak(text, voice, roundi(level * 100), 1.0, 1.0, line, true)

func _process(delta: float) -> void:
	release_if_idle()
	if saying == 0 or held: return
	spent += delta
	if spent > 60.0: # Its end was never reported. Do not hold up a replay.
		cancel()
		push_warning("The system voice timed out.")

func _exit_tree() -> void:
	hush()
