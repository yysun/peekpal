# Connects to `peekpal serve`: same loopback host, bearer key file and SSE frames as `peekpal watch`.
extends Node
signal story(markdown: String)
signal active(turns: Array)
signal activity(event: String, data: Dictionary)
signal connected(up: bool)
signal history(data: Dictionary) # Empty when the server could not answer.
var project := ""
var port := 4321
var http: HTTPClient
var buf := PackedByteArray()
var up := false
var asked := false
var retry := 0.0
var key := ""
var past: HTTPClient # A second connection, so live never waits for history.
var since := ""
var past_buf := PackedByteArray()
var past_sent := false
var patience := 0.0
var tries := 0
var pause := 0.0

func key_path() -> String:
	var out := []
	OS.execute("/usr/bin/id", ["-u"], out)
	var suffix := "" if port == 4321 else "-%d" % port
	return OS.get_environment("TMPDIR").path_join("peekpal-%s-%s%s.key" % [out[0].strip_edges(), project.sha256_text(), suffix])

func drop() -> void:
	if up: connected.emit(false)
	up = false; http = null; past = null; retry = 1.0

func ask(from: String) -> void:
	since = from; patience = 180.0; tries = 0; open_history()

func open_history() -> void:
	past_buf.clear(); past_sent = false; pause = 0.0
	past = HTTPClient.new(); past.connect_to_host("127.0.0.1", port)

# A new connection is sometimes refused for a moment even though live is fine. Asking again is harmless.
func failed() -> void:
	tries += 1
	if tries < 6: pause = 0.3 * tries
	else: answer({})

func answer(data: Dictionary) -> void:
	if data.is_empty(): print("HISTORY FAILED status %d, code %d, %d bytes" % [past.get_status(), past.get_response_code(), past_buf.size()])
	past = null; history.emit(data)

func poll_history(d: float) -> void:
	patience -= d
	if pause > 0.0:
		pause -= d
		if pause <= 0.0: open_history()
		return
	past.poll()
	match past.get_status():
		HTTPClient.STATUS_CONNECTED:
			if not past_sent:
				past_sent = true
				past.request(HTTPClient.METHOD_GET, "/history?since=" + since.uri_encode(), ["Authorization: Bearer " + key])
			else:
				var data = JSON.parse_string(past_buf.get_string_from_utf8()) if past.get_response_code() == 200 else null
				answer(data if data is Dictionary else {})
		HTTPClient.STATUS_BODY:
			while true:
				var c := past.read_response_body_chunk()
				if c.is_empty(): break
				past_buf.append_array(c)
		HTTPClient.STATUS_CONNECTING, HTTPClient.STATUS_REQUESTING, HTTPClient.STATUS_RESOLVING:
			if patience < 0.0: answer({})
		_: failed()

func _process(d: float) -> void:
	if past != null: poll_history(d)
	if http == null:
		retry -= d
		if retry > 0: return
		var p := key_path()
		key = FileAccess.get_file_as_string(p) if FileAccess.file_exists(p) else ""
		if key.length() != 64: retry = 1.0; return
		http = HTTPClient.new(); asked = false; buf.clear()
		http.connect_to_host("127.0.0.1", port)
	http.poll()
	match http.get_status():
		HTTPClient.STATUS_CONNECTED:
			if asked: drop(); return
			asked = true
			http.request(HTTPClient.METHOD_GET, "/stories", ["Authorization: Bearer " + key])
		HTTPClient.STATUS_BODY:
			if http.get_response_code() != 200: drop(); return
			if not up: up = true; connected.emit(true)
			while http != null:
				var c := http.read_response_body_chunk()
				if c.is_empty(): break
				buf.append_array(c)
			parse()
		HTTPClient.STATUS_CONNECTING, HTTPClient.STATUS_REQUESTING, HTTPClient.STATUS_RESOLVING: pass
		_: drop()

func parse() -> void:
	# Split on bytes so a multi-byte character cut by a chunk boundary survives.
	var i := 0
	while i + 1 < buf.size():
		if buf[i] == 10 and buf[i + 1] == 10:
			var frame := buf.slice(0, i).get_string_from_utf8()
			buf = buf.slice(i + 2); i = 0
			var event := ""
			for l in frame.split("\n"):
				if l.begins_with("event: "): event = l.substr(7)
				if l.begins_with("data: "):
					var data = JSON.parse_string(l.substr(6))
					if data is Dictionary:
						var s = data.get("story", data)
						if s is Dictionary and s.get("markdown") is String: story.emit(s.markdown)
						if event == "snapshot": active.emit(data.get("active", []))
						elif event != "story.updated": activity.emit(event, data)
		else: i += 1
