extends NeonPanel
## Janela de Status do personagem: avatar, nome, classe, nível, XP, sequência e estatísticas.

signal new_task_requested

const EMOJI_PICKER_SCENE = preload("res://scenes/emoji_picker.tscn")

var _avatar_frame: AvatarFrame
var _name_label: Label
var _name_edit: LineEdit
var _name_edit_btn: Button
var _class_label: Label
var _level_card: NeonPanel
var _level_number: Label
var _level_xp_text: Label
var _xp_percent: Label
var _xp_bar: XpBar
var _flame_label: Label
var _streak_value: Label
var _stat_completed: Label
var _stat_total_xp: Label
var _stat_rate: Label
var _stat_overdue: Label
var _diff_easy: Label
var _diff_medium: Label
var _diff_hard: Label
var _online_dot: Label
var _header_label: Label
var _header_sub: Label
var _new_task_btn: Button

var _emoji_picker: PopupPanel
var _xp_tween: Tween
var _shown_level: int = -1
var _name_editing: bool = false
var _initialized: bool = false


func _ready() -> void:
	custom_minimum_size = Vector2(368, 0)
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	margin_px = 18
	chamfer = 20.0
	bg_alpha = 0.93
	bg_color = Color(0.035, 0.058, 0.13)
	glow_strength = 1.15
	pulse = true
	accent = UiKit.accent()
	super._ready()
	_build()
	_emoji_picker = EMOJI_PICKER_SCENE.instantiate()
	add_child(_emoji_picker)
	_emoji_picker.emoji_selected.connect(_on_avatar_picked)

	GameState.character_changed.connect(_on_character_changed)
	GameState.tasks_changed.connect(_on_data_changed)
	GameState.completions_changed.connect(_on_data_changed)
	GameState.settings_changed.connect(_on_settings_changed)
	GameState.theme_changed.connect(_apply_theme)

	_apply_theme()
	_refresh_identity()
	_refresh_character(false)
	_update_stats()
	_initialized = true
	_play_intro()


func _build() -> void:
	var box := UiKit.make_vbox(8)
	add_child(box)

	# Cabeçalho da janela
	var header := UiKit.make_hbox(8)
	box.add_child(header)
	_header_label = UiKit.make_glow_label("STATUS", 25, UiKit.TEXT, "title_heavy")
	header.add_child(_header_label)
	_header_sub = UiKit.make_label("// JOGADOR", 11, UiKit.DIM, "mono")
	_header_sub.size_flags_vertical = Control.SIZE_SHRINK_END
	header.add_child(_header_sub)
	header.add_child(UiKit.make_spacer())
	_online_dot = UiKit.make_label("●", 11, UiKit.GREEN, "body")
	_online_dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	header.add_child(_online_dot)
	var online_label := UiKit.make_label("ONLINE", 11, UiKit.alpha(UiKit.GREEN, 0.85), "heading_bold")
	online_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	header.add_child(online_label)

	# Identidade: avatar + nome + classe
	var identity := UiKit.make_hbox(14)
	box.add_child(identity)
	_avatar_frame = AvatarFrame.new()
	_avatar_frame.custom_minimum_size = Vector2(100, 100)
	_avatar_frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_avatar_frame.accent = UiKit.accent()
	_avatar_frame.accent2 = UiKit.accent2()
	_avatar_frame.clicked.connect(_on_avatar_clicked)
	identity.add_child(_avatar_frame)

	var id_box := UiKit.make_vbox(1)
	id_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	id_box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	identity.add_child(id_box)

	var name_caption := UiKit.make_section("NOME DO PERSONAGEM", UiKit.DIM, 11)
	id_box.add_child(name_caption)
	var name_row := UiKit.make_hbox(4)
	id_box.add_child(name_row)
	_name_label = UiKit.make_label("Viajante", 21, UiKit.TEXT, "title")
	_name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_name_label.clip_text = true
	_name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_name_label.mouse_filter = Control.MOUSE_FILTER_PASS
	_name_label.tooltip_text = "Clique no lápis para editar o nome"
	name_row.add_child(_name_label)
	_name_edit = LineEdit.new()
	_name_edit.max_length = 24
	_name_edit.visible = false
	_name_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_name_edit.custom_minimum_size = Vector2(0, 32)
	_name_edit.tooltip_text = "Enter para confirmar"
	_name_edit.text_submitted.connect(_on_name_submitted)
	_name_edit.focus_exited.connect(_commit_name)
	name_row.add_child(_name_edit)
	_name_edit_btn = UiKit.make_icon_button("✎", "Editar nome")
	_name_edit_btn.pressed.connect(_begin_name_edit)
	name_row.add_child(_name_edit_btn)

	_class_label = UiKit.make_label("✦ Iniciante", 17, UiKit.accent2(), "heading_bold")
	_class_label.clip_text = true
	_class_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_class_label.tooltip_text = "Sua classe evolui conforme você sobe de nível"
	id_box.add_child(_class_label)
	var id_hint := UiKit.make_label("Classe evolui com o nível", 11, UiKit.DIM)
	id_box.add_child(id_hint)

	# Nível + barra de XP
	_level_card = NeonPanel.new()
	_level_card.accent = UiKit.accent2()
	_level_card.bg_color = Color(0.045, 0.066, 0.16)
	_level_card.bg_alpha = 0.92
	_level_card.margin_px = 12
	_level_card.chamfer = 11.0
	_level_card.glow_strength = 0.6
	_level_card.show_brackets = true
	box.add_child(_level_card)
	var level_box := UiKit.make_vbox(5)
	_level_card.add_child(level_box)

	var level_top := UiKit.make_hbox(8)
	level_box.add_child(level_top)
	var level_caption := UiKit.make_label("NÍVEL", 12, UiKit.accent2(), "heading_bold")
	level_caption.size_flags_vertical = Control.SIZE_SHRINK_END
	level_top.add_child(level_caption)
	_level_number = UiKit.make_glow_label("1", 40, UiKit.TEXT, "title_heavy")
	_level_number.custom_minimum_size = Vector2(44, 0)
	_level_number.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	level_top.add_child(_level_number)
	level_top.add_child(UiKit.make_spacer())
	var xp_right := UiKit.make_vbox(0)
	xp_right.alignment = BoxContainer.ALIGNMENT_CENTER
	level_top.add_child(xp_right)
	var next_caption := UiKit.make_section("PRÓXIMO NÍVEL", UiKit.DIM, 10)
	next_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	xp_right.add_child(next_caption)
	_level_xp_text = UiKit.make_label("0 / 100 XP", 16, UiKit.YELLOW, "body_bold")
	_level_xp_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	xp_right.add_child(_level_xp_text)

	_xp_bar = XpBar.new()
	_xp_bar.custom_minimum_size = Vector2(0, 20)
	_xp_bar.accent = UiKit.accent()
	_xp_bar.accent2 = UiKit.YELLOW
	level_box.add_child(_xp_bar)

	var xp_bottom := UiKit.make_hbox(6)
	level_box.add_child(xp_bottom)
	var xp_hint := UiKit.make_label("Encha a barra para evoluir", 11, UiKit.MUTED)
	xp_hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	xp_bottom.add_child(xp_hint)
	_xp_percent = UiKit.make_label("0%", 11, UiKit.accent(), "mono")
	xp_bottom.add_child(_xp_percent)

	# Sequência (streak)
	var streak_card := NeonPanel.new()
	streak_card.accent = UiKit.MAGENTA
	streak_card.bg_color = Color(0.08, 0.045, 0.13)
	streak_card.bg_alpha = 0.9
	streak_card.margin_px = 10
	streak_card.chamfer = 9.0
	streak_card.glow_strength = 0.45
	streak_card.show_brackets = false
	box.add_child(streak_card)
	var streak_row := UiKit.make_hbox(10)
	streak_card.add_child(streak_row)
	_flame_label = UiKit.make_emoji("🔥", 25)
	_flame_label.custom_minimum_size = Vector2(30, 0)
	_flame_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	streak_row.add_child(_flame_label)
	var streak_texts := UiKit.make_vbox(0)
	streak_texts.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	streak_row.add_child(streak_texts)
	_streak_value = UiKit.make_label("0 dias", 20, UiKit.MAGENTA, "heading_bold")
	streak_texts.add_child(_streak_value)
	var streak_caption := UiKit.make_label("sequência de dias", 11, UiKit.MUTED)
	streak_texts.add_child(streak_caption)
	streak_row.add_child(UiKit.make_spacer())
	var streak_side := UiKit.make_label("MANTENHA\nO RITMO", 11, UiKit.alpha(UiKit.MAGENTA, 0.75), "heading_bold")
	streak_side.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	streak_side.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	streak_row.add_child(streak_side)

	# Estatísticas
	var stats_header := UiKit.make_hbox(8)
	box.add_child(stats_header)
	stats_header.add_child(UiKit.make_section("ESTATÍSTICAS", UiKit.MUTED, 12))
	var stats_line := UiKit.make_divider(UiKit.alpha(UiKit.BORDER, 0.8))
	stats_line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stats_line.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	stats_header.add_child(stats_line)

	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 7)
	grid.add_theme_constant_override("v_separation", 7)
	box.add_child(grid)

	var tile_completed := _make_stat_tile("✓", "CONCLUÍDAS", UiKit.GREEN)
	_stat_completed = tile_completed.value
	grid.add_child(tile_completed.root)
	var tile_xp := _make_stat_tile("⚡", "XP TOTAL", UiKit.YELLOW)
	_stat_total_xp = tile_xp.value
	grid.add_child(tile_xp.root)
	var tile_rate := _make_stat_tile("◎", "TAXA DE CONCLUSÃO", UiKit.accent())
	_stat_rate = tile_rate.value
	grid.add_child(tile_rate.root)
	var tile_overdue := _make_stat_tile("!", "ATRASADAS", UiKit.MAGENTA)
	_stat_overdue = tile_overdue.value
	grid.add_child(tile_overdue.root)

	# Tarefas por dificuldade
	var diff_card := PanelContainer.new()
	var diff_sb := StyleBoxFlat.new()
	diff_sb.bg_color = Color(0.045, 0.07, 0.14, 0.85)
	diff_sb.border_color = UiKit.alpha(UiKit.BORDER, 0.9)
	diff_sb.set_border_width_all(1)
	diff_sb.set_corner_radius_all(4)
	diff_sb.content_margin_left = 8.0
	diff_sb.content_margin_right = 8.0
	diff_sb.content_margin_top = 6.0
	diff_sb.content_margin_bottom = 6.0
	diff_card.add_theme_stylebox_override("panel", diff_sb)
	diff_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(diff_card)
	var diff_row := UiKit.make_hbox(4)
	diff_card.add_child(diff_row)
	_diff_easy = _add_difficulty_column(diff_row, "FÁCIL", UiKit.GREEN, false)
	_add_vertical_separator(diff_row)
	_diff_medium = _add_difficulty_column(diff_row, "MÉDIO", UiKit.YELLOW, false)
	_add_vertical_separator(diff_row)
	_diff_hard = _add_difficulty_column(diff_row, "DIFÍCIL", UiKit.MAGENTA, false)

	# Botão principal
	box.add_child(UiKit.make_spacer(false, true))
	_new_task_btn = UiKit.make_button("＋  NOVA TAREFA", "PrimaryButton")
	_new_task_btn.custom_minimum_size = Vector2(0, 46)
	_new_task_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_new_task_btn.tooltip_text = "Criar uma nova tarefa ou hábito"
	_new_task_btn.pressed.connect(func() -> void: new_task_requested.emit())
	box.add_child(_new_task_btn)


func _make_stat_tile(icon_text: String, caption: String, icon_color: Color) -> Dictionary:
	var panel := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.055, 0.085, 0.175, 0.82)
	sb.border_color = UiKit.alpha(icon_color, 0.28)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(4)
	sb.content_margin_left = 9.0
	sb.content_margin_right = 8.0
	sb.content_margin_top = 6.0
	sb.content_margin_bottom = 6.0
	panel.add_theme_stylebox_override("panel", sb)
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var row := UiKit.make_hbox(7)
	panel.add_child(row)
	var icon := UiKit.make_label(icon_text, 17, icon_color, "body_bold")
	icon.custom_minimum_size = Vector2(18, 0)
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(icon)
	var texts := UiKit.make_vbox(0)
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(texts)
	var cap := UiKit.make_section(caption, UiKit.MUTED, 10)
	cap.clip_text = true
	texts.add_child(cap)
	var value := UiKit.make_label("0", 19, UiKit.TEXT, "heading_bold")
	value.clip_text = true
	texts.add_child(value)
	return {"root": panel, "value": value}


func _add_difficulty_column(row: HBoxContainer, caption: String, color: Color, _unused: bool) -> Label:
	var col := UiKit.make_vbox(0)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(col)
	var cap := UiKit.make_section(caption, UiKit.alpha(color, 0.9), 10)
	cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(cap)
	var value := UiKit.make_label("0", 18, color, "heading_bold")
	value.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(value)
	return value


func _add_vertical_separator(row: HBoxContainer) -> void:
	var sep := VSeparator.new()
	var line := StyleBoxLine.new()
	line.color = UiKit.alpha(UiKit.BORDER, 0.9)
	line.thickness = 1
	line.vertical = true
	sep.add_theme_stylebox_override("separator", line)
	sep.custom_minimum_size.x = 10
	row.add_child(sep)


# ---------------------------------------------------------------------------
# Atualizações
# ---------------------------------------------------------------------------

func _apply_theme() -> void:
	var ac := UiKit.accent()
	var ac2 := UiKit.accent2()
	set_accent(ac)
	if _level_card != null:
		_level_card.set_accent(ac2)
		_level_card.queue_redraw()
	_xp_bar.accent = ac
	_xp_bar.accent2 = UiKit.YELLOW
	if _avatar_frame != null:
		_avatar_frame.accent = ac
		_avatar_frame.accent2 = ac2
	_header_label.add_theme_color_override("font_color", UiKit.alpha(ac, 0.95))
	_header_label.add_theme_color_override("font_outline_color", UiKit.alpha(ac, 0.3))
	_class_label.add_theme_color_override("font_color", ac2)
	_xp_percent.add_theme_color_override("font_color", ac)
	_xp_bar.queue_redraw()
	queue_redraw()


func _refresh_identity() -> void:
	var ch: Dictionary = GameState.data.character
	_name_label.text = str(ch.name)
	_avatar_frame.set_avatar(str(ch.avatar))
	_avatar_frame.accent = UiKit.accent()
	_avatar_frame.accent2 = UiKit.accent2()


func _refresh_character(animate: bool = true) -> void:
	var prog := GameState.get_level_progress()
	var new_level := int(prog.level)
	var new_ratio := float(prog.ratio)
	var leveled_up := _shown_level >= 0 and new_level > _shown_level

	_level_number.text = "%d" % new_level
	_class_label.text = "✦ " + GameState.title_for_level(new_level)
	_level_xp_text.text = "%d / %d XP" % [int(prog.xp), int(prog.needed)]
	_xp_percent.text = "%d%%" % int(round(new_ratio * 100.0))

	if not animate:
		if _xp_tween != null and _xp_tween.is_valid():
			_xp_tween.kill()
		_xp_bar.ratio = new_ratio
	else:
		if _xp_tween != null and _xp_tween.is_valid():
			_xp_tween.kill()
		_xp_tween = create_tween()
		if leveled_up:
			_xp_tween.tween_property(_xp_bar, "ratio", 1.0, 0.32).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			_xp_tween.tween_callback(func() -> void: _xp_bar.ratio = 0.0)
			_xp_tween.tween_property(_xp_bar, "ratio", new_ratio, 0.65).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
			_level_card.flash_success()
			_pop_control(_level_number, 1.4)
			_pop_control(_level_xp_text, 1.12)
		else:
			_xp_tween.tween_property(_xp_bar, "ratio", new_ratio, 0.85).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
			if new_level < _shown_level:
				_pop_control(_level_number, 1.15)

	_shown_level = new_level


func _pop_control(ctrl: Control, amount: float = 1.3) -> void:
	await get_tree().process_frame
	if not is_instance_valid(ctrl):
		return
	ctrl.pivot_offset = ctrl.size * 0.5
	ctrl.scale = Vector2(amount, amount)
	var tw := create_tween()
	tw.tween_property(ctrl, "scale", Vector2.ONE, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _update_stats() -> void:
	var stats := GameState.get_stats()
	_stat_completed.text = str(int(stats.completed))
	_stat_total_xp.text = str(int(stats.total_xp))
	_stat_rate.text = "%d%%" % int(stats.rate)
	_stat_overdue.text = str(int(stats.overdue))
	var by_diff: Dictionary = stats.by_difficulty
	_diff_easy.text = str(int(by_diff.get("easy", 0)))
	_diff_medium.text = str(int(by_diff.get("medium", 0)))
	_diff_hard.text = str(int(by_diff.get("hard", 0)))
	var streak := int(stats.streak)
	_streak_value.text = "1 dia" if streak == 1 else "%d dias" % streak


func _on_character_changed() -> void:
	_refresh_identity()
	_refresh_character(true)
	_update_stats()


func _on_data_changed() -> void:
	_update_stats()


func _on_settings_changed() -> void:
	_refresh_character(false)
	_update_stats()


func _play_intro() -> void:
	var prog := GameState.get_level_progress()
	_xp_bar.ratio = 0.0
	_xp_bar.animate_to(float(prog.ratio), 1.0, 0.45)
	_loop_online_dot()
	_loop_flame()


func _loop_online_dot() -> void:
	var tw := create_tween().set_loops()
	tw.tween_property(_online_dot, "modulate:a", 0.25, 0.7).set_trans(Tween.TRANS_SINE)
	tw.tween_property(_online_dot, "modulate:a", 1.0, 0.7).set_trans(Tween.TRANS_SINE)


func _loop_flame() -> void:
	_flame_label.pivot_offset = Vector2(15, 15)
	var tw := create_tween().set_loops()
	tw.tween_property(_flame_label, "scale", Vector2(1.12, 1.12), 0.75).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(_flame_label, "scale", Vector2.ONE, 0.75).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


# ---------------------------------------------------------------------------
# Nome e avatar
# ---------------------------------------------------------------------------

func _begin_name_edit() -> void:
	_name_editing = true
	_name_edit.text = str(GameState.data.character.name)
	_name_label.visible = false
	_name_edit_btn.visible = false
	_name_edit.visible = true
	_name_edit.grab_focus()
	_name_edit.select_all()


func _on_name_submitted(_new_text: String) -> void:
	_commit_name()


func _commit_name() -> void:
	if not _name_editing:
		return
	_name_editing = false
	GameState.set_character_name(_name_edit.text)
	_name_edit.visible = false
	_name_edit_btn.visible = true
	_name_label.visible = true
	_refresh_identity()


func _on_avatar_clicked() -> void:
	_emoji_picker.open(str(GameState.data.character.avatar))


func _on_avatar_picked(emoji: String) -> void:
	GameState.set_character_avatar(emoji)
