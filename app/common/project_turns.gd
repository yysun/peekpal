# Auto follows new turns into other projects, never file mtimes or a restored conversation.
# Only the scan worker accesses these offsets. Locking drops the inventory.
extends RefCounted
const Claude := preload("res://common/claude_log.gd")
const Codex := preload("res://common/codex_log.gd")
const Windows := preload("res://common/windows.gd")
const Checkouts := preload("res://common/checkouts.gd")
var offsets := {}
var latest := Time.get_unix_time_from_system()
var newest := {}
var locked_to := "" # The folder shown when the padlock was closed.

func _init(project := "") -> void:
	locked_to = project

func poll(reader, codex, paused: bool) -> Dictionary:
	var next := {}
	var groups := {}
	var changed := []
	newest = {}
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
		groups[id].append({"changed":f.changed,"meta":meta})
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
	offsets = next
	return newest

func admits(reader, folder: String) -> bool:
	return locked_to == "" or reader.checkouts.has(folder)

func baseline(f: Dictionary, next: Dictionary) -> int:
	var old: Dictionary = offsets.get(f.path,{})
	var offset: int = old.offset if old.get("inode") == f.inode else 0
	if old.get("inode") == f.inode and old.get("size") == f.size:
		next[f.path] = old
		return -1
	next[f.path] = {"inode":f.inode,"offset":f.size,"size":f.size}
	if f.size <= offset or f.changed < floor(latest): return -1
	return offset

# Claude's directory name is lossy. Verify the first main cwd against the
# directory where the live reader would look, never infer it from a later cd.
func claude_folder(file: FileAccess, reader) -> String:
	var bytes := file.get_buffer(mini(file.get_length(),262144))
	var pos := 0
	while pos < bytes.size():
		var end := bytes.find(10,pos)
		if end < 0: break
		var row = Claude.decode(bytes.slice(pos,end).get_string_from_utf8())
		pos = end + 1
		if not row is Dictionary or row.get("isSidechain") or not row.get("cwd") is String: continue
		var path: String = reader.physical(row.cwd)
		var slug := file.get_path().get_base_dir().get_file()
		return path if Checkouts.slug(path) == slug else ""
	return ""

func inspect(reader, f: Dictionary, offset: int, next: Dictionary, meta := {}) -> void:
	var file := FileAccess.open(f.path,FileAccess.READ)
	if not file: return
	var claude := meta.is_empty()
	var path: String = claude_folder(file,reader) if claude else meta.cwd
	if path == "" or not admits(reader,path):
		# A new Claude file can still be in the middle of its first record.
		if claude and f.size < 262144: next[f.path].offset = offset
		return
	if not claude and reader.desktop_header(file,f.path) != meta: return
	var log = Claude.new(0,{path:path},0,0) if claude else Codex.new(0,meta.owners,0,0)
	# Read complete appended rows, bounding even a newly copied multi-GB log.
	var start := maxi(offset,f.size - log.LIMIT)
	file.seek(start)
	var bytes := file.get_buffer(f.size - start)
	var pos := 0
	if start > offset:
		pos = bytes.find(10) + 1
		if pos == 0: return
	while pos < bytes.size():
		var end := bytes.find(10,pos)
		if end < 0: break
		var row = log.decode(bytes.slice(pos,end).get_string_from_utf8())
		if row is Dictionary and log.starts_turn(row) and log.clock(row) and log.at > latest and log.at <= Time.get_unix_time_from_system() + 1:
			if reader.windows and not Windows.run("workspace",path): return
			if not DirAccess.dir_exists_absolute(path): return
			latest = log.at
			# The window already shows every worktree of its repository. It only moves when its own folder is gone.
			var here: bool = reader.checkouts.has(path) and DirAccess.dir_exists_absolute(reader.project)
			newest = {"path":path,"here":here,"file":f.path,"inode":f.inode,"offset":start + pos}
			if not claude: newest.owners = meta.owners
		pos = end + 1
	next[f.path].offset = start + pos
