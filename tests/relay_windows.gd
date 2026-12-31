# Run against real user-scoped protection, with isolated, disposable paths.
extends SceneTree
const Access := preload("res://common/relay_access.gd")

func _initialize() -> void:
	create_timer(18).timeout.connect(quit.bind(1))
	check.call_deferred()

func check() -> void:
	var profile := {"store_home":OS.get_environment("HOME").path_join(".peekpal"),"uid":"windows"}
	var access := Access.new(profile)
	var url := "https://test.owner.chatgpt.site"
	var secret := "sample".repeat(341) + "aa"
	assert(access.persist(url,secret) and access.read_key() == secret)
	var source := Access.WindowsSecret.new(access.path,access.account(access.record))
	assert(not FileAccess.get_file_as_string(source.path).contains(secret))
	var writer := Access.WindowsSecret.new(access.path,access.account("publisher " + url))
	assert(DirAccess.copy_absolute(source.path,writer.path) == OK)
	assert(writer.apply("get") == "")
	assert(writer.apply("erase") == "OK")
	var site := preload("res://common/sites.gd").new()
	var owner := preload("res://common/session.gd").new()
	owner.store_home = profile.store_home
	owner.uid = profile.uid
	assert(site.restore(owner) and site.token == "" and site.http == null)
	site.free()
	owner.free()
	assert(source.save("damaged"))
	assert(access.read_key() == "")
	assert(access.forget() and not FileAccess.file_exists(source.path))
	print("Windows Relay credentials passed")
	quit()
