# Build-time only. Sample the same local poses as the iPhone's Plane view.
extends SceneTree
const Stunts := preload("res://stunts.gd")
const Wind := preload("res://crosswind.gd")
const EngineSound := preload("res://engine.gd")
const Cues := preload("res://cues.gd")
const RATE := 60
func record(body: Node3D, track: Array) -> void:
	var p := body.position
	var r := body.rotation
	for n in [p.x,p.y,p.z,r.x,r.y,r.z]: track.append(roundi(n * 10000.0))

func _initialize() -> void:
	var body := Node3D.new()
	var tracks := {}
	for move in Stunts.DURATION.merged({"waggle":Stunts.WAGGLE}):
		var duration: float = Stunts.DURATION.get(move,Stunts.WAGGLE)
		var steps := roundi(duration * RATE)
		var samples := []
		for i in steps + 1:
			Stunts.pose(body,move,float(i)/steps,0.0)
			record(body,samples)
		tracks[move] = samples
	var gust := Wind.new()
	gust.start()
	gust.side = 1.0
	var wind := []
	for i in ceili(Wind.DURATION * RATE) + 1:
		body.transform = Transform3D.IDENTITY
		gust.elapsed = float(i)/RATE
		gust.step(0.0,body)
		record(body,wind)
	tracks.wind = wind
	var file := FileAccess.open("res://poses.json",FileAccess.WRITE)
	file.store_string(JSON.stringify({"audio":{"motor":Marshalls.raw_to_base64(EngineSound.make_loop(false).data),
		"wind":Marshalls.raw_to_base64(EngineSound.make_loop(true).data),"rate":EngineSound.RATE,"levels":Cues.LEVEL,"gaps":Cues.GAP},
		"tracks":tracks,"rate":RATE,"cooldown":Stunts.COOLDOWN,
		"gap":Stunts.SHOW_GAP,"signals":Stunts.SIGNALS,"twists":Stunts.TWISTS,"finishes":Stunts.FINISHES,
		"delay":Wind.WIND_START,"warning":Wind.WARNING_LEAD,"gust":Wind.DURATION}))
	file.close()
	gust.free()
	body.free()
	quit()
