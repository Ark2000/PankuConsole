extends RefCounted
# Converts ANSI escape codes to BBCode. `print_rich()` turns BBCode into these codes before anyone can read it.

const ESC := "\u001b"

# The 16 basic colors: 30-37 and 90-97 for text, 40-47 and 100-107 for background.
const BASE_COLORS: Array[String] = [
	"#000000", "#cd3131", "#0dbc79", "#e5e510", "#2472c8", "#bc3fbc", "#11a8cd", "#e5e5e5",
	"#808080", "#ff5555", "#50fa7b", "#ffff55", "#6c8cff", "#ff79ff", "#55ffff", "#ffffff",
]


static func to_bbcode(text: String) -> String:
	if not text.contains(ESC):
		return _close_urls(text)

	var result := ""
	var style := {}
	var position := 0
	var regex := RegEx.create_from_string("\\x1b\\[([0-9;]*)([A-Za-z])")
	for code in regex.search_all(text):
		result += _apply_style(text.substr(position, code.get_start() - position), style)
		position = code.get_end()
		# other codes move the cursor, clear the screen, etc.
		if code.get_string(2) == "m":
			_update_style(style, code.get_string(1).split_floats(";"))
	return result + _apply_style(text.substr(position), style)


# Every piece of text gets its own set of tags, so they are always nested properly.
static func _apply_style(text: String, style: Dictionary) -> String:
	if text.is_empty():
		return ""
	text = _close_urls(text)
	for tag in ["code", "s", "u", "i", "b"]:
		if style.has(tag):
			text = "[%s]%s[/%s]" % [tag, text, tag]
	for tag in ["color", "bgcolor"]:
		if style.has(tag):
			text = "[%s=%s]%s[/%s]" % [tag, style[tag], text, tag]
	return text


# `print_rich()` keeps [url=...] but drops [/url], which would turn all the following logs into a link.
static func _close_urls(text: String) -> String:
	return text + "[/url]".repeat(maxi(0, text.count("[url=") - text.count("[/url]")))


static func _update_style(style: Dictionary, codes: PackedFloat64Array) -> void:
	var i := 0
	while i < codes.size():
		var code := int(codes[i])
		i += 1
		match code:
			0: style.clear()
			1: style["b"] = true
			2: style["code"] = true # that's how `print_rich()` shows [code]
			3: style["i"] = true
			4: style["u"] = true
			9: style["s"] = true
			22:
				style.erase("b")
				style.erase("code")
			23: style.erase("i")
			24: style.erase("u")
			29: style.erase("s")
			39: style.erase("color")
			49: style.erase("bgcolor")
			38, 48:
				var tag := "color" if code == 38 else "bgcolor"
				var mode := int(codes[i]) if i < codes.size() else 0
				if mode == 2 and i + 3 < codes.size():
					style[tag] = "#" + Color8(int(codes[i + 1]), int(codes[i + 2]), int(codes[i + 3])).to_html(false)
					i += 4
				elif mode == 5 and i + 1 < codes.size():
					style[tag] = _get_palette_color(int(codes[i + 1]))
					i += 2
				else:
					return
			_:
				if code >= 30 and code <= 37: style["color"] = BASE_COLORS[code - 30]
				elif code >= 90 and code <= 97: style["color"] = BASE_COLORS[code - 90 + 8]
				elif code >= 40 and code <= 47: style["bgcolor"] = BASE_COLORS[code - 40]
				elif code >= 100 and code <= 107: style["bgcolor"] = BASE_COLORS[code - 100 + 8]


# The 256 color palette: basic colors, a 6x6x6 color cube and shades of gray.
static func _get_palette_color(index: int) -> String:
	index = clampi(index, 0, 255)
	if index < 16:
		return BASE_COLORS[index]
	if index >= 232:
		var gray := 8 + 10 * (index - 232)
		return "#" + Color8(gray, gray, gray).to_html(false)
	var channels: Array[int] = []
	for divisor in [36, 6, 1]:
		var level := ((index - 16) / int(divisor)) % 6
		channels.append(0 if level == 0 else 55 + 40 * level)
	return "#" + Color8(channels[0], channels[1], channels[2]).to_html(false)
