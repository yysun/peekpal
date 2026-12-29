# Discover only on deliberate interaction. Refresh the open popup in place.
extends OptionButton
signal picked(name: String)
var narrator: Node
var in_settings := false

func _ready() -> void:
	fit_to_longest_item = false
	clip_text = true
	tooltip_text = "The selected local server receives chat excerpts and activity counts. Saved stories can include other accounts or agents."
	narrator.discovered.connect(refresh)
	narrator.changed.connect(sync)
	get_popup().about_to_popup.connect(func():
		narrator.discover()
		refresh()
		position_popup.call_deferred())
	item_selected.connect(func(index):
		var name: String = get_item_metadata(index)
		narrator.choose(name)
		if narrator.model == name: picked.emit(name))
	refresh()

func sync() -> void:
	for i in item_count:
		if get_item_metadata(i) == narrator.model:
			select(i)
			return

func refresh() -> void:
	clear()
	add_item("Agent messages")
	set_item_metadata(0,"")
	for name in narrator.models:
		add_model(name, narrator.discovering)
	# A remembered model can be offline. Keep the choice visible until the user changes it.
	if narrator.model != "" and narrator.model not in narrator.models:
		add_model(narrator.model, true)
	if narrator.discovering or narrator.models.is_empty():
		var empty: String = "No local chat models" if narrator.discovery_error == "" else narrator.discovery_error
		add_item("Checking models…" if narrator.discovering else empty)
		set_item_disabled(item_count - 1,true)
	sync()
	if get_popup().visible: position_popup.call_deferred()

func add_model(name: String, unavailable: bool) -> void:
	# Magnitude may return a repository and a filename. Keep the complete ID for requests.
	add_item(name.get_file() if name.begins_with("hf:") and name.contains("/") else name)
	set_item_metadata(item_count - 1, name)
	set_item_tooltip(item_count - 1, name)
	set_item_disabled(item_count - 1, unavailable)

func position_popup() -> void:
	var popup := get_popup()
	if not popup.visible: return
	popup.max_size = Vector2i(850, 650)
	popup.reset_size()
	var corner := get_global_rect()
	if in_settings:
		popup.size.x = maxi(popup.size.x, int(corner.size.x))
		popup.position = Vector2i(corner.end.x - popup.size.x, corner.end.y + 6)
	else:
		popup.position = Vector2i(corner.end.x - popup.size.x, corner.position.y - popup.size.y - 6)
