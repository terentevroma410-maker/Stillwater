extends Control

signal closed

const REBIND_TIMEOUT := 10.0
const PANEL_COLOR := Color(0.035, 0.045, 0.055, 0.96)
const TEXT_COLOR := Color(0.66, 0.69, 0.7)

var locale_manager: Variant

var _title: Label
var _tabs: TabContainer
var _language: OptionButton
var _volume: HSlider
var _sensitivity: HSlider
var _language_label: Label
var _volume_label: Label
var _sensitivity_label: Label
var _boat_hint: Label
var _binding_hint: Label
var _binding_buttons: Dictionary = {}
var _binding_labels: Dictionary = {}
var _back: Button
var _reset_controls: Button
var _capturing_action := ""
var _capture_time_left := 0.0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	locale_manager = get_node("/root/LocaleManager")
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build_ui()
	locale_manager.language_changed.connect(_refresh_text)
	locale_manager.settings_changed.connect(_refresh_values)
	_refresh_text(locale_manager.language_code)
	_refresh_values()

func _build_ui() -> void:
	var shade := ColorRect.new()
	shade.color = Color(0.015, 0.02, 0.03, 0.82)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(shade)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(740, 610)
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	var style := StyleBoxFlat.new()
	style.bg_color = PANEL_COLOR
	style.border_color = Color(0.25, 0.29, 0.31, 0.45)
	style.set_border_width_all(1)
	style.set_content_margin_all(28)
	panel.add_theme_stylebox_override("panel", style)
	center.add_child(panel)

	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 14)
	panel.add_child(stack)

	_title = Label.new()
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.add_theme_font_size_override("font_size", 30)
	stack.add_child(_title)

	_tabs = TabContainer.new()
	_tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_tabs.tab_changed.connect(_on_tab_changed)
	stack.add_child(_tabs)
	_build_general_tab()
	_build_controls_tab()

	_back = Button.new()
	_back.custom_minimum_size.y = 44
	_back.flat = true
	stack.add_child(_back)
	_back.pressed.connect(_close)

func _build_general_tab() -> void:
	var page := VBoxContainer.new()
	page.name = "General"
	page.add_theme_constant_override("separation", 12)
	_tabs.add_child(page)

	_language_label = _add_label(page)
	_language = OptionButton.new()
	_language.custom_minimum_size.y = 42
	for index in locale_manager.LANGUAGES.size():
		_language.add_item(locale_manager.LANGUAGE_NAMES[index])
		_language.set_item_metadata(index, locale_manager.LANGUAGES[index])
	page.add_child(_language)
	_language.item_selected.connect(_on_language_selected)

	_volume_label = _add_label(page)
	_volume = HSlider.new()
	_volume.min_value = 0.0
	_volume.max_value = 1.0
	_volume.step = 0.01
	_volume.custom_minimum_size.y = 28
	page.add_child(_volume)
	_volume.value_changed.connect(locale_manager.set_master_volume)

	_sensitivity_label = _add_label(page)
	_sensitivity = HSlider.new()
	_sensitivity.min_value = 0.0005
	_sensitivity.max_value = 0.01
	_sensitivity.step = 0.0001
	_sensitivity.custom_minimum_size.y = 28
	page.add_child(_sensitivity)
	_sensitivity.value_changed.connect(locale_manager.set_mouse_sensitivity)

func _build_controls_tab() -> void:
	var page := VBoxContainer.new()
	page.name = "Controls"
	page.add_theme_constant_override("separation", 10)
	_tabs.add_child(page)

	_boat_hint = _add_label(page)
	_boat_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_boat_hint.custom_minimum_size.y = 36

	_binding_hint = _add_label(page)
	_binding_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_binding_hint.custom_minimum_size.y = 38

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	page.add_child(scroll)
	var bindings := VBoxContainer.new()
	bindings.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bindings.add_theme_constant_override("separation", 6)
	scroll.add_child(bindings)

	for action in locale_manager.get_control_actions():
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		bindings.add_child(row)
		var action_label := _add_label(row)
		action_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_binding_labels[action] = action_label
		var button := Button.new()
		button.custom_minimum_size = Vector2(240, 40)
		button.size_flags_horizontal = Control.SIZE_SHRINK_END
		button.add_theme_color_override("font_color", TEXT_COLOR)
		button.add_theme_color_override("font_hover_color", Color(0.9, 0.92, 0.92))
		row.add_child(button)
		button.pressed.connect(_begin_rebind.bind(action))
		_binding_buttons[action] = button

	_reset_controls = Button.new()
	_reset_controls.custom_minimum_size.y = 40
	_reset_controls.flat = true
	page.add_child(_reset_controls)
	_reset_controls.pressed.connect(_reset_bindings)

func _add_label(parent: Control) -> Label:
	var label := Label.new()
	label.add_theme_color_override("font_color", TEXT_COLOR)
	parent.add_child(label)
	return label

func _on_language_selected(index: int) -> void:
	locale_manager.set_language(String(_language.get_item_metadata(index)))

func _refresh_text(_language_code: String) -> void:
	_tabs.set_tab_title(0, locale_manager.tr_key("settings"))
	_tabs.set_tab_title(1, locale_manager.tr_key("controls"))
	_title.text = locale_manager.tr_key("controls" if _tabs.current_tab == 1 else "settings")
	_language_label.text = locale_manager.tr_key("language")
	_volume_label.text = locale_manager.tr_key("volume")
	_sensitivity_label.text = locale_manager.tr_key("sensitivity")
	_boat_hint.text = locale_manager.tr_key("control_boat_hint")
	_binding_hint.text = locale_manager.tr_key("control_rebind_hint")
	_reset_controls.text = locale_manager.tr_key("control_reset")
	_back.text = locale_manager.tr_key("back")
	var selected: int = locale_manager.LANGUAGES.find(locale_manager.language_code)
	if selected >= 0:
		_language.select(selected)
	_refresh_binding_buttons()

func _refresh_values() -> void:
	if is_instance_valid(_volume):
		_volume.set_value_no_signal(locale_manager.master_volume)
		_sensitivity.set_value_no_signal(locale_manager.mouse_sensitivity)
	_refresh_binding_buttons()

func _refresh_binding_buttons() -> void:
	for action in _binding_buttons:
		var button := _binding_buttons[action] as Button
		var label := _binding_labels[action] as Label
		label.text = locale_manager.tr_key("control_" + action)
		var binding_text: String = locale_manager.get_control_binding_text(action)
		button.text = binding_text

func _on_tab_changed(tab_index: int) -> void:
	_title.text = locale_manager.tr_key("controls" if tab_index == 1 else "settings")

func _begin_rebind(action: String) -> void:
	_capturing_action = action
	_capture_time_left = REBIND_TIMEOUT
	_binding_hint.text = "%s — %s" % [
		locale_manager.tr_key("control_" + action),
		locale_manager.tr_key("control_press_binding")
	]
	_refresh_binding_buttons()

func _input(event: InputEvent) -> void:
	if _capturing_action.is_empty():
		return
	if event is InputEventKey:
		var key_event := event as InputEventKey
		if not key_event.pressed or key_event.echo:
			return
		if key_event.keycode == KEY_ESCAPE or key_event.physical_keycode == KEY_ESCAPE:
			_cancel_rebind()
			get_viewport().set_input_as_handled()
			return
		if key_event.keycode in [KEY_SHIFT, KEY_CTRL, KEY_ALT, KEY_META] \
			or key_event.physical_keycode in [KEY_SHIFT, KEY_CTRL, KEY_ALT, KEY_META]:
			get_viewport().set_input_as_handled()
			return
	elif event is InputEventMouseButton:
		var mouse_event := event as InputEventMouseButton
		if not mouse_event.pressed:
			return
	elif event is InputEventJoypadButton:
		if not event.pressed:
			return
	else:
		return

	if locale_manager.set_control_binding(_capturing_action, event.duplicate() as InputEvent):
		_finish_rebind()
	else:
		_binding_hint.text = locale_manager.tr_key("control_binding_conflict")
	_capture_time_left = REBIND_TIMEOUT
	get_viewport().set_input_as_handled()

func _process(delta: float) -> void:
	if _capturing_action.is_empty():
		return
	_capture_time_left -= delta
	if _capture_time_left <= 0.0:
		_cancel_rebind()

func _finish_rebind() -> void:
	_capturing_action = ""
	_capture_time_left = 0.0
	_binding_hint.text = locale_manager.tr_key("control_rebind_hint")
	_refresh_binding_buttons()

func _cancel_rebind() -> void:
	_finish_rebind()

func _reset_bindings() -> void:
	_capturing_action = ""
	_capture_time_left = 0.0
	locale_manager.reset_control_bindings()
	_binding_hint.text = locale_manager.tr_key("control_rebind_hint")

func _close() -> void:
	_capturing_action = ""
	_capture_time_left = 0.0
	visible = false
	closed.emit()
