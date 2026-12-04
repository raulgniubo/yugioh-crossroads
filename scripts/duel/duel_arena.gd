class_name DuelArena
extends CityBuilder
## The world around the duel field: a different place for every field theme.
## Mostly seen during the opening fly-in and the low attack / ace camera shots.

var _spin: Array[Node3D] = []
var _bob: Array = []  # [node, base_y, speed]


func build_arena(t: Dictionary) -> void:
	_build(t)
	_weld()


## An arena is hundreds of plain boxes (rows of seats, steps, walls), each its own draw call, and
## each drawn again in every shadow pass. Boxes that never move and share a material are welded
## into one mesh. It looks the same and draws in a handful of calls.
func _weld() -> void:
	var moving := {}
	for n in _spin:
		moving[n] = true
	for b in _bob:
		moving[b[0]] = true
	for n in _spin_z:
		moving[n] = true
	_weld_tree(self, moving)


## Weld inside this node, then inside every still group of pieces under it (a light tower, a row
## of banners). Anything that turns or bobs, and everything under it, is left alone.
func _weld_tree(holder: Node3D, moving: Dictionary) -> void:
	_weld_in(holder, moving)
	for n in holder.get_children():
		if n.get_class() == "Node3D" and n.get_script() == null and not moving.has(n) and not n.has_meta("spin") and not n.has_meta("spin_z"):
			_weld_tree(n as Node3D, moving)


func _weld_in(holder: Node3D, moving: Dictionary) -> void:
	var groups := {}
	for n in holder.get_children():
		var mi := n as MeshInstance3D
		if mi == null or moving.has(mi) or mi.mesh == null or mi.mesh.get_surface_count() != 1 or mi.get_child_count() > 0 or mi.get_script() != null or not mi.visible or mi.has_meta("keep") or mi.skeleton != NodePath("..") and mi.skin != null:
			continue
		var m: Material = mi.material_override if mi.material_override != null else mi.mesh.surface_get_material(0)
		if (Device.mobile() or Settings.device_lite()) and m is ShaderMaterial and (m as ShaderMaterial).shader != null and (m as ShaderMaterial).shader == CityBuilder._surf_shader and mi.transparency <= 0.0:
			# (0.97.0) A phone or tablet: pieces painted with the world's surface shader (it works
			# from where each point is in the world, so a welded piece looks the same) are welded
			# too, per material. 96 posts and 28 blocks were each their own draw call.
			var sk := "surf/%d/%d" % [m.get_instance_id(), mi.cast_shadow]
			if not groups.has(sk):
				groups[sk] = {"mat": m, "plain": false, "shadow": mi.cast_shadow, "nodes": []}
			(groups[sk]["nodes"] as Array).append(mi)
			continue
		var bm := m as BaseMaterial3D
		var glow_ok := (Device.mobile() or Settings.device_lite()) and bm != null and bm.emission_enabled
		if bm == null or (bm.emission_enabled and not glow_ok) or bm.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED or mi.transparency > 0.0 or bm.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED:
			continue
		# Plain painted pieces differ only in their color: the color goes into the mesh, and they
		# all share one material. Textured pieces are grouped by the material they already share.
		# (0.97.0, devices: glowing pieces too, only with the very material they share.)
		var plain: bool = bm.albedo_texture == null and bm.normal_texture == null and not bm.vertex_color_use_as_albedo and not glow_ok
		var key := ("plain/%.1f/%.1f/%d/%d" % [bm.roughness, bm.metallic, bm.cull_mode, mi.cast_shadow]) if plain else ("%d/%d" % [bm.get_instance_id(), mi.cast_shadow])
		if not groups.has(key):
			groups[key] = {"mat": bm, "plain": plain, "shadow": mi.cast_shadow, "nodes": []}
		(groups[key]["nodes"] as Array).append(mi)
	for key in groups:
		var nodes: Array = groups[key]["nodes"]
		if nodes.size() < 4:
			continue
		var plain: bool = groups[key]["plain"]
		var verts := PackedVector3Array()
		var norms := PackedVector3Array()
		var uvs := PackedVector2Array()
		var cols := PackedColorArray()
		var idx := PackedInt32Array()
		for node in nodes:
			var mi := node as MeshInstance3D
			var a: Array = mi.mesh.surface_get_arrays(0)
			var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var nn = a[Mesh.ARRAY_NORMAL]
			var uu = a[Mesh.ARRAY_TEX_UV]
			var ii = a[Mesh.ARRAY_INDEX]
			var xf: Transform3D = mi.transform
			var nb: Basis = xf.basis.inverse().transposed()
			var base := verts.size()
			var m2: Material = mi.material_override if mi.material_override != null else mi.mesh.surface_get_material(0)
			var col: Color = (m2 as BaseMaterial3D).albedo_color if plain else Color.WHITE
			for k in v.size():
				verts.append(xf * v[k])
				norms.append((nb * (nn[k] as Vector3)).normalized() if nn != null and k < nn.size() else Vector3.UP)
				uvs.append(uu[k] if uu != null and k < uu.size() else Vector2.ZERO)
				cols.append(col)
			if ii != null and ii.size() > 0:
				for k in ii:
					idx.append(base + int(k))
			else:
				for k in v.size():
					idx.append(base + k)
		var arrs := []
		arrs.resize(Mesh.ARRAY_MAX)
		arrs[Mesh.ARRAY_VERTEX] = verts
		arrs[Mesh.ARRAY_NORMAL] = norms
		arrs[Mesh.ARRAY_TEX_UV] = uvs
		arrs[Mesh.ARRAY_COLOR] = cols
		arrs[Mesh.ARRAY_INDEX] = idx
		var am := ArrayMesh.new()
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrs)
		var one := MeshInstance3D.new()
		one.mesh = am
		var shared = groups[key]["mat"]
		if plain:
			shared = shared.duplicate()
			shared.albedo_color = Color.WHITE
			shared.vertex_color_use_as_albedo = true
			shared.vertex_color_is_srgb = true
		one.material_override = shared
		one.cast_shadow = groups[key]["shadow"]
		holder.add_child(one)
		for node in nodes:
			if (node as Node).get_parent():
				(node as Node).get_parent().remove_child(node)
			(node as Node).queue_free()


func _build(t: Dictionary) -> void:
	_build_field(t)
	_onlookers(str(t.get("key", "crossroads")))


## People who stopped to watch, on every field: patches of ground beside and behind the field
## where a group stands, [x from, x to, z from, z to, how many]. The far side (z below zero) is
## the side the camera sees. The Duel Dome and the Academy arena have their stands instead.
const WATCHERS := {
	"battlecity": [[-7.0, -2.6, -12.4, -10.6, 9], [2.6, 7.0, -12.4, -10.6, 9], [-12.4, -9.8, -9.2, -6.6, 6], [9.8, 12.2, -8.2, -5.8, 5]],
	"satellite": [[-7.4, -2.6, -12.6, -10.6, 9], [2.6, 7.4, -12.6, -10.6, 8], [-11.6, -9.4, -7.6, -3.0, 6], [9.6, 11.8, -8.6, -4.6, 5]],
	"heartland": [[-8.0, -2.6, -13.0, -10.6, 12], [2.6, 8.0, -13.0, -10.6, 12], [-11.8, -9.4, -8.0, -2.8, 8], [9.4, 11.8, -8.0, -2.8, 8], [-11.8, -9.6, 2.8, 6.4, 5], [9.6, 11.8, 2.8, 6.4, 5]],
	"reddorm": [[-7.0, -2.8, -12.0, -10.4, 7], [2.8, 7.0, -12.0, -10.4, 7]],
	"pier": [[-11.6, -9.6, -7.2, -5.2, 4], [9.6, 11.6, -7.6, -4.6, 5]],
	"campus": [[-8.0, -3.2, -12.6, -10.6, 11], [3.2, 8.0, -12.6, -10.6, 11], [-12.0, -9.6, -7.6, -2.6, 8], [9.6, 12.0, -7.6, -2.6, 8], [-11.8, -9.8, 2.6, 6.0, 4], [9.8, 11.8, 2.6, 6.0, 4]],
	"meadow": [[-7.0, -3.0, -12.2, -10.8, 5], [3.0, 7.0, -12.2, -10.8, 5], [-11.6, -9.8, -6.0, -3.0, 3]],
	"tide": [[-7.0, -3.0, -12.2, -10.8, 5], [3.0, 7.0, -12.2, -10.8, 4], [9.8, 11.6, -6.0, -3.0, 3]],
	"ruins": [[-6.6, -3.0, -12.0, -10.8, 4], [3.0, 6.6, -12.0, -10.8, 4]],
	"peak": [[-6.0, -3.0, -11.8, -10.8, 3], [3.0, 6.0, -11.8, -10.8, 3]],
	"volcano": [[-6.0, -3.0, -11.8, -10.8, 3], [3.0, 6.0, -11.8, -10.8, 3]],
	"shadow": [[-8.0, -2.6, -13.0, -10.8, 10], [2.6, 8.0, -13.0, -10.8, 10], [-12.0, -9.8, -7.0, -2.6, 6], [9.8, 12.0, -7.0, -2.6, 6]],
	"crossroads": [[-7.6, -2.6, -12.6, -10.6, 9], [2.6, 7.6, -12.6, -10.6, 9], [-11.6, -9.6, -7.2, -2.8, 5], [9.6, 11.6, -7.2, -2.8, 5]],
}


func _onlookers(key: String) -> void:
	if not WATCHERS.has(key):
		return
	# In the shadows nobody shows their colors: the same shapes, all in the dark.
	var dark: Array = [Color(0.1, 0.05, 0.16, 0.0), Color(0.14, 0.06, 0.2, 0.0), Color(0.07, 0.04, 0.1, 0.0)] if key == "shadow" else []
	var patches: Array = WATCHERS[key]
	for pi in patches.size():
		var pt: Array = patches[pi]
		if key in ["shadow", "crossroads"]:
			# Out here there is no ground past the field: each group has a rock of its own to
			# stand on, hanging in the dark like the others.
			var isle := Node3D.new()
			isle.position = Vector3((float(pt[0]) + float(pt[1])) / 2.0, 0, (float(pt[2]) + float(pt[3])) / 2.0)
			isle.scale = Vector3((float(pt[1]) - float(pt[0])) / 2.0 + 0.9, 1.0, (float(pt[3]) - float(pt[2])) / 2.0 + 0.9)
			add_child(isle)
			var dim: bool = key == "shadow"
			cyl(0.98, 0.2, 2.6, Vector3(0, -1.5, 0), mat(Color(0.1, 0.07, 0.14) if dim else Color(0.18, 0.2, 0.26), 0.9), isle, 9)
			cyl(1.0, 0.98, 0.2, Vector3(0, -0.11, 0), mat(Color(0.16, 0.1, 0.22) if dim else Color(0.12, 0.3, 0.32), 0.8), isle, 9)
		var rng := RandomNumberGenerator.new()
		rng.seed = 900 + pi * 17 + key.length()
		var spots: Array = []
		var tries := 0
		while spots.size() < int(pt[4]) and tries < 400:
			tries += 1
			var p := Vector3(rng.randf_range(float(pt[0]), float(pt[1])), 0.0, rng.randf_range(float(pt[2]), float(pt[3])))
			# Nobody stands in anybody else.
			var free := true
			for o in spots:
				if (o[0] as Vector3).distance_to(p) < 0.62:
					free = false
			if free:
				spots.append([p, atan2(-p.x, -p.z)])
		_fans(spots, 300 + pi * 7, dark)


## A spot for the camera to look at the people watching: [from, at], or [] if nobody is.
## `far_only` keeps to the groups on the far side and the flanks (the ones not behind you).
func crowd_view() -> Array:
	var best := []
	var most := 0
	for g in _crowd_at:
		var c: Vector3 = g[0]
		if c.z > 2.0:
			continue
		if int(g[1]) > most:
			most = int(g[1])
			best = [c]
	if best.is_empty():
		return []
	var at: Vector3 = best[0]
	var flat := Vector3(at.x, 0, at.z)
	var dir := flat.normalized()
	# From the other side of the middle, across the field: the monsters in front, the people
	# behind them. A little off the straight line, so it reads as a glance and not a portrait.
	var from := -dir * 3.4 + Vector3(0, 3.0 + at.y * 0.5, 0) + Vector3(-dir.z, 0, dir.x) * 2.2
	return [from, at + Vector3(0, 0.9, 0)]


func _build_field(t: Dictionary) -> void:
	theme = t
	make_solid = false
	var key := str(t.get("key", "crossroads"))
	match key:
		"battlecity":
			if FieldThemes.has_place("battlecity"):
				_street()
				_light_windows(1.0)
				return
			_land(Vector2(34, 28))
			_rooftop()
			_rooftop_extras()
		"kaibacorp":
			_land(Vector2(80, 80))
			_dome()
			_dome_extras()
		"academy":
			_land(Vector2(80, 80))
			_academy()
			_hall_extras()
		"satellite":
			_land(Vector2(180, 180))
			_junkyard()
			_junk_extras()
		"heartland":
			_land(Vector2(180, 180))
			_heartland()
		"reddorm":
			_reddorm()
			return
		"bluehall":
			_bluehall()
			return
		"highway":
			_highway()
			_light_windows(1.0)
			return
		"pier":
			_pier()
			return
		"campus", "meadow", "volcano", "peak", "ruins", "tide":
			_wild(key)
			if FieldThemes.has_place(key):
				_wild_place(key)
			return
		"shadow":
			_void()
			_stone_rim(Color(0.12, 0.06, 0.18))
			if FieldThemes.has_place(key):
				_shadow_place()
			return
		_:
			_void()
			if key == "crossroads" and FieldThemes.has_place(key):
				_signpost(Vector3(-5.1, 0, 1.72))
	_stage_ring()
	_light_windows(0.5 if key in ["satellite", "heartland"] else 1.0)


## The ground the field is painted on, running out as far as `size`: the same surface as the
## mat, so the mat is simply the marked-out part of the floor.
func _land(size: Vector2, at := Vector3(0, -0.03, 0), haze := 0.85) -> MeshInstance3D:
	var ground := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = size
	ground.mesh = pm
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode unshaded;
uniform int surface = 1;
uniform vec2 size = vec2(100.0);
uniform vec2 shift = vec2(0.0);
uniform float haze_amount = 0.85;
uniform vec3 haze : source_color = vec3(0.8, 0.9, 1.0);
""" + FieldThemes.GROUND_GLSL + """
void fragment() {
	vec2 p = (UV - 0.5) * size + shift;
	vec3 col = ground_sun(ground_art(ground_detail(ground_color(p, surface, TIME), p), p, TIME), p, TIME) * 0.92;
	col *= 1.0 - 0.3 * smoothstep(5.0, 15.0, length(p * vec2(0.72, 1.15)));
	float far = smoothstep(26.0, 120.0, length(p));
	ALBEDO = mix(col, haze, far * haze_amount);
}
"""
	var gm := ShaderMaterial.new()
	gm.shader = FieldThemes.shader_for(FieldThemes.with_shadows(sh.code))
	FieldThemes.detail_into(gm, int(theme.get("surface", 1)))
	ground.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	gm.set_shader_parameter("surface", int(theme.get("surface", 1)))
	gm.set_shader_parameter("size", size)
	gm.set_shader_parameter("shift", Vector2(at.x, at.z))
	gm.set_shader_parameter("haze_amount", haze)
	gm.set_shader_parameter("haze", theme["fog"])
	ground.material_override = gm
	ground.position = at
	add_child(ground)
	return ground


## People watching from given spots: [position, which way they face].
func _fans(spots: Array, seed := 9, colors: Array = [], seated := false) -> void:
	if spots.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	# On the ground they stand (with legs); on a bench, a crate or a step they sit.
	var low := true
	var mid := Vector3.ZERO
	for sp in spots:
		mid += sp[0] as Vector3
		if absf((sp[0] as Vector3).y) > 0.2:
			low = false                 # on a bench (higher)
	if seated:
		low = false                     # sitting on the ground (a picnic rug): the seated figure, set on it
	_crowd_at.append([mid / float(spots.size()), spots.size()])
	mm.mesh = _stand_mesh() if low else _fan_mesh()
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var palette: Array = colors if not colors.is_empty() else theme.get("crowd", [Color("e0533f"), Color("3f7be0"), Color("e8e8ee"), Color("2b2b33"), Color("f0c040"), Color("3fbf8a"), Color("8a4fd9"), Color("d9d2c4"), Color("26364f")])
	mm.instance_count = spots.size()
	for i in spots.size():
		var sc := rng.randf_range(0.9, 1.12)
		var bs := Basis(Vector3.UP, float(spots[i][1]) + rng.randf_range(-0.2, 0.2)).scaled(Vector3(sc, sc * rng.randf_range(0.92, 1.08), sc))
		mm.set_instance_transform(i, Transform3D(bs, spots[i][0]))
		mm.set_instance_color(i, (palette[rng.randi() % palette.size()] as Color).darkened(rng.randf() * 0.25))
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mmi)


## A row of onlookers from a to b, all turned toward the middle of the field.
func _fan_row(a: Vector3, b: Vector3, n: int, seed := 9, seated := false) -> void:
	var spots: Array = []
	var rng := RandomNumberGenerator.new()
	rng.seed = seed * 7 + n
	for i in n:
		var p := a.lerp(b, (i + rng.randf_range(0.2, 0.8)) / n)
		spots.append([p, atan2(-p.x, -p.z)])
	_fans(spots, seed, [], seated)


## A string of little flags from a to b, sagging in the middle.
func _bunting(a: Vector3, b: Vector3, cols: Array, n := 14) -> void:
	for i in n:
		var t := (i + 0.5) / n
		var p := a.lerp(b, t) - Vector3(0, sin(t * PI) * 0.7, 0)
		var f := box(Vector3(0.34, 0.42, 0.02), p - Vector3(0, 0.2, 0), mat(cols[i % cols.size()], 0.8), false)
		f.rotation.y = atan2(b.x - a.x, b.z - a.z) + PI / 2.0
		f.rotation.z = 0.2 * sin(i * 1.7)
	var rope := box(Vector3(0.025, 0.025, a.distance_to(b)), (a + b) / 2.0 - Vector3(0, 0.3, 0), mat(Color(0.2, 0.18, 0.16), 0.8), false)
	rope.look_at_from_position(rope.position, b - Vector3(0, 0.3, 0))


## A flag on a pole, the cloth held out flat enough to read from above.
func _flag(at: Vector3, col: Color, height := 4.2, yaw := 0.0) -> void:
	cyl(0.05, 0.07, height, at + Vector3(0, height / 2.0, 0), mat(Color(0.75, 0.76, 0.8), 0.35, 0.7), null, 8)
	var cloth := box(Vector3(1.7, 0.03, 1.0), at + Vector3(0.9 * cos(yaw), height - 0.55, -0.9 * sin(yaw)), mat(col, 0.8), false)
	cloth.rotation.y = yaw
	cloth.rotation.x = 0.5
	var trim := box(Vector3(1.7, 0.035, 0.14), at + Vector3(0.9 * cos(yaw), height - 0.55, -0.9 * sin(yaw)), mat(Color(0.95, 0.9, 0.75), 0.8), false)
	trim.rotation.y = yaw
	trim.rotation.x = 0.5


# ------------------------------------------------------------------ what stands by the field

## Duel hall: the three dorms sit along the sidelines behind low boards in their colors.
func _hall_extras() -> void:
	var cols := [Color("d02030"), Color("f0c040"), Color("3070e0")]
	for sx: float in [-1.0, 1.0]:
		for k in 3:
			var z := -3.0 + k * 3.0
			var col: Color = cols[(k + (0 if sx < 0.0 else 1)) % 3]
			box(Vector3(0.18, 0.7, 2.7), Vector3(sx * 8.0, 0.35, z), mat(col, 0.6), false)
			box(Vector3(0.22, 0.06, 2.74), Vector3(sx * 8.0, 0.72, z), mat(Color(0.95, 0.92, 0.85), 0.5), false)
			# A bench of students behind each board.
			box(Vector3(0.5, 0.42, 2.5), Vector3(sx * 9.0, 0.21, z), mat(Color(0.3, 0.2, 0.14), 0.6), false)
			theme["crowd"] = [col, col.lightened(0.2), col.darkened(0.2), Color("e8e8ee")]
			_fan_row(Vector3(sx * 9.0, 0.42, z - 1.1), Vector3(sx * 9.0, 0.42, z + 1.1), 4, 20 + k + int(sx) * 5)
		theme.erase("crowd")
	for k in 3:
		_flag(Vector3(-4.6 + k * 4.6, 0, -8.2), cols[k], 5.0, 0.0)
	# A referee's table with a bell on the near side line.
	box(Vector3(1.6, 0.74, 0.7), Vector3(-9.6, 0.37, 5.2), mat(Color(0.86, 0.84, 0.8), 0.6), false)
	cyl(0.12, 0.16, 0.14, Vector3(-9.6, 0.82, 5.2), mat(Color(0.9, 0.74, 0.3), 0.3, 0.8), null, 12)


func _dome_extras() -> void:
	# Camera crews and floor lights along the sidelines, crash barriers behind them.
	var steel := mat(Color(0.5, 0.55, 0.65), 0.35, 0.8)
	for sx: float in [-1.0, 1.0]:
		for k in 5:
			var z := -4.2 + k * 2.1
			box(Vector3(0.12, 0.9, 1.9), Vector3(sx * 8.9, 0.45, z), steel, false)
			box(Vector3(0.14, 0.2, 1.9), Vector3(sx * 8.9, 0.75, z), glow_mat(theme["accent"], 1.2), false)
		for k in 3:
			var at := Vector3(sx * 7.9, 0, -3.0 + k * 3.0)
			cyl(0.2, 0.26, 0.16, at + Vector3(0, 0.08, 0), mat(Color(0.12, 0.13, 0.16), 0.4, 0.6), null, 12)
			cyl(0.16, 0.16, 0.03, at + Vector3(0, 0.17, 0), glow_mat(Color(0.85, 0.93, 1.0), 3.0), null, 12)
		_fan_row(Vector3(sx * 10.0, 0, -4.0), Vector3(sx * 10.0, 0, 4.0), 9, 31)


func _rooftop_extras() -> void:
	# Air units, a water tank, vents and cables: the clutter of a real roof, off to the sides.
	var metal := mat(Color(0.55, 0.57, 0.62), 0.4, 0.6)
	var dark := mat(Color(0.16, 0.16, 0.19), 0.6)
	for e in [[Vector3(-9.2, 0, -2.8), 1.5], [Vector3(-9.6, 0, 1.4), 1.2], [Vector3(9.4, 0, 2.6), 1.5], [Vector3(9.0, 0, -1.2), 1.1]]:
		var at: Vector3 = e[0]
		var sz: float = e[1]
		box(Vector3(sz, 0.9, sz * 0.8), at + Vector3(0, 0.45, 0), metal, false)
		cyl(sz * 0.3, sz * 0.3, 0.05, at + Vector3(0, 0.92, 0), dark, null, 14)
		for k in 4:
			box(Vector3(sz * 0.56, 0.02, 0.05), at + Vector3(0, 0.95, 0), metal, false).rotation.y = k * PI / 4.0
	for sx: float in [-1.0, 1.0]:
		var pipe := cyl(0.09, 0.09, 9.0, Vector3(sx * 8.1, 0.14, 0), mat(Color(0.5, 0.3, 0.2), 0.6, 0.4), null, 8)
		pipe.rotation.x = PI / 2.0
	cyl(1.3, 1.3, 2.2, Vector3(-11.8, 2.3, -6.0), mat(Color(0.45, 0.32, 0.22), 0.9), null, 14)
	cyl(0.0, 1.4, 0.7, Vector3(-11.8, 3.75, -6.0), mat(Color(0.3, 0.22, 0.16), 0.9), null, 14)
	for lx in [-0.8, 0.8]:
		for lz in [-0.8, 0.8]:
			cyl(0.07, 0.07, 1.2, Vector3(-11.8 + lx, 0.6, -6.0 + lz), dark, null, 6)
	_fan_row(Vector3(-8.6, 0, 5.6), Vector3(-11.5, 0, 3.0), 4, 41)
	_fan_row(Vector3(8.6, 0, -5.6), Vector3(11.5, 0, -3.4), 4, 42)


func _junk_extras() -> void:
	# Oil drums with fires in them, tyres, a wrecked car and a few locals on the sidelines.
	var drum := mat(Color(0.3, 0.2, 0.14), 0.7, 0.3)
	for e in [Vector3(-8.2, 0, -3.2), Vector3(8.3, 0, 3.0), Vector3(-8.6, 0, 3.8), Vector3(8.0, 0, -3.9)]:
		cyl(0.32, 0.32, 0.9, e + Vector3(0, 0.45, 0), drum, null, 12)
		cyl(0.26, 0.26, 0.04, e + Vector3(0, 0.9, 0), glow_mat(Color(1.0, 0.5, 0.12), 4.0), null, 12)
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.55, 0.2)
		l.light_energy = 2.2
		l.omni_range = 5.0
		l.position = e + Vector3(0, 1.3, 0)
		add_child(l)
	var rubber := mat(Color(0.06, 0.06, 0.07), 0.9)
	for e in [[Vector3(-9.4, 0, 0.4), 3], [Vector3(9.3, 0, -0.6), 4], [Vector3(-7.6, 0, 5.4), 2]]:
		for k in int(e[1]):
			var tyre := MeshInstance3D.new()
			var tm := TorusMesh.new()
			tm.inner_radius = 0.2
			tm.outer_radius = 0.42
			tyre.mesh = tm
			tyre.material_override = rubber
			tyre.position = (e[0] as Vector3) + Vector3(sin(k * 2.1) * 0.08, 0.11 + k * 0.21, cos(k * 1.3) * 0.08)
			add_child(tyre)
	if FieldThemes.has_place("satellite"):
		# (inside the duel's picture: one more drum fire by the track, tyres dropped where no card goes)
		var e2 := Vector3(-6.85, 0, 1.0)
		cyl(0.3, 0.3, 0.85, e2 + Vector3(0, 0.42, 0), drum, null, 12)
		cyl(0.25, 0.25, 0.04, e2 + Vector3(0, 0.85, 0), glow_mat(Color(1.0, 0.5, 0.12), 4.0), null, 12)
		var l2 := OmniLight3D.new()
		l2.light_color = Color(1.0, 0.55, 0.2)
		l2.light_energy = 2.0
		l2.omni_range = 4.5
		l2.position = e2 + Vector3(0, 1.2, 0)
		add_child(l2)
		for e in [[Vector3(-5.1, 0, -2.4), 1], [Vector3(6.75, 0, -2.2), 3], [Vector3(6.6, 0, 3.2), 2]]:
			for k in int(e[1]):
				var tyre := MeshInstance3D.new()
				var tm := TorusMesh.new()
				tm.inner_radius = 0.17
				tm.outer_radius = 0.36
				tyre.mesh = tm
				tyre.material_override = rubber
				tyre.position = (e[0] as Vector3) + Vector3(sin(k * 2.1) * 0.07, 0.1 + k * 0.19, cos(k * 1.3) * 0.07)
				add_child(tyre)
	var wreck := prop("sedan", Vector3(10.6, 0, 3.6), 2.3, 4.2)
	if wreck:
		wreck.rotation.z = 0.06
	_fan_row(Vector3(-10.4, 0, -2.4), Vector3(-10.0, 0, 2.6), 5, 51)
	_fan_row(Vector3(10.2, 0, -3.0), Vector3(10.6, 0, 0.8), 4, 52)


# ------------------------------------------------------------------ new places

## The lawn on the cliff beside the red dorm, at sunset: the plank dorm behind, the sea below,
## the volcano on the horizon, students watching from the grass.
func _reddorm() -> void:
	_land(Vector2(70, 64), Vector3(-6, -0.03, 2), 0.0)
	# The headland drops away on the far side and the right: rock, then the sea.
	var rock_m := surf("rock", Color(0.44, 0.36, 0.3))
	box(Vector3(70, 14, 2.0), Vector3(-6, -7.05, -29.2), rock_m, false)
	box(Vector3(2.0, 14, 64), Vector3(28.2, -7.05, 2), rock_m, false)
	box(Vector3(70, 14, 2.0), Vector3(-6, -7.05, 33.2), rock_m, false)
	box(Vector3(2.0, 14, 64), Vector3(-40.2, -7.05, 2), rock_m, false)
	for i in 14:
		rock(Vector3(-36.0 + i * 5.0, -1.2, -29.5 + sin(i * 2.3) * 1.2), Vector3(6.5, 4.5 + (i % 3), 5.0), rock_m, 70 + i, i * 0.9)
		rock(Vector3(28.6 + sin(i * 1.7), -1.4, -28.0 + i * 4.6), Vector3(5.0, 4.0 + (i % 2) * 1.5, 6.5), rock_m, 90 + i, i * 0.6)
	var sea := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(1400, 1400)
	sea.mesh = pm
	var wm := water_material(-4000.0)
	wm.set_shader_parameter("deep", Color(0.1, 0.22, 0.42))
	wm.set_shader_parameter("shallow", Color(0.6, 0.45, 0.4))
	sea.material_override = wm
	sea.position = Vector3(0, -12.0, 0)
	add_child(sea)
	# The dorm, up on the left behind the far duelist, lamps lit.
	plank_dorm(Vector3(-17.0, 0, -17.5), 0.5, Color("c8322a"), false)
	for k in 3:
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.8, 0.5)
		l.light_energy = 2.4
		l.omni_range = 7.0
		l.position = Vector3(-19.0 + k * 3.4, 4.6, -13.0 - k * 1.8)
		add_child(l)
	# The volcano, far off across the water, and the lighthouse on the point.
	var cone := cyl(10.0, 62.0, 46.0, Vector3(60, 10, -210), surf("rock", Color(0.3, 0.22, 0.24)), null, 22)
	cone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cyl(9.0, 9.0, 0.6, Vector3(60, 33.2, -210), glow_mat(Color(1.0, 0.4, 0.12), 3.0), null, 14)
	prop("lighthouse", Vector3(22.0, 0, -24.0), 0.0, 17.0, true)
	# Trees, a fence along the cliff edge, bunting from the dorm to a pole.
	for p in [Vector3(-13, 0, 9), Vector3(13.5, 0, -11), Vector3(-24, 0, 4), Vector3(17, 0, 10), Vector3(-30, 0, -8), Vector3(6, 0, -22)]:
		prop("sakura" if int(p.x) % 2 == 0 else "tree", p, p.x, 6.0, true)
	var wood := surf("wood", Color(0.42, 0.3, 0.2))
	for i in 26:
		var fx := -36.0 + i * 2.5
		box(Vector3(0.14, 1.1, 0.14), Vector3(fx, 0.55, -27.6), wood, false)
		box(Vector3(2.5, 0.1, 0.08), Vector3(fx + 1.25, 0.9, -27.6), wood, false)
		box(Vector3(2.5, 0.1, 0.08), Vector3(fx + 1.25, 0.5, -27.6), wood, false)
	for i in 22:
		var fz := -27.6 + i * 2.6
		box(Vector3(0.14, 1.1, 0.14), Vector3(26.6, 0.55, fz), wood, false)
		box(Vector3(0.08, 0.1, 2.6), Vector3(26.6, 0.9, fz + 1.3), wood, false)
	var reds := [Color("d9342b"), Color("fff0d8"), Color("f2a23a")]
	cyl(0.06, 0.08, 4.6, Vector3(8.6, 2.3, -6.4), wood, null, 8)
	cyl(0.06, 0.08, 4.6, Vector3(-8.6, 2.3, -6.4), wood, null, 8)
	_bunting(Vector3(-8.6, 4.5, -6.4), Vector3(8.6, 4.5, -6.4), reds, 22)
	_flag(Vector3(-8.2, 0, 4.6), Color("c8322a"), 4.4, 0.4)
	_flag(Vector3(8.2, 0, -4.6), Color("c8322a"), 4.4, PI + 0.4)
	# Students on picnic rugs and a bench, watching.
	theme["crowd"] = [Color("c8322a"), Color("d9483a"), Color("e8e8ee"), Color("b02822"), Color("f2c230"), Color("2f6fe0")]
	for e in [[Vector3(-8.6, 0, -1.6), Color("f2e8d0")], [Vector3(8.8, 0, 1.4), Color("e85a4a")], [Vector3(-9.2, 0, 2.6), Color("7ab8e8")]]:
		var at: Vector3 = e[0]
		var rug := box(Vector3(1.9, 0.02, 2.5), at + Vector3(0, 0.012, 0), mat(e[1], 0.95), false)
		rug.rotation.y = 0.2 * signf(at.x)
		_fan_row(at + Vector3(0, 0.03, -0.9), at + Vector3(0, 0.03, 0.9), 3, int(at.z * 10.0) + 60, true)
	box(Vector3(0.5, 0.45, 2.6), Vector3(9.4, 0.22, -2.6), wood, false)
	_fan_row(Vector3(9.4, 0.42, -3.6), Vector3(9.4, 0.42, -1.6), 3, 66)
	theme.erase("crowd")
	for i in 5:
		var basket := Vector3(-9.6 + (i % 2) * 18.6, 0, -0.4 + i * 0.9)
		cyl(0.18, 0.14, 0.2, basket + Vector3(0, 0.1, 0), surf("wood", Color(0.62, 0.46, 0.28)), null, 10)
	if FieldThemes.has_place("reddorm"):
		# (inside the duel's picture: the students' fire, a ring of stones round it, logs to sit on, the dorm's sign)
		var fire := Vector3(-6.9, 0, 2.3)
		var stone := surf("rock", Color(0.5, 0.47, 0.44))
		for q in 9:
			var a := q * TAU / 9.0
			_blob(fire + Vector3(cos(a) * 0.46, 0.07, sin(a) * 0.46), Vector3(0.2 + (q % 3) * 0.03, 0.15, 0.17), stone)
		for q in 3:
			var lg := cyl(0.05, 0.06, 0.62, fire + Vector3(0, 0.12, 0), wood, null, 7)
			lg.rotation = Vector3(PI / 2.0 - 0.35, q * TAU / 3.0, 0)
		cyl(0.0, 0.16, 0.42, fire + Vector3(0, 0.3, 0), glow_mat(Color(1.0, 0.55, 0.14), 3.4), null, 7)
		cyl(0.0, 0.09, 0.3, fire + Vector3(0.05, 0.36, 0.03), glow_mat(Color(1.0, 0.85, 0.4), 4.0), null, 6)
		var fl := OmniLight3D.new()
		fl.light_color = Color(1.0, 0.56, 0.22)
		fl.light_energy = 2.6
		fl.omni_range = 5.0
		fl.position = fire + Vector3(0, 0.7, 0)
		add_child(fl)
		for q in 2:
			var seat := cyl(0.15, 0.16, 1.1, fire + Vector3(-0.2 + q * 1.15, 0.15, 0.95 - q * 1.2), wood, null, 9)
			seat.rotation = Vector3(PI / 2.0, 0.5 + q * 1.1, 0)
		var sign_at := Vector3(6.85, 0, -0.9)
		box(Vector3(0.08, 0.9, 0.08), sign_at + Vector3(0, 0.45, 0), wood, false)
		var board := box(Vector3(0.06, 0.42, 1.0), sign_at + Vector3(0, 0.82, 0), mat(Color("c8322a"), 0.8), false)
		board.rotation.z = 0.5


## The blue dorm's great hall: marble, columns, banners, a chandelier, a rope line of
## students down each side and more up on the balcony.
func _bluehall() -> void:
	_land(Vector2(48, 44), Vector3(0, -0.03, 0), 0.0)
	var white := mat(Color(0.93, 0.94, 0.97), 0.3, 0.1)
	var gold := mat(Color(0.86, 0.7, 0.32), 0.3, 0.8)
	var blue := mat(Color("2f5fc0"), 0.75)
	var wall := surf("plaster", Color(0.86, 0.89, 0.95))
	var H := 16.0
	box(Vector3(48, H, 0.6), Vector3(0, H / 2.0, -22), wall, false)
	box(Vector3(48, H, 0.6), Vector3(0, H / 2.0, 22), wall, false)
	for sx: float in [-1.0, 1.0]:
		box(Vector3(0.6, H, 44), Vector3(sx * 24, H / 2.0, 0), wall, false)
	box(Vector3(48, 0.5, 44), Vector3(0, H + 0.25, 0), mat(Color(0.2, 0.24, 0.36), 0.9), false)
	for k in 5:
		box(Vector3(48, 0.5, 0.5), Vector3(0, H - 0.25, -18.0 + k * 9.0), gold, false)
	# Tall windows with evening light on the back wall and both sides, a banner between each.
	for k in 5:
		var wx := -16.0 + k * 8.0
		box(Vector3(3.4, 9.4, 0.2), Vector3(wx, 7.2, -21.6), gold, false)
		box(Vector3(3.0, 9.0, 0.22), Vector3(wx, 7.2, -21.58), glow_mat(Color(0.5, 0.68, 1.0), 1.3), false)
		box(Vector3(0.12, 9.0, 0.26), Vector3(wx, 7.2, -21.56), gold, false)
		for by: float in [4.4, 7.2, 10.0]:
			box(Vector3(3.0, 0.1, 0.26), Vector3(wx, by, -21.56), gold, false)
		if k < 4:
			box(Vector3(1.8, 7.5, 0.1), Vector3(wx + 4.0, 8.0, -21.5), blue, false)
			box(Vector3(2.0, 0.24, 0.16), Vector3(wx + 4.0, 11.8, -21.5), gold, false)
			box(Vector3(1.0, 1.0, 0.12), Vector3(wx + 4.0, 9.0, -21.42), gold, false).rotation.z = PI / 4.0
	for sx: float in [-1.0, 1.0]:
		for k in 4:
			var wz := -13.5 + k * 9.0
			box(Vector3(0.22, 9.0, 3.0), Vector3(sx * 23.6, 7.2, wz), glow_mat(Color(0.5, 0.68, 1.0), 1.1), false)
			box(Vector3(0.26, 9.4, 0.14), Vector3(sx * 23.56, 7.2, wz - 1.6), gold, false)
			box(Vector3(0.26, 9.4, 0.14), Vector3(sx * 23.56, 7.2, wz + 1.6), gold, false)
	# Two rows of columns.
	for sx: float in [-1.0, 1.0]:
		for k in 5:
			var cp := Vector3(sx * 12.5, 0, -16.0 + k * 8.0)
			cyl(0.62, 0.7, H, cp + Vector3(0, H / 2.0, 0), white, null, 20)
			cyl(0.95, 0.95, 0.5, cp + Vector3(0, 0.25, 0), gold, null, 20)
			cyl(1.0, 0.72, 0.7, cp + Vector3(0, H - 0.35, 0), gold, null, 20)
	# The balcony over the back, full of students.
	box(Vector3(47, 0.5, 5.0), Vector3(0, 5.2, -19.4), white, false)
	box(Vector3(47, 0.12, 0.12), Vector3(0, 6.5, -17.0), gold, false)
	for k in 48:
		cyl(0.05, 0.05, 1.0, Vector3(-23.0 + k * 0.98, 6.0, -17.0), gold, null, 6)
	theme["crowd"] = [Color("2f5fc0"), Color("3c74dc"), Color("e8ecf6"), Color("1f3f8a"), Color("f0f0f6")]
	_fan_row(Vector3(-21, 5.45, -17.8), Vector3(21, 5.45, -17.8), 40, 71)
	_fan_row(Vector3(-21, 5.45, -19.0), Vector3(21, 5.45, -19.0), 34, 72)
	# Blue runners down both sidelines, gold posts and a rope, a line of students behind.
	for sx: float in [-1.0, 1.0]:
		box(Vector3(1.5, 0.02, 12.0), Vector3(sx * 7.9, 0.012, 0), blue, false)
		box(Vector3(0.08, 0.022, 12.0), Vector3(sx * 7.2, 0.014, 0), gold, false)
		box(Vector3(0.08, 0.022, 12.0), Vector3(sx * 8.6, 0.014, 0), gold, false)
		for k in 7:
			var pp := Vector3(sx * 9.0, 0, -5.4 + k * 1.8)
			cyl(0.05, 0.05, 1.0, pp + Vector3(0, 0.5, 0), gold, null, 8)
			cyl(0.11, 0.14, 0.06, pp + Vector3(0, 0.03, 0), gold, null, 10)
			cyl(0.08, 0.08, 0.08, pp + Vector3(0, 1.02, 0), gold, null, 10)
		var rope := box(Vector3(0.05, 0.05, 10.8), Vector3(sx * 9.0, 0.88, 0), mat(Color(0.5, 0.1, 0.16), 0.8), false)
		rope.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_fan_row(Vector3(sx * 9.8, 0, -5.0), Vector3(sx * 9.8, 0, 5.0), 11, 73 + int(sx))
		_fan_row(Vector3(sx * 10.7, 0, -4.6), Vector3(sx * 10.7, 0, 4.6), 9, 75 + int(sx))
	theme.erase("crowd")
	# The chandelier.
	var ch := Vector3(0, 11.5, 0)
	cyl(0.06, 0.06, 4.5, ch + Vector3(0, 2.3, 0), gold, null, 8)
	for tier in 3:
		var r := 3.2 - tier * 0.95
		var ring := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = r - 0.06
		tm.outer_radius = r + 0.06
		tm.rings = 48
		ring.mesh = tm
		ring.material_override = gold
		ring.position = ch + Vector3(0, -tier * 0.9, 0)
		add_child(ring)
		for k in 12:
			var a := k * TAU / 12.0
			var bulb := MeshInstance3D.new()
			var sm := SphereMesh.new()
			sm.radius = 0.14
			sm.height = 0.28
			bulb.mesh = sm
			bulb.material_override = glow_mat(Color(1.0, 0.94, 0.78), 4.0)
			bulb.position = ch + Vector3(cos(a) * r, -tier * 0.9 + 0.2, sin(a) * r)
			add_child(bulb)
	var cl := OmniLight3D.new()
	cl.light_color = Color(1.0, 0.93, 0.8)
	cl.light_energy = 5.0
	cl.omni_range = 30.0
	cl.position = ch - Vector3(0, 2.0, 0)
	add_child(cl)
	for sx: float in [-1.0, 1.0]:
		var fl := OmniLight3D.new()
		fl.light_color = Color(0.75, 0.86, 1.0)
		fl.light_energy = 2.4
		fl.omni_range = 16.0
		fl.position = Vector3(sx * 14, 6, 4)
		add_child(fl)


## A closed stretch of elevated highway at night: barriers, lamps, a gantry sign, parked duel
## runners and cones on the lane, the city lit up far below on both sides.
func _highway() -> void:
	var deck := _land(Vector2(320, 21), Vector3(0, -0.03, 0), 0.0)
	deck.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var concrete := surf("concrete", Color(0.5, 0.5, 0.54))
	var steel := mat(Color(0.5, 0.53, 0.6), 0.35, 0.8)
	box(Vector3(320, 3.0, 21), Vector3(0, -1.56, 0), concrete, false)
	for sz: float in [-1.0, 1.0]:
		box(Vector3(320, 0.95, 0.5), Vector3(0, 0.47, sz * 10.3), concrete, false)
		box(Vector3(320, 0.08, 0.1), Vector3(0, 1.25, sz * 10.3), steel, false)
		box(Vector3(320, 0.06, 0.04), Vector3(0, 0.7, sz * 10.03), glow_mat(Color(1.0, 0.55, 0.12), 1.4), false)
		for k in 21:
			var lx := -150.0 + k * 15.0
			cyl(0.11, 0.15, 7.0, Vector3(lx, 3.5, sz * 10.6), steel, null, 8)
			var arm := box(Vector3(0.12, 0.12, 2.6), Vector3(lx, 6.9, sz * 9.4), steel, false)
			arm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			box(Vector3(0.5, 0.1, 0.9), Vector3(lx, 6.8, sz * 8.4), glow_mat(Color(1.0, 0.8, 0.5), 3.0), false)
			if absf(lx) < 40.0:
				var l := OmniLight3D.new()
				l.light_color = Color(1.0, 0.78, 0.48)
				l.light_energy = 2.6
				l.omni_range = 11.0
				l.position = Vector3(lx, 6.2, sz * 8.2)
				add_child(l)
		# Pillars holding the road up.
		for k in 9:
			box(Vector3(2.4, 40, 2.4), Vector3(-128.0 + k * 32.0, -23.0, sz * 6.0), concrete, false)
	# A gantry over the road behind each duelist... along the road, that is left and right.
	for sx: float in [-1.0, 1.0]:
		var gx := sx * 19.0
		for sz: float in [-1.0, 1.0]:
			cyl(0.18, 0.22, 8.4, Vector3(gx, 4.2, sz * 10.8), steel, null, 8)
		box(Vector3(0.4, 0.5, 21.6), Vector3(gx, 8.2, 0), steel, false)
		box(Vector3(0.2, 2.2, 8.0), Vector3(gx - sx * 0.2, 6.9, -3.0), mat(Color(0.05, 0.22, 0.14), 0.6), false)
		var txt := neon_sign("DUEL LANE  ·  CLOSED TO TRAFFIC", Vector3(gx - sx * 0.34, 6.9, -3.0), Color("e8fff0"), 70, -sx * PI / 2.0, false)
		txt.pixel_size = 0.011
		box(Vector3(0.2, 1.2, 1.2), Vector3(gx - sx * 0.2, 6.9, 5.4), glow_mat(Color(1.0, 0.3, 0.2), 2.4), false)
	# Cones and striped boards closing the lane, duel runners parked up, a few riders watching.
	var cone_m := mat(Color(1.0, 0.45, 0.08), 0.7)
	for sx: float in [-1.0, 1.0]:
		for k in 7:
			var cp := Vector3(sx * (7.4 + (k % 2) * 0.5), 0, -4.8 + k * 1.6)
			cyl(0.03, 0.17, 0.5, cp + Vector3(0, 0.25, 0), cone_m, null, 10)
			box(Vector3(0.4, 0.03, 0.4), cp + Vector3(0, 0.015, 0), cone_m, false)
		for k in 2:
			var bp := Vector3(sx * 12.5, 0, -4.5 + k * 9.0)
			box(Vector3(0.14, 0.9, 3.2), bp + Vector3(0, 0.75, 0), mat(Color(0.95, 0.95, 0.9), 0.6), false)
			for q in 4:
				box(Vector3(0.15, 0.3, 0.4), bp + Vector3(0, 0.75, -1.2 + q * 0.8), mat(Color(0.9, 0.2, 0.14), 0.6), false)
			for leg: float in [-1.3, 1.3]:
				box(Vector3(0.7, 0.06, 0.08), bp + Vector3(0, 0.03, leg), steel, false)
				box(Vector3(0.06, 0.75, 0.06), bp + Vector3(0, 0.38, leg), steel, false)
	for e in [[Vector3(-8.8, 0, 6.6), 0.5], [Vector3(-10.2, 0, 7.4), 0.9], [Vector3(8.9, 0, -6.6), PI + 0.5], [Vector3(10.4, 0, -7.2), PI + 0.2]]:
		prop("motorcycle", e[0], e[1], 2.3)
	_fan_row(Vector3(-9.2, 0, 4.4), Vector3(-10.4, 0, 1.6), 3, 81)
	_fan_row(Vector3(9.2, 0, -4.4), Vector3(10.4, 0, -1.8), 3, 82)
	# The city below and around: towers rising past the road on both sides.
	var rng := RandomNumberGenerator.new()
	rng.seed = 404
	for i in 70:
		var side := -1.0 if i % 2 == 0 else 1.0
		var d := rng.randf_range(24.0, 120.0)
		var x := rng.randf_range(-150.0, 150.0)
		var hgt := rng.randf_range(30.0, 95.0)
		var w := rng.randf_range(8.0, 16.0)
		building(Vector3(x, -42.0, side * d), Vector3(w, hgt, w), rng)
	var haze := OmniLight3D.new()
	haze.light_color = theme["accent2"]
	haze.light_energy = 1.2
	haze.omni_range = 40.0
	haze.position = Vector3(0, 9, 0)
	add_child(haze)


## An old wooden pier at sunset: planks over the water, mooring posts and rope, crates and
## barrels, a boat tied up, warehouses and cranes across the harbor.
func _pier() -> void:
	var wood := surf("wood", Color(0.42, 0.3, 0.2))
	var dark := surf("wood", Color(0.28, 0.2, 0.14))
	# (0.99.0) The duel is fought on a jetty with a boat slip either side: water inside the
	# picture, not only far off. [size, middle] of every piece of deck round the two slips.
	var slips := FieldThemes.has_place("pier")
	var decks: Array = [[Vector2(34, 24), Vector2.ZERO]]
	if slips:
		decks = [[Vector2(12.6, 24), Vector2.ZERO], [Vector2(9.0, 24), Vector2(-12.5, 0)], [Vector2(9.0, 24), Vector2(12.5, 0)]]
		for sx: float in [-1.0, 1.0]:
			for sz: float in [-1.0, 1.0]:
				decks.append([Vector2(1.7, 3.0), Vector2(sx * 7.15, sz * 10.5)])
	for dk in decks:
		var dsz: Vector2 = dk[0]
		var dat: Vector2 = dk[1]
		_land(dsz, Vector3(dat.x, -0.03, dat.y), 0.0)
		box(Vector3(dsz.x, 0.5, dsz.y), Vector3(dat.x, -0.3, dat.y), dark, false)
	var sea := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(1400, 1400)
	sea.mesh = pm
	var wm := water_material(-4000.0)
	wm.set_shader_parameter("deep", Color(0.12, 0.26, 0.42))
	wm.set_shader_parameter("shallow", Color(0.7, 0.5, 0.4))
	sea.material_override = wm
	sea.position = Vector3(0, -2.2, 0)
	add_child(sea)
	if slips:
		_pier_slips(wm, wood, dark)
	# Piles under the deck and mooring posts with rope along the edges.
	for ix in 8:
		for iz in 4:
			cyl(0.28, 0.3, 4.4, Vector3(-15.8 + ix * 4.5, -2.4, -10.6 + iz * 7.0), dark, null, 10)
	var rope_m := mat(Color(0.72, 0.62, 0.44), 0.9)
	for sz: float in [-1.0, 1.0]:
		for k in 12:
			var pp := Vector3(-16.4 + k * 3.0, 0, sz * 11.6)
			cyl(0.16, 0.18, 1.1, pp + Vector3(0, 0.5, 0), dark, null, 10)
			cyl(0.2, 0.2, 0.08, pp + Vector3(0, 1.08, 0), wood, null, 10)
			if k < 11:
				var r := box(Vector3(3.0, 0.06, 0.06), pp + Vector3(1.5, 0.72, 0), rope_m, false)
				r.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for sx: float in [-1.0, 1.0]:
		for k in 8:
			var pp := Vector3(sx * 16.6, 0, -10.5 + k * 3.0)
			cyl(0.16, 0.18, 1.1, pp + Vector3(0, 0.5, 0), dark, null, 10)
	# Crates, barrels, nets and coiled rope along the sidelines.
	var crate := surf("wood", Color(0.6, 0.46, 0.3))
	for e in [[Vector3(-8.6, 0, -2.6), 1.0], [Vector3(-9.5, 0, -1.5), 0.8], [Vector3(-8.7, 1.0, -2.5), 0.7], [Vector3(8.8, 0, 2.4), 1.1], [Vector3(9.8, 0, 1.2), 0.8],
			[Vector3(-9.0, 0, 3.4), 0.9], [Vector3(9.2, 0, -3.6), 1.0], [Vector3(9.3, 1.0, -3.5), 0.6]]:
		var sz3: float = e[1]
		var c := box(Vector3(sz3, sz3, sz3), (e[0] as Vector3) + Vector3(0, sz3 / 2.0, 0), crate, false)
		c.rotation.y = (e[0] as Vector3).x * 0.37
	var barrel := mat(Color(0.36, 0.22, 0.14), 0.75)
	for e in [Vector3(-8.0, 0, 0.6), Vector3(-8.7, 0, 1.2), Vector3(8.2, 0, -0.8), Vector3(10.4, 0, -1.8), Vector3(8.0, 0, 4.6)]:
		cyl(0.36, 0.36, 0.95, e + Vector3(0, 0.475, 0), barrel, null, 14)
		for by: float in [0.2, 0.75]:
			cyl(0.375, 0.375, 0.05, e + Vector3(0, by, 0), mat(Color(0.3, 0.3, 0.32), 0.4, 0.7), null, 14)
	for e in [Vector3(-10.4, 0, 0.2), Vector3(10.0, 0, 3.6)]:
		for k in 3:
			var coil := MeshInstance3D.new()
			var tm := TorusMesh.new()
			tm.inner_radius = 0.28
			tm.outer_radius = 0.42
			coil.mesh = tm
			coil.material_override = rope_m
			coil.position = e + Vector3(0, 0.07 + k * 0.13, 0)
			add_child(coil)
	var net := box(Vector3(2.4, 0.03, 1.8), Vector3(-9.6, 0.02, 5.6), mat(Color(0.2, 0.36, 0.34), 0.9), false)
	net.rotation.y = 0.4
	# Lamps at the corners of the field, warm against the dusk.
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var lp := Vector3(sx * (5.9 if slips else 7.6), 0, sz * 5.2)
			cyl(0.07, 0.1, 3.4, lp + Vector3(0, 1.7, 0), mat(Color(0.14, 0.15, 0.18), 0.45, 0.7), null, 8)
			box(Vector3(0.34, 0.42, 0.34), lp + Vector3(0, 3.6, 0), glow_mat(Color(1.0, 0.8, 0.5), 2.2), false)
			var l := OmniLight3D.new()
			l.light_color = Color(1.0, 0.76, 0.46)
			l.light_energy = 2.0
			l.omni_range = 8.0
			l.position = lp + Vector3(0, 3.4, 0)
			add_child(l)
	# A boat tied up alongside, and the far side of the harbor.
	var boat := prop("ferry", Vector3(-23.0, -2.6, -2.0), PI / 2.0 + 0.1, 15.0)
	if boat:
		_bob.append([boat, -2.6, 0.5])
	var brick := surf("brick", Color(0.5, 0.3, 0.24))
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	for i in 9:
		var wx := -70.0 + i * 17.0
		var wh := rng.randf_range(8.0, 14.0)
		box(Vector3(15.0, wh, 12.0), Vector3(wx, wh / 2.0 - 2.0, -64.0), brick, false)
		var roofb := box(Vector3(15.6, 0.6, 12.6), Vector3(wx, wh - 1.7, -64.0), surf("roof", Color(0.36, 0.3, 0.3)), false)
		roofb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for k in 3:
			box(Vector3(2.2, 2.6, 0.2), Vector3(wx - 4.5 + k * 4.5, 1.0, -57.9), glow_mat(Color(1.0, 0.78, 0.45), 0.9), false)
	box(Vector3(170, 1.6, 6.0), Vector3(0, -1.8, -56.0), surf("concrete", Color(0.5, 0.48, 0.46)), false)
	var crane_m := mat(Color(0.8, 0.36, 0.14), 0.6, 0.3)
	for cx: float in [-40.0, 12.0, 52.0]:
		box(Vector3(1.4, 30, 1.4), Vector3(cx, 13.0, -55.0), crane_m, false)
		box(Vector3(1.4, 30, 1.4), Vector3(cx + 7.0, 13.0, -55.0), crane_m, false)
		box(Vector3(9.8, 1.4, 1.6), Vector3(cx + 3.5, 28.0, -55.0), crane_m, false)
		var jib := box(Vector3(1.2, 1.2, 30.0), Vector3(cx + 3.5, 29.6, -46.0), crane_m, false)
		jib.rotation.x = 0.12
	prop("lighthouse", Vector3(64.0, -2.0, -30.0), 0.0, 22.0, true)
	# Dock workers and kids watching from the crates.
	_fan_row(Vector3(-10.6, 0, -4.4), Vector3(-10.9, 0, -0.8), 4, 91)
	_fan_row(Vector3(10.6, 0, 0.2), Vector3(11.0, 0, 3.0), 3, 92)
	_fan_row(Vector3(-11.2, 0, 2.4), Vector3(-11.0, 0, 5.0), 3, 93)


## What is inside the picture at the pier: the water in the two slips, mooring posts and rope
## along the jetty, a rowing boat tied up, a buoy, and a few things left lying on the boards.
func _pier_slips(water: Material, wood: Material, dark: Material) -> void:
	var rope_m := mat(Color(0.74, 0.64, 0.46), 0.95)
	for sx: float in [-1.0, 1.0]:
		var w := MeshInstance3D.new()
		var pm := PlaneMesh.new()
		pm.size = Vector2(1.7, 18.0)
		w.mesh = pm
		w.material_override = water
		w.position = Vector3(sx * 7.15, -0.62, 0)
		w.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(w)
		# the slip's walls: piles close together under both edges
		for k in 13:
			var z := -9.0 + k * 1.5
			cyl(0.11, 0.12, 1.2, Vector3(sx * 6.36, -0.6, z + 0.4), dark, null, 8)
			cyl(0.11, 0.12, 1.2, Vector3(sx * 7.94, -0.6, z), dark, null, 8)
		# mooring posts on the jetty's edge, a rope hanging from one to the next
		var prev := Vector3.ZERO
		for k in 5:
			var at := Vector3(sx * 6.12, 0, -4.8 + k * 2.4)
			cyl(0.1, 0.12, 0.62, at + Vector3(0, 0.31, 0), dark, null, 9)
			cyl(0.135, 0.135, 0.06, at + Vector3(0, 0.63, 0), wood, null, 9)
			if k > 0:
				_rope(prev + Vector3(0, 0.5, 0), at + Vector3(0, 0.5, 0), 0.22, rope_m)
			prev = at
	# a rowing boat tied up in the left slip, a buoy and a floating crate in the right one
	var boat := _rowboat(Vector3(-7.15, -0.5, -1.3), 0.06)
	_bob.append([boat, -0.5, 0.7])
	_rope(Vector3(-6.12, 0.5, -2.4), Vector3(-6.85, -0.3, -2.3), 0.12, rope_m, 0.018)
	var buoy := Node3D.new()
	buoy.position = Vector3(7.2, -0.56, 2.2)
	add_child(buoy)
	var ball := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.24
	sm.height = 0.48
	sm.radial_segments = 14
	sm.rings = 7
	ball.mesh = sm
	ball.material_override = mat(Color(0.9, 0.34, 0.12), 0.5)
	buoy.add_child(ball)
	cyl(0.245, 0.245, 0.1, Vector3(0, 0.02, 0), mat(Color(0.92, 0.9, 0.84), 0.5), buoy, 14)
	cyl(0.02, 0.02, 0.3, Vector3(0, 0.36, 0), mat(Color(0.2, 0.2, 0.22), 0.4, 0.6), buoy, 6)
	_bob.append([buoy, -0.56, 1.1])
	var crate_m := surf("wood", Color(0.6, 0.46, 0.3))
	var fl := box(Vector3(0.5, 0.36, 0.5), Vector3(7.25, -0.56, -2.6), crate_m, false)
	fl.rotation = Vector3(0.14, 0.5, 0.08)
	_bob.append([fl, -0.56, 0.9])
	# left lying on the boards, in the corners no card ever goes: a coil of rope, a life ring,
	# a crate with a lantern on it, a fish bucket
	for k in 3:
		var coil := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = 0.2 - k * 0.02
		tm.outer_radius = 0.31 - k * 0.02
		tm.rings = 18
		tm.ring_segments = 8
		coil.mesh = tm
		coil.material_override = rope_m
		coil.position = Vector3(-5.1, 0.05 + k * 0.085, 2.42)
		add_child(coil)
	var ring := MeshInstance3D.new()
	var rt := TorusMesh.new()
	rt.inner_radius = 0.2
	rt.outer_radius = 0.34
	rt.rings = 20
	rt.ring_segments = 8
	ring.mesh = rt
	ring.material_override = mat(Color(0.92, 0.9, 0.86), 0.6)
	ring.position = Vector3(5.1, 0.07, -2.4)
	add_child(ring)
	for k in 4:
		var band := box(Vector3(0.16, 0.15, 0.16), Vector3(5.1 + cos(k * PI / 2.0 + 0.5) * 0.27, 0.07, -2.4 + sin(k * PI / 2.0 + 0.5) * 0.27), mat(Color(0.82, 0.16, 0.12), 0.6), false)
		band.rotation.y = -(k * PI / 2.0 + 0.5)
	var cr := box(Vector3(0.52, 0.4, 0.52), Vector3(5.12, 0.2, -1.02), crate_m, false)
	cr.rotation.y = 0.3
	box(Vector3(0.13, 0.2, 0.13), Vector3(5.12, 0.5, -1.02), glow_mat(Color(1.0, 0.78, 0.45), 2.4), false)
	box(Vector3(0.17, 0.03, 0.17), Vector3(5.12, 0.61, -1.02), mat(Color(0.14, 0.14, 0.16), 0.5, 0.6), false)
	var lant := OmniLight3D.new()
	lant.light_color = Color(1.0, 0.72, 0.4)
	lant.light_energy = 1.3
	lant.omni_range = 2.6
	lant.position = Vector3(5.12, 0.75, -1.02)
	add_child(lant)
	cyl(0.17, 0.13, 0.26, Vector3(-5.12, 0.13, 1.0), mat(Color(0.42, 0.46, 0.5), 0.4, 0.7), null, 12)
	cyl(0.15, 0.15, 0.02, Vector3(-5.12, 0.22, 1.0), mat(Color(0.1, 0.2, 0.3), 0.15), null, 12)


## The signpost at the crossroads: one board for each of the four roads, each in its road's colour.
func _signpost(at: Vector3) -> void:
	var post := Node3D.new()
	post.position = at
	add_child(post)
	var iron := mat(Color(0.2, 0.22, 0.28), 0.4, 0.7)
	cyl(0.045, 0.06, 1.5, Vector3(0, 0.75, 0), iron, post, 8)
	cyl(0.16, 0.2, 0.08, Vector3(0, 0.04, 0), iron, post, 10)
	cyl(0.0, 0.07, 0.12, Vector3(0, 1.56, 0), iron, post, 8)
	var roads := [[Color(1.0, 0.78, 0.3), PI], [Color(1.0, 0.36, 0.3), 0.0], [Color(0.45, 0.9, 1.0), PI / 2.0], [Color(1.0, 0.45, 0.85), -PI / 2.0]]
	for i in roads.size():
		var arm := Node3D.new()
		arm.position.y = 1.36 - i * 0.14
		arm.rotation.y = float(roads[i][1])
		post.add_child(arm)
		var m := glow_mat(roads[i][0], 1.3)
		box(Vector3(0.5, 0.11, 0.03), Vector3(0.33, 0, 0), m, false, arm)
		var tip := cyl(0.0, 0.1, 0.16, Vector3(0.66, 0, 0), m, arm, 3)
		tip.rotation = Vector3(0, 0, -PI / 2.0)
		tip.scale = Vector3(1.0, 1.0, 0.2)


## A rope hanging between two points: a few straight pieces along a sagging line.
func _rope(a: Vector3, b: Vector3, sag: float, m: Material, r := 0.026) -> void:
	var prev := a
	for i in range(1, 7):
		var t := i / 6.0
		var q := a.lerp(b, t) - Vector3(0, sag * 4.0 * t * (1.0 - t), 0)
		var seg := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = r
		cm.bottom_radius = r
		cm.height = prev.distance_to(q) + r
		cm.radial_segments = 5
		cm.rings = 0
		seg.mesh = cm
		seg.material_override = m
		add_child(seg)
		seg.position = (prev + q) / 2.0
		seg.basis = Basis(Quaternion(Vector3.UP, (q - prev).normalized()))
		prev = q


## A small open boat: a bowl of a hull, a pale rim, two benches, a pair of oars shipped.
func _rowboat(at: Vector3, yaw: float) -> Node3D:
	var boat := Node3D.new()
	boat.position = at
	boat.rotation.y = yaw
	add_child(boat)
	var paint := mat(Color(0.2, 0.38, 0.5), 0.7)
	var hull := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.5
	sm.height = 0.5
	sm.is_hemisphere = true
	sm.radial_segments = 16
	sm.rings = 6
	hull.mesh = sm
	hull.material_override = paint
	hull.scale = Vector3(1.05, 0.72, 2.7)
	hull.rotation.x = PI
	boat.add_child(hull)
	# (seen from above: the hull's flat top is the boat's inside, so its boards are laid on it)
	var floor_m := surf("wood", Color(0.36, 0.25, 0.16))
	var bench_m := surf("wood", Color(0.62, 0.47, 0.3))
	var deck := cyl(0.455, 0.455, 0.02, Vector3(0, 0.005, 0), floor_m, boat, 18)
	deck.scale = Vector3(1.05, 1.0, 2.7)
	var rim := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.45
	tm.outer_radius = 0.52
	tm.rings = 24
	tm.ring_segments = 6
	rim.mesh = tm
	rim.material_override = mat(Color(0.86, 0.8, 0.66), 0.7)
	rim.scale = Vector3(1.05, 1.2, 2.7)
	rim.position.y = 0.02
	boat.add_child(rim)
	for bz: float in [-0.6, 0.05, 0.7]:
		box(Vector3(0.9 - absf(bz) * 0.3, 0.05, 0.2), Vector3(0, 0.05, bz), bench_m, false, boat)
	for ox: float in [-0.22, 0.22]:
		var oar := cyl(0.022, 0.022, 1.7, Vector3(ox, 0.1, 0.05), bench_m, boat, 6)
		oar.rotation = Vector3(PI / 2.0, ox * 0.5, 0)
		box(Vector3(0.13, 0.02, 0.36), Vector3(ox * 1.5, 0.1, 0.98), bench_m, false, boat)
	return boat


## Battle City at street level (0.99.0): the duel is fought on a crossing downtown. The road
## runs from one duelist to the other; pavements, lamps, a hydrant, shops and their signs to
## both sides; the towers of the city behind. (The crossing itself, the arrows and the puddles
## are the place's painted art: tools/dev/bake_places.py.)
func _street() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	_land(Vector2(150, 150), Vector3(0, -0.03, 0), 0.9)
	var pave := _tile_material(Color(0.2, 0.2, 0.23), 1.0)
	var kerb := mat(Color(0.3, 0.3, 0.33), 0.8)
	var iron := mat(Color(0.1, 0.1, 0.12), 0.5, 0.6)
	for sx: float in [-1.0, 1.0]:
		box(Vector3(6.0, 0.17, 64.0), Vector3(sx * 9.5, 0.055, 0), pave, false)
		box(Vector3(0.2, 0.2, 64.0), Vector3(sx * 6.42, 0.05, 0), kerb, false)
		# shops along the pavement, towers behind them
		var z := -30.0
		while z < 30.0:
			var d := rng.randf_range(10.0, 15.0)
			building(Vector3(sx * 17.5, 0, z + d / 2.0), Vector3(10.0, rng.randf_range(9.0, 20.0), d - 0.6), rng)
			z += d
		for k in 5:
			building(Vector3(sx * rng.randf_range(31.0, 38.0), 0, -44.0 + k * 22.0), Vector3(14.0, rng.randf_range(30.0, 64.0), 16.0), rng)
		# lamps along the kerb, their light on the road
		for lz: float in [-9.6, -3.2, 3.2, 9.6]:
			var lp := Vector3(sx * 6.95, 0.14, lz)
			if prop("street_lamp", lp, PI / 2 if sx < 0 else -PI / 2, 4.6, true) == null:
				cyl(0.05, 0.08, 4.2, lp + Vector3(0, 2.1, 0), iron, null, 8)
				box(Vector3(0.5, 0.1, 0.2), lp + Vector3(-sx * 0.3, 4.2, 0), glow_mat(Color(1.0, 0.82, 0.55), 2.4), false)
			if absf(lz) < 5.0:
				var l := OmniLight3D.new()
				l.light_color = Color(1.0, 0.8, 0.55)
				l.light_energy = 2.4
				l.omni_range = 7.5
				l.position = lp + Vector3(-sx * 0.7, 4.0, 0)
				add_child(l)
	# on the pavements: a hydrant, a bin, a vending machine, a bench, a bus stop, a parked bike
	var red := mat(Color(0.74, 0.12, 0.1), 0.45, 0.2)
	var hy := Vector3(-6.85, 0.14, -1.5)
	cyl(0.09, 0.11, 0.4, hy + Vector3(0, 0.2, 0), red, null, 10)
	cyl(0.0, 0.1, 0.1, hy + Vector3(0, 0.45, 0), red, null, 10)
	cyl(0.13, 0.13, 0.04, hy + Vector3(0, 0.02, 0), red, null, 10)
	box(Vector3(0.3, 0.07, 0.07), hy + Vector3(0, 0.28, 0), red, false)
	var bin := Vector3(6.9, 0.14, 1.1)
	cyl(0.2, 0.17, 0.52, bin + Vector3(0, 0.26, 0), mat(Color(0.12, 0.3, 0.22), 0.6, 0.3), null, 12)
	cyl(0.21, 0.21, 0.04, bin + Vector3(0, 0.54, 0), iron, null, 12)
	prop("vending", Vector3(-8.3, 0.14, 2.2), PI / 2, 1.95, true)
	prop("vending", Vector3(-8.3, 0.14, 3.3), PI / 2, 1.95, true)
	prop("bench", Vector3(8.2, 0.14, -2.4), -PI / 2, 1.9)
	prop("bus_stop", Vector3(-9.0, 0.14, -5.2), PI / 2, 4.2)
	prop("motorcycle", Vector3(5.86, 0, -1.7), 0.12, 1.75)
	# two cones and a striped board where the road is closed for the duel, far left and near right
	var orange := mat(Color(0.95, 0.42, 0.08), 0.6)
	var white := mat(Color(0.9, 0.9, 0.88), 0.6)
	for c in [Vector3(-5.8, 0, -3.45), Vector3(-5.1, 0, -3.62), Vector3(5.75, 0, 3.4)]:
		cyl(0.02, 0.11, 0.34, c + Vector3(0, 0.17, 0), orange, null, 10)
		cyl(0.052, 0.07, 0.08, c + Vector3(0, 0.2, 0), white, null, 10)
		box(Vector3(0.28, 0.025, 0.28), c + Vector3(0, 0.012, 0), orange, false)
	# steam off the manhole (not on a phone)
	if not Device.mobile() and not Settings.device_lite():
		var steam := CPUParticles3D.new()
		steam.amount = 14
		steam.lifetime = 3.2
		steam.position = Vector3(5.07, 0.06, 2.38)
		steam.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		steam.emission_sphere_radius = 0.22
		steam.direction = Vector3(0.25, 1, 0)
		steam.spread = 14.0
		steam.gravity = Vector3.ZERO
		steam.initial_velocity_min = 0.2
		steam.initial_velocity_max = 0.42
		steam.scale_amount_min = 0.5
		steam.scale_amount_max = 1.1
		var grow := Curve.new()
		grow.add_point(Vector2(0, 0.35))
		grow.add_point(Vector2(1, 1.0))
		steam.scale_amount_curve = grow
		var fade := Gradient.new()
		fade.set_color(0, Color(0.8, 0.82, 0.9, 0.0))
		fade.add_point(0.25, Color(0.8, 0.82, 0.9, 0.13))
		fade.set_color(fade.get_point_count() - 1, Color(0.8, 0.82, 0.9, 0.0))
		steam.color_ramp = fade
		var qm := QuadMesh.new()
		qm.size = Vector2(0.9, 0.9)
		var sm := StandardMaterial3D.new()
		sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		sm.vertex_color_use_as_albedo = true
		sm.albedo_texture = _soft_dot()
		sm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		sm.billboard_keep_scale = true
		qm.material = sm
		steam.mesh = qm
		steam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(steam)
	# the city's tallest tower and the blimp over it, as from the roofs
	var tower := window_material(Color(0.3, 0.36, 0.5), 7.0, Color("7cc4ff"))
	tower.set_shader_parameter("style", 1.0)
	box(Vector3(16, 110, 16), Vector3(-10, 55, -78), tower, false)
	neon_sign("KC", Vector3(-10, 96, -69.9), Color("7cc4ff"), 1400, 0.0, false)
	var blimp := Node3D.new()
	blimp.position = Vector3(14, 30, -46)
	add_child(blimp)
	var body := MeshInstance3D.new()
	var cap := CapsuleMesh.new()
	cap.radius = 3.0
	cap.height = 14.0
	body.mesh = cap
	body.material_override = mat(Color(0.85, 0.86, 0.9), 0.4, 0.2)
	body.rotation.z = PI / 2
	blimp.add_child(body)
	box(Vector3(6, 2.2, 0.1), Vector3(0, 0, 3.0), glow_mat(theme["accent"], 2.0), false, blimp)
	_bob.append([blimp, 30.0, 0.3])
	# people on the pavements
	_fan_row(Vector3(-7.6, 0.14, 5.4), Vector3(-10.6, 0.14, 3.6), 4, 41)
	_fan_row(Vector3(7.6, 0.14, -5.4), Vector3(10.6, 0.14, -3.6), 4, 42)
	_fan_row(Vector3(8.0, 0.14, 3.4), Vector3(10.4, 0.14, 6.2), 3, 43)
	_fan_row(Vector3(-8.2, 0.14, -2.6), Vector3(-10.8, 0.14, -0.6), 3, 44)


func _light_windows(strength: float) -> void:
	for m in _window_mats:
		m.set_shader_parameter("glow_strength", strength)
		m.set_shader_parameter("day", 0.0)
	for n in _neon:
		(n[0] as Label3D).modulate = Color(n[2]) * 2.2


# ------------------------------------------------------------------ the house reacts

var _flash_mats: Array[ShaderMaterial] = []
var _spots: Array = []            # [SpotLight3D, where it points, its color, its strength]
var _cheer := 0.0                 # how loud the house is right now, 0..1
var _hold := 0.0                  # seconds the cheer stays up before it dies down
var _pulse := 0.0                 # the lights jumping, 0..1
var _pulse_col := Color.WHITE
var _strobe := 0.0                # seconds of strobing left (the last hit of a duel)
var _sweep := Vector3.ZERO        # where on the field the spotlights are drawn to
var _dim := 1.0                   # the house lights after a loss
var _dim_now := 1.0


## Something happened on the field: the stands answer it (fans up on their feet, cameras
## flashing) and the lights jump in the color of what happened and swing toward it.
## strength 0.3 a good hit .. 1.0 the last hit of the duel. `hold` keeps the house up for a while.
func react(strength: float, color := Color.WHITE, at := Vector3.ZERO, hold := 0.0) -> void:
	_cheer = maxf(_cheer, clampf(strength, 0.0, 1.0))
	_hold = maxf(_hold, hold)
	_pulse = maxf(_pulse, clampf(strength, 0.0, 1.0))
	_pulse_col = color
	_sweep = at


## The last hit: the lights strobe and the whole house is up until the result is on screen.
func finish(color: Color) -> void:
	react(1.0, color, Vector3.ZERO, 9.0)
	_strobe = 1.6


## You lost: the house sits down and the lights go low and cold.
func hush() -> void:
	_cheer = 0.0
	_hold = 0.0
	_strobe = 0.0
	_dim = 0.45


## You won: fireworks go up around the arena and confetti comes down over the field.
func celebrate(colors: Array) -> void:
	react(1.0, colors[0], Vector3.ZERO, 12.0)
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	# Bursts low over the stands all the way round (most arenas have a roof: nothing goes higher
	# than the lights), and a fountain of sparks at each corner of the stage.
	for i in 12:
		var a := rng.randf() * TAU
		var r := rng.randf_range(10.0, 15.0)
		var at := Vector3(sin(a) * r, rng.randf_range(5.5, 9.5), cos(a) * r)
		get_tree().create_timer(0.2 + i * 0.5 + rng.randf() * 0.3).timeout.connect(_firework.bind(at, colors[i % colors.size()]))
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			_fountain(Vector3(sx * 7.9, 0.1, sz * 5.8), colors[(0 if sz > 0.0 else 1) % colors.size()])
	var conf := CPUParticles3D.new()
	conf.amount = 1500
	conf.lifetime = 7.5
	conf.preprocess = 1.5
	conf.one_shot = false
	conf.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	conf.emission_box_extents = Vector3(10.0, 0.3, 8.0)
	conf.direction = Vector3(0, -1, 0)
	conf.spread = 35.0
	conf.initial_velocity_min = 0.9
	conf.initial_velocity_max = 1.7
	conf.gravity = Vector3(0, -0.12, 0)
	conf.angular_velocity_min = -260.0
	conf.angular_velocity_max = 260.0
	conf.angle_max = 360.0
	conf.scale_amount_min = 0.6
	conf.scale_amount_max = 1.3
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.16, 0.33, 0.5, 0.66, 0.83, 1.0])
	g.colors = PackedColorArray([colors[0], Color("ff5a7a"), Color("ffd84a"), colors[1 % colors.size()], Color("5affc0"), Color("ffffff"), Color("7aa8ff")])
	g.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	conf.color_initial_ramp = g
	var q := QuadMesh.new()
	q.size = Vector2(0.13, 0.07)
	var qm := StandardMaterial3D.new()
	qm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	qm.vertex_color_use_as_albedo = true
	qm.cull_mode = BaseMaterial3D.CULL_DISABLED
	qm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	qm.billboard_keep_scale = true
	q.material = qm
	conf.mesh = q
	conf.position = Vector3(0, 9.5, 0)
	conf.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(conf)
	get_tree().create_timer(12.0).timeout.connect(func():
		if is_instance_valid(conf):
			conf.emitting = false)


static var _dot: GradientTexture2D = null


## A round spark: bright in the middle, gone at the edge.
static func _soft_dot() -> GradientTexture2D:
	if _dot == null:
		var g := Gradient.new()
		g.offsets = PackedFloat32Array([0.0, 0.35, 1.0])
		g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.55), Color(1, 1, 1, 0)])
		_dot = GradientTexture2D.new()
		_dot.gradient = g
		_dot.fill = GradientTexture2D.FILL_RADIAL
		_dot.fill_from = Vector2(0.5, 0.5)
		_dot.fill_to = Vector2(1.0, 0.5)
		_dot.width = 32
		_dot.height = 32
	return _dot


## Stage pyro: a jet of sparks straight up for a few seconds.
func _fountain(at: Vector3, color: Color) -> void:
	var p := CPUParticles3D.new()
	p.amount = 160
	p.lifetime = 1.1
	p.direction = Vector3(0, 1, 0)
	p.spread = 9.0
	p.initial_velocity_min = 6.0
	p.initial_velocity_max = 9.0
	p.gravity = Vector3(0, -9.0, 0)
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.1
	var q := QuadMesh.new()
	q.size = Vector2(0.16, 0.16)
	var qm := StandardMaterial3D.new()
	qm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	qm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	qm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	qm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	qm.billboard_keep_scale = true
	qm.albedo_texture = _soft_dot()
	var col := color.lerp(Color(1.0, 0.9, 0.6), 0.5)
	qm.albedo_color = Color(col.r * 2.4, col.g * 2.4, col.b * 2.4, 1.0)
	q.material = qm
	p.mesh = q
	p.position = at
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(p)
	var l := OmniLight3D.new()
	l.light_color = col
	l.light_energy = 3.0
	l.omni_range = 7.0
	l.position = at + Vector3(0, 1.5, 0)
	add_child(l)
	get_tree().create_timer(4.5).timeout.connect(func():
		if is_instance_valid(p):
			p.emitting = false
		if is_instance_valid(l):
			var tw := create_tween()
			tw.tween_property(l, "light_energy", 0.0, 0.6)
			tw.tween_callback(l.queue_free))
	get_tree().create_timer(6.5).timeout.connect(func():
		if is_instance_valid(p):
			p.queue_free())


func _firework(at: Vector3, color: Color) -> void:
	if not is_inside_tree():
		return
	Sfx.play("firework", -6.0, randf_range(0.85, 1.2))
	for layer in 2:
		var p := CPUParticles3D.new()
		p.one_shot = true
		p.explosiveness = 1.0
		p.amount = 90 if layer == 0 else 40
		p.lifetime = 1.7 if layer == 0 else 1.1
		p.direction = Vector3(0, 1, 0)
		p.spread = 180.0
		p.initial_velocity_min = 5.0 if layer == 0 else 2.0
		p.initial_velocity_max = 7.5 if layer == 0 else 3.5
		p.gravity = Vector3(0, -2.6, 0)
		p.damping_min = 1.6
		p.damping_max = 2.4
		p.scale_amount_min = 0.7
		p.scale_amount_max = 1.2
		var curve := Curve.new()
		curve.add_point(Vector2(0.0, 1.0))
		curve.add_point(Vector2(0.7, 0.8))
		curve.add_point(Vector2(1.0, 0.0))
		p.scale_amount_curve = curve
		var q := QuadMesh.new()
		q.size = Vector2(0.34, 0.34)
		var qm := StandardMaterial3D.new()
		qm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		qm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		qm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		qm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		qm.billboard_keep_scale = true
		qm.albedo_texture = _soft_dot()
		var col := color if layer == 0 else color.lerp(Color.WHITE, 0.7)
		qm.albedo_color = Color(col.r * 1.35, col.g * 1.35, col.b * 1.35, 1.0)
		q.material = qm
		p.mesh = q
		p.position = at
		p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(p)
		p.emitting = true
		get_tree().create_timer(2.4).timeout.connect(p.queue_free)
	var l := OmniLight3D.new()
	l.light_color = color
	l.light_energy = 9.0
	l.omni_range = 26.0
	l.shadow_enabled = false
	l.position = at
	add_child(l)
	var tw := create_tween()
	tw.tween_property(l, "light_energy", 0.0, 1.1)
	tw.tween_callback(l.queue_free)
	_pulse = maxf(_pulse, 0.5)
	_pulse_col = color


func _react_step(delta: float) -> void:
	if _hold > 0.0:
		_hold -= delta
	else:
		_cheer = maxf(0.0, _cheer - delta * 0.3)
	_pulse = maxf(0.0, _pulse - delta * 1.5)
	_strobe = maxf(0.0, _strobe - delta)
	_dim_now = move_toward(_dim_now, _dim, delta * 0.5)
	for cm in _cheer_mats:
		(cm as ShaderMaterial).set_shader_parameter("cheer", _cheer)
	for fm in _flash_mats:
		fm.set_shader_parameter("cheer", _cheer)
	var strobe_on := _strobe > 0.0 and fmod(_strobe, 0.14) > 0.07
	for i in _spots.size():
		var sp: Array = _spots[i]
		var s: SpotLight3D = sp[0]
		if not is_instance_valid(s):
			continue
		s.light_energy = float(sp[3]) * (1.0 + 1.6 * _pulse + (2.5 if strobe_on else 0.0)) * _dim_now
		s.light_color = (sp[2] as Color).lerp(_pulse_col, minf(1.0, _pulse * 0.8)).lerp(Color(0.55, 0.65, 1.0), 1.0 - _dim_now)
		# While the house is up the spotlights leave their marks and hunt over the field.
		var roam := Vector3(sin(_time * 1.3 + i * 2.1) * 4.5, 0, cos(_time * 1.1 + i * 1.7) * 3.2) * _cheer
		var tgt: Vector3 = (sp[1] as Vector3).lerp(_sweep, minf(1.0, _pulse)) + roam
		if tgt.distance_to(s.global_position) > 0.5:
			s.look_at(tgt, Vector3.UP if absf((tgt - s.global_position).normalized().y) < 0.98 else Vector3.RIGHT)


func _process(delta: float) -> void:
	_time += delta
	_react_step(delta)
	for n in _spin:
		n.rotation.y += delta * float(n.get_meta("spin", 0.1))
	for b in _bob:
		(b[0] as Node3D).position.y = float(b[1]) + sin(_time * float(b[2])) * 0.4
	for h in _spin_z:
		(h as Node3D).rotation.z += delta * float((h as Node3D).get_meta("spin_z", 0.4))


# ------------------------------------------------------------------ shared pieces

## A raised rim around the duel field so it reads as a stage.
func _stage_ring() -> void:
	var rim := mat(Color(theme["base"]).lightened(0.12), 0.35, 0.6)
	var glow := glow_mat(theme["accent"], 2.2)
	for side in [-1, 1]:
		box(Vector3(15.4, 0.35, 0.5), Vector3(0, -0.18, side * 5.35), rim, false)
		box(Vector3(0.5, 0.35, 11.2), Vector3(side * 7.45, -0.18, 0), rim, false)
		box(Vector3(15.4, 0.04, 0.06), Vector3(0, 0.0, side * 5.62), glow, false)
		box(Vector3(0.06, 0.04, 11.2), Vector3(side * 7.72, 0.0, 0), glow, false)
	# Hologram projector pylons at the four corners, with light beams feeding the field.
	for sx in [-1, 1]:
		for sz in [-1, 1]:
			var at := Vector3(sx * 8.7, -0.3, sz * 6.5)
			if prop("holo_pylon", at, atan2(-at.x, -at.z), 3.6, true) == null:
				continue
			var l := OmniLight3D.new()
			l.light_color = theme["accent"] if sz > 0 else theme["accent2"]
			l.light_energy = 2.2
			l.omni_range = 7.0
			l.position = at + Vector3(0, 3.5, 0)
			add_child(l)
			var beam := MeshInstance3D.new()
			var cm := CylinderMesh.new()
			cm.top_radius = 0.03
			cm.bottom_radius = 0.16
			cm.height = 9.0
			cm.radial_segments = 8
			beam.mesh = cm
			var bm := StandardMaterial3D.new()
			bm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			bm.albedo_color = Color(l.light_color, 0.16)
			bm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			bm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
			bm.cull_mode = BaseMaterial3D.CULL_DISABLED
			beam.material_override = bm
			beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			beam.position = at + Vector3(0, 3.4 + 4.5, 0)
			add_child(beam)
			_bob.append([beam, beam.position.y, 0.6 + 0.1 * (sx + sz)])
	# Stone guardians watching from both flanks.
	for sx in [-1, 1]:
		var st := prop("dragon_statue", Vector3(sx * 12.2, -0.3, 0), -sx * PI / 2, 5.4, true)
		if st:
			var up := SpotLight3D.new()
			up.light_color = Color(theme["accent"]).lerp(Color.WHITE, 0.4)
			up.light_energy = 5.0
			up.spot_range = 9.0
			up.spot_angle = 38.0
			up.position = Vector3(sx * 9.6, 0.3, 0)
			add_child(up)
			up.look_at(Vector3(sx * 12.2, 3.0, 0))


const CROWD_SH := """
shader_type spatial;
render_mode cull_back;
uniform int part = 0;            // 0 body, 1 head, 2 arms, 3 glow stick, 4 legs (somebody standing)
uniform float cheer = 0.0;       // 0 a quiet moment .. 1 the whole house on its feet (set by the duel)
uniform float lift = 0.0;        // how far up the body starts: 0 sitting in a seat, leg length standing
uniform float shoe = 0.07;       // (legs) below this height it is the shoe
uniform float sitting = 0.0;     // (legs) 1: the legs of somebody in a seat, thighs forward
varying vec3 lp;
varying float h;
float hash(float p) { return fract(sin(p * 78.233) * 43758.5453); }
void vertex() {
	float id = float(INSTANCE_ID);
	h = hash(id + 5.0);
	float ph = hash(id) * 6.283;
	// Some fans are calm, some never sit still, and now and then a wave goes round the stands.
	float excite = 0.5 + 0.5 * sin(TIME * 0.5 + hash(id + 2.0) * 6.283);
	float ang = atan(MODEL_MATRIX[3].x, MODEL_MATRIX[3].z);
	float wave = smoothstep(0.6, 1.0, sin(TIME * 1.1 - ang * 2.0));
	// When something big happens on the field the fans nearest to losing it go first: at half a
	// cheer half of them are up, at a full one everybody is.
	float mine = smoothstep(hash(id + 9.0) * 0.85, hash(id + 9.0) * 0.85 + 0.15, cheer);
	float jump = abs(sin(TIME * (3.0 + hash(id + 1.0) * 2.5 + mine * 2.0) + ph)) * (0.03 + 0.16 * max(excite * excite * 0.6, wave) + 0.2 * mine);
	lp = VERTEX - vec3(0.0, lift, 0.0);
	// (0.88.0) Nobody is frozen: they breathe, look about, lean in when it gets good, and the ones
	// who are not on their feet clap.
	if (part == 0) {
		float br = 1.0 + 0.03 * sin(TIME * 1.7 + ph);
		VERTEX.z *= mix(1.0, br, smoothstep(0.15, 0.5, lp.y));
	}
	if (part == 1 || part == 5) {
		// The head turns to follow the game, each at their own pace, and nods a little.
		float turn = sin(TIME * 0.45 + ph * 1.7) * 0.42 * (1.0 - mine);
		float nod = sin(TIME * 0.8 + ph) * 0.07 + mine * 0.12;
		vec3 hv = VERTEX - vec3(0.0, 0.66 + lift, 0.0);
		if (part == 5) {
			// Hair: short (tucked into the head), a bob, or long down the back.
			float kind = fract(h * 17.0);
			vec3 hc = vec3(0.0, 0.17, -0.025);
			if (kind < 0.4) { hv = hc + (hv - hc) * 0.88; }
			else if (kind > 0.72) { hv.y -= max(0.0, -(hv.z + 0.02)) * step(hv.y, 0.2) * 2.2; }
		}
		float c2 = cos(turn); float s2 = sin(turn);
		hv = vec3(hv.x * c2 + hv.z * s2, hv.y, -hv.x * s2 + hv.z * c2);
		float c3 = cos(nod); float s3 = sin(nod);
		hv = vec3(hv.x, hv.y * c3 - hv.z * s3, hv.y * s3 + hv.z * c3);
		VERTEX = hv + vec3(0.0, 0.66 + lift, 0.0);
	}
	if (part == 2 || part == 3) {
		float up = max(max(wave, smoothstep(0.7, 0.95, excite)), mine);
		if (part == 3 && h < 0.72) { VERTEX *= 0.0; }
		// Clapping: the hands come forward, meet and part, fast.
		float clap = step(0.5, hash(id + 4.0)) * smoothstep(0.3, 0.55, excite) * (1.0 - up);
		vec3 pv = VERTEX - vec3(0.0, 0.62 + lift, 0.0);
		float a = -(up * (2.5 + 0.3 * sin(TIME * 7.0 + ph)) + clap * 0.55);      // (up through the front, toward the field)
		float c = cos(a); float s = sin(a);
		pv = vec3(pv.x, pv.y * c - pv.z * s, pv.y * s + pv.z * c);
		pv.x *= mix(1.0, 0.3 + 0.5 * abs(sin(TIME * 8.0 + ph)), clap * smoothstep(0.1, 0.4, -pv.y + pv.z));
		VERTEX = pv + vec3(0.0, 0.62 + lift, 0.0);
	}
	if (part != 4) {
		// The whole body leans: back in the seat in a quiet moment, forward when something happens.
		float lean = sin(TIME * 0.35 + ph * 2.3) * 0.05 + (excite * excite * 0.1 + mine * 0.08) * (1.0 - step(0.01, lift));
		vec3 bv = VERTEX - vec3(0.0, lift, 0.0);
		float c4 = cos(lean); float s4 = sin(lean);
		bv = vec3(bv.x, bv.y * c4 - bv.z * s4, bv.y * s4 + bv.z * c4);
		VERTEX = bv + vec3(0.0, lift, 0.0);
	}
	// Somebody on their feet bounces from the knees: the feet stay on the ground. Somebody in a
	// seat comes up off it from the knees too: the thigh lifts at the hip, the shin stays.
	if (part == 4) { jump *= sitting > 0.5 ? clamp(1.0 - VERTEX.z / 0.38, 0.0, 1.0) * step(0.0, VERTEX.y) : clamp(VERTEX.y / max(lift, 0.01), 0.0, 1.0); }
	VERTEX.y += jump;
	VERTEX.x += sin(TIME * 1.3 + ph) * 0.03;
}
void fragment() {
	vec3 col = COLOR.rgb;
	if (part == 1) {
		vec3 skin = mix(vec3(0.96, 0.8, 0.66), vec3(0.42, 0.28, 0.2), h * h);
		vec3 hair = mix(vec3(0.08, 0.06, 0.05), mix(vec3(0.55, 0.35, 0.12), vec3(0.85, 0.75, 0.4), fract(h * 7.0)), step(0.45, fract(h * 3.0)));
		float cap = smoothstep(0.76, 0.8, lp.y - lp.z * 0.35);
		col = mix(skin, hair, cap);
	} else if (part == 2) {
		// Short sleeves for half of them; the hand is always skin.
		float bare = max(step(lp.y, 0.34) * step(0.5, fract(h * 11.0)), step(length(lp - vec3(sign(lp.x) * 0.245, 0.1, 0.22)), 0.075));
		col = mix(col, mix(vec3(0.96, 0.8, 0.66), vec3(0.42, 0.28, 0.2), h * h), bare);
	} else if (part == 5) {
		col = mix(vec3(0.08, 0.06, 0.05), mix(vec3(0.55, 0.35, 0.12), vec3(0.85, 0.75, 0.4), fract(h * 7.0)), step(0.45, fract(h * 3.0)));
	} else if (part == 0) {
		// Not everybody in one plain color: a jacket open over a lighter shirt, or a band across the chest.
		float look = fract(h * 19.0);
		if (look < 0.28) { col = mix(col, col * 0.45 + vec3(0.5), step(abs(lp.x), 0.07) * step(0.0, lp.z)); }
		else if (look < 0.5) { col = mix(col, vec3(0.93), step(abs(lp.y - 0.42), 0.045)); }
		else if (look < 0.62) { col *= mix(1.0, 0.55, step(lp.y, 0.3)); }
	}
	// Somebody dressed in the dark is a shape in the dark, head to foot (the shadow field).
	float shade = 1.0 - step(0.5, COLOR.a);      // marked by a color with no alpha
	col = mix(col, COLOR.rgb, shade);
	if (part == 4 && shade < 0.5) {
		// Trousers: dark blue, grey, khaki or black, and a shoe at the bottom.
		float t = fract(h * 13.0);
		col = t < 0.3 ? vec3(0.12, 0.16, 0.28) : (t < 0.55 ? vec3(0.2, 0.2, 0.22) : (t < 0.8 ? vec3(0.42, 0.36, 0.26) : vec3(0.06, 0.06, 0.07)));
		col = mix(vec3(0.05), col, step(shoe, lp.y + lift));
	}
	ALBEDO = col;
	ROUGHNESS = 0.85;
	if (part == 3) {
		vec3 g = fract(h * 5.0) < 0.34 ? vec3(0.2, 0.95, 1.0) : (fract(h * 5.0) < 0.67 ? vec3(1.0, 0.3, 0.75) : vec3(1.0, 0.85, 0.2));
		ALBEDO = g;
		EMISSION = g * 3.0;
	}
}
"""

const FLASH_SH := """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled;
uniform float cheer = 0.0;
float hash(float p) { return fract(sin(p * 91.7) * 43758.5453); }
varying float id;
void vertex() {
	id = float(INSTANCE_ID);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
}
void fragment() {
	float on = step(0.985 - cheer * 0.16, hash(id + floor(TIME * 9.0) * 13.0));
	float d = length(UV - 0.5) * 2.0;
	float star = max(0.0, 1.0 - d) + max(0.0, 0.25 - abs(UV.x - 0.5) * abs(UV.y - 0.5) * 60.0);
	ALBEDO = vec3(1.0, 0.98, 0.9);
	ALPHA = clamp(star, 0.0, 1.0) * on;
}
"""

var _crowd_mesh: ArrayMesh
var _cheer_mats: Array = []       # every material of everybody watching (they all hear the same cheer)
var _crowd_at: Array = []         # [where a group stands, how many]: for the camera to find them


## One fan: body, head, two arms and a glow stick, each its own surface so the shader can tell
## them apart. (0.88.0) A person now, not a skittle: shoulders wider than the waist and a flat
## chest, a neck, hair with some body to it, arms bent at the elbow with hands that rest forward
## on the lap, and, in a seat, legs: thighs forward and shins down. About 500 triangles each, and
## the shader moves all of it. The lowest "people" setting keeps the old figure (half the triangles).
func _fan_mesh() -> ArrayMesh:
	if _crowd_mesh:
		return _crowd_mesh
	var sh := Shader.new()
	sh.code = CROWD_SH
	var am := ArrayMesh.new()
	var parts: Array = _fan_parts()
	var kinds: Array = [0, 1, 2, 3, 5] if parts.size() == 5 else [0, 1, 2, 3]
	for k in parts.size():
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for piece in parts[k]:
			st.append_from(piece[0], 0, piece[1])
		st.commit(am)
		var m := ShaderMaterial.new()
		m.shader = sh
		m.set_shader_parameter("part", int(kinds[k]))
		am.surface_set_material(k, m)
	if parts.size() == 5:
		# Legs for the seat: thighs forward from the hip, shins down from the knee.
		# (Plain tubes, five sides: there are two thousand of these people in the Dome, and the
		# whole figure has to cost what the old skittle did, about 330 triangles.)
		var thigh := CylinderMesh.new()
		thigh.top_radius = 0.075
		thigh.bottom_radius = 0.09
		thigh.height = 0.44
		thigh.radial_segments = 5
		thigh.rings = 0
		thigh.cap_bottom = false
		var shin := CylinderMesh.new()
		shin.top_radius = 0.075
		shin.bottom_radius = 0.06
		shin.height = 0.44
		shin.radial_segments = 5
		shin.rings = 0
		shin.cap_top = false
		var lt := SurfaceTool.new()
		lt.begin(Mesh.PRIMITIVE_TRIANGLES)
		for lx: float in [-0.1, 0.1]:
			lt.append_from(thigh, 0, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(lx, 0.09, 0.19)))
			lt.append_from(shin, 0, Transform3D(Basis.IDENTITY, Vector3(lx, -0.11, 0.38)))
		lt.commit(am)
		var lm := ShaderMaterial.new()
		lm.shader = sh
		lm.set_shader_parameter("part", 4)
		lm.set_shader_parameter("shoe", -0.24)
		lm.set_shader_parameter("sitting", 1.0)
		am.surface_set_material(am.get_surface_count() - 1, lm)
	_crowd_mesh = am
	for k in am.get_surface_count():
		_cheer_mats.append(am.surface_get_material(k))
	return am


## The pieces of somebody from the hips up, one list per surface: body, head, arms, glow stick
## and (the new figure) hair.
func _fan_parts() -> Array:
	var parts: Array = []
	if int(Settings.gfx.get("people", 2)) <= 0 or OS.get_environment("OLD_FANS") != "":      # (dev: OLD_FANS=1 for a before / after picture)
		# (0.97.4) The three lower phone levels: fewer sides still. From the stands' distance a
		# six-sided head reads as round, and the crowd was most of a phone duel's triangles.
		var lite := Settings.device_lite()
		var body0 := CapsuleMesh.new()
		body0.radius = 0.2
		body0.height = 0.66
		body0.radial_segments = 6 if lite else 8
		body0.rings = 1 if lite else 2
		parts.append([[body0, Transform3D(Basis.IDENTITY, Vector3(0, 0.33, 0))]])
		var head0 := SphereMesh.new()
		head0.radius = 0.15
		head0.height = 0.3
		head0.radial_segments = 6 if lite else 10
		head0.rings = 3 if lite else 5
		parts.append([[head0, Transform3D(Basis.IDENTITY, Vector3(0, 0.78, 0))]])
		var arm0 := CapsuleMesh.new()
		arm0.radius = 0.06
		arm0.height = 0.42
		arm0.radial_segments = 4 if lite else 6
		arm0.rings = 0 if lite else 1
		parts.append([[arm0, Transform3D(Basis.IDENTITY, Vector3(-0.26, 0.42, 0))], [arm0, Transform3D(Basis.IDENTITY, Vector3(0.26, 0.42, 0))]])
		var stick0 := BoxMesh.new()
		stick0.size = Vector3(0.045, 0.34, 0.045)
		parts.append([[stick0, Transform3D(Basis.IDENTITY, Vector3(0.26, 0.06, 0))]])
		return parts
	var flat := Basis.from_scale(Vector3(1.0, 1.0, 0.6))
	# Body: wide at the shoulders, narrower at the waist, flat front to back, rounded on top.
	var chest := CylinderMesh.new()
	chest.top_radius = 0.215
	chest.bottom_radius = 0.165
	chest.height = 0.5
	chest.radial_segments = 8
	chest.rings = 0
	chest.cap_top = false
	var dome := SphereMesh.new()
	dome.radius = 0.215
	dome.height = 0.2
	dome.radial_segments = 8
	dome.rings = 2
	parts.append([[chest, Transform3D(flat, Vector3(0, 0.31, 0))], [dome, Transform3D(flat, Vector3(0, 0.555, 0))]])
	# Head on a neck.
	var head := SphereMesh.new()
	head.radius = 0.14
	head.height = 0.31
	head.radial_segments = 8
	head.rings = 4
	var neck := CylinderMesh.new()
	neck.top_radius = 0.055
	neck.bottom_radius = 0.065
	neck.height = 0.12
	neck.radial_segments = 5
	neck.rings = 0
	neck.cap_top = false
	neck.cap_bottom = false
	parts.append([[head, Transform3D(Basis.IDENTITY, Vector3(0, 0.8, 0.01))], [neck, Transform3D(Basis.IDENTITY, Vector3(0, 0.65, 0))]])
	# Arms: down from the shoulder, bent at the elbow, the hands forward over the lap.
	var upper := CylinderMesh.new()
	upper.top_radius = 0.062
	upper.bottom_radius = 0.05
	upper.height = 0.32
	upper.radial_segments = 5
	upper.rings = 0
	upper.cap_bottom = false
	var fore := CylinderMesh.new()
	fore.top_radius = 0.05
	fore.bottom_radius = 0.042
	fore.height = 0.3
	fore.radial_segments = 5
	fore.rings = 0
	fore.cap_top = false
	fore.cap_bottom = false
	var hand := SphereMesh.new()
	hand.radius = 0.055
	hand.height = 0.11
	hand.radial_segments = 5
	hand.rings = 2
	var arms: Array = []
	for sx: float in [-1.0, 1.0]:
		arms.append([upper, Transform3D(Basis(Vector3.FORWARD, sx * 0.1), Vector3(sx * 0.255, 0.43, 0))])
		arms.append([fore, Transform3D(Basis(Vector3.RIGHT, -0.95), Vector3(sx * 0.25, 0.2, 0.11))])
		arms.append([hand, Transform3D(Basis.IDENTITY, Vector3(sx * 0.245, 0.1, 0.22))])
	parts.append(arms)
	var stick := BoxMesh.new()
	stick.size = Vector3(0.04, 0.3, 0.04)
	parts.append([[stick, Transform3D(Basis.IDENTITY, Vector3(0.245, 0.24, 0.24))]])
	# Hair: a little wider than the head and set back, so the face shows under it.
	var hair := SphereMesh.new()
	hair.radius = 0.155
	hair.height = 0.31
	hair.radial_segments = 8
	hair.rings = 4
	parts.append([[hair, Transform3D(Basis.IDENTITY, Vector3(0, 0.83, -0.025))]])
	return parts


## Somebody standing: the same fan with legs under them, a good head taller than one in a seat.
const LEGS := 0.66
var _stand_mesh_cache: ArrayMesh


func _stand_mesh() -> ArrayMesh:
	if _stand_mesh_cache:
		return _stand_mesh_cache
	var seated := _fan_mesh()
	var sh: Shader = (seated.surface_get_material(0) as ShaderMaterial).shader
	var am := ArrayMesh.new()
	var up := Transform3D(Basis.IDENTITY, Vector3(0, LEGS, 0))
	for k in seated.get_surface_count():
		var kind := int((seated.surface_get_material(k) as ShaderMaterial).get_shader_parameter("part"))
		if kind == 4:
			continue      # (the legs of a seat: somebody standing has their own, below)
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.append_from(seated, k, up)
		st.commit(am)
		var m := ShaderMaterial.new()
		m.shader = sh
		m.set_shader_parameter("part", kind)
		m.set_shader_parameter("lift", LEGS)
		am.surface_set_material(am.get_surface_count() - 1, m)
		_cheer_mats.append(m)
	var leg := CapsuleMesh.new()
	leg.radius = 0.095
	leg.height = LEGS + 0.12
	leg.radial_segments = 6
	leg.rings = 1
	var lt := SurfaceTool.new()
	lt.begin(Mesh.PRIMITIVE_TRIANGLES)
	for lx: float in [-0.105, 0.105]:
		lt.append_from(leg, 0, Transform3D(Basis.IDENTITY, Vector3(lx, (LEGS + 0.12) / 2.0, 0)))
	lt.commit(am)
	var lm := ShaderMaterial.new()
	lm.shader = sh
	lm.set_shader_parameter("part", 4)
	lm.set_shader_parameter("lift", LEGS)
	am.surface_set_material(am.get_surface_count() - 1, lm)
	_cheer_mats.append(lm)
	_stand_mesh_cache = am
	return am


func _crowd(center: Vector3, radius_from: float, radius_to: float, rows: int, arc_from: float, arc_to: float, base_y: float, step_h: float) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = _fan_mesh()
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var palette := [Color("e0533f"), Color("3f7be0"), Color("e8e8ee"), Color("2b2b33"), Color("f0c040"), Color("3fbf8a"), Color("8a4fd9"), Color("d9d2c4"), Color("26364f")]
	var spots: Array = []
	# (0.96.4) A phone or tablet on Battery or Balanced seats about half: on a small screen the
	# stands still read as full, and the crowd was most of a duel's triangles.
	var empty := 0.5 if ((Device.real_mobile() or Settings.device_lite()) and int(Settings.gfx.get("people", 2)) <= 0) else 0.1
	if int(Settings.gfx.get("people", 2)) < 0:
		empty = 0.75      # (0.97.0: Very Low, a quarter of the seats)
	for r in rows:
		var rad := lerpf(radius_from, radius_to, float(r) / maxf(1.0, rows - 1.0))
		# Rows fill by how long they are, with the odd empty seat.
		var per_row := int(rad * absf(arc_to - arc_from) / 0.62)
		for k in per_row:
			if rng.randf() < empty:
				continue
			var a := lerpf(arc_from, arc_to, (k + 0.2 + rng.randf() * 0.6) / per_row)
			spots.append([a, rad, base_y + r * step_h + 0.02])
	mm.instance_count = spots.size()
	StartLog.say("duel crowd: %d people in the stands, %d triangles each" % [spots.size(), ModelSlim.tris_of(mm.mesh)])
	for k in 5:
		var ca := lerpf(arc_from, arc_to, (k + 0.5) / 5.0)
		_crowd_at.append([center + Vector3(sin(ca) * radius_from, base_y + 1.5, cos(ca) * radius_from), spots.size() / 5])
	for i in spots.size():
		var a: float = spots[i][0]
		var p := center + Vector3(sin(a) * float(spots[i][1]), float(spots[i][2]), cos(a) * float(spots[i][1]))
		var sc := rng.randf_range(0.9, 1.12)
		# Facing the field; arms lift toward it.
		var bs := Basis(Vector3.UP, a + PI + rng.randf_range(-0.25, 0.25)).scaled(Vector3(sc, sc * rng.randf_range(0.92, 1.08), sc))
		mm.set_instance_transform(i, Transform3D(bs, p))
		mm.set_instance_color(i, palette[rng.randi() % palette.size()].darkened(rng.randf() * 0.35))
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mmi)
	# Camera flashes popping all over the stands.
	var fm := MultiMesh.new()
	fm.transform_format = MultiMesh.TRANSFORM_3D
	var q := QuadMesh.new()
	q.size = Vector2(1.5, 1.5)
	var fsh := Shader.new()
	fsh.code = FLASH_SH
	var fmat := ShaderMaterial.new()
	fmat.shader = fsh
	q.material = fmat
	_flash_mats.append(fmat)
	fm.mesh = q
	fm.instance_count = mini(90, spots.size())
	for i in fm.instance_count:
		var sp: Array = spots[rng.randi() % spots.size()]
		fm.set_instance_transform(i, Transform3D(Basis.IDENTITY, center + Vector3(sin(float(sp[0])) * float(sp[1]), float(sp[2]) + 0.8, cos(float(sp[0])) * float(sp[1]))))
	var fmi := MultiMeshInstance3D.new()
	fmi.multimesh = fm
	fmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fmi.extra_cull_margin = 4.0
	add_child(fmi)


func _stands(radius: float, rows: int, arc_from: float, arc_to: float, color: Color) -> void:
	var seat := mat(color, 0.7)
	for r in rows:
		var rad := radius + r * 1.3
		var segs := 40
		for k in segs:
			var a := lerpf(arc_from, arc_to, (k + 0.5) / segs)
			var len := rad * absf(arc_to - arc_from) / segs * 1.04
			var b := box(Vector3(len, 0.55, 1.3), Vector3(sin(a) * rad, r * 0.55 + 0.25, cos(a) * rad), seat, false)
			b.rotation.y = a
	_crowd(Vector3.ZERO, radius, radius + (rows - 1) * 1.3, rows, arc_from, arc_to, 0.5, 0.55)


func _screen(text: String, pos: Vector3, rot: float, w: float, h: float, color: Color) -> void:
	var n := Node3D.new()
	n.position = pos
	n.rotation.y = rot
	add_child(n)
	box(Vector3(w + 0.6, h + 0.6, 0.4), Vector3(0, 0, -0.25), mat(Color(0.1, 0.1, 0.12), 0.5, 0.5), false, n)
	box(Vector3(w, h, 0.05), Vector3.ZERO, glow_mat(Color(color).darkened(0.6), 1.0), false, n)
	var l := Label3D.new()
	l.text = text
	l.font_size = int(h * 90)
	l.pixel_size = 0.01
	l.modulate = Color(color) * 2.2
	l.shaded = false
	l.position = Vector3(0, 0, 0.05)
	l.font = load("res://assets/fonts/Rajdhani-SemiBold.ttf")
	n.add_child(l)


func _spotlight(pos: Vector3, target: Vector3, color: Color) -> void:
	var s := SpotLight3D.new()
	s.light_color = color
	s.light_energy = 6.0
	s.spot_range = 40.0
	s.spot_angle = 14.0
	s.light_volumetric_fog_energy = 3.0
	s.position = pos
	add_child(s)
	s.look_at_from_position(pos, target)
	_spots.append([s, target, color, s.light_energy])
	cyl(0.25, 0.4, 0.6, pos, mat(Color(0.15, 0.15, 0.17), 0.4, 0.7))


# ------------------------------------------------------------------ themes

func _rooftop() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	var concrete := _tile_material(Color(0.32, 0.31, 0.34), 2.0)
	box(Vector3(34, 0.2, 28), Vector3(0, -0.15, 0), concrete, false)
	var rail := mat(Color(0.6, 0.62, 0.66), 0.35, 0.8)
	for side in [-1, 1]:
		box(Vector3(34, 1.0, 0.4), Vector3(0, 0.5, side * 14.0), mat(Color(0.3, 0.3, 0.33)), false)
		box(Vector3(0.4, 1.0, 28), Vector3(side * 17.0, 0.5, 0), mat(Color(0.3, 0.3, 0.33)), false)
		box(Vector3(34, 0.08, 0.08), Vector3(0, 1.6, side * 14.0), rail, false)
		box(Vector3(0.08, 0.08, 28), Vector3(side * 17.0, 1.6, 0), rail, false)
	# Helipad-style marking and rooftop gear
	box(Vector3(2.0, 2.4, 3.0), Vector3(-14, 1.2, -10), mat(Color(0.5, 0.5, 0.55), 0.5, 0.5), false)
	box(Vector3(3.0, 3.0, 3.0), Vector3(13, 1.5, -11), mat(Color(0.35, 0.35, 0.4), 0.6), false)
	# Skyline all around
	for i in 46:
		var a := rng.randf() * TAU
		var d := rng.randf_range(32.0, 70.0)
		var h := rng.randf_range(14.0, 70.0)
		var w := rng.randf_range(7.0, 14.0)
		var p := Vector3(sin(a) * d, -30.0, cos(a) * d)
		building(p, Vector3(w, h + 30.0, w), rng)
	var tower := window_material(Color(0.3, 0.36, 0.5), 7.0, Color("7cc4ff"))
	tower.set_shader_parameter("style", 1.0)
	box(Vector3(16, 110, 16), Vector3(-26, 25, -60), tower, false)
	neon_sign("KC", Vector3(-26, 66, -51.9), Color("7cc4ff"), 1400, 0.0, false)
	# Floating blimp with a screen
	var blimp := Node3D.new()
	blimp.position = Vector3(18, 22, -40)
	add_child(blimp)
	var body := MeshInstance3D.new()
	var cap := CapsuleMesh.new()
	cap.radius = 3.0
	cap.height = 14.0
	body.mesh = cap
	body.material_override = mat(Color(0.85, 0.86, 0.9), 0.4, 0.2)
	body.rotation.z = PI / 2
	blimp.add_child(body)
	box(Vector3(6, 2.2, 0.1), Vector3(0, 0, 3.0), glow_mat(theme["accent"], 2.0), false, blimp)
	_bob.append([blimp, 22.0, 0.3])


func _dome() -> void:
	box(Vector3(80, 0.2, 80), Vector3(0, -0.15, 0), mat(Color(0.06, 0.08, 0.14), 0.15, 0.7), false)
	_stands(17.0, 9, -PI, PI, Color(0.16, 0.2, 0.3))
	# Dome ribs
	var rib := mat(Color(0.75, 0.82, 0.95), 0.3, 0.8)
	for k in 12:
		var arc := Node3D.new()
		arc.rotation.y = k * TAU / 12
		add_child(arc)
		for s in 14:
			var a := s * (PI / 2) / 14
			var r := 30.0
			var seg := box(Vector3(0.5, 0.5, 2.4), Vector3(0, sin(a) * r * 0.7, cos(a) * r), rib, false, arc)
			seg.rotation.x = -a
	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 27.0
	tm.outer_radius = 27.6
	tm.rings = 96
	ring.mesh = tm
	ring.material_override = glow_mat(theme["accent"], 3.0)
	ring.position.y = 10.0
	add_child(ring)
	for k in 4:
		var a := k * TAU / 4 + PI / 4
		_screen("KAIBACORP", Vector3(sin(a) * 26, 14, cos(a) * 26), a + PI, 10, 5, theme["accent"])
	for k in 6:
		var a := k * TAU / 6
		_spotlight(Vector3(sin(a) * 24, 18, cos(a) * 24), Vector3(0, 0, 0), Color(0.85, 0.92, 1.0))


func _academy() -> void:
	box(Vector3(80, 0.2, 80), Vector3(0, -0.15, 0), mat(Color(0.2, 0.08, 0.08), 0.3, 0.3), false)
	var lines := glow_mat(theme["accent2"], 1.5)
	for r in [10.5, 12.0]:
		var ring := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = r
		tm.outer_radius = r + 0.12
		tm.rings = 96
		ring.mesh = tm
		ring.material_override = lines
		ring.scale = Vector3(1, 0.05, 0.7)
		add_child(ring)
	_stands(16.0, 10, -PI * 0.92, PI * 0.92, Color(0.35, 0.12, 0.12))
	var banner_cols := [Color("d02030"), Color("f0c040"), Color("3070e0")]
	for k in 9:
		var a := lerpf(-PI * 0.8, PI * 0.8, k / 8.0)
		var n := Node3D.new()
		n.position = Vector3(sin(a) * 30, 12, cos(a) * 30)
		n.rotation.y = a + PI
		add_child(n)
		box(Vector3(2.4, 7.0, 0.1), Vector3.ZERO, mat(banner_cols[k % 3], 0.8), false, n)
		box(Vector3(2.6, 0.2, 0.2), Vector3(0, 3.6, 0), mat(Color(0.8, 0.7, 0.3), 0.3, 0.8), false, n)
	_screen("DUEL ACADEMY", Vector3(0, 16, -31), 0.0, 16, 6, theme["accent2"])
	for k in 4:
		var a := k * TAU / 4 + PI / 4
		_spotlight(Vector3(sin(a) * 26, 22, cos(a) * 26), Vector3(0, 0, 0), Color(1.0, 0.9, 0.75))


func _junkyard() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	box(Vector3(90, 0.2, 90), Vector3(0, -0.15, 0), mat(Color(0.18, 0.14, 0.11), 0.95), false)
	var rust := [Color(0.45, 0.25, 0.14), Color(0.3, 0.3, 0.32), Color(0.5, 0.42, 0.3), Color(0.25, 0.2, 0.18), Color(0.4, 0.15, 0.12)]
	for i in 140:
		var a := rng.randf() * TAU
		var d := rng.randf_range(13.0, 40.0)
		var p := Vector3(sin(a) * d, 0, cos(a) * d)
		var s := rng.randf_range(0.8, 3.4)
		var m := mat(rust[rng.randi() % rust.size()], rng.randf_range(0.6, 0.95), rng.randf_range(0.0, 0.6))
		var b: MeshInstance3D
		if rng.randf() < 0.6:
			b = box(Vector3(s, s * rng.randf_range(0.4, 1.0), s * rng.randf_range(0.6, 1.4)), p + Vector3(0, s * 0.3 + (d - 13.0) * 0.08, 0), m, false)
		else:
			b = cyl(s * 0.4, s * 0.4, s * 1.5, p + Vector3(0, s * 0.4 + (d - 13.0) * 0.08, 0), m)
		b.rotation = Vector3(rng.randf_range(-0.6, 0.6), rng.randf() * TAU, rng.randf_range(-0.6, 0.6))
	# Crane
	var steel := mat(Color(0.8, 0.55, 0.15), 0.6, 0.5)
	box(Vector3(1.2, 22, 1.2), Vector3(-20, 11, -24), steel, false)
	var arm := box(Vector3(26, 1.0, 1.0), Vector3(-12, 22, -24), steel, false)
	arm.rotation.y = 0.4
	# The bright city across the water
	for i in 30:
		var x := lerpf(-90, 90, i / 29.0) + rng.randf_range(-3, 3)
		var h := rng.randf_range(10, 45)
		building(Vector3(x, -10, -95 - rng.randf() * 15), Vector3(rng.randf_range(5, 10), h + 10, 8), rng)
	box(Vector3(220, 0.1, 50), Vector3(0, -0.4, -70), mat(Color(0.05, 0.07, 0.1), 0.02, 0.2), false)
	for k in 2:
		_spotlight(Vector3(-14 + k * 28, 9, -14), Vector3(0, 0, 0), Color(1.0, 0.7, 0.4))


func _heartland() -> void:
	box(Vector3(90, 0.2, 90), Vector3(0, -0.15, 0), _tile_material(Color(0.16, 0.12, 0.18), 3.0), false)
	var pink := glow_mat(theme["accent2"], 2.5)
	var gold := glow_mat(theme["accent"], 2.5)
	for k in 16:
		var a := k * TAU / 16
		var line := box(Vector3(0.12, 0.04, 30), Vector3(sin(a) * 25, 0.0, cos(a) * 25), pink if k % 2 == 0 else gold, false)
		line.rotation.y = a
	# Spire with floating rings
	var spire := Node3D.new()
	spire.position = Vector3(0, 0, -50)
	add_child(spire)
	cyl(1.5, 6.0, 90, Vector3(0, 45, 0), mat(Color(0.85, 0.8, 0.9), 0.25, 0.7), spire, 24)
	for i in 5:
		var ring := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = 7.0 + i * 1.5
		tm.outer_radius = 7.5 + i * 1.5
		tm.rings = 64
		ring.mesh = tm
		ring.material_override = pink if i % 2 == 0 else gold
		ring.position = Vector3(0, 20 + i * 14, 0)
		ring.rotation.x = 0.25
		ring.set_meta("spin", 0.15 + i * 0.05)
		spire.add_child(ring)
		_spin.append(ring)
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	for i in 30:
		var a := rng.randf() * TAU
		var d := rng.randf_range(35.0, 75.0)
		building(Vector3(sin(a) * d, -10, cos(a) * d), Vector3(rng.randf_range(6, 12), rng.randf_range(20, 60), rng.randf_range(6, 12)), rng)
	if FieldThemes.has_place("heartland"):
		# (inside the duel's picture: bunches of balloons tied down along both sides, flower boxes at the corners)
		var cols := [Color(1.0, 0.35, 0.65), Color(1.0, 0.82, 0.25), Color(0.4, 0.85, 1.0), Color(0.7, 0.5, 1.0)]
		var string_m := mat(Color(0.95, 0.95, 0.95), 0.8)
		var k := 0
		for at: Vector3 in [Vector3(-6.85, 0, -2.3), Vector3(6.85, 0, -1.9), Vector3(-6.75, 0, 2.2), Vector3(6.8, 0, 2.5)]:
			cyl(0.12, 0.16, 0.12, at + Vector3(0, 0.06, 0), mat(Color(0.95, 0.9, 0.95), 0.4, 0.3), null, 10)
			for b in 3:
				var bn := Node3D.new()
				var top := at + Vector3(cos(b * 2.1 + k) * 0.34, 1.25 + b * 0.22, sin(b * 2.1 + k) * 0.34)
				bn.position = top
				add_child(bn)
				var ball := MeshInstance3D.new()
				var sm := SphereMesh.new()
				sm.radius = 0.27
				sm.height = 0.62
				sm.radial_segments = 14
				sm.rings = 8
				ball.mesh = sm
				ball.material_override = mat(cols[(b + k) % cols.size()], 0.25)
				bn.add_child(ball)
				_bob.append([bn, top.y, 0.8 + b * 0.25])
				_rope(at + Vector3(0, 0.1, 0), top - Vector3(0, 0.3, 0), 0.0, string_m, 0.006)
			k += 1
		var pot := mat(Color(0.96, 0.94, 0.97), 0.5)
		for sx: float in [-1.0, 1.0]:
			for sz: float in [-1.0, 1.0]:
				var fp := Vector3(sx * 6.7, 0, sz * 4.3)
				box(Vector3(0.5, 0.26, 1.3), fp + Vector3(0, 0.13, 0), pot, false)
				for q in 5:
					_blob(fp + Vector3(sin(q * 2.4) * 0.08, 0.34, -0.5 + q * 0.25), Vector3(0.3, 0.22, 0.3), mat(cols[q % 2].lerp(Color.WHITE, 0.15), 0.8))


# ------------------------------------------------------------------ fields out in the world

## A low stone border around the playmat, for fields with no stage under them.
func _stone_rim(_col: Color) -> void:
	# (0.99.0) No kerb round the field any more: its edge is the fine frame painted on the ground
	# (see DuelBoard._build_mat), so the field lies in its place instead of in a box.
	if not ("--old-rim" in OS.get_cmdline_user_args()):
		return
	var col := _col
	var m := mat(col, 0.9)
	for side in [-1, 1]:
		box(Vector3(12.9, 0.22, 0.42), Vector3(0, 0.02, side * 4.02), m, false)
		box(Vector3(0.42, 0.22, 8.4), Vector3(side * 6.22, 0.02, 0), m, false)
	for sx in [-1, 1]:
		for sz in [-1, 1]:
			box(Vector3(0.7, 0.5, 0.7), Vector3(sx * 6.22, 0.12, sz * 4.02), mat(col.lightened(0.12), 0.85), false)


## (0.99.0) Tall trees standing close round an open-air field: only their trunks are in the duel's
## picture (the crowns are above the camera), and their shade falls across the grass. A couple of
## fallen logs and drifts of small flowers at the field's edge.
func _grove(rng: RandomNumberGenerator) -> void:
	var bark := mat(Color(0.33, 0.23, 0.15), 0.96)
	var bark2 := mat(Color(0.4, 0.29, 0.19), 0.96)
	for t in [Vector3(-7.0, 0, -4.5), Vector3(7.2, 0, -4.7), Vector3(-9.3, 0, 1.6), Vector3(9.5, 0, 2.4), Vector3(-3.4, 0, -9.6), Vector3(4.8, 0, -10.2), Vector3(-8.4, 0, 6.6), Vector3(8.8, 0, 6.9)]:
		var hgt := rng.randf_range(11.0, 13.0)
		var r := rng.randf_range(0.34, 0.5)
		cyl(r * 0.72, r, hgt, t + Vector3(0, hgt / 2.0, 0), bark if rng.randf() < 0.5 else bark2, null, 12)
		cyl(r, r * 1.5, 0.7, t + Vector3(0, 0.3, 0), bark, null, 10)      # (the foot of the trunk spreads)
		for k in 4:
			_blob(t + Vector3(rng.randf_range(-2.2, 2.2), hgt + rng.randf_range(0.2, 2.4), rng.randf_range(-2.2, 2.2)), Vector3(rng.randf_range(4.5, 6.5), rng.randf_range(2.6, 3.6), rng.randf_range(4.5, 6.5)),
					mat(Color(0.15, 0.4, 0.14).lerp(Color(0.3, 0.56, 0.18), rng.randf()), 0.95))
	for lg in [[Vector3(8.6, 0.24, 5.9), 2.6, 0.25, 0.5], [Vector3(-8.4, 0.2, 4.9), 1.9, 0.2, -0.7], [Vector3(7.6, 0.18, -5.0), 1.5, 0.18, 1.2]]:
		var log := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = float(lg[2])
		cm.bottom_radius = float(lg[2]) * 1.1
		cm.height = float(lg[1])
		cm.radial_segments = 10
		log.mesh = cm
		log.material_override = bark2
		log.position = lg[0]
		log.rotation = Vector3(0, float(lg[3]), PI / 2.0)
		add_child(log)
	var petals := [mat(Color(1.0, 1.0, 0.96), 0.9), mat(Color(1.0, 0.9, 0.45), 0.9), mat(Color(0.96, 0.78, 0.9), 0.9)]
	for i in 70:
		var a := rng.randf() * TAU
		var d := rng.randf_range(7.4, 13.0)
		var fp := Vector3(sin(a) * d * 1.25, 0.05, cos(a) * d * 0.8)
		if absf(fp.x) < 6.6 and absf(fp.z) < 4.4:
			continue
		for k in rng.randi_range(2, 5):
			_blob(fp + Vector3(rng.randf_range(-0.3, 0.3), 0, rng.randf_range(-0.3, 0.3)), Vector3(0.09, 0.05, 0.09), petals[i % 3]).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## (0.99.0) Real tufts of grass standing round the field and at its edges (never on it: the cards
## lie there), swaying a little, lit and shaded by the same sun-through-leaves as the ground under
## them. One mesh drawn many times: 3000 on a computer at High, half below, 700 on a phone, none on
## the lightest machines.
func _tufts(rng: RandomNumberGenerator, dapple: float, base := Color(0.1, 0.2, 0.06), tip := Color(0.4, 0.52, 0.17)) -> void:
	if Settings.device_lite():
		return
	var n := 700 if Device.mobile() else (3000 if int(Settings.gfx.get("detail", 2)) >= 2 else 1500)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for b in 8:
		var a := rng.randf() * TAU
		var lean := Vector3(sin(a), 0, cos(a)) * rng.randf_range(0.04, 0.17)
		var foot := Vector3(rng.randf_range(-0.07, 0.07), 0, rng.randf_range(-0.07, 0.07))
		var side := Vector3(cos(a), 0, -sin(a)) * 0.02
		var h := rng.randf_range(0.14, 0.33)
		st.set_uv(Vector2(0, 0))
		st.add_vertex(foot - side)
		st.set_uv(Vector2(0, 0))
		st.add_vertex(foot + side)
		st.set_uv(Vector2(0, 1))
		st.add_vertex(foot + lean + Vector3(0, h, 0))
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = st.commit()
	mm.instance_count = n
	var i := 0
	while i < n:
		# (thickest close round the field, thinning with distance)
		var d := 1.0 + pow(rng.randf(), 1.6) * 11.0
		var x := rng.randf_range(-1.0, 1.0) * (6.0 + d)
		var z := rng.randf_range(-1.0, 1.0) * (3.85 + d)
		if absf(x) < 6.02 and absf(z) < 3.88:
			continue
		var sc := rng.randf_range(0.8, 1.7)
		mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(sc, sc * rng.randf_range(0.8, 1.3), sc)), Vector3(x, 0.0, z)))
		i += 1
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode unshaded, cull_disabled;
uniform vec3 base_c : source_color = vec3(0.1, 0.2, 0.06);
uniform vec3 tip_c : source_color = vec3(0.4, 0.52, 0.17);
uniform float dapple = 0.9;
varying vec3 tint;
""" + FieldThemes.SUN_GLSL + """
void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float h = UV.y;
	VERTEX.x += sin(TIME * 1.7 + w.x * 0.9 + w.z * 0.7) * 0.04 * h;
	VERTEX.z += cos(TIME * 1.3 + w.x * 0.6) * 0.025 * h;
	vec3 c = mix(base_c, tip_c * (0.85 + 0.3 * t_hash(floor(w.xz * 3.0))), h);
	c *= 1.0 - 0.3 * smoothstep(5.0, 15.0, length(w.xz * vec2(0.72, 1.15)));
	tint = t_sun(c, w.xz, TIME, dapple);
}
void fragment() {
	ALBEDO = tint;
}
"""
	var gm := ShaderMaterial.new()
	gm.shader = sh
	gm.set_shader_parameter("base_c", base)
	gm.set_shader_parameter("tip_c", tip)
	gm.set_shader_parameter("dapple", dapple)
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = gm
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mmi.set_meta("keep", true)
	add_child(mmi)


func _blob(pos: Vector3, size: Vector3, m: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.5
	sm.height = 1.0
	sm.radial_segments = 14
	sm.rings = 7
	mi.mesh = sm
	mi.material_override = m
	mi.scale = size
	mi.position = pos
	add_child(mi)
	return mi


func _cone(pos: Vector3, r: float, h: float, m: Material, sides := 7, top := 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = top
	cm.bottom_radius = r
	cm.height = h
	cm.radial_segments = sides
	mi.mesh = cm
	mi.material_override = m
	mi.position = pos + Vector3(0, h / 2.0, 0)
	add_child(mi)
	return mi


## The land around an open-air field: the same painted ground as the mat running out to the
## horizon, and what belongs in that place standing on it.
func _wild(kind: String) -> void:
	var surface := int(theme.get("surface", 1))
	var ground := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(260, 260)
	ground.mesh = pm
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode unshaded;
uniform int surface = 1;
uniform vec3 haze : source_color = vec3(0.8, 0.9, 1.0);
""" + FieldThemes.GROUND_GLSL + """
void fragment() {
	vec2 p = (UV - 0.5) * 260.0;
	vec3 col = ground_sun(ground_art(ground_detail(ground_color(p, surface, TIME), p), p, TIME), p, TIME) * 0.92;
	col *= 1.0 - 0.3 * smoothstep(5.0, 15.0, length(p * vec2(0.72, 1.15)));
	float far = smoothstep(26.0, 120.0, length(p));
	ALBEDO = mix(col, haze, far * 0.85);
}
"""
	sh.code = FieldThemes.with_shadows(sh.code)
	var gm := ShaderMaterial.new()
	gm.shader = sh
	FieldThemes.detail_into(gm, surface)
	ground.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	gm.set_shader_parameter("surface", surface)
	gm.set_shader_parameter("haze", theme["fog"])
	ground.material_override = gm
	ground.position = Vector3(0, -0.03, 0)
	add_child(ground)
	var rng := RandomNumberGenerator.new()
	rng.seed = 77 + surface
	# Somewhere to stand: a ring of places around the field, never on it.
	var spots: Array = []
	for i in 46:
		var a := rng.randf() * TAU
		var d := rng.randf_range(13.0, 58.0)
		var p := Vector3(sin(a) * d, 0, cos(a) * d)
		if absf(p.x) < 9.5 and absf(p.z) < 10.5:
			continue
		spots.append(p)
	match kind:
		"campus":
			# A duel on the island looks like the island: the Academy itself behind the far duelist,
			# the red dorm on the left and the yellow one on the right, the three dorm colors on
			# flag poles, cherry trees, the volcano, and the sea all the way round.
			_stone_rim(Color(0.8, 0.78, 0.72))
			_tufts(rng, 0.92)
			var main := prop("academy_main", Vector3(0, -0.05, -50.0), 0.0, 52.0)
			if main == null:
				box(Vector3(40, 14, 16), Vector3(0, 7, -46), mat(Color(0.9, 0.9, 0.92), 0.7), false)
				for dk in 3:
					_blob(Vector3(-13.0 + dk * 13.0, 15.0, -46.0), Vector3(9, 7, 9), mat([Color("c8322a"), Color("e8b21e"), Color("2f6fe0")][dk], 0.5))
			var red := plank_dorm(Vector3(-36.0, -0.02, -6.0), PI / 2, Color("c8322a"), false)
			red.set_meta("far", true)
			plank_dorm(Vector3(36.0, -0.02, -10.0), -PI / 2, Color("e8b21e"), false, {"wall": surf("plaster", Color(0.93, 0.88, 0.74)), "roof": surf("roof", Color(0.5, 0.36, 0.2))})
			# A paved walk from the field up to the Academy doors.
			box(Vector3(5.0, 0.06, 20.0), Vector3(0, 0.0, -16.5), _tile_material(Color(0.8, 0.76, 0.68), 1.0), false)
			var dorm_cols := [Color("d02030"), Color("f0c040"), Color("3070e0")]
			for k in 6:
				var fx := (-1.0 if k < 3 else 1.0) * (9.5 + (k % 3) * 3.4)
				_flag(Vector3(fx, 0, -9.0 - (k % 3) * 2.2), dorm_cols[k % 3], 5.2, 0.0)
			for i in spots.size():
				var p: Vector3 = spots[i]
				if p.z < -22.0 or absf(p.x) > 26.0 or (absf(p.x) < 4.0 and p.z < -5.0):
					continue          # (the Academy, the dorms and the walk stand there)
				if i % 3 == 0:
					var sak := prop("sakura", p, rng.randf() * TAU, rng.randf_range(5.0, 7.0), true)
					if sak == null:
						_blob(p + Vector3(0, 2.6, 0), Vector3.ONE * 3.0, mat(Color(0.98, 0.72, 0.8), 0.9))
				elif i % 3 == 1:
					var s := rng.randf_range(0.8, 1.4)
					cyl(0.14 * s, 0.24 * s, 2.4 * s, p + Vector3(0, 1.2 * s, 0), mat(Color(0.34, 0.23, 0.14), 0.95))
					for k in 3:
						_blob(p + Vector3(rng.randf_range(-0.6, 0.6) * s, (2.7 + k * 0.6) * s, rng.randf_range(-0.6, 0.6) * s), Vector3.ONE * rng.randf_range(1.8, 2.6) * s,
								mat(Color(0.16, 0.42, 0.16).lerp(Color(0.34, 0.6, 0.2), rng.randf()), 0.95))
				else:
					_blob(p + Vector3(0, 0.25, 0), Vector3(rng.randf_range(0.8, 1.6), rng.randf_range(0.4, 0.8), rng.randf_range(0.8, 1.4)), mat(Color(0.6, 0.6, 0.62), 0.95))
			# The island's volcano behind the Academy, and the sea: the lawn ends, the water begins.
			_cone(Vector3(58.0, 0, -96.0), 34.0, 30.0, mat(Color(0.36, 0.3, 0.28), 1.0), 12, 7.0)
			_cone(Vector3(-70.0, 0, -90.0), 26.0, 16.0, mat(Color(0.24, 0.44, 0.24), 1.0), 10, 6.0)
			var sea := MeshInstance3D.new()
			var tm := TorusMesh.new()
			tm.inner_radius = 78.0
			tm.outer_radius = 400.0
			tm.rings = 48
			tm.ring_segments = 4
			sea.mesh = tm
			sea.scale = Vector3(1, 0.002, 1)
			sea.position = Vector3(0, 0.05, 0)
			sea.material_override = mat(Color(0.12, 0.42, 0.66), 0.08, 0.3)
			sea.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(sea)
			var beach := MeshInstance3D.new()
			var bm := TorusMesh.new()
			bm.inner_radius = 70.0
			bm.outer_radius = 80.0
			bm.rings = 48
			bm.ring_segments = 4
			beach.mesh = bm
			beach.scale = Vector3(1, 0.002, 1)
			beach.position = Vector3(0, 0.03, 0)
			beach.material_override = mat(Color(0.86, 0.78, 0.58), 0.95)
			beach.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(beach)
		"meadow":
			_stone_rim(Color(0.62, 0.6, 0.55))
			_grove(rng)
			_tufts(rng, 0.92)
			for i in spots.size():
				var p: Vector3 = spots[i]
				if i % 3 == 0:
					_blob(p + Vector3(0, 0.25, 0), Vector3(rng.randf_range(0.8, 2.0), rng.randf_range(0.5, 1.0), rng.randf_range(0.8, 1.6)), mat(Color(0.55, 0.56, 0.58), 0.95))
				else:
					var s := rng.randf_range(0.8, 1.5)
					cyl(0.14 * s, 0.24 * s, 2.4 * s, p + Vector3(0, 1.2 * s, 0), mat(Color(0.34, 0.23, 0.14), 0.95))
					for k in 3:
						_blob(p + Vector3(rng.randf_range(-0.6, 0.6) * s, (2.7 + k * 0.6) * s, rng.randf_range(-0.6, 0.6) * s), Vector3.ONE * rng.randf_range(1.8, 2.6) * s,
								mat(Color(0.16, 0.42, 0.16).lerp(Color(0.34, 0.6, 0.2), rng.randf()), 0.95))
			for i in 9:
				var a := i * TAU / 9.0 + 0.3
				_blob(Vector3(sin(a) * 95.0, -6.0, cos(a) * 95.0), Vector3(rng.randf_range(60, 90), rng.randf_range(22, 40), rng.randf_range(50, 80)), mat(Color(0.2, 0.46, 0.2).lerp(Color(0.5, 0.7, 0.5), 0.35), 1.0))
			# A windmill on the hill behind the far duelist.
			var wm := Vector3(-16.0, 0, -30.0)
			_cone(wm, 2.2, 8.0, mat(Color(0.92, 0.9, 0.84), 0.9), 10, 1.4)
			_cone(wm + Vector3(0, 8.0, 0), 1.9, 2.2, mat(Color(0.62, 0.22, 0.16), 0.8), 10)
			var hub := Node3D.new()
			hub.position = wm + Vector3(0, 7.0, 1.7)
			add_child(hub)
			for k in 4:
				var blade := box(Vector3(0.9, 5.2, 0.08), Vector3(0, 2.8, 0), mat(Color(0.95, 0.93, 0.88), 0.8), false, hub)
				blade.position = Vector3(sin(k * PI / 2.0) * 2.8, cos(k * PI / 2.0) * 2.8, 0)
				blade.rotation.z = -k * PI / 2.0
			hub.set_meta("spin_z", 0.5)
			_spin_z.append(hub)
		"volcano":
			_stone_rim(Color(0.1, 0.08, 0.08))
			var basalt := mat(Color(0.09, 0.075, 0.07), 0.95)
			for i in spots.size():
				var p: Vector3 = spots[i]
				if i % 4 == 0:
					cyl(rng.randf_range(1.0, 2.6), rng.randf_range(1.2, 3.0), 0.05, p + Vector3(0, 0.0, 0), glow_mat(Color("ff6a1a"), 2.6), null, 12)
				else:
					var h := rng.randf_range(1.2, 5.5)
					_cone(p, rng.randf_range(0.6, 1.8), h, basalt, 5 + i % 3).rotation.z = rng.randf_range(-0.2, 0.2)
			var vc := Vector3(8.0, 0, -62.0)
			_cone(vc, 30.0, 26.0, mat(Color(0.11, 0.08, 0.075), 1.0), 12, 7.0)
			cyl(6.6, 6.6, 0.3, vc + Vector3(0, 25.9, 0), glow_mat(Color("ff7a1a"), 4.0), null, 12)
			for k in 3:
				box(Vector3(1.6 - k * 0.3, 14.0, 0.3), vc + Vector3(-5.0 + k * 5.0, 17.0 - k * 2.0, 22.0 - k * 2.5), glow_mat(Color("ff5a10"), 3.0), false).rotation.x = -0.72
			_cone(Vector3(-52.0, 0, -44.0), 18.0, 14.0, mat(Color(0.1, 0.08, 0.075), 1.0), 9, 4.0)
			var glow := OmniLight3D.new()
			glow.light_color = Color("ff6a2a")
			glow.light_energy = 3.0
			glow.omni_range = 26.0
			glow.position = Vector3(0, 5.0, -8.0)
			add_child(glow)
		"peak":
			_stone_rim(Color(0.5, 0.53, 0.6))
			var stone := mat(Color(0.36, 0.38, 0.44), 0.95)
			var snow := mat(Color(0.93, 0.96, 1.0), 0.8)
			for i in spots.size():
				var p: Vector3 = spots[i]
				if i % 3 == 0:
					# A pine: three stacked cones dusted white.
					var s := rng.randf_range(0.8, 1.4)
					cyl(0.12 * s, 0.2 * s, 1.0 * s, p + Vector3(0, 0.5 * s, 0), mat(Color(0.28, 0.2, 0.14), 0.95))
					for k in 3:
						_cone(p + Vector3(0, (0.8 + k * 1.0) * s, 0), (1.3 - k * 0.32) * s, 1.6 * s, mat(Color(0.1, 0.28, 0.2).lerp(Color(0.9, 0.95, 1.0), 0.18 + k * 0.14), 0.9), 8)
				else:
					var bs := Vector3(rng.randf_range(1.0, 3.0), rng.randf_range(0.8, 2.0), rng.randf_range(1.0, 2.4))
					_blob(p + Vector3(0, bs.y * 0.3, 0), bs, stone)
					_blob(p + Vector3(0, bs.y * 0.62, 0), bs * Vector3(0.8, 0.5, 0.8), snow)
			for i in 11:
				var a := i * TAU / 11.0 + 0.2
				var d := rng.randf_range(75.0, 110.0)
				var h := rng.randf_range(34.0, 62.0)
				var at := Vector3(sin(a) * d, -6.0, cos(a) * d)
				_cone(at, h * 0.62, h, mat(Color(0.34, 0.38, 0.48), 1.0), 7)
				_cone(at + Vector3(0, h * 0.58, 0), h * 0.265, h * 0.43, snow, 7)
		"ruins":
			_stone_rim(Color(0.66, 0.58, 0.44))
			var sandstone := mat(Color(0.72, 0.62, 0.44), 0.95)
			for i in spots.size():
				var p: Vector3 = spots[i]
				match i % 4:
					0:
						var h := rng.randf_range(2.0, 6.5)
						cyl(0.5, 0.56, h, p + Vector3(0, h / 2.0, 0), sandstone, null, 12)
						box(Vector3(1.4, 0.3, 1.4), p + Vector3(0, 0.15, 0), sandstone, false)
						if h > 5.0:
							box(Vector3(1.5, 0.4, 1.5), p + Vector3(0, h + 0.2, 0), sandstone, false)
					1:
						var lying := cyl(0.46, 0.5, rng.randf_range(2.0, 4.0), p + Vector3(0, 0.46, 0), sandstone, null, 12)
						lying.rotation = Vector3(PI / 2.0, rng.randf() * TAU, 0)
					2:
						_blob(p + Vector3(0, 0.1, 0), Vector3(rng.randf_range(4.0, 9.0), rng.randf_range(0.8, 1.8), rng.randf_range(3.0, 7.0)), mat(Color(0.8, 0.68, 0.44), 1.0))
					3:
						box(Vector3(rng.randf_range(1.0, 2.2), rng.randf_range(0.6, 1.6), rng.randf_range(1.0, 2.0)), p + Vector3(0, 0.4, 0), sandstone, false).rotation.y = rng.randf() * TAU
			# A gate behind the far duelist and pyramids on the horizon.
			for sx: float in [-1.0, 1.0]:
				cyl(0.8, 0.9, 9.0, Vector3(sx * 4.6, 4.5, -15.0), sandstone, null, 12)
			box(Vector3(12.0, 1.3, 2.0), Vector3(0, 9.6, -15.0), sandstone, false)
			for py in [[Vector3(-40, 0, -70), 30.0], [Vector3(26, 0, -86), 40.0], [Vector3(70, 0, -40), 22.0]]:
				_cone(py[0], float(py[1]), float(py[1]) * 0.78, mat(Color(0.78, 0.66, 0.44), 1.0), 4).rotation.y = PI / 4.0
		"tide":
			# The field sits on a stone slab in knee-deep water.
			box(Vector3(14.6, 0.5, 9.6), Vector3(0, -0.29, 0), mat(Color(0.6, 0.62, 0.6), 0.9), false)
			_stone_rim(Color(0.7, 0.72, 0.7))
			for i in spots.size():
				var p: Vector3 = spots[i]
				if i % 3 == 0:
					# A palm: a leaning trunk and a fan of leaves.
					var lean := rng.randf_range(-0.2, 0.2)
					var h := rng.randf_range(4.0, 6.5)
					_blob(p + Vector3(0, -0.2, 0), Vector3(5.0, 0.9, 5.0), mat(Color(0.86, 0.78, 0.56), 1.0))
					var trunk := cyl(0.14, 0.24, h, p + Vector3(0, h / 2.0, 0), mat(Color(0.5, 0.38, 0.24), 0.95), null, 8)
					trunk.rotation.z = lean
					var top := p + Vector3(-sin(lean) * h * 0.5, h * 0.98, 0)
					for k in 7:
						var leaf := box(Vector3(2.6, 0.06, 0.6), top, mat(Color(0.16, 0.5, 0.22), 0.9), false)
						leaf.rotation = Vector3(0, k * TAU / 7.0, -0.45)
						leaf.position += Vector3(cos(-k * TAU / 7.0), -0.25, sin(-k * TAU / 7.0)) * 1.1
				else:
					_blob(p + Vector3(0, 0.0, 0), Vector3(rng.randf_range(1.0, 3.2), rng.randf_range(0.8, 2.2), rng.randf_range(1.0, 2.6)), mat(Color(0.42, 0.44, 0.46), 0.95))
			for i in 6:
				var a := i * TAU / 6.0 + 0.5
				_blob(Vector3(sin(a) * 100.0, -4.0, cos(a) * 100.0), Vector3(rng.randf_range(40, 70), rng.randf_range(14, 26), rng.randf_range(30, 50)), mat(Color(0.2, 0.5, 0.28), 1.0))


var _spin_z: Array = []


## What stands inside the duel's picture on each field out in the world (0.99.0): the pieces of
## the place that are close enough to the cards to be seen while playing. (What is painted on
## the ground itself is the place's art: tools/dev/bake_places.py.)
func _wild_place(kind: String) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 31
	var lite := Device.mobile() or Settings.device_lite()
	match kind:
		"campus":
			# benches facing the field, a low hedge behind each flower bed
			prop("bench", Vector3(-7.9, 0, -2.3), PI / 2, 1.9)
			prop("bench", Vector3(7.9, 0, 2.3), -PI / 2, 1.9)
			var hedge := mat(Color(0.16, 0.36, 0.14), 0.95)
			for sx: float in [-1.0, 1.0]:
				for sz: float in [-1.0, 1.0]:
					box(Vector3(0.3, 0.34, 3.8), Vector3(sx * 7.28, 0.17, sz * 2.68), hedge, false)
		"meadow":
			# toadstools where nobody treads, stones standing out of the brook
			var cap := mat(Color(0.82, 0.14, 0.1), 0.6)
			var stem := mat(Color(0.94, 0.9, 0.8), 0.8)
			for c in [Vector3(5.1, 0, 2.4), Vector3(-5.1, 0, -2.4), Vector3(6.9, 0, -3.4)]:
				for q in 3:
					var at: Vector3 = c + Vector3(cos(q * 2.3) * 0.2, 0, sin(q * 2.3) * 0.2)
					var h := 0.16 + q * 0.06
					cyl(0.035, 0.045, h, at + Vector3(0, h / 2.0, 0), stem, null, 7)
					_blob(at + Vector3(0, h, 0), Vector3(0.24 + q * 0.04, 0.12, 0.24 + q * 0.04), cap)
			var wet := mat(Color(0.4, 0.42, 0.42), 0.5)
			for z: float in [-3.6, -2.2, 1.6, 3.1]:
				_blob(Vector3(-7.05 + 0.32 * sin(z * 0.9) + 0.12 * sin(z * 2.3 + 1.0) + 0.08, 0.02, z), Vector3(0.3, 0.14, 0.24), wet)
		"volcano":
			# columns of basalt standing in clusters along both sides
			var basalt := mat(Color(0.1, 0.09, 0.1), 0.75)
			for c in [Vector3(-6.75, 0, -0.9), Vector3(6.8, 0, 1.0), Vector3(-6.6, 0, 1.5), Vector3(6.65, 0, -1.6), Vector3(-5.1, 0, -2.4), Vector3(5.1, 0, 2.4)]:
				for q in 7:
					var a := q * TAU / 6.0
					var off := Vector3.ZERO if q == 6 else Vector3(cos(a), 0, sin(a)) * 0.3
					var h := rng.randf_range(0.12, 0.75) * (0.6 if absf(c.x) < 6.0 else 1.0)
					cyl(0.17, 0.17, h, (c as Vector3) + off + Vector3(0, h / 2.0, 0), basalt, null, 6)
			if not lite:
				var em := CPUParticles3D.new()
				em.amount = 26
				em.lifetime = 3.6
				em.position = Vector3(0, 0.1, 0)
				em.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
				em.emission_box_extents = Vector3(7.0, 0.05, 0.3)
				em.direction = Vector3(0.1, 1, 0)
				em.spread = 20.0
				em.gravity = Vector3(0, 0.15, 0)
				em.initial_velocity_min = 0.25
				em.initial_velocity_max = 0.7
				em.scale_amount_min = 0.5
				em.scale_amount_max = 1.2
				var fade := Gradient.new()
				fade.set_color(0, Color(1.0, 0.75, 0.3, 0.0))
				fade.add_point(0.15, Color(1.0, 0.6, 0.15, 1.0))
				fade.set_color(fade.get_point_count() - 1, Color(1.0, 0.25, 0.05, 0.0))
				em.color_ramp = fade
				var qm := QuadMesh.new()
				qm.size = Vector2(0.06, 0.06)
				var sm := StandardMaterial3D.new()
				sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
				sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
				sm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
				sm.vertex_color_use_as_albedo = true
				sm.albedo_texture = _soft_dot()
				sm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
				sm.billboard_keep_scale = true
				qm.material = sm
				em.mesh = qm
				em.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				add_child(em)
		"peak":
			# a line of climbers' flags down the left, a cairn, two small firs heavy with snow
			var pole := mat(Color(0.3, 0.24, 0.2), 0.8)
			var fa := Vector3(-7.25, 0, -4.3)
			var fb := Vector3(-6.75, 0, 4.1)
			cyl(0.035, 0.045, 2.3, fa + Vector3(0, 1.15, 0), pole, null, 6)
			cyl(0.035, 0.045, 2.0, fb + Vector3(0, 1.0, 0), pole, null, 6)
			_bunting(fa + Vector3(0, 2.3, 0), fb + Vector3(0, 2.0, 0), [Color("2f6fe0"), Color("f4f4f0"), Color("d9342b"), Color("2f9a4a"), Color("f2c230")], 18)
			var stone := surf("rock", Color(0.5, 0.52, 0.56))
			for q in 5:
				_blob(Vector3(5.1 + sin(q * 1.9) * 0.04, 0.07 + q * 0.12, 2.42 + cos(q * 2.3) * 0.04), Vector3(0.44 - q * 0.07, 0.15, 0.4 - q * 0.06), stone)
			var fir := mat(Color(0.1, 0.26, 0.18), 0.9)
			var snow := mat(Color(0.95, 0.97, 1.0), 0.8)
			for c in [Vector3(7.35, 0, -2.5), Vector3(7.55, 0, 2.0), Vector3(7.0, 0, -4.4)]:
				for q in 3:
					_cone((c as Vector3) + Vector3(0, 0.25 + q * 0.42, 0), 0.62 - q * 0.16, 0.7, fir, 8)
					_cone((c as Vector3) + Vector3(0, 0.56 + q * 0.42, 0), 0.4 - q * 0.11, 0.36, snow, 8)
			if not lite:
				var fall := CPUParticles3D.new()
				fall.amount = 60
				fall.lifetime = 6.0
				fall.position = Vector3(0, 5.0, 0)
				fall.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
				fall.emission_box_extents = Vector3(9.0, 0.2, 6.0)
				fall.direction = Vector3(0.3, -1, 0.1)
				fall.spread = 12.0
				fall.gravity = Vector3.ZERO
				fall.initial_velocity_min = 0.6
				fall.initial_velocity_max = 1.0
				var qs := QuadMesh.new()
				qs.size = Vector2(0.05, 0.05)
				var ss := StandardMaterial3D.new()
				ss.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
				ss.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
				ss.albedo_color = Color(1, 1, 1, 0.8)
				ss.albedo_texture = _soft_dot()
				ss.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
				ss.billboard_keep_scale = true
				qs.material = ss
				fall.mesh = qs
				fall.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				add_child(fall)
		"ruins":
			# what is left of the colonnade down both sides: stumps, one fallen; jars by the water
			var sandst := surf("rock", Color(0.74, 0.62, 0.44))
			var k := 0
			for sx: float in [-1.0, 1.0]:
				for z: float in [-3.4, -1.15, 1.15, 3.4]:
					var at := Vector3(sx * 7.6, 0, z)
					box(Vector3(0.8, 0.14, 0.8), at + Vector3(0, 0.07, 0), sandst, false)
					var h := [1.7, 0.5, 1.1, 0.3, 0.8, 2.0, 0.4, 1.3][k % 8] as float
					cyl(0.27, 0.3, h, at + Vector3(0, 0.14 + h / 2.0, 0), sandst, null, 12)
					if h > 1.5:
						box(Vector3(0.74, 0.16, 0.74), at + Vector3(0, 0.22 + h, 0), sandst, false)
					k += 1
			var down := cyl(0.27, 0.29, 1.6, Vector3(-8.3, 0.28, 0.2), sandst, null, 12)
			down.rotation = Vector3(PI / 2.0, 0.3, 0)
			var clay := mat(Color(0.62, 0.34, 0.2), 0.8)
			for c in [Vector3(7.45, 0, 0.0), Vector3(7.8, 0, 0.45), Vector3(-7.4, 0, -2.3)]:
				_blob((c as Vector3) + Vector3(0, 0.2, 0), Vector3(0.4, 0.42, 0.4), clay)
				cyl(0.1, 0.07, 0.14, (c as Vector3) + Vector3(0, 0.44, 0), clay, null, 10)
		"tide":
			# coral standing out of the water along both sides, fish going round under it
			var cols := [Color(0.95, 0.42, 0.5), Color(1.0, 0.6, 0.28), Color(0.66, 0.42, 0.88), Color(0.98, 0.8, 0.5)]
			var n := 0
			for c in [Vector3(-6.9, 0, -2.6), Vector3(6.85, 0, -3.0), Vector3(-6.8, 0, 2.9), Vector3(7.0, 0, 1.6), Vector3(-7.4, 0, 0.6), Vector3(7.5, 0, -0.8)]:
				var cm := mat(cols[n % cols.size()], 0.7)
				for q in 6:
					var a := q * 1.1 + n
					var twig := _cone((c as Vector3) + Vector3(cos(a) * 0.16, 0, sin(a) * 0.16), 0.07, 0.3 + (q % 3) * 0.14, cm, 6, 0.045)
					twig.rotation = Vector3(cos(a) * 0.4, 0, -sin(a) * 0.4)
				_blob((c as Vector3) + Vector3(0.3, 0.05, 0.2), Vector3(0.36, 0.2, 0.3), mat(cols[(n + 2) % cols.size()], 0.8))
				n += 1
			if not lite:
				var fishes := [[Vector3(-3.3, 0.02, -3.45), 0.5, 0.55, Color(0.95, 0.5, 0.12)], [Vector3(3.6, 0.02, 3.5), 0.6, -0.45, Color(0.15, 0.3, 0.5)],
					[Vector3(6.6, 0.02, 0.2), 0.45, 0.7, Color(0.95, 0.5, 0.12)], [Vector3(-6.5, 0.02, -0.4), 0.5, -0.6, Color(0.9, 0.85, 0.3)], [Vector3(0.0, 0.02, -3.6), 0.4, 0.5, Color(0.15, 0.3, 0.5)]]
				for f in fishes:
					var pivot := Node3D.new()
					pivot.position = f[0]
					pivot.set_meta("spin", float(f[2]))
					add_child(pivot)
					_spin.append(pivot)
					for q in 2:
						var body := MeshInstance3D.new()
						var sm2 := SphereMesh.new()
						sm2.radius = 0.5
						sm2.height = 1.0
						sm2.radial_segments = 8
						sm2.rings = 4
						body.mesh = sm2
						body.material_override = mat(f[3], 0.4)
						body.scale = Vector3(0.09, 0.03, 0.26)
						body.position = Vector3(float(f[1]) * (1.0 if q == 0 else -0.8), 0, 0.15 * q)
						body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
						pivot.add_child(body)
						var tail := MeshInstance3D.new()
						var pr := PrismMesh.new()
						pr.size = Vector3(0.12, 0.1, 0.02)
						tail.mesh = pr
						tail.material_override = body.material_override
						tail.rotation = Vector3(PI / 2.0, 0, 0)
						tail.position = body.position + Vector3(0, 0, signf(float(f[2])) * signf(body.position.x) * -0.17)
						tail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
						pivot.add_child(tail)


## In the Shadow Realm: candles burning at the points of the circle, chains running off the
## corners of the field into the dark.
func _shadow_place() -> void:
	var wax := mat(Color(0.82, 0.78, 0.7), 0.6)
	var k := 0
	for c in [Vector3(-6.7, 0, -1.3), Vector3(6.7, 0, -1.3), Vector3(-6.7, 0, 1.3), Vector3(6.7, 0, 1.3), Vector3(-5.1, 0, -2.4), Vector3(5.1, 0, 2.4), Vector3(-5.1, 0, 1.7), Vector3(5.1, 0, -1.7)]:
		var h := 0.2 + (k % 3) * 0.08
		cyl(0.05, 0.06, h, c + Vector3(0, h / 2.0, 0), wax, null, 8)
		cyl(0.0, 0.035, 0.12, c + Vector3(0, h + 0.07, 0), glow_mat(Color(0.8, 0.5, 1.0), 4.0), null, 6)
		if k < 4:
			var l := OmniLight3D.new()
			l.light_color = Color(0.7, 0.4, 1.0)
			l.light_energy = 1.4
			l.omni_range = 3.2
			l.position = c + Vector3(0, h + 0.4, 0)
			add_child(l)
		k += 1
	var iron := mat(Color(0.2, 0.18, 0.24), 0.45, 0.8)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			for q in 9:
				var link := MeshInstance3D.new()
				var tm := TorusMesh.new()
				tm.inner_radius = 0.07
				tm.outer_radius = 0.12
				tm.rings = 10
				tm.ring_segments = 6
				link.mesh = tm
				link.material_override = iron
				link.position = Vector3(sx * (5.95 + q * 0.2), 0.12 - q * 0.05, sz * (3.75 + q * 0.16))
				link.rotation = Vector3(PI / 2.0 if q % 2 == 0 else 0.0, atan2(sx, sz) + PI / 2.0, 0)
				add_child(link)


func _void() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	var rock := mat(Color(0.18, 0.2, 0.26), 0.9)
	var top := mat(Color(0.12, 0.3, 0.32), 0.8)
	for i in 18:
		var a := rng.randf() * TAU
		var d := rng.randf_range(16.0, 45.0)
		var s := rng.randf_range(1.5, 5.0)
		var y := rng.randf_range(-8.0, 10.0)
		var island := Node3D.new()
		island.position = Vector3(sin(a) * d, y, cos(a) * d)
		add_child(island)
		cyl(s, s * 0.2, s * 1.8, Vector3(0, -s * 0.9, 0), rock, island, 7)
		cyl(s * 1.02, s, 0.25, Vector3(0, 0.05, 0), top, island, 7)
		_bob.append([island, y, rng.randf_range(0.2, 0.5)])
	for i in 3:
		var ring := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = 22.0 + i * 6.0
		tm.outer_radius = 22.3 + i * 6.0
		tm.rings = 128
		ring.mesh = tm
		ring.material_override = glow_mat(theme["accent"] if i != 1 else theme["accent2"], 2.0)
		ring.rotation = Vector3(0.3 * (i - 1), 0, 0.2 * i)
		ring.set_meta("spin", 0.05 * (i + 1))
		add_child(ring)
		_spin.append(ring)
