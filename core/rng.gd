class_name CoreRng
extends RefCounted
## Xorshift32. The core never uses the engine's random numbers, so a port gives the same islands.
## Golden values: tests/golden/rng.json

const MASK := 0xFFFFFFFF
var state: int


func _init(seed_value: int) -> void:
	state = (seed_value ^ 0x9E3779B9) & MASK
	if state == 0:
		state = 1


func next_u32() -> int:
	state = (state ^ (state << 13)) & MASK
	state = state ^ (state >> 17)
	state = (state ^ (state << 5)) & MASK
	return state


## Whole number from 0 to n - 1.
func below(n: int) -> int:
	return next_u32() % n


## Number from 0 up to, not including, 1.
func unit() -> float:
	return next_u32() / 4294967296.0
