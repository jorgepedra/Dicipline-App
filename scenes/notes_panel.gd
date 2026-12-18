extends NeonPanel
## Painel de anotações: lista com busca, editor em BBCode e prévia formatada (RichTextLabel).

signal delete_note_requested(note_id: String)

const EMOJI_PICKER_SCENE = preload("res://scenes/emoji_picker.tscn")
const FONT_KEYS := ["Inter", "Orbitron", "Rajdhani", "JetBrains Mono"]
const FONT_LABELS := ["Inter", "Orbitron", "Rajdhani", "JetBrains Mono"]
const SIZE_OPTIONS := [12, 14, 16, 18, 20, 24, 28, 32, 40, 48]
const KIND_VALUES := ["general", "day", "task"]
const HIGHLIGHT_COLORS := [
	Color(1.0, 0.902, 0.0), Color(0.224, 1.0, 0.078), Color(0.0, 0.898, 1.0),
	Color(1.0, 0.180, 0.604), Color(0.659, 0.333, 0.969)
]
const TEXT_COLORS := [
	Color(0.0, 0.898, 1.0), Color(0.659, 0.333, 0.969), Color(1.0, 0.180, 0.604),
	Color(0.224, 1.0, 0.078), Color(1.0, 0.902, 0.0), Color(0.91, 0.957, 1.0)
]

var _search_edit: LineEdit
var _new_btn: Button
var _list_count: Label
var _notes_list: VBoxContainer
var _notes_scroll: ScrollContainer
var _note_group: ButtonGroup

var _empty_pane: CenterContainer
var _editor_pane: VBoxContainer
var _title_edit: LineEdit
var _kind_option: OptionButton
var _day_date_edit: LineEdit
var _task_select: OptionButton
var _bold_btn: Button
var _italic_btn: Button
var _underline_btn: Button
var _highlight_btn: Button
var _color_btn: Button
var _size_option: OptionButton
var _font_option: OptionButton
var _emoji_btn: Button
var _list_btn: Button
var _heading_btn: Button
var _editor: TextEdit
var _preview: RichTextLabel
var _status_label: Label
var _delete_btn: Button

var _emoji_picker: PopupPanel
var _color_popup: PopupPanel
var _color_title: Label
var _color_grid: GridContainer
var _save_timer: Timer
var _bbcode_regex: RegEx

var _current_id: String = ""
var _visible_ids: Array = []
var _loading: bool = false
var _saving_self: bool = false
var _pending_save: bool = false
var _dirty: bool = false


func _ready() -> void:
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
	_bbcode_regex = RegEx.new()
	_bbcode_regex.compile("\\[[^\\]]+\\]")
	_build()

	_emoji_picker = EMOJI_PICKER_SCENE.instantiate()
	add_child(_emoji_picker)
	_emoji_picker.emoji_selected.connect(_on_emoji_selected)

	_save_timer = Timer.new()
	_save_timer.one_shot = true
	_save_timer.wait_time = 0.45
	_save_timer.timeout.connect(_save_current)
	add_child(_save_timer)

	GameState.notes_changed.connect(_on_notes_changed)
	GameState.settings_changed.connect(_on_settings_changed)
	GameState.theme_changed.connect(_on_theme_changed)
	GameState.data_reloaded.connect(_on_data_reloaded)
	GameState.tasks_changed.connect(_on_tasks_changed)

	_sync_editor_font_controls()
	refresh()


# ---------------------------------------------------------------------------
# Construção da interface
# ---------------------------------------------------------------------------

func _build() -> void:
	var root_box := UiKit.make_vbox(10)
	add_child(root_box)

	# Cabeçalho
	var header := UiKit.make_hbox(10)
	root_box.add_child(header)
	var title_box := UiKit.make_vbox(1)
	title_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title_box)
	title_box.add_child(UiKit.make_glow_label("ANOTAÇÕES", 23, UiKit.TEXT, "title"))
	title_box.add_child(UiKit.make_label("Diário do sistema · texto com formatação BBCode", 12, UiKit.MUTED))

	_search_edit = LineEdit.new()
	_search_edit.placeholder_text = "Buscar por título ou texto..."
	_search_edit.clear_button_enabled = true
	_search_edit.custom_minimum_size = Vector2(220, 36)
	_search_edit.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_search_edit.text_changed.connect(func(_text: String) -> void: _refresh_list())
	header.add_child(_search_edit)

	_new_btn = UiKit.make_button("＋  NOVA", "PrimaryButton")
	_new_btn.custom_minimum_size = Vector2(104, 36)
	_new_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_new_btn.add_theme_font_size_override("font_size", 17)
	_new_btn.tooltip_text = "Criar uma anotação geral"
	_new_btn.pressed.connect(func() -> void: _create_new_note("general", ""))
	header.add_child(_new_btn)

	root_box.add_child(UiKit.make_divider(UiKit.alpha(UiKit.accent(), 0.25)))

	# Corpo: lista + editor
	var body := UiKit.make_hbox(10)
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_box.add_child(body)

	# Coluna da lista
	var left := UiKit.make_vbox(6)
	left.custom_minimum_size = Vector2(224, 0)
	left.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(left)
	var list_header := UiKit.make_hbox(6)
	left.add_child(list_header)
	list_header.add_child(UiKit.make_section("MINHAS NOTAS", UiKit.MUTED, 12))
	list_header.add_child(UiKit.make_spacer())
	_list_count = UiKit.make_label("0", 11, UiKit.DIM, "mono")
	list_header.add_child(_list_count)

	_notes_scroll = ScrollContainer.new()
	_notes_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_notes_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_notes_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	left.add_child(_notes_scroll)
	_notes_list = UiKit.make_vbox(6)
	_notes_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_notes_scroll.add_child(_notes_list)
	_note_group = ButtonGroup.new()

	# Coluna do editor
	var right := UiKit.make_vbox(8)
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(right)

	# Estado vazio (sem notas)
	_empty_pane = CenterContainer.new()
	_empty_pane.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_empty_pane.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right.add_child(_empty_pane)
	var empty_box := UiKit.make_vbox(10)
	empty_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_empty_pane.add_child(empty_box)
	var empty_icon := UiKit.make_emoji("📜", 48)
	empty_box.add_child(empty_icon)
	var empty_title := UiKit.make_label("Nenhuma anotação ainda", 21, UiKit.TEXT, "title")
	empty_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	empty_box.add_child(empty_title)
	var empty_sub := UiKit.make_wrapped_label("Registre ideias, reflexões do dia ou planos. O texto aceita negrito, cores, destaques, listas e emojis.", 14, UiKit.MUTED)
	empty_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	empty_sub.custom_minimum_size = Vector2(360, 0)
	empty_sub.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	empty_box.add_child(empty_sub)
	var empty_btn := UiKit.make_button("＋  CRIAR ANOTAÇÃO GERAL", "PrimaryButton")
	empty_btn.custom_minimum_size = Vector2(260, 42)
	empty_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	empty_btn.pressed.connect(func() -> void: _create_new_note("general", ""))
	empty_box.add_child(empty_btn)

	# Editor
	_editor_pane = UiKit.make_vbox(7)
	_editor_pane.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_editor_pane.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right.add_child(_editor_pane)

	var meta_row := UiKit.make_hbox(6)
	_editor_pane.add_child(meta_row)
	_title_edit = LineEdit.new()
	_title_edit.placeholder_text = "Título da anotação"
	_title_edit.max_length = 80
	_title_edit.custom_minimum_size = Vector2(120, 34)
	_title_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title_edit.text_changed.connect(func(_text: String) -> void: _queue_save())
	meta_row.add_child(_title_edit)

	_kind_option = OptionButton.new()
	_kind_option.custom_minimum_size = Vector2(96, 34)
	_kind_option.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_kind_option.add_item("Geral")
	_kind_option.add_item("Do dia")
	_kind_option.add_item("Da tarefa")
	_kind_option.tooltip_text = "Tipo da anotação"
	_kind_option.item_selected.connect(_on_kind_selected)
	meta_row.add_child(_kind_option)

	_day_date_edit = LineEdit.new()
	_day_date_edit.placeholder_text = "AAAA-MM-DD"
	_day_date_edit.max_length = 10
	_day_date_edit.custom_minimum_size = Vector2(118, 34)
	_day_date_edit.tooltip_text = "Data da anotação (AAAA-MM-DD)"
	_day_date_edit.text_changed.connect(func(_text: String) -> void: _queue_save())
	meta_row.add_child(_day_date_edit)

	_task_select = OptionButton.new()
	_task_select.custom_minimum_size = Vector2(140, 34)
	_task_select.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_task_select.clip_text = true
	_task_select.tooltip_text = "Tarefa vinculada"
	_task_select.item_selected.connect(func(_index: int) -> void: _queue_save())
	meta_row.add_child(_task_select)

	# Barra de formatação
	var toolbar := HFlowContainer.new()
	toolbar.add_theme_constant_override("h_separation", 4)
	toolbar.add_theme_constant_override("v_separation", 4)
	toolbar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_editor_pane.add_child(toolbar)

	_bold_btn = _tool_button(toolbar, "B", "Negrito (Ctrl+B)", "body_bold")
	_bold_btn.add_theme_font_size_override("font_size", 15)
	_bold_btn.pressed.connect(func() -> void: _wrap_selection("[b]", "[/b]", "texto"))
	_italic_btn = _tool_button(toolbar, "I", "Itálico (Ctrl+I)", "body_bold")
	_italic_btn.add_theme_font_size_override("font_size", 15)
	_italic_btn.pressed.connect(func() -> void: _wrap_selection("[i]", "[/i]", "texto"))
	_underline_btn = _tool_button(toolbar, "U", "Sublinhado (Ctrl+U)", "body_bold")
	_underline_btn.add_theme_font_size_override("font_size", 15)
	_underline_btn.pressed.connect(func() -> void: _wrap_selection("[u]", "[/u]", "texto"))

	_highlight_btn = _tool_button(toolbar, "🖍 Destaque", "Marcar texto com cor de destaque")
	_highlight_btn.pressed.connect(func() -> void: _open_color_palette("highlight"))
	_color_btn = _tool_button(toolbar, "A Cor", "Trocar a cor do texto (paleta neon)")
	_color_btn.add_theme_color_override("font_color", UiKit.YELLOW)
	_color_btn.pressed.connect(func() -> void: _open_color_palette("text"))

	_size_option = OptionButton.new()
	_size_option.custom_minimum_size = Vector2(90, 30)
	_size_option.tooltip_text = "Tamanho da fonte do trecho selecionado"
	for size_value in SIZE_OPTIONS:
		_size_option.add_item("Tam. %d" % int(size_value))
	_size_option.select(2)
	_size_option.item_selected.connect(_on_size_selected)
	toolbar.add_child(_size_option)

	_font_option = OptionButton.new()
	_font_option.custom_minimum_size = Vector2(142, 30)
	_font_option.tooltip_text = "Família da fonte do trecho selecionado"
	for i in FONT_KEYS.size():
		_font_option.add_item("Fonte: %s" % FONT_LABELS[i])
	_font_option.item_selected.connect(_on_font_selected)
	toolbar.add_child(_font_option)

	_emoji_btn = _tool_button(toolbar, "😀 Emoji", "Inserir um emoji no texto")
	_emoji_btn.pressed.connect(func() -> void: _emoji_picker.open(""))
	_list_btn = _tool_button(toolbar, "• Lista", "Transformar em lista com marcadores")
	_list_btn.pressed.connect(_apply_bullet_list)
	_heading_btn = _tool_button(toolbar, "H Título", "Destacar o trecho como título")
	_heading_btn.pressed.connect(func() -> void: _wrap_selection("[font_size=28][b]", "[/b][/font_size]", "Título"))

	# Editor + prévia
	var split := UiKit.make_hbox(10)
	split.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_editor_pane.add_child(split)

	var editor_col := UiKit.make_vbox(4)
	editor_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	editor_col.size_flags_vertical = Control.SIZE_EXPAND_FILL
	editor_col.size_flags_stretch_ratio = 1.05
	split.add_child(editor_col)
	editor_col.add_child(UiKit.make_section("EDITOR · BBCode", UiKit.MUTED, 11))
	_editor = TextEdit.new()
	_editor.placeholder_text = "Escreva aqui...\nSelecione um trecho e use a barra acima para formatar."
	_editor.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	_editor.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_editor.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_editor.custom_minimum_size = Vector2(0, 130)
	_editor.text_changed.connect(_on_editor_text_changed)
	_editor.gui_input.connect(_on_editor_gui_input)
	editor_col.add_child(_editor)

	var preview_col := UiKit.make_vbox(4)
	preview_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	preview_col.size_flags_vertical = Control.SIZE_EXPAND_FILL
	split.add_child(preview_col)
	preview_col.add_child(UiKit.make_section("PRÉVIA FORMATADA", UiKit.MUTED, 11))
	var preview_frame := PanelContainer.new()
	var frame_sb := StyleBoxFlat.new()
	frame_sb.bg_color = Color(0.022, 0.038, 0.085, 0.96)
	frame_sb.border_color = UiKit.alpha(UiKit.accent(), 0.35)
	frame_sb.set_border_width_all(1)
	frame_sb.set_corner_radius_all(4)
	frame_sb.content_margin_left = 10.0
	frame_sb.content_margin_right = 10.0
	frame_sb.content_margin_top = 8.0
	frame_sb.content_margin_bottom = 8.0
	preview_frame.add_theme_stylebox_override("panel", frame_sb)
	preview_frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	preview_frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	preview_col.add_child(preview_frame)
	_preview = RichTextLabel.new()
	_preview.bbcode_enabled = true
	_preview.fit_content = false
	_preview.scroll_active = true
	_preview.selection_enabled = true
	_preview.context_menu_enabled = true
	_preview.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_preview.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_preview.custom_minimum_size = Vector2(0, 120)
	_preview.add_theme_color_override("default_color", UiKit.TEXT)
	_preview.add_theme_font_size_override("normal_font_size", 15)
	preview_frame.add_child(_preview)

	# Rodapé do editor
	var footer := UiKit.make_hbox(8)
	_editor_pane.add_child(footer)
	_status_label = UiKit.make_label("Salvo automaticamente", 11, UiKit.DIM)
	_status_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	footer.add_child(_status_label)
	_delete_btn = UiKit.make_button("🗑 EXCLUIR NOTA", "MiniButton")
	_delete_btn.custom_minimum_size = Vector2(128, 28)
	_delete_btn.add_theme_color_override("font_color", UiKit.alpha(UiKit.MAGENTA, 0.9))
	_delete_btn.add_theme_color_override("font_hover_color", Color.WHITE)
	_delete_btn.tooltip_text = "Excluir esta anotação"
	_delete_btn.pressed.connect(_on_delete_pressed)
	footer.add_child(_delete_btn)

	_build_color_popup()


func _tool_button(parent: Control, text: String, tooltip: String, font_key: String = "body_bold") -> Button:
	var btn := UiKit.make_button(text, "ToolButton")
	btn.custom_minimum_size = Vector2(0, 30)
	btn.tooltip_text = tooltip
	btn.add_theme_font_override("font", UiKit.get_font(font_key))
	parent.add_child(btn)
	return btn


func _build_color_popup() -> void:
	_color_popup = PopupPanel.new()
	_color_popup.theme = UiKit.theme
	add_child(_color_popup)
	var margin := UiKit.make_margin(14, 10, 14, 14)
	_color_popup.add_child(margin)
	var box := UiKit.make_vbox(8)
	margin.add_child(box)
	_color_title = UiKit.make_section("COR DO TEXTO", UiKit.MUTED, 12)
	box.add_child(_color_title)
	_color_grid = GridContainer.new()
	_color_grid.columns = 6
	_color_grid.add_theme_constant_override("h_separation", 6)
	_color_grid.add_theme_constant_override("v_separation", 6)
	box.add_child(_color_grid)


# ---------------------------------------------------------------------------
# API pública
# ---------------------------------------------------------------------------

func refresh() -> void:
	if _editor_pane == null or not is_inside_tree():
		return
	_sync_editor_font_controls()
	if _dirty:
		_dirty = false
		_save_timer.stop()
		_pending_save = false
		var current := GameState.get_note(_current_id) if not _current_id.is_empty() else {}
		if not current.is_empty():
			_load_note(current)
		else:
			_current_id = ""
		_refresh_list()
		if _current_id.is_empty():
			_ensure_selection()
		return

	_refresh_list()
	if _current_id.is_empty() or GameState.get_note(_current_id).is_empty():
		_current_id = ""
		_ensure_selection()


func flush_save() -> void:
	if _pending_save and not _current_id.is_empty():
		_save_current()


func cancel_pending_save() -> void:
	_save_timer.stop()
	_pending_save = false


func open_day_note(date_str: String) -> void:
	_open_linked_note("day", date_str)


func open_task_note(task_id: String) -> void:
	_open_linked_note("task", task_id)


func _open_linked_note(kind: String, ref_id: String) -> void:
	flush_save()
	if kind == "day" and not DateUtil.is_valid(ref_id):
		ref_id = DateUtil.today()
	if kind == "task" and GameState.get_task(ref_id).is_empty():
		return
	if not _search_edit.text.is_empty():
		_search_edit.text = ""
	var note: Dictionary
	_saving_self = true
	if kind == "day":
		note = GameState.find_or_create_day_note(ref_id)
	else:
		note = GameState.find_or_create_task_note(ref_id)
	_saving_self = false
	_dirty = false
	_current_id = str(note.id)
	_load_note(GameState.get_note(_current_id))
	_refresh_list()


# ---------------------------------------------------------------------------
# Lista e busca
# ---------------------------------------------------------------------------

func _on_notes_changed() -> void:
	if _saving_self:
		return
	if not is_visible_in_tree():
		_dirty = true
		return
	_refresh_list()
	if not _current_id.is_empty() and GameState.get_note(_current_id).is_empty():
		_save_timer.stop()
		_pending_save = false
		_current_id = ""
	if _current_id.is_empty():
		_ensure_selection()


func _on_data_reloaded() -> void:
	_save_timer.stop()
	_pending_save = false
	_dirty = true
	if is_visible_in_tree():
		_dirty = false
		_current_id = ""
		refresh()


func _on_tasks_changed() -> void:
	if not is_visible_in_tree():
		_dirty = true


func _ensure_selection() -> void:
	if not _current_id.is_empty() and not GameState.get_note(_current_id).is_empty():
		return
	if not _visible_ids.is_empty():
		_select_note(str(_visible_ids[0]))
	else:
		_show_empty_editor()


func _refresh_list() -> void:
	if _notes_list == null:
		return
	UiKit.clear_children(_notes_list)
	_visible_ids.clear()
	var query := _search_edit.text.strip_edges().to_lower()
	var notes: Array = GameState.data.notes.duplicate()
	notes.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return float(a.get("updated_at", 0.0)) > float(b.get("updated_at", 0.0))
	)
	var shown := 0
	for note_v in notes:
		var note: Dictionary = note_v
		if not query.is_empty():
			var haystack_title := str(note.title).to_lower()
			var haystack_plain := _bbcode_regex.sub(str(note.content), "", true).to_lower()
			if not haystack_title.contains(query) and not haystack_plain.contains(query):
				continue
		shown += 1
		var note_id := str(note.id)
		_visible_ids.append(note_id)
		var btn := Button.new()
		btn.theme_type_variation = "ItemButton"
		btn.toggle_mode = true
		btn.button_group = _note_group
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.clip_text = true
		btn.custom_minimum_size = Vector2(0, 50)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		btn.text = "%s\n%s" % [str(note.title), _note_badge(note)]
		btn.tooltip_text = str(note.title)
		btn.add_theme_font_override("font", UiKit.get_font("body_medium"))
		btn.add_theme_font_size_override("font_size", 13)
		btn.set_pressed_no_signal(note_id == _current_id)
		btn.pressed.connect(_select_note.bind(note_id))
		_notes_list.add_child(btn)

	_list_count.text = str(shown)
	if shown == 0:
		var margin := UiKit.make_margin(4, 18, 4, 4)
		_notes_list.add_child(margin)
		var message := "Nenhuma anotação encontrada." if not query.is_empty() else "Nenhuma anotação ainda."
		var empty := UiKit.make_wrapped_label(message, 13, UiKit.MUTED)
		empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		margin.add_child(empty)
	_notes_scroll.scroll_vertical = 0


func _note_badge(note: Dictionary) -> String:
	match str(note.get("kind", "general")):
		"day":
			return "📅 Dia · %s" % DateUtil.format_short(str(note.get("date", "")))
		"task":
			var task_id := str(note.get("task_id", ""))
			for task in GameState.data.tasks:
				if str(task.id) == task_id:
					return "🎯 %s" % str(task.title)
			return "🎯 Tarefa"
	return "🌐 Geral"


func _select_note(note_id: String) -> void:
	if note_id == _current_id:
		_refresh_list()
		return
	flush_save()
	var note := GameState.get_note(note_id)
	if note.is_empty():
		return
	_current_id = note_id
	_load_note(note)
	_refresh_list()


# ---------------------------------------------------------------------------
# Carregar / salvar nota atual
# ---------------------------------------------------------------------------

func _load_note(note: Dictionary) -> void:
	_loading = true
	_current_id = str(note.id)
	_title_edit.text = str(note.title)
	_editor.text = str(note.content)
	_preview.text = str(note.content)
	var kind := str(note.kind)
	if not KIND_VALUES.has(kind):
		kind = "general"
	_kind_option.select(KIND_VALUES.find(kind))
	_day_date_edit.text = str(note.date) if not str(note.date).is_empty() else DateUtil.today()
	_populate_task_select(str(note.task_id))
	_update_binding_visibility(kind)
	_loading = false
	_pending_save = false
	_status_label.text = "Salvo automaticamente ✓"
	_status_label.add_theme_color_override("font_color", UiKit.alpha(UiKit.GREEN, 0.75))
	_empty_pane.visible = false
	_editor_pane.visible = true


func _show_empty_editor() -> void:
	_current_id = ""
	_editor_pane.visible = false
	_empty_pane.visible = true


func _populate_task_select(select_id: String) -> void:
	_task_select.clear()
	var found := -1
	var idx := 0
	for task in GameState.data.tasks:
		_task_select.add_item("%s  %s" % [str(task.emoji), str(task.title)])
		_task_select.set_item_metadata(idx, str(task.id))
		if str(task.id) == select_id:
			found = idx
		idx += 1
	if idx == 0:
		return
	if found >= 0:
		_task_select.select(found)
	else:
		_task_select.select(0)


func _update_binding_visibility(kind: String) -> void:
	_day_date_edit.visible = kind == "day"
	_task_select.visible = kind == "task"
	_kind_option.custom_minimum_size.x = 96


func _queue_save() -> void:
	if _loading or _current_id.is_empty():
		return
	_pending_save = true
	_status_label.text = "Editando..."
	_status_label.add_theme_color_override("font_color", UiKit.alpha(UiKit.YELLOW, 0.85))
	_save_timer.start()


func _save_current() -> void:
	_save_timer.stop()
	if _current_id.is_empty() or not _pending_save:
		return
	var kind_index := _kind_option.selected
	var kind: String = KIND_VALUES[kind_index] if kind_index >= 0 and kind_index < KIND_VALUES.size() else "general"
	var fields := {
		"title": _title_edit.text,
		"content": _editor.text,
		"kind": kind
	}
	var warning := ""
	if kind == "day":
		var date_text := _day_date_edit.text.strip_edges()
		if DateUtil.is_valid(date_text):
			fields["date"] = date_text
		else:
			warning = "Data inválida — mantendo a data anterior."
	elif kind == "task":
		if _task_select.item_count > 0 and _task_select.selected >= 0:
			fields["task_id"] = str(_task_select.get_item_metadata(_task_select.selected))
		else:
			fields["kind"] = "general"
	_saving_self = true
	var ok := GameState.update_note(_current_id, fields)
	_saving_self = false
	_pending_save = false
	if ok:
		if warning.is_empty():
			_status_label.text = "Salvo automaticamente ✓"
			_status_label.add_theme_color_override("font_color", UiKit.alpha(UiKit.GREEN, 0.75))
		else:
			_status_label.text = warning
			_status_label.add_theme_color_override("font_color", UiKit.alpha(UiKit.YELLOW, 0.9))
	else:
		_status_label.text = "Não foi possível salvar."
		_status_label.add_theme_color_override("font_color", UiKit.DANGER)
	_refresh_list()


func _on_editor_text_changed() -> void:
	if _loading:
		return
	_preview.text = _editor.text
	_queue_save()


func _on_kind_selected(index: int) -> void:
	if _loading or index < 0 or index >= KIND_VALUES.size():
		return
	var kind: String = KIND_VALUES[index]
	if kind == "task":
		_populate_task_select("")
		if _task_select.item_count == 0:
			# Sem tarefas cadastradas: mantém como anotação geral.
			_kind_option.select(0)
			kind = "general"
			_update_binding_visibility(kind)
			_status_label.text = "Crie uma tarefa antes de vincular uma anotação."
			_status_label.add_theme_color_override("font_color", UiKit.alpha(UiKit.YELLOW, 0.9))
			_queue_save()
			return
	elif kind == "day":
		if not DateUtil.is_valid(_day_date_edit.text.strip_edges()):
			_day_date_edit.text = DateUtil.today()
	_update_binding_visibility(kind)
	_queue_save()


func _on_delete_pressed() -> void:
	if _current_id.is_empty():
		return
	flush_save()
	delete_note_requested.emit(_current_id)


func _create_new_note(kind: String, ref_id: String) -> void:
	flush_save()
	var note: Dictionary
	_saving_self = true
	if kind == "day":
		note = GameState.create_note("day", ref_id if DateUtil.is_valid(ref_id) else DateUtil.today())
	elif kind == "task":
		if GameState.get_task(ref_id).is_empty():
			note = GameState.create_note("general")
		else:
			note = GameState.create_note("task", "", ref_id)
	else:
		note = GameState.create_note("general")
	_saving_self = false
	if not _search_edit.text.is_empty():
		_search_edit.text = ""
	_dirty = false
	_current_id = str(note.id)
	_load_note(GameState.get_note(_current_id))
	_refresh_list()
	_title_edit.grab_focus.call_deferred()
	_title_edit.select_all.call_deferred()


# ---------------------------------------------------------------------------
# Formatação BBCode
# ---------------------------------------------------------------------------

func _last_line_length(text: String) -> int:
	var pos := text.rfind("\n")
	if pos < 0:
		return text.length()
	return text.length() - pos - 1


func _wrap_selection(open_tag: String, close_tag: String, placeholder: String = "texto") -> void:
	if _current_id.is_empty():
		return
	_editor.grab_focus()
	var has_selection := _editor.has_selection()
	var selected_text := _editor.get_selected_text() if has_selection else placeholder
	if selected_text.is_empty():
		selected_text = placeholder
	var from_line := _editor.get_caret_line()
	var from_col := _editor.get_caret_column()
	if has_selection:
		from_line = _editor.get_selection_from_line()
		from_col = _editor.get_selection_from_column()
		_editor.delete_selection()
		_editor.set_caret_line(from_line)
		_editor.set_caret_column(from_col)

	var inserted := open_tag + selected_text + close_tag
	_editor.insert_text_at_caret(inserted)

	# Seleciona o conteúdo interno para o usuário digitar por cima.
	var start_line := from_line + open_tag.count("\n")
	var start_col := _last_line_length(open_tag)
	if open_tag.count("\n") == 0:
		start_col += from_col
	var before := open_tag + selected_text
	var end_line := from_line + before.count("\n")
	var end_col := _last_line_length(before)
	if before.count("\n") == 0:
		end_col += from_col
	_editor.select(start_line, start_col, end_line, end_col)
	_preview.text = _editor.text
	_queue_save()


func _apply_bullet_list() -> void:
	if _current_id.is_empty():
		return
	_editor.grab_focus()
	# No Godot 4.7+ cada item de [ul] é uma linha de texto (sem marcador [*]).
	if _editor.has_selection():
		var selected_text := _editor.get_selected_text()
		var items: Array = []
		for line in selected_text.split("\n"):
			var clean := line.strip_edges()
			if not clean.is_empty():
				items.append(clean)
		if items.is_empty():
			items.append("Item")
		_wrap_raw("[ul]\n", "\n[/ul]", "\n".join(items))
	else:
		_wrap_selection("[ul]\n", "\n[/ul]", "Item")


func _wrap_raw(open_tag: String, close_tag: String, inner: String) -> void:
	_editor.grab_focus()
	var from_line := _editor.get_caret_line()
	var from_col := _editor.get_caret_column()
	if _editor.has_selection():
		from_line = _editor.get_selection_from_line()
		from_col = _editor.get_selection_from_column()
		_editor.delete_selection()
		_editor.set_caret_line(from_line)
		_editor.set_caret_column(from_col)
	_editor.insert_text_at_caret(open_tag + inner + close_tag)
	var before := open_tag + inner
	var start_line := from_line + open_tag.count("\n")
	var start_col := _last_line_length(open_tag)
	if open_tag.count("\n") == 0:
		start_col += from_col
	var end_line := from_line + before.count("\n")
	var end_col := _last_line_length(before)
	if before.count("\n") == 0:
		end_col += from_col
	_editor.select(start_line, start_col, end_line, end_col)
	_preview.text = _editor.text
	_queue_save()


func _open_color_palette(mode: String) -> void:
	UiKit.clear_children(_color_grid)
	_color_title.text = "MARCA-TEXTO" if mode == "highlight" else "COR DO TEXTO"
	var colors: Array = HIGHLIGHT_COLORS if mode == "highlight" else TEXT_COLORS
	_color_grid.columns = colors.size()
	for color_v in colors:
		var color: Color = color_v
		var swatch := Button.new()
		swatch.custom_minimum_size = Vector2(36, 32)
		swatch.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		swatch.tooltip_text = "#" + color.to_html(false).to_upper()
		swatch.add_theme_stylebox_override("normal", UiKit.make_sb(color, Color(1, 1, 1, 0.35), 1, 6, UiKit.alpha(color, 0.45), 5, 0.0, 0.0))
		swatch.add_theme_stylebox_override("hover", UiKit.make_sb(color.lightened(0.15), Color.WHITE, 2, 6, UiKit.alpha(color, 0.65), 8, 0.0, 0.0))
		swatch.add_theme_stylebox_override("pressed", UiKit.make_sb(color, Color.WHITE, 2, 6, Color(0, 0, 0, 0), 0, 0.0, 0.0))
		swatch.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
		swatch.pressed.connect(_on_color_chosen.bind(mode, color))
		_color_grid.add_child(swatch)
	_color_popup.theme = UiKit.theme
	_color_popup.popup_centered(Vector2i(44 + colors.size() * 42, 104))


func _on_color_chosen(mode: String, color: Color) -> void:
	_color_popup.hide()
	var color_hex := "#" + color.to_html(false).to_upper()
	if mode == "highlight":
		_wrap_selection("[bgcolor=%s][color=#06111F]" % color_hex, "[/color][/bgcolor]", "texto destacado")
	else:
		_wrap_selection("[color=%s]" % color_hex, "[/color]", "texto colorido")


func _on_size_selected(index: int) -> void:
	if index < 0 or index >= SIZE_OPTIONS.size():
		return
	var font_size := int(SIZE_OPTIONS[index])
	_wrap_selection("[font_size=%d]" % font_size, "[/font_size]", "texto")
	_size_option.select(2)


func _on_font_selected(index: int) -> void:
	if index < 0 or index >= FONT_KEYS.size():
		return
	var font_key: String = FONT_KEYS[index]
	var path := str(GameState.FONT_FILES.get(font_key, ""))
	if not path.is_empty():
		_wrap_selection("[font=%s]" % path, "[/font]", "texto")
	_sync_editor_font_controls()


func _on_emoji_selected(emoji: String) -> void:
	if _current_id.is_empty():
		return
	_editor.grab_focus()
	_editor.insert_text_at_caret(emoji)
	_preview.text = _editor.text
	_queue_save()


func _on_editor_gui_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and event.ctrl_pressed and not event.echo:
		match event.keycode:
			KEY_B:
				get_viewport().set_input_as_handled()
				_wrap_selection("[b]", "[/b]", "texto")
			KEY_I:
				get_viewport().set_input_as_handled()
				_wrap_selection("[i]", "[/i]", "texto")
			KEY_U:
				get_viewport().set_input_as_handled()
				_wrap_selection("[u]", "[/u]", "texto")


# ---------------------------------------------------------------------------
# Tema e fontes
# ---------------------------------------------------------------------------

func _on_theme_changed() -> void:
	accent = UiKit.accent()
	queue_redraw()
	_sync_editor_font_controls()
	_color_popup.theme = UiKit.theme


func _on_settings_changed() -> void:
	_sync_editor_font_controls()


func _sync_editor_font_controls() -> void:
	if _editor == null:
		return
	var font_name := str(GameState.data.get("settings", {}).get("editor_font", "Inter"))
	var font: Font = UiKit.editor_font(font_name)
	_editor.add_theme_font_override("font", font)
	_preview.add_theme_font_override("normal_font", font)
	var idx := FONT_KEYS.find(font_name)
	if idx >= 0 and _font_option != null:
		_font_option.select(idx)
