extends Control
## Cena principal: fundo animado, partículas, barra superior, navegação e orquestração de sinais.

const STATUS_SCENE = preload("res://scenes/status_window.tscn")
const TODAY_SCENE = preload("res://scenes/today_panel.tscn")
const CALENDAR_SCENE = preload("res://scenes/calendar_view.tscn")
const NOTES_SCENE = preload("res://scenes/notes_panel.tscn")
const SETTINGS_SCENE = preload("res://scenes/settings_panel.tscn")
const EDITOR_SCENE = preload("res://scenes/task_editor.tscn")
const CONFIRM_SCENE = preload("res://scenes/confirm_dialog.tscn")
const REWARD_SCENE = preload("res://scenes/reward_popup.tscn")
const LEVEL_UP_SCENE = preload("res://scenes/level_up_overlay.tscn")

const TAB_ORDER := ["today", "calendar", "notes", "settings"]
const TAB_LABELS := {
	"today": "HOJE", "calendar": "CALENDÁRIO", "notes": "ANOTAÇÕES", "settings": "CONFIGURAÇÕES"
}
const TAB_ICONS := {"today": "◆", "calendar": "▦", "notes": "✎", "settings": "⚙"}

var _bg_material: ShaderMaterial
var _scan_material: ShaderMaterial
var _bg_rect: ColorRect
var _particles: CPUParticles2D
var _content: MarginContainer
var _view_holder: Control
var _tab_buttons: Dictionary = {}
var _tab_group: ButtonGroup
var _clock_date: Label
var _clock_time: Label

var _status_window
var _today_panel
var _calendar_view
var _notes_panel
var _settings_panel
var _views: Dictionary = {}

var _task_editor
var _confirm_dialog
var _reward_popup
var _level_up_overlay

var _active_tab: String = ""
var _editor_origin_tab: String = "today"
var _pending_confirm: Callable = Callable()
var _last_today: String = ""
var _clock_timer: Timer
var _intro_played: bool = false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_last_today = DateUtil.today()
	get_window().min_size = Vector2i(1120, 680)
	get_tree().auto_accept_quit = false
	if not get_window().close_requested.is_connected(_on_close_requested):
		get_window().close_requested.connect(_on_close_requested)

	_build_background()
	_build_content()
	_build_overlays()
	_connect_signals()
	_update_clock()

	_clock_timer = Timer.new()
	_clock_timer.wait_time = 1.0
	_clock_timer.autostart = true
	_clock_timer.timeout.connect(_on_clock_second)
	add_child(_clock_timer)

	_switch_tab("today", true)
	_play_intro()


# ---------------------------------------------------------------------------
# Fundo, partículas e scanlines
# ---------------------------------------------------------------------------

func _make_glow_texture(diameter: int) -> ImageTexture:
	var img := Image.create(diameter, diameter, false, Image.FORMAT_RGBA8)
	var c := Vector2(diameter * 0.5 - 0.5, diameter * 0.5 - 0.5)
	var radius := diameter * 0.5
	for y in diameter:
		for x in diameter:
			var dist := Vector2(x, y).distance_to(c)
			var a := clampf(1.0 - dist / radius, 0.0, 1.0)
			a = a * a
			img.set_pixel(x, y, Color(1, 1, 1, a))
	return ImageTexture.create_from_image(img)


func _build_background() -> void:
	_bg_rect = ColorRect.new()
	_bg_rect.color = Color.WHITE
	_bg_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_bg_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bg_material = ShaderMaterial.new()
	_bg_material.shader = preload("res://shaders/backdrop.gdshader")
	_bg_rect.material = _bg_material
	add_child(_bg_rect)

	_particles = CPUParticles2D.new()
	_particles.amount = 52
	_particles.lifetime = 18.0
	_particles.preprocess = 12.0
	_particles.randomness = 0.8
	_particles.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_particles.emission_rect_extents = Vector2(720, 400)
	_particles.direction = Vector2(0, -1)
	_particles.spread = 40.0
	_particles.gravity = Vector2(0, -5)
	_particles.initial_velocity_min = 8.0
	_particles.initial_velocity_max = 34.0
	_particles.angular_velocity_min = -40.0
	_particles.angular_velocity_max = 40.0
	_particles.scale_amount_min = 1.4
	_particles.scale_amount_max = 5.2
	_particles.texture = _make_glow_texture(22)
	_particles.color = Color.WHITE
	var init_grad := Gradient.new()
	init_grad.offsets = PackedFloat32Array([0.0, 0.3, 0.6, 0.85, 1.0])
	init_grad.colors = PackedColorArray([UiKit.CYAN, UiKit.PURPLE, UiKit.MAGENTA, UiKit.CYAN, Color(1, 1, 1)])
	_particles.color_initial_ramp = init_grad
	var fade_grad := Gradient.new()
	fade_grad.offsets = PackedFloat32Array([0.0, 0.2, 0.75, 1.0])
	fade_grad.colors = PackedColorArray([
		Color(1, 1, 1, 0.0), Color(1, 1, 1, 0.8), Color(1, 1, 1, 0.55), Color(1, 1, 1, 0.0)
	])
	_particles.color_ramp = fade_grad
	var add_mat := CanvasItemMaterial.new()
	add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_particles.material = add_mat
	add_child(_particles)

	resized.connect(_sync_particles)
	_sync_particles()


func _sync_particles() -> void:
	if _particles == null:
		return
	_particles.position = size * 0.5
	_particles.emission_rect_extents = size * 0.55 + Vector2(60, 40)


func _build_scanlines() -> void:
	var scan := ColorRect.new()
	scan.color = Color.WHITE
	scan.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scan.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_scan_material = ShaderMaterial.new()
	_scan_material.shader = preload("res://shaders/scanlines.gdshader")
	scan.material = _scan_material
	add_child(scan)


# ---------------------------------------------------------------------------
# Conteúdo principal
# ---------------------------------------------------------------------------

func _build_content() -> void:
	_content = UiKit.make_margin(18, 12, 18, 14)
	_content.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_content)

	var root_box := UiKit.make_vbox(10)
	_content.add_child(root_box)

	# Barra superior
	var topbar := UiKit.make_hbox(8)
	topbar.custom_minimum_size = Vector2(0, 48)
	topbar.alignment = BoxContainer.ALIGNMENT_CENTER
	root_box.add_child(topbar)

	var logo := UiKit.make_hbox(8)
	topbar.add_child(logo)
	var logo_gem := UiKit.make_glow_label("◈", 28, UiKit.accent(), "body_bold")
	logo_gem.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	logo.add_child(logo_gem)
	var logo_text := UiKit.make_vbox(0)
	logo_text.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	logo.add_child(logo_text)
	var logo_title := UiKit.make_glow_label("STATUS WINDOW", 21, UiKit.TEXT, "title_heavy")
	logo_title.add_theme_color_override("font_outline_color", UiKit.alpha(UiKit.accent(), 0.35))
	logo_text.add_child(logo_title)
	logo_text.add_child(UiKit.make_label("DISCIPLINA · RPG DA VIDA REAL", 10, UiKit.MUTED, "heading_bold"))

	topbar.add_child(UiKit.make_spacer(true, false))

	var tabs := UiKit.make_hbox(2)
	tabs.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	topbar.add_child(tabs)
	_tab_group = ButtonGroup.new()
	for tab in TAB_ORDER:
		var btn := UiKit.make_button("%s  %s" % [str(TAB_ICONS[tab]), str(TAB_LABELS[tab])], "TabButton")
		btn.toggle_mode = true
		btn.button_group = _tab_group
		btn.custom_minimum_size = Vector2(0, 40)
		btn.set_meta("tab", tab)
		btn.pressed.connect(_on_tab_pressed.bind(tab))
		_tab_buttons[tab] = btn
		tabs.add_child(btn)

	topbar.add_child(UiKit.make_spacer(true, false))

	var clock_box := UiKit.make_vbox(0)
	clock_box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	topbar.add_child(clock_box)
	_clock_date = UiKit.make_label("", 11, UiKit.accent(), "mono")
	_clock_date.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	clock_box.add_child(_clock_date)
	_clock_time = UiKit.make_label("00:00", 19, UiKit.TEXT, "title")
	_clock_time.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	clock_box.add_child(_clock_time)

	# Corpo: janela de status + área de conteúdo
	var body := UiKit.make_hbox(14)
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_box.add_child(body)

	_status_window = STATUS_SCENE.instantiate()
	_status_window.custom_minimum_size.x = 368
	_status_window.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_status_window.size_flags_horizontal = Control.SIZE_FILL
	body.add_child(_status_window)

	_view_holder = Control.new()
	_view_holder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_view_holder.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_view_holder.custom_minimum_size = Vector2(480, 0)
	_view_holder.mouse_filter = Control.MOUSE_FILTER_PASS
	body.add_child(_view_holder)

	_today_panel = TODAY_SCENE.instantiate()
	_calendar_view = CALENDAR_SCENE.instantiate()
	_notes_panel = NOTES_SCENE.instantiate()
	_settings_panel = SETTINGS_SCENE.instantiate()
	_views = {
		"today": _today_panel, "calendar": _calendar_view,
		"notes": _notes_panel, "settings": _settings_panel
	}
	for key in TAB_ORDER:
		var view: Control = _views[key]
		view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		view.visible = false
		_view_holder.add_child(view)


func _build_overlays() -> void:
	_build_scanlines()
	_reward_popup = REWARD_SCENE.instantiate()
	add_child(_reward_popup)

	_task_editor = EDITOR_SCENE.instantiate()
	add_child(_task_editor)

	_confirm_dialog = CONFIRM_SCENE.instantiate()
	add_child(_confirm_dialog)

	_level_up_overlay = LEVEL_UP_SCENE.instantiate()
	add_child(_level_up_overlay)


func _connect_signals() -> void:
	_status_window.new_task_requested.connect(func() -> void: _on_new_task_requested("", ""))
	_today_panel.new_task_requested.connect(func() -> void: _on_new_task_requested("", ""))
	_today_panel.complete_requested.connect(_on_complete_requested)
	_today_panel.undo_requested.connect(_on_undo_requested)
	_today_panel.edit_requested.connect(_on_edit_requested)
	_today_panel.delete_requested.connect(_on_delete_requested)
	_today_panel.note_requested.connect(_on_task_note_requested)
	_today_panel.open_day_note_requested.connect(_on_open_day_note_requested)

	_calendar_view.new_task_requested.connect(func(date: String) -> void: _on_new_task_requested(date, ""))
	_calendar_view.complete_requested.connect(_on_complete_requested)
	_calendar_view.undo_requested.connect(_on_undo_requested)
	_calendar_view.edit_requested.connect(_on_edit_requested)
	_calendar_view.delete_requested.connect(_on_delete_requested)
	_calendar_view.open_notes_requested.connect(_on_open_day_note_requested)
	_calendar_view.note_requested.connect(_on_task_note_requested)

	_notes_panel.delete_note_requested.connect(_on_note_delete_requested)
	_settings_panel.reset_requested.connect(_on_reset_requested)

	_task_editor.saved.connect(_on_task_saved)
	_confirm_dialog.confirmed.connect(_on_confirm_confirmed)
	_confirm_dialog.cancelled.connect(func() -> void: _pending_confirm = Callable())
	_reward_popup.undo_requested.connect(_on_undo_requested)

	GameState.task_completed.connect(_on_task_completed)
	GameState.level_up.connect(_on_level_up)
	GameState.action_rejected.connect(_on_action_rejected)
	GameState.theme_changed.connect(_on_theme_changed)
	GameState.clock_tick.connect(_on_game_clock_tick)


# ---------------------------------------------------------------------------
# Navegação
# ---------------------------------------------------------------------------

func _on_tab_pressed(tab: String) -> void:
	_switch_tab(tab)


func _switch_tab(tab: String, force: bool = false) -> void:
	if not _views.has(tab):
		return
	if not force and tab == _active_tab:
		_refresh_view(tab)
		return
	if _active_tab == "notes" and tab != "notes":
		_notes_panel.flush_save()
	_active_tab = tab
	for key in TAB_ORDER:
		(_views[key] as Control).visible = key == tab
	_update_tab_buttons()
	_refresh_view(tab)


func _update_tab_buttons() -> void:
	for key in TAB_ORDER:
		(_tab_buttons[key] as Button).set_pressed_no_signal(key == _active_tab)


func _refresh_view(tab: String) -> void:
	match tab:
		"today":
			_today_panel.refresh()
		"calendar":
			_calendar_view.refresh()
		"notes":
			_notes_panel.refresh()
		"settings":
			_settings_panel.refresh()


func _on_theme_changed() -> void:
	if _bg_material != null:
		_bg_material.set_shader_parameter("accent", UiKit.accent())
		_bg_material.set_shader_parameter("accent2", UiKit.accent2())
	if _scan_material != null:
		_scan_material.set_shader_parameter("tint", UiKit.accent())
	if _clock_date != null:
		_clock_date.add_theme_color_override("font_color", UiKit.accent())


# ---------------------------------------------------------------------------
# Relógio
# ---------------------------------------------------------------------------

func _update_clock() -> void:
	var now := Time.get_time_dict_from_system()
	_clock_time.text = "%02d:%02d" % [int(now.hour), int(now.minute)]
	var today := DateUtil.today()
	var wd: String = DateUtil.WEEKDAYS_SHORT[DateUtil.weekday(today) - 1].to_upper()
	var mon: String = DateUtil.MONTHS_SHORT[DateUtil.month_of(today) - 1].to_upper()
	_clock_date.text = "%s, %s %s %d" % [wd, DateUtil.pad2(DateUtil.day_of_month(today)), mon, DateUtil.year_of(today)]


func _on_clock_second() -> void:
	_update_clock()
	var today := DateUtil.today()
	if today != _last_today:
		_last_today = today
		_refresh_view(_active_tab)


func _on_game_clock_tick() -> void:
	if _active_tab == "today":
		_today_panel.refresh()
	elif _active_tab == "calendar":
		_calendar_view.refresh()


# ---------------------------------------------------------------------------
# Tarefas: criar, editar, concluir, desfazer, excluir
# ---------------------------------------------------------------------------

func _on_new_task_requested(date: String = "", time: String = "") -> void:
	_editor_origin_tab = _active_tab
	_task_editor.open_new(date, time)


func _on_edit_requested(task_id: String) -> void:
	_editor_origin_tab = _active_tab
	_task_editor.open_task(task_id)


func _on_task_saved(_task_id: String, is_new: bool) -> void:
	if is_new:
		Sfx.play("open")
		if _editor_origin_tab == "calendar":
			# Permanece no calendário, já mostrando o dia da tarefa criada.
			return
		_switch_tab("today")
	else:
		_refresh_view(_active_tab)


func _on_complete_requested(task_id: String, date_str: String) -> void:
	GameState.complete_occurrence(task_id, date_str)


func _on_undo_requested(task_id: String, date_str: String) -> void:
	if GameState.undo_completion(task_id, date_str):
		Sfx.play("undo")
		_reward_popup.dismiss()


func _on_task_completed(record: Dictionary, xp_gained: int, levels_gained: int) -> void:
	Sfx.play("complete")
	_reward_popup.show_reward(record, xp_gained, levels_gained)


func _on_level_up(new_level: int, title: String) -> void:
	_level_up_overlay.play(new_level, title)


func _on_action_rejected(message: String) -> void:
	Sfx.play("error")
	_reward_popup.show_notice(message)


func _on_delete_requested(task_id: String) -> void:
	var task := GameState.get_task(task_id)
	if task.is_empty():
		return
	var message := "Excluir a tarefa “%s” e todas as ocorrências dela? O XP já ganho com esta tarefa será removido do personagem." % str(task.title)
	_pending_confirm = func() -> void: GameState.delete_task(task_id)
	_confirm_dialog.open("EXCLUIR TAREFA", message, "EXCLUIR", true, "🗑")


# ---------------------------------------------------------------------------
# Anotações e configurações
# ---------------------------------------------------------------------------

func _on_open_day_note_requested(date_str: String) -> void:
	var was_notes := _active_tab == "notes"
	_switch_tab("notes")
	if not was_notes:
		_notes_panel.open_day_note(date_str)
	else:
		_notes_panel.open_day_note(date_str)


func _on_task_note_requested(task_id: String) -> void:
	_switch_tab("notes")
	_notes_panel.open_task_note(task_id)


func _on_note_delete_requested(note_id: String) -> void:
	var note := GameState.get_note(note_id)
	if note.is_empty():
		return
	var message := "Excluir a anotação “%s”? O texto formatado será perdido." % str(note.title)
	_pending_confirm = func() -> void:
		_notes_panel.cancel_pending_save()
		GameState.delete_note(note_id)
	_confirm_dialog.open("EXCLUIR ANOTAÇÃO", message, "EXCLUIR", true, "🗑")


func _on_reset_requested() -> void:
	var message := "Isso apaga personagem, tarefas, XP, histórico, anotações e configurações. O save atual será substituído por um estado vazio. Essa ação não pode ser desfeita."
	_pending_confirm = func() -> void:
		_notes_panel.cancel_pending_save()
		GameState.reset_all()
		_switch_tab("today")
		_settings_panel.show_status("Todos os dados foram apagados.", UiKit.MAGENTA)
	_confirm_dialog.open("APAGAR TODOS OS DADOS", message, "APAGAR TUDO", true, "⚠️")


func _on_confirm_confirmed() -> void:
	if _pending_confirm.is_valid():
		var action := _pending_confirm
		_pending_confirm = Callable()
		action.call()


# ---------------------------------------------------------------------------
# Introdução e fechamento
# ---------------------------------------------------------------------------

func _play_intro() -> void:
	if _intro_played:
		return
	_intro_played = true
	_content.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_interval(0.08)
	tw.tween_property(_content, "modulate:a", 1.0, 0.65).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


func _on_close_requested() -> void:
	if _notes_panel != null:
		_notes_panel.flush_save()
	GameState.save_game()
	get_tree().quit()
