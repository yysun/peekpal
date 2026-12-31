# One-shot helper for Codex on the owner's computer. No reader or activity publisher.
# Only the public verifier leaves prepare. Connect accepts service access via pipe.
extends SceneTree
const Access := preload("res://common/relay_access.gd")
const Approval := preload("res://common/relay_approval.gd")
class Reader extends Node:
	var project := ""
	var uid := ""
	var store_home := ""

var reader := Reader.new()
var access: Access
var url := ""

func _initialize() -> void:
	run.call_deferred()

func fail(message: String) -> void:
	printerr(message)
	quit(1)

func run() -> void:
	root.add_child(reader)
	var args := OS.get_cmdline_user_args()
	# Tests supply a disposable directory. Normal setup shares the viewer's profile.
	var index := args.find("--history-home")
	if index >= 3 and index + 1 < args.size():
		reader.store_home = args[index + 1]
		args.remove_at(index + 1)
		args.remove_at(index)
	elif OS.get_name() == "Windows":
		fail("Run the setup launcher under the viewer's Windows account.")
		return
	else:
		var profile := []
		if Access.Shell.run("/usr/bin/env", ["node", "-p", "require('node:os').homedir()"], profile) != 0 or profile.is_empty():
			fail("Could not find the user profile with Node.js.")
			return
		reader.store_home = profile[0].trim_suffix("\n").path_join(".peekpal")
	var windows := OS.get_name() == "Windows"
	if (not windows and OS.get_name() != "macOS") or args.size() not in [3,4,6]:
		fail("Expected a workspace, Site origin, uid and prepare or connect.")
		return
	var action := args[3] if args.size() >= 4 else "existing"
	var handoff := windows and args.size() == 6 and args[4] == "--request" and action == "connect"
	if action not in ["prepare","connect","existing"] or (args.size() == 6 and args[4] != "--replace" and not handoff):
		fail("Unknown setup action.")
		return
	var uid := []
	var folder := []
	if windows:
		if args[2] != "windows" or not args[0].is_absolute_path() or args[0].simplify_path() != args[0] or not Access.Win.run("workspace",args[0]):
			fail("Use the physical workspace path on a local drive.")
			return
	elif Access.Shell.run("/usr/bin/id",["-u"],uid) != 0 or uid[0].strip_edges() != args[2] or not args[0].is_absolute_path() or Access.Shell.run("/bin/sh",["-c",'cd "$1" && pwd -P',"peekpal",args[0]],folder) != 0 or folder[0].trim_suffix("\n") != args[0]:
		fail("Use this Mac account and the physical workspace path.")
		return
	reader.project = args[0]
	reader.uid = args[2]
	url = args[1]
	if not reader.store_home.is_absolute_path() or not Access.Address.sites(url) or Access.Address.origin(url) != url:
		fail("Check the exact private Site origin and history directory.")
		return
	access = Access.new(reader)
	if handoff:
		if args[5].length() != 16 or not RegEx.create_from_string("^[a-f0-9]{16}$").search(args[5]):
			fail("Invalid request.")
			return
	elif action == "existing":
		if access.origin != url or not access.current() or access.read_key().is_empty():
			fail("The Site is not remembered here.")
			return
	elif not allowed(args):
		return
	var key := access.keychain("get","publisher " + url)
	if action == "connect":
		if OS.get_stdin_type() != OS.STD_HANDLE_PIPE or key.is_empty():
			fail("Prepare the writer first and supply service access through a private pipe.")
			return
		var secret := OS.read_string_from_stdin(2052)
		if not Access.suitable(url,secret):
			fail("Invalid service access.")
			return
		if handoff:
			var ticket := access.request_slot(reader.project,url,args[5])
			var response := access.request_slot(reader.project,url,args[5],true)
			if ticket.apply("get").to_int() <= Time.get_unix_time_from_system() or FileAccess.file_exists(response.path):
				fail("Request missing, expired or already answered. Check Settings.")
				return
			if response.apply("store",secret) != "OK" or not FileAccess.file_exists(ticket.path):
				response.apply("erase")
				fail("Request cancelled or unavailable. Check Settings.")
				return
			print("Request delivered. Check Settings for verification.")
			quit()
			return
		var approval := Approval.new()
		root.add_child(approval)
		approval.finished.connect(verified)
		approval.begin(reader,url,secret)
		return
	if key.is_empty():
		key = Crypto.new().generate_random_bytes(32).hex_encode()
		if access.keychain("store","publisher " + url,key) != "OK" or access.keychain("get","publisher " + url) != key:
			fail("Could not protect the publishing key.")
			return
	if key.length() != 64 or not key.is_valid_hex_number():
		fail("Invalid publishing key.")
		return
	print("PEEKPAL_PUBLISHER_SHA256=",key.sha256_text())
	quit()

func allowed(args: PackedStringArray) -> bool:
	if access.record == "":
		if FileAccess.file_exists(access.path) and (not access.private_path(access.path.get_base_dir(),true) or not access.private_path(access.path,false) or not access.matches("")):
			fail("Check the private relay preference before connecting.")
			return false
		var folder := reader.store_home.path_join("plane-web")
		if DirAccess.dir_exists_absolute(folder) and reader.project.sha256_text().left(16) + ".sock" in DirAccess.get_files_at(folder):
			fail("Stop temporary sharing before connecting a Site.")
			return false
	elif access.origin == "" or not access.current():
		fail("Cannot validate the saved relay.")
		return false
	if args.size() == 6:
		if access.origin == "" or args[5] != access.origin:
			fail("The previous destination changed. Check Settings.")
			return false
	elif access.origin != "" and access.origin != url:
		fail("A different relay is saved. Confirm replacement with the owner first.")
		return false
	return true

func verified(secret: String, problem: String) -> void:
	if problem != "":
		fail(problem)
		return
	var unchanged := access.origin == url and access.read_key() == secret
	if (unchanged and not access.current()) or (not unchanged and not access.persist(url,secret)):
		fail("Could not save. Check account permissions or a concurrent relay change.")
		return
	if access.stopped():
		print("Private Site verified. Sharing stays stopped until Start.")
	else:
		print("Private Site verified and saved for this computer.")
	quit()
