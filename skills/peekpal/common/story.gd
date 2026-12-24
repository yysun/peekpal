# Same prompt, JSON fields and merge rules as server/src/ollama-story.js.
extends RefCounted
const Win := preload("res://common/windows.gd")
const Shell := preload("res://common/shell.gd")
const PROMPT := "res://common/local-update.md"
var headline := ""
var context := ""
var streams := []
var unsafe: RegEx

static func overview(project: String) -> Dictionary:
	var result := {"name":project.get_file()}
	var paths := []
	# Never follow symlinks or read a device, pipe or linked private file.
	var names := PackedStringArray()
	if OS.get_name() == "Windows":
		if not Win.run("readme",project,paths): return result
		for line in paths[0].replace("\r","").split("\n",false): names.append(Marshalls.base64_to_utf8(line))
	else:
		if Shell.run("/usr/bin/find",[project,"-maxdepth","1","-type","f","-links","1","-iname","readme*","-print"],paths) != 0: return result
		names = paths[0].split("\n",false)
	names.sort()
	var allowed := RegEx.create_from_string("(?i)^readme([.](md|markdown|mdx|rst|adoc|txt))?$")
	for path in names:
		if path.get_base_dir() != project or not allowed.search(path.get_file()): continue
		var file := FileAccess.open(path,FileAccess.READ)
		if file == null: return result
		var data := file.get_buffer(mini(file.get_length(),1025))
		if data.has(0): return result
		var end := mini(1024,data.size())
		while end < data.size() and end > 0 and (data[end] & 192) == 128: end -= 1
		var text := data.slice(0,end).get_string_from_utf8()
		if text.to_utf8_buffer() == data.slice(0,end): result.readme = text
		break
	return result

func request(model: String, evidence: Dictionary) -> Dictionary:
	var content := "## Chats\n\n" + JSON.stringify({"sessions":evidence.sessions},"",false)
	if not streams.is_empty():
		var owners: Array = evidence.get("owners",[])
		var previous := {"headline":redact(headline,owners),"workstreams":streams.duplicate(true)}
		for point in previous.workstreams:
			for field in point: point[field] = redact(point[field],owners)
		content += "\n\n## On screen now\n\n" + JSON.stringify(previous,"",false)
	var text := {"type":"string"}
	var fields := {"meaningful":{"type":"boolean"},"headline":text}
	if context.is_empty():
		content += "\n\n## About the project\n\nAlso write \"context\": one plain sentence of at most 16 words on what this project helps people do.\n\n"
		var overview_data: Dictionary = evidence.overview.duplicate()
		for key in overview_data: overview_data[key] = redact(overview_data[key],evidence.get("owners",[]))
		content += JSON.stringify(overview_data,"",false)
		fields.context = text
	var parts := {"quote":text,"name":text,"changed":text,"open":text}
	fields.workstreams = {"type":"array","maxItems":2,"items":{"type":"object","properties":parts,"required":parts.keys()}}
	return {"model":model,"stream":false,"think":false,"keep_alive":"1m",
		"format":{"type":"object","properties":fields,"required":fields.keys()},
		"options":{"temperature":0,"num_ctx":16384,"num_predict":900},
		"messages":[{"role":"system","content":FileAccess.get_file_as_string(PROMPT)},{"role":"user","content":content}]}

func tidy(text: String) -> String: return RegEx.create_from_string(r"[\p{Cc}\p{Cf}\s]+").sub(text," ",true).replace("**","").lstrip("# ").strip_edges()

func clean(value, sentence := false) -> String:
	if not value is String: return ""
	var text := tidy(value)
	if text.is_empty() or unsafe.search(text) or text.contains(" · "): return ""
	if sentence and RegEx.create_from_string(r"[\p{L}\p{N}]$").search(text): text += "."
	return text

# A question that waits for an answer is the headline, word for word, also when
# the reply holds nothing new or cannot be used.
# It is the agent's own text and was checked as such, so the stricter rule for a model's words does not apply.
func merge(reply: Dictionary, asks := "") -> bool:
	asks = tidy(asks).replace("`","")
	if update(reply, asks): return true
	if asks == "" or asks == headline or streams.is_empty(): return false
	headline = asks
	return true

func update(reply: Dictionary, asks: String) -> bool:
	if reply.get("meaningful") != true or not reply.get("workstreams") is Array: return false
	var title := clean(reply.get("headline")).trim_suffix(".")
	if asks != "": title = asks
	if title.is_empty() or reply.workstreams.is_empty() or reply.workstreams.size() > 2: return false
	var next := streams.duplicate(true)
	var touched := []
	for item in reply.workstreams:
		if not item is Dictionary: return false
		var name := clean(item.get("name"))
		var detail := clean(item.get("changed"),true)
		var todo := clean(item.get("open"),true)
		if name.is_empty() or detail.is_empty() or (item.get("open","") != "" and todo.is_empty()): return false
		var at := next.find_custom(func(old): return old.name.to_lower() == name.to_lower())
		var entry := {"name":name,"changed":detail,"open":todo}
		if at == -1: next.append(entry)
		else:
			entry.name = next[at].name
			next[at] = entry
		touched.append(entry.name)
	while next.size() > 4:
		next.remove_at(next.find_custom(func(old): return not old.name in touched))
	if title == headline and streams == next and context != "": return false
	headline = title
	streams = next
	if context.is_empty(): context = clean(reply.get("context"),true)
	return true

static func markdown(title: String, points: Array, about := "") -> String:
	if title.is_empty(): return ""
	var md := "# PeekPal · " + title
	if about != "": md += "\n" + about
	for point in points:
		md += "\n\n### " + point.name + "\n**Changed** — " + point.changed
		if point.open != "": md += "\n**Still open** — " + point.open
	return md

# A saved board belongs to the exact workspace, not to an individual
# account. This read-only seed is requested once on model selection.
static func saved(project: String, home: String, uid: String) -> String:
	var path := home.path_join("usage.sqlite")
	if not path.is_absolute_path() or not FileAccess.file_exists(path): return ""
	if OS.get_name() == "Windows":
		project = project.replace("/","\\")
	else:
		var stat := []
		if Shell.run("/usr/bin/stat",["-f","%u %l %Op",path],stat) != 0: return ""
		var fields: PackedStringArray = stat[0].strip_edges().split(" ")
		if fields.size() != 3 or fields[0] != uid or fields[1] != "1" or not fields[2].begins_with("100") or not fields[2].ends_with("00"): return ""
	var now := int(Time.get_unix_time_from_system()*1000)
	var sql := "PRAGMA trusted_schema=OFF;PRAGMA query_only=ON;SELECT hex(substr(markdown,1,16385)) FROM stories WHERE project='%s' AND at<=%d AND (SELECT user_version FROM pragma_user_version)=2 ORDER BY at DESC,id DESC LIMIT 1;" % [project.replace("'","''"),now]
	var rows := []
	if OS.get_name() == "Windows":
		if not Win.run("story",path,rows,sql): return ""
	elif Shell.run("/usr/bin/sqlite3",["-readonly","-init","/dev/null","-batch","-noheader",path,sql],rows) != 0: return ""
	var text: String = rows[0].strip_edges().hex_decode().get_string_from_utf8()
	return text if text.length() <= 16384 else ""

static func redact(text: String, owners: Array) -> String:
	for owner in owners:
		if not owner.is_empty(): text = text.replace(owner,"[identity]")
	return text

func restore(md: String, owners: Array) -> bool:
	var title := ""
	var about := ""
	var points := []
	for line in redact(md,owners).split("\n",false):
		if line.begins_with("# ") and title == "" and " · " in line:
			title = line.split(" · ",true,1)[1].strip_edges()
		elif title == "": return false
		elif line.begins_with("### "):
			if points.size() >= 4: return false
			points.append({"name":line.substr(4).strip_edges(),"changed":"","open":""})
		elif points.is_empty() and about == "": about = line.strip_edges()
		elif not points.is_empty() and line.begins_with("**Changed** — "): points[-1].changed = line.trim_prefix("**Changed** — ").strip_edges()
		elif not points.is_empty() and line.begins_with("**Still open** — "): points[-1].open = line.trim_prefix("**Still open** — ").strip_edges()
		else: return false
	if title.is_empty() or points.is_empty(): return false
	for point in points:
		if point.name.is_empty() or point.changed.is_empty(): return false
	headline = title
	context = about
	streams = points
	return true
