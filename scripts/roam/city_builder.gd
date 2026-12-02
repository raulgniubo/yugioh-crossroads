class_name CityBuilder
extends Node3D
## Builds Domino City downtown: wet streets, tiled sidewalks, buildings with lit windows
## and shopfronts, neon, props, traffic, and three times of day.

const TODS := ["night", "sunset", "day"]
const TOD_LOOK := {
	"night": {"top": Color("050816"), "horizon": Color("2c2458"), "ground": Color("0c0a14"), "sun": Color("a9bcff"), "sun_e": 0.8, "sun_rot": Vector3(-48, 30, 0),
		"amb": 1.3, "fog": Color("1a1638"), "fog_d": 0.0036, "windows": 1.0, "lamps": 1.0, "neon": 1.0, "exposure": 1.25,
		"cloud": 0.34, "cloud_col": Color("5a5f8c"), "cloud_shade": Color("191a34"), "stars": 1.0, "shadow": 0.6, "lift": 0.1},
	"sunset": {"top": Color("27367a"), "horizon": Color("ffa063"), "ground": Color("3a2420"), "sun": Color("ffb47a"), "sun_e": 1.9, "sun_rot": Vector3(-15, -60, 0),
		"amb": 1.2, "fog": Color("c07a62"), "fog_d": 0.0028, "windows": 0.3, "lamps": 0.5, "neon": 0.7, "exposure": 1.12,
		"cloud": 0.48, "cloud_col": Color("ffc79a"), "cloud_shade": Color("7a4a66"), "stars": 0.0, "shadow": 0.72, "lift": 0.03},
	"day": {"top": Color("2f74d6"), "horizon": Color("b8dcf6"), "ground": Color("5a6070"), "sun": Color("fff0d2"), "sun_e": 2.1, "sun_rot": Vector3(-50, -35, 0),
		"amb": 1.2, "fog": Color("cfe2f2"), "fog_d": 0.0011, "windows": 0.06, "lamps": 0.0, "neon": 0.25, "exposure": 0.98,
		"cloud": 0.46, "cloud_col": Color("ffffff"), "cloud_shade": Color("9fb4d0"), "stars": 0.0, "shadow": 0.78, "lift": 0.0},
	"dawn": {"top": Color("31478f"), "horizon": Color("ffc3a0"), "ground": Color("3a3038"), "sun": Color("ffd6b0"), "sun_e": 1.5, "sun_rot": Vector3(-14, 118, 0),
		"amb": 1.2, "fog": Color("d6a892"), "fog_d": 0.0030, "windows": 0.35, "lamps": 0.5, "neon": 0.6, "exposure": 1.1,
		"cloud": 0.5, "cloud_col": Color("ffd9c0"), "cloud_shade": Color("7c6a8c"), "stars": 0.12, "shadow": 0.7, "lift": 0.04},
}
## What goes with a look besides the sky: how bright the water is, how much of the day the
## windows show, how wet the road looks.
const TOD_MORE := {"night": [0.4, 0.0, 1.0], "sunset": [0.8, 0.5, 1.0], "day": [1.0, 1.0, 0.45], "dawn": [0.8, 0.5, 0.8]}

var theme: Dictionary
var env: Environment
var sun: DirectionalLight3D
var sky_mat: ShaderMaterial
var tod := "night"
var cars: Array = []          # [node, lane_z or lane_x, dir, axis, speed]
var _window_mats: Array[ShaderMaterial] = []
var _lamp_lights: Array[OmniLight3D] = []
var _lamp_bulbs: Array[StandardMaterial3D] = []
var _neon: Array = []          # [Label3D, OmniLight3D, Color]
var _signals: Array = []       # traffic light lamps [[red, yellow, green] materials]
var _time := 0.0
var player: Node3D
var make_solid := true
var places: Array = []        # [kind, position, rotation] of benches, vending machines, fountains
var wide := false             # the full city: DominoPlus builds the outer walls


## (0.96.8, dev) --build-laps: each part of a city's build.
var _clap_t := 0

func _clap(what: String) -> void:
	if not ("--build-laps" in OS.get_cmdline_user_args()):
		return
	var now := Time.get_ticks_msec()
	if _clap_t == 0:
		_clap_t = now
	print("BUILDLAP   city %-18s %6d ms" % [what, now - _clap_t])
	_clap_t = now


func build(t: Dictionary, time_of_day: String) -> void:
	_clap("start")
	theme = t
	_build_env()
	_clap("build_env")
	_build_ground()
	_clap("build_ground")
	_build_buildings()
	_clap("build_buildings")
	_build_landmarks()
	_clap("build_landmarks")
	_build_street_furniture()
	_clap("build_street_furniture")
	_build_traffic()
	_clap("build_traffic")
	if wide:
		DominoPlus.build(self)
	else:
		_build_walls()
	apply_tod(time_of_day)


# ------------------------------------------------------------------ helpers

## A plain painted surface. Anything matte gets a fine grain laid over it in world space (so it
## never stretches, whatever the shape or size of the thing), which is what stops big walls and
## floors from reading as flat blocks of one color.
static var _grain: Texture2D
static var _grain_n: Texture2D


static func _grain_textures() -> void:
	if _grain != null:
		return
	var fn := FastNoiseLite.new()
	fn.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	fn.frequency = 0.016
	fn.fractal_octaves = 3
	fn.fractal_gain = 0.6
	var ramp := Gradient.new()
	ramp.set_color(0, Color(0.9, 0.9, 0.9))
	ramp.set_color(1, Color(1.0, 1.0, 1.0))
	var t := NoiseTexture2D.new()
	t.width = 256
	t.height = 256
	t.seamless = true
	t.generate_mipmaps = true
	t.noise = fn
	t.color_ramp = ramp
	_grain = t
	var fn2 := FastNoiseLite.new()
	fn2.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	fn2.frequency = 0.03
	fn2.fractal_octaves = 3
	var nt := NoiseTexture2D.new()
	nt.width = 256
	nt.height = 256
	nt.seamless = true
	nt.generate_mipmaps = true
	nt.as_normal_map = true
	nt.bump_strength = 2.0
	nt.noise = fn2
	_grain_n = nt


func mat(c: Color, rough := 0.85, metal := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	m.metallic = metal
	if rough >= 0.6 and metal < 0.3:
		_grain_textures()
		m.albedo_texture = _grain
		m.normal_enabled = true
		m.normal_texture = _grain_n
		m.normal_scale = 0.22
		m.uv1_triplanar = true
		m.uv1_world_triplanar = true
		m.uv1_scale = Vector3(0.42, 0.42, 0.42)
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return m


## A real surface: planks, roof tiles, rock, sand, brick, plaster, paving or concrete. The pattern
## is worked out from where each point is in the world, with relief the sun picks out, so it
## lines up across neighbouring blocks and never stretches.
const SURF := {"plaster": 0, "wood": 1, "roof": 2, "rock": 3, "sand": 4, "brick": 5, "paving": 6, "concrete": 7, "bark": 8}
static var _surf_shader: Shader


func surf(kind: String, c: Color, tile := 1.0) -> ShaderMaterial:
	if _surf_shader == null:
		_surf_shader = Shader.new()
		_surf_shader.code = """
shader_type spatial;
uniform vec3 base : source_color = vec3(0.7);
uniform int kind = 0;
uniform float tile = 1.0;
varying vec3 wp;
varying vec3 wn;
// (Whole-number hashes: the old sine one gave a different answer for the same corner depending on
// which neighbour asked, on Apple graphics chips, and the clouds and ground came out in hard squares.)
float h1(vec2 p) { uvec2 q = uvec2(ivec2(floor(p + 0.5))) * uvec2(1597334673u, 3812015801u); uint n = (q.x ^ q.y) * 1597334673u; return float(n >> 8u) * (1.0 / 16777216.0); }
float n2(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h1(i), h1(i + vec2(1.0, 0.0)), f.x), mix(h1(i + vec2(0.0, 1.0)), h1(i + vec2(1.0, 1.0)), f.x), f.y);
}
float h3(vec3 p) { uvec3 q = uvec3(ivec3(floor(p + 0.5))) * uvec3(1597334673u, 3812015801u, 2798796415u); uint n = (q.x ^ q.y ^ q.z) * 1597334673u; return float(n >> 8u) * (1.0 / 16777216.0); }
float n3(vec3 p) {
	vec3 i = floor(p); vec3 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	float a = mix(mix(h3(i), h3(i + vec3(1.0, 0.0, 0.0)), f.x), mix(h3(i + vec3(0.0, 1.0, 0.0)), h3(i + vec3(1.0, 1.0, 0.0)), f.x), f.y);
	float b = mix(mix(h3(i + vec3(0.0, 0.0, 1.0)), h3(i + vec3(1.0, 0.0, 1.0)), f.x), mix(h3(i + vec3(0.0, 1.0, 1.0)), h3(i + vec3(1.0, 1.0, 1.0)), f.x), f.y);
	return mix(a, b, f.z);
}
#ifdef PHONE
float fbm3(vec3 p) { return n3(p * 1.4); }
#else
float fbm3(vec3 p) { return n3(p) * 0.5 + n3(p * 2.1) * 0.3 + n3(p * 4.3) * 0.2; }
#endif
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}
void fragment() {
	// Flat-face mapping: floors and roofs from above, walls from the side they face.
	vec3 an = abs(wn);
	vec2 uv = (an.y > 0.55) ? wp.xz : ((an.x > an.z) ? vec2(wp.z, wp.y) : vec2(wp.x, wp.y));
	uv /= tile;
	vec3 col = base;
	float hgt = 0.0;
	float rough = 0.85;
	// Size of one pixel on the surface, and the size of the pattern drawn on it. Once the
	// pattern is smaller than a few pixels it is faded to its average, so nothing shimmers.
	float fw = max(length(fwidth(wp)), 0.0001);
	float period = 0.2;
	float grain = mix(0.5, fbm3(wp * 6.0), 1.0 - smoothstep(0.03, 0.1, fw));
	if (kind == 1) {
		// Planks: long boards with a gap between, a little grain along each one.
		vec2 g = vec2(uv.x * 0.45, uv.y * 4.2);
		if (an.y > 0.55) { g = vec2(uv.y * 0.45, uv.x * 4.2); }
		float row = floor(g.y);
		g.x += h1(vec2(row, 3.0)) * 7.0;
		vec2 f = fract(g);
		float gap = smoothstep(0.0, 0.07, f.y) * smoothstep(1.0, 0.93, f.y) * smoothstep(0.0, 0.012, f.x) * smoothstep(1.0, 0.988, f.x);
		float streak = n2(vec2(g.x * 3.0, g.y * 26.0));
		col *= 0.8 + 0.3 * h1(vec2(row, floor(g.x))) ;
		col *= 0.88 + streak * 0.2;
		col *= mix(0.45, 1.0, gap);
		hgt = gap * 0.6 + streak * 0.12;
		rough = 0.78;
		period = 0.24 * tile;
	} else if (kind == 2) {
		// Roof tiles: overlapping rows, each tile rounded at the bottom.
		vec2 g = uv * vec2(2.6, 3.4);
		float row = floor(g.y);
		g.x += mod(row, 2.0) * 0.5;
		vec2 f = fract(g);
		float edge = smoothstep(0.0, 0.08, f.x) * smoothstep(1.0, 0.92, f.x);
		float lip = smoothstep(0.0, 0.22, f.y);
		col *= 0.78 + 0.32 * h1(vec2(floor(g.x), row));
		col *= mix(0.55, 1.0, lip) * mix(0.7, 1.0, edge);
		hgt = (1.0 - f.y) * 0.8 * edge;
		rough = 0.7;
		period = 0.3 * tile;
	} else if (kind == 3) {
		// Rock: broken strata, cracks and lighter weathered patches.
		float strata = n2(vec2(wp.y * 1.3 + fbm3(wp * 0.35) * 3.0, 0.0));
		float crack = smoothstep(0.42, 0.5, abs(fbm3(wp * 0.9) - 0.5) * 2.0 + 0.3);
		float big = fbm3(wp * 0.16);
		col *= 0.86 + strata * 0.16 + big * 0.14;
		col = mix(col * 0.8, col, crack);
		col *= 0.95 + grain * 0.1;
		// A little moss on the flat tops only.
		col = mix(col, vec3(0.22, 0.34, 0.14) * (0.8 + grain * 0.4), smoothstep(0.84, 0.95, wn.y) * smoothstep(0.4, 0.7, big + grain * 0.3) * 0.8);
		hgt = strata * 0.5 + crack * 0.5 + grain * 0.3;
		rough = 0.95;
		period = 1.2;
	} else if (kind == 4) {
		// Sand: wind ripples, damp darker patches and a sparkle of shell grit.
		float rip = sin((wp.x * 0.8 + wp.z * 2.6) + n2(wp.xz * 0.6) * 5.0);
		float damp = fbm3(wp * 0.12);
		col *= 0.9 + rip * 0.035 + damp * 0.14;
		col *= 0.94 + n2(wp.xz * 40.0) * 0.1;
		col += vec3(0.25) * step(0.992, h1(floor(wp.xz * 22.0)));
		hgt = rip * 0.25 + n2(wp.xz * 18.0) * 0.2;
		rough = 0.96;
		period = 0.35;
	} else if (kind == 5) {
		// Brick: staggered courses with mortar lines.
		vec2 g = uv * vec2(3.6, 9.0);
		float row = floor(g.y);
		g.x += mod(row, 2.0) * 0.5;
		vec2 f = fract(g);
		float mortar = smoothstep(0.0, 0.05, f.x) * smoothstep(1.0, 0.95, f.x) * smoothstep(0.0, 0.11, f.y) * smoothstep(1.0, 0.89, f.y);
		col *= 0.8 + 0.34 * h1(vec2(floor(g.x), row));
		col = mix(vec3(0.72, 0.7, 0.66) * 0.8, col, mortar);
		col *= 0.92 + grain * 0.16;
		hgt = mortar * 0.7 + grain * 0.15;
		rough = 0.88;
		period = 0.11 * tile;
	} else if (kind == 6) {
		// Paving: stone slabs of two sizes, worn edges, the odd darker stone.
		vec2 g = uv * 1.0;
		float row = floor(g.y);
		g.x = g.x * 0.62 + mod(row, 2.0) * 0.5 + h1(vec2(row, 9.0)) * 0.3;
		vec2 f = fract(g);
		float joint = smoothstep(0.0, 0.035, f.x) * smoothstep(1.0, 0.965, f.x) * smoothstep(0.0, 0.05, f.y) * smoothstep(1.0, 0.95, f.y);
		float tone = h1(vec2(floor(g.x), row));
		col *= 0.86 + 0.2 * tone;
		col *= 0.92 + fbm3(wp * 2.2) * 0.16;
		col = mix(col * 0.5, col, joint);
		hgt = joint * 0.7 + grain * 0.1;
		rough = mix(0.92, 0.78, joint);
		period = 1.0 * tile;
	} else if (kind == 7) {
		// Concrete: cast panels with seams, stains running down from the top.
		vec2 f = fract(uv * vec2(0.25, 0.33));
		float seam = smoothstep(0.0, 0.01, f.x) * smoothstep(1.0, 0.99, f.x) * smoothstep(0.0, 0.014, f.y) * smoothstep(1.0, 0.986, f.y);
		float stain = n2(vec2(uv.x * 1.6, uv.y * 0.12)) * n2(uv * 0.4);
		col *= 0.9 + grain * 0.16 - stain * 0.16;
		col = mix(col * 0.6, col, seam);
		hgt = seam * 0.5 + grain * 0.2;
		rough = 0.9;
		period = 3.0 * tile;
	} else if (kind == 8) {
		// Bark: deep ridges running up the trunk.
		float ridge = n2(vec2(atan(wn.x, wn.z) * 7.0 + wp.y * 0.6, wp.y * 2.2));
		col *= 0.6 + ridge * 0.7;
		hgt = ridge;
		rough = 0.95;
		period = 0.4;
	} else {
		// Plaster: soft blotches, fine grain, a little weathering near the ground.
		float blotch = fbm3(wp * 0.5);
		col *= 0.92 + blotch * 0.12 + grain * 0.06;
		hgt = grain * 0.35 + blotch * 0.2;
		rough = 0.9;
	}
	float keep = 1.0 - smoothstep(period * 0.1, period * 0.42, fw);
	col = mix(base * 0.92, col, keep);
	hgt *= keep;
	ALBEDO = col;
	ROUGHNESS = rough;
	SPECULAR = 0.3;
#ifndef PHONE
	// Relief without needing UVs: tilt the normal by how the height changes across the screen.
	vec3 dpx = dFdx(VERTEX);
	vec3 dpy = dFdy(VERTEX);
	float dhx = dFdx(hgt);
	float dhy = dFdy(hgt);
	vec3 r1 = cross(dpy, NORMAL);
	vec3 r2 = cross(NORMAL, dpx);
	float det = dot(dpx, r1);
	vec3 grad = sign(det) * (dhx * r1 + dhy * r2);
	float fade = clamp(1.0 - length(VERTEX) / 60.0, 0.0, 1.0);
	NORMAL = normalize(abs(det) * NORMAL - 0.035 * fade * grad);
#endif
}
"""
		if Settings.device_lite():
			# (0.97.0) A phone or tablet on Very Low, Low or Medium: the same surfaces with one layer
			# of grain instead of three and no relief (this shader covers most of a world, and on a
			# phone every pixel of it counts).
			_surf_shader.code = _surf_shader.code.replace("shader_type spatial;\n", "shader_type spatial;\n#define PHONE\n")
	var m := ShaderMaterial.new()
	m.shader = _surf_shader
	m.set_shader_parameter("base", c)
	m.set_shader_parameter("kind", int(SURF.get(kind, 0)))
	m.set_shader_parameter("tile", tile)
	return m


func glow_mat(c: Color, energy := 2.0) -> StandardMaterial3D:
	var m := mat(c, 0.4)
	m.emission_enabled = true
	m.emission = c
	m.emission_energy_multiplier = energy
	return m


## Flat things lying on the ground (paths, plazas, painted lines, rugs) are often laid one over
## another. Two tops at the same height flicker, so each new one is lifted clear of whatever
## flat thing is already under it. `no_grass` is where the ground is covered.
var no_grass: Array[Rect2] = []
var _flats := {}                 # grid cell -> [[Rect2, top height]]
const FLAT_GAP := 0.007


func _settle_flat(size: Vector3, pos: Vector3) -> Vector3:
	var r := Rect2(pos.x - size.x / 2.0, pos.z - size.z / 2.0, size.x, size.z)
	var top := pos.y + size.y / 2.0
	var c0 := Vector2i(floori(r.position.x / 24.0), floori(r.position.y / 24.0))
	var c1 := Vector2i(floori(r.end.x / 24.0), floori(r.end.y / 24.0))
	var cells: Array[Vector2i] = []
	if (c1.x - c0.x + 1) * (c1.y - c0.y + 1) > 64:
		cells.append(Vector2i(99999, 99999))      # huge slabs (the whole road) live in one shared list
	else:
		for cx in range(c0.x, c1.x + 1):
			for cz in range(c0.y, c1.y + 1):
				cells.append(Vector2i(cx, cz))
	var look: Array[Vector2i] = cells.duplicate()
	if not look.has(Vector2i(99999, 99999)):
		look.append(Vector2i(99999, 99999))
	var start := top
	for _pass in 6:
		var moved := false
		for cell in look:
			for e in _flats.get(cell, []):
				var other_top: float = e[1]
				if absf(other_top - top) < FLAT_GAP - 0.0002 and top >= other_top - 0.0005 and (e[0] as Rect2).intersects(r):
					top = other_top + FLAT_GAP
					moved = true
		if not moved:
			break
	var lift := top - start
	for cell in cells:
		if not _flats.has(cell):
			_flats[cell] = []
		(_flats[cell] as Array).append([r, top])
	if top < 0.6 and top > -0.2 and size.x * size.z >= 1.5:
		no_grass.append(r)
	return pos + Vector3(0, lift, 0)


## How high the low paving is at a spot (sidewalks, plazas, steps of a few cm): the tallest
## flat slab under it up to knee height, 0 on the road. People stand on it rather than in it
## (the paving has no collider, the walking floor is the road level).
func walk_top(x: float, z: float, from_y := 0.0) -> float:
	var p := Vector2(x, z)
	var best := from_y
	for cell in [Vector2i(floori(x / 24.0), floori(z / 24.0)), Vector2i(99999, 99999)]:
		for e in _flats.get(cell, []):
			var t: float = e[1]
			# Only slabs a little above where you stand (a sidewalk, a pier's planks over its
			# frame): anything higher is a thing you are beside, not on.
			if t > best and t <= from_y + 0.45 and t >= from_y + 0.03 and (e[0] as Rect2).has_point(p):
				best = t
	return best


## While this is on (rooms being furnished), every furniture-sized box is built with its edges
## and corners eased off, so a bed, a counter or a shelf no longer looks cut out of a block.
var soft_edges := false
## Low detail keeps plain boxes: twelve triangles each instead of a hundred or three.
var _soft_ok := int(Settings.gfx.get("detail", 2)) >= 1 and not ("--no-soft" in OS.get_cmdline_user_args())


## Does this box get soft edges? Furniture and fittings do. Walls, floors and ceilings (long),
## rugs, mats, panes and posters (thin) and anything showing a picture mapped by its own
## corners stay sharp.
func _softens(size: Vector3, m: Material) -> bool:
	var least := minf(size.x, minf(size.y, size.z))
	var most := maxf(size.x, maxf(size.y, size.z))
	if least < 0.045 or most > 6.5:
		return false
	if m is BaseMaterial3D:
		var bm := m as BaseMaterial3D
		if bm.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
			return false
		if bm.albedo_texture != null and not bm.uv1_triplanar:
			return false
	return true


func box(size: Vector3, pos: Vector3, m: Material, solid := true, parent: Node3D = null) -> MeshInstance3D:
	Router.pulse()      # (keeps the loading card moving while a world is built)
	var mi := MeshInstance3D.new()
	if soft_edges and _soft_ok and _softens(size, m):
		var least := minf(size.x, minf(size.y, size.z))
		mi.mesh = soft_box_mesh(size, clampf(least * 0.3, 0.012, 0.06))
		mi.set_meta("boxy", true)      # still a box to the no-flicker pass
	else:
		var bm := BoxMesh.new()
		bm.size = size
		mi.mesh = bm
	mi.material_override = m
	var at := pos
	if parent == null and size.y <= 0.35 and size.x * size.z >= 0.25:
		at = _settle_flat(size, pos)
	mi.position = at
	(parent if parent else self).add_child(mi)
	if solid and make_solid:
		var body := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = size
		cs.shape = sh
		body.add_child(cs)
		body.position = pos
		add_child(body)
	return mi


static var _round_boxes := {}


## A box with its four upright edges rounded off (and smooth shading round the bend), for the
## things that read as "made of boxes" when their corners are knife sharp: planters, crates,
## counters, kiosks. One mesh per size, shared by every copy.
static func round_box_mesh(size: Vector3, r: float, segs := 5) -> ArrayMesh:
	r = clampf(r, 0.005, minf(size.x, size.z) * 0.5 - 0.001)
	var key := "%.3f/%.3f/%.3f/%.3f/%d" % [size.x, size.y, size.z, r, segs]
	if _round_boxes.has(key):
		return _round_boxes[key]
	var hx := size.x * 0.5
	var hz := size.z * 0.5
	var hy := size.y * 0.5
	var ring: Array = []         # [point (x, z), outward direction]
	var centres := [Vector2(hx - r, hz - r), Vector2(-hx + r, hz - r), Vector2(-hx + r, -hz + r), Vector2(hx - r, -hz + r)]
	for ci in 4:
		for k in segs + 1:
			var a := (ci + k / float(segs)) * PI * 0.5
			var d := Vector2(cos(a), sin(a))
			ring.append([(centres[ci] as Vector2) + d * r, d])
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := ring.size()
	for i in n:
		var a0: Array = ring[i]
		var a1: Array = ring[(i + 1) % n]
		var p0: Vector2 = a0[0]
		var p1: Vector2 = a1[0]
		var n0 := Vector3((a0[1] as Vector2).x, 0, (a0[1] as Vector2).y)
		var n1 := Vector3((a1[1] as Vector2).x, 0, (a1[1] as Vector2).y)
		var quad := [[Vector3(p0.x, -hy, p0.y), n0], [Vector3(p1.x, -hy, p1.y), n1], [Vector3(p1.x, hy, p1.y), n1], [Vector3(p0.x, hy, p0.y), n0]]
		for idx in [0, 2, 1, 0, 3, 2]:
			st.set_normal(quad[idx][1])
			st.add_vertex(quad[idx][0])
		# Lid and bottom: a fan from the middle.
		for cap: float in [1.0, -1.0]:
			var tri := [Vector3(0, hy * cap, 0), Vector3(p0.x, hy * cap, p0.y), Vector3(p1.x, hy * cap, p1.y)]
			for idx2 in ([0, 2, 1] if cap > 0.0 else [0, 1, 2]):
				st.set_normal(Vector3(0, cap, 0))
				st.add_vertex(tri[idx2])
	var mesh := st.commit()
	_round_boxes[key] = mesh
	return mesh


static var _soft_boxes := {}


## A box with all twelve edges and eight corners eased off by `r`, smooth round the bend. Each
## face is a grid whose outer rows are pulled in onto the rounding. One mesh per size, shared.
static func soft_box_mesh(size: Vector3, r: float, segs := -1) -> ArrayMesh:
	r = clampf(r, 0.004, minf(size.x, minf(size.y, size.z)) * 0.5 - 0.001)
	if segs < 0:
		segs = 2 if r >= 0.03 else 1
	var key := "%.3f/%.3f/%.3f/%.3f/%d" % [size.x, size.y, size.z, r, segs]
	if _soft_boxes.has(key):
		return _soft_boxes[key]
	var h := size * 0.5
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Along one side of a face: the straight part between the two bends, and `segs` steps over
	# each bend (a face covers the first 45 degrees of a bend; its neighbour covers the rest).
	var steps := func(half: float) -> Array:
		var out: Array = []
		for k in range(segs, -1, -1):
			out.append(-(half - r) - r * tan(PI * 0.25 * k / float(segs)))
		for k in range(0, segs + 1):
			out.append((half - r) + r * tan(PI * 0.25 * k / float(segs)))
		return out
	var inner := h - Vector3(r, r, r)
	for ax in 3:
		var a := (ax + 1) % 3
		var b := (ax + 2) % 3
		var ua: Array = steps.call(h[a])
		var ub: Array = steps.call(h[b])
		for sgn: float in [1.0, -1.0]:
			var pts: Array = []          # [row][col] -> [vertex, normal]
			for i in ua.size():
				var row: Array = []
				for j in ub.size():
					var p := Vector3.ZERO
					p[ax] = h[ax] * sgn
					p[a] = float(ua[i])
					p[b] = float(ub[j])
					var core := Vector3(clampf(p.x, -inner.x, inner.x), clampf(p.y, -inner.y, inner.y), clampf(p.z, -inner.z, inner.z))
					var n := (p - core).normalized()
					row.append([core + n * r, n])
				pts.append(row)
			for i in ua.size() - 1:
				for j in ub.size() - 1:
					var quad := [pts[i][j], pts[i + 1][j], pts[i + 1][j + 1], pts[i][j + 1]]
					for idx in ([0, 1, 2, 0, 2, 3] if sgn < 0.0 else [0, 2, 1, 0, 3, 2]):
						st.set_normal(quad[idx][1])
						st.add_vertex(quad[idx][0])
	st.index()
	var mesh := st.commit()
	_soft_boxes[key] = mesh
	return mesh


func round_box(size: Vector3, pos: Vector3, m: Material, r := 0.08, parent: Node3D = null) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = round_box_mesh(size, r)
	mi.material_override = m
	mi.position = pos
	(parent if parent else self).add_child(mi)
	return mi


func cyl(r_top: float, r_bottom: float, h: float, pos: Vector3, m: Material, parent: Node3D = null, segs := 16) -> MeshInstance3D:
	Router.pulse()      # (keeps the loading card moving while a world is built)
	var mi := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = r_top
	c.bottom_radius = r_bottom
	c.height = h
	c.radial_segments = segs
	mi.mesh = c
	mi.material_override = m
	mi.position = pos
	(parent if parent else self).add_child(mi)
	if parent == null and h <= 0.5 and r_top >= 1.5 and pos.y < 0.6 and pos.y > -0.2 and r_top < 30.0:
		no_grass.append(Rect2(pos.x - r_top * 0.86, pos.z - r_top * 0.86, r_top * 1.72, r_top * 1.72))
	return mi


## Open water around an island: turquoise shallows fading to deep blue, small waves that catch
## the sun, and lines of foam rolling up the beach. `shore` is how far from `center` the
## waterline is.
func water_material(shore: float, center := Vector2.ZERO) -> ShaderMaterial:
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
uniform float shore = 79.0;
uniform vec2 center = vec2(0.0);
uniform vec3 deep : source_color = vec3(0.03, 0.2, 0.42);
uniform vec3 shallow : source_color = vec3(0.16, 0.62, 0.68);
uniform float lum = 1.0;
varying vec3 wp;
float h1(vec2 p) { uvec2 q = uvec2(ivec2(floor(p + 0.5))) * uvec2(1597334673u, 3812015801u); uint n = (q.x ^ q.y) * 1597334673u; return float(n >> 8u) * (1.0 / 16777216.0); }
float n2(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h1(i), h1(i + vec2(1.0, 0.0)), f.x), mix(h1(i + vec2(0.0, 1.0)), h1(i + vec2(1.0, 1.0)), f.x), f.y);
}
float waves(vec2 p, float t) {
	return n2(p * 0.45 + vec2(t * 0.22, t * 0.1)) * 0.55 + n2(p * 1.3 - vec2(t * 0.25, -t * 0.3)) * 0.3 + n2(p * 3.4 + vec2(-t * 0.4, t * 0.5)) * 0.15;
}
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 p = wp.xz;
	float t = TIME;
	float d = length(p - center) - shore;
	float w = waves(p, t);
	float e = 0.35;
	float wx = waves(p + vec2(e, 0.0), t) - w;
	float wz = waves(p + vec2(0.0, e), t) - w;
	float near = clamp(1.0 - length(VERTEX) / 140.0, 0.0, 1.0);
	NORMAL_MAP = vec3(0.5 - wx * 2.2 * near, 0.5 - wz * 2.2 * near, 1.0);
	vec3 col = mix(shallow, deep, smoothstep(-2.0, 38.0, d));
	col *= 0.9 + w * 0.22;
	// Foam: a ragged white edge at the waterline and a few lines rolling in behind it.
	float rag = n2(p * 0.9 + vec2(t * 0.15, 0.0)) * 1.6;
	float edge = 1.0 - smoothstep(0.0, 1.5, d + rag - sin(t * 0.8) * 0.5);
	float roll = smoothstep(0.82, 1.0, sin(d * 1.15 - t * 0.9 + rag * 2.0)) * (1.0 - smoothstep(1.0, 11.0, d));
	float foam = clamp(edge + roll * (0.4 + 0.6 * n2(p * 2.5 + t * 0.3)), 0.0, 1.0);
	col = mix(col, vec3(0.96, 0.99, 1.0), foam * 0.9);
	ALBEDO = col * lum;
	ROUGHNESS = mix(0.07, 0.6, foam);
	METALLIC = 0.15;
	SPECULAR = 0.8;
}
"""
	var m := ShaderMaterial.new()
	m.shader = sh
	m.set_shader_parameter("shore", shore)
	m.set_shader_parameter("center", center)
	_water_mats.append(m)
	return m


func solid_cyl(r: float, h: float, pos: Vector3) -> void:
	if not make_solid:
		return
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var sh := CylinderShape3D.new()
	sh.radius = r
	sh.height = h
	cs.shape = sh
	body.add_child(cs)
	body.position = pos
	body.collision_layer = 2
	add_child(body)


# ------------------------------------------------------------------ real models

const MODELS := "res://assets/models/city/%s.glb"
static var _model_cache := {}


## (0.96.5) On a phone the models of the place you left are let go when you go somewhere else
## (a computer keeps them, so coming back is quick: it has the memory for it).
static func forget_models() -> void:
	_model_cache.clear()
	# (0.97.3) And the dropped-in buildings (Crossroads Data/places): the Academy's main building
	# stayed in memory in every world after it, pictures and all.
	for src in _own_places.values():
		if src != null and is_instance_valid(src) and (src as Node).get_parent() == null:
			(src as Node).free()
	_own_places.clear()
## (0.89.0) The models a place used the last time you were there start being read on other threads
## the moment it begins to load, so the loading card does not stop for each of them (each was a
## tenth of a second or more with the card standing still). The list is written when the place is
## built: the first visit ever is as before.
static var _wanted := {}       # name -> a read on another thread has been asked for
static var used_now := {}      # the models this build has used


static func read_ahead(district: String) -> int:
	used_now = {}
	var f := FileAccess.open(Saves.u("props_%s.txt" % district), FileAccess.READ)
	if f == null:
		return 0
	var n := 0
	for nm in f.get_as_text().split("\n", false):
		var path := MODELS % nm
		if not _model_cache.has(nm) and not _wanted.has(nm) and own_place(nm) == "" and ResourceLoader.exists(path):
			TexFit.before(path)
			if ResourceLoader.load_threaded_request(path) == OK:
				_wanted[nm] = true
				n += 1
	return n


## (0.94.0) The start of the game builds five worlds one after another (the city behind the menu
## and the four of the opening). Their models start being read on other threads before the first
## of them is built: each one read in the middle of a build was a tenth of a second with the start
## card standing still. Every model the districts used last time; all of them when nothing is known.
static func read_ahead_start(districts: Array) -> int:
	used_now = {}
	var names := {}
	# What the start itself used last time; failing that, what those districts used when visited.
	# (Not "every model there is": that is 200 MB read to use a quarter of it.)
	var f0 := FileAccess.open(Saves.u("props_start.txt"), FileAccess.READ)
	var listed: PackedStringArray = f0.get_as_text().split("\n", false) if f0 != null else PackedStringArray()
	if f0 != null and districts.is_empty() and listed.size() > 70:
		# (0.96.6) A phone whose last start still built the opening's worlds: that list is four
		# worlds long and none of it is wanted any more. The menu reads what it needs as it goes,
		# and the list is written again, short, when the start is over.
		return 0
	if f0 != null:
		for nm in listed:
			names[nm] = true
	else:
		for d in districts:
			var f := FileAccess.open(Saves.u("props_%s.txt" % str(d)), FileAccess.READ)
			if f != null:
				for nm in f.get_as_text().split("\n", false):
					names[nm] = true
	var n := 0
	for nm in names:
		var path := MODELS % nm
		if not _model_cache.has(nm) and not _wanted.has(nm) and own_place(nm) == "" and ResourceLoader.exists(path):
			TexFit.before(path)
			if ResourceLoader.load_threaded_request(path) == OK:
				_wanted[nm] = true
				n += 1
	# (and the runners on show in New Domino: read with a plain load() in the middle of its build)
	for path in (START_ALSO if not districts.is_empty() else []):
		if ResourceLoader.exists(path) and not ResourceLoader.has_cached(path):
			TexFit.before(path)
			if ResourceLoader.load_threaded_request(path) == OK:
				_also.append(path)
	return n


const START_ALSO := ["res://assets/models/vehicles/runner_a.glb", "res://assets/models/vehicles/runner_b.glb",
	"res://assets/models/people/duelist_m2.glb"]      # (the last one lends its motions to every face made at the start)
static var _also: Array = []


## The start is over: what it used is written down for the next one, and what was read and not
## used is let go.
static func start_done() -> void:
	for path in _also:
		ResourceLoader.load_threaded_get(path)      # (handed over: a read nobody collects is kept for ever)
	_also.clear()
	for nm in _wanted.keys():
		if ResourceLoader.load_threaded_get_status(MODELS % nm) == ResourceLoader.THREAD_LOAD_LOADED:
			ResourceLoader.load_threaded_get(MODELS % nm)
			_wanted.erase(nm)
	if used_now.is_empty():
		return
	var names: Array = used_now.keys()
	names.sort()
	var f := FileAccess.open(Saves.u("props_start.txt"), FileAccess.WRITE)
	if f != null:
		f.store_string("\n".join(names))


static func remember(district: String) -> void:
	# (what was read ahead and not used this time is let go)
	for nm in _wanted.keys():
		if ResourceLoader.load_threaded_get_status(MODELS % nm) == ResourceLoader.THREAD_LOAD_LOADED:
			ResourceLoader.load_threaded_get(MODELS % nm)
			_wanted.erase(nm)
	if used_now.is_empty():
		return
	var names: Array = used_now.keys()
	names.sort()
	var text := "\n".join(PackedStringArray(names))
	var old := FileAccess.get_file_as_string(Saves.u("props_%s.txt" % district)) if FileAccess.file_exists(Saves.u("props_%s.txt" % district)) else ""
	if old == text:
		return
	var f := FileAccess.open(Saves.u("props_%s.txt" % district), FileAccess.WRITE)
	if f:
		f.store_string(text)
		f.close()


func has_model(name: String) -> bool:
	return ResourceLoader.exists(MODELS % name) or own_place(name) != ""


## Your own building or prop: <card folder>/places/<name>.glb replaces the game's model of the
## same name (card_shop, corp_tower, duel_table, ...). It is fitted to the same spot and size.
static var _own_places := {}


static func own_place(name: String) -> String:
	var p := Settings.card_folder.path_join("places/%s.glb" % name)
	return p if FileAccess.file_exists(p) else ""


static func own_instance(name: String) -> Node3D:
	var p := own_place(name)
	if p == "":
		return null
	var src = _own_places.get(p)
	if src == null or not is_instance_valid(src):
		# (0.97.4) A phone or a tablet: the finished model (pictures sized, a lighter copy of a
		# heavy mesh) is saved the first time and read as it is after that.
		var most := ModelSlim.cap(0)
		var tk := "place|" + p
		var stamp := "%s|%d|%d|%d|%s" % [p, FileAccess.get_modified_time(p), TexFit.places_cap(), most, str(ProjectSettings.get_setting("application/config/version", ""))] if Device.mobile() else ""
		var t0 := Time.get_ticks_usec()
		src = Avatars._kept_read(tk, stamp) if stamp != "" else null
		if src != null:
			PerfJournal.note("place %s from the saved copy" % name, (Time.get_ticks_usec() - t0) / 1000.0)
		else:
			src = Avatars._load_glb(p, TexFit.places_cap())
			if src == null:
				return null
			if TexFit.on():
				Avatars._fit_textures(src, TexFit.places_cap())
			ModelSlim.slim(src, most, "places/%s.glb" % name, "" if Device.mobile() else "%s|%d|%d|%s" % [p, FileAccess.get_modified_time(p), most, ModelSlim.LOOK])
			PerfJournal.note("place %s built" % name, (Time.get_ticks_usec() - t0) / 1000.0)
			if stamp != "":
				Avatars._kept_write(tk, stamp, src)
		_note_tris(name, src)
		_own_places[p] = src
	var copy = (src as Node).duplicate()
	return copy as Node3D


## (0.97.4) Each own model's weight, once a run, for the start log (a heavy one shows at once).
static var _tris_told := {}


static func _note_tris(name: String, src: Node) -> void:
	if _tris_told.has(name):
		return
	_tris_told[name] = true
	var n := 0
	for mi in Avatars._meshes(src):
		n += ModelSlim.tris_of(mi.mesh)
	StartLog.say("your model places/%s.glb: %d triangles as drawn here%s" % [name, n, "" if ModelSlim.cap(0) <= 0 else " (this level allows %d)" % ModelSlim.cap(0)])


## The way out of a room: a framed double door on the +Z wall, daylight in its glass, brass
## handles, a doormat and a lit EXIT sign above. `at` is the floor point on the wall's inner face.
func exit_door(at: Vector3, leaf := Color(0.42, 0.27, 0.16), frame := Color(0.2, 0.13, 0.08), width := 1.9) -> void:
	var fm := mat(frame, 0.6)
	var lm := mat(leaf, 0.55)
	var dark := mat(leaf.darkened(0.25), 0.6)
	var brass := mat(Color(0.86, 0.68, 0.3), 0.3, 0.8)
	var day := glow_mat(Color(0.78, 0.9, 1.0), 1.25)
	var h := 2.5
	# Daylight behind the door, the frame around it.
	box(Vector3(width + 0.5, h + 0.45, 0.1), at + Vector3(0, (h + 0.45) / 2.0, -0.03), fm, false)
	for sx: float in [-1.0, 1.0]:
		box(Vector3(0.16, h + 0.12, 0.2), at + Vector3(sx * (width / 2.0 + 0.08), (h + 0.12) / 2.0, -0.1), fm, false)
		# One leaf: rail and stile frame, a tall pane above, a panel below, a handle.
		var cx := sx * width / 4.0
		var lw := width / 2.0 - 0.03
		box(Vector3(lw, h, 0.07), at + Vector3(cx, h / 2.0, -0.11), lm, false)
		box(Vector3(lw - 0.3, 1.15, 0.03), at + Vector3(cx, 1.62, -0.15), day, false)
		box(Vector3(0.035, 1.15, 0.045), at + Vector3(cx, 1.62, -0.155), lm, false)
		box(Vector3(lw - 0.3, 0.035, 0.045), at + Vector3(cx, 1.62, -0.155), lm, false)
		box(Vector3(lw - 0.3, 0.72, 0.025), at + Vector3(cx, 0.52, -0.15), dark, false)
		var handle := cyl(0.022, 0.022, 0.5, at + Vector3(sx * 0.11, 1.08, -0.2), brass)
		handle.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for hy: float in [0.86, 1.3]:
			box(Vector3(0.03, 0.03, 0.07), at + Vector3(sx * 0.11, hy, -0.17), brass, false)
		box(Vector3(lw, 0.16, 0.085), at + Vector3(cx, 0.08, -0.115), brass, false)
	box(Vector3(width + 0.32, 0.18, 0.2), at + Vector3(0, h + 0.09, -0.1), fm, false)
	box(Vector3(0.02, h, 0.08), at + Vector3(0, h / 2.0, -0.115), fm, false)
	# Light spilling in over the threshold, and a mat to wipe your feet on.
	box(Vector3(width, 0.012, 0.5), at + Vector3(0, 0.008, -0.42), glow_mat(Color(0.85, 0.93, 1.0), 0.5), false)
	box(Vector3(width - 0.1, 0.03, 0.95), at + Vector3(0, 0.02, -0.95), mat(Color(0.16, 0.3, 0.22), 0.95), false)
	box(Vector3(width - 0.4, 0.034, 0.65), at + Vector3(0, 0.02, -0.95), mat(Color(0.24, 0.42, 0.3), 0.95), false)
	# EXIT, lit.
	box(Vector3(1.0, 0.36, 0.08), at + Vector3(0, h + 0.5, -0.1), mat(Color(0.05, 0.1, 0.07), 0.5), false)
	box(Vector3(0.92, 0.28, 0.03), at + Vector3(0, h + 0.5, -0.15), glow_mat(Color("38e08a"), 1.6), false)
	var l := Label3D.new()
	l.text = "EXIT"
	l.font = load("res://assets/fonts/Rajdhani-SemiBold.ttf")
	l.font_size = 56
	l.pixel_size = 0.0045
	l.outline_size = 0
	l.modulate = Color(0.02, 0.1, 0.05)
	l.position = at + Vector3(0, h + 0.5, -0.17)
	l.rotation.y = PI
	add_child(l)


## Place a Meshy-made model. Scaled so its largest side (or its height, if `by_height`) is `size`,
## sitting on the ground at `pos`, turned by `rot` (radians). Model fronts face +Z.
const TREE_KINDS := ["tree", "sakura", "palm"]
## Models that are meant to shine. Everything else (buildings, benches, trees) is matte: the
## shiny patches these models sometimes come with only make reflections crawl and sparkle.
const SHINY_PROPS := ["kei_car", "sedan", "motorcycle", "vending", "arcade_cabinet", "holo_pylon", "ferry"]
var _tree_spots: Array[Vector3] = []
static var _matte_done := {}
static var _sway_shader: Shader
static var _sway_mats := {}


## No two trees in the same spot.
func _tree_fits(pos: Vector3, gap := 3.2) -> bool:
	for t in _tree_spots:
		if Vector2(t.x - pos.x, t.z - pos.z).length() < gap:
			return false
	_tree_spots.append(pos)
	return true


## The pre-made models come with every surface drawn from both sides. Where two faces of a thin
## part (a pane of glass, a wall panel, a roof tile) lie on top of each other, the far one's back
## and the near one's front fight over every pixel and the surface shimmers in shards. Drawing
## front faces only leaves one of the two to draw, so there is nothing to fight. Trees keep both
## sides: their leaves are single sheets.
static var _one_sided := {}


static func one_sided(name: String, inst: Node) -> void:
	if _one_sided.has(name) or name.trim_prefix("own:") in TREE_KINDS or name in ["food_stall", "bus_stop"]:
		return          # (the stall's curtain and the shelter's panels are single sheets too)
	_one_sided[name] = true
	for mi in Avatars._meshes(inst):
		if mi.mesh == null:
			continue
		for i in mi.mesh.get_surface_count():
			var m := mi.mesh.surface_get_material(i) as BaseMaterial3D
			if m != null and m.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED:
				m.cull_mode = BaseMaterial3D.CULL_BACK


func _matte(name: String, inst: Node) -> void:
	if _matte_done.has(name) or name in SHINY_PROPS:
		return
	_matte_done[name] = true
	for mi in Avatars._meshes(inst):
		if mi.mesh == null:
			continue
		for i in mi.mesh.get_surface_count():
			var m := mi.mesh.surface_get_material(i) as BaseMaterial3D
			if m == null:
				continue
			m.metallic = 0.0
			m.metallic_texture = null
			m.roughness_texture = null
			m.roughness = 0.82
			m.metallic_specular = 0.35
			m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC


## Trees move a little in the wind, let some light through their leaves and keep a trace of
## their color at night instead of going grey.
func _sway(inst: Node) -> void:
	if _sway_shader == null:
		_sway_shader = Shader.new()
		_sway_shader.code = """
shader_type spatial;
render_mode world_vertex_coords;
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic;
uniform float night_lift = 0.0;
void vertex() {
	float h = max(VERTEX.y - NODE_POSITION_WORLD.y - 1.2, 0.0);
	float ph = NODE_POSITION_WORLD.x * 0.7 + NODE_POSITION_WORLD.z * 0.5;
	float w = sin(TIME * 1.1 + ph) * 0.6 + sin(TIME * 2.3 + ph * 1.7 + VERTEX.x * 0.8) * 0.4;
	VERTEX.x += w * 0.014 * h;
	VERTEX.z += cos(TIME * 0.9 + ph + VERTEX.z * 0.5) * 0.009 * h;
}
void fragment() {
	vec4 t = texture(tex, UV);
	ALBEDO = t.rgb;
	ROUGHNESS = 0.9;
	SPECULAR = 0.12;
	BACKLIGHT = t.rgb * 0.3;
	EMISSION = t.rgb * night_lift;
}
"""
	for mi in Avatars._meshes(inst):
		if mi.mesh == null:
			continue
		for i in mi.mesh.get_surface_count():
			var m := mi.mesh.surface_get_material(i) as BaseMaterial3D
			if m == null or m.albedo_texture == null:
				continue
			var sm: ShaderMaterial = _sway_mats.get(m)
			if sm == null:
				sm = ShaderMaterial.new()
				sm.shader = _sway_shader
				sm.set_shader_parameter("tex", m.albedo_texture)
				_sway_mats[m] = sm
			mi.set_surface_override_material(i, sm)
			if not _tree_mats.has(sm):
				_tree_mats.append(sm)


func prop(name: String, pos: Vector3, rot: float, size: float, by_height := false, parent: Node3D = null) -> Node3D:
	Router.pulse()      # (keeps the loading card moving while a world is built)
	if not has_model(name):
		return null
	if name in TREE_KINDS and parent == null and not _tree_fits(pos):
		return null
	var inst: Node3D = own_instance(name)
	if inst != null and not ("--two-sided" in OS.get_cmdline_user_args()):
		one_sided("own:" + name, inst)
	if inst == null:
		if not ResourceLoader.exists(MODELS % name):
			return null
		var ps: PackedScene = _model_cache.get(name)
		if ps == null:
			if _wanted.has(name):
				_wanted.erase(name)
				# Not read yet: the card keeps turning while it is (a plain load would stand still).
				var t_wait := Time.get_ticks_msec()
				while ResourceLoader.load_threaded_get_status(MODELS % name) == ResourceLoader.THREAD_LOAD_IN_PROGRESS and Time.get_ticks_msec() - t_wait < 8000:
					Router.pulse()
					OS.delay_msec(3)
				ps = ResourceLoader.load_threaded_get(MODELS % name) as PackedScene
			if ps == null:
				TexFit.before(MODELS % name)
				ps = load(MODELS % name)
			_model_cache[name] = ps
		used_now[name] = true
		inst = ps.instantiate()
		if not ("--two-sided" in OS.get_cmdline_user_args()):
			one_sided(name, inst)
		_matte(name, inst)
	if name in TREE_KINDS:
		_sway(inst)
	var holder := Node3D.new()
	holder.add_child(inst)
	var box := _aabb(inst, Transform3D.IDENTITY)
	var ref := box.size.y if by_height else maxf(box.size.x, maxf(box.size.y, box.size.z))
	var k := size / maxf(ref, 0.001)
	inst.scale = Vector3.ONE * k
	inst.position = Vector3(-box.get_center().x * k, -box.position.y * k, -box.get_center().z * k)
	holder.position = pos
	holder.rotation.y = rot
	holder.set_meta("size", box.size * k)
	if parent == null and not (name in TREE_KINDS) and pos.y < 0.6:
		# Nothing grows under a building or a bench.
		var foot := box.size * k
		var square: bool = absf(sin(rot * 2.0)) > 0.2
		var fx: float = maxf(foot.x, foot.z) if square else (foot.z if absf(sin(rot)) > 0.7 else foot.x)
		var fz: float = maxf(foot.x, foot.z) if square else (foot.x if absf(sin(rot)) > 0.7 else foot.z)
		if fx * fz > 0.6:
			no_grass.append(Rect2(pos.x - fx / 2.0, pos.z - fz / 2.0, fx, fz))
	(parent if parent else self).add_child(holder)
	if parent == null and name in ["bench", "vending", "fountain"]:
		places.append([name, pos, rot])
	return holder


func _aabb(n: Node, xf: Transform3D) -> AABB:
	var out := AABB()
	var first := true
	var t: Transform3D = xf * ((n as Node3D).transform if n is Node3D else Transform3D.IDENTITY)
	if n is MeshInstance3D and (n as MeshInstance3D).mesh:
		out = t * (n as MeshInstance3D).mesh.get_aabb()
		first = false
	for c in n.get_children():
		var b := _aabb(c, t)
		if b.size != Vector3.ZERO:
			out = b if first else out.merge(b)
			first = false
	return out


## Invisible box collider matching a placed prop.
## A round stone platform you cannot walk through (the duel stage model is about a tenth as
## high as it is wide, lantern posts aside).
func solid_disc(center: Vector3, radius: float, height: float) -> void:
	if not make_solid:
		return
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var sh := CylinderShape3D.new()
	sh.radius = radius
	sh.height = height
	cs.shape = sh
	cs.position = center + Vector3(0, height / 2.0, 0)
	body.add_child(cs)
	add_child(body)


func collide(holder: Node3D, shrink := 0.9) -> void:
	if holder == null or not make_solid:
		return
	var sz: Vector3 = holder.get_meta("size", Vector3.ONE)
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = Vector3(sz.x * shrink, sz.y, sz.z * shrink)
	cs.shape = sh
	cs.position.y = sz.y / 2.0
	body.add_child(cs)
	# Small things (benches, bikes, lamps) stop your feet but not the camera.
	if maxf(sz.x, sz.z) < 3.6 and sz.y < 6.5:
		body.collision_layer = 2
	holder.add_child(body)


# ------------------------------------------------------------------ many boxes, one mesh

## Hundreds of small boxes (railings, ledges, pipes, sills) built into a single mesh with one
## surface per material, so a detailed building costs a handful of draw calls instead of one per
## box.
class BoxBatch:
	var tools := {}          # Material -> SurfaceTool
	const FACES := [
		[Vector3(1, 0, 0), Vector3(0, 1, 0), Vector3(0, 0, 1)], [Vector3(-1, 0, 0), Vector3(0, 1, 0), Vector3(0, 0, -1)],
		[Vector3(0, 1, 0), Vector3(0, 0, 1), Vector3(1, 0, 0)], [Vector3(0, -1, 0), Vector3(0, 0, -1), Vector3(1, 0, 0)],
		[Vector3(0, 0, 1), Vector3(1, 0, 0), Vector3(0, 1, 0)], [Vector3(0, 0, -1), Vector3(-1, 0, 0), Vector3(0, 1, 0)],
	]

	## Plain painted materials (a color, nothing glowing or see-through) differ only in their
	## color, and a color can ride on the corners of the boxes instead. So every such box goes
	## into ONE shared material per kind of surface (matte, or with a metal sheen), and a
	## building's trim is two or three draws instead of one for each color in it.
	static var _paint := {}          # kind of surface -> StandardMaterial3D

	static func _shared(m: Material) -> Array:
		var out: Array = []
		var sm := m as StandardMaterial3D
		if sm != null and not ("--no-vc" in OS.get_cmdline_user_args()) and not sm.emission_enabled and sm.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED \
				and sm.shading_mode == BaseMaterial3D.SHADING_MODE_PER_PIXEL and sm.cull_mode == BaseMaterial3D.CULL_BACK and not sm.vertex_color_use_as_albedo \
				and (sm.albedo_texture == null or sm.uv1_triplanar):
			var kind := "%s/%s/%d" % ["matte" if sm.roughness >= 0.6 else "smooth", "metal" if sm.metallic >= 0.3 else "plain", sm.albedo_texture.get_instance_id() if sm.albedo_texture else 0]
			if not _paint.has(kind):
				var one := sm.duplicate() as StandardMaterial3D
				one.albedo_color = Color.WHITE
				one.vertex_color_use_as_albedo = true
				one.vertex_color_is_srgb = true
				one.roughness = 0.86 if sm.roughness >= 0.6 else 0.45
				one.metallic = 0.5 if sm.metallic >= 0.3 else 0.0
				_paint[kind] = one
			out = [_paint[kind], sm.albedo_color]
		return out

	func add(size: Vector3, pos: Vector3, m: Material, basis := Basis.IDENTITY) -> void:
		var col := Color.WHITE
		var sh := _shared(m)
		if not sh.is_empty():
			m = sh[0]
			col = sh[1]
		var st: SurfaceTool = tools.get(m)
		if st == null:
			st = SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			tools[m] = st
		st.set_color(col)
		var h := size / 2.0
		for f in FACES:
			var n: Vector3 = f[0]
			var a: Vector3 = f[1]
			var b: Vector3 = f[2]
			var c := n * h
			var ua := a * h
			var ub := b * h
			var quad := [c - ua - ub, c + ua - ub, c + ua + ub, c - ua + ub]
			var wn := (basis * n).normalized()
			for i in [0, 2, 1, 0, 3, 2]:
				st.set_normal(wn)
				st.add_vertex(pos + basis * (quad[i] as Vector3))

	## A round upright post (a corner column, a bollard): `segs` sides, smooth round the bend,
	## with a lid. `pos` is the middle of it.
	func add_round(r: float, h: float, pos: Vector3, m: Material, segs := 10) -> void:
		var col := Color.WHITE
		var sh := _shared(m)
		if not sh.is_empty():
			m = sh[0]
			col = sh[1]
		var st: SurfaceTool = tools.get(m)
		if st == null:
			st = SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			tools[m] = st
		st.set_color(col)
		var hy := h * 0.5
		for i in segs:
			var a0 := TAU * i / float(segs)
			var a1 := TAU * (i + 1) / float(segs)
			var n0 := Vector3(cos(a0), 0, sin(a0))
			var n1 := Vector3(cos(a1), 0, sin(a1))
			var quad := [[pos + n0 * r + Vector3(0, -hy, 0), n0], [pos + n1 * r + Vector3(0, -hy, 0), n1], [pos + n1 * r + Vector3(0, hy, 0), n1], [pos + n0 * r + Vector3(0, hy, 0), n0]]
			for idx in [0, 2, 1, 0, 3, 2]:
				st.set_normal(quad[idx][1])
				st.add_vertex(quad[idx][0])
			st.set_normal(Vector3.UP)
			st.add_vertex(pos + Vector3(0, hy, 0))
			st.add_vertex(pos + n1 * r + Vector3(0, hy, 0))
			st.add_vertex(pos + n0 * r + Vector3(0, hy, 0))

	func commit(parent: Node3D, see := 0.0) -> MeshInstance3D:
		if tools.is_empty():
			return null
		var mesh := ArrayMesh.new()
		for m in tools:
			(tools[m] as SurfaceTool).commit(mesh)
			mesh.surface_set_material(mesh.get_surface_count() - 1, m)
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		var lvl := clampi(int(Settings.gfx.get("detail", 2)), 0, 3)
		if see > 0.0 and lvl < 3:
			mi.visibility_range_end = see * (1.7 if lvl == 2 else 1.0)
			mi.visibility_range_end_margin = 6.0
		parent.add_child(mi)
		return mi


# ------------------------------------------------------------------ tower trim

## What makes a tower look built instead of painted. A tower is one tall box with windows drawn
## on it; from the street that reads as a sheet of paper. This puts real pieces on it, lined up
## with the drawn windows: a plinth, a two-storey lobby with piers, a ledge over it and a way in
## under a canopy (on the side that faces `kit.door_to`), corner piers and thin fins running up
## the faces, a ledge every few floors, balconies for towers people live in, and on the roof a
## parapet, a plant room, coolers and now and then a mast with a red light.
## Everything goes into `batch` (the caller commits it: many towers, one mesh), with the few
## materials in `kit` shared by all of them, so a whole skyline of trim is a handful of draws.
## kit: frame, dark, glow, glass, beacon (materials); floor (height of a storey), grid (width of
## a drawn window bay), base_out (how far a base the tower already has stands out), lobby_h,
## piers, fins (0 none, 1 corners, 2 and fins), belts (a ledge every so many floors, 0 none),
## balcony, crown, door_to.
func tower_trim(batch: BoxBatch, pos: Vector3, size: Vector3, rng: RandomNumberGenerator, kit: Dictionary) -> void:
	var frame: Material = kit["frame"]
	var dark: Material = kit["dark"]
	var glow: Material = kit["glow"]
	var glass: Material = kit["glass"]
	var floor_h: float = kit.get("floor", 3.2)
	var grid: float = kit.get("grid", 1.7)
	var base_out: float = kit.get("base_out", 0.0)
	var lobby_h: float = kit.get("lobby_h", floor_h * 2.0)
	var fins: int = kit.get("fins", 2)
	var belts: int = kit.get("belts", 4)
	var hgt := size.y
	var to: Vector3 = (kit.get("door_to", Vector3.ZERO) as Vector3) - pos
	var faces := [[Vector3(0, 0, 1), Vector3(1, 0, 0), size.z / 2.0, size.x / 2.0], [Vector3(0, 0, -1), Vector3(1, 0, 0), size.z / 2.0, size.x / 2.0],
			[Vector3(1, 0, 0), Vector3(0, 0, 1), size.x / 2.0, size.z / 2.0], [Vector3(-1, 0, 0), Vector3(0, 0, 1), size.x / 2.0, size.z / 2.0]]
	var door_face := 0
	for fi in 4:
		if (faces[fi][0] as Vector3).dot(to) > (faces[door_face][0] as Vector3).dot(to):
			door_face = fi
	var y0 := lobby_h + 0.3
	for fi in 4:
		var n: Vector3 = faces[fi][0]
		var t: Vector3 = faces[fi][1]
		var out: float = faces[fi][2]
		var half: float = faces[fi][3]
		var basis := Basis(t, Vector3.UP, n) if t.cross(Vector3.UP).dot(n) > 0.0 else Basis(-t, Vector3.UP, n)
		var wall := pos + n * out
		var low := wall + n * base_out          # the face of the lowest floors
		var c_along: float = pos.x if absf(t.x) > 0.5 else pos.z
		var door_w := clampf(half * 0.9, 3.0, 6.5) if fi == door_face else 0.0
		# ---- the plinth (open where the way in is)
		if door_w > 0.0:
			var side_w := half + 0.45 - door_w * 0.5
			for sd: float in [-1.0, 1.0]:
				batch.add(Vector3(side_w, 0.9, 0.9), low + t * sd * (door_w * 0.5 + side_w * 0.5) + Vector3(0, 0.45, 0), dark, basis)
		else:
			batch.add(Vector3(half * 2.0 + 0.9, 0.9, 0.9), low + Vector3(0, 0.45, 0), dark, basis)
		# ---- the lobby: piers, and the ledge that closes it
		if kit.get("piers", true):
			var count := maxi(2, int(round(half * 2.0 / 3.6)))
			for i in count + 1:
				var u := -half + 0.3 + (half * 2.0 - 0.6) * i / float(count)
				if door_w > 0.0 and absf(u) < door_w * 0.5 + 0.2:
					continue
				# (Round piers: a lobby held up by columns, not by posts cut from a plank.)
				batch.add_round(0.29, lobby_h - 0.9, low + t * u + Vector3(0, 0.9 + (lobby_h - 0.9) * 0.5, 0), frame, 10)
		batch.add(Vector3(half * 2.0 + base_out * 2.0 + 0.7, 0.3, 0.7), low + Vector3(0, lobby_h + 0.15, 0), frame, basis)
		# ---- the way in
		if door_w > 0.0:
			var dw := door_w * 0.7
			batch.add(Vector3(door_w, 0.22, 2.3), low + Vector3(0, 3.35, 0) + n * 1.15, frame, basis)
			batch.add(Vector3(door_w - 0.1, 0.07, 0.07), low + Vector3(0, 3.2, 0) + n * 2.24, glow, basis)
			batch.add(Vector3(door_w - 0.5, 0.05, 1.6), low + Vector3(0, 3.215, 0) + n * 1.2, glow, basis)
			for sd: float in [-1.0, 1.0]:
				batch.add(Vector3(0.1, 3.24, 0.1), low + t * sd * (door_w * 0.5 - 0.12) + Vector3(0, 1.62, 0) + n * 2.15, dark, basis)
				batch.add(Vector3(dw * 0.5 - 0.1, 2.5, 0.06), low + t * sd * dw * 0.25 + Vector3(0, 1.41, 0) + n * 0.2, glass, basis)
				batch.add(Vector3(0.045, 0.7, 0.07), low + t * sd * 0.12 + Vector3(0, 1.3, 0) + n * 0.25, frame, basis)
			batch.add(Vector3(dw + 0.3, 3.0, 0.3), low + Vector3(0, 1.5, 0) + n * 0.01, dark, basis)
			batch.add(Vector3(dw + 0.3, 0.12, 0.34), low + Vector3(0, 2.76, 0) + n * 0.06, frame, basis)
			batch.add(Vector3(door_w + 0.8, 0.16, 2.6), low + Vector3(0, 0.08, 0) + n * 1.3, frame, basis)
			batch.add(Vector3(door_w + 0.2, 0.08, 2.0), low + Vector3(0, 0.2, 0) + n * 1.0, dark, basis)
		if hgt <= y0 + 2.0:
			continue
		# ---- up the faces: corner piers, fins on the lines between the drawn windows, ledges
		if fins >= 1:
			for sd: float in ([-1.0, 1.0] if fi < 2 else []):       # (each corner once)
				# The corners of a tower are round columns from the lobby ledge to the roof, each
				# on a collar and under a cap: the tower no longer ends in four knife edges.
				var cpos: Vector3 = wall + t * sd * (half - 0.05) - n * 0.05
				batch.add_round(0.5, hgt - y0, cpos + Vector3(0, y0 + (hgt - y0) * 0.5, 0), frame, 12)
				batch.add_round(0.64, 0.36, cpos + Vector3(0, y0 + 0.18, 0), frame, 12)
				batch.add_round(0.62, 0.3, cpos + Vector3(0, hgt - 0.15, 0), frame, 12)
		if fins >= 2:
			var every := maxi(2, int(round(4.4 / grid)))
			var line := ceili((c_along - half + 1.2) / grid)
			while line * grid <= c_along + half - 1.2:
				if posmod(line, every) == 0:
					batch.add(Vector3(0.2, hgt - y0 - 0.1, 0.3), wall + t * (line * grid - c_along) + Vector3(0, y0 + (hgt - y0) * 0.5, 0), frame, basis)
				line += 1
		if belts > 0:
			var k := int(ceil((y0 + 2.0) / (floor_h * belts)))
			while k * floor_h * belts < hgt - 2.0:
				batch.add(Vector3(half * 2.0 + 0.2, 0.2, 0.44), wall + Vector3(0, k * floor_h * belts, 0), frame, basis)
				k += 1
		# ---- balconies along the two long sides: a slab and a glass rail on every floor
		if kit.get("balcony", false) and half >= minf(size.x, size.z) * 0.5 + 0.01 or kit.get("balcony_all", false):
			var fl := int(ceil(y0 / floor_h)) + 1
			while (fl + 1) * floor_h < hgt - 1.0:
				var by := fl * floor_h
				batch.add(Vector3(half * 2.0 - 1.6, 0.12, 1.1), wall + Vector3(0, by + 0.06, 0) + n * 0.55, frame, basis)
				batch.add(Vector3(half * 2.0 - 1.6, 0.85, 0.04), wall + Vector3(0, by + 0.56, 0) + n * 1.07, glass, basis)
				batch.add(Vector3(half * 2.0 - 1.56, 0.05, 0.07), wall + Vector3(0, by + 1.0, 0) + n * 1.07, dark, basis)
				fl += 1
	if kit.get("crown", true):
		roof_kit(batch, pos + Vector3(0, hgt, 0), size.x, size.z, rng, kit)


## What stands on a tower roof: a parapet around the edge, the plant room with its lid and door,
## coolers, a run of duct, and on some a mast with a red light for the aircraft.
func roof_kit(batch: BoxBatch, top: Vector3, w: float, d: float, rng: RandomNumberGenerator, kit: Dictionary) -> void:
	var frame: Material = kit["frame"]
	var dark: Material = kit["dark"]
	for sd: float in [-1.0, 1.0]:
		batch.add(Vector3(w, 0.9, 0.3), top + Vector3(0, 0.45, sd * (d * 0.5 - 0.15)), frame)
		batch.add(Vector3(0.3, 0.9, d - 0.6), top + Vector3(sd * (w * 0.5 - 0.15), 0.45, 0), frame)
	var room := top + Vector3(w * rng.randf_range(-0.14, 0.14), 0, d * rng.randf_range(-0.12, 0.12))
	var rw := w * 0.42
	var rd := d * 0.4
	batch.add(Vector3(rw, 3.2, rd), room + Vector3(0, 1.6, 0), frame)
	batch.add(Vector3(rw + 0.4, 0.2, rd + 0.4), room + Vector3(0, 3.3, 0), dark)
	batch.add(Vector3(0.9, 2.0, 0.08), room + Vector3(0, 1.0, rd * 0.5 + 0.03), dark)
	for k in rng.randi_range(2, 3):
		var at := top + Vector3(-w * 0.32 + k * 1.5, 0, d * 0.34)
		batch.add(Vector3(1.1, 0.8, 0.9), at + Vector3(0, 0.4, 0), dark)
		batch.add(Vector3(0.9, 0.06, 0.7), at + Vector3(0, 0.84, 0), frame)
	batch.add(Vector3(w * 0.4, 0.3, 0.3), top + Vector3(w * 0.12, 0.3, -d * 0.36), dark)
	if rng.randf() < 0.45 and kit.has("beacon"):
		var mast := room + Vector3(rw * 0.3, 3.4, 0)
		var tall := rng.randf_range(6.0, 12.0)
		batch.add(Vector3(0.18, tall, 0.18), mast + Vector3(0, tall * 0.5, 0), dark)
		batch.add(Vector3(0.9, 0.06, 0.06), mast + Vector3(0, tall * 0.7, 0), dark)
		batch.add(Vector3(0.06, 0.06, 0.9), mast + Vector3(0, tall * 0.82, 0), dark)
		batch.add(Vector3(0.34, 0.34, 0.34), mast + Vector3(0, tall + 0.17, 0), kit["beacon"])


# ------------------------------------------------------------------ the plank dorm

## A two-storey plank house with a tiled gable roof: common room below, a row of bedrooms above
## that open onto an outside walkway, and an outside staircase up to it. Built in its own space
## (front faces +Z, the staircase comes down on the +X side) so it can be turned any way. With
## `walkable` everything you can stand on or bump into is solid: walk up the stairs, along the
## walkway, up to the doors. Returns the holder; its "upper_doors" meta lists where the bedroom
## doors are in the world, as [floor point, outward direction].
## `style` makes it another house on the same plan: "wall", "dark" (frames, posts, rails), "deck"
## and "roof" materials, and "w", "d", "floor" sizes. The red dorm is planks, the yellow one
## plaster and timber, the blue one white stone under slate.
func plank_dorm(at: Vector3, yaw: float, trim: Color, walkable := true, style := {}) -> Node3D:
	var h := Node3D.new()
	h.position = at
	h.rotation.y = yaw
	add_child(h)
	var wall: Material = style.get("wall", surf("wood", Color(0.62, 0.45, 0.3)))
	var dark: Material = style.get("dark", surf("wood", Color(0.36, 0.25, 0.17)))
	var deck: Material = style.get("deck", surf("wood", Color(0.5, 0.37, 0.25)))
	var roof_m: Material = style.get("roof", surf("roof", trim.darkened(0.18)))
	var paint := mat(trim, 0.8)
	var glass := glow_mat(Color(1.0, 0.86, 0.6), 0.5)
	var W: float = style.get("w", 13.0)
	var D: float = style.get("d", 6.0)
	var F: float = style.get("floor", 3.0)                      # height of one floor
	var walk := 1.6                   # depth of the walkway
	var zf := D / 2.0                 # the front wall
	var on: bool = walkable and make_solid
	# ---- the house
	box(Vector3(W, F * 2.0, D), Vector3(0, F, 0), wall, false, h)
	_dorm_solid(h, on, Vector3(W, F * 2.0, D), Vector3(0, F, 0))
	box(Vector3(W + 0.1, 0.5, D + 0.1), Vector3(0, 0.25, 0), surf("rock", Color(0.5, 0.48, 0.45)), false, h)
	box(Vector3(W + 0.06, 0.22, D + 0.06), Vector3(0, F, 0), dark, false, h)
	box(Vector3(W + 0.08, 0.3, D + 0.08), Vector3(0, F * 2.0 - 0.15, 0), paint, false, h)
	for cx: float in [-W / 2.0, W / 2.0]:
		for cz: float in [-zf, zf]:
			box(Vector3(0.24, F * 2.0, 0.24), Vector3(cx, F, cz), dark, false, h)
	# Roof: one long prism over the house and the walkway, a plank gable showing at each end.
	var castle: bool = style.get("castle", false)
	var span := D + walk + 1.2
	var rise: float = style.get("rise", 2.3)
	var rz := walk / 2.0
	var pm := PrismMesh.new()
	pm.size = Vector3(span, rise, W + 0.9)
	var roof := MeshInstance3D.new()
	roof.mesh = pm
	roof.material_override = roof_m
	roof.rotation.y = PI / 2.0
	roof.position = Vector3(0, F * 2.0 + rise / 2.0 + 0.04, rz)
	roof.visible = not castle
	h.add_child(roof)
	# The gable ends poke out a hand's width so the planks show under the tiles.
	for sx: float in [-1.0, 1.0]:
		var gm := PrismMesh.new()
		gm.size = Vector3(span - 1.0, rise - 0.35, 0.12)
		var g := MeshInstance3D.new()
		g.mesh = gm
		g.material_override = dark
		g.rotation.y = PI / 2.0
		g.position = Vector3(sx * (W / 2.0 + 0.47), F * 2.0 + (rise - 0.35) / 2.0, rz)
		g.visible = not castle
		h.add_child(g)
	box(Vector3(W + 1.0, 0.16, 0.16), Vector3(0, F * 2.0 + rise + 0.04, rz), dark, false, h).visible = not castle
	if style.get("manor", false):
		_manor_roof(h, W, D, F, walk, span, rise, rz, wall, dark, roof_m, paint, glass)
	if castle:
		_castle_top(h, W, D, F, walk, wall, dark, roof_m, paint, glass, on)
	# ---- the walkway and what holds it up
	var wz := zf + walk / 2.0
	box(Vector3(W, 0.16, walk), Vector3(0, F - 0.08, wz), deck, false, h)
	_dorm_solid(h, on, Vector3(W, 0.16, walk), Vector3(0, F - 0.08, wz))
	box(Vector3(W, 0.22, 0.14), Vector3(0, F - 0.2, zf + walk - 0.07), dark, false, h)
	var gilt := mat(Color(0.86, 0.7, 0.32), 0.3, 0.8)
	# Six posts, so that none of them stands in front of the front door.
	for k in 6:
		var px := -W / 2.0 + 0.2 + k * (W - 0.4) / 5.0
		if style.get("columns", false):
			# Round columns on square bases with gilt capitals, for the grand house.
			cyl(0.13, 0.15, F * 2.0 - 0.1, Vector3(px, F - 0.05, zf + walk - 0.1), dark, h, 12)
			box(Vector3(0.38, 0.3, 0.38), Vector3(px, 0.15, zf + walk - 0.1), dark, false, h)
			for cy: float in [F - 0.36, F * 2.0 - 0.2]:
				box(Vector3(0.36, 0.12, 0.36), Vector3(px, cy, zf + walk - 0.1), gilt, false, h)
		else:
			box(Vector3(0.18, F * 2.0 - 0.1, 0.18), Vector3(px, F - 0.05, zf + walk - 0.1), dark, false, h)
		_dorm_solid(h, on, Vector3(0.2, F - 0.2, 0.2), Vector3(px, (F - 0.2) / 2.0, zf + walk - 0.1))
		var brace := box(Vector3(0.1, 0.1, 0.9), Vector3(px, F - 0.5, zf + walk - 0.45), dark, false, h)
		brace.rotation.x = 0.75
	# Railing along the front and across the far end; open at the stairs end.
	var rail_z := zf + walk - 0.08
	box(Vector3(W, 0.09, 0.09), Vector3(0, F + 1.0, rail_z), dark, false, h)
	box(Vector3(W, 0.06, 0.06), Vector3(0, F + 0.5, rail_z), dark, false, h)
	for k in 27:
		box(Vector3(0.05, 1.0, 0.05), Vector3(-W / 2.0 + 0.1 + k * (W - 0.2) / 26.0, F + 0.5, rail_z), dark, false, h)
	_dorm_solid(h, on, Vector3(W, 1.15, 0.1), Vector3(0, F + 0.575, rail_z))
	box(Vector3(0.09, 0.09, walk), Vector3(-W / 2.0 + 0.05, F + 1.0, wz), dark, false, h)
	_dorm_solid(h, on, Vector3(0.1, 1.15, walk), Vector3(-W / 2.0 + 0.05, F + 0.575, wz))
	# ---- the outside stairs, down the +X side
	var run := F * 1.57
	var x0 := W / 2.0
	var steps := 16
	var slope := atan2(F, run)
	var length := sqrt(run * run + F * F)
	for i in steps:
		var t := (i + 0.5) / steps
		box(Vector3(run / steps + 0.05, 0.07, walk - 0.1), Vector3(x0 + run * (1.0 - t), F * t + F / steps / 2.0 - 0.035, wz), deck, false, h)
	for sz2: float in [zf + 0.06, zf + walk - 0.06]:
		var stringer := box(Vector3(length, 0.32, 0.1), Vector3(x0 + run / 2.0, F / 2.0 - 0.14, sz2), dark, false, h)
		stringer.rotation.z = -slope
		var hand := box(Vector3(length, 0.08, 0.08), Vector3(x0 + run / 2.0, F / 2.0 + 0.98, sz2), dark, false, h)
		hand.rotation.z = -slope
		for i in range(0, steps + 1, 3):
			var t2 := float(i) / steps
			box(Vector3(0.06, 1.0, 0.06), Vector3(x0 + run * (1.0 - t2), F * t2 + 0.5, sz2), dark, false, h)
		# A wall each side from the ground up to the handrail, stepped, so you can't slip
		# off the edge or walk in underneath.
		for k in 5:
			var xa := x0 + run * float(k) / 5.0
			var xb := x0 + run * float(k + 1) / 5.0
			var top_y := F * (1.0 - float(k) / 5.0) + 1.15
			_dorm_solid(h, on, Vector3(xb - xa, top_y, 0.1), Vector3((xa + xb) / 2.0, top_y / 2.0, sz2))
	# What you walk on: one smooth ramp under the steps.
	_dorm_solid(h, on, Vector3(length + 0.3, 0.2, walk), Vector3(x0 + run / 2.0, F / 2.0 - 0.1 * cos(slope), wz), Vector3(0, 0, -slope))
	_dorm_solid(h, on, Vector3(0.12, F - 0.3, walk), Vector3(x0 + 0.06, (F - 0.3) / 2.0, wz))
	for k in 2:
		box(Vector3(0.16, F * (0.5 - k * 0.0), 0.16), Vector3(x0 + run * 0.5, F * 0.25, zf + 0.1 + k * (walk - 0.2)), dark, false, h)
	# ---- doors and windows
	var ups: Array = []
	var xf := h.transform
	var out := xf.basis * Vector3(0, 0, 1)
	for i in 4:
		var dx := -W / 2.0 + 1.75 + i * (W - 3.5) / 3.0
		box(Vector3(1.24, 2.3, 0.1), Vector3(dx, F + 1.15, zf + 0.03), dark, false, h)
		box(Vector3(1.0, 2.1, 0.08), Vector3(dx, F + 1.05, zf + 0.07), mat(trim.darkened(0.3), 0.7), false, h)
		box(Vector3(0.8, 0.8, 0.03), Vector3(dx, F + 1.5, zf + 0.115), mat(trim.darkened(0.42), 0.7), false, h)
		box(Vector3(0.8, 0.7, 0.03), Vector3(dx, F + 0.55, zf + 0.115), mat(trim.darkened(0.42), 0.7), false, h)
		box(Vector3(0.05, 0.14, 0.07), Vector3(dx + 0.38, F + 1.05, zf + 0.14), mat(Color(0.86, 0.7, 0.32), 0.3, 0.8), false, h)
		box(Vector3(0.3, 0.2, 0.03), Vector3(dx, F + 2.42, zf + 0.07), mat(Color(0.94, 0.9, 0.8), 0.8), false, h)
		box(Vector3(0.22, 0.26, 0.2), Vector3(dx - 0.85, F + 2.1, zf + 0.14), glow_mat(Color(1.0, 0.84, 0.58), 1.4), false, h)
		ups.append([xf * Vector3(dx, F, zf), out])
		# A window beside each door.
		var wx := dx + 1.5
		if wx < W / 2.0 - 0.6:
			_plank_window(h, Vector3(wx, F + 1.55, zf), dark, glass, 0.95, 1.05)
	for sx: float in [-1.0, 1.0]:
		for k in 2:
			var gx := sx * (W * 0.2 + k * W * 0.19)
			_plank_window(h, Vector3(gx, 1.75, zf), dark, glass, 1.2, 1.3)
			if style.get("manor", false):
				for ex: float in [-1.0, 1.0]:
					box(Vector3(0.42, 1.5, 0.06), Vector3(gx + ex * 0.95, 1.75, zf + 0.05), paint, false, h)
			if style.get("boxes", false):
				# A flower box under each ground floor window.
				box(Vector3(1.5, 0.22, 0.3), Vector3(gx, 0.9, zf + 0.2), dark, false, h)
				for b in 6:
					var bloom := MeshInstance3D.new()
					var bm := SphereMesh.new()
					bm.radius = 0.11
					bm.height = 0.18
					bm.radial_segments = 8
					bm.rings = 4
					bloom.mesh = bm
					bloom.material_override = mat(Color("ffd84a") if b % 2 == 0 else Color("ffffff"), 0.8)
					bloom.position = Vector3(gx - 0.6 + b * 0.24, 1.07, zf + 0.2)
					bloom.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
					h.add_child(bloom)
		for fy: float in [1.75, F + 1.55]:
			var side_w := _plank_window(h, Vector3(sx * W / 2.0, fy, -0.6), dark, glass, 1.1, 1.2)
			side_w.rotation.y = sx * PI / 2.0
	for k in 4:
		_plank_window(h, Vector3(-W * 0.37 + k * W * 0.246, F + 1.55, -zf), dark, glass, 1.0, 1.1).rotation.y = PI
		_plank_window(h, Vector3(-W * 0.37 + k * W * 0.246, 1.75, -zf), dark, glass, 1.0, 1.1).rotation.y = PI
	# The front door: a double door under a little porch roof in the dorm's color.
	box(Vector3(2.5, 2.7, 0.12), Vector3(0, 1.35, zf + 0.03), dark, false, h)
	for sx: float in [-1.0, 1.0]:
		box(Vector3(1.02, 2.4, 0.08), Vector3(sx * 0.53, 1.2, zf + 0.08), mat(trim.darkened(0.25), 0.7), false, h)
		box(Vector3(0.7, 0.9, 0.03), Vector3(sx * 0.53, 1.75, zf + 0.125), glass, false, h)
		box(Vector3(0.05, 0.4, 0.07), Vector3(sx * 0.1, 1.2, zf + 0.15), mat(Color(0.86, 0.7, 0.32), 0.3, 0.8), false, h)
	box(Vector3(3.2, 0.5, 0.06), Vector3(0, F - 0.55, zf + walk - 0.16), paint, false, h)
	if style.get("columns", false):
		# A gilt line under the eaves, a crest over the door and a finial at each end of the ridge.
		box(Vector3(W + 0.1, 0.07, D + 0.1), Vector3(0, F * 2.0 - 0.34, 0), gilt, false, h)
		box(Vector3(W + 0.09, 0.06, D + 0.09), Vector3(0, F + 0.14, 0), gilt, false, h)
		var crest := cyl(0.55, 0.55, 0.08, Vector3(0, F - 0.55, zf + walk - 0.1), gilt, h, 6)
		crest.rotation.x = PI / 2.0
		var gem := cyl(0.36, 0.36, 0.1, Vector3(0, F - 0.55, zf + walk - 0.08), paint, h, 6)
		gem.rotation.x = PI / 2.0
		for sx: float in [-1.0, 1.0]:
			if not castle:
				cyl(0.0, 0.1, 0.7, Vector3(sx * (W / 2.0 + 0.4), F * 2.0 + rise + 0.45, rz), gilt, h, 8)
	h.set_meta("static_boxes", true)   # nothing on a dorm moves: PerfPass welds its boards together
	h.set_meta("upper_doors", ups)
	h.set_meta("size", Vector3(W, F * 2.0 + (10.0 if castle else rise), D + walk))
	h.set_meta("front", [xf * Vector3(0, 0, zf), out])
	var c := xf * Vector3(run / 2.0, 0, walk / 2.0)
	var fx: float = (W + run + 1.0) if absf(sin(yaw)) < 0.7 else (D + walk + 1.0)
	var fz: float = (D + walk + 1.0) if absf(sin(yaw)) < 0.7 else (W + run + 1.0)
	no_grass.append(Rect2(c.x - fx / 2.0, c.z - fz / 2.0, fx, fz))
	return h


## What lifts the yellow dorm over the red one: a big gable over the front door with a round
## window in it, dormers along the roof, a brick chimney.
func _manor_roof(h: Node3D, W: float, D: float, F: float, walk: float, span: float, rise: float, rz: float,
		wall: Material, dark: Material, roof_m: Material, paint: Material, glass: Material) -> void:
	var eave_z := rz + span / 2.0
	# The front gable: its ridge runs out from the main ridge to just past the eave.
	var gw := 5.6
	var gh := rise * 0.86
	var gm := PrismMesh.new()
	gm.size = Vector3(gw, gh, span / 2.0 + 0.5)
	var gable := MeshInstance3D.new()
	gable.mesh = gm
	gable.material_override = roof_m
	gable.position = Vector3(0, F * 2.0 + gh / 2.0 + 0.05, rz + span / 4.0 + 0.25)
	h.add_child(gable)
	var fm := PrismMesh.new()
	fm.size = Vector3(gw - 0.7, gh - 0.4, 0.12)
	var face := MeshInstance3D.new()
	face.mesh = fm
	face.material_override = wall
	face.position = Vector3(0, F * 2.0 + (gh - 0.4) / 2.0 + 0.05, eave_z + 0.46)
	h.add_child(face)
	for sx: float in [-1.0, 1.0]:
		# Barge boards up the edge of the gable.
		var board := box(Vector3(0.14, 0.2, sqrt(gh * gh + gw * gw / 4.0) + 0.2), Vector3.ZERO, dark, false, h)
		board.transform = Transform3D(Basis(Vector3.UP, PI / 2.0) * Basis(Vector3.RIGHT, sx * atan2(gh, gw / 2.0)), Vector3(sx * gw / 4.0, F * 2.0 + gh / 2.0 + 0.1, eave_z + 0.54))
	var ring := cyl(0.62, 0.62, 0.1, Vector3(0, F * 2.0 + gh * 0.4, eave_z + 0.5), dark, h, 20)
	ring.rotation.x = PI / 2.0
	var pane := cyl(0.5, 0.5, 0.12, Vector3(0, F * 2.0 + gh * 0.4, eave_z + 0.51), glass, h, 20)
	pane.rotation.x = PI / 2.0
	box(Vector3(0.06, 1.0, 0.14), Vector3(0, F * 2.0 + gh * 0.4, eave_z + 0.52), dark, false, h)
	box(Vector3(1.0, 0.06, 0.14), Vector3(0, F * 2.0 + gh * 0.4, eave_z + 0.52), dark, false, h)
	# Dormers: two either side of the gable, each with its own little roof and a lit window.
	for dx: float in [-W * 0.36, -W * 0.2, W * 0.2, W * 0.36]:
		var dz := rz + span * 0.27
		var dy := F * 2.0 + rise * 0.46
		box(Vector3(1.3, 1.2, 1.7), Vector3(dx, dy + 0.3, dz), wall, false, h)
		box(Vector3(0.9, 0.8, 0.05), Vector3(dx, dy + 0.38, dz + 0.86), glass, false, h)
		box(Vector3(1.06, 0.07, 0.08), Vector3(dx, dy - 0.06, dz + 0.88), dark, false, h)
		box(Vector3(0.05, 0.8, 0.07), Vector3(dx, dy + 0.38, dz + 0.88), dark, false, h)
		var dm := PrismMesh.new()
		dm.size = Vector3(1.7, 0.7, 2.0)
		var dr := MeshInstance3D.new()
		dr.mesh = dm
		dr.material_override = roof_m
		dr.position = Vector3(dx, dy + 1.25, dz + 0.05)
		h.add_child(dr)
	# A chimney on the back slope, with a cap and two pots.
	var cz := rz - span * 0.2
	var brick := surf("brick", Color(0.62, 0.36, 0.28))
	box(Vector3(1.0, rise + 0.9, 0.8), Vector3(W * 0.3, F * 2.0 + (rise + 0.9) / 2.0, cz), brick, false, h)
	box(Vector3(1.2, 0.14, 1.0), Vector3(W * 0.3, F * 2.0 + rise + 0.95, cz), dark, false, h)
	for px: float in [-0.25, 0.25]:
		cyl(0.12, 0.15, 0.4, Vector3(W * 0.3 + px, F * 2.0 + rise + 1.2, cz), mat(Color(0.6, 0.34, 0.24), 0.9), h, 8)
	# A weather vane on the ridge and the dorm's color along it.
	box(Vector3(W + 1.02, 0.1, 0.2), Vector3(0, F * 2.0 + rise + 0.14, rz), paint, false, h)
	cyl(0.02, 0.02, 1.1, Vector3(-W * 0.3, F * 2.0 + rise + 0.7, rz), dark, h, 6)
	box(Vector3(0.7, 0.04, 0.04), Vector3(-W * 0.3, F * 2.0 + rise + 1.1, rz), dark, false, h)
	box(Vector3(0.26, 0.2, 0.03), Vector3(-W * 0.3 + 0.36, F * 2.0 + rise + 1.1, rz), paint, false, h)


## What makes the blue dorm a castle: battlements in place of a pitched roof, a stone canopy
## over the gallery, a round tower with a pointed roof and a flag on each corner, and a square
## keep rising out of the middle with a great round window over the door. Our own design.
func _castle_top(h: Node3D, W: float, D: float, F: float, walk: float, wall: Material, dark: Material,
		roof_m: Material, paint: Material, glass: Material, on: bool) -> void:
	var batch := BoxBatch.new()
	var zf := D / 2.0
	var top := F * 2.0
	var gilt := mat(Color(0.86, 0.7, 0.32), 0.3, 0.8)
	var lit := glow_mat(Color(1.0, 0.86, 0.6), 1.2)
	# Flat roof, the canopy over the gallery, and a parapet with merlons right round both.
	box(Vector3(W + 0.5, 0.36, D + 0.5), Vector3(0, top + 0.18, 0), dark, false, h)
	box(Vector3(W + 0.5, 0.36, walk + 0.5), Vector3(0, top + 0.18, zf + walk / 2.0), dark, false, h)
	var z0 := -zf - 0.2
	var z1 := zf + walk + 0.2
	batch.add(Vector3(W + 0.6, 0.6, 0.36), Vector3(0, top + 0.66, z1), wall)
	batch.add(Vector3(W + 0.6, 0.6, 0.36), Vector3(0, top + 0.66, z0), wall)
	for sx: float in [-1.0, 1.0]:
		batch.add(Vector3(0.36, 0.6, z1 - z0), Vector3(sx * (W / 2.0 + 0.2), top + 0.66, (z0 + z1) / 2.0), wall)
	var mx := -W / 2.0 + 0.2
	while mx < W / 2.0:
		batch.add(Vector3(0.7, 0.62, 0.4), Vector3(mx, top + 1.27, z1), wall)
		batch.add(Vector3(0.7, 0.62, 0.4), Vector3(mx, top + 1.27, z0), wall)
		mx += 1.4
	var mz := z0 + 0.9
	while mz < z1 - 0.4:
		for sx: float in [-1.0, 1.0]:
			batch.add(Vector3(0.4, 0.62, 0.7), Vector3(sx * (W / 2.0 + 0.2), top + 1.27, mz), wall)
		mz += 1.4
	# A corbel table under the parapet: small blocks all the way along the front.
	var cx := -W / 2.0 + 0.3
	while cx < W / 2.0:
		batch.add(Vector3(0.24, 0.3, 0.3), Vector3(cx, top - 0.16, z1 - 0.04), dark)
		cx += 0.7
	# Corner towers.
	var tall := top + 3.4
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var tp := Vector3(sx * (W / 2.0 + 0.35), 0, sz * (zf - 1.9))
			cyl(1.9, 2.05, tall, tp + Vector3(0, tall / 2.0, 0), wall, h, 20)
			cyl(2.2, 2.0, 0.5, tp + Vector3(0, tall - 0.1, 0), dark, h, 20)
			for k in 8:
				var a := k * TAU / 8.0
				batch.add(Vector3(0.7, 0.7, 0.36), tp + Vector3(cos(a) * 1.98, tall + 0.5, sin(a) * 1.98), wall, Basis(Vector3.UP, -a + PI / 2.0))
			cyl(0.0, 1.8, 3.6, tp + Vector3(0, tall + 1.9, 0), roof_m, h, 16)
			cyl(1.86, 1.86, 0.14, tp + Vector3(0, tall + 0.14, 0), gilt, h, 16)
			cyl(0.02, 0.03, 2.0, tp + Vector3(0, tall + 4.6, 0), gilt, h, 6)
			box(Vector3(0.95, 0.5, 0.03), tp + Vector3(0.5, tall + 5.3, 0), paint, false, h)
			_ball_at(h, tp + Vector3(0, tall + 3.75, 0), 0.14, gilt)
			# Narrow windows up the outward side, lit.
			for wy: float in [F * 0.55, F + 1.4, top + 1.3]:
				var out := Vector3(sx, 0, sz).normalized()
				var slit := box(Vector3(0.3, 1.1, 0.08), tp + out * 1.98 + Vector3(0, wy, 0), lit, false, h)
				slit.rotation.y = atan2(out.x, out.z)
				var hood := box(Vector3(0.5, 0.1, 0.16), tp + out * 2.0 + Vector3(0, wy + 0.62, 0), dark, false, h)
				hood.rotation.y = atan2(out.x, out.z)
			_dorm_solid(h, on, Vector3(3.3, tall, 3.3), tp + Vector3(0, tall / 2.0, 0))
	# The keep.
	var kw := minf(7.0, W * 0.34)
	var kh := 4.8
	var kc := Vector3(0, top + 0.36, -0.4)
	box(Vector3(kw, kh, 5.4), kc + Vector3(0, kh / 2.0, 0), wall, false, h)
	box(Vector3(kw + 0.5, 0.4, 5.9), kc + Vector3(0, kh, 0), dark, false, h)
	var km := -kw / 2.0 + 0.1
	while km < kw / 2.0:
		batch.add(Vector3(0.66, 0.6, 0.36), kc + Vector3(km, kh + 0.5, 2.8), wall)
		batch.add(Vector3(0.66, 0.6, 0.36), kc + Vector3(km, kh + 0.5, -2.8), wall)
		km += 1.3
	for kz: float in [-1.9, -0.6, 0.7, 2.0]:
		for sx: float in [-1.0, 1.0]:
			batch.add(Vector3(0.36, 0.6, 0.66), kc + Vector3(sx * (kw / 2.0 + 0.1), kh + 0.5, kz), wall)
	var spire := cyl(0.0, kw * 0.62, 4.2, kc + Vector3(0, kh + 2.3, 0), roof_m, h, 4)
	spire.rotation.y = PI / 4.0
	cyl(0.03, 0.04, 2.6, kc + Vector3(0, kh + 5.6, 0), gilt, h, 6)
	box(Vector3(1.5, 0.8, 0.03), kc + Vector3(0.78, kh + 6.4, 0), paint, false, h)
	box(Vector3(0.5, 0.26, 0.035), kc + Vector3(0.78, kh + 6.4, 0), gilt, false, h)
	# The round window: a gilt ring, glass lit from inside, stone bars like the spokes of a wheel.
	var rw := kc + Vector3(0, kh * 0.52, 2.72)
	var rim := cyl(1.4, 1.4, 0.16, rw, gilt, h, 28)
	rim.rotation.x = PI / 2.0
	var rose := cyl(1.22, 1.22, 0.2, rw + Vector3(0, 0, 0.01), glow_mat(Color(0.62, 0.8, 1.0), 1.3), h, 28)
	rose.rotation.x = PI / 2.0
	for k in 4:
		var bar := box(Vector3(2.4, 0.08, 0.08), rw + Vector3(0, 0, 0.12), dark, false, h)
		bar.rotation.z = k * PI / 4.0
	var eye := cyl(0.3, 0.3, 0.26, rw + Vector3(0, 0, 0.02), paint, h, 12)
	eye.rotation.x = PI / 2.0
	for sx: float in [-1.0, 1.0]:
		box(Vector3(0.5, 2.0, 0.08), kc + Vector3(sx * (kw / 2.0 - 0.9), kh * 0.5, 2.72), lit, false, h)
		box(Vector3(0.66, 0.12, 0.14), kc + Vector3(sx * (kw / 2.0 - 0.9), kh * 0.5 + 1.08, 2.74), dark, false, h)
	# The way in: an arch over the doors, long banners either side.
	# (Both discs sit behind the door's own boards: flush with them, the two flickered.)
	var arch := cyl(1.5, 1.5, 0.16, Vector3(0, 2.7, zf - 0.03), dark, h, 24)
	arch.rotation.x = PI / 2.0
	var fan := cyl(1.24, 1.24, 0.18, Vector3(0, 2.7, zf - 0.03), glass, h, 24)
	fan.rotation.x = PI / 2.0
	for k in 3:
		var spoke := box(Vector3(0.06, 1.24, 0.06), Vector3(0, 2.7 + 0.62, zf + 0.085), dark, false, h)
		spoke.transform = Transform3D(Basis(Vector3.BACK, (k - 1) * 0.7), Vector3(sin(-(k - 1) * 0.7) * 0.62, 2.7 + cos((k - 1) * 0.7) * 0.62, zf + 0.085))
	for sx: float in [-1.0, 1.0]:
		batch.add(Vector3(0.95, 2.5, 0.05), Vector3(sx * 3.4, F - 1.62, zf + walk - 0.02), paint)
		batch.add(Vector3(0.95, 0.12, 0.06), Vector3(sx * 3.4, F - 0.5, zf + walk - 0.02), gilt)
		batch.add(Vector3(0.5, 0.5, 0.06), Vector3(sx * 3.4, F - 1.5, zf + walk), gilt, Basis(Vector3.BACK, PI / 4.0))
		batch.add(Vector3(0.95, 0.1, 0.06), Vector3(sx * 3.4, F - 2.86, zf + walk - 0.02), gilt)
	batch.commit(h)


func _ball_at(h: Node3D, at: Vector3, r: float, m: Material) -> void:
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = r
	sm.height = r * 2.0
	sm.radial_segments = 10
	sm.rings = 5
	mi.mesh = sm
	mi.material_override = m
	mi.position = at
	h.add_child(mi)


func _dorm_solid(h: Node3D, on: bool, size: Vector3, pos: Vector3, rot := Vector3.ZERO) -> void:
	if not on:
		return
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = size
	cs.shape = sh
	body.add_child(cs)
	body.position = pos
	body.rotation = rot
	h.add_child(body)


func _plank_window(h: Node3D, at: Vector3, frame: Material, glass: Material, w: float, ht: float) -> Node3D:
	var n := Node3D.new()
	n.position = at
	h.add_child(n)
	box(Vector3(w + 0.2, ht + 0.2, 0.1), Vector3(0, 0, 0.03), frame, false, n)
	box(Vector3(w, ht, 0.04), Vector3(0, 0, 0.07), glass, false, n)
	box(Vector3(0.05, ht, 0.05), Vector3(0, 0, 0.1), frame, false, n)
	box(Vector3(w, 0.05, 0.05), Vector3(0, 0.05, 0.1), frame, false, n)
	box(Vector3(w + 0.36, 0.07, 0.2), Vector3(0, -ht / 2.0 - 0.12, 0.1), frame, false, n)
	return n


# ------------------------------------------------------------------ ground detail

## Tufts of grass, small flowers and pebbles over a round patch of lawn. They stay off anything
## paved or built on (`no_grass`), thin out with the "Ground detail" setting, and are split into
## chunks so only the ones near you are drawn.
func scatter_detail(center: Vector2, radius: float, y: float, bright := 1.0, seed := 77) -> void:
	var level := int(Settings.gfx.get("detail", 2))
	if level <= 0:
		return
	var per_m2: float = [0.0, 0.8, 1.7, 3.0][clampi(level, 0, 3)]
	# What is covered, by 8 m cell, so each point only checks what is near it.
	var grid := {}
	for r in no_grass:
		var g := r.grow(0.12)
		for cx in range(floori(g.position.x / 8.0), floori(g.end.x / 8.0) + 1):
			for cz in range(floori(g.position.y / 8.0), floori(g.end.y / 8.0) + 1):
				var k := Vector2i(cx, cz)
				if not grid.has(k):
					grid[k] = []
				(grid[k] as Array).append(g)
	var tuft := _tuft_mesh()
	var flower := _flower_mesh()
	var pebble := _pebble_mesh()
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var chunk := 22.0
	var n := int(ceil(radius / chunk))
	var dark := Color(0.1, 0.27, 0.1) * bright
	var light := Color(0.27, 0.47, 0.14) * bright
	var petals := [Color("ffffff"), Color("ffe066"), Color("ff9ac8"), Color("b79cff"), Color("ff7a5a"), Color("8fd3ff")]
	for ix in range(-n, n):
		for iz in range(-n, n):
			var c0 := center + Vector2(ix * chunk, iz * chunk)
			if (c0 + Vector2(chunk, chunk) * 0.5 - center).length() > radius + chunk * 0.7:
				continue
			var tufts: Array = []
			var flowers: Array = []
			var pebbles: Array = []
			var want := int(chunk * chunk * per_m2)
			for i in want:
				var p := c0 + Vector2(rng.randf() * chunk, rng.randf() * chunk)
				if (p - center).length() > radius:
					continue
				var blocked := false
				for r in grid.get(Vector2i(floori(p.x / 8.0), floori(p.y / 8.0)), []):
					if (r as Rect2).has_point(p):
						blocked = true
						break
				if blocked:
					continue
				var roll := rng.randf()
				var xf := Transform3D(Basis(Vector3.UP, rng.randf() * TAU), Vector3(p.x, y, p.y))
				if roll < 0.86:
					var sc := rng.randf_range(0.7, 1.5)
					tufts.append([xf.scaled_local(Vector3(sc, sc * rng.randf_range(0.7, 1.3), sc)), dark.lerp(light, rng.randf())])
				elif roll < 0.965:
					var sf := rng.randf_range(0.8, 1.3)
					flowers.append([xf.scaled_local(Vector3(sf, sf, sf)), petals[rng.randi() % petals.size()]])
				else:
					var sp := rng.randf_range(0.5, 1.6)
					pebbles.append([xf.scaled_local(Vector3(sp, sp * rng.randf_range(0.4, 0.7), sp * rng.randf_range(0.7, 1.2))), Color(0.5, 0.5, 0.5).lerp(Color(0.72, 0.7, 0.66), rng.randf())])
			var mid := Vector3(c0.x + chunk / 2.0, y, c0.y + chunk / 2.0)
			_detail_chunk(tuft, tufts, mid, 62.0)
			_detail_chunk(flower, flowers, mid, 48.0)
			_detail_chunk(pebble, pebbles, mid, 40.0)


func _detail_chunk(mesh: Mesh, items: Array, mid: Vector3, see: float) -> void:
	if items.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = mesh
	mm.instance_count = items.size()
	for i in items.size():
		var xf: Transform3D = items[i][0]
		xf.origin -= mid
		mm.set_instance_transform(i, xf)
		mm.set_instance_color(i, items[i][1])
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.position = mid
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Grass and flowers: further on More, twice as far on Full.
	mi.visibility_range_end = see * [1.0, 1.0, 1.4, 2.2][clampi(int(Settings.gfx.get("detail", 2)), 0, 3)]
	mi.visibility_range_end_margin = 4.0
	add_child(mi)
	_detail_chunks.append(mi)


var _detail_chunks: Array[MultiMeshInstance3D] = []


## Something was laid on a lawn after the grass was sown (a picnic blanket, a duel mat): take
## the grass and flowers out from under it, so they do not grow through it. The patch is a
## rectangle of `size` (x, z) around `at`, turned by `yaw`.
func clear_detail(at: Vector3, size: Vector2, yaw := 0.0) -> void:
	var reach := size.length() * 0.5 + 0.3
	var inv := Basis(Vector3.UP, -yaw)
	for mi in _detail_chunks:
		if not is_instance_valid(mi):
			continue
		var mm := mi.multimesh
		var box := mm.get_aabb()
		box.position += mi.position
		if not box.grow(reach).has_point(Vector3(at.x, clampf(at.y, box.position.y, box.end.y), at.z)):
			continue
		for i in mm.instance_count:
			var xf := mm.get_instance_transform(i)
			var rel: Vector3 = inv * (xf.origin + mi.position - at)
			if absf(rel.x) < size.x * 0.5 + 0.12 and absf(rel.z) < size.y * 0.5 + 0.12:
				mm.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3.ZERO), xf.origin))


## A side path from a door to the nearest paving that is already there: it runs from `from` along
## `dir` and STOPS where it meets that paving (it used to be laid to a fixed length and ran on
## over the main walk). The grass under it is taken out. Returns how long it came out.
func side_path(from: Vector3, dir: Vector3, max_len: float, width: float, m: Material) -> float:
	dir = dir.normalized()
	var length := max_len
	var d := 0.4
	var left_door := false       # (the steps and the mat at the door are paving too: get clear of those first)
	while d < max_len:
		var p := from + dir * d
		var hit := false
		for r in no_grass:
			if r.get_area() >= 8.0 and r.has_point(Vector2(p.x, p.z)):
				hit = true
				break
		if hit and left_door:
			length = d + 0.08
			break
		if not hit:
			left_door = true
		d += 0.2
	var mid := from + dir * (length * 0.5)
	var along_x := absf(dir.x) > absf(dir.z)
	box(Vector3(length, 0.12, width) if along_x else Vector3(width, 0.12, length), mid, m, false)
	clear_detail(mid, Vector2(length, width) if along_x else Vector2(width, length))
	return length


## Is any of this patch of lawn already paved (a path, a plaza)? For things that belong on grass.
func on_paving(at: Vector3, size: Vector2, yaw := 0.0) -> bool:
	var b := Basis(Vector3.UP, yaw)
	for sx: float in [-0.5, 0.0, 0.5]:
		for sz: float in [-0.5, 0.0, 0.5]:
			var p := at + b * Vector3(sx * size.x, 0, sz * size.y)
			for r in no_grass:
				if r.has_point(Vector2(p.x, p.z)):
					return true
	return false


static var _detail_meshes := {}


func _crossed_quads(w: float, h: float, shader_code: String, key: String) -> Mesh:
	if _detail_meshes.has(key):
		return _detail_meshes[key]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for a in [0.0, PI / 2.0]:
		var dx := cos(a) * w / 2.0
		var dz := sin(a) * w / 2.0
		var pts := [Vector3(-dx, 0, -dz), Vector3(dx, 0, dz), Vector3(dx, h, dz), Vector3(-dx, h, -dz)]
		var uvs := [Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0)]
		for i in [0, 1, 2, 0, 2, 3]:
			st.set_normal(Vector3.UP)
			st.set_uv(uvs[i])
			st.add_vertex(pts[i])
	var mesh := st.commit()
	var sh := Shader.new()
	sh.code = shader_code
	var m := ShaderMaterial.new()
	m.shader = sh
	mesh.surface_set_material(0, m)
	_detail_meshes[key] = mesh
	return mesh


func _tuft_mesh() -> Mesh:
	return _crossed_quads(0.46, 0.25, """
shader_type spatial;
render_mode cull_disabled, shadows_disabled;
varying float tip;
void vertex() {
	tip = 1.0 - UV.y;
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX.x += sin(TIME * 1.6 + w.x * 0.9 + w.z * 0.6) * 0.035 * tip;
	NORMAL = vec3(0.0, 1.0, 0.0);
}
float h1(float p) { return fract(sin(p * 127.1) * 43758.5453); }
void fragment() {
	// Seven blades, each its own height and lean, tapering to a point.
	float a = 0.0;
	for (int i = 0; i < 7; i++) {
		float fi = float(i);
		float cx = (fi + 0.5) / 7.0 + (h1(fi) - 0.5) * 0.08;
		float top = 0.45 + h1(fi + 7.0) * 0.55;
		float t = (1.0 - UV.y) / top;
		float lean = (h1(fi + 3.0) - 0.5) * 0.22 * t * t;
		float half_w = 0.05 * (1.0 - t);
		a = max(a, step(abs(UV.x - cx - lean), half_w) * step(t, 1.0));
	}
	if (a < 0.5) { discard; }
	ALBEDO = COLOR.rgb * mix(0.8, 1.18, tip);
	// Lit like the lawn it grows from, whichever side of the blade faces you.
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	ROUGHNESS = 0.95;
	SPECULAR = 0.1;
}
""", "tuft")


func _flower_mesh() -> Mesh:
	return _crossed_quads(0.2, 0.3, """
shader_type spatial;
render_mode cull_disabled, shadows_disabled;
void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX.x += sin(TIME * 1.4 + w.x * 1.1 + w.z * 0.7) * 0.03 * (1.0 - UV.y);
	NORMAL = vec3(0.0, 1.0, 0.0);
}
void fragment() {
	vec2 p = UV - vec2(0.5, 0.26);
	p.y *= 0.67;
	float r = length(p);
	float petal = step(r, 0.2 + 0.05 * cos(atan(p.y, p.x) * 5.0));
	float heart = step(r, 0.06);
	float stem = step(abs(UV.x - 0.5), 0.035) * step(0.3, UV.y);
	if (petal + stem < 0.5) { discard; }
	vec3 c = mix(vec3(0.2, 0.42, 0.14), COLOR.rgb, petal);
	c = mix(c, vec3(1.0, 0.8, 0.2), heart);
	ALBEDO = c;
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	ROUGHNESS = 0.9;
}
""", "flower")


func _pebble_mesh() -> Mesh:
	if _detail_meshes.has("pebble"):
		return _detail_meshes["pebble"]
	var sm := SphereMesh.new()
	sm.radius = 0.11
	sm.height = 0.2
	sm.radial_segments = 7
	sm.rings = 4
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.roughness = 0.9
	sm.material = m
	_detail_meshes["pebble"] = sm
	return sm


## A boulder: a ball pushed about by noise, flat-shaded so it has chiselled faces. `size` is its
## rough width, height and depth. Used in clusters for cliffs and sea rocks.
func rock(pos: Vector3, size: Vector3, m: Material, seed := 1, rot := 0.0) -> MeshInstance3D:
	var fn := FastNoiseLite.new()
	fn.seed = seed
	fn.frequency = 0.9
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	var rings := 6
	var segs := 9
	var pts: Array = []
	for r in rings + 1:
		var row: Array = []
		var v := float(r) / rings
		for sgi in segs:
			var u := float(sgi) / segs
			var d := Vector3(sin(v * PI) * cos(u * TAU), cos(v * PI), sin(v * PI) * sin(u * TAU))
			var k := 1.0 + fn.get_noise_3dv(d * 1.6) * 0.42 + fn.get_noise_3dv(d * 4.0) * 0.12
			var p := d * k
			p.y = maxf(p.y, -0.55)          # sits flat on the ground
			row.append(p * size * 0.5)
		pts.append(row)
	for r in rings:
		for sgi in segs:
			var a: Vector3 = pts[r][sgi]
			var b: Vector3 = pts[r][(sgi + 1) % segs]
			var c: Vector3 = pts[r + 1][sgi]
			var d2: Vector3 = pts[r + 1][(sgi + 1) % segs]
			for v3 in [a, b, c, b, d2, c]:
				st.add_vertex(v3)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = m
	mi.position = pos
	mi.rotation.y = rot
	add_child(mi)
	return mi


# ------------------------------------------------------------------ environment

func _build_env() -> void:
	var we := WorldEnvironment.new()
	env = Environment.new()
	var sky := Sky.new()
	sky_mat = ShaderMaterial.new()
	sky_mat.shader = _sky_shader()
	sky.radiance_size = Sky.RADIANCE_SIZE_128
	sky.sky_material = sky_mat
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.glow_enabled = true
	env.glow_intensity = 0.8
	env.glow_bloom = 0.08
	env.glow_hdr_threshold = 0.9
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	env.fog_enabled = true
	env.fog_sky_affect = 0.15
	env.fog_aerial_perspective = 0.5
	env.volumetric_fog_density = 0.0035
	env.volumetric_fog_anisotropy = 0.6
	env.volumetric_fog_length = 80.0
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.1
	env.adjustment_contrast = 1.04
	Settings.tune_environment(env)
	we.environment = env
	add_child(we)
	sun = DirectionalLight3D.new()
	Settings.tune_sun(sun)
	add_child(sun)
	Settings.gfx_changed.connect(_on_gfx_changed)


func _on_gfx_changed() -> void:
	Settings.tune_environment(env)
	Settings.tune_sun(sun)


## The sky: a soft gradient, a sun with a halo, drifting-looking cloud banks lit from the sun's
## side, and stars at night. Still (nothing moves in it), so it costs nothing after the first frame.
static var _sky_sh: Shader


func _sky_shader() -> Shader:
	if _sky_sh == null:
		_sky_sh = Shader.new()
		_sky_sh.code = """
shader_type sky;
uniform vec3 top : source_color = vec3(0.2, 0.45, 0.85);
uniform vec3 horizon : source_color = vec3(0.72, 0.86, 0.96);
uniform vec3 ground : source_color = vec3(0.35, 0.38, 0.44);
uniform vec3 sun_col : source_color = vec3(1.0, 0.95, 0.85);
uniform vec3 cloud_col : source_color = vec3(1.0);
uniform vec3 cloud_shade : source_color = vec3(0.6, 0.7, 0.82);
uniform float cloud = 0.45;
uniform float stars = 0.0;
float h1(vec2 p) { uvec2 q = uvec2(ivec2(floor(p + 0.5))) * uvec2(1597334673u, 3812015801u); uint n = (q.x ^ q.y) * 1597334673u; return float(n >> 8u) * (1.0 / 16777216.0); }
float n2(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h1(i), h1(i + vec2(1.0, 0.0)), f.x), mix(h1(i + vec2(0.0, 1.0)), h1(i + vec2(1.0, 1.0)), f.x), f.y);
}
float fbm(vec2 p) {
	float v = 0.0; float a = 0.5;
	for (int i = 0; i < 5; i++) { v += n2(p) * a; p = p * 2.03 + vec2(13.1, 7.7); a *= 0.5; }
	return v;
}
void sky() {
	vec3 d = normalize(EYEDIR);
	float y = d.y;
	vec3 col = mix(horizon, top, pow(clamp(y, 0.0, 1.0), 0.5));
	if (y < 0.0) {
		col = mix(horizon * 0.9, ground, clamp(-y * 5.0, 0.0, 1.0));
	}
	float sd = 0.0;
	if (LIGHT0_ENABLED) {
		sd = max(dot(d, LIGHT0_DIRECTION), 0.0);
		col += sun_col * (pow(sd, 900.0) * 5.0 + pow(sd, 40.0) * 0.22 + pow(sd, 6.0) * 0.08);
	}
	if (y > 0.0) {
		if (stars > 0.01) {
			vec2 sp = d.xz / (y + 0.35) * 90.0;
			float st = step(0.9965, h1(floor(sp))) * smoothstep(0.02, 0.25, y);
			col += vec3(0.9, 0.95, 1.0) * st * stars * (0.5 + 0.5 * h1(floor(sp) + 3.0));
		}
		vec2 uv = d.xz / (y + 0.16) * 1.1;
#ifdef PHONE
		// (0.97.1) A phone's light levels: one cloud layer of three steps instead of three layers of
		// five (the sky is worked out for every point of it, every frame), lit from one side.
		float c = n2(uv + vec2(4.0, 1.5)) * 0.55 + n2(uv * 2.03 + vec2(17.1, 9.2)) * 0.3 + n2(uv * 4.1 + vec2(3.0, 21.0)) * 0.15;
		// (0.97.5) As much sky under cloud as the full sky has (this one showed a third less: the
		// S22's skies looked bare and bright next to a computer's).
		float m = smoothstep(1.0 - cloud - 0.08, 1.0 - cloud + 0.2, c * 0.9 + 0.2);
		float lit = clamp(0.55 + (c - 0.5) * 1.2, 0.0, 1.0);
#else
		float c = fbm(uv + vec2(4.0, 1.5));
		float wisps = fbm(uv * 2.7 + 11.0);
		float m = smoothstep(1.0 - cloud - 0.08, 1.0 - cloud + 0.2, c * 0.8 + wisps * 0.2 + 0.18);
		vec2 toward = LIGHT0_ENABLED ? LIGHT0_DIRECTION.xz : vec2(0.3, 0.2);
		float lit = clamp((c - fbm(uv + vec2(4.0, 1.5) + toward * 0.22)) * 3.5 + 0.55, 0.0, 1.0);
#endif
		vec3 cc = mix(cloud_shade, cloud_col, lit);
		cc += sun_col * pow(sd, 8.0) * 0.25;
		m *= smoothstep(0.0, 0.12, y);
		col = mix(col, cc, m * 0.94);
	}
	COLOR = col;
}
"""
		if Settings.device_lite():
			_sky_sh.code = _sky_sh.code.replace("shader_type sky;\n", "shader_type sky;\n#define PHONE\n")
	return _sky_sh


var _tree_mats: Array = []
var _water_mats: Array = []
var _pool_mats: Array = []


## Each world has its own color: the Academy bright and warm, Domino rich with deeper shadows,
## Satellite dusty and drained, the cities of the future clean and cool.
func grade(district_key: String) -> void:
	var g: Array = {"academy": [1.16, 1.04, 1.0], "domino": [1.1, 1.08, 0.98], "satellite": [0.9, 1.1, 0.96],
			"newdomino": [1.06, 1.05, 1.02], "heartland": [1.2, 1.02, 1.04]}.get(district_key, [1.1, 1.04, 1.0])
	env.adjustment_enabled = true
	env.adjustment_saturation = float(g[0]) * float(fplus_look()["sat"])
	env.adjustment_contrast = float(g[1]) * float(fplus_look()["con"])
	env.adjustment_brightness = g[2]


## Light spilling out of a shop front onto the pavement: a soft pool that fades with distance
## from the window, lit only when the windows are.
func light_pool(at: Vector3, width: float, depth: float, col: Color, yaw := 0.0) -> void:
	var sh: Shader
	if has_meta("pool_shader"):
		sh = get_meta("pool_shader")
	else:
		sh = Shader.new()
		sh.code = """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, cull_disabled;
uniform vec3 tint : source_color = vec3(1.0, 0.8, 0.5);
uniform float power = 1.0;
void fragment() {
	float along = 1.0 - smoothstep(0.25, 0.5, abs(UV.x - 0.5));
	float outw = pow(1.0 - UV.y, 1.6);
	ALBEDO = tint;
	ALPHA = along * outw * 0.42 * power;
}
"""
		set_meta("pool_shader", sh)
	var m := ShaderMaterial.new()
	m.shader = sh
	m.set_shader_parameter("tint", col)
	var q := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(width, depth)
	q.mesh = pm
	q.material_override = m
	q.position = at
	q.rotation.y = yaw
	q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(q)
	_pool_mats.append(m)


func apply_tod(t: String) -> void:
	tod = t if TOD_LOOK.has(t) else "night"
	var L: Dictionary = (TOD_LOOK[tod] as Dictionary).duplicate()
	L["more"] = TOD_MORE[tod]
	_apply_look(L)


## Somewhere between two looks (the clock moving from one part of the day to the next).
## `k` 0 is all `a`, 1 is all `b`. The named time of day is whichever is closer.
func apply_mix(a: String, b: String, k: float) -> void:
	if not TOD_LOOK.has(a) or not TOD_LOOK.has(b) or a == b or k <= 0.001:
		if tod != a or _mixed:
			_mixed = false
			apply_tod(a)
		return
	_mixed = true
	tod = b if k >= 0.5 else a
	var A: Dictionary = TOD_LOOK[a]
	var B: Dictionary = TOD_LOOK[b]
	var L := {}
	for key in A:
		var va = A[key]
		var vb = B[key]
		if va is Color:
			L[key] = (va as Color).lerp(vb, k)
		elif va is Vector3:
			L[key] = (va as Vector3).lerp(vb, k)
		else:
			L[key] = lerpf(float(va), float(vb), k)
	var ma: Array = TOD_MORE[a]
	var mb: Array = TOD_MORE[b]
	L["more"] = [lerpf(ma[0], mb[0], k), lerpf(ma[1], mb[1], k), lerpf(ma[2], mb[2], k)]
	_apply_look(L)


## Only the sun's place in the sky, every frame while the hour is turning. (The rest of the look
## changes four times a second, which is plenty for colors; but a sun that moves in steps makes
## every shadow edge in town hop along with it.)
func sun_mix(a: String, b: String, k: float) -> void:
	if sun == null or not TOD_LOOK.has(a) or not TOD_LOOK.has(b) or a == b:
		return
	sun.rotation_degrees = (TOD_LOOK[a]["sun_rot"] as Vector3).lerp(TOD_LOOK[b]["sun_rot"], clampf(k, 0.0, 1.0))


## The full renderer (Forward+) works out light the true way, where twice the light is not
## twice as bright on screen; the hours of the day were tuned on the light renderer, which
## does simpler sums. With the same numbers Forward+ came out with dull sunlit ground and grey
## shade. These bring it to the same picture: a stronger sun, a touch less fill and haze, and
## the film curve that keeps bright colors colorful. All 1.0 on the light renderer.
## (Checked in pictures with software Vulkan, next to the light renderer. See also ShaderFix.)
const FPLUS_LOOK := {"amb": 0.9, "sun": 2.2, "fog": 0.8, "exp": 1.0, "sky": 1.0, "con": 1.0, "sat": 1.08, "tm": 1, "white": 4.0, "night": 1.6}
static var _fp := {}


const GL_PHONE_LOOK := {"amb": 0.82, "sun": 1.0, "fog": 1.0, "exp": 0.9, "sky": 1.0, "con": 1.1, "sat": 1.04}


static func fplus_look() -> Dictionary:
	if _fp.is_empty():
		_fp = {"amb": 1.0, "sun": 1.0, "fog": 1.0, "exp": 1.0, "sky": 1.0, "con": 1.0, "sat": 1.0}
		if RenderingServer.get_current_rendering_method() == "forward_plus":
			_fp = FPLUS_LOOK.duplicate()
		elif Device.mobile() and RenderingServer.get_current_rendering_method() == "gl_compatibility":
			# (0.97.5) Android's OpenGL picture, next to a computer's: brighter and flatter (no light
			# in the air, no shading in corners). A little less fill light and a little more contrast.
			_fp = GL_PHONE_LOOK.duplicate()
		for a in OS.get_cmdline_user_args():
			if a.begins_with("--fplook="):          # dev: try values, e.g. --fplook=amb:0.5,sun:1.3
				for kv in a.substr(9).split(","):
					_fp[kv.get_slice(":", 0)] = float(kv.get_slice(":", 1))
	return _fp


var _mixed := false
var _look_now := {}
## Called after every change of look (the weather dims the hour from here).
var look_hook: Callable


## Put the current look on again (after something that sits on top of it changed).
func refresh_look() -> void:
	if not _look_now.is_empty():
		_apply_look(_look_now)


func _apply_look(L: Dictionary) -> void:
	_look_now = L
	var more: Array = L.get("more", TOD_MORE.get(tod, [1.0, 1.0, 0.45]))
	sky_mat.set_shader_parameter("top", L["top"])
	sky_mat.set_shader_parameter("horizon", L["horizon"])
	sky_mat.set_shader_parameter("ground", L["ground"])
	sky_mat.set_shader_parameter("sun_col", L["sun"])
	sky_mat.set_shader_parameter("cloud", L["cloud"])
	sky_mat.set_shader_parameter("cloud_col", L["cloud_col"])
	sky_mat.set_shader_parameter("cloud_shade", L["cloud_shade"])
	sky_mat.set_shader_parameter("stars", L["stars"])
	sun.shadow_opacity = L["shadow"]
	for tm in _tree_mats:
		(tm as ShaderMaterial).set_shader_parameter("night_lift", L["lift"])
	for pmat in _pool_mats:
		(pmat as ShaderMaterial).set_shader_parameter("power", L["windows"])
	for wm in _water_mats:
		(wm as ShaderMaterial).set_shader_parameter("lum", more[0])
	sun.light_color = L["sun"]
	sun.rotation_degrees = L["sun_rot"]
	var fp := fplus_look()
	sun.light_energy = float(L["sun_e"]) * float(fp["sun"])
	# At night the sky itself is nearly black, so the fill light it gives is too: walls would go
	# to pure black between the lit windows on the full renderer. `night` lifts it back.
	env.ambient_light_energy = float(L["amb"]) * float(fp["amb"]) * (1.0 + float(fp.get("night", 0.0)) * float(L["stars"]))
	env.fog_light_color = L["fog"]
	env.fog_density = float(L["fog_d"]) * float(fp["fog"])
	if env.fog_mode == Environment.FOG_MODE_DEPTH:
		env.fog_density = 1.0      # (0.97.0: a phone's haze at the end of the world: full by its far end)
	env.volumetric_fog_albedo = (L["fog"] as Color).lightened(0.4)
	env.tonemap_exposure = float(L["exposure"]) * float(fp["exp"])
	env.ambient_light_sky_contribution = float(fp["sky"])
	env.tonemap_mode = [Environment.TONE_MAPPER_AGX, Environment.TONE_MAPPER_FILMIC, Environment.TONE_MAPPER_ACES, Environment.TONE_MAPPER_LINEAR][clampi(int(fp.get("tm", 0)), 0, 3)]
	env.tonemap_white = float(fp.get("white", 1.0))
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY if float(fp.get("refl", 1.0)) > 0.5 else Environment.REFLECTION_SOURCE_DISABLED
	env.ambient_light_color = (L["horizon"] as Color).lerp(L["top"], 0.5)
	for m in _window_mats:
		m.set_shader_parameter("glow_strength", L["windows"])
		m.set_shader_parameter("day", more[1])
	var lamps_on: bool = float(L["lamps"]) > 0.02
	for l in _lamp_lights:
		l.light_energy = 2.4 * float(L["lamps"])
		l.set_meta("want", lamps_on)
		l.visible = lamps_on and not l.get_meta("far", false)
	for b in _lamp_bulbs:
		b.emission_energy_multiplier = 0.2 + 4.0 * float(L["lamps"])
	for n in _neon:
		var c: Color = n[2]
		var lab: Label3D = n[0]
		lab.modulate = Color(c.r, c.g, c.b) * (0.8 + 1.6 * float(L["neon"]))
		(n[1] as OmniLight3D).light_energy = 1.8 * float(L["neon"])
	var road: ShaderMaterial = get_meta("road_mat") if has_meta("road_mat") else null
	if road:
		road.set_shader_parameter("wet", more[2])
	_after_look()
	if look_hook.is_valid():
		look_hook.call()


## For the other builders: what else changes with the hour.
func _after_look() -> void:
	pass


# ------------------------------------------------------------------ ground

## Driven-on ground: asphalt by default, any dark ground with `tint` (a raw color, as numbers).
func _road_material(tint := Vector3(0.055, 0.056, 0.065), wet := 1.0) -> ShaderMaterial:
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
uniform float wet = 1.0;
uniform float lanes = 0.0;
uniform vec3 tint = vec3(0.055, 0.056, 0.065);
varying vec3 wp;
float h(vec2 p) { uvec2 q = uvec2(ivec2(floor(p + 0.5))) * uvec2(1597334673u, 3812015801u); uint n = (q.x ^ q.y) * 1597334673u; return float(n >> 8u) * (1.0 / 16777216.0); }
float n(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y);
}
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float fw = length(fwidth(wp.xz));
	float near = 1.0 - smoothstep(0.02, 0.09, fw);
	float mid = 1.0 - smoothstep(0.05, 0.3, fw);
	float grain = mix(0.5, n(wp.xz * 9.0) * 0.5 + n(wp.xz * 31.0) * 0.5, near);
	float patches = n(wp.xz * 0.35);
	float big = n(wp.xz * 0.07 + 3.1);
	float puddle = smoothstep(0.64, 0.7, n(wp.xz * 0.22 + 7.3) * 0.7 + patches * 0.3) * wet;
	vec3 base = tint * (0.76 + grain * 0.5) * (0.78 + patches * 0.3 + big * 0.2);
	// A street that has been driven on: paler bands where the tires run, dirt in the gutters,
	// darker squares where it was dug up and filled, and fine cracks wandering across.
	float ax = abs(wp.x);
	float az = abs(wp.z);
	float ns = step(ax, 6.0);
	float ew = step(az, 6.0);
	float tx = (exp(-pow((ax - 1.7) / 0.5, 2.0)) + exp(-pow((ax - 4.3) / 0.5, 2.0))) * ns;
	float tz = (exp(-pow((az - 1.7) / 0.5, 2.0)) + exp(-pow((az - 4.3) / 0.5, 2.0))) * ew;
	float tracks = clamp(max(tx, tz), 0.0, 1.0) * (0.55 + 0.45 * n(wp.xz * 0.8)) * lanes;
	float gut = (smoothstep(5.0, 6.0, ax) * ns * step(6.0, az) + smoothstep(5.0, 6.0, az) * ew * step(6.0, ax)) * lanes;
	base = mix(base, base * 1.5 + 0.012, tracks * 0.5);
	base *= 1.0 - 0.32 * gut * (0.6 + 0.4 * n(wp.xz * 2.3));
	vec2 rp = wp.xz / 5.0;
	vec2 rid = floor(rp);
	vec2 rf = fract(rp);
	vec2 pc = vec2(0.3 + 0.4 * h(rid + 1.0), 0.3 + 0.4 * h(rid + 2.0));
	vec2 ps = vec2(0.12 + 0.2 * h(rid + 5.0), 0.1 + 0.16 * h(rid + 6.0));
	float rpatch = step(0.84, h(rid + 4.0)) * step(abs(rf.x - pc.x), ps.x) * step(abs(rf.y - pc.y), ps.y) * mid;
	base = mix(base, tint * 0.58 * (0.85 + grain * 0.3), rpatch * 0.75);
	vec2 cp = wp.xz * 0.42 + vec2(n(wp.xz * 0.55), n(wp.xz * 0.55 + 9.0)) * 1.3;
	vec2 cf = abs(fract(cp) - 0.5);
	float crack = (1.0 - smoothstep(0.0, 0.012 + fw * 0.5, min(cf.x, cf.y))) * step(0.5, h(floor(cp) + 2.0)) * mid;
	base *= 1.0 - 0.5 * crack;
	base += vec3(0.045) * step(0.93, n(wp.xz * 47.0)) * near;
	// (A puddle is only a little glossier: a mirror-flat one shows the night sky as a black hole
	// in the street where there is no reflection to give it.)
	ALBEDO = mix(base, base * 0.88, puddle);
	ROUGHNESS = mix(mix(0.82, 0.55, wet * 0.4), 0.3, puddle);
	SPECULAR = mix(0.4, 0.55, puddle);
	NORMAL_MAP = vec3(0.5 + (grain - 0.5) * 0.12 * (1.0 - puddle), 0.5, 1.0);
}
"""
	var m := ShaderMaterial.new()
	m.shader = sh
	m.set_shader_parameter("tint", tint)
	m.set_shader_parameter("wet", wet)
	return m


func _tile_material(base: Color, tile: float) -> ShaderMaterial:
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
uniform vec4 base : source_color;
uniform float tile = 1.2;
varying vec3 wp;
float h(vec2 p) { uvec2 q = uvec2(ivec2(floor(p + 0.5))) * uvec2(1597334673u, 3812015801u); uint n = (q.x ^ q.y) * 1597334673u; return float(n >> 8u) * (1.0 / 16777216.0); }
float n(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1.0, 0.0)), f.x), mix(h(i + vec2(0.0, 1.0)), h(i + vec2(1.0, 1.0)), f.x), f.y);
}
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 g = wp.xz / tile;
	vec2 f = fract(g);
	vec2 id = floor(g);
	float fw = max(fwidth(g.x), fwidth(g.y));
	float fine = 1.0 - smoothstep(0.012, 0.06, fw);
	float midd = 1.0 - smoothstep(0.2, 0.6, fw);
	float line = (1.0 - step(0.035, f.x) * step(0.035, f.y)) * fine;
	// Slabs that are not all the same: each a shade of its own, the odd one replaced with a
	// newer, warmer stone, soft stains over the lot, a hairline crack across a few.
	float v = (h(id) - 0.5) * 0.2 * midd;
	float newer = step(0.92, h(id + 7.0)) * midd;
	float stain = smoothstep(0.55, 0.85, n(wp.xz * 0.45 + 4.0)) * 0.14;
	float worn = n(wp.xz * 0.11) * 0.12;
	float crack = step(0.9, h(id + 13.0)) * (1.0 - smoothstep(0.0, 0.02 + fw, abs(f.y - (0.3 + 0.4 * f.x + 0.06 * sin(f.x * 19.0))))) * fine;
	float speck = (n(wp.xz * 38.0) - 0.5) * 0.08 * fine;
	vec3 col = base.rgb * (0.94 + v - stain - worn + speck);
	col = mix(col, col * vec3(1.12, 1.06, 0.96), newer);
	col *= mix(1.0, 0.5, line);
	col *= 1.0 - 0.45 * crack;
	ALBEDO = col;
	ROUGHNESS = mix(0.72, 0.92, line);
}
"""
	var m := ShaderMaterial.new()
	m.shader = sh
	m.set_shader_parameter("base", base)
	m.set_shader_parameter("tile", tile)
	return m


func _build_ground() -> void:
	var road := _road_material()
	road.set_shader_parameter("lanes", 1.0)      # two streets crossing at the middle, 12 m wide
	set_meta("road_mat", road)
	box(Vector3(140, 0.2, 140), Vector3(0, -0.1, 0), road)
	var walk := _tile_material(Color(0.42, 0.41, 0.44), 1.2)
	var curb := mat(Color(0.55, 0.55, 0.58), 0.7)
	for qx in [-1, 1]:
		for qz in [-1, 1]:
			box(Vector3(31, 0.16, 31), Vector3(qx * 21.5, 0.08, qz * 21.5), walk, false)
			# Curbs along the road edges
			box(Vector3(31, 0.18, 0.25), Vector3(qx * 21.5, 0.09, qz * 6.1), curb, false)
			box(Vector3(0.25, 0.18, 31), Vector3(qx * 6.1, 0.09, qz * 21.5), curb, false)
	var paint := mat(Color(0.92, 0.92, 0.88), 0.55)
	var yellow := mat(Color(0.95, 0.75, 0.2), 0.55)
	for i in range(-6, 7):
		if absi(i) <= 1:
			continue
		box(Vector3(2.4, 0.02, 0.16), Vector3(i * 5.0, 0.012, 0.0), yellow, false)
		box(Vector3(0.16, 0.02, 2.4), Vector3(0.0, 0.012, i * 5.0), yellow, false)
	for k in range(-4, 5):
		for side in [-1, 1]:
			box(Vector3(0.55, 0.02, 2.6), Vector3(k * 1.05, 0.012, side * 7.4), paint, false)
			box(Vector3(2.6, 0.02, 0.55), Vector3(side * 7.4, 0.012, k * 1.05), paint, false)
	# Glowing duel emblem in the middle of the crossing.
	for rr in [[2.6, 2.8, 2.5], [3.4, 3.48, 1.2]]:
		var ring := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = rr[0]
		tm.outer_radius = rr[1]
		tm.rings = 64
		ring.mesh = tm
		ring.material_override = glow_mat(theme["accent"], rr[2])
		ring.scale = Vector3(1, 0.04, 1)
		ring.position.y = 0.02
		add_child(ring)


# ------------------------------------------------------------------ buildings

## Lawn: patches, mowing stripes and fine blades, so grass never reads as one flat color.
func grass_material(bright := 1.0) -> ShaderMaterial:
	var sh: Shader
	if has_meta("grass_shader"):
		sh = get_meta("grass_shader")
	else:
		sh = Shader.new()
		sh.code = """
shader_type spatial;
uniform float bright = 1.0;
varying vec3 wp;
float h(vec2 p) { uvec2 q = uvec2(ivec2(floor(p + 0.5))) * uvec2(1597334673u, 3812015801u); uint n = (q.x ^ q.y) * 1597334673u; return float(n >> 8u) * (1.0 / 16777216.0); }
float n(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1.0, 0.0)), f.x), mix(h(i + vec2(0.0, 1.0)), h(i + vec2(1.0, 1.0)), f.x), f.y);
}
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	// Soft patches of lighter and darker lawn, mowing stripes, and fine blades up close.
	float patch = smoothstep(0.22, 0.78, n(wp.xz * 0.35) * 0.6 + n(wp.xz * 1.4) * 0.4);
	patch = patch * 0.75 + n(wp.xz * 0.08 + 5.0) * 0.25;
	float stripe = smoothstep(0.35, 0.65, 0.5 + 0.5 * sin(wp.x * 2.2));
	float fw = length(fwidth(wp.xz));
	float blades = mix(0.25, n(wp.xz * vec2(60.0, 14.0)) * n(wp.xz * vec2(13.0, 55.0)), 1.0 - smoothstep(0.006, 0.03, fw));
	vec3 dark = vec3(0.09, 0.24, 0.09) * bright;
	vec3 light = vec3(0.24, 0.44, 0.13) * bright;
	vec3 col = mix(dark, light, patch * 0.72 + stripe * 0.2);
	col *= 0.82 + blades * 0.5;
	// Worn, drier spots and clumps of darker growth, seen from a few steps away.
	float dry = smoothstep(0.72, 0.9, n(wp.xz * 0.6 + 11.0));
	col = mix(col, col * vec3(1.25, 1.12, 0.7), dry * 0.45);
	col *= 1.0 - 0.22 * smoothstep(0.6, 0.85, n(wp.xz * 2.7 + 3.0)) * (1.0 - smoothstep(0.03, 0.2, fw));
	// Daisies.
	vec2 dz = wp.xz * 5.0;
	float daisy = step(0.985, h(floor(dz) + 19.0)) * (1.0 - smoothstep(0.05, 0.12, length(fract(dz) - 0.5))) * (1.0 - smoothstep(0.012, 0.04, fw));
	col = mix(col, vec3(0.9, 0.9, 0.82), daisy * 0.85);
	// A few clover-yellow flecks.
	col += vec3(0.5, 0.45, 0.1) * step(0.985, h(floor(wp.xz * 9.0))) * 0.5 * (1.0 - smoothstep(0.02, 0.08, fw));
	ALBEDO = col;
	ROUGHNESS = 0.95;
}
"""
		set_meta("grass_shader", sh)
	var m := ShaderMaterial.new()
	m.shader = sh
	m.set_shader_parameter("bright", bright)
	return m


func window_material(tint: Color, seed: float, storefront: Color) -> ShaderMaterial:
	var sh: Shader
	if has_meta("win_shader"):
		sh = get_meta("win_shader")
	else:
		sh = Shader.new()
		sh.code = """
shader_type spatial;
uniform vec4 wall : source_color = vec4(0.2, 0.2, 0.24, 1.0);
uniform vec4 glow : source_color = vec4(1.0, 0.8, 0.5, 1.0);
uniform vec4 shop : source_color = vec4(0.4, 0.9, 1.0, 1.0);
uniform float seed = 0.0;
uniform float glow_strength = 1.0;
uniform float day = 0.0;
uniform float style = 0.0;
varying vec3 wp;
varying vec3 wn;
float h(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233)) + seed) * 43758.5453); }
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz); }
void fragment() {
	float u = abs(wn.x) > 0.5 ? wp.z : wp.x;
	// How much wall one pixel covers. Detail finer than that is faded out instead of being
	// left to sparkle and crawl as the camera moves.
	float fw = max(fwidth(u), fwidth(wp.y));
	float fine = 1.0 - smoothstep(0.02, 0.07, fw);
	float mid = 1.0 - smoothstep(0.05, 0.18, fw);
	vec3 col = wall.rgb;
	// Brick/concrete texture: running bond for style 0, panels for style 1
	vec2 b = vec2(u / (style > 0.5 ? 1.6 : 0.5), wp.y / (style > 0.5 ? 1.2 : 0.25));
	b.x += style > 0.5 ? 0.0 : step(1.0, mod(floor(b.y), 2.0)) * 0.5;
	vec2 bf = fract(b);
	float mortar = (1.0 - step(0.06, bf.x) * step(0.08, bf.y)) * fine;
	col *= mix(0.97, (0.9 + h(floor(b)) * 0.18) * mix(1.0, 0.7, mortar), max(fine, mid * 0.5));
	// Floor bands
	float band = step(fract(wp.y / 3.2), 0.07) * mid;
	col = mix(col, wall.rgb * 0.55, band);
	float rough = 0.85;
	float metal = 0.0;
	float hgt = -mortar * 0.25 - band * 0.2;
	vec3 emit = vec3(0.0);
	if (abs(wn.y) < 0.5) {
		if (wp.y < 3.3) {
			// Ground floor: shop windows with a sign strip
			float sx = fract(u / 4.0);
			float pane = step(0.08, sx) * step(sx, 0.92) * step(0.25, wp.y) * step(wp.y, 2.4);
			float strip = step(2.6, wp.y) * step(wp.y, 3.0) * step(0.08, sx) * step(sx, 0.92);
			col = mix(col, vec3(0.05, 0.06, 0.08), pane);
			// Behind the glass: a lit back wall, three shelves and what stands on them, each shop
			// with its own goods. Seen by day too; at night it is what lights the pavement.
			float bay0 = floor(u / 4.0);
			float px = clamp((sx - 0.11) / 0.78, 0.0, 1.0);
			float py = clamp((wp.y - 0.32) / 2.01, 0.0, 1.0);
			float inner_p = step(0.11, sx) * step(sx, 0.89) * step(0.32, wp.y) * step(wp.y, 2.33);
			vec3 inside = mix(shop.rgb, vec3(1.0, 0.9, 0.74), 0.7) * (0.3 + 0.55 * py);
			float sy = py * 2.9 + 0.06;
			float ry = fract(sy);
			float shelf_i = floor(sy);
			float board = step(ry, 0.06);
			float ix = floor(px * 9.0);
			float fx2 = fract(px * 9.0);
			float item_h = 0.3 + 0.5 * h(vec2(ix + bay0 * 13.0, shelf_i + 40.0));
			float item = step(0.14, fx2) * step(fx2, 0.86) * step(0.06, ry) * step(ry, 0.06 + item_h * 0.8) * step(0.22, h(vec2(ix + bay0 * 7.0, shelf_i + 3.0)));
			vec3 item_col = 0.3 + 0.7 * vec3(h(vec2(ix, shelf_i + bay0)), h(vec2(ix + 5.0, shelf_i + bay0 + 1.0)), h(vec2(ix + 9.0, shelf_i + bay0 + 2.0)));
			inside = mix(inside, vec3(0.2, 0.16, 0.13), board * mid);
			inside = mix(inside, item_col * (0.45 + 0.4 * py), item * mid);
			float shop_on = step(0.3, h(floor(vec2(u / 4.0, 3.0))));
			// By day every shop is open; after dark some have closed and stand unlit.
			float open_k = max(shop_on, day * 0.85);
			col = mix(col, inside * mix(0.16, 0.5, open_k), inner_p);
			emit += inside * inner_p * open_k * (0.2 + glow_strength * 0.55);
			// The street in the glass: sky across the top of the pane and a slanted sheen.
			float sheen = smoothstep(0.5, 1.0, py) * 0.3 + 0.1 * smoothstep(0.42, 0.5, fract(px * 1.3 + py * 0.55)) * (1.0 - smoothstep(0.5, 0.58, fract(px * 1.3 + py * 0.55)));
			col = mix(col, vec3(0.5, 0.64, 0.82), sheen * day * inner_p);
			rough = mix(rough, 0.14, pane);
			metal = pane * 0.2;
			hgt = -pane * 0.6;
			float on = step(0.3, h(floor(vec2(u / 4.0, 3.0))));
			emit += shop.rgb * pane * on * (0.06 + glow_strength * 0.3) * 0.6;
			emit += shop.rgb * strip * (0.2 + glow_strength * 1.6);
			col = mix(col, shop.rgb * 0.5, strip);
			// A striped awning lip over the windows and a dark plinth along the pavement.
			float awn = step(2.4, wp.y) * step(wp.y, 2.6) * step(0.08, sx) * step(sx, 0.92);
			col = mix(col, mix(shop.rgb * 0.8, vec3(0.92), mix(0.5, step(0.5, fract(u / 0.5)), mid)), awn);
			col = mix(col, wall.rgb * 0.4, step(wp.y, 0.25));
			// Window frames, and a door in every third bay.
			float fr = mid * pane * (1.0 - step(0.11, sx) * step(sx, 0.89) * step(0.32, wp.y) * step(wp.y, 2.33));
			col = mix(col, vec3(0.16, 0.17, 0.2), fr);
			float bay = floor(u / 4.0);
			float door = step(0.66, h(vec2(bay, 7.0))) * step(0.36, sx) * step(sx, 0.64) * step(0.25, wp.y) * step(wp.y, 2.3);
			col = mix(col, shop.rgb * 0.22 + 0.04, door);
			col = mix(col, vec3(0.8, 0.7, 0.4), door * step(abs(sx - 0.6), 0.008) * step(abs(wp.y - 1.2), 0.12));
			emit *= 1.0 - door * 0.8;
		} else {
			vec2 g = vec2(u / 1.7, wp.y / 3.2);
			vec2 cell = floor(g);
			vec2 f = fract(g);
			// A pilaster every third bay breaks up the wall.
			float pil = step(fract(u / 5.1), 0.07) * mid;
			col = mix(col, wall.rgb * 1.18 + 0.02, pil);
			float wx0 = 0.16; float wx1 = 0.84; float wy0 = 0.24; float wy1 = 0.84;
			// Soft edges one pixel wide, so window outlines never stair-step or twinkle.
			float ax = clamp(fwidth(g.x), 0.0005, 0.25);
			float ay = clamp(fwidth(g.y), 0.0005, 0.25);
			float open = smoothstep(wx0 - ax, wx0 + ax, f.x) * smoothstep(wx1 + ax, wx1 - ax, f.x) * smoothstep(wy0 - ay, wy0 + ay, f.y) * smoothstep(wy1 + ay, wy1 - ay, f.y);
			float inner = smoothstep(wx0 + 0.045 - ax, wx0 + 0.045 + ax, f.x) * smoothstep(wx1 - 0.045 + ax, wx1 - 0.045 - ax, f.x) * smoothstep(wy0 + 0.03 - ay, wy0 + 0.03 + ay, f.y) * smoothstep(wy1 - 0.03 + ay, wy1 - 0.03 - ay, f.y);
			// Far away, windows melt into the wall instead of flickering.
			float far_fade = 1.0 - smoothstep(0.35, 0.9, max(ax, ay) * 2.0);
			open *= far_fade;
			inner *= far_fade;
			float frame = open * (1.0 - inner);
			float glass = open * inner;
			// Mullions: one down the middle, and on some windows one across.
			float mull = glass * mid * max(step(abs(f.x - 0.5), 0.014), step(abs(f.y - 0.58), 0.011) * step(0.5, h(cell + 9.0)));
			// A sill under every window and the rain streaks below it.
			float sill = step(wx0 - 0.04, f.x) * step(f.x, wx1 + 0.04) * step(wy0 - 0.055, f.y) * step(f.y, wy0) * mid * far_fade;
			float stain = step(wx0, f.x) * step(f.x, wx1) * step(f.y, wy0 - 0.055) * (f.y / (wy0 - 0.055));
			col *= 1.0 - 0.16 * stain * h(cell + 21.0);
			// Blinds pulled part of the way down on some of them.
			float bl = h(cell + 11.0);
			float blinds = glass * step(wy1 - bl * 0.55 * (wy1 - wy0), f.y) * step(0.45, h(cell + 13.0));
			float lit = step(0.45, h(cell));
			vec3 sky = mix(vec3(0.05, 0.07, 0.12), vec3(0.45, 0.6, 0.8), day);
			vec3 gcol = sky * (0.6 + 0.4 * h(cell + 2.0)) * (0.75 + 0.6 * (f.y - wy0));
			col = mix(col, gcol, glass);
			col = mix(col, vec3(0.82, 0.8, 0.74) * (0.65 + 0.3 * h(cell + 17.0)), blinds);
			col = mix(col, wall.rgb * 1.45 + 0.07, frame);
			col = mix(col, wall.rgb * 1.3 + 0.05, sill);
			col = mix(col, wall.rgb * 1.3 + 0.1, mull);
			// The odd air conditioner hanging under a window.
			float ac = step(0.84, h(cell + 31.0)) * step(0.52, f.x) * step(f.x, 0.8) * step(0.05, f.y) * step(f.y, 0.185);
			ac *= mid;
			col = mix(col, vec3(0.74, 0.75, 0.77) * (0.8 + 0.2 * fine * step(0.5, fract(f.y * 60.0))), ac);
			// The glass sits back in the wall: the frame throws a shadow down its top and one side.
			float recess = max(smoothstep(wy1 - 0.1, wy1 - 0.03, f.y), smoothstep(wx0 + 0.11, wx0 + 0.045, f.x) * 0.8);
			col *= 1.0 - 0.42 * recess * glass;
			hgt = frame * 0.9 + sill * 1.3 + pil * 0.5 + mull * 0.5 - glass * 0.7 + ac * 1.6;
			rough = mix(rough, 0.16, glass * (1.0 - blinds));
			metal = mix(metal, 0.25, glass * (1.0 - blinds));
			float warmth = h(cell + 5.0);
			vec3 wc = mix(glow.rgb, vec3(0.7, 0.85, 1.0), step(0.75, warmth));
			emit += wc * glass * (1.0 - mull) * (1.0 - blinds * 0.55) * lit * glow_strength * (0.6 + h(cell + 3.1) * 1.4);
		}
		// Street grime: walls are darker near the pavement.
		col *= mix(0.78, 1.0, smoothstep(0.0, 5.0, wp.y));
	} else if (wn.y > 0.5) {
		col = wall.rgb * 0.45;
	}
	ALBEDO = col;
	ROUGHNESS = rough;
	METALLIC = metal;
	EMISSION = emit;
	// Relief the light can catch: frames and sills stand proud, glass and mortar sit back.
	vec3 dpx = dFdx(VERTEX);
	vec3 dpy = dFdy(VERTEX);
	vec3 r1 = cross(dpy, NORMAL);
	vec3 r2 = cross(NORMAL, dpx);
	float det = dot(dpx, r1);
	vec3 grad = sign(det) * (dFdx(hgt) * r1 + dFdy(hgt) * r2);
	float fade = clamp(1.0 - length(VERTEX) / 70.0, 0.0, 1.0);
	NORMAL = normalize(abs(det) * NORMAL - 0.03 * fade * grad);
}
"""
		set_meta("win_shader", sh)
	var m := ShaderMaterial.new()
	m.shader = sh
	m.set_shader_parameter("wall", tint)
	m.set_shader_parameter("seed", seed)
	m.set_shader_parameter("shop", storefront)
	m.set_shader_parameter("style", float(int(seed) % 2))
	m.set_shader_parameter("glow", Color(1.0, 0.8, 0.52))
	_window_mats.append(m)
	return m


## With `flats` it is a block people live in: pale walls, a balcony at nearly every window with
## washing and plants on it, a canopy over the way in, a water tank on the roof.
func building(pos: Vector3, size: Vector3, rng: RandomNumberGenerator, flats := false) -> void:
	var tints := [Color(0.42, 0.3, 0.26), Color(0.32, 0.32, 0.36), Color(0.5, 0.46, 0.4), Color(0.26, 0.3, 0.38), Color(0.55, 0.38, 0.3), Color(0.36, 0.38, 0.34)]
	if flats:
		tints = [Color(0.78, 0.72, 0.6), Color(0.7, 0.62, 0.58), Color(0.62, 0.68, 0.72), Color(0.74, 0.66, 0.52), Color(0.66, 0.7, 0.62)]
	var shops := [theme["accent"], theme["accent2"], Color("ff5a7a"), Color("5affc0"), Color("ffd060"), Color("7aa8ff")]
	var m := window_material(tints[rng.randi() % tints.size()], rng.randf() * 100.0 + float(rng.randi() % 2), shops[rng.randi() % shops.size()])
	box(size, pos + Vector3(0, size.y / 2.0, 0), m)
	# Street level: a shop on each long side with a canvas awning and a lit name board.
	var names := ["RAMEN", "BOOKS", "DUEL GEAR", "CAFE", "BAKERY", "RECORDS", "FLOWERS", "NOODLES", "TOYS", "TAILOR", "CAMERA", "TEA HOUSE", "BIKES", "CURRY", "COMICS", "HOBBY"]
	var along_x := size.x >= size.z
	for side: float in [-1.0, 1.0]:
		var shop_col: Color = shops[rng.randi() % shops.size()]
		var w := (size.x if along_x else size.z) * 0.72
		var out := (size.z if along_x else size.x) / 2.0
		var c := pos + (Vector3(0, 0, side * out) if along_x else Vector3(side * out, 0, 0))
		var awn := box(Vector3(w, 0.1, 1.1) if along_x else Vector3(1.1, 0.1, w), c + (Vector3(0, 2.72, side * 0.5) if along_x else Vector3(side * 0.5, 2.72, 0)),
			mat(shop_col.darkened(0.25), 0.85), false)
		if along_x:
			awn.rotation.x = side * 0.2
		else:
			awn.rotation.z = -side * 0.2
		var board := box(Vector3(w * 0.7, 0.62, 0.1) if along_x else Vector3(0.1, 0.62, w * 0.7), c + (Vector3(0, 3.55, side * 0.08) if along_x else Vector3(side * 0.08, 3.55, 0)),
			mat(Color(0.08, 0.09, 0.12), 0.6), false)
		board.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var rot := (0.0 if side > 0.0 else PI) if along_x else (PI / 2.0 if side > 0.0 else -PI / 2.0)
		if make_solid and pos.y > -1.0:
			# PlaneMesh UV.y runs along local +Z: turn the pool so its bright edge is at the wall.
			light_pool(c + (Vector3(0, 0.19, side * 1.5) if along_x else Vector3(side * 1.5, 0.19, 0)), w, 3.0, shop_col.lerp(Color(1.0, 0.9, 0.7), 0.5), rot)
		var sign := neon_sign(names[rng.randi() % names.size()], c + (Vector3(0, 3.55, side * 0.15) if along_x else Vector3(side * 0.15, 3.55, 0)), shop_col.lightened(0.3), 44, rot, false)
		sign.pixel_size = 0.008
	if make_solid and pos.y > -1.0:
		_dress_building(pos, size, rng, shops[rng.randi() % shops.size()], flats)
	elif far_batch != null:
		# Far off, across the water: no balconies to see from here, but a cornice that stands out
		# against the sky, a ledge part way up and piers on the corners, so it is not a cut-out.
		if _far_stone == null:
			_far_stone = mat(Color(0.66, 0.63, 0.6), 0.85)
		var top := pos + Vector3(0, size.y, 0)
		far_batch.add(Vector3(size.x + 1.0, 0.6, size.z + 1.0), top + Vector3(0, -0.5, 0), _far_stone)
		far_batch.add(Vector3(size.x + 0.5, 0.35, size.z + 0.5), pos + Vector3(0, floorf(size.y * 0.55 / 3.2) * 3.2, 0), _far_stone)
		for sx: float in [-1.0, 1.0]:
			for sz: float in [-1.0, 1.0]:
				far_batch.add(Vector3(0.7, size.y - 0.8, 0.7), pos + Vector3(sx * (size.x * 0.5 - 0.1), size.y * 0.5 - 0.4, sz * (size.z * 0.5 - 0.1)), _far_stone)
	# Roof: parapet, AC units, water tank or antenna
	var roof := pos + Vector3(0, size.y, 0)
	var trim := mat(Color(0.25, 0.25, 0.28), 0.8)
	box(Vector3(size.x + 0.3, 0.5, 0.3), roof + Vector3(0, 0.25, size.z / 2.0), trim, false)
	box(Vector3(size.x + 0.3, 0.5, 0.3), roof + Vector3(0, 0.25, -size.z / 2.0), trim, false)
	box(Vector3(0.3, 0.5, size.z), roof + Vector3(size.x / 2.0, 0.25, 0), trim, false)
	box(Vector3(0.3, 0.5, size.z), roof + Vector3(-size.x / 2.0, 0.25, 0), trim, false)
	var metal := mat(Color(0.6, 0.62, 0.66), 0.4, 0.6)
	for i in rng.randi_range(1, 3):
		box(Vector3(1.2, 0.8, 1.0), roof + Vector3(rng.randf_range(-size.x / 3, size.x / 3), 0.4, rng.randf_range(-size.z / 3, size.z / 3)), metal, false)
	match 0 if flats else rng.randi() % 3:
		0:
			var tank := roof + Vector3(size.x * 0.2, 0, -size.z * 0.15)
			for lx in [-0.6, 0.6]:
				for lz in [-0.6, 0.6]:
					cyl(0.06, 0.06, 1.6, tank + Vector3(lx, 0.8, lz), trim)
			cyl(1.0, 1.0, 1.8, tank + Vector3(0, 2.5, 0), mat(Color(0.45, 0.32, 0.22), 0.9))
			cyl(0.0, 1.05, 0.6, tank + Vector3(0, 3.7, 0), mat(Color(0.3, 0.22, 0.16), 0.9))
		1:
			cyl(0.05, 0.08, 6.0, roof + Vector3(-size.x * 0.25, 3.0, size.z * 0.2), metal)
			var tip := glow_mat(Color(1, 0.2, 0.2), 6.0)
			var b := MeshInstance3D.new()
			var sm := SphereMesh.new()
			sm.radius = 0.15
			sm.height = 0.3
			b.mesh = sm
			b.material_override = tip
			b.position = roof + Vector3(-size.x * 0.25, 6.1, size.z * 0.2)
			add_child(b)


## Set by a world whose `building()`s stand far off: their trim is gathered here and the world
## commits it as one mesh.
var far_batch: BoxBatch = null
var _far_stone: Material = null
var _door_glow: Array = []      # the lit things on shop doors and hanging signs: one set for the whole town

## What makes a block of flats look built instead of painted: ledges and a cornice you can see
## the edge of, pilasters between the shop windows, balconies with railings, window awnings, air
## conditioners, drain pipes, a fire escape, and a stair hut and vents on the roof. All of it is
## real geometry lined up with the painted windows, merged into one mesh per building, and only
## drawn when you are near enough to tell.
func _dress_building(pos: Vector3, size: Vector3, rng: RandomNumberGenerator, tint: Color, flats := false) -> void:
	var batch := BoxBatch.new()
	var stone := mat(Color(0.62, 0.6, 0.57), 0.85)
	var dark := mat(Color(0.14, 0.15, 0.18), 0.5, 0.5)
	var metal := mat(Color(0.7, 0.72, 0.75), 0.4, 0.5)
	var cloth := mat(tint.darkened(0.2), 0.85)
	var slab := mat(Color(0.5, 0.49, 0.47), 0.85)
	var pot := mat(Color(0.6, 0.36, 0.24), 0.9)
	var leaf := mat(Color(0.18, 0.42, 0.2), 0.95)
	var wash := [mat(Color(0.95, 0.95, 0.93), 0.95), mat(Color(0.5, 0.66, 0.86), 0.95), mat(Color(0.9, 0.5, 0.46), 0.95), mat(Color(0.94, 0.84, 0.5), 0.95)]
	var door_mats := [mat(Color(0.32, 0.2, 0.13), 0.7), mat(Color(0.14, 0.3, 0.24), 0.7), mat(Color(0.45, 0.14, 0.12), 0.7), mat(Color(0.16, 0.22, 0.36), 0.7), mat(Color(0.86, 0.84, 0.78), 0.7)]
	if _door_glow.is_empty():
		_door_glow = [glow_mat(Color(1.0, 0.86, 0.6), 0.9), glow_mat(Color("ff5a7a"), 1.2), glow_mat(Color("5affc0"), 1.2), glow_mat(Color("ffd060"), 1.2), glow_mat(Color("7aa8ff"), 1.2)]
	var fan: Material = _door_glow[0]
	var pane := mat(Color(0.42, 0.56, 0.66), 0.2, 0.4)
	var door_rng := RandomNumberGenerator.new()       # (its own dice: the town's layout comes from `rng` and must not shift)
	door_rng.seed = hash(Vector3i(pos * 10.0))
	var sign_m: Material = _door_glow[1 + door_rng.randi() % 4]       # (one sign color to a building: fewer things to draw)
	var hgt := size.y
	# The four faces: [outward normal, along the wall, half depth, half width]
	var faces := [[Vector3(0, 0, 1), Vector3(1, 0, 0), size.z / 2.0, size.x / 2.0], [Vector3(0, 0, -1), Vector3(1, 0, 0), size.z / 2.0, size.x / 2.0],
			[Vector3(1, 0, 0), Vector3(0, 0, 1), size.x / 2.0, size.z / 2.0], [Vector3(-1, 0, 0), Vector3(0, 0, 1), size.x / 2.0, size.z / 2.0]]
	# The four corners: a round stone column from the pavement to the cornice, on a foot and
	# under a cap, so the building does not end in four knife edges.
	for cx: float in [-1.0, 1.0]:
		for cz: float in [-1.0, 1.0]:
			var corner := pos + Vector3(cx * size.x * 0.5, 0, cz * size.z * 0.5)
			batch.add_round(0.3, hgt - 0.5, corner + Vector3(0, (hgt - 0.5) * 0.5, 0), stone, 10)
			batch.add_round(0.4, 0.34, corner + Vector3(0, 0.17, 0), slab, 10)
			batch.add_round(0.38, 0.2, corner + Vector3(0, 3.28, 0), slab, 10)
	var escape_face := rng.randi() % 4 if hgt > 13.0 else -1
	for fi in faces.size():
		var n: Vector3 = faces[fi][0]
		var t: Vector3 = faces[fi][1]
		var out: float = faces[fi][2]
		var half: float = faces[fi][3]
		var basis := Basis(t, Vector3.UP, n) if t.cross(Vector3.UP).dot(n) > 0.0 else Basis(-t, Vector3.UP, n)
		var wall := pos + n * out
		var c_along: float = (pos.x if absf(t.x) > 0.5 else pos.z)
		# A ledge over the shops, a string course half way up tall buildings, the cornice.
		batch.add(Vector3(half * 2.0 + 0.5, 0.2, 0.46), wall + Vector3(0, 3.28, 0) + n * 0.2, stone, basis)
		batch.add(Vector3(half * 2.0 + 0.7, 0.34, 0.6), wall + Vector3(0, hgt - 0.3, 0) + n * 0.24, stone, basis)
		batch.add(Vector3(half * 2.0 + 0.5, 0.12, 0.3), wall + Vector3(0, hgt - 0.62, 0) + n * 0.12, slab, basis)
		# Pilasters between the shop windows (the painted bays are 4 m wide).
		var bay := ceili((c_along - half) / 4.0)
		while bay * 4.0 <= c_along + half:
			var u := bay * 4.0 - c_along
			if absf(u) < half - 0.15:
				batch.add(Vector3(0.36, 3.2, 0.2), wall + t * u + Vector3(0, 1.6, 0) + n * 0.09, stone, basis)
				batch.add(Vector3(0.46, 0.22, 0.26), wall + t * u + Vector3(0, 0.11, 0) + n * 0.12, slab, basis)
			bay += 1
		# A drain pipe down one edge.
		batch.add(Vector3(0.1, hgt - 0.5, 0.1), wall + t * (half - 0.35) + Vector3(0, hgt / 2.0 - 0.1, 0) + n * 0.07, dark, basis)
		# The shop on this side has a real door, in the bay nearest the middle: a frame, a leaf
		# with a pane and a handle, a lit fanlight over it, a step, a lamp. And a sign that hangs
		# out over the pavement where you can read it walking along the street.
		if (fi < 2) == (size.x >= size.z):
			var du := (floorf(c_along / 4.0) + 0.5) * 4.0 - c_along
			if absf(du) > half - 1.2:
				du = 0.0
			var door_at := wall + t * du
			var leaf_m: Material = door_mats[door_rng.randi() % door_mats.size()]
			batch.add(Vector3(1.56, 2.66, 0.2), door_at + Vector3(0, 1.33, 0) + n * 0.04, dark, basis)
			batch.add(Vector3(1.2, 2.06, 0.08), door_at + Vector3(0, 1.09, 0) + n * 0.13, leaf_m, basis)
			batch.add(Vector3(0.78, 1.0, 0.03), door_at + Vector3(0, 1.4, 0) + n * 0.165, pane, basis)
			batch.add(Vector3(1.2, 0.3, 0.05), door_at + Vector3(0, 2.34, 0) + n * 0.13, fan, basis)
			batch.add(Vector3(0.05, 0.3, 0.06), door_at + t * 0.46 + Vector3(0, 1.1, 0) + n * 0.2, metal, basis)
			batch.add(Vector3(0.9, 0.2, 0.06), door_at + Vector3(0, 0.34, 0) + n * 0.165, metal, basis)
			batch.add(Vector3(1.9, 0.14, 0.6), door_at + Vector3(0, 0.07, 0) + n * 0.3, slab, basis)
			batch.add(Vector3(0.26, 0.1, 0.22), door_at + Vector3(0, 2.84, 0) + n * 0.16, dark, basis)
			batch.add(Vector3(0.16, 0.05, 0.14), door_at + Vector3(0, 2.775, 0) + n * 0.18, fan, basis)
			var su := -(half - 0.55)
			batch.add(Vector3(0.06, 0.06, 1.2), wall + t * su + Vector3(0, 3.1, 0) + n * 0.6, dark, basis)
			batch.add(Vector3(0.05, 0.3, 0.05), wall + t * su + Vector3(0, 2.92, 0) + n * 0.5, dark, basis)
			batch.add(Vector3(0.05, 0.3, 0.05), wall + t * su + Vector3(0, 2.92, 0) + n * 1.1, dark, basis)
			batch.add(Vector3(0.08, 0.62, 0.78), wall + t * su + Vector3(0, 2.46, 0) + n * 0.8, dark, basis)
			batch.add(Vector3(0.1, 0.5, 0.66), wall + t * su + Vector3(0, 2.46, 0) + n * 0.8, sign_m, basis)
		# Window by window (the painted windows sit on a 1.7 m by 3.2 m grid).
		var col := ceili((c_along - half + 0.5) / 1.7 - 0.5)
		while (col + 0.5) * 1.7 <= c_along + half - 0.5:
			var u2 := (col + 0.5) * 1.7 - c_along
			var kind := rng.randi() % 10          # 0-1 balconies, 2 awnings, the rest plain
			if flats:
				kind = 0 if kind < 8 else 3
			var floor_i := 1
			while (floor_i + 1) * 3.2 < hgt - 0.6:
				var y0 := floor_i * 3.2
				var at := wall + t * u2 + Vector3(0, y0, 0)
				if fi == escape_face and absf(u2) < 1.0:
					# Fire escape: a landing at every floor, a ladder between them, a rail.
					batch.add(Vector3(2.4, 0.07, 0.95), at + Vector3(0, 0.6, 0) + n * 0.5, dark, basis)
					batch.add(Vector3(2.4, 0.05, 0.05), at + Vector3(0, 1.6, 0) + n * 0.95, dark, basis)
					batch.add(Vector3(2.4, 0.04, 0.04), at + Vector3(0, 1.1, 0) + n * 0.95, dark, basis)
					for sx: float in [-1.17, 1.17]:
						batch.add(Vector3(0.05, 1.0, 0.05), at + t * sx + Vector3(0, 1.1, 0) + n * 0.95, dark, basis)
						batch.add(Vector3(0.05, 0.05, 0.9), at + t * sx + Vector3(0, 1.6, 0) + n * 0.5, dark, basis)
					var ladder := Basis(Vector3(1, 0, 0), 0.0)
					batch.add(Vector3(0.06, 3.2, 0.06), at + t * 0.75 + Vector3(0, 2.2, 0) + n * 0.8, dark, basis)
					batch.add(Vector3(0.06, 3.2, 0.06), at + t * 0.3 + Vector3(0, 2.2, 0) + n * 0.8, dark, basis)
					for rung in 8:
						batch.add(Vector3(0.45, 0.04, 0.04), at + t * 0.525 + Vector3(0, 0.8 + rung * 0.4, 0) + n * 0.8, dark, basis * ladder)
				elif kind <= 1 and absf(u2) < half - 1.1:
					# A balcony: slab, three rails, posts and a little something on it.
					batch.add(Vector3(1.5, 0.1, 0.8), at + Vector3(0, 0.66, 0) + n * 0.4, slab, basis)
					for ry: float in [1.15, 1.42, 1.7]:
						batch.add(Vector3(1.5, 0.045, 0.045), at + Vector3(0, ry, 0) + n * 0.78, dark, basis)
					for sx: float in [-0.73, 0.0, 0.73]:
						batch.add(Vector3(0.045, 1.0, 0.045), at + t * sx + Vector3(0, 1.2, 0) + n * 0.78, dark, basis)
					for sx: float in [-0.73, 0.73]:
						batch.add(Vector3(0.045, 0.045, 0.78), at + t * sx + Vector3(0, 1.7, 0) + n * 0.39, dark, basis)
					if rng.randf() < 0.5:
						batch.add(Vector3(0.3, 0.3, 0.3), at + t * 0.45 + Vector3(0, 0.86, 0) + n * 0.5, pot, basis)
						batch.add(Vector3(0.34, 0.3, 0.34), at + t * 0.45 + Vector3(0, 1.14, 0) + n * 0.5, leaf, basis)
					if flats and rng.randf() < 0.45:
						# Washing over the rail: two or three things in a row.
						for wi in rng.randi_range(2, 3):
							batch.add(Vector3(0.3, rng.randf_range(0.36, 0.6), 0.03), at + t * (-0.5 + wi * 0.36) + Vector3(0, 1.42, 0) + n * 0.81, wash[rng.randi() % wash.size()], basis)
				elif kind == 2:
					# An awning over the window.
					batch.add(Vector3(1.3, 0.05, 0.6), at + Vector3(0, 2.78, 0) + n * 0.28, cloth, basis * Basis(Vector3(1, 0, 0), 0.5))
				else:
					# A sill you can see the edge of, and now and then an air conditioner.
					batch.add(Vector3(1.3, 0.07, 0.16), at + Vector3(0, 0.72, 0) + n * 0.08, stone, basis)
					if rng.randf() < 0.14:
						batch.add(Vector3(0.7, 0.46, 0.4), at + t * 0.2 + Vector3(0, 0.4, 0) + n * 0.2, metal, basis)
						batch.add(Vector3(0.5, 0.3, 0.02), at + t * 0.2 + Vector3(0, 0.4, 0) + n * 0.41, dark, basis)
				floor_i += 1
			col += 1
	# On the roof: the stair hut with its door, two vents and a run of duct.
	var roof := pos + Vector3(0, hgt, 0)
	var hut := roof + Vector3(size.x * 0.18, 1.2, size.z * 0.12)
	batch.add(Vector3(2.4, 2.4, 2.8), hut, stone)
	batch.add(Vector3(2.6, 0.14, 3.0), hut + Vector3(0, 1.26, 0), slab)
	batch.add(Vector3(0.9, 1.9, 0.06), hut + Vector3(0, -0.25, 1.42), dark)
	for k in 2:
		batch.add(Vector3(0.5, 0.7, 0.5), roof + Vector3(-size.x * 0.25 + k * 1.2, 0.35, -size.z * 0.2), metal)
		batch.add(Vector3(0.62, 0.08, 0.62), roof + Vector3(-size.x * 0.25 + k * 1.2, 0.74, -size.z * 0.2), dark)
	batch.add(Vector3(size.x * 0.5, 0.3, 0.3), roof + Vector3(-size.x * 0.1, 0.25, size.z * 0.3), metal)
	batch.commit(self, 110.0)


## The Game Center: our own two-storey arcade. Dark walls, a wide glass front with the glow of
## the cabinets behind it, neon piping, a canopy studded with bulbs, round windows upstairs and
## a big sign on the roof. `pos` is the middle of its footprint, the front faces +Z.
func arcade_building(at: Vector3, w := 9.0, d := 9.0, yaw := 0.0) -> Node3D:
	var h := Node3D.new()
	h.position = at
	h.rotation.y = yaw
	add_child(h)
	var pos := Vector3.ZERO
	var hgt := 8.4
	var body := surf("plaster", Color(0.13, 0.11, 0.24))
	var trim := mat(Color(0.08, 0.07, 0.14), 0.5, 0.3)
	var mint := glow_mat(Color("5affc0"), 2.6)
	var pink := glow_mat(Color("ff5ab4"), 2.6)
	var gold := glow_mat(Color("ffd23a"), 2.4)
	box(Vector3(w, hgt, d), pos + Vector3(0, hgt / 2.0, 0), body, false, h)
	_dorm_solid(h, make_solid, Vector3(w, hgt, d), Vector3(0, hgt / 2.0, 0))
	var batch := BoxBatch.new()
	var front := pos + Vector3(0, 0, d / 2.0)
	# Round columns on the four corners, each with a ring of the arcade's light near the top:
	# the hall is a box, and a box wants its corners taken off.
	for cx: float in [-1.0, 1.0]:
		for cz: float in [-1.0, 1.0]:
			var cp := pos + Vector3(cx * w * 0.5, 0, cz * d * 0.5)
			batch.add_round(0.34, hgt + 0.3, cp + Vector3(0, (hgt + 0.3) * 0.5, 0), trim, 12)
			batch.add_round(0.44, 0.3, cp + Vector3(0, 0.15, 0), trim, 12)
			batch.add_round(0.38, 0.12, cp + Vector3(0, hgt - 0.5, 0), mint if cx * cz > 0.0 else pink, 12)
	# The glass front: three tall panes either side of the door, cabinets glowing inside.
	var glass := mat(Color(0.05, 0.07, 0.12), 0.1, 0.3)
	var glows := [Color("5affc0"), Color("ff5ab4"), Color("ffd23a"), Color("7cc4ff"), Color("b06bff"), Color("ff8a3a")]
	for i in 6:
		var px := -w / 2.0 + 0.85 + i * (w - 1.7) / 5.0
		if absf(px) < 1.1:
			continue
		batch.add(Vector3(1.25, 2.7, 0.08), front + Vector3(px, 1.6, 0.02), glass)
		batch.add(Vector3(0.7, 1.2, 0.03), front + Vector3(px, 1.2, 0.07), glow_mat(glows[i % glows.size()], 1.3))
		batch.add(Vector3(0.5, 0.36, 0.035), front + Vector3(px, 2.2, 0.07), glow_mat(glows[(i + 2) % glows.size()], 2.0))
		batch.add(Vector3(1.37, 0.08, 0.14), front + Vector3(px, 2.99, 0.05), trim)
		batch.add(Vector3(1.37, 0.12, 0.14), front + Vector3(px, 0.22, 0.05), trim)
		for sx: float in [-0.66, 0.66]:
			batch.add(Vector3(0.07, 2.8, 0.14), front + Vector3(px + sx, 1.6, 0.05), trim)
	# The door, set back under a canopy with a row of bulbs along its edge.
	batch.add(Vector3(2.0, 2.6, 0.1), front + Vector3(0, 1.3, 0.02), mat(Color(0.03, 0.04, 0.08), 0.2, 0.3))
	for sx: float in [-0.5, 0.5]:
		batch.add(Vector3(0.9, 2.3, 0.05), front + Vector3(sx, 1.2, 0.09), mat(Color(0.2, 0.5, 0.6), 0.12, 0.4))
		batch.add(Vector3(0.05, 0.5, 0.06), front + Vector3(sx * 0.2, 1.2, 0.14), mat(Color(0.86, 0.7, 0.32), 0.3, 0.8))
	batch.add(Vector3(4.2, 0.3, 1.9), front + Vector3(0, 3.25, 0.95), trim)
	batch.add(Vector3(4.2, 0.08, 0.08), front + Vector3(0, 3.12, 1.86), mint)
	for i in 11:
		batch.add(Vector3(0.12, 0.12, 0.12), front + Vector3(-1.9 + i * 0.38, 3.02, 1.7), gold if i % 2 == 0 else pink)
	# Neon piping round the building, and round windows upstairs.
	for y: float in [3.5, hgt - 0.5]:
		batch.add(Vector3(w + 0.1, 0.09, 0.09), front + Vector3(0, y, 0.05), mint if y < 4.0 else pink)
		batch.add(Vector3(0.09, 0.09, d + 0.1), pos + Vector3(-w / 2.0 - 0.05, y, 0), mint if y < 4.0 else pink)
		batch.add(Vector3(0.09, 0.09, d + 0.1), pos + Vector3(w / 2.0 + 0.05, y, 0), mint if y < 4.0 else pink)
	for sx: float in [-w / 2.0 - 0.04, w / 2.0 + 0.04]:
		batch.add(Vector3(0.09, hgt - 4.0, 0.09), Vector3(pos.x + sx, 3.5 + (hgt - 4.0) / 2.0, front.z + 0.04), pink)
	batch.commit(h)
	for i in 4:
		var wx := -w / 2.0 + 1.4 + i * (w - 2.8) / 3.0
		var ring := cyl(0.62, 0.62, 0.1, front + Vector3(wx, 5.6, 0.03), trim, h, 20)
		ring.rotation.x = PI / 2.0
		var pane := cyl(0.5, 0.5, 0.12, front + Vector3(wx, 5.6, 0.035), glow_mat(glows[(i * 2 + 1) % glows.size()], 1.0), h, 20)
		pane.rotation.x = PI / 2.0
	# The side that faces the road gets round windows and a tall blade sign too.
	for i in 3:
		var wz := -d / 2.0 + 1.8 + i * (d - 3.6) / 2.0
		var ring2 := cyl(0.62, 0.62, 0.1, pos + Vector3(-w / 2.0 - 0.03, 5.6, wz), trim, h, 20)
		ring2.rotation.z = PI / 2.0
		var pane2 := cyl(0.5, 0.5, 0.12, pos + Vector3(-w / 2.0 - 0.035, 5.6, wz), glow_mat(glows[i * 2 % glows.size()], 1.0), h, 20)
		pane2.rotation.z = PI / 2.0
		box(Vector3(0.08, 2.4, 1.6), pos + Vector3(-w / 2.0 - 0.02, 1.6, wz), glass, false, h)
		box(Vector3(0.03, 1.0, 0.8), pos + Vector3(-w / 2.0 - 0.07, 1.3, wz), glow_mat(glows[(i + 3) % glows.size()], 1.2), false, h)
	box(Vector3(0.9, 4.6, 0.24), pos + Vector3(-w / 2.0 - 0.6, 5.4, d / 2.0 - 0.9), trim, false, h)
	box(Vector3(0.7, 4.3, 0.28), pos + Vector3(-w / 2.0 - 0.6, 5.4, d / 2.0 - 0.9), glow_mat(Color("ff5ab4"), 1.6), false, h)
	# Roof sign and parapet.
	box(Vector3(w + 0.3, 0.5, 0.3), pos + Vector3(0, hgt + 0.25, d / 2.0), trim, false, h)
	box(Vector3(w + 0.3, 0.5, 0.3), pos + Vector3(0, hgt + 0.25, -d / 2.0), trim, false, h)
	box(Vector3(0.3, 0.5, d), pos + Vector3(w / 2.0, hgt + 0.25, 0), trim, false, h)
	box(Vector3(0.3, 0.5, d), pos + Vector3(-w / 2.0, hgt + 0.25, 0), trim, false, h)
	box(Vector3(6.4, 1.7, 0.2), pos + Vector3(0, hgt + 1.5, d / 2.0 - 0.6), trim, false, h)
	for sx: float in [-2.6, 2.6]:
		box(Vector3(0.12, 1.2, 0.12), pos + Vector3(sx, hgt + 0.6, d / 2.0 - 0.6), trim, false, h)
	sign_on(h, "GAME CENTER", Vector3(0, hgt + 1.5, d / 2.0 - 0.48), Color("5affc0"), 150, 0.0)
	sign_on(h, "ARCADE", Vector3(-w / 2.0 - 0.08, 7.3, 0), Color("ffd23a"), 120, -PI / 2)
	var l := OmniLight3D.new()
	l.light_color = Color("5affc0")
	l.light_energy = 2.4
	l.omni_range = 9.0
	l.position = front + Vector3(0, 2.6, 2.2)
	h.add_child(l)
	_lamp_lights.append(l)
	var r := maxf(w, d) + 1.0
	no_grass.append(Rect2(at.x - r / 2.0, at.z - r / 2.0, r, r))
	return h


## Domino is a city in the middle of a tournament: poster columns on the corners showing real
## cards, banners on the lamp posts, and a giant screen over the crossing that cycles through
## the cards of the day.
var _screen_mat: StandardMaterial3D
var _screen_ids: Array = []
var _screen_t := 0.0


func _screen_show(id: int) -> void:
	var got := Cards.cover_art(id)
	var tex: Texture2D = got[0]
	if tex == null:
		return
	var region: Rect2 = got[1]
	var ts := tex.get_size()
	_screen_mat.albedo_texture = tex
	_screen_mat.uv1_scale = Vector3(region.size.x / ts.x, region.size.y / ts.y, 1.0)
	_screen_mat.uv1_offset = Vector3(region.position.x / ts.x, region.position.y / ts.y, 0.0)


static var _poster_ids: Array = []      # (worked out once: it is a walk through every card there is)


func _tournament_dressing() -> void:
	if _poster_ids.is_empty():
		var n := 0
		for id in Collection.all_cards():
			n += 1
			if n % 300 == 0:
				Router.pulse()
			var d := CardData.get_card(id)
			if d.get("kind", "") == "monster" and CardData.rarity(id) >= 2:
				_poster_ids.append(id)
		_poster_ids.sort()
	var ids: Array = _poster_ids.duplicate()
	if ids.is_empty():
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = 808
	var iron := mat(Color(0.12, 0.13, 0.16), 0.5, 0.6)
	var k := 0
	for at in [Vector3(-9.2, 0.16, -9.2), Vector3(10.8, 0.16, 15.2), Vector3(-9.4, 0.16, 20.0), Vector3(9.4, 0.16, -22.0), Vector3(-22.0, 0.16, 9.2), Vector3(22.0, 0.16, -9.2)]:
		cyl(0.62, 0.62, 2.9, at + Vector3(0, 1.45, 0), mat(Color(0.86, 0.84, 0.78), 0.8), null, 18)
		cyl(0.72, 0.72, 0.16, at + Vector3(0, 0.08, 0), iron, null, 18)
		cyl(0.76, 0.66, 0.22, at + Vector3(0, 3.0, 0), iron, null, 18)
		cyl(0.0, 0.7, 0.4, at + Vector3(0, 3.3, 0), mat(Color(0.2, 0.4, 0.34), 0.5, 0.4), null, 18)
		solid_cyl(0.66, 3.0, at + Vector3(0, 1.5, 0))
		for f in 3:
			var a := f * TAU / 3.0 + k * 0.4
			var pm := StandardMaterial3D.new()
			pm.albedo_texture = Cards.get_face_world(ids[rng.randi() % ids.size()])
			pm.roughness = 0.5
			pm.emission_enabled = true
			pm.emission_texture = pm.albedo_texture
			pm.emission_energy_multiplier = 0.25
			var q := MeshInstance3D.new()
			var qm := QuadMesh.new()
			qm.size = Vector2(0.92, 1.34)
			q.mesh = qm
			q.material_override = pm
			q.position = at + Vector3(sin(a) * 0.635, 1.55, cos(a) * 0.635)
			q.rotation.y = a
			q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(q)
		k += 1
	# The big screen, on a frame over the south-west corner, facing the crossing.
	var sp := Vector3(-12.5, 9.5, 12.5)
	var holder := Node3D.new()
	holder.position = sp
	holder.rotation.y = -PI / 4.0 + PI
	add_child(holder)
	box(Vector3(8.6, 5.4, 0.5), Vector3.ZERO, iron, false, holder)
	for sx: float in [-3.6, 3.6]:
		box(Vector3(0.4, 9.5, 0.4), Vector3(sx, -7.4, -0.1), iron, false, holder)
	_screen_mat = StandardMaterial3D.new()
	_screen_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_screen_mat.albedo_color = Color(0.9, 0.9, 0.9)
	_screen_ids = []
	for i in 8:
		_screen_ids.append(ids[rng.randi() % ids.size()])
	_screen_show(_screen_ids[0])
	var q2 := MeshInstance3D.new()
	var qm2 := QuadMesh.new()
	qm2.size = Vector2(4.8, 4.8)
	q2.mesh = qm2
	q2.material_override = _screen_mat
	q2.position = Vector3(-1.7, 0, 0.27)
	q2.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	holder.add_child(q2)
	box(Vector3(3.2, 4.8, 0.02), Vector3(2.5, 0, 0.26), glow_mat(Color(0.05, 0.08, 0.16), 0.6), false, holder)
	var live := neon_sign("CARD OF\nTHE HOUR", sp + holder.transform.basis * Vector3(2.5, 0.9, 0.3), Color("ffd766"), 90, holder.rotation.y, false)
	live.pixel_size = 0.0078      # ("THE HOUR" has to fit the 3.2 m panel it is on)
	var tag := neon_sign("BATTLE CITY  ·  LIVE", sp + holder.transform.basis * Vector3(2.5, -1.4, 0.3), Color("ff5a7a"), 60, holder.rotation.y, false)
	tag.pixel_size = 0.006
	var glow := OmniLight3D.new()
	glow.light_color = Color(0.7, 0.8, 1.0)
	glow.light_energy = 2.0
	glow.omni_range = 14.0
	glow.position = sp + holder.transform.basis * Vector3(0, -1.0, 3.0)
	add_child(glow)
	_lamp_lights.append(glow)


func _build_buildings() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1999
	# Outer ring of tall buildings on every block.
	for qx in [-1, 1]:
		for qz in [-1, 1]:
			for i in 4:
				var along := -12.0 + i * 8.0
				var h := rng.randf_range(10.0, 30.0)
				var w := rng.randf_range(6.8, 7.8)
				if i % 3 == 1:
					h = rng.randf_range(15.0, 21.0)
				building(Vector3(qx * 21.0 + along, 0, qz * 33.0), Vector3(w, h, 7.5), rng, i % 3 == 1)
				h = rng.randf_range(10.0, 30.0)
				if i % 3 == 2:
					h = rng.randf_range(15.0, 21.0)
				building(Vector3(qx * 33.0, 0, qz * 21.0 + along), Vector3(7.5, h, w), rng, i % 3 == 2)
	# Mid-block buildings so streets feel like streets: our own corner stores, a cafe, and flats.
	var mids := [[Vector3(-24, 0, -13), Vector3(8, 9, 7), "mart", 0.0], [Vector3(24, 0, -12.5), Vector3(8, 14, 7), "cafe", 0.0],
			[Vector3(-25, 0, 22), Vector3(8, 11, 9), "flats", PI], [Vector3(-14, 0, 25), Vector3(7, 7, 7), "mart", PI / 2],
			[Vector3(14, 0, -27), Vector3(6, 18, 6), "flats", -PI / 2]]
	for b in mids:
		if b[2] == "flats":
			building(b[0], (b[1] as Vector3) + Vector3(0, 4, 0), rng, true)
		else:
			var first: bool = b == mids[0]
			StreetKit.shop(self, b[2], (b[0] as Vector3) + Vector3(0, 0.16, 0), b[3], (b[1] as Vector3).x, (b[1] as Vector3).z - 0.5,
					"DOMINO MART" if first else ("BURGER WORLD" if b[2] == "cafe" else ""))


func neon_sign(text: String, pos: Vector3, color: Color, size := 120, rot := 0.0, light := true) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font_size = size
	l.outline_size = 0
	l.modulate = color * 2.0
	l.position = pos
	l.rotation.y = rot
	l.shaded = false
	l.double_sided = false
	l.font = load("res://assets/fonts/Rajdhani-SemiBold.ttf")
	add_child(l)
	var o := OmniLight3D.new()
	o.light_color = color
	o.light_energy = 1.8
	o.omni_range = 8.0
	o.position = pos + Vector3(0, 0, 1.2).rotated(Vector3.UP, rot)
	o.visible = light
	add_child(o)
	_neon.append([l, o, color])
	return l


## A neon sign placed in a holder's own space (see neon_sign).
func sign_on(h: Node3D, text: String, lpos: Vector3, color: Color, size := 120, lrot := 0.0, light := true) -> Label3D:
	return neon_sign(text, h.transform * lpos, color, size, h.rotation.y + lrot, light)


func _build_landmarks() -> void:
	# Kame Game: the real shop model when we have it
	var kame := prop("card_shop", Vector3(-10, 0.16, -19.5), 0.0, 9.5)
	if kame:
		collide(kame, 0.85)
		neon_sign("KAME GAME", Vector3(-10, 5.6, -14.8), Color("ffd166"), 150)
	else:
		_kame_boxes()
	_rest_of_landmarks()


func _kame_boxes() -> void:
	var shop := mat(Color(0.62, 0.48, 0.34), 0.85)
	box(Vector3(9, 6, 6), Vector3(-10, 3, -19), shop)
	box(Vector3(9.6, 0.4, 6.6), Vector3(-10, 6.2, -19), mat(Color(0.3, 0.18, 0.12)))
	var glass := mat(Color(0.12, 0.16, 0.2), 0.05, 0.4)
	glass.emission_enabled = true
	glass.emission = Color(1.0, 0.8, 0.55)
	glass.emission_energy_multiplier = 0.3
	box(Vector3(5, 2.6, 0.1), Vector3(-10, 1.5, -15.95), glass, false)
	box(Vector3(1.4, 2.4, 0.12), Vector3(-6.3, 1.2, -15.94), mat(Color(0.35, 0.22, 0.14), 0.7), false)
	for i in 8:
		var stripe := box(Vector3(0.88, 0.1, 1.7), Vector3(-13.5 + i * 1.0, 3.2, -15.3), mat(Color(0.85, 0.15, 0.2) if i % 2 == 0 else Color(0.95, 0.95, 0.92), 0.7), false)
		stripe.rotation.x = 0.3
	neon_sign("KAME GAME", Vector3(-10, 4.5, -15.9), Color("ffd166"), 150)


func _rest_of_landmarks() -> void:
	# KaibaCorp Tower
	# In the full city the tower stands back, behind its plaza.
	var kz := -16.0 if wide else 0.0
	var kc := prop("corp_tower", Vector3(0, 0, -50 + kz), 0.0, 78.0, true)
	if kc:
		# The model's base flares out wider than anything you can bump into, so in the full
		# city the solid part is pulled in to where the steps start.
		collide(kc, 0.78 if wide else 0.9)
		var beacon := OmniLight3D.new()
		beacon.light_color = Color("7cc4ff")
		beacon.light_energy = 6.0
		beacon.omni_range = 40.0
		beacon.position = Vector3(0, 40, -44 + kz)
		add_child(beacon)
	else:
		var tower := window_material(Color(0.28, 0.34, 0.48), 7.0, Color("7cc4ff"))
		tower.set_shader_parameter("style", 1.0)
		box(Vector3(14, 72, 14), Vector3(0, 36, -48 + kz), tower)
		box(Vector3(18, 5, 18), Vector3(0, 2.5, -48 + kz), mat(Color(0.78, 0.82, 0.9), 0.25, 0.7))
		box(Vector3(10, 6, 10), Vector3(0, 75, -48 + kz), mat(Color(0.7, 0.75, 0.85), 0.3, 0.8))
		neon_sign("KC", Vector3(0, 62, -40.9 + kz), Color("7cc4ff"), 1100, 0.0, false)
	neon_sign("KAIBACORP", Vector3(0, 6.2, -38.95 + kz), Color("aee0ff"), 260)
	# Landmarks at the far end of each road
	var dome := prop("duel_dome", Vector3(-54, 0, 0), PI / 2, 34.0)
	if dome:
		collide(dome, 0.92)      # (you walked into its steps and walls: it is a backdrop, not a building you go into)
		# (On the front of the rim, with a dark edge: it stood behind the rim, pale against the sky.)
		var dsign := neon_sign("DUEL DOME", Vector3(-35.6, 8.4, 0), theme["accent"], 260, PI / 2)
		dsign.outline_size = 22
		dsign.outline_modulate = Color(0.05, 0.03, 0.12, 0.9)
	var school := prop("school", Vector3(54, 0, 0), -PI / 2, 30.0)
	if school:
		neon_sign("DOMINO HIGH", Vector3(38.5, 12.5, 0), Color("ffe9a8"), 220, -PI / 2, false)
	prop("clock_tower", Vector3(0, 0, 46), PI, 30.0, true)
	# Inside the blocks
	arcade_building(Vector3(12.5, 0.16, -16.4), 9.0, 9.0)
	_tournament_dressing()
	collide(prop("food_stall", Vector3(9.6, 0.16, 26.5), -PI / 2, 3.6), 0.8)
	if has_model("food_stall"):
		var lantern := OmniLight3D.new()
		lantern.light_color = Color(1.0, 0.55, 0.3)
		lantern.light_energy = 1.6
		lantern.omni_range = 6.0
		lantern.position = Vector3(8.8, 2.6, 26.5)
		add_child(lantern)
		_lamp_lights.append(lantern)
	collide(prop("dragon_statue", Vector3(27.5, 0.2, 27.5), -PI * 0.75, 4.2, true), 0.6)
	collide(prop("motorcycle", Vector3(-7.4, 0.16, -9.2), PI / 2, 2.1), 0.7)
	collide(prop("motorcycle", Vector3(7.6, 0.16, 10.4), -PI / 2, 2.1), 0.7)
	# Neon around town
	neon_sign("CARD SHOP", Vector3(-29.1, 6, -13), Color("ff5ab4"), 140, PI / 2)
	neon_sign("GAME CENTER", Vector3(29.1, 5, 10), Color("5affc0"), 150, -PI / 2)
	neon_sign("BATTLE CITY", Vector3(-29.1, 16, 14), theme["accent"], 280, PI / 2)
	neon_sign("DUEL DISK  ·  NOW ONLINE", Vector3(29.1, 12, -16), theme["accent2"], 160, -PI / 2)
	neon_sign("HOTEL", Vector3(-25, 9.5, 17.45), Color("ff6060"), 150, 0.0)
	# Park
	var grass := grass_material()
	box(Vector3(22, 0.22, 22), Vector3(19, 0.11, 19), grass, false)
	var hedge := mat(Color(0.1, 0.22, 0.1), 0.95)
	box(Vector3(9, 0.7, 0.6), Vector3(12.5, 0.35, 8.2), hedge)
	box(Vector3(9, 0.7, 0.6), Vector3(25.5, 0.35, 8.2), hedge)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in 9:
		var p := Vector3(rng.randf_range(10, 29), 0, rng.randf_range(10, 29))
		if p.distance_to(Vector3(19, 0, 19)) < 4.8 or p.distance_to(Vector3(12, 0, 6)) < 3.0 or absf(p.x - 7.0) < 1.6:
			continue
		tree(p, rng.randf_range(0.85, 1.3))
	if prop("fountain", Vector3(19, 0.2, 19), 0.0, 5.8):
		solid_cyl(2.8, 1.2, Vector3(19, 0.6, 19))
	else:
		var stone := mat(Color(0.62, 0.62, 0.66), 0.6)
		cyl(2.6, 2.8, 0.6, Vector3(19, 0.3, 19), stone, null, 32)
		solid_cyl(2.8, 1.2, Vector3(19, 0.6, 19))
		var water := mat(Color(0.12, 0.3, 0.42), 0.02, 0.1)
		cyl(2.4, 2.4, 0.05, Vector3(19, 0.58, 19), water, null, 32)
		cyl(0.3, 0.45, 1.2, Vector3(19, 1.1, 19), stone)
	var holo := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(1.6, 2.3)
	holo.mesh = q
	var hm := StandardMaterial3D.new()
	hm.albedo_texture = Cards.get_back()
	hm.albedo_color = Color(theme["accent"], 0.8)
	hm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	hm.emission_enabled = true
	hm.emission = theme["accent"]
	hm.emission_energy_multiplier = 1.4
	hm.cull_mode = BaseMaterial3D.CULL_DISABLED
	hm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	holo.material_override = hm
	holo.position = Vector3(19, 6.2, 19)
	holo.name = "Holo"
	add_child(holo)
	var hl := OmniLight3D.new()
	hl.light_color = theme["accent"]
	hl.light_energy = 2.0
	hl.omni_range = 9.0
	hl.position = Vector3(19, 2.6, 19)
	add_child(hl)


func tree(p: Vector3, s: float) -> void:
	var kind := "sakura" if int(absf(p.x * 7.0 + p.z * 3.0)) % 3 == 0 else "tree"
	for t in _tree_spots:
		if Vector2(t.x - p.x, t.z - p.z).length() < 3.2:
			return
	if prop(kind, p + Vector3(0, 0.0, 0), fmod(p.x * 13.0, TAU), 5.2 * s, true):
		solid_cyl(0.35 * s, 3.0, p + Vector3(0, 1.5, 0))
		return
	_tree_spots.append(p)
	var bark := mat(Color(0.3, 0.2, 0.13), 0.95)
	cyl(0.12 * s, 0.22 * s, 2.2 * s, p + Vector3(0, 1.1 * s, 0), bark)
	var rng := RandomNumberGenerator.new()
	rng.seed = int(p.x * 100 + p.z)
	for i in 4:
		var leaf := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = rng.randf_range(0.9, 1.3) * s
		sm.height = sm.radius * 1.7
		leaf.mesh = sm
		leaf.material_override = mat(Color(0.12, 0.3, 0.14).lerp(Color(0.2, 0.38, 0.12), rng.randf()), 0.95)
		leaf.position = p + Vector3(rng.randf_range(-0.6, 0.6) * s, (2.5 + rng.randf_range(0.0, 1.0)) * s, rng.randf_range(-0.6, 0.6) * s)
		add_child(leaf)
	solid_cyl(0.3 * s, 3.0, p + Vector3(0, 1.5, 0))


# ------------------------------------------------------------------ street furniture

func _build_street_furniture() -> void:
	var pole := mat(Color(0.16, 0.17, 0.2), 0.4, 0.7)
	# Street lamps with curved arms
	for p in [Vector3(6.6, 0, 13), Vector3(-6.6, 0, -13), Vector3(6.6, 0, -25), Vector3(-6.6, 0, 25), Vector3(13, 0, -6.6), Vector3(-25, 0, 6.6), Vector3(25, 0, -6.6), Vector3(-13, 0, 6.6), Vector3(6.6, 0, 26), Vector3(-6.6, 0, -27)]:
		var toward := Vector3(-signf(p.x) if absf(p.x) < 7.0 else 0.0, 0, -signf(p.z) if absf(p.z) < 7.0 else 0.0)
		var lamp_rot := 0.0 if toward.x < 0 else (PI if toward.x > 0 else (-PI / 2 if toward.z < 0 else PI / 2))
		var lm := prop("street_lamp", p + Vector3(0, 0.16, 0), lamp_rot, 5.8, true)
		if lm:
			solid_cyl(0.15, 5.0, p + Vector3(0, 2.5, 0))
			var ll := OmniLight3D.new()
			ll.light_color = Color(1.0, 0.8, 0.58)
			ll.omni_range = 12.0
			ll.omni_attenuation = 1.4
			ll.light_volumetric_fog_energy = 2.5
			ll.position = p + Vector3(0, 5.2, 0) + toward * 2.0
			add_child(ll)
			_lamp_lights.append(ll)
			continue
		box(Vector3(0.16, 5.4, 0.16), p + Vector3(0, 2.7, 0), pole)
		box(Vector3(0.12, 0.12, 0.12) + toward.abs() * 1.3, p + Vector3(0, 5.35, 0) + toward * 0.65, pole, false)
		var bulb := glow_mat(Color(1.0, 0.86, 0.62), 4.0)
		_lamp_bulbs.append(bulb)
		box(Vector3(0.5, 0.14, 0.3) if toward.x != 0 else Vector3(0.3, 0.14, 0.5), p + Vector3(0, 5.25, 0) + toward * 1.2, bulb, false)
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.8, 0.58)
		l.omni_range = 12.0
		l.omni_attenuation = 1.4
		l.light_volumetric_fog_energy = 2.5
		l.position = p + Vector3(0, 4.9, 0) + toward * 1.2
		add_child(l)
		_lamp_lights.append(l)
	# Traffic lights on the four corners
	for cx in [-1, 1]:
		for cz in [-1, 1]:
			var base := Vector3(cx * 6.4, 0, cz * 6.4)
			box(Vector3(0.14, 4.2, 0.14), base + Vector3(0, 2.1, 0), pole)
			var head := Node3D.new()
			head.position = base + Vector3(0, 3.8, 0)
			head.rotation.y = 0.0 if cz < 0 else PI
			add_child(head)
			box(Vector3(0.36, 1.0, 0.3), Vector3.ZERO, mat(Color(0.12, 0.12, 0.14), 0.6), false, head)
			var lamps := []
			for k in 3:
				var lm := glow_mat([Color(1, 0.15, 0.1), Color(1, 0.7, 0.1), Color(0.2, 1, 0.4)][k], 0.0)
				var s := MeshInstance3D.new()
				var sm := SphereMesh.new()
				sm.radius = 0.1
				sm.height = 0.2
				s.mesh = sm
				s.material_override = lm
				s.position = Vector3(0, 0.3 - k * 0.3, 0.16)
				head.add_child(s)
				lamps.append(lm)
			_signals.append(lamps)
	# Benches, bins, vending machines, a bus stop
	var wood := mat(Color(0.5, 0.33, 0.2), 0.8)
	for b in [[Vector3(9, 0.16, 13), 0.0], [Vector3(9, 0.16, 24), 0.0], [Vector3(-9, 0.16, 11), PI], [Vector3(15, 0.16, -9), PI / 2]]:
		if prop("bench", b[0], b[1], 1.9):
			box(Vector3(1.8, 1.0, 0.6), b[0] + Vector3(0, 0.5, 0), mat(Color.BLACK), true).visible = false
			continue
		var n := Node3D.new()
		n.position = b[0]
		n.rotation.y = b[1]
		add_child(n)
		box(Vector3(1.8, 0.08, 0.5), Vector3(0, 0.45, 0), wood, false, n)
		box(Vector3(1.8, 0.4, 0.06), Vector3(0, 0.75, -0.25), wood, false, n)
		for x in [-0.8, 0.8]:
			box(Vector3(0.06, 0.45, 0.45), Vector3(x, 0.22, 0), pole, false, n)
		box(Vector3(1.8, 1.0, 0.6), b[0] + Vector3(0, 0.5, 0), mat(Color.BLACK), true).visible = false  # collision only
	for v in [[Vector3(-7.0, 0.16, -10.5), PI / 2, Color("ff4060")], [Vector3(7.0, 0.16, 9.5), -PI / 2, Color("40a0ff")], [Vector3(-7.0, 0.16, 18), PI / 2, Color("40ff9a")]]:
		var vm := prop("vending", v[0], v[1], 1.95, true)
		if vm:
			collide(vm)
			var gl := OmniLight3D.new()
			gl.light_color = Color(0.9, 0.95, 1.0)
			gl.light_energy = 1.2
			gl.omni_range = 3.5
			gl.position = Vector3(0, 1.3, 0.9)
			vm.add_child(gl)
			continue
		var n := Node3D.new()
		n.position = v[0]
		n.rotation.y = v[1]
		add_child(n)
		box(Vector3(1.0, 1.9, 0.75), Vector3(0, 0.95, 0), mat(v[2], 0.4), false, n)
		var front := glow_mat(Color(1, 1, 1).lerp(v[2], 0.3), 1.2)
		box(Vector3(0.75, 1.0, 0.02), Vector3(0, 1.25, 0.38), front, false, n)
		for k in 6:
			box(Vector3(0.09, 0.2, 0.03), Vector3(-0.28 + (k % 3) * 0.28, 1.5 - (k / 3) * 0.4, 0.4), mat([Color.RED, Color.ORANGE, Color.SKY_BLUE, Color.LIME_GREEN, Color.WHITE, Color.YELLOW][k], 0.5), false, n)
		var vl := OmniLight3D.new()
		vl.light_color = Color(1, 1, 1).lerp(v[2], 0.4)
		vl.light_energy = 1.0
		vl.omni_range = 3.0
		vl.position = Vector3(0, 1.3, 0.8)
		n.add_child(vl)
		var col := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = Vector3(1.0, 1.9, 0.75)
		cs.shape = sh
		cs.position.y = 0.95
		col.add_child(cs)
		n.add_child(col)
	for p in [Vector3(7.2, 0.16, 16), Vector3(-7.2, 0.16, -9), Vector3(16, 0.16, -7.2), Vector3(-16, 0.16, 7.2)]:
		cyl(0.3, 0.27, 0.9, p + Vector3(0, 0.45, 0), mat(Color(0.2, 0.32, 0.25), 0.6))
		solid_cyl(0.3, 0.9, p + Vector3(0, 0.45, 0))
	# Bus stop shelter
	var bs := prop("bus_stop", Vector3(-18, 0.16, 6.6), PI, 4.2)
	if bs:
		box(Vector3(4, 2.4, 0.4), Vector3(-18, 1.3, 6.0), mat(Color.BLACK), true).visible = false
		return
	var bus := Node3D.new()
	bus.position = Vector3(-18, 0.16, 7.0)
	add_child(bus)
	box(Vector3(4, 0.1, 1.6), Vector3(0, 2.4, -0.3), mat(Color(0.2, 0.22, 0.26), 0.4, 0.6), false, bus)
	var pane := mat(Color(0.6, 0.8, 0.95, 0.25), 0.05)
	pane.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	box(Vector3(4, 2.3, 0.05), Vector3(0, 1.2, -1.05), pane, false, bus)
	box(Vector3(1.2, 2.0, 0.06), Vector3(1.6, 1.2, -1.0), glow_mat(theme["accent2"], 1.0), false, bus)
	for x in [-1.9, 1.9]:
		box(Vector3(0.08, 2.4, 0.08), Vector3(x, 1.2, 0.4), pole, false, bus)
	box(Vector3(4, 2.4, 0.4), Vector3(-18, 1.3, 6.0), mat(Color.BLACK), true).visible = false


func _process(delta: float) -> void:
	_time += delta
	if _screen_mat and _screen_ids.size() > 1:
		_screen_t += delta
		if _screen_t > 6.0:
			_screen_t = 0.0
			_screen_ids.push_back(_screen_ids.pop_front())
			_screen_show(_screen_ids[0])
	var holo := get_node_or_null("Holo")
	if holo:
		holo.rotation.y += delta * 0.8
	# Traffic signals: X road gets green for 8 s, then yellow, then red.
	var phase := fmod(_time, 20.0)
	for i in _signals.size():
		var lamps: Array = _signals[i]
		var xroad := i % 2 == 0
		var t := phase if xroad else fmod(phase + 10.0, 20.0)
		var state := 2 if t < 8.0 else (1 if t < 10.0 else 0)
		for k in 3:
			(lamps[k] as StandardMaterial3D).emission_energy_multiplier = 4.0 if k == state else 0.05
	_move_cars(delta)


# ------------------------------------------------------------------ traffic

func car(color: Color) -> Node3D:
	if has_model("kei_car"):
		var n := Node3D.new()
		var kind := "kei_car" if color.r > color.b else "sedan"
		var m := prop(kind, Vector3.ZERO, PI / 2, 4.2 if kind == "sedan" else 3.6, false, n)
		var spot := SpotLight3D.new()
		spot.light_color = Color(1, 0.95, 0.85)
		spot.light_energy = 3.0
		spot.spot_range = 14.0
		spot.spot_angle = 30.0
		spot.position = Vector3(0, 0.75, 2.2)
		spot.rotation.x = -0.12
		spot.rotation.y = PI
		n.add_child(spot)
		return n
	var n := Node3D.new()
	var paint := mat(color, 0.25, 0.6)
	paint.clearcoat_enabled = true
	paint.clearcoat = 0.8
	var glass := mat(Color(0.06, 0.08, 0.12), 0.05, 0.4)
	box(Vector3(1.8, 0.6, 4.2), Vector3(0, 0.62, 0), paint, false, n)
	box(Vector3(1.6, 0.55, 2.1), Vector3(0, 1.18, -0.2), glass, false, n)
	box(Vector3(1.62, 0.06, 2.0), Vector3(0, 1.47, -0.2), paint, false, n)
	var tire := mat(Color(0.05, 0.05, 0.06), 0.9)
	for x in [-0.85, 0.85]:
		for z in [-1.35, 1.35]:
			var w := cyl(0.34, 0.34, 0.26, Vector3(x, 0.34, z), tire, n)
			w.rotation.z = PI / 2
	var head := glow_mat(Color(1, 0.95, 0.85), 3.0)
	var tail := glow_mat(Color(1, 0.1, 0.1), 2.5)
	for x in [-0.6, 0.6]:
		box(Vector3(0.35, 0.14, 0.05), Vector3(x, 0.72, 2.1), head, false, n)
		box(Vector3(0.35, 0.12, 0.05), Vector3(x, 0.74, -2.1), tail, false, n)
	var spot := SpotLight3D.new()
	spot.light_color = Color(1, 0.95, 0.85)
	spot.light_energy = 3.0
	spot.spot_range = 14.0
	spot.spot_angle = 30.0
	spot.position = Vector3(0, 0.75, 2.2)
	spot.rotation.x = -0.12
	spot.rotation.y = PI
	n.add_child(spot)
	return n


func _build_traffic() -> void:
	var colors := [Color("c02030"), Color("e8e8f0"), Color("202a40"), Color("e0a020"), Color("2a6aa0"), Color("303034")]
	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	# Parked cars along the curbs, with collision.
	for p in [[Vector3(4.2, 0, 16), 0.0], [Vector3(-4.2, 0, 21), PI], [Vector3(4.2, 0, -16), 0.0], [Vector3(16, 0, 4.2), PI / 2], [Vector3(-21, 0, -4.2), -PI / 2], [Vector3(-14, 0, 4.2), PI / 2]]:
		var c := car(colors[rng.randi() % colors.size()])
		c.position = p[0]
		c.rotation.y = p[1]
		add_child(c)
		var body := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = Vector3(1.9, 1.5, 4.3)
		cs.shape = sh
		cs.position.y = 0.75
		body.add_child(cs)
		c.add_child(body)
	# Moving cars: two per road, opposite lanes.
	for spec in [["x", 2.0, 1.0, -30.0], ["x", -2.0, -1.0, 12.0], ["z", -2.0, 1.0, -8.0], ["z", 2.0, -1.0, 24.0]]:
		var c := car(colors[rng.randi() % colors.size()])
		add_child(c)
		c.set_meta("moves", true)
		cars.append({"node": c, "axis": spec[0], "lane": spec[1], "dir": spec[2], "pos": spec[3], "speed": 9.0})


func _move_cars(delta: float) -> void:
	for c in cars:
		var target := 9.0
		var n: Node3D = c["node"]
		var ahead: Vector3 = Vector3(c["dir"], 0, 0) if c["axis"] == "x" else Vector3(0, 0, c["dir"])
		# Stop for the player or for a red light before the crossing.
		if player:
			var to := player.global_position - n.global_position
			to.y = 0
			if to.dot(ahead) > 0.0 and to.dot(ahead) < 7.0 and absf(to.dot(Vector3(ahead.z, 0, ahead.x))) < 1.6:
				target = 0.0
		var p: float = c["pos"]
		var before_cross := (p * float(c["dir"])) < -8.5 and (p * float(c["dir"])) > -12.0
		var phase := fmod(_time, 20.0)
		var green := (phase < 9.0) if c["axis"] == "x" else (phase >= 10.0 and phase < 19.0)
		if before_cross and not green:
			target = 0.0
		c["speed"] = move_toward(c["speed"], target, delta * (14.0 if target < c["speed"] else 5.0))
		if wide:
			# The avenues end at plazas now, so traffic turns around at the end of each one.
			var lane: float = c["lane"]
			var d: float = c["dir"]
			if c.has("turn"):
				var t: float = float(c["turn"]) + delta * maxf(float(c["speed"]), 3.0) * 0.55 / (PI * absf(lane))
				var ang := t * PI
				var along := d * (31.0 + absf(lane) * sin(ang))
				var across := lane * cos(ang)
				var vel_along := d * cos(ang)
				var vel_across := -lane / absf(lane) * sin(ang)
				if c["axis"] == "x":
					n.position = Vector3(along, 0, across)
					n.rotation.y = atan2(vel_along, vel_across)
				else:
					n.position = Vector3(across, 0, along)
					n.rotation.y = atan2(vel_across, vel_along)
				if t >= 1.0:
					c.erase("turn")
					c["lane"] = -lane
					c["dir"] = -d
					c["pos"] = d * 31.0
				else:
					c["turn"] = t
				continue
			p += d * float(c["speed"]) * delta
			if p * d > 31.0:
				c["turn"] = 0.0
				p = d * 31.0
		else:
			p += float(c["dir"]) * c["speed"] * delta
			if p > 40.0:
				p = -40.0
			elif p < -40.0:
				p = 40.0
		c["pos"] = p
		if c["axis"] == "x":
			n.position = Vector3(p, 0, c["lane"])
			n.rotation.y = PI / 2 if c["dir"] > 0 else -PI / 2
		else:
			n.position = Vector3(c["lane"], 0, p)
			n.rotation.y = 0.0 if c["dir"] > 0 else PI


func _build_walls() -> void:
	var wall := StandardMaterial3D.new()
	wall.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	wall.albedo_color = Color(0, 0, 0, 0)
	for side in [-1, 1]:
		box(Vector3(80, 6, 1), Vector3(0, 3, side * 34.5), wall).visible = false
		box(Vector3(1, 6, 80), Vector3(side * 34.5, 3, 0), wall).visible = false
