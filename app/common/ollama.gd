# Local model discovery and one asynchronous project story at a time.
extends Node
signal changed
signal discovered
const API := "http://127.0.0.1:11434/api/"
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
var by := {"turn":"","app":""} # Whose message the headline is about. Others may have spoken since. Ollama never gets this.
var pending: HTTPRequest
var writer := Thread.new()
var unsafe: RegEx:
	set(value):
		unsafe = value
		story.unsafe = value # Startup resumes the model without resetting the initial story.
var valid_name := RegEx.create_from_string("^[a-zA-Z0-9][a-zA-Z0-9_./:-]{0,127}$")

func fetch(route: String, data: Dictionary, http: HTTPRequest) -> Dictionary:
	http.max_redirects = 0
	http.timeout = 120.0 if route == "chat" else 3.0
	http.body_size_limit = 32768 if route == "chat" else 1048576
	add_child(http)
	var method := HTTPClient.METHOD_GET if data.is_empty() else HTTPClient.METHOD_POST
	var body := "" if data.is_empty() else JSON.stringify(data,"",false)
	if http.request(API + route, ["Content-Type: application/json"], method, body) != OK:
		http.queue_free()
		return {}
	var result = await http.request_completed
	http.queue_free()
	if result[0] != HTTPRequest.RESULT_SUCCESS or result[1] != 200: return {}
	var parser := JSON.new()
	if parser.parse(result[3].get_string_from_utf8()) != OK or not parser.data is Dictionary: return {}
	return parser.data

func local(entry: Dictionary) -> bool:
	return not entry.has("remote_host") and not entry.has("remote_model") and not entry.get("cloud", false)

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

func discover() -> void:
	if discovering: return
	discovering = true
	var tags := await fetch("tags", {}, HTTPRequest.new())
	var found: Array[String] = []
	for name in local_names(tags):
		var info := await fetch("show", {"model":name}, HTTPRequest.new())
		if eligible(info): found.append(name)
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
	if model not in models:
		pending = HTTPRequest.new()
		var tags := await fetch("tags", {}, pending)
		if version != revision: return
		pending = null
		if model not in local_names(tags): return
	pending = HTTPRequest.new()
	var info := await fetch("show", {"model":model}, pending)
	if version != revision: return
	pending = null
	if not eligible(info): return
	if model not in models: models.append(model)
	var payload := story.request(model,evidence)
	print("story input ", evidence.sessions.size(), " sessions")
	if payload.messages[0].content.is_empty(): return
	pending = HTTPRequest.new()
	var answer := await fetch("chat", payload, pending)
	if version != revision: return
	pending = null
	var message = answer.get("message")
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
