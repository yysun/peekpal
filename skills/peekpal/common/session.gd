# Discover eligible Desktop sessions off the render thread. Resolve ownership
# for the complete workspace before dispatching activity to the scene.
extends Node
signal invalidate
signal snapshot(rows: Array, limited: bool)
signal activity(event: String, data: Dictionary)
signal narration(text: String)
signal status(state: String, count: int)

const Log = preload("res://common/thread_log.gd")
var up := false
var since := 0.0
var root := ""
var project := ""
var worker := Thread.new()
var wait := 0.0
var last_status := ""
var headlines := {}
var active := {}
var visible_text := ""
signal evidence_ready(evidence: Dictionary)
var narrator: Node
var store_home := ""
const Chat := preload("res://common/story_chat.gd")
const Story := preload("res://common/story.gd")
const StoryCache := preload("res://common/story_cache.gd")

# Only accessed by the scan worker after follow().
var uid := ""
var cache := {}
var readers := {}
var number := 0
var baseline := true
var commits := preload("res://common/commit_watch.gd").new()
var pattern := RegEx.create_from_string(r"""(?i)[\p{Cc}\p{Cf}`\\/]|(?:^|\s)[~>]|-----BEGIN|bearer\b|sk-[\w-]{8}|password|api[ _-]?key|secret|token\s*[:=]|authorization|cookie|[\w.+-]+@[\w.-]+|(?:you (?:asked|said)|user|prompt|command|output)\s*[:：]|(?:^|\s)(?:sudo|npm|npx|git|node|curl|bash|ssh|python3?)\s|\$\s|(?:^|\s)\.[\w-]+|(?:^|\s)\S+\.(?:md|jsonl?|[cm]?[jt]sx?|py|swift|txt|env|sh|sql|html|css)\b|["“”‘«»「」『』]|(?<!\p{L})['’]|['’](?!\p{L})""")
var filename := RegEx.create_from_string(r"(?i)-([\da-f]{8}-(?:[\da-f]{4}-){3}[\da-f]{12})(?:_[a-z\d-]+)?\.jsonl$")

func follow_project(arg: Callable) -> void:
	var home := OS.get_environment("CODEX_HOME")
	if home.is_empty(): home = OS.get_environment("HOME").path_join(".codex")
	store_home = OS.get_environment("PEEKPAL_HOME")
	if store_home.is_empty(): store_home = OS.get_environment("HOME").path_join(".peekpal")
	store_home = arg.call("history-home",store_home)
	follow(arg.call("session", ""), arg.call("project", ""), arg.call("codex-home", home))

func follow(path: String, workspace: String, home: String) -> void:
	project = workspace
	root = path if path != "" else home.path_join("sessions")
	var result := []
	if not project.is_absolute_path() or not root.is_absolute_path() or OS.execute("/usr/bin/id", ["-u"], result) != 0:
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
			uid = ""
			status.emit("unavailable", 0)
			return
		dispatch(batch)
		if up and narrator != null and batch.get("epoch",-1) == narrator.revision:
			if batch.has("saved"): narrator.restore(batch.saved,batch.owners)
			if batch.has("evidence"): evidence_ready.emit(batch.evidence)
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
		var ready := false
		var about := false
		if narrator != null and narrator.model != "":
			epoch = narrator.revision
			ready = narrator.available()
			about = narrator.story.context.is_empty()
		worker.start(scan.bind(epoch,ready,about,ready and narrator.restore_pending))

func dispatch(batch: Dictionary) -> void:
	up = batch.state == "watching"
	if batch.get("withdrawn", false):
		show("")
		invalidate.emit()
	if not up:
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
		if item.event != "progress": activity.emit(item.event, d)
		if item.event in ["progress","turn.finished","turn.started"]:
			if not headlines.is_empty():
				var last = headlines.keys().back()
				var prefix := "Session %d — " % active[last] if active.size() > 1 else ""
				show(prefix + headlines[last])
			elif not active.is_empty() or d.get("outcome") != "completed":
				show("")

func show(text: String) -> void:
	if visible_text == text: return
	visible_text = text
	narration.emit(text)

func header(file: FileAccess, path: String) -> Dictionary:
	var match_id := filename.search(path.get_file())
	if not match_id: return {}
	var bytes := file.get_buffer(mini(65536, file.get_length()))
	var end := bytes.find(10)
	if end < 0: return {}
	var row = Log.decode(bytes.slice(0,end).get_string_from_utf8())
	if not row is Dictionary or row.get("type") != "session_meta": return {}
	var m = row.get("payload")
	if not m is Dictionary or m.get("id") != match_id.get_string(1) or m.get("originator") != "Codex Desktop" or not m.get("source") is String or m.source != "vscode" or not m.get("thread_source") is String or m.thread_source != "user" or m.get("parent_thread_id"): return {}
	var cwd = m.get("cwd")
	if not cwd is String or not cwd.is_absolute_path(): return {}
	if cwd != project:
		var resolved := []
		if cwd.contains("\n") or OS.execute("/bin/realpath", [cwd], resolved) != 0 or resolved[0].trim_suffix("\n") != project: return {}
	var owners := [m.get("creator_account_id"), m.get("creator_user_id")]
	if not owners.all(func(v): return v is String and not v.is_empty()): return {}
	return {"owners":owners, "start":end+1, "id":m.id}

func blocked(reason: String) -> Dictionary:
	commits.reset()
	readers.clear()
	baseline = true
	return {"state":reason, "count":0, "events":[], "more":false}

func scan(epoch: int, ready: bool, about: bool, restore: bool) -> Dictionary:
	# macOS find does not follow symlinks. Exclude hard links and foreign files.
	var result := []
	if OS.execute("/usr/bin/find", [root,"-type","f","-links","1","-user",uid,"-name","*.jsonl","-exec","/usr/bin/stat","-f","%i %z %m %N","{}","+"], result) != 0:
		return blocked("unavailable")
	var found := {}
	var inventory := {}
	var owner := []
	var mixed := false
	for line in result[0].split("\n", false):
		var fields: PackedStringArray = line.split(" ", true, 3)
		if fields.size() != 4: continue
		var path := fields[3]
		if path != root and not path.begins_with(root + "/"): continue
		var size := fields[1].to_int()
		var stamp := fields.slice(0,3)
		var entry: Dictionary = cache.get(path, {})
		if entry.get("stamp") != stamp:
			var file := FileAccess.open(path, FileAccess.READ)
			if not file: return blocked("unavailable")
			entry = {"stamp":stamp, "meta":header(file,path)}
		inventory[path] = entry
		var m: Dictionary = entry.meta
		if m.is_empty(): continue
		if owner != [] and owner != m.owners: mixed = true
		owner = m.owners
		found[m.id] = {"path":path, "inode":fields[0], "size":size, "meta":m, "modified":fields[2].to_int()}
	cache = inventory
	if mixed: return blocked("mixed")
	var withdrawn := false
	var events := []
	var more := false
	for id in readers.keys():
		var old: Dictionary = readers[id]
		if not found.has(id) or found[id].inode != old.inode or found[id].size < maxi(old.reader.offset, old.reader.initial_end) or found[id].meta.owners != old.reader.owners:
			withdrawn = true
			old.reader.finish(events, "interrupted")
			readers.erase(id)
	for id in found:
		var info: Dictionary = found[id]
		if not readers.has(id):
			number += 1
			var reader := Log.new(number, owner, info.meta.start, info.size if baseline else 0, pattern)
			readers[id] = {"reader":reader, "inode":info.inode, "epoch":-1 if baseline else epoch, "cursor":0, "words":0}
		var log_reader = readers[id].reader
		# Preserve the last observed byte boundary when enabling a model.
		# A whole short turn can arrive before the first enabled scan.
		if readers[id].epoch != epoch and log_reader.offset > info.meta.start and not log_reader.initial_end:
			readers[id].cursor = log_reader.offset
			readers[id].words = log_reader.words_revision
		if info.size == log_reader.offset and not log_reader.initial_end: continue
		var source := FileAccess.open(info.path, FileAccess.READ)
		if not source or header(source, info.path) != info.meta: return blocked("unavailable")
		log_reader.read_chunk(source, events)
		if log_reader.offset < info.size: more = true
	if withdrawn or found.is_empty(): commits.reset()
	else: commits.poll(project, events)
	baseline = false
	var batch := {"state":"watching","withdrawn":withdrawn,"count":found.size(),"events":events,"more":more}
	if not ready or withdrawn or owner.is_empty(): return batch
	var cache_file := StoryCache.new(project,store_home,uid,owner)
	if restore:
		batch.epoch = epoch
		batch.owners = owner
		batch.saved = cache_file.read_story()
		if batch.saved.is_empty(): batch.saved = Story.saved(project,store_home,uid)
	if not more:
		var sessions := collect_stories(found,epoch)
		if not sessions.is_empty():
			batch.epoch = epoch
			batch.evidence = {"cache":cache_file,"owners":owner,"sessions":sessions,"overview":Story.overview(project) if about else {}}
	return batch

# Build the model context off the render thread only when a request can
# start. Offsets remain at the last attempted story during inference.
func collect_stories(found: Dictionary, epoch: int) -> Array:
	var now := Time.get_unix_time_from_system()
	var budget := 32 * Chat.MIB
	var remaining := 12 * 1024
	var sessions := []
	var ids := found.keys()
	# A tool-only batch never triggers inference. When another chat has
	# new words, include concurrent activity and the other chat's context.
	var spoke := false
	var candidates := []
	for id in ids:
		var entry: Dictionary = readers[id]
		if entry.epoch != epoch or entry.cursor != entry.reader.offset:
			candidates.append(id)
			if entry.epoch != epoch or entry.words != entry.reader.words_revision: spoke = true
	if not spoke:
		for id in candidates: readers[id].cursor = readers[id].reader.offset
		return []
	ids = candidates
	ids.sort_custom(func(a,b): return found[a].modified > found[b].modified)
	for id in ids:
		var info: Dictionary = found[id]
		var entry: Dictionary = readers[id]
		var reader = entry.reader
		var initial: bool = entry.epoch != epoch and (entry.cursor == 0 or entry.words == reader.words_revision)
		var cursor: int = entry.cursor
		entry.epoch = epoch
		entry.words = reader.words_revision
		entry.cursor = reader.offset
		if info.modified < now-Chat.DAY or (initial and reader.turn == ""): continue
		var file := FileAccess.open(info.path,FileAccess.READ)
		if not file or header(file,info.path) != info.meta: return []
		var snapshot := Chat.new()
		budget -= snapshot.read(file,info.meta.start,reader.offset,cursor,budget)
		var result := snapshot.digest(reader.number,now,initial,remaining,reader.owners)
		if not result.is_empty() and not result.chat.messages.is_empty():
			sessions.append(result.chat)
			remaining = result.remaining
		if budget <= 0 or remaining <= 0: break
	sessions.sort_custom(func(a,b): return a.updatedAt > b.updatedAt)
	return sessions if sessions.any(func(s): return s.messages.any(func(m): return m.appended)) else []
