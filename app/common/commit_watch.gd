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

# A completed turn is a reason to check, never proof that a chat owns the edits.
# Track the first dirty observation per eligible reader so a withdrawal can only
# remove its own trigger. Neither a new completion nor a commit restarts the clock.
const Checkouts := preload("res://common/checkouts.gd")
const DELAY := 300000
const RECHECK := 10000
var pending := {}
var serial := 0

func reminders(checkouts: RefCounted, readers: Dictionary, tick: int) -> Dictionary:
	var eligible := {}
	for entry in readers.values():
		var reader = entry.reader
		eligible[reader.number] = true
		for folder in reader.completed_in:
			if not pending.has(folder):
				serial += 1
				pending[folder] = {"id":serial, "since":{}, "next":0, "git_dir":""}
			var item: Dictionary = pending[folder]
			if not item.since.has(reader.number): item.since[reader.number] = tick
			item.next = 0
		reader.completed_in.clear()
	var due := {}
	for folder in pending.keys():
		var item: Dictionary = pending[folder]
		for number in item.since.keys():
			if not eligible.has(number): item.since.erase(number)
		if item.since.is_empty() or not checkouts.has(folder) or not DirAccess.dir_exists_absolute(folder):
			pending.erase(folder)
			continue
		var start: int = item.since.values().min()
		if tick >= item.next:
			if not dirty(checkouts, folder, item):
				pending.erase(folder)
				continue
			item.next = tick + RECHECK
			if tick < start + DELAY: item.next = mini(item.next, start + DELAY)
		if tick >= start + DELAY:
			due[item.id] = {"label":item.label, "files":item.files, "minutes":floori((tick - start) / 60000.0)}
	return due

# Check the common directory again before reading status. A removed worktree
# may have been replaced by an unrelated clone or a nested repository.
func dirty(checkouts: RefCounted, folder: String, item: Dictionary) -> bool:
	if checkouts.repository == "": return false
	var identity := git(folder, ["rev-parse","--path-format=absolute","--git-common-dir","--git-dir","--show-toplevel"]).split("\n")
	if identity.size() != 3 or identity[0] != checkouts.repository: return false
	var expected := identity[2] if checkouts.inside == "" else identity[2].path_join(checkouts.inside)
	if Checkouts.key(expected) != Checkouts.key(folder): return false
	if item.git_dir != "" and item.git_dir != identity[1]: return false
	item.git_dir = identity[1]
	# Porcelain has one line per path even when the index and worktree edits cancel.
	var rows := git(folder, ["status","--porcelain=v1","--branch","--untracked-files=all","--ignore-submodules=dirty"]).split("\n", false)
	if rows.size() < 2 or not rows[0].begins_with("## "): return false
	var label := rows[0].trim_prefix("## ").get_slice("...", 0).trim_prefix("No commits yet on ")
	if label.begins_with("HEAD "): label = "detached " + identity[1].get_file()
	item.label = label if label.length() <= 24 else label.left(10) + "…" + label.right(9) + " #%d" % item.id
	item.files = rows.size() - 1
	return true
