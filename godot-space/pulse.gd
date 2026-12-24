# Living Type's activity, unchanged, except that its words become stars instead of a line of text.
extends "res://activity.gd"
signal said(kind: String)
signal happened(event: String, data: Dictionary)
signal cleared
var kind := ""

func receive(event: String, d: Dictionary) -> void:
	kind = {"git.changed": "git", "model.replied": "thought", "turn.finished": d.get("app", "")}.get(event, d.get("kind", "tool"))
	if d.get("ok") == false: kind = "failed"
	super(event, d)
	if not quiet: happened.emit(event, d)

func flow_in(_text: String, _c: Color, _countable := true) -> void:
	if not quiet: said.emit(kind)

func clear() -> void:
	super(); cleared.emit()

# What the project is about takes the top line for a moment with each new headline. It waits for running work, and lets the line about a finished turn be read first.
var about := ""
var about_left := 0.0

func introduce(text: String) -> void:
	about = text; about_left = 8.0 if text != "" else 0.0
	while font.get_string_size(about, HORIZONTAL_ALIGNMENT_LEFT, -1, 36).x > RIGHT - LEFT:
		about = about.trim_suffix("…").rstrip(" ,.;:").left(-1).rstrip(" ,.;:") + "…"

func _process(d: float) -> void:
	var idle := turns.values().all(func(t): return clock - t.touched >= 900.0) and (rest == "" or clock > rest_until - 84.0)
	meter.visible = about_left <= 0.0 or not idle # The numbers make room for it.
	if meter.visible: super(d); return
	about_left -= d; var kept := [rest, rest_until]
	rest = about; rest_until = clock + 9.0; super(d); rest = kept[0]; rest_until = kept[1]
