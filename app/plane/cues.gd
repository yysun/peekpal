# Short sounds for live Plane events.
extends Node

const LEVEL := {"arrive": 0.4, "pop": 0.48, "commit": 0.5, "home": 0.45, "message": 0.22, "whoosh": 0.32, "rush": 0.33}
const GAP := {"commit": 3.0, "message": 0.6, "whoosh": 0.82, "rush": 1.2} # Nearby planes can share a sound.
var settings: RefCounted
var reading := func() -> bool: return false # Whether a headline is read aloud now. The cues step back then.
var players := {}
var since := {}
var level := 1.0

func _ready() -> void:
	for kind in LEVEL:
		var player := AudioStreamPlayer.new()
		# As in music.gd: the file itself on the Mac, the imported one in the iPhone app.
		var path := "res://plane/%s.ogg" % kind.capitalize()
		player.stream = AudioStreamOggVorbis.load_from_file(path) if FileAccess.file_exists(path) else load(path)
		add_child(player)
		players[kind] = player
		since[kind] = INF

func cue(kind: String, pitch := 1.0) -> void:
	if since[kind] < GAP.get(kind, 0.0): return
	since[kind] = 0.0
	step(0.0)
	players[kind].pitch_scale = pitch
	players[kind].play()

func step(delta: float) -> void:
	level = move_toward(level, 0.35 if reading.call() else 1.0, delta * 3.0)
	for kind in players:
		since[kind] += delta
		# The soft message bubble disappears under speech at the usual 35%.
		var scale := maxf(level, 0.7) if kind == "message" else level
		players[kind].volume_linear = settings.gain("effects") * LEVEL[kind] * scale
