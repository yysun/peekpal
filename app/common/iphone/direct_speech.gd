# Two direct mirrors share one player. A desktop can cancel or replace its
# own line, including one still waiting, without silencing the other desktop.
extends RefCounted
const Link := preload("res://common/iphone/link.gd")
const MAIN := 1
const SECOND := 2
var owner := 0
var waiting := 0
var rate := ""
var sound := PackedByteArray()
var complete := false

func discard() -> void:
	waiting = 0
	sound = PackedByteArray()
	complete = false

func advance(play: Callable) -> bool:
	owner = waiting
	if not owner: return true
	var ok: bool = play.call(rate, PackedByteArray())
	if ok and not sound.is_empty(): ok = play.call("pcm", sound)
	if ok and complete: ok = play.call("voice.end", PackedByteArray())
	discard()
	return ok

func receive(source: int, kind: String, bytes: PackedByteArray, play: Callable) -> bool:
	if kind == "voice.stop":
		if waiting == source: discard()
		if owner != source and (owner or source == SECOND): return true
		return play.call(kind, bytes) and advance(play)
	if kind.begins_with("voice.start "):
		var value := kind.substr(12)
		if not value.is_valid_int() or int(value) not in range(8000,48001): return false
		if not owner: owner = source
		if owner != source:
			discard()
			waiting = source
			rate = kind
			return true
	elif kind == "pcm":
		if bytes.size() % 2: return false
	elif kind != "voice.end": return false
	if owner == source: return play.call(kind, bytes)
	if waiting == source:
		if kind == "voice.end": complete = true
		elif complete or sound.size() + bytes.size() > Link.MAX_VOICE: return false
		else: sound.append_array(bytes)
	return true # Ignore bytes already in transit after mute or handoff.
