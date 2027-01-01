# On macOS Godot 4.8 puts arguments between double quotes in a shell command without escaping them.
# A folder name such as $(command) must stay a name. Start every program here.
extends RefCounted
static var launch := Mutex.new()
static var running := 0
static var special := RegEx.create_from_string(r'[\\"$`]')

static func run(program: String, args: Array, output := []) -> int:
	if OS.get_name() == "Windows":
		if not program.is_absolute_path(): return -1
		return OS.execute(program,args,output)
	# A voice server forked while OS.execute opens its pipe can inherit the
	# write end and keep the scan waiting for EOF for the server's lifetime.
	# Count overlapping calls without holding the mutex while commands run.
	launch.lock()
	running += 1
	launch.unlock()
	var status := OS.execute(program, args.map(func(a): return special.sub(str(a), "\\$0", true)), output)
	launch.lock()
	running -= 1
	launch.unlock()
	return status

# The Mac voice already retries on its next connection poll. Never stall the UI on a scan.
static func start_when_idle(program: String, args: Array) -> Dictionary:
	launch.lock()
	var pipe := start(program, args) if running == 0 else {}
	launch.unlock()
	return pipe

# Use a pipe so a permission dialog or a slow program never blocks the render thread.
# execute_with_pipe passes argv directly on macOS. Send private text only over stdin.
static func start(program: String, args := []) -> Dictionary:
	if not program.is_absolute_path(): return {}
	return OS.execute_with_pipe(program, args)
