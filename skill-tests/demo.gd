# The original two sample stories. The temporary session drives the tools,
# the story change and the commit. No model generates demo copy.
extends "res://common/host.gd"

var finished := false

func _ready() -> void:
	super()
	models.hide()
	get_window().title = "PeekPal · Two stories"
	# Start with the orange plane used by the fixture.
	view.star.hide()
	view.star = view.hire("claude")
	view.star.join(null, view.star, true)
	view.star.speed = view.star.GLIDE

func receive(event: String, data: Dictionary) -> void:
	super(event, data)
	if event == "turn.finished":
		finished = true
		if not replay.playing: display_live()

func display_live() -> void:
	var topics := [{"name":"Live activity"}, {"name":"Stories"}]
	if finished: topics.append_array([{"name":"Colours"}, {"name":"Replay"}])
	var title := "Follow it at a glance" if finished else "Agents at work · 看得见"
	view.display_headline(title, topics)
	print("Demo story: ", title)

func footer() -> void:
	super()
	view.foot.text += "   ·   Sample stories"
