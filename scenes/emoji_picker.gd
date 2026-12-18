extends PopupPanel
## Seletor rápido de emojis, reutilizado no status, no editor de tarefas e nas configurações.

signal emoji_selected(emoji: String)

var _grid: GridContainer
var _built: bool = false


func _ready() -> void:
	_build()
	about_to_popup.connect(_on_about_to_popup)
	if not GameState.theme_changed.is_connected(_on_theme_changed):
		GameState.theme_changed.connect(_on_theme_changed)


func _on_about_to_popup() -> void:
	theme = UiKit.theme


func _on_theme_changed() -> void:
	theme = UiKit.theme


func _build() -> void:
	if _built:
		return
	_built = true
	theme = UiKit.theme
	var margin := UiKit.make_margin(14, 12, 14, 14)
	add_child(margin)
	var box := UiKit.make_vbox(8)
	margin.add_child(box)
	var header := UiKit.make_hbox(8)
	box.add_child(header)
	header.add_child(UiKit.make_section("ESCOLHA UM EMOJI", UiKit.accent(), 14))
	header.add_child(UiKit.make_spacer())
	header.add_child(UiKit.make_label("clique para selecionar", 11, UiKit.MUTED))
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(336, 208)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(scroll)
	_grid = GridContainer.new()
	_grid.columns = 7
	_grid.add_theme_constant_override("h_separation", 5)
	_grid.add_theme_constant_override("v_separation", 5)
	scroll.add_child(_grid)

	var all: Array = []
	for e in GameState.AVATAR_CHOICES:
		if not all.has(e):
			all.append(e)
	for e in GameState.EMOJI_CHOICES:
		if not all.has(e):
			all.append(e)
	for emoji in all:
		var btn := Button.new()
		btn.text = str(emoji)
		btn.theme_type_variation = "ToolButton"
		btn.custom_minimum_size = Vector2(41, 38)
		btn.add_theme_font_override("font", UiKit.emoji_font)
		btn.add_theme_font_size_override("font_size", 21)
		btn.tooltip_text = "Selecionar"
		btn.pressed.connect(_on_emoji_pressed.bind(str(emoji)))
		_grid.add_child(btn)


func _on_emoji_pressed(emoji: String) -> void:
	emoji_selected.emit(emoji)
	hide()


func open(_current: String = "") -> void:
	if not _built:
		_build()
	popup_centered(Vector2i(384, 300))
