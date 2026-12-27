# From a staged Mac project, pass the workspace, exact Sites
# origin and local uid. Only the verifier is printed. Never export the key.
extends SceneTree
class Reader extends Node:
	var project := ""
	var uid := ""
	var store_home := OS.get_environment("HOME").path_join(".peekpal")

func _initialize() -> void:
	quit(1)
	var args := OS.get_cmdline_user_args()
	var prepare := args.size() == 4 and args[3] == "prepare"
	if args.size() != 3 and not prepare: return
	if not args[0].is_absolute_path() or not DirAccess.dir_exists_absolute(args[0]): return
	var home := OS.get_environment("PEEKPAL_HOME")

	var reader := Reader.new()
	if home != "": reader.store_home = home
	reader.project = args[0]
	reader.uid = args[2]
	var access := preload("res://common/relay_access.gd").new(reader)
	reader.free()
	var url := args[1]
	if not access.Address.sites(url) or access.Address.origin(url) != url: return
	if not prepare and (access.origin != url or not access.current() or access.read_key().is_empty()): return
	var key := access.keychain("get","publisher " + url)
	if key.is_empty():
		key = Crypto.new().generate_random_bytes(32).hex_encode()
		if access.keychain("store","publisher " + url,key) != "OK" or access.keychain("get","publisher " + url) != key: return
	if key.length() != 64 or not key.is_valid_hex_number(): return
	print("PEEKPAL_PUBLISHER_SHA256=",key.sha256_text())
	quit(0)
