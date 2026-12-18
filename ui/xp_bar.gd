class_name XpBar
extends Control
## Barra de XP com preenchimento animado, gradiente neon, brilho e shimmer.

var ratio: float = 0.0:
	set(value):
		ratio = clampf(value, 0.0, 1.0)
		queue_redraw()
var accent: Color = Color(0.0, 0.898, 1.0):
	set(value):
		accent = value
		queue_redraw()
var accent2: Color = Color(1.0, 0.902, 0.0):
	set(value):
		accent2 = value
		queue_redraw()

var _t: float = 0.0


func _init() -> void:
	custom_minimum_size = Vector2(0, 22)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_process(true)


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_t += delta
	queue_redraw()


func _slice_polygon(r: float) -> PackedVector2Array:
	var w := size.x
	var h := size.y
	var cut: float = min(8.0, h * 0.42)
	var xl_top := cut
	var xr_top := w
	var xl_bottom := 0.0
	var xr_bottom := w - cut
	var top_end := xl_top + (xr_top - xl_top) * r
	var bottom_end := xl_bottom + (xr_bottom - xl_bottom) * r
	return PackedVector2Array([
		Vector2(xl_top, 0.0), Vector2(top_end, 0.0),
		Vector2(bottom_end, h), Vector2(xl_bottom, h)
	])


func _draw() -> void:
	var w := size.x
	var h := size.y
	if w < 8.0 or h < 6.0:
		return
	var cut: float = min(8.0, h * 0.42)
	var outer := PackedVector2Array([
		Vector2(cut, 0.0), Vector2(w, 0.0), Vector2(w - cut, h), Vector2(0.0, h)
	])
	var outer_closed := PackedVector2Array(outer)
	outer_closed.append(outer[0])

	# Fundo e brilho da borda.
	draw_polyline(outer_closed, UiKit.alpha(accent, 0.08), 8.0, true)
	draw_colored_polygon(outer, Color(0.02, 0.035, 0.08, 0.94))

	# Marcas de 25% em 25%.
	for i in range(1, 4):
		var f := float(i) / 4.0
		var x_top := cut + (w - cut) * f
		var x_bottom := (w - cut) * f
		draw_line(Vector2(x_top, 3.0), Vector2(x_bottom, h - 3.0), Color(1, 1, 1, 0.08), 1.0, true)

	# Preenchimento.
	if ratio > 0.001:
		var fill := _slice_polygon(ratio)
		var c1 := accent
		var c2 := accent2
		var colors := PackedColorArray([c1, c2, c2, c1])
		# Brilho ao redor do preenchimento.
		var closed_fill := PackedVector2Array(fill)
		closed_fill.append(fill[0])
		draw_polyline(closed_fill, UiKit.alpha(accent, 0.2), 8.0, true)
		draw_polygon(fill, colors)

		# Faixa de shimmer diagonal dentro do preenchimento.
		var span := (w - cut) * ratio
		var phase := fmod(_t * 0.55, 1.0)
		var sx_top := cut + span * phase
		var sx_bottom := span * phase
		var shimmer := PackedVector2Array([
			Vector2(max(cut, sx_top - 14.0), 1.0), Vector2(sx_top, 1.0),
			Vector2(sx_bottom, h - 1.0), Vector2(max(0.0, sx_bottom - 18.0), h - 1.0)
		])
		# Apenas se a faixa estiver dentro da parte preenchida.
		if sx_top < cut + span - 2.0:
			draw_polygon(shimmer, PackedColorArray([
				Color(1, 1, 1, 0.0), Color(1, 1, 1, 0.26), Color(1, 1, 1, 0.26), Color(1, 1, 1, 0.0)
			]))

		# Linha de topo brilhante e ponta luminosa.
		var top_end := cut + span
		draw_line(Vector2(cut + 2.0, 2.0), Vector2(max(cut + 2.0, top_end - 2.0), 2.0), Color(1, 1, 1, 0.55), 1.5, true)
		var end_bottom_x := span
		var pulse := 0.65 + 0.35 * sin(_t * 5.0)
		draw_circle(Vector2(top_end, h * 0.5), 6.0, UiKit.alpha(accent2, 0.22 * pulse))
		draw_circle(Vector2(top_end, h * 0.5), 2.6, Color(1, 1, 1, 0.95))
		draw_line(Vector2(top_end, 1.0), Vector2(end_bottom_x, h - 1.0), UiKit.alpha(Color.WHITE, 0.55), 2.0, true)

	# Contorno.
	draw_polyline(outer_closed, UiKit.alpha(accent, 0.65), 1.5, true)


func animate_to(value: float, duration: float = 0.85, delay: float = 0.0) -> Tween:
	var tw := create_tween()
	if delay > 0.0:
		tw.tween_interval(delay)
	tw.tween_property(self, "ratio", clampf(value, 0.0, 1.0), duration).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	return tw
