# Bind before buttons connect so they control the shared timeline on first load.
extends "res://plane/main.gd"

func headline_ready() -> bool:
	if pops.heads.is_empty(): return true
	var h: Dictionary = pops.heads[-1]
	return not check_headline and h.age >= h.read_until

func make_replay() -> Node:
	return get_parent().replay

func connect_stream() -> void:
	client = get_parent().client
