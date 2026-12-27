extends ModuleOptions

@export_group("screen_crt_effect")

@export var export_button_toggle_crt_effect:String = "Toggle Effect"

func toggle_crt_effect():
	_module.toggle_crt_effect()

@export var export_comment_custom_shader = "Path of a canvas_item shader to use instead of the CRT one."

@export var custom_shader:String:
	set(v):
		_module.set_custom_shader(v)
	get:
		return _module.custom_shader_path

@export var export_button_select_custom_shader:String = "Select Shader"

func select_custom_shader():
	_module.select_custom_shader()

func set_unified_window_visibility(enabled:bool):
	_module.unified_window_visibility = enabled
	_module.update_gui_state()

func set_pause_if_popup(enabled:bool):
	_module.pause_if_input = enabled
	_module.update_gui_state()

func update_setting(key: String, value: Variant):
	super.update_setting(key, value)
	# an invalid path is rejected, don't save it
	if key == "custom_shader":
		_module.save_module_data(key, _module.custom_shader_path)
