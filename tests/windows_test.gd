# Exercise the Windows inventory protocol in stock Godot on any host.
extends SceneTree
const Win := preload("res://common/windows.gd")

func _initialize() -> void:
	var project := "C:/My Project"
	assert(Win.matches("c:\\my project",project))
	assert(Win.matches("\\\\?\\C:\\My Project\\",project))
	assert(not Win.matches("C:/My Project/sub",project))
	assert(not Win.matches("D:/My Project",project))
	assert(not Win.matches("//server/My Project",project))
	var folder := "C:/My Home/sessions"
	var path := folder + "/工作/chat.jsonl"
	var data := "1-2-3 42 133444736000000000 " + Marshalls.utf8_to_base64(path) + "\r\n"
	var rows = Win.decode(folder,data)
	assert(rows.size() == 1 and rows[0].path == path and rows[0].size == 42)
	assert(rows[0].changed == 1700000000.0)
	assert(Win.decode(folder,data + "broken") == null)
	assert(Win.decode(folder + "/other",data) == null)
	if OS.get_name() == "macOS":
		assert(Win.list_logs(folder, false) == [])
		assert(Win.list_logs(folder, true) == null)
	print("windows protocol passed")
	quit()
