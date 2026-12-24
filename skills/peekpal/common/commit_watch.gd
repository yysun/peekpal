# Worker-only. Read local refs and counts, never messages, filenames or patch text.
extends RefCounted

var branch := ""
var head := ""
var next_check := 0

func git(project: String, args: Array) -> String:
	var output := []
	var command := ["LC_ALL=C", "GIT_NO_LAZY_FETCH=1", "GIT_TERMINAL_PROMPT=0", "/usr/bin/git",
		"--no-optional-locks", "-C", project, "-c", "core.fsmonitor=false", "-c", "log.showSignature=false"]
	if OS.execute("/usr/bin/env", command + args, output) != 0: return ""
	return output[0].strip_edges()

func reset() -> void:
	branch = ""
	head = ""
	next_check = 0

func poll(project: String, events: Array) -> void:
	if Time.get_ticks_msec() < next_check: return
	next_check = Time.get_ticks_msec() + 2000
	var ref := git(project, ["symbolic-ref", "-q", "HEAD"])
	if ref.is_empty():
		branch = ""
		return
	var tip := git(project, ["rev-parse", "--verify", "-q", ref])
	# A failed ref read must never turn all existing history into new work.
	if tip.is_empty() and branch == ref and not head.is_empty(): return
	var previous := head
	var same := branch == ref
	branch = ref
	head = tip
	if not same or tip.is_empty() or previous == tip: return
	# A new repository starts with an unborn branch. Count only its first
	# local work, never an existing branch checked out in place of it.
	var span := tip if previous.is_empty() else previous + "..." + tip
	var counts := git(project, ["rev-list", "--left-right", "--count", span, "--", "."]).split("\t")
	if counts.size() != 2 or counts[0] != "0" or counts[1].to_int() <= 0: return
	var args := ["diff", "--shortstat", "--no-color", "--no-renames", "--no-ext-diff", "--no-textconv", "--ignore-submodules=all"]
	if previous.is_empty():
		args[0] = "diff-tree"
		args.append_array(["--root", "--no-commit-id", "-r"])
	else: args.append(previous)
	var stats := git(project, args + [tip, "--", "."])
	var committed := {"files":0,"added":0,"deleted":0}
	for field in stats.split(","):
		var key := "files" if "file" in field else "added" if "insertion" in field else "deleted"
		committed[key] = field.strip_edges().get_slice(" ", 0).to_int()
	events.append({"event":"git.changed","data":{"commits":counts[1].to_int(),"committed":committed,
		"uncommitted":{"files":0,"added":0,"deleted":0},"untracked":0}})
