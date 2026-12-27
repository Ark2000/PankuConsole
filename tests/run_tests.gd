extends Node
# A tiny test runner without dependencies. Run it from the project root:
#     godot --headless --path . --import
#     godot --headless --path . res://tests/run_tests.tscn
# The exit code is the number of failed checks.

var _checks := 0
var _failures := 0
var _env: PankuGDExprEnv
var _t: Node


func _ready() -> void:
	_env = Panku.gd_exprenv
	for method in get_method_list():
		if method["name"].begins_with("test_"):
			_t = preload("./fixture.gd").new()
			add_child(_t)
			_env.register_env("t", _t)
			await call(method["name"])
			_t.free()
	print("%d checks, %d failures" % [_checks, _failures])
	get_tree().quit(mini(_failures, 100))


func check(actual, expected, what: String) -> void:
	_checks += 1
	if typeof(actual) != typeof(expected) or actual != expected:
		_failures += 1
		print("FAILED %s: expected %s, got %s" % [what, var_to_str(expected), var_to_str(actual)])


func check_ok(code: String, expected) -> void:
	var result := _env.execute(code)
	check(result["failed"], false, "%s should succeed (%s)" % [code, result["result"]])
	check(result["result"], expected, code)


func check_fails(code: String, message: String) -> void:
	var result := _env.execute(code)
	check(result["failed"], true, "%s should fail" % code)
	check(message == "" or str(result["result"]).contains(message), true, "%s: '%s' in '%s'" % [code, message, result["result"]])


func test_expressions() -> void:
	check_ok("1 + 1", 2)
	check_ok("t.hp", 10)
	check_ok("t.hp == 10", true)
	check_ok("t.hp != 10", false)
	check_ok("t.hp <= 10 and t.hp >= 10", true)
	check_ok("1 << 3", 8)
	check_ok("'a=b'", "a=b")
	check_ok("str('x = ', 1)", "x = 1")
	check_fails("nope.x", "nope")
	check_fails("1 +", "")


func test_engine_singletons() -> void:
	check_ok("Engine.get_version_info()['major']", 4)
	check_ok("OS.get_name()", OS.get_name())
	check_ok("Engine.max_fps = 30", 30)
	Engine.max_fps = 0
	_env.register_env("Engine", _t)
	check_ok("Engine.hp", 10)
	_env.remove_env("Engine")


func test_assign_property() -> void:
	check_ok("t.hp = 5", 5)
	check(_t.hp, 5, "hp")
	check_ok("t.hp=6", 6)
	check_ok("t.hp = t.hp * 2 + 1", 13)
	check_ok("t.speed = 2", 2.0)
	check_ok("t.title = 'x = [1'", "x = [1")
	check_ok("t.untyped = 'anything'", "anything")
	check_ok("t.clamped = 500", 100)
	check_ok("t.child = t", null)
	check(_t.child, _t, "child")
	check_ok("t.child = null", null)
	check(_t.child, null, "child")


func test_assign_compound() -> void:
	check_ok("t.hp += 5", 15)
	check_ok("t.hp -= 5", 10)
	check_ok("t.hp *= 1 + 2", 30)
	check_ok("t.hp /= 3", 10)
	check_ok("t.hp %= 4", 2)
	check_ok("t.hp <<= 2", 8)
	check_ok("t.hp >>= 1", 4)
	check_ok("t.hp **= 2", 16)
	check_ok("t.hp |= 1", 17)
	check_ok("t.position += Vector2(1, 1)", Vector2(2, 3))


func test_assign_nested() -> void:
	check_ok("t.position.x = 9", 9.0)
	check(_t.position, Vector2(9, 2), "position")
	check_ok("t.transform.origin.y += 3", 3.0)
	check(_t.transform.origin, Vector2(0, 3), "transform")
	check_ok("t.color.r = 1", 1.0)
	check(_t.color, Color(1, 0, 0), "color")
	check_ok("t.items[1] = 'two'", "two")
	check(_t.items, [1, "two", 3], "items")
	check_ok("t.items[-1] = 0", 0)
	check_ok("t.items[t.items.size() - 3] = 8", 8)
	check_ok("t.points[0].y = 4", 4.0)
	check(_t.points, PackedVector2Array([Vector2(0, 4)]), "points")
	check_ok("t.data['a']['b'] = 2", 2)
	check_ok("t.data['new'] = 3", 3)
	check_ok("t.data.other = 4", 4)
	check(_t.data, {"a": {"b": 2}, "new": 3, "other": 4}, "data")


func test_assign_evaluates_target_once() -> void:
	check_ok("t.get_self().position.x += 1", 2.0)
	check(_t.calls, 1, "calls")


func test_assign_errors() -> void:
	check_fails("t.hp = 'text'", "Can't assign String")
	check(_t.hp, 10, "hp is unchanged")
	check_fails("t.position.x = 'text'", "Can't assign String")
	check_fails("t.position.nope = 1", "")
	check_fails("t.nope = 1", "not found")
	check_fails("t.typed_items[0] = 'text'", "Can't store String")
	check_fails("t.items[99] = 1", "")
	check_fails("t.child.name = 'x'", "")
	check_fails("t.get_position_copy().x = 1", "temporary")
	check_fails("Vector2(1, 2).x = 1", "temporary")
	check_fails("t.get_self() = 1", "Can't assign")
	check_fails("hp = 1", "Can't assign")
	check_fails("= 1", "Can't assign")
	check_fails(".x = 1", "Can't assign")
	check_fails("t.hp =", "Expected a value")
	check_fails("t.hp = nope", "nope")
	check_fails("t.hp = t.hp = 1", "")
	check(_t.hp, 10, "hp is unchanged")


func test_statements_are_rejected() -> void:
	check_fails("var a = 1", "'var' statements")
	check_fails("for i in 3: print(i)", "'for' statements")
	check_fails("await t.ready", "'await' statements")


func test_script_errors_are_failures() -> void:
	# push_error() is not a failure of the expression
	check_ok("t.complain()", 7)
	# Needs `Logger` from Godot 4.5, and release builds don't report script errors.
	if _env._error_watcher == null or not OS.is_debug_build():
		print("skipped: script errors can't be detected here")
		return
	check_fails("t.broken()", "fixture.gd")
	check_ok("t.hp", 10)
	check_fails("t.hp = t.broken()", "fixture.gd")


func test_help_info() -> void:
	check(_env.get_help_info("t.PLAYER_NAME").begins_with("Help text"), true, "help of PLAYER_NAME")


func test_broken_config_is_ignored() -> void:
	var path := "user://broken_config.cfg"
	for content in ["", "[1, 2]", "42"]:
		var file := FileAccess.open(path, FileAccess.WRITE)
		file.store_string(content)
		file.close()
		check(PankuConfig._get_config(path), {}, "config with content '%s'" % content)
	DirAccess.remove_absolute(path)


func test_autoloads_are_detected() -> void:
	var tracker = Panku.module_manager.get_module("variable_tracker")
	# wait for deferred module initialization
	await get_tree().create_timer(0.2).timeout
	check(tracker._is_singleton(get_node("/root/Global")), true, "Global is a singleton")
	check(tracker._is_singleton(self), false, "test scene is not a singleton")
	check(_env.get_env("Global"), get_node("/root/Global"), "Global is registered")
	check(_env.get_env("current"), self, "current scene is registered")


func test_crt_effect() -> void:
	check_ok("screen_crt_effect.toggle()", null)
	var layer = Panku.module_manager.get_module("screen_crt_effect").crt_effect_layer
	check(layer.get_node("ColorRect").material.shader != null, true, "crt shader is loaded")
	check_ok("screen_crt_effect.toggle()", null)


func test_log_levels() -> void:
	var monitor = Panku.module_manager.get_module("native_logger").native_logs_monitor
	var logs := {"error": [], "warning": [], "info": []}
	monitor.error_msg_received.connect(func(msg): logs["error"].append(msg))
	monitor.warning_msg_received.connect(func(msg): logs["warning"].append(msg))
	monitor.info_msg_received.connect(func(msg): logs["info"].append(msg))

	push_error("test error")
	push_warning("test warning")
	print("test info")
	# the last push flushes the log file in release builds
	push_error("flush")
	await get_tree().create_timer(0.5).timeout
	check(logs["error"].has("test error"), true, "push_error is an error")
	check(logs["warning"].has("test warning"), true, "push_warning is a warning")
	check(logs["info"].has("test info"), true, "print is an info")

	monitor._emit_line("SCRIPT ERROR: oops")
	check(logs["error"].back(), "oops", "script errors are errors")


func test_log_batches_update_the_view_once() -> void:
	var view = Panku.module_manager.get_module("native_logger").logger_ui
	await get_tree().create_timer(0.3).timeout
	var updates := []
	var on_update := func(bbcode): updates.append(bbcode)
	view.content_updated.connect(on_update)
	for i in 1000:
		view.add_log("batch %d" % i, 1)
	view.add_log("batch 999", 1)
	check(updates.size(), 0, "the view is not updated for every log")
	await get_tree().process_frame
	await get_tree().process_frame
	view.content_updated.disconnect(on_update)
	check(updates.size(), 1, "the view is updated once per batch")
	check(updates.size() > 0 and updates.back().contains("[b](2)[/b] batch 999"), true, "the last log is shown")


func test_ansi_to_bbcode() -> void:
	var Ansi := preload("res://addons/panku_console/common/ansi.gd")
	check(Ansi.to_bbcode("plain [b]tag[/b]"), "plain [b]tag[/b]", "text without codes")
	check(Ansi.to_bbcode("\u001b[91mred\u001b[39m end\u001b[0m"), "[color=#ff5555]red[/color] end", "basic color")
	check(Ansi.to_bbcode("\u001b[38;2;255;136;0mx\u001b[0m"), "[color=#ff8800]x[/color]", "true color")
	check(Ansi.to_bbcode("\u001b[38;5;208mx\u001b[0m"), "[color=#ff8700]x[/color]", "palette color")
	check(Ansi.to_bbcode("\u001b[1ma\u001b[3mb\u001b[22mc\u001b[0md"), "[b]a[/b][b][i]b[/i][/b][i]c[/i]d", "overlapping styles")
	check(Ansi.to_bbcode("\u001b[2Kx\u001b[38;5"), "x\u001b[38;5", "other codes are dropped")
	check(Ansi.to_bbcode("[url=https://a.b]link"), "[url=https://a.b]link[/url]", "unclosed url")


func test_rich_and_debug_prints() -> void:
	var monitor = Panku.module_manager.get_module("native_logger").native_logs_monitor
	var infos := []
	var on_info := func(msg): infos.append(msg)
	monitor.info_msg_received.connect(on_info)
	print_rich("[color=red]rich[/color] text")
	print_debug("debug text")
	print("first\nsecond")
	push_error("flush")
	await get_tree().create_timer(0.5).timeout
	monitor.info_msg_received.disconnect(on_info)

	# only the engine logger keeps colors
	var rich := "[color=#ff5555]rich[/color] text" if monitor._engine_logger else "rich text"
	check(infos.has(rich), true, "print_rich in %s" % [infos])
	# Godot 4.4 and older need a debugger to know the location
	if OS.is_debug_build() and (monitor._engine_logger or EngineDebugger.is_active()):
		var debug := infos.filter(func(msg): return msg.begins_with("debug text"))
		check(debug.size() == 1 and debug[0].contains("run_tests.gd:"), true, "print_debug location in %s" % [infos])
	check("\n".join(infos).contains("first\nsecond"), true, "multiline print")
	check(infos.any(func(msg): return msg.contains("flush")), false, "errors are not reported twice")


func test_overlay_lifetime() -> void:
	var module = Panku.module_manager.get_module("native_logger")
	module.set_overlay_lifetime(0.5)
	module.logger_ui.add_log("short-lived", 1)
	await get_tree().create_timer(0.1).timeout
	check(module.output_overlay.text.contains("short-lived"), true, "new logs are in the overlay")
	await get_tree().create_timer(0.8).timeout
	check(module.output_overlay.text.contains("short-lived"), false, "old logs leave the overlay")
	check(module.logger_ui.rlabel.text.contains("short-lived"), true, "old logs stay in the logger window")
	module.set_overlay_lifetime(0.0)
	check(module.output_overlay.text.contains("short-lived"), true, "logs stay forever by default")


func test_custom_shader() -> void:
	var module = Panku.module_manager.get_module("screen_crt_effect")
	var path := "user://test.gdshader"
	var write := func(code: String):
		var file := FileAccess.open(path, FileAccess.WRITE)
		file.store_string(code)
		file.close()
	module.toggle_crt_effect()
	var material = module.crt_effect_layer.get_node("ColorRect").material
	var crt = material.shader
	write.call("shader_type canvas_item;\n// custom")
	module.set_custom_shader(path)
	check(material.shader.code.contains("// custom"), true, "custom shader is used")
	module.set_custom_shader("res://nope.gdshader")
	check(module.custom_shader_path, path, "missing shaders are rejected")
	module.set_custom_shader("")
	check(material.shader, crt, "crt shader is restored")
	write.call("shader_type spatial;")
	module.set_custom_shader(path)
	check(module.custom_shader_path, "", "spatial shaders are rejected")
	module.toggle_crt_effect()
	DirAccess.remove_absolute(path)


func test_orphan_node_alert() -> void:
	if not OS.is_debug_build():
		return
	var module = Panku.module_manager.get_module("engine_tools")
	var view = Panku.module_manager.get_module("native_logger").logger_ui
	var get_alerts := func(): return view.logs.filter(func(log): return log["message"].contains("orphan nodes detected"))
	module.orphan_threshold = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	module.check_orphan_nodes()
	var orphan := Node2D.new()
	orphan.name = "Lost"
	module.check_orphan_nodes()
	module.check_orphan_nodes()
	push_error("flush")
	await get_tree().create_timer(0.5).timeout
	var alerts: Array = get_alerts.call()
	check(alerts.size(), 1, "one alert for one leak")
	if alerts.size() > 0 and ClassDB.class_has_method("Node", "get_orphan_node_ids"):
		check(alerts[0]["message"].contains("Lost (Node2D)"), true, "orphan is listed in '%s'" % alerts[0]["message"])
	orphan.free()
	module.orphan_threshold = 0


func test_expression_buttons() -> void:
	var ui = Panku.module_manager.get_module("expression_monitor").monitor.monitor_groups_ui
	var saved: Array = ui.get_persistent_data()
	var data := [
		{"group_name": "values", "expressions": ["t.hp"]},
		{"type": "buttons", "group_name": "cheats", "expressions": [{"name": "Heal", "expression": "t.hp = 99"}]},
	]
	# replaced groups must be gone right away, otherwise they could be saved again
	ui.load_persistent_data(data)
	check(ui.get_persistent_data(), data, "groups are saved and loaded")
	var item = ui.groups_container.get_child(1).exp_container.get_child(0)
	check(item.run_btn.text, "Heal", "button name")
	item.run_btn.pressed.emit()
	check(_t.hp, 99, "the button runs its expression")
	check(ui.get_expressions_by_group(), [[], []], "buttons are not monitored")
	ui.load_persistent_data(saved)
	await get_tree().process_frame


func test_os_window() -> void:
	var manager = Panku.windows_manager
	var content := Control.new()
	var window: PankuLynxWindow = manager.create_window(content)
	window.queue_free_on_close = false
	check(window.get_window_visibility(), true, "window is open")
	window.toggle_window_visibility()
	check(window.get_window_visibility(), false, "window is closed")
	window.show_window()
	window.switch_to_os_window()
	check([window.visible, window.is_os_window_open()], [false, true], "content is in an OS window")
	window._os_window.close_requested.emit()
	check([window.visible, window.is_os_window_open()], [true, false], "content is back in the game window")
	window.switch_to_os_window()
	window.hide_window()
	check(window.get_window_visibility(), false, "an OS window can be hidden")
	check(content.get_parent(), window._container, "content is kept")
	window.queue_free()
