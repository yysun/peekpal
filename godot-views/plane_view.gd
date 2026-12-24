# Bind before buttons connect so they control the shared timeline on first load.
extends "res://plane/main.gd"

func make_replay() -> Node:
	return get_parent().replay

func connect_stream() -> void:
	client = get_parent().client
