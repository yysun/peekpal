# Icon-only project lock at the start of the desktop status bar.
extends Button
var project_name := ""

func setup(project: String, label: String) -> void:
	project_name = label if label != "" else project
	custom_minimum_size = Vector2(42,42)
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	toggle_mode = true
	focus_mode = Control.FOCUS_NONE
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for state in ["normal","hover","pressed","hover_pressed"]:
		var box := StyleBoxFlat.new()
		box.bg_color = Color(1,1,1,0.14 if state.contains("hover") else 0)
		box.set_corner_radius_all(12)
		add_theme_stylebox_override(state,box)
	# Avoid creating a tooltip under the cursor as photo mode closes.
	mouse_entered.connect(func():
		tooltip_text = ("Unlock to show active chats across projects" if button_pressed else "Lock to this project and its worktrees") + "\n" + project)
	mouse_exited.connect(func(): tooltip_text = "")
	toggled.connect(func(_locked): tooltip_text = "")

func _draw() -> void:
	draw_set_transform(Vector2.ZERO,0,Vector2(0.8,0.8))
	var ink := Color("#dae6f5")
	# A raised, open shackle and a solid closed lock also differ without color.
	var y := 23 if button_pressed else 19
	draw_arc(Vector2(26,y),8,PI,TAU,24,ink,3.2,true)
	draw_line(Vector2(18,y),Vector2(18,27),ink,3.2,true)
	if button_pressed: draw_line(Vector2(34,y),Vector2(34,27),ink,3.2,true)
	var body := StyleBoxFlat.new()
	body.bg_color = ink
	body.draw_center = button_pressed
	body.border_color = ink
	body.set_border_width_all(3)
	body.set_corner_radius_all(5)
	draw_style_box(body,Rect2(12,24,28,20))
	var keyhole := Color("#20344f") if button_pressed else ink
	draw_circle(Vector2(26,32),2.7,keyhole,true,-1,true)
	draw_line(Vector2(26,33),Vector2(26,38),keyhole,3,true)
