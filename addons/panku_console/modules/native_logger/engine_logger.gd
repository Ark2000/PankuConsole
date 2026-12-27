extends RefCounted
# Receives logs directly from the engine. Compared to reading the log file it keeps the colors of `print_rich()`
# and doesn't need file logging.

# Compiled only when it's needed, see `script_error_watcher.gd`.
const LOGGER_SOURCE := """
extends Logger

var _mutex := Mutex.new()
var _logs := []

# Return [level, text] pairs collected since the last call.
func take() -> Array:
	_mutex.lock()
	var logs := _logs
	_logs = []
	_mutex.unlock()
	return logs

# These are called from any thread. Don't print anything here.
func _push(level: int, text: String) -> void:
	_mutex.lock()
	_logs.append([level, text])
	_mutex.unlock()

func _log_message(message: String, _error: bool) -> void:
	_push(1, message)

func _log_error(_function: String, _file: String, _line: int, code: String, rationale: String,
		_editor_notify: bool, error_type: int, _script_backtraces: Array[ScriptBacktrace]) -> void:
	_push(2 if error_type == ERROR_TYPE_WARNING else 3, rationale if rationale else code)
"""


# Returns null if the engine doesn't support custom loggers (Godot 4.4 and older).
static func create() -> Object:
	if not ClassDB.class_exists("Logger") or not OS.has_method("add_logger"):
		return null
	var script := GDScript.new()
	script.source_code = LOGGER_SOURCE
	if script.reload() != OK:
		return null
	return script.new()
