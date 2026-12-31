# Exercise the real footer with pending jobs but no model servers or user settings.
extends SceneTree

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var host = load("res://main.tscn").instantiate()
	root.add_child(host)
	host.refresh_startup()
	if not host.view.foot.text.contains("Connecting"): return quit(1)
	host.message = ""
	host.refresh_startup()
	if host.startup_note != "": return quit(2)
	var server = host.narrator
	server.model = "test"
	var job = server.Update.new()
	server.loading = job
	host.refresh_startup()
	if not host.view.foot.text.contains("Starting Ollama…"): return quit(3)
	var speech = host.speech
	speech.set_level(1.0)
	speech.set_muted(false)
	speech.qwen.available = true
	speech.set_wanted("qwen")
	speech.qwen.open()
	host.refresh_startup()
	if not host.view.foot.text.contains("Starting Ollama and Qwen…"): return quit(4)
	server.choose("")
	job.prepared.emit(true)
	host.refresh_startup()
	if host.startup_note != "Starting Qwen…": return quit(5)
	speech.qwen.loaded = true
	host.refresh_startup()
	if host.view.foot.text.contains("Starting"): return quit(6)
	speech.qwen.loaded = false
	speech.qwen.close()
	speech.qwen.available = false
	speech.qwen.open()
	host.refresh_startup()
	if host.startup_note != "": return quit(7)
	print("startup status passed")
	quit()
