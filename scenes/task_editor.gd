extends Control
## Janela de criação e edição de tarefas (recorrência, dificuldade, emoji, data e horário).

signal saved(task_id: String, is_new: bool)
signal closed

const EMOJI_PICKER_SCENE = preload("res://scenes/emoji_picker.tscn")
const DIFF_ORDER := ["easy", "medium", "hard"]
const REC_ORDER := ["once", "daily", "weekly", "monthly"]

var _panel: NeonPanel
var _title_heading: Label
var _subtitle_label: Label
var _emoji_preview: Label
var _emoji_btn: Button
var _title_edit: LineEdit
var _desc_edit: LineEdit
var _date_edit: LineEdit
var _hour_spin: SpinBox
var _minute_spin: SpinBox
var _month_spin: SpinBox
var _save_btn: Button
var _error_label: Label
var _weekly_row: HBoxContainer
var _monthly_row: HBoxContainer
var _diff_group: ButtonGroup
var _rec_group: ButtonGroup
var _diff_buttons: Dictionary = {}
var _rec_buttons: Dictionary = {}
var _weekday_buttons: Dictionary = {}
var _emoji_picker: PopupPanel

var _selected_emoji: String = "✅"
var _selected_difficulty: String = "easy"
var _selected_recurrence: String = "once"
var _selected_weekdays: Array = []
var _editing_id: String = ""
var _is_open: bool = false
var _tween: Tween


func _ready() -> void:
	visible = false
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	z_index = 80
	_build()
	_emoji_picker = EMOJI_PICKER_SCENE.instantiate()
	add_child(_emoji_picker)
	_emoji_picker.emoji_selected.connect(_on_emoji_selected)


func is_open() -> bool:
	return _is_open


func _build() -> void:
	var dim := ColorRect.new()
	dim.color = Color(0.008, 0.012, 0.04, 0.8)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	dim.gui_input.connect(_on_dim_input)
	add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)

	_panel = NeonPanel.new()
	_panel.custom_minimum_size = Vector2(680, 0)
	_panel.margin_px = 22
	_panel.chamfer = 20.0
	_panel.pulse = true
	_panel.glow_strength = 1.2
	_panel.bg_alpha = 0.97
	_panel.bg_color = Color(0.035, 0.058, 0.125)
	_panel.accent = UiKit.accent()
	_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	center.add_child(_panel)

	var box := UiKit.make_vbox(9)
	_panel.add_child(box)

	# Cabeçalho
	var header := UiKit.make_hbox(14)
	box.add_child(header)
	var preview_frame := PanelContainer.new()
	preview_frame.custom_minimum_size = Vector2(56, 56)
	var pf_sb := StyleBoxFlat.new()
	pf_sb.bg_color = UiKit.alpha(UiKit.accent(), 0.1)
	pf_sb.border_color = UiKit.alpha(UiKit.accent(), 0.75)
	pf_sb.set_border_width_all(1)
	pf_sb.set_corner_radius_all(8)
	pf_sb.shadow_color = UiKit.alpha(UiKit.accent(), 0.35)
	pf_sb.shadow_size = 8
	preview_frame.add_theme_stylebox_override("panel", pf_sb)
	preview_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_emoji_preview = UiKit.make_emoji("✅", 28)
	preview_frame.add_child(_emoji_preview)
	header.add_child(preview_frame)
	var heading_box := UiKit.make_vbox(1)
	heading_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(heading_box)
	_title_heading = UiKit.make_glow_label("NOVA TAREFA", 23, UiKit.TEXT, "title")
	heading_box.add_child(_title_heading)
	_subtitle_label = UiKit.make_label("", 12, UiKit.MUTED)
	heading_box.add_child(_subtitle_label)
	var close_btn := UiKit.make_icon_button("✕", "Fechar (Esc)")
	close_btn.custom_minimum_size = Vector2(34, 34)
	close_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	close_btn.pressed.connect(func() -> void: _close(true))
	header.add_child(close_btn)

	box.add_child(UiKit.make_divider(UiKit.alpha(UiKit.accent(), 0.28)))

	# Título
	box.add_child(_field_label("TÍTULO *"))
	_title_edit = LineEdit.new()
	_title_edit.placeholder_text = "Ex.: Treinar por 30 minutos"
	_title_edit.max_length = 80
	_title_edit.custom_minimum_size.y = 38
	box.add_child(_title_edit)

	# Descrição
	box.add_child(_field_label("DESCRIÇÃO CURTA"))
	_desc_edit = LineEdit.new()
	_desc_edit.placeholder_text = "Uma frase para lembrar do propósito (opcional)"
	_desc_edit.max_length = 240
	_desc_edit.custom_minimum_size.y = 38
	box.add_child(_desc_edit)

	# Emoji + dificuldade
	var row_mid := UiKit.make_hbox(12)
	box.add_child(row_mid)
	var emoji_col := UiKit.make_vbox(4)
	row_mid.add_child(emoji_col)
	emoji_col.add_child(_field_label("EMOJI"))
	_emoji_btn = UiKit.make_button("✅  Escolher", "GhostButton")
	_emoji_btn.custom_minimum_size = Vector2(150, 36)
	_emoji_btn.pressed.connect(func() -> void: _emoji_picker.open(_selected_emoji))
	emoji_col.add_child(_emoji_btn)

	var diff_col := UiKit.make_vbox(4)
	diff_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row_mid.add_child(diff_col)
	diff_col.add_child(_field_label("DIFICULDADE E RECOMPENSA"))
	var diff_row := UiKit.make_hbox(6)
	diff_col.add_child(diff_row)
	_diff_group = ButtonGroup.new()
	for diff in DIFF_ORDER:
		var chip := UiKit.make_button("", "ChipButton")
		chip.toggle_mode = true
		chip.button_group = _diff_group
		chip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		chip.custom_minimum_size.y = 36
		chip.set_meta("value", diff)
		_diff_buttons[diff] = chip
		diff_row.add_child(chip)
	_diff_group.pressed.connect(_on_diff_pressed)

	# Data + horário
	var row_dt := UiKit.make_hbox(12)
	box.add_child(row_dt)
	var date_col := UiKit.make_vbox(4)
	date_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row_dt.add_child(date_col)
	date_col.add_child(_field_label("DATA DE INÍCIO"))
	var date_row := UiKit.make_hbox(6)
	date_col.add_child(date_row)
	_date_edit = LineEdit.new()
	_date_edit.placeholder_text = "AAAA-MM-DD"
	_date_edit.max_length = 10
	_date_edit.custom_minimum_size.y = 36
	_date_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	date_row.add_child(_date_edit)
	var today_btn := UiKit.make_button("Hoje", "MiniButton")
	today_btn.tooltip_text = "Usar a data de hoje"
	today_btn.custom_minimum_size.y = 36
	today_btn.pressed.connect(func() -> void: _date_edit.text = DateUtil.today())
	date_row.add_child(today_btn)
	var tomorrow_btn := UiKit.make_button("Amanhã", "MiniButton")
	tomorrow_btn.tooltip_text = "Usar a data de amanhã"
	tomorrow_btn.custom_minimum_size.y = 36
	tomorrow_btn.pressed.connect(func() -> void: _date_edit.text = DateUtil.add_days(DateUtil.today(), 1))
	date_row.add_child(tomorrow_btn)

	var time_col := UiKit.make_vbox(4)
	row_dt.add_child(time_col)
	time_col.add_child(_field_label("HORÁRIO"))
	var time_row := UiKit.make_hbox(5)
	time_col.add_child(time_row)
	_hour_spin = _make_spin(0, 23, 9)
	time_row.add_child(_hour_spin)
	var colon := UiKit.make_label(":", 20, UiKit.TEXT, "title")
	colon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	time_row.add_child(colon)
	_minute_spin = _make_spin(0, 59, 0)
	time_row.add_child(_minute_spin)

	# Recorrência
	box.add_child(_field_label("RECORRÊNCIA"))
	var rec_row := UiKit.make_hbox(6)
	box.add_child(rec_row)
	_rec_group = ButtonGroup.new()
	for rec in REC_ORDER:
		var chip := UiKit.make_button(str(GameState.RECURRENCE_NAMES[rec]).to_upper(), "ChipButton")
		chip.toggle_mode = true
		chip.button_group = _rec_group
		chip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		chip.custom_minimum_size.y = 34
		chip.set_meta("value", rec)
		_rec_buttons[rec] = chip
		rec_row.add_child(chip)
	_rec_group.pressed.connect(_on_rec_pressed)

	_weekly_row = UiKit.make_hbox(5)
	box.add_child(_weekly_row)
	var days_label := UiKit.make_label("DIAS DA SEMANA", 12, UiKit.MUTED, "heading_bold")
	days_label.custom_minimum_size.x = 132
	_weekly_row.add_child(days_label)
	for i in 7:
		var day := i + 1
		var chip := UiKit.make_button(DateUtil.WEEKDAYS_LETTERS[i], "ChipButton")
		chip.toggle_mode = true
		chip.custom_minimum_size = Vector2(40, 32)
		chip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		chip.tooltip_text = DateUtil.WEEKDAYS_PT[(i + 1) % 7].capitalize()
		chip.toggled.connect(_on_weekday_toggled.bind(day))
		_weekday_buttons[day] = chip
		_weekly_row.add_child(chip)

	_monthly_row = UiKit.make_hbox(8)
	box.add_child(_monthly_row)
	var month_label := UiKit.make_label("DIA DO MÊS", 12, UiKit.MUTED, "heading_bold")
	month_label.custom_minimum_size.x = 132
	_monthly_row.add_child(month_label)
	_month_spin = _make_spin(1, 31, 1)
	_month_spin.custom_minimum_size.x = 74
	_monthly_row.add_child(_month_spin)
	var month_hint := UiKit.make_label("Se o mês não tiver esse dia, a tarefa cai no último dia do mês.", 12, UiKit.DIM)
	month_hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	month_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_monthly_row.add_child(month_hint)

	_error_label = UiKit.make_wrapped_label("", 13, UiKit.DANGER, "body_medium")
	_error_label.visible = false
	box.add_child(_error_label)

	# Rodapé
	var footer := UiKit.make_hbox(10)
	box.add_child(footer)
	footer.add_child(UiKit.make_spacer())
	var cancel_btn := UiKit.make_button("CANCELAR", "GhostButton")
	cancel_btn.custom_minimum_size = Vector2(120, 42)
	cancel_btn.pressed.connect(func() -> void: _close(true))
	footer.add_child(cancel_btn)
	_save_btn = UiKit.make_button("CRIAR TAREFA", "PrimaryButton")
	_save_btn.custom_minimum_size = Vector2(200, 42)
	_save_btn.pressed.connect(_on_save_pressed)
	footer.add_child(_save_btn)


func _field_label(text: String) -> Label:
	return UiKit.make_section(text, UiKit.MUTED, 12)


func _make_spin(min_v: int, max_v: int, value_v: int) -> SpinBox:
	var spin := SpinBox.new()
	spin.min_value = min_v
	spin.max_value = max_v
	spin.step = 1
	spin.value = value_v
	spin.rounded = true
	spin.custom_minimum_size = Vector2(74, 36)
	spin.get_line_edit().alignment = HORIZONTAL_ALIGNMENT_CENTER
	spin.get_line_edit().select_all_on_focus = true
	return spin


# ---------------------------------------------------------------------------
# Abertura e preenchimento
# ---------------------------------------------------------------------------

func open_new(preset_date: String = "", preset_time: String = "") -> void:
	_editing_id = ""
	_title_heading.text = "NOVA TAREFA"
	_subtitle_label.text = "Defina a missão, o horário e a recompensa em XP."
	_save_btn.text = "CRIAR TAREFA"
	_error_label.visible = false

	var start_date := preset_date if DateUtil.is_valid(preset_date) else DateUtil.today()
	_title_edit.text = ""
	_desc_edit.text = ""
	_date_edit.text = start_date
	var start_time := preset_time if DateUtil.is_valid_time(preset_time) else _default_time(start_date)
	_set_time(start_time)
	_selected_emoji = "✅"
	_selected_difficulty = "easy"
	_selected_recurrence = "once"
	_selected_weekdays = [DateUtil.weekday(start_date)]
	_month_spin.value = DateUtil.day_of_month(start_date)
	_apply_selection()
	_show_overlay()


func open_task(task_id: String) -> void:
	var task := GameState.get_task(task_id)
	if task.is_empty():
		return
	_editing_id = task_id
	_title_heading.text = "EDITAR TAREFA"
	_subtitle_label.text = "Ajuste os detalhes da missão. O XP já ganho não muda."
	_save_btn.text = "SALVAR ALTERAÇÕES"
	_error_label.visible = false

	_title_edit.text = str(task.title)
	_desc_edit.text = str(task.description)
	_date_edit.text = str(task.start_date)
	_set_time(str(task.time))
	_selected_emoji = str(task.emoji)
	_selected_difficulty = str(task.difficulty)
	_selected_recurrence = str(task.recurrence)
	_selected_weekdays = []
	for w in task.weekdays:
		_selected_weekdays.append(int(w))
	_month_spin.value = int(task.month_day)
	_apply_selection()
	_show_overlay()


func _default_time(date_str: String) -> String:
	if date_str == DateUtil.today():
		var now := DateUtil.now_hm().split(":")
		var hour := int(now[0]) + 1
		if hour <= 23:
			return "%02d:00" % hour
	return "09:00"


func _set_time(time_str: String) -> void:
	var parts := DateUtil.normalize_time(time_str).split(":")
	_hour_spin.value = int(parts[0])
	_minute_spin.value = int(parts[1])


func _sync_xp_labels() -> void:
	for diff in DIFF_ORDER:
		var chip: Button = _diff_buttons[diff]
		chip.text = "%s · %d XP" % [GameState.get_difficulty_name(diff), GameState.get_xp_for(diff)]


func _apply_selection() -> void:
	_sync_xp_labels()
	_emoji_preview.text = _selected_emoji
	_emoji_btn.text = "%s  Trocar" % _selected_emoji
	for diff in DIFF_ORDER:
		(_diff_buttons[diff] as Button).set_pressed_no_signal(diff == _selected_difficulty)
	for rec in REC_ORDER:
		(_rec_buttons[rec] as Button).set_pressed_no_signal(rec == _selected_recurrence)
	for day in _weekday_buttons.keys():
		(_weekday_buttons[day] as Button).set_pressed_no_signal(_selected_weekdays.has(int(day)))
	_weekly_row.visible = _selected_recurrence == "weekly"
	_monthly_row.visible = _selected_recurrence == "monthly"


func _show_overlay() -> void:
	_is_open = true
	visible = true
	modulate.a = 0.0
	_panel.scale = Vector2(0.9, 0.9)
	await get_tree().process_frame
	if not _is_open:
		return
	_panel.pivot_offset = _panel.size * 0.5
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = create_tween().set_parallel(true)
	_tween.tween_property(self, "modulate:a", 1.0, 0.18)
	_tween.tween_property(_panel, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_title_edit.grab_focus.call_deferred()


func _close(notify: bool) -> void:
	if not _is_open:
		return
	_is_open = false
	if _emoji_picker.visible:
		_emoji_picker.hide()
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = create_tween().set_parallel(true)
	_tween.tween_property(self, "modulate:a", 0.0, 0.14)
	_tween.tween_property(_panel, "scale", Vector2(0.94, 0.94), 0.14)
	_tween.chain().tween_callback(func() -> void:
		if not _is_open:
			visible = false
	)
	if notify:
		closed.emit()


# ---------------------------------------------------------------------------
# Interação
# ---------------------------------------------------------------------------

func _on_diff_pressed(button: BaseButton) -> void:
	_selected_difficulty = str(button.get_meta("value"))


func _on_rec_pressed(button: BaseButton) -> void:
	_selected_recurrence = str(button.get_meta("value"))
	_weekly_row.visible = _selected_recurrence == "weekly"
	_monthly_row.visible = _selected_recurrence == "monthly"


func _on_weekday_toggled(toggled_on: bool, day: int) -> void:
	if toggled_on:
		if not _selected_weekdays.has(day):
			_selected_weekdays.append(day)
	else:
		_selected_weekdays.erase(day)


func _on_emoji_selected(emoji: String) -> void:
	_selected_emoji = emoji
	_emoji_preview.text = emoji
	_emoji_btn.text = "%s  Trocar" % emoji


func _on_save_pressed() -> void:
	var title := _title_edit.text.strip_edges()
	if title.is_empty():
		_show_error("Dê um nome para a tarefa.")
		_title_edit.grab_focus()
		return
	var date_str := _date_edit.text.strip_edges()
	if not DateUtil.is_valid(date_str):
		_show_error("Data inválida. Use o formato AAAA-MM-DD (ex.: %s)." % DateUtil.today())
		_date_edit.grab_focus()
		return
	if _selected_recurrence == "weekly" and _selected_weekdays.is_empty():
		_show_error("Escolha pelo menos um dia da semana para a recorrência semanal.")
		return
	var fields := {
		"title": title,
		"description": _desc_edit.text.strip_edges(),
		"emoji": _selected_emoji,
		"difficulty": _selected_difficulty,
		"start_date": date_str,
		"time": "%02d:%02d" % [int(_hour_spin.value), int(_minute_spin.value)],
		"recurrence": _selected_recurrence,
		"weekdays": _selected_weekdays.duplicate(),
		"month_day": int(_month_spin.value)
	}
	var task_id := _editing_id
	var is_new := task_id.is_empty()
	if is_new:
		var created := GameState.add_task(fields)
		task_id = str(created.id)
	else:
		GameState.update_task(task_id, fields)
	_close(false)
	saved.emit(task_id, is_new)


func _show_error(message: String) -> void:
	_error_label.text = message
	_error_label.visible = true
	Sfx.play("error")
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_panel.scale = Vector2(0.985, 0.985)
	_tween = create_tween()
	_tween.tween_property(_panel, "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _on_dim_input(event: InputEvent) -> void:
	if _is_open and event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_close(true)


func _input(event: InputEvent) -> void:
	if not _is_open:
		return
	if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		_close(true)
