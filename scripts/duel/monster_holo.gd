class_name MonsterHolo
extends MeshInstance3D
## The monster itself, standing over its card as a hologram for as long as it is face-up on the
## field. It floats and breathes, leans into an attack when its card lifts, flashes when hit and
## breaks apart into pixels when it leaves. It follows its card, so every card animation moves it.
##
## (0.58.0) It has depth now: three planes, one behind the other. At the back, a halo in the
## colour of its Attribute with a faint echo of the picture and the light coming up from the
## card; in the middle the monster; in front, a few motes that drift past it. Each Attribute
## moves its own way (embers, bubbles, gusts, dust, sparkles, sinking wisps), bigger monsters
## stand taller, and a signature monster has an idle of its own: its own two colours, a circle
## turning under its feet and a gleam that crosses it every few seconds.

const CODE := """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, world_vertex_coords;
uniform sampler2D art : source_color, filter_linear_mipmap;
uniform vec3 tint : source_color = vec3(0.3, 0.9, 1.0);
uniform vec2 size = vec2(1.0, 1.0);
uniform float appear = 0.0;     // 0 not there, 1 fully projected
uniform float flash = 0.0;      // white hit flash
uniform float dim = 0.0;        // 1 in Defense Position
uniform float power = 0.0;      // 1 while attacking
uniform float shatter = 0.0;    // 0 whole, 1 gone
uniform float seed = 0.0;
uniform float shade = 1.0;      // below 1 while the player is choosing among other cards
uniform float ace = 0.0;        // 1 for a signature monster
uniform vec3 tint2 : source_color = vec3(1.0);
varying vec2 uv;
float hash(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1)) + seed) * 43758.5453); }
void vertex() {
	uv = UV;
	vec3 base = MODEL_MATRIX[3].xyz;
	vec3 cam = INV_VIEW_MATRIX[3].xyz;
	vec3 look = normalize(vec3(cam.x - base.x, 0.0, cam.z - base.z) + vec3(0.0, 0.0, 0.0001));
	vec3 right = normalize(cross(vec3(0.0, 1.0, 0.0), look));
	float breathe = 1.0 + sin(TIME * 2.1 + seed) * 0.018 + power * 0.16;
	float grow = mix(0.35, 1.0, smoothstep(0.0, 1.0, appear)) * (1.0 - dim * 0.18) * (1.0 + shatter * 0.25);
	float bob = sin(TIME * 1.5 + seed * 1.7) * 0.035 + power * 0.12;
	vec2 l = vec2((UV.x - 0.5) * size.x, (1.0 - UV.y) * size.y) * breathe * grow;
	// Lean back a little so it faces the high duel camera instead of standing bolt upright.
	vec3 up = normalize(vec3(0.0, 1.0, 0.0) - look * 0.38);
	VERTEX = base + right * l.x + up * (l.y + 0.1 + bob);
}
void fragment() {
	vec4 t = texture(art, uv);
	vec2 c = uv - 0.5;
	// The whole picture is projected (nothing of the monster is trimmed away), and its border
	// thins out into scan lines, the way a projection ends, instead of stopping in a straight cut.
	float rad = 0.15;
	vec2 dd = abs(c) - vec2(0.5 - rad);
	float sd = length(max(dd, vec2(0.0))) + min(max(dd.x, dd.y), 0.0) - rad;
	float edge = smoothstep(0.0, -0.11, sd);
	float lines = sin(uv.y * 210.0 + TIME * 2.4 + seed) * 0.5 + 0.5;
	float mask = clamp(edge + edge * (1.0 - edge) * (lines - 0.55) * 1.6, 0.0, 1.0);
	float foot = smoothstep(1.0, 0.82, uv.y);
	float scan = 0.9 + 0.1 * sin(uv.y * 160.0 - TIME * 5.0);
	float flick = 0.96 + 0.04 * sin(TIME * 23.0 + seed);
	vec3 col = t.rgb * scan * flick * (1.12 - dim * 0.38) + tint * (0.08 + power * 0.25);
	col = mix(col, mix(col, vec3(0.45, 0.6, 0.9), 0.45), dim);
	// A signature monster: a gleam crosses it every few seconds.
	float sweep = fract(TIME * 0.22 + seed * 0.13) * 3.2 - 1.1;
	float gleam = smoothstep(0.16, 0.0, abs(uv.x + (1.0 - uv.y) * 0.55 - sweep));
	col += mix(tint2, vec3(1.0), 0.5) * gleam * 0.55 * ace * (1.0 - dim);
	col = mix(col, vec3(1.0), clamp(flash, 0.0, 1.0));
	// Rim of the projector's color where the picture thins out.
	col += tint * (1.0 - mask) * mask * 2.2;
	// Projected from the card upward when it appears.
	float rise = smoothstep(0.0, 0.12, appear * 1.15 - (1.0 - uv.y));
	// Breaking apart: squares drop out at random, the last ones burn white.
	vec2 cell = floor(uv * 14.0);
	float n = hash(cell);
	float alive = step(shatter * 1.1, n);
	col = mix(col, vec3(1.0), smoothstep(0.0, 0.18, shatter) * step(n, shatter * 1.1 + 0.16));
	ALBEDO = col * shade;
	ALPHA = mask * foot * rise * alive * (0.94 - dim * 0.22) * mix(0.55, 1.0, shade);
}
"""

## The planes behind and in front of the picture: halo, echo, projector light, motes.
const AURA := """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, world_vertex_coords, blend_add;
uniform sampler2D art : source_color, filter_linear_mipmap;
uniform vec3 tint : source_color = vec3(0.3, 0.9, 1.0);
uniform vec3 tint2 : source_color = vec3(1.0);
uniform vec2 size = vec2(1.0, 1.0);
uniform vec3 pad = vec3(0.5, 0.55, 0.12);   // room around the picture: sides, above, below
uniform float appear = 0.0;
uniform float dim = 0.0;
uniform float power = 0.0;
uniform float shatter = 0.0;
uniform float seed = 0.0;
uniform float shade = 1.0;
uniform float front = 0.0;      // 1: the plane of motes in front of the picture
uniform float depth = -0.11;    // how far behind (or in front of) the picture this plane hangs
uniform float ace = 0.0;
uniform int mode = 0;           // how its Attribute moves (see MODES)
varying vec2 lp;
float hash(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1)) + seed) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}
void vertex() {
	vec3 base = MODEL_MATRIX[3].xyz;
	vec3 cam = INV_VIEW_MATRIX[3].xyz;
	vec3 look = normalize(vec3(cam.x - base.x, 0.0, cam.z - base.z) + vec3(0.0, 0.0, 0.0001));
	vec3 right = normalize(cross(vec3(0.0, 1.0, 0.0), look));
	float breathe = 1.0 + sin(TIME * 2.1 + seed) * 0.018 + power * 0.16;
	float grow = mix(0.35, 1.0, smoothstep(0.0, 1.0, appear)) * (1.0 - dim * 0.18) * (1.0 + shatter * 0.25);
	float bob = sin(TIME * 1.5 + seed * 1.7) * 0.035 + power * 0.12;
	vec2 q = vec2((UV.x - 0.5) * (size.x + pad.x * 2.0), (1.0 - UV.y) * (size.y + pad.y + pad.z) - pad.z);
	lp = q;
	vec2 l = q * breathe * grow;
	vec3 up = normalize(vec3(0.0, 1.0, 0.0) - look * 0.38);
	VERTEX = base + look * depth + right * l.x + up * (l.y + 0.1 + bob);
}
// One sheet of motes: a grid that slides with `vel`, one mote in some of its cells.
// shape 0 soft dot, 1 hollow bubble, 2 square chip, 3 four-point sparkle.
float motes(vec2 p, vec2 vel, vec2 dens, float r, vec2 stretch, float twinkle, float fill, int shape, float sd) {
	vec2 g = (p - vel * TIME) * dens;
	vec2 id = floor(g);
	vec2 f = fract(g) - 0.5;
	float h = hash(id + sd);
	vec2 j = vec2(hash(id + sd + 3.1), hash(id + sd + 7.7)) - 0.5;
	vec2 d = (f - j * 0.55) * stretch;
	float len = length(d);
	float m = smoothstep(r, 0.0, len);
	if (shape == 1) { m = smoothstep(r * 0.3, 0.0, abs(len - r * 0.7)) + smoothstep(r * 0.3, 0.0, length(d + vec2(r * 0.25, -r * 0.25))) * 0.7; }
	if (shape == 2) { m = step(max(abs(d.x), abs(d.y)), r * 0.55); }
	if (shape == 3) { m = smoothstep(r, 0.0, len) * clamp(1.0 - abs(d.x) * abs(d.y) * (90.0 / (r * r * 16.0 + 0.001)) * 0.02, 0.0, 1.0) + smoothstep(r * 0.25, 0.0, len); }
	float tw = mix(1.0, 0.5 + 0.5 * sin(TIME * (2.5 + h * 5.0) + h * 40.0), twinkle);
	return m * step(1.0 - fill, h) * tw;
}
void fragment() {
	vec2 p = lp;
	vec2 c = vec2(p.x, p.y - size.y * 0.5);
	float rad = 0.12;
	vec2 dd = abs(c) - (size * 0.5 - vec2(rad));
	float sd = length(max(dd, vec2(0.0))) + min(max(dd.x, dd.y), 0.0) - rad;
	float out_d = max(sd, 0.0);
	float t = TIME;
	float f = mix(1.0, 1.7, front);      // (the front plane: fewer, bigger, nearer)
	float fill = mix(0.42, 0.2, front) * (1.0 + ace * 0.35);
	// Motes live around the picture and thin out away from it.
	float near = exp(-out_d * mix(3.2, 2.2, front));
	vec2 sway = vec2(sin(p.y * 3.0 + t * 1.3 + seed) * 0.06, 0.0);
	float m = 0.0;
	vec3 mcol = mix(tint, vec3(1.0), 0.35);
	float lick = noise(vec2(p.x * 4.0, p.y * 3.0 - t * 0.5));
	float halo_k = 5.5;
	float extra = 0.0;
	if (mode == 1) {            // FIRE: embers climbing, a halo that licks upward
		m = motes(p + sway * 0.5, vec2(0.0, 0.6), vec2(9.0, 5.0) / f, 0.2, vec2(1.0, 0.55), 0.6, fill, 0, 1.0)
			+ motes(p, vec2(0.05, 0.95), vec2(13.0, 7.0) / f, 0.16, vec2(1.0, 0.5), 0.8, fill * 0.7, 0, 9.0);
		lick = noise(vec2(p.x * 5.0, p.y * 3.5 - t * 2.2));
		halo_k = mix(7.0, 3.0, lick) - smoothstep(0.0, size.y, p.y) * 1.2;
		mcol = mix(tint, vec3(1.0, 0.9, 0.5), 0.5);
	} else if (mode == 2) {     // WATER: bubbles going up, slowly, swaying
		m = motes(p + sway, vec2(0.0, 0.24), vec2(6.0) / f, 0.3, vec2(1.0), 0.0, fill, 1, 2.0)
			+ motes(p - sway, vec2(0.0, 0.36), vec2(9.0) / f, 0.26, vec2(1.0), 0.0, fill * 0.6, 1, 5.0);
		lick = 0.5 + 0.5 * sin(out_d * 26.0 - t * 2.4);
		halo_k = 6.0;
	} else if (mode == 3) {     // WIND: gusts going by
		m = motes(p, vec2(1.3, 0.3), vec2(2.4, 9.0) / f, 0.3, vec2(0.3, 1.0), 0.0, fill, 0, 3.0)
			+ motes(p, vec2(1.9, 0.5), vec2(3.0, 13.0) / f, 0.24, vec2(0.25, 1.0), 0.0, fill * 0.7, 0, 6.0);
		lick = noise(vec2(p.x * 3.0 - t * 2.4, p.y * 6.0));
		halo_k = 6.5;
	} else if (mode == 4) {     // EARTH: chips and dust settling
		m = motes(p, vec2(0.0, -0.14), vec2(7.0) / f, 0.3, vec2(1.0), 0.0, fill, 2, 4.0) * 0.8
			+ motes(p + sway, vec2(0.02, -0.07), vec2(12.0) / f, 0.2, vec2(1.0), 0.3, fill * 0.8, 0, 8.0);
		halo_k = 7.0;
	} else if (mode == 5) {     // LIGHT: sparkles, and rays fanning out behind
		m = motes(p, vec2(0.0, 0.07), vec2(6.5) / f, 0.36, vec2(1.0), 1.0, fill * 1.2, 3, 5.0)
			+ motes(p, vec2(0.02, 0.1), vec2(11.0) / f, 0.3, vec2(1.0), 1.0, fill * 0.8, 3, 2.0);
		float ang = atan(c.y, c.x);
		extra = pow(abs(sin(ang * 7.0 + t * 0.25 + seed)), 10.0) * exp(-out_d * 2.6) * 0.5 * (1.0 - front);
		mcol = mix(tint, vec3(1.0), 0.6);
	} else if (mode == 6) {     // DARK: wisps sinking, a wide slow smoke
		m = motes(p + sway, vec2(0.0, -0.32), vec2(8.0, 3.6) / f, 0.26, vec2(1.0, 0.4), 0.3, fill, 0, 6.0)
			+ motes(p - sway, vec2(0.0, -0.2), vec2(12.0, 5.0) / f, 0.2, vec2(1.0, 0.4), 0.5, fill * 0.7, 0, 3.0);
		lick = noise(vec2(p.x * 3.0 + sin(t * 0.4) * 0.6, p.y * 2.4 + t * 0.7));
		halo_k = mix(5.0, 2.6, lick);
	} else if (mode == 7) {     // lightning: arcs that jump around its edge
		float tick = floor(t * 13.0);
		float ang2 = atan(c.y, c.x);
		float seg = floor((ang2 + 3.14159) / 6.28318 * 7.0);
		float on = step(0.62, hash(vec2(seg, tick)));
		float jag = (noise(vec2(ang2 * 9.0, tick * 3.7)) - 0.5) * 0.22;
		extra = smoothstep(0.035, 0.0, abs(sd - 0.11 - jag)) * on * 1.2 * (1.0 - front);
		m = motes(p, vec2(0.0, 0.12), vec2(8.0) / f, 0.26, vec2(1.0), 1.0, fill * 0.8, 3, 7.0);
		mcol = mix(tint, vec3(1.0), 0.6);
	} else if (mode == 8) {     // petals or feathers coming down across it
		m = motes(p + sway * 2.0, vec2(-0.16, -0.3), vec2(5.5, 6.5) / f, 0.3, vec2(0.6, 1.3), 0.0, fill, 0, 8.0)
			+ motes(p - sway * 2.0, vec2(-0.26, -0.42), vec2(8.0, 9.0) / f, 0.26, vec2(1.3, 0.6), 0.0, fill * 0.7, 0, 1.0);
	} else {
		m = motes(p + sway, vec2(0.0, 0.18), vec2(8.0) / f, 0.24, vec2(1.0), 0.6, fill, 0, 0.0);
	}
	float v = m * near * mix(0.85, 1.25, front);
	vec3 col = mcol * v;
	if (front < 0.5) {
		// The halo, the echo of the picture and the light coming up from the card.
		float halo = exp(-out_d * max(halo_k, 1.6)) * (0.15 + 0.24 * lick) * (1.0 + ace * 0.5 + power * 0.8);
		col += mix(tint, tint2, clamp(out_d * 2.2, 0.0, 1.0) * ace) * halo;
		col += mix(tint, vec3(1.0), 0.4) * extra;
		vec2 guv = vec2(c.x / (size.x * 1.14) + 0.5, 0.5 - c.y / (size.y * 1.14));
		float inb = step(0.0, guv.x) * step(guv.x, 1.0) * step(0.0, guv.y) * step(guv.y, 1.0);
		vec3 echo = texture(art, guv).rgb;
		col += tint * dot(echo, vec3(0.34)) * 0.3 * inb;
		float cw = mix(0.24, size.x * 0.44, smoothstep(-0.1, 0.34, p.y));
		float cone = smoothstep(cw, cw * 0.45, abs(p.x)) * smoothstep(0.42, -0.1, p.y) * step(-0.11, p.y);
		col += tint * cone * (0.3 + 0.12 * sin(p.x * 70.0 + t * 3.0));
	}
	float life = smoothstep(0.25, 1.0, appear) * (1.0 - smoothstep(0.0, 0.6, shatter)) * (1.0 - dim * 0.45) * shade;
	// (nothing may show at the edge of the plane)
	vec2 e = vec2(abs(p.x) / (size.x * 0.5 + pad.x), max((p.y - size.y) / pad.y, 0.0));
	float border = (1.0 - smoothstep(0.82, 1.0, e.x)) * (1.0 - smoothstep(0.75, 1.0, e.y));
	ALBEDO = col * life * border;
	ALPHA = clamp(max(col.r, max(col.g, col.b)) * life * border, 0.0, 1.0);
}
"""

## The floor under it: a pool of light, and for a signature monster a circle that keeps turning.
const POOL := """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, blend_add;
uniform vec3 tint : source_color = vec3(1.0);
uniform vec3 tint2 : source_color = vec3(1.0);
uniform float alpha = 0.0;
uniform float ace = 0.0;
uniform float star = 0.0;
uniform float pool = 1.0;       // radius of the pool of light, in UV units from the middle
uniform float seed = 0.0;
void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float r = length(p);
	float v = pow(clamp(1.0 - r / pool, 0.0, 1.0), 2.0) * 0.75;
	vec3 col = tint * v;
	if (ace > 0.5) {
		float a = atan(p.y, p.x);
		float spin = TIME * 0.45 + seed;
		float ring = smoothstep(0.022, 0.0, abs(r - 0.84)) + smoothstep(0.014, 0.0, abs(r - 0.74)) * 0.7;
		float tk = abs(fract((a + spin) / 6.2831853 * 32.0) - 0.5);
		ring += smoothstep(0.4, 0.5, tk) * step(0.75, r) * step(r, 0.83) * 0.7;
		float dash = smoothstep(0.016, 0.0, abs(r - 0.56)) * (0.5 + 0.5 * smoothstep(-0.2, 0.2, sin((a - spin * 1.6) * 9.0)));
		float fig = 0.0;
		if (star > 2.5) {
			float seg = 6.2831853 / star;
			float a1 = mod(a - spin * 0.7, seg) - seg * 0.5;
			float a2 = mod(a - spin * 0.7 + seg * 0.5, seg) - seg * 0.5;
			float inside = step(r, 0.75);
			fig = (smoothstep(0.014, 0.0, abs(r * cos(a1) - 0.74 * cos(seg * 0.5))) + smoothstep(0.014, 0.0, abs(r * cos(a2) - 0.74 * cos(seg * 0.5)))) * inside * 0.6;
		}
		float beat = fract(TIME * 0.4 + seed);
		float wave = smoothstep(0.03, 0.0, abs(r - beat * 0.95)) * (1.0 - beat) * 0.8;
		col += mix(tint, tint2, 0.5 + 0.5 * sin(a * 2.0 + spin)) * (ring + dash + fig + wave) * 2.1;
	}
	col *= smoothstep(1.0, 0.94, r);
	ALBEDO = col * alpha;
	ALPHA = clamp(max(col.r, max(col.g, col.b)) * alpha, 0.0, 1.0);
}
"""

## How each Attribute moves, and how each signature figure does (SummonShow.SIGNATURE).
const MODES := {"FIRE": 1, "WATER": 2, "WIND": 3, "EARTH": 4, "LIGHT": 5, "DARK": 6, "DIVINE": 5}
const FIGURE_MODES := {"flames": 1, "waves": 2, "streaks": 3, "feathers": 8, "hex": 4, "gears": 4, "rays": 5, "stars": 5,
	"galaxy": 5, "cards": 5, "circle": 6, "lightning": 7, "petals": 8}
const FIGURE_STARS := {"circle": 3.0, "gears": 4.0, "stars": 5.0, "galaxy": 5.0, "rays": 4.0, "hex": 3.0}

static var _sh: Shader
static var _aura_sh: Shader
static var _pool_sh: Shader

var card: Node3D           # the Card3D it stands over
var inst                   # the card instance in the duel state
var _mat: ShaderMaterial
var _appear := 0.0
var _delay := 0.0
var _flash := 0.0
var _power := 0.0
var _dim := 0.0
var _want_dim := 0.0
var _gone := false
var _rest_y := 0.0
var _ring: MeshInstance3D
var _layers: Array = []       # the planes behind and in front (ShaderMaterials)
var is_ace := false
var height := 1.0


## How tall a monster stands: by its Level (or Rank) and its ATK. A Level 1 with nothing to it
## is under a metre; a Level 12 with 4000 is close to twice that.
static func height_for(data: Dictionary) -> float:
	var lvl := float(int(data.get("level", 4)))
	var atk := 0.0
	var raw = data.get("atk", 0)
	if typeof(raw) in [TYPE_INT, TYPE_FLOAT]:
		atk = float(raw)
	return 0.94 + clampf(lvl - 1.0, 0.0, 11.0) / 11.0 * 0.42 + clampf((atk - 1000.0) / 3000.0, 0.0, 1.0) * 0.26


## (0.88.0) Lumen's own monsters stand on the field in 3D instead of as a picture over the card.
## (0.90.0) Raul, on seeing it: every Echo monster, not only her forms; each one THE figure on its
## card, not the little spirit with things added ("Lumen Echo Aurora luce como Lumen normal, no como
## la foto de la carta"); and facing the opponent, not the player. So:
##   - the ten cards that have a painting have a model made from that painting
##     (assets/models/echo/<card id>.glb, Meshy image-to-3D from assets/originals/<id>.png);
##   - Lumen, Echo Spirit is the spirit herself (LumenSpirit, the one that walks with you);
##   - Echo Twin is two of her, side by side.
## LUMEN_3D is what a card falls back to if its model file is not there.
const LUMEN_3D := {99200001: 0, 99200002: 1, 99200003: 2, 99200004: 3, 99200005: 4, 99200006: 8, 99200007: 9}
const ECHO_MODEL := "res://assets/models/echo/%d.glb"
const ECHO_TWIN := 99200023
var _three_d := false         # this one is a figure in 3D (everything below)
var _spirit: LumenSpirit
var _spirit2: LumenSpirit     # (Echo Twin's other half)
var _model: Node3D            # a made model, when the card has one
var _pivot: Node3D            # it hangs from this: it faces the opponent, leans, darts, shrinks
var _recoil := 0.0
var _idle_in := 4.0
var _struck := false          # (the turn of an attack is thrown once per attack)
var _mood_for := 0.0
var _away := 0.0              # 0 here .. 1 gone (leaving the field)
var _mt := 0.0                # a model's own clock, hop, turn and tear (a spirit has her own)
var _m_hop := 0.0
var _m_turn := 0.0
var _m_tear := 0.0
var _m_scale := 1.0


static func is_spirit(card_id: int) -> bool:
	if int(Settings.gfx.get("detail", 2)) < 1:
		return false
	return LUMEN_3D.has(card_id) or card_id == ECHO_TWIN or ResourceLoader.exists(ECHO_MODEL % card_id)


func _hop3() -> void:
	if _spirit:
		_spirit.hop()
	if _spirit2:
		_spirit2.hop()
	_m_hop = 1.0


func _turn3() -> void:
	if _spirit:
		_spirit.spin()
	if _spirit2:
		_spirit2.spin()
	_m_turn = 1.0


func _tear3(sec: float) -> void:
	if _spirit:
		_spirit.glitch(sec)
	if _spirit2:
		_spirit2.glitch(sec)
	_m_tear = sec


func _mood3(m: String) -> void:
	if _spirit:
		_spirit.mood = m
	if _spirit2:
		_spirit2.mood = m


func _setup_spirit(color: Color) -> void:
	_three_d = true
	var sig: Array = SummonShow.SIGNATURE.get(str(inst.data.get("name", "")), [])
	var color2 := color.lightened(0.45)
	if sig.size() >= 3:
		color = Color(str(sig[0]))
		color2 = Color(str(sig[1]))
	is_ace = true
	height = height_for(inst.data)
	_pivot = Node3D.new()
	add_child(_pivot)
	var id := int(inst.id)
	var path := ECHO_MODEL % id
	if ResourceLoader.exists(path):
		TexFit.before(path)
		_model = (load(path) as PackedScene).instantiate() as Node3D
		_pivot.add_child(_model)
		_fit_model(height * 1.12)
	elif id == ECHO_TWIN:
		for k in 2:
			var tw := LumenSpirit.new()
			tw.size = height * 0.74
			tw.bright = 0.3
			tw.bonds = 0
			tw.position = Vector3(-0.2 if k == 0 else 0.2, 0.0, 0.05 if k == 0 else -0.05)
			_pivot.add_child(tw)
			if k == 0:
				_spirit = tw
			else:
				_spirit2 = tw
				tw._recolor(Color("fff0fa"), Color("ff8fd6"), Color("d8b8ff"), 0.6 * tw.bright, Color("ffb0e0"))
	else:
		_spirit = LumenSpirit.new()
		_spirit.form = int(LUMEN_3D.get(id, 0))
		_spirit.size = height * 0.92
		_spirit.bright = 0.3
		_spirit.bonds = 5 if _spirit.form > 0 else StoryProgress.bonds()
		_pivot.add_child(_spirit)
	_pivot.scale = Vector3.ONE * 0.01
	# The pool of light it floats over. (Not the wide circle of a signature monster: with two or
	# three of them side by side the circles ran into each other and the row was all rings.)
	if _pool_sh == null:
		_pool_sh = Shader.new()
		_pool_sh.code = POOL
	_ring = MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(1.25, 1.25)
	_ring.mesh = pm
	var rm := ShaderMaterial.new()
	rm.shader = _pool_sh
	rm.set_shader_parameter("tint", color)
	rm.set_shader_parameter("tint2", color2)
	rm.set_shader_parameter("alpha", 0.0)
	rm.set_shader_parameter("ace", 0.0)
	rm.set_shader_parameter("star", 0.0)
	rm.set_shader_parameter("pool", 0.95 / 1.25)
	rm.set_shader_parameter("seed", randf() * 20.0)
	_ring.material_override = rm
	_ring.position.y = 0.03
	add_child(_ring)
	if is_instance_valid(card):
		_rest_y = card.global_position.y
		global_position = card.global_position


## A made model is brought to the height the monster stands at, its feet on the floor and its middle
## over the card, and painted as it is on its card: its own colours, not lit by the table's lamps
## (they are several times too strong for it and washed it white).
func _fit_model(tall: float) -> void:
	var box := AABB()
	var first := true
	for n in _model.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.mesh == null:
			continue
		var t := Transform3D.IDENTITY
		var up: Node = mi
		while up != null and up != _model:
			t = (up as Node3D).transform * t
			up = up.get_parent()
		var bb := t * mi.mesh.get_aabb()
		box = bb if first else box.merge(bb)
		first = false
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for si in mi.mesh.get_surface_count():
			var src := mi.mesh.surface_get_material(si) as BaseMaterial3D
			if src == null:
				continue
			var own := StandardMaterial3D.new()
			own.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			own.albedo_texture = src.albedo_texture
			own.albedo_color = Color(0.94, 0.94, 0.94)
			own.cull_mode = BaseMaterial3D.CULL_DISABLED
			own.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
			mi.set_surface_override_material(si, own)
	if first or box.size.y <= 0.001:
		return
	_m_scale = tall / box.size.y
	_model.scale = Vector3.ONE * _m_scale
	_model.position = Vector3(-box.get_center().x, -box.position.y, -box.get_center().z) * _m_scale


func _process_spirit(delta: float) -> void:
	if _delay > 0.0:
		_delay -= delta
		if _delay <= 0.0:
			# It arrives: out of a point of light, turning once, with a little jump at the end.
			_turn3()
			_tear3(0.18)
			var b := get_parent()
			if b != null and b.has_method("_ring_fx"):
				b._ring_fx(global_position + Vector3(0, 0.05, 0), Color("ffffff"), 0.9, 0.0, 0.9)
		return
	var was := _appear
	_appear = minf(1.0, _appear + delta / maxf(0.05, Settings.t(0.5)))
	if was < 1.0 and _appear >= 1.0:
		_hop3()
	_flash = maxf(0.0, _flash - delta * 3.5)
	_recoil = maxf(0.0, _recoil - delta * 3.2)
	_dim = lerpf(_dim, _want_dim, clampf(delta * 8.0, 0.0, 1.0))
	if is_instance_valid(card):
		var cp := card.global_position
		var lifted := clampf((cp.y - _rest_y - 0.12) / 0.4, 0.0, 1.0)
		_power = lerpf(_power, lifted, clampf(delta * 14.0, 0.0, 1.0))
		global_position = Vector3(cp.x, _rest_y, cp.z)
	# An attack: it turns once as it goes in.
	if _power > 0.5 and not _struck:
		_struck = true
		_turn3()
		_mood3("happy")
		_mood_for = 1.2
	elif _power < 0.1:
		_struck = false
	if _mood_for > 0.0:
		_mood_for -= delta
		if _mood_for <= 0.0:
			_mood3("calm")
	# Now and then, on its own: a little jump, or a turn on the spot.
	_idle_in -= delta
	if _idle_in <= 0.0 and _away <= 0.0:
		_idle_in = randf_range(5.0, 9.0)
		if _dim < 0.5 and _power < 0.1:
			if randf() < 0.65:
				_hop3()
			else:
				_turn3()
	# A model's own life (a spirit has hers): it floats, sways and breathes.
	_mt += delta
	_m_hop = maxf(0.0, _m_hop - delta * 2.4)
	_m_turn = maxf(0.0, _m_turn - delta * 1.5)
	_m_tear = maxf(0.0, _m_tear - delta)
	var float_y := 0.0
	var turn := 0.0
	var sway := 0.0
	if _model != null:
		float_y = sin(_mt * 2.1) * 0.04 + absf(sin(_m_hop * PI)) * 0.22
		turn = (1.0 - _m_turn) * TAU if _m_turn > 0.0 else 0.0
		sway = sin(_mt * 1.3) * 0.04
		var br := 1.0 + sin(_mt * 2.1 + 1.2) * 0.02
		var tear_x := (1.0 + sin(_mt * 90.0) * 0.12) if _m_tear > 0.0 else 1.0
		_model.scale = Vector3(_m_scale * tear_x / br, _m_scale * br, _m_scale / br)
		_model.visible = _m_tear <= 0.0 or fmod(_mt, 0.08) < 0.055
	# It faces the opponent: your own away from you, theirs toward you. And it is tipped away from
	# the camera (which looks down from behind you), so what you see is the figure, not the top of
	# its head: yours leans in toward the fight, theirs leans back.
	var mine := global_position.z > 0.0
	var yaw := PI if mine else 0.0
	var ease_in := 1.0 - pow(1.0 - _appear, 3.0)
	var over := 1.0 + sin(_appear * PI) * 0.18          # (a little too big on the way in, then its size)
	var k := ease_in * over * (1.0 - _dim * 0.16) * (1.0 + _power * 0.14) * (1.0 - _away)
	_pivot.scale = Vector3.ONE * maxf(k, 0.01)
	var tip := -0.42 + (-_power * 0.28 + _recoil * 0.3) * (1.0 if mine else -1.0)
	_pivot.basis = (Basis(Vector3.RIGHT, tip) * Basis(Vector3.UP, yaw + turn + (0.5 if _dim > 0.5 else 0.0) * _dim) * Basis(Vector3.FORWARD, sway + sin(_recoil * 22.0) * _recoil * 0.25)).scaled(Vector3.ONE * maxf(k, 0.01))
	var fwd := Vector3(0, 0, -1.0 if mine else 1.0)
	_pivot.position = Vector3(0, 0.2 + float_y + _power * 0.22 - _dim * 0.1 + _away * 0.8, 0) + fwd * (_power * 0.4 - _recoil * 0.22)
	(_ring.material_override as ShaderMaterial).set_shader_parameter("alpha", 0.55 * _appear * (1.0 - _dim * 0.5) * (1.0 - _away))


func setup(for_inst, on_card: Node3D, color: Color, delay := 0.0, ace := false) -> void:
	inst = for_inst
	card = on_card
	_delay = delay
	if is_spirit(int(inst.id)):
		_setup_spirit(color)
		return
	if _sh == null:
		_sh = Shader.new()
		_sh.code = CODE
		_aura_sh = Shader.new()
		_aura_sh.code = AURA
		_pool_sh = Shader.new()
		_pool_sh.code = POOL
	var art := Cards.get_art(inst.id)
	# A signature monster wears its own two colours and moves its own way.
	var sig: Array = SummonShow.SIGNATURE.get(str(inst.data.get("name", "")), [])
	is_ace = ace or sig.size() >= 3
	var color2 := color.lightened(0.45)
	var mode: int = MODES.get(str(inst.data.get("attribute", "")), 0)
	var star := 0.0
	if sig.size() >= 3:
		color = Color(str(sig[0]))
		color2 = Color(str(sig[1]))
		if color.get_luminance() < 0.2:
			color = color.lightened(0.35)
		if color2.get_luminance() < 0.2:
			color2 = color2.lightened(0.45)
		mode = FIGURE_MODES.get(str(sig[2]), mode)
		star = float(FIGURE_STARS.get(str(sig[2]), 0.0))
	var h := height_for(inst.data) * (1.07 if is_ace else 1.0)
	height = h
	var w := h * float(art.get_width()) / maxf(1.0, float(art.get_height()))
	var q := QuadMesh.new()
	q.size = Vector2(w, h)
	mesh = q
	var sd := randf() * 20.0
	_mat = ShaderMaterial.new()
	_mat.shader = _sh
	_mat.render_priority = 1
	_mat.set_shader_parameter("art", art)
	_mat.set_shader_parameter("tint", color)
	_mat.set_shader_parameter("tint2", color2)
	_mat.set_shader_parameter("ace", 1.0 if is_ace else 0.0)
	_mat.set_shader_parameter("size", Vector2(w, h))
	_mat.set_shader_parameter("seed", sd)
	material_override = _mat
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	extra_cull_margin = 4.0
	# The planes behind and in front of it. (The lowest graphics setting keeps only the back one.)
	var pad := Vector3(0.5, 0.55, 0.12)
	var planes: Array = [[0.0, -0.11, 0]]
	if int(Settings.gfx.get("detail", 2)) >= 1:
		planes.append([1.0, 0.2, 2])
	for spec in planes:
		var mi := MeshInstance3D.new()
		var aq := QuadMesh.new()
		aq.size = Vector2(w + pad.x * 2.0, h + pad.y + pad.z)
		mi.mesh = aq
		var am := ShaderMaterial.new()
		am.shader = _aura_sh
		am.render_priority = int(spec[2])
		am.set_shader_parameter("art", art)
		am.set_shader_parameter("tint", color)
		am.set_shader_parameter("tint2", color2)
		am.set_shader_parameter("size", Vector2(w, h))
		am.set_shader_parameter("pad", pad)
		am.set_shader_parameter("seed", sd)
		am.set_shader_parameter("front", float(spec[0]))
		am.set_shader_parameter("depth", float(spec[1]))
		am.set_shader_parameter("ace", 1.0 if is_ace else 0.0)
		am.set_shader_parameter("mode", mode)
		mi.material_override = am
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.extra_cull_margin = 5.0
		add_child(mi)
		_layers.append(am)
	# The pool of light it stands in (and, for a signature monster, its circle).
	_ring = MeshInstance3D.new()
	var pm := PlaneMesh.new()
	var span := 2.1 if is_ace else 0.95
	pm.size = Vector2(span, span)
	_ring.mesh = pm
	var rm := ShaderMaterial.new()
	rm.shader = _pool_sh
	rm.set_shader_parameter("tint", color)
	rm.set_shader_parameter("tint2", color2)
	rm.set_shader_parameter("alpha", 0.0)
	rm.set_shader_parameter("ace", 1.0 if is_ace else 0.0)
	rm.set_shader_parameter("star", star)
	rm.set_shader_parameter("pool", 0.95 / span)
	rm.set_shader_parameter("seed", sd)
	_ring.material_override = rm
	_ring.position.y = 0.03
	add_child(_ring)
	if is_instance_valid(card):
		_rest_y = card.global_position.y
		global_position = card.global_position


func set_shade(v: float) -> void:
	if _three_d:
		return
	if _mat:
		_mat.set_shader_parameter("shade", v)
	for am in _layers:
		am.set_shader_parameter("shade", v)


func set_defense(on: bool) -> void:
	_want_dim = 1.0 if on else 0.0


func hit() -> void:
	_flash = 1.0
	if _three_d:
		# Its picture tears for a moment and it is knocked back.
		_tear3(0.3)
		_mood3("scared")
		_mood_for = 0.8
		_recoil = 1.0


## Break apart and remove itself.
func shatter() -> void:
	if _gone:
		return
	_gone = true
	_flash = 0.6
	if _three_d:
		# It tears, turns, and goes up into a point of light.
		_gone = false          # (its own _process keeps running while it leaves)
		if _away > 0.0:
			return
		_away = 0.001
		_tear3(0.5)
		_turn3()
		var b := get_parent()
		var tws := create_tween()
		tws.tween_property(self, "_away", 1.0, Settings.t(0.45)).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_CUBIC)
		tws.tween_callback(func():
			if b != null and b.has_method("_ring_fx"):
				b._ring_fx(global_position + Vector3(0, 0.9, 0), Color("ffffff"), 0.5, 0.0, 0.3)
			queue_free())
		return
	var tw := create_tween()
	tw.tween_method(func(v: float):
		_mat.set_shader_parameter("shatter", v)
		for am in _layers:
			am.set_shader_parameter("shatter", v)
		(_ring.material_override as ShaderMaterial).set_shader_parameter("alpha", 0.55 * (1.0 - v)), 0.0, 1.0, Settings.t(0.45))
	tw.tween_callback(queue_free)


func _process(delta: float) -> void:
	if _three_d:
		_process_spirit(delta)
		return
	if _gone:
		return
	if _delay > 0.0:
		_delay -= delta
		return
	_appear = minf(1.0, _appear + delta / maxf(0.05, Settings.t(0.4)))
	_flash = maxf(0.0, _flash - delta * 3.5)
	_dim = lerpf(_dim, _want_dim, clampf(delta * 8.0, 0.0, 1.0))
	if is_instance_valid(card):
		var cp := card.global_position
		# A lifted card is a monster winding up or striking.
		var lifted := clampf((cp.y - _rest_y - 0.12) / 0.4, 0.0, 1.0)
		_power = lerpf(_power, lifted, clampf(delta * 14.0, 0.0, 1.0))
		global_position = Vector3(cp.x, _rest_y, cp.z)
	_mat.set_shader_parameter("appear", _appear)
	_mat.set_shader_parameter("flash", _flash)
	_mat.set_shader_parameter("dim", _dim)
	_mat.set_shader_parameter("power", _power)
	for am in _layers:
		am.set_shader_parameter("appear", _appear)
		am.set_shader_parameter("dim", _dim)
		am.set_shader_parameter("power", _power)
	(_ring.material_override as ShaderMaterial).set_shader_parameter("alpha", 0.55 * _appear * (1.0 - _dim * 0.5))
