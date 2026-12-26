extends RefCounted
# Adds assignments (`player.position.x += 10`) on top of the built-in `Expression` class,
# which can only read values.

# Longer operators first.
const COMPOUND_OPERATORS: Array[String] = ["**", "<<", ">>", "+", "-", "*", "/", "%", "&", "|", "^"]

const NUMBER_TYPES: Array[int] = [TYPE_BOOL, TYPE_INT, TYPE_FLOAT]
const STRING_TYPES: Array[int] = [TYPE_STRING, TYPE_STRING_NAME, TYPE_NODE_PATH]

# Names that are unlikely to be used by registered objects.
const VALUE_INPUT := "__panku_value"
const OPERAND_INPUT := "__panku_operand"


# Returns an empty dictionary if `code` is not an assignment.
static func parse(code: String) -> Dictionary:
	for i in _find_top_level(code, "="):
		var previous := code[i - 1] if i > 0 else ""
		var next := code[i + 1] if i + 1 < code.length() else ""
		# `==`, `!=`, `<=` and `>=` are comparisons, but `<<=` and `>>=` are assignments.
		if next == "=" or previous == "=" or previous == "!":
			continue
		if previous in ["<", ">"] and (i < 2 or code[i - 2] != previous):
			continue

		var target := code.substr(0, i)
		var operator := ""
		for candidate in COMPOUND_OPERATORS:
			if target.ends_with(candidate):
				operator = candidate
				target = target.trim_suffix(candidate)
				break
		return {
			"target": target.strip_edges(),
			"operator": operator,
			"value": code.substr(i + 1).strip_edges(),
		}
	return {}


# Returns the same dictionary as `PankuGDExprEnv.execute`.
# The result is the value read back from the target, since a setter may have changed it.
static func execute(assignment: Dictionary, base_instance: Object, env: Dictionary) -> Dictionary:
	var segments := _split_target(assignment["target"])
	if segments.size() < 2 or segments[-1]["type"] == "call":
		return _fail("Can't assign to '%s', expected something like 'object.property'." % assignment["target"])
	if assignment["value"] == "":
		return _fail("Expected a value after '='.")

	# Evaluate every part of the target exactly once: values[i] is the value of segments[i],
	# keys[i] is what has to be used on values[i - 1] to access it.
	var values := []
	var keys := []
	for i in segments.size() - 1:
		var segment: Dictionary = segments[i]
		var key = null
		var evaluated: Dictionary
		if segment["type"] == "index":
			var index := _evaluate(segment["code"], base_instance, env)
			if index["failed"]: return index
			key = index["result"]
			evaluated = _evaluate("%s[%s]" % [VALUE_INPUT, OPERAND_INPUT], base_instance,
					{VALUE_INPUT: values[-1], OPERAND_INPUT: key})
		elif i == 0:
			evaluated = _evaluate(segment["code"], base_instance, env)
		else:
			key = segment["code"]
			var inputs := env.duplicate()
			inputs[VALUE_INPUT] = values[-1]
			evaluated = _evaluate("%s.%s" % [VALUE_INPUT, segment["code"]], base_instance, inputs)
		if evaluated["failed"]: return evaluated
		values.append(evaluated["result"])
		keys.append(key)

	var last: Dictionary = segments[-1]
	var last_key = last["code"]
	if last["type"] == "index":
		var index := _evaluate(last["code"], base_instance, env)
		if index["failed"]: return index
		last_key = index["result"]
	keys.append(last_key)

	var value := _evaluate(assignment["value"], base_instance, env)
	if value["failed"]: return value
	var new_value = value["result"]

	if assignment["operator"] != "":
		var current := _read(values[-1], last_key, base_instance)
		if current["failed"]: return current
		var combined := _evaluate("%s %s %s" % [VALUE_INPUT, assignment["operator"], OPERAND_INPUT],
				base_instance, {VALUE_INPUT: current["result"], OPERAND_INPUT: new_value})
		if combined["failed"]: return combined
		new_value = combined["result"]

	# Vectors, colors, etc. are copied when read, so the modified copy has to be written back
	# to its owner, up to the first thing that is shared by reference.
	for i in range(values.size() - 1, -1, -1):
		var error := _write(values, i, keys[i + 1], new_value, base_instance)
		if error != "": return _fail(error)
		if _is_reference(values[i]):
			break
		if i == 0 or segments[i]["type"] == "call":
			return _fail("Can't assign to '%s', it is a temporary value." % assignment["target"])
		new_value = values[i]

	var result := _read(values[-1], last_key, base_instance)
	# The console opens windows for some objects, that would be annoying after an assignment.
	if not result["failed"] and result["result"] is Object:
		result["result"] = null
	return result


# Returns an error message, or an empty string.
static func _write(values: Array, i: int, key, new_value, base_instance: Object) -> String:
	var container = values[i]

	if container is Object:
		if not is_instance_valid(container):
			return "The object has been freed."
		if not (key is String or key is StringName) or not (key in container):
			return "Property '%s' not found on %s." % [key, container]
		var type := _get_property_type(container, key)
		if not _is_compatible(type, new_value):
			return "Can't assign %s to property '%s' of type %s." % [
				type_string(typeof(new_value)), key, type_string(type)]
		container.set(key, new_value)
		return ""

	if container is Dictionary:
		if container.is_read_only():
			return "The dictionary is read-only."
		container[key] = new_value
		return ""

	# Everything else has a fixed set of keys, reading is the easiest way to validate the key.
	var current := _read(container, key, base_instance)
	if current["failed"]:
		return current["result"]
	if container is Array:
		if container.is_read_only():
			return "The array is read-only."
		if container.is_typed() and not _is_compatible(container.get_typed_builtin(), new_value):
			return "Can't store %s in an array of %s." % [
				type_string(typeof(new_value)), type_string(container.get_typed_builtin())]
	elif not _is_compatible(typeof(current["result"]), new_value):
		return "Can't assign %s to '%s' of type %s." % [
			type_string(typeof(new_value)), key, type_string(typeof(current["result"]))]
	container[key] = new_value
	values[i] = container
	return ""


static func _read(container, key, base_instance: Object) -> Dictionary:
	if container is Object:
		if not is_instance_valid(container) or not (key is String or key is StringName) or not (key in container):
			return _fail("Property '%s' not found on %s." % [key, container])
		return {"failed": false, "result": container.get(key)}
	return _evaluate("%s[%s]" % [VALUE_INPUT, OPERAND_INPUT], base_instance,
			{VALUE_INPUT: container, OPERAND_INPUT: key})


static func _evaluate(code: String, base_instance: Object, env: Dictionary) -> Dictionary:
	return PankuGDExprEnv.execute_exp(code, Expression.new(), base_instance, env)


static func _fail(message: String) -> Dictionary:
	return {"failed": true, "result": message}


static func _is_reference(value) -> bool:
	return value is Object or value is Dictionary or value is Array


static func _get_property_type(object: Object, property: String) -> int:
	for info in object.get_property_list():
		if info["name"] == property:
			return info["type"]
	return TYPE_NIL


# Object.set() silently ignores values of a wrong type, so it has to be checked beforehand.
static func _is_compatible(type: int, value) -> bool:
	var value_type := typeof(value)
	if type == TYPE_NIL or type == value_type:
		return true
	for group: Array[int] in [NUMBER_TYPES, STRING_TYPES]:
		if type in group and value_type in group:
			return true
	match type:
		TYPE_OBJECT: return value == null
		TYPE_VECTOR2: return value_type == TYPE_VECTOR2I
		TYPE_VECTOR2I: return value_type == TYPE_VECTOR2
		TYPE_VECTOR3: return value_type == TYPE_VECTOR3I
		TYPE_VECTOR3I: return value_type == TYPE_VECTOR3
		TYPE_VECTOR4: return value_type == TYPE_VECTOR4I
		TYPE_VECTOR4I: return value_type == TYPE_VECTOR4
		TYPE_RECT2: return value_type == TYPE_RECT2I
		TYPE_RECT2I: return value_type == TYPE_RECT2
	return type >= TYPE_PACKED_BYTE_ARRAY and value_type == TYPE_ARRAY


# Split `a.b(1).c[2]` into `a`, `b(1)`, `c`, `2`.
static func _split_target(target: String) -> Array[Dictionary]:
	var segments: Array[Dictionary] = []
	var starts := _find_top_level(target, ".[")
	var start := 0
	starts.append(target.length())
	for end in starts:
		if end == 0:
			return []
		var code := target.substr(start, end - start).strip_edges()
		if code.begins_with("[") and start > 0:
			segments.append({"type": "index", "code": code.trim_prefix("[").trim_suffix("]")})
		else:
			code = code.trim_prefix(".").strip_edges()
			if start > 0 and not code.get_slice("(", 0).strip_edges().is_valid_identifier():
				return []
			segments.append({"type": "call" if code.ends_with(")") else "name", "code": code})
		start = end
	return segments


# Positions of any of `characters` outside of strings and brackets.
static func _find_top_level(code: String, characters: String) -> Array[int]:
	var result: Array[int] = []
	var depth := 0
	var quote := ""
	var i := 0
	while i < code.length():
		var c := code[i]
		if quote != "":
			if c == "\\":
				i += 1
			elif c == quote:
				quote = ""
		else:
			if depth == 0 and characters.contains(c):
				result.append(i)
			if c == "\"" or c == "'":
				quote = c
			elif c in ["(", "[", "{"]:
				depth += 1
			elif c in [")", "]", "}"]:
				depth -= 1
		i += 1
	return result
