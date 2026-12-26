# Discover only on deliberate interaction. Refresh the open popup in place.
extends OptionButton
signal picked(name: String)
var narrator: Node

func _ready() -> void:
	fit_to_longest_item = false
	clip_text = true
	tooltip_text = "Local Ollama uses chat excerpts and activity counts. Saved project stories can include other accounts or agents."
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
	add_item("No Ollama")
	set_item_metadata(0,"")
	for name in narrator.models:
		add_item(name)
		set_item_metadata(item_count - 1, name)
		set_item_disabled(item_count - 1, narrator.discovering)
	if narrator.model != "" and narrator.model not in narrator.models:
		add_item(narrator.model)
		set_item_metadata(item_count - 1, narrator.model)
	if narrator.discovering or narrator.models.is_empty():
		add_item("Checking models…" if narrator.discovering else "No local chat models")
		set_item_disabled(item_count - 1,true)
	sync()
	if get_popup().visible: position_popup.call_deferred()

func position_popup() -> void:
	var popup := get_popup()
	if not popup.visible: return
	popup.max_size = Vector2i(850, 650)
	popup.reset_size()
	var corner := get_global_rect()
	popup.position = Vector2i(corner.end.x - popup.size.x, corner.position.y - popup.size.y - 6)
