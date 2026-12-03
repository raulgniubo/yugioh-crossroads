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
	"swords": '<path d="M4 4l10 10M20 4L10 14" stroke="#fff" stroke-width="2.2" stroke-linecap="round"/><path d="M12.5 16.5l2-2 2 2-2 2zM7.5 16.5l2-2 2 2-2 2zM16.2 18.2l3 3M7.8 18.2l-3 3" stroke="#fff" stroke-width="2" stroke-linecap="round" fill="none"/>',
	"star": '<path d="M12 3l2.7 5.6 6.1.9-4.4 4.3 1 6.1L12 17l-5.4 2.9 1-6.1-4.4-4.3 6.1-.9z" fill="#fff" stroke="#fff" stroke-width="1.2" stroke-linejoin="round"/>',
	"trophy": '<path d="M7 4h10v5a5 5 0 0 1-10 0z" fill="none" stroke="#fff" stroke-width="2" stroke-linejoin="round"/><path d="M7 6H4v1.5A3.5 3.5 0 0 0 7.5 11M17 6h3v1.5a3.5 3.5 0 0 1-3.5 3.5M12 14v4M8 21h8M9.5 18h5" fill="none" stroke="#fff" stroke-width="2" stroke-linecap="round"/>',
	"dice": '<rect x="4" y="4" width="16" height="16" rx="3.5" fill="none" stroke="#fff" stroke-width="2"/><circle cx="8.5" cy="8.5" r="1.4" fill="#fff"/><circle cx="15.5" cy="15.5" r="1.4" fill="#fff"/><circle cx="12" cy="12" r="1.4" fill="#fff"/><circle cx="15.5" cy="8.5" r="1.4" fill="#fff"/><circle cx="8.5" cy="15.5" r="1.4" fill="#fff"/>',
	"deck": '<rect x="6" y="3" width="12" height="17" rx="2" fill="none" stroke="#fff" stroke-width="2"/><path d="M4 6v13a2 2 0 0 0 2 2h10" fill="none" stroke="#fff" stroke-width="2" stroke-linecap="round"/><circle cx="12" cy="11.5" r="3" fill="none" stroke="#fff" stroke-width="1.6"/>',
	"grid": '<rect x="4" y="4" width="6.5" height="6.5" rx="1.5" fill="#fff"/><rect x="13.5" y="4" width="6.5" height="6.5" rx="1.5" fill="#fff"/><rect x="4" y="13.5" width="6.5" height="6.5" rx="1.5" fill="#fff"/><rect x="13.5" y="13.5" width="6.5" height="6.5" rx="1.5" fill="#fff"/>',
	"back": '<path d="M15 5l-7 7 7 7" fill="none" stroke="#fff" stroke-width="2.6" stroke-linecap="round" stroke-linejoin="round"/>',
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
