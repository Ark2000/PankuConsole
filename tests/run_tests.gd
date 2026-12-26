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
