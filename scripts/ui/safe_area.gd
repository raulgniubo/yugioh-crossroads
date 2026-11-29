class_name SafeArea
extends RefCounted
## (0.96.0) The part of a phone's or tablet's screen that nothing is drawn under: the notch, the
## rounded corners, the bar at the bottom of an iPhone. On a computer it is the whole window and
## nothing here changes anything.


## The margins (left, top, right, bottom) the screen's own edges take, in the UI's units
## (the game is laid out at 1920x1080 and stretched).
static func insets() -> Vector4:
	var p := _pretend()
	if p != Vector4.ZERO:
		return p
	if not Device.real_mobile():
		return Vector4.ZERO
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		return Vector4.ZERO
	var win := DisplayServer.window_get_size()
	var safe := DisplayServer.get_display_safe_area()
	if win.x <= 0 or win.y <= 0 or safe.size.x <= 0:
		return Vector4.ZERO
	var vis := tree.root.get_visible_rect().size          # the UI's size after stretching
	var k := vis.x / float(win.x)
	return Vector4(safe.position.x, safe.position.y, win.x - safe.end.x, win.y - safe.end.y) * k


## Keep a full-screen margin box clear of the screen's edges: each side gets at least `least`.
static func fit(m: MarginContainer, least := 0.0) -> void:
	var i := insets()
	m.add_theme_constant_override("margin_left", int(maxf(least, i.x + (least if i.x > 0 else 0.0) * 0.5)))
	m.add_theme_constant_override("margin_top", int(maxf(least, i.y)))
	m.add_theme_constant_override("margin_right", int(maxf(least, i.z + (least if i.z > 0 else 0.0) * 0.5)))
	m.add_theme_constant_override("margin_bottom", int(maxf(least, i.w)))


## Dev: --safe-area=left,top,right,bottom (in UI units) to see a notch on a computer.
static func _pretend() -> Vector4:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--safe-area="):
			var v := a.trim_prefix("--safe-area=").split(",")
			if v.size() == 4:
				return Vector4(float(v[0]), float(v[1]), float(v[2]), float(v[3]))
	return Vector4.ZERO
