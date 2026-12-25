# On macOS Godot 4.8 puts arguments between double quotes in a shell command without escaping them.
# A folder name such as $(command) must stay a name. Start every program here.
extends RefCounted
static var special := RegEx.create_from_string(r'[\\"$`]')

static func run(program: String, args: Array, output := []) -> int:
	if OS.get_name() == "Windows":
		if not program.is_absolute_path(): return -1
		return OS.execute(program,args,output)
	return OS.execute(program, args.map(func(a): return special.sub(str(a), "\\$0", true)), output)

# Use a pipe for the location helper so a permission dialog never blocks the render thread.
static func start(program: String) -> Dictionary:
	if not program.is_absolute_path(): return {}
	return OS.execute_with_pipe(program, [])
