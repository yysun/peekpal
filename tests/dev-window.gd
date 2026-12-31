# Only the temporary dev copy uses this host. A source save replaces the
# process, but the window still belongs to the same project and account.
extends "res://common/host.gd"
const Cache := preload("res://common/story_cache.gd")
var selection: Cache
var saved_owner := []

# AgentLog.announce starts a restored turn with its accumulated totals and
# repeats its last progress line. Only a snapshot lacks the event timestamp.
# A dormant chat can wake with a real progress event in the very same batch.
class ResumedSession extends "res://common/session.gd":
	func dispatch(batch: Dictionary) -> void:
		var restored := {}
		var live := []
		for item in batch.events:
			if item.event == "turn.started" and item.data.has("total"):
				restored[item.data.turn] = true
			elif item.event == "progress" and restored.erase(item.data.turn) and not item.has("at"):
				continue
			live.append(item)
		batch.events = live
		super.dispatch(batch)

func _ready() -> void:
	var path := OS.get_environment("PEEKPAL_DEV_WINDOW")
	# A normal project switch already carries the tracker and verified owner.
	if client.tracker == null and FileAccess.file_exists(path):
		var saved: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
		client.free()
		client = ResumedSession.new()
		client.window_owner = saved.owner
		if saved.locked: client.tracker = ProjectTurns.new(arg("project"))
	super._ready()
	if not project_lock: return
	selection = Cache.new(client.project, client.store_home, client.uid, [])
	selection.path = path
	saved_owner = client.window_owner
	remember_window()
	project_lock.toggled.connect(func(_pressed): remember_window())
	# The first scan can establish the owner after the scene was created.
	client.nearby_changed.connect(func(_rows):
		if saved_owner != client.window_owner:
			saved_owner = client.window_owner
			remember_window())

func remember_window() -> void:
	var state := {"project":client.project, "locked":client.tracker.locked_to != "", "owner":saved_owner}
	if not selection.save(JSON.stringify(state)):
		push_warning("Could not save the development window for restart.")
