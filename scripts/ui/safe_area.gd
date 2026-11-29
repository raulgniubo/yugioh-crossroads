class_name SafeArea
extends RefCounted
## (0.96.0) The part of a phone's or tablet's screen that nothing is drawn under: the notch, the
## rounded corners, the bar at the bottom of an iPhone. On a computer it is the whole window and
## nothing here changes anything.


## The margins (left, top, right, bottom) the screen's own edges take, in the UI's units
## (the game is laid out at 1920x1080 and stretched).
static func insets() -> Vector4:
	var p := _pretend()
	if p != Vector4.ZERO and not Device.real_mobile():
		# (dev) a pretend notch: what a phone's black side bars (see `fit_phone`) take is not counted
		var tree0 := Engine.get_main_loop() as SceneTree
		if tree0 != null and tree0.root.content_scale_aspect == Window.CONTENT_SCALE_ASPECT_KEEP:
			return Vector4(0, 0, 0, p.w)
		return p
	if not Device.real_mobile():
		return Vector4.ZERO
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		return Vector4.ZERO
	var safe := Rect2(DisplayServer.get_display_safe_area())
	if safe.size.x <= 0:
		return Vector4.ZERO
	# From the screen's pixels to the UI's units, black bars and all.
	var inv := tree.root.get_final_transform().affine_inverse()
	var a: Vector2 = inv * safe.position
	var b: Vector2 = inv * safe.end
	var vis := tree.root.get_visible_rect()
	return Vector4(maxf(0.0, a.x - vis.position.x), maxf(0.0, a.y - vis.position.y),
		maxf(0.0, vis.end.x - b.x), maxf(0.0, vis.end.y - b.y))


## (0.96.0) A phone with a notch: the picture is kept to 16:9 in the middle, so the notch and the
## rounded corners sit on black bars instead of on the game. Tablets and computers keep the whole
## screen. (The screens are laid out for 1080 lines: made bigger on a phone, several of them no
## longer fit, so a phone shows them at their own size.)
static func fit_phone(root: Window) -> void:
	if not Device.phone():
		return
	var notch := false
	if Device.real_mobile():
		var safe := DisplayServer.get_display_safe_area()
		var scr := DisplayServer.screen_get_size()
		notch = safe.position.x > 0 or safe.end.x < scr.x
	else:
		notch = _pretend().x > 0 or _pretend().z > 0
	if notch:
		root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP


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
