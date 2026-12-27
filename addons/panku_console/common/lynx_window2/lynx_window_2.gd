class_name PankuLynxWindow extends ColorRect

#Do not connect the button node directly, use these signals to detect click event.
signal title_btn_clicked
signal window_closed

const lynx_window_shader_material:ShaderMaterial = preload("./lynx_window_shader_material.tres")
const OS_WINDOW_MARKER = "PankuOSWindow"

@export var _window_title_container:HBoxContainer
@export var _title_btn:PankuButton
@export var _close_btn:PankuButton
@export var _options_btn:PankuButton
@export var _resize_btn:Button
@export var _shadow_focus:Panel
@export var _shadow:NinePatchRect
@export var _container:Panel
@export var _pop_btn:PankuButton

@export var no_resize := false
@export var no_resize_x := false
@export var no_resize_y := false
@export var no_move := false
@export var no_snap := false

@export var no_title := false:
	set(v):
		no_title = v
		_window_title_container.visible = !v

@export var queue_free_on_close := true
@export var flicker := true

var transform_interp_speed := 40.0
var bounds_interp_speed := 50.0
var anim_interp_speed := 10.0

var _is_dragging := false
var _drag_start_position:Vector2
var _drag_start_position_global:Vector2
var _is_resizing := false
var _resize_start_position:Vector2
var _os_window:Window
# last geometry of the OS window, relative to the main window
var _os_window_rect:Rect2i
var _content:Control
var _size_before_folded:Vector2
var _folded:bool = false
var _size_animation:bool = false
var _target_size:Vector2

func add_options_button(callback:Callable):
	_options_btn.show()
	_options_btn.pressed.connect(callback)

func get_layout_position(layout:Control.LayoutPreset) -> Vector2:
	var window_rect = get_rect()
	var screen_rect = get_viewport_rect()
	var new_position = Vector2.ZERO
	var end_position = screen_rect.size - window_rect.size
	var center_position = end_position / 2
	if layout == PRESET_TOP_LEFT:
		pass
	elif layout == PRESET_CENTER_TOP:
		new_position.x = center_position.x
	elif layout == PRESET_TOP_RIGHT:
		new_position.x = end_position.x
	elif layout == PRESET_CENTER_LEFT:
		new_position.y = center_position.y
	elif layout == PRESET_CENTER:
		new_position = center_position
	elif layout == PRESET_CENTER_RIGHT:
		new_position.x = end_position.x
		new_position.y = center_position.y
	elif layout == PRESET_BOTTOM_LEFT:
		new_position.y = end_position.y
	elif layout == PRESET_CENTER_BOTTOM:
		new_position.x = center_position.x
		new_position.y = end_position.y
	elif layout == PRESET_BOTTOM_RIGHT:
		new_position = end_position
	return new_position

func get_content():
	return _content

func set_content(node:Control):
	_content = node
	if _os_window and _os_window.visible:
		if _os_window.get_child_count() > 0:
			push_error("Error: error in set_content")
			return
		_os_window.add_child(node)
		return
	if _container.get_child_count() > 0:
		push_error("Error: error in set_content.")
		return
	_container.add_child(node)

func highlight(v:bool):
	_shadow_focus.visible = v

func _init_os_window():
	_os_window = Window.new()
	_os_window.set_meta(OS_WINDOW_MARKER, true)
	var color_rect = ColorRect.new()
	color_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_os_window.add_child(color_rect)
	get_tree().root.add_child(_os_window)
	#destructor
	tree_exiting.connect(
		func():
			_os_window.queue_free()
	)
	#switch back to embed window when os window close requested
	_os_window.close_requested.connect(
		func():
			_leave_os_window()
			if _should_open_os_window():
				close_window()
			else:
				show()
	)
	if get_parent().has_method("get_os_window_bg_color"):
		color_rect.color = get_parent().get_os_window_bg_color()

func switch_to_os_window():
	if _content == null:
		push_error("Error: No content. ")
		return
	if _os_window == null:
		_init_os_window()
	_container.remove_child(_content)
	_os_window.add_child(_content)
	_os_window.title = _title_btn.text
	if not _os_window_rect.has_area():
		_os_window_rect = Rect2i(position, size)
	_os_window.position = DisplayServer.window_get_position(0) + _os_window_rect.position
	_os_window.size = _os_window_rect.size
	_content.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_os_window.show()
	hide()

# Move the content back without showing this window
func _leave_os_window():
	_os_window_rect = get_os_window_rect()
	_os_window.remove_child(_content)
	_os_window.hide()
	set_content(_content)

func is_os_window_open() -> bool:
	return _os_window != null and _os_window.visible

func get_os_window_rect() -> Rect2i:
	if is_os_window_open():
		return Rect2i(_os_window.position - DisplayServer.window_get_position(0), _os_window.size)
	return _os_window_rect

func set_os_window_rect(rect:Rect2i):
	_os_window_rect = rect

func _should_open_os_window() -> bool:
	var manager := get_parent()
	return manager != null and manager.has_method("should_open_os_window") and manager.should_open_os_window()

func _open_os_window_if_needed():
	if visible and _content != null and is_inside_tree() and _should_open_os_window():
		switch_to_os_window()

func close_window():
	window_closed.emit()
	if queue_free_on_close:
		queue_free()
	else:
		hide()

func show_window():
	if is_os_window_open():
		return
	show()
	move_to_front()
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.2)
	# Windows are often shown and hidden again while they are being set up, so wait for the final state.
	_open_os_window_if_needed.call_deferred()

func hide_window():
	if is_os_window_open():
		_leave_os_window()
	hide()

func toggle_window_visibility():
	if get_window_visibility():
		hide_window()
	else:
		show_window()

func set_window_visibility(b:bool):
	if b: show_window()
	else: hide_window()

func get_window_visibility() -> bool:
	return visible or is_os_window_open()

func set_window_title_text(text:String):
	if _os_window and _os_window.visible:
		_os_window.title = text
	else:
		_title_btn.text = " " + text

func get_normal_window_size():
	if _folded: return _size_before_folded
	return size

func get_title_bar_height():
	return _window_title_container.size.y

func _ready():
	custom_minimum_size = _window_title_container.get_minimum_size()

	_options_btn.visible = false

	_title_btn.button_down.connect(
		func():
			_is_dragging = true
			_drag_start_position = get_local_mouse_position()
			_drag_start_position_global = get_global_mouse_position()
	)
	_title_btn.button_up.connect(
		func():
			_is_dragging = false
	)
	_resize_btn.button_down.connect(
		func():
			_is_resizing = true
			_resize_start_position = _resize_btn.get_local_mouse_position()
	)
	_resize_btn.button_up.connect(
		func():
			_is_resizing = false
	)
	_close_btn.pressed.connect(close_window)

	_title_btn.button.gui_input.connect(
		func(e):
			if e is InputEventMouseButton and !e.pressed:
				if e.button_index != MOUSE_BUTTON_NONE:
					if (get_global_mouse_position() - _drag_start_position_global).length_squared() < 4:
						title_btn_clicked.emit()
	)
	visibility_changed.connect(
		func():
			if is_visible_in_tree() and flicker:
				$Border.hey_i_am_here()
	)

	if flicker:
		$Border.hey_i_am_here()

	_pop_btn.pressed.connect(switch_to_os_window)

	if _container.get_child_count() > 0:
		_content = _container.get_child(0)

	if get_parent().has_method("get_enable_os_popup_btns"):
		_pop_btn.visible = get_parent().get_enable_os_popup_btns()

	# feature: foldable window
	title_btn_clicked.connect(
		func():
			if _folded:
				_target_size = _size_before_folded
			else:
				if !_size_animation:
					_size_before_folded = size
				_target_size = _window_title_container.size
			_size_animation = true
			_folded = !_folded
			_resize_btn.visible = !_folded
	)

func _input(e):
	#release focus when you click outside of the window
	if is_visible_in_tree():
		if e is InputEventMouseButton and e.pressed:
			if !get_global_rect().has_point(get_global_mouse_position()):
				var f = get_viewport().gui_get_focus_owner()
				if f and is_ancestor_of(f):
					f.release_focus()
		if e is InputEventKey and e.keycode == KEY_ESCAPE and e.pressed and get_global_rect().has_point(get_global_mouse_position()):
			close_window()

func _process(delta: float) -> void:
	if !no_move and _is_dragging:
		var tp := position + get_local_mouse_position() - _drag_start_position
		position = PankuUtils.interp(position, tp, transform_interp_speed, delta)
	elif !no_resize and _is_resizing:
		var ts := size + _resize_btn.get_local_mouse_position() - _resize_start_position
		ts.x = min(ts.x, get_viewport_rect().size.x)
		ts.y = min(ts.y, get_viewport_rect().size.y)
		if !no_resize_x:
			size.x = PankuUtils.interp(size.x, ts.x, transform_interp_speed, delta)
		if !no_resize_y:
			size.y = PankuUtils.interp(size.y, ts.y, transform_interp_speed, delta)
	elif !no_snap:
		var window_rect := get_rect()
		var screen_rect := get_viewport_rect()
		var target_position := window_rect.position
		var target_size := window_rect.size.clamp(Vector2.ZERO, screen_rect.size)
		if window_rect.position.y < 0:
			target_position.y = 0
		if window_rect.end.y > screen_rect.end.y:
			target_position.y = screen_rect.end.y - window_rect.size.y
		if window_rect.end.y > screen_rect.end.y + window_rect.size.y / 2:
			target_position.y = screen_rect.end.y - get_title_bar_height()
		if window_rect.position.x < 0:
			target_position.x = 0
		if window_rect.end.x > screen_rect.end.x:
			target_position.x = screen_rect.end.x - window_rect.size.x
		var current_position = window_rect.position
		current_position = PankuUtils.interp(current_position, target_position, bounds_interp_speed, delta)
		size = PankuUtils.interp(size, target_size, bounds_interp_speed, delta)
		position = current_position
	if _size_animation:
		if _target_size.is_equal_approx(size):
			_size_animation = false
		size = PankuUtils.interp(size, _target_size, anim_interp_speed, delta)
