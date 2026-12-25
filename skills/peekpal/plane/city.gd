# One permission-controlled fix per idle period or flight home. Never put coordinates in arguments or logs.
extends RefCounted
var idle := false
var request := {}
var target := Vector3.ZERO
const Earth := preload("res://plane/earth.gd")

static func destination(text: String) -> Vector3:
	var parts := text.strip_edges().split(" ")
	if parts.size() != 2 or not parts[0].is_valid_float() or not parts[1].is_valid_float(): return Vector3.ZERO
	var lat := parts[0].to_float()
	var lon := parts[1].to_float()
	if absf(lat) > 90 or absf(lon) > 180: return Vector3.ZERO
	return Earth.spot(lat, lon)

func update(resting: bool) -> Vector3:
	if resting != idle:
		idle = resting
		target = Vector3.ZERO
		if not idle:
			cancel()
		elif DisplayServer.get_name() != "headless":
			var name := "city.exe" if OS.get_name() == "Windows" else "PeekPal.app/Contents/MacOS/PeekPal"
			var path := ProjectSettings.globalize_path("res://location/" + name)
			if FileAccess.file_exists(path): request = preload("res://common/shell.gd").start(path)
	if not request.is_empty() and not OS.is_process_running(request.pid):
		if OS.get_process_exit_code(request.pid) == 0:
			target = destination(request.stdio.get_line())
		request.clear()
	return target

func waiting() -> bool: return target == Vector3.ZERO and not request.is_empty()

# The last fix failed. Let the next update ask again.
func retry() -> void:
	if target == Vector3.ZERO and request.is_empty(): idle = false

func cancel() -> void:
	if not request.is_empty() and OS.is_process_running(request.pid): OS.kill(request.pid)
	request.clear()
