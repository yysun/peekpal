# Local model discovery and one asynchronous project story at a time.
extends Node
signal changed
signal discovered
const OLLAMA := "http://127.0.0.1:11434/v1"
const MAGNITUDE := "http://127.0.0.1:10100/inference/v1"
var base_url := OLLAMA
var api_key := "" # Only in this window. Never include it in a preference or an error.
var connection := 0
var discovery_error := ""
const DEFAULT := "gemma4:e4b"
const Story := preload("res://common/story.gd")
var story := Story.new()
var language := "auto":
	set(value):
		if language == value: return
		language = value
		story.language = value # From the next request on. The headline and topics stay.
var queue: Array[Dictionary] = []
var models: Array[String] = []
var discovering := false
var model := ""
var revision := 0
var restore_pending := false
var asked_at := 0 # When the story was asked for.
var by := {"turn":"","app":""} # Whose message the headline is about. Others may have spoken since. The server never gets this.
var pending: HTTPRequest
var writer := Thread.new()
var unsafe: RegEx:
	set(value):
		unsafe = value
		story.unsafe = value # Startup resumes the model without resetting the initial story.
var valid_name := RegEx.create_from_string("^[a-zA-Z0-9][a-zA-Z0-9_./:-]{0,383}\\z")

# Never resolve hostnames or accept a URL with credentials, a query or a fragment.
static func normalize(value: String) -> String:
	var url := value.strip_edges().trim_suffix("/")
	var match_url := RegEx.create_from_string(r"^http://(?:127\.0\.0\.1|localhost):([1-9][0-9]{0,4})((?:/[a-zA-Z0-9_-]+)*)\z").search(url)
	if not match_url or url.length() > 256 or int(match_url.get_string(1)) > 65535: return ""
	var port := match_url.get_string(1)
	var path := match_url.get_string(2)
	if path == "": path = "/v1"
	if port == "10100" and path == "/v1": return MAGNITUDE
	if port == "11434" and path == "/inference/v1": return OLLAMA
	if not path.ends_with("/v1"): return ""
	return "http://127.0.0.1:" + port + path

func configure(url: String, key: String) -> bool:
	if url == "" or url != normalize(url) or RegEx.create_from_string(r"[^!-~]").search(key): return false
	if url == base_url and key == api_key: return true
	connection += 1
	discovering = false
	discovery_error = ""
	base_url = url
	api_key = key
	models.clear()
	choose("")
	discovered.emit()
	return true

func fetch(route: String, data: Dictionary, http: HTTPRequest) -> Dictionary:
	http.max_redirects = 0
	http.timeout = 120.0 if route == "chat/completions" else 3.0
	http.body_size_limit = 32768 if route == "chat/completions" else 1048576
	add_child(http)
	var method := HTTPClient.METHOD_GET if data.is_empty() else HTTPClient.METHOD_POST
	var body := "" if data.is_empty() else JSON.stringify(data,"",false)
	var url := base_url + "/" + route
	if route in ["tags","show"]: url = OLLAMA.trim_suffix("/v1") + "/api/" + route
	var headers := PackedStringArray(["Content-Type: application/json"])
	if api_key != "": headers.append("Authorization: Bearer " + api_key)
	var current := connection
	if http.request(url, headers, method, body) != OK:
		http.queue_free()
		return {}
	var result = await http.request_completed
	http.queue_free()
	if current != connection: return {}
	if result[0] != HTTPRequest.RESULT_SUCCESS or result[1] != 200:
		if result[1] in [401,403]: discovery_error = "Access denied. Check the API key."
		return {}
	var parser := JSON.new()
	if parser.parse(result[3].get_string_from_utf8()) != OK or not parser.data is Dictionary: return {}
	return parser.data

func local(entry: Dictionary) -> bool:
	return not entry.has("remote_host") and not entry.has("remote_model") and entry.get("cloud", false) == false

func eligible(info: Dictionary) -> bool:
	return local(info) and info.get("capabilities") is Array and "completion" in info.capabilities and info.get("model_info") is Dictionary and not info.model_info.is_empty()

func valid_model(name: String) -> bool:
	return valid_name.search(name) != null and not name.to_lower().contains("cloud")

func resume_model(name: String) -> void:
	if not valid_model(name):
		print("narrator off")
		return
	model = name
	restore_pending = true
	print("narrator ", model)

func local_names(tags: Dictionary) -> Array[String]:
	var names: Array[String] = []
	if tags.get("models") is Array:
		for entry in tags.models:
			if not entry is Dictionary or not local(entry): continue
			var name = entry.get("name")
			if name is String and valid_model(name): names.append(name)
	return names

# Recheck the exact local ID before each update. Magnitude IDs can include an entire HF path.
func chat_models(reply: Dictionary) -> Dictionary:
	var found := {}
	if not reply.get("data") is Array: return found
	for item in reply.data:
		if not item is Dictionary or not local(item): continue
		var id = item.get("id")
		if not id is String or not valid_model(id) or id.to_lower().contains("embed"): continue
		var modes = item.get("architecture", {})
		if not modes is Dictionary: continue
		var outputs = modes.get("output_modalities", ["text"])
		if not outputs is Array or "text" not in outputs: continue
		var params = item.get("supported_parameters")
		if params != null and (not params is Array or not ("response_format" in params or "structured_outputs" in params)): continue
		found[id] = item
	return found

func discover() -> void:
	if discovering: return
	discovering = true
	discovery_error = ""
	var current := connection
	var found: Array[String] = []
	# Ollama's compatibility listing omits the local and completion capability checks.
	var native := base_url == OLLAMA
	var listing := await fetch("tags" if native else "models", {}, HTTPRequest.new())
	if current != connection: return
	if native:
		for name in local_names(listing):
			var info := await fetch("show", {"model":name}, HTTPRequest.new())
			if current != connection: return
			if eligible(info): found.append(name)
	else:
		found.assign(chat_models(listing).keys())
	if discovery_error == "" and not listing.get("models" if native else "data") is Array:
		discovery_error = "Cannot list models. Check the server and base URL."
	models = found
	discovering = false
	discovered.emit()

func choose(name: String) -> void:
	if name != "" and name not in models: return
	if model == name: return
	model = name
	print("narrator ", "off" if name.is_empty() else name)
	reset()
	restore_pending = name != ""
	changed.emit()

func restore(md: String, owners: Array) -> void:
	restore_pending = false
	if story.restore(md,owners):
		print("restored story ",story.streams.size()," workstreams")
		changed.emit()

func reset() -> void:
	revision += 1
	restore_pending = false
	asked_at = 0
	by = {"turn":"","app":""}
	if pending != null:
		pending.cancel_request()
		pending.queue_free()
		pending = null
	story = Story.new()
	story.unsafe = unsafe
	story.language = language
	queue.clear()

func generate(evidence: Dictionary) -> void:
	if model == "" or evidence.sessions.is_empty(): return
	queue.append(evidence)
	if pending != null: return
	var version := revision
	while version == revision and not queue.is_empty():
		await generate_one(queue.pop_front())

func generate_one(evidence: Dictionary) -> void:
	var version := revision
	var asked := Time.get_ticks_msec()
	# A remembered name has not yet passed local model discovery.
	if base_url == OLLAMA and model not in models:
		pending = HTTPRequest.new()
		var tags := await fetch("tags", {}, pending)
		if version != revision: return
		pending = null
		if model not in local_names(tags): return
	pending = HTTPRequest.new()
	var native := base_url == OLLAMA
	var info := await fetch("show" if native else "models", {"model":model} if native else {}, pending)
	if version != revision: return
	pending = null
	var payload := story.request(model,evidence)
	if native:
		if not eligible(info): return
		payload.keep_alive = "10m"
		payload.reasoning_effort = "none"
	else:
		var entry = chat_models(info).get(model)
		if entry == null: return
		var reasoning = entry.get("reasoning")
		if reasoning is Dictionary and reasoning.get("supported_efforts") is Array and "none" in reasoning.supported_efforts:
			payload.reasoning_effort = "none"
	if model not in models: models.append(model)
	print("story input ", evidence.sessions.size(), " sessions")
	if payload.messages[0].content.is_empty(): return
	pending = HTTPRequest.new()
	var answer := await fetch("chat/completions", payload, pending)
	if version != revision: return
	pending = null
	var choices = answer.get("choices")
	if not choices is Array or choices.is_empty() or not choices[0] is Dictionary: return
	var message = choices[0].get("message")
	if not message is Dictionary or not message.get("content") is String: return
	var parsed := JSON.new()
	var reply: Dictionary = parsed.data if parsed.parse(message.content) == OK and parsed.data is Dictionary else {}
	var open: Array = evidence.sessions.filter(func(s): return s.has("asks"))
	if story.merge(reply, "" if open.is_empty() else open[0].asks):
		asked_at = asked
		by = evidence.get("by", {"turn":"","app":""})
		if evidence.has("cache"):
			var points := story.streams.duplicate(true)
			for point in points:
				for key in point: point[key] = Story.redact(point[key],evidence.owners)
			var data := JSON.stringify({"version":1,"headline":Story.redact(story.headline,evidence.owners),"workstreams":points})
			finish_write()
			if writer.start(evidence.cache.save.bind(data)) != OK: push_warning("Could not save the local story.")
		print("local story ", story.streams.size(), " workstreams")
		changed.emit()
	else: print("headline rejected: invalid or unsafe response")

func finish_write() -> void:
	if writer.is_started() and not writer.wait_to_finish():
		push_warning("Could not save the local story.")

func _exit_tree() -> void:
	finish_write()
