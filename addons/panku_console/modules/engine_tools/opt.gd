extends ModuleOptions

@export_group("engine_tools")

@export var export_button_toggle_fullscreen := "Toggle Fullscreen"

func toggle_fullscreen():
	_module.toggle_fullscreen()

@export var export_button_take_screenshot := "Take Screenshot"

func take_screenshot():
	_module.take_screenshot()

@export var export_button_quit := "Quit"

func quit():
	_module.quit()

@export var export_button_toggle_2d_debug_draw := "Toggle 2D Debug Draw"

func toggle_2d_debug_draw():
	_module.toggle_2d_collision_shape_visibility()

@export var export_button_reload_current_scene := "Reload Current Scene"

func reload_current_scene():
	_module.reload_current_scene()

@export_range(0.1, 10.0, 0.01) var time_scale := 1.0:
	set(v):
		time_scale = v
		_module.set_time_scale(time_scale)

@export var export_comment_count_nodes = "Show node count in performance info (can issue extra performance hit)."
@export var count_nodes := false

@export var readonly_performance_info:String:
	get:
		return _module.get_performance_info(count_nodes)

@export var export_comment_orphan_nodes = "Log a warning when the number of orphan nodes grows above the threshold. Debug builds only."

@export var orphan_node_alert := false:
	set(v):
		_module.orphan_alert_enabled = v
		_module.update_orphan_timer()
	get:
		return _module.orphan_alert_enabled

@export_range(0.5, 60.0, 0.5) var orphan_node_check_interval := 5.0:
	set(v):
		_module.orphan_check_interval = v
		_module.update_orphan_timer()
	get:
		return _module.orphan_check_interval

@export var orphan_node_threshold := 0:
	set(v):
		_module.orphan_threshold = v
	get:
		return _module.orphan_threshold
