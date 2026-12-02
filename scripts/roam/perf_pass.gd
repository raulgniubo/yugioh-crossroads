class_name PerfPass
extends RefCounted
## One pass over a finished world that makes it cheaper to draw without changing how it looks
## up close: small things are not drawn from far away, tiny things cast no shadow, lamps stop
## lighting (and stop casting shadows) at a distance, and people far down the street are skipped.
## Every draw call saved here is saved again in each shadow pass.

static var _level := 2


static func apply(root: Node, breath := Callable()) -> Dictionary:
	# "Ground detail" decides how much is traded away. Full (Ultra): small things are only left
	# out from so far away that they are less than a pixel or two. More (High): a little sooner.
	# Some and Off: speed first. On the Max preset nothing is ever left out.
	_level = clampi(int(Settings.gfx.get("detail", 2)), 0, 3)
	var k: float = [0.75, 0.9, 1.7, 3.0][_level]
	var stats := {"small": 0, "noshadow": 0, "lights": 0, "people": 0}
	# (Before anything is joined or shared: the pieces are still themselves here.)
	# (`breath`: the caller's "let the loading card draw a frame", between the big steps)
	var lt := Time.get_ticks_msec()
	var laps := "--build-laps" in OS.get_cmdline_user_args()
	stats["unfight"] = settle(root)
	if laps:
		print("BUILDLAP   perf settle (unfight) %6d ms" % (Time.get_ticks_msec() - lt))
		lt = Time.get_ticks_msec()
	if breath.is_valid():
		await breath.call()
	stats["merged"] = merge_static(root)
	if laps:
		print("BUILDLAP   perf merge_static   %6d ms" % (Time.get_ticks_msec() - lt))
		lt = Time.get_ticks_msec()
	if breath.is_valid():
		await breath.call()
	_one_mat.clear()
	if not ("--no-share" in OS.get_cmdline_user_args()):      # dev: to measure what sharing saves
		stats.merge(await share(root, breath))
	if laps:
		print("BUILDLAP   perf share          %6d ms" % (Time.get_ticks_msec() - lt))
		lt = Time.get_ticks_msec()
	if breath.is_valid():
		await breath.call()
	_walk(root, stats, k, false)
	if laps:
		print("BUILDLAP   perf walk           %6d ms" % (Time.get_ticks_msec() - lt))
		lt = Time.get_ticks_msec()
	if breath.is_valid():
		await breath.call()
	if not ("--no-weld" in OS.get_cmdline_user_args()):      # dev: to measure what welding saves
		stats.merge(await weld(root, breath))
	if laps:
		print("BUILDLAP   perf weld           %6d ms" % (Time.get_ticks_msec() - lt))
	return stats


## No flicker. Two surfaces lying in the same plane, one over the other, cannot both win: the
## graphics card picks one per pixel and the pick changes as the camera moves, which is the
## shimmer on a sign set flush into a wall or a mark painted level with the ground. Here every
## such pair among the built pieces is found (boxes and flat panels that stand upright, at any
## turn), and the smaller piece is brought a few millimetres in front: a box grows on that one
## side (its other sides stay where they are), a flat panel moves out. Bigger overlaps get a
## bigger step, because far away a few millimetres are not enough for the card to tell apart.
## Returns how many faces were fixed.
static func unfight(root: Node, report := false, dry := false) -> int:
	var frames := {}       # turn key -> {"f": Basis, "faces": [6 lists of [coord, lo_a, hi_a, lo_b, hi_b, node, volume, flat]]}
	for n in root.find_children("*", "MeshInstance3D", true, false):
		Router.pulse()      # (keeps the loading card moving)
		var mi := n as MeshInstance3D
		if mi.mesh == null or mi.is_queued_for_deletion() or not mi.is_visible_in_tree() or mi.get_script() != null or mi.has_meta("keep") or _moves(mi, root):
			continue
		var flat_n := Vector3.ZERO      # which way a flat panel faces (its own axes)
		if mi.mesh is PlaneMesh:
			flat_n = [Vector3.RIGHT, Vector3.UP, Vector3.BACK][(mi.mesh as PlaneMesh).orientation]
		elif mi.mesh is QuadMesh:
			flat_n = [Vector3.RIGHT, Vector3.UP, Vector3.BACK][(mi.mesh as QuadMesh).orientation]
		elif not (mi.mesh is BoxMesh or mi.mesh is CylinderMesh or mi.has_meta("boxy")):
			continue
		var round_one := mi.mesh is CylinderMesh       # (a lid, a disc, a plinth: only its top can lie level with something)
		var gt := mi.global_transform
		# Upright: one of its axes points straight up or down, the other two lie level.
		var up_n := 0
		var level_col := Vector3.ZERO
		var okay := true
		for k in 3:
			var col: Vector3 = gt.basis[k]
			var len := col.length()
			if len < 0.00001:
				okay = false
			elif absf(col.y) > len * 0.99999:
				up_n += 1
			elif absf(col.y) < len * 0.002:
				level_col = col
			else:
				okay = false
		if not okay or up_n != 1:
			continue
		if round_one and absf(gt.basis.y.y) < gt.basis.y.length() * 0.99999:
			continue
		var turn := fposmod(atan2(level_col.z, level_col.x), PI * 0.5)
		var tkey := int(round(rad_to_deg(turn) * 100.0)) % 9000
		if round_one:
			turn = 0.0
			tkey = 0
		if not frames.has(tkey):
			frames[tkey] = {"f": Basis.IDENTITY if tkey == 0 else Basis(Vector3.UP, -turn), "faces": [[], [], [], [], [], []]}
		var fr: Dictionary = frames[tkey]
		var f: Basis = fr["f"]
		var bb: AABB = Transform3D(f.inverse(), Vector3.ZERO) * gt * mi.get_aabb()
		var lo := bb.position
		var hi := bb.end
		var vol := maxf(bb.size.x, 0.001) * maxf(bb.size.y, 0.001) * maxf(bb.size.z, 0.001)
		var facing := Vector3.ZERO
		if flat_n != Vector3.ZERO:
			facing = (f.inverse() * (gt.basis * flat_n)).normalized()
		for ax in 3:
			var a := (ax + 1) % 3
			var b := (ax + 2) % 3
			if hi[a] - lo[a] < 0.02 or hi[b] - lo[b] < 0.02:
				continue
			if flat_n != Vector3.ZERO:
				# A panel has one face: the side it looks out of.
				if absf(facing[ax]) > 0.9:
					fr["faces"][ax * 2 + (1 if facing[ax] > 0.0 else 0)].append([hi[ax] if facing[ax] > 0.0 else lo[ax], lo[a], hi[a], lo[b], hi[b], mi, vol, true])
				continue
			if round_one and ax != 1:
				continue
			if ax != 1:      # (the underside of a box is not something anyone sees)
				fr["faces"][ax * 2].append([lo[ax], lo[a], hi[a], lo[b], hi[b], mi, vol, false])
			fr["faces"][ax * 2 + 1].append([hi[ax], lo[a], hi[a], lo[b], hi[b], mi, vol, false])
	var done := {}
	var count := 0
	for tkey in frames:
		var f2: Basis = frames[tkey]["f"]
		for fi in 6:
			var list: Array = frames[tkey]["faces"][fi]
			list.sort_custom(func(x, y): return x[0] < y[0])
			var ax2 := fi / 2
			var sgn := 1.0 if fi % 2 == 1 else -1.0
			var out_dir := Vector3.ZERO
			out_dir[ax2] = sgn
			var out_w := (f2 * out_dir).normalized()
			for i in list.size():
				Router.pulse()
				var f1: Array = list[i]
				var j := i + 1
				while j < list.size() and list[j][0] - f1[0] < 0.0035:
					var fb: Array = list[j]
					j += 1
					if f1[5] == fb[5]:
						continue
					var ov_a := minf(f1[2], fb[2]) - maxf(f1[1], fb[1])
					var ov_b := minf(f1[4], fb[4]) - maxf(f1[3], fb[3])
					if ov_a < 0.03 or ov_b < 0.03 or ov_a * ov_b < 0.004:
						continue
					if _same_look(f1[5], fb[5]):
						continue
					# The panel goes in front of the box; of two alike, the smaller one does.
					var first_small: bool = f1[6] <= fb[6]
					if f1[7] != fb[7]:
						first_small = f1[7]
					var sm: Array = f1 if first_small else fb
					var bg: Array = fb if first_small else f1
					var small: MeshInstance3D = sm[5]
					var key := "%d/%d/%d" % [small.get_instance_id(), tkey, fi]
					if done.has(key):
						continue
					done[key] = true
					var want := clampf(sqrt(ov_a * ov_b) * 0.004, 0.005, 0.02)
					var step: float = want - (sm[0] - bg[0]) * sgn
					if step <= 0.0:
						continue
					var gt2 := small.global_transform
					if dry:
						pass
					elif sm[7] or small.get_child_count() > 0:
						gt2.origin += out_w * step
					else:
						var best := 0
						for k in 3:
							if absf(gt2.basis[k].normalized().dot(out_w)) > absf(gt2.basis[best].normalized().dot(out_w)):
								best = k
						var size_now := maxf(absf(sm[0] - _other_side(small, f2, ax2, sm[0])), 0.001)
						gt2.basis[best] = gt2.basis[best] * ((size_now + step) / size_now)
						gt2.origin += out_w * step * 0.5
					if not dry:
						small.global_transform = gt2
					count += 1
					if report:
						var big: MeshInstance3D = bg[5]
						print("UNFIGHT ", small.get_path(), " ", (small.global_transform * small.get_aabb()).size.snapped(Vector3.ONE * 0.01), " @", small.global_position.snapped(Vector3.ONE * 0.001), " turn ", tkey, " axis ", ax2, " side ", fi % 2, " at ", snappedf(f1[0], 0.0001), "/", snappedf(fb[0], 0.0001), " ov ", snappedf(ov_a * ov_b, 0.01), " WITH ", big.get_path(), " ", (big.global_transform * big.get_aabb()).size.snapped(Vector3.ONE * 0.01), " @", big.global_position.snapped(Vector3.ONE * 0.001))
	return count


## The same, until nothing is left to fix. (A piece brought in front of one neighbour can land
## level with another, so a few rounds settle it.)
static func settle(root: Node) -> int:
	var fought := 0
	if "--no-unfight" in OS.get_cmdline_user_args():      # dev: to see what it was like before
		return 0
	for round_i in 8:
		var got := unfight(root, "--unfight-list" in OS.get_cmdline_user_args())
		fought += got
		if got == 0:
			break
	return fought


## Is this piece, or anything it hangs from, marked as something that moves?
static func _moves(n: Node, root: Node) -> bool:
	while n != null and n != root:
		if n.has_meta("moves"):
			return true
		n = n.get_parent()
	return false


## Where the opposite side of a box is, along one axis of the frame it stands in.
static func _other_side(mi: MeshInstance3D, f: Basis, ax: int, this_side: float) -> float:
	var bb: AABB = Transform3D(f.inverse(), Vector3.ZERO) * mi.global_transform * mi.get_aabb()
	return bb.position[ax] if absf(bb.end[ax] - this_side) < absf(bb.position[ax] - this_side) else bb.end[ax]


static func _same_look(a: MeshInstance3D, b: MeshInstance3D) -> bool:
	var ma: Material = a.get_active_material(0)
	var mb: Material = b.get_active_material(0)
	if ma == mb:
		return true
	if ma is StandardMaterial3D and mb is StandardMaterial3D:
		var sa := ma as StandardMaterial3D
		var sb := mb as StandardMaterial3D
		return sa.albedo_color.is_equal_approx(sb.albedo_color) and sa.emission_enabled == sb.emission_enabled and (not sa.emission_enabled or sa.emission.is_equal_approx(sb.emission)) and sa.albedo_texture == sb.albedo_texture and sa.transparency == sb.transparency
	return false


## One box, many places. A city built from code is thousands of boxes, poles and balls, and
## each one was made as its own mesh with its own material, so the renderer had to treat every
## piece as a separate thing. Here every plain box becomes the SAME box (sized by its node
## instead), and so on for poles, balls and flat panels, and materials that are identical in
## every value become one material. Pieces that share a mesh and a material are drawn together
## in one call (and all of them together in each shadow pass). Nothing looks different.
static var _shared := {}       # key -> Mesh
static var _one_mat := {}      # material key -> Material
static var _key_memo := {}     # instance id -> its key, for one pass


static func share(root: Node, breath := Callable()) -> Dictionary:
	var out := {"shared": 0, "one_mat": 0}
	_key_memo.clear()
	var count := 0
	for n in root.find_children("*", "MeshInstance3D", true, false):
		# (thousands of pieces: the loading card gets its frames in between)
		count += 1
		if breath.is_valid() and count % 40 == 0:
			await breath.call()
		if not is_instance_valid(n) or (n as Node).is_queued_for_deletion():
			continue
		var mi := n as MeshInstance3D
		if mi.mesh == null or mi.get_script() != null or mi.has_meta("keep"):
			continue
		if not (mi.mesh is PrimitiveMesh) or mi.mesh.resource_path != "":
			_one_material(mi, out)
			continue
		var pm := mi.mesh as PrimitiveMesh
		var mat: Material = mi.material_override
		if mat == null:
			mat = mi.get_surface_override_material(0)
		if mat == null:
			mat = pm.material
		var see_through := mat is ShaderMaterial or (mat is BaseMaterial3D and ((mat as BaseMaterial3D).transparency != BaseMaterial3D.TRANSPARENCY_DISABLED or (mat as BaseMaterial3D).shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED))
		var local := mat is BaseMaterial3D and (mat as BaseMaterial3D).uv1_triplanar and not (mat as BaseMaterial3D).uv1_world_triplanar
		var key := ""
		var grow := Vector3.ONE
		if pm.flip_faces or pm.custom_aabb != AABB() or pm.add_uv2 or see_through or local:
			pass            # markers, glass, beams: these may be sized by code later, so they keep their own size
		elif pm is BoxMesh and (pm as BoxMesh).subdivide_width == 0 and (pm as BoxMesh).subdivide_height == 0 and (pm as BoxMesh).subdivide_depth == 0:
			key = "box"
			grow = (pm as BoxMesh).size
		elif pm is CylinderMesh:
			var c := pm as CylinderMesh
			if c.bottom_radius > 0.0005 and c.height > 0.0005:
				var taper := snappedf(c.top_radius / c.bottom_radius, 0.01)
				key = "cyl/%d/%d/%s/%s/%.2f" % [c.radial_segments, c.rings, str(c.cap_top), str(c.cap_bottom), taper]
				grow = Vector3(c.bottom_radius * 2.0, c.height, c.bottom_radius * 2.0)
		elif pm is SphereMesh and not (pm as SphereMesh).is_hemisphere:
			var sp := pm as SphereMesh
			key = "ball/%d/%d" % [sp.radial_segments, sp.rings]
			grow = Vector3(sp.radius * 2.0, sp.height, sp.radius * 2.0)
		elif pm is QuadMesh and (pm as QuadMesh).orientation == PlaneMesh.FACE_Z and (pm as QuadMesh).center_offset == Vector3.ZERO and (pm as QuadMesh).subdivide_width == 0 and (pm as QuadMesh).subdivide_depth == 0:
			key = "quad"
			grow = Vector3((pm as QuadMesh).size.x, (pm as QuadMesh).size.y, 1.0)
		elif pm is PlaneMesh and not (pm is QuadMesh) and (pm as PlaneMesh).orientation == PlaneMesh.FACE_Y and (pm as PlaneMesh).center_offset == Vector3.ZERO and (pm as PlaneMesh).subdivide_width == 0 and (pm as PlaneMesh).subdivide_depth == 0:
			key = "plane"
			grow = Vector3((pm as PlaneMesh).size.x, 1.0, (pm as PlaneMesh).size.y)
		if key != "" and (grow.x < 0.0005 or grow.y < 0.0005 or grow.z < 0.0005):
			key = ""
		if key == "":
			# Any other shape: the same shape with the same numbers is still shared, as it is.
			var pid := -pm.get_instance_id()
			key = _key_memo.get(pid, "")
			if key == "":
				key = _prim_key(pm)
				_key_memo[pid] = key
			grow = Vector3.ONE
		if not _shared.has(key):
			_shared[key] = _unit_mesh(pm, grow)
		if mat != null and mi.material_override == null:
			mi.material_override = mat
		mi.mesh = _shared[key]
		if grow != Vector3.ONE:
			mi.transform = mi.transform * Transform3D(Basis.from_scale(grow), Vector3.ZERO)
		out["shared"] += 1
		_one_material(mi, out)
	return out


## The shared version of a shape: the same shape at size one (or itself, when it is not sized).
static func _unit_mesh(pm: PrimitiveMesh, grow: Vector3) -> Mesh:
	if grow == Vector3.ONE:
		var same := pm.duplicate() as PrimitiveMesh
		same.material = null
		return same
	if pm is BoxMesh:
		return BoxMesh.new()
	if pm is CylinderMesh:
		var c := pm as CylinderMesh
		var u := CylinderMesh.new()
		u.bottom_radius = 0.5
		u.top_radius = 0.5 * snappedf(c.top_radius / c.bottom_radius, 0.01)
		u.height = 1.0
		u.radial_segments = c.radial_segments
		u.rings = c.rings
		u.cap_top = c.cap_top
		u.cap_bottom = c.cap_bottom
		return u
	if pm is SphereMesh:
		var b := SphereMesh.new()
		b.radius = 0.5
		b.height = 1.0
		b.radial_segments = (pm as SphereMesh).radial_segments
		b.rings = (pm as SphereMesh).rings
		return b
	if pm is QuadMesh:
		return QuadMesh.new()
	var pl := PlaneMesh.new()
	pl.size = Vector2.ONE
	return pl


static func _prim_key(pm: PrimitiveMesh) -> String:
	var parts: PackedStringArray = [pm.get_class()]
	for p in pm.get_property_list():
		if int(p["usage"]) & PROPERTY_USAGE_STORAGE == 0:
			continue
		var name := str(p["name"])
		if name in ["resource_name", "resource_path", "resource_local_to_scene", "script", "material"]:
			continue
		parts.append(str(pm.get(name)))
	return "/".join(parts)


## Plain solid materials with the same values everywhere become one. Anything that glows, is
## see-through or runs its own shader is left alone: those are the ones code changes later
## (lamps at night, traffic lights, screens).
static func _one_material(mi: MeshInstance3D, out: Dictionary) -> void:
	var m: Material = mi.material_override
	if m is ShaderMaterial and (Device.mobile() or Settings.device_lite()) and (m as ShaderMaterial).shader == CityBuilder._surf_shader and CityBuilder._surf_shader != null:
		# (0.97.0, devices) The world's surface shader: one material per look (color, kind, tile), so
		# that what shares it can be welded into one piece. Every surf() call made its own.
		var sm := m as ShaderMaterial
		var sk := "surf|%s|%d|%.3f" % [str(sm.get_shader_parameter("base")), int(sm.get_shader_parameter("kind")), float(sm.get_shader_parameter("tile"))]
		if not _one_mat.has(sk) or not is_instance_valid(_one_mat[sk]):
			_one_mat[sk] = sm
		elif _one_mat[sk] != sm:
			mi.material_override = _one_mat[sk]
			out["one_mat"] += 1
		return
	if not (m is StandardMaterial3D) or m.resource_path != "":
		return
	var b := m as StandardMaterial3D
	if b.emission_enabled or b.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED or b.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED or b.has_meta("keep"):
		return
	# (0.96.8) Worked out once per material, not once per piece: a material is shared by many
	# pieces, and its key reads every one of its ~150 values (3 s of a world's load, 12 s or more
	# on a phone).
	var iid := b.get_instance_id()
	var key: String = _key_memo.get(iid, "")
	if key == "":
		key = mat_key(b)
		_key_memo[iid] = key
	if not _one_mat.has(key) or not is_instance_valid(_one_mat[key]):
		_one_mat[key] = b
	elif _one_mat[key] != b:
		mi.material_override = _one_mat[key]
		out["one_mat"] += 1


## A house built board by board is thousands of little boxes, each one its own draw call.
## Inside a container marked "static_boxes" (nothing in it ever moves), every plain box that
## shares a material is welded into one mesh. It looks the same and draws in a handful of calls.
static func merge_static(root: Node) -> int:
	var total := 0
	for h in root.find_children("*", "Node3D", true, false):
		Router.pulse()
		if h.has_meta("static_boxes"):
			total += _merge_under(h as Node3D)
	return total


static func _merge_under(h: Node3D) -> int:
	var groups := {}
	for n in h.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if not (mi.mesh is BoxMesh) or mi.get_child_count() > 0 or mi.get_script() != null or not mi.is_visible_in_tree() or not mi.get_groups().is_empty() or mi.has_meta("keep"):
			continue
		var mat: Material = mi.material_override if mi.material_override != null else (mi.mesh as BoxMesh).material
		if mat == null or _glows(mi) or mi.transparency > 0.0:
			continue
		var key := "%d/%d" % [mat.get_instance_id(), mi.cast_shadow]
		if not groups.has(key):
			groups[key] = {"mat": mat, "shadow": mi.cast_shadow, "nodes": []}
		(groups[key]["nodes"] as Array).append(mi)
	var merged := 0
	var inv := h.global_transform.affine_inverse()
	for key in groups:
		var nodes: Array = groups[key]["nodes"]
		if nodes.size() < 6:
			continue
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for mi in nodes:
			st.append_from((mi as MeshInstance3D).mesh, 0, inv * (mi as MeshInstance3D).global_transform)
		var one := MeshInstance3D.new()
		one.mesh = st.commit()
		one.material_override = groups[key]["mat"]
		one.cast_shadow = groups[key]["shadow"]
		one.set_meta("far", true)   # a whole house: never culled by the small-things rule
		h.add_child(one)
		for mi in nodes:
			(mi as Node).queue_free()
		merged += nodes.size()
	return merged


## A bush the size of a football does not need four thousand triangles to look round.
## Balls, tubes and rings are built with as many sides as their size on screen can show.
static func _round_less(mesh: Mesh, big: float, stats: Dictionary) -> void:
	if mesh is SphereMesh:
		var sm := mesh as SphereMesh
		var seg := 10 if big < 1.2 else (16 if big < 4.0 else (24 if big < 12.0 else 40))
		if sm.radial_segments > seg:
			sm.radial_segments = seg
			sm.rings = maxi(4, seg / 2)
			stats["rounded"] = int(stats.get("rounded", 0)) + 1
	elif mesh is CylinderMesh:
		var cm := mesh as CylinderMesh
		var segc := 8 if big < 0.8 else (12 if big < 3.5 else 20)
		if cm.radial_segments > segc:
			cm.radial_segments = segc
			stats["rounded"] = int(stats.get("rounded", 0)) + 1
		if cm.rings > 1:
			cm.rings = 1
	elif mesh is TorusMesh:
		var tm := mesh as TorusMesh
		var rr := 24 if big < 3.0 else 40
		if tm.rings > rr:
			tm.rings = rr
		if tm.ring_segments > 8:
			tm.ring_segments = 8
			stats["rounded"] = int(stats.get("rounded", 0)) + 1
	elif mesh is CapsuleMesh:
		var cap := mesh as CapsuleMesh
		if cap.radial_segments > 12:
			cap.radial_segments = 12
			cap.rings = 4


static func _glows(g: GeometryInstance3D) -> bool:
	var m: Material = g.material_override
	if m == null and g is MeshInstance3D and (g as MeshInstance3D).mesh and (g as MeshInstance3D).mesh.get_surface_count() > 0:
		m = (g as MeshInstance3D).get_active_material(0)
	if m is BaseMaterial3D:
		return (m as BaseMaterial3D).emission_enabled or (m as BaseMaterial3D).shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED
	return m is ShaderMaterial


## (0.97.1) On a phone or a tablet on one of the light levels, how far small things are drawn
## (1 on Very Low, more on Low and Medium); 0 elsewhere (computers, High, Ultra: as before).
static func _phone_k() -> float:
	if not Settings.device_lite():
		return 0.0      # (0.97.9: a computer on Very Low or Low too)
	var lv := Settings.mobile_level if Device.mobile() else Settings.desk_level
	return [1.0, 1.25, 1.6][clampi(lv, 0, 2)]


static func _walk(n: Node, stats: Dictionary, k: float, in_person: bool) -> void:
	if n is CanvasItem or n is CanvasLayer or n is LumenSpirit:
		return
	Router.pulse()
	var person := in_person or n is RoamFigure
	if n is Light3D and not (n is DirectionalLight3D):
		var l := n as Light3D
		if not l.distance_fade_enabled:
			var reach := 12.0
			if l is OmniLight3D:
				reach = (l as OmniLight3D).omni_range
			elif l is SpotLight3D:
				reach = (l as SpotLight3D).spot_range
			l.distance_fade_enabled = true
			l.distance_fade_begin = maxf(42.0, reach * 3.5) * k
			l.distance_fade_length = 14.0
			l.distance_fade_shadow = 26.0 * k
			stats["lights"] += 1
	elif n is GeometryInstance3D and not (n is Label3D) and not (n is SpriteBase3D) and not n.has_meta("far"):
		var g := n as GeometryInstance3D
		if Settings.gfx_preset == Settings.GFX_PRESETS.size() - 1:
			pass                # Max: everything is drawn, however far or small
		elif person:
			# Somebody a block and a half away is a few pixels tall.
			if g.visibility_range_end == 0.0:
				g.visibility_range_end = 95.0 * k
				g.visibility_range_end_margin = 6.0
				stats["people"] += 1
		elif g.visibility_range_end == 0.0 and (g is MeshInstance3D):
			var size: Vector3 = g.get_aabb().size * g.global_transform.basis.get_scale().abs()
			var big := maxf(size.x, maxf(size.y, size.z))
			if _level <= 1:
				_round_less((g as MeshInstance3D).mesh, big, stats)
			var ph := _phone_k()
			if ph > 0.0 and big > 0.0 and big < 9.0:
				# (0.97.1) A phone on Very Low, Low or Medium. Measured on Domino (Very Low): 500
				# draws in view, 188 of them pieces under a meter, 196 of them past 45 m. On a 6 inch
				# screen a bench 25 m away is a few pixels: small things go much sooner, middling
				# ones (a stall, a car) a little sooner, and they simply stop being drawn (a fade
				# would draw them see-through first, which costs a phone more than drawing them).
				var pfar := clampf(big * 13.0, 12.0, 30.0) if big < 3.2 else clampf(big * 9.0, 32.0, 70.0)
				if _glows(g):
					pfar *= 1.6
				g.visibility_range_end = maxf(6.0, snappedf(pfar * ph, 6.0))      # (a few steps only, so pieces still weld together)
				g.visibility_range_end_margin = 2.0
				g.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
				stats["small"] += 1
			elif big > 0.0 and big < 3.2:
				# Things that glow are seen from further off (a lamp at night), so they stay longer.
				var far := clampf(big * 42.0, 40.0, 150.0) * k
				if _glows(g):
					far = maxf(far * 2.2, 120.0 * k)
				g.visibility_range_end = far
				g.visibility_range_end_margin = 6.0
				g.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
				stats["small"] += 1
			if big > 0.0 and big < (0.75 if _level <= 1 else 0.3) and g.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_ON:
				g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				stats["noshadow"] += 1
	for c in n.get_children():
		_walk(c, stats, k, person)


## Dev: where do the triangles live? Prints the heaviest kinds of thing in a world.
static func census(root: Node) -> void:
	var by := {}
	var cache := {}
	_count(root, by, cache, "")
	var keys: Array = by.keys()
	keys.sort_custom(func(a, b): return int(by[a][0]) > int(by[b][0]))
	var total := 0
	for k in keys:
		total += int(by[k][0])
	print("CENSUS total ", total / 1000, "k triangles in ", keys.size(), " kinds")
	for i in mini(14, keys.size()):
		print("CENSUS  %6dk  x%-5d %s" % [int(by[keys[i]][0]) / 1000, int(by[keys[i]][1]), str(keys[i])])


static func _tris(mesh: Mesh, cache: Dictionary) -> int:
	if cache.has(mesh):
		return cache[mesh]
	var n := 0
	if mesh is ArrayMesh:
		for i in mesh.get_surface_count():
			var il := (mesh as ArrayMesh).surface_get_array_index_len(i)
			n += (il if il > 0 else (mesh as ArrayMesh).surface_get_array_len(i)) / 3
	else:
		n = mesh.get_faces().size() / 3
	cache[mesh] = n
	return n


static func _count(n: Node, by: Dictionary, cache: Dictionary, group: String) -> void:
	if n is CanvasItem or n is CanvasLayer:
		return
	var g := group
	if n is RoamFigure:
		g = "people"
	if n is MeshInstance3D and (n as MeshInstance3D).mesh and (n as Node3D).is_visible_in_tree():
		var mesh := (n as MeshInstance3D).mesh
		var key := g
		if key == "":
			key = mesh.resource_path.get_file() if mesh.resource_path != "" else (mesh.get_class() + " " + str(n.get_parent().name).rstrip("0123456789@"))
		var e: Array = by.get(key, [0, 0])
		by[key] = [int(e[0]) + _tris(mesh, cache), int(e[1]) + 1]
	elif n is MultiMeshInstance3D and (n as MultiMeshInstance3D).multimesh and (n as MultiMeshInstance3D).multimesh.mesh:
		var mm := (n as MultiMeshInstance3D).multimesh
		var key2 := "multimesh " + str(n.name).rstrip("0123456789@")
		var e2: Array = by.get(key2, [0, 0])
		by[key2] = [int(e2[0]) + _tris(mm.mesh, cache) * mm.instance_count, int(e2[1]) + 1]
	for c in n.get_children():
		_count(c, by, cache, g)


## Dev: what are the pieces made of? Mesh kinds, how many could share a mesh or a material.
static func kinds(root: Node) -> void:
	var by_class := {}
	var mats := {}
	var mat_keys := {}
	var free_boxes := 0
	var with_kids := 0
	var scripted := 0
	var total := 0
	var mat_class := {}
	for n in root.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.mesh == null or not mi.is_visible_in_tree():
			continue
		var p := mi.get_parent()
		if p is Skeleton3D or (p and p.get_parent() is Skeleton3D):
			continue
		total += 1
		var c := mi.mesh.get_class()
		if mi.mesh is ArrayMesh:
			c += " (file)" if mi.mesh.resource_path != "" else " (built)"
		by_class[c] = int(by_class.get(c, 0)) + 1
		if mi.get_child_count() > 0:
			with_kids += 1
		if mi.get_script() != null:
			scripted += 1
		if mi.mesh is PrimitiveMesh and mi.get_child_count() == 0 and mi.get_script() == null:
			free_boxes += 1
		for s in mi.mesh.get_surface_count():
			var m: Material = mi.get_active_material(s)
			if m == null:
				continue
			if mats.has(m.get_instance_id()):
				continue
			mats[m.get_instance_id()] = true
			mat_class[m.get_class()] = int(mat_class.get(m.get_class(), 0)) + 1
			mat_keys[mat_key(m)] = int(mat_keys.get(mat_key(m), 0)) + 1
	print("KINDS pieces ", total, "  with children ", with_kids, "  scripted ", scripted, "  plain primitives ", free_boxes)
	print("KINDS meshes ", by_class)
	print("KINDS materials ", mats.size(), " objects, ", mat_keys.size(), " really different  ", mat_class)


## Two materials with the same key draw the same.
static func mat_key(m: Material) -> String:
	if not (m is BaseMaterial3D) or m.resource_path != "":
		return str(m.get_instance_id())
	var parts: PackedStringArray = []
	for p in m.get_property_list():
		if int(p["usage"]) & PROPERTY_USAGE_STORAGE == 0:
			continue
		var name := str(p["name"])
		if name in ["resource_name", "resource_path", "resource_local_to_scene", "script"]:
			continue
		var v = m.get(name)
		if v is Object:
			parts.append("%s=#%d" % [name, (v as Object).get_instance_id()])
		else:
			parts.append("%s=%s" % [name, str(v)])
	return m.get_class() + "|" + "|".join(parts)


## (0.96.0, dev) Where the draw calls come from: every drawn surface in the world sorted by why it
## is (or is not) a candidate for being welded to its neighbours. --perf-probe prints it.
static func drawcalls(root: Node) -> void:
	var why := {}
	var meshes := {}
	for n in root.find_children("*", "GeometryInstance3D", true, false):
		var g := n as GeometryInstance3D
		if not g.is_visible_in_tree() or g is Label3D or g is SpriteBase3D:
			continue
		var surf := 1
		var kind := g.get_class()
		if g is MeshInstance3D:
			var m := (g as MeshInstance3D).mesh
			if m == null:
				continue
			surf = m.get_surface_count()
			kind = m.get_class()
			meshes[m] = int(meshes.get(m, 0)) + 1
		var reason := "plain"
		var p: Node = g
		while p != null and p != root:
			if p is RoamFigure:
				reason = "person"
				break
			if p.get_script() != null and p != g:
				reason = "under script " + str(p.get_script().resource_path.get_file())
				break
			p = p.get_parent()
		if reason == "plain":
			if g.get_script() != null:
				reason = "own script"
			elif not g.get_groups().is_empty():
				reason = "in a group"
			elif _glows(g):
				reason = "glows/shader"
			elif g.transparency > 0.0:
				reason = "see-through"
		var key := "%s | %s" % [reason, kind]
		why[key] = int(why.get(key, 0)) + surf
	var keys: Array = why.keys()
	keys.sort_custom(func(a, b): return int(why[a]) > int(why[b]))
	var total := 0
	for k in keys:
		total += int(why[k])
	var shared := 0
	for m in meshes:
		if int(meshes[m]) > 1:
			shared += int(meshes[m])
	print("DRAWCALLS %d surfaces (%d meshes used more than once: %d instances)" % [total, meshes.size(), shared])
	for i in mini(25, keys.size()):
		print("DRAWCALLS  %5d  %s" % [int(why[keys[i]]), keys[i]])


# ------------------------------------------------------------------ welding a district (0.96.0)

## A district is thousands of separate pieces (Domino: about 3,600), and every one is a draw call,
## then again in every shadow pass. Windows cards shrug that off; Apple's chips and phones pay for
## each one. Here the pieces that never change are joined, per patch of ground (WELD_CELL metres),
## into one mesh per look: same material, same shadow, same "not drawn beyond" distance. The world
## looks the same; it is drawn in a few hundred calls.
##
## A piece is only joined when nothing can ever touch it again: it hangs from the district's own
## builder (CityBuilder) and nothing else with a script, it carries no marker (meta) other than the
## harmless ones, it is in no group, it is not see-through or drawn by a shader of its own, it has
## no skeleton or blend shapes, and its texture does not follow the piece (local triplanar).
## Repeated heavy models (a tree used forty times) become one MultiMesh instead, so their vertices
## are not copied forty times.
const WELD_CELL := 24.0
const WELD_SAFE_META := ["far", "size", "fy", "boxy", "polish", "map_fix", "static_boxes", "_edit_lock_", "_edit_group_"]
const WELD_HEAVY_TRIS := 1500

static func weld(root: Node, breath := Callable()) -> Dictionary:
	var out := {"welded": 0, "weld_meshes": 0, "instanced": 0, "multimeshes": 0}
	var t0 := Time.get_ticks_msec()
	var builders: Array = []
	for n in root.find_children("*", "Node3D", true, false):
		if n is CityBuilder:
			builders.append(n)
	for city in builders:
		var cands: Array = []
		var uses := {}
		var count := 0
		# Anything the builder keeps hold of (its lists of spinners, signals, screens...) or could
		# look up by a name of its own may be changed later: none of it, nor what hangs from it.
		var touched := {}
		for prop in (city as Object).get_property_list():
			if int(prop["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE:
				_refs((city as Object).get(prop["name"]), touched, 0)
		for n in (city as Node).find_children("*", "MeshInstance3D", true, false):
			count += 1
			if breath.is_valid() and count % 200 == 0:
				await breath.call()
			var mi := n as MeshInstance3D
			if _weldable(mi, city, touched):
				cands.append(mi)
				uses[mi.mesh] = int(uses.get(mi.mesh, 0)) + 1
		# Each piece: either a copy of a heavy model (instanced) or welded look by look.
		var heavy := {}            # key -> [pieces]
		var looks := {}            # key -> {pieces: {piece: true}}
		var piece_keys := {}       # piece -> [look keys]
		var tris := {}
		for mi in cands:
			var m: MeshInstance3D = mi
			var base := _weld_base(m)
			if int(uses[m.mesh]) >= 2 and _tris(m.mesh, tris) >= WELD_HEAVY_TRIS:
				var hk := "%s|%d|%d" % [base, m.mesh.get_instance_id(), m.material_override.get_instance_id() if m.material_override else 0]
				if not heavy.has(hk):
					heavy[hk] = []
				(heavy[hk] as Array).append(m)
				continue
			var ks: Array = []
			for si in m.mesh.get_surface_count():
				var lk := "%s|%d" % [base, m.get_active_material(si).get_instance_id()]
				if not looks.has(lk):
					looks[lk] = {}
				(looks[lk] as Dictionary)[m] = true
				ks.append(lk)
			piece_keys[m] = ks
		# A piece is welded only if every one of its looks has company in its patch; otherwise it
		# stays exactly as it was. (Dropping one can leave another look alone: so, until it settles.)
		var changed := true
		while changed:
			changed = false
			for m in piece_keys.keys():
				var alone := false
				for lk in piece_keys[m]:
					if (looks[lk] as Dictionary).size() < 2:
						alone = true
						break
				if alone:
					for lk in piece_keys[m]:
						(looks[lk] as Dictionary).erase(m)
					piece_keys.erase(m)
					changed = true
		var holder := Node3D.new()
		holder.name = "Welded"
		(city as Node).add_child(holder)
		holder.global_transform = Transform3D.IDENTITY
		count = 0
		for lk in looks:
			var pieces: Dictionary = looks[lk]
			if pieces.size() < 2:
				continue
			count += 1
			if breath.is_valid() and count % 25 == 0:
				await breath.call()
			var first: MeshInstance3D = pieces.keys()[0]
			var mat_id := int(str(lk).get_slice("|", 4))
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			var mat: Material = null
			for pc in pieces:
				var m: MeshInstance3D = pc
				for si in m.mesh.get_surface_count():
					if m.get_active_material(si).get_instance_id() == mat_id:
						st.append_from(m.mesh, si, m.global_transform)
						mat = m.get_active_material(si)
			var one := MeshInstance3D.new()
			one.mesh = st.commit()
			one.material_override = mat
			_weld_look(one, first)
			holder.add_child(one)
			out["weld_meshes"] += 1
		for m in piece_keys:
			_retire(m)
			out["welded"] += 1
		for hk in heavy:
			var pieces: Array = heavy[hk]
			if pieces.size() < 2:
				continue
			var first: MeshInstance3D = pieces[0]
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.mesh = first.mesh
			mm.instance_count = pieces.size()
			for k in pieces.size():
				mm.set_instance_transform(k, (pieces[k] as MeshInstance3D).global_transform)
			var mmi := MultiMeshInstance3D.new()
			mmi.multimesh = mm
			mmi.material_override = first.material_override
			_weld_look(mmi, first)
			holder.add_child(mmi)
			out["multimeshes"] += 1
			out["instanced"] += pieces.size()
			for pc in pieces:
				_retire(pc)
	out["weld_ms"] = Time.get_ticks_msec() - t0
	return out


## Same patch of ground, same shadow, same layers, same "not drawn beyond" distance.
static func _weld_base(m: MeshInstance3D) -> String:
	var o := m.global_transform.origin
	return "%d,%d|%d|%d|%s" % [floori(o.x / WELD_CELL), floori(o.z / WELD_CELL), m.cast_shadow, m.layers,
			"%d/%d/%d" % [int(round(m.visibility_range_end)), int(round(m.visibility_range_end_margin)), m.visibility_range_fade_mode]]


## The piece is not drawn any more, but stays where it is: its collision, its place in the tree
## and anything that asks where it is keep working.
static func _retire(m: MeshInstance3D) -> void:
	m.visible = false
	m.set_meta("welded", true)


static func _weld_look(g: GeometryInstance3D, like: MeshInstance3D) -> void:
	g.cast_shadow = like.cast_shadow
	g.layers = like.layers
	g.visibility_range_end = like.visibility_range_end
	g.visibility_range_end_margin = like.visibility_range_end_margin
	g.visibility_range_fade_mode = like.visibility_range_fade_mode
	g.set_meta("far", true)
	g.set_meta("welded_from", true)


static func _refs(v: Variant, into: Dictionary, depth: int) -> void:
	if depth > 4:
		return
	if v is Node:
		if is_instance_valid(v):
			into[v] = true
	elif v is Array:
		for x in v:
			_refs(x, into, depth + 1)
	elif v is Dictionary:
		for k in v:
			_refs(k, into, depth + 1)
			_refs(v[k], into, depth + 1)


static func _weldable(mi: MeshInstance3D, city: Node, touched := {}) -> bool:
	if touched.has(mi) or not str(mi.name).begins_with("@"):
		return false
	if mi.mesh == null or not mi.is_visible_in_tree() or mi.get_script() != null or not mi.get_groups().is_empty():
		return false
	if mi.skeleton != NodePath("") and mi.get_node_or_null(mi.skeleton) is Skeleton3D:
		return false
	if mi.skin != null or mi.transparency > 0.0 or mi.get_child_count() > 0:
		return false
	if mi.mesh is ArrayMesh and (mi.mesh as ArrayMesh).get_blend_shape_count() > 0:
		return false
	if mi.mesh is PrimitiveMesh:
		var pm := mi.mesh as PrimitiveMesh
		if pm.flip_faces or pm.custom_aabb != AABB():
			return false      # (markers and the like, sized by code later)
	for k in mi.get_meta_list():
		if not (str(k) in WELD_SAFE_META):
			return false
	for si in mi.mesh.get_surface_count():
		var mat: Material = mi.get_active_material(si)
		if mat is ShaderMaterial and (Device.mobile() or Settings.device_lite()) and (mat as ShaderMaterial).shader != null and (mat as ShaderMaterial).shader == CityBuilder._surf_shader:
			continue      # (0.97.0, devices: the world's surface shader works from where a point is in the world: welding changes nothing)
		if mat == null or not (mat is BaseMaterial3D):
			return false      # (shaders of their own: water, windows, grass; they may be told things per piece)
		var b := mat as BaseMaterial3D
		if b.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED or (b.uv1_triplanar and not b.uv1_world_triplanar) or (b.uv2_triplanar and not b.uv2_world_triplanar):
			return false
		if b.billboard_mode != BaseMaterial3D.BILLBOARD_DISABLED or b.has_meta("keep"):
			return false
	# Everything it hangs from, up to the district's builder: plain, unmarked, not a body that moves.
	var p := mi.get_parent()
	while p != null and p != city:
		if touched.has(p) or not str(p.name).begins_with("@") and p.name != "Welded":
			return false
		if p.get_script() != null or not p.get_groups().is_empty() or p is AnimationPlayer or p is CharacterBody3D or p is RigidBody3D or p is AnimatableBody3D or p is PathFollow3D or p is Skeleton3D or p is BoneAttachment3D:
			return false
		for k in p.get_meta_list():
			if not (str(k) in WELD_SAFE_META):
				return false
		for c in p.get_children():
			if c is AnimationPlayer:
				return false
		p = p.get_parent()
	return p == city


## (0.96.5, dev) The pictures the tree holds on the graphics chip: every texture of every material,
## control and off-screen picture under `root`, counted once. Biggest first, and by size.
static func pictures(root: Node) -> void:
	var seen := {}
	var rows: Array = []
	var views := 0
	var view_mb := 0.0
	var stack: Array = [root]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		for c in n.get_children(true):
			stack.append(c)
		if n is SubViewport:
			var vs := Vector2((n as SubViewport).size)
			views += 1
			view_mb += vs.x * vs.y * 4.0 * 3.0 / 1048576.0      # color, depth and a copy, roughly
			print("TEXVIEW %dx%d msaa %d own world %s update %d  %s" % [int(vs.x), int(vs.y), (n as SubViewport).msaa_3d, (n as SubViewport).own_world_3d, (n as SubViewport).render_target_update_mode, str(n.get_path()).right(70)])
		var texs: Array = []
		if n is GeometryInstance3D:
			var mats: Array = [(n as GeometryInstance3D).material_override, (n as GeometryInstance3D).material_overlay]
			if n is MeshInstance3D and (n as MeshInstance3D).mesh != null:
				for si in (n as MeshInstance3D).mesh.get_surface_count():
					mats.append((n as MeshInstance3D).get_active_material(si))
			if n is MultiMeshInstance3D and (n as MultiMeshInstance3D).multimesh != null and (n as MultiMeshInstance3D).multimesh.mesh != null:
				var mm: Mesh = (n as MultiMeshInstance3D).multimesh.mesh
				for si in mm.get_surface_count():
					mats.append(mm.surface_get_material(si))
			for m in mats:
				if m == null:
					continue
				for pr in (m as Material).get_property_list():
					if int(pr["type"]) == TYPE_OBJECT:
						var v = (m as Material).get(pr["name"])
						if v is Texture2D:
							texs.append(v)
		else:
			for pr in n.get_property_list():
				if int(pr["type"]) == TYPE_OBJECT and str(pr["name"]) != "owner":
					var v = n.get(pr["name"])
					if typeof(v) == TYPE_OBJECT and is_instance_valid(v) and v is Texture2D:
						texs.append(v)
		for t in texs:
			if t is ViewportTexture or t is GradientTexture2D or t is GradientTexture1D:
				continue
			var rid: RID = (t as Texture2D).get_rid()
			if seen.has(rid):
				continue
			seen[rid] = true
			var img: Image = (t as Texture2D).get_image()
			if img == null:
				continue
			rows.append([img.get_data_size(), img.get_width(), img.get_height(), img.get_format(), img.has_mipmaps(), str((t as Texture2D).resource_path).get_file(), str(n.get_path()).right(60)])
	rows.sort_custom(func(x, y): return int(x[0]) > int(y[0]))
	var total := 0
	var groups := {}
	for r in rows:
		total += int(r[0])
		var gk := "%dx%d fmt%d%s" % [r[1], r[2], r[3], " mips" if r[4] else ""]
		if not groups.has(gk):
			groups[gk] = [0, 0]
		groups[gk][0] += 1
		groups[gk][1] += int(r[0])
	print("TEXCENSUS %d pictures in the tree, %d MB; %d off-screen pictures, about %d MB" % [rows.size(), total / 1048576, views, int(view_mb)])
	var gkeys := groups.keys()
	gkeys.sort_custom(func(x, y): return int(groups[x][1]) > int(groups[y][1]))
	for gk in gkeys.slice(0, 16):
		print("TEXGROUP %5d MB  %4d x  %s" % [int(groups[gk][1]) / 1048576, groups[gk][0], gk])
	for r in rows.slice(0, 30):
		print("TEXTOP %4d MB %dx%d fmt%d %s  %s" % [int(r[0]) / 1048576, r[1], r[2], r[3], r[5], r[6]])


## (0.96.6, dev) Where a frame's processor time goes: every kind of node that does something each
## frame is switched off for a moment, one kind at a time, and the frame time compared. Run with
## --headless (no drawing, so a frame is only the game's own work): --proc-census-after=<seconds>.
static func proc_census(root: Node) -> void:
	var tree := root.get_tree()
	var frames := 40
	var measure := func() -> float:
		var t0 := Time.get_ticks_usec()
		for i in frames:
			await tree.process_frame
		return (Time.get_ticks_usec() - t0) / 1000.0 / frames
	var groups := {}       # name -> [nodes]
	var stack: Array = [root]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		for c in n.get_children(true):
			stack.append(c)
		var nm := ""
		var sc: Script = n.get_script()
		if sc != null and (n.is_processing() or n.is_physics_processing()):
			nm = sc.resource_path.get_file()
		elif n is AnimationPlayer or n is CPUParticles3D or n is GPUParticles3D or n is AnimationTree or n is SkeletonModifier3D:
			nm = n.get_class()
		if nm != "":
			if not groups.has(nm):
				groups[nm] = []
			(groups[nm] as Array).append(n)
	var base: float = await measure.call()
	print("PROCCENSUS a frame is %.2f ms with everything on (%d kinds of busy node)" % [base, groups.size()])
	var rows: Array = []
	for nm in groups:
		var nodes: Array = groups[nm]
		var was: Array = []
		for n in nodes:
			if not is_instance_valid(n):
				was.append(null)
				continue
			if (n as Node).get_script() != null:
				was.append([(n as Node).is_processing(), (n as Node).is_physics_processing()])
				(n as Node).set_process(false)
				(n as Node).set_physics_process(false)
			else:
				was.append((n as Node).process_mode)
				(n as Node).process_mode = Node.PROCESS_MODE_DISABLED
		var t: float = await measure.call()
		for i in nodes.size():
			var n = nodes[i]
			if not is_instance_valid(n) or was[i] == null:
				continue
			if was[i] is Array:
				(n as Node).set_process(was[i][0])
				(n as Node).set_physics_process(was[i][1])
			else:
				(n as Node).process_mode = was[i]
		rows.append([base - t, nm, nodes.size()])
	rows.sort_custom(func(a, b): return float(a[0]) > float(b[0]))
	for r in rows.slice(0, 22):
		print("PROCROW %6.2f ms  %4d x  %s" % [r[0], r[2], r[1]])
	var again: float = await measure.call()
	print("PROCCENSUS a frame is %.2f ms again at the end" % again)


## (0.96.8, dev) Why the arena's pieces were not welded: for each mesh left under `root`, what about it.
static func arena_left(root: Node) -> void:
	var tally := {}
	for n in root.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if not mi.is_visible_in_tree() or mi.mesh == null:
			continue
		var a: Node = mi
		var arena := false
		while a != null:
			if a.get_script() != null and str(a.get_script().resource_path).ends_with("duel_arena.gd"):
				arena = true
				break
			a = a.get_parent()
		if not arena:
			continue
		var m: Material = mi.material_override if mi.material_override != null else mi.mesh.surface_get_material(0)
		var why := []
		if m is BaseMaterial3D:
			var bm := m as BaseMaterial3D
			if bm.emission_enabled: why.append("glows")
			if bm.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED: why.append("see-through")
			if bm.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED: why.append("unshaded")
		elif m is ShaderMaterial:
			var code := (m as ShaderMaterial).shader.code if (m as ShaderMaterial).shader else ""
			var i0 := code.find("uniform")
			why.append("shader[%s%s]" % [code.substr(i0, 40).replace("\n", " ") if i0 >= 0 else "?", " MODEL" if "MODEL_MATRIX" in code or "NODE_POSITION" in code else ""])
		if mi.get_child_count() > 0: why.append("has children")
		if mi.get_script() != null: why.append("script")
		if mi.has_meta("keep"): why.append("keep")
		var par := mi.get_parent()
		var moving := par.has_meta("spin") or par.has_meta("spin_z") or par.get_script() != null
		if moving: why.append("parent moves/scripted")
		var k := "%s | %s | parent %s" % [mi.mesh.get_class(), ",".join(why) if not why.is_empty() else "plain", par.get_class()]
		tally[k] = int(tally.get(k, 0)) + 1
	var ks := tally.keys()
	ks.sort_custom(func(x, y): return int(tally[x]) > int(tally[y]))
	for k in ks.slice(0, 20):
		print("ARENALEFT %4d  %s" % [tally[k], k])


## (0.97.1, dev) --gfx-ab=N: N seconds after a world is up, turn its parts off one at a time and
## measure what each costs the drawing (processor and chip, averaged over 30 frames). Run under
## software drawing the chip time stands in for how much shading work each part asks for.
static func ab_test(scene: Node) -> void:
	var tree := scene.get_tree()
	var rid := tree.root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(rid, true)
	var measure := func() -> Array:
		for i in 6:
			await tree.process_frame
		var c := 0.0
		var g := 0.0
		var d := 0
		for i in 20:
			await tree.process_frame
			c += RenderingServer.viewport_get_measured_render_time_cpu(rid)
			g += RenderingServer.viewport_get_measured_render_time_gpu(rid)
			d += RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
		return [c / 20.0, g / 20.0, d / 20]
	var base: Array = await measure.call()
	print("ABTEST base: drawing %.1f ms, chip %.1f ms, %d draws" % base)
	var figures: Array = scene.find_children("*", "Node3D", true, false).filter(func(n): return n.get_script() != null and str(n.get_script().resource_path).ends_with("roam_figure.gd"))
	var layers: Array = tree.root.find_children("*", "CanvasLayer", true, false)
	var env: Environment = null
	for w in scene.find_children("*", "WorldEnvironment", true, false):
		env = (w as WorldEnvironment).environment
	var meshes: Array = scene.find_children("*", "GeometryInstance3D", true, false).filter(func(n):
		var a: Node = n
		while a != null and a != scene:
			if a.get_script() != null and str(a.get_script().resource_path).ends_with("roam_figure.gd"):
				return false
			a = a.get_parent()
		return (n as GeometryInstance3D).visible)
	var trans: Array = meshes.filter(func(n):
		var m: Material = (n as GeometryInstance3D).material_override
		if m == null and n is MeshInstance3D and (n as MeshInstance3D).mesh != null and (n as MeshInstance3D).mesh.get_surface_count() > 0:
			m = (n as MeshInstance3D).get_active_material(0)
		return m is BaseMaterial3D and (m as BaseMaterial3D).transparency != BaseMaterial3D.TRANSPARENCY_DISABLED)
	var shaded: Array = meshes.filter(func(n):
		var m: Material = (n as GeometryInstance3D).material_override
		if m == null and n is MeshInstance3D and (n as MeshInstance3D).mesh != null and (n as MeshInstance3D).mesh.get_surface_count() > 0:
			m = (n as MeshInstance3D).get_active_material(0)
		return m is ShaderMaterial)
	var parts := [
		["people (%d)" % figures.size(), func(on): _ab_vis(figures, on)],
		["screen menus and buttons (%d layers)" % layers.size(), func(on): _ab_vis(layers, on)],
		["sky (as a flat color)", func(on): _ab_env(env, "background_mode", Environment.BG_SKY if on else Environment.BG_COLOR)],
		["haze", func(on): _ab_env(env, "fog_enabled", on)],
		["see-through things (%d)" % trans.size(), func(on): _ab_vis(trans, on)],
		["shader surfaces (%d)" % shaded.size(), func(on): _ab_vis(shaded, on)],
		["everything else in the world (%d)" % meshes.size(), func(on): _ab_vis(meshes, on)],
	]
	for l in layers:
		if is_instance_valid(l) and (l as CanvasLayer).visible:
			var nm := "screen layer %s (%d nodes)" % [str(l.get_path()).get_file(), l.find_children("*", "CanvasItem", true, false).size()]
			parts.append([nm, func(on): _ab_vis([l], on)])
	for pt in parts:
		(pt[1] as Callable).call(false)
		var r: Array = await measure.call()
		(pt[1] as Callable).call(true)
		print("ABTEST without %s: drawing %.1f ms (saves %.1f), chip %.1f ms (saves %.1f), %d draws (%d fewer)" % [pt[0], r[0], base[0] - r[0], r[1], base[1] - r[1], r[2], base[2] - r[2]])
	var sc: float = tree.root.scaling_3d_scale
	tree.root.scaling_3d_scale = sc * 0.5
	var rh: Array = await measure.call()
	tree.root.scaling_3d_scale = sc
	print("ABTEST at half the 3D resolution: chip %.1f ms (saves %.1f)" % [rh[1], base[1] - rh[1]])
	print("ABTEST done")


static func _ab_vis(list: Array, on: bool) -> void:
	for n in list:
		if is_instance_valid(n):
			n.visible = on


static func _ab_env(env: Environment, prop: String, v) -> void:
	if env != null:
		env.set(prop, v)


## (0.97.1) The pictures the game keeps outside the scene, by who keeps them: card pictures,
## portraits, kept character models, pictures waiting for their model. One line each, roughly in
## MB (as the graphics chip holds them). For the start log on a device and for tests here.
static func holders() -> PackedStringArray:
	var out: PackedStringArray = []
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		return out
	var root := tree.root
	var cards: Node = root.get_node_or_null("Cards")
	if cards != null:
		for nm in ["_face_cache", "_art_cache", "_full_cache", "_thumb_cache", "_made_faces", "_made_lru", "_sleeve_cache"]:
			var d = cards.get(nm)
			if d is Dictionary:
				out.append("cards %s: %d, %.0f MB" % [nm.trim_prefix("_"), (d as Dictionary).size(), _tex_mb((d as Dictionary).values())])
	var av: Node = root.get_node_or_null("Avatars")
	if av != null:
		var tpl = av.get("_tpl")
		if tpl is Dictionary:
			var mb := 0.0
			for t in (tpl as Dictionary).values():
				mb += float((t as Dictionary).get("mb", 0.0))
			out.append("people kept as models: %d, %.0f MB" % [(tpl as Dictionary).size(), mb])
		var st = av.get("_stages")
		if st is Dictionary:
			var px := 0.0
			for v in (st as Dictionary).values():
				if is_instance_valid(v):
					px += float((v as SubViewport).size.x * (v as SubViewport).size.y)
			out.append("portrait stages: %d, %.0f MB" % [(st as Dictionary).size(), px * 4.0 * 3.0 / 1048576.0])
		var bk = av.get("_baked")
		if bk is Dictionary:
			out.append("portraits as pictures: %d, %.0f MB" % [(bk as Dictionary).size(), _tex_mb((bk as Dictionary).values())])
	var pt: Node = root.get_node_or_null("Portraits")
	if pt != null and pt.get("_cache") is Dictionary:
		out.append("portraits (other): %d, %.0f MB" % [(pt.get("_cache") as Dictionary).size(), _tex_mb((pt.get("_cache") as Dictionary).values())])
	var kept: Array = []
	for v in TexFit._kept.values():
		kept.append(v[0])
	out.append("small pictures waiting for their model: %d, %.0f MB" % [kept.size(), _tex_mb(kept)])
	return out


static func _tex_mb(list: Array) -> float:
	var b := 0.0
	for v in list:
		if v is Array and not (v as Array).is_empty():
			v = (v as Array)[0]
		if v is Texture2D and v != null:
			b += float((v as Texture2D).get_width() * (v as Texture2D).get_height()) * 4.0 * 1.33
	return b / 1048576.0


## (0.97.1) A quick count of the pictures the place on show uses, by size, with one example of
## each and where it hangs (no reading back from the graphics chip: sizes are worked out). For the
## start log on a device, once a place is up.
static func tree_pictures_lines(root: Node) -> PackedStringArray:
	var seen := {}
	var groups := {}       # "WxH" -> [count, bytes, example]
	var total := 0.0
	for n in root.find_children("*", "GeometryInstance3D", true, false):
		var gi := n as GeometryInstance3D
		var mats: Array = [gi.material_override, gi.material_overlay]
		if gi is MeshInstance3D and (gi as MeshInstance3D).mesh != null:
			for si in (gi as MeshInstance3D).mesh.get_surface_count():
				mats.append((gi as MeshInstance3D).get_active_material(si))
		for m in mats:
			if m is BaseMaterial3D:
				for slot in [BaseMaterial3D.TEXTURE_ALBEDO, BaseMaterial3D.TEXTURE_NORMAL, BaseMaterial3D.TEXTURE_ORM, BaseMaterial3D.TEXTURE_EMISSION, BaseMaterial3D.TEXTURE_ROUGHNESS, BaseMaterial3D.TEXTURE_METALLIC]:
					_tp_add((m as BaseMaterial3D).get_texture(slot), n, seen, groups)
			elif m is ShaderMaterial and (m as ShaderMaterial).shader != null:
				for u in (m as ShaderMaterial).shader.get_shader_uniform_list():
					var v = (m as ShaderMaterial).get_shader_parameter(u["name"])
					if v is Texture2D:
						_tp_add(v, n, seen, groups)
	for k in groups:
		total += float(groups[k][1])
	var out: PackedStringArray = ["pictures in this place: %d, about %.0f MB" % [seen.size(), total / 1048576.0]]
	var keys := groups.keys()
	keys.sort_custom(func(a, b): return float(groups[a][1]) > float(groups[b][1]))
	for k in keys.slice(0, 8):
		out.append("   %5.0f MB  %4d x %s  (e.g. %s)" % [float(groups[k][1]) / 1048576.0, int(groups[k][0]), k, str(groups[k][2])])
	return out


static func _tp_add(t, n: Node, seen: Dictionary, groups: Dictionary) -> void:
	if not (t is Texture2D) or t is ViewportTexture:
		return
	var rid: RID = (t as Texture2D).get_rid()
	if seen.has(rid):
		return
	seen[rid] = true
	var w := (t as Texture2D).get_width()
	var h := (t as Texture2D).get_height()
	var k := "%dx%d" % [w, h]
	if not groups.has(k):
		var nm := str((t as Texture2D).resource_path).get_file()
		groups[k] = [0, 0.0, (nm if nm != "" else str(n.name)) + " on " + str(n.get_parent().name if n.get_parent() else "")]
	groups[k][0] += 1
	groups[k][1] += float(w * h) * 4.0 * 1.33


## (0.97.1, dev) The pieces the camera draws now (in view and nearer than the camera's far end),
## grouped by what they are and by size, counting each surface as a draw.
static func draws_near(scene: Node) -> void:
	var cam := scene.get_viewport().get_camera_3d()
	if cam == null:
		return
	var planes := cam.get_frustum()
	var eye := cam.global_position
	var by := {}
	var tris := {}      # (0.97.4) triangles in the file's mesh, before any distance version
	var sizes := {"under 1 m": 0, "1-3 m": 0, "3-8 m": 0, "8 m and up": 0}
	var dist := {"0-15 m": 0, "15-30 m": 0, "30-45 m": 0, "45 m on": 0}
	for n in scene.find_children("*", "GeometryInstance3D", true, false):
		var gi := n as GeometryInstance3D
		if not gi.is_visible_in_tree():
			continue
		var surf := 1
		if gi is MeshInstance3D:
			if (gi as MeshInstance3D).mesh == null:
				continue
			surf = (gi as MeshInstance3D).mesh.get_surface_count()
		var ab: AABB = gi.global_transform * gi.get_aabb()
		var c := ab.get_center()
		var r := ab.size.length() * 0.5
		if c.distance_to(eye) - r > cam.far:
			continue
		if gi.visibility_range_end > 0.0 and c.distance_to(eye) > gi.visibility_range_end + gi.visibility_range_end_margin:
			continue
		var inside := true
		for pl in planes:
			if pl.distance_to(c) > r:
				inside = false
				break
		if not inside:
			continue
		var a: Node = gi
		var owner_name := ""
		while a != null and a != scene:
			if a.get_script() != null and str(a.get_script().resource_path).ends_with("roam_figure.gd"):
				owner_name = "people"
				break
			a = a.get_parent()
		if owner_name == "":
			var p := gi.get_parent()
			owner_name = str(p.name).rstrip("0123456789@") if p else "?"
			if gi is MeshInstance3D and (gi as MeshInstance3D).mesh.resource_path != "":
				owner_name = (gi as MeshInstance3D).mesh.resource_path.get_file()
		by[owner_name] = int(by.get(owner_name, 0)) + surf
		if gi is MeshInstance3D:
			tris[owner_name] = int(tris.get(owner_name, 0)) + ModelSlim.tris_of((gi as MeshInstance3D).mesh)
		elif gi is MultiMeshInstance3D and (gi as MultiMeshInstance3D).multimesh != null:
			var mm := (gi as MultiMeshInstance3D).multimesh
			var nm := "many: " + owner_name
			tris[nm] = int(tris.get(nm, 0)) + mm.instance_count * ModelSlim.tris_of(mm.mesh)
		var big := ab.get_longest_axis_size()
		sizes["under 1 m" if big < 1.0 else ("1-3 m" if big < 3.0 else ("3-8 m" if big < 8.0 else "8 m and up"))] += surf
		var d := c.distance_to(eye)
		dist["0-15 m" if d < 15.0 else ("15-30 m" if d < 30.0 else ("30-45 m" if d < 45.0 else "45 m on"))] += surf
	var keys := by.keys()
	keys.sort_custom(func(x, y): return int(by[x]) > int(by[y]))
	print("DRAWSNEAR by size: ", sizes, "  by distance: ", dist)
	for k in keys.slice(0, 25):
		print("DRAWSNEAR %5d  %s" % [int(by[k]), k])
	# (0.97.4) What each picture-in-a-picture draws (live portraits, card art stages and the like).
	var root_vp := scene.get_tree().root
	print("VPTRIS root %d triangles, %d draws" % [RenderingServer.viewport_get_render_info(root_vp.get_viewport_rid(), RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME),
			RenderingServer.viewport_get_render_info(root_vp.get_viewport_rid(), RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME)])
	for ty in [RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_CANVAS]:
		print("VPTRIS root type %d: %d triangles, %d draws, %d objects" % [ty, RenderingServer.viewport_get_render_info(root_vp.get_viewport_rid(), ty, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME),
				RenderingServer.viewport_get_render_info(root_vp.get_viewport_rid(), ty, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME), RenderingServer.viewport_get_render_info(root_vp.get_viewport_rid(), ty, RenderingServer.VIEWPORT_RENDER_INFO_OBJECTS_IN_FRAME)])
	print("VPTRIS total now %d triangles, %d draws" % [RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])
	for sv in root_vp.find_children("*", "SubViewport", true, false):
		var v := sv as SubViewport
		var pr := RenderingServer.viewport_get_render_info(v.get_viewport_rid(), RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME)
		var sh := RenderingServer.viewport_get_render_info(v.get_viewport_rid(), RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME)
		print("VPTRIS %s %s size %s update %d: %d triangles (+%d in shadows), own world %s" % [v.get_path(), v.name, v.size, v.render_target_update_mode, pr, sh, v.own_world_3d])
	var tk := tris.keys()
	tk.sort_custom(func(x, y): return int(tris[x]) > int(tris[y]))
	for k in tk.slice(0, 15):
		print("TRISNEAR %8d  %s" % [int(tris[k]), k])


## (0.97.3, dev) What the nodes of a place are: by kind and by the script or parent they come with.
static func node_census(scene: Node) -> PackedStringArray:
	var by_kind := {}
	var by_owner := {}
	var all := scene.find_children("*", "", true, false)
	for n in all:
		var k := n.get_class()
		by_kind[k] = int(by_kind.get(k, 0)) + 1
		var p := n.get_parent()
		var o := ""
		while p != null and p != scene:
			if p.get_script() != null:
				o = str(p.get_script().resource_path).get_file()
				break
			p = p.get_parent()
		if o == "":
			o = "(the place itself)"
		by_owner[o] = int(by_owner.get(o, 0)) + 1
	var out: PackedStringArray = ["nodes: %d" % all.size()]
	var kk := by_kind.keys()
	kk.sort_custom(func(a, b): return int(by_kind[a]) > int(by_kind[b]))
	for k in kk.slice(0, 10):
		out.append("   kind %6d  %s" % [int(by_kind[k]), k])
	var ok := by_owner.keys()
	ok.sort_custom(func(a, b): return int(by_owner[a]) > int(by_owner[b]))
	for k in ok.slice(0, 10):
		out.append("   under %5d  %s" % [int(by_owner[k]), k])
	return out
