class_name Lang
extends RefCounted
## Язык игры. Все тексты в коде и сценах — русские, они же служат ключами перевода.
## Английские лежат в english.gd. Нет перевода — на экране останется русский текст.
## Надписи и кнопки переводятся сами. Lang.t() нужен, только когда в текст подставляются числа
## или он рисуется вручную: Lang.t("Ночь %d") % 3

const LIST := {"ru": "Русский", "en": "English"}
const RUSSIAN := ["ru", "be", "kk"]   ## с такими языками системы первый запуск — по-русски, с остальными — по-английски
const SETTINGS := "user://settings.cfg"

static var now: String = "ru"
static var _english: Translation

static func start() -> void:
	var cfg := ConfigFile.new()
	cfg.load(SETTINGS)
	var code: String = cfg.get_value("game", "language", "")
	if not LIST.has(code):
		code = "ru" if OS.get_locale_language() in RUSSIAN else "en"
	_apply(code)

## Выбор в настройках: меняется сразу и запоминается
static func choose(code: String) -> void:
	_apply(code)
	var cfg := ConfigFile.new()
	cfg.load(SETTINGS)
	cfg.set_value("game", "language", code)
	cfg.save(SETTINGS)

static func t(text: String) -> String:
	return String(TranslationServer.translate(text))

static func _apply(code: String) -> void:
	now = code
	# В русской игре английского перевода не должно быть вовсе: Godot взял бы его как запасной
	if code == "en" and _english == null:
		_english = Translation.new()
		_english.locale = "en"
		var texts := English.all()
		for text in texts:
			_english.add_message(text, texts[text])
		TranslationServer.add_translation(_english)
	elif code != "en" and _english != null:
		TranslationServer.remove_translation(_english)
		_english = null
	TranslationServer.set_locale(code)
