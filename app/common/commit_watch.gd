# Worker-only. Read local refs and counts. Messages, filenames and patch text never leave here.
extends RefCounted
const Shell := preload("res://common/shell.gd")

var trees := {}
var next_check := 0
var ask := false # Someone wants to know what is not committed yet.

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

# What is not committed yet, in the whole checkout. Only read when asked. Empty without a commit to compare with.
func now(project: String) -> Dictionary:
	var branch := git(project, ["rev-parse", "--abbrev-ref", "--verify", "HEAD"])
	if branch.is_empty(): return {}
	if branch == "HEAD": branch = "detached"
	if branch.length() > 20: branch = branch.left(9) + "…" + branch.right(10)
	var worktrees := snapshot(project).size()
	var stats := git(project, ["diff", "--shortstat", "--no-color", "--no-renames", "--no-ext-diff", "--no-textconv", "--ignore-submodules=all", "HEAD", "--"])
	return {"branch":branch, "worktrees":worktrees, "uncommitted":counted(stats), "untracked":git(project, ["ls-files", "--others", "--exclude-standard", "--", ":/"]).split("\n",false).size()}

static func counted(stats: String) -> Dictionary:
	var result := {"files":0,"added":0,"deleted":0}
	for field in stats.split(",",false):
		var key := "files" if "file" in field else "added" if "insertion" in field else "deleted"
		result[key] = field.strip_edges().get_slice(" ", 0).to_int()
	return result

func report(project: String, previous: String, tip: String, count: int, events: Array) -> void:
	var args := ["diff", "--shortstat", "--no-color", "--no-renames", "--no-ext-diff", "--no-textconv", "--ignore-submodules=all"]
	if previous.is_empty():
		args[0] = "diff-tree"
		args.append_array(["--root", "--no-commit-id", "-r"])
	else: args.append(previous)
	var stats := git(project, args + [tip, "--"])
	var committed := counted(stats)
	events.append({"event":"git.changed","data":{"commits":count,"committed":committed,
		"uncommitted":{"files":0,"added":0,"deleted":0},"untracked":0}})
