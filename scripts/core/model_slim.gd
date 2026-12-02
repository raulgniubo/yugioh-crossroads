class_name ModelSlim
## (0.97.4) Lighter copies of your own models on phones and tablets.
##
## A model made outside the game can be far heavier than the screen needs: the Academy's own main
## building came with 1.23 million triangles in one piece, ninety times the game's own, and a phone
## drew all of it whenever any corner of it was in view (the S22 fell from 48 to 20-30 fps facing it,
## and the duel, which has it behind the arena, never got above about 40). Here such a mesh is
## simplified, once, to what the level allows ("tris" in Settings.MOBILE_LEVELS: places, people),
## and given plainer versions of itself for when it is far away, as the game's own models have.
## The result is kept with the saved copy of the model, so it is only made the first time.
## Computers, and the Ultra level, keep the models exactly as they come.

const COMPUTER_PLACE := 600000
const LOOK := "slim 1"      # (a new way of making the copies: every saved one is made again)

## What was made this run, for the start log: [what, triangles before, after, ms].
static var made: Array = []


## The most triangles a place (kind 0) or a person (kind 1) may have at this level (0: as it comes).
## (The level the game started with: a change shows after a restart, as the pictures' sharpness does.)
static func cap(kind: int) -> int:
	if not Device.mobile() or Settings.mobile_level < 0:
		# (0.97.5) Computers: a place keeps up to 600,000 (the Academy's own main building came with
		# 1.23 million; half of them look the same from the game's camera, even at 4K), and gets its
		# plainer versions for far away. People stay as they come.
		# (0.97.9) Very Low and Low go lighter (their preset's "tris"), as a phone does.
		var dt = Settings._level().get("tris", []) if not Device.mobile() else []
		if dt is Array and (dt as Array).size() > kind:
			return int(dt[kind])
		return COMPUTER_PLACE if kind == 0 else 0
	var lv := Settings.level_at_start if Settings.level_at_start >= 0 else Settings.mobile_level
	var t = Settings.MOBILE_LEVELS[clampi(lv, 0, Settings.MOBILE_LEVELS.size() - 1)].get("tris", [])
	if not (t is Array) or (t as Array).size() <= kind:
		return 0
	return int(t[kind])


static func tris_of(mesh: Mesh) -> int:
	if mesh == null:
		return 0
	var n := 0
	if mesh is ArrayMesh:
		for s in mesh.get_surface_count():
			var il := (mesh as ArrayMesh).surface_get_array_index_len(s)
			n += (il if il > 0 else (mesh as ArrayMesh).surface_get_array_len(s)) / 3
		return n
	for s in mesh.get_surface_count():
		var a: Array = mesh.surface_get_arrays(s)
		if a[Mesh.ARRAY_INDEX] != null and (a[Mesh.ARRAY_INDEX] as PackedInt32Array).size() > 0:
			n += (a[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
		elif a[Mesh.ARRAY_VERTEX] != null:
			n += (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size() / 3
	return n


## Every mesh in `root` brought down so that together they stay under `most` triangles (each
## keeps its share). Returns the triangles after. Meshes with shape keys are left alone.
static func slim(root: Node, most: int, what: String, cache := "") -> int:
	if root == null or most <= 0:
		return -1
	if cache != "" and _from_cache(root, cache, what):
		return -2
	var meshes: Array = []
	var total := 0
	for mi in Avatars._meshes(root):
		if mi.mesh is ArrayMesh and (mi.mesh as ArrayMesh).get_blend_shape_count() == 0:
			var n := tris_of(mi.mesh)
			meshes.append([mi, n])
			total += n
	if total == 0:
		return 0
	var t0 := Time.get_ticks_msec()
	var done := {}      # the same mesh used twice is made once
	var after := 0
	for e in meshes:
		var mi: MeshInstance3D = e[0]
		var n: int = e[1]
		var want := maxi(64, int(float(most) * float(n) / float(total)))
		var key := mi.mesh.get_instance_id()
		if not done.has(key):
			done[key] = _slim_mesh(mi.mesh as ArrayMesh, want)
		mi.mesh = done[key]
		after += tris_of(mi.mesh)
	var ms := Time.get_ticks_msec() - t0
	if cache != "":
		_to_cache(root, cache)
	made.append([what, total, after, ms])
	StartLog.say("made a lighter copy of %s: %d triangles drawn up close (the file has %d), plainer ones for far away, %d ms (kept for next time)" % [what, after, total, ms])
	PerfJournal.note("lighter copy of %s (%d to %d triangles)" % [what, total, after], ms)
	print("SLIM %s: %d -> %d triangles in %d ms" % [what, total, after, ms])
	return after


static func _slim_mesh(m: ArrayMesh, want: int) -> ArrayMesh:
	var all := tris_of(m)
	var out := ArrayMesh.new()
	for s in m.get_surface_count():
		var arrays: Array = m.surface_get_arrays(s)
		var mat := m.surface_get_material(s)
		var prim := m.surface_get_primitive_type(s)
		var fmt := m.surface_get_format(s)
		var flags := fmt & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS
		var idx0 = arrays[Mesh.ARRAY_INDEX]
		if prim != Mesh.PRIMITIVE_TRIANGLES or idx0 == null or (idx0 as PackedInt32Array).is_empty():
			out.add_surface_from_arrays(prim, arrays, [], {}, flags)
			out.surface_set_material(out.get_surface_count() - 1, mat)
			continue
		var n := (idx0 as PackedInt32Array).size() / 3
		var target := maxi(32, int(float(want) * float(n) / float(maxi(1, all))))
		var im := ImporterMesh.new()
		im.add_surface(prim, arrays, [], {}, null, "", flags)
		im.generate_lods(25.0, 60.0, [])
		var a2: Array = im.get_surface_arrays(0)
		# The plainest version that still has at most `target` triangles leads; the plainer ones
		# after it are kept for distance.
		var lods: Array = []
		for l in im.get_surface_lod_count(0):
			lods.append([im.get_surface_lod_size(0, l), im.get_surface_lod_indices(0, l)])
		# (Under the limit already: every triangle stays, and only the far versions are added.)
		var lead: PackedInt32Array = a2[Mesh.ARRAY_INDEX]
		var rest: Array = lods
		if lead.size() / 3 > int(target * 1.15):
			var first := lods.size() - 1
			for i in lods.size():
				if (lods[i][1] as PackedInt32Array).size() / 3 <= int(target * 1.15):
					first = i
					break
			if first >= 0:
				lead = lods[first][1]
				rest = lods.slice(first + 1)
		# Only the corners still used are kept (the building's 658,000 corners would stay on the
		# graphics card otherwise).
		var nv := (a2[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
		var remap := PackedInt32Array()
		remap.resize(nv)
		remap.fill(-1)
		var order := PackedInt32Array()
		var lists: Array = [lead]
		for r in rest:
			lists.append(r[1])
		var new_lists: Array = []
		for li in lists:
			var src: PackedInt32Array = li
			var dst := PackedInt32Array()
			dst.resize(src.size())
			for i in src.size():
				var v := src[i]
				var to := remap[v]
				if to < 0:
					to = order.size()
					remap[v] = to
					order.append(v)
				dst[i] = to
			new_lists.append(dst)
		var a3 := _pick_arrays(a2, order, nv, flags)
		if a3.is_empty():
			# (an array kind not known here: keep every corner and only change the triangles)
			a3 = a2.duplicate()
			a3[Mesh.ARRAY_INDEX] = lead
			var keep_lods := {}
			for r in rest:
				keep_lods[float(r[0])] = r[1]
			out.add_surface_from_arrays(prim, a3, [], keep_lods, flags)
		else:
			a3[Mesh.ARRAY_INDEX] = new_lists[0]
			var lod_map := {}
			for i in rest.size():
				lod_map[float(rest[i][0])] = new_lists[i + 1]
			out.add_surface_from_arrays(prim, a3, [], lod_map, flags)
		out.surface_set_material(out.get_surface_count() - 1, mat)
	return out


## The per-corner arrays with only the corners in `order`, in that order. Empty if one of them is
## of a kind this does not know.
static func _pick_arrays(a: Array, order: PackedInt32Array, nv: int, flags: int) -> Array:
	var out: Array = []
	out.resize(Mesh.ARRAY_MAX)
	var bones_per := 8 if (flags & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS) != 0 else 4
	for k in Mesh.ARRAY_MAX:
		var v = a[k]
		if v == null or k == Mesh.ARRAY_INDEX:
			continue
		if v is PackedVector3Array:
			var src: PackedVector3Array = v
			if src.size() != nv:
				return []
			var dst := PackedVector3Array()
			dst.resize(order.size())
			for i in order.size():
				dst[i] = src[order[i]]
			out[k] = dst
		elif v is PackedVector2Array:
			var src2: PackedVector2Array = v
			if src2.size() != nv:
				return []
			var dst2 := PackedVector2Array()
			dst2.resize(order.size())
			for i in order.size():
				dst2[i] = src2[order[i]]
			out[k] = dst2
		elif v is PackedColorArray:
			var srcc: PackedColorArray = v
			if srcc.size() != nv:
				return []
			var dstc := PackedColorArray()
			dstc.resize(order.size())
			for i in order.size():
				dstc[i] = srcc[order[i]]
			out[k] = dstc
		elif v is PackedFloat32Array:
			var srcf: PackedFloat32Array = v
			if srcf.size() % maxi(1, nv) != 0:
				return []
			var per := srcf.size() / nv
			if k == Mesh.ARRAY_WEIGHTS and per != bones_per:
				return []
			var dstf := PackedFloat32Array()
			dstf.resize(order.size() * per)
			for i in order.size():
				var o := order[i] * per
				for j in per:
					dstf[i * per + j] = srcf[o + j]
			out[k] = dstf
		elif v is PackedInt32Array:
			var srci: PackedInt32Array = v
			if srci.size() % maxi(1, nv) != 0:
				return []
			var peri := srci.size() / nv
			var dsti := PackedInt32Array()
			dsti.resize(order.size() * peri)
			for i in order.size():
				var oi := order[i] * peri
				for j in peri:
					dsti[i * peri + j] = srci[oi + j]
			out[k] = dsti
		elif v is PackedByteArray:
			var srcb: PackedByteArray = v
			if srcb.size() % maxi(1, nv) != 0:
				return []
			var perb := srcb.size() / nv
			var dstb := PackedByteArray()
			dstb.resize(order.size() * perb)
			for i in order.size():
				var ob := order[i] * perb
				for j in perb:
					dstb[i * perb + j] = srcb[ob + j]
			out[k] = dstb
		else:
			return []
	return out


## (0.97.5) Computers keep the lighter meshes on disk (the model's pictures stay as they are read):
## made once, read back in a moment after that. `cache` says what they were made from.
static func _cache_base(cache: String) -> String:
	return "user://models_small/slim_%s" % cache.md5_text()


static func _to_cache(root: Node, cache: String) -> void:
	DirAccess.make_dir_recursive_absolute("user://models_small")
	var base := _cache_base(cache)
	var i := 0
	for mi in Avatars._meshes(root):
		if mi.mesh is ArrayMesh:
			# (the shape only: its pictures are read with the model each time)
			var bare := (mi.mesh as ArrayMesh).duplicate() as ArrayMesh
			for si in bare.get_surface_count():
				bare.surface_set_material(si, null)
			ResourceSaver.save(bare, "%s_%d.res" % [base, i], ResourceSaver.FLAG_COMPRESS)
		i += 1
	var f := FileAccess.open(base + ".txt", FileAccess.WRITE)
	if f != null:
		f.store_string("%s|%d" % [cache, i])
		f.close()


static func _from_cache(root: Node, cache: String, what: String) -> bool:
	var base := _cache_base(cache)
	var meshes: Array = Avatars._meshes(root)
	if FileAccess.get_file_as_string(base + ".txt") != "%s|%d" % [cache, meshes.size()]:
		return false
	var t0 := Time.get_ticks_msec()
	var got: Array = []
	for i in meshes.size():
		var f := "%s_%d.res" % [base, i]
		if not (meshes[i].mesh is ArrayMesh):
			got.append(null)
			continue
		var m = ResourceLoader.load(f, "ArrayMesh", ResourceLoader.CACHE_MODE_IGNORE) if FileAccess.file_exists(f) else null
		if not (m is ArrayMesh):
			return false
		got.append(m)
	for i in meshes.size():
		if got[i] != null:
			var mi: MeshInstance3D = meshes[i]
			var mats: Array = []
			for si in mi.mesh.get_surface_count():
				mats.append(mi.mesh.surface_get_material(si))
			mi.mesh = got[i]
			# (the pictures on the model as read this time, not the ones saved with the copy)
			for si in mini(mats.size(), mi.mesh.get_surface_count()):
				(mi.mesh as ArrayMesh).surface_set_material(si, mats[si])
	print("SLIM %s: lighter copy read back in %d ms" % [what, Time.get_ticks_msec() - t0])
	return true
