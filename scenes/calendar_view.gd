extends NeonPanel
## Calendário com visões Dia, Semana e Mês, navegação, seleção de dia e painel de detalhes.

signal new_task_requested(date: String)
signal complete_requested(task_id: String, date: String)
signal undo_requested(task_id: String, date: String)
signal edit_requested(task_id: String)
signal delete_requested(task_id: String)
signal open_notes_requested(date: String)
signal note_requested(task_id: String)

const TASK_CARD_SCENE = preload("res://scenes/task_card.tscn")
const WEEK_HEADERS := ["SEG", "TER", "QUA", "QUI", "SEX", "SÁB", "DOM"]
const MODE_ORDER := ["day", "week", "month"]
const MODE_LABELS := {"day": "DIA", "week": "SEMANA", "month": "MÊS"}

var _mode: String = "month"
var _selected_date: String = ""
var _dirty: bool = true

var _range_label: Label
var _mode_buttons: Dictionary = {}
var _mode_group: ButtonGroup
var _prev_btn: Button
var _next_btn: Button
var _today_btn: Button
var _view_scroll: ScrollContainer
var _view_box: VBoxContainer
var _detail_panel: NeonPanel
var _detail_title: Label
var _detail_sub: Label
var _detail_progress: ProgressBar
var _detail_list: VBoxContainer
var _detail_scroll: ScrollContainer
var _add_btn: Button
var _open_day_btn: Button
var _note_btn: Button


func _ready() -> void:
	_selected_date = DateUtil.today()
	custom_minimum_size = Vector2(480, 0)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	margin_px = 16
	chamfer = 18.0
	bg_alpha = 0.9
	glow_strength = 0.9
	pulse = false
	accent = UiKit.accent()
	super._ready()
	_build()
	GameState.tasks_changed.connect(_on_data_changed)
	GameState.completions_changed.connect(_on_data_changed)
	GameState.clock_tick.connect(_on_data_changed)
	GameState.theme_changed.connect(_on_theme_changed)
	_update_mode_chips()
	_rebuild()


func _build() -> void:
	var box := UiKit.make_vbox(10)
	add_child(box)

	# Barra de ferramentas
	var toolbar := UiKit.make_hbox(8)
	box.add_child(toolbar)
	_mode_group = ButtonGroup.new()
	for mode in MODE_ORDER:
		var chip := UiKit.make_button(str(MODE_LABELS[mode]), "ChipButton")
		chip.toggle_mode = true
		chip.button_group = _mode_group
		chip.custom_minimum_size = Vector2(64, 32)
		chip.set_meta("value", mode)
		chip.tooltip_text = "Ver por %s" % str(MODE_LABELS[mode]).to_lower()
		_mode_buttons[mode] = chip
		toolbar.add_child(chip)
	_mode_group.pressed.connect(_on_mode_pressed)

	_range_label = UiKit.make_glow_label("", 19, UiKit.TEXT, "title")
	_range_label.custom_minimum_size = Vector2(40, 0)
	_range_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_range_label.clip_text = true
	_range_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_range_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toolbar.add_child(_range_label)

	_prev_btn = UiKit.make_icon_button("◀", "Anterior")
	_prev_btn.custom_minimum_size = Vector2(32, 32)
	_prev_btn.pressed.connect(func() -> void: _navigate(-1))
	toolbar.add_child(_prev_btn)
	_today_btn = UiKit.make_button("HOJE", "MiniButton")
	_today_btn.custom_minimum_size = Vector2(54, 32)
	_today_btn.tooltip_text = "Ir para hoje"
	_today_btn.pressed.connect(_on_today_pressed)
	toolbar.add_child(_today_btn)
	_next_btn = UiKit.make_icon_button("▶", "Próximo")
	_next_btn.custom_minimum_size = Vector2(32, 32)
	_next_btn.pressed.connect(func() -> void: _navigate(1))
	toolbar.add_child(_next_btn)

	box.add_child(UiKit.make_divider(UiKit.alpha(UiKit.accent(), 0.25)))

	# Corpo: visão + detalhes do dia
	var body := UiKit.make_hbox(12)
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(body)

	_view_scroll = ScrollContainer.new()
	_view_scroll.custom_minimum_size = Vector2(0, 0)
	_view_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_view_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_view_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_view_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	body.add_child(_view_scroll)

	var view_margin := UiKit.make_margin(2, 2, 6, 2)
	view_margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_view_scroll.add_child(view_margin)
	_view_box = UiKit.make_vbox(6)
	_view_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	view_margin.add_child(_view_box)

	# Painel de detalhes
	_detail_panel = NeonPanel.new()
	_detail_panel.custom_minimum_size = Vector2(256, 0)
	_detail_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_detail_panel.margin_px = 12
	_detail_panel.chamfer = 11.0
	_detail_panel.glow_strength = 0.55
	_detail_panel.bg_color = Color(0.04, 0.06, 0.14)
	_detail_panel.bg_alpha = 0.92
	_detail_panel.accent = UiKit.accent2()
	body.add_child(_detail_panel)

	var detail_box := UiKit.make_vbox(6)
	_detail_panel.add_child(detail_box)

	_detail_title = UiKit.make_label("", 15, UiKit.TEXT, "title")
	_detail_title.clip_text = true
	_detail_title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	detail_box.add_child(_detail_title)
	_detail_sub = UiKit.make_label("", 12, UiKit.MUTED)
	_detail_sub.clip_text = true
	_detail_sub.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	detail_box.add_child(_detail_sub)

	_detail_progress = ProgressBar.new()
	_detail_progress.show_percentage = false
	_detail_progress.custom_minimum_size = Vector2(0, 6)
	_detail_progress.max_value = 1
	_detail_box_add(detail_box, _detail_progress)

	var actions := UiKit.make_hbox(6)
	detail_box.add_child(actions)
	_add_btn = UiKit.make_button("＋ TAREFA", "MiniButton")
	_add_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_add_btn.custom_minimum_size.y = 32
	_add_btn.tooltip_text = "Criar tarefa neste dia"
	_add_btn.pressed.connect(func() -> void: new_task_requested.emit(_selected_date))
	actions.add_child(_add_btn)
	_open_day_btn = UiKit.make_button("DIA", "MiniButton")
	_open_day_btn.custom_minimum_size = Vector2(44, 32)
	_open_day_btn.tooltip_text = "Abrir a visão do dia"
	_open_day_btn.pressed.connect(func() -> void:
		_mode = "day"
		_update_mode_chips()
		_rebuild()
	)
	actions.add_child(_open_day_btn)
	_note_btn = UiKit.make_icon_button("📝", "Anotações deste dia")
	_note_btn.custom_minimum_size = Vector2(32, 32)
	_note_btn.pressed.connect(func() -> void: open_notes_requested.emit(_selected_date))
	actions.add_child(_note_btn)

	detail_box.add_child(UiKit.make_divider(UiKit.alpha(UiKit.accent2(), 0.3)))

	_detail_scroll = ScrollContainer.new()
	_detail_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_detail_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_detail_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	detail_box.add_child(_detail_scroll)
	_detail_list = UiKit.make_vbox(6)
	_detail_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_detail_scroll.add_child(_detail_list)


func _detail_box_add(box: VBoxContainer, node: Control) -> void:
	box.add_child(node)


# ---------------------------------------------------------------------------
# Navegação e estado
# ---------------------------------------------------------------------------

func _on_data_changed() -> void:
	if is_visible_in_tree():
		_dirty = false
		_rebuild()
	else:
		_dirty = true


func _on_theme_changed() -> void:
	accent = UiKit.accent()
	_detail_panel.accent = UiKit.accent2()
	_detail_panel.queue_redraw()
	queue_redraw()
	if is_visible_in_tree():
		_rebuild()


func refresh() -> void:
	_dirty = false
	_rebuild()


func _on_mode_pressed(button: BaseButton) -> void:
	_mode = str(button.get_meta("value"))
	_rebuild()


func _update_mode_chips() -> void:
	for mode in MODE_ORDER:
		(_mode_buttons[mode] as Button).set_pressed_no_signal(mode == _mode)


func _navigate(direction: int) -> void:
	match _mode:
		"day":
			_selected_date = DateUtil.add_days(_selected_date, direction)
		"week":
			_selected_date = DateUtil.add_days(_selected_date, 7 * direction)
		"month":
			_selected_date = DateUtil.add_months(_selected_date, direction)
	_rebuild()


func _on_today_pressed() -> void:
	_selected_date = DateUtil.today()
	_rebuild()


func _on_day_selected(date: String) -> void:
	if _selected_date == date:
		return
	_selected_date = date
	_rebuild()


func _on_cell_gui_input(event: InputEvent, date: String) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT and event.double_click:
		_selected_date = date
		_mode = "day"
		_update_mode_chips()
		_rebuild()


func _rebuild() -> void:
	if _view_box == null or not is_inside_tree():
		return
	_update_mode_chips()
	_update_range_label()
	UiKit.clear_children(_view_box)
	match _mode:
		"day":
			_build_day_view()
		"week":
			_build_week_view()
		_:
			_build_month_view()
	_build_detail_panel()
	_view_scroll.scroll_vertical = 0
	_detail_scroll.scroll_vertical = 0


func _update_range_label() -> void:
	match _mode:
		"day":
			var text := DateUtil.format_long(_selected_date)
			_range_label.text = text.substr(0, 1).to_upper() + text.substr(1)
		"week":
			var start := DateUtil.start_of_week(_selected_date)
			var finish := DateUtil.add_days(start, 6)
			if DateUtil.month_of(start) == DateUtil.month_of(finish) and DateUtil.year_of(start) == DateUtil.year_of(finish):
				_range_label.text = "%d – %d de %s de %d" % [
					DateUtil.day_of_month(start), DateUtil.day_of_month(finish),
					DateUtil.MONTHS_PT[DateUtil.month_of(start) - 1], DateUtil.year_of(start)
				]
			else:
				_range_label.text = "%s – %s de %d" % [
					DateUtil.format_short(start), DateUtil.format_short(finish), DateUtil.year_of(finish)
				]
		_:
			_range_label.text = DateUtil.month_title(DateUtil.year_of(_selected_date), DateUtil.month_of(_selected_date))


# ---------------------------------------------------------------------------
# Visão Mês
# ---------------------------------------------------------------------------

func _build_month_view() -> void:
	var year := DateUtil.year_of(_selected_date)
	var month := DateUtil.month_of(_selected_date)
	var today := DateUtil.today()

	var header := UiKit.make_hbox(5)
	_view_box.add_child(header)
	for name_text in WEEK_HEADERS:
		var label := UiKit.make_section(name_text, UiKit.MUTED, 11)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		header.add_child(label)

	var grid := GridContainer.new()
	grid.columns = 7
	grid.add_theme_constant_override("h_separation", 5)
	grid.add_theme_constant_override("v_separation", 5)
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_view_box.add_child(grid)

	for date_str in DateUtil.month_grid(year, month):
		var occ := GameState.get_occurrences_for_date(date_str)
		var cell := _make_month_cell(date_str, occ, DateUtil.month_of(date_str) == month, date_str == today, date_str == _selected_date)
		grid.add_child(cell)


func _make_month_cell(date_str: String, occ: Array, current_month: bool, is_today: bool, is_selected: bool) -> Button:
	var ac := UiKit.accent()
	var total := occ.size()
	var done := 0
	var overdue := 0
	for item in occ:
		if str(item.status) == "done":
			done += 1
		elif str(item.status) == "overdue":
			overdue += 1

	var base := Color(0.035, 0.06, 0.13, 0.92) if current_month else Color(0.02, 0.032, 0.07, 0.6)
	if current_month:
		base = base.lerp(ac, 0.035 + min(total, 4) * 0.028)
		if overdue > 0:
			base = base.lerp(UiKit.MAGENTA, 0.07)
	if is_selected:
		base = base.lerp(ac, 0.14)
	var border := UiKit.alpha(UiKit.BORDER, 0.8)
	var border_w := 1
	var shadow := Color(0, 0, 0, 0)
	if is_selected:
		border = ac
		border_w = 2
		shadow = UiKit.alpha(ac, 0.35)
	elif is_today:
		border = UiKit.GREEN
		border_w = 2
		shadow = UiKit.alpha(UiKit.GREEN, 0.28)
	elif overdue > 0:
		border = UiKit.alpha(UiKit.MAGENTA, 0.8)

	var btn := Button.new()
	btn.focus_mode = Control.FOCUS_NONE
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn.custom_minimum_size = Vector2(0, 73)
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn.add_theme_stylebox_override("normal", UiKit.make_sb(base, border, border_w, 4, shadow, 7 if border_w > 1 else 0, 0.0, 0.0))
	btn.add_theme_stylebox_override("hover", UiKit.make_sb(base.lerp(ac, 0.1).lightened(0.04), ac, 2, 4, UiKit.alpha(ac, 0.32), 8, 0.0, 0.0))
	btn.add_theme_stylebox_override("pressed", UiKit.make_sb(base.lerp(ac, 0.2), ac, 2, 4, UiKit.alpha(ac, 0.25), 6, 0.0, 0.0))
	btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	btn.tooltip_text = "%s\n%d tarefa(s) · %d concluída(s)%s" % [
		DateUtil.format_long(date_str), total, done, ("\n%d atrasada(s)" % overdue) if overdue > 0 else ""
	]
	btn.pressed.connect(_on_day_selected.bind(date_str))
	btn.gui_input.connect(_on_cell_gui_input.bind(date_str))

	var content := MarginContainer.new()
	content.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	content.add_theme_constant_override("margin_left", 5)
	content.add_theme_constant_override("margin_right", 5)
	content.add_theme_constant_override("margin_top", 4)
	content.add_theme_constant_override("margin_bottom", 4)
	btn.add_child(content)

	var vbox := UiKit.make_vbox(1)
	content.add_child(vbox)

	var top := UiKit.make_hbox(2)
	vbox.add_child(top)
	var day_color := UiKit.TEXT
	if is_today:
		day_color = UiKit.GREEN
	elif is_selected:
		day_color = Color.WHITE
	elif not current_month:
		day_color = UiKit.DIM
	var day_label := UiKit.make_label(str(DateUtil.day_of_month(date_str)), 15, day_color, "heading_bold")
	top.add_child(day_label)
	top.add_child(UiKit.make_spacer())
	var right_text := ""
	var right_color := UiKit.MUTED
	if is_today:
		right_text = "HOJE"
		right_color = UiKit.GREEN
	elif total > 0:
		right_text = "%d/%d" % [done, total]
	var right_label := UiKit.make_label(right_text, 9, right_color, "heading_bold")
	right_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(right_label)

	var markers := UiKit.make_hbox(1)
	vbox.add_child(markers)
	for i in min(total, 4):
		var item: Dictionary = occ[i]
		var diff_color := GameState.get_difficulty_color(str(item.task.difficulty))
		var dot_color := diff_color
		if str(item.status) == "done":
			dot_color = UiKit.alpha(diff_color, 0.35)
		elif str(item.status) == "overdue":
			dot_color = UiKit.MAGENTA
		var dot := UiKit.make_label("●", 8, dot_color, "body")
		dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		markers.add_child(dot)
	if total > 4:
		markers.add_child(UiKit.make_label("+%d" % (total - 4), 8, UiKit.MUTED, "body_bold"))
	markers.add_child(UiKit.make_spacer())
	if overdue > 0:
		markers.add_child(UiKit.make_label("!", 9, UiKit.MAGENTA, "body_bold"))

	vbox.add_child(UiKit.make_spacer(false, true))
	var emoji_row := UiKit.make_hbox(1)
	vbox.add_child(emoji_row)
	for i in min(total, 3):
		var item_e: Dictionary = occ[i]
		var e_label := UiKit.make_label(str(item_e.task.emoji), 11, UiKit.TEXT, "emoji")
		if str(item_e.status) == "done":
			e_label.modulate = Color(1, 1, 1, 0.45)
		emoji_row.add_child(e_label)

	if not current_month:
		content.modulate = Color(1, 1, 1, 0.62)
	_ignore_tree(content)
	return btn


func _ignore_tree(node: Node) -> void:
	for child in node.get_children():
		if child is Control:
			(child as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
		_ignore_tree(child)


# ---------------------------------------------------------------------------
# Visão Semana
# ---------------------------------------------------------------------------

func _build_week_view() -> void:
	var today := DateUtil.today()
	var week_start := DateUtil.start_of_week(_selected_date)
	var days := DateUtil.days_range(week_start, DateUtil.add_days(week_start, 6))

	var cols := UiKit.make_hbox(5)
	cols.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cols.custom_minimum_size = Vector2(0, 470)
	_view_box.add_child(cols)

	for i in days.size():
		var date_str: String = days[i]
		var occ := GameState.get_occurrences_for_date(date_str)
		var is_today := date_str == today
		var is_selected := date_str == _selected_date
		var overdue := 0
		for item in occ:
			if str(item.status) == "overdue":
				overdue += 1

		var col_border := UiKit.alpha(UiKit.BORDER, 0.85)
		var col_bg := Color(0.028, 0.048, 0.105, 0.86)
		var col_shadow := Color(0, 0, 0, 0)
		if is_selected:
			col_border = UiKit.accent()
			col_bg = col_bg.lerp(UiKit.accent(), 0.07)
			col_shadow = UiKit.alpha(UiKit.accent(), 0.28)
		elif is_today:
			col_border = UiKit.GREEN
			col_shadow = UiKit.alpha(UiKit.GREEN, 0.22)
		elif overdue > 0:
			col_border = UiKit.alpha(UiKit.MAGENTA, 0.8)

		var col := PanelContainer.new()
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col.size_flags_vertical = Control.SIZE_EXPAND_FILL
		col.add_theme_stylebox_override("panel", UiKit.make_sb(col_bg, col_border, 2 if (is_selected or is_today) else 1, 6, col_shadow, 8 if (is_selected or is_today) else 0, 5.0, 6.0))
		cols.add_child(col)

		var col_box := UiKit.make_vbox(5)
		col.add_child(col_box)

		# Cabeçalho do dia (clicável)
		var head := Button.new()
		head.text = "%s\n%d" % [WEEK_HEADERS[i], DateUtil.day_of_month(date_str)]
		head.tooltip_text = "%s\nClique para selecionar. Duplo clique abre a visão do dia." % DateUtil.format_long(date_str)
		head.focus_mode = Control.FOCUS_NONE
		head.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		head.custom_minimum_size = Vector2(0, 44)
		head.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var head_bg := Color(0.06, 0.1, 0.2, 0.9)
		var head_hover := UiKit.alpha(UiKit.accent(), 0.18)
		if is_selected:
			head_bg = UiKit.alpha(UiKit.accent(), 0.22)
		elif is_today:
			head_bg = UiKit.alpha(UiKit.GREEN, 0.12)
		head.add_theme_stylebox_override("normal", UiKit.make_sb(head_bg, UiKit.alpha(col_border, 0.7), 1, 4, Color(0, 0, 0, 0), 0, 4.0, 4.0))
		head.add_theme_stylebox_override("hover", UiKit.make_sb(head_hover, UiKit.accent(), 1, 4, Color(0, 0, 0, 0), 0, 4.0, 4.0))
		head.add_theme_stylebox_override("pressed", UiKit.make_sb(UiKit.alpha(UiKit.accent(), 0.3), UiKit.accent(), 1, 4, Color(0, 0, 0, 0), 0, 4.0, 4.0))
		head.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
		head.add_theme_font_override("font", UiKit.get_font("heading_bold"))
		head.add_theme_font_size_override("font_size", 14)
		head.add_theme_color_override("font_color", UiKit.GREEN if is_today else (Color.WHITE if is_selected else UiKit.TEXT))
		head.add_theme_color_override("font_hover_color", Color.WHITE)
		head.add_theme_color_override("font_pressed_color", Color.WHITE)
		head.pressed.connect(_on_day_selected.bind(date_str))
		head.gui_input.connect(_on_cell_gui_input.bind(date_str))
		col_box.add_child(head)

		if occ.is_empty():
			var none_label := UiKit.make_label("—", 14, UiKit.DIM, "heading")
			none_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			none_label.custom_minimum_size = Vector2(0, 30)
			col_box.add_child(none_label)
		else:
			for item in occ:
				col_box.add_child(_make_week_task_tile(item, date_str))


func _make_week_task_tile(item: Dictionary, date_str: String) -> Button:
	var task: Dictionary = item.task
	var status := str(item.status)
	var diff_color := GameState.get_difficulty_color(str(task.difficulty))
	var ac := UiKit.accent()
	var bg := Color(0.05, 0.085, 0.17, 0.92).lerp(diff_color, 0.12)
	var border := UiKit.alpha(diff_color, 0.5)
	var text_color := UiKit.TEXT
	var status_text := "Pendente"
	if status == "done":
		bg = Color(0.035, 0.095, 0.075, 0.9)
		border = UiKit.alpha(UiKit.GREEN, 0.55)
		text_color = UiKit.alpha(UiKit.GREEN, 0.85)
		status_text = "Concluída"
	elif status == "overdue":
		bg = bg.lerp(UiKit.MAGENTA, 0.16)
		border = UiKit.alpha(UiKit.MAGENTA, 0.8)
		text_color = UiKit.alpha(Color(1.0, 0.78, 0.88), 0.95)
		status_text = "Atrasada"

	var tile := Button.new()
	tile.text = "%s\n%s" % [str(task.emoji), str(task.time)]
	tile.tooltip_text = "%s · %s · %s (%s)" % [str(task.title), str(task.time), GameState.get_difficulty_name(str(task.difficulty)), status_text]
	tile.focus_mode = Control.FOCUS_NONE
	tile.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	tile.custom_minimum_size = Vector2(0, 42)
	tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tile.clip_text = true
	tile.add_theme_stylebox_override("normal", UiKit.make_sb(bg, border, 1, 4, Color(0, 0, 0, 0), 0, 3.0, 4.0))
	tile.add_theme_stylebox_override("hover", UiKit.make_sb(bg.lerp(ac, 0.16), ac, 1, 4, UiKit.alpha(ac, 0.3), 6, 3.0, 4.0))
	tile.add_theme_stylebox_override("pressed", UiKit.make_sb(bg.lerp(ac, 0.26), ac, 1, 4, Color(0, 0, 0, 0), 0, 3.0, 4.0))
	tile.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	tile.add_theme_font_override("font", UiKit.get_font("body_medium"))
	tile.add_theme_font_size_override("font_size", 12)
	tile.add_theme_color_override("font_color", text_color)
	tile.add_theme_color_override("font_hover_color", Color.WHITE)
	tile.add_theme_color_override("font_pressed_color", Color.WHITE)
	tile.pressed.connect(_on_week_task_pressed.bind(str(task.id), date_str))
	return tile


func _on_week_task_pressed(task_id: String, date_str: String) -> void:
	_selected_date = date_str
	edit_requested.emit(task_id)
	_rebuild()


# ---------------------------------------------------------------------------
# Visão Dia
# ---------------------------------------------------------------------------

func _build_day_view() -> void:
	var occ := GameState.get_occurrences_for_date(_selected_date)
	if occ.is_empty():
		_build_day_empty_state()
		return
	for item in occ:
		var card: Node = TASK_CARD_SCENE.instantiate()
		card.setup(item.task, _selected_date, str(item.status), item.record)
		card.complete_requested.connect(func(task_id: String, date_str: String) -> void: complete_requested.emit(task_id, date_str))
		card.undo_requested.connect(func(task_id: String, date_str: String) -> void: undo_requested.emit(task_id, date_str))
		card.edit_requested.connect(func(task_id: String) -> void: edit_requested.emit(task_id))
		card.delete_requested.connect(func(task_id: String) -> void: delete_requested.emit(task_id))
		card.note_requested.connect(func(task_id: String) -> void: note_requested.emit(task_id))

		var status := str(item.status)
		var node_color := UiKit.accent()
		var node_style := "open"
		if status == "done":
			node_color = UiKit.GREEN
			node_style = "done"
		elif status == "overdue":
			node_color = UiKit.MAGENTA
			node_style = "overdue"

		var row := UiKit.make_hbox(6)
		row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_view_box.add_child(row)

		var time_label := UiKit.make_label(str(item.task.time), 15, node_color, "title")
		time_label.custom_minimum_size = Vector2(56, 0)
		time_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		time_label.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		row.add_child(time_label)

		var marker := TimelineMarker.new()
		marker.size_flags_vertical = Control.SIZE_EXPAND_FILL
		marker.custom_minimum_size = Vector2(20, 0)
		marker.setup(node_color, UiKit.accent(), node_style)
		row.add_child(marker)

		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(card)

	_view_box.add_child(UiKit.make_spacer(false, false, Vector2(0, 4)))


func _build_day_empty_state() -> void:
	var margin := UiKit.make_margin(20, 46, 20, 20)
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_view_box.add_child(margin)
	var box := UiKit.make_vbox(10)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	margin.add_child(box)
	var icon := UiKit.make_emoji("🛰️", 48)
	box.add_child(icon)
	var title := UiKit.make_label("Nenhuma missão neste dia", 21, UiKit.TEXT, "title")
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	var sub := UiKit.make_wrapped_label("A linha do tempo está vazia. Crie uma tarefa para %s." % DateUtil.format_short(_selected_date), 14, UiKit.MUTED)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(sub)
	var btn := UiKit.make_button("＋  NOVA TAREFA NESTE DIA", "PrimaryButton")
	btn.custom_minimum_size = Vector2(260, 42)
	btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	btn.pressed.connect(func() -> void: new_task_requested.emit(_selected_date))
	box.add_child(btn)


# ---------------------------------------------------------------------------
# Painel de detalhes do dia selecionado
# ---------------------------------------------------------------------------

func _build_detail_panel() -> void:
	var occ := GameState.get_occurrences_for_date(_selected_date)
	var done := 0
	for item in occ:
		if str(item.status) == "done":
			done += 1
	_detail_panel.accent = UiKit.accent2()
	_detail_panel.queue_redraw()

	var weekday_short: String = DateUtil.WEEKDAYS_SHORT[DateUtil.weekday(_selected_date) - 1].capitalize()
	_detail_title.text = "%s, %s" % [weekday_short, DateUtil.format_short(_selected_date)]
	var rel := DateUtil.relative_label(_selected_date)
	var rel_text := rel if rel in ["Hoje", "Amanhã", "Ontem"] else DateUtil.format_full(_selected_date)
	if occ.is_empty():
		_detail_sub.text = "%s · nenhuma tarefa" % rel_text
	else:
		_detail_sub.text = "%s · %d de %d concluída(s)" % [rel_text, done, occ.size()]
	_detail_progress.max_value = max(1, occ.size())
	_detail_progress.value = done
	var fill_color := UiKit.GREEN if occ.size() > 0 and done == occ.size() else UiKit.accent2()
	_detail_progress.add_theme_stylebox_override("background", UiKit.make_sb(Color(0.02, 0.035, 0.08, 0.9), Color(1, 1, 1, 0.06), 1, 3, Color(0, 0, 0, 0), 0, 0.0, 0.0))
	_detail_progress.add_theme_stylebox_override("fill", UiKit.make_sb(UiKit.alpha(fill_color, 0.9), fill_color, 0, 3, UiKit.alpha(fill_color, 0.5), 5, 0.0, 0.0))

	_open_day_btn.disabled = _mode == "day"

	UiKit.clear_children(_detail_list)
	if occ.is_empty():
		var empty := UiKit.make_wrapped_label("Nenhuma tarefa para este dia.\nUse “＋ TAREFA” para criar uma.", 13, UiKit.MUTED)
		empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var margin := UiKit.make_margin(4, 24, 4, 4)
		margin.add_child(empty)
		_detail_list.add_child(margin)
		return

	for item in occ:
		_detail_list.add_child(_make_detail_item(item))


func _make_detail_item(item: Dictionary) -> PanelContainer:
	var task: Dictionary = item.task
	var date_str: String = item.date
	var task_id := str(task.id)
	var status := str(item.status)
	var diff_color := GameState.get_difficulty_color(str(task.difficulty))
	var status_color := GameState.get_difficulty_color(str(task.difficulty))
	if status == "done":
		status_color = UiKit.GREEN
	elif status == "overdue":
		status_color = UiKit.MAGENTA

	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_theme_stylebox_override("panel", UiKit.make_sb(Color(0.04, 0.065, 0.14, 0.9), UiKit.alpha(status_color, 0.35), 1, 4, Color(0, 0, 0, 0), 0, 8.0, 6.0))
	var box := UiKit.make_vbox(3)
	panel.add_child(box)

	var top := UiKit.make_hbox(6)
	box.add_child(top)
	var emoji_label := UiKit.make_label(str(task.emoji), 18, UiKit.TEXT, "emoji")
	emoji_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(emoji_label)

	var info := UiKit.make_vbox(0)
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(info)
	var title_btn := UiKit.make_button(str(task.title), "FlatLink")
	title_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	title_btn.clip_text = true
	title_btn.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	title_btn.custom_minimum_size.y = 22
	title_btn.add_theme_font_override("font", UiKit.get_font("body_medium"))
	title_btn.add_theme_font_size_override("font_size", 13)
	title_btn.add_theme_color_override("font_color", UiKit.MUTED if status == "done" else UiKit.TEXT)
	title_btn.add_theme_color_override("font_hover_color", UiKit.accent())
	title_btn.tooltip_text = "Editar tarefa"
	title_btn.pressed.connect(func() -> void: edit_requested.emit(task_id))
	info.add_child(title_btn)
	var meta := UiKit.make_label("%s · %s · +%d XP" % [str(task.time), GameState.get_difficulty_name(str(task.difficulty)), GameState.get_xp_for(str(task.difficulty))], 11, UiKit.MUTED)
	meta.clip_text = true
	meta.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	info.add_child(meta)

	# Botão de concluir / desfazer
	if status == "done":
		if GameState.can_undo(task_id, date_str):
			var undo_btn := UiKit.make_icon_button("↶", "Desfazer e devolver o XP")
			undo_btn.custom_minimum_size = Vector2(28, 28)
			undo_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			undo_btn.add_theme_color_override("font_color", UiKit.YELLOW)
			undo_btn.pressed.connect(func() -> void: undo_requested.emit(task_id, date_str))
			top.add_child(undo_btn)
		else:
			var done_mark := UiKit.make_label("✔", 16, UiKit.GREEN, "body_bold")
			done_mark.tooltip_text = "Concluída"
			done_mark.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			done_mark.custom_minimum_size = Vector2(28, 28)
			done_mark.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			top.add_child(done_mark)
	else:
		var complete_btn := UiKit.make_icon_button("✓", "Concluir e ganhar XP")
		complete_btn.custom_minimum_size = Vector2(28, 28)
		complete_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		complete_btn.add_theme_color_override("font_color", UiKit.GREEN)
		complete_btn.pressed.connect(func() -> void: complete_requested.emit(task_id, date_str))
		top.add_child(complete_btn)

	var bottom := UiKit.make_hbox(4)
	box.add_child(bottom)
	var status_text := "PENDENTE"
	if status == "done":
		status_text = "CONCLUÍDA"
	elif status == "overdue":
		status_text = "ATRASADA"
	var status_label := UiKit.make_section(status_text, status_color, 10)
	status_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	status_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bottom.add_child(status_label)
	var note_btn := UiKit.make_icon_button("📝", "Anotação da tarefa")
	note_btn.custom_minimum_size = Vector2(26, 24)
	note_btn.add_theme_font_size_override("font_size", 12)
	note_btn.pressed.connect(func() -> void: note_requested.emit(task_id))
	bottom.add_child(note_btn)
	var edit_btn := UiKit.make_icon_button("✎", "Editar")
	edit_btn.custom_minimum_size = Vector2(26, 24)
	edit_btn.pressed.connect(func() -> void: edit_requested.emit(task_id))
	bottom.add_child(edit_btn)
	var del_btn := UiKit.make_icon_button("🗑", "Excluir")
	del_btn.custom_minimum_size = Vector2(26, 24)
	del_btn.pressed.connect(func() -> void: delete_requested.emit(task_id))
	bottom.add_child(del_btn)

	return panel
