extends Node
## Paleta neon, fontes, tema global e fábricas de controles reutilizáveis.

const CYAN := Color(0.0, 0.898, 1.0)
const PURPLE := Color(0.659, 0.333, 0.969)
const MAGENTA := Color(1.0, 0.180, 0.604)
const GREEN := Color(0.224, 1.0, 0.078)
const YELLOW := Color(1.0, 0.902, 0.0)
const DANGER := Color(1.0, 0.231, 0.361)
const BG := Color(0.02, 0.031, 0.086)
const PANEL := Color(0.043, 0.071, 0.149)
const TEXT := Color(0.91, 0.957, 1.0)
const MUTED := Color(0.549, 0.639, 0.78)
const DIM := Color(0.322, 0.404, 0.549)
const BORDER := Color(0.133, 0.204, 0.353)

var palette: Dictionary = {}
var fonts: Dictionary = {}
var emoji_font: SystemFont
var theme: Theme


func _ready() -> void:
	palette = {
		"cyan": CYAN, "purple": PURPLE, "magenta": MAGENTA, "green": GREEN,
		"yellow": YELLOW, "danger": DANGER, "bg": BG, "panel": PANEL,
		"text": TEXT, "muted": MUTED, "dim": DIM, "border": BORDER
	}
	_load_fonts()
	rebuild_theme()
	if get_tree().root:
		get_tree().root.theme = theme
	get_tree().node_added.connect(_on_node_added)
	if not GameState.theme_changed.is_connected(_on_theme_changed):
		GameState.theme_changed.connect(_on_theme_changed)


func _on_node_added(node: Node) -> void:
	if node is BaseButton and not node.has_meta("_sfx_hooked"):
		node.set_meta("_sfx_hooked", true)
		node.pressed.connect(_on_any_button_pressed)


func _on_any_button_pressed() -> void:
	Sfx.play("click")


func _on_theme_changed() -> void:
	rebuild_theme()
	if get_tree().root:
		get_tree().root.theme = theme


# ---------------------------------------------------------------------------
# Cores
# ---------------------------------------------------------------------------

func accent() -> Color:
	return GameState.accent_color()


func accent2() -> Color:
	return GameState.accent_2_color()


func alpha(color: Color, a: float) -> Color:
	return Color(color.r, color.g, color.b, clampf(a, 0.0, 1.0))


func lighten(color: Color, amount: float) -> Color:
	return color.lightened(amount)


func darken(color: Color, amount: float) -> Color:
	return color.darkened(amount)


func hex(color: Color) -> String:
	return "#" + color.to_html(false).to_upper()


# ---------------------------------------------------------------------------
# Fontes
# ---------------------------------------------------------------------------

func _load_fonts() -> void:
	emoji_font = SystemFont.new()
	emoji_font.font_names = PackedStringArray([
		"Segoe UI Emoji", "Noto Color Emoji", "Apple Color Emoji",
		"Segoe UI Symbol", "DejaVu Sans"
	])
	emoji_font.font_weight = 400
	var fallback: Font = ThemeDB.fallback_font
	var inter: Font = _load_font("res://assets/fonts/Inter.ttf", fallback)
	var orbitron: Font = _load_font("res://assets/fonts/Orbitron.ttf", fallback)
	var rajdhani_semibold: Font = _load_font("res://assets/fonts/Rajdhani-SemiBold.ttf", fallback)
	var rajdhani_bold: Font = _load_font("res://assets/fonts/Rajdhani-Bold.ttf", fallback)
	var jetbrains: Font = _load_font("res://assets/fonts/JetBrainsMono.ttf", fallback)
	var press_start: Font = _load_font("res://assets/fonts/PressStart2P.ttf", fallback)

	fonts["body"] = _variation(inter, 400)
	fonts["body_medium"] = _variation(inter, 550)
	fonts["body_bold"] = _variation(inter, 700)
	fonts["title"] = _variation(orbitron, 700)
	fonts["title_heavy"] = _variation(orbitron, 900)
	fonts["heading"] = _variation(rajdhani_semibold, 400)
	fonts["heading_bold"] = _variation(rajdhani_bold, 400)
	fonts["mono"] = _variation(jetbrains, 500)
	fonts["pixel"] = _variation(press_start, 400)
	fonts["emoji"] = emoji_font


func _load_font(path: String, fallback: Font) -> Font:
	if not ResourceLoader.exists(path):
		return fallback
	var res: Resource = load(path)
	if res is Font:
		return res
	return fallback


func _variation(base: Font, weight: int) -> FontVariation:
	var fv := FontVariation.new()
	fv.base_font = base
	var ts := TextServerManager.get_primary_interface()
	if ts != null:
		var tag := ts.name_to_tag("wght")
		if weight != 400:
			fv.variation_opentype = {tag: weight}
	fv.fallbacks = [emoji_font]
	return fv


func get_font(key: String) -> Font:
	return fonts.get(key, fonts.get("body", ThemeDB.fallback_font))


func editor_font_key(font_name: String = "") -> String:
	var key := font_name
	if key.is_empty():
		key = str(GameState.data.get("settings", {}).get("editor_font", "Inter"))
	match key:
		"Orbitron":
			return "title"
		"Rajdhani":
			return "heading"
		"JetBrains Mono":
			return "mono"
	return "body"


func editor_font(font_name: String = "") -> Font:
	return get_font(editor_font_key(font_name))


func font_tag(font_name: String) -> String:
	var path := str(GameState.FONT_FILES.get(font_name, ""))
	if path.is_empty():
		return ""
	return "[font=%s]" % path


# ---------------------------------------------------------------------------
# Tema global
# ---------------------------------------------------------------------------

func make_sb(bg: Color, border: Color, border_w: int = 1, radius: int = 4, shadow: Color = Color(0, 0, 0, 0), shadow_size: int = 0, margin_h: float = 12.0, margin_v: float = 9.0) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(radius)
	sb.shadow_color = shadow
	sb.shadow_size = shadow_size
	sb.shadow_offset = Vector2.ZERO
	sb.anti_aliasing = true
	sb.content_margin_left = margin_h
	sb.content_margin_right = margin_h
	sb.content_margin_top = margin_v
	sb.content_margin_bottom = margin_v
	return sb


func _empty_sb(margin_h: float = 0.0, margin_v: float = 0.0) -> StyleBoxEmpty:
	var sb := StyleBoxEmpty.new()
	sb.content_margin_left = margin_h
	sb.content_margin_right = margin_h
	sb.content_margin_top = margin_v
	sb.content_margin_bottom = margin_v
	return sb


func rebuild_theme() -> void:
	theme = _build_theme()


func _build_theme() -> Theme:
	var t := Theme.new()
	var ac := accent()
	var ac2 := accent2()
	t.default_font = get_font("body")
	t.default_font_size = 15

	# Label
	t.set_font("font", "Label", get_font("body"))
	t.set_font_size("font_size", "Label", 15)
	t.set_color("font_color", "Label", TEXT)
	t.set_color("font_shadow_color", "Label", Color(0, 0, 0, 0))

	# Painéis e separadores
	t.set_stylebox("panel", "Panel", make_sb(Color(PANEL, 0.9), BORDER, 1, 4, Color(0, 0, 0, 0), 0, 14.0, 12.0))
	t.set_stylebox("panel", "PanelContainer", _empty_sb())
	t.set_stylebox("panel", "PopupPanel", make_sb(Color(0.027, 0.043, 0.102, 0.99), ac, 1, 6, alpha(ac, 0.35), 14, 6.0, 6.0))
	t.set_stylebox("panel", "TooltipPanel", make_sb(Color(0.027, 0.043, 0.102, 0.98), ac, 1, 4, Color(0, 0, 0, 0), 0, 10.0, 6.0))
	t.set_font("font", "TooltipLabel", get_font("body"))
	t.set_font_size("font_size", "TooltipLabel", 13)
	t.set_color("font_color", "TooltipLabel", TEXT)
	var sep_line := StyleBoxLine.new()
	sep_line.color = BORDER
	sep_line.thickness = 1
	t.set_stylebox("separator", "HSeparator", sep_line)
	t.set_stylebox("separator", "VSeparator", sep_line)
	t.set_constant("separation", "HSeparator", 10)
	t.set_constant("separation", "VSeparator", 10)

	# Botões
	var base_normal := make_sb(Color(0.055, 0.09, 0.18, 0.92), BORDER, 1, 4, Color(0, 0, 0, 0), 0, 15.0, 9.0)
	var base_hover := make_sb(Color(0.08, 0.13, 0.25, 0.96), alpha(ac, 0.85), 1, 4, alpha(ac, 0.22), 8, 15.0, 9.0)
	var base_pressed := make_sb(Color(ac, 0.24), ac, 1, 4, alpha(ac, 0.3), 8, 15.0, 9.0)
	var base_focus := make_sb(Color(0, 0, 0, 0), alpha(ac, 0.75), 1, 4, Color(0, 0, 0, 0), 0, 15.0, 9.0)
	base_focus.set_expand_margin_all(2.0)
	_define_button(t, "Button", "", base_normal, base_hover, base_pressed, base_focus,
		get_font("heading"), 16, TEXT, Color.WHITE, Color.WHITE, alpha(MUTED, 0.45))

	# Botão principal
	var pri_normal := make_sb(Color(ac, 0.18), ac, 2, 4, alpha(ac, 0.4), 10, 18.0, 11.0)
	var pri_hover := make_sb(Color(ac, 0.32), lighten(ac, 0.25), 2, 4, alpha(ac, 0.6), 16, 18.0, 11.0)
	var pri_pressed := make_sb(Color(ac, 0.44), Color.WHITE, 2, 4, alpha(ac, 0.35), 6, 18.0, 11.0)
	var pri_focus := make_sb(Color(0, 0, 0, 0), Color.WHITE, 1, 4, Color(0, 0, 0, 0), 0, 18.0, 11.0)
	pri_focus.set_expand_margin_all(2.0)
	_define_button(t, "PrimaryButton", "PrimaryButton", pri_normal, pri_hover, pri_pressed, pri_focus,
		get_font("heading_bold"), 19, Color.WHITE, Color.WHITE, Color.WHITE, alpha(MUTED, 0.45))

	# Botão de perigo
	var danger_normal := make_sb(Color(MAGENTA, 0.12), alpha(MAGENTA, 0.8), 1, 4, alpha(MAGENTA, 0.25), 6, 16.0, 10.0)
	var danger_hover := make_sb(Color(MAGENTA, 0.26), lighten(MAGENTA, 0.2), 1, 4, alpha(MAGENTA, 0.5), 12, 16.0, 10.0)
	var danger_pressed := make_sb(Color(MAGENTA, 0.42), Color.WHITE, 1, 4, Color(0, 0, 0, 0), 0, 16.0, 10.0)
	_define_button(t, "DangerButton", "DangerButton", danger_normal, danger_hover, danger_pressed, pri_focus,
		get_font("heading_bold"), 17, Color.WHITE, Color.WHITE, Color.WHITE, alpha(MUTED, 0.6))

	# Botão de sucesso
	var ok_normal := make_sb(Color(GREEN, 0.12), alpha(GREEN, 0.85), 1, 4, alpha(GREEN, 0.25), 6, 14.0, 8.0)
	var ok_hover := make_sb(Color(GREEN, 0.26), lighten(GREEN, 0.25), 1, 4, alpha(GREEN, 0.5), 12, 14.0, 8.0)
	var ok_pressed := make_sb(Color(GREEN, 0.4), Color.WHITE, 1, 4, Color(0, 0, 0, 0), 0, 14.0, 8.0)
	_define_button(t, "CompleteButton", "CompleteButton", ok_normal, ok_hover, ok_pressed, pri_focus,
		get_font("heading_bold"), 15, Color(0.82, 1.0, 0.78), Color.WHITE, Color.WHITE, alpha(MUTED, 0.5))

	# Botão fantasma
	var ghost_normal := make_sb(Color(0.035, 0.06, 0.13, 0.65), alpha(BORDER, 0.95), 1, 4, Color(0, 0, 0, 0), 0, 14.0, 9.0)
	var ghost_hover := make_sb(Color(ac, 0.1), alpha(ac, 0.8), 1, 4, alpha(ac, 0.2), 8, 14.0, 9.0)
	var ghost_pressed := make_sb(Color(ac, 0.2), ac, 1, 4, Color(0, 0, 0, 0), 0, 14.0, 9.0)
	_define_button(t, "GhostButton", "GhostButton", ghost_normal, ghost_hover, ghost_pressed, pri_focus,
		get_font("heading"), 16, TEXT, Color.WHITE, Color.WHITE, alpha(MUTED, 0.45))

	# Abas de navegação
	var tab_normal := make_sb(Color(0, 0, 0, 0), Color(0, 0, 0, 0), 0, 3, Color(0, 0, 0, 0), 0, 16.0, 9.0)
	var tab_hover := make_sb(Color(ac, 0.07), alpha(ac, 0.25), 1, 3, Color(0, 0, 0, 0), 0, 16.0, 9.0)
	var tab_pressed := make_sb(Color(ac, 0.16), ac, 1, 3, alpha(ac, 0.25), 8, 16.0, 9.0)
	_define_button(t, "TabButton", "TabButton", tab_normal, tab_hover, tab_pressed, pri_focus,
		get_font("heading_bold"), 17, MUTED, Color.WHITE, Color.WHITE, alpha(MUTED, 0.45))

	# Botão de ícone
	var icon_normal := make_sb(Color(ac, 0.03), alpha(BORDER, 0.9), 1, 3, Color(0, 0, 0, 0), 0, 8.0, 5.0)
	var icon_hover := make_sb(Color(ac, 0.16), alpha(ac, 0.9), 1, 3, alpha(ac, 0.25), 6, 8.0, 5.0)
	var icon_pressed := make_sb(Color(ac, 0.28), ac, 1, 3, Color(0, 0, 0, 0), 0, 8.0, 5.0)
	_define_button(t, "IconButton", "IconButton", icon_normal, icon_hover, icon_pressed, pri_focus,
		get_font("body"), 14, TEXT, Color.WHITE, Color.WHITE, alpha(MUTED, 0.35))

	# Mini botão
	var mini_normal := make_sb(Color(ac, 0.05), alpha(BORDER, 0.95), 1, 3, Color(0, 0, 0, 0), 0, 9.0, 4.0)
	var mini_hover := make_sb(Color(ac, 0.17), alpha(ac, 0.85), 1, 3, alpha(ac, 0.2), 6, 9.0, 4.0)
	var mini_pressed := make_sb(Color(ac, 0.3), ac, 1, 3, Color(0, 0, 0, 0), 0, 9.0, 4.0)
	_define_button(t, "MiniButton", "MiniButton", mini_normal, mini_hover, mini_pressed, pri_focus,
		get_font("heading_bold"), 13, TEXT, Color.WHITE, Color.WHITE, alpha(MUTED, 0.4))

	# Botão de ferramenta (editor de texto)
	var tool_normal := make_sb(Color(0.03, 0.055, 0.115, 0.95), alpha(BORDER, 0.95), 1, 3, Color(0, 0, 0, 0), 0, 8.0, 5.0)
	var tool_hover := make_sb(Color(ac, 0.16), alpha(ac, 0.85), 1, 3, Color(0, 0, 0, 0), 0, 8.0, 5.0)
	var tool_pressed := make_sb(Color(ac, 0.3), ac, 1, 3, Color(0, 0, 0, 0), 0, 8.0, 5.0)
	_define_button(t, "ToolButton", "ToolButton", tool_normal, tool_hover, tool_pressed, pri_focus,
		get_font("body_bold"), 13, TEXT, Color.WHITE, Color.WHITE, alpha(MUTED, 0.4))

	# Chip (filtros e seletores)
	var chip_normal := make_sb(Color(0.03, 0.055, 0.115, 0.8), alpha(BORDER, 0.95), 1, 16, Color(0, 0, 0, 0), 0, 12.0, 5.0)
	var chip_hover := make_sb(Color(ac, 0.14), alpha(ac, 0.8), 1, 16, Color(0, 0, 0, 0), 0, 12.0, 5.0)
	var chip_pressed := make_sb(Color(ac, 0.26), ac, 1, 16, alpha(ac, 0.22), 6, 12.0, 5.0)
	_define_button(t, "ChipButton", "ChipButton", chip_normal, chip_hover, chip_pressed, pri_focus,
		get_font("heading_bold"), 14, MUTED, Color.WHITE, Color.WHITE, alpha(MUTED, 0.4))
	t.set_constant("outline_size", "ChipButton", 0)

	# Item de lista (notas)
	var item_normal := make_sb(Color(0.03, 0.055, 0.115, 0.55), Color(0.09, 0.14, 0.27, 0.8), 1, 4, Color(0, 0, 0, 0), 0, 10.0, 7.0)
	var item_hover := make_sb(Color(ac, 0.1), alpha(ac, 0.55), 1, 4, Color(0, 0, 0, 0), 0, 10.0, 7.0)
	var item_pressed := make_sb(Color(ac, 0.19), ac, 1, 4, alpha(ac, 0.2), 6, 10.0, 7.0)
	_define_button(t, "ItemButton", "ItemButton", item_normal, item_hover, item_pressed, pri_focus,
		get_font("body_medium"), 14, TEXT, Color.WHITE, Color.WHITE, alpha(MUTED, 0.4))

	# Botão de link
	var flat_normal := make_sb(Color(0, 0, 0, 0), Color(0, 0, 0, 0), 0, 3, Color(0, 0, 0, 0), 0, 6.0, 3.0)
	var flat_hover := make_sb(Color(ac, 0.1), Color(0, 0, 0, 0), 0, 3, Color(0, 0, 0, 0), 0, 6.0, 3.0)
	var flat_pressed := make_sb(Color(ac, 0.2), Color(0, 0, 0, 0), 0, 3, Color(0, 0, 0, 0), 0, 6.0, 3.0)
	_define_button(t, "FlatLink", "FlatLink", flat_normal, flat_hover, flat_pressed, pri_focus,
		get_font("body_medium"), 13, ac, lighten(ac, 0.3), ac2, alpha(MUTED, 0.4))

	# Campos de texto
	t.set_font("font", "LineEdit", get_font("body"))
	t.set_font_size("font_size", "LineEdit", 15)
	t.set_color("font_color", "LineEdit", TEXT)
	t.set_color("font_selected_color", "LineEdit", Color.WHITE)
	t.set_color("font_placeholder_color", "LineEdit", alpha(MUTED, 0.65))
	t.set_color("caret_color", "LineEdit", ac)
	t.set_color("selection_color", "LineEdit", alpha(ac, 0.35))
	t.set_stylebox("normal", "LineEdit", make_sb(Color(0.024, 0.043, 0.094, 0.95), BORDER, 1, 4, Color(0, 0, 0, 0), 0, 11.0, 8.0))
	t.set_stylebox("focus", "LineEdit", make_sb(Color(0.03, 0.055, 0.12, 0.98), ac, 1, 4, alpha(ac, 0.25), 6, 11.0, 8.0))
	t.set_stylebox("read_only", "LineEdit", make_sb(Color(0.024, 0.035, 0.075, 0.7), alpha(BORDER, 0.6), 1, 4, Color(0, 0, 0, 0), 0, 11.0, 8.0))
	t.set_constant("caret_width", "LineEdit", 2)

	t.set_font("font", "TextEdit", get_font("body"))
	t.set_font_size("font_size", "TextEdit", 15)
	t.set_color("font_color", "TextEdit", TEXT)
	t.set_color("font_selected_color", "TextEdit", Color.WHITE)
	t.set_color("font_readonly_color", "TextEdit", MUTED)
	t.set_color("font_placeholder_color", "TextEdit", alpha(MUTED, 0.65))
	t.set_color("caret_color", "TextEdit", ac)
	t.set_color("selection_color", "TextEdit", alpha(ac, 0.35))
	t.set_color("current_line_color", "TextEdit", Color(1, 1, 1, 0.025))
	t.set_color("background_color", "TextEdit", Color(0, 0, 0, 0))
	t.set_stylebox("normal", "TextEdit", make_sb(Color(0.024, 0.043, 0.094, 0.96), BORDER, 1, 4, Color(0, 0, 0, 0), 0, 12.0, 10.0))
	t.set_stylebox("focus", "TextEdit", make_sb(Color(0.026, 0.05, 0.11, 0.98), ac, 1, 4, alpha(ac, 0.22), 6, 12.0, 10.0))
	t.set_stylebox("read_only", "TextEdit", make_sb(Color(0.024, 0.035, 0.075, 0.8), alpha(BORDER, 0.6), 1, 4, Color(0, 0, 0, 0), 0, 12.0, 10.0))
	t.set_constant("line_spacing", "TextEdit", 4)
	t.set_constant("caret_width", "TextEdit", 2)

	# OptionButton
	t.set_font("font", "OptionButton", get_font("heading"))
	t.set_font_size("font_size", "OptionButton", 15)
	t.set_color("font_color", "OptionButton", TEXT)
	t.set_color("font_hover_color", "OptionButton", Color.WHITE)
	t.set_color("font_pressed_color", "OptionButton", Color.WHITE)
	t.set_color("font_focus_color", "OptionButton", Color.WHITE)
	t.set_color("font_disabled_color", "OptionButton", alpha(MUTED, 0.45))
	t.set_stylebox("normal", "OptionButton", make_sb(Color(0.03, 0.055, 0.115, 0.96), BORDER, 1, 4, Color(0, 0, 0, 0), 0, 12.0, 8.0))
	t.set_stylebox("hover", "OptionButton", make_sb(Color(ac, 0.13), alpha(ac, 0.85), 1, 4, alpha(ac, 0.2), 6, 12.0, 8.0))
	t.set_stylebox("pressed", "OptionButton", make_sb(Color(ac, 0.22), ac, 1, 4, Color(0, 0, 0, 0), 0, 12.0, 8.0))
	t.set_stylebox("focus", "OptionButton", make_sb(Color(0, 0, 0, 0), alpha(ac, 0.7), 1, 4, Color(0, 0, 0, 0), 0, 12.0, 8.0))
	t.set_stylebox("disabled", "OptionButton", make_sb(Color(0.03, 0.045, 0.085, 0.7), alpha(BORDER, 0.5), 1, 4, Color(0, 0, 0, 0), 0, 12.0, 8.0))
	t.set_constant("arrow_margin", "OptionButton", 12)

	# PopupMenu
	t.set_font("font", "PopupMenu", get_font("body"))
	t.set_font_size("font_size", "PopupMenu", 14)
	t.set_color("font_color", "PopupMenu", TEXT)
	t.set_color("font_hover_color", "PopupMenu", Color.WHITE)
	t.set_color("font_disabled_color", "PopupMenu", alpha(MUTED, 0.4))
	t.set_color("font_separator_color", "PopupMenu", MUTED)
	t.set_stylebox("panel", "PopupMenu", make_sb(Color(0.027, 0.043, 0.102, 0.99), ac, 1, 5, alpha(ac, 0.3), 12, 6.0, 6.0))
	t.set_stylebox("hover", "PopupMenu", make_sb(Color(ac, 0.18), ac, 0, 3, Color(0, 0, 0, 0), 0, 8.0, 6.0))
	t.set_stylebox("separator", "PopupMenu", sep_line)
	t.set_constant("v_separation", "PopupMenu", 8)
	t.set_constant("h_separation", "PopupMenu", 8)

	# RichTextLabel
	t.set_font("normal_font", "RichTextLabel", get_font("body"))
	t.set_font("bold_font", "RichTextLabel", get_font("body_bold"))
	t.set_font("italics_font", "RichTextLabel", get_font("body"))
	t.set_font("bold_italics_font", "RichTextLabel", get_font("body_bold"))
	t.set_font("mono_font", "RichTextLabel", get_font("mono"))
	t.set_font_size("normal_font_size", "RichTextLabel", 15)
	t.set_font_size("bold_font_size", "RichTextLabel", 15)
	t.set_font_size("italics_font_size", "RichTextLabel", 15)
	t.set_font_size("bold_italics_font_size", "RichTextLabel", 15)
	t.set_font_size("mono_font_size", "RichTextLabel", 15)
	t.set_color("default_color", "RichTextLabel", TEXT)
	t.set_color("font_selected_color", "RichTextLabel", Color.WHITE)
	t.set_color("selection_color", "RichTextLabel", alpha(ac, 0.35))
	t.set_stylebox("normal", "RichTextLabel", _empty_sb())
	t.set_stylebox("focus", "RichTextLabel", _empty_sb())
	t.set_constant("line_separation", "RichTextLabel", 4)

	# SpinBox e CheckButton
	t.set_font("font", "SpinBox", get_font("body_medium"))
	t.set_font_size("font_size", "SpinBox", 15)
	t.set_color("font_color", "SpinBox", TEXT)
	t.set_color("font_selected_color", "SpinBox", Color.WHITE)
	t.set_font("font", "CheckButton", get_font("heading"))
	t.set_font_size("font_size", "CheckButton", 16)
	t.set_color("font_color", "CheckButton", TEXT)
	t.set_color("font_hover_color", "CheckButton", Color.WHITE)
	t.set_color("font_pressed_color", "CheckButton", ac)
	t.set_color("font_hover_pressed_color", "CheckButton", lighten(ac, 0.2))
	t.set_color("font_focus_color", "CheckButton", Color.WHITE)

	# Barra de progresso (usada em resumos)
	t.set_font("font", "ProgressBar", get_font("mono"))
	t.set_font_size("font_size", "ProgressBar", 12)
	t.set_color("font_color", "ProgressBar", Color.WHITE)
	t.set_stylebox("background", "ProgressBar", make_sb(Color(0.02, 0.035, 0.08, 0.9), alpha(ac, 0.35), 1, 3, Color(0, 0, 0, 0), 0, 0.0, 0.0))
	t.set_stylebox("fill", "ProgressBar", make_sb(Color(ac, 0.85), ac, 0, 3, alpha(ac, 0.45), 5, 0.0, 0.0))

	return t


func _define_button(t: Theme, type_name: String, variation: String, normal: StyleBox, hover: StyleBox, pressed: StyleBox, focus: StyleBox, font: Font, font_size: int, color_normal: Color, color_hover: Color, color_pressed: Color, color_disabled: Color) -> void:
	if not variation.is_empty():
		t.set_type_variation(variation, "Button")
	t.set_stylebox("normal", type_name, normal)
	t.set_stylebox("hover", type_name, hover)
	t.set_stylebox("pressed", type_name, pressed)
	t.set_stylebox("hover_pressed", type_name, pressed)
	t.set_stylebox("disabled", type_name, make_sb(Color(0.03, 0.045, 0.085, 0.55), alpha(BORDER, 0.45), 1, 4, Color(0, 0, 0, 0), 0, 12.0, 8.0))
	t.set_stylebox("focus", type_name, focus)
	t.set_font("font", type_name, font)
	t.set_font_size("font_size", type_name, font_size)
	t.set_color("font_color", type_name, color_normal)
	t.set_color("font_hover_color", type_name, color_hover)
	t.set_color("font_pressed_color", type_name, color_pressed)
	t.set_color("font_hover_pressed_color", type_name, color_pressed)
	t.set_color("font_focus_color", type_name, color_hover)
	t.set_color("font_disabled_color", type_name, color_disabled)
	t.set_constant("h_separation", type_name, 8)
	t.set_constant("outline_size", type_name, 0)


# ---------------------------------------------------------------------------
# Fábricas de controles
# ---------------------------------------------------------------------------

func make_label(text: String, font_size: int = 15, color: Color = TEXT, font_key: String = "body") -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_override("font", get_font(font_key))
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	return label


func make_wrapped_label(text: String, font_size: int = 14, color: Color = MUTED, font_key: String = "body") -> Label:
	var label := make_label(text, font_size, color, font_key)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return label


func make_title(text: String, font_size: int = 22, color: Color = TEXT) -> Label:
	var label := make_label(text, font_size, color, "title")
	return label


func make_glow_label(text: String, font_size: int = 24, color: Color = TEXT, font_key: String = "title_heavy") -> Label:
	var label := make_label(text, font_size, color, font_key)
	apply_glow(label, color, 8)
	return label


func make_section(text: String, color: Color = MUTED, font_size: int = 14) -> Label:
	var label := make_label(text, font_size, color, "heading_bold")
	return label


func make_emoji(text: String, font_size: int = 22) -> Label:
	var label := make_label(text, font_size, TEXT, "emoji")
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return label


func apply_glow(label: Label, color: Color, strength: int = 8) -> void:
	var soft: int = max(3, int(round(float(strength) * 0.7)))
	label.add_theme_color_override("font_outline_color", alpha(color, 0.26))
	label.add_theme_constant_override("outline_size", soft)
	label.add_theme_color_override("font_shadow_color", alpha(color, 0.32))
	label.add_theme_constant_override("shadow_outline_size", strength)
	label.add_theme_constant_override("shadow_offset_x", 0)
	label.add_theme_constant_override("shadow_offset_y", 0)


func make_button(text: String, variation: String = "GhostButton") -> Button:
	var button := Button.new()
	button.text = text
	button.theme_type_variation = variation
	button.focus_mode = Control.FOCUS_ALL
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	return button


func make_icon_button(icon_text: String, tooltip: String = "") -> Button:
	var button := make_button(icon_text, "IconButton")
	button.tooltip_text = tooltip
	button.custom_minimum_size = Vector2(30, 28)
	return button


func make_vbox(separation: int = 10) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", separation)
	return box


func make_hbox(separation: int = 10) -> HBoxContainer:
	var box := HBoxContainer.new()
	box.add_theme_constant_override("separation", separation)
	return box


func make_margin(left: int, top: int, right: int, bottom: int) -> MarginContainer:
	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", left)
	m.add_theme_constant_override("margin_top", top)
	m.add_theme_constant_override("margin_right", right)
	m.add_theme_constant_override("margin_bottom", bottom)
	return m


func make_spacer(expand_h: bool = true, expand_v: bool = false, min_size: Vector2 = Vector2.ZERO) -> Control:
	var c := Control.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.custom_minimum_size = min_size
	if expand_h:
		c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if expand_v:
		c.size_flags_vertical = Control.SIZE_EXPAND_FILL
	return c


func make_divider(color: Color = BORDER) -> HSeparator:
	var sep := HSeparator.new()
	var line := StyleBoxLine.new()
	line.color = color
	line.thickness = 1
	sep.add_theme_stylebox_override("separator", line)
	return sep


func make_pill(text: String, color: Color, font_size: int = 12) -> PanelContainer:
	var panel := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = alpha(color, 0.13)
	sb.border_color = alpha(color, 0.7)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(10)
	sb.content_margin_left = 8.0
	sb.content_margin_right = 8.0
	sb.content_margin_top = 2.0
	sb.content_margin_bottom = 2.0
	panel.add_theme_stylebox_override("panel", sb)
	var label := make_label(text, font_size, color, "heading_bold")
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	panel.add_child(label)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return panel


func make_card(accent_color: Color, margin_h: int = 10, margin_v: int = 7, bg: Color = PANEL) -> PanelContainer:
	var panel := PanelContainer.new()
	var sb := make_sb(Color(bg, 0.72), alpha(accent_color, 0.28), 1, 4, Color(0, 0, 0, 0), 0, float(margin_h), float(margin_v))
	panel.add_theme_stylebox_override("panel", sb)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return panel


func clear_children(node: Node) -> void:
	for child in node.get_children():
		node.remove_child(child)
		child.queue_free()


func set_margins(panel: PanelContainer, left: int, top: int, right: int, bottom: int, accent_color: Color = BORDER, radius: int = 4, bg: Color = PANEL) -> void:
	var sb := make_sb(Color(bg, 0.75), accent_color, 1, radius, Color(0, 0, 0, 0), 0, 0.0, 0.0)
	sb.content_margin_left = float(left)
	sb.content_margin_top = float(top)
	sb.content_margin_right = float(right)
	sb.content_margin_bottom = float(bottom)
	panel.add_theme_stylebox_override("panel", sb)
