class_name PankuModuleExpressionMonitor extends PankuModule

var monitor
var monitor_window:PankuLynxWindow

func init_module():
	init_monitor_window()
	load_window_data(monitor_window)
	monitor.monitor_groups_ui.run_requested.connect(run_expression)
	monitor.monitor_groups_ui.load_persistent_data(load_module_data("monitor_data", [{
		"group_name": "default group",
		"expressions": []
	}]))

func quit_module():
	super.quit_module()
	save_window_data(monitor_window)
	save_module_data("monitor_data", monitor.monitor_groups_ui.get_persistent_data())

func init_monitor_window():
	monitor = preload("./expression_monitor2.tscn").instantiate()
	monitor._module = self
#	monitor.set_data(load_module_data("exprs", []))
	monitor_window = core.windows_manager.create_window(monitor)
	add_auto_save_hook(monitor_window)
	monitor_window.queue_free_on_close = false
	monitor_window.set_window_title_text("Expression Monitor")

func run_expression(expression:String):
	if expression.strip_edges() == "":
		return
	var result:Dictionary = core.gd_exprenv.execute(expression)
	if result["failed"]:
		core.notify("[color=red]%s[/color]" % result["result"])
	elif result["result"] != null:
		core.notify(str(result["result"]))

func open_window():
	monitor_window.show_window()
