extends Node
## Estado global do jogo: personagem, tarefas, ocorrências, XP, notas e configurações.
## Todo dado fica em user://save_data.json e é salvo após cada alteração.

signal character_changed
signal tasks_changed
signal completions_changed
signal notes_changed
signal settings_changed
signal theme_changed
signal data_reloaded
signal clock_tick
signal task_completed(record: Dictionary, xp_gained: int, levels_gained: int)
signal task_uncompleted(task_id: String, date: String, xp_lost: int)
signal level_up(new_level: int, title: String)
signal action_rejected(message: String)

const SAVE_PATH := "user://save_data.json"
const SAVE_VERSION := 1
const DIFFICULTIES := ["easy", "medium", "hard"]
const DIFFICULTY_NAMES := {"easy": "Fácil", "medium": "Médio", "hard": "Difícil"}
const DIFFICULTY_COLORS := {"easy": "39FF14", "medium": "FFE600", "hard": "FF2E9A"}
const RECURRENCE_NAMES := {
	"once": "Uma vez", "daily": "Diária", "weekly": "Semanal", "monthly": "Mensal"
}
const ACCENTS := {
	"ciano": "00E5FF",
	"roxo": "A855F7",
	"magenta": "FF2E9A",
	"verde": "39FF14",
	"amarelo": "FFE600"
}
const ACCENT_NAMES := {
	"ciano": "Ciano", "roxo": "Roxo elétrico", "magenta": "Magenta",
	"verde": "Verde neon", "amarelo": "Amarelo"
}
const FONT_FILES := {
	"Inter": "res://assets/fonts/Inter.ttf",
	"Orbitron": "res://assets/fonts/Orbitron.ttf",
	"Rajdhani": "res://assets/fonts/Rajdhani-SemiBold.ttf",
	"JetBrains Mono": "res://assets/fonts/JetBrainsMono.ttf"
}
const AVATAR_CHOICES := [
	"⚔️", "🧙", "🥷", "🦊", "🐉", "🦅", "🐺", "🦁", "👾", "🤖", "🌟", "🔥",
	"⚡", "🌙", "☀️", "💎", "🛡️", "🏹", "🔮", "🧪", "🌸", "🍀", "🌊", "🗡️"
]
const EMOJI_CHOICES := [
	"✅", "🔥", "💧", "🏋️", "📚", "🧠", "💻", "📝", "🧘", "🏃", "🥗", "😴",
	"⏰", "🎯", "🗂️", "🧹", "💊", "🚶", "🚴", "🏊", "🎸", "🎨", "🗣️", "💼",
	"📖", "✍️", "🌱", "☕", "🍎", "🧴", "🛏️", "🧩", "📅", "🔁", "⭐", "🚀",
	"🏆", "🧗", "⚽", "🏀", "🎮", "📵", "🙏", "💡", "🧾", "🛒", "🐶", "🌙"
]

var data: Dictionary = {}
var _clock: Timer


func _ready() -> void:
	randomize()
	load_game()
	_clock = Timer.new()
	_clock.wait_time = 20.0
	_clock.autostart = true
	_clock.timeout.connect(func() -> void: clock_tick.emit())
	add_child(_clock)


# ---------------------------------------------------------------------------
# Carregamento, normalização e salvamento
# ---------------------------------------------------------------------------

func load_game() -> void:
	data = _load_from_disk()
	save_game()


func _load_from_disk() -> Dictionary:
	if not FileAccess.file_exists(SAVE_PATH):
		return _base_data(true)
	var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if file == null:
		return _base_data(true)
	var text := file.get_as_text()
	file.close()
	var json := JSON.new()
	if json.parse(text) != OK or typeof(json.data) != TYPE_DICTIONARY:
		push_warning("Save inválido em %s. Um novo save será criado." % SAVE_PATH)
		return _base_data(true)
	return _normalize_data(json.data, true)


func save_game() -> void:
	_save_to_path(SAVE_PATH)


func _save_to_path(path: String) -> bool:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		push_warning("Não foi possível salvar em %s" % path)
		return false
	file.store_string(JSON.stringify(data, "\t"))
	file.close()
	return true


func _new_id(prefix: String) -> String:
	return "%s_%d_%04d" % [prefix, Time.get_ticks_usec(), randi() % 10000]


func _base_data(with_starter_tasks: bool) -> Dictionary:
	var result := {
		"version": SAVE_VERSION,
		"character": {
			"name": "Viajante",
			"avatar": "⚔️",
			"level": 1,
			"xp": 0,
			"total_xp": 0
		},
		"settings": {
			"sound": true,
			"xp_easy": 10,
			"xp_medium": 25,
			"xp_hard": 50,
			"accent": "ciano",
			"editor_font": "Inter"
		},
		"tasks": [],
		"completions": {},
		"notes": []
	}
	if with_starter_tasks:
		result.tasks = _starter_tasks()
	return result


func _starter_tasks() -> Array:
	var today := DateUtil.today()
	var raw_tasks := [
		{
			"title": "Beber 2L de água", "description": "Mantenha o corpo hidratado ao longo do dia.",
			"emoji": "💧", "difficulty": "easy", "start_date": today, "time": "09:00",
			"recurrence": "daily", "weekdays": [], "month_day": 1
		},
		{
			"title": "Treinar por 20 minutos", "description": "Movimento é a base da disciplina.",
			"emoji": "🏋️", "difficulty": "medium", "start_date": today, "time": "18:30",
			"recurrence": "daily", "weekdays": [], "month_day": 1
		},
		{
			"title": "Planejar a semana", "description": "Defina prioridades e horários antes que o dia acabe.",
			"emoji": "🗂️", "difficulty": "hard", "start_date": today, "time": "20:00",
			"recurrence": "once", "weekdays": [], "month_day": 1
		},
		{
			"title": "Revisão semanal", "description": "Revise metas, conquistas e ajuste o plano.",
			"emoji": "🧠", "difficulty": "medium", "start_date": today, "time": "21:00",
			"recurrence": "weekly", "weekdays": [DateUtil.weekday(today)], "month_day": 1
		}
	]
	var out: Array = []
	for raw in raw_tasks:
		raw["id"] = _new_id("task")
		raw["created_at"] = Time.get_unix_time_from_system()
		out.append(_normalize_task(raw))
	return out


func _normalize_data(raw: Dictionary, allow_seed: bool) -> Dictionary:
	var out := _base_data(false)

	# Personagem
	var ch: Variant = raw.get("character", {})
	if typeof(ch) == TYPE_DICTIONARY:
		var name_text := str(ch.get("name", "Viajante")).strip_edges()
		out.character.name = name_text if not name_text.is_empty() else "Viajante"
		var avatar_text := str(ch.get("avatar", "⚔️")).strip_edges()
		out.character.avatar = avatar_text if not avatar_text.is_empty() else "⚔️"
		out.character.level = max(1, int(ch.get("level", 1)))
		out.character.xp = max(0, int(ch.get("xp", 0)))
		out.character.total_xp = max(0, int(ch.get("total_xp", 0)))
		while int(out.character.xp) >= xp_to_next(int(out.character.level)):
			out.character.xp = int(out.character.xp) - xp_to_next(int(out.character.level))
			out.character.level = int(out.character.level) + 1
		out.character.total_xp = max(int(out.character.total_xp), int(out.character.xp))

	# Configurações
	var st: Variant = raw.get("settings", {})
	if typeof(st) == TYPE_DICTIONARY:
		out.settings.sound = bool(st.get("sound", true))
		out.settings.xp_easy = clampi(int(st.get("xp_easy", 10)), 1, 9999)
		out.settings.xp_medium = clampi(int(st.get("xp_medium", 25)), 1, 9999)
		out.settings.xp_hard = clampi(int(st.get("xp_hard", 50)), 1, 9999)
		var accent := str(st.get("accent", "ciano"))
		out.settings.accent = accent if ACCENTS.has(accent) else "ciano"
		var font_name := str(st.get("editor_font", "Inter"))
		out.settings.editor_font = font_name if FONT_FILES.has(font_name) else "Inter"

	# Tarefas
	var task_ids: Dictionary = {}
	var raw_tasks: Variant = raw.get("tasks", [])
	if typeof(raw_tasks) == TYPE_ARRAY:
		for raw_task in raw_tasks:
			if typeof(raw_task) != TYPE_DICTIONARY:
				continue
			var task := _normalize_task(raw_task)
			if task_ids.has(task.id):
				task.id = _new_id("task")
			task_ids[task.id] = true
			out.tasks.append(task)

	# Conclusões (apenas de tarefas existentes)
	var raw_completions: Variant = raw.get("completions", {})
	if typeof(raw_completions) == TYPE_DICTIONARY:
		for tid in raw_completions.keys():
			if not task_ids.has(str(tid)):
				continue
			var by_date: Variant = raw_completions[tid]
			if typeof(by_date) != TYPE_DICTIONARY:
				continue
			var clean_dates: Dictionary = {}
			for date_key in by_date.keys():
				var date_str := str(date_key)
				if not DateUtil.is_valid(date_str):
					continue
				var rec: Variant = by_date[date_key]
				if typeof(rec) != TYPE_DICTIONARY:
					continue
				var diff := str(rec.get("difficulty", "easy"))
				if not DIFFICULTIES.has(diff):
					diff = "easy"
				clean_dates[date_str] = {
					"task_id": str(tid),
					"date": date_str,
					"title": str(rec.get("title", "Tarefa")),
					"emoji": str(rec.get("emoji", "✅")),
					"difficulty": diff,
					"xp": max(0, int(rec.get("xp", 0))),
					"completed_at": float(rec.get("completed_at", 0.0)),
					"recorded_date": str(rec.get("recorded_date", date_str))
				}
			if not clean_dates.is_empty():
				out.completions[str(tid)] = clean_dates

	# Notas
	var raw_notes: Variant = raw.get("notes", [])
	if typeof(raw_notes) == TYPE_ARRAY:
		var note_ids: Dictionary = {}
		for raw_note in raw_notes:
			if typeof(raw_note) != TYPE_DICTIONARY:
				continue
			var note_id := str(raw_note.get("id", ""))
			if note_id.is_empty() or note_ids.has(note_id):
				note_id = _new_id("note")
			note_ids[note_id] = true
			var kind := str(raw_note.get("kind", "general"))
			if not ["general", "day", "task"].has(kind):
				kind = "general"
			var date_str := str(raw_note.get("date", ""))
			if not DateUtil.is_valid(date_str):
				date_str = ""
			var task_id := str(raw_note.get("task_id", ""))
			if kind == "day":
				if date_str.is_empty():
					date_str = DateUtil.today()
				task_id = ""
			elif kind == "task":
				if not task_ids.has(task_id):
					kind = "general"
				task_id = task_id if kind == "task" else ""
				date_str = ""
			else:
				date_str = ""
				task_id = ""
			out.notes.append({
				"id": note_id,
				"title": str(raw_note.get("title", "Nova anotação")),
				"content": str(raw_note.get("content", "")),
				"kind": kind,
				"date": date_str,
				"task_id": task_id,
				"created_at": float(raw_note.get("created_at", Time.get_unix_time_from_system())),
				"updated_at": float(raw_note.get("updated_at", Time.get_unix_time_from_system()))
			})

	# Primeiro uso: tarefas de exemplo para o painel não nascer vazio.
	if allow_seed and out.tasks.is_empty() and out.notes.is_empty() and int(out.character.total_xp) == 0:
		var starter := _starter_tasks()
		# Só semeia se o save não tinha nenhum indício de uso.
		if not raw.has("tasks"):
			out.tasks = starter

	return out


func _normalize_task(raw: Dictionary) -> Dictionary:
	var start_date := str(raw.get("start_date", DateUtil.today()))
	if not DateUtil.is_valid(start_date):
		start_date = DateUtil.today()
	var time_str := DateUtil.normalize_time(str(raw.get("time", "09:00")))
	var difficulty := str(raw.get("difficulty", "easy"))
	if not DIFFICULTIES.has(difficulty):
		difficulty = "easy"
	var recurrence := str(raw.get("recurrence", "once"))
	if not RECURRENCE_NAMES.has(recurrence):
		recurrence = "once"
	var weekdays: Array = []
	var raw_weekdays: Variant = raw.get("weekdays", [])
	if typeof(raw_weekdays) == TYPE_ARRAY:
		for w in raw_weekdays:
			var day := int(w)
			if day >= 1 and day <= 7 and not weekdays.has(day):
				weekdays.append(day)
	weekdays.sort()
	if recurrence == "weekly" and weekdays.is_empty():
		weekdays = [DateUtil.weekday(start_date)]
	var month_day := clampi(int(raw.get("month_day", 1)), 1, 31)
	if recurrence == "monthly" and not raw.has("month_day"):
		month_day = DateUtil.day_of_month(start_date)
	var title := str(raw.get("title", "Tarefa")).strip_edges()
	if title.is_empty():
		title = "Tarefa"
	var emoji := str(raw.get("emoji", "⭐")).strip_edges()
	if emoji.is_empty():
		emoji = "⭐"
	var task_id := str(raw.get("id", ""))
	if task_id.is_empty():
		task_id = _new_id("task")
	return {
		"id": task_id,
		"title": title.left(80),
		"description": str(raw.get("description", "")).strip_edges().left(240),
		"emoji": emoji,
		"difficulty": difficulty,
		"start_date": start_date,
		"time": time_str,
		"recurrence": recurrence,
		"weekdays": weekdays,
		"month_day": month_day,
		"created_at": float(raw.get("created_at", Time.get_unix_time_from_system()))
	}


# ---------------------------------------------------------------------------
# Personagem e XP
# ---------------------------------------------------------------------------

func xp_to_next(level: int) -> int:
	return 100 + max(0, level - 1) * 50


func title_for_level(level: int) -> String:
	if level <= 1:
		return "Iniciante"
	if level <= 3:
		return "Aprendiz"
	if level <= 5:
		return "Disciplinado"
	if level <= 8:
		return "Guardião da Rotina"
	if level <= 11:
		return "Mestre da Rotina"
	if level <= 15:
		return "Lenda da Disciplina"
	return "Grão-Mestre do Tempo"


func get_difficulty_name(difficulty: String) -> String:
	return str(DIFFICULTY_NAMES.get(difficulty, "Fácil"))


func get_difficulty_color(difficulty: String) -> Color:
	return Color.from_string(str(DIFFICULTY_COLORS.get(difficulty, "39FF14")), Color.GREEN)


func get_xp_for(difficulty: String) -> int:
	match difficulty:
		"medium":
			return int(data.settings.xp_medium)
		"hard":
			return int(data.settings.xp_hard)
	return int(data.settings.xp_easy)


func set_character_name(new_name: String) -> bool:
	var clean := new_name.strip_edges().left(24)
	if clean.is_empty():
		return false
	if clean == str(data.character.name):
		return true
	data.character.name = clean
	save_game()
	character_changed.emit()
	return true


func set_character_avatar(new_avatar: String) -> void:
	var clean := new_avatar.strip_edges()
	if clean.is_empty():
		return
	if clean == str(data.character.avatar):
		return
	data.character.avatar = clean.left(8)
	save_game()
	character_changed.emit()


func _add_xp_internal(amount: int) -> int:
	var ch: Dictionary = data.character
	ch.total_xp = int(ch.total_xp) + amount
	ch.xp = int(ch.xp) + amount
	var levels := 0
	while int(ch.xp) >= xp_to_next(int(ch.level)):
		ch.xp = int(ch.xp) - xp_to_next(int(ch.level))
		ch.level = int(ch.level) + 1
		levels += 1
	return levels


func _subtract_xp_internal(amount: int) -> void:
	var ch: Dictionary = data.character
	ch.total_xp = max(0, int(ch.total_xp) - amount)
	ch.xp = int(ch.xp) - amount
	while int(ch.xp) < 0 and int(ch.level) > 1:
		ch.level = int(ch.level) - 1
		ch.xp = int(ch.xp) + xp_to_next(int(ch.level))
	if int(ch.xp) < 0:
		ch.xp = 0


func get_streak() -> int:
	var dates: Dictionary = {}
	for tid in data.completions.keys():
		var by_date: Dictionary = data.completions[tid]
		for date_key in by_date.keys():
			dates[str(date_key)] = true
	var today := DateUtil.today()
	var cursor := today if dates.has(today) else DateUtil.add_days(today, -1)
	var count := 0
	while dates.has(cursor):
		count += 1
		cursor = DateUtil.add_days(cursor, -1)
		if count > 3650:
			break
	return count


func get_stats() -> Dictionary:
	var completed := 0
	var by_difficulty := {"easy": 0, "medium": 0, "hard": 0}
	for tid in data.completions.keys():
		var by_date: Dictionary = data.completions[tid]
		for date_key in by_date.keys():
			var rec: Dictionary = by_date[date_key]
			completed += 1
			var diff := str(rec.get("difficulty", "easy"))
			if by_difficulty.has(diff):
				by_difficulty[diff] = int(by_difficulty[diff]) + 1
	var overdue := 0
	var today := DateUtil.today()
	for task in data.tasks:
		var cursor := str(task.start_date)
		var guard := 0
		while cursor <= today and guard < 3700:
			if occurs_on(task, cursor) and not is_done(str(task.id), cursor) and _is_overdue(cursor, str(task.time)):
				overdue += 1
			cursor = DateUtil.add_days(cursor, 1)
			guard += 1
	var due_total := completed + overdue
	var rate := 0
	if due_total > 0:
		rate = int(round(100.0 * float(completed) / float(due_total)))
	return {
		"completed": completed,
		"total_xp": int(data.character.total_xp),
		"by_difficulty": by_difficulty,
		"overdue": overdue,
		"rate": rate,
		"streak": get_streak()
	}


func get_level_progress() -> Dictionary:
	var ch: Dictionary = data.character
	return {
		"level": int(ch.level),
		"xp": int(ch.xp),
		"needed": xp_to_next(int(ch.level)),
		"ratio": clampf(float(ch.xp) / float(xp_to_next(int(ch.level))), 0.0, 1.0)
	}


# ---------------------------------------------------------------------------
# Tarefas e ocorrências
# ---------------------------------------------------------------------------

func get_task(task_id: String) -> Dictionary:
	for task in data.tasks:
		if str(task.id) == task_id:
			return task.duplicate(true)
	return {}


func add_task(fields: Dictionary) -> Dictionary:
	var raw := fields.duplicate(true)
	raw["id"] = _new_id("task")
	raw["created_at"] = Time.get_unix_time_from_system()
	var task := _normalize_task(raw)
	data.tasks.append(task)
	save_game()
	tasks_changed.emit()
	completions_changed.emit()
	return task.duplicate(true)


func update_task(task_id: String, fields: Dictionary) -> bool:
	for i in data.tasks.size():
		if str(data.tasks[i].id) != task_id:
			continue
		var merged: Dictionary = data.tasks[i].duplicate(true)
		for key in fields.keys():
			if key in ["title", "description", "emoji", "difficulty", "start_date", "time", "recurrence", "weekdays", "month_day"]:
				merged[key] = fields[key]
		data.tasks[i] = _normalize_task(merged)
		save_game()
		tasks_changed.emit()
		completions_changed.emit()
		return true
	return false


func delete_task(task_id: String) -> bool:
	var index := -1
	for i in data.tasks.size():
		if str(data.tasks[i].id) == task_id:
			index = i
			break
	if index < 0:
		return false
	data.tasks.remove_at(index)
	var removed_xp := 0
	if data.completions.has(task_id):
		var by_date: Dictionary = data.completions[task_id]
		for date_key in by_date.keys():
			removed_xp += int(by_date[date_key].get("xp", 0))
		data.completions.erase(task_id)
	if removed_xp > 0:
		_subtract_xp_internal(removed_xp)
	var notes_touched := false
	for note in data.notes:
		if str(note.kind) == "task" and str(note.task_id) == task_id:
			note.kind = "general"
			note.task_id = ""
			note.date = ""
			notes_touched = true
	save_game()
	tasks_changed.emit()
	completions_changed.emit()
	if removed_xp > 0:
		character_changed.emit()
	if notes_touched:
		notes_changed.emit()
	return true


func occurs_on(task: Dictionary, date_str: String) -> bool:
	if not DateUtil.is_valid(date_str):
		return false
	var start_date := str(task.start_date)
	if date_str < start_date:
		return false
	match str(task.recurrence):
		"once":
			return date_str == start_date
		"daily":
			return true
		"weekly":
			var weekdays: Array = task.weekdays
			return weekdays.has(DateUtil.weekday(date_str))
		"monthly":
			var dom := DateUtil.day_of_month(date_str)
			var year := DateUtil.year_of(date_str)
			var month := DateUtil.month_of(date_str)
			var target: int = min(int(task.month_day), DateUtil.days_in_month(year, month))
			return dom == target
	return false


func _is_overdue(date_str: String, time_str: String) -> bool:
	var today := DateUtil.today()
	if date_str < today:
		return true
	if date_str > today:
		return false
	return time_str < DateUtil.now_hm()


func is_done(task_id: String, date_str: String) -> bool:
	if not data.completions.has(task_id):
		return false
	return data.completions[task_id].has(date_str)


func get_record(task_id: String, date_str: String) -> Dictionary:
	if not data.completions.has(task_id):
		return {}
	return data.completions[task_id].get(date_str, {})


func get_occurrences_for_date(date_str: String) -> Array:
	var out: Array = []
	for task in data.tasks:
		if not occurs_on(task, date_str):
			continue
		var rec := get_record(str(task.id), date_str)
		var status := "pending"
		if not rec.is_empty():
			status = "done"
		elif _is_overdue(date_str, str(task.time)):
			status = "overdue"
		out.append({
			"task": task,
			"date": date_str,
			"status": status,
			"record": rec
		})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var ta := str(a.task.time)
		var tb := str(b.task.time)
		if ta == tb:
			return str(a.task.title).naturalnocasecmp_to(str(b.task.title)) < 0
		return ta < tb
	)
	return out


func get_occurrences_range(start_date: String, end_date: String) -> Dictionary:
	var out: Dictionary = {}
	var cursor := start_date
	var guard := 0
	while cursor <= end_date and guard < 400:
		out[cursor] = get_occurrences_for_date(cursor)
		cursor = DateUtil.add_days(cursor, 1)
		guard += 1
	return out


func complete_occurrence(task_id: String, date_str: String) -> bool:
	var task := get_task(task_id)
	if task.is_empty() or not occurs_on(task, date_str):
		return false
	if is_done(task_id, date_str):
		return false
	var today := DateUtil.today()
	if date_str > today:
		action_rejected.emit("Só é possível concluir missões de hoje ou de dias passados.")
		return false
	var xp_gain := get_xp_for(str(task.difficulty))
	var record := {
		"task_id": task_id,
		"date": date_str,
		"title": str(task.title),
		"emoji": str(task.emoji),
		"difficulty": str(task.difficulty),
		"xp": xp_gain,
		"completed_at": Time.get_unix_time_from_system(),
		"recorded_date": today
	}
	if not data.completions.has(task_id):
		data.completions[task_id] = {}
	data.completions[task_id][date_str] = record
	var levels_gained := _add_xp_internal(xp_gain)
	save_game()
	completions_changed.emit()
	character_changed.emit()
	task_completed.emit(record, xp_gain, levels_gained)
	if levels_gained > 0:
		level_up.emit(int(data.character.level), title_for_level(int(data.character.level)))
	return true


func can_undo(task_id: String, date_str: String) -> bool:
	var rec := get_record(task_id, date_str)
	if rec.is_empty():
		return false
	return str(rec.get("recorded_date", "")) == DateUtil.today()


func undo_completion(task_id: String, date_str: String) -> bool:
	if not is_done(task_id, date_str):
		return false
	if not can_undo(task_id, date_str):
		action_rejected.emit("O prazo para desfazer esta conclusão já terminou.")
		return false
	var rec: Dictionary = data.completions[task_id][date_str]
	var xp_lost := int(rec.get("xp", 0))
	data.completions[task_id].erase(date_str)
	if data.completions[task_id].is_empty():
		data.completions.erase(task_id)
	_subtract_xp_internal(xp_lost)
	save_game()
	completions_changed.emit()
	character_changed.emit()
	task_uncompleted.emit(task_id, date_str, xp_lost)
	return true


func get_day_progress(date_str: String) -> Dictionary:
	var occ := get_occurrences_for_date(date_str)
	var done := 0
	for item in occ:
		if str(item.status) == "done":
			done += 1
	return {"total": occ.size(), "done": done}


# ---------------------------------------------------------------------------
# Anotações
# ---------------------------------------------------------------------------

func _default_note_title(kind: String, date_str: String, task_id: String) -> String:
	if kind == "day":
		return "Anotação do dia %s" % DateUtil.format_short(date_str)
	if kind == "task":
		var task := get_task(task_id)
		if not task.is_empty():
			return "Anotação · %s" % str(task.title)
	return "Nova anotação"


func create_note(kind: String = "general", date_str: String = "", task_id: String = "", title: String = "", content: String = "") -> Dictionary:
	if not ["general", "day", "task"].has(kind):
		kind = "general"
	if kind == "day" and not DateUtil.is_valid(date_str):
		date_str = DateUtil.today()
	if kind == "task" and get_task(task_id).is_empty():
		kind = "general"
		task_id = ""
	if kind == "general":
		date_str = ""
		task_id = ""
	elif kind == "day":
		task_id = ""
	else:
		date_str = ""
	var now := Time.get_unix_time_from_system()
	var clean_title := title.strip_edges()
	if clean_title.is_empty():
		clean_title = _default_note_title(kind, date_str, task_id)
	var note := {
		"id": _new_id("note"),
		"title": clean_title.left(80),
		"content": content,
		"kind": kind,
		"date": date_str,
		"task_id": task_id,
		"created_at": now,
		"updated_at": now
	}
	data.notes.append(note)
	save_game()
	notes_changed.emit()
	return note.duplicate(true)


func get_note(note_id: String) -> Dictionary:
	for note in data.notes:
		if str(note.id) == note_id:
			return note.duplicate(true)
	return {}


func update_note(note_id: String, fields: Dictionary) -> bool:
	for i in data.notes.size():
		if str(data.notes[i].id) != note_id:
			continue
		var note: Dictionary = data.notes[i]
		for key in ["title", "content", "kind", "date", "task_id"]:
			if fields.has(key):
				note[key] = fields[key]
		if not ["general", "day", "task"].has(str(note.kind)):
			note.kind = "general"
		if str(note.kind) == "general":
			note.date = ""
			note.task_id = ""
		elif str(note.kind) == "day":
			if not DateUtil.is_valid(str(note.date)):
				note.date = DateUtil.today()
			note.task_id = ""
		else:
			if get_task(str(note.task_id)).is_empty():
				note.kind = "general"
				note.task_id = ""
				note.date = ""
			else:
				note.date = ""
		note.title = str(note.title).strip_edges().left(80)
		if str(note.title).is_empty():
			note.title = _default_note_title(str(note.kind), str(note.date), str(note.task_id))
		note.updated_at = Time.get_unix_time_from_system()
		data.notes[i] = note
		save_game()
		notes_changed.emit()
		return true
	return false


func delete_note(note_id: String) -> bool:
	for i in data.notes.size():
		if str(data.notes[i].id) == note_id:
			data.notes.remove_at(i)
			save_game()
			notes_changed.emit()
			return true
	return false


func find_or_create_day_note(date_str: String) -> Dictionary:
	if not DateUtil.is_valid(date_str):
		date_str = DateUtil.today()
	for note in data.notes:
		if str(note.kind) == "day" and str(note.date) == date_str:
			return note.duplicate(true)
	return create_note("day", date_str)


func find_or_create_task_note(task_id: String) -> Dictionary:
	for note in data.notes:
		if str(note.kind) == "task" and str(note.task_id) == task_id:
			return note.duplicate(true)
	return create_note("task", "", task_id)


# ---------------------------------------------------------------------------
# Configurações, importação e exportação
# ---------------------------------------------------------------------------

func update_settings(fields: Dictionary) -> void:
	var st: Dictionary = data.settings
	var accent_changed := false
	if fields.has("sound"):
		st.sound = bool(fields.sound)
	if fields.has("xp_easy"):
		st.xp_easy = clampi(int(fields.xp_easy), 1, 9999)
	if fields.has("xp_medium"):
		st.xp_medium = clampi(int(fields.xp_medium), 1, 9999)
	if fields.has("xp_hard"):
		st.xp_hard = clampi(int(fields.xp_hard), 1, 9999)
	if fields.has("accent"):
		var accent := str(fields.accent)
		if ACCENTS.has(accent) and accent != str(st.accent):
			st.accent = accent
			accent_changed = true
	if fields.has("editor_font"):
		var font_name := str(fields.editor_font)
		if FONT_FILES.has(font_name):
			st.editor_font = font_name
	save_game()
	settings_changed.emit()
	if accent_changed:
		theme_changed.emit()


func accent_color() -> Color:
	return Color.from_string(str(ACCENTS.get(str(data.settings.accent), "00E5FF")), Color.CYAN)


func accent_2_color() -> Color:
	match str(data.settings.accent):
		"roxo":
			return Color.from_string("FF2E9A", Color.MAGENTA)
		"magenta":
			return Color.from_string("A855F7", Color.PURPLE)
		"verde":
			return Color.from_string("00E5FF", Color.CYAN)
		"amarelo":
			return Color.from_string("FF2E9A", Color.MAGENTA)
	return Color.from_string("A855F7", Color.PURPLE)


func export_current_data() -> String:
	return JSON.stringify(data, "\t")


func export_save(path: String) -> bool:
	if path.strip_edges().is_empty():
		return false
	return _save_to_path(path)


func import_save(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {"ok": false, "message": "Arquivo não encontrado."}
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return {"ok": false, "message": "Não foi possível abrir o arquivo."}
	var text := file.get_as_text()
	file.close()
	return import_save_text(text)


func import_save_text(text: String) -> Dictionary:
	var json := JSON.new()
	if json.parse(text) != OK or typeof(json.data) != TYPE_DICTIONARY:
		return {"ok": false, "message": "O arquivo não contém um save válido. Verifique se é um JSON exportado pelo Status Window."}
	var raw: Dictionary = json.data
	var has_any := false
	for key in ["character", "settings", "tasks", "completions", "notes"]:
		if raw.has(key):
			has_any = true
			break
	if not has_any:
		return {"ok": false, "message": "O arquivo não parece ser um save do Status Window."}
	data = _normalize_data(raw, false)
	save_game()
	data_reloaded.emit()
	theme_changed.emit()
	settings_changed.emit()
	tasks_changed.emit()
	completions_changed.emit()
	notes_changed.emit()
	character_changed.emit()
	return {"ok": true, "message": "Save importado com sucesso."}


func reset_all() -> void:
	data = _base_data(false)
	save_game()
	data_reloaded.emit()
	theme_changed.emit()
	settings_changed.emit()
	tasks_changed.emit()
	completions_changed.emit()
	notes_changed.emit()
	character_changed.emit()
