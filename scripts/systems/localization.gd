class_name L10n
## Simple localization helper. Language is pushed by Settings autoload.

static var language: String = "ru"

const DICT := {
	"play": {"en": "PLAY", "ru": "ИГРАТЬ"},
	"practice": {"en": "PRACTICE", "ru": "ТРЕНИРОВКА"},
	"maps": {"en": "MAPS", "ru": "КАРТЫ"},
	"statistics": {"en": "STATISTICS", "ru": "СТАТИСТИКА"},
	"settings": {"en": "SETTINGS", "ru": "НАСТРОЙКИ"},
	"exit": {"en": "EXIT", "ru": "ВЫХОД"},
	"back": {"en": "BACK", "ru": "НАЗАД"},
	"resume": {"en": "RESUME", "ru": "ПРОДОЛЖИТЬ"},
	"leave_match": {"en": "LEAVE MATCH", "ru": "ПОКИНУТЬ МАТЧ"},
	"rematch": {"en": "REMATCH", "ru": "ПОВТОРИТЬ МАТЧ"},
	"main_menu": {"en": "MAIN MENU", "ru": "ГЛАВНОЕ МЕНЮ"},
	"video": {"en": "VIDEO", "ru": "ВИДЕО"},
	"audio": {"en": "AUDIO", "ru": "ЗВУК"},
	"controls": {"en": "CONTROLS", "ru": "УПРАВЛЕНИЕ"},
	"gameplay": {"en": "GAMEPLAY", "ru": "ИГРА"},
	"resolution": {"en": "Resolution", "ru": "Разрешение"},
	"fullscreen": {"en": "Fullscreen", "ru": "Полноэкранный режим"},
	"vsync": {"en": "V-Sync", "ru": "Вертикальная синхронизация"},
	"texture_quality": {"en": "Texture quality", "ru": "Качество текстур"},
	"shadow_quality": {"en": "Shadow quality", "ru": "Качество теней"},
	"effect_quality": {"en": "Effect quality", "ru": "Качество эффектов"},
	"draw_distance": {"en": "Draw distance", "ru": "Дальность прорисовки"},
	"master_volume": {"en": "Master volume", "ru": "Общая громкость"},
	"music_volume": {"en": "Music", "ru": "Музыка"},
	"sfx_volume": {"en": "Effects", "ru": "Эффекты"},
	"ambient_volume": {"en": "Ambient", "ru": "Окружение"},
	"ui_volume": {"en": "Interface", "ru": "Интерфейс"},
	"mouse_sensitivity": {"en": "Mouse sensitivity", "ru": "Чувствительность мыши"},
	"mouse_inverted": {"en": "Invert mouse", "ru": "Инверсия мыши"},
	"rebind_hint": {"en": "Click a key, then press a new one.", "ru": "Нажмите на клавишу, затем задайте новую."},
	"language": {"en": "Language", "ru": "Язык"},
	"show_hud": {"en": "Show HUD", "ru": "Показывать интерфейс"},
	"bot_difficulty": {"en": "Bot difficulty", "ru": "Сложность ботов"},
	"low": {"en": "Low", "ru": "Низкое"},
	"medium": {"en": "Medium", "ru": "Среднее"},
	"high": {"en": "High", "ru": "Высокое"},
	"select_mode": {"en": "SELECT MODE", "ru": "РЕЖИМ"},
	"select_map": {"en": "SELECT MAP", "ru": "КАРТА"},
	"bots_count": {"en": "Bots", "ru": "Боты"},
	"difficulty": {"en": "DIFFICULTY", "ru": "СЛОЖНОСТЬ"},
	"match_duration": {"en": "Match duration", "ru": "Длительность матча"},
	"select_team": {"en": "TEAM", "ru": "КОМАНДА"},
	"team_random": {"en": "Random", "ru": "Случайно"},
	"start_match": {"en": "START MATCH", "ru": "НАЧАТЬ МАТЧ"},
	"mode_control_point": {"en": "CONTROL POINT", "ru": "КОНТРОЛЬНАЯ ТОЧКА"},
	"mode_control_point_desc": {"en": "Capture and hold zones. Controlled zones bring team points.", "ru": "Захватывайте и удерживайте зоны. Контроль приносит командные очки."},
	"mode_data_retrieval": {"en": "DATA RETRIEVAL", "ru": "ИЗВЛЕЧЕНИЕ ДАННЫХ"},
	"mode_data_retrieval_desc": {"en": "Find the data core and deliver it to your base.", "ru": "Найдите ядро данных и доставьте его на свою базу."},
	"mode_elimination": {"en": "ELIMINATION TAG", "ru": "ВЫБЫВАНИЕ"},
	"mode_elimination_desc": {"en": "Round-based team elimination. First team to win 3 rounds takes the match.", "ru": "Командное выбывание по раундам. Побеждает команда, выигравшая 3 раунда."},
	"easy": {"en": "EASY", "ru": "ЛЕГКО"},
	"normal": {"en": "NORMAL", "ru": "СРЕДНЕ"},
	"hard": {"en": "HARD", "ru": "СЛОЖНО"},
	"minutes": {"en": "min", "ru": "мин"},
	"victory": {"en": "VICTORY", "ru": "ПОБЕДА"},
	"defeat": {"en": "DEFEAT", "ru": "ПОРАЖЕНИЕ"},
	"draw": {"en": "DRAW", "ru": "НИЧЬЯ"},
	"match_over": {"en": "MATCH OVER", "ru": "МАТЧ ЗАВЕРШЁН"},
	"round": {"en": "ROUND", "ru": "РАУНД"},
	"round_won": {"en": "Round won", "ru": "Раунд выигран"},
	"round_lost": {"en": "Round lost", "ru": "Раунд проигран"},
	"score": {"en": "SCORE", "ru": "СЧЁТ"},
	"personal_score": {"en": "Personal score", "ru": "Личные очки"},
	"tags": {"en": "Tags", "ru": "Выбивания"},
	"captures": {"en": "Captures", "ru": "Захваты"},
	"deliveries": {"en": "Deliveries", "ru": "Доставки"},
	"rewards": {"en": "REWARDS", "ru": "НАГРАДЫ"},
	"achievement_unlocked": {"en": "Achievement unlocked", "ru": "Достижение получено"},
	"profile": {"en": "OPERATOR PROFILE", "ru": "ПРОФИЛЬ ОПЕРАТОРА"},
	"matches": {"en": "Matches", "ru": "Матчи"},
	"wins": {"en": "Wins", "ru": "Победы"},
	"losses": {"en": "Losses", "ru": "Поражения"},
	"time_played": {"en": "Time played", "ru": "Время в игре"},
	"favorite_map": {"en": "Favorite map", "ru": "Любимая карта"},
	"last_result": {"en": "LAST RESULT", "ru": "ПОСЛЕДНИЙ РЕЗУЛЬТАТ"},
	"no_data": {"en": "No data yet", "ru": "Пока нет данных"},
	"achievements": {"en": "ACHIEVEMENTS", "ru": "ДОСТИЖЕНИЯ"},
	"locked": {"en": "Locked", "ru": "Закрыто"},
	"health": {"en": "HEALTH", "ru": "ЗДОРОВЬЕ"},
	"task": {"en": "TASK", "ru": "ЗАДАЧА"},
	"task_capture": {"en": "Capture and hold the control points", "ru": "Захватывайте и удерживайте точки"},
	"task_find_core": {"en": "Find the data core and bring it to base", "ru": "Найдите ядро данных и отнесите на базу"},
	"task_defend_carrier": {"en": "Protect the courier", "ru": "Прикрывайте курьера"},
	"task_eliminate": {"en": "Eliminate the enemy team", "ru": "Уничтожьте команду противника"},
	"carry_hint": {"en": "You carry the data core - you are slower!", "ru": "Вы несёте ядро данных - вы медленнее!"},
	"pick_core": {"en": "Take the data core", "ru": "Взять ядро данных"},
	"respawn_in": {"en": "Respawn in", "ru": "Возрождение через"},
	"eliminated_by": {"en": "You were tagged by", "ru": "Вас выбил"},
	"match_start": {"en": "MATCH START", "ru": "МАТЧ НАЧАЛСЯ"},
	"go": {"en": "GO!", "ru": "ВПЕРЁД!"},
	"paused": {"en": "PAUSED", "ru": "ПАУЗА"},
	"key_move_forward": {"en": "Move forward", "ru": "Вперёд"},
	"key_move_back": {"en": "Move back", "ru": "Назад"},
	"key_move_left": {"en": "Move left", "ru": "Влево"},
	"key_move_right": {"en": "Move right", "ru": "Вправо"},
	"key_jump": {"en": "Jump", "ru": "Прыжок"},
	"key_sprint": {"en": "Sprint", "ru": "Бег"},
	"key_crouch": {"en": "Crouch", "ru": "Приседание"},
	"key_interact": {"en": "Interact", "ru": "Взаимодействие"},
	"key_fire": {"en": "Tag / Fire", "ru": "Выстрел"},
	"key_scoreboard": {"en": "Scoreboard", "ru": "Таблица результатов"},
	"key_pause": {"en": "Pause", "ru": "Пауза"},
	"practice_mode": {"en": "PRACTICE", "ru": "ТРЕНИРОВКА"},
	"contested": {"en": "CONTESTED", "ru": "СПОРНАЯ"},
	"ally": {"en": "ALLY", "ru": "СОЮЗНИК"},
	"enemy": {"en": "ENEMY", "ru": "ПРОТИВНИК"},
	"you": {"en": "You", "ru": "Вы"},
	"bot": {"en": "Bot", "ru": "Бот"},
	"owned_by": {"en": "Owned by", "ru": "Контроль"},
	"neutral": {"en": "Neutral", "ru": "Нейтрально"},
	"map_play_hint": {"en": "Press PLAY to launch a match on this map.", "ru": "Нажмите ИГРАТЬ, чтобы запустить матч на этой карте."},
	"quit_confirm": {"en": "Exit the game?", "ru": "Выйти из игры?"},
	"yes": {"en": "Yes", "ru": "Да"},
	"no": {"en": "No", "ru": "Нет"},
	"win_reason_score": {"en": "Score limit reached", "ru": "Достигнут лимит очков"},
	"win_reason_time": {"en": "Time is up", "ru": "Время вышло"},
	"win_reason_rounds": {"en": "Rounds won", "ru": "Раунды выиграны"},
	"win_reason_eliminated": {"en": "Enemy team eliminated", "ru": "Команда противника выбита"},
	"deliveries_limit": {"en": "Deliveries", "ru": "Доставки"},
}

static func t(key: String) -> String:
	var entry: Variant = DICT.get(key)
	if entry is Dictionary and entry.has(language):
		return str(entry[language])
	if entry is Dictionary and entry.has("en"):
		return str(entry["en"])
	return key.capitalize()


static func set_language(lang: String) -> void:
	if DICT.values().any(func(e): return e.has(lang)):
		language = lang
	else:
		language = "en"


static func fmt_time(seconds: int) -> String:
	@warning_ignore("integer_division")
	var m := seconds / 60
	var s := seconds % 60
	return "%02d:%02d" % [m, s]
