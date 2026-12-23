class_name Strings
extends RefCounted
## Interface texts. Add a language by adding a key to every entry (and words to the content bank).

const LANGS = ["ru", "en", "nl"]
const LANG_NAMES = {"ru": "Русский", "en": "English", "nl": "Nederlands"}

const T = {
	"title": {"ru": "Словесный пасьянс", "en": "Word Patience", "nl": "Woordpatience"},
	"tagline": {"ru": "Разложи слова по категориям", "en": "Sort the words into categories", "nl": "Sorteer de woorden in categorieën"},
	"play": {"ru": "Играть", "en": "Play", "nl": "Spelen"},
	"level": {"ru": "Уровень %d", "en": "Level %d", "nl": "Level %d"},
	"settings": {"ru": "Настройки", "en": "Settings", "nl": "Instellingen"},
	"how": {"ru": "Как играть", "en": "How to play", "nl": "Speluitleg"},
	"close": {"ru": "Закрыть", "en": "Close", "nl": "Sluiten"},
	"menu": {"ru": "Меню", "en": "Menu", "nl": "Menu"},
	"undo": {"ru": "Отмена", "en": "Undo", "nl": "Terug"},
	"hint": {"ru": "Подсказка", "en": "Hint", "nl": "Hint"},
	"restart": {"ru": "Заново", "en": "Restart", "nl": "Opnieuw"},
	"moves": {"ru": "Ходы: %d", "en": "Moves: %d", "nl": "Zetten: %d"},
	"moves_left": {"ru": "Осталось: %d", "en": "Left: %d", "nl": "Over: %d"},
	"win": {"ru": "Уровень пройден!", "en": "Level complete!", "nl": "Level gehaald!"},
	"win_stats": {"ru": "Ходов: %d   Ошибок: %d   Время: %s", "en": "Moves: %d   Mistakes: %d   Time: %s", "nl": "Zetten: %d   Fouten: %d   Tijd: %s"},
	"next": {"ru": "Следующий уровень", "en": "Next level", "nl": "Volgend level"},
	"lose_moves": {"ru": "Ходы закончились", "en": "Out of moves", "nl": "Geen zetten meer"},
	"lose_time": {"ru": "Время вышло", "en": "Time is up", "nl": "De tijd is om"},
	"retry": {"ru": "Попробовать снова", "en": "Try again", "nl": "Opnieuw proberen"},
	"need_cat": {"ru": "Сначала положи сюда карту категории", "en": "Put a category card here first", "nl": "Leg hier eerst een categoriekaart"},
	"dead_end": {"ru": "Похоже, тупик. Отмени ход или начни заново", "en": "Looks like a dead end. Undo or restart", "nl": "Dit loopt dood. Ga terug of begin opnieuw"},
	"s_ui_lang": {"ru": "Язык", "en": "Language", "nl": "Taal"},
	"s_word_lang": {"ru": "Язык слов", "en": "Word language", "nl": "Taal van de woorden"},
	"s_move_limit": {"ru": "Лимит ходов", "en": "Move limit", "nl": "Zettenlimiet"},
	"s_timer": {"ru": "Таймер", "en": "Timer", "nl": "Timer"},
	"s_emoji": {"ru": "Картинки на картах", "en": "Pictures on cards", "nl": "Plaatjes op kaarten"},
	"s_sound": {"ru": "Звук", "en": "Sound", "nl": "Geluid"},
	"s_vibro": {"ru": "Вибрация", "en": "Vibration", "nl": "Trillen"},
	"s_theme": {"ru": "Тема", "en": "Theme", "nl": "Thema"},
	"on": {"ru": "Вкл", "en": "On", "nl": "Aan"},
	"off": {"ru": "Выкл", "en": "Off", "nl": "Uit"},
	"same": {"ru": "Как интерфейс", "en": "Same as interface", "nl": "Zelfde als de app"},
	"auto": {"ru": "Системная", "en": "System", "nl": "Systeem"},
	"s_table": {"ru": "Стол", "en": "Table", "nl": "Tafel"},
	"tbl_auto": {"ru": "Меняется", "en": "Changes", "nl": "Wisselt"},
	"tbl_sand": {"ru": "Лён", "en": "Linen", "nl": "Linnen"},
	"tbl_felt": {"ru": "Сукно", "en": "Felt", "nl": "Vilt"},
	"tbl_sea": {"ru": "Море", "en": "Sea", "nl": "Zee"},
	"tbl_plum": {"ru": "Слива", "en": "Plum", "nl": "Pruim"},
	"tbl_rose": {"ru": "Роза", "en": "Rose", "nl": "Roos"},
	"light": {"ru": "Светлая", "en": "Light", "nl": "Licht"},
	"dark": {"ru": "Тёмная", "en": "Dark", "nl": "Donker"},
	"mixed_note": {
		"ru": "Если язык слов отличается от языка интерфейса, категории будут на одном языке, а слова на другом — удобно для изучения языка.",
		"en": "If the word language differs from the interface language, categories are shown in one language and words in the other. Handy for learning a language.",
		"nl": "Als de woordtaal anders is dan de taal van de app, staan de categorieën in de ene taal en de woorden in de andere. Handig om een taal te leren."},
	"how_text": {
		"ru": "Цветные карты — это категории. Положи такую карту в свободную ячейку наверху.\n\nПотом переноси в эту ячейку слова, которые к ней подходят. Когда собраны все слова, категория уходит, а ячейка освобождается.\n\nСлова одной категории можно складывать друг на друга и в столбцах. В пустой столбец можно положить любую карту.\n\nНажми на колоду, чтобы открыть следующую карту.\n\nКарты можно перетаскивать. Можно и нажимать: сначала на карту, потом на место для неё.\n\nЕсли слова на другом языке, подержи палец на карте — покажется перевод.\n\nОтмена хода и подсказки бесплатны и не ограничены.",
		"en": "Coloured cards are categories. Put one into a free slot at the top.\n\nThen move the words that belong to it into that slot. When all its words are collected, the category leaves and the slot is free again.\n\nWords of the same category can also be stacked on each other in the columns. Any card may go into an empty column.\n\nTap the deck to turn over the next card.\n\nYou can drag cards, or tap a card and then tap where it should go.\n\nIf the words are in another language, press and hold a card to see its translation.\n\nUndo and hints are free and unlimited.",
		"nl": "Gekleurde kaarten zijn categorieën. Leg er een in een vrij vak bovenaan.\n\nVerplaats daarna de woorden die erbij horen naar dat vak. Zijn alle woorden verzameld, dan verdwijnt de categorie en is het vak weer vrij.\n\nWoorden van dezelfde categorie mag je ook in de kolommen op elkaar leggen. In een lege kolom mag elke kaart.\n\nTik op de stapel om de volgende kaart om te draaien.\n\nJe kunt kaarten slepen, of eerst op een kaart tikken en dan op de plek ervoor.\n\nStaan de woorden in een andere taal, houd dan een kaart ingedrukt om de vertaling te zien.\n\nTerug en hints zijn gratis en onbeperkt."},
}
