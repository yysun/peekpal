# What an agent's tool does, for any view: one label at a time, kept long enough to read. Plane has one for each plane,
# and the activity lines have one for each turn.
extends RefCounted
const READ := 1.8 # Quick tools take turns.
const STAY := 3.0 # The last one stays a little.
const DOING := {"edit":"editing ", "read":"reading ", "search":"searching "}
static var on := false # One switch for live and replay.
var text := ""
var alpha := 0.0
var age := 0.0
var left := 0.0
var next := ""
var id := ""
var started := {}
var at_work := {} # The labelled tools that run, oldest first.

# Tools sent together are logged as started at once, but mostly run in turn. So the oldest is the one at work.
func receive(event: String, d: Dictionary) -> void:
	match event:
		"tool.started": started[d.tool] = true; carry(d)
		"tool.finished":
			if not started.erase(d.tool): carry(d) # Codex tells it at the end.
			at_work.erase(d.tool)
			if d.tool != id: return
			if not at_work.is_empty(): turn_to(at_work.keys()[0])
			else: left = STAY + (READ - age if next != "" else 0.0)
		"model.replied": # All tools are over, also one whose result was never read.
			started.clear(); at_work.clear()
			if left == INF: left = STAY

# A tool without a label leaves the last one to be read.
func carry(d: Dictionary) -> void:
	if not on or not d.has("label"): return
	at_work[d.tool] = DOING.get(d.kind, "") + d.label
	if at_work.size() == 1: turn_to(d.tool)

func turn_to(tool: String) -> void:
	id = tool; left = INF
	if text != "" and age < READ: next = at_work[tool]
	else: hang(at_work[tool])

func hang(what: String) -> void: text = what; next = ""; age = 0.0

func clear() -> void: hang(""); left = 0.0; id = ""; started.clear(); at_work.clear()

func step(d: float, over := false) -> void:
	if not on and text != "": clear()
	age += d
	if next != "" and age >= READ: hang(next)
	if over: left = minf(left, STAY)
	left -= d
	if left <= 0.0 and text != "": hang("")
	alpha = clampf(left / 0.5, 0.0, 1.0)
