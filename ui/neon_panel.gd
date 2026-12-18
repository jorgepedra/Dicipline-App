class_name NeonPanel
extends PanelContainer
## Painel neon com cantos chanfrados, contorno luminoso e brilho pulsante.
## O fundo é desenhado pelo próprio painel; os filhos ficam por cima.

@export var accent: Color = Color(0.0, 0.898, 1.0):
	set(value):
		accent = value
		queue_redraw()
@export var bg_color: Color = Color(0.04, 0.067, 0.141)
@export var bg_alpha: float = 0.9
@export var margin_px: int = 16
@export var chamfer: float = 14.0
@export var glow_strength: float = 1.0
@export var pulse: bool = false
@export var show_brackets: bool = true
@export var border_alpha: float = 0.8

var _t: float = 0.0
var _active: bool = true
var _active_color: Color = Color(0.224, 1.0, 0.078)
var _active_glow: float = 0.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	var sb := StyleBoxEmpty.new()
	sb.content_margin_left = float(margin_px)
	sb.content_margin_right = float(margin_px)
	sb.content_margin_top = float(margin_px)
	sb.content_margin_bottom = float(margin_px)
	add_theme_stylebox_override("panel", sb)
	set_process(true)
	queue_redraw()


func _process(delta: float) -> void:
	if pulse:
		_t += delta
		queue_redraw()
	elif _active_glow > 0.0:
		_t += delta
		_active_glow = max(0.0, _active_glow - delta * 3.4)
		queue_redraw()
	elif not _active:
		_active = true
		queue_redraw()


func set_accent(value: Color) -> void:
	accent = value


func flash_success() -> void:
	_active = false
	_active_glow = 1.0
	_t = 0.0
	set_process(true)
	queue_redraw()


func _chamfer_points(w: float, h: float) -> PackedVector2Array:
	var c: float = min(chamfer, min(w, h) * 0.22)
	var top_left := c * 1.15
	var top_right := c * 0.45
	var bottom_right := c * 1.15
	var bottom_left := c * 0.45
	return PackedVector2Array([
		Vector2(top_left, 0.0),
		Vector2(w - top_right, 0.0),
		Vector2(w, top_right),
		Vector2(w, h - bottom_right),
		Vector2(w - bottom_right, h),
		Vector2(bottom_left, h),
		Vector2(0.0, h - bottom_left),
		Vector2(0.0, top_left)
	])


func _draw() -> void:
	var w := size.x
	var h := size.y
	if w < 4.0 or h < 4.0:
		return
	var pts := _chamfer_points(w, h)
	var closed := PackedVector2Array(pts)
	closed.append(pts[0])

	var glow := 0.0
	if _active_glow > 0.0:
		glow = sin(clampf(_active_glow, 0.0, 1.0) * PI)
	var edge_color := accent.lerp(_active_color, clampf(glow * 1.6, 0.0, 1.0))

	var pulse_factor := 1.0
	if pulse:
		pulse_factor = 0.82 + 0.18 * sin(_t * 2.2)
	var line_alpha := clampf((border_alpha + glow * 0.3) * pulse_factor, 0.0, 1.0)

	# Brilho externo em camadas.
	if glow_strength > 0.0:
		var layers := [
			[18.0, 0.035], [10.0, 0.06], [5.0, 0.11], [2.5, 0.2]
		]
		for layer in layers:
			draw_polyline(closed, UiKit.alpha(edge_color, float(layer[1]) * glow_strength * pulse_factor), float(layer[0]), true)

	# Fundo com leve gradiente vertical.
	var top_color := Color(bg_color.r * 1.12, bg_color.g * 1.12, bg_color.b * 1.16, bg_alpha)
	var bottom_color := Color(bg_color.r * 0.78, bg_color.g * 0.78, bg_color.b * 0.9, bg_alpha)
	var colors := PackedColorArray([top_color, top_color, top_color, bottom_color, bottom_color, bottom_color, bottom_color, bottom_color])
	draw_polygon(pts, colors)

	# Duas faixas diagonais bem sutis para dar textura de "sistema".
	var stripe_color := UiKit.alpha(accent, 0.022 + glow * 0.02)
	draw_polyline(PackedVector2Array([Vector2(w * 0.55, 1.0), Vector2(w * 0.72, h - 1.0)]), stripe_color, 28.0, true)
	draw_polyline(PackedVector2Array([Vector2(w * 0.64, 1.0), Vector2(w * 0.81, h - 1.0)]), stripe_color, 9.0, true)

	# Contorno principal.
	draw_polyline(closed, UiKit.alpha(edge_color, line_alpha), 1.5, true)

	# Cantos chanfrados em destaque.
	if show_brackets:
		var c: float = min(chamfer, min(w, h) * 0.22)
		var bright := UiKit.alpha(edge_color, clampf(0.95 * pulse_factor + glow * 0.2, 0.0, 1.0))
		draw_polyline(PackedVector2Array([Vector2(0.0, c * 1.15), Vector2(c * 1.15, 0.0)]), bright, 3.0, true)
		draw_polyline(PackedVector2Array([Vector2(w - c * 1.15, h), Vector2(w, h - c * 1.15)]), bright, 3.0, true)
		# Pequenos traços técnicos no topo.
		draw_line(Vector2(c * 1.15 + 8.0, 5.0), Vector2(c * 1.15 + 46.0, 5.0), UiKit.alpha(edge_color, 0.6), 2.0, true)
		draw_line(Vector2(w - c * 1.15 - 28.0, h - 5.0), Vector2(w - c * 1.15 - 8.0, h - 5.0), UiKit.alpha(edge_color, 0.45), 2.0, true)
