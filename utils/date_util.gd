class_name DateUtil
extends RefCounted
## Funções puras de data. Datas são strings "YYYY-MM-DD" e horas "HH:MM".
## O dia da semana vai de 1 (segunda) a 7 (domingo).

const MONTHS_PT := [
	"janeiro", "fevereiro", "março", "abril", "maio", "junho",
	"julho", "agosto", "setembro", "outubro", "novembro", "dezembro"
]
const MONTHS_SHORT := ["jan", "fev", "mar", "abr", "mai", "jun", "jul", "ago", "set", "out", "nov", "dez"]
const WEEKDAYS_PT := [
	"domingo", "segunda-feira", "terça-feira", "quarta-feira",
	"quinta-feira", "sexta-feira", "sábado"
]
const WEEKDAYS_SHORT := ["seg", "ter", "qua", "qui", "sex", "sáb", "dom"]
const WEEKDAYS_LETTERS := ["S", "T", "Q", "Q", "S", "S", "D"]


static func pad2(value: int) -> String:
	return "%02d" % value


static func today() -> String:
	var d := Time.get_date_dict_from_system()
	return "%04d-%02d-%02d" % [int(d.year), int(d.month), int(d.day)]


static func now_hm() -> String:
	var t := Time.get_time_dict_from_system()
	return "%02d:%02d" % [int(t.hour), int(t.minute)]


static func from_parts(year: int, month: int, day: int) -> String:
	return "%04d-%02d-%02d" % [year, month, day]


static func parse(date_str: String) -> Dictionary:
	var parts := date_str.split("-")
	if parts.size() != 3:
		return {}
	if not parts[0].is_valid_int() or not parts[1].is_valid_int() or not parts[2].is_valid_int():
		return {}
	return {"year": int(parts[0]), "month": int(parts[1]), "day": int(parts[2])}


static func is_valid(date_str: String) -> bool:
	var p := parse(date_str)
	if p.is_empty():
		return false
	var y: int = p.year
	var m: int = p.month
	var d: int = p.day
	if y < 1970 or y > 2200 or m < 1 or m > 12 or d < 1:
		return false
	return d <= days_in_month(y, m)


static func is_valid_time(time_str: String) -> bool:
	var parts := time_str.split(":")
	if parts.size() != 2:
		return false
	if not parts[0].is_valid_int() or not parts[1].is_valid_int():
		return false
	var h := int(parts[0])
	var m := int(parts[1])
	return h >= 0 and h <= 23 and m >= 0 and m <= 59


static func normalize_time(time_str: String, fallback: String = "09:00") -> String:
	if not is_valid_time(time_str):
		return fallback
	var parts := time_str.split(":")
	return "%02d:%02d" % [int(parts[0]), int(parts[1])]


static func days_in_month(year: int, month: int) -> int:
	match month:
		1, 3, 5, 7, 8, 10, 12:
			return 31
		4, 6, 9, 11:
			return 30
		2:
			if (year % 4 == 0 and year % 100 != 0) or year % 400 == 0:
				return 29
			return 28
	return 30


static func _to_unix(date_str: String) -> int:
	var p := parse(date_str)
	if p.is_empty():
		return 0
	return int(Time.get_unix_time_from_datetime_dict({
		"year": int(p.year), "month": int(p.month), "day": int(p.day),
		"hour": 12, "minute": 0, "second": 0
	}))


static func _from_unix(unix: int) -> String:
	var d := Time.get_datetime_dict_from_unix_time(unix)
	return "%04d-%02d-%02d" % [int(d.year), int(d.month), int(d.day)]


static func add_days(date_str: String, days: int) -> String:
	if not is_valid(date_str):
		return today()
	return _from_unix(_to_unix(date_str) + days * 86400)


static func weekday(date_str: String) -> int:
	# 1 = segunda ... 7 = domingo
	var unix := _to_unix(date_str)
	if unix == 0:
		return 1
	var d := Time.get_datetime_dict_from_unix_time(unix)
	return ((int(d.weekday) + 6) % 7) + 1


static func days_between(from_date: String, to_date: String) -> int:
	return int(round(float(_to_unix(to_date) - _to_unix(from_date)) / 86400.0))


static func start_of_week(date_str: String) -> String:
	return add_days(date_str, -(weekday(date_str) - 1))


static func day_of_month(date_str: String) -> int:
	var p := parse(date_str)
	return int(p.get("day", 1))


static func month_of(date_str: String) -> int:
	var p := parse(date_str)
	return int(p.get("month", 1))


static func year_of(date_str: String) -> int:
	var p := parse(date_str)
	return int(p.get("year", 1970))


static func add_months(date_str: String, months: int) -> String:
	var y := year_of(date_str)
	var m := month_of(date_str) + months
	while m > 12:
		m -= 12
		y += 1
	while m < 1:
		m += 12
		y -= 1
	var d: int = min(day_of_month(date_str), days_in_month(y, m))
	return from_parts(y, m, d)


static func format_long(date_str: String) -> String:
	var p := parse(date_str)
	if p.is_empty():
		return date_str
	var wd: int = Time.get_datetime_dict_from_unix_time(_to_unix(date_str)).weekday
	return "%s, %d de %s" % [WEEKDAYS_PT[wd], int(p.day), MONTHS_PT[int(p.month) - 1]]


static func format_short(date_str: String) -> String:
	var p := parse(date_str)
	if p.is_empty():
		return date_str
	return "%d %s" % [int(p.day), MONTHS_SHORT[int(p.month) - 1]]


static func format_full(date_str: String) -> String:
	var p := parse(date_str)
	if p.is_empty():
		return date_str
	return "%02d/%02d/%04d" % [int(p.day), int(p.month), int(p.year)]


static func format_weekday_short(date_str: String) -> String:
	return WEEKDAYS_SHORT[weekday(date_str) - 1].capitalize()


static func month_title(year: int, month: int) -> String:
	return "%s de %d" % [MONTHS_PT[month - 1].capitalize(), year]


static func month_grid(year: int, month: int) -> Array:
	# 42 datas (6 semanas) começando na segunda-feira da semana do dia 1.
	var first := from_parts(year, month, 1)
	var start := add_days(first, -(weekday(first) - 1))
	var out: Array = []
	for i in 42:
		out.append(add_days(start, i))
	return out


static func days_range(start_date: String, end_date: String) -> Array:
	var out: Array = []
	var cursor := start_date
	var guard := 0
	while cursor <= end_date and guard < 400:
		out.append(cursor)
		cursor = add_days(cursor, 1)
		guard += 1
	return out


static func relative_label(date_str: String) -> String:
	var diff := days_between(today(), date_str)
	match diff:
		0:
			return "Hoje"
		1:
			return "Amanhã"
		-1:
			return "Ontem"
	return format_short(date_str)
