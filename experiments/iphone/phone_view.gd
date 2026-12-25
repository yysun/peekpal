# The phone has no chat headlines. Show generic results even for successful commands.
extends "res://plane_view.gd"

func label(d: Dictionary) -> String:
	var name := str({"command":"command","edit":"edit","read":"read","search":"search","web":"web","agent":"helper"}.get(d.kind,"tool"))
	return name if d.ok else name + " failed"
