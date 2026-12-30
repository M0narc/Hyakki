class_name TestCase
extends RefCounted
## Base class for tests. Every test method starts with "test_".

const TOLERANCE := 0.001

var checks := 0
var failures: Array[String] = []


## Checks that two values are equal.
func eq(got: Variant, want: Variant, msg := "") -> void:
	_check(got == want, "got %s, want %s" % [got, want], msg)


## Checks that two numbers are equal, allowing for rounding.
func near(got: float, want: float, msg := "") -> void:
	_check(absf(got - want) <= TOLERANCE, "got %s, want about %s" % [got, want], msg)


## Checks that a condition is true.
func ok(cond: bool, msg := "") -> void:
	_check(cond, "condition is false", msg)


## Counts a check and keeps the message if it failed.
func _check(passed: bool, detail: String, msg: String) -> void:
	checks += 1
	if not passed:
		failures.append(detail if msg.is_empty() else "%s: %s" % [msg, detail])
