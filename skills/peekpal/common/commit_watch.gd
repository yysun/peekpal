# Worker-only. Read local refs and counts, never messages, filenames or patch text.
extends RefCounted
const Shell := preload("res://common/shell.gd")

var trees := {}
var next_check := 0

func git(project: String, args: Array) -> String:
	var output := []
	var command := ["LC_ALL=C", "GIT_NO_LAZY_FETCH=1", "GIT_TERMINAL_PROMPT=0", "/usr/bin/git",
		"--no-optional-locks", "-C", project, "-c", "core.fsmonitor=false", "-c", "log.showSignature=false"]
	if OS.get_name() == "Windows":
		var exe := OS.get_environment("PEEKPAL_GIT")
		if not exe.is_absolute_path() or Shell.run(exe,command.slice(4) + args,output) != 0: return ""
	elif Shell.run("/usr/bin/env", command + args, output) != 0: return ""
	return output[0].strip_edges()

func reset() -> void:
	trees.clear()
	next_check = 0

# Read all worktree tips in one Git call, including detached HEADs. The
# path is only an opaque key. Never open another worktree or its sessions.
func snapshot(project: String) -> Dictionary:
	var result := {}
	var key := ""
	for line in git(project, ["worktree", "list", "--porcelain"]).split("\n",false):
		if line.begins_with("worktree "):
			key = line
		elif line.begins_with("HEAD ") and key != "":
			var tip := line.trim_prefix("HEAD ")
			if tip.length() not in [40,64] or not tip.is_valid_hex_number(false): continue
			result[key] = {"head":"" if tip == "0".repeat(tip.length()) else tip,"ref":""}
		elif line.begins_with("branch ") and result.has(key):
			result[key].ref = line
		elif line.begins_with("prunable"):
			result.erase(key)
	return result

func poll(project: String, events: Array) -> void:
	if Time.get_ticks_msec() < next_check: return
	next_check = Time.get_ticks_msec() + 2000
	var current := snapshot(project)
	if current.is_empty(): return
	var previous := trees
	trees = current
	# Exclude history already visible in any worktree, including when a
	# second branch fast-forwards to a commit just observed elsewhere.
	var exclude := {}
	for tree in previous.values():
		if tree.head != "": exclude["^" + tree.head] = true
	for key in current:
		if not previous.has(key) or previous[key].ref != current[key].ref: continue
		var before: String = previous[key].head
		var tip: String = current[key].head
		if tip.is_empty() or before == tip or exclude.has("^" + tip): continue
		if before != "" and git(project, ["merge-base", before, tip]) != before: continue
		var count := git(project, ["rev-list", "--count", tip] + exclude.keys()).to_int()
		if count <= 0: continue
		exclude["^" + tip] = true
		report(project,before,tip,count,events)

func report(project: String, previous: String, tip: String, count: int, events: Array) -> void:
	var args := ["diff", "--shortstat", "--no-color", "--no-renames", "--no-ext-diff", "--no-textconv", "--ignore-submodules=all"]
	if previous.is_empty():
		args[0] = "diff-tree"
		args.append_array(["--root", "--no-commit-id", "-r"])
	else: args.append(previous)
	var stats := git(project, args + [tip, "--"])
	var committed := {"files":0,"added":0,"deleted":0}
	for field in stats.split(","):
		var key := "files" if "file" in field else "added" if "insertion" in field else "deleted"
		committed[key] = field.strip_edges().get_slice(" ", 0).to_int()
	events.append({"event":"git.changed","data":{"commits":count,"committed":committed,
		"uncommitted":{"files":0,"added":0,"deleted":0},"untracked":0}})
