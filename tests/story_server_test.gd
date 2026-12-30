# Exercise the actual Settings controls and HTTP client with a loopback fixture.
extends SceneTree

func _initialize() -> void: run.call_deferred()

func run() -> void:
	var host = load("res://main.tscn").instantiate()
	root.add_child(host)
	# Finish the initial inventory before starting the timed HTTP checks.
	while not host.client.up: await process_frame
	var s = host.screen
	var n = host.narrator
	var base: String = host.arg("base")
	var id := "hf:owner/model/chat.gguf"
	s.open()
	s.show_page(s.PAGES.find("Headlines"))
	if not s.headline_key.secret or s.headline_key.text != "": return quit(1)
	if host.arg("restart") == "yes":
		if n.base_url != base or n.model != id or s.headline_source.text != id.get_file(): return quit(2)
		if n.discovering or n.pending != null: return quit(3)
		s.reset.pressed.emit()
		s.reset.pressed.emit()
		if n.base_url != n.OLLAMA or n.model != "" or s.headline_url.text != n.OLLAMA: return quit(4)
		return quit()
	if n.base_url != n.OLLAMA or s.headline_url.text != n.OLLAMA: return quit(5)
	if n.normalize("http://localhost:10100/v1/") != n.MAGNITUDE or n.normalize(n.MAGNITUDE.replace("10100","11434")) != n.OLLAMA: return quit(6)
	for bad in ["https://example.com/v1","http://127.0.0.1:100@remote/v1","http://localhost:123/v1?key=test","http://127.0.0.1:65536/v1","http://localhost:80/../v1"]:
		s.headline_url.text = bad
		s.headline_apply.pressed.emit()
		if n.base_url != n.OLLAMA or n.discovering or s.headline_note.text == "": return quit(7)
	if n.configure(base,"test\r\nother"): return quit(8)
	s.headline_url.text = base
	await s.apply_server()
	if not s.headline_note.text.contains("Access denied") or not n.models.is_empty():
		print(s.headline_note.text)
		return quit(9)
	s.headline_key.text = "fixture-key"
	s.headline_apply.pressed.emit()
	while n.discovering: await process_frame
	if n.models != [id] or n.model != "" or s.headline_source.disabled: return quit(10)
	s.headline_source.item_selected.emit(1)
	if host.models.text != id.get_file() or s.languages.auto.disabled: return quit(11)
	s.close()
	var evidence := {"sessions":[{"messages":[{"kind":"progress","text":"Checked both views.","appended":true}]}]}
	await n.generate(evidence)
	if n.story.headline != "Both views checked": return quit(12)
	# A model becoming remote after discovery must stop before the next POST.
	await n.generate(evidence)
	if n.story.headline != "Both views checked": return quit(13)
	s.open()
	s.headline_url.text = base.replace("inference","other")
	s.headline_url.text_changed.emit(s.headline_url.text)
	if s.headline_key.text != "" or not s.headline_source.disabled: return quit(14)
	await s.apply_server()
	if not n.models.is_empty() or n.model != "" or n.api_key != "" or host.models.text != "Agent messages": return quit(15)
	s.headline_url.text = base
	await s.apply_server()
	if n.models != [id]: return quit(16)
	s.headline_source.item_selected.emit(1)
	s.close()
	quit()
