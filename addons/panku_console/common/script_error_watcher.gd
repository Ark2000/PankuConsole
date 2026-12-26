extends RefCounted
# Collects script errors raised while an expression is running.

# `Logger` was added in Godot 4.5. Older editors parse every script in the project and would
# complain about the unknown base class, so the actual logger is compiled only when it's needed.
const LOGGER_SOURCE := """
extends Logger

var _active := false
var _thread_id := 0
var _errors := PackedStringArray()

# Start collecting, returns the state that should be passed to `end`.
func begin() -> Dictionary:
	var outer := {"active": _active, "errors": _errors}
	_errors = PackedStringArray()
	_thread_id = OS.get_thread_caller_id()
	_active = true
	return outer

# Stop collecting, returns errors collected since `begin`.
func end(outer: Dictionary) -> PackedStringArray:
	var errors := _errors
	_active = outer["active"]
	_errors = outer["errors"]
	return errors

func _log_error(_function: String, file: String, line: int, code: String, rationale: String,
		_editor_notify: bool, error_type: int, _script_backtraces: Array[ScriptBacktrace]) -> void:
	# This is called from any thread, we only care about the one that runs the expression.
	if not _active or OS.get_thread_caller_id() != _thread_id:
		return
	if error_type == ERROR_TYPE_SCRIPT:
		_errors.append("%s (%s:%d)" % [rationale if rationale else code, file, line])
"""


# Returns null if the engine doesn't support custom loggers.
static func create() -> Object:
	if not ClassDB.class_exists("Logger") or not OS.has_method("add_logger"):
		return null
	var script := GDScript.new()
	script.source_code = LOGGER_SOURCE
	if script.reload() != OK:
		return null
	return script.new()
