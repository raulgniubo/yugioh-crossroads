class_name RideWorld
extends TurboTrack
## (0.93.0) The highway ring as a place: a road that really goes round (RideCircuit), with its
## barriers, kerbs in the corners, lamps, two tunnels, the bay bridge, the Tops and Satellite's shore
## beside it. Runners stand on it wherever they are on the ring; nothing slides past any more.
##
## It is a TurboTrack underneath, so a rider is still made the same way (the runner, its paint, its
## trails of light, sparks, engine): only where they stand and what stands around them is new.

var circ: RideCircuit
var host: CityBuilder            # the scenery hangs here; the one-mesh pieces borrow its paint
var road_mat: ShaderMaterial
var _marks: MultiMesh            # tyre marks left on the road
var _mark_i := 0
var _mark_age: PackedFloat32Array
var _wheel_sh: Shader
var _tower_sh: Shader
var _moon: MeshInstance3D
var cam: Camera3D

const ROAD_SH := """
shader_type spatial;
render_mode cull_disabled;
uniform float wet = 0.0;
uniform vec3 sky_ref : source_color = vec3(0.2, 0.16, 0.3);
uniform float lanes = 5.0;
uniform float lamps = 1.0;
varying float kerb;
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vnoise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}
void vertex() { kerb = COLOR.r; }
void fragment() {
	// UV.x: across the road, 0 at the left barrier, 1 at the right. UV.y: meters along it.
	float across = UV.x * 2.0 - 1.0;                 // -1 .. 1
	float m = UV.y;
	float w = fwidth(UV.x) * 1.5;
	vec3 tar = vec3(0.105, 0.108, 0.122) * (0.82 + 0.3 * vnoise(vec2(UV.x * 40.0, m * 1.7)) + 0.12 * vnoise(vec2(UV.x * 240.0, m * 9.0)));
	// worn in two tracks per lane, darker
	float lane_pos = fract(UV.x * lanes);
	tar *= 1.0 - 0.1 * smoothstep(0.2, 0.0, abs(lane_pos - 0.3)) - 0.1 * smoothstep(0.2, 0.0, abs(lane_pos - 0.7));
	// the lines between lanes: dashes; the edge lines: whole
	float edge = smoothstep(w, 0.0, abs(abs(across) - 0.845) - 0.006);
	float dash = step(fract(m / 12.0), 0.42);
	float lane_line = 0.0;
	for (float k = 1.0; k < 4.5; k += 1.0) {
		lane_line = max(lane_line, smoothstep(w, 0.0, abs(UV.x - k / lanes) - 0.0035));
	}
	float paint = clamp(edge + lane_line * dash, 0.0, 1.0) * (0.75 + 0.25 * vnoise(vec2(UV.x * 90.0, m * 2.0)));
	vec3 col = mix(tar, vec3(0.78, 0.78, 0.74), paint);
	// kerbs in the corners: red and white blocks outside the edge line
	float on_kerb = smoothstep(0.862, 0.872, abs(across)) * kerb;
	vec3 kc = mix(vec3(0.82, 0.12, 0.1), vec3(0.88, 0.88, 0.86), step(0.5, fract(m / 4.0)));
	col = mix(col, kc, on_kerb);
	ALBEDO = col;
	float puddle = wet * smoothstep(0.35, 0.7, vnoise(vec2(UV.x * 9.0, m * 0.16)));
	ROUGHNESS = mix(0.92, 0.18, clamp(wet * 0.55 + puddle * 0.6, 0.0, 1.0)) - paint * 0.2;
	METALLIC = 0.0;
	SPECULAR = 0.5;
	// The lamps' light on the road: a pool under each one (every 36 m, on alternating sides).
	float along_a = (fract((m - 12.0) / 72.0) - 0.5) * 72.0;         // meters from the nearest lamp on the right
	float along_b = (fract((m - 48.0) / 72.0) - 0.5) * 72.0;         // ... and on the left
	float pool = exp(-along_a * along_a / 150.0) * exp(-pow(across - 0.62, 2.0) * 1.7) + exp(-along_b * along_b / 150.0) * exp(-pow(across + 0.62, 2.0) * 1.7);
	vec3 lamp = vec3(1.0, 0.86, 0.62) * pool * lamps;
	EMISSION = sky_ref * (0.05 + 0.5 * puddle + 0.12 * wet) + vec3(0.16) * paint + col * lamp * 1.3 + lamp * (0.02 + 0.25 * puddle);
}
"""


func build_ring() -> void:
	circ = RideCircuit.ring()
	host = CityBuilder.new()
	host.name = "RingScenery"
	host.make_solid = false
	add_child(host)
	_ring_road()
	Router.pulse()
	_ring_barriers()
	Router.pulse()
	_ring_supports()
	_ring_lamps()
	Router.pulse()
	_ring_tunnel(500.0, 800.0, Color("ffb060"))
	_ring_tunnel(2300.0, 2596.0, Color("5ad8ff"))
	Router.pulse()
	_ring_sea()
	RideScenery.satellite(self)
	Router.pulse()
	RideScenery.bridge(self)
	Router.pulse()
	RideScenery.tops(self)
	Router.pulse()
	RideScenery.far_city(self)
	_ring_marks()


## Stand something on the ring: its own x the way you ride, y up out of the road, z to the right.
func put(node: Node3D, s: float, d := 0.0, y := 0.0, yaw := 0.0) -> void:
	var f := circ.frame(s)
	f.origin += f.basis.z * d + f.basis.y * y
	if yaw != 0.0:
		f.basis = f.basis * Basis(Vector3.UP, yaw)
	if node.is_inside_tree():
		node.global_transform = f
	else:
		node.transform = f


func frame_at(s: float, d := 0.0, y := 0.0) -> Transform3D:
	var f := circ.frame(s)
	f.origin += f.basis.z * d + f.basis.y * y
	return f


# ---------------------------------------------------------------- the road itself

func _ring_road() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var half := RideCircuit.HALF + 0.5
	var n := circ.count
	for i in n + 1:
		var k := i % n
		var p := circ.pts[k]
		var r := circ.rights[k]
		var up := circ.ups[k]
		# (kerbs where the road really bends)
		var kerb := clampf((absf(circ.kappa[k]) - 0.0045) * 400.0, 0.0, 1.0)
		for side in 2:
			st.set_color(Color(kerb, 0, 0))
			st.set_normal(up)
			st.set_uv(Vector2(float(side), i * RideCircuit.STEP))
			st.add_vertex(p + r * (half if side == 1 else -half))
	for i in n:
		var a := i * 2
		st.add_index(a)
		st.add_index(a + 1)
		st.add_index(a + 2)
		st.add_index(a + 1)
		st.add_index(a + 3)
		st.add_index(a + 2)
	var sh := Shader.new()
	sh.code = ROAD_SH
	road_mat = ShaderMaterial.new()
	road_mat.shader = sh
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = road_mat
	mi.name = "RingRoad"
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.extra_cull_margin = 30.0
	add_child(mi)


## A long shape pushed along the ring from `from` to `to`: `profile` is its cut across the road,
## points [d, y] joined in order. One mesh.
func sweep(profile: Array, from: float, to: float, mat: Material, every := 4.0, name := "Sweep", flip := false) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var steps := maxi(1, int(ceilf((to - from) / every)))
	var pn := profile.size()
	for i in steps + 1:
		var s := from + (to - from) * i / float(steps)
		var f := circ.frame(s)
		for k in pn:
			var pt: Array = profile[k]
			# (the normal: across the two neighbours of this point of the cut)
			var a: Array = profile[maxi(k - 1, 0)]
			var b: Array = profile[mini(k + 1, pn - 1)]
			var along := Vector2(float(b[0]) - float(a[0]), float(b[1]) - float(a[1])).normalized()
			var nrm := (f.basis.z * -along.y + f.basis.y * along.x) * (-1.0 if flip else 1.0)
			st.set_normal(nrm)
			st.set_uv(Vector2(float(k) / maxf(1.0, pn - 1.0), s))
			st.add_vertex(f.origin + f.basis.z * float(pt[0]) + f.basis.y * float(pt[1]))
	for i in steps:
		for k in pn - 1:
			var a0 := i * pn + k
			var b0 := (i + 1) * pn + k
			if flip:
				st.add_index(a0); st.add_index(a0 + 1); st.add_index(b0)
				st.add_index(a0 + 1); st.add_index(b0 + 1); st.add_index(b0)
			else:
				st.add_index(a0); st.add_index(b0); st.add_index(a0 + 1)
				st.add_index(a0 + 1); st.add_index(b0); st.add_index(b0 + 1)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat
	mi.name = name
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.extra_cull_margin = 20.0
	add_child(mi)
	return mi


func _plain(col: Color, rough := 0.85, metal := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	m.metallic = metal
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


func _lit(col: Color, energy := 2.5) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.emission_enabled = true
	m.emission = col
	m.emission_energy_multiplier = energy
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


## The barriers: a concrete wall each side for the whole lap, in pieces (so only what is near is
## drawn), with a rail of light along the top: warm on the left, cold on the right.
func _ring_barriers() -> void:
	var h := RideCircuit.HALF
	var conc := _plain(Color(0.42, 0.43, 0.47), 0.9)
	var piece := 200.0
	var s0 := 0.0
	while s0 < RideCircuit.LAP - 1.0:
		var s1 := minf(s0 + piece, RideCircuit.LAP)
		for side: float in [-1.0, 1.0]:
			sweep([[side * (h + 0.05), 0.0], [side * (h + 0.16), 0.55], [side * (h + 0.3), 1.0], [side * (h + 0.62), 1.0], [side * (h + 0.7), 0.0]], s0, s1, conc, 4.0, "Barrier", side < 0.0)
			sweep([[side * (h + 0.34), 1.0], [side * (h + 0.34), 1.14], [side * (h + 0.56), 1.14], [side * (h + 0.56), 1.0]], s0, s1,
					_lit(Color("ff8a3a") if side < 0.0 else Color("2de2e6"), 2.8), 4.0, "BarrierLight", side < 0.0)
		s0 = s1


## Where the road is off the ground it stands on something: a deck edge all along, a pillar every 40 m.
func _ring_supports() -> void:
	var h := RideCircuit.HALF + 0.7
	var deck := _plain(Color(0.2, 0.21, 0.26), 0.8)
	var s0 := 0.0
	var mb := SatScrap.MB.new()
	var any := false
	while s0 < RideCircuit.LAP - 1.0:
		var s1 := minf(s0 + 200.0, RideCircuit.LAP)
		sweep([[-h, 0.0], [-h - 0.1, -1.3], [-h + 2.4, -2.1], [h - 2.4, -2.1], [h + 0.1, -1.3], [h, 0.0]], s0, s1, deck, 6.0, "Deck", true)
		s0 = s1
	var s := 20.0
	while s < RideCircuit.LAP:
		var f := circ.frame(s)
		var ground := -13.0
		if f.origin.y > 1.5 and not _in_tunnel(s):
			var tall := f.origin.y - 2.0 - ground
			var flat := Basis(Vector3.UP, atan2(-f.basis.x.z, f.basis.x.x))
			for side: float in [-1.0, 1.0]:
				var base := f.origin + f.basis.z * side * 6.0
				mb.box(Vector3(2.0, tall, 2.0), Vector3(base.x, ground + tall * 0.5, base.z), flat, Color(0.3, 0.31, 0.36))
			mb.box(Vector3(2.4, 1.4, 17.0), Vector3(f.origin.x, f.origin.y - 2.7, f.origin.z), flat, Color(0.26, 0.27, 0.32))
			any = true
		s += 40.0
	if any:
		WorldMarks.put(host, mb, "Ring pillars", false)


func _in_tunnel(s: float) -> bool:
	var m := fposmod(s, RideCircuit.LAP)
	return (m > 496.0 and m < 804.0) or m > 2296.0


## Lamps over the open road, every 36 m, on alternating sides: two meshes for the whole lap.
func _ring_lamps() -> void:
	var mb := SatScrap.MB.new()
	var heads := SatScrap.MB.new()
	var s := 12.0
	var k := 0
	while s < RideCircuit.LAP:
		if not _in_tunnel(s):
			var f := circ.frame(s)
			var side := 1.0 if k % 2 == 0 else -1.0
			var base := f.origin + f.basis.z * side * (RideCircuit.HALF + 1.5)
			var b := Basis(f.basis.x, f.basis.y, f.basis.z)
			mb.box(Vector3(0.22, 8.4, 0.22), base + f.basis.y * 4.2, b, Color(0.3, 0.31, 0.36))
			mb.box(Vector3(0.18, 0.18, 4.0), base + f.basis.y * 8.3 - f.basis.z * side * 1.9, b, Color(0.3, 0.31, 0.36))
			heads.box(Vector3(1.3, 0.12, 0.6), base + f.basis.y * 8.16 - f.basis.z * side * 3.6, b, Color.WHITE)
		s += 36.0
		k += 1
	WorldMarks.put(host, mb, "Ring lamp posts", false)
	WorldMarks.lit(host, heads, "Ring lamp heads", Color(1.0, 0.86, 0.62), 3.2)


## A tunnel over a stretch of the ring: walls, a vaulted roof, a band of light each side, lights
## passing overhead, a portal at each end.
func _ring_tunnel(from: float, to: float, tint: Color) -> void:
	var h := RideCircuit.HALF + 0.75
	var wall := _plain(Color(0.2, 0.2, 0.23), 0.75)
	var roof := _plain(Color(0.11, 0.11, 0.13), 0.9)
	var s0 := from
	while s0 < to - 0.5:
		var s1 := minf(s0 + 150.0, to)
		for side: float in [-1.0, 1.0]:
			sweep([[side * h, 1.0], [side * (h + 0.1), 5.2]], s0, s1, wall, 5.0, "TunnelWall", side > 0.0)
			sweep([[side * (h - 0.04), 2.3], [side * (h - 0.04), 2.62]], s0, s1, _lit(tint, 2.6), 5.0, "TunnelBand", side > 0.0)
			sweep([[side * (h - 0.03), 1.25], [side * (h - 0.03), 1.75]], s0, s1, _plain(Color(0.78, 0.76, 0.7), 0.6), 5.0, "TunnelTile", side > 0.0)
		sweep([[-h - 0.1, 5.2], [-h * 0.72, 7.0], [-h * 0.3, 7.9], [h * 0.3, 7.9], [h * 0.72, 7.0], [h + 0.1, 5.2]], s0, s1, roof, 5.0, "TunnelRoof", false)
		s0 = s1
	var lights := SatScrap.MB.new()
	var ribs := SatScrap.MB.new()
	var s := from + 6.0
	while s < to - 2.0:
		var f := circ.frame(s)
		for side: float in [-1.0, 1.0]:
			lights.box(Vector3(3.2, 0.1, 0.7), f.origin + f.basis.y * 7.55 + f.basis.z * side * 3.6, f.basis, Color.WHITE)
		if int((s - from) / 12.0) % 3 == 0:
			ribs.box(Vector3(0.5, 0.5, h * 2.0 + 1.0), f.origin + f.basis.y * 5.3, f.basis, Color(0.3, 0.3, 0.34))
		s += 12.0
	WorldMarks.lit(host, lights, "Tunnel lights", tint.lerp(Color.WHITE, 0.55), 3.4)
	WorldMarks.put(host, ribs, "Tunnel ribs", false)
	# The mouths: a face of concrete round the opening, a strip of light over it.
	var mouth := SatScrap.MB.new()
	var glow := SatScrap.MB.new()
	for e in [from, to]:
		var f2 := circ.frame(float(e))
		for side2: float in [-1.0, 1.0]:
			mouth.box(Vector3(1.6, 12.0, 5.0), f2.origin + f2.basis.y * 6.0 + f2.basis.z * side2 * (h + 2.5), f2.basis, Color(0.36, 0.37, 0.41))
		mouth.box(Vector3(1.6, 4.4, h * 2.0 + 10.0), f2.origin + f2.basis.y * 10.2, f2.basis, Color(0.36, 0.37, 0.41))
		glow.box(Vector3(0.3, 0.4, h * 2.0 - 1.0), f2.origin + f2.basis.y * 8.3 + f2.basis.x * (0.9 if is_equal_approx(float(e), to) else -0.9), f2.basis, Color.WHITE)
	WorldMarks.put(host, mouth, "Tunnel mouths", false)
	WorldMarks.lit(host, glow, "Tunnel mouth light", tint, 3.6)


## The sea under everything, and a moon to ride toward.
func _ring_sea() -> void:
	var sea := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(5200, 5200)
	sea.mesh = pm
	var sm := StandardMaterial3D.new()
	sm.albedo_color = Color(0.016, 0.03, 0.06)
	sm.roughness = 0.12
	sm.metallic = 0.55
	sm.emission_enabled = true
	sm.emission = Color(0.02, 0.04, 0.09)
	sea.material_override = sm
	sea.position = Vector3(60, -13.0, 270)
	sea.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sea.name = "Sea"
	add_child(sea)
	_moon = MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(150, 150)
	_moon.mesh = qm
	var mm := StandardMaterial3D.new()
	mm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mm.albedo_texture = _puff()
	mm.albedo_color = Color(0.95, 0.96, 1.0, 0.95)
	mm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mm.disable_fog = true
	_moon.material_override = mm
	_moon.name = "Moon"
	add_child(_moon)


## A tower's face: floors of windows, some of them lit. One material for every tower.
func tower_mat(tint: Color, lit: Color, seed_n := 0.0) -> ShaderMaterial:
	if _tower_sh == null:
		_tower_sh = Shader.new()
		_tower_sh.code = """
shader_type spatial;
uniform vec3 wall : source_color = vec3(0.1, 0.11, 0.15);
uniform vec3 lit : source_color = vec3(1.0, 0.85, 0.6);
uniform float seed = 0.0;
varying vec3 wp;
varying vec3 wn;
float h(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233)) + seed) * 43758.5453); }
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz); }
void fragment() {
	float u = abs(wn.x) > abs(wn.z) ? wp.z : wp.x;
	vec2 cell = vec2(u / 3.2, wp.y / 3.6);
	vec2 f = fract(cell);
	float pane = step(0.14, f.x) * step(f.x, 0.86) * step(0.2, f.y) * step(f.y, 0.8) * step(abs(wn.y), 0.5);
	float fw = max(fwidth(cell.x), fwidth(cell.y));
	pane *= 1.0 - smoothstep(0.25, 0.7, fw);
	float on = step(0.62, h(floor(cell)));
	float warm = h(floor(cell) + 7.0);
	vec3 glass = mix(vec3(0.03, 0.04, 0.07), lit * mix(vec3(1.0), vec3(0.6, 0.85, 1.2), step(0.7, warm)), on);
	ALBEDO = mix(wall, glass * 0.4, pane);
	EMISSION = glass * pane * on * 1.5 + lit * 0.02 * (1.0 - smoothstep(0.25, 0.7, fw)) * 0.0;
	ROUGHNESS = mix(0.9, 0.2, pane);
}
"""
	var m := ShaderMaterial.new()
	m.shader = _tower_sh
	m.set_shader_parameter("wall", tint)
	m.set_shader_parameter("lit", lit)
	m.set_shader_parameter("seed", seed_n)
	return m


# ---------------------------------------------------------------- tyre marks

func _ring_marks() -> void:
	_marks = MultiMesh.new()
	_marks.transform_format = MultiMesh.TRANSFORM_3D
	_marks.use_colors = true
	var qm := QuadMesh.new()
	qm.size = Vector2(1.0, 0.24)
	qm.orientation = PlaneMesh.FACE_Y
	_marks.mesh = qm
	_marks.instance_count = 260
	_mark_age.resize(260)
	for i in 260:
		_marks.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ZERO), Vector3(0, -50, 0)))
		_marks.set_instance_color(i, Color(0, 0, 0, 0))
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = _marks
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.vertex_color_use_as_albedo = true
	m.albedo_color = Color(0.01, 0.01, 0.012, 1.0)
	mmi.material_override = m
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mmi.name = "TyreMarks"
	mmi.custom_aabb = AABB(Vector3(-700, -20, -200), Vector3(1500, 60, 1000))
	add_child(mmi)


## A piece of rubber left on the road under a sliding tyre, `len` meters long, pointing along `dir`.
func mark(at: Vector3, dir: Vector3, up: Vector3, length: float, strength: float) -> void:
	if _marks == null or length < 0.05:
		return
	var x := dir.normalized()
	var z := x.cross(up).normalized()
	_marks.set_instance_transform(_mark_i, Transform3D(Basis(x * length, up, z), at + up * 0.03))
	_marks.set_instance_color(_mark_i, Color(1, 1, 1, clampf(strength, 0.0, 1.0) * 0.6))
	_mark_i = (_mark_i + 1) % _marks.instance_count


# ---------------------------------------------------------------- runners on the ring

## Light at each wheel that turns with the speed: the models' wheels are part of their bodies and
## cannot turn, so the turning is drawn over them (streaks at a walk, a ring of light at speed).
func _wheel_discs(holder: Node3D, color: Color) -> void:
	if _wheel_sh == null:
		_wheel_sh = Shader.new()
		_wheel_sh.code = """
shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never;
uniform vec3 tint : source_color = vec3(0.4, 0.9, 1.0);
uniform float turn = 0.0;
uniform float blur = 0.0;
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float a = atan(p.y, p.x) + turn;
	float rim = smoothstep(0.12, 0.0, abs(r - 0.8));
	float spokes = pow(abs(sin(a * 2.5)), mix(10.0, 0.6, blur));
	float inner = smoothstep(0.85, 0.2, r) * smoothstep(0.1, 0.3, r) * 0.35;
	ALBEDO = tint;
	ALPHA = (rim * mix(spokes, 0.75, blur) + inner * spokes * (1.0 - blur * 0.6)) * 0.85;
}
"""
	var mats: Array = []
	for wx: float in [0.86, -0.84]:
		var m := ShaderMaterial.new()
		m.shader = _wheel_sh
		m.set_shader_parameter("tint", color.lerp(Color.WHITE, 0.25))
		for sz: float in [-1.0, 1.0]:
			var q := MeshInstance3D.new()
			var qm := QuadMesh.new()
			qm.size = Vector2(0.74, 0.74)
			q.mesh = qm
			q.material_override = m
			q.position = Vector3(wx, 0.36, sz * 0.13)
			q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			holder.add_child(q)
		mats.append(m)
	holder.set_meta("wheels", mats)
	holder.set_meta("turn", 0.0)


func add_rider(index: int, key: String, at: Vector3, color: Color, look := {}) -> RoamFigure:
	var fig := super.add_rider(index, key, at, color, look)
	_wheel_discs(_bikes[index][0], look.get("trail", color))
	_soft_trails(_bikes[index][0], look.get("trail", color), index)
	return fig


func replace_rider(index: int, key: String, color: Color, look := {}) -> RoamFigure:
	var fig := super.replace_rider(index, key, color, look)
	if index < _bikes.size():
		_wheel_discs(_bikes[index][0], look.get("trail", color))
		_soft_trails(_bikes[index][0], look.get("trail", color), index)
	return fig


## The trail of light behind a runner, as the ring shows it: two thin streaks off the tail and a
## faint wash on the road, each fading out along its length and soft at the edges. (The Turbo Duel's
## trail is seen from the side and far off; from the saddle the same slab of light filled the road.)
var _ring_trail_sh: Shader
var _flame_sh: Shader


func _soft_trails(holder: Node3D, color: Color, index: int) -> void:
	if _ring_trail_sh == null:
		_ring_trail_sh = Shader.new()
		_ring_trail_sh.code = """
shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never;
uniform vec3 tint : source_color = vec3(0.4, 0.9, 1.0);
uniform float gain = 1.0;
void fragment() {
	float along = UV.x;
	float across = 1.0 - abs(UV.y - 0.5) * 2.0;
	float core = pow(max(across, 0.0), 6.0);
	float soft = smoothstep(0.0, 0.7, across);
	float tail = pow(max(along, 0.0), 2.6) * (1.0 - smoothstep(0.93, 1.0, along));
	float flick = 0.9 + 0.1 * sin(TIME * 40.0 + UV.x * 30.0);
	ALBEDO = mix(tint, vec3(1.0), core * 0.45);
	ALPHA = tail * (0.07 * soft + 0.5 * core) * flick * gain;
}
"""
	holder.set_meta("glow", color)
	# The trails (and the boost's fire) hang from a node that stays LEVEL with the road: hung from the
	# runner itself they tipped into the asphalt with every wheelie and showed as a wedge of solid light.
	var level := Node3D.new()
	level.name = "Level"
	holder.add_child(level)
	holder.set_meta("level", level)
	for ch in holder.get_children():
		if ch is MeshInstance3D and _trails.has(ch):
			var m := ShaderMaterial.new()
			m.shader = _ring_trail_sh
			m.set_shader_parameter("tint", color)
			m.set_shader_parameter("gain", 0.7 if index == 0 else 0.9)
			(ch as MeshInstance3D).material_override = m
			if absf((ch as MeshInstance3D).rotation.x) > 0.1:
				(ch as MeshInstance3D).scale.z = 0.62        # the wash on the road: narrower than the tyre
			else:
				(ch as MeshInstance3D).scale.y = 0.6         # the streaks off the tail: thin
			holder.remove_child(ch)
			level.add_child(ch)


## The fire out of the back under a boost: `amount` 0 (none) to 1. A pointed flame, white at the pipe.
func boost_fx(i: int, amount: float) -> void:
	if i >= _bikes.size():
		return
	var h: Node3D = _bikes[i][0]
	var fl: Node3D = h.get_meta("flame") if h.has_meta("flame") else null
	if fl == null or not is_instance_valid(fl):
		if amount <= 0.01:
			return
		if _flame_sh == null:
			_flame_sh = Shader.new()
			_flame_sh.code = """
shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never;
uniform vec3 tint : source_color = vec3(0.4, 0.9, 1.0);
uniform float power = 1.0;
void fragment() {
	float along = 1.0 - UV.x;                       // 0 at the pipe, 1 at the tip
	float edge = abs(UV.y - 0.5) * 2.0;             // 0 down the middle, 1 at the side
	float width = pow(1.0 - along, 0.7) * 0.9;      // a point at the tip
	float body = smoothstep(width, width * 0.25, edge);
	float lick = 0.8 + 0.2 * sin(UV.x * 34.0 + TIME * 70.0) * sin(UV.x * 13.0 - TIME * 41.0);
	float heat = body * pow(1.0 - along, 1.5) * smoothstep(0.0, 0.06, along) * lick;
	ALBEDO = mix(tint, vec3(1.0, 0.97, 0.9), body * pow(1.0 - along, 2.0));
	ALPHA = heat * power * 0.8;
}
"""
		fl = Node3D.new()
		fl.position = Vector3(-0.95, 0.56, 0.0)
		var col: Color = h.get_meta("glow") if h.has_meta("glow") else Color(0.4, 0.9, 1.0)
		var m := ShaderMaterial.new()
		m.shader = _flame_sh
		m.set_shader_parameter("tint", col)
		for turn in 3:
			var q := MeshInstance3D.new()
			var qm := QuadMesh.new()
			qm.size = Vector2(1.7, 0.44)
			q.mesh = qm
			q.material_override = m
			q.position = Vector3(-0.85, 0.0, 0.0)
			q.rotation.x = turn * PI / 3.0
			q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			fl.add_child(q)
		fl.set_meta("mat", m)
		var lv: Node3D = h.get_meta("level") if h.has_meta("level") else h
		lv.add_child(fl)
		h.set_meta("flame", fl)
	fl.visible = amount > 0.01
	if fl.visible:
		(fl.get_meta("mat") as ShaderMaterial).set_shader_parameter("power", clampf(amount, 0.0, 1.0))
		fl.scale = Vector3(0.6 + 0.5 * amount + sin(_t * 47.0) * 0.06, 1.0, 1.0)


## Where a runner is and how it sits, from its RideBike: on the ring, pointed, leaned, nose up or down.
func place_bike(i: int, b: RideBike, delta: float) -> void:
	if i >= _bikes.size():
		return
	var h: Node3D = _bikes[i][0]
	var f := circ.frame(b.s)
	var shake := 0.0
	if b.stun > 0.0:
		shake = sin(_t * 34.0) * 0.16 * minf(1.0, b.stun)
	var bob := absf(sin(_t * 9.0 + float(_bikes[i][2]))) * 0.012
	var origin := f.origin + f.basis.z * b.d + f.basis.y * (b.y + bob)
	# The lean shown follows the pull it is really making (so a helped bend leans too).
	var want_lean := clampf(b.a_side / (RideBike.G_LAT * 1.05), -1.1, 1.1) * RideBike.LEAN_MAX
	if b.airborne():
		want_lean = b.lean * 0.6
	var shown: float = lerpf(float(h.get_meta("lean", 0.0)), want_lean, clampf(delta * 9.0, 0.0, 1.0))
	h.set_meta("lean", shown)
	var basis := f.basis * Basis(Vector3.UP, -(b.phi + b.beta * 1.25)) * Basis(Vector3.RIGHT, shown + shake) * Basis(Vector3.BACK, b.wheelie + b.pitch + clampf(b.vy * 0.02, -0.25, 0.3))
	h.global_transform = Transform3D(basis.orthonormalized(), origin)
	h.set_meta("v", b.v)
	if h.has_meta("level"):
		(h.get_meta("level") as Node3D).global_transform = Transform3D((f.basis * Basis(Vector3.UP, -(b.phi + b.beta * 1.25))).orthonormalized(), origin)
	# The wheels' light.
	if h.has_meta("wheels"):
		var turn: float = float(h.get_meta("turn")) + b.v * delta / 0.33
		h.set_meta("turn", fmod(turn, TAU * 40.0))
		for m in h.get_meta("wheels"):
			(m as ShaderMaterial).set_shader_parameter("turn", -turn)
			(m as ShaderMaterial).set_shader_parameter("blur", clampf((b.v - 6.0) / 22.0, 0.0, 1.0))
	# The rider: down on the tank at speed, and into the corner with the shoulders.
	var fg = h.get_meta("fig") if h.has_meta("fig") else null
	if fg is Node3D and is_instance_valid(fg):
		var fn := fg as Node3D
		var tk := float(h.get_meta("tuck", 0.0))
		# (0.95.0) A fitted rider bends at the back and leans with the shoulders, the hands still
		# on the grips and the feet on the pegs. (Riders far off keep the pose they had.)
		var tk_now := lerpf(float(fn.get_meta("tk_now", 0.0)), tk, clampf(delta * 6.0, 0.0, 1.0))
		var ln_now := lerpf(float(fn.get_meta("ln_now", 0.0)), shown, clampf(delta * 7.0, 0.0, 1.0))
		fn.set_meta("tk_now", tk_now)
		fn.set_meta("ln_now", ln_now)
		if fn is RoamFigure and (fn as RoamFigure).ride_move(tk_now, ln_now):
			return
		if not fn.has_meta("home"):
			fn.set_meta("home", fn.position)
		fn.rotation.x = lerpf(fn.rotation.x, TUCK_SIGN * tk * 0.2, clampf(delta * 6.0, 0.0, 1.0))
		fn.rotation.z = lerpf(fn.rotation.z, -shown * 0.28, clampf(delta * 7.0, 0.0, 1.0))
		var piv := Vector3(0, 0.95, 0) * fn.scale.x
		var home: Vector3 = fn.get_meta("home")
		fn.position = home + Basis.from_euler(Vector3(0, fn.rotation.y, 0)) * piv - Basis.from_euler(fn.rotation) * piv + Vector3(0, -0.04 * tk, shown * 0.16)


## Smoke off the rear tyre in a slide: pale, low, soon gone. And sparks the colour of the slide's
## charge (white, then blue, amber, violet as it builds).
func tyre_fx(i: int, smoke_on: bool, stage: int) -> void:
	if i >= _bikes.size():
		return
	var h: Node3D = _bikes[i][0]
	var sm = h.get_meta("tyre_smoke") if h.has_meta("tyre_smoke") else null
	if not (sm is CPUParticles3D and is_instance_valid(sm)):
		var p := CPUParticles3D.new()
		p.amount = 40
		p.lifetime = 0.75
		p.local_coords = false
		p.direction = Vector3(-0.4, 1, 0)
		p.spread = 35.0
		p.initial_velocity_min = 0.8
		p.initial_velocity_max = 2.4
		p.gravity = Vector3(0, 1.2, 0)
		p.scale_amount_min = 0.7
		p.scale_amount_max = 1.8
		var qm := QuadMesh.new()
		qm.size = Vector2(0.9, 0.9)
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		m.albedo_texture = _puff()
		m.albedo_color = Color(0.62, 0.64, 0.7, 0.24)        # (grey and thin: at 0.36 and near white each puff was a disc of light)
		m.vertex_color_use_as_albedo = true
		qm.material = m
		p.mesh = qm
		var ramp := Gradient.new()
		ramp.set_color(0, Color(1, 1, 1, 1))
		ramp.set_color(1, Color(1, 1, 1, 0))
		p.color_ramp = ramp
		p.position = Vector3(-0.84, 0.12, 0)
		p.emitting = false
		h.add_child(p)
		h.set_meta("tyre_smoke", p)
		sm = p
		var sp := CPUParticles3D.new()
		sp.amount = 30
		sp.lifetime = 0.35
		sp.local_coords = false
		sp.direction = Vector3(-1, 0.5, 0)
		sp.spread = 28.0
		sp.initial_velocity_min = 4.0
		sp.initial_velocity_max = 9.0
		sp.gravity = Vector3(0, -9.0, 0)
		var bm := BoxMesh.new()
		bm.size = Vector3(0.22, 0.03, 0.03)
		var gm := StandardMaterial3D.new()
		gm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		gm.vertex_color_use_as_albedo = true
		gm.albedo_color = Color.WHITE
		bm.material = gm
		sp.mesh = bm
		sp.position = Vector3(-0.84, 0.06, 0)
		sp.emitting = false
		h.add_child(sp)
		h.set_meta("tyre_sparks", sp)
	(sm as CPUParticles3D).emitting = smoke_on
	var sk: CPUParticles3D = h.get_meta("tyre_sparks")
	sk.emitting = stage > 0
	if stage > 0:
		# (1: sliding, not charged yet; then blue, amber, violet as the charge builds)
		sk.color = [Color.WHITE, Color(0.9, 0.9, 0.95), Color(0.5, 0.8, 1.0) * 2.0, Color(1.0, 0.7, 0.25) * 2.0, Color(0.85, 0.5, 1.0) * 2.2][clampi(stage, 0, 4)]
		sk.scale_amount_min = 0.55 if stage == 1 else 1.0
		sk.scale_amount_max = 0.7 if stage == 1 else 1.3


func place_rider(i: int, at: Vector3, lean := 0.0) -> void:
	pass      # (the ring places runners with place_bike)


func _process(delta: float) -> void:
	_t += delta
	_rival_engines(delta)
	for tr in _trails:
		if not is_instance_valid(tr):
			continue
		var hv := 0.0
		var par := (tr as Node3D).get_parent()
		if par != null and not par.has_meta("v"):
			par = par.get_parent()         # (under the runner's level node)
		if par != null and par.has_meta("v"):
			hv = float(par.get_meta("v"))
		var k: float = (0.25 + hv / 40.0) * trail_scale + sin(_t * 30.0) * 0.04
		tr.scale.x = k
		tr.position.x = float(tr.get_meta("front", -0.6)) - 8.0 * k
	if cam != null and _moon != null:
		_moon.global_position = cam.global_position + Vector3(-900.0, 420.0, 700.0)


func set_zone(z: String) -> void:
	zone = z


func set_weather(mood: String, rain: bool, at: Node3D = null) -> void:
	weather = {"mood": mood, "rain": rain}
	Sfx.weather("rain" if rain else "", -15.0)
	if road_mat != null:
		road_mat.set_shader_parameter("wet", 1.0 if rain else 0.25)
		var ref := Color(0.22, 0.16, 0.34)
		if mood == "night":
			ref = Color(0.1, 0.1, 0.2)
		elif mood == "dawn":
			ref = Color(0.5, 0.42, 0.4)
		road_mat.set_shader_parameter("sky_ref", ref)
	if is_instance_valid(_rain_node):
		_rain_node.queue_free()
	var detail := int(Settings.gfx.get("detail", 2))
	if rain and at != null and detail >= 1:
		_rain_node = _make_rain(320 if detail <= 1 else 700)
		at.add_child(_rain_node)
	if rain and detail >= 2:
		for i in _bikes.size():
			var sp := _make_spray()
			(_bikes[i][0] as Node3D).add_child(sp)
			_sprays.append(sp)


## (0.93.0) The other runners' engines: the same motor as yours (RideAudio's middle file), each a
## touch higher or lower so a pack is not one note, heard from where each one is.
func _rival_engines(delta: float) -> void:
	for i in _engines:
		var e: Array = _engines[i]
		var ap: AudioStreamPlayer3D = e[0]
		if not is_instance_valid(ap):
			continue
		if ap.stream == null:
			if not RideAudio.ready():
				continue
			var st: AudioStream = RideAudio.other_voice()
			if st == null:
				continue
			ap.stream = st
			ap.play(randf() * 2.0)
		e[2] = lerpf(float(e[2]), float(e[3]), clampf(delta * 3.0, 0.0, 1.0))
		ap.pitch_scale = RideAudio.other_pitch(float(e[2])) * (0.93 + 0.02 * float(int(i) % 8))
