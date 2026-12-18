extends Control
## Janela flutuante de recompensa: informa o XP ganho e permite desfazer a conclusão.

signal undo_requested(task_id: String, date: String)

var _panel: NeonPanel
var _emoji_label: Label
var _title_label: Label
var _xp_label: Label
var _level_note: Label
var _caption: Label
var _undo_btn: Button
var _hide_timer: Timer
var _tween: Tween
var _task_id: String = ""
var _date: String = ""


func _ready() -> void:
	visible = false
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 60
	_build()


func _build() -> void:
	_panel = NeonPanel.new()
	_panel.custom_minimum_size = Vector2(470, 0)
	_panel.anchor_left = 0.5
	_panel.anchor_right = 0.5
	_panel.anchor_top = 0.0
	_panel.anchor_bottom = 0.0
	_panel.offset_left = -235.0
	_panel.offset_right = 235.0
	_panel.offset_top = 68.0
	_panel.offset_bottom = 68.0
	_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_panel.grow_vertical = Control.GROW_DIRECTION_END
	_panel.margin_px = 14
	_panel.chamfer = 14.0
	_panel.glow_strength = 1.3
	_panel.pulse = true
	_panel.bg_alpha = 0.97
	_panel.bg_color = Color(0.03, 0.055, 0.12)
	_panel.accent = UiKit.GREEN
	_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_panel)

	var row := UiKit.make_hbox(12)
	_panel.add_child(row)

	var icon_frame := PanelContainer.new()
	icon_frame.custom_minimum_size = Vector2(52, 52)
	var sb := StyleBoxFlat.new()
	sb.bg_color = UiKit.alpha(UiKit.GREEN, 0.12)
	sb.border_color = UiKit.alpha(UiKit.GREEN, 0.7)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(7)
	sb.shadow_color = UiKit.alpha(UiKit.GREEN, 0.4)
	sb.shadow_size = 8
	icon_frame.add_theme_stylebox_override("panel", sb)
	icon_frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	icon_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_emoji_label = UiKit.make_emoji("✅", 26)
	icon_frame.add_child(_emoji_label)
	row.add_child(icon_frame)

	var texts := UiKit.make_vbox(1)
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(texts)
	_caption = UiKit.make_section("MISSÃO CONCLUÍDA", UiKit.GREEN, 12)
	texts.add_child(_caption)
	_title_label = UiKit.make_label("Tarefa", 17, UiKit.TEXT, "heading_bold")
	_title_label.clip_text = true
	_title_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	texts.add_child(_title_label)
	var gain_row := UiKit.make_hbox(9)
	texts.add_child(gain_row)
	_xp_label = UiKit.make_label("+25 XP", 21, UiKit.YELLOW, "title")
	gain_row.add_child(_xp_label)
	_level_note = UiKit.make_label("", 12, UiKit.GREEN, "heading_bold")
	_level_note.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	gain_row.add_child(_level_note)

	_undo_btn = UiKit.make_button("DESFAZER", "MiniButton")
	_undo_btn.custom_minimum_size = Vector2(92, 34)
	_undo_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_undo_btn.tooltip_text = "Desfazer a conclusão e devolver o XP"
	_undo_btn.pressed.connect(_on_undo_pressed)
	row.add_child(_undo_btn)

	_hide_timer = Timer.new()
	_hide_timer.one_shot = true
	_hide_timer.wait_time = 4.5
	_hide_timer.timeout.connect(_hide_popup)
	add_child(_hide_timer)


func show_reward(record: Dictionary, xp_gain: int, levels_gained: int) -> void:
	_task_id = str(record.get("task_id", ""))
	_date = str(record.get("date", ""))
	_emoji_label.text = str(record.get("emoji", "✅"))
	_caption.text = "MISSÃO CONCLUÍDA"
	_caption.add_theme_color_override("font_color", UiKit.GREEN)
	_title_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	_title_label.clip_text = true
	_title_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_title_label.custom_minimum_size.x = 0
	_title_label.text = str(record.get("title", "Tarefa"))
	_xp_label.visible = true
	_xp_label.text = "+%d XP" % xp_gain
	if levels_gained > 0:
		_level_note.text = "NÍVEL +%d!" % levels_gained
		_level_note.visible = true
	else:
		_level_note.visible = false
	_undo_btn.visible = true
	_panel.accent = UiKit.GREEN
	_panel.queue_redraw()
	_animate_in(4.5)


func show_notice(message: String, notice_color: Color = Color(1.0, 0.180, 0.604)) -> void:
	_task_id = ""
	_date = ""
	_emoji_label.text = "⚠️"
	_caption.text = "AVISO DO SISTEMA"
	_caption.add_theme_color_override("font_color", notice_color)
	_title_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_title_label.clip_text = false
	_title_label.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
	_title_label.custom_minimum_size.x = 300
	_title_label.text = message
	_xp_label.visible = false
	_level_note.visible = false
	_undo_btn.visible = false
	_panel.accent = notice_color
	_panel.queue_redraw()
	_animate_in(3.6)


func dismiss() -> void:
	_hide_popup()


func _animate_in(seconds: float) -> void:
	visible = true
	modulate.a = 0.0
	_panel.scale = Vector2(0.85, 0.85)
	_panel.pivot_offset = Vector2(235, 0)
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = create_tween().set_parallel(true)
	_tween.tween_property(self, "modulate:a", 1.0, 0.2)
	_tween.tween_property(_panel, "scale", Vector2.ONE, 0.38).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_hide_timer.wait_time = seconds
	_hide_timer.start()


func _on_undo_pressed() -> void:
	var task_id := _task_id
	var date := _date
	_hide_popup()
	undo_requested.emit(task_id, date)


func _hide_popup() -> void:
	if not visible:
		return
	_hide_timer.stop()
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = create_tween().set_parallel(true)
	_tween.tween_property(self, "modulate:a", 0.0, 0.18)
	_tween.tween_property(_panel, "scale", Vector2(0.9, 0.9), 0.18)
	_tween.chain().tween_callback(func() -> void: visible = false)
