# Discover Claude Code chats and eligible Codex sessions off the render thread, in every worktree of the
# project. Resolve ownership for all of them together before dispatching activity to the scene.
extends Node
signal sources_checked(eligible: Dictionary)
signal local_updates(updates: Array, last: bool)
signal nearby_changed(rows: Dictionary)
signal project_started(item: Dictionary)
var tracker: RefCounted
var label := "" # The name to show for the project.
var repository_label := "" # Flight labels use the repository even in a nested workspace.
var arrival := {}
var switched := false
var selected_sessions := {} # Main-thread view of the last verified project, for an immediate lock.
signal invalidate
signal snapshot(rows: Array, limited: bool)
signal activity(event: String, data: Dictionary)
signal narration(text: String)
signal status(state: String, count: int)
signal changes(counts: Dictionary) # The answer to count_changes().

const WindowsLogs = preload("res://common/windows.gd")
var windows := OS.get_name() == "Windows"
const CodexLog = preload("res://common/codex_log.gd")
const Shell = preload("res://common/shell.gd")
const ClaudeLog = preload("res://common/claude_log.gd")
const HUGE := 67108864
var up := false
var since := 0.0
var root := ""
var project := ""
var home := "" # Codex. Empty when watching a single file.
var claude_home := ""
const Checkouts := preload("res://common/checkouts.gd")
var checkouts: Checkouts
var worker := Thread.new()
var wait := 0.0
var last_status := ""
var headlines := {}
var active := {}
var visible_text := ""
var speaker := "" # The agent that spoke last.
signal worktree_checked(info: Dictionary) # Only the file count goes into shared headlines.
var reminders := [] # Undelivered notices survive a reader refresh for other chats.
var count_asked := false
var telling := "" # The turn whose message is shown.
var saying := false # While an agent says something new. Else a message shown again is an old one.
var passing := false # While a turn starts or completes. That clears the message shown, but a view can keep it.
signal stop_echo
signal request_received(text: String, session: int, owners: Array)
signal evidence_ready(evidence: Dictionary)
var narrator: Node
var messages := "" # Asked for at launch: "on" shows typed messages and tool labels, "off" neither. Otherwise the settings decide.
var words := true # Only On may share filtered previews.
var echo := false # Only the acknowledgment can be shared.
var labels := false
var store_home := ""
const Chat := preload("res://common/story_chat.gd")
const StoryCache := preload("res://common/story_cache.gd")

# Only accessed by the scan worker after follow().
var uid := ""
var cache := {}
var readers := {}
var numbers := {} # Anonymous window-local identities survive lock and scene changes.

var account = null
var window_owner := [] # Survives a lock or a move through a Claude-only folder.
var codex_baseline := true
var claude_baseline := true
var first_time := RegEx.create_from_string(r'"timestamp":"(\d{4}-\d\d-\d\dT\d\d:\d\d:\d\d)')
var commits := preload("res://common/commit_watch.gd").new()
# Generated headlines and speech also exclude commands, paths and quoted text.
# Share the agents' credential filter so private strings stay out of every voice.
var pattern := RegEx.create_from_string(preload("res://common/agent_log.gd").credential.get_pattern() + r"""|[\p{Cc}\p{Cf}`\\/]|(?:^|\s)[~>]|(?:you (?:asked|said)|user|prompt|command|output)\s*[:：]|(?:^|\s)(?:sudo|npm|npx|git|node|curl|bash|ssh|python3?)\s|\$\s|(?:^|\s)\.[\w-]+|(?:^|\s)\S+\.(?:md|jsonl?|[cm]?[jt]sx?|py|swift|txt|env|sh|sql|html|css)\b|["“”‘«»「」『』]|(?<!\p{L})['’]|['’](?!\p{L})""")
var filename := RegEx.create_from_string(r"(?i)-([\da-f]{8}-(?:[\da-f]{4}-){3}[\da-f]{12})(?:_[a-z\d-]+)?\.jsonl$")

func chat_number(file: Dictionary, inherited := 0) -> int:
	var key := JSON.stringify([file.path,file.inode]).sha256_text()
	if inherited: numbers[key] = inherited
	return numbers.get_or_add(key,numbers.size()+1)

func follow_project(arg: Callable) -> void:
	store_home = arg.call("history-home", "")
	messages = arg.call("messages", "")
	words = messages != "off"
	labels = messages == "on"
	follow(arg.call("session", ""), arg.call("project", ""), arg.call("codex-home", ""), arg.call("claude-home", ""))

# Derive one name from the Git directory shared by every linked checkout.
func repository_name(folder: String, common: String) -> String:
	if common == "": return folder.get_file()
	var shared := common.get_file()
	return common.get_base_dir().get_file() if shared.begins_with(".") else shared.trim_suffix(".git")

func name_project() -> void:
	label = project.get_file()
	repository_label = label
	if not project.is_absolute_path(): return
	var found: PackedStringArray = commits.git(project,["rev-parse","--path-format=absolute","--git-dir","--git-common-dir","--show-prefix"]).split("\n")
	if found.size() < 2: return
	repository_label = repository_name(project,found[1])
	# Keep the launch folder in the window title and padlock for subfolder scopes.
	if found.size() == 2 and found[0] != found[1]: label = repository_label

func follow(path: String, workspace: String, codex: String, claude: String) -> void:
	project = workspace
	name_project()
	home = codex if path == "" else ""
	claude_home = claude if path == "" else ""
	checkouts = Checkouts.new(project)
	root = path if path != "" else codex.path_join("sessions")
	if windows:
		if path == "" and project.is_absolute_path() and root.is_absolute_path():
			uid = "windows" # The inventory checks the token SID.
		return
	var result := []
	if not project.is_absolute_path() or not root.is_absolute_path() or Shell.run("/usr/bin/id", ["-u"], result) != 0:
		status.emit("unavailable", 0)
		return
	uid = result[0].strip_edges()

func _exit_tree() -> void:
	if worker.is_started(): worker.wait_to_finish()

func _process(delta: float) -> void:
	if uid == "": return
	if worker.is_started():
		if worker.is_alive(): return
		var batch = worker.wait_to_finish()
		if batch == null:
			reminders.clear()
			uid = ""
			sources_checked.emit({})
			status.emit("unavailable", 0)
			return
		selected_sessions.clear()
		for entry in readers.values(): selected_sessions[entry.reader.number] = true
		# Recheck before dispatch can synchronously advance the speech queue.
		if tracker != null and batch.get("tracker") == tracker:
			var eligible := {}
			for source in tracker.sources.values(): eligible[source.session] = true
			sources_checked.emit(eligible)
			if not batch.started.is_empty(): project_started.emit(batch.started)
		elif batch.state == "unavailable": sources_checked.emit({})
		dispatch(batch)
		if batch.has("changes"): changes.emit(batch.changes)
		if up and narrator != null and batch.get("epoch",-1) == narrator.revision:
			if batch.has("saved"): narrator.restore(batch.saved,batch.owners)
			for one in batch.get("deliveries", []):
				if one.has("sessions"):
					earlier_updates(batch,one.at)
					evidence_ready.emit(one)
				elif one.has("readback"):
					if echo and (active.has(one.data.turn) or one.get("completed", false)):
						request_received.emit(one.readback, one.data.session, batch.owners)
				elif words:
					activity.emit("user.words", one.data)
		# A lock can replace the tracker while the worker still owns the old one.
		if tracker != null and batch.get("tracker") == tracker:
			local_updates.emit(tracker.updates,true)
		# Between scans the UI exclusively owns the readers.
		if up and since > 0 and not batch.more:
			var rows := []
			var limited := false
			for entry in readers.values():
				var reader = entry.reader
				limited = limited or reader.skipped_until >= since
				for row in reader.history:
					if row.at >= since: rows.append(row)
			since = 0.0
			snapshot.emit(rows, limited)
		wait = 0.02 if batch.more else 0.65
	wait -= delta
	if wait <= 0:
		var epoch := -1
		if narrator != null and narrator.model != "":
			epoch = narrator.revision
		if count_asked:
			count_asked = false
			commits.ask = true
		worker.start(scan.bind(epoch,epoch >= 0 and narrator.restore_pending,tracker))

# What is not committed yet, with the next scan. Git must not start beside one.
func count_changes() -> void:
	count_asked = true
	wait = 0.0

# Interleave the two ordered feeds at actual delivery boundaries, leaving
# user acknowledgments and selected-project activity in their original order.
func earlier_updates(batch: Dictionary, at: float) -> void:
	if tracker == null or batch.get("tracker") != tracker: return
	var count := 0
	while count < tracker.updates.size() and tracker.updates[count].at < at: count += 1
	if count == 0: return
	var first: Array = tracker.updates.slice(0,count)
	tracker.updates = tracker.updates.slice(count)
	local_updates.emit(first,false)

func dispatch(batch: Dictionary) -> void:
	# A direct headline can start speaking synchronously during this scan.
	if tracker != null and (not batch.has("tracker") or batch.tracker == tracker):
		nearby_changed.emit(batch.get("nearby", {}))
	if batch.get("withdrawn", false):
		var kept := readers.values().map(func(entry): return entry.reader.number)
		reminders = reminders.filter(func(info): return info.reader in kept)
	if not worktree_checked.has_connections(): reminders.clear()
	up = batch.state == "watching" or batch.count > 0 # Two Codex accounts do not stop Claude chats.
	if batch.get("withdrawn", false):
		show("")
		invalidate.emit()
	if not up:
		reminders.clear()
		since = 0.0
		active.clear()
		headlines.clear()
		show("")
	var key: String = batch.state + str(batch.count)
	if key != last_status:
		last_status = key
		status.emit(batch.state, batch.count)
	for item in batch.events:
		var d: Dictionary = item.data
		var said: bool = item.event == "progress" and d.text != "" and not (switched and item.get("restored",false))
		if said and narrator != null and narrator.model == "": earlier_updates(batch,item.get("at",0.0))
		saying = said
		if said: speaker = d.app
		passing = item.event == "turn.started" or (item.event == "turn.finished" and d.get("outcome") == "completed")
		match item.event:
			"turn.started":
				active[d.turn] = d.session
				if headlines.is_empty(): show("")
			"progress":
				headlines.erase(d.turn)
				if d.text != "": headlines[d.turn] = d.text
			"turn.finished":
				active.erase(d.turn)
				headlines.erase(d.turn)
		if item.get("stop_echo", false): stop_echo.emit()
		if item.event == "user.words":
			if words and not item.has("readback") and not batch.has("deliveries"): activity.emit(item.event, d)
		elif item.event != "progress": activity.emit(item.event, d)
		if item.event in ["progress","turn.finished","turn.started"]:
			if not headlines.is_empty():
				var last = headlines.keys().back()
				telling = last
				show(headlines[last], said)
			elif not active.is_empty() or d.get("outcome") != "completed":
				show("")
	passing = false
	saying = false
	for info in batch.get("reminders", []): worktree_checked.emit(info)

func show(text: String, again := false) -> void:
	if visible_text == text and not again: return
	visible_text = text
	narration.emit(text)

# Both Auto and the live reader accept the same Codex sessions.
func codex_header(file: FileAccess, path: String) -> Dictionary:
	var match_id := filename.search(path.get_file())
	if not match_id: return {}
	var bytes := file.get_buffer(mini(65536, file.get_length()))
	var end := bytes.find(10)
	if end < 0: return {}
	var row = CodexLog.decode(bytes.slice(0,end).get_string_from_utf8())
	if not row is Dictionary or row.get("type") != "session_meta": return {}
	var m = row.get("payload")
	if not m is Dictionary or m.get("id") != match_id.get_string(1) or m.get("parent_thread_id"): return {}
	if not m.get("source") is String or not m.get("thread_source") is String or m.thread_source != "user": return {}
	# Codex CLI 0.178.0 uses vscode through its daemon and cli with --no-daemon.
	match m.get("originator"):
		"Codex Desktop":
			if m.get("source") != "vscode": return {}
		"codex-tui":
			if m.get("source") not in ["vscode", "cli"]: return {}
		_: return {}
	var cwd = m.get("cwd")
	if not cwd is String: return {}
	var owners := [m.get("creator_account_id"), m.get("creator_user_id")]
	if not owners.all(func(v): return v is String and not v.is_empty()): return {}
	var folder := physical(cwd)
	if folder == "": return {}
	return {"cwd":folder, "owners":owners, "start":end+1, "id":m.id}

func physical(cwd: String) -> String:
	if cwd.contains("\n") or cwd.contains("\r"): return ""
	if windows:
		var local := cwd.replace("\\","/").trim_prefix("//?/")
		return local if WindowsLogs.matches(local,local) else ""
	if not cwd.begins_with("/"): return ""
	if checkouts.folders.has(cwd): return cwd # Also one that is gone. Its chats go on.
	var resolved := []
	if Shell.run("/bin/realpath", [cwd], resolved) != 0: return ""
	return resolved[0].trim_suffix("\n")

func matches_project(folder: String) -> bool:
	return WindowsLogs.matches(folder,project) if windows else folder == project

func blocked(reason: String) -> Dictionary:
	commits.reset()
	readers.clear()
	codex_baseline = true
	claude_baseline = true
	return {"state":reason, "count":0, "events":[], "more":false}

# List the logs in a folder, or null if they cannot be read. Codex moves files while this runs, so
# stat skips the ones that just left, and find gets another try before the folder counts as unreadable.
func list(folder: String, parent: String, options := [], more := []):
	if windows: return WindowsLogs.list_logs(folder, not options.is_empty(), "-mindepth" in options)
	# A new home has no such folder yet. That is waiting, not an error.
	if parent != "" and not DirAccess.dir_exists_absolute(folder):
		return null if DirAccess.dir_exists_absolute(parent) and DirAccess.open(parent) == null else PackedStringArray()
	for attempt in 3:
		# macOS find does not follow symlinks. Exclude hard links and foreign files.
		var result := []
		if Shell.run("/usr/bin/find", [folder] + more + options + ["-type","f","-links","1","-user",uid,"-name","*.jsonl","-exec","/bin/sh","-c",
			"/usr/bin/stat -f '%i %z %m %N' \"$@\" 2>/dev/null; exit 0","sh","{}","+"], result) == 0: return entries([folder] + more, result[0])
	return null

func entries(roots: Array, text: String) -> Array:
	var files := []
	for line in text.split("\n", false):
		var fields: PackedStringArray = line.split(" ", true, 3)
		if fields.size() != 4 or not roots.any(func(folder): return fields[3] == folder or fields[3].begins_with(folder + "/")): continue
		files.append({"path":fields[3], "inode":fields[0], "size":fields[1].to_int(), "changed":fields[2].to_float(), "stamp":fields.slice(0,3)})
	return files

# The main Claude chats of every checkout. One that cannot be read must not hide the project's own.
func list_claude():
	var projects := claude_home.path_join("projects")
	var own := projects.path_join(Checkouts.slug(project))
	var names := checkouts.slugs()
	if windows and names.size() > 1:
		var all = list(projects,claude_home,["-mindepth","2","-maxdepth","2"])
		if all != null: return all.filter(func(f): return names.has(f.path.get_base_dir().get_file()))
	var roots: Array = names.keys().map(func(name): return projects.path_join(name)).filter(func(path): return DirAccess.dir_exists_absolute(path))
	if roots.is_empty():
		if not checkouts.has(project): return []
		roots = [own]
	var files = list(roots[0],claude_home,["-maxdepth","1"],roots.slice(1))
	return files if files != null or roots.size() == 1 or not checkouts.has(project) else list(own,claude_home,["-maxdepth","1"])

# The account in use is the one behind the last day's chats.
# Without recent chats it is the latest one. Two recent accounts are a conflict: null.
func current_owner(files: Array):
	var newest := {}
	var recent := []
	var cutoff := Time.get_unix_time_from_system() - 86400.0
	for f in files:
		if newest.is_empty() or f.changed > newest.changed: newest = f
		if f.changed >= cutoff and not recent.has(f.meta.owners): recent.append(f.meta.owners)
	if recent.size() > 1: return null
	return recent[0] if recent.size() == 1 else newest.meta.owners if not newest.is_empty() else []

# A file can turn up with old rows in it, such as a restored or copied chat. Those are history, not news.
func is_old(path: String) -> bool:
	var file := FileAccess.open(path, FileAccess.READ)
	if not file: return false
	var first := first_time.search(file.get_buffer(mini(65536, file.get_length())).get_string_from_ascii())
	return first != null and Time.get_unix_time_from_datetime_string(first.get_string(1)) < Time.get_unix_time_from_system() - 60.0

# An archive move on Windows can leave the old name visible for a moment
# after opening it fails. Recheck on the worker before resetting every chat.
# Never read a replacement here. It needs a fresh inventory and owner check.
func unreadable_log(path: String) -> bool:
	if not FileAccess.file_exists(path): return false
	if not windows: return true
	OS.delay_msec(15)
	return FileAccess.file_exists(path)

func scan(epoch: int, restore: bool, watch: RefCounted) -> Dictionary:
	if home != "" and not DirAccess.dir_exists_absolute(home) and not DirAccess.dir_exists_absolute(claude_home): return blocked("unavailable")
	var codex_files = list(root, home)
	if claude_home != "": checkouts.refresh(commits)
	var claude_files = list_claude() if claude_home != "" else []
	if codex_files == null or claude_files == null: return blocked("unavailable")
	var found := {}
	var inventory := {}
	for f in codex_files:
		var entry: Dictionary = cache.get(f.path, {})
		if entry.get("stamp") != f.stamp:
			var file := FileAccess.open(f.path, FileAccess.READ)
			if not file:
				if unreadable_log(f.path): return blocked("unavailable")
				continue
			entry = {"stamp":f.stamp, "meta":codex_header(file,f.path)}
		inventory[f.path] = entry
		if entry.meta.is_empty() or not checkouts.has(entry.meta.cwd): continue
		f.meta = entry.meta
		found[f.meta.id] = f
	cache = inventory
	var now_owner = current_owner(found.values())
	if now_owner != null and not now_owner.is_empty():
		if window_owner.is_empty():
			if watch: window_owner = now_owner
		# Following Claude must not bring another Codex account along with it.
		elif now_owner != window_owner: now_owner = []
	var resume: bool = windows and restore and found.is_empty() and claude_files.is_empty() and OS.get_cmdline_user_args().has("--resume-story=on")
	var paused: bool = now_owner == null
	# Chats of an account used earlier stay out of both live and replay.
	for id in found.keys():
		if paused or found[id].meta.owners != now_owner: found.erase(id)
	if paused or now_owner != account: codex_baseline = true
	account = now_owner
	# The account check is about Codex. Claude chats carry no account and go on.
	var oldest := Time.get_unix_time_from_system() - 604800.0
	for f in claude_files:
		# A chat that moves to another worktree is copied there with its whole log. Go on with the copy that grows.
		var id: String = f.path.get_file()
		if f.changed < oldest and not readers.has(id): continue
		if found.has(id) and (f.size < found[id].size or (f.size == found[id].size and readers.get(id,{}).get("path") != f.path)): continue
		found[id] = f
	var started := {}
	if watch:
		# Keep the selected chat numbers independent of other folders at startup.
		for id in found:
			if not readers.has(id): chat_number(found[id])
		started = watch.poll(self,codex_files,now_owner == null,resume)
	if paused and found.is_empty():
		var mixed := blocked("mixed").merged({"tracker":watch, "started":started})
		if watch and watch.locked_to == "":
			mixed.nearby = watch.nearby
			mixed.more = watch.loading
		return mixed
	var withdrawn := false
	var events := []
	var more: bool = watch != null and watch.loading
	for id in readers.keys():
		var old: Dictionary = readers[id]
		var moved: bool = found.has(id) and not found[id].has("meta") and found[id].path != old.path
		if not found.has(id) or (found[id].inode != old.inode and not moved) or found[id].size < maxi(old.reader.offset, old.reader.initial_end) or (found[id].has("meta") and found[id].meta.owners != old.reader.owners):
			withdrawn = true
			old.reader.withdraw(events)
			readers.erase(id)
		elif moved:
			old.path = found[id].path
			old.inode = found[id].inode
			chat_number(found[id],old.reader.number)
	# A withdrawal resets both displays. Restore only prompts from chats that survived it.
	if withdrawn:
		for entry in readers.values():
			var kept = entry.reader
			if not kept.initial_end and not kept.dormant and not kept.questions.is_empty():
				events.append(kept.question_event(true))
	# While logs load, chats at work come first, and their huge logs after the others. Otherwise the order stays.
	var load_until := Time.get_ticks_msec() + 400
	var recent := Time.get_unix_time_from_system() - ClaudeLog.QUIET
	var groups := [[],[],[]]
	for id in found: groups[2 if found[id].changed < recent else 1 if found[id].size > HUGE else 0].append(id)
	var order: Array = groups[0] + groups[1] + groups[2]
	for id in order:
		var info: Dictionary = found[id]
		var is_claude := not info.has("meta")
		if not readers.has(id):
			var prior: Dictionary = watch.prior(info) if watch else {}
			var number: int = chat_number(info)
			var known: int = info.size if (claude_baseline if is_claude else codex_baseline) or is_old(info.path) else 0
			if switched and not prior.is_empty(): known = prior.offset
			# The turn that moved this window is live even if it already finished.
			if info.path == arrival.get("file") and info.inode == arrival.inode and info.size >= arrival.offset and (is_claude or info.meta.owners == arrival.owners):
				known = arrival.offset
				arrival = {}
			var reader = ClaudeLog.new(number, checkouts.folders, maxi(0, info.size - HUGE), known) if is_claude else CodexLog.new(number, account, info.meta.start, known)
			if not is_claude: reader.checkout = checkouts.folders[Checkouts.key(info.meta.cwd)]
			readers[id] = {"reader":reader, "path":info.path, "inode":info.inode, "epoch":epoch, "cursor":0, "words":0, "began":false}
		var log_reader = readers[id].reader
		log_reader.readbacks = echo and epoch >= 0
		log_reader.messages = words or log_reader.readbacks # They can change while it runs.
		log_reader.names = labels
		# Preserve the last observed byte boundary when enabling a model.
		# A whole short turn can arrive before the first enabled scan.
		log_reader.chat.forget(Time.get_unix_time_from_system() - Chat.DAY)
		if readers[id].epoch != epoch and readers[id].began and not log_reader.initial_end: told(readers[id])
		if info.size == log_reader.offset and not log_reader.initial_end: continue
		if log_reader.initial_end and Time.get_ticks_msec() >= load_until:
			more = true
			continue
		var source := FileAccess.open(info.path, FileAccess.READ)
		if not source and unreadable_log(info.path): return blocked("unavailable")
		if not source or (not is_claude and codex_header(source,info.path) != info.meta):
			# Moved or replaced since it was listed. Check it afresh in the next scan.
			cache.erase(info.path)
			continue
		# The reader stops at the initial file size even if new rows arrive
		# during startup. Only mark history once that boundary is reached.
		var history: bool = log_reader.initial_end > 0
		log_reader.read_chunk(source, events)
		# Codex logs can hold gigabytes. Do not start a new scan for each megabyte of history.
		while log_reader.initial_end and Time.get_ticks_msec() < load_until: log_reader.read_chunk(source, events)
		if history and not log_reader.initial_end:
			told(readers[id])
		readers[id].began = true
		if log_reader.offset < info.size: more = true
	if watch:
		for entry in readers.values(): watch.remember(entry.path,entry.inode,entry.reader)
	if withdrawn or found.is_empty(): commits.reset()
	else: commits.poll(project, events)
	codex_baseline = paused
	claude_baseline = false
	var batch := {"tracker":watch,"started":started,"state":"mixed" if paused else "watching","withdrawn":withdrawn,"count":found.size(),"events":events,"more":more}
	if watch and watch.locked_to == "": batch.nearby = watch.nearby
	batch.reminders = commits.reminders(checkouts, readers)
	if commits.ask:
		commits.ask = false
		batch.changes = commits.now(project)
	# Codex joins a story with one verified owner only. Claude chats carry no account, and can make a story alone.
	if epoch < 0 or withdrawn: return batch
	var owners: Array = [] if paused else account
	var cache_file := StoryCache.new(project,store_home,uid,owners)
	if restore:
		batch.epoch = epoch
		batch.owners = owners
		batch.saved = cache_file.read_story()
	var requests := collect_stories(found,epoch,owners)
	var messages := ordered_messages(events, owners)
	if not requests.is_empty() or not messages.is_empty():
		batch.epoch = epoch
		batch.owners = owners
		batch.deliveries = []
		# A user row follows every model target already seen in that chat, even
		# when several rows share a timestamp. Keep private text out of evidence.
		for one in requests:
			for item in messages.duplicate():
				if item.data.session == one.by.session and item.after < one.serial:
					batch.deliveries.append(item)
					messages.erase(item)
			batch.deliveries.append({"cache":cache_file,"owners":owners,"sessions":one.sessions,"by":one.by,"at":one.at})
		batch.deliveries.append_array(messages)
	return batch

func ordered_messages(events: Array, owners: Array) -> Array:
	var messages := []
	var session := 0
	var ambiguous := false
	var completed := {}
	for item in events:
		if item.event == "question.asked": ambiguous = true
		if item.event == "turn.finished": completed[item.data.turn] = item.data.outcome == "completed"
		if item.event in ["turn.started", "user.followup", "user.words"]:
			var number: int = item.get("data", {}).get("session", 0)
			if number == 0 or (session != 0 and session != number): ambiguous = true
			session = number
		if item.get("stop_echo", false):
			messages = messages.filter(func(one): return not one.has("readback"))
		if item.event == "user.words": messages.append(item)
	var accepted := []
	for item in messages:
		if item.has("readback"):
			if ambiguous or owners.any(func(id): return item.readback.contains(id)): continue
			item.completed = completed.get(item.data.turn, false)
		accepted.append(item)
	return accepted

# Everything up to here has been offered for a story.
func told(entry: Dictionary) -> void:
	entry.cursor = entry.reader.offset
	entry.words = entry.reader.chat.said
	entry.reader.chat.mark()

# Snapshot each new message on the worker. The model may still be reading an earlier one.
func collect_stories(found: Dictionary, epoch: int, owners: Array) -> Array:
	var now := Time.get_unix_time_from_system()
	var jobs := []
	var concurrent := []
	for id in found:
		var entry: Dictionary = readers[id]
		var reader = entry.reader
		# Leave the model change pending until the entire startup history has been read.
		if reader.initial_end or (entry.epoch == epoch and entry.cursor == reader.offset): continue
		var initial: bool = entry.epoch != epoch and (entry.cursor == 0 or entry.words == reader.chat.said)
		entry.epoch = epoch
		if found[id].changed < now-Chat.DAY or (initial and (reader.turn == "" or reader.dormant)):
			told(entry)
			continue
		var chat = reader.chat
		var targets := []
		for msg in chat.entries:
			if msg.kind not in ["progress","answer"]: continue
			if initial:
				if msg.turn == chat.turn: targets.assign([msg]) # One snapshot when enabling a model mid-turn.
			elif msg.text != msg.prior: targets.append(msg)
		if targets.is_empty():
			var context: Dictionary = chat.digest(reader.number,now,false,12288,owners)
			if not context.is_empty() and not context.chat.messages.is_empty(): concurrent.append(context)
		for target in targets:
			var result: Dictionary = chat.digest(reader.number,now,initial,12288,owners,target.id)
			if result.is_empty(): continue
			if reader.held(result.chat.get("asks","")): result.chat.erase("asks")
			var by := {"session":reader.number, "turn":str(reader.number) + "-" + (reader.flown if target.turn == chat.turn and reader.flown != "" else target.turn), "app":reader.app} # As in its events.
			by.original = preload("res://common/story.gd").redact(target.get("original", ""), owners)
			jobs.append({"serial":target.id,"at":target.date,"order":jobs.size(),"result":result,"by":by})
		told(entry)
	jobs.sort_custom(func(a,b): return a.at < b.at if a.at != b.at else a.order < b.order)
	var requests := []
	for job in jobs:
		var sessions := [job.result.chat]
		var remaining: int = job.result.remaining
		for other in concurrent:
			var cost: int = 12288 - other.remaining
			if cost <= remaining:
				sessions.append(other.chat)
				remaining -= cost
		requests.append({"sessions":sessions,"by":job.by,"serial":job.serial,"at":job.at})
	return requests
