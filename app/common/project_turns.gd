# Auto follows new turns into other projects, never file mtimes or a restored conversation.
# Only the scan worker accesses these offsets. Locking drops the inventory.
extends RefCounted
const Claude := preload("res://common/claude_log.gd")
const Codex := preload("res://common/codex_log.gd")
const Windows := preload("res://common/windows.gd")
const Checkouts := preload("res://common/checkouts.gd")
const StoryCache := preload("res://common/story_cache.gd")
var offsets := {}
# Auxiliary readers never join the selected project's events, stories or replay.
var others := {}
var workspaces := {}
# Remember only verified readers. A window can change projects between any
# two appends, including halfway through a JSON row.
var previous := {}
var sources := {}
var updates := []
var opened := Time.get_unix_time_from_system()
var nearby := {}
var loading := false
var latest := opened
var newest := {}
var locked_to := "" # The folder shown when the padlock was closed.

func _init(project := "") -> void:
	locked_to = project

func prior(f: Dictionary) -> Dictionary:
	var before: Dictionary = previous.get(f.path,{})
	if before.get("inode") != f.inode or before.offset > f.size: return {}
	return before

func remember(path: String, inode: String, log) -> void:
	sources[path] = {"inode":inode, "session":log.number, "offset":maxi(log.offset,log.initial_end)}

func poll(reader, codex, paused: bool, resume := false) -> Dictionary:
	var next := {}
	var groups := {}
	var changed := []
	newest = {}
	previous = sources
	sources = {}
	updates = []
	# A lock holds the repository, not the worktree it was closed in, as agents remove their worktrees.
	var slugs: Dictionary = reader.checkouts.slugs()
	# Reuse the header inventory. Resolve ownership per physical folder before
	# inspecting any appended rows, including aliases of the same project.
	for f in codex:
		if not reader.cache.has(f.path): continue
		var meta: Dictionary = reader.cache[f.path].meta
		if meta.is_empty(): continue
		var id := Checkouts.key(meta.cwd)
		if not admits(reader,id): continue
		if not groups.has(id): groups[id] = []
		groups[id].append({"changed":f.changed,"meta":meta,"file":f})
		var start := baseline(f,next)
		if start >= 0: changed.append({"file":f,"meta":meta,"folder":id,"start":start})
	for entry in changed:
		var meta: Dictionary = entry.meta
		if paused or (not reader.window_owner.is_empty() and reader.window_owner != meta.owners): continue
		if reader.current_owner(groups[entry.folder]) == meta.owners:
			inspect(reader,entry.file,entry.start,next,meta)
	var claude = reader.list(reader.claude_home.path_join("projects"),reader.claude_home,["-mindepth","2","-maxdepth","2"])
	if claude != null:
		for f in claude:
			if locked_to != "" and not slugs.has(f.path.get_base_dir().get_file()): continue
			var start := baseline(f,next)
			if start >= 0: inspect(reader,f,start,next)
	# An empty dev workspace may resume a saved project once. Never treat
	# the saved headline as a live turn or override a new turn or a lock.
	if resume and offsets.is_empty() and newest.is_empty() and locked_to == "" and not paused:
		newest = saved_project(reader, groups, claude)
	if locked_to == "":
		collect(reader, groups, claude, paused)
	offsets = next
	return newest

# A Windows writer can hold LastWriteTime back until close. Also watch files
# seen growing, even if their directory entry still says yesterday.
func recent(f: Dictionary, cutoff: float) -> bool:
	var old: Dictionary = offsets.get(f.path,{})
	return f.changed >= cutoff or others.has(f.path) or (old.get("inode") == f.inode and f.size > old.size)

# Keep only the current copy when Claude moves a chat between linked trees.
func other_claude(reader, files, cutoff: float) -> Array:
	var copies := {}
	var selected: Dictionary = reader.checkouts.slugs()
	for f in files:
		if selected.has(f.path.get_base_dir().get_file()): continue
		if not recent(f,cutoff): continue
		var id: String = f.path.get_file()
		var old: Dictionary = copies.get(id,{})
		if not old.is_empty() and (old.size > f.size or (old.size == f.size and not others.has(f.path))): continue
		copies[id] = f
	return copies.values()

func collect(reader, groups: Dictionary, claude, paused: bool) -> void:
	loading = false
	var now := Time.get_unix_time_from_system()
	var cutoff := now - (86400.0 if reader.windows else Claude.QUIET)
	var files := []
	var owners := []
	if not paused:
		for folder in groups:
			if reader.checkouts.has(folder): continue
			for entry in groups[folder]:
				if not recent(entry.file,cutoff): continue
				files.append(entry)
				if not owners.has(entry.meta.owners): owners.append(entry.meta.owners)
	if claude != null:
		for f in other_claude(reader,claude,cutoff):
			files.append({"file":f,"meta":{},"changed":f.changed})
	files.sort_custom(func(a,b): return a.changed > b.changed)
	# Claude copies a chat under its original filename when moving worktrees.
	var copies := {}
	for path in others:
		if others[path].meta.is_empty(): copies[path.get_file()] = path
	var next := {}
	var places := {}
	var rows := {}
	var until := Time.get_ticks_msec() + 200
	for entry in files:
		var f: Dictionary = entry.file
		var meta: Dictionary = entry.meta
		var old: Dictionary = others.get(f.path,{})
		if old.get("inode") != f.inode or old.get("meta") != meta or old.size > f.size: old = {}
		var source: FileAccess
		var folder: String
		if meta.is_empty():
			if old.is_empty():
				source = FileAccess.open(f.path,FileAccess.READ)
				if not source: continue
				folder = claude_origin(source,reader)
			else: folder = old.folder
			if folder == "" or reader.checkouts.has(folder): continue
		else:
			if reader.window_owner.is_empty():
				if owners.size() != 1: continue
			elif reader.window_owner != meta.owners: continue
			folder = meta.cwd
		var key := Checkouts.key(folder)
		if not places.has(key):
			if not DirAccess.dir_exists_absolute(folder): continue
			var place: Dictionary = workspaces.get(key,{})
			if place.is_empty() and Time.get_ticks_msec() >= until:
				loading = true
				continue
			if place.is_empty() or (Time.get_ticks_msec() >= place.check and Time.get_ticks_msec() < until):
				if reader.windows and not Windows.run("workspace",folder): continue
				var trees := Checkouts.new(folder)
				trees.refresh(reader.commits)
				place = {"trees":trees,"name":reader.repository_name(folder,trees.repository),"check":Time.get_ticks_msec()+5000}
			var members := []
			for path in place.trees.folders: members.append_array(groups.get(path,[]))
			place.owner = reader.current_owner(members)
			places[key] = place
		var workspace: Dictionary = places[key]
		# Claude retains the original first row when copying into another checkout.
		if meta.is_empty():
			var slugs: Dictionary = workspace.trees.slugs()
			if not slugs.has(f.path.get_base_dir().get_file()): continue
			var previous_path: String = copies.get(f.path.get_file(),"")
			if old.is_empty() and previous_path != "" and previous_path != f.path and slugs.has(previous_path.get_base_dir().get_file()):
				var original: Dictionary = others[previous_path]
				if original.folder == folder and original.size <= f.size:
					old = original
					old.inode = f.inode
					reader.chat_number(f,old.log.number)
		elif workspace.owner != meta.owners: continue
		if old.is_empty():
			var before := prior(f)
			var known: int = before.get("offset",f.size)
			# A quiet file can have an inventory boundary but no active plane.
			var baseline: Dictionary = offsets.get(f.path,{})
			if before.is_empty() and baseline.get("inode") == f.inode and baseline.size <= f.size:
				known = baseline.size
			elif before.is_empty() and baseline.is_empty() and f.changed >= floor(opened):
				known = 0
			var number: int = reader.chat_number(f)
			var log = Claude.new(number,workspace.trees.folders,maxi(0,f.size-reader.HUGE),known) if meta.is_empty() else Codex.new(number,meta.owners,meta.start,known)
			old = {"inode":f.inode,"folder":folder,"size":f.size,"meta":meta,"log":log}
		var log = old.log
		if meta.is_empty(): log.folders = workspace.trees.folders
		if log.offset < f.size or log.initial_end:
			if not source: source = FileAccess.open(f.path,FileAccess.READ)
			if not source: continue
			source.seek(0)
			if meta.is_empty():
				if claude_origin(source,reader) != folder: continue
			elif reader.desktop_header(source,f.path) != meta: continue
			log.chat.forget(INF)
			while log.initial_end or log.offset < f.size:
				if Time.get_ticks_msec() >= until:
					loading = true
					break
				var before: int = log.offset
				var events := []
				log.read_chunk(source,events)
				# The final reply can remove its own plane in this same chunk.
				for item in events:
					if item.event != "progress" or item.get("restored",false): continue
					if item.get("at",0.0) < opened: continue
					if not meta.is_empty() and reader.window_owner.is_empty(): reader.window_owner = meta.owners
					updates.append({"file":f.path,"session":log.number,"text":item.data.text,
						"question":item.get("question",log.chat.question(item.data.text)), "at":item.at,"order":updates.size()})
				log.history.clear()
				log.completed_in.clear()
				if log.offset == before: break
				if not log.initial_end and log.offset < f.size:
					loading = true
					break
		old.size = f.size
		next[f.path] = old
		remember(f.path,f.inode,log)
		if log.initial_end or log.dormant: continue
		var working: bool = log.turn != "" and now - log.last_event < Claude.QUIET
		if not working and log.questions.is_empty(): continue
		if not meta.is_empty() and reader.window_owner.is_empty(): reader.window_owner = meta.owners
		var id := "local-" + str(log.number)
		rows[id] = {"id":id,"app":log.app,"project":workspace.name,"working":working,
			"asking":not log.questions.is_empty(),"blocks":log.blocks,"started":log.started,"last":log.last_event}
	updates.sort_custom(func(a,b): return a.at < b.at if a.at != b.at else a.order < b.order)
	others = next
	workspaces = places
	nearby = rows

func saved_project(reader, groups: Dictionary, claude) -> Dictionary:
	var candidates := {}
	for id in groups:
		var owners = reader.current_owner(groups[id])
		if owners == null or owners.is_empty(): continue
		if not reader.window_owner.is_empty() and reader.window_owner != owners: continue
		for entry in groups[id]:
			if entry.meta.owners == owners:
				candidates[entry.meta.cwd] = owners
	if claude != null:
		for f in claude:
			var file := FileAccess.open(f.path, FileAccess.READ)
			if not file: continue
			var path := claude_folder(file, reader)
			if path != "" and not groups.has(Checkouts.key(path)): candidates[path] = []
	var best := {}
	var latest_save := 0
	for path in candidates:
		if reader.checkouts.has(path): continue
		var cache := StoryCache.new(path, reader.store_home, reader.uid, candidates[path])
		if not FileAccess.file_exists(cache.path): continue
		var saved := FileAccess.get_modified_time(cache.path)
		if saved <= latest_save or not Windows.run("workspace", path): continue
		if cache.read_story().is_empty(): continue
		latest_save = saved
		best = {"path":path,"here":false}
	return best

func admits(reader, folder: String) -> bool:
	return locked_to == "" or reader.checkouts.has(folder)

func selectable(reader, folder: String) -> bool:
	return admits(reader,folder) and DirAccess.dir_exists_absolute(folder)

func baseline(f: Dictionary, next: Dictionary) -> int:
	var old: Dictionary = offsets.get(f.path,{})
	var offset: int = old.offset if old.get("inode") == f.inode else 0
	if old.get("inode") == f.inode and old.get("size") == f.size:
		next[f.path] = old
		return -1
	next[f.path] = {"inode":f.inode,"offset":f.size,"size":f.size}
	if f.size <= offset: return -1
	# Windows can defer LastWriteTime until the agent closes its file.
	# For a known file that grew, inspect the append and use the turn's own clock.
	var appended: bool = OS.get_name() == "Windows" and old.get("inode") == f.inode and f.size > old.size
	if not appended and f.changed < floor(latest): return -1
	return offset

# Claude's directory name is lossy. Verify the first main cwd against the
# directory where the live reader would look, never infer it from a later cd.
func claude_folder(file: FileAccess, reader) -> String:
	var path := claude_origin(file,reader)
	return path if Checkouts.slug(path) == file.get_path().get_base_dir().get_file() else ""

# Allow small metadata rows before a full-sized opening prompt with an image.
# Stop at the first main cwd, even if it fails verification. A later cd proves nothing.
const PREAMBLE := 262144
const ORIGIN_LIMIT := PREAMBLE + Claude.LIMIT + 1
func claude_origin(file: FileAccess, reader) -> String:
	var limit := mini(file.get_length(), ORIGIN_LIMIT)
	var bytes := PackedByteArray()
	var pos := 0
	while bytes.size() < limit:
		var search := bytes.size()
		var chunk := file.get_buffer(mini(65536, limit - search))
		if chunk.is_empty(): break
		bytes.append_array(chunk)
		while pos <= PREAMBLE:
			var end := bytes.find(10, search)
			if end < 0: break
			if end - pos > Claude.LIMIT: return ""
			var line := bytes.slice(pos,end).get_string_from_utf8()
			var row = Claude.decode(line)
			if not row is Dictionary:
				if not line.strip_edges().is_empty(): return ""
			elif not row.get("isSidechain") and row.has("cwd"):
				return reader.physical(row.cwd) if row.cwd is String else ""
			pos = end + 1
			search = pos
		if pos > PREAMBLE or bytes.size() - pos > Claude.LIMIT: break
	return ""

func inspect(reader, f: Dictionary, offset: int, next: Dictionary, meta := {}) -> void:
	var file := FileAccess.open(f.path,FileAccess.READ)
	if not file: return
	var claude := meta.is_empty()
	var path: String = claude_folder(file,reader) if claude else meta.cwd
	if path == "" or not admits(reader,path):
		# A new Claude file can still be in the middle of its first record.
		if claude and f.size < ORIGIN_LIMIT: next[f.path].offset = offset
		return
	if not claude and reader.desktop_header(file,f.path) != meta: return
	var log = Claude.new(0,{path:path},0,0) if claude else Codex.new(0,meta.owners,0,0)
	# A turn marker, a full-sized image and a quick reply can arrive in one scan.
	# Bound the tail of a copied log, and keep the live reader’s limit on each row.
	var start := maxi(offset, f.size - 2 * (log.LIMIT + 1))
	file.seek(start)
	var bytes := file.get_buffer(f.size - start)
	var pos := 0
	if start > offset:
		pos = bytes.find(10) + 1
		if pos == 0: return
	while pos < bytes.size():
		var end := bytes.find(10,pos)
		if end < 0: break
		var row = log.decode(bytes.slice(pos,end).get_string_from_utf8()) if end - pos <= log.LIMIT else null
		if row is Dictionary and log.starts_turn(row) and log.clock(row) and log.at > latest and log.at <= Time.get_unix_time_from_system() + 1:
			if reader.windows and not Windows.run("workspace",path): return
			if not selectable(reader,path): return
			latest = log.at
			# The window already shows every worktree of its repository. It only moves when its own folder is gone.
			var here: bool = reader.checkouts.has(path) and reader.checkouts.has(reader.project) and DirAccess.dir_exists_absolute(reader.project)
			newest = {"path":path,"here":here,"file":f.path,"inode":f.inode,"offset":start + pos}
			# An earlier final and this new turn can arrive together. Hand off
			# the whole verified unread suffix, never just the newest marker.
			var before := prior(f)
			if not before.is_empty(): newest.offset = mini(before.offset,newest.offset)
			if not claude: newest.owners = meta.owners
		pos = end + 1
	next[f.path].offset = start + pos
