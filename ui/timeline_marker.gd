class_name TimelineMarker
extends Control
## Trilho vertical com nó luminoso usado na visão Dia.

var line_color: Color = Color(0.133, 0.204, 0.353)
var node_color: Color = Color(0.0, 0.898, 1.0)
var node_style: String = "filled"


func _init() -> void:
	custom_minimum_size = Vector2(22, 0)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func setup(p_node_color: Color, p_line_color: Color, p_style: String = "filled") -> void:
	node_color = p_node_color
	line_color = p_line_color
	node_style = p_style
	queue_redraw()


func _draw() -> void:
	var x := size.x * 0.5
	draw_line(Vector2(x, 0.0), Vector2(x, size.y), UiKit.alpha(line_color, 0.7), 2.0, true)
	var y: float = min(22.0, size.y * 0.5)
	draw_circle(Vector2(x, y), 8.0, UiKit.alpha(node_color, 0.2))
	if node_style == "done":
		draw_circle(Vector2(x, y), 5.0, node_color)
		draw_polyline(PackedVector2Array([Vector2(x - 2.4, y), Vector2(x - 0.6, y + 2.0), Vector2(x + 2.8, y - 2.2)]), Color(0.02, 0.04, 0.08), 1.8, true)
	elif node_style == "overdue":
		draw_circle(Vector2(x, y), 5.0, Color(0.04, 0.02, 0.06))
		draw_arc(Vector2(x, y), 5.0, 0.0, TAU, 20, node_color, 2.2, true)
	else:
		draw_circle(Vector2(x, y), 5.0, Color(0.03, 0.05, 0.11))
		draw_arc(Vector2(x, y), 5.0, 0.0, TAU, 20, node_color, 2.0, true)
		draw_circle(Vector2(x, y), 1.8, node_color)
