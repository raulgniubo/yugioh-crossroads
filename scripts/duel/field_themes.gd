class_name FieldThemes
extends RefCounted
## Duel field looks. "auto" picks the opponent's home field.

const ORDER := ["crossroads", "kaibacorp", "battlecity", "pier", "academy", "reddorm", "bluehall", "satellite", "highway", "heartland",
	"campus", "meadow", "volcano", "peak", "ruins", "tide", "shadow"]

## Every field is a place. "surface" picks how its ground is painted (see GROUND_GLSL; the mat
## and the land around it share it), "day" lights it like the open air.
const THEMES := {
	"crossroads": {"name": "Crossroads", "base": Color("050a14"), "accent": Color("2de2e6"), "accent2": Color("7b5cff"),
		"pattern": 0, "sky_top": Color("02050c"), "sky_horizon": Color("0f2b44"), "fog": Color("0a1a2c"), "surface": 7,
		"blurb": "A stone plaza adrift between the four eras."},
	"kaibacorp": {"name": "Kaiba Corp Dome", "base": Color("06101f"), "accent": Color("7cc4ff"), "accent2": Color("e6f4ff"),
		"pattern": 1, "sky_top": Color("030a1c"), "sky_horizon": Color("1b4d96"), "fog": Color("0c2244"), "surface": 8,
		"blurb": "A steel arena floor under stadium lights and a full house."},
	"battlecity": {"name": "Battle City Streets", "base": Color("0f0a18"), "accent": Color("c08cff"), "accent2": Color("ffcf5a"),
		"pattern": 3, "sky_top": Color("0a0618"), "sky_horizon": Color("5a2a6a"), "fog": Color("24123a"), "surface": 27,
		"blurb": "A street crossing downtown, wet and lit by the signs."},
	"pier": {"name": "Domino Pier", "base": Color("2a1c10"), "accent": Color("ffd9a0"), "accent2": Color("ffffff"),
		"pattern": 0, "sky_top": Color("3a4a8c"), "sky_horizon": Color("ffab6a"), "fog": Color("f0b488"), "surface": 16, "day": true,
		"blurb": "A jetty between two boat slips, the harbor at sunset."},
	"academy": {"name": "Duel Academy Arena", "base": Color("170809"), "accent": Color("ff4d5e"), "accent2": Color("ffd166"),
		"pattern": 4, "sky_top": Color("120406"), "sky_horizon": Color("6a1f22"), "fog": Color("2c0c0e"), "surface": 10,
		"blurb": "The school's duel hall: a varnished court ringed in dorm colors."},
	"reddorm": {"name": "Red Dorm Cliff", "base": Color("1c2410"), "accent": Color("ffe9c2"), "accent2": Color("ffffff"),
		"pattern": 0, "sky_top": Color("36458c"), "sky_horizon": Color("ff9d5c"), "fog": Color("f2b890"), "surface": 13, "day": true,
		"blurb": "A worn lawn on the cliff by the red dorm, the sea below."},
	"bluehall": {"dark_paint": true, "name": "Blue Dorm Hall", "base": Color("0c1424"), "accent": Color("9cc8ff"), "accent2": Color("ffd98a"),
		"pattern": 1, "sky_top": Color("060b18"), "sky_horizon": Color("24406e"), "fog": Color("16264a"), "surface": 14,
		"blurb": "Marble, gold and blue banners under a chandelier."},
	"satellite": {"name": "Satellite Junkyard", "base": Color("0d0b09"), "accent": Color("ff8a3a"), "accent2": Color("2de2e6"),
		"pattern": 2, "sky_top": Color("0a0705"), "sky_horizon": Color("5c3418"), "fog": Color("26170c"), "surface": 11,
		"blurb": "Cracked asphalt, rust and scrap heaps."},
	"highway": {"name": "Night Highway", "base": Color("08090c"), "accent": Color("ffd23a"), "accent2": Color("7cc4ff"),
		"pattern": 2, "sky_top": Color("04060e"), "sky_horizon": Color("1c3a6a"), "fog": Color("0e1a30"), "surface": 15,
		"blurb": "A closed stretch of overpass with the city glowing below."},
	"heartland": {"dark_paint": true, "name": "Heartland Tower", "base": Color("120d04"), "accent": Color("ffd23a"), "accent2": Color("ff5ab4"),
		"pattern": 1, "sky_top": Color("0e0614"), "sky_horizon": Color("7a3a5c"), "fog": Color("2a1420"), "surface": 12,
		"blurb": "A bright plaza of glowing tiles in the city of the future."},
	# Fields out in the world: the ground itself is the playmat. "surface" picks how it is
	# painted (see GROUND_GLSL), "day" lights the place like the open air.
	"campus": {"name": "Academy Grounds", "base": Color("13240f"), "accent": Color("ffe9a8"), "accent2": Color("ffffff"),
		"pattern": 0, "sky_top": Color("2f7fd6"), "sky_horizon": Color("bfe3ff"), "fog": Color("cfe8ff"), "surface": 1, "day": true, "blurb": "The lawn in front of the Academy, the dorms either side, the sea all round."},
	"meadow": {"name": "Windmill Meadow", "base": Color("13240f"), "accent": Color("fff4c2"), "accent2": Color("ffffff"),
		"pattern": 0, "sky_top": Color("2f7fd6"), "sky_horizon": Color("bfe3ff"), "fog": Color("cfe8ff"), "surface": 1, "day": true, "blurb": "Grass, a dirt path and a windmill on the hill."},
	"volcano": {"name": "Molten Caldera", "base": Color("120806"), "accent": Color("ff7a2a"), "accent2": Color("ffd23a"),
		"pattern": 0, "sky_top": Color("120404"), "sky_horizon": Color("7a1c0a"), "fog": Color("3a0f06"), "surface": 2, "blurb": "Black rock split by glowing lava."},
	"peak": {"dark_paint": true, "name": "Frozen Summit", "base": Color("1b2230"), "accent": Color("9fe8ff"), "accent2": Color("ffffff"),
		"pattern": 0, "sky_top": Color("3a6fc4"), "sky_horizon": Color("dcefff"), "fog": Color("e6f2ff"), "surface": 3, "day": true, "blurb": "Snow and bare rock above the clouds."},
	"ruins": {"name": "Sunken Ruins", "base": Color("2a2012"), "accent": Color("ffe9a8"), "accent2": Color("7cf0e0"),
		"pattern": 0, "sky_top": Color("3a5fae"), "sky_horizon": Color("ffcf8a"), "fog": Color("f2c890"), "surface": 4, "day": true, "blurb": "Sand drifting over ancient paving."},
	"tide": {"name": "Coral Shallows", "base": Color("0a2a30"), "accent": Color("ffffff"), "accent2": Color("ffe48a"),
		"pattern": 0, "sky_top": Color("1f7fd0"), "sky_horizon": Color("b8f0ff"), "fog": Color("c8f4ff"), "surface": 5, "day": true, "blurb": "Ankle-deep water over white sand."},
	"shadow": {"name": "Shadow Realm", "base": Color("08030f"), "accent": Color("c06bff"), "accent2": Color("ff4d8a"),
		"pattern": 0, "sky_top": Color("030108"), "sky_horizon": Color("2a0b3c"), "fog": Color("1a0626"), "surface": 6, "blurb": "Purple mist where the ground should be."},
}

## Painted ground for the open-air fields, shared by the playmat and the land around it.
## p is in meters on the table plane.
const GROUND_GLSL := """
// (0.61.0) The noise the ground is painted with. It used to be the plain kind that reads every
// point off a square grid (which shows as little squares up close, more so on some graphics
// chips where its sine-based dice lose precision). Now: dice with no sine in them, noise that
// slopes between grid points instead of stepping, and every finer layer turned a little so no
// two line up.
float g_hash(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}
vec2 g_grad(vec2 i) { float a = g_hash(i) * 6.2831853; return vec2(cos(a), sin(a)); }
float g_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * f * (f * (f * 6.0 - 15.0) + 10.0);
	float a = dot(g_grad(i), f);
	float b = dot(g_grad(i + vec2(1.0, 0.0)), f - vec2(1.0, 0.0));
	float c = dot(g_grad(i + vec2(0.0, 1.0)), f - vec2(0.0, 1.0));
	float d = dot(g_grad(i + vec2(1.0, 1.0)), f - vec2(1.0, 1.0));
	return clamp(0.5 + 0.95 * mix(mix(a, b, u.x), mix(c, d, u.x), u.y), 0.0, 1.0);
}
float g_fbm(vec2 p) {
	float a = 0.5;
	float s = 0.0;
	for (int i = 0; i < 4; i++) { s += a * g_noise(p); p = mat2(vec2(1.62, 1.22), vec2(-1.22, 1.62)) * p + vec2(13.7, 7.1); a *= 0.5; }
	return s;
}
vec2 g_voro(vec2 p) {
	vec2 n = floor(p);
	vec2 f = fract(p);
	float md = 8.0;
	float md2 = 8.0;
	float id = 0.0;
	for (int j = -1; j <= 1; j++) {
		for (int i = -1; i <= 1; i++) {
			vec2 g = vec2(float(i), float(j));
			vec2 o = vec2(g_hash(n + g), g_hash(n + g + 31.7));
			float d = length(g + o - f);
			if (d < md) { md2 = md; md = d; id = g_hash(n + g + 7.3); } else if (d < md2) { md2 = d; }
		}
	}
	return vec2(md2 - md, id);
}
vec3 ground_color(vec2 p, int kind, float t) {
	if (kind == 27) {
		// A city street at night: worn asphalt, tar poured along some of its cracks, a shine
		// where the tyres run. (Its crossing, arrows and puddles are the place's own art.)
		float n = g_fbm(p * 0.9 + 3.0);
		vec3 c = mix(vec3(0.085, 0.088, 0.1), vec3(0.15, 0.15, 0.165), n) * (0.85 + 0.3 * g_noise(p * 21.0));
		vec2 v = g_voro(p * 0.55 + 2.0);
		c *= 1.0 - 0.5 * (1.0 - smoothstep(0.0, 0.035, v.x)) * step(0.35, g_noise(p * 0.4 + 9.0));
		c *= 0.86 + 0.2 * smoothstep(0.3, 0.7, g_fbm(vec2(p.x * 1.6, p.y * 0.12) + 5.0));
		return c;
	}
	if (kind == 25) {
		// (0.99.0) A frozen pool: deep blue ice with pale cracks, darker where the water is deep,
		// snow blown across it in drifts.
		vec2 v = g_voro(p * 0.9 + g_fbm(p * 0.5) * 0.6);
		float crack = 1.0 - smoothstep(0.0, 0.035, v.x);
		float n = g_fbm(p * 0.8 + 3.0);
		vec3 ice = mix(vec3(0.13, 0.3, 0.5), vec3(0.3, 0.56, 0.78), n);
		ice = mix(ice, vec3(0.04, 0.12, 0.26), smoothstep(0.5, 0.8, g_fbm(p * 0.4 + 9.0)) * 0.55);
		ice += vec3(0.55, 0.78, 0.95) * crack * 0.5;
		float snow = smoothstep(0.52, 0.62, g_fbm(p * 0.55 + 21.0) + 0.1 * g_fbm(p * 3.0));
		return mix(ice, vec3(0.92, 0.95, 1.0) * (0.88 + 0.12 * g_fbm(p * 5.0)), snow);
	}
	if (kind == 26) {
		// (0.99.0) Trodden earth between the stones of a garden path, grass and moss creeping back in.
		float n = g_fbm(p * 1.1);
		vec3 soil = mix(vec3(0.17, 0.125, 0.075), vec3(0.3, 0.23, 0.135), n) * (0.8 + 0.4 * g_noise(p * 9.0));
		float gr = smoothstep(0.44, 0.6, g_fbm(p * 0.9 + 13.0));
		vec3 grass = mix(vec3(0.13, 0.25, 0.07), vec3(0.29, 0.41, 0.13), g_fbm(p * 0.7));
		return mix(soil, grass, gr * 0.88);
	}
	if (kind == 1) {
		// (0.99.0) A real lawn is nearly one green: slow, slight changes of tone, mown in stripes;
		// the blades themselves come from the detail texture (ground_detail).
		float n = g_fbm(p * 0.7);
		// (a living lawn: olive more than emerald, drier and yellower in places, darker in others)
		vec3 g = mix(vec3(0.15, 0.27, 0.075), vec3(0.31, 0.43, 0.13), n);
		g = mix(g, vec3(0.43, 0.44, 0.17), smoothstep(0.5, 0.78, g_fbm(p * 0.33 + 17.0)) * 0.45);
		g = mix(g, vec3(0.1, 0.2, 0.07), smoothstep(0.55, 0.8, g_fbm(p * 0.5 + 41.0)) * 0.35);
		g *= 0.92 + 0.16 * g_noise(p * vec2(38.0, 9.0));
		vec2 fc = floor(p * 7.0);
		float fl = step(0.985, g_hash(fc)) * (1.0 - smoothstep(0.12, 0.3, length(fract(p * 7.0) - 0.5)));
		g = mix(g, mix(vec3(1.0, 0.95, 0.55), vec3(1.0, 0.62, 0.82), g_hash(fc + 3.0)), fl);
		// (0.99.0: the dirt path no longer crosses the field itself; it starts beyond its ends)
		float path = (1.0 - smoothstep(0.1, 0.34, abs(p.y) + (g_fbm(p * 2.0) - 0.5) * 0.3)) * smoothstep(8.5, 12.0, abs(p.x));
		return mix(g, vec3(0.44, 0.34, 0.2) * (0.8 + 0.4 * g_noise(p * 14.0)), path * 0.85);
	} else if (kind == 2) {
		vec2 v = g_voro(p * 0.85 + vec2(g_fbm(p * 0.7)) * 0.7);
		float crack = 1.0 - smoothstep(0.0, 0.085, v.x);
		vec3 rock = vec3(0.075, 0.058, 0.052) * (0.7 + 0.9 * g_fbm(p * 5.0)) + vec3(0.05, 0.02, 0.01) * v.y;
		float pulse = 0.62 + 0.38 * sin(t * 1.3 + v.y * 20.0 + p.x * 0.6);
		vec3 lava = mix(vec3(1.0, 0.24, 0.02), vec3(1.0, 0.78, 0.22), crack * crack) * pulse;
		return mix(rock, lava * 1.7, crack);
	} else if (kind == 3) {
		// Mountain: slabs of grey rock with their strata showing, snow lying in drifts between
		// them (deepest in the joints), blue shade at each drift's edge, ice glinting in it.
		vec2 v = g_voro(p * 0.8 + g_fbm(p * 0.6) * 0.8);
		float n = g_fbm(p * 0.75 + 3.0);
		float strata = 0.5 + 0.5 * sin((p.x * 0.6 + p.y * 1.7) * 3.0 + g_fbm(p * 1.3) * 5.0);
		vec3 rock = mix(vec3(0.24, 0.26, 0.31), vec3(0.42, 0.44, 0.5), g_fbm(p * 3.0) * 0.7 + strata * 0.3);
		rock = mix(rock, vec3(0.34, 0.31, 0.29), smoothstep(0.52, 0.75, g_fbm(p * 1.9 + 21.0)) * 0.5);
		rock *= 0.7 + 0.3 * smoothstep(0.0, 0.09, v.x);
		rock *= 0.9 + 0.2 * v.y;
		float drift = n + 0.12 * g_fbm(p * 4.0) + 0.1 * (1.0 - smoothstep(0.0, 0.2, v.x));
		float snow = smoothstep(0.4, 0.48, drift);      // (0.99.0: more of the mountain under snow; it was half bare rock)
		vec3 sn = mix(vec3(0.74, 0.82, 0.95), vec3(0.97, 0.98, 1.0), smoothstep(0.5, 0.78, drift + 0.1 * g_fbm(p * 7.0)));
		sn -= vec3(0.12, 0.08, 0.02) * (1.0 - smoothstep(0.0, 0.08, drift - 0.47));
		vec2 gc = floor(p * 26.0);
		float glint = step(0.93, g_hash(gc)) * smoothstep(0.6, 0.95, 0.5 + 0.5 * sin(t * 2.0 + g_hash(gc + 5.0) * 40.0));
		glint *= 1.0 - smoothstep(0.08, 0.3, length(fract(p * 26.0) - 0.5));
		return mix(rock, sn + vec3(glint) * 0.45, snow);
	} else if (kind == 4) {
		float ripple = 0.5 + 0.5 * sin(p.y * 9.0 + g_fbm(p * 1.2) * 7.0);
		vec3 sand = mix(vec3(0.7, 0.56, 0.34), vec3(0.87, 0.75, 0.5), ripple * 0.55 + 0.45 * g_fbm(p * 3.0));
		vec2 gq = abs(fract(p * 0.55) - 0.5);
		float seam = smoothstep(0.46, 0.5, max(gq.x, gq.y));
		float worn = smoothstep(0.35, 0.62, g_fbm(p * 0.9 + 9.0));
		vec3 stone = vec3(0.6, 0.53, 0.42) * (0.84 + 0.3 * g_noise(p * 12.0)) * (1.0 - 0.45 * seam);
		return mix(sand, stone, worn * 0.85);
	} else if (kind == 5) {
		vec3 sand = vec3(0.78, 0.7, 0.5) * (0.85 + 0.3 * g_fbm(p * 3.0));
		vec2 w = p * 1.4 + vec2(t * 0.12, t * 0.07);
		float c1 = g_voro(w + g_fbm(w) * 0.5).x;
		float c2 = g_voro(w * 1.7 - vec2(t * 0.1)).x;
		float caust = pow(1.0 - smoothstep(0.0, 0.22, c1), 2.0) + 0.6 * pow(1.0 - smoothstep(0.0, 0.2, c2), 2.0);
		vec3 water = mix(vec3(0.04, 0.4, 0.5), vec3(0.2, 0.72, 0.74), g_fbm(p * 0.8 + t * 0.05));
		return mix(sand, water, 0.7) + vec3(0.7, 0.95, 1.0) * caust * 0.3;
	}
	if (kind == 7) {
		// Crossroads: big stone slabs, a few seams lit from below.
		vec2 q = p * 0.5;
		vec2 f = abs(fract(q) - 0.5);
		float seam = smoothstep(0.465, 0.5, max(f.x, f.y));
		vec3 st = mix(vec3(0.15, 0.17, 0.22), vec3(0.24, 0.26, 0.32), g_hash(floor(q))) * (0.82 + 0.34 * g_fbm(p * 3.0));
		st *= 1.0 - 0.55 * seam;
		float lit = seam * step(0.6, g_hash(floor(q * 0.5) + 5.0)) * (0.6 + 0.4 * sin(t * 0.8 + q.x + q.y));
		return st + vec3(0.1, 0.75, 0.8) * lit * 0.55;
	} else if (kind == 8) {
		// Dome: brushed steel panels with glowing seams and hazard stripes at the ends.
		vec2 q = p * 0.8;
		vec2 f = abs(fract(q) - 0.5);
		float seam = smoothstep(0.47, 0.5, max(f.x, f.y));
		vec3 metal = vec3(0.075, 0.105, 0.165) * (0.8 + 0.5 * g_noise(vec2(p.x * 30.0, p.y * 2.0))) + vec3(0.02, 0.035, 0.07) * g_hash(floor(q));
		metal += vec3(0.05, 0.08, 0.12) * g_fbm(p * 0.3 + 2.0);
		metal = mix(metal, vec3(0.25, 0.62, 1.0), seam * 0.6);
		float haz = step(0.5, fract((p.x + p.y) * 0.7)) * step(6.75, abs(p.x)) * step(abs(p.x), 7.35) * step(abs(p.y), 4.6);
		return mix(metal, vec3(0.95, 0.76, 0.1), haz * 0.7);
	} else if (kind == 9) {
		// Rooftop: poured concrete, joints, damp stains, puddles holding the night sky.
		float n = g_fbm(p * 0.7);
		vec3 c = mix(vec3(0.2, 0.2, 0.235), vec3(0.33, 0.32, 0.36), n) * (0.86 + 0.24 * g_noise(p * 18.0));
		vec2 f = abs(fract(p / 3.0) - 0.5);
		c *= 1.0 - 0.45 * smoothstep(0.485, 0.5, max(f.x, f.y));
		c *= 1.0 - 0.3 * smoothstep(0.55, 0.8, g_fbm(p * 0.35 + 4.0));
		float pud = smoothstep(0.6, 0.68, g_fbm(p * 0.5 + 11.0));
		c = mix(c, vec3(0.3, 0.16, 0.42) * (0.8 + 0.5 * g_noise(p * 2.0 + t * 0.15)), pud * 0.65);
		float ring = 1.0 - smoothstep(0.07, 0.12, abs(length(p) - 9.2));
		return mix(c, vec3(0.92, 0.74, 0.16), ring * 0.75 * (0.6 + 0.4 * g_noise(p * 6.0)));
	} else if (kind == 10) {
		// Duel hall: a varnished plank court, the three dorm colors painted round its edge.
		vec2 q = vec2(p.x * 0.9, p.y * 3.2);
		float row = floor(q.y);
		q.x += g_hash(vec2(row, 1.0)) * 5.0;
		vec2 f = fract(q);
		vec3 w = mix(vec3(0.6, 0.4, 0.2), vec3(0.8, 0.58, 0.31), g_hash(vec2(floor(q.x), row)));
		w *= 0.9 + 0.16 * g_noise(vec2(q.x * 5.0, q.y * 40.0));
		w *= 1.0 - 0.3 * (1.0 - smoothstep(0.0, 0.05, f.y));
		w *= 1.0 - 0.25 * (1.0 - smoothstep(0.0, 0.012, f.x));
		float band = step(4.25, abs(p.y)) * step(abs(p.y), 4.6) * step(abs(p.x), 7.4);
		w = mix(w, p.y > 0.0 ? vec3(0.82, 0.15, 0.14) : vec3(0.16, 0.36, 0.86), band * 0.88);
		float band2 = step(7.05, abs(p.x)) * step(abs(p.x), 7.4) * step(abs(p.y), 4.6);
		w = mix(w, vec3(0.95, 0.76, 0.18), band2 * 0.88);
		return w + vec3(0.09, 0.08, 0.06) * g_fbm(p * 0.3 + t * 0.02);
	} else if (kind == 11) {
		// Junkyard: cracked asphalt, rust bleeding across it, weeds in the cracks, an oil slick.
		vec2 v = g_voro(p * 0.5 + g_fbm(p * 0.6));
		float crack = 1.0 - smoothstep(0.0, 0.035, v.x);
		vec3 a = vec3(0.105, 0.1, 0.095) * (0.75 + 0.6 * g_fbm(p * 6.0));
		a = mix(a, vec3(0.36, 0.17, 0.07) * (0.8 + 0.4 * g_noise(p * 9.0)), smoothstep(0.5, 0.8, g_fbm(p * 0.45 + 2.0)) * 0.6);
		a = mix(a, vec3(0.02), crack * 0.8);
		a = mix(a, vec3(0.14, 0.24, 0.08), crack * smoothstep(0.45, 0.7, v.y) * 0.7);
		float oil = smoothstep(0.7, 0.76, g_fbm(p * 0.8 + 20.0));
		vec3 sheen = 0.5 + 0.5 * vec3(sin(p.x * 9.0 + t * 0.2), sin(p.y * 7.0 + 2.0), sin(p.x * 5.0 + p.y * 4.0 + 4.0));
		return mix(a, vec3(0.03, 0.03, 0.05) + sheen * 0.09, oil * 0.7);
	} else if (kind == 12) {
		// Heartland: pale tiles of every shape with light running in the gaps.
		vec2 v = g_voro(p * 0.9);
		vec3 tile = mix(vec3(0.86, 0.83, 0.76), vec3(0.98, 0.95, 0.88), v.y) * (0.92 + 0.1 * g_noise(p * 20.0));
		float edge = 1.0 - smoothstep(0.0, 0.05, v.x);
		float pulse = 0.5 + 0.5 * sin(t * 1.5 + v.y * 30.0);
		vec3 glow = mix(vec3(1.0, 0.8, 0.2), vec3(1.0, 0.35, 0.7), step(0.5, v.y));
		tile = mix(tile, glow, edge * (0.55 + 0.4 * pulse));
		return mix(tile, glow, step(0.9, v.y) * 0.3 * pulse);
	} else if (kind == 13) {
		// Red dorm lawn at sunset: warm grass, a patch worn bare by a hundred duels, red flowers.
		float n = g_fbm(p * 0.7);
		vec3 g = mix(vec3(0.19, 0.33, 0.08), vec3(0.34, 0.5, 0.13), n);
		g *= 0.92 + 0.16 * g_noise(p * vec2(38.0, 9.0));
		// (0.99.0: the bare patches are fewer, smaller and thinner; they read as mud stains before)
		float worn = smoothstep(0.52, 0.74, g_fbm(p * 0.6 + 3.0)) * (1.0 - smoothstep(4.0, 8.5, length(p * vec2(0.62, 1.0))));
		g = mix(g, vec3(0.46, 0.38, 0.2) * (0.85 + 0.3 * g_noise(p * 12.0)), worn * 0.5);
		vec2 fc = floor(p * 6.0);
		float fl = step(0.985, g_hash(fc)) * (1.0 - smoothstep(0.12, 0.3, length(fract(p * 6.0) - 0.5))) * (1.0 - worn);
		g = mix(g, mix(vec3(0.95, 0.2, 0.16), vec3(1.0, 0.95, 0.85), step(0.6, g_hash(fc + 3.0))), fl);
		return g * vec3(1.14, 0.98, 0.8);
	} else if (kind == 14) {
		// Blue dorm hall: white and blue marble squares, veined, set in thin gold.
		vec2 q = p * 0.55;
		vec2 c = floor(q);
		float chk = mod(c.x + c.y, 2.0);
		vec2 f = abs(fract(q) - 0.5);
		float vein = smoothstep(0.0, 0.1, abs(g_fbm(p * 1.6 + g_fbm(p * 0.8) * 2.0) - 0.5));
		vec3 m = mix(vec3(0.85, 0.87, 0.93), vec3(0.52, 0.64, 0.88), chk * 0.85);
		m *= 0.9 + 0.14 * g_fbm(p * 4.0);
		m = mix(m * (chk > 0.5 ? 1.22 : 0.78), m, vein);
		m = mix(m, vec3(0.88, 0.72, 0.32), smoothstep(0.465, 0.5, max(f.x, f.y)) * 0.85);
		return m + vec3(0.07, 0.09, 0.13) * g_fbm(p * 0.25 + t * 0.03);
	} else if (kind == 15) {
		// Highway at night: dark asphalt, lane dashes, yellow edge lines, reflector studs.
		vec3 a = vec3(0.075, 0.08, 0.09) * (0.8 + 0.5 * g_fbm(p * 7.0));
		a *= 1.0 - 0.22 * smoothstep(0.55, 0.8, g_noise(vec2(p.x * 0.3, p.y * 5.0)));
		float dash = step(abs(abs(p.y) - 4.9), 0.07) * step(0.45, fract(p.x * 0.2));
		a = mix(a, vec3(0.9, 0.9, 0.85), dash * 0.8);
		float edge = step(abs(abs(p.y) - 9.0), 0.09);
		a = mix(a, vec3(0.95, 0.75, 0.15), edge * 0.85);
		float stud = step(0.93, fract(p.x * 0.2)) * step(abs(abs(p.y) - 4.9), 0.1);
		return a + vec3(1.0, 0.5, 0.1) * stud * 0.9;
	} else if (kind == 16) {
		// Pier: long weathered planks, dark gaps, damp green patches, the odd nail head.
		vec2 q = vec2(p.x * 2.6, p.y * 0.35);
		float row = floor(q.x);
		q.y += g_hash(vec2(row, 2.0)) * 3.0;
		vec2 f = fract(q);
		vec3 w = mix(vec3(0.38, 0.27, 0.17), vec3(0.56, 0.43, 0.29), g_hash(vec2(row, floor(q.y))));
		w *= 0.85 + 0.25 * g_noise(vec2(q.x * 30.0, q.y * 4.0));
		w *= 1.0 - 0.6 * (1.0 - smoothstep(0.0, 0.06, f.x));
		w *= 1.0 - 0.4 * (1.0 - smoothstep(0.0, 0.015, f.y));
		w = mix(w, vec3(0.2, 0.32, 0.24), smoothstep(0.6, 0.85, g_fbm(p * 0.5 + 7.0)) * 0.3);
		float nail = 1.0 - smoothstep(0.03, 0.05, length(vec2((f.x - 0.5) * 0.38, f.y - 0.06)));
		return mix(w, vec3(0.12, 0.11, 0.1), nail * 0.8) * vec3(1.1, 0.97, 0.85);
	}
	if (kind == 17) {
		// Forest floor: moss and fallen leaves, roots running under it, light through the canopy.
		float n = g_fbm(p * 1.1);
		vec3 moss = mix(vec3(0.05, 0.16, 0.05), vec3(0.16, 0.34, 0.1), n) * (0.82 + 0.3 * g_noise(p * 16.0));
		vec2 v = g_voro(p * 2.6 + g_fbm(p * 1.5));
		float leaf = (1.0 - smoothstep(0.05, 0.16, v.x)) * step(0.55, v.y);
		moss = mix(moss, mix(vec3(0.42, 0.3, 0.08), vec3(0.4, 0.2, 0.07), g_hash(vec2(v.y, 3.0))), leaf * 0.55);
		float root = 1.0 - smoothstep(0.0, 0.035, abs(g_fbm(p * 0.4 + 13.0) - 0.5));
		moss = mix(moss, vec3(0.1, 0.075, 0.045) * (0.8 + 0.4 * g_noise(p * 22.0)), root * 0.55);
		float sun = smoothstep(0.55, 0.8, g_fbm(p * 0.4 + vec2(t * 0.03, t * 0.02)));
		return moss * (0.8 + 0.55 * sun) + vec3(0.3, 0.32, 0.1) * sun * 0.12;
	} else if (kind == 19) {
		// Wasteland: dry earth split into plates, dust lying in the cracks, a bone-white stone here and there.
		vec2 v = g_voro(p * 0.75 + g_fbm(p * 0.5) * 0.6);
		float crack = 1.0 - smoothstep(0.0, 0.06, v.x);
		vec3 e = mix(vec3(0.44, 0.31, 0.19), vec3(0.62, 0.47, 0.3), v.y) * (0.8 + 0.34 * g_fbm(p * 5.0));
		e = mix(e, vec3(0.16, 0.1, 0.06), crack * 0.85);
		float st = step(0.975, g_hash(floor(p * 2.4))) * (1.0 - smoothstep(0.14, 0.3, length(fract(p * 2.4) - 0.5)));
		return mix(e, vec3(0.83, 0.8, 0.72), st);
	} else if (kind == 20) {
		// Open sky: you are standing on the clouds, the land a long way down between them.
		vec2 w = p * 0.45 + vec2(t * 0.045, t * 0.02);
		float c1 = g_fbm(w);
		float c2 = g_fbm(w * 2.1 + 7.0);
		float cloud = smoothstep(0.38, 0.7, c1 * 0.7 + c2 * 0.4);
		vec3 land = mix(vec3(0.16, 0.42, 0.72), vec3(0.3, 0.6, 0.86), g_fbm(p * 0.25 + 4.0));
		vec3 cl = mix(vec3(0.74, 0.84, 0.96), vec3(1.0), smoothstep(0.5, 0.9, c1 + c2 * 0.3));
		return mix(land, cl, cloud);
	} else if (kind == 21) {
		// Light: a floor of pale glass with rays opening out from the middle.
		float r = length(p);
		float a = atan(p.y, p.x);
		float ray = 0.5 + 0.5 * sin(a * 14.0 + sin(r * 0.9 - t * 0.6) * 1.5);
		vec3 g = mix(vec3(0.82, 0.78, 0.62), vec3(1.0, 0.97, 0.84), ray * 0.6 + 0.4 * g_fbm(p * 2.0));
		vec2 f = abs(fract(p * 0.7) - 0.5);
		g = mix(g, vec3(1.0, 0.86, 0.4), smoothstep(0.47, 0.5, max(f.x, f.y)) * 0.6);
		float pulse = 0.5 + 0.5 * sin(r * 2.2 - t * 1.6);
		return g * (0.86 + 0.16 * pulse);
	} else if (kind == 22) {
		// Plasma: black glass with violet current crawling through it.
		vec2 w = p * 0.9;
		float n = g_fbm(w + vec2(g_fbm(w * 1.7 + t * 0.12), g_fbm(w * 1.3 - t * 0.1)) * 1.6);
		float arc = 1.0 - smoothstep(0.0, 0.045, abs(n - 0.5));
		vec3 g = vec3(0.03, 0.015, 0.06) * (0.8 + 0.8 * g_fbm(p * 3.0));
		return g + vec3(0.62, 0.2, 1.0) * arc * (0.7 + 0.3 * sin(t * 5.0 + n * 30.0)) + vec3(0.16, 0.03, 0.26) * smoothstep(0.4, 0.75, n);
	}
	if (kind == 24) {
		// The Hall of Echoes: dark polished stone in big tiles with light in the seams, and rings
		// set into the floor round the middle, each fainter than the last (the echo of the first).
		// (0.82.6, Raul: the rings used to travel outward without end, "gets annoying since it
		// doesn't stop". They are part of the floor now and hold still; the light only breathes, slowly.)
		vec2 f = abs(fract(p * 0.5) - 0.5);
		float seam = smoothstep(0.465, 0.5, max(f.x, f.y));
		vec3 stone = mix(vec3(0.015, 0.04, 0.085), vec3(0.04, 0.11, 0.19), g_fbm(p * 1.3));
		stone *= 0.85 + 0.25 * g_hash(floor(p * 0.5));
		float r = length(p);
		float ring = 0.0;
		for (int i = 1; i <= 4; i++) {
			ring += (1.0 - smoothstep(0.0, 0.07, abs(r - float(i) * 3.1))) * (1.0 - float(i) * 0.19);
		}
		float breath = 0.92 + 0.08 * sin(t * 0.5);
		float near = 1.0 - smoothstep(0.0, 13.0, r);
		vec3 c = stone + vec3(0.25, 0.85, 1.0) * seam * (0.16 + 0.22 * near) * breath;
		return c + vec3(0.3, 0.9, 1.0) * ring * 0.26 * breath;
	}
	if (kind == 23) {
		// A town of gears: brushed brass plates bolted down, and round wells in them where big
		// steel gears turn over the glow of a furnace, each the other way from its neighbour.
		vec2 q = p * 0.5;
		vec2 f = abs(fract(q) - 0.5);
		float seam = smoothstep(0.455, 0.5, max(f.x, f.y));
		vec3 brass = mix(vec3(0.33, 0.23, 0.1), vec3(0.6, 0.45, 0.2), g_fbm(p * 1.4) * 0.65 + 0.35 * g_noise(vec2(p.x * 2.0, p.y * 26.0)));
		brass *= 0.86 + 0.2 * g_hash(floor(q));
		float rivet = 1.0 - smoothstep(0.03, 0.05, length(f - vec2(0.38)));
		vec2 gq = p / 3.2;
		vec2 gc = floor(gq);
		vec2 gf = (fract(gq) - 0.5) * 3.2;
		float dir = mod(gc.x + gc.y, 2.0) * 2.0 - 1.0;
		float gr = length(gf);
		float ga = atan(gf.y, gf.x) + t * 0.35 * dir + gc.x * 1.3;
		float teeth = 1.34 + 0.11 * smoothstep(-0.25, 0.25, sin(ga * 16.0));
		float rim = smoothstep(teeth, teeth - 0.04, gr) * smoothstep(0.98, 1.03, gr);
		float sp = (1.0 - smoothstep(0.07, 0.11, abs(sin(ga * 3.0)) * gr)) * step(gr, 1.03) * step(0.3, gr);
		float hub = 1.0 - smoothstep(0.3, 0.34, gr);
		float gm = clamp(rim + sp + hub, 0.0, 1.0);
		vec3 steel = mix(vec3(0.2, 0.19, 0.2), vec3(0.46, 0.44, 0.42), 0.5 + 0.5 * sin(ga * 2.0 + gr * 3.0));
		steel *= 1.0 - 0.5 * (1.0 - smoothstep(0.1, 0.14, gr));
		vec3 pit = vec3(0.05, 0.035, 0.03) + vec3(0.6, 0.28, 0.06) * 0.3 * (0.6 + 0.4 * sin(t * 1.3 + gc.x * 2.0 + gc.y));
		float well = 1.0 - smoothstep(1.5, 1.55, gr);
		vec3 inwell = mix(pit, steel, gm) * (0.7 + 0.3 * smoothstep(1.55, 1.15, gr));
		vec3 c = mix(brass * (1.0 - 0.55 * seam), inwell, well);
		c = mix(c, vec3(0.8, 0.64, 0.3), rivet * (1.0 - well) * 0.8);
		c += vec3(0.9, 0.7, 0.3) * (1.0 - smoothstep(0.0, 0.05, abs(gr - 1.58))) * 0.3;
		return c;
	}
	float n = g_fbm(p * 0.9 + vec2(t * 0.05, -t * 0.03));
	float n2 = g_fbm(p * 2.2 - vec2(t * 0.04));
	vec3 c = mix(vec3(0.03, 0.01, 0.06), vec3(0.22, 0.05, 0.32), smoothstep(0.35, 0.75, n));
	return c + vec3(0.5, 0.15, 0.7) * pow(smoothstep(0.55, 0.8, n2), 2.0) * 0.35;
}
// The ground with light on it (0.61.0): what is painted is read as height too, so cracks sit
// lower, stones and drifts stand up, and a fine grain keeps any flat patch alive. Three
// readings of the ground instead of one: for the mat itself, not for the land far around it.
vec3 ground_lit(vec2 p, int kind, float t) {
	vec3 c = ground_color(p, kind, t);
	if (kind == 0) { return c; }
	const vec3 LUM = vec3(0.3, 0.5, 0.2);
	float e = 0.03;
	float h = dot(c, LUM);
	vec2 slope = vec2(dot(ground_color(p + vec2(e, 0.0), kind, t), LUM) - h, dot(ground_color(p + vec2(0.0, e), kind, t), LUM) - h) / e;
	// (moving, glowing grounds get less of it: water, lava, sky, light, plasma)
	float k = (kind == 5 || kind == 2 || kind == 20 || kind == 21 || kind == 22 || kind == 24 || kind == 6) ? 0.018 : 0.05;
	c *= 1.0 + clamp(dot(slope, vec2(-0.55, -0.8)) * k, -0.3, 0.4);
	c *= 0.955 + 0.09 * g_noise(p * 33.0 + 7.0);
	return c;
}
// (0.99.0) What paint alone cannot give: the blades of the grass, the grit and pores of stone, the
// grain of wood, grains of sand, the brushing of steel. One small grey picture per kind of ground
// (assets/ground, baked by tools/dev/bake_grounds.py), laid over the painted colour twice: at its
// own size, and much larger and shifted, so its tile never shows as a grid.
uniform sampler2D g_det : repeat_enable, filter_linear_mipmap_anisotropic;
uniform float g_det_k = 0.0;
uniform float g_det_s = 0.4;
uniform float g_det_rot = 0.0;
vec3 ground_detail(vec3 c, vec2 p) {
	if (g_det_k <= 0.0) { return c; }
	vec2 q = mix(p, p.yx, g_det_rot) * g_det_s;
	float d = texture(g_det, q).r - 0.5;
	float d2 = texture(g_det, q * 0.29 + vec2(0.37, 0.19)).r - 0.5;
	return c * (1.0 + (d + d2 * 0.55) * 2.0 * g_det_k);
}
// Sun coming down through leaves: warm where it lands, cool shade between, drifting a little as
// the branches move. Only where there are trees (g_dapple), and not on the lightest machines.
uniform float g_dapple = 0.0;
vec3 ground_sun(vec3 c, vec2 p, float t) {
	if (g_dapple <= 0.0) { return c; }
	// Low sun from the far left: the trees' shade lies long across the grass, in the same
	// direction everywhere. q runs along the shadows (x) and across them (y).
	vec2 q = vec2(p.x * 0.819 + p.y * 0.574, -p.x * 0.574 + p.y * 0.819);
	vec2 sway = vec2(sin(t * 0.31) * 0.05, cos(t * 0.23) * 0.04);
	float crown = g_fbm(vec2(q.x * 0.075, q.y * 0.24) + sway + 4.0);
	float leaf = g_fbm(vec2(q.x * 0.5, q.y * 1.1) + sway * 3.0);
	float sun = smoothstep(0.43, 0.53, crown * 0.74 + leaf * 0.26);
	// Trunks: narrow bands of shade, a little uneven, every few metres.
	float tr = abs(fract(q.y * 0.115 + 0.06 * g_noise(vec2(q.x * 0.12, 3.0)) + 0.3) - 0.5);
	sun *= smoothstep(0.018, 0.045, tr);
	return c * mix(vec3(1.0), mix(vec3(0.34, 0.45, 0.6), vec3(1.42, 1.26, 0.86), sun), g_dapple);
}
// (0.99.0) What makes a field a place and not only a floor: what is painted, laid and spilled on
// its ground. Two pictures per field (assets/places, baked by tools/dev/bake_places.py), 16 x 10
// units, centred on the field: the colours, and a second one saying what they are. Its blue is
// how much of the colour covers the ground; its red is water, which moves and catches the light;
// its green is light itself (a sign in a puddle, a lamp's pool, a line of energy), which breathes.
uniform sampler2D g_art : filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D g_art_k : filter_linear_mipmap, repeat_disable;
uniform float g_art_on = 0.0;
vec3 ground_art(vec3 c, vec2 p, float t) {
	if (g_art_on <= 0.0) { return c; }
	vec2 uv = p / vec2(16.0, 10.0) + 0.5;
	vec2 e = min(uv, 1.0 - uv);
	if (min(e.x, e.y) <= 0.0) { return c; }
	vec3 k = texture(g_art_k, uv).rgb;
	if (k.r + k.g + k.b < 0.012) { return c; }
	vec3 a = texture(g_art, uv).rgb;
	float fade = smoothstep(0.0, 0.03, min(e.x, e.y)) * g_art_on;
	// paint takes the grain of what it lies on
	float grit = mix(1.0, ground_detail(vec3(1.0), p).r, 0.75);
	vec3 o = mix(c, a * grit, k.b * fade);
	if (k.r > 0.01) {
		float n = g_fbm(p * 1.7 + vec2(t * 0.11, t * 0.07));
		float n2 = g_fbm(p * 3.1 - vec2(t * 0.09, t * 0.13) + 9.0);
		float rip = 1.0 - smoothstep(0.0, 0.06, abs(n - n2));
		vec3 w = a * (0.72 + 0.56 * n) + vec3(1.0, 0.96, 0.9) * rip * 0.16 * (0.4 + dot(a, vec3(0.6)));
		o = mix(o, w, smoothstep(0.02, 0.5, k.r) * fade);
	}
	if (k.g > 0.01) {
		o += a * k.g * fade * (0.8 + 0.2 * sin(t * 1.7 + p.x * 1.3 + p.y * 0.7));
	}
	return o;
}
"""

## Which detail picture goes with each painted ground: [file, how strong, tiles per metre, turned 90°].
const DETAIL := {
	25: ["grit", 0.45, 0.36, 0.0], 26: ["grass", 0.8, 0.42, 0.0],
	1: ["grass", 0.95, 0.42, 0.0], 13: ["grass", 0.95, 0.42, 0.0], 17: ["grass", 0.6, 0.42, 0.0],
	2: ["grit", 0.8, 0.36, 0.0], 7: ["grit", 0.75, 0.33, 0.0], 9: ["grit", 0.8, 0.33, 0.0], 11: ["grit", 0.9, 0.36, 0.0],
	15: ["grit", 0.85, 0.4, 0.0], 19: ["grit", 0.8, 0.33, 0.0], 27: ["grit", 0.9, 0.42, 0.0],
	3: ["sand", 0.7, 0.45, 0.0], 4: ["sand", 0.85, 0.45, 0.0], 5: ["sand", 0.45, 0.45, 0.0],
	8: ["metal", 0.7, 0.4, 0.0], 12: ["metal", 0.45, 0.4, 0.0], 14: ["metal", 0.4, 0.4, 0.0], 23: ["metal", 0.7, 0.4, 0.0], 24: ["metal", 0.4, 0.4, 0.0],
	10: ["wood", 0.8, 0.4, 0.0], 16: ["wood", 0.85, 0.4, 1.0],
}
## Grounds under trees: how much of the sun-through-leaves light they take.
const DAPPLE := {1: 0.92, 13: 0.8, 17: 1.0, 26: 0.92}

## (0.99.0) Fields built like a model of their place (Raul: "they look like real fields"): every zone
## a slab of the place's own material standing a little proud of a different ground, big pieces
## round the edge, real light on all of it. One entry per field done this way; the others keep
## the painted look until theirs is written.
##   gap: the ground between the slabs (a GROUND_GLSL kind)      tex: the slabs' detail picture
##   stone: the slabs' colour      cover / cover_k: what lies on them (moss, snow) and how much
##   wobble: how uneven their outline is      ink: the colour of the signs cut into them
##   rim: [colour, cover colour] of the pieces round the edge      crystals: colour of tall shards at the corners (or absent)
const DIO := {
	"meadow": {"gap": 26, "tex": "grit", "stone": Color(0.66, 0.64, 0.58), "cover": Color(0.2, 0.33, 0.1), "cover_k": 0.3, "wobble": 0.03,
		"ink": Color(1.0, 0.96, 0.82), "gloss": 0.0, "rim_open": "L"},
	"peak": {"gap": 25, "tex": "grit", "stone": Color(0.3, 0.42, 0.56), "cover": Color(0.95, 0.97, 1.0), "cover_k": 0.3, "wobble": 0.012,
		"ink": Color(0.85, 0.97, 1.0), "gloss": 0.55, "crystals": Color(0.35, 0.75, 1.0)},
	# (the rest take their own ground as the ground between the slabs. rim false: no rocks round the
	# edge, for floors laid by people; those keep their four corner lights)
	"campus": {"gap": 26, "tex": "grit", "stone": Color(0.74, 0.72, 0.66), "cover": Color(0.2, 0.33, 0.1), "cover_k": 0.22, "wobble": 0.012, "ink": Color(1.0, 0.96, 0.82), "rim": false},
	"reddorm": {"gap": 26, "tex": "grit", "stone": Color(0.62, 0.52, 0.42), "cover": Color(0.22, 0.3, 0.1), "cover_k": 0.3, "wobble": 0.035, "ink": Color(1.0, 0.94, 0.8)},
	"pier": {"tex": "wood", "stone": Color(0.42, 0.29, 0.18), "cover": Color(0.16, 0.11, 0.08), "cover_k": 0.14, "wobble": 0.006, "ink": Color(1.0, 0.9, 0.7), "rim": false},
	"ruins": {"tex": "sand", "stone": Color(0.5, 0.42, 0.33), "cover": Color(0.74, 0.66, 0.5), "cover_k": 0.34, "wobble": 0.03, "ink": Color(1.0, 0.93, 0.75), "rim_open": "LR"},
	"tide": {"tex": "sand", "stone": Color(0.3, 0.4, 0.46), "cover": Color(0.88, 0.82, 0.68), "cover_k": 0.26, "wobble": 0.025, "ink": Color(0.9, 1.0, 1.0), "gloss": 0.35, "rim": false},
	"volcano": {"tex": "grit", "stone": Color(0.2, 0.17, 0.17), "cover": Color(0.42, 0.36, 0.34), "cover_k": 0.3, "wobble": 0.035, "ink": Color(1.0, 0.72, 0.3), "gloss": 0.25},
	"shadow": {"tex": "grit", "stone": Color(0.2, 0.14, 0.3), "cover": Color(0.5, 0.2, 0.7), "cover_k": 0.18, "wobble": 0.02, "ink": Color(0.9, 0.7, 1.0), "gloss": 0.6},
	"satellite": {"tex": "metal", "stone": Color(0.42, 0.33, 0.27), "cover": Color(0.5, 0.26, 0.12), "cover_k": 0.4, "wobble": 0.008, "ink": Color(1.0, 0.8, 0.5), "gloss": 0.3, "rim": false},
	"battlecity": {"tex": "grit", "stone": Color(0.4, 0.4, 0.46), "cover": Color(0.2, 0.2, 0.26), "cover_k": 0.2, "wobble": 0.006, "ink": Color(0.9, 0.8, 1.0), "gloss": 0.2, "rim": false},
	"highway": {"tex": "grit", "stone": Color(0.26, 0.27, 0.3), "cover": Color(0.9, 0.78, 0.2), "cover_k": 0.1, "wobble": 0.005, "ink": Color(1.0, 0.9, 0.5), "gloss": 0.15, "rim": false},
	"crossroads": {"tex": "grit", "stone": Color(0.34, 0.37, 0.46), "cover": Color(0.2, 0.6, 0.66), "cover_k": 0.12, "wobble": 0.012, "ink": Color(0.6, 1.0, 1.0), "gloss": 0.25, "rim": false},
	"kaibacorp": {"tex": "metal", "stone": Color(0.3, 0.38, 0.52), "cover": Color(0.5, 0.75, 1.0), "cover_k": 0.08, "wobble": 0.0, "ink": Color(0.75, 0.92, 1.0), "gloss": 0.7, "rim": false},
	"academy": {"tex": "wood", "stone": Color(0.62, 0.42, 0.24), "cover": Color(0.8, 0.6, 0.34), "cover_k": 0.1, "wobble": 0.0, "ink": Color(1.0, 0.92, 0.7), "gloss": 0.45, "rim": false},
	"bluehall": {"tex": "metal", "stone": Color(0.92, 0.93, 0.97), "cover": Color(0.85, 0.7, 0.4), "cover_k": 0.1, "wobble": 0.0, "ink": Color(0.08, 0.14, 0.4), "gloss": 0.75, "lift": 0.4, "rim": false},
	"heartland": {"tex": "metal", "stone": Color(0.96, 0.92, 0.97), "cover": Color(1.0, 0.5, 0.75), "cover_k": 0.12, "wobble": 0.0, "ink": Color(0.6, 0.1, 0.4), "gloss": 0.7, "lift": 0.55, "rim": false},
}


static func dio(theme: Dictionary) -> Dictionary:
	if "--no-dio" in OS.get_cmdline_user_args():
		return {}
	if DIO.has(str(theme.get("key", ""))):
		return DIO[str(theme.get("key", ""))]
	for k in THEMES:
		if THEMES[k].get("name", "") == theme.get("name", "?"):
			return DIO.get(k, {})
	return {}

## The same sun-through-leaves light for things standing on such a ground (grass tufts): a small
## copy of the noise above with the same numbers, so their light and shade line up with the ground's.
const SUN_GLSL := """
float t_hash(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}
vec2 t_grad(vec2 i) { float a = t_hash(i) * 6.2831853; return vec2(cos(a), sin(a)); }
float t_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * f * (f * (f * 6.0 - 15.0) + 10.0);
	float a = dot(t_grad(i), f);
	float b = dot(t_grad(i + vec2(1.0, 0.0)), f - vec2(1.0, 0.0));
	float c = dot(t_grad(i + vec2(0.0, 1.0)), f - vec2(0.0, 1.0));
	float d = dot(t_grad(i + vec2(1.0, 1.0)), f - vec2(1.0, 1.0));
	return clamp(0.5 + 0.95 * mix(mix(a, b, u.x), mix(c, d, u.x), u.y), 0.0, 1.0);
}
float t_fbm(vec2 p) {
	float a = 0.5;
	float s = 0.0;
	for (int i = 0; i < 4; i++) { s += a * t_noise(p); p = mat2(vec2(1.62, 1.22), vec2(-1.22, 1.62)) * p + vec2(13.7, 7.1); a *= 0.5; }
	return s;
}
vec3 t_sun(vec3 c, vec2 p, float t, float k) {
	vec2 q = vec2(p.x * 0.819 + p.y * 0.574, -p.x * 0.574 + p.y * 0.819);
	vec2 sway = vec2(sin(t * 0.31) * 0.05, cos(t * 0.23) * 0.04);
	float crown = t_fbm(vec2(q.x * 0.075, q.y * 0.24) + sway + 4.0);
	float leaf = t_fbm(vec2(q.x * 0.5, q.y * 1.1) + sway * 3.0);
	float sun = smoothstep(0.43, 0.53, crown * 0.74 + leaf * 0.26);
	float tr = abs(fract(q.y * 0.115 + 0.06 * t_noise(vec2(q.x * 0.12, 3.0)) + 0.3) - 0.5);
	sun *= smoothstep(0.018, 0.045, tr);
	return c * mix(vec3(1.0), mix(vec3(0.34, 0.45, 0.6), vec3(1.42, 1.26, 0.86), sun), k);
}
"""
static var _det_tex := {}


## Give a ground material its detail picture (none for clouds, light, plasma, mist).
static func detail_into(m: ShaderMaterial, kind: int) -> void:
	art_into(m)
	m.set_shader_parameter("g_dapple", 0.0 if Settings.device_lite() else float(DAPPLE.get(kind, 0.0)))
	var d: Array = DETAIL.get(kind, [])
	if d.is_empty():
		m.set_shader_parameter("g_det_k", 0.0)
		return
	var path := "res://assets/ground/%s.png" % str(d[0])
	if not _det_tex.has(path):
		_det_tex[path] = load(path) if ResourceLoader.exists(path) else null
	if _det_tex[path] == null:
		m.set_shader_parameter("g_det_k", 0.0)
		return
	m.set_shader_parameter("g_det", _det_tex[path])
	m.set_shader_parameter("g_det_k", float(d[1]))
	m.set_shader_parameter("g_det_s", float(d[2]))
	m.set_shader_parameter("g_det_rot", float(d[3]))


## The field whose place is being built ("" outside a duel, and for a Turbo Duel): every ground
## material made meanwhile is given that place's art (see ground_art in GROUND_GLSL).
static var place_key := ""
static var _art_tex := {}


static func has_place(key: String) -> bool:
	return key != "" and ResourceLoader.exists("res://assets/places/%s.jpg" % key) and not ("--no-places" in OS.get_cmdline_user_args())


static func art_into(m: ShaderMaterial) -> void:
	if not has_place(place_key):
		m.set_shader_parameter("g_art_on", 0.0)
		return
	# (half size on phones and on the lower presets)
	var small := Device.mobile() or Settings.device_lite() or int(Settings.gfx.get("detail", 2)) < 2
	var base := "res://assets/places/%s%s" % [place_key, "_m" if small else ""]
	for suffix in [".jpg", "_k.jpg"]:
		if not _art_tex.has(base + suffix):
			_art_tex[base + suffix] = load(base + suffix) if ResourceLoader.exists(base + suffix) else null
	if _art_tex[base + ".jpg"] == null or _art_tex[base + "_k.jpg"] == null:
		m.set_shader_parameter("g_art_on", 0.0)
		return
	m.set_shader_parameter("g_art", _art_tex[base + ".jpg"])
	m.set_shader_parameter("g_art_k", _art_tex[base + "_k.jpg"])
	m.set_shader_parameter("g_art_on", 1.0)


## One Shader per text: a place made of several pieces of the same ground (a jetty and the decks
## round it) compiles that ground once, not once a piece.
static var _shaders := {}


static func shader_for(code: String) -> Shader:
	var h := code.hash()
	var sh: Shader = _shaders.get(h)
	if sh == null:
		sh = Shader.new()
		sh.code = code
		_shaders[h] = sh
	return sh


## (0.99.0) The painted grounds take real shadows: where the level draws shadows at all, the ground
## is no longer "unshaded", yet keeps exactly the colours it is painted in: no light changes it but
## the sun's shadow, which darkens it. Without shadows the shader stays as it was (and as cheap).
static func with_shadows(code: String) -> String:
	if int(Settings.gfx.get("shadows", 1)) <= 0 or not code.contains("render_mode unshaded;"):
		return code
	return code.replace("render_mode unshaded;", "render_mode ambient_light_disabled, specular_disabled;") + """
void light() {
	if (LIGHT_IS_DIRECTIONAL) { DIFFUSE_LIGHT += vec3(mix(0.58, 1.0, ATTENUATION)); }
}
"""

## Where each duelist feels at home. Anyone not listed gets their series' field.
const HOME := {
	"yugi": "battlecity", "kaiba": "kaibacorp", "joey": "pier", "mai": "pier", "bakura": "shadow", "marik": "shadow",
	"pegasus": "ruins", "weevil": "meadow", "rex": "volcano",
	"jaden": "reddorm", "syrus": "reddorm", "chazz": "academy", "aster": "academy", "zane": "bluehall", "alexis": "bluehall",
	"yusei": "highway", "jack": "highway", "crow": "satellite", "kalin": "satellite", "akiza": "highway",
	"yuma": "heartland", "shark": "tide", "kite": "heartland", "vector": "shadow",
	"mako": "tide", "jesse": "academy", "hassleberry": "volcano", "atticus": "bluehall", "yubel": "shadow", "leo5ds": "highway", "luna": "meadow", "trudge": "satellite", "sherry": "highway", "goodwin": "ruins", "halldor": "peak", "dragan": "peak", "broder": "peak", "bronk": "heartland", "tori": "heartland",
}


static func resolve(choice: String, opponent: String) -> Dictionary:
	var key := choice
	if key == "auto" or not THEMES.has(key):
		key = HOME.get(opponent, "")
		if key == "":
			var era: String = Characters.DATA.get(opponent, {}).get("era", "")
			key = {"Duel Monsters": "battlecity", "GX": "academy", "5D's": "highway", "ZEXAL": "heartland"}.get(era, "crossroads")
	var t: Dictionary = THEMES[key].duplicate()
	t["key"] = key
	return t
