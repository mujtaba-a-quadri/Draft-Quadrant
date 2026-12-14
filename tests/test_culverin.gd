extends RefCounted
## The Culverin Goblin's ball is in the air for its payload "flight" seconds
## (1.2), whatever the range.


## Seconds from the ball leaving the barrel to its landing, with the target
## `rows_apart` rows from the goblin; -1 if no shot landed within 12 s.
func _flight_time(t, rows_apart: float) -> float:
	t.spawn("slate", 1, 8, 8)
	t.spawn("culverin", 0, 8, 8 + rows_apart)
	var start := -1.0
	var clock := 0.0
	var ball: Node = null
	# a freed node compares == null in Godot 4, so track "seen" separately
	var seen := false
	while clock < 12.0:
		await t.ticks(1)
		clock += 1.0 / 60.0
		if not seen:
			for c in t.arena.get_children():
				if c is DDProjectile and String(c.kind) == "cannonball" and not c.done:
					ball = c
					seen = true
					start = clock - 1.0 / 60.0
					break
		elif not is_instance_valid(ball) or ball.done:
			return clock - start
	return -1.0


func test_flight_is_the_same_at_any_range(t) -> void:
	var near := await _flight_time(t, 2.5)
	await t.restart()
	var far := await _flight_time(t, 6.5)
	t.near("short shot is in the air 1.2 s", near, 1.2, 0.05)
	t.near("long shot is in the air 1.2 s", far, 1.2, 0.05)
