# Godot 4.8 puts arguments between double quotes in a shell command without escaping them.
# A folder name such as $(command) must stay a name. Start every program here.
extends RefCounted
static var special := RegEx.create_from_string(r'[\\"$`]')

static func run(program: String, args: Array, output := []) -> int:
	return OS.execute(program, args.map(func(a): return special.sub(str(a), "\\$0", true)), output)
