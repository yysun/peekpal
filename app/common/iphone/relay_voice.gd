# Decode the relay's five overlapping half-second chunks for either iPhone player.
# Never join mid-line, replay a missing prefix or trust an unbounded audio response.
extends RefCounted
const Link := preload("res://common/iphone/link.gd")
const LIMIT := 65536 + 5 * 32000
const POLL_MS := 320
var id := 0
var next := 0
var initial := true
var playing := false
var finished := false
var title := ""
var size := 0
var sink: Callable
var encoded := RegEx.create_from_string(r"^[A-Za-z0-9+/]+={0,2}$")

func _init(output: Callable) -> void:
	sink = output

func cursor() -> String:
	return "%d.%d" % [id, next]

func silence() -> bool:
	if not playing: return true
	playing = false
	return sink.call("voice.stop", PackedByteArray())

static func count_ok(n) -> bool:
	return n is float and n >= 0 and n < 1e9 and n == floor(n)

func accept(sample: Dictionary) -> bool:
	var voice = sample.get("voice")
	if not voice is Dictionary or voice.get("state") != "listening" or not voice.has("line"):
		initial = not voice is Dictionary
		return silence()
	var line = voice.line
	var story = sample.get("story")
	if not story is Dictionary or not story.get("text") is String or story.text.is_empty() or story.text.length() > 8192: return silence()
	if not line is Dictionary or not count_ok(line.get("id")) or line.id == 0 or not count_ok(line.get("first")): return silence()
	if not line.get("chunks") is Array or line.chunks.size() > 5 or not line.get("end") is bool: return silence()
	if line.id < id: return true
	var start: bool = line.id != id
	if start:
		if not silence(): return false
		id = int(line.id)
		title = story.text
		next = 0
		size = 0
		finished = false
	var skip := initial or (not start and not playing)
	initial = false
	if line.first > next or title != story.text: skip = true
	var bytes := PackedByteArray()
	for i in line.chunks.size():
		if line.first + i < next: continue
		var chunk = line.chunks[i]
		if not chunk is String or chunk.length() > 32000 or chunk.length() % 4 != 0 or not encoded.search(chunk): return silence()
		var pcm := Marshalls.base64_to_raw(chunk)
		if pcm.is_empty() or pcm.size() % 2 or Marshalls.raw_to_base64(pcm) != chunk: return silence()
		if pcm.size() != 24000 and not (line.end and i == line.chunks.size() - 1): return silence()
		bytes.append_array(pcm)
		next = int(line.first) + i + 1
	if skip or size + bytes.size() > Link.MAX_VOICE: return silence()
	if finished: return true
	if start:
		if bytes.is_empty(): return true
		playing = true
		if not sink.call("voice.start 24000", PackedByteArray()): return false
	size += bytes.size()
	if not bytes.is_empty() and not sink.call("pcm", bytes): return false
	finished = line.end
	return not finished or sink.call("voice.end", PackedByteArray())
