extends Control
## Animação de LEVEL UP: flash, explosão de partículas, texto gigante e fade.

var _dim: ColorRect
var _flash: ColorRect
var _content: VBoxContainer
var _level_label: Label
var _title_label: Label
var _orbit_label: Label
var _particles: CPUParticles2D
var _tween: Tween
var _dot_texture: ImageTexture


func _ready() -> void:
	visible = false
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	z_index = 200
	_dot_texture = _make_dot_texture(16)
	_build()


func _make_dot_texture(diameter: int) -> ImageTexture:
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


func _build() -> void:
	_dim = ColorRect.new()
	_dim.color = Color(0.01, 0.015, 0.055, 0.72)
	_dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_dim)

	_particles = CPUParticles2D.new()
	_particles.amount = 120
	_particles.lifetime = 1.5
	_particles.one_shot = true
	_particles.explosiveness = 0.95
	_particles.randomness = 0.5
	_particles.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	_particles.emission_sphere_radius = 30.0
	_particles.direction = Vector2(0, -1)
	_particles.spread = 180.0
	_particles.gravity = Vector2(0, 380)
	_particles.initial_velocity_min = 220.0
	_particles.initial_velocity_max = 720.0
	_particles.angular_velocity_min = -220.0
	_particles.angular_velocity_max = 220.0
	_particles.scale_amount_min = 1.6
	_particles.scale_amount_max = 5.2
	_particles.damping_min = 20.0
	_particles.damping_max = 80.0
	_particles.texture = _dot_texture
	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.3, 0.6, 0.85, 1.0])
	grad.colors = PackedColorArray([
		UiKit.YELLOW, UiKit.CYAN, UiKit.MAGENTA, UiKit.PURPLE, Color(1, 1, 1, 0)
	])
	_particles.color_ramp = grad
	_particles.emitting = false
	add_child(_particles)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)

	_content = UiKit.make_vbox(2)
	_content.alignment = BoxContainer.ALIGNMENT_CENTER
	center.add_child(_content)

	var top_line := UiKit.make_label("// SISTEMA ATUALIZADO //", 22, UiKit.CYAN, "heading_bold")
	top_line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiKit.apply_glow(top_line, UiKit.CYAN, 6)
	_content.add_child(top_line)

	var title_row := UiKit.make_hbox(18)
	title_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_content.add_child(title_row)
	var bolt_l := UiKit.make_emoji("⚡", 50)
	bolt_l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	title_row.add_child(bolt_l)
	var big := UiKit.make_label("LEVEL UP", 96, UiKit.YELLOW, "title_heavy")
	big.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	big.add_theme_color_override("font_outline_color", UiKit.alpha(UiKit.MAGENTA, 0.5))
	big.add_theme_constant_override("outline_size", 10)
	big.add_theme_color_override("font_shadow_color", UiKit.alpha(UiKit.YELLOW, 0.75))
	big.add_theme_constant_override("shadow_outline_size", 18)
	big.add_theme_constant_override("shadow_offset_x", 0)
	big.add_theme_constant_override("shadow_offset_y", 0)
	title_row.add_child(big)
	_orbit_label = big
	var bolt_r := UiKit.make_emoji("⚡", 50)
	bolt_r.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	title_row.add_child(bolt_r)

	_level_label = UiKit.make_label("NÍVEL 2", 40, UiKit.CYAN, "title")
	_level_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiKit.apply_glow(_level_label, UiKit.CYAN, 10)
	_content.add_child(_level_label)

	_title_label = UiKit.make_label("Aprendiz", 32, UiKit.TEXT, "heading_bold")
	_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_label.add_theme_color_override("font_outline_color", UiKit.alpha(UiKit.PURPLE, 0.65))
	_title_label.add_theme_constant_override("outline_size", 6)
	_content.add_child(_title_label)

	var hint := UiKit.make_label("clique para continuar", 12, UiKit.MUTED, "heading")
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_content.add_child(hint)

	# Flash por cima de tudo.
	_flash = ColorRect.new()
	_flash.color = Color(0.75, 0.97, 1.0, 0.0)
	_flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_flash)


func play(new_level: int, title: String) -> void:
	visible = true
	modulate.a = 1.0
	_level_label.text = "NÍVEL %d" % new_level
	_title_label.text = title
	_dim.color.a = 0.0
	_flash.color.a = 0.0
	_content.modulate.a = 0.0
	_content.scale = Vector2(0.45, 0.45)
	_particles.position = size * 0.5
	_particles.restart()
	_particles.emitting = true
	Sfx.play("levelup")

	if _tween != null and _tween.is_valid():
		_tween.kill()
	_content.pivot_offset = _content.size * 0.5

	_tween = create_tween()
	# Flash inicial.
	_tween.tween_property(_dim, "color:a", 1.0, 0.18)
	_tween.parallel().tween_property(_flash, "color:a", 0.85, 0.08)
	_tween.tween_property(_flash, "color:a", 0.0, 0.35)
	# Conteúdo entra com escala.
	_tween.parallel().tween_property(_content, "modulate:a", 1.0, 0.16)
	_tween.parallel().tween_property(_content, "scale", Vector2(1.08, 1.08), 0.44).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween.tween_property(_content, "scale", Vector2.ONE, 0.14).set_trans(Tween.TRANS_SINE)
	# Pulsos do título.
	_tween.tween_property(_content, "scale", Vector2(1.035, 1.035), 0.45).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_tween.tween_property(_content, "scale", Vector2.ONE, 0.45).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_tween.tween_interval(0.9)
	# Saída.
	_tween.tween_property(self, "modulate:a", 0.0, 0.35).set_trans(Tween.TRANS_SINE)
	_tween.tween_callback(func() -> void:
		visible = false
		modulate.a = 1.0
	)


func _dismiss() -> void:
	if not visible:
		return
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(self, "modulate:a", 0.0, 0.16)
	_tween.tween_callback(func() -> void:
		visible = false
		modulate.a = 1.0
	)


func _gui_input(event: InputEvent) -> void:
	if visible and event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_dismiss()


func _unhandled_input(event: InputEvent) -> void:
	if visible and event is InputEventKey and event.pressed and (event.keycode == KEY_ESCAPE or event.keycode == KEY_ENTER or event.keycode == KEY_SPACE):
		_dismiss()
