# AVAudioPlayer cannot read the Ogg loops. Bake the foreground loudness
# adjustments into AAC so the background volume can follow idle fades.
extends SceneTree

func _initialize() -> void:
	var music = load("res://plane/music.gd")
	for name in music.NAMES + ["Message", "Commit"]:
		var output: String = name
		var db := 0.0
		if name in music.NAMES:
			# Leave room for the loudest positive adjustment (+2 dB).
			db = music.TARGET_LUFS - music.LOUDNESS[name] + music.GAIN_DB.get(name, 0.0) - 2.0
		else:
			output = name.to_lower()
		var log := []
		if OS.execute("ffmpeg", ["-nostdin", "-loglevel", "error", "-i", "plane/%s.ogg" % name,
				"-af", "volume=%sdB" % db, "-c:a", "aac", "-b:a", "160k",
				"listening/%s.m4a" % output], log, true) != 0:
			printerr(name, log)
			quit(1)
			return
	quit()
