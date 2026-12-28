# The folder whose iPhone pairing and relay a workspace uses. A linked worktree shares through the main checkout.
extends RefCounted
const Choice := preload("res://common/choice.gd")
const Pairing := preload("res://common/iphone/pairing.gd")
const Commits := preload("res://common/commit_watch.gd")

static func of(folder: String, home: String, user: String) -> String:
	if OS.get_name() != "macOS": return folder # Only a Mac shares.
	# A worktree connected on its own, before it could share, keeps that connection until it is forgotten.
	if FileAccess.file_exists(Pairing.new(folder,home,user).path) or Choice.new("relay",folder,home,user).recall() != "": return folder
	var git := Commits.new()
	var top := git.git(folder,["rev-parse","--show-toplevel"])
	if top == "": return folder
	# Git lists the main checkout first. A folder that only points at this repository is not in its list.
	var listed := git.git(folder,["-c","core.quotePath=false","worktree","list","--porcelain"]).split("\n")
	var main := listed[0].trim_prefix("worktree ")
	if main == top or not main.is_absolute_path() or "bare" in listed.slice(0,3) or not ("worktree " + top) in listed: return folder
	# Started in a subfolder, it corresponds to the same one there.
	var shared := main + folder.substr(top.length())
	return shared if folder.begins_with(top) and DirAccess.dir_exists_absolute(shared) else folder
