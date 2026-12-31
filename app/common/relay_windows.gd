# Keep only DPAPI ciphertext on disk. The fixed system command gets its inputs
# over a pipe. The preference path and credential role are part of the scope.
extends "res://common/story_cache.gd"

const COMMAND := """$ErrorActionPreference='Stop'
try {
Add-Type -AssemblyName System.Security
$mode=[Console]::ReadLine()
$scope=[Text.Encoding]::ASCII.GetBytes([Console]::ReadLine())
$data=[Convert]::FromBase64String([Console]::ReadLine())
if ($mode -eq 'store') { $v=[Security.Cryptography.ProtectedData]::Protect($data,$scope,'CurrentUser') } else { $v=[Security.Cryptography.ProtectedData]::Unprotect($data,$scope,'CurrentUser') }
[Console]::WriteLine('OK '+[Convert]::ToBase64String($v))
} catch { [Console]::WriteLine('FAILED') }"""

func _init(preference: String, account: String) -> void:
	super("", "", "windows", [])
	path = preference.get_base_dir().path_join("relay-" + account + ".dpapi")

func apply(action: String, secret := "") -> String:
	if not path.is_absolute_path(): return ""
	var data := ""
	if action == "store":
		if secret == "" or secret.length() > 2048: return ""
		data = Marshalls.utf8_to_base64(secret)
	else:
		if not FileAccess.file_exists(path): return "OK" if action == "erase" else ""
		if not private_path(path.get_base_dir(),true) or not private_path(path,false): return ""
		if action == "erase": return "OK" if DirAccess.remove_absolute(path) == OK else ""
		var file := FileAccess.open(path,FileAccess.READ)
		if action != "get" or not file or file.get_length() > 4096: return ""
		data = file.get_as_text()
		if data == "" or data.contains("\n") or data.contains("\r"): return ""
	var ps := OS.get_environment("SystemRoot").path_join("System32/WindowsPowerShell/v1.0/powershell.exe")
	var pipe := Shell.start(ps,["-NoLogo","-NoProfile","-NonInteractive","-Command",COMMAND])
	if pipe.is_empty(): return ""
	var io: FileAccess = pipe.stdio
	io.store_string(action + "\n" + path.get_file() + "\n" + data + "\n")
	io.flush()
	var line := io.get_line()
	io.close()
	if not line.begins_with("OK "): return ""
	if action == "store": return "OK" if save(line.substr(3)) else ""
	return Marshalls.base64_to_utf8(line.substr(3))
