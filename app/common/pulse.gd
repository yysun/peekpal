# Living Type's activity, unchanged, except that its words become stars instead of a line of text.
extends "res://common/activity.gd"
signal said(kind: String)
signal happened(event: String, data: Dictionary)
signal cleared
var kind := ""

func _ready() -> void:
	super()
	meter.add_theme_color_override("font_color", Color(0.86, 0.91, 1.0))
	meter.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.65))
	meter.add_theme_constant_override("shadow_offset_y", 2)

func receive(event: String, d: Dictionary) -> void:
	kind = {"git.changed": "git", "model.replied": "thought", "turn.finished": d.get("app", "")}.get(event, d.get("kind", "tool"))
	if d.get("ok") == false: kind = "failed"
	super(event, d)
	if not quiet: happened.emit(event, d)

func flow_in(_text: String, _c: Color, _countable := true) -> void:
	if not quiet: said.emit(kind)

func clear() -> void:
	super(); cleared.emit()
