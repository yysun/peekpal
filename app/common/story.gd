# The Chat Completions request, the rules for merging its reply, and the story as text.
extends RefCounted
# A picked language, and the line that ends each request.
const PICKED := {
	"en":["English","Now answer in English. The headline, name, changed and open must all be in English. Translate anything else. Only quote stays verbatim."],
	"zh":["Simplified Chinese","现在用简体中文回答。标题（headline）、名称（name）、进展（changed）和待办（open）都必须是中文，英文内容要翻译。只有引用（quote）保留原文。"]}
const HEADLINE_EN := 'For the headline, use only the latest agent message marked "appended": true in Chats, never On screen now. Pick one complete fact you can say plainly. Keep its subject, action and qualifiers together. Prefer a clear result over a next step. If unsure, describe the check. Preserve “earlier”, “so far”, “I’ll” and “I’d” when they matter.'
const HEADLINE_ZH := """标题只取自 Chats 中最后一条标有 "appended": true 的助手消息，不能取自 On screen now。用自然的中文只说一件事，优先说已确认的结果。按上下文理解整组词，保留动作的对象和必要条件。术语难译时，选另一条清楚的事实。分清“之前”“目前”“正在”“打算”和“建议”。原因未明就只说正在查什么。"""
const EXAMPLES_ZH := """翻译示例（仅示范措辞）：
“The backup verification failed. I’ll check the logs.” → “备份校验失败了，我会查看日志”
“I’m comparing two sets of changes to the settings.” → “我正在对比两组设置改动”
“The camera follows the kart through the bend.” → “镜头跟着卡丁车过弯”"""
const SHANGHAI := """标题（headline）用简体字写成上海人日常讲的上海话（吴语），按上海话的词汇和语序来写，别只给普通话加语气词。常用说法：“都”→“侪”，“没有”→“呒没”，“还没”→“还勿曾”，“现在”→“搿歇”，“但是”→“不过”。事实准确优先。保留原文否定的对象和不确定性。原因不明时只说原因还不清楚，不能否定故障本身。话题用简短中文，引用保留原文。
翻译示例（仅示范措辞）：
“All twelve tests passed.” → “十二项测试侪通过了”
“I’m checking the settings.” → “我辣海查设置”
“I’m comparing the two recordings.” → “两条录音我辣海比”
“The fix is in, but we haven’t verified it yet.” → “改是改好了，不过还勿曾验过”
“We still don’t know whether the new voice is faster.” → “新语音快伐，还勿曾晓得”
“We don’t know why the download failed.” → “下载失败了，啥个缘故还勿清爽”"""
const AUTO_ZH := "请用中文写标题（headline）和每一项的名称（name）、进展（changed）、待办（open）。引用（quote）保留原文。"
const PROMPT := "res://common/local-update.md"
var headline := ""
var streams := []
var ages := {} # When each point last changed, by its place. A restored story has none yet.
var age := 0
var news := {} # What the last reply did to a point, by its place: "new" or "updated". Never saved.
var language := "auto" # Or "en" or "zh", picked in the settings.
var unsafe: RegEx

# The instructions follow the language of your messages. With a picked language they name that one in every place,
# as a small model that reads both copies English sentences.
func instructions() -> String:
	var text := FileAccess.get_file_as_string(PROMPT)
	if not PICKED.has(language): return text
	var name: String = PICKED[language][0]
	for change in [[" and choose the language",""], ["in the user’s language","in " + name], [" If there is no user message, match the message reporting the change.",""],
			["in the language of the latest user request. Ignore the language of the agent and previous story.","in " + name + ", whatever language the chats and previous story use. Translate, never copy."]]:
		text = text.replace(change[0],change[1])
	return "The reader understands only " + name + ".\n\n" + text

# Sessions are newest first, messages within a session oldest first.
static func language_hint(sessions: Array) -> String:
	var update := ""
	for session in sessions:
		var messages: Array = session.get("messages", [])
		for i in range(messages.size() - 1, -1, -1):
			var msg: Dictionary = messages[i]
			if msg.kind == "user": return text_hint(msg.text)
			if update.is_empty() and msg.get("appended",false) and msg.kind in ["progress","answer"]:
				update = msg.text
	# Without a user request, match the agent. The Latin hint refers specifically to a user.
	return AUTO_ZH if not update.is_empty() and text_hint(update) == AUTO_ZH else ""

static func text_hint(text: String) -> String:
	# Count Latin words, not letters, so a product name like Godot
	# does not outweigh a Chinese request. Leave other scripts to Ollama.
	if RegEx.create_from_string(r"(?=[\p{L}])[^\p{Han}\p{Latin}]").search(text): return ""
	var han := RegEx.create_from_string(r"\p{Han}").search_all(text).size()
	var latin := RegEx.create_from_string(r"\p{Latin}+").search_all(text).size()
	if han > latin: return AUTO_ZH
	if latin > han: return "Write the headline, name, changed and open in the user's language using the Latin alphabet. Keep quote verbatim."
	return ""

func request(model: String, evidence: Dictionary, headline_only := false, shanghainese := false) -> Dictionary:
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
	var hint: String = PICKED[language][1] if PICKED.has(language) else language_hint(evidence.sessions)
	var chinese := language == "zh" or hint == AUTO_ZH
	content += "\n\n" + (HEADLINE_ZH if chinese else HEADLINE_EN)
	if chinese and not shanghainese: content += "\n" + EXAMPLES_ZH
	if hint != "": content += "\n\n" + hint
	if chinese and shanghainese: content += "\n\n" + SHANGHAI
	var prompt := instructions()
	if headline_only:
		fields = {"headline":text}
		if prompt != "": prompt += "\nFor replay, return only the headline. Omit meaningful and workstreams."
	else:
		var parts := {"quote":text,"name":text,"changed":text,"open":text}
		if not streams.is_empty(): parts = {"quote":text,"updates":{"type":"integer","enum":range(streams.size() + 1)},"name":text,"changed":text,"open":text}
		fields.workstreams = {"type":"array","maxItems":2,"items":{"type":"object","properties":parts,"required":parts.keys()}}
	var schema := {"type":"object","properties":fields,"required":fields.keys()}
	return {"model":model,"stream":false,"temperature":0,"max_tokens":900,
		"response_format":{"type":"json_schema","json_schema":{"name":"story","schema":schema}},
		"messages":[{"role":"system","content":prompt},{"role":"user","content":content}]}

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
	if streams == next: return false
	streams = next
	ages = stamps
	news = marks
	age += 1
	return true

static func markdown(title: String, points: Array) -> String:
	if title.is_empty(): return ""
	var md := "# PeekPal · " + title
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
	var points := []
	for line in redact(md,owners).split("\n",false):
		if line.begins_with("# ") and title == "" and " · " in line:
			title = line.split(" · ",true,1)[1].strip_edges()
		elif title == "": return false
		elif line.begins_with("### "):
			if points.size() >= 4: return false
			points.append({"name":line.substr(4).strip_edges(),"changed":"","open":""})
		elif not points.is_empty() and line.begins_with("**Changed** — "): points[-1].changed = line.trim_prefix("**Changed** — ").strip_edges()
		elif not points.is_empty() and line.begins_with("**Still open** — "): points[-1].open = line.trim_prefix("**Still open** — ").strip_edges()
		else: return false
	if title.is_empty(): return false
	for point in points:
		if point.name.is_empty() or point.changed.is_empty(): return false
	headline = title
	streams = points
	return true
