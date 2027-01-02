# Reads headlines with an optional local voice server, or with the voice of the system.
extends Node
# A live line, as a local server makes it, for the iPhone. It stops with every cancel, as the phone runs behind.
signal live_requested(text: String, session: int)
signal line_started(rate: int)
signal line_sound(bytes: PackedByteArray)
signal line_ended
signal line_stopped
const Cache := preload("res://common/story_cache.gd")
const Served := preload("res://common/served_voice.gd")
const Voices := preload("res://common/voices.gd")
const SAMPLES := {"en":"This is how headlines will sound.", "zh":"标题读出来是这样的。"}
var kokoro := Served.new("kokoro")
var qwen := Served.new("qwen")
var cosyvoice := Served.new("cosyvoice")
var servers := {"kokoro":kokoro, "qwen":qwen, "cosyvoice":cosyvoice}
var system := false
var wanted := "kokoro" # From the settings. Another one steps in when it is missing.
var tts: Object = DisplayServer
var voices := [] # The system takes a moment to list them, so ask once.
# Voice ids from the settings. The system has "voice_en" and "voice_zh". Empty means the best one installed.
var picked := {"voice_en":"", "voice_zh":"", "kokoro_en":"", "kokoro_zh":"", "qwen_en":"", "qwen_zh":"", "cosyvoice_en":"english", "cosyvoice_zh":"shanghai"}
var line := 0 # Numbers the lines given to the system. A cancelled line may report its end late.
var saying := 0 # The line the system reads now.
var spent := 0.0
var last := ""
var rotations := {} # One in-memory rotation per engine and language. Qwen is bilingual.
var active_chats := func(): return []
var live := false # Not a replay and not a sample.
var held := false
var level := 1.0 # From the settings.
var muted := false # On this Mac.
var elsewhere := func(_text): return false # Only for a matching live headline.
var han := RegEx.create_from_string(r"\p{Han}")

func _ready() -> void:
	for one in servers.values():
		add_child(one)
		one.line_started.connect(func(rate):
			if not live: return
			# An earlier desktop finish could send voice.stop before a
			# paired phone drains the line. Check listeners at first PCM.
			if one == qwen and not qwen.windows and elsewhere.call(last):
				qwen.fast_line = false
			line_started.emit(rate))
		one.line_sound.connect(func(bytes): if live: line_sound.emit(bytes))
		one.line_ended.connect(func(): if live: line_ended.emit())
		one.line_stopped.connect(func(): line_stopped.emit())

func configure(client: Node) -> void:
	var own := Cache.new(client.project, client.store_home, client.uid, [])
	for one in servers.values(): one.look(client.uid, own)
	system = tts.has_feature(DisplayServer.FEATURE_TEXT_TO_SPEECH)
	if engine() == "": return
	if system:
		for event in [DisplayServer.TTS_UTTERANCE_ENDED, DisplayServer.TTS_UTTERANCE_CANCELED]:
			tts.tts_set_utterance_callback(event, done)
	# Loading Qwen takes seconds, so do not leave it to the first headline. Following a turn to another project opens a
	# new window. Connecting now also keeps the server of the last one.
	if engine() == "qwen" and listening(): qwen.open()

func engine() -> String:
	for one in [wanted, "kokoro", "system", "qwen", "cosyvoice"]:
		if one == "system":
			if system: return one
		elif servers[one].available: return one
	return ""

func set_wanted(value: String) -> void:
	var before := engine()
	wanted = value
	if engine() == before: return
	cancel()
	for one in servers.values():
		if one.on: one.close()

func done(id: int) -> void:
	if id == saying: saying = 0

# The system keeps the volume a line started with.
func set_level(value: float) -> void:
	level = value
	for one in servers.values(): one.set_level(0.0 if muted else level)

func set_muted(on: bool) -> void:
	muted = on
	set_level(level)
	release_if_idle()

func listening() -> bool:
	return not muted and level > 0.0

func heard(now: bool, text: String) -> bool:
	return listening() or (now and engine() in servers and elsewhere.call(text))

# A phone can disconnect or the last browser request can expire during a line.
func release_if_idle() -> void:
	if listening(): return
	hush()
	if not servers.values().any(func(one): return one.on) or heard(live, last): return
	last = ""
	live = false
	for one in servers.values():
		if one.on: one.close()

# A replay waits for this. It is heard on this Mac only.
func busy() -> bool:
	return listening() and (saying > 0 or servers.values().any(func(one): return one.saying > 0))

# A muted desktop still plays the shared line at zero volume for remote listeners.
func reading(local_only := false) -> bool:
	if not live and not local_only: return false
	if saying > 0: return true
	var voice := served()
	# Loading and acknowledged queue waits have their own deadlines in Served.
	return voice != null and voice.saying > 0 and (not voice.loaded or voice.phase != 0 or voice.complete or voice.spent < 12.0)

func hold(value: bool) -> void:
	held = value
	for one in servers.values(): one.hold(value)
	if saying > 0:
		if value: tts.tts_pause()
		else: tts.tts_resume()

func cancel() -> void:
	held = false
	live = false
	last = ""
	hush()
	for one in servers.values(): one.cancel()

func hush() -> void:
	if saying == 0: return
	saying = 0
	tts.tts_stop()

func prefer(option: String, value: String) -> void:
	if picked[option] == value: return
	picked[option] = value
	var pool := "qwen" if option.begins_with("qwen_") else option
	if rotations.has(pool):
		var options := choices(option)
		rotations[pool].options = options
		rotations[pool].preferred = options.keys().front() if not options.is_empty() else ""

# Owners are ordered by last speech, oldest first. A voice without an owner has
# never been used. An idle chat keeps its recording until the voice is reclaimed.
func speaker(session: int, language: String) -> String:
	var option := key(language)
	# CosyVoice has one speaker. A dialect is a choice for all chats, never a rotation.
	if engine() == "cosyvoice": return picked[option]
	var pool := "qwen" if engine() == "qwen" else option
	if session == 0 or not rotations.has(pool):
		var available := choices(option)
		if available.is_empty(): return ""
		if session == 0: return available.values().front()
		rotations[pool] = {"options":available, "owners":{}, "preferred":""}
	var rotation: Dictionary = rotations[pool]
	var owners: Dictionary = rotation.owners
	var chosen := ""
	for person in owners:
		if owners[person].has(session):
			chosen = person
			break
	if chosen == "":
		if rotation.options.is_empty(): return ""
		var active: Array = active_chats.call()
		chosen = next_speaker(rotation, active)
		rotation.preferred = ""
		if not owners.has(chosen): owners[chosen] = {}
		for other in owners[chosen].keys():
			if other not in active: owners[chosen].erase(other)
		owners[chosen][session] = rotation.options[chosen]
	# Move the speaker to the back on every line, including repeat visits.
	var assignments: Dictionary = owners[chosen]
	owners.erase(chosen)
	owners[chosen] = assignments
	return assignments[session]

func next_speaker(rotation: Dictionary, active: Array) -> String:
	var owners: Dictionary = rotation.owners
	for person in rotation.options:
		if not owners.has(person): return person
	var eligible := owners.keys().filter(func(person): return rotation.options.has(person))
	var idle := []
	for person in eligible:
		if not owners[person].keys().any(func(chat): return chat in active):
			idle.append(person)
	var candidates := idle if not idle.is_empty() else eligible
	if rotation.preferred in candidates and rotation.preferred != owners.keys().back():
		return rotation.preferred
	return candidates.front()

func speak(text: String, now := false, session := 0) -> void:
	if engine() == "" or text.is_empty(): return
	# Each queued chat message is delivered once, even if the wording repeats.
	if not now and text == last and session == 0: return
	cancel()
	if not heard(now, text):
		if now: live_requested.emit(text, session)
		return
	read_line(text, now, session)

func read_line(text: String, now: bool, session: int) -> void:
	var language := "zh" if han.search(text) else "en"
	var voice := speaker(session, language)
	if voice == "":
		push_warning("The system has no voice for this language: " + language)
		return
	live = now
	last = text
	if engine() == "system":
		speak_system(text, voice)
		return
	served().speak(text, language, voice)
	if now: live_requested.emit(text, session)

func served() -> Served:
	return servers.get(engine())

# The setting that holds the voice of the one who reads now.
func key(language: String) -> String:
	return ("voice" if engine() == "system" else engine()) + "_" + language

static func cantonese(locale: String) -> bool:
	var parts := locale.to_lower().replace("_", "-").split("-")
	return "yue" in parts or ("zh" in parts and ("hk" in parts or "mo" in parts))

# Keep explicitly selectable Cantonese voices in the menu, after all Mandarin voices.
func installed(language: String) -> Array:
	if voices.is_empty() and system: voices = tts.tts_get_voices()
	var found := []
	for v in voices:
		if not v.language.to_lower().begins_with(language) or v.id.begins_with("com.apple.speech.synthesis."): continue
		var rank := 2
		if v.id.contains(".premium."): rank = 0
		elif v.id.contains(".enhanced."): rank = 1
		elif v.id.contains(".eloquence."): rank = 3
		if cantonese(v.language): rank += 4
		found.append([rank, found.size(), v])
	found.sort() # The position keeps the order of the system within a rank.
	return found.map(func(one): return one[2])

# Speaker name to recording ID. Different qualities of the same System voice
# share one place in the rotation.
func choices(option: String) -> Dictionary:
	var wish: String = picked[option]
	var by_name := {}
	if not option.begins_with("voice_"):
		var all := Voices.of(option)
		if all.has(wish): by_name[wish] = wish
		for id in all: by_name[id] = id
		return by_name
	var installed_voices := installed(option.right(2))
	for v in installed_voices:
		if v.id == wish: by_name[v.name] = v.id
	for v in installed_voices:
		if not cantonese(v.language) and not by_name.has(v.name): by_name[v.name] = v.id
	return by_name

# Voice samples belong to this viewer only.
func sample(language: String) -> void:
	if not listening(): return
	cancel()
	if engine() == "system": speak(SAMPLES[language])
	elif engine() != "":
		var voice: String = picked[key(language)]
		var example: String = "代码改好啦，侬看一看。" if engine() == "cosyvoice" and voice == "shanghai" else SAMPLES[language]
		served().speak(example, language, voice)

func speak_system(text: String, voice: String) -> void:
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
