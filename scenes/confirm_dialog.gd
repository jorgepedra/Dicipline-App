extends Control
## Diálogo de confirmação com visual neon, usado para exclusões e para apagar os dados.

signal confirmed
signal cancelled

var _panel: NeonPanel
var _title_label: Label
var _message_label: Label
var _confirm_btn: Button
var _cancel_btn: Button
var _icon_label: Label
var _tween: Tween
var _open: bool = false


func _ready() -> void:
	visible = false
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	z_index = 120
	_build()


func _build() -> void:
	var dim := ColorRect.new()
	dim.color = Color(0.01, 0.015, 0.045, 0.78)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	dim.gui_input.connect(_on_dim_input)
	add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)

	_panel = NeonPanel.new()
	_panel.custom_minimum_size = Vector2(500, 0)
	_panel.margin_px = 24
	_panel.chamfer = 18
	_panel.pulse = true
	_panel.glow_strength = 1.2
	_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_panel.accent = UiKit.MAGENTA
	center.add_child(_panel)

	var box := UiKit.make_vbox(12)
	_panel.add_child(box)

	var top := UiKit.make_hbox(12)
	box.add_child(top)
	_icon_label = UiKit.make_emoji("⚠️", 30)
	top.add_child(_icon_label)
	_title_label = UiKit.make_glow_label("CONFIRMAR", 21, UiKit.TEXT, "title")
	_title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	top.add_child(_title_label)

	_message_label = UiKit.make_wrapped_label("", 15, UiKit.MUTED)
	_message_label.custom_minimum_size = Vector2(440, 0)
	box.add_child(_message_label)
	box.add_child(UiKit.make_divider(UiKit.alpha(UiKit.MAGENTA, 0.35)))

	var footer := UiKit.make_hbox(10)
	box.add_child(footer)
	footer.add_child(UiKit.make_spacer())
	_cancel_btn = UiKit.make_button("CANCELAR", "GhostButton")
	_cancel_btn.custom_minimum_size = Vector2(120, 40)
	_cancel_btn.pressed.connect(_on_cancel)
	footer.add_child(_cancel_btn)
	_confirm_btn = UiKit.make_button("CONFIRMAR", "DangerButton")
	_confirm_btn.custom_minimum_size = Vector2(150, 40)
	_confirm_btn.pressed.connect(_on_confirm)
	footer.add_child(_confirm_btn)


func open(title: String, message: String, confirm_text: String = "CONFIRMAR", danger: bool = true, icon: String = "⚠️") -> void:
	if not _open:
		_open = true
		_title_label.text = title
		_message_label.text = message
		_confirm_btn.text = confirm_text
		_icon_label.text = icon
		_panel.accent = UiKit.MAGENTA if danger else UiKit.accent()
		_confirm_btn.theme_type_variation = "DangerButton" if danger else "PrimaryButton"
		visible = true
		modulate.a = 0.0
		_panel.scale = Vector2(0.9, 0.9)
		await get_tree().process_frame
		if not _open:
			return
		_panel.pivot_offset = _panel.size * 0.5
		if _tween != null and _tween.is_valid():
			_tween.kill()
		_tween = create_tween().set_parallel(true)
		_tween.tween_property(self, "modulate:a", 1.0, 0.18)
		_tween.tween_property(_panel, "scale", Vector2.ONE, 0.26).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_cancel_btn.grab_focus.call_deferred()


func _on_confirm() -> void:
	_close()
	confirmed.emit()


func _on_cancel() -> void:
	_close()
	cancelled.emit()


func _close() -> void:
	if not _open:
		return
	_open = false
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = create_tween().set_parallel(true)
	_tween.tween_property(self, "modulate:a", 0.0, 0.13)
	_tween.tween_property(_panel, "scale", Vector2(0.94, 0.94), 0.13)
	_tween.chain().tween_callback(func() -> void:
		if not _open:
			visible = false
	)


func _on_dim_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_on_cancel()


func _input(event: InputEvent) -> void:
	if not _open:
		return
	if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		_on_cancel()
