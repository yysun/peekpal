# The original two sample stories. The temporary session drives the tools,
# the story change and the commit. No model generates demo copy.
extends "res://common/host.gd"

var retry_passed := false
var committed := false
var celebrated := false
var elapsed := 0.0

func _ready() -> void:
	super()
	models.hide()
	get_window().title = "PeekPal · Two stories"
	# Start with the orange plane used by the fixture.
	view.star.hide()
	view.star = view.hire("claude")
	view.star.join(null, view.star, true)
	view.star.speed = view.star.now.speed

func receive(event: String, data: Dictionary) -> void:
	super(event, data)
	if event == "tool.finished" and data.kind == "command":
		retry_passed = data.ok
		# The sample retries before the plane would reach the storm.
		if not retry_passed and selected == "plane" and not replay.playing:
			for cloud in view.live.mine(view.star):
				view.live.items.erase(cloud)
				cloud.node.queue_free()
			view.live.tell(view.star, "Test failed", view.live.TINT.failed, Color.WHITE, 1.4)
	if event == "git.changed" and data.commits > 0: committed = true
	if event == "git.changed" and selected == "plane" and not view.live.balloons.is_empty():
		# Cheer on approach, while the balloon is still visible. Leave room
		# for the vertical loop and a final second of level flight.
		var balloon = view.live.balloons[-1]
		balloon.s = view.star.s + clampf((15.0 - elapsed) * view.star.CATCH, 0.0, 24.0)
	if event in ["git.changed", "turn.finished"] and success() and not replay.playing:
		display_live()

func success() -> bool:
	return retry_passed and committed and view.act.turns.is_empty()

func display_live() -> void:
	var topics := [{"name":"Live activity"}, {"name":"Stories"}]
	if success(): topics.append_array([{"name":"Colours"}, {"name":"Replay"}])
	var title := "It works. Committed! · 成功啦！" if success() else "Agents at work · 看得见"
	view.display_headline(title.replace(" · ", " ·\n"), topics)
	print("Demo story: ", title)

func footer() -> void:
	super()
	view.foot.text += ("  ·  " if view.foot.text != "" else "") + "Sample stories"

# Keep the sample on the viewer's clock, including fixed-frame movie captures.
func _process(delta: float) -> void:
	super(delta)
	var before := elapsed
	elapsed += delta
	if before < 2.0 and elapsed >= 2.0: print("Demo start")
	if selected == "plane" and not replay.playing and not celebrated:
		# The balloon releases its plane on the frame that emits confetti.
		var balloons: Array = view.live.balloons
		if not balloons.is_empty() and balloons[0].plane == null and view.star.stunt == "":
			celebrated = true
			view.star.start_manual("loop")
			print("Commit celebration ", elapsed)
	# At idle the trail barely moves. Let it clear the closing headline.
	if celebrated and selected == "plane" and view.star.stunt == "":
		for trail in view.star.tips:
			for i in clampi(trail.size() - 12, 0, 4): trail.pop_front()
	if elapsed >= 20.0:
		print("Demo end")
		get_tree().quit()
