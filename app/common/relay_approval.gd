# One Settings attempt. Never send activity or a previous credential to a new origin.
# Node uses an operator-approved digest. Both Sites paths verify the same writer guard.
extends HTTPRequest
const Address := preload("res://common/relay_address.gd")
const Access := preload("res://common/relay_access.gd")
const Sites := preload("res://common/sites.gd")
const Shell := preload("res://common/shell.gd")

signal progress(message: String, instruction: String)
signal finished(secret: String, problem: String)

var reader: Node
var access: Access
var url := ""
var candidate := ""
var code := ""
var deadline := 0
var due := 0
var writer := ""
var checking_writer := false
var tries := 0
var sent := []
var ticket: Access.WindowsSecret
var response: Access.WindowsSecret

func begin(client: Node, origin: String, service_token := "") -> void:
	reader = client
	access = Access.new(reader)
	url = origin
	max_redirects = 0
	timeout = 5.0
	body_size_limit = 512
	request_completed.connect(completed)
	deadline = Time.get_ticks_msec() + 300000
	if service_token != "":
		if not Address.sites(url) or not Access.suitable(url,service_token):
			finished.emit("","Invalid private Site or service access.")
			return
		candidate = service_token
		verify_site()
	elif Address.sites(url):
		code = Crypto.new().generate_random_bytes(8).hex_encode()
		if OS.get_name() == "Windows":
			ticket = access.request_slot(reader.project,url,code)
			response = access.request_slot(reader.project,url,code,true)
			if ticket.apply("store",str(int(Time.get_unix_time_from_system()) + 300)) != "OK":
				finished.emit("","Could not save a private request. Check account permissions.")
				return
		progress.emit("Keep Settings open. Send this request to Codex on this computer within five minutes.",
			"Set up my private PeekPal Site " + url + " for this computer from this workspace. Request " + code + ". Follow web/relay/SITES.md in yysun/peekpal.")
	else:
		candidate = Crypto.new().generate_random_bytes(32).hex_encode()
		progress.emit("Requesting approval…","")
		post("/api/publisher/request",[],candidate.sha256_text())

func clear_request() -> void:
	if ticket == null: return
	ticket.apply("erase")
	response.apply("erase")
	ticket = null
	response = null

func _exit_tree() -> void:
	clear_request()

func cancel() -> void:
	clear_request()
	deadline = 0
	candidate = ""
	writer = ""
	cancel_request()
	queue_free()

func valid() -> bool:
	if deadline == 0: return false
	if Time.get_ticks_msec() >= deadline:
		finished.emit("","Approval expired. Choose Connect to try again.")
		return false
	if not is_instance_valid(reader):
		finished.emit("","The window changed. Choose Connect to try again.")
		return false
	return true

func _process(_delta: float) -> void:
	if not valid() or Time.get_ticks_msec() < due: return
	if tries > 0:
		post(sent[0],sent[1],sent[2])
		return
	due = Time.get_ticks_msec() + 1500
	if Address.sites(url):
		handoff()
	else:
		post("/api/publisher/claim",["Authorization: Bearer " + candidate],"")

func handoff() -> void:
	if ticket != null:
		if not FileAccess.file_exists(response.path): return
		candidate = response.apply("get")
		clear_request()
		if not Access.suitable(url,candidate): candidate = ""
		verify_site()
		return
	var folder: String = reader.store_home.path_join("plane-web")
	if not DirAccess.dir_exists_absolute(folder): return
	var key: String = (code + reader.project).sha256_text()
	if not (key.left(16) + ".sock" in DirAccess.get_files_at(folder)): return
	var cache := Sites.new()
	if not cache.read_cache(reader,key):
		cache.free()
		return
	Shell.run("/usr/bin/git",["credential-cache","--socket",cache.socket,"exit"])
	if cache.origin() == url and Access.suitable(url,cache.token): candidate = cache.token
	cache.free()
	verify_site()

func verify_site() -> void:
	writer = access.keychain("get","publisher " + url)
	if candidate == "" or writer.length() != 64 or not writer.is_valid_hex_number():
		finished.emit("","Site setup did not match. Ask Codex to check the workspace and Site.")
		return
	probe_site()

# The existing guarded Worker refuses an absent writer (403), then rejects
# this deliberately empty packet (400) with the right writer. Neither can write.
func probe_site() -> void:
	var headers := ["OAI-Sites-Authorization: Bearer " + candidate,"Content-Type: application/json"]
	if checking_writer: headers.append("X-PeekPal-Publisher: " + writer)
	post("/api/flight",headers,"{}")

func post(path: String, headers: Array, body: String) -> void:
	due = deadline
	sent = [path,headers,body]
	if request(url + path,headers,HTTPClient.METHOD_POST,body) != OK:
		finished.emit("","Cannot reach this relay. Check the HTTPS address.")

func completed(result: int, status: int, _headers: PackedStringArray, data: PackedByteArray) -> void:
	if not valid(): return
	# A failed connection sent nothing. Only the empty Site probes are safe
	# to repeat if a connection dropped after sending. Never retry a denial.
	var interrupted := status == 0 and Address.sites(url) and result in [RESULT_CONNECTION_ERROR, RESULT_NO_RESPONSE, RESULT_TIMEOUT]
	if tries < 3 and (result == RESULT_CANT_CONNECT or interrupted):
		tries += 1
		due = Time.get_ticks_msec() + 150 * tries
		return
	tries = 0
	var reply := data.get_string_from_utf8()
	# Cloud settings can restart the process while the Mac is waiting.
	if not Address.sites(url) and code != "" and status in [0,502,503,504] and result != RESULT_REDIRECT_LIMIT_REACHED:
		due = Time.get_ticks_msec() + 2500
		return
	if result != RESULT_SUCCESS:
		finished.emit("","Could not contact the relay directly. Check the HTTPS address.")
		return
	if Address.sites(url):
		if not checking_writer and status == 403 and reply == "null":
			checking_writer = true
			probe_site()
			return
		if not checking_writer or status != 400 or reply != "null" or writer != access.keychain("get","publisher " + url):
			finished.emit("","Site access failed. Ask Codex to check the service token and deployed publishing key.")
			return
	elif code == "":
		if status == 429:
			finished.emit("","Too many requests. Try again in five minutes.")
			return
		if status != 200 or RegEx.create_from_string("^[A-F0-9]{4}(-[A-F0-9]{4}){2}$").search(reply) == null or reply.length() != 14:
			finished.emit("","Check the address and update the Node relay to support approval.")
			return
		code = reply
		progress.emit("Run this on the server within five minutes. For a new cloud relay, set PEEKPAL_APPROVE to the code and restart. Keep Settings open.","node server.mjs approve " + code)
		due = Time.get_ticks_msec() + 1500
		return
	elif status == 202:
		due = Time.get_ticks_msec() + 2000
		return
	elif status != 200 or reply != "approved":
		finished.emit("","Request expired or rejected. Choose Connect to try again.")
		return
	if access.recall() != access.record:
		finished.emit("","Saved relay changed. Reopen PeekPal before connecting.")
		return
	finished.emit(candidate,"")
