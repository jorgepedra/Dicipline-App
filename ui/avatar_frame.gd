class_name AvatarFrame
extends Control
## Moldura hexagonal neon animada para o avatar do personagem.

signal clicked

var accent: Color = Color(0.0, 0.898, 1.0):
	set(value):
		accent = value
		queue_redraw()
var accent2: Color = Color(0.659, 0.333, 0.969):
	set(value):
		accent2 = value
		queue_redraw()

var _avatar: String = "⚔️"
var _label: Label
var _t: float = 0.0


func _init() -> void:
	custom_minimum_size = Vector2(112, 112)
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	tooltip_text = "Clique para trocar o avatar"
	set_process(true)


func _ready() -> void:
	_label = UiKit.make_emoji(_avatar, 46)
	_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	add_child(_label)
	gui_input.connect(_on_gui_input)


func set_avatar(value: String) -> void:
	_avatar = value
	if _label != null:
		_label.text = value


func _on_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		clicked.emit()


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_t += delta
	queue_redraw()


func _hex_points(center: Vector2, radius: float, rotation_offset: float = 0.0) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in 6:
		var angle := -PI * 0.5 + rotation_offset + float(i) * TAU / 6.0
		pts.append(center + Vector2(cos(angle), sin(angle)) * radius)
	return pts


func _draw() -> void:
	var c := size * 0.5
	var radius: float = min(size.x, size.y) * 0.47
	var pulse := 0.78 + 0.22 * sin(_t * 2.4)
	var outer := _hex_points(c, radius)
	var closed := PackedVector2Array(outer)
	closed.append(outer[0])

	# Brilho externo.
	draw_polyline(closed, UiKit.alpha(accent, 0.05 * pulse), 20.0, true)
	draw_polyline(closed, UiKit.alpha(accent, 0.1 * pulse), 11.0, true)
	draw_polyline(closed, UiKit.alpha(accent2, 0.16 * pulse), 5.0, true)

	# Fundo interno com gradiente.
	var inner := _hex_points(c, radius * 0.9)
	var inner_colors := PackedColorArray()
	for i in 6:
		var is_top := i == 0 or i == 1 or i == 5
		var col := Color(0.075, 0.12, 0.24, 0.98) if is_top else Color(0.035, 0.055, 0.13, 0.98)
		inner_colors.append(col)
	draw_polygon(inner, inner_colors)

	# Anéis.
	draw_polyline(closed, UiKit.alpha(accent, 0.92), 2.2, true)
	var mid := _hex_points(c, radius * 0.9)
	var mid_closed := PackedVector2Array(mid)
	mid_closed.append(mid[0])
	draw_polyline(mid_closed, UiKit.alpha(accent2, 0.55), 1.2, true)

	# Arcos giratórios nos cantos.
	var rotation := _t * 0.9
	for k in 2:
		var center_angle := rotation + float(k) * PI
		var arc_pts := PackedVector2Array()
		for i in 9:
			var a := center_angle - 0.35 + float(i) * 0.7 / 8.0
			arc_pts.append(c + Vector2(cos(a), sin(a)) * (radius + 2.0))
		draw_polyline(arc_pts, UiKit.alpha(accent2 if k == 0 else accent, 0.95), 3.0, true)

	# Vértices com nós luminosos.
	for i in 6:
		var p := outer[i]
		var node_alpha := 0.55 + 0.45 * sin(_t * 3.0 + float(i))
		draw_circle(p, 4.5, UiKit.alpha(accent, 0.22 * node_alpha))
		draw_circle(p, 2.0, UiKit.alpha(Color.WHITE, 0.6 + 0.3 * node_alpha))

	# Pequenos losangos decorativos acima e abaixo.
	var top := c + Vector2(0.0, -radius - 7.0)
	var bottom := c + Vector2(0.0, radius + 7.0)
	for p in [top, bottom]:
		draw_colored_polygon(PackedVector2Array([p + Vector2(0, -4), p + Vector2(4, 0), p + Vector2(0, 4), p + Vector2(-4, 0)]), UiKit.alpha(accent2, 0.9))
