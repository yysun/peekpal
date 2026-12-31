# Exercise the production publisher with a disposable Git checkout and no stored credentials.
extends SceneTree
class Publisher extends "res://common/sites.gd":
	func cached() -> bool: return true
	func phone_access() -> Variant: return {"read":"f".repeat(64)}

func _initialize(): run.call_deferred()

func run():
	var host = load("res://main.tscn").instantiate()
	root.add_child(host)
	host.client.set_process(false)
	host.client.up = true
	var sites = Publisher.new()
	sites.endpoint = OS.get_environment("PROBE_URL") + "/api/flight"
	sites.auth_header = "Authorization"
	sites.destination = "Relay"
	sites.token = OS.get_environment("PROBE_KEY")
	sites.setup()
	sites.attach(host)
	root.add_child(sites)
	for i in 2:
		while not host.client.count_asked: await process_frame
		host.client.count_asked = false
		host.client.changes.emit(host.client.commits.now(OS.get_environment("PROBE_REPO")))
		if i == 0: sites.requests.close()
	await create_timer(1).timeout
	sites.close_requests()
	quit()
