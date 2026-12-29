# Decode the relay's five overlapping half-second chunks for either iPhone player.
# Never join mid-line, replay a missing prefix or trust an unbounded audio response.
extends RefCounted
const Link := preload("res://common/iphone/link.gd")
const CHUNK := 24000
var id := 0
var next := 0
var initial := true
var playing := false
var finished := false
var title := ""
var size := 0
var sink: Callable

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

static func valid(line: Dictionary, pcm: PackedByteArray) -> bool:
	return count_ok(line.get("first")) and line.get("end") is bool and pcm.size() <= 5 * CHUNK and pcm.size() % 2 == 0 and (line.end or pcm.size() % CHUNK == 0)

func accept(sample: Dictionary, pcm := PackedByteArray()) -> bool:
	var voice = sample.get("voice")
	if not voice is Dictionary or voice.get("state") != "listening" or not voice.has("line"):
		initial = not voice is Dictionary
		return silence()
	var line = voice.line
	var story = sample.get("story")
	if not story is Dictionary or not story.get("text") is String or story.text.is_empty() or story.text.length() > 8192: return silence()
	if not line is Dictionary or not count_ok(line.get("id")) or line.id == 0: return silence()
	if not valid(line, pcm): return silence()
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
	# A renewed socket can resend up to five overlapping chunks.
	var offset := clampi((next - int(line.first)) * CHUNK, 0, pcm.size())
	var bytes := pcm.slice(offset)
	next = maxi(next, int(line.first) + ceili(float(pcm.size()) / CHUNK))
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
