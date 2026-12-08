class_name StatTheme
extends RefCounted

# Paleta oficial de cores dos atributos
const COLOR_STRENGTH := Color(0.95, 0.32, 0.30, 1.0)       # Vermelho - Força
const COLOR_DEFENSE := Color(1.0, 0.67, 0.18, 1.0)         # Amarelo/Laranja - Defesa
const COLOR_INTELLIGENCE := Color(0.30, 0.68, 1.0, 1.0)    # Azul - Inteligência
const COLOR_AGILITY := Color(0.36, 0.85, 0.45, 1.0)        # Verde - Agilidade
const COLOR_FAITH := Color(0.22, 0.88, 0.94, 1.0)          # Ciano - Fé
const COLOR_ATTACK := Color(0.96, 0.42, 0.32, 1.0)         # Vermelho quente - Ataque genérico
const COLOR_NEUTRAL := Color(0.94, 0.92, 0.86, 1.0)

const HEX_STRENGTH := "f2524d"
const HEX_DEFENSE := "ffab2e"
const HEX_INTELLIGENCE := "4dadff"
const HEX_AGILITY := "5cd973"
const HEX_FAITH := "38e0f0"
const HEX_ATTACK := "f56b52"

# Raios padrão de cantos arredondados
const RADIUS_SMALL := 8
const RADIUS_DEFAULT := 12
const RADIUS_LARGE := 16

# Ícones dos atributos (Assets/2D/Itens/Separated Files/64x64)
const ICON_STRENGTH: Texture2D = preload("res://Assets/2D/Itens/Separated Files/64x64/fc601.png")
const ICON_DEFENSE: Texture2D = preload("res://Assets/2D/Itens/Separated Files/64x64/fc854.png")
const ICON_INTELLIGENCE: Texture2D = preload("res://Assets/2D/Itens/Separated Files/64x64/fc602.png")
const ICON_AGILITY: Texture2D = preload("res://Assets/2D/Itens/Separated Files/64x64/fc615.png")
const ICON_FAITH: Texture2D = preload("res://Assets/2D/Itens/Separated Files/64x64/fc604.png")
const ICON_ATTACK: Texture2D = preload("res://Assets/2D/Itens/Separated Files/64x64/fc721.png")

static var _regex_cache: Array[Dictionary] = []


static func icon_for(stat_key: String) -> Texture2D:
	match stat_key.to_lower().strip_edges():
		"strength", "str", "for", "força", "forca":
			return ICON_STRENGTH
		"defense", "def", "defesa", "magic_defense", "shield":
			return ICON_DEFENSE
		"intelligence", "int", "inteligência", "inteligencia", "magic", "magic_damage":
			return ICON_INTELLIGENCE
		"agility", "agi", "agilidade":
			return ICON_AGILITY
		"faith", "fai", "fé", "fe":
			return ICON_FAITH
		"attack", "atk", "atq", "ataque":
			return ICON_ATTACK
		_:
			return null


static func color_for(stat_key: String) -> Color:
	match stat_key.to_lower().strip_edges():
		"strength", "str", "for", "força", "forca":
			return COLOR_STRENGTH
		"defense", "def", "defesa", "magic_defense", "shield":
			return COLOR_DEFENSE
		"intelligence", "int", "inteligência", "inteligencia", "magic", "magic_damage":
			return COLOR_INTELLIGENCE
		"agility", "agi", "agilidade":
			return COLOR_AGILITY
		"faith", "fai", "fé", "fe":
			return COLOR_FAITH
		"attack", "atk", "atq", "ataque", "physical", "physical_damage":
			return COLOR_ATTACK
		_:
			return COLOR_NEUTRAL


static func hex_for(stat_key: String) -> String:
	return color_for(stat_key).to_html(false)


static func display_name(stat_key: String) -> String:
	match stat_key.to_lower().strip_edges():
		"strength":
			return TranslationServer.translate("Força")
		"defense":
			return TranslationServer.translate("Defesa")
		"magic_defense":
			return TranslationServer.translate("Def. Mágica")
		"intelligence":
			return TranslationServer.translate("Inteligência")
		"agility":
			return TranslationServer.translate("Agilidade")
		"faith":
			return TranslationServer.translate("Fé")
		"attack":
			return TranslationServer.translate("Ataque")
		_:
			return stat_key.capitalize()


static func short_name(stat_key: String) -> String:
	match stat_key.to_lower().strip_edges():
		"strength":
			return TranslationServer.translate("FOR")
		"defense", "magic_defense":
			return TranslationServer.translate("DEF")
		"intelligence":
			return TranslationServer.translate("INT")
		"agility":
			return TranslationServer.translate("AGI")
		"faith":
			return TranslationServer.translate("FÉ")
		"attack", "primary_stat":
			return TranslationServer.translate("ATQ")
		_:
			return stat_key.to_upper().substr(0, 3)


static func bbcode_stat(stat_key: String, text_override: String = "") -> String:
	var label := text_override if not text_override.is_empty() else display_name(stat_key)
	return "[color=#%s]%s[/color]" % [hex_for(stat_key), label]


static func _ensure_regex_cache() -> void:
	if not _regex_cache.is_empty():
		return
	var rules := [
		# Ordem: expressões mais específicas primeiro
		{"pattern": "(?i)(?:Def\\.\\s*Física|Def\\.\\s*Mágica|Phys\\.\\s*Def\\.?|Magic\\s*Def\\.?|Defesa\\s+Mágica|Defesa\\s+Física)", "hex": HEX_DEFENSE},
		{"pattern": "(?i)(?:Dano\\s+Mágico|Magic\\s+Damage|dano\\s+arcano)", "hex": HEX_INTELLIGENCE},
		{"pattern": "(?i)(?:Dano\\s+Físico|Physical\\s+Damage|dano\\s+cortante)", "hex": HEX_STRENGTH},
		{"pattern": "(?i)(?:dano\\s+sagrado|ataques\\s+sagrados)", "hex": HEX_FAITH},
		{"pattern": "(?i)\\b(?:Força|Strength|FOR|STR)\\b", "hex": HEX_STRENGTH},
		{"pattern": "(?i)\\b(?:Defesa|Defense|Def\\.?|DEF)\\b", "hex": HEX_DEFENSE},
		{"pattern": "(?i)\\b(?:Inteligência|Intelligence|Int\\.?|INT)\\b", "hex": HEX_INTELLIGENCE},
		{"pattern": "(?i)\\b(?:Agilidade|Agility|AGI)\\b", "hex": HEX_AGILITY},
		{"pattern": "(?i)(?:(?<![\\p{L}])Fé(?![\\p{L}])|\\bFaith\\b|\\bFAI\\b)", "hex": HEX_FAITH},
	]
	for rule in rules:
		var rx := RegEx.new()
		if rx.compile(rule["pattern"]) == OK:
			_regex_cache.append({"rx": rx, "hex": rule["hex"]})


static func colorize_bbcode(text: String) -> String:
	if text.is_empty():
		return text
	_ensure_regex_cache()
	# Divide o texto em segmentos fora/dentro de tags BBCode existentes para não aninhar [color]
	var tag_rx := RegEx.new()
	tag_rx.compile("\\[/?[^\\]]+\\]")
	var result := ""
	var cursor := 0
	var inside_color := 0
	for m in tag_rx.search_all(text):
		var start_idx := m.get_start()
		if start_idx > cursor:
			var chunk := text.substr(cursor, start_idx - cursor)
			result += _colorize_plain_chunk(chunk) if inside_color == 0 else chunk
		var tag := m.get_string()
		if tag.begins_with("[color"):
			inside_color += 1
		elif tag == "[/color]" and inside_color > 0:
			inside_color -= 1
		result += tag
		cursor = m.get_end()
	if cursor < text.length():
		var tail := text.substr(cursor)
		result += _colorize_plain_chunk(tail) if inside_color == 0 else tail
	return result


static func _colorize_plain_chunk(chunk: String) -> String:
	# Evita re-processar trechos já coloridos aplicando a primeira correspondência por posição
	var matches: Array[Dictionary] = []
	for entry in _regex_cache:
		var rx: RegEx = entry["rx"]
		var hex: String = entry["hex"]
		for m in rx.search_all(chunk):
			matches.append({
				"start": m.get_start(),
				"end": m.get_end(),
				"text": m.get_string(),
				"hex": hex,
			})
	if matches.is_empty():
		return chunk
	matches.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if a["start"] != b["start"]:
			return a["start"] < b["start"]
		return (a["end"] - a["start"]) > (b["end"] - b["start"])
	)
	var out := ""
	var pos := 0
	for m in matches:
		var s: int = m["start"]
		var e: int = m["end"]
		if s < pos:
			continue
		if s > pos:
			out += chunk.substr(pos, s - pos)
		out += "[color=#%s]%s[/color]" % [m["hex"], m["text"]]
		pos = e
	if pos < chunk.length():
		out += chunk.substr(pos)
	return out


static func make_rounded_style(
	bg_color: Color,
	border_color: Color,
	radius: int = RADIUS_DEFAULT,
	border_width: int = 2,
	pad_x: float = 14.0,
	pad_y: float = 10.0
) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg_color
	sb.border_color = border_color
	sb.border_width_left = border_width
	sb.border_width_top = border_width
	sb.border_width_right = border_width
	sb.border_width_bottom = border_width
	sb.corner_radius_top_left = radius
	sb.corner_radius_top_right = radius
	sb.corner_radius_bottom_right = radius
	sb.corner_radius_bottom_left = radius
	sb.content_margin_left = pad_x
	sb.content_margin_right = pad_x
	sb.content_margin_top = pad_y
	sb.content_margin_bottom = pad_y
	return sb


static func make_stat_pill_style(stat_key: String, radius: int = RADIUS_SMALL) -> StyleBoxFlat:
	var c := color_for(stat_key)
	var bg := Color(c.r * 0.28, c.g * 0.28, c.b * 0.28, 0.92)
	var border := Color(c.r, c.g, c.b, 0.95)
	return make_rounded_style(bg, border, radius, 2, 10.0, 4.0)


static func make_stat_card_style(stat_key: String, radius: int = RADIUS_DEFAULT) -> StyleBoxFlat:
	var c := color_for(stat_key)
	var bg := Color(0.08 + c.r * 0.08, 0.09 + c.g * 0.08, 0.13 + c.b * 0.08, 0.90)
	var border := Color(c.r, c.g, c.b, 0.78)
	return make_rounded_style(bg, border, radius, 2, 14.0, 12.0)
