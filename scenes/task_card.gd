extends NeonPanel
## Cartão de ocorrência de tarefa. Reutilizado no painel Hoje e na visão Dia do calendário.

signal complete_requested(task_id: String, date: String)
signal undo_requested(task_id: String, date: String)
signal edit_requested(task_id: String)
signal delete_requested(task_id: String)
signal note_requested(task_id: String)

var _task: Dictionary = {}
var _date: String = ""
var _status: String = "pending"
var _record: Dictionary = {}
var _built: bool = false
var _animating: bool = false
var _complete_btn: Button
var _complete_action: String = "complete"


func _ready() -> void:
	pulse = false
	show_brackets = true
	bg_color = UiKit.PANEL
	bg_alpha = 0.88
	margin_px = 11
	chamfer = 10.0
	glow_strength = 0.55
	border_alpha = 0.55
	super._ready()
	_built = true
	_configure_and_build()


func setup(task: Dictionary, date_str: String, status: String, record: Dictionary = {}) -> void:
	_task = task.duplicate(true)
	_date = date_str
	_status = status
	_record = record.duplicate(true)
	_animating = false
	if _built:
		_configure_and_build()


func _difficulty_color() -> Color:
	return GameState.get_difficulty_color(str(_task.get("difficulty", "easy")))


func _recurrence_text() -> String:
	match str(_task.get("recurrence", "once")):
		"daily":
			return "Diária"
		"weekly":
			var names := ["seg", "ter", "qua", "qui", "sex", "sáb", "dom"]
			var parts: Array = []
			for w in _task.get("weekdays", []):
				var idx := int(w) - 1
				if idx >= 0 and idx < names.size():
					parts.append(names[idx])
			return "Semanal · " + ", ".join(parts) if not parts.is_empty() else "Semanal"
		"monthly":
			return "Mensal · dia %d" % int(_task.get("month_day", 1))
	return "Uma vez"


func _configure_and_build() -> void:
	if _task.is_empty():
		return
	UiKit.clear_children(self)
	var diff_color := _difficulty_color()
	var status_color := diff_color
	if _status == "done":
		status_color = UiKit.GREEN
	elif _status == "overdue":
		status_color = UiKit.MAGENTA
	accent = status_color
	bg_color = UiKit.PANEL
	bg_alpha = 0.88
	margin_px = 11
	chamfer = 10.0
	glow_strength = 0.55
	border_alpha = 0.55 if _status != "done" else 0.35
	queue_redraw()

	var done := _status == "done"
	var task_id := str(_task.get("id", ""))
	var xp_value := int(_task.get("xp", _record.get("xp", GameState.get_xp_for(str(_task.get("difficulty", "easy"))))))
	if done:
		xp_value = int(_record.get("xp", xp_value))

	var row := UiKit.make_hbox(12)
	add_child(row)

	# Bloco do emoji.
	var tile := PanelContainer.new()
	var tile_sb := StyleBoxFlat.new()
	tile_sb.bg_color = UiKit.alpha(diff_color, 0.11 if not done else 0.06)
	tile_sb.border_color = UiKit.alpha(diff_color, 0.6 if not done else 0.3)
	tile_sb.set_border_width_all(1)
	tile_sb.set_corner_radius_all(6)
	tile_sb.shadow_color = UiKit.alpha(diff_color, 0.25 if not done else 0.08)
	tile_sb.shadow_size = 6
	tile_sb.content_margin_left = 8.0
	tile_sb.content_margin_right = 8.0
	tile_sb.content_margin_top = 8.0
	tile_sb.content_margin_bottom = 8.0
	tile.add_theme_stylebox_override("panel", tile_sb)
	tile.custom_minimum_size = Vector2(46, 46)
	tile.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	tile.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var emoji_label := UiKit.make_emoji(str(_task.get("emoji", "✅")), 22)
	emoji_label.modulate.a = 1.0 if not done else 0.6
	tile.add_child(emoji_label)
	row.add_child(tile)

	# Conteúdo.
	var content := UiKit.make_vbox(4)
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(content)

	var title := UiKit.make_label(str(_task.get("title", "Tarefa")), 18, UiKit.MUTED if done else UiKit.TEXT, "heading_bold")
	title.clip_text = true
	title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	title.tooltip_text = str(_task.get("title", ""))
	title.mouse_filter = Control.MOUSE_FILTER_PASS
	content.add_child(title)

	var meta := UiKit.make_hbox(7)
	content.add_child(meta)
	var time_text := str(_task.get("time", "09:00"))
	if _status == "done" and not _record.is_empty():
		meta.add_child(UiKit.make_pill("✔ CONCLUÍDA", UiKit.GREEN, 11))
	else:
		meta.add_child(UiKit.make_pill(time_text, UiKit.alpha(diff_color, 0.9), 11))
	var rec_label := UiKit.make_label(_recurrence_text(), 12, UiKit.MUTED)
	rec_label.clip_text = true
	rec_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	meta.add_child(rec_label)
	var xp_pill := UiKit.make_pill(("+%d XP" % xp_value), UiKit.YELLOW if not done else UiKit.alpha(UiKit.YELLOW, 0.65), 11)
	meta.add_child(xp_pill)

	var desc_text := str(_task.get("description", "")).strip_edges()
	if not desc_text.is_empty():
		var desc := UiKit.make_label(desc_text, 13, UiKit.MUTED if not done else UiKit.DIM)
		desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc.max_lines_visible = 2
		desc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		content.add_child(desc)

	var status_row := UiKit.make_hbox(6)
	content.add_child(status_row)
	match _status:
		"done":
			var done_text := "Missão cumprida"
			if not _record.is_empty():
				done_text = "Concluída em %s · +%d XP" % [DateUtil.format_short(str(_record.get("date", _date))), xp_value]
			var ok_label := UiKit.make_label(done_text, 11, UiKit.alpha(UiKit.GREEN, 0.85))
			status_row.add_child(ok_label)
		"overdue":
			status_row.add_child(UiKit.make_pill("ATRASADA", UiKit.MAGENTA, 11))
			status_row.add_child(UiKit.make_label("O horário passou", 11, UiKit.alpha(UiKit.MAGENTA, 0.8)))
		_:
			status_row.add_child(UiKit.make_pill("PENDENTE", UiKit.CYAN if GameState.data.settings.accent != "ciano" else UiKit.YELLOW, 11))
			status_row.add_child(UiKit.make_label("Aguardando conclusão", 11, UiKit.MUTED))

	# Coluna de ações.
	var actions := UiKit.make_vbox(6)
	actions.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(actions)

	_complete_btn = Button.new()
	_complete_btn.custom_minimum_size = Vector2(108, 38)
	_complete_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	if done:
		if GameState.can_undo(task_id, _date):
			_complete_action = "undo"
			_complete_btn.text = "DESFAZER"
			_complete_btn.theme_type_variation = "MiniButton"
			_complete_btn.tooltip_text = "Desfazer a conclusão e devolver o XP"
			_complete_btn.pressed.connect(_on_action_pressed)
			actions.add_child(_complete_btn)
		else:
			var finished := UiKit.make_label("✔ FEITA", 13, UiKit.alpha(UiKit.GREEN, 0.85), "heading_bold")
			finished.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			finished.custom_minimum_size = Vector2(108, 34)
			finished.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			actions.add_child(finished)
	else:
		_complete_action = "complete"
		_complete_btn.text = "CONCLUIR"
		_complete_btn.theme_type_variation = "CompleteButton"
		_complete_btn.tooltip_text = "Concluir e ganhar %d XP" % xp_value
		_complete_btn.pressed.connect(_on_action_pressed)
		actions.add_child(_complete_btn)

	var icons := UiKit.make_hbox(4)
	icons.alignment = BoxContainer.ALIGNMENT_CENTER
	actions.add_child(icons)
	var note_btn := UiKit.make_icon_button("📝", "Abrir anotação desta tarefa")
	note_btn.pressed.connect(func() -> void: note_requested.emit(task_id))
	icons.add_child(note_btn)
	var edit_btn := UiKit.make_icon_button("✎", "Editar tarefa")
	edit_btn.pressed.connect(func() -> void: edit_requested.emit(task_id))
	icons.add_child(edit_btn)
	var del_btn := UiKit.make_icon_button("🗑", "Excluir tarefa")
	del_btn.pressed.connect(func() -> void: delete_requested.emit(task_id))
	icons.add_child(del_btn)


func _on_action_pressed() -> void:
	if _animating:
		return
	var task_id := str(_task.get("id", ""))
	if _complete_action == "undo":
		undo_requested.emit(task_id, _date)
		return
	_animating = true
	if _complete_btn != null:
		_complete_btn.disabled = true
		_complete_btn.text = "✔ FEITO!"
	# Pisca em verde neon antes de avisar a cena principal.
	flash_success()
	var tw := create_tween()
	tw.tween_interval(0.28)
	tw.tween_callback(func() -> void: complete_requested.emit(task_id, _date))
