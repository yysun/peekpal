# Test driver outside the exported project. Confirm only a match with the host log.
extends SceneTree
var viewer
func _initialize() -> void:
	viewer = load("res://main.tscn").instantiate()
	root.add_child(viewer)

func _process(_delta: float) -> bool:
	if viewer.confirm.visible:
		var log := FileAccess.get_file_as_string(OS.get_cmdline_user_args()[0])
		if log.contains("Confirm on the phone only if it shows " + viewer.pairing.text.get_slice("\n",1)):
			viewer.confirm.pressed.emit()
	return false
