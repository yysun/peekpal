# Same prompt, JSON fields and merge rules as src/ollama-story.js.
extends RefCounted
const PROMPT := "res://common/local-update.md"
var headline := ""
var context := ""
var streams := []
var unsafe: RegEx

static func overview(project: String) -> Dictionary:
	var result := {"name":project.get_file()}
	var paths := []
	# Never follow symlinks or read a device, pipe or linked private file.
	if OS.execute("/usr/bin/find",[project,"-maxdepth","1","-type","f","-links","1","-iname","readme*","-print"],paths) != 0: return result
	var names: PackedStringArray = paths[0].split("\n",false)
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
		var previous := {"headline":headline,"workstreams":streams}
		content += "\n\n## On screen now\n\n" + JSON.stringify(previous,"",false)
	var text := {"type":"string"}
	var fields := {"meaningful":{"type":"boolean"},"headline":text}
	if context.is_empty():
		content += "\n\n## About the project\n\nAlso write \"context\": one plain sentence of at most 16 words on what this project helps people do.\n\n"
		content += JSON.stringify(evidence.overview,"",false)
		fields.context = text
	var parts := {"quote":text,"name":text,"changed":text,"open":text}
	fields.workstreams = {"type":"array","maxItems":2,"items":{"type":"object","properties":parts,"required":parts.keys()}}
	return {"model":model,"stream":false,"think":false,"keep_alive":"1m",
		"format":{"type":"object","properties":fields,"required":fields.keys()},
		"options":{"temperature":0,"num_ctx":16384,"num_predict":900},
		"messages":[{"role":"system","content":FileAccess.get_file_as_string(PROMPT)},{"role":"user","content":content}]}

func clean(value, sentence := false) -> String:
	if not value is String: return ""
	var text := RegEx.create_from_string(r"[\p{Cc}\p{Cf}\s]+").sub(value," ",true).replace("**","").lstrip("# ").strip_edges()
	if text.is_empty() or unsafe.search(text) or text.contains(" · "): return ""
	if sentence and RegEx.create_from_string(r"[\p{L}\p{N}]$").search(text): text += "."
	return text

func merge(reply: Dictionary) -> bool:
	if reply.get("meaningful") != true or not reply.get("workstreams") is Array: return false
	var title := clean(reply.get("headline")).trim_suffix(".")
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
