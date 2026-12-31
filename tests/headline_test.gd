extends SceneTree

# Headless Godot cannot read pixels. Keep the real label swaps and timing.
class TestType extends "res://type_view.gd":
	func sample(b: Dictionary, _text: String, _pos: Vector2, _wide: float, _lines: int) -> Dictionary:
		return {"tex":b.tex, "lines":1, "lh":80.0, "right":300.0, "h":80.0}

func _initialize() -> void:
	run.call_deferred()

# Measure real wrapped labels even though the particle sampling above is stubbed.
func check_layout(host, v) -> bool:
	var n = host.narrator
	n.model = ""
	var opening := "The headline and four topics still load from the saved story."
	var english := (opening + " " + "The next update will mention what changed and what is still open. ".repeat(5)).left(300)
	var chinese := "检查最新进度能否完整显示。".repeat(25).left(300)
	var single := "The latest report on the test results and the remaining work ".repeat(5).left(300)
	for text in [opening, english, chinese, single]:
		v.display_headline(text)
		v.show_story(v.queue.pop_front())
		var split: bool = text == english or text == chinese
		var parts := ["head", "detail"] if split else ["head"]
		var bottom := 0.0
		var total := 0
		var shown := ""
		for id in parts:
			var b: Dictionary = v.blocks[id]
			var label: Label = b.pair[0]
			var lines := label.get_line_count()
			if lines > label.max_lines_visible or label.position.y < bottom: return false
			if id == "detail" and b.size >= v.blocks.head.size: return false
			bottom = label.position.y + lines * (label.get_line_height() + label.get_theme_constant("line_spacing")) + b.tight
			total += lines
			shown += label.text
		if shown.replace(" ", "") != text.replace(" ", "") or bottom + 70.0 > v.act.river(): return false
		if text != opening and total <= 2: return false
		if text == english and v.blocks.head.text != opening: return false
	v.display_headline(english, [], "", "user")
	v.show_story(v.queue.pop_front())
	if v.blocks.detail.pair[0].get_theme_color("font_color") != v.act.YOU: return false
	v.display_headline("Tests passed")
	v.show_story(v.queue.pop_front())
	if v.blocks.head.size != 132 or v.blocks.detail.text != "": return false
	n.model = "test"
	var topics := []
	for i in 4:
		topics.append({"name":"Topic %d" % i, "changed":"Tests passed.", "open":"Confirm installation and launch status."})
	for count in [4, 3]:
		v.display_headline("Updated", topics.slice(0, count))
		v.show_story(v.queue.pop_front())
		for i in count:
			var change: Label = v.blocks["c%d" % i].pair[0]
			if change.get_theme_font("font") != v.sans: return false
			var height := change.max_lines_visible * (change.get_line_height() + change.get_theme_constant("line_spacing"))
			if change.position.y + height > v.blocks["o%d" % i].pair[0].position.y: return false
		var follow: Label = v.blocks.o0.pair[0]
		if v.blocks.head.pair[0].max_lines_visible != 2 or follow.get_theme_font_size("font_size") < 27: return false
		if follow.get_line_count() > follow.max_lines_visible or follow.max_lines_visible != 3: return false
		if follow.position.y + 3 * (follow.get_line_height() + follow.get_theme_constant("line_spacing")) > v.act.river(): return false
	return true

func run() -> void:
	var host = load("res://main.tscn").instantiate()
	root.add_child(host)
	host.client.up = true
	var n = host.narrator
	n.model = "test"
	n.asked_at = 1
	var burst := ["Checking", "Checking", "Verified"]
	for key in ["plane", "kart", "voyage", "live-type"]:
		n.story.headline = ""
		host.select_view(key, true)
		if key == "live-type":
			# The window lock outlives the swapped view, just as in select_view.
			host.status_bar.remove_child(host.project_lock)
			host.view.free()
			host.view = TestType.new()
			host.add_child(host.view)
			host.status_bar = host.StatusBar.new(host.view.foot,host.music,host.project_lock)
		var v = host.view
		v.awake = 1.0
		n.story.streams.assign([{"name":"Topic","changed":"First","open":""}])
		for text in burst:
			n.story.headline = text
			if text == "Verified": n.story.streams[0].changed = "Last"
			n.summary_queued.emit()
			n.changed.emit()
		var previous = null
		for i in burst.size():
			if host.showing.text != burst[i] or host.headlines.size() != 2-i: return quit(1)
			if host.showing.points[0].changed != ("Last" if i == 2 else "First"): return quit(2)
			match key:
				"plane", "kart":
					var h = v.pops.heads[-1]
					if h.name != burst[i]: return quit(3)
					if key == "plane":
						if i == 1 and (h.root != previous or h.beam != 0.0): return quit(4)
						v.check_headline = false
					elif h.root == previous: return quit(5)
					previous = h.root
				"voyage":
					v.tell(0.0)
					var h = v.road.headline()
					if h.story.head != burst[i] or h.root == previous: return quit(6)
					previous = h.root
				"live-type":
					v.show_story(v.queue.pop_front())
					if v.blocks.head.text != burst[i] or v.blocks.head.pair[0] == previous: return quit(7)
					previous = v.blocks.head.pair[0]
			if v.headline_ready(): return quit(8)
			if key in ["plane", "kart"]: v.pops.heads[-1].age += 10.0
			else: v.clock = v.busy_until + 0.1
			host.advance_delivery()
		if not host.showing.is_empty(): return quit(9)
	if not check_layout(host, host.view): return quit(18)
	# Switching midway must restore the active item, not the newest generated result.
	n.story.streams.clear()
	for topic in ["UI", "Playback controls", "Tests", "Documentation"]:
		n.story.streams.append({"name":topic, "changed":"Updated", "open":""})
	host.select_view("plane")
	var parts = host.view.pops.heads[-1].parts
	if parts.get_child_count() != 8: return quit(13)
	for i in range(0, 8, 2):
		var dot = parts.get_child(i)
		var label = parts.get_child(i + 1)
		if dot.position.x != parts.get_child(0).position.x: return quit(14)
		if label.position.x != parts.get_child(1).position.x or label.mesh.horizontal_alignment != HORIZONTAL_ALIGNMENT_LEFT: return quit(15)
	# After an update the untouched points are dim, and a new one has a larger star. Without marks all look the same.
	var look := func() -> Array:
		var all: Node3D = host.view.pops.heads[-1].parts
		return range(0, all.get_child_count(), 2).map(func(i): return [all.get_child(i).mesh.radius, all.get_child(i + 1).material_override.get_shader_parameter("face").length()])
	var plain: Array = look.call()
	n.story.news = {1:"updated", 3:"new"}
	host.display_live()
	var marked: Array = look.call()
	for i in 4:
		if (marked[i][0] > plain[i][0]) != (i == 3) or (marked[i][1] < plain[i][1]) != (i in [0,2]): return quit(16)
	n.story.news = {}
	host.display_live()
	if look.call() != plain: return quit(17)
	for text in burst:
		n.story.headline = text
		n.summary_queued.emit()
		n.changed.emit()
	host.select_view("kart")
	if host.view.pops.heads[-1].name != "Checking" or host.headlines.size() != 2: return quit(10)
	for text in burst.slice(1):
		host.view.pops.heads[-1].age = 10.0
		host._process(0.01)
		if host.view.pops.heads[-1].name != text: return quit(11)
	n.choose("")
	if not host.showing.is_empty() or not host.headlines.is_empty(): return quit(12)
	print("ordered headlines passed")
	quit()
