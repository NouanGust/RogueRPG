extends Node

signal language_changed(locale: String)

const CSV_PATH := "res://Assets/Localization/translations.csv"
const SETTINGS_PATH := "user://visual_settings.cfg"
const SETTINGS_SECTION := "localization"
const SETTINGS_KEY := "locale"
const SUPPORTED_LOCALES: Array[String] = ["en", "pt_BR"]

var current_locale: String = "en"
var _loaded_translations: Dictionary = {}


func _enter_tree() -> void:
	_load_csv_translations()
	current_locale = _resolve_initial_locale()
	TranslationServer.set_locale(current_locale)


func _load_csv_translations() -> void:
	var file := FileAccess.open(CSV_PATH, FileAccess.READ)
	if file == null:
		push_warning("LocalizationManager: Could not open %s" % CSV_PATH)
		return

	var header := file.get_csv_line(",")
	if header.size() < 2:
		file.close()
		return

	var locale_columns: Dictionary = {}
	var translations_by_locale: Dictionary = {}
	for i in range(1, header.size()):
		var loc := header[i].strip_edges()
		if loc.is_empty():
			continue
		locale_columns[i] = loc
		var tr_obj := Translation.new()
		tr_obj.locale = loc
		translations_by_locale[loc] = tr_obj

	while not file.eof_reached():
		var row := file.get_csv_line(",")
		if row.is_empty():
			continue
		var key := row[0]
		if key.is_empty() or key.begins_with("#"):
			continue
		key = key.replace("\\n", "\n")
		for col_idx in locale_columns.keys():
			if col_idx < row.size():
				var loc: String = locale_columns[col_idx]
				var value: String = row[col_idx].replace("\\n", "\n")
				if not value.is_empty():
					(translations_by_locale[loc] as Translation).add_message(key, value)

	file.close()

	for loc in translations_by_locale.keys():
		var tr_obj: Translation = translations_by_locale[loc]
		TranslationServer.add_translation(tr_obj)
		_loaded_translations[loc] = tr_obj


func _resolve_initial_locale() -> String:
	var saved := _load_saved_locale()
	if saved != "":
		return normalize_locale(saved)
	var os_locale := OS.get_locale().to_lower()
	if os_locale.begins_with("pt"):
		return "pt_BR"
	return "en"


func normalize_locale(locale: String) -> String:
	var clean := locale.strip_edges().to_lower()
	if clean.begins_with("pt"):
		return "pt_BR"
	return "en"


func get_language() -> String:
	return current_locale


func set_language(locale: String, persist: bool = true) -> void:
	var normalized := normalize_locale(locale)
	current_locale = normalized
	TranslationServer.set_locale(normalized)
	ItemCatalog.clear_cache()
	if persist:
		_save_locale(normalized)
	language_changed.emit(normalized)


func toggle_language(persist: bool = true) -> String:
	var next_locale := "en" if current_locale == "pt_BR" else "pt_BR"
	set_language(next_locale, persist)
	return next_locale


func get_language_label(locale: String = "") -> String:
	var loc := normalize_locale(locale if not locale.is_empty() else current_locale)
	return "Português (BR)" if loc == "pt_BR" else "English"


func has_translation_key(key: String, locale: String = "en") -> bool:
	var loc := normalize_locale(locale)
	if not _loaded_translations.has(loc):
		return false
	var tr_obj: Translation = _loaded_translations[loc]
	return not tr_obj.get_message(key).is_empty()


func _load_saved_locale() -> String:
	var cfg := ConfigFile.new()
	if cfg.load(SETTINGS_PATH) != OK:
		return ""
	return str(cfg.get_value(SETTINGS_SECTION, SETTINGS_KEY, ""))


func _save_locale(locale: String) -> void:
	var cfg := ConfigFile.new()
	cfg.load(SETTINGS_PATH)
	cfg.set_value(SETTINGS_SECTION, SETTINGS_KEY, locale)
	cfg.save(SETTINGS_PATH)
