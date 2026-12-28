extends SceneTree
const Access := preload("res://common/relay_access.gd")
class Reader extends Node:
	var uid := OS.get_environment("TEST_UID")
	var store_home := OS.get_environment("TEST_RELAY_HOME")
	var project := OS.get_environment("TEST_PROJECT")
	var shared := project

func _initialize() -> void:
	quit(1)
	var reader := Reader.new()
	var access := Access.new(reader)
	var mode := OS.get_environment("RELAY_ACTION")
	var url := "https://example.owner.chatgpt.site"
	var key := "fixture-only-value-for-test"
	if mode == "save":
		assert(not access.persist("https://example.org",key))
		assert(access.persist(url,key))
		assert(not FileAccess.get_file_as_string(access.path).contains(key))
	elif mode == "check":
		assert(access.origin == url and access.read_key() == key)
		assert(access.keychain("get",access.record.replace("example.","other.")) == "")
		assert(access.forget() and Access.new(reader).read_key() == "")
	else: return
	reader.free()
	print("Keychain ",mode," passed")
	quit(0)
