extends NeonPanel
## Configurações: identidade, som, valores de XP, tema, fonte do editor e dados do save.

signal reset_requested

const EMOJI_PICKER_SCENE = preload("res://scenes/emoji_picker.tscn")
const ACCENT_KEYS := ["ciano", "roxo", "magenta", "verde", "amarelo"]
const FONT_ORDER := ["Inter", "Orbitron", "Rajdhani", "JetBrains Mono"]
const XP_KEYS := ["xp_easy", "xp_medium", "xp_hard"]

var _identity_panel: NeonPanel
var _appearance_panel: NeonPanel
var _xp_card: NeonPanel
var _data_card: NeonPanel

var _avatar_frame: AvatarFrame
var _name_edit: LineEdit
var _name_save_btn: Button
var _name_hint: Label
var _name_timer: Timer
var _sound_check: CheckButton
var _sound_test_btn: Button
var _xp_spins: Dictionary = {}
var _accent_option: OptionButton
var _accent_swatch: ColorRect
var _font_option: OptionButton
var _font_sample: Label
var _font_hint: Label
var _export_btn: Button
var _import_btn: Button
var _reset_btn: Button
var _data_status: Label
var _emoji_picker: PopupPanel
var _file_dialog: FileDialog

var _loading: bool = false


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
	_build()

	_emoji_picker = EMOJI_PICKER_SCENE.instantiate()
	add_child(_emoji_picker)
	_emoji_picker.emoji_selected.connect(_on_avatar_picked)

	_name_timer = Timer.new()
	_name_timer.one_shot = true
	_name_timer.wait_time = 0.65
	_name_timer.timeout.connect(func() -> void: _commit_name(false))
	add_child(_name_timer)

	GameState.data_reloaded.connect(_on_external_reload)
	GameState.theme_changed.connect(_on_theme_changed)
	refresh()


# ---------------------------------------------------------------------------
# Construção
# ---------------------------------------------------------------------------

func _build() -> void:
	var root_box := UiKit.make_vbox(10)
	add_child(root_box)

	var header := UiKit.make_hbox(10)
	root_box.add_child(header)
	var title_box := UiKit.make_vbox(1)
	title_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title_box)
	title_box.add_child(UiKit.make_glow_label("CONFIGURAÇÕES", 23, UiKit.TEXT, "title"))
	title_box.add_child(UiKit.make_label("Ajuste o painel, as recompensas e os seus dados locais", 12, UiKit.MUTED))
	var sys_label := UiKit.make_label("SYS.CONFIG", 11, UiKit.DIM, "mono")
	sys_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	header.add_child(sys_label)

	root_box.add_child(UiKit.make_divider(UiKit.alpha(UiKit.accent(), 0.25)))

	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root_box.add_child(scroll)

	var margin := UiKit.make_margin(2, 2, 8, 2)
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(margin)
	var content := UiKit.make_vbox(10)
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	margin.add_child(content)

	_build_identity_section(content)
	_build_sound_section(content)
	_build_xp_section(content)
	_build_appearance_section(content)
	_build_data_section(content)

	var footer := UiKit.make_label("STATUS WINDOW · todos os dados ficam somente neste computador", 11, UiKit.DIM, "mono")
	footer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	content.add_child(footer)


func _make_section(parent: VBoxContainer, title: String, subtitle: String, color: Color) -> Dictionary:
	var panel := NeonPanel.new()
	panel.accent = color
	panel.bg_color = Color(0.04, 0.062, 0.135)
	panel.bg_alpha = 0.88
	panel.margin_px = 14
	panel.chamfer = 10.0
	panel.glow_strength = 0.5
	panel.show_brackets = false
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(panel)
	var box := UiKit.make_vbox(8)
	panel.add_child(box)
	var head := UiKit.make_hbox(8)
	box.add_child(head)
	var heading := UiKit.make_section(title, color.lightened(0.15), 13)
	head.add_child(heading)
	head.add_child(UiKit.make_spacer())
	var sub := UiKit.make_label(subtitle, 11, UiKit.DIM)
	sub.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(sub)
	return {"panel": panel, "box": box, "heading": heading}


func _build_identity_section(parent: VBoxContainer) -> void:
	var section := _make_section(parent, "IDENTIDADE", "nome e avatar do personagem", UiKit.accent())
	_identity_panel = section.panel
	var box: VBoxContainer = section.box

	var row := UiKit.make_hbox(12)
	box.add_child(row)
	_avatar_frame = AvatarFrame.new()
	_avatar_frame.custom_minimum_size = Vector2(76, 76)
	_avatar_frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_avatar_frame.clicked.connect(_on_avatar_clicked)
	row.add_child(_avatar_frame)

	var fields := UiKit.make_vbox(4)
	fields.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fields.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(fields)
	fields.add_child(UiKit.make_section("NOME DO PERSONAGEM", UiKit.MUTED, 11))
	var name_row := UiKit.make_hbox(6)
	fields.add_child(name_row)
	_name_edit = LineEdit.new()
	_name_edit.placeholder_text = "Nome do personagem"
	_name_edit.max_length = 24
	_name_edit.custom_minimum_size = Vector2(160, 36)
	_name_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_name_edit.text_submitted.connect(func(_t: String) -> void: _commit_name(true))
	_name_edit.focus_exited.connect(func() -> void: _commit_name(true))
	_name_edit.text_changed.connect(_on_name_typed)
	name_row.add_child(_name_edit)
	_name_save_btn = UiKit.make_button("SALVAR", "MiniButton")
	_name_save_btn.custom_minimum_size = Vector2(76, 36)
	_name_save_btn.pressed.connect(func() -> void: _commit_name(true))
	name_row.add_child(_name_save_btn)
	_name_hint = UiKit.make_label("Clique no avatar para trocar o emoji. O nome também pode ser editado na janela de status.", 11, UiKit.DIM)
	_name_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	fields.add_child(_name_hint)


func _build_sound_section(parent: VBoxContainer) -> void:
	var section := _make_section(parent, "SOM", "efeitos de clique, conclusão e level up", UiKit.GREEN)
	var box: VBoxContainer = section.box
	var row := UiKit.make_hbox(10)
	box.add_child(row)
	var text := UiKit.make_vbox(1)
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(text)
	text.add_child(UiKit.make_label("Efeitos sonoros", 15, UiKit.TEXT, "body_medium"))
	text.add_child(UiKit.make_label("Os sons são sintetizados pelo próprio app, sem arquivos externos.", 12, UiKit.MUTED))
	_sound_check = CheckButton.new()
	_sound_check.text = "Sons ativados"
	_sound_check.custom_minimum_size = Vector2(154, 34)
	_sound_check.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_sound_check.toggled.connect(_on_sound_toggled)
	row.add_child(_sound_check)
	_sound_test_btn = UiKit.make_button("TESTAR", "MiniButton")
	_sound_test_btn.custom_minimum_size = Vector2(72, 34)
	_sound_test_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_sound_test_btn.tooltip_text = "Tocar o som de tarefa concluída"
	_sound_test_btn.pressed.connect(func() -> void: Sfx.play("complete"))
	row.add_child(_sound_test_btn)


func _build_xp_section(parent: VBoxContainer) -> void:
	var section := _make_section(parent, "RECOMPENSAS DE XP", "quanto vale cada dificuldade", UiKit.YELLOW)
	_xp_card = section.panel
	var box: VBoxContainer = section.box

	var row := UiKit.make_hbox(10)
	box.add_child(row)
	var configs := [
		{"key": "xp_easy", "label": "FÁCIL", "color": UiKit.GREEN},
		{"key": "xp_medium", "label": "MÉDIO", "color": UiKit.YELLOW},
		{"key": "xp_hard", "label": "DIFÍCIL", "color": UiKit.MAGENTA}
	]
	for cfg in configs:
		var col := UiKit.make_vbox(3)
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(col)
		col.add_child(UiKit.make_section(str(cfg.label), cfg.color, 11))
		var spin_row := UiKit.make_hbox(5)
		col.add_child(spin_row)
		var dot := UiKit.make_label("●", 12, cfg.color, "body")
		dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		spin_row.add_child(dot)
		var spin := SpinBox.new()
		spin.min_value = 1
		spin.max_value = 9999
		spin.step = 1
		spin.rounded = true
		spin.value = 10
		spin.custom_minimum_size = Vector2(96, 34)
		spin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		spin.get_line_edit().alignment = HORIZONTAL_ALIGNMENT_CENTER
		spin.get_line_edit().select_all_on_focus = true
		spin.value_changed.connect(_on_xp_changed.bind(str(cfg.key)))
		spin_row.add_child(spin)
		_xp_spins[cfg.key] = spin
		spin_row.add_child(UiKit.make_label("XP", 12, UiKit.MUTED, "mono"))

	var hint := UiKit.make_label("O novo valor vale para as próximas conclusões. O XP já ganho não muda.", 11, UiKit.DIM)
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(hint)


func _build_appearance_section(parent: VBoxContainer) -> void:
	var section := _make_section(parent, "APARÊNCIA", "tema de cor e fonte padrão do editor", UiKit.accent2())
	_appearance_panel = section.panel
	var box: VBoxContainer = section.box

	var row := UiKit.make_hbox(12)
	box.add_child(row)

	var accent_col := UiKit.make_vbox(4)
	accent_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(accent_col)
	accent_col.add_child(UiKit.make_section("TEMA DE COR PRINCIPAL", UiKit.MUTED, 11))
	var accent_row := UiKit.make_hbox(6)
	accent_col.add_child(accent_row)
	_accent_swatch = ColorRect.new()
	_accent_swatch.custom_minimum_size = Vector2(22, 34)
	_accent_swatch.color = UiKit.accent()
	_accent_swatch.mouse_filter = Control.MOUSE_FILTER_IGNORE
	accent_row.add_child(_accent_swatch)
	_accent_option = OptionButton.new()
	_accent_option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_accent_option.custom_minimum_size = Vector2(0, 34)
	_accent_option.tooltip_text = "Cor de destaque do painel, botões e barra de XP"
	for key in ACCENT_KEYS:
		_accent_option.add_item(str(GameState.ACCENT_NAMES[key]))
	_accent_option.item_selected.connect(_on_accent_selected)
	accent_row.add_child(_accent_option)

	var font_col := UiKit.make_vbox(4)
	font_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(font_col)
	font_col.add_child(UiKit.make_section("FONTE PADRÃO DO EDITOR", UiKit.MUTED, 11))
	_font_option = OptionButton.new()
	_font_option.custom_minimum_size = Vector2(0, 34)
	_font_option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_font_option.tooltip_text = "Fonte usada no editor e na prévia das anotações"
	for font_name in FONT_ORDER:
		_font_option.add_item(font_name)
	_font_option.item_selected.connect(_on_font_selected)
	font_col.add_child(_font_option)

	var preview_row := UiKit.make_hbox(8)
	box.add_child(preview_row)
	_font_sample = UiKit.make_label("Aa Bb 123 — A disciplina constrói o impossível.", 15, UiKit.TEXT, "body")
	_font_sample.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_font_sample.clip_text = true
	preview_row.add_child(_font_sample)
	_font_hint = UiKit.make_label("", 11, UiKit.DIM, "mono")
	preview_row.add_child(_font_hint)


func _build_data_section(parent: VBoxContainer) -> void:
	var section := _make_section(parent, "DADOS DO JOGADOR", "save local em JSON", UiKit.MAGENTA)
	_data_card = section.panel
	var box: VBoxContainer = section.box

	var save_row := UiKit.make_hbox(8)
	box.add_child(save_row)
	_export_btn = UiKit.make_button("⬇  EXPORTAR SAVE", "GhostButton")
	_export_btn.custom_minimum_size = Vector2(170, 38)
	_export_btn.tooltip_text = "Salvar uma cópia do save em um arquivo JSON"
	_export_btn.pressed.connect(_open_export_dialog)
	save_row.add_child(_export_btn)
	_import_btn = UiKit.make_button("⬆  IMPORTAR SAVE", "GhostButton")
	_import_btn.custom_minimum_size = Vector2(170, 38)
	_import_btn.tooltip_text = "Carregar um save exportado anteriormente"
	_import_btn.pressed.connect(_open_import_dialog)
	save_row.add_child(_import_btn)
	var path_label := UiKit.make_label("user://save_data.json", 11, UiKit.DIM, "mono")
	path_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	path_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	path_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	path_label.clip_text = true
	save_row.add_child(path_label)

	_data_status = UiKit.make_wrapped_label("", 12, UiKit.MUTED)
	_data_status.visible = false
	box.add_child(_data_status)

	box.add_child(UiKit.make_divider(UiKit.alpha(UiKit.MAGENTA, 0.25)))

	var danger_row := UiKit.make_hbox(10)
	box.add_child(danger_row)
	var danger_text := UiKit.make_vbox(1)
	danger_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	danger_text.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	danger_row.add_child(danger_text)
	danger_text.add_child(UiKit.make_label("Apagar todos os dados", 15, UiKit.TEXT, "body_medium"))
	danger_text.add_child(UiKit.make_label("Remove personagem, tarefas, XP, histórico e anotações. Não pode ser desfeito.", 12, UiKit.MUTED))
	_reset_btn = UiKit.make_button("APAGAR TUDO", "DangerButton")
	_reset_btn.custom_minimum_size = Vector2(136, 38)
	_reset_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_reset_btn.pressed.connect(func() -> void: reset_requested.emit())
	danger_row.add_child(_reset_btn)


# ---------------------------------------------------------------------------
# Sincronização com o estado
# ---------------------------------------------------------------------------

func refresh() -> void:
	if _name_edit == null or not is_inside_tree():
		return
	_loading = true
	var ch: Dictionary = GameState.data.character
	_name_edit.text = str(ch.name)
	_avatar_frame.set_avatar(str(ch.avatar))
	_avatar_frame.accent = UiKit.accent()
	_avatar_frame.accent2 = UiKit.accent2()
	_sound_check.button_pressed = bool(GameState.data.settings.sound)
	_sound_check.text = "Sons ativados" if bool(GameState.data.settings.sound) else "Sons desativados"
	for key in XP_KEYS:
		(_xp_spins[key] as SpinBox).value = int(GameState.data.settings[key])
	var accent_index := ACCENT_KEYS.find(str(GameState.data.settings.accent))
	_accent_option.select(max(0, accent_index))
	var font_index := FONT_ORDER.find(str(GameState.data.settings.editor_font))
	_font_option.select(max(0, font_index))
	_apply_theme_colors()
	_sync_font_preview()
	_loading = false


func _apply_theme_colors() -> void:
	var ac := UiKit.accent()
	var ac2 := UiKit.accent2()
	accent = ac
	queue_redraw()
	_identity_panel.accent = ac
	_identity_panel.queue_redraw()
	_appearance_panel.accent = ac2
	_appearance_panel.queue_redraw()
	_avatar_frame.accent = ac
	_avatar_frame.accent2 = ac2
	_accent_swatch.color = ac
	# Atualiza o cabeçalho e os textos de destaque das seções.
	if _identity_panel.get_child_count() > 0:
		var box := _identity_panel.get_child(0)
		if box.get_child_count() > 0 and box.get_child(0) is HBoxContainer:
			var head := box.get_child(0)
			if head.get_child_count() > 0 and head.get_child(0) is Label:
				(head.get_child(0) as Label).add_theme_color_override("font_color", ac.lightened(0.15))
	if _appearance_panel.get_child_count() > 0:
		var box2 := _appearance_panel.get_child(0)
		if box2.get_child_count() > 0 and box2.get_child(0) is HBoxContainer:
			var head2 := box2.get_child(0)
			if head2.get_child_count() > 0 and head2.get_child(0) is Label:
				(head2.get_child(0) as Label).add_theme_color_override("font_color", ac2.lightened(0.15))


func _sync_font_preview() -> void:
	var font_name := str(GameState.data.settings.editor_font)
	_font_sample.add_theme_font_override("font", UiKit.editor_font(font_name))
	_font_hint.text = "editor: %s" % font_name


func _on_external_reload() -> void:
	refresh()
	show_status("Dados atualizados.", UiKit.MUTED)


func _on_theme_changed() -> void:
	_apply_theme_colors()


# ---------------------------------------------------------------------------
# Identidade e som
# ---------------------------------------------------------------------------

func _on_name_typed(_text: String) -> void:
	if _loading:
		return
	_name_timer.start()


func _commit_name(update_ui: bool) -> void:
	if _loading:
		return
	_name_timer.stop()
	var clean := _name_edit.text.strip_edges()
	if clean.is_empty():
		_name_hint.text = "O nome não pode ficar vazio. Digite ao menos uma letra."
		_name_hint.add_theme_color_override("font_color", UiKit.YELLOW)
		if update_ui:
			_name_edit.text = str(GameState.data.character.name)
			_restore_name_hint()
		return
	var changed := clean != str(GameState.data.character.name)
	if changed:
		GameState.set_character_name(clean)
		_name_hint.text = "Nome atualizado ✓"
		_name_hint.add_theme_color_override("font_color", UiKit.alpha(UiKit.GREEN, 0.85))
		get_tree().create_timer(1.6).timeout.connect(_restore_name_hint)
	else:
		_restore_name_hint()
	if update_ui and (changed or clean != _name_edit.text):
		_name_edit.text = str(GameState.data.character.name)


func _restore_name_hint() -> void:
	if not is_instance_valid(_name_hint):
		return
	_name_hint.text = "Clique no avatar para trocar o emoji. O nome também pode ser editado na janela de status."
	_name_hint.add_theme_color_override("font_color", UiKit.DIM)


func _on_avatar_clicked() -> void:
	_emoji_picker.open(str(GameState.data.character.avatar))


func _on_avatar_picked(emoji: String) -> void:
	GameState.set_character_avatar(emoji)
	_avatar_frame.set_avatar(emoji)


func _on_sound_toggled(pressed: bool) -> void:
	_sound_check.text = "Sons ativados" if pressed else "Sons desativados"
	if _loading:
		return
	GameState.update_settings({"sound": pressed})
	if pressed:
		Sfx.play("open")


func _on_xp_changed(value: float, key: String) -> void:
	if _loading:
		return
	GameState.update_settings({key: int(value)})


# ---------------------------------------------------------------------------
# Aparência
# ---------------------------------------------------------------------------

func _on_accent_selected(index: int) -> void:
	if _loading or index < 0 or index >= ACCENT_KEYS.size():
		return
	GameState.update_settings({"accent": str(ACCENT_KEYS[index])})
	_apply_theme_colors()


func _on_font_selected(index: int) -> void:
	if _loading or index < 0 or index >= FONT_ORDER.size():
		return
	GameState.update_settings({"editor_font": str(FONT_ORDER[index])})
	_sync_font_preview()


# ---------------------------------------------------------------------------
# Exportar, importar e apagar
# ---------------------------------------------------------------------------

func _documents_dir() -> String:
	var docs := OS.get_system_dir(OS.SYSTEM_DIR_DOCUMENTS)
	if docs.is_empty():
		return OS.get_user_data_dir()
	return docs


func _open_export_dialog() -> void:
	var dlg := _make_file_dialog("Exportar save", FileDialog.FILE_MODE_SAVE_FILE)
	dlg.current_file = "status_window_save.json"
	dlg.file_selected.connect(func(path: String) -> void:
		_on_export_selected(path)
		dlg.queue_free()
	)
	dlg.canceled.connect(func() -> void: dlg.queue_free())
	dlg.popup_centered_ratio(0.72)
	_file_dialog = dlg


func _open_import_dialog() -> void:
	var dlg := _make_file_dialog("Importar save", FileDialog.FILE_MODE_OPEN_FILE)
	dlg.file_selected.connect(func(path: String) -> void:
		_on_import_selected(path)
		dlg.queue_free()
	)
	dlg.canceled.connect(func() -> void: dlg.queue_free())
	dlg.popup_centered_ratio(0.72)
	_file_dialog = dlg


func _make_file_dialog(title: String, mode: int) -> FileDialog:
	var dlg := FileDialog.new()
	dlg.title = title
	dlg.file_mode = mode
	dlg.access = FileDialog.ACCESS_FILESYSTEM
	dlg.filters = PackedStringArray(["*.json ; Arquivo JSON do Status Window"])
	dlg.current_dir = _documents_dir()
	dlg.use_native_dialog = false
	dlg.theme = UiKit.theme
	dlg.unresizable = false
	add_child(dlg)
	return dlg


func _on_export_selected(path: String) -> void:
	var ok := GameState.export_save(path)
	if ok:
		show_status("Save exportado com sucesso para: %s" % path, UiKit.GREEN)
	else:
		show_status("Não foi possível exportar o save para o caminho escolhido.", UiKit.DANGER)


func _on_import_selected(path: String) -> void:
	var result := GameState.import_save(path)
	if bool(result.get("ok", false)):
		refresh()
		show_status("Save importado com sucesso. Seus dados foram substituídos.", UiKit.GREEN)
	else:
		show_status(str(result.get("message", "Não foi possível importar o save.")), UiKit.DANGER)


func show_status(message: String, color: Color) -> void:
	if _data_status == null:
		return
	_data_status.text = message
	_data_status.add_theme_color_override("font_color", color)
	_data_status.visible = true
