extends Node
# An object for tests to play with, registered as `t`.

const _HELP_PLAYER_NAME = "Help text of a key that starts with letters of the prefix"
const PLAYER_NAME = "panku"

var hp: int = 10
var speed: float = 1.0
var title: String = "a"
var untyped = null
var position := Vector2(1, 2)
var transform := Transform2D.IDENTITY
var color := Color.BLACK
var items: Array = [1, 2, 3]
var typed_items: Array[int] = [1, 2]
var points := PackedVector2Array([Vector2.ZERO])
var data: Dictionary = {"a": {"b": 1}}
var child: Node = null
var calls := 0
var clamped: int = 0:
	set(v): clamped = clampi(v, 0, 100)


func get_self() -> Node:
	calls += 1
	return self


func get_position_copy() -> Vector2:
	return position


func broken():
	var nothing = null
	return nothing.foo


func complain() -> int:
	push_error("only a complaint")
	return 7
