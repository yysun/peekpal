# Drive the real viewer buttons from a disposable directory. Only test codes enter this log.
extends SceneTree
var viewer
var folder := OS.get_environment("TRIAL_HOME")
var previous := ""
var desktop := OS.get_environment("TRIAL_ROLE") == "mac"

func _initialize() -> void:
	viewer = load("res://main.tscn").instantiate()
	root.add_child(viewer)
	await process_frame
	if desktop:
		print("Initial ",viewer.iphone.text)
	else:
		viewer.cache = folder.path_join(OS.get_environment("TRIAL_ROLE")+".json")
		viewer.restore()

func _process(_delta: float) -> bool:
	var action := folder.path_join(OS.get_environment("TRIAL_ROLE")+".cmd")
	var command := ""
	if FileAccess.file_exists(action):
		command = FileAccess.get_file_as_string(action)
		DirAccess.remove_absolute(action)
	if command == "quit": return true
	var code := ""
	if desktop:
		var button = viewer.iphone
		match command:
			"open": button.pressed.emit()
			"cancel": button.dialog.canceled.emit(); button.dialog.hide()
			"ok": button.dialog.confirmed.emit()
			"forget": button.dialog.custom_action.emit("forget")
		if button.share.candidate != "": code = button.dialog.dialog_text.get_slice("\n",2)
		if command != "": print("After ",command," ",button.text)
	elif viewer.confirm.visible:
		code = viewer.pairing.text.get_slice("\n",1)
		if command == "ok": viewer.confirm.pressed.emit()
	if code != previous:
		previous = code
		if code != "": print("Compare ",code.replace(" ",""))
	return false
