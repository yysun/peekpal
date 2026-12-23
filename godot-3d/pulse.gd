# Living Type's activity, unchanged, that also tells the 3D scene when something happened.
extends "res://activity.gd"
signal happened(event: String, data: Dictionary)

func receive(event: String, d: Dictionary) -> void:
	super(event, d)
	if not quiet: happened.emit(event, d)
