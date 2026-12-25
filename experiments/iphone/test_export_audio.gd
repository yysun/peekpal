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
	assert(music.tracks.stream_count == 7)
	for index in music.tracks.stream_count:
		var track = music.tracks.get_sync_stream(index)
		assert(track is AudioStreamOggVorbis and track.loop and track.get_length() > 0)
	music.stop()
	music.queue_free()
	await create_timer(0.25).timeout
	print("Seven exported tracks verified")
	quit()
