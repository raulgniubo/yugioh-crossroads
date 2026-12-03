class_name UIIcons
## (0.99.0) Small line icons drawn from SVG, so a label is not only words: a gear for the difficulty,
## cards for the rules, a stadium for the field, a person, two people, crossed swords, a trophy...
## White strokes on transparent; tint them with modulate.

const SVG := {
	"gear": '<path d="M12 8.5a3.5 3.5 0 1 0 0 7a3.5 3.5 0 1 0 0-7z" fill="none" stroke="#fff" stroke-width="2"/><path d="M12 2l1.6 2.6 3-.8.6 3 2.9 1.1-1.2 2.8 1.9 2.4-2.6 1.6.4 3-3 .3-1 2.9-2.6-1.4-2.6 1.4-1-2.9-3-.3.4-3-2.6-1.6 1.9-2.4L3.3 8.9l2.9-1.1.6-3 3 .8z" fill="none" stroke="#fff" stroke-width="1.8" stroke-linejoin="round"/>',
	"cards": '<rect x="3" y="6" width="11" height="15" rx="2" fill="none" stroke="#fff" stroke-width="2" transform="rotate(-12 8.5 13.5)"/><rect x="10" y="3" width="11" height="15" rx="2" fill="#fff" fill-opacity="0.25" stroke="#fff" stroke-width="2" transform="rotate(10 15.5 10.5)"/>',
	"arena": '<path d="M3 10l9-6 9 6z" fill="none" stroke="#fff" stroke-width="2" stroke-linejoin="round"/><path d="M5 11v7M9.5 11v7M14.5 11v7M19 11v7M3 20h18" stroke="#fff" stroke-width="2" stroke-linecap="round"/>',
	"person": '<circle cx="12" cy="8" r="4" fill="none" stroke="#fff" stroke-width="2"/><path d="M4 21c0-4.4 3.6-7 8-7s8 2.6 8 7" fill="none" stroke="#fff" stroke-width="2" stroke-linecap="round"/>',
	"pair": '<circle cx="8.5" cy="8" r="3.3" fill="none" stroke="#fff" stroke-width="2"/><circle cx="16" cy="9" r="2.8" fill="none" stroke="#fff" stroke-width="2"/><path d="M2.5 20c0-3.8 2.7-6 6-6s6 2.2 6 6M14.5 14.2c3.6-.6 7 1.3 7 5.3" fill="none" stroke="#fff" stroke-width="2" stroke-linecap="round"/>',
	"swords": '<g transform="rotate(45 12 12)"><path d="M12 1.200l1.700 2.600v10.700h-3.400V3.800z" fill="#fff"/><rect x="8.200" y="14.500" width="7.600" height="1.900" rx=".9" fill="#fff"/><rect x="11.100" y="16.400" width="1.800" height="3.600" fill="#fff"/><circle cx="12" cy="21" r="1.400" fill="#fff"/></g><g transform="rotate(-45 12 12)"><path d="M12 1.200l1.700 2.600v10.700h-3.400V3.800z" fill="#fff"/><rect x="8.200" y="14.500" width="7.600" height="1.900" rx=".9" fill="#fff"/><rect x="11.100" y="16.400" width="1.800" height="3.600" fill="#fff"/><circle cx="12" cy="21" r="1.400" fill="#fff"/></g>',
	"star": '<path d="M12 3l2.7 5.6 6.1.9-4.4 4.3 1 6.1L12 17l-5.4 2.9 1-6.1-4.4-4.3 6.1-.9z" fill="#fff" stroke="#fff" stroke-width="1.2" stroke-linejoin="round"/>',
	"trophy": '<path d="M7 4h10v5a5 5 0 0 1-10 0z" fill="none" stroke="#fff" stroke-width="2" stroke-linejoin="round"/><path d="M7 6H4v1.5A3.5 3.5 0 0 0 7.5 11M17 6h3v1.5a3.5 3.5 0 0 1-3.5 3.5M12 14v4M8 21h8M9.5 18h5" fill="none" stroke="#fff" stroke-width="2" stroke-linecap="round"/>',
	"dice": '<rect x="4" y="4" width="16" height="16" rx="3.5" fill="none" stroke="#fff" stroke-width="2"/><circle cx="8.5" cy="8.5" r="1.4" fill="#fff"/><circle cx="15.5" cy="15.5" r="1.4" fill="#fff"/><circle cx="12" cy="12" r="1.4" fill="#fff"/><circle cx="15.5" cy="8.5" r="1.4" fill="#fff"/><circle cx="8.5" cy="15.5" r="1.4" fill="#fff"/>',
	"deck": '<rect x="6" y="3" width="12" height="17" rx="2" fill="none" stroke="#fff" stroke-width="2"/><path d="M4 6v13a2 2 0 0 0 2 2h10" fill="none" stroke="#fff" stroke-width="2" stroke-linecap="round"/><circle cx="12" cy="11.5" r="3" fill="none" stroke="#fff" stroke-width="1.6"/>',
	"grid": '<rect x="4" y="4" width="6.5" height="6.5" rx="1.5" fill="#fff"/><rect x="13.5" y="4" width="6.5" height="6.5" rx="1.5" fill="#fff"/><rect x="4" y="13.5" width="6.5" height="6.5" rx="1.5" fill="#fff"/><rect x="13.5" y="13.5" width="6.5" height="6.5" rx="1.5" fill="#fff"/>',
	"back": '<path d="M15 5l-7 7 7 7" fill="none" stroke="#fff" stroke-width="2.6" stroke-linecap="round" stroke-linejoin="round"/>',
	"flame": '<path d="M12 2.5c.8 3.4 4.8 5.6 4.8 10.6a4.8 4.8 0 0 1-9.6 0c0-2.4 1.2-3.9 2.3-5 .2 1.6.9 2.6 1.9 3.1C11 8.6 11.2 5.4 12 2.5z" fill="#fff"/><path d="M12 21.5a3 3 0 0 1-3-3c0-1.7 1.4-2.6 2-4 .9 1.5 4 2.3 4 4a3 3 0 0 1-3 3z" fill="#000" fill-opacity="0.25"/>',
	"drop": '<path d="M12 3c3 4.2 6 7.6 6 11a6 6 0 0 1-12 0c0-3.4 3-6.8 6-11z" fill="#fff"/><path d="M9.2 14.5a2.8 2.8 0 0 0 2.6 2.9" stroke="#000" stroke-opacity="0.3" stroke-width="1.6" fill="none" stroke-linecap="round"/>',
	"wind": '<path d="M3 9h11a3 3 0 1 0-3-3M3 13h15a3 3 0 1 1-3 3M3 17h7" fill="none" stroke="#fff" stroke-width="2.2" stroke-linecap="round"/>',
	"rock": '<path d="M2.5 20l6.5-11 4 6 2.5-3.5L21.5 20z" fill="#fff"/><path d="M9 9l1.6 2.4" stroke="#000" stroke-opacity="0.3" stroke-width="1.5"/>',
	"sun": '<circle cx="12" cy="12" r="4.2" fill="#fff"/><path d="M12 2.5v3M12 18.5v3M2.5 12h3M18.5 12h3M5.3 5.3l2.1 2.1M16.6 16.6l2.1 2.1M5.3 18.7l2.1-2.1M16.6 7.4l2.1-2.1" stroke="#fff" stroke-width="2" stroke-linecap="round"/>',
	"moon": '<path d="M15.5 3.2A9 9 0 1 0 20.8 15 7.2 7.2 0 0 1 15.5 3.2z" fill="#fff"/>',
	"claw": '<path d="M7 4c-1 5 .5 11 4 16M12 3c-.6 5 .6 11 4.5 15.5M17 4c0 4 1 8 3.5 11" fill="none" stroke="#fff" stroke-width="2.3" stroke-linecap="round"/>',
	"signal": '<circle cx="12" cy="12" r="2.2" fill="#fff"/><path d="M8.2 8.2a5.4 5.4 0 0 0 0 7.6M15.8 8.2a5.4 5.4 0 0 1 0 7.6M5.3 5.3a9.5 9.5 0 0 0 0 13.4M18.7 5.3a9.5 9.5 0 0 1 0 13.4" fill="none" stroke="#fff" stroke-width="2" stroke-linecap="round"/>',
	"layers": '<path d="M12 3l9 5-9 5-9-5z" fill="#fff"/><path d="M3 12.5l9 5 9-5M3 16.5l9 5 9-5" fill="none" stroke="#fff" stroke-width="2" stroke-linejoin="round"/>',
	"spark": '<path d="M12 2.5l2.2 7.3 7.3 2.2-7.3 2.2L12 21.5l-2.2-7.3L2.5 12l7.3-2.2z" fill="#fff"/>',
	"turn_end": '<path d="M5 20v-4.5a6.5 6.5 0 0 1 6.5-6.5H19" fill="none" stroke="#fff" stroke-width="2.4" stroke-linecap="round"/><path d="M15 5l4.5 4-4.5 4" fill="none" stroke="#fff" stroke-width="2.4" stroke-linecap="round" stroke-linejoin="round"/>',
	"bolt": '<path d="M13.5 2.5L5 13.5h6l-1.5 8 8.5-11h-6z" fill="#fff" stroke="#fff" stroke-width="1" stroke-linejoin="round"/>',
	"loop": '<path d="M12 12c-2-2.6-3.6-4-5.5-4a4 4 0 0 0 0 8c1.9 0 3.5-1.4 5.5-4s3.6-4 5.5-4a4 4 0 0 1 0 8c-1.9 0-3.5-1.4-5.5-4z" fill="none" stroke="#fff" stroke-width="2.2"/>',
	"wand": '<path d="M4 20L15 9" stroke="#fff" stroke-width="2.6" stroke-linecap="round"/><path d="M17 2.5l1 2.6 2.6 1-2.6 1-1 2.6-1-2.6-2.6-1 2.6-1z" fill="#fff"/><circle cx="20" cy="13" r="1.2" fill="#fff"/><circle cx="11" cy="4.5" r="1.2" fill="#fff"/>',
	"trap": '<path d="M3 16h18M5 16l2-6 2.5 4 2.5-6 2.5 6 2.5-4 2 6" fill="none" stroke="#fff" stroke-width="2" stroke-linejoin="round" stroke-linecap="round"/><circle cx="12" cy="19" r="1.6" fill="#fff"/>',
	"play": '<path d="M7 4.5l12 7.5-12 7.5z" fill="#fff" stroke="#fff" stroke-width="1.5" stroke-linejoin="round"/>',
	"pause": '<path d="M8.5 4h3l-2 16h-3zM16.5 4h3l-2 16h-3z" fill="#fff"/>',
	"flag": '<path d="M5.5 21V3.5" stroke="#fff" stroke-width="2.2" stroke-linecap="round"/><path d="M6.5 4.5h11l-2.5 3.8 2.5 3.8h-11z" fill="#fff"/>',
	"warn": '<path d="M12 3.5l9.5 16.5h-19z" fill="none" stroke="#fff" stroke-width="2" stroke-linejoin="round"/><path d="M12 9.5v5" stroke="#fff" stroke-width="2.2" stroke-linecap="round"/><circle cx="12" cy="17.3" r="1.25" fill="#fff"/>',
	"home": '<path d="M3 11.5L12 4l9 7.5" fill="none" stroke="#fff" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round"/><path d="M5.5 10.5V20h5v-5.5h3V20h5v-9.5L12 5z" fill="#fff"/>',
	"book": '<path d="M12 6.5C9.5 4.8 6.5 4.3 3 4.6v14c3.5-.3 6.5.2 9 1.9 2.5-1.7 5.5-2.2 9-1.9v-14c-3.5-.3-6.5.2-9 1.9z" fill="none" stroke="#fff" stroke-width="2" stroke-linejoin="round"/><path d="M12 6.5v14" stroke="#fff" stroke-width="2"/>',
	"cap": '<path d="M12 4L1.5 9 12 14l10.5-5z" fill="#fff"/><path d="M5.5 11.2v4.3c2 2.2 11 2.2 13 0v-4.3L12 14.3z" fill="#fff" fill-opacity="0.75"/><path d="M21 9.5v6" stroke="#fff" stroke-width="1.6" stroke-linecap="round"/>',
	"laurel": '<path d="M7 5l10 10M17 5L7 15" stroke="#fff" stroke-width="2" stroke-linecap="round"/><path d="M4.5 9c-1 4 .8 8.5 5.5 11M19.5 9c1 4-.8 8.5-5.5 11" fill="none" stroke="#fff" stroke-width="1.8" stroke-linecap="round"/><path d="M4 12.5l2 .4M4.8 16l2-.3M20 12.5l-2 .4M19.2 16l-2-.3" stroke="#fff" stroke-width="1.6" stroke-linecap="round"/>',
	"gauge": '<path d="M3.5 17a8.5 8.5 0 1 1 17 0" fill="none" stroke="#fff" stroke-width="2.2" stroke-linecap="round"/><path d="M12 17l4.5-5.5" stroke="#fff" stroke-width="2.4" stroke-linecap="round"/><circle cx="12" cy="17" r="1.8" fill="#fff"/><path d="M6.5 11l1 1M12 7.5v1.5M17.5 11l-1 1" stroke="#fff" stroke-width="1.6" stroke-linecap="round"/>',
	"pin": '<path d="M12 21.5s-6.5-6.4-6.5-11.5a6.5 6.5 0 0 1 13 0c0 5.1-6.5 11.5-6.5 11.5z" fill="#fff"/><circle cx="12" cy="10" r="2.6" fill="#000" fill-opacity="0.45"/>',
	"group": '<circle cx="12" cy="7.5" r="3.2" fill="#fff"/><circle cx="5.5" cy="9.5" r="2.4" fill="#fff" fill-opacity="0.8"/><circle cx="18.5" cy="9.5" r="2.4" fill="#fff" fill-opacity="0.8"/><path d="M6 20c0-3.8 2.7-6 6-6s6 2.2 6 6z" fill="#fff"/><path d="M1.5 19c0-3 1.7-4.8 4-4.8 1 0 1.8.3 2.4.8-1 1.2-1.6 2.6-1.8 4zM22.5 19c0-3-1.7-4.8-4-4.8-1 0-1.8.3-2.4.8 1 1.2 1.6 2.6 1.8 4z" fill="#fff" fill-opacity="0.8"/>',
	"target": '<circle cx="11" cy="13" r="8" fill="none" stroke="#fff" stroke-width="2"/><circle cx="11" cy="13" r="4.2" fill="none" stroke="#fff" stroke-width="2"/><circle cx="11" cy="13" r="1.3" fill="#fff"/><path d="M11 13l9-9M16.5 4H20v3.5" fill="none" stroke="#fff" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"/>',
	"replay": '<path d="M4.5 12a7.5 7.5 0 1 0 2.2-5.3" fill="none" stroke="#fff" stroke-width="2.2" stroke-linecap="round"/><path d="M6.5 2.8v4.2h4.2" fill="none" stroke="#fff" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round"/><path d="M10.2 9.2l4.6 2.8-4.6 2.8z" fill="#fff"/>',
	"power": '<path d="M12 3v8" stroke="#fff" stroke-width="2.4" stroke-linecap="round"/><path d="M7 6.2a7.5 7.5 0 1 0 10 0" fill="none" stroke="#fff" stroke-width="2.4" stroke-linecap="round"/>',
	"clock": '<circle cx="12" cy="12" r="8.5" fill="none" stroke="#fff" stroke-width="2"/><path d="M12 7v5.3l3.4 2.1" fill="none" stroke="#fff" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"/>',
	"shuffle": '<path d="M3 7h3.5c3.5 0 5.5 10 9 10H20M3 17h3.5c1.2 0 2.2-1.1 3.1-2.6M12.4 9.6C13.3 8.1 14.3 7 15.5 7H20" fill="none" stroke="#fff" stroke-width="2" stroke-linecap="round"/><path d="M17.5 4.5L20 7l-2.5 2.5M17.5 14.5L20 17l-2.5 2.5" fill="none" stroke="#fff" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"/>',
	"heart": '<path d="M12 20s-7.5-4.6-7.5-10.2A4.3 4.3 0 0 1 12 7.3a4.3 4.3 0 0 1 7.5 2.5C19.5 15.400 12 20 12 20z" fill="none" stroke="#fff" stroke-width="2" stroke-linejoin="round"/>',
	"hand": '<path d="M9 11V4.8a1.5 1.5 0 0 1 3 0V10M12 10V6.5a1.5 1.5 0 0 1 3 0V11M15 11V8.5a1.5 1.5 0 0 1 3 0V15c0 3.3-2.400 5.5-5.5 5.5-2.400 0-3.8-1-5-2.8L5 13.5c-.6-1 .8-2.2 1.8-1.3L9 14.2" fill="none" stroke="#fff" stroke-width="1.9" stroke-linecap="round" stroke-linejoin="round"/>',
	"info": '<circle cx="12" cy="12" r="8.5" fill="none" stroke="#fff" stroke-width="2"/><path d="M12 11v5.5" stroke="#fff" stroke-width="2.2" stroke-linecap="round"/><circle cx="12" cy="7.8" r="1.25" fill="#fff"/>',
	"check": '<path d="M5 12.5l4.5 4.5L19 7.5" fill="none" stroke="#fff" stroke-width="2.8" stroke-linecap="round" stroke-linejoin="round"/>',
	"close": '<path d="M6.5 6.5l11 11M17.5 6.5l-11 11" stroke="#fff" stroke-width="2.400" stroke-linecap="round"/>',
	"globe": '<circle cx="12" cy="12" r="8.5" fill="none" stroke="#fff" stroke-width="1.8"/><path d="M3.5 12h17M12 3.5c-5 5-5 12 0 17M12 3.5c5 5 5 12 0 17M5 7.8h14M5 16.2h14" fill="none" stroke="#fff" stroke-width="1.6"/>',
	"wifi_pair": '<circle cx="7.5" cy="15.5" r="2.3" fill="#fff"/><circle cx="16.5" cy="15.5" r="2.3" fill="#fff"/><path d="M3.5 22c0-2.6 1.700-4 4-4s4 1.400 4 4zM12.5 22c0-2.6 1.700-4 4-4s4 1.400 4 4z" fill="#fff"/><path d="M5.5 7.8a9.3 9.3 0 0 1 13 0M8.2 10.3a5.400 5.400 0 0 1 7.6 0" fill="none" stroke="#fff" stroke-width="1.9" stroke-linecap="round"/><circle cx="12" cy="12.3" r="1.2" fill="#fff"/>',
	"summon": '<path d="M12 4l7 9h-4.2v7H9.2v-7H5z" fill="#fff" stroke="#fff" stroke-width="1" stroke-linejoin="round"/>',
	"set": '<rect x="6" y="3.5" width="12" height="17" rx="2" fill="none" stroke="#fff" stroke-width="2"/><path d="M8.8 10.5h6.4L12 15.5z" fill="#fff" stroke="#fff" stroke-width="1" stroke-linejoin="round"/>',
	"flip": '<path d="M5 9a7.5 7.5 0 0 1 13.4-2.2M19 15a7.5 7.5 0 0 1-13.4 2.2" fill="none" stroke="#fff" stroke-width="2.2" stroke-linecap="round"/><path d="M18.8 3v4h-4M5.2 21v-4h4" fill="none" stroke="#fff" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round"/>',
	"swap": '<rect x="8.5" y="3" width="7" height="10" rx="1.5" fill="none" stroke="#fff" stroke-width="2"/><rect x="4" y="14.5" width="16" height="6.5" rx="1.5" fill="#fff" fill-opacity="0.3" stroke="#fff" stroke-width="2"/>',
	"duel": '<rect x="4" y="5" width="10" height="14" rx="2" fill="none" stroke="#000" stroke-width="2.2" transform="rotate(-14 9 12)"/><rect x="10" y="5" width="10" height="14" rx="2" fill="#000" fill-opacity="0.25" stroke="#000" stroke-width="2.2" transform="rotate(12 15 12)"/>',
}

static var _cache := {}


## The icon at `px` pixels (made once, kept).
static func tex(name: String, px := 48) -> Texture2D:
	var k := "%s@%d" % [name, px]
	if _cache.has(k):
		return _cache[k]
	var body := str(SVG.get(name, ""))
	if body == "":
		return null
	var svg := '<svg xmlns="http://www.w3.org/2000/svg" width="24" height="24" viewBox="0 0 24 24">%s</svg>' % body
	var img := Image.new()
	if img.load_svg_from_string(svg, float(px) / 24.0) != OK:
		return null
	img.generate_mipmaps()
	var t := ImageTexture.create_from_image(img)
	_cache[k] = t
	return t


## A TextureRect of the icon, `size` on screen, tinted.
static func rect(name: String, size := 20.0, tint := Color.WHITE) -> TextureRect:
	var r := TextureRect.new()
	r.texture = tex(name, int(size * 2.0))
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.custom_minimum_size = Vector2(size, size)
	r.size = Vector2(size, size)
	r.modulate = tint
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r
