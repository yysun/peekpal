// The pace of live headlines while this Mac reads them, with a stand-in for the voice server.
import test from 'node:test'
import assert from 'node:assert/strict'
import { join } from 'node:path'
import { writeFileSync, readFileSync, mkdirSync } from 'node:fs'
import { spawnSync } from 'node:child_process'
import { standIn } from './stand-in-voice.js'
import { storyHome, fixtureArgs } from './story-home.js'
import { godot, install } from './app.js'
import { installed } from './godot.js'

test('live headlines wait for playback and a pause, including queued progress and questions', {skip: process.platform !== 'darwin'}, t => {
  const { home, project, env } = storyHome(t)
  const app = join(home, 'app')
  install(app)
  // Play one second per short line. Keep the real playback clock and gap for every queue transition.
  standIn(home, 2)
  mkdirSync(join(home, 'other'))
  writeFileSync(join(app, 'check.gd'), `extends SceneTree
var host
var shown := []
func _initialize():
	run.call_deferred()
func until(what, limit := 10.0):
	var end = Time.get_ticks_msec() + limit * 1000
	while Time.get_ticks_msec() < end:
		if what.call(): return
		await process_frame
	assert(false, "Waited too long")
func say(text):
	host.narrator.story.headline = text
	host.narrator.summary_queued.emit()
	host.narrator.changed.emit()
	look()
# Time to read is tested elsewhere. Here only the voice may hold a headline.
func look():
	host.view.check_headline = false
	for h in host.view.pops.heads: h.read_until = 0.0
	var now = host.showing.get("text", "")
	if now != "" and (shown.is_empty() or shown[-1] != now): shown.append(now)
func watch(limit := 10.0):
	await until(func():
		look()
		return host.showing.is_empty() and host.headlines.is_empty(), limit)
# Deliver one server frame without launching a worker.
func audio(q, ms):
	q.bytes.resize(8 + ms * 48)
	q.bytes.encode_u32(0, q.saying)
	q.bytes.encode_u32(4, ms * 48)
	q.unpack()
	q.play_buffered(Time.get_ticks_msec())

func shared_qwen(s):
	var mac = preload("res://common/iphone/mac.gd").new()
	mac.state = "watching"
	mac.snapshot = {"text":"Shared."}
	s.elsewhere = mac.wants_voice
	s.qwen.set_process(false)
	host.settings.write("speaker", "qwen")
	for fast in [false, true]:
		host.settings.write("qwen_fast", fast)
		host.settings.write("play_voice", false)
		mac.listening = true
		say("Shared."); say("Next.")
		assert(s.last == "Shared." and s.reading())
		var first = Time.get_ticks_msec()
		audio(s.qwen, 800)
		audio(s.qwen, 400)
		assert(not s.qwen.started)
		await create_timer(0.55).timeout
		audio(s.qwen, 800)
		audio(s.qwen, 0)
		assert(s.qwen.started)
		# A phone starting a second late needs three seconds before voice.stop.
		await until(func():
			look()
			if s.qwen.saying: s.qwen.play_buffered(Time.get_ticks_msec())
			return host.showing.get("text") == "Next.")
		assert(Time.get_ticks_msec() - first >= 3000)
		await watch()
	host.settings.write("play_voice", true)
	mac.listening = false
	say("Shared.")
	mac.listening = true # Joined after submission but before the first PCM.
	audio(s.qwen, 800)
	audio(s.qwen, 400)
	assert(not s.qwen.started)
	host.clear_delivery()
	s.cancel()
	say("Local.")
	audio(s.qwen, 800)
	audio(s.qwen, 400)
	assert(s.qwen.started and not s.qwen.relay_ready)
	host.settings.write("speaker", "kokoro")
	assert(not s.qwen.saying and not s.qwen.opened)
	host.clear_delivery()
	s.elsewhere = func(_text): return false
	mac.free()

func run():
	host = preload("res://common/host.gd").new()
	root.add_child(host)
	host.client.up = true
	host.settings.write("play_voice", true)
	host.select_view("plane")
	host.narrator.model = "test"
	host.narrator.asked_at = 1
	var s = host.speech
	await shared_qwen(s)
	shown = []
	# Every line plays once, with a gap after playback.
	say("One.")
	assert(host.showing.text == "One." and s.last == "One." and s.reading())
	say("Two."); say("Three."); say("Four.")
	await until(func(): return s.kokoro.started)
	for i in 10:
		look(); await process_frame
	assert(host.showing.text == "One." and host.headlines.size() == 3 and s.busy())
	await until(func(): look(); return not s.reading())
	var ended := Time.get_ticks_msec()
	assert(host.showing.text == "One.")
	await until(func(): look(); return host.showing.get("text") == "Two.")
	assert(Time.get_ticks_msec() - ended >= host.SPEECH_GAP_MS - 30)
	await watch(16.0)
	assert(shown == ["One.", "Two.", "Three.", "Four."], str(shown))
	# A question joins the queue, even during a burst.
	shown = []
	say("Five."); say("Six."); say("Merge it now?"); say("Seven.")
	await until(func(): look(); return host.showing.get("text") == "Merge it now?", 12.0)
	assert(s.last == "Merge it now?")
	say("Or wait?") # Another question lets the first one finish.
	for i in 10:
		look(); await process_frame
	assert(host.showing.text == "Merge it now?")
	await watch(15.0)
	assert(shown == ["Five.", "Six.", "Merge it now?", "Seven.", "Or wait?"], str(shown))
	# A voice without sound lets go, long before it counts as failed.
	say("Codex is silent."); say("Eight.")
	await create_timer(0.3).timeout
	look()
	assert(host.showing.text == "Codex is silent." and s.reading())
	s.kokoro.spent = 12.0
	assert(s.busy() and not s.reading())
	await until(func(): look(); return host.showing.get("text") == "Eight.", 2.0)
	await watch(15.0)
	# Turning the voice off lets go too. Without it nothing waits, and all still show.
	shown = []
	say("Nine."); say("Ten.")
	host.settings.write("play_voice", false)
	say("Eleven.")
	await watch(2.0)
	assert(shown == ["Nine.", "Ten.", "Eleven."], str(shown))
	# A phone or browser still asks for each line.
	s.elsewhere = func(_text): return true
	var lines = s.kokoro.line
	say("Twelve."); say("Thirteen."); say("Fourteen.")
	assert(s.last == "Twelve." and s.reading())
	await watch(15.0)
	assert(s.kokoro.line == lines + 3)
	s.elsewhere = func(_text): return false
	# An automatic switch waits for them, up to its limit. A folder opened by hand does not.
	host.client.tracker = preload("res://common/project_turns.gd").new()
	await until(func(): return not host.client.worker.is_started())
	host.settings.write("play_voice", true)
	var other = {"path":OS.get_environment("HOME").path_join("other"), "file":"none", "inode":"0", "offset":0}
	say("Before the switch.")
	host.pending_project = other
	host.follow_turn()
	assert(host.is_inside_tree() and host.pending_project == other and host.switch_by > Time.get_ticks_msec() + 29000)
	host.narrator.queue.append({"sessions":[]})
	host.showing = {}
	assert(host.delivering())
	host.narrator.queue.clear()
	say("Still here.")
	host.switch_by = 1
	host.follow_turn()
	assert(host.is_inside_tree() and s.reading())
	await until(func(): return not is_instance_valid(host) or not host.is_inside_tree())
	quit()
`)
  const run = spawnSync(godot, ['--headless','--path',app,'--script','check.gd','--',...fixtureArgs(env), '--project='+project],
    {env,encoding:'utf8',timeout:60000})
  if (run.error) assert.fail(run.error.message + run.stdout + run.stderr)
  assert.equal(run.status, 0, run.stdout + run.stderr)
  assert.doesNotMatch(run.stderr, /SCRIPT ERROR/)
  assert.deepEqual(readFileSync(join(home, 'kokoro'), 'utf8').trim().split('\n').filter(row => row !== 'start').slice(0, 9),
    ['en One.', 'en Two.', 'en Three.', 'en Four.', 'en Five.', 'en Six.', 'en Merge it now?', 'en Seven.', 'en Or wait?'])
})

test('live chats cycle through English and Mandarin speakers without session numbers', async t => {
  const run = installed(t)
  assert.match(await run(t, ['--quit-after', '2', '--script', join(import.meta.dirname, 'chat_voices.gd')], '--view=plane'), /Chat voices passed/)
})
