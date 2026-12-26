# The request to Ollama, the rules for merging its reply, and the story as text.
extends RefCounted
const Win := preload("res://common/windows.gd")
const Shell := preload("res://common/shell.gd")
# A picked language, and the line that ends each request.
const PICKED := {
	"en":["English","Now answer in English. The headline, context, name, changed and open must all be in English. Translate anything else. Only quote stays verbatim."],
	"zh":["Simplified Chinese","现在用简体中文回答。标题（headline）、项目简介（context）、名称（name）、进展（changed）和待办（open）都必须是中文，英文内容要翻译。只有引用（quote）保留原文。"]}
const PROMPT := "res://common/local-update.md"
var headline := ""
var context := ""
var streams := []
var ages := {} # When each point last changed, by its place. A restored story has none yet.
var age := 0
var news := {} # What the last reply did to a point, by its place: "new" or "updated". Never saved.
var language := "auto" # Or "en" or "zh", picked in the settings.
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

# The instructions follow the language of your messages. With a picked language they name that one in every place,
# as a small model that reads both copies English sentences.
func instructions() -> String:
	var text := FileAccess.get_file_as_string(PROMPT)
	if not PICKED.has(language): return text
	var name: String = PICKED[language][0]
	for change in [[" and choose the language",""], ["in the user’s language","in " + name], [" If there is no user message, match the message reporting the change.",""],
			["in the language of the latest user request. Ignore the language of the agent, README and previous story.","in " + name + ", whatever language the chats, README and previous story use. Translate, never copy."]]:
		text = text.replace(change[0],change[1])
	return "The reader understands only " + name + ".\n\n" + text

# Sessions are newest first, messages within a session oldest first.
static func language_hint(sessions: Array) -> String:
	for session in sessions:
		var messages: Array = session.get("messages", [])
		for i in range(messages.size() - 1, -1, -1):
			if messages[i].kind != "user": continue
			# Count Latin words, not letters, so a product name like Godot
			# does not outweigh a Chinese request. Leave other scripts to Ollama.
			var text: String = messages[i].text
			if RegEx.create_from_string(r"(?=[\p{L}])[^\p{Han}\p{Latin}]").search(text): return ""
			var han := RegEx.create_from_string(r"\p{Han}").search_all(text).size()
			var latin := RegEx.create_from_string(r"\p{Latin}+").search_all(text).size()
			if han > latin:
				return "请用中文写标题（headline）、项目简介（context）和每一项的名称（name）、进展（changed）、待办（open）。引用（quote）保留原文。"
			if latin > han:
				return "Write the headline, context, name, changed and open in the user's language using the Latin alphabet. Keep quote verbatim."
			return ""
	return ""

func request(model: String, evidence: Dictionary) -> Dictionary:
	var content := "## Chats\n\n" + JSON.stringify({"sessions":evidence.sessions},"",false)
	if not streams.is_empty():
		var owners: Array = evidence.get("owners",[])
		var previous := {"headline":redact(headline,owners),"workstreams":streams.duplicate(true)}
		for i in previous.workstreams.size():
			var point := {"point":i + 1}
			for field in previous.workstreams[i]: point[field] = redact(previous.workstreams[i][field],owners)
			previous.workstreams[i] = point
		content += "\n\n## On screen now\n\n" + JSON.stringify(previous,"",false)
	var text := {"type":"string"}
	var fields := {"meaningful":{"type":"boolean"},"headline":text}
	if context.is_empty():
		content += "\n\n## About the project\n\nAlso write \"context\": one plain sentence of at most 16 words on what this project helps people do.\n\n"
		var overview_data: Dictionary = evidence.overview.duplicate()
		for key in overview_data: overview_data[key] = redact(overview_data[key],evidence.get("owners",[]))
		content += JSON.stringify(overview_data,"",false)
		fields.context = text
	var hint: String = PICKED[language][1] if PICKED.has(language) else language_hint(evidence.sessions)
	if hint != "": content += "\n\n" + hint
	var parts := {"quote":text,"name":text,"changed":text,"open":text}
	if not streams.is_empty(): parts = {"quote":text,"updates":{"type":"integer","enum":range(streams.size() + 1)},"name":text,"changed":text,"open":text}
	fields.workstreams = {"type":"array","maxItems":2,"items":{"type":"object","properties":parts,"required":parts.keys()}}
	return {"model":model,"stream":false,"think":false,"keep_alive":"1m",
		"format":{"type":"object","properties":fields,"required":fields.keys()},
		"options":{"temperature":0,"num_ctx":16384,"num_predict":900},
		"messages":[{"role":"system","content":instructions()},{"role":"user","content":content}]}

func tidy(text: String) -> String: return RegEx.create_from_string(r"[\p{Cc}\p{Cf}\s]+").sub(text," ",true).replace("**","").lstrip("# ").strip_edges()

func clean(value, sentence := false) -> String:
	if not value is String: return ""
	var text := tidy(value)
	if text.is_empty() or unsafe.search(text) or text.contains(" · "): return ""
	if sentence and RegEx.create_from_string(r"[\p{L}\p{N}]$").search(text): text += "."
	return text

# A checked agent question takes precedence over the generated headline.
# Routine progress can change the headline even before the first topic exists.
func merge(reply: Dictionary, asks := "") -> bool:
	var title := tidy(asks).replace("`","")
	if title.is_empty(): title = clean(reply.get("headline")).trim_suffix(".")
	if title.is_empty(): return false
	headline = title
	news = {}
	if reply.get("meaningful") == true and reply.get("workstreams") is Array:
		update_topics(reply)
	return true # A repeated headline still represents a new agent message.

# The points for a view, each with what just happened to it. No mark when nothing did.
func points() -> Array:
	var all := streams.duplicate(true)
	for at in news: if at < all.size(): all[at].news = news[at]
	return all

func chinese(text: String) -> bool: return RegEx.create_from_string(r"\p{Han}").search(text) != null

func update_topics(reply: Dictionary) -> bool:
	if reply.workstreams.is_empty() or reply.workstreams.size() > 2: return false
	var next := streams.duplicate(true)
	var touched := []
	var stamps := ages.duplicate()
	var marks := {}
	for item in reply.workstreams:
		if not item is Dictionary: return false
		var name := clean(item.get("name"))
		var detail := clean(item.get("changed"),true)
		var todo := clean(item.get("open"),true)
		if name.is_empty() or detail.is_empty() or (item.get("open","") != "" and todo.is_empty()): return false
		# Ollama says which point on screen it means. Having to choose keeps it from giving one goal many names. Its number
		# counts alone only for a translated name. With another name in the same language it was wrong when tried.
		var entry := {"name":name,"changed":detail,"open":todo}
		var number = item.get("updates",0)
		var at := int(number) - 1 if (number is float or number is int) and number >= 1 and number <= streams.size() else -1
		if at == -1 or next[at].name in touched or chinese(next[at].name) == chinese(name):
			at = next.find_custom(func(old): return old.name.to_lower() == name.to_lower())
			if at != -1: entry.name = next[at].name
		var fresh := at == -1
		if at == -1 and next.size() < 4:
			next.append(entry)
			at = next.size() - 1
		elif at == -1:
			# The new point takes the place of the one unchanged for longest. The others stay where they are, so Living Type leaves them alone.
			for i in next.size():
				if not next[i].name in touched and (at == -1 or stamps.get(i,0) < stamps.get(at,0)): at = i
		if fresh: marks[at] = "new"
		elif next[at] != entry: marks[at] = "updated"
		next[at] = entry
		stamps[at] = age + 1
		touched.append(entry.name)
	if streams == next and context != "": return false
	streams = next
	ages = stamps
	news = marks
	age += 1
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
	if title.is_empty(): return false
	for point in points:
		if point.name.is_empty() or point.changed.is_empty(): return false
	headline = title
	context = about
	streams = points
	return true
