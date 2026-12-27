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
	assert(music.tracks.stream_count == 12)
	assert(music.NAMES.slice(3, 6) == ["SideStreet", "NightExpress", "FlyBy"])
	assert(music.NAMES.slice(9, 12) == ["CedarPool", "OpenSky", "Sunward"])
	for index in music.tracks.stream_count:
		var track = music.tracks.get_sync_stream(index)
		assert(track is AudioStreamOggVorbis and track.loop and track.get_length() > 0)
	music.stop()
	music.queue_free()
	var cues = load("res://plane/cues.gd").new()
	cues.settings = load("res://common/settings.gd").new("", "")
	root.add_child(cues)
	for kind in ["whoosh", "commit", "home", "arrive", "message", "pop"]:
		var player = cues.players[kind]
		assert(player.stream is AudioStreamOggVorbis and not player.stream.loop)
		cues.cue(kind)
		await create_timer(0.15).timeout
		assert(player.volume_linear > 0 and player.get_playback_position() > 0)
		print(kind, " verified, seconds ", player.stream.get_length())
		player.stop()
	cues.queue_free()
	await create_timer(0.25).timeout
	print("All twelve exported tracks verified")
	quit()
