# The folders whose chats one window shows: the project and the same folder in every linked worktree of its
# repository. A clone has a Git folder of its own and stays out. Outside Git it is the project alone.
# Only the scan worker uses it, after the start.
extends RefCounted
const COMMON := ["rev-parse","--path-format=absolute","--git-common-dir"]
static var unnamed := RegEx.create_from_string("[^a-zA-Z0-9]")
var folders := {} # Comparable path -> path.
var project := ""
var repository := "" # The Git folder that all worktrees share.
var inside := "" # The subfolder in each checkout.
var refresh_at := 0
var checked := {} # Checkout -> the pointer that Git confirmed, so that it is only asked once.

static func key(path: String) -> String:
	return path.to_lower().trim_suffix("/") if OS.get_name() == "Windows" else path

# Claude files a chat under the folder it started in.
static func slug(path: String) -> String:
	return unnamed.sub(path,"-",true)

func _init(path: String) -> void:
	project = path
	folders[key(path)] = path

func has(folder: String) -> bool:
	return folders.has(key(folder))

func slugs() -> Dictionary:
	var names := {}
	for path in folders.values(): names[slug(path)] = true
	return names

# Agents remove their worktrees. A folder that is gone keeps its place, so that its chats can finish and stay in
# the replay. One that turned into something else loses it.
func refresh(git: RefCounted) -> void:
	if Time.get_ticks_msec() < refresh_at: return
	refresh_at = Time.get_ticks_msec() + 2000
	if repository == "":
		var top: String = git.git(project,["rev-parse","--show-toplevel"])
		if top == "": return
		inside = project.substr(top.length()).trim_prefix("/")
		repository = git.git(project,COMMON)
		if repository == "": return
	var listed := {}
	for line in git.git(repository,["--git-dir=.","-c","core.quotePath=false","worktree","list","--porcelain"]).split("\n"):
		if not line.begins_with("worktree "): continue
		var top: String = line.trim_prefix("worktree ")
		if not belongs(top,git): continue
		var folder := top.path_join(inside) if inside != "" else top
		listed[key(folder)] = true
		folders[key(folder)] = folder
	for id in folders.keys():
		if listed.has(id) or not DirAccess.dir_exists_absolute(folders[id]): continue
		# A linked checkout can be replaced even at the window's launch path.
		if id == key(project) and git.git(project,COMMON) == repository: continue
		folders.erase(id)

# Git goes on listing a folder that was replaced, such as by a clone.
func belongs(top: String, git: RefCounted) -> bool:
	var pointer := top.path_join(".git")
	if DirAccess.dir_exists_absolute(pointer): return key(pointer) == key(repository)
	if not FileAccess.file_exists(pointer): return false
	var target := FileAccess.get_file_as_string(pointer)
	if checked.get(top) != target:
		if git.git(top,COMMON) != repository: return false
		checked[top] = target
	return true
