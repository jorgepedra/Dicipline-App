extends VBoxContainer
## Painel "Missões de Hoje": lista as ocorrências do dia atual e reemite as ações dos cartões.

signal new_task_requested
signal complete_requested(task_id: String, date: String)
signal undo_requested(task_id: String, date: String)
signal edit_requested(task_id: String)
signal delete_requested(task_id: String)
signal note_requested(task_id: String)
signal open_day_note_requested(date: String)

const TASK_CARD_SCENE = preload("res://scenes/task_card.tscn")

var _panel: NeonPanel
var _list: VBoxContainer
var _date_label: Label
var _count_label: Label
var _count_caption: Label
var _progress: ProgressBar
var _notes_btn: Button
var _scroll: ScrollContainer


func _ready() -> void:
	add_theme_constant_override("separation", 0)
	_build()
	GameState.completions_changed.connect(_on_data_changed)
	GameState.tasks_changed.connect(_on_data_changed)
	GameState.clock_tick.connect(_on_data_changed)
	GameState.theme_changed.connect(_on_theme_changed)
	refresh()


func _build() -> void:
	_panel = NeonPanel.new()
	_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_panel.margin_px = 18
	_panel.chamfer = 18.0
	_panel.pulse = false
	_panel.glow_strength = 0.9
	_panel.bg_alpha = 0.9
	_panel.accent = UiKit.accent()
	add_child(_panel)

	var box := UiKit.make_vbox(10)
	_panel.add_child(box)

	# Cabeçalho
	var header := UiKit.make_hbox(12)
	box.add_child(header)

	var title_box := UiKit.make_vbox(2)
	title_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title_box)
	var title := UiKit.make_glow_label("MISSÕES DE HOJE", 23, UiKit.TEXT, "title")
	title_box.add_child(title)
	_date_label = UiKit.make_label("", 13, UiKit.accent(), "heading")
	title_box.add_child(_date_label)

	var progress_box := UiKit.make_vbox(4)
	progress_box.alignment = BoxContainer.ALIGNMENT_CENTER
	header.add_child(progress_box)
	var count_row := UiKit.make_hbox(6)
	count_row.alignment = BoxContainer.ALIGNMENT_END
	progress_box.add_child(count_row)
	_count_label = UiKit.make_label("0/0", 21, UiKit.YELLOW, "title")
	count_row.add_child(_count_label)
	_count_caption = UiKit.make_label("concluídas", 11, UiKit.MUTED)
	_count_caption.size_flags_vertical = Control.SIZE_SHRINK_END
	count_row.add_child(_count_caption)
	_progress = ProgressBar.new()
	_progress.show_percentage = false
	_progress.custom_minimum_size = Vector2(150, 7)
	_progress.max_value = 1
	_progress.value = 0
	progress_box.add_child(_progress)

	_notes_btn = UiKit.make_icon_button("📝", "Abrir anotações de hoje")
	_notes_btn.custom_minimum_size = Vector2(38, 38)
	_notes_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_notes_btn.pressed.connect(func() -> void: open_day_note_requested.emit(DateUtil.today()))
	header.add_child(_notes_btn)

	box.add_child(UiKit.make_divider(UiKit.alpha(UiKit.accent(), 0.25)))

	# Lista com rolagem
	_scroll = ScrollContainer.new()
	_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	_scroll.custom_minimum_size = Vector2(0, 120)
	box.add_child(_scroll)

	_list = UiKit.make_vbox(10)
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(_list)


func _on_data_changed() -> void:
	if is_visible_in_tree():
		refresh()


func _on_theme_changed() -> void:
	_panel.set_accent(UiKit.accent())
	_notes_btn.add_theme_font_override("font", UiKit.emoji_font)
	_panel.queue_redraw()
	if is_visible_in_tree():
		refresh()


func refresh() -> void:
	if _list == null or not is_inside_tree():
		return
	var today := DateUtil.today()
	var long_date := DateUtil.format_long(today)
	_date_label.text = long_date.substr(0, 1).to_upper() + long_date.substr(1)

	var occurrences := GameState.get_occurrences_for_date(today)
	var done_count := 0
	for item in occurrences:
		if str(item.status) == "done":
			done_count += 1
	var total := occurrences.size()
	_count_label.text = "%d/%d" % [done_count, total]
	_count_caption.text = "concluída" if total == 1 else "concluídas"
	_progress.max_value = max(1, total)
	_progress.value = done_count
	var fill_color := UiKit.GREEN if total > 0 and done_count == total else UiKit.accent()
	_progress.add_theme_stylebox_override("background", UiKit.make_sb(Color(0.02, 0.035, 0.08, 0.9), Color(1, 1, 1, 0.06), 1, 3, Color(0, 0, 0, 0), 0, 0.0, 0.0))
	_progress.add_theme_stylebox_override("fill", UiKit.make_sb(UiKit.alpha(fill_color, 0.9), fill_color, 0, 3, UiKit.alpha(fill_color, 0.5), 5, 0.0, 0.0))

	UiKit.clear_children(_list)

	if occurrences.is_empty():
		_build_empty_state()
		return

	var order := {"overdue": 0, "pending": 1, "done": 2}
	occurrences.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var oa := int(order.get(str(a.status), 1))
		var ob := int(order.get(str(b.status), 1))
		if oa != ob:
			return oa < ob
		var ta := str(a.task.time)
		var tb := str(b.task.time)
		if ta == tb:
			return str(a.task.title).naturalnocasecmp_to(str(b.task.title)) < 0
		return ta < tb
	)

	for item in occurrences:
		var card: Node = TASK_CARD_SCENE.instantiate()
		card.setup(item.task, today, str(item.status), item.record)
		card.complete_requested.connect(func(task_id: String, date_str: String) -> void: complete_requested.emit(task_id, date_str))
		card.undo_requested.connect(func(task_id: String, date_str: String) -> void: undo_requested.emit(task_id, date_str))
		card.edit_requested.connect(func(task_id: String) -> void: edit_requested.emit(task_id))
		card.delete_requested.connect(func(task_id: String) -> void: delete_requested.emit(task_id))
		card.note_requested.connect(func(task_id: String) -> void: note_requested.emit(task_id))
		_list.add_child(card)

	_scroll.scroll_vertical = 0


func _build_empty_state() -> void:
	var empty_margin := UiKit.make_margin(12, 44, 12, 20)
	empty_margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_child(empty_margin)
	var empty_box := UiKit.make_vbox(10)
	empty_box.alignment = BoxContainer.ALIGNMENT_CENTER
	empty_margin.add_child(empty_box)

	var icon := UiKit.make_emoji("🌌", 52)
	icon.modulate = Color(1, 1, 1, 0.9)
	empty_box.add_child(icon)
	var title := UiKit.make_label("Nenhuma missão para hoje", 22, UiKit.TEXT, "title")
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	empty_box.add_child(title)
	var subtitle := UiKit.make_wrapped_label("O painel está em silêncio. Crie uma tarefa para começar a ganhar XP hoje.", 14, UiKit.MUTED)
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.custom_minimum_size = Vector2(360, 0)
	subtitle.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	empty_box.add_child(subtitle)
	var button := UiKit.make_button("＋  CRIAR PRIMEIRA TAREFA", "PrimaryButton")
	button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	button.custom_minimum_size = Vector2(250, 44)
	button.pressed.connect(func() -> void: new_task_requested.emit())
	empty_box.add_child(button)
