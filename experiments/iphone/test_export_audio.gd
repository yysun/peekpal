# Run against the built iPhone pack, not the raw development folder.
extends SceneTree

func _initialize() -> void:
	assert(ProjectSettings.get_setting("audio/general/ios/session_category") == 3)
	assert(ProjectSettings.get_setting("audio/general/ios/mix_with_others"))
	print("Playback and mixing verified")
	var music = load("res://plane/music.gd").new()
	root.add_child(music)
	await process_frame
	assert(music.playing)
	assert(music.tracks.stream_count == 21)
	assert(music.NAMES.slice(3, 6) == ["SideStreet", "NightExpress", "FlyBy"])
	assert(music.NAMES.slice(9, 12) == ["OpenSky", "Sunward", "Updraft"])
	assert(music.NAMES.slice(12, 15) == ["CafeBrasileiro", "Copacabana", "VooLivre"])
	assert(music.NAMES.slice(15, 18) == ["ReflectedLight", "Waterlines", "Swifts"])
	assert(music.NAMES.slice(18, 21) == ["NightShift", "OpenTabs", "Overpass"])
	for index in music.tracks.stream_count:
		assert(FileAccess.file_exists("res://listening/%s.m4a" % music.NAMES[index]))
		var track = music.tracks.get_sync_stream(index)
		assert(track is AudioStreamOggVorbis and track.loop and track.get_length() > 0)
	var score = music.get_script()
	score.score = 3
	score.start_shuffle()
	music.select_score()
	for mood in [music.IDLE, music.WORKING, music.AIRSHOW]:
		music.follow(mood, 1.0, music.BAR)
		var db: float = music.tracks.get_sync_stream_volume(music.current)
		assert(is_equal_approx(db, -0.1 if mood == music.AIRSHOW else 2.0))
		print(music.track_caption(music.current), " gain ", db, " dB")
	music.stop()
	music.queue_free()
	var cues = load("res://plane/cues.gd").new()
	cues.settings = load("res://common/settings.gd").new("", "")
	root.add_child(cues)
	for kind in cues.LEVEL:
		var player = cues.players[kind]
		assert(player.stream is AudioStreamOggVorbis and not player.stream.loop)
		cues.cue(kind)
		await create_timer(0.15).timeout
		assert(player.volume_linear > 0 and player.get_playback_position() > 0)
		print(kind, " verified, seconds ", player.stream.get_length())
		player.stop()
	cues.queue_free()
	await create_timer(0.25).timeout
	print("All 21 exported tracks verified")
	quit()
